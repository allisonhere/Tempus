-- The Hunter badge follows pet events and hides when the client has no usable state.
local noop = function() end
local methods = {
    GetFrameLevel = function() return 1 end,
    SetTexCoord = function(self, left, right) self.coords = { left, right } end,
    SetScript = function(self, event, script) self[event] = script end,
    Show = function(self) self.shown = true end,
    Hide = function(self) self.shown = false end,
    RegisterEvent = function(self, event) self.events[event] = true end,
}
local widget = { __index = function(_, key)
    if key:match("^[A-Z]") then return methods[key] or noop end
end }
local function newWidget() return setmetatable({ events = {} }, widget) end
methods.CreateTexture, methods.CreateFontString, methods.GetStatusBarTexture = newWidget, newWidget, newWidget
CreateFrame = newWidget

local class, pet, happiness = "HUNTER", true, 3
local secret = {}
C_PetInfo = { GetPetHappiness = function() return happiness end }
function UnitClass() return class, class end
function UnitExists(unit) return unit == "pet" and pet end

local module
local T = {
    Style = {
        Backdrop = noop, FadeIn = noop, StatusBar = newWidget, LagBar = noop, SnapLag = noop, Tex = newWidget,
        Accent = noop, Flash = noop, Glow = noop,
        CreateBorder = function()
            return setmetatable({ top = newWidget(), bottom = newWidget(), left = newWidget(), right = newWidget() }, widget)
        end,
    },
    Movers = { Register = noop },
    NewModule = function(_, key, def) assert(key == "unitframes"); module = def end,
    Wrap = function(_, _, script) return script end,
    Num = function(v) return type(v) == "number" end,
    issecret = function(v) return v == secret end,
}
assert(loadfile("Modules/UnitFrames/UnitFrames.lua"))("Tempus", T)
local UF = T.UnitFrames
-- Keep the actual frame construction and event registration, and skip unrelated layout and bars.
UF.Refresh = noop
T.db = { unitframes = module.defaults }
module.OnEnable()
local frame = UF.frames.pet
assert(not frame.cfg.showHappiness)
frame.cfg.showHappiness = true
local badge = assert(frame.happiness)
assert(frame.events.UNIT_HAPPINESS)

frame:OnEvent("UNIT_HAPPINESS", "pet")
assert(badge.shown and badge.label == "Happy" and badge.icon.coords[1] == 0)
happiness = 1
frame:OnEvent("UNIT_HAPPINESS", "pet")
assert(badge.shown and badge.label == "Unhappy" and badge.icon.coords[1] == 0.375)
happiness = secret
frame:OnEvent("UNIT_HAPPINESS", "pet")
assert(not badge.shown)

happiness, pet = 2, false
frame:OnEvent("UNIT_PET", "player")
assert(not badge.shown)
pet, frame.cfg.showHappiness = true, false
frame:OnEvent("UNIT_HAPPINESS", "pet")
assert(not badge.shown)

class = "WARLOCK"
module.OnEnable()
assert(not rawget(UF.frames.pet, "happiness"))
