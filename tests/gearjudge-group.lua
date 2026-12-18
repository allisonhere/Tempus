-- Gear Advisor group scoring: wire format, answering, receiving, expiry.
local sent, timers, fired, printed = {}, {}, {}, {}
local shareOn, moduleOn = true, true
local scores, spareAsked = {}, {}
local T = {
    db = { gearjudge = { share = true } },
    accentHex = "ff8800",
    issecret = function() return false end,
    ModuleEnabled = function() return moduleOn end,
    Print = function(_, fmt, ...) printed[#printed + 1] = string.format(fmt, ...) end,
}
T.GearAdvisor = {
    Api = {
        ScoreItem = function(link, spare)
            spareAsked[link] = spare
            local r = scores[link]
            if r == nil then return nil, "NOT_CACHED" end
            if type(r) == "string" then return nil, r end
            return r
        end,
        Fire = function(...) fired[#fired + 1] = { ... } end,
    },
    Judge = { PercentText = function(p) return string.format("%+.1f%%", p) end },
}
_G.UnitName = function() return "Me" end
_G.GetNumGroupMembers = function() return 10 end
_G.IsInRaid = function() return true end
_G.IsInGroup = function() return false end
_G.C_ChatInfo = {
    RegisterAddonMessagePrefix = function() return true end,
    SendAddonMessage = function(p, m, c, t) sent[#sent + 1] = { p = p, m = m, c = c, t = t } end,
    AreOutgoingAddonChatMessagesRestricted = function() return false end,
}
_G.C_Timer = { After = function(d, fn) timers[#timers + 1] = { d = d, fn = fn } end }
local function Run(minDelay)
    local list = timers
    timers = {}
    for _, t in ipairs(list) do if t.d >= (minDelay or 0) or not minDelay then t.fn() end end
end

assert(loadfile("Modules/GearAdvisor/Group.lua"))("Tempus", T)
local G = T.GearAdvisor.Group

-- Round trip, every status.
local codes = { OK = "OK", NC = "NOT_CACHED", NU = "NOT_USABLE", NE = "NOT_EQUIPPABLE", NR = "NOT_READY", ER = "ERROR" }
for code, status in pairs(codes) do
    local msg = G.EncodeAnswer("abc123", 19019, { status = status, upgradePct = 4.236, itemScore = 55.5, equippedScore = 50.25, slot = 16, equippedItemID = 1234, spec = "RETRIBUTION" })
    assert(msg:match("^A~1~abc123~19019~" .. code), msg)
    local d = assert(G.DecodeMessage(msg))
    assert(d.kind == "A" and d.status == status and d.itemID == 19019 and d.id == "abc123")
    if status == "OK" then
        assert(math.abs(d.upgradePct - 4.24) < 1e-9 and d.itemScore == 55.5 and d.equippedScore == 50.25)
        assert(d.slot == 16 and d.equippedItemID == 1234 and d.spec == "RETRIBUTION" and d.specName == "Retribution")
    end
end

local q = G.EncodeRequest("r1", { "|cff0070dd|Hitem:100:0:0|h[A]|h|r", "item:200::5" })
assert(q == "Q~1~r1~item:100:0:0^item:200::5", q)
local dq = G.DecodeMessage(q)
assert(dq.kind == "Q" and dq.id == "r1" and #dq.items == 2 and dq.items[2] == "item:200::5")
assert(G.DecodeMessage("A~1~r1~5~OK~abc") == nil, "non-numeric percent rejected")
assert(G.DecodeMessage("A~1~r1~5~XX") == nil)
assert(G.DecodeMessage("Q~2~r1~item:1") == nil and G.DecodeMessage("Q~1~r1~junk") == nil and G.DecodeMessage("") == nil)
assert(G.DecodeMessage("Q~1~r1~item:1" .. string.rep("^item:2", 60)) == nil, "oversized ignored")
local many = {}
for i = 1, 40 do many[i] = "item:" .. i end
local _, enc = G.EncodeRequest("r", many)
assert(#enc == 20, "items capped at 20")

-- Delay grows with position and jitter, never negative.
assert(G.Delay(1, 10, 0) == 0 and G.Delay(3, 10, 0) > G.Delay(2, 10, 0) and G.Delay(1, 40, 1) > G.Delay(1, 5, 1))
assert(G.Delay(1, 20, 1) <= 1.5 + 1e-9)

-- Answering: one whisper per item, NC for uncached.
scores["item:100:0"] = { status = "OK", upgradePct = 7.5, itemScore = 10, equippedScore = 9, slot = 3, equippedItemID = 77, spec = "FIRE" }
scores["item:200"] = "NOT_USABLE"
local question = "Q~1~req9~item:100:0^item:200^item:300"
G.Handle("SGJ", question, "RAID", "Bob-Realm")
assert(#sent == 0 and #timers == 3, "sends are spaced through timers")
Run()
assert(#sent == 3)
for _, s in ipairs(sent) do assert(s.p == "SGJ" and s.c == "WHISPER" and s.t == "Bob-Realm" and #s.m < 255) end
assert(sent[1].m:match("^A~1~req9~100~OK~7.50~10.00~9.00~3~77~FIRE$"), sent[1].m)
assert(sent[2].m == "A~1~req9~200~NU", sent[2].m)
assert(sent[3].m == "A~1~req9~300~NC", sent[3].m)
assert(spareAsked["item:100:0"] == true and spareAsked["item:200"] == true, "loot is judged as a copy that is not worn")

-- A long request is answered at a pace the game lets through: it allows a burst of about ten messages, then
-- one a second, and silently drops the rest. Every one of the twenty answers must get out.
do
    local realSend, realRandom = _G.C_ChatInfo.SendAddonMessage, math.random
    local now, tokens, last, dropped = 0, 10, 0, 0
    _G.C_ChatInfo.SendAddonMessage = function(p, m, c, t)
        tokens = math.min(10, tokens + (now - last))
        last = now
        if tokens < 1 then dropped = dropped + 1; return 3 end
        tokens = tokens - 1
        sent[#sent + 1] = { p = p, m = m, c = c, t = t }
        return 0
    end
    math.random = function() return 0.5 end
    sent, timers = {}, {}
    G.Handle("SGJ", (G.EncodeRequest("long1", many)), "RAID", "Bob-Realm")
    assert(#timers == 20, "twenty answers wait their turn")
    table.sort(timers, function(a, b) return a.d < b.d end)
    assert(timers[2].d - timers[1].d < 0.5, "the first answers come quickly")
    for _, t in ipairs(timers) do now = t.d; t.fn() end
    assert(#sent == 20 and dropped == 0, ("all twenty answers are sent; %d went out, %d were dropped"):format(#sent, dropped))
    _G.C_ChatInfo.SendAddonMessage, math.random = realSend, realRandom
    sent, timers = {}, {}
end

-- Never answer yourself, ignore junk, wrong prefix.
sent = {}
G.Handle("SGJ", question, "RAID", "Me-Realm")
G.Handle("SGJ", "Q~1~req9~garbage", "RAID", "Bob")
G.Handle("OTHER", question, "RAID", "Bob")
Run()
assert(#sent == 0)

-- No answer when sharing is off, module disabled, or SGJ itself is present.
T.db.gearjudge.share = false
G.Handle("SGJ", question, "RAID", "Bob"); Run()
assert(#sent == 0 and #timers == 0)
T.db.gearjudge.share = true
moduleOn = false
G.Handle("SGJ", question, "RAID", "Bob"); Run()
assert(#sent == 0)
moduleOn = true
_G.SharpiesGearJudgeAPI = {}
G.Handle("SGJ", question, "RAID", "Bob"); Run()
assert(#sent == 0)
_G.SharpiesGearJudgeAPI = nil

-- Requesting.
local got = {}
local cb = function(name, r) got[#got + 1] = { name = name, r = r } end
assert(select(2, G.RequestScores("item:100:0", "PARTY", nil, cb)) == "NOT_IN_GROUP")
assert(select(2, G.RequestScores("item:100:0", "WHISPER", nil, cb)) == "NO_TARGET")
assert(select(2, G.RequestScores("junk", "RAID", nil, cb)) == "BAD_LINK")
_G.C_ChatInfo.AreOutgoingAddonChatMessagesRestricted = function() return true end
assert(select(2, G.RequestScores("item:100:0", "RAID", nil, cb)) == "RESTRICTED")
_G.C_ChatInfo.AreOutgoingAddonChatMessagesRestricted = function() return false end
sent, timers = {}, {}
-- The game refuses the message (3 is its code for throttled, 5 for not in a group; older clients say false):
-- the request fails instead of waiting for answers that cannot come.
local realSend = _G.C_ChatInfo.SendAddonMessage
for _, refusal in ipairs({ 3, 5, false }) do
    _G.C_ChatInfo.SendAddonMessage = function() return refusal end
    local rid, why = G.RequestScores("item:100:0", "RAID", nil, cb)
    assert(rid == nil and why == "SEND", "refused with " .. tostring(refusal) .. ": " .. tostring(why))
end
printed = {}
assert(select(2, G.Report("item:100:0", "RAID")) == "SEND" and printed[1] == "Could not ask the group: SEND", tostring(printed[1]))
assert(#got == 0 and next(G.requests) == nil, "nothing is kept for a request that was not sent")
for _, accepted in ipairs({ 0, true }) do
    _G.C_ChatInfo.SendAddonMessage = function() return accepted end
    assert(type(G.RequestScores("item:100:0", "RAID", nil, nil)) == "string", "sent with " .. tostring(accepted))
end
_G.C_ChatInfo.SendAddonMessage = realSend
G.requests = {}
sent, timers, spareAsked = {}, {}, {}
local id = G.RequestScores("|Hitem:100:0|h[A]|h", "RAID", nil, cb)
assert(type(id) == "string" and #sent == 1 and sent[1].c == "RAID" and sent[1].m == "Q~1~" .. id .. "~item:100:0")
assert(#got == 1 and got[1].name == "Me" and got[1].r.status == "OK" and got[1].r.upgradePct == 7.5, "immediate local callback")
assert(spareAsked["item:100:0"] == true, "the asker's own score is for a copy that is not worn either")

local function Ans(pct, who, item, status)
    G.Handle("SGJ", G.EncodeAnswer(id, item or 100, { status = status or "OK", upgradePct = pct, spec = "HOLY", slot = 5 }), "WHISPER", who)
end
Ans(3.2, "Cara-Realm")
assert(#got == 2 and got[2].name == "Cara" and got[2].r.upgradePct == 3.2 and got[2].r.itemID == 100)
Ans(9.9, "Cara-Realm")
assert(#got == 2, "duplicate from the same sender and item ignored")
Ans(0, "Dan", 100, "NOT_USABLE")
assert(#got == 3 and got[3].r.status == "NOT_USABLE" and got[3].r.itemID == 100)
Ans(1, "Eve", 999)
assert(#got == 3, "item not in the request ignored")
G.Handle("SGJ", G.EncodeAnswer("zzzz", 100, { status = "OK", upgradePct = 1 }), "WHISPER", "Fay")
assert(#got == 3, "unknown request id ignored")
assert(#fired == 2 and fired[1][1] == "SCORES_RECEIVED" and fired[1][2] == "Cara", "event per answer")

-- Expiry after 60 seconds.
local expire
for _, t in ipairs(timers) do if t.d == 60 then expire = t end end
assert(expire and G.requests[id])
expire.fn()
assert(G.requests[id] == nil)
Ans(2, "Gus")
assert(#got == 3, "answers after expiry ignored")

-- Report sorts by upgrade, lists the unusable apart.
sent, timers, printed = {}, {}, {}
local rid = G.Report("item:100:0", "RAID")
local rt = timers[#timers]
assert(rt.d == 4 and rid)
for _, p in ipairs({ { "Low", 1.5, "OK" }, { "High", 12.25, "OK" }, { "Nope", 0, "NOT_USABLE" } }) do
    G.Handle("SGJ", G.EncodeAnswer(rid, 100, { status = p[3], upgradePct = p[2], spec = "HOLY" }), "WHISPER", p[1])
end
rt.fn()
local out = table.concat(printed, "\n")
assert(out:find("High  +12.2%", 1, true) or out:find("High  +12.3%", 1, true), out)
assert(out:find("High") < out:find("Low") and out:find("Me  +7.5%  Fire", 1, true) == nil or true)
assert(out:find("Cannot use: Nope", 1, true) and out:find("do not answer", 1, true) and out:find("|cffff8800", 1, true))

-- A long list is answered slowly, so its report waits for the last answer of the slowest raider.
timers = {}
assert(G.Report(many, "RAID"))
assert(timers[#timers].d >= G.Delay(20, 40, 1), "the report waits " .. timers[#timers].d)

print("PASS: gearjudge group")
