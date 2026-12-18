-- Professions: reads a profession window into saved recipe data (the game only lists recipes while the window
-- is open), and answers the planner's questions about live skill and prices.
local _, T = ...
T.Professions = T.Professions or {}
local Sc = { reminded = {} }
T.Professions.Scan = Sc

local function Num(v) return type(v) == "number" and v == v and not (T.issecret and T.issecret(v)) end
local function Results(ok, ...)
    if ok then return ... end
end
local function Call(fn, ...)
    if type(fn) ~= "function" then return nil end
    return Results(pcall(fn, ...))
end

-- Saved data -----------------------------------------------------------------------------------------------

-- Per character, so an alt's recipes never leak into this character's plan.
function Sc.Store()
    if not TempusDB then return nil end
    TempusDB.professionData = TempusDB.professionData or {}
    local key = T.CharacterKey and T:CharacterKey() or "?"
    TempusDB.professionData[key] = TempusDB.professionData[key] or {}
    return TempusDB.professionData[key]
end

-- Scanned professions as { { name, data }, ... } sorted by name.
function Sc.List()
    local store = Sc.Store() or {}
    local out = {}
    for name, data in pairs(store) do out[#out + 1] = { name = name, data = data } end
    table.sort(out, function(a, b) return a.name < b.name end)
    return out
end

-- Live skill ------------------------------------------------------------------------------------------------

-- The professions the character has, in the game's order, as { name, icon, skill, max, line } (line is the
-- skill line, which opens the profession's window).
function Sc.Professions()
    local out = {}
    if type(GetProfessions) ~= "function" then return out end
    local list = { pcall(GetProfessions) }       -- ok, then one index per profession the character has
    for i = 2, 8 do
        local index = list[i]
        if Num(index) then
            local name, icon, skill, max, _, _, line = Call(GetProfessionInfo, index)
            if type(name) == "string" and Num(skill) then
                out[#out + 1] = { name = name, icon = icon, skill = skill, max = Num(max) and max or nil, line = Num(line) and line or nil }
            end
        end
    end
    return out
end

-- The same, by profession name.
function Sc.Skills()
    local out = {}
    for _, entry in ipairs(Sc.Professions()) do out[entry.name] = entry end
    return out
end

-- Reading one window --------------------------------------------------------------------------------------------

-- The item and quantity of a recipe's basic reagent slots. Optional and finishing slots do not count.
local function Reagents(recipeID)
    local fn = C_TradeSkillUI and C_TradeSkillUI.GetRecipeSchematic
    local schematic = Call(fn, recipeID, false)
    if type(schematic) ~= "table" then return {}, nil end
    local basic = Enum and Enum.CraftingReagentType and Enum.CraftingReagentType.Basic or 1
    local reagents = {}
    for _, slot in ipairs(schematic.reagentSlotSchematics or {}) do
        local first = slot.reagents and slot.reagents[1]
        if slot.reagentType == basic and first and Num(first.itemID) and Num(slot.quantityRequired) then
            reagents[#reagents + 1] = { id = first.itemID, qty = slot.quantityRequired }
        end
    end
    local output
    if Num(schematic.outputItemID) then output = { id = schematic.outputItemID, qty = Num(schematic.quantityMin) and schematic.quantityMin or 1 } end
    return reagents, output
end

-- Where a recipe that is not learned comes from, in the game's words with the color codes taken out.
local function Source(recipeID)
    local text = Call(C_TradeSkillUI.GetRecipeSourceText, recipeID)
    if type(text) ~= "string" then return nil end
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:]*:", ""):gsub("|r", ""):gsub("|n", " "):gsub("%s+", " "):match("^%s*(.-)%s*$")
    if text == "" then return nil end
    return text
end

-- The live skill entry for a profession name from the recipe list: exact, else one name inside the other
-- ("Engineering" and a child skill line such as "Classic Engineering").
local function LiveFor(name)
    if type(name) ~= "string" or name == "" then return nil, nil end
    local skills = Sc.Skills()
    if skills[name] then return skills[name], name end
    local lower = name:lower()
    for key, entry in pairs(skills) do
        local k = key:lower()
        if lower:find(k, 1, true) or k:find(lower, 1, true) then return entry, key end
    end
    return nil, nil
end

-- The profession the game is listing recipes for, as { name, skill, max, at, recipes }, or nil when it lists
-- none. The window need not be open: the game keeps the list of the last profession it showed. The name comes
-- from the base profession info when a window is open, else from the first recipe's profession.
function Sc.Read()
    local TS = C_TradeSkillUI
    if not (TS and TS.GetAllRecipeIDs and TS.GetRecipeInfo) then return nil end
    local ids = Call(TS.GetAllRecipeIDs)
    if type(ids) ~= "table" or #ids == 0 then return nil end
    local base = Call(TS.GetBaseProfessionInfo)
    local info = type(base) == "table" and type(base.professionName) == "string" and base.professionName ~= "" and base or nil
    if not info then info = Call(TS.GetProfessionInfoByRecipeID, ids[1]) end
    if type(info) ~= "table" then return nil end
    local name = info.professionName
    if type(info.parentProfessionName) == "string" and info.parentProfessionName ~= "" then name = info.parentProfessionName end
    if type(name) ~= "string" or name == "" then return nil end
    local skill, max = Num(info.skillLevel) and info.skillLevel or nil, Num(info.maxSkillLevel) and info.maxSkillLevel or nil
    local live, liveName = LiveFor(name)
    -- Someone else's profession (a link from chat) is not a failed read: say so, so nobody is told to report it.
    if live then
        name, skill, max = liveName, live.skill or skill, live.max or max
    elseif next(Sc.Skills()) then
        return nil, "not yours"
    end
    if Call(TS.IsTradeSkillLinked) == true then return nil, "not yours" end
    if not skill then return nil end
    local recipes = {}
    for _, id in ipairs(ids) do
        local ri = Call(TS.GetRecipeInfo, id)
        if type(ri) == "table" and not (ri.isRecraft or ri.isDummyRecipe or ri.isGatheringRecipe or ri.isSalvageRecipe)
            and Num(ri.relativeDifficulty) and Num(ri.maxTrivialLevel) then
            local reagents, output = Reagents(id)
            local recipe = { id = id, name = ri.name, icon = ri.icon, link = ri.hyperlink,
                difficulty = ri.relativeDifficulty, gray = ri.maxTrivialLevel, skill = skill, reagents = reagents, output = output }
            -- Recipes not learned yet are kept for the guide and the recipe book; the plan never uses them.
            if not ri.learned then recipe.learned, recipe.source = false, Source(id) end
            recipes[#recipes + 1] = recipe
        end
    end
    if #recipes == 0 then return nil end
    return { name = name, skill = skill, max = max, at = time(), recipes = recipes }
end

-- Read the open window and keep it. Returns the data, or nil and Read's reason when it gave one.
function Sc.Scan()
    local data, why = Sc.Read()
    if not data then return nil, why end
    local store = Sc.Store()
    if store then store[data.name] = data end
    return data
end

-- Prices -----------------------------------------------------------------------------------------------

local function Link(id) return "item:" .. id end

-- What a vendor pays for the item (the eleventh value GetItemInfo returns), or nil when it is not loaded.
local function SellPrice(id)
    local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if type(getInfo) ~= "function" then return nil end
    local ok, a, b, c, d, e, f, g, h, i, j, sell = pcall(getInfo, Link(id))
    if ok and a and Num(sell) then return sell end
end

-- What an item costs to buy: the lowest buyout from the last auction scan, else about four times what a
-- vendor pays for it (vendor-sold reagents such as thread), else nil. Second result says which.
function Sc.Price(id)
    local M = T.Market
    local quote = M and M.Quote and Call(M.Quote, M, Link(id), id)
    if type(quote) == "table" and Num(quote.price) and quote.price > 0 then return quote.price, "auction" end
    local sell = SellPrice(id)
    if sell and sell > 0 then return sell * T.Professions.Planner.VENDOR_BUY_FACTOR, "vendor" end
    return nil
end

-- What a made item brings back: the auction price less the cut, else the vendor price.
function Sc.Resale(id)
    local M = T.Market
    local quote = M and M.Quote and Call(M.Quote, M, Link(id), id)
    if type(quote) == "table" and Num(quote.price) and quote.price > 0 then
        return math.floor(quote.price * T.Professions.Planner.RESALE_FACTOR)
    end
    return SellPrice(id) or 0
end

function Sc.ItemName(id)
    local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    local name = Call(getInfo, Link(id))
    if type(name) == "string" then return name end
    if C_Item and C_Item.RequestLoadItemDataByID then Call(C_Item.RequestLoadItemDataByID, id) end
    return "item " .. id
end

function Sc.ItemLink(id)
    local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    local _, link = Call(getInfo, Link(id))
    if type(link) == "string" then return link end
end

-- A chat link for a recipe: the game's recipe link, else the item it makes.
function Sc.RecipeLink(recipe)
    local link = Call(C_TradeSkillUI and C_TradeSkillUI.GetRecipeLink, recipe.id)
    if type(link) == "string" and link ~= "" then return link end
    return recipe.output and Sc.ItemLink(recipe.output.id)
end

function Sc.ItemIcon(id)
    local icon = Call((C_Item and C_Item.GetItemIconByID) or GetItemIcon, id)
    return icon or 134400
end

-- How many of an item the character holds, bank included.
function Sc.Have(id)
    local n = Call((C_Item and C_Item.GetItemCount) or GetItemCount, id, true)
    return Num(n) and n or 0
end

-- Everything known about one profession: live skill when the game gives it, saved recipes when it was read.
-- { name, icon, line, skill, max, data, recipes, priceOf, resaleOf }, or nil for a profession neither
-- listed by the game nor read. Prices are looked up once per view.
function Sc.View(name)
    local data = (Sc.Store() or {})[name]
    local live = Sc.Skills()[name]
    if not (data or live) then return nil end
    local prices, resales = {}, {}
    return { name = name, icon = live and live.icon, line = live and live.line, data = data, recipes = data and data.recipes,
        skill = live and live.skill or data.skill, max = live and live.max or data.max,
        priceOf = function(id)
            local price = prices[id]
            if price == nil then price = Sc.Price(id) or false; prices[id] = price end
            return price or nil
        end,
        resaleOf = function(id)
            local price = resales[id]
            if price == nil then price = Sc.Resale(id); resales[id] = price end
            return price
        end }
end

-- The plan for a view, or nil when the profession's recipes were never read. `to` 0 or nil means the cap.
function Sc.PlanFor(view, to)
    if not view.recipes then return nil end
    return T.Professions.Planner.Plan(view, view.skill, to, { priceOf = view.priceOf, resaleOf = view.resaleOf })
end

-- The plan for a profession by name, reading the game's list first when nothing is saved for it.
function Sc.MakePlan(name, to)
    if not (Sc.Store() or {})[name] then Sc.ScanNow() end
    local view = Sc.View(name)
    if not (view and view.recipes) then return nil, "Open the " .. name .. " window once so Tempus can read your recipes." end
    return Sc.PlanFor(view, to), nil, view
end

-- Open the game's own window for a profession (which also makes the game list its recipes), at one recipe
-- when given. Never in combat. Returns whether the game took the call.
function Sc.Open(name, recipeID)
    if InCombatLockdown and InCombatLockdown() then return false end
    local TS = C_TradeSkillUI
    if not TS then return false end
    if recipeID and TS.OpenRecipe then return (pcall(TS.OpenRecipe, recipeID)) end
    local entry = Sc.Skills()[name]
    if not (entry and entry.line and TS.OpenTradeSkill) then return false end
    -- The game answers whether it opened: a gathering profession has no window to open.
    local ok, opened = pcall(TS.OpenTradeSkill, entry.line)
    return ok and opened ~= false
end

-- Events ----------------------------------------------------------------------------------------------------

-- The events that can mean a profession window opened or changed. Which of them this client sends is
-- tallied in Sc.seen, for the probe.
Sc.EVENTS = { "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_DATA_SOURCE_CHANGED", "TRADE_SKILL_DATA_SOURCE_CHANGING",
    "TRADE_SKILL_NAME_UPDATE", "TRADE_SKILL_CLOSE", "TRADE_SKILL_DETAILS_UPDATE", "SKILL_LINES_CHANGED", "CRAFT_SHOW", "CRAFT_UPDATE" }
Sc.seen = {}
local OPENING = { TRADE_SKILL_SHOW = true, CRAFT_SHOW = true, TRADE_SKILL_LIST_UPDATE = true, TRADE_SKILL_DATA_SOURCE_CHANGED = true }

local pending
local function ScheduleScan(opened)
    if pending then return end
    pending = true
    local function Go()
        pending = false
        local data, why = Sc.Scan()
        if data then
            if Sc.OnScanned then Sc.OnScanned(data) end
        elseif opened and not why and Sc.OnFailed then
            Sc.OnFailed()
        end
    end
    if C_Timer and C_Timer.After then C_Timer.After(0.6, Go) else Go() end
end

-- The profession window is created when its addon loads; if this client does not send the trade skill events,
-- showing the window is the signal instead.
local function HookWindow()
    local frame = _G.ProfessionsFrame
    if Sc.windowHooked or not (frame and frame.HookScript) then return end
    Sc.windowHooked = true
    frame:HookScript("OnShow", function()
        Sc.seen["ProfessionsFrame:OnShow"] = (Sc.seen["ProfessionsFrame:OnShow"] or 0) + 1
        if Sc.OnSkills then pcall(Sc.OnSkills) end
        ScheduleScan(true)
    end)
end

-- Read now, if the game has a profession list; used when the planner is asked for and nothing is saved.
function Sc.ScanNow()
    local data = Sc.Scan()
    if data and Sc.OnScanned then Sc.OnScanned(data) end
    return data
end

function Sc.Init()
    if Sc.frame or not CreateFrame then return end
    local f = CreateFrame("Frame")
    for _, e in ipairs(Sc.EVENTS) do pcall(f.RegisterEvent, f, e) end
    pcall(f.RegisterEvent, f, "ADDON_LOADED")
    HookWindow()
    f:SetScript("OnEvent", function(_, event)
        if event == "ADDON_LOADED" then HookWindow() return end
        Sc.seen[event] = (Sc.seen[event] or 0) + 1
        if event == "SKILL_LINES_CHANGED" or event == "TRADE_SKILL_SHOW" then
            if Sc.OnSkills then pcall(Sc.OnSkills) end
        end
        if OPENING[event] then ScheduleScan(event == "TRADE_SKILL_SHOW" or event == "CRAFT_SHOW") end
    end)
    Sc.frame = f
end

-- Probe ---------------------------------------------------------------------------------------------------------

local function Show(v)
    local t = type(v)
    if t == "table" then
        local keys = {}
        for k in pairs(v) do keys[#keys + 1] = tostring(k) end
        table.sort(keys)
        return "table{" .. table.concat(keys, ",") .. "}"
    end
    if t == "string" then return ("%q"):format(v:sub(1, 60)) end
    if t == "function" then return "function" end
    return tostring(v)
end

local function Fields(t, max)
    local keys = {}
    for k in pairs(t) do keys[#keys + 1] = tostring(k) end
    table.sort(keys)
    local out = {}
    for i = 1, math.min(#keys, max or 60) do
        local v = t[keys[i]]
        if v == nil then v = t[tonumber(keys[i])] end
        out[#out + 1] = keys[i] .. "=" .. Show(v)
    end
    return table.concat(out, " ")
end

-- What this client gives the planner, as lines. Run it with a profession window open; it is also kept in
-- TempusDB.professionProbe so it can be read after a /reload.
function Sc.Probe()
    local lines = {}
    local function add(...) lines[#lines + 1] = table.concat({ ... }, " ") end
    local TS = C_TradeSkillUI
    add("C_TradeSkillUI:", TS and "yes" or "NO")
    if TS then
        local names = {}
        for k, v in pairs(TS) do if type(v) == "function" then names[#names + 1] = k end end
        table.sort(names)
        add("functions:", table.concat(names, ","))
    end
    for _, g in ipairs({ "GetProfessions", "GetProfessionInfo", "GetNumTradeSkills", "GetTradeSkillInfo", "GetTradeSkillLine", "GetNumCrafts", "GetCraftInfo" }) do
        add("global", g .. ":", type(_G[g]))
    end
    local seen = {}
    for e, n in pairs(Sc.seen) do seen[#seen + 1] = e .. "=" .. n end
    table.sort(seen)
    add("events seen:", #seen > 0 and table.concat(seen, ", ") or "none")
    for _, name in ipairs({ "ProfessionsFrame", "TradeSkillFrame", "CraftFrame" }) do
        local f = _G[name]
        add("frame", name .. ":", f and (f.IsShown and f:IsShown() and "shown" or "hidden") or "missing")
    end
    local list = { pcall(GetProfessions or function() end) }
    add("GetProfessions:", Show(list[2]), Show(list[3]), Show(list[4]), Show(list[5]), Show(list[6]))
    for i = 2, 6 do
        if Num(list[i]) and GetProfessionInfo then
            local got, shown = { pcall(GetProfessionInfo, list[i]) }, {}
            for n = 2, 13 do shown[#shown + 1] = Show(got[n]) end
            add("  GetProfessionInfo(" .. list[i] .. "):", table.concat(shown, ", "))
        end
    end
    if TS then
        local base = Call(TS.GetBaseProfessionInfo)
        add("GetBaseProfessionInfo:", type(base) == "table" and Fields(base) or Show(base))
        if TS.GetTradeSkillLine then add("GetTradeSkillLine:", Show(Call(TS.GetTradeSkillLine))) end
        local ids = Call(TS.GetAllRecipeIDs)
        add("GetAllRecipeIDs:", type(ids) == "table" and (#ids .. " ids") or Show(ids))
        if type(ids) == "table" and ids[1] then
            for i = 1, math.min(3, #ids) do
                local info = Call(TS.GetRecipeInfo, ids[i])
                add("GetRecipeInfo(" .. ids[i] .. "):", type(info) == "table" and Fields(info, 80) or Show(info))
            end
            local schematic = Call(TS.GetRecipeSchematic, ids[1], false)
            if type(schematic) == "table" then
                add("GetRecipeSchematic keys:", Fields(schematic, 30))
                local slot = schematic.reagentSlotSchematics and schematic.reagentSlotSchematics[1]
                if type(slot) == "table" then
                    add("  first slot:", Fields(slot))
                    if type(slot.reagents) == "table" and slot.reagents[1] then add("  first reagent:", Fields(slot.reagents[1])) end
                end
            else
                add("GetRecipeSchematic:", Show(schematic))
            end
        end
    end
    local data = Sc.Read()
    add("Read:", data and (data.name .. ", " .. #data.recipes .. " recipes, skill " .. tostring(data.skill) .. "/" .. tostring(data.max)) or "nothing read")
    if TempusDB then TempusDB.professionProbe = lines end
    return lines
end
