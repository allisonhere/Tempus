local _, T = ...
local function InfoBarConfig() return T.db.databar end
local function PetConfig() return T.db.unitframes.units.pet end

local function BuildAggroMeter(p)
    local cfg = function() return T.db.aggrometer end
    p:Section("Aggro meter", "Shared across this profile. Shows how close you and your pet are to pulling aggro on your current target. The bars are green below 65%, amber from 65% and red from 90%. The Aggro label marks who is holding threat. The Pet row hides when you have no active pet. A dash means the client has no percentage to display. Unlock the UI to move the meter. Clear your target while unlocked and out of combat to see sample bars.")
    p:Check(cfg, "enabled", "Show the aggro meter")
    p:Slider(cfg, "width", "Width", 140, 320, 1)
end

T:RegisterPage("class", { key = "hunter", label = "Hunter", order = 1, build = function(p)
    BuildAggroMeter(p)
    p:Section("Info Bar")
    p:Check(InfoBarConfig, "showAmmo", "Append ammunition to the Info Bar", "The count turns amber below 200.")
    p:Section("Pet frame")
    p:Check(PetConfig, "showHappiness", "Show pet happiness on the Tempus pet frame")
end })

T:RegisterPage("class", { key = "warlock", label = "Warlock", order = 2, build = function(p)
    BuildAggroMeter(p)
    p:Section("Info Bar")
    p:Check(InfoBarConfig, "showSoulShards", "Show Soul Shards on the Info Bar")
    p:Check(InfoBarConfig, "showHealthstoneReminder", "Remind me when I have no Healthstone")
    local combat = p:Check(InfoBarConfig, "healthstoneOutOfCombat", "Show the Healthstone reminder only out of combat")
    combat.enabledIf = function() return T.db.databar.showHealthstoneReminder end
end })

T:RegisterPage("class", { key = "mage", label = "Mage", order = 3, build = function(p)
    BuildAggroMeter(p)
    p:Section("Info Bar")
    p:Check(InfoBarConfig, "showMageRunes", "Show teleport and portal runes on the Info Bar", "A rune count turns amber when you have fewer than two.")
end })

for index, supply in ipairs(T.DataBar.supplies) do
    local name = supply[1]
    T:RegisterPage("class", { key = name:lower(), label = name, order = 3 + index, build = function(p)
        p:Section("Info Bar", "Count one item in your bags. Hover over the count to see its full name. Choose Off to remove it.")
        p:Dropdown(InfoBarConfig, supply.key, name .. " supply", supply.choices)
        p:Slider(InfoBarConfig, supply.threshold, "Turn amber below", 1, 40, 1)
        BuildAggroMeter(p)
    end })
end
