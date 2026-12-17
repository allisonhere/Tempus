-- Professions: the Professions window (plan, guide, recipes, shopping), trainer reminders and the commands. Lives
-- in its own Professions section, next to any profession addon that adds pages there (Reel Catchy for fishing).
local _, T = ...
T.Professions = T.Professions or {}
local PM = { defaults = { profession = "", target = 0, tab = "plan", reminders = true } }
T.Professions.Module = PM

local Planner, Scan = T.Professions.Planner, T.Professions.Scan

-- Written guides by the WoW-Professions.com author: linked, never copied.
PM.GUIDES = {
    ["Alchemy"] = "alchemy-leveling-guide", ["Blacksmithing"] = "blacksmithing-leveling-guide",
    ["Enchanting"] = "enchanting-leveling-guide", ["Engineering"] = "engineering-leveling-guide",
    ["Leatherworking"] = "leatherworking-leveling-guide", ["Tailoring"] = "tailoring-leveling-guide",
    ["Mining"] = "mining-leveling-guide", ["Herbalism"] = "herbalism-leveling-guide",
    ["Skinning"] = "skinning-leveling-guide", ["First Aid"] = "first-aid-leveling-guide",
    ["Cooking"] = "cooking-leveling-guide", ["Fishing"] = "fishing-leveling-guide",
}
PM.GUIDE_BASE = "https://www.wow-professions.com/forever/"

-- The written guide for a profession, or nil when there is none.
function PM.GuideURL(name)
    local page = PM.GUIDES[name]
    return page and (PM.GUIDE_BASE .. page) or nil
end

local function Money(copper)
    if not (type(copper) == "number") then return "?" end
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    if g > 0 then return ("%dg %ds"):format(g, s) end
    if s > 0 then return ("%ds %dc"):format(s, c) end
    return ("%dc"):format(c)
end
PM.Money = Money

-- The plan text for a profession, or nil and a reason.
function PM.PlanText(name, to)
    local plan, reason, view = Scan.MakePlan(name, to)
    if not plan then return nil, reason end
    local lines = Planner.Format(plan, name, Money, Scan.ItemName)
    return table.concat(lines, "\n"), nil, plan, view
end

function PM.ShowPlan(name, to)
    local text, reason = PM.PlanText(name, to)
    if not text then T:Print("%s", reason); return end
    T:ShowText(name .. " leveling plan", "Copy this with Ctrl+C. Prices come from your last auction scan (or about four times the vendor's buyback price for vendor goods).", text)
end

-- A profession name typed loosely: "herb" finds Herbalism. Looks through the character's professions.
local function Match(name)
    name = (name or ""):lower()
    if name == "" then return nil end
    local found
    for _, entry in ipairs(Scan.Professions()) do
        local lower = entry.name:lower()
        if lower == name then return entry.name end
        if lower:find(name, 1, true) == 1 and not found then found = entry.name end
    end
    return found
end

-- /tempus prof [profession] [skill]: the Professions window, on a profession and target level when given.
function PM.Command(rest)
    local words = {}
    for w in (rest or ""):gmatch("%S+") do words[#words + 1] = w end
    local to = tonumber(words[#words])
    if to then table.remove(words) end
    local typed = table.concat(words, " ")
    local name = Match(typed)
    if typed ~= "" and not name then
        T:Print("you have no profession matching \"%s\".", typed)
        return
    end
    local Window = T.Professions.Window
    if name or to then Window.Open(name, to) else Window.Toggle() end
end

-- Trainer reminders: for every profession the game lists, once per profession and rank per session, when the
-- skill is high enough to learn the next rank. Needs only the skill levels, not the recipes, so it works even
-- when a profession's recipes cannot be read. Checked at login, when skills change and when a window opens.
function PM.CheckTrainers()
    local db = T.db and T.db.professions
    if not (db and db.reminders) then return end
    for name, now in pairs(Scan.Skills()) do
        local key = name .. ":" .. tostring(now.max)
        if not Scan.reminded[key] then
            local note = Planner.TrainerNote(now.skill, now.max)
            if note then
                Scan.reminded[key] = true
                T:Print("%s: %s", name, note)
            end
        end
    end
end

-- The window opened but its recipes could not be read: say so once, and how to report it.
function PM.Failed()
    if PM.failedShown then return end
    PM.failedShown = true
    T:Print("Tempus could not read this profession's recipes for the leveling planner. Type |cff%s/tempus planprobe|r with the window open, then /reload, and send the result.", T.accentHex)
end

-- Skills or recipes changed: remind about trainers and redraw the window when it is open.
function PM.Changed()
    PM.CheckTrainers()
    T.Professions.Window.Queue()
end

T:RegisterPage("professions", { key = "planner", label = "Planner & guide", order = 1, build = function(p)
    local cfg = function() return T.db.professions end
    p:Section("Professions window", "Every profession at a glance, with four tabs for the one you pick. Plan is the cheapest way to level from the recipes you know, with suggestions for what to do next. Guide is the road to 300, rank by rank. Recipes lists what gives skill-ups, what each craft costs and where the recipes you have not learned come from. Shopping totals the materials and can send them to your shopping list.")
    p:Add(T.UI.W.Button("Open Professions", function() T.Professions.Window.Open() end, "Also /tempus prof, or /tempus prof engineering 150 to open on a profession and a level.", 200))
    p:Check(cfg, "reminders", "Remind me to visit a trainer", "When your skill is high enough to learn the next rank (Journeyman at 50, Expert at 125, Artisan at 200), Tempus says so in chat once per session.")
    p:Paragraph("Tempus reads a profession's recipes each time its window opens, so open each one once. Costs come from your last auction scan (Convenience > Gear Report), or about four times a vendor's buyback price for vendor goods, less what the finished items resell for.")
    p:Paragraph("The plan is an estimate. The game shows the color of a recipe now, not the colors ahead, and does not publish skill-up chances, so Tempus uses the usual figures (orange always, yellow about three times in four, green about one in four).")
end })

T:NewModule("professions", {
    label = "Professions",
    desc = "A Professions window with a leveling plan, a rank-by-rank guide, a recipe book and a shopping list, plus trainer reminders.",
    defaults = PM.defaults,
    OnEnable = function()
        Scan.OnScanned = PM.Changed
        Scan.OnSkills = PM.Changed
        Scan.OnFailed = PM.Failed
        Scan.Init()
        if C_Timer and C_Timer.After then C_Timer.After(6, PM.CheckTrainers) end
    end,
})
