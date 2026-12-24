-- Tempus UI: hunter traps, tracking and aspects. One small button each; a click opens a row of the spells you
-- know, a click on one casts it and closes the row. Opening and closing run inside Blizzard's secure environment
-- (the buttons are protected), so they keep working in combat; the buttons themselves are only rebuilt out of combat.
local _, T = ...
local H = T.Hunter
local S = T.Style

local bars = {}
H.bars = bars
local ORDER = { "traps", "tracking", "aspects" }
local NAMES = { traps = "TempusHunterTraps", tracking = "TempusHunterTracking", aspects = "TempusHunterAspects" }

-- Runs on the main button: show or hide every spell button it holds a reference to.
local CLOSE = [[
    self:SetAttribute("open", false)
    for i = 1, self:GetAttribute("count") or 0 do
        local b = self:GetFrameRef("b" .. i)
        if b then b:Hide() end
    end
]]
local TOGGLE = [[
    if self:GetAttribute("open") then
        self:RunAttribute("closeflyout")
        return
    end
    self:SetAttribute("open", true)
    for i = 1, self:GetAttribute("count") or 0 do
        local b = self:GetFrameRef("b" .. i)
        if b then b:Show() end
    end
]]
-- Wrapped around each spell button's click: the click goes through, then the row closes. A wrapped handler
-- only runs its "after" snippet when the "before" one returned a message, hence the string.
local BEFORE = [[ return nil, "cast" ]]
local AFTER = [[ if owner:GetAttribute("closeoncast") then owner:RunAttribute("closeflyout") end ]]

local function Cooldown(button)
    local id = button.spellID
    if not id then return end
    local cd = button.cd
    if C_Spell and C_Spell.GetSpellCooldownDuration and cd.SetCooldownFromDurationObject then
        local ok, duration = pcall(C_Spell.GetSpellCooldownDuration, id)
        if ok and duration then pcall(cd.SetCooldownFromDurationObject, cd, duration) else cd:Clear() end
    elseif C_Spell and C_Spell.GetSpellCooldown then
        local ok, info = pcall(C_Spell.GetSpellCooldown, id)
        if ok and type(info) == "table" and T.Num(info.startTime) and T.Num(info.duration) and info.duration > 0 then
            cd:SetCooldown(info.startTime, info.duration)
        else
            cd:Clear()
        end
    end
end

local function Tip(button, text, spellID)
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    local shown = false
    if spellID and GameTooltip.SetSpellByID then shown = pcall(GameTooltip.SetSpellByID, GameTooltip, spellID) end
    if not shown then GameTooltip:SetText(text or "", 1, 1, 1) end
    GameTooltip:Show()
end

local function Icon(button)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints()
    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    S.Backdrop(button, { fill = { 0.03, 0.035, 0.045, 1 } })
    -- A line along the bottom edge marks the spell that is on (your tracking now, the last trap you set).
    button.mark = S.Accent(S.Tex(button, "OVERLAY"), 1)
    button.mark:SetPoint("BOTTOMLEFT", 1, 1)
    button.mark:SetPoint("BOTTOMRIGHT", -1, 1)
    button.mark:SetHeight(2)
    button.mark:Hide()
    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetTexture(S.WHITE)
    highlight:SetVertexColor(1, 1, 1, 0.15)
    highlight:SetAllPoints()
end

local function CreateSpellButton(bar, i)
    local b = CreateFrame("Button", bar.name .. "Spell" .. i, bar.handle, "SecureActionButtonTemplate")
    b:RegisterForClicks("LeftButtonUp")
    b:SetAttribute("useOnKeyDown", false)
    b:SetAttribute("type", "spell")
    b:SetFrameStrata("HIGH")
    Icon(b)
    b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
    b.cd:SetAllPoints()
    if b.cd.SetDrawEdge then b.cd:SetDrawEdge(false) end
    b:SetScript("OnEnter", function(self) Tip(self, self.spellName, self.spellID) end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:HookScript("PostClick", function(self)
        H.db[bar.key].last = self.spellName
        H:UpdateBar(bar.key)
    end)
    b:Hide()
    SecureHandlerWrapScript(b, "OnClick", bar.handle, BEFORE, AFTER)
    return b
end

local function CreateBar(key)
    local bar = { key = key, name = NAMES[key], children = {} }
    local handle = CreateFrame("Button", bar.name, UIParent, "SecureHandlerClickTemplate")
    bar.handle = handle
    handle:RegisterForClicks("LeftButtonUp")
    handle:SetFrameStrata("HIGH")
    handle:SetAttribute("_onclick", TOGGLE)
    handle:SetAttribute("closeflyout", CLOSE)
    handle:SetAttribute("count", 0)
    Icon(handle)
    handle:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(H.GROUPS[key].label, 1, 1, 1)
        GameTooltip:AddLine("Click to open", 0.5, 0.8, 1)
        GameTooltip:Show()
    end)
    handle:SetScript("OnLeave", function() GameTooltip:Hide() end)
    handle:Hide()
    bars[key] = bar
    return bar
end

-- Out of combat: build the buttons for the spells known now. The row stays as open or closed as it was.
function H:BuildBar(key)
    local bar, cfg = bars[key], H.db[key]
    if InCombatLockdown() then
        T:RunOOC(function() H:BuildBar(key) end, "hunter" .. key)
        return
    end
    local entries = cfg.enabled and H.Entries(key, H.ReadSpellbook(), key == "tracking" and cfg.finds) or {}
    bar.entries = entries
    local handle = bar.handle
    if #entries == 0 then
        handle:SetAttribute("count", 0)
        handle:SetAttribute("open", false)
        for _, b in ipairs(bar.children) do b:Hide() end
        handle:Hide()
        return
    end
    handle:SetSize(cfg.size, cfg.size)
    handle:SetAttribute("closeoncast", cfg.closeOnUse and true or false)
    local open = handle:GetAttribute("open") and true or false
    for i, e in ipairs(entries) do
        local b = bar.children[i]
        if not b then
            b = CreateSpellButton(bar, i)
            bar.children[i] = b
        end
        b:SetSize(cfg.size, cfg.size)
        b:ClearAllPoints()
        local x, y = H.Offset(cfg.direction, i, cfg.size, cfg.spacing)
        b:SetPoint("CENTER", handle, "CENTER", x, y)
        b:SetAttribute("spell", e.name)
        b.spellName, b.spellID = e.name, e.id
        b.icon:SetTexture(e.icon)
        handle:SetFrameRef("b" .. i, b)
        b:SetShown(open)
    end
    for i = #entries + 1, #bar.children do bar.children[i]:Hide() end
    handle:SetAttribute("count", #entries)
    handle:Show()
    H:UpdateBar(key)
end

-- Match by localized name so lower ranks work too. Ignore party buffs from other hunters.
local function ActiveAspect(entries)
    local getAura = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    if not getAura then return end
    for i = 1, 80 do
        local ok, aura = pcall(getAura, "player", i, "HELPFUL|PLAYER")
        if not ok or not T.Readable(aura) then break end
        if T.Readable(aura.name) then
            for _, entry in ipairs(entries) do
                if entry.name == aura.name then return entry end
            end
        end
    end
end

-- In combat only update artwork. Fall back to the last selection when auras are hidden.
function H:UpdateBar(key)
    local bar, cfg = bars[key], H.db[key]
    local entries = bar.entries or {}
    if #entries == 0 then return end
    local active
    if key == "aspects" then
        active = ActiveAspect(entries)
    elseif key == "tracking" then
        local now = H.ActiveTracking()
        if now then
            for _, e in ipairs(entries) do
                if (now.name and now.name == e.name) or (not now.name and now.icon and now.icon == e.icon) then active = e break end
            end
        end
    end
    local lastUsed
    for _, e in ipairs(entries) do if e.name == cfg.last then lastUsed = e end end
    local shown = active or lastUsed or entries[1]
    bar.handle.icon:SetTexture(shown.icon)
    for i, e in ipairs(entries) do
        local b = bar.children[i]
        b.mark:SetShown((active and active == e) or (key == "traps" and lastUsed == e) or false)
    end
    if key == "traps" then H:UpdateCooldowns() end
end

-- Trap cooldown swipes. Fires on every cooldown change in the game, so it does nothing else.
function H:UpdateCooldowns()
    local bar = bars.traps
    if not bar or not bar.entries then return end
    for i = 1, #bar.entries do Cooldown(bar.children[i]) end
end

function H:Apply()
    if InCombatLockdown() then
        T:RunOOC(function() H:Apply() end, "hunterapply")
        return
    end
    for _, key in ipairs(ORDER) do
        if bars[key] then
            H:BuildBar(key)
            T.Movers.ApplyPoint(bars[key].handle, H.db[key])
        end
    end
end

function H:EnableBars()
    for _, key in ipairs(ORDER) do
        local bar = CreateBar(key)
        local cfg = H.db[key]
        T.Movers.ApplyPoint(bar.handle, cfg)
        T.Movers:Register(bar.handle, {
            label = H.GROUPS[key].label .. " bar", page = "hunterbars", secure = true,
            cfg = function() return cfg end,
            corner = function() return cfg.point[1] end,
            enabled = function() return cfg.enabled and bar.handle:IsShown() end,
        })
    end
    local f = CreateFrame("Frame")
    for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED", "LEARNED_SPELL_IN_SKILL_LINE", "MINIMAP_UPDATE_TRACKING",
        "SPELL_UPDATE_COOLDOWN" }) do
        pcall(f.RegisterEvent, f, event)
    end
    f:RegisterUnitEvent("UNIT_AURA", "player")
    f:SetScript("OnEvent", T:Wrap("hunter.bars", function(_, event)
        if event == "SPELL_UPDATE_COOLDOWN" then
            H:UpdateCooldowns()
        elseif event == "MINIMAP_UPDATE_TRACKING" then
            H:UpdateBar("tracking")
        elseif event == "UNIT_AURA" then
            H:UpdateBar("aspects")
        else
            for _, key in ipairs(ORDER) do H:BuildBar(key) end
        end
    end))
    H:Apply()
end
