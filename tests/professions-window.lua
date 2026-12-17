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

for _, file in ipairs({ "Planner", "Scan", "Window", "Module" }) do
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

-- Opening reads the game's list and shows the first profession on the Plan tab.
Win.Open()
local f = Win.frame
assert(f and f.shown and UISpecialFrames[1] == "TempusProfessionsFrame", "Escape closes it")
assert(TempusDB.professionData["Tester - Realm"].Engineering, "opening reads what the game is listing")
assert(T.db.professions.profession == "Engineering")
Has("Tempus Professions")
Has("Apprentice  ·  62 / 75", "rail card")
Has("Apprentice  ·  50 / 75", "the unread profession is on the rail too")
Has("Train", "both can learn Journeyman")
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

-- Guide: every rank, where the skill stands, the walkthrough and the link.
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
local link
for _, w in ipairs(widgets) do
    if w.kind == "EditBox" and Visible(w) then link = w end
end
assert(link and link.text == "https://www.wow-professions.com/forever/engineering-leveling-guide", "the written guide is linked")
link.scripts.OnTextChanged(link, true)
assert(link.text == "https://www.wow-professions.com/forever/engineering-leveling-guide", "typing in the box does not change the link")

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
Has("ROUTE MAPS AND TRAINER LOCATIONS")

-- Copy as text hands the saved profession's plan to the text window.
mining = nil
Win.Select("Engineering")
f.copyButton:Click()
assert(shown and shown.title == "Engineering leveling plan")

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
assert(not f.shown)
timers = {}
Win.Queue()
assert(#timers == 0)
Win.Toggle()
assert(f.shown)

-- A character with no professions.
function GetProfessions() return nil end
Win.Refresh()
Has("This character has no professions yet.")
assert(Win.model == nil and not f.scroll.shown and not f.tabs.plan.shown)
function GetProfessions() return 1, 2 end
Win.Refresh()
Lacks("This character has no professions yet.")

-- The command opens on a profession and a level.
f:Hide()
T.Professions.Module.Command("min")
assert(f.shown and T.db.professions.profession == "Mining")
T.Professions.Module.Command("eng 70")
assert(T.db.professions.profession == "Engineering" and T.db.professions.target == 70 and Win.model.plan.reached == 70)

assert(Win.Coins(12345) == "1|cffffd100g|r 23|cffc7c7cfs|r" and Win.Coins(250) == "2|cffc7c7cfs|r 50|cffeda55fc|r" and Win.Coins(7):find("^7"))
print("PASS: professions window")
