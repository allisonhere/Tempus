-- Professions: the leveling planner, trainer reminders and guide links. Lives in its own Professions section,
-- next to any profession addon that adds pages there (Reel Catchy for fishing).
local _, T = ...
T.Professions = T.Professions or {}
local PM = { defaults = { profession = "", target = 0, reminders = true } }
T.Professions.Module = PM

local Planner, Scan = T.Professions.Planner, T.Professions.Scan

-- Guides by the WoW-Professions.com author: linked, never copied.
PM.GUIDES = {
    { "Alchemy", "alchemy-leveling-guide" }, { "Blacksmithing", "blacksmithing-leveling-guide" },
    { "Enchanting", "enchanting-leveling-guide" }, { "Engineering", "engineering-leveling-guide" },
    { "Leatherworking", "leatherworking-leveling-guide" }, { "Tailoring", "tailoring-leveling-guide" },
    { "Mining", "mining-leveling-guide" }, { "Herbalism", "herbalism-leveling-guide" },
    { "Skinning", "skinning-leveling-guide" }, { "First Aid", "first-aid-leveling-guide" },
    { "Cooking", "cooking-leveling-guide" }, { "Fishing", "fishing-leveling-guide" },
    { "Lockpicking", "lockpicking-leveling-guide" },
}
PM.GUIDE_BASE = "https://www.wow-professions.com/forever/"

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

function PM.GuideText()
    local lines = { "Profession leveling guides for WoW Forever, by the author of WoW-Professions.com:", "" }
    for _, g in ipairs(PM.GUIDES) do lines[#lines + 1] = ("%s: %s%s"):format(g[1], PM.GUIDE_BASE, g[2]) end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "Copy a link into your browser. Tempus does not copy the guides; the routes and trainer locations are theirs."
    return table.concat(lines, "\n")
end

-- A profession name typed loosely: "herb" finds Herbalism.
local function Match(name)
    name = (name or ""):lower()
    if name == "" then return nil end
    local found
    for _, entry in ipairs(Scan.List()) do
        local lower = entry.name:lower()
        if lower == name then return entry.name end
        if lower:find(name, 1, true) == 1 and not found then found = entry.name end
    end
    return found
end

-- /tempus plan [profession] [skill]: the leveling plan; no profession shows the one picked on the page.
function PM.Command(rest)
    rest = rest or ""
    local words = {}
    for w in rest:gmatch("%S+") do words[#words + 1] = w end
    local to = tonumber(words[#words])
    if to then table.remove(words) end
    local typed = table.concat(words, " ")
    local name = Match(typed)
    if not name and typed == "" then name = Match(T.db.professions and T.db.professions.profession) or (Scan.List()[1] and Scan.List()[1].name) end
    if not name then
        if typed ~= "" then T:Print("no scanned profession matches \"%s\". Open the profession's window once so Tempus can read it.", typed)
        else T:Print("no profession scanned yet. Open a profession window once so Tempus can read your recipes.") end
        return
    end
    PM.ShowPlan(name, to)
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

T:RegisterPage("professions", { key = "planner", label = "Leveling planner", order = 1, build = function(p)
    local cfg = function() return T.db.professions end
    p:Section("Leveling planner", "The cheapest way to raise a profession, from the recipes you know. Tempus reads your recipes each time you open a profession window, so open each one once. Cost comes from your last auction scan (Convenience > Gear Report), or about four times a vendor's buyback price for vendor goods, less what the finished items resell for.")
    if #Scan.List() == 0 then Scan.ScanNow() end
    local list = Scan.List()
    if #list == 0 then
        p:Paragraph("No profession read yet. Open a profession window (the hammer and pick button) and this page fills in.")
    else
        local items = {}
        for _, entry in ipairs(list) do items[#items + 1] = { entry.name, entry.name } end
        if Match(T.db.professions.profession) == nil then T.db.professions.profession = list[1].name end
        p:Dropdown(cfg, "profession", "Profession", items, "Only professions whose window you have opened appear here.")
        p:Slider(cfg, "target", "Level to", 0, 300, 5, function(v) return v == 0 and "My current cap" or tostring(v) end, "The skill to plan for. The plan never goes past the cap of your current rank; it tells you when to train the next one.")
        p:Add(T.UI.W.Button("Show plan", function() PM.ShowPlan(T.db.professions.profession, T.db.professions.target) end, "Opens the plan in a window you can copy from. Also /tempus plan herbalism 150.", 200))
        local rows = {}
        local live = Scan.Skills()
        for _, entry in ipairs(list) do
            local now = live[entry.name]
            rows[#rows + 1] = ("%s: skill %s of %s, %d recipes read"):format(entry.name, now and now.skill or entry.data.skill or "?", now and now.max or entry.data.max or "?", #entry.data.recipes)
        end
        p:Paragraph(table.concat(rows, "\n"))
    end
    p:Check(cfg, "reminders", "Remind me to visit a trainer", "When you open a profession window with enough skill to learn the next rank (Journeyman at 50, Expert at 125, Artisan at 200), Tempus says so once per session.")
    p:Paragraph("The plan is an estimate. The game shows the color of a recipe now, not the colors ahead, and does not publish skill-up chances, so Tempus uses the usual figures (orange always, yellow about three times in four, green about one in four). Reopen the window as you level and the plan updates.")
end })

T:RegisterPage("professions", { key = "guides", label = "Guides", order = 2, build = function(p)
    p:Section("Leveling guides", "WoW-Professions.com has route maps, trainer locations and farming spots for every Forever profession. They are the author's work, so Tempus links to them rather than copying them.")
    p:Add(T.UI.W.Button("Show guide links", function()
        T:ShowText("Profession guides", "Copy a link (Ctrl+C) and paste it into your browser.", PM.GuideText())
    end, "Opens a window with a link for every profession.", 200))
end })

T:NewModule("professions", {
    label = "Professions",
    desc = "A leveling planner for your professions, trainer reminders and links to leveling guides.",
    defaults = PM.defaults,
    OnEnable = function()
        Scan.OnScanned = PM.CheckTrainers
        Scan.OnSkills = PM.CheckTrainers
        Scan.OnFailed = PM.Failed
        Scan.Init()
        if C_Timer and C_Timer.After then C_Timer.After(6, PM.CheckTrainers) end
    end,
})
