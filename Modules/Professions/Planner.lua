-- Professions leveling planner: the cheapest way to raise a profession from one skill level to another, from the
-- recipes the character knows. Pure logic (no game calls) so it is tested outside the client.
--
-- A recipe is { id, name, link, icon, difficulty, gray, skill, reagents = { { id, qty } }, output = { id, qty } }
-- as read at `skill` (the skill level when it was read): `difficulty` is the game's color then (0 orange,
-- 1 yellow, 2 green, 3 gray) and `gray` is the skill at which it stops giving skill-ups. The game tells only
-- the color it has now, so the colors it will have later are worked out from the gray level (Difficulty).
local _, T = ...
T.Professions = T.Professions or {}
local P = {}
T.Professions.Planner = P

P.ORANGE, P.YELLOW, P.GREEN, P.GRAY = 0, 1, 2, 3

-- The chance a craft raises the skill, by color. The game does not publish these; these are the usual
-- figures for the old professions, so a plan is an estimate and says so.
P.CHANCE = { [0] = 1.0, [1] = 0.75, [2] = 0.25, [3] = 0 }

P.VENDOR_BUY_FACTOR = 4     -- a vendor sells an item for about four times what it buys it back for
P.RESALE_FACTOR = 0.9       -- what is left of an auction price after the cut

-- The rank ladder: a rank covers skill `from` to `to` (its cap) and, past the first, is learned from a trainer
-- once the skill reaches `needs`.
P.LADDER = {
    { name = "Apprentice", from = 1, to = 75 },
    { name = "Journeyman", from = 75, to = 150, needs = 50 },
    { name = "Expert", from = 150, to = 225, needs = 125 },
    { name = "Artisan", from = 225, to = 300, needs = 200 },
}
P.MAX = 300

-- First Aid, Cooking and Fishing climb differently past Journeyman: Expert comes from a book and Artisan from a
-- quest, and Artisan needs 225 skill rather than 200. `how` says where a rank comes from when it is not a trainer.
local BOOK_AND_QUEST = {
    P.LADDER[1], P.LADDER[2],
    { name = "Expert", from = 150, to = 225, needs = 125, how = "book" },
    { name = "Artisan", from = 225, to = 300, needs = 225, how = "quest" },
}
P.LADDERS = { ["First Aid"] = BOOK_AND_QUEST, Cooking = BOOK_AND_QUEST, Fishing = BOOK_AND_QUEST }

-- The rank ladder of a profession (the common one when the profession is not named or has no ladder of its own).
function P.Ladder(profession)
    return profession and P.LADDERS[profession] or P.LADDER
end

-- Where a rank is learned, as the words that follow "Learn Expert".
function P.How(rank)
    return rank.how == "book" and "from its book" or rank.how == "quest" and "from its quest" or "at a trainer"
end

local function isNumber(v) return type(v) == "number" and v == v end

-- The color the recipe has at `skill`, from how it looked when it was read at recipe.skill. Orange recipes
-- are assumed to spend equal thirds of the way to gray as orange, yellow and green; a yellow one has green
-- halfway to gray; a green one stays green until gray.
function P.Difficulty(recipe, skill)
    local d0, s0, gray = recipe.difficulty, recipe.skill, recipe.gray
    if not (isNumber(d0) and isNumber(s0) and isNumber(gray) and isNumber(skill)) then return nil end
    if d0 >= P.GRAY or skill >= gray then return P.GRAY end
    if skill <= s0 then return d0 end
    if d0 == P.ORANGE then
        local span = gray - s0
        if skill >= s0 + span * 2 / 3 then return P.GREEN end
        if skill >= s0 + span / 3 then return P.YELLOW end
        return P.ORANGE
    elseif d0 == P.YELLOW then
        if skill >= (s0 + gray) / 2 then return P.GREEN end
        return P.YELLOW
    end
    return P.GREEN
end

function P.Chance(recipe, skill)
    local d = P.Difficulty(recipe, skill)
    return d and P.CHANCE[d] or 0
end

-- Cost of one craft, in copper: the reagents at `priceOf(itemID)` (copper, or nil when nothing is known),
-- less what the made item resells for at `resaleOf(itemID)`. Never below zero: a craft that pays for
-- itself is free, not a reason to prefer a recipe that gives fewer skill-ups.
-- Returns net, gross reagent cost, whether every reagent had a price.
function P.CraftCost(recipe, priceOf, resaleOf)
    local gross, priced = 0, true
    for _, reagent in ipairs(recipe.reagents or {}) do
        local price = priceOf(reagent.id)
        if isNumber(price) then gross = gross + price * reagent.qty else priced = false end
    end
    local resale = 0
    if recipe.output and recipe.output.id and resaleOf then
        resale = (resaleOf(recipe.output.id) or 0) * (recipe.output.qty or 1)
    end
    local net = gross - resale
    if net < 0 then net = 0 end
    return net, gross, priced
end

-- The rank whose cap is `cap`, and its place in the profession's ladder.
function P.Rank(cap, profession)
    for i, rank in ipairs(P.Ladder(profession)) do
        if rank.to == cap then return rank, i end
    end
end

-- The rank that can be learned now, or nil.
function P.TrainerDue(skill, cap, profession)
    local _, i = P.Rank(cap, profession)
    local nextRank = i and P.Ladder(profession)[i + 1]
    if nextRank and isNumber(skill) and skill >= nextRank.needs then return nextRank end
end

function P.TrainerNote(skill, cap, profession)
    local rank = P.TrainerDue(skill, cap, profession)
    if rank then return ("Learn %s %s: it needs %d skill and raises the cap to %d."):format(rank.name, P.How(rank), rank.needs, rank.to) end
end

-- How many crafts of a recipe the materials held cover, with `have(itemID)` the count held; nil for a recipe
-- with no reagents.
function P.Craftable(recipe, have)
    local crafts
    for _, reagent in ipairs(recipe.reagents or {}) do
        local n = math.floor((have(reagent.id) or 0) / reagent.qty)
        if not crafts or n < crafts then crafts = n end
    end
    return crafts
end

-- The plan from `from` to `to`.
--   data: { skill, max, recipes = { recipe, ... } }
--   opts: priceOf(itemID) -> copper|nil, resaleOf(itemID) -> copper|nil
-- Returns { from, to, cap, steps = { { recipe, from, to, crafts, cost, unpriced } }, reagents = { { id, qty } },
--   cost, reached, stuck = { skill, reason }, note } with steps in order.
function P.Plan(data, from, to, opts)
    opts = opts or {}
    local priceOf = opts.priceOf or function() return nil end
    local resaleOf = opts.resaleOf
    local cap = isNumber(data.max) and data.max or 300
    from = isNumber(from) and from or data.skill or 1
    to = isNumber(to) and to > 0 and to or cap
    local plan = { from = from, to = to, cap = cap, steps = {}, reagents = {}, cost = 0, reached = from, unpriced = 0 }
    if to > cap then
        plan.to = cap
        to = cap
        plan.note = P.TrainerNote(math.max(from, data.skill or 0), cap, data.name) or ("The cap for your current rank is " .. cap .. ".")
    end
    if from >= to then return plan end

    -- Per recipe: the cost of a craft does not depend on the skill, so work it out once.
    local usable = {}
    for _, recipe in ipairs(data.recipes or {}) do
        if recipe.learned ~= false and isNumber(recipe.gray) and isNumber(recipe.difficulty) then
            local net, gross, priced = P.CraftCost(recipe, priceOf, resaleOf)
            usable[#usable + 1] = { recipe = recipe, net = net, gross = gross, priced = priced }
        end
    end

    local current
    local skill = from
    while skill < to do
        local best, bestScore, bestChance
        for _, entry in ipairs(usable) do
            local chance = P.Chance(entry.recipe, skill)
            if chance > 0 then
                -- Cost per expected skill point; recipes with a missing price only win when nothing priced is left.
                local score = entry.net / chance
                if not entry.priced then score = score + 1e12 end
                local better = not best or score < bestScore
                    or (score == bestScore and (chance > bestChance
                        or (chance == bestChance and tostring(entry.recipe.name) < tostring(best.recipe.name))))
                if better then best, bestScore, bestChance = entry, score, chance end
            end
        end
        if not best then
            plan.stuck = { skill = skill, reason = "No recipe you know gives skill-ups at " .. skill
                .. ". Learn new recipes (from your trainer or a vendor) or raise the profession rank." }
            break
        end
        if not (current and current.entry == best) then
            current = { entry = best, recipe = best.recipe, from = skill, to = skill, expected = 0,
                difficulty = P.Difficulty(best.recipe, skill) }
            plan.steps[#plan.steps + 1] = current
        end
        current.expected = current.expected + 1 / bestChance
        skill = skill + 1
        current.to = skill
        plan.reached = skill
    end

    local totals, order = {}, {}
    for _, step in ipairs(plan.steps) do
        local entry = step.entry
        step.crafts = math.ceil(step.expected - 1e-9)
        step.cost = entry.net * step.crafts
        step.unpriced = not entry.priced
        step.entry = nil
        step.expected = nil
        plan.cost = plan.cost + step.cost
        if step.unpriced then plan.unpriced = plan.unpriced + 1 end
        for _, reagent in ipairs(step.recipe.reagents or {}) do
            if not totals[reagent.id] then totals[reagent.id] = 0; order[#order + 1] = reagent.id end
            totals[reagent.id] = totals[reagent.id] + reagent.qty * step.crafts
        end
    end
    for _, id in ipairs(order) do plan.reagents[#plan.reagents + 1] = { id = id, qty = totals[id] } end
    if plan.reached >= to then
        plan.note = plan.note or P.TrainerNote(to, cap, data.name)
    end
    return plan
end

local function ByGray(a, b)
    if a.gray ~= b.gray then return a.gray < b.gray end
    return tostring(a.name) < tostring(b.name)
end

-- The road from 1 to the top as stages, one per rank.
--   view: { name, skill, max, recipes } (recipes nil when the profession was never read)
-- Each stage: { name, from, to, needs, how, state, trained, canTrain, known = { recipe }, learn = { recipe } }
--   state: "done" (the skill is past it), "current" (the skill is inside it) or "ahead"
--   trained: the rank is learned; canTrain: it can be learned from a trainer now
--   known: recipes you know that still give skill-ups inside the stage, soonest to turn gray first
--   learn: recipes not learned yet whose last skill-up falls inside the stage
function P.Guide(view)
    local skill = isNumber(view.skill) and view.skill or 1
    local cap = isNumber(view.max) and view.max or P.LADDER[1].to
    local due = P.TrainerDue(skill, cap, view.name)
    local stages = {}
    for i, rank in ipairs(P.Ladder(view.name)) do
        local state = "ahead"
        if skill >= rank.to then state = "done" elseif i == 1 or skill >= rank.from then state = "current" end
        stages[i] = { name = rank.name, from = rank.from, to = rank.to, needs = rank.needs, how = rank.how, state = state,
            trained = cap >= rank.to, canTrain = due == rank, known = {}, learn = {} }
    end
    for _, recipe in ipairs(view.recipes or {}) do
        local gray = recipe.gray
        if isNumber(gray) and gray > skill then
            if recipe.learned == false then
                local home = stages[#stages]
                for _, stage in ipairs(stages) do
                    if gray <= stage.to then home = stage; break end
                end
                home.learn[#home.learn + 1] = recipe
            elseif recipe.difficulty ~= P.GRAY then
                for i, stage in ipairs(stages) do
                    if stage.state ~= "done" and (i == 1 or gray > stage.from) then stage.known[#stage.known + 1] = recipe end
                end
            end
        end
    end
    for _, stage in ipairs(stages) do
        table.sort(stage.known, ByGray)
        table.sort(stage.learn, ByGray)
    end
    return stages
end

-- What to do next, most pressing first.
--   ctx: { name, skill, max, data (nil when never read), plan (nil without data), have(itemID) -> count held }
-- Each: { kind, tone = "warn" | "good" | "info", title, text, recipe, action = "open" | "shop" }
function P.Suggestions(ctx)
    local out = {}
    local name, skill, cap, plan = ctx.name or "profession", ctx.skill or 0, ctx.max or 0, ctx.plan
    local due = P.TrainerDue(skill, cap, ctx.name)
    if skill >= P.MAX then
        out[#out + 1] = { kind = "maxed", tone = "good", title = "Maxed out", text = ("%s is at %d. Nothing left to level."):format(name, P.MAX) }
    elseif due then
        local how = P.How(due)
        out[#out + 1] = { kind = "train", tone = "warn",
            title = due.how and ("Learn " .. due.name .. " " .. how) or ("Visit a " .. name .. " trainer"),
            text = skill >= cap
                and ("You are at the cap of %d, so nothing gives skill until you learn %s %s. It raises the cap to %d."):format(cap, due.name, how, due.to)
                or ("You can learn %s %s now: it needs %d skill and raises the cap to %d. You have %d point%s left before the cap stops you."):format(
                    due.name, how, due.needs, due.to, cap - skill, cap - skill == 1 and "" or "s") }
    elseif cap > 0 and skill >= cap then
        out[#out + 1] = { kind = "capped", tone = "warn", title = "At the cap",
            text = ("You are at the cap of %d. Learn the next rank at a trainer to keep leveling."):format(cap) }
    end
    if not ctx.data then
        out[#out + 1] = { kind = "read", tone = "info", title = "Recipes not read yet", action = "open",
            text = ("Open the %s window once and Tempus reads its recipes to build a plan. A profession with no recipes levels by gathering."):format(name) }
        return out
    end
    local step = plan and plan.steps[1]
    if step then
        local ready = ctx.have and P.Craftable(step.recipe, ctx.have)
        local text = ("Craft %s about %d time%s to reach %d."):format(step.recipe.name or "the first recipe", step.crafts, step.crafts == 1 and "" or "s", step.to)
        if ready then
            if ready >= step.crafts then text = text .. " You hold the materials for all of them."
            elseif ready > 0 then text = text .. (" You hold the materials for %d."):format(ready)
            else text = text .. " You hold none of the materials yet." end
        end
        out[#out + 1] = { kind = "craft", tone = (ready and ready >= step.crafts) and "good" or "info", title = "Next up", text = text,
            recipe = step.recipe, action = (ready and ready < step.crafts) and "shop" or nil }
    end
    if plan and plan.stuck and skill < cap then
        out[#out + 1] = { kind = "stuck", tone = "warn", text = plan.stuck.reason,
            title = step and ("The plan stops at %d"):format(plan.stuck.skill) or "Nothing you know gives skill-ups" }
    end
    local learn = {}
    for _, recipe in ipairs(ctx.data.recipes or {}) do
        if recipe.learned == false and isNumber(recipe.gray) and recipe.gray > skill then learn[#learn + 1] = recipe end
    end
    if #learn > 0 then
        table.sort(learn, ByGray)
        local names = {}
        for i = 1, math.min(3, #learn) do names[i] = tostring(learn[i].name) end
        out[#out + 1] = { kind = "learn", tone = (plan and plan.stuck) and "warn" or "info", recipe = learn[1],
            title = ("%d recipe%s you have not learned"):format(#learn, #learn == 1 and "" or "s"),
            text = table.concat(names, ", ") .. (#learn > 3 and (" and %d more"):format(#learn - 3) or "")
                .. (#learn == 1 and " still gives" or " still give") .. " skill-ups. The Recipes tab says where each one comes from." }
    end
    if plan and plan.unpriced > 0 then
        out[#out + 1] = { kind = "prices", tone = "info", title = "Some prices are missing",
            text = ("%d step%s reagents with no known price, counted as free. Scan the auction house for real costs."):format(
                plan.unpriced, plan.unpriced == 1 and " uses" or "s use") }
    end
    if isNumber(ctx.data.skill) and skill - ctx.data.skill >= 15 then
        out[#out + 1] = { kind = "stale", tone = "info", title = ("Recipes were read at skill %d"):format(ctx.data.skill), action = "open",
            text = "Open the window again so the recipe colors and the plan are current." }
    end
    return out
end

-- Plan lines for display. money(copper) -> text; nameOf(itemID) -> item name.
function P.Format(plan, profession, money, nameOf)
    local lines = {}
    lines[#lines + 1] = ("%s: skill %d to %d (the cap for your rank is %d)"):format(profession, plan.from, plan.reached, plan.cap)
    if #plan.steps == 0 then
        lines[#lines + 1] = plan.stuck and plan.stuck.reason or "Nothing to do: you are already there."
        if plan.note then lines[#lines + 1] = plan.note end
        return lines
    end
    lines[#lines + 1] = ("Estimated cost: %s%s"):format(money(plan.cost),
        plan.unpriced > 0 and (" (%d step%s have reagents with no known price, counted as free)"):format(plan.unpriced, plan.unpriced == 1 and "" or "s") or "")
    lines[#lines + 1] = ""
    for i, step in ipairs(plan.steps) do
        lines[#lines + 1] = ("%d. %s x%d   skill %d to %d   %s%s"):format(i, step.recipe.name or ("recipe " .. step.recipe.id), step.crafts,
            step.from, step.to, money(step.cost), step.unpriced and "  (price unknown)" or "")
        local needs = {}
        for _, reagent in ipairs(step.recipe.reagents or {}) do
            needs[#needs + 1] = ("%d %s"):format(reagent.qty * step.crafts, nameOf(reagent.id))
        end
        if #needs > 0 then lines[#lines + 1] = "     needs " .. table.concat(needs, ", ") end
    end
    if plan.stuck then lines[#lines + 1] = ""; lines[#lines + 1] = plan.stuck.reason end
    if #plan.reagents > 0 then
        lines[#lines + 1] = ""
        lines[#lines + 1] = "Shopping list:"
        for _, reagent in ipairs(plan.reagents) do lines[#lines + 1] = ("  %d x %s"):format(reagent.qty, nameOf(reagent.id)) end
    end
    if plan.note then lines[#lines + 1] = ""; lines[#lines + 1] = plan.note end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "This is an estimate. Skill-up chances and the colors ahead are worked out from what the game shows now; the plan updates each time you open the profession window."
    return lines
end
