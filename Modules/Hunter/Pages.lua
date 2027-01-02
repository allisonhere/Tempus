-- Tempus UI: settings page for the hunter bars and reminders. Only hunters see it.
local _, T = ...
local UI = T.UI
local W, Changed = UI.W, UI.Changed
local H = T.Hunter

local _, class = UnitClass("player")
if class ~= "HUNTER" then return end

local function BarPage(p, key, title, text)
    local cfg = function() return T.db.hunter[key] end
    p:Section(title, text)
    p:Check(cfg, "enabled", "Show the " .. title:lower())
    p:Dropdown(cfg, "direction", "Opens", H.DIRECTIONS)
    p:Slider(cfg, "size", "Button size", 20, 56, 1)
    p:Slider(cfg, "spacing", "Spacing", 0, 12, 1)
    p:Check(cfg, "closeOnUse", "Close after a spell is used")
    if key == "tracking" then
        p:Check(cfg, "finds", "Include Find Herbs, Minerals, Fish and Treasure", "Adds the gathering tracking spells you know to the row.")
    end
    p:Add(W.Button("Reset " .. title:lower() .. " position", function()
        T.db.hunter[key].point = T.CopyTable(H.defaults[key].point)
        T.Movers.ApplyPoint(H.bars[key].handle, T.db.hunter[key])
        Changed()
    end))
end

T:RegisterPage("class", { key = "hunterbars", label = "Hunter bars", order = 1.5, build = function(p)
    local db = function() return T.db.hunter end
    p:Section("Hunter bars", "One small button each for traps, tracking and aspects. Click it to open a row of the spells you know, click a spell to use it. Unlock the UI (top right) to move them. They only show spells you have learned, so each button appears when you learn its first spell.")
    BarPage(p, "traps", "Trap bar", "Immolation, Freezing, Frost, Explosive and Snake Trap. The line on a trap marks the one you set last, and each shows its cooldown.")
    BarPage(p, "aspects", "Aspect bar", "Switch between learned Aspects. The line marks your active Aspect when the game reports it.")
    BarPage(p, "tracking", "Tracking bar", "Track Beasts, Humanoids, Undead, Hidden, Elementals, Demons, Giants and Dragonkin. The line marks the tracking you have on, if the game reports it.")
    p:Section("Reminders")
    p:Check(db, "ammoWarning", "Warn when ammo is low", "A toast when your arrows or shot drop under the number below, and again only after you have restocked.")
    p:Slider(db, "ammoLow", "Low ammo at", 50, 1000, 50)
    p:Check(db, "petReminder", "Remind me when my pet is missing", "A toast a few seconds after you lose or dismiss your pet. Not while mounted, on a taxi, dead or in a vehicle.")
end })
