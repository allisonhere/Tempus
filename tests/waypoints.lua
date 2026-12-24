local T = { NewModule = function() end, Num = function(n) return type(n) == "number" end }
assert(loadfile("Modules/Waypoints/Waypoints.lua"))("Tempus", T)
local W = T.Waypoints
local p = W.Parse("52.3 41.8 Bank", 37)
assert(p.map == 37 and p.x == 0.523 and p.y == 0.418 and p.label == "Bank")
p = W.Parse("#12 0,100 Southern edge", 37)
assert(p.map == 12 and p.x == 0 and p.y == 1 and p.label == "Southern edge")
assert(W.Parse("50 50", 37).label == "Waypoint")
assert(W.Parse(" clear ", 37) == false)
for _, text in ipairs({"", "101 10", "20 101", "-1 50", "NaN 10", "20", "#1 999 1"}) do
    assert(W.Parse(text, 37) == nil, text)
end
assert(W.Parse("50 50", nil) == nil)
local function near(a, b) assert(math.abs(a - b) < 1e-6, tostring(a) .. " != " .. tostring(b)) end
local angle, distance = W.Bearing(0, 100, 0)
near(angle, 0); near(distance, 100)
near(W.Bearing(100, 0, 0), -math.pi / 2)
near(W.Bearing(100, 0, 3 * math.pi / 2) % (2 * math.pi), 0)
local x, y = W.Project(100, 0, 200, 80)
near(x, 40); near(y, 0)
x, y = W.Project(10000, 10000, 200, 80)
near(math.sqrt(x*x+y*y), 80)
x, y = W.Project(100, 0, 200, 80, 3 * math.pi / 2)
near(x, 0); near(y, 40)
local messages = {}
T.Print = function(_, text) messages[#messages + 1] = text end
C_Map = { GetBestMapForUnit = function() return 37 end, GetMapInfo = function(id) return id == 37 and {} end }
W.db = {}
W.Update = function() end
W:Command("50 60 Test")
assert(W.db.target.label == "Test")
W:Command("#999 50 60")
assert(W.db.target.label == "Test", "invalid map leaves destination intact")
W:Command("clear")
assert(W.db.target == nil)
near(W.CompassOffset(math.pi / 4, true), 42.5)
assert(W.CompassOffset(math.pi / 4) > 42.5, "drum bunches degrees toward the edge")
near(W.CompassOffset(-math.pi, true), -85)
for _, key in ipairs(W.STYLE_ORDER) do assert(W.STYLES[key].label and W.STYLES[key].tick and W.STYLES[key].text, key) end
W.db = { style = "nope" }
assert(W:Style() == W.STYLES.DRUM, "unknown style falls back to the drum")
W.db = { style = "FLAT" }
assert(W:Style() == W.STYLES.FLAT)
W.db = {}
W.db = { mapClick = true }
C_Map.GetUserWaypoint = function() return { uiMapID = 37, position = { GetXY = function() return 0.25, 0.75 end } } end
W:FromMapPin()
assert(W.db.target.map == 37 and W.db.target.x == 0.25 and W.db.target.y == 0.75, "map pin becomes the destination")
local messageCount = #messages
C_Map.GetUserWaypoint = function() error("pin is temporarily unreadable") end
W:FromMapPin()
C_Map.GetUserWaypoint = function() return { uiMapID = 37, position = { GetXY = function() return 0.25, 0.75 end } } end
W:FromMapPin()
assert(#messages == messageCount, "a transient pin read failure must not rediscover and announce the same pin")
W.db = { mapClick = false }
W:FromMapPin()
assert(W.db.target == nil, "map click can be turned off")
C_Map.GetUserWaypoint = function() return nil end
W.db = { mapClick = true }
W:FromMapPin()
assert(W.db.target == nil, "cleared map pin changes nothing")
W.db = { mapClick = true }
W:Command("10 10 Mine")
assert(W.db.target.label == "Mine", "a typed waypoint replaces the map one")
C_Map.GetUserWaypoint = function() return { uiMapID = 37, position = { GetXY = function() return 0.5, 0.5 end } } end
W:FromMapPin()
assert(W.db.target.label == "Map waypoint" and W.db.target.x == 0.5, "a new map pin replaces the typed one")
W.db = {}
print("PASS: waypoint coordinates, bearing, minimap rotation, clamping and commands")

-- Exercise real UI updates: hiding a button's parent between mouse-down and mouse-up cancels clicks.
local module
local UI = { Num = T.Num, NewModule = function(_, _, def) module = def end }
assert(loadfile("Modules/Waypoints/Waypoints.lua"))("Tempus", UI)
local Way = UI.Waypoints
local function widget()
    local w = { scripts = {}, shown = true, hides = 0 }
    return setmetatable(w, { __index = function(_, key)
        if key == "GetFrameLevel" then return function() return 1 end end
        if key == "CreateTexture" then return widget end
        if key == "SetScript" then return function(self, event, fn) self.scripts[event] = fn end end
        if key == "Hide" then return function(self) self.shown = false; self.hides = self.hides + 1 end end
        if key == "Show" then return function(self) self.shown = true end end
        if key == "SetShown" then return function(self, value) self.shown = not not value end end
        return function() end
    end })
end
CreateFrame = widget
UI.Style = { SetGradient = function() end, Text = widget, Backdrop = function() end, C = { text = {} } }
UI.Movers = { ApplyPoint = function() end, Register = function() end }
UI.Wrap = function(_, _, fn) return fn end
UI.Print = function() end
UI.db = { locked = true, waypoints = {} }
GameTooltip = widget()
SlashCmdList = {}
module.OnEnable()
Way.db.target = { map = 37, x = .5, y = .6, label = "Test" }
Way:Update()
local before = Way.arrow.hides
Way:Update()
assert(Way.arrow.shown and Way.arrow.hides == before, "refresh must not interrupt a close click")
Way.arrow.scripts.OnHide = function() end
Way.arrow.close.scripts.OnClick()
assert(not Way.db.target and not Way.arrow.shown, "close clears destination and hides locked compass")
near(Way.CompassOffset(0), 0)
near(Way.CompassOffset(math.pi / 2), 85)
near(Way.CompassOffset(-math.pi / 2), -85)
UI.db.locked = false
Way:Update()
assert(Way.arrow.shown, "unlocked compass remains available for positioning")
print("PASS: compass refresh preserves clicks and close clears the waypoint")

-- Both pins must draw without facing; the world pin must survive unavailable player positions.
local canvas = widget()
canvas.GetWidth = function() return 1000 end
canvas.GetHeight = function() return 600 end
canvas.GetFrameStrata = function() return "HIGH" end
WorldMapFrame = { IsShown = function() return true end, GetMapID = function() return 37 end,
    GetCanvas = function() return canvas end }
Minimap = widget()
Minimap.IsVisible = function() return true end
Minimap.GetWidth = function() return 160 end
Minimap.GetHeight = function() return 160 end
Minimap.GetZoom = function() return 0 end
Minimap.GetFrameStrata = function() return "MEDIUM" end
C_Map.GetPlayerMapPosition = function() return { GetXY = function() return .4, .5 end } end
C_Map.GetMapWorldSize = function() return 1000, 600 end
GetPlayerFacing = function() return nil end
Way.db.target = { map = 37, x = .5, y = .6, label = "Pin test" }
Way:Update()
assert(Way.mini and Way.mini.shown, "minimap pin does not depend on facing")
assert(Way.world and Way.world.shown, "world pin drawn on destination map")
C_Map.GetPlayerMapPosition = function() error("position unavailable") end
Way:Update()
assert(Way.world.shown, "position error must not hide world map marker")
assert(not Way.mini.shown, "missing position hides only the minimap marker")
Way:Command("clear")
assert(not Way.world.shown and not Way.mini.shown, "clear removes both markers")
print("PASS: map markers draw without facing and world pin survives missing player position")

-- The Ctrl+click note on the world map: clear of the bottom strip (coordinate readouts), gone a few seconds
-- after the map opens, back when the map is opened again, and never again once a map pin became the waypoint.
do
    local clock, mapOpen, points = 100, true, {}
    GetTime = function() return clock end
    WorldMapFrame.IsShown = function() return mapOpen end
    WorldMapFrame.GetFrameLevel = function() return 1 end
    local text = UI.Style.Text
    UI.Style.Text = function(...)
        local w = text(...)
        w.GetStringWidth = function() return 240 end
        return w
    end
    local create = CreateFrame
    CreateFrame = function(...)
        local w = create(...)
        w.SetPoint = function(_, point, _, _, x, y) points[#points + 1] = { point = point, x = x, y = y } end
        return w
    end
    Way.db = { mapClick = true }
    Way:UpdateMapHint()
    assert(Way.hint and Way.hint.shown, "the note shows when the map opens")
    assert(points[1].point == "BOTTOM" and points[1].x == 0 and points[1].y >= 48, "above the bottom strip, where coordinates sit")
    clock = 105.9
    Way:UpdateMapHint()
    assert(Way.hint.shown)
    clock = 106
    Way:UpdateMapHint()
    assert(not Way.hint.shown, "it goes away after a few seconds")
    clock = 500
    Way:UpdateMapHint()
    assert(not Way.hint.shown, "and stays away while the map is open")
    mapOpen = false
    Way:UpdateMapHint()
    mapOpen = true
    Way:UpdateMapHint()
    assert(Way.hint.shown, "opening the map again shows it again")
    Way.db.mapClick = false
    Way:UpdateMapHint()
    assert(not Way.hint.shown, "no note with the map click turned off")
    Way.db.mapClick = true
    Way:UpdateMapHint()
    assert(Way.hint.shown)
    C_Map.GetUserWaypoint = function() return { uiMapID = 37, position = { GetXY = function() return 0.3, 0.3 end } } end
    Way.lastPin = nil
    Way:FromMapPin()
    assert(Way.db.target.label == "Map waypoint" and Way.db.mapHintDone, "a map pin became the waypoint")
    Way:UpdateMapHint()
    assert(not Way.hint.shown, "the note is done once the Ctrl+click was used")
    mapOpen = false
    Way:UpdateMapHint()
    mapOpen = true
    Way:UpdateMapHint()
    assert(not Way.hint.shown, "also on later map opens")
    -- Used before the note was ever built: nothing is created.
    Way.hint = nil
    Way:UpdateMapHint()
    assert(Way.hint == nil)
    CreateFrame, UI.Style.Text = create, text
    print("PASS: the map note stays clear of the coordinates, goes away, and stops after first use")
end

-- Use the actual destination menus and pin drawing code for a city visit.
local cityPage, opened, buttons, chooseCity, pick, rows
UI.RegisterPage = function(_, section, def) assert(section == "minimap"); cityPage = def end
UI.Options = { Open = function(_, key) opened = key end }
UI.UI = { W = {
    Button = function(label, fn) buttons[label] = fn end,
    Dropdown = function(_, options, _, set) assert(#options == 7); chooseCity = set end,
}, OpenMenu = function(_, items, fn) rows, pick = items, fn end }
assert(loadfile("Modules/Waypoints/Cities.lua"))("Tempus", UI)
assert(loadfile("Modules/Waypoints/Navigator.lua"))("Tempus", UI)
local total = 0
for id = 1453, 1458 do
    local city = assert(Way.cities[id])
    for _, group in ipairs({"services", "classes", "professions"}) do
        assert(#city[group] > 0)
        for _, row in ipairs(city[group]) do
            assert(#row[1] > 0 and #row[2] > 0 and row[3] > 0 and row[3] < 100 and row[4] > 0 and row[4] < 100)
            total = total + 1
        end
    end
end
local map, px, py = 1454, 0.5, 0.62
C_Map.GetUserWaypoint = function() end
C_Map.GetBestMapForUnit = function() return map end
C_Map.GetMapInfo = function(id) return Way.cities[id] end
C_Map.GetPlayerMapPosition = function() return {GetXY = function() return px,py end} end
WorldMapFrame.IsShown = function() return true end
WorldMapFrame.GetMapID = function() return map end
GetTime = function() return 1.25 end
Way.db = { cityTrail = true }
SlashCmdList.TEMPUSCITY("hunter")
local target = Way.db.target
assert(target.map == 1454 and target.label == "Hunter" and target.city)
assert(Way.world.trail[1].shown and Way.mini.trail[1].shown)
local first = Way.mini.trail[1]
Way.db.cityTrail = false
Way:Update()
assert(not first.shown and not Way.world.trail[1].shown and Way.mini.shown)
Way.db.cityTrail = true
Way:Update()
assert(Way.mini.trail[1] == first and first.shown)
px,py = target.x,target.y
Way:Update()
assert(not first.shown and not Way.world.trail[1].shown)
Way:CityCommand("alchemy")
assert(opened == "citynavigator" and Way.db.target == target)
buttons = {}
cityPage.build({ Section = function() end, Add = function() end, Check = function() end })
chooseCity(1453)
buttons["City services"]({})
assert(rows[1][2]:find("Auction House"))
pick(1)
assert(Way.db.target.map == 1453 and not first.shown)
buttons["Profession trainers"]({})
assert(rows[1][2]:find("Alchemy"))
buttons["Class and pet trainers"]({})
assert(rows[1][2]:find("Demon"))
Way:CityCommand("bank")
assert(Way.db.target.label == "Bank" and Way.db.target.map == map and first.shown)
Way:Command("50 40 Ordinary")
assert(not first.shown and not Way.world.trail[1].shown)
Way:CityCommand("clear")
assert(not Way.db.target)
print("PASS: city navigation and glowing trails for " .. total .. " destinations")
