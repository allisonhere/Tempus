-- Prints every City Navigator destination in world yards: map, x north, y west, name.
local T = { Waypoints = {} }
assert(loadfile("Modules/Waypoints/Cities.lua"))("Tempus", T)
local rect = { [1453] = { -9154.17, -14.584, -7995.83, 1722.92 }, [1454] = { 1338.461, -5083.206, 2273.877, -3680.601 },
    [1455] = { -5096.846, -1504.216, -4569.241, -713.591 }, [1456] = { -1545.833, -527.083, -850, 516.667 },
    [1457] = { 9532.587, 1880.03, 10238.316, 2938.363 }, [1458] = { 1237.841, -86.182, 1877.945, 873.193 } }
for id, city in pairs(T.Waypoints.cities) do
    local r = rect[id]
    for _, group in ipairs({ "services", "classes", "professions" }) do
        for _, d in ipairs(city[group]) do
            print(("%d %.2f %.2f %s/%s"):format(id, r[3] - d[4] / 100 * (r[3] - r[1]), r[4] - d[3] / 100 * (r[4] - r[2]),
                (d[1]:gsub(" ", "_")), (d[2]:gsub(" ", "_"))))
        end
    end
end
