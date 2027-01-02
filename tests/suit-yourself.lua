-- The link with the Suit Yourself addon: used when it is there, missed politely when it is not.
SlashCmdList = {}
GetTime = function() return 100 end
GetAddOnMetadata = function() return "3.0.0" end
InCombatLockdown = function() return false end
date = function() return "12:00" end
CreateFrame = function() return { RegisterEvent = function() end, SetScript = function() end } end

local function Load(suit)
    SuitYourself = suit
    TempusDB = { auctions = { x = 1 }, altGear = { y = 1 } }
    local T, said = {}, {}
    assert(loadfile("Core/Core.lua"))("Tempus", T)
    assert(loadfile("Core/SuitYourself.lua"))("Tempus", T)
    T.db = {}
    function T:Print(msg, ...) said[#said + 1] = msg:format(...) end
    return T, said
end

-- installed: its parts are ours to use, old data goes once it has been copied, commands are handed over
local ran = {}
local suit = { Market = { a = 1 }, GearAdvisor = { b = 1 }, StatTips = { c = 1 }, Command = function(text) ran[#ran + 1] = text end }
suit.Load = function()
    assert(TempusDB.auctions and Tempus.usesSuitYourself, "it can still read what Tempus saved")
    suit.db = {}
end
local T, said = Load(suit)
assert(T.Market == suit.Market and T.GearAdvisor == suit.GearAdvisor and T.StatTips == suit.StatTips, "linked as soon as Tempus loads")
T:StartSuitYourself()
assert(TempusDB.auctions == nil and TempusDB.altGear == nil and #said == 0 and T.Market)
for _, text in ipairs({ "gear", "gearplan 50", "judge raid |Hitem:1|h[Big Axe]|h", "gearreport" }) do SlashCmdList.TEMPUS(text) end
assert(table.concat(ran, ";") == "page ;plan 50;judge raid |Hitem:1|h[Big Axe]|h;report ", table.concat(ran, ";"))

-- turned off under Modules: as if it were not there
suit.db, suit.switchedOff = nil, true
T = Load(suit); T:StartSuitYourself()
assert(T.Market == nil and T.GearAdvisor == nil and T.StatTips == nil)

-- it failed to start: say so, and keep the old data for the next try
suit.db, suit.Load = nil, function() error("boom") end
T, said = Load(suit); T:StartSuitYourself()
assert(TempusDB.auctions and #said == 1 and said[1]:find("boom"))

-- not installed: said once per version, data kept for when it is, and the commands explain themselves
T, said = Load(nil)
T:StartSuitYourself(); T:StartSuitYourself()
assert(T.Market == nil and #said == 1 and said[1]:find("Suit Yourself") and TempusDB.auctions)
SlashCmdList.TEMPUS("gear"); assert(#said == 2 and said[2]:find("Suit Yourself"))
print("PASS: Suit Yourself is used when installed and optional when not")
