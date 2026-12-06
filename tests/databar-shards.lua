-- Exercise the appended counter through the Info Bar's real layout and event handlers.
local noop = function() end
local widget = { __index = {
    SetPoint = noop, ClearAllPoints = noop, SetSize = noop, SetWidth = noop,
    SetWordWrap = noop, SetAllPoints = noop, RegisterForClicks = noop, SetFrameStrata = noop,
    SetShown = function(self, shown) self.shown = shown end,
    Show = function(self) self.shown = true end,
    Hide = function(self) self.shown = false end,
    SetText = function(self, text) self.value = text end,
    SetScript = function(self, handler, callback) self[handler] = callback end,
    UnregisterAllEvents = function(self) self.registered = {} end,
    RegisterEvent = function(self, event) self.registered[event] = true end,
} }
local function newWidget() return setmetatable({}, widget) end
widget.__index.CreateFontString = newWidget
CreateFrame = newWidget

local class, carried, reads = "WARLOCK", 12, 0
function UnitClass() return "Player class", class end
function GetTime() return 0 end
function GetMoney() return 0 end
C_Item = { GetItemCount = function(id, includeBank)
    assert(id == 6265 and not includeBank)
    reads = reads + 1
    return carried
end }

local module
local T = {
    accentHex = "ffffff",
    Num = function(value) return type(value) == "number" end,
    NewModule = function(_, key, def) assert(key == "databar"); module = def end,
    Style = { Tex = newWidget, Backdrop = noop, ApplyFont = noop },
    Movers = { ApplyPoint = noop, Register = noop },
    Wrap = function(_, _, handler) return handler end,
}
assert(loadfile("Modules/Minimap/DataBar.lua"))("Tempus", T)
local bar = T.DataBar
local cfg = module.defaults
T.db = { databar = cfg }
-- Fill all eight positions without any other bag-driven readout masking event registration.
cfg.slots = { "time", "zone", "time", "zone", "time", "zone", "time", "zone" }
cfg.count = 8
module.OnEnable()
assert(bar.slots[8].def == bar.texts.zone and cfg.slots[9] == nil)
assert(bar.slots[9].shown and bar.slots[9].text.value == "Shards |cffffffff12|r")
assert(bar.events.registered.BAG_UPDATE_DELAYED and reads == 1)

carried = 0
bar.events:OnEvent("BAG_UPDATE_DELAYED")
assert(bar.slots[9].text.value == "Shards |cffffffff0|r" and reads == 2)

cfg.count = 4
module.OnSettings()
assert(not bar.slots[9].shown and bar.slots[5].text.value == "Shards |cffffffff0|r")

cfg.showSoulShards = false
module.OnSettings()
assert(not bar.slots[5].shown and not bar.events.registered.BAG_UPDATE_DELAYED)

cfg.showSoulShards, class = true, "HUNTER"
module.OnSettings()
assert(not bar.slots[5].shown and reads == 3)
