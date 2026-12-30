-- Cheapest gear upgrades from the Tempus auction scan. An upgrade is an item level above what you
-- wear in that slot (the same rule as the Bags arrow). Ranked by how much the stats you care about
-- improve (item levels when stats are unreadable), balanced against price so neither a nearly free
-- +1 nor a huge price tag wins on its own. Items whose stats are worse for your class are dropped.
local _, T = ...
local M = T.Market
local S = T.Style

local PER_GROUP = 8               -- best deals kept per slot group
local LIMIT = 250                 -- display rows: items plus group headers
local VISIBLE = 17                -- rows visible at once; the rest scroll
local REQUESTS_PER_PASS = 400     -- items asked for per refresh, so the client is not flooded
local ASK_AGAIN = 20              -- seconds before an unanswered request for an item is repeated
local SKIP_LOCS = { INVTYPE_BODY = true, INVTYPE_TABARD = true }
local RANGED = { INVTYPE_RANGED = true, INVTYPE_RANGEDRIGHT = true, INVTYPE_THROWN = true }
local RANGED_SLOT = 18

-- Highest armor subclass each class wears (1 cloth, 2 leather, 3 mail, 4 plate), and the level at
-- which the heavier type unlocks for classes that start one type lower.
local ARMOR_TOP = { WARRIOR = 4, PALADIN = 4, DEATHKNIGHT = 4, HUNTER = 3, SHAMAN = 3, ROGUE = 2, DRUID = 2,
    PRIEST = 1, MAGE = 1, WARLOCK = 1 }
local ARMOR_UNLOCK = { WARRIOR = 40, PALADIN = 40, HUNTER = 40, SHAMAN = 40 }
local SHIELDS = { WARRIOR = true, PALADIN = true, SHAMAN = true }

-- What a stat is worth to each class, relative to its main stat. Used to tell a real upgrade from a
-- higher item level with the wrong stats (spirit on a cat's gloves). Unlisted stats count for nothing.
local MELEE = { ITEM_MOD_STRENGTH_SHORT = 1, ITEM_MOD_AGILITY_SHORT = 1, ITEM_MOD_STAMINA_SHORT = 0.5,
    ITEM_MOD_ATTACK_POWER_SHORT = 0.5, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 6, RESISTANCE0_NAME = 0.02,
    ITEM_MOD_CRIT_RATING_SHORT = 0.8, ITEM_MOD_HIT_RATING_SHORT = 0.8, ITEM_MOD_HASTE_RATING_SHORT = 0.7,
    ITEM_MOD_EXPERTISE_RATING_SHORT = 0.7 }
local CASTER = { ITEM_MOD_INTELLECT_SHORT = 1, ITEM_MOD_SPIRIT_SHORT = 0.4, ITEM_MOD_STAMINA_SHORT = 0.4,
    ITEM_MOD_SPELL_POWER_SHORT = 0.9, ITEM_MOD_MANA_REGENERATION_SHORT = 0.5, RESISTANCE0_NAME = 0.01,
    ITEM_MOD_CRIT_RATING_SHORT = 0.7, ITEM_MOD_HIT_RATING_SHORT = 0.7, ITEM_MOD_HASTE_RATING_SHORT = 0.7 }
local WEIGHTS = {
    WARRIOR = { ITEM_MOD_STRENGTH_SHORT = 1, ITEM_MOD_AGILITY_SHORT = 0.5, ITEM_MOD_STAMINA_SHORT = 0.6,
        ITEM_MOD_ATTACK_POWER_SHORT = 0.5, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 6, RESISTANCE0_NAME = 0.03,
        ITEM_MOD_CRIT_RATING_SHORT = 0.8, ITEM_MOD_HIT_RATING_SHORT = 0.8, ITEM_MOD_EXPERTISE_RATING_SHORT = 0.7 },
    PALADIN = { ITEM_MOD_STRENGTH_SHORT = 1, ITEM_MOD_STAMINA_SHORT = 0.6, ITEM_MOD_INTELLECT_SHORT = 0.5,
        ITEM_MOD_ATTACK_POWER_SHORT = 0.4, ITEM_MOD_SPELL_POWER_SHORT = 0.4, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 5,
        RESISTANCE0_NAME = 0.03 },
    DEATHKNIGHT = { ITEM_MOD_STRENGTH_SHORT = 1, ITEM_MOD_STAMINA_SHORT = 0.6, ITEM_MOD_ATTACK_POWER_SHORT = 0.5,
        ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 6, RESISTANCE0_NAME = 0.03 },
    ROGUE = { ITEM_MOD_AGILITY_SHORT = 1, ITEM_MOD_STRENGTH_SHORT = 0.4, ITEM_MOD_STAMINA_SHORT = 0.4,
        ITEM_MOD_ATTACK_POWER_SHORT = 0.5, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 6, ITEM_MOD_CRIT_RATING_SHORT = 0.8,
        ITEM_MOD_HIT_RATING_SHORT = 0.8, ITEM_MOD_HASTE_RATING_SHORT = 0.7, ITEM_MOD_EXPERTISE_RATING_SHORT = 0.7 },
    HUNTER = { ITEM_MOD_AGILITY_SHORT = 1, ITEM_MOD_STAMINA_SHORT = 0.4, ITEM_MOD_INTELLECT_SHORT = 0.3,
        ITEM_MOD_ATTACK_POWER_SHORT = 0.5, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 6, ITEM_MOD_CRIT_RATING_SHORT = 0.8,
        ITEM_MOD_HIT_RATING_SHORT = 0.8 },
    SHAMAN = { ITEM_MOD_AGILITY_SHORT = 0.8, ITEM_MOD_STRENGTH_SHORT = 0.6, ITEM_MOD_INTELLECT_SHORT = 0.8,
        ITEM_MOD_STAMINA_SHORT = 0.5, ITEM_MOD_ATTACK_POWER_SHORT = 0.4, ITEM_MOD_SPELL_POWER_SHORT = 0.6,
        ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 4, RESISTANCE0_NAME = 0.02 },
    -- Druids are one class with several jobs; this favours the cat/bear side (agility, strength, stamina).
    DRUID = { ITEM_MOD_AGILITY_SHORT = 1, ITEM_MOD_STRENGTH_SHORT = 0.9, ITEM_MOD_STAMINA_SHORT = 0.5,
        ITEM_MOD_ATTACK_POWER_SHORT = 0.5, ITEM_MOD_INTELLECT_SHORT = 0.2, ITEM_MOD_SPIRIT_SHORT = 0.1,
        ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 5, RESISTANCE0_NAME = 0.02, ITEM_MOD_CRIT_RATING_SHORT = 0.7,
        ITEM_MOD_HIT_RATING_SHORT = 0.7 },
    PRIEST = CASTER, MAGE = CASTER, WARLOCK = CASTER,
}
M.WEIGHTS = WEIGHTS

local function Set(...) local t = {} for _, v in ipairs({ ... }) do t[v] = true end return t end
-- Weapon subclasses by class: 0/1 axe, 2 bow, 3 gun, 4/5 mace, 6 polearm, 7/8 sword, 10 staff,
-- 13 fist, 15 dagger, 16 thrown, 18 crossbow, 19 wand.
local WEAPONS = {
    WARRIOR = Set(0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 16, 18),
    PALADIN = Set(0, 1, 4, 5, 6, 7, 8),
    DEATHKNIGHT = Set(0, 1, 4, 5, 6, 7, 8),
    HUNTER = Set(0, 1, 2, 3, 6, 7, 8, 10, 13, 15, 18),
    ROGUE = Set(0, 2, 3, 4, 7, 13, 15, 16, 18),
    PRIEST = Set(4, 10, 15, 19),
    SHAMAN = Set(0, 1, 4, 5, 10, 13, 15),
    MAGE = Set(7, 10, 15, 19),
    WARLOCK = Set(7, 10, 15, 19),
    DRUID = Set(4, 5, 6, 10, 13, 15),
}

local function Num(v) return T.Num(v) and v == v and not (T.issecret and T.issecret(v)) end
local function Call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d, e = pcall(fn, ...)
    if ok then return a, b, c, d, e end
end

local R = T.GearAdvisor.EquipRules
local Dual = false          -- can this character dual wield; refreshed at the start of each search

local function CanDual()
    local _, class = UnitClass("player")
    local fn = (C_SpellBook and C_SpellBook.IsSpellKnown) or IsSpellKnown
    local known
    if fn then
        local ok, v = pcall(fn, 674)
        if ok and type(v) == "boolean" then known = v end
    end
    return R.CanDualWield(class, UnitLevel("player"), known)
end

-- An off-hand-only weapon is no use to a character who cannot dual wield.
local function NeedsDualWield(loc) return loc == "INVTYPE_WEAPONOFFHAND" and not Dual end

local function HeldTypes()
    local held = {}
    local instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    for _, slot in ipairs({ R.MAIN, R.OFF }) do
        local id = Call(GetInventoryItemID, "player", slot)
        if id then held[slot] = select(4, Call(instant, id)) end
    end
    return held
end

-- Can this class use the item? Unknown classes are not filtered. Rings, necks, trinkets, cloaks and
-- held-in-off-hand items are usable by everyone.
function M.CanUse(class, level, classID, subClassID, equipLoc, minLevel)
    if Num(minLevel) and Num(level) and minLevel > level then return false end
    if classID == 4 then
        if subClassID == 0 or equipLoc == "INVTYPE_CLOAK" then return true end
        if subClassID == 6 then return SHIELDS[class] == true end
        if subClassID >= 1 and subClassID <= 4 then
            local top = ARMOR_TOP[class]
            if not top then return true end
            if ARMOR_UNLOCK[class] and Num(level) and level < ARMOR_UNLOCK[class] then top = top - 1 end
            return subClassID == top
        end
        return false
    end
    if classID == 2 then
        local allowed = WEAPONS[class]
        return allowed == nil or allowed[subClassID] == true
    end
    return false
end

-- The item level worn in a slot, remembered per worn link: the game sometimes cannot say for a moment, and a
-- slot whose level comes and goes would make its listings come and go with it.
local wornLevels = {}
local function LinkLevel(slot)
    local link = Call(GetInventoryItemLink, "player", slot)
    if not link then return 0 end
    local lvl = Call(C_Item and C_Item.GetDetailedItemLevelInfo, link)
    if Num(lvl) then wornLevels[link] = lvl return lvl end
    return wornLevels[link]
end

local function WornLevel(loc)
    if RANGED[loc] then return LinkLevel(RANGED_SLOT) end
    return R.Baseline(loc, Dual, LinkLevel)
end

-- Item data. A listing can only be judged once the game has loaded its item, which it does when asked and
-- answers a moment later. Each item is asked for once (asking again every refresh floods the client and never
-- reaches the items at the back of the queue), what arrives is remembered for the session so an item that
-- loaded never counts as waiting again, and an item the game says it cannot load stops being waited for.
local Items = { info = {}, asked = {}, failed = {} }
M.Items = Items

function Items.Reset()
    Items.info, Items.asked, Items.failed = {}, {}, {}
    for link in pairs(wornLevels) do wornLevels[link] = nil end
end

-- name, quality, item level and required level of an item ID, or nil while it is not loaded.
function Items.Info(id, getInfo, detailed)
    local hit = Items.info[id]
    if hit then return hit[1], hit[2], hit[3], hit[4] end
    local name, _, quality, ilvl, minLevel = getInfo(id)
    -- The item level alone can be known before the item has loaded. Wait for the whole item: a half-read one
    -- would be remembered with no name, no quality and no required level.
    if not name then return nil end
    local eff = Call(detailed, id)
    if Num(eff) and eff > 0 then ilvl = eff end
    if not Num(ilvl) then return nil end
    Items.info[id] = { name, quality, ilvl, minLevel }
    return name, quality, ilvl, minLevel
end

-- The game's answer to a request (ITEM_DATA_LOAD_RESULT). Returns whether the item was one this window asked for.
function Items.Result(id, ok)
    if not Items.asked[id] then return false end
    if ok == false then Items.failed[id] = true end
    return true
end

-- Answers are heard from the first request on, window open or not: the budget plan asks for items with the
-- window closed, and one the game cannot load must stop counting as still loading.
local function Listen()
    if Items.listener or not CreateFrame then return end
    local f = CreateFrame("Frame")
    f:RegisterEvent("ITEM_DATA_LOAD_RESULT")
    f:SetScript("OnEvent", function(_, _, id, ok) Items.Result(id, ok) end)
    Items.listener = f
end

-- Ask the game for an item that is not loaded. `budget.left` is how many may still be asked for this pass.
-- Returns whether the item is still worth waiting for (false once the game said it cannot load it).
function Items.Ask(id, now, budget)
    if Items.failed[id] then return false end
    local at = Items.asked[id]
    if (not at or now - at >= ASK_AGAIN) and budget.left > 0 and C_Item and C_Item.RequestLoadItemDataByID then
        budget.left = budget.left - 1
        budget.asked = budget.asked + 1
        Items.asked[id] = now
        Listen()
        Call(C_Item.RequestLoadItemDataByID, id)
    end
    return true
end

-- Gear metadata is read once per item and remembered on its price row (c = class, l = slot, s = subclass).
local function GearInfo(id, row, instant)
    if row.c == nil then
        local ok, _, _, _, loc, _, classID, subClassID = pcall(instant, id)
        if ok and Num(classID) then
            row.c, row.l, row.s = classID, type(loc) == "string" and loc or "", subClassID or 0
        else
            return nil
        end
    end
    local slots = T.Bags.Client.EQUIP_SLOTS
    if (row.c == 2 or row.c == 4) and slots[row.l] and not SKIP_LOCS[row.l] then return row end
    return nil
end

-- Slot groups, in the order the panel lists them. Variants of one slot share a group.
local GROUPS = {
    { "head", "Head", "INVTYPE_HEAD" }, { "neck", "Neck", "INVTYPE_NECK" },
    { "shoulder", "Shoulders", "INVTYPE_SHOULDER" }, { "back", "Back", "INVTYPE_CLOAK" },
    { "chest", "Chest", "INVTYPE_CHEST" }, { "wrist", "Wrists", "INVTYPE_WRIST" },
    { "hands", "Hands", "INVTYPE_HAND" }, { "waist", "Waist", "INVTYPE_WAIST" },
    { "legs", "Legs", "INVTYPE_LEGS" }, { "feet", "Feet", "INVTYPE_FEET" },
    { "finger", "Rings", "INVTYPE_FINGER" }, { "trinket", "Trinkets", "INVTYPE_TRINKET" },
    { "weapon", "One-hand weapons", "INVTYPE_WEAPON" }, { "mainhand", "Main hand", "INVTYPE_WEAPONMAINHAND" },
    { "twohand", "Two-hand weapons", "INVTYPE_2HWEAPON" }, { "offhand", "Off hand", "INVTYPE_WEAPONOFFHAND" },
    { "shield", "Shields", "INVTYPE_SHIELD" }, { "held", "Held in off hand", "INVTYPE_HOLDABLE" },
    { "ranged", "Ranged", "INVTYPE_RANGED" },
}
local GROUP_OF = { INVTYPE_ROBE = "chest", INVTYPE_RANGEDRIGHT = "ranged", INVTYPE_THROWN = "ranged" }
local GROUP_INDEX = {}
for i, g in ipairs(GROUPS) do GROUP_INDEX[g[1]] = i; GROUP_OF[g[3]] = GROUP_OF[g[3]] or g[1] end

function M.GroupKey(loc) return GROUP_OF[loc] end

-- Auction house filters ---------------------------------------------------------------------
-- The AH search bar keeps its filter state in the global g_auctionHouseFilters (required-level
-- range plus one flag per rarity). We read it so the list narrows the same way the AH does.

local QUALITY_FILTERS = { [0] = "PoorQuality", "CommonQuality", "UncommonQuality", "RareQuality", "EpicQuality",
    "LegendaryQuality", "ArtifactQuality" }
local QUALITY_NAMES = { [0] = "Poor", "Common", "Uncommon", "Rare", "Epic", "Legendary", "Artifact" }

-- The numbers the AH category filters use for an item's equip slot.
local INVENTORY_TYPE = { INVTYPE_HEAD = 1, INVTYPE_NECK = 2, INVTYPE_SHOULDER = 3, INVTYPE_BODY = 4, INVTYPE_CHEST = 5,
    INVTYPE_WAIST = 6, INVTYPE_LEGS = 7, INVTYPE_FEET = 8, INVTYPE_WRIST = 9, INVTYPE_HAND = 10, INVTYPE_FINGER = 11,
    INVTYPE_TRINKET = 12, INVTYPE_WEAPON = 13, INVTYPE_SHIELD = 14, INVTYPE_RANGED = 15, INVTYPE_CLOAK = 16,
    INVTYPE_2HWEAPON = 17, INVTYPE_BAG = 18, INVTYPE_TABARD = 19, INVTYPE_ROBE = 20, INVTYPE_WEAPONMAINHAND = 21,
    INVTYPE_WEAPONOFFHAND = 22, INVTYPE_HOLDABLE = 23, INVTYPE_AMMO = 24, INVTYPE_THROWN = 25, INVTYPE_RANGEDRIGHT = 26 }

-- The selected AH category as a list of { classID, subClassID, inventoryType } (any may be nil =
-- any), plus its name; nil when no category is selected or the AH frame is not there.
function M.ReadAHCategory(env)
    env = env or _G
    local frame = rawget(env, "AuctionHouseFrame")
    local list = type(frame) == "table" and frame.CategoriesList
    if type(list) ~= "table" or type(list.GetCategoryFilterData) ~= "function" then return nil end
    local ok, filters = pcall(list.GetCategoryFilterData, list)
    if not ok or type(filters) ~= "table" or #filters == 0 then return nil end
    local out = {}
    for _, f in ipairs(filters) do
        if type(f) == "table" and (f.classID ~= nil or f.subClassID ~= nil or f.inventoryType ~= nil) then
            out[#out + 1] = { classID = Num(f.classID) and f.classID or nil, subClassID = Num(f.subClassID) and f.subClassID or nil,
                inventoryType = Num(f.inventoryType) and f.inventoryType or nil }
        end
    end
    if #out == 0 then return nil end
    local name
    if type(list.GetCategoryData) == "function" then
        local ok2, data = pcall(list.GetCategoryData, list)
        if ok2 and type(data) == "table" and type(data.name) == "string" then name = data.name end
    end
    return out, name
end

-- nil = nothing is filtered (or the AH has never been opened); otherwise
-- { minLevel, maxLevel, quality = { [0..6] = false for hidden rarities } }.
function M.ReadAHFilters(env)
    env = env or _G
    local g = rawget(env, "g_auctionHouseFilters")
    if type(g) ~= "table" then g = {} end
    local out, active = { minLevel = 0, maxLevel = 0, quality = {} }, false
    local lo, hi = g.minLevel, g.maxLevel
    if Num(lo) and lo > 0 then out.minLevel, active = lo, true end
    if Num(hi) and hi > 0 then out.maxLevel, active = hi, true end
    local flags, enum = g.filters, env.Enum and env.Enum.AuctionHouseFilter
    if type(flags) == "table" and type(enum) == "table" then
        for q, name in pairs(QUALITY_FILTERS) do
            local id = enum[name]
            if id ~= nil and flags[id] == false then out.quality[q], active = false, true end
        end
    end
    -- The category picked in the AH's left-hand list (for example Weapons > Two-Handed Swords).
    local cat, name = M.ReadAHCategory(env)
    if cat then out.categories, out.categoryName, active = cat, name, true end
    return active and out or nil
end

-- Does an item of this quality and required level survive the filters? Unknown values pass.
function M.PassesFilters(filters, quality, requiredLevel, classID, subClassID, equipLoc)
    if not filters then return true end
    if filters.categories then
        local inv, any = INVENTORY_TYPE[equipLoc or ""], false
        for _, f in ipairs(filters.categories) do
            if (f.classID == nil or f.classID == classID) and (f.subClassID == nil or f.subClassID == subClassID)
                and (f.inventoryType == nil or f.inventoryType == inv) then any = true break end
        end
        if not any then return false end
    end
    if Num(quality) and filters.quality[quality] == false then return false end
    if Num(requiredLevel) then
        if filters.minLevel > 0 and requiredLevel < filters.minLevel then return false end
        if filters.maxLevel > 0 and requiredLevel > filters.maxLevel then return false end
    end
    return true
end

-- A string that changes whenever the AH filters do, so the open list can notice.
function M.FilterSignature()
    local f = M.ReadAHFilters()
    if not f then return "" end
    local parts = { f.minLevel, f.maxLevel }
    for q = 0, 6 do parts[#parts + 1] = f.quality[q] == false and 0 or 1 end
    for _, c in ipairs(f.categories or {}) do
        parts[#parts + 1] = (c.classID or "-") .. "." .. (c.subClassID or "-") .. "." .. (c.inventoryType or "-")
    end
    return table.concat(parts, ",")
end

function M.FilterSummary(filters)
    if not filters then return "" end
    local parts, shown = {}, {}
    if filters.categories then parts[#parts + 1] = filters.categoryName or "category" end
    for q = 0, 6 do if filters.quality[q] ~= false then shown[#shown + 1] = q end end
    if #shown < 7 and #shown > 0 then
        local contiguous = shown[#shown] - shown[1] == #shown - 1
        if contiguous and shown[#shown] >= 4 then
            parts[#parts + 1] = QUALITY_NAMES[shown[1]] .. "+"
        else
            local names = {}
            for _, q in ipairs(shown) do names[#names + 1] = QUALITY_NAMES[q] end
            parts[#parts + 1] = table.concat(names, "/")
        end
    end
    local lo, hi = filters.minLevel, filters.maxLevel
    if lo > 0 and hi > 0 then parts[#parts + 1] = ("level %d-%d"):format(lo, hi)
    elseif lo > 0 then parts[#parts + 1] = ("level %d+"):format(lo)
    elseif hi > 0 then parts[#parts + 1] = ("up to level %d"):format(hi) end
    return table.concat(parts, ", ")
end

-- Gear in your bags you could wear now, as { group, level, link } for GearAdvisor.Owned.
local function CarriedGear(class, level, instant, getInfo, detailed, scoreOf)
    local items = {}
    local C = C_Container
    local numSlots = (C and C.GetContainerNumSlots) or GetContainerNumSlots
    local getLink = (C and C.GetContainerItemLink) or GetContainerItemLink
    if type(numSlots) ~= "function" or type(getLink) ~= "function" then return items end
    for bag = 0, (NUM_BAG_SLOTS or 4) do
        local n = Call(numSlots, bag)
        if Num(n) then
            for slot = 1, n do
                local link = Call(getLink, bag, slot)
                if type(link) == "string" then
                    local okI, _, _, _, loc, _, classID, subClassID = pcall(instant, link)
                    if not okI then loc = nil end
                    local group = type(loc) == "string" and GROUP_OF[loc]
                    if group and (classID == 2 or classID == 4) and not SKIP_LOCS[loc] then
                        local _, _, _, _, minLevel = Call(getInfo, link)
                        local ilvl = Call(detailed, link)
                        if Num(ilvl) and M.CanUse(class, level, classID, subClassID, loc, minLevel) then
                            items[#items + 1] = { group = group, level = ilvl, link = link, score = scoreOf and scoreOf(link, loc) or nil }
                        end
                    end
                end
            end
        end
    end
    return items
end

-- How a sort setting orders listings. Settings: VALUE (best stats for the price), BIGGEST (score), GAIN (item
-- levels gained), CHEAPEST (price), NAME, LEGACY (item levels per gold); add _REV to flip the direction of
-- the main column. Returns a comparator for table.sort.
local function Cmp(x, y) if x == y then return 0 end return x > y and 1 or -1 end
local function ByName(e) return tostring(e.name or "~"):lower() end
local SORT_TERMS = {
    VALUE = { { "rank", -1 }, { "price", 1 } },
    BIGGEST = { { "worth", -1 }, { "price", 1 } },
    LEGACY = { { "score", -1 }, { "price", 1 } },
    CHEAPEST = { { "price", 1 }, { "worth", -1 } },
    GAIN = { { "gain", -1 }, { "worth", -1 }, { "price", 1 } },
    NAME = { { ByName, 1 }, { "price", 1 } },
}
function M.SortBase(sort)
    sort = sort or "VALUE"
    local base = sort:match("^(%u+)_REV$") or sort
    return SORT_TERMS[base] and base or "VALUE", sort:sub(-4) == "_REV"
end
function M.Comparator(sort)
    local base, rev = M.SortBase(sort)
    local terms = SORT_TERMS[base]
    return function(a, b)
        for i, term in ipairs(terms) do
            local f = term[1]
            local x, y
            if type(f) == "function" then x, y = f(a), f(b) else x, y = a[f] or 0, b[f] or 0 end
            local c = Cmp(x, y) * term[2]
            if c ~= 0 then
                if rev and i == 1 then c = -c end
                return c < 0
            end
        end
        return a.id < b.id
    end
end

-- Gear that needs a profession skill you do not have ("Requires Leatherworking (150)") is shown in red on
-- its tooltip. True when one of the lines is a skill requirement in red. `lines` are tooltip lines as
-- { left, right, r, g, b } (see M.ReadTip).
function M.HasUnmetSkill(lines)
    local pattern = _G.ITEM_REQ_SKILL or "Requires %s"
    local escaped = pattern:gsub("([%^%$%(%)%.%[%]%*%+%-%?])", "%%%1"):gsub("%%s", ".+")
    for _, l in ipairs(lines) do
        local text = l[1] or ""
        if text:find("^" .. escaped .. "$") and Num(l[3]) and l[3] > 0.8 and l[4] < 0.3 and l[5] < 0.3 then return true end
    end
    return false
end

-- Cached: reading a tooltip per item is not free. Forgotten when your skills change, so gear you have just
-- reached the skill for is listed without a reload.
local skillCache = {}
function M.ForgetSkillChecks() for k in pairs(skillCache) do skillCache[k] = nil end end
local skillWatch
local function WatchSkills()
    if skillWatch or not CreateFrame then return end
    skillWatch = CreateFrame("Frame")
    skillWatch:RegisterEvent("SKILL_LINES_CHANGED")
    skillWatch:SetScript("OnEvent", function()
        M.ForgetSkillChecks()
        M:ScheduleUpgradeRefresh()
    end)
end
function M.NeedsUnknownSkill(id)
    local hit = skillCache[id]
    if hit == nil then
        WatchSkills()
        hit = M.HasUnmetSkill(M.TipLines("item:" .. id))
        skillCache[id] = hit
    end
    return hit
end

-- Returns a ranked list, the number of items still waiting on item data, and how many were
-- requested this pass. Entry: { id, price, age, gain, level, worn, loc, score }.
-- `everything` is for the budget plan: every upgrade in the scan, whatever the auction house filters and the
-- window's sort would leave out, in no order and without verdict tags.
local WornLink      -- defined with the detail code below

function M:FindUpgrades(everything, sort)
    local store = self.Store()
    local db = T.db.market or {}
    local C = C_Item
    local instant = (C and C.GetItemInfoInstant) or GetItemInfoInstant
    local getInfo = (C and C.GetItemInfo) or GetItemInfo
    local detailed = C and C.GetDetailedItemLevelInfo
    local _, class = UnitClass("player")
    local level = UnitLevel("player")
    local money = db.upgradeAffordable and Call(GetMoney) or nil
    local cap = Num(db.upgradeMaxGold) and db.upgradeMaxGold > 0 and db.upgradeMaxGold * 10000 or nil
    local minGain = Num(db.upgradeMinGain) and db.upgradeMinGain or 1
    local now = time()
    local worn, out, pending = {}, {}, 0
    local budget = { left = REQUESTS_PER_PASS, asked = 0 }
    local wornLinks = {}
    sort = sort or db.upgradeSort or "VALUE"
    local staleDays = Num(db.staleDays) and db.staleDays or 3
    local filters = not everything and db.upgradeUseAHFilters ~= false and M.ReadAHFilters() or nil
    local hidden = 0
    if type(instant) ~= "function" or type(getInfo) ~= "function" then return out, 0, 0 end
    Dual = CanDual()
    local held = HeldTypes()
    local roleWeights = M.RoleWeights(class)
    local function wornLinkFor(loc)
        if wornLinks[loc] == nil then wornLinks[loc] = WornLink(loc) or false end
        return wornLinks[loc] or nil
    end
    local carried = T.GearAdvisor.Owned.Best(CarriedGear(class, level, instant, getInfo, detailed, function(link, loc)
        return (M.UsefulScore(link, wornLinkFor(loc), class, roleWeights, RANGED[loc]))
    end))
    local beaten, worse, skillHidden = 0, 0, 0
    local uniqueOf = C and C.GetItemUniquenessByID
    local wornIds = {}

    for id, row in pairs(store.items) do
        if GearInfo(id, row, instant) then
            local loc = row.l
            if worn[loc] == nil then worn[loc] = WornLevel(loc) or false end
            local base = worn[loc]
            if base ~= false and M.CanUse(class, level, row.c, row.s, loc, nil) and not NeedsDualWield(loc)
                and not (money and row.p > money) and not (cap and row.p > cap) then
                local itemName, quality, ilvl, minLevel = Items.Info(id, getInfo, detailed)
                if not ilvl then
                    if Items.Ask(id, now, budget) then pending = pending + 1 end
                elseif ilvl - base >= minGain and M.CanUse(class, level, row.c, row.s, loc, minLevel) then
                    local gain = ilvl - base
                    if wornIds[loc] == nil then
                        wornIds[loc] = {}
                        for _, slot in ipairs(R.Slots(loc, Dual) or {}) do
                            local wid = Call(GetInventoryItemID, "player", slot)
                            if wid then wornIds[loc][#wornIds[loc] + 1] = wid end
                        end
                    end
                    local unique = uniqueOf and Call(uniqueOf, id)
                    local listingScore
                    if carried[GROUP_OF[loc]] then
                        listingScore = (M.UsefulScore("item:" .. id, wornLinkFor(loc), class, roleWeights, RANGED[loc]))
                    end
                    if T.GearAdvisor.Owned.Beats(carried, GROUP_OF[loc], ilvl, listingScore) then
                        beaten = beaten + 1
                    elseif not M.PassesFilters(filters, quality, minLevel, row.c, row.s, loc)
                        or R.UniqueConflict(id, unique == true, wornIds[loc]) then
                        hidden = hidden + 1
                    elseif M.NeedsUnknownSkill(id) then
                        skillHidden = skillHidden + 1
                    else
                        -- What the stats are worth to your class; nil when the client gives none.
                        if wornLinks[loc] == nil then wornLinks[loc] = WornLink(loc) or false end
                        -- The judge knows the real slot choice (weaker ring, both hands for a two-hander) and the
                        -- whole-character percent; the per-slot estimate is the fallback when it cannot score.
                        local judged = T.GearAdvisor.Api and T.GearAdvisor.Api.ScoreItem("item:" .. id)
                        local useful = judged and judged.upgrade or (M.UsefulScore("item:" .. id, wornLinks[loc] or nil, class, roleWeights, RANGED[loc]))
                        if useful and useful <= 0 and sort ~= "LEGACY" then
                            worse = worse + 1
                        else
                            local gold = math.max(row.p / 10000, 0.01)
                            local age = Num(row.t) and math.max(0, math.floor((now - row.t) / 86400)) or nil
                            -- Worth, balanced against price: sqrt so a +1 for pennies does not beat a real
                            -- upgrade for a few gold; older prices count a little less.
                            local worth = useful or gain
                            local rank = worth / math.sqrt(gold)
                            if age and age >= staleDays then rank = rank * 0.85 end
                            out[#out + 1] = { id = id, key = "auction:" .. id, source = "auction",
                                name = itemName, price = row.p, gain = gain, level = ilvl, worn = base, loc = loc,
                                age = age, score = gain / gold, quality = quality, useful = useful, worth = worth, rank = rank,
                                pct = judged and judged.upgradePct or nil,
                                slot = judged and judged.slot or select(2, WornLink(loc)), replaces = judged and judged.replaces or nil,
                                note = R.Displaced(loc, held) }
                        end
                    end
                end
            end
        end
    end
    if everything then return out, pending, budget.asked end
    local kept = M.KeepBest(out, sort)
    T.GearAdvisor.Verdicts.Tag(kept, Call(GetMoney))
    return kept, pending, budget.asked, hidden, filters, beaten, worse, skillHidden
end

-- Keep the best few per slot group so every slot is covered, then order them as asked. A name order
-- keeps the best by value first, otherwise A to Z would drop the good ones; a reversed order keeps the
-- same ones as the forward order and only lists them the other way round.
function M.KeepBest(out, sort)
    local base, rev = M.SortBase(sort)
    table.sort(out, M.Comparator(base == "NAME" and "VALUE" or base))
    local kept, counts = {}, {}
    for _, e in ipairs(out) do
        local key = GROUP_OF[e.loc]
        counts[key] = (counts[key] or 0) + 1
        if counts[key] <= PER_GROUP then kept[#kept + 1] = e end
    end
    if base == "NAME" or rev then table.sort(kept, M.Comparator(sort)) end
    return kept
end

-- Upgrades that are not auction listings: gear you can craft and gear you already own (GearAdvisor.Sources).
-- Entries have the shape of auction ones, with `source` ("craft", "bags", "bank" or "alt") and what goes with
-- it. Only what the judge calls an upgrade is listed. Returns the entries and how many wait on item data.
function M:FindOther()
    local Src, Api = T.GearAdvisor.Sources, T.GearAdvisor.Api
    local out, pending = {}, 0
    local C = C_Item
    local instant = (C and C.GetItemInfoInstant) or GetItemInfoInstant
    local getInfo = (C and C.GetItemInfo) or GetItemInfo
    local detailed = C and C.GetDetailedItemLevelInfo
    if not (Src and Api) or type(instant) ~= "function" or type(getInfo) ~= "function" then return out, pending end
    local _, class = UnitClass("player")
    local level = UnitLevel("player")
    local now = time()
    local budget = { left = REQUESTS_PER_PASS, asked = 0 }
    local db = T.db.market or {}
    local money = db.upgradeAffordable and Call(GetMoney) or nil
    local cap = Num(db.upgradeMaxGold) and db.upgradeMaxGold > 0 and db.upgradeMaxGold * 10000 or nil
    Dual = CanDual()
    local held = HeldTypes()
    local worn, seen = {}, {}
    local function consider(c)
        local id = c.id
        if not Num(id) then return end
        local link = type(c.link) == "string" and c.link or ("item:" .. id)
        local key = c.source .. ":" .. link .. ":" .. (c.who or "")
        if seen[key] then return end
        seen[key] = true
        local ok, _, _, _, loc, _, classID, subClassID = pcall(instant, id)
        if not (ok and type(loc) == "string" and GROUP_OF[loc] and (classID == 2 or classID == 4) and not SKIP_LOCS[loc]) then return end
        if not M.CanUse(class, level, classID, subClassID, loc, nil) or NeedsDualWield(loc) then return end
        -- The price settings apply to what a craft costs to make, as they do to a listing. What you own costs nothing.
        local cost = Num(c.cost) and c.cost or nil
        if c.source == "craft" and cost and ((money and cost > money) or (cap and cost > cap)) then return end
        local name, quality, ilvl, minLevel = Items.Info(id, getInfo, detailed)
        if not ilvl then
            if Items.Ask(id, now, budget) then pending = pending + 1 end
            return
        end
        if not M.CanUse(class, level, classID, subClassID, loc, minLevel) or M.NeedsUnknownSkill(id) then return end
        local judged = Api.ScoreItem(link, true)
        if not judged or judged.equipped or not (Num(judged.upgrade) and judged.upgrade > 0) then return end
        if worn[loc] == nil then worn[loc] = WornLevel(loc) or false end
        local base = worn[loc] or 0
        local gold = math.max((cost or 10000) / 10000, 0.01)    -- an unknown material cost ranks like one gold
        out[#out + 1] = { id = id, key = key, source = c.source, link = c.link, name = name, price = cost or 0, costKnown = cost ~= nil,
            gain = ilvl - base, level = ilvl, worn = base, loc = loc, score = (ilvl - base) / gold, quality = quality,
            useful = judged.upgrade, worth = judged.upgrade, rank = judged.upgrade / math.sqrt(gold), pct = judged.upgradePct,
            note = R.Displaced(loc, held), slot = judged.slot, replaces = judged.replaces, who = c.who, profession = c.profession, recipe = c.recipe,
            recipeName = c.recipeName, learned = c.learned, where = c.where }
    end
    for _, fn in ipairs({ Src.Owned, Src.Crafted }) do
        local ok, list = pcall(fn)
        if ok and type(list) == "table" then
            for _, c in ipairs(list) do consider(c) end
        end
    end
    return out, pending
end

-- Which sources the window lists (T.db.market.upgradeSource).
M.SOURCES = { { "ALL", "All" }, { "AUCTION", "Auction" }, { "CRAFT", "Craft" }, { "OWNED", "Owned" } }
local SOURCE_OF = { auction = "AUCTION", craft = "CRAFT", bags = "OWNED", bank = "OWNED", alt = "OWNED" }

-- Everything the window lists: auction listings (when there is a scan), what you can craft and what you own,
-- narrowed to the source picked and in the order of `sort` (the saved one when nil). Returns what FindUpgrades
-- returns.
function M:FindAll(sort)
    local db = T.db.market or {}
    sort = sort or db.upgradeSort or "VALUE"
    local source = db.upgradeSource or "ALL"
    local list, pending, asked, hidden, filters, beaten, worse, skillHidden = {}, 0, 0, 0, nil, 0, 0, 0
    if (source == "ALL" or source == "AUCTION") and Num(self.Store().scanned) then
        list, pending, asked, hidden, filters, beaten, worse, skillHidden = self:FindUpgrades(nil, sort)
    end
    if source == "AUCTION" then return list, pending, asked, hidden, filters, beaten, worse, skillHidden end
    local other, waiting = self:FindOther()
    local merged = {}
    for _, e in ipairs(list) do merged[#merged + 1] = e end
    for _, e in ipairs(other) do
        if source == "ALL" or SOURCE_OF[e.source] == source then merged[#merged + 1] = e end
    end
    local kept = M.KeepBest(merged, sort)
    T.GearAdvisor.Verdicts.Tag(kept, Call(GetMoney))
    return kept, pending + waiting, asked, hidden, filters, beaten, worse, skillHidden
end

-- What improves ------------------------------------------------------------------------------

local SHORT = { ITEM_MOD_STRENGTH_SHORT = "Str", ITEM_MOD_AGILITY_SHORT = "Agi", ITEM_MOD_STAMINA_SHORT = "Sta",
    ITEM_MOD_INTELLECT_SHORT = "Int", ITEM_MOD_SPIRIT_SHORT = "Spi", ITEM_MOD_ATTACK_POWER_SHORT = "AP",
    ITEM_MOD_DAMAGE_PER_SECOND_SHORT = "DPS", RESISTANCE0_NAME = "Armor" }

-- Shown in full ("Strength", not "Str"): the game's own stat names, with plain fallbacks.
local FULL = { ITEM_MOD_STRENGTH_SHORT = "Strength", ITEM_MOD_AGILITY_SHORT = "Agility", ITEM_MOD_STAMINA_SHORT = "Stamina",
    ITEM_MOD_INTELLECT_SHORT = "Intellect", ITEM_MOD_SPIRIT_SHORT = "Spirit", ITEM_MOD_ATTACK_POWER_SHORT = "Attack Power",
    ITEM_MOD_DAMAGE_PER_SECOND_SHORT = "Damage Per Second", RESISTANCE0_NAME = "Armor" }

local function StatLabel(key)
    local text = _G[key]
    if type(text) == "string" and text ~= "" then return text end
    return FULL[key]
end
M.StatLabel = StatLabel

local function StatsOf(link)
    local fn = (C_Item and C_Item.GetItemStats) or GetItemStats
    if not link then return {} end
    local ok, t = pcall(fn, link)
    return ok and type(t) == "table" and t or {}
end

-- The weights for the role this character is playing (a druid in Cat Form scores like a cat) and
-- where they come from. nil when the class has no role weights; callers then use the class table.
-- Results: weights, role label, why, source, role code.
function M.RoleWeights(class)
    local GA = T.GearAdvisor
    if not (GA and GA.Scoring) then return nil end
    local db = T.db.market or {}
    local level = Call(UnitLevel, "player")
    local fromTalents = (not db.gearRole or db.gearRole == "AUTO") and GA.Talents and GA.Talents.ForPlayer(class, level) or nil
    local role, why = GA.Scoring.Role(class, db.gearRole, Call(GetShapeshiftForm), db.gearRoleLast, fromTalents)
    if not role then return nil end
    if why == "form" and T.db.market then T.db.market.gearRoleLast = role end
    local w, label, source = GA.Scoring.Weights(class, role, level)
    if not w then return nil end
    return w, label, why, source, role
end

-- How much better the stats get for this class when `newLink` replaces `oldLink` (negative when
-- they get worse). nil when the client gives no stats for either, so callers fall back to item level.
-- `weights` is the role's table when the caller already has it. Second result: the parts, biggest first.
function M.UsefulScore(newLink, oldLink, class, weights, ranged)
    local w = weights or WEIGHTS[class]
    if not w then return nil end
    w = T.GearAdvisor.Scoring.ForItem(w, ranged)
    local new, old = StatsOf(newLink), StatsOf(oldLink)
    if next(new) == nil and next(old) == nil then return nil end
    local total, parts, unscored = T.GearAdvisor.Scoring.Delta(new, old, w, Num)
    return total, parts, unscored
end

-- The confidence label ("Medium", "Low", "Item level only") and its reasons for an item.
function M.ConfidenceParts(newLink, oldLink, class, ranged, age)
    local db = T.db.market or {}
    local w, _, why = M.RoleWeights(class)
    local legacy = db.upgradeSort == "LEGACY"
    local total, _, unscored = M.UsefulScore(newLink, oldLink, class, w, ranged)
    return T.GearAdvisor.Confidence.Of({ hasStats = total ~= nil, legacy = legacy, roleWhy = why,
        unscored = unscored and #unscored or 0, age = age, staleDays = Num(db.staleDays) and db.staleDays or 3 })
end

-- "Confidence: Medium (weights are estimates)" for an item.
function M.ConfidenceText(newLink, oldLink, class, ranged, age)
    local label, reasons = M.ConfidenceParts(newLink, oldLink, class, ranged, age)
    return ("Confidence: %s (%s)"):format(label, table.concat(reasons, ", "))
end

-- How the build the scores are for was chosen, in words.
local ROLE_WHY = { chosen = "your choice", form = "from your form", talents = "from your talents", ["last form"] = "from your last form" }

-- One line saying why an item is worth what it is: the role and the stats that moved the score.
function M.WhyText(newLink, oldLink, class, ranged)
    local w, label, why = M.RoleWeights(class)
    local total, parts = M.UsefulScore(newLink, oldLink, class, w, ranged)
    if not total then return nil end
    local bits = {}
    for i = 1, math.min(4, #parts) do
        local p = parts[i]
        bits[#bits + 1] = ("%s%s %s"):format(p.change > 0 and "+" or "-", (math.abs(p.change) == math.floor(math.abs(p.change)) and ("%d"):format(math.abs(p.change)) or ("%.1f"):format(math.abs(p.change))),
            StatLabel(p.key) or p.key)
    end
    local head = label and (("%s (%s)"):format(label, ROLE_WHY[why] or "assumed, pick one in settings")) or "your class"
    return ("|cff7CFF8A%+.1f|r as %s: %s  |cff8A93A0(estimate)|r"):format(total, head, #bits > 0 and table.concat(bits, ", ") or "no scored stat changes")
end

-- Sort orders for the list.
M.SORTS = { { "VALUE", "Best value" }, { "BIGGEST", "Biggest upgrade" }, { "GAIN", "Most item levels" }, { "CHEAPEST", "Cheapest" }, { "NAME", "Name" }, { "LEGACY", "Item levels per gold (old method)" } }

-- The stats that go up when `newLink` replaces `oldLink` (nil = empty slot): up to `max` entries,
-- largest gain first, as { label, amount }.
function M.StatGains(newLink, oldLink, max, withLosses, withUnchanged)
    local new, old, out, seen = StatsOf(newLink), StatsOf(oldLink), {}, {}
    local function add(key)
        if seen[key] then return end
        seen[key] = true
        local n, o = Num(new[key]) and new[key] or 0, Num(old[key]) and old[key] or 0
        local delta = n - o
        local label = (delta > 0 or (withLosses and delta < 0) or (withUnchanged and delta == 0)) and StatLabel(key)
        if label then out[#out + 1] = { label = label, amount = delta, key = key, old = o, new = n } end
    end
    for key in pairs(new) do add(key) end
    if withLosses or withUnchanged then for key in pairs(old) do add(key) end end
    table.sort(out, function(a, b)
        local x, y = math.abs(a.amount), math.abs(b.amount)
        if x ~= y then return x > y end
        return a.key < b.key
    end)
    while #out > (max or 3) do out[#out] = nil end
    return out
end

-- One colour per stat so the same stat reads the same down the whole list.
local BAR_COLORS = { Str = { 0.86, 0.36, 0.30 }, Agi = { 0.36, 0.78, 0.42 }, Sta = { 0.93, 0.60, 0.26 },
    Int = { 0.38, 0.62, 0.95 }, Spi = { 0.72, 0.62, 0.92 }, AP = { 0.95, 0.78, 0.30 }, DPS = { 0.95, 0.78, 0.30 },
    Armor = { 0.62, 0.68, 0.74 } }
local BAR_DEFAULT = { 0.45, 0.78, 0.78 }

-- Colour by stat: pass the item-stat key when known (so full names still map), else the short label.
function M.BarColor(label, key) return BAR_COLORS[SHORT[key or ""] or label] or BAR_DEFAULT end

local function AmountText(a) return a == math.floor(a) and ("%d"):format(a) or ("%.1f"):format(a) end
M.AmountText = AmountText

-- The worn item the candidate would replace: the lowest item level among its slots (empty = nil), and its slot.
function WornLink(loc)
    local slots = RANGED[loc] and { RANGED_SLOT } or R.Slots(loc, Dual)
    local detailed = C_Item and C_Item.GetDetailedItemLevelInfo
    local best, bestLevel, bestSlot
    for _, slot in ipairs(slots or {}) do
        local link = Call(GetInventoryItemLink, "player", slot)
        local lvl = link and Call(detailed, link) or 0
        if not Num(lvl) then lvl = 0 end
        if bestLevel == nil or lvl < bestLevel then best, bestLevel, bestSlot = link, lvl, slot end
    end
    return best, bestSlot
end

-- The list as the panel shows it: a header row per slot group (in GROUPS order) followed by that
-- group's items, best deal first.
function M.Layout(list)
    local by, out = {}, {}
    for _, e in ipairs(list) do
        local key = GROUP_OF[e.loc]
        by[key] = by[key] or {}
        by[key][#by[key] + 1] = e
    end
    for _, g in ipairs(GROUPS) do
        local items = by[g[1]]
        if items then
            out[#out + 1] = { header = g[2], count = #items }
            for _, e in ipairs(items) do out[#out + 1] = e end
        end
    end
    return out
end

-- Panel -----------------------------------------------------------------------------------------

local ROW_H, WIDTH = 26, 470
local DETAIL_W = 360    -- the detail pane to the right of the list
local HEADER_H = 36     -- title row
local BODY_Y = 74       -- below the title and the row of controls: column headings, and the detail pane
M.BODY_Y = BODY_Y
local LIST_Y = 92       -- the first row of the list
local LIST_H = VISIBLE * ROW_H
local FOOT_H = 46       -- room under the list for two lines of footer
local DETAIL_H = LIST_Y - BODY_Y + LIST_H
local DETAIL_TOP = 98   -- the part of the detail pane that stays put above what scrolls
local ACTION_H = 26     -- the button under the detail pane

local function Money(copper)
    copper = math.floor(copper + 0.5)
    if copper >= 10000 then return ("%dg %ds"):format(math.floor(copper / 10000), math.floor(copper / 100) % 100) end
    return ("%ds %dc"):format(math.floor(copper / 100), copper % 100)
end

-- Coins in their own colours: gold, silver, copper.
local function MoneyText(copper)
    copper = math.floor(copper + 0.5)
    local g, sv, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    if g > 0 then return ("%d|cffFFD633g|r %d|cffC9CBD3s|r"):format(g, sv) end
    return ("%d|cffC9CBD3s|r %d|cffE8A060c|r"):format(sv, c)
end
M.MoneyText = MoneyText

-- The item's rarity colour (white if unknown).
local function QualityColor(q)
    local c = ITEM_QUALITY_COLORS and Num(q) and ITEM_QUALITY_COLORS[q]
    if c and Num(c.r) then return c.r, c.g, c.b end
    return 0.62, 0.64, 0.7
end
M.QualityColor = QualityColor

-- The window has its own palette (auction-house gold), independent of the Tempus accent colour.
local GOLD = { 1, 0.80, 0.32 }
local function Paint(tex, c, a) tex:SetVertexColor(c[1], c[2], c[3], a or 1) return tex end

-- A thin bar beside a scroll frame that shows there is more and where you are. Hidden when all of it fits.
local function ScrollThumb(parent, sf, content)
    local track = S.Tex(parent, "ARTWORK", { 1, 1, 1, 0.06 })
    track:SetPoint("TOPLEFT", sf, "TOPRIGHT", 3, 0)
    track:SetPoint("BOTTOMLEFT", sf, "BOTTOMRIGHT", 3, 0)
    track:SetWidth(3)
    local thumb = Paint(S.Tex(parent, "OVERLAY"), GOLD, 0.6)
    thumb:SetWidth(3)
    function sf.UpdateThumb()
        local view, total = sf:GetHeight(), content:GetHeight()
        local long = Num(view) and Num(total) and view > 0 and total > view + 1
        track:SetShown(long)
        thumb:SetShown(long)
        if not long then return end
        local h = math.max(20, view * view / total)
        thumb:SetHeight(h)
        thumb:ClearAllPoints()
        thumb:SetPoint("TOPLEFT", sf, "TOPRIGHT", 3, -(view - h) * math.min(1, sf:GetVerticalScroll() / (total - view)))
    end
    sf:SetScript("OnVerticalScroll", sf.UpdateThumb)
end

local TABLE_ROW, TABLE_ROWS = 16, 14                  -- stat table rows
local FACT_X = 84                                       -- value column of the facts block
local GROUP_LABEL = {}
local GROUP_LABEL = {}
for _, g in ipairs(GROUPS) do GROUP_LABEL[g[1]] = g[2] end

-- "Agility +12 (+12.0), Stamina -4 (-1.4)" for the stats that moved the score, and the ones that moved
-- with no weight to score them.
function M.PartsText(parts, unscored)
    local bits = {}
    for i = 1, math.min(5, #parts) do
        local p = parts[i]
        bits[#bits + 1] = ("%s %s%s (%+.1f)"):format(StatLabel(p.key) or p.key, p.change > 0 and "+" or "-",
            (math.abs(p.change) == math.floor(math.abs(p.change)) and ("%d"):format(math.abs(p.change)) or ("%.1f"):format(math.abs(p.change))), p.value)
    end
    local text = #bits > 0 and table.concat(bits, ", ") or "No scored stat changes."
    if unscored and #unscored > 0 then
        local names = {}
        for i = 1, math.min(3, #unscored) do names[#names + 1] = StatLabel(unscored[i]) or unscored[i] end
        text = text .. "  Not scored: " .. table.concat(names, ", ") .. (#unscored > 3 and ", ..." or "") .. "."
    end
    return text
end

-- A full item link (with its text), as opposed to a bare "item:123".
local function FullLink(link) return type(link) == "string" and link:find("|H", 1, true) and link or nil end

-- Where a listed item comes from, for the right-hand column of its row.
function M.SourceText(e, staleDays)
    if e.source == "craft" then
        return "|cff7FB8FFcraft|r " .. (e.costKnown and MoneyText(e.price) or "|cff8A93A0cost ?|r")
    elseif e.source == "bags" then return "|cff7CFF8Ain your bags|r"
    elseif e.source == "bank" then return "|cff7CFF8Ain your bank|r"
    elseif e.source == "alt" then return "|cff7CFF8A" .. (e.who or "another character") .. "|r" end
    local stale = e.age and e.age >= (staleDays or 3)
    return MoneyText(e.price) .. (stale and " |cff8A93A0(old)|r" or "")
end

-- The same, in a sentence, for the detail pane.
function M.SourceLine(e)
    local muted = "|cff8A93A0"
    if e.source == "craft" then
        local cost = e.costKnown and ("Materials about " .. MoneyText(e.price)) or "Material cost unknown"
        local who = e.who and (e.who .. " knows the recipe") or e.learned ~= false and "You know the recipe"
            or ("Recipe not learned" .. (e.where and (": " .. e.where) or ""))
        return ("%s   %s%s (%s)|r"):format(cost, muted, who, e.profession or "a profession")
    elseif e.source == "bags" then return "In your bags"
    elseif e.source == "bank" then return "In your bank"
    elseif e.source == "alt" then return "Held by " .. (e.who or "another character") end
    return nil
end

-- Everything the detail pane shows for one listed item.
function M.DetailInfo(e)
    local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    local name, link, _, _, _, _, _, _, _, icon = getInfo(e.id)
    link = FullLink(e.link) or link
    local worn = WornLink(e.loc)
    local newLink = link or ("item:" .. e.id)
    local _, class = UnitClass("player")
    local w, roleLabel, roleWhy = M.RoleWeights(class)
    local total, parts, unscored = M.UsefulScore(newLink, worn, class, w, RANGED[e.loc])
    local byKey = {}
    for _, part in ipairs(parts or {}) do byKey[part.key] = part.value end
    local rows = M.StatGains(newLink, worn, TABLE_ROWS, true, true)
    for _, g in ipairs(rows) do g.score = byKey[g.key] end
    local label, reasons = M.ConfidenceParts(newLink, worn, class, RANGED[e.loc], e.age)
    local judged = T.GearAdvisor.Api and T.GearAdvisor.Api.ScoreItem(e.link or ("item:" .. e.id), true)
    return { name = name, link = link, icon = icon, slot = GROUP_LABEL[GROUP_OF[e.loc]] or "", level = e.level,
        warnings = judged and judged.warnings or nil, perks = judged and judged.perks or nil,
        worn = e.worn, wornLink = worn, gain = e.gain, price = e.price, age = e.age, perGold = e.score, note = e.note,
        tags = e.tags, score = judged and judged.upgrade or total, pct = judged and judged.upgradePct or nil, role = roleLabel,
        roleWhy = roleWhy, parts = total and M.PartsText(parts, unscored) or nil, confidenceLabel = label,
        confidenceReasons = reasons and table.concat(reasons, "; ") or "", all = rows }
end

-- The text of an item's own tooltip, read from a hidden tooltip, so the window can show everything the
-- game shows for it (binding, armor, stats, requirements, Equip and Use effects) without opening one.
local TIP_NAME = "TempusGearAdvisorScan"

-- Lines of a tooltip as { left, right, r, g, b }; empty lines are skipped. `get(name)` gives a global
-- by name (the game's TooltipNameTextLeft1 ... fontstrings), so tests can feed a fake one.
function M.ReadTip(name, count, get)
    local out = {}
    for i = 1, count do
        local left, right = get(name .. "TextLeft" .. i), get(name .. "TextRight" .. i)
        local l = left and left.GetText and left:GetText() or nil
        local r = right and right.GetText and right:GetText() or nil
        if (l and l ~= "") or (r and r ~= "") then
            local cr, cg, cb = 0.85, 0.87, 0.9
            if left and left.GetTextColor then
                local a, b, c = left:GetTextColor()
                if Num(a) and Num(b) and Num(c) then cr, cg, cb = a, b, c end
            end
            out[#out + 1] = { l or "", r or "", cr, cg, cb }
        end
    end
    return out
end

-- The tooltip lines for an item link or "item:ID" (nil, with no lines, when the game cannot say yet).
function M.TipLines(link)
    if type(link) ~= "string" or not CreateFrame then return {} end
    local tip = M.scanTip
    if not tip then
        local ok, t = pcall(CreateFrame, "GameTooltip", TIP_NAME, UIParent, "GameTooltipTemplate")
        if not (ok and t) then return {} end
        tip = t
        M.scanTip = tip
    end
    pcall(tip.SetOwner, tip, UIParent, "ANCHOR_NONE")
    pcall(tip.ClearLines, tip)
    if not pcall(tip.SetHyperlink, tip, link) then return {} end
    local n = Call(tip.NumLines, tip)
    if not Num(n) then return {} end
    local lines = M.ReadTip(TIP_NAME, n, function(key) return _G[key] end)
    pcall(tip.Hide, tip)
    return lines
end

-- A tooltip squeezed into a few lines of coloured text: the name line is dropped (the heading has it),
-- a line's right-hand text joins it, and plain "+12 Agility" lines share one line. Colours are the game's.
local function Hex(r, g, b) return ("|cff%02x%02x%02x"):format(math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5)) end

function M.CompactTip(lines)
    local out, stats = {}, nil
    local function flush()
        if stats then
            out[#out + 1] = Hex(stats.r, stats.g, stats.b) .. table.concat(stats.items, "  ·  ") .. "|r"
            stats = nil
        end
    end
    for i = 2, #lines do
        local l = lines[i]
        local text = l[1]
        if l[2] and l[2] ~= "" then text = (text ~= "" and (text .. "   ") or "") .. l[2] end
        if text:match("^%+%d[%d%.,]*%%?%s+[%a][%a%s%.']*$") then
            stats = stats or { items = {}, r = l[3], g = l[4], b = l[5] }
            stats.items[#stats.items + 1] = text
        else
            flush()
            out[#out + 1] = Hex(l[3], l[4], l[5]) .. text .. "|r"
        end
    end
    flush()
    return table.concat(out, "\n")
end

function M.BuildDetail(p)
    local d = CreateFrame("Frame", nil, p)
    d:SetPoint("TOPLEFT", p, "TOPLEFT", WIDTH + 4, -BODY_Y)
    d:SetSize(DETAIL_W - 14, DETAIL_H)
    d.bg = S.Tex(d, "BACKGROUND", { 1, 1, 1, 0.035 })
    d.bg:SetAllPoints()
    local W = DETAIL_W - 38
    d.icon = d:CreateTexture(nil, "ARTWORK")
    d.icon:SetSize(40, 40)
    d.icon:SetPoint("TOPLEFT", 12, -12)
    d.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    d.glow = d:CreateTexture(nil, "BORDER")
    d.glow:SetColorTexture(1, 1, 1, 1)
    d.glow:SetPoint("TOPLEFT", d.icon, -2, 2)
    d.glow:SetPoint("BOTTOMRIGHT", d.icon, 2, -2)
    d.name = S.Text(d, 14, S.C.text)
    d.name:SetPoint("TOPLEFT", d.icon, "TOPRIGHT", 10, -4)
    d.name:SetWidth(W - 54)
    d.name:SetWordWrap(false)
    d.slot = S.Text(d, 11, S.C.muted)
    d.slot:SetPoint("TOPLEFT", d.name, "BOTTOMLEFT", 0, -5)
    d.slot:SetWidth(W - 54)
    d.slot:SetWordWrap(false)
    -- The two numbers that decide it, large: how much better, and what it costs.
    d.gain = S.Text(d, 22, S.C.text)
    d.gain:SetPoint("LEFT", d, "TOPLEFT", 12, -74)
    d.gainLabel = S.Text(d, 11, S.C.muted)
    d.gainLabel:SetPoint("LEFT", d.gain, "RIGHT", 8, 0)
    d.cost = S.Text(d, 14, GOLD)
    d.cost:SetPoint("RIGHT", d, "TOPRIGHT", -14, -74)
    d.cost:SetWidth(130)
    d.cost:SetJustifyH("RIGHT")
    d.cost:SetWordWrap(false)
    d.line = S.Tex(d, "ARTWORK", { 1, 1, 1, 0.08 })
    d.line:SetPoint("TOPLEFT", 12, -DETAIL_TOP + 6)
    d.line:SetSize(W, 1)
    -- Everything below that scrolls: what changes, how the score came about, then both items' tooltips.
    local sc = CreateFrame("ScrollFrame", nil, d)
    sc:SetPoint("TOPLEFT", d, "TOPLEFT", 12, -DETAIL_TOP)
    sc:SetWidth(W)
    sc:EnableMouseWheel(true)
    local c = CreateFrame("Frame", nil, sc)
    c:SetSize(W, 1)
    sc:SetScrollChild(c)
    sc:SetScript("OnMouseWheel", function(f, delta)
        local max = math.max(0, c:GetHeight() - f:GetHeight())
        f:SetVerticalScroll(math.max(0, math.min(max, f:GetVerticalScroll() - delta * 36)))
    end)
    ScrollThumb(sc, sc, c)
    d.scroll, d.content = sc, c
    local function Block()
        local b = {}
        b.head = S.Text(c, 11, GOLD)
        b.head:SetWidth(W)
        b.head:SetWordWrap(false)
        b.extra = S.Text(c, 10, S.C.muted)
        b.extra:SetWidth(W)
        b.extra:SetJustifyH("LEFT")
        b.extra:SetWordWrap(true)
        b.body = S.Text(c, 10, S.C.text)
        b.body:SetWidth(W)
        b.body:SetJustifyH("LEFT")
        b.body:SetJustifyV("TOP")
        b.body:SetWordWrap(true)
        return b
    end
    d.wear, d.buy = Block(), Block()
    -- What to do about the item, always in view. For a listing it runs the auction house's own search (buys nothing).
    d.find = CreateFrame("Button", nil, d)
    d.find:SetSize(W, ACTION_H)
    d.find:SetPoint("BOTTOMLEFT", 12, 10)
    d.find.bg = S.Tex(d.find, "BACKGROUND", { GOLD[1], GOLD[2], GOLD[3], 0.24 })
    d.find.bg:SetAllPoints()
    d.find.hover = S.Tex(d.find, "HIGHLIGHT", { GOLD[1], GOLD[2], GOLD[3], 0.18 })
    d.find.hover:SetAllPoints()
    d.find.text = S.Text(d.find, 12, GOLD)
    d.find.text:SetPoint("CENTER")
    d.find:SetScript("OnClick", function()
        if M.detailEntry then M:ActOn(M.detailEntry) end
    end)
    -- The stat table, then a muted label and its value per row for how the score came about.
    d.mathHead = S.Text(c, 12, GOLD)
    d.mathHead:SetWidth(W)
    d.mathHead:SetText("What changes")
    d.rule = Paint(S.Tex(c, "ARTWORK"), GOLD, 0.5)
    d.rule:SetSize(W, 1)
    d.facts = {}
    for _, name in ipairs({ "Score", "Trust", "Why" }) do
        local label = S.Text(c, 11, S.C.muted)
        label:SetWidth(FACT_X - 6)
        label:SetJustifyH("LEFT")
        label:SetText(name)
        local value = S.Text(c, 11, S.C.text)
        value:SetWidth(W - FACT_X)
        value:SetJustifyH("LEFT")
        value:SetJustifyV("TOP")
        value:SetWordWrap(true)
        d.facts[name] = { label = label, value = value }
    end
    d.cols = { { 0, 104, "LEFT" }, { 106, 52, "RIGHT" }, { 160, 52, "RIGHT" }, { 214, 52, "RIGHT" }, { 268, W - 268, "RIGHT" } }
    local function Cell(col, color)
        local fs = S.Text(c, 11, color or S.C.text)
        fs:SetWidth(col[2])
        fs:SetJustifyH(col[3])
        fs:SetWordWrap(false)
        return fs
    end
    d.tableHead = {}
    for k, col in ipairs(d.cols) do
        d.tableHead[k] = Cell(col, S.C.muted)
        d.tableHead[k]:SetText(({ "Stat", "Worn", "New", "Change", "Score" })[k])
    end
    d.table = {}
    for r = 1, TABLE_ROWS do
        local row = {}
        for k, col in ipairs(d.cols) do row[k] = Cell(col) end
        d.table[r] = row
    end
    d.hint = S.Text(d, 12, S.C.muted)
    d.hint:SetPoint("CENTER", 0, 0)
    d.hint:SetWidth(W - 60)
    d.hint:SetJustifyH("CENTER")
    d.hint:SetText("The best upgrade shows up here with every stat that changes. Hover another item to preview it, or click one to keep it here.")
    return d
end

-- What the button on the detail pane does for an entry, by where the item comes from: nil when there is
-- nothing to do from here (an item in the bank or on another character).
function M.ActionLabel(e)
    if e.source == "craft" then return (not e.who and T.Professions and T.Professions.Window) and "Show recipes" or nil end
    if e.source == "bags" then return "Equip" end
    if e.source == "bank" or e.source == "alt" then return nil end
    return "Find at the auction house"
end

function M:ActOn(e)
    if e.source == "craft" then
        local W = T.Professions and T.Professions.Window
        if W and e.profession then
            W.Open(e.profession)
            W.SetTab("recipes")
        end
    elseif e.source == "bags" then
        if InCombatLockdown and InCombatLockdown() then T:Print("gear cannot be changed in combat.") return end
        local equip = (C_Item and C_Item.EquipItemByName) or EquipItemByName
        if type(equip) == "function" and e.link then
            -- An item that changes both hands is left to the game to place: a shield that takes off a
            -- two-hander goes in the off hand, not the main hand it replaces first.
            if e.replaces and #e.replaces > 1 then pcall(equip, e.link) else pcall(equip, e.link, e.slot) end
        end
    elseif e.source == "auction" or not e.source then
        local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
        self:FindAtAuctionHouse(getInfo and getInfo(e.id))
    end
end

local function AgeText(age)
    if not age or age <= 0 then return "seen today" end
    return age == 1 and "seen 1 day ago" or ("seen %d days ago"):format(age)
end

function M:ShowDetail(e)
    local p, d = self.upgradePanel, self.upgradePanel and self.upgradePanel.detail
    if not d then return end
    self.detailEntry = e
    if not e then
        d.hint:Show(); d.icon:Hide(); d.glow:Hide(); d.name:SetText(""); d.slot:SetText("")
        d.gain:SetText(""); d.gainLabel:SetText(""); d.cost:SetText("")
        d.scroll:Hide(); d.line:Hide(); d.find:Hide()
        return
    end
    local i = M.DetailInfo(e)
    d.hint:Hide()
    d.icon:Show()
    d.scroll:Show()
    d.line:Show()
    d.glow:SetVertexColor(QualityColor(e.quality))
    d.glow:Show()
    d.icon:SetTexture(i.icon or (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(e.id)) or 134400)
    d.name:SetText(i.link or i.name or ("item:" .. e.id))
    d.slot:SetText(i.slot .. ((i.tags and #i.tags > 0) and ("   |cffFFD651" .. table.concat(i.tags, "  ·  ") .. "|r") or ""))
    local better, text, label = i.gain or 0, ("%+d"):format(i.gain or 0), "item levels"
    if Num(i.pct) then better, text, label = i.pct, T.GearAdvisor.Judge.PercentText(i.pct), "overall"
    elseif i.score then better, text, label = i.score, ("%+.1f"):format(i.score), "stat score" end
    d.gain:SetText((better >= 0 and "|cff66F27F" or "|cffFF6B6B") .. text .. "|r")
    d.gainLabel:SetText(label)
    d.cost:SetText(M.SourceText(e, T.db.market.staleDays))
    local action = M.ActionLabel(e)
    d.find:SetShown(action ~= nil)
    d.find.text:SetText(action or "")
    d.scroll:SetHeight(DETAIL_H - DETAIL_TOP - 10 - (action and ACTION_H + 10 or 0))
    local muted = "|cff8A93A0"
    local content = d.content
    local y = 0
    local function Place(region, x, at)
        region:ClearAllPoints()
        region:SetPoint("TOPLEFT", content, "TOPLEFT", x, -at)
    end
    local function Height(fs, minimum)
        local h = fs.GetStringHeight and fs:GetStringHeight()
        return math.max(minimum or 12, Num(h) and h or 0)
    end
    -- 1. The stats that change.
    Place(d.mathHead, 0, y); y = y + 17
    Place(d.rule, 0, y); y = y + 6
    for k, h in ipairs(d.tableHead) do Place(h, d.cols[k][1], y) end
    y = y + 16
    for r, row in ipairs(d.table) do
        local g = i.all[r]
        for k, cell in ipairs(row) do Place(cell, d.cols[k][1], y) end
        if g then
            local c = M.BarColor(g.label, g.key)
            row[1]:SetText(g.label); row[1]:SetTextColor(c[1], c[2], c[3])
            row[2]:SetText(AmountText(g.old))
            row[3]:SetText(AmountText(g.new))
            row[4]:SetText(g.amount > 0 and ("|cff7CFF8A+" .. AmountText(g.amount) .. "|r")
                or g.amount < 0 and ("|cffFF6B6B-" .. AmountText(-g.amount) .. "|r") or "|cff888888=|r")
            row[5]:SetText(g.score and (g.score >= 0 and ("|cffFFD651+%.1f|r"):format(g.score) or ("|cffFF6B6B%.1f|r"):format(g.score)) or "|cff888888-|r")
            y = y + TABLE_ROW
        else
            for _, cell in ipairs(row) do cell:SetText("") end
        end
    end
    y = y + 8
    -- 2. How the score came about.
    local F = d.facts
    F.Score.value:SetText(i.score
        and (("|cff7CFF8A%+.1f|r as %s%s"):format(i.score, i.role or "your class",
            i.roleWhy and (" " .. muted .. "(" .. (ROLE_WHY[i.roleWhy] or "assumed") .. ")|r") or ""))
        or (muted .. "no stats from the game; ranked by item level|r"))
    F.Trust.value:SetText(("|cffffffff%s|r\n%s%s|r"):format(i.confidenceLabel or "", muted, i.confidenceReasons or ""))
    F.Why.value:SetText(i.parts or (i.perGold and ("%.1f item levels per gold"):format(i.perGold) or ""))
    for _, name in ipairs({ "Score", "Trust", "Why" }) do
        local f = F[name]
        Place(f.label, 0, y); Place(f.value, FACT_X, y)
        y = y + Height(f.value, 14) + 4
    end
    y = y + 8
    -- 3. What you wear, then what you would get (with its price), each as the game's tooltip squeezed
    -- into a few lines.
    d.wear.head:SetText("Wearing  " .. (i.wornLink or muted .. "nothing in that slot|r"))
    d.wear.extra:SetText(("Item level %s%s"):format(i.worn and i.worn > 0 and tostring(i.worn) or "none",
        i.note and ("   |cffE8A060" .. i.note .. "|r") or ""))
    d.wear.body:SetText(i.wornLink and M.CompactTip(M.TipLines(i.wornLink)) or "")
    local sourceLine = M.SourceLine(e)
    d.buy.head:SetText((e.source == "craft" and "Crafting  " or sourceLine and "You own  " or "Buying  ") .. (i.link or i.name or ""))
    local levels = ("Item level |cffffffff%d|r %s%+d|r"):format(i.level or 0, (i.gain or 0) >= 0 and "|cff66F27F" or "|cffFF6B6B", i.gain or 0)
    local extra = sourceLine and (sourceLine .. "   " .. levels)
        or ("%s   %s%s|r   %s"):format(MoneyText(i.price), muted, AgeText(i.age), levels)
    -- What the score leaves out: a set broken or completed, an enchant lost.
    for _, text in ipairs(i.warnings or {}) do extra = extra .. "\n|cffE8A060" .. text .. "|r" end
    for _, text in ipairs(i.perks or {}) do extra = extra .. "\n|cff66F27F" .. text .. "|r" end
    d.buy.extra:SetText(extra)
    d.buy.body:SetText(M.CompactTip(M.TipLines(i.link or ("item:" .. e.id))))
    for _, block in ipairs({ d.wear, d.buy }) do
        Place(block.head, 0, y); y = y + 16
        Place(block.extra, 0, y); y = y + Height(block.extra, 12) + 2
        Place(block.body, 0, y); y = y + Height(block.body, 12) + 10
    end
    content:SetHeight(y + 8)
    local viewH, scrolled = d.scroll:GetHeight(), d.scroll:GetVerticalScroll()
    local limit = math.max(0, y + 8 - (Num(viewH) and viewH or 0))
    if Num(scrolled) and scrolled > limit then d.scroll:SetVerticalScroll(limit) end
    d.scroll.UpdateThumb()
end

function M:BuildUpgradePanel()
    if self.upgradePanel then return self.upgradePanel end
    -- A free-standing window (not a child of the auction house) so it works anywhere: prices are saved.
    local p = CreateFrame("Frame", "TempusUpgradePanel", UIParent)
    p:SetSize(WIDTH + DETAIL_W, LIST_Y + LIST_H + FOOT_H)
    p:SetClampedToScreen(true)
    p:SetMovable(true)
    p:EnableMouse(true)
    p:RegisterForDrag("LeftButton")
    p:SetScript("OnDragStart", function(f) f:StartMoving() end)
    p:SetScript("OnDragStop", function(f)
        f:StopMovingOrSizing()
        local point, _, rel, x, y = f:GetPoint()
        if point and T.db.market then T.db.market.upgradePos = { point, rel, x, y } end
    end)
    if UISpecialFrames then table.insert(UISpecialFrames, "TempusUpgradePanel") end
    if S and S.Backdrop then S.Backdrop(p, {}) end
    p.band = S.Tex(p, "BACKGROUND", { 1, 1, 1, 0.04 }, 3)
    p.band:SetPoint("TOPLEFT", 1, -1)
    p.band:SetPoint("TOPRIGHT", -1, -1)
    p.band:SetHeight(HEADER_H - 1)
    p.rule = Paint(S.Tex(p, "ARTWORK"), GOLD, 0.6)
    p.rule:SetPoint("TOPLEFT", p.band, "BOTTOMLEFT", 0, 0)
    p.rule:SetPoint("TOPRIGHT", p.band, "BOTTOMRIGHT", 0, 0)
    p.rule:SetHeight(1)
    p.title = S.Text(p, 15, S.C.text)
    p.title:SetPoint("LEFT", p, "TOPLEFT", 12, -HEADER_H / 2)
    p.title:SetText("Gear Advisor")
    -- The build every score in the list is for.
    p.build = S.Text(p, 11, S.C.muted)
    p.build:SetPoint("LEFT", p.title, "RIGHT", 12, -1)
    p.price = T.UI.StyledEditBox(p, 70, 20)
    p.price:SetPoint("RIGHT", p, "TOPLEFT", WIDTH - 10, -55)
    p.price:SetFont(S.FONT, 11, "")
    p.price:SetJustifyH("RIGHT")
    p.price:SetMaxLetters(7)
    p.price:SetScript("OnTextChanged", function(box, user)
        -- The "no limit" hint shows only while the box is empty.
        if p.priceHint then p.priceHint:SetShown((box:GetText() or "") == "") end
        if not user then return end
        local v = tonumber((box:GetText():gsub("[,%s]", ""))) or 0
        if v < 0 or v ~= v then v = 0 end
        T.db.market.upgradeMaxGold = v
        M:ScheduleUpgradeRefresh()
    end)
    p.price:SetScript("OnEnterPressed", function(box) box:ClearFocus() end)
    p.priceHint = S.Text(p.price, 10, S.C.muted)
    p.priceHint:SetPoint("RIGHT", -6, 0)
    p.priceHint:SetText("no limit")
    p.close = CreateFrame("Button", nil, p)
    p.close:SetSize(20, 20)
    p.close:SetPoint("TOPRIGHT", -8, -8)
    p.close.x = S.Text(p.close, 14, S.C.muted)
    p.close.x:SetPoint("CENTER")
    p.close.x:SetText("x")
    p.close:SetScript("OnEnter", function(b) b.x:SetTextColor(1, 1, 1) end)
    p.close:SetScript("OnLeave", function(b) b.x:SetTextColor(S.C.muted[1], S.C.muted[2], S.C.muted[3]) end)
    p.close:SetScript("OnClick", function() p:Hide() end)
    p.priceLabel = S.Text(p, 11, S.C.muted)
    p.priceLabel:SetPoint("RIGHT", p.price, "LEFT", -8, 0)
    p.priceLabel:SetText("Max price (gold)")
    -- Where the upgrades come from: everything, or one source.
    local function Chip(label, width, onClick)
        local b = CreateFrame("Button", nil, p)
        b:SetSize(width, 22)
        b.bg = S.Tex(b, "BACKGROUND", { GOLD[1], GOLD[2], GOLD[3], 0.24 })
        b.bg:SetAllPoints()
        b.hover = S.Tex(b, "HIGHLIGHT", { GOLD[1], GOLD[2], GOLD[3], 0.14 })
        b.hover:SetAllPoints()
        b.text = S.Text(b, 11, GOLD)
        b.text:SetPoint("CENTER")
        b.text:SetText(label)
        b:SetScript("OnClick", onClick)
        return b
    end
    p.sources = {}
    local after
    for i, source in ipairs(M.SOURCES) do
        local b = Chip(source[2], 18 + #source[2] * 7, function()
            T.db.market.upgradeSource = source[1]
            p.scroll:SetVerticalScroll(0)
            M:RefreshUpgrades()
        end)
        if after then b:SetPoint("LEFT", after, "RIGHT", 4, 0) else b:SetPoint("LEFT", p, "TOPLEFT", 10, -55) end
        b.key = source[1]
        p.sources[i] = b
        after = b
    end
    -- Put on every upgrade already in the bags, in one click.
    p.equip = Chip("", 140, function()
        local Equip = T.GearAdvisor.Equip
        if Equip and Equip.Run then Equip.Run() end
    end)
    p.equip:SetPoint("RIGHT", p, "TOPRIGHT", -10, -55)
    p.equip:Hide()
    -- Your character with its slots, or every item in a list.
    p.views = {}
    for i, view in ipairs({ { "LIST", "List", 46 }, { "CHARACTER", "Character", 80 } }) do
        local b = Chip(view[2], view[3], function() M:SetView(view[1]) end)
        if i == 1 then b:SetPoint("RIGHT", p.close, "LEFT", -8, 0) else b:SetPoint("RIGHT", p.views[1], "LEFT", -4, 0) end
        b.key = view[1]
        p.views[i] = b
    end
    p.list = CreateFrame("Frame", nil, p)
    p.list:SetAllPoints()
    -- In the middle of the empty list when it says why there is nothing, else out of the way in the title row
    -- (RefreshUpgrades places it).
    p.status = S.Text(p, 12, S.C.muted)
    p.status:SetWordWrap(false)
    p.footLine = S.Tex(p, "ARTWORK", { 1, 1, 1, 0.08 })
    p.footLine:SetPoint("BOTTOMLEFT", 10, FOOT_H - 8)
    p.footLine:SetPoint("BOTTOMRIGHT", -10, FOOT_H - 8)
    p.footLine:SetHeight(1)
    -- Two lines at most, wrapped inside the window.
    p.foot = S.Text(p, 11, S.C.muted)
    p.foot:SetPoint("BOTTOMLEFT", 12, 8)
    p.foot:SetWidth(WIDTH + DETAIL_W - 24)
    p.foot:SetWordWrap(true)
    p.foot:SetJustifyV("BOTTOM")
    if p.foot.SetMaxLines then p.foot:SetMaxLines(2) end
    local scroll = CreateFrame("ScrollFrame", nil, p.list)
    -- Column headings, aligned with the right-hand columns of the rows below. Click one to sort by it;
    -- click it again to flip the direction.
    p.heads = {}
    for _, c in ipairs({ { "Item", "LEFT", 45, "NAME", 120 }, { "Score", "RIGHT", 10 + WIDTH - 20 - 162, "BIGGEST", 56 },
        { "Gain", "RIGHT", 10 + WIDTH - 20 - 104, "GAIN", 54 }, { "Price", "RIGHT", 10 + WIDTH - 20 - 4, "CHEAPEST", 70 } }) do
        local h = CreateFrame("Button", nil, p.list)
        h:SetSize(c[5], 14)
        h:SetPoint(c[2], p, "TOPLEFT", c[3], -BODY_Y - 8)
        h.text = S.Text(h, 10, S.C.muted)
        h.text:SetPoint(c[2], h, c[2], 0, 0)
        h.label, h.key = c[1], c[4]
        h:SetScript("OnClick", function()
            local db = T.db.market
            if not db then return end
            local cur = db.upgradeSort or "VALUE"
            local base = M.SortBase(cur)
            db.upgradeSort = (base == h.key and cur == h.key) and (h.key .. "_REV") or h.key
            M:RefreshUpgrades()
        end)
        p.heads[#p.heads + 1] = h
    end
    scroll:SetPoint("TOPLEFT", 10, -LIST_Y)
    scroll:SetSize(WIDTH - 20, LIST_H)
    scroll:EnableMouseWheel(true)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(WIDTH - 20, 1)
    scroll:SetScrollChild(content)
    scroll:SetScript("OnMouseWheel", function(sf, delta)
        local max = math.max(0, content:GetHeight() - sf:GetHeight())
        sf:SetVerticalScroll(math.max(0, math.min(max, sf:GetVerticalScroll() - delta * ROW_H * 3)))
    end)
    ScrollThumb(p.list, scroll, content)
    p.scroll, p.content = scroll, content
    p.detail = M.BuildDetail(p.list)
    p.rows = {}
    for i = 1, LIMIT do
        local r = CreateFrame("Button", nil, content)
        r:SetSize(WIDTH - 20, ROW_H)
        r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
        r.stripe = S.Tex(r, "BACKGROUND", { 1, 1, 1, 0.03 })
        r.stripe:SetAllPoints()
        r.stripe:SetShown(i % 2 == 0)
        r.hl = S.Tex(r, "BACKGROUND", nil, 1)
        r.hl:SetAllPoints()
        r.hl:Hide()
        r.hbg = S.Tex(r, "BACKGROUND", nil, 1)
        r.hbg:SetAllPoints()
        r.hbg:Hide()
        r.hline = Paint(S.Tex(r, "ARTWORK"), GOLD, 0.5)
        r.hline:SetPoint("BOTTOMLEFT", 0, 0)
        r.hline:SetPoint("BOTTOMRIGHT", 0, 0)
        r.hline:SetHeight(1)
        r.hline:Hide()
        r.sel = Paint(S.Tex(r, "ARTWORK"), GOLD, 1)
        r.sel:SetPoint("TOPLEFT", 0, 0)
        r.sel:SetPoint("BOTTOMLEFT", 0, 0)
        r.sel:SetWidth(3)
        r.sel:Hide()
        r.glow = r:CreateTexture(nil, "BORDER")
        r.glow:SetColorTexture(1, 1, 1, 1)
        r.glow:SetSize(22, 22)
        r.glow:SetPoint("LEFT", 6, 0)
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(20, 20)
        r.icon:SetPoint("LEFT", 7, 0)
        r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        r.name = S.Text(r, 12, S.C.text)
        r.name:SetPoint("LEFT", r.icon, "RIGHT", 8, 0)
        r.name:SetWidth(190)
        r.name:SetJustifyH("LEFT")
        r.name:SetWordWrap(false)
        -- Columns from the right: price, item levels gained, score.
        r.gain = S.Text(r, 11, { 0.45, 0.95, 0.55 })
        r.gain:SetPoint("RIGHT", -104, 0)
        r.gain:SetWidth(54)
        r.gain:SetJustifyH("RIGHT")
        r.score = S.Text(r, 12, { 1, 0.82, 0.25 })
        r.score:SetPoint("RIGHT", -162, 0)
        r.score:SetWidth(56)
        r.score:SetJustifyH("RIGHT")
        r.meter = Paint(S.Tex(r, "ARTWORK"), GOLD, 0.45)       -- one flat bar: this listing's score against the best in its slot
        r.meter:SetPoint("BOTTOMLEFT", 35, 1)
        r.meter:SetHeight(2)
        r.meter:Hide()
        r.price = S.Text(r, 12, { 1, 0.82, 0.25 })
        r.price:SetPoint("RIGHT", -4, 0)
        r.price:SetJustifyH("RIGHT")
        r.price:SetWidth(96)
        -- Hovering previews an item. Clicking one keeps it selected, so the mouse can leave the row (and cross
        -- others on the way to the Find button) without the pane changing; click it again to let go.
        r:SetScript("OnEnter", function(b)
            if b.header or not b.entry then return end
            b.hl:Show()
            if M.pinnedKey then return end
            M.picked = true
            M:ShowDetail(b.entry)
            for _, other in ipairs(p.rows) do other.sel:SetShown(other == b) end
        end)
        r:SetScript("OnLeave", function(b) b.hl:SetShown(M.PinnedRow(b)) end)
        r:SetScript("OnClick", function(b)
            if b.link and IsModifiedClick and IsModifiedClick("CHATLINK") and ChatEdit_InsertLink then
                ChatEdit_InsertLink(b.link)
                return
            end
            if b.header or not b.entry then return end
            M.pinnedKey = (M.pinnedKey ~= b.entry.key) and b.entry.key or nil
            M.picked = true
            M:ShowDetail(b.entry)
            for _, other in ipairs(p.rows) do
                other.sel:SetShown(other == b)
                other.hl:SetShown(M.PinnedRow(other) or other == b)
            end
        end)
        r:Hide()
        p.rows[i] = r
    end
    -- Flat colors only: a quiet gold wash on hover and behind the slot headers.
    for _, r in ipairs(p.rows) do
        r.hl:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.12)
        r.hbg:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.07)
        r.meter:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.45)
    end
    -- Item data arrives asynchronously; refresh the open panel as it lands.
    p:SetScript("OnShow", function(f)
        f:RegisterEvent("ITEM_DATA_LOAD_RESULT")
        pcall(f.RegisterEvent, f, "BAG_UPDATE_DELAYED")
        M:HookWindows()
        M:BringToFront()
        M.mouseDown = true          -- a press already under way is the one that opened it
        f.filterSig = M.FilterSignature()
        f.fade = 0
        f:SetAlpha(0)
        f.scroll:SetVerticalScroll(0)
        M:RefreshUpgrades()
    end)
    p:SetScript("OnHide", function(f)
        M.pinnedKey, M.picked = nil, nil
        if T.GearAdvisor.Overview then T.GearAdvisor.Overview.Reset() end
        f:UnregisterEvent("ITEM_DATA_LOAD_RESULT")
        pcall(f.UnregisterEvent, f, "BAG_UPDATE_DELAYED")
    end)
    -- The AH keeps its filters in a plain table with no event when they change (the level range is
    -- stored when you press Search), so while the list is open, look for a change twice a second.
    local waited = 0
    p:SetScript("OnUpdate", function(f, elapsed)
        M:TrackFront(f)
        if f.fade then            -- a short fade-in when the window opens
            f.fade = math.min(1, f.fade + (elapsed or 0) / 0.18)
            f:SetAlpha(f.fade)
            if f.fade >= 1 then f.fade = nil end
        end
        waited = waited + (elapsed or 0)
        if waited < 0.5 then return end
        waited = 0
        local sig = M.FilterSignature()
        if sig ~= f.filterSig then
            f.filterSig = sig
            M:RefreshUpgrades()
        end
    end)
    -- Items load all over the game; only the ones this window asked for are a reason to work the list out
    -- again. The bags changing is one too: what you own is listed.
    p:SetScript("OnEvent", function(_, event, id, ok)
        if event ~= "ITEM_DATA_LOAD_RESULT" or Items.Result(id, ok) then M:ScheduleUpgradeRefresh() end
    end)
    -- Gear, level or talents changed: every score is different now.
    local Api = T.GearAdvisor.Api
    if Api and Api.RegisterCallback then Api.RegisterCallback("SCORES_CHANGED", function() M:ScheduleUpgradeRefresh() end) end
    p:Hide()
    self.upgradePanel = p
    return p
end

function M:ScheduleUpgradeRefresh()
    if self.upgradeTimer then return end
    self.upgradeTimer = true
    C_Timer.After(0.4, function()
        M.upgradeTimer = nil
        if M.upgradePanel and M.upgradePanel:IsShown() then M:RefreshUpgrades() end
    end)
end

-- Colour the heading the list is sorted by and show its direction (v = high to low, ^ = low to high).
local SORT_DEFAULT_DESC = { NAME = false, BIGGEST = true, GAIN = true, CHEAPEST = false }
function M:UpdateHeaders()
    local p = self.upgradePanel
    if not (p and p.heads) then return end
    local base, rev = M.SortBase(T.db.market and T.db.market.upgradeSort)
    for _, h in ipairs(p.heads) do
        if h.key == base then
            local desc = SORT_DEFAULT_DESC[base]
            if rev then desc = not desc end
            h.text:SetText(h.label .. (desc and " v" or " ^"))
            h.text:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
        else
            h.text:SetText(h.label)
            h.text:SetTextColor(S.C.muted[1], S.C.muted[2], S.C.muted[3])
        end
    end
end

function M:SetView(view)
    T.db.market.upgradeView = view
    self:RefreshUpgrades()
end

-- Open an item from the Character view in the list, kept selected, with its slot's heading at the top.
function M:ShowInList(e)
    self.pinnedKey, self.picked, self.detailEntry = e.key, true, e
    self:SetView("LIST")
    local p = self.upgradePanel
    for i, r in ipairs(p.rows) do
        if r.entry and GROUP_OF[r.entry.loc] == GROUP_OF[e.loc] then
            local max = math.max(0, p.content:GetHeight() - p.scroll:GetHeight())
            p.scroll:SetVerticalScroll(math.min(max, (i - 2) * ROW_H))
            return
        end
    end
end

function M:RefreshUpgrades()
    local p = self.upgradePanel
    if not (p and p:IsShown()) then return end
    local store = self.Store()
    local maxGold = Num(T.db.market.upgradeMaxGold) and T.db.market.upgradeMaxGold or 0
    if p.price and not (p.price.HasFocus and p.price:HasFocus()) then
        p.price:SetText(maxGold > 0 and (maxGold == math.floor(maxGold) and ("%d"):format(maxGold) or tostring(maxGold)) or "")
    end
    if p.priceHint and p.price then p.priceHint:SetShown((p.price:GetText() or "") == "") end
    self:UpdateHeaders()
    local character = T.db.market.upgradeView == "CHARACTER"
    local list, pending, hidden, filters, beaten, worse, skillHidden = {}, 0, 0, nil, 0, 0, 0
    do
        local ok, l, n, _, h, f, b, w, sk = pcall(self.FindAll, self,
            character and (T.db.market.overviewSort or "BIGGEST") or nil)
        if ok then list, pending, hidden, filters, beaten, worse, skillHidden = l, n or 0, h or 0, f, b or 0, w or 0, sk or 0
        elseif T.ReportError then T:ReportError(l) end
    end
    -- A request the game never answers is only repeated by a refresh, and nothing else may cause one.
    if pending > 0 and not self.askTimer then
        self.askTimer = true
        C_Timer.After(ASK_AGAIN, function()
            M.askTimer = nil
            M:RefreshUpgrades()
        end)
    end
    local _, build, buildWhy = M.RoleWeights(select(2, UnitClass("player")))
    p.build:SetText(build and ("Scored as |cffffffff%s|r (%s)"):format(build, ROLE_WHY[buildWhy] or "assumed, pick one in settings") or "")
    local source = T.db.market.upgradeSource or "ALL"
    for _, b in ipairs(p.sources or {}) do
        local on = b.key == source
        b.bg:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], on and 0.42 or 0.12)
        b.text:SetTextColor(on and 1 or GOLD[1], on and 1 or GOLD[2], on and 1 or GOLD[3])
    end
    if p.equip then
        local Equip = T.GearAdvisor.Equip
        local ok, count = pcall(function() return Equip and Equip.Count and Equip.Count() or 0 end)
        count = ok and Num(count) and count or 0
        p.equip:SetShown(count > 0)
        p.equip.text:SetText(count == 1 and "Equip 1 upgrade" or ("Equip %d upgrades"):format(count))
    end
    for _, b in ipairs(p.views) do
        local on = (b.key == "CHARACTER") == character
        b.bg:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], on and 0.42 or 0.12)
        b.text:SetTextColor(on and 1 or GOLD[1], on and 1 or GOLD[2], on and 1 or GOLD[3])
    end
    local wantsAuction = source == "ALL" or source == "AUCTION"
    local empty = #list == 0 and (wantsAuction and not Num(store.scanned) and "Scan the auction house first"
        or source == "CRAFT" and "Nothing you can craft is an upgrade"
        or source == "OWNED" and "Nothing you own is an upgrade"
        or hidden > 0 and "No gear matches the AH filters"
        or maxGold > 0 and ("No gear under %s gold"):format(maxGold == math.floor(maxGold) and ("%d"):format(maxGold) or tostring(maxGold))
        or "No gear upgrades found") or nil
    p.list:SetShown(not character)
    p.status:ClearAllPoints()
    if #list == 0 and not character then p.status:SetPoint("CENTER", p.scroll, "CENTER", 0, 0)
    else p.status:SetPoint("RIGHT", p.views[2], "LEFT", -10, 0) end
    p.status:SetText(pending > 0 and ("Loading item data (%d left)..."):format(pending) or not character and empty or "")
    if not wantsAuction then
        p.foot:SetText(source == "CRAFT" and "Gear your professions can make, from the recipes Tempus has read. Material costs come from your last auction scan."
            or "Gear in your bags and bank, and unbound gear your other characters hold, that would improve this character.")
    elseif not Num(store.scanned) then
        p.foot:SetText("No auction scan yet: scan the auction house to add its listings. Gear you can craft or already own is listed.")
    else
        p.foot:SetText(M.FootText(time() - store.scanned, filters and M.FilterSummary(filters) or nil, beaten, worse, skillHidden,
            character and T.db.market.overviewSort ~= "VALUE" and "Ranked by how much your stats improve." or nil))
    end
    if character then
        T.GearAdvisor.Overview.Refresh(p, list, empty)
        return
    end
    if T.GearAdvisor.Overview then T.GearAdvisor.Overview.Hide() end
    self:FillList(list)
end

function M:FillList(list)
    local p = self.upgradePanel
    local layout = M.Layout(list)
    local maxRank = {}
    for _, e in ipairs(layout) do
        if not e.header and Num(e.rank) then
            local g = GROUP_OF[e.loc]
            maxRank[g] = math.max(maxRank[g] or 0, e.rank)
        end
    end
    -- The item in the pane: the one you hovered or clicked while it is still listed, else the best deal, so
    -- the window opens on something useful. Until you pick one it moves on as better items finish loading.
    local sel, best
    for _, e in ipairs(layout) do
        if not e.header then
            if self.picked and self.detailEntry and e.key and e.key == self.detailEntry.key then sel = e end
            if not best or (Num(e.rank) and (not Num(best.rank) or e.rank > best.rank)) then best = e end
        end
    end
    if not sel then
        self.pinnedKey, self.picked = nil, nil          -- the kept item left the list
        sel = best
    end
    self:ShowDetail(sel)
    for i, r in ipairs(p.rows) do
        local e = layout[i]
        if e and e.header then
            r.itemID, r.link, r.entry = nil, nil, nil
            r.icon:Hide(); r.gain:SetText(""); r.score:SetText(""); r.price:SetText("")
            r.glow:Hide(); r.meter:Hide(); r.sel:Hide(); r.hl:Hide(); r.stripe:Hide()
            r.hbg:Show(); r.hline:Show()
            r.name:SetText(e.header)
            r.price:SetText(("|cff8A93A0%d|r"):format(e.count))
            r.name:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
            r.header = true
            r:Show()
        elseif e then
            r.header = nil
            r.hbg:Hide(); r.hline:Hide()
            r.stripe:SetShown(i % 2 == 0)
            r.icon:Show()
            r.glow:SetVertexColor(QualityColor(e.quality))
            r.glow:Show()
            local top = maxRank[GROUP_OF[e.loc]]
            if top and top > 0 and Num(e.rank) then
                r.meter:SetWidth(math.max(2, (WIDTH - 20 - 39) * (e.rank / top)))
                r.meter:Show()
            else
                r.meter:Hide()
            end
            r.sel:SetShown(sel == e)
            r.hl:SetShown(M.PinnedRow(r))
            r.name:SetTextColor(S.C.text[1], S.C.text[2], S.C.text[3])
            r.itemID, r.entry = e.id, e
            local name, link, _, _, _, _, _, _, _, icon = (C_Item and C_Item.GetItemInfo or GetItemInfo)(e.id)
            link = FullLink(e.link) or link
            r.link = link
            r.icon:SetTexture(icon or (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(e.id)) or 134400)
            r.name:SetText(link or name or ("item:" .. e.id))
            r.gain:SetText(("%+d ilvl"):format(e.gain))
            r.score:SetText(Num(e.pct) and T.GearAdvisor.Judge.PercentText(e.pct) or Num(e.useful) and ("%+.1f"):format(e.useful) or "")
            r.price:SetText(M.SourceText(e, T.db.market.staleDays))
            r:Show()
        else
            r.itemID, r.link, r.header, r.entry = nil, nil, nil, nil
            r:Hide()
        end
    end
    p.content:SetHeight(math.max(1, #layout * ROW_H))
    local max = math.max(0, #layout * ROW_H - VISIBLE * ROW_H)
    if p.scroll:GetVerticalScroll() > max then p.scroll:SetVerticalScroll(max) end
    p.scroll.UpdateThumb()
end

-- The line under the list: how old the scan is, how the list is ranked, and what was left out and why. Kept
-- short enough for two lines of the window.
function M.FootText(scanned, filterSummary, beaten, worse, skillHidden, ranking)
    if not scanned then return "" end
    local age = scanned >= 86400 and (math.floor(scanned / 86400) .. " d") or scanned >= 3600
        and (math.floor(scanned / 3600) .. " h") or (math.floor(scanned / 60) .. " min")
    local text = ("Scanned %s ago. "):format(age) .. (ranking or "Ranked by how much your stats improve for the price.")
    if filterSummary then text = text .. " AH filters: " .. filterSummary .. "." end
    local out = {}
    if beaten > 0 then out[#out + 1] = beaten .. " no better than what you carry" end
    if worse > 0 then out[#out + 1] = worse .. " worse for your build" end
    if skillHidden > 0 then out[#out + 1] = skillHidden .. " needing a profession you lack" end
    if #out > 0 then text = text .. " Left out: " .. table.concat(out, ", ") .. "." end
    return text
end

-- The best set of purchases for a budget (copper), from every upgrade in the scan. Returns the
-- plan { picks, cost, worth } and how many listings are still waiting on item data.
function M:BuildPlan(budget)
    local list, pending = self:FindUpgrades(true)
    local cands, groups = {}, {}
    for _, g in ipairs(GROUPS) do groups[#groups + 1] = g[1] end
    for _, e in ipairs(list) do
        if Num(e.worth) then
            cands[#cands + 1] = { id = e.id, group = GROUP_OF[e.loc], price = e.price, worth = e.worth, entry = e }
        end
    end
    return T.GearAdvisor.Budget.Plan(cands, budget, groups, Dual), pending
end

-- /tempus gearplan [gold]: print the plan. No amount means the Budget plan setting, or all the gold you carry.
function M:PrintPlan(gold)
    local store = self.Store()
    if not Num(store.scanned) then T:Print("scan the auction house first.") return end
    local setting = T.db.market and Num(T.db.market.planGold) and T.db.market.planGold > 0 and T.db.market.planGold or nil
    local budget = Num(gold) and gold * 10000 or setting and setting * 10000 or Call(GetMoney) or 0
    local plan, pending = self:BuildPlan(budget)
    if #plan.picks == 0 then
        T:Print("nothing in the last scan is worth buying for %s.", M.MoneyText(budget))
        return
    end
    T:Print("Gear Advisor plan for %s (nothing is bought for you):", M.MoneyText(budget))
    local perGroup = {}
    for _, c in ipairs(plan.picks) do
        perGroup[c.group] = (perGroup[c.group] or 0) + 1
        local name, link = (C_Item and C_Item.GetItemInfo or GetItemInfo)(c.id)
        T:Print("  %s: %s  %s  (+%.1f)", GROUP_LABEL[c.group] or c.group, link or name or ("item:" .. c.id), M.MoneyText(c.price), c.worth)
    end
    T:Print("Total %s for about +%.1f. Gains are added item by item, so items that share stats can overlap.", M.MoneyText(plan.cost), plan.worth)
    for group, n in pairs(perGroup) do
        if n > 1 then
            T:Print("The second %s is measured against the same slot as the first, so its gain is a rough guess.", (GROUP_LABEL[group] or group):lower())
        end
    end
    if pending > 0 then T:Print("%d listings are still loading item data; run it again in a moment.", pending) end
end

-- Open a search for an item in the auction house window (the same search its own search bar runs), so you
-- see the live listings and buy with Blizzard's own Buy button. Spends nothing and buys nothing.
function M:FindAtAuctionHouse(name)
    local ah = AuctionHouseFrame
    if not (ah and ah.IsShown and ah:IsShown()) then
        T:Print("open the auction house first, then click Find.")
        return false
    end
    if type(name) ~= "string" or name == "" then
        T:Print("that item's name is not loaded yet; try again in a moment.")
        return false
    end
    local mode = AuctionHouseFrameDisplayMode and AuctionHouseFrameDisplayMode.Buy
    if mode and ah.SetDisplayMode then pcall(ah.SetDisplayMode, ah, mode) end
    local bar = ah.SearchBar
    if not (bar and bar.SetSearchText and bar.StartSearch) then
        T:Print("this auction house window has no search bar to use.")
        return false
    end
    local ok = pcall(bar.SetSearchText, bar, name) and pcall(bar.StartSearch, bar)
    if not ok then T:Print("the auction house search could not start.") end
    return ok and true or false
end

-- True for the row holding the item the player clicked to keep selected.
function M.PinnedRow(row)
    return M.pinnedKey ~= nil and row.entry and row.entry.key == M.pinnedKey or false
end

-- The window opens in front of everything, but does not stay there: click another window, or open one, and
-- Gear Advisor goes a layer below it. It comes forward again when you click it, or once every window it went
-- under is closed. `self.over` holds the windows it is under; empty means it is in front.
local STRATA = { "BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN", "FULLSCREEN_DIALOG", "TOOLTIP" }
local LAYER = {}
for i, name in ipairs(STRATA) do LAYER[name] = i end

function M:ApplyPanelStrata()
    local p = self.upgradePanel
    local layer = LAYER.FULLSCREEN
    for window in pairs(self.over) do
        layer = math.min(layer, math.max(1, (LAYER[window:GetFrameStrata()] or layer) - 1))
    end
    p:SetFrameStrata(STRATA[layer])
end

function M:BringToFront()
    self.over = {}
    self:ApplyPanelStrata()
    self.upgradePanel:Raise()
end

function M:PutBehind(window)
    local p = self.upgradePanel
    if not (p and p:IsShown()) or self.over[window] then return end
    self.over[window] = true
    self:ApplyPanelStrata()
end

-- The window under the mouse: the outermost frame around what the mouse is on that acts as a window (the game
-- raises it on a click, or Escape closes it). nil for the world, action bars, unit frames and the like.
local function WindowUnderMouse(p)
    local f = GetMouseFoci and GetMouseFoci()[1] or (GetMouseFocus and GetMouseFocus())
    local window
    while f and f ~= UIParent do
        if f == p then return p end
        if f.IsForbidden and f:IsForbidden() then return window end
        local name = f.GetName and f:GetName()
        if (f.IsToplevel and f:IsToplevel()) or f == AuctionHouseFrame or (name and tContains(UISpecialFrames, name)) then window = f end
        f = f:GetParent()
    end
    return window
end

-- Called every frame while the window is open. Frames that eat clicks (rows, buttons) never tell the window,
-- so this watches the mouse itself, once per press.
function M:TrackFront(p)
    local ah = AuctionHouseFrame
    local buying = ah and ah:IsShown() and ah.BuyDialog and ah.BuyDialog:IsShown()
    if buying then self:PutBehind(ah) end                -- never cover the buy confirmation
    local closed = false
    for window in pairs(self.over) do
        if not window:IsVisible() then
            self.over[window] = nil
            closed = true
        end
    end
    if closed then
        if next(self.over) then self:ApplyPanelStrata() else self:BringToFront() end
    end
    local down = IsMouseButtonDown("LeftButton") or IsMouseButtonDown("RightButton")
    local pressed = down and not self.mouseDown
    self.mouseDown = down
    if not down then self.steppedBack = nil end
    if not pressed then return end
    local window = WindowUnderMouse(p)
    if window == p then
        if next(self.over) and not buying then self:BringToFront() end
    elseif window then
        self.steppedBack = not next(self.over)           -- this very press sent it back (see ToggleUpgrades)
        self:PutBehind(window)
    end
end

function M:HideUpgrades()
    if self.upgradePanel then self.upgradePanel:Hide() end
end

-- Where the window opens: where you left it, else beside the auction house if it is open, else centred.
function M:PlaceUpgradePanel(p)
    p:ClearAllPoints()
    local pos = T.db.market and T.db.market.upgradePos
    if type(pos) == "table" and pos[1] then
        p:SetPoint(pos[1], UIParent, pos[2] or pos[1], pos[3] or 0, pos[4] or 0)
    elseif AuctionHouseFrame and AuctionHouseFrame.IsShown and AuctionHouseFrame:IsShown() then
        p:SetPoint("TOPLEFT", AuctionHouseFrame, "TOPRIGHT", 6, 0)
    else
        p:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
end

function M:ToggleUpgrades()
    local p = self:BuildUpgradePanel()
    if p:IsShown() then
        -- Under another window it comes forward instead of closing, unless it was in front until the click on
        -- the button that got here.
        if next(self.over) and not self.steppedBack then self:BringToFront() else p:Hide() end
        return
    end
    self:PlaceUpgradePanel(p)
    p:Show()
end

-- A window that opens goes in front of Gear Advisor: the game's own panels, and the ones that open without
-- ShowUIPanel. Windows are made when first needed, so this looks again each time Gear Advisor opens.
local hooked = {}
function M:HookWindows()
    if not hooked.panels and hooksecurefunc and ShowUIPanel then
        hooked.panels = true
        hooksecurefunc("ShowUIPanel", function(window)
            if window and window:IsShown() then M:PutBehind(window) end
        end)
    end
    for _, name in ipairs({ "AuctionHouseFrame", "TempusOptionsFrame", "TempusBagsFrame" }) do
        local window = _G[name]
        if window and not hooked[window] then
            hooked[window] = true
            window:HookScript("OnShow", function(f) M:PutBehind(f) end)
        end
    end
end

function M:EnsureUpgradeButton(scanButton)
    self:HookWindows()
    if self.upgradeButton or not scanButton then return end
    local ok, b = pcall(CreateFrame, "Button", "TempusUpgradesButton", AuctionHouseFrame, "UIPanelButtonTemplate")
    if not (ok and b) then return end
    b:SetSize(110, 22)
    b:SetPoint("LEFT", scanButton, "RIGHT", 4, 0)
    if b.SetFrameLevel and scanButton.GetFrameLevel then b:SetFrameLevel(scanButton:GetFrameLevel()) end
    b:SetText("Gear Advisor")
    b:SetScript("OnClick", function() M:ToggleUpgrades() end)
    local SK = T.Skins
    if SK and SK.On and SK.Button and SK:On("windows") then pcall(SK.Button, SK, b) end
    self.upgradeButton = b
end
