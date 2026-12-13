-- Unit frames: inside instances the target's aura rows follow the target's nameplate token,
-- because a container following "target" shows the player's own auras there; with no
-- nameplate they show nothing.
-- Run: lua5.1 tests/target-aura-rows.lua
local src = io.open("Modules/UnitFrames/UnitFrames.lua"):read("*a")
local blocked = src:match("(function UF%.AuraRowsBlocked.-\nend)\n")
local sameUnit = src:match("(local function SameUnit.-\nend)\n")
local groupUnit = src:match("(function UF%.TargetGroupUnit.-\nend)\n")
local plateUnit = src:match("(function UF%.TargetPlateUnit.-\nend)\n")
assert(sameUnit and groupUnit, "group lookup not found")
local rows = src:match("(function UF:UpdateAuraRows.-\nend)\n")
assert(blocked, "UF.AuraRowsBlocked not found")
assert(plateUnit, "UF.TargetPlateUnit not found")
assert(rows, "UF:UpdateAuraRows not found")
assert(src:find('RegisterEvent("NAME_PLATE_UNIT_REMOVED")', 1, true), "target frame listens for nameplates")

local SECRET = {}
local function secret(v) return setmetatable({ v = v }, SECRET) end
local UF = {}
local NP = { plates = {} }
local env = setmetatable({ UF = UF, T = { Nameplates = NP },
    issecret = function(v) return getmetatable(v) == SECRET end }, { __index = _G })
local chunk = assert(loadstring(blocked .. "\n" .. sameUnit .. "\n" .. groupUnit .. "\n" .. plateUnit .. "\n" .. rows))
setfenv(chunk, env)
chunk()

local function Row(wanted)
    local r = { wanted = wanted, frame = {}, nativeUnit = "target", sets = 0, log = {} }
    function r.frame:SetShown(v) self.shown = v end
    function r.frame:IsShown() return self.shown == true end
    local function log(s) r.log[#r.log + 1] = s end
    r.native = {
        SetUnit = function(self, u)
            if r.refuse then error("refused") end
            r.sets = r.sets + 1
            r.container = u
            log("unit " .. u)
        end,
        SetEnabled = function(self, v) log(v and "enable" or "disable") end,
        Hide = function() log("hide") end,
        Show = function() log("show") end,
    }
    return r
end
local function Frame(wantDebuffs, wantBuffs)
    return { auraDebuffs = Row(wantDebuffs), auraBuffs = Row(wantBuffs) }
end
local function Where(inside, kind) env.IsInInstance = function() return inside, kind end end
local targetPlate
env.C_NamePlate = { GetNamePlateForUnit = function(u) assert(u == "target") return targetPlate end }

-- Open world: the rows follow "target" as before, and the container is not touched.
Where(false, "none")
local f = Frame(true, true)
UF:UpdateAuraRows(f)
assert(f.auraDebuffs.frame.shown == true and f.auraBuffs.frame.shown == true, "open world: rows shown")
assert(f.auraBuffs.sets == 0, "open world: unit unchanged")

f = Frame(false, true)
UF:UpdateAuraRows(f)
assert(f.auraDebuffs.frame.shown == false and f.auraBuffs.frame.shown == true, "a row turned off stays off")

-- In an instance with the target's plate known to Tempus nameplates: follow its token.
for _, kind in ipairs({ "pvp", "arena", "party", "raid" }) do
    Where(true, kind)
    local plate = {}
    NP.plates[plate] = { unit = "nameplate4" }
    targetPlate = plate
    f = Frame(true, true)
    UF:UpdateAuraRows(f)
    assert(f.auraBuffs.frame.shown == true and f.auraBuffs.container == "nameplate4", kind .. ": follows the nameplate")
    assert(f.auraDebuffs.container == "nameplate4" and f.auraDebuffs.nativeUnit == "nameplate4", kind .. ": both rows")
    -- Same token again: no second SetUnit (it would double every aura).
    UF:UpdateAuraRows(f)
    assert(f.auraBuffs.sets == 1, kind .. ": same token is not set twice")
end

-- A new unit is set while the container is down, so it reads the unit's auras in full.
do
    Where(true, "pvp")
    local plate = {}
    NP.plates[plate] = { unit = "nameplate2" }
    targetPlate = plate
    local r = Frame(true, true).auraBuffs
    local g = { auraDebuffs = Frame(false, false).auraDebuffs, auraBuffs = r }
    UF:UpdateAuraRows(g)
    assert(table.concat(r.log, ",") == "disable,hide,unit nameplate2,show,enable", "new unit: cycled around SetUnit")
    -- Same token, shown, no refresh: left alone.
    r.log = {}
    UF:UpdateAuraRows(g)
    assert(#r.log == 0, "same token, nothing new: untouched")
    -- A target change behind the same token: cycled, without a second SetUnit.
    UF:UpdateAuraRows(g, nil, true)
    assert(table.concat(r.log, ",") == "disable,hide,show,enable" and r.sets == 1, "refresh: cycled, no second SetUnit")
    -- Coming back from hidden with the same token: cycled.
    r.log = {}
    r.frame.shown = false
    UF:UpdateAuraRows(g)
    assert(table.concat(r.log, ",") == "disable,hide,show,enable", "shown again: cycled")
    -- Open world refresh: "target" is not cycled.
    Where(false, "none")
    UF:UpdateAuraRows(g)
    r.log = {}
    UF:UpdateAuraRows(g, nil, true)
    assert(#r.log == 0, "open world: target container untouched on refresh")
    Where(true, "pvp")
end

-- Blizzard plate (Tempus nameplates off): its namePlateUnitToken.
Where(true, "pvp")
targetPlate = { namePlateUnitToken = "nameplate7" }
f = Frame(true, true)
UF:UpdateAuraRows(f)
assert(f.auraBuffs.container == "nameplate7", "falls back to the plate's own token")

-- No nameplate for the target: nothing shown.
targetPlate = nil
f = Frame(true, true)
UF:UpdateAuraRows(f)
assert(f.auraBuffs.frame.shown == false and f.auraBuffs.sets == 0, "no plate: rows hidden")

-- The target's plate being removed: hidden even while the plate still answers.
targetPlate = { namePlateUnitToken = "nameplate7" }
f = Frame(true, true)
UF:UpdateAuraRows(f, "nameplate7")
assert(f.auraBuffs.frame.shown == false, "removed plate: rows hidden")

-- A secret token, or a refused SetUnit: hidden.
targetPlate = { namePlateUnitToken = secret("nameplate2") }
f = Frame(true, true)
UF:UpdateAuraRows(f)
assert(f.auraBuffs.frame.shown == false, "secret token: rows hidden")
targetPlate = { namePlateUnitToken = "nameplate2" }
f = Frame(true, true)
f.auraBuffs.refuse = true
UF:UpdateAuraRows(f)
assert(f.auraBuffs.frame.shown == false and f.auraDebuffs.frame.shown == true, "refused SetUnit hides that row")

-- Friendly targets in an instance: no nameplate (the game keeps friendly plates), but a
-- group token. A raid member is followed by raidN, you by "player", a party member by partyN.
Where(true, "pvp")
targetPlate = nil
local same = {}
env.UnitIsUnit = function(a, b) return same[a .. "=" .. b] or false end
env.IsInRaid = function() return true end
env.GetNumGroupMembers = function() return 15 end
same["target=raid12"] = true
local g = Frame(true, true)
UF:UpdateAuraRows(g)
assert(g.auraBuffs.frame.shown == true and g.auraBuffs.container == "raid12", "raid member: follows raid12")
same = { ["target=player"] = true }
UF:UpdateAuraRows(g)
assert(g.auraBuffs.container == "player", "yourself: follows player")
same = { ["target=party3"] = true }
env.IsInRaid = function() return false end
env.GetNumGroupMembers = function() return 4 end
UF:UpdateAuraRows(g)
assert(g.auraBuffs.container == "party3", "party member: follows party3")
-- A group token wins over a nameplate token.
targetPlate = { namePlateUnitToken = "nameplate5" }
same = { ["target=party1"] = true }
UF:UpdateAuraRows(g)
assert(g.auraBuffs.container == "party1", "group token comes first")
-- Secret or erroring answers never pick a group token.
same = {}
env.UnitIsUnit = function() return secret(true) end
UF:UpdateAuraRows(g)
assert(g.auraBuffs.container == "nameplate5", "secret UnitIsUnit: falls back to the nameplate")
env.GetNumGroupMembers = function() error("no") end
env.UnitIsUnit = function() return false end
targetPlate = nil
UF:UpdateAuraRows(g)
assert(g.auraBuffs.frame.shown == false, "no group, no plate: hidden")
env.UnitIsUnit, env.IsInRaid, env.GetNumGroupMembers = nil, nil, nil

-- Back in the open world: the rows return to "target".
Where(false, "none")
UF:UpdateAuraRows(f)
assert(f.auraDebuffs.container == "target" and f.auraDebuffs.frame.shown == true, "open world: back to target")

-- Instance checks that are not an instance.
Where(true, "scenario")
assert(UF.AuraRowsBlocked() == false, "other instance types are left alone")
Where(secret(true), secret("pvp"))
assert(UF.AuraRowsBlocked() == false, "a secret answer is not taken as an instance")
env.IsInInstance = function() error("no") end
assert(UF.AuraRowsBlocked() == false, "an error is not taken as an instance")

UF:UpdateAuraRows({})
print("target aura rows ok")
