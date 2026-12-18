-- /tempus judge: finding the item links in what was typed, scoring them, asking the group.
local printed, scored, reported = {}, {}, nil
local T = { accentHex = "ff8800", GearAdvisor = {} }
function T:Print(fmt, ...) printed[#printed + 1] = select("#", ...) > 0 and fmt:format(...) or fmt end
function T:RegisterPage() end
function T:NewModule() end
T.GearAdvisor.Judge = {
    PercentText = function(p) return ("%+.1f%%"):format(p) end,
    PercentColor = function() return 0, 1, 0 end,
}
T.GearAdvisor.Api = {
    IsReady = function() return true end,
    ScoreItem = function(link)
        scored[#scored + 1] = link
        if link:find("item:9", 1, true) then return nil, "NOT_USABLE" end
        return { upgradePct = 4.2, specName = "Fury" }
    end,
}
T.GearAdvisor.Group = { Report = function(links, channel) reported = { links = links, channel = channel } end }
assert(loadfile("Modules/GearAdvisor/Module.lua"))("Tempus", T)
local JM = T.GearAdvisor.Module

local function Judge(text)
    printed, scored, reported = {}, {}, nil
    JM.Command(text)
    return printed[1]
end

-- A link colored the old way, by hex code.
local old = "|cffa335ee|Hitem:1::::::::60|h[Old Style]|h|r"
assert(Judge(old):find("+4.2%", 1, true) and scored[1] == old, "a hex-colored link is scored")
-- The newer client colors links by quality name. The link is still found, and printed as it was typed.
local new = "|cnIQ4:|Hitem:2::::::::60|h[New Style]|h|r"
local line = Judge(new)
assert(#scored == 1 and scored[1] == new, "a quality-colored link is scored, got " .. tostring(scored[1]))
assert(line:find(new, 1, true) and line:find("+4.2%", 1, true) and line:find("as Fury", 1, true), line)
-- A link with no color at all.
local bare = "|Hitem:3::::::::60|h[Bare]|h"
Judge(bare)
assert(scored[1] == bare, "a bare link is scored")
-- Color that belongs to other text is not taken for the link's.
Judge("|cff00ff00look:|r " .. bare)
assert(scored[1] == bare, "got " .. tostring(scored[1]))
-- Several links, of both kinds, with words between them.
Judge(new .. " or " .. old .. "?")
assert(#scored == 2 and scored[1] == new and scored[2] == old, "every link on the line")
-- An item that cannot be scored says why.
assert(Judge("|cnIQ3:|Hitem:9::::::::60|h[Cloth Hat]|h|r"):find("your character cannot use it", 1, true))

-- Asking the group.
Judge("raid " .. new .. " " .. old)
assert(reported and reported.channel == "RAID" and #reported.links == 2 and reported.links[1] == new and reported.links[2] == old)
assert(#scored == 0, "the group request does the scoring")

-- No link: how to use the command.
assert(Judge("hello"):find("usage:", 1, true) and #scored == 0)
assert(Judge(nil):find("usage:", 1, true))
assert(Judge("|cffa335ee|Hspell:5|h[A Spell]|h|r"):find("usage:", 1, true), "only item links count")

print("PASS: gearjudge command")
