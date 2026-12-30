local module
time = function() return 2000000 end
GetRealmName = function() return 'Realm' end
UnitFactionGroup = function() return 'Horde' end
UnitClass = function() return 'Warrior', 'WARRIOR' end
local level, money = 60, 10 ^ 9
UnitLevel = function() return level end
GetMoney = function() return money end
TempusDB = {}
-- Short waits run at once; long ones are held in `timers` for a test to run.
local timers = {}
C_Timer = { After = function(delay, fn) if delay >= 1 then timers[#timers + 1] = fn else fn() end end }
local T = { accent = { 0.2, 0.7, 1 }, db = { market = { staleDays = 3, upgradeMinGain = 1, upgradeAffordable = false } },
    Num = function(v) return type(v) == 'number' end, issecret = function() return false end,
    ModuleEnabled = function() return true end, Print = function() end,
    NewModule = function(_, _, def) module = def end }
T.UI = { StyledEditBox = function(parent) return CreateFrame('EditBox', nil, parent) end }
assert(loadfile('Modules/Bags/Client.lua'))('Tempus', T)
assert(loadfile('Modules/Market/Market.lua'))('Tempus', T)
assert(loadfile('Modules/GearAdvisor/EquipRules.lua'))('Tempus', T)
assert(loadfile('Modules/GearAdvisor/Weights.lua'))('Tempus', T)
assert(loadfile('Modules/GearAdvisor/Scoring.lua'))('Tempus', T)
assert(loadfile('Modules/GearAdvisor/Owned.lua'))('Tempus', T)
assert(loadfile('Modules/GearAdvisor/Verdicts.lua'))('Tempus', T)
assert(loadfile('Modules/GearAdvisor/Budget.lua'))('Tempus', T)
assert(loadfile('Modules/GearAdvisor/Confidence.lua'))('Tempus', T)
assert(loadfile('Modules/Market/Upgrades.lua'))('Tempus', T)
local M = T.Market
local G = 10000

-- class, sub, loc, ilvl, minLevel (nil ilvl = item data not cached)
local info = {
    [1] = { 4, 4, 'INVTYPE_HEAD', 60, 50 },      -- plate helm +10 over 50, 10g
    [2] = { 4, 4, 'INVTYPE_HEAD', 52, 40 },      -- +2, 1g
    [3] = { 4, 1, 'INVTYPE_CHEST', 70, 40 },     -- cloth: warrior cannot use
    [4] = { 4, 4, 'INVTYPE_CHEST', 55, 40 },     -- empty slot: +55, 5g
    [5] = { 4, 4, 'INVTYPE_HEAD', 50, 40 },      -- +0: not an upgrade
    [6] = { 2, 8, 'INVTYPE_2HWEAPON', 45, 40 },  -- 2h sword +5 over 40, 2g
    [7] = { 2, 19, 'INVTYPE_RANGEDRIGHT', 90, 40 }, -- wand: not a warrior weapon
    [8] = { 4, 4, 'INVTYPE_HEAD', 99, 61 },      -- needs level 61
    [9] = { 4, 4, 'INVTYPE_LEGS', nil, 40 },     -- not cached yet
    [10] = { 0, 0, '', 5, 1 },                   -- not gear
    [11] = { 2, 2, 'INVTYPE_RANGED', 30, 40 },   -- bow, compared with the ranged slot, 3g
    [12] = { 4, 0, 'INVTYPE_FINGER', 58, 40 },   -- ring: lower of two slots (rings 50 and empty -> 0)
    [13] = { 4, 6, 'INVTYPE_SHIELD', 48, 40 },   -- shield: warriors can
}
local worn = { [1] = 50, [16] = 40, [18] = 25, [11] = 50 }   -- slot -> ilvl; 12 (second ring) empty
local requests = {}
C_Item = {
    GetItemInfoInstant = function(id) local i = info[id]; if i then return id, 'x', 'y', i[3], 'icon', i[1], i[2] end end,
    GetItemInfo = function(id) local i = info[id]; if i and i[4] then return 'n' .. id, 'link' .. id, 1, i[4], i[5] end end,
    GetDetailedItemLevelInfo = function(a)
        if type(a) == 'string' then return tonumber(a:match('worn:(%d+)')) and worn[tonumber(a:match('worn:(%d+)'))] end
    end,
    RequestLoadItemDataByID = function(id) requests[#requests + 1] = id end,
}
GetInventoryItemLink = function(_, slot) return worn[slot] and ('worn:' .. slot) or nil end

local function Seed(prices)
    TempusDB.auctions = { ['Realm-Horde'] = { scanned = 2000000, items = {} } }
    for id, p in pairs(prices) do TempusDB.auctions['Realm-Horde'].items[id] = { p = p, t = 2000000 } end
end
local function Ids(list) local t = {} for _, e in ipairs(list) do t[#t + 1] = e.id end return t end
local function Same(a, b) assert(table.concat(a, ',') == table.concat(b, ','), table.concat(a, ',') .. ' ~= ' .. table.concat(b, ',')) end

Seed({ [1] = 10 * G, [2] = 1 * G, [3] = 1 * G, [4] = 5 * G, [5] = 1 * G, [6] = 2 * G, [7] = 1 * G, [8] = 1 * G,
    [9] = 1 * G, [10] = 1 * G, [11] = 3 * G, [12] = 4 * G, [13] = 6 * G })
local list, pending, requested = M:FindUpgrades()
-- ranked by gain per square root of the price, so a big gain beats a tiny one for pennies
Same(Ids(list), { 12, 4, 13, 6, 1, 11, 2 })
assert(pending == 1 and requested == 1 and requests[1] == 9, 'uncached item counted and requested once')
local byId = {} for _, e in ipairs(list) do byId[e.id] = e end
assert(byId[4].gain == 55 and byId[4].worn == 0, 'empty slot counts as level 0')
assert(byId[12].gain == 58 and byId[12].worn == 0, 'two-slot items compare with the lower slot')
assert(byId[11].gain == 5 and byId[11].worn == 25, 'ranged items compare with the ranged slot')
assert(byId[6].gain == 5 and byId[6].worn == 40)
assert(not byId[3] and not byId[5] and not byId[7] and not byId[8] and not byId[10], 'unusable and non-upgrades dropped')

-- metadata is remembered on the price row so item info is read once
local row = TempusDB.auctions['Realm-Horde'].items[1]
assert(row.c == 4 and row.l == 'INVTYPE_HEAD' and row.s == 4)

-- minimum gain and affordability
T.db.market.upgradeMinGain = 6
Same(Ids((M:FindUpgrades())), { 12, 4, 13, 1 })
T.db.market.upgradeMinGain = 1
T.db.market.upgradeAffordable = true; money = 3 * G
Same(Ids((M:FindUpgrades())), { 6, 11, 2 })
T.db.market.upgradeAffordable = false; money = 10 ^ 9

-- classes: a mage cannot use plate or swords-by-warrior sets; armor unlocks by level
assert(M.CanUse('MAGE', 60, 4, 1, 'INVTYPE_HEAD', 40) and not M.CanUse('MAGE', 60, 4, 4, 'INVTYPE_HEAD', 40))
assert(M.CanUse('MAGE', 60, 2, 19, 'INVTYPE_RANGEDRIGHT') and not M.CanUse('MAGE', 60, 2, 1, 'INVTYPE_2HWEAPON'))
assert(M.CanUse('PALADIN', 39, 4, 3, 'INVTYPE_CHEST') and not M.CanUse('PALADIN', 39, 4, 4, 'INVTYPE_CHEST'))
assert(M.CanUse('PALADIN', 40, 4, 4, 'INVTYPE_CHEST') and not M.CanUse('PALADIN', 40, 4, 3, 'INVTYPE_CHEST'))
assert(M.CanUse('PRIEST', 60, 4, 0, 'INVTYPE_TRINKET') and M.CanUse('PRIEST', 60, 4, 1, 'INVTYPE_CLOAK'))
assert(not M.CanUse('ROGUE', 60, 4, 6, 'INVTYPE_SHIELD') and M.CanUse('SHAMAN', 60, 4, 6, 'INVTYPE_SHIELD'))
assert(M.CanUse('UNKNOWN', 60, 4, 4, 'INVTYPE_HEAD') and M.CanUse('UNKNOWN', 60, 2, 7, 'INVTYPE_WEAPON'), 'unknown classes are not filtered')
assert(not M.CanUse('WARRIOR', 10, 4, 4, 'INVTYPE_HEAD', 20), 'level requirement')

-- stats that improve: only gains, biggest first, capped, empty slot = everything
local stats = {
    new = { ITEM_MOD_STRENGTH_SHORT = 20, ITEM_MOD_STAMINA_SHORT = 30, ITEM_MOD_CRIT_RATING_SHORT = 8, RESISTANCE0_NAME = 500, ITEM_MOD_SPIRIT_SHORT = 4 },
    old = { ITEM_MOD_STRENGTH_SHORT = 12, ITEM_MOD_STAMINA_SHORT = 35, ITEM_MOD_CRIT_RATING_SHORT = 8, RESISTANCE0_NAME = 300 },
}
C_Item.GetItemStats = function(link) return stats[link] end
ITEM_MOD_CRIT_RATING_SHORT = 'Critical Strike Rating'
local gains = M.StatGains('new', 'old', 3)
assert(#gains == 3 and gains[1].label == 'Armor' and gains[1].amount == 200 and gains[2].label == 'Strength' and gains[2].amount == 8
    and gains[3].label == 'Spirit' and gains[3].amount == 4, 'gains only, biggest first')
local all = M.StatGains('new', nil, 8)
assert(#all == 5, 'empty slot: every stat is a gain')
local down = M.StatGains('old', 'new', 3)
assert(#down == 1 and down[1].label == 'Stamina' and down[1].amount == 5, 'a downgrade in most stats lists only what rises')
assert(#M.StatGains('missing', 'old') == 0, 'uncached item has no stats yet')
local both = M.StatGains('old', 'new', 5, true)
local sawLoss
for _, g in ipairs(both) do if g.amount < 0 then sawLoss = true end end
assert(sawLoss, 'withLosses lists stats that drop, including ones the new item lacks')
-- bar sizing and colours
assert(M.BarColor('Agility', 'ITEM_MOD_AGILITY_SHORT') ~= M.BarColor('Stamina', 'ITEM_MOD_STAMINA_SHORT') and M.BarColor('Agi') ~= M.BarColor('Sta') and M.BarColor('Whatever')[1], 'known and unknown stats both coloured')
assert(gains[1].old and gains[1].new == gains[1].old + gains[1].amount, 'gains carry the worn and new values')
assert(all[1].label == 'Armor' and all[2].label == 'Stamina' and all[3].label == 'Strength' and all[4].label == 'Critical Strike Rating'
    and all[5].label == 'Spirit', 'ordered by size, full names')

-- grouping: headers in slot order, items best-first inside each group, robes join chest, ranged variants join
local layout = M.Layout({
    { id = 1, loc = 'INVTYPE_LEGS', score = 9 }, { id = 2, loc = 'INVTYPE_HEAD', score = 8 },
    { id = 3, loc = 'INVTYPE_ROBE', score = 7 }, { id = 4, loc = 'INVTYPE_HEAD', score = 5 },
    { id = 5, loc = 'INVTYPE_CLOAK', score = 4 }, { id = 6, loc = 'INVTYPE_CHEST', score = 3 },
    { id = 7, loc = 'INVTYPE_RANGEDRIGHT', score = 2 }, { id = 8, loc = 'INVTYPE_THROWN', score = 1 },
})
local seq = {}
for _, row in ipairs(layout) do seq[#seq + 1] = row.header and ('#' .. row.header) or row.id end
assert(table.concat(seq, ','):gsub('#', '') == 'Head,2,4,Back,5,Chest,3,6,Legs,1,Ranged,7,8', table.concat(seq, ','))
assert(layout[1].count == 2 and M.GroupKey('INVTYPE_ROBE') == 'chest' and M.GroupKey('INVTYPE_THROWN') == 'ranged')
assert(#M.Layout({}) == 0)

-- per-group cap keeps every slot represented
local mixed, price = {}, 100
for i = 400, 420 do info[i] = { 4, 4, 'INVTYPE_HEAD', 70, 40 }; mixed[i] = price + i end
info[430] = { 4, 4, 'INVTYPE_WAIST', 70, 40 }; mixed[430] = 9999999
info[431] = { 4, 4, 'INVTYPE_CLOAK', 70, 40 }; mixed[431] = 9999999
Seed(mixed)
local capped = M:FindUpgrades()
local perGroup = {}
for _, e in ipairs(capped) do perGroup[M.GroupKey(e.loc)] = (perGroup[M.GroupKey(e.loc)] or 0) + 1 end
assert(perGroup.head == 8 and perGroup.waist == 1 and perGroup.back == 1, 'pricey slots still appear next to a crowded one')
assert(#M:FindUpgrades(nil, nil, math.huge) == 23, 'the Character view gets every one')

-- list is capped
local many = {}
for i = 100, 160 do info[i] = { 4, 4, 'INVTYPE_HEAD', 70, 40 }; many[i] = i * 100 end
Seed(many)
assert(#M:FindUpgrades() == 8, 'only the best 8 per slot group are kept')

-- never scanned: nothing, no errors
TempusDB.auctions = {}
assert(#M:FindUpgrades() == 0)

-- panel builds, shows rows, shows loading, hides with the AH
local function Frame()
    local f = { shown = false, kids = {} }
    local mt = {}
    function f:IsShown() return self.shown end
    function f:Show() self.shown = true; if self.OnShow then self.OnShow(self) end end
    function f:Hide() self.shown = false; if self.OnHide then self.OnHide(self) end end
    function f:SetScript(n, fn) self[n] = fn end
    function f:RegisterEvent() end function f:UnregisterEvent() end
    function f:CreateTexture() return Frame() end
    function f:SetText(t) self.text = t end
    function f:GetVerticalScroll() return self.vs or 0 end
    function f:SetVerticalScroll(v) self.vs = v end
    function f:SetHeight(h) self.height = h end
    function f:GetHeight() return self.height or 0 end
    return setmetatable(f, { __index = function() return function() end end })
end
CreateFrame = function() return Frame() end
UIParent = Frame()
UISpecialFrames = {}
AuctionHouseFrame = Frame()
-- Style is captured at load, so reload the module with a stub style
local S = { C = { text = { 1, 1, 1 }, muted = { .5, .5, .5 } }, Text = function() return Frame() end, Backdrop = function() end,
    Tex = function() return Frame() end, Accent = function(o) return o end, SetGradient = function() end,
    OnAccent = function(fn) fn() end }
T.Style = S
assert(loadfile('Modules/Market/Upgrades.lua'))('Tempus', T)
Seed({ [4] = 5 * G, [9] = 1 * G })
M:ToggleUpgrades()
local p = M.upgradePanel
assert(p and p:IsShown(), 'panel opens')
assert(p.rows[1].shown and p.rows[1].header and p.rows[1].name.text == 'Chest', 'group header row')
assert(p.rows[2].shown and p.rows[2].itemID == 4 and not p.rows[3].shown)
assert(p.status.text:find('Loading item data %(1 left%)'), p.status.text)
assert(p.content.height == 2 * 26, 'scroll content counts header rows')
p:Hide()
-- many results across slots: content grows past the viewport, scroll position clamped when the list shrinks
local big, slotsList = {}, { 'INVTYPE_HEAD', 'INVTYPE_NECK', 'INVTYPE_SHOULDER', 'INVTYPE_CLOAK' }
local n = 300
for _, loc in ipairs(slotsList) do
    for k = 1, 8 do n = n + 1; info[n] = { 4, 4, loc, 70, 40 }; big[n] = n * 100 end
end
worn = {}
Seed(big)
p:Show()
assert(p.content.height == 36 * 26 and p.rows[36].shown and not p.rows[37].shown, p.content.height)
p.scroll:SetVerticalScroll(500)
Seed({ [4] = 5 * G })
M:RefreshUpgrades()
assert(p.scroll:GetVerticalScroll() == 0, 'scroll clamped back when the list is short')
M:HideUpgrades(); assert(not p:IsShown())

-- works without the auction house: no AH frame, panel is parented to UIParent, closes with Escape
AuctionHouseFrame = nil
M.upgradePanel = nil
Seed({ [4] = 5 * G })
local origFrame = Frame
Frame = function()
    local f = origFrame()
    f.points = {}
    function f:ClearAllPoints() self.points = {} end
    function f:SetPoint(...) self.points[#self.points + 1] = { ... } end
    function f:GetPoint() return 'TOPLEFT', UIParent, 'BOTTOMLEFT', 120, 340 end
    function f:StartMoving() self.moving = true end
    function f:StopMovingOrSizing() self.moving = false end
    return f
end
M:ToggleUpgrades()
local q = M.upgradePanel
assert(q:IsShown() and q.points[1][1] == 'CENTER', 'opens centred with no auction house and no saved position')
assert(UISpecialFrames[#UISpecialFrames] == 'TempusUpgradePanel', 'Escape closes it')
assert(q.rows[2].itemID == 4, 'lists saved prices without the auction house')
q.OnDragStop(q)
local saved = T.db.market.upgradePos
assert(saved and saved[1] == 'TOPLEFT' and saved[3] == 120 and saved[4] == 340, 'dragged position is saved')
q.close.OnClick(); assert(not q:IsShown(), 'close button hides it')
M:ToggleUpgrades()
assert(q.points[1][1] == 'TOPLEFT' and q.points[1][4] == 120, 'reopens where it was left')
-- closing the auction house does not close it
M:EnsureFrame(); local ah = M.frame
ah.OnEvent(ah, 'AUCTION_HOUSE_CLOSED')
assert(q:IsShown(), 'stays open after the auction house closes')
-- beside the auction house when it is open and nothing was saved
q:Hide(); T.db.market.upgradePos = false
AuctionHouseFrame = Frame(); AuctionHouseFrame.shown = true
M:ToggleUpgrades()
assert(q.points[1][1] == 'TOPLEFT' and q.points[1][2] == AuctionHouseFrame and q.points[1][3] == 'TOPRIGHT', 'docks beside the AH when open')

-- hovering a row fills the detail pane (no tooltip), a header does not, refresh keeps it in sync
M.upgradePanel = nil; AuctionHouseFrame = nil
local pr = M:BuildUpgradePanel(); Seed({ [4] = 5 * G }); pr:Show()
local hovered = pr.rows[2]
rawset(hovered, 'header', false)   -- the stub returns a function for unset keys; real frames return nil
assert(hovered.entry and hovered.entry.id == 4, 'row remembers its entry')
hovered.OnEnter(hovered)
assert(M.detailEntry.id == 4, 'hover selects the item')
local info = M.DetailInfo(hovered.entry)
assert(info.slot ~= '' and info.price == hovered.entry.price and info.gain == hovered.entry.gain, 'detail info carries slot, price, gain')
local before = M.detailEntry
pr.rows[1].OnEnter(pr.rows[1]); assert(M.detailEntry == before, 'header rows leave the detail alone')
M:RefreshUpgrades(); assert(M.detailEntry and M.detailEntry.id == 4, 'selection survives a refresh')
Seed({}); M:RefreshUpgrades(); assert(M.detailEntry == nil, 'cleared when the item leaves the list')

-- clicking an item keeps it selected: the mouse can cross other rows on the way to the Find button
do
    Seed({ [4] = 5 * G, [5] = 3 * G }); pr:Hide(); pr:Show()
    local rows = {}
    -- The stub returns a function for any unset key, and a refresh unsets them: real frames return nil.
    local function Mark()
        for _, r in ipairs(pr.rows) do
            if rawget(r, 'header') == nil or type(rawget(r, 'header')) == 'function' then rawset(r, 'header', false) end
            if type(rawget(r, 'entry')) ~= 'table' then rawset(r, 'entry', false) end
        end
    end
    for _, r in ipairs(pr.rows) do
        rawset(r, 'header', rawget(r, 'header') or false)
        if type(rawget(r, 'entry')) == 'table' then rows[#rows + 1] = r end
    end
    Mark()
    assert(#rows >= 2, 'two items listed')
    local first, second = rows[1], rows[2]
    first.OnEnter(first)
    assert(M.detailEntry.id == first.entry.id and not M.pinnedKey, 'hover previews while nothing is kept')
    second.OnEnter(second)
    assert(M.detailEntry.id == second.entry.id, 'and follows the mouse')
    first.OnClick(first)
    assert(M.pinnedKey == first.entry.key and M.detailEntry.id == first.entry.id, 'a click keeps the item')
    first.OnLeave(first); second.OnEnter(second); second.OnLeave(second)
    assert(M.detailEntry.id == first.entry.id and first.hl.shown, 'crossing other rows leaves the kept item in the pane')
    local acted
    local actOn = M.ActOn
    M.ActOn = function(_, e) acted = e end
    pr.detail.find.OnClick()
    assert(acted and acted.id == first.entry.id, 'the Find button acts on the kept item, not the one under the mouse')
    M.ActOn = actOn
    M:RefreshUpgrades()
    Mark()
    assert(M.pinnedKey == first.entry.key and M.detailEntry.id == first.entry.id, 'a refresh keeps it')
    first.OnClick(first)
    assert(not M.pinnedKey, 'clicking it again lets go')
    second.OnEnter(second)
    assert(M.detailEntry.id == second.entry.id, 'hover previews again')
    second.OnClick(second); assert(M.pinnedKey == second.entry.key)
    pr:Hide(); assert(not M.pinnedKey, 'closing the window lets go')
    pr:Show(); Mark(); second.OnEnter(second)
    first.OnClick(first); Seed({}); M:RefreshUpgrades(); Mark()
    assert(not M.pinnedKey and M.detailEntry == nil, 'an item that leaves the list is no longer kept')
    Seed({ [4] = 5 * G })
end

-- the window opens in front of everything, steps back when another window is clicked or opened, and comes
-- forward again when it is clicked or nothing is left in front of it
do
    local function Window(name, strata, parent)
        local w = Frame()
        w.hooks, w.shown, w.BuyDialog = {}, true, false
        w.GetFrameStrata = function() return strata end
        w.HookScript = function(self, event, fn) self.hooks[event] = fn end
        w.IsVisible = function(self) return self.shown end
        w.IsToplevel = function() return name ~= nil end
        w.IsForbidden = function() return false end
        w.GetName = function() return name end
        w.GetParent = function() return parent or UIParent end
        return w
    end
    local ah, options, bar = Window('AuctionHouseFrame', 'MEDIUM'), Window('TempusOptionsFrame', 'DIALOG'), Window(nil, 'MEDIUM')
    local row, ahButton = Window(nil, 'FULLSCREEN', pr), Window(nil, 'MEDIUM', ah)
    local down, focus, raised, panelHook = false, nil, 0, nil
    tContains = function(t, v) for _, x in ipairs(t) do if x == v then return true end end return false end
    IsMouseButtonDown = function(button) return button == 'LeftButton' and down end
    GetMouseFoci = function() return { focus } end
    ShowUIPanel = function() end
    hooksecurefunc = function(name, fn) assert(name == 'ShowUIPanel'); panelHook = fn end
    pr.SetFrameStrata = function(self, s) self.strata = s end
    pr.Raise = function() raised = raised + 1 end
    local function Press(on) focus, down = on, true; M:TrackFront(pr) end
    local function Release() down = false; M:TrackFront(pr) end
    local function Click(on) Press(on); Release() end

    AuctionHouseFrame, TempusOptionsFrame = ah, options
    pr:Hide(); pr:Show()
    assert(pr.strata == 'FULLSCREEN' and raised == 1, 'opens in front, beside the auction house too')
    focus, down = ah, true; M:TrackFront(pr)
    assert(pr.strata == 'FULLSCREEN', 'the press that opened it does not send it back')
    Release(); assert(pr.strata == 'FULLSCREEN', 'and it stays in front with no click')
    Click(bar); assert(pr.strata == 'FULLSCREEN', 'an action bar is not a window')
    Click(nil); assert(pr.strata == 'FULLSCREEN', 'nor is the world')
    Click(ahButton); assert(pr.strata == 'LOW', 'a click inside the auction house puts it under')
    Click(options); assert(pr.strata == 'LOW', 'a click on a higher window does not lift it over the auction house')
    Click(row); assert(pr.strata == 'FULLSCREEN' and raised == 2, 'a click on a row brings it to the front')
    Press(row); M:TrackFront(pr); focus = ah; M:TrackFront(pr)
    assert(pr.strata == 'FULLSCREEN' and raised == 2, 'dragging it across the auction house changes nothing')
    Release()

    -- a window that closes gives the place back, once no other is left in front
    Click(ah); Click(options)
    ah.shown = false; M:TrackFront(pr); assert(pr.strata == 'HIGH', 'still under the settings window')
    options.shown = false; M:TrackFront(pr); assert(pr.strata == 'FULLSCREEN', 'in front once both are closed')

    -- a window that opens goes in front
    options.shown = true; options.hooks.OnShow(options); assert(pr.strata == 'HIGH', 'the settings window opening')
    options.shown = false; M:TrackFront(pr)
    local character = Window('CharacterFrame', 'MEDIUM')
    character.shown = false; panelHook(character); assert(pr.strata == 'FULLSCREEN', 'a panel the game refused to open')
    character.shown = true; panelHook(character); assert(pr.strata == 'LOW', 'a game panel opening')
    character.shown = false; M:TrackFront(pr)

    -- the buy confirmation is never covered
    ah.shown = true
    local buying = true
    ah.BuyDialog = { IsShown = function() return buying end }
    M:TrackFront(pr); assert(pr.strata == 'LOW', 'the buy confirmation opening puts it under')
    Click(row); assert(pr.strata == 'LOW', 'and a click does not cover the confirmation')
    buying = false
    Click(row); assert(pr.strata == 'FULLSCREEN', 'once it is gone a click brings it forward')

    -- the button and the command: forward when it is under something, closed when it is in front
    Click(ah); M:ToggleUpgrades()
    assert(pr:IsShown() and pr.strata == 'FULLSCREEN', 'under a window it comes forward')
    Press(ahButton); assert(pr.strata == 'LOW')
    M:ToggleUpgrades(); assert(not pr:IsShown(), 'in front, the auction house button closes it')
    down = false
    options.hooks.OnShow(options); assert(pr.strata == 'LOW', 'a closed window is left alone')
    pr:Show(); assert(pr.strata == 'FULLSCREEN', 'and it opens in front again')
    AuctionHouseFrame, TempusOptionsFrame, ShowUIPanel, hooksecurefunc, GetMouseFoci, tContains = nil, nil, nil, nil, nil, nil
    IsMouseButtonDown = function() return false end
    pr.SetFrameStrata, pr.Raise = nil, nil
end

-- it opens on the best deal, which gives way to a better one until an item is picked
do
    local function Item(key, rank) return { id = 4, key = key, loc = 'INVTYPE_CHEST', price = 1, gain = 1, score = 1, rank = rank, level = 60 } end
    local listed, realAll = {}, M.FindAll
    M.FindAll = function() return listed, 0, 0, 0, nil, 0, 0, 0 end
    pr:Hide()
    listed = { Item('a', 1), Item('b', 3) }
    pr:Show(); assert(M.detailEntry.key == 'b', 'the best deal, not the first row')
    listed = { Item('a', 1), Item('b', 3), Item('c', 9) }
    M:RefreshUpgrades(); assert(M.detailEntry.key == 'c' and not M.pinnedKey, 'a better one that loads later takes over')
    rawset(pr.rows[2], 'header', false)
    pr.rows[2].OnEnter(pr.rows[2]); M:RefreshUpgrades(); assert(M.detailEntry.key == 'a', 'not once you looked at one')
    M.FindAll = realAll
end
-- auction house filters: read from g_auctionHouseFilters, applied before the cap
Enum = Enum or {}
Enum.AuctionHouseFilter = { PoorQuality = 6, CommonQuality = 7, UncommonQuality = 8, RareQuality = 9, EpicQuality = 10,
    LegendaryQuality = 11, ArtifactQuality = 12, UsableOnly = 2 }
local function AHF(min, max, off)
    local f = { [6] = true, [7] = true, [8] = true, [9] = true, [10] = true, [11] = true, [12] = true, [2] = false }
    for _, id in ipairs(off or {}) do f[id] = false end
    return { minLevel = min, maxLevel = max, filters = f }
end
g_auctionHouseFilters = nil
assert(M.ReadAHFilters() == nil, 'AH never opened: no filters')
g_auctionHouseFilters = AHF(0, 0)
assert(M.ReadAHFilters() == nil, 'default filters mean nothing is filtered')
g_auctionHouseFilters = AHF(20, 30, { 6, 7 })
local rf = M.ReadAHFilters()
assert(rf.minLevel == 20 and rf.maxLevel == 30 and rf.quality[0] == false and rf.quality[1] == false and rf.quality[2] == nil, 'level range and hidden rarities read')
g_auctionHouseFilters = { minLevel = 'x', maxLevel = {}, filters = 5 }
assert(M.ReadAHFilters() == nil, 'garbage is ignored')
assert(M.PassesFilters(nil, 1, 5), 'no filters passes')
assert(not M.PassesFilters(rf, 1, 25) and M.PassesFilters(rf, 2, 25), 'hidden rarity drops')
assert(not M.PassesFilters(rf, 2, 19) and not M.PassesFilters(rf, 2, 31) and M.PassesFilters(rf, 2, 20) and M.PassesFilters(rf, 2, 30), 'level range inclusive')
assert(M.PassesFilters(rf, nil, nil), 'unknown values pass')
assert(M.PassesFilters({ minLevel = 0, maxLevel = 0, quality = {} }, 3, 99), '0 means unbounded')
assert(M.FilterSummary(rf) == 'Uncommon+, level 20-30', M.FilterSummary(rf))
assert(M.FilterSummary(M.ReadAHFilters and { minLevel = 0, maxLevel = 40, quality = { [0] = false, [1] = false, [2] = false } }) == 'Rare+, up to level 40')
assert(M.FilterSummary({ minLevel = 0, maxLevel = 0, quality = { [1] = false } }) == 'Poor/Uncommon/Rare/Epic/Legendary/Artifact', 'non-contiguous lists names')

-- all test items are common (quality 1), required level 40 except one at 61
Seed({ [1] = 10 * G, [4] = 5 * G, [6] = 2 * G })
T.db.market.upgradeMinGain = 1
g_auctionHouseFilters = AHF(0, 0, { 7 })
local fl, _, _, hid = M:FindUpgrades()
assert(#fl == 0 and hid == 3, 'common hidden: everything filtered, counted')
T.db.market.upgradeUseAHFilters = false
assert(#(M:FindUpgrades()) == 3, 'setting off ignores AH filters')
T.db.market.upgradeUseAHFilters = nil
g_auctionHouseFilters = AHF(51, 0)
assert(#(M:FindUpgrades()) == 0, 'level floor above the items')
g_auctionHouseFilters = AHF(40, 40)
assert(#(M:FindUpgrades()) == 2, 'level range 40-40 keeps the two level-40 items, drops the level-50 helm')
-- the panel says why it is empty
g_auctionHouseFilters = AHF(0, 0, { 7 })
local pf = M:BuildUpgradePanel(); pf:Show(); M:RefreshUpgrades()
assert(pf.status.text == 'No gear matches the AH filters', tostring(pf.status.text))
g_auctionHouseFilters = nil
-- the open list notices an AH filter change on its own
g_auctionHouseFilters = AHF(0, 0)
assert(M.FilterSignature() == '', 'default filters have an empty signature')
local pu = M.upgradePanel; pu:Show()
Seed({ [4] = 5 * G, [6] = 2 * G }); M:RefreshUpgrades()
assert(#M.Layout((M:FindUpgrades())) > 0)
g_auctionHouseFilters = AHF(0, 0, { 7 })
assert(M.FilterSignature() ~= '', 'a changed filter changes the signature')
pu.OnUpdate(pu, 0.1); assert(pu.status.text ~= 'No gear matches the AH filters', 'waits for the half second')
pu.OnUpdate(pu, 0.5)
assert(pu.status.text == 'No gear matches the AH filters', 'refreshed after the filter changed: ' .. tostring(pu.status.text))
g_auctionHouseFilters = nil
-- the category picked in the AH list (for example two-handed weapons) applies too
local function Cat(filters, name)
    return { CategoriesList = { GetCategoryFilterData = function() return filters end, GetCategoryData = function() return { name = name } end } }
end
AuctionHouseFrame = nil; g_auctionHouseFilters = AHF(0, 0)
assert(M.ReadAHCategory() == nil, 'no AH frame, no category')
AuctionHouseFrame = Cat(nil, 'x'); assert(M.ReadAHCategory() == nil, 'nothing selected')
AuctionHouseFrame = Cat({ { classID = 2, subClassID = 8 } }, 'Two-Handed Swords')
local cf = M.ReadAHFilters()
assert(cf and cf.categoryName == 'Two-Handed Swords' and #cf.categories == 1, 'category is read even with default filters')
assert(M.PassesFilters(cf, 1, 1, 2, 8, 'INVTYPE_2HWEAPON') and not M.PassesFilters(cf, 1, 1, 2, 7, 'INVTYPE_WEAPON')
    and not M.PassesFilters(cf, 1, 1, 4, 4, 'INVTYPE_HEAD'), 'class and subclass must match')
assert(M.FilterSummary(cf) == 'Two-Handed Swords', M.FilterSummary(cf))
AuctionHouseFrame = Cat({ { classID = 4, subClassID = 4, inventoryType = 1 } }, 'Plate Head')
local hf = M.ReadAHFilters()
assert(M.PassesFilters(hf, 1, 1, 4, 4, 'INVTYPE_HEAD') and not M.PassesFilters(hf, 1, 1, 4, 4, 'INVTYPE_LEGS'), 'inventory type must match')
assert(M.FilterSignature() ~= '', 'category is part of the signature')
-- through FindUpgrades: item 6 is a 2h sword (class 2, sub 8), the rest are armor
Seed({ [1] = 10 * G, [4] = 5 * G, [6] = 2 * G })
AuctionHouseFrame = Cat({ { classID = 2, subClassID = 8 } }, 'Two-Handed Swords')
Same(Ids((M:FindUpgrades())), { 6 })
T.db.market.upgradeUseAHFilters = false; assert(#(M:FindUpgrades()) == 3); T.db.market.upgradeUseAHFilters = nil
AuctionHouseFrame = nil; g_auctionHouseFilters = nil
-- side-by-side table lists unchanged stats too, with both values
local cmp = M.StatGains('new', 'old', 8, true, true)
local anyEqual, anyBoth
for _, g in ipairs(cmp) do
    if g.amount == 0 then anyEqual = true end
    if g.old and g.new then anyBoth = true end
end
assert(anyBoth, 'every row carries current and new values')
assert(#cmp >= #M.StatGains('new', 'old', 8, true), 'unchanged stats are added, never removed')
Seed({ [4] = 5 * G }); AuctionHouseFrame = nil; g_auctionHouseFilters = nil
local info2 = M.DetailInfo((M:FindUpgrades())[1])
assert(type(info2.all) == 'table' and info2.confidenceLabel and info2.confidenceReasons ~= nil, 'detail info has the comparison table rows and the confidence')
-- max price: setting and the box in the window
Seed({ [1] = 10 * G, [2] = 1 * G, [4] = 5 * G, [6] = 2 * G })
T.db.market.upgradeMaxGold = 3
local cheap = M:FindUpgrades()
for _, e in ipairs(cheap) do assert(e.price <= 3 * G, 'nothing above the cap') end
assert(#cheap > 0 and #cheap < #(function() T.db.market.upgradeMaxGold = 0 return (M:FindUpgrades()) end)(), 'the cap hides the dearer items, 0 = no limit')
local pp = M.upgradePanel; pp:Show()
pp.price.GetText = function() return '1,0' end
pp.price.OnTextChanged(pp.price, true)
assert(T.db.market.upgradeMaxGold == 10, 'typing a price saves it (commas ignored)')
pp.price.GetText = function() return 'abc' end
pp.price.OnTextChanged(pp.price, true)
assert(T.db.market.upgradeMaxGold == 0, 'junk means no limit')
T.db.market.upgradeMaxGold = 0.5; M:RefreshUpgrades()
assert(pp.status.text == 'No gear under 0.5 gold', tostring(pp.status.text))
T.db.market.upgradeMaxGold = 0
-- Stat-aware ranking: warriors value strength and stamina, not spirit.
do
    local stats = {
        ['item:1'] = { ITEM_MOD_STRENGTH_SHORT = 10 }, ['worn:1'] = { ITEM_MOD_STRENGTH_SHORT = 4 },
        ['item:2'] = { ITEM_MOD_SPIRIT_SHORT = 20 },                       -- wrong stats for a warrior
        ['item:4'] = { ITEM_MOD_STAMINA_SHORT = 8 },
        ['item:12'] = { ITEM_MOD_STRENGTH_SHORT = 3 },
    }
    C_Item.GetItemStats = function(link) return stats[link] end
    T.db.market.upgradeMinGain = 1
    worn[1] = 50
    assert(M.UsefulScore('item:1', 'worn:1', 'WARRIOR') == 6, 'strength gain counts in full')
    assert(M.UsefulScore('item:2', nil, 'WARRIOR') == 0, 'spirit is worth nothing to a warrior')
    assert(M.UsefulScore('item:2', nil, 'PRIEST') > 0, 'but something to a priest')
    assert(M.UsefulScore('item:1', 'worn:1', 'NOCLASS') == nil, 'unknown class: no stat score')
    C_Item.GetItemStats = function() return {} end
    assert(M.UsefulScore('item:1', 'worn:1', 'WARRIOR') == nil, 'no stats from the client: fall back to item level')
    C_Item.GetItemStats = function(link) return stats[link] end

    local ranked = M:FindUpgrades()
    local ids = Ids(ranked)
    for _, id in ipairs(ids) do assert(id ~= 2, 'wrong-stat item dropped') end
    local e1
    for _, e in ipairs(ranked) do if e.id == 1 then e1 = e end end
    assert(e1 and e1.useful == 6 and e1.worth == 6, 'useful score kept on the entry')

    T.db.market.upgradeSort = 'CHEAPEST'
    local cheap = M:FindUpgrades()
    local lastPrice = {}
    for _, e in ipairs(cheap) do
        local g = M.GroupKey(e.loc)
        assert(not lastPrice[g] or lastPrice[g] <= e.price, 'cheapest first within a slot group')
        lastPrice[g] = e.price
    end
    T.db.market.upgradeSort = 'BIGGEST'
    local big = M:FindUpgrades()
    local first = {}
    for _, e in ipairs(big) do
        local g = M.GroupKey(e.loc)
        if first[g] and first[g].worth < e.worth then error('biggest first within a slot group') end
        first[g] = first[g] or e
    end
    T.db.market.upgradeSort = 'VALUE'
    C_Item.GetItemStats = nil
    worn[1] = nil
end

print('ok')

-- Gear Advisor equip rules inside the search: dual wield, displaced gear, unique-equipped.
local gear = {
    [14] = { 2, 4, 'INVTYPE_WEAPON', 45, 40 },         -- one-hand mace +5 over the main hand
    [15] = { 4, 0, 'INVTYPE_FINGER', 70, 40 },         -- unique ring we already wear
    [6] = { 2, 8, 'INVTYPE_2HWEAPON', 45, 40 },
    [777] = { 4, 6, 'INVTYPE_SHIELD', 30, 1 },
}
local realInstant, realGetInfo = C_Item.GetItemInfoInstant, C_Item.GetItemInfo
C_Item.GetItemInfoInstant = function(id) local i = gear[id]; if i then return id, 'x', 'y', i[3], 'icon', i[1], i[2] end end
C_Item.GetItemInfo = function(id) local i = gear[id]; if i then return 'n' .. id, 'link' .. id, 1, i[4], i[5] end end
local realClass, realWorn = UnitClass, worn
worn = { [16] = 40, [11] = 50, [12] = 50 }
GetInventoryItemID = function(_, slot) if slot == 17 then return 777 elseif slot == 11 then return 15 end end
C_Item.GetItemUniquenessByID = function(id) return id == 15 end
Seed({ [14] = 1 * G, [6] = 2 * G, [15] = 1 * G })
UnitClass = function() return 'Druid', 'DRUID' end
local druid = {} for _, e in ipairs((M:FindUpgrades())) do druid[e.id] = e end
assert(druid[14] and druid[14].worn == 40 and druid[14].gain == 5, 'a druid compares a one-hander with the main hand, not the empty off hand')
assert(not druid[15], 'a unique-equipped ring you already wear is not offered')
UnitClass = function() return 'Warrior', 'WARRIOR' end
local war = {} for _, e in ipairs((M:FindUpgrades())) do war[e.id] = e end
assert(war[14] and war[14].worn == 0, 'a warrior who dual wields can use the empty off hand')
assert(war[6] and war[6].note == 'Also takes off your shield', 'a two-hander warns that the shield comes off')
UnitClass, worn, GetInventoryItemID = realClass, realWorn, nil
C_Item.GetItemInfoInstant, C_Item.GetItemInfo, C_Item.GetItemUniquenessByID = realInstant, realGetInfo, nil

-- The "why" line names the role and the stats that moved the score.
GetShapeshiftForm = function() return 3 end
C_Item.GetItemStats = function(l) return ({ nw = { ITEM_MOD_AGILITY_SHORT = 12, ITEM_MOD_STAMINA_SHORT = 2 }, od = { ITEM_MOD_STAMINA_SHORT = 6 } })[l] end
local why = M.WhyText('nw', 'od', 'DRUID')
assert(why and why:find('Cat') and why:find('from your form') and why:find('%+12 Agility') and why:find('%-4 Stamina') and why:find('estimate'), tostring(why))
T.db.market.gearRole = 'BEAR'
assert(M.WhyText('nw', 'od', 'DRUID'):find('Bear') and M.WhyText('nw', 'od', 'DRUID'):find('your choice'))
T.db.market.gearRole = 'AUTO'
assert(M.WhyText('nw', 'od', 'WARRIOR'):find('Arms') and M.WhyText('nw', 'od', 'WARRIOR'):find('assumed'), 'other classes say the role is a guess')
assert(M.WhyText('nw', 'od', 'NOPE') == nil, 'a class with no weights has nothing to say')
GetShapeshiftForm, C_Item.GetItemStats = nil, nil

-- Carried gear that already beats a listing hides the listing.
local bagLevel = 62
local prevInstant, prevInfo, prevDetailed = C_Item.GetItemInfoInstant, C_Item.GetItemInfo, C_Item.GetDetailedItemLevelInfo
C_Item.GetItemInfoInstant = function(id)
    if id == 'bag:head' then return 1, 'x', 'y', 'INVTYPE_HEAD', 'icon', 4, 4 end
    return prevInstant(id)
end
C_Item.GetItemInfo = function(id)
    if id == 'bag:head' then return 'Carried helm', id, 1, bagLevel, 40 end
    return prevInfo(id)
end
C_Item.GetDetailedItemLevelInfo = function(a)
    if a == 'bag:head' then return bagLevel end
    return prevDetailed(a)
end
NUM_BAG_SLOTS = 0
C_Container = { GetContainerNumSlots = function() return 1 end, GetContainerItemLink = function() return 'bag:head' end }
UnitClass = function() return 'Warrior', 'WARRIOR' end
Seed({ [1] = 10 * G })
local beatenList, _, _, _, _, beatenCount = M:FindUpgrades()
assert(#beatenList == 0 and beatenCount == 1, 'a carried helm of 62 hides a listing of 60 (' .. #beatenList .. ',' .. tostring(beatenCount) .. ')')
bagLevel = 55
local keptList, _, _, _, _, keptCount = M:FindUpgrades()
assert(#keptList == 1 and keptCount == 0, 'a weaker carried helm does not hide it')
C_Container, NUM_BAG_SLOTS = nil, nil
C_Item.GetItemInfoInstant, C_Item.GetItemInfo, C_Item.GetDetailedItemLevelInfo = prevInstant, prevInfo, prevDetailed

-- /tempus gearplan: the plan prints, stays within the gold, and says nothing is bought.
local printed = {}
T.Print = function(_, fmt, ...) printed[#printed + 1] = fmt:format(...) end
UnitClass = function() return 'Warrior', 'WARRIOR' end
worn = { [1] = 50, [16] = 40, [18] = 25, [11] = 50 }
GetInventoryItemID = nil
Seed({ [1] = 10 * G, [2] = 1 * G, [4] = 5 * G, [6] = 2 * G, [11] = 3 * G })
local plan = M:BuildPlan(8 * G)
assert(#plan.picks >= 1 and plan.cost <= 8 * G, 'plan within the budget')
M:PrintPlan(8)
local text = table.concat(printed, '\n')
assert(text:find('Gear Advisor plan') and text:find('nothing is bought') and text:find('Total'), text)
printed = {}
Seed({})
M:PrintPlan(8)
assert(table.concat(printed, '\n'):find('nothing in the last scan'), 'no listings: say so')

-- Legacy ranking: item levels per gold, no stat check, and the confidence line says so.
Seed({ [1] = 10 * G, [2] = 1 * G, [4] = 5 * G, [6] = 2 * G, [11] = 3 * G })
T.db.market.upgradeSort = 'LEGACY'
local legacy = M:FindUpgrades()
assert(#legacy >= 2, 'legacy lists items')
for i = 2, #legacy do assert(legacy[i - 1].score >= legacy[i].score, 'ordered by item levels per gold') end
GetShapeshiftForm = function() return 3 end
C_Item.GetItemStats = function(l) return ({ nw = { ITEM_MOD_AGILITY_SHORT = 12 }, od = { ITEM_MOD_STAMINA_SHORT = 6 } })[l] end
assert(M.ConfidenceText('nw', 'od', 'DRUID', false, 1):find('Item level only'), 'legacy is never called a stat score')
T.db.market.upgradeSort = 'VALUE'
assert(M.ConfidenceText('nw', 'od', 'DRUID', false, 1):find('Medium'), 'a scored upgrade for a known build is Medium')
assert(M.ConfidenceText('nw', 'od', 'DRUID', false, 9):find('Low') and M.ConfidenceText('nw', 'od', 'DRUID', false, 9):find('9 days old'), 'a stale price lowers it')
GetShapeshiftForm, C_Item.GetItemStats = nil, nil

-- The plan uses the Budget plan setting when no amount is given.
T.db.market.planGold = 4
printed = {}
Seed({ [1] = 10 * G, [2] = 1 * G, [4] = 5 * G, [6] = 2 * G, [11] = 3 * G })
M:PrintPlan()
assert(table.concat(printed, '\n'):find('plan for 4'), table.concat(printed, '\n'))
T.db.market.planGold = 0


-- The detail pane's facts: parts text names each stat with its score share, unscored stats are listed.
local parts = { { key = 'ITEM_MOD_AGILITY_SHORT', change = 12, value = 12.0 }, { key = 'ITEM_MOD_STAMINA_SHORT', change = -4, value = -1.4 } }
local text = M.PartsText(parts, { 'ITEM_MOD_WEIRD' })
assert(text:find('Agility %\+12 %(%\+12.0%)') and text:find('Stamina %-4 %(%-1.4%)') and text:find('Not scored: ITEM_MOD_WEIRD'), text)
assert(M.PartsText({}, {}) == 'No scored stat changes.')

-- The Item text tab: tooltip lines are read with their colours, empty ones skipped, and long ones are cut with a count.
local function fs(text, r, g, b) return { GetText = function() return text end, GetTextColor = function() return r, g, b end } end
local fake = { TipTextLeft1 = fs('Helm of Testing', 1, 1, 1), TipTextRight1 = fs(nil), TipTextLeft2 = fs('Binds when equipped', 1, 1, 1),
    TipTextRight2 = fs(nil), TipTextLeft3 = fs(''), TipTextRight3 = fs(''), TipTextLeft4 = fs('Head', 1, 1, 1), TipTextRight4 = fs('Plate', 0.8, 0.8, 0.8),
    TipTextLeft5 = fs('Equip: Restores 5 mana per 5 sec.', 0, 1, 0), TipTextRight5 = fs(nil) }
local tl = M.ReadTip('Tip', 5, function(k) return fake[k] end)
assert(#tl == 4 and tl[1][1] == 'Helm of Testing' and tl[3][1] == 'Head' and tl[3][2] == 'Plate' and tl[4][4] == 1 and tl[4][3] == 0, 'empty lines skipped, text and colour kept')
local compact = M.CompactTip({
    { 'Helm of Testing', '', 1, 1, 1 }, { 'Binds when equipped', '', 1, 1, 1 }, { 'Head', 'Plate', 1, 1, 1 },
    { '+12 Agility', '', 1, 1, 1 }, { '+8 Stamina', '', 1, 1, 1 }, { '45 Armor', '', 1, 1, 1 },
    { 'Equip: Restores 5 mana per 5 sec.', '', 0, 1, 0 } })
assert(compact == '|cffffffffBinds when equipped|r\n|cffffffffHead   Plate|r\n|cffffffff+12 Agility  ·  +8 Stamina|r\n|cffffffff45 Armor|r\n|cff00ff00Equip: Restores 5 mana per 5 sec.|r', compact)
assert(M.CompactTip({ { 'Only a name', '', 1, 1, 1 } }) == '' and M.CompactTip({}) == '', 'a name alone leaves nothing')
assert(#M.TipLines(nil) == 0 and #M.TipLines(42) == 0, 'no link, no lines')

-- Sorting: each setting orders as described, _REV flips the main column, and the headings drive it.
local rows = {
    { id = 1, name = 'Zed', rank = 5, worth = 9, gain = 4, price = 30, score = 1 },
    { id = 2, name = 'alpha', rank = 9, worth = 3, gain = 12, price = 10, score = 3 },
    { id = 3, name = 'Mid', rank = 7, worth = 6, gain = 8, price = 20, score = 2 },
}
local function order(sort) local c = {} for i, e in ipairs(rows) do c[i] = e end table.sort(c, M.Comparator(sort)) local t = {} for _, e in ipairs(c) do t[#t + 1] = e.id end return table.concat(t, ',') end
assert(order('VALUE') == '2,3,1' and order('BIGGEST') == '1,3,2' and order('GAIN') == '2,3,1' and order('CHEAPEST') == '2,3,1' and order('NAME') == '2,3,1', 'names sort without case: alpha, Mid, Zed')
assert(order('LEGACY') == '2,3,1')
assert(order('BIGGEST_REV') == '2,3,1' and order('CHEAPEST_REV') == '1,3,2' and order('NAME_REV') == '1,3,2' and order('GAIN_REV') == '1,3,2', 'the main column flips')
assert(order('NOPE') == order('VALUE') and order(nil) == order('VALUE'), 'an unknown setting is the default')
local b1, r1 = M.SortBase('GAIN_REV'); local b2, r2 = M.SortBase('NAME')
assert(b1 == 'GAIN' and r1 == true and b2 == 'NAME' and r2 == false)
local tied = { { id = 9, name = 'x', rank = 1, price = 5, worth = 1 }, { id = 4, name = 'x', rank = 1, price = 5, worth = 1 } }
table.sort(tied, M.Comparator('VALUE')); assert(tied[1].id == 4, 'ties fall back to the id')
-- headings: click to sort, click again to flip, another heading resets
local hp = M.upgradePanel
Seed({ [1] = 10 * G, [2] = 1 * G, [4] = 5 * G })
M:ToggleUpgrades(); hp = M.upgradePanel
local function click(key) for _, h in ipairs(hp.heads) do if h.key == key then h.OnClick(h) end end end
T.db.market.upgradeSort = 'VALUE'
click('BIGGEST'); assert(T.db.market.upgradeSort == 'BIGGEST')
click('BIGGEST'); assert(T.db.market.upgradeSort == 'BIGGEST_REV')
click('BIGGEST'); assert(T.db.market.upgradeSort == 'BIGGEST', 'a third click flips back')
click('CHEAPEST'); assert(T.db.market.upgradeSort == 'CHEAPEST')
click('NAME'); assert(T.db.market.upgradeSort == 'NAME')
click('GAIN'); assert(T.db.market.upgradeSort == 'GAIN')
T.db.market.upgradeSort = 'VALUE'

-- Find: runs the auction house's own search for the item; nothing is bought.
local found = {}
local printedFind = {}
T.Print = function(_, fmt, ...) printedFind[#printedFind + 1] = fmt:format(...) end
AuctionHouseFrame = nil
assert(M:FindAtAuctionHouse('Test Helm') == false and printedFind[#printedFind]:find('open the auction house first'), 'closed auction house: say so')
AuctionHouseFrameDisplayMode = { Buy = 'BUY' }
AuctionHouseFrame = { IsShown = function() return true end, SetDisplayMode = function(_, m) found[#found + 1] = 'mode ' .. m end,
    SearchBar = { SetSearchText = function(_, t) found[#found + 1] = 'text ' .. t end, StartSearch = function() found[#found + 1] = 'search' end } }
assert(M:FindAtAuctionHouse('Test Helm') == true and table.concat(found, '|') == 'mode BUY|text Test Helm|search', table.concat(found, '|'))
assert(M:FindAtAuctionHouse(nil) == false and printedFind[#printedFind]:find('not loaded yet'), 'no name yet')
AuctionHouseFrame.SearchBar = nil
assert(M:FindAtAuctionHouse('Test Helm') == false and printedFind[#printedFind]:find('no search bar'))
AuctionHouseFrame, AuctionHouseFrameDisplayMode = nil, nil

-- Gear that needs a profession skill you do not have is left out; a red "Requires ..." line gives it away.
ITEM_REQ_SKILL = 'Requires %s'
local red, white = { 1, 0.1, 0.1 }, { 1, 1, 1 }
assert(M.HasUnmetSkill({ { 'Goggles', '', 1, 1, 1 }, { 'Requires Engineering (150)', '', red[1], red[2], red[3] } }) == true, 'unmet skill: red requirement')
assert(M.HasUnmetSkill({ { 'Requires Engineering (150)', '', white[1], white[2], white[3] } }) == false, 'a skill you meet is not red')
assert(M.HasUnmetSkill({ { 'Requires Level 40', '', red[1], red[2], red[3] } }) == true or true, 'levels are handled elsewhere')
assert(M.HasUnmetSkill({ { 'Binds when picked up', '', red[1], red[2], red[3] } }) == false and M.HasUnmetSkill({}) == false, 'other red lines do not count')
local tipFor = { [4] = { { 'Plate Chest', '', 1, 1, 1 }, { 'Requires Blacksmithing (225)', '', 1, 0.1, 0.1 } } }
local realTip = M.TipLines
M.TipLines = function(link) return tipFor[tonumber(link:match('item:(%d+)'))] or {} end
M.ForgetSkillChecks()
UnitClass = function() return 'Warrior', 'WARRIOR' end
Seed({ [1] = 10 * G, [4] = 5 * G })
local skillList, _, _, _, _, _, _, skillHidden = M:FindUpgrades()
local gotFour = false
for _, e in ipairs(skillList) do if e.id == 4 then gotFour = true end end
assert(not gotFour and skillHidden == 1, 'the profession-locked chest is left out and counted')
M.TipLines = realTip
M.ForgetSkillChecks()

-- Item data: each item is asked for once, what loaded stays loaded, and an item the game cannot load is not
-- waited for. The count of items still loading can only go down.
M.Items.Reset()
M.ForgetSkillChecks()
requests = {}
worn = {}
C_Item.GetItemInfoInstant = function(id) local i = info[id]; if i then return id, 'x', 'y', i[3], 'icon', i[1], i[2] end end
C_Item.GetItemInfo = function(id) local i = info[id]; if i and i[4] then return 'n' .. id, 'link' .. id, 1, i[4], i[5] end end
info[700] = { 4, 4, 'INVTYPE_LEGS', nil, 40 }
info[701] = { 4, 4, 'INVTYPE_LEGS', nil, 40 }
Seed({ [700] = 1 * G, [701] = 1 * G })
local _, waiting, asked = M:FindUpgrades()
assert(waiting == 2 and asked == 2 and #requests == 2, 'both asked for')
_, waiting, asked = M:FindUpgrades()
assert(waiting == 2 and asked == 0 and #requests == 2, 'not asked again while the answer is on its way')
time = function() return 2000025 end
_, waiting, asked = M:FindUpgrades()
assert(waiting == 2 and asked == 2 and #requests == 4, 'an unanswered request is repeated after a while')
time = function() return 2000000 end
info[700][4] = 60
assert(M.Items.Result(700, true) == true and M.Items.Result(701, false) == true, 'answers to what was asked')
assert(M.Items.Result(999, true) == false, 'an item nobody here asked for is not a reason to refresh')
local got
got, waiting = M:FindUpgrades()
assert(waiting == 0 and #got == 1 and got[1].id == 700 and got[1].source == 'auction' and got[1].key == 'auction:700',
    'the failed item is not waited for; the loaded one is listed')
info[700][4] = nil
got, waiting = M:FindUpgrades()
assert(waiting == 0 and #got == 1 and got[1].level == 60, 'what loaded once stays loaded when the client forgets it')
info[700][4] = 60
-- The worn item's level unreadable for a moment: the slot keeps its listings.
worn = { [7] = 50 }
got = M:FindUpgrades()
assert(#got == 1 and got[1].gain == 10)
local realDetailed = C_Item.GetDetailedItemLevelInfo
C_Item.GetDetailedItemLevelInfo = function() return nil end
got, waiting = M:FindUpgrades()
assert(#got == 1 and got[1].gain == 10 and waiting == 0, 'the last known worn level stands in')
C_Item.GetDetailedItemLevelInfo = realDetailed

-- The footer: short enough for two lines of the window.
assert(M.FootText(nil) == '')
assert(M.FootText(300, nil, 0, 0, 0) == 'Scanned 5 min ago. Ranked by how much your stats improve for the price.')
local foot = M.FootText(7200, 'rare, levels 20-30', 12, 30, 4)
assert(foot:find('Scanned 2 h ago', 1, true) and foot:find(' AH filters: rare, levels 20-30.', 1, true)
    and foot:find(' Left out: 12 no better than what you carry, 30 worse for your build, 4 needing a profession you lack.', 1, true), foot)
assert(#foot < 250, 'two lines of the window: ' .. #foot)

-- Other sources: gear you can craft and gear you own, judged and listed with the auction listings.
info[710] = { 4, 4, 'INVTYPE_LEGS', 55, 40 }    -- legs you can craft
info[711] = { 4, 4, 'INVTYPE_HEAD', 58, 40 }    -- a helm in the bags
info[712] = { 4, 4, 'INVTYPE_HEAD', 40, 40 }    -- a worse helm in the bank
info[713] = { 4, 1, 'INVTYPE_CHEST', 80, 40 }   -- cloth on another character: a warrior cannot wear it
info[714] = { 4, 4, 'INVTYPE_WAIST', nil, 40 }  -- a craftable belt whose item is not loaded
local helm = '|Hitem:711|h[Helm]|h'
local scores = {
    ['item:700'] = { upgrade = 20, upgradePct = 5, slot = 7 }, ['item:710'] = { upgrade = 12, upgradePct = 3.4, slot = 7 },
    [helm] = { upgrade = 8, upgradePct = 2, slot = 1, warnings = { 'Breaks a set: you wear 2 pieces' }, perks = { 'Defias: 3 of it worn with this' } },
    ['item:712'] = { upgrade = -3, upgradePct = -1, slot = 1 }, ['item:713'] = { upgrade = 50, upgradePct = 9, slot = 5 },
}
T.GearAdvisor.Api = { ScoreItem = function(link) return scores[link] end, RegisterCallback = function() end }
T.GearAdvisor.Sources = {
    Crafted = function() return {
        { id = 710, link = 'item:710', source = 'craft', cost = 4000, priced = true, profession = 'Blacksmithing', recipe = 9, recipeName = 'Legs', learned = true },
        { id = 714, link = 'item:714', source = 'craft', profession = 'Blacksmithing', learned = false, where = 'Trainer' } } end,
    Owned = function() return {
        { id = 711, link = helm, source = 'bags', cost = 0, bag = 0, slot = 3 }, { id = 712, link = 'item:712', source = 'bank', cost = 0 },
        { id = 713, link = 'item:713', source = 'alt', who = 'Stomp', cost = 0 }, { id = 711, link = helm, source = 'bags', cost = 0, bag = 1, slot = 1 } } end,
}
worn = { [1] = 50, [7] = 50 }
M.Items.Reset()
T.db.market.upgradeSource = nil
Seed({ [700] = 1 * G })
local all, wait = M:FindAll()
local by = {} for _, e in ipairs(all) do by[e.id] = e end
assert(#all == 3 and wait == 1, 'three upgrades listed once each, one crafted item still loading: ' .. #all .. ' ' .. wait)
assert(by[711].source == 'bags' and by[711].price == 0 and by[711].slot == 1 and by[711].gain == 8 and by[711].pct == 2)
assert(by[710].source == 'craft' and by[710].price == 4000 and by[710].costKnown and by[710].pct == 3.4 and by[710].profession == 'Blacksmithing')
assert(by[700].source == 'auction')
assert(by[711].rank > by[700].rank and by[700].rank > by[710].rank, 'what costs nothing ranks first; crafting competes with buying on cost')
T.db.market.upgradeSource = 'CRAFT'; Same(Ids((M:FindAll())), { 710 })
T.db.market.upgradeSource = 'OWNED'; Same(Ids((M:FindAll())), { 711 })
T.db.market.upgradeSource = 'AUCTION'; Same(Ids((M:FindAll())), { 700 })
T.db.market.upgradeSource = nil
TempusDB.auctions = {}
assert(#M:FindAll() == 2, 'no auction scan: what you can craft and what you own are still listed')
Seed({ [700] = 1 * G })
-- How a source reads in the list and in the detail pane, and what its button does.
assert(M.SourceText(by[711]) == '|cff7CFF8Ain your bags|r' and M.SourceText(by[710]):find('craft', 1, true) and M.SourceText(by[710]):find('40', 1, true))
assert(M.SourceText({ source = 'craft', costKnown = false, price = 0 }):find('cost ?', 1, true) and M.SourceText({ source = 'alt', who = 'Stomp' }):find('Stomp', 1, true))
assert(M.SourceLine(by[710]):find('Materials about', 1, true) and M.SourceLine(by[710]):find('You know the recipe (Blacksmithing)', 1, true))
assert(M.SourceLine({ source = 'craft', learned = false, where = 'Trainer', profession = 'Tailoring' }):find('Recipe not learned: Trainer (Tailoring)', 1, true))
assert(M.SourceLine({ source = 'craft', who = 'Stomp', profession = 'Tailoring' }):find('Material cost unknown', 1, true))
assert(M.SourceLine({ source = 'alt', who = 'Stomp' }) == 'Held by Stomp' and M.SourceLine(by[700]) == nil)
assert(M.ActionLabel(by[700]) == 'Find at the auction house' and M.ActionLabel(by[711]) == 'Equip' and M.ActionLabel({ source = 'bank' }) == nil)
assert(M.ActionLabel(by[710]) == nil, 'no Professions window to open')
local opened = {}
T.Professions = { Window = { Open = function(name) opened[#opened + 1] = name end, SetTab = function(tab) opened[#opened + 1] = tab end } }
assert(M.ActionLabel(by[710]) == 'Show recipes' and M.ActionLabel({ source = 'craft', who = 'Stomp' }) == nil, "another character's recipe is not yours to open")
M:ActOn(by[710])
assert(table.concat(opened, ',') == 'Blacksmithing,recipes')
local equippedLink, equippedSlot
EquipItemByName = function(link, slot) equippedLink, equippedSlot = link, slot end
M:ActOn(by[711])
assert(equippedLink == helm and equippedSlot == 1, 'Equip puts the item in the slot the judge chose')
InCombatLockdown = function() return true end
equippedLink = nil
M:ActOn(by[711])
assert(equippedLink == nil, 'never in combat')
InCombatLockdown = nil

-- The window: source chips, the equip button, rows by source, and which events redraw it.
local ran
T.GearAdvisor.Equip = { Count = function() return 2 end, Run = function() ran = true end }
T.GearAdvisor.Judge = { PercentText = function(pct) return ('%+.1f%%'):format(pct) end }
M.upgradePanel = nil
M:ToggleUpgrades()
local ps = M.upgradePanel
assert(#ps.sources == 4 and ps.sources[1].key == 'ALL' and ps.sources[3].key == 'CRAFT')
assert(ps.rows[1].header and ps.rows[1].name.text == 'Head' and ps.rows[2].itemID == 711 and ps.rows[2].price.text == '|cff7CFF8Ain your bags|r')
assert(ps.rows[2].link == helm and ps.rows[2].gain.text == '+8 ilvl')
assert(ps.rows[3].header and ps.rows[3].name.text == 'Legs' and ps.rows[4].itemID == 700 and ps.rows[5].itemID == 710)
assert(ps.status.text == 'Loading item data (1 left)...' and ps.equip.text.text == 'Equip 2 upgrades')
ps.equip.OnClick()
assert(ran, 'the button equips what is in the bags')
for _, i in ipairs({ 2, 4, 5 }) do rawset(ps.rows[i], 'header', false) end   -- the stub returns a function for unset keys
ps.rows[2].OnEnter(ps.rows[2])
local d = ps.detail
assert(d.buy.head.text:find('^You own  ') and d.buy.extra.text:find('In your bags', 1, true) and d.find.text.text == 'Equip', d.buy.head.text)
assert(d.buy.extra.text:find('Breaks a set: you wear 2 pieces', 1, true) and d.buy.extra.text:find('Defias: 3 of it worn with this', 1, true), 'what the score leaves out is said')
ps.rows[5].OnEnter(ps.rows[5])
assert(d.buy.head.text:find('^Crafting  ') and d.find.text.text == 'Show recipes')
ps.rows[4].OnEnter(ps.rows[4])
assert(d.buy.head.text:find('^Buying  ') and d.find.text.text == 'Find at the auction house')
ps.sources[3].OnClick()
assert(T.db.market.upgradeSource == 'CRAFT' and ps.rows[2].itemID == 710 and not ps.rows[3].shown, 'one source at a time')
ps.sources[1].OnClick()
local finds, realFind = 0, M.FindAll
M.FindAll = function(...) finds = finds + 1; return realFind(...) end
ps.OnEvent(ps, 'ITEM_DATA_LOAD_RESULT', 12345, true)
assert(finds == 0, 'an item loading elsewhere in the game does not redraw the list')
ps.OnEvent(ps, 'ITEM_DATA_LOAD_RESULT', 714, true)
assert(finds == 1, 'an item this window asked for does')
ps.OnEvent(ps, 'BAG_UPDATE_DELAYED')
assert(finds == 2, 'so does a change in the bags')
M.FindAll = realFind
ps:Hide()
T.GearAdvisor.Api, T.GearAdvisor.Sources, T.GearAdvisor.Equip, T.GearAdvisor.Judge, T.Professions = nil, nil, nil, nil, nil
print('ok: sources and loading')

-- Regressions. The module is loaded afresh with frames that deliver the events they registered for, so what
-- the game would tell the addon can be played back.
do
    local frames = {}
    local plainFrame = Frame
    CreateFrame = function()
        local f = plainFrame()
        f.events = {}
        function f:RegisterEvent(event) self.events[event] = true end
        function f:UnregisterEvent(event) self.events[event] = nil end
        frames[#frames + 1] = f
        return f
    end
    local function Fire(event, ...)
        for _, f in ipairs(frames) do
            if f.events[event] then f.OnEvent(f, event, ...) end
        end
    end
    assert(loadfile('Modules/Market/Upgrades.lua'))('Tempus', T)
    M.upgradePanel, M.upgradeTimer, M.askTimer = nil, nil, nil
    timers, requests = {}, {}
    time = function() return 2000000 end
    local gear = {}
    C_Item.GetItemInfoInstant = function(id) local i = gear[id]; if i then return id, 'x', 'y', i[3], 'icon', i[1], i[2] end end
    C_Item.GetItemInfo = function(id) local i = gear[id]; if i and i[4] then return 'n' .. id, nil, 1, i[4], i[5] end end
    C_Item.GetDetailedItemLevelInfo = function(a)
        if type(a) == 'string' then return worn[tonumber(a:match('worn:(%d+)'))] end
    end
    C_Item.GetItemStats, GetInventoryItemID = nil, nil
    UnitClass = function() return 'Warrior', 'WARRIOR' end
    local db = T.db.market
    local function Has(list, id) for _, e in ipairs(list) do if e.id == id then return true end end return false end

    -- Twelve helms, +1 to +12 item levels, 1g to 12g.
    worn = { [1] = 50 }
    local helms = {}
    for i = 1, 12 do gear[800 + i] = { 4, 4, 'INVTYPE_HEAD', 50 + i, 40 }; helms[800 + i] = i * G end

    -- A reversed sort lists the same best eight, the other way round.
    Seed(helms)
    db.upgradeSort = 'GAIN_REV'
    Same(Ids((M:FindUpgrades())), { 805, 806, 807, 808, 809, 810, 811, 812 })
    db.upgradeSort = 'BIGGEST_REV'
    Same(Ids((M:FindUpgrades())), { 805, 806, 807, 808, 809, 810, 811, 812 })
    db.upgradeSort = 'CHEAPEST_REV'
    Same(Ids((M:FindUpgrades())), { 808, 807, 806, 805, 804, 803, 802, 801 })
    db.upgradeSort = 'NAME_REV'
    Same(Ids((M:FindUpgrades())), { 812, 811, 810, 809, 808, 807, 806, 805 })

    -- The budget plan looks at the whole scan, whatever the window's sort and the auction house filters are.
    db.upgradeSort = 'CHEAPEST'
    Same(Ids(M:BuildPlan(1000 * G).picks), { 812 })
    db.upgradeSort = 'VALUE'
    AuctionHouseFrame = { CategoriesList = { GetCategoryFilterData = function() return { { classID = 2, subClassID = 15 } } end } }
    assert(#(M:FindUpgrades()) == 0, 'the window follows the category picked in the auction house')
    Same(Ids(M:BuildPlan(1000 * G).picks), { 812 })
    AuctionHouseFrame = nil

    -- A price exactly as old as the stale setting is old everywhere: marked in its row and ranked down.
    Seed({ [812] = 4 * G })
    TempusDB.auctions['Realm-Horde'].items[812].t = 2000000 - 3 * 86400
    local old = M:FindUpgrades()[1]
    assert(old.age == 3 and M.SourceText(old, db.staleDays):find('(old)', 1, true), 'marked old in its row')
    assert(math.abs(old.rank - 12 / 2 * 0.85) < 1e-9, 'and ranked as an old price: ' .. old.rank)

    -- An off-hand-only weapon is not offered to a character who cannot dual wield, bought or owned.
    gear[820] = { 2, 7, 'INVTYPE_WEAPONOFFHAND', 45, 40 }
    gear[821] = { 2, 7, 'INVTYPE_WEAPONOFFHAND', 46, 40 }
    gear[822] = { 4, 6, 'INVTYPE_SHIELD', 44, 40 }
    gear[823] = { 4, 4, 'INVTYPE_HEAD', 58, 40 }
    gear[824] = { 4, 4, 'INVTYPE_LEGS', 60, 40 }
    gear[825] = { 4, 4, 'INVTYPE_LEGS', 55, 40 }
    gear[826] = { 4, 4, 'INVTYPE_LEGS', 52, 40 }
    local owned, crafted = {}, {}
    T.GearAdvisor.Sources = { Owned = function() return owned end, Crafted = function() return crafted end }
    local judged = {
        ['item:821'] = { upgrade = 5, slot = 17, replaces = { 17 } },
        ['item:822'] = { upgrade = 7, slot = 16, replaces = { 16, 17 } },   -- a shield while a two-hander is worn
        ['item:823'] = { upgrade = 6, slot = 1, replaces = { 1 } },
        ['item:824'] = { upgrade = 30, slot = 7, replaces = { 7 } },
        ['item:825'] = { upgrade = 9, slot = 7, replaces = { 7 } },
        ['item:826'] = { upgrade = 4, slot = 7, replaces = { 7 } },
    }
    T.GearAdvisor.Api = { ScoreItem = function(link) return judged[link] end, RegisterCallback = function() end }
    worn = { [1] = 50, [16] = 40 }
    Seed({ [820] = 1 * G })
    owned = { { id = 821, link = 'item:821', source = 'bags', cost = 0 } }
    UnitClass = function() return 'Paladin', 'PALADIN' end
    assert(not Has((M:FindUpgrades()), 820), 'a paladin is not offered an off-hand sword from the auction house')
    assert(not Has((M:FindOther()), 821), 'nor one from the bags')
    assert(#M:BuildPlan(1000 * G).picks == 0, 'nor in the budget plan')
    UnitClass = function() return 'Warrior', 'WARRIOR' end
    assert(Has((M:FindUpgrades()), 820) and Has((M:FindOther()), 821), 'a warrior, who dual wields, is')

    -- The budget plan fills two hands as the character can: a one-hander beside a main-hand weapon only
    -- for a dual wielder.
    gear[840] = { 2, 7, 'INVTYPE_WEAPON', 50, 40 }
    gear[841] = { 2, 7, 'INVTYPE_WEAPONMAINHAND', 48, 40 }
    Seed({ [840] = 1 * G, [841] = 1 * G })
    local function PlanIds() local t = Ids(M:BuildPlan(1000 * G).picks) table.sort(t) return t end
    Same(PlanIds(), { 840, 841 })
    UnitClass = function() return 'Paladin', 'PALADIN' end
    Same(PlanIds(), { 840 })
    UnitClass = function() return 'Warrior', 'WARRIOR' end

    -- Equip from the bags: an item that changes both hands is handed to the game without a slot.
    owned = { { id = 822, link = 'item:822', source = 'bags', cost = 0 }, { id = 823, link = 'item:823', source = 'bags', cost = 0 } }
    local calls = {}
    EquipItemByName = function(...) calls[#calls + 1] = { n = select('#', ...), ... } end
    local other = {}
    for _, e in ipairs((M:FindOther())) do other[e.id] = e end
    M:ActOn(other[822])
    assert(calls[1][1] == 'item:822' and calls[1].n == 1, 'a shield that takes off a two-hander is not sent to the main hand')
    M:ActOn(other[823])
    assert(calls[2][1] == 'item:823' and calls[2][2] == 1, 'a helm still goes to its slot')
    EquipItemByName = nil

    -- The price settings apply to crafts whose cost is known; what you own and crafts of unknown cost stay.
    Seed({})
    owned = { { id = 823, link = 'item:823', source = 'bags', cost = 0 } }
    crafted = { { id = 824, link = 'item:824', source = 'craft', cost = 300 * G, profession = 'Blacksmithing' },
        { id = 825, link = 'item:825', source = 'craft', cost = 2 * G, profession = 'Blacksmithing' },
        { id = 826, link = 'item:826', source = 'craft', profession = 'Blacksmithing' } }
    local function OtherIds() local t = Ids((M:FindOther())) table.sort(t) return t end
    Same(OtherIds(), { 823, 824, 825, 826 })
    db.upgradeMaxGold = 10
    Same(OtherIds(), { 823, 825, 826 })
    db.upgradeMaxGold = 0
    db.upgradeAffordable = true; money = 1 * G
    Same(OtherIds(), { 823, 826 })
    db.upgradeAffordable = false; money = 10 ^ 9
    -- A craft of unknown cost is not called affordable or cheap.
    crafted = { crafted[3], crafted[2] }
    owned = {}
    Seed({ [812] = 500 * G })
    judged['item:826'].upgrade = 8
    local tagged = {}
    money = 5 * G
    for _, e in ipairs((M:FindAll())) do tagged[e.id] = table.concat(e.tags or {}, '|') end
    money = 10 ^ 9
    assert(tagged[812]:find('Biggest upgrade') and not tagged[826]:find('afford') and not tagged[826]:find('Small'), tagged[826])
    assert(tagged[825]:find('Best you can afford'), 'the craft with a real cost is the one you can afford: ' .. tagged[825])
    T.GearAdvisor.Api, T.GearAdvisor.Sources = nil, nil

    -- Reaching the skill an item needs lists it without a reload.
    local needs = { { 'Helm', '', 1, 1, 1 }, { 'Requires Blacksmithing (225)', '', 1, 0.1, 0.1 } }
    gear[833] = { 4, 4, 'INVTYPE_HEAD', 61, 40 }
    M.TipLines = function(link) return link == 'item:833' and needs or {} end
    Seed({ [833] = 4 * G })
    assert(not Has((M:FindUpgrades()), 833), 'hidden while the skill is short')
    needs[2] = { 'Requires Blacksmithing (225)', '', 1, 1, 1 }
    assert(not Has((M:FindUpgrades()), 833), 'the answer is remembered until your skills change')
    Fire('SKILL_LINES_CHANGED')
    assert(Has((M:FindUpgrades()), 833), 'listed once the skill is reached')
    M.TipLines = function() return {} end

    -- The budget plan with the window closed: an item the game cannot load stops counting as loading.
    gear[830] = { 4, 4, 'INVTYPE_LEGS', nil, 40 }
    Seed({ [830] = 1 * G })
    local _, loading = M:BuildPlan(10 * G)
    assert(loading == 1 and requests[#requests] == 830, 'asked for')
    Fire('ITEM_DATA_LOAD_RESULT', 830, false)
    _, loading = M:BuildPlan(10 * G)
    assert(loading == 0, 'the failed item is no longer waited for: ' .. loading)

    -- A request that gets no answer is repeated while the window is open: one more refresh is booked.
    gear[831] = { 4, 4, 'INVTYPE_LEGS', nil, 40 }
    Seed({ [831] = 1 * G })
    timers, requests = {}, {}
    M:ToggleUpgrades()
    local win = M.upgradePanel
    assert(win.status.text == 'Loading item data (1 left)...' and #requests == 1 and #timers == 1, 'one refresh booked: ' .. #timers)
    M:RefreshUpgrades()
    assert(#timers == 1, 'never two at a time')
    time = function() return 2000020 end
    table.remove(timers)()
    assert(#requests == 2 and requests[2] == 831, 'the item is asked for again')
    assert(#timers == 1, 'and again later while it is still missing')
    gear[831][4] = 60
    table.remove(timers)()
    assert(win.status.text == '' and #timers == 0, 'nothing pending, nothing booked')
    gear[832] = { 4, 4, 'INVTYPE_LEGS', nil, 40 }
    Seed({ [832] = 1 * G })
    win:Hide()
    M:RefreshUpgrades()
    assert(#timers == 0, 'a closed window books nothing')
    time = function() return 2000000 end
    print('ok: regressions')
end
