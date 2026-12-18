-- Gear Advisor judge: how much one item would upgrade the whole character, for the build being played.
-- Pure logic over a context (no game calls), so every rule is tested outside the client. Api.lua builds
-- the context from the game and exposes the result to tooltips, loot windows, other addons and the group.
--
-- The score of an item is the sum of its stats times the build's weights. The character score is the
-- score of everything worn, so "+4.2%" means the whole character gets 4.2% better by the same measure,
-- whatever slot the item takes. Scores only compare within one character: use upgradePct across people.
local _, T = ...
local GA = T.GearAdvisor or {}
T.GearAdvisor = GA
local J = {}
GA.Judge = J

local R = GA.EquipRules
local Sc = GA.Scoring

local MAIN, OFF, RANGED = R.MAIN, R.OFF, 18
J.WORN_SLOTS = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18 }   -- no shirt (4), no tabard (19)
J.MAX_PCT = 999.9

-- Reasons an item cannot be scored (the same names the group protocol uses).
J.REASONS = { "NOT_CACHED", "NOT_USABLE", "NOT_EQUIPPABLE", "NOT_READY", "BAD_LINK", "ERROR" }

local function isNumber(v) return type(v) == "number" and v == v end

-- The score of a stat table. `ranged` scores a ranged weapon's DPS at the ranged weight.
function J.StatsScore(stats, weights, ranged)
    if not stats then return 0 end
    local w = Sc.ForItem(weights, ranged)
    local total = 0
    for key, amount in pairs(stats) do
        local weight = w[key]
        if weight and isNumber(amount) then total = total + amount * weight end
    end
    return total
end

local function Merge(into, from)
    for key, amount in pairs(from or {}) do
        if isNumber(amount) then into[key] = (into[key] or 0) + amount end
    end
end

-- The item string inside a link, to tell "the same item" apart from "the same base item".
function J.ItemString(link)
    if type(link) ~= "string" then return nil end
    return link:match("item:[%-%d:]*") or nil
end

-- The enchant on a link: the second field of its item string (item:ID:ENCHANT:...). nil when there is none.
function J.EnchantID(link)
    if type(link) ~= "string" then return nil end
    local enchant = tonumber(link:match("item:%-?%d+:(%d+)"))
    if enchant and enchant ~= 0 then return enchant end
    return nil
end

local SLOT_NAMES = {
    [1] = "Head", [2] = "Neck", [3] = "Shoulders", [5] = "Chest", [6] = "Waist", [7] = "Legs", [8] = "Feet",
    [9] = "Wrists", [10] = "Hands", [11] = "Ring", [12] = "Ring", [13] = "Trinket", [14] = "Trinket",
    [15] = "Back", [16] = "Main hand", [17] = "Off hand", [18] = "Ranged",
}

-- Warnings and perks are one tooltip line each, so a long set name is cut rather than wrapped. The cut
-- never lands inside a multi-byte character.
local MAX_SET_NAME = 40
local function SetName(info)
    local name = info.setName
    if type(name) ~= "string" or name == "" then return nil end
    if #name <= MAX_SET_NAME then return name end
    local cut = MAX_SET_NAME - 3
    while cut > 0 do
        local nextByte = name:byte(cut + 1)
        if nextByte < 128 or nextByte >= 192 then break end
        cut = cut - 1
    end
    return name:sub(1, cut) .. "..."
end

local function SetOf(info)
    local id = info and info.setID
    if isNumber(id) and id ~= 0 then return id end
    return nil
end

-- Facts the score does not price: set bonuses and enchants. They are reported, never valued, so the
-- percent stays an honest sum of stats. `replaces` is the chosen option's slots.
local function Extras(info, worn, replaces)
    local warnings, perks = {}, {}
    local count = {}
    for _, slot in ipairs(J.WORN_SLOTS) do
        local set = worn[slot] and SetOf(worn[slot].info)
        if set then count[set] = (count[set] or 0) + 1 end
    end
    local newSet = SetOf(info)
    local others = newSet and count[newSet] or 0   -- pieces of the new item's set that stay on
    local broken, enchantedSlot = {}, nil
    for _, slot in ipairs(replaces) do
        local w = worn[slot]
        if w then
            local set = SetOf(w.info)
            if set and set == newSet then
                others = others - 1
            elseif set and count[set] >= 2 and not broken[set] then
                broken[set] = true   -- a two-hander taking off two pieces of one set is one warning
                local name = SetName(w.info)
                if name then
                    warnings[#warnings + 1] = ("Breaks %s: you wear %d of it"):format(name, count[set])
                else
                    warnings[#warnings + 1] = ("Breaks a set: you wear %d pieces"):format(count[set])
                end
            end
            if not enchantedSlot and J.EnchantID(w.link) then enchantedSlot = slot end
        end
    end
    if enchantedSlot then
        warnings[#warnings + 1] = ("Your %s is enchanted; the enchant is lost"):format(
            (SLOT_NAMES[enchantedSlot] or "item"):lower())
    end
    if newSet and others >= 1 then
        local name = SetName(info)
        if name then
            perks[#perks + 1] = ("%s: %d of it worn with this"):format(name, others + 1)
        else
            perks[#perks + 1] = ("A set: %d pieces worn with this"):format(others + 1)
        end
    end
    return warnings, perks
end

local function SameItem(a, b)
    local x, y = J.ItemString(a), J.ItemString(b)
    return x ~= nil and x == y
end

-- The first slot among an option's that holds exactly this item, or nil.
local function Holds(option, worn, link)
    for _, slot in ipairs(option.replaces) do
        if worn[slot] and SameItem(worn[slot].link, link) then return slot end
    end
end

-- Which slots a new item would take, as a list of options. An option is { replaces = { slot, ... } }: the
-- slots whose items stop being worn if this option is chosen. The item goes in the first of them, unless
-- the option names another `slot`. `mainIsTwoHand` says the worn main hand is a two-hander (it fills both
-- hands).
local function Options(loc, dual, mainIsTwoHand)
    if loc == "INVTYPE_2HWEAPON" then return { { replaces = { MAIN, OFF } } } end
    if loc == "INVTYPE_WEAPON" then
        if dual and not mainIsTwoHand then return { { replaces = { MAIN } }, { replaces = { OFF } } } end
        return { { replaces = { MAIN } } }
    end
    if loc == "INVTYPE_WEAPONMAINHAND" then return { { replaces = { MAIN } } } end
    if loc == "INVTYPE_SHIELD" or loc == "INVTYPE_HOLDABLE" or loc == "INVTYPE_WEAPONOFFHAND" then
        -- The two-hander comes off, but the item still sits in the off hand: the main hand is left empty.
        if mainIsTwoHand then return { { replaces = { MAIN, OFF }, slot = OFF } } end
        return { { replaces = { OFF } } }
    end
    local slots = R.SLOTS[loc]
    if not slots then return nil end
    local out = {}
    for _, slot in ipairs(slots) do out[#out + 1] = { replaces = { slot } } end
    return out
end

-- ctx:
--   ready, class, level, role (code), roleLabel, tank (bool: a shield tank), weights (stat -> weight), dual (bool)
--   worn(slot) -> link or nil
--   stats(link) -> { ITEM_MOD_* = amount } or nil when the item is not loaded yet
--   info(link) -> { itemID, classID, subClassID, equipLoc, minLevel, unique, setID, setName } or nil when
--                 not loaded yet (setID and setName only for set pieces; setName may be missing)
--   canUse(info) -> bool   (armor and weapon types; level is reported, not enforced)
-- `spare` says the link is a copy the character does not wear (in the bags, a reward, loot). A copy of a worn
-- item is then judged for the slots that do not hold the worn one, so a second identical ring can be worth
-- wearing; without it the link is taken for the worn item itself.
-- Returns a result table, or nil and a reason from J.REASONS. The result has `incomplete = true` when a worn
-- item was not loaded yet: it counted as nothing, so the numbers are too high and should not be kept.
function J.Evaluate(ctx, link, spare)
    if type(link) ~= "string" or not link:find("item:", 1, true) then return nil, "BAD_LINK" end
    if not (ctx and ctx.ready and ctx.weights) then return nil, "NOT_READY" end
    local info = ctx.info(link)
    if not info then return nil, "NOT_CACHED" end
    local loc = info.equipLoc
    if type(loc) ~= "string" or not R.SLOTS[loc] or loc == "INVTYPE_BODY" then return nil, "NOT_EQUIPPABLE" end
    if not ctx.canUse(info) then return nil, "NOT_USABLE" end
    if loc == "INVTYPE_WEAPONOFFHAND" and not ctx.dual then return nil, "NOT_USABLE" end
    local stats = ctx.stats(link)
    if not stats then return nil, "NOT_CACHED" end

    local weights = ctx.weights
    local ranged = loc == "INVTYPE_RANGED" or loc == "INVTYPE_RANGEDRIGHT" or loc == "INVTYPE_THROWN"

    -- What is worn, slot by slot.
    local worn = {}
    local characterScore = 0
    local incomplete
    for _, slot in ipairs(J.WORN_SLOTS) do
        local wornLink = ctx.worn(slot)
        if wornLink then
            -- Stats are asked for only once the item has loaded, as for the new item: before that the game
            -- may hand back an empty list, which the context would keep.
            local wornInfo = ctx.info(wornLink)
            local st = wornInfo and ctx.stats(wornLink)
            if not st then incomplete, st = true, {} end
            local score = J.StatsScore(st, weights, slot == RANGED)
            worn[slot] = { link = wornLink, stats = st, score = score, info = wornInfo }
            characterScore = characterScore + score
        end
    end
    local main, off = worn[MAIN], worn[OFF]
    local mainIsTwoHand = main and main.info and main.info.equipLoc == "INVTYPE_2HWEAPON" or false

    local itemScore = J.StatsScore(stats, weights, ranged)
    if itemScore < 0 then itemScore = 0 end

    local options = Options(loc, ctx.dual, mainIsTwoHand)
    if not options then return nil, "NOT_EQUIPPABLE" end

    -- Exactly this item already worn: nothing to compare. A spare copy still has the slots that do not hold
    -- the worn one, unless only one of it can be worn.
    local held
    for _, option in ipairs(options) do
        held = Holds(option, worn, link)
        if held then break end
    end
    if held then
        local free = {}
        if spare and not info.unique then
            for _, option in ipairs(options) do
                if not Holds(option, worn, link) then free[#free + 1] = option end
            end
        end
        if #free == 0 then
            return {
                status = "OK", upgradePct = 0, upgrade = 0, itemScore = itemScore, equippedScore = itemScore,
                equippedLink = worn[held].link, slot = held, equipped = not spare, spec = ctx.role, specName = ctx.roleLabel,
                characterScore = characterScore, newCharacterScore = characterScore, itemID = info.itemID,
                equippedItemID = info.itemID, replaces = { held }, parts = {}, unscored = {}, estimate = true,
                warnings = {}, perks = {}, incomplete = incomplete,
            }
        end
        options = free
    end

    -- A unique item you wear can only replace itself (the same item in the other ring or trinket slot).
    if info.unique and info.itemID then
        local only = {}
        for _, option in ipairs(options) do
            for _, slot in ipairs(option.replaces) do
                local w = worn[slot]
                if w and w.info and w.info.itemID == info.itemID then only[#only + 1] = option break end
            end
        end
        local carriesIt = false
        for _, slot in ipairs(J.WORN_SLOTS) do
            local w = worn[slot]
            if w and w.info and w.info.itemID == info.itemID then carriesIt = true end
        end
        if carriesIt then
            if #only == 0 then return nil, "NOT_USABLE" end
            options = only
        end
    end

    -- The option that gives the most.
    local best
    for _, option in ipairs(options) do
        local old, top = 0, nil
        for _, slot in ipairs(option.replaces) do
            local w = worn[slot]
            if w then
                old = old + w.score
                if not top or w.score > top.score then top = w end
            end
        end
        local delta = itemScore - old
        if not best or delta > best.delta then
            best = { option = option, delta = delta, old = old, top = top }
        end
    end

    -- A shield tank is never told a two-hander helps.
    local note
    if loc == "INVTYPE_2HWEAPON" and ctx.tank and off and off.info and off.info.equipLoc == "INVTYPE_SHIELD" then
        if best.delta > 0 then best.delta = 0 end
        note = "A shield tank keeps the shield"
    elseif mainIsTwoHand and best.option.replaces[2] == OFF then
        note = "Takes off your two-hander"
    elseif loc == "INVTYPE_2HWEAPON" and off then
        note = (off.info and off.info.equipLoc == "INVTYPE_SHIELD") and "Also takes off your shield" or "Also takes off your off hand"
    end

    local oldStats = {}
    for _, slot in ipairs(best.option.replaces) do
        if worn[slot] then Merge(oldStats, worn[slot].stats) end
    end
    local weighted = Sc.ForItem(weights, ranged)
    local _, parts, unscored = Sc.Delta(stats, oldStats, weighted, isNumber)

    local pct
    if characterScore > 0 then pct = best.delta / characterScore * 100 else pct = best.delta > 0 and 100 or 0 end
    if pct > J.MAX_PCT then pct = J.MAX_PCT elseif pct < -J.MAX_PCT then pct = -J.MAX_PCT end

    local top = best.top
    local equippedItemID = top and top.info and top.info.itemID

    local requiredLevel
    if isNumber(info.minLevel) and isNumber(ctx.level) and info.minLevel > ctx.level then requiredLevel = info.minLevel end

    local warnings, perks = Extras(info, worn, best.option.replaces)

    return {
        status = "OK", upgradePct = pct, upgrade = best.delta, itemScore = itemScore, equippedScore = best.old,
        equippedLink = top and top.link, slot = best.option.slot or best.option.replaces[1], equipped = false,
        spec = ctx.role, specName = ctx.roleLabel,
        characterScore = characterScore, newCharacterScore = characterScore + best.delta, itemID = info.itemID,
        equippedItemID = equippedItemID, replaces = best.option.replaces, parts = parts, unscored = unscored,
        note = note, requiredLevel = requiredLevel, estimate = true, warnings = warnings, perks = perks,
        incomplete = incomplete,
    }
end

-- "+4.2%" / "-1.3%" / "0%" for display.
function J.PercentText(pct)
    if not isNumber(pct) then return "?" end
    if math.abs(pct) < 0.05 then return "0%" end
    return ("%+.1f%%"):format(pct)
end

-- Colors for a percent: green for a real upgrade, gray for a wash, red for a downgrade.
function J.PercentColor(pct)
    if not isNumber(pct) then return 0.6, 0.62, 0.68 end
    if pct >= 0.5 then return 0.4, 0.95, 0.5 end
    if pct <= -0.5 then return 1, 0.4, 0.4 end
    return 0.7, 0.72, 0.78
end
