-- Tempus UI: the notice shown before the gear data report is opened (the button lives on the Gear Report page).
local _, T = ...

-- Where a copied report is pasted: a new issue on the Tempus GitHub page. An addon cannot reach the internet,
-- so the player carries the text there.
T.GEAR_REPORT_URL = "https://github.com/allisonhere/Tempus/issues/new?title=Gear+data+report"

local DISCLAIMER = "Gear Reporter\n\nThis opens a text report for the Tempus author, to help improve Gear Advisor. It contains your class and level, "
    .. "the talents you have points in, the talent tree, and the gear you wear and carry with its stats.\n\n"
    .. "It contains no character, realm, account, e-mail or password details. Nothing is sent from the game: you copy the text and paste it "
    .. "into a new issue on the Tempus GitHub page, where anyone can read it. The window shows the link."

function T:StartGearReport()
    T:Confirm(DISCLAIMER, function() T:ShowShare("gearreport") end, "Show my report")
end

T.GEAR_REPORT_DISCLAIMER = DISCLAIMER
