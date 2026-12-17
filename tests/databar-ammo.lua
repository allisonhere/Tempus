-- Info bar: equipped ammunition text.
local T = { Style = {}, NewModule = function() end, Num = function(v) return type(v) == "number" end,
    issecret = function() return false end, accentHex = "ffffff" }
local count, texture = 350, 132382
function GetInventoryItemCount(unit, slot) assert(unit == "player" and slot == 0); return count end
function GetInventoryItemTexture(unit, slot) assert(unit == "player" and slot == 0); return texture end
function GetInventorySlotInfo() return 0 end
assert(loadfile("Modules/Minimap/DataBar.lua"))("Tempus", T)
local DB = T.DataBar
local ammo = DB.texts.ammo
assert(ammo and ammo.label == "Ammo", "listed as an info bar choice")
assert(ammo.text() == "Ammo |cffffffff350|r", "plenty of ammo uses the accent color")
count = 189
assert(ammo.text() == "Ammo |cffffbf62189|r", "low ammo turns amber")
count, texture = 1, nil
assert(ammo.text() == "Ammo |cffffbf620|r", "a count of one with no ammo item is empty")
count, texture = 1, 132382
assert(ammo.text() == "Ammo |cffffbf621|r", "a real stack of one stays one")
GetInventoryItemCount = function() error("no ammo slot") end
assert(ammo.text() == "Ammo |cffffffff--|r", "unreadable count shows dashes")

-- With the bags readable, arrows and shot are counted apart, every stack of each kind together.
local bags = {
    [0] = { { itemID = 2512, stackCount = 200 }, { itemID = 6948, stackCount = 1 }, false, { itemID = 2519, stackCount = 200 } },
    [1] = { { itemID = 2519, stackCount = 200 }, { itemID = 8068, stackCount = 61 } },
}
local classes = { [2512] = { 6, 2 }, [2519] = { 6, 3 }, [8068] = { 6, 3 }, [6948] = { 15, 0 } }
C_Container = {
    GetContainerNumSlots = function(bag) return bags[bag] and #bags[bag] or 0 end,
    GetContainerItemInfo = function(bag, slot) return bags[bag][slot] or nil end,
}
C_Item = { GetItemInfoInstant = function(id) local c = classes[id]; return id, "", "", "", 1, c[1], c[2] end }
local arrows, shot = DB.AmmoCarried()
assert(arrows == 200 and shot == 461, "every stack of a kind adds up; other items do not count")
assert(ammo.text() == "Arrows |cffffffff200|r  Shot |cffffffff461|r", ammo.text())
bags[0][1].stackCount = 40
assert(ammo.text() == "Arrows |cffffbf6240|r  Shot |cffffffff461|r", "each count turns amber on its own")
local lines = {}
ammo.tooltip({ AddLine = function() end, AddDoubleLine = function(_, left, right) lines[#lines + 1] = left .. "=" .. tostring(right) end })
assert(table.concat(lines, ",") == "Arrows=40,Shot=461", table.concat(lines, ","))
-- One kind only is plain "Ammo", from the bags.
bags[0][1] = false
assert(ammo.text() == "Ammo |cffffffff461|r", ammo.text())
bags = { [0] = { { itemID = 2512, stackCount = 150 } } }
assert(ammo.text() == "Ammo |cffffbf62150|r", "arrows alone count too")
-- No ammunition in the bags: the ammo slot's count is what is left to go on.
bags = { [0] = { { itemID = 6948, stackCount = 1 } } }
GetInventoryItemCount = function() return 350 end
assert(ammo.text() == "Ammo |cffffffff350|r")
print("PASS: info bar ammo")
