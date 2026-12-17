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

-- Skill caps and what lifts them: a trainer rank is learned once the skill reaches `needs`.
P.RANKS = {
    { cap = 75, next = "Journeyman", needs = 50, newCap = 150 },
    { cap = 150, next = "Expert", needs = 125, newCap = 225 },
    { cap = 225, next = "Artisan", needs = 200, newCap = 300 },
}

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

-- The trainer rank to learn next, or nil: only when the cap is reached or the skill is high enough to learn it.
function P.TrainerNote(skill, cap)
    for _, r in ipairs(P.RANKS) do
        if cap == r.cap and isNumber(skill) and skill >= r.needs then
            return ("Learn %s at a trainer: it needs %d skill and raises the cap to %d."):format(r.next, r.needs, r.newCap)
        end
    end
    return nil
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
        plan.note = P.TrainerNote(math.max(from, data.skill or 0), cap) or ("The cap for your current rank is " .. cap .. ".")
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
            current = { entry = best, recipe = best.recipe, from = skill, to = skill, expected = 0 }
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
        plan.note = plan.note or P.TrainerNote(to, cap)
    end
    return plan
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
