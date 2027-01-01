-- Walking routes through the capitals, over the walkable ground in CityMaps.lua.
-- World yards throughout: x grows north, y grows west.
local _, T = ...
local W = T.Waypoints
local R = {}
W.Route = R
local floor, sqrt, huge = math.floor, math.sqrt, math.huge

local CELL = 16      -- yards per bucket of the lookup grid
local MARGIN = 0.8   -- how far a route stays off corners
local LEAVE = 12     -- farthest the walkable ground may be from you before there is no route

local function Decode(city)
    local value, n = {}, 0
    for c = 35, 126 do
        if c ~= 92 and n < 90 then value[c] = n n = n + 1 end
    end
    local byte = string.byte
    local m = { vx = {}, vy = {}, vz = {}, polys = {}, links = {}, grid = {} }
    local s, count = city.corners, 0
    for at = 1, #s, 6 do
        local a, b, c, d, e, f = byte(s, at, at + 5)
        count = count + 1
        m.vx[count] = city.x + (value[a] * 90 + value[b]) / 4
        m.vy[count] = city.y + (value[c] * 90 + value[d]) / 4
        m.vz[count] = city.z + (value[e] * 90 + value[f]) / 4
    end
    s = city.ground
    local at, edges = 1, {}
    while at <= #s do
        local size = value[byte(s, at)]
        local p, i = {}, #m.polys + 1
        for k = 1, size do
            local a, b, c = byte(s, at + k * 3 - 2, at + k * 3)
            p[k] = (value[a] * 90 + value[b]) * 90 + value[c] + 1
        end
        at = at + 1 + size * 3
        -- Corners run counterclockwise, so the left end of an exit is always its second corner.
        local area = 0
        for k = 1, size do
            local a, b = p[k], p[k % size + 1]
            area = area + m.vx[a] * m.vy[b] - m.vx[b] * m.vy[a]
        end
        if area < 0 then
            for k = 1, floor(size / 2) do p[k], p[size + 1 - k] = p[size + 1 - k], p[k] end
        end
        m.polys[i], m.links[i] = p, {}
        local x0, y0, x1, y1 = huge, huge, -huge, -huge
        for k = 1, size do
            local a, b = p[k], p[k % size + 1]
            local x, y = m.vx[a], m.vy[a]
            x0, y0, x1, y1 = math.min(x0, x), math.min(y0, y), math.max(x1, x), math.max(y1, y)
            local j = edges[b * 65536 + a]
            if j then
                m.links[i][j] = k
                local q = m.polys[j]
                for e = 1, #q do
                    if q[e] == b and q[e % #q + 1] == a then m.links[j][i] = e end
                end
            else
                edges[a * 65536 + b] = i
            end
        end
        for gx = floor(x0 / CELL), floor(x1 / CELL) do
            for gy = floor(y0 / CELL), floor(y1 / CELL) do
                local key = gx * 65536 + gy
                local list = m.grid[key]
                if not list then list = {} m.grid[key] = list end
                list[#list + 1] = i
            end
        end
    end
    return m
end

-- Yards from a point to a polygon seen from above (0 inside), and the closest place on it.
local function Away(m, i, x, y)
    local p, vx, vy = m.polys[i], m.vx, m.vy
    local inside, best, bx, by = true, huge, x, y
    for k = 1, #p do
        local a, b = p[k], p[k % #p + 1]
        local ax, ay = vx[a], vy[a]
        local dx, dy = vx[b] - ax, vy[b] - ay
        if dx * (y - ay) - dy * (x - ax) < 0 then inside = false end
        local t = math.max(0, math.min(1, ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy)))
        local cx, cy = ax + t * dx, ay + t * dy
        local d = (x - cx) * (x - cx) + (y - cy) * (y - cy)
        if d < best then best, bx, by = d, cx, cy end
    end
    if inside then return 0, x, y end
    return sqrt(best), bx, by
end

-- Ground height in a polygon, level with its neighbor's along a shared edge, so it never jumps as you walk.
local function Height(m, i, x, y)
    local p, vx, vy, vz = m.polys[i], m.vx, m.vy, m.vz
    local _, cx, cy = Away(m, i, x, y)
    local a, best, bestOff = p[1], vz[p[1]], huge
    for k = 2, #p - 1 do
        local b, c = p[k], p[k + 1]
        local bx, by, dx, dy = vx[b] - vx[a], vy[b] - vy[a], vx[c] - vx[a], vy[c] - vy[a]
        local det = bx * dy - by * dx
        if math.abs(det) > 1e-9 then
            local px, py = cx - vx[a], cy - vy[a]
            local u, v = (px * dy - py * dx) / det, (bx * py - by * px) / det
            -- How far outside this triangle of the polygon; 0 inside.
            local off = math.max(0, -u, -v, u + v - 1)
            if off < bestOff then bestOff, best = off, vz[a] + u * (vz[b] - vz[a]) + v * (vz[c] - vz[a]) end
        end
    end
    return best
end

-- The polygon at a place. `z` is its height if known. The game does not tell addons how high you stand, so
-- without it `high` picks the top floor (you are under the sky) or else the lowest.
local function Find(m, x, y, z, high)
    local best, score
    local gx, gy = floor(x / CELL), floor(y / CELL)
    for cx = gx - 1, gx + 1 do
        for cy = gy - 1, gy + 1 do
            for _, i in ipairs(m.grid[cx * 65536 + cy] or {}) do
                local d = Away(m, i, x, y)
                if d <= LEAVE then
                    local h = Height(m, i, x, y)
                    local s = d * 20 + (z and math.abs(h - z) * 10 or high and -h / 10 or h / 10)
                    if not score or s < score then best, score = i, s end
                end
            end
        end
    end
    return best
end

-- Where you are now, given where you just were: a few steps over connected ground, so that walking under a bridge
-- does not put you on it.
local function Follow(m, from, x, y)
    local near, dist = nil, 1.5
    local seen, list, at = { [from] = 0 }, { from }, 1
    while list[at] do
        local i = list[at]
        at = at + 1
        local d = Away(m, i, x, y)
        if d == 0 then return i end
        if d < dist then near, dist = i, d end
        if seen[i] < 5 then
            for j in pairs(m.links[i]) do
                if not seen[j] then seen[j] = seen[i] + 1 list[#list + 1] = j end
            end
        end
    end
    return near
end

-- From every polygon, which one to step into next to reach `goal`, by shortest walk.
local function Flood(m, goal, gx, gy)
    local cost, nextTo, ex, ey = { [goal] = 0 }, {}, { [goal] = gx }, { [goal] = gy }
    local heap, keys, size = { goal }, { 0 }, 1
    local vx, vy, vz = m.vx, m.vy, m.vz
    while size > 0 do
        local i, d = heap[1], keys[1]
        local last, lastKey = heap[size], keys[size]
        heap[size], keys[size] = nil, nil
        size = size - 1
        if size > 0 then
            local at = 1
            while true do
                local c = at * 2
                if c > size then break end
                if c < size and keys[c + 1] < keys[c] then c = c + 1 end
                if keys[c] >= lastKey then break end
                heap[at], keys[at] = heap[c], keys[c]
                at = c
            end
            heap[at], keys[at] = last, lastKey
        end
        if d <= cost[i] then
            local p = m.polys[i]
            for j, k in pairs(m.links[i]) do
                local a, b = p[k], p[k % #p + 1]
                local x, y = (vx[a] + vx[b]) / 2, (vy[a] + vy[b]) / 2
                local dx, dy = x - ex[i], y - ey[i]
                -- Doorways count a little extra, so equal routes prefer open streets.
                local wx, wy = vx[a] - vx[b], vy[a] - vy[b]
                local c = d + sqrt(dx * dx + dy * dy) + (wx * wx + wy * wy < 4 and 0.5 or 0)
                if c < (cost[j] or huge) then
                    cost[j], nextTo[j], ex[j], ey[j] = c, i, x, y
                    size = size + 1
                    local at = size
                    while at > 1 do
                        local up = floor(at / 2)
                        if keys[up] <= c then break end
                        heap[at], keys[at] = heap[up], keys[up]
                        at = up
                    end
                    heap[at], keys[at] = j, c
                end
            end
        end
    end
    return nextTo
end

local function Side(ax, ay, bx, by, cx, cy) return (bx - ax) * (cy - ay) - (cx - ax) * (by - ay) end

-- The shortest line from x,y through the exits toward the goal, pulled tight around corners. Returns arrays of x, y
-- and height with a point at every exit, so the line follows ramps and stairs.
local function Walk(m, start, nextTo, x, y, goal)
    local lx, ly, rx, ry, za, zb, n = {}, {}, {}, {}, {}, {}, 0
    local i = start
    while nextTo[i] do
        local j = nextTo[i]
        local p, k = m.polys[i], m.links[i][j]
        local a, b = p[k], p[k % #p + 1]
        local ax, ay, bx, by = m.vx[a], m.vy[a], m.vx[b], m.vy[b]
        local wide = sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
        local t = wide > 0 and math.min(0.5, MARGIN / wide) or 0.5
        local dx, dy, dz = (bx - ax) * t, (by - ay) * t, (m.vz[b] - m.vz[a]) * t
        n = n + 1
        rx[n], ry[n], za[n] = ax + dx, ay + dy, m.vz[a] + dz
        lx[n], ly[n], zb[n] = bx - dx, by - dy, m.vz[b] - dz
        i = j
    end
    n = n + 1
    lx[n], ly[n], rx[n], ry[n], za[n], zb[n] = goal[1], goal[2], goal[1], goal[2], goal[3], goal[3]

    local px, py, pz = { x }, { y }, { Height(m, start, x, y) }
    local function Corner(cx, cy, from, to)
        local sx, sy = px[#px], py[#py]
        for e = from, to do
            -- Where the line crosses this exit.
            local ux, uy, wx, wy = cx - sx, cy - sy, lx[e] - rx[e], ly[e] - ry[e]
            local det = ux * wy - uy * wx
            local t = 0.5
            if math.abs(det) > 1e-9 then t = ((sy - ry[e]) * ux - (sx - rx[e]) * uy) / -det end
            t = math.max(0, math.min(1, t))
            px[#px + 1], py[#py + 1], pz[#pz + 1] = rx[e] + t * wx, ry[e] + t * wy, za[e] + t * (zb[e] - za[e])
        end
    end
    local ax, ay, from = x, y, 1
    local l, r, e = 1, 1, 1
    local clx, cly, crx, cry = lx[1], ly[1], rx[1], ry[1]
    while e <= n do
        local nlx, nly, nrx, nry = lx[e], ly[e], rx[e], ry[e]
        local corner
        if Side(ax, ay, crx, cry, nrx, nry) >= 0 then
            if (ax == crx and ay == cry) or Side(ax, ay, clx, cly, nrx, nry) < 0 then crx, cry, r = nrx, nry, e
            else corner = l end
        end
        if not corner and Side(ax, ay, clx, cly, nlx, nly) <= 0 then
            if (ax == clx and ay == cly) or Side(ax, ay, crx, cry, nlx, nly) > 0 then clx, cly, l = nlx, nly, e
            else corner = -r end
        end
        if corner then
            local at = math.abs(corner)
            if corner > 0 then ax, ay = lx[at], ly[at] else ax, ay = rx[at], ry[at] end
            Corner(ax, ay, from, at)
            from, e, l, r = at + 1, at + 1, at + 1, at + 1
            clx, cly, crx, cry = lx[e], ly[e], rx[e], ry[e]
            if not clx then break end
        else
            e = e + 1
        end
    end
    if from <= n then Corner(goal[1], goal[2], from, n) end
    return px, py, pz
end

-- Starts a route to an NPC in a capital. Returns nil when that city or NPC has no walking map.
function R.To(id, who)
    local city = W.cityMaps and W.cityMaps[id]
    local goal = city and city.goals[who]
    if not goal then return end
    if R.id ~= id then R.map, R.id = Decode(city), id end
    local m = R.map
    local at = Find(m, goal[1], goal[2], goal[3])
    if not at then return end
    return { id = id, map = m, goal = goal, nextTo = Flood(m, at, goal[1], goal[2]), goalAt = at }
end

-- The way from x, y to the end of the route: arrays of x, y and height, and its length in yards. Nil when you are
-- off the map, for example inside a room the route does not know.
function R.From(route, x, y, high)
    local m = route.map
    -- The last route may already know which floor you are on.
    local from = route.at or R.lastMap == m and R.lastAt
    local at = from and Follow(m, from, x, y) or Find(m, x, y, nil, high)
    route.at, R.lastMap, R.lastAt = at, m, at
    if not at or (at ~= route.goalAt and not route.nextTo[at]) then return end
    local px, py, pz = Walk(m, at, route.nextTo, x, y, route.goal)
    local length = 0
    for i = 2, #px do length = length + sqrt((px[i] - px[i - 1]) ^ 2 + (py[i] - py[i - 1]) ^ 2) end
    return px, py, pz, length
end

-- Height of the ground under you, between two looks at the route.
function R.Floor(route, x, y)
    local at = route.at and Follow(route.map, route.at, x, y)
    return at and Height(route.map, at, x, y)
end

-- A point some yards along a way, or its end.
function R.Along(px, py, pz, yards)
    for i = 2, #px do
        local dx, dy = px[i] - px[i - 1], py[i] - py[i - 1]
        local d = sqrt(dx * dx + dy * dy)
        if d >= yards and d > 0 then
            local t = yards / d
            return px[i - 1] + dx * t, py[i - 1] + dy * t, pz[i - 1] + (pz[i] - pz[i - 1]) * t
        end
        yards = yards - d
    end
    return px[#px], py[#py], pz[#pz]
end

R.Away, R.Find, R.Height = Away, Find, Height
