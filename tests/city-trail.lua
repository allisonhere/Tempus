-- City Navigator end to end, in a pretend game with a camera we know. The addon only sees what the game tells
-- addons: where you are, which way you face, the zoom, and where the map pin's marker is on screen.
local WIDTH, HEIGHT = 1600, 900
local function near(a, b, by, what) assert(math.abs(a - b) <= by, ("%s: %s is not %s"):format(what or "?", a, b)) end

local function widget()
    local w = { scripts = {}, shown = true, text = "" }
    return setmetatable(w, { __index = function(_, key)
        if key == "CreateTexture" or key == "CreateFontString" then return widget end
        if key == "SetScript" or key == "HookScript" then return function(self, event, fn) self.scripts[event] = fn end end
        if key == "Hide" then return function(self) self.shown = false end end
        if key == "Show" then return function(self) self.shown = true end end
        if key == "SetShown" then return function(self, v) self.shown = not not v end end
        if key == "IsShown" or key == "IsVisible" then return function(self) return self.shown end end
        if key == "SetText" then return function(self, t)
            self.text = t
            if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end
        end end
        if key == "GetText" then return function(self) return self.text end end
        if key == "SetPoint" then return function(self, _, _, _, x, y) self.x, self.y = x, y end end
        if key == "GetWidth" then return function() return WIDTH end end
        if key == "GetHeight" then return function() return HEIGHT end end
        if key == "GetCenter" then return function() return WIDTH / 2, HEIGHT / 2 end end
        if key == "GetEffectiveScale" or key == "GetFrameLevel" or key == "GetZoom" or key == "GetVerticalScroll" then return function() return 1 end end
        if key:match("^%l") then return nil end
        return function() end
    end })
end
CreateFrame, UIParent, WorldFrame, GameTooltip, Minimap = widget, widget(), widget(), widget(), widget()
SlashCmdList, UISpecialFrames, tinsert = {}, {}, table.insert

local module, page
local said = {}
local T = { accent = { 1, 1, 1 }, db = { locked = true, waypoints = { cityTrail = true } },
    Num = function(n) return type(n) == "number" end, NewModule = function(_, _, def) module = def end,
    Print = function(_, text, ...) said[#said + 1] = text:format(...) end, Wrap = function(_, _, fn) return fn end,
    RegisterPage = function(_, _, def) page = def end,
    Style = { SetGradient = function() end, Text = widget, Backdrop = function() end, C = { text = { 1, 1, 1 }, muted = { 1, 1, 1 } } },
    Movers = { ApplyPoint = function() end, Register = function() end },
    UI = { Tex = widget, Text = widget, Border = widget, StyledEditBox = widget, W = {},
        FlatButton = function(_, label, _, _, fn) local b = widget() b.label, b.click = label, fn return b end } }
for _, f in ipairs({ "Waypoints", "Cities", "CityMaps", "CityRoute", "GroundTrail", "Navigator" }) do
    assert(loadfile("Modules/Waypoints/" .. f .. ".lua"))("Tempus", T)
end
local W = T.Waypoints
local G, R = W.Ground, W.Route

-- Aiming the camera by the marker undoes projecting it, for cameras all around.
math.randomseed(7)
local aimed = 0
for _ = 1, 4000 do
    local real = { yaw = math.random() * 6.28 - 3.14, pitch = math.random() * 1.3 - 0.1, zoom = math.random() * 25 + 2, focal = 900 }
    local a, d = math.random() * 6.28, math.random() * 100 + 35
    local x, y, z = d * math.cos(a), d * math.sin(a), math.random() * 12 - 8
    local sx, sy = G.Project(real, x, y, z)
    if sx and math.abs(sx) < WIDTH / 2 and math.abs(sy) < HEIGHT / 2 then
        local cam = { zoom = real.zoom, focal = 900 }
        assert(G.Aim(cam, x, y, z, sx, sy, real.yaw + 0.1))
        near((cam.yaw - real.yaw + math.pi) % (2 * math.pi) - math.pi, 0, 1e-4, "yaw")
        near(cam.pitch, real.pitch, 1e-4, "pitch")
        aimed = aimed + 1
    end
end
assert(aimed > 300)

-- The pretend game.
local RECT = { -9154.17, -14.584, -7995.83, 1722.92 } -- Stormwind's map
local me = { x = 0, y = 0, z = 0, facing = 0 }
local real = { yaw = 0, pitch = 0.45, zoom = 14 }
real.focal = HEIGHT * math.sqrt(337) / (18 * math.tan(math.rad(90) / 2))
local clock, pin, tracked, map, combat, indoors, nav = 100, nil, false, 1453, false, false, true
local pinsSet = 0
local function vector(x, y) return { x = x, y = y, GetXY = function() return x, y end } end
CreateVector2D = vector
GetTime = function() return clock end
GetCVar = function(k) return k == "cameraFov" and "90" or "0" end
GetCameraZoom = function() return real.zoom end
GetPlayerFacing = function() return me.facing end
UnitPosition = function() return me.x, me.y, 0, 0 end
InCombatLockdown = function() return combat end
IsIndoors = function() return indoors end
UiMapPoint = { CreateFromCoordinates = function(id, x, y) return { uiMapID = id, position = vector(x, y) } end }
C_SuperTrack = { SetSuperTrackedUserWaypoint = function(on) tracked = on end }
C_Map = {
    GetBestMapForUnit = function() return map end,
    GetMapInfo = function() return {} end,
    GetWorldPosFromMapPos = function(_, p)
        return 0, vector(RECT[3] - p.y * (RECT[3] - RECT[1]), RECT[4] - p.x * (RECT[4] - RECT[2]))
    end,
    GetPlayerMapPosition = function() return vector((RECT[4] - me.y) / (RECT[4] - RECT[2]), (RECT[3] - me.x) / (RECT[3] - RECT[1])) end,
    SetUserWaypoint = function(p) pin = p pinsSet = pinsSet + 1 W:FromMapPin() end,
    ClearUserWaypoint = function() pin = nil W:FromMapPin() end,
    GetUserWaypoint = function() return pin end,
}
local function PinOnScreen()
    if not (pin and tracked and nav) then return end
    local _, p = C_Map.GetWorldPosFromMapPos(1453, pin.position)
    local sx, sy = G.Project(real, p.x - me.x, p.y - me.y, G.pin.z - me.z - 1.8)
    if sx and math.abs(sx) < WIDTH / 2 and math.abs(sy) < HEIGHT / 2 then return sx, sy end
end
local marker = widget()
marker.GetCenter = function() local x, y = PinOnScreen() return x + WIDTH / 2, y + HEIGHT / 2 end
local honest0 = marker.GetCenter
C_Navigation = { GetFrame = function() return nav and marker or nil end, HasValidScreenPosition = function() return nav end,
    WasClampedToScreen = function() return PinOnScreen() == nil end }

module.OnEnable()
W.db.target = nil
local goals = W.cityMaps[1453].goals
local function Stand(name) local g = goals[name] me.x, me.y, me.z = g[1], g[2], g[3] end
local function Frame() W.canvas.scripts.OnUpdate(W.canvas) end
-- How far the drawn dots are from where the real camera shows the trail, in pixels: the worst one.
local function Worst()
    local worst, count = 0, 0
    for i = 1, W.canvas.used or 0 do
        local dot, best = W.canvas.dots[i], math.huge
        assert(dot.shown)
        for s = 0, 36, 0.1 do
            local x, y, z = R.Along(W.way.x, W.way.y, W.way.z, s)
            local sx, sy = G.Project(real, x - me.x, y - me.y, z + 0.1 - me.z - 1.8)
            if sx then best = math.min(best, math.max(math.abs(sx - dot.x), math.abs(sy - dot.y))) end
        end
        worst, count = math.max(worst, best), count + 1
    end
    return worst, count
end

-- The list: headings and places of this city; a click starts the trail and closes the list.
Stand("Dungar Longdrink")
SlashCmdList.TEMPUSCITY("")
local win
for i = 1, 60 do
    local name, value = debug.getupvalue(W.ToggleCityList, i)
    if name == "win" then win = value end
    if not name then break end
end
assert(win.shown and win.title.text == "Where to in Stormwind?" and not win.stop.shown)
assert(#win.lines == 41 and win.lines[1].role.text == "City services" and win.lines[2].role.text == "Auction House")
win.search:SetText("hunt")
assert(win.lines[2].name.text == "Einris Brightspear" and win.lines[2].shown and not win.lines[3].shown)
win.lines[1].scripts.OnClick(win.lines[1])
assert(not W.db.target, "a heading is not a destination")
win.lines[2].scripts.OnClick(win.lines[2])
assert(not win.shown and W.db.target.label == "Hunter" and W.way and W.way.length > 600)
assert(pin and tracked and G.pin, "a pin on the route tells where the camera looks")
assert(W.db.target.label == "Hunter", "our own pin is not a new destination")

-- Walk the whole way. The camera looks roughly ahead, and swings.
local most, off = 0, {}
local seen, frames, steps, left = 0, 0, 0, W.way.length
while W.db.target do
    local ax, ay, az = R.Along(W.way.x, W.way.y, W.way.z, 1.4)
    me.facing = math.atan2(ay - me.y, ax - me.x)
    real.yaw = me.facing + 0.5 * math.sin(steps / 9)
    me.x, me.y, me.z = ax, ay, az
    clock = clock + 0.2
    W:Update()
    if not W.db.target then break end
    Frame()
    frames = frames + 1
    if PinOnScreen() and clock - G.pin.at > 0.3 then
        local worst, count = Worst()
        if (G.pin.x - me.x) ^ 2 + (G.pin.y - me.y) ^ 2 > 500 then
            assert(count > 5, "the trail shows")
            off[#off + 1] = worst
            most = math.max(most, worst)
            seen = seen + 1
        end
    end
    steps = steps + 1
    assert(steps < 1500, "the trail ends at the destination")
end
-- This walk is five frames a second with a swinging camera, so a few frames right after a pin moves may be off.
table.sort(off)
near(off[math.floor(#off * 0.9)], 0, 12, "dots sit on the route")
assert(seen > frames / 3, "the marker was usable often enough")
assert(pinsSet < left / 15, "the pin moves rarely: " .. pinsSet)
assert(said[#said] == "You are there: Hunter." and not pin and not tracked and not G.pin, "arriving tidies up")
assert((W.canvas.used or 0) == 0 and not W.canvas.shown)

-- Steady: at 60 frames a second, with the route refreshed ten times a second, dots stand on fixed places on the
-- ground. Each pin is drawn up to a yard off its height, as in the game, and that must not jolt the trail either.
Stand("Dungar Longdrink")
SlashCmdList.TEMPUSCITY("einris")
local pinSeen, lift, jolt, drift, checks = nil, 0, 0, 0, 0
marker.GetCenter = function()
    if G.pin ~= pinSeen then pinSeen, lift = G.pin, (pinsSet % 3 - 1) end
    local u, v = G.Project(real, G.pin.x - me.x, G.pin.y - me.y, G.pin.z + lift - me.z - 1.8)
    return (u or 0) + WIDTH / 2, (v or 0) + HEIGHT / 2
end
local path, walked, lastOff = W.way, 0, nil
me.facing = math.atan2(path.y[2] - me.y, path.x[2] - me.x)
for frame = 1, 1500 do
    clock, walked = clock + 1 / 60, walked + 7 / 60
    me.x, me.y, me.z = R.Along(path.x, path.y, path.z, walked)
    local ax, ay = R.Along(path.x, path.y, path.z, walked + 4)
    me.facing = me.facing + 0.1 * ((math.atan2(ay - me.y, ax - me.x) - me.facing + math.pi) % (2 * math.pi) - math.pi)
    real.yaw = me.facing
    if frame % 6 == 0 then W:Update() end
    Frame()
    -- The trail's camera against the real one, for a spot on the ground ahead.
    local gx, gy, gz = R.Along(path.x, path.y, path.z, walked + 15)
    local u, v = G.Project(G.cam, gx - me.x, gy - me.y, gz - me.z - 1.8)
    local a, b = G.Project(real, gx - me.x, gy - me.y, gz - me.z - 1.8)
    if lastOff and frame > 30 then jolt = math.max(jolt, math.abs(u - a - lastOff[1]), math.abs(v - b - lastOff[2])) end
    lastOff = { u - a, v - b }
    -- Every dot is over one of the fixed places, as the trail's camera sees them.
    if frame % 7 == 0 then
        local spots = {}
        for s = W.way.length % 0.4, 40, 0.4 do
            local x, y, z = R.Along(W.way.x, W.way.y, W.way.z, s)
            spots[#spots + 1] = { G.Project(G.cam, x - me.x, y - me.y, 0) }
        end
        for i = 1, W.canvas.used do
            local best = math.huge
            for _, s in ipairs(spots) do if s[1] then best = math.min(best, math.abs(s[1] - W.canvas.dots[i].x)) end end
            drift, checks = drift + best, checks + 1
        end
    end
end
assert(checks > 5000 and jolt < 2, "the trail does not jolt: " .. jolt)
marker.GetCenter = honest0
SlashCmdList.TEMPUSCITY("clear")

-- Camera turned around by hand: no trail where there is none. Combat hides it. The maps draw the route.
Stand("Dungar Longdrink")
SlashCmdList.TEMPUSCITY("bank")
assert(W.db.target.label == "Bank")
local ax, ay = R.Along(W.way.x, W.way.y, W.way.z, 20)
me.facing = math.atan2(ay - me.y, ax - me.x)
real.yaw, clock = me.facing, clock + 1
Frame()
assert(W.canvas.used > 5)
combat = true Frame() assert(W.canvas.used == 0, "hidden in combat") combat = false
WorldMapFrame = { IsShown = function() return true end, GetMapID = function() return 1453 end, GetCanvas = widget }
W:Update()
assert(W.mini.trail[1].shown and W.world.trail[1].shown)
W.db.cityTrail = false W:Update()
assert(not W.mini.trail[1].shown and not W.world.trail[1].shown and not W.canvas.shown and not pin, "the trail can be turned off")
W.db.cityTrail = true W:Update()
assert(pin and W.canvas.shown)

-- With the game's marker turned off, behind you, or nonsense, the trail goes by where you face and stays.
nav = false clock = clock + 1 Frame() assert(W.canvas.used > 5, "no marker") nav = true
local honest = marker.GetCenter
for _, at in ipairs({ { 800, 5000 }, { 800, -4000 }, { -900, 450 } }) do
    marker.GetCenter = function() return at[1], at[2] end
    for _ = 1, 40 do clock = clock + 0.02 Frame() assert(W.canvas.used > 5, "a strange marker never stops the trail") end
end
marker.GetCenter = honest

-- The game may draw the pin far above or below the floor. Its distance tells, and the dots stay on the ground.
for _, lift in ipairs({ -38, 24, 60 }) do
    local function High() return G.Project(real, G.pin.x - me.x, G.pin.y - me.y, G.pin.z + lift - me.z - 1.8) end
    local sx, sy = High()
    if sx and math.abs(sx) < WIDTH / 2 and math.abs(sy) < HEIGHT / 2 then
        marker.GetCenter = function() local u, v = High() return u + WIDTH / 2, v + HEIGHT / 2 end
        C_Navigation.GetDistance = function() return math.sqrt((G.pin.x - me.x) ^ 2 + (G.pin.y - me.y) ^ 2 + (G.pin.z + lift - me.z) ^ 2) end
        clock = clock + 1
        for _ = 1, 3 do Frame() end
        local worst, count = Worst()
        assert(count > 5) near(worst, 0, 12, "pin drawn " .. lift .. " yards off the floor")
    end
end
marker.GetCenter, C_Navigation.GetDistance = honest, nil
W.lastPin = nil W:FromMapPin()
assert(W.db.target.label == "Bank", "a late report of our own pin changes nothing")

-- Guide addons keep their own pin on the map. Theirs never becomes the destination, the trail stays, and it is put
-- back at the end. One steps aside when its pin is taken; the other never does.
local function Same(p, x, y) return p and math.abs(p.position.x - x) < 1e-3 and math.abs(p.position.y - y) < 1e-3 end
WorldMapFrame = nil
for _, stubborn in ipairs({ false, true }) do
    SlashCmdList.TEMPUSCITY("clear")
    C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(1453, 0.6, 0.6))
    assert(W.db.target.label == "Map waypoint")
    Stand("Dungar Longdrink")
    SlashCmdList.TEMPUSCITY("einris")
    local target, taken = W.db.target, 0
    assert(target.label == "Hunter" and not Same(pin, 0.6, 0.6), "ours is on the map")
    for i = 1, 200 do
        local x, y, z = R.Along(W.way.x, W.way.y, W.way.z, 1)
        me.facing = math.atan2(y - me.y, x - me.x)
        me.x, me.y, me.z, real.yaw, clock = x, y, z, me.facing, clock + 0.15
        if not Same(pin, 0.6, 0.6) and (stubborn and i % 10 == 0 or i == 13) then
            tracked, taken = true, taken + 1
            C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(1453, 0.6, 0.6))
        end
        W:Update() Frame()
        assert(W.db.target == target, "a guide's pin is not a destination")
        assert(W.canvas.shown and W.canvas.used > 5, "the trail stays")
    end
    assert(stubborn and taken == 4 and Same(pin, 0.6, 0.6) or not stubborn and taken == 1 and not Same(pin, 0.6, 0.6), "pin after " .. taken)
    SlashCmdList.TEMPUSCITY("clear")
    assert(Same(pin, 0.6, 0.6) and not W.db.target and not G.pin, "the guide's pin is back")
    W:FromMapPin() W:Update()
    assert(not W.db.target, "and is not picked up as a destination")
end
-- With the map open a guide's known pin is still not yours, and nothing touches the pin in combat.
SlashCmdList.TEMPUSCITY("bank")
WorldMapFrame = { IsShown = function() return true end, GetMapID = function() return 1453 end, GetCanvas = widget }
C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(1453, 0.6, 0.6))
assert(W.db.target.label == "Bank")
clock, combat = clock + 10, true
local sets = pinsSet
W:Update() SlashCmdList.TEMPUSCITY("clear") W:Update()
assert(pinsSet == sets)
combat = false W:Update()
pin = nil W:FromMapPin()
SlashCmdList.TEMPUSCITY("bank")

-- Your own map pin wins over ours.
C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(1453, 0.5, 0.5))
assert(W.db.target.label == "Map waypoint")
W:Update()
assert(pin and pin.position.x == 0.5 and not W.route and not W.canvas.shown, "your pin stays")

-- Words: a search with several matches opens the list; no match says so; clear stops.
SlashCmdList.TEMPUSCITY("alchemy")
assert(win.shown and win.search.text == "alchemy")
win.search.scripts.OnEnterPressed(win.search)
assert(W.db.target.label:find("Alchemy") and not win.shown)
SlashCmdList.TEMPUSCITY("zzz")
assert(said[#said]:find("No match") and win.shown)
SlashCmdList.TEMPUSCITY("clear")
assert(not W.db.target and not W.way and Same(pin, 0.5, 0.5), "the pin from before is back")
map = 1429
win.shown = false
SlashCmdList.TEMPUSCITY("bank")
assert(win.shown and win.empty.shown and win.empty.text:find("capital") and not W.db.target)
assert(page.key == "citynavigator")
if arg and arg[1] == "-v" then print("jolt", jolt, "walked", left, "pins", pinsSet, "frames checked", seen, frames, "worst pixels", most) end
print("PASS: destination list, ground trail, maps and arrival")
