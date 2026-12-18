-- Gear Advisor verdict tags.
local T = {}
assert(loadfile("Modules/GearAdvisor/Verdicts.lua"))("Tempus", T)
local V = T.GearAdvisor.Verdicts
local G = 10000
local function tags(e) return e.tags and table.concat(e.tags, "|") or "" end

local big = { price = 100 * G, worth = 50, rank = 5 }      -- the biggest gain, dear
local value = { price = 4 * G, worth = 20, rank = 10 }     -- the best deal
local small = { price = 1 * G, worth = 6, rank = 6 }       -- cheap, still a real gain
local tiny = { price = 0.5 * G, worth = 1, rank = 1.4 }    -- too small to call worthwhile
local none = { price = 1 * G, rank = 3 }                   -- no score
V.Tag({ big, value, small, tiny, none }, 10 * G)
assert(tags(big) == "Biggest upgrade", tags(big))
assert(tags(value):find("Best value") and tags(value):find("Best you can afford"), "the best deal you can pay for: " .. tags(value))
assert(tags(small) == "Small upgrade", tags(small))
assert(tags(tiny) == "" and tags(none) == "", "a tiny gain or an unscored item gets no tag")

-- With plenty of gold the biggest upgrade is also affordable: no separate affordability tag.
V.Tag({ big, value }, 1000 * G)
assert(tags(big) == "Biggest upgrade" and not tags(value):find("afford"), tags(value))

-- A craft whose material cost is unknown carries price 0; it is not the affordable or the cheap one.
local dear = { price = 100 * G, worth = 50, rank = 5 }
local deal = { price = 4 * G, worth = 20, rank = 10 }
local unknown = { price = 0, costKnown = false, worth = 30, rank = 3 }
local cheap = { price = 1 * G, worth = 6, rank = 6 }
V.Tag({ dear, deal, unknown, cheap }, 10 * G)
assert(tags(unknown) == "", "no price, no price verdict: " .. tags(unknown))
assert(tags(deal):find("Best you can afford") and tags(cheap) == "Small upgrade", tags(deal) .. " / " .. tags(cheap))
local known = { price = 0, costKnown = true, worth = 30, rank = 3 }
V.Tag({ dear, deal, known }, 10 * G)
assert(tags(known):find("Best you can afford"), "a craft known to cost nothing still counts: " .. tags(known))

-- Tags are reset on every call, and an empty list is fine.
V.Tag({ big, value }, nil)
assert(tags(big) == "Biggest upgrade" and tags(value) == "Best value", tags(value))
V.Tag({}, 5)
print("PASS: verdict tags (biggest, best value, best you can afford, small upgrade)")
