-- Gear Advisor judge API: context from the game, result cache, invalidation, callbacks.
local T = { Num = function(v) return type(v) == "number" end, db = { market = { gearRole = "AUTO" } } }
local timers = {}
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
local function RunTimers() local list = timers; timers = {}; for _, fn in ipairs(list) do fn() end end
-- The frame the API listens on: like the game, it hands over only the events that were registered.
local listening, onEvent = {}, nil
function CreateFrame()
    return {
        RegisterEvent = function(_, event) listening[event] = true end,
        RegisterUnitEvent = function(_, event, unit) listening[event] = unit end,
        SetScript = function(_, _, fn) onEvent = fn end,
    }
end
local function Fire(event, ...)
    local unit = listening[event]
    if unit == true or (unit and unit == ...) then onEvent(nil, event, ...) end
end

local equipped = { [1] = "|Hitem:1::::::::60|h[Old Helm]|h" }
local loaded = { [2] = true }                      -- item 2 is cached, item 3 is not
local stats = { ["|Hitem:1::::::::60|h[Old Helm]|h"] = { ITEM_MOD_STRENGTH_SHORT = 10 },
    ["|Hitem:2::::::::60|h[New Helm]|h"] = { ITEM_MOD_STRENGTH_SHORT = 20 } }
local statCalls = 0
local level, roleCode = 60, "ARMS"
local locOf, minLevelOf, loadAsked = {}, {}, {}     -- by item id: its type (a helm unless said), required level, load requests
function UnitClass() return "Warrior", "WARRIOR" end
function UnitLevel() return level end
function GetInventoryItemLink(_, slot) return equipped[slot] end
C_Item = {
    GetItemInfoInstant = function(link)
        local id = tonumber(tostring(link):match("item:(%d+)"))
        return id, "Armor", "Plate", locOf[id] or "INVTYPE_HEAD", 1, 4, 4
    end,
    GetItemInfo = function(link)
        local id = tonumber(tostring(link):match("item:(%d+)"))
        if loaded[id] or id == 1 then return "Name", link, 2, 60, minLevelOf[id] or 55 end
    end,
    GetItemStats = function(link) statCalls = statCalls + 1; return stats[link] or {} end,
    RequestLoadItemDataByID = function(id) loadAsked[id] = true end,
}

local roleCalls = 0
T.Market = {
    RoleWeights = function() roleCalls = roleCalls + 1; return { ITEM_MOD_STRENGTH_SHORT = 1 }, "Arms", "chosen", "test", roleCode end,
    CanUse = function() return true end,
}
assert(loadfile("Modules/GearAdvisor/EquipRules.lua"))("Tempus", T)
assert(loadfile("Modules/GearAdvisor/Weights.lua"))("Tempus", T)
assert(loadfile("Modules/GearAdvisor/Scoring.lua"))("Tempus", T)
assert(loadfile("Modules/GearAdvisor/Judge.lua"))("Tempus", T)
assert(loadfile("Modules/GearAdvisor/Api.lua"))("Tempus", T)
assert(loadfile("Modules/GearAdvisor/Sources.lua"))("Tempus", T)
local A = T.GearAdvisor.Api

local newHelm, uncached = "|Hitem:2::::::::60|h[New Helm]|h", "|Hitem:3::::::::60|h[Unloaded]|h"
assert(A.IsReady(), "ready once the class has weights")
assert(select(2, A.ScoreItem(42)) == "BAD_LINK" and select(2, A.ScoreItem("not a link")) == "BAD_LINK")
local r = A.ScoreItem(newHelm)
assert(r.status == "OK" and r.upgrade == 10 and math.abs(r.upgradePct - 100) < 1e-9, "10 more on a 10 point character")
assert(A.ScoreItem(newHelm) == r, "the second ask is the remembered result")
local role, label = A.GetSpec()
assert(role == "ARMS" and label == "Arms")
assert(select(2, A.ScoreItem(uncached)) == "NOT_CACHED", "an unloaded item asks again later")
loaded[3] = true
stats[uncached] = { ITEM_MOD_STRENGTH_SHORT = 5 }
assert(A.ScoreItem(uncached), "...and scores once it loads: failures are not remembered")

-- Item sets: the 16th value of GetItemInfo reaches the context, with the set's name when the game has one.
local baseInfo = C_Item.GetItemInfo
local setOf = { [40] = 209, [41] = 0, [43] = 209 }
C_Item.GetItemInfo = function(link)
    local id = tonumber(tostring(link):match("item:(%d+)"))
    if setOf[id] == nil then return baseInfo(link) end
    return "Name", link, 4, 60, 55, "Armor", "Plate", 1, "INVTYPE_HEAD", 1, 100, 4, 4, 1, 0, setOf[id]
end
local nameCalls = 0
C_Item.GetItemSetInfo = function(setID) nameCalls = nameCalls + 1; if setID == 209 then return "Battlegear of Might" end end
local function Link(id) return ("|Hitem:%d::::::::60|h[Set]|h"):format(id) end
local ctx = A.Context()
local si = ctx.info(Link(40))
assert(si.setID == 209 and si.setName == "Battlegear of Might" and si.minLevel == 55, "a set piece carries its set")
ctx.info(Link(40))
assert(nameCalls == 1, "the set is named once per item, not per ask")
local none = ctx.info(Link(41))
assert(none.setID == nil and none.setName == nil, "set 0 is no set")
local plain = ctx.info(newHelm)
assert(plain.setID == nil and plain.setName == nil and plain.minLevel == 55, "an item without a set")
-- A client that cannot name sets still reports the set.
C_Item.GetItemSetInfo = nil
local unnamed = ctx.info(Link(43))
assert(unnamed.setID == 209 and unnamed.setName == nil, "no name function: the id alone")
-- The older global is used when C_Item has none; one that throws is survived.
GetItemSetInfo = function(setID) return "Global " .. setID end
setOf[44] = 210
assert(ctx.info(Link(44)).setName == "Global 210")
GetItemSetInfo = function() error("boom") end
setOf[45] = 211
local broken = ctx.info(Link(45))
assert(broken.setID == 211 and broken.setName == nil, "a failing name lookup does not lose the item")
GetItemSetInfo = nil
-- The worn piece's set reaches the judge: taking one of two off warns.
equipped[1], equipped[5] = Link(40), Link(43)
A.Invalidate(); RunTimers()
local sr = A.ScoreItem(newHelm)
assert(#sr.warnings == 1 and sr.warnings[1] == "Breaks a set: you wear 2 pieces" and #sr.perks == 0, tostring(sr.warnings[1]))
equipped[1], equipped[5] = "|Hitem:1::::::::60|h[Old Helm]|h", nil
C_Item.GetItemInfo = baseInfo
A.Invalidate(); RunTimers()
assert(A.Context(), "a fresh context for the checks below")

-- One context serves many items: the build is worked out once, worn gear is read once.
local before = roleCalls
for i = 10, 30 do
    local link = ("|Hitem:%d::::::::60|h[Item]|h"):format(i)
    loaded[i] = true
    stats[link] = { ITEM_MOD_STRENGTH_SHORT = i }
    assert(A.ScoreItem(link))
end
assert(roleCalls == before, "the build is not recomputed per item")

-- Equipment change: results are dropped and listeners told once, after a pause.
local told = 0
A.RegisterCallback("SCORES_CHANGED", function() told = told + 1 end)
A.Invalidate(); A.Invalidate()
assert(told == 0, "the notice waits")
RunTimers()
assert(told == 1, "two changes close together are one notice")
equipped[1] = nil
local r2 = A.ScoreItem(newHelm)
assert(r2 ~= r and r2.upgrade == 20, "after a change the item is judged against the new gear")

-- A potion is known not to be gear at once: nothing is loaded for it, and the answer is not "try again later".
local potion = "|Hitem:70::::::::60|h[Potion]|h"
locOf[70] = "INVTYPE_NON_EQUIP_IGNORE"
assert(select(2, A.ScoreItem(potion)) == "NOT_EQUIPPABLE", "a potion not loaded yet: " .. tostring(select(2, A.ScoreItem(potion))))
assert(not loadAsked[70], "and its data is not asked for")
assert(select(2, A.ScoreItem("|Hitem:72::::::::60|h[Unloaded Helm]|h")) == "NOT_CACHED" and loadAsked[72], "gear still loads")

-- A worn item the game has not loaded yet counts as nothing, so the percent is too high: it is given, but
-- not remembered, and the next ask is right.
local wornHelm = "|Hitem:50::::::::60|h[Worn Helm]|h"
equipped[1] = wornHelm
A.Invalidate(); RunTimers()
local early = A.ScoreItem(newHelm)
assert(early.incomplete and early.upgradePct == 100, "20 strength over a helm that scores nothing yet")
loaded[50] = true
stats[wornHelm] = { ITEM_MOD_STRENGTH_SHORT = 30 }
local late = A.ScoreItem(newHelm)
assert(not late.incomplete and late.upgrade == -10 and math.abs(late.upgradePct + 100 / 3) < 1e-9,
    "once the worn helm has loaded the new one is a downgrade, got " .. tostring(late.upgradePct))
assert(A.ScoreItem(newHelm) == late, "a complete result is remembered")

-- A second copy of a worn ring: said to be a spare it is judged for the other ring slot, and the two answers
-- for one link are kept apart.
local ring, weakRing = "|Hitem:80::::::::60|h[Ring]|h", "|Hitem:81::::::::60|h[Weak Ring]|h"
locOf[80], locOf[81], loaded[80], loaded[81] = "INVTYPE_FINGER", "INVTYPE_FINGER", true, true
stats[ring], stats[weakRing] = { ITEM_MOD_STRENGTH_SHORT = 20 }, { ITEM_MOD_STRENGTH_SHORT = 5 }
equipped[11], equipped[12] = ring, weakRing
A.Invalidate(); RunTimers()
assert(A.ScoreItem(ring).equipped, "the link alone is the worn ring")
local spare = A.ScoreItem(ring, true)
assert(not spare.equipped and spare.slot == 12 and spare.upgrade == 15, "the spare replaces the weak ring")
assert(A.ScoreItem(ring).equipped and A.ScoreItem(ring, true) == spare, "one remembered answer for each")
equipped[11], equipped[12] = nil, nil

-- Shield tanks keep the shield, whatever the build is called: a shaman tank as much as a protection warrior.
local mace, shield, maul = "|Hitem:60::::::::60|h[Mace]|h", "|Hitem:61::::::::60|h[Shield]|h", "|Hitem:62::::::::60|h[Maul]|h"
locOf[60], locOf[61], locOf[62] = "INVTYPE_WEAPON", "INVTYPE_SHIELD", "INVTYPE_2HWEAPON"
loaded[60], loaded[61], loaded[62] = true, true, true
stats[mace], stats[shield], stats[maul] = { ITEM_MOD_STRENGTH_SHORT = 5 }, { ITEM_MOD_STRENGTH_SHORT = 5 }, { ITEM_MOD_STRENGTH_SHORT = 90 }
equipped[16], equipped[17] = mace, shield
for code, keeps in pairs({ ENHANCEMENT_TANK = true, PROTECTION = true, ENHANCEMENT = false, ARMS = false }) do
    roleCode = code
    A.Invalidate(); RunTimers()
    local two = A.ScoreItem(maul)
    if keeps then
        assert(two.upgradePct == 0 and two.note == "A shield tank keeps the shield", code .. " is a shield tank")
    else
        assert(two.upgradePct > 0 and two.note == "Also takes off your shield", code .. " may take a two-hander")
    end
end
roleCode = "ARMS"
equipped[16], equipped[17] = nil, nil

-- Leveling up: the game can still report the old level when it announces the new one. An item for the new
-- level must stop saying "Needs level 60" once the level has really changed.
local future = "|Hitem:71::::::::60|h[Level 60 Helm]|h"
loaded[71], minLevelOf[71], stats[future] = true, 60, { ITEM_MOD_STRENGTH_SHORT = 40 }
level = 59
A.Invalidate(); RunTimers()
assert(A.ScoreItem(future).requiredLevel == 60, "one level short")
Fire("PLAYER_LEVEL_UP", 60)
assert(A.ScoreItem(future).requiredLevel == 60, "asked before the game has caught up")
level = 60
Fire("UNIT_LEVEL", "target")
Fire("UNIT_LEVEL", "player")
assert(A.ScoreItem(future).requiredLevel == nil, "the level change itself is noticed")
equipped[1] = nil
A.Invalidate(); RunTimers()
assert(A.ScoreItem(newHelm), "a context for the check below")

-- Changing the build setting rebuilds the context on the next ask.
local rolesBefore = roleCalls
T.db.market.gearRole = "FURY"
A.ScoreItem(newHelm)
assert(roleCalls == rolesBefore + 1, "a changed Score gear as setting is picked up")

-- Without weights the judge says it is not ready.
T.Market.RoleWeights = function() return nil end
A.Invalidate()
assert(not A.IsReady() and select(2, A.ScoreItem(newHelm)) == "NOT_READY")

-- The public table other addons see.
local pub = _G.TempusGearAdvisorAPI
assert(pub and pub.ScoreItem and pub.IsReady and pub.GetSpec and pub.GetVersion and pub.RegisterCallback and pub.RequestScores)
assert(pub.GetVersion() == 1)
print("PASS: gear judge api")
