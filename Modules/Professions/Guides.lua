-- Professions guides: the leveling path, trainers, materials and recipes to buy for each profession, as data.
-- The facts come from the WoW Forever guides on WoW-Professions.com, credited and linked in the window; the
-- wording is Tempus's own. One file per profession in Guides/, each calling G.Add. tests/professions-guides.lua
-- holds the shape every file must have.
local _, T = ...
T.Professions = T.Professions or {}
local G = { data = {} }
T.Professions.Guides = G

function G.Add(name, guide) G.data[name] = guide end
function G.For(name) return G.data[name] end

-- The player's side, "Horde" or "Alliance"; nil when the game does not say.
function G.Faction()
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    if faction == "Horde" or faction == "Alliance" then return faction end
end

-- The entries of a list that apply to a side: those with no `faction` and those with that one. A nil side
-- keeps them all.
function G.Mine(list, faction)
    local out = {}
    for _, entry in ipairs(list or {}) do
        if not faction or not entry.faction or entry.faction == faction then out[#out + 1] = entry end
    end
    return out
end

-- A table split by side ({ Horde = {}, Alliance = {}, Both = {} }) as one list for a side: Both first, then
-- that side; every side when nil.
function G.Side(bySide, faction)
    local out = {}
    for _, key in ipairs({ "Both", "Horde", "Alliance" }) do
        if key == "Both" or not faction or key == faction then
            for _, entry in ipairs(bySide and bySide[key] or {}) do out[#out + 1] = entry end
        end
    end
    return out
end

-- The steps that begin inside a skill range (from <= step.from < to), in order.
function G.StepsIn(guide, from, to)
    local out = {}
    for _, step in ipairs(guide.steps or {}) do
        if step.from >= from and step.from < to then out[#out + 1] = step end
    end
    return out
end

-- The step a skill level falls in: the last one with from <= skill < to, else the first one still ahead.
function G.StepAt(guide, skill)
    local at, ahead
    for _, step in ipairs(guide.steps or {}) do
        if step.from <= skill and skill < step.to then at = step end
        if not ahead and step.from > skill then ahead = step end
    end
    return at or ahead
end

-- The waypoint text for a person with a known position ("#map x y name"), or nil.
function G.Way(npc)
    if npc.map and npc.x and npc.y then return ("#%d %.1f %.1f %s"):format(npc.map, npc.x, npc.y, npc.name) end
end
