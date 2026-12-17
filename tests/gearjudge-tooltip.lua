-- Gear Advisor tooltip line: text, colors, de-duplication, retry limit, SGJ second opinion.
local T = { db = { gearjudge = { tooltip = true, loot = true } }, issecret = function() return false end,
    ModuleEnabled = function() return true end, GearAdvisor = {} }
T.GearAdvisor.Judge = {
    PercentText = function(p) return ("%+.1f%%"):format(p) end,
    PercentColor = function(p) if p >= 0.5 then return 0, 1, 0 elseif p <= -0.5 then return 1, 0, 0 end return .5, .5, .5 end,
}
local verdict, reason
T.GearAdvisor.Api = { ScoreItem = function() return verdict, reason end }
assert(loadfile("Modules/GearAdvisor/Tooltip.lua"))("Tempus", T)
local TT = T.GearAdvisor.Tooltip

local function NewTip(link)
    local tip = { lines = {}, link = link, hooks = {}, sets = 0 }
    function tip:AddDoubleLine(l, r, ...) self.lines[#self.lines + 1] = { l, r, ... } end
    function tip:AddLine(l, ...) self.lines[#self.lines + 1] = { l, nil, ... } end
    function tip:GetItem() return "Item", self.link end
    function tip:HookScript(_, fn) self.hooks[#self.hooks + 1] = fn end
    function tip:SetHyperlink(l) self.sets = self.sets + 1; self.link = l; for _, fn in ipairs(self.hooks) do fn(self) end; TT.AddTooltip(self) end
    TT.Prepare(tip)
    return tip
end

-- slot names
assert(TT.SlotName(1) == "Head" and TT.SlotName(3) == "Shoulders" and TT.SlotName(5) == "Chest")
assert(TT.SlotName(11) == "Ring" and TT.SlotName(14) == "Trinket" and TT.SlotName(15) == "Back")
assert(TT.SlotName(16) == "Main hand" and TT.SlotName(17) == "Off hand" and TT.SlotName(18) == "Ranged")
assert(TT.SlotName(4) == nil)

-- upgrade
verdict = { status = "OK", upgradePct = 4.2, specName = "Retribution", slot = 1, replaces = { 1 } }
local tip = NewTip("item:1")
TT.AddTooltip(tip)
assert(#tip.lines == 1, "one line")
local l = tip.lines[1]
assert(l[1] == "Tempus: Retribution" and l[2] == "+4.2%", l[1] .. "|" .. tostring(l[2]))
assert(l[3] == 0 and l[4] == 1 and l[5] == 0, "green")
-- repeated callback does not duplicate
TT.AddTooltip(tip)
assert(#tip.lines == 1, "no duplicate")
-- cleared tooltip may get its line again
tip.hooks[#tip.hooks](tip); tip.lines = {}
TT.AddTooltip(tip)
assert(#tip.lines == 1)

-- downgrade with off hand tail, note, level
verdict = { status = "OK", upgradePct = -1.3, specName = "Fury", slot = 17, replaces = { 17 }, note = "Estimated", requiredLevel = 60 }
tip = NewTip("item:2")
TT.AddTooltip(tip)
assert(tip.lines[1][1] == "Tempus: Fury (Off hand)" and tip.lines[1][2] == "-1.3%" and tip.lines[1][3] == 1)
assert(tip.lines[2][1] == "Estimated" and tip.lines[3][1] == "Needs level 60")
-- warnings are amber and perks green, right under the score line and ahead of the gray notes
verdict = { status = "OK", upgradePct = 3, specName = "Fury", slot = 1, replaces = { 1 }, note = "Estimated",
    warnings = { "Breaks Battlegear of Might: you wear 3 of it", "Your head is enchanted; the enchant is lost" },
    perks = { "Battlegear of Wrath: 2 of it worn with this" } }
tip = NewTip("item:20")
TT.AddTooltip(tip)
assert(#tip.lines == 5, "score, two warnings, a perk, the note: " .. #tip.lines)
assert(tip.lines[2][1] == "Breaks Battlegear of Might: you wear 3 of it" and tip.lines[3][1] == "Your head is enchanted; the enchant is lost")
for i = 2, 3 do
    local w = tip.lines[i]
    assert(w[2] == nil and w[3] == 1 and w[4] > 0.5 and w[4] < 0.9 and w[5] < 0.4, "warnings are amber")
end
local p = tip.lines[4]
assert(p[1] == "Battlegear of Wrath: 2 of it worn with this" and p[4] > p[3] and p[4] > p[5] and p[4] > 0.9, "perks are green")
assert(tip.lines[5][1] == "Estimated" and tip.lines[5][3] == 0.6, "the note keeps its place and color")
-- empty lists add nothing
verdict = { status = "OK", upgradePct = 3, specName = "Fury", slot = 1, replaces = { 1 }, warnings = {}, perks = {} }
tip = NewTip("item:21")
TT.AddTooltip(tip)
assert(#tip.lines == 1, "no warnings, no extra lines")
-- the loot roll label stays the bare percent
verdict = { status = "OK", upgradePct = 3, specName = "Fury", slot = 1, replaces = { 1 },
    warnings = { "Your head is enchanted; the enchant is lost" }, perks = {} }
GetLootRollItemLink = function() return "item:22" end
local label = {}
local roll = { rollID = 1, tempusGearLabel = {
    SetText = function(_, s) label.text = s end, SetTextColor = function() end, Show = function() end, Hide = function() end } }
TT.UpdateRoll(roll)
assert(label.text == "+3.0%", "roll label: " .. tostring(label.text))
GetLootRollItemLink = nil

-- two-hander
local left = TT.Line({ upgradePct = 2, specName = "Arms", slot = 16, replaces = { 16, 17 } })
assert(left == "Tempus: Arms (Main hand + Off hand)", left)

-- equipped
verdict = { status = "OK", equipped = true, upgradePct = 0, specName = "Fury" }
tip = NewTip("item:3")
TT.AddTooltip(tip)
assert(#tip.lines == 1 and tip.lines[1][1] == "Equipped" and tip.lines[1][3] == 0.6)

-- not usable, setting off
verdict, reason = nil, "NOT_USABLE"
tip = NewTip("item:4")
TT.AddTooltip(tip)
assert(#tip.lines == 0, "nothing for unusable")
verdict = { status = "OK", upgradePct = 4, specName = "X", slot = 1, replaces = { 1 } }
T.db.gearjudge.tooltip = false
tip = NewTip("item:5")
TT.AddTooltip(tip)
assert(#tip.lines == 0, "setting off")
T.db.gearjudge.tooltip = true

-- not cached: refreshes at most 3 times per item
verdict, reason = nil, "NOT_CACHED"
tip = NewTip("item:6")
TT.AddTooltip(tip)
for _ = 1, 10 do TT.OnItemInfo() end
assert(tip.sets == 3, "retry limit, got " .. tip.sets)
-- a tooltip that moved on to another item is not refreshed
tip = NewTip("item:7")
TT.AddTooltip(tip)
tip.link = "item:8"
TT.OnItemInfo()
assert(tip.sets == 0, "stale tooltip left alone")

-- SGJ second line only when installed
verdict, reason = { status = "OK", upgradePct = 4, specName = "X", slot = 1, replaces = { 1 } }, nil
tip = NewTip("item:9")
TT.AddTooltip(tip)
assert(#tip.lines == 1, "no SGJ line without the API")
_G.SharpiesGearJudgeAPI = { IsReady = function() return true end, ScoreItem = function() return { upgradePct = -2 } end }
tip = NewTip("item:10")
TT.AddTooltip(tip)
assert(#tip.lines == 2 and tip.lines[2][1] == "Sharpie's Gear Judge" and tip.lines[2][2] == "-2.0%")
_G.SharpiesGearJudgeAPI.ScoreItem = function() error("boom") end
tip = NewTip("item:11")
TT.AddTooltip(tip)
assert(#tip.lines == 1, "SGJ errors are swallowed")

print("PASS: gear judge tooltip")
