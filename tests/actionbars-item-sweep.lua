-- Action bars: an item whose slot reports no cooldown (the Hearthstone) gets a sweep drawn by Tempus, from the
-- item's own cooldown, and greys like a spell.
local function stub()
    return setmetatable({}, { __index = function(_, k) if type(k) == "string" and k:match("^%u") then return function() end end end })
end
local created = {}
CreateFrame = function(kind, _, parent, template)
    local f = stub()
    f.kind, f.parent, f.template, f.scripts = kind, parent, template, {}
    f.SetCooldown = function(self, start, duration) self.start, self.duration, self.sets = start, duration, (self.sets or 0) + 1 end
    f.Clear = function(self) self.start, self.duration, self.clears = nil, nil, (self.clears or 0) + 1 end
    f.HookScript = function(self, name, fn) self.scripts[name] = fn end
    f.SetHideCountdownNumbers = function(self, hide) self.hideNumbers = hide end
    f.SetSwipeColor = function(self, _, _, _, a) self.swipe = a end
    created[#created + 1] = f
    return f
end
UIParent = stub()
local now = 100
function GetTime() return now end
local T = { accent = { 0, 0.7, 1 }, db = { theme = "MODERN" }, issecret = function() return false end,
    NewModule = function() end, RegisterPage = function() end, Wrap = function(_, _, fn) return fn end }
function T.Num(v) return type(v) == "number" and v == v end
assert(loadfile("Core/Style.lua"))("Tempus", T)
assert(loadfile("Modules/ActionBars/ActionBars.lua"))("Tempus", T)
local AB = T.ActionBars
AB.db = { greyOnCooldown = true, swipeAlpha = 0.6 }

-- Slot 5 holds the Hearthstone: the slot reports no cooldown, the item reports its own.
local slotCooldown = { startTime = 0, duration = 0, isActive = false, isOnGCD = false }
C_ActionBar = { GetActionCooldown = function() return slotCooldown end }
local action = { "item", 6948 }
function GetActionInfo() return action[1], action[2] end
local item = { 0, 0 }
C_Item = { GetItemCooldown = function(id) assert(id == 6948); return item[1], item[2], 1 end }
local numbers = true
C_CVar = { GetCVarBool = function(name) assert(name == "countdownForCooldowns"); return numbers end }

local grey
local icon = { SetDesaturated = function(_, on) grey = on end }
local blizzardSweep = { GetFrameLevel = function() return 7 end }
local b = stub()
b.action, b.tempusIcon, b.cooldown = 5, icon, blizzardSweep

-- Ready: no sweep frame is even made.
created = {}
AB:GreyButton(b)
assert(#created == 0 and b.tempusItemCd == nil and grey == false, "nothing to draw while the item is ready")

-- Used: the item's cooldown is drawn on a frame of Tempus's own, and the icon greys.
item = { 90, 3600 }
AB:GreyButton(b)
local cd = b.tempusItemCd
assert(cd and cd.kind == "Cooldown" and cd.parent == b and cd.template == "CooldownFrameTemplate", "a cooldown frame on the button")
assert(cd.start == 90 and cd.duration == 3600 and cd.sets == 1 and grey == true, "the item's own cooldown, greyed like a spell")
assert(cd.swipe == 0.6 and cd.hideNumbers == false, "the bar's swipe, the game's countdown setting")
-- The button updates constantly; the same cooldown is not set again.
AB:GreyButton(b); AB:GreyButton(b)
assert(cd.sets == 1 and #created == 1, "one frame, one SetCooldown per cooldown")
-- A different cooldown (used again) is.
item = { 95, 3600 }
AB:GreyButton(b)
assert(cd.sets == 2 and cd.start == 95)

-- Only the global cooldown: no sweep, no grey.
item = { 99.5, 1.5 }
AB:GreyButton(b)
assert(cd.start == nil and cd.clears == 1 and grey == false, "the global cooldown is the button's business")
AB:GreyButton(b)
assert(cd.clears == 1, "cleared once")

-- Over: the sweep ending re-evaluates the button, which un-greys it.
item = { 90, 3600 }
AB:GreyButton(b)
assert(grey == true and cd.start == 90)
now = 3700
item = { 0, 0 }
cd.scripts.OnCooldownDone()
assert(grey == false and cd.start == nil)
now = 100

-- The slot reports its own cooldown (a spell, or an item the game handles): Blizzard draws it, Tempus adds nothing.
item = { 90, 3600 }
slotCooldown = { startTime = 90, duration = 30, isActive = true, isOnGCD = false }
AB:GreyButton(b)
assert(cd.start == nil and grey == true, "no second sweep over Blizzard's")
slotCooldown = { startTime = 0, duration = 0, isActive = false, isOnGCD = false }

-- A spell in the slot is never asked for an item cooldown.
action = { "spell", 6948 }
AB:GreyButton(b)
assert(cd.start == nil and grey == false)
action = { "item", 6948 }

-- Grey switched off: the sweep still shows, the icon stays plain.
AB.db.greyOnCooldown = false
AB:GreyButton(b)
assert(cd.start == 90 and grey == false, "the sweep does not depend on the grey option")
AB.db.greyOnCooldown = true

-- Countdown numbers off in the game: off here too.
numbers = false
item = { 96, 3600 }
AB:GreyButton(b)
assert(cd.hideNumbers == true)

-- In combat the slot's cooldown cannot be read. Blizzard's button may be drawing a sweep of its own then, so
-- Tempus leaves its sweep as it is: a running one keeps running...
local unreadable = { isActive = true }
local readable = slotCooldown
slotCooldown = unreadable
local sets, clears = cd.sets, cd.clears
AB:GreyButton(b)
assert(cd.start == 96 and cd.sets == sets and cd.clears == clears and grey == true,
    "a sweep already running does not vanish when combat starts")
-- ...it still clears when the item is ready again...
item = { 0, 0 }
AB:GreyButton(b)
assert(cd.start == nil and grey == false, "ready is ready, readable slot or not")
-- ...and none is started over what the button may be showing; the icon still greys.
item = { 96, 3600 }
sets = cd.sets
AB:GreyButton(b)
assert(cd.start == nil and cd.sets == sets and grey == true, "no sweep started while the slot cannot be read")
-- Out of combat the slot says "no cooldown" again and the sweep is drawn.
slotCooldown = readable
AB:GreyButton(b)
assert(cd.start == 96 and cd.sets == sets + 1)

-- The item cannot be asked: nothing is drawn, nothing breaks.
C_Item.GetItemCooldown = function() error("no such item") end
AB:GreyButton(b)
assert(cd.start == nil and grey == false)
print("PASS: action bar item sweep")
