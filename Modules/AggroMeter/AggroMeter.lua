-- Player and pet threat against the selected enemy or the pet's current enemy.
local _, T = ...
local S = T.Style
local ROW_HEIGHT, ROW_GAP, TITLE_HEIGHT = 19, 3, 16
local LOW, MEDIUM, HIGH = { 0.24, 0.61, 0.38 }, { 0.86, 0.51, 0.15 }, { 0.82, 0.24, 0.21 }
local UNKNOWN = { 0.43, 0.50, 0.59 }
local AMBER_AT, RED_AT = 65, 90
local threatCurve

local function BuildThreatCurve()
    if not (C_CurveUtil and C_CurveUtil.CreateColorCurve and Enum and Enum.LuaCurveType
        and Enum.LuaCurveType.Step and CreateColor) then return end
    local curve = C_CurveUtil.CreateColorCurve()
    curve:SetType(Enum.LuaCurveType.Step)
    curve:AddPoint(0, CreateColor(unpack(LOW)))
    curve:AddPoint(AMBER_AT, CreateColor(unpack(MEDIUM)))
    curve:AddPoint(RED_AT, CreateColor(unpack(HIGH)))
    return curve
end

local function ReadBoolean(fn, ...)
    local ok, value = pcall(fn, ...)
    if ok and not T.issecret(value) and type(value) == "boolean" then return value end
end

local function IsEnemy(unit)
    return ReadBoolean(UnitCanAttack, "player", unit) == true
        and ReadBoolean(UnitIsPlayer, unit) ~= true
        and ReadBoolean(UnitIsDeadOrGhost, unit) ~= true
end

local function ReadThreat(unit, enemy)
    local ok, tanking, status, percent = pcall(UnitDetailedThreatSituation, unit, enemy)
    if ok then return tanking, status, percent end
end

local function CreateRow(frame, label, y)
    local bar = S.StatusBar(frame)
    bar:SetPoint("TOPLEFT", 0, y)
    bar:SetPoint("TOPRIGHT", 0, y)
    bar:SetHeight(ROW_HEIGHT)
    bar:SetMinMaxValues(0, 100)

    local name = S.Text(bar, 11, { 1, 1, 1 }, "OUTLINE")
    name:SetPoint("LEFT", 6, 0)
    name:SetText(label)
    bar.aggro = S.Text(bar, 11, { 1, 0.81, 0.43 }, "OUTLINE")
    bar.aggro:SetPoint("CENTER")
    bar.value = S.Text(bar, 11, { 1, 1, 1 }, "OUTLINE")
    bar.value:SetPoint("RIGHT", -6, 0)
    return bar
end

local function DrawRow(bar, percent, tanking, label)
    if T.issecret(percent) then
        -- Native widgets can draw these values without Lua reading the number or color.
        local fillOK = pcall(bar.SetValue, bar, percent)
        local textOK = pcall(bar.value.SetFormattedText, bar.value, "%.0f%%", percent)
        if not fillOK then bar:SetValue(0) end
        if not textOK then bar.value:SetText("—") end
        local colorOK
        if threatCurve then
            local ok, r, g, b = pcall(threatCurve.EvaluateUnpacked, threatCurve, percent)
            if ok then colorOK = pcall(bar.SetStatusBarColor, bar, r, g, b) end
        end
        if not colorOK then bar:SetStatusBarColor(unpack(UNKNOWN)) end
    elseif T.Num(percent) then
        bar:SetValue(percent)
        bar.value:SetFormattedText("%.0f%%", percent)
        bar:SetStatusBarColor(unpack(percent >= RED_AT and HIGH or percent >= AMBER_AT and MEDIUM or LOW))
    else
        bar:SetValue(0)
        bar.value:SetText("—")
        bar:SetStatusBarColor(unpack(UNKNOWN))
    end

    bar.aggro:SetText(label or "Aggro")
    if T.issecret(tanking) then
        bar.aggro:SetAlpha(0)
        if bar.aggro.SetAlphaFromBoolean then
            pcall(bar.aggro.SetAlphaFromBoolean, bar.aggro, tanking, 1, 0)
        end
    else
        bar.aggro:SetAlpha(tanking and 1 or 0)
    end
end

local function DrawThreat(bar, unit, enemy, tanking, status, percent)
    local label
    if not T.issecret(tanking) then
        if tanking == nil and T.Num(status) then tanking = status >= 2 end
        if tanking == nil or (not tanking and not (T.Num(percent) or T.issecret(percent))) then
            -- The mob can already target the pet before a threat percentage is available.
            local ok, targeted = pcall(UnitIsUnit, enemy .. "target", unit)
            if ok then tanking, label = targeted, "Targeted" end
        end
    end
    DrawRow(bar, percent, tanking, label)
end

local frame, petAttacking

local function Refresh()
    if not T.db.aggrometer.enabled then frame:Hide() return end
    local pet = ReadBoolean(UnitExists, "pet") == true
    local enemy = IsEnemy("target") and "target"
    local tanking, status, percent
    if enemy then tanking, status, percent = ReadThreat("player", enemy) end
    local petFighting = pet and (petAttacking or ReadBoolean(UnitAffectingCombat, "pet"))
    -- Follow the pet's pull until you have threat on your own selected enemy.
    if petFighting and not (T.Num(status) or T.issecret(status) or T.Num(percent) or T.issecret(percent))
        and IsEnemy("pettarget") then
        enemy = "pettarget"
        tanking, status, percent = ReadThreat("player", enemy)
    end

    if enemy then
        local ok, name = pcall(UnitName, enemy)
        if not (ok and (T.issecret(name) or T.Str(name)) and pcall(frame.title.SetText, frame.title, name)) then
            frame.title:SetText(enemy == "pettarget" and "Pet target" or "Target")
        end
        DrawThreat(frame.player, "player", enemy, tanking, status, percent)
        if pet then DrawThreat(frame.pet, "pet", enemy, ReadThreat("pet", enemy)) end
    elseif not T.db.locked and not InCombatLockdown() then
        pet = true
        frame.title:SetText("Aggro meter preview")
        DrawRow(frame.player, 75, false)
        DrawRow(frame.pet, 100, true)
    else
        frame:Hide()
        return
    end

    frame.pet:SetShown(pet)
    frame:SetHeight(TITLE_HEIGHT + (pet and 2 * ROW_HEIGHT + ROW_GAP or ROW_HEIGHT))
    frame:Show()
end

local function OnEvent(_, event)
    if event == "PET_ATTACK_START" then
        petAttacking = true
    elseif event == "PET_ATTACK_STOP" or event == "UNIT_PET" or event == "PLAYER_ENTERING_WORLD" then
        petAttacking = false
    end
    Refresh()
end

T:NewModule("aggrometer", {
    label = "Aggro meter",
    desc = "Shows your threat and your pet's threat against the selected enemy or your pet's target.",
    defaults = {
        enabled = false,
        width = 180,
        point = { "CENTER", "UIParent", "CENTER", 260, -135 },
    },
    OnEnable = function()
        local ok, curve = pcall(BuildThreatCurve)
        threatCurve = ok and curve or nil
        frame = CreateFrame("Frame", "TempusAggroMeter", UIParent)
        frame:SetSize(T.db.aggrometer.width, TITLE_HEIGHT + ROW_HEIGHT)
        frame.title = S.Text(frame, 11, { 1, 1, 1 }, "OUTLINE")
        frame.title:SetPoint("TOPLEFT", 4, 0)
        frame.title:SetPoint("TOPRIGHT", -4, 0)
        frame.title:SetWordWrap(false)
        frame.player = CreateRow(frame, "You", -TITLE_HEIGHT)
        frame.pet = CreateRow(frame, "Pet", -(TITLE_HEIGHT + ROW_HEIGHT + ROW_GAP))
        local _, class = UnitClass("player")
        T.Movers:Register(frame, {
            label = "Aggro meter",
            page = class == "WARLOCK" and "warlock" or "hunter",
            cfg = function() return T.db.aggrometer end,
            enabled = function() return T.db.aggrometer.enabled end,
        })

        -- Refresh promptly on pet and target changes. While visible, also sample distance-based threat.
        local events = CreateFrame("Frame")
        events:RegisterEvent("PLAYER_ENTERING_WORLD")
        events:RegisterEvent("PLAYER_TARGET_CHANGED")
        events:RegisterEvent("PLAYER_REGEN_ENABLED")
        events:RegisterEvent("PLAYER_REGEN_DISABLED")
        events:RegisterEvent("PET_ATTACK_START")
        events:RegisterEvent("PET_ATTACK_STOP")
        events:RegisterUnitEvent("UNIT_PET", "player")
        events:RegisterUnitEvent("UNIT_TARGET", "pet", "target")
        events:RegisterUnitEvent("UNIT_FACTION", "target")
        events:RegisterUnitEvent("UNIT_FLAGS", "target", "pet")
        events:SetScript("OnEvent", T:Wrap("aggrometer.events", OnEvent))
        local elapsed = 0
        frame:SetScript("OnUpdate", T:Wrap("aggrometer.update", function(_, delta)
            elapsed = elapsed + delta
            if elapsed < 0.2 then return end
            elapsed = 0
            Refresh()
        end))
    end,
    OnSettings = function()
        frame:SetWidth(T.db.aggrometer.width)
        T.Movers.ApplyPoint(frame, T.db.aggrometer)
        Refresh()
    end,
})
