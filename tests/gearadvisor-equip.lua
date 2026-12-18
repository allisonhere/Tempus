-- Gear Advisor equip rules: dual wield, two-handers, off hands, unique-equipped.
local T = {}
assert(loadfile("Modules/GearAdvisor/EquipRules.lua"))("Tempus", T)
local R = T.GearAdvisor.EquipRules

-- Dual wield: the game's yes wins; a no is trusted only for classes that do not always learn it.
assert(R.CanDualWield("DRUID", 60, false) == false, "druids never dual wield")
assert(R.CanDualWield("DRUID", 60, nil) == false, "unknown druid counts as no")
assert(R.CanDualWield("ROGUE", 22, false) == true, "a rogue's no is not trusted past the learn level")
assert(R.CanDualWield("ROGUE", 5, false) == false, "a rogue below the learn level cannot")
assert(R.CanDualWield("WARRIOR", 19, nil) == false and R.CanDualWield("WARRIOR", 20, nil) == true, "warrior learns it at 20")
assert(R.CanDualWield("SHAMAN", 40, true) == true, "a shaman who learned it can")
assert(R.CanDualWield("SHAMAN", 40, nil) == false, "a shaman with no answer counts as no")

-- A one-hander only competes for the off hand when the character can dual wield.
assert(#R.Slots("INVTYPE_WEAPON", false) == 1 and R.Slots("INVTYPE_WEAPON", false)[1] == 16, "no dual wield: main hand only")
assert(#R.Slots("INVTYPE_WEAPON", true) == 2, "dual wield: both hands")
assert(R.Slots("INVTYPE_FINGER", false)[2] == 12 and R.Slots("INVTYPE_TRINKET", false)[2] == 14, "rings and trinkets take either slot")
assert(R.Slots("INVTYPE_NOPE", true) == nil, "unknown type")

-- The level you give up is the lowest slot; an empty slot is 0; an unreadable one gives nothing.
local worn = { [11] = 30, [12] = 18, [16] = 25 }
assert(R.Baseline("INVTYPE_FINGER", false, function(s) return worn[s] or 0 end) == 18, "ring replaces the weaker ring")
assert(R.Baseline("INVTYPE_WEAPON", false, function(s) return worn[s] or 0 end) == 25, "druid compares the main hand only")
assert(R.Baseline("INVTYPE_WEAPON", true, function(s) return worn[s] or 0 end) == 0, "dual wielder with an empty off hand: anything is an upgrade")
assert(R.Baseline("INVTYPE_FINGER", false, function(s) if s == 11 then return nil end return 5 end) == nil, "unreadable slot: no baseline")

-- What else comes off.
assert(R.Displaced("INVTYPE_2HWEAPON", { [17] = "INVTYPE_SHIELD" }) == "Also takes off your shield")
assert(R.Displaced("INVTYPE_2HWEAPON", { [17] = "INVTYPE_HOLDABLE" }) == "Also takes off your off hand")
assert(R.Displaced("INVTYPE_2HWEAPON", { [16] = "INVTYPE_WEAPON" }) == nil, "empty off hand: nothing extra")
assert(R.Displaced("INVTYPE_SHIELD", { [16] = "INVTYPE_2HWEAPON" }) == "Takes off your two-hander")
assert(R.Displaced("INVTYPE_WEAPON", { [16] = "INVTYPE_2HWEAPON" }) == "Takes off your two-hander")
assert(R.Displaced("INVTYPE_CHEST", { [16] = "INVTYPE_2HWEAPON" }) == nil, "other slots are unaffected")

-- Unique-equipped.
assert(R.UniqueConflict(100, true, { 100, 7 }) == true, "unique and already worn")
assert(R.UniqueConflict(100, false, { 100 }) == false, "not unique: a second is fine")
assert(R.UniqueConflict(100, true, { 7, 8 }) == false, "unique but not worn")
print("PASS: gear advisor equip rules (dual wield, slot baselines, displaced gear, unique-equipped)")

-- Equip the best carried gear: the plan, then the equipping ----------------------------------------------
local printed = {}
T.Num = function(v) return type(v) == "number" end
T.Print = function(_, fmt, ...) printed[#printed + 1] = select("#", ...) > 0 and fmt:format(...) or fmt end
assert(loadfile("Modules/GearAdvisor/Equip.lua"))("Tempus", T)
local E = T.GearAdvisor.Equip

local function Res(slot, upgrade, extra)
    local r = { slot = slot, upgrade = upgrade, upgradePct = upgrade / 10, replaces = { slot }, equipped = false }
    for k, v in pairs(extra or {}) do r[k] = v end
    return r
end
local function Show(picks)
    local out = {}
    for _, p in ipairs(picks) do out[#out + 1] = p.link .. "@" .. p.slot end
    return table.concat(out, " ")
end

assert(#E.Plan({}) == 0 and #E.Plan(nil) == 0, "nothing scored: nothing planned")

-- The best per slot, best first; worn items, non-upgrades and items above the character's level never.
local picks = E.Plan({
    { link = "helmA", result = Res(1, 5) },
    { link = "helmB", result = Res(1, 9) },
    { link = "chest", result = Res(5, 20) },
    { link = "legsWorn", result = Res(7, 0, { equipped = true }) },
    { link = "cloakSame", result = Res(15, 0) },
    { link = "bootsWorse", result = Res(8, -3) },
    { link = "glovesLater", result = Res(10, 50, { requiredLevel = 40 }) },
    { link = "unscored" },
})
assert(Show(picks) == "chest@5 helmB@1", "got " .. Show(picks))
assert(picks[1].pct == 2 and picks[2].pct == 0.9, "each pick carries its percent")

-- Rings: both score against the weaker ring (slot 11). The second takes slot 12 only through its `alt`,
-- which says what it gives there.
picks = E.Plan({
    { link = "ringA", result = Res(11, 8), alt = { slot = 12, upgrade = 5, pct = 0.5 } },
    { link = "ringB", result = Res(11, 6), alt = { slot = 12, upgrade = 3, pct = 0.3 } },
})
assert(Show(picks) == "ringA@11 ringB@12", "got " .. Show(picks))
assert(picks[2].pct == 0.3 and picks[2].upgrade == 3, "the second ring is worth what it gives in the other slot")
picks = E.Plan({
    { link = "ringA", result = Res(11, 8), alt = { slot = 12, upgrade = 5 } },
    { link = "ringB", result = Res(11, 2), alt = { slot = 12, upgrade = -1 } },
})
assert(Show(picks) == "ringA@11", "a ring worse than the other worn ring stays in the bag; got " .. Show(picks))
picks = E.Plan({ { link = "ringA", result = Res(11, 8) }, { link = "ringB", result = Res(11, 6) } })
assert(Show(picks) == "ringA@11", "nothing known about the other slot: one ring; got " .. Show(picks))

-- One copy fills one slot; two copies fill two.
local ring = Res(11, 8)
picks = E.Plan({ { link = "ring", result = ring, alt = { slot = 12, upgrade = 5 } } })
assert(Show(picks) == "ring@11", "one copy is never planned twice; got " .. Show(picks))
picks = E.Plan({ { link = "ring", result = ring, alt = { slot = 12, upgrade = 5 } },
    { link = "ring", result = ring, alt = { slot = 12, upgrade = 5 } } })
assert(Show(picks) == "ring@11 ring@12", "two copies supplied: both slots; got " .. Show(picks))

-- A two-hander claims both hands and loses only to a main hand and off hand that give more together.
local twoHand = { link = "claymore", result = Res(16, 10, { replaces = { 16, 17 } }) }
picks = E.Plan({ twoHand, { link = "sword", result = Res(16, 6) }, { link = "shield", result = Res(17, 3) } })
assert(Show(picks) == "claymore@16" and picks[1].both == true, "10 beats 6 + 3; got " .. Show(picks))
picks = E.Plan({ twoHand, { link = "sword", result = Res(16, 6) }, { link = "shield", result = Res(17, 5) } })
assert(Show(picks) == "sword@16 shield@17" and picks[1].both == nil, "6 + 5 beats 10; got " .. Show(picks))
picks = E.Plan({ twoHand, { link = "sword", result = Res(16, 12) } })
assert(Show(picks) == "sword@16", "a main hand alone that gives more; got " .. Show(picks))
picks = E.Plan({ twoHand, { link = "sword", result = Res(16, 5) }, { link = "shield", result = Res(17, 5) } })
assert(Show(picks) == "claymore@16", "a tie keeps the two-hander; got " .. Show(picks))
picks = E.Plan({ twoHand, { link = "maul", result = Res(16, 14, { replaces = { 16, 17 } }) }, { link = "helm", result = Res(1, 1) } })
assert(Show(picks) == "maul@16 helm@1", "the better of two two-handers; got " .. Show(picks))
picks = E.Plan({ { link = "claymoreWorse", result = Res(16, -2, { replaces = { 16, 17 } }) } })
assert(#picks == 0, "a two-hander that is no upgrade")

-- With a two-hander worn (worth 100 here), a shield takes it off: both hands change and the shield sits in
-- the off hand. It is worn next to a one-hander from the bags, never instead of one.
local function OffHand(score)
    return Res(17, score - 100, { replaces = { 16, 17 }, itemScore = score, characterScore = 1000 })
end
local function OneHand(score) return Res(16, score - 100, { itemScore = score, characterScore = 1000 }) end
picks = E.Plan({ { link = "sword", result = OneHand(110) }, { link = "shield", result = OffHand(115) } })
assert(Show(picks) == "sword@16 shield@17", "the shield does not shut the sword out; got " .. Show(picks))
assert(picks[1].both == nil and picks[2].both == nil, "each goes to its own hand")
assert(picks[1].upgrade == 10 and picks[2].upgrade == 115 and picks[2].pct == 11.5,
    "the sword is measured against the two-hander, the shield adds all it is worth")
picks = E.Plan({ { link = "shield", result = OffHand(115) }, { link = "helm", result = Res(1, 50) }, { link = "sword", result = OneHand(110) } })
assert(Show(picks) == "sword@16 shield@17 helm@1", "the one-hander goes on before its shield; got " .. Show(picks))
picks = E.Plan({ { link = "sword", result = OneHand(90) }, { link = "shield", result = OffHand(40) } })
assert(Show(picks) == "sword@16 shield@17", "90 + 40 beats the two-hander though neither does alone; got " .. Show(picks))
picks = E.Plan({ { link = "sword", result = OneHand(50) }, { link = "shield", result = OffHand(40) } })
assert(#picks == 0, "50 + 40 does not: the two-hander stays; got " .. Show(picks))
picks = E.Plan({ { link = "sword", result = OneHand(110) }, { link = "shield", result = OffHand(0) } })
assert(Show(picks) == "sword@16", "a shield worth nothing is not put on; got " .. Show(picks))
picks = E.Plan({ { link = "dagger", result = OneHand(60) }, { link = "sword", result = OneHand(90) },
    { link = "buckler", result = OffHand(20) }, { link = "shield", result = OffHand(40) } })
assert(Show(picks) == "sword@16 shield@17", "the best of each; got " .. Show(picks))
-- Another two-hander in the bags competes with the pair.
picks = E.Plan({ { link = "sword", result = OneHand(110) }, { link = "shield", result = OffHand(115) },
    { link = "maul", result = Res(16, 130, { replaces = { 16, 17 } }) } })
assert(Show(picks) == "maul@16" and picks[1].both == true, "130 beats 10 + 115; got " .. Show(picks))
picks = E.Plan({ { link = "sword", result = OneHand(110) }, { link = "shield", result = OffHand(115) },
    { link = "maul", result = Res(16, 120, { replaces = { 16, 17 } }) } })
assert(Show(picks) == "sword@16 shield@17", "10 + 115 beats 120; got " .. Show(picks))
-- No one-hander at all: a shield that beats the two-hander alone still goes on, placed by the game.
picks = E.Plan({ { link = "shield", result = OffHand(115) } })
assert(Show(picks) == "shield@17" and picks[1].both == true and picks[1].upgrade == 15, "got " .. Show(picks))
assert(#E.Plan({ { link = "shield", result = OffHand(40) } }) == 0, "a shield alone that is worse than the two-hander")

-- Carried and Run, against a faked game.
local bags = {
    { id = 1, link = "helm", source = "bags" }, { id = 2, link = "ring", source = "bags" },
    { id = 2, link = "ring", source = "bags" }, { id = 3, link = "bankHelm", source = "bank" },
    { id = 4, link = "junk", source = "bags" }, { id = 5, link = "uniqueRing", source = "bags" },
    { id = 6, link = "claymore", source = "bags" },
}
local results = {
    helm = Res(1, 4, { itemScore = 9, characterScore = 100, upgradePct = 4 }),
    bankHelm = Res(1, 40, { itemScore = 45, characterScore = 100 }),
    ring = Res(11, 7, { itemScore = 10, characterScore = 100, upgradePct = 7 }),      -- worn: 3 in slot 11, 6 in slot 12
    uniqueRing = Res(11, 5, { itemScore = 8, characterScore = 100, upgradePct = 5 }),
    claymore = Res(16, 2, { itemScore = 30, characterScore = 100, upgradePct = 2, replaces = { 16, 17 } }),
    wornRing12 = Res(12, 0, { equipped = true, itemScore = 6 }),
}
T.GearAdvisor.Sources = { Owned = function() return bags end }
T.GearAdvisor.Api = { ScoreItem = function(link) return results[link] end }
T.GearAdvisor.Judge = { PercentText = function(pct) return ("%+.1f%%"):format(pct) end }
function GetInventoryItemLink(_, slot) if slot == 12 then return "wornRing12" end end
C_Item = { GetItemUniquenessByID = function(id) return id == 5 end }

local carried = E.Carried()
assert(#carried == 5, "bags only, and only what could be scored; got " .. #carried)
assert(carried[2].link == "ring" and carried[2].alt.slot == 12 and carried[2].alt.upgrade == 4 and carried[2].alt.pct == 4,
    "a ring's other slot: 10 against the 6 worn there")
assert(carried[1].alt == nil, "a helm has one slot")
assert(carried[4].link == "uniqueRing" and carried[4].alt == nil, "a unique ring is never planned for the second slot")
assert(E.Count() == 4, "helm, two rings, claymore; got " .. E.Count())

local combat, calls = true, {}
function InCombatLockdown() return combat end
function EquipItemByName(link, slot) calls[#calls + 1] = link .. "@" .. tostring(slot) end
assert(E.Run() == 0 and #calls == 0, "nothing is equipped in combat")
assert(#printed == 1 and printed[1]:find("combat", 1, true), "and the player is told why")

combat, printed = false, {}
assert(E.Run() == 4, "four items equipped")
assert(table.concat(calls, " ") == "ring@11 helm@1 ring@12 claymore@nil",
    "best first, each to its slot, the two-hander left to the game; got " .. table.concat(calls, " "))
assert(#printed == 1 and printed[1]:find("ring (+7.0%)", 1, true) and printed[1]:find("helm (+4.0%)", 1, true),
    "one line naming what went on: " .. tostring(printed[1]))

-- The newer client's function is used when it exists.
local modern = {}
C_Item.EquipItemByName = function(link, slot) modern[#modern + 1] = link end
calls = {}
assert(E.Run() == 4 and #modern == 4 and #calls == 0, "C_Item.EquipItemByName wins")
C_Item.EquipItemByName = nil

-- Nothing better in the bags.
bags, calls, printed = { { id = 4, link = "junk", source = "bags" }, { id = 3, link = "bankHelm", source = "bank" } }, {}, {}
assert(E.Run() == 0 and #calls == 0 and E.Count() == 0, "the bank is not equipped from")
assert(#printed == 1 and printed[1]:find("nothing in your bags is an upgrade", 1, true), "and says so")

-- A two-hander worn, a sword and a shield in the bags: both are put on, the sword first.
bags = { { id = 7, link = "shield", source = "bags" }, { id = 8, link = "sword", source = "bags" } }
results = { shield = OffHand(115), sword = OneHand(110) }
calls, printed = {}, {}
assert(E.Run() == 2 and table.concat(calls, " ") == "sword@16 shield@17", "got " .. table.concat(calls, " "))

-- Missing modules: an empty plan, not an error.
T.GearAdvisor.Sources = nil
assert(#E.Carried() == 0 and E.Count() == 0)
print("PASS: gear advisor equip (plan per slot, ring pairs, two-handers, equipping in and out of combat)")

-- The real judge behind the button: a second copy of a worn item ---------------------------------------------
-- A dual wielder wears a sword and a weak dagger, a strong ring and a weak one. The bags hold another of the
-- same sword and another of the same ring: the links are identical to the worn ones.
local T2 = { db = { market = { gearRole = "AUTO" } } }
local said = {}
T2.Print = function(_, fmt, ...) said[#said + 1] = select("#", ...) > 0 and fmt:format(...) or fmt end
T2.Market = {
    RoleWeights = function() return { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 10, ITEM_MOD_STRENGTH_SHORT = 1 }, "Fury", "chosen", "test", "FURY" end,
    CanUse = function() return true end,
}
for _, file in ipairs({ "EquipRules", "Weights", "Scoring", "Judge", "Api", "Sources", "Equip" }) do
    assert(loadfile("Modules/GearAdvisor/" .. file .. ".lua"))("Tempus", T2)
end
local gear = {
    [1] = { "Sword", "INVTYPE_WEAPON", 2, { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 5 } },
    [2] = { "Dagger", "INVTYPE_WEAPON", 2, { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 2 } },
    [3] = { "Ring", "INVTYPE_FINGER", 4, { ITEM_MOD_STRENGTH_SHORT = 20 } },
    [4] = { "Weak Ring", "INVTYPE_FINGER", 4, { ITEM_MOD_STRENGTH_SHORT = 5 } },
}
local function Link(id) return ("|Hitem:%d::::::::60|h[%s]|h"):format(id, gear[id][1]) end
local function Id(item) return type(item) == "number" and item or tonumber(tostring(item):match("item:(%d+)")) end
local wornNow = { [16] = Link(1), [17] = Link(2), [11] = Link(3), [12] = Link(4) }
local inBags = { Link(1), Link(3) }
function UnitClass() return "Warrior", "WARRIOR" end
function UnitLevel() return 60 end
function GetInventoryItemLink(_, slot) return wornNow[slot] end
C_Item = {
    GetItemInfoInstant = function(item) local id = Id(item); return id, "Type", "Sub", gear[id][2], 1, gear[id][3], 0 end,
    GetItemInfo = function(item) return gear[Id(item)][1], item, 2, 60, 1 end,
    GetItemStats = function(item) return gear[Id(item)][4] end,
    GetItemUniquenessByID = function() return false end,
}
C_Container = {
    GetContainerNumSlots = function(bag) return bag == 0 and #inBags or 0 end,
    GetContainerItemInfo = function(_, slot) return { itemID = Id(inBags[slot]), hyperlink = inBags[slot] } end,
}
local put = {}
function EquipItemByName(link, slot) put[#put + 1] = link:match("%[(.-)%]") .. "@" .. tostring(slot) end
assert(T2.GearAdvisor.Equip.Run() == 2, "the spare sword and the spare ring are upgrades: " .. tostring(said[1]))
assert(table.concat(put, " ") == "Sword@17 Ring@12", "each beside its worn twin; got " .. table.concat(put, " "))
print("PASS: gear advisor equip (a second copy of a worn sword or ring goes in the other slot)")
