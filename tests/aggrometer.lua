-- Exercise the player/pet UI through its normal settings and update callbacks.
local noop = function() end
local secretPercent, secretTanking, secretStatus = {}, {}, {}
local widget = { __index = {
    SetPoint = noop, SetSize = noop, SetWidth = noop, SetHeight = noop,
    SetMinMaxValues = noop, SetStatusBarColor = noop, RegisterEvent = noop, RegisterUnitEvent = noop,
    SetText = function(self, text) self.text = text end,
    SetFormattedText = function(self, fmt, value)
        self.text = value == secretPercent and "secret percent" or fmt:format(value)
    end,
    SetAlpha = function(self, alpha) self.alpha = alpha end,
    SetAlphaFromBoolean = function(self, flag, yes, no)
        assert(flag == secretTanking and yes == 1 and no == 0)
        self.alpha = "secret boolean"
    end,
    SetValue = function(self, value) self.amount = value end,
    SetShown = function(self, shown) self.shown = shown end,
    Show = function(self) self.shown = true end,
    Hide = function(self) self.shown = false end,
    SetScript = function(self, name, fn) self[name] = fn end,
} }

local meter, events
local function newWidget() return setmetatable({}, widget) end
function CreateFrame(_, name)
    local frame = newWidget()
    if name then meter = frame else events = frame end
    return frame
end

local module, page
local function isSecret(value)
    return value == secretPercent or value == secretTanking or value == secretStatus
end
local T = {
    db = { locked = true },
    Style = { StatusBar = newWidget, Text = newWidget },
    Movers = { Register = noop, ApplyPoint = noop },
    NewModule = function(_, key, def) assert(key == "aggrometer"); module = def end,
    RegisterPage = function(_, section, def) assert(section == "class"); page = def end,
    issecret = isSecret,
    Num = function(value) return not isSecret(value) and type(value) == "number" end,
    Wrap = function(_, _, fn) return fn end,
}

local attackable, pet, dead, pvp, combat = false, true, false, false, false
local threats = { player = { false, 0, 72 }, pet = { true, 3, 100 } }
function UnitCanAttack() return attackable end
function UnitIsPlayer() return pvp end
function UnitIsDeadOrGhost() return dead end
function InCombatLockdown() return combat end
function UnitExists(unit) assert(unit == "pet"); return pet end
function UnitDetailedThreatSituation(unit, target)
    assert(target == "target")
    return unpack(threats[unit])
end

assert(loadfile("Modules/AggroMeter/AggroMeter.lua"))("Tempus", T)
assert(loadfile("Modules/AggroMeter/Pages.lua"))("Tempus", T)
T.db.aggrometer = module.defaults
page.build({ Section = noop, Check = noop, Slider = noop })
module.OnEnable()
module.OnSettings()
assert(not meter.shown)

attackable = true
events:OnEvent("PLAYER_TARGET_CHANGED")
assert(meter.shown and meter.pet.shown)
assert(meter.player.value.text == "72%" and meter.player.aggro.alpha == 0)
assert(meter.pet.value.text == "100%" and meter.pet.aggro.alpha == 1)

pet = false
events:OnEvent("UNIT_PET", "player")
assert(meter.shown and not meter.pet.shown)

threats.player = { secretTanking, secretStatus, secretPercent }
meter:OnUpdate(0.2)
assert(meter.player.amount == secretPercent and meter.player.value.text == "secret percent")
assert(meter.player.aggro.alpha == "secret boolean")

threats.player = {}
meter:OnUpdate(0.2)
assert(meter.player.amount == 0 and meter.player.value.text == "—" and meter.player.aggro.alpha == 0)

dead = true
events:OnEvent("UNIT_FLAGS", "target")
assert(not meter.shown)
dead, pvp = false, true
events:OnEvent("PLAYER_TARGET_CHANGED")
assert(not meter.shown)

attackable, T.db.locked = false, false
module.OnSettings()
assert(meter.shown and meter.pet.shown and meter.pet.aggro.alpha == 1)
combat = true
events:OnEvent("PLAYER_REGEN_DISABLED")
assert(not meter.shown)

combat, attackable, pvp, T.db.aggrometer.enabled = false, true, false, false
module.OnSettings()
assert(not meter.shown)
