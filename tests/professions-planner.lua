-- Professions leveling planner: difficulty ahead, cheapest-per-skill-point picks, caps, gaps, output.
local T = {}
assert(loadfile("Modules/Professions/Planner.lua"))("Tempus", T)
local P = T.Professions.Planner

-- Difficulty ahead of a recipe read at skill 1 as orange with gray at 61: thirds of the way (orange to ~21, yellow to ~41).
local r = { difficulty = 0, skill = 1, gray = 61, reagents = {} }
assert(P.Difficulty(r, 1) == 0 and P.Difficulty(r, 20) == 0, "orange for the first third")
assert(P.Difficulty(r, 21) == 1 and P.Difficulty(r, 40) == 1, "then yellow")
assert(P.Difficulty(r, 41) == 2 and P.Difficulty(r, 60) == 2, "then green")
assert(P.Difficulty(r, 61) == 3 and P.Difficulty(r, 99) == 3, "gray from the gray level")
local y = { difficulty = 1, skill = 41, gray = 61 }
assert(P.Difficulty(y, 50) == 1 and P.Difficulty(y, 51) == 2, "yellow: green halfway to gray")
assert(P.Difficulty({ difficulty = 2, skill = 50, gray = 70 }, 69) == 2 and P.Difficulty({ difficulty = 2, skill = 50, gray = 70 }, 70) == 3)
assert(P.Difficulty({ difficulty = 3, skill = 50, gray = 70 }, 60) == 3, "gray stays gray")
assert(P.Chance(r, 1) == 1 and P.Chance(r, 25) == 0.75 and P.Chance(r, 45) == 0.25 and P.Chance(r, 70) == 0)

-- Prices: reagent 1 costs 10c each, reagent 2 is unknown, reagent 3 is dear.
local prices = { [1] = 10, [3] = 1000 }
local function priceOf(id) return prices[id] end
local resale = { [100] = 30 }
local function resaleOf(id) return resale[id] end
local net, gross, priced = P.CraftCost({ reagents = { { id = 1, qty = 2 } }, output = { id = 100, qty = 1 } }, priceOf, resaleOf)
assert(net == 0 and gross == 20 and priced, "a craft that resells for more than it costs is free, never negative")
net, gross, priced = P.CraftCost({ reagents = { { id = 1, qty = 2 }, { id = 2, qty = 1 } } }, priceOf, resaleOf)
assert(net == 20 and not priced, "a reagent with no price is flagged")

-- A plan from 1 to 30 with two learned recipes.
local cheap = { id = 1, name = "Cheap", difficulty = 0, skill = 1, gray = 40, learned = true, reagents = { { id = 1, qty = 1 } } }       -- 10c, orange to ~14
local dear = { id = 2, name = "Dear", difficulty = 0, skill = 1, gray = 80, learned = true, reagents = { { id = 3, qty = 1 } } }        -- 1000c
local data = { skill = 1, max = 75, recipes = { dear, cheap } }
local plan = P.Plan(data, 1, 30, { priceOf = priceOf })
assert(plan.reached == 30 and plan.stuck == nil, "reached the target")
assert(plan.steps[1].recipe == cheap, "the cheap recipe leads")
local crafts, cost = 0, 0
for _, s in ipairs(plan.steps) do crafts = crafts + s.crafts; cost = cost + s.cost end
assert(cost == plan.cost and crafts > 29 - 1, "costs add up and yellow/green skill points need extra crafts")
assert(plan.steps[1].from == 1 and plan.steps[#plan.steps].to == 30)
for i = 2, #plan.steps do assert(plan.steps[i].from == plan.steps[i - 1].to, "steps follow each other with no gap") end
assert(plan.steps[1].crafts == 14 or plan.steps[1].crafts >= 13, "about one craft per point while orange")
assert(plan.reagents[1].id == 1 and plan.reagents[1].qty >= 14, "the shopping list totals the reagents")

-- A recipe with a missing price only wins when nothing priced is left.
local unknown = { id = 3, name = "Unknown", difficulty = 0, skill = 1, gray = 200, learned = true, reagents = { { id = 2, qty = 1 } } }
local mixed = P.Plan({ skill = 1, max = 75, recipes = { unknown, cheap } }, 1, 10, { priceOf = priceOf })
assert(mixed.steps[1].recipe == cheap and mixed.unpriced == 0, "priced recipes first")
local only = P.Plan({ skill = 1, max = 75, recipes = { unknown } }, 1, 10, { priceOf = priceOf })
assert(only.steps[1].recipe == unknown and only.unpriced == 1, "an unpriced recipe is used when it is all there is")

-- Not learned recipes are never used.
local unlearned = { id = 4, name = "Nope", difficulty = 0, skill = 1, gray = 300, learned = false, reagents = {} }
assert(P.Plan({ skill = 1, max = 75, recipes = { unlearned } }, 1, 10, {}).stuck, "an unlearned recipe is not an option")

-- Stuck: every recipe goes gray before the target.
local stuck = P.Plan({ skill = 1, max = 75, recipes = { { id = 5, name = "Short", difficulty = 0, skill = 1, gray = 12, learned = true, reagents = {} } } }, 1, 30, {})
assert(stuck.stuck and stuck.stuck.skill == 12 and stuck.reached == 12, "the plan stops where nothing gives skill-ups")

-- The cap: a target above it is cut and the trainer is named.
local capped = P.Plan({ skill = 60, max = 75, recipes = { { id = 6, name = "Long", difficulty = 0, skill = 60, gray = 500, learned = true, reagents = {} } } }, 60, 200, {})
assert(capped.to == 75 and capped.reached == 75, "never past the cap")
assert(capped.note:find("Journeyman") and capped.note:find("150"), capped.note)
assert(P.TrainerNote(40, 75) == nil and P.TrainerNote(130, 150):find("Expert") and P.TrainerNote(205, 225):find("Artisan"))
assert(P.TrainerNote(300, 300) == nil)

-- Already there.
assert(#P.Plan(data, 30, 30, {}).steps == 0)

-- Text.
local lines = P.Format(plan, "Alchemy", function(c) return c .. "c" end, function(id) return "Item" .. id end)
local text = table.concat(lines, "\n")
assert(text:find("Alchemy: skill 1 to 30", 1, true) and text:find("Shopping list", 1, true) and text:find("Cheap x", 1, true) and text:find("estimate", 1, true))
print("PASS: professions planner")
