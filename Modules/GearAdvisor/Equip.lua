-- Gear Advisor: put on the best gear carried. Plan() decides which item goes in which slot from scored items
-- alone, so the rules are tested outside the game; Run() does the equipping.
local _, T = ...
local GA = T.GearAdvisor or {}
T.GearAdvisor = GA
local E = {}
GA.Equip = E

local function Num(v) return type(v) == "number" and v == v and not (T.issecret and T.issecret(v)) end

-- Rings and trinkets have two slots, and any ring fits either.
local PARTNER = { [11] = 12, [12] = 11, [13] = 14, [14] = 13 }
local MAIN, OFF = 16, 17

-- The plan --------------------------------------------------------------------------------------------------------

-- Which carried items to put on. `scored` is a list of { link, result } with `result` from Api.ScoreItem.
-- An entry may carry `alt = { slot, upgrade, pct }`: what the item gives in its other slot (see Carried),
-- which is how a second ring or trinket finds a home once the first has taken the weaker slot.
-- Returns picks { link, slot, pct, upgrade, both }, best first. `both` marks an item that takes both hands.
-- Never picked: an item already worn, one that is not an upgrade, one that needs a higher level. One
-- supplied entry fills one slot, so two copies of a ring fill both ring slots only when both were supplied.
-- With a two-hander worn, a shield (or a held item, or an off-hand weapon) is planned together with the best
-- one-hander supplied, the one-hander first: the two are picked when together they beat the two-hander,
-- even if neither does alone. It is picked alone, leaving the main hand empty, only when no one-hander was
-- supplied.
function E.Plan(scored)
    local singles, wides = {}, {}
    local main, off     -- the one-hander and the off-hand item that would replace a worn two-hander
    for index, entry in ipairs(type(scored) == "table" and scored or {}) do
        local r = type(entry) == "table" and entry.result
        if type(r) == "table" and type(entry.link) == "string" and not r.equipped and not r.requiredLevel
            and Num(r.slot) and Num(r.upgrade) then
            local replaces = type(r.replaces) == "table" and r.replaces or {}
            local option = { index = index, link = entry.link, slot = r.slot, upgrade = r.upgrade, pct = r.upgradePct }
            if #replaces < 2 then
                if r.upgrade > 0 then singles[#singles + 1] = option end
                if r.slot == MAIN and (not main or r.upgrade > main.upgrade) then main = option end
            elseif r.slot == OFF then
                -- It goes in the off hand and the two-hander comes off.
                option.slots, option.score, option.total = replaces, r.itemScore, r.characterScore
                if not off or option.score > off.score then off = option end
            elseif r.upgrade > 0 then
                option.slots = replaces
                wides[#wides + 1] = option
            end
            local alt = entry.alt
            if #replaces < 2 and type(alt) == "table" and Num(alt.slot) and Num(alt.upgrade) and alt.upgrade > 0 then
                singles[#singles + 1] = { index = index, link = entry.link, slot = alt.slot, upgrade = alt.upgrade,
                    pct = alt.pct, second = true }
            end
        end
    end
    local function Before(a, b)
        if a.upgrade ~= b.upgrade then return a.upgrade > b.upgrade end
        if a.index ~= b.index then return a.index < b.index end
        return not a.second and b.second or false
    end
    if off and not main and off.upgrade > 0 then wides[#wides + 1] = off end
    table.sort(singles, Before)
    table.sort(wides, Before)

    -- Best first, each slot and each supplied item once.
    local bySlot, used = {}, {}
    for _, option in ipairs(singles) do
        if not bySlot[option.slot] and not used[option.index] then
            bySlot[option.slot], used[option.index] = option, true
        end
    end
    -- The one-hander is measured against the worn two-hander, and the off-hand item then adds all it is worth.
    local beside
    if off and main and off.score > 0 and main.upgrade + off.score > 0 then
        beside = { index = off.index, link = off.link, slot = OFF, upgrade = off.score,
            pct = Num(off.total) and off.total > 0 and off.score / off.total * 100 or nil }
        bySlot[MAIN], bySlot[OFF] = main, beside
    end
    -- An item that fills both hands is scored against both, so it wins unless a main hand and an off hand
    -- together give more.
    for _, wide in ipairs(wides) do
        local pair, free = 0, true
        for _, slot in ipairs(wide.slots) do
            local cur = bySlot[slot]
            if cur and cur.slots then free = false elseif cur then pair = pair + cur.upgrade end
        end
        if free and pair <= wide.upgrade then
            for _, slot in ipairs(wide.slots) do bySlot[slot] = wide end
        end
    end

    local picks, seen = {}, {}
    for _, option in pairs(bySlot) do
        if not seen[option] then
            seen[option] = true
            picks[#picks + 1] = option
        end
    end
    table.sort(picks, Before)
    -- The one-hander goes on ahead of the off-hand item beside it, so the two-hander is off by then.
    if beside and bySlot[OFF] == beside then
        local first, second
        for i, option in ipairs(picks) do
            if option == main then first = i elseif option == beside then second = i end
        end
        if second < first then table.insert(picks, second, table.remove(picks, first)) end
    end
    for i, option in ipairs(picks) do
        picks[i] = { link = option.link, slot = option.slot, pct = option.pct, upgrade = option.upgrade,
            both = option.slots and true or nil }
    end
    return picks
end

-- The bags ------------------------------------------------------------------------------------------------------

-- What the item worn in a slot is worth, 0 for an empty slot, nil when it cannot be told.
local function WornScore(Api, slot)
    local ok, link = pcall(GetInventoryItemLink, "player", slot)
    if not ok then return nil end
    if type(link) ~= "string" then return 0 end
    local r = Api.ScoreItem(link)
    return type(r) == "table" and Num(r.itemScore) and r.itemScore or nil
end

local function Unique(id)
    local fn = C_Item and C_Item.GetItemUniquenessByID
    if type(fn) ~= "function" then return false end
    local ok, unique = pcall(fn, id)
    return ok and unique == true
end

-- The { link, result } list for the gear in the bags, ready for Plan. Everything in the bags is a spare, so a
-- copy of a worn ring is judged for the other ring slot. Rings and trinkets also get `alt`: the score names
-- only the better of their two slots, and a second ring needs the other one. Unique items get none, since
-- two of them cannot be worn.
function E.Carried()
    local out = {}
    local Api, Sources = GA.Api, GA.Sources
    if not (Api and Api.ScoreItem and Sources and Sources.Owned) then return out end
    local worn = {}
    for _, item in ipairs(Sources.Owned()) do
        if item.source == "bags" then
            local result = Api.ScoreItem(item.link, true)
            if result then
                local entry = { link = item.link, result = result }
                local other = not result.equipped and Num(result.slot) and PARTNER[result.slot]
                if other and Num(result.itemScore) and not Unique(item.id) then
                    if worn[other] == nil then worn[other] = WornScore(Api, other) or false end
                    if worn[other] then
                        local upgrade = result.itemScore - worn[other]
                        local total = result.characterScore
                        entry.alt = { slot = other, upgrade = upgrade,
                            pct = Num(total) and total > 0 and upgrade / total * 100 or nil }
                    end
                end
                out[#out + 1] = entry
            end
        end
    end
    return out
end

function E.Count()
    return #E.Plan(E.Carried())
end

-- Equipping -----------------------------------------------------------------------------------------------------

-- Put on everything the plan holds. Returns how many items were sent to their slots. Swapping gear is
-- blocked in combat, so nothing is tried then.
function E.Run()
    if InCombatLockdown and InCombatLockdown() then
        T:Print("Gear Advisor: gear cannot be changed in combat.")
        return 0
    end
    local equip = (C_Item and C_Item.EquipItemByName) or EquipItemByName
    local percent = GA.Judge and GA.Judge.PercentText
    local names = {}
    if type(equip) == "function" then
        for _, pick in ipairs(E.Plan(E.Carried())) do
            -- An item that takes both hands is left to the game to place (a two-hander, or a shield that goes on
            -- alone and takes off a two-hander).
            local ok
            if pick.both then ok = pcall(equip, pick.link) else ok = pcall(equip, pick.link, pick.slot) end
            if ok then
                names[#names + 1] = percent and Num(pick.pct) and ("%s (%s)"):format(pick.link, percent(pick.pct)) or pick.link
            end
        end
    end
    if #names == 0 then
        T:Print("Gear Advisor: nothing in your bags is an upgrade.")
    else
        T:Print("Gear Advisor equipped %s.", table.concat(names, ", "))
    end
    return #names
end
