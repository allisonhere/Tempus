-- Action bars: a Hunter's pet happiness icon is its own movable frame and follows the pet.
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
UIParent = stub()
local registered, applied = nil, nil
local secret = {}
local pet, happiness, damage, class = true, 3, 25, "HUNTER"
function UnitExists() return pet end
function UnitClass() return class, class end
C_PetInfo = { GetPetHappiness = function() return happiness, damage end }
local T = { issecret = function(v) return v == secret end, db = {}, NewModule = function() end, RegisterPage = function() end,
    Wrap = function(_, _, fn) return fn end, Style = {},
    Movers = { Register = function(_, frame, opts) registered = { frame = frame, opts = opts } end,
        ApplyPoint = function(frame, cfg) applied = { frame = frame, cfg = cfg } end } }
function T.Num(v) return type(v) == "number" and v == v end
local place = { point = { "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -380, 146 } }
T.ActionBars = { bars = { pet = stub() }, db = { petHappiness = true, happiness = place } }
assert(loadfile("Modules/ActionBars/PetHappiness.lua"))("Tempus", T)
local AB = T.ActionBars

AB:BuildHappiness()
local badge = assert(AB.happiness, "built for a Hunter")
assert(badge.parent == UIParent, "its own frame, not stuck to the pet bar")
assert(registered and registered.frame == badge and registered.opts.cfg() == place, "it can be moved")
assert(registered.opts.enabled() == true and applied.frame == badge and applied.cfg == place, "placed from its saved point")
AB.db.petHappiness = false
assert(registered.opts.enabled() == false, "no mover when switched off")
AB.db.petHappiness = true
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
AB.happiness, class, registered = nil, "WARLOCK", nil
AB:BuildHappiness()
assert(AB.happiness == nil and registered == nil)
print("PASS: actionbars pet happiness")
