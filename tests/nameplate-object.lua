-- Nameplates: world objects such as the fishing bobber show a name without a health bar.
-- Run: lua5.1 tests/nameplate-object.lua
local src = io.open("Modules/Nameplates/Nameplates.lua"):read("*a")
local block = src:match("(local object = Bool%(UnitIsGameObject, unit%).-)\n    NP:Layout%(f%)")
assert(block, "object handling not found")
local decide = assert(loadstring("local unit, Bool, IsHostile, NP, UnitIsGameObject = ...\n"
    .. "local f = {}\n" .. block .. "\nreturn f"))

local function Plate(isObject, hostile, friendlyNameOnly)
    return decide("nameplate1", function(fn, u) return fn(u) end, function() return hostile end,
        { db = { friendlyNameOnly = friendlyNameOnly } }, function() return isObject end)
end

local f = Plate(true, true, false)
assert(f.nameOnly == true and f.hostile == false, "objects: name only, never hostile")
f = Plate(false, true, true)
assert(not f.nameOnly and f.hostile, "enemies keep their bar")
f = Plate(false, false, true)
assert(f.nameOnly and not f.hostile, "friendly name-only setting still applies")
f = Plate(false, false, false)
assert(not f.nameOnly, "friendly bars when name-only is off")
print("nameplate object ok")
