-- Buying a bank tab in Blizzard's window: the Tempus bank window comes back with the new tab, and also when
-- the Blizzard window is closed by hand. Run: lua5.1 tests/bags-bank-manage.lua
local T = { Bags = {}, db = { bags = { trackChars = false } }, NewModule = function() end,
    CharacterKey = function() return "Tester - Realm" end, Print = function() end,
    Num = function(v) return type(v) == "number" end, Str = function(v) return type(v) == "string" end }
local timers = {}
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
function CreateFrame() return { RegisterEvent = function() end, SetScript = function() end } end
StaticPopupDialogs = {}
TempusDB = {}
assert(loadfile("Modules/Bags/Bags.lua"))("Tempus", T)
assert(loadfile("Modules/Bags/Inventory.lua"))("Tempus", T)
assert(loadfile("Modules/Bags/Client.lua"))("Tempus", T)
local B = T.Bags
B.Inventory = T.Inventory or B.Inventory
B.db = T.db.bags

local hideHook
local bank = { parent = nil, alpha = 1, scale = 1 }
function bank:GetParent() return self.parent end
function bank:SetParent(p) self.parent = p end
function bank:GetAlpha() return self.alpha end
function bank:SetAlpha(a) self.alpha = a end
function bank:GetScale() return self.scale end
function bank:SetScale(v) self.scale = v end
function bank:Show() end
function bank:HookScript(name, fn) assert(name == "OnHide"); hideHook = fn end
local client = B.Client.New({ BankFrame = bank, UIParent = {} })
local boughtTabs, slots = 2, 40
client.BankTabs = function() return { bought = boughtTabs, total = 9, tabs = {}, free = 0 } end
client.Locations = function(_, storage)
    local out = {}
    if storage == "BANK" then for i = 1, slots do out[i] = { storage = "BANK", container = 6, slot = i } end end
    return out
end
client.Read = function() return {} end
B.client = client
B:EnsureEvents()

local windowShown, rendered = false, 0
B.bankWindow = { frame = { Show = function() windowShown = true end, Hide = function() windowShown = false end,
    IsShown = function() return windowShown end } }
B.carriedWindow = { frame = { IsShown = function() return true end, Show = function() end, Hide = function() end } }
B.Render = function() rendered = rendered + 1 end
B.state = "CLAIMED"
B.bankOpen, B.bankStorage = true, "BANK"
windowShown = true

-- "+" on a locked tab: Tempus steps aside and Blizzard's window shows at full size.
B:ShowBankManagement()
assert(not windowShown and client.managingBank and bank.alpha == 1, "Blizzard's window is up")

-- Events that change nothing leave Blizzard's window alone.
B:OnEvent("BANK_TABS_CHANGED")
assert(not windowShown and client.managingBank, "no new tab yet")

-- The purchase goes through: Tempus is back, with Blizzard's window invisible again.
boughtTabs = 3
B:OnEvent("BANK_TABS_CHANGED")
assert(windowShown and not client.managingBank, "the Tempus bank window returns after a purchase")
assert(bank.alpha == 0, "Blizzard's window is hidden again")
assert(B.snapshots.BANK.capacity == 40, "and shows the bank")

-- The new tab's slots may arrive a moment later: any later bank event notices.
B:ShowBankManagement()
windowShown = false
B:OnEvent("BAG_UPDATE_DELAYED")
assert(not windowShown, "nothing new on the first event")
boughtTabs = 4
B:OnEvent("BAG_UPDATE_DELAYED")
assert(windowShown and not client.managingBank, "slots arriving later bring Tempus back")

-- Existing slots are already visible and no further event arrives.
B.bankBagFilter = 6
B:ShowBankManagement()
B:OnEvent("BANK_TABS_CHANGED")
local poll = timers[#timers]
poll()
assert(not windowShown)
boughtTabs, slots = 5, 60
timers[#timers]()
assert(windowShown and B.snapshots.BANK.capacity == 60 and not B.bankBagFilter)
local count = #timers
poll()
assert(#timers == count, "finished purchase stops polling")

-- Closing Blizzard's window by hand (no purchase) also brings Tempus back.
B:ShowBankManagement()
assert(not windowShown)
hideHook()
assert(windowShown and not client.managingBank, "closing Blizzard's window hands the bank back")
hideHook()   -- a stray hide while Tempus has the bank does nothing
assert(windowShown)

-- Walking away: the bank closes, and nothing reopens the window.
B:ShowBankManagement()
B.bankOpen = false
hideHook()
assert(not windowShown and not client.managingBank, "no window without an open bank")

-- A new visit starts clean even if the last one ended mid-management.
B.bankOpen = true
B:ShowBankManagement()
B:OnEvent("BANKFRAME_OPENED")
assert(windowShown and not client.managingBank and bank.alpha == 0, "a new visit resets management")
print("PASS: bank management hands the bank back to Tempus")
