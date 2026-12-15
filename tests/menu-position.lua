-- The micro menu and bag bar go back to their Tempus spot after Edit Mode moves them, even
-- when that happens in combat, where the correction has to wait for the fight to end.
local inCombat = false
function GetAddOnMetadata() return "2.25.0" end
function GetTime() return 100 end
function UnitName() return "Tester" end
function GetRealmName() return "Realm" end
function InCombatLockdown() return inCombat end
function date() return "12:00:00" end
SlashCmdList = {}
TempusDB = { debug = {} }

local function noop() end
local frames, timers = {}, {}
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
local function RunTimers()
    local due = timers
    timers = {}
    for _, fn in ipairs(due) do fn() end
end
function hooksecurefunc(object, method, hook)
    local original = object[method]
    object[method] = function(...) original(...); hook(...) end
end

-- Any widget method a test does not care about does nothing.
local function Frame()
    local frame = setmetatable({ RegisterEvent = noop }, { __index = function(_, key)
        if type(key) == "string" and key:match("^[A-Z]") then return noop end
    end })
    function frame:SetScript(event, callback) self[event] = callback end
    function frame:ClearAllPoints() self.point = nil end
    function frame:SetPoint(...) self.point = { ... } end
    function frame:SetScale(scale) self.scale = scale end
    frames[#frames + 1] = frame
    return frame
end
CreateFrame = Frame
UIParent = Frame()
MicroMenuContainer, BagsBar = Frame(), Frame()

local T = {}
assert(loadfile("Core/Core.lua"))("Tempus", T)
local loader
for _, frame in ipairs(frames) do if frame.OnEvent then loader = frame end end
assert(loader, "core event frame")
T.Style = setmetatable({ C = {} }, { __index = function() return noop end })
T.Movers = { Register = noop, ApplyPoint = noop, Refresh = noop }
assert(loadfile("Modules/ActionBars/ActionBars.lua"))("Tempus", T)

T.db = { actionbars = T.ActionBars.defaults }
T.modules.actionbars.OnEnable()
RunTimers()

local db = T.db.actionbars
local function Placed(frame, key)
    local p, want = frame.point, db[key].point
    return p and p[1] == want[1] and p[2] == UIParent and p[4] == want[4] and p[5] == want[5]
        and frame.scale == db[key].scale
end
local function BothPlaced() return Placed(MicroMenuContainer, "micro") and Placed(BagsBar, "bags") end
-- What Edit Mode does on Forever: the menu at the bottom centre with the bags attached to it.
local function EditModeReset()
    MicroMenuContainer:ClearAllPoints()
    MicroMenuContainer:SetPoint("BOTTOM", UIParent, "BOTTOM", 116.5, 6)
    BagsBar:ClearAllPoints()
    BagsBar:SetPoint("BOTTOMLEFT", MicroMenuContainer, "BOTTOMRIGHT", 7, -4)
end
assert(BothPlaced(), "placed on load")

EditModeReset()
assert(not BothPlaced())
RunTimers()
assert(BothPlaced(), "put back on the next frame out of combat")
assert(#timers == 0, "putting a frame back does not trigger itself")

inCombat = true
EditModeReset()
RunTimers()
assert(MicroMenuContainer.point[1] == "BOTTOM", "protected frames are left alone in combat")
inCombat = false
loader.OnEvent(loader, "PLAYER_REGEN_ENABLED")
assert(BothPlaced(), "put back when combat ends")

-- Moved out of combat, but the fight starts before the next frame.
EditModeReset()
inCombat = true
RunTimers()
inCombat = false
loader.OnEvent(loader, "PLAYER_REGEN_ENABLED")
assert(BothPlaced(), "a correction caught by the start of combat is not lost")

db.micro.enabled = false
EditModeReset()
RunTimers()
assert(MicroMenuContainer.point[1] == "BOTTOM", "a menu Tempus does not manage stays where the game puts it")
assert(not TempusDB.debug.lastError, "no errors")
print("PASS: micro menu and bags return to their place after Edit Mode moves them")
