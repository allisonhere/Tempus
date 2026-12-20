-- Tempus UI: small hunter reminders: low ammunition and a missing pet.
local _, T = ...
local H = T.Hunter

local C = {}
H.Comforts = C

-- The warning fires once when the count drops under the limit, and again only after it has been back above.
-- Returns whether to warn now and the new "already warned" flag.
function C.AmmoWarning(total, limit, warned)
    if type(total) ~= "number" then return false, warned end
    if total >= limit then return false, false end
    if warned then return false, true end
    return true, true
end

-- Arrows and shot carried, added together; nil when the bags and the ammo slot cannot be read.
function C.AmmoTotal()
    local DB = T.DataBar
    if not (DB and DB.AmmoParts) then return nil end
    local total, seen = 0, false
    for _, part in ipairs(DB.AmmoParts()) do
        if type(part[2]) == "number" then total, seen = total + part[2], true end
    end
    return seen and total or nil
end

local function RangedEquipped()
    local slotInfo = (C_PaperDollInfo and C_PaperDollInfo.GetInventorySlotInfo) or GetInventorySlotInfo
    local ok, slot = pcall(slotInfo, "RangedSlot")
    if not (ok and type(slot) == "number") then slot = 18 end
    local has = GetInventoryItemID and GetInventoryItemID("player", slot)
    return has ~= nil and T.Readable(has)
end

local function AmmoIcon()
    local slotInfo = (C_PaperDollInfo and C_PaperDollInfo.GetInventorySlotInfo) or GetInventorySlotInfo
    local ok, slot = pcall(slotInfo, "AmmoSlot")
    if ok and type(slot) == "number" and GetInventoryItemTexture then
        local texture = GetInventoryItemTexture("player", slot)
        if T.Readable(texture) and texture then return texture end
    end
    return "Interface\\Icons\\INV_Ammo_Arrow_02"
end

function C:CheckAmmo()
    local db = H.db
    if not db.ammoWarning then self.ammoWarned = false return end
    if not RangedEquipped() then return end
    local total = C.AmmoTotal()
    local warn, warned = C.AmmoWarning(total, db.ammoLow, self.ammoWarned)
    self.ammoWarned = warned
    if not warn then return end
    local text = total == 0 and "Out of ammo" or ("Low on ammo: %d left"):format(total)
    T:Toast(AmmoIcon(), text, 1, 0.75, 0.38)
end

-- Should a missing-pet reminder show now? `s` is a plain table of what the game says, so this stays testable.
function C.PetMissing(s)
    return s.level >= 10 and s.canCall and not s.hasPet and not s.dead and not s.mounted and not s.taxi and not s.vehicle
end

local function PetState()
    local callPet = H.ReadSpellbook()["Call Pet"]
    return {
        level = UnitLevel("player") or 0,
        canCall = callPet ~= nil,
        hasPet = UnitExists("pet") and true or false,
        dead = (UnitIsDeadOrGhost("player") and true) or false,
        mounted = (IsMounted and IsMounted()) and true or false,
        taxi = (UnitOnTaxi and UnitOnTaxi("player")) and true or false,
        vehicle = (UnitHasVehicleUI and UnitHasVehicleUI("player")) and true or false,
    }, callPet
end

function C:CheckPet()
    if not H.db.petReminder then self.petWarned = false return end
    local state, callPet = PetState()
    if state.hasPet then self.petWarned = false return end
    if self.petWarned or not C.PetMissing(state) then return end
    self.petWarned = true
    T:Toast(callPet and callPet.icon or nil, "No pet out: Call Pet", 1, 0.75, 0.38)
end

-- Checks run a moment after the event that prompts them, so a burst of events is one check and a pet that is
-- on its way back is not reported.
local pending = {}
local function Later(name, delay, fn)
    if pending[name] then return end
    pending[name] = true
    C_Timer.After(delay, function()
        pending[name] = nil
        fn()
    end)
end

function C:Enable()
    if self.frame then return end
    local f = CreateFrame("Frame")
    self.frame = f
    for _, event in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "UNIT_INVENTORY_CHANGED", "PLAYER_ENTERING_WORLD",
        "UNIT_PET", "PLAYER_ALIVE", "PLAYER_UNGHOST", "PLAYER_REGEN_ENABLED", "PLAYER_MOUNT_DISPLAY_CHANGED" }) do
        pcall(f.RegisterEvent, f, event)
    end
    f:SetScript("OnEvent", T:Wrap("hunter.comforts", function(_, event, unit)
        if event == "UNIT_INVENTORY_CHANGED" and unit ~= "player" then return end
        if event == "UNIT_PET" and unit ~= "player" then return end
        if event == "BAG_UPDATE_DELAYED" or event == "PLAYER_EQUIPMENT_CHANGED" or event == "UNIT_INVENTORY_CHANGED"
            or event == "PLAYER_ENTERING_WORLD" then
            Later("ammo", 1, function() C:CheckAmmo() end)
        end
        if event ~= "BAG_UPDATE_DELAYED" and event ~= "PLAYER_EQUIPMENT_CHANGED" and event ~= "UNIT_INVENTORY_CHANGED" then
            Later("pet", 6, function() C:CheckPet() end)
        end
    end))
end
