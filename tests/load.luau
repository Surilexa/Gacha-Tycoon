-- Loads the shared modules outside Roblox so the maths can be checked with Lune.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local function load(name, requireFn)
	return luau.load(fs.readFile("src/shared/" .. name .. ".luau"), {
		debugName = name,
		environment = {
			Color3 = roblox.Color3,
			Vector3 = roblox.Vector3,
			script = { Parent = { GameConfig = "GameConfig", OutfitLibrary = "OutfitLibrary" } },
			require = requireFn,
		},
	})()
end

local GameConfig = load("GameConfig", nil)
local Formulas = load("Formulas", function(name)
	return if name == "GameConfig" then GameConfig else { ready = function() return true end }
end)
return { GameConfig = GameConfig, Formulas = Formulas }
