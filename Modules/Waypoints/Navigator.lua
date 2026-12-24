-- Capital destinations use the same saved target and dismissal controls as /way.
local _, T = ...
local W = T.Waypoints
local groups = {
    { "services", "City services" }, { "classes", "Class and pet trainers" },
    { "professions", "Profession trainers" },
}
local cities = {}
for id, city in pairs(W.cities) do cities[#cities+1] = {id, city.name} end
table.sort(cities, function(a,b) return a[2] < b[2] end)
table.insert(cities, 1, {0, "Current city"})
local selection = 0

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
    W:Command(("#%d %.1f %.1f %s"):format(id, row[3], row[4], row[1]), true)
    T:Print("%s in %s", row[2], W.cities[id].name)
end

local function Choose(button, group)
    if not Ready() then return end
    local id = selection ~= 0 and selection or CurrentCity()
    if not id then T:Print("Choose a capital in the City menu first.") return end
    local rows, menu = W.cities[id][group], {}
    for i, row in ipairs(rows) do menu[i] = { i, row[1] .. "  -  " .. row[2] } end
    T.UI.OpenMenu(button, menu, function(i)
        Navigate(id, rows[i])
        if TempusOptionsFrame and TempusOptionsFrame:IsShown() then T.Options:Toggle() end
    end)
end

function W:CityCommand(text)
    local query = (text or ""):lower():match("^%s*(.-)%s*$")
    if query == "clear" then
        if Ready() then self:Command("clear") end
        return
    end
    local id = CurrentCity()
    if id and query ~= "" then
        local match, count = nil, 0
        for _, group in ipairs(groups) do
            for _, row in ipairs(self.cities[id][group[1]]) do
                local role, name = row[1]:lower(), row[2]:lower()
                if role == query or name == query then return Navigate(id, row) end
                if role:find(query, 1, true) or name:find(query, 1, true) then
                    count, match = count + 1, row
                end
            end
        end
        if count == 1 then return Navigate(id, match) end
        T:Print(count == 0 and "No match in this city. Choose a destination." or "Several matches. Choose a destination.")
    end
    selection = 0
    T.Options:Open("citynavigator")
end

SLASH_TEMPUSCITY1 = "/tcity"
SlashCmdList.TEMPUSCITY = function(text) W:CityCommand(text) end

T:RegisterPage("minimap", {key = "citynavigator", label = "City Navigator", order = 4.9, build = function(p)
    p:Section("City Navigator", "Pick a destination to start the compass. In a capital, try /tcity bank or /tcity hunter. You can also choose a different city below.")
    local widgets = T.UI.W
    p:Add(widgets.Dropdown("City", cities, function() return selection end, function(id) selection = id end))
    p:Add(widgets.Button("Clear waypoint", function() if Ready() then W:Command("clear") end end))
    p:Section("Destinations", "Choose a trainer by role or profession rank, or find a bank, auction house, inn, stable or flight master.")
    for _, group in ipairs(groups) do
        p:Add(widgets.Button(group[2], function(button) Choose(button, group[1]) end, nil, 260))
    end
    p:Section("Glowing trail", "Follow the dots on your minimap or open the city map. They point straight toward the destination. Look for doors, bridges and ramps along the way.")
    p:Check(function() return T.db.waypoints end, "cityTrail", "Show trail for city destinations")
end })
