-- Professions: reading a profession window, saved data, prices, the plan from saved data, the command.
local printed, shown = {}, nil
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
    GetRecipeInfo = function(id) local r = recipes[id]; if r then r.recipeID = id end return r end,
    GetRecipeSchematic = function(id) return schematics[id] end,
}
Enum = { CraftingReagentType = { Basic = 1 } }
local live = { { "First Aid", nil, 42, 75 } }
function GetProfessions() return 1 end
function GetProfessionInfo(i) local p = live[i]; return p and p[1], nil, p and p[3], p and p[4] end

local sell = { [2589] = 25, [4306] = 100, [1251] = 8 }
C_Item = { GetItemInfo = function(link)
    local id = tonumber(link:match("item:(%d+)"))
    if sell[id] then return "Item" .. id, link, 1, 1, 1, "", "", 1, "", 0, sell[id] end
end }
T.Market = { Quote = function(_, link, id) if id == 4306 then return { price = 700 } end end }

assert(loadfile("Modules/Professions/Planner.lua"))("Tempus", T)
assert(loadfile("Modules/Professions/Scan.lua"))("Tempus", T)
assert(loadfile("Modules/Professions/Module.lua"))("Tempus", T)
local Scan, PM = T.Professions.Scan, T.Professions.Module

local data = Scan.Read()
assert(data.name == "First Aid" and #data.recipes == 2, "learned recipes only; gathering skipped")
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

-- The command: loose names, optional target, shows the window.
PM.Command("first 60")
assert(shown and shown.title == "First Aid leveling plan" and shown.text:find("First Aid: skill 42 to 60", 1, true), shown and shown.text)
shown = nil
PM.Command("zzz")
assert(shown == nil and printed[#printed]:find("no scanned profession"), "an unknown name says so")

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
assert(text:find("C_TradeSkillUI: yes", 1, true) and text:find("GetAllRecipeIDs: 4 ids", 1, true) and text:find("Read: First Aid, 2 recipes", 1, true), text)
local saved = C_TradeSkillUI
C_TradeSkillUI = nil
assert(table.concat(Scan.Probe(), "\n"):find("C_TradeSkillUI: NO", 1, true))
C_TradeSkillUI = saved

-- The pages sit in the Professions section.
local sections = {}
for _, p in ipairs(pages) do sections[p.section] = true end
assert(sections.professions and not sections.convenience)
assert(modules.professions and modules.professions.defaults.reminders == true)
assert(PM.GuideText():find("herbalism-leveling-guide", 1, true))
print("PASS: professions scan and module")
