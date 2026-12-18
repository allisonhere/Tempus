-- Gear Advisor: the best set of purchases for an amount of gold. A bounded beam search over slot
-- groups, deterministic, pure (no game calls). It never buys anything; it only proposes.
local _, T = ...
local GA = T.GearAdvisor or {}
T.GearAdvisor = GA
local B = {}
GA.Budget = B

B.PER_GROUP = 8          -- candidates considered per slot group (best score first)
B.BEAM = 300             -- partial plans kept after each group
B.CAPACITY = { finger = 2, trinket = 2 }   -- everything else takes one item
-- Groups that fill the off hand. A two-hander fills both hands, a main-hand weapon the main hand, and a
-- one-hander (group "weapon") either.
B.OFF_HAND = { offhand = true, shield = true, held = true }

local function Num(v) return type(v) == "number" and v == v end

local function Better(a, b)
    if a.worth ~= b.worth then return a.worth > b.worth end
    if a.cost ~= b.cost then return a.cost < b.cost end
    return a.key < b.key
end

-- The hands in use once a plan also holds an item of `group`: main, off, either (a one-hander, which goes
-- wherever there is room). First result false when two hands cannot hold it all. A one-hander goes in the
-- main hand, or in the off hand when the character can dual wield.
local function Hands(st, group, dual)
    local main, off, either = st.main, st.off, st.either
    if group == "twohand" then
        return not (main or off or either), true, true, false
    elseif group == "mainhand" then
        if main then return false end
        main = true
    elseif B.OFF_HAND[group] then
        if off then return false end
        off = true
    elseif group == "weapon" then
        if either then return false end
        either = true
    end
    if either and main and (off or not dual) then return false end
    return true, main, off, either
end

-- cands: { { id, group, price (copper), worth } ... }; groups: the group keys in the order to decide
-- them; dual: the character can dual wield (default no). Entries with no positive worth or a bad price are
-- ignored. Returns { picks, cost, worth } where picks lists the chosen candidates in group order.
function B.Plan(cands, budget, groups, dual)
    if not Num(budget) or budget <= 0 then return { picks = {}, cost = 0, worth = 0 } end
    local by = {}
    for _, c in ipairs(cands) do
        if c.group and Num(c.price) and c.price >= 0 and Num(c.worth) and c.worth > 0 and c.price <= budget then
            by[c.group] = by[c.group] or {}
            table.insert(by[c.group], c)
        end
    end
    for _, list in pairs(by) do
        table.sort(list, function(a, b)
            if a.worth ~= b.worth then return a.worth > b.worth end
            if a.price ~= b.price then return a.price < b.price end
            return a.id < b.id
        end)
        while #list > B.PER_GROUP do table.remove(list) end
    end
    local states = { { picks = {}, cost = 0, worth = 0, key = "", main = false, off = false, either = false, ids = {} } }
    for _, group in ipairs(groups) do
        local list = by[group]
        if list then
            local cap = B.CAPACITY[group] or 1
            local nextStates = {}
            local seen = {}
            local function push(st)
                if not seen[st.key] then
                    seen[st.key] = true
                    nextStates[#nextStates + 1] = st
                end
            end
            for _, st in ipairs(states) do
                push(st)                                          -- buy nothing in this group
                local function extend(from, start, count)
                    for i = start, #list do
                        local c = list[i]
                        local cost = from.cost + c.price
                        local fits, main, off, either = Hands(from, group, dual)
                        if cost <= budget and fits and not from.ids[c.id] then
                            local ids = setmetatable({ [c.id] = true }, { __index = from.ids })
                            local picks = {}
                            for k, v in ipairs(from.picks) do picks[k] = v end
                            picks[#picks + 1] = c
                            local st = { picks = picks, cost = cost, worth = from.worth + c.worth,
                                key = from.key .. "|" .. tostring(c.id), ids = ids,
                                main = main, off = off, either = either }
                            push(st)
                            if count + 1 < cap then extend(st, i + 1, count + 1) end
                        end
                    end
                end
                extend(st, 1, 0)
            end
            table.sort(nextStates, Better)
            while #nextStates > B.BEAM do table.remove(nextStates) end
            states = nextStates
        end
    end
    table.sort(states, Better)
    local best = states[1]
    return { picks = best.picks, cost = best.cost, worth = best.worth }
end
