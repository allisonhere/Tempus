-- Unit frames: no 3D portrait for a unit the client keeps anonymous (an enemy player in a
-- battleground has a secret GUID), instead of the last model the frame drew.
-- Run: lua5.1 tests/anonymous-portrait.lua
local src = io.open("Modules/UnitFrames/UnitFrames.lua"):read("*a")
local anon = src:match("(local function Anonymous.-\nend)\n")
local update = src:match("(local function UpdatePortrait.-\nend)\n")
assert(anon, "Anonymous not found")
assert(update, "UpdatePortrait not found")

local SECRET = {}
local function secret(v) return setmetatable({ v = v }, SECRET) end

local env = setmetatable({
    issecret = function(v) return getmetatable(v) == SECRET end,
    Bool = function(fn, ...) local ok, v = pcall(fn, ...) return ok and v and true or false end,
}, { __index = _G })
local chunk = assert(loadstring(anon .. "\n" .. update .. "\nreturn UpdatePortrait"))
setfenv(chunk, env)
local UpdatePortrait = chunk()

local function Model()
    local m = { shown = true, calls = {} }
    function m:ClearModel() self.unit, self.file = nil, nil self.calls[#self.calls + 1] = "clear" end
    function m:SetUnit(u) if self.refuse then error("refused") end self.unit = u end
    function m:SetModel(file) self.file = file end
    function m:Show() self.shown = true end
    function m:Hide() self.shown = false end
    return m
end
local function Frame(mode)
    return { unit = "target", cfg = { portrait = mode }, model = Model() }
end

env.UnitIsVisible = function() return true end

-- An enemy player in a battleground: secret GUID, so no model, and the old one is cleared.
env.UnitGUID = function() return secret("Player-1-0001") end
for _, mode in ipairs({ "3D", "OVERLAY" }) do
    local f = Frame(mode)
    f.model.unit = "player"
    UpdatePortrait(f)
    assert(f.model.shown == false, mode .. ": anonymous unit hides the model")
    assert(f.model.unit == nil and f.model.calls[1] == "clear", mode .. ": the last model is cleared")
end

-- A readable unit is drawn as before, and a hidden model comes back.
env.UnitGUID = function() return "Player-1-0002" end
local f = Frame("OVERLAY")
f.model.shown = false
UpdatePortrait(f)
assert(f.model.shown == true and f.model.unit == "target", "readable unit is drawn")

-- The client refusing the unit also leaves no model.
f = Frame("3D")
f.model.refuse = true
UpdatePortrait(f)
assert(f.model.shown == false, "a refused unit hides the model")

-- Out of sight: the question mark, as before.
env.UnitIsVisible = function() return false end
f = Frame("3D")
UpdatePortrait(f)
assert(f.model.shown == true and f.model.file and f.model.file:find("QuestionMark"), "unit out of sight shows the question mark")

-- UnitGUID erroring is not treated as anonymous.
env.UnitIsVisible = function() return true end
env.UnitGUID = function() error("bad unit") end
f = Frame("3D")
UpdatePortrait(f)
assert(f.model.shown == true and f.model.unit == "target", "a UnitGUID error falls through to SetUnit")

print("anonymous portrait ok")
