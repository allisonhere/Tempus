-- The gear data report notice, and the Gear Report page that carries its button.
local confirmed, shown = nil, nil
local T = { Confirm = function(_, text, accept, label) confirmed = { text = text, accept = accept, label = label } end,
    ShowShare = function(_, mode) shown = mode end }
assert(loadfile("Modules/GearAdvisor/Pages.lua"))("Tempus", T)
T:StartGearReport()
assert(confirmed and confirmed.text:find("no character, realm, account", 1, true) and confirmed.text:find("Nothing is sent from the game", 1, true)
    and confirmed.text:find("anyone can read it", 1, true) and confirmed.label == "Show my report")
assert(shown == nil, "nothing opens until the notice is accepted")
confirmed.accept()
assert(shown == "gearreport", "accepting opens the report to copy")
assert(T.GEAR_REPORT_URL:find("^https://github%.com/allisonhere/Tempus/issues/new"), "the link is a new issue on the Tempus page")

-- The page: renamed Gear Report, with the button at the very top.
local page
local P = { module = nil }
local order = {}
local registered = {}
local pageT = { RegisterPage = function(_, cat, def) page = { cat = cat, def = def }; registered[def.key] = page end, StartGearReport = function() confirmed = "noticed" end,
    db = { market = {} }, UI = { W = { Button = function(label, fn) return { kind = "button", label = label, fn = fn } end,
        Dropdown = function(label, items, get, set) return { kind = "dropdown", label = label, items = items, get = get, set = set } end } },
    Num = function(v) return type(v) == "number" end, GearAdvisor = {} }
local p = setmetatable({}, { __index = function() return function() end end })
p.Section = function(_, title) order[#order + 1] = "section:" .. title end
p.Add = function(_, w) order[#order + 1] = "add:" .. (w.label or "?"); if w.label == "Share my gear data" then p.button = w end end
UnitClass = function() return "Warlock", "WARLOCK" end
Enum = {}
local ok, err = pcall(function() assert(loadfile("Modules/Market/Pages.lua"))("Tempus", pageT) end)
assert(ok, err)
assert(page.cat == "convenience" and page.def.key == "market" and page.def.label == "Gear Report", "the Auction values page is now Gear Report")
page.def.build(p)
assert(order[1] == "section:Gear Report" and order[2] == "add:Share my gear data", "the button is first on the page: " .. table.concat(order, ", "))
confirmed = nil
p.button.fn()
assert(confirmed == "noticed", "the button shows the notice first")
-- Gear Advisor has a sidebar page of its own: the button that opens its window, then its settings.
local ga = registered.gearadvisor
assert(ga and ga.cat == "convenience" and ga.def.label == "Gear Advisor" and ga.def.order < page.def.order, "listed just above Gear Report")
order = {}
local opened
pageT.Market = { ToggleUpgrades = function() opened = true end }
local widgets = {}
p.Add = function(_, w) order[#order + 1] = "add:" .. (w.label or "?"); widgets[w.label or "?"] = w; if w.label == "Open Gear Advisor" then p.open = w end end
ga.def.build(p)
assert(order[1] == "section:Gear Advisor" and order[2] == "add:Open Gear Advisor", table.concat(order, ", "))
p.open.fn()
assert(opened, "the button opens the Gear Advisor window")
-- "Rank upgrades by" names the sort even after a column heading flipped its direction.
pageT.Style = {}
assert(loadfile("Modules/GearAdvisor/EquipRules.lua"))("Tempus", pageT)
assert(loadfile("Modules/Market/Upgrades.lua"))("Tempus", pageT)
local rank = widgets["Rank upgrades by"]
local function shown()
    local v = rank.get()
    for _, item in ipairs(rank.items) do if item[1] == v then return item[2] end end
    return tostring(v)          -- what the dropdown falls back to
end
pageT.db.market.upgradeSort = "BIGGEST_REV"
assert(shown() == "Biggest upgrade", shown())
pageT.db.market.upgradeSort = "CHEAPEST_REV"
assert(shown() == "Cheapest first", shown())
pageT.db.market.upgradeSort = nil
assert(shown() == "Best value (stats for the price)", shown())
rank.set("NAME")
assert(pageT.db.market.upgradeSort == "NAME" and shown() == "Name", "picking one saves it")
order = {}
page.def.build(p)
for _, entry in ipairs(order) do assert(entry ~= "section:Gear Advisor", "its settings moved off the Gear Report page") end
print("PASS: the Gear Report page leads with the share button, behind a notice")
