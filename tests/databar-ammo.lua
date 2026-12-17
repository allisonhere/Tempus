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
print("PASS: info bar ammo")
