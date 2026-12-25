-- On Forever, UNREACHABLE is a learned destination and DISTANT is an unlearned stop.
local _, T = ...
local FT = T.FlightTimer
local network = FT.network
FT.defaults.showConnections = true

-- Start from every point already reachable. Prefer fewer new stops, then fewer hops.
-- Only use directed links and stops present on this character's open flight map.
function FT.ConnectionPaths(nodes)
    local cost, previous, done, paths = {}, {}, {}, {}
    for id, node in pairs(nodes) do
        if node.kind == "CURRENT" or node.kind == "REACHABLE" then cost[id] = 0 end
    end
    while true do
        local best
        for id, value in pairs(cost) do
            if not done[id] and (not best or value < cost[best] or (value == cost[best] and id < best)) then
                best = id
            end
        end
        if not best then break end
        done[best] = true
        for _, id in ipairs(network[best][3]) do
            local node = nodes[id]
            if node then
                local nextCost = cost[best] + 1 + (node.kind == "DISTANT" and 1000 or 0)
                if not cost[id] or nextCost < cost[id] then
                    cost[id], previous[id] = nextCost, best
                end
            end
        end
    end
    for id, node in pairs(nodes) do
        if node.kind == "UNREACHABLE" and cost[id] and cost[id] >= 1000 then
            local path, cursor = {}, id
            while cursor do
                table.insert(path, 1, nodes[cursor])
                cursor = previous[cursor]
            end
            paths[node.slot] = path
        end
    end
    return paths
end

local function ReadNodes()
    local faction = UnitFactionGroup("player")
    local side = faction == "Alliance" and 1 or faction == "Horde" and 2
    local _, class = UnitClass("player")
    local names, nodes, slots = {}, {}, {}
    for id, data in pairs(network) do
        if (data[2] == side or data[2] == 3) and (id ~= 62 and id ~= 63 or class == "DRUID") then
            names[data[1]] = id
        end
    end
    -- Use IDs on localized clients. The original taxi API also supplies hidden stops.
    if C_TaxiMap and C_TaxiMap.GetAllTaxiNodes and GetTaxiMapID then
        local ok, list = pcall(C_TaxiMap.GetAllTaxiNodes, GetTaxiMapID())
        if ok and type(list) == "table" then
            for _, info in ipairs(list) do
                local data = network[info.nodeID]
                if data and names[data[1]] == info.nodeID and info.slotIndex then
                    slots[info.slotIndex] = info.nodeID
                end
            end
        end
    end
    for i = 1, NumTaxiNodes() do
        local kind = TaxiNodeGetType(i)
        if kind == "CURRENT" or kind == "REACHABLE" or kind == "UNREACHABLE" or kind == "DISTANT" then
            local name = TaxiNodeName(i)
            local id = names[name] or slots[i]
            local button = _G["TaxiButton" .. i]
            if id and button and (not nodes[id] or nodes[id].kind == "DISTANT") then
                nodes[id] = { kind = kind, slot = i, button = button, name = name or network[id][1] }
            end
        end
    end
    return nodes
end

-- Non-interactive artwork on the route layer. Anchor to Blizzard's final positions
-- (including its overlap adjustments) without showing or modifying hidden buttons.
local lines, marks, paths = {}, {}, {}
-- Stop at the icon edges so the line cannot bleed through transparent centers.
local function PlaceLine(line, from, to)
    local ax, ay = from.button:GetCenter()
    local bx, by = to.button:GetCenter()
    local x, y = 0, 0
    if ax and ay and bx and by then
        local dx, dy = bx - ax, by - ay
        local length = math.sqrt(dx * dx + dy * dy)
        if length <= 18 then return end
        x, y = dx / length, dy / length
    end
    local start = from.kind == "DISTANT" and 9 or 7
    local finish = to.kind == "DISTANT" and 9 or 7
    line:SetStartPoint("CENTER", from.button, x * start, y * start)
    line:SetEndPoint("CENTER", to.button, -x * finish, -y * finish)
    line:Show()
end

local function Draw(only)
    for _, line in ipairs(lines) do line:Hide() end
    for _, mark in pairs(marks) do mark:Hide() end
    local seen, count = {}, 0
    for slot, path in pairs(paths) do
        if not only or slot == only then
            for i, node in ipairs(path) do
                local prev = path[i-1]
                if prev and (prev.kind == "DISTANT" or node.kind == "DISTANT") and not seen[node] then
                    count = count + 1
                    local line = lines[count]
                    if not line then
                        line = TaxiRouteMap:CreateLine(nil, "BACKGROUND")
                        line:SetThickness(3)
                        line:SetColorTexture(1, 0.06, 0.04, 0.92)
                        lines[count] = line
                    end
                    PlaceLine(line, prev, node)
                end
                if node.kind == "DISTANT" and not seen[node] then
                    local mark = marks[node.slot]
                    if not mark then
                        mark = TaxiRouteMap:CreateTexture(nil, "OVERLAY")
                        mark:SetTexture("Interface\\TaxiFrame\\UI-Taxi-Icon-Red")
                        mark:SetSize(20, 20)
                        marks[node.slot] = mark
                    end
                    mark:ClearAllPoints()
                    mark:SetPoint("CENTER", node.button, "CENTER")
                    mark:Show()
                end
                seen[node] = true
            end
        end
    end
end

local hooked = false
local function HookTooltips()
    if hooked then return end
    if hooksecurefunc and TaxiNodeOnButtonEnter and TaxiNodeOnButtonLeave then
        hooked = true
        hooksecurefunc("TaxiNodeOnButtonEnter", function(button)
            local slot = button:GetID()
            local path = paths[slot]
            if not path then return end
            Draw(slot)
            GameTooltip:AddLine("Missing flight connections", 1, 0.35, 0.25)
            for _, node in ipairs(path) do
                if node.kind == "DISTANT" then GameTooltip:AddLine(node.name, 1, 0.75, 0.6, true) end
            end
            GameTooltip:Show()
        end)
        hooksecurefunc("TaxiNodeOnButtonLeave", function() if next(paths) then Draw() end end)
    end
end

function FT:RefreshConnections()
    paths = {}
    Draw()
    if not (self.db and self.db.showConnections and TaxiFrame and TaxiFrame:IsShown()
        and TaxiRouteMap and TaxiRouteMap.CreateLine and NumTaxiNodes and TaxiNodeGetType and TaxiNodeName) then return end
    HookTooltips()
    paths = FT.ConnectionPaths(ReadNodes())
    Draw()
end

function FT:EnableConnections()
    local events = CreateFrame("Frame")
    events:RegisterEvent("TAXIMAP_OPENED")
    events:RegisterEvent("TAXIMAP_CLOSED")
    events:RegisterEvent("TAXI_NODE_STATUS_CHANGED")
    local refresh = T:Wrap("flighttimer.connections", function() FT:RefreshConnections() end)
    events:SetScript("OnEvent", function(_, event)
        if event == "TAXIMAP_CLOSED" then
            paths = {}
            Draw()
        else
            -- Let Blizzard position all taxi buttons first.
            C_Timer.After(0, refresh)
        end
    end)
end
