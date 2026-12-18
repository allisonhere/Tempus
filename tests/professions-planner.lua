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

-- The rank ladder.
assert(P.Rank(75).name == "Apprentice" and P.Rank(300).name == "Artisan" and P.Rank(90) == nil)
assert(P.TrainerDue(49, 75) == nil and P.TrainerDue(50, 75).name == "Journeyman" and P.TrainerDue(75, 75).to == 150)
assert(P.TrainerDue(60, 150) == nil, "already learned")
-- First Aid, Cooking and Fishing: Expert is a book, Artisan a quest at 225, and neither is a trainer.
for _, name in ipairs({ "First Aid", "Cooking", "Fishing" }) do
    assert(P.TrainerDue(200, 225, name) == nil and P.TrainerDue(224, 225, name) == nil, name .. ": Artisan is not due at 200")
    assert(P.TrainerDue(225, 225, name).name == "Artisan", name .. ": Artisan is due at 225")
    assert(P.TrainerNote(225, 225, name) == "Learn Artisan from its quest: it needs 225 skill and raises the cap to 300.", P.TrainerNote(225, 225, name))
    assert(P.TrainerNote(125, 150, name) == "Learn Expert from its book: it needs 125 skill and raises the cap to 225.")
    assert(P.TrainerNote(50, 75, name) == "Learn Journeyman at a trainer: it needs 50 skill and raises the cap to 150.")
    assert(P.Rank(225, name).name == "Expert" and P.Rank(300, name).how == "quest")
end
assert(P.TrainerDue(200, 225, "Mining").name == "Artisan" and P.TrainerNote(200, 225, "Mining"):find("at a trainer", 1, true))
local aid = P.Suggestions({ name = "First Aid", skill = 225, max = 225 })
assert(aid[1].title == "Learn Artisan from its quest" and aid[1].text:find("until you learn Artisan from its quest", 1, true), aid[1].text)
assert(#P.Suggestions({ name = "First Aid", skill = 210, max = 225 }) == 0 or P.Suggestions({ name = "First Aid", skill = 210, max = 225 })[1].kind ~= "train",
    "no trainer suggestion for First Aid at 210")
local stages = P.Guide({ name = "Cooking", skill = 130, max = 150 })
assert(stages[3].how == "book" and stages[3].canTrain and stages[4].needs == 225 and stages[4].how == "quest")
assert(plan.steps[1].difficulty == P.Difficulty(plan.steps[1].recipe, plan.steps[1].from), "a step carries its color")

-- Materials held: the reagent you are shortest of decides; no reagents means no limit to speak of.
local two = { reagents = { { id = 1, qty = 2 }, { id = 2, qty = 1 } } }
assert(P.Craftable(two, function(id) return id == 1 and 9 or 3 end) == 3)
assert(P.Craftable(two, function(id) return id == 1 and 9 or 0 end) == 0)
assert(P.Craftable({ reagents = {} }, function() return 0 end) == nil)

-- The guide: one stage per rank, with where the skill stands and which recipes belong where.
local book = {
    { id = 1, name = "Known low", difficulty = 1, skill = 60, gray = 80, reagents = {} },
    { id = 2, name = "Known long", difficulty = 0, skill = 60, gray = 160, reagents = {} },
    { id = 3, name = "Known gray", difficulty = 3, skill = 60, gray = 40, reagents = {} },
    { id = 4, name = "Learn soon", difficulty = 0, skill = 60, gray = 70, learned = false, reagents = {} },
    { id = 5, name = "Learn later", difficulty = 0, skill = 60, gray = 140, learned = false, reagents = {} },
    { id = 6, name = "Learn last", difficulty = 0, skill = 60, gray = 310, learned = false, reagents = {} },
    { id = 7, name = "Learn never", difficulty = 0, skill = 60, gray = 30, learned = false, reagents = {} },
}
local stages = P.Guide({ skill = 60, max = 75, recipes = book })
assert(#stages == 4 and stages[1].name == "Apprentice" and stages[4].name == "Artisan")
assert(stages[1].state == "current" and stages[1].trained and not stages[1].canTrain)
assert(stages[2].state == "ahead" and not stages[2].trained and stages[2].canTrain, "Journeyman can be learned at 60")
assert(stages[3].state == "ahead" and not stages[3].canTrain and stages[3].needs == 125)
assert(#stages[1].known == 2 and stages[1].known[1].name == "Known low" and stages[1].known[2].name == "Known long", "soonest to turn gray first; gray ones left out")
assert(#stages[2].known == 2, "both still give skill-ups past 75")
assert(#stages[3].known == 1 and stages[3].known[1].name == "Known long" and #stages[4].known == 0, "only what is not gray by the stage's start")
assert(#stages[1].learn == 1 and stages[1].learn[1].name == "Learn soon")
assert(#stages[2].learn == 1 and stages[2].learn[1].name == "Learn later")
assert(#stages[4].learn == 1 and stages[4].learn[1].name == "Learn last", "past the top goes with the last rank")
local later = P.Guide({ skill = 75, max = 75 })
assert(later[1].state == "done" and later[2].state == "current" and not later[2].trained and later[2].canTrain, "at the cap: the next rank is where you stand, untrained")
assert(#later[2].known == 0 and #later[2].learn == 0, "no recipes read is not an error")
local top = P.Guide({ skill = 300, max = 300 })
assert(top[4].state == "done" and top[4].trained)

-- Suggestions, most pressing first.
local function kinds(list) local out = {} for i, s in ipairs(list) do out[i] = s.kind end return table.concat(out, ",") end
local bookData = { skill = 60, recipes = book }
local bookPlan = P.Plan({ skill = 60, max = 75, recipes = book }, 60, 75, {})
local s = P.Suggestions({ name = "Cooking", skill = 60, max = 75, data = bookData, plan = bookPlan, have = function() return 0 end })
assert(kinds(s) == "train,craft,learn", kinds(s))
assert(s[1].tone == "warn" and s[1].title == "Visit a Cooking trainer" and s[1].text:find("Journeyman") and s[1].text:find("15 points left"), s[1].text)
assert(s[2].recipe == bookPlan.steps[1].recipe and s[2].action == nil, "nothing to shop for: the recipe has no reagents")
assert(s[3].title == "3 recipes you have not learned" and s[3].text:find("Learn soon, Learn later, Learn last still give", 1, true), s[3].text)
-- Never read: say so and stop.
s = P.Suggestions({ name = "Mining", skill = 20, max = 75 })
assert(kinds(s) == "read" and s[1].action == "open")
-- At the cap with the next rank due.
s = P.Suggestions({ name = "Mining", skill = 75, max = 75 })
assert(kinds(s) == "train,read" and s[1].text:find("nothing gives skill until you learn Journeyman", 1, true))
-- Materials for the next step: short, part and all.
local needy = { id = 9, name = "Needy", difficulty = 0, skill = 10, gray = 500, reagents = { { id = 1, qty = 2 } } }
local needyPlan = P.Plan({ skill = 10, max = 75, recipes = { needy } }, 10, 14, { priceOf = priceOf })
local function next(have) return P.Suggestions({ name = "X", skill = 10, max = 75, data = { skill = 10, recipes = { needy } }, plan = needyPlan, have = function() return have end })[1] end
assert(next(0).action == "shop" and next(0).text:find("none of the materials"))
assert(next(4).action == "shop" and next(4).text:find("materials for 2%."))
assert(next(8).action == nil and next(8).tone == "good" and next(8).text:find("for all of them"))
-- Stuck, unpriced, stale and maxed.
local short = { id = 5, name = "Short", difficulty = 0, skill = 1, gray = 12, reagents = { { id = 2, qty = 1 } } }
local shortPlan = P.Plan({ skill = 1, max = 75, recipes = { short } }, 1, 30, { priceOf = priceOf })
s = P.Suggestions({ name = "X", skill = 1, max = 75, data = { skill = 1, recipes = { short } }, plan = shortPlan })
assert(kinds(s) == "craft,stuck,prices" and s[2].title == "The plan stops at 12", kinds(s))
s = P.Suggestions({ name = "X", skill = 40, max = 75, data = { skill = 20, recipes = {} }, plan = P.Plan({ skill = 40, max = 75, recipes = {} }, 40, 75, {}) })
assert(kinds(s) == "stuck,stale" and s[1].title == "Nothing you know gives skill-ups", kinds(s))
s = P.Suggestions({ name = "X", skill = 300, max = 300, data = { skill = 300, recipes = {} } })
assert(kinds(s) == "maxed" and s[1].tone == "good")

-- Already there.
assert(#P.Plan(data, 30, 30, {}).steps == 0)

-- Text.
local lines = P.Format(plan, "Alchemy", function(c) return c .. "c" end, function(id) return "Item" .. id end)
local text = table.concat(lines, "\n")
assert(text:find("Alchemy: skill 1 to 30", 1, true) and text:find("Shopping list", 1, true) and text:find("Cheap x", 1, true) and text:find("estimate", 1, true))
print("PASS: professions planner")
