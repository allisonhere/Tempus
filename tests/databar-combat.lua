-- Info bar: every slot carries a secure click overlay, so the bar and its slots are protected. A settings
-- change in combat must not show, hide, move or size them (the game blocks that with an error); the layout
-- waits for combat to end, while the texts update at once.
local combat = false
function InCombatLockdown() return combat end
function GetTime() return 0 end
function GetMoney() return 0 end

local blocked = {}
local function Frame(kind, name)
    local f = { shown = true, attrs = {} }
    -- What the game refuses on a protected frame in combat.
    local function Guard(what) if combat and f.protected then blocked[#blocked + 1] = (name or kind) .. ":" .. what end end
    function f:SetShown(on) Guard("SetShown"); self.shown = on and true or false end
    function f:Show() Guard("Show"); self.shown = true end
    function f:Hide() Guard("Hide"); self.shown = false end
    function f:IsShown() return self.shown end
    function f:SetSize(w, h) Guard("SetSize"); self.width, self.height = w, h end
    function f:SetPoint(...) Guard("SetPoint"); self.point = { ... } end
    function f:ClearAllPoints() Guard("ClearAllPoints") end
    function f:SetAllPoints() end
    function f:SetAttribute(key, value) Guard("SetAttribute"); self.attrs[key] = value end
    function f:CreateFontString()
        local text = {}
        function text:SetText(value) self.value = value end
        function text:SetWidth(w) self.width = w end
        function text:SetPoint() end
        function text:SetWordWrap() end
        return text
    end
    for _, method in ipairs({ "SetFrameStrata", "RegisterForClicks", "SetScript", "HookScript", "RegisterEvent",
        "UnregisterAllEvents" }) do
        f[method] = function() end
    end
    return f
end
function CreateFrame(kind, name, parent, template)
    local f = Frame(kind, name)
    f.parent = parent
    -- A secure template protects its frame, and with it every frame above.
    if template == "SecureActionButtonTemplate" then
        local up = f
        while up do up.protected = true; up = up.parent end
    end
    return f
end
UIParent = Frame("Frame", "UIParent")

function UnitClass() return "Warrior", "WARRIOR" end
local function Region()
    return { SetWidth = function() end, SetPoint = function() end, SetAllPoints = function() end,
        SetShown = function(self, on) self.shown = on end }
end
local module, mover
local queue, order = {}, {}
local T = { accentHex = "ffffff", Num = function(v) return type(v) == "number" end,
    Style = { Tex = Region, Text = function() local t = Region(); t.SetText = function() end; return t end, Backdrop = function() end, ApplyFont = function(text, size) text.size = size end },
    Wrap = function(_, _, fn) return fn end,
    NewModule = function(_, _, def) module = def end }
-- Core's RunOOC: now when out of combat, otherwise once combat ends, one job per key.
function T:RunOOC(fn, key)
    if not InCombatLockdown() then fn() return end
    if not queue[key] then order[#order + 1] = key end
    queue[key] = fn
end
local function LeaveCombat()
    combat = false
    local run = order
    order = {}
    for _, key in ipairs(run) do local fn = queue[key]; queue[key] = nil; fn() end
end
T.Movers = {
    Register = function(_, _, opts) mover = opts end,
    ApplyPoint = function(frame, cfg) frame:ClearAllPoints(); frame:SetPoint(cfg.point[1], UIParent, cfg.point[3], cfg.point[4], cfg.point[5]) end,
}
assert(loadfile("Modules/Minimap/DataBar.lua"))("Tempus", T)
local DB = T.DataBar
DB.texts.one = { label = "One", text = function() return "one" end }
DB.texts.two = { label = "Two", text = function() return "two" end }

T.db = { databar = { enabled = true, width = 400, height = 22, fontSize = 11, count = 4,
    slots = { "one", "one", "one", "one" }, point = { "BOTTOM", "UIParent", "BOTTOM", 0, 10 } } }
module.OnEnable()
local bar, slots = DB.bar, DB.slots
assert(bar.protected and slots[1].protected, "the secure overlays make the bar and its slots protected")
assert(bar.shown and bar.width == 400 and slots[4].shown and slots[4].width == 100 and not slots[5].shown,
    "out of combat the bar is laid out at once")
assert(slots[1].text.value == "one")

-- Settings change in the middle of a fight: fewer, wider slots, another text, a bigger font.
combat = true
T.db.databar.count, T.db.databar.width, T.db.databar.fontSize = 2, 300, 14
T.db.databar.slots[1] = "two"
module.OnSettings()
assert(#blocked == 0, "nothing the game blocks in combat: " .. table.concat(blocked, ", "))
assert(slots[1].text.value == "two" and slots[1].text.size == 14, "text and font change at once")
assert(bar.width == 400 and slots[4].shown and slots[1].width == 100, "the layout is left alone for now")
-- A second change in the same fight replaces the first; only the last one is laid out.
T.db.databar.width = 320
module.OnSettings()
assert(#order == 1, "one queued layout, not one per change")

LeaveCombat()
assert(#blocked == 0)
assert(bar.width == 320 and slots[1].width == 160 and slots[2].shown and not slots[3].shown and not slots[4].shown,
    "once combat ends the bar takes its new layout")

-- Switching the bar off in combat hides it afterwards, not during.
combat = true
T.db.databar.enabled = false
module.OnSettings()
assert(#blocked == 0 and bar.shown, "still shown while fighting")
LeaveCombat()
assert(not bar.shown, "hidden once combat ends")

-- Edit mode holds back dragging a protected frame in combat.
assert(mover.secure == true, "the mover knows the bar is protected")
print("PASS: info bar layout waits for combat to end")
