-- Gear Advisor group scoring: ask the party or raid how much an item upgrades each member. Speaks the addon
-- message protocol of Sharpie's Gear Judge (prefix "SGJ", fields joined by "~"), so users of either addon answer
-- each other:
--   Request:  Q~1~<requestId>~<itemString>^<itemString>...
--   Answer:   A~1~<requestId>~<itemID>~<status>~<upgradePct>~<itemScore>~<equippedScore>~<slot>~<equippedItemID>~<specKey>
-- Answers are whispered back to the requester, one per item.
local _, T = ...
local GA = T.GearAdvisor or {}
T.GearAdvisor = GA
local G = { requests = {}, seq = 0 }
GA.Group = G

G.PREFIX = "SGJ"
G.VERSION = 1
G.MAX_ITEMS = 20
G.MAX_BYTES = 255
G.EXPIRE = 60
G.REPORT_WAIT = 4
G.QUICK = 5         -- answers sent close together; the rest of a long reply goes one a second

local CODE_TO_STATUS = { OK = "OK", NC = "NOT_CACHED", NU = "NOT_USABLE", NE = "NOT_EQUIPPABLE", NR = "NOT_READY", ER = "ERROR" }
local STATUS_TO_CODE = {}
for code, status in pairs(CODE_TO_STATUS) do STATUS_TO_CODE[status] = code end
G.CODE_TO_STATUS, G.STATUS_TO_CODE = CODE_TO_STATUS, STATUS_TO_CODE

local function Num(v) return type(v) == "number" and v == v and not (T.issecret and T.issecret(v)) end

local function Clean(v)
    if v == nil then return "" end
    return (tostring(v):gsub("[~%^|]", ""))
end

local function ItemString(link)
    if type(link) ~= "string" then return nil end
    local s = link:match("item:[%-%d:]*")
    if s and s:match("^item:%-?%d+") then return s end
end

local function ItemID(itemString)
    return tonumber(itemString and itemString:match("^item:(%-?%d+)"))
end

local function Split(s, sep)
    local out, from = {}, 1
    while true do
        local i = s:find(sep, from, true)
        if not i then out[#out + 1] = s:sub(from) break end
        out[#out + 1] = s:sub(from, i - 1)
        from = i + 1
    end
    return out
end

local function Short(name)
    if type(name) ~= "string" then return name end
    if type(Ambiguate) == "function" then
        local ok, r = pcall(Ambiguate, name, "short")
        if ok and type(r) == "string" then return r end
    end
    return (name:gsub("%-.*$", ""))
end

local function PlayerName()
    return type(UnitName) == "function" and (UnitName("player")) or "?"
end

-- Wire format ----------------------------------------------------------------------------------------

-- items: list of item strings (or links). Items that do not fit in 255 bytes or past the cap are left out; the
-- second return is the list that was encoded.
function G.EncodeRequest(requestId, items)
    local head = "Q~" .. G.VERSION .. "~" .. Clean(requestId) .. "~"
    local used, parts = #head, {}
    for _, link in ipairs(items or {}) do
        local s = ItemString(link)
        if s and #parts < G.MAX_ITEMS then
            local add = #s + (#parts > 0 and 1 or 0)
            if used + add > G.MAX_BYTES then break end
            used = used + add
            parts[#parts + 1] = s
        end
    end
    return head .. table.concat(parts, "^"), parts
end

-- result: a Judge/Api result (status "OK" or a failure status string). Failures send only the status.
function G.EncodeAnswer(requestId, itemID, result)
    result = result or {}
    local code = STATUS_TO_CODE[result.status or "ERROR"] or "ER"
    local f = { "A", tostring(G.VERSION), Clean(requestId), Clean(itemID), code }
    if code == "OK" then
        f[6] = Num(result.upgradePct) and string.format("%.2f", result.upgradePct) or "0.00"
        f[7] = Num(result.itemScore) and string.format("%.2f", result.itemScore) or ""
        f[8] = Num(result.equippedScore) and string.format("%.2f", result.equippedScore) or ""
        f[9] = Clean(result.slot)
        f[10] = Clean(result.equippedItemID)
        f[11] = Clean(result.spec)
    end
    return (table.concat(f, "~"):gsub("~+$", ""))
end

local function SpecName(key)
    if key == nil or key == "" then return nil end
    return (key:lower():gsub("_", " "):gsub("(%a)(%a*)", function(a, b) return a:upper() .. b end))
end

-- Returns a table {kind="Q", id, items} or {kind="A", id, itemID, status, ...}, or nil and a reason.
function G.DecodeMessage(message)
    if type(message) ~= "string" then return nil, "type" end
    if #message > G.MAX_BYTES then return nil, "size" end
    local f = Split(message, "~")
    if tonumber(f[2]) ~= G.VERSION then return nil, "version" end
    local id = f[3]
    if not id or id == "" or #id > 24 or id:find("[^%w_%-]") then return nil, "id" end
    if f[1] == "Q" then
        if not f[4] then return nil, "items" end
        local items, seen = {}, {}
        for _, s in ipairs(Split(f[4], "^")) do
            if not s:match("^item:[%-%d:]*$") or not ItemID(s) then return nil, "item" end
            if not seen[s] and #items < G.MAX_ITEMS then
                seen[s] = true
                items[#items + 1] = s
            end
        end
        if #items == 0 then return nil, "items" end
        return { kind = "Q", id = id, items = items }
    elseif f[1] == "A" then
        local itemID = tonumber(f[4])
        local status = CODE_TO_STATUS[f[5] or ""]
        if not itemID or not status then return nil, "answer" end
        local r = { kind = "A", id = id, itemID = itemID, status = status }
        if status == "OK" then
            local pct = tonumber(f[6])
            if not Num(pct) then return nil, "pct" end
            r.upgradePct = pct
            r.itemScore, r.equippedScore = tonumber(f[7]), tonumber(f[8])
            if f[9] and f[9] ~= "" then r.slot = tonumber(f[9]) or f[9] end
            r.equippedItemID = tonumber(f[10])
            if f[11] and f[11] ~= "" then r.spec, r.specName = f[11], SpecName(f[11]) end
        end
        return r
    end
    return nil, "kind"
end

-- Pacing ---------------------------------------------------------------------------------------------

-- Seconds to wait before sending answer number `index`. The game lets an addon send about ten messages at
-- once and then one a second, and drops the rest without a word: so the first few answers go close together
-- and the others a second apart. The jitter (rand in 0..1, one draw for a whole reply) widens with the group
-- so a full raid does not flood the channel together.
function G.Delay(index, groupSize, rand)
    index = Num(index) and index or 1
    groupSize = Num(groupSize) and groupSize or 1
    rand = Num(rand) and math.max(0, math.min(1, rand)) or 0
    local factor = math.max(0.25, math.min(2, groupSize / 20))
    local quick = math.min(index, G.QUICK) - 1
    return 0.15 * quick + (index - 1 - quick) + 1.5 * rand * factor
end

local function GroupSize()
    local n = type(GetNumGroupMembers) == "function" and GetNumGroupMembers() or 1
    return Num(n) and n or 1
end

-- Sending --------------------------------------------------------------------------------------------

-- true when the game took the message. It answers with a result code (0 is sent; throttled, not in a group
-- and the like are other numbers); older clients answer true or false, the oldest nothing at all.
local function Send(msg, channel, target)
    local fn = (C_ChatInfo and C_ChatInfo.SendAddonMessage) or SendAddonMessage
    if type(fn) ~= "function" then return false end
    local ok, result = pcall(fn, G.PREFIX, msg, channel, target)
    return ok and (result == nil or result == true or result == 0)
end

local function Restricted()
    local fn = C_ChatInfo and C_ChatInfo.AreOutgoingAddonChatMessagesRestricted
    if type(fn) == "function" then
        local ok, r = pcall(fn)
        return ok and r == true
    end
    return false
end

local function RegisterPrefix()
    if G.registered then return true end
    local fn = (C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix) or RegisterAddonMessagePrefix
    if type(fn) ~= "function" then return false end
    local ok, r = pcall(fn, G.PREFIX)
    if not ok or r == false or (type(r) == "number" and r > 1) then return false end
    G.registered = true
    return true
end

local function InChannel(channel)
    local function Call(name, ...)
        local fn = _G[name]
        if type(fn) ~= "function" then return true end -- cannot tell: let the send decide
        local ok, r = pcall(fn, ...)
        return not ok or r and true or false
    end
    if channel == "RAID" then return Call("IsInRaid") end
    if channel == "PARTY" then return Call("IsInGroup") end
    if channel == "INSTANCE_CHAT" then return Call("IsInGroup", 2) end
    if channel == "GUILD" then return Call("IsInGuild") end
    return channel == "WHISPER"
end

-- Requests -------------------------------------------------------------------------------------------

local function Deliver(req, name, result)
    if req.callback then pcall(req.callback, name, result) end
    if GA.Api and GA.Api.Fire then GA.Api.Fire("SCORES_RECEIVED", name, result) end
end

local function NewId()
    G.seq = G.seq + 1
    return string.format("%04x%02x", math.random(0, 0xffff), G.seq % 256)
end

-- Ask the group. Returns the request id, or nil and a reason (BAD_LINK, BAD_CHANNEL, NOT_IN_GROUP, NO_TARGET,
-- PREFIX, RESTRICTED, SEND). callback(playerName, result) runs for the player at once, then per answer.
function G.RequestScores(itemOrList, channel, target, callback)
    local list = type(itemOrList) == "table" and itemOrList or { itemOrList }
    local strings = {}
    for _, link in ipairs(list) do
        local s = ItemString(link)
        if s then strings[#strings + 1] = s end
    end
    if #strings == 0 then return nil, "BAD_LINK" end
    if channel ~= "RAID" and channel ~= "PARTY" and channel ~= "GUILD" and channel ~= "INSTANCE_CHAT" and channel ~= "WHISPER" then
        return nil, "BAD_CHANNEL"
    end
    if channel == "WHISPER" and (type(target) ~= "string" or target == "") then return nil, "NO_TARGET" end
    if not InChannel(channel) then return nil, "NOT_IN_GROUP" end
    if not RegisterPrefix() then return nil, "PREFIX" end
    if Restricted() then return nil, "RESTRICTED" end

    local id = NewId()
    local msg, sent = G.EncodeRequest(id, strings)
    if #sent == 0 then return nil, "BAD_LINK" end
    if not Send(msg, channel, channel == "WHISPER" and target or nil) then return nil, "SEND" end

    local req = { items = {}, order = sent, callback = callback, seen = {} }
    for _, s in ipairs(sent) do req.items[ItemID(s)] = true end
    G.requests[id] = req
    if C_Timer and C_Timer.After then
        C_Timer.After(G.EXPIRE, function() G.requests[id] = nil end)
    end

    local me = PlayerName()
    for _, s in ipairs(sent) do
        local result, reason = GA.Api.ScoreItem(s, true)    -- what the group asks about is nobody's worn copy
        if not result then result = { status = reason or "ERROR", itemID = ItemID(s) } end
        if callback then pcall(callback, me, result) end
    end
    return id
end

local function Enabled()
    if T.ModuleEnabled and not T:ModuleEnabled("gearjudge") then return false end
    local db = T.db and T.db.gearjudge
    if db and db.share == false then return false end
    return true
end

local function Answer(id, sender, itemString, index, size, rand)
    local itemID = ItemID(itemString)
    local result, reason = GA.Api.ScoreItem(itemString, true)
    local reply
    if result and result.status == "OK" then
        reply = G.EncodeAnswer(id, itemID, result)
    else
        reply = G.EncodeAnswer(id, itemID, { status = reason or (result and result.status) or "ERROR" })
    end
    local delay = G.Delay(index, size, rand)
    local function Go()
        if not Restricted() then Send(reply, "WHISPER", sender) end
    end
    if C_Timer and C_Timer.After then C_Timer.After(delay, Go) else Go() end
end

function G.Handle(prefix, message, channel, sender)
    if prefix ~= G.PREFIX or type(sender) ~= "string" then return end
    local m = G.DecodeMessage(message)
    if not m then return end
    if m.kind == "Q" then
        if Short(sender) == Short(PlayerName()) then return end
        if not Enabled() or _G.SharpiesGearJudgeAPI then return end
        if not GA.Api then return end
        local size, rand = GroupSize(), math.random()
        for i, s in ipairs(m.items) do Answer(m.id, sender, s, i, size, rand) end
    else
        local req = G.requests[m.id]
        if not req or not req.items[m.itemID] then return end
        local key = Short(sender) .. "|" .. m.itemID
        if req.seen[key] then return end
        req.seen[key] = true
        m.kind = nil
        local id = m.id
        m.id = nil
        Deliver(req, Short(sender), m)
        m.id = id
    end
end

-- Report ---------------------------------------------------------------------------------------------

local function ItemName(itemString)
    local fn = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if type(fn) == "function" then
        local ok, name = pcall(fn, itemString)
        if ok and type(name) == "string" then return name end
        if ok and type(name) == "table" and type(name.itemName) == "string" then return name.itemName end
    end
    return itemString
end

local function PrintReport(sent, answers)
    local hex = type(T.accentHex) == "string" and T.accentHex or "ffffff"
    local total = 0
    for _, s in ipairs(sent) do
        local id = ItemID(s)
        local ok, no = {}, {}
        for _, a in ipairs(answers) do
            if a.result.itemID == id then
                if a.result.status == "OK" and Num(a.result.upgradePct) then ok[#ok + 1] = a
                elseif a.result.status == "NOT_USABLE" then no[#no + 1] = a end
            end
        end
        table.sort(ok, function(x, y)
            if x.result.upgradePct ~= y.result.upgradePct then return x.result.upgradePct > y.result.upgradePct end
            return x.name < y.name
        end)
        table.sort(no, function(x, y) return x.name < y.name end)
        T:Print("|cff%s%s|r", hex, ItemName(s))
        for _, a in ipairs(ok) do
            local r = a.result
            T:Print("%s  %s  %s", a.name, GA.Judge.PercentText(r.upgradePct), r.specName or r.spec or "")
        end
        if #no > 0 then
            local names = {}
            for _, a in ipairs(no) do names[#names + 1] = a.name end
            T:Print("Cannot use: %s", table.concat(names, ", "))
        end
        if #ok == 0 and #no == 0 then T:Print("No scores for this item.") end
        total = total + #ok + #no
    end
    T:Print("Raiders without a gear judge addon do not answer, so no answer means unknown.")
end

function G.Report(itemOrList, channel, target)
    local answers = {}
    local id, reason = G.RequestScores(itemOrList, channel, target, function(name, result)
        answers[#answers + 1] = { name = name, result = result }
    end)
    if not id then
        T:Print("Could not ask the group: %s", tostring(reason))
        return nil, reason
    end
    local sent = G.requests[id] and G.requests[id].order or {}
    local function Finish() PrintReport(sent, answers) end
    -- A long list is answered one item a second (see Delay): wait for the last of them.
    local wait = G.REPORT_WAIT + G.Delay(#sent, 1, 0)
    if C_Timer and C_Timer.After then C_Timer.After(wait, Finish) else Finish() end
    return id
end

-- Init -----------------------------------------------------------------------------------------------

function G.Init()
    RegisterPrefix()
    if G.frame or type(CreateFrame) ~= "function" then return end
    local f = CreateFrame("Frame")
    f:RegisterEvent("CHAT_MSG_ADDON")
    f:SetScript("OnEvent", function(_, event, prefix, message, channel, sender)
        if event == "CHAT_MSG_ADDON" then G.Handle(prefix, message, channel, sender) end
    end)
    G.frame = f
end
