-- Tempus UI: hunter module. The trap, tracking and aspect bars (Bars.lua), the ammo and pet reminders (Comforts.lua) and
-- the settings page (Pages.lua) are loaded around this; Spells.lua holds the lists.
local _, T = ...
local H = T.Hunter

local function Bar(x, extra)
    local bar = {
        enabled = true, direction = "UP", size = 32, spacing = 4, closeOnUse = true,
        point = { "BOTTOM", "UIParent", "BOTTOM", x, 42 },
    }
    for k, v in pairs(extra or {}) do bar[k] = v end
    return bar
end

H.defaults = {
    traps = Bar(-270),
    tracking = Bar(-310, { finds = true }),
    aspects = Bar(-350),
    ammoWarning = true,
    ammoLow = 200,
    petReminder = false,
}

T:NewModule("hunter", {
    label = "Hunter",
    desc = "Hunters: trap, tracking and aspect bars that open with a click, and reminders for low ammo and a missing pet.",
    defaults = H.defaults,
    OnEnable = function()
        local _, class = UnitClass("player")
        if class ~= "HUNTER" then return end
        H.db = T.db.hunter
        H:EnableBars()
        H.Comforts:Enable()
    end,
    OnSettings = function()
        if H.db and H.bars.traps then H:Apply() end
    end,
})
