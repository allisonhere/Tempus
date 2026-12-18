-- Professions window: built against a permissive fake frame API and painted from a fake game, so a nil index or a
-- typo shows up here and not in game. Checks what each tab says for a read profession and an unread one.
local widgets = {}
local verbs = { "Set", "Get", "Is", "Show", "Hide", "Clear", "Register", "Enable", "Create", "Hook", "Start",
    "Stop", "Add", "Highlight" }
local numeric = { GetWidth = 100, GetHeight = 100, GetVerticalScroll = 0, GetStringHeight = 12 }

local function Widget(kind, parent)
    local obj = { kind = kind, parent = parent, shown = true, text = "", scripts = {} }
    widgets[#widgets + 1] = obj
    local methods = {}
    function methods.SetText(self, text) self.text = tostring(text) end
    function methods.GetText(self) return self.text end
    function methods.SetShown(self, on) self.shown = on and true or false end
    function methods.Show(self) self.shown = true end
    function methods.Hide(self) self.shown = false end
    function methods.IsShown(self) return self.shown end
    function methods.IsVisible(self)
        local w = self
        while w do
            if not w.shown then return false end
            w = w.parent
        end
        return true
    end
    function methods.SetParent(self, parent) self.parent = parent end
    function methods.SetScript(self, name, fn) self.scripts[name] = fn end
    function methods.HookScript(self, name, fn) self.scripts["hook" .. name] = fn end
    function methods.SetTexture(self, texture) self.texture = texture end
    function methods.SetWidth(self, w) self.width = w end
    function methods.SetHeight(self, h) self.height = h end
    function methods.SetValue(self, v) self.value = v end
    function methods.SetMinMaxValues(self, lo, hi) self.min, self.max = lo, hi end
    function methods.CreateTexture(self) return Widget("Texture", self) end
    function methods.CreateFontString(self) return Widget("FontString", self) end
    return setmetatable(obj, { __index = function(_, key)
        if methods[key] then return methods[key] end
        if numeric[key] then return function() return numeric[key] end end
        for _, verb in ipairs(verbs) do
            if key == verb or (key:sub(1, #verb) == verb and key:sub(#verb + 1, #verb + 1):match("%u")) then
                return function(self) return self end
            end
        end
    end })
end

function CreateFrame(kind, _, parent) return Widget(kind, parent) end
UIParent = Widget("Frame")
GameTooltip = Widget("GameTooltip")
UISpecialFrames = {}
local timers = {}
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
local shift = false
function IsShiftKeyDown() return shift end
function time() return 5000 end
local linked
ChatFrameUtil = { InsertLink = function(link) linked = link end }

local printed, shown, shopped = {}, nil, {}
local pages = {}
local T = {
    accent = { 0.25, 0.76, 1 }, accentHex = "3fc1ff",
    db = { professions = { profession = "", target = 0, tab = "plan", reminders = false } },
    CharacterKey = function() return "Tester - Realm" end,
    Print = function(_, fmt, ...) printed[#printed + 1] = select("#", ...) > 0 and fmt:format(...) or fmt end,
    ShowText = function(_, title, hint, text) shown = { title = title, text = text } end,
    RegisterPage = function(_, section, def) pages[#pages + 1] = def end,
    NewModule = function() end,
    ModuleEnabled = function() return true end,
}
T.Style = {
    FONT = "font",
    C = { card = { 0.1, 0.1, 0.1, 1 }, cardHi = { 0.13, 0.14, 0.17, 1 }, side = { 0.06, 0.07, 0.09, 1 }, line = { 1, 1, 1, 0.07 },
        muted = { 0.5, 0.5, 0.5 }, text = { 0.9, 0.9, 0.9 } },
    Backdrop = function() end,
    FadeIn = function() end,
    Accent = function(obj) return obj end,
    Text = function(parent) return Widget("FontString", parent) end,
    Tex = function(parent) return Widget("Texture", parent) end,
    StatusBar = function(parent) return Widget("StatusBar", parent) end,
}
T.UI = {
    FILL_W = 618, FILL_H = 526,
    FlatButton = function(parent, label, _, _, onClick)
        local b = Widget("Button", parent)
        b.text = Widget("FontString", b)
        b.text:SetText(label)
        b.Click = function(self) onClick(self) end
        b.SetActive = function(self, on) self.active = on end
        return b
    end,
    StyledEditBox = function(parent) return Widget("EditBox", parent) end,
    Tooltip = function() end,
    W = { Button = function() end },
}
T.Shopping = { db = {}, Add = function(_, id, need) shopped[#shopped + 1] = { id = id, need = need }; return {} end }
-- The Tempus window: opening a page builds it once (the panel fills it), shows it and redraws its widgets.
local pageFrame = Widget("Frame", UIParent)
pageFrame.shown = false
local optionsPage
local fakePage = {}
function fakePage.Fill(_, widget, label)
    widget:SetParent(pageFrame)
    fakePage.filled, fakePage.label = widget, label
    return widget
end
T.Options = {
    Open = function(_, key)
        local def
        for _, d in ipairs(pages) do if d.key == key then def = d end end
        assert(def, "no settings page called " .. tostring(key))
        optionsPage = key
        if not fakePage.filled then def.build(fakePage) end
        local was = pageFrame.shown
        pageFrame.shown = true
        local panel = fakePage.filled
        if not was and panel.scripts.OnShow then panel.scripts.OnShow(panel) end
        panel.Refresh()
    end,
    Toggle = function()
        if pageFrame.shown then pageFrame.shown = false else T.Options:Open(optionsPage) end
    end,
}
TempusDB = {}

-- The game: Engineering read (three learned recipes, two not learned), Mining never read.
local profs = { { "Engineering", 136243, 62, 75, 1, 37, 202 }, { "Mining", 136248, 50, 75, 2, 34, 186 } }
function GetProfessions() return 1, 2 end
function GetProfessionInfo(i) return unpack(profs[i]) end
local recipes = {
    [1] = { name = "Rough Blasting Powder", learned = true, relativeDifficulty = 2, maxTrivialLevel = 70, icon = 11 },
    [2] = { name = "Handful of Copper Bolts", learned = true, relativeDifficulty = 1, maxTrivialLevel = 90, icon = 12 },
    [3] = { name = "Reagent Bot", learned = true, relativeDifficulty = 3, maxTrivialLevel = 20, icon = 13 },
    [4] = { name = "Repair Bot", learned = false, relativeDifficulty = 0, maxTrivialLevel = 140, icon = 14 },
    [5] = { name = "Anarchist's Workbench", learned = false, relativeDifficulty = 0, maxTrivialLevel = 300, icon = 15 },
}
local schematics = {
    [1] = { reagentSlotSchematics = { { reagentType = 1, quantityRequired = 1, reagents = { { itemID = 100 } } } }, outputItemID = 200, quantityMin = 1 },
    [2] = { reagentSlotSchematics = { { reagentType = 1, quantityRequired = 2, reagents = { { itemID = 101 } } } }, outputItemID = 201, quantityMin = 1 },
    [3] = { reagentSlotSchematics = {}, outputItemID = 202 },
}
local openedLine, openedRecipe
C_TradeSkillUI = {
    GetBaseProfessionInfo = function() return { professionName = "Engineering", skillLevel = 62, maxSkillLevel = 75 } end,
    GetAllRecipeIDs = function() return { 1, 2, 3, 4, 5 } end,
    GetRecipeInfo = function(id) return recipes[id] end,
    GetRecipeSchematic = function(id) return schematics[id] end,
    GetRecipeSourceText = function(id) return id == 4 and "Trainer" or nil end,
    OpenTradeSkill = function(line) openedLine = line end,
    OpenRecipe = function(id) openedRecipe = id end,
}
Enum = { CraftingReagentType = { Basic = 1 } }
local names = { [100] = "Rough Stone", [101] = "Copper Bar", [200] = "Rough Blasting Powder", [201] = "Handful of Copper Bolts" }
local sell = { [100] = 2, [101] = 10, [200] = 1, [201] = 5 }
C_Item = {
    GetItemInfo = function(link)
        local id = tonumber(tostring(link):match("item:(%d+)"))
        if names[id] then return names[id], "|Hitem:" .. id .. "|h[" .. names[id] .. "]|h", 1, 1, 1, "", "", 1, "", 0, sell[id] end
    end,
    GetItemIconByID = function(id) return 1000 + id end,
}
local held = { [100] = 3 }
function GetItemCount(id) return held[id] or 0 end

for _, file in ipairs({ "Planner", "Scan", "Guides", "Window", "Module" }) do
    assert(loadfile("Modules/Professions/" .. file .. ".lua"))("Tempus", T)
end
local Win, Scan = T.Professions.Window, T.Professions.Scan

local function Visible(w)
    while w do
        if not w.shown then return false end
        w = w.parent
    end
    return true
end
-- The first visible text holding `needle`, and its widget.
local function Find(needle)
    for _, w in ipairs(widgets) do
        if w.kind == "FontString" and w.text:find(needle, 1, true) and Visible(w) then return w end
    end
end
local function Count(needle)
    local n = 0
    for _, w in ipairs(widgets) do
        if w.kind == "FontString" and w.text:find(needle, 1, true) and Visible(w) then n = n + 1 end
    end
    return n
end
local function Has(needle, why) assert(Find(needle), (why or "") .. " missing: " .. needle) end
local function Lacks(needle, why) assert(not Find(needle), (why or "") .. " should be gone: " .. needle) end

-- Opening goes to the Professions page of the Tempus window, which the panel fills. Coming into view reads the
-- game's list; the first profession shows on the Plan tab.
Win.Open()
local f = Win.frame
assert(f and optionsPage == "planner" and fakePage.filled == f and f.parent == pageFrame, "the panel is the Professions page")
assert(f:IsVisible() and #UISpecialFrames == 0, "no window of its own")
assert(fakePage.label:find("Professions", 1, true) and fakePage.label:find("guide", 1, true), "the settings search can find it")
assert(TempusDB.professionData["Tester - Realm"].Engineering, "coming into view reads what the game is listing")
assert(T.db.professions.profession == "Engineering")
-- A chip per profession along the top, read or not, with who can train.
Has("62 / 75  |cffffd24cTrain|r", "the picked profession's chip")
Has("50 / 75  |cffffd24cTrain|r", "the unread profession has a chip too")
assert(#f.cards == 2 and f.cards[1].selected and not f.cards[2].selected and f.cards[2].tip:find("A trainer can teach you Journeyman now", 1, true))
f.cards[2].scripts.OnEnter(f.cards[2]); f.cards[2].scripts.OnLeave(f.cards[2])
Has("13 points to the cap", "header")
assert(f.tabs.plan.active and not f.tabs.guide.active)

-- Plan: suggestions first, then the steps with what they need and what is held.
Has("SUGGESTIONS")
Has("Visit a Engineering trainer")
Has("Next up")
Has("2 recipes you have not learned")
Has("CHEAPEST PATH, 62 TO 75")
Has("Rough Blasting Powder")
Has("Handful of Copper Bolts")
Has("(hold 3)", "a short material says what is held")
Has("An estimate.")
assert(Find("About ") and Find("About ").text:find("crafts"), "the header sums the plan")
local m = Win.model
assert(m.name == "Engineering" and m.plan.reached == 75 and #m.plan.steps == 2)

-- A step row: its tooltip lists the reagents, a click opens the recipe, a shift-click links it.
local stepRow = Find("x" .. m.plan.steps[1].crafts).parent
assert(stepRow.recipe == m.plan.steps[1].recipe)
stepRow.scripts.OnEnter(stepRow)
stepRow.scripts.OnLeave(stepRow)
stepRow.scripts.OnClick(stepRow)
assert(openedRecipe == stepRow.recipe.id, "a click shows the recipe in the game's window")
shift = true
stepRow.scripts.OnClick(stepRow)
assert(linked and linked:find("item:" .. stepRow.recipe.output.id, 1, true), "a shift-click links what it makes")
shift = false

-- The target: down by fives, never below the next point, and back to the cap.
assert(f.toValue.text == "75")
f.minus:Click()
assert(T.db.professions.target == 70 and f.toValue.text == "70" and Win.model.plan.reached == 70)
f.minus:Click(); f.minus:Click(); f.minus:Click()
assert(T.db.professions.target == 63, "never at or below the skill")
f.plus:Click()
assert(T.db.professions.target == 68)
f.capButton:Click()
assert(T.db.professions.target == 0 and f.toValue.text == "75")
f.plus:Click()
assert(T.db.professions.target == 0, "the cap is the top")

-- Guide, with no written guide for the profession: every rank, where the skill stands and a worked-out walkthrough.
Win.SetTab("guide")
assert(f.tabs.guide.active and T.db.professions.tab == "guide")
Lacks("SUGGESTIONS", "the plan rows are put away")
Has("THE ROAD TO 300")
Has("You are here: 62")
Has("Ready to learn at a trainer")
Has("Trainer at 125 skill")
Has("1. Craft ")
Has("Visit a Engineering trainer and learn Journeyman")
Has("Recipes you know that give skill-ups here")
Has("Not learned yet")
Has("skill-ups until 140")
Has("Learn Artisan at a trainer once you reach 200 skill.")
Lacks("SOURCE")

-- A written guide for the profession: its steps under each rank, trainers for the player's side, materials
-- against what is held, recipes to buy, and where it came from. Steps already passed are left out.
local waypoints = {}
T.Waypoints = { db = {}, Command = function(_, text) waypoints[#waypoints + 1] = text end }
function UnitFactionGroup() return "Horde" end
T.Professions.Guides.Add("Engineering", {
    url = "https://www.wow-professions.com/forever/engineering-leveling-guide",
    notes = { "Pairs well with Mining.", "Carry a Blacksmith Hammer." },
    materials = {
        { from = 1, to = 50, items = { { id = 100, count = 2, name = "Rough Stone" } } },
        { from = 1, to = 150, note = "Estimates.", items = { { id = 100, count = 56, name = "Rough Stone" }, { id = 102, count = 27, name = "Weak Flux", vendor = true } } },
    },
    recipes = {
        { id = 16042, name = "Schematic: Thorium Widget", skill = 260, cost = "1g 20s", source = "Engineering suppliers",
          npcs = { { name = "Sovik", zone = "Orgrimmar", map = 1454, x = 75.6, y = 25.2, faction = "Horde" }, { name = "Gearcutter Cogspinner", zone = "Ironforge", faction = "Alliance" } } },
        { name = "Alliance Only Plans", faction = "Alliance" },
    },
    trainers = {
        note = "No trainer in Thunder Bluff.",
        start = {
            Horde = { { zone = "Orgrimmar", npcs = { { name = "Thund", zone = "Orgrimmar", map = 1454, x = 75.9, y = 24.4 } } },
                { zone = "Tirisfal Glades", note = "No trainer here.", npcs = { { name = "Graham Van Talen", zone = "Undercity" } } } },
            Alliance = { { zone = "Ironforge", npcs = { { name = "Jemma Quikswitch", zone = "Ironforge" } } } },
        },
        ranks = { { rank = "Journeyman", note = "Needs level 10.", Horde = { { name = "Nogg", zone = "Orgrimmar", map = 1454, x = 76.1, y = 25.0 } }, Alliance = { { name = "Trixie Quikswitch" } } } },
    },
    steps = {
        { from = 1, to = 35, make = { { spell = 3918, name = "Rough Blasting Powder", count = 56 } } },
        { from = 35, to = 55, make = { { name = "Handful of Copper Bolts", count = 28 } } },
        { from = 55, to = 75, title = "Bombs", note = "Do not craft these unattended.",
          make = { { name = "Rough Copper Bomb", count = 28, mats = { { id = 101, count = 28, name = "Copper Bar" }, { count = 28, name = "Linen Cloth" } }, note = "Keep a few." },
              { name = "Alliance Bomb", count = 1, faction = "Alliance" }, { name = "Crude Scope", alt = true } } },
        { from = 75, to = 93, make = { { name = "Coarse Blasting Powder", count = 27 } }, npcs = { { name = "Supply Vendor", zone = "Orgrimmar" } } },
        { from = 90, to = 120, title = "Alliance detour", faction = "Alliance", note = "Not for the Horde." },
        { from = 125, to = 300, title = "Mining", gather = { "Iron Ore", "Gold Ore" },
          zones = { Horde = { { zone = "Arathi Highlands", best = true, note = "Caves." } }, Alliance = { { zone = "Wetlands" } }, Both = { { zone = "Desolace" } } } },
    },
})
Win.Refresh()
Has("- Pairs well with Mining.")
Lacks("Recipes you know that give skill-ups here", "the written steps stand in for the worked-out lists")
Lacks("Rough Blasting Powder", "1 to 35 is behind a skill of 62")
Lacks("35 to 55")
local here = Find("55 to 75")
assert(here and Find("you are here") and Find("you are here").parent == here.parent, "the step the skill is in is marked")
local body = here.parent.text.text
assert(body:find("^Bombs\n28 x Rough Copper Bomb  |cff8c95a328 Copper Bar, 28 Linen Cloth|r\n") and body:find("Keep a few.", 1, true)
    and body:find("\nor Crude Scope\n", 1, true) and body:find("Do not craft these unattended.", 1, true), body)
assert(not body:find("Alliance Bomb", 1, true), "the other side's recipe is left out")
Has("75 to 93")
Has("27 x Coarse Blasting Powder")
Has("Supply Vendor")
Lacks("Alliance detour")
Has("Gather Iron Ore, Gold Ore")
local zones = Find("Gather Iron Ore, Gold Ore").text
assert(zones:find("Desolace", 1, true) and zones:find("|cffffd24cArathi Highlands|r  |cff8c95a3Caves.|r", 1, true) and not zones:find("Wetlands", 1, true), zones)
-- The rank to learn next names who teaches it; a click points the waypoint arrow there.
Has("Needs level 10.")
local nogg = Find("Nogg").parent
assert(nogg.npc.name == "Nogg" and nogg.way.shown)
Lacks("Trixie Quikswitch")
nogg.scripts.OnEnter(nogg)
nogg.scripts.OnClick(nogg)
assert(waypoints[1] == "#1454 76.1 25.0 Nogg", waypoints[1])
Has("WHERE TO LEARN IT")
Has("No trainer in Thunder Bluff.")
Has("Thund")
Has("No trainer here.")
local graham = Find("Graham Van Talen").parent
assert(not graham.way.shown, "no position, no waypoint")
graham.scripts.OnClick(graham)
assert(#waypoints == 1)
Lacks("Jemma Quikswitch")
T.Waypoints.db = nil
nogg.scripts.OnClick(nogg)
assert(#waypoints == 1 and printed[#printed]:find("Nogg is at 76.1, 25.0 in Orgrimmar", 1, true), "without the Waypoints module the place is said")
T.Waypoints.db = {}
Has("MATERIALS")
Lacks("1 to 50", "a list for a range already passed is left out")
Has("1 to 150")
Has("Weak Flux")
Has("vendor")
Has("3 / 56", "held against the guide's amount")
Has("RECIPES TO BUY OR FIND")
Has("Schematic: Thorium Widget")
Has("skill 260  ·  1g 20s  ·  Engineering suppliers")
Has("Sovik")
Lacks("Gearcutter Cogspinner")
Lacks("Alliance Only Plans")
Has("SOURCE")
Has("come from the WoW Forever Engineering guide on WoW-Professions.com")
local link
for _, w in ipairs(widgets) do
    if w.kind == "EditBox" and Visible(w) then link = w end
end
assert(link and link.text == "https://www.wow-professions.com/forever/engineering-leveling-guide", "the page it came from is linked")
link.scripts.OnTextChanged(link, true)
assert(link.text == "https://www.wow-professions.com/forever/engineering-leveling-guide", "typing in the box does not change the link")
-- The side is not known: nothing is held back.
UnitFactionGroup = nil
Win.Refresh()
Has("Trixie Quikswitch")
Has("Alliance detour")
function UnitFactionGroup() return "Horde" end

-- Recipes: grouped, the unlearned ones with their source.
Win.SetTab("recipes")
Has("GIVES SKILL-UPS NOW, CHEAPEST FIRST")
Has("NOT LEARNED YET")
Has("GRAY")
Has("Green, gray at 70")
Has("Yellow, gray at 90")
Has("gray since 20")
Has("Trainer", "the game's source text")
Has("not learned", "no source given")
Has(" a craft")

-- Shopping: what is short, what it costs, and sending it to the shopping list.
Win.SetTab("shopping")
Has("Still to buy: ")
Has("MATERIALS")
Has("Rough Stone")
Has("Copper Bar")
Has("3 / ", "held against needed")
local add = Find("Add to my list").parent
add:Click()
assert(#shopped == 2 and shopped[1].id == 100 and shopped[1].need == Win.model.plan.reagents[1].qty, "missing materials go to the shopping list with the full amount")
assert(printed[#printed]:find("2 materials for Engineering"))
local itemRow = Find("Rough Stone").parent
itemRow.scripts.OnEnter(itemRow)
shift = true
itemRow.scripts.OnClick(itemRow)
assert(linked:find("item:100", 1, true))
shift = false
-- Holding everything says so.
held = { [100] = 999, [101] = 999 }
Win.Refresh()
Has("You hold everything")
Lacks("Still to buy: ")
held = { [100] = 3 }

-- A profession never read: skill, ladder and trainer advice, with a way to read it.
local mining
for _, card in ipairs(f.cards) do
    if card.profession == "Mining" then mining = card end
end
mining.scripts.OnClick(mining)
assert(T.db.professions.profession == "Mining" and Win.model.plan == nil)
Has("Open the Mining window once", "shopping without a plan")
Win.SetTab("plan")
Has("Visit a Mining trainer")
Has("Recipes not read yet")
Lacks("CHEAPEST PATH")
assert(f.toValue.text == "-" and f.summary.text == "")
f.minus:Click()
assert(T.db.professions.target == 0, "no plan, nothing to aim")
Find("Open window").parent:Click()
assert(openedLine == 186, "opens the game's window by skill line")
f.openButton:Click()
assert(openedLine == 186)
Win.SetTab("recipes")
Has("Recipes not read yet")
Win.SetTab("guide")
Has("Tempus has not read recipes for this profession.")

-- Copy as text hands the saved profession's plan to the text window.
mining = nil
Win.Select("Engineering")
f.copyButton:Click()
assert(shown and shown.title == "Engineering leveling plan")
-- A saved level the skill has passed: the window plans to the cap, and so does the copy.
do
    local was = profs[1][3]
    T.db.professions.target = 70
    profs[1][3] = 72
    Win.Refresh()
    assert(f.toValue.text == "75", "the window falls back to the cap")
    f.copyButton:Click()
    assert(shown.text:find("72 to 75", 1, true) and not shown.text:find("72 to 72", 1, true), "the copy plans what the window shows: " .. shown.text)
    -- The level was picked for Engineering: another profession starts from its own cap.
    T.db.professions.target = 73
    profs[1][3] = 62
    Win.Select("Mining")
    assert(T.db.professions.target == 0 and f.toValue.text ~= "73", "the level does not follow to another profession")
    Win.Select("Mining")
    T.db.professions.target = 0
    profs[1][3] = was
    Win.Select("Engineering")
end

-- Changes while open redraw once; closed, nothing is queued.
timers = {}
Win.Queue(); Win.Queue()
assert(#timers == 1, "one redraw however many things changed")
profs[1][3] = 75
timers[1]()
Win.SetTab("plan")
Has("at the cap")
Has("Nothing to craft at this rank")
Win.SetTab("guide")
Has("Train this rank to go on")
profs[1][3] = 62
Win.Toggle()
assert(not pageFrame.shown, "/tempus prof closes the Tempus window while the page is showing")
timers = {}
Win.Queue()
assert(#timers == 0)
Win.Refresh()
Win.Toggle()
assert(pageFrame.shown and optionsPage == "planner" and f:IsVisible())

-- A character with no professions.
function GetProfessions() return nil end
Win.Refresh()
Has("This character has no professions yet.")
assert(Win.model == nil and not f.scroll.shown and not f.tabs.plan.shown)
function GetProfessions() return 1, 2 end
Win.Refresh()
Lacks("This character has no professions yet.")

-- The command opens on a profession and a level.
pageFrame.shown = false
T.Professions.Module.Command("min")
assert(pageFrame.shown and T.db.professions.profession == "Mining")
T.Professions.Module.Command("eng 70")
assert(T.db.professions.profession == "Engineering" and T.db.professions.target == 70 and Win.model.plan.reached == 70)

-- Every shipped guide paints for either side and none, at the start, in the middle and near the top.
local shipped = { Alchemy = "Alchemy", Blacksmithing = "Blacksmithing", Enchanting = "Enchanting", Engineering = "Engineering",
    Leatherworking = "Leatherworking", Tailoring = "Tailoring", Mining = "Mining", Herbalism = "Herbalism", Skinning = "Skinning",
    ["First Aid"] = "FirstAid", Cooking = "Cooking", Fishing = "Fishing" }
function GetProfessions() return 1 end
T.db.professions.tab = "guide"
for name, file in pairs(shipped) do
    assert(loadfile("Modules/Professions/Guides/" .. file .. ".lua"))("Tempus", T)
    profs[1][1] = name
    for _, side in ipairs({ "Horde", "Alliance", false }) do
        UnitFactionGroup = side and function() return side end or nil
        for _, at in ipairs({ { 1, 75 }, { 140, 150 }, { 299, 300 } }) do
            profs[1][3], profs[1][4] = at[1], at[2]
            Win.Select(name)
            assert(Win.model.name == name)
            assert(Find("SOURCE") and Find(("come from the WoW Forever %s guide"):format(name)), name .. " paints to the end")
            assert(at[1] > 1 or Find("you are here"), name .. " has a step for a skill of 1")
        end
    end
    -- A step that starts in one rank and ends in the next (70 to 115) still shows once the first rank is done.
    UnitFactionGroup = function() return "Horde" end
    local guide = T.Professions.Guides.For(name)
    for _, cap in ipairs({ 150, 225, 300 }) do
        for skill = cap - 75, cap - 1 do
            local inStep
            for _, step in ipairs(T.Professions.Guides.Mine(guide.steps, "Horde")) do
                if step.from <= skill and skill < step.to then inStep = true end
            end
            if inStep then
                profs[1][3], profs[1][4] = skill, cap
                Win.Select(name)
                assert(Find("you are here"), ("%s at %d of %d shows the step you are on"):format(name, skill, cap))
            end
        end
    end
end

-- First Aid: Expert is a book and Artisan a quest at 225, so nothing sends you to a trainer for them.
profs[1][1], profs[1][3], profs[1][4] = "First Aid", 130, 150
Win.Select("First Aid")
Has("Ready to learn from its book")
Has("Learn Expert from its book. It needs 125 skill and raises the cap to 225.")
Has("Quest at 225 skill")
Has("Learn Artisan from its quest once you reach 225 skill.")
Lacks("Learn Artisan at a trainer")
assert(f.cards[1].tip:find("You can learn Expert from its book now", 1, true), f.cards[1].tip)
profs[1][3], profs[1][4] = 210, 225
Win.Select("First Aid")
assert(not f.cards[1].tip:find("now", 1, true), "Artisan First Aid is not ready at 210: " .. f.cards[1].tip)
Lacks("Ready to learn")

assert(Win.Coins(12345) == "1|cffffd100g|r 23|cffc7c7cfs|r" and Win.Coins(250) == "2|cffc7c7cfs|r 50|cffeda55fc|r" and Win.Coins(7):find("^7"))
print("PASS: professions window")
