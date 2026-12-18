-- Professions: reading a profession window, saved data, prices, the plan from saved data, the command.
local printed, shown, opened = {}, nil, nil
local pages, modules = {}, {}
local T = {
    Num = function(v) return type(v) == "number" end,
    db = { professions = { profession = "", target = 0, reminders = true } },
    CharacterKey = function() return "Tester - Realm" end,
    Print = function(_, fmt, ...) printed[#printed + 1] = select("#", ...) > 0 and fmt:format(...) or fmt end,
    ShowText = function(_, title, hint, text) shown = { title = title, text = text } end,
    RegisterPage = function(_, section, def) pages[#pages + 1] = { section = section, def = def } end,
    NewModule = function(_, key, def) modules[key] = def end,
    UI = { W = { Button = function() end } },
    ModuleEnabled = function() return true end,
}
TempusDB = {}
function time() return 1000 end
local timers = {}
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }

-- A herbalism-like window: three recipes, one unlearned, one a gathering recipe.
local recipes = {
    [10] = { name = "Linen Bandage", learned = true, relativeDifficulty = 0, maxTrivialLevel = 60, icon = 1, hyperlink = "|Hspell:10|h[Linen Bandage]|h" },
    [11] = { name = "Silk Bandage", learned = true, relativeDifficulty = 1, maxTrivialLevel = 90 },
    [12] = { name = "Not Learned", learned = false, relativeDifficulty = 0, maxTrivialLevel = 100 },
    [14] = { name = "Old Not Learned", learned = false, relativeDifficulty = 3, maxTrivialLevel = 30 },
    [13] = { name = "Find Herbs", learned = true, relativeDifficulty = 0, maxTrivialLevel = 100, isGatheringRecipe = true },
}
local schematics = {
    [10] = { reagentSlotSchematics = { { reagentType = 1, quantityRequired = 1, reagents = { { itemID = 2589 } } },
        { reagentType = 0, quantityRequired = 1, reagents = { { itemID = 999 } } } }, outputItemID = 1251, quantityMin = 1 },
    [11] = { reagentSlotSchematics = { { reagentType = 1, quantityRequired = 2, reagents = { { itemID = 4306 } } } }, outputItemID = 1 },
}
local open = { professionName = "First Aid", skillLevel = 40, maxSkillLevel = 75 }
C_TradeSkillUI = {
    GetBaseProfessionInfo = function() return open end,
    GetAllRecipeIDs = function() return { 10, 11, 12, 13 } end,
    GetRecipeSourceText = function(id) return id == 12 and "|cffffd100Trainer:|r Nurse|nStormwind" or "" end,
    GetRecipeLink = function(id) return id == 10 and "|Hrecipe:10|h[Linen Bandage]|h" or nil end,
    OpenTradeSkill = function(line) opened = { line = line } end,
    OpenRecipe = function(id) opened = { recipe = id } end,
    GetRecipeInfo = function(id) local r = recipes[id]; if r then r.recipeID = id end return r end,
    GetRecipeSchematic = function(id) return schematics[id] end,
}
Enum = { CraftingReagentType = { Basic = 1 } }
local live = { { "First Aid", 135966, 42, 75 } }
function GetProfessions() return 1 end
function GetProfessionInfo(i) local p = live[i]; return p and p[1], p and p[2], p and p[3], p and p[4], 1, 30, 129 end
local have = { [2589] = 7 }
function GetItemCount(id) return have[id] or 0 end

local sell = { [2589] = 25, [4306] = 100, [1251] = 8 }
C_Item = { GetItemInfo = function(link)
    local id = tonumber(link:match("item:(%d+)"))
    if sell[id] then return "Item" .. id, link, 1, 1, 1, "", "", 1, "", 0, sell[id] end
end }
T.Market = { Quote = function(_, link, id) if id == 4306 then return { price = 700 } end end }

assert(loadfile("Modules/Professions/Planner.lua"))("Tempus", T)
assert(loadfile("Modules/Professions/Scan.lua"))("Tempus", T)
T.Professions.Window = { PAGE = "planner" }      -- the window file loads before the module in the TOC
assert(loadfile("Modules/Professions/Module.lua"))("Tempus", T)
local Scan, PM = T.Professions.Scan, T.Professions.Module

local data = Scan.Read()
assert(data.name == "First Aid" and #data.recipes == 3, "learned and unlearned recipes; gathering skipped")
local notLearned = data.recipes[3]
assert(notLearned.id == 12 and notLearned.learned == false and notLearned.gray == 100, "an unlearned recipe is kept, marked")
assert(notLearned.source == "Trainer: Nurse Stormwind", "its source, without color codes: " .. tostring(notLearned.source))
assert(data.recipes[1].learned == nil and data.recipes[1].source == nil)
assert(data.skill == 42 and data.max == 75, "live skill wins over the window's number")
local bandage = data.recipes[1]
assert(bandage.id == 10 and bandage.difficulty == 0 and bandage.gray == 60 and bandage.skill == 42)
assert(#bandage.reagents == 1 and bandage.reagents[1].id == 2589 and bandage.reagents[1].qty == 1, "basic reagent slots only")
assert(bandage.output.id == 1251)

-- No window open: nothing read.
open = {}
assert(Scan.Read() == nil)
open = { professionName = "First Aid", skillLevel = 40, maxSkillLevel = 75 }

-- The window need not be open (this client keeps the last list): the profession comes from the first recipe,
-- and a child skill line name is matched to the live skill.
open = { professionName = "", skillLevel = 0, maxSkillLevel = 0 }
C_TradeSkillUI.GetProfessionInfoByRecipeID = function() return { professionName = "Classic First Aid", skillLevel = 1, maxSkillLevel = 1, parentProfessionName = "" } end
local hidden = Scan.Read()
assert(hidden and hidden.name == "First Aid" and hidden.skill == 42 and hidden.max == 75, "matched to the live skill by name")
C_TradeSkillUI.GetProfessionInfoByRecipeID = function() return { professionName = "Midnight Tailoring", skillLevel = 3, maxSkillLevel = 5, parentProfessionName = "Tailoring" } end
assert(Scan.Read() == nil, "a profession the character does not have is not saved with made-up skill")
C_TradeSkillUI.GetProfessionInfoByRecipeID = nil
open = { professionName = "First Aid", skillLevel = 40, maxSkillLevel = 75 }

-- Saved per character.
assert(Scan.Scan() and TempusDB.professionData["Tester - Realm"]["First Aid"].recipes[1].id == 10)
assert(Scan.List()[1].name == "First Aid")

-- Prices: the auction scan first, a vendor's price times four otherwise, nothing for an unknown item.
assert(Scan.Price(4306) == 700, "auction price wins")
local price, source = Scan.Price(2589)
assert(price == 100 and source == "vendor", "vendor goods cost about four times the vendor's buyback")
assert(Scan.Price(77777) == nil)
assert(Scan.Resale(1251) == 8 and Scan.Resale(4306) == 630, "resale: vendor price, or the auction price less the cut")

-- The plan from saved data.
local plan, reason, view = Scan.MakePlan("First Aid", 60)
assert(plan and view.skill == 42 and plan.reached == 60 and #plan.steps >= 1, reason)
assert(Scan.MakePlan("Herbalism", 0) == nil and select(2, Scan.MakePlan("Herbalism", 0)):find("Open the Herbalism window"))
for _, step in ipairs(plan.steps) do assert(step.recipe.learned ~= false, "the plan never uses an unlearned recipe") end

-- The professions the character has, with what opens their window.
local profs = Scan.Professions()
assert(#profs == 1 and profs[1].name == "First Aid" and profs[1].icon == 135966 and profs[1].skill == 42 and profs[1].max == 75 and profs[1].line == 129)
assert(Scan.Skills()["First Aid"].line == 129)

-- A view: live skill, saved recipes, prices looked up once.
local quotes = 0
local quote = T.Market.Quote
T.Market.Quote = function(...) quotes = quotes + 1; return quote(...) end
local v = Scan.View("First Aid")
assert(v.skill == 42 and v.max == 75 and v.icon == 135966 and v.line == 129 and #v.recipes == 3 and v.data == TempusDB.professionData["Tester - Realm"]["First Aid"])
assert(v.priceOf(4306) == 700 and v.priceOf(4306) == 700 and quotes == 1, "one lookup per item per view")
assert(v.priceOf(77777) == nil and v.priceOf(77777) == nil, "an unknown price stays unknown")
assert(v.resaleOf(1251) == 8)
T.Market.Quote = quote
assert(Scan.View("Herbalism") == nil, "nothing known about a profession the character does not have")
assert(Scan.PlanFor(v, 60).reached == 60)
live[2] = { "Mining", 136248, 64, 75 }
function GetProfessions() return 1, 2 end
local unread = Scan.View("Mining")
assert(unread.skill == 64 and unread.recipes == nil and Scan.PlanFor(unread, 0) == nil, "a profession never read has a skill but no plan")
function GetProfessions() return 1 end
live[2] = nil

-- Counts, links and opening the game's window.
assert(Scan.Have(2589) == 7 and Scan.Have(1) == 0)
assert(Scan.RecipeLink(data.recipes[1]) == "|Hrecipe:10|h[Linen Bandage]|h")
assert(Scan.RecipeLink({ id = 99, output = { id = 1251 } }) == "item:1251", "no recipe link: the item it makes")
assert(Scan.RecipeLink({ id = 99 }) == nil)
assert(Scan.Open("First Aid") == true and opened.line == 129, "opens by skill line")
assert(Scan.Open("First Aid", 11) == true and opened.recipe == 11, "opens at a recipe")
assert(Scan.Open("Herbalism") == false, "not a profession the character has")
function InCombatLockdown() return true end
opened = nil
assert(Scan.Open("First Aid") == false and opened == nil, "never in combat")
InCombatLockdown = nil
-- The game says whether it opened the window (a gathering profession has none).
do
    local openTradeSkill = C_TradeSkillUI.OpenTradeSkill
    C_TradeSkillUI.OpenTradeSkill = function() return false end
    assert(Scan.Open("First Aid") == false, "the game refused: say so")
    C_TradeSkillUI.OpenTradeSkill = function() return true end
    assert(Scan.Open("First Aid") == true)
    C_TradeSkillUI.OpenTradeSkill = openTradeSkill
end

-- Someone else's profession (a link from chat) opens the same window: it is not read, and it is not a failed read.
do
    local frame, handler, failed, scanned = { scripts = {} }, nil, 0, 0
    frame.RegisterEvent = function() end
    frame.SetScript = function(_, _, fn) handler = fn end
    CreateFrame = function() return frame end
    Scan.frame = nil
    Scan.Init()
    local onFailed, onScanned = Scan.OnFailed, Scan.OnScanned
    Scan.OnFailed = function() failed = failed + 1 end
    Scan.OnScanned = function() scanned = scanned + 1 end
    local function Show()
        timers = {}
        handler(frame, "TRADE_SKILL_SHOW")
        for _, fn in ipairs(timers) do fn() end
    end
    C_TradeSkillUI.IsTradeSkillLinked = function() return true end
    Show()
    assert(failed == 0 and scanned == 0, "a linked profession is neither saved nor reported")
    C_TradeSkillUI.IsTradeSkillLinked = nil
    local was = open.professionName
    open.professionName = "Alchemy"
    Show()
    assert(failed == 0 and scanned == 0, "nor is a profession this character does not have")
    open.professionName = was
    Show()
    assert(scanned == 1 and failed == 0, "your own profession is read")
    local info = C_TradeSkillUI.GetBaseProfessionInfo
    C_TradeSkillUI.GetBaseProfessionInfo = function() return nil end
    Show()
    assert(failed == 1, "a window that cannot be read at all is still reported")
    C_TradeSkillUI.GetBaseProfessionInfo = info
    Scan.OnFailed, Scan.OnScanned, CreateFrame = onFailed, onScanned, nil
end

-- The command: loose names and an optional target open the window; nothing toggles it.
local windowCalls = {}
T.Professions.Window = {
    Open = function(name, to) windowCalls[#windowCalls + 1] = { "open", name, to } end,
    Toggle = function() windowCalls[#windowCalls + 1] = { "toggle" } end,
    Queue = function() windowCalls[#windowCalls + 1] = { "queue" } end,
}
PM.Command("first 60")
assert(windowCalls[1][1] == "open" and windowCalls[1][2] == "First Aid" and windowCalls[1][3] == 60)
PM.Command("")
assert(windowCalls[2][1] == "toggle")
PM.Command("zzz")
assert(#windowCalls == 2 and printed[#printed]:find("no profession matching"), "an unknown name says so")
PM.ShowPlan("First Aid", 60)
assert(shown and shown.title == "First Aid leveling plan" and shown.text:find("First Aid: skill 42 to 60", 1, true), shown and shown.text)
PM.Changed()
assert(windowCalls[#windowCalls][1] == "queue", "a change redraws the open window")

-- The trainer reminder: from the skill levels alone, once per profession and rank per session.
live = { { "First Aid", nil, 60, 75 } }
printed = {}
PM.CheckTrainers()
assert(#printed == 1 and printed[1]:find("First Aid") and printed[1]:find("Journeyman"), printed[1])
PM.CheckTrainers()
assert(#printed == 1, "once")
live = { { "First Aid", nil, 40, 75 } }
Scan.reminded = {}
printed = {}
PM.CheckTrainers()
assert(#printed == 0, "nothing to say below the skill the next rank needs")
live = { { "First Aid", nil, 130, 150 } }
PM.CheckTrainers()
assert(#printed == 1 and printed[1]:find("Expert"), "a new cap is a new reminder")
T.db.professions.reminders = false
Scan.reminded = {}
printed = {}
PM.CheckTrainers()
assert(#printed == 0, "off means off")

-- The probe writes what the client gives, and survives a client with no trade skill API.
local probe = Scan.Probe()
assert(TempusDB.professionProbe == probe and #probe > 5)
local text = table.concat(probe, "\n")
assert(text:find("C_TradeSkillUI: yes", 1, true) and text:find("GetAllRecipeIDs: 4 ids", 1, true) and text:find("Read: First Aid, 3 recipes", 1, true), text)
local saved = C_TradeSkillUI
C_TradeSkillUI = nil
assert(table.concat(Scan.Probe(), "\n"):find("C_TradeSkillUI: NO", 1, true))
C_TradeSkillUI = saved

-- The pages sit in the Professions section.
local sections = {}
for _, p in ipairs(pages) do sections[p.section] = true end
assert(sections.professions and not sections.convenience)
assert(modules.professions and modules.professions.defaults.reminders == true)
assert(#pages == 2 and pages[1].def.key == "planner" and pages[2].def.key == "profession_options", "the planner page and its options")
-- The planner page is the panel and nothing else; the reminder switch lives on the second page.
local filled, checks = nil, {}
T.Professions.Window.Panel = function() return "panel" end
pages[1].def.build({ Fill = function(_, widget, label) filled = { widget, label } end })
assert(filled and filled[1] == "panel" and filled[2]:find("Professions", 1, true), "the page is filled with the panel")
pages[2].def.build(setmetatable({ Check = function(_, _, key) checks[#checks + 1] = key end }, { __index = function() return function() end end }))
assert(#checks == 1 and checks[1] == "reminders")
print("PASS: professions scan and module")
