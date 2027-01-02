-- Walking routes through the capitals, over the walkable ground in CityMaps.lua.
-- World yards throughout: x grows north, y grows west.
local _, T = ...
local W = T.Waypoints
local R = {}
W.Route = R
local floor, sqrt, huge = math.floor, math.sqrt, math.huge

local CELL = 16      -- yards per bucket of the lookup grid
local MARGIN = 0.8   -- how far a route stays off corners
local SPACING = 4    -- yards between places along an opening that routes are planned over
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
        m.vx[count] = city.x + (value[a] * 90 + value[b]) * 0.4
        m.vy[count] = city.y + (value[c] * 90 + value[d]) * 0.4
        m.vz[count] = city.z + (value[e] * 90 + value[f]) * 0.2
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
        -- Corners run counterclockwise, as packed: the left end of an exit is its second corner. Not judged by
        -- the shape here: a turned one would not connect to its neighbors.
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
    R.Portals(m)
    return m
end

-- The openings between polygons, kept MARGIN off walls only: a corner in the middle of a floor is no obstacle. Places
-- along each opening are the stations routes are planned over.
function R.Portals(m)
    local vx, vy, vz = m.vx, m.vy, m.vz
    local wall = {}
    for i, p in ipairs(m.polys) do
        local open = {}
        for _, k in pairs(m.links[i]) do open[k] = true end
        for k = 1, #p do
            if not open[k] then wall[p[k]], wall[p[k % #p + 1]] = true, true end
        end
    end
    m.portals, m.nx, m.ny, m.portal, m.nodes = {}, {}, {}, {}, {}
    for i = 1, #m.polys do m.nodes[i] = {} end
    for i, p in ipairs(m.polys) do
        for j, k in pairs(m.links[i]) do
            if i < j then
                local a, b = p[k], p[k % #p + 1]
                local dx, dy, dz = vx[b] - vx[a], vy[b] - vy[a], vz[b] - vz[a]
                local wide = sqrt(dx * dx + dy * dy)
                local ta = wall[a] and math.min(0.5, MARGIN / wide) or 0
                local tb = wall[b] and math.min(0.5, MARGIN / wide) or 0
                -- Seen from i on the way to j: right end, then left end.
                local o = { i = i, j = j, rx = vx[a] + dx * ta, ry = vy[a] + dy * ta, rz = vz[a] + dz * ta,
                    lx = vx[b] - dx * tb, ly = vy[b] - dy * tb, lz = vz[b] - dz * tb }
                m.portals[#m.portals + 1] = o
                local room = wide * (1 - ta - tb)
                local parts = room < 1 and 0 or math.ceil(room / SPACING)
                for q = 0, parts do
                    local t = parts == 0 and 0.5 or q / parts
                    local n = #m.nx + 1
                    m.nx[n], m.ny[n], m.portal[n] = o.rx + (o.lx - o.rx) * t, o.ry + (o.ly - o.ry) * t, o
                    m.nodes[i][#m.nodes[i] + 1], m.nodes[j][#m.nodes[j] + 1] = n, n
                end
            end
        end
    end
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
                    local s = d * 40 + (z and math.abs(h - z) * 10 or high and -h / 10 or h / 10)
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

-- For every station, how far the goal is, which station comes next, and the polygon crossed to get there.
local function Flood(m, goalAt, gx, gy)
    local nx, ny, nodes, portal = m.nx, m.ny, m.nodes, m.portal
    local cost, nextTo, via, done = {}, {}, {}, {}
    local heap, keys, size = {}, {}, 0
    local function Push(n, c)
        size = size + 1
        local at = size
        while at > 1 do
            local up = floor(at / 2)
            if keys[up] <= c then break end
            heap[at], keys[at] = heap[up], keys[up]
            at = up
        end
        heap[at], keys[at] = n, c
    end
    for _, n in ipairs(nodes[goalAt]) do
        local dx, dy = nx[n] - gx, ny[n] - gy
        cost[n], via[n] = sqrt(dx * dx + dy * dy), goalAt
        Push(n, cost[n])
    end
    while size > 0 do
        local n, d = heap[1], keys[1]
        local last, lastKey = heap[size], keys[size]
        size = size - 1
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
        if not done[n] then
            done[n] = true
            -- Only on through the other side: going on in the polygon it came from is never shorter.
            local o = portal[n]
            local i = o.i == via[n] and o.j or o.i
            local x, y, list = nx[n], ny[n], nodes[i]
            for q = 1, #list do
                local k = list[q]
                if not done[k] then
                    local dx, dy = nx[k] - x, ny[k] - y
                    local c = d + sqrt(dx * dx + dy * dy)
                    if c < (cost[k] or huge) then
                        cost[k], nextTo[k], via[k] = c, n, i
                        Push(k, c)
                    end
                end
            end
        end
    end
    return cost, nextTo, via
end

local function Side(ax, ay, bx, by, cx, cy) return (bx - ax) * (cy - ay) - (cx - ax) * (by - ay) end

-- The corners of the shortest line from x, y through a row of openings to gx, gy. Each has the number of the opening
-- it lies on.
local function Pull(row, x, y, gx, gy)
    local n = #row
    local cx, cy, ce = { x }, { y }, { 0 }
    local ax, ay, e, l, r = x, y, 1, 1, 1
    local function Ends(at)
        local o = row[at]
        if not o then return gx, gy, gx, gy end
        return o[1], o[2], o[3], o[4]
    end
    local clx, cly, crx, cry = Ends(1)
    while e <= n + 1 do
        local nlx, nly, nrx, nry = Ends(e)
        local corner
        if Side(ax, ay, crx, cry, nrx, nry) >= 0 then
            if (ax == crx and ay == cry) or Side(ax, ay, clx, cly, nrx, nry) < 0 then crx, cry, r = nrx, nry, e
            else corner, ax, ay = l, clx, cly end
        end
        if not corner and Side(ax, ay, clx, cly, nlx, nly) <= 0 then
            if (ax == clx and ay == cly) or Side(ax, ay, crx, cry, nlx, nly) > 0 then clx, cly, l = nlx, nly, e
            else corner, ax, ay = r, crx, cry end
        end
        if corner then
            if corner > n then break end
            cx[#cx + 1], cy[#cy + 1], ce[#ce + 1] = ax, ay, corner
            e, l, r = corner + 1, corner + 1, corner + 1
            clx, cly, crx, cry = Ends(e)
        else
            e = e + 1
        end
    end
    cx[#cx + 1], cy[#cy + 1], ce[#ce + 1] = gx, gy, n + 1
    return cx, cy, ce
end

-- Walks a straight line from polygon `i`. Adds the places where it crosses from one polygon to the next to px, py, pz
-- and returns the polygon it ends in, or nil when a wall is in the way.
local function Straight(m, i, x, y, tx, ty, px, py, pz)
    local vx, vy, vz = m.vx, m.vy, m.vz
    local from, first = nil, #px
    for _ = 1, 400 do
        local p = m.polys[i]
        -- The side the line leaves by: the one it crosses outward soonest.
        local best, out = 1, nil
        for k = 1, #p do
            local a, b = p[k], p[k % #p + 1]
            local ex, ey = vx[b] - vx[a], vy[b] - vy[a]
            local s1 = ex * (y - vy[a]) - ey * (x - vx[a])
            local s2 = ex * (ty - vy[a]) - ey * (tx - vx[a])
            if s2 < -1e-6 and s2 < s1 then
                local t = math.max(0, s1 / (s1 - s2))
                if t < best then best, out = t, k end
            end
        end
        if not out then return i end
        local on
        for j, k in pairs(m.links[i]) do if k == out then on = j break end end
        local a, b = p[out], p[out % #p + 1]
        local cx, cy = x + (tx - x) * best, y + (ty - y) * best
        local ex, ey = vx[b] - vx[a], vy[b] - vy[a]
        local long = ex * ex + ey * ey
        local t = ((cx - vx[a]) * ex + (cy - vy[a]) * ey) / long
        -- Past the end of the side by more than rounding: the line has slipped off this floor.
        local slip = math.max(-t, t - 1, 0) * sqrt(long)
        if not on or on == from or slip > 0.3 then
            for k = #px, first + 1, -1 do px[k], py[k], pz[k] = nil, nil, nil end
            return
        end
        t = math.max(0, math.min(1, t))
        px[#px + 1], py[#py + 1], pz[#pz + 1] = cx, cy, vz[a] + (vz[b] - vz[a]) * t
        from, i = i, on
    end
end

-- The shortest way from x, y in polygon `start`: arrays of x, y and height, with a point wherever the ground changes,
-- so the line follows ramps and stairs.
local function Walk(route, start, x, y)
    local m, goal = route.map, route.goal
    local nx, ny, cost, via, nextTo = m.nx, m.ny, route.cost, route.via, route.nextTo
    local row, polys = {}, { start }
    if start ~= route.goalAt then
        local n, best
        for _, k in ipairs(m.nodes[start]) do
            if cost[k] and via[k] ~= start then
                local c = cost[k] + sqrt((nx[k] - x) ^ 2 + (ny[k] - y) ^ 2)
                if not best or c < best then n, best = k, c end
            end
        end
        if not n then return end
        while n do
            local o = m.portal[n]
            if o.j == via[n] then row[#row + 1] = { o.lx, o.ly, o.rx, o.ry, o.lz, o.rz }
            else row[#row + 1] = { o.rx, o.ry, o.lx, o.ly, o.rz, o.lz } end
            polys[#polys + 1] = via[n]
            n = nextTo[n]
        end
    end
    local cx, cy, ce = Pull(row, x, y, goal[1], goal[2])
    -- Height at each corner, to tell floors above each other apart.
    local cz = { Height(m, start, x, y) }
    for k = 2, #cx do
        local o = row[ce[k]]
        if not o then cz[k] = goal[3]
        elseif cx[k] == o[1] and cy[k] == o[2] then cz[k] = o[5]
        else cz[k] = o[6] end
    end
    local px, py, pz = { x }, { y }, { cz[1] }
    local at, poly = 1, start
    while at < #cx do
        -- Cut straight to the farthest corner in sight; a row of openings can lead around nothing.
        local to, ended
        local had = #px
        for k = math.min(#cx, at + 6), at + 1, -1 do
            ended = Straight(m, poly, cx[at], cy[at], cx[k], cy[k], px, py, pz)
            if ended and math.abs(Height(m, ended, cx[k], cy[k]) - cz[k]) < 1.5 then to = k break end
            for q = #px, had + 1, -1 do px[q], py[q], pz[q] = nil, nil, nil end
        end
        if to then
            poly = ended
        else
            -- Along the openings themselves, as planned.
            to = at + 1
            local ux, uy = cx[to] - cx[at], cy[to] - cy[at]
            for e = ce[at] + 1, math.min(ce[to], #row) do
                local o = row[e]
                local wx, wy = o[1] - o[3], o[2] - o[4]
                local det, t = ux * wy - uy * wx, 0.5
                if math.abs(det) > 1e-9 then t = ((cy[at] - o[4]) * ux - (cx[at] - o[3]) * uy) / det end
                t = math.max(0, math.min(1, t))
                px[#px + 1], py[#py + 1], pz[#pz + 1] = o[3] + t * wx, o[4] + t * wy, o[6] + t * (o[5] - o[6])
            end
            poly = polys[math.min(ce[to], #row) + 1]
        end
        if px[#px] ~= cx[to] or py[#py] ~= cy[to] then
            px[#px + 1], py[#py + 1], pz[#pz + 1] = cx[to], cy[to], cz[to]
        end
        at = to
    end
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
    local cost, nextTo, via = Flood(m, at, goal[1], goal[2])
    return { id = id, map = m, goal = goal, goalAt = at, cost = cost, nextTo = nextTo, via = via }
end

-- The way from x, y to the end of the route: arrays of x, y and height, and its length in yards. Nil when you are
-- off the map, for example inside a room the route does not know.
function R.From(route, x, y, high)
    local m = route.map
    -- The last route may already know which floor you are on.
    local from = route.at or R.lastMap == m and R.lastAt
    local at = from and Follow(m, from, x, y) or Find(m, x, y, nil, high)
    route.at, R.lastMap, R.lastAt = at, m, at
    if not at then return end
    local px, py, pz = Walk(route, at, x, y)
    if not px then return end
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
