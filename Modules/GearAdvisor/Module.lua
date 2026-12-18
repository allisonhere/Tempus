-- Gear scores: the module that puts the gear judge where decisions happen (item tooltips, loot rolls, other
-- addons, the group), plus its settings page and the /tempus judge command.
local _, T = ...
local GA = T.GearAdvisor or {}
T.GearAdvisor = GA
local JM = { defaults = { tooltip = true, loot = true, share = true, questRewards = true } }
GA.Module = JM

local REASON_TEXT = {
    NOT_CACHED = "the game has not loaded that item yet; try again in a second",
    NOT_USABLE = "your character cannot use it",
    NOT_EQUIPPABLE = "it is not gear",
    NOT_READY = "Gear Advisor is still loading",
    BAD_LINK = "that is not an item link",
    ERROR = "something went wrong; /tempus log lists errors",
}
JM.REASON_TEXT = REASON_TEXT

-- One chat line for a result: "[Item]  +4.2% as Retribution (replaces [Old Item])".
function JM.Describe(link, result)
    local J = GA.Judge
    local pct = J.PercentText(result.upgradePct)
    local r, g, b = J.PercentColor(result.upgradePct)
    local color = ("|cff%02x%02x%02x"):format(math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
    local out = ("%s  %s%s|r"):format(link, color, pct)
    if result.specName then out = out .. " as " .. result.specName end
    if result.equipped then return out .. " (you wear it)" end
    if result.equippedLink then out = out .. " (replaces " .. result.equippedLink .. ")" end
    if result.note then out = out .. ", " .. result.note:lower() end
    return out
end

-- The item links in a line of chat. A link is wrapped in a color code that differs between clients
-- (|cffa335ee or |cnIQ4:), so the bare link is matched and the wrapping kept when it is there.
local function Links(text)
    local links, from = {}, 1
    while true do
        local s, e = text:find("|Hitem:.-|h%[.-%]|h", from)
        if not s then return links end
        local before = text:sub(from, s - 1)
        local color = before:match("|c%x%x%x%x%x%x%x%x$") or before:match("|cn[^|:]+:$")
        if color and text:sub(e + 1, e + 2) == "|r" then
            links[#links + 1] = color .. text:sub(s, e) .. "|r"
        else
            links[#links + 1] = text:sub(s, e)
        end
        from = e + 1
    end
end

-- /tempus judge <item link>            score it for you
-- /tempus judge raid|party|guild|instance <item link>   ask the group (needs Sharpie's Gear Judge or Tempus)
function JM.Command(rest)
    rest = rest or ""
    local words = { party = "PARTY", raid = "RAID", guild = "GUILD", instance = "INSTANCE_CHAT" }
    local first, remainder = rest:match("^%s*(%a+)%s*(.-)%s*$")
    local channel = first and words[first:lower()]
    local text = channel and remainder or rest
    local links = Links(text)
    if #links == 0 then
        T:Print("usage: |cff%s/tempus judge|r [party|raid|guild|instance] <shift-click an item>", T.accentHex)
        return
    end
    if not (GA.Api and GA.Api.IsReady()) then T:Print("Gear Advisor is not ready yet (it needs a class with scoring weights)."); return end
    if channel then
        if GA.Group and GA.Group.Report then GA.Group.Report(links, channel) else T:Print("group scoring is not available.") end
        return
    end
    for _, link in ipairs(links) do
        local result, reason = GA.Api.ScoreItem(link)
        if result then T:Print("%s", JM.Describe(link, result))
        else T:Print("%s: %s", link, REASON_TEXT[reason] or tostring(reason)) end
    end
end

T:RegisterPage("convenience", { key = "gearjudge", label = "Gear scores", order = 4.15, build = function(p)
    local cfg = function() return T.db.gearjudge end
    p:Section("Gear scores", "Gear Advisor's judgment, everywhere you decide about an item, not just at the auction house. The percent is how much better your whole character gets, by the same stat weights Gear Advisor ranks listings with, for the build chosen under Gear Report > Score gear as. The weights are community estimates, so treat it as a guide.")
    p:Check(cfg, "tooltip", "Show the upgrade percent on item tooltips", "A line under the item: for example +4.2% (green) or -1.3% (red), compared with what you wear in the slot it would take. Items you cannot use show nothing.")
    p:Check(cfg, "loot", "Show the upgrade percent on loot roll windows", "Puts the percent beside the item name on Need / Greed rolls.")
    p:Check(cfg, "questRewards", "Mark the best quest reward", "When a quest lets you choose a reward, the choice that helps your character most is labeled Best with its percent, and other upgrades show their percent. Nothing is marked when no choice is an upgrade. You still pick the reward yourself.")
    p:Check(cfg, "share", "Answer my group's gear score requests", "Tempus and Sharpie's Gear Judge users can ask your group how much an item would help each member. Turn this off to stay silent. Only the item, the percent, the two scores, the slot and your build are sent; nothing else.")
    p:Paragraph("Type /tempus judge <shift-click an item> to score one in chat, or /tempus judge raid <item> to ask the raid (also party, guild and instance). Other addons can read the same scores from TempusGearAdvisorAPI.")
end })

T:NewModule("gearjudge", {
    label = "Gear scores",
    desc = "Upgrade percents on item tooltips and loot rolls, a gear score API for other addons, and group loot scores.",
    defaults = JM.defaults,
    OnEnable = function()
        if GA.Tooltip and GA.Tooltip.Init then GA.Tooltip.Init() end
        if GA.Group and GA.Group.Init then GA.Group.Init() end
        if GA.QuestRewards and GA.QuestRewards.Init then GA.QuestRewards.Init() end
    end,
})
