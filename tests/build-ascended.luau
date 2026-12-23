-- Builds the Ultimate companions, the spirits they summon and Wren's wolf out of smooth blocks, and saves them to
-- assets/Ascended.rbxm.
-- Run from the project folder:  lune run tests/build-ascended.luau
-- Spirits have the same Idle and Attack animations as everyone else. "Ultimate" is the giant version's one big scene:
-- its blow lands at Impact / Length of the ultimate (GameConfig.Ultimates).
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Character = require("./character")
local Figure = require("./figure")
local Moves = require("./moves")

local hex = Character.hex
local sin, cos, pi = math.sin, math.cos, math.pi
local INK, WHITE = hex("1d1820"), hex("ffffff")
local figure, face, calm, with = Figure.new, Figure.face, Figure.calm, Figure.with
local models = {}

-- Swords hang point down from the hand with the edge at the back (+Z), so that it leads when the arm comes up and swings.
-- They curve away from it, so bend is below zero for a sword.
-- A curved blade in straight pieces that meet end to end. draw(step, y, z, tilt, offset) places each one; offset(d) gives
-- the y and z of a point d in front of the middle of that piece.
local function curve(count, long, y, z, bend, draw)
	for step = 0, count - 1 do
		local angle = math.rad(-bend * step)
		local down, back = -cos(angle) * long, -sin(angle) * long
		local middleY, middleZ = y + down / 2, z + back / 2
		draw(step, middleY, middleZ, -bend * step, function(ahead)
			return middleY + sin(angle) * ahead, middleZ - cos(angle) * ahead
		end)
		y, z = y + down, z + back
	end
	return y, z
end

-- Pieces that float around someone. One loop turns them by a single step, so it never jumps.
local function orbit(count)
	return function(t)
		return { Orbit = { 0, 360 / count * t, 0, 0, 0.12 * sin(t * 2 * pi), 0 } }
	end
end

-- Amaya: a swordswoman of the storm. Gold robes over midnight blue, a sea of white hair, a black and gold gauntlet. ----
do
	local GOLD, GOLD_LIGHT, GOLD_DARK, NAVY, NAVY_LIGHT = hex("d9a53e"), hex("f3cf76"), hex("9a6c22"), hex("27356f"), hex("4560b4")
	local BLACK, TRIM, HAIR, HAIR_LIGHT, HAIR_SHADE = hex("211d27"), hex("f6c955"), hex("f3ede2"), hex("fffcf4"), hex("d6cbbb")
	local BOLT, CREAM, RED = hex("ffe27a"), hex("fbf4e2"), hex("c8453c")
	local SKIN = hex("f7d9c5")
	local f = figure("Amaya", {
		legs = NAVY, boots = BLACK, metal = TRIM, body = GOLD, waist = NAVY, sleeve = GOLD, hand = SKIN, skin = SKIN, shade = hex("dcb09a"),
	}, 1)
	-- Proud: bright gold eyes under long lashes, coral lips and a storm mark on the brow.
	face(f, {
		skin = SKIN, shade = hex("e8bda6"), iris = hex("f0a91c"), brow = hex("c9b48c"), eye = { 0.34, 0.27, 0.3, 0, 8 }, lid = 0.16, lidColor = hex("e59a72"), lash = "wing",
		brows = { 0.3, 0.05, 12, 0.07 }, nose = "small", mouth = "lips", mouthWidth = 0.2, lip = hex("d0524e"), lipLight = hex("ec8078"), chin = { 0.5, 0.1 },
	})
	f:add("Head", "Mark", 0.1, 0.24, 0.03, 0, 5.6, -0.57, BOLT, nil, "neon")
	f:both("Head", "Head", "Mark", 0.15, 0.05, 0.03, 0.12, 5.64, -0.57, BOLT, { 0, 0, 34 }, "neon")
	-- Loose locks around the face, and a ponytail that falls past the knees.
	f:add("Head", "HairCap", 1.4, 0.5, 1.28, 0, 5.94, 0.07, HAIR)
	f:add("Head", "HairBack", 1.4, 1.1, 0.36, 0, 5.42, 0.58, HAIR_SHADE)
	f:both("Head", "Head", "HairSide", 0.18, 1.1, 0.74, 0.68, 5.4, 0.22, HAIR_SHADE)
	for _, tuft in { { -0.46, 5.72, 0.34, 0.6, -20 }, { -0.14, 5.84, 0.4, 0.44, -8 }, { 0.26, 5.8, 0.42, 0.5, 16 }, { 0.56, 5.6, 0.28, 0.74, 22 } } do
		f:add("Head", "Tuft", tuft[3], tuft[4], 0.22, tuft[1], tuft[2], -0.6, HAIR_LIGHT, { 0, 0, tuft[5] })
	end
	for _, side in { 1, -1 } do
		f:add("Head", "Lock", 0.26, 1.0, 0.26, side * 0.72, 4.98, -0.36, HAIR, { 0, 0, side * 5 })
		f:add("Head", "LockTip", 0.2, 0.6, 0.2, side * 0.66, 4.3, -0.4, HAIR_LIGHT, { 0, 0, side * -14 })
	end
	f:add("Head", "Tie", 0.52, 0.34, 0.46, 0, 6.3, 0.42, BLACK, { -26, 0, 0 })
	f:add("Head", "TieBand", 0.56, 0.1, 0.5, 0, 6.32, 0.42, TRIM, { -26, 0, 0 })
	f:add("Head", "Ponytail", 1.0, 0.9, 0.84, 0, 6.72, 0.68, HAIR_LIGHT, { -30, 0, 0 })
	for _, strand in { { 0, 0.86, 2.2, 0, HAIR_LIGHT, 1.36 }, { -0.56, 0.62, 2.1, -12, HAIR, 1.22 }, { 0.56, 0.62, 2.1, 12, HAIR, 1.22 }, { -1.02, 0.36, 1.7, -24, HAIR_SHADE, 1.12 }, { 1.02, 0.36, 1.7, 24, HAIR_SHADE, 1.12 } } do
		f:add("Hair1", "Strand", strand[2], strand[3], 0.42, strand[1], 5.4, strand[6], strand[5], { -10, 0, strand[4] })
	end
	for _, strand in { { 0, 0.74, 2.9, 0, HAIR_LIGHT }, { -0.72, 0.54, 2.6, -14, HAIR }, { 0.72, 0.54, 2.6, 14, HAIR }, { -1.4, 0.32, 2.0, -28, HAIR_LIGHT }, { 1.4, 0.32, 2.0, 28, HAIR_LIGHT }, { -0.36, 0.36, 3.4, -6, HAIR_SHADE }, { 0.36, 0.36, 3.4, 6, HAIR_SHADE } } do
		f:add("Hair2", "Strand", strand[2], strand[3], 0.34, strand[1], 4.3 - strand[3] / 2, 1.42, strand[5], { -8, 0, strand[4] })
	end
	-- A half-open fan and a blue tassel at one side of the ponytail.
	for step = -2, 2 do
		f:add("Head", "Fan", 0.2, 0.86, 0.07, 0.7 + step * 0.13, 6.62 - math.abs(step) * 0.05, 0.05, if step % 2 == 0 then BLACK else TRIM, { 0, 0, -24 - step * 17 })
		f:add("Head", "FanTip", 0.24, 0.12, 0.09, 0.7 + step * 0.13 + 0.42 * sin(math.rad(24 + step * 17)), 6.62 + 0.42 * cos(math.rad(24 + step * 17)), 0.05, BOLT, { 0, 0, -24 - step * 17 }, "neon")
	end
	f:add("Head", "Rosette", 0.34, 0.34, 0.16, 0.62, 6.26, 0.0, RED, { 0, 0, 45 })
	f:add("Head", "Cord", 0.09, 0.7, 0.09, 0.86, 5.84, 0.0, NAVY_LIGHT)
	f:add("Head", "Tassel", 0.18, 0.5, 0.18, 0.88, 5.3, 0.0, NAVY_LIGHT)
	-- Crossed robes, closed high over a midnight under-robe, with a black choker.
	f:add("Chest", "UnderRobe", 0.74, 0.52, 0.12, 0, 4.34, -0.43, NAVY)
	f:add("Chest", "Choker", 0.5, 0.14, 0.5, 0, 4.66, 0, BLACK)
	f:add("Chest", "Collar", 0.26, 1.16, 0.12, 0.24, 4.14, -0.47, CREAM, { 0, 0, -30 })
	f:add("Chest", "Collar", 0.26, 1.16, 0.14, -0.24, 4.14, -0.48, NAVY_LIGHT, { 0, 0, 30 })
	f:add("Chest", "Sigil", 0.2, 0.2, 0.06, 0, 4.42, -0.55, BOLT, { 0, 0, 45 }, "neon")
	f:add("Chest", "Obi", 1.14, 0.62, 0.82, 0, 3.46, 0, NAVY)
	for step = 0, 1 do
		f:add("Chest", "ObiCord", 1.18, 0.09, 0.86, 0, 3.3 + step * 0.32, 0, TRIM)
	end
	f:add("Chest", "ObiKnot", 0.34, 0.34, 0.14, 0, 3.46, -0.48, RED, { 0, 0, 45 })
	f:both("Chest", "Chest", "ObiBow", 0.82, 0.54, 0.24, 0.62, 3.72, 0.66, NAVY_LIGHT, { 0, 0, 22 })
	f:both("Chest", "Chest", "ObiTail", 0.34, 1.3, 0.14, 0.44, 2.86, 0.72, NAVY, { -6, 0, 12 })
	Moves.robe(f, GOLD, NAVY, CREAM)
	for index = -2, 2 do
		f:add("Cape2", "Wave", 0.32, 0.32, 0.16, index * 0.28, 1.16, 0.76, if index % 2 == 0 then NAVY_LIGHT else CREAM, { -7, 0, 45 })
	end
	f:both("ShinR", "ShinL", "Sandal", 0.66, 0.16, 1.06, f.leg, 0.08, -0.16, GOLD_DARK)
	-- The left sleeve is wide and long.
	f:add("ForeL", "Sleeve", 0.66, 0.6, 0.8, -f.arm, 3.2, 0.06, GOLD)
	f:add("ForeL", "SleeveDrop", 0.2, 1.5, 0.94, -f.arm - 0.14, 2.62, 0.44, GOLD_LIGHT, { 10, 0, 0 })
	f:add("ForeL", "SleeveBand", 0.24, 0.22, 0.98, -f.arm - 0.14, 2.06, 0.54, NAVY, { 10, 0, 0 })
	f:add("ForeL", "SleeveHem", 0.26, 0.1, 1.0, -f.arm - 0.14, 1.9, 0.57, CREAM, { 10, 0, 0 })
	-- The right arm is a gauntlet: layered black plates, gold edges and a pair of curved horns.
	local x = f.arm
	for step = 0, 2 do
		f:add("ArmR", "Plate", 0.86 - step * 0.07, 0.24, 0.9 - step * 0.06, x + 0.08 + step * 0.02, 4.52 - step * 0.26, 0, BLACK, { 0, 0, -14 })
		f:add("ArmR", "PlateEdge", 0.9 - step * 0.07, 0.07, 0.94 - step * 0.06, x + 0.08 + step * 0.02, 4.41 - step * 0.26, 0, TRIM, { 0, 0, -14 })
	end
	f:add("ForeR", "Gauntlet", 0.64, 0.72, 0.68, x, 3.22, 0, BLACK)
	f:add("ForeR", "GauntletRing", 0.7, 0.1, 0.74, x, 3.56, 0, TRIM)
	f:add("ForeR", "GauntletRing", 0.68, 0.1, 0.72, x, 2.92, 0, TRIM)
	f:add("ForeR", "Eye", 0.06, 0.2, 0.34, x + 0.33, 3.24, -0.06, BOLT, { 18, 0, 0 }, "neon")
	for _, side in { 1, -1 } do
		f:add("ForeR", "Horn", 0.16, 0.5, 0.18, x + 0.34, 3.66, side * 0.24, TRIM, { side * 26, 0, -24 })
		f:add("ForeR", "HornTip", 0.1, 0.4, 0.12, x + 0.46, 4.02, side * 0.32, CREAM, { side * -8, 0, -10 })
	end
	-- A long sword, its edge alight.
	f:add("Weapon", "Grip", 0.17, 1.1, 0.2, x, 2.72, -0.02, NAVY)
	for step = 0, 3 do
		f:add("Weapon", "Wrap", 0.2, 0.08, 0.23, x, 3.08 - step * 0.24, -0.02, TRIM, { 0, 0, if step % 2 == 0 then 24 else -24 })
	end
	f:add("Weapon", "Pommel", 0.24, 0.14, 0.26, x, 3.3, -0.02, TRIM)
	f:add("Weapon", "Guard", 0.36, 0.12, 0.62, x, 2.12, -0.02, TRIM)
	f:add("Weapon", "GuardInner", 0.44, 0.08, 0.4, x, 2.12, -0.02, BLACK)
	local tipY, tipZ = curve(5, 0.86, 2.06, 0, -5, function(step, y, z, tilt, offset)
		f:add("Weapon", "Blade", 0.1, 0.92, 0.26, x, y, z, hex("dfe6f2"), { tilt, 0, 0 })
		local edgeY, edgeZ = offset(-0.16)
		f:add("Weapon", if step == 1 then "Edge" else "BladeEdge", 0.07, 0.92, 0.1, x, edgeY, edgeZ, BOLT, { tilt, 0, 0 }, "neon")
	end)
	f:add("Weapon", "Point", 0.08, 0.36, 0.2, x, tipY - 0.08, tipZ, BOLT, { 44, 0, 0 }, "neon")
	-- Paper charms circle her, each with a glowing stroke, and sparks between them.
	f:joint("Orbit", "Chest", 0, 3.4, 0)
	for index = 0, 3 do
		local angle = index * pi / 2
		local ox, oz, turn = cos(angle) * 1.75, sin(angle) * 1.75, 90 - index * 90
		f:add("Orbit", "Charm", 0.42, 0.9, 0.05, ox, 3.5, oz, CREAM, { 0, turn, 8 })
		f:add("Orbit", "CharmStroke", 0.1, 0.6, 0.08, ox, 3.5, oz, BOLT, { 0, turn, 8 }, "neon")
		f:add("Orbit", "CharmStroke", 0.28, 0.08, 0.08, ox, 3.62, oz, BOLT, { 0, turn, 8 }, "neon")
		local between = angle + pi / 4
		f:add("Orbit", "Spark", 0.14, 0.5, 0.14, cos(between) * 1.9, 2.5 + (index % 2) * 1.9, sin(between) * 1.9, BOLT, { 0, 0, 30 }, "neon")
	end
	calm(f, { ArmR = { 12, 0, 26 }, ForeR = { 14, 0, 0 }, Weapon = { -18, 0, 14 }, ArmL = { 26, 0, -40 }, ForeL = { 56, 0, 10 } }, 12, orbit(4))
	Moves.cross(f, nil, orbit(4))
	table.insert(models, f:finish(7.4))
end

-- The Storm God: a see-through spirit of golden armour with no legs, only storm. It strikes with Amaya, and fills the sky in her ultimate. --
do
	local ARMOUR, ARMOUR_LIGHT, GOLD, GOLD_DARK = hex("e0a02a"), hex("f4c24a"), hex("ffe08c"), hex("a96a14")
	local BOLT, MANE, MANE_DARK, CLOUD, CLOUD_DARK, RED = hex("fff0a8"), hex("ffeebb"), hex("f7c860"), hex("f0b23c"), hex("c98420"), hex("c2571a")
	local f = Character.new("Storm God")
	f:joint("Body", "Root", 0, 2.6, 0)
	f:joint("Chest", "Body", 0, 3.3, 0)
	f:joint("Head", "Chest", 0, 5.3, -0.1)
	f:joint("ArmR", "Chest", 1.7, 4.8, 0)
	f:joint("ForeR", "ArmR", 1.9, 3.5, 0)
	f:joint("Weapon", "ForeR", 1.9, 2.3, 0)
	f:joint("ArmL", "Chest", -1.7, 4.8, 0)
	f:joint("ForeL", "ArmL", -1.9, 3.5, 0)
	f:joint("Tail1", "Body", 0, 2.4, 0.1)
	f:joint("Tail2", "Tail1", 0, 1.3, 0.4)
	f:joint("Drums", "Chest", 0, 4.6, 0.95)
	f:joint("Mane", "Head", 0, 5.9, 0.4)
	-- Storm below the waist, thinning towards the ground.
	for step = 0, 5 do
		local wide = 1.9 - step * 0.24
		local joint = if step < 3 then "Tail1" else "Tail2"
		f:add(joint, "Cloud", wide, 0.5, wide * 0.8, 0.1 * sin(step * 2), 2.4 - step * 0.42, 0.06 * step, if step % 2 == 0 then CLOUD else CLOUD_DARK, { 0, step * 27, step * 5 - 12 })
		f:add(joint, "Bolt", 0.12, 0.62, 0.12, wide * 0.52 * cos(step * 1.9), 2.4 - step * 0.42, -wide * 0.42 * math.abs(sin(step * 1.9)) - 0.1, BOLT, { 0, 0, if step % 2 == 0 then 34 else -34 }, "neon")
	end
	-- Skirt plates, waist and cuirass.
	for index = -2, 2 do
		local turn = index * 24
		f:add("Body", "Skirt", 0.66, 0.9, 0.16, 1.05 * sin(math.rad(turn)), 2.5, -0.9 * cos(math.rad(turn)), ARMOUR, { 14 * cos(math.rad(turn)), -turn, 0 })
		f:add("Body", "SkirtEdge", 0.7, 0.1, 0.2, 1.1 * sin(math.rad(turn)), 2.12, -1.0 * cos(math.rad(turn)), GOLD, { 14 * cos(math.rad(turn)), -turn, 0 })
	end
	f:add("Body", "Belt", 1.9, 0.3, 1.3, 0, 3.02, 0, GOLD)
	f:add("Body", "Buckle", 0.5, 0.5, 0.16, 0, 3.02, -0.68, RED, { 0, 0, 45 })
	f:add("Chest", "Waist", 1.7, 0.7, 1.16, 0, 3.5, 0, ARMOUR_LIGHT)
	f:add("Chest", "Cuirass", 2.5, 1.3, 1.5, 0, 4.4, 0, ARMOUR)
	for step = 0, 2 do
		f:add("Chest", "Lames", 2.54 - step * 0.24, 0.1, 1.54 - step * 0.1, 0, 4.7 - step * 0.42, 0, if step == 0 then GOLD else GOLD_DARK)
	end
	f:add("Chest", "Heart", 0.5, 0.5, 0.12, 0, 4.42, -0.78, BOLT, { 0, 0, 45 }, "neon")
	f:both("Chest", "Chest", "HeartRay", 0.7, 0.1, 0.08, 0.56, 4.6, -0.78, BOLT, { 0, 0, 24 }, "neon")
	f:add("Chest", "Gorget", 1.1, 0.4, 1.0, 0, 5.12, 0, GOLD_DARK)
	-- Broad shoulder plates.
	for step = 0, 3 do
		f:both("ArmR", "ArmL", "Shoulder", 1.24 - step * 0.06, 0.34, 1.36 - step * 0.06, 1.86 + step * 0.07, 5.08 - step * 0.34, 0, if step % 2 == 0 then ARMOUR else ARMOUR_LIGHT, { 0, 0, -18 })
		f:both("ArmR", "ArmL", "ShoulderEdge", 1.28 - step * 0.06, 0.08, 1.4 - step * 0.06, 1.84 + step * 0.07, 4.92 - step * 0.34, 0, GOLD, { 0, 0, -18 })
	end
	f:both("ArmR", "ArmL", "Upper", 0.7, 1.2, 0.74, 1.86, 4.1, 0, ARMOUR_LIGHT)
	f:both("ForeR", "ForeL", "Bracer", 0.86, 1.0, 0.9, 1.9, 3.08, 0, ARMOUR)
	f:both("ForeR", "ForeL", "BracerBand", 0.92, 0.12, 0.96, 1.9, 3.44, 0, GOLD)
	f:both("ForeR", "ForeL", "BracerBand", 0.92, 0.12, 0.96, 1.9, 2.7, 0, GOLD)
	f:both("ForeR", "ForeL", "BracerGlow", 0.08, 0.5, 0.2, 2.35, 3.08, 0, BOLT, { 30, 0, 0 }, "neon")
	f:both("ForeR", "ForeL", "Fist", 0.7, 0.6, 0.74, 1.9, 2.34, 0, GOLD_DARK)
	-- A demon mask under a horned helmet. The eyes burn.
	f:add("Head", "Mask", 1.1, 1.1, 1.0, 0, 5.86, -0.06, RED)
	f:add("Head", "Jaw", 0.94, 0.3, 0.9, 0, 5.3, -0.14, GOLD_DARK)
	f:both("Head", "Head", "Tusk", 0.12, 0.34, 0.12, 0.32, 5.5, -0.62, WHITE, { 0, 0, -10 })
	f:add("Head", "Teeth", 0.44, 0.1, 0.06, 0, 5.42, -0.6, WHITE)
	f:both("Head", "Head", "Eye", 0.32, 0.12, 0.06, 0.27, 5.94, -0.58, BOLT, { 0, 0, 20 }, "neon")
	f:both("Head", "Head", "BrowPlate", 0.54, 0.16, 0.16, 0.28, 6.12, -0.6, GOLD, { 0, 0, 20 })
	f:add("Head", "Nose", 0.2, 0.3, 0.2, 0, 5.74, -0.62, hex("8a3c10"))
	f:add("Head", "Helmet", 1.36, 0.5, 1.36, 0, 6.42, 0, ARMOUR)
	f:add("Head", "HelmetTop", 0.96, 0.24, 0.96, 0, 6.76, 0, ARMOUR_LIGHT)
	f:add("Head", "HelmetBrim", 1.46, 0.12, 1.5, 0, 6.2, -0.04, GOLD)
	f:both("Head", "Head", "Cheek", 0.16, 0.8, 0.9, 0.7, 5.84, 0.12, ARMOUR, { 0, 0, 8 })
	f:both("Head", "Head", "Horn", 0.28, 0.7, 0.28, 0.66, 6.78, -0.36, GOLD, { 0, 0, -48 })
	f:both("Head", "Head", "Horn", 0.22, 0.72, 0.22, 1.04, 7.22, -0.36, GOLD, { 0, 0, -12 })
	f:both("Head", "Head", "HornTip", 0.14, 0.62, 0.14, 1.04, 7.8, -0.36, BOLT, { 0, 0, 14 }, "neon")
	f:add("Head", "Crest", 0.44, 0.44, 0.1, 0, 6.74, -0.66, BOLT, { 0, 0, 45 }, "neon")
	-- A mane of pale lightning.
	for index = -3, 3 do
		f:add("Mane", "Lock", 0.36, 1.9 - math.abs(index) * 0.2, 0.3, index * 0.3, 5.3, 0.82 + math.abs(index) * -0.06, if index % 2 == 0 then MANE else MANE_DARK, { -20, 0, index * 9 })
	end
	-- A ring of seven thunder drums behind the shoulders.
	for index = 0, 6 do
		local angle = math.rad(-18 + index * 36)
		local x, y = cos(angle) * 2.5, 4.6 + sin(angle) * 2.5
		f:add("Drums", "Drum", 0.74, 0.74, 0.34, x, y, 1.05, GOLD_DARK, { 0, 0, math.deg(angle) })
		f:add("Drums", "DrumSkin", 0.56, 0.56, 0.38, x, y, 1.05, MANE, { 0, 0, math.deg(angle) + 45 })
		f:add("Drums", "DrumMark", 0.24, 0.24, 0.42, x, y, 1.05, BOLT, { 0, 0, math.deg(angle) }, "neon")
		if index < 6 then
			local between = angle + math.rad(18)
			f:add("Drums", "Ring", 0.86, 0.16, 0.16, cos(between) * 2.5, 4.6 + sin(between) * 2.5, 1.05, GOLD, { 0, 0, math.deg(between) + 90 })
		end
	end
	-- A greatsword of lightning, pointing down the arm until it is raised.
	f:add("Weapon", "Grip", 0.24, 1.5, 0.28, 1.9, 2.4, -0.02, RED)
	f:add("Weapon", "Pommel", 0.4, 0.26, 0.44, 1.9, 3.2, -0.02, GOLD)
	f:add("Weapon", "Guard", 0.6, 0.24, 1.3, 1.9, 1.56, -0.02, GOLD)
	local tipY, tipZ = curve(5, 1.06, 1.46, -0.06, -4, function(step, y, z, tilt, offset)
		f:add("Weapon", "Blade", 0.2, 1.14, 0.62, 1.9, y, z, hex("eef4ff"), { tilt, 0, 0 })
		local edgeY, edgeZ = offset(-0.4)
		f:add("Weapon", if step == 1 then "Edge" else "BladeEdge", 0.14, 1.14, 0.24, 1.9, edgeY, edgeZ, BOLT, { tilt, 0, 0 }, "neon")
	end)
	f:add("Weapon", "Point", 0.16, 0.8, 0.5, 1.9, tipY - 0.14, tipZ + 0.06, BOLT, { 40, 0, 0 }, "neon")

	local function drift(t, energy)
		local s, late = sin(t * 2 * pi), sin(t * 2 * pi - 1)
		return {
			Tail1 = { 4 * s, 6 * late, 5 * s * energy }, Tail2 = { 8 * late, 10 * s, 8 * late * energy },
			Mane = { -8 - 5 * late, 0, 4 * s }, Drums = { 0, 0, 5 * s },
		}
	end
	local rest = { ArmR = { 24, 0, 26 }, ForeR = { 40, 0, 0 }, Weapon = { 70, 0, 20 }, ArmL = { 20, 0, -28 }, ForeL = { 70, 0, 20 } }
	f:record("Idle", 3, 12, function(t)
		local s = sin(t * 2 * pi)
		return with(with({ Body = { 0, 0, 0, 0, 0.14 * s, 0 }, Chest = { 2 * s, 0, 0 }, Head = { -2 * s, 5 * sin(t * 2 * pi - 1), 0 } }, rest), drift(t, 1))
	end)
	local function driftFast(t)
		return drift(t, 2)
	end
	local cross = Moves.CROSS
	local bare = {} -- the same poses without the joints it does not have
	for index, pose in cross do
		bare[index] = table.clone(pose)
		for _, joint in { "Cape1", "Cape2", "Hair1", "Hair2" } do
			bare[index][joint] = nil
		end
	end
	f:keys("Attack", 1, 24, rest, { { 0, bare[1] }, { 0.14, bare[2] }, { 0.24, bare[2] }, { 0.38, bare[3] }, { 0.42, bare[3] }, { 0.56, bare[4] }, { 0.68, bare[4] }, { 0.88, bare[1] } }, driftFast)
	-- It climbs out of the ground, draws the sword back to one side, sweeps it across at five eighths, and back again.
	local buried = with(rest, { Body = { 0, 0, 0, 0, -5.6, 0 }, Chest = { -30, 0, 0 }, Head = { -20, 0, 0 } })
	local risen = with(rest, { Body = { 0, 0, 0, 0, 0.2, 0 }, Chest = { 6, 0, 0 }, Head = { 0, 0, 0 }, ArmL = { 40, 0, -60 }, ForeL = { 30, 0, 0 } })
	local drawn = with(bare[1], { Body = { 4, -34, 0, 0, 0.4, 0.4 }, Chest = { 6, -54, 0 }, Head = { 0, 80, 0 } })
	f:keys("Ultimate", 3.2, 60, rest, {
		{ 0, buried }, { 0.24, risen }, { 0.42, drawn }, { 0.56, drawn }, { 0.65, with(bare[2], { Body = { -8, 34, 0, 0, -0.3, -0.6 } }) }, { 0.71, bare[3] }, { 0.8, with(bare[4], { Body = { -8, -32, 0, 0, -0.3, -0.6 } }) }, { 0.99, bare[4] },
	}, function(t)
		return drift(t * 3 % 1, 2)
	end)
	for _, part in f.model:GetChildren() do
		if part.Transparency == 0 then
			part.Transparency = if part.Material.Name == "Neon" then 0.1 else 0.28
		end
	end
	table.insert(models, f:finish(8))
end

-- Eiran: keeper of the first world. White robes, silver hair to the ground, a star at the heart and a greatsword. -------
do
	local ROBE, ROBE_SHADE, SILVER, SILVER_DARK = hex("f5f6fa"), hex("d3d8e4"), hex("bcc4d4"), hex("8a93a8")
	local HAIR, HAIR_LIGHT, HAIR_SHADE = hex("e6eaf3"), hex("fbfcff"), hex("bcc4d6")
	local VOID, STAR, STAR_LIGHT, VIOLET = hex("151a34"), hex("2f9bff"), hex("a8e2ff"), hex("6a5cc8")
	local SKIN = hex("f6e2d9")
	local f = figure("Eiran", {
		legs = ROBE, boots = ROBE_SHADE, metal = SILVER, body = ROBE, waist = SILVER, sleeve = ROBE, hand = SKIN, skin = SKIN, shade = hex("dcbfb4"),
	}, 0.98)
	-- Far away: pale eyes half closed, no smile.
	face(f, {
		skin = SKIN, shade = hex("e9cdc3"), iris = hex("8ea4c8"), brow = HAIR_SHADE, eye = { 0.32, 0.25, 0.3, -0.02, -2 }, lid = 0.24, lash = "thin",
		brows = { 0.28, 0.045, -6, 0.05 }, nose = "small", mouth = "line", mouthWidth = 0.13, lip = hex("cf9a94"), chin = { 0.5, 0.11 },
	})
	f:add("Head", "HairCap", 1.4, 0.48, 1.28, 0, 5.93, 0.07, HAIR)
	f:add("Head", "HairBack", 1.4, 1.2, 0.36, 0, 5.38, 0.58, HAIR_SHADE)
	f:both("Head", "Head", "HairSide", 0.18, 1.2, 0.74, 0.68, 5.36, 0.22, HAIR_SHADE)
	for _, tuft in { { -0.48, 5.62, 0.3, 0.76, -16 }, { -0.2, 5.76, 0.34, 0.56, -6 }, { 0.1, 5.7, 0.2, 0.7, 6 }, { 0.36, 5.76, 0.34, 0.54, 18 }, { 0.58, 5.54, 0.22, 0.86, 10 } } do
		f:add("Head", "Tuft", tuft[3], tuft[4], 0.22, tuft[1], tuft[2], -0.6, HAIR_LIGHT, { 0, 0, tuft[5] })
	end
	f:add("Head", "Curl", 0.12, 0.44, 0.12, 0.08, 6.34, -0.1, HAIR_LIGHT, { 0, 0, -30 })
	f:add("Head", "Curl", 0.12, 0.34, 0.12, 0.28, 6.5, -0.1, HAIR_LIGHT, { 0, 0, -84 })
	for step = 0, 3 do
		f:add("Head", "Braid", 0.24, 0.32, 0.24, -0.74, 4.78 - step * 0.3, -0.34, if step % 2 == 0 then HAIR else HAIR_SHADE, { 0, 0, if step % 2 == 0 then 12 else -12 })
	end
	f:add("Head", "BraidGem", 0.18, 0.24, 0.18, -0.74, 3.6, -0.34, STAR, { 0, 45, 0 }, "neon")
	f:add("Head", "Lock", 0.2, 1.6, 0.2, 0.74, 4.6, -0.34, HAIR, { 0, 0, 5 })
	for _, strand in { { 0, 0.66, 2.0, 0, HAIR_LIGHT }, { -0.5, 0.56, 1.9, -8, HAIR }, { 0.5, 0.56, 1.9, 8, HAIR }, { -0.94, 0.34, 1.6, -20, HAIR_LIGHT }, { 0.94, 0.34, 1.6, 20, HAIR_LIGHT } } do
		f:add("Hair1", "Strand", strand[2], strand[3], 0.36, strand[1], 4.7, 0.96, strand[5], { -8, 0, strand[4] })
	end
	for _, strand in { { 0, 0.6, 3.3, 0, HAIR_LIGHT }, { -0.62, 0.5, 3.0, -9, HAIR }, { 0.62, 0.5, 3.0, 9, HAIR }, { -1.2, 0.3, 2.3, -24, HAIR_SHADE }, { 1.2, 0.3, 2.3, 24, HAIR_SHADE }, { -0.3, 0.3, 3.6, -4, HAIR }, { 0.34, 0.3, 3.5, 5, HAIR } } do
		f:add("Hair2", "Strand", strand[2], strand[3], 0.3, strand[1], 4.1 - strand[3] / 2, 1.2, strand[5], { -9, 0, strand[4] })
	end
	-- A high silver collar, and a window of night sky with a star in it.
	f:add("Chest", "Collar", 0.7, 0.3, 0.66, 0, 4.66, 0, SILVER)
	f:add("Chest", "CollarTrim", 0.74, 0.07, 0.7, 0, 4.8, 0, WHITE)
	f:add("Chest", "Night", 0.78, 0.98, 0.1, 0, 4.0, -0.43, VOID)
	f:add("Chest", "NightEdge", 0.62, 0.62, 0.06, 0, 4.06, -0.46, VIOLET, { 0, 0, 45 })
	f:add("Chest", "Star", 0.2, 0.62, 0.12, 0, 4.02, -0.53, STAR, nil, "neon")
	f:add("Chest", "StarCore", 0.1, 0.34, 0.14, 0, 4.06, -0.55, STAR_LIGHT, nil, "neon")
	for index = 0, 3 do
		local angle = math.rad(45 + index * 90)
		f:add("Chest", "Tracery", 0.07, 0.52, 0.07, cos(angle) * 0.26, 4.1 + sin(angle) * 0.26, -0.52, SILVER, { 0, 0, math.deg(angle) - 90 })
	end
	f:both("Chest", "Chest", "Lapel", 0.24, 1.1, 0.16, 0.5, 4.02, -0.42, WHITE, { 0, 0, -8 })
	-- A mantle slung from one shoulder to the other hip, held by a blue brooch.
	f:add("Chest", "Mantle", 1.5, 0.42, 1.1, 0, 4.4, 0.06, ROBE_SHADE, { 0, 0, 8 })
	f:add("Chest", "Sash", 0.38, 1.7, 0.12, -0.24, 3.82, -0.5, WHITE, { 0, 0, 40 })
	f:add("Chest", "SashFold", 0.16, 1.6, 0.14, -0.36, 3.68, -0.51, ROBE_SHADE, { 0, 0, 40 })
	f:add("Chest", "Brooch", 0.24, 0.4, 0.14, 0.34, 3.36, -0.56, STAR, { 0, 0, 45 }, "neon")
	f:add("Chest", "BroochFrame", 0.4, 0.5, 0.08, 0.34, 3.36, -0.52, SILVER_DARK, { 0, 0, 45 })
	f:add("Body", "Belt", 1.2, 0.2, 0.84, 0, 3.12, 0, SILVER)
	Moves.robe(f, ROBE, ROBE_SHADE, SILVER)
	f:add("LegL", "KneeClasp", 0.26, 0.36, 0.08, -f.leg - 0.04, 1.86, -0.5, SILVER_DARK, { 0, 0, 45 })
	for index, side in { 1, -1 } do
		f:add("Body", "Drape", 0.4, 1.7, 0.1, side * 0.3, 2.3, -0.52, if index == 1 then WHITE else ROBE_SHADE, { 6, 0, side * 9 })
	end
	f:both("ShinR", "ShinL", "Anklet", 0.64, 0.1, 0.68, f.leg, 0.6, 0, SILVER)
	-- Wide sleeves, and ribbons that stream behind.
	Moves.sleeves(f, ROBE, SILVER)
	f:both("ForeR", "ForeL", "WideSleeve", 0.2, 1.1, 0.96, f.arm + 0.12, 2.86, 0.36, WHITE, { 14, 0, 0 })
	for index, side in { 1, -1 } do
		f:add("Cape1", "Ribbon", 0.3, 1.8, 0.07, side * 0.7, 3.7, 0.62, WHITE, { -6, 0, side * 16 })
		f:add("Cape2", "Ribbon", 0.28, 2.0, 0.07, side * 1.2, 2.1, 0.86, ROBE_SHADE, { -10, 0, side * 26 })
		f:add("Cape2", "RibbonEnd", 0.24, 1.3, 0.07, side * (1.5 + index * 0.1), 0.8, 1.16, WHITE, { -18, 0, side * -12 })
	end
	-- A broad white greatsword with a blue heart in the guard.
	local x = f.arm
	f:add("Weapon", "Grip", 0.18, 0.96, 0.2, x, 2.76, -0.02, SILVER_DARK)
	f:add("Weapon", "Pommel", 0.26, 0.26, 0.26, x, 3.3, -0.02, SILVER, { 0, 45, 0 })
	f:add("Weapon", "Guard", 0.26, 0.24, 0.9, x, 2.2, -0.02, SILVER)
	for _, side in { 1, -1 } do
		f:add("Weapon", "GuardWing", 0.16, 0.7, 0.2, x, 2.36, side * 0.5, WHITE, { side * 30, 0, 0 })
		f:add("Weapon", "Frame", 0.2, 1.1, 0.12, x, 1.6, side * 0.3, SILVER, { side * -8, 0, 0 })
	end
	f:add("Weapon", "Heart", 0.24, 0.9, 0.34, x, 1.62, -0.02, STAR, nil, "neon")
	f:add("Weapon", "HeartCore", 0.28, 0.4, 0.14, x, 1.7, -0.02, STAR_LIGHT, nil, "neon")
	f:add("Weapon", "Blade", 0.14, 3.0, 0.7, x, 0.0, -0.02, hex("eef2fa"))
	f:add("Weapon", "Fuller", 0.18, 2.4, 0.12, x, 0.2, -0.02, STAR, nil, "neon")
	for _, side in { 1, -1 } do
		f:add("Weapon", "BladeEdge", 0.08, 3.0, 0.1, x, 0.0, side * 0.38 - 0.02, STAR_LIGHT, nil, "neon")
	end
	f:add("Weapon", "Point", 0.12, 0.5, 0.5, x, -1.52, -0.02, hex("eef2fa"), { 45, 0, 0 })
	f:add("Weapon", "Muzzle", 0.1, 0.24, 0.24, x, -1.8, -0.02, STAR_LIGHT, { 45, 0, 0 }, "neon")
	-- Broken pieces of sky that circle the figure.
	f:joint("Orbit", "Chest", 0, 3.2, 0)
	for index = 0, 5 do
		local angle = index * pi / 3
		local even = index % 2 == 0
		f:add("Orbit", "Shard", if even then 0.2 else 0.14, if even then 0.5 else 0.32, 0.14, cos(angle) * 1.8, 2.3 + (index % 3) * 1.3, sin(angle) * 1.8, if even then STAR else STAR_LIGHT, { 20, index * 40, 28 }, "neon")
	end
	-- One loop turns the shards by a third, because every third one matches in height and every second in colour.
	local function shards(t)
		return { Orbit = { 0, 360 * t, 0, 0, 0.1 * sin(t * 2 * pi), 0 } }
	end
	calm(f, { ArmR = { 10, 0, 24 }, ForeR = { 12, 0, 0 }, Weapon = { -10, 0, 12 }, ArmL = { 14, 0, -32 }, ForeL = { 34, 0, -6 } }, -8, shards)
	Moves.point(f, shards)
	table.insert(models, f:finish(7.2))
end

-- The Silent World: Eiran's spirit. A pale moon with a lily on it, a broken halo, two wings and rings of thorn. ----------
local STONE, STONE_LIGHT, STONE_DARK, CRACK = hex("d9dee9"), hex("f6f8fc"), hex("a4adc2"), hex("7b86a2")
local GLOW, GLOW_LIGHT = hex("4db4ff"), hex("bfeaff")

-- A ball with raised land, cracks and a lily on top, on the joint "Moon".
local function moon(f, y, size)
	f:add("Moon", "World", size, size, size, 0, y, 0, STONE, nil, "ball")
	local random = { 0.3, 1.2, 2.5, 3.4, 4.4, 5.5 }
	for index, angle in random do
		local up = math.rad(({ 32, -18, 40, 8, -34, 20 })[index])
		local r = size / 2 * 0.985
		local px, py, pz = cos(up) * sin(angle) * r, sin(up) * r, -cos(up) * cos(angle) * r
		f:add("Moon", "Land", size * 0.36, size * 0.26, size * 0.07, px, y + py, pz, STONE_LIGHT, { math.deg(up), 180 - math.deg(angle) + 180, index * 40 })
		f:add("Moon", "Crack", size * 0.03, size * 0.34, size * 0.08, px * 0.99, y + py + size * 0.06, pz * 0.99, GLOW, { math.deg(up), 180 - math.deg(angle) + 180, index * 40 + 30 }, "neon")
	end
	local top = y + size / 2
	f:add("Moon", "Stem", size * 0.03, size * 0.2, size * 0.03, 0, top + size * 0.08, 0, STONE_DARK, { 0, 0, 8 })
	f:add("Moon", "Leaf", size * 0.12, size * 0.03, size * 0.05, size * 0.06, top + size * 0.06, 0, STONE_LIGHT, { 0, 0, 30 })
	for index = 0, 4 do
		f:add("Moon", "Petal", size * 0.06, size * 0.17, size * 0.03, size * 0.06 * cos(index * 1.257), top + size * 0.23, size * 0.06 * sin(index * 1.257), STONE_LIGHT, { 34 * sin(index * 1.257), 0, -34 * cos(index * 1.257) })
	end
	f:add("Moon", "Pistil", size * 0.05, size * 0.05, size * 0.05, 0, top + size * 0.2, 0, GLOW_LIGHT, nil, "neon")
end

do
	local f = Character.new("Silent World")
	f:joint("Moon", "Root", 0, 4.6, 0)
	f:joint("Halo", "Root", 0, 4.6, 0.2)
	f:joint("WingR", "Halo", 1.9, 6.3, 0.2)
	f:joint("WingL", "Halo", -1.9, 6.3, 0.2)
	f:joint("ThornR", "Root", 2.7, 4.6, 0.3)
	f:joint("ThornL", "Root", -2.7, 4.6, 0.3)
	moon(f, 4.6, 3.1)
	-- The halo is open at the top, where the wings stand.
	for index = 0, 12 do
		local angle = math.rad(128 + index * 284 / 12)
		f:add("Halo", "Ring", 0.92, 0.26, 0.26, cos(angle) * 2.15, 4.6 + sin(angle) * 2.15, 0.3, if index % 4 == 2 then STONE_DARK else STONE_LIGHT, { 0, 0, math.deg(angle) + 90 })
		if index % 3 == 1 then
			f:add("Halo", "RingGlow", 0.3, 0.1, 0.32, cos(angle) * 2.15, 4.6 + sin(angle) * 2.15, 0.3, GLOW, { 0, 0, math.deg(angle) + 90 }, "neon")
		end
	end
	for index = 0, 4 do
		f:both("WingR", "WingL", "Feather", 0.34, 1.9 - index * 0.28, 0.12, 1.75 + index * 0.24, 7.0 - index * 0.24, 0.3 + index * 0.02, if index % 2 == 0 then STONE_LIGHT else STONE, { 0, 0, -10 - index * 13 })
	end
	for _, piece in { { 3.0, 5.7, 1.7, 56 }, { 3.0, 3.5, 1.7, -56 } } do
		f:both("ThornR", "ThornL", "Thorn", 0.34, piece[3], 0.24, piece[1], piece[2], 0.3, STONE, { 0, 0, piece[4] })
	end
	for index = -2, 2 do
		if index ~= 0 then
			f:both("ThornR", "ThornL", "Spike", 0.13, 1.1, 0.13, 3.2 - math.abs(index) * 0.34, 4.6 + index * 0.72, 0.3, STONE_LIGHT, { 0, 0, index * -30 + (if index > 0 then -20 else 200) })
		end
	end
	f:both("ThornR", "ThornL", "ThornTip", 0.2, 0.2, 0.28, 3.72, 4.6, 0.3, GLOW, { 0, 0, 45 }, "neon")
	local function float(t, open)
		local s, late = sin(t * 2 * pi), sin(t * 2 * pi - 1)
		return {
			Moon = { 3 * s, 8 * late, 0, 0, 0.1 * s, 0 }, Halo = { 0, 0, 3 * late, 0, 0.12 * late, 0 },
			WingR = { 0, 0, -8 * s - open * 30 }, WingL = { 0, 0, 8 * s + open * 30 },
			ThornR = { 0, 0, 5 * s, 0.1 * late + open * 0.8, 0, 0 }, ThornL = { 0, 0, -5 * s, -0.1 * late - open * 0.8, 0, 0 },
		}
	end
	f:record("Idle", 4, 12, function(t)
		return float(t, 0)
	end)
	-- It opens like an eye as the light leaves, and folds again.
	f:record("Attack", 1, 16, function(t)
		local open = if t < 0.3 then 1 else math.max(0, 1 - (t - 0.3) / 0.4) + math.max(0, (t - 0.86) / 0.14)
		return float(t, math.min(open, 1))
	end)
	table.insert(models, f:finish(8))
end

-- The World Cradle: only seen in Eiran's ultimate. Two stone hands lift a world out of the ground, and a sword the height
-- of the sky falls through it.
do
	local f = Character.new("World Cradle")
	f:joint("Moon", "Root", 0, 5.6, 0)
	f:joint("Blade", "Root", 0, 7, 0)
	f:joint("Halo", "Root", 0, 5.6, 0)
	for _, side in { 1, -1 } do
		local tag = if side == 1 then "R" else "L"
		local hand, fingers = "Hand" .. tag, "Fingers" .. tag
		f:joint(hand, "Root", side * 3.4, 0, 0)
		f:joint(fingers, hand, side * 2.4, 3.1, 0)
		-- The forearm leans in from the side, with cracked plates and a carved band.
		f:add(hand, "Arm", 1.5, 2.6, 1.7, side * 3.9, 0.9, 0, STONE, { 0, 0, side * 14 })
		f:add(hand, "ArmPlate", 1.6, 1.0, 1.8, side * 3.8, 1.2, 0, STONE_LIGHT, { 0, 0, side * 14 })
		f:add(hand, "ArmBand", 1.7, 0.2, 1.9, side * 3.62, 2.0, 0, STONE_DARK, { 0, 0, side * 14 })
		f:add(hand, "Crack", 0.1, 1.5, 1.86, side * 3.8, 0.9, 0, GLOW, { 0, 0, side * 34 }, "neon")
		f:add(hand, "Wrist", 1.3, 0.8, 1.4, side * 3.3, 2.5, 0, STONE, { 0, 0, side * 40 })
		-- The palm faces up and in.
		f:add(hand, "Palm", 2.0, 0.6, 2.0, side * 2.4, 3.0, 0, STONE_LIGHT, { 0, 0, side * 26 })
		f:add(hand, "PalmHeel", 1.0, 0.7, 1.7, side * 3.0, 3.06, 0, STONE, { 0, 0, side * 30 })
		f:add(hand, "Thumb", 0.5, 1.2, 0.5, side * 2.9, 3.7, -1.1, STONE, { -20, 0, side * -12 })
		f:add(hand, "ThumbTip", 0.44, 0.7, 0.44, side * 2.74, 4.5, -1.2, STONE_LIGHT, { 8, 0, side * 8 })
		for finger = 0, 3 do
			local z = -0.75 + finger * 0.5
			local long = 1 - math.abs(finger - 1.4) * 0.12
			f:add(fingers, "Finger", 1.2 * long, 0.42, 0.42, side * 1.1, 2.62, z, STONE, { 0, 0, side * 8 })
			f:add(fingers, "Knuckle", 0.3, 0.48, 0.46, side * 1.65, 2.66, z, STONE_DARK, { 0, 0, side * 8 })
			f:add(fingers, "FingerTip", 0.7 * long, 0.36, 0.38, side * 0.4, 2.76, z, STONE_LIGHT, { 0, 0, side * -26 })
		end
	end
	moon(f, 5.6, 4.2)
	for index = 0, 17 do
		local angle = index / 18 * 2 * pi
		f:add("Halo", "Ring", 1.12, 0.2, 0.2, cos(angle) * 3.1, 5.6, sin(angle) * 3.1, if index % 3 == 0 then GLOW else STONE_LIGHT, { 0, -math.deg(angle) + 90, 0 }, index % 3 == 0 and "neon" or nil)
	end
	-- The sword hangs point down over the world.
	f:add("Blade", "Steel", 1.5, 6.4, 0.34, 0, 12.0, 0, hex("f4f7fd"))
	f:add("Blade", "Fuller", 0.3, 5.6, 0.42, 0, 12.2, 0, GLOW, nil, "neon")
	f:both("Blade", "Blade", "SteelEdge", 0.14, 6.4, 0.2, 0.78, 12.0, 0, GLOW_LIGHT, nil, "neon")
	f:add("Blade", "Point", 1.06, 1.06, 0.34, 0, 8.8, 0, hex("f4f7fd"), { 0, 0, 45 })
	f:add("Blade", "Heart", 0.8, 1.2, 0.6, 0, 15.2, 0, GLOW, { 0, 0, 45 }, "neon")
	f:add("Blade", "Guard", 3.4, 0.44, 0.6, 0, 15.6, 0, STONE_DARK)
	f:both("Blade", "Blade", "GuardWing", 0.4, 1.6, 0.4, 1.7, 16.1, 0, STONE_LIGHT, { 0, 0, -34 })
	f:add("Blade", "Grip", 0.4, 2.0, 0.44, 0, 16.8, 0, STONE_DARK)
	f:add("Blade", "Pommel", 0.8, 0.8, 0.6, 0, 18.0, 0, GLOW_LIGHT, { 0, 0, 45 }, "neon")

	local base = { HandR = {}, HandL = {}, FingersR = {}, FingersL = {}, Moon = {}, Blade = {} }
	local function hands(up, apart, curl)
		return {
			HandR = { 0, 0, 0, apart, up, 0 }, HandL = { 0, 0, 0, -apart, up, 0 },
			FingersR = { 0, 0, -curl }, FingersL = { 0, 0, curl },
		}
	end
	-- The hands rise, the world gathers between them, the sword falls through both, and the hands close on the light.
	f:keys("Ultimate", 3.4, 48, base, {
		{ 0, with(hands(-7, 2.4, -30), { Moon = { 0, 0, 0, 0, -11, 0 }, Blade = { 0, 0, 0, 0, 26, 0 } }) },
		{ 0.26, with(hands(0, 0.8, 0), { Moon = { 0, 60, 0, 0, -3, 0 }, Blade = { 0, 0, 0, 0, 14, 0 } }) },
		{ 0.4, with(hands(0.4, 0, 10), { Moon = { 0, 100, 0, 0, 0.4, 0 }, Blade = { 0, 0, 0, 0, 4, 0 } }) },
		{ 0.5, with(hands(0.5, 0, 12), { Moon = { 0, 116, 0, 0, 0.6, 0 }, Blade = { 0, 0, 0, 0, 5.4, 0 } }) },
		{ 0.588, with(hands(-0.4, 0.2, 4), { Moon = { 0, 124, 0, 0, -1.4, 0 }, Blade = { 0, 0, 0, 0, -8.4, 0 } }) },
		{ 0.99, with(hands(-0.6, 0.6, -6), { Moon = { 0, 130, 0, 0, -1.6, 0 }, Blade = { 0, 0, 0, 0, -8.6, 0 } }) },
	}, function(t)
		return { Halo = { 12 * sin(t * 2 * pi), 360 * t, 0, 0, if t < 0.3 then -9 * (1 - t / 0.3) else 0, 0 } }
	end)
	table.insert(models, f:finish(14))
end

-- Enkaro: a demon of blood and fire. White hair tied with red cord, dark horns, a ceremonial robe worn off one shoulder,
-- and gold chains hung with bells. --------------------------------------------------------------------------------------
do
	local RED, RED_LIGHT, RED_DARK, BLACK, BLACK_LIGHT = hex("a81f28"), hex("d23a38"), hex("6d1420"), hex("1c1a22"), hex("35323e")
	local GOLD, GOLD_DARK, HAIR, HAIR_SHADE = hex("d6a344"), hex("8f6826"), hex("f6f4f2"), hex("d2cdd4")
	local EMBER, FLAME, PAPER, MARK = hex("ff7a2e"), hex("ffb648"), hex("fbf8f0"), hex("d0222c")
	local HORN, SOCK = hex("4a1018"), hex("eceaf0")
	local SKIN, SHADE = hex("f3dcd0"), hex("d9b3a4")
	local f = figure("Enkaro", {
		legs = BLACK, boots = SOCK, metal = SOCK, body = SKIN, waist = SKIN, sleeve = SKIN, hand = SKIN, skin = SKIN, shade = SHADE,
	}, 1.12)
	local x = f.arm
	-- A lean face: narrow red eyes, a hard mouth and red paint under the lashes.
	face(f, {
		skin = SKIN, shade = SHADE, iris = hex("e02430"), brow = HAIR_SHADE, eye = { 0.32, 0.19, 0.3, 0, 13 }, lid = 0.1, lidColor = MARK, lash = "wing", pupil = "slit",
		brows = { 0.34, 0.075, 19, -0.02 }, nose = "long", mouth = "smirk", mouthWidth = 0.24, lip = hex("a8584e"), chin = { 0.64, 0.16 },
	})
	f:both("Head", "Head", "Paint", 0.2, 0.05, 0.03, 0.36, 5.04, -0.565, MARK, { 0, 0, 22 })
	f:both("Head", "Head", "EarTip", 0.12, 0.34, 0.2, 0.68, 5.24, 0.02, SKIN, { 0, 0, -28 })
	-- Wild white hair, and a ponytail that streams behind, tied with red cord.
	f:add("Head", "HairCap", 1.42, 0.5, 1.3, 0, 5.96, 0.07, HAIR)
	f:add("Head", "HairBack", 1.4, 0.9, 0.36, 0, 5.5, 0.6, HAIR_SHADE)
	f:both("Head", "Head", "HairSide", 0.16, 0.8, 0.6, 0.7, 5.56, 0.3, HAIR_SHADE)
	for _, tuft in { { -0.54, 5.74, 0.28, 0.66, -26 }, { -0.28, 5.84, 0.3, 0.56, -14 }, { 0.0, 5.78, 0.24, 0.7, 8 }, { 0.26, 5.86, 0.3, 0.5, 20 }, { 0.54, 5.72, 0.28, 0.7, 26 } } do
		f:add("Head", "Tuft", tuft[3], tuft[4], 0.22, tuft[1], tuft[2], -0.62, HAIR, { 0, 0, tuft[5] })
	end
	for index = -2, 2 do
		f:add("Head", "Spike", 0.34, 0.62, 0.34, index * 0.32, 6.3 - math.abs(index) * 0.07, 0.02 + (index % 2) * 0.24, if index % 2 == 0 then HAIR else HAIR_SHADE, { -18, 0, index * -17 })
	end
	f:both("Head", "Head", "Lock", 0.18, 0.86, 0.2, 0.72, 5.12, -0.44, HAIR, { 0, 0, 7 })
	f:add("Head", "Tie", 0.5, 0.3, 0.44, 0, 6.18, 0.66, RED, { -46, 0, 0 })
	f:both("Head", "Head", "Bow", 0.46, 0.22, 0.12, 0.38, 6.32, 0.74, RED_LIGHT, { 0, 0, 24 })
	f:add("Head", "Ponytail", 0.8, 0.8, 0.7, 0, 6.24, 1.0, HAIR, { -52, 0, 0 })
	for _, strand in { { 0, 0.78, 2.1, 0, HAIR }, { -0.46, 0.5, 1.9, -10, HAIR_SHADE }, { 0.46, 0.5, 1.9, 10, HAIR_SHADE } } do
		f:add("Hair1", "Strand", strand[2], strand[3], 0.4, strand[1], 5.4, 1.42, strand[5], { -16, 0, strand[4] })
	end
	for _, strand in { { 0, 0.66, 2.7, 0, HAIR }, { -0.56, 0.44, 2.4, -14, HAIR }, { 0.56, 0.44, 2.4, 14, HAIR }, { -0.26, 0.28, 3.1, -6, HAIR_SHADE }, { 0.3, 0.28, 3.0, 7, HAIR_SHADE } } do
		f:add("Hair2", "Strand", strand[2], strand[3], 0.32, strand[1], 4.5 - strand[3] / 2, 1.76, strand[5], { -14, 0, strand[4] })
	end
	for _, side in { 1, -1 } do
		f:add("Hair1", "Ribbon", 0.14, 1.9, 0.05, side * 0.62, 5.3, 1.3, RED_LIGHT, { -14, 0, side * 20 })
		f:add("Hair2", "Ribbon", 0.14, 1.7, 0.05, side * 0.98, 3.7, 1.66, RED_LIGHT, { -18, 0, side * 6 })
	end
	-- Two horns that sweep up and back, darker at the root.
	f:both("Head", "Head", "HornRoot", 0.34, 0.36, 0.34, 0.46, 6.2, -0.3, BLACK, { 0, 0, -20 })
	f:both("Head", "Head", "Horn", 0.27, 0.56, 0.27, 0.6, 6.56, -0.34, HORN, { 8, 0, -22 })
	f:both("Head", "Head", "Horn", 0.21, 0.54, 0.21, 0.74, 7.0, -0.26, hex("6d1820"), { -14, 0, -6 })
	f:both("Head", "Head", "HornTip", 0.13, 0.5, 0.13, 0.72, 7.4, -0.1, RED_LIGHT, { -26, 0, 14 })
	f:add("Head", "HornBow", 0.36, 0.2, 0.12, 0.44, 6.1, -0.56, BLACK, { 0, 0, -16 })
	-- Gold in one ear, with a small red tassel.
	f:add("Head", "Earring", 0.1, 0.24, 0.1, -0.74, 4.92, -0.1, GOLD)
	f:add("Head", "EarTassel", 0.09, 0.44, 0.09, -0.74, 4.58, -0.1, RED_LIGHT)

	-- Bare chest: broad, with the shape of the muscles in a darker tone, and flames in red across it.
	f:both("Chest", "Chest", "Pec", 0.6, 0.42, 0.1, 0.32, 4.2, -0.45, SKIN, { 6, 0, 3 })
	f:add("Chest", "Sternum", 0.05, 0.86, 0.04, 0, 3.98, -0.462, SHADE)
	f:both("Chest", "Chest", "PecLine", 0.56, 0.05, 0.05, 0.32, 3.97, -0.468, SHADE, { 0, 0, 6 })
	for step = 0, 1 do
		f:both("Chest", "Chest", "Abs", 0.3, 0.04, 0.04, 0.2, 3.7 - step * 0.22, -0.395, SHADE)
	end
	for _, flame in { { -0.5, 4.42, 0.09, 0.44, -36 }, { -0.36, 4.2, 0.08, 0.5, 24 }, { -0.18, 4.4, 0.07, 0.38, -20 }, { -0.5, 4.02, 0.08, 0.36, 40 }, { 0.12, 4.28, 0.08, 0.46, 18 }, { 0.26, 4.06, 0.07, 0.36, -30 }, { -0.26, 3.86, 0.07, 0.4, -14 }, { 0.08, 3.74, 0.07, 0.34, 22 }, { -0.16, 3.52, 0.07, 0.34, 26 } } do
		f:add("Chest", "Marking", flame[3], flame[4], 0.05, flame[1], flame[2], if flame[2] > 3.95 then -0.487 else -0.405, MARK, { 0, 0, flame[5] })
	end
	f:add("Chest", "Choker", 0.54, 0.14, 0.54, 0, 4.64, 0, BLACK)
	f:add("Chest", "ChokerRing", 0.16, 0.16, 0.05, 0, 4.62, -0.3, GOLD, { 0, 0, 45 })
	-- The bare left arm, painted down to the wrist.
	f:add("ArmL", "Shoulder", 0.6, 0.5, 0.6, -x, 4.18, 0, SKIN)
	for _, flame in { { 4.24, -22 }, { 3.98, 28 }, { 3.72, -26 } } do
		f:add("ArmL", "Marking", 0.62, 0.09, 0.5, -x - 0.004, flame[1], -0.03, MARK, { flame[2], 0, 8 })
	end
	f:add("ForeL", "Marking", 0.5, 0.08, 0.5, -x, 3.4, 0, MARK, { 20, 0, 0 })
	f:add("ForeL", "Marking", 0.49, 0.07, 0.49, -x, 3.16, 0, MARK, { -22, 0, 0 })
	f:add("ForeL", "Cuff", 0.52, 0.12, 0.52, -x, 2.96, 0, GOLD)
	-- The sleeve he slipped out of hangs from his hip in heavy folds.
	f:add("Body", "Fold", 0.5, 1.3, 1.0, -0.94, 2.66, 0.1, RED, { 0, 0, -16 })
	f:add("Body", "Fold", 0.42, 1.0, 0.9, -1.16, 2.3, 0.2, RED_DARK, { 8, 0, -26 })
	f:add("Body", "FoldTrim", 0.46, 0.14, 1.04, -1.36, 1.9, 0.26, GOLD, { 8, 0, -26 })
	f:add("Chest", "Slipped", 0.34, 0.5, 1.02, -0.72, 3.34, 0.06, RED, { 0, 0, -24 })
	-- The other shoulder is covered: a red robe with a wide sleeve and a black lining.
	f:add("Chest", "RobeHalf", 0.5, 1.34, 0.94, 0.6, 3.96, 0.03, RED)
	f:add("Chest", "RobeEdge", 0.15, 1.56, 0.1, 0.34, 3.98, -0.5, BLACK, { 0, 0, -15 })
	f:add("Chest", "RobeEdgeGold", 0.05, 1.54, 0.11, 0.43, 3.98, -0.503, GOLD, { 0, 0, -15 })
	f:add("Chest", "RobeBack", 1.46, 1.1, 0.12, 0, 3.9, 0.48, RED)
	f:add("Chest", "RobeBackTop", 0.8, 0.4, 0.14, 0.34, 4.46, 0.46, RED_DARK, { 0, 0, -10 })
	f:add("ArmR", "SleeveTop", 0.76, 0.62, 0.8, x + 0.02, 4.14, 0, RED, { 0, 0, -8 })
	f:add("ArmR", "Sleeve", 0.7, 0.62, 0.8, x + 0.02, 3.72, 0.04, RED)
	f:add("ForeR", "Sleeve", 0.74, 0.5, 0.96, x + 0.02, 3.3, 0.12, RED)
	f:add("ForeR", "SleeveDrop", 0.24, 1.3, 0.8, x + 0.12, 2.7, 0.52, RED_DARK, { 14, 0, 0 })
	f:add("ForeR", "SleeveHem", 0.28, 0.12, 0.86, x + 0.12, 2.08, 0.68, GOLD, { 14, 0, 0 })
	f:add("ForeR", "Crest", 0.05, 0.4, 0.4, x + 0.41, 3.34, 0.14, GOLD_DARK, { 45, 0, 0 })
	f:add("ForeR", "Wrap", 0.5, 0.36, 0.5, x, 2.98, 0, BLACK)
	-- A string of big black beads across the chest.
	for index, bead in { { 0.4, 4.6 }, { 0.5, 4.32 }, { 0.6, 4.04 }, { 0.62, 3.75 }, { 0.54, 3.47 } } do
		f:add("Chest", "Bead", 0.25, 0.25, 0.25, bead[1], bead[2], -0.6, if index % 2 == 0 then BLACK_LIGHT else BLACK, nil, "ball")
		f:add("Chest", "Cord", 0.06, 0.34, 0.06, bead[1] + 0.02, bead[2] - 0.13, -0.56, RED_LIGHT)
	end
	-- Sash: black and gold, with a hanging panel.
	f:add("Body", "Sash", 1.36, 0.6, 1.0, 0, 3.08, 0, BLACK)
	f:add("Body", "SashBand", 1.4, 0.12, 1.04, 0, 3.16, 0, GOLD)
	f:add("Body", "SashRed", 1.38, 0.09, 1.02, 0, 2.9, 0, RED_LIGHT)
	f:add("Body", "Panel", 0.5, 1.5, 0.12, 0.08, 2.2, -0.56, GOLD_DARK, { 6, 0, 0 })
	for step = 0, 2 do
		f:add("Body", "PanelMark", 0.24, 0.24, 0.14, 0.08, 2.6 - step * 0.42, -0.55 - step * 0.045, BLACK, { 6, 0, 45 })
	end
	-- Long skirts: black in front, red behind.
	f:both("LegR", "LegL", "Skirt", 0.66, 1.9, 0.72, f.leg + 0.08, 2.04, -0.06, BLACK, { 0, 0, 3 })
	f:both("LegR", "LegL", "SkirtEdge", 0.12, 1.9, 0.76, f.leg - 0.24, 2.04, -0.08, RED_LIGHT, { 0, 0, 3 })
	f:both("Body", "Body", "SkirtSide", 0.14, 2.0, 0.9, 0.84, 2.0, 0.1, RED, { 0, 0, 10 })
	f:both("Body", "Body", "SkirtSideHem", 0.18, 0.14, 0.94, 1.02, 1.04, 0.1, GOLD, { 0, 0, 10 })
	f:add("Cape2", "SkirtBack", 1.7, 2.3, 0.14, 0, 1.92, 0.72, RED, { -9, 0, 0 })
	f:add("Cape2", "SkirtLining", 1.5, 2.2, 0.08, 0, 1.94, 0.62, BLACK, { -9, 0, 0 })
	f:add("Cape2", "SkirtHem", 1.76, 0.16, 0.2, 0, 0.82, 0.9, GOLD, { -9, 0, 0 })
	f:add("Cape2", "Moon", 0.6, 0.6, 0.06, 0.3, 2.1, 0.79, RED_LIGHT, { -9, 0, 45 })
	f:add("Cape2", "MoonCut", 0.46, 0.46, 0.07, 0.42, 2.16, 0.79, RED, { -9, 0, 45 })
	-- White socks with a red cord, and tall wooden sandals.
	f:both("ShinR", "ShinL", "Anklet", 0.7, 0.1, 0.72, f.leg, 1.06, 0, RED_LIGHT)
	f:both("ShinR", "ShinL", "Sandal", 0.7, 0.14, 1.2, f.leg, 0.12, -0.16, HORN)
	f:both("ShinR", "ShinL", "Strap", 0.66, 0.1, 0.16, f.leg, 0.4, -0.36, BLACK)
	f:both("ShinR", "ShinL", "Tooth", 0.66, 0.16, 0.18, f.leg, 0.02, -0.46, BLACK)
	f:both("ShinR", "ShinL", "Tooth", 0.66, 0.16, 0.18, f.leg, 0.02, 0.2, BLACK)

	-- Gold chains: draw links between two places on a joint, hanging a little.
	local function chain(joint, count, ax, ay, az, bx, by, bz, sag, size)
		local lastX, lastY, lastZ = ax, ay, az
		for index = 1, count do
			local along = index / count
			local nx, ny, nz = ax + (bx - ax) * along, ay + (by - ay) * along - 4 * sag * along * (1 - along), az + (bz - az) * along
			local dx, dy, dz = nx - lastX, ny - lastY, nz - lastZ
			local flat = math.sqrt(dx * dx + dz * dz)
			-- Turned so that the link's height follows the chain.
			local wide = index % 2 == 0
			f:add(joint, "Link", if wide then size * 1.5 else size * 0.6, math.sqrt(flat * flat + dy * dy) * 1.12, if wide then size * 0.6 else size * 1.5, (nx + lastX) / 2, (ny + lastY) / 2, (nz + lastZ) / 2,
				if wide then GOLD else GOLD_DARK, { math.deg(math.asin(math.clamp(dz / math.sqrt(flat * flat + dy * dy), -1, 1))) * (if dy < 0 then -1 else 1), 0, -math.deg(math.atan2(dx, math.abs(dy))) * (if dy < 0 then -1 else 1) })
			lastX, lastY, lastZ = nx, ny, nz
		end
	end
	local function bell(joint, bx, by, bz)
		f:add(joint, "Bell", 0.22, 0.22, 0.22, bx, by, bz, GOLD, nil, "ball")
		f:add(joint, "BellSlit", 0.13, 0.04, 0.23, bx, by - 0.03, bz, BLACK)
	end
	chain("Chest", 7, 0.86, 4.6, -0.5, 0.84, 3.4, -0.56, -0.02, 0.1)
	chain("Body", 9, 0.64, 2.96, -0.6, -0.7, 2.9, -0.6, 0.62, 0.12)
	chain("Body", 7, 0.8, 2.96, -0.3, 0.5, 1.7, -0.62, 0.0, 0.12)
	bell("Chest", 0.84, 3.26, -0.6)
	bell("Body", 0.5, 1.56, -0.66)
	bell("Body", -0.02, 2.2, -0.74)
	bell("Body", -0.7, 2.74, -0.66)
	-- A loose chain from the left cuff: he fights with it too.
	chain("ForeL", 6, -x - 0.2, 2.9, 0, -x - 0.26, 1.7, 0.1, 0, 0.12)
	f:add("ForeL", "Spike", 0.14, 0.44, 0.14, -x - 0.26, 1.48, 0.1, GOLD, { 0, 45, 0 })
	-- Folded paper charms.
	for index, charm in { { -0.42, 1.96, -0.6 }, { 0.72, 1.4, -0.46 } } do
		f:add("Body", "Charm", 0.24, 0.3, 0.04, charm[1], charm[2], charm[3], PAPER, { 0, 0, 20 })
		f:add("Body", "Charm", 0.24, 0.3, 0.04, charm[1] + 0.1, charm[2] - 0.26, charm[3], PAPER, { 0, 0, if index == 1 then -20 else -28 })
	end
	-- A long black and white sword with its edge on fire.
	f:add("Weapon", "Grip", 0.18, 1.1, 0.22, x, 2.72, 0, RED_DARK)
	for step = 0, 3 do
		f:add("Weapon", "Wrap", 0.21, 0.07, 0.25, x, 3.1 - step * 0.24, 0, GOLD, { if step % 2 == 0 then 22 else -22, 0, 0 })
	end
	f:add("Weapon", "Pommel", 0.26, 0.18, 0.3, x, 3.32, 0, GOLD)
	f:add("Weapon", "Guard", 0.4, 0.14, 0.72, x, 2.12, 0, GOLD)
	f:add("Weapon", "GuardInner", 0.3, 0.2, 0.42, x, 2.02, 0, GOLD_DARK)
	local tipY, tipZ = curve(6, 0.82, 2.04, 0, -3, function(step, y, z, tilt, offset)
		f:add("Weapon", "Blade", 0.12, 0.86, 0.2, x, y, z, BLACK, { tilt, 0, 0 })
		local whiteY, whiteZ = offset(-0.11)
		f:add("Weapon", "White", 0.13, 0.86, 0.1, x, whiteY, whiteZ, PAPER, { tilt, 0, 0 })
		local edgeY, edgeZ = offset(-0.19)
		f:add("Weapon", if step == 1 then "Edge" else "BladeEdge", 0.08, 0.86, 0.09, x, edgeY, edgeZ, EMBER, { tilt, 0, 0 }, "neon")
		-- Tongues of flame that lick along the edge.
		if step > 0 then
			local flameY, flameZ = offset(-0.34)
			f:add("Weapon", "Flame", 0.1, 0.46, 0.18, x, flameY + 0.1, flameZ, if step % 2 == 0 then FLAME else EMBER, { tilt + 24, 0, 0 }, "neon")
		end
	end)
	f:add("Weapon", "Point", 0.1, 0.42, 0.18, x, tipY - 0.12, tipZ, PAPER, { 36, 0, 0 })
	-- Small flames that circle him, and drops of blood between them.
	f:joint("Orbit", "Chest", 0, 3.2, 0)
	for index = 0, 5 do
		local angle = index * pi / 3
		local even = index % 2 == 0
		local ox, oz = cos(angle) * 1.95, sin(angle) * 1.95
		if even then
			f:add("Orbit", "Fire", 0.3, 0.5, 0.3, ox, 3.0, oz, EMBER, { 0, 45, 0 }, "neon")
			f:add("Orbit", "FireTip", 0.18, 0.4, 0.18, ox, 3.4, oz, FLAME, { 0, 20, 14 }, "neon")
		else
			f:add("Orbit", "Blood", 0.16, 0.34, 0.16, ox, 2.2, oz, MARK, { 0, 45, 0 }, "neon")
		end
	end
	local circling = orbit(3)
	calm(f, { ArmR = { 16, 0, 26 }, ForeR = { 18, 0, 0 }, Weapon = { -20, 0, 14 }, ArmL = { 20, 0, -30 }, ForeL = { 48, 0, 12 } }, 10, circling)
	Moves.cross(f, nil, circling)
	table.insert(models, f:finish(7.6))
end

-- Ash: Wren's wolf. Charcoal fur in heavy layers, green spirit marks, and a harness in her colours. ----------------------
do
	local FUR, FUR_LIGHT, FUR_DARK, FUR_MID, MARK = hex("4d525e"), hex("a9adb8"), hex("2e313a"), hex("666c7a"), hex("7fe07a")
	local LEATHER, CREAM, RED, GREEN = hex("6a4a36"), hex("ece0c6"), hex("c8553a"), hex("4f8a56")
	local f = Character.new("Ash")
	f:joint("Body", "Root", 0, 1.7, 0.2)
	f:joint("Head", "Body", 0, 2.36, -0.72)
	f:joint("Jaw", "Head", 0, 2.24, -1.16)
	f:joint("Tail", "Body", 0, 2.0, 1.3)
	for tag, spot in { FR = { 0.34, -0.5 }, FL = { -0.34, -0.5 }, BR = { 0.36, 0.95 }, BL = { -0.36, 0.95 } } do
		f:joint("Leg" .. tag, "Body", spot[1], 1.5, spot[2])
		f:joint("Shin" .. tag, "Leg" .. tag, spot[1], 0.78, spot[2] + (if tag:sub(1, 1) == "B" then 0.12 else 0))
	end
	f:add("Body", "Belly", 0.86, 0.72, 1.7, 0, 1.6, 0.34, FUR)
	f:add("Body", "Back", 0.94, 0.4, 1.8, 0, 1.98, 0.36, FUR_DARK)
	f:add("Body", "Chest", 1.04, 1.06, 0.84, 0, 1.76, -0.4, FUR)
	f:add("Body", "ChestFur", 0.72, 0.8, 0.34, 0, 1.56, -0.86, FUR_LIGHT, { -14, 0, 0 })
	f:add("Body", "UnderFur", 0.6, 0.2, 1.4, 0, 1.24, 0.3, FUR_LIGHT)
	-- The mane: overlapping tufts that lean back.
	for row = 0, 2 do
		for index = -2, 2 do
			f:add("Body", "Mane", 0.34, 0.62, 0.26, index * 0.24, 2.34 - math.abs(index) * 0.2 - row * 0.05, -0.56 + row * 0.32, if (row + index) % 2 == 0 then FUR_DARK else FUR_MID, { -48, 0, index * -16 })
		end
	end
	for index = 0, 3 do
		f:add("Body", "Ridge", 0.26, 0.34, 0.4, 0, 2.22 - index * 0.03, 0.42 + index * 0.28, if index % 2 == 0 then FUR_MID else FUR_DARK, { -40, 0, 0 })
	end
	f:both("Body", "Body", "Mark", 0.05, 0.12, 0.7, 0.53, 1.86, -0.36, MARK, { 24, 0, 0 }, "neon")
	f:both("Body", "Body", "Mark", 0.05, 0.12, 0.5, 0.53, 1.62, -0.3, MARK, { 24, 0, 0 }, "neon")
	-- Wren's harness, with a red cloth and a wooden charm.
	f:add("Body", "Strap", 1.1, 0.16, 0.16, 0, 1.3, 0.12, LEATHER)
	f:both("Body", "Body", "StrapSide", 0.1, 0.9, 0.2, 0.52, 1.76, 0.12, LEATHER)
	f:add("Body", "Cloth", 1.08, 0.12, 0.7, 0, 2.2, 0.36, RED)
	f:both("Body", "Body", "ClothSide", 0.08, 0.5, 0.7, 0.52, 1.98, 0.36, RED, { 0, 0, 6 })
	f:both("Body", "Body", "ClothHem", 0.1, 0.1, 0.74, 0.55, 1.74, 0.36, CREAM)
	f:both("Body", "Body", "ClothDiamond", 0.11, 0.2, 0.2, 0.54, 1.98, 0.36, GREEN, { 45, 0, 0 })
	-- The head.
	f:add("Head", "Skull", 0.8, 0.66, 0.72, 0, 2.6, -0.98, FUR)
	f:add("Head", "Ruff", 1.06, 0.8, 0.34, 0, 2.44, -0.7, FUR_MID)
	f:both("Head", "Head", "Cheek", 0.3, 0.5, 0.44, 0.44, 2.42, -0.9, FUR_LIGHT, { 0, 0, 16 })
	f:add("Head", "Snout", 0.42, 0.3, 0.66, 0, 2.48, -1.6, FUR_LIGHT)
	f:add("Head", "Bridge", 0.28, 0.14, 0.74, 0, 2.66, -1.56, FUR, { -6, 0, 0 })
	f:add("Head", "Nose", 0.22, 0.16, 0.12, 0, 2.6, -1.95, INK)
	f:add("Head", "BrowMark", 0.1, 0.36, 0.05, 0, 2.8, -1.36, MARK, nil, "neon")
	f:both("Head", "Head", "Eye", 0.17, 0.09, 0.05, 0.23, 2.68, -1.35, MARK, { 0, 0, 20 }, "neon")
	f:both("Head", "Head", "Brow", 0.26, 0.09, 0.1, 0.23, 2.79, -1.35, FUR_DARK, { 0, 0, 20 })
	f:both("Head", "Head", "Ear", 0.26, 0.5, 0.16, 0.28, 3.08, -0.84, FUR_DARK, { 0, 0, -10 })
	f:both("Head", "Head", "EarInner", 0.14, 0.34, 0.06, 0.28, 3.04, -0.93, FUR_LIGHT, { 0, 0, -10 })
	f:both("Head", "Head", "EarTip", 0.13, 0.2, 0.12, 0.33, 3.38, -0.84, FUR_DARK, { 0, 0, -10 })
	f:both("Head", "Head", "Fang", 0.07, 0.2, 0.07, 0.15, 2.28, -1.84, WHITE)
	f:add("Jaw", "Jaw", 0.34, 0.12, 0.6, 0, 2.24, -1.5, FUR_LIGHT)
	f:add("Jaw", "Tongue", 0.18, 0.06, 0.5, 0, 2.32, -1.5, hex("c8606a"))
	f:both("Jaw", "Jaw", "LowerFang", 0.05, 0.12, 0.05, 0.12, 2.34, -1.74, WHITE)
	-- Legs in two pieces, with claws.
	for tag, spot in { FR = { 0.34, -0.5 }, FL = { -0.34, -0.5 }, BR = { 0.36, 0.95 }, BL = { -0.36, 0.95 } } do
		local back = tag:sub(1, 1) == "B"
		local x, z = spot[1], spot[2]
		f:add("Leg" .. tag, "Thigh", if back then 0.4 else 0.36, 0.86, if back then 0.62 else 0.44, x, 1.24, z, if back then FUR_DARK else FUR, { if back then -10 else 0, 0, 0 })
		f:add("Shin" .. tag, "Shin", 0.26, 0.7, 0.28, x, 0.46, z + (if back then 0.14 else 0.02), FUR_MID, { if back then 8 else 0, 0, 0 })
		f:add("Shin" .. tag, "Paw", 0.36, 0.2, 0.48, x, 0.11, z - 0.06, FUR_LIGHT)
		for claw = -1, 1 do
			f:add("Shin" .. tag, "Claw", 0.05, 0.08, 0.14, x + claw * 0.11, 0.07, z - 0.34, INK)
		end
	end
	for step = 0, 3 do
		f:add("Tail", "Tail", 0.34 + (if step == 1 or step == 2 then 0.12 else 0), 0.36 + (if step == 1 or step == 2 then 0.1 else 0), 0.5, 0, 1.94 - step * 0.12, 1.5 + step * 0.38, if step == 3 then FUR_LIGHT elseif step % 2 == 0 then FUR_DARK else FUR, { 18, 0, 0 })
	end

	f:record("Idle", 3, 12, function(t)
		local s = sin(t * 2 * pi)
		return {
			Body = { 0, 0, 0, 0, 0.03 * s, 0 }, Head = { 3 * s, 8 * sin(t * 2 * pi + 1), 0 }, Jaw = { -5 - 3 * s, 0, 0 }, Tail = { 4 * s, 16 * sin(t * 4 * pi), 0 },
			LegFR = {}, LegFL = {}, LegBR = {}, LegBL = {}, ShinFR = {}, ShinFL = {}, ShinBR = {}, ShinBL = {},
		}
	end)
	-- A bounding run: the front pair and the back pair swing against each other.
	local function run(t, reach)
		local a = t * 2 * pi
		local front, back = sin(a), sin(a + 2.6)
		return {
			Body = { 8 * sin(a + 1) * reach, 0, 0, 0, 0.16 * math.abs(cos(a)) * reach, 0 }, Head = { -7 * sin(a + 1) * reach, 0, 0 }, Jaw = { -10, 0, 0 }, Tail = { 18 + 8 * sin(a), 0, 0 },
			LegFR = { 44 * front * reach, 0, 0 }, LegFL = { 44 * sin(a - 0.5) * reach, 0, 0 }, LegBR = { 44 * back * reach, 0, 0 }, LegBL = { 44 * sin(a + 2.1) * reach, 0, 0 },
			ShinFR = { -46 * math.max(cos(a), 0) * reach, 0, 0 }, ShinFL = { -46 * math.max(cos(a - 0.5), 0) * reach, 0, 0 },
			ShinBR = { 34 * math.max(cos(a + 2.6), 0) * reach, 0, 0 }, ShinBL = { 34 * math.max(cos(a + 2.1), 0) * reach, 0, 0 },
		}
	end
	f:record("Walk", 0.7, 12, function(t)
		return run(t, 0.8)
	end)
	f:record("Leap", 0.5, 12, function(t)
		return run(t, 1.2)
	end)
	-- Rears back, then throws its weight forward: both paws and the jaws land together at two fifths.
	local ready = { Body = { -4, 0, 0, 0, -0.14, 0.3 }, Head = { 8, 0, 0 }, Jaw = { -14, 0, 0 }, Tail = { -10, 0, 0 }, LegFR = { 20, 0, 0 }, LegFL = { 20, 0, 0 }, LegBR = { 14, 0, 0 }, LegBL = { 14, 0, 0 }, ShinFR = { -20, 0, 0 }, ShinFL = { -20, 0, 0 }, ShinBR = { 20, 0, 0 }, ShinBL = { 20, 0, 0 } }
	local reared = with(ready, { Body = { 34, 0, 0, 0, 0.5, 0.2 }, Head = { 6, 0, 0 }, Jaw = { -36, 0, 0 }, Tail = { -40, 0, 0 }, LegFR = { 70, 0, 0 }, LegFL = { 56, 0, 0 }, LegBR = { -30, 0, 0 }, LegBL = { -30, 0, 0 }, ShinFR = { -70, 0, 0 }, ShinFL = { -60, 0, 0 } })
	local bitten = with(ready, { Body = { -14, 0, 0, 0, -0.1, -0.7 }, Head = { -16, 0, 0 }, Jaw = { 0, 0, 0 }, Tail = { 34, 0, 0 }, LegFR = { 46, 0, 0 }, LegFL = { 30, 0, 0 }, LegBR = { -28, 0, 0 }, LegBL = { -34, 0, 0 }, ShinFR = { -6, 0, 0 }, ShinFL = { -6, 0, 0 } })
	f:keys("Attack", 1, 20, ready, { { 0, ready }, { 0.22, reared }, { 0.4, bitten }, { 0.56, with(bitten, { Head = { -16, 0, 26 } }) }, { 0.7, with(bitten, { Head = { -16, 0, -20 } }) }, { 0.9, ready } })
	table.insert(models, f:finish(3.4))
end

fs.writeFile("assets/Ascended.rbxm", roblox.serializeModel(models))
print("wrote assets/Ascended.rbxm")
