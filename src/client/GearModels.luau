-- What every kind of equipment looks like in the menus, built from blocks like the artifacts. The look belongs to the piece
-- alone. What it gives is told by its stat sign (see Glyphs), so two pieces can look different and carry the same sign.
-- Everything is about four blocks tall around the middle, and is looked at from the front, which is -Z.
local Shared = game:GetService("ReplicatedStorage").Shared
local ArtifactModels = require(Shared.ArtifactModels)
local GameConfig = require(Shared.GameConfig)
local hex = Color3.fromHex

local GearModels = {}
local builders = {} -- [kind id] = function that adds the pieces with put, in the colours c
local LEATHER, LEATHER_DARK, BONE, GLASS = hex("8a5a3a"), hex("5b3825"), hex("f1e8d2"), hex("cfeaff")

-- The metal gets finer with the rarity, and the gems start to glow. Accent is the rarity's own colour.
local METALS = {
	Common = { hex("a9adb8"), hex("6d7080") },
	Uncommon = { hex("c2a071"), hex("7d5f3c") },
	Rare = { hex("c3d0e4"), hex("66789a") },
	Epic = { hex("d6cdf0"), hex("5a4694") },
	Legendary = { hex("ffcf5c"), hex("b57a1e") },
	Mythic = { hex("8a5f6c"), hex("4a2a33") },
}

-- A circle of blocks standing upright. from and to are in degrees, with 0 at the top.
local function hoop(put, count, radius, width, thick, depth, y, color, from, to)
	from, to = from or 0, to or 360
	for index = 0, count - 1 do
		local angle = from + (to - from) * (index + 0.5) / count
		put(width, thick, depth, math.sin(math.rad(angle)) * radius, y + math.cos(math.rad(angle)) * radius, 0, color, -angle)
	end
end

-- A chain that hangs from both sides and meets at the bottom.
local function chain(put, color)
	for index = -7, 7 do
		local along = math.abs(index) / 7
		put(0.34, 0.34, 0.3, index * 0.22, -0.35 + along ^ 1.8 * 2.2, 0, color, index * 10)
	end
end

function builders.Weapon(put, c) -- a longsword
	put(0.62, 3, 0.2, 0, 0.85, 0, c.metal)
	put(0.44, 0.44, 0.2, 0, 2.35, 0, c.metal, 45)
	put(0.18, 2.7, 0.28, 0, 0.85, 0, c.accent, 0, c.glow)
	put(1.9, 0.34, 0.42, 0, -0.75, 0, c.dark)
	put(0.3, 0.6, 0.4, 0.95, -0.6, 0, c.metal, -20)
	put(0.3, 0.6, 0.4, -0.95, -0.6, 0, c.metal, 20)
	put(0.3, 1.1, 0.3, 0, -1.45, 0, LEATHER)
	put(0.5, 0.5, 0.44, 0, -2.15, 0, c.accent, 45, c.glow)
end

function builders.Axe(put, c)
	put(0.28, 4.4, 0.28, 0, -0.1, 0, LEATHER)
	put(0.4, 0.4, 0.4, 0, -2.3, 0, c.dark)
	put(0.6, 0.9, 0.5, 0, 1.3, 0, c.dark)
	put(0.9, 0.9, 0.3, -0.6, 1.3, 0, c.metal)
	put(0.5, 2, 0.22, -1.2, 1.3, 0, c.metal)
	put(0.36, 0.8, 0.22, -1.24, 2.3, 0, c.metal, 24)
	put(0.36, 0.8, 0.22, -1.24, 0.3, 0, c.metal, -24)
	put(0.14, 2.3, 0.26, -1.48, 1.3, 0, c.accent, 0, c.glow)
	put(0.9, 0.4, 0.3, 0.65, 1.3, 0, c.metal)
	put(0.3, 0.3, 0.6, 0, 1.3, 0, c.accent, 45, c.glow)
end

function builders.Dagger(put, c)
	put(0.56, 1.5, 0.2, 0, 0.5, 0, c.metal)
	put(0.42, 0.9, 0.2, 0.1, 1.5, 0, c.metal, -12)
	put(0.24, 0.6, 0.18, 0.28, 2.05, 0, c.metal, -24)
	put(0.12, 1.4, 0.26, -0.12, 0.5, 0, c.accent, 0, c.glow)
	put(1.1, 0.26, 0.4, 0, -0.4, 0, c.dark)
	put(0.36, 1, 0.34, 0, -1, 0, LEATHER_DARK)
	put(0.44, 0.12, 0.42, 0, -0.8, 0, c.accent)
	put(0.44, 0.12, 0.42, 0, -1.2, 0, c.accent)
	hoop(put, 8, 0.42, 0.36, 0.18, 0.24, -1.95, c.metal)
end

function builders.Necklace(put, c) -- beads with a round gem
	chain(put, c.metal)
	put(1.1, 1.1, 0.5, 0, -1.1, 0, c.dark, 0, false, "Ball")
	put(0.9, 0.9, 0.7, 0, -1.1, -0.2, c.accent, 0, c.glow, "Ball")
	put(0.4, 0.4, 0.4, 0, -0.5, 0, c.metal, 45)
end

function builders.Pendant(put, c) -- a chain with a war shield
	chain(put, c.dark)
	put(1.5, 1, 0.3, 0, -1, 0, c.metal)
	put(1.06, 1.06, 0.28, 0, -1.5, 0, c.metal, 45)
	put(1.1, 0.7, 0.4, 0, -1, 0, c.accent)
	put(0.78, 0.78, 0.38, 0, -1.4, 0, c.accent, 45)
	put(0.2, 1.5, 0.5, 0, -1.3, 0, c.metal, 0, c.glow)
	put(0.9, 0.2, 0.5, 0, -1, 0, c.metal, 0, c.glow)
end

function builders.Choker(put, c) -- a leather band full of fangs
	for index = -4, 4 do
		local along = math.abs(index) / 4
		put(0.56, 0.66, 0.4, index * 0.44, along ^ 2 * 0.9 + 0.3, 0, LEATHER_DARK, index * 9)
	end
	for index = -3, 3 do
		local along, long = math.abs(index) / 4, if index % 2 == 0 then 1.2 else 0.8
		put(0.3, long, 0.26, index * 0.46, along ^ 2 * 0.9 - long / 2, -0.1, BONE, index * 9)
		put(0.21, 0.21, 0.22, index * 0.46 + math.sin(math.rad(index * 9)) * long / 2, along ^ 2 * 0.9 - long, -0.1, BONE, 45 + index * 9)
	end
	put(0.5, 0.5, 0.6, 0, 0.35, 0, c.accent, 45, c.glow)
end

function builders.Amulet(put, c) -- a crescent moon on a chain
	chain(put, c.dark)
	for index = 0, 8 do
		local angle = 20 + index * 27.5
		local wide = 0.16 + 0.7 * math.sin(math.rad(index / 8 * 180))
		local out = 1.2 - wide / 2
		put(0.6, wide, 0.34, math.sin(math.rad(angle)) * out, -1.3 + math.cos(math.rad(angle)) * out, 0, c.metal, -angle)
	end
	put(0.46, 0.46, 0.4, -0.45, -1.1, 0, c.accent, 45, true)
end

function builders.Ring(put, c) -- a cut gem on a slim ring
	hoop(put, 16, 1.3, 0.56, 0.3, 0.5, -0.6, c.metal)
	put(0.9, 0.36, 0.7, 0, 0.8, 0, c.dark)
	put(1.05, 1.05, 0.7, 0, 1.4, 0, c.accent, 45, c.glow)
	put(0.5, 0.5, 0.8, 0, 1.45, 0, c.accent:Lerp(Color3.new(1, 1, 1), 0.55), 45, c.glow)
end

function builders.Signet(put, c) -- a broad ring with a round seal
	hoop(put, 14, 1.2, 0.6, 0.5, 0.8, -0.8, c.dark)
	put(0.5, 2.1, 2.1, 0, 0.9, -0.3, c.metal, 0, false, "Cylinder", { 0, 90, 0 })
	put(0.6, 1.6, 1.6, 0, 0.9, -0.35, c.dark, 0, false, "Cylinder", { 0, 90, 0 })
	put(0.24, 1.5, 0.3, 0, 0.9, -0.6, c.accent, 0, c.glow)
	put(1.5, 0.24, 0.3, 0, 0.9, -0.6, c.accent, 0, c.glow)
end

function builders.Band(put, c) -- a thorned ring with a drop of blood
	hoop(put, 16, 1.3, 0.56, 0.26, 0.4, -0.7, hex("3b1a22"))
	for _, angle in { 60, 105, 150, 210, 255, 300 } do
		put(0.3, 0.3, 0.3, math.sin(math.rad(angle)) * 1.55, -0.7 + math.cos(math.rad(angle)) * 1.55, 0, c.metal, 45 - angle)
	end
	put(1.1, 1.1, 0.8, 0, 1, 0, hex("c4152e"), 0, c.glow, "Ball")
	put(0.72, 0.72, 0.5, 0, 1.42, 0, hex("c4152e"), 45, c.glow)
	put(0.9, 0.3, 0.6, 0, 0.5, 0, c.accent)
end

function builders.Charm(put, c) -- a four-leaf clover
	for _, turn in { 45, 135, 225, 315 } do
		local x, y = math.sin(math.rad(turn)), math.cos(math.rad(turn))
		put(1.25, 1.25, 0.4, x * 0.85, 0.5 + y * 0.85, 0, c.leaf, 0, false, "Ball")
		put(0.2, 1, 0.46, x * 0.7, 0.5 + y * 0.7, 0, c.leaf:Lerp(Color3.new(1, 1, 1), 0.4), -turn)
	end
	put(0.5, 0.5, 0.7, 0, 0.5, 0, c.metal, 45, c.glow)
	put(0.24, 1.2, 0.24, 0.1, -1, 0, c.leaf:Lerp(Color3.new(), 0.35), 12)
	put(0.24, 0.8, 0.24, 0.36, -1.75, 0, c.leaf:Lerp(Color3.new(), 0.35), 30)
end

function builders.Banner(put, c) -- a small war banner
	put(0.22, 4.4, 0.22, -1, 0, 0, LEATHER_DARK)
	put(0.44, 0.44, 0.4, -1, 2.3, 0, c.metal, 45)
	put(2.5, 0.2, 0.24, 0.1, 1.7, 0, c.metal)
	put(2, 2.2, 0.14, 0.25, 0.55, 0, c.accent)
	put(0.71, 0.71, 0.14, -0.25, -0.55, 0, c.accent, 45)
	put(0.71, 0.71, 0.14, 0.75, -0.55, 0, c.accent, 45)
	put(0.9, 0.9, 0.26, 0.25, 0.7, 0, c.metal, 45, c.glow)
	put(0.5, 0.5, 0.34, 0.25, 0.7, 0, c.accent, 45)
end

function builders.Star(put, c)
	for index = 0, 4 do
		local turn = index * 72
		local x, y = math.sin(math.rad(turn)), math.cos(math.rad(turn))
		put(0.85, 0.85, 0.5, x * 0.65, y * 0.65, 0, c.accent, 45 - turn, c.glow)
		put(0.5, 1.2, 0.5, x * 1.15, y * 1.15, 0, c.accent, -turn, c.glow)
		put(0.35, 0.35, 0.5, x * 1.75, y * 1.75, 0, c.accent, 45 - turn, c.glow)
	end
	put(1.1, 1.1, 0.7, 0, 0, 0, c.metal, 45)
	put(0.6, 0.6, 0.9, 0, 0, 0, BONE, 45, true)
end

-- A hand with the fingers up. thumb is where the thumb goes.
local function hand(put, color, dark, cuff)
	put(1.7, 1.5, 0.6, 0, -0.2, 0, color)
	for index, long in { 0.9, 1.2, 1.3, 1 } do
		put(0.36, long, 0.5, -1.06 + index * 0.43, 0.5 + long / 2, 0, color)
	end
	put(0.4, 1.1, 0.5, 1.15, 0.1, 0, color, -32)
	put(1.5, 0.5, 0.62, 0, -1.1, 0, dark)
	put(2, 0.9, 0.8, 0, -1.65, 0, cuff)
end

function builders.Gloves(put, c) -- fighting gloves with claws
	hand(put, LEATHER, LEATHER_DARK, c.dark)
	for index = 1, 4 do
		put(0.42, 0.3, 0.6, -1.06 + index * 0.43, 0.62, -0.1, c.metal)
	end
	put(0.7, 0.7, 0.8, 0, -0.2, 0, c.accent, 45, c.glow)
	put(2.1, 0.2, 0.9, 0, -1.3, 0, c.accent)
end

function builders.Gauntlets(put, c) -- an armoured fist
	put(2, 1.7, 1, 0, 0.7, 0, c.metal)
	for index = 1, 4 do
		put(0.44, 0.7, 0.6, -1.22 + index * 0.49, 0.75, -0.45, c.metal:Lerp(Color3.new(1, 1, 1), 0.2))
		put(0.32, 0.32, 0.4, -1.22 + index * 0.49, 1.6, -0.2, c.accent, 45, c.glow)
	end
	put(1.2, 0.5, 0.6, 0.4, 0.1, -0.6, c.dark, 12)
	put(1.7, 0.8, 0.9, 0, -0.5, 0, c.dark)
	put(2.2, 0.6, 1.2, 0, -1, 0, c.metal)
	put(2.5, 0.7, 1.3, 0, -1.6, 0, c.metal)
	put(2.6, 0.18, 1.4, 0, -1.3, 0, c.accent)
end

function builders.Wraps(put, c) -- bandages with a feather
	hand(put, BONE, BONE:Lerp(LEATHER, 0.35), BONE:Lerp(LEATHER, 0.2))
	for index = 0, 2 do
		put(1.86, 0.22, 0.8, 0, -1.2 + index * 0.6, 0, c.accent, if index % 2 == 0 then 13 else -13)
	end
	put(2.1, 0.2, 0.9, 0, -1.7, 0, c.accent, -5)
	-- The feather.
	put(0.14, 2.8, 0.14, 1.2, 0.3, -0.5, c.dark, -14)
	for index = 0, 3 do
		put(0.7, 0.52, 0.12, 1.1 + index * 0.14, 0 + index * 0.5, -0.55, c.accent:Lerp(Color3.new(1, 1, 1), 0.45), 24 - index * 5)
	end
end

function builders.Mittens(put, c) -- gloves sewn with spells
	hand(put, c.dark, c.metal, c.accent:Lerp(Color3.new(), 0.35))
	hoop(put, 8, 0.55, 0.42, 0.12, 0.7, -0.2, c.accent, 0, 360)
	put(0.36, 0.36, 0.8, 0, -0.2, 0, BONE, 45, true)
	put(2.1, 0.16, 0.9, 0, -1.5, 0, c.metal)
	put(2.1, 0.16, 0.9, 0, -1.8, 0, c.metal)
end

function builders.Relic(put, c) -- an hourglass
	put(2.2, 0.36, 1.2, 0, 1.9, 0, c.dark)
	put(2.2, 0.36, 1.2, 0, -1.9, 0, c.dark)
	put(1.8, 0.2, 1, 0, 1.65, 0, c.metal)
	put(1.8, 0.2, 1, 0, -1.65, 0, c.metal)
	for _, side in { -0.92, 0.92 } do
		put(0.22, 3.3, 0.3, side, 0, 0, c.metal)
	end
	put(1.3, 0.9, 0.7, 0, 1.05, 0, GLASS)
	put(0.92, 0.92, 0.66, 0, 0.6, 0, GLASS, 45)
	put(0.92, 0.92, 0.66, 0, -0.6, 0, GLASS, 45)
	put(1.3, 0.9, 0.7, 0, -1.05, 0, GLASS)
	put(1, 0.4, 0.8, 0, 0.85, 0, c.accent, 0, c.glow)
	put(0.56, 0.56, 0.78, 0, 0.6, 0, c.accent, 45, c.glow)
	put(0.14, 1.2, 0.8, 0, 0, 0, c.accent, 0, c.glow)
	put(1.2, 0.5, 0.8, 0, -1.25, 0, c.accent, 0, c.glow)
end

function builders.Idol(put, c) -- a stone face
	local stone = hex("8d8f99")
	put(1.7, 2.7, 1.1, 0, 0.1, 0, stone)
	put(1.9, 0.5, 1.3, 0, 0.75, -0.1, stone:Lerp(Color3.new(), 0.25))
	put(0.5, 1.2, 0.6, 0, 0.1, -0.7, stone:Lerp(Color3.new(1, 1, 1), 0.2))
	put(0.42, 0.2, 0.3, 0.5, 0.36, -0.55, c.accent, 0, true)
	put(0.42, 0.2, 0.3, -0.5, 0.36, -0.55, c.accent, 0, true)
	put(0.9, 0.22, 0.3, 0, -0.85, -0.55, stone:Lerp(Color3.new(), 0.45))
	put(2, 0.5, 1.4, 0, 1.5, 0, c.metal)
	put(0.6, 0.6, 0.6, 0, 1.8, -0.4, c.accent, 45, c.glow)
	put(2.2, 0.5, 1.4, 0, -1.6, 0, c.dark)
	put(2.6, 0.4, 1.7, 0, -2, 0, c.metal)
end

-- Long things lie across the picture.
local LEAN = { Weapon = 38, Axe = 20, Dagger = -34, Ring = 10, Signet = -10, Band = -8, Banner = 6, Charm = 8 }

-- The parts of one piece of equipment, at their places. color is its rarity's.
function GearModels.build(gear, color)
	local metal = METALS[gear.Rarity]
	local bright = gear.Rarity == "Legendary" or gear.Rarity == "Mythic"
	local colors = { metal = metal[1], dark = metal[2], accent = color, glow = bright, leaf = if gear.Rarity == "Common" then hex("7fae72") else color }
	local lean = CFrame.Angles(0, 0, math.rad(LEAN[gear.Kind] or 0))
	local parts = {}
	builders[gear.Kind](function(width, height, depth, x, y, z, tint, turn, glow, form, angles)
		local part = ArtifactModels.shape({ width, height, depth, x, y, z, tint, look = if glow then "neon" else nil, shape = form }, 1)
		local spin = if angles then CFrame.Angles(math.rad(angles[1]), math.rad(angles[2]), math.rad(angles[3])) else CFrame.Angles(0, 0, math.rad(turn or 0))
		part.CFrame = lean * CFrame.new(x, y, z) * spin
		table.insert(parts, part)
	end, colors)
	return parts
end

-- Whether every kind has a look.
function GearModels.complete()
	for _, kind in GameConfig.GearKinds do
		if not builders[kind.Id] then
			return false, kind.Id
		end
	end
	return true
end

return GearModels
