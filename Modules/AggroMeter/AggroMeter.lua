-- Player and pet threat against the selected enemy.
local _, T = ...
local S = T.Style
local ROW_HEIGHT, ROW_GAP = 19, 3
local LOW, MEDIUM, HIGH = { 0.24, 0.61, 0.38 }, { 0.86, 0.51, 0.15 }, { 0.82, 0.24, 0.21 }
local UNKNOWN = { 0.43, 0.50, 0.59 }
local AMBER_AT, RED_AT = 65, 90
local threatCurve
local AGGRO_COLOR = { 1, 0.81, 0.43 }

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

local function CreateRow(frame, label, y)
    local bar = S.StatusBar(frame)
    bar:SetPoint("TOPLEFT", 0, y)
    bar:SetPoint("TOPRIGHT", 0, y)
    bar:SetHeight(ROW_HEIGHT)
    bar:SetMinMaxValues(0, 100)

    local name = S.Text(bar, 11, { 1, 1, 1 }, "OUTLINE")
    name:SetPoint("LEFT", 6, 0)
    name:SetText(label)
    bar.aggro = S.Text(bar, 11, AGGRO_COLOR, "OUTLINE")
    bar.aggro:SetPoint("CENTER")
    bar.aggro:SetText("Aggro")
    bar.value = S.Text(bar, 11, { 1, 1, 1 }, "OUTLINE")
    bar.value:SetPoint("RIGHT", -6, 0)
    return bar
end

local function DrawRow(bar, percent, tanking)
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

    if T.issecret(tanking) then
        bar.aggro:SetAlpha(0)
        if bar.aggro.SetAlphaFromBoolean then
            pcall(bar.aggro.SetAlphaFromBoolean, bar.aggro, tanking, 1, 0)
        end
    else
        bar.aggro:SetAlpha(tanking and 1 or 0)
    end
end

local function UpdateRow(bar, unit)
    local ok, tanking, status, percent = pcall(UnitDetailedThreatSituation, unit, "target")
    if not ok then
        DrawRow(bar, nil, false)
        return
    end
    if not T.issecret(tanking) and tanking == nil and T.Num(status) then
        tanking = status >= 2
    end
    DrawRow(bar, percent, tanking)
end

local frame
local function Refresh()
    local db = T.db.aggrometer
    if not db.enabled then frame:Hide() return end
    local target = ReadBoolean(UnitCanAttack, "player", "target") == true
        and ReadBoolean(UnitIsPlayer, "target") ~= true
        and ReadBoolean(UnitIsDeadOrGhost, "target") ~= true
    local preview = not T.db.locked and not target and not InCombatLockdown()
    if not (target or preview) then frame:Hide() return end

    local pet = preview or ReadBoolean(UnitExists, "pet") == true
    if target then
        UpdateRow(frame.player, "player")
        if pet then UpdateRow(frame.pet, "pet") end
    else
        DrawRow(frame.player, 62, false)
        DrawRow(frame.pet, 100, true)
    end
    frame.pet:SetShown(pet)
    frame:SetHeight(pet and 2 * ROW_HEIGHT + ROW_GAP or ROW_HEIGHT)
    frame:Show()
end

T:NewModule("aggrometer", {
    label = "Aggro meter",
    desc = "Shows your threat and your pet's threat against your current target.",
    defaults = {
        enabled = false,
        width = 180,
        point = { "CENTER", "UIParent", "CENTER", 260, -135 },
    },
    OnEnable = function()
        local ok, curve = pcall(BuildThreatCurve)
        threatCurve = ok and curve or nil
        frame = CreateFrame("Frame", "TempusAggroMeter", UIParent)
        frame:SetSize(T.db.aggrometer.width, ROW_HEIGHT)
        T.Movers.ApplyPoint(frame, T.db.aggrometer)
        frame.player = CreateRow(frame, "You", 0)
        frame.pet = CreateRow(frame, "Pet", -(ROW_HEIGHT + ROW_GAP))
        local _, class = UnitClass("player")
        T.Movers:Register(frame, {
            label = "Aggro meter",
            page = class == "WARLOCK" and "warlock" or "hunter",
            cfg = function() return T.db.aggrometer end,
            enabled = function() return T.db.aggrometer.enabled end,
        })

        -- Refresh immediately on target or pet changes. While visible, sample periodically
        -- because the scaled percentage also depends on distance.
        local events = CreateFrame("Frame")
        events:RegisterEvent("PLAYER_ENTERING_WORLD")
        events:RegisterEvent("PLAYER_TARGET_CHANGED")
        events:RegisterEvent("PLAYER_REGEN_ENABLED")
        events:RegisterEvent("PLAYER_REGEN_DISABLED")
        events:RegisterUnitEvent("UNIT_PET", "player")
        events:RegisterUnitEvent("UNIT_FACTION", "target")
        events:RegisterUnitEvent("UNIT_FLAGS", "target")
        events:SetScript("OnEvent", T:Wrap("aggrometer.events", Refresh))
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
