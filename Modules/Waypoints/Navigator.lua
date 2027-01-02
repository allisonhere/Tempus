-- City Navigator: pick a destination in the capital you are in and follow the glowing trail to it.
local _, T = ...
local W = T.Waypoints
local GROUPS = {
    { "services", "City services" }, { "classes", "Class and pet trainers" },
    { "professions", "Profession trainers" },
}
local WIDTH, HEIGHT, ROW, HEAD = 340, 470, 24, 28
local win

local function CurrentCity()
    local id = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    if T.Num(id) and W.cities[id] then return id end
end

local function Ready()
    if W.db then return true end
    T:Print("Enable Waypoints under General > Modules, then reload the UI.")
end

local function Navigate(id, row)
    if not Ready() then return end
    W:Command(("#%d %.1f %.1f %s"):format(id, row[3], row[4], row[1]), row[2])
end

-- Rows of the list: a heading is { text }, a destination is { role, name, row }.
function W.CityRows(id, query)
    local out = {}
    query = (query or ""):lower():match("^%s*(.-)%s*$")
    for _, group in ipairs(GROUPS) do
        local head
        for _, row in ipairs(W.cities[id][group[1]]) do
            if query == "" or row[1]:lower():find(query, 1, true) or row[2]:lower():find(query, 1, true) then
                if not head then head = { group[2] } out[#out + 1] = head end
                out[#out + 1] = { row[1], row[2], row }
            end
        end
    end
    return out
end

local function Line(i)
    local UI, C = T.UI, T.Style.C
    local b = win.lines[i]
    if b then return b end
    b = CreateFrame("Button", nil, win.list)
    b.hover = UI.Tex(b, "BACKGROUND", { 1, 1, 1, 0.08 })
    b.hover:SetAllPoints()
    b.hover:Hide()
    b.role = UI.Text(b, 12, C.text)
    b.role:SetPoint("LEFT", 8, 0)
    b.name = UI.Text(b, 11, C.muted)
    b.name:SetPoint("RIGHT", -8, 0)
    b:SetScript("OnEnter", function(self) if self.row then self.hover:Show() end end)
    b:SetScript("OnLeave", function(self) self.hover:Hide() end)
    b:SetScript("OnClick", function(self)
        if not self.row then return end
        Navigate(win.city, self.row)
        win:Hide()
    end)
    win.lines[i] = b
    return b
end

local function Fill()
    local C, AC = T.Style.C, T.accent
    local id = CurrentCity()
    win.city = id
    win.title:SetText(id and ("Where to in %s?"):format(W.cities[id].name) or "City Navigator")
    win.search:SetShown(id ~= nil)
    win.stop:SetShown(W.db.target ~= nil)
    local rows, y = id and W.CityRows(id, win.search:GetText()) or {}, 0
    for i, row in ipairs(rows) do
        local b = Line(i)
        local head = not row[3]
        b.row = row[3]
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", 0, -y)
        b:SetPoint("TOPRIGHT", 0, -y)
        b:SetHeight(head and HEAD or ROW)
        b.role:SetText(row[1])
        b.name:SetText(row[2] or "")
        local color = head and AC or C.text
        b.role:SetTextColor(color[1], color[2], color[3])
        b.hover:Hide()
        b:Show()
        y = y + (head and HEAD or ROW)
    end
    for i = #rows + 1, #win.lines do win.lines[i]:Hide() end
    win.list:SetHeight(math.max(1, y))
    win.scroll:SetVerticalScroll(0)
    win.empty:SetShown(#rows == 0)
    win.empty:SetText(id and "Nothing matches your search." or "Open this list inside a capital city to choose where to go.")
end

local function Build()
    local UI, C = T.UI, T.Style.C
    win = CreateFrame("Frame", "TempusCityFrame", UIParent)
    win.lines = {}
    win:SetSize(WIDTH, HEIGHT)
    win:SetPoint("CENTER")
    win:SetFrameStrata("DIALOG")
    win:SetToplevel(true)
    win:SetClampedToScreen(true)
    win:EnableMouse(true)
    win:SetMovable(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", win.StopMovingOrSizing)
    tinsert(UISpecialFrames, "TempusCityFrame")
    UI.Tex(win, "BACKGROUND", C.bg, -7):SetAllPoints()
    UI.Border(win, { 1, 1, 1, 0.12 })
    win.title = UI.Text(win, 15, T.accent)
    win.title:SetPoint("TOPLEFT", 14, -14)
    local close = UI.FlatButton(win, "x", 24, 22, function() win:Hide() end)
    close:SetPoint("TOPRIGHT", -10, -10)
    win.search = UI.StyledEditBox(win, WIDTH - 28, 24)
    win.search:SetPoint("TOPLEFT", 14, -42)
    local hint = UI.Text(win.search, 11, C.muted)
    hint:SetPoint("LEFT", 9, 0)
    hint:SetText("Search: bank, hunter, alchemy...")
    win.search:SetScript("OnTextChanged", function(self)
        hint:SetShown(self:GetText() == "")
        if win:IsShown() then Fill() end
    end)
    -- Enter takes the first match.
    win.search:SetScript("OnEnterPressed", function(self)
        local rows = win.city and W.CityRows(win.city, self:GetText()) or {}
        if rows[2] then Navigate(win.city, rows[2][3]) win:Hide() end
    end)
    win.scroll = CreateFrame("ScrollFrame", nil, win)
    win.scroll:SetPoint("TOPLEFT", 8, -74)
    win.scroll:SetPoint("BOTTOMRIGHT", -8, 46)
    win.list = CreateFrame("Frame", nil, win.scroll)
    win.list:SetSize(WIDTH - 16, 1)
    win.scroll:SetScrollChild(win.list)
    win.scroll:EnableMouseWheel(true)
    win.scroll:SetScript("OnMouseWheel", function(self, delta)
        local most = math.max(0, win.list:GetHeight() - self:GetHeight())
        self:SetVerticalScroll(math.max(0, math.min(most, self:GetVerticalScroll() - delta * ROW * 2)))
    end)
    win.empty = UI.Text(win, 12, C.muted)
    win.empty:SetPoint("CENTER", 0, 10)
    win.empty:SetWidth(WIDTH - 60)
    win.empty:SetJustifyH("CENTER")
    win.stop = UI.FlatButton(win, "Stop navigating", 130, 24, function() W:Command("clear") win:Hide() end)
    win.stop:SetPoint("BOTTOM", 0, 12)
    win:Hide()
end

function W:ToggleCityList()
    if not Ready() then return end
    if not win then Build() end
    if win:IsShown() then win:Hide() return end
    win.search:SetText("")
    Fill()
    win:Show()
end

-- /tcity opens the list. /tcity bank goes straight there when only one place fits, else the list opens searched.
function W:CityCommand(text)
    local query = (text or ""):lower():match("^%s*(.-)%s*$")
    if not Ready() then return end
    if query == "clear" or query == "stop" then return self:Command("clear") end
    local id = CurrentCity()
    if query == "" or not id then return self:ToggleCityList() end
    local found
    for _, row in ipairs(W.CityRows(id, query)) do
        if row[3] then
            if row[1]:lower() == query or row[2]:lower() == query then return Navigate(id, row[3]) end
            found = found == nil and row[3] or false
        end
    end
    if found then return Navigate(id, found) end
    if win and win:IsShown() then win:Hide() end
    self:ToggleCityList()
    if found == false then win.search:SetText(query) else T:Print("No match for \"%s\" in this city. Choose a destination.", query) end
end

SLASH_TEMPUSCITY1 = "/tcity"
SlashCmdList.TEMPUSCITY = function(text) W:CityCommand(text) end

T:RegisterPage("minimap", {key = "citynavigator", label = "City Navigator", order = 4.9, build = function(p)
    p:Section("City Navigator", "In a capital city, type /tcity and click where you want to go. A glowing trail on the ground ahead leads you there through the streets, and both maps show the way. /tcity bank goes straight to the bank.")
    local widgets = T.UI.W
    p:Add(widgets.Button("Choose a destination", function()
        if TempusOptionsFrame and TempusOptionsFrame:IsShown() then T.Options:Toggle() end
        W:ToggleCityList()
    end))
    p:Add(widgets.Button("Stop navigating", function() if Ready() then W:Command("clear") end end))
    p:Check(function() return T.db.waypoints end, "cityTrail", "Show the glowing trail", "Off leaves the compass arrow pointing straight at the destination.")
    p:Section("Good to know", "The trail hides in combat. To place it on the ground, Tempus keeps the game's map pin in front of you and hides its marker, because that tells where the camera looks. A pin you or a guide addon had there is put back when you arrive or stop.")
end })
