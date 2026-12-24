-- Gear for your other characters: saving what the one you play wears, judging an item for the saved ones with the
-- same judge, and saying so in tooltips. Run: lua5.1 tests/gearadvisor-alts.lua
local timers = {}
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
local function RunTimers() local list = timers; timers = {}; for _, fn in ipairs(list) do fn() end end
function CreateFrame()
    return { RegisterEvent = function() end, RegisterUnitEvent = function() end, SetScript = function() end }
end
local T = { Num = function(v) return type(v) == "number" end, db = { market = { gearRole = "AUTO" }, gearjudge = { alts = true } },
    ModuleEnabled = function() return true end }
function T:CharacterKey() return "Hunt - Realm" end
TempusDB = {}
local clock = 1000000
function time() return clock end
function UnitName() return "Hunt" end
function GetRealmName() return "Realm" end
local faction = "Alliance"
function UnitFactionGroup() return faction end
function UnitClass() return "Hunter", "HUNTER" end
function UnitLevel() return 34 end

-- Items: id -> stats, type. Item 1 is worn by the hunter; 2 is a better axe; 3 is a mail helm.
local STR, AGI = "ITEM_MOD_STRENGTH_SHORT", "ITEM_MOD_AGILITY_SHORT"
local stats = {}
local function Link(id) return ("|Hitem:%d::::::::34|h[Item %d]|h"):format(id, id) end
local equipped, notLoaded, bindOf = {}, {}, {}
function GetInventoryItemLink(_, slot) return equipped[slot] end
local function Id(link) return tonumber(tostring(link):match("item:(%d+)")) end
C_Item = {
    GetItemInfoInstant = function(link)
        local id = Id(link)
        return id, "Armor", "Plate", "INVTYPE_HEAD", 1, 4, 4
    end,
    GetItemInfo = function(link)
        local id = Id(link)
        if notLoaded[id] then return nil end
        return "Name", link, 2, 60, 30, "Armor", "Plate", 1, "INVTYPE_HEAD", 1, 100, 4, 4, bindOf[id] or 2
    end,
    GetItemStats = function(link) return stats[Id(link)] end,
    RequestLoadItemDataByID = function() end,
}
T.Market = {
    RoleWeights = function() return { [AGI] = 1, [STR] = 0.1 }, "Marksmanship", "talents", "test", "MARKSMAN" end,
    CanUse = function(class, _, classID, subClassID) return class ~= "MAGE" end,
}
for _, file in ipairs({ "EquipRules", "Weights", "Scoring", "Judge", "Api", "Sources", "Alts" }) do
    assert(loadfile("Modules/GearAdvisor/" .. file .. ".lua"))("Tempus", T)
end
local GA = T.GearAdvisor
local Alts, Api = GA.Alts, GA.Api
-- Weights for the alt classes: the real tables have more roles than this test needs.
GA.Weights.WARRIOR = { _order = { "ARMS" }, ARMS = { label = "Arms", leveling = { [STR] = 1 }, max = { [STR] = 1 } } }
GA.Weights.PALADIN = { _order = { "HOLY" }, HOLY = { label = "Holy", leveling = { [STR] = 0.5, [AGI] = 0.5 }, max = {} } }

stats[1] = { [AGI] = 10 }
equipped[1] = Link(1)

-- Saving this character: complete only when every worn item has loaded.
notLoaded[1] = true
assert(Alts.Snapshot() == nil and not Alts.Capture(), "a worn item still loading: nothing is saved")
notLoaded[1] = nil
Api.Invalidate(); RunTimers()
local snap = Alts.Snapshot()
assert(snap and snap.name == "Hunt" and snap.realm == "Realm" and snap.class == "HUNTER" and snap.level == 34 and snap.faction == "Alliance", "who")
assert(snap.role == "MARKSMAN" and snap.roleLabel == "Marksmanship" and snap.dual == false or snap.dual == true, "build")
assert(snap.worn[1].link == Link(1) and snap.worn[1].stats[AGI] == 10 and snap.worn[1].info.equipLoc == "INVTYPE_HEAD" and snap.worn[1].info.itemID == 1, "what is worn")
assert(Alts.Capture() and TempusDB.altGear["Hunt - Realm"].level == 34, "saved under this character")
T.db.gearjudge.alts = false
TempusDB.altGear["Hunt - Realm"] = nil
assert(not Alts.Capture() and TempusDB.altGear["Hunt - Realm"] == nil, "nothing is saved with the option off")
T.db.gearjudge.alts = true

-- The capture timer: a few tries while items load, then it gives up until the next change.
notLoaded[1] = true; Api.Invalidate(); RunTimers()
Alts.Schedule(); Alts.Schedule()
assert(#timers == 1, "one pending capture at a time")
RunTimers(); assert(#timers == 1, "tried again: still loading")
RunTimers(); assert(#timers == 1)
RunTimers(); assert(#timers == 0 and TempusDB.altGear["Hunt - Realm"] == nil, "gave up after three tries")
notLoaded[1] = nil; Api.Invalidate(); RunTimers()
Alts.Schedule(); RunTimers()
assert(TempusDB.altGear["Hunt - Realm"], "saved once everything has loaded")
TempusDB.altGear["Hunt - Realm"] = nil

-- Other characters. Sultry the warrior wears item 10 (strength 10); the others are on another realm or side.
local function Saved(name, class, role, label, level, extra)
    local rec = { name = name, realm = "Realm", faction = "Alliance", class = class, level = level, role = role, roleLabel = label,
        tank = false, dual = true, updated = clock, worn = {} }
    for k, v in pairs(extra or {}) do rec[k] = v end
    return rec
end
local function Wear(rec, slot, id, st)
    rec.worn[slot] = { link = Link(id), stats = st, info = { itemID = id, classID = 4, subClassID = 4, equipLoc = "INVTYPE_HEAD", minLevel = 1, unique = false } }
end
local sultry = Saved("Sultry", "WARRIOR", "ARMS", "Arms", 34)
Wear(sultry, 1, 10, { [STR] = 10 })
TempusDB.altGear = {
    ["Sultry - Realm"] = sultry,
    ["Faraway - Other"] = Saved("Faraway", "WARRIOR", "ARMS", "Arms", 34, { realm = "Other" }),
    ["Horde - Realm"] = Saved("Horde", "WARRIOR", "ARMS", "Arms", 34, { faction = "Horde" }),
    ["Hunt - Realm"] = Saved("Hunt", "HUNTER", "MARKSMAN", "Marksmanship", 34),
}
Wear(TempusDB.altGear["Faraway - Other"], 1, 10, { [STR] = 10 })
local list = Alts.List()
assert(#list == 1 and list[1].key == "Sultry - Realm", "this realm and side, and never the character you are on")

-- Judging for an alt: a helm with 20 strength is +100% for a warrior who wears 10 strength.
stats[11] = { [STR] = 20 }
stats[12] = { [AGI] = 50 }                       -- agility is worth nothing to the warrior
local hints = Alts.Hints(Link(11), false)
assert(#hints == 1 and hints[1].name == "Sultry" and math.abs(hints[1].pct - 100) < 1e-6 and hints[1].specName == "Arms", "better for Sultry")
assert(#Alts.Hints(Link(12), false) == 0, "no gain, no mention")
assert(Alts.Best(Link(11)) and math.abs(Alts.Best(Link(11)) - 100) < 1e-6 and Alts.Best(Link(12)) == nil)
assert(#Alts.Hints(Link(11), true) == 0, "a soulbound copy cannot be handed on")
bindOf[11] = 1
assert(#Alts.Hints(Link(11), false) == 0, "nor one that binds when picked up")
bindOf[11] = 4
assert(#Alts.Hints(Link(11), false) == 0, "nor a quest item")
bindOf[11] = 3
assert(#Alts.Hints(Link(11), false) == 1, "bind on use is still free")
bindOf[11] = nil
-- The same item as the alt wears: nothing to say.
assert(#Alts.Hints(Link(10), false) == 0, "what the alt already wears is no upgrade")
-- Item data not loaded yet: say so, so the tooltip asks again.
notLoaded[13] = true
local none, reason = Alts.Hints(Link(13), false)
assert(none == nil and reason == "NOT_CACHED", "ask again when the item has loaded")
notLoaded[13] = nil
-- A class that cannot use it
T.Market.CanUse = function(class) return class ~= "WARRIOR" end
Api.Invalidate(); Alts.contexts = nil
assert(#Alts.Hints(Link(11), false) == 0, "an item the alt's class cannot use")
T.Market.CanUse = function() return true end
Alts.contexts = nil
-- A level the alt has not reached
stats[14] = { [STR] = 30 }
C_Item.GetItemInfo = (function(base) return function(link) if Id(link) == 14 then return "Name", link, 2, 60, 50, "Armor", "Plate", 1, "INVTYPE_HEAD", 1, 100, 4, 4, 2 end return base(link) end end)(C_Item.GetItemInfo)
local early = Alts.Hints(Link(14), false)
assert(#early == 1 and early[1].result.requiredLevel == 50, "kept, and the judge notes the level it needs")

-- Several alts: biggest first, at most three named.
for i, gain in ipairs({ 5, 50, 20, 80 }) do
    local rec = Saved("Alt" .. i, "WARRIOR", "ARMS", "Arms", 34, { updated = clock - i })
    Wear(rec, 1, 20 + i, { [STR] = 100 / (1 + gain / 100) / 1 })
    TempusDB.altGear["Alt" .. i .. " - Realm"] = rec
end
stats[30] = { [STR] = 100 }
hints = Alts.Hints(Link(30), false)
assert(#hints == 3 and hints[1].pct >= hints[2].pct and hints[2].pct >= hints[3].pct, "at most three, best first: " .. #hints)
for i = 1, 4 do TempusDB.altGear["Alt" .. i .. " - Realm"] = nil end
Alts.contexts = nil

-- Results are remembered per saved record and dropped when it is saved again.
local entry = Alts.List()[1]
local first = Alts.Score(entry, Link(11))
assert(Alts.Score(entry, Link(11)) == first, "the second ask is the remembered result")
entry.rec.updated = entry.rec.updated + 1
assert(Alts.Score(entry, Link(11)) ~= first, "a new save is judged afresh")
-- A change of build for the alt changes what it needs.
entry.rec.level = 34
sultry.role, sultry.roleLabel = "ARMS", "Arms"
-- Switched off.
T.db.gearjudge.alts = false
assert(#Alts.Hints(Link(11), false) == 0 and not Alts.Enabled(), "off means off")
T.db.gearjudge.alts = true

-- Forgetting
Alts.Forget("Sultry - Realm")
assert(Alts.Record("Sultry - Realm") == nil and #Alts.List() == 0, "forgotten")
TempusDB.altGear["Sultry - Realm"] = sultry

-- The listing and the labels.
LOCALIZED_CLASS_NAMES_MALE = { WARRIOR = "Warrior" }
assert(Alts.Label({ name = "Sultry", class = "WARRIOR", level = 34 }) == "Sultry (Warrior 34)")
assert(Alts.Label({ name = "X", class = "PALADIN", level = 5 }) == "X (Paladin 5)", "a class without a localized name")
sultry.updated = clock
local lines = Alts.Describe()
assert(#lines == 1 and lines[1] == "Sultry (Warrior 34): Arms, 1 pieces worn, saved today", lines[1])
clock = clock + 3 * 86400
assert(Alts.Describe()[1]:find("saved 3 days ago", 1, true))
clock = clock - 3 * 86400

-- Tooltips: the line, the soulbound check, and alt lines for gear the player cannot use.
T.GearAdvisor.Judge.PercentText = function(p) return ("%+.1f%%"):format(p) end
assert(loadfile("Modules/GearAdvisor/Tooltip.lua"))("Tempus", T)
local TT = GA.Tooltip
local l, r2 = TT.AltLine({ name = "Sultry", class = "WARRIOR", level = 34, pct = 6.2 })
assert(l == "Better for Sultry (Warrior 34)" and r2 == "+6.2%")
assert(TT.AltLine({ name = "x", pct = "nan" }) == nil)
T.db.gearjudge.tooltip = true
local function NewTip(link, texts)
    local tip = { lines = {}, hooks = {} }
    function tip:AddDoubleLine(left, right) self.lines[#self.lines + 1] = left .. " | " .. tostring(right) end
    function tip:AddLine(left) self.lines[#self.lines + 1] = left end
    function tip:GetItem() return "Item", link end
    function tip:HookScript(_, fn) self.hooks[#self.hooks + 1] = fn end
    function tip:GetName() return "TestTip" end
    function tip:NumLines() return #texts end
    for i, text in ipairs(texts) do _G["TestTipTextLeft" .. i] = { GetText = function() return text end } end
    TT.Prepare(tip)
    return tip
end
ITEM_SOULBOUND, ITEM_BIND_ON_PICKUP, ITEM_BIND_QUEST = "Soulbound", "Binds when picked up", "Quest Item"
T.Market.CanUse = function(class) return class ~= "HUNTER" end        -- you, the hunter, cannot use plate
Api.Invalidate(); Alts.contexts = nil
local tip = NewTip(Link(11), { "Item 11", "Binds when equipped" })
TT.AddTooltip(tip)
assert(#tip.lines == 1 and tip.lines[1] == "Better for Sultry (Warrior 34) | +100.0%", "a line for the alt although you cannot use it: " .. table.concat(tip.lines, ";"))
tip = NewTip(Link(11), { "Item 11", "Soulbound" })
TT.AddTooltip(tip)
assert(#tip.lines == 0, "a soulbound copy: nothing")
T.db.gearjudge.alts = false
tip = NewTip(Link(11), { "Item 11" }); TT.AddTooltip(tip)
assert(#tip.lines == 0, "off")
T.db.gearjudge.alts = true
T.db.gearjudge.tooltip = false
tip = NewTip(Link(11), { "Item 11" }); TT.AddTooltip(tip)
assert(#tip.lines == 1 and tip.lines[1]:find("Better for Sultry", 1, true), "the alt line does not depend on your own line")
T.db.gearjudge.tooltip = true
-- Item data on its way: the tooltip is shown again when it arrives.
notLoaded[40] = true
tip = NewTip(Link(40), { "Item 40" }); TT.AddTooltip(tip)
assert(TT.pending[tip] == Link(40), "asked to refresh")
notLoaded[40] = nil

print("PASS: gear for other characters")
