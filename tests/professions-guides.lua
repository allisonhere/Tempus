-- Professions guides: the registry's helpers, and the shape of every guide file in Modules/Professions/Guides.
-- GUIDE=Engineering checks one file only (the others may not be written yet).
local T = {}
assert(loadfile("Modules/Professions/Guides.lua"))("Tempus", T)
local G = T.Professions.Guides

-- Helpers ---------------------------------------------------------------------------------------------------
local sample = {
    steps = {
        { from = 1, to = 35, note = "a" }, { from = 35, to = 55, note = "b" }, { from = 55, to = 75, note = "c" },
        { from = 75, to = 93, note = "d" }, { from = 100, to = 150, note = "e" },
    },
}
assert(#G.StepsIn(sample, 1, 75) == 3 and #G.StepsIn(sample, 75, 150) == 2 and #G.StepsIn(sample, 150, 225) == 0)
assert(G.StepAt(sample, 1).note == "a" and G.StepAt(sample, 35).note == "b" and G.StepAt(sample, 74).note == "c")
assert(G.StepAt(sample, 95).note == "e", "in a gap: the next step ahead")
assert(G.StepAt(sample, 200) == nil)
local list = { { name = "h", faction = "Horde" }, { name = "a", faction = "Alliance" }, { name = "x" } }
assert(#G.Mine(list, "Horde") == 2 and G.Mine(list, "Horde")[1].name == "h" and #G.Mine(list) == 3 and #G.Mine(nil, "Horde") == 0)
local sides = { Horde = { 1 }, Alliance = { 2, 3 }, Both = { 4 } }
assert(#G.Side(sides, "Alliance") == 3 and G.Side(sides, "Alliance")[1] == 4 and #G.Side(sides) == 4 and #G.Side(nil, "Horde") == 0)
assert(G.Way({ name = "Thund", map = 1454, x = 75.9, y = 24.4 }) == "#1454 75.9 24.4 Thund" and G.Way({ name = "Nobody" }) == nil)
UnitFactionGroup = function() return "Horde" end
assert(G.Faction() == "Horde")
UnitFactionGroup = function() return "Neutral" end
assert(G.Faction() == nil)
UnitFactionGroup = nil

-- The shape of a guide file --------------------------------------------------------------------------------
local FILES = { Alchemy = "Alchemy", Blacksmithing = "Blacksmithing", Enchanting = "Enchanting", Engineering = "Engineering",
    Leatherworking = "Leatherworking", Tailoring = "Tailoring", Mining = "Mining", Herbalism = "Herbalism", Skinning = "Skinning",
    ["First Aid"] = "FirstAid", Cooking = "Cooking", Fishing = "Fishing" }
local RANKS = { Journeyman = true, Expert = true, Artisan = true }
local SIDES = { Horde = true, Alliance = true }
local where

local function fail(msg) error(where .. ": " .. msg, 0) end
local function check(ok, msg) if not ok then fail(msg) end end
local function text(v, what, optional, max)
    if v == nil and optional then return end
    check(type(v) == "string" and v ~= "", what .. " must be a non-empty string")
    check(#v <= (max or 220), what .. " is longer than " .. (max or 220) .. " characters: " .. v:sub(1, 40))
    check(not v:find("|", 1, true) and not v:find("\n", 1, true) and not v:find("<", 1, true), what .. " holds markup or a line break: " .. v:sub(1, 40))
end
local function int(v, what, optional, lo, hi)
    if v == nil and optional then return end
    check(type(v) == "number" and v == math.floor(v) and v >= (lo or 1) and v <= (hi or 1e9), what .. " must be a whole number in range, got " .. tostring(v))
end
local function keys(t, allowed, what)
    check(type(t) == "table", what .. " must be a table")
    for k in pairs(t) do check(allowed[k], what .. " has an unknown field: " .. tostring(k)) end
end
local function set(...) local s = {} for _, k in ipairs({ ... }) do s[k] = true end return s end
local function array(t, what, optional)
    if t == nil and optional then return {} end
    check(type(t) == "table", what .. " must be a list")
    local n = 0
    for k in pairs(t) do check(type(k) == "number", what .. " must be a plain list, has key " .. tostring(k)); n = n + 1 end
    check(n == #t, what .. " has holes")
    return t
end

local ITEM, NPC = set("id", "count", "name", "vendor"), set("name", "zone", "map", "x", "y", "faction", "note")
local function item(v, what, idOptional)
    keys(v, ITEM, what)
    int(v.id, what .. ".id", idOptional)
    int(v.count, what .. ".count", true)
    text(v.name, what .. ".name", false, 60)
    check(v.vendor == nil or v.vendor == true, what .. ".vendor is true or absent")
end
local function npc(v, what)
    keys(v, NPC, what)
    text(v.name, what .. ".name", false, 60)
    text(v.zone, what .. ".zone", true, 60)
    text(v.note, what .. ".note", true)
    check(v.faction == nil or SIDES[v.faction], what .. ".faction is Horde or Alliance")
    if v.map ~= nil or v.x ~= nil or v.y ~= nil then
        int(v.map, what .. ".map")
        check(type(v.x) == "number" and v.x >= 0 and v.x <= 100 and type(v.y) == "number" and v.y >= 0 and v.y <= 100, what .. " x and y are 0 to 100")
    end
end
local function npcs(list, what, optional)
    for i, v in ipairs(array(list, what, optional)) do npc(v, what .. "[" .. i .. "]") end
end
local function sided(t, what, each)
    if t == nil then return end
    keys(t, set("Horde", "Alliance", "Both"), what)
    for side, list in pairs(t) do
        for i, v in ipairs(array(list, what .. "." .. side)) do each(v, what .. "." .. side .. "[" .. i .. "]") end
    end
end

local function validate(name, guide)
    where = name
    keys(guide, set("url", "notes", "materials", "recipes", "trainers", "steps"), "guide")
    check(type(guide.url) == "string" and guide.url:find("^https://www%.wow%-professions%.com/forever/[%w%-]+$"), "url must be the guide's page")
    for i, v in ipairs(array(guide.notes, "notes", true)) do text(v, "notes[" .. i .. "]") end
    check(#(guide.notes or {}) <= 6, "at most 6 notes")

    for i, m in ipairs(array(guide.materials, "materials", true)) do
        local w = "materials[" .. i .. "]"
        keys(m, set("from", "to", "items", "note"), w)
        int(m.from, w .. ".from", false, 1, 300); int(m.to, w .. ".to", false, 1, 300)
        check(m.from < m.to, w .. ": from is below to")
        text(m.note, w .. ".note", true)
        check(#array(m.items, w .. ".items") > 0, w .. " has no items")
        local listed = {}
        for j, v in ipairs(m.items) do
            item(v, w .. ".items[" .. j .. "]"); int(v.count, w .. ".items[" .. j .. "].count")
            check(not listed[v.name], w .. " lists " .. tostring(v.name) .. " twice: one row with the total")
            listed[v.name] = true
        end
    end

    for i, r in ipairs(array(guide.recipes, "recipes", true)) do
        local w = "recipes[" .. i .. "]"
        keys(r, set("id", "name", "skill", "cost", "source", "npcs", "note", "faction"), w)
        int(r.id, w .. ".id", true)
        text(r.name, w .. ".name", false, 80)
        int(r.skill, w .. ".skill", true, 1, 300)
        text(r.cost, w .. ".cost", true, 30)
        text(r.source, w .. ".source", true)
        text(r.note, w .. ".note", true)
        check(r.faction == nil or SIDES[r.faction], w .. ".faction is Horde or Alliance")
        npcs(r.npcs, w .. ".npcs", true)
    end

    if guide.trainers ~= nil then
        keys(guide.trainers, set("start", "ranks", "note"), "trainers")
        text(guide.trainers.note, "trainers.note", true)
        sided(guide.trainers.start, "trainers.start", function(v, w)
            keys(v, set("zone", "npcs", "note"), w)
            text(v.zone, w .. ".zone", false, 60)
            text(v.note, w .. ".note", true)
            npcs(v.npcs, w .. ".npcs", true)
            check(v.npcs or v.note, w .. " names nobody and says nothing")
        end)
        for i, r in ipairs(array(guide.trainers.ranks, "trainers.ranks", true)) do
            local w = "trainers.ranks[" .. i .. "]"
            keys(r, set("rank", "note", "Horde", "Alliance", "Both"), w)
            check(RANKS[r.rank], w .. ".rank is Journeyman, Expert or Artisan")
            text(r.note, w .. ".note", true)
            npcs(r.Horde, w .. ".Horde", true); npcs(r.Alliance, w .. ".Alliance", true); npcs(r.Both, w .. ".Both", true)
        end
    end

    local steps = array(guide.steps, "steps")
    check(#steps >= 3, "a guide has at least three steps")
    local last = 0
    for i, s in ipairs(steps) do
        local w = "steps[" .. i .. "]"
        keys(s, set("from", "to", "title", "make", "gather", "zones", "npcs", "note", "faction"), w)
        int(s.from, w .. ".from", false, 1, 300); int(s.to, w .. ".to", false, 1, 300)
        check(s.from < s.to, w .. ": from is below to")
        check(s.from >= last, w .. " starts before the step above it")
        last = s.from
        text(s.title, w .. ".title", true, 60)
        text(s.note, w .. ".note", true)
        check(s.faction == nil or SIDES[s.faction], w .. ".faction is Horde or Alliance")
        check(s.make or s.gather or s.note, w .. " says nothing to do")
        for j, m in ipairs(array(s.make, w .. ".make", true)) do
            local mw = w .. ".make[" .. j .. "]"
            keys(m, set("spell", "name", "count", "mats", "note", "faction", "alt"), mw)
            int(m.spell, mw .. ".spell", true)
            text(m.name, mw .. ".name", false, 80)
            int(m.count, mw .. ".count", true)
            text(m.note, mw .. ".note", true)
            check(m.faction == nil or SIDES[m.faction], mw .. ".faction is Horde or Alliance")
            check(m.alt == nil or m.alt == true, mw .. ".alt is true or absent")
            for k, v in ipairs(array(m.mats, mw .. ".mats", true)) do item(v, mw .. ".mats[" .. k .. "]", true) end
        end
        for j, v in ipairs(array(s.gather, w .. ".gather", true)) do text(v, w .. ".gather[" .. j .. "]", false, 60) end
        sided(s.zones, w .. ".zones", function(v, zw)
            keys(v, set("zone", "note", "best"), zw)
            text(v.zone, zw .. ".zone", false, 60)
            text(v.note, zw .. ".note", true)
            check(v.best == nil or v.best == true, zw .. ".best is true or absent")
        end)
        npcs(s.npcs, w .. ".npcs", true)
    end
    check(steps[1].from <= 5, "the first step starts at the beginning")
    local top = 0
    for _, s in ipairs(steps) do top = math.max(top, s.to) end
    check(top >= 290, "the steps reach the top, got " .. top)
end

local only = os.getenv("GUIDE")
local checked = 0
for name, file in pairs(FILES) do
    if not only or only == name or only == file then
        local path = "Modules/Professions/Guides/" .. file .. ".lua"
        local chunk, err = loadfile(path)
        assert(chunk, err)
        chunk("Tempus", T)
        assert(G.For(name), path .. " must call G.Add(\"" .. name .. "\", ...)")
        validate(name, G.For(name))
        checked = checked + 1
    end
end
assert(checked > 0, "no guide matched GUIDE=" .. tostring(only))
local count = 0
for name in pairs(G.data) do count = count + 1; assert(FILES[name], "a guide for an unknown profession: " .. name) end
assert(count == checked)
print(("PASS: professions guides (%d)"):format(checked))
