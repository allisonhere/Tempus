-- The gear data report window: the report and the link to paste it at, both selectable for Ctrl+C, and
-- nothing sent from the game. Run: lua5.1 tests/gear-report-window.lua
local function Widget()
    local w = { shown = true, points = {} }
    for _, name in ipairs({ "SetSize", "SetPoint", "SetFrameStrata", "SetToplevel", "EnableMouse", "SetMovable", "RegisterForDrag",
        "SetScript", "SetAllPoints", "SetWordWrap", "ClearAllPoints", "SetMultiLine", "SetAutoFocus", "SetFontObject", "SetMaxLetters",
        "SetScrollChild", "EnableMouseWheel", "SetActive", "SetHeight" }) do
        w[name] = function() end
    end
    function w:SetWidth(v) self.width = v end
    function w:SetText(t) self.text = t end
    function w:GetText() return self.text or "" end
    function w:Show() self.shown = true end
    function w:Hide() self.shown = false end
    function w:IsShown() return self.shown end
    function w:SetFocus() self.focused = true end
    function w:HighlightText(from, to) self.highlighted = not (from == 0 and to == 0) end
    return w
end
-- The window is private to Share.lua: hold on to its two text boxes as they are made.
local boxes = {}
function CreateFrame(kind)
    local w = Widget()
    if kind == "EditBox" then boxes.edit = w end
    return w
end
UISpecialFrames = {}
function tinsert(t, v) t[#t + 1] = v end

local chatted, mailed = 0, 0
SendChatMessage = function() chatted = chatted + 1 end
SendMail = function() mailed = mailed + 1 end

local buttons = {}
local T = {
    accent = { 1, 1, 1 },
    Style = { C = { bg = {}, muted = {} } },
    UI = {
        Tex = function() return Widget() end, Text = function() return Widget() end, Border = function() end,
        FlatButton = function(_, label, _, _, fn) local b = Widget(); b.label, b.fn = label, fn; buttons[label] = b; return b end,
        StyledEditBox = function(_, width) local e = Widget(); e.width = width; boxes.name = e; return e end,
    },
    Market = { Report = function() return "Tempus gear data\nBuild: (type your build here)\nHuman DRUID | level 22" end },
    ExportProfile = function() return "TEMPUS1:abc" end,
}
assert(loadfile("Modules/GearAdvisor/Pages.lua"))("Tempus", T)
assert(loadfile("Config/Share.lua"))("Tempus", T)

T:ShowShare("gearreport")
local report, link = buttons["Select report"], buttons["Select link"]
assert(report and link and report.shown and link.shown, "both select buttons show")
assert(buttons["Send now"] == nil and buttons["Mail it later"] == nil, "no whisper or mail button")
assert(not buttons["Import"].shown and buttons["Close"].shown)

assert(boxes.edit.text:find("Tempus gear data", 1, true) and boxes.edit.focused and boxes.edit.highlighted, "the report is shown and selected for Ctrl+C")
assert(boxes.name.text == T.GEAR_REPORT_URL and boxes.name.shown and boxes.name.width >= 400, "the link is shown in full width")

boxes.name.text, boxes.name.focused, boxes.name.highlighted = "typed over by mistake", nil, nil
buttons["Select link"].fn()
assert(boxes.name.text == T.GEAR_REPORT_URL and boxes.name.focused and boxes.name.highlighted, "Select link restores and selects the link")
boxes.edit.focused, boxes.edit.highlighted = nil, nil
boxes.edit.text = "Tempus gear data\nBuild: Destruction"
buttons["Select report"].fn()
assert(boxes.edit.focused and boxes.edit.highlighted and boxes.edit.text:find("Build: Destruction", 1, true), "Select report keeps the typed build and selects the text")
assert(chatted == 0 and mailed == 0, "nothing leaves the game")

-- The profile windows still work and do not carry the report's buttons or its wide box.
T:ShowShare("export")
assert(boxes.edit.text == "TEMPUS1:abc" and not buttons["Select link"].shown and not buttons["Select report"].shown and boxes.name.width == 200)
T:ShowShare("import")
assert(buttons["Import"].shown and boxes.name.text == "Imported" and boxes.name.shown)
T:ShowText("Plan", "hint", "text")
assert(boxes.edit.text == "text" and not buttons["Select link"].shown and not buttons["Import"].shown)
print("PASS: the gear report window offers the report and the link to copy, and sends nothing")
