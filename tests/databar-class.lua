-- Exercise the class readouts through the Info Bar's real layout and event handlers.
local noop = function() end
local widget = { __index = {
    SetAttribute = noop, HookScript = noop, SetPoint = noop, ClearAllPoints = noop, SetSize = noop, SetWidth = noop,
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

local class, ammoTexture, ammoCount, combat, healthstoneKnown = "WARLOCK", 132382, 350, false, false
local carried = { [6265] = 12, [17031] = 1, [17032] = 7 }
function UnitClass() return "Player class", class end
function GetTime() return 0 end
function GetMoney() return 0 end
function InCombatLockdown() return combat end
function GetInventoryItemTexture(unit, slot)
    assert(unit == "player" and slot == 0)
    return ammoTexture
end
function GetInventoryItemCount(unit, slot)
    assert(unit == "player" and slot == 0)
    return ammoCount
end
C_Item = { GetItemCount = function(id, includeBank)
    assert(not includeBank)
    return carried[id] or 0
end }
C_SpellBook = { IsSpellKnown = function(id) return id == 11730 and healthstoneKnown end }

local module
local T = {
    RunOOC = function(_, fn) fn() end, accentHex = "ffffff",
    issecret = function() return false end,
    Num = function(value) return type(value) == "number" end,
    NewModule = function(_, key, def) assert(key == "databar"); module = def end,
    Style = { Tex = newWidget, Text = newWidget, Backdrop = noop, ApplyFont = noop },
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
assert(bar.events.registered.BAG_UPDATE_DELAYED and not bar.healthstoneReminder.shown)

carried[6265] = 0
bar.events:OnEvent("BAG_UPDATE_DELAYED")
assert(bar.slots[9].text.value == "Shards |cffffffff0|r")

healthstoneKnown = true
bar.events:OnEvent("SPELLS_CHANGED")
assert(bar.healthstoneReminder.shown)
carried[19013] = 1
bar.events:OnEvent("BAG_UPDATE_DELAYED")
assert(not bar.healthstoneReminder.shown)
carried[19013], combat = nil, true
bar.events:OnEvent("PLAYER_REGEN_DISABLED")
assert(not bar.healthstoneReminder.shown)

cfg.showSoulShards, cfg.healthstoneOutOfCombat = false, false
module.OnSettings()
assert(bar.healthstoneReminder.shown and bar.events.registered.BAG_UPDATE_DELAYED)
assert(not bar.slots[9].shown)
cfg.showHealthstoneReminder = false
module.OnSettings()
assert(not bar.healthstoneReminder.shown and not bar.events.registered.BAG_UPDATE_DELAYED)

class, cfg.count = "HUNTER", 4
module.OnSettings()
assert(bar.slots[4].def == bar.texts.zone)
assert(bar.slots[5].shown and bar.slots[5].text.value == "Ammo |cffffffff350|r")
assert(bar.events.registered.UNIT_INVENTORY_CHANGED)
ammoCount = 189
bar.events:OnEvent("UNIT_INVENTORY_CHANGED")
assert(bar.slots[5].text.value == "Ammo |cffffbf62189|r")
ammoCount = 1
bar.events:OnEvent("UNIT_INVENTORY_CHANGED")
assert(bar.slots[5].text.value == "Ammo |cffffbf621|r")
ammoTexture = nil
bar.events:OnEvent("PLAYER_EQUIPMENT_CHANGED")
assert(bar.slots[5].text.value == "Ammo |cffffbf620|r")

cfg.slots[4] = "ammo"
module.OnSettings()
assert(not bar.slots[5].shown and bar.slots[4].def == bar.texts.ammo)
cfg.slots[4] = "zone"
class = "MAGE"
module.OnSettings()
assert(bar.slots[5].text.value == "Runes |cffffbf621|r / |cffffffff7|r")
carried[17032] = 0
bar.events:OnEvent("BAG_UPDATE_DELAYED")
assert(bar.slots[5].text.value == "Runes |cffffbf621|r / |cffffbf620|r")
cfg.showMageRunes = false
module.OnSettings()
assert(not bar.slots[5].shown)

class = "WARRIOR"
module.OnSettings()
assert(not bar.slots[5].shown and not bar.healthstoneReminder.shown)

for _, s in ipairs(bar.supplies) do
    class = s[1]:upper()
    module.OnSettings()
    assert(not bar.slots[5].shown and cfg[s.key] == 0)
    for _, item in ipairs(s[2]) do
        local id, name, label = unpack(item)
        cfg[s.key], cfg[s.threshold], carried[id] = id, 4, 4
        module.OnSettings()
        local slot = bar.slots[5]
        assert(slot.shown and slot.text.value == label .. " |cffffffff4|r")
        assert(bar.events.registered.BAG_UPDATE_DELAYED)
        carried[id] = 0
        bar.events:OnEvent("BAG_UPDATE_DELAYED")
        assert(slot.text.value == label .. " |cffffbf620|r")
        local title
        slot.def.tooltip({ AddLine = function(_, text) title = title or text end, AddDoubleLine = noop })
        assert(title == name)
    end
    cfg[s.key] = 0
    module.OnSettings()
    assert(not bar.slots[5].shown)
end
