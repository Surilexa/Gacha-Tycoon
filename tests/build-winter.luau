-- Builds the two Ultimate heroes of the Christmas gacha and the ice wyrm that fights beside one of them, and saves them to
-- assets/Winter.rbxm.
-- Run from the project folder:  lune run tests/build-winter.luau
-- "Edge" leaves the trail of a melee swing. The wyrm's "Ultimate" is its one big scene: it strikes at Impact / Length of the
-- ultimate (GameConfig.Ultimates).
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Character = require("./character")
local Figure = require("./figure")
local Moves = require("./moves")

local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local hex = Character.hex
local sin, cos, pi, rad = math.sin, math.cos, math.pi, math.rad
local figure, face, calm, with = Figure.new, Figure.face, Figure.calm, Figure.with
local spike, ribbon, snowflake, put, BACK = Figure.spike, Figure.ribbon, Figure.snowflake, Figure.put, Figure.BACK
local shard, smooth = Figure.shard, Figure.smooth
local models = {}

local ICE, ICE_DEEP, ICE_LIGHT, GLOW = hex("8fc6f4"), hex("4f8fdc"), hex("d3ecff"), hex("9fe4ff")

-- A crystal pointed at both ends: at is its widest place, up and down are how far it reaches.
local function crystal(f, joint, name, at, way, up, down, wide, thick, color, dark)
	shard(f, joint, name, at, at + way.Unit * up, wide, thick, color)
	shard(f, joint, name, at, at - way.Unit * down, wide, thick, dark or color)
end

-- A curl of ice that grows out of the back: thick in the middle, deep blue at the root and pale at its pointed end.
local function curl(f, joint, points, count, wide)
	local places, line = smooth(points, count), {}
	for index, at in places do
		local along = (index - 1) / count
		local color = if along < 0.35 then ICE_DEEP elseif along < 0.75 then ICE else ICE_LIGHT
		line[index] = { at.X, at.Y, at.Z, wide * (0.55 + 0.9 * sin(pi * math.min(along * 0.9 + 0.1, 1))), color }
	end
	ribbon(f, "IceCurl", line, wide * 0.5, BACK, function()
		return joint
	end)
	local last, before = places[#places], places[#places - 1]
	shard(f, joint, "IceTip", last - (last - before) * 0.2, last + (last - before).Unit * wide * 2.6, wide * 0.95, wide * 0.4, ICE_LIGHT)
	-- A thorn where the curl bends the most.
	local middle = math.floor(count * 0.55) + 1
	local way = (places[middle + 1] - places[middle]).Unit
	local out = Vector3.new(-way.Y, way.X, 0) * (if points[1].X < 0 then 1 else -1)
	shard(f, joint, "IceThorn", places[middle], places[middle] + (out + way * 0.6).Unit * wide * 2, wide * 0.7, wide * 0.35, ICE)
end

-- A flower of ice crystals that lies on cloth.
local function bloom(f, joint, x, y, z, size)
	for index = 0, 5 do
		local angle = index * pi / 3 + 0.3
		local at = Vector3.new(x, y, z)
		shard(f, joint, "Bloom", at, at + Vector3.new(cos(angle), sin(angle), -0.35) * size * (if index % 2 == 0 then 1 else 0.7), size * 0.42, size * 0.16, if index % 2 == 0 then ICE_LIGHT else ICE)
	end
	f:add(joint, "BloomHeart", size * 0.3, size * 0.3, size * 0.3, x, y, z - size * 0.1, GLOW, { 45, 45, 0 }, "neon")
end

-- Yukihana: the last snow of a mountain that no longer stands. White silk over frozen blue, short pale hair, a wheel of frost
-- behind the head and a sword of clear ice. --------------------------------------------------------------------------
do
	local SILK, SILK_SHADE, SILK_BLUE, TRIM, OBI, OBI_LIGHT = hex("f2f4fc"), hex("d5dcf0"), hex("b3c8ee"), hex("5f86cc"), hex("3d4f8f"), hex("8fa4dc")
	local HAIR, HAIR_SHADE, HAIR_BLUE = hex("e6e6f6"), hex("bfc3e2"), hex("8db4ea")
	local SKIN = hex("fbe6de")
	local f = figure("Yukihana", {
		legs = SILK_SHADE, boots = SILK, metal = TRIM, body = SILK, waist = SILK, sleeve = SILK, hand = SKIN, skin = SKIN, shade = hex("e6c8c4"),
	}, 0.93)
	local x = f.arm
	-- Calm and far away: pale violet eyes half closed.
	face(f, {
		skin = SKIN, shade = hex("ecd0ca"), iris = hex("8a86e0"), brow = HAIR_SHADE, eye = { 0.32, 0.27, 0.3, 0, 3 }, lid = 0.26, lidColor = hex("e3c3cc"), lash = "long",
		brows = { 0.28, 0.045, -3, 0.06 }, nose = "small", mouth = "line", mouthWidth = 0.13, lip = hex("c9808c"), chin = { 0.48, 0.1 }, soft = true,
	})
	-- Hair to the jaw, curved in at the ends, with one blue lock.
	f:add("Head", "HairCap", 1.4, 0.5, 1.32, 0, 5.88, 0.07, HAIR)
	f:add("Head", "HairTop", 1.1, 0.18, 1.02, 0, 6.18, 0.1, HAIR)
	f:both("Head", "Head", "HairCurve", 0.25, 0.25, 1.16, 0.56, 6.07, 0.08, HAIR, { 0, 0, 45 })
	f:add("Head", "HairBack", 1.4, 1.12, 0.36, 0, 5.4, 0.62, HAIR)
	f:add("Head", "HairNape", 1.2, 0.3, 0.3, 0, 4.78, 0.56, HAIR_SHADE, { 14, 0, 0 })
	f:both("Head", "Head", "HairSide", 0.2, 1.24, 1.06, 0.69, 5.36, 0.14, HAIR)
	f:both("Head", "Head", "HairSideIn", 0.18, 0.34, 0.9, 0.66, 4.68, 0.1, HAIR_SHADE, { 0, 0, -16 })
	for _, side in { 1, -1 } do
		f:add("Head", "Lock", 0.2, 1.1, 0.3, side * 0.66, 5.26, -0.5, HAIR, { 0, 0, side * 2 })
		spike(f, "Head", "LockTip", 0.5, 0.22, 0.24, side * 0.66, 4.74, -0.5, if side == 1 then HAIR_BLUE else HAIR_SHADE, 0, 180 - side * 14)
	end
	for _, lock in { { -0.52, 0.34, 0.7, 10, HAIR }, { -0.26, 0.36, 0.62, -4, HAIR_SHADE }, { 0.02, 0.32, 0.84, 9, HAIR }, { 0.28, 0.34, 0.6, -6, HAIR_BLUE }, { 0.53, 0.34, 0.74, -12, HAIR } } do
		spike(f, "Head", "Bang", lock[3], lock[2], 0.16, lock[1], 6.0, -0.65, lock[5], 4, 180 - lock[4])
	end
	spike(f, "Head", "HairTuft", 0.46, 0.3, 0.2, 0.12, 6.2, 0.2, HAIR, -30, -22)
	-- A comb of ice crystals on the left.
	for _, prong in { { 0.72, 8 }, { 0.92, 34 }, { 0.66, 62 }, { 0.5, 100 } } do
		spike(f, "Head", "Comb", prong[1], 0.2, 0.1, -0.66, 5.92, -0.14, if prong[1] > 0.7 then ICE else ICE_LIGHT, 0, prong[2])
	end
	bloom(f, "Head", -0.74, 5.78, -0.42, 0.3)

	-- The kimono: crossed collars, a wide sash with a cord, and silk that falls to the ground.
	f:add("Chest", "Bust", 0.96, 0.4, 0.2, 0, 4.12, -0.36, SILK)
	f:add("Chest", "CollarLeft", 0.2, 1.02, 0.1, 0.17, 4.26, -0.47, SILK_SHADE, { 0, 0, -24 })
	f:add("Chest", "CollarLeftTrim", 0.06, 1.02, 0.12, 0.27, 4.24, -0.47, TRIM, { 0, 0, -24 })
	f:add("Chest", "CollarRight", 0.2, 1.02, 0.1, -0.17, 4.26, -0.5, SILK_BLUE, { 0, 0, 24 })
	f:add("Chest", "CollarRightTrim", 0.06, 1.02, 0.12, -0.27, 4.24, -0.5, TRIM, { 0, 0, 24 })
	f:add("Chest", "CollarBack", 0.86, 0.3, 0.3, 0, 4.66, 0.3, SILK_BLUE)
	f:add("Chest", "Obi", 1.08, 0.62, 0.84, 0, 3.46, 0, OBI)
	f:add("Chest", "ObiEdge", 1.12, 0.07, 0.88, 0, 3.76, 0, OBI_LIGHT)
	f:add("Chest", "ObiEdge", 1.12, 0.07, 0.88, 0, 3.17, 0, OBI_LIGHT)
	f:add("Chest", "ObiCord", 1.14, 0.11, 0.9, 0, 3.47, 0, ICE_LIGHT)
	for _, side in { 1, -1 } do
		f:add("Chest", "CordLoop", 0.34, 0.1, 0.08, side * 0.2, 3.53, -0.48, ICE_LIGHT, { 0, 0, side * 24 })
		f:add("Body", "CordEnd", 0.07, 1.0 + side * 0.2, 0.06, side * 0.1 + 0.05, 2.9 - side * 0.1, -0.56, ICE_LIGHT, { 0, 0, side * 5 })
		f:add("Body", "Tassel", 0.13, 0.24, 0.12, side * 0.15 + 0.05, 2.36 - side * 0.2, -0.56, OBI_LIGHT)
	end
	f:add("Chest", "CordGem", 0.18, 0.18, 0.12, 0, 3.47, -0.5, GLOW, { 0, 0, 45 }, "neon")
	f:add("Chest", "Bow", 1.0, 0.5, 0.2, 0, 3.6, 0.52, OBI)
	f:both("LegR", "LegL", "SkirtFront", 0.6, 2.4, 0.16, f.leg - 0.04, 1.66, -0.38, SILK, { 3, 0, 1 })
	f:both("LegR", "LegL", "SkirtFade", 0.62, 0.5, 0.18, f.leg - 0.02, 0.66, -0.43, SILK_BLUE, { 3, 0, 1 })
	f:add("LegR", "SkirtOverlap", 0.1, 2.3, 0.1, 0.02, 1.72, -0.48, TRIM, { 3, 0, 0 })
	f:both("Body", "Body", "SkirtSide", 0.18, 2.3, 0.84, 0.68, 1.86, 0, SILK, { 0, 0, 7 })
	f:both("Body", "Body", "SkirtSideFade", 0.2, 0.5, 0.88, 0.81, 0.84, 0, SILK_BLUE, { 0, 0, 7 })
	f:add("Cape2", "SkirtBack", 1.3, 2.2, 0.16, 0, 1.94, 0.6, SILK, { -8, 0, 0 })
	-- A train behind, torn into frozen points.
	for index = -2, 2 do
		f:add("Cape2", "Train", 0.42, 1.0, 0.1, index * 0.36, 1.5, 0.84 + math.abs(index) * 0.02, if index % 2 == 0 then SILK_BLUE else SILK_SHADE, { -14, 0, index * 7 })
		spike(f, "Cape2", "TrainTip", 0.7, 0.42, 0.1, index * 0.42, 1.02, 0.96, if index % 2 == 0 then ICE_DEEP else ICE, 14, 180 + index * 8)
	end
	-- An open white coat over it, with frost creeping up from its hem.
	for _, side in { 1, -1 } do
		f:add("Body", "CoatFront", 0.34, 1.9, 0.12, side * 0.6, 2.14, -0.44, SILK, { 7, side * 14, side * 6 })
		f:add("Body", "CoatTrim", 0.06, 1.9, 0.14, side * 0.43, 2.14, -0.48, TRIM, { 7, side * 14, side * 6 })
		spike(f, "Body", "CoatPoint", 0.66, 0.36, 0.12, side * 0.7, 1.24, -0.55, ICE, -7, 180 + side * 6)
	end
	-- Wide sleeves that hang past the knees.
	f:both("ArmR", "ArmL", "Sleeve", 0.56, 0.86, 0.6, x + 0.02, 3.94, 0, SILK)
	f:both("ForeR", "ForeL", "SleeveWide", 0.5, 0.6, 0.86, x + 0.03, 3.26, 0.12, SILK)
	f:both("ForeR", "ForeL", "SleeveDrop", 0.36, 1.1, 0.72, x + 0.05, 2.7, 0.42, SILK_SHADE, { 10, 0, 0 })
	f:both("ForeR", "ForeL", "SleeveFade", 0.38, 0.34, 0.74, x + 0.05, 2.08, 0.3, SILK_BLUE, { 10, 0, 0 })
	f:both("ForeR", "ForeL", "SleeveTrim", 0.4, 0.09, 0.78, x + 0.05, 1.9, 0.26, TRIM, { 10, 0, 0 })
	f:both("ForeR", "ForeL", "Cuff", 0.54, 0.09, 0.9, x + 0.03, 2.95, 0.12, TRIM)
	-- Ice has grown on the shoulders, one sleeve and the hem.
	for _, side in { 1, -1 } do
		for _, thorn in { { 0.62, 0.5, 12, -0.12 }, { 0.8, 0.68, 34, 0.1 }, { 0.94, 0.5, 62, -0.04 } } do
			spike(f, "Chest", "ShoulderIce", thorn[2], 0.24, 0.14, side * thorn[1], 4.5, thorn[4], if thorn[2] > 0.6 then ICE else ICE_LIGHT, 0, side * -thorn[3])
		end
	end
	bloom(f, "Chest", -0.52, 4.4, -0.46, 0.34)
	bloom(f, "ForeL", -x - 0.26, 2.5, 0.1, 0.42)
	bloom(f, "LegL", -0.42, 0.86, -0.56, 0.46)
	bloom(f, "LegL", -0.3, 1.62, -0.52, 0.28)
	f:both("ShinR", "ShinL", "Sandal", 0.56, 0.1, 0.98, f.leg, 0.06, -0.16, OBI)

	-- The wheel of frost: a ring broken at the bottom, with a crystal on each of its seven points.
	f:joint("Halo", "Chest", 0, 5.7, 0.95)
	for index = 0, 15 do
		local angle = rad(-58 + index * 296 / 15)
		f:add("Halo", "Ring", 0.15, 0.4, 0.13, cos(angle) * 1.32, 5.7 + sin(angle) * 1.32, 0.95, if index % 2 == 0 then ICE_DEEP else ICE, { 0, 0, math.deg(angle) })
	end
	for index = 0, 6 do
		local angle = rad(-30 + index * 40)
		local way = Vector3.new(cos(angle), sin(angle), 0)
		local tall = if index == 3 then 0.86 else 0.6
		crystal(f, "Halo", "RingCrystal", Vector3.new(0, 5.7, 0.95) + way * 1.38, way, tall, 0.3, 0.32, 0.16, ICE_LIGHT, ICE)
	end
	-- Curls of ice in three pairs: up beside the wheel, out from the waist and low around the hem.
	f:joint("CurlHigh", "Chest", 0, 4.0, 0.6)
	f:joint("CurlMiddle", "Chest", 0, 3.5, 0.6)
	f:joint("CurlLow", "Body", 0, 2.6, 0.7)
	for _, side in { 1, -1 } do
		local function at(px, py, pz)
			return Vector3.new(px * side, py, pz)
		end
		curl(f, "CurlHigh", { at(0.2, 4.0, 0.62), at(1.2, 3.9, 1.0), at(2.1, 4.7, 1.24), at(2.5, 5.9, 1.2) }, 7, 0.38)
		curl(f, "CurlMiddle", { at(0.2, 3.6, 0.62), at(1.3, 3.0, 1.1), at(2.4, 3.2, 1.3), at(2.7, 3.9, 1.2), at(2.2, 4.16, 1.1) }, 8, 0.28)
		curl(f, "CurlLow", { at(0.3, 2.5, 0.8), at(1.2, 1.6, 1.3), at(2.1, 1.3, 1.5), at(2.5, 2.3, 1.4) }, 7, 0.36)
	end
	-- Two splinters and a snowflake hang in the air.
	crystal(f, "Halo", "Splinter", Vector3.new(1.96, 6.9, 1.0), Vector3.new(0.4, 1, 0), 0.44, 0.24, 0.24, 0.12, ICE_LIGHT, ICE)
	crystal(f, "Halo", "Splinter", Vector3.new(-1.9, 7.0, 1.0), Vector3.new(-0.3, 1, 0), 0.36, 0.2, 0.2, 0.12, ICE_LIGHT, ICE)
	snowflake(f, "Halo", 2.24, 6.0, 0.92, 0.5, ICE_LIGHT, 0)
	snowflake(f, "Halo", -2.2, 6.2, 0.92, 0.42, ICE_LIGHT, 0)

	-- The sword: a dark handle and a long, thin blade of clear ice. The edge is at the back until the arm is raised.
	f:add("Weapon", "Grip", 0.15, 0.78, 0.18, x, 2.8, 0, OBI)
	f:add("Weapon", "GripWrap", 0.17, 0.08, 0.2, x, 2.95, 0, SILK)
	f:add("Weapon", "GripWrap", 0.17, 0.08, 0.2, x, 2.7, 0, SILK)
	f:add("Weapon", "Pommel", 0.2, 0.12, 0.23, x, 3.22, 0, TRIM)
	snowflake(f, "Weapon", x, 2.38, 0, 0.1, ICE_LIGHT, 0)
	for turn = 0, 2 do
		f:add("Weapon", "Guard", 0.12, 0.08, 0.62, x, 2.38, 0, ICE_LIGHT, { 0, turn * 60, 0 })
	end
	local tipY, tipZ = Figure.curve(6, 0.56, 2.32, 0, -4, function(step, y, z, tilt, offset)
		f:add("Weapon", "Blade", 0.07, 0.6, 0.2, x, y, z, if step % 2 == 0 then ICE else ICE_DEEP, { tilt, 0, 0 })
		local edgeY, edgeZ = offset(-0.11)
		f:add("Weapon", if step == 3 then "Edge" else "BladeEdge", 0.05, 0.6, 0.07, x, edgeY, edgeZ, GLOW, { tilt, 0, 0 }, "neon")
	end)
	f:add("Weapon", "BladeTip", 0.06, 0.4, 0.22, x, tipY - 0.16, tipZ + 0.02, ICE_LIGHT, { 156, 0, 0 }, "wedge")

	-- The wheel rocks slowly and the curls of ice sway.
	local function drift(t)
		local a = t * 2 * pi
		return {
			Halo = { 0, 0, 5 * sin(a), 0, 0.07 * sin(a - 0.6), 0 },
			CurlHigh = { 3 * sin(a - 0.4), 0, 2 * sin(a) }, CurlMiddle = { 4 * sin(a - 1), 3 * sin(a), 0 }, CurlLow = { 4 * sin(a - 1.6), 0, -2 * sin(a) },
		}
	end
	calm(f, { ArmR = { 6, 0, 22 }, ForeR = { 30, 0, -4 }, Weapon = { 14, 0, 6 }, ArmL = { 6, 0, -26 }, ForeL = { 26, 0, 8 } }, 6, drift)
	f:keys("Leap", 1, 2, with(Figure.AIR, { ArmR = { 106, 0, 36 }, ForeR = { 14, 0, 6 }, Weapon = { 0, -76, 0 }, ArmL = { 60, 0, -30 }, ForeL = { 50, 0, 10 }, Chest = { -4, -50, 0 }, Head = { 14, 46, 0 } }), { { 0, {} }, { 0.5, { Cape2 = { -30, 0, 0 } } } }, drift)
	Moves.cross(f, Figure.PLANTED, drift)
	table.insert(models, f:finish(7.1))
end

-- Halvard: the king who made peace with winter. White fur over midnight blue, armour of silver thorns, horns of ice and a
-- greatsword that is half ice and half bone. -------------------------------------------------------------------------
do
	local NAVY, NAVY_LIGHT, NAVY_DARK, LINING = hex("232a5e"), hex("36408a"), hex("191d40"), hex("a9a6dc")
	local SILVER, SILVER_LIGHT, SILVER_DARK = hex("b9bccb"), hex("e2e4ee"), hex("7d8197")
	local FUR, FUR_LIGHT, FUR_SHADE = hex("eceaf4"), hex("ffffff"), hex("c9c6dc")
	local HAIR, HAIR_SHADE = hex("f2f1f8"), hex("c6c8dc")
	local SKIN = hex("ecdcd8")
	local f = figure("Halvard", {
		legs = NAVY_DARK, boots = SILVER_DARK, metal = SILVER_LIGHT, body = NAVY, waist = NAVY_DARK, sleeve = NAVY, hand = SILVER_LIGHT, skin = SKIN, shade = hex("d2bcba"),
	}, 1.2)
	local x = f.arm
	-- Stern: heavy brows, pale eyes and scales of frost on one cheek.
	face(f, {
		skin = SKIN, shade = hex("d8c2c0"), iris = hex("6cc8f0"), brow = HAIR_SHADE, eye = { 0.3, 0.19, 0.29, 0, 7 }, lid = 0.2, lash = "thin",
		brows = { 0.4, 0.09, 16, -0.05 }, nose = "long", mouth = "frown", mouthWidth = 0.2, lip = hex("a88484"), chin = { 0.74, 0.16 },
	})
	for index, scale in { { -0.5, 4.96 }, { -0.4, 4.84 }, { -0.54, 4.8 }, { -0.46, 4.68 }, { -0.56, 5.1 } } do
		f:add("Head", "FrostScale", 0.1, 0.1, 0.04, scale[1], scale[2], -0.565, if index % 2 == 0 then ICE else ICE_LIGHT, { 0, 0, 45 })
	end
	-- White hair swept back like a mane, with long locks in front of the ears.
	f:add("Head", "HairCap", 1.4, 0.46, 1.3, 0, 5.9, 0.06, HAIR)
	f:add("Head", "HairBack", 1.42, 1.2, 0.36, 0, 5.36, 0.6, HAIR_SHADE)
	f:both("Head", "Head", "HairSide", 0.18, 1.1, 0.9, 0.68, 5.4, 0.2, HAIR)
	for _, tuft in {
		{ -0.44, 6.0, -0.5, 0.62, 0.42, 34, -34 }, { -0.1, 6.06, -0.56, 0.7, 0.42, 10, -40 }, { 0.26, 6.04, -0.52, 0.66, 0.42, -18, -36 }, { 0.54, 5.96, -0.4, 0.56, 0.36, -42, -30 },
		{ -0.4, 6.08, 0, 0.6, 0.46, 26, -58 }, { 0.06, 6.1, 0, 0.66, 0.5, -4, -60 }, { 0.44, 6.06, 0.04, 0.6, 0.44, -28, -56 },
	} do
		spike(f, "Head", "Mane", tuft[4], tuft[5], 0.24, tuft[1], tuft[2], tuft[3], if tuft[3] < -0.5 then HAIR_SHADE else HAIR, -tuft[7], tuft[6])
	end
	for _, side in { 1, -1 } do
		spike(f, "Head", "Bang", 0.66, 0.26, 0.14, side * 0.44, 6.0, -0.64, HAIR, 0, 180 - side * 20)
		f:add("Head", "Lock", 0.18, 0.9, 0.24, side * 0.7, 5.0, -0.4, HAIR, { 0, 0, side * 6 })
		spike(f, "Head", "LockTip", 0.6, 0.2, 0.18, side * 0.76, 4.6, -0.42, HAIR_SHADE, 0, 180 + side * 4)
		-- Horns of ice curve out, back and up.
		local horn = smooth({ Vector3.new(side * 0.5, 6.0, 0), Vector3.new(side * 1.0, 6.2, 0.2), Vector3.new(side * 1.2, 6.74, 0.3), Vector3.new(side * 0.96, 7.2, 0.16) }, 5)
		local line = {}
		for index, at in horn do
			line[index] = { at.X, at.Y, at.Z, 0.36 - index * 0.036, if index % 2 == 0 then ICE else GLOW }
		end
		ribbon(f, "Horn", line, 0.24, BACK, function()
			return "Head"
		end)
		shard(f, "Head", "HornTip", horn[6], horn[6] + (horn[6] - horn[5]).Unit * 0.46, 0.18, 0.14, ICE_LIGHT)
		shard(f, "Head", "HornThorn", horn[4], horn[4] + Vector3.new(side * 0.34, 0.3, 0.1), 0.18, 0.12, ICE_LIGHT)
	end
	f:add("Head", "Circlet", 1.3, 0.09, 0.08, 0, 5.74, -0.62, SILVER_LIGHT)
	spike(f, "Head", "CircletPoint", 0.34, 0.24, 0.1, 0, 5.76, -0.66, SILVER_LIGHT, 0, 0)
	f:add("Head", "CircletGem", 0.14, 0.14, 0.1, 0, 5.74, -0.68, GLOW, { 0, 0, 45 }, "neon")

	-- Dark coat under a breastplate edged with silver thorns, and cords between two brooches.
	f:add("Chest", "HighCollar", 0.98, 0.34, 0.92, 0, 4.64, 0, NAVY_DARK)
	f:add("Chest", "CollarTrim", 1.02, 0.07, 0.96, 0, 4.78, 0, SILVER)
	f:add("Chest", "Breastplate", 1.16, 0.9, 0.16, 0, 4.06, -0.5, NAVY_LIGHT)
	for _, side in { 1, -1 } do
		f:add("Chest", "PlateEdge", 0.09, 0.9, 0.2, side * 0.34, 4.06, -0.52, SILVER, { 0, 0, side * -22 })
		f:add("Chest", "PlateRib", 0.44, 0.08, 0.2, side * 0.34, 3.78, -0.52, SILVER_LIGHT, { 0, 0, side * 26 })
		spike(f, "Chest", "PlateThorn", 0.3, 0.16, 0.12, side * 0.5, 4.24, -0.56, SILVER_LIGHT, 0, side * -50)
		f:add("Chest", "Brooch", 0.24, 0.24, 0.12, side * 0.66, 4.42, -0.6, SILVER_LIGHT, { 0, 0, 45 })
		snowflake(f, "Chest", side * 0.66, 4.42, -0.66, 0.42, SILVER_LIGHT, 0)
		f:add("Chest", "BroochGem", 0.12, 0.12, 0.1, side * 0.66, 4.42, -0.7, GLOW, { 0, 0, 45 }, "neon")
	end
	f:add("Chest", "PlateGem", 0.2, 0.3, 0.1, 0, 4.3, -0.6, GLOW, { 0, 0, 45 }, "neon")
	for index = -2, 2 do
		f:add("Chest", "Cord", 0.3, 0.07, 0.07, index * 0.25, 4.02 + index * index * 0.07, -0.64, SILVER_LIGHT, { 0, 0, index * 16 })
		f:add("Chest", "CordLow", 0.3, 0.06, 0.06, index * 0.25, 3.84 + index * index * 0.09, -0.64, SILVER, { 0, 0, index * 20 })
	end
	f:add("Body", "Belt", 1.44, 0.24, 1.0, 0, 3.12, 0, SILVER_DARK)
	f:add("Body", "BeltPlate", 0.5, 0.4, 0.12, 0, 3.12, -0.54, SILVER_LIGHT, { 0, 0, 45 })
	f:add("Body", "BeltGem", 0.2, 0.2, 0.12, 0, 3.12, -0.6, GLOW, { 0, 0, 45 }, "neon")
	f:both("Body", "Body", "HipPlate", 0.44, 0.62, 0.16, 0.6, 2.8, -0.46, SILVER_DARK, { 8, 0, 14 })
	for _, side in { 1, -1 } do
		spike(f, "Body", "HipThorn", 0.4, 0.4, 0.14, side * 0.68, 2.52, -0.5, SILVER, -8, 180 + side * 14)
		f:add("Body", "BeltCord", 0.07, 0.9, 0.07, side * 0.3, 2.66, -0.58, SILVER_LIGHT, { 0, 0, side * 10 })
		f:add("Body", "BeltTassel", 0.14, 0.4, 0.13, side * 0.38, 2.04, -0.58, FUR)
	end
	-- A long tabard with a snow crest.
	f:add("Body", "Tabard", 0.6, 1.5, 0.1, 0, 2.26, -0.54, NAVY_LIGHT, { 4, 0, 0 })
	f:both("Body", "Body", "TabardTrim", 0.07, 1.5, 0.13, 0.3, 2.26, -0.54, SILVER, { 4, 0, 0 })
	spike(f, "Body", "TabardPoint", 0.36, 0.66, 0.11, 0, 1.52, -0.6, SILVER, -4, 180)
	snowflake(f, "Body", 0, 1.94, -0.62, 0.5, SILVER_LIGHT, 4)
	-- Legs in silver thorns.
	f:both("LegR", "LegL", "Cuisse", 0.56, 0.7, 0.16, f.leg + 0.04, 2.2, -0.36, SILVER_DARK, { 3, 0, 0 })
	f:both("ShinR", "ShinL", "Greave", 0.52, 1.0, 0.18, f.leg, 0.94, -0.38, NAVY)
	for _, side in { 1, -1 } do
		local leg, shin = if side == 1 then "LegR" else "LegL", if side == 1 then "ShinR" else "ShinL"
		local lx = side * f.leg
		spike(f, leg, "CuisseThorn", 0.34, 0.3, 0.12, lx + side * 0.2, 2.3, -0.42, SILVER, 0, side * -30)
		f:add(leg, "CuisseRib", 0.6, 0.08, 0.2, lx, 1.96, -0.38, SILVER_LIGHT, { 0, 0, side * 12 })
		spike(f, shin, "KneeThorn", 0.52, 0.42, 0.16, lx, 1.44, -0.42, SILVER_LIGHT, -10, 0)
		spike(f, shin, "KneePoint", 0.4, 0.42, 0.16, lx, 1.44, -0.42, SILVER, 6, 180)
		for step = 0, 2 do
			f:add(shin, "GreaveRib", 0.34, 0.07, 0.12, lx + side * 0.12, 1.1 - step * 0.26, -0.48, SILVER_LIGHT, { 0, 0, side * -28 })
			f:add(shin, "GreaveRib", 0.34, 0.07, 0.12, lx - side * 0.12, 1.1 - step * 0.26, -0.48, SILVER, { 0, 0, side * 28 })
		end
		put(f, f:add(shin, "BootPoint", 0.5, 0.5, 0.3, 0, 0, 0, SILVER_LIGHT, nil, "wedge"), shin, CFrame.new(lx, 0.2, -0.86) * CFrame.Angles(-pi / 2, 0, 0) * CFrame.Angles(0, pi, 0))
	end
	-- Arms: dark sleeves, and vambraces with thorns that stand off the elbow.
	f:both("ForeR", "ForeL", "Vambrace", 0.6, 0.6, 0.62, x, 3.2, 0, SILVER_DARK)
	f:both("ForeR", "ForeL", "VambraceTop", 0.66, 0.12, 0.68, x, 3.46, 0, SILVER_LIGHT)
	f:both("ForeR", "ForeL", "VambraceLow", 0.62, 0.1, 0.64, x, 2.96, 0, SILVER)
	for _, side in { 1, -1 } do
		local joint = if side == 1 then "ForeR" else "ForeL"
		for step = 0, 1 do
			spike(f, joint, "VambraceThorn", 0.4, 0.22, 0.12, side * (x + 0.28), 3.12 + step * 0.26, 0, SILVER_LIGHT, 0, side * (-52 + step * 14))
		end
	end

	-- The mantle: rows of white fur over both shoulders and far down the back.
	f:add("Chest", "Mantle", 2.0, 0.44, 1.2, 0, 4.62, 0.24, FUR)
	f:both("Chest", "Chest", "MantleShoulder", 0.76, 0.6, 1.24, 1.12, 4.46, 0.1, FUR, { 0, 0, -26 })
	local function tuft(joint, tx, ty, tz, long, wide, lean, tilt, color)
		spike(f, joint, "Fur", long, wide, 0.2, tx, ty, tz, color, lean, tilt)
	end
	for _, side in { 1, -1 } do
		for index = 0, 3 do
			tuft("Chest", side * (0.62 + index * 0.26), 4.6 - index * 0.06, -0.5 + index * 0.05, 0.62 + index * 0.05, 0.4, 0, 180 + side * (index * 9 - 6), if index % 2 == 0 then FUR_LIGHT else FUR)
			local out = -0.4 + index * 0.32
			put(f, f:add("Chest", "Fur", 0.2, 0.66, 0.4, 0, 0, 0, if index % 2 == 0 then FUR else FUR_LIGHT, nil, "wedge"), "Chest", CFrame.new(side * (1.5 + index % 2 * 0.05), 4.1, out) * CFrame.Angles(0, 0, side * 0.2) * CFrame.Angles(pi, 0, 0))
		end
		-- One long strand of fur hangs in front on the left, a shorter one on the right.
		for step = 0, if side < 0 then 3 else 1 do
			tuft("Chest", side * (0.86 - step * 0.03), 4.24 - step * 0.34, -0.56, 0.6, 0.44 - step * 0.04, 0, 180 + side * (if step % 2 == 0 then 6 else -6), if step % 2 == 0 then FUR_LIGHT else FUR_SHADE)
		end
	end
	f:add("Cape1", "FurCape", 2.0, 1.3, 0.24, 0, 3.86, 0.76, FUR, { -5, 0, 0 })
	for row = 0, 3 do
		for index = -2, 2 do
			local shift = if row % 2 == 0 then 0 else 0.2
			tuft(if row < 3 then "Cape1" else "Cape2", index * 0.42 + shift, 4.3 - row * 0.44, 0.86 + row * 0.06, 0.66, 0.5, 6, 180 + index * 4, if (row + index) % 3 == 0 then FUR_SHADE elseif row % 2 == 0 then FUR_LIGHT else FUR)
		end
	end
	-- The cape below it, midnight blue with silver frost along the hem, over a lavender lining.
	for index = -2, 2 do
		local px, turn = index * 0.44, index * 7
		f:add("Cape2", "Cape", 0.5, 2.0, 0.1, px * 1.06, 2.0, 0.86, if index % 2 == 0 then NAVY else NAVY_LIGHT, { -10, 0, turn })
		f:add("Cape2", "CapeLining", 0.46, 1.94, 0.06, px * 1.06, 2.02, 0.77, LINING, { -10, 0, turn })
		f:add("Cape2", "CapeHem", 0.52, 0.12, 0.14, px * 1.3, 1.06, 1.03, SILVER_LIGHT, { -10, 0, turn })
		spike(f, "Cape2", "CapeFrost", 0.62, 0.26, 0.06, px * 1.27, 1.12, 1.07, SILVER, -10, turn)
		spike(f, "Cape2", "CapePoint", 0.36, 0.5, 0.12, px * 1.32, 1.02, 1.03, SILVER, 10, 180 + turn)
	end
	f:both("Body", "Body", "CoatSide", 0.14, 1.7, 0.86, 0.86, 2.2, 0.1, NAVY, { 0, 0, 10 })
	f:both("Body", "Body", "CoatSideHem", 0.18, 0.12, 0.9, 1.0, 1.36, 0.1, SILVER_LIGHT, { 0, 0, 10 })

	-- The greatsword: a grip of dark leather, a guard of bone thorns, and a blade of ice with a barbed silver spine. The edge
	-- is at the back until the arm is raised.
	f:add("Weapon", "Grip", 0.18, 1.0, 0.2, x, 2.86, 0, NAVY_DARK)
	f:add("Weapon", "GripRing", 0.22, 0.08, 0.24, x, 3.06, 0, SILVER)
	f:add("Weapon", "GripRing", 0.22, 0.08, 0.24, x, 2.62, 0, SILVER)
	crystal(f, "Weapon", "Pommel", Vector3.new(x, 3.42, 0), Vector3.new(0, 1, 0), 0.3, 0.16, 0.26, 0.22, ICE_LIGHT, ICE)
	local across = Vector3.new(1, 0, 0) -- pieces that are flat towards the side of the blade
	f:add("Weapon", "Guard", 0.3, 0.3, 0.96, x, 2.28, 0, SILVER)
	f:add("Weapon", "GuardGem", 0.34, 0.24, 0.24, x, 2.28, 0, GLOW, { 45, 0, 0 }, "neon")
	for _, side in { 1, -1 } do
		shard(f, "Weapon", "GuardThorn", Vector3.new(x, 2.3, side * 0.44), Vector3.new(x, 2.52, side * 0.98), 0.24, 0.2, SILVER_LIGHT, across)
		shard(f, "Weapon", "GuardThorn", Vector3.new(x, 2.2, side * 0.36), Vector3.new(x, 1.72, side * 0.66), 0.2, 0.18, SILVER, across)
	end
	for step = 0, 4 do
		local y, wide = 1.9 - step * 0.54, 0.5 - step * 0.03
		f:add("Weapon", "Blade", 0.14, 0.58, wide, x, y, 0.08, if step % 2 == 0 then ICE else ICE_LIGHT)
		f:add("Weapon", if step == 2 then "Edge" else "BladeEdge", 0.08, 0.58, 0.12, x, y, 0.08 + wide / 2 + 0.03, GLOW, nil, "neon")
		f:add("Weapon", "Spine", 0.2, 0.56, 0.16, x, y, -0.2, if step % 2 == 0 then SILVER else SILVER_DARK)
		shard(f, "Weapon", "Barb", Vector3.new(x, y + 0.2, -0.24), Vector3.new(x, y - 0.12, -0.62 + step * 0.05), 0.3, 0.13, SILVER_LIGHT, across)
	end
	shard(f, "Weapon", "BladeTip", Vector3.new(x, -0.52, 0.04), Vector3.new(x, -1.2, 0.0), 0.44, 0.13, ICE_LIGHT, across)
	-- He rests on the sword, point down before him, with the other hand held out.
	calm(f, { ArmR = { 40, 0, 18 }, ForeR = { 64, 0, -6 }, Weapon = { -104, 65, 0 }, ArmL = { 16, 0, -24 }, ForeL = { 46, 0, 0 } }, -8)
	Moves.cleave(f)
	table.insert(models, f:finish(7.2))
end

-- The Rimewyrm: Halvard's oath in the shape of a dragon. It has no wings: a long body of ice that arches over his shoulders,
-- with a crest of blades down its back. --------------------------------------------------------------------------------
do
	local BODY, BODY_DARK, BELLY, CREST, EYE, FANG = hex("7fc4ee"), hex("4a92d4"), hex("d9f2ff"), hex("bfe8ff"), hex("62f4ff"), hex("f4fbff")
	local f = Character.new("Rimewyrm")
	local at = Vector3.new
	-- The line of its back, from the middle of the arch to the head and to the tail.
	local front = smooth({ at(-0.4, 7.0, 0.9), at(1.0, 7.3, 0.7), at(2.1, 6.9, 0.1), at(2.5, 6.0, -0.7), at(2.3, 5.6, -1.6) }, 8)
	local back = smooth({ at(-0.4, 7.0, 0.9), at(-1.8, 6.5, 1.1), at(-2.9, 5.3, 1.2), at(-3.2, 3.7, 1.1), at(-2.5, 2.2, 0.9), at(-1.2, 1.5, 0.9), at(-0.3, 2.2, 1.0) }, 13)
	f:joint("Body", "Root", 0, 4.6, 0.8)
	local joints = { front = {}, back = {} }
	local function chain(places, names, list)
		local parent = "Body"
		local each = (#places - 1) / #names
		for index, name in names do
			local place = places[math.floor((index - 1) * each) + 1]
			f:joint(name, parent, place.X, place.Y, place.Z)
			parent = name
		end
		for index = 1, #places - 1 do
			list[index] = names[math.min(math.floor((index - 1) / each) + 1, #names)]
		end
	end
	chain(front, { "Neck1", "Neck2" }, joints.front)
	chain(back, { "Tail1", "Tail2", "Tail3" }, joints.back)
	local middle = at(0, 4.2, 0.4)
	local function draw(places, list, thick)
		for index = 1, #places - 1 do
			local a, b, joint = places[index], places[index + 1], list[index]
			local wide = thick(index / (#places - 1))
			local center = a:Lerp(b, 0.5)
			-- Outwards from the arch is up for the dragon.
			local out = ((center - middle) * at(1, 1, 0.3)).Unit
			local frame = CFrame.lookAt(center, b, out)
			local long = (b - a).Magnitude + wide * 0.35
			local up = frame.UpVector
			put(f, f:add(joint, "Scale", wide, wide * 0.9, long, 0, 0, 0, if index % 2 == 0 then BODY else BODY_DARK), joint, frame)
			put(f, f:add(joint, "Belly", wide * 0.7, wide * 0.3, long * 0.92, 0, 0, 0, BELLY), joint, frame * CFrame.new(0, -wide * 0.42, 0))
			local lean = if places == front then -1 else 1 -- the blades of the crest point to the tail
			local along = (b - a).Unit * lean
			shard(f, joint, "Crest", center + up * wide * 0.36, center + up * wide * 1.15 + along * wide * 0.8, wide * 0.8, 0.14, CREST, frame.RightVector)
			for _, side in { 1, -1 } do
				local edge = center + frame.RightVector * side * wide * 0.42
				shard(f, joint, "Fin", edge, edge + frame.RightVector * side * wide * 0.55 + along * wide * 0.8, wide * 0.5, 0.1, if index % 2 == 0 then ICE_LIGHT else CREST, up)
			end
		end
	end
	draw(front, joints.front, function(t)
		return 0.98 - t * 0.2
	end)
	draw(back, joints.back, function(t)
		return 0.98 - t * 0.74
	end)
	-- The end of the tail spreads into three blades.
	local tip, before = back[#back], back[#back - 1]
	local way = (tip - before).Unit
	for index = -1, 1 do
		local out = CFrame.Angles(0, 0, index * 0.7) * way
		shard(f, "Tail3", "TailBlade", tip, tip + out * (if index == 0 then 1.1 else 0.76), 0.34, 0.12, CREST)
	end
	-- The head looks ahead: a long snout, burning eyes and a crown of ice.
	local neck = front[#front]
	local hx, hy, hz = neck.X, neck.Y, neck.Z
	f:joint("Head", "Neck2", hx, hy, hz)
	f:joint("Jaw", "Head", hx, hy - 0.12, hz - 0.3)
	f:add("Head", "Skull", 1.0, 0.76, 0.94, hx, hy + 0.12, hz - 0.3, BODY)
	f:add("Head", "Brow", 0.84, 0.24, 1.0, hx, hy + 0.54, hz - 0.46, BODY_DARK, { -8, 0, 0 })
	f:add("Head", "Snout", 0.74, 0.42, 1.24, hx, hy + 0.12, hz - 1.26, BODY)
	f:add("Head", "SnoutRidge", 0.36, 0.2, 1.3, hx, hy + 0.38, hz - 1.2, CREST, { 6, 0, 0 })
	f:add("Head", "Nose", 0.62, 0.3, 0.3, hx, hy + 0.12, hz - 1.92, BODY_DARK)
	for _, side in { 1, -1 } do
		f:add("Head", "Eye", 0.1, 0.16, 0.34, hx + side * 0.48, hy + 0.32, hz - 0.62, EYE, { -14, side * 12, 0 }, "neon")
		f:add("Head", "BrowRidge", 0.2, 0.14, 0.62, hx + side * 0.44, hy + 0.52, hz - 0.6, CREST, { -16, side * 10, 0 })
		shard(f, "Head", "Horn", at(hx + side * 0.34, hy + 0.5, hz), at(hx + side * 0.7, hy + 1.3, hz + 1.2), 0.3, 0.22, CREST, at(1, 0, 0))
		shard(f, "Head", "Horn", at(hx + side * 0.46, hy + 0.2, hz + 0.05), at(hx + side * 1.15, hy + 0.5, hz + 0.95), 0.26, 0.16, ICE_LIGHT, at(0, 1, 0))
		shard(f, "Head", "Horn", at(hx + side * 0.44, hy - 0.1, hz), at(hx + side * 1.05, hy - 0.4, hz + 0.7), 0.24, 0.14, CREST, at(0, 1, 0))
		for tooth = 0, 3 do
			shard(f, "Head", "Tooth", at(hx + side * (0.32 - tooth * 0.02), hy - 0.06, hz - 1.0 - tooth * 0.28), at(hx + side * (0.32 - tooth * 0.02), hy - 0.38 - (tooth % 3) * 0.05, hz - 1.02 - tooth * 0.28), 0.15, 0.1, FANG)
			shard(f, "Jaw", "Tooth", at(hx + side * (0.26 - tooth * 0.02), hy - 0.42, hz - 0.96 - tooth * 0.26), at(hx + side * (0.26 - tooth * 0.02), hy - 0.18, hz - 0.96 - tooth * 0.26), 0.12, 0.09, FANG)
		end
	end
	f:add("Jaw", "JawBone", 0.62, 0.22, 1.5, hx, hy - 0.5, hz - 1.08, BODY_DARK, { -4, 0, 0 })
	f:add("Jaw", "Tongue", 0.3, 0.08, 1.0, hx, hy - 0.36, hz - 0.9, GLOW, { -4, 0, 0 }, "neon")
	shard(f, "Jaw", "Beard", at(hx, hy - 0.56, hz - 1.4), at(hx, hy - 1.2, hz - 1.0), 0.3, 0.12, CREST, at(1, 0, 0))
	f:add("Head", "Maw", 0.2, 0.2, 0.2, hx, hy - 0.2, hz - 1.9, GLOW, nil, "neon")

	local function coil(t, force)
		local a = t * 2 * pi
		return {
			Body = { 0, 0, 1.5 * sin(a), 0, 0.12 * sin(a), 0 },
			Neck1 = { 0, 4 * sin(a - 0.6) * force, 3 * sin(a - 0.3) * force }, Neck2 = { 4 * sin(a - 1) * force, 5 * sin(a - 1.2) * force, 0 },
			Tail1 = { 0, 5 * sin(a - 0.8) * force, 3 * sin(a - 0.5) * force }, Tail2 = { 0, 7 * sin(a - 1.5) * force, 4 * sin(a - 1.2) * force }, Tail3 = { 6 * sin(a - 2) * force, 10 * sin(a - 2.2) * force, 6 * sin(a - 2) * force },
		}
	end
	f:record("Idle", 3, 14, function(t)
		local s = sin(t * 2 * pi)
		return with(coil(t, 1), { Head = { 4 * s, 6 * sin(t * 2 * pi - 1), 0 }, Jaw = { -6 - 5 * s, 0, 0 } })
	end)
	-- It snaps at the enemy with both cuts of its king.
	local drawn = { Neck1 = { 10, 0, 8 }, Neck2 = { 24, 0, 0, 0, 0.1, 0.5 }, Head = { -20, 0, 0 }, Jaw = { -34, 0, 0 } }
	local bite = { Neck1 = { -14, 10, -6, 0, 0, -0.4 }, Neck2 = { -22, 8, 0, 0, -0.5, -1.3 }, Head = { 18, 0, 0 }, Jaw = { -2, 0, 0 } }
	local function sway(t)
		local pose = coil(t, 1.4)
		pose.Neck1, pose.Neck2 = nil, nil
		return pose
	end
	f:keys("Attack", 1, 24, {}, { { 0, with(drawn, { Jaw = { -40, 0, 0 } }) }, { 0.1, bite }, { 0.22, bite }, { 0.38, drawn }, { 0.48, bite }, { 0.62, bite }, { 0.88, drawn } }, sway)
	-- It rises out of the ground, rears back with open jaws and breathes winter over the arena.
	local buried = { Neck1 = { 0, 0, 8 }, Neck2 = { 30, 0, 0 }, Head = { 20, 0, 0 }, Jaw = { 0, 0, 0 } }
	local reared = { Neck1 = { 12, 0, 6, 0, 0.4, 0.5 }, Neck2 = { 24, 0, 0, 0, 0.5, 0.6 }, Head = { -14, 0, 0 }, Jaw = { -8, 0, 0 } }
	local breath = { Neck1 = { -10, 20, -4, 0, 0, -0.4 }, Neck2 = { -20, 24, 0, 0, -0.2, -1.2 }, Head = { -8, 20, 0 }, Jaw = { -46, 0, 0 } }
	f:record("Ultimate", 3.4, 40, function(t)
		local pose = coil(t * 2 % 1, 1.3)
		local function between(from, to, share)
			share = math.clamp(share, 0, 1)
			share = share * share * (3 - 2 * share)
			for _, joint in { "Neck1", "Neck2", "Head", "Jaw" } do
				local values = {}
				for index = 1, 6 do
					values[index] = (from[joint][index] or 0) + ((to[joint][index] or 0) - (from[joint][index] or 0)) * share
				end
				pose[joint] = values
			end
		end
		if t < 0.42 then
			between(buried, reared, (t - 0.1) / 0.3)
		elseif t < 0.62 then
			between(reared, breath, (t - 0.5) / 0.09)
		else
			-- The breath sweeps from one side of the arena to the other.
			between(breath, with(breath, { Neck1 = { -10, -26, -4, 0, 0, -0.4 }, Neck2 = { -20, -28, 0, 0, -0.2, -1.2 }, Head = { -8, -20, 0 } }), (t - 0.62) / 0.24)
		end
		local risen = math.clamp(t / 0.3, 0, 1)
		pose.Body = { 0, 0, 0, 0, -6.5 * (1 - risen) ^ 2 + 0.2 * sin(t * 12), 0 }
		return pose
	end)
	for _, part in f.model:GetChildren() do
		if part.Transparency == 0 then
			part.Transparency = if part.Material.Name == "Neon" then 0.05 else 0.2
		end
	end
	table.insert(models, f:finish(8.6))
end

fs.writeFile("assets/Winter.rbxm", roblox.serializeModel(models))
print("wrote assets/Winter.rbxm")
