-- Tempus UI: the shared look. Every module draws its panels, borders, text and bars here.
local _, T = ...

local S = {}
T.Style = S

S.WHITE = "Interface\\Buttons\\WHITE8X8"
S.FONT = "Fonts\\FRIZQT__.TTF"
S.MEDIA = "Interface\\AddOns\\Tempus\\media\\"
S.INTER = S.MEDIA .. "fonts\\Inter-SemiBold.ttf"     -- SIL OFL, see media/fonts/Inter-LICENSE.txt
S.accent = T.accent

-- Palette of the settings window; modules reuse it so the whole UI reads as one piece.
S.C = {
    bg      = { 0.047, 0.054, 0.068, 0.97 },
    panel   = { 0.06, 0.068, 0.085, 0.92 },
    side    = { 0.065, 0.073, 0.092, 1 },
    card    = { 0.10, 0.11, 0.135, 1 },
    cardHi  = { 0.13, 0.145, 0.175, 1 },
    line    = { 1, 1, 1, 0.07 },
    edge    = { 0, 0, 0, 1 },
    text    = { 0.9, 0.92, 0.95 },
    muted   = { 0.55, 0.6, 0.68 },
}

S.barTextures = {
    { "TEMPUS", "Tempus", S.MEDIA .. "bar-tempus" },
    { "SMOOTH", "Smooth", "Interface\\TargetingFrame\\UI-StatusBar" },
    { "FLAT", "Flat", S.WHITE },
    { "RAID", "Raid", "Interface\\RaidFrame\\Raid-Bar-Hp-Fill" },
    { "SKILL", "Skill", "Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar" },
}

function S.BarTexture(key)
    for _, t in ipairs(S.barTextures) do
        if t[1] == key then return t[3] end
    end
    return S.barTextures[1][3]
end

S.fonts = {
    { S.INTER, "Inter" },
    { "Fonts\\FRIZQT__.TTF", "Friz Quadrata" }, { "Fonts\\ARIALN.TTF", "Arial Narrow" },
    { "Fonts\\MORPHEUS.TTF", "Morpheus" }, { "Fonts\\SKURRI.TTF", "Skurri" },
}

-- One physical screen pixel in UIParent units, for crisp 1px lines at any UI scale.
function S.Pixel()
    local _, h = GetPhysicalScreenSize()
    local scale = UIParent:GetEffectiveScale()
    if not h or h == 0 or not scale or scale == 0 then return 1 end
    return 768 / h / scale
end

----------------------------------------------------------------------------------------
-- Primitives
----------------------------------------------------------------------------------------
function S.CreateBorder(parent, layer, sublevel)
    local border = { parent = parent }
    for _, side in ipairs({ "top", "bottom", "left", "right" }) do
        local t = parent:CreateTexture(nil, layer or "OVERLAY", nil, sublevel or 5)
        t:SetTexture(S.WHITE)
        t.tempus = true         -- skins never strip Tempus's own art
        border[side] = t
    end
    function border:SetThickness(n, target)
        target = target or self.parent
        local t, b, l, r = self.top, self.bottom, self.left, self.right
        for _, tex in ipairs({ t, b, l, r }) do tex:ClearAllPoints() end
        t:SetPoint("TOPLEFT", target, "TOPLEFT", -n, n); t:SetPoint("TOPRIGHT", target, "TOPRIGHT", n, n); t:SetHeight(n)
        b:SetPoint("BOTTOMLEFT", target, "BOTTOMLEFT", -n, -n); b:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", n, -n); b:SetHeight(n)
        l:SetPoint("TOPLEFT", target, "TOPLEFT", -n, 0); l:SetPoint("BOTTOMLEFT", target, "BOTTOMLEFT", -n, 0); l:SetWidth(n)
        r:SetPoint("TOPRIGHT", target, "TOPRIGHT", n, 0); r:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", n, 0); r:SetWidth(n)
    end
    -- A 1px line just inside the target instead of around it.
    function border:SetInside(target)
        target = target or self.parent
        local t, b, l, r = self.top, self.bottom, self.left, self.right
        for _, tex in ipairs({ t, b, l, r }) do tex:ClearAllPoints() end
        t:SetPoint("TOPLEFT", target, "TOPLEFT", 1, -1); t:SetPoint("TOPRIGHT", target, "TOPRIGHT", -1, -1); t:SetHeight(1)
        b:SetPoint("BOTTOMLEFT", target, "BOTTOMLEFT", 1, 1); b:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", -1, 1); b:SetHeight(1)
        l:SetPoint("TOPLEFT", target, "TOPLEFT", 1, -2); l:SetPoint("BOTTOMLEFT", target, "BOTTOMLEFT", 1, 2); l:SetWidth(1)
        r:SetPoint("TOPRIGHT", target, "TOPRIGHT", -1, -2); r:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", -1, 2); r:SetWidth(1)
    end
    function border:SetColor(r, g, b, a)
        for _, tex in ipairs({ self.top, self.bottom, self.left, self.right }) do tex:SetVertexColor(r, g, b, a or 1) end
    end
    function border:SetShown(shown)
        for _, tex in ipairs({ self.top, self.bottom, self.left, self.right }) do tex:SetShown(shown) end
    end
    return border
end

function S.SetGradient(tex, orientation, r1, g1, b1, a1, r2, g2, b2, a2)
    if CreateColor and pcall(tex.SetGradient, tex, orientation, CreateColor(r1, g1, b1, a1), CreateColor(r2, g2, b2, a2)) then
        return
    end
    if tex.SetGradientAlpha then tex:SetGradientAlpha(orientation, r1, g1, b1, a1, r2, g2, b2, a2) end
end

-- A soft glow around `frame`, reaching `pad` px outside it (media/glow.tga, sliced so its
-- corners keep their shape at any size). Hidden until shown; nil where slicing is missing.
function S.Glow(frame, pad, layer, sub)
    local g = frame:CreateTexture(nil, layer or "BACKGROUND", nil, sub or -8)
    g.tempus = true
    g:SetTexture(S.MEDIA .. "glow")
    g:SetPoint("TOPLEFT", -pad, pad)
    g:SetPoint("BOTTOMRIGHT", pad, -pad)
    if not (g.SetTextureSliceMargins and pcall(g.SetTextureSliceMargins, g, 16, 16, 16, 16)) then
        g:Hide()
        return nil
    end
    if g.SetTextureSliceMode and Enum and Enum.UITextureSliceMode then
        pcall(g.SetTextureSliceMode, g, Enum.UITextureSliceMode.Stretched)
    end
    g:Hide()
    return g
end

-- Accent-coloured things register here so a colour change repaints them without a reload.
-- Textures and text made with T.accent itself register on their own; copies with an alpha
-- or a darkening go through S.Accent. S.OnAccent runs a function now and on every change.
local accented = setmetatable({}, { __mode = "k" })
local accentFns = {}

local function PaintAccent(obj, spec)
    local c = spec.second and T.SecondColor and T:SecondColor() or T.accent
    local m = spec.mul or 1
    if spec.text then obj:SetTextColor(c[1] * m, c[2] * m, c[3] * m)
    else obj:SetVertexColor(c[1] * m, c[2] * m, c[3] * m, spec.alpha or 1) end
end

function S.Accent(obj, alpha, mul)
    local spec = { alpha = alpha, mul = mul, text = obj.SetTextColor and not obj.SetVertexColor }
    accented[obj] = spec
    PaintAccent(obj, spec)
    return obj
end

-- Like S.Accent, but painted in the second colour the person picked (Appearance), or the
-- accent while the second colour is off.
function S.Second(obj, alpha, mul)
    local spec = { alpha = alpha, mul = mul, second = true, text = obj.SetTextColor and not obj.SetVertexColor }
    accented[obj] = spec
    PaintAccent(obj, spec)
    return obj
end

function S.OnAccent(fn)
    accentFns[#accentFns + 1] = fn
    fn()
end

function S.RefreshAccent()
    if T.loginAt and GetTime() - T.loginAt < 20 and T.Log then
        T:Log("accent", ("+%.1fs repaint from %s"):format(GetTime() - T.loginAt, (debugstack(2, 1, 0) or "?"):match("([%w_]+%.lua:%d+)") or "?"))
    end
    for obj, spec in pairs(accented) do PaintAccent(obj, spec) end
    if S.Theme and S.Theme() == "TEMPUS" then S.ApplyTheme() end      -- accent-tinted edges
    for _, fn in ipairs(accentFns) do pcall(fn) end
end

function S.Tex(parent, layer, color, sub)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub or 0)
    t:SetTexture(S.WHITE)
    if color then t:SetVertexColor(color[1], color[2], color[3], color[4] or 1) end
    if color == T.accent then accented[t] = { alpha = 1 } end
    return t
end

function S.Text(parent, size, color, flags, font)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(font or S.FONT, size or 12, flags or "")
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 0.8)
    color = color or S.C.text
    fs:SetTextColor(color[1], color[2], color[3])
    fs:SetJustifyH("LEFT")
    if color == T.accent then accented[fs] = { text = true } end
    return fs
end

-- Font from the active profile, with outline handling and a safe fallback.
function S.ApplyFont(fs, size, font, outline)
    local db = T.db or {}
    outline = outline or db.fontOutline or "OUTLINE"
    if outline == "NONE" then outline = "" end
    if not fs:SetFont(font or db.font or S.FONT, size, outline) then
        fs:SetFont(S.FONT, size, outline)
    end
    fs:SetShadowColor(0, 0, 0, 0.9)
    fs:SetShadowOffset(1, -1)
end

----------------------------------------------------------------------------------------
-- Themes. T.db.theme (TEMPUS | MODERN | GLOSS | CLASSIC | FLAT) restyles every Backdrop and
-- StatusBar through one registry, live, with no reload:
--   TEMPUS  Modern with an accent-tinted edge, a soft accent glow and a faint top sheen
--   MODERN  crisp 1px edge, soft shadow, faint inner line
--   GLOSS   Modern plus a glassy highlight over the top half
--   CLASSIC thicker warm Blizzard-style border, no shadow or inner line
--   FLAT    no shadow, inner line or decorative edge
-- An edge a module has coloured on purpose (class, dispel, target highlight) always stays
-- visible, so a functional highlight never disappears with the theme.
----------------------------------------------------------------------------------------
function S.Theme()
    local theme = T.db and T.db.theme
    if theme == "TEMPUS" or theme == "GLOSS" or theme == "CLASSIC" or theme == "FLAT" then return theme end
    return "MODERN"
end

S.backdrops = setmetatable({}, { __mode = "k" })
S.statusBars = setmetatable({}, { __mode = "k" })

local CLASSIC_EDGE = { 0.62, 0.52, 0.32 }
local GLOW_ALPHA, GLOW_FUNCTIONAL, TINT_ALPHA = 0.16, 0.45, 0.35

-- Themes that draw the shadow and inner line.
function S.Modern(theme)
    theme = theme or S.Theme()
    return theme == "MODERN" or theme == "GLOSS" or theme == "TEMPUS"
end

local function IsNeutral(c)
    return c[1] <= 0.05 and c[2] <= 0.05 and c[3] <= 0.05
end

function S.ApplyTheme()
    for frame in pairs(S.backdrops) do
        if frame.tempusBackdrop then frame.tempusBackdrop:Refresh() end
    end
    for bar in pairs(S.statusBars) do
        if bar.tempusGloss then bar:RefreshTheme() end
    end
end

-- The signature panel: dark fill, 1px black edge, soft outer shadow, optional inner line.
-- Returns a handle so callers can recolour the edge (e.g. class or dispel colours).
function S.Backdrop(frame, opts)
    opts = opts or {}
    if frame.tempusBackdrop then return frame.tempusBackdrop end
    local h = { frame = frame, edgeColor = { 0, 0, 0, 1 }, hidden = false,
        wantShadow = opts.shadow ~= false, wantInner = opts.inner ~= false }
    local fill = opts.fill or S.C.panel
    h.shadow = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
    h.shadow:SetTexture(S.WHITE)
    h.shadow.tempus = true
    h.shadow:SetPoint("TOPLEFT", -3, 3)
    h.shadow:SetPoint("BOTTOMRIGHT", 3, -3)
    h.shadow:SetVertexColor(0, 0, 0, 0.45)
    h.fill = frame:CreateTexture(nil, "BACKGROUND", nil, -7)
    h.fill:SetTexture(S.WHITE)
    h.fill.tempus = true
    h.fill:SetAllPoints(frame)
    h.fill:SetVertexColor(fill[1], fill[2], fill[3], fill[4] or 1)
    h.edge = S.CreateBorder(frame, "BACKGROUND", -6)
    h.edge:SetThickness(1, frame)
    h.thickness = 1
    h.edge:SetColor(0, 0, 0, 1)
    if h.wantInner then
        h.inner = S.CreateBorder(frame, "BORDER", -8)
        h.inner:SetInside(frame)
        h.inner:SetColor(1, 1, 1, 0.06)
    end
    h.gloss = frame:CreateTexture(nil, "BACKGROUND", nil, -6)
    h.gloss:SetTexture(S.WHITE)
    h.gloss.tempus = true
    h.gloss:SetPoint("TOPLEFT", frame)
    h.gloss:SetPoint("TOPRIGHT", frame)
    h.gloss:SetPoint("BOTTOM", frame, "CENTER")
    S.SetGradient(h.gloss, "VERTICAL", 1, 1, 1, 0, 1, 1, 1, 0.12)
    h.gloss:Hide()
    -- Tempus theme: a faint light falling from the top edge, and a soft glow outside the panel.
    h.sheen = frame:CreateTexture(nil, "BACKGROUND", nil, -6)
    h.sheen:SetTexture(S.WHITE)
    h.sheen.tempus = true
    h.sheen:SetPoint("TOPLEFT", frame)
    h.sheen:SetPoint("TOPRIGHT", frame)
    h.sheen:SetPoint("BOTTOM", frame, "CENTER")
    S.SetGradient(h.sheen, "VERTICAL", 1, 1, 1, 0, 1, 1, 1, 0.045)
    h.sheen:Hide()
    if h.wantShadow then h.glow = S.Glow(frame, 12, "BACKGROUND", -8) end

    function h:Refresh()
        local theme = self.previewTheme or S.Theme()
        local c = self.edgeColor
        local functional = not IsNeutral(c)
        local shown = not self.hidden
        local modern = S.Modern(theme)
        local tempus = theme == "TEMPUS"
        self.fill:SetShown(shown)
        self.shadow:SetShown(shown and self.wantShadow and modern)
        if self.inner then self.inner:SetShown(shown and modern) end
        self.gloss:SetShown(shown and theme == "GLOSS")
        self.sheen:SetShown(shown and tempus)
        if self.glow then
            self.glow:SetShown(shown and tempus)
            local a = T.accent
            if functional then self.glow:SetVertexColor(c[1], c[2], c[3], GLOW_FUNCTIONAL)
            else self.glow:SetVertexColor(a[1], a[2], a[3], GLOW_ALPHA) end
        end
        local edgeShown = shown and (theme ~= "FLAT" or functional)
        self.edge:SetShown(edgeShown)
        local thickness = theme == "CLASSIC" and 2 or 1
        if self.thickness ~= thickness then
            self.thickness = thickness
            self.edge:SetThickness(thickness, self.frame)
        end
        if tempus and not functional then
            local a = T.accent
            self.edge:SetColor(a[1] * 0.8, a[2] * 0.8, a[3] * 0.8, TINT_ALPHA)
        elseif theme == "CLASSIC" then
            if functional then
                self.edge:SetColor(c[1], c[2], c[3], c[4])
            else
                self.edge:SetColor(CLASSIC_EDGE[1], CLASSIC_EDGE[2], CLASSIC_EDGE[3], 1)
            end
        else
            self.edge:SetColor(c[1], c[2], c[3], c[4])
        end
    end
    function h:SetEdgeColor(r, g, b, a)
        self.edgeColor[1], self.edgeColor[2], self.edgeColor[3], self.edgeColor[4] = r, g, b, a or 1
        self:Refresh()
    end
    function h:SetFillColor(r, g, b, a) self.fill:SetVertexColor(r, g, b, a or 1) end
    function h:SetShown(shown)
        self.hidden = not shown
        self:Refresh()
    end
    frame.tempusBackdrop = h
    S.backdrops[frame] = true
    h:Refresh()
    return h
end

-- A styled status bar with background, used by unit frames, cast bars and the info bar.
function S.StatusBar(parent, texture)
    local bar = CreateFrame("StatusBar", nil, parent)
    bar:SetStatusBarTexture(S.BarTexture(texture or (T.db and T.db.barTexture)))
    bar.bg = bar:CreateTexture(nil, "BACKGROUND")
    bar.bg:SetAllPoints()
    bar.bg:SetTexture(S.BarTexture(texture or (T.db and T.db.barTexture)))
    bar.bg:SetVertexColor(0.08, 0.09, 0.11, 0.9)
    -- Glassy highlight for the Gloss theme, over the top half of the bar.
    bar.tempusGloss = bar:CreateTexture(nil, "OVERLAY", nil, 6)
    bar.tempusGloss:SetTexture(S.WHITE)
    bar.tempusGloss.tempus = true
    bar.tempusGloss:SetPoint("TOPLEFT", bar)
    bar.tempusGloss:SetPoint("TOPRIGHT", bar)
    bar.tempusGloss:SetPoint("BOTTOM", bar, "CENTER")
    S.SetGradient(bar.tempusGloss, "VERTICAL", 1, 1, 1, 0, 1, 1, 1, 0.16)
    -- Tempus theme: the fill deepens toward its leading edge.
    bar.tempusShade = bar:CreateTexture(nil, "OVERLAY", nil, 5)
    bar.tempusShade:SetTexture(S.WHITE)
    bar.tempusShade.tempus = true
    bar.tempusShade:SetAllPoints(bar:GetStatusBarTexture() or bar)
    S.SetGradient(bar.tempusShade, "HORIZONTAL", 0, 0, 0, 0, 0, 0, 0, 0.22)
    function bar:RefreshTheme()
        local theme = S.Theme()
        self.tempusGloss:SetShown(theme == "GLOSS")
        self.tempusShade:SetShown(theme == "TEMPUS")
    end
    S.statusBars[bar] = true
    bar:RefreshTheme()
    return bar
end

----------------------------------------------------------------------------------------
-- Motion. All of it works on secret values: bars animate through the StatusBar's own
-- interpolation, so Lua never reads or compares the health it shows.
----------------------------------------------------------------------------------------
local INTERP = Enum and Enum.StatusBarInterpolation
S.SMOOTH = INTERP and INTERP.ExponentialEaseOut
S.IMMEDIATE = INTERP and INTERP.Immediate

-- A "recent damage" bar under `bar`: the main bar jumps, this one eases after it, so a hit
-- shows as a chunk that drains away. After a heal it sits under the main fill, unseen.
-- Returns nil when this client cannot interpolate bars.
function S.LagBar(bar)
    if not S.SMOOTH then return nil end
    if bar.tempusLag then return bar.tempusLag end
    local lag = CreateFrame("StatusBar", nil, bar)
    lag:SetAllPoints(bar)
    lag:SetFrameLevel(math.max(0, bar:GetFrameLevel() - 1))
    lag:SetStatusBarTexture(S.BarTexture(T.db and T.db.barTexture))
    lag:SetStatusBarColor(0.85, 0.25, 0.2, 0.75)
    lag:Hide()
    bar.tempusLag = lag
    -- Draw the main bar's background under the lag bar, not over it.
    if bar.bg then bar.bg:SetParent(lag); bar.bg:SetDrawLayer("BACKGROUND", -1) end
    return lag
end

-- The bar now shows a different unit: its lag bar jumps with the next value instead of
-- draining from the old unit's health.
function S.SnapLag(bar)
    bar.tempusSnap = true
end

-- Sets a bar's value. With `lag` on, the bar jumps and its lag bar eases after it; otherwise
-- `smooth` eases the bar itself. Values may be secret.
function S.SetBar(bar, v, smooth, lag)
    local lagBar = bar.tempusLag
    if lag and lagBar and S.IMMEDIATE then
        local snap = bar.tempusSnap or not lagBar:IsShown()
        bar.tempusSnap = nil
        if not lagBar:IsShown() then lagBar:Show() end
        local level = math.max(0, bar:GetFrameLevel() - 1)
        if lagBar:GetFrameLevel() ~= level then lagBar:SetFrameLevel(level) end
        lagBar:SetMinMaxValues(bar:GetMinMaxValues())
        if pcall(bar.SetValue, bar, v, S.IMMEDIATE)
            and pcall(lagBar.SetValue, lagBar, v, snap and S.IMMEDIATE or S.SMOOTH) then return end
    elseif lagBar and lagBar:IsShown() then
        lagBar:Hide()
    end
    if smooth and S.SMOOTH and pcall(bar.SetValue, bar, v, S.SMOOTH) then return end
    bar:SetValue(v)
end

local function Animations()
    return not (T.db and T.db.animate == false)
end

-- Fades a frame in each time it is shown.
function S.FadeIn(frame, duration)
    if frame.tempusFade or not frame.CreateAnimationGroup then return end
    local ag = frame:CreateAnimationGroup()
    local a = ag:CreateAnimation("Alpha")
    a:SetFromAlpha(0)
    a:SetToAlpha(1)
    a:SetDuration(duration or 0.15)
    if a.SetSmoothing then a:SetSmoothing("OUT") end
    frame.tempusFade = ag
    frame:HookScript("OnShow", function()
        if Animations() then ag:Stop(); ag:Play() end
    end)
end

-- A looping alpha pulse between `high` and `low` on a texture or frame. Returns a handle
-- with :SetActive(on); nothing plays while animations are switched off.
function S.Pulse(region, high, low, period)
    local ag = region:CreateAnimationGroup()
    ag:SetLooping("BOUNCE")
    local a = ag:CreateAnimation("Alpha")
    a:SetFromAlpha(high or 1)
    a:SetToAlpha(low or 0.25)
    a:SetDuration((period or 1.2) / 2)
    if a.SetSmoothing then a:SetSmoothing("IN_OUT") end
    local h = { ag = ag, region = region }
    function h:SetActive(on)
        on = on and Animations()
        if on and not self.ag:IsPlaying() then self.ag:Play()
        elseif not on and self.ag:IsPlaying() then self.ag:Stop() end
    end
    return h
end

-- A one-shot flash: `region` (normally invisible) lights up twice, then goes dark again.
function S.Flash(region)
    region:SetAlpha(0)
    local ag = region:CreateAnimationGroup()
    for i = 1, 2 do
        local up = ag:CreateAnimation("Alpha")
        up:SetFromAlpha(0); up:SetToAlpha(1); up:SetDuration(0.12); up:SetOrder(i * 2 - 1)
        local down = ag:CreateAnimation("Alpha")
        down:SetFromAlpha(1); down:SetToAlpha(0); down:SetDuration(0.3); down:SetOrder(i * 2)
    end
    return function()
        if Animations() then ag:Stop(); ag:Play() end
    end
end

-- A step colour curve for UnitHealthPercent: `c` below `threshold` percent, `off` above
-- (default: `c` fully transparent). Lets a secret health value drive a texture's visibility
-- without Lua comparing it.
function S.ThresholdCurve(threshold, c, off)
    if not T.Num(threshold) or threshold <= 0
        or not (C_CurveUtil and C_CurveUtil.CreateColorCurve and Enum and Enum.LuaCurveType) then return end
    local ok, curve = pcall(function()
        local curve = C_CurveUtil.CreateColorCurve()
        curve:SetType(Enum.LuaCurveType.Step)
        curve:AddPoint(0, CreateColor(c[1], c[2], c[3], 1))
        off = off or { c[1], c[2], c[3], 0 }
        curve:AddPoint(threshold / 100, CreateColor(off[1], off[2], off[3], off[4] or 0))
        return curve
    end)
    return ok and curve or nil
end

----------------------------------------------------------------------------------------
-- Greying icons while on cooldown. In combat this client can hide cooldown numbers from
-- addons (secret values), so there are three ways to decide, best first: the plain
-- numbers, the plain isActive / isOnGCD flags, then a duration object evaluated through
-- a curve, which never lets Lua see the time.
----------------------------------------------------------------------------------------
S.GCD_MAX = 1.6     -- anything this short or shorter is the global cooldown: no grey

local function PlainBool(v) return not T.issecret(v) and type(v) == "boolean" end

-- true = on a real cooldown, false = ready (or only the global cooldown), nil = can't tell.
function S.CooldownDown(start, duration, isActive, onGCD, now)
    if T.Num(start) and T.Num(duration) then
        return duration > S.GCD_MAX and start + duration > (now or GetTime())
    end
    if PlainBool(isActive) then
        if not isActive then return false end
        if PlainBool(onGCD) then return not onGCD end
    end
    return nil
end

local greyCurve, tintCurve
local function GreyCurves()
    if greyCurve ~= nil then return end
    greyCurve, tintCurve = false, false
    if not (C_CurveUtil and Enum and Enum.LuaCurveType) then return end
    if C_CurveUtil.CreateCurve then
        local ok, c = pcall(function()
            local c = C_CurveUtil.CreateCurve()
            c:SetType(Enum.LuaCurveType.Step)
            c:AddPoint(0, 0)
            c:AddPoint(S.GCD_MAX, 1)
            return c
        end)
        if ok and c then greyCurve = c end
    end
    if C_CurveUtil.CreateColorCurve then
        local ok, c = pcall(function()
            local c = C_CurveUtil.CreateColorCurve()
            c:SetType(Enum.LuaCurveType.Step)
            c:AddPoint(0, CreateColor(1, 1, 1, 1))
            c:AddPoint(S.GCD_MAX, CreateColor(0.42, 0.42, 0.42, 1))
            return c
        end)
        if ok and c then tintCurve = c end
    end
end

-- Grey `tex` from a duration object without reading its (secret) time. The result is a
-- snapshot: call it again as time passes. allowTint: when desaturation can't take a secret
-- value, darken with the vertex colour instead (only for icons Blizzard doesn't colour).
-- Returns true when it worked.
function S.GreyFromDuration(tex, dur, allowTint)
    if not (tex and dur) then return false end
    GreyCurves()
    if greyCurve and tex.SetDesaturation and not tex.tempusNoSecretDesat then
        local ok = pcall(function() tex:SetDesaturation(dur:EvaluateRemainingDuration(greyCurve)) end)
        if ok then return true end
        tex.tempusNoSecretDesat = true
    end
    if allowTint and tintCurve then
        local ok = pcall(function()
            local color = dur:EvaluateRemainingDuration(tintCurve)
            tex:SetVertexColor(color:GetRGB())
        end)
        if ok then tex.tempusTinted = true return true end
    end
    return false
end

-- Plain (non-secret) grey on or off, undoing any curve tint.
function S.SetGrey(tex, down)
    if not tex then return end
    if tex.tempusTinted then tex.tempusTinted = nil; tex:SetVertexColor(1, 1, 1) end
    tex:SetDesaturated(down and true or false)
end

function S.ClassColor(class)
    local cc = class and (CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS)[class]
    if cc then return cc.r, cc.g, cc.b end
    return 0.6, 0.6, 0.6
end

-- A unit's class colour while the client keeps its class secret: in battlegrounds an enemy
-- player's class token is secret, though UnitIsPlayer still answers. The game turns the secret
-- token into a colour itself (C_ClassColor), and the values only ever go to a widget setter:
-- never compare them or do arithmetic on them. Returns true, r, g, b, or false when the class
-- is readable (use S.ClassColor) or no colour could be made.
function S.SecretClassColor(unit)
    if not (UnitClass and C_ClassColor and C_ClassColor.GetClassColor) then return false end
    local ok, _, class = pcall(UnitClass, unit)
    if not ok or not T.issecret(class) then return false end
    local okC, r, g, b = pcall(function()
        local c = C_ClassColor.GetClassColor(class)
        return c.r, c.g, c.b
    end)
    if not okC then return false end
    return true, r, g, b
end

----------------------------------------------------------------------------------------
-- The one hidden parent for Blizzard frames Tempus replaces. Edit Mode and managed
-- containers call layout methods on a frame's parent (Layout, MarkDirty,
-- CheckForLayoutChange...); a plain hidden frame lacks them and errors. Unknown
-- method-style names (Capitalised) answer with a no-op; fields stay nil.
----------------------------------------------------------------------------------------
do
    local hp = CreateFrame("Frame", "TempusHiddenParent", UIParent)
    hp:Hide()
    local mt = getmetatable(hp)
    local methods = mt and mt.__index
    local nop = function() end
    if type(methods) == "table" then
        pcall(setmetatable, hp, {
            __index = function(_, k)
                local v = methods[k]
                if v ~= nil then return v end
                if type(k) == "string" and k:find("^%u") then return nop end
            end,
        })
    end
    S.HiddenParent = hp
end

