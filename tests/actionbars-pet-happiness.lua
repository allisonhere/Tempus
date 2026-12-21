-- Action bars: a Hunter's pet happiness icon sits under the pet bar and follows the pet.
local function stub()
    return setmetatable({}, { __index = function(_, k) if type(k) == "string" and k:match("^%u") then return function() end end end })
end
local badges = {}
CreateFrame = function(kind, _, parent)
    local f = stub()
    f.parent = parent
    f.SetTexCoord = function(self, l, r) self.coords = { l, r } end
    f.SetTexture = function(self, t) self.texture = t end
    f.SetPoint = function(self, ...) self.point = { ... } end
    f.Show = function(self) self.shown = true end
    f.Hide = function(self) self.shown = false end
    f.CreateTexture = function() local t = stub(); t.SetTexCoord = f.SetTexCoord; t.SetTexture = f.SetTexture; return t end
    badges[#badges + 1] = f
    return f
end
local secret = {}
local pet, happiness, damage, class = true, 3, 25, "HUNTER"
function UnitExists() return pet end
function UnitClass() return class, class end
C_PetInfo = { GetPetHappiness = function() return happiness, damage end }
local T = { issecret = function(v) return v == secret end, db = {}, NewModule = function() end, RegisterPage = function() end,
    Wrap = function(_, _, fn) return fn end, Style = {} }
function T.Num(v) return type(v) == "number" and v == v end
T.ActionBars = { bars = { pet = stub() }, db = { petHappiness = true } }
assert(loadfile("Modules/ActionBars/PetHappiness.lua"))("Tempus", T)
local AB = T.ActionBars

AB:BuildHappiness()
local badge = assert(AB.happiness, "built for a Hunter")
assert(badge.parent == AB.bars.pet, "the bar's own visibility hides it")
assert(badge.point[1] == "TOPLEFT" and badge.point[3] == "BOTTOMLEFT", "under the bar")
assert(badge.shown and badge.label == "Happy" and badge.icon.coords[1] == 0 and badge.damage == 25)

happiness = 2; AB:UpdateHappiness()
assert(badge.shown and badge.label == "Content" and math.abs(badge.icon.coords[1] - 0.1875) < 1e-9)
happiness = 1; AB:UpdateHappiness()
assert(badge.shown and badge.label == "Unhappy" and math.abs(badge.icon.coords[1] - 0.375) < 1e-9)
happiness = secret; AB:UpdateHappiness()
assert(not badge.shown, "a secret answer hides it")
happiness = 0; AB:UpdateHappiness()
assert(not badge.shown, "an answer outside 1-3 hides it")
happiness, pet = 3, false; AB:UpdateHappiness()
assert(not badge.shown, "no pet")
pet, AB.db.petHappiness = true, false; AB:UpdateHappiness()
assert(not badge.shown, "switched off")
AB.db.petHappiness = true; AB:UpdateHappiness()
assert(badge.shown)
C_PetInfo = nil; GetPetHappiness = function() return 3 end
AB:UpdateHappiness(); assert(badge.shown, "the old global API still works")

-- Other classes never get the badge.
AB.happiness, class = nil, "WARLOCK"
AB:BuildHappiness()
assert(AB.happiness == nil)
print("PASS: actionbars pet happiness")
