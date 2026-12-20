-- Gear Advisor judge, client side: reads the game into a context for Judge.Evaluate, caches results until
-- something that changes a score changes, and publishes the API other addons call (_G.TempusGearAdvisorAPI,
-- shaped like Sharpie's Gear Judge API so code written for one works with the other).
--
--   local API = _G.TempusGearAdvisorAPI
--   if API and API.IsReady() then
--       local result, reason = API.ScoreItem(itemLink)          -- result.upgradePct, result.specName, ...
--       API.ScoreItem(itemLink, true)                           -- a copy you do not wear: see Judge.Evaluate
--   end
--   API.RegisterCallback("SCORES_CHANGED", function() end)
--   API.RequestScores(itemLink, "RAID", nil, function(player, result) end)   -- see Group.lua
local _, T = ...
local GA = T.GearAdvisor or {}
T.GearAdvisor = GA
local A = { callbacks = {}, cache = {}, spareCache = {}, cacheSize = 0 }
GA.Api = A

A.API_VERSION = 1
local MAX_CACHE = 4000      -- an auction scan can hold well over a thousand pieces of gear; a small cache would be thrown away mid-list

local function Call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d, e, f, g = pcall(fn, ...)
    if ok then return a, b, c, d, e, f, g end
end

local function Num(v) return type(v) == "number" and v == v and not (T.issecret and T.issecret(v)) end

-- Builds that tank with a shield: their weights value block, and the judge never offers them a two-hander.
local SHIELD_TANK = { PROTECTION = true, ENHANCEMENT_TANK = true }

-- Callbacks ----------------------------------------------------------------------------------------

function A.RegisterCallback(event, fn)
    if type(event) ~= "string" or type(fn) ~= "function" then return false end
    local list = A.callbacks[event]
    if not list then list = {}; A.callbacks[event] = list end
    list[#list + 1] = fn
    return true
end

function A.Fire(event, ...)
    for _, fn in ipairs(A.callbacks[event] or {}) do
        local ok, err = pcall(fn, ...)
        if not ok and T.ReportError then T:ReportError(err) end
    end
end

-- The context --------------------------------------------------------------------------------------

local function InfoFor(link)
    local instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    local id, _, _, loc, _, classID, subClassID = Call(instant, link)
    if not Num(id) then return nil end
    loc = type(loc) == "string" and loc or ""
    -- Potions, reagents and the like are known for what they are at once: nothing more needs loading.
    if GA.Sources.NOT_GEAR[loc] then return { itemID = id, classID = classID, subClassID = subClassID, equipLoc = loc } end
    local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    -- The item set is the 16th value, past what Call hands back.
    local name, minLevel, setID
    if type(getInfo) == "function" then
        local ok
        ok, name, _, _, _, minLevel, _, _, _, _, _, _, _, _, _, _, setID = pcall(getInfo, link)
        if not ok then name = nil end
    end
    if not name then
        if C_Item and C_Item.RequestLoadItemDataByID then Call(C_Item.RequestLoadItemDataByID, id) end
        return nil
    end
    local uniqueOf = C_Item and C_Item.GetItemUniquenessByID
    local setName
    if Num(setID) and setID ~= 0 then
        -- Not every client can name a set: the judge then speaks of "a set".
        local named = Call((C_Item and C_Item.GetItemSetInfo) or GetItemSetInfo, setID)
        if type(named) == "string" and named ~= "" and not (T.issecret and T.issecret(named)) then setName = named end
    else
        setID = nil
    end
    return { itemID = id, classID = classID, subClassID = subClassID, equipLoc = loc,
        minLevel = Num(minLevel) and minLevel or nil, unique = uniqueOf and Call(uniqueOf, id) == true or false,
        setID = setID, setName = setName }
end

local function StatsFor(link)
    local fn = (C_Item and C_Item.GetItemStats) or GetItemStats
    if type(fn) ~= "function" then return nil end
    local ok, t = pcall(fn, link)
    if ok and type(t) == "table" then return t end
    return nil
end

-- The same readers, for a context built from someone else's saved gear (Alts.lua).
A.InfoFor, A.StatsFor = InfoFor, StatsFor

local function CanDual()
    local fn = (C_SpellBook and C_SpellBook.IsSpellKnown) or IsSpellKnown
    local known
    if fn then
        local ok, v = pcall(fn, 674)
        if ok and type(v) == "boolean" then known = v end
    end
    local _, class = UnitClass("player")
    return GA.EquipRules.CanDualWield(class, UnitLevel("player"), known)
end

-- The context is rebuilt only after something changed a score (see Invalidate): working out the build
-- reads the talent tree, which is too much to do on every tooltip.
function A.Context()
    if A.ctx then return A.ctx end
    local M = T.Market
    if not (T.db and T.db.market and M and M.RoleWeights and M.CanUse and GA.Judge) then return nil end
    local _, class = UnitClass("player")
    local level = Call(UnitLevel, "player")
    local weights, label, why, source, role = M.RoleWeights(class)
    if not weights then return nil end
    -- Worn gear and the stats of anything seen are remembered with the context: scoring a whole auction scan
    -- would otherwise read every worn item again for every listing. Equipment changes drop the context.
    local wornCache, statsCache, infoCache = {}, {}, {}
    local ctx = {
        ready = true, class = class, level = level, role = role, roleLabel = label, roleWhy = why, source = source,
        tank = SHIELD_TANK[role] or false, weights = weights, dual = CanDual(),
        info = function(link)
            local info = infoCache[link]
            if info == nil then
                info = InfoFor(link)
                if info then infoCache[link] = info end
            end
            return info
        end,
        stats = function(link)
            local stats = statsCache[link]
            if stats == nil then
                stats = StatsFor(link)
                if stats then statsCache[link] = stats end
            end
            return stats
        end,
        worn = function(slot)
            local link = wornCache[slot]
            if link == nil then
                link = Call(GetInventoryItemLink, "player", slot) or false
                wornCache[slot] = link
            end
            return link or nil
        end,
    }
    ctx.canUse = function(info) return M.CanUse(class, level, info.classID, info.subClassID, info.equipLoc, nil) end
    A.ctx = ctx
    A.roleSetting = T.db.market.gearRole
    return ctx
end

-- Scoring -------------------------------------------------------------------------------------------

function A.IsReady()
    return A.Context() ~= nil
end

-- A link judged as a spare copy and the same link judged as the worn item are two results.
local function Remember(link, spare, result)
    if A.cacheSize >= MAX_CACHE then A.cache, A.spareCache, A.cacheSize = {}, {}, 0 end
    local cache = spare and A.spareCache or A.cache
    cache[link] = result
    A.cacheSize = A.cacheSize + 1
end

-- The result for an item link, or nil and a reason (NOT_CACHED, NOT_USABLE, NOT_EQUIPPABLE, NOT_READY,
-- BAD_LINK, ERROR). Pass `spare` as true for a copy the character does not wear (in the bags, a quest
-- reward, loot): see Judge.Evaluate. Failures that can pass (an item not loaded yet) are not remembered,
-- and neither is a result worked out while a worn item was still loading.
function A.ScoreItem(link, spare)
    if type(link) ~= "string" then return nil, "BAD_LINK" end
    if T.db and T.db.market and A.roleSetting ~= T.db.market.gearRole and A.ctx then A.Invalidate() end
    local cached = (spare and A.spareCache or A.cache)[link]
    if cached then return cached end
    local ctx = A.Context()
    if not ctx then return nil, "NOT_READY" end
    local ok, result, reason = pcall(GA.Judge.Evaluate, ctx, link, spare)
    if not ok then
        if T.ReportError then T:ReportError(result) end
        return nil, "ERROR"
    end
    if result and not result.incomplete then Remember(link, spare, result) end
    return result, reason
end

-- The build being judged: role code and label ("RETRIBUTION", "Retribution").
function A.GetSpec()
    local ctx = A.Context()
    if not ctx then return nil end
    return ctx.role, ctx.roleLabel
end

function A.GetVersion()
    local meta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    return A.API_VERSION, Call(meta, "Tempus", "Version") or "?"
end

-- Something that changes scores changed: forget what was worked out, tell the listeners.
local pending
function A.Invalidate()
    A.ctx, A.cache, A.spareCache, A.cacheSize = nil, {}, {}, 0
    if pending then return end
    pending = true
    local function Fire()
        pending = false
        A.Fire("SCORES_CHANGED")
    end
    if C_Timer and C_Timer.After then C_Timer.After(0.3, Fire) else Fire() end
end

local events = CreateFrame and CreateFrame("Frame")
if events then
    for _, e in ipairs({ "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP", "UPDATE_SHAPESHIFT_FORM", "SPELLS_CHANGED",
        "ACTIVE_TALENT_GROUP_CHANGED", "TRAIT_CONFIG_UPDATED" }) do
        pcall(events.RegisterEvent, events, e)
    end
    -- UnitLevel can still give the old level when PLAYER_LEVEL_UP fires, and a context built then would keep
    -- it. UNIT_LEVEL comes once the level has changed.
    pcall(events.RegisterUnitEvent, events, "UNIT_LEVEL", "player")
    events:SetScript("OnEvent", function() A.Invalidate() end)
end

-- Other addons find the API here. Tempus code uses GA.Api directly.
_G.TempusGearAdvisorAPI = {
    IsReady = A.IsReady, ScoreItem = A.ScoreItem, GetSpec = A.GetSpec, GetVersion = A.GetVersion,
    RegisterCallback = A.RegisterCallback,
    RequestScores = function(...) if GA.Group then return GA.Group.RequestScores(...) end end,
}
