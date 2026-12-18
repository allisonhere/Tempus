-- Professions panel, a page of the Tempus window: every profession at a glance along the top; under it the
-- leveling plan, the guide (the road to the top rank), the recipe book and the shopping list for the one
-- picked. /tempus prof opens the Tempus window on it.
local _, T = ...
local S = T.Style
T.Professions = T.Professions or {}
local Win = {}
T.Professions.Window = Win
local Planner, Scan, Guides = T.Professions.Planner, T.Professions.Scan, T.Professions.Guides

Win.PAGE = "planner"                        -- the settings page the panel fills
local PW, PH = T.UI.FILL_W, T.UI.FILL_H     -- a whole page of the Tempus window
local STRIP_H, HEAD_H, TABS_H, FOOT_H = 44, 90, 34, 36
local LIST_TOP = STRIP_H + HEAD_H + TABS_H
local LIST_H = PH - LIST_TOP - FOOT_H
local LIST_W = PW - 10                      -- the strip on the right is the scroll thumb's
local GROUP_LIMIT = 60                      -- rows per group in the recipe book
local STAGE_LIMIT = 5                       -- recipes per list in a guide stage
local NO_ICON = 134400
local GOLD, GOOD, WARN = { 1, 0.82, 0.3 }, { 0.45, 0.85, 0.5 }, { 1, 0.62, 0.2 }
local DIFF = { [0] = { 1, 0.5, 0.25 }, [1] = { 1, 0.9, 0.2 }, [2] = { 0.3, 0.8, 0.3 }, [3] = { 0.55, 0.55, 0.55 } }
local DIFF_NAME = { [0] = "Orange", [1] = "Yellow", [2] = "Green", [3] = "Gray" }
local TABS = { { "plan", "Plan" }, { "guide", "Guide" }, { "recipes", "Recipes" }, { "shopping", "Shopping" } }

local function DB() return T.db.professions end
local function Tone(tone) return tone == "warn" and WARN or tone == "good" and GOOD or T.accent end
local function Paint(region, c, a) region:SetVertexColor(c[1], c[2], c[3], a or c[4] or 1) end
local function Color(fs, c) fs:SetTextColor(c[1], c[2], c[3]) end

local function Coins(copper)
    if type(copper) ~= "number" then return "|cff8c95a3?|r" end
    copper = math.floor(copper + 0.5)
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    if g > 0 then return ("%d|cffffd100g|r %d|cffc7c7cfs|r"):format(g, s) end
    if s > 0 then return ("%d|cffc7c7cfs|r %d|cffeda55fc|r"):format(s, c) end
    return ("%d|cffeda55fc|r"):format(c)
end
Win.Coins = Coins

local function TextHeight(fs, fallback)
    local h = fs:GetStringHeight()
    return type(h) == "number" and h > 0 and h or fallback
end

local function Icon(parent, size)
    local icon = parent:CreateTexture(nil, "ARTWORK")
    icon:SetSize(size, size)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    return icon
end

-- The level the plan aims for: the saved target when it lies between the skill and the cap, else the cap.
local function Target(m)
    local cap = m.max or Planner.MAX
    local target = DB().target or 0
    if target <= m.skill or target >= cap then return cap end
    return target
end

----------------------------------------------------------------------------------------
-- Tooltips and clicks
----------------------------------------------------------------------------------------
local function InsertLink(link)
    if type(link) ~= "string" then return end
    local insert = (ChatFrameUtil and ChatFrameUtil.InsertLink) or ChatEdit_InsertLink
    if insert then pcall(insert, link) end
end

local function ShiftHeld() return IsShiftKeyDown and IsShiftKeyDown() end

local function RecipeTip(row)
    local recipe = row.recipe
    if not recipe then return end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    local shown = recipe.output and recipe.output.id and pcall(GameTooltip.SetItemByID, GameTooltip, recipe.output.id)
    if not shown then GameTooltip:SetText(recipe.name or "Recipe", 1, 1, 1) end
    GameTooltip:AddLine(" ")
    if recipe.learned == false then
        GameTooltip:AddLine("Not learned" .. (recipe.source and (": " .. recipe.source) or ""), WARN[1], WARN[2], WARN[3], true)
    end
    for _, reagent in ipairs(recipe.reagents or {}) do
        local have = Scan.Have(reagent.id)
        local c = have >= reagent.qty and GOOD or S.C.muted
        GameTooltip:AddDoubleLine(("%d x %s"):format(reagent.qty, Scan.ItemName(reagent.id)), ("you hold %d"):format(have), 0.9, 0.92, 0.95, c[1], c[2], c[3])
    end
    GameTooltip:AddLine(("Stops giving skill-ups at %d."):format(recipe.gray), S.C.muted[1], S.C.muted[2], S.C.muted[3])
    GameTooltip:AddLine("Click: show it in the profession window. Shift-click: link it in chat.", 0.6, 0.65, 0.72, true)
    GameTooltip:Show()
end

local function RecipeClick(row)
    local recipe = row.recipe
    if not recipe then return end
    if ShiftHeld() then InsertLink(Scan.RecipeLink(recipe)) return end
    if not Scan.Open(Win.model and Win.model.name, recipe.id) then
        T:Print("the profession window could not be opened from here (not in combat).")
    end
end

local function ItemTip(row)
    if not row.itemID then return end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    if not pcall(GameTooltip.SetItemByID, GameTooltip, row.itemID) then GameTooltip:SetText(Scan.ItemName(row.itemID), 1, 1, 1) end
    if row.tip then GameTooltip:AddLine(row.tip, 0.6, 0.65, 0.72, true) end
    GameTooltip:Show()
end

local function ItemClick(row)
    if row.itemID and ShiftHeld() then InsertLink(Scan.ItemLink(row.itemID)) end
end

-- Point the Tempus waypoint arrow at a person from a guide.
local function Waypoint(npc)
    local way = Guides.Way(npc)
    if not way then return end
    local WP = T.Waypoints
    if WP and WP.db and T:ModuleEnabled("waypoints") then WP:Command(way)
    else T:Print("turn on the Waypoints module (General > Modules) to be pointed there. %s is at %.1f, %.1f%s.", npc.name, npc.x, npc.y, npc.zone and (" in " .. npc.zone) or "") end
end

local function NpcTip(row)
    local npc = row.npc
    if not npc then return end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:SetText(npc.name, 1, 1, 1)
    if npc.zone then GameTooltip:AddLine(npc.zone, S.C.muted[1], S.C.muted[2], S.C.muted[3]) end
    if npc.note then GameTooltip:AddLine(npc.note, 0.9, 0.92, 0.95, true) end
    GameTooltip:AddLine(Guides.Way(npc) and ("Click: point the waypoint arrow at %.1f, %.1f."):format(npc.x, npc.y) or "No position known for this one.", 0.6, 0.65, 0.72, true)
    GameTooltip:Show()
end

local function Hoverable(row, onEnter, onClick)
    row.hl = S.Tex(row, "BACKGROUND", { 1, 1, 1, 0.05 }, 1)
    row.hl:SetAllPoints()
    row.hl:Hide()
    row:SetScript("OnEnter", function(r) r.hl:Show(); onEnter(r) end)
    row:SetScript("OnLeave", function(r) r.hl:Hide(); GameTooltip:Hide() end)
    row:SetScript("OnClick", onClick)
end

----------------------------------------------------------------------------------------
-- The scrolling list: rows of several kinds, pooled per kind and stacked top to bottom
----------------------------------------------------------------------------------------
local Make, pools = {}, {}
local cursor = 0

local function Begin()
    for _, pool in pairs(pools) do pool.used = 0 end
    cursor = 0
end

local function Take(kind, height, gap)
    local pool = pools[kind]
    if not pool then pool = { used = 0 }; pools[kind] = pool end
    pool.used = pool.used + 1
    local row = pool[pool.used]
    if not row then row = Make[kind](Win.frame.content); pool[pool.used] = row end
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", Win.frame.content, "TOPLEFT", 0, -cursor)
    row:SetSize(LIST_W, height)
    row:Show()
    row.height = height
    cursor = cursor + height + (gap or 4)
    return row
end

-- A row whose height depends on its text: set after the text is in.
local function Grow(row, height)
    cursor = cursor + height - row.height
    row.height = height
    row:SetHeight(height)
end

function Win.Scroll(delta)
    local f = Win.frame
    local max = math.max(0, f.contentH - LIST_H)
    local at = f.scroll:GetVerticalScroll()
    at = math.max(0, math.min(max, (type(at) == "number" and at or 0) - delta * 56))
    f.scroll:SetVerticalScroll(at)
    f.thumb:SetShown(max > 0)
    if max > 0 then
        local size = math.max(24, LIST_H * LIST_H / f.contentH)
        f.thumb:SetHeight(size)
        f.thumb:ClearAllPoints()
        f.thumb:SetPoint("TOPRIGHT", f.scroll, "TOPRIGHT", 0, -(at / max) * (LIST_H - size))
    end
end

local function End()
    for _, pool in pairs(pools) do
        for i = pool.used + 1, #pool do pool[i]:Hide() end
    end
    local f = Win.frame
    f.contentH = math.max(1, cursor)
    f.content:SetHeight(f.contentH)
    if f.resetScroll then f.scroll:SetVerticalScroll(0); f.resetScroll = nil end
    Win.Scroll(0)
end

Make.head = function(parent)
    local row = CreateFrame("Frame", nil, parent)
    row.text = S.Text(row, 11, T.accent)
    row.text:SetPoint("BOTTOMLEFT", 2, 6)
    row.right = S.Text(row, 11, S.C.muted)
    row.right:SetPoint("BOTTOMRIGHT", -2, 6)
    row.right:SetJustifyH("RIGHT")
    row.line = S.Tex(row, "ARTWORK", S.C.line)
    row.line:SetPoint("BOTTOMLEFT", 0, 0)
    row.line:SetPoint("BOTTOMRIGHT", 0, 0)
    row.line:SetHeight(1)
    return row
end

Make.text = function(parent)
    local row = CreateFrame("Frame", nil, parent)
    row.text = S.Text(row, 11, S.C.muted)
    row.text:SetPoint("TOPLEFT", 2, -2)
    row.text:SetWidth(LIST_W - 8)
    row.text:SetWordWrap(true)
    row.text:SetJustifyV("TOP")
    if row.text.SetSpacing then row.text:SetSpacing(3) end
    return row
end

Make.card = function(parent)
    local row = CreateFrame("Frame", nil, parent)
    row.bg = S.Tex(row, "BACKGROUND", S.C.card)
    row.bg:SetAllPoints()
    row.stripe = S.Tex(row, "ARTWORK")
    row.stripe:SetPoint("TOPLEFT", 0, 0)
    row.stripe:SetPoint("BOTTOMLEFT", 0, 0)
    row.stripe:SetWidth(3)
    row.title = S.Text(row, 12)
    row.title:SetPoint("TOPLEFT", 14, -8)
    row.text = S.Text(row, 11, S.C.muted)
    row.text:SetPoint("TOPLEFT", 14, -26)
    row.text:SetWordWrap(true)
    row.text:SetJustifyV("TOP")
    row.button = T.UI.FlatButton(row, "", 112, 22, function() if row.onAction then row.onAction() end end)
    row.button:SetPoint("RIGHT", -10, 0)
    return row
end

Make.step = function(parent)
    local row = CreateFrame("Button", nil, parent)
    row.bg = S.Tex(row, "BACKGROUND", S.C.card)
    row.bg:SetAllPoints()
    row.num = S.Text(row, 11, S.C.muted)
    row.num:SetPoint("LEFT", 6, 2)
    row.num:SetWidth(18)
    row.num:SetJustifyH("CENTER")
    row.icon = Icon(row, 30)
    row.icon:SetPoint("LEFT", 28, 2)
    row.cost = S.Text(row, 12)
    row.cost:SetPoint("TOPRIGHT", -10, -8)
    row.cost:SetJustifyH("RIGHT")
    row.range = S.Text(row, 11, S.C.muted)
    row.range:SetPoint("TOPRIGHT", -104, -9)
    row.range:SetJustifyH("RIGHT")
    row.crafts = S.Text(row, 13)
    row.crafts:SetPoint("TOPRIGHT", -196, -7)
    row.crafts:SetJustifyH("RIGHT")
    row.name = S.Text(row, 12)
    row.name:SetPoint("TOPLEFT", 66, -8)
    row.name:SetPoint("TOPRIGHT", -250, -8)
    row.name:SetWordWrap(false)
    row.sub = S.Text(row, 10, S.C.muted)
    row.sub:SetPoint("TOPLEFT", 66, -27)
    row.sub:SetPoint("TOPRIGHT", -10, -27)
    row.sub:SetWordWrap(false)
    -- Where this step sits on the way from the plan's start to its end.
    row.track = S.Tex(row, "ARTWORK", { 1, 1, 1, 0.05 })
    row.track:SetPoint("BOTTOMLEFT", 0, 0)
    row.track:SetPoint("BOTTOMRIGHT", 0, 0)
    row.track:SetHeight(3)
    row.span = S.Tex(row, "OVERLAY")
    row.span:SetHeight(3)
    Hoverable(row, RecipeTip, RecipeClick)
    return row
end

Make.recipe = function(parent)
    local row = CreateFrame("Button", nil, parent)
    row.icon = Icon(row, 20)
    row.icon:SetPoint("LEFT", 4, 0)
    row.name = S.Text(row, 12)
    row.name:SetPoint("LEFT", 32, 0)
    row.name:SetWidth(250)
    row.name:SetWordWrap(false)
    row.mid = S.Text(row, 11, S.C.muted)
    row.mid:SetPoint("LEFT", 292, 0)
    row.mid:SetWidth(124)
    row.mid:SetWordWrap(false)
    row.right = S.Text(row, 11, S.C.muted)
    row.right:SetPoint("RIGHT", -8, 0)
    row.right:SetWidth(LIST_W - 292 - 124 - 12)
    row.right:SetJustifyH("RIGHT")
    row.right:SetWordWrap(false)
    Hoverable(row, RecipeTip, RecipeClick)
    return row
end

Make.item = function(parent)
    local row = CreateFrame("Button", nil, parent)
    row.icon = Icon(row, 20)
    row.icon:SetPoint("LEFT", 4, 0)
    row.name = S.Text(row, 12)
    row.name:SetPoint("LEFT", 32, 0)
    row.name:SetWidth(300)
    row.name:SetWordWrap(false)
    row.count = S.Text(row, 11)
    row.count:SetPoint("RIGHT", -150, 0)
    row.count:SetJustifyH("RIGHT")
    row.cost = S.Text(row, 11)
    row.cost:SetPoint("RIGHT", -8, 0)
    row.cost:SetJustifyH("RIGHT")
    Hoverable(row, ItemTip, ItemClick)
    return row
end

Make.stage = function(parent)
    local row = CreateFrame("Frame", nil, parent)
    row.bg = S.Tex(row, "BACKGROUND", S.C.card)
    row.bg:SetAllPoints()
    row.stripe = S.Tex(row, "ARTWORK")
    row.stripe:SetPoint("TOPLEFT", 0, 0)
    row.stripe:SetPoint("BOTTOMLEFT", 0, 0)
    row.stripe:SetWidth(3)
    row.name = S.Text(row, 14)
    row.name:SetPoint("TOPLEFT", 14, -9)
    row.range = S.Text(row, 11, S.C.muted)
    row.range:SetPoint("BOTTOMLEFT", row.name, "BOTTOMRIGHT", 10, 1)
    row.badge = S.Text(row, 11)
    row.badge:SetPoint("TOPRIGHT", -12, -11)
    row.badge:SetJustifyH("RIGHT")
    row.bar = S.StatusBar(row)
    row.bar:SetPoint("BOTTOMLEFT", 14, 10)
    row.bar:SetPoint("BOTTOMRIGHT", -12, 10)
    row.bar:SetHeight(6)
    return row
end

-- A step of a written guide: its skill range on the left, what to do on the right.
Make.gstep = function(parent)
    local row = CreateFrame("Frame", nil, parent)
    row.bg = S.Tex(row, "BACKGROUND", S.C.card)
    row.bg:SetAllPoints()
    row.stripe = S.Accent(S.Tex(row, "ARTWORK"), 1)
    row.stripe:SetPoint("TOPLEFT", 0, 0)
    row.stripe:SetPoint("BOTTOMLEFT", 0, 0)
    row.stripe:SetWidth(3)
    row.range = S.Text(row, 12)
    row.range:SetPoint("TOPLEFT", 12, -8)
    row.here = S.Text(row, 10, T.accent)
    row.here:SetPoint("TOPLEFT", 12, -25)
    row.here:SetText("you are here")
    row.text = S.Text(row, 11)
    row.text:SetPoint("TOPLEFT", 96, -8)
    row.text:SetWidth(LIST_W - 108)
    row.text:SetWordWrap(true)
    row.text:SetJustifyV("TOP")
    if row.text.SetSpacing then row.text:SetSpacing(3) end
    return row
end

Make.npc = function(parent)
    local row = CreateFrame("Button", nil, parent)
    row.name = S.Text(row, 11)
    row.name:SetPoint("LEFT", 96, 0)
    row.name:SetWidth(200)
    row.name:SetWordWrap(false)
    row.zone = S.Text(row, 11, S.C.muted)
    row.zone:SetPoint("LEFT", 300, 0)
    row.zone:SetWidth(220)
    row.zone:SetWordWrap(false)
    row.way = S.Text(row, 10, T.accent)
    row.way:SetPoint("RIGHT", -8, 0)
    row.way:SetJustifyH("RIGHT")
    row.way:SetText("set waypoint")
    Hoverable(row, NpcTip, function(r) if r.npc then Waypoint(r.npc) end end)
    return row
end

Make.link = function(parent)
    local row = CreateFrame("Frame", nil, parent)
    row.box = T.UI.StyledEditBox(row, 470, 22)
    row.box:SetPoint("LEFT", 2, 0)
    row.box:SetFont(S.FONT, 11, "")
    row.hint = S.Text(row, 10, S.C.muted)
    row.hint:SetPoint("LEFT", row.box, "RIGHT", 10, 0)
    row.hint:SetText("Click it, then Ctrl+C")
    -- A box to copy from, not to type in: it always holds the link.
    row.box:SetScript("OnTextChanged", function(box, user)
        if user and row.url then box:SetText(row.url); box:HighlightText() end
    end)
    row.box:HookScript("OnEditFocusGained", function(box) box:HighlightText() end)
    row.box:SetScript("OnMouseUp", function(box) box:SetFocus(); box:HighlightText() end)
    return row
end

local function Head(text, right)
    local row = Take("head", 28, 6)
    row.text:SetText(text:upper())
    row.right:SetText(right or "")
end

local function Text(text, color)
    local row = Take("text", 18, 6)
    Color(row.text, color or S.C.muted)
    row.text:SetText(text)
    local _, lines = text:gsub("\n", "\n")
    Grow(row, TextHeight(row.text, 14 * (lines + 1)) + 4)
end

local function Card(tone, title, text, label, onAction)
    local row = Take("card", 52, 6)
    Paint(row.stripe, Tone(tone))
    Color(row.title, tone == "info" and S.C.text or Tone(tone))
    row.title:SetText(title)
    row.text:SetWidth(LIST_W - 28 - (label and 126 or 0))
    row.text:SetText(text)
    row.button:SetShown(label ~= nil)
    row.button.text:SetText(label or "")
    row.onAction = onAction
    Grow(row, TextHeight(row.text, 13) + 38)
end

local function RecipeRow(recipe, m)
    local row = Take("recipe", 26, 1)
    row.recipe = recipe
    row.icon:SetTexture(recipe.icon or NO_ICON)
    row.name:SetText(recipe.name or ("recipe " .. recipe.id))
    if recipe.learned == false then
        Color(row.name, S.C.text)
        row.mid:SetText(("skill-ups until %d"):format(recipe.gray))
        row.right:SetText(recipe.source or "not learned")
        Color(row.right, WARN)
    else
        local d = Planner.Difficulty(recipe, m.skill) or Planner.GRAY
        Color(row.name, DIFF[d])
        row.mid:SetText(d == Planner.GRAY and ("gray since %d"):format(recipe.gray) or ("%s, gray at %d"):format(DIFF_NAME[d], recipe.gray))
        local net, _, priced = Planner.CraftCost(recipe, m.priceOf, m.resaleOf)
        row.right:SetText(priced and (Coins(net) .. " a craft") or "price unknown")
        Color(row.right, S.C.muted)
    end
    return row
end

----------------------------------------------------------------------------------------
-- Tabs
----------------------------------------------------------------------------------------
local function OpenGame()
    local m = Win.model
    if m and not Scan.Open(m.name) then
        T:Print("the %s window could not be opened from here. Open it yourself (not in combat) and Tempus reads it.", m.name)
    end
end

-- The reagents of a plan as { id, need, have, missing, price }, and what the missing ones cost.
local function Materials(m)
    local rows, total, short = {}, 0, 0
    for _, reagent in ipairs(m.plan and m.plan.reagents or {}) do
        local have = Scan.Have(reagent.id)
        local missing = math.max(0, reagent.qty - have)
        local price = m.priceOf(reagent.id)
        rows[#rows + 1] = { id = reagent.id, need = reagent.qty, have = have, missing = missing, price = price }
        if missing > 0 then
            short = short + 1
            total = total + (price or 0) * missing
        end
    end
    return rows, total, short
end

local function AddToShopping(m)
    local SH = T.Shopping
    if not (SH and SH.db and T:ModuleEnabled("shopping")) then
        T:Print("turn on the Shopping list module (General > Modules) to send materials to it.")
        return
    end
    local added = 0
    for _, row in ipairs((Materials(m))) do
        if row.missing > 0 and SH:Add(row.id, row.need) then added = added + 1 end
    end
    T:Print("shopping list: %d material%s for %s added.", added, added == 1 and "" or "s", m.name)
end

local function PaintPlan(m)
    local list = Planner.Suggestions({ name = m.name, skill = m.skill, max = m.max, data = m.data, plan = m.plan, have = Scan.Have })
    if #list > 0 then
        Head("Suggestions")
        for _, s in ipairs(list) do
            if s.action == "open" then Card(s.tone, s.title, s.text, "Open window", OpenGame)
            elseif s.action == "shop" then Card(s.tone, s.title, s.text, "Shopping", function() Win.SetTab("shopping") end)
            else Card(s.tone, s.title, s.text) end
        end
    end
    local plan = m.plan
    if not plan then return end
    if #plan.steps == 0 then
        if not plan.stuck then
            Text(m.skill >= (m.max or Planner.MAX) and "Nothing to craft at this rank: you are at its cap." or "Nothing to do: you are already at the level you picked.")
        end
        return
    end
    local crafts = 0
    for _, step in ipairs(plan.steps) do crafts = crafts + step.crafts end
    Head(("Cheapest path, %d to %d"):format(plan.from, plan.reached), ("%s  ·  %d crafts"):format(Coins(plan.cost), crafts))
    local span = math.max(1, plan.to - plan.from)
    for i, step in ipairs(plan.steps) do
        local recipe = step.recipe
        local row = Take("step", 50, 3)
        row.recipe = recipe
        row.num:SetText(i)
        row.icon:SetTexture(recipe.icon or NO_ICON)
        row.name:SetText(recipe.name or ("recipe " .. recipe.id))
        Color(row.name, DIFF[step.difficulty or 0])
        row.crafts:SetText("x" .. step.crafts)
        row.range:SetText(("%d to %d"):format(step.from, step.to))
        row.cost:SetText(step.unpriced and "|cff8c95a3price unknown|r" or Coins(step.cost))
        local needs = {}
        for _, reagent in ipairs(recipe.reagents or {}) do
            local need, have = reagent.qty * step.crafts, Scan.Have(reagent.id)
            needs[#needs + 1] = have >= need and ("|cff73d980%d %s|r"):format(need, Scan.ItemName(reagent.id))
                or ("%d %s |cff5f6b7a(hold %d)|r"):format(need, Scan.ItemName(reagent.id), have)
        end
        row.sub:SetText(#needs > 0 and table.concat(needs, ",  ") or "No materials needed")
        local c = DIFF[step.difficulty or 0]
        Paint(row.span, c, 0.9)
        row.span:ClearAllPoints()
        row.span:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", (step.from - plan.from) / span * LIST_W, 0)
        row.span:SetWidth(math.max(2, (step.to - step.from) / span * LIST_W))
    end
    if plan.note then Text(plan.note, GOLD) end
    Text("An estimate. The game shows a recipe's color now, not the colors ahead, and does not publish skill-up chances, so Tempus uses the usual ones (orange always, yellow about three in four, green about one in four). The plan refreshes each time the profession window opens.")
end

local function NpcRows(list)
    for _, npc in ipairs(list) do
        local row = Take("npc", 22, 1)
        row.npc = npc
        row.name:SetText(npc.name)
        row.zone:SetText(npc.zone or "")
        row.way:SetShown(Guides.Way(npc) ~= nil)
    end
end

-- What a written guide's step says to do, one thing per line.
local function StepText(step, side)
    local lines = {}
    if step.title then lines[#lines + 1] = step.title end
    for _, make in ipairs(Guides.Mine(step.make, side)) do
        local mats = {}
        for _, mat in ipairs(make.mats or {}) do mats[#mats + 1] = (mat.count and (mat.count .. " ") or "") .. mat.name end
        lines[#lines + 1] = (make.alt and "or " or "") .. (make.count and (make.count .. " x ") or "") .. make.name
            .. (#mats > 0 and ("  |cff8c95a3" .. table.concat(mats, ", ") .. "|r") or "")
        if make.note then lines[#lines + 1] = "|cff8c95a3" .. make.note .. "|r" end
    end
    if step.gather then lines[#lines + 1] = "Gather " .. table.concat(step.gather, ", ") end
    for _, place in ipairs(Guides.Side(step.zones, side)) do
        lines[#lines + 1] = (place.best and "|cffffd24c" or "") .. place.zone .. (place.best and "|r" or "")
            .. (place.note and ("  |cff8c95a3" .. place.note .. "|r") or "")
    end
    if step.note then lines[#lines + 1] = "|cff8c95a3" .. step.note .. "|r" end
    return table.concat(lines, "\n"), #lines
end

local function GuideStep(step, m, side)
    local row = Take("gstep", 40, 3)
    local here = step.from <= m.skill and m.skill < step.to
    row.range:SetText(("%d to %d"):format(step.from, step.to))
    Color(row.range, here and T.accent or S.C.muted)
    row.stripe:SetShown(here)
    row.here:SetShown(here)
    local text, lines = StepText(step, side)
    row.text:SetText(text)
    Grow(row, math.max(here and 44 or 30, TextHeight(row.text, 14 * lines) + 16))
    NpcRows(Guides.Mine(step.npcs, side))
end

-- Materials of a written guide against what is held.
local function MaterialRows(items, m)
    for _, item in ipairs(items) do
        local row = Take("item", 24, 1)
        local have = Scan.Have(item.id)
        local missing = math.max(0, item.count - have)
        local price = m.priceOf(item.id)
        row.itemID = item.id
        row.tip = item.vendor and "Sold by vendors. Shift-click: link it in chat." or price and ("About %s each. Shift-click: link it in chat."):format(Coins(price))
            or "No known price. Shift-click: link it in chat."
        row.icon:SetTexture(Scan.ItemIcon(item.id))
        row.name:SetText(item.name)
        row.count:SetText(("%d / %d"):format(math.min(have, item.count), item.count))
        Color(row.count, missing == 0 and GOOD or S.C.text)
        Color(row.name, missing == 0 and GOOD or S.C.text)
        row.cost:SetText(missing == 0 and "|cff73d980ready|r" or item.vendor and "|cff8c95a3vendor|r" or price and Coins(price * missing) or "")
    end
end

-- The parts of a written guide that are not steps: where to learn it, what to buy, and where it came from.
local function PaintGuideBook(guide, m, side)
    local trainers = guide.trainers
    local start = trainers and Guides.Side(trainers.start, side) or {}
    if #start > 0 or (trainers and trainers.note) then
        Head("Where to learn it")
        if trainers.note then Text(trainers.note) end
        for _, place in ipairs(start) do
            Text(place.zone .. (place.note and ("  |cff8c95a3" .. place.note .. "|r") or ""), S.C.text)
            NpcRows(place.npcs or {})
        end
    end
    local headed
    for _, list in ipairs(guide.materials or {}) do
        if list.to > m.skill then
            if not headed then Head("Materials", "you hold / needed"); headed = true end
            Text(("%d to %d"):format(list.from, list.to) .. (list.note and ("  |cff8c95a3" .. list.note .. "|r") or ""), S.C.text)
            MaterialRows(list.items, m)
        end
    end
    local recipes = Guides.Mine(guide.recipes, side)
    if #recipes > 0 then
        Head("Recipes to buy or find")
        for _, recipe in ipairs(recipes) do
            local parts = {}
            if recipe.skill then parts[#parts + 1] = "skill " .. recipe.skill end
            if recipe.cost then parts[#parts + 1] = recipe.cost end
            if recipe.source then parts[#parts + 1] = recipe.source end
            Text(recipe.name .. (#parts > 0 and ("  |cff8c95a3" .. table.concat(parts, "  ·  ") .. "|r") or "")
                .. (recipe.note and ("\n|cff8c95a3" .. recipe.note .. "|r") or ""), S.C.text)
            NpcRows(Guides.Mine(recipe.npcs, side))
        end
    end
    Head("Source")
    Text(("The steps, trainers and amounts come from the WoW Forever %s guide on WoW-Professions.com. Its route maps and the full write-up are on the page."):format(m.name))
    local row = Take("link", 28, 6)
    row.url = guide.url
    row.box:SetText(guide.url)
    row.box:SetCursorPosition(0)
end

local function PaintGuide(m)
    local guide = Guides.For(m.name)
    local side = Guides.Faction()
    Head(("The road to %d"):format(Planner.MAX), ("%d of %d"):format(m.skill, Planner.MAX))
    if guide and guide.notes and #guide.notes > 0 then Text("- " .. table.concat(guide.notes, "\n- ")) end
    -- A step belongs to the rank it starts in, but one that starts in a finished rank and is still going
    -- (70 to 115 at a skill of 90) has to show somewhere: the first unfinished rank takes those too.
    local firstOpen = true
    for _, stage in ipairs(Planner.Guide(m)) do
        local row = Take("stage", 56, 4)
        local done, current = stage.state == "done", stage.state == "current"
        row.name:SetText(stage.name)
        row.range:SetText(("%d to %d"):format(stage.from, stage.to))
        row.bar:SetMinMaxValues(stage.from, stage.to)
        row.bar:SetValue(math.max(stage.from, math.min(stage.to, m.skill)))
        local c = done and GOOD or current and T.accent or S.C.muted
        row.bar:SetStatusBarColor(c[1], c[2], c[3])
        Paint(row.stripe, c)
        Color(row.name, (done or current) and S.C.text or S.C.muted)
        local badge
        if done then badge = "Done"
        elseif current then badge = stage.trained and ("You are here: %d"):format(m.skill) or "Train this rank to go on"
        elseif stage.trained then badge = "Learned"
        elseif stage.canTrain then badge = "Ready to learn " .. Planner.How(stage)
        else badge = ("%s at %d skill"):format(stage.how == "book" and "Book" or stage.how == "quest" and "Quest" or "Trainer", stage.needs) end
        row.badge:SetText(badge)
        Color(row.badge, done and GOOD or (stage.canTrain or (current and not stage.trained)) and GOLD or current and T.accent or S.C.muted)
        if not done then
            -- Learning the rank comes first: when, and from whom.
            if not stage.trained and stage.needs then
                local how = Planner.How(stage)
                Text(stage.canTrain and (stage.how
                        and ("Learn %s %s. It needs %d skill and raises the cap to %d."):format(stage.name, how, stage.needs, stage.to)
                        or ("Visit a %s trainer and learn %s. It needs %d skill and raises the cap to %d."):format(m.name, stage.name, stage.needs, stage.to))
                    or ("Learn %s %s once you reach %d skill."):format(stage.name, how, stage.needs), stage.canTrain and GOLD or S.C.muted)
                for _, rank in ipairs(guide and guide.trainers and guide.trainers.ranks or {}) do
                    if rank.rank == stage.name then
                        if rank.note then Text(rank.note) end
                        NpcRows(Guides.Side(rank, side))
                    end
                end
            end
            if guide then
                for _, step in ipairs(Guides.Mine(Guides.StepsIn(guide, firstOpen and 0 or stage.from, stage.to), side)) do
                    if step.to > m.skill then GuideStep(step, m, side) end
                end
                firstOpen = false
            else
                local lines = {}
                if current and m.plan then
                    for _, step in ipairs(m.plan.steps) do
                        lines[#lines + 1] = ("%d. Craft %s about %d time%s, until %d."):format(#lines + 1, step.recipe.name or "the recipe", step.crafts, step.crafts == 1 and "" or "s", step.to)
                    end
                    if m.plan.stuck then lines[#lines + 1] = ("%d. %s"):format(#lines + 1, m.plan.stuck.reason) end
                elseif current and not m.recipes then
                    lines[#lines + 1] = "Tempus has not read recipes for this profession. Open its window once; a profession with no recipes levels by gathering."
                end
                if #lines > 0 then Text(table.concat(lines, "\n"), S.C.text) end
                for _, group in ipairs({ { stage.known, "Recipes you know that give skill-ups here" }, { stage.learn, "Not learned yet" } }) do
                    local recipes = group[1]
                    if #recipes > 0 then
                        Text(group[2] .. (#recipes > STAGE_LIMIT and (" (%d, the first %d shown; all of them are on the Recipes tab)"):format(#recipes, STAGE_LIMIT) or ""))
                        for n = 1, math.min(STAGE_LIMIT, #recipes) do RecipeRow(recipes[n], m) end
                    end
                end
            end
        end
    end
    if guide then PaintGuideBook(guide, m, side) end
end

local function PaintRecipes(m)
    if not m.recipes then
        Card("info", "Recipes not read yet", ("Open the %s window once and Tempus lists every recipe here: what gives skill-ups, what each craft costs and where the ones you have not learned come from."):format(m.name), "Open window", OpenGame)
        return
    end
    local now, learn, gray = {}, {}, {}
    for _, recipe in ipairs(m.recipes) do
        if recipe.learned == false then
            if recipe.gray > m.skill then learn[#learn + 1] = recipe else gray[#gray + 1] = recipe end
        elseif (Planner.Difficulty(recipe, m.skill) or Planner.GRAY) == Planner.GRAY then
            gray[#gray + 1] = recipe
        else
            now[#now + 1] = recipe
        end
    end
    -- Cheapest skill point first; a recipe with a missing price last.
    local score = {}
    for _, recipe in ipairs(now) do
        local net, _, priced = Planner.CraftCost(recipe, m.priceOf, m.resaleOf)
        score[recipe] = net / Planner.Chance(recipe, m.skill) + (priced and 0 or 1e12)
    end
    table.sort(now, function(a, b)
        if score[a] ~= score[b] then return score[a] < score[b] end
        return tostring(a.name) < tostring(b.name)
    end)
    local function byGray(a, b)
        if a.gray ~= b.gray then return a.gray < b.gray end
        return tostring(a.name) < tostring(b.name)
    end
    table.sort(learn, byGray)
    table.sort(gray, function(a, b) return byGray(b, a) end)
    for _, group in ipairs({ { now, "Gives skill-ups now, cheapest first" }, { learn, "Not learned yet" }, { gray, "Gray" } }) do
        local recipes = group[1]
        if #recipes > 0 then
            Head(group[2], tostring(#recipes))
            for i = 1, math.min(GROUP_LIMIT, #recipes) do RecipeRow(recipes[i], m) end
            if #recipes > GROUP_LIMIT then Text(("and %d more"):format(#recipes - GROUP_LIMIT)) end
        end
    end
end

local function PaintShopping(m)
    local rows, total, short = Materials(m)
    if #rows == 0 then
        Text(m.plan and "Nothing to buy: the plan has no crafts." or ("Open the %s window once so Tempus can read its recipes; the materials for the plan are listed here."):format(m.name))
        return
    end
    if short > 0 then
        Card("info", "Still to buy: " .. Coins(total), ("%d of %d materials are short for %d to %d. Counts include your bank."):format(short, #rows, m.plan.from, m.plan.reached),
            "Add to my list", function() AddToShopping(m) end)
    else
        Card("good", "You hold everything", ("All %d materials for %d to %d are in your bags or bank."):format(#rows, m.plan.from, m.plan.reached))
    end
    Head("Materials", "you hold / needed")
    for _, entry in ipairs(rows) do
        local row = Take("item", 26, 1)
        row.itemID = entry.id
        row.tip = entry.price and ("About %s each. Shift-click: link it in chat."):format(Coins(entry.price)) or "No known price. Shift-click: link it in chat."
        row.icon:SetTexture(Scan.ItemIcon(entry.id))
        row.name:SetText(Scan.ItemName(entry.id))
        row.count:SetText(("%d / %d"):format(math.min(entry.have, entry.need), entry.need))
        Color(row.count, entry.missing == 0 and GOOD or S.C.text)
        Color(row.name, entry.missing == 0 and GOOD or S.C.text)
        row.cost:SetText(entry.missing == 0 and "|cff73d980ready|r" or entry.price and Coins(entry.price * entry.missing) or "|cff8c95a3price unknown|r")
    end
end

local PAINT = { plan = PaintPlan, guide = PaintGuide, recipes = PaintRecipes, shopping = PaintShopping }

----------------------------------------------------------------------------------------
-- The profession strip and the header
----------------------------------------------------------------------------------------
local CHIP_GAP = 6

local function Chip(i)
    local f = Win.frame
    local chip = f.cards[i]
    if chip then return chip end
    chip = CreateFrame("Button", nil, f)
    chip.bg = S.Tex(chip, "BACKGROUND", S.C.card, 4)
    chip.bg:SetAllPoints()
    chip.sel = S.Accent(S.Tex(chip, "ARTWORK"), 1)
    chip.sel:SetPoint("BOTTOMLEFT", 0, 0)
    chip.sel:SetPoint("BOTTOMRIGHT", 0, 0)
    chip.sel:SetHeight(2)
    chip.icon = Icon(chip, 22)
    chip.icon:SetPoint("LEFT", 6, 1)
    chip.name = S.Text(chip, 11)
    chip.name:SetPoint("TOPLEFT", 33, -5)
    chip.name:SetWordWrap(false)
    chip.sub = S.Text(chip, 10, S.C.muted)
    chip.sub:SetPoint("TOPLEFT", 33, -20)
    chip.sub:SetWordWrap(false)
    chip:SetScript("OnClick", function(c) Win.Select(c.profession) end)
    chip:SetScript("OnEnter", function(c)
        if not c.selected then Paint(c.bg, S.C.cardHi) end
        GameTooltip:SetOwner(c, "ANCHOR_BOTTOM")
        GameTooltip:SetText(c.profession or "", 1, 1, 1)
        GameTooltip:AddLine(c.tip or "", S.C.muted[1] + 0.2, S.C.muted[2] + 0.2, S.C.muted[3] + 0.2, true)
        GameTooltip:Show()
    end)
    chip:SetScript("OnLeave", function(c)
        if not c.selected then Paint(c.bg, S.C.card) end
        GameTooltip:Hide()
    end)
    f.cards[i] = chip
    return chip
end

-- One chip per profession, sharing the width of the panel.
local function PaintStrip(list, selected)
    local f = Win.frame
    local width = math.min(150, math.floor((PW - (#list - 1) * CHIP_GAP) / math.max(1, #list)))
    for i, prof in ipairs(list) do
        local chip = Chip(i)
        local cap = prof.max or Planner.MAX
        local rank = Planner.Rank(cap, prof.name)
        local due = Planner.TrainerDue(prof.skill, cap, prof.name)
        local maxed = prof.skill >= Planner.MAX
        chip.profession = prof.name
        chip.selected = prof.name == selected
        chip.tip = ("%s, %d of %d.%s"):format(rank and rank.name or "Skill", prof.skill, cap,
            maxed and " Maxed out." or due and (due.how and (" You can learn %s %s now."):format(due.name, Planner.How(due))
                or (" A trainer can teach you %s now."):format(due.name)) or "")
        chip:ClearAllPoints()
        chip:SetPoint("TOPLEFT", f, "TOPLEFT", (i - 1) * (width + CHIP_GAP), 0)
        chip:SetSize(width, STRIP_H - 8)
        chip.name:SetWidth(width - 37)
        chip.sub:SetWidth(width - 37)
        chip.icon:SetTexture(prof.icon or NO_ICON)
        chip.name:SetText(prof.name)
        chip.sub:SetText(("%d / %d%s"):format(prof.skill, cap, maxed and "  |cff73d980Max|r" or due and "  |cffffd24cTrain|r" or ""))
        chip.sel:SetShown(chip.selected)
        Paint(chip.bg, chip.selected and S.C.cardHi or S.C.card)
        chip:Show()
    end
    for i = #list + 1, #f.cards do f.cards[i]:Hide() end
end

local function X(skill) return math.max(0, math.min(1, skill / Planner.MAX)) * PW end

local function PaintHeader(m)
    local f = Win.frame
    local cap = m.max or Planner.MAX
    local ladder = Planner.Ladder(m.name)
    local rank = Planner.Rank(cap, m.name)
    f.icon:SetTexture(m.icon or NO_ICON)
    f.name:SetText(m.name)
    f.rank:SetText(("%s  ·  %s"):format(rank and rank.name or "Skill",
        m.skill >= Planner.MAX and "maxed" or m.skill >= cap and "at the cap" or ("%d point%s to the cap"):format(cap - m.skill, cap - m.skill == 1 and "" or "s")))
    f.skill:SetText(("%d |cff8c95a3/ %d|r"):format(m.skill, cap))
    local L = f.ladder
    L.cap:SetWidth(math.max(1, X(cap)))
    L.fill:SetWidth(math.max(1, X(m.skill)))
    local target = Target(m)
    local aims = m.plan ~= nil and target > m.skill
    L.target:SetShown(aims)
    if aims then
        L.target:ClearAllPoints()
        L.target:SetPoint("CENTER", L, "LEFT", X(target), 0)
    end
    for i, label in ipairs(L.labels) do
        Color(label, ladder[i] == rank and S.C.text or S.C.muted)
        -- Where the rank can be learned differs by profession (Artisan First Aid needs 225, not 200).
        local notch = L.notches[i]
        if notch then
            notch:ClearAllPoints()
            notch:SetPoint("BOTTOM", L, "TOPLEFT", X(ladder[i].needs), 1)
        end
    end
    local canAim = m.plan ~= nil and m.skill < cap
    f.toValue:SetText(canAim and tostring(target) or "-")
    Color(f.toValue, target >= cap and GOLD or S.C.text)
    local crafts = 0
    for _, step in ipairs(m.plan and m.plan.steps or {}) do crafts = crafts + step.crafts end
    f.summary:SetText(crafts > 0 and ("About %s for %d crafts"):format(Coins(m.plan.cost), crafts) or "")
end

----------------------------------------------------------------------------------------
-- The panel
----------------------------------------------------------------------------------------
local function Nudge(delta)
    local m = Win.model
    if not (m and m.plan) then return end
    local cap = m.max or Planner.MAX
    local target = Target(m) + delta
    DB().target = target >= cap and 0 or math.max(m.skill + 1, target)
    Win.Refresh()
end

local function Build()
    local f = CreateFrame("Frame", nil, UIParent)
    Win.frame = f
    f:SetSize(PW, PH)
    f.cards = {}

    -- Header: the profession, its skill and the rank ladder.
    local top = -(STRIP_H + 4)
    f.icon = Icon(f, 40)
    f.icon:SetPoint("TOPLEFT", 0, top)
    f.name = S.Text(f, 18)
    f.name:SetPoint("TOPLEFT", 50, top - 2)
    f.rank = S.Text(f, 11, S.C.muted)
    f.rank:SetPoint("TOPLEFT", 50, top - 25)
    f.skill = S.Text(f, 20)
    f.skill:SetPoint("TOPRIGHT", 0, top - 1)
    f.skill:SetJustifyH("RIGHT")
    f.summary = S.Text(f, 11)
    f.summary:SetPoint("TOPRIGHT", 0, top - 26)
    f.summary:SetJustifyH("RIGHT")

    local L = CreateFrame("Frame", nil, f)
    f.ladder = L
    L:SetSize(PW, 12)
    L:SetPoint("TOPLEFT", 0, -(STRIP_H + 54))
    L.bg = S.Tex(L, "BACKGROUND", { 1, 1, 1, 0.06 })
    L.bg:SetAllPoints()
    L.cap = S.Accent(S.Tex(L, "BORDER"), 0.25)
    L.cap:SetPoint("TOPLEFT", 0, 0)
    L.cap:SetPoint("BOTTOMLEFT", 0, 0)
    L.fill = S.Accent(S.Tex(L, "ARTWORK"), 1)
    L.fill:SetPoint("TOPLEFT", 0, 0)
    L.fill:SetPoint("BOTTOMLEFT", 0, 0)
    L.target = S.Tex(L, "OVERLAY", GOLD, 2)
    L.target:SetSize(2, 20)
    L.labels, L.notches = {}, {}
    for i, rank in ipairs(Planner.LADDER) do
        local from = i == 1 and 0 or rank.from
        if i > 1 then
            local tick = S.Tex(L, "OVERLAY", { 0, 0, 0, 0.9 }, 1)
            tick:SetSize(1, 12)
            tick:SetPoint("TOPLEFT", X(from), 0)
        end
        if rank.needs then
            local notch = S.Tex(L, "OVERLAY", GOLD, 1)
            notch:SetSize(2, 4)
            notch:SetPoint("BOTTOM", L, "TOPLEFT", X(rank.needs), 1)
            L.notches[i] = notch
        end
        local label = S.Text(L, 10, S.C.muted)
        label:SetPoint("TOP", L, "BOTTOMLEFT", (X(from) + X(rank.to)) / 2, -4)
        label:SetJustifyH("CENTER")
        label:SetText(rank.name)
        L.labels[i] = label
    end
    L:EnableMouse(true)
    T.UI.Tooltip(L, "Rank ladder", "The bright fill is your skill and the pale fill is how far your rank reaches. Each gold notch is the skill at which the next rank can be learned. The gold line is the level the plan aims for.")

    -- One row: the tabs on the left, the level the plan aims for on the right.
    local row = -(STRIP_H + HEAD_H + 2)
    f.tabs = {}
    for i, tab in ipairs(TABS) do
        local b = T.UI.FlatButton(f, tab[2], 88, 24, function() Win.SetTab(tab[1]) end)
        b:SetPoint("TOPLEFT", (i - 1) * 92, row)
        f.tabs[tab[1]] = b
    end
    f.capButton = T.UI.FlatButton(f, "Rank cap", 74, 22, function() DB().target = 0; Win.Refresh() end)
    f.capButton:SetPoint("TOPRIGHT", 0, row - 1)
    T.UI.Tooltip(f.capButton, "Rank cap", "Plan all the way to the cap of your current rank. The plan never goes past it: it tells you when to train the next rank.")
    f.plus = T.UI.FlatButton(f, "+", 22, 22, function() Nudge(5) end)
    f.plus:SetPoint("RIGHT", f.capButton, "LEFT", -8, 0)
    f.toValue = S.Text(f, 13)
    f.toValue:SetPoint("RIGHT", f.plus, "LEFT", 0, 0)
    f.toValue:SetWidth(40)
    f.toValue:SetJustifyH("CENTER")
    f.minus = T.UI.FlatButton(f, "-", 22, 22, function() Nudge(-5) end)
    f.minus:SetPoint("RIGHT", f.toValue, "LEFT", 0, 0)
    f.toLabel = S.Text(f, 11, S.C.muted)
    f.toLabel:SetPoint("RIGHT", f.minus, "LEFT", -8, 0)
    f.toLabel:SetText("Plan to")
    f.tabRule = S.Tex(f, "ARTWORK", S.C.line)
    f.tabRule:SetPoint("TOPLEFT", 0, -(LIST_TOP - 4))
    f.tabRule:SetSize(PW, 1)

    local scroll = CreateFrame("ScrollFrame", nil, f)
    f.scroll = scroll
    scroll:SetPoint("TOPLEFT", 0, -LIST_TOP)
    scroll:SetSize(PW, LIST_H)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(_, delta) Win.Scroll(delta) end)
    f.content = CreateFrame("Frame", nil, scroll)
    f.content:SetSize(LIST_W, 1)
    scroll:SetScrollChild(f.content)
    f.contentH = 1
    f.thumb = S.Tex(f, "OVERLAY", { 1, 1, 1, 0.18 })
    f.thumb:SetWidth(3)

    f.empty = S.Text(f, 13, S.C.muted)
    f.empty:SetPoint("CENTER", f, "CENTER", 0, 0)
    f.empty:SetText("This character has no professions yet. Learn one from a trainer and it appears here.")
    f.empty:Hide()

    f.foot = S.Text(f, 10, S.C.muted)
    f.foot:SetPoint("BOTTOMLEFT", 0, 12)
    f.foot:SetWidth(PW - 250)
    f.foot:SetWordWrap(false)
    f.foot:SetText("Costs: your last auction scan, else about 4x a vendor's buyback.")
    f.openButton = T.UI.FlatButton(f, "Open in game", 112, 24, OpenGame)
    f.openButton:SetPoint("BOTTOMRIGHT", 0, 4)
    T.UI.Tooltip(f.openButton, "Open in game", "Opens the game's own window for this profession. Tempus reads its recipes when it opens.")
    f.copyButton = T.UI.FlatButton(f, "Copy as text", 112, 24, function()
        if Win.model then T.Professions.Module.ShowPlan(Win.model.name, Target(Win.model)) end
    end)
    f.copyButton:SetPoint("RIGHT", f.openButton, "LEFT", -6, 0)
    T.UI.Tooltip(f.copyButton, "Copy as text", "The plan as plain text, to paste somewhere else.")
    f.main = { f.icon, f.name, f.rank, f.skill, L, f.toLabel, f.minus, f.toValue, f.plus, f.capButton, f.summary, f.tabRule,
        scroll, f.foot, f.openButton, f.copyButton }

    -- Counts in the bags and item names arriving change what the rows say.
    for _, event in ipairs({ "BAG_UPDATE_DELAYED", "GET_ITEM_INFO_RECEIVED", "SKILL_LINES_CHANGED" }) do pcall(f.RegisterEvent, f, event) end
    f:SetScript("OnEvent", function(_, event, _, loaded)
        if event ~= "GET_ITEM_INFO_RECEIVED" or loaded then Win.Queue() end       -- an item that failed to load changes nothing
    end)
    -- Coming into view: the game may already be listing a profession's recipes, so read them.
    f:SetScript("OnShow", function() Scan.ScanNow() end)
    -- The settings page redraws its widgets when it is shown and when settings change.
    f.Refresh = function() Win.Refresh() end
    return f
end

-- The panel, made on first use: the Professions page of the Tempus window fills itself with it.
function Win.Panel()
    return Win.frame or Build()
end

-- Redraw soon, once, however many things changed.
function Win.Queue()
    local f = Win.frame
    if not (f and f:IsVisible()) or Win.queued then return end
    Win.queued = true
    local function Go() Win.queued = false; Win.Refresh() end
    if C_Timer and C_Timer.After then C_Timer.After(0.25, Go) else Go() end
end

function Win.Refresh()
    local f = Win.frame
    if not (f and f:IsVisible()) then return end
    local db = DB()
    local list = Scan.Professions()
    local picked
    for _, prof in ipairs(list) do
        if prof.name == db.profession then picked = prof end
    end
    picked = picked or list[1]
    PaintStrip(list, picked and picked.name)
    for _, region in ipairs(f.main) do region:SetShown(picked ~= nil) end
    for _, b in pairs(f.tabs) do b:SetShown(picked ~= nil) end
    f.empty:SetShown(picked == nil)
    if not picked then
        f.thumb:Hide()
        Win.model = nil
        return
    end
    db.profession = picked.name
    local m = Scan.View(picked.name)
    m.plan = Scan.PlanFor(m, Target(m))
    Win.model = m
    local tab = PAINT[db.tab] and db.tab or "plan"
    for key, b in pairs(f.tabs) do b:SetActive(key == tab) end
    PaintHeader(m)
    Begin()
    PAINT[tab](m)
    End()
end

function Win.SetTab(tab)
    DB().tab = tab
    if Win.frame then Win.frame.resetScroll = true end
    Win.Refresh()
end

-- Pick a profession. The level to plan to was set for the one before it, so it goes back to the rank cap.
local function Pick(name)
    local db = DB()
    if db.profession ~= name then db.target = 0 end
    db.profession = name
end

function Win.Select(name)
    Pick(name)
    if Win.frame then Win.frame.resetScroll = true end
    Win.Refresh()
end

-- Open the Tempus window on the Professions page, on a profession and target level when given.
function Win.Open(name, target)
    local db = DB()
    if name then Pick(name) end
    if target then db.target = target end
    if Win.frame then Win.frame.resetScroll = true end
    T.Options:Open(Win.PAGE)
end

-- /tempus prof with nothing after it: close the Tempus window when it is on this page, else open it there.
function Win.Toggle()
    if Win.frame and Win.frame:IsVisible() then T.Options:Toggle() else Win.Open() end
end
