-- Tempus UI: hunter spell groups (traps, tracking, aspects) and how they are found in the spellbook.
local _, T = ...

local H = {}
T.Hunter = H

-- English names, each with its base spell id. Casting goes by name, which picks the highest rank you know.
-- The id is only used to look the name up in another language; in English the name is trusted as written.
H.GROUPS = {
    traps = { label = "Traps", spells = {
        { "Immolation Trap", 13795 }, { "Freezing Trap", 1499 }, { "Frost Trap", 13809 },
        { "Explosive Trap", 13813 }, { "Snake Trap", 34600 },
    } },
    aspects = { label = "Aspects", spells = {
        { "Aspect of the Hawk", 13165 }, { "Aspect of the Monkey", 13163 },
        { "Aspect of the Falcon", 469145 }, { "Aspect of the Viper", 415423 },
        { "Aspect of the Cheetah", 5118 }, { "Aspect of the Pack", 13159 },
        { "Aspect of the Beast", 13161 }, { "Aspect of the Wild", 20043 },
    } },
    tracking = { label = "Tracking", spells = {
        { "Track Beasts", 1494 }, { "Track Humanoids", 19883 }, { "Track Undead", 19884 }, { "Track Hidden", 19885 },
        { "Track Elementals", 19880 }, { "Track Demons", 19878 }, { "Track Giants", 19882 }, { "Track Dragonkin", 19879 },
    }, finds = {
        { "Find Herbs", 2383 }, { "Find Minerals", 2580 }, { "Find Fish", 43308 }, { "Find Treasure", 2481 },
    } },
}

-- Every spell in the player's spellbook as name -> { id, icon }. A rank learned later wins, so the id (used for
-- the tooltip and the cooldown) is the highest rank listed.
function H.ReadSpellbook()
    local out = {}
    local function Add(name, id, icon)
        if type(name) == "string" and name ~= "" then out[name] = { id = id, icon = icon } end
    end
    pcall(function()
        local book = C_SpellBook
        if book and book.GetNumSpellBookSkillLines and book.GetSpellBookItemInfo then
            local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
            local spellType = Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.Spell
            for i = 1, book.GetNumSpellBookSkillLines() do
                local line = book.GetSpellBookSkillLineInfo(i)
                if line and not line.offSpecID then
                    for j = line.itemIndexOffset + 1, line.itemIndexOffset + line.numSpellBookItems do
                        local info = book.GetSpellBookItemInfo(j, bank)
                        if info and (spellType == nil or info.itemType == spellType) and not info.isPassive then
                            Add(info.name, info.spellID, info.iconID)
                        end
                    end
                end
            end
        elseif GetNumSpellTabs and GetSpellTabInfo then
            for tab = 1, GetNumSpellTabs() do
                local _, _, offset, count = GetSpellTabInfo(tab)
                for i = offset + 1, offset + count do
                    local name = GetSpellBookItemName(i, BOOKTYPE_SPELL or "spell")
                    local kind, id = GetSpellBookItemInfo(i, BOOKTYPE_SPELL or "spell")
                    if kind == "SPELL" then Add(name, id, GetSpellTexture and GetSpellTexture(id)) end
                end
            end
        end
    end)
    return out
end

-- The name the game uses for a spell on this client: the English name, or the id's name in another language.
local function ClientName(entry)
    if not GetLocale or GetLocale() == "enUS" or GetLocale() == "enGB" then return entry[1] end
    local ok, name = pcall(function()
        if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(entry[2]) end
        if GetSpellInfo then return (GetSpellInfo(entry[2])) end
    end)
    return ok and type(name) == "string" and name ~= "" and name or entry[1]
end

-- The group's spells you know, in the group's own order: { { name, id, icon }, ... }. `finds` adds the
-- gathering "Find ..." spells to the tracking group.
function H.Entries(key, book, finds)
    local group = H.GROUPS[key]
    local out = {}
    if not group then return out end
    local function Take(list)
        for _, entry in ipairs(list or {}) do
            local name = ClientName(entry)
            local known = book[name]
            if known then out[#out + 1] = { name = name, id = known.id, icon = known.icon } end
        end
    end
    Take(group.spells)
    if finds then Take(group.finds) end
    return out
end

-- Where a flyout's i-th button sits, in steps from the main button, for each direction.
H.DIRECTIONS = { { "UP", "Up" }, { "DOWN", "Down" }, { "LEFT", "Left" }, { "RIGHT", "Right" } }
local STEP = { UP = { 0, 1 }, DOWN = { 0, -1 }, LEFT = { -1, 0 }, RIGHT = { 1, 0 } }
function H.Offset(direction, i, size, spacing)
    local s = STEP[direction] or STEP.UP
    local step = (size or 32) + (spacing or 4)
    return s[1] * i * step, s[2] * i * step
end

-- The spell your tracking is on right now: { name, icon } or nil when it cannot be told. Reads the game's
-- tracking list when it has one, else the minimap's tracking icon.
function H.ActiveTracking()
    local info
    pcall(function()
        local map = C_Minimap
        local count = map and map.GetNumTrackingTypes and map.GetNumTrackingTypes()
        if map and map.GetTrackingInfo and type(count) == "number" then
            for i = 1, count do
                local a, b, c = map.GetTrackingInfo(i)
                if type(a) == "table" then
                    if a.active == true then info = { name = a.name, icon = a.texture } return end
                elseif c == true then
                    info = { name = a, icon = b }
                    return
                end
            end
        elseif GetNumTrackingTypes and GetTrackingInfo then
            for i = 1, GetNumTrackingTypes() do
                local name, texture, active = GetTrackingInfo(i)
                if active == true then info = { name = name, icon = texture } return end
            end
        end
        if not info and GetTrackingTexture then
            local texture = GetTrackingTexture()
            if texture then info = { icon = texture } end
        end
    end)
    if info and not T.Readable(info.name) then info.name = nil end
    if info and not T.Readable(info.icon) then info.icon = nil end
    if info and not (info.name or info.icon) then return nil end
    return info
end
