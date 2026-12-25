local noop = function() end
local T = { NewModule = noop, Wrap = function(_, _, fn) return fn end }
for _, file in ipairs({"FlightTimer", "Network", "Connections"}) do
    assert(loadfile("Modules/FlightTimer/" .. file .. ".lua"))("Tempus", T)
end
local F = T.FlightTimer
F.db = F.defaults
for id, node in pairs(F.network) do
    for _, other in ipairs(node[3]) do assert(F.network[other], id .. " has dangling link to " .. other) end
end
local ids = {23, 25, 29, 38, 80, 40, 72}
local kinds = {"CURRENT", "DISTANT", "DISTANT", "UNREACHABLE", "UNREACHABLE", "DISTANT", "UNREACHABLE"}
local hooks, lines, marks, tips = {}, {}, {}, {}
local function slot(i) return {GetID = function() return i end, GetCenter = function() return i*40, 50 end} end
for i in ipairs(ids) do _G["TaxiButton"..i] = slot(i) end
UnitFactionGroup = function() return "Horde" end
UnitClass = function() return "Hunter", "HUNTER" end
NumTaxiNodes = function() return #ids end
TaxiNodeGetType = function(i) return kinds[i] end
TaxiNodeName = function(i) return F.network[ids[i]][1] end
TaxiNodeOnButtonEnter, TaxiNodeOnButtonLeave = noop, noop
hooksecurefunc = function(name, fn) hooks[name] = fn end
local dispatch
CreateFrame = function() return { RegisterEvent = noop, SetScript = function(_, _, fn) dispatch = fn end } end
C_Timer = { After = function(_, fn) fn() end }
TaxiFrame = { IsShown = function() return true end }
GameTooltip = { AddLine = function(_, text) tips[#tips+1] = text end, Show = noop }
local function region(pool)
    local obj = { Hide = function(self) self.visible = false end, Show = function(self) self.visible = true end,
        SetStartPoint = function(self, _, button, x, y) self.from = button:GetID(); assert(x > 0 and y == 0) end,
        SetEndPoint = function(self, _, button, x, y) self.to = button:GetID(); assert(x < 0 and y == 0) end,
        SetPoint = function(self, _, button) self.slot = button:GetID() end,
        SetColorTexture = function(_, r,g,b) assert(r > g and r > b) end,
        ClearAllPoints = noop, SetTexture = noop, SetSize = noop, SetThickness = noop }
    pool[#pool+1] = obj
    return obj
end
TaxiRouteMap = { CreateLine = function(_, _, layer) assert(layer == "BACKGROUND"); return region(lines) end, CreateTexture = function() return region(marks) end }
local function count(pool)
    local n = 0
    for _, obj in ipairs(pool) do if obj.visible then n=n+1 end end
    return n
end
F:EnableConnections()
dispatch(nil, "TAXIMAP_OPENED")
assert(count(lines)==6 and count(marks)==3, "shared segments draw only once")
hooks.TaxiNodeOnButtonEnter(TaxiButton4)
assert(count(lines)==3 and count(marks)==2)
assert(lines[1].from==1 and lines[3].to==4)
assert(tips[2]==TaxiNodeName(2) and tips[3]==TaxiNodeName(3))
hooks.TaxiNodeOnButtonLeave()
assert(count(lines)==6 and #lines==6)
hooks.TaxiNodeOnButtonEnter(TaxiButton7)
assert(count(lines)==2 and marks[3].slot==6 and marks[3].visible, "Gadgetzan uses Horde links")
kinds[2] = "REACHABLE"
kinds[5] = "REACHABLE"
dispatch(nil, "TAXI_NODE_STATUS_CHANGED")
assert(count(lines)==4 and count(marks)==2)
F.db.showConnections = false
F:RefreshConnections()
assert(count(lines)==0 and count(marks)==0)
F.db.showConnections = true
TaxiNodeName = function(i) return "Localized " .. i end
GetTaxiMapID = function() return 1414 end
C_TaxiMap = { GetAllTaxiNodes = function()
    local list = {}
    for i, id in ipairs(ids) do list[i] = {slotIndex=i, nodeID=id} end
    return list
end }
F:RefreshConnections()
assert(count(lines)==4)
dispatch(nil, "TAXIMAP_CLOSED")
assert(count(lines)==0 and count(marks)==0)
kinds[3], kinds[6] = "NONE", "NONE"
dispatch(nil, "TAXIMAP_OPENED")
assert(count(lines)==0, "never guess a link for an absent stop")
print("PASS: missing flight connections")
