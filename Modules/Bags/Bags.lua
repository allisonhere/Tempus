-- Tempus UI: native carried-bag and personal-bank controller.
local _, T = ...
local B = T.Bags or {}
T.Bags = B

B.defaults = {
    mode = "GRID",
    columns = 12,
    itemSize = 36,
    spacing = 4,
    showEmpty = true,
    showNew = true,
    showItemLevel = true,
    showUpgrades = true,
    showCooldowns = true,
    showCurrencies = true,
    trackChars = true,       -- keep every character's bags and bank for the Alts viewer and tooltips
    showAltCounts = true,    -- "Alt: Bags 4  Bank 12" lines on item tooltips
    showBagBar = true,
    showBankBagBar = true,      -- the bag / tab slots row in the bank window
    showFilters = true,
    sortItems = true,
    collapsed = {},          -- [characterKey][sectionKey] = true
    customCategories = {},   -- [name][itemID] = true
    point = { "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -24, 180 },
    bankPoint = { "BOTTOMLEFT", "UIParent", "BOTTOMLEFT", 24, 180 },
}
B.state = B.state or "UNRESOLVED"
B.query = B.query or { CARRIED = "", BANK = "" }
B.bankStorage = B.bankStorage or "BANK"
B.filter = B.filter or { CARRIED = "ALL", BANK = "ALL" }

local function FamilyLabels(conflicts)
    local labels = {}
    for _, family in ipairs(conflicts or {}) do labels[#labels + 1] = family.label end
    return labels
end

local function SameFamilies(saved, conflicts)
    if type(saved) ~= "table" or type(saved.families) ~= "table" then return false end
    local wanted = {}
    for _, name in ipairs(saved.families) do wanted[name] = true end
    if #saved.families ~= #conflicts then return false end
    for _, family in ipairs(conflicts) do if not wanted[family.label] then return false end end
    return true
end

function B:SaveOwnership(choice, conflicts)
    TempusDB.bagOwners = TempusDB.bagOwners or {}
    TempusDB.bagOwners[T:CharacterKey()] = { choice = choice, families = FamilyLabels(conflicts) }
end

function B:ChooseExternal()
    self:SaveOwnership("EXTERNAL", self.conflicts)
    self.state = "INACTIVE"
end

local function AddonNames(conflicts)
    local names = {}
    for _, family in ipairs(conflicts or {}) do
        for _, name in ipairs(family.addons) do names[#names + 1] = name end
    end
    return table.concat(names, ", ")
end

-- The client refused to change this character's addon list (seen on characters with no per-character
-- addon file). Say what to do by hand instead of failing quietly on every login.
function B:ShowDisableFailed(err)
    self.state = "INACTIVE"
    T:Print("could not disable the other bag addon: %s", err or "unknown error")
    local names = FamilyLabels(self.conflicts)
    StaticPopupDialogs.TEMPUS_BAG_DISABLE_FAILED = {
        text = "Tempus could not disable " .. table.concat(names, ", ") .. " for this character; the game would not allow it.\n\n"
            .. "Open AddOns at the character select screen and disable: " .. AddonNames(self.conflicts)
            .. ".\n\nThen log in again and Tempus Bags will take over.",
        button1 = "Okay",
        button2 = "Keep using " .. table.concat(names, ", "),
        OnCancel = function() B:ChooseExternal() end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = false,
        preferredIndex = 3,
    }
    StaticPopup_Show("TEMPUS_BAG_DISABLE_FAILED")
end

function B:ChooseTempus()
    local ok, err = self.client:DisableConflicts(self.conflicts)
    if not ok then
        self:ShowDisableFailed(err)
        return false
    end
    self:SaveOwnership("TEMPUS", self.conflicts)
    if ReloadUI then ReloadUI() end
    return true
end

function B:ShowConflictPrompt()
    local names = table.concat(FamilyLabels(self.conflicts), ", ")
    StaticPopupDialogs.TEMPUS_BAG_CONFLICT = {
        text = "Tempus Bags and " .. names .. " are both enabled. Which addon should own your bags on this character?",
        button1 = "Use Tempus",
        button2 = "Use " .. names,
        OnAccept = function() B:ChooseTempus() end,
        OnCancel = function() B:ChooseExternal() end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = false,
        preferredIndex = 3,
    }
    StaticPopup_Show("TEMPUS_BAG_CONFLICT")
end

function B:EnsureWindows()
    if self.carriedWindow then return end
    self.carriedWindow = self.Window.New(self, "CARRIED", "Bags", "point")
    self.bankWindow = self.Window.New(self, "BANK", "Bank", "bankPoint")
    self.carriedWindow:ApplyPoint()
    self.bankWindow:ApplyPoint()
end

function B:EnsureEvents()
    if self.events then return end
    self.events = CreateFrame("Frame")
    for _, event in ipairs({ "BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "BANKFRAME_CLOSED",
        "PLAYERBANKSLOTS_CHANGED", "PLAYERREAGENTBANKSLOTS_CHANGED", "REAGENTBANK_PURCHASED",
        "PLAYER_MONEY", "CURRENCY_DISPLAY_UPDATE", "BAG_UPDATE_COOLDOWN", "ITEM_LOCK_CHANGED",
        -- Character bank tabs: their sizes arrive from the server after the bank opens.
        "BAG_CONTAINER_UPDATE", "BANK_TABS_CHANGED", "BANK_TAB_SETTINGS_UPDATED", "PLAYER_BANK_TABS_CHANGED" }) do
        pcall(self.events.RegisterEvent, self.events, event)
    end
    self.events:SetScript("OnEvent", function(_, event) self:OnEvent(event) end)
    self.client.onManageEnd = function() self:EndBankManagement() end
end

function B:Claim()
    local claimed, claimError
    T:RunOOC(function()
        claimed, claimError = self.client:Claim(function(shown) self:SetCarriedShown(shown) end, function()
            return self.carriedWindow and self.carriedWindow.frame:IsShown()
        end)
        self.trace[#self.trace + 1] = "claim=" .. tostring(claimed) .. " err=" .. tostring(claimError)
        if not claimed then
            self.state = "INACTIVE"
            T:Print("Bags could not take over Blizzard's bag frames: %s", claimError or "unknown error")
            return
        end
        self.state = "CLAIMED"
        self:EnsureWindows()
        self:EnsureEvents()
        self:Refresh("CARRIED")
    end, "bags.claim")
end

function B:Start()
    self.client = self.client or self.Client.New(_G)
    self.conflicts = self.client:EnabledConflicts()
    self.trace = { "character=" .. tostring(UnitName("player")), "key=" .. tostring(T:CharacterKey()),
        "conflicts=" .. #self.conflicts }
    if #self.conflicts > 0 then
        local saved = TempusDB.bagOwners and TempusDB.bagOwners[T:CharacterKey()]
        self.trace[#self.trace + 1] = "saved=" .. tostring(saved and saved.choice)
        if saved and saved.choice == "EXTERNAL" and SameFamilies(saved, self.conflicts) then
            self.state = "INACTIVE"
            return
        end
        if saved and saved.choice == "TEMPUS" and SameFamilies(saved, self.conflicts) then
            self.state = "PENDING"
            local ok, err = self.client:DisableConflicts(self.conflicts)
            self.trace[#self.trace + 1] = "disable ok=" .. tostring(ok) .. " err=" .. tostring(err)
            if ok then
                if ReloadUI then ReloadUI() end
            else
                self:ShowDisableFailed(err)
            end
            return
        end
        self.state = "PENDING"
        self:ShowConflictPrompt()
        return
    end
    self:Claim()
end

function B:Snapshot(storage)
    local snapshot = self.Inventory.Snapshot(storage, self.client:Locations(storage), function(location)
        return self.client:Read(location)
    end)
    local previous = self.snapshots and self.snapshots[storage]
    snapshot.revision = previous and previous.revision + 1 or 1
    self.snapshots = self.snapshots or {}
    self.snapshots[storage] = snapshot
    self:CaptureCharacter(storage, snapshot)
    return snapshot
end

-- Keep this character's saved copy current. Bank contents are only readable while the bank is open,
-- so a closed bank never overwrites what was saved.
function B:CaptureCharacter(storage, snapshot)
    if not (self.db and self.db.trackChars) or snapshot.capacity == 0 then return end
    if storage ~= "CARRIED" and not self.bankOpen then return end
    local _, class = UnitClass("player")
    self.Characters.Capture(T:CharacterKey(), { name = UnitName("player"), realm = GetRealmName(), class = class,
        money = self.client:Money(), time = time() }, storage, snapshot)
end

-- Show another character's saved storage in the carried window; nil clears back to live bags.
function B:ViewCharacter(key, storage)
    if not self.carriedWindow then return end
    self.viewing = { key = key, storage = storage }
    self.bagFilter = nil
    self.carriedWindow.frame:Show()
    self:Render("CARRIED")
end

function B:StopViewing()
    if not self.viewing then return end
    self.viewing = nil
    self:Render("CARRIED")
end

function B:RenderViewing()
    local view = self.viewing
    local snapshot = self.Characters.Snapshot(view.key, view.storage)
    if not snapshot then
        self.viewing = nil
        return self:Render("CARRIED")
    end
    local opts = self:ProjectOptions("CARRIED")
    opts.container = nil
    local projection = self.Inventory.Project(snapshot, self.db.mode, self.query.CARRIED or "", false, opts)
    if self.carriedWindow and self.carriedWindow.frame:IsShown() then self.carriedWindow:Render(snapshot, projection) end
end

function B:ShowCharacterMenu(anchor)
    local here = T:CharacterKey()
    local now = time()
    local items = { { "__self", self.viewing and "Back to this character" or "This character (live)" } }
    for _, c in ipairs(self.Characters.List()) do
        for _, storage in ipairs(c.storages) do
            -- Your own carried bags are the live window, so only its bank is listed.
            if c.key ~= here or storage ~= "CARRIED" then
                local saved = c.rec.storages[storage]
                items[#items + 1] = { c.key .. "\t" .. storage, ("|cff%s%s|r  %s  |cff8c97ad%d items, %s|r"):format(
                    self.Characters.ClassHex(c.class), c.name, self.Characters.labels[storage], #saved.items,
                    self.Characters.Age(now - (saved.updated or 0))) }
            end
        end
    end
    if #items == 1 then T:Print("no other saved characters yet. Log in on them once with Bags enabled.") end
    local current = self.viewing and (self.viewing.key .. "\t" .. self.viewing.storage) or "__self"
    T.UI.OpenMenu(anchor, items, function(value)
        if value == "__self" then self:StopViewing(); return end
        local key, storage = value:match("^(.-)\t(.+)$")
        if key then self:ViewCharacter(key, storage) end
    end, current)
end

-- "Alt: Bags 4  Bank 12" lines under an item tooltip.
function B:HookTooltips()
    if self.tooltipHooked or not (TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall
        and Enum and Enum.TooltipDataType) then return end
    self.tooltipHooked = true
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
        if not (self.db and self.db.trackChars and self.db.showAltCounts) then return end
        if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then return end
        local id = data and data.id
        if not T.Num(id) then return end
        local ok, lines = pcall(self.Characters.CountLines, id, T:CharacterKey(), 8)
        if not ok or #lines == 0 then return end
        tooltip:AddLine(" ")
        for _, line in ipairs(lines) do tooltip:AddDoubleLine(line.left, line.right, 1, 1, 1, 0.75, 0.8, 0.88) end
    end)
end

function B:Render(storage)
    -- The window re-renders on every bag change, which hides, repositions and shows the live item
    -- buttons (secure item-use templates). Doing that in combat taints them and blocks right-click
    -- use (e.g. quaffing a potion mid-fight shows the "action blocked by an AddOn" popup). Defer.
    if InCombatLockdown() then
        T:RunOOC(function() self:Render(storage) end, "bags-render-" .. storage)
        return
    end
    if self.viewing then
        if storage == "CARRIED" then return self:RenderViewing() end
        if storage == "BANK" then return end
    end
    local actual = storage == "BANK" and self.bankStorage or storage
    local snapshot = self.snapshots and self.snapshots[actual] or self:Snapshot(actual)
    local queryKey = storage == "BANK" and "BANK" or storage
    local projection = self.Inventory.Project(snapshot, self.db.mode, self.query[queryKey] or "", self.db.showEmpty,
        self:ProjectOptions(storage))
    local window = storage == "BANK" and self.bankWindow or self.carriedWindow
    if window and window.frame:IsShown() then window:Render(snapshot, projection) end
end

function B:Refresh(storage)
    self:Snapshot(storage)
    self:Render(storage == "CARRIED" and "CARRIED" or "BANK")
end

function B:SetCarriedShown(shown)
    if self.state ~= "CLAIMED" then return end
    self:EnsureWindows()
    if shown then
        self.carriedWindow.frame:Show()
        self:Refresh("CARRIED")
    else
        self.carriedWindow.frame:Hide()
    end
end

function B:Toggle(scope)
    if scope == "BANK" then
        if self.bankWindow then self.bankWindow.frame:SetShown(not self.bankWindow.frame:IsShown()) end
        return
    end
    -- The module is switched off and never started: the info bar's Bag Space and Gold open the game's own bags.
    if not self.client then
        ToggleAllBags()
        return
    end
    if self.state == "CLAIMED" then
        local shown = not self.carriedWindow.frame:IsShown()
        self.client:CloseCarried()
        -- The CloseAllBags hook above queued a "closed" sync that would run next frame and shut a
        -- window we are opening right now; state what we want so the queued sync agrees.
        self.client:QueueStockSync(shown)
        self:SetCarriedShown(shown)
        return
    end
    self.client:ToggleCarried()
end

function B:Close(storage)
    if storage == "CARRIED" then
        if not self.client:CloseCarried() and self.carriedWindow then self.carriedWindow.frame:Hide() end
    elseif self.bankWindow then
        self.bankWindow.frame:Hide()
        self.client:CloseBank()
    end
end

function B:SetQuery(storage, text)
    self.query[storage] = text or ""
    self:Render(storage)
end

-- Per-character set of folded section keys.
function B:Collapsed()
    local all, key = self.db.collapsed, T:CharacterKey()
    all[key] = all[key] or {}
    return all[key]
end

-- itemID -> custom category name, rebuilt only after an assignment or settings change.
function B:CustomItems()
    if not self.customLookup then
        local lookup = {}
        for name, items in pairs(self.db.customCategories) do
            for itemID in pairs(items) do lookup[itemID] = name end
        end
        self.customLookup = lookup
    end
    return self.customLookup
end

function B:ProjectOptions(storage)
    return {
        filter = self.filter[storage],
        container = storage == "CARRIED" and self.bagFilter or storage == "BANK" and self.bankBagFilter or nil,
        -- Grid view keeps the real bag slots, so dragging one item onto another visibly swaps
        -- them (only the ammo, reagent, gathering and WTD custom categories move to the bottom);
        -- only Sections view sorts its display.
        sort = self.db.sortItems and self.db.mode ~= "GRID",
        customItems = self:CustomItems(),
        collapsed = self:Collapsed(),
    }
end

function B:RenderAll()
    self:Render("CARRIED")
    self:Render("BANK")
end

function B:SetFilter(storage, key)
    self.filter[storage] = key
    self:Render(storage)
end

function B:SetBagFilter(container, storage)
    if storage == "BANK" then
        self.bankBagFilter = self.bankBagFilter ~= container and container or nil
        self:Render("BANK")
        return
    end
    self.bagFilter = self.bagFilter ~= container and container or nil
    self:Render("CARRIED")
end

-- Move everything in one carried bag into free slots of the others, one item at a time
-- (each move locks both slots until the server answers), so the bag can be swapped out.
function B:EmptyBag(container)
    if self.emptying then return end
    local client = self.client
    local name = client:BagName(container)
    local moves, left = client:PlanEmpty(container)
    if #moves == 0 and left > 0 then
        T:Print(("no free space in your other bags to empty %s."):format(name))
        return
    end
    self.emptying = true
    local i, tries, moved, waits = 1, 0, 0, 0
    -- Once empty, the bag itself comes off into a free slot. The server has to confirm the
    -- last moves first (a bag with anything in it cannot be picked up), so wait up to ~3s.
    local function TakeOff()
        if not client:IsEmpty(container) and waits < 60 then
            waits = waits + 1
            C_Timer.After(0.05, TakeOff)
            return
        end
        self.emptying = nil
        local ok, why = client:UnequipBag(container)
        if ok then
            T:Print(moved > 0 and ("emptied %s (%d items) and put it in your bags."):format(name, moved)
                or ("put %s in your bags."):format(name))
        else
            T:Print(moved > 0 and ("emptied %s (%d items), but %s."):format(name, moved, why)
                or ("%s is empty, but %s."):format(name, why))
        end
    end
    local function Step()
        local move = moves[i]
        if not move then
            if left > 0 then
                self.emptying = nil
                T:Print(("moved %d items out of %s; %d did not fit."):format(moved, name, left))
            else
                TakeOff()
            end
            return
        end
        if client:MoveItem(move.from, move.to) then
            moved, i, tries = moved + 1, i + 1, 0
        else
            tries = tries + 1
            if tries > 20 then left, i, tries = left + 1, i + 1, 0 end    -- stuck slot: skip it
        end
        C_Timer.After(0.05, Step)
    end
    Step()
end

function B:SetHoverBag(container, storage)
    if storage == "BANK" then
        self.bankHoverBag = container
        if self.bankWindow then self.bankWindow:ApplyHighlight() end
        return
    end
    self.hoverBag = container
    if self.carriedWindow then self.carriedWindow:ApplyHighlight() end
end

function B:ToggleSection(key)
    local collapsed = self:Collapsed()
    collapsed[key] = not collapsed[key] or nil
    self:RenderAll()
end

function B:ToggleTagMode()
    self.tagMode = not self.tagMode
    if self.tagMode then T:Print("Bags tag mode: click an item to put it in a custom category. Click Tag again to finish.") end
    self:RenderAll()
end

-- itemID joins the named category (removed from any other); nil name removes it from custom categories.
function B:AssignCategory(itemID, name)
    for category, items in pairs(self.db.customCategories) do
        items[itemID] = nil
        if next(items) == nil then self.db.customCategories[category] = nil end
    end
    if name and name ~= "" then
        self.db.customCategories[name] = self.db.customCategories[name] or {}
        self.db.customCategories[name][itemID] = true
    end
    self.customLookup = nil
    self:RenderAll()
end

function B:ShowCategoryMenu(anchor, record)
    local itemID = record.itemID
    if not itemID then return end
    local names = {}
    for name in pairs(self.db.customCategories) do names[#names + 1] = name end
    table.sort(names)
    local items = { { "__new", "New category..." } }
    for _, name in ipairs(names) do items[#items + 1] = { name, name } end
    local current = self:CustomItems()[itemID]
    if current then items[#items + 1] = { "__none", "Remove from custom category" } end
    T.UI.OpenMenu(anchor, items, function(value)
        if value == "__new" then
            StaticPopupDialogs.TEMPUS_BAG_CATEGORY = {
                text = "Name the new category for " .. (record.name or "this item") .. ":",
                button1 = ACCEPT or "Accept",
                button2 = CANCEL or "Cancel",
                hasEditBox = 1,
                maxLetters = 24,
                OnAccept = function(dialog, id)
                    local box = (dialog.GetEditBox and dialog:GetEditBox()) or dialog.editBox or dialog.EditBox
                    B:AssignCategory(id, box and box:GetText():match("^%s*(.-)%s*$"))
                end,
                EditBoxOnEnterPressed = function(box)
                    local parent = box:GetParent()
                    B:AssignCategory(parent.data, box:GetText():match("^%s*(.-)%s*$"))
                    parent:Hide()
                end,
                EditBoxOnEscapePressed = function(box) box:GetParent():Hide() end,
                timeout = 0,
                whileDead = true,
                hideOnEscape = true,
            }
            StaticPopup_Show("TEMPUS_BAG_CATEGORY", nil, nil, itemID)
        elseif value == "__none" then
            self:AssignCategory(itemID, nil)
        else
            self:AssignCategory(itemID, value)
        end
    end, current)
end

function B:ToggleView()
    self.db.mode = self.db.mode == "GRID" and "CATEGORIES" or "GRID"
    self:Render("CARRIED")
    self:Render("BANK")
end

function B:SetBankStorage(storage)
    if storage == "REAGENT" and not self.client:IsReagentAvailable() then return end
    self.bankStorage = storage
    self.bankBagFilter = nil
    self:Refresh(storage)
end

function B:Sort(storage)
    if self.viewing then T:Print("Bags: sorting works on this character's live bags only."); return end
    local actual = storage == "BANK" and self.bankStorage or storage
    local ok, err = self.client:Sort(actual)
    if not ok then T:Print("Bags: %s", err) end
end

function B:ShowBankManagement()
    if not self.bankOpen or self.client.managingBank then return end
    local info = self.client.BankTabs and self.client:BankTabs()
    self.manageBought = info and info.bought
    if not self.client:ShowBankManagement(true) then return end
    self.bankWindow.frame:Hide()
    -- Slot counts can change after the last bank event, even with other tabs already full.
    if not info or info.bought >= info.total then return end
    local visit = {}
    self.manageVisit = visit
    local function Poll()
        if self.manageVisit ~= visit or not self.bankOpen or not self.client.managingBank then return end
        self:CheckTabPurchase()
        if self.manageVisit == visit then C_Timer.After(0.5, Poll) end
    end
    C_Timer.After(0.5, Poll)
end

-- Back from Blizzard's bank window: it goes invisible again and the Tempus bank window returns.
function B:EndBankManagement()
    if not self.client.managingBank then return end
    self.client:ShowBankManagement(false)
    self.manageBought, self.manageVisit = nil, nil
    if not self.bankOpen then return end
    self.bankWindow.frame:Show()
    self:Refresh(self.bankStorage)
    self:WaitForBankSlots()
end

-- A tab bought in Blizzard's window ends the visit, so the new tab shows up in the Tempus window.
function B:CheckTabPurchase()
    if not (self.client.managingBank and self.manageBought) then return end
    local info = self.client.BankTabs and self.client:BankTabs()
    if info and info.bought > self.manageBought then
        self.bankBagFilter = nil
        self:EndBankManagement()
    end
end

-- Right after the bank opens, the game may still report 0 slots for the bank tabs while it
-- loads them. Look again for a few seconds until slots appear, so the bank never stays empty.
B.BANK_RETRY = { 0.2, 0.5, 1, 2, 3.5 }

function B:WaitForBankSlots()
    self.bankWait = (self.bankWait or 0) + 1
    local wait = self.bankWait
    local function Check(step)
        if wait ~= self.bankWait or not self.bankOpen then return end
        local snapshot = self.snapshots and self.snapshots.BANK
        if snapshot and snapshot.capacity > 0 then return end
        self:Refresh("BANK")
        snapshot = self.snapshots and self.snapshots.BANK
        if snapshot and snapshot.capacity > 0 then return end
        local delay = B.BANK_RETRY[step + 1]
        if delay then C_Timer.After(delay - B.BANK_RETRY[step], function() Check(step + 1) end) end
    end
    local snapshot = self.snapshots and self.snapshots.BANK
    if snapshot and snapshot.capacity > 0 then return end
    C_Timer.After(B.BANK_RETRY[1], function() Check(1) end)
end

function B:OnEvent(event)
    if event == "BANKFRAME_OPENED" then
        self.viewing = nil
        self.bankOpen = true
        self.client.managingBank, self.manageBought, self.manageVisit = false, nil, nil
        self.client:SuppressBank()
        if self.bankStorage == "REAGENT" and not self.client:IsReagentAvailable() then self.bankStorage = "BANK" end
        self.openedCarriedForBank = not self.carriedWindow.frame:IsShown()
        self:SetCarriedShown(true)
        self.bankWindow.frame:Show()
        self:Refresh(self.bankStorage)
        -- Save the other bank tab too, so the Alts viewer has both.
        local other = self.bankStorage == "BANK" and "REAGENT" or "BANK"
        if other == "BANK" or self.client:IsReagentAvailable() then self:Snapshot(other) end
        self:WaitForBankSlots()
    elseif event == "BANKFRAME_CLOSED" then
        self.bankOpen = false
        self.manageBought, self.manageVisit = nil, nil
        self.bankWindow.frame:Hide()
        self.client:ShowBankManagement(false)
        if self.openedCarriedForBank then self:SetCarriedShown(false) end
        self.openedCarriedForBank = nil
        self.snapshots.BANK, self.snapshots.REAGENT = nil, nil
    elseif event == "BAG_UPDATE_DELAYED" then
        self:CheckTabPurchase()
        self:Refresh("CARRIED")
        if self.bankWindow.frame:IsShown() then self:Refresh(self.bankStorage) end
    elseif event == "PLAYER_MONEY" or event == "CURRENCY_DISPLAY_UPDATE" then
        if event == "PLAYER_MONEY" and self.db.trackChars then
            self.Characters.SetMoney(T:CharacterKey(), self.client:Money())
        end
        if self.carriedWindow then self.carriedWindow:UpdateFooter() end
        if self.bankWindow and self.bankWindow.frame:IsShown() then self.bankWindow:UpdateFooter() end
    elseif event == "BAG_UPDATE_COOLDOWN" then
        if self.carriedWindow then self.carriedWindow:UpdateCooldowns() end
    elseif event == "ITEM_LOCK_CHANGED" then
        if self.carriedWindow and self.carriedWindow.frame:IsShown() then self:Refresh("CARRIED") end
    elseif event == "BAG_CONTAINER_UPDATE" or event == "BANK_TABS_CHANGED" or event == "BANK_TAB_SETTINGS_UPDATED"
        or event == "PLAYER_BANK_TABS_CHANGED" then
        self:CheckTabPurchase()
        if self.bankOpen and self.bankWindow.frame:IsShown() then self:Refresh(self.bankStorage) end
    elseif event == "PLAYERBANKSLOTS_CHANGED" then
        self:CheckTabPurchase()
        if self.bankWindow.frame:IsShown() then self:Refresh("BANK") end
    elseif event == "PLAYERREAGENTBANKSLOTS_CHANGED" or event == "REAGENTBANK_PURCHASED" then
        if self.bankWindow.frame:IsShown() then self:Refresh("REAGENT") end
    end
end

-- Temporary: /tempus bagdump writes TempusDB.bagdump so the stock bag frame layout can be read after /reload.
function B:Dump()
    local out = {
        state = self.state, moduleEnabled = T:ModuleEnabled("bags"), claimed = self.client and self.client.claimed,
        conflicts = FamilyLabels(self.conflicts), trace = self.trace, rawStates = {}, windows = self.carriedWindow ~= nil,
        lastError = TempusDB.debug and TempusDB.debug.lastError, frames = {}, globals = {},
    }
    for _, family in ipairs(self.Client.conflictFamilies) do
        for _, addon in ipairs(family.addons) do
            local modern = C_AddOns and C_AddOns.GetAddOnEnableState
            local legacy = GetAddOnEnableState
            out.rawStates[addon] = {
                modern = modern and select(2, pcall(modern, addon)) or "n/a",
                legacy = legacy and select(2, pcall(legacy, nil, addon)) or "n/a",
            }
        end
    end
    for _, name in ipairs({ "ToggleAllBags", "ToggleBackpack", "ToggleBag", "OpenAllBags", "CloseAllBags",
        "OpenBackpack", "CloseBackpack", "ContainerFrame_GenerateFrame", "ContainerFrame_OnShow", "ShowUIPanel",
        "C_Container", "GetContainerNumSlots", "NUM_CONTAINER_FRAMES", "NUM_BAG_SLOTS", "NUM_TOTAL_EQUIPPED_BAG_SLOTS",
        "NUM_BANKBAGSLOTS", "BACKPACK_CONTAINER", "BANK_CONTAINER", "REAGENTBANK_CONTAINER", "KEYRING_CONTAINER",
        "BankFrame", "ContainerFrameCombinedBags", "ContainerFrameContainer", "BackpackTokenFrame", "C_Bank" }) do
        local v = _G[name]
        out.globals[name] = type(v) == "table" and "table" or type(v) == "function" and "function" or v == nil and "nil" or tostring(v)
    end
    local names = { "ContainerFrameCombinedBags", "ContainerFrameContainer", "BankFrame" }
    for i = 1, 13 do names[#names + 1] = "ContainerFrame" .. i end
    for _, name in ipairs(names) do
        local f = _G[name]
        if f then
            local entry = { type = f.GetObjectType and f:GetObjectType(), shown = f.IsShown and f:IsShown() or false }
            if f.GetID then entry.id = f:GetID() end
            if f.GetBagID then local ok, v = pcall(f.GetBagID, f); entry.bagID = ok and v or "err" end
            if f.GetParent and f:GetParent() then entry.parent = f:GetParent():GetName() or "unnamed" end
            if f.IsProtected then entry.protected = f:IsProtected() and true or false end
            out.frames[name] = entry
        end
    end
    out.bagIndex, out.inventoryConstants = {}, {}
    for k, v in pairs(Enum and Enum.BagIndex or {}) do out.bagIndex[k] = v end
    for k, v in pairs(Constants and Constants.InventoryConstants or {}) do out.inventoryConstants[k] = v end
    out.bankIds = { BANK = self.client:ContainerIDs("BANK"), REAGENT = self.client:ContainerIDs("REAGENT"),
        CARRIED = self.client:ContainerIDs("CARRIED") }
    -- Bank details: what each candidate container reports right now, and the bank-tab API.
    out.bankOpen, out.bankStorage = self.bankOpen and true or false, self.bankStorage
    out.bankSnapshot = self.snapshots and self.snapshots.BANK and
        { capacity = self.snapshots.BANK.capacity, used = self.snapshots.BANK.used } or "none"
    out.slots = {}
    local C = C_Container
    for id = -3, 20 do
        local okN, n = pcall(C and C.GetContainerNumSlots or GetContainerNumSlots, id)
        local okF, free = pcall(C and C.GetContainerNumFreeSlots or GetContainerNumFreeSlots, id)
        if (okN and n and n ~= 0) or (okF and free and free ~= 0) then
            out.slots[tostring(id)] = ("%s slots, %s free"):format(tostring(n), tostring(free))
        end
    end
    out.bank = {}
    if C_Bank then
        for k, v in pairs(C_Bank) do out.bank[k] = type(v) end
        local bt = Enum and Enum.BankType
        out.bankTypes = {}
        for k, v in pairs(bt or {}) do out.bankTypes[k] = v end
        if bt and bt.Character ~= nil then
            local function Try(name, ...)
                local fn = C_Bank[name]
                if type(fn) ~= "function" then return "missing" end
                local ok, a, b = pcall(fn, ...)
                if not ok then return "error: " .. tostring(a) end
                if type(a) == "table" then
                    local parts = {}
                    for i, v in ipairs(a) do parts[i] = type(v) == "table" and (tostring(v.ID or v.bankTabID or "?") .. ":" .. tostring(v.name)) or tostring(v) end
                    return "{" .. table.concat(parts, ",") .. "}"
                end
                return tostring(a) .. (b ~= nil and (" " .. tostring(b)) or "")
            end
            out.bankCalls = {
                FetchPurchasedBankTabIDs = Try("FetchPurchasedBankTabIDs", bt.Character),
                FetchNumPurchasedBankTabs = Try("FetchNumPurchasedBankTabs", bt.Character),
                FetchPurchasedBankTabData = Try("FetchPurchasedBankTabData", bt.Character),
                CanPurchaseBankTab = Try("CanPurchaseBankTab", bt.Character),
                HasMaxBankTabs = Try("HasMaxBankTabs", bt.Character),
                CanViewBank = Try("CanViewBank", bt.Character),
                CanUseBank = Try("CanUseBank", bt.Character),
                FetchNextPurchasableBankTabData = Try("FetchNextPurchasableBankTabData", bt.Character),
            }
        end
    end
    TempusDB.bagdump = out
    T:Print("bag state dumped; /reload, then read TempusDB.bagdump in SavedVariables.")
end

function B:OnEnable()
    self.db = T.db.bags
    self.snapshots = {}
    self:HookTooltips()
    self:Start()
end

function B:OnSettings()
    self.db = T.db.bags
    self.customLookup = nil
    if self.carriedWindow then
        self.carriedWindow:ApplyPoint()
        self.bankWindow:ApplyPoint()
        self:Render("CARRIED")
        self:Render("BANK")
    end
end

T:NewModule("bags", {
    label = "Bags",
    desc = "A searchable combined bag and personal-bank window with grid and automatic category views, and a viewer for your other characters' bags and banks.",
    defaults = B.defaults,
    OnEnable = function() B:OnEnable() end,
    OnSettings = function() B:OnSettings() end,
})
