-- Tempus: records which Blizzard frames, templates and APIs exist on this client, and
-- which values come back secret, into TempusDB.probe. Runs once after login and once in
-- /tempus probe.
local _, T = ...

local issecret = issecretvalue or function() return false end

local FRAMES = {
    -- action bars
    "MainMenuBar", "MainActionBar", "MainMenuBarArtFrame", "MainMenuBarArtFrameBackground", "MainMenuExpBar",
    "ReputationWatchBar", "StatusTrackingBarManager", "MainMenuBarLeftEndCap", "MainMenuBarRightEndCap",
    "ActionButton1", "MultiBarBottomLeft", "MultiBarBottomLeftButton1", "MultiBarBottomRight",
    "MultiBarBottomRightButton1", "MultiBarRight", "MultiBarRightButton1", "MultiBarLeft", "MultiBarLeftButton1",
    "MultiBar5", "MultiBar5Button1", "StanceBar", "StanceBarFrame", "StanceButton1", "PetActionBar",
    "PetActionBarFrame", "PetActionButton1", "PossessBarFrame", "MicroButtonAndBagsBar", "MicroMenu",
    "CharacterMicroButton", "MainMenuBarBackpackButton", "CharacterBag0Slot", "ActionBarUpButton",
    "MainMenuBarPageNumber", "OverrideActionBar", "ExtraActionBarFrame", "EditModeManagerFrame",
    -- unit frames
    "PlayerFrame", "TargetFrame", "TargetFrameToT", "PetFrame", "FocusFrame", "PartyMemberFrame1",
    "PartyFrame", "CompactPartyFrame", "PlayerCastingBarFrame", "CastingBarFrame", "TargetFrameSpellBar",
    "ComboFrame", "RuneFrame", "TotemFrame",
    -- minimap
    "Minimap", "MinimapCluster", "MinimapBorder", "MinimapBorderTop", "MinimapBackdrop", "MinimapZoomIn",
    "MinimapZoomOut", "MinimapZoneText", "MinimapZoneTextButton", "GameTimeFrame", "TimeManagerClockButton",
    "MiniMapTracking", "MiniMapTrackingFrame", "MiniMapMailFrame", "MiniMapWorldMapButton",
    "MinimapToggleButton", "MiniMapBattlefieldFrame", "MiniMapLFGFrame", "LFGMinimapFrame",
    -- windows
    "CharacterFrame", "PaperDollFrame", "SpellBookFrame", "PlayerSpellsFrame", "TalentFrame",
    "PlayerTalentFrame", "ClassTalentFrame", "QuestLogFrame", "QuestFrame", "GossipFrame", "FriendsFrame",
    "MerchantFrame", "MailFrame", "BankFrame", "LootFrame", "GameMenuFrame", "AddonList", "WorldMapFrame",
    "SettingsPanel", "InterfaceOptionsFrame", "VideoOptionsFrame", "TradeFrame", "HonorFrame",
    "ContainerFrame1", "DressUpFrame", "TaxiFrame", "ClassTrainerFrame", "TradeSkillFrame", "CraftFrame",
    "AuctionFrame", "AuctionHouseFrame", "MacroFrame", "InspectFrame", "LFGParentFrame", "PVEFrame",
    "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ChatFrame1", "ChatFrame1Tab", "ChatFrame1EditBox",
    "GeneralDockManager", "UIErrorsFrame", "StaticPopup1", "DurabilityFrame", "BuffFrame", "DebuffFrame",
    "TemporaryEnchantFrame",
}

local TEMPLATES = {     -- template -> frame type it must be created as
    ActionBarButtonTemplate = "CheckButton", ActionButtonTemplate = "CheckButton",
    PetActionButtonTemplate = "CheckButton", StanceButtonTemplate = "CheckButton",
    SecureActionButtonTemplate = "Button", SecureUnitButtonTemplate = "Button",
    UIPanelButtonTemplate = "Button", SecureHandlerStateTemplate = "Frame",
    SecureHandlerEnterLeaveTemplate = "Frame", SecureGroupHeaderTemplate = "Frame",
    SecureAuraHeaderTemplate = "Frame", BackdropTemplate = "Frame", UIPanelScrollFrameTemplate = "ScrollFrame",
}

local APIS = {
    "GetPetHappiness", "C_PetInfo.GetPetHappiness", "UnitHealthPercent", "UnitPowerPercent", "UnitHealthMissing", "UnitCastingDuration", "UnitChannelDuration",
    "UnitCastingInfo", "UnitChannelInfo", "UnitSelectionColor", "UnitInRange", "UnitGetTotalAbsorbs",
    "UnitGetDetailedHealPrediction", "CreateUnitHealPredictionCalculator", "AbbreviateNumbers",
    "RegisterUnitWatch", "RegisterStateDriver", "GetMinimapShape", "IsUsableAction", "GetActionCooldown",
    "IsActionInRange", "ActionHasRange", "GetActionTexture", "GetActionCount", "HasAction",
    "GetBonusBarOffset", "GetActionBarPage", "GetShapeshiftFormInfo", "GetNumShapeshiftForms",
    "GetPlayerMapPosition", "GetNetStats", "GetFramerate", "GetInventoryItemDurability",
    "C_Spell.GetSpellCooldownDuration", "C_Spell.GetSpellCooldown", "C_ActionBar.GetActionCooldown",
    "C_ActionBar.GetActionCooldownDuration", "C_ActionBar.IsUsableAction", "C_Secrets.ShouldAurasBeSecret",
    "C_Secrets.ShouldCooldownsBeSecret", "C_Secrets.ShouldUnitIdentityBeSecret",
    "C_Secrets.ShouldUnitHealthMaxBeSecret", "C_Map.GetBestMapForUnit", "C_Map.GetPlayerMapPosition",
    "C_Container.GetContainerNumFreeSlots", "C_CurveUtil.CreateColorCurve", "C_DurationUtil.CreateDuration",
    "C_StringUtil.TruncateWhenZero", "C_StringUtil.WrapString", "C_EditMode.GetLayouts",
    "CurveConstants.ScaleTo100", "Enum.StatusBarInterpolation", "Enum.StatusBarTimerDirection",
    "C_DamageMeter.GetCombatSessionFromType", "Enum.DamageMeterType", "Enum.DamageMeterSessionType",
}

local function Lookup(path)
    local v = _G
    for part in path:gmatch("[^%.]+") do
        if type(v) ~= "table" then return nil end
        v = v[part]
    end
    return v
end

local function Read(ok, v)
    if not ok then return "ERR " .. tostring(v):sub(1, 80) end
    if issecret(v) then return "SECRET" end
    if v == nil then return "nil" end
    local t = type(v)
    if t == "number" or t == "boolean" or t == "string" then return v end
    return "<" .. t .. ">"
end

-- Every return value, not just the first, so multi-return APIs show which parts are secret.
local function Sample(fn, ...)
    if type(fn) ~= "function" then return "missing" end
    local res = { pcall(fn, ...) }
    if not res[1] then return Read(false, res[2]) end
    local out = {}
    for i = 2, math.max(#res, 2) do
        local r = Read(true, res[i])
        out[#out + 1] = tostring(r)
    end
    return table.concat(out, ", ")
end

-- A returned table's fields, each marked SECRET when hidden (cooldown info tables).
local function Fields(fn, ...)
    if type(fn) ~= "function" then return "missing" end
    local ok, v = pcall(fn, ...)
    if not ok or issecret(v) or type(v) ~= "table" then return Read(ok, v) end
    local out = {}
    for k, x in pairs(v) do
        if not issecret(k) then out[tostring(k)] = tostring(Read(true, x)) end
    end
    return out
end

local function FrameInfo(name)
    local f = _G[name]
    if f == nil then return nil end
    if type(f) ~= "table" or type(f.GetObjectType) ~= "function" then return "<non-frame>" end
    local ok, kind = pcall(f.GetObjectType, f)
    local parent = f.GetParent and f:GetParent()
    local pname = parent and parent.GetName and parent:GetName() or (parent and "<anon>" or "none")
    local shown = f.IsShown and f:IsShown()
    local protected = f.IsProtected and f:IsProtected()
    return ("%s parent=%s shown=%s protected=%s"):format(ok and kind or "?", tostring(pname), tostring(shown), tostring(protected))
end

-- Named globals worth knowing about, found by pattern rather than guessed.
local SCAN = { "^Minimap", "^MiniMap", "ActionBar", "^MultiBar", "MicroButton$", "^MainMenu", "Talent",
    "^QuestLog", "^SpellBook", "^Stance", "^PetAction", "^PlayerSpells", "^Character.*Frame$", "EditMode" }

local function ScanGlobals()
    local found = {}
    for name, v in pairs(_G) do
        if type(name) == "string" and type(v) == "table" and type(v.GetObjectType) == "function" and #name < 48 then
            for _, pat in ipairs(SCAN) do
                if name:find(pat) and not name:find("%d%d") then
                    found[#found + 1] = name
                    break
                end
            end
        end
    end
    table.sort(found)
    while #found > 500 do table.remove(found) end
    return found
end

function T:RunProbe(label)
    TempusDB.probe = TempusDB.probe or {}
    local p = TempusDB.probe
    if label == "idle" or not p.frames then
        p.client = select(4, GetBuildInfo())
        p.version = T.version
        p.frames, p.templates, p.apis = {}, {}, {}
        for _, name in ipairs(FRAMES) do p.frames[name] = FrameInfo(name) or "missing" end
        -- Look templates up instead of instantiating them: a parentless action button
        -- trips Blizzard's own OnLoad code.
        for tmpl in pairs(TEMPLATES) do
            local info = C_XMLUtil and C_XMLUtil.GetTemplateInfo and C_XMLUtil.GetTemplateInfo(tmpl)
            p.templates[tmpl] = info and "ok" or "missing"
        end
        for _, api in ipairs(APIS) do
            local v = Lookup(api)
            p.apis[api] = v == nil and "missing" or type(v)
        end
        p.globals = ScanGlobals()
    end

    -- Secrecy samples, taken both out of and in combat.
    local s = {}
    local slot
    for i = 1, 120 do
        local ok, has = pcall(HasAction, i)
        if ok and has == true then slot = i break end
    end
    s.firstActionSlot = slot or "none"
    if slot then
        s.IsUsableAction = Sample(IsUsableAction, slot)
        s.GetActionCooldown = Sample(GetActionCooldown, slot)
        s.IsActionInRange = Sample(IsActionInRange, slot)
        s.GetActionTexture = Sample(GetActionTexture, slot)
        s.GetActionCount = Sample(GetActionCount, slot)
        if C_ActionBar then
            s.C_ActionBar_GetActionCooldown = Fields(C_ActionBar.GetActionCooldown, slot)
            s.C_ActionBar_GetActionCooldownDuration = Sample(C_ActionBar.GetActionCooldownDuration, slot)
        end
    end
    local curve = CurveConstants and CurveConstants.ScaleTo100
    s.UnitHealth = Sample(UnitHealth, "player")
    s.UnitHealthMax = Sample(UnitHealthMax, "player")
    s.UnitHealthPercent = Sample(UnitHealthPercent, "player", true, curve)
    s.UnitPower = Sample(UnitPower, "player")
    s.UnitPowerMax = Sample(UnitPowerMax, "player")
    s.UnitPowerPercent = Sample(UnitPowerPercent, "player", nil, false, curve)
    s.UnitName = Sample(UnitName, "player")
    s.UnitClass = Sample(UnitClass, "player")
    s.UnitLevel = Sample(UnitLevel, "player")
    s.UnitName_target = Sample(UnitName, "target")
    s.UnitReaction_target = Sample(UnitReaction, "player", "target")
    s.UnitSelectionColor_target = Sample(UnitSelectionColor, "target")
    s.UnitInRange_party1 = Sample(UnitInRange, "party1")
    s.UnitCastingInfo = Sample(UnitCastingInfo, "player")
    s.GetBonusBarOffset = Sample(GetBonusBarOffset)
    s.GetActionBarPage = Sample(GetActionBarPage)
    s.GetShapeshiftForm = Sample(GetShapeshiftForm)
    s.GetMoney = Sample(GetMoney)
    s.GetNetStats = Sample(GetNetStats)
    s.GetFramerate = Sample(GetFramerate)
    s.GetInventoryItemDurability = Sample(GetInventoryItemDurability, 5)
    s.UnitXP = Sample(UnitXP, "player")
    s.GetXPExhaustion = Sample(GetXPExhaustion)
    if C_Map and C_Map.GetBestMapForUnit then
        local ok, map = pcall(C_Map.GetBestMapForUnit, "player")
        s.MapID = Read(ok, map)
        if ok and map and not issecret(map) and C_Map.GetPlayerMapPosition then
            local okp, pos = pcall(C_Map.GetPlayerMapPosition, map, "player")
            s.MapPosition = okp and pos and pos.GetXY and Sample(pos.GetXY, pos) or Read(okp, pos)
        end
    end
    if C_Secrets then
        for _, fn in ipairs({ "ShouldAurasBeSecret", "ShouldCooldownsBeSecret", "ShouldUnitIdentityBeSecret", "ShouldUnitHealthMaxBeSecret" }) do
            s["C_Secrets." .. fn] = Sample(C_Secrets[fn])
        end
    end
    if C_Spell and C_Spell.GetSpellCooldown then
        s.GetSpellCooldown_61304 = Fields(C_Spell.GetSpellCooldown, 61304)   -- the global cooldown
    end
    if C_Spell and C_Spell.GetSpellCooldownDuration then
        s.GetSpellCooldownDuration_6603 = Sample(C_Spell.GetSpellCooldownDuration, 6603)
    end
    -- Damage meter: the current session's fields and its first source's, with secrecy.
    if C_DamageMeter and C_DamageMeter.GetCombatSessionFromType then
        local E = Enum or {}
        local kind = E.DamageMeterType and (E.DamageMeterType.Dps or E.DamageMeterType.DamageDone) or 1
        local cur = E.DamageMeterSessionType and E.DamageMeterSessionType.Current or 1
        local ok, session = pcall(C_DamageMeter.GetCombatSessionFromType, cur, kind)
        if ok and type(session) == "table" and not issecret(session) then
            local fields = {}
            for k, v in pairs(session) do fields[tostring(k)] = tostring(Read(true, v)) end
            s.DamageMeterSession = fields
            local first = type(session.combatSources) == "table" and session.combatSources[1]
            if type(first) == "table" then
                local src = {}
                for k, v in pairs(first) do src[tostring(k)] = tostring(Read(true, v)) end
                s.DamageMeterSource = src
            end
        else
            s.DamageMeterSession = Read(ok, session)
        end
    end
    p[label] = s
    p[label].at = date("%H:%M:%S")
end

-- Runs only on demand now (/tempus probe); the first-run data is already collected.

local function MeterFields(value, depth)
    if issecret(value) or type(value) ~= "table" then return Read(true, value) end
    if depth == 0 then return "<table>" end
    local fields, count = {}, 0
    for key, v in pairs(value) do
        if not issecret(key) and (type(key) == "string" or type(key) == "number") then
            fields[key] = MeterFields(v, depth - 1)
            count = count + 1
            if count >= 30 then break end
        end
    end
    return fields
end

function T.CollectDPSMeter(meter, enums)
    local result = { enums = MeterFields(enums, 2), sessions = {} }
    if not (meter and meter.GetCombatSessionFromType) then return result end
    local sessions = enums and enums.DamageMeterSessionType or { Current = 1, Overall = 0 }
    local types = enums and enums.DamageMeterType or { Dps = 1, DamageDone = 0 }
    for _, sessionName in ipairs({ "Current", "Overall" }) do
        for _, typeName in ipairs({ "Dps", "DamageDone" }) do
            local key = sessionName .. "." .. typeName
            if sessions[sessionName] ~= nil and types[typeName] ~= nil then
                local ok, session = pcall(meter.GetCombatSessionFromType, sessions[sessionName], types[typeName])
                result.sessions[key] = ok and MeterFields(session, 3) or Read(false, session)
            else
                result.sessions[key] = "missing enum"
            end
        end
    end
    return result
end

function T:RunDPSProbe()
    TempusDB.probe = TempusDB.probe or {}
    local source = T.DPSTrack.Source
    local s = { at = date("%H:%M:%S"), available = source.Available() }
    s.combat = Sample(UnitAffectingCombat, "player")
    s.meterAvailable = Sample(C_DamageMeter and C_DamageMeter.IsDamageMeterAvailable)
    s.meterEnabled = Sample(C_CVar and C_CVar.GetCVar, "damageMeterEnabled")
    local ok, live, top, secret = pcall(source.Read)
    s.live, s.top, s.secret = Read(ok, live), Read(ok, top), Read(ok, secret)
    s.meter = T.CollectDPSMeter(C_DamageMeter, {
        DamageMeterSessionType = Enum and Enum.DamageMeterSessionType,
        DamageMeterType = Enum and Enum.DamageMeterType,
    })
    TempusDB.probe.dps = s
    return s
end

local dpsWatcher = CreateFrame("Frame")
dpsWatcher:RegisterEvent("PLAYER_REGEN_DISABLED")
dpsWatcher:SetScript("OnEvent", function()
    if not (TempusDB and TempusDB.probe and TempusDB.probe.dps) then return end
    local samples = {}
    TempusDB.probe.dpsSamples = samples
    for _, delay in ipairs({ 2, 5, 10 }) do
        C_Timer.After(delay, function()
            if TempusDB.probe.dpsSamples ~= samples then return end
            local ok, sample = pcall(T.RunDPSProbe, T)
            samples[#samples + 1] = ok and sample or Read(false, sample)
        end)
    end
end)

----------------------------------------------------------------------------------------
-- API dump (/tempus probe api): every C_* namespace with its function names, every
-- global function and every Enum, for diffing this client against Retail's API docs.
-- Names only; nothing is called. Results land in TempusDB.probe.api.
----------------------------------------------------------------------------------------
local function SortedKeys(t, want)
    local out = {}
    for k, v in pairs(t) do
        if type(k) == "string" and (not want or type(v) == want) then out[#out + 1] = k end
    end
    table.sort(out)
    return out
end

function T.CollectAPI(env)
    local api = { namespaces = {}, globals = {}, enums = {} }
    for name, v in pairs(env) do
        if type(name) == "string" then
            if type(v) == "function" then
                api.globals[#api.globals + 1] = name
            elseif type(v) == "table" and name:find("^C_") then
                local ok, fns = pcall(SortedKeys, v, "function")
                if ok then api.namespaces[name] = fns end
            end
        end
    end
    table.sort(api.globals)
    if type(env.Enum) == "table" then
        for name, values in pairs(env.Enum) do
            if type(name) == "string" and type(values) == "table" then
                local ok, keys = pcall(SortedKeys, values)
                if ok then api.enums[name] = keys end
            end
        end
    end
    return api
end

function T:RunAPIProbe()
    TempusDB.probe = TempusDB.probe or {}
    local api = T.CollectAPI(_G)
    if GetBuildInfo then
        local version, build, _, interface = GetBuildInfo()
        api.build = ("%s.%s %s"):format(tostring(version), tostring(build), tostring(interface))
    end
    api.at = date("%Y-%m-%d %H:%M:%S")
    TempusDB.probe.api = api
    local n = 0
    for _ in pairs(api.namespaces) do n = n + 1 end
    return n, #api.globals
end

----------------------------------------------------------------------------------------
-- Group probe (/tempus probe group): what party/raid frames can read on this client.
-- Samples the first group member out of combat now, and again a few seconds into the
-- next fight. Results land in TempusDB.probe.group.
----------------------------------------------------------------------------------------
local GROUP_TEMPLATES = { SecureGroupHeaderTemplate = true, SecureGroupPetHeaderTemplate = true,
    SecureRaidGroupHeaderTemplate = true, SecurePartyHeaderTemplate = true, SecureUnitButtonTemplate = true,
    PingableUnitFrameTemplate = true }
local GROUP_FRAMES = { "CompactRaidFrameManager", "CompactRaidFrameContainer", "CompactPartyFrame", "PartyFrame",
    "PartyMemberFrame1", "CompactRaidFrame1", "CompactPartyFrameMember1" }
local GROUP_APIS = { "UnitInRange", "CheckInteractDistance", "C_Spell.IsSpellInRange", "IsSpellInRange",
    "UnitGetIncomingHeals", "UnitGetTotalAbsorbs", "UnitGetTotalHealAbsorbs", "CreateUnitHealPredictionCalculator",
    "UnitGroupRolesAssigned", "UnitPhaseReason", "UnitHasIncomingResurrection", "GetReadyCheckStatus",
    "UnitIsGroupLeader", "UnitIsGroupAssistant", "C_ClickBindings", "ClickCastFrames", "C_UnitAuras.GetAuraDataByIndex",
    "AuraUtil.ForEachAura", "C_UnitAuras.GetUnitAuras", "UnitDistanceSquared", "C_PartyInfo.GetMinLevel" }

local function GroupSample(unit)
    local s = { unit = unit, at = date("%H:%M:%S"), combat = InCombatLockdown() }
    local curve = CurveConstants and CurveConstants.ScaleTo100
    s.UnitExists = Sample(UnitExists, unit)
    s.UnitName = Sample(UnitName, unit)
    s.UnitClass = Sample(UnitClass, unit)
    s.UnitHealth = Sample(UnitHealth, unit)
    s.UnitHealthMax = Sample(UnitHealthMax, unit)
    s.UnitHealthPercent = Sample(UnitHealthPercent, unit, true, curve)
    s.UnitPower = Sample(UnitPower, unit)
    s.UnitIsConnected = Sample(UnitIsConnected, unit)
    s.UnitIsDeadOrGhost = Sample(UnitIsDeadOrGhost, unit)
    s.UnitInRange = Sample(UnitInRange, unit)
    s.CheckInteractDistance = Sample(CheckInteractDistance, unit, 4)
    s.UnitDistanceSquared = Sample(UnitDistanceSquared, unit)
    s.UnitGroupRolesAssigned = Sample(UnitGroupRolesAssigned, unit)
    s.UnitGetIncomingHeals = Sample(UnitGetIncomingHeals, unit)
    s.UnitGetTotalAbsorbs = Sample(UnitGetTotalAbsorbs, unit)
    s.UnitThreatSituation = Sample(UnitThreatSituation, unit)
    s.UnitIsUnit_player = Sample(UnitIsUnit, unit, "player")
    s.UnitPhaseReason = Sample(UnitPhaseReason, unit)
    s.GetRaidTargetIndex = Sample(GetRaidTargetIndex, unit)
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, unit, 1, "HARMFUL")
        s.debuff1 = not ok and ("ERR " .. tostring(a):sub(1, 80)) or (a == nil and "none")
            or (issecret(a) and "SECRET table") or ("spellId=" .. tostring(Read(true, a.spellId)) .. " dispel=" .. tostring(Read(true, a.dispelName)))
    end
    -- Range by a spell the player knows: the first helpful spell in the spellbook.
    if C_Spell and C_Spell.IsSpellInRange then
        for _, id in ipairs({ 2050, 2061, 774, 5185, 635, 19750, 331, 8004, 139, 17 }) do
            local okK, known = pcall(IsPlayerSpell or function() end, id)
            if okK and not issecret(known) and known == true then
                s.spellRange = id .. ": " .. tostring(Sample(C_Spell.IsSpellInRange, id, unit))
                break
            end
        end
    end
    if C_Secrets then
        for _, fn in ipairs({ "ShouldAurasBeSecret", "ShouldUnitIdentityBeSecret", "ShouldUnitHealthMaxBeSecret" }) do
            s["C_Secrets." .. fn] = Sample(C_Secrets[fn])
        end
    end
    return s
end

local function GroupUnit()
    if IsInRaid and IsInRaid() then
        for i = 1, 40 do
            local u = "raid" .. i
            if UnitExists(u) and not UnitIsUnit(u, "player") then return u end
        end
    end
    if UnitExists("party1") then return "party1" end
end

function T:RunGroupProbe()
    TempusDB.probe = TempusDB.probe or {}
    local g = { client = select(4, GetBuildInfo()), templates = {}, frames = {}, apis = {} }
    for tmpl in pairs(GROUP_TEMPLATES) do
        local info = C_XMLUtil and C_XMLUtil.GetTemplateInfo and C_XMLUtil.GetTemplateInfo(tmpl)
        g.templates[tmpl] = info and "ok" or "missing"
    end
    for _, name in ipairs(GROUP_FRAMES) do g.frames[name] = FrameInfo(name) or "missing" end
    for _, api in ipairs(GROUP_APIS) do
        local v = Lookup(api)
        g.apis[api] = v == nil and "missing" or type(v)
    end
    local unit = GroupUnit()
    g.idle = unit and GroupSample(unit) or "not in a group"
    TempusDB.probe.group = g
    if not unit then return false end
    -- One combat sample, a few seconds into the next fight.
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_REGEN_DISABLED")
    f:SetScript("OnEvent", function(self)
        self:UnregisterAllEvents()
        C_Timer.After(3, function()
            local u = GroupUnit()
            g.combat = u and GroupSample(u) or "group left"
            T:Print("group probe: combat sample recorded. /reload to save it.")
        end)
    end)
    return true
end

----------------------------------------------------------------------------------------
-- Aura probe (/tempus probe auras): can addons read who cast an aura and how much time a
-- recast would carry over (C_UnitAuras.GetAuraCasterGUID / GetRefreshCarryOverDuration,
-- new in WoW Forever)? Samples the target and the player now, and again a few seconds
-- into the next fight. Results land in TempusDB.probe.auras.
----------------------------------------------------------------------------------------
local AURA_FILTERS = { "HARMFUL|PLAYER", "HARMFUL", "HELPFUL|PLAYER" }

-- Aura IDs come from GetUnitAuraInstanceIDs: GetAuraDataByIndex refuses tainted callers
-- outright while auras are secret, which is most of combat.
local function AuraSample(unit)
    local s = { unit = unit, at = date("%H:%M:%S"), combat = InCombatLockdown(), exists = Sample(UnitExists, unit) }
    local U = C_UnitAuras
    if not (U and U.GetUnitAuraInstanceIDs) then s.error = "no GetUnitAuraInstanceIDs" return s end
    local okMe, me = pcall(UnitGUID, "player")
    for _, filter in ipairs(AURA_FILTERS) do
        local ok, ids = pcall(U.GetUnitAuraInstanceIDs, unit, filter)
        if not ok then
            s[filter] = "ERR " .. tostring(ids):sub(1, 80)
        elseif type(ids) ~= "table" then
            s[filter] = Read(true, ids)
        elseif #ids == 0 then
            s[filter] = "none"
        else
            local list = { count = #ids }
            for i = 1, math.min(#ids, 4) do
                local id = ids[i]
                local e = { auraInstanceID = Read(true, id) }
                local okD, a = pcall(U.GetAuraDataByAuraInstanceID, unit, id)
                if not okD then e.data = "ERR " .. tostring(a):sub(1, 80)
                elseif issecret(a) then e.data = "SECRET table"
                elseif type(a) == "table" then
                    e.spellId, e.sourceUnit = Read(true, a.spellId), Read(true, a.sourceUnit)
                    e.isFromPlayer, e.duration = Read(true, a.isFromPlayerOrPlayerPet), Read(true, a.duration)
                else e.data = Read(true, a) end
                e.casterGUID = Sample(U.GetAuraCasterGUID, unit, id)
                e.carryOver = Sample(U.GetRefreshCarryOverDuration, unit, id)
                e.extended = Sample(U.GetRefreshExtendedDuration, unit, id)
                if okMe and not issecret(me) and U.GetAuraCasterGUID then
                    local okC, guid = pcall(U.GetAuraCasterGUID, unit, id)
                    e.mine = not okC and "ERR" or issecret(guid) and "SECRET" or tostring(guid == me)
                end
                list[i] = e
            end
            s[filter] = list
        end
    end
    if C_Secrets then s.aurasSecret = Sample(C_Secrets.ShouldAurasBeSecret) end
    return s
end

-- Samples 4 seconds into every fight until one finds a debuff on the target. Stays armed
-- across /reload (TempusDB.probe.auras.armed), so nothing has to be typed mid-fight.
local auraWatcher
local function ArmAuraProbe()
    if auraWatcher then return end
    auraWatcher = CreateFrame("Frame")
    auraWatcher:RegisterEvent("PLAYER_REGEN_DISABLED")
    auraWatcher:SetScript("OnEvent", function(self)
        C_Timer.After(4, function()
            local a = TempusDB.probe and TempusDB.probe.auras
            if not (a and a.armed) then self:UnregisterAllEvents() return end
            local sample = { target = AuraSample("target"), player = AuraSample("player") }
            local harmful = sample.target["HARMFUL"]
            -- A refused call is an answer too: auras cannot be read in combat at all.
            if type(harmful) == "table" or (type(harmful) == "string" and harmful:find("^ERR")) then
                a.combat, a.armed = sample, nil
                self:UnregisterAllEvents()
                T:Print("aura probe: combat sample recorded. /reload any time to save it.")
            else
                a.lastTry = sample
                T:Print("aura probe: no debuffs on your target 4s into this fight; trying again next fight.")
            end
        end)
    end)
end

function T:RunAuraProbe()
    TempusDB.probe = TempusDB.probe or {}
    local a = { client = select(4, GetBuildInfo()), apis = {}, armed = true }
    for _, api in ipairs({ "C_UnitAuras.GetAuraCasterGUID", "C_UnitAuras.GetRefreshCarryOverDuration",
        "C_UnitAuras.GetRefreshExtendedDuration", "C_SwingTimer.IsTargetWithinSwingRange" }) do
        local v = Lookup(api)
        a.apis[api] = v == nil and "missing" or type(v)
    end
    a.idle = { target = AuraSample("target"), player = AuraSample("player") }
    TempusDB.probe.auras = a
    ArmAuraProbe()
end

local auraLogin = CreateFrame("Frame")
auraLogin:RegisterEvent("PLAYER_LOGIN")
auraLogin:SetScript("OnEvent", function()
    if TempusDB and TempusDB.probe and TempusDB.probe.auras and TempusDB.probe.auras.armed then ArmAuraProbe() end
end)

----------------------------------------------------------------------------------------
-- Action bar paging and restricted-snippet facts. The "before" snapshot is taken as
-- this file loads, before Tempus moves any button.
----------------------------------------------------------------------------------------
local function ButtonFacts(b)
    if not b then return "missing" end
    local parent = b:GetParent()
    local t = {
        parent = parent and parent:GetName() or "<anon>",
        actionpage = tostring(b:GetAttribute("actionpage")),
        useparent = tostring(b:GetAttribute("useparent-actionpage")),
        type = tostring(b:GetAttribute("type")),
        actionAttr = tostring(b:GetAttribute("action")),
        field_action = tostring(b.action),
        buttonType = tostring(b.buttonType),
        bar = b.bar and b.bar.GetName and b.bar:GetName() or tostring(b.bar),
        id = b:GetID(),
    }
    if parent then
        t.parentActionpage = tostring(parent:GetAttribute("actionpage"))
        local gp = parent:GetParent()
        t.grandparent = gp and gp:GetName() or "<anon>"
        t.grandparentActionpage = gp and tostring(gp:GetAttribute("actionpage")) or "nil"
    end
    return t
end

local function PagingFacts()
    return {
        at = date("%H:%M:%S"),
        button1 = ButtonFacts(_G.ActionButton1),
        mainBarActionpage = MainActionBar and tostring(MainActionBar:GetAttribute("actionpage")) or "missing",
        GetActionBarPage = tostring(GetActionBarPage and GetActionBarPage()),
        GetBonusBarOffset = tostring(GetBonusBarOffset and GetBonusBarOffset()),
        GetShapeshiftForm = tostring(GetShapeshiftForm and GetShapeshiftForm()),
    }
end

local before = PagingFacts()

local SNIPPETS = {
    { "empty", "" },
    { "local", "local x = 1" },
    { "getattr", "local v = self:GetAttribute('x')" },
    { "setattr", "self:SetAttribute('tempus-test', 1)" },
    { "frameref", "local r = self:GetFrameRef('ref')" },
    { "childupdate", "control:ChildUpdate('tempus', 1)" },
    { "concat", "local s = 'a' .. 1" },
}

function T:RunSecureTests()
    local results = {}
    local f = CreateFrame("Frame", "TempusSecureTest", UIParent, "SecureHandlerBaseTemplate")
    f:SetFrameRef("ref", UIParent)
    for _, t in ipairs(SNIPPETS) do
        T.quietErrors = {}
        local ok, err = pcall(SecureHandlerExecute, f, t[2])
        local caught = T.quietErrors[1]
        T.quietErrors = nil
        results[t[1]] = (ok and not caught) and "ok" or ("FAIL " .. tostring(caught or err))
    end
    return results
end

local watcher = CreateFrame("Frame")
watcher:RegisterEvent("PLAYER_LOGIN")
watcher:RegisterEvent("UPDATE_BONUS_ACTIONBAR")
watcher:SetScript("OnEvent", function(_, event)
    -- Developer data only: collected after /tempus probe turned it on, never by default.
    if not (TempusDB and TempusDB.probe and TempusDB.probe.enabled) then return end
    local p = TempusDB.probe
    TempusDB.probe = p
    if event == "PLAYER_LOGIN" then
        p.pagingBefore = before
        if not InCombatLockdown() then
            local ok, res = pcall(T.RunSecureTests, T)
            p.secureTests = ok and res or ("error " .. tostring(res))
        end
    else
        p.pagingBonus = p.pagingBonus or {}
        local facts = PagingFacts()
        p.pagingBonus[facts.GetBonusBarOffset] = facts
    end
end)


----------------------------------------------------------------------------------------
-- /tempus probe new: what this client offers beyond classic (cooldown viewer, damage meter,
-- swing timer). Written to TempusDB.probe.new for reading from SavedVariables.
----------------------------------------------------------------------------------------
local NEW_PATTERNS = { "CooldownViewer", "CooldownManager", "DamageMeter", "Swing", "SwingTimer", "Meter" }

local function Keys(tbl, wantFunctions, limit)
    local out = {}
    for k, v in pairs(tbl) do
        if type(k) == "string" and ((type(v) == "function") == wantFunctions) then out[#out + 1] = k end
    end
    table.sort(out)
    while #out > (limit or 80) do table.remove(out) end
    return table.concat(out, ",")
end

local function Describe(f)
    local d = {}
    local ok, kind = pcall(f.GetObjectType, f)
    d.type = ok and kind or "?"
    if f.IsShown then d.shown = tostring(f:IsShown()) end
    if f.GetSize then
        local okS, w, h = pcall(f.GetSize, f)
        if okS then d.size = tostring(w) .. "x" .. tostring(h) end
    end
    if f.GetNumChildren then
        d.numChildren = f:GetNumChildren()
        local first = (f:GetChildren())
        if first then
            d.firstChildName = first.GetName and first:GetName() or "<anon>"
            d.firstChildKeys = Keys(first, false, 60)
            d.firstChildMethods = Keys(first, true, 40)
        end
    end
    d.keys = Keys(f, false, 80)
    d.methods = Keys(f, true, 60)
    return d
end

function T:RunNewProbe()
    TempusDB.probe = TempusDB.probe or {}
    local r = { frames = {}, apis = {}, namespaces = {} }
    TempusDB.probe.new = r
    for name, v in pairs(_G) do
        if type(name) == "string" and #name < 60 then
            for _, pat in ipairs(NEW_PATTERNS) do
                if name:find(pat) then
                    if type(v) == "table" and type(v.GetObjectType) == "function" then
                        r.frames[name] = Describe(v)
                    elseif type(v) == "table" then
                        r.apis[name] = Keys(v, true, 80)
                    elseif type(v) == "function" then
                        r.apis[name] = "function"
                    end
                    break
                end
            end
            if name:find("^C_") and type(v) == "table" then r.namespaces[#r.namespaces + 1] = name end
        end
    end
    table.sort(r.namespaces)
    r.build = select(4, GetBuildInfo())
    r.at = date("%H:%M:%S")
    return r
end

----------------------------------------------------------------------------------------
-- Chat probe (/tempus probe chat): can an addon read incoming chat on this client?
-- Records the restriction APIs now, then the first few messages of each chat event with
-- which arguments came back secret and whether string work on the text succeeds, plus
-- the situation (combat, instance, group) the message arrived in. Stays armed across
-- /reload; /tempus probe off clears it.
----------------------------------------------------------------------------------------
local CHAT_EVENTS = { "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID",
    "CHAT_MSG_RAID_LEADER", "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", "CHAT_MSG_WHISPER",
    "CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_BN_WHISPER", "CHAT_MSG_BN_WHISPER_INFORM", "CHAT_MSG_CHANNEL", "CHAT_MSG_EMOTE", "CHAT_MSG_SYSTEM", "CHAT_MSG_LOOT",
    "CHAT_MSG_MONSTER_SAY", "CHAT_MSG_MONSTER_YELL", "CHAT_MSG_RAID_BOSS_EMOTE", "CHAT_MSG_COMBAT_XP_GAIN",
    "CHAT_MSG_ADDON" }
local CHAT_PER_EVENT, CHAT_MAX = 3, 120

local function ChatSituation()
    local inInstance, kind = IsInInstance()
    return { combat = InCombatLockdown() and true or false, instance = inInstance and kind or "none",
        group = IsInRaid and IsInRaid() and "raid" or (IsInGroup and IsInGroup() and "party" or "none"),
        encounter = IsEncounterInProgress and IsEncounterInProgress() or false,
        lockdown = C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() or false }
end

-- What can be done with one argument: is it secret, and does ordinary string work succeed.
local function ChatArg(v)
    if issecret(v) then
        local ok = pcall(function() return #v end)
        local okFind = pcall(string.find, v, "a", 1, true)
        local okFmt = pcall(string.format, "%s", v)
        local okConcat = pcall(function() return v .. "x" end)
        return { secret = true, len = ok, find = okFind, format = okFmt, concat = okConcat }
    end
    if v == nil then return "nil" end
    return type(v) == "string" and ("string(" .. #v .. ")") or type(v)
end

local chatWatcher
local function ArmChatProbe()
    if chatWatcher then return end
    chatWatcher = CreateFrame("Frame")
    for _, ev in ipairs(CHAT_EVENTS) do pcall(chatWatcher.RegisterEvent, chatWatcher, ev) end
    chatWatcher:SetScript("OnEvent", function(_, event, text, sender, _, _, _, _, _, _, channelName, _, lineID, guid)
        local c = TempusDB and TempusDB.probe and TempusDB.probe.chat
        if not (c and c.armed) then return end
        c.count = c.count or {}
        c.count[event] = (c.count[event] or 0) + 1
        c.secretCount = c.secretCount or {}
        if issecret(text) then c.secretCount[event] = (c.secretCount[event] or 0) + 1 end
        -- Keep the first few of each event, plus every secret one the first time its situation shows up.
        local sit = ChatSituation()
        local sitKey = event .. "|" .. tostring(sit.combat) .. "|" .. sit.instance .. "|" .. sit.group .. "|" .. tostring(sit.encounter) .. "|" .. tostring(sit.lockdown)
        c.seen = c.seen or {}
        local first = not c.seen[sitKey]
        c.samples = c.samples or {}
        if (first or c.count[event] <= CHAT_PER_EVENT) and #c.samples < CHAT_MAX then
            c.seen[sitKey] = true
            c.samples[#c.samples + 1] = { at = date("%H:%M:%S"), event = event, situation = sit,
                text = ChatArg(text), sender = ChatArg(sender), channel = ChatArg(channelName),
                lineID = ChatArg(lineID), guid = ChatArg(guid) }
        end
    end)
end

function T:RunChatProbe()
    TempusDB.probe = TempusDB.probe or {}
    local c = { client = select(4, GetBuildInfo()), armed = true, apis = {}, started = date("%H:%M:%S") }
    for _, api in ipairs({ "C_ChatInfo.AreOutgoingAddonChatMessagesRestricted", "C_ChatInfo.RegisterAddonMessagePrefix",
        "C_ChatInfo.SendAddonMessage", "C_ChatInfo.GetChannelRuleset", "C_ChatInfo.GetChatLineSenderName",
        "C_ChatInfo.GetColorForChatType", "C_Secrets.ShouldChatMessagesBeSecret", "C_Secrets.GetSecretRestrictions",
        "C_RestrictedActions", "Enum.AddOnRestrictionType", "ChatFrame_AddMessageEventFilter",
        "ChatFrame1.AddMessage", "ChatFrame1.GetNumMessages", "ChatFrame1.GetMessageInfo",
        "C_StringUtil.WrapString", "C_StringUtil.RemoveContiguousSpaces" }) do
        local v = Lookup(api)
        c.apis[api] = v == nil and "missing" or type(v)
    end
    if Enum and Enum.AddOnRestrictionType then
        c.restrictionTypes = {}
        for name, value in pairs(Enum.AddOnRestrictionType) do c.restrictionTypes[name] = value end
        if C_RestrictedActions and C_RestrictedActions.GetAddOnRestrictionState then
            c.restrictionState = {}
            for name, value in pairs(Enum.AddOnRestrictionType) do
                c.restrictionState[name] = Sample(C_RestrictedActions.GetAddOnRestrictionState, value)
            end
        end
    end
    c.outgoingRestricted = Sample(Lookup("C_ChatInfo.AreOutgoingAddonChatMessagesRestricted"))
    c.cvars = {}
    for _, name in ipairs({ "addonChatRestrictionsForced", "addonCombatRestrictionsForced",
        "addonEncounterRestrictionsForced", "addonMapRestrictionsForced", "addonChallengeModeRestrictionsForced",
        "addonPvPMatchRestrictionsForced" }) do
        local ok, v = pcall(GetCVar, name)
        c.cvars[name] = ok and tostring(v) or "missing"
    end
    -- Can an AddMessage hook read the text it is handed? Counts what arrives through a real chat frame.
    c.situation = ChatSituation()
    TempusDB.probe.chat = c
    ArmChatProbe()
end

local chatLogin = CreateFrame("Frame")
chatLogin:RegisterEvent("PLAYER_LOGIN")
chatLogin:SetScript("OnEvent", function()
    if TempusDB and TempusDB.probe and TempusDB.probe.chat and TempusDB.probe.chat.armed then ArmChatProbe() end
end)

----------------------------------------------------------------------------------------
-- Swing probe (/tempus probe swing): records every PLAYER_SWING and range event with its
-- arguments, whether they came back secret, and the player's attack speeds, so the
-- client's swing timing can be compared against the Tempus bars and Blizzard's own timer
-- (CVar showSwingTimer, Edit Mode). Also lists the C_SwingTimer members. Armed for this
-- session only; /reload saves TempusDB.probe.swing. Run it again to stop and clear.
----------------------------------------------------------------------------------------
local SWING_EVENTS = { "PLAYER_SWING", "PLAYER_SWING_RANGE_UPDATE", "UNIT_ATTACK_SPEED", "PLAYER_ENTER_COMBAT",
    "PLAYER_LEAVE_COMBAT", "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }
local SWING_MAX = 400
local swingProbe

local function SwingArg(v)
    if T.issecret(v) then return "<secret>" end
    return tostring(v)
end

function T:RunSwingProbe()
    TempusDB.probe = TempusDB.probe or {}
    if swingProbe then
        swingProbe:UnregisterAllEvents()
        swingProbe = nil
        TempusDB.probe.swing = nil
        return false
    end
    local get = (C_CVar and C_CVar.GetCVar) or GetCVar
    local okC, cvar = pcall(get, "showSwingTimer")
    local s = { events = {}, api = C_SwingTimer and Keys(C_SwingTimer, true, 40) or "no C_SwingTimer",
        showSwingTimer = okC and tostring(cvar) or "unreadable", build = select(4, GetBuildInfo()), t0 = GetTime() }
    TempusDB.probe.swing = s
    swingProbe = CreateFrame("Frame")
    swingProbe:SetScript("OnEvent", function(_, event, ...)
        if #s.events >= SWING_MAX then return end
        if event == "UNIT_ATTACK_SPEED" and (...) ~= "player" then return end
        local args = {}
        for i = 1, select("#", ...) do args[i] = SwingArg((select(i, ...))) end
        local okS, main, off, ranged = pcall(UnitAttackSpeed, "player")
        s.events[#s.events + 1] = ("%.3f %s (%s) combat=%s speed=%s/%s/%s"):format(GetTime() - s.t0, event,
            table.concat(args, ", "), tostring(UnitAffectingCombat("player") and true or false),
            okS and SwingArg(main) or "err", okS and SwingArg(off) or "-", okS and SwingArg(ranged) or "-")
    end)
    for _, e in ipairs(SWING_EVENTS) do pcall(swingProbe.RegisterEvent, swingProbe, e) end
    return true
end

----------------------------------------------------------------------------------------
-- Damage meter probe (/tempus probe meter): the structure of Blizzard's built-in damage
-- meter windows, so a skin can be written against what this client really has. Lines land
-- in TempusDB.probe.meter; /reload saves them.
----------------------------------------------------------------------------------------
function T:RunMeterProbe()
    TempusDB.probe = TempusDB.probe or {}
    local out = {}
    local function Add(fmt, ...) out[#out + 1] = fmt:format(...) end
    local get = (C_CVar and C_CVar.GetCVar) or GetCVar
    Add("build=%s damageMeterEnabled=%s", tostring(select(4, GetBuildInfo())), tostring(select(2, pcall(get, "damageMeterEnabled"))))

    local names = {}
    for name, v in pairs(_G) do
        if type(name) == "string" and name:find("DamageMeter") and type(v) == "table" and v.GetObjectType then
            names[#names + 1] = name
        end
    end
    table.sort(names)
    Add("globals: %s", table.concat(names, " "))

    local function Info(o)
        local parts = { o:GetObjectType() }
        local function try(label, fn)
            local ok, v = pcall(fn)
            if ok and v ~= nil then parts[#parts + 1] = label .. "=" .. tostring(v) end
        end
        try("name", function() return o:GetName() end)
        try("shown", function() return o:IsShown() end)
        try("w", function() return ("%.0f"):format(o:GetWidth()) end)
        try("h", function() return ("%.0f"):format(o:GetHeight()) end)
        try("alpha", function() return ("%.2f"):format(o:GetAlpha()) end)
        try("lvl", function() return o.GetFrameLevel and o:GetFrameLevel() end)
        if o.GetAtlas then try("atlas", function() return o:GetAtlas() end) end
        if o.GetTexture then try("tex", function() return o:GetTexture() end) end
        if o.GetText then try("text", function() local t = o:GetText(); return issecret(t) and "SECRET" or t end) end
        if o.GetStatusBarTexture then try("bar", function() local t = o:GetStatusBarTexture(); return t and (t:GetAtlas() or t:GetTexture()) end) end
        if o.GetVertexColor then try("rgb", function() return ("%.2f,%.2f,%.2f"):format(o:GetVertexColor()) end) end
        return table.concat(parts, " ")
    end

    local seen = {}
    local function Walk(o, depth, label)
        if depth > 7 or seen[o] or type(o) ~= "table" or not o.GetObjectType then return end
        seen[o] = true
        Add("%s%s: %s", ("  "):rep(depth), label, Info(o))
        -- keys that point at children or regions give the parentKey names a skin can use
        local keyed = {}
        for k, v in pairs(o) do
            if type(k) == "string" and type(v) == "table" and v ~= o and v.GetObjectType and not k:find("^_") and k ~= "parent" then
                keyed[v] = k
            end
        end
        if o.GetRegions then
            for i, r in ipairs({ o:GetRegions() }) do
                if i > 30 then break end
                Add("%s  region %s: %s", ("  "):rep(depth), keyed[r] or ("#" .. i), Info(r))
                seen[r] = true
            end
        end
        if o.GetChildren then
            for i, c in ipairs({ o:GetChildren() }) do
                if i > 12 then Add("%s  ... more children", ("  "):rep(depth)) break end
                Walk(c, depth + 1, keyed[c] or ("child" .. i))
            end
        end
    end

    for _, name in ipairs({ "DamageMeter" }) do
        local f = _G[name]
        if f then Walk(f, 0, name) else Add("%s: missing", name) end
    end
    for _, name in ipairs(names) do
        local f = _G[name]
        if name ~= "DamageMeter" and f and not seen[f] and f:GetObjectType() ~= "Texture" and f:GetObjectType() ~= "FontString" then
            Walk(f, 0, name)
        end
    end
    TempusDB.probe.meter = out
    return #out, #names
end

-- Network probe (/tempus probe net): can two Tempus clients find each other on this client? It registers an
-- addon message prefix, sends one hidden ping on every chat type (the whisper goes to yourself), joins two
-- throwaway chat channels (one inside the typed command, one from a timer, to learn whether joining needs a
-- key press), pings those too, and listens for its own pings coming back. The channels are left again after a
-- few seconds; their join and leave lines are the only thing chat shows. Results land in TempusDB.probe.net.
local NET_PREFIX = "TempusNet"
local NET_CHANNELS = { key = "TempusProbeA", timer = "TempusProbeB" }
local NET_TYPES = { "GUILD", "PARTY", "RAID", "INSTANCE_CHAT", "SAY", "YELL", "WHISPER" }
local NET_APIS = { "C_ChatInfo.SendAddonMessage", "C_ChatInfo.SendAddonMessageLogged", "C_ChatInfo.RegisterAddonMessagePrefix",
    "C_ChatInfo.GetChannelRosterInfo", "C_ChatInfo.AreOutgoingAddonChatMessagesRestricted", "C_ChatInfo.InChatMessagingLockdown",
    "JoinTemporaryChannel", "JoinChannelByName", "LeaveChannelByName", "GetChannelName", "GetChannelDisplayInfo", "ListChannelByName" }
local netFrame

-- What a call answered, as text: its first three results, "nothing", or the error.
local function Answer(ok, ...)
    if not ok then return "error: " .. tostring((...)) end
    local n = select("#", ...)
    if n == 0 then return "nothing" end
    local out = {}
    for i = 1, math.min(n, 3) do out[i] = tostring((select(i, ...))) end
    return table.concat(out, ",")
end

local function ChannelId(name)
    if type(GetChannelName) ~= "function" then return 0 end
    local ok, id = pcall(GetChannelName, name)
    return ok and type(id) == "number" and id or 0
end

-- One line for chat: what each send answered (0 is "sent"), which pings came back, and how the channels went.
function T.NetProbeSummary(net)
    if net.verdict then return "net probe: " .. net.verdict end
    local function Sorted(t, fmt)
        local keys, out = {}, {}
        for k in pairs(t) do keys[#keys + 1] = k end
        table.sort(keys)
        for i, k in ipairs(keys) do out[i] = fmt(k, t[k]) end
        return #out > 0 and table.concat(out, " ") or "none"
    end
    return ("net probe: sent %s | heard back %s | channels %s"):format(
        Sorted(net.sent, function(k, v) return k .. "=" .. v end),
        Sorted(net.heard, function(k) return k end),
        Sorted(net.joined, function(k, v) return ("%s:%s"):format(k, (v.id or 0) > 0 and "joined" or "no") end))
end

function T:RunNetProbe()
    TempusDB.probe = TempusDB.probe or {}
    local net = { at = date("%Y-%m-%d %H:%M:%S"), apis = {}, sent = {}, heard = {}, notices = {}, joined = {} }
    TempusDB.probe.net = net
    for _, path in ipairs(NET_APIS) do net.apis[path] = type(Lookup(path)) end
    local send = C_ChatInfo and C_ChatInfo.SendAddonMessage
    local register = C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix
    if type(send) ~= "function" or type(register) ~= "function" then
        net.verdict = "this client has no addon messages"
        return net
    end
    net.prefix = Answer(pcall(register, NET_PREFIX))
    local byName = {}
    for which, name in pairs(NET_CHANNELS) do byName[name] = which end
    netFrame = netFrame or CreateFrame("Frame")
    netFrame:RegisterEvent("CHAT_MSG_ADDON")
    netFrame:RegisterEvent("CHAT_MSG_CHANNEL_NOTICE")
    netFrame:SetScript("OnEvent", function(_, event, a1, a2, a3, _, _, _, _, _, a9)
        if event == "CHAT_MSG_ADDON" then
            -- A ping's text is the chat type it was sent on; a3 is the chat type it arrived on.
            if a1 == NET_PREFIX then net.heard[tostring(a2)] = tostring(a3) end
        elseif byName[a9] then
            net.notices[#net.notices + 1] = byName[a9] .. " " .. tostring(a1)
        end
    end)

    local join = JoinTemporaryChannel or JoinChannelByName
    local function Join(which)
        net.joined[which] = { call = type(join) == "function" and Answer(pcall(join, NET_CHANNELS[which])) or "no join function" }
    end
    Join("key")
    C_Timer.After(0.2, function() Join("timer") end)
    local me = UnitName("player")
    for _, kind in ipairs(NET_TYPES) do
        net.sent[kind] = Answer(pcall(send, NET_PREFIX, kind, kind, kind == "WHISPER" and me or nil))
    end
    -- Joining takes a moment to be confirmed by the server.
    C_Timer.After(3, function()
        for which, name in pairs(NET_CHANNELS) do
            local id = ChannelId(name)
            net.joined[which].id = id
            if id > 0 then net.sent["CHANNEL:" .. which] = Answer(pcall(send, NET_PREFIX, "CHANNEL:" .. which, "CHANNEL", id)) end
        end
    end)
    C_Timer.After(7, function()
        for _, name in pairs(NET_CHANNELS) do
            if ChannelId(name) > 0 and type(LeaveChannelByName) == "function" then pcall(LeaveChannelByName, name) end
        end
        netFrame:UnregisterAllEvents()
        net.done = true
        T:Print("%s", T.NetProbeSummary(net))
        T:Print("net probe done. /reload so it is saved to disk.")
    end)
    return net
end
