-- Tempus UI: the info bar, a panel of live data texts (ElvUI's datatexts).
local _, T = ...
local S = T.Style

local DB = { slots = {} }
T.DataBar = DB

local function ToggleBags()
    if T.Bags and T.Bags.Toggle then T.Bags:Toggle("CARRIED")
    elseif ToggleAllBags then ToggleAllBags() end
end

DB.defaults = {
    enabled = true,
    width = 560, height = 22, fontSize = 11,
    slots = { "system", "durability", "bags", "gold", "time", "NONE", "NONE", "NONE" },
    count = 5,
    time24 = true,
    speedUnit = "KMH",
    showSoulShards = true,
    showAmmo = true,
    showMageRunes = true,
    showHealthstoneReminder = true,
    healthstoneOutOfCombat = true,
    point = { "BOTTOM", "UIParent", "BOTTOM", 0, 10 },
}

local function Hex(r, g, b) return ("%02x%02x%02x"):format(r * 255, g * 255, b * 255) end
local function Grade(p)     -- 0..1, green when high
    if p > 0.5 then return Hex(1 - (p - 0.5) * 2 * 0.8, 0.9, 0.3) end
    return Hex(1, 0.2 + p * 1.4, 0.2)
end

----------------------------------------------------------------------------------------
-- Session state
----------------------------------------------------------------------------------------
local sessionStartMoney
local function Money() local m = GetMoney(); return T.Num(m) and m or 0 end

local function FormatMoney(copper, icons)
    copper = math.floor(math.abs(copper))
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    if icons and GetCoinTextureString then return GetCoinTextureString(copper) end
    if g > 0 then return ("|cffffd700%s|rg |cffc7c7cf%d|rs"):format(BreakUpLargeNumbers and BreakUpLargeNumbers(g) or g, s) end
    if s > 0 then return ("|cffc7c7cf%d|rs |cffeda55f%d|rc"):format(s, c) end
    return ("|cffeda55f%d|rc"):format(c)
end

local function SaveGold()
    TempusDB.gold = TempusDB.gold or {}
    local realm = GetRealmName() or "?"
    TempusDB.gold[realm] = TempusDB.gold[realm] or {}
    local _, class = UnitClass("player")
    TempusDB.gold[realm][UnitName("player") or "?"] = { money = Money(), class = class }
end

local function BagSlots()
    local free, total = 0, 0
    local numFree = C_Container and C_Container.GetContainerNumFreeSlots or GetContainerNumFreeSlots
    local numSlots = C_Container and C_Container.GetContainerNumSlots or GetContainerNumSlots
    for bag = 0, (NUM_BAG_SLOTS or 4) do
        local f, fam = numFree(bag)
        local n = numSlots(bag)
        if T.Num(f) and T.Num(n) and (fam == 0 or fam == nil) then
            free, total = free + f, total + n
        end
    end
    return free, total
end

local DURABILITY_SLOTS = { 1, 3, 5, 6, 7, 8, 9, 10, 16, 17, 18 }
local function Durability()
    local lowest, items = 1, {}
    for _, slot in ipairs(DURABILITY_SLOTS) do
        local cur, max = GetInventoryItemDurability(slot)
        if T.Num(cur) and T.Num(max) and max > 0 then
            local p = cur / max
            lowest = math.min(lowest, p)
            items[#items + 1] = { slot = slot, p = p }
        end
    end
    return lowest, items
end

----------------------------------------------------------------------------------------
-- Data texts: text() -> string, tooltip(tt), click(button), interval (seconds, optional)
----------------------------------------------------------------------------------------
DB.texts = {}
local function Add(key, label, def) def.label = label; DB.texts[key] = def end

Add("time", "Time", {
    interval = 1,
    text = function()
        local h, m = tonumber(date("%H")), tonumber(date("%M"))
        if DB.db.time24 then return ("%02d:%02d"):format(h, m) end
        return ("%d:%02d |cff%s%s|r"):format((h % 12 == 0) and 12 or h % 12, m, T.accentHex, h < 12 and "am" or "pm")
    end,
    tooltip = function(tt)
        tt:AddLine("Time", 1, 1, 1)
        tt:AddDoubleLine("Local", date("%H:%M"), 0.7, 0.75, 0.8, 1, 1, 1)
        if GetGameTime then
            local h, m = GetGameTime()
            if T.Num(h) and T.Num(m) then tt:AddDoubleLine("Realm", ("%02d:%02d"):format(h, m), 0.7, 0.75, 0.8, 1, 1, 1) end
        end
        tt:AddDoubleLine("Played this session", SecondsToTime and SecondsToTime(GetTime() - DB.loginTime) or "", 0.7, 0.75, 0.8, 1, 1, 1)
        tt:AddLine(" ")
        tt:AddLine("Click: calendar / clock", 0.5, 0.8, 1)
    end,
    click = function()
        if ToggleCalendar then pcall(ToggleCalendar) elseif TimeManager_Toggle then pcall(TimeManager_Toggle) end
    end,
})

Add("system", "FPS & Latency", {
    interval = 1,
    text = function()
        local fps = math.floor(GetFramerate() + 0.5)
        local _, _, home, world = GetNetStats()
        local ms = math.max(T.Num(home) and home or 0, T.Num(world) and world or 0)
        local fc = Grade(math.min(fps / 60, 1))
        local mc = Grade(1 - math.min(ms / 300, 1))
        return ("|cff%s%d|r fps  |cff%s%d|r ms"):format(fc, fps, mc, ms)
    end,
    tooltip = function(tt)
        tt:AddLine("System", 1, 1, 1)
        local _, _, home, world = GetNetStats()
        tt:AddDoubleLine("Home latency", ("%d ms"):format(T.Num(home) and home or 0), 0.7, 0.75, 0.8, 1, 1, 1)
        tt:AddDoubleLine("World latency", ("%d ms"):format(T.Num(world) and world or 0), 0.7, 0.75, 0.8, 1, 1, 1)
        if not InCombatLockdown() and UpdateAddOnMemoryUsage and GetAddOnMemoryUsage then
            UpdateAddOnMemoryUsage()
            local list, total = {}, 0
            local num = (C_AddOns and C_AddOns.GetNumAddOns or GetNumAddOns)()
            for i = 1, num do
                local mem = GetAddOnMemoryUsage(i)
                if T.Num(mem) and mem > 0 then
                    total = total + mem
                    local name = (C_AddOns and C_AddOns.GetAddOnInfo or GetAddOnInfo)(i)
                    list[#list + 1] = { name, mem }
                end
            end
            table.sort(list, function(a, b) return a[2] > b[2] end)
            tt:AddLine(" ")
            tt:AddDoubleLine("Addon memory", ("%.1f MB"):format(total / 1024), 1, 1, 1, 1, 1, 1)
            for i = 1, math.min(8, #list) do
                local m = list[i][2]
                tt:AddDoubleLine(list[i][1], m > 1024 and ("%.1f MB"):format(m / 1024) or ("%d KB"):format(m), 0.7, 0.75, 0.8, 1, 1, 1)
            end
            tt:AddLine(" ")
            tt:AddLine("Click: free unused memory", 0.5, 0.8, 1)
        end
    end,
    click = function()
        if InCombatLockdown() then return end
        local before = collectgarbage("count")
        collectgarbage("collect")
        T:Print("freed %.1f MB.", (before - collectgarbage("count")) / 1024)
    end,
})

Add("durability", "Durability", {
    events = { "UPDATE_INVENTORY_DURABILITY", "PLAYER_EQUIPMENT_CHANGED" },
    text = function()
        local p = Durability()
        return ("Armor |cff%s%d%%|r"):format(Grade(p), math.floor(p * 100 + 0.5))
    end,
    tooltip = function(tt)
        tt:AddLine("Durability", 1, 1, 1)
        local _, items = Durability()
        table.sort(items, function(a, b) return a.p < b.p end)
        for _, it in ipairs(items) do
            local link = GetInventoryItemLink("player", it.slot)
            local name = link and GetItemInfo(link) or ("Slot " .. it.slot)
            tt:AddDoubleLine(name, ("|cff%s%d%%|r"):format(Grade(it.p), math.floor(it.p * 100 + 0.5)), 0.8, 0.8, 0.8)
        end
        tt:AddLine(" ")
        tt:AddLine("Click: character sheet", 0.5, 0.8, 1)
    end,
    -- The character sheet errors when Tempus's own click code opens it (see CreateSlot), so a secure
    -- button clicks the micro menu's Character button instead; the Lua click is the fallback.
    secure = "CharacterMicroButton",
    click = function() if ToggleCharacter then ToggleCharacter("PaperDollFrame") end end,
})

Add("bags", "Bag Space", {
    events = { "BAG_UPDATE_DELAYED", "BAG_UPDATE" },
    text = function()
        local free, total = BagSlots()
        return ("Bags |cff%s%d|r/%d"):format(Grade(total > 0 and free / total or 1), free, total)
    end,
    tooltip = function(tt)
        local free, total = BagSlots()
        tt:AddLine("Bags", 1, 1, 1)
        tt:AddDoubleLine("Free", free, 0.7, 0.75, 0.8, 1, 1, 1)
        tt:AddDoubleLine("Used", total - free, 0.7, 0.75, 0.8, 1, 1, 1)
        tt:AddLine(" ")
        tt:AddLine("Click: open bags", 0.5, 0.8, 1)
    end,
    click = ToggleBags,
})

Add("gold", "Gold", {
    events = { "PLAYER_MONEY" },
    text = function()
        SaveGold()
        return FormatMoney(Money())
    end,
    tooltip = function(tt)
        tt:AddLine("Gold", 1, 1, 1)
        local diff = Money() - (sessionStartMoney or Money())
        tt:AddDoubleLine("This session", (diff < 0 and "|cffff6060-|r" or "|cff60ff60+|r") .. FormatMoney(diff), 0.7, 0.75, 0.8)
        local realm = GetRealmName() or "?"
        local total = 0
        tt:AddLine(" ")
        tt:AddLine("Characters on " .. realm, 1, 1, 1)
        for name, info in pairs((TempusDB.gold or {})[realm] or {}) do
            local r, g, b = S.ClassColor(info.class)
            tt:AddDoubleLine(name, FormatMoney(info.money), r, g, b)
            total = total + info.money
        end
        tt:AddDoubleLine("Total", FormatMoney(total), 1, 1, 1)
        tt:AddLine(" ")
        tt:AddLine("Click: open bags", 0.5, 0.8, 1)
    end,
    click = ToggleBags,
})

Add("coords", "Coordinates", {
    interval = 0.2,
    text = function()
        local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
        local pos = T.Num(map) and C_Map.GetPlayerMapPosition(map, "player")
        local x, y
        if pos then x, y = pos:GetXY() end
        if T.Num(x) and T.Num(y) and (x > 0 or y > 0) then return ("%.1f, %.1f"):format(x * 100, y * 100) end
        return "--, --"
    end,
    click = function() if ToggleWorldMap then ToggleWorldMap() end end,
})

-- Movement speed as a bonus over the base run speed of 7 yards a second: a 60% mount reads +60%.
-- `speeds` is what GetUnitSpeed("player") gives: current, run, flight, swim. The speed that applies is the
-- flight speed when flying, the swim speed when swimming, otherwise the run speed.
local BASE_SPEED = 7
function DB.SpeedBonus(speeds, flying, swimming)
    local v = flying and speeds[3] or swimming and speeds[4] or speeds[2]
    if not T.Num(v) or v <= 0 then return nil end
    return math.floor((v / BASE_SPEED - 1) * 100 + 0.5)
end

local function PlayerSpeeds()
    if not GetUnitSpeed then return {} end
    local current, run, flight, swim = GetUnitSpeed("player")
    return { current, run, flight, swim }
end

function DB.SpeedReadout(current, unit)
    if unit == "PERCENT" then return "" end
    if not T.Num(current) or current < 0 then return " --" end
    -- WoW reports yards per second; one yard is 0.9144 metres.
    if unit == "MPH" then return (" %.1f mph"):format(current * 3600 / 1760) end
    return (" %.1f km/h"):format(current * 0.9144 * 3.6)
end

Add("speed", "Movement speed", {
    interval = 0.5,
    text = function()
        local speeds = PlayerSpeeds()
        local bonus = DB.SpeedBonus(speeds, IsFlying and IsFlying(), IsSwimming and IsSwimming())
        if not bonus then return "--" end
        return ("|cff%s%+d%%|r%s"):format(bonus > 0 and T.accentHex or "8a93a0", bonus,
            DB.SpeedReadout(speeds[1], DB.db and DB.db.speedUnit or DB.defaults.speedUnit))
    end,
    tooltip = function(tt)
        tt:AddLine("Movement speed", 1, 1, 1)
        local speeds = PlayerSpeeds()
        for i, label in ipairs({ "Run", "Flight", "Swim" }) do
            local v = speeds[i + 1]
            if T.Num(v) and v > 0 then
                tt:AddDoubleLine(label, ("%+d%%"):format(math.floor((v / BASE_SPEED - 1) * 100 + 0.5)), 0.7, 0.75, 0.8, 1, 1, 1)
            end
        end
        tt:AddLine("A percent over the base run speed of 7 yards a second.", 0.5, 0.55, 0.6, true)
    end,
})

Add("xp", "Experience", {
    events = { "PLAYER_XP_UPDATE", "UPDATE_EXHAUSTION", "PLAYER_LEVEL_UP" },
    text = function()
        local cur, max = UnitXP("player"), UnitXPMax("player")
        if not (T.Num(cur) and T.Num(max)) or max == 0 then return "XP --" end
        local rest = GetXPExhaustion()
        local r = T.Num(rest) and rest > 0 and (" |cff4fa3ff+%d%%|r"):format(math.floor(rest / max * 100)) or ""
        return ("XP |cff%s%.1f%%|r%s"):format(T.accentHex, cur / max * 100, r)
    end,
    tooltip = function(tt)
        local cur, max = UnitXP("player"), UnitXPMax("player")
        tt:AddLine("Experience", 1, 1, 1)
        if T.Num(cur) and T.Num(max) and max > 0 then
            tt:AddDoubleLine("Current", ("%s / %s"):format(BreakUpLargeNumbers and BreakUpLargeNumbers(cur) or cur, BreakUpLargeNumbers and BreakUpLargeNumbers(max) or max), 0.7, 0.75, 0.8, 1, 1, 1)
            tt:AddDoubleLine("To level", max - cur, 0.7, 0.75, 0.8, 1, 1, 1)
            local rest = GetXPExhaustion()
            if T.Num(rest) and rest > 0 then tt:AddDoubleLine("Rested", rest, 0.7, 0.75, 0.8, 0.3, 0.65, 1) end
        end
    end,
})

Add("friends", "Friends", {
    events = { "FRIENDLIST_UPDATE", "BN_FRIEND_ACCOUNT_ONLINE", "BN_FRIEND_ACCOUNT_OFFLINE" },
    text = function()
        local n = C_FriendList and C_FriendList.GetNumOnlineFriends and C_FriendList.GetNumOnlineFriends() or 0
        local bn = BNGetNumFriends and select(2, BNGetNumFriends()) or 0
        return ("Friends |cff%s%d|r"):format(T.accentHex, (T.Num(n) and n or 0) + (T.Num(bn) and bn or 0))
    end,
    click = function() if ToggleFriendsFrame then ToggleFriendsFrame(1) end end,
})

Add("guild", "Guild", {
    events = { "GUILD_ROSTER_UPDATE", "PLAYER_GUILD_UPDATE" },
    text = function()
        if not IsInGuild() then return "No guild" end
        local _, online = GetNumGuildMembers()
        return ("Guild |cff%s%d|r"):format(T.accentHex, T.Num(online) and online or 0)
    end,
    click = function() if ToggleGuildFrame then ToggleGuildFrame() elseif ToggleFriendsFrame then ToggleFriendsFrame(3) end end,
})

Add("zone", "Zone", {
    events = { "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA" },
    text = function()
        local sub = GetSubZoneText and GetSubZoneText() or ""
        return sub ~= "" and sub or (GetZoneText and GetZoneText() or "")
    end,
    click = function() if ToggleWorldMap then ToggleWorldMap() end end,
})

-- Ammunition: arrows and shot, counted apart. A count turns amber when it is running low.
local LOW_AMMO = 200
local PROJECTILE, ARROW, BULLET = 6, 2, 3      -- item class and its two subclasses

-- Arrows and shot carried in the bags, or nil when the bags cannot be read.
function DB.AmmoCarried()
    local C = C_Container
    local instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    if not (C and C.GetContainerNumSlots and C.GetContainerItemInfo and instant) then return nil end
    local arrows, shot = 0, 0
    for bag = 0, NUM_BAG_SLOTS or 4 do
        local slotsOK, slots = pcall(C.GetContainerNumSlots, bag)
        for slot = 1, slotsOK and T.Num(slots) and slots or 0 do
            local ok, info = pcall(C.GetContainerItemInfo, bag, slot)
            if ok and type(info) == "table" and T.Num(info.itemID) then
                local known, _, _, _, _, _, class, sub = pcall(instant, info.itemID)
                if known and class == PROJECTILE then
                    local n = T.Num(info.stackCount) and info.stackCount or 1
                    if sub == ARROW then arrows = arrows + n elseif sub == BULLET then shot = shot + n end
                end
            end
        end
    end
    return arrows, shot
end

-- The count in the ammo slot: used when the bags show no ammunition.
function DB.AmmoCount()
    local ammoSlot = 0
    local slotInfo = (C_PaperDollInfo and C_PaperDollInfo.GetInventorySlotInfo) or GetInventorySlotInfo
    local slotOK, slot = pcall(slotInfo, "AmmoSlot")
    if slotOK and T.Num(slot) then ammoSlot = slot end
    local ok, count = pcall(GetInventoryItemCount, "player", ammoSlot)
    if not ok or not T.Num(count) then return end
    -- The inventory count API can return one for an empty slot.
    if count == 1 then
        local textureOK, texture = pcall(GetInventoryItemTexture, "player", ammoSlot)
        if not textureOK or T.issecret(texture) then return end
        if not texture then return 0 end
    end
    return count
end

local function AmmoText(count)
    return ("|cff%s%s|r"):format(count and count < LOW_AMMO and "ffbf62" or T.accentHex, count or "--")
end

-- What to show as { { label, count }, ... }: arrows and shot when both are carried, else the one kind as "Ammo".
function DB.AmmoParts()
    local arrows, shot = DB.AmmoCarried()
    if arrows and arrows > 0 and shot > 0 then return { { "Arrows", arrows }, { "Shot", shot } } end
    local carried = (arrows or 0) + (shot or 0)
    return { { "Ammo", carried > 0 and carried or DB.AmmoCount() } }
end

Add("ammo", "Ammo", {
    events = { "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "UNIT_INVENTORY_CHANGED" },
    text = function()
        local out = {}
        for i, part in ipairs(DB.AmmoParts()) do out[i] = part[1] .. " " .. AmmoText(part[2]) end
        return table.concat(out, "  ")
    end,
    tooltip = function(tt)
        tt:AddLine("Ammunition", 1, 1, 1)
        for _, part in ipairs(DB.AmmoParts()) do
            tt:AddDoubleLine(part[1] == "Ammo" and "Remaining" or part[1], part[2] or "--", 0.7, 0.75, 0.8, 1, 1, 1)
        end
        tt:AddLine(" ")
        tt:AddLine("A count turns amber below " .. LOW_AMMO, 0.5, 0.8, 1)
    end,
})

local SOUL_SHARD_ITEM_ID = 6265
local TELEPORT_RUNE, PORTAL_RUNE = 17031, 17032
local LOW_MAGE_RUNES = 2
local HEALTHSTONE_SPELLS = { 6201, 6202, 5699, 11729, 11730 }
local HEALTHSTONE_ITEMS = {
    5512, 5511, 5509, 5510, 9421,
    19004, 19005, 19006, 19007, 19008, 19009, 19010, 19011, 19012, 19013,
}
local HEALTHSTONE_EVENTS = {
    BAG_UPDATE_DELAYED = true, SPELLS_CHANGED = true,
    PLAYER_REGEN_ENABLED = true, PLAYER_REGEN_DISABLED = true, PLAYER_ENTERING_WORLD = true,
}

local function CarriedCount(itemID)
    local countItem = (C_Item and C_Item.GetItemCount) or GetItemCount
    local ok, count = pcall(countItem, itemID)
    if ok and T.Num(count) then return count end
end

local function CountText(count, lowAt)
    local color = count and lowAt and count < lowAt and "ffbf62" or T.accentHex
    return ("|cff%s%s|r"):format(color, count or "—")
end

local classReadouts = {
    HUNTER = DB.texts.ammo,
    WARLOCK = {
        setting = "showSoulShards",
        events = { "BAG_UPDATE_DELAYED" },
        text = function() return "Shards " .. CountText(CarriedCount(SOUL_SHARD_ITEM_ID)) end,
        tooltip = function(tt)
            tt:AddLine("Soul Shards", 1, 1, 1)
            tt:AddDoubleLine("Carried", CarriedCount(SOUL_SHARD_ITEM_ID) or "—", 0.7, 0.75, 0.8, 1, 1, 1)
        end,
    },
    MAGE = {
        setting = "showMageRunes",
        events = { "BAG_UPDATE_DELAYED" },
        text = function()
            return ("Runes %s / %s"):format(CountText(CarriedCount(TELEPORT_RUNE), LOW_MAGE_RUNES),
                CountText(CarriedCount(PORTAL_RUNE), LOW_MAGE_RUNES))
        end,
        tooltip = function(tt)
            tt:AddLine("Mage runes", 1, 1, 1)
            tt:AddDoubleLine("Rune of Teleportation", CarriedCount(TELEPORT_RUNE) or "—", 0.7, 0.75, 0.8, 1, 1, 1)
            tt:AddDoubleLine("Rune of Portals", CarriedCount(PORTAL_RUNE) or "—", 0.7, 0.75, 0.8, 1, 1, 1)
        end,
    },
}

-- Keep the exact reagent rank selected by the player, even if other ranks are in the bags.
DB.supplies = {
    { "Druid", {
        {17034, "Maple Seed", "Seeds"}, {17035, "Stranglethorn Seed", "Seeds"},
        {17036, "Ashwood Seed", "Seeds"}, {17037, "Hornbeam Seed", "Seeds"},
        {17038, "Ironwood Seed", "Seeds"}, {17021, "Wild Berries", "Berries"},
        {17026, "Wild Thornroot", "Roots"},
    } },
    { "Paladin", { {21177, "Symbol of Kings", "Kings"}, {17033, "Symbol of Divinity", "Divinity"} } },
    { "Priest", { {17028, "Holy Candle", "Holy"}, {17029, "Sacred Candle", "Sacred"} } },
    { "Rogue", { {5140, "Flash Powder", "Flash"}, {5530, "Blinding Powder", "Blind"} } },
    { "Shaman", { {17030, "Ankh", "Ankhs"}, {17058, "Fish Oil", "Oil"} } },
    { "Warrior", {
        {5631, "Rage Potion", "Rage"}, {5633, "Great Rage Potion", "Rage"},
        {13442, "Mighty Rage Potion", "Rage"},
    } },
}

local function SupplyReadout(item, threshold)
    return {
        events = { "BAG_UPDATE_DELAYED" },
        text = function()
            return item[3] .. " " .. CountText(CarriedCount(item[1]), DB.db[threshold])
        end,
        tooltip = function(tt)
            tt:AddLine(item[2], 1, 1, 1)
            tt:AddDoubleLine("In bags", CarriedCount(item[1]) or "—")
            tt:AddLine("Amber below " .. DB.db[threshold], 1, 0.75, 0.38)
        end,
    }
end

local suppliesByClass = {}
for _, supply in ipairs(DB.supplies) do
    local name, items = supply[1], supply[2]
    supply.key, supply.threshold = "supply" .. name, "lowSupply" .. name
    DB.defaults[supply.key], DB.defaults[supply.threshold] = 0, 5
    supply.choices, supply.readouts = { {0, "Off"} }, {}
    for _, item in ipairs(items) do
        table.insert(supply.choices, {item[1], item[2]})
        supply.readouts[item[1]] = SupplyReadout(item, supply.threshold)
    end
    suppliesByClass[name:upper()] = supply
end

local function NeedsHealthstone()
    local knownSpell = (C_SpellBook and C_SpellBook.IsSpellKnown) or IsPlayerSpell or IsSpellKnown
    local learned = false
    for _, spellID in ipairs(HEALTHSTONE_SPELLS) do
        local ok, known = pcall(knownSpell, spellID)
        if ok and not T.issecret(known) and known then learned = true break end
    end
    if not learned then return false end
    for _, itemID in ipairs(HEALTHSTONE_ITEMS) do
        local count = CarriedCount(itemID)
        if count == nil or count > 0 then return false end
    end
    return true
end

local function UpdateHealthstone()
    local db = DB.db
    DB.healthstoneReminder:SetShown(DB.watchHealthstone
        and (not db.healthstoneOutOfCombat or not InCombatLockdown()) and NeedsHealthstone())
end

function DB:TextList()
    local list = { { "NONE", "Empty" } }
    for key, def in pairs(DB.texts) do list[#list + 1] = { key, def.label } end
    table.sort(list, function(a, b) return a[1] == "NONE" or (b[1] ~= "NONE" and a[2] < b[2]) end)
    return list
end

----------------------------------------------------------------------------------------
-- Bar
----------------------------------------------------------------------------------------
local function UpdateSlot(slot)
    local def = slot.def
    if not def then slot.text:SetText("") return end
    local ok, text = pcall(def.text)
    slot.text:SetText(ok and text or "")
end

local function SlotEnter(slot)
    local def = slot.def
    if not def or not def.tooltip then return end
    GameTooltip:SetOwner(slot, "ANCHOR_TOP", 0, 4)
    GameTooltip:ClearLines()
    pcall(def.tooltip, GameTooltip)
    GameTooltip:Show()
end

-- A Blizzard window opened from Tempus's click code runs tainted, and Blizzard's own code then errors on
-- values the game keeps secret (the character sheet's health bar text). A secure button runs its macro
-- untainted, so a slot whose text def names a Blizzard button in `secure` is covered by a secure
-- overlay that clicks that button. Secure attributes cannot change in combat, so they wait for it to end.
local function ApplySecure(slot)
    local def = slot.def
    local name = def and def.secure
    local secured = name and _G[name] and true or false
    slot.click.secured = secured
    slot.click:SetAttribute("type", secured and "macro" or nil)
    slot.click:SetAttribute("macrotext", secured and ("/click " .. name) or nil)
end

local function CreateSlot(i)
    local slot = CreateFrame("Button", nil, DB.bar)
    local click = CreateFrame("Button", nil, slot, "SecureActionButtonTemplate")
    click:SetAllPoints(slot)
    click:RegisterForClicks("AnyUp")
    click:SetAttribute("useOnKeyDown", false)
    slot.click = click
    slot.text = slot:CreateFontString(nil, "OVERLAY")
    slot.text:SetPoint("CENTER")
    slot.text:SetWordWrap(false)
    slot.sep = S.Tex(slot, "ARTWORK", { 1, 1, 1, 0.08 })
    slot.sep:SetWidth(1)
    slot.sep:SetPoint("TOPLEFT", 0, -4)
    slot.sep:SetPoint("BOTTOMLEFT", 0, 4)
    slot.hl = S.Tex(click, "HIGHLIGHT", { 1, 1, 1, 0.05 })
    slot.hl:SetAllPoints()
    click:SetScript("OnEnter", function() SlotEnter(slot) end)
    click:SetScript("OnLeave", function() GameTooltip:Hide() end)
    click:HookScript("PostClick", function(self, button)
        local def = slot.def
        if def and def.click and not self.secured then pcall(def.click, button) end
        UpdateSlot(slot)
    end)
    slot.elapsed = 0
    slot:SetScript("OnUpdate", T:Wrap("infobar.slots", function(self, elapsed)
        local def = self.def
        if not def or not def.interval then return end
        self.elapsed = self.elapsed + elapsed
        if self.elapsed >= def.interval then
            self.elapsed = 0
            UpdateSlot(self)
        end
    end))
    DB.slots[i] = slot
    return slot
end

-- The secure overlay makes its slot, and the bar the slot sits on, protected: the game refuses to show,
-- hide, move or size them in combat. So that part of a refresh waits for combat to end.
local function Layout()
    local db = DB.db
    local bar = DB.bar
    bar:SetShown(db.enabled)
    if not db.enabled then return end
    bar:SetSize(db.width, db.height)
    T.Movers.ApplyPoint(bar, db)
    local n = DB.visibleCount
    local w = db.width / n
    for i = 1, 9 do
        local slot = DB.slots[i]
        if i <= n then
            slot:ClearAllPoints()
            slot:SetPoint("TOPLEFT", bar, "TOPLEFT", (i - 1) * w, 0)
            slot:SetSize(w, db.height)
            ApplySecure(slot)
            slot:Show()
        else
            slot:Hide()
        end
    end
end

local function Texts()
    local db = DB.db
    local n = math.max(1, math.min(db.count, 8))
    local _, class = UnitClass("player")
    local readout = classReadouts[class]
    local supply = suppliesByClass[class]
    if supply then
        readout = supply.readouts[db[supply.key]]
    elseif class == "HUNTER" then
        if not db.showAmmo then readout = nil end
        for i = 1, n do
            if db.slots[i] == "ammo" then readout = nil end
        end
    elseif readout and not db[readout.setting] then
        readout = nil
    end
    DB.visibleCount = n + (readout and 1 or 0)
    local w = db.width / DB.visibleCount
    for i = 1, DB.visibleCount do
        local slot = DB.slots[i]
        slot.key = i <= n and db.slots[i] or "NONE"
        slot.def = i > n and readout or DB.texts[slot.key]
        slot.sep:SetShown(i > 1)
        S.ApplyFont(slot.text, db.fontSize, nil, "NONE")
        slot.text:SetWidth(w - 6)
        UpdateSlot(slot)
    end
    -- Event-driven texts refresh on their events.
    DB.events:UnregisterAllEvents()
    for i = 1, DB.visibleCount do
        local def = DB.slots[i].def
        for _, e in ipairs(def and def.events or {}) do pcall(DB.events.RegisterEvent, DB.events, e) end
    end
    DB.events:RegisterEvent("PLAYER_ENTERING_WORLD")
    if DB.watchHealthstone then
        for event in pairs(HEALTHSTONE_EVENTS) do DB.events:RegisterEvent(event) end
    end
end

function DB:Refresh()
    local _, class = UnitClass("player")
    DB.watchHealthstone = DB.db.enabled and class == "WARLOCK" and DB.db.showHealthstoneReminder
    UpdateHealthstone()
    if DB.db.enabled then
        Texts()
    else
        DB.visibleCount = 0
        DB.events:UnregisterAllEvents()
    end
    T:RunOOC(Layout, "databar.layout")
end

T:NewModule("databar", {
    label = "Info Bar",
    desc = "A panel of live info: time, FPS and latency, durability, bag space, gold across characters, coordinates, XP, friends and guild.",
    defaults = DB.defaults,
    OnEnable = function()
        DB.db = T.db.databar
        DB.loginTime = GetTime()
        sessionStartMoney = Money()
        local bar = CreateFrame("Frame", "TempusInfoBar", UIParent)
        bar:SetFrameStrata("LOW")
        S.Backdrop(bar)
        DB.bar = bar
        local reminder = S.Text(bar, 11, { 1, 0.75, 0.38 }, "OUTLINE")
        reminder:SetPoint("BOTTOMRIGHT", bar, "TOPRIGHT", -4, 4)
        reminder:SetText("Missing Healthstone")
        DB.healthstoneReminder = reminder
        DB.events = CreateFrame("Frame")
        for i = 1, 9 do CreateSlot(i) end
        DB.events:SetScript("OnEvent", function(_, event)
            for i = 1, DB.visibleCount do UpdateSlot(DB.slots[i]) end
            if DB.watchHealthstone and HEALTHSTONE_EVENTS[event] then UpdateHealthstone() end
        end)
        T.Movers:Register(bar, {
            label = "Info Bar", page = "databar", secure = true,
            cfg = function() return DB.db end,
            corner = function() return DB.db.point[1] end,
            enabled = function() return DB.db.enabled end,
        })
        DB:Refresh()
    end,
    OnSettings = function()
        DB.db = T.db.databar
        DB:Refresh()
    end,
})
