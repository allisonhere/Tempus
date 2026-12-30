-- Gear Advisor's Character view: which slots get a number, and what the stat table says.
local SECRET = {}
local T = { db = { market = {} }, Style = {}, GearAdvisor = {}, issecret = function(v) return v == SECRET end,
    Num = function(v) return type(v) == "number" end, ModuleEnabled = function() return true end, NewModule = function() end }
strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
T.Market = { Comparator = function(sort)
    local key = sort == "VALUE" and "rank" or "worth"
    return function(a, b)
        if sort == "CHEAPEST" and a.price ~= b.price then return a.price < b.price end
        if a[key] ~= b[key] then return a[key] > b[key] end
        return a.id < b.id
    end
end, CanDual = function() return false end, StatLabel = function(key) return key == "ITEM_MOD_SPELL_POWER_SHORT" and "Spell Power" or nil end,
    AmountText = function(v) return ("%d"):format(v) end }
assert(loadfile("Modules/GearAdvisor/EquipRules.lua"))("Tempus", T)
assert(loadfile("Modules/StatTips/StatTips.lua"))("Tempus", T)
assert(loadfile("Modules/Market/Overview.lua"))("Tempus", T)
local O = T.GearAdvisor.Overview

local function Entry(id, loc, worth, slot, replaces, rank)
    return { id = id, key = "k" .. id, price = id, loc = loc, worth = worth, useful = worth, rank = rank or worth, slot = slot, replaces = replaces }
end
local function Order(picks)
    local out = {}
    for i, p in ipairs(picks) do
        assert(p.rank == i)
        out[i] = p.entry.id .. "@" .. p.slot
    end
    return table.concat(out, " ")
end

-- one number per slot, biggest first; a second ring is not also promised to the other finger
local rings = { Entry(1, "INVTYPE_HEAD", 5, 1, { 1 }), Entry(2, "INVTYPE_HEAD", 9, 1, { 1 }),
    Entry(3, "INVTYPE_FINGER", 7, 12, { 12 }), Entry(4, "INVTYPE_FINGER", 6, 12, { 12 }) }
local picks, bySlot, options = O.Rank(rings, "BIGGEST")
assert(Order(picks) == "2@1 3@12", Order(picks))
assert(bySlot[11] == nil and #options[11] == 2 and #options[12] == 2 and #options[1] == 2 and options[5] == nil)
-- a one-hander is an option for the off hand only when you can dual wield; a two-hander is one for both hands
local sword = Entry(11, "INVTYPE_WEAPON", 2, 16, { 16 })
assert(select(3, O.Rank({ sword }, "BIGGEST", false))[17] == nil and #select(3, O.Rank({ sword }, "BIGGEST", true))[17] == 1)
assert(#select(3, O.Rank({ Entry(12, "INVTYPE_2HWEAPON", 2, 16, { 16, 17 }) }, "BIGGEST"))[17] == 1)
-- cheapest first: free gear leads, and a craft whose cost is not known is not taken for free
local free, known, unknown = Entry(13, "INVTYPE_HEAD", 1), Entry(14, "INVTYPE_HEAD", 9), Entry(15, "INVTYPE_HEAD", 5)
free.price, unknown.price, unknown.costKnown = 0, 0, false
local cheapFirst = O.Sort({ unknown, known, free }, "CHEAPEST")
assert(cheapFirst[1] == free and cheapFirst[2] == known and cheapFirst[3] == unknown)

-- both hands: whichever is better wins, never both
local two, shield = Entry(5, "INVTYPE_2HWEAPON", 8, 16, { 16, 17 }), Entry(6, "INVTYPE_SHIELD", 3, 17, { 17 })
picks, bySlot = O.Rank({ shield, two }, "BIGGEST")
assert(Order(picks) == "5@16" and bySlot[17] == picks[1], "a two-hander also claims the off hand")
shield.worth = 10
assert(Order((O.Rank({ shield, two }, "BIGGEST"))) == "6@17", "a better shield keeps the two-hander out")

-- best value ranks by worth against price; items with no readable stats come last whatever their item level
local cheap = Entry(7, "INVTYPE_WAIST", 2, 6, { 6 }, 50)
assert(Order((O.Rank({ rings[2], cheap }, "VALUE"))) == "7@6 2@1")
local unread = { id = 8, key = "k8", loc = "INVTYPE_LEGS", worth = 55, rank = 55 }
assert(Order((O.Rank({ unread, cheap }, "BIGGEST"))) == "7@6 8@7")
assert(#O.Rank({}, "BIGGEST") == 0)

-- stats: everything taken off is counted, totals move by the change
local stats, worn = {}, {}
local str = 100
UnitClass = function() return "Warrior", "WARRIOR" end
UnitStat = function(_, i) local v = i == 1 and str or 50; return v, v end
UnitArmor = function() return 1000, 1000 end
UnitAttackPower = function() return 400, 20, -10 end
UnitHealthMax = function() return 3000 end
UnitPowerMax = function() return 0 end
UnitHPPerStamina = function() return 10 end
GetAttackPowerForStat = function(i, x) return i == 1 and x * 2 or 0 end
GetCritChanceFromStat = function(i, x) return i == 2 and x / 2000 or 0 end
GetCritChance = function() return 12.5 end
GetSpellCritChance = function() return 0 end
GetDodgeChance = function() return 5 end
GetDodgeChanceFromAttribute = function() return 0.05 end
GetParryChance = function() return 0 end
GetBlockChance = function() return 0 end
GetItemInfo = function() end
GetItemStats = function(link) return stats[link] end
GetInventoryItemLink = function(_, slot) return worn[slot] end
local function Rows(e, slot)
    local rows, note = O.StatRows(e, slot)
    local out = {}
    for _, r in ipairs(rows) do out[r[1]] = r end
    return out, note, rows
end

worn[16], worn[17] = "item:20", "item:21"
stats["item:5"] = { ITEM_MOD_STRENGTH_SHORT = 20, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 40.5, ITEM_MOD_ATTACK_POWER_SHORT = 10,
    ITEM_MOD_SPELL_POWER_SHORT = 4, ITEM_MOD_SPIRIT_SHORT = 3 }
stats["item:20"] = { ITEM_MOD_STRENGTH_SHORT = 5, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 30, ITEM_MOD_SPIRIT_SHORT = 3 }
stats["item:21"] = { RESISTANCE0_NAME = 500, ITEM_MOD_STAMINA_SHORT = 6 }
local r, note = Rows(two, 16)
assert(r.Strength[2] == "100" and r.Strength[3] == "115" and r.Strength[4] == "+15" and r.Strength[5] == true)
assert(r.Armor[3] == "500" and r.Armor[4] == "-500" and r.Armor[5] == false, "the shield that comes off is counted")
assert(r.Health[2] == "3000" and r.Health[3] == "2940" and r.Health[4] == "-60", r.Health[4])
assert(r["Attack power"][2] == "410" and r["Attack power"][3] == "450", "strength and the item's own attack power: " .. r["Attack power"][3])
assert(r["Weapon damage per second"][2] == "" and r["Weapon damage per second"][4] == "+10.5")
assert(r["Spell Power"][4] == "+4", "a stat with no row of its own is still listed")
assert(not r.Spirit and not r.Mana and not r["Crit chance"], "what stays the same is left out")
assert(note:find("Procs"))

-- agility: crit, armor, and dodge marked as a guess; an empty slot takes nothing off
stats["item:9"] = { ITEM_MOD_AGILITY_SHORT = 10 }
r = Rows(Entry(9, "INVTYPE_HEAD", 1, 1, { 1 }), 1)
assert(r["Crit chance"][3] == "13.00%" and r["Crit chance"][4] == "+0.50%", r["Crit chance"][4])
assert(r.Armor[4] == "+20" and r["Dodge chance"][4]:sub(1, 2) == "~+" and r["Dodge chance"][3]:sub(1, 1) == "~")

-- no upgrade: your totals, with nothing to compare
local none = Rows(nil, 5)
assert(none.Strength[2] == "100" and none.Strength[4] == "" and not none.Mana, "zero totals are left out")

-- in combat the game hides totals: the item's own changes still show, without them
str = SECRET
r, note = Rows(two, 16)
assert(r.Strength[2] == "" and r.Strength[4] == "+15" and r.Armor[4] == "-500" and not r.Health and note:find("combat"))
local _, why, rows = Rows(nil, 5)
assert(#rows == 0 and why:find("combat"))
str = 100

-- item not loaded yet
_, why, rows = Rows(Entry(99, "INVTYPE_HEAD", 1, 1, { 1 }), 1)
assert(#rows == 0 and why:find("loaded"))

-- the view: hover previews, a click keeps the slot and dresses the character, closing lets go
local shownModel = {}
local function Frame()
    local f = { shown = true, w = 0, h = 0 }
    function f:IsVisible() return self.shown end
    function f:IsShown() return self.shown end
    function f:Show() self.shown = true end
    function f:Hide() self.shown = false end
    function f:SetShown(v) self.shown = v and true or false end
    function f:SetText(t) self.text = t end
    function f:SetSize(w, h) self.w, self.h = w, h end
    function f:GetWidth() return self.w end
    function f:GetHeight() return self.h end
    function f:SetScript(n, fn) self[n] = fn end
    function f:CreateTexture() return Frame() end
    function f:SetUnit() shownModel = { "worn" } end
    function f:TryOn(link) shownModel[#shownModel + 1] = link end
    return setmetatable(f, { __index = function(_, k) if k:match("^%u") then return function() end end end })
end
CreateFrame = function() return Frame() end
local St = T.Style
St.C = { text = { 1, 1, 1 }, muted = { 0.5, 0.5, 0.5 } }
St.Tex, St.Text, St.Backdrop = function() return Frame() end, function() return Frame() end, function() end
GetInventoryItemTexture = function() return nil end
GetInventoryItemQuality = function() return nil end
local M = T.Market
M.BODY_Y = 74
M.QualityColor = function() return 1, 1, 1 end
M.SourceText = function() return "" end
M.ActionLabel = function(e) return e.source == "bags" and "Equip" or nil end
local acted, refreshed = nil, 0
M.ActOn = function(_, e) acted = e end
M.RefreshUpgrades = function() refreshed = refreshed + 1 end
local panel = Frame()
two.source = "bags"
O.Refresh(panel, { two, rings[2] })
local f = O.frame
local function Slot(id) for _, b in ipairs(f.slots) do if b.slot == id then return b end end end
assert(O.selected == 1 and Slot(1).number.text == 1 and Slot(16).number.text == 2, "opens on the best, numbered")
assert(Slot(17).number.text == "" and not Slot(17).badge.shown, "the off hand a two-hander takes gets no number")
assert(f.ranks[2].shown and not f.ranks[3].shown and not f.none.shown)
assert(#shownModel == 1, "wearing your own gear")
O.Refresh(panel, { two, Entry(10, "INVTYPE_FEET", 20, 8, { 8 }) })
assert(O.selected == 8, "a better one that loads later takes over")
Slot(16).OnEnter(Slot(16))
assert(O.selected == 16 and #shownModel == 1 and f.slotName.text == "Main hand", "hover previews the stats, not the look")
O.Refresh(panel, { two, Entry(10, "INVTYPE_FEET", 20, 8, { 8 }) })
assert(O.selected == 16, "a refresh keeps the slot you looked at")
Slot(16).OnClick(Slot(16))
assert(shownModel[2] == "item:5", "a click tries it on")
Slot(8).OnEnter(Slot(8)); assert(O.selected == 16, "and keeps it while the mouse crosses others")
assert(f.act.shown and f.act.text.text == "Equip")
f.act.OnClick(); assert(acted == two)
-- more changes than the table holds: it says so, and still warns about the off hand
local many = stats["item:5"]
stats["item:5"] = { ITEM_MOD_STRENGTH_SHORT = 20, ITEM_MOD_AGILITY_SHORT = 20, ITEM_MOD_STAMINA_SHORT = 20, ITEM_MOD_SPIRIT_SHORT = 20,
    ITEM_MOD_INTELLECT_SHORT = 20, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 40, ITEM_MOD_SPELL_POWER_SHORT = 4, RESISTANCE0_NAME = 5 }
two.note = "Also takes off your off hand"
O.Show()
assert(f.note.text:find("^2 more stats change") and f.note.text:find("off hand"), f.note.text)
stats["item:5"], two.note = many, nil
Slot(16).OnClick(Slot(16)); assert(not O.pinned and #shownModel == 1, "a second click lets go and takes it off")
Slot(5).OnEnter(Slot(5))
assert(f.swap.text:find("Nothing better found") and not f.act.shown and not f.more.shown)

-- opening a slot lists everything for it, the cheap ones too
do
    local heads = {}
    for i = 1, 7 do
        heads[i] = Entry(100 + i, "INVTYPE_HEAD", i, 1, { 1 }, i == 3 and 99 or i)
        heads[i].price, heads[i].source, heads[i].level = i * 10, "bags", 60
        stats["item:" .. (100 + i)] = { ITEM_MOD_STRENGTH_SHORT = i }
    end
    local list = { two }
    for _, e in ipairs(heads) do list[#list + 1] = e end
    O.Reset(); T.db.market.overviewSort = "BIGGEST"
    O.Refresh(panel, list)
    Slot(1).OnEnter(Slot(1))
    assert(f.head.text == "Upgrade next" and f.more.shown and f.more.text.text == "All 7 options", f.more.text.text)
    f.more.OnClick()
    assert(O.pinned == 1 and f.head.text == "Head: 1-5 of 7" and f.more.text.text == "Back to all slots", f.head.text)
    assert(f.ranks[1].entry == heads[3] and f.sort.text.text == "Best value for gold", "best value first")
    assert(f.stats[1][4].text:find("+7", 1, true) and shownModel[2] == "item:107", "starts on the slot's best")
    f.sort.OnClick()
    assert(f.sort.text.text == "Cheapest first" and f.ranks[1].entry == heads[1] and refreshed == 0)
    f.ranks[1].OnEnter(f.ranks[1])
    local function Tick() f.model.OnUpdate(f.model) end
    local function On() return shownModel[#shownModel] end
    Tick()
    assert(f.stats[1][4].text:find("+1", 1, true) and On() == "item:101", "hovering an option previews its stats and its look")
    local tries = #shownModel
    f.ranks[1].OnLeave(f.ranks[1]); f.ranks[3].OnEnter(f.ranks[3]); Tick(); Tick()
    assert(On() == "item:103" and #shownModel == tries + 1, "moving to the next one dresses once, without starting over")
    f.ranks[3].OnLeave(f.ranks[3]); Tick()
    assert(f.stats[1][4].text:find("+7", 1, true) and On() == "item:107", "leaving goes back to the slot's best")
    f.ranks[2].OnEnter(f.ranks[2]); f.ranks[2].OnClick(f.ranks[2]); f.ranks[2].OnLeave(f.ranks[2]); Tick()
    assert(f.stats[1][4].text:find("+2", 1, true) and On() == "item:102", "a click keeps it on")
    f.ranks[4].OnEnter(f.ranks[4]); Tick(); assert(On() == "item:104", "others can still be tried")
    f.right.OnMouseWheel(f.right, -1); Tick(); assert(On() == "item:105", "scrolling tries on what comes under the mouse")
    f.right.OnMouseWheel(f.right, 1); f.ranks[4].OnLeave(f.ranks[4]); Tick(); assert(On() == "item:102", "and leaving returns to the kept one")
    f.act.OnClick(); assert(acted == heads[2], "the button acts on the kept one")
    -- the wheel stops at both ends
    for _, b in ipairs(f.ranks) do b.hl:Hide() end
    for _ = 1, 9 do f.right.OnMouseWheel(f.right, -1) end
    assert(f.head.text == "Head: 3-7 of 7" and f.ranks[5].entry == heads[7] and f.thumb.shown)
    for _ = 1, 9 do f.right.OnMouseWheel(f.right, 1) end
    assert(f.ranks[1].entry == heads[1])
    O.Refresh(panel, list); assert(O.pinned == 1 and f.stats[1][4].text:find("+2", 1, true), "a refresh keeps the slot open and the choice")
    O.Refresh(panel, { two, heads[7] })
    assert(f.head.text == "Head: 1 found" and f.stats[1][4].text:find("+7", 1, true) and not f.thumb.shown, "a choice that is gone gives way to the best")
    O.Refresh(panel, { two }); assert(f.none.shown and f.none.text:find("Nothing better") and f.more.shown, "nothing left: it says so, with the way back")
    f.more.OnClick(); assert(not O.pinned and f.head.text == "Upgrade next" and #shownModel == 1)
    -- weapons start again from what you wear, so an off hand a two-hander took off comes back
    local mace = Entry(120, "INVTYPE_WEAPONMAINHAND", 2, 16, { 16 })
    stats["item:120"] = { ITEM_MOD_STRENGTH_SHORT = 9 }
    O.Refresh(panel, { two, mace })
    Slot(16).OnClick(Slot(16)); assert(shownModel[2] == "item:5")
    local row
    for _, b in ipairs(f.ranks) do if b.entry == mace then row = b end end
    row.OnEnter(row); Tick()
    assert(#shownModel == 2 and shownModel[2] == "item:120", "worn gear first, then only the mace")
    row.OnLeave(row); Slot(16).OnClick(Slot(16)); Tick(); assert(#shownModel == 1, "closing the slot puts your own gear back")
    -- a ring for the other finger is compared with the ring it would replace
    worn[11], worn[12] = "item:30", "item:31"
    stats["item:30"], stats["item:31"], stats["item:3"] = { ITEM_MOD_STRENGTH_SHORT = 9 }, { ITEM_MOD_STRENGTH_SHORT = 1 }, { ITEM_MOD_STRENGTH_SHORT = 5 }
    O.Refresh(panel, { rings[3] })
    Slot(11).OnClick(Slot(11))
    assert(f.stats[1][4].text:find("+4", 1, true) and f.swap.text:find("item:31", 1, true), f.swap.text)
    Slot(11).OnClick(Slot(11))
end
f.sort.OnClick(); assert(T.db.market.overviewSort == "VALUE" and refreshed == 1 and O.selected == nil)
O.Refresh(panel, {}, "Scan the auction house first")
assert(f.none.shown and f.none.text:find("Scan") and f.slotName.text == "Your character" and not f.ranks[1].shown)
O.Reset(); O.Hide(); assert(not f.shown)
print("PASS: Gear Advisor character view")
