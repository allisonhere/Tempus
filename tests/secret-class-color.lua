-- Style: class colours for players whose class the client keeps secret (battlegrounds).
-- Run: lua5.1 tests/secret-class-color.lua
local src = io.open("Core/Style.lua"):read("*a")
local fn = src:match("(function S%.SecretClassColor.-\nend)\n")
assert(fn, "S.SecretClassColor not found")

-- A secret stands in as a table the test can recognise; the real client hands out values
-- Lua may pass along but not compare.
local SECRET = {}
local function secret(v) return setmetatable({ v = v }, SECRET) end
local T = { issecret = function(v) return getmetatable(v) == SECRET end }

local S = {}
local env = setmetatable({ T = T, S = S }, { __index = _G })
local chunk = assert(loadstring(fn))
setfenv(chunk, env)
chunk()

-- The secret class goes to the game's lookup unread; the colour comes back as it is.
local asked
env.C_ClassColor = { GetClassColor = function(class) asked = class; return { r = 0.96, g = 0.55, b = 0.73 } end }
local token = secret("PALADIN")
env.UnitClass = function() return "Paladin", token end
local hidden, r, g, b = S.SecretClassColor("target")
assert(hidden == true and asked == token, "secret class is handed to C_ClassColor")
assert(r == 0.96 and g == 0.55 and b == 0.73, "its colour is returned")

env.UnitClass = function() return "Paladin", "PALADIN" end
assert(S.SecretClassColor("target") == false, "a readable class is left to S.ClassColor")

env.UnitClass = function() error("bad unit") end
assert(S.SecretClassColor("target") == false, "an error gives no colour")

env.UnitClass = function() return "Paladin", token end
env.C_ClassColor = { GetClassColor = function() return nil end }
assert(S.SecretClassColor("target") == false, "no colour from the game")

env.C_ClassColor = nil
assert(S.SecretClassColor("target") == false, "client without C_ClassColor")

print("secret class color ok")
