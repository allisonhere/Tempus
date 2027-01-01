-- The glowing trail on the ground ahead of you.
--
-- The game gives addons no way to draw in the world, and does not say where the camera is. It does show one place on
-- screen: the marker of the tracked map pin. With a pin set on the route ahead, where that marker appears tells which
-- way the camera looks, and from that every point of the route can be placed on screen.
local _, T = ...
local W = T.Waypoints
local G = {}
W.Ground = G
local sin, cos, atan2, sqrt, pi = math.sin, math.cos, math.atan2, math.sqrt, math.pi
local secret = issecretvalue or function() return false end
local function Number(n) return not secret(n) and T.Num(n) end

local EYE = 1.8       -- yards above your feet that the camera turns around
local STEP = 0.4      -- yards between dots, close enough to melt into a ribbon
local FIRST, REACH = 4, 36 -- starts past your character, who would otherwise be painted over
local PIN_AHEAD, PIN_NEAR = 55, 30 -- yards, as the crow flies: a close pin says little about the camera

-- The camera stands `zoom` yards behind a point at eye height, looking at it. yaw is counterclockwise from north,
-- pitch is how far it looks down. `focal` turns a slope into pixels.
-- dx north, dy west, dz up from that point. Returns pixels from the middle of the screen, and the distance.
function G.Project(cam, dx, dy, dz)
    local ahead = dx * cos(cam.yaw) + dy * sin(cam.yaw)
    local depth = cam.zoom + ahead * cos(cam.pitch) - dz * sin(cam.pitch)
    if depth < 0.5 then return end
    local right = dx * sin(cam.yaw) - dy * cos(cam.yaw)
    local up = ahead * sin(cam.pitch) + dz * cos(cam.pitch)
    return cam.focal * right / depth, cam.focal * up / depth, depth
end

local function Turn(a) return (a + pi) % (2 * pi) - pi end

-- The reverse: turns the camera so that a place at dx, dy, dz appears at sx, sy. Two directions can fit; the one
-- closer to `guess` is used. False when the place is too close to tell.
function G.Aim(cam, dx, dy, dz, sx, sy, guess)
    local zoom, flat = cam.zoom, dx * dx + dy * dy
    local far = flat + dz * dz
    if far < (zoom + 5) ^ 2 then return false end
    local r, u = sx / cam.focal, sy / cam.focal
    local a = 1 + r * r + u * u
    local depth = (zoom + sqrt(zoom * zoom + a * (far - zoom * zoom))) / a
    local right, up, ahead = r * depth, u * depth, depth - zoom
    if right * right >= flat then return false end
    local along, best = sqrt(flat - right * right), nil
    for side = 1, -1, -2 do
        local pitch = Turn(atan2(up, ahead) - atan2(dz, side * along))
        local yaw = atan2(dy, dx) + atan2(right, side * along)
        local off = math.abs(Turn(yaw - guess))
        if math.abs(pitch) < pi / 2 and (not best or off < best) then
            best, cam.yaw, cam.pitch = off, yaw, pitch
        end
    end
    return best ~= nil
end

local cam = { yaw = 0, pitch = 0.35, zoom = 15, focal = 1 }
G.cam = cam
local offset = 0    -- camera direction against yours, from when the marker was last seen
local aim = { pitch = cam.pitch }   -- the camera as last worked out, before easing
local source, easeYaw, easePitch    -- what it was worked out from, and what is left of the last switch
local last, eye = 0, nil            -- time of the last frame, and your eye height then

local function Call(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a, b = pcall(fn, ...)
    if ok then return a, b end
end

-- Where the game draws the pin, in the canvas's pixels from its middle; nil when it is off screen.
local function Marker(canvas)
    local N = C_Navigation
    if not N then return end
    local valid, clamped = Call(N.HasValidScreenPosition), Call(N.WasClampedToScreen)
    if secret(valid) or secret(clamped) or valid == false or clamped then return end
    local f = Call(N.GetFrame)
    if not (f and f.GetCenter and f:IsShown()) then return end
    local x, y = f:GetCenter()
    if not Number(x) or not Number(y) then return end
    local cx, cy = canvas:GetCenter()
    local scale = f:GetEffectiveScale() / canvas:GetEffectiveScale()
    return x * scale - cx, y * scale - cy
end

-- Heights the marker may be drawn at, from eye height. The game chooses it, and inside a city that is not always the
-- floor: its distance to the pin tells how far above or below you it really is.
local function Heights(pin, x, y, z)
    local ground = pin.z - z
    local far = Call(C_Navigation and C_Navigation.GetDistance)
    local flat = (pin.x - x) ^ 2 + (pin.y - y) ^ 2
    if not Number(far) or far * far < flat + 9 then return { ground } end
    local off = sqrt(far * far - flat)
    if math.abs(off - math.abs(ground + EYE)) < 3 then return { ground } end
    return { off - EYE, -off - EYE }
end

-- Points the camera model where the real camera looks. The marker tells exactly; without it, or when what it says
-- makes no sense, the camera is taken to follow you, as it does while you run.
local function See(canvas, x, y, z, dt)
    local zoom = GetCameraZoom and GetCameraZoom()
    local fov = tonumber(GetCVar and GetCVar("cameraFov")) or 90
    cam.zoom = Number(zoom) and zoom or 15
    -- The setting is the diagonal view angle of a 16:9 picture.
    cam.focal = canvas:GetHeight() * sqrt(16 * 16 + 9 * 9) / (18 * math.tan(math.rad(fov) / 2))
    local facing = GetPlayerFacing and GetPlayerFacing()
    if not Number(facing) then facing = nil end
    local yaw, pitch, pin = facing and facing + offset or aim.yaw or 0, aim.pitch, G.pin
    local sx, sy
    -- A pin that just moved takes a moment to appear in its new place.
    local far = pin and sqrt((pin.x - x) ^ 2 + (pin.y - y) ^ 2) or 0
    if pin and GetTime() - pin.at >= 0.3 and far > PIN_NEAR * 0.7 then sx, sy = Marker(canvas) end
    local best, bestYaw, bestPitch
    if sx then
        for _, dz in ipairs(Heights(pin, x, y, z)) do
            if G.Aim(cam, pin.x - x, pin.y - y, dz + (pin.off or 0), sx, sy, yaw) and cam.pitch > -0.3 and cam.pitch < 1.5 then
                local off = math.abs(Turn(cam.yaw - yaw)) + math.abs(cam.pitch - pitch)
                if not best or off < best then best, bestYaw, bestPitch = off, cam.yaw, cam.pitch end
            end
        end
    end
    G.seen = { sx = sx, sy = sy, aimed = best ~= nil }
    if best and not pin.off then
        -- Our height for a new pin can be a yard off. Take the one at which the view stays as it was.
        pin.off = 0
        if aim.sure and dt < 0.5 then
            pin.off = math.max(-2, math.min(2, far * (math.tan(bestPitch - G.pitch))))
            if G.Aim(cam, pin.x - x, pin.y - y, Heights(pin, x, y, z)[1] + pin.off, sx, sy, yaw) then bestYaw, bestPitch = cam.yaw, cam.pitch end
        end
    end
    if best then
        aim.sure = true
        pin.off = pin.off * math.exp(-dt / 1.5) -- and slowly trust our height again
        if facing then offset = Turn(bestYaw - facing) end
    else
        -- Off screen for a while, not just moved: the camera has swung back behind you.
        if not pin or GetTime() - pin.at > 0.5 then offset = offset * math.exp(-dt / 0.5) end
        bestYaw, bestPitch = facing and facing + offset or yaw, pitch
    end
    -- Another pin, or none, sees the camera a little differently. Ease over instead of jumping.
    local from = best and pin or "you"
    if from ~= source then
        if source and dt < 0.5 then 
            -- Your own turn since the last frame is not part of the difference.
            easeYaw, easePitch = Turn(G.yaw + (facing and G.facing and facing - G.facing or 0) - bestYaw), G.pitch - bestPitch
        else easeYaw, easePitch = 0, 0 end
        source = from
    end
    easeYaw, easePitch = easeYaw * math.exp(-dt / 0.12), easePitch * math.exp(-dt / 0.3)
    aim.yaw, aim.pitch = bestYaw, bestPitch
    cam.yaw, cam.pitch = bestYaw + easeYaw, bestPitch + easePitch
    G.yaw, G.pitch, G.facing = cam.yaw, cam.pitch, facing
    return best ~= nil or facing ~= nil
end

-- The game has one map pin for everyone, and guide addons keep theirs on it. Theirs is put back when you arrive.
-- When one takes the pin back on the way, ours returns a few times (guides step aside for it), then theirs stays;
-- the camera can be told from theirs as well when it stands in this city.
local TAKE_BACK, WAIT = 3, 3
local theirs, lost, wait = nil, 0, 0

function G.Begin()
    theirs, lost, wait = nil, 0, 0
    aim.sure = false
end

function G.PinTaken(map, x, y)
    G.pin, lost, wait = nil, lost + 1, GetTime() + WAIT
    theirs = map and { map, x, y } or nil
    local route = W.route
    if not theirs or not route or map ~= route.id then return end
    local wx, wy = W.ToWorld(map, x, y)
    local at = wx and W.Route.Find(route.map, wx, wy, nil, true)
    if at then G.pin = { route = route, x = wx, y = wy, z = W.Route.Height(route.map, at, wx, wy), at = GetTime(), theirs = true } end
end

-- The pin became yours: nothing of ours to tidy up.
function G.Forget()
    G.pin, theirs = nil, nil
end

-- Keeps the map pin on the route some way ahead. Moving it is rare: when you come near it or the route changes.
-- Not in combat, when the map may not touch its pins for an addon.
function G.MovePin(route, px, py, pz, length)
    local now, pin = GetTime(), G.pin
    if InCombatLockdown and InCombatLockdown() then return end
    if lost > 0 and (not pin or pin.theirs) and (lost > TAKE_BACK or now < wait) then return end
    if pin and not pin.theirs then
        if pin.route == route then
            -- Still on the way, and not too close?
            local gone, on = 0, false
            for i = 2, #px do
                local ax, ay = px[i - 1], py[i - 1]
                local dx, dy = px[i] - ax, py[i] - ay
                local d = sqrt(dx * dx + dy * dy)
                local t = d > 0 and math.max(0, math.min(1, ((pin.x - ax) * dx + (pin.y - ay) * dy) / (d * d))) or 0
                if (ax + dx * t - pin.x) ^ 2 + (ay + dy * t - pin.y) ^ 2 < 36 then on = true break end
                gone = gone + d
                if gone > 400 then break end
            end
            if on and (pin.last or (pin.x - px[1]) ^ 2 + (pin.y - py[1]) ^ 2 > PIN_NEAR ^ 2) then return end
        end
        if now - pin.at < 1 then return end
    end
    if not (C_Map and C_Map.SetUserWaypoint and UiMapPoint and C_SuperTrack) then return end
    local x, y, z, final = px[#px], py[#py], pz[#pz], true
    for i = 2, #px do
        -- Stretches can be long: look every few yards.
        local dx, dy, dz = px[i] - px[i - 1], py[i] - py[i - 1], pz[i] - pz[i - 1]
        local parts = math.max(1, math.ceil(sqrt(dx * dx + dy * dy) / 5))
        for k = 1, parts do
            local t = k / parts
            local cx, cy = px[i - 1] + dx * t, py[i - 1] + dy * t
            if (cx - px[1]) ^ 2 + (cy - py[1]) ^ 2 > PIN_AHEAD ^ 2 then x, y, z, final = cx, cy, pz[i - 1] + dz * t, false break end
        end
        if not final then break end
    end
    local u, v = W.ToMap(route.id, x, y)
    if not u or (C_Map.CanSetUserWaypointOnMap and not Call(C_Map.CanSetUserWaypointOnMap, route.id)) then return end
    if not pin and not theirs then
        local map, tx, ty = W.PinNow()
        if map then theirs = { map, tx, ty } end
    end
    W.placing = true
    local ok = pcall(C_Map.SetUserWaypoint, UiMapPoint.CreateFromCoordinates(route.id, u, v))
    if ok then pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true) end
    W.placing = nil
    W:KeepPin()
    G.pin = ok and { route = route, x = x, y = y, z = z, at = now, last = final } or nil
end

function G.DropPin()
    -- In combat it waits: W:Update asks again.
    if not G.pin or (InCombatLockdown and InCombatLockdown()) then return end
    local mine = not G.pin.theirs
    G.pin, offset = nil, 0
    if not mine then theirs = nil return end
    W.placing = true
    if theirs then
        pcall(C_Map.SetUserWaypoint, UiMapPoint.CreateFromCoordinates(theirs[1], theirs[2], theirs[3]))
        pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true)
        theirs = nil
    else
        pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, false)
        pcall(C_Map.ClearUserWaypoint)
    end
    W.placing = nil
    W:KeepPin()
end

local function Dot(canvas, i)
    local dot = canvas.dots[i]
    if not dot then
        dot = canvas:CreateTexture(nil, "ARTWORK")
        dot.tempus = true
        dot:SetTexture("Interface\\AddOns\\Tempus\\media\\trail-glow")
        dot:SetBlendMode("ADD")
        -- Glide between pixels instead of hopping from one to the next.
        if dot.SetSnapToPixelGrid then dot:SetSnapToPixelGrid(false) dot:SetTexelSnappingBias(0) end
        canvas.dots[i] = dot
    end
    return dot
end

-- Called every frame while there is a route. px, py, pz is the way ahead, last worked out from a moment ago; x, y is
-- where you are now. Dots stand on fixed places on the ground, counted back from the destination, so they stay put
-- while you and the camera move.
function G.Draw(canvas, px, py, pz, length, x, y)
    local now = GetTime()
    local dt = now - last
    last = now
    local floor = (W.route and W.Route.Floor(W.route, x, y) or pz[1]) + EYE
    if not eye or dt > 0.5 or math.abs(floor - eye) > 4 then eye = floor
    else eye = eye + (floor - eye) * (1 - math.exp(-dt / 0.06)) end
    local z, used = eye, 0
    if See(canvas, x, y, z, dt) then
        local color = W.TRAIL_COLOR
        local flat = math.max(0.45, math.min(1, sin(math.max(0, cam.pitch)) + 0.15))
        local walked = sqrt((x - px[1]) ^ 2 + (y - py[1]) ^ 2)
        local gone, at = 0, length % STEP
        for i = 2, #px do
            local ax, ay, az = px[i - 1], py[i - 1], pz[i - 1]
            local dx, dy, dz = px[i] - ax, py[i] - ay, pz[i] - az
            local d = sqrt(dx * dx + dy * dy)
            while at <= gone + d and at - walked <= REACH do
                local t = d > 0 and (at - gone) / d or 0
                local ex, ey = ax + dx * t - x, ay + dy * t - y
                local near = sqrt(ex * ex + ey * ey) - FIRST
                local sx, sy, depth
                if near > 0 then sx, sy, depth = G.Project(cam, ex, ey, az + dz * t + 0.1 - z) end
                if sx then
                    -- A brighter wave runs along the trail toward the destination, faster than you can.
                    local wave = ((length - at) + now * 16) % 12 / 12
                    wave = math.max(0, 1 - math.abs(wave - 0.5) * 5)
                    local size = cam.focal * (1.3 + 0.6 * wave) / depth
                    used = used + 1
                    local dot = Dot(canvas, used)
                    dot:ClearAllPoints()
                    dot:SetPoint("CENTER", canvas, "CENTER", sx, sy)
                    dot:SetSize(size, size * flat)
                    dot:SetVertexColor(color[1], color[2], color[3])
                    dot:SetAlpha((0.3 + 0.4 * wave) * math.max(0, math.min(1, near / 2, (REACH - at + walked) / 12)))
                    dot:Show()
                end
                at = at + STEP
            end
            gone = gone + d
            if at - walked > REACH then break end
        end
    end
    for i = used + 1, canvas.used or 0 do canvas.dots[i]:Hide() end
    canvas.used = used
    return used
end

-- Test build only: what the trail saw, a few times a second, kept in the saved settings to read after a reload.
function G.Record(what, x, y)
    if not TempusDB then return end
    local log = TempusDB.trailLog
    if not log or what == "start" then log = {} TempusDB.trailLog = log end
    if #log > 600 then return end
    local function r(v) return Number(v) and math.floor(v * 100 + 0.5) / 100 or tostring(v) end
    local N, pin, seen, way, c = C_Navigation or {}, G.pin, G.seen or {}, W.way, W.canvas
    log[#log + 1] = table.concat({ r(GetTime()), what, "me", r(x), r(y), way and r(way.z[1]) or "-", "face", r(GetPlayerFacing and GetPlayerFacing()),
        "zoom", r(GetCameraZoom and GetCameraZoom()), "pin", pin and r(pin.x) or "-", pin and r(pin.y) or "-", pin and r(pin.z) or "-",
        "dist", r(Call(N.GetDistance)), "state", r(Call(N.GetTargetState)), "valid", r(Call(N.HasValidScreenPosition)),
        "clamped", r(Call(N.WasClampedToScreen)), "mark", r(seen.sx), r(seen.sy), "aimed", tostring(seen.aimed),
        "cam", r(cam.yaw), r(cam.pitch), r(cam.focal), "way", way and r(way.length) or "-", "dots", c and c.used or "-",
        "shown", tostring(c and c:IsShown()), "in", tostring(IsIndoors and IsIndoors()), "fov", r(GetCVar and tonumber(GetCVar("cameraFov"))) }, " ")
end

function G.Hide(canvas)
    for i = 1, canvas.used or 0 do canvas.dots[i]:Hide() end
    canvas.used = 0
end
