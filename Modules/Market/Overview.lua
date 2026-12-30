-- Gear Advisor's Character view: your character with its gear slots around it, like the game's own character
-- window. The slots worth upgrading are numbered, best first, and the slot under the mouse shows how your
-- character's stats would change.
local _, T = ...
local M = T.Market
local S = T.Style
local R = T.GearAdvisor.EquipRules
local O = {}
T.GearAdvisor.Overview = O

local LIST_ROWS = 5         -- upgrades listed beside the character, and numbered in gold on its slots
local STAT_ROWS = 10
local SLOT, STEP = 42, 46
local LEFT_W, RIGHT_X, RIGHT_W, HEIGHT = 450, 464, 346, 460
local RANK_H = 34
local GOLD = { 1, 0.80, 0.32 }
local GREEN, RED, MUTED = "|cff66F27F", "|cffFF6B6B", "|cff8A93A0"

-- Slot number, the game's name for it, ours, and where it sits: the same places as in the character window.
local SLOTS = {
    { 1, "HeadSlot", "Head", "L" }, { 2, "NeckSlot", "Neck", "L" }, { 3, "ShoulderSlot", "Shoulders", "L" },
    { 15, "BackSlot", "Back", "L" }, { 5, "ChestSlot", "Chest", "L" }, { 4, "ShirtSlot", "Shirt", "L" },
    { 19, "TabardSlot", "Tabard", "L" }, { 9, "WristSlot", "Wrists", "L" },
    { 10, "HandsSlot", "Hands", "R" }, { 6, "WaistSlot", "Waist", "R" }, { 7, "LegsSlot", "Legs", "R" },
    { 8, "FeetSlot", "Feet", "R" }, { 11, "Finger0Slot", "Ring", "R" }, { 12, "Finger1Slot", "Ring", "R" },
    { 13, "Trinket0Slot", "Trinket", "R" }, { 14, "Trinket1Slot", "Trinket", "R" },
    { 16, "MainHandSlot", "Main hand", "B" }, { 17, "SecondaryHandSlot", "Off hand", "B" },
    { 18, "RangedSlot", "Ranged", "B" },
}
local LABEL = {}
for _, s in ipairs(SLOTS) do LABEL[s[1]] = s[3] end

local function Num(v) return type(v) == "number" and v == v and not (T.issecret and T.issecret(v)) end
local function Call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, ...)
    if ok and not (T.issecret and T.issecret(v)) then return v end
end

-- Ranking -----------------------------------------------------------------------------------------

-- One upgrade per slot, best first. `list` holds Gear Advisor entries and `sort` says what best means (BIGGEST
-- or VALUE). An item that takes off two pieces claims both slots, so a two-hander and a shield are never both
-- suggested. Returns the picks ({ entry, slot, rank }), the pick by slot, and how many items fit each slot.
function O.Rank(list, sort)
    local sorted, picks, bySlot, fits = {}, {}, {}, {}
    for _, e in ipairs(list) do
        local slots = R.SLOTS[e.loc]
        if slots then
            sorted[#sorted + 1] = e
            for _, slot in ipairs(slots) do fits[slot] = (fits[slot] or 0) + 1 end
        end
    end
    local better = M.Comparator(sort)
    table.sort(sorted, function(a, b)
        -- An item the game gives no stats for is ranked by item level, which does not compare with a score.
        if Num(a.useful) ~= Num(b.useful) then return Num(a.useful) end
        return better(a, b)
    end)
    for _, e in ipairs(sorted) do
        local slot = e.slot or R.SLOTS[e.loc][1]
        local takes, free = e.replaces or { slot }, true
        for _, s in ipairs(takes) do if bySlot[s] then free = false end end
        if free then
            local pick = { entry = e, slot = slot, rank = #picks + 1 }
            picks[#picks + 1] = pick
            for _, s in ipairs(takes) do bySlot[s] = pick end
        end
    end
    return picks, bySlot, fits
end

-- Stats before and after --------------------------------------------------------------------------

local function Stat(index)
    return function()
        local _, v = UnitStat("player", index)
        return v
    end
end
local function Armor()
    local _, v = UnitArmor("player")
    return v
end
local function AttackPower()
    local base, plus, minus = UnitAttackPower("player")
    return base + plus + minus
end
-- The lowest school, as the character window shows it.
local function SpellCrit()
    local low
    for school = 2, 7 do
        local v = GetSpellCritChance(school)
        if not low or v < low then low = v end
    end
    return low
end

-- Key, label, number format, the character's total, and the item stat it is, when it is one. The other keys
-- are StatTips.Effects rows. No total means only the change is shown.
local ROWS = {
    { "health", "Health", "%d", function() return UnitHealthMax("player") end },
    { "mana", "Mana", "%d", function() return UnitPowerMax("player", 0) end },
    { "str", "Strength", "%d", Stat(1), "ITEM_MOD_STRENGTH_SHORT" },
    { "agi", "Agility", "%d", Stat(2), "ITEM_MOD_AGILITY_SHORT" },
    { "sta", "Stamina", "%d", Stat(3), "ITEM_MOD_STAMINA_SHORT" },
    { "int", "Intellect", "%d", Stat(4), "ITEM_MOD_INTELLECT_SHORT" },
    { "spi", "Spirit", "%d", Stat(5), "ITEM_MOD_SPIRIT_SHORT" },
    { "armor", "Armor", "%d", Armor },
    { "dps", "Weapon damage per second", "%.1f", nil, "ITEM_MOD_DAMAGE_PER_SECOND_SHORT" },
    { "ap", "Attack power", "%d", AttackPower },
    { "crit", "Crit chance", "%.2f%%", function() return GetCritChance() end },
    { "spellCrit", "Spell crit chance", "%.2f%%", SpellCrit },
    { "hit", "Hit chance", "%.2f%%" }, { "haste", "Haste", "%.2f%%" }, { "expertise", "Expertise", "%.2f" },
    { "dodge", "Dodge chance", "%.2f%%", function() return GetDodgeChance() end },
    { "parry", "Parry chance", "%.2f%%", function() return GetParryChance() end },
    { "block", "Block chance", "%.2f%%", function() return GetBlockChance() end },
}

-- True while the game keeps the character's stats from addons (in combat).
local function TotalsHidden()
    local _, v = UnitStat("player", 1)
    return not Num(v)
end

local function ItemLink(e)
    if e.link then return e.link end
    local _, link = (C_Item and C_Item.GetItemInfo or GetItemInfo)(e.id)
    return link or ("item:" .. e.id)
end

-- What putting on an entry does to the item stats: the new item's less those of everything it takes off.
local function ItemDelta(e, slot)
    local delta = {}
    local new = T.StatTips.Stats(ItemLink(e))
    if next(new) == nil then return nil end
    for k, v in pairs(new) do if Num(v) then delta[k] = v end end
    for _, s in ipairs(e.replaces or { slot }) do
        for k, v in pairs(T.StatTips.Stats(Call(GetInventoryItemLink, "player", s))) do
            if Num(v) then delta[k] = (delta[k] or 0) - v end
        end
    end
    for k, v in pairs(delta) do if v == 0 then delta[k] = nil end end
    return delta
end

-- The rows for the stat table: { label, now, after, change, better }, all text but the last. With an entry,
-- the stats it changes; without one, the character's totals. Second result: a note for under the table.
function O.StatRows(e, slot)
    local hidden = TotalsHidden()
    local rows = {}
    if not e then
        if hidden then return rows, "The game hides your stats in combat." end
        for _, r in ipairs(ROWS) do
            local now = r[4] and Call(r[4])
            if Num(now) and now > 0 then rows[#rows + 1] = { r[2], r[3]:format(now), "", "" } end
        end
        return rows
    end
    local ST = T.StatTips
    local delta = ItemDelta(e, slot)
    if not delta then return rows, "The game has not loaded this item's stats yet." end
    -- The conversions start from your current stats, so they wait until those can be read.
    local effects, approx = {}, {}
    if not hidden then effects, approx = ST.Effects(delta) end
    local armor = (delta.RESISTANCE0_NAME or 0) + (delta.ITEM_MOD_AGILITY_SHORT or 0) * ST.ARMOR_PER_AGI
    if armor ~= 0 then effects.armor = armor end
    local shown = { RESISTANCE0_NAME = true }
    if not hidden then
        shown.ITEM_MOD_ATTACK_POWER_SHORT = true
        for key, info in pairs(ST.RATINGS) do if effects[info[1]] then shown[key] = true end end
    end
    for _, r in ipairs(ROWS) do
        local change = effects[r[1]]
        if r[5] then
            change = delta[r[5]]
            shown[r[5]] = true
        end
        if Num(change) and math.abs(change) >= 0.005 then
            local about = approx[r[1]] and "~" or ""
            local now = not hidden and r[4] and Call(r[4])
            now = Num(now) and now or nil
            rows[#rows + 1] = { r[2], now and r[3]:format(now) or "", now and about .. r[3]:format(now + change) or "",
                about .. (change > 0 and "+" or "-") .. r[3]:format(math.abs(change)), change > 0 }
        end
    end
    -- Stats with no row of their own are still a change.
    local rest = {}
    for key in pairs(delta) do if not shown[key] and M.StatLabel(key) then rest[#rest + 1] = key end end
    table.sort(rest)
    for _, key in ipairs(rest) do
        local v = delta[key]
        rows[#rows + 1] = { M.StatLabel(key), "", "", (v > 0 and "+" or "-") .. M.AmountText(math.abs(v)), v > 0 }
    end
    return rows, hidden and "The game hides your totals in combat." or "Procs, Use effects and set bonuses are not counted."
end

-- View --------------------------------------------------------------------------------------------

local function Chip(parent, height, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetHeight(height)
    b.bg = S.Tex(b, "BACKGROUND", { GOLD[1], GOLD[2], GOLD[3], 0.24 })
    b.bg:SetAllPoints()
    b.hover = S.Tex(b, "HIGHLIGHT", { GOLD[1], GOLD[2], GOLD[3], 0.16 })
    b.hover:SetAllPoints()
    b.text = S.Text(b, 11, GOLD)
    b.text:SetPoint("CENTER")
    b:SetScript("OnClick", onClick)
    return b
end

local function Fixed(parent, size, color, width, justify)
    local fs = S.Text(parent, size, color)
    fs:SetWidth(width)
    fs:SetJustifyH(justify or "LEFT")
    fs:SetWordWrap(false)
    return fs
end

local function OnEnter(b)
    b.hl:Show()
    if O.pinned or not b.slot then return end
    O.selected, O.looked = b.slot, true
    O.Show()
end
local function OnLeave(b) b.hl:Hide() end

-- A click keeps the slot, so the mouse can cross others on its way to the buttons; another lets go. The
-- character tries on what is kept.
local function OnClick(b)
    if not b.slot then return end
    local link = Call(GetInventoryItemLink, "player", b.slot)
    if b.worn and link and IsModifiedClick and IsModifiedClick("CHATLINK") and ChatEdit_InsertLink then
        ChatEdit_InsertLink(link)
        return
    end
    O.pinned = O.pinned ~= b.slot and b.slot or nil
    O.selected, O.looked = b.slot, true
    O.Show()
    O.Dress()
end

local function BuildSlot(f, def)
    local b = CreateFrame("Button", nil, f)
    b.slot, b.worn = def[1], true
    b:SetSize(SLOT, SLOT)
    b.edge = S.Tex(b, "BACKGROUND")
    b.edge:SetAllPoints()
    b.back = S.Tex(b, "BORDER", { 0.05, 0.05, 0.06, 1 })
    b.back:SetPoint("TOPLEFT", 2, -2)
    b.back:SetPoint("BOTTOMRIGHT", -2, 2)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetPoint("TOPLEFT", 2, -2)
    b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.hl = S.Tex(b, "OVERLAY", { 1, 1, 1, 0.18 })
    b.hl:SetAllPoints()
    b.hl:Hide()
    b.badge = S.Tex(b, "OVERLAY", { GOLD[1], GOLD[2], GOLD[3], 1 }, 2)
    b.badge:SetSize(17, 17)
    b.badge:SetPoint("TOPRIGHT", 0, 0)
    b.number = S.Text(b, 12, { 0.08, 0.06, 0.02 })
    b.number:SetDrawLayer("OVERLAY", 3)
    b.number:SetShadowOffset(0, 0)
    b.number:SetPoint("CENTER", b.badge, "CENTER", 0, 0)
    local info = (C_PaperDollInfo and C_PaperDollInfo.GetInventorySlotInfo) or GetInventorySlotInfo
    if type(info) == "function" then
        local ok, _, texture = pcall(info, def[2])
        b.empty = ok and texture or nil
    end
    b:SetScript("OnEnter", OnEnter)
    b:SetScript("OnLeave", OnLeave)
    b:SetScript("OnClick", OnClick)
    return b
end

-- The character on the game's own backdrop for its race. Drag to turn it.
local function BuildModel(f)
    local host = CreateFrame("Frame", nil, f)
    host:SetPoint("TOPLEFT", SLOT + 14, -14)
    host:SetSize(LEFT_W - 2 * (SLOT + 14), 8 * STEP - 4)
    S.Backdrop(host, { shadow = false })
    local w, h = host:GetWidth(), host:GetHeight()
    -- The four pieces of the character window's backdrop, in its proportions.
    for _, piece in ipairs({ { "BackgroundTopLeft", 0, 0, 212, 245 }, { "BackgroundTopRight", 212, 0, 19, 245 },
        { "BackgroundBotLeft", 0, 245, 212, 128 }, { "BackgroundBotRight", 212, 245, 19, 128 } }) do
        local t = host:CreateTexture(nil, "BORDER")
        t:SetPoint("TOPLEFT", piece[2] / 231 * w, -piece[3] / 373 * h)
        t:SetSize(piece[4] / 231 * w, piece[5] / 373 * h)
        host[piece[1]] = t
    end
    host.BackgroundTopRight:SetTexCoord(0, 0.296875, 0, 1)
    host.BackgroundBotLeft:SetTexCoord(0, 1, 0, 0.5)
    host.BackgroundBotRight:SetTexCoord(0, 0.296875, 0, 0.5)
    host.BackgroundOverlay = S.Tex(host, "ARTWORK", { 0, 0, 0, 1 })
    host.BackgroundOverlay:SetAllPoints()
    host.BackgroundOverlay:SetAlpha(0.4)
    if type(SetPaperDollBackground) == "function" then pcall(SetPaperDollBackground, host, "player") end

    local ok, model = pcall(CreateFrame, "DressUpModel", nil, host)
    if not (ok and model) then model = CreateFrame("PlayerModel", nil, host) end
    model:SetPoint("TOPLEFT", 1, -1)
    model:SetPoint("BOTTOMRIGHT", -1, 1)
    model:EnableMouse(true)
    model.facing = 0
    model:SetScript("OnShow", function() O.worn = nil; O.Dress() end)
    model:SetScript("OnMouseDown", function(m) m.from = GetCursorPosition() end)
    model:SetScript("OnUpdate", function(m)
        if not m.from then return end
        if not IsMouseButtonDown("LeftButton") then m.from = nil return end
        local x = GetCursorPosition()
        m.facing = m.facing + (x - m.from) * 0.01
        m.from = x
        m:SetFacing(m.facing)
    end)
    return model
end

function O.Build(p)
    local f = CreateFrame("Frame", nil, p)
    f:SetPoint("TOPLEFT", 10, -M.BODY_Y)
    f:SetSize(RIGHT_X + RIGHT_W, HEIGHT)
    f.model = BuildModel(f)
    f.slots = {}
    local count = { L = 0, R = 0, B = 0 }
    for i, def in ipairs(SLOTS) do
        local b = BuildSlot(f, def)
        local side, n = def[4], count[def[4]]
        if side == "B" then b:SetPoint("TOPLEFT", LEFT_W / 2 + (n - 1.5) * STEP + 2, -(14 + 8 * STEP + 10))
        else b:SetPoint("TOPLEFT", side == "L" and 4 or LEFT_W - SLOT - 4, -(14 + n * STEP)) end
        count[side] = n + 1
        f.slots[i] = b
    end

    -- Beside it: what to upgrade next, then the slot you are looking at.
    local r = CreateFrame("Frame", nil, f)
    r:SetPoint("TOPLEFT", RIGHT_X, 0)
    r:SetSize(RIGHT_W, HEIGHT)
    r.bg = S.Tex(r, "BACKGROUND", { 1, 1, 1, 0.035 })
    r.bg:SetAllPoints()
    f.right = r
    local W = RIGHT_W - 24
    f.head = S.Text(r, 13, GOLD)
    f.head:SetPoint("LEFT", r, "TOPLEFT", 12, -17)
    f.head:SetText("Upgrade next")
    f.sort = Chip(r, 18, function()
        local db = T.db.market
        db.overviewSort = db.overviewSort == "VALUE" and "BIGGEST" or "VALUE"
        O.Reset()
        M:RefreshUpgrades()
    end)
    f.sort:SetWidth(132)
    f.sort:SetPoint("RIGHT", r, "TOPRIGHT", -12, -17)
    f.sort.text:SetFont(S.FONT, 10, "")
    f.ranks = {}
    for i = 1, LIST_ROWS do
        local b = CreateFrame("Button", nil, r)
        b:SetSize(RIGHT_W - 12, RANK_H)
        b:SetPoint("TOPLEFT", 6, -30 - (i - 1) * RANK_H)
        b.hl = S.Tex(b, "BACKGROUND", { GOLD[1], GOLD[2], GOLD[3], 0.12 }, 1)
        b.hl:SetAllPoints()
        b.hl:Hide()
        b.sel = S.Tex(b, "ARTWORK", { GOLD[1], GOLD[2], GOLD[3], 1 })
        b.sel:SetPoint("TOPLEFT")
        b.sel:SetPoint("BOTTOMLEFT")
        b.sel:SetWidth(3)
        b.number = Fixed(b, 14, GOLD, 16, "CENTER")
        b.number:SetPoint("LEFT", 6, 1)
        b.number:SetText(i)
        b.name = Fixed(b, 12, S.C.text, W - 90)
        b.name:SetPoint("TOPLEFT", 28, -4)
        b.where = Fixed(b, 10, S.C.muted, W - 130)
        b.where:SetPoint("TOPLEFT", 28, -18)
        b.gain = Fixed(b, 12, S.C.text, 62, "RIGHT")
        b.gain:SetPoint("TOPRIGHT", -6, -4)
        b.price = Fixed(b, 10, S.C.text, 110, "RIGHT")
        b.price:SetPoint("TOPRIGHT", -6, -18)
        -- Its size against the biggest one listed.
        b.bar = S.Tex(b, "ARTWORK", { GOLD[1], GOLD[2], GOLD[3], 0.6 })
        b.bar:SetPoint("BOTTOMLEFT", 28, 1)
        b.bar:SetHeight(2)
        b:SetScript("OnEnter", OnEnter)
        b:SetScript("OnLeave", OnLeave)
        b:SetScript("OnClick", OnClick)
        f.ranks[i] = b
    end
    f.none = S.Text(r, 12, S.C.muted)
    f.none:SetPoint("CENTER", r, "TOP", 0, -30 - LIST_ROWS * RANK_H / 2)
    f.none:SetWidth(W - 20)
    f.none:SetJustifyH("CENTER")

    local y = 30 + LIST_ROWS * RANK_H + 6
    f.line = S.Tex(r, "ARTWORK", { 1, 1, 1, 0.1 })
    f.line:SetPoint("TOPLEFT", 12, -y)
    f.line:SetSize(W, 1)
    f.slotName = Fixed(r, 13, GOLD, W - 100)
    f.slotName:SetPoint("TOPLEFT", 12, -y - 7)
    f.slotGain = Fixed(r, 13, S.C.text, 100, "RIGHT")
    f.slotGain:SetPoint("TOPRIGHT", -12, -y - 7)
    f.swap = Fixed(r, 11, S.C.muted, W)
    f.swap:SetPoint("TOPLEFT", 12, -y - 24)
    y = y + 42
    local cols = { { 0, 142, "LEFT" }, { 142, 58, "RIGHT" }, { 200, 62, "RIGHT" }, { 262, W - 262, "RIGHT" } }
    local function Row(at, color)
        local row = {}
        for i, c in ipairs(cols) do
            row[i] = Fixed(r, 11, color, c[2], c[3])
            row[i]:SetPoint("TOPLEFT", 12 + c[1], -at)
        end
        return row
    end
    f.tableHead = Row(y, S.C.muted)
    for i, text in ipairs({ "Your character", "Now", "After", "Change" }) do f.tableHead[i]:SetText(text) end
    f.stats = {}
    for i = 1, STAT_ROWS do f.stats[i] = Row(y + 1 + i * 14, S.C.text) end
    f.note = Fixed(r, 10, S.C.muted, W)
    f.note:SetPoint("BOTTOMLEFT", 12, 38)
    f.act = Chip(r, 24, function()
        local pick = O.bySlot[O.selected]
        if pick then M:ActOn(pick.entry) end
    end)
    f.act:SetPoint("BOTTOMLEFT", 12, 8)
    f.act:SetWidth(W / 2 + 26)
    f.more = Chip(r, 24, function()
        local pick = O.bySlot[O.selected]
        if pick then M:ShowInList(pick.entry) end
    end)
    f.more:SetPoint("BOTTOMRIGHT", -12, 8)
    f.more:SetWidth(W / 2 - 32)
    return f
end

-- Let go of the slot that was kept or looked at.
function O.Reset()
    O.pinned, O.selected, O.looked = nil, nil, nil
    if O.frame then O.Dress() end
end

-- Put your worn gear on the character, and over it the upgrade that is kept. Only when either changed.
function O.Dress()
    local model = O.frame and O.frame.model
    if not (model and model:IsVisible()) then return end
    local links = {}
    for i, def in ipairs(SLOTS) do links[i] = Call(GetInventoryItemLink, "player", def[1]) or "" end
    local pick = O.pinned and O.bySlot[O.pinned]
    local try = pick and ItemLink(pick.entry) or nil
    local worn = table.concat(links, "/")
    if worn == O.worn and try == O.tried then return end
    O.worn, O.tried = worn, try
    model:SetUnit("player")
    model:SetFacing(model.facing)
    if try and model.TryOn then pcall(model.TryOn, model, try) end
end

local function GainText(e)
    local better, text = e.gain or 0, ("%+d ilvl"):format(e.gain or 0)
    if Num(e.pct) then better, text = e.pct, T.GearAdvisor.Judge.PercentText(e.pct)
    elseif Num(e.useful) then better, text = e.useful, ("%+.1f"):format(e.useful) end
    return (better >= 0 and GREEN or RED) .. text .. "|r"
end

local function SetName(fs, e)
    local name, link = (C_Item and C_Item.GetItemInfo or GetItemInfo)(e.id)
    fs:SetText(link or name or e.name or ("item:" .. e.id))
end

-- The slot you are looking at: what it holds, what would replace it and what that does to your stats.
function O.Show()
    local f, slot = O.frame, O.selected
    local pick = slot and O.bySlot[slot]
    local e = pick and pick.entry
    for i, def in ipairs(SLOTS) do
        local b, mine = f.slots[i], O.bySlot[def[1]]
        local on = def[1] == slot or (pick ~= nil and mine == pick)
        if on then b.edge:SetVertexColor(1, 1, 1, 1)
        elseif mine and mine.rank <= LIST_ROWS then b.edge:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 1)
        else
            local quality = Call(GetInventoryItemQuality, "player", def[1])
            if quality then b.edge:SetVertexColor(M.QualityColor(quality)) else b.edge:SetVertexColor(0.3, 0.31, 0.34, 1) end
        end
    end
    for i, b in ipairs(f.ranks) do b.sel:SetShown(pick ~= nil and pick.rank == i) end

    local worn = slot and Call(GetInventoryItemLink, "player", slot)
    f.slotName:SetText(slot and LABEL[slot] or "Your character")
    f.slotGain:SetText(e and GainText(e) or "")
    if e then
        f.swap:SetText((worn or "Empty") .. "  >  " .. ItemLink(e))
    elseif not slot then f.swap:SetText("Hover a slot to see what would change.")
    elseif slot == 4 or slot == 19 then f.swap:SetText(worn or "Empty")
    elseif (O.fits[slot] or 0) > 0 then f.swap:SetText((worn or "Empty") .. "   Best find fits another numbered slot")
    else f.swap:SetText((worn or "Empty") .. "   Nothing better found") end

    local rows, note = O.StatRows(e, slot)
    f.tableHead[3]:SetText(e and "After" or "")
    f.tableHead[4]:SetText(e and "Change" or "")
    for i, cells in ipairs(f.stats) do
        local row = rows[i]
        for k = 1, 3 do cells[k]:SetText(row and row[k] or "") end
        cells[4]:SetText(row and row[4] ~= "" and ((row[5] and GREEN or RED) .. row[4] .. "|r") or "")
    end
    if e and e.note then note = "|cffE8A060" .. e.note .. "|r" end
    if e and #rows > STAT_ROWS then
        local left = #rows - STAT_ROWS
        note = ("%d more %s.  "):format(left, left == 1 and "stat changes" or "stats change") .. (e.note and note or "")
    end
    f.note:SetText(note or "")

    local action = e and M.ActionLabel(e)
    f.act:SetShown(action ~= nil)
    f.act.text:SetText(action or "")
    f.more:SetShown(e ~= nil)
    f.more.text:SetText("See in list")
end

-- Draw the view from the entries Gear Advisor found. `empty` says why there are none.
function O.Refresh(p, list, empty)
    local f = O.frame
    if not f or O.parent ~= p then
        O.parent = p
        f = O.Build(p)
        O.frame = f
    end
    local sort = T.db.market.overviewSort == "VALUE" and "VALUE" or "BIGGEST"
    local picks
    picks, O.bySlot, O.fits = O.Rank(list, sort)
    f:Show()
    f.sort.text:SetText(sort == "VALUE" and "Best value for gold" or "Biggest gain first")
    local top = 0
    for i = 1, LIST_ROWS do
        if picks[i] and Num(picks[i].entry.worth) then top = math.max(top, picks[i].entry.worth) end
    end
    for i, b in ipairs(f.ranks) do
        local pick = picks[i]
        b.slot = pick and pick.slot
        b:SetShown(pick ~= nil)
        if pick then
            local e = pick.entry
            SetName(b.name, e)
            b.name:SetTextColor(M.QualityColor(e.quality))
            b.where:SetText(LABEL[pick.slot])
            b.gain:SetText(GainText(e))
            b.price:SetText(M.SourceText(e, T.db.market.staleDays))
            b.bar:SetWidth(math.max(2, (RIGHT_W - 46) * (top > 0 and Num(e.worth) and e.worth / top or 0)))
        end
    end
    f.none:SetShown(#picks == 0)
    f.none:SetText(empty or "")
    for i, def in ipairs(SLOTS) do
        local b, slot = f.slots[i], def[1]
        local icon = Call(GetInventoryItemTexture, "player", slot)
        b.icon:SetTexture(icon or b.empty)
        b.icon:SetAlpha(icon and 1 or 0.5)
        local pick = O.bySlot[slot]
        local numbered = pick ~= nil and pick.slot == slot and pick.rank <= LIST_ROWS
        b.badge:SetShown(numbered)
        b.number:SetText(numbered and pick.rank or "")
    end
    -- Start on the best upgrade, and follow it while items load until you look at a slot yourself.
    if not O.looked then O.selected = picks[1] and picks[1].slot or nil end
    O.Show()
    O.Dress()
end

function O.Hide()
    if O.frame then O.frame:Hide() end
end
