-- API dump: names only, sorted, C_ namespaces and Enums split out. Run: lua5.1 tests/probe.lua
date = os.date
CreateFrame = function() return { RegisterEvent = function() end, SetScript = function() end } end
local T = {}
assert(loadfile("Core/Probe.lua"))("Tempus", T)

local env = {
    UnitHealth = function() end, AbbreviateNumbers = function() end, SomeFrame = {}, count = 3,
    C_Spell = { GetSpellInfo = function() end, Data = {}, IsSpellInRange = function() end },
    C_Locked = setmetatable({}, { __index = function() error("locked") end }),
    NotC = { Fn = function() end },
    Enum = { PowerType = { Mana = 0, Rage = 1 }, Bad = 5 },
}
local api = T.CollectAPI(env)
assert(table.concat(api.globals, ",") == "AbbreviateNumbers,UnitHealth", table.concat(api.globals, ","))
assert(table.concat(api.namespaces.C_Spell, ",") == "GetSpellInfo,IsSpellInRange")
assert(api.namespaces.C_Locked and #api.namespaces.C_Locked == 0)
assert(api.namespaces.NotC == nil and api.namespaces.Enum == nil)
assert(table.concat(api.enums.PowerType, ",") == "Mana,Rage")
assert(api.enums.Bad == nil)

TempusDB = {}
UnitAffectingCombat = function() return true end
T.DPSTrack = { Source = {
    Available = function() return false end,
    Read = function() return nil end,
} }
local dps = T:RunDPSProbe()
assert(not dps.available and dps.live == "nil" and dps.meterAvailable == "missing",
    "DPS probe identifies missing meter API")
T.DPSTrack.Source.Available = function() return true end
T.DPSTrack.Source.Read = function() return 400, 800, false end
dps = T:RunDPSProbe()
assert(dps.available and dps.live == 400 and dps.top == 800 and dps.combat == "true",
    "DPS probe records actual meter readings")
T.DPSTrack.Source.Read = function() error("meter refused") end
dps = T:RunDPSProbe()
assert(dps.live:find("meter refused", 1, true), "DPS probe preserves failed read reason")
assert(TempusDB.probe.dps == dps, "DPS probe is saved for inspection after reload")
local meterEnums = { DamageMeterSessionType = { Current = 1, Overall = 0 },
    DamageMeterType = { Dps = 1, DamageDone = 0 } }
local census = T.CollectDPSMeter({ GetCombatSessionFromType = function(sessionType, meterType)
    if sessionType == 1 and meterType == 1 then return { combatSources = {}, maxAmount = 0 } end
    return { combatSources = { { amountPerSecond = 400, isLocalPlayer = true } }, maxAmount = 90000 }
end }, meterEnums)
assert(#census.sessions["Current.Dps"].combatSources == 0,
    "census preserves empty DPS session")
assert(census.sessions["Current.DamageDone"].combatSources[1].amountPerSecond == 400,
    "census captures source fields from damage session")
assert(census.enums.DamageMeterSessionType.Current == 1, "census captures actual enum values")

-- Network probe: one ping per chat type, two test channels (only the one joined by key press works here),
-- its own pings heard back, and the channels left again.
do
    local timers, printed, frame = {}, {}, { events = {} }
    C_Timer = { After = function(delay, fn) timers[#timers + 1] = { delay = delay, fn = fn } end }
    local function Run(upTo)
        table.sort(timers, function(a, b) return a.delay < b.delay end)
        while timers[1] and timers[1].delay <= upTo do table.remove(timers, 1).fn() end
    end
    CreateFrame = function()
        frame.RegisterEvent = function(_, e) frame.events[e] = true end
        frame.UnregisterAllEvents = function() frame.events = {} end
        frame.SetScript = function(_, _, fn) frame.handler = fn end
        return frame
    end
    T.Print = function(_, fmt, ...) printed[#printed + 1] = fmt:format(...) end
    UnitName = function() return "Daily Reporter" end
    local sent, joined, left, typed = {}, {}, {}, true
    C_ChatInfo = {
        RegisterAddonMessagePrefix = function() return 0 end,
        SendAddonMessage = function(prefix, text, kind, target)
            sent[#sent + 1] = { prefix = prefix, text = text, kind = kind, target = target }
            if kind == "GUILD" then return 10 elseif kind == "PARTY" or kind == "RAID" then return 5 elseif kind == "YELL" then error("bad chat type") end
            return 0
        end,
    }
    JoinTemporaryChannel = function(name) if typed then joined[name] = 4 end end     -- a timer's join is ignored
    JoinChannelByName = nil
    GetChannelName = function(name) return joined[name] or 0 end
    LeaveChannelByName = function(name) left[#left + 1] = name; joined[name] = nil end

    local net = T:RunNetProbe()
    typed = false
    assert(TempusDB.probe.net == net and net.apis["C_ChatInfo.SendAddonMessage"] == "function" and net.apis.JoinChannelByName == "nil")
    assert(net.prefix == "0" and net.sent.GUILD == "10" and net.sent.PARTY == "5" and net.sent.SAY == "0" and net.sent.YELL:find("error: ", 1, true))
    assert(net.sent.WHISPER == "0" and sent[#sent].target == "Daily Reporter" and sent[1].prefix == "TempusNet", "the whisper ping goes to yourself")
    assert(frame.events.CHAT_MSG_ADDON and frame.events.CHAT_MSG_CHANNEL_NOTICE)
    Run(1)
    frame.handler(frame, "CHAT_MSG_ADDON", "TempusNet", "WHISPER", "WHISPER", "Daily Reporter")
    frame.handler(frame, "CHAT_MSG_ADDON", "SGJ", "GUILD", "GUILD", "Someone")
    frame.handler(frame, "CHAT_MSG_CHANNEL_NOTICE", "YOU_CHANGED", "", "", "4. TempusProbeA", "", 0, 0, 4, "TempusProbeA")
    frame.handler(frame, "CHAT_MSG_CHANNEL_NOTICE", "YOU_CHANGED", "", "", "1. General", "", 0, 1, 1, "General")
    Run(3)
    assert(net.joined.key.id == 4 and net.joined.timer.id == 0, "joined by key press, not from a timer")
    assert(net.sent["CHANNEL:key"] == "0" and net.sent["CHANNEL:timer"] == nil and sent[#sent].kind == "CHANNEL" and sent[#sent].target == 4)
    frame.handler(frame, "CHAT_MSG_ADDON", "TempusNet", "CHANNEL:key", "CHANNEL", "Daily Reporter")
    assert(#printed == 0 and not net.done)
    Run(7)
    assert(net.done and #left == 1 and left[1] == "TempusProbeA" and next(frame.events) == nil, "the test channel is left and listening stops")
    assert(net.heard.WHISPER == "WHISPER" and net.heard["CHANNEL:key"] == "CHANNEL" and net.heard.GUILD == nil, "only its own pings count")
    assert(#net.notices == 1 and net.notices[1] == "key YOU_CHANGED")
    assert(printed[1] == "net probe: sent CHANNEL:key=0 GUILD=10 INSTANCE_CHAT=0 PARTY=5 RAID=5 SAY=0 WHISPER=0 YELL=error: " .. net.sent.YELL:sub(8)
        .. " | heard back CHANNEL:key WHISPER | channels key:joined timer:no", printed[1])

    -- A client without addon messages says so at once and schedules nothing.
    C_ChatInfo = {}
    timers = {}
    local none = T:RunNetProbe()
    assert(none.verdict and #timers == 0 and T.NetProbeSummary(none) == "net probe: this client has no addon messages")
end
print("probe ok")
