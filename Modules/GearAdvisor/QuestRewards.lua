-- Gear Advisor on the quest turn-in page: when a quest offers a choice of rewards, label the one that helps
-- this character most ("Best +4.2%") and put the plain percent on the other upgrades. It only labels: the
-- player still picks the reward.
local _, T = ...
local GA = T.GearAdvisor or {}
T.GearAdvisor = GA
local QR = { labeled = {}, retries = 0 }
GA.QuestRewards = QR

-- Reward item data can arrive a moment after the page opens; look again this many times, then give up.
QR.MAX_RETRIES = 20     -- any item loading anywhere in the game counts as a look, so allow a good few

local function Readable(v) return not (T.issecret and T.issecret(v)) end
local function Num(v) return type(v) == "number" and v == v and Readable(v) end

local function Enabled()
    local db = T.db and T.db.gearjudge
    if not (db and db.questRewards) then return false end
    return not (T.ModuleEnabled and not T:ModuleEnabled("gearjudge"))
end

-- The percent of a result that is a real upgrade, else nil. An item already worn is not an upgrade.
local function Gain(result)
    if type(result) ~= "table" or result.equipped then return nil end
    local pct = result.upgradePct
    if Num(pct) and pct > 0 then return pct end
end

-- Pure choice. results[i] is a ScoreItem result or false; `count` is how many choices there are (defaults to
-- #results). Returns the index of the best positive upgrade, or nil when nothing is one. Ties: the first.
function QR.Best(results, count)
    local best, bestPct
    if type(results) ~= "table" then return nil end
    for i = 1, count or #results do
        local pct = Gain(results[i])
        if pct and (not bestPct or pct > bestPct) then best, bestPct = i, pct end
    end
    return best
end

-- Reward buttons -----------------------------------------------------------------------------------------

-- The button the game drew for choice i, or nil. Only its own list of buttons is read: asking the game for a
-- button it has not made yet (QuestInfo_GetRewardButton) would make one from addon code, and that button
-- would be tainted. A missing or hidden button means the game is not showing the choice (another addon
-- draws the quest page), so there is nothing to label.
local function Button(i)
    local frame = _G.QuestInfoRewardsFrame
    local button = type(frame) == "table" and type(frame.RewardButtons) == "table" and frame.RewardButtons[i]
    if type(button) ~= "table" or not button:IsShown() then return nil end
    -- Choices are drawn first, but be sure this button is not showing a fixed reward or a currency.
    local kind = button.type
    if type(kind) == "string" and Readable(kind) and kind ~= "choice" then return nil end
    return button
end

local function Label(button)
    if button.tempusQuestLabel then return button.tempusQuestLabel end
    if not button.CreateFontString then return nil end
    local fs = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    if T.Style and T.Style.ApplyFont then T.Style.ApplyFont(fs, 11) end
    fs:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -4, 3)
    button.tempusQuestLabel = fs
    return fs
end

local function Unmark(button)
    local fs = button.tempusQuestLabel
    if fs then fs:SetText(""); fs:Hide() end
    QR.labeled[button] = nil
end

function QR.Clear()
    for button in pairs(QR.labeled) do Unmark(button) end
end

-- Scoring ------------------------------------------------------------------------------------------------

-- Returns the result (or false) and whether the item was simply not loaded yet.
local function Score(i)
    local ok, link = pcall(_G.GetQuestItemLink, "choice", i)
    if not (ok and type(link) == "string" and Readable(link) and link ~= "") then return false, true end
    local api = GA.Api
    if not (api and api.ScoreItem) then return false, false end
    local ok2, result, reason = pcall(api.ScoreItem, link, true)     -- a reward is never the worn copy
    if not ok2 then return false, false end
    if type(result) ~= "table" then return false, reason == "NOT_CACHED" end
    -- A percent worked out while worn gear was still loading is shown, then looked at again.
    return result, result.incomplete == true
end

-- Score every choice and label the buttons. Sets QR.waiting when some choice was not loaded yet.
function QR.Update()
    QR.waiting = false
    local J = GA.Judge
    if not (QR.active and Enabled() and J) then QR.Clear(); return end
    if type(_G.GetNumQuestChoices) ~= "function" or type(_G.GetQuestItemLink) ~= "function" then QR.Clear(); return end
    local ok, count = pcall(_G.GetNumQuestChoices)
    count = ok and Num(count) and count or 0
    -- One reward is not a choice.
    if count < 2 then QR.Clear(); return end

    local results = {}
    for i = 1, count do
        local result, missing = Score(i)
        results[i] = result
        if missing then QR.waiting = true end
    end
    local best = QR.Best(results, count)

    local keep = {}
    for i = 1, count do
        local pct = Gain(results[i])
        local button = pct and Button(i)
        local fs = button and Label(button)
        if fs then
            local text = J.PercentText(pct)
            if i == best then text = "Best " .. text end
            fs:SetText(text)
            if J.PercentColor then fs:SetTextColor(J.PercentColor(pct)) end
            fs:Show()
            keep[button] = true
        end
    end
    -- The game reuses its buttons: wipe the labels this quest does not need.
    for button in pairs(QR.labeled) do
        if not keep[button] then Unmark(button) end
    end
    for button in pairs(keep) do QR.labeled[button] = true end
end

local function SafeUpdate() pcall(QR.Update) end

function QR.OnEvent(event)
    if event == "QUEST_COMPLETE" then
        QR.active, QR.retries = true, 0
        QR.Clear()
        -- Wait one frame so the game has laid out its reward buttons before we look for them.
        if _G.C_Timer and _G.C_Timer.After then _G.C_Timer.After(0, SafeUpdate) else SafeUpdate() end
    elseif event == "GET_ITEM_INFO_RECEIVED" or event == "QUEST_ITEM_UPDATE" then
        if QR.active and QR.waiting and QR.retries < QR.MAX_RETRIES then
            QR.retries = QR.retries + 1
            SafeUpdate()
        end
    else
        -- QUEST_FINISHED, or the frame moved on to another quest page.
        QR.active, QR.waiting = false, false
        QR.Clear()
    end
end

function QR.Init()
    if not QR.events and type(_G.CreateFrame) == "function" then
        local ev = CreateFrame("Frame")
        for _, e in ipairs({ "QUEST_COMPLETE", "QUEST_FINISHED", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_GREETING",
            "GET_ITEM_INFO_RECEIVED", "QUEST_ITEM_UPDATE" }) do
            pcall(ev.RegisterEvent, ev, e)
        end
        ev:SetScript("OnEvent", function(_, event) QR.OnEvent(event) end)
        QR.events = ev
    end
    if not QR.callback and GA.Api and GA.Api.RegisterCallback then
        QR.callback = true
        -- Gear, level or talents changed while the page is open: the percents changed with them.
        GA.Api.RegisterCallback("SCORES_CHANGED", function() if QR.active then SafeUpdate() end end)
    end
end
