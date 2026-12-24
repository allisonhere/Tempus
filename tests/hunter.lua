-- Hunter bars and reminders: which spells are found, how the rows are laid out and wired to the secure
-- handlers, and when the ammo and pet reminders fire. Run: lua5.1 tests/hunter.lua
local function Widget()
    local w = { attrs = {}, points = {}, shown = true, scripts = {}, hooks = {} }
    return setmetatable(w, { __index = function(_, key)
        if key == "SetAttribute" then return function(self, k, v) self.attrs[k] = v end end
        if key == "GetAttribute" then return function(self, k) return self.attrs[k] end end
        if key == "SetFrameRef" then return function(self, k, frame) self.attrs["ref-" .. k] = frame end end
        if key == "SetSize" then return function(self, x, y) self.width, self.height = x, y end end
        if key == "SetPoint" then return function(self, point, rel, relPoint, x, y) self.points[#self.points + 1] = { point, rel, relPoint, x, y } end end
        if key == "ClearAllPoints" then return function(self) self.points = {} end end
        if key == "Show" then return function(self) self.shown = true end end
        if key == "Hide" then return function(self) self.shown = false end end
        if key == "SetShown" then return function(self, v) self.shown = not not v end end
        if key == "IsShown" then return function(self) return self.shown end end
        if key == "SetScript" then return function(self, name, fn) self.scripts[name] = fn end end
        if key == "HookScript" then return function(self, name, fn) self.hooks[name] = fn end end
        if key == "SetTexture" then return function(self, t) self.texture = t end end
        if key == "CreateTexture" or key == "CreateFontString" then return function() return Widget() end end
        return function() end
    end })
end

local registered, wrapped, events = {}, {}, {}
CreateFrame = function() local w = Widget(); events[#events + 1] = w; return w end
UIParent = Widget()
GameTooltip = Widget()
function SecureHandlerWrapScript(frame, script, header, before, after) wrapped[#wrapped + 1] = { frame, script, header, before, after } end
local combat, queued = false, {}
InCombatLockdown = function() return combat end
UnitClass = function() return "Hunter", "HUNTER" end
GetLocale = function() return "enUS" end

local T
T = {
    Num = function(n) return type(n) == "number" end,
    Readable = function(v) return v ~= nil end,
    CopyTable = function(t) return t end,
    RunOOC = function(_, fn, key) queued[key] = fn end,
    Print = function() end,
    NewModule = function(_, key, def) T.module = def end,
    Style = { WHITE = "white", Backdrop = function() end, Tex = function(parent) return parent:CreateTexture() end, Accent = function(o) return o end },
    Movers = { ApplyPoint = function(frame, cfg) frame.placed = cfg.point end, Register = function(_, frame, opts) registered[frame] = opts end },
    UI = {},
}
local toasts = {}
T.Toast = function(_, icon, text) toasts[#toasts + 1] = { icon = icon, text = text } end
function T:Wrap(_, fn) return fn end
for _, file in ipairs({ "Spells", "Comforts", "Bars", "Hunter" }) do assert(loadfile("Modules/Hunter/" .. file .. ".lua"))("Tempus", T) end
local H = T.Hunter

-- Which spells are found: the ones you know, in the group's order, at the highest rank listed.
local function Book(names)
    local book = {}
    for i, name in ipairs(names) do book[name] = { id = 1000 + i, icon = "icon" .. i } end
    return book
end
local entries = H.Entries("traps", Book({ "Explosive Trap", "Freezing Trap", "Track Beasts" }), false)
assert(#entries == 2 and entries[1].name == "Freezing Trap" and entries[2].name == "Explosive Trap", "traps only, group order")
assert(#H.Entries("traps", {}, false) == 0, "a hunter who knows none gets none")
local tracking = H.Entries("tracking", Book({ "Track Undead", "Find Herbs", "Track Beasts", "Freezing Trap" }), false)
assert(#tracking == 2 and tracking[1].name == "Track Beasts" and tracking[2].name == "Track Undead", "Find spells are left out until asked for")
tracking = H.Entries("tracking", Book({ "Track Undead", "Find Herbs", "Track Beasts" }), true)
assert(#tracking == 3 and tracking[3].name == "Find Herbs", "and follow the Track spells when asked for")
-- another language: names come from the spell ids
GetLocale = function() return "deDE" end
C_Spell = { GetSpellName = function(id) return ({ [1499] = "Eisfalle" })[id] end }
assert(H.Entries("traps", { Eisfalle = { id = 1, icon = "i" }, ["Freezing Trap"] = { id = 2, icon = "j" } }, false)[1].name == "Eisfalle", "localized name")
assert(#H.Entries("traps", { ["Freezing Trap"] = { id = 2, icon = "j" } }, false) == 0, "an English name is not trusted on another client")
GetLocale, C_Spell = function() return "enUS" end, nil

-- Where the buttons of a row sit.
local x, y = H.Offset("UP", 2, 32, 4); assert(x == 0 and y == 72)
x, y = H.Offset("DOWN", 1, 30, 0); assert(x == 0 and y == -30)
x, y = H.Offset("LEFT", 3, 20, 2); assert(x == -66 and y == 0)
x, y = H.Offset("RIGHT", 1, 32, 4); assert(x == 36 and y == 0)
x, y = H.Offset("nonsense", 1, 32, 4); assert(x == 0 and y == 36, "unknown direction opens up")

-- Reading the spellbook: the current API (off-spec lines and passives skipped, a later rank wins) and the old one.
Enum = { SpellBookSpellBank = { Player = 0 }, SpellBookItemType = { Spell = 1 } }
local items = {
    [1] = { name = "Freezing Trap", spellID = 1499, iconID = 11, itemType = 1 },
    [2] = { name = "Freezing Trap", spellID = 14310, iconID = 11, itemType = 1 },
    [3] = { name = "Track Beasts", spellID = 1494, iconID = 22, itemType = 1, isPassive = true },
    [4] = { name = "Track Hidden", spellID = 19885, iconID = 33, itemType = 1 },
    [5] = { name = "Explosive Trap", spellID = 13813, iconID = 44, itemType = 1 },
}
C_SpellBook = {
    GetNumSpellBookSkillLines = function() return 2 end,
    GetSpellBookSkillLineInfo = function(i) return i == 1 and { itemIndexOffset = 0, numSpellBookItems = 4 } or { itemIndexOffset = 4, numSpellBookItems = 1, offSpecID = 9 } end,
    GetSpellBookItemInfo = function(i) return items[i] end,
}
local book = H.ReadSpellbook()
assert(book["Freezing Trap"].id == 14310 and book["Track Hidden"].icon == 33, "highest rank listed")
assert(book["Track Beasts"] == nil and book["Explosive Trap"] == nil, "passives and other specs are left out")
C_SpellBook = nil
GetNumSpellTabs = function() return 1 end
GetSpellTabInfo = function() return "General", 1, 0, 2 end
BOOKTYPE_SPELL = "spell"
GetSpellBookItemName = function(i) return ({ "Frost Trap", "Track Giants" })[i] end
GetSpellBookItemInfo = function(i) return "SPELL", 500 + i end
GetSpellTexture = function(id) return "tex" .. id end
book = H.ReadSpellbook()
assert(book["Frost Trap"].id == 501 and book["Track Giants"].icon == "tex502", "the old spellbook calls work too")
GetNumSpellTabs, GetSpellTabInfo, GetSpellBookItemName, GetSpellBookItemInfo = nil, nil, nil, nil
assert(next(H.ReadSpellbook()) == nil, "no spellbook API: nothing, no error")

-- Which tracking is on.
C_Minimap = { GetNumTrackingTypes = function() return 3 end,
    GetTrackingInfo = function(i) return { name = ({ "Find Herbs", "Track Beasts", "Track Undead" })[i], texture = i, active = i == 2 } end }
local now = H.ActiveTracking(); assert(now.name == "Track Beasts" and now.icon == 2)
C_Minimap.GetTrackingInfo = function(i) return ({ "A", "B" })[i], i, i == 2 end
C_Minimap.GetNumTrackingTypes = function() return 2 end
now = H.ActiveTracking(); assert(now.name == "B" and now.icon == 2, "list form")
C_Minimap = nil
GetNumTrackingTypes = function() return 1 end
GetTrackingInfo = function() return "Track Hidden", "hidden", true end
now = H.ActiveTracking(); assert(now.name == "Track Hidden", "old API")
GetNumTrackingTypes, GetTrackingInfo = nil, nil
GetTrackingTexture = function() return "tracking-icon" end
now = H.ActiveTracking(); assert(now.icon == "tracking-icon" and now.name == nil, "only the minimap icon")
GetTrackingTexture = nil
assert(H.ActiveTracking() == nil, "unknown")

-- The reminders.
local warn, warned = H.Comforts.AmmoWarning(150, 200, false); assert(warn and warned, "first drop under the limit warns")
warn, warned = H.Comforts.AmmoWarning(120, 200, true); assert(not warn and warned, "not twice")
warn, warned = H.Comforts.AmmoWarning(500, 200, true); assert(not warn and not warned, "restocking resets it")
warn, warned = H.Comforts.AmmoWarning(nil, 200, true); assert(not warn and warned, "unreadable count changes nothing")
local pet = { level = 20, canCall = true, hasPet = false, dead = false, mounted = false, taxi = false, vehicle = false }
assert(H.Comforts.PetMissing(pet), "a hunter without a pet")
for key, value in pairs({ hasPet = true, dead = true, mounted = true, taxi = true, vehicle = true, canCall = false }) do
    local state = {}
    for k, v in pairs(pet) do state[k] = v end
    state[key] = value
    if key == "canCall" then state.canCall = false end
    assert(not H.Comforts.PetMissing(state), key .. " is no reason to remind")
end
pet.level = 9; assert(not H.Comforts.PetMissing(pet), "no pet before level 10")

-- The bars: built from what is known, wired to the handle, rebuilt only out of combat.
local known = Book({ "Freezing Trap", "Explosive Trap", "Track Beasts", "Track Hidden", "Find Herbs" })
H.ReadSpellbook = function() return known end
local db = {
    traps = { enabled = true, direction = "UP", size = 32, spacing = 4, closeOnUse = true, point = { "BOTTOM", "UIParent", "BOTTOM", -270, 42 } },
    tracking = { enabled = true, direction = "RIGHT", size = 30, spacing = 2, closeOnUse = false, finds = true, point = { "BOTTOM", "UIParent", "BOTTOM", -310, 42 } },
    aspects = T.CopyTable(H.defaults.aspects),
    ammoWarning = true, ammoLow = 200, petReminder = true,
}
H.db = db
T.db = { hunter = db }
H:EnableBars()
local traps, trackingBar = H.bars.traps, H.bars.tracking
assert(traps.handle.shown and #traps.children == 2 and traps.handle.attrs.count == 2, "trap row built")
assert(traps.children[1].attrs.type == "spell" and traps.children[1].attrs.spell == "Freezing Trap" and traps.children[2].attrs.spell == "Explosive Trap", "cast by name")
assert(traps.handle.attrs["ref-b1"] == traps.children[1] and traps.handle.attrs["ref-b2"] == traps.children[2], "the handle can reach its buttons")
assert(traps.handle.attrs.closeoncast == true and traps.handle.attrs.closeflyout:find("Hide", 1, true) and traps.handle.attrs._onclick:find("RunAttribute", 1, true))
assert(traps.children[2].points[1][4] == 0 and traps.children[2].points[1][5] == 72, "the second trap is two steps up")
assert(not traps.children[1].shown, "the row starts closed")
assert(#wrapped == 5 and wrapped[1][1] == traps.children[1] and wrapped[1][2] == "OnClick" and wrapped[1][3] == traps.handle, "each spell button is wrapped under the handle")
assert(wrapped[1][4]:find("return nil", 1, true) and wrapped[1][5]:find("closeflyout", 1, true), "a message goes to the after-snippet, which closes the row")
assert(#trackingBar.children == 3 and trackingBar.children[3].attrs.spell == "Find Herbs" and trackingBar.handle.attrs.closeoncast == false, "tracking row, finds included")
assert(trackingBar.children[2].points[1][4] == 64 and trackingBar.children[2].points[1][5] == 0, "opens to the right")
assert(traps.handle.placed == db.traps.point and registered[traps.handle].page == "hunterbars" and registered[traps.handle].enabled(), "movable, with the settings page")
assert(registered[traps.handle].secure, "a protected frame moves only out of combat")
combat = true
traps.handle.placed = false
H:Apply()
assert(traps.handle.placed == false and queued.hunterapply, "settings changed in combat wait for the end of it")
combat = false
queued.hunterapply()
assert(traps.handle.placed == db.traps.point, "and are applied then")

-- A click on a spell remembers it and marks it; the main button shows it.
assert(traps.handle.icon.texture == "icon1" or traps.handle.texture == nil)
traps.children[2].hooks.PostClick(traps.children[2])
assert(db.traps.last == "Explosive Trap", "the last trap is remembered")
-- Tracking: the active spell marks and shows on the main button.
C_Minimap = { GetNumTrackingTypes = function() return 1 end, GetTrackingInfo = function() return { name = "Track Hidden", texture = "x", active = true } end }
H:UpdateBar("tracking")
assert(trackingBar.children[2].mark.shown and not trackingBar.children[1].mark.shown, "the tracking that is on is marked")
C_Minimap = nil

-- Trap cooldown swipes follow the game's cooldown, from the duration object when the client has one.
do
    local swipes, cleared = {}, 0
    local cd = traps.children[1].cd
    cd.SetCooldown = function(_, start, duration) swipes[#swipes + 1] = { start, duration } end
    cd.Clear = function() cleared = cleared + 1 end
    C_Spell = { GetSpellCooldown = function(id) return id == 1001 and { startTime = 100, duration = 15 } or { startTime = 0, duration = 0 } end }
    H:UpdateCooldowns()
    assert(#swipes == 1 and swipes[1][1] == 100 and swipes[1][2] == 15, "a trap on cooldown shows its swipe")
    C_Spell.GetSpellCooldown = function() return { startTime = 0, duration = 0 } end
    H:UpdateCooldowns()
    assert(cleared == 1, "and clears it when it is ready")
    local fed = {}
    cd.SetCooldownFromDurationObject = function(_, d) fed[#fed + 1] = d end
    C_Spell.GetSpellCooldownDuration = function() return "duration-object" end
    H:UpdateCooldowns()
    assert(fed[1] == "duration-object", "the client's own duration object is preferred (the numbers can be hidden in combat)")
    C_Spell = nil
end

-- Learn Aspects after login. The active mark follows buffs cast outside the flyout, too.
local aspects = H.bars.aspects
assert(not aspects.handle.shown)
known["Aspect of the Viper"] = { id = 415423, icon = "viper" }
known["Aspect of the Hawk"] = { id = 14322, icon = "hawk" }
H:BuildBar("aspects")
assert(aspects.handle.shown and aspects.handle.attrs.count == 2 and aspects.handle.attrs.closeoncast)
assert(aspects.children[1].attrs.spell == "Aspect of the Hawk" and aspects.children[2].attrs.spell == "Aspect of the Viper")
assert(aspects.children[2].points[1][5] == 72 and registered[aspects.handle].secure)
local aura = { name = "Aspect of the Viper" }
C_UnitAuras = { GetAuraDataByIndex = function(unit, i, filter)
    assert(unit == "player" and filter == "HELPFUL|PLAYER")
    if i == 1 then return aura end
end }
local function AuraChanged()
    for _, f in ipairs(events) do if f.scripts.OnEvent then f.scripts.OnEvent(f, "UNIT_AURA", "player") end end
end
combat = true
AuraChanged()
assert(aspects.handle.icon.texture == "viper" and aspects.children[2].mark.shown)
aura = nil
AuraChanged()
assert(not aspects.children[2].mark.shown)
C_UnitAuras.GetAuraDataByIndex = function() error("restricted") end
aspects.children[2].hooks.PostClick(aspects.children[2])
assert(aspects.handle.icon.texture == "viper" and not aspects.children[2].mark.shown)
C_UnitAuras, combat = nil, false

-- Rebuilding: out of combat at once, in combat it waits, and the row keeps its open state.
traps.handle.attrs.open = true
known["Immolation Trap"] = { id = 7, icon = "icon7" }
H:BuildBar("traps")
assert(#traps.children == 3 and traps.children[1].attrs.spell == "Immolation Trap" and traps.children[1].shown, "a new trap appears, in an open row")
combat = true
known["Frost Trap"] = { id = 8, icon = "icon8" }
H:BuildBar("traps")
assert(#traps.children == 3 and queued.huntertraps, "in combat the rebuild is queued")
assert(traps.handle.attrs.count == 3, "and the buttons stay as they were")
combat = false
queued.huntertraps()
assert(#traps.children == 4 and traps.handle.attrs.count == 4 and traps.children[3].attrs.spell == "Frost Trap")
-- Spells gone, bar switched off: the main button goes.
db.traps.enabled = false
H:BuildBar("traps")
assert(not traps.handle.shown and traps.handle.attrs.count == 0 and not traps.children[1].shown, "switched off")
db.traps.enabled = true; known = {}
H.ReadSpellbook = function() return known end
H:BuildBar("traps")
assert(not traps.handle.shown, "nothing known, nothing shown")

-- The checks: one toast per drop, a pet reminder once.
local C = H.Comforts
GetInventorySlotInfo = function(name) return name == "AmmoSlot" and 0 or 18 end
GetInventoryItemID = function() return 1 end
T.DataBar = { AmmoParts = function() return { { "Ammo", C.testAmmo } } end }
GetInventoryItemTexture = function() return "ammo-icon" end
C.testAmmo = 150; C:CheckAmmo()
assert(#toasts == 1 and toasts[1].text == "Low on ammo: 150 left" and toasts[1].icon == "ammo-icon")
C.testAmmo = 90; C:CheckAmmo(); assert(#toasts == 1, "once")
C.testAmmo = 400; C:CheckAmmo(); C.testAmmo = 0; C:CheckAmmo()
assert(#toasts == 2 and toasts[2].text == "Out of ammo", "again after a restock")
db.ammoWarning = false; C.testAmmo = 400; C:CheckAmmo(); C.testAmmo = 10; C:CheckAmmo(); assert(#toasts == 2, "switched off")
db.ammoWarning = true
GetInventoryItemID = function() return nil end
C.ammoWarned = nil; C:CheckAmmo(); assert(#toasts == 2, "no ranged weapon, no warning")
UnitLevel = function() return 30 end; UnitExists = function() return false end
UnitIsDeadOrGhost = function() return false end
known = { ["Call Pet"] = { id = 883, icon = "pet-icon" } }; H.ReadSpellbook = function() return known end
C:CheckPet(); assert(#toasts == 3 and toasts[3].text == "No pet out: Call Pet" and toasts[3].icon == "pet-icon")
C:CheckPet(); assert(#toasts == 3, "once")
UnitExists = function() return true end; C:CheckPet()
UnitExists = function() return false end; C:CheckPet(); assert(#toasts == 4, "again after the pet was back")
db.petReminder = false; C.petWarned = false; C:CheckPet(); assert(#toasts == 4, "switched off")

-- The module enables only for hunters.
local enabled = 0
local real = H.EnableBars
H.EnableBars = function() enabled = enabled + 1 end
T.module.OnEnable(); assert(enabled == 1)
UnitClass = function() return "Mage", "MAGE" end
T.module.OnEnable(); assert(enabled == 1, "other classes get nothing")

-- The settings page: hunters get it, with every option reaching a stored setting; other classes get none.
do
    local pages, calls, buttons = {}, { Check = {}, Slider = {}, Dropdown = {} }, {}
    T.RegisterPage = function(_, section, def) pages[#pages + 1] = def end
    T.UI = { W = { Button = function(label, fn) buttons[label] = fn; return label end }, Changed = function() T.changed = true end }
    T.db = { hunter = db }
    H.defaults = { traps = { point = { "BOTTOM", "UIParent", "BOTTOM", -270, 42 } }, tracking = { point = { "BOTTOM", "UIParent", "BOTTOM", -310, 42 } } }
    local page = setmetatable({}, { __index = function(_, name)
        return function(_, cfg, key, label, a, b)
            if calls[name] then calls[name][#calls[name] + 1] = { key = key, label = label } end
            if name == "Dropdown" then assert(a == H.DIRECTIONS, "directions list") end
            if name == "Check" or name == "Slider" or name == "Dropdown" then assert(cfg()[key] ~= nil, "unknown setting " .. tostring(key)) end
            if name == "Add" then assert(type(cfg) == "string") end
        end
    end })
    UnitClass = function() return "Mage", "MAGE" end
    assert(loadfile("Modules/Hunter/Pages.lua"))("Tempus", T)
    assert(#pages == 0, "no page for other classes")
    UnitClass = function() return "Hunter", "HUNTER" end
    assert(loadfile("Modules/Hunter/Pages.lua"))("Tempus", T)
    assert(#pages == 1 and pages[1].key == "hunterbars" and pages[1].section == nil)
    pages[1].build(page)
    assert(#calls.Check == 9 and #calls.Slider == 7 and #calls.Dropdown == 3, #calls.Check .. " " .. #calls.Slider .. " " .. #calls.Dropdown)
    db.traps.point = { "TOP", "UIParent", "TOP", 1, 1 }
    buttons["Reset trap bar position"]()
    assert(db.traps.point[4] == -270 and T.changed, "reset puts the bar back")
end
print("PASS: hunter bars and reminders")
