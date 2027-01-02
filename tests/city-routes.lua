-- Every destination of every capital has a walkable route from every service in it, over the shipped ground.
local T = { Waypoints = {} }
for _, file in ipairs({ "Cities", "CityMaps", "CityRoute" }) do
    assert(loadfile("Modules/Waypoints/" .. file .. ".lua"))("Tempus", T)
end
local W, R = T.Waypoints, T.Waypoints.Route
local function OnGround(map, x, y)
    for cx = -1, 1 do
        for cy = -1, 1 do
            for _, i in ipairs(map.grid[(math.floor(x / 16) + cx) * 65536 + math.floor(y / 16) + cy] or {}) do
                if R.Away(map, i, x, y) < 1 then return true end
            end
        end
    end
end
local routes, worst, slowest = 0, 0, 0
for id, city in pairs(W.cities) do
    local starts = {}
    for i = 1, 2 do
        local row = city.services[i]
        starts[#starts + 1] = assert(W.cityMaps[id].goals[row[2]], row[2])
    end
    for _, group in ipairs({ "services", "classes", "professions" }) do
        for _, row in ipairs(city[group]) do
            local name = city.name .. ": " .. row[2]
            local clock = os.clock()
            local route = assert(R.To(id, row[2]), name)
            slowest = math.max(slowest, os.clock() - clock)
            for _, from in ipairs(starts) do
                route.at = R.Find(route.map, from[1], from[2], from[3])
                local px, py, pz, length = R.From(route, from[1], from[2])
                assert(px, name)
                local goal = route.goal
                assert(math.abs(px[#px] - goal[1]) + math.abs(py[#py] - goal[2]) < 0.01, name .. " ends at its goal")
                local straight = math.sqrt((from[1] - goal[1]) ^ 2 + (from[2] - goal[2]) ^ 2)
                assert(length >= straight - 0.01, name)
                worst = math.max(worst, straight > 50 and length / straight or 0)
                for i = 2, #px do
                    local dx, dy = px[i] - px[i - 1], py[i] - py[i - 1]
                    local d = math.sqrt(dx * dx + dy * dy)
                    for s = 0, d, 2 do
                        local x, y = px[i - 1] + dx * s / math.max(d, 1e-6), py[i - 1] + dy * s / math.max(d, 1e-6)
                        assert(OnGround(route.map, x, y), ("%s: the route leaves the ground at %.1f %.1f"):format(name, x, y))
                    end
                    assert(math.abs(pz[i] - pz[i - 1]) < 2.5 + 2 * d, ("%s: a %.1f yard jump over %.1f"):format(name, pz[i] - pz[i - 1], d))
                end
                routes = routes + 1
            end
        end
    end
end
if arg and arg[1] == "-v" then print(routes, "longest detour", worst, "slowest plan ms", slowest * 1000) end

-- Walking the route: each step is taken from where the last one ended, and the way only gets shorter.
local route = R.To(1453, "Einris Brightspear")
local bank = W.cityMaps[1453].goals["Olivia Burnside"]
route.at = R.Find(route.map, bank[1], bank[2], bank[3])
local x, y, left, steps = bank[1], bank[2], math.huge, 0
while true do
    local px, py, pz, length = R.From(route, x, y)
    assert(px and length < left + 1.5, "the way gets shorter as you follow it")
    left = length
    if length < 3 then break end
    x, y = R.Along(px, py, pz, 1.4)
    steps = steps + 1
    assert(steps < 2000)
end

-- Direct: the shortest walk measured on the ground itself (yards), which a route may exceed by a few percent. These
-- went far around when a doorway between two pieces of ground was lost.
for _, q in ipairs({
    { 1455, "Innkeeper Firebrew", "Thistleheart", 420 }, { 1455, "Bink", "Eldrun Stormbreaker", 181 },
    { 1453, "Innkeeper Allison", "Arnold Leland", 167 }, { 1453, "Betty Quin", "Sylista", 285 },
    { 1454, "Doras", "Gest", 305 }, { 1457, "Idriana", "Ilyenia Moonfire", 207 }, { 1458, "Basil Frye", "Archibald", 37 },
}) do
    local from = W.cityMaps[q[1]].goals[q[2]]
    local way = R.To(q[1], q[3])
    way.at = R.Find(way.map, from[1], from[2], from[3])
    local _, _, _, length = R.From(way, from[1], from[2])
    assert(length < q[4] * 1.06, ("%s to %s is %d yards, not %d"):format(q[2], q[3], length, q[4]))
end

-- Places without ground, and people without a map, have no route.
assert(R.To(1453, "Nobody") == nil and R.To(1, "Nobody") == nil)
route.at = nil
assert(R.From(route, 0, 0) == nil)
route.at = nil
assert(R.From(route, bank[1], bank[2], true), "a route can start without knowing the floor")
print("PASS: walkable routes to every city destination")
