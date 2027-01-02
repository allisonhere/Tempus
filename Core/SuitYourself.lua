-- Suit Yourself is the addon that does gear: auction prices, upgrades, gear scores and stat tooltips. The TOC lists
-- it as an optional dependency, so it is loaded before this file and its parts are used where Tempus used to have
-- its own: arrows in the bags, prices in Professions. Without it those fall back or stay out of the way.
local _, T = ...
T.usesSuitYourself = true           -- tells it to wait for StartSuitYourself instead of starting by itself

local SY = _G.SuitYourself
local function Link(on)
    T.Market = on and SY.Market or nil
    T.GearAdvisor = on and SY.GearAdvisor or nil
    T.StatTips = on and SY.StatTips or nil
end
if SY then Link(true) end

local MISSING = "gear upgrades, auction prices and stat tooltips are now in the Suit Yourself addon, which is not installed or is turned off. It is free on CurseForge."

-- At login, once T.db is ready: starts it with the switch under General > Modules respected.
function T:StartSuitYourself()
    if not SY then
        -- Said once per version, not at every login.
        if TempusDB.suitNotice ~= T.version then
            TempusDB.suitNotice = T.version
            T:Print(MISSING)
        end
        return
    end
    local ok, err = pcall(SY.Load)
    if not ok then T:ReportError(err) end
    if not SY.db then return end
    -- It has copied the prices and saved gear Tempus used to keep.
    TempusDB.auctions, TempusDB.altGear = nil, nil
    if SY.switchedOff then Link(false) end
end

-- Hand a slash command over: T:SuitYourself("plan 50") is /suit plan 50.
function T:SuitYourself(command)
    if SY then SY.Command(command) else T:Print(MISSING) end
end
