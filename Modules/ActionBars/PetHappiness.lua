-- Tempus UI: the Hunter's pet happiness icon, a small movable badge. Blizzard's pet frame carries this
-- icon, and Tempus hides that frame, so Tempus shows it on its own.
local _, T = ...
local AB = T.ActionBars

local LABELS = { "Unhappy", "Content", "Happy" }
local ICON = "Interface\\PetPaperDollFrame\\UI-PetHappiness"   -- three icons side by side: happy, content, unhappy
local SIZE = 22

local function Plain(...)
    local ok, a, b = pcall(...)
    if not ok or T.issecret(a) or T.issecret(b) then return nil end
    return a, b
end

-- Happiness 1 (unhappy) to 3 (happy) and the damage percent it gives, or nil with no pet or no usable answer.
function AB.ReadPetHappiness()
    if not UnitExists("pet") then return nil end
    local get = (C_PetInfo and C_PetInfo.GetPetHappiness) or GetPetHappiness
    if not get then return nil end
    local happiness, damage = Plain(get)
    if not T.Num(happiness) or not LABELS[happiness] then return nil end
    return happiness, T.Num(damage) and damage or nil
end

local function IsHunter()
    local _, class = UnitClass("player")
    return class == "HUNTER"
end

function AB:UpdateHappiness()
    local badge = AB.happiness
    if not badge then return end
    local happiness, damage = AB.ReadPetHappiness()
    if not happiness or not AB.db.petHappiness then
        badge:Hide()
        return
    end
    local left = (3 - happiness) * 0.1875
    badge.icon:SetTexCoord(left, left + 0.1875, 0, 0.359375)
    badge.label = _G["PET_HAPPINESS" .. happiness] or LABELS[happiness]
    badge.damage = damage
    badge:Show()
end

-- Builds the badge once. It is its own movable frame (unlock Tempus and drag it); it shows only while a pet is out.
function AB:BuildHappiness()
    if not AB.bars.pet or not IsHunter() then return end
    local badge = AB.happiness
    if not badge then
        badge = CreateFrame("Frame", nil, UIParent)
        badge:SetSize(SIZE, SIZE)
        badge:EnableMouse(true)
        badge.icon = badge:CreateTexture(nil, "ARTWORK")
        badge.icon:SetAllPoints()
        badge.icon:SetTexture(ICON)
        badge:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.label)
            if self.damage then GameTooltip:AddLine(("Pet damage %d%%"):format(self.damage), 1, 1, 1) end
            GameTooltip:Show()
        end)
        badge:SetScript("OnLeave", function() GameTooltip:Hide() end)
        badge:Hide()
        AB.happiness = badge
        T.Movers:Register(badge, {
            label = "Pet Happiness", page = "ab_general",
            cfg = function() return AB.db.happiness end,
            enabled = function() return AB.db.petHappiness end,
        })
    end
    T.Movers.ApplyPoint(badge, AB.db.happiness)
    AB:UpdateHappiness()
end
