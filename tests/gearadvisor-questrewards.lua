-- Gear Advisor quest rewards: choosing the best choice, labeling the game's reward buttons, retrying when a
-- reward is not loaded yet, the setting, and clearing when the quest frame closes.
local T = { db = { gearjudge = { questRewards = true } } }
local moduleOn = true
function T:ModuleEnabled(key) return key == "gearjudge" and moduleOn end
function T.issecret() return false end

assert(loadfile("Modules/GearAdvisor/EquipRules.lua"))("Tempus", T)
assert(loadfile("Modules/GearAdvisor/Weights.lua"))("Tempus", T)
assert(loadfile("Modules/GearAdvisor/Scoring.lua"))("Tempus", T)
assert(loadfile("Modules/GearAdvisor/Judge.lua"))("Tempus", T)
assert(loadfile("Modules/GearAdvisor/QuestRewards.lua"))("Tempus", T)
local QR, J = T.GearAdvisor.QuestRewards, T.GearAdvisor.Judge

-- Best: pure ---------------------------------------------------------------------------------------------
assert(QR.Best({}) == nil, "no choices")
assert(QR.Best({ { upgradePct = -3 }, false, { upgradePct = 0 } }) == nil, "nothing positive is nothing best")
assert(QR.Best({ { upgradePct = 1 }, { upgradePct = 4.2 }, { upgradePct = -9 } }) == 2, "the largest gain")
assert(QR.Best({ { upgradePct = 2 }, { upgradePct = 2 } }) == 1, "ties go to the first")
assert(QR.Best({ false, { upgradePct = 2 } }, 2) == 2, "unscored choices are skipped")
assert(QR.Best({ { upgradePct = 9, equipped = true }, { upgradePct = 1 } }) == 2, "a worn item is not an upgrade")
assert(QR.Best({ { upgradePct = 0 / 0 }, { upgradePct = "5" } }) == nil, "junk percents are ignored")

-- Fake game ----------------------------------------------------------------------------------------------
local made = 0
local function FakeButton()
    local b = { type = "choice", shown = true }
    function b:IsShown() return self.shown end
    function b:CreateFontString()
        made = made + 1
        local fs = { text = "", shown = false }
        function fs:SetText(t) self.text = t end
        function fs:SetTextColor(r, g, b2) self.color = { r, g, b2 } end
        function fs:SetPoint() end
        function fs:Show() self.shown = true end
        function fs:Hide() self.shown = false end
        return fs
    end
    return b
end
-- The game keeps the buttons it has drawn in a list on its rewards frame. Asking it for a button it has not
-- drawn makes one, which an addon must never cause.
local buttons = { FakeButton(), FakeButton(), FakeButton() }
_G.QuestInfoRewardsFrame = { RewardButtons = buttons }
local buttonsAsked = 0
_G.QuestInfo_GetRewardButton = function(frame, i)
    buttonsAsked = buttonsAsked + 1
    frame.RewardButtons[i] = frame.RewardButtons[i] or FakeButton()
    return frame.RewardButtons[i]
end

local links, scores, calls, spares = {}, {}, 0, 0
_G.GetNumQuestChoices = function() return #buttons end
_G.GetQuestItemLink = function(kind, i) assert(kind == "choice"); return links[i] end
T.GearAdvisor.Api = { ScoreItem = function(link, spare)
    calls = calls + 1
    if spare == true then spares = spares + 1 end
    local s = scores[link]
    if s == nil then return nil, "NOT_CACHED" end
    if s == false then return nil, "NOT_USABLE" end
    return s
end }

local function Text(i)
    local fs = buttons[i].tempusQuestLabel
    return fs and fs.shown and fs.text or nil
end

-- Marking ------------------------------------------------------------------------------------------------
links = { "a", "b", "c" }
scores = { a = { upgradePct = 1.5 }, b = { upgradePct = 4.2 }, c = { upgradePct = -2 } }
QR.OnEvent("QUEST_COMPLETE")
assert(Text(1) == J.PercentText(1.5), "another upgrade shows its percent, got " .. tostring(Text(1)))
assert(Text(2) == "Best " .. J.PercentText(4.2), "the best is called out, got " .. tostring(Text(2)))
assert(Text(3) == nil and buttons[3].tempusQuestLabel == nil, "a downgrade gets no label")
assert(buttons[2].tempusQuestLabel.color, "the label is colored")
assert(calls == 3 and spares == 3, "a reward is judged as a copy that is not worn")

-- Labels are made once per button and reused.
local before = made
QR.OnEvent("QUEST_COMPLETE")
assert(made == before and Text(2) == "Best " .. J.PercentText(4.2), "font strings are reused")

-- Closing the frame clears every label, and item data arriving afterwards does not bring them back.
QR.OnEvent("QUEST_FINISHED")
assert(Text(1) == nil and Text(2) == nil, "labels cleared on QUEST_FINISHED")
QR.OnEvent("GET_ITEM_INFO_RECEIVED")
assert(Text(1) == nil and Text(2) == nil, "nothing is marked with the frame closed")

-- Another quest on the same buttons: old labels do not linger.
scores = { a = { upgradePct = -1 }, b = { upgradePct = -1 }, c = { upgradePct = 3 } }
QR.OnEvent("QUEST_COMPLETE")
assert(Text(1) == nil and Text(2) == nil and Text(3) == "Best " .. J.PercentText(3), "labels follow the new quest")

-- No upgrade among the choices: nothing is marked.
scores = { a = { upgradePct = -1 }, b = false, c = { upgradePct = 0 } }
QR.OnEvent("QUEST_COMPLETE")
assert(Text(1) == nil and Text(2) == nil and Text(3) == nil, "no upgrade, no label")
QR.OnEvent("QUEST_FINISHED")

-- Retry --------------------------------------------------------------------------------------------------
-- The second reward has no link yet and the third is not cached: mark what is known, finish when data comes.
links = { "a", nil, "c" }
scores = { a = { upgradePct = 1 }, b = { upgradePct = 6 } }
QR.OnEvent("QUEST_COMPLETE")
assert(Text(1) == "Best " .. J.PercentText(1) and Text(2) == nil and QR.waiting, "partial marking while waiting")
links[2] = "b"
QR.OnEvent("GET_ITEM_INFO_RECEIVED")
assert(Text(2) == "Best " .. J.PercentText(6) and Text(1) == J.PercentText(1), "the late reward takes over as best")
assert(QR.waiting, "the third reward is still missing")
scores.c = { upgradePct = -5 }
QR.OnEvent("QUEST_ITEM_UPDATE")
assert(not QR.waiting, "everything loaded")
-- Once nothing is missing, item data for unrelated items costs nothing.
calls = 0
QR.OnEvent("GET_ITEM_INFO_RECEIVED")
assert(calls == 0, "no rescoring when nothing is waiting")
QR.OnEvent("QUEST_FINISHED")

-- A percent worked out while worn gear was still loading is shown, and worked out again when data arrives.
links, scores = { "a", "b", "c" }, { a = { upgradePct = 50, incomplete = true }, b = { upgradePct = 2 }, c = { upgradePct = -1 } }
QR.OnEvent("QUEST_COMPLETE")
assert(Text(1) == "Best " .. J.PercentText(50) and QR.waiting, "the early percent, to be looked at again")
scores.a = { upgradePct = 1 }
QR.OnEvent("GET_ITEM_INFO_RECEIVED")
assert(Text(2) == "Best " .. J.PercentText(2) and Text(1) == J.PercentText(1) and not QR.waiting, "corrected once the gear has loaded")
QR.OnEvent("QUEST_FINISHED")

-- A reward that never loads: only MAX_RETRIES more looks.
links, scores = { "a", "b", "never" }, { a = { upgradePct = 1 }, b = { upgradePct = 2 } }
QR.OnEvent("QUEST_COMPLETE")
calls = 0
for _ = 1, QR.MAX_RETRIES + 10 do QR.OnEvent("GET_ITEM_INFO_RECEIVED") end
assert(calls == QR.MAX_RETRIES * 3, "retries are bounded, got " .. calls)
assert(Text(2) == "Best " .. J.PercentText(2), "the known rewards stay marked")
QR.OnEvent("QUEST_FINISHED")

-- Switched off -------------------------------------------------------------------------------------------
links = { "a", "b", "c" }
scores = { a = { upgradePct = 1.5 }, b = { upgradePct = 4.2 }, c = { upgradePct = -2 } }
T.db.gearjudge.questRewards = false
calls = 0
QR.OnEvent("QUEST_COMPLETE")
assert(Text(1) == nil and Text(2) == nil and calls == 0, "the setting off marks and scores nothing")
T.db.gearjudge.questRewards = true
moduleOn = false
QR.OnEvent("QUEST_COMPLETE")
assert(Text(2) == nil, "the module off marks nothing")
moduleOn = true
QR.OnEvent("QUEST_COMPLETE")
assert(Text(2) == "Best " .. J.PercentText(4.2), "back on")
QR.OnEvent("QUEST_FINISHED")

-- Buttons ------------------------------------------------------------------------------------------------
-- Another addon draws the quest page: the game has only its first button, hidden, and none for the other
-- choices. Nothing is labeled, and the game is not asked to make the missing buttons.
local made0 = made
local lone = { FakeButton() }
lone[1].shown = false
_G.QuestInfoRewardsFrame.RewardButtons = lone
QR.OnEvent("QUEST_COMPLETE")
assert(buttonsAsked == 0 and lone[2] == nil and lone[3] == nil, "no button is made from addon code")
assert(made == made0 and next(QR.labeled) == nil, "no button of the game's is shown: no label")
QR.OnEvent("QUEST_FINISHED")
-- A leftover button from an earlier quest, hidden now, is not labeled either.
local stale = { FakeButton(), FakeButton(), FakeButton() }
stale[2].shown = false
_G.QuestInfoRewardsFrame.RewardButtons = stale
QR.OnEvent("QUEST_COMPLETE")
assert(stale[2].tempusQuestLabel == nil and stale[1].tempusQuestLabel.text == J.PercentText(1.5), "only what the game shows")
QR.OnEvent("QUEST_FINISHED")
-- A button showing a fixed reward is left alone.
local modern = { FakeButton(), FakeButton(), FakeButton() }
modern[1].type = "reward"
_G.QuestInfoRewardsFrame.RewardButtons = modern
QR.OnEvent("QUEST_COMPLETE")
assert(modern[2].tempusQuestLabel and modern[2].tempusQuestLabel.text == "Best " .. J.PercentText(4.2), "the game's own list is read")
assert(modern[1].tempusQuestLabel == nil, "a button that is not a choice is not labeled")

-- A single reward is not a choice.
QR.OnEvent("QUEST_FINISHED")
_G.GetNumQuestChoices = function() return 1 end
QR.OnEvent("QUEST_COMPLETE")
assert(not modern[1].tempusQuestLabel and not (modern[2].tempusQuestLabel.shown), "one reward is not marked")

-- With a timer the first look waits a frame, so the game has drawn its buttons.
_G.GetNumQuestChoices = function() return 3 end
local queued
_G.C_Timer = { After = function(_, fn) queued = fn end }
QR.OnEvent("QUEST_COMPLETE")
assert(queued and not modern[2].tempusQuestLabel.shown, "deferred")
queued()
assert(modern[2].tempusQuestLabel.shown, "marked on the next frame")

print("PASS gearadvisor-questrewards")
