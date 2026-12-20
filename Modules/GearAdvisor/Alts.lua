-- Gear Advisor for your other characters: what each one wears is saved when you play it, so an item in your
-- bags, on an auction or in a tooltip can say "better for Sultry". The judge is pure logic over a context, so an
-- alt is judged by the same code as you, with its saved gear, level and build standing in for the game.
local _, T = ...
local GA = T.GearAdvisor or {}
T.GearAdvisor = GA
local Alts = {}
GA.Alts = Alts

local Api = function() return GA.Api end

-- An item must improve the alt by at least this much to be mentioned, and at most this many alts are named.
Alts.MIN_PCT = 1
Alts.MAX_NAMED = 3
local CAPTURE_DELAY, CAPTURE_TRIES = 2, 3
local MAX_CACHE = 600

local function Num(v) return type(v) == "number" and v == v and not (T.issecret and T.issecret(v)) end
local function Settings() return T.db and T.db.gearjudge end
function Alts.Enabled()
    local db = Settings()
    return db ~= nil and db.alts ~= false and not (T.ModuleEnabled and not T:ModuleEnabled("gearjudge"))
end

local function Store()
    TempusDB = TempusDB or {}
    TempusDB.altGear = TempusDB.altGear or {}
    return TempusDB.altGear
end

function Alts.Forget(key) Store()[key] = nil; Alts.contexts = nil end
function Alts.Record(key) return Store()[key] end

-- Saving this character ------------------------------------------------------------------------------------

-- The saved fields of an item's info: all the judge reads from a worn item.
local INFO_FIELDS = { "itemID", "classID", "subClassID", "equipLoc", "minLevel", "unique", "setID", "setName" }

-- What the judge needs to stand in for this character later, or nil while a worn item is still loading (a
-- half-loaded snapshot would score every upgrade too high). Gear, level, build and whether it dual wields.
function Alts.Snapshot()
    local api = Api()
    local ctx = api and api.Context()
    if not (ctx and ctx.ready and ctx.role) then return nil end
    local worn = {}
    for _, slot in ipairs(GA.Judge.WORN_SLOTS) do
        local link = ctx.worn(slot)
        if link then
            local info = ctx.info(link)
            local stats = info and ctx.stats(link)
            if not stats then return nil end
            local kept = {}
            for _, field in ipairs(INFO_FIELDS) do kept[field] = info[field] end
            local copy = {}
            for key, amount in pairs(stats) do if Num(amount) then copy[key] = amount end end
            worn[slot] = { link = link, info = kept, stats = copy }
        end
    end
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    return {
        name = UnitName("player"), realm = GetRealmName(), class = ctx.class, level = ctx.level,
        faction = type(faction) == "string" and faction or nil, role = ctx.role, roleLabel = ctx.roleLabel,
        tank = ctx.tank or false, dual = ctx.dual or false, worn = worn, updated = time(),
    }
end

-- Save now when the snapshot is complete. true when saved.
function Alts.Capture()
    if not Alts.Enabled() then return false end
    local ok, snap = pcall(Alts.Snapshot)
    if not ok then
        if T.ReportError then T:ReportError(snap) end
        return false
    end
    if not snap then return false end
    Store()[T:CharacterKey()] = snap
    Alts.contexts = nil
    return true
end

-- Something about this character changed: save it a moment later, once the items have had time to load, and look
-- again a few times if they have not.
function Alts.Schedule(tries)
    if Alts.pending then return end
    Alts.pending = true
    C_Timer.After(CAPTURE_DELAY, function()
        Alts.pending = false
        if not Alts.Capture() and Alts.Enabled() and (tries or 1) < CAPTURE_TRIES then Alts.Schedule((tries or 1) + 1) end
    end)
end

-- Other characters ------------------------------------------------------------------------------------------

-- The saved characters that could be handed an item from here: same realm and faction (mail does not cross
-- either), not this one, newest first.
function Alts.List()
    local out = {}
    local here = T:CharacterKey()
    local realm = GetRealmName()
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    for key, rec in pairs(Store()) do
        if key ~= here and type(rec) == "table" and rec.worn and rec.realm == realm
            and (not faction or not rec.faction or rec.faction == faction) then
            out[#out + 1] = { key = key, rec = rec }
        end
    end
    table.sort(out, function(a, b)
        if (a.rec.updated or 0) ~= (b.rec.updated or 0) then return (a.rec.updated or 0) > (b.rec.updated or 0) end
        return a.key < b.key
    end)
    return out
end

-- A judge context for a saved character. Worn items answer from the snapshot; anything else (the item being
-- judged) is read from the game like for you.
local function BuildContext(rec)
    local M = T.Market
    local weights = GA.Scoring.Weights(rec.class, rec.role, rec.level)
    if not (weights and M and M.CanUse) then return nil end
    local saved = {}
    for _, w in pairs(rec.worn) do saved[w.link] = w end
    local infoCache, statsCache = {}, {}
    local ctx = {
        ready = true, class = rec.class, level = rec.level, role = rec.role, roleLabel = rec.roleLabel,
        tank = rec.tank, weights = weights, dual = rec.dual,
        info = function(link)
            if saved[link] then return saved[link].info end
            local info = infoCache[link]
            if info == nil then
                info = Api().InfoFor(link)
                if info then infoCache[link] = info end
            end
            return info
        end,
        stats = function(link)
            if saved[link] then return saved[link].stats end
            local stats = statsCache[link]
            if stats == nil then
                stats = Api().StatsFor(link)
                if stats then statsCache[link] = stats end
            end
            return stats
        end,
        worn = function(slot) local w = rec.worn[slot]; return w and w.link or nil end,
    }
    ctx.canUse = function(info) return M.CanUse(rec.class, rec.level, info.classID, info.subClassID, info.equipLoc, nil) end
    return ctx
end

-- Contexts and results live as long as the saved record they came from.
local function Cached(entry)
    Alts.contexts = Alts.contexts or {}
    local held = Alts.contexts[entry.key]
    if held and held.rec == entry.rec and held.updated == entry.rec.updated then return held end
    held = { rec = entry.rec, updated = entry.rec.updated, results = {}, size = 0, ctx = BuildContext(entry.rec) }
    Alts.contexts[entry.key] = held
    return held
end

-- How much `link` would improve a saved character: the judge's result, or nil and a reason.
function Alts.Score(entry, link)
    local held = Cached(entry)
    if not held.ctx then return nil, "NOT_READY" end
    local cached = held.results[link]
    if cached then return cached end
    local ok, result, reason = pcall(GA.Judge.Evaluate, held.ctx, link, true)
    if not ok then
        if T.ReportError then T:ReportError(result) end
        return nil, "ERROR"
    end
    if result and not result.incomplete then
        if held.size >= MAX_CACHE then held.results, held.size = {}, 0 end
        held.results[link], held.size = result, held.size + 1
    end
    return result, reason
end

-- Items that bind to the character who picks them up, or to a quest, cannot be handed on.
local function BindType(link)
    local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if type(getInfo) ~= "function" then return nil end
    local ok, _, _, _, _, _, _, _, _, _, _, _, _, _, bindType = pcall(getInfo, link)
    if ok and Num(bindType) then return bindType end
end
Alts.BindType = BindType

-- Who would be better for this item: { { key, name, class, level, specName, pct, result }, ... }, biggest first,
-- or nil and a reason (NOT_CACHED means item data is on its way). `bound` is true for a copy that is already
-- soulbound; a BoP that is still unbound is told by its binding.
function Alts.Hints(link, bound)
    if not Alts.Enabled() or bound then return {} end
    if type(link) ~= "string" then return {} end
    local list = Alts.List()
    if #list == 0 then return {} end
    local bind = BindType(link)
    if bind == 1 or bind == 4 then return {} end
    local out, cached = {}, false
    for _, entry in ipairs(list) do
        local result, reason = Alts.Score(entry, link)
        if result and not result.equipped and Num(result.upgradePct) and result.upgradePct >= Alts.MIN_PCT then
            local rec = entry.rec
            out[#out + 1] = { key = entry.key, name = rec.name or entry.key, class = rec.class, level = rec.level,
                specName = rec.roleLabel, pct = result.upgradePct, result = result }
        elseif reason == "NOT_CACHED" then
            cached = true
        end
    end
    table.sort(out, function(a, b) return a.pct > b.pct end)
    while #out > Alts.MAX_NAMED do out[#out] = nil end
    if #out == 0 and cached then return nil, "NOT_CACHED" end
    return out
end

-- The best percent any saved character gains from this item, for the bag marker.
function Alts.Best(link)
    local hints = Alts.Hints(link, false)
    return hints and hints[1] and hints[1].pct or nil
end

-- "Sultry (Hunter 34)".
function Alts.Label(hint)
    local names = _G.LOCALIZED_CLASS_NAMES_MALE
    local class = names and names[hint.class] or (type(hint.class) == "string" and hint.class:sub(1, 1) .. hint.class:sub(2):lower()) or "?"
    return ("%s (%s %s)"):format(hint.name, class, tostring(hint.level or "?"))
end

local function Count(t)
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    return n
end

-- One chat line per saved character, for /tempus alts.
function Alts.Describe()
    local lines = {}
    for _, entry in ipairs(Alts.List()) do
        local rec = entry.rec
        local age = rec.updated and math.max(0, math.floor((time() - rec.updated) / 86400)) or nil
        local when = age == nil and "?" or age == 0 and "today" or age == 1 and "1 day ago" or (age .. " days ago")
        lines[#lines + 1] = ("%s: %s, %d pieces worn, saved %s"):format(
            Alts.Label({ name = rec.name or entry.key, class = rec.class, level = rec.level }), rec.roleLabel or "?", Count(rec.worn), when)
    end
    return lines
end

function Alts.Init()
    if Alts.frame then return end
    Alts.frame = CreateFrame("Frame")
    -- Gear, level and build changes already tell the judge to forget what it worked out: save when it does.
    if Api() and Api().RegisterCallback then Api().RegisterCallback("SCORES_CHANGED", function() Alts.Schedule() end) end
    pcall(Alts.frame.RegisterEvent, Alts.frame, "PLAYER_LOGOUT")
    pcall(Alts.frame.RegisterEvent, Alts.frame, "PLAYER_ENTERING_WORLD")
    Alts.frame:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_LOGOUT" then Alts.Capture() else Alts.Schedule() end
    end)
end
