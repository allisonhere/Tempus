-- The window for copying text in and out: profile export and import, and plain text.
local function Widget()
    local w = { shown = true }
    function w:SetText(t) self.text = t end
    function w:GetText() return self.text or "" end
    function w:Show() self.shown = true end
    function w:Hide() self.shown = false end
    function w:HighlightText(from, to) self.highlighted = not (from == 0 and to == 0) end
    return setmetatable(w, { __index = function(_, k) if k:match("^%u") then return function() end end end })
end
local edit, name, buttons = nil, nil, {}
function CreateFrame(kind)
    local w = Widget()
    if kind == "EditBox" then edit = w end
    return w
end
UISpecialFrames = {}
tinsert = table.insert
local T = {
    accent = { 1, 1, 1 }, Style = { C = { bg = {}, muted = {} } },
    UI = {
        Tex = Widget, Text = Widget, Border = function() end,
        FlatButton = function(_, label) buttons[label] = Widget(); return buttons[label] end,
        StyledEditBox = function() name = Widget(); return name end,
    },
    ExportProfile = function() return "TEMPUS1:abc" end,
}
assert(loadfile("Config/Share.lua"))("Tempus", T)
T:ShowShare("export")
assert(edit.text == "TEMPUS1:abc" and edit.highlighted and not name.shown and not buttons.Import.shown)
T:ShowShare("import")
assert(edit.text == "" and buttons.Import.shown and name.text == "Imported" and name.shown)
T:ShowText("Plan", "hint", "text")
assert(edit.text == "text" and not edit.highlighted and not buttons.Import.shown and not name.shown)
print("PASS: the share window exports, imports and shows text")
