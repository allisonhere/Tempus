-- Tempus UI: settings widget kit. Self-contained, so every page looks the same.
local _, T = ...
local S = T.Style

local UI = {}
T.UI = UI

local WHITE, FONT = S.WHITE, S.FONT
local AC = T.accent
local C = S.C
UI.WIN_W, UI.WIN_H, UI.SIDE_W = 860, 600, 196
local CONTENT_W = UI.WIN_W - UI.SIDE_W - 14
local COL_W, COL_GAP, MARGIN = 280, 22, 20
UI.COL_W = COL_W
local rowGap = 7

-- Settings frames are cached. Keep one theme for the session, even on a profile switch.
function UI.SettingsTheme()
    return TempusDB and TempusDB.settingsTheme == "CLASSIC" and "CLASSIC" or "ROYAL"
end

function UI.LoadSettingsTheme()
    UI.royal = UI.SettingsTheme() == "ROYAL"
    MARGIN = UI.royal and 20 or 22
    rowGap = UI.royal and 7 or 12
end
UI.royal = true

----------------------------------------------------------------------------------------
-- Primitives
----------------------------------------------------------------------------------------
local function Tex(parent, layer, color, sub)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub or 0)
    t:SetTexture(WHITE)
    if color then t:SetVertexColor(color[1], color[2], color[3], color[4] or 1) end
    if color == AC then S.Accent(t, 1) end
    return t
end

local function Text(parent, size, color, flags)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT, size or 12, flags or "")
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 0.8)
    color = color or C.text
    fs:SetTextColor(color[1], color[2], color[3])
    fs:SetJustifyH("LEFT")
    if color == AC then S.Accent(fs) end
    return fs
end

local function Border(frame, color)
    local b = S.CreateBorder(frame, "BORDER", 0)
    b:SetThickness(1, frame)
    color = color or C.line
    b:SetColor(color[1], color[2], color[3], color[4] or 1)
    return b
end

local function Tooltip(frame, title, body)
    if not body then return end
    frame:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(title, 1, 1, 1)
        GameTooltip:AddLine(body, C.muted[1] + 0.2, C.muted[2] + 0.2, C.muted[3] + 0.2, true)
        GameTooltip:Show()
    end)
    frame:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

local function Changed()
    T:ApplySettings()
end

local function FlatButton(parent, label, w, h, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w or 120, h or 24)
    local royalButtons = "Interface\\AddOns\\Tempus\\media\\royal\\"
    if UI.royal then
        b.bg = Tex(b, "BACKGROUND", {1,1,1,1})
        b.bg:SetTexture(royalButtons .. "button-normal.tga")
        b.bg:SetAllPoints()
        if b.bg.SetTextureSliceMargins then
            pcall(b.bg.SetTextureSliceMargins,b.bg,16,12,16,12)
        end
        b.border = Border(b, { 0.63, 0.47, 0.28, 0.8 })
        local topLine = Tex(b, "BORDER", { 0.94, 0.72, 0.42, 0.4 })
        topLine:SetHeight(1)
        topLine:SetPoint("TOPLEFT", 3, -2)
        topLine:SetPoint("TOPRIGHT", -3, -2)
        local lowerSheen = Tex(b, "BACKGROUND", {0.32, 0.15, 0.45, 0.28})
        lowerSheen:SetPoint("TOPLEFT", 2, -2)
        lowerSheen:SetPoint("BOTTOMRIGHT", -2, 2)
    else
        b.bg = Tex(b, "BACKGROUND", C.card)
        b.bg:SetAllPoints()
        b.border = Border(b, { 1, 1, 1, 0.1 })
    end
    b.text = Text(b, 11, C.text)
    b.text:SetPoint("CENTER")
    b.text:SetJustifyH("CENTER")
    b.text:SetText(label)
    if UI.royal then
        b:SetScript("OnEnter", function(self)
            self.bg:SetTexture(royalButtons .. "button-hover.tga")
            self.border:SetColor(0.95, 0.75, 0.43, 1)
        end)
        b:SetScript("OnLeave", function(self)
            self.bg:SetTexture(royalButtons .. "button-normal.tga")
            if not self.active then self.border:SetColor(0.63, 0.47, 0.28, 0.8) end
        end)
        b:SetScript("OnMouseDown", function(self)
            self.bg:SetTexture(royalButtons .. "button-pressed.tga")
            self.text:SetPoint("CENTER", 1, -1)
        end)
        b:SetScript("OnMouseUp", function(self)
            self.bg:SetTexture(royalButtons .. "button-hover.tga")
            self.text:SetPoint("CENTER", 0, 0)
        end)
    else
        b:SetScript("OnEnter", function(self)
            self.bg:SetVertexColor(C.cardHi[1], C.cardHi[2], C.cardHi[3])
            self.border:SetColor(AC[1], AC[2], AC[3], 0.8)
        end)
        b:SetScript("OnLeave", function(self)
            local bg = self.restBg or C.card
            self.bg:SetVertexColor(bg[1], bg[2], bg[3])
            if not self.active then
                local c = self.restBorder
                if c then self.border:SetColor(c[1], c[2], c[3], c[4]) else self.border:SetColor(1, 1, 1, 0.1) end
            end
        end)
        b:SetScript("OnMouseDown", function(self) self.text:SetPoint("CENTER", 1, -1) end)
        b:SetScript("OnMouseUp", function(self) self.text:SetPoint("CENTER", 0, 0) end)
    end
    b:SetScript("OnClick", function(self, ...)
        PlaySound(SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856)
        if onClick then onClick(self, ...) end
    end)
    function b:SetActive(on)
        self.active = on
        if on then
            if UI.royal then
                self.border:SetColor(0.95, 0.75, 0.43, 1)
                self.text:SetTextColor(0.98, 0.87, 0.68)
            else
                self.border:SetColor(AC[1], AC[2], AC[3], 1)
                self.text:SetTextColor(AC[1], AC[2], AC[3])
            end
        else
            local c = self.restBorder
            if c then self.border:SetColor(c[1], c[2], c[3], c[4]) else self.border:SetColor(1, 1, 1, 0.1) end
            self.text:SetTextColor(C.text[1], C.text[2], C.text[3])
        end
    end
    return b
end

local function StyledEditBox(parent, w, h)
    local e = CreateFrame("EditBox", nil, parent)
    e:SetSize(w, h or 24)
    e:SetAutoFocus(false)
    e:SetFont(FONT, 12, "")
    e:SetTextColor(C.text[1], C.text[2], C.text[3])
    e:SetTextInsets(8, 8, 0, 0)
    if UI.royal then
        local bg = Tex(e, "BACKGROUND", { 0.095, 0.06, 0.12, 1 })
        bg:SetAllPoints()
        local border = Border(e, { 0.57, 0.42, 0.25, 0.75 })
        e:SetScript("OnEditFocusGained", function() border:SetColor(AC[1], AC[2], AC[3], 0.9) end)
        e:SetScript("OnEditFocusLost", function() border:SetColor(0.57,0.42,0.25,0.75) end)
    else
        local bg = Tex(e, "BACKGROUND", { 0.03, 0.035, 0.045, 1 })
        bg:SetAllPoints()
        local border = Border(e, { 1, 1, 1, 0.12 })
        e:SetScript("OnEditFocusGained", function() border:SetColor(AC[1], AC[2], AC[3], 0.9) end)
        e:SetScript("OnEditFocusLost", function() border:SetColor(1, 1, 1, 0.12) end)
    end
    e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    return e
end

----------------------------------------------------------------------------------------
-- Dropdown menu (shared popup)
----------------------------------------------------------------------------------------
-- Samples are read-only: browsing an option never changes the saved appearance.
local previewKinds = { barTexture = true, font = true, fontOutline = true, theme = true, accent = true }
local function Preview(parent, kind, value, right)
    if not parent.choicePreview and not kind then return end
    local sample = parent.choicePreview
    if not sample then
        sample = CreateFrame("Frame", nil, parent)
        sample:SetSize(84, 16)
        sample.texture = Tex(sample, "ARTWORK")
        sample.texture:SetAllPoints()
        sample.text = Text(sample, 12)
        sample.text:SetAllPoints()
        parent.choicePreview = sample
    end
    sample:ClearAllPoints()
    sample:SetPoint("RIGHT", parent, "RIGHT", right or -8, 0)
    sample:SetShown(kind ~= nil)
    if not kind then return end
    sample.texture:Hide()
    sample.text:Hide()
    if sample.panel then sample.panel:Hide() end
    if kind == "barTexture" or kind == "accent" then
        sample.texture:SetTexture(kind == "barTexture" and S.BarTexture(value) or WHITE)
        local c = kind == "accent" and T:AccentColor(value) or AC
        sample.texture:SetVertexColor(c[1], c[2], c[3], 1)
        sample.texture:Show()
    elseif kind == "font" or kind == "fontOutline" then
        local font = kind == "font" and value or (T.db.font or FONT)
        local outline = kind == "fontOutline" and value or (T.db.fontOutline or "NONE")
        if not sample.text:SetFont(font, 12, outline == "NONE" and "" or outline) then
            sample.text:SetFont(FONT, 12, "")
        end
        sample.text:SetShadowOffset(outline == "NONE" and 1 or 0, outline == "NONE" and -1 or 0)
        sample.text:SetText("Aa 12:34")
        sample.text:Show()
    elseif kind == "theme" then
        if not sample.panel then
            sample.panel = CreateFrame("Frame", nil, sample)
            sample.panel:SetAllPoints()
            sample.backdrop = S.Backdrop(sample.panel)
        end
        sample.backdrop.previewTheme = value
        sample.backdrop:Refresh()
        sample.panel:Show()
    end
end

local menu, catcher

local function CloseMenu()
    if menu then menu:Hide() end
    if catcher then catcher:Hide() end
end

local function OpenMenu(owner, items, onPick, current, preview)
    if not menu then
        catcher = CreateFrame("Button", nil, UIParent)
        catcher:SetAllPoints(UIParent)
        catcher:SetFrameStrata("FULLSCREEN")
        catcher:SetScript("OnClick", CloseMenu)
        menu = CreateFrame("Frame", nil, UIParent)
        menu:SetFrameStrata("FULLSCREEN_DIALOG")
        menu.bg = Tex(menu, "BACKGROUND", { 0.07, 0.08, 0.1, 1 })
        menu.bg:SetAllPoints()
        local menuBorder = Border(menu)
        S.OnAccent(function() menuBorder:SetColor(AC[1], AC[2], AC[3], 0.6) end)
        menu.rows = {}
    end
    local rowH = 22
    -- A long list is laid out in several columns instead of scrolling: the mouse wheel does nothing here.
    local maxRows = math.max(4, math.floor((UIParent:GetHeight() * 0.7) / rowH))
    local perCol = math.min(#items, maxRows)
    local cols = math.max(1, math.ceil(#items / perCol))
    perCol = math.max(1, math.ceil(#items / cols))
    menu.items, menu.current, menu.onPick = items, current, onPick

    -- Wide enough for the longest label in the whole list.
    local width = math.max(owner:GetWidth(), 140)
    local probe = menu.probe or menu:CreateFontString(nil, "OVERLAY")
    menu.probe = probe
    probe:SetFont(S.FONT, 11, "")
    probe:Hide()
    for _, item in ipairs(items) do
        probe:SetText(item[2])
        width = math.max(width, (probe:GetStringWidth() or 0) + 28 + (preview and 100 or 0))
    end
    local colW = math.min(width, math.floor((UIParent:GetWidth() - 20) / cols))
    width = colW * cols

    for i, item in ipairs(items) do
        local row = menu.rows[i]
        if not row then
            row = CreateFrame("Button", nil, menu)
            row:SetHeight(rowH)
            row.hl = S.Accent(Tex(row, "BACKGROUND"), 0.18)
            row.hl:SetAllPoints()
            row.hl:Hide()
            row.text = Text(row, 11)
            row.text:SetPoint("LEFT", 10, 0)
            row.mark = Tex(row, "ARTWORK", AC)
            row.mark:SetSize(3, rowH - 8)
            row.mark:SetPoint("LEFT", 2, 0)
            row:SetScript("OnEnter", function(self) self.hl:Show() end)
            row:SetScript("OnLeave", function(self) self.hl:Hide() end)
            menu.rows[i] = row
        end
        local col, r = math.floor((i - 1) / perCol), (i - 1) % perCol
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", menu, "TOPLEFT", 1 + col * colW, -1 - r * rowH)
        row:SetWidth(colW - 2)
        row.text:SetText(item[2])
        row.text:SetPoint("RIGHT", row, "RIGHT", preview and -104 or -10, 0)
        Preview(row, preview, item[1])
        row.mark:SetShown(item[1] == menu.current)
        row:SetScript("OnClick", function()
            local pick = menu.onPick
            CloseMenu()
            pick(item[1])
        end)
        row:Show()
    end
    for i = #items + 1, #menu.rows do menu.rows[i]:Hide() end
    menu:SetScript("OnMouseWheel", nil)
    menu:SetSize(width, math.min(#items, perCol) * rowH + 2)
    menu:ClearAllPoints()
    -- Open toward the side of the screen that has room (the bag windows sit in the lower right).
    local right = owner:GetRight() or 0
    if right + width > UIParent:GetWidth() - 10 then
        menu:SetPoint("TOPRIGHT", owner, "BOTTOMRIGHT", 0, -2)
    else
        menu:SetPoint("TOPLEFT", owner, "BOTTOMLEFT", 0, -2)
    end
    menu:SetClampedToScreen(true)
    catcher:Show()
    menu:Show()
end

----------------------------------------------------------------------------------------
-- Widgets. Each has :Refresh() that re-reads its value.
----------------------------------------------------------------------------------------
local W = {}

function W.Check(label, get, set, tip)
    local f = CreateFrame("Button", nil, nil)
    f.searchLabel = label
    f.searchText = (label or "") .. " " .. (tip or "")
    local height = UI.royal and 28 or 24
    f:SetSize(COL_W, height)
    local box = CreateFrame("Frame", nil, f)
    if UI.royal then
        box:SetSize(38, 20)
        box:SetPoint("LEFT", 0, 0)
        local bg = box:CreateTexture(nil, "ARTWORK")
        bg:SetAllPoints(box)
        bg:SetTexture("Interface\\AddOns\\Tempus\\media\\royal\\toggle-off.tga")
        local hover = box:CreateTexture(nil, "OVERLAY")
        hover:SetAllPoints(box)
        hover:SetTexture("Interface\\AddOns\\Tempus\\media\\royal\\toggle-on.tga")
        hover:SetAlpha(0.20)
        hover:Hide()
        f:SetScript("OnEnter", function() hover:Show() end)
        f:SetScript("OnLeave", function() hover:Hide() end)
        function f:Refresh()
            bg:SetTexture("Interface\\AddOns\\Tempus\\media\\royal\\" ..
                (get() and "toggle-on.tga" or "toggle-off.tga"))
        end
    else
        box:SetSize(18, 18)
        box:SetPoint("LEFT")
        local bg = Tex(box, "BACKGROUND", { 0.03, 0.035, 0.045, 1 })
        bg:SetAllPoints()
        local border = Border(box, { 1, 1, 1, 0.18 })
        local fill = S.Second(Tex(box, "ARTWORK", AC))
        fill:SetPoint("TOPLEFT", 4, -4)
        fill:SetPoint("BOTTOMRIGHT", -4, 4)
        f:SetScript("OnEnter", function() border:SetColor(AC[1], AC[2], AC[3], 0.9) end)
        f:SetScript("OnLeave", function() border:SetColor(1, 1, 1, 0.18) end)
        function f:Refresh() fill:SetShown(get() and true or false) end
    end
    local text = Text(f, 12)
    text:SetPoint("LEFT", box, "RIGHT", 10, 0)
    text:SetPoint("RIGHT", f, "RIGHT")
    text:SetText(label)
    f:SetScript("OnClick", function()
        set(not get())
        PlaySound(get() and 856 or 857)
        Changed()
    end)
    Tooltip(f, label, tip)
    return f, height
end

function W.Slider(label, minV, maxV, step, get, set, fmt, tip)
    local f = CreateFrame("Frame", nil, nil)
    f.searchLabel = label
    f.searchText = (label or "") .. " " .. (tip or "")
    f:SetSize(COL_W, 42)
    local text = Text(f, 12)
    text:SetPoint("TOPLEFT")
    text:SetText(label)
    local value = StyledEditBox(f, 58, 18)
    value:SetPoint("TOPRIGHT", 0, 2)
    value:SetJustifyH("RIGHT")
    value:SetFont(FONT, 11, "")
    local s = CreateFrame("Slider", nil, f)
    s:SetOrientation("HORIZONTAL")
    s:SetPoint("TOPLEFT", 0, -26)
    s:SetPoint("TOPRIGHT", 0, -26)
    s:SetHeight(14)
    s:SetMinMaxValues(minV, maxV)
    s:SetValueStep(step)
    if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
    local track = Tex(s, "BACKGROUND", { 0.03, 0.035, 0.045, 1 })
    track:SetPoint("LEFT")
    track:SetPoint("RIGHT")
    track:SetHeight(4)
    -- With a second colour picked, the fill runs from the accent at the low end toward the
    -- second colour as the value goes up; otherwise it is the plain accent.
    local fillT = Tex(s, "BORDER", { 1, 1, 1, 1 })
    fillT:SetPoint("LEFT", track, "LEFT")
    local function PaintFill(v)
        local a, c2 = AC, (T.SecondColor and T:SecondColor())
        if not c2 then
            S.SetGradient(fillT, "HORIZONTAL", a[1], a[2], a[3], 1, a[1], a[2], a[3], 1)
            return
        end
        local range = maxV - minV
        local k = range > 0 and math.min(1, math.max(0, ((v or minV) - minV) / range)) or 1
        S.SetGradient(fillT, "HORIZONTAL", a[1], a[2], a[3], 1,
            a[1] + (c2[1] - a[1]) * k, a[2] + (c2[2] - a[2]) * k, a[3] + (c2[3] - a[3]) * k, 1)
    end
    fillT:SetHeight(4)
    s:SetThumbTexture(UI.royal and "Interface\\AddOns\\Tempus\\media\\royal\\slider-jewel.tga" or WHITE)
    local thumb = s:GetThumbTexture()
    if UI.royal then
        thumb:SetSize(25, 25)
        thumb:SetVertexColor(1, 1, 1)
    else
        thumb:SetSize(10, 14)
        thumb:SetVertexColor(0.92, 0.95, 1)
    end
    fillT:SetPoint("RIGHT", thumb, "CENTER")
    local function Show(v)
        if fmt then value:SetText(fmt(v)) else value:SetText(tostring(v)) end
    end
    s:SetScript("OnValueChanged", function(self, v)
        v = math.floor(v / step + 0.5) * step
        v = tonumber(("%.3f"):format(v))
        Show(v)
        PaintFill(v)
        if self.updating then return end
        if v ~= get() then
            set(v)
            Changed()
        end
    end)
    value:SetScript("OnEnterPressed", function(self)
        local v = tonumber((self:GetText():gsub("[^%d%.%-]", "")))
        if v then s:SetValue(math.min(maxV, math.max(minV, v))) end
        self:ClearFocus()
    end)
    function f:Refresh()
        s.updating = true
        s:SetValue(get())
        s.updating = false
        Show(get())
        PaintFill(get())
    end
    Tooltip(f, label, tip)
    return f, 44
end

function W.Dropdown(label, items, get, set, tip, preview)
    local f = CreateFrame("Frame", nil, nil)
    f.searchLabel = label
    f.searchText = (label or "") .. " " .. (tip or "")
    f:SetSize(COL_W, 48)
    local text = Text(f, 12)
    text:SetPoint("TOPLEFT")
    text:SetText(label)
    local btn = CreateFrame("Button", nil, f)
    btn:SetPoint("TOPLEFT", 0, -18)
    btn:SetPoint("TOPRIGHT", 0, -18)
    btn:SetHeight(26)
    local border
    if UI.royal then
        local bg = Tex(btn, "BACKGROUND", {0.105,0.072,0.14,1})
        bg:SetAllPoints()
        border = Border(btn, {0.67,0.49,0.29,0.85})
        local bevel=Tex(btn,"ARTWORK",{0.96,0.74,0.42,0.45})
        bevel:SetHeight(1)
        bevel:SetPoint("TOPLEFT",3,-2)
        bevel:SetPoint("TOPRIGHT",-3,-2)
    else
        local bg = Tex(btn, "BACKGROUND", C.card)
        bg:SetAllPoints()
        border = Border(btn, { 1, 1, 1, 0.12 })
    end
    local cur = Text(btn, 12)
    cur:SetPoint("LEFT", 10, 0)
    cur:SetPoint("RIGHT", btn, "RIGHT", preview and -122 or -26, 0)
    local arrow = btn:CreateTexture(nil, "ARTWORK")
    if UI.royal then
        arrow:SetTexture(WHITE)
        arrow:SetVertexColor(0.97,0.77,0.43)
        arrow:SetSize(9,2)
        arrow:SetPoint("RIGHT",-12,-1)
        arrow:SetRotation(math.pi/4)
        local arrowOther=btn:CreateTexture(nil,"ARTWORK")
        arrowOther:SetTexture(WHITE)
        arrowOther:SetVertexColor(0.97,0.77,0.43)
        arrowOther:SetSize(9,2)
        arrowOther:SetPoint("LEFT",arrow,"RIGHT",-2,0)
        arrowOther:SetRotation(-math.pi/4)
        btn:SetScript("OnEnter", function() border:SetColor(0.98,0.81,0.52,1) end)
        btn:SetScript("OnLeave", function() border:SetColor(0.67,0.49,0.29,0.85) end)
    else
        arrow:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
        arrow:SetSize(20, 20)
        arrow:SetPoint("RIGHT", -3, 0)
        btn:SetScript("OnEnter", function() border:SetColor(AC[1], AC[2], AC[3], 0.8) end)
        btn:SetScript("OnLeave", function() border:SetColor(1, 1, 1, 0.12) end)
    end
    local function List() return type(items) == "function" and items() or items end
    btn:SetScript("OnClick", function(self)
        OpenMenu(self, List(), function(v) set(v); Changed() end, get(), preview)
    end)
    function f:Refresh()
        local v = get()
        if v == nil then v = "" end     -- unset matches a "" (None) item, never shows "nil"
        cur:SetText(tostring(v))
        Preview(btn, preview, v, -28)
        for _, item in ipairs(List()) do
            if item[1] == v then cur:SetText(item[2]) end
        end
    end
    Tooltip(btn, label, tip)
    return f, 48
end

local function OpenColorPicker(color, onChange)
    local r, g, b = color[1], color[2], color[3]
    local function apply()
        local nr, ng, nb = ColorPickerFrame:GetColorRGB()
        color[1], color[2], color[3] = nr, ng, nb
        onChange()
    end
    local function cancel()
        color[1], color[2], color[3] = r, g, b
        onChange()
    end
    if ColorPickerFrame.SetupColorPickerAndShow then
        ColorPickerFrame:SetupColorPickerAndShow({ r = r, g = g, b = b, hasOpacity = false, swatchFunc = apply, cancelFunc = cancel })
    else
        ColorPickerFrame.hasOpacity = false
        ColorPickerFrame.func = apply
        ColorPickerFrame.cancelFunc = cancel
        ColorPickerFrame.previousValues = { r, g, b }
        ColorPickerFrame:SetColorRGB(r, g, b)
        ColorPickerFrame:Hide()
        ColorPickerFrame:Show()
    end
end

function W.Color(label, get, tip)
    local f = CreateFrame("Button", nil, nil)
    f.searchLabel = label
    f.searchText = (label or "") .. " " .. (tip or "")
    f:SetSize(COL_W, 24)
    local sw = CreateFrame("Frame", nil, f)
    sw:SetSize(30, 18)
    sw:SetPoint("LEFT")
    local fill = Tex(sw, "ARTWORK")
    fill:SetAllPoints()
    local border = Border(sw, { 1, 1, 1, 0.25 })
    local text = Text(f, 12)
    text:SetPoint("LEFT", sw, "RIGHT", 9, 0)
    text:SetText(label)
    f:SetScript("OnEnter", function() border:SetColor(AC[1], AC[2], AC[3], 1) end)
    f:SetScript("OnLeave", function() border:SetColor(1, 1, 1, 0.25) end)
    f:SetScript("OnClick", function() OpenColorPicker(get(), Changed) end)
    function f:Refresh()
        local c = get()
        fill:SetVertexColor(c[1], c[2], c[3])
    end
    Tooltip(f, label, tip)
    return f, 24
end

function W.Button(label, onClick, tip, width)
    local f = CreateFrame("Frame", nil, nil)
    f.searchLabel = label
    f.searchText = (label or "") .. " " .. (tip or "")
    f:SetSize(COL_W, 28)
    -- Default actions fill their column; callers can still request a compact width.
    local b = FlatButton(f, label, width or (UI.royal and COL_W or 150), 26, onClick)
    b:SetPoint("LEFT")
    function f:Refresh() end
    Tooltip(b, label, tip)
    f.button = b
    return f, 28
end

-- Editable name list with add box, optional "pick from active buffs", and remove buttons.
function W.List(listKey, placeholder, noPick)
    local f = CreateFrame("Frame", nil, nil)
    f.searchLabel = placeholder or listKey
    f.searchText = listKey .. " " .. (placeholder or "")
    local width = COL_W * 2 + COL_GAP
    f:SetSize(width, 236)
    local input = StyledEditBox(f, width - 250, 26)
    input:SetPoint("TOPLEFT")
    local hint = Text(input, 11, C.muted)
    hint:SetPoint("LEFT", 9, 0)
    hint:SetText(placeholder or "Buff name or spell ID...")
    input:SetScript("OnTextChanged", function(self) hint:SetShown(self:GetText() == "") end)
    local function Add()
        T:ListAdd(listKey, input:GetText())
        input:SetText("")
        input:ClearFocus()
    end
    input:SetScript("OnEnterPressed", Add)
    local add = FlatButton(f, "Add", 70, 26, Add)
    add:SetPoint("LEFT", input, "RIGHT", 8, 0)
    local pick = FlatButton(f, "Pick active buff", 160, 26, function(self)
        local items, seen = {}, {}
        for _, e in ipairs(T.Auras:ScanFilter("HELPFUL", {})) do
            if e.nameOK and not seen[e.name] then
                seen[e.name] = true
                items[#items + 1] = { e.name, e.name }
            end
        end
        for _, e in ipairs(T.Auras:ScanFilter("HARMFUL", {})) do
            if e.nameOK and not seen[e.name] then
                seen[e.name] = true
                items[#items + 1] = { e.name, e.name .. " |cffff6060(debuff)|r" }
            end
        end
        if #items == 0 then items = { { "", "|cff888888No readable auras right now|r" } } end
        OpenMenu(self, items, function(v) if v ~= "" then T:ListAdd(listKey, v) end end)
    end)
    pick:SetPoint("LEFT", add, "RIGHT", 8, 0)
    if noPick then pick:Hide() end

    local box = CreateFrame("Frame", nil, f)
    box:SetPoint("TOPLEFT", 0, -34)
    box:SetPoint("BOTTOMRIGHT")
    local bg = Tex(box, "BACKGROUND", { 0.03, 0.035, 0.045, 1 })
    bg:SetAllPoints()
    Border(box, { 1, 1, 1, 0.08 })
    local empty = Text(box, 12, C.muted)
    empty:SetPoint("CENTER")
    empty:SetText("Nothing here yet.")
    local rows, offset, ROWS, ROW_H = {}, 0, 8, 24
    for i = 1, ROWS do
        local row = CreateFrame("Frame", nil, box)
        row:SetHeight(ROW_H)
        row:SetPoint("TOPLEFT", 1, -1 - (i - 1) * ROW_H)
        row:SetPoint("RIGHT", -1, 0)
        if i % 2 == 0 then Tex(row, "BACKGROUND", { 1, 1, 1, 0.025 }):SetAllPoints() end
        row.text = Text(row, 12)
        row.text:SetPoint("LEFT", 10, 0)
        row.remove = FlatButton(row, "Remove", 70, 18, function(self) T:ListRemove(listKey, self.key) end)
        row.remove:SetPoint("RIGHT", -6, 0)
        rows[i] = row
    end
    local keys = {}
    local function Render()
        local list = T.db.lists[listKey]
        wipe(keys)
        for k in pairs(list) do keys[#keys + 1] = k end
        table.sort(keys)
        offset = math.max(0, math.min(offset, #keys - ROWS))
        for i = 1, ROWS do
            local k = keys[i + offset]
            local row = rows[i]
            if k then
                row.text:SetText(list[k] .. (tonumber(k) and " |cff888888(spell ID)|r" or ""))
                row.remove.key = k
                row:Show()
            else
                row:Hide()
            end
        end
        empty:SetShown(#keys == 0)
    end
    box:EnableMouseWheel(true)
    box:SetScript("OnMouseWheel", function(_, delta)
        offset = offset - delta
        Render()
    end)
    f.Refresh = Render
    return f, 236
end

----------------------------------------------------------------------------------------
-- Page layout: a two-column flow with full-width sections.
----------------------------------------------------------------------------------------
local Page = {}
Page.__index = Page

local function NewPage(parent)
    local p = setmetatable({ widgets = {}, searchEntries = {}, y = -18, col = 0, rowH = 0 }, Page)
    p.frame = CreateFrame("Frame", nil, parent)
    p.frame:SetSize(CONTENT_W - 20, 10)
    return p
end

function Page:Newline()
    if self.col > 0 then
        self.y = self.y - self.rowH - rowGap
        self.col, self.rowH = 0, 0
    end
end

function Page:Add(widget, height, full)
    widget:SetParent(self.frame)
    widget:ClearAllPoints()
    local entryY = self.y
    if self.rightOnly and not full then self.col = 1 end       -- see Page:Beside
    if full then
        self:Newline()
        entryY = self.y
        widget:SetPoint("TOPLEFT", self.frame, "TOPLEFT", MARGIN, self.y)
        self.y = self.y - height - rowGap
    else
        widget:SetPoint("TOPLEFT", self.frame, "TOPLEFT", MARGIN + self.col * (COL_W + COL_GAP), self.y)
        self.rowH = math.max(self.rowH, height)
        self.col = self.col + 1
        if self.col == 2 then self:Newline() end
    end
    self.widgets[#self.widgets + 1] = widget
    local label, text = widget.searchLabel, widget.searchText
    if not label and widget.GetRegions then
        local labels = {}
        for _, region in ipairs({widget:GetRegions()}) do
            if region.GetText then
                local value = region:GetText()
                if type(value) == "string" and value ~= "" then labels[#labels + 1] = value end
            end
        end
        label = table.concat(labels, " "); text = label
    end
    if label and label ~= "" then
        self.searchEntries[#self.searchEntries + 1] = {label = label, text = text or label,
            section = self.searchSection, y = entryY, widget = widget}
    end
    return widget
end

-- A tall widget (a live preview) in the left column, with the controls built by fn() stacked in
-- the right column beside it. The page continues below whichever is taller.
function Page:Beside(widget, height, fn)
    self:Newline()
    local top = self.y
    widget:SetParent(self.frame)
    widget:ClearAllPoints()
    widget:SetPoint("TOPLEFT", self.frame, "TOPLEFT", MARGIN, top)
    self.widgets[#self.widgets + 1] = widget
    self.rightOnly = true
    fn()
    self:Newline()
    self.rightOnly = nil
    -- Sticky: while the controls scroll, the preview stays at the top of the window, until the
    -- block ends. maxOff is how far down the block it can travel.
    local maxOff = math.max(0, (top - self.y) - 12 - height)
    local page, off = self, nil
    widget:SetScript("OnUpdate", function(w)
        local sc = page.frame:GetParent()
        if not (sc and sc.GetVerticalScroll) then return end
        local want = math.max(0, math.min(sc:GetVerticalScroll() - (-top) + 6, maxOff))
        if want ~= off then
            off = want
            w:ClearAllPoints()
            w:SetPoint("TOPLEFT", page.frame, "TOPLEFT", MARGIN, top - want)
        end
    end)
    self.y = math.min(self.y, top - height - 12)
end

-- The same engraved card treatment applies to every module's settings sections.
-- Cards are decorative BACKGROUND textures: existing widgets retain mouse input.
local function FinishRoyalCard(page)
    local card = page.royalCard
    if not card then return end
    -- End the frame just below the last content row. The old +10 formula
    -- extended panels into the following section and caused overlapping trim.
    local h = math.max(50, card.top - page.y - 2)
    card.bg:SetHeight(h)
    card.rim:SetHeight(h)
    page.royalCard = nil
end

function Page:Section(title, desc)
    self:Newline()
    if UI.royal then
        if self.royalCard then
            FinishRoyalCard(self)
            -- One explicit inter-card gap; don't stack it with widget-row margins.
            self.y = self.y - 16
        end
        local top = self.y + 10
        local cardBg = self.frame:CreateTexture(nil, "BACKGROUND", nil, -7)
        cardBg:SetTexture("Interface\\AddOns\\Tempus\\media\\royal\\panel.tga")
        cardBg:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 10, top)
        cardBg:SetWidth(COL_W * 2 + COL_GAP + 24)
        local cardRim = self.frame:CreateTexture(nil, "BACKGROUND", nil, -6)
        cardRim:SetTexture("Interface\\AddOns\\Tempus\\media\\royal\\frame.tga")
        cardRim:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 10, top)
        cardRim:SetWidth(COL_W * 2 + COL_GAP + 24)
        if cardRim.SetTextureSliceMargins then
            pcall(cardRim.SetTextureSliceMargins, cardRim, 30, 30, 30, 30)
        end
        self.royalCard = {top=top, bg=cardBg, rim=cardRim}
    end
    self.searchSection = title
    self.searchEntries[#self.searchEntries + 1] = {label = title, text = title .. " " .. (desc or ""), y = self.y}
    local t, line
    if UI.royal then
        if self.y < -20 then self.y = self.y - 5 end
        local jewel = Tex(self.frame, "ARTWORK", {0.94,0.73,0.43,1})
        jewel:SetSize(7,7)
        jewel:SetPoint("TOPLEFT", MARGIN+2, self.y-4)
        jewel:SetRotation(math.pi / 4)
        t = Text(self.frame, 14, {0.97,0.84,0.65})
        t:SetPoint("TOPLEFT", MARGIN+18, self.y)
        t:SetText(title)
        line = Tex(self.frame, "ARTWORK", {0.75,0.54,0.29,0.48})
        line:SetHeight(1)
        line:SetPoint("LEFT", t, "RIGHT", 12, 0)
    else
        if self.y < -20 then self.y = self.y - 10 end
        t = Text(self.frame, 14, AC)
        t:SetPoint("TOPLEFT", MARGIN, self.y)
        t:SetText(title)
        line = Tex(self.frame, "ARTWORK", C.line)
        line:SetHeight(1)
        line:SetPoint("LEFT", t, "RIGHT", 10, 0)
    end
    line:SetPoint("RIGHT", self.frame, "RIGHT", -MARGIN, 0)
    -- With a second colour picked, the rule runs from the accent into it and fades out.
    S.OnAccent(function()
        local a, c2, l = AC, (T.SecondColor and T:SecondColor()), C.line
        if c2 then
            S.SetGradient(line, "HORIZONTAL", a[1], a[2], a[3], 0.6, c2[1], c2[2], c2[3], 0.05)
        else
            S.SetGradient(line, "HORIZONTAL", l[1], l[2], l[3], l[4], l[1], l[2], l[3], l[4])
        end
    end)
    self.y = self.y - 22
    if desc then
        local d = Text(self.frame, 11, C.muted)
        d:SetPoint("TOPLEFT", MARGIN, self.y)
        d:SetWidth(COL_W * 2 + COL_GAP)
        d:SetText(desc)
        d:SetSpacing(2)
        self.y = self.y - d:GetStringHeight() - (UI.royal and 6 or 10)
    end
    self.y = self.y - (UI.royal and 2 or 4)
end

-- A wrapped line of text at full page width, indented by `indent` pixels.
function Page:Paragraph(text, indent, color, size, gap)
    self:Newline()
    if text and text:match("%S") then
        self.searchEntries[#self.searchEntries + 1] = {label = text:sub(1, 80), text = text, section = self.searchSection, y = self.y}
    end
    indent = indent or 0
    local t = Text(self.frame, size or 12, color or C.text)
    t:SetPoint("TOPLEFT", MARGIN + indent, self.y)
    t:SetWidth(COL_W * 2 + COL_GAP - indent)
    t:SetText(text)
    t:SetSpacing(2)
    self.y = self.y - t:GetStringHeight() - (gap or 6)
    return t
end

-- Short tips, one per line with a leading dash, easier to scan than one long paragraph.
function Page:Tips(list)
    for i, tip in ipairs(list) do
        self:Paragraph("-  " .. tip, 8, C.muted, 12, i == #list and 8 or 3)
    end
end

-- A tool that is the whole page (the Professions planner) rather than a list of settings: pinned to the top
-- of the page, a page wide and exactly as tall as the window shows, so the window never scrolls around a
-- panel that scrolls its own list. `label` is what the settings search finds it by.
UI.FILL_W, UI.FILL_H = CONTENT_W - 20 - 12, UI.WIN_H - 66 - 8
function Page:Fill(widget, label)
    widget:SetParent(self.frame)
    widget:ClearAllPoints()
    widget:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 12, -4)
    self.widgets[#self.widgets + 1] = widget
    if label then self.searchEntries[#self.searchEntries + 1] = { label = label, text = label, y = 0, widget = widget } end
    self.y = 16 - UI.FILL_H        -- Finish adds 20: the page ends just below the panel
    return widget
end

function Page:Finish()
    self:Newline()
    FinishRoyalCard(self)
    self.frame:SetHeight(-self.y + 20)
end

function Page:Refresh()
    for _, w in ipairs(self.widgets) do
        w:Refresh()
        if w.enabledIf then
            local on = w.enabledIf()
            w:SetAlpha(on and 1 or 0.35)
        end
    end
end

-- Shorthands binding widgets to db paths.
local function DB() return T.db end
local function Getter(tbl, key) return function() return tbl()[key] end end
local function Setter(tbl, key) return function(v) tbl()[key] = v end end

function Page:Check(tbl, key, label, tip)
    return self:Add(W.Check(label, Getter(tbl, key), Setter(tbl, key), tip))
end
function Page:Slider(tbl, key, label, a, b, step, fmt, tip)
    return self:Add(W.Slider(label, a, b, step, Getter(tbl, key), Setter(tbl, key), fmt, tip))
end
function Page:Dropdown(tbl, key, label, items, tip)
    return self:Add(W.Dropdown(label, items, Getter(tbl, key), Setter(tbl, key), tip, previewKinds[key] and key or nil))
end
function Page:Color(tbl, key, label, tip)
    return self:Add(W.Color(label, function() return tbl()[key] end, tip))
end

local pct = function(v) return ("%d%%"):format(v * 100 + 0.5) end
local secs = function(v) return v == 0 and "off" or ("%ds"):format(v) end


-- Live demos on settings pages: fn(step, now) runs every `period` seconds while `frame` is
-- shown (step counts 1, 2, 3...), starting again from step 1 each time it is shown. A hidden
-- page runs nothing.
function UI.Loop(frame, period, fn)
    local nextAt, step = 0, 0
    frame:HookScript("OnShow", function() nextAt, step = 0, 0 end)
    frame:SetScript("OnUpdate", T:Wrap("settings.demo", function()
        local now = GetTime()
        if now < nextAt then return end
        nextAt, step = now + period, step + 1
        fn(step, now)
    end))
end

UI.Tex, UI.Text, UI.Border, UI.Tooltip, UI.Changed = Tex, Text, Border, Tooltip, Changed
UI.FlatButton, UI.StyledEditBox, UI.OpenMenu, UI.CloseMenu = FlatButton, StyledEditBox, OpenMenu, CloseMenu
UI.W, UI.NewPage, UI.Page = W, NewPage, Page
UI.DB, UI.Getter, UI.Setter, UI.pct, UI.secs = DB, Getter, Setter, pct, secs
