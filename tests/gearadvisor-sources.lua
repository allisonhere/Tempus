-- Gear Advisor sources: gear the saved recipes make, and gear the account already holds.
local T = {
    Num = function(v) return type(v) == "number" end,
    CharacterKey = function() return "Me - Realm" end,
}
-- Item classes: 2 weapon, 4 armor, 0 consumable, 7 trade goods.
local items = {
    [100] = { 4, "INVTYPE_CHEST" }, [101] = { 4, "INVTYPE_HAND" }, [102] = { 2, "INVTYPE_WEAPON" },
    [103] = { 4, "INVTYPE_FEET" }, [104] = { 4, "INVTYPE_LEGS" }, [105] = { 4, "INVTYPE_HEAD" },
    [106] = { 4, "INVTYPE_WAIST" }, [107] = { 4, "INVTYPE_FINGER" }, [108] = { 4, "INVTYPE_CLOAK" },
    [200] = { 0, "" }, [201] = { 4, "INVTYPE_BODY" }, [202] = { 4, "INVTYPE_TABARD" }, [203] = { 7, "" },
    [204] = { 4, "" }, [205] = { 1, "INVTYPE_BAG" },
}
local instantCalls = 0
C_Item = { GetItemInfoInstant = function(item)
    instantCalls = instantCalls + 1
    local id = type(item) == "number" and item or tonumber(tostring(item):match("item:(%d+)"))
    local it = items[id]
    if it then return id, "Type", "Sub", it[2], 1, it[1], 0 end
end }

assert(loadfile("Modules/Professions/Planner.lua"))("Tempus", T)
assert(loadfile("Modules/GearAdvisor/Sources.lua"))("Tempus", T)
local S = T.GearAdvisor.Sources

-- Nothing saved, no modules: empty lists, no errors.
TempusDB = nil
assert(#S.Crafted() == 0 and #S.Owned() == 0, "no saved data")
TempusDB = {}
assert(#S.Crafted() == 0 and #S.Owned() == 0, "empty saved data")

-- Crafted -------------------------------------------------------------------------------------------------------
local prices = { [1] = 100, [2] = 250, [3] = 40 }            -- reagent 9 has no price
local resaleAsked = false
T.Professions.Scan = {
    Price = function(id) return prices[id] end,
    Resale = function() resaleAsked = true; return 99999 end,
}
local function Recipe(id, name, out, reagents, extra)
    local r = { id = id, name = name, gray = 150, reagents = reagents, output = out and { id = out, qty = 1 } or nil }
    for k, v in pairs(extra or {}) do r[k] = v end
    return r
end
TempusDB.professionData = {
    ["Me - Realm"] = {
        Tailoring = { skill = 100, max = 150, recipes = {
            Recipe(1, "Robe", 100, { { id = 1, qty = 3 }, { id = 2, qty = 1 } }),                         -- 550
            Recipe(2, "Gloves", 101, { { id = 1, qty = 2 } }, { learned = false, source = "Trainer: Ann" }),
            Recipe(3, "Mystery Boots", 103, { { id = 1, qty = 1 }, { id = 9, qty = 1 } }),                -- unpriced
            Recipe(4, "Potion", 200, { { id = 1, qty = 1 } }),                                            -- not gear
            Recipe(5, "No Output", nil, { { id = 1, qty = 1 } }),
            Recipe(6, "Leggings", 104, { { id = 2, qty = 4 } }),                                          -- 1000
            Recipe(7, "Cheap Leggings", 104, { { id = 3, qty = 5 } }),                                    -- 200
            Recipe(8, "Hat", 105, { { id = 3, qty = 1 } }, { learned = false, source = "Vendor" }),       -- 40
            Recipe(13, "Belt", 106, { { id = 3, qty = 2 } }, { learned = false, source = "Drop" }),       -- 80
            Recipe(14, "Odd Ring", 107, { { id = 9, qty = 1 } }),                                         -- unpriced
        } },
    },
    ["Alt - Realm"] = {
        Blacksmithing = { skill = 200, max = 225, recipes = {
            Recipe(9, "Sword", 102, { { id = 2, qty = 2 } }),                                             -- 500
            Recipe(10, "Alt Gloves", 101, { { id = 1, qty = 2 } }, { learned = false, source = "Drop" }), -- excluded
            Recipe(11, "Robe", 100, { { id = 1, qty = 3 }, { id = 2, qty = 1 } }),                        -- same cost as mine
            Recipe(12, "Hat", 105, { { id = 3, qty = 1 } }),                                              -- same cost, learned
            Recipe(15, "Belt", 106, { { id = 3, qty = 1 } }),                                             -- 40: cheaper
            Recipe(16, "Ring", 107, { { id = 3, qty = 3 } }),                                             -- 120, mine unpriced
            Recipe(17, "Alt Cloak", 108, { { id = 3, qty = 1 } }, { learned = false, source = "Drop" }),  -- excluded
        } },
    },
    ["Broken - Realm"] = "not a table",
}
local crafted = S.Crafted()
local by = {}
for _, e in ipairs(crafted) do
    assert(not by[e.id], "one entry per output item")
    assert(e.source == "craft" and e.link == "item:" .. e.id)
    by[e.id] = e
end
assert(#crafted == 8, "eight gear items, got " .. #crafted)
assert(crafted[1].id == 100 and crafted[8].id == 107, "sorted by item")
assert(not by[200], "a potion is not gear")
assert(not by[108], "a recipe an alt has not learned makes nothing")

local robe = by[100]
assert(robe.cost == 550 and robe.priced == true, "materials cost, nothing taken off for resale")
assert(not resaleAsked, "resale is never asked for")
assert(robe.who == nil and robe.learned == true and robe.recipe == 1, "same cost: this character's recipe wins")
assert(robe.profession == "Tailoring" and robe.recipeName == "Robe" and robe.gray == 150 and robe.where == nil)

local gloves = by[101]
assert(gloves.learned == false and gloves.where == "Trainer: Ann" and gloves.who == nil and gloves.cost == 200,
    "own unlearned recipe is listed with where to learn it; the alt's unlearned one is not")
assert(gloves.recipe == 2)

local boots = by[103]
assert(boots.cost == nil and boots.priced == false, "a reagent with no price leaves the cost unknown")

local sword = by[102]
assert(sword.who == "Alt" and sword.learned == true and sword.cost == 500 and sword.profession == "Blacksmithing",
    "an alt's learned recipe, named by character")

assert(by[104].recipe == 7 and by[104].cost == 200, "the cheapest recipe for an item is kept")
assert(by[105].who == nil and by[105].learned == false, "same cost: this character before a learned alt")
assert(by[106].who == "Alt" and by[106].cost == 40, "a cheaper alt recipe beats this character's dearer one")
assert(by[107].who == "Alt" and by[107].cost == 120, "a priced recipe beats an unpriced one")

-- The saved character name is used when the bags module knows it.
T.Bags = { Characters = { Record = function(key) if key == "Alt - Realm" then return { name = "Altina" } end end } }
for _, e in ipairs(S.Crafted()) do if e.id == 102 then assert(e.who == "Altina") end end

-- No professions module: the items are still listed, without a cost.
local saved = T.Professions
T.Professions = nil
local bare = S.Crafted()
assert(#bare == 8 and bare[1].cost == nil and bare[1].priced == false, "no planner: unpriced entries")
T.Professions = saved

-- Owned ---------------------------------------------------------------------------------------------------------
T.Bags = nil
local function Row(container, slot, id, extra)
    local r = { container = container, slot = slot, itemID = id, link = "|Hitem:" .. id .. "::::|h[Item " .. id .. "]|h", count = 1 }
    for k, v in pairs(extra or {}) do r[k] = v end
    return r
end
TempusDB.inventories = {
    ["Me - Realm"] = { name = "Me", updated = 50, storages = {
        CARRIED = { items = { Row(0, 1, 105) } },                                   -- stale: the live snapshot wins
        BANK = { items = { Row(-1, 3, 102), Row(-1, 4, 203), Row(-1, 5, 106, { bound = true }) } },
        REAGENT = { items = { Row(-3, 1, 104) } },
    } },
    ["Alt - Realm"] = { name = "Altina", updated = 40, storages = {
        CARRIED = { items = { Row(1, 2, 103), Row(1, 3, 104, { bound = true }), Row(1, 4, 200) } },
        BANK = { items = { Row(-1, 1, 107) } },
        REAGENT = { items = { Row(-3, 1, 100) } },
    } },
}
assert(loadfile("Modules/Bags/Inventory.lua"))("Tempus", T)
assert(loadfile("Modules/Bags/Characters.lua"))("Tempus", T)
local function Live(container, slot, id, link)
    return { location = { storage = "CARRIED", container = container, slot = slot }, itemID = id, link = link, empty = not id }
end
T.Bags.snapshots = { CARRIED = { slots = {
    Live(0, 1, 100, "|Hitem:100::::|h[Robe of the Owl]|h"),
    Live(0, 2), Live(0, 3, 200, "|Hitem:200|h[Potion]|h"), Live(0, 4, 201, "|Hitem:201|h[Shirt]|h"),
    Live(1, 1, 202, "|Hitem:202|h[Tabard]|h"), Live(1, 2, 204, "|Hitem:204|h[Armor Token]|h"),
    Live(1, 3, 205, "|Hitem:205|h[Bag]|h"), Live(2, 5, 107, "|Hitem:107|h[Ring]|h"), Live(2, 6, 107, "|Hitem:107|h[Ring]|h"),
    Live(2, 7, 101),
} } }

local owned = S.Owned()
local function Find(source, id)
    local found = {}
    for _, e in ipairs(owned) do if e.source == source and e.id == id then found[#found + 1] = e end end
    return found
end
local function CountOf(source)
    local n = 0
    for _, e in ipairs(owned) do if e.source == source then n = n + 1 end end
    return n
end
assert(CountOf("bags") == 4, "robe, two rings and gloves; got " .. CountOf("bags"))
local robeIn = Find("bags", 100)[1]
assert(robeIn.link == "|Hitem:100::::|h[Robe of the Owl]|h" and robeIn.bag == 0 and robeIn.slot == 1 and robeIn.cost == 0
    and robeIn.who == nil, "the full link and where it sits")
local rings = Find("bags", 107)
assert(#rings == 2 and rings[1].slot == 5 and rings[2].slot == 6 and rings[1].bag == 2, "each copy is its own entry")
assert(Find("bags", 101)[1].link == "item:101", "no link known: the plain item link")
assert(#Find("bags", 105) == 0, "the saved bags are not read when a live snapshot exists")
assert(#Find("bags", 200) + #Find("bags", 201) + #Find("bags", 202) + #Find("bags", 204) + #Find("bags", 205) == 0,
    "potions, shirts, tabards, tokens and bags are not gear")

assert(CountOf("bank") == 2, "sword and the bound belt; got " .. CountOf("bank"))
assert(#Find("bank", 102) == 1 and #Find("bank", 106) == 1, "this character's own bound gear counts")
assert(Find("bank", 102)[1].who == nil and Find("bank", 102)[1].cost == 0)
assert(#Find("bank", 104) == 0, "the reagent bank holds no gear to wear")

assert(CountOf("alt") == 2, "boots and ring; got " .. CountOf("alt"))
local altBoots = Find("alt", 103)[1]
assert(altBoots.who == "Altina" and altBoots.cost == 0 and altBoots.link:find("item:103", 1, true), "an alt's unbound gear")
assert(#Find("alt", 107) == 1, "an alt's bank counts too")
assert(#Find("alt", 104) == 0, "an alt's bound gear cannot be sent")
assert(#Find("alt", 200) == 0, "an alt's potions are not gear")

-- The open bank is read live instead of the saved copy.
T.Bags.snapshots.BANK = { slots = { Live(-1, 1, 103, "|Hitem:103|h[Boots]|h") } }
owned = S.Owned()
assert(CountOf("bank") == 1 and #Find("bank", 103) == 1, "live bank snapshot")
T.Bags.snapshots.BANK = nil

-- No live snapshot (the Bags module is off): the bags are read from the game.
T.Bags.snapshots = nil
local bagItems = { [0] = { { itemID = 104, hyperlink = "|Hitem:104|h[Legs]|h" }, nil, { itemID = 203 } }, [3] = { { itemID = 102 } } }
C_Container = {
    GetContainerNumSlots = function(bag) return bagItems[bag] and 3 or 0 end,
    GetContainerItemInfo = function(bag, slot) return bagItems[bag] and bagItems[bag][slot] end,
}
owned = S.Owned()
assert(CountOf("bags") == 2, "legs and sword from the game; got " .. CountOf("bags"))
assert(Find("bags", 104)[1].link == "|Hitem:104|h[Legs]|h" and Find("bags", 102)[1].bag == 3 and Find("bags", 102)[1].slot == 1)

-- Neither: the saved copy of the bags.
C_Container = nil
owned = S.Owned()
assert(CountOf("bags") == 1 and #Find("bags", 105) == 1, "saved bags as the last resort")

print("PASS: gear advisor sources (crafted gear with costs and owners, gear in bags, bank and on alts)")
