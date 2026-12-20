-- Gear Advisor verdicts where the player decides about an item: item tooltips and group loot roll frames.
local _, T = ...
local GA = T.GearAdvisor or {}
T.GearAdvisor = GA
local TT = { retries = {}, pending = {} }
GA.Tooltip = TT

TT.MAX_RETRIES = 3

local SLOT_NAMES = {
    [1] = "Head", [2] = "Neck", [3] = "Shoulders", [5] = "Chest", [6] = "Waist", [7] = "Legs", [8] = "Feet",
    [9] = "Wrists", [10] = "Hands", [11] = "Ring", [12] = "Ring", [13] = "Trinket", [14] = "Trinket",
    [15] = "Back", [16] = "Main hand", [17] = "Off hand", [18] = "Ranged",
}
-- The second ring/trinket and the off hand are worth naming; the first ones are the expected place.
local SECOND = { [12] = "Second ring", [14] = "Second trinket", [17] = "Off hand" }

function TT.SlotName(slot)
    return SLOT_NAMES[slot]
end

local GRAY = { 0.6, 0.62, 0.68 }
local AMBER = { 1, 0.75, 0.2 }
local GREEN = { 0.4, 0.95, 0.5 }

local function Readable(v) return not (T.issecret and T.issecret(v)) end
local function Num(v) return type(v) == "number" and v == v and Readable(v) end

local function Judge() return GA.Judge end
local function Settings() return T.db and T.db.gearjudge end

local function Enabled(key)
    local db = Settings()
    if not (db and db[key]) then return false end
    return not (T.ModuleEnabled and not T:ModuleEnabled("gearjudge"))
end

-- The judge's warnings (amber) and perks (green): facts the percent does not price.
local function AddNotes(extras, list, color)
    if type(list) ~= "table" then return end
    for _, text in ipairs(list) do
        if type(text) == "string" and text ~= "" then extras[#extras + 1] = { text, color[1], color[2], color[3] } end
    end
end

-- Where the item goes, when that is not the obvious first slot: "Off hand", "Main hand + Off hand".
local function SlotTail(result)
    local replaces = result.replaces
    if type(replaces) == "table" and #replaces >= 2 then
        local names = {}
        for _, s in ipairs(replaces) do names[#names + 1] = SLOT_NAMES[s] or tostring(s) end
        return table.concat(names, " + ")
    end
    local slot = result.slot
    return SECOND[slot]
end

-- Pure formatting. Returns left, right, r, g, b and a list of extra lines { text, r, g, b }.
function TT.Line(result)
    if type(result) ~= "table" then return nil end
    if result.equipped then return "Equipped", nil, GRAY[1], GRAY[2], GRAY[3], {} end
    local J = Judge()
    local pct = result.upgradePct
    if not (J and Num(pct)) then return nil end
    local left = "Tempus: " .. tostring(result.specName or "?")
    local tail = SlotTail(result)
    if tail then left = left .. " (" .. tail .. ")" end
    local r, g, b = J.PercentColor(pct)
    local extras = {}
    AddNotes(extras, result.warnings, AMBER)
    AddNotes(extras, result.perks, GREEN)
    if type(result.note) == "string" and result.note ~= "" then
        extras[#extras + 1] = { result.note, GRAY[1], GRAY[2], GRAY[3] }
    end
    if Num(result.requiredLevel) then
        extras[#extras + 1] = { "Needs level " .. result.requiredLevel, GRAY[1], GRAY[2], GRAY[3] }
    end
    return left, J.PercentText(pct), r, g, b, extras
end

-- Sharpie's Gear Judge, as a second opinion when it is installed.
function TT.SharpieLine(link)
    local api = _G.SharpiesGearJudgeAPI
    if type(api) ~= "table" or type(api.IsReady) ~= "function" or type(api.ScoreItem) ~= "function" then return nil end
    local J = Judge()
    if not J then return nil end
    local ok, ready = pcall(api.IsReady)
    if not (ok and ready) then return nil end
    local ok2, result = pcall(api.ScoreItem, link)
    if not (ok2 and type(result) == "table" and Num(result.upgradePct)) then return nil end
    local r, g, b = J.PercentColor(result.upgradePct)
    return "Sharpie's Gear Judge", J.PercentText(result.upgradePct), r, g, b
end

local function Score(link, spare)
    local api = GA.Api
    if not (api and api.ScoreItem) then return nil, "NOT_READY" end
    local ok, result, reason = pcall(api.ScoreItem, link, spare)
    if not ok then return nil, "ERROR" end
    return result, reason
end

-- The game names the call that filled a tooltip (TooltipDataHandler's processing info). These show an item
-- the player does not wear.
local SPARE_GETTERS = { GetBagItem = true, GetQuestItem = true, GetQuestLogItem = true, GetLootItem = true,
    GetLootRollItem = true, GetMerchantItem = true, GetBuybackItem = true }

-- true when the tooltip shows a copy that is not the worn one, so a second copy of a worn ring is judged for
-- the other slot. nil for an equipment slot and when the tooltip cannot say where its item is (a chat link):
-- a copy of a worn item then reads "Equipped".
local function Spare(tip)
    if not tip.GetProcessingTooltipInfo then return nil end
    local info = tip:GetProcessingTooltipInfo()
    local getter = type(info) == "table" and info.getterName
    return type(getter) == "string" and Readable(getter) and SPARE_GETTERS[getter] or nil
end

-- Not-cached items ---------------------------------------------------------------------------------------

local function Schedule(tip, link)
    local n = TT.retries[link] or 0
    if n >= TT.MAX_RETRIES then return end
    TT.retries[link] = n + 1
    TT.pending[tip] = link
end

local function TipLink(tip)
    if not (tip and tip.GetItem) then return nil end
    local ok, _, link = pcall(tip.GetItem, tip)
    if ok and type(link) == "string" and Readable(link) then return link end
end

-- GET_ITEM_INFO_RECEIVED: re-show the item only on a tooltip that still shows it. The tooltip builds itself
-- again from the call that filled it, which keeps the lines only that call gives (Soulbound, durability);
-- one that cannot is shown again as a plain link.
function TT.OnItemInfo()
    local work = TT.pending
    TT.pending = {}
    for tip, link in pairs(work) do
        if TipLink(tip) == link then
            if tip.RefreshData then pcall(tip.RefreshData, tip)
            elseif tip.SetHyperlink then pcall(tip.SetHyperlink, tip, link) end
        end
    end
    TT.Refresh()
end

-- Tooltips -----------------------------------------------------------------------------------------------

-- One line for a character that would gain from the item: "Sultry (Hunter 34)   +6.2%".
function TT.AltLine(hint)
    local J = Judge()
    if not (J and type(hint) == "table" and Num(hint.pct) and GA.Alts) then return nil end
    local r, g, b = J.PercentColor(hint.pct)
    return "Better for " .. GA.Alts.Label(hint), J.PercentText(hint.pct), r, g, b
end

-- Is this copy already soulbound (or bound to a quest, or still to bind on pickup)? Then it cannot be handed to
-- another character. The tooltip says so in its first lines.
local BOUND_TEXTS = { "ITEM_SOULBOUND", "ITEM_BIND_ON_PICKUP", "ITEM_BIND_QUEST" }
local function Bound(tip)
    local name = tip.GetName and tip:GetName()
    if not name or not tip.NumLines then return false end
    for i = 2, math.min(tip:NumLines() or 0, 10) do
        local fs = _G[name .. "TextLeft" .. i]
        local text = fs and fs.GetText and fs:GetText()
        if type(text) == "string" and Readable(text) then
            for _, key in ipairs(BOUND_TEXTS) do
                if _G[key] and text == _G[key] then return true end
            end
        end
    end
    return false
end

function TT.AddTooltip(tip)
    if not (tip and tip.AddDoubleLine and tip.GetItem) then return end
    local mine, alts = Enabled("tooltip"), Enabled("alts") and GA.Alts
    if not (mine or alts) then return end
    local link = TipLink(tip)
    if not link or tip.tempusGearKey == link then return end
    tip.tempusGearKey = link
    local result, reason = Score(link, Spare(tip))
    if mine and result then
        -- Worked out while worn gear was still loading: show it, and look again when item data arrives.
        if result.incomplete then Schedule(tip, link) end
        local left, right, r, g, b, extras = TT.Line(result)
        if left then
            tip:AddDoubleLine(left, right or " ", r, g, b, r, g, b)
            for _, e in ipairs(extras or {}) do tip:AddLine(e[1], e[2], e[3], e[4], true) end
        end
    elseif not result and reason == "NOT_CACHED" then
        Schedule(tip, link)
    end
    if result and result.equipped then return end
    -- Other characters: also for gear you cannot use yourself, which is why this does not need a result.
    if alts then
        local hints, altReason = GA.Alts.Hints(link, Bound(tip))
        if not hints and altReason == "NOT_CACHED" then Schedule(tip, link) end
        for _, hint in ipairs(hints or {}) do
            local al, ar, aR, aG, aB = TT.AltLine(hint)
            if al then tip:AddDoubleLine(al, ar, aR, aG, aB, aR, aG, aB) end
        end
    end
    if mine and result then
        local sl, sr, sR, sG, sB = TT.SharpieLine(link)
        if sl then tip:AddDoubleLine(sl, sr, 0.7, 0.72, 0.78, sR, sG, sB) end
    end
end

function TT.Prepare(tip)
    if not (tip and tip.AddDoubleLine and tip.HookScript) then return false end
    if tip.HasScript and not tip:HasScript("OnTooltipCleared") then return false end
    if not tip.tempusGearClear then
        tip:HookScript("OnTooltipCleared", function(t) t.tempusGearKey = nil end)
        tip.tempusGearClear = true
    end
    return true
end

function TT.HookTooltips()
    if TT.tooltipHooked then return end
    if not (TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType) then return end
    TT.tooltipHooked = true
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tip)
        if TT.Prepare(tip) then pcall(TT.AddTooltip, tip) end
    end)
end

-- Group loot roll frames ---------------------------------------------------------------------------------

local function RollFrames()
    local out, seen = {}, {}
    local container = _G.GroupLootContainer
    if type(container) == "table" and type(container.rollFrames) == "table" then
        for _, f in pairs(container.rollFrames) do
            if type(f) == "table" and not seen[f] then seen[f] = true; out[#out + 1] = f end
        end
    end
    for i = 1, _G.NUM_GROUP_LOOT_FRAMES or 4 do
        local f = _G["GroupLootFrame" .. i]
        if f and not seen[f] then seen[f] = true; out[#out + 1] = f end
    end
    return out
end

local function Label(frame)
    if frame.tempusGearLabel then return frame.tempusGearLabel end
    if not frame.CreateFontString then return nil end
    local fs = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    if T.Style and T.Style.ApplyFont then T.Style.ApplyFont(fs, 12) end
    local anchor = frame.Name or frame
    if frame.Name then fs:SetPoint("LEFT", anchor, "RIGHT", 6, 0) else fs:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -8, -6) end
    frame.tempusGearLabel = fs
    return fs
end

function TT.UpdateRoll(frame)
    if type(frame) ~= "table" then return end
    local fs = frame.tempusGearLabel
    local show = Enabled("loot") and frame.rollID and (not frame.IsShown or frame:IsShown())
    local text, r, g, b
    if show and type(_G.GetLootRollItemLink) == "function" then
        local ok, link = pcall(_G.GetLootRollItemLink, frame.rollID)
        if ok and type(link) == "string" and Readable(link) then
            local result = Score(link, true)    -- an item being rolled for is never the worn copy
            if result and not result.equipped and Num(result.upgradePct) and Judge() then
                text = Judge().PercentText(result.upgradePct)
                r, g, b = Judge().PercentColor(result.upgradePct)
            end
        end
    end
    if not text then
        if fs then fs:SetText(""); fs:Hide() end
        return
    end
    fs = fs or Label(frame)
    if not fs then return end
    fs:SetText(text)
    fs:SetTextColor(r, g, b)
    fs:Show()
end

function TT.Refresh()
    for _, f in ipairs(RollFrames()) do pcall(TT.UpdateRoll, f) end
end

function TT.HookLoot()
    if not TT.lootHooked and type(_G.GroupLootContainer_Update) == "function" and type(_G.hooksecurefunc) == "function" then
        TT.lootHooked = true
        hooksecurefunc("GroupLootContainer_Update", function() TT.Refresh() end)
    end
    if not TT.events and type(_G.CreateFrame) == "function" then
        local ev = CreateFrame("Frame")
        for _, e in ipairs({ "START_LOOT_ROLL", "GET_ITEM_INFO_RECEIVED" }) do pcall(ev.RegisterEvent, ev, e) end
        ev:SetScript("OnEvent", function(_, event)
            if event == "GET_ITEM_INFO_RECEIVED" then TT.OnItemInfo() else TT.Refresh() end
        end)
        TT.events = ev
    end
end

function TT.Init()
    TT.HookTooltips()
    TT.HookLoot()
    if not TT.callback and GA.Api and GA.Api.RegisterCallback then
        TT.callback = true
        GA.Api.RegisterCallback("SCORES_CHANGED", TT.Refresh)
    end
end
