-- Tempus UI: WoW container compatibility and exclusive bag-frame ownership.
local _, T = ...
local Bags = T.Bags or {}
T.Bags = Bags

local Client = {}
Client.__index = Client
Bags.Client = Client

Client.conflictFamilies = {
    { label = "Bagnon", addons = { "Bagnon", "Bagnon_Bank", "Bagnon_Config", "Bagnon_GuildBank", "BagBrother" } },
    { label = "Baganator", addons = { "Baganator" } },
    { label = "BetterBags", addons = { "BetterBags", "BetterBags_Config" } },
    { label = "AdiBags", addons = { "AdiBags" } },
    { label = "ArkInventory", addons = { "ArkInventory" } },
    { label = "Combuctor", addons = { "Combuctor" } },
    { label = "LiteBag", addons = { "LiteBag" } },
    { label = "OneBag3", addons = { "OneBag3" } },
}

function Client.New(env)
    return setmetatable({ env = env or _G, claimed = false }, Client)
end

local function Call(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a, b, c, d, e, f, g, h, i, j, k, l, m = pcall(fn, ...)
    if ok then return a, b, c, d, e, f, g, h, i, j, k, l, m end
end

local function TryCall(fn, ...)
    if type(fn) ~= "function" then return false end
    return pcall(fn, ...)
end

local function CursorFull(env)
    return type(env.CursorHasItem) == "function" and Call(env.CursorHasItem) and true or false
end

local function ClearHeldCursor(env)
    if CursorFull(env) and type(env.ClearCursor) == "function" then Call(env.ClearCursor) end
end

-- Like Call, for functions with more return values than Call forwards.
local function CallAll(fn, ...)
    if type(fn) ~= "function" then return end
    local out = { pcall(fn, ...) }
    if table.remove(out, 1) then return unpack(out, 1, 20) end
end

function Client:NumBags()
    return self.env.NUM_TOTAL_EQUIPPED_BAG_SLOTS or self.env.NUM_BAG_SLOTS or 4
end

function Client:SlotCount(container)
    local C = self.env.C_Container
    local fn = C and C.GetContainerNumSlots or self.env.GetContainerNumSlots
    local count = Call(fn, container)
    return T.Num(count) and math.max(0, count) or 0
end

-- Free slots in a container (0 when unknown).
function Client:FreeSlots(container)
    local C = self.env.C_Container
    local fn = C and C.GetContainerNumFreeSlots or self.env.GetContainerNumFreeSlots
    local free = Call(fn, container)
    return T.Num(free) and math.max(0, free) or 0
end

function Client:BagFamily(container)
    local C = self.env.C_Container
    local fn = C and C.GetContainerNumFreeSlots or self.env.GetContainerNumFreeSlots
    local _, family = Call(fn, container)
    return T.Num(family) and family or 0
end

-- What sits in one slot: itemID (nil when empty) and whether it is locked mid-move.
function Client:SlotItem(container, slot)
    local env, C = self.env, self.env.C_Container
    if C and C.GetContainerItemInfo then
        local info = Call(C.GetContainerItemInfo, container, slot)
        if type(info) ~= "table" then return nil end
        return info.itemID or info.hyperlink, info.isLocked and true or false
    end
    local icon, _, locked, _, _, _, link, _, _, itemID = Call(env.GetContainerItemInfo, container, slot)
    if not (icon or link or itemID) then return nil end
    return itemID or link or icon, locked and true or false
end

local function Band(a, b)
    local bit = _G.bit
    if bit and bit.band then return bit.band(a, b) end
    local r, p = 0, 1
    while a > 0 and b > 0 do
        if a % 2 == 1 and b % 2 == 1 then r = r + p end
        a, b, p = math.floor(a / 2), math.floor(b / 2), p * 2
    end
    return r
end

-- Moves that empty one carried bag into free slots of the others: { from = {c, s}, to = {c, s} }.
-- A special bag (quiver, soul bag, herb bag...) only takes items of its kind, and gets first
-- pick of those; plain bags take anything. Returns the moves and how many items found no room.
function Client:PlanEmpty(container)
    local env = self.env
    local familyFn = env.GetItemFamily or (env.C_Item and env.C_Item.GetItemFamily)
    local special, plain = {}, {}
    for _, id in ipairs(self:ContainerIDs("CARRIED")) do
        if id ~= container and id >= (env.BACKPACK_CONTAINER or 0) then
            local family = self:BagFamily(id)
            for slot = 1, self:SlotCount(id) do
                if self:SlotItem(id, slot) == nil then
                    local list = family ~= 0 and special or plain
                    list[#list + 1] = { id, slot, family = family }
                end
            end
        end
    end
    local moves, left = {}, 0
    for slot = 1, self:SlotCount(container) do
        local item = self:SlotItem(container, slot)
        if item ~= nil then
            local itemFamily = Call(familyFn, item)
            itemFamily = T.Num(itemFamily) and itemFamily or 0
            local dest
            for i, s in ipairs(special) do
                if itemFamily > 0 and Band(itemFamily, s.family) > 0 then dest = table.remove(special, i) break end
            end
            dest = dest or table.remove(plain, 1)
            if dest then moves[#moves + 1] = { from = { container, slot }, to = { dest[1], dest[2] } }
            else left = left + 1 end
        end
    end
    return moves, left
end

-- True once nothing is left in a container and no slot of it is still locked mid-move.
function Client:IsEmpty(container)
    for slot = 1, self:SlotCount(container) do
        if self:SlotItem(container, slot) ~= nil then return false end
    end
    return true
end

-- Take an empty equipped bag off and put it in a free plain-bag slot (a bag cannot go into
-- a quiver or soul bag). The backpack cannot come off. Returns true, or false and why.
function Client:UnequipBag(container)
    local env, C = self.env, self.env.C_Container
    if container == (env.BACKPACK_CONTAINER or 0) then return false, "the backpack cannot be taken off" end
    local invSlot = Call(C and C.ContainerIDToInventoryID or env.ContainerIDToInventoryID, container)
    local pickBag = env.PickupBagFromSlot
    local pickup = C and C.PickupContainerItem or env.PickupContainerItem
    if not (T.Num(invSlot) and type(pickBag) == "function" and type(pickup) == "function") then
        return false, "this client cannot move bags"
    end
    if CursorFull(env) then return false, "your cursor is holding something" end
    for _, id in ipairs(self:ContainerIDs("CARRIED")) do
        if id ~= container and id >= (env.BACKPACK_CONTAINER or 0) and self:BagFamily(id) == 0 then
            for slot = 1, self:SlotCount(id) do
                if self:SlotItem(id, slot) == nil then
                    local picked = TryCall(pickBag, invSlot)
                    if not picked or type(env.CursorHasItem) == "function" and not CursorFull(env) then
                        return false, "the client did not pick up the bag"
                    end
                    local dropped = TryCall(pickup, id, slot)
                    if not dropped or type(env.CursorHasItem) == "function" and CursorFull(env) then
                        ClearHeldCursor(env)
                        return false, "the client did not put the bag in the free slot"
                    end
                    return true
                end
            end
        end
    end
    return false, "no free slot left for the bag itself"
end

-- The character bank's tabs on clients that sell them (WoW Forever: nine, containers 6-14):
-- { tabs = { {container, slots, free, bought, name} ... }, bought, free, total, nextCost, canBuy,
-- canAfford }. nil when this client has no bank tabs. A tab counts as bought when it has slots,
-- which holds while the bank is open; C_Bank's own count is unreliable with the frame hidden.
function Client:BankTabs()
    local env = self.env
    local index = env.Enum and env.Enum.BagIndex
    local btype = env.Enum and env.Enum.BankType and env.Enum.BankType.Character
    local consts = env.Constants and env.Constants.InventoryConstants
    local total = consts and consts.NumCharacterBankSlots
    if not (index and index.CharacterBankTab_1 and T.Num(total) and total > 0) then return nil end
    local names = {}
    if env.C_Bank and btype ~= nil and env.C_Bank.FetchPurchasedBankTabData then
        local data = Call(env.C_Bank.FetchPurchasedBankTabData, btype)
        if type(data) == "table" then
            for _, d in ipairs(data) do
                if type(d) == "table" and d.ID ~= nil and T.Str(d.name) then names[d.ID] = d.name end
            end
        end
    end
    local out = { tabs = {}, bought = 0, free = 0, total = total }
    for n = 1, total do
        local id = index["CharacterBankTab_" .. n]
        if id == nil then id = index.CharacterBankTab_1 + n - 1 end
        local slots = self:SlotCount(id)
        local free = slots > 0 and math.min(self:FreeSlots(id), slots) or 0
        out.tabs[n] = { container = id, slots = slots, free = free, bought = slots > 0, name = names[id] or ("Bank tab " .. n) }
        if slots > 0 then out.bought, out.free = out.bought + 1, out.free + free end
    end
    if env.C_Bank and btype ~= nil then
        out.canBuy = Call(env.C_Bank.CanPurchaseBankTab, btype) == true and out.bought < total
        local nextTab = Call(env.C_Bank.FetchNextPurchasableBankTabData, btype)
        if type(nextTab) == "table" then
            out.nextCost = T.Num(nextTab.tabCost) and nextTab.tabCost or nil
            out.canAfford = nextTab.canAfford == true
        end
    end
    return out
end

-- Ask the game to sell the next bank tab, through Blizzard's own confirmation (it shows the cost).
function Client:BuyBankTab()
    local env = self.env
    local btype = env.Enum and env.Enum.BankType and env.Enum.BankType.Character
    if btype ~= nil and type(env.StaticPopup_Show) == "function" and env.StaticPopupDialogs
        and env.StaticPopupDialogs.CONFIRM_BUY_BANK_TAB then
        env.StaticPopup_Show("CONFIRM_BUY_BANK_TAB", nil, nil, { bankType = btype })
        return true
    end
    return false
end

-- True when this container id is a bag slot you can equip a bag in (empty or not).
function Client:IsBagSlot(container)
    local env, C = self.env, self.env.C_Container
    return T.Num(Call(C and C.ContainerIDToInventoryID or env.ContainerIDToInventoryID, container)) and true or false
end

-- Pick an equipped bag up onto the cursor, to drop on an inventory slot (or another bag slot).
function Client:PickupBag(container)
    local env, C = self.env, self.env.C_Container
    if container == (env.BACKPACK_CONTAINER or 0) then return false end
    local invSlot = Call(C and C.ContainerIDToInventoryID or env.ContainerIDToInventoryID, container)
    if not T.Num(invSlot) or type(env.PickupBagFromSlot) ~= "function" then return false end
    local ok = TryCall(env.PickupBagFromSlot, invSlot)
    return ok and (type(env.CursorHasItem) ~= "function" or CursorFull(env))
end

-- Drop whatever the cursor holds on a bag slot: a bag gets equipped there (swapping with the
-- one already in it), any other item goes into that bag. False when the cursor is empty or the drop fails.
function Client:DropOnBag(container)
    local env, C = self.env, self.env.C_Container
    if not CursorFull(env) then return false end
    local ok
    if container == (env.BACKPACK_CONTAINER or 0) then
        ok = TryCall(env.PutItemInBackpack)
    else
        local invSlot = Call(C and C.ContainerIDToInventoryID or env.ContainerIDToInventoryID, container)
        if not T.Num(invSlot) then return false end
        ok = TryCall(env.PutItemInBag, invSlot)
    end
    return ok and not CursorFull(env)
end

-- Pick up an item and drop it in another slot. False when the cursor is busy, a slot is unusable,
-- or the client refuses either half of the move.
function Client:MoveItem(from, to)
    local env, C = self.env, self.env.C_Container
    local pickup = C and C.PickupContainerItem or env.PickupContainerItem
    if type(pickup) ~= "function" then return false end
    if CursorFull(env) then return false end
    local sourceItem, lockedFrom = self:SlotItem(from[1], from[2])
    local destItem, lockedTo = self:SlotItem(to[1], to[2])
    if sourceItem == nil or lockedFrom or lockedTo or destItem ~= nil then return false end
    local picked = TryCall(pickup, from[1], from[2])
    if not picked or type(env.CursorHasItem) == "function" and not CursorFull(env) then return false end
    local dropped = TryCall(pickup, to[1], to[2])
    if not dropped or type(env.CursorHasItem) == "function" and CursorFull(env) then
        ClearHeldCursor(env)
        return false
    end
    return true
end

-- Container ids moved from globals to Enum.BagIndex on newer clients.
function Client:Index(global, enumKey)
    local env = self.env
    if env[global] ~= nil then return env[global] end
    local index = env.Enum and env.Enum.BagIndex
    return index and index[enumKey] or nil
end

function Client:ContainerIDs(storage)
    local env, ids, numBags = self.env, {}, self:NumBags()
    if storage == "CARRIED" then
        for id = env.BACKPACK_CONTAINER or 0, numBags do ids[#ids + 1] = id end
        if env.KEYRING_CONTAINER and type(env.HasKey) == "function" and Call(env.HasKey) then
            ids[#ids + 1] = env.KEYRING_CONTAINER
        end
    elseif storage == "BANK" then
        local seen = {}
        local function Add(id)
            if id ~= nil and not seen[id] then seen[id] = true; ids[#ids + 1] = id end
        end
        -- Older clients: one main bank container plus equipped bank bags.
        Add(self:Index("BANK_CONTAINER", "Bank"))
        local index = env.Enum and env.Enum.BagIndex or {}
        local bankBags = env.NUM_BANKBAGSLOTS
            or (env.Constants and env.Constants.InventoryConstants and env.Constants.InventoryConstants.NumCharacterBankSlots)
            or 0
        local first = index.BankBag_1 or numBags + 1
        for id = first, first + bankBags - 1 do Add(id) end
        -- Newer clients replace both with purchasable character bank tabs.
        local C_Bank, bankType = env.C_Bank, env.Enum and env.Enum.BankType
        local tabs = C_Bank and bankType and bankType.Character ~= nil
            and Call(C_Bank.FetchPurchasedBankTabIDs, bankType.Character)
        if type(tabs) == "table" then for _, id in ipairs(tabs) do Add(id) end end
        for n = 1, 12 do Add(index["CharacterBankTab_" .. n]) end
    elseif storage == "REAGENT" then
        local reagent = self:Index("REAGENTBANK_CONTAINER", "Reagentbank")
        if reagent ~= nil then ids[1] = reagent end
    end
    return ids
end

function Client:Locations(storage)
    local out = {}
    for _, container in ipairs(self:ContainerIDs(storage)) do
        for slot = 1, self:SlotCount(container) do
            out[#out + 1] = { storage = storage, container = container, slot = slot }
        end
    end
    return out
end

function Client:Read(location)
    local env, C = self.env, self.env.C_Container
    local info
    if C and C.GetContainerItemInfo then
        info = Call(C.GetContainerItemInfo, location.container, location.slot)
    elseif env.GetContainerItemInfo then
        local icon, count, locked, quality, readable, _, link, _, noValue, itemID, bound =
            Call(env.GetContainerItemInfo, location.container, location.slot)
        if itemID or link then
            info = { iconFileID = icon, stackCount = count, isLocked = locked, quality = quality,
                isReadable = readable, hyperlink = link, hasNoValue = noValue, itemID = itemID, isBound = bound }
        end
    end
    if type(info) ~= "table" then return { bagFamily = self:BagFamily(location.container) } end

    local itemID, link = info.itemID, info.hyperlink
    -- The global GetItemInfo is gone on newer clients; C_Item.GetItemInfo replaces it.
    local getInfo = env.GetItemInfo or (env.C_Item and env.C_Item.GetItemInfo)
    local name, itemLink, quality, baseLevel, _, itemType, itemSubType, _, equipLoc, icon,
        _, classID, subClassID, bindType = CallAll(getInfo, itemID or link)
    local quest
    local questFn = C and C.GetContainerItemQuestInfo or env.GetContainerItemQuestInfo
    local questInfo, legacyQuest = Call(questFn, location.container, location.slot)
    if type(questInfo) == "table" then quest = questInfo.isQuestItem
    elseif questInfo ~= nil then quest = legacyQuest end
    local newFn = env.C_NewItems and env.C_NewItems.IsNewItem
    local durability, maxDurability = Call(C and C.GetContainerItemDurability, location.container, location.slot)
    local detailed = env.C_Item and env.C_Item.GetDetailedItemLevelInfo
    local itemLevel = Call(detailed, link or itemID)
    return {
        itemLevel = T.Num(itemLevel) and itemLevel > 0 and itemLevel or (T.Num(baseLevel) and baseLevel > 0 and baseLevel or nil),
        bindType = T.Num(bindType) and bindType or nil,
        bound = info.isBound and true or false,
        durability = T.Num(durability) and durability or nil,
        maxDurability = T.Num(maxDurability) and maxDurability or nil,
        itemID = T.Num(itemID) and itemID or nil,
        link = T.Str(link) and link or (T.Str(itemLink) and itemLink or nil),
        name = T.Str(name) and name or nil,
        icon = info.iconFileID or icon,
        count = T.Num(info.stackCount) and info.stackCount or 1,
        quality = T.Num(info.quality) and info.quality or (T.Num(quality) and quality or nil),
        classID = T.Num(classID) and classID or nil,
        subClassID = T.Num(subClassID) and subClassID or nil,
        itemType = T.Str(itemType) and itemType or nil,
        itemSubType = T.Str(itemSubType) and itemSubType or nil,
        equipLoc = T.Str(equipLoc) and equipLoc or nil,
        locked = info.isLocked and true or false,
        readable = info.isReadable ~= false,
        quest = quest and true or false,
        isNew = newFn and Call(newFn, location.container, location.slot) and true or false,
        hasNoValue = info.hasNoValue and true or false,
        bagFamily = self:BagFamily(location.container),
    }
end

function Client:IsReagentAvailable()
    local env = self.env
    local reagent = self:Index("REAGENTBANK_CONTAINER", "Reagentbank")
    if reagent == nil then return false end
    if type(env.IsReagentBankUnlocked) == "function" and not Call(env.IsReagentBankUnlocked) then return false end
    return self:SlotCount(reagent) > 0
end

function Client:Sort(storage)
    local env, C = self.env, self.env.C_Container
    local fn
    if storage == "CARRIED" then fn = C and C.SortBags or env.SortBags
    elseif storage == "BANK" then fn = C and (C.SortBankBags or C.SortBank) or env.SortBankBags
    elseif storage == "REAGENT" then fn = C and C.SortReagentBankBags or env.SortReagentBankBags end
    if type(fn) ~= "function" then return false, "sorting is not available on this client" end
    local ok, err = pcall(fn)
    return ok, ok and nil or tostring(err)
end

-- Addon state is always read and written for the current character (no character argument).
-- Naming one explicitly breaks on clients that do not recognise our identifier: they treat it as an
-- unknown character and report every addon as enabled, which looked like a conflict that was not there.
local function AddOnEnabled(env, name)
    local modern = env.C_AddOns and env.C_AddOns.GetAddOnEnableState
    local state = Call(modern, name)
    if state == nil then state = Call(env.GetAddOnEnableState, nil, name) end
    return T.Num(state) and state > 0
end

function Client:EnabledConflicts()
    local conflicts = {}
    for _, family in ipairs(self.conflictFamilies) do
        local enabled = {}
        for _, name in ipairs(family.addons) do
            if AddOnEnabled(self.env, name) then enabled[#enabled + 1] = name end
        end
        if #enabled > 0 then conflicts[#conflicts + 1] = { label = family.label, addons = enabled } end
    end
    return conflicts
end

function Client:DisableConflicts(conflicts)
    local env = self.env
    local fn = env.C_AddOns and env.C_AddOns.DisableAddOn or env.DisableAddOn
    if type(fn) ~= "function" then return false, "this client cannot disable addons" end
    for _, family in ipairs(conflicts) do
        for _, name in ipairs(family.addons) do
            local ok, err = pcall(fn, name)
            if not ok then return false, tostring(err) end
        end
    end
    local remaining = self:EnabledConflicts()
    if #remaining > 0 then return false, remaining[1].label .. " is still enabled" end
    return true
end

-- Slots Blizzard compares an equippable against, by equip location.
local EQUIP_SLOTS = {
    INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_BODY = { 4 },
    INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 },
    INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 },
    INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 }, INVTYPE_WEAPON = { 16, 17 },
    INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_SHIELD = { 17 },
    INVTYPE_HOLDABLE = { 17 }, INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_RANGED = { 16 },
    INVTYPE_RANGEDRIGHT = { 16 },
}

Client.EQUIP_SLOTS = EQUIP_SLOTS

-- Item level of what you wear in the slot(s) an item would replace: the lowest of them, nil if a
-- slot is empty or unreadable (an empty slot counts as 0, so anything is an upgrade).
function Client.WornLevel(env, equipLoc)
    local slots = EQUIP_SLOTS[equipLoc]
    if not slots then return nil end
    local detailed = env.C_Item and env.C_Item.GetDetailedItemLevelInfo
    local lowest
    for _, slot in ipairs(slots) do
        local link = Call(env.GetInventoryItemLink, "player", slot)
        local level = link and Call(detailed, link) or 0
        if not T.Num(level) then return nil end
        if lowest == nil or level < lowest then lowest = level end
    end
    return lowest
end

function Client:EquippedLevel(equipLoc)
    return Client.WornLevel(self.env, equipLoc)
end

function Client:Cooldown(location, itemID)
    local env, C = self.env, self.env.C_Container
    local start, duration, enabled = Call(C and C.GetContainerItemCooldown or env.GetContainerItemCooldown,
        location.container, location.slot)
    if type(start) == "table" then start, duration, enabled = start.startTime, start.duration, start.isEnabled end
    if not (T.Num(start) and T.Num(duration)) or duration <= 0 or enabled == false or enabled == 0 then
        -- Some items (the Hearthstone) carry their cooldown on the item or its spell, not the slot.
        local id = itemID
        local item = id and self.env.C_Item and self.env.C_Item.GetItemCooldown
        if item then
            local s2, d2 = Call(item, id)
            if T.Num(s2) and T.Num(d2) and d2 > 0 then return s2, d2 end
        end
        return nil
    end
    return start, duration
end

function Client:Money()
    local money = Call(self.env.GetMoney)
    return T.Num(money) and money or 0
end

-- Up to three watched currencies as { name, quantity, icon }; empty when the client has no such API.
function Client:Currencies()
    local api, out = self.env.C_CurrencyInfo, {}
    local fn = api and api.GetBackpackCurrencyInfo
    if type(fn) ~= "function" then return out end
    for index = 1, 3 do
        local info = Call(fn, index)
        if type(info) ~= "table" then break end
        if T.Num(info.quantity) then
            out[#out + 1] = { name = T.Str(info.name) and info.name or "", quantity = info.quantity, icon = info.iconFileID }
        end
    end
    return out
end

function Client:BagIcon(container)
    local env, C = self.env, self.env.C_Container
    if container == (env.BACKPACK_CONTAINER or 0) then return "Interface\\Buttons\\Button-Backpack-Up" end
    local invSlot = Call(C and C.ContainerIDToInventoryID or env.ContainerIDToInventoryID, container)
    local texture = invSlot and Call(env.GetInventoryItemTexture, "player", invSlot)
    return texture
end

function Client:BagName(container)
    if container == (self.env.BACKPACK_CONTAINER or 0) then return "Backpack" end
    local name = Call(self.env.C_Container and self.env.C_Container.GetBagName or self.env.GetBagName, container)
    return T.Str(name) and name or ("Bag " .. tostring(container))
end

function Client:CreateProxy(parent, container)
    local proxy = self.env.CreateFrame("Frame", nil, parent)
    proxy:SetID(container)
    return proxy
end

function Client:CreateItemButton(parent)
    return self.env.CreateFrame("ItemButton", nil, parent, "ContainerFrameItemButtonTemplate")
end

-- Only the slot id is set, and the bag id comes from the proxy parent's id. Do not write fields such
-- as button.bagID or call the template's Update/SetBagID: Blizzard's click handler reads those, and
-- anything an addon wrote there taints it and blocks the protected UseContainerItem (right-click use).
function Client:BindItemButton(button, record)
    if button:GetID() ~= record.location.slot then button:SetID(record.location.slot) end
end

function Client:ShowTooltip(button, record)
    local tip = self.env.GameTooltip
    local link = record.link or (record.itemID and ("item:" .. record.itemID))
    if not tip or not link then return end
    tip:SetOwner(button, "ANCHOR_RIGHT")
    tip:SetHyperlink(link)
    tip:Show()
end

function Client:OwnedContainer(container)
    for _, storage in ipairs({ "CARRIED", "BANK", "REAGENT" }) do
        for _, id in ipairs(self:ContainerIDs(storage)) do
            if id == container then return true end
        end
    end
    return false
end

-- Every stock frame that can show our containers: the combined-bags frame and the per-bag frames.
function Client:StockFrames()
    local env, frames = self.env, {}
    if env.ContainerFrameCombinedBags then frames[1] = env.ContainerFrameCombinedBags end
    for i = 1, env.NUM_CONTAINER_FRAMES or 13 do
        if env["ContainerFrame" .. i] then frames[#frames + 1] = env["ContainerFrame" .. i] end
    end
    return frames
end

function Client:StockBagsShown()
    for _, frame in ipairs(self:StockFrames()) do
        if frame.IsShown and frame:IsShown() and frame.GetID and self:OwnedContainer(frame:GetID()) then
            return true
        end
    end
    return false
end

function Client:SuppressStockBags()
    for _, frame in ipairs(self:StockFrames()) do
        if frame.GetID and self:OwnedContainer(frame:GetID()) then
            if self.hidden then frame:SetParent(self.hidden) end
            frame:Hide()
        end
    end
    if self.env.BackpackTokenFrame then self.env.BackpackTokenFrame:Hide() end
end

-- Stock code asked for our window to change. shown == true/false is an explicit open/close request;
-- nil only re-checks the stock frames and can open our window but never close it (they stay hidden
-- while ours is up, so "nothing shown" proves nothing).
function Client:QueueStockSync(shown)
    self.backpackClose = nil
    if shown ~= nil then self.syncDesired = shown end
    if self.syncQueued then return end
    self.syncQueued = true
    local function Run()
        self.syncQueued = nil
        local desired = self.syncDesired
        self.syncDesired, self.backpackClose, self.beforeBackpackClose = nil, nil, nil
        if desired == nil and self:StockBagsShown() then desired = true end
        if desired then self:SuppressStockBags() end
        if desired ~= nil and self.onStockSync then self.onStockSync(desired) end
    end
    local timer = self.env.C_Timer and self.env.C_Timer.After
    if timer then timer(0, Run) else Run() end
end

function Client:Claim(onStockSync, isShown)
    if self.claimed then return true end
    local env = self.env
    if type(env.CreateFrame) ~= "function" or type(env.hooksecurefunc) ~= "function" then
        return false, "the client has no safe bag-frame hook support"
    end
    self.hidden = env.CreateFrame("Frame", nil, env.UIParent)
    self.hidden:Hide()
    self.onStockSync = onStockSync
    self.isShown = isShown

    for _, frame in ipairs(self:StockFrames()) do
        if type(frame.SetID) == "function" then
            if frame.GetID and self:OwnedContainer(frame:GetID()) then frame:SetParent(self.hidden) end
            env.hooksecurefunc(frame, "SetID", function(stock, container)
                if self:OwnedContainer(container) then stock:SetParent(self.hidden) end
            end)
            env.hooksecurefunc(frame, "Show", function(stock)
                if stock.GetID and self:OwnedContainer(stock:GetID()) then
                    self:QueueStockSync(true)
                    stock:SetParent(self.hidden)
                    stock:Hide()
                end
            end)
        end
    end
    -- Toggling: with the stock frames hidden, Blizzard believes the bags are closed and "opens" them.
    -- If our window is already up, that open request really meant close.
    for _, name in ipairs({ "ToggleAllBags", "ToggleBackpack" }) do
        if type(env[name]) == "function" then
            env.hooksecurefunc(name, function()
                if self.syncDesired == true and self.isShown and self.isShown() then self.syncDesired = false end
                self:QueueStockSync()
            end)
        end
    end
    -- A vendor, the bank, the mailbox and the auction house open the bags with OpenAllBags(frame) and close
    -- them again with CloseAllBags(frame). As in the stock UI, that close only counts when the same frame
    -- did the opening: bags the player already had open stay open.
    if type(env.OpenAllBags) == "function" then
        env.hooksecurefunc("OpenAllBags", function(frame)
            if frame and not self.bagOpener and not (self.isShown and self.isShown()) then self.bagOpener = frame end
            self:QueueStockSync()
        end)
    end
    if type(env.CloseBackpack) == "function" then
        env.hooksecurefunc("CloseBackpack", function()
            local before = self.syncDesired
            self:QueueStockSync(false)
            -- CloseAllBags closes the backpack on its way and lands here first; it may take this back.
            self.backpackClose, self.beforeBackpackClose = true, before
        end)
    end
    if type(env.CloseAllBags) == "function" then
        env.hooksecurefunc("CloseAllBags", function(frame)
            if frame and frame ~= self.bagOpener then
                if self.backpackClose then self.syncDesired = self.beforeBackpackClose end
                self.backpackClose, self.beforeBackpackClose = nil, nil
                return
            end
            self.bagOpener = nil
            self:QueueStockSync(false)
        end)
    end
    for _, name in ipairs({ "ToggleBag", "OpenBackpack", "OpenBag" }) do
        if type(env[name]) == "function" then
            env.hooksecurefunc(name, function() self:QueueStockSync() end)
        end
    end
    if type(env.ShowUIPanel) == "function" then
        env.hooksecurefunc("ShowUIPanel", function(panel)
            if panel and panel == env.BankFrame and not self.managingBank then self:GhostBank(true) end
        end)
    end
    if type(env.ContainerFrame_GenerateFrame) == "function" then
        env.hooksecurefunc("ContainerFrame_GenerateFrame", function()
            self:QueueStockSync()
        end)
    end
    self.claimed = true
    return true
end

-- Blizzard's bank frame must stay shown while the bank is open: on newer clients (WoW Forever)
-- the bank's slots (container 6 and up) are only filled in while that frame is really on screen.
-- Hiding it under a hidden parent left the bank at 0 slots. So it stays shown, invisible and
-- shrunk to nothing, and "Manage" brings it back at full size.
function Client:GhostBank(ghost)
    local env, bank = self.env, self.env.BankFrame
    if not bank then return false end
    if bank.GetParent and bank:GetParent() ~= env.UIParent then bank:SetParent(env.UIParent) end
    if ghost then
        if not self.bankLook then
            self.bankLook = { alpha = bank:GetAlpha(), scale = bank:GetScale() }
        end
        bank:SetAlpha(0)
        bank:SetScale(0.0001)
    elseif self.bankLook then
        bank:SetAlpha(self.bankLook.alpha or 1)
        bank:SetScale(self.bankLook.scale or 1)
    end
    return true
end

function Client:SuppressBank()
    if not self.managingBank then self:GhostBank(true) end
end

function Client:ShowBankManagement(show)
    local env, bank = self.env, self.env.BankFrame
    if not bank then return false end
    self.managingBank = show and true or false
    self:GhostBank(not show)
    if show then
        if env.ShowUIPanel then env.ShowUIPanel(bank) else bank:Show() end
    end
    return true
end

function Client:ToggleCarried()
    local toggle = self.env.ToggleAllBags
    if type(toggle) == "function" then toggle(); return true end
    return false
end

function Client:CloseCarried()
    local close = self.env.CloseAllBags
    if type(close) == "function" then close(); return true end
    return false
end

function Client:CloseBank()
    local env = self.env
    if env.C_Bank and env.C_Bank.CloseBankFrame then env.C_Bank.CloseBankFrame(); return true end
    if env.HideUIPanel and env.BankFrame then env.HideUIPanel(env.BankFrame); return true end
    return false
end
