local _, T = ...

local function BuildAggroMeter(p)
    local cfg = function() return T.db.aggrometer end
    p:Section("Aggro meter", "Shows how close you and your pet are to pulling aggro on your current target. The Aggro label marks who is holding threat. The Pet row hides when you have no active pet. A dash means the client has no percentage to display. Unlock the UI to move the meter. Clear your target while unlocked and out of combat to see sample bars.")
    p:Check(cfg, "enabled", "Show the aggro meter")
    p:Slider(cfg, "width", "Width", 140, 320, 1)
end

T:RegisterPage("class", { key = "hunter", label = "Hunter", order = 1, build = BuildAggroMeter })
T:RegisterPage("class", { key = "warlock", label = "Warlock", order = 2, build = function(p)
    BuildAggroMeter(p)
    p:Section("Info Bar")
    p:Check(function() return T.db.databar end, "showSoulShards", "Show Soul Shards on the Info Bar")
end })
