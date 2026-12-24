-- Tempus UI: core, saved settings, profiles, modules, time formatting and secret-value helpers.
local ADDON, T = ...
_G.Tempus = T

T.name = "Tempus"
T.version = (C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata)(ADDON, "Version") or "1.0"
T.accent = { 0.25, 0.76, 1 }
T.accentHex = "3fc1ff"
T.LOGO = "Interface\\AddOns\\Tempus\\media\\icon"     -- neon hourglass logo (media/icon.tga)

-- Accent colours on offer. T.accent is changed in place, so every file that holds a
-- reference to it sees the new colour; anything already drawn updates after /reload.
T.accents = {
    { "BLUE", "Tempus Blue", { 0.25, 0.76, 1 } },
    { "GREEN", "Emerald", { 0.3, 0.85, 0.45 } },
    { "PURPLE", "Amethyst", { 0.7, 0.47, 1 } },
    { "GOLD", "Gold", { 1, 0.78, 0.25 } },
    { "RED", "Crimson", { 1, 0.34, 0.34 } },
    { "PINK", "Rose", { 1, 0.47, 0.75 } },
    { "CLASS", "Class colour" },            -- resolved from the player's class
}

-- The colour behind an accent key.
function T:AccentColor(key)
    if key == "CLASS" then
        local class
        if UnitClass then
            local ok, _, c = pcall(UnitClass, "player")
            if ok then class = c end
        end
        local colors = CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS
        local cc = class and colors and colors[class]
        if cc then return { cc.r, cc.g, cc.b } end
    end
    for _, a in ipairs(T.accents) do if a[1] == key and a[3] then return a[3] end end
    return T.accents[1][3]
end

-- The second colour the settings window uses next to the accent, or nil when it is off.
function T:SecondColor()
    local db = T.db
    if not db or db.useSecond == false or type(db.secondColor) ~= "table" then return nil end
    return db.secondColor
end

function T:ApplyAccent()
    local db = T.db
    local c = T:AccentColor(db and db.accent or "BLUE")
    -- In combat the accent can switch to its own colour, so the whole UI says "fighting".
    if T.inCombat and db and db.combatAccent and type(db.combatColor) == "table" then c = db.combatColor end
    T.accent[1], T.accent[2], T.accent[3] = c[1], c[2], c[3]
    -- Temporary: record accent repaints in the first 20 seconds after login, to find what
    -- shows the wrong colour at load (TempusDB.debug.log, kind "accent").
    if T.loginAt and GetTime() - T.loginAt < 20 and T.Log then
        T:Log("accent", ("+%.1fs %s %.2f,%.2f,%.2f combat=%s inCombatFlag=%s"):format(GetTime() - T.loginAt,
            tostring(db and db.accent), c[1], c[2], c[3], tostring(UnitAffectingCombat and UnitAffectingCombat("player")),
            tostring(T.inCombat)))
    end
    T.accentHex = ("%02x%02x%02x"):format(c[1] * 255 + 0.5, c[2] * 255 + 0.5, c[3] * 255 + 0.5)
end

----------------------------------------------------------------------------------------
-- Secret values. Forever can hand aura fields back as opaque "secret" values that can
-- be displayed (SetText, SetTexture) but not compared or computed with.
----------------------------------------------------------------------------------------
local issecret = issecretvalue or function() return false end
T.issecret = issecret

function T.Readable(v)
    return v ~= nil and not issecret(v)
end

function T.Num(v)
    return not issecret(v) and type(v) == "number" and v == v and v > -math.huge and v < math.huge
end

function T.Str(v)
    return not issecret(v) and type(v) == "string" and v ~= ""
end

----------------------------------------------------------------------------------------
-- Defaults
----------------------------------------------------------------------------------------
local function Group(point, x, y, overrides)
    local g = {
        enabled = true,
        style = "ICONS",        -- ICONS | BARS
        size = 34,
        spacing = 5,
        perRow = 12,
        rows = 3,
        growX = "LEFT",         -- LEFT | RIGHT
        growY = "DOWN",         -- DOWN | UP
        barWidth = 200,
        barHeight = 20,
        barIcon = "LEFT",       -- LEFT | RIGHT | NONE
        barColor = "TIME",      -- TIME | CUSTOM | CLASS | TYPE
        scale = 1,
        alpha = 1,
        sort = "TIME",          -- TIME | NAME | INDEX
        reverse = false,
        permanent = "LAST",     -- FIRST | LAST | HIDE
        timer = "BOTTOM",       -- BOTTOM | TOP | CENTER | NONE
        showName = true,
        onlyMine = false,
        point = { point, "UIParent", point, x, y },
    }
    for k, v in pairs(overrides or {}) do g[k] = v end
    return g
end

T.defaults = {
    locked = true,
    hideBlizzard = true,
    theme = "TEMPUS",           -- TEMPUS | MODERN | GLOSS | CLASSIC | FLAT
    accent = "CLASS",           -- key from T.accents; new profiles follow the class colour
    combatAccent = true,        -- accent switches to combatColor while in combat
    combatColor = { 1, 0.45, 0.22 },
    useSecond = true,           -- the settings window also uses secondColor next to the accent
    secondColor = { 1, 0.72, 0.3 },
    animate = true,             -- fade-ins and pulses
    borderSize = 1,
    iconZoom = 0.08,
    font = "Interface\\AddOns\\Tempus\\media\\fonts\\Inter-SemiBold.ttf",
    fontOutline = "OUTLINE",
    timerFontSize = 11,
    countFontSize = 13,
    nameFontSize = 11,
    barTexture = "TEMPUS",
    timerFormat = "SMART",      -- SMART | CLOCK | LONG
    decimals = 3,
    colorTimers = true,
    soonAt = 60,
    urgentAt = 10,
    pulse = true,
    pulseAt = 8,
    swipe = true,
    swipeAlpha = 0.55,
    tooltips = true,
    rightClickCancel = true,
    clickToRecast = true,
    clickThrough = false,
    mergeWeapons = false,
    colors = {
        normal    = { 1, 1, 1 },
        soon      = { 1, 0.82, 0.1 },
        urgent    = { 1, 0.27, 0.2 },
        border    = { 0.06, 0.06, 0.07 },
        important = { 1, 0.78, 0.2 },
        buffBar   = { 0.25, 0.62, 1 },
        debuffBar = { 0.85, 0.18, 0.18 },
        weaponBar = { 0.72, 0.42, 1 },
        barBg     = { 0.06, 0.07, 0.09 },
    },
    alerts = {
        expired = true,
        warn = true,
        warnAt = 30,
        minDuration = 120,
        sound = true,
        soundKit = 8959,
        chat = false,
    },
    watchHideInCombat = false,
    watchOnlyResting = false,
    lists = { hidden = {}, important = {}, watch = {}, casts = {}, cooldowns = {}, tickspells = {}, debuffs = {} },
    groups = {
        buffs   = Group("TOPRIGHT", -205, -13),
        debuffs = Group("TOPRIGHT", -205, -150, { size = 40, perRow = 8, rows = 2, barColor = "TYPE" }),
        weapons = Group("TOPRIGHT", -205, -225, { perRow = 2, rows = 1, barColor = "CUSTOM", permanent = "LAST" }),
        watch   = Group("CENTER", 0, 170, { size = 38, perRow = 8, rows = 1, growX = "RIGHT", timer = "BOTTOM", sort = "NAME" }),
    },
    minimap = { hide = false, angle = 215 },
}

----------------------------------------------------------------------------------------
-- Profiles
----------------------------------------------------------------------------------------
local function CopyTable(src)
    if type(src) ~= "table" then return src end
    local t = {}
    for k, v in pairs(src) do t[k] = CopyTable(v) end
    return t
end
T.CopyTable = CopyTable

local function Merge(dst, src)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            -- Lists and positions are user data; only seed them when absent.
            if k ~= "hidden" and k ~= "important" and k ~= "watch" or next(dst[k]) == nil and next(v) ~= nil then
                Merge(dst[k], v)
            end
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

-- Settings of modules that no longer exist (the standalone DPS track became Combat Pulse).
function T.PruneRetired(profile)
    profile.dpstrack = nil
    if type(profile.modules) == "table" then profile.modules.dpstrack = nil end
end

function T:CharacterKey()
    return (UnitName("player") or "?") .. " - " .. (GetRealmName() or "?")
end

function T:ProfileName()
    return TempusDB.chars[T:CharacterKey()] or "Default"
end

function T:SetProfile(name)
    TempusDB.profiles[name] = TempusDB.profiles[name] or {}
    TempusDB.chars[T:CharacterKey()] = name
    T.PruneRetired(TempusDB.profiles[name])
    Merge(TempusDB.profiles[name], T.defaults)
    T.db = TempusDB.profiles[name]
    if T.Options then T.Options.needsReload = true end
    T:ApplySettings()
end

function T:CopyProfile(from)
    local src = TempusDB.profiles[from]
    if not src then return end
    local name = T:ProfileName()
    TempusDB.profiles[name] = CopyTable(src)
    T:SetProfile(name)
end

-- Save the active settings under a new name (or overwrite an existing one) and switch to it.
function T:SaveProfileAs(name)
    name = strtrim(name or "")
    if name == "" then return false end
    if name == T:ProfileName() then return true end
    TempusDB.profiles[name] = CopyTable(T.db)
    T:SetProfile(name)
    return true
end

-- Keep one copy of a profile before it is overwritten, so a reset or copy can be undone.
local function Backup(name, why)
    if TempusDB.profiles[name] then
        TempusDB.undoProfile = { name = name, data = CopyTable(TempusDB.profiles[name]), why = why, at = date("%H:%M") }
    end
end

function T:ResetProfile()
    local name = T:ProfileName()
    Backup(name, "reset")
    TempusDB.profiles[name] = {}
    T:SetProfile(name)
end

-- Put back the profile saved before the last reset or copy. False when there is nothing to undo.
function T:UndoProfileChange()
    local undo = TempusDB.undoProfile
    if not (undo and undo.name and type(undo.data) == "table") then return false end
    TempusDB.profiles[undo.name] = undo.data
    TempusDB.undoProfile = nil
    T:SetProfile(undo.name)
    return true, undo.name, undo.why
end

-- A yes/no dialog before anything that throws settings away. Falls back to running at once
-- where the game's popups are unavailable (tests).
function T:Confirm(text, accept, acceptLabel, decline)
    if not (StaticPopupDialogs and StaticPopup_Show) then return accept() end
    StaticPopupDialogs.TEMPUS_CONFIRM = {
        text = text, button1 = acceptLabel or "Yes", button2 = "Cancel",
        OnAccept = function() accept() end,
        OnCancel = decline and function() decline() end or nil,
        timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
    }
    StaticPopup_Show("TEMPUS_CONFIRM")
end

function T:ConfirmReset()
    T:Confirm(("Reset every Tempus setting in the profile \"%s\" to its default?\n\nYou can undo this with |cff%s/tempus undo|r."):format(T:ProfileName(), T.accentHex or "ffffff"),
        function()
            T:ResetProfile()
            T:Print("profile reset. Type |cff%s/tempus undo|r to get your settings back.", T.accentHex)
        end, "Reset")
end

function T:ConfirmCopy(from)
    T:Confirm(("Replace every setting in \"%s\" with a copy of \"%s\"?\n\nYou can undo this with |cff%s/tempus undo|r."):format(T:ProfileName(), from, T.accentHex or "ffffff"),
        function()
            Backup(T:ProfileName(), "copy")
            T:CopyProfile(from)
            T:Print("copied \"%s\". Type |cff%s/tempus undo|r to get your old settings back.", from, T.accentHex)
        end, "Replace")
end

function T:ConfirmDelete(name)
    if name == T:ProfileName() or name == "Default" then
        T:Print("the active profile and Default cannot be deleted.")
        return
    end
    T:Confirm(("Delete the profile \"%s\"? This cannot be undone."):format(name), function()
        T:DeleteProfile(name)
        T:Print("deleted profile \"%s\".", name)
    end, "Delete")
end

function T:DeleteProfile(name)
    if name == T:ProfileName() or name == "Default" then return end
    TempusDB.profiles[name] = nil
    for char, prof in pairs(TempusDB.chars) do
        if prof == name then TempusDB.chars[char] = nil end
    end
end

function T:ProfileList()
    local list = {}
    for name in pairs(TempusDB.profiles) do list[#list + 1] = name end
    table.sort(list)
    return list
end

----------------------------------------------------------------------------------------
-- Name lists (hidden / important / watch). Keys are lowercase names or spell IDs.
----------------------------------------------------------------------------------------
function T:ListHas(list, name, spellId)
    local l = T.db.lists[list]
    if spellId and l[tostring(spellId)] then return true end
    if T.Str(name) and l[name:lower()] then return true end
    return false
end

function T:ListAdd(list, text)
    text = text and strtrim(text)
    if not text or text == "" then return end
    T.db.lists[list][text:lower()] = text
    T:ApplySettings()
end

function T:ListRemove(list, key)
    if key == nil then return end
    T.db.lists[list][key] = nil
    T:ApplySettings()
end

----------------------------------------------------------------------------------------
-- Time formatting (readable path)
----------------------------------------------------------------------------------------
local floor, ceil = math.floor, math.ceil

function T.FormatTime(s)
    local db = T.db
    if s <= 0 then return "" end
    local fmt = db.timerFormat
    if db.decimals > 0 and s < db.decimals then
        return ("%.1f"):format(s)
    end
    if fmt == "CLOCK" then
        s = ceil(s)
        if s >= 3600 then return ("%d:%02d:%02d"):format(floor(s / 3600), floor(s % 3600 / 60), s % 60) end
        return ("%d:%02d"):format(floor(s / 60), s % 60)
    elseif fmt == "LONG" then
        s = ceil(s)
        if s >= 3600 then return ("%dh %02dm"):format(floor(s / 3600), floor(s % 3600 / 60)) end
        if s >= 60 then return ("%dm %02ds"):format(floor(s / 60), s % 60) end
        return ("%ds"):format(s)
    end
    -- SMART
    if s >= 3600 then return ("%dh"):format(floor(s / 3600 + 0.5)) end
    if s >= 90 then return ("%dm"):format(ceil(s / 60)) end
    if s >= 60 then return ("%d:%02d"):format(floor(s / 60), ceil(s) % 60) end
    return ("%d"):format(ceil(s))
end

function T.TimeColor(s)
    local c = T.db.colors
    if not T.db.colorTimers or not s then return c.normal end
    if s <= T.db.urgentAt then return c.urgent end
    if s <= T.db.soonAt then return c.soon end
    return c.normal
end

----------------------------------------------------------------------------------------
-- Native (secret-safe) formatters: the client formats the remaining time itself.
----------------------------------------------------------------------------------------
function T:BuildNativeFormatters()
    T.nativeFormatter, T.nativeColorCurve, T.nativeBarCurve = nil, nil, nil
    if C_StringUtil and C_StringUtil.CreateNumericRuleFormatter then
        local ok, fmt = pcall(function()
            local db = T.db
            local f = C_StringUtil.CreateNumericRuleFormatter()
            local up = Enum and Enum.NumericRuleFormatRounding and Enum.NumericRuleFormatRounding.Up
            local bp = {}
            local function add(t) bp[#bp + 1] = t end
            if db.decimals > 0 then
                add({ threshold = 0.01, step = 0.1, format = "%.1f" })
                add({ threshold = db.decimals, step = 1, rounding = up, format = "%d" })
            else
                add({ threshold = 0.01, step = 1, rounding = up, format = "%d" })
            end
            if db.timerFormat == "CLOCK" then
                add({ threshold = 60, format = "%d:%02d", components = { { div = 60 }, { mod = 60 } } })
                add({ threshold = 3600, format = "%dh", components = { { div = 3600, step = 1 } } })
            elseif db.timerFormat == "LONG" then
                bp[#bp].format = "%ds"
                add({ threshold = 60, format = "%dm %02ds", components = { { div = 60 }, { mod = 60 } } })
                add({ threshold = 3600, format = "%dh", components = { { div = 3600, step = 1 } } })
            else
                add({ threshold = 60, format = "%d:%02d", components = { { div = 60 }, { mod = 60 } } })
                add({ threshold = 90, format = "%dm", components = { { div = 60, step = 1, rounding = up } } })
                add({ threshold = 3600, format = "%dh", components = { { div = 3600, step = 1 } } })
            end
            if f.SetBreakpoints then f:SetBreakpoints(bp) else for _, b in ipairs(bp) do f:AddBreakpoint(b) end end
            return f
        end)
        if ok then T.nativeFormatter = fmt end
    end
    if C_CurveUtil and C_CurveUtil.CreateColorCurve and Enum and Enum.LuaCurveType then
        local ok, curve = pcall(function()
            local c = T.db.colors
            local curve = C_CurveUtil.CreateColorCurve()
            curve:SetType(Enum.LuaCurveType.Step)
            if T.db.colorTimers then
                curve:AddPoint(0, CreateColor(c.urgent[1], c.urgent[2], c.urgent[3], 1))
                curve:AddPoint(T.db.urgentAt, CreateColor(c.soon[1], c.soon[2], c.soon[3], 1))
                curve:AddPoint(T.db.soonAt, CreateColor(c.normal[1], c.normal[2], c.normal[3], 1))
            else
                curve:AddPoint(0, CreateColor(c.normal[1], c.normal[2], c.normal[3], 1))
            end
            return curve
        end)
        if ok then T.nativeColorCurve = curve end
        ok, curve = pcall(function()
            local curve = C_CurveUtil.CreateColorCurve()
            curve:SetType(Enum.LuaCurveType.Linear)
            curve:AddPoint(0, CreateColor(0.95, 0.2, 0.15, 1))
            curve:AddPoint(0.5, CreateColor(1, 0.8, 0.1, 1))
            curve:AddPoint(1, CreateColor(0.2, 0.85, 0.35, 1))
            return curve
        end)
        if ok then T.nativeBarCurve = curve end
    end
end

-- Remaining-fraction color for "TIME" bars: green -> yellow -> red.
function T.GradientColor(p)
    if p > 0.5 then
        local f = (p - 0.5) * 2
        return 1 - 0.8 * f, 0.8 + 0.05 * f, 0.1 + 0.25 * f
    end
    local f = p * 2
    return 0.95 + 0.05 * f, 0.2 + 0.6 * f, 0.15 - 0.05 * f
end

----------------------------------------------------------------------------------------
-- Messages
----------------------------------------------------------------------------------------
function T:Print(msg, ...)
    print(("|cff%sTempus|r: " .. msg):format(T.accentHex, ...))
end

----------------------------------------------------------------------------------------
-- Lifecycle
----------------------------------------------------------------------------------------
T.modules, T.moduleOrder = {}, {}

-- A module is a table with optional: label, desc, defaults (merged into T.db[key]),
-- OnEnable() once at login when enabled, OnSettings() after any settings change.
-- Enabling or disabling a module takes effect after /reload, as in ElvUI.
function T:NewModule(key, def)
    def.key = key
    T.modules[key] = def
    T.moduleOrder[#T.moduleOrder + 1] = key
    if def.defaults then T.defaults[key] = def.defaults end
    T.defaults.modules = T.defaults.modules or {}
    T.defaults.modules[key] = def.enabledByDefault ~= false
    return def
end

function T:ModuleEnabled(key)
    return T.db and T.db.modules and T.db.modules[key] ~= false
end

-- Optional addons (Catchy, SpellPower...) that add pages to this window. A plugin's pages carry
-- `plugin = key` and are hidden from the sidebar and search while it is switched off under
-- General > Modules. Plugins are on by default, so nothing disappears on upgrade.
T.plugins, T.pluginOrder = {}, {}
function T:RegisterPlugin(key, def)
    if T.plugins[key] then return T.plugins[key] end
    def = def or {}
    def.key = key
    T.plugins[key] = def
    T.pluginOrder[#T.pluginOrder + 1] = key
    return def
end

function T:PluginEnabled(key)
    if not key then return true end
    local plugins = T.db and T.db.plugins
    return not (plugins and plugins[key] == false)
end

function T:SetPluginEnabled(key, enabled)
    if not T.db then return end
    T.db.plugins = T.db.plugins or {}
    T.db.plugins[key] = enabled and true or false
end

-- Settings pages contributed by modules, shown in sidebar sections.
T.pageSections = {
    { key = "general", label = "General" },
    { key = "layout", label = "Layout" },
    { key = "combat", label = "Combat" },
    { key = "class", label = "Class" },
    { key = "convenience", label = "Convenience" },
    { key = "buffs", label = "Buffs & Debuffs" },
    { key = "unitframes", label = "Unit Frames" },
    { key = "nameplates", label = "Nameplates" },
    { key = "groupframes", label = "Party & Raid" },
    { key = "actionbars", label = "Action Bars" },
    { key = "bags", label = "Bags" },
    { key = "professions", label = "Professions" },
    { key = "minimap", label = "Minimap & Info Bar" },
    { key = "chat", label = "Chat" },
    { key = "skins", label = "Skins" },
    { key = "spellpower", label = "SpellPower" },
}
T.pages = {}
function T:RegisterPage(section, def)
    def.section = section
    T.pages[#T.pages + 1] = def
end

-- Secure frames cannot be changed in combat: run now, or as soon as combat ends.
-- A key replaces an earlier queued job with the same key.
local oocQueue, oocOrder = {}, {}
function T:RunOOC(fn, key)
    if not InCombatLockdown() then
        local ok, err = pcall(fn)
        if not ok and T.ReportError then T:ReportError(err) end
        return
    end
    key = key or (#oocOrder + 1)
    if not oocQueue[key] then oocOrder[#oocOrder + 1] = key end
    oocQueue[key] = fn
end

function T:ReportError(err)
    if TempusDB then
        TempusDB.debug = TempusDB.debug or {}
        TempusDB.debug.lastError = { err = tostring(err), combat = InCombatLockdown(), at = date("%H:%M:%S") }
    end
    if T.Log then T:Log("error", err) end
    if not T.errorShown then
        T.errorShown = true
        T:Print("|cffff5050error:|r %s  (|cff%s/tempus log|r lists every error)", tostring(err), T.accentHex)
        return
    end
    -- Later errors are counted rather than printed; say so now and then so they are not missed.
    T.errorsSinceNotice = (T.errorsSinceNotice or 0) + 1
    local now = GetTime and GetTime() or 0
    if not T.errorNoticeAt or now - T.errorNoticeAt >= 60 then
        T.errorNoticeAt = now
        T:Print("|cffff5050%d more error%s|r since the last notice. Type |cff%s/tempus log|r to see them.",
            T.errorsSinceNotice, T.errorsSinceNotice == 1 and "" or "s", T.accentHex)
        T.errorsSinceNotice = 0
    end
end

local function EachModule(method)
    for _, key in ipairs(T.moduleOrder) do
        local m = T.modules[key]
        local active = m.enabled
        if method == "OnEnable" then active = T:ModuleEnabled(key) end
        if m[method] and active then
            local ok, err = pcall(m[method], m)
            if not ok then T:ReportError(key .. ": " .. tostring(err)) end
            if method == "OnEnable" then m.enabled = ok end
        end
    end
end

function T:ApplySettings()
    if T.Layouts then T.Layouts:Cancel() end
    if not T.db then return end
    T:ApplyAccent()
    if T.Style and T.Style.RefreshAccent then T.Style.RefreshAccent() end
    if T.Style and T.Style.ApplyTheme then T.Style.ApplyTheme() end
    T:BuildNativeFormatters()
    EachModule("OnSettings")
    if T.Movers then T.Movers:Refresh() end
    if T.Options and T.Options.Refresh then T.Options:Refresh() end
    if T.UpdateMinimapButton then T:UpdateMinimapButton() end
    if T.AutoLayouts then T.AutoLayouts:Schedule() end
end

----------------------------------------------------------------------------------------
-- Diagnostics: Lua warnings, errors from any addon, and blocked-action messages, kept in
-- TempusDB.debug.log so they can be read after a reload. Shown with /tempus log.
----------------------------------------------------------------------------------------
-- Lightweight profiler: T:Wrap(name, fn) times every call; /tempus perf reports it.
T.perf, T.perfSince = {}, 0
local clock = debugprofilestop or function() return GetTime() * 1000 end
function T:Wrap(name, fn)
    return function(...)
        local t0 = clock()
        local a, b, c, d = fn(...)
        local dt = clock() - t0
        local p = T.perf[name]
        if not p then p = { ms = 0, calls = 0, max = 0 }; T.perf[name] = p end
        p.ms, p.calls = p.ms + dt, p.calls + 1
        if dt > p.max then p.max = dt end
        return a, b, c, d
    end
end

-- Per-addon CPU via the game's script profiler (needs the scriptProfile CVar + reload).
function T:CPUCommand(arg)
    local getCVar = C_CVar and C_CVar.GetCVar or GetCVar
    local setCVar = C_CVar and C_CVar.SetCVar or SetCVar
    if not (GetAddOnCPUUsage and UpdateAddOnCPUUsage and ResetCPUUsage) then
        T:Print("this client has no per-addon CPU profiling.")
        return
    end
    if arg == "off" then
        setCVar("scriptProfile", "0")
        T:Print("CPU profiling will be off after /reload.")
        return
    end
    if getCVar("scriptProfile") ~= "1" then
        setCVar("scriptProfile", "1")
        T:Print("CPU profiling switched on. |cff%s/reload|r, play normally, then |cff%s/tempus cpu|r again.", T.accentHex, T.accentHex)
        return
    end
    local secs = tonumber(arg) or 30
    ResetCPUUsage()
    local fps0 = GetFramerate()
    T:Print("measuring every addon for %d seconds - play normally...", secs)
    C_Timer.After(secs, function()
        UpdateAddOnCPUUsage()
        local num = (C_AddOns and C_AddOns.GetNumAddOns or GetNumAddOns)()
        local rows, total = {}, 0
        for i = 1, num do
            local ms = GetAddOnCPUUsage(i)
            if T.Num(ms) and ms > 0 then
                local name = (C_AddOns and C_AddOns.GetAddOnInfo or GetAddOnInfo)(i)
                rows[#rows + 1] = { name, ms / secs }
                total = total + ms
            end
        end
        table.sort(rows, function(a, b) return a[2] > b[2] end)
        local fps = GetFramerate()
        T:Print("addon CPU over %ds at ~%.0f fps: all addons %.1f ms/s (%.1f%% of the time).", secs, fps, total / secs, total / secs / 10)
        for i = 1, math.min(10, #rows) do T:Print("  %-24s %7.2f ms/s", rows[i][1], rows[i][2]) end
        T:Print("turn profiling off afterwards with |cff%s/tempus cpu off|r and /reload.", T.accentHex)
        TempusDB.cpu = { at = date("%H:%M:%S"), secs = secs, fps = fps, fps0 = fps0, total = total / secs, rows = rows }
    end)
end

function T:PerfReport()
    local secs = math.max(GetTime() - T.perfSince, 0.001)
    local rows, total = {}, 0
    for name, p in pairs(T.perf) do
        rows[#rows + 1] = { name, p.ms / secs, p.calls / secs, p.max }
        total = total + p.ms
    end
    table.sort(rows, function(a, b) return a[2] > b[2] end)
    T:Print("perf over %.0fs - %.0f fps. Tempus total %.2f ms per second (%.2f%% of a frame budget).",
        secs, GetFramerate(), total / secs, total / secs / 10)
    for i = 1, math.min(12, #rows) do
        local r = rows[i]
        T:Print("  %-26s %6.2f ms/s  %5.1f calls/s  worst %.2f ms", r[1], r[2], r[3], r[4])
    end
    TempusDB.perf = { at = date("%H:%M:%S"), secs = secs, fps = GetFramerate(), rows = rows }
end

T.log = {}
function T:Log(kind, msg)
    msg = tostring(msg):gsub("\n.*", ""):sub(1, 300)
    for _, e in ipairs(T.log) do
        if e.msg == msg then e.count = e.count + 1 return end
    end
    if #T.log >= 40 then table.remove(T.log, 1) end
    T.log[#T.log + 1] = { kind = kind, msg = msg, count = 1, at = date("%H:%M:%S") }
end

do
    local diag = CreateFrame("Frame")
    for _, e in ipairs({ "LUA_WARNING", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN", "MACRO_ACTION_BLOCKED" }) do
        pcall(diag.RegisterEvent, diag, e)
    end
    diag:SetScript("OnEvent", function(_, event, a1, a2)
        if event == "LUA_WARNING" then
            T:Log("warning", a2 or a1)
        else
            T:Log("blocked", ("%s: %s called %s"):format(event, tostring(a1), tostring(a2)))
        end
    end)
    local previous = geterrorhandler and geterrorhandler()
    if seterrorhandler and previous then
        seterrorhandler(function(msg, ...)
            if T.quietErrors then
                T.quietErrors[#T.quietErrors + 1] = tostring(msg):sub(1, 200)
                return
            end
            pcall(function()
                T:Log("error", msg)
                -- Keep a short stack with the first occurrence so the source can be traced.
                local last = T.log[#T.log]
                if last and last.msg == tostring(msg):gsub("\n.*", ""):sub(1, 300) and not last.stack and debugstack then
                    last.stack = debugstack(3, 24, 0):sub(1, 2400)
                end
            end)
            return previous(msg, ...)
        end)
    end
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:RegisterEvent("PLAYER_LOGIN")
loader:RegisterEvent("PLAYER_REGEN_ENABLED")
loader:RegisterEvent("PLAYER_REGEN_DISABLED")
loader:SetScript("OnEvent", function(self, event, arg)
    if event == "ADDON_LOADED" and arg == ADDON then
        local fresh = type(TempusDB) ~= "table"
        TempusDB = TempusDB or {}
        if T.UI and T.UI.LoadSettingsTheme then T.UI.LoadSettingsTheme() end
        TempusDB.profiles = TempusDB.profiles or {}
        TempusDB.chars = TempusDB.chars or {}
        if not fresh and (tonumber(TempusDB.schemaVersion) or 0) < 1 then
            for _, profile in pairs(TempusDB.profiles) do
                profile.modules = profile.modules or {}
                if profile.modules.bags == nil then profile.modules.bags = false end
            end
        end
        TempusDB.schemaVersion = 1
        TempusDB.bagOwners = TempusDB.bagOwners or {}
        TempusDB.debug = { log = T.log }       -- fresh diagnostics every session
        TempusDB.tabdump = nil                  -- one-off spellbook tab dump, no longer used
    elseif event == "PLAYER_LOGIN" then
        T.perfSince = GetTime()     -- the profiler's window starts at login, not client launch
        T.loginAt = GetTime()
        local name = T:ProfileName()
        TempusDB.profiles[name] = TempusDB.profiles[name] or {}
        T.PruneRetired(TempusDB.profiles[name])
        Merge(TempusDB.profiles[name], T.defaults)
        T.db = TempusDB.profiles[name]
        T:ApplyAccent()             -- before any module draws
        T:BuildNativeFormatters()
        EachModule("OnEnable")
        if T.Movers then T.Movers:Refresh() end
        T:InitMinimapButton()
        T.Options:InitBlizzardPanel()
        T:Print("loaded. Type |cff%s/tempus|r to configure.", T.accentHex)
    elseif event == "PLAYER_REGEN_DISABLED" then
        T:SetCombatAccent(true)
    elseif event == "PLAYER_REGEN_ENABLED" then
        T:SetCombatAccent(false)
        local order = oocOrder
        oocOrder = {}
        for _, key in ipairs(order) do
            local fn = oocQueue[key]
            oocQueue[key] = nil
            if fn then
                local ok, err = pcall(fn)
                if not ok then T:ReportError(err) end
            end
        end
    end
end)

-- Swaps the accent in and out of its combat colour and repaints what follows the accent.
-- Only textures and text repaint, so this is safe in combat.
function T:SetCombatAccent(on)
    T.inCombat = on
    if not (T.db and T.db.combatAccent) then return end
    T:ApplyAccent()
    if T.Style and T.Style.RefreshAccent then T.Style.RefreshAccent() end
end

----------------------------------------------------------------------------------------
-- Slash commands
----------------------------------------------------------------------------------------
local HELP = {
    { "", "open settings" },
    { "unlock", "show move boxes so you can drag frames around" },
    { "lock", "hide the move boxes again" },
    { "test", "show sample buffs and frames while you set things up" },
    { "install", "run the first-time setup again" },
    { "shop <item> <amount>", "add to your shopping list (also: shop remove <item>, shop clear)" },
    { "gearplan [gold]", "list the best set of gear to buy for that much gold, from your last auction scan" },
    { "gear", "open Gear Advisor, the best gear deals from your last auction scan (works anywhere; also /tempus upgrades)" },
    { "judge [party|raid|guild] <item>", "score an item for your build, or ask your group how much it helps each member (also: judge alts)" },
    { "city [destination]", "open City Navigator or find a destination in the current capital" },
    { "prof [profession] [skill]", "the Professions page of this window: a leveling plan, guide, recipes and shopping list for each profession" },
    { "swing", "repeat the last fight's swing summary" },
    { "copychat", "open the chat log to read and copy chat (also: selectchat)" },
    { "log", "list warnings and errors from this session" },
    { "reset", "reset this profile's settings (asks first)" },
    { "undo", "undo the last profile reset or copy" },
    { "safe", "turn off everything but buffs and reload, if something breaks" },
}
local DEV_HELP = {
    { "debug", "aura reading status" },
    { "perf", "time spent per module since the last report" },
    { "cpu [seconds|off]", "measure CPU use per addon (turns profiling on first)" },
    { "fps", "frame rate test" },
    { "skinreport", "which Blizzard frames are skinned" },
    { "probe [dps|group|meter|lockdown|chat|auras|api|swing|new|net|off]", "record client facts for bug reports" },
    { "bagdump, inkdump, trackerdump", "save frame layouts to SavedVariables" },
}
function T:PrintHelp(topic)
    local list = topic == "dev" and DEV_HELP or HELP
    T:Print(topic == "dev" and "troubleshooting commands:" or "commands (/tempus or /bt):")
    for _, row in ipairs(list) do
        T:Print("  |cff%s/tempus%s|r  %s", T.accentHex, row[1] ~= "" and (" " .. row[1]) or "", row[2])
    end
    if topic ~= "dev" then T:Print("  |cff%s/tempus help dev|r  troubleshooting commands", T.accentHex) end
end

SLASH_TEMPUS1, SLASH_TEMPUS2 = "/tempus", "/bt"
local fullMsg
SlashCmdList.TEMPUS = function(msg)
    fullMsg = msg
    msg = (msg or ""):lower():match("^%s*(%S*)")
    if msg == "city" and T.Waypoints then
        T.Waypoints:CityCommand(fullMsg:match("^%s*%S+%s*(.*)") or "")
    elseif msg == "lock" then
        T.db.locked = true; T:ApplySettings(); T:Print("frames locked.")
    elseif msg == "unlock" or msg == "move" then
        T.db.locked = false; T:ApplySettings(); T:Print("frames unlocked. Drag the labeled handles or use the arrow panel to nudge frames, then |cff%s/tempus lock|r.", T.accentHex)
    elseif msg == "test" then
        if T.Display then
            T.Display:SetTestMode(not T.Display.testMode)
            T:Print("test mode %s.", T.Display.testMode and "on" or "off")
        end
    elseif msg == "tickdebug" then
        if T.Ticker and T.Ticker.Debug then for _, line in ipairs(T.Ticker.Debug()) do T:Print("%s", line) end
        else T:Print("the Resource ticker module is not loaded.") end
    elseif msg == "gearprobe" then
        if T.Market and T.Market.GearProbe then for _, line in ipairs(T.Market.GearProbe()) do T:Print("%s", line) end
        else T:Print("the Auction values module is not loaded.") end
    elseif msg == "gearplan" then
        if T.Market and T.Market.PrintPlan and T:ModuleEnabled("market") then
            T.Market:PrintPlan(tonumber((fullMsg or ""):match("[Gg][Ee][Aa][Rr][Pp][Ll][Aa][Nn]%s+([%d%.]+)")))
        else T:Print("turn on the Auction values module to use the gear plan.") end
    elseif msg == "geartree" then
        if T.Market and T.Market.GearTree then for _, line in ipairs(T.Market.GearTree()) do T:Print("%s", line) end
        else T:Print("the Auction values module is not loaded.") end
    elseif msg == "gearreport" then
        T:StartGearReport()
    elseif msg == "gearreportwindow" then
        T:ShowShare("gearreport")
    elseif msg == "gearsig" then
        if T.Market and T.Market.GearSig then for _, line in ipairs(T.Market.GearSig()) do T:Print("%s", line) end
        else T:Print("the Auction values module is not loaded.") end
    elseif msg == "gearstats" then
        if T.Market and T.Market.GearStats then for _, line in ipairs(T.Market.GearStats()) do T:Print("%s", line) end
        else T:Print("the Auction values module is not loaded.") end
    elseif msg == "cddebug" then
        if T.Cooldowns and T.Cooldowns.Debug then for _, line in ipairs(T.Cooldowns.Debug()) do T:Print("%s", line) end
        else T:Print("the Cooldowns module is not loaded.") end
    elseif msg == "tddebug" then
        if T.TargetDebuffs and T.TargetDebuffs.Debug then for _, line in ipairs(T.TargetDebuffs.Debug()) do T:Print("%s", line) end
        else T:Print("the Target debuff timeline module is not loaded.") end
    elseif msg == "judge" or msg == "score" then
        if T.GearAdvisor and T.GearAdvisor.Module and T:ModuleEnabled("gearjudge") then
            T.GearAdvisor.Module.Command((fullMsg or ""):match("^%s*%S+%s*(.*)$"))
        else T:Print("turn on the Gear scores module to use /tempus judge.") end
    elseif msg == "planprobe" then
        if T.Professions and T.Professions.Scan then for _, line in ipairs(T.Professions.Scan.Probe()) do T:Print("%s", line) end
        else T:Print("the Professions module is not loaded.") end
    elseif msg == "prof" or msg == "professions" or msg == "plan" then
        if T.Professions and T.Professions.Module and T:ModuleEnabled("professions") then
            T.Professions.Module.Command((fullMsg or ""):match("^%s*%S+%s*(.*)$"))
        else T:Print("turn on the Professions module to use /tempus prof.") end
    elseif msg == "gear" or msg == "upgrades" or msg == "deals" then
        if T.Market and T.Market.ToggleUpgrades and T:ModuleEnabled("market") then T.Market:ToggleUpgrades()
        else T:Print("turn on the Auction values module to use Gear Advisor.") end
    elseif msg == "reset" then
        T:ConfirmReset()
    elseif msg == "undo" then
        local ok, name, why = T:UndoProfileChange()
        if ok then T:Print("restored profile \"%s\" from before the last %s.", name, why or "change")
        else T:Print("nothing to undo. Undo brings back a profile after a reset or copy.") end
    elseif msg == "fpstest" or msg == "fps" then
        T:FPSTest()
    elseif msg == "cpu" then
        T:CPUCommand((fullMsg or ""):lower():match("^%s*cpu%s+(%S+)"))
    elseif msg == "perf" then
        T:PerfReport()
        T.perf, T.perfSince = {}, GetTime()
    elseif msg == "log" then
        if #T.log == 0 then T:Print("no warnings or errors this session.") end
        for _, e in ipairs(T.log) do
            T:Print("|cff888888%s|r [%s]%s %s", e.at, e.kind, e.count > 1 and (" x" .. e.count) or "", e.msg)
        end
    elseif msg == "bagdump" then
        if T.Bags and T.Bags.Dump then T.Bags:Dump() else T:Print("bags module not loaded.") end
    elseif msg == "inkdump" then
        -- Temporary: quest window textures and text colours, to see why text stays light.
        local out, SK = {}, T.Skins
        local function Name(o)
            local k = o.GetParentKey and o:GetParentKey()
            return k or (o.GetName and o:GetName()) or o:GetObjectType()
        end
        local function Walk(f, path, depth)
            if depth > 10 or (f.IsForbidden and f:IsForbidden()) or not f:IsVisible() then return end
            for _, r in ipairs({ f:GetRegions() }) do
                if r:IsVisible() then
                    local kind = r:GetObjectType()
                    if kind == "Texture" then
                        local w, h = r:GetSize()
                        local atlas = r.GetAtlas and r:GetAtlas()
                        out[#out + 1] = ("TEX %s.%s atlas=%s file=%s a=%.2f %dx%d stripped=%s parch=%s"):format(path, tostring(Name(r)),
                            tostring(atlas), tostring(r:GetTexture()), r:GetAlpha(), w, h, tostring(r.tempusStripped),
                            tostring(SK.IsParchment and SK.IsParchment(r)))
                    elseif kind == "FontString" then
                        local red, green, blue = r:GetTextColor()
                        local text = r:GetText()
                        if text and not T.issecret(text) and text ~= "" then
                            out[#out + 1] = ("TXT %s.%s color=%.2f,%.2f,%.2f font=%s \"%s\""):format(path, tostring(Name(r)),
                                red or -1, green or -1, blue or -1, tostring(r:GetFontObject() and r:GetFontObject():GetName()),
                                text:sub(1, 40))
                        end
                    end
                end
            end
            for _, c in ipairs({ f:GetChildren() }) do Walk(c, path .. "." .. tostring(Name(c)), depth + 1) end
        end
        for _, n in ipairs({ "QuestFrame", "GossipFrame" }) do
            local f = _G[n]
            if f and f:IsShown() then
                out[#out + 1] = ("WINDOW %s parchmentWindows=%s"):format(n, tostring(SK.parchmentWindows and SK.parchmentWindows[n]))
                Walk(f, n, 0)
            end
        end
        TempusDB.inkdump = out
        T:Print("%d lines recorded. /reload so they are saved to disk.", #out)
    elseif msg == "trackerdump" then
        -- Records the live objective tracker's structure so scrolling, zone folding and
        -- search can be built against what this client actually has.
        local out = {}
        local function Add(fmt, ...) out[#out + 1] = fmt:format(...) end
        local function Keys(obj, label)
            local fns, tbls, vals = {}, {}, {}
            for k, v in pairs(obj) do
                local t = type(v)
                if type(k) == "string" then
                    if t == "function" then fns[#fns + 1] = k
                    elseif t == "table" then tbls[#tbls + 1] = k
                    else vals[#vals + 1] = k .. "=" .. tostring(v) end
                end
            end
            table.sort(fns); table.sort(tbls); table.sort(vals)
            Add("%s functions: %s", label, table.concat(fns, " "))
            Add("%s tables: %s", label, table.concat(tbls, " "))
            Add("%s values: %s", label, table.concat(vals, " "))
        end
        local function Frame(f, depth, label)
            if depth > 4 or type(f) ~= "table" or not f.GetObjectType then return end
            local ok, w, h = pcall(function() return f:GetWidth(), f:GetHeight() end)
            Add("%s%s <%s> name=%s shown=%s w=%s h=%s strata=%s", ("  "):rep(depth), label, f:GetObjectType(),
                tostring(f.GetName and f:GetName()), tostring(f.IsShown and f:IsShown()),
                ok and ("%.0f"):format(w or 0) or "?", ok and ("%.0f"):format(h or 0) or "?",
                tostring(f.GetFrameStrata and f:GetFrameStrata()))
            if f.GetChildren then
                local kids = { f:GetChildren() }
                for i, kid in ipairs(kids) do
                    if i > 12 then Add("%s... %d more children", ("  "):rep(depth + 1), #kids - 12) break end
                    Frame(kid, depth + 1, "child" .. i)
                end
            end
        end
        local tr = _G.ObjectiveTrackerFrame
        Add("build=%s tracker=%s WatchFrame=%s QuestObjectiveTracker=%s Campaign=%s", tostring(select(4, GetBuildInfo())),
            tostring(tr ~= nil), tostring(_G.WatchFrame ~= nil), tostring(_G.QuestObjectiveTracker ~= nil),
            tostring(_G.CampaignQuestObjectiveTracker ~= nil))
        if tr then
            Keys(tr, "ObjectiveTrackerFrame")
            Frame(tr, 0, "ObjectiveTrackerFrame")
            if tr.ForEachModule then
                local n = 0
                tr:ForEachModule(function(module)
                    n = n + 1
                    Add("MODULE %d name=%s", n, tostring(module.GetName and module:GetName()))
                    Keys(module, "  module" .. n)
                    if module.ContentsFrame then Frame(module.ContentsFrame, 1, "ContentsFrame") end
                    if module.usedBlocks then
                        local pools = {}
                        for template, pool in pairs(module.usedBlocks) do
                            local c = 0
                            for _ in pairs(pool) do c = c + 1 end
                            pools[#pools + 1] = tostring(template) .. ":" .. c
                        end
                        Add("  usedBlocks %s", table.concat(pools, " "))
                    end
                end)
            end
        end
        for _, name in ipairs({ "QuestObjectiveTracker", "CampaignQuestObjectiveTracker", "WatchFrame", "WatchFrameLines" }) do
            local f = _G[name]
            if f then Keys(f, name) end
        end
        Add("C_QuestLog: %s", (function()
            local names = {}
            for k in pairs(C_QuestLog or {}) do names[#names + 1] = k end
            table.sort(names)
            return table.concat(names, " ")
        end)())
        TempusDB.trackerdump = out
        T:Print("%d lines recorded. /reload so they are saved to disk.", #out)
    elseif msg == "skinreport" then
        if T.Skins and T.Skins.Report then T.Skins:Report() else T:Print("the Skins module is off.") end
    elseif msg == "install" or msg == "setup" then
        T.Installer:Open()
    elseif msg == "safe" then
        -- Escape hatch: turn every module except buffs off and reload.
        for key in pairs(T.modules) do
            if key ~= "buffs" then T.db.modules[key] = false end
        end
        ReloadUI()
    elseif msg == "swing" then
        local text = T.Swing and T.Swing.lastText
        T:Print("%s", text and ("last fight: " .. text) or "no swing summary yet. Fight something for a few swings first.")
    elseif msg == "shop" then
        if T.Shopping and T.Shopping.db and T.Shopping.frame then
            T.Shopping:Command((fullMsg or ""):match("^%s*%S+%s*(.*)$"))
        else
            T:Print("the Shopping list module is off.")
        end
    elseif msg == "copychat" or msg == "selectchat" then
        if T.Chat and T.Chat.ToggleLog then T.Chat:ToggleLog() else T:Print("the Chat module is off.") end
    elseif msg == "probe" and (fullMsg or ""):lower():match("^%s*probe%s+dps") then
        local s = T:RunDPSProbe()
        T:Print("DPS probe: API %s, meter %s, enabled %s, live %s, top %s. /reload to save it.",
            tostring(s.available), tostring(s.meterAvailable), tostring(s.meterEnabled), tostring(s.live), tostring(s.top))
    elseif msg == "probe" and (fullMsg or ""):lower():match("^%s*probe%s+group") then
        if T:RunGroupProbe() then
            T:Print("group probe recorded. Now pull something with your group; a combat sample is taken automatically.")
        else
            T:Print("group probe: join a party or raid first, then run it again.")
        end
    elseif msg == "probe" and (fullMsg or ""):lower():match("^%s*probe%s+meter") then
        local lines, frames = T:RunMeterProbe()
        T:Print("damage meter probe: %d lines from %d frames. /reload so it is saved to disk.", lines, frames)
    elseif msg == "probe" and (fullMsg or ""):lower():match("^%s*probe%s+lockdown") then
        local want = (fullMsg or ""):lower():match("lockdown%s+(%a+)")
        local value = (want == "on" or want == "1") and "1" or (want == "off" or want == "0") and "0" or nil
        local get = (C_CVar and C_CVar.GetCVar) or GetCVar
        if value then
            local set = (C_CVar and C_CVar.SetCVar) or SetCVar
            local ok, err = pcall(set, "addonChatRestrictionsForced", value)
            if not ok then T:Print("could not set addonChatRestrictionsForced: %s", tostring(err)) end
        end
        local okC, cvar = pcall(get, "addonChatRestrictionsForced")
        local locked = C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown()
        T:Print("chat lockdown test: setting %s, lockdown active %s. Use '/tempus probe lockdown on' or 'off'.",
            okC and tostring(cvar) or "unreadable", tostring(locked))
    elseif msg == "probe" and (fullMsg or ""):lower():match("^%s*probe%s+chat") then
        T:RunChatProbe()
        T:Print("chat probe armed. Chat as usual, then enter a dungeon or boss fight and chat there; /reload any time to save what it saw.")
    elseif msg == "probe" and (fullMsg or ""):lower():match("^%s*probe%s+auras") then
        T:RunAuraProbe()
        T:Print("aura probe armed. Just play: 4 seconds into each fight it checks your target for debuffs, until it finds some.")
    elseif msg == "probe" and (fullMsg or ""):lower():match("^%s*probe%s+api") then
        local namespaces, globals = T:RunAPIProbe()
        T:Print(("API dump recorded: %d C_ namespaces, %d global functions. /reload so it is saved to disk."):format(namespaces, globals))
    elseif msg == "probe" and (fullMsg or ""):lower():match("^%s*probe%s+swing") then
        if T:RunSwingProbe() then
            T:Print("swing probe armed. Fight with Blizzard's swing timer (Edit Mode) shown next to ours, then /reload to save the event log.")
        else
            T:Print("swing probe stopped and cleared.")
        end
    elseif msg == "probe" and (fullMsg or ""):lower():match("^%s*probe%s+new") then
        T:RunNewProbe()
        T:Print("probe of newer client features recorded. /reload so it is saved to disk.")
    elseif msg == "probe" and (fullMsg or ""):lower():match("^%s*probe%s+net") then
        local net = T:RunNetProbe()
        if net.verdict then T:Print("%s", T.NetProbeSummary(net))
        else T:Print("net probe running: it joins and leaves two test channels (chat shows those lines) and reports in 7 seconds.") end
    elseif msg == "probe" and (fullMsg or ""):lower():match("^%s*probe%s+off") then
        if TempusDB.probe then TempusDB.probe = nil end
        T:Print("probe data cleared and login probing off.")
    elseif msg == "probe" then
        T:RunProbe(InCombatLockdown() and "combat" or "idle")
        TempusDB.probe.enabled = true   -- also record paging facts at future logins
        T:Print("probe recorded. /reload so it is saved to disk.")
    elseif msg == "debug" then
        local log = TempusDB.debug or {}
        for _, state in ipairs({ "idle", "combat" }) do
            for _, filter in ipairs({ "HELPFUL", "HARMFUL" }) do
                local r = log[state] and log[state][filter]
                T:Print("%s %s: %s", state, filter, r and ("%d via %s%s"):format(r.count, r.path, r.err and (" |cffff5050" .. r.err .. "|r") or "") or "not seen yet")
            end
        end
        if log.lastError then T:Print("last error (%s): %s", log.lastError.combat and "combat" or "idle", log.lastError.err:match("^[^\n]*")) end
    elseif msg == "help" then
        T:PrintHelp((fullMsg or ""):lower():match("^%s*help%s+(%S+)"))
    else
        T.Options:Toggle()
    end
end
