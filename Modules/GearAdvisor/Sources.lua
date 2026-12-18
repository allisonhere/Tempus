-- Gear Advisor: where gear can come from without the auction house. Two lists of candidates: items a saved
-- profession recipe makes, and gear the account already holds (bags, bank, other characters). Nothing is
-- scored here: the caller passes each entry's link to Api.ScoreItem, as a spare (none of it is worn).
local _, T = ...
local GA = T.GearAdvisor or {}
T.GearAdvisor = GA
local S = {}
GA.Sources = S

local function Num(v) return type(v) == "number" and v == v and not (T.issecret and T.issecret(v)) end
local function Str(v) return type(v) == "string" and not (T.issecret and T.issecret(v)) and v ~= "" end

local function Call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d, e, f, g = pcall(fn, ...)
    if ok then return a, b, c, d, e, f, g end
end

local function OwnKey()
    return T.CharacterKey and Call(T.CharacterKey, T) or nil
end

-- Gear ---------------------------------------------------------------------------------------------------------

local WEAPON, ARMOR = 2, 4
-- Armor-class things that are never an upgrade: shirts, tabards, and items the game files under armor
-- that cannot be worn at all.
local NOT_GEAR = { [""] = true, INVTYPE_BODY = true, INVTYPE_TABARD = true, INVTYPE_NON_EQUIP = true,
    INVTYPE_NON_EQUIP_IGNORE = true }
S.NOT_GEAR = NOT_GEAR   -- the judge's client side tells non-gear by the same list

-- true for wearable armor and weapons, false for anything else, nil when the game cannot say.
local function IsGear(item)
    local fn = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    local id, _, _, loc, _, classID = Call(fn, item)
    if not Num(id) then return nil end
    return (classID == WEAPON or classID == ARMOR) and type(loc) == "string" and not NOT_GEAR[loc]
end

-- Crafted ------------------------------------------------------------------------------------------------------

-- "Name - Realm" is how characters are keyed; the name alone is what people read.
local function DisplayName(key)
    local Ch = T.Bags and T.Bags.Characters
    local rec = Ch and Ch.Record and Call(Ch.Record, key)
    if type(rec) == "table" and Str(rec.name) then return rec.name end
    return key:match("^(.-) %- ") or key
end

-- Which of two entries for the same item to keep: the cheaper one (a known price beats an unknown one),
-- then this character's, then a learned one, then the lower recipe so the answer never depends on table order.
local function Better(a, b)
    if (a.cost ~= nil) ~= (b.cost ~= nil) then return a.cost ~= nil end
    if a.cost and a.cost ~= b.cost then return a.cost < b.cost end
    if (a.who == nil) ~= (b.who == nil) then return a.who == nil end
    if a.learned ~= b.learned then return a.learned end
    if a.who ~= b.who then return a.who < b.who end
    return (tonumber(a.recipe) or 0) < (tonumber(b.recipe) or 0)
end

-- Gear the saved recipes make: this character's recipes (learned or not) and what other characters have
-- learned. One entry per item, sorted by item.
function S.Crafted()
    local out = {}
    local all = type(TempusDB) == "table" and TempusDB.professionData
    if type(all) ~= "table" then return out end
    local P = T.Professions
    local Planner, Scan = P and P.Planner, P and P.Scan
    local priceOf = Planner and Planner.CraftCost and Scan and Scan.Price
    local own = OwnKey()
    local byItem = {}
    for key, professions in pairs(all) do
        local mine = key == own
        local who
        for profession, data in pairs(type(professions) == "table" and professions or {}) do
            for _, recipe in ipairs(type(data) == "table" and type(data.recipes) == "table" and data.recipes or {}) do
                local id = type(recipe.output) == "table" and recipe.output.id
                local learned = recipe.learned ~= false
                -- An alt's unlearned recipe helps nobody; potions and bars are not gear.
                if Num(id) and (mine or learned) and IsGear(id) ~= false then
                    -- What the materials cost. Selling the result is not taken off: the item is to be worn.
                    local cost
                    if priceOf then
                        local ok, _, gross, priced = pcall(Planner.CraftCost, recipe, priceOf)
                        if ok and priced and Num(gross) then cost = gross end
                    end
                    if not mine then who = who or DisplayName(key) end
                    local entry = {
                        id = id, link = "item:" .. id, source = "craft", cost = cost, priced = cost ~= nil,
                        profession = profession, recipe = recipe.id, recipeName = recipe.name, learned = learned,
                        where = not learned and recipe.source or nil, who = not mine and who or nil, gray = recipe.gray,
                    }
                    local cur = byItem[id]
                    if not cur or Better(entry, cur) then byItem[id] = entry end
                end
            end
        end
    end
    for _, entry in pairs(byItem) do out[#out + 1] = entry end
    table.sort(out, function(a, b) return a.id < b.id end)
    return out
end

-- Owned --------------------------------------------------------------------------------------------------------

-- The backpack and bags read straight from the game, for when the Bags module holds no snapshot (it is off,
-- or another bag addon owns the bags). Rows are shaped like the saved ones.
local function ReadBags()
    local C = C_Container
    if not (C and C.GetContainerNumSlots and C.GetContainerItemInfo) then return nil end
    local rows = {}
    for bag = BACKPACK_CONTAINER or 0, NUM_BAG_SLOTS or 4 do
        local slots = Call(C.GetContainerNumSlots, bag)
        for slot = 1, Num(slots) and slots or 0 do
            local info = Call(C.GetContainerItemInfo, bag, slot)
            if type(info) == "table" and Num(info.itemID) then
                rows[#rows + 1] = { container = bag, slot = slot, itemID = info.itemID,
                    link = Str(info.hyperlink) and info.hyperlink or nil }
            end
        end
    end
    return rows
end

local function SavedRows(Ch, key, storage)
    local rec = Ch and Ch.Record and key and Call(Ch.Record, key)
    local saved = type(rec) == "table" and type(rec.storages) == "table" and rec.storages[storage]
    return type(saved) == "table" and type(saved.items) == "table" and saved.items or nil
end

-- Add the gear in `rows` to `out`. Rows are either live snapshot records (location.container, empty) or saved
-- rows (container, slot).
local function Add(out, rows, source, who, unboundOnly)
    for _, row in ipairs(rows or {}) do
        local id = row.itemID
        if Num(id) and not row.empty and not (unboundOnly and row.bound) and IsGear(id) then
            local entry = { id = id, link = Str(row.link) and row.link or ("item:" .. id), source = source, who = who, cost = 0 }
            if source == "bags" then
                local location = row.location or row
                entry.bag, entry.slot = location.container, location.slot
            end
            out[#out + 1] = entry
        end
    end
end

-- Gear the character could put on that it does not wear: its bags, its bank (as last seen when the bank is
-- shut), and unbound gear other characters hold. Every copy is its own entry.
function S.Owned()
    local out = {}
    local B = T.Bags
    local Ch = B and B.Characters
    local own = OwnKey()
    local live = B and type(B.snapshots) == "table" and B.snapshots or {}

    -- The Bags module keeps its bag snapshot current on every bag change; the saved copy is the last resort.
    local carried = live.CARRIED and live.CARRIED.slots or ReadBags() or SavedRows(Ch, own, "CARRIED")
    Add(out, carried, "bags")
    -- The live bank snapshot exists only while the bank is open.
    Add(out, live.BANK and live.BANK.slots or SavedRows(Ch, own, "BANK"), "bank")

    local list = Ch and Ch.List and Call(Ch.List)
    for _, char in ipairs(type(list) == "table" and list or {}) do
        if char.key ~= own then
            local who = Str(char.name) and char.name or char.key
            Add(out, SavedRows(Ch, char.key, "CARRIED"), "alt", who, true)
            Add(out, SavedRows(Ch, char.key, "BANK"), "alt", who, true)
        end
    end
    return out
end
