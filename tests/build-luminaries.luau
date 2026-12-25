-- Builds the newer Rare, Epic and Legendary companions out of smooth blocks and saves them to assets/Luminaries.rbxm.
-- Run from the project folder:  lune run tests/build-luminaries.luau
-- "Edge" leaves the trail of a melee swing. "Muzzle" is where a spell leaves from.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Character = require("./character")
local Figure = require("./figure")
local Moves = require("./moves")

local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local hex = Character.hex
local sin, cos, pi = math.sin, math.cos, math.pi
local INK, WHITE = hex("1d1820"), hex("ffffff")
local figure, face, calm, with = Figure.new, Figure.face, Figure.calm, Figure.with
local robe, sleeves = Moves.robe, Moves.sleeves
local luminaries = {}

-- Hair over the top and back of the head. Each tuft is { x, y, z, width, height, lean, colour }.
local function hair(f, main, shade, tufts)
	f:add("Head", "HairCap", 1.38, 0.46, 1.26, 0, 5.92, 0.07, main)
	f:add("Head", "HairBack", 1.38, 1.2, 0.34, 0, 5.38, 0.58, shade)
	f:both("Head", "Head", "HairSide", 0.17, 1.0, 0.7, 0.67, 5.45, 0.24, shade)
	for _, tuft in tufts do
		f:add("Head", "Tuft", tuft[4], tuft[5], 0.22, tuft[1], tuft[2], tuft[3], tuft[7] or main, { 0, 0, tuft[6] })
	end
end

-- Long hair on the two swinging hair joints. width and long scale it.
local function longHair(f, main, light, width, long)
	for _, strand in { { -0.46, 0.58, 1.8, -7, main }, { 0.46, 0.58, 1.8, 7, main }, { 0, 0.5, 1.9, 0, light }, { -0.86, 0.3, 1.4, -18, light }, { 0.86, 0.3, 1.4, 18, light } } do
		f:add("Hair1", "Strand", strand[2] * width, strand[3], 0.3 + strand[2] * 0.2, strand[1] * width, 4.6, 0.92 + strand[2] * 0.2, strand[5], { -8, 0, strand[4] })
	end
	for _, strand in { { -0.56, 0.48, 1.8, -10, main }, { 0.56, 0.48, 1.7, 10, main }, { 0, 0.42, 2.1, 0, light }, { -1.02, 0.26, 1.2, -24, light }, { 1.02, 0.26, 1.2, 24, light } } do
		f:add("Hair2", "Strand", strand[2] * width, strand[3] * long, 0.28, strand[1] * width, 3.95 - strand[3] * long / 2, 1.14, strand[5], { -9, 0, strand[4] })
	end
end

-- A pair of feathered wings on their own joints. rows lists { length, colour } from the top row down.
local function wings(f, bone, rows, spread)
	f:joint("WingR", "Chest", 0.3, 4.4, 0.55)
	f:joint("WingL", "Chest", -0.3, 4.4, 0.55)
	f:both("WingR", "WingL", "WingArm", 1.5, 0.24, 0.22, 0.95, 4.95, 0.72, bone, { 0, -14, 40 })
	f:both("WingR", "WingL", "WingArm", 1.3, 0.2, 0.2, 1.98, 5.3, 0.98, bone, { 0, -14, -14 })
	for row, entry in rows do
		for index = 0, 5 do
			local along = index / 5
			local long = entry[1] * (0.75 + 0.5 * along)
			local x = 0.55 + along * 1.95
			local top = 4.7 + sin(along * pi * 0.62) * 0.62
			local lean = (10 + along * 34) * spread
			f:both("WingR", "WingL", "Feather", 0.42, long, 0.1, x + sin(math.rad(lean)) * long / 2, top - cos(math.rad(lean)) * long / 2, 0.86 + along * 0.2 - row * 0.08, if index % 2 == 0 then entry[2] else entry[3], { 0, -10, lean })
		end
	end
end
local function flap(beats, wide)
	return function(t)
		local s = sin(t * 2 * pi * beats)
		return { WingR = { 0, -10 - wide * s, 6 * s }, WingL = { 0, 10 + wide * s, -6 * s } }
	end
end

-- Ivo: a mourner who reads for the dead. A black lace veil, dusk-blue sleeves, pearls and a small bell. ------------
do
	local BLACK, GREY, DUSK, DUSK_LIGHT = hex("23222b"), hex("3b3947"), hex("5a62a0"), hex("8d95cc")
	local PEARL, GOLD, SOUL, SOUL_LIGHT, HAIR = hex("ebe8f2"), hex("cfae66"), hex("a27cff"), hex("ddd0ff"), hex("2b2830")
	local SKIN = hex("efd6cb")
	local f = figure("Ivo", {
		legs = BLACK, boots = BLACK, metal = GOLD, body = GREY, waist = BLACK, sleeve = DUSK, hand = SKIN, skin = SKIN, shade = hex("cfa99f"),
	}, 0.96)
	-- Distant: violet eyes half covered by hair.
	face(f, {
		skin = SKIN, shade = hex("dbb8ae"), iris = hex("8a62d8"), brow = HAIR, eye = { 0.3, 0.26, 0.3, -0.02, -3 }, lid = 0.22, lash = "thin",
		brows = { 0.28, 0.05, -8, 0.02 }, nose = "small", mouth = "line", mouthWidth = 0.13, lip = hex("b07a78"), chin = { 0.54, 0.1 }, soft = true,
	})
	hair(f, HAIR, hex("1c1a22"), { { -0.42, 5.7, -0.6, 0.38, 0.6, -14 }, { 0, 5.66, -0.62, 0.3, 0.66, 5, hex("423e4c") }, { 0.4, 5.6, -0.6, 0.34, 0.74, 16 } })
	-- Fuller sides, with a pointed lock in front of each ear.
	f:both("Head", "Head", "HairSide", 0.19, 1.3, 1.0, 0.68, 5.27, 0.14, HAIR)
	for _, side in { 1, -1 } do
		f:add("Head", "Lock", 0.19, 1.0, 0.26, side * 0.66, 5.24, -0.45, HAIR, { 0, 0, side * 3 })
		Figure.spike(f, "Head", "LockTip", 0.46, 0.19, 0.2, side * 0.64, 4.78, -0.46, hex("423e4c"), 0, 180 + side * 7)
	end
	-- The veil: a stiff band over the hair, side falls and a scalloped edge.
	f:add("Head", "Veil", 1.6, 0.22, 1.5, 0, 6.2, 0.12, BLACK)
	f:both("Head", "Head", "VeilSide", 0.13, 1.8, 1.0, 0.82, 5.3, 0.3, BLACK, { 0, 0, 5 })
	f:add("Head", "VeilBack", 1.64, 1.7, 0.16, 0, 5.3, 0.86, BLACK)
	for index = -3, 3 do
		f:add("Head", "Lace", 0.2, 0.2, 0.06, index * 0.23, 6.1, -0.66, GREY, { 0, 0, 45 })
	end
	for step = 0, 4 do
		f:both("Head", "Head", "LaceSide", 0.06, 0.24, 0.24, 0.84 + step * 0.03, 6.0 - step * 0.36, -0.22, GREY, { 45, 0, 5 })
	end
	f:add("Cape1", "Veil", 1.7, 1.7, 0.1, 0, 3.7, 0.86, BLACK, { -6, 0, 0 })
	f:add("Cape2", "Veil", 1.86, 1.9, 0.1, 0, 2.1, 1.02, BLACK, { -8, 0, 0 })
	for index = -3, 3 do
		f:add("Cape2", "LaceHem", 0.26, 0.26, 0.12, index * 0.28, 1.16, 1.15, GREY, { -8, 0, 45 })
	end
	f:add("Head", "Earring", 0.09, 0.28, 0.09, 0.7, 4.76, -0.3, SOUL, nil, "neon")
	-- Ruffles, looped pearls and a knotted cord.
	f:add("Chest", "Ruff", 0.8, 0.24, 0.74, 0, 4.64, 0, BLACK)
	for row = 0, 1 do
		for index = -2, 2 do
			f:add("Chest", "Ruffle", 0.36, 0.28, 0.12, index * (0.3 + row * 0.04), 4.42 - row * 0.2, -0.46 - row * 0.03, if (index + row) % 2 == 0 then GREY else BLACK, { 8, 0, index * 6 })
		end
	end
	f:both("Chest", "Chest", "Capelet", 0.6, 0.2, 1.06, 0.88, 4.46, 0.02, BLACK, { 0, 0, -20 })
	for index = -3, 3 do
		local drop = 0.24 - math.abs(index) ^ 2 * 0.026
		f:add("Chest", "Pearl", 0.11, 0.11, 0.09, index * 0.15, 4.16 - drop, -0.56, PEARL)
		f:add("Chest", "Pearl", 0.09, 0.09, 0.09, index * 0.13, 3.78 - drop, -0.45, PEARL)
	end
	f:add("Chest", "Brooch", 0.24, 0.24, 0.1, -0.28, 4.4, -0.6, GOLD, { 0, 0, 45 })
	f:add("Chest", "BroochGem", 0.13, 0.13, 0.12, -0.28, 4.4, -0.63, hex("66d0d8"), { 0, 0, 45 }, "neon")
	f:add("Chest", "GoldCord", 0.08, 0.8, 0.08, 0.44, 4.0, -0.56, GOLD, { 0, 0, -18 })
	f:add("Body", "Sash", 1.16, 0.28, 0.8, 0, 3.16, 0, DUSK)
	for step = 0, 3 do
		f:add("Body", "Cord", 0.16, 0.3, 0.14, 0.46 + (step % 2) * 0.05, 2.94 - step * 0.27, -0.52, if step % 2 == 0 then BLACK else GREY, { 0, 0, if step % 2 == 0 then 16 else -16 })
	end
	robe(f, BLACK, DUSK, GREY)
	sleeves(f, DUSK, BLACK)
	f:both("ForeR", "ForeL", "SleeveWide", 0.7, 0.34, 0.8, f.arm, 2.98, 0.1, DUSK_LIGHT)
	-- A hand bell with a light for a clapper, and three soul lights that circle.
	local x = f.arm
	f:add("Weapon", "Handle", 0.14, 0.6, 0.14, x, 2.62, 0, BLACK)
	f:add("Weapon", "Cap", 0.26, 0.12, 0.26, x, 2.28, 0, GOLD)
	f:add("Weapon", "Bell", 0.42, 0.24, 0.42, x, 2.12, 0, GOLD)
	f:add("Weapon", "BellRim", 0.56, 0.16, 0.56, x, 1.94, 0, GOLD)
	f:add("Weapon", "Muzzle", 0.24, 0.24, 0.24, x, 1.78, 0, SOUL, { 45, 0, 45 }, "neon")
	f:joint("Orbit", "Chest", 0, 4.0, 0)
	for step = 0, 2 do
		local angle = step / 3 * 2 * pi
		local ox, oy, oz = cos(angle) * 1.7, 4.0 + step * 0.4, sin(angle) * 1.7
		f:add("Orbit", "Soul", 0.26, 0.26, 0.26, ox, oy, oz, SOUL, { 45, 0, 45 }, "neon")
		f:add("Orbit", "SoulTail", 0.14, 0.34, 0.14, ox, oy + 0.26, oz, SOUL_LIGHT, { 0, 45, 0 }, "neon")
	end
	local function orbit(t)
		return { Orbit = { 0, 360 * t, 0, 0, 0.12 * sin(t * 2 * pi), 0 } }
	end
	calm(f, { ArmR = { 26, 0, 8 }, ForeR = { 76, 0, -10 }, Weapon = { -80, 0, 0 }, ArmL = { 24, 0, -10 }, ForeL = { 70, 0, 34 } }, 8, orbit)
	Moves.point(f, orbit)
	table.insert(luminaries, f:finish(6.6))
end

-- Ambrose: a gentle penitent. Ram horns, bound in pale ribbon, scarlet rose cuffs and a closed-eyed smile. ---------
do
	local RIBBON, RIBBON_SHADE, BLACK, HAIR, HAIR_SHADE = hex("e8e4da"), hex("bdb7aa"), hex("26242a"), hex("f0b8b0"), hex("d08f8c")
	local ROSE, ROSE_LIGHT, ROSE_DARK, HORN, IRON = hex("b81f30"), hex("e0485a"), hex("761626"), hex("38343a"), hex("7e7c86")
	local SKIN = hex("f3d3c1")
	local f = figure("Ambrose", {
		legs = RIBBON_SHADE, boots = BLACK, metal = IRON, body = RIBBON, waist = BLACK, sleeve = RIBBON, fore = BLACK, hand = BLACK, skin = SKIN, shade = hex("d6a795"),
	}, 1.04)
	-- Eyes closed, always smiling.
	face(f, { skin = SKIN, shade = hex("dfb3a2"), brow = HAIR_SHADE, brows = { 0.3, 0.06, -12, 0.02 }, nose = "small", mouth = "smile", mouthWidth = 0.2, lip = hex("b06a62"), chin = { 0.58, 0.1 }, soft = true })
	f:both("Head", "Head", "ClosedEye", 0.17, 0.06, 0.05, 0.22, 5.18, -0.58, INK, { 0, 0, 16 })
	f:both("Head", "Head", "ClosedEye", 0.17, 0.06, 0.05, 0.37, 5.18, -0.58, INK, { 0, 0, -16 })
	hair(f, HAIR, HAIR_SHADE, { { -0.4, 5.74, -0.6, 0.46, 0.5, -20 }, { 0.1, 5.78, -0.62, 0.44, 0.46, 10, hex("fbd4cc") }, { 0.48, 5.68, -0.6, 0.32, 0.56, 18 }, { 0, 6.2, -0.05, 0.9, 0.24, 4 } })
	-- Ram horns: each curls out, back and down again.
	for step = 0, 6 do
		local angle = math.rad(70 + step * 45)
		local size = 0.4 - step * 0.035
		f:both("Head", "Head", "Horn", size, 0.44, size, 0.82 + step * 0.05, 5.86 + sin(angle) * 0.52, 0.2 - cos(angle) * 0.52, if step % 2 == 0 then HORN else hex("55505a"), { math.deg(angle), 0, 0 })
	end
	f:add("Chest", "Choker", 0.66, 0.34, 0.6, 0, 4.62, 0, BLACK)
	f:add("Chest", "ChokerRing", 0.2, 0.2, 0.08, 0, 4.56, -0.34, IRON, { 0, 0, 45 })
	-- Ribbons cross the chest and trail behind.
	for _, band in { { 0, 4.2, 30 }, { 0, 4.2, -30 }, { 0, 3.72, 26 }, { 0, 3.72, -26 } } do
		f:add("Chest", "Binding", 1.36, 0.17, 0.08, band[1], band[2], -0.45 - (band[3] > 0 and 0.03 or 0), if band[3] > 0 then RIBBON else RIBBON_SHADE, { 0, 0, band[3] })
	end
	f:add("Chest", "Clasp", 0.12, 1.1, 0.1, 0, 3.96, -0.52, IRON)
	for step = 0, 2 do
		f:add("Chest", "ClaspBar", 0.46 - step * 0.08, 0.1, 0.1, 0, 4.3 - step * 0.32, -0.53, IRON)
	end
	f:both("Chest", "Chest", "ShoulderWrap", 0.5, 0.2, 0.9, 0.8, 4.5, 0, RIBBON, { 0, 0, -14 })
	f:both("ArmR", "ArmL", "ArmWrap", 0.54, 0.12, 0.58, f.arm, 4.0, 0, RIBBON_SHADE, { 0, 0, 14 })
	f:both("ArmR", "ArmL", "ArmWrap", 0.54, 0.12, 0.58, f.arm, 3.72, 0, RIBBON_SHADE, { 0, 0, -14 })
	f:add("Body", "Belt", 1.28, 0.2, 0.86, 0, 3.14, 0, BLACK)
	f:add("Body", "Buckle", 0.3, 0.26, 0.1, 0, 3.14, -0.46, IRON)
	for index, side in { 1, -1 } do
		f:add("Body", "FrontRibbon", 0.2, 1.5 - index * 0.2, 0.07, side * 0.24, 2.4, -0.48, if index == 1 then RIBBON else RIBBON_SHADE, { 6, 0, side * 6 })
		f:add("LegR", "LegWrap", 0.66, 0.13, 0.7, f.leg, 2.5 - index * 0.36, 0, RIBBON, { 0, 0, side * 14 })
		f:add("LegL", "LegWrap", 0.66, 0.13, 0.7, -f.leg, 2.5 - index * 0.36, 0, RIBBON, { 0, 0, side * -14 })
	end
	for index = -2, 2 do
		f:add("Cape1", "Ribbon", 0.2, 1.6, 0.07, index * 0.27, 3.6, 0.56, if index % 2 == 0 then RIBBON else RIBBON_SHADE, { -5, 0, index * -4 })
		f:add("Cape2", "Ribbon", 0.2, 1.9 - math.abs(index) * 0.24, 0.07, index * 0.36, 2.1 + math.abs(index) * 0.12, 0.74, if index % 2 == 0 then RIBBON else RIBBON_SHADE, { -6, 0, index * 8 })
	end
	-- Rose cuffs: rings of petals that open towards the hand.
	for joint, side in { ForeR = 1, ForeL = -1 } do
		for step = 0, 5 do
			local angle = step / 6 * 2 * pi
			f:add(joint, "Petal", 0.42, 0.56, 0.12, side * f.arm + cos(angle) * 0.42, 3.06, sin(angle) * 0.42, if step % 2 == 0 then ROSE else ROSE_LIGHT, { 0, 90 - math.deg(angle), 0 })
			f:add(joint, "PetalTip", 0.3, 0.36, 0.1, side * f.arm + cos(angle + 0.5) * 0.56, 3.38, sin(angle + 0.5) * 0.56, ROSE_DARK, { 0, 90 - math.deg(angle + 0.5), 0 })
		end
	end
	local x = f.arm
	f:add("Weapon", "Muzzle", 0.34, 0.34, 0.34, x, 2.24, -0.06, ROSE_LIGHT, { 45, 0, 45 }, "neon")
	f:add("Weapon", "Bud", 0.24, 0.4, 0.24, x, 2.22, -0.06, ROSE, { 0, 45, 0 })
	calm(f, { ArmR = { 10, 0, 44 }, ForeR = { 62, 0, 40 }, Weapon = {}, ArmL = { 10, 0, -44 }, ForeL = { 62, 0, -40 } }, 0)
	Moves.raise(f)
	table.insert(luminaries, f:finish(6.7))
end

-- Kohaku: a festival blade dancer. Amber robes with flame hems, blue cords, pale hair and a great ring blade. -------
do
	local AMBER, AMBER_LIGHT, FLAME, BLUE = hex("e8b84a"), hex("f7dc8c"), hex("d9652c"), hex("2f55c0")
	local GOLD, GOLD_DARK, PLATE, HAIR, HAIR_SHADE, GLOW = hex("f0c14a"), hex("a87a26"), hex("33303a"), hex("f6efdc"), hex("dccfae"), hex("ffd84a")
	local SKIN = hex("f8d8c2")
	local f = figure("Kohaku", {
		legs = AMBER_LIGHT, boots = PLATE, metal = GOLD, body = AMBER, waist = PLATE, sleeve = AMBER, hand = SKIN, skin = SKIN, shade = hex("dcae96"),
	}, 1)
	-- Playful: wide blue eyes and coral lids.
	face(f, {
		skin = SKIN, shade = hex("eabca4"), iris = hex("3f78d8"), brow = HAIR_SHADE, eye = { 0.33, 0.31, 0.3, 0, 6 }, lid = 0.14, lidColor = hex("e08a5a"), lash = "wing",
		brows = { 0.28, 0.05, 6, 0.08 }, nose = "small", mouth = "smile", mouthWidth = 0.14, lip = hex("c85a58"), chin = { 0.54, 0.08 }, soft = true,
	})
	f:add("Head", "Paint", 0.1, 0.18, 0.03, 0, 5.52, -0.565, FLAME, { 0, 0, 45 })
	hair(f, HAIR, HAIR_SHADE, { { -0.44, 5.66, -0.6, 0.3, 0.7, -14 }, { -0.06, 5.8, -0.62, 0.4, 0.44, 10 }, { 0.38, 5.72, -0.6, 0.4, 0.58, 18, HAIR_SHADE }, { 0.68, 4.9, -0.42, 0.18, 1.4, 4 }, { -0.68, 4.9, -0.42, 0.18, 1.4, -4 } })
	-- One tall ponytail tied with a blue bow, and a fan ornament.
	f:add("Head", "Tie", 0.5, 0.3, 0.44, 0, 6.24, 0.4, GOLD, { -24, 0, 0 })
	f:add("Head", "Ponytail", 0.84, 0.76, 0.7, 0, 6.6, 0.56, HAIR, { -24, 0, 0 })
	f:both("Head", "Head", "Bow", 0.6, 0.28, 0.14, 0.42, 6.36, 0.26, BLUE, { 0, 0, 24 })
	for step = -2, 2 do
		f:add("Head", "Fan", 0.16, 0.6, 0.07, 0.62 + step * 0.1, 6.5 - math.abs(step) * 0.05, -0.1, if step % 2 == 0 then GOLD else FLAME, { 0, 0, -20 - step * 18 })
	end
	longHair(f, HAIR, hex("fff9ea"), 1.05, 1.25)
	-- Wrapped robe with a plated waist and one armoured shoulder.
	f:add("Chest", "Cross", 0.24, 1.0, 0.1, 0.18, 4.12, -0.46, BLUE, { 0, 0, -34 })
	f:add("Chest", "Cross", 0.24, 1.0, 0.12, -0.18, 4.12, -0.46, BLUE, { 0, 0, 34 })
	f:add("Chest", "Corset", 1.12, 0.66, 0.8, 0, 3.52, 0, PLATE)
	for step = 0, 2 do
		f:add("Chest", "CorsetBand", 1.16, 0.07, 0.84, 0, 3.78 - step * 0.25, 0, GOLD)
	end
	f:add("Body", "Cord", 1.24, 0.16, 0.86, 0, 3.12, 0, BLUE)
	f:add("Body", "Bell", 0.32, 0.32, 0.3, 0, 3.08, -0.5, GOLD, nil, "ball")
	for _, side in { 1, -1 } do
		f:add("Body", "CordEnd", 0.1, 0.8, 0.1, side * 0.24, 2.6, -0.54, BLUE, { 4, 0, side * 6 })
		f:add("Body", "Tassel", 0.2, 0.36, 0.18, side * 0.29, 2.08, -0.57, GOLD, { 4, 0, 0 })
	end
	robe(f, AMBER, AMBER_LIGHT, FLAME)
	for index = -2, 2 do
		f:add("Cape2", "Flame", 0.3, 0.5 + index % 2 * 0.24, 0.16, index * 0.28, 1.24, 0.75, FLAME, { -7, 0, 45 })
	end
	f:add("Chest", "Obi", 0.9, 0.66, 0.24, 0, 3.6, 0.54, BLUE)
	f:both("Chest", "Chest", "ObiBow", 0.66, 0.46, 0.2, 0.56, 3.74, 0.66, BLUE, { 0, 0, 20 })
	-- Long sleeves: they hang down from the wrists.
	sleeves(f, AMBER, BLUE)
	f:both("ForeR", "ForeL", "LongSleeve", 0.18, 1.3, 0.8, f.arm + 0.12, 2.6, 0.42, AMBER_LIGHT, { 10, 0, 0 })
	f:both("ForeR", "ForeL", "SleeveFlame", 0.22, 0.3, 0.84, f.arm + 0.12, 2.02, 0.52, FLAME, { 10, 0, 0 })
	for step = 0, 2 do
		f:add("ArmR", "ShoulderPlate", 0.78 - step * 0.05, 0.2, 0.82 - step * 0.04, f.arm * (1.08 + step * 0.03), 4.5 - step * 0.24, 0, if step % 2 == 0 then PLATE else GOLD_DARK, { 0, 0, -14 })
	end
	f:both("ShinR", "ShinL", "Sandal", 0.66, 0.18, 1.06, f.leg, 0.1, -0.16, GOLD_DARK)
	f:both("ShinR", "ShinL", "Wrap", 0.62, 0.08, 0.66, f.leg, 1.0, 0, GOLD, { 0, 0, 20 })
	f:both("ShinR", "ShinL", "Wrap", 0.62, 0.08, 0.66, f.leg, 1.0, 0, GOLD, { 0, 0, -20 })
	-- The ring blade: a hoop as wide as a shield with four hooked points. The hand holds its near side.
	-- What is held by the joint "Thrown" leaves the hand while it flies.
	local x = f.arm
	f:joint("Thrown", "Weapon", x, 2.72, 0)
	local cy, radius = 1.5, 1.22
	f:add("Thrown", "Grip", 0.2, 0.26, 0.84, x, 2.72, 0, BLUE)
	for step = 0, 11 do
		local angle = step / 12 * 2 * pi
		f:add("Thrown", "Hoop", 0.15, 0.3, 0.68, x, cy + cos(angle) * radius, sin(angle) * radius, if step % 3 == 0 then GOLD_DARK else GOLD, { math.deg(angle), 0, 0 })
		if step ~= 0 then
			f:add("Thrown", if step == 6 then "Muzzle" else "HoopEdge", 0.08, 0.1, 0.74, x, cy + cos(angle) * (radius + 0.18), sin(angle) * (radius + 0.18), GLOW, { math.deg(angle), 0, 0 }, "neon")
		end
	end
	for step = 1, 4 do
		local angle = math.rad(step * 72)
		f:add("Thrown", "Hook", 0.1, 0.56, 0.2, x, cy + cos(angle) * (radius + 0.42), sin(angle) * (radius + 0.42), GOLD, { math.deg(angle) + 28, 0, 0 })
	end
	calm(f, { ArmR = { 10, 0, 24 }, ForeR = { 16, 0, 0 }, Weapon = { -12, 0, 8 }, ArmL = { 20, 0, -30 }, ForeL = { 50, 0, 20 } }, 10)
	Moves.hurl(f)
	table.insert(luminaries, f:finish(7.1))
end

-- Yorune: a shrine fox. Straw-gold hair, tall ears, seven tails tipped in teal and a ring of fox fire. --------------
do
	local ROBE, ROBE_SHADE, NAVY, TEAL, TEAL_DARK = hex("f1ede6"), hex("d2ccc6"), hex("2b4c7e"), hex("4fd0dc"), hex("2a8f9e")
	local HAIR, HAIR_LIGHT, TAIL, TAIL_LIGHT = hex("e8c987"), hex("f7e4b4"), hex("ecc894"), hex("f8e6c8")
	local GOLD, FIRE, FIRE_LIGHT, RED = hex("cfa65a"), hex("3fa8ff"), hex("b8ecff"), hex("c84a44")
	local SKIN = hex("f6d6bc")
	local f = figure("Yorune", {
		legs = ROBE, boots = NAVY, metal = GOLD, body = ROBE, waist = NAVY, sleeve = ROBE, hand = SKIN, skin = SKIN, shade = hex("d8ab90"),
	}, 0.98)
	-- Sly: narrow green eyes and red whisker marks.
	face(f, {
		skin = SKIN, shade = hex("e4b99e"), iris = hex("3fa070"), brow = hex("b89250"), eye = { 0.32, 0.22, 0.3, 0, 12 }, lid = 0.16, lidColor = hex("d8806a"), lash = "wing", pupil = "slit",
		brows = { 0.26, 0.055, 10, 0.08 }, nose = "small", mouth = "smile", mouthWidth = 0.18, lip = hex("b4625a"), chin = { 0.5, 0.1 }, soft = true,
	})
	for step = 0, 1 do
		f:both("Head", "Head", "Whisker", 0.24, 0.04, 0.03, 0.46, 5.0 - step * 0.12, -0.565, RED, { 0, 0, 12 - step * 18 })
	end
	hair(f, HAIR, hex("c9a566"), { { -0.42, 5.72, -0.6, 0.4, 0.54, -18 }, { 0.02, 5.82, -0.62, 0.34, 0.4, 6, HAIR_LIGHT }, { 0.42, 5.7, -0.6, 0.38, 0.58, 18 }, { -0.7, 4.9, -0.36, 0.2, 1.3, -6 }, { 0.7, 4.9, -0.36, 0.2, 1.3, 6 } })
	longHair(f, HAIR, HAIR_LIGHT, 0.8, 0.8)
	for step = 0, 2 do
		local width = 0.5 - step * 0.15
		f:both("Head", "Head", "Ear", width, 0.32, 0.22, 0.44 + step * 0.03, 6.28 + step * 0.28, 0.02, if step == 2 then TEAL_DARK else HAIR, { 0, 0, -8 })
	end
	f:both("Head", "Head", "EarInner", 0.24, 0.42, 0.06, 0.45, 6.36, -0.11, TAIL_LIGHT, { 0, 0, -8 })
	f:add("Head", "HairBead", 0.2, 0.3, 0.2, 0.74, 4.4, -0.38, TEAL_DARK)
	-- White over-robe, navy wrap, a twisted gold cord.
	f:add("Chest", "Collar", 0.72, 0.3, 0.66, 0, 4.62, 0, NAVY)
	f:add("Chest", "Cross", 0.4, 1.1, 0.1, 0.12, 4.04, -0.45, NAVY, { 0, 0, -24 })
	f:add("Chest", "CrossTrim", 0.07, 1.16, 0.12, -0.1, 4.04, -0.46, TEAL, { 0, 0, -24 })
	for step = 0, 4 do
		f:add("Chest", "Cord", 0.26, 0.15, 0.12, -0.46 + step * 0.22, 4.46 - step * 0.15, -0.53, if step % 2 == 0 then GOLD else hex("a57f3c"), { 0, 0, -20 })
	end
	f:both("Chest", "Chest", "RobeShoulder", 0.54, 0.18, 0.94, 0.84, 4.5, 0, ROBE, { 0, 0, -14 })
	f:both("Chest", "Chest", "ShoulderKnot", 0.22, 0.1, 0.3, 0.8, 4.62, -0.2, RED, { 0, 20, -14 })
	f:add("Body", "Sash", 1.2, 0.34, 0.84, 0, 3.18, 0, ROBE_SHADE)
	f:add("Body", "SashCord", 1.24, 0.09, 0.88, 0, 3.18, 0, NAVY)
	f:add("Body", "Apron", 0.62, 1.4, 0.1, 0, 2.38, -0.5, NAVY, { 5, 0, 0 })
	f:add("Body", "ApronTrim", 0.66, 0.1, 0.13, 0, 1.72, -0.56, GOLD, { 5, 0, 0 })
	for step = -1, 1 do
		f:add("Body", "Charm", 0.14, 0.14, 0.08, step * 0.2, 3.02, -0.5, GOLD, { 0, 0, 45 })
	end
	f:add("Body", "Ribbon", 0.12, 1.1, 0.07, -0.42, 2.5, -0.5, TEAL, { 5, 0, -8 })
	robe(f, ROBE, NAVY, TEAL_DARK)
	sleeves(f, ROBE, TEAL_DARK)
	f:both("ForeR", "ForeL", "LongSleeve", 0.16, 1.1, 0.74, f.arm + 0.14, 2.7, 0.4, ROBE, { 10, 0, 0 })
	f:both("ForeR", "ForeL", "SleevePattern", 0.2, 0.4, 0.6, f.arm + 0.14, 2.36, 0.46, NAVY, { 10, 0, 0 })
	f:both("ShinR", "ShinL", "Anklet", 0.68, 0.1, 0.72, f.leg, 0.6, 0, GOLD)
	-- Tails fan out from the hips, three pieces each.
	f:joint("Tails", "Body", 0, 3.0, 0.4)
	for index = -3, 3 do
		local lean = math.rad(index * 27)
		local lift = math.cos(lean)
		for step = 0, 3 do
			local out = 0.5 + step * 0.72
			local size = ({ 0.4, 0.6, 0.56, 0.34 })[step + 1]
			f:add("Tails", "Tail", size, 0.86, size * 0.8, sin(lean) * out, 2.9 + lift * out * 0.72 - 0.2 * math.abs(index) * 0.3 * step, 0.7 + step * 0.26, if step == 3 then TEAL elseif step == 2 then TAIL_LIGHT else TAIL, { 28, 0, -index * 27 })
		end
	end
	-- Fox fire: one in each hand and a turning ring above the head.
	local x = f.arm
	f:add("Weapon", "Muzzle", 0.4, 0.4, 0.4, x, 2.14, -0.1, FIRE, { 45, 0, 45 }, "neon")
	f:add("Weapon", "Flame", 0.26, 0.5, 0.26, x, 2.06, -0.1, FIRE_LIGHT, { 0, 45, 0 }, "neon")
	f:add("ForeL", "Flame", 0.36, 0.36, 0.36, -x, 2.2, -0.1, FIRE, { 45, 0, 45 }, "neon")
	f:add("ForeL", "Flame", 0.22, 0.46, 0.22, -x, 2.12, -0.1, FIRE_LIGHT, { 0, 45, 0 }, "neon")
	f:joint("Ring", "Head", 0, 6.1, 0.7)
	for step = 0, 6 do
		local angle = step / 7 * 2 * pi
		local rx, ry = cos(angle) * 1.4, 6.1 + sin(angle) * 1.4
		f:add("Ring", "FoxFire", 0.26, 0.26, 0.2, rx, ry, 0.8, FIRE, { 0, 0, math.deg(angle) }, "neon")
		f:add("Ring", "FoxFireTip", 0.13, 0.24, 0.12, rx + cos(angle) * 0.2, ry + sin(angle) * 0.2, 0.8, FIRE_LIGHT, { 0, 0, math.deg(angle) - 90 }, "neon")
	end
	local function fox(t)
		local a = t * 2 * pi
		return { Tails = { 5 * sin(a), 7 * cos(a), 3 * sin(a) }, Ring = { 0, 0, 360 / 7 * t } }
	end
	calm(f, { ArmR = { 30, 0, 34 }, ForeR = { 60, 0, 10 }, Weapon = { 80, 0, 0 }, ArmL = { 30, 0, -34 }, ForeL = { 60, 0, -10 } }, 8, fox)
	Moves.raise(f, fox)
	table.insert(luminaries, f:finish(7.4))
end

-- Lucifer: the morning star after the fall. Indigo hair and pearl horns, white silk and gold, one wing still raised in
-- magenta and one gone black and bound in gold, and a golden scythe with a forked head. ------------------------------
do
	local SILK, SILK_SHADE, SILK_ROSE = hex("f3eef6"), hex("cfc3da"), hex("d9b4d6")
	local GOLD, GOLD_LIGHT, GOLD_DARK = hex("dcae4e"), hex("f6d888"), hex("9a702a")
	local HAIR, HAIR_LIGHT, HAIR_DARK = hex("33349c"), hex("5a5cd0"), hex("23246c")
	local NIGHT, NIGHT_LIGHT, PLUM = hex("231a34"), hex("3d2c5c"), hex("6a2a86")
	local ROSE, ROSE_LIGHT, ROSE_DARK = hex("ea35c0"), hex("ff86e0"), hex("b0249a")
	local SKIN, HOSE, SHOE = hex("f6dcd2"), hex("4a4058"), hex("8a92b8")
	local f = figure("Lucifer", {
		legs = HOSE, boots = HOSE, metal = GOLD, body = SILK, waist = SILK, sleeve = SKIN, fore = SILK, hand = SKIN, skin = SKIN, shade = hex("d8b0a8"),
	}, 0.96)
	local x = f.arm
	local at = Vector3.new
	-- Proud and amused: rose eyes half closed and a small smile.
	face(f, {
		skin = SKIN, shade = hex("e6beb4"), iris = hex("f0508c"), brow = HAIR_DARK, eye = { 0.33, 0.25, 0.3, -0.01, 7 }, lid = 0.24, lidColor = hex("b06a9c"), lash = "wing",
		brows = { 0.34, 0.045, 9, 0.07 }, nose = "small", mouth = "lips", mouthWidth = 0.17, lip = hex("c23a5e"), lipLight = hex("e0607e"), chin = { 0.46, 0.12 }, soft = true,
	})
	-- Hair parted on the side: one long lock falls over the right eye's corner, waves run down to the waist.
	f:add("Head", "HairCap", 1.38, 0.46, 1.28, 0, 5.92, 0.07, HAIR)
	f:both("Head", "Head", "HairCurve", 0.24, 0.24, 1.14, 0.56, 6.1, 0.08, HAIR, { 0, 0, 45 })
	f:add("Head", "HairBack", 1.4, 1.2, 0.36, 0, 5.36, 0.6, HAIR_DARK)
	f:both("Head", "Head", "HairSide", 0.18, 1.1, 0.8, 0.68, 5.4, 0.22, HAIR)
	for _, lock in { { -0.5, 0.36, 0.86, -8, HAIR }, { -0.22, 0.34, 0.5, -26, HAIR_LIGHT }, { 0.1, 0.34, 0.46, 30, HAIR }, { 0.36, 0.38, 0.84, 18, HAIR_LIGHT }, { 0.58, 0.3, 1.0, 6, HAIR } } do
		Figure.spike(f, "Head", "Bang", lock[3], lock[2], 0.16, lock[1], 6.0, -0.65, lock[5], 3, 180 + lock[4])
	end
	for _, side in { 1, -1 } do
		local wave = {}
		for index, point in Figure.smooth({ at(side * 0.68, 5.3, -0.42), at(side * 0.84, 4.5, -0.5), at(side * 0.62, 3.9, -0.56), at(side * 0.86, 3.2, -0.56) }, 6) do
			wave[index] = { point.X, point.Y, point.Z, 0.28 - index * 0.02, if index % 3 == 0 then HAIR_LIGHT else HAIR }
		end
		Figure.ribbon(f, "FrontLock", wave, 0.16, Figure.BACK, function(y)
			return if y > 4.6 then "Head" else "Chest"
		end)
	end
	for index = -3, 3 do
		local out = index / 3
		local long = 2.9 - math.abs(out) * 0.7
		local strand = {}
		for step, point in Figure.smooth({ at(out * 0.5, 5.5, 0.78), at(out * 0.8, 4.5, 1.0), at(out * 0.72, 3.6, 1.16), at(out * 1.15, 5.4 - long, 1.12), at(out * 1.45 + 0.05, 4.9 - long, 1.28) }, 7) do
			strand[step] = { point.X, point.Y, point.Z + index % 2 * 0.06 - math.abs(index) * 0.03, 0.5 - step * 0.035, if index % 2 == 0 then HAIR else HAIR_LIGHT }
		end
		Figure.ribbon(f, "Strand", strand, 0.2, Figure.BACK, function(y)
			return if y > 3.8 then "Hair1" else "Hair2"
		end)
	end
	-- Horns of pearl that spread like small wings, and one tall horn of gold on the left.
	for _, side in { 1, -1 } do
		for _, prong in { { 0.5, 0.62, 0.36 }, { 0.72, 0.2, 0.3 }, { 0.5, -0.16, 0.24 } } do
			Figure.shard(f, "Head", "Horn", at(side * 0.66, 5.86, 0), at(side * (0.72 + prong[1]), 5.9 + prong[2], 0.24), prong[3], 0.16, if prong[1] > 0.6 then SILK else SILK_SHADE)
		end
		f:add("Head", "HornBase", 0.24, 0.4, 0.4, side * 0.7, 5.84, 0, GOLD, { 0, 0, side * -14 })
		f:add("Head", "Earring", 0.08, 0.34, 0.08, side * 0.78, 5.0, -0.1, GOLD_LIGHT)
		f:add("Head", "EarringGem", 0.13, 0.13, 0.1, side * 0.78, 4.78, -0.1, ROSE, { 0, 0, 45 }, "neon")
	end
	local tall = {}
	for index, point in Figure.smooth({ at(-0.62, 6.0, 0.1), at(-1.0, 6.5, 0.2), at(-0.98, 7.1, 0.26), at(-0.62, 7.5, 0.24) }, 5) do
		tall[index] = { point.X, point.Y, point.Z, 0.24 - index * 0.028, if index % 2 == 0 then GOLD else GOLD_LIGHT }
	end
	Figure.ribbon(f, "GoldHorn", tall, 0.16, Figure.BACK, function()
		return "Head"
	end)
	Figure.shard(f, "Head", "GoldHorn", at(tall[6][1], tall[6][2], tall[6][3]), at(-0.3, 7.6, 0.2), 0.12, 0.1, GOLD_LIGHT)

	-- A closed bodice of white silk under gold leaves, bare shoulders, long gloves with bracelets.
	f:add("Chest", "Neck", 0.62, 0.12, 0.58, 0, 4.72, 0, GOLD)
	f:add("Chest", "NeckGem", 0.14, 0.18, 0.08, 0, 4.66, -0.34, ROSE, { 0, 0, 45 }, "neon")
	f:add("Chest", "Bodice", 1.0, 0.62, 0.22, 0, 4.12, -0.38, SILK)
	f:add("Chest", "BodiceLow", 0.7, 0.5, 0.14, 0, 3.6, -0.38, SILK_SHADE)
	for _, side in { 1, -1 } do
		Figure.shard(f, "Chest", "GoldLeaf", at(side * 0.06, 3.96, -0.54), at(side * 0.56, 4.44, -0.5), 0.34, 0.12, GOLD)
		Figure.shard(f, "Chest", "GoldLeaf", at(side * 0.08, 3.9, -0.55), at(side * 0.6, 4.0, -0.46), 0.26, 0.1, GOLD_LIGHT)
		Figure.shard(f, "Chest", "GoldLeaf", at(side * 0.06, 3.86, -0.52), at(side * 0.4, 3.36, -0.42), 0.2, 0.1, GOLD)
		f:add("Chest", "Strap", 0.09, 0.5, 0.1, side * 0.42, 4.52, -0.4, GOLD, { 0, 0, side * -12 })
	end
	f:add("Chest", "Heart", 0.24, 0.24, 0.12, 0, 4.0, -0.58, ROSE, { 0, 0, 45 }, "neon")
	f:both("ArmR", "ArmL", "ArmRing", 0.52, 0.09, 0.54, x, 4.1, 0, GOLD, { 0, 0, 12 })
	f:both("ForeR", "ForeL", "GloveTop", 0.54, 0.12, 0.56, x, 3.5, 0, SILK_SHADE)
	f:both("ForeR", "ForeL", "Bracelet", 0.5, 0.16, 0.54, x, 3.0, 0, GOLD)
	f:both("ForeR", "ForeL", "BraceletGem", 0.12, 0.16, 0.16, x + 0.26, 3.0, 0, ROSE, { 45, 0, 0 }, "neon")
	-- The skirt hangs in folds, longer behind, and is held by vines of gold.
	f:add("Body", "Girdle", 1.1, 0.16, 0.82, 0, 3.12, 0, GOLD)
	Figure.shard(f, "Body", "GirdlePoint", at(0, 3.16, -0.46), at(0, 2.62, -0.5), 0.44, 0.12, GOLD_LIGHT)
	for _, fold in { { 0.62, -0.36, 1.5, 9 }, { 0.74, -0.06, 1.9, 9 }, { 0.72, 0.26, 2.1, 7 } } do
		f:both("Body", "Body", "Fold", 0.36, fold[3], 0.3, fold[1], 3.04 - fold[3] / 2, fold[2], if fold[2] == -0.06 then SILK_SHADE else SILK, { 0, 0, fold[4] })
	end
	f:add("Body", "FrontFold", 0.44, 1.7, 0.12, 0.3, 2.24, -0.44, SILK, { 4, 0, 6 })
	f:add("Body", "FrontFold", 0.36, 1.2, 0.12, -0.26, 2.5, -0.44, SILK_SHADE, { 4, 0, -8 })
	for index = -1, 1 do
		f:add("Cape2", "Train", 0.5, 2.3 - math.abs(index) * 0.2, 0.14, index * 0.42, 1.92, 0.58 - math.abs(index) * 0.04, if index == 0 then SILK_SHADE else SILK, { -7, 0, index * 5 })
		f:add("Cape2", "TrainHem", 0.5, 0.2, 0.16, index * 0.5, 0.88 + math.abs(index) * 0.1, 0.71, SILK_ROSE, { -7, 0, index * 5 })
	end
	for _, side in { 1, -1 } do
		local vine = {}
		for index, point in Figure.smooth({ at(side * 0.1, 3.0, -0.52), at(side * 0.56, 2.66, -0.56), at(side * 0.92, 2.2, -0.24), at(side * 0.96, 1.8, 0.2) }, 5) do
			vine[index] = { point.X, point.Y, point.Z, 0.09, GOLD }
		end
		Figure.ribbon(f, "Vine", vine, 0.08, Figure.BACK, function()
			return "Body"
		end)
	end
	-- Shoes with a gold heel and straps around the ankle.
	f:both("ShinR", "ShinL", "Shoe", 0.62, 0.3, 1.08, f.leg, 0.24, -0.16, SHOE)
	f:both("ShinR", "ShinL", "Heel", 0.12, 0.32, 0.12, f.leg, 0.16, 0.3, GOLD)
	f:both("ShinR", "ShinL", "ShoeTip", 0.3, 0.14, 0.3, f.leg, 0.16, -0.66, GOLD)
	f:both("ShinR", "ShinL", "Ankle", 0.5, 0.08, 0.52, f.leg, 0.62, 0, SHOE, { 0, 0, 14 })
	f:both("ShinR", "ShinL", "Ankle", 0.5, 0.08, 0.52, f.leg, 0.86, 0, SHOE, { 0, 0, -14 })

	-- The wings. Each has a bony arm and three rows of pointed feathers, the longest at the back.
	f:joint("WingR", "Chest", 0.3, 4.4, 0.55)
	f:joint("WingL", "Chest", -0.3, 4.4, 0.55)
	local function wing(joint, bone, rows)
		local places = Figure.smooth(bone, 10)
		local line = {}
		for index, place in places do
			line[index] = { place.X, place.Y, place.Z, 0.34 - index * 0.016, NIGHT }
		end
		Figure.ribbon(f, "WingArm", line, 0.22, Figure.BACK, function()
			return joint
		end)
		for number, row in rows do
			for index = 0, row.count - 1 do
				local along = index / (row.count - 1)
				local place = places[math.floor(1 + along * 10 + 0.5)]
				-- Feathers near the body point the first way and those at the tip the last.
				local angle = math.rad(row.first + (row.last - row.first) * along)
				local long = row.long * (0.62 + 0.38 * sin(pi * (0.2 + 0.62 * along)))
				local from = place + at(0, 0, 0.1 * (#rows - number) + 0.02 * (index % 2))
				Figure.shard(f, joint, "Feather", from, from + at(cos(angle), sin(angle), 0.1) * long, row.wide, 0.1, row.colors[index % #row.colors + 1])
			end
		end
	end
	-- Raised, and still bright.
	wing("WingL", { at(-0.3, 4.4, 0.62), at(-1.1, 4.9, 0.85), at(-1.7, 5.9, 1.0), at(-1.9, 7.1, 1.05) }, {
		{ count = 11, long = 2.9, wide = 0.86, first = 250, last = 98, colors = { ROSE, ROSE_LIGHT, ROSE_DARK } },
		{ count = 9, long = 1.8, wide = 0.7, first = 252, last = 112, colors = { PLUM, ROSE_DARK } },
		{ count = 8, long = 1.05, wide = 0.5, first = 254, last = 124, colors = { NIGHT, NIGHT_LIGHT } },
	})
	-- Lowered, black, and tied with gold.
	wing("WingR", { at(0.3, 4.4, 0.62), at(1.2, 5.1, 0.85), at(2.1, 5.0, 0.9), at(2.7, 4.0, 0.8) }, {
		{ count = 10, long = 2.9, wide = 0.56, first = 280, last = 292, colors = { NIGHT, ROSE_DARK, NIGHT_LIGHT } },
		{ count = 9, long = 2.0, wide = 0.56, first = 278, last = 290, colors = { PLUM, NIGHT_LIGHT } },
		{ count = 8, long = 1.15, wide = 0.5, first = 276, last = 292, colors = { NIGHT, NIGHT_LIGHT } },
	})
	for _, chain in { { "WingR", { at(1.0, 4.9, 0.7), at(1.5, 3.7, 0.72), at(2.2, 3.4, 0.7), at(2.8, 3.9, 0.66) } }, { "WingR", { at(1.5, 3.66, 0.72), at(1.9, 2.8, 0.76), at(2.6, 2.6, 0.76) } }, { "WingL", { at(-1.4, 5.3, 0.82), at(-2.2, 5.3, 0.86), at(-2.5, 6.2, 0.9), at(-1.9, 6.8, 0.92) } } } do
		local line = {}
		for index, point in Figure.smooth(chain[2], 6) do
			line[index] = { point.X, point.Y, point.Z, 0.09, if index % 2 == 0 then GOLD else GOLD_LIGHT }
		end
		Figure.ribbon(f, "WingChain", line, 0.08, Figure.BACK, function()
			return chain[1]
		end)
		local knot = line[4]
		f:add(chain[1], "WingClasp", 0.32, 0.32, 0.12, knot[1], knot[2], knot[3] - 0.04, GOLD, { 0, 0, 45 })
		f:add(chain[1], "WingClaspGem", 0.15, 0.15, 0.14, knot[1], knot[2], knot[3] - 0.07, ROSE, { 0, 0, 45 }, "neon")
	end

	-- The scythe: a long golden haft, a jointed neck and a hooked blade that forks like a talon.
	local across = at(1, 0, 0)
	f:add("Weapon", "Haft", 0.16, 6.0, 0.16, x, 1.8, 0, GOLD_DARK)
	for step = 0, 3 do
		f:add("Weapon", "HaftRing", 0.25, 0.12, 0.25, x, 4.1 - step * 1.4, 0, GOLD_LIGHT, { 0, 45, 0 })
	end
	Figure.shard(f, "Weapon", "Butt", at(x, 4.76, 0), at(x, 5.5, 0), 0.2, 0.14, GOLD, across)
	f:add("Weapon", "Neck", 0.3, 0.8, 0.36, x, -1.0, 0, GOLD)
	f:add("Weapon", "NeckGem", 0.36, 0.24, 0.24, x, -0.9, 0, ROSE, { 45, 0, 0 }, "neon")
	for _, thorn in { { 0.16, -0.7, 0.86, -0.3 }, { 0.16, -1.2, 0.74, -1.5 }, { -0.14, -0.6, -0.6, -0.1 } } do
		Figure.shard(f, "Weapon", "NeckThorn", at(x, thorn[2], thorn[1]), at(x, thorn[4], thorn[3]), 0.3, 0.13, GOLD_LIGHT, across)
	end
	local blade = Figure.smooth({ at(x, -1.3, 0.05), at(x, -2.1, -0.5), at(x, -2.3, -1.6), at(x, -1.7, -2.7) }, 7)
	for index = 1, #blade - 1 do
		local a, b = blade[index], blade[index + 1]
		local middle, wide = a:Lerp(b, 0.5), 0.66 - index * 0.055
		local frame = CFrame.lookAt(middle, b, at(0, 1, 0))
		Figure.put(f, f:add("Weapon", "Blade", 0.15, wide, (b - a).Magnitude + 0.14, 0, 0, 0, if index % 2 == 0 then GOLD else GOLD_LIGHT), "Weapon", frame)
		-- The cutting edge is on the inside of the hook.
		Figure.put(f, f:add("Weapon", if index == 4 then "Edge" else "BladeEdge", 0.09, 0.13, (b - a).Magnitude + 0.1, 0, 0, 0, ROSE, nil, "neon"), "Weapon", frame * CFrame.new(0, wide / 2, 0))
	end
	local tip = blade[#blade]
	Figure.shard(f, "Weapon", "BladeTip", tip + at(0, -0.02, 0.1), at(x, -0.7, -3.35), 0.36, 0.13, GOLD_LIGHT, across)
	Figure.shard(f, "Weapon", "BladeFork", tip + at(0, -0.1, 0.2), at(x, -2.1, -3.7), 0.34, 0.13, GOLD, across)
	Figure.shard(f, "Weapon", "BladeFork", blade[5], at(x, -3.0, -2.6), 0.34, 0.13, GOLD, across)
	Figure.shard(f, "Weapon", "BladeFork", blade[4], at(x, -1.2, -1.6), 0.28, 0.13, GOLD_LIGHT, across)
	Figure.turnWeapon(f)
	calm(f, Figure.UPRIGHT, 10, flap(1, 7))
	Moves.cleave(f)
	table.insert(luminaries, f:finish(7.4))
end

-- Asahi: a dawn warden. Flaxen hair, white and vermilion silk, a sun disc and a very long curved blade. --------------
do
	local SILK, SILK_SHADE, RED, RED_DARK, NAVY = hex("f4eee4"), hex("d8cec0"), hex("d8432c"), hex("9c2a20"), hex("2c3658")
	local GOLD, GOLD_DARK, SUN, SUN_LIGHT, TEAL = hex("e6b552"), hex("a67a2c"), hex("ffb52e"), hex("ffe9a0"), hex("3aa6a0")
	local HAIR, HAIR_LIGHT = hex("e2bd6e"), hex("f8e2a4")
	local SKIN = hex("f5d2b6")
	local f = figure("Asahi", {
		legs = NAVY, boots = SILK, metal = GOLD, body = SILK, waist = RED, sleeve = SILK, fore = NAVY, hand = NAVY, skin = SKIN, shade = hex("d8a688"),
	}, 1.02)
	-- Steadfast: amber eyes, a red mark on the brow.
	face(f, {
		skin = SKIN, shade = hex("e4b698"), iris = hex("d88a1e"), brow = hex("b08a42"), eye = { 0.33, 0.27, 0.3, 0.01, 7 }, lash = "wing", lid = 0.08, lidColor = hex("d8604a"),
		brows = { 0.34, 0.055, 12, 0.04 }, nose = "small", mouth = "lips", mouthWidth = 0.15, lip = hex("b83c34"), lipLight = hex("d85a4a"), chin = { 0.56, 0.1 }, soft = true,
	})
	f:add("Head", "Mark", 0.09, 0.2, 0.03, 0, 5.52, -0.565, RED)
	hair(f, HAIR, hex("c49c50"), { { -0.42, 5.7, -0.6, 0.4, 0.58, -14 }, { 0.02, 5.84, -0.62, 0.36, 0.38, 4, HAIR_LIGHT }, { 0.42, 5.7, -0.6, 0.4, 0.58, 14 }, { 0.7, 4.7, -0.42, 0.2, 1.7, 4, HAIR_LIGHT }, { -0.7, 4.7, -0.42, 0.2, 1.7, -4, HAIR_LIGHT } })
	longHair(f, HAIR, HAIR_LIGHT, 1, 1)
	-- A crown of pointed rays, red cords and a sun disc floating behind the head.
	f:add("Head", "Crown", 1.45, 0.14, 1.33, 0, 6.04, 0.06, GOLD)
	for step = -2, 2 do
		f:add("Head", "Ray", 0.16, 0.7 - math.abs(step) * 0.14, 0.1, step * 0.28, 6.36 - math.abs(step) * 0.07, -0.58, GOLD, { 0, 0, step * -14 })
	end
	f:add("Head", "CrownGem", 0.22, 0.22, 0.1, 0, 6.1, -0.67, RED, { 0, 0, 45 }, "neon")
	f:both("Head", "Head", "CordKnot", 0.26, 0.26, 0.2, 0.76, 5.94, -0.2, RED, { 0, 0, 45 })
	f:both("Head", "Head", "CordEnd", 0.09, 0.9, 0.09, 0.84, 5.4, -0.2, RED, { 0, 0, 5 })
	f:both("Head", "Head", "CordBead", 0.18, 0.2, 0.18, 0.88, 4.9, -0.2, TEAL)
	f:joint("Sun", "Head", 0, 6.0, 1.1)
	for step = 0, 11 do
		local angle = step / 12 * 2 * pi
		f:add("Sun", "SunRing", 0.68, 0.14, 0.12, cos(angle) * 1.24, 6.0 + sin(angle) * 1.24, 1.1, GOLD, { 0, 0, math.deg(angle) + 90 })
		f:add("Sun", "SunRay", 0.13, if step % 2 == 0 then 0.62 else 0.34, 0.1, cos(angle) * 1.62, 6.0 + sin(angle) * 1.62, 1.1, SUN, { 0, 0, math.deg(angle) - 90 }, "neon")
	end
	-- Wrapped silk, a wide vermilion obi with a medal, and a long red train.
	f:add("Chest", "Cross", 0.26, 1.0, 0.1, 0.18, 4.14, -0.46, RED, { 0, 0, -34 })
	f:add("Chest", "Cross", 0.26, 1.0, 0.12, -0.18, 4.14, -0.46, GOLD, { 0, 0, 34 })
	for index = -2, 2 do
		f:add("Chest", "Bead", 0.15, 0.17, 0.12, index * 0.19, 4.52 - (2 - math.abs(index)) * 0.07, -0.5, if index == 0 then TEAL else RED)
	end
	f:add("Chest", "Obi", 1.14, 0.6, 0.82, 0, 3.52, 0, RED)
	f:add("Chest", "ObiBand", 1.18, 0.12, 0.86, 0, 3.52, 0, GOLD)
	f:both("Chest", "Chest", "Bow", 0.62, 0.4, 0.18, 0.4, 3.56, -0.52, RED_DARK, { 0, 0, 24 })
	f:add("Chest", "Medal", 0.44, 0.44, 0.14, 0, 3.52, -0.62, GOLD, { 0, 0, 45 })
	f:add("Chest", "Medal", 0.44, 0.44, 0.12, 0, 3.52, -0.62, GOLD_DARK)
	f:add("Chest", "MedalSun", 0.22, 0.22, 0.18, 0, 3.52, -0.64, SUN, { 0, 0, 45 }, "neon")
	f:both("Body", "Body", "Pleat", 0.5, 0.8, 0.14, 0.34, 2.74, -0.42, SILK, { 8, 0, 6 })
	f:both("Body", "Body", "PleatTrim", 0.54, 0.1, 0.17, 0.38, 2.36, -0.48, GOLD, { 8, 0, 6 })
	f:add("Body", "Tabard", 0.44, 1.7, 0.1, 0, 2.2, -0.52, RED, { 5, 0, 0 })
	f:add("Body", "TabardEnd", 0.48, 0.12, 0.13, 0, 1.38, -0.59, GOLD, { 5, 0, 0 })
	f:both("Body", "Body", "Train", 0.14, 2.0, 0.8, 0.78, 2.1, 0.08, RED, { 0, 0, 10 })
	f:both("Body", "Body", "TrainHem", 0.18, 0.12, 0.84, 0.95, 1.12, 0.08, GOLD, { 0, 0, 10 })
	f:add("Cape1", "Mantle", 1.5, 1.5, 0.12, 0, 3.6, 0.58, SILK, { -5, 0, 0 })
	f:add("Cape2", "Train", 1.6, 2.2, 0.12, 0, 1.94, 0.76, RED, { -8, 0, 0 })
	f:add("Cape2", "TrainPanel", 0.7, 2.0, 0.08, 0, 2.0, 0.84, SILK, { -8, 0, 0 })
	f:add("Cape2", "TrainHem", 1.66, 0.14, 0.18, 0, 0.88, 0.92, GOLD, { -8, 0, 0 })
	f:both("ArmR", "ArmL", "WideSleeve", 0.7, 0.6, 0.8, f.arm * 1.04, 3.9, 0.04, SILK)
	f:both("ArmR", "ArmL", "WideSleeveTrim", 0.74, 0.1, 0.84, f.arm * 1.04, 3.6, 0.04, RED)
	f:both("ForeR", "ForeL", "Bracer", 0.52, 0.34, 0.54, f.arm, 3.2, 0, GOLD)
	f:both("ShinR", "ShinL", "Wrap", 0.64, 0.1, 0.68, f.leg, 1.36, 0, RED)
	f:both("ShinR", "ShinL", "Wrap", 0.64, 0.1, 0.68, f.leg, 0.9, 0, GOLD)
	-- The long blade: a wrapped grip for two hands, an oval guard and a slow curve.
	local x = f.arm
	f:add("Weapon", "Grip", 0.18, 1.5, 0.2, x, 3.1, 0, RED_DARK)
	for step = 0, 3 do
		f:add("Weapon", "GripWrap", 0.21, 0.1, 0.23, x, 3.6 - step * 0.32, 0, GOLD, { 0, 0, 22 })
	end
	f:add("Weapon", "Pommel", 0.24, 0.16, 0.26, x, 3.9, 0, GOLD)
	f:add("Weapon", "PommelCord", 0.1, 0.6, 0.1, x, 4.1, 0.24, RED, { -30, 0, 0 })
	f:add("Weapon", "Guard", 0.5, 0.1, 0.62, x, 2.3, 0, GOLD_DARK)
	f:add("Weapon", "Guard", 0.42, 0.14, 0.42, x, 2.3, 0, GOLD, { 0, 45, 0 })
	-- The edge is at the back while the blade hangs, so on her shoulder it faces up and forward and the curve falls behind her.
	Figure.curve(7, 0.74, 2.24, 0, -5, function(step, y, z, tilt, offset)
		f:add("Weapon", "Blade", 0.1, 0.8, 0.32 - step * 0.02, x, y, z, hex("f3e2b8"), { tilt, 0, 0 })
		local edgeY, edgeZ = offset(-0.18 + step * 0.01)
		f:add("Weapon", if step == 3 then "Edge" else "BladeEdge", 0.06, 0.8, 0.08, x, edgeY, edgeZ, SUN, { tilt, 0, 0 }, "neon")
	end)
	local function dawn(t)
		return { Sun = { 0, 0, 30 * t } }
	end
	calm(f, with(Figure.SHOULDER, { Weapon = { 112, 0, 18 } }), -8, dawn)
	Moves.chop(f)
	-- While she calls the suns: the sword level in front of her, one hand on the handle and the other flat on the blade.
	local pray = {
		ArmR = { 62, 0, 4 }, ForeR = { 34, 0, 0 }, Weapon = { 0, 0, -90 }, ArmL = { 62, 0, -4 }, ForeL = { 34, 0, 0 },
		Body = { 4, 0, 0, 0, 0, 0 }, Chest = { 4, 0, 0 }, Head = { -4, 0, 0 },
		LegR = { 6, 0, 3 }, ShinR = { -14, 0, 0 }, LegL = { 26, 0, -3 }, ShinL = { -50, 0, 0 },
		Cape1 = { -24, 0, 0 }, Cape2 = { -14, 0, 0 }, Hair1 = { -20, 0, 0 }, Hair2 = { -12, 0, 0 },
	}
	f:keys("Ultimate", 2, 12, pray, { { 0, {} }, { 0.5, { ArmR = { 65, 0, 4 }, ArmL = { 65, 0, -4 }, Cape1 = { -30, 0, 3 }, Cape2 = { -20, 0, 4 }, Hair1 = { -25, 0, 3 }, Hair2 = { -18, 0, 4 } } } }, dawn)
	table.insert(luminaries, f:finish(7.8))
end

-- Aurelian: a storm-fallen herald. White hair, ivory and copper plate, flame-tipped wings, a burning star lance. ------
do
	local IVORY, IVORY_SHADE, COPPER, COPPER_DARK = hex("ede6da"), hex("bfb4a6"), hex("c9783c"), hex("84492a")
	local CLOTH, CLOTH_DARK, FLAME, FLAME_LIGHT = hex("8f7e78"), hex("5c4f50"), hex("ff8a2e"), hex("ffe08a")
	local HAIR, HAIR_SHADE, STEEL = hex("f6f6f8"), hex("c4c9d6"), hex("6c5f60")
	local SKIN = hex("d9a786")
	local f = figure("Aurelian", {
		legs = CLOTH, boots = COPPER, metal = COPPER_DARK, body = IVORY, waist = CLOTH_DARK, sleeve = SKIN, fore = IVORY, hand = IVORY_SHADE, skin = SKIN, shade = hex("b98465"),
	}, 1.18)
	-- Solemn: pale glowing eyes and a strong jaw.
	face(f, {
		skin = SKIN, shade = hex("c08e6e"), iris = hex("8fdcff"), glow = true, brow = HAIR_SHADE, eye = { 0.26, 0.14, 0.29, 0, 6 }, lash = "thin",
		brows = { 0.36, 0.09, 12, -0.08 }, nose = "long", mouth = "line", mouthWidth = 0.24, lip = hex("8f5a48"), chin = { 0.86, 0.14 },
	})
	hair(f, HAIR, HAIR_SHADE, {
		{ -0.42, 5.94, -0.58, 0.4, 0.5, -30 }, { 0.02, 6.0, -0.6, 0.4, 0.5, 6 }, { 0.44, 5.92, -0.58, 0.38, 0.5, 28 },
		{ -0.36, 6.36, -0.2, 0.36, 0.56, 24 }, { 0.12, 6.46, -0.24, 0.4, 0.6, -6, HAIR_SHADE }, { 0.5, 6.3, 0, 0.34, 0.5, -32 }, { -0.1, 6.34, 0.3, 0.7, 0.4, 8 },
	})
	-- A broken halo: two arcs and three points of light above the head.
	f:joint("Halo", "Head", 0, 7.1, 0.1)
	for step = 0, 9 do
		if step ~= 2 and step ~= 7 then
			local angle = step / 10 * 2 * pi
			f:add("Halo", "Halo", 0.52, 0.1, 0.12, cos(angle) * 0.8, 7.1, 0.1 + sin(angle) * 0.8, FLAME_LIGHT, { 0, -math.deg(angle) + 90, 0 }, "neon")
		end
	end
	for step = -1, 1 do
		f:add("Halo", "HaloPoint", 0.12, 0.6 - math.abs(step) * 0.2, 0.12, step * 0.4, 7.36 - math.abs(step) * 0.06, -0.66 + math.abs(step) * 0.12, FLAME_LIGHT, { 0, 0, step * -16 }, "neon")
	end
	-- Layered plate: chest, spiked shoulders, faceted greaves.
	f:add("Chest", "Gorget", 0.92, 0.3, 0.8, 0, 4.6, 0, COPPER)
	f:add("Chest", "Breastplate", 1.36, 0.7, 0.22, 0, 4.14, -0.46, IVORY)
	f:add("Chest", "BreastKeel", 0.4, 0.4, 0.24, 0, 4.02, -0.5, COPPER, { 0, 0, 45 })
	f:add("Chest", "BreastGem", 0.2, 0.2, 0.28, 0, 4.02, -0.52, FLAME, { 0, 0, 45 }, "neon")
	f:both("Chest", "Chest", "PlateTrim", 0.62, 0.1, 0.12, 0.34, 3.82, -0.54, COPPER, { 0, 0, 16 })
	for step = 0, 1 do
		f:add("Chest", "Fauld", 1.18, 0.16, 0.84, 0, 3.62 - step * 0.2, 0, if step == 0 then COPPER_DARK else IVORY_SHADE)
	end
	f:both("ArmR", "ArmL", "Pauldron", 0.96, 0.46, 0.98, f.arm * 1.1, 4.56, 0, IVORY, { 0, 0, -16 })
	f:both("ArmR", "ArmL", "PauldronTrim", 1.0, 0.11, 1.02, f.arm * 1.15, 4.34, 0, COPPER, { 0, 0, -16 })
	f:both("ArmR", "ArmL", "PauldronSpike", 0.2, 0.8, 0.24, f.arm * 1.3, 5.0, 0.1, COPPER, { 0, 0, -30 })
	f:both("ArmR", "ArmL", "PauldronSpike", 0.15, 0.5, 0.18, f.arm * 1.5, 4.72, 0.1, COPPER_DARK, { 0, 0, -56 })
	f:both("ForeR", "ForeL", "Vambrace", 0.6, 0.6, 0.62, f.arm, 3.28, 0, IVORY)
	f:both("ForeR", "ForeL", "VambraceTrim", 0.64, 0.1, 0.66, f.arm, 3.54, 0, COPPER)
	f:both("ForeR", "ForeL", "VambracePoint", 0.12, 0.4, 0.3, f.arm + 0.3, 3.6, 0.06, COPPER, { 0, 0, -16 })
	f:add("Body", "Belt", 1.44, 0.26, 0.98, 0, 3.12, 0, COPPER_DARK)
	f:add("Body", "BeltPlate", 0.5, 0.5, 0.14, 0, 3.06, -0.5, COPPER, { 0, 0, 45 })
	f:both("Body", "Body", "Tasset", 0.4, 1.1, 0.14, 0.56, 2.56, -0.42, COPPER, { 7, 0, 10 })
	f:add("Body", "Loincloth", 0.52, 1.3, 0.1, 0, 2.4, -0.5, IVORY, { 5, 0, 0 })
	f:both("Body", "Body", "TassetSide", 0.16, 1.0, 0.6, 0.86, 2.6, 0, IVORY_SHADE, { 0, 0, 12 })
	f:both("Cape2", "Cape2", "Cloth", 0.6, 2.0, 0.1, 0.42, 2.1, 0.7, IVORY, { -7, 0, 7 })
	f:both("ShinR", "ShinL", "Greave", 0.52, 1.1, 0.2, f.leg, 1.08, -0.4, COPPER, { -4, 0, 0 })
	f:both("ShinR", "ShinL", "GreaveKeel", 0.24, 0.9, 0.12, f.leg, 1.1, -0.5, hex("e8a05c"), { -4, 45, 0 })
	f:both("ShinR", "ShinL", "Knee", 0.42, 0.42, 0.26, f.leg, 1.72, -0.36, IVORY, { 0, 0, 45 })
	wings(f, IVORY_SHADE, { { 2.3, FLAME_LIGHT, hex("f0bf78") }, { 1.6, IVORY, hex("dccdb4") }, { 0.9, WHITE, IVORY } }, 1)
	-- The lance: a dark shaft, a four-pointed star guard and a long point wrapped in fire.
	local x = f.arm
	f:add("Weapon", "Shaft", 0.2, 5.4, 0.2, x, 2.4, 0, STEEL)
	f:add("Weapon", "Wrap", 0.26, 0.8, 0.26, x, 2.76, 0, COPPER_DARK)
	f:add("Weapon", "Butt", 0.16, 0.7, 0.16, x, 5.3, 0, COPPER, { 0, 45, 0 })
	f:add("Weapon", "StarHub", 0.44, 0.5, 0.5, x, -0.3, 0, COPPER)
	f:add("Weapon", "StarGem", 0.48, 0.28, 0.28, x, -0.3, 0, FLAME, { 45, 0, 0 }, "neon")
	for _, side in { 1, -1 } do
		f:add("Weapon", "StarPoint", 0.16, 0.3, 1.0, x, -0.3, side * 0.7, STEEL, { side * 10, 0, 0 })
		f:add("Weapon", "StarPoint", 0.8, 0.26, 0.16, x + side * 0.5, -0.3, 0, STEEL)
		f:add("Weapon", "Flame", 0.1, 0.9, 0.2, x, -1.1, side * 0.34, FLAME, { side * 14, 0, 0 }, "neon")
		f:add("Weapon", "Flame", 0.1, 0.6, 0.16, x, -1.9, side * 0.24, FLAME_LIGHT, { side * -10, 0, 0 }, "neon")
	end
	f:add("Weapon", "Point", 0.2, 1.5, 0.44, x, -1.2, 0, IVORY)
	f:add("Weapon", "Point", 0.17, 1.2, 0.28, x, -2.4, 0, IVORY)
	f:add("Weapon", "Edge", 0.1, 2.9, 0.12, x, -1.9, 0, FLAME, nil, "neon")
	f:add("Weapon", "Tip", 0.12, 0.5, 0.14, x, -3.2, 0, FLAME_LIGHT, { 0, 45, 0 }, "neon")
	local function herald(t)
		local pose = flap(1, 9)(t)
		pose.Halo = { 0, 0, 0, 0, 0.06 * sin(t * 2 * pi), 0 }
		return pose
	end
	calm(f, with(Figure.UPRIGHT, { ArmR = { 28, 0, 30 } }), 10, herald)
	Moves.thrust(f)
	table.insert(luminaries, f:finish(8))
end

fs.writeFile("assets/Luminaries.rbxm", roblox.serializeModel(luminaries))
print("wrote assets/Luminaries.rbxm")
