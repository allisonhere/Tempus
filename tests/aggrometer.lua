-- Exercise the player/pet UI through its normal settings and update callbacks.
local noop = function() end
local secretPercent, secretTanking, secretStatus, secretComponent = {}, {}, {}, {}
local widget = { __index = {
    SetPoint = noop, SetSize = noop, SetWidth = noop, SetHeight = noop,
    SetMinMaxValues = noop, SetWordWrap = noop,
    SetStatusBarColor = function(self, ...) self.color = { ... } end,
    RegisterEvent = function(self, event) self[event] = true end,
    RegisterUnitEvent = function(self, event) self[event] = true end,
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

local module, moverPage
local pages = {}
local function isSecret(value)
    return value == secretPercent or value == secretTanking or value == secretStatus
end
local T = {
    db = { locked = true, databar = {}, unitframes = { units = { pet = {} } } },
    Style = { StatusBar = newWidget, Text = newWidget },
    Movers = { Register = function(_, _, opts) moverPage = opts.page end, ApplyPoint = noop },
    NewModule = function(_, key, def) assert(key == "aggrometer"); module = def end,
    RegisterPage = function(_, section, def)
        assert(section == "class")
        pages[def.key] = def
    end,
    issecret = isSecret,
    Num = function(value) return not isSecret(value) and type(value) == "number" end,
    Str = function(value) return not isSecret(value) and type(value) == "string" and value ~= "" end,
    Wrap = function(_, _, fn) return fn end,
}

local targetEnemy, petEnemy, pet, dead, pvp, combat, petCombat = false, false, true, false, false, false, false
local currentThreat = { player = { false, 0, 72 }, pet = { true, 3, 100 } }
local petThreat = { player = {}, pet = {} }
function UnitCanAttack(_, unit) return unit == "target" and targetEnemy or unit == "pettarget" and petEnemy end
function UnitClass() return "Warlock", "WARLOCK" end
function UnitIsPlayer(unit) return unit == "target" and pvp end
function UnitIsDeadOrGhost(unit) return unit == "target" and dead end
function InCombatLockdown() return combat end
function UnitExists(unit) assert(unit == "pet"); return pet end
function UnitAffectingCombat(unit) assert(unit == "pet"); return petCombat end
function UnitIsUnit(a, b) return a == "pettargettarget" and b == "pet" end
function UnitName(unit) return unit == "pettarget" and "Pet enemy" or "Selected enemy" end
function UnitDetailedThreatSituation(unit, target)
    assert(target == "target" or target == "pettarget")
    return unpack((target == "target" and currentThreat or petThreat)[unit])
end

Enum = { LuaCurveType = { Step = 1 } }
function CreateColor(...) return { ... } end
local curvePoints = {}
C_CurveUtil = { CreateColorCurve = function()
    return {
        SetType = function(_, kind) assert(kind == Enum.LuaCurveType.Step) end,
        AddPoint = function(_, at, color) curvePoints[at] = color end,
        EvaluateUnpacked = function(_, percent)
            assert(percent == secretPercent)
            return secretComponent, secretComponent, secretComponent
        end,
    }
end }

assert(loadfile("Modules/AggroMeter/AggroMeter.lua"))("Tempus", T)
assert(loadfile("Modules/AggroMeter/Pages.lua"))("Tempus", T)
T.db.aggrometer = module.defaults
local function checkClassPage(page, label, expected)
    assert(page.label == label)
    local settings = {}
    local function setting(_, cfg, key)
        settings[key] = cfg()
        return {}
    end
    page.build({ Section = noop, Check = setting, Slider = setting })
    for key, cfg in pairs(expected) do assert(settings[key] == cfg, key) end
end
checkClassPage(pages.hunter, "Hunter", {
    enabled = T.db.aggrometer, width = T.db.aggrometer, showAmmo = T.db.databar,
    showHappiness = T.db.unitframes.units.pet,
})
checkClassPage(pages.warlock, "Warlock", {
    enabled = T.db.aggrometer, width = T.db.aggrometer, showSoulShards = T.db.databar,
    showHealthstoneReminder = T.db.databar, healthstoneOutOfCombat = T.db.databar,
})
checkClassPage(pages.mage, "Mage", { showMageRunes = T.db.databar })
module.OnEnable()
assert(moverPage == "warlock")
module.OnSettings()
assert(not meter.shown)

assert(events.PET_ATTACK_START and events.PET_ATTACK_STOP and events.UNIT_TARGET)
targetEnemy = true
events:OnEvent("PLAYER_TARGET_CHANGED")
assert(not meter.shown)

T.db.aggrometer.enabled = true
module.OnSettings()
assert(meter.shown and meter.pet.shown and meter.title.text == "Selected enemy")
assert(meter.player.value.text == "72%" and meter.player.aggro.alpha == 0)
assert(meter.pet.value.text == "100%" and meter.pet.aggro.alpha == 1)
assert(meter.player.color[1] == curvePoints[65][1] and meter.pet.color[1] == curvePoints[90][1])
currentThreat.player[3] = 38
meter:OnUpdate(0.2)
assert(meter.player.color[1] == curvePoints[0][1])

-- The pet can pull without a selected enemy or any numeric threat yet.
targetEnemy = false
events:OnEvent("PLAYER_TARGET_CHANGED")
assert(not meter.shown)
events:OnEvent("PET_ATTACK_START")
assert(not meter.shown)
petEnemy = true
events:OnEvent("UNIT_TARGET", "pet")
assert(meter.shown and meter.title.text == "Pet enemy")
assert(meter.pet.aggro.text == "Targeted" and meter.pet.aggro.alpha == 1 and meter.pet.value.text == "—")
assert(meter.player.aggro.alpha == 0)
petThreat.pet = { false, 0 }
meter:OnUpdate(0.2)
assert(meter.pet.aggro.text == "Targeted" and meter.pet.aggro.alpha == 1)

-- Keep monitoring the pull if the player selects an enemy they have yet to hit.
targetEnemy, currentThreat.player = true, {}
events:OnEvent("PLAYER_TARGET_CHANGED")
assert(meter.title.text == "Pet enemy")

-- Preserve an engaged player target while the pet attacks.
currentThreat.player = { secretTanking, secretStatus, secretPercent }
meter:OnUpdate(0.2)
assert(meter.title.text == "Selected enemy")
assert(meter.player.amount == secretPercent and meter.player.value.text == "secret percent")
assert(meter.player.aggro.alpha == "secret boolean" and meter.player.color[1] == secretComponent)

targetEnemy, petCombat = false, true
events:OnEvent("PET_ATTACK_STOP")
assert(meter.shown)
petCombat = false
events:OnEvent("UNIT_FLAGS", "pet")
assert(not meter.shown)

-- Clear the pet attack latch on dismissal, and retain the player-only meter.
events:OnEvent("PET_ATTACK_START")
assert(meter.shown)
targetEnemy, pet = true, false
events:OnEvent("UNIT_PET", "player")
assert(meter.shown and not meter.pet.shown)
currentThreat.player = {}
meter:OnUpdate(0.2)
assert(meter.player.amount == 0 and meter.player.value.text == "—" and meter.player.aggro.alpha == 0)

dead = true
events:OnEvent("UNIT_FLAGS", "target")
assert(not meter.shown)
dead, pvp = false, true
events:OnEvent("PLAYER_TARGET_CHANGED")
assert(not meter.shown)

targetEnemy, T.db.locked = false, false
module.OnSettings()
assert(meter.shown and meter.pet.shown and meter.pet.aggro.alpha == 1)
combat = true
events:OnEvent("PLAYER_REGEN_DISABLED")
assert(not meter.shown)

combat, targetEnemy, pvp, T.db.aggrometer.enabled = false, true, false, false
module.OnSettings()
assert(not meter.shown)
