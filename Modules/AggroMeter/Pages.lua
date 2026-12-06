local _, T = ...
local function InfoBarConfig() return T.db.databar end
local function PetConfig() return T.db.unitframes.units.pet end

local function BuildAggroMeter(p)
    local cfg = function() return T.db.aggrometer end
    p:Section("Aggro meter", "See how close you and your pet are to pulling aggro. The bars shift from green to amber at 65% and red at 90%. The meter follows your pet's pull when you have no threat on your selected target. Aggro marks who is holding threat. Targeted shows who the enemy is facing when its threat data is unavailable. Unlock the UI to move the meter. Clear your target while unlocked and out of combat to see sample bars.")
    p:Check(cfg, "enabled", "Show the aggro meter")
    p:Slider(cfg, "width", "Width", 140, 320, 1)
end

T:RegisterPage("class", { key = "hunter", label = "Hunter", order = 1, build = function(p)
    BuildAggroMeter(p)
    p:Section("Info Bar")
    p:Check(InfoBarConfig, "showAmmo", "Show ammunition on the Info Bar", "The count turns amber below 200.")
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
    p:Section("Info Bar")
    p:Check(InfoBarConfig, "showMageRunes", "Show teleport and portal runes on the Info Bar", "A rune count turns amber when you have fewer than two.")
end })
