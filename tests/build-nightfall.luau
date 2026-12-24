-- Builds two Legendary companions out of smooth blocks and saves them to assets/Nightfall.rbxm.
-- Run from the project folder:  lune run tests/build-nightfall.luau
-- "Edge" leaves the trail of a melee swing. "Muzzle" is where a shot leaves from.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Character = require("./character")
local Figure = require("./figure")
local Moves = require("./moves")

local hex = Character.hex
local sin, pi = math.sin, math.pi
local INK = hex("1d1820")
local figure, face, calm, with = Figure.new, Figure.face, Figure.calm, Figure.with
local models = {}

-- Hadrik: a wolf man, once a quiet gentleman. Violet-grey fur, rolled shirt sleeves, a torn storm coat and claws of light.
do
	local FUR, FUR_LIGHT, FUR_DARK, PALE = hex("574c70"), hex("8a7ca8"), hex("362f48"), hex("b4a8cc")
	local SHIRT, SHIRT_SHADE, COAT, COAT_LIGHT, COAT_DARK = hex("ece9f1"), hex("c4bfd0"), hex("4b4956"), hex("65626f"), hex("35333f")
	local INDIGO, TIE, TROUSERS, LEATHER = hex("5a4be0"), hex("5a2468"), hex("2f2833"), hex("231f27")
	local STEEL, STEEL_DARK, CLAW, CLAW_LIGHT, BONE = hex("a7a5b4"), hex("615f70"), hex("b36bff"), hex("e4ccff"), hex("efe8d8")
	local f = figure("Hadrik", {
		legs = TROUSERS, boots = LEATHER, metal = STEEL_DARK, body = SHIRT, waist = SHIRT_SHADE, sleeve = SHIRT, fore = FUR, hand = FUR_DARK, skin = FUR, shade = FUR_DARK,
	}, 1.2)
	local x = f.arm
	f:joint("Tail1", "Body", 0, 2.9, 0.4)
	f:joint("Tail2", "Tail1", 0, 2.2, 1.0)
	-- A long muzzle with a scarred nose. Tired, narrow eyes under a heavy brow.
	face(f, {
		skin = FUR, shade = FUR_DARK, iris = hex("c78bff"), brow = FUR_DARK, eye = { 0.3, 0.17, 0.36, 0.12, 14 }, lid = 0.24, lidColor = FUR_DARK, lash = "thin", pupil = "slit",
		brows = { 0.46, 0.13, 20, 0.04 }, nose = "small", mouth = "line", mouthWidth = 0.17, lip = INK, chin = { 0.9, 0.14 },
	})
	f:add("Head", "Muzzle1", 0.72, 0.5, 0.5, 0, 5.0, -0.72, FUR_LIGHT)
	f:add("Head", "Muzzle2", 0.56, 0.38, 0.5, 0, 5.0, -1.06, FUR_LIGHT)
	f:add("Head", "Bridge", 0.34, 0.2, 0.9, 0, 5.24, -0.84, FUR, { -14, 0, 0 })
	f:add("Head", "Jaw", 0.48, 0.16, 0.86, 0, 4.7, -0.78, FUR_DARK, { 5, 0, 0 })
	f:add("Head", "Lip", 0.6, 0.05, 0.84, 0, 4.79, -0.9, INK)
	f:add("Head", "NoseTip", 0.3, 0.2, 0.16, 0, 5.14, -1.3, INK)
	f:both("Head", "Head", "Fang", 0.08, 0.2, 0.08, 0.2, 4.72, -1.2, BONE)
	f:both("Head", "Head", "Cheek", 0.3, 0.62, 0.5, 0.66, 4.92, -0.3, FUR_LIGHT, { 0, 0, 16 })
	f:both("Head", "Head", "CheekTuft", 0.24, 0.5, 0.36, 0.82, 4.66, -0.16, FUR, { 0, 0, 34 })
	-- Three pale scars over one eye.
	for index = 0, 2 do
		f:add("Head", "Scar", 0.045, 0.5 - index * 0.08, 0.04, -0.22 - index * 0.13, 5.4 - index * 0.03, -0.64, PALE, { 0, 0, -20 })
	end
	-- Tall ears. One is torn, the other wears steel rings.
	for _, side in { 1, -1 } do
		f:add("Head", "Ear", 0.42, 0.56, 0.24, side * 0.46, 6.18, 0.06, FUR, { 6, 0, side * -10 })
		f:add("Head", "EarInner", 0.24, 0.5, 0.06, side * 0.46, 6.2, -0.08, hex("9a5cc4"), { 6, 0, side * -10 })
		f:add("Head", "Ear", 0.32, 0.5, 0.2, side * 0.56, 6.62, 0.1, FUR, { 6, 0, side * -14 })
	end
	f:add("Head", "EarTip", 0.2, 0.56, 0.16, 0.68, 7.06, 0.16, FUR_DARK, { 8, 0, -16 })
	f:add("Head", "EarTorn", 0.12, 0.28, 0.14, -0.56, 6.96, 0.14, FUR_DARK, { 8, 0, 30 })
	for step = 0, 1 do
		f:add("Head", "EarRing", 0.07, 0.2, 0.28, 0.72, 6.3 + step * 0.24, 0.04, STEEL, { 0, 0, -12 })
	end
	-- A wild mane that runs down the neck.
	f:add("Head", "ManeTop", 1.24, 0.34, 1.2, 0, 5.92, 0.1, FUR)
	f:add("Head", "ManeBack", 1.42, 1.3, 0.5, 0, 5.3, 0.62, FUR_DARK)
	for index, tuft in { { -0.42, 5.96, -0.5, 0.36, 0.5, -30 }, { -0.1, 6.08, -0.52, 0.36, 0.52, -10 }, { 0.24, 6.04, -0.5, 0.34, 0.5, 18 }, { 0.0, 6.24, -0.1, 0.5, 0.46, 6 }, { -0.16, 6.2, 0.36, 0.5, 0.5, -12 }, { 0.2, 6.1, 0.62, 0.5, 0.5, 14 } } do
		f:add("Head", "Tuft", tuft[4], tuft[5], 0.34, tuft[1], tuft[2], tuft[3], if index % 2 == 0 then FUR_LIGHT else FUR, { -24, 0, tuft[6] })
	end
	for _, strand in { { 0, 0.9, 1.3, 0, FUR }, { -0.56, 0.5, 1.1, -16, FUR_LIGHT }, { 0.56, 0.5, 1.1, 16, FUR_LIGHT } } do
		f:add("Hair1", "Mane", strand[2], strand[3], 0.44, strand[1], 4.9, 0.86, strand[5], { -16, 0, strand[4] })
	end
	f:both("Hair2", "Hair2", "Mane", 0.44, 0.9, 0.34, 0.26, 3.9, 1.06, FUR_DARK, { -14, 0, 8 })
	-- White shirt, open at the neck, with a loose tie and a chest of pale fur.
	f:add("Chest", "ChestFur", 0.5, 0.5, 0.12, 0, 4.4, -0.48, PALE, { 0, 0, 45 })
	f:both("Chest", "Chest", "ShirtCollar", 0.42, 0.24, 0.16, 0.34, 4.56, -0.5, SHIRT, { 0, 0, -30 })
	f:add("Chest", "TieKnot", 0.26, 0.2, 0.14, 0.03, 4.16, -0.58, TIE)
	f:add("Chest", "Tie", 0.24, 0.72, 0.08, 0.09, 3.74, -0.56, TIE, { 0, 0, 8 })
	f:add("Chest", "TieTip", 0.18, 0.18, 0.07, 0.14, 3.38, -0.54, TIE, { 0, 0, 53 })
	f:add("Chest", "TieMark", 0.25, 0.07, 0.09, 0.07, 3.86, -0.565, CLAW, { 0, 0, 34 })
	-- A belt of old trophies across the chest.
	f:add("Chest", "Strap", 0.16, 1.7, 0.08, -0.2, 3.94, -0.53, LEATHER, { 0, 0, 40 })
	for step = 0, 2 do
		f:add("Chest", "Trophy", 0.09, 0.28, 0.08, -0.48 + step * 0.26, 4.14 - step * 0.3, -0.6, BONE, { 0, 0, 12 })
	end
	-- The storm coat: heavy shoulders, torn off at the sleeves, long ragged tails.
	f:both("Chest", "Chest", "CoatFront", 0.44, 1.34, 0.18, 0.66, 3.9, -0.46, COAT, { 0, 0, -5 })
	f:both("Chest", "Chest", "CoatLapel", 0.24, 0.8, 0.1, 0.46, 4.2, -0.57, COAT_LIGHT, { 0, 0, -14 })
	f:both("Chest", "Chest", "CoatTrim", 0.07, 1.34, 0.2, 0.46, 3.8, -0.47, INDIGO, { 0, 0, -5 })
	f:both("Chest", "Chest", "CoatSide", 0.2, 1.3, 1.0, 0.82, 3.86, 0.02, COAT)
	f:both("Chest", "Chest", "Shoulder", 0.86, 0.34, 1.06, 1.02, 4.5, 0, COAT_LIGHT, { 0, 0, -14 })
	f:both("Chest", "Chest", "ShoulderBand", 0.2, 0.37, 1.09, 1.12, 4.49, 0, INDIGO, { 0, 0, -14 })
	f:both("ArmR", "ArmL", "TornSleeve", 0.72, 0.5, 0.74, x + 0.02, 4.1, 0, COAT)
	for _, rag in { { 0.2, 0.34, -0.24, 10 }, { 0.22, 0.44, 0.04, -8 }, { 0.2, 0.3, 0.28, 12 } } do
		f:both("ArmR", "ArmL", "Rag", 0.1, rag[2], rag[1], x + 0.33, 3.78, rag[3], COAT_DARK, { rag[4], 0, 0 })
	end
	f:both("ArmR", "ArmL", "RolledCuff", 0.62, 0.22, 0.64, x, 3.56, 0, SHIRT_SHADE)
	f:add("Chest", "CoatCollar", 1.3, 0.42, 0.3, 0, 4.72, 0.48, COAT_LIGHT, { -12, 0, 0 })
	f:both("Chest", "Chest", "Ruff", 0.5, 0.4, 0.6, 0.52, 4.72, 0.06, FUR_LIGHT, { 0, 0, -26 })
	f:add("Cape1", "CoatBack", 1.66, 1.5, 0.16, 0, 3.62, 0.6, COAT, { -5, 0, 0 })
	f:add("Cape1", "Vent", 0.1, 1.3, 0.18, 0, 3.5, 0.62, INDIGO, { -5, 0, 0 })
	f:both("Cape2", "Cape2", "CoatTail", 0.76, 1.9, 0.14, 0.44, 2.04, 0.8, COAT, { -6, 0, 5 })
	f:both("Cape2", "Cape2", "TailTrim", 0.07, 1.9, 0.17, 0.12, 2.04, 0.8, INDIGO, { -6, 0, 5 })
	for _, rag in { { 0.2, 0.3, 0.5, 4 }, { 0.5, 0.26, 0.7, -8 }, { 0.8, 0.24, 0.4, 12 } } do
		f:both("Cape2", "Cape2", "TailRag", rag[2], rag[3], 0.12, rag[1], 1.0, 0.92, COAT_DARK, { -6, 0, rag[4] })
	end
	f:both("Body", "Body", "CoatHip", 0.16, 1.3, 0.9, 0.86, 2.5, 0.1, COAT, { 0, 0, 9 })
	-- Belts and trousers with worn knees.
	f:add("Body", "Belt", 1.44, 0.2, 0.98, 0, 3.14, 0, LEATHER)
	f:add("Body", "Belt2", 1.46, 0.13, 1.0, 0, 2.92, 0, STEEL_DARK, { 0, 0, -9 })
	f:add("Body", "Buckle", 0.36, 0.3, 0.1, 0, 3.14, -0.52, STEEL)
	f:both("ShinR", "ShinL", "Knee", 0.6, 0.3, 0.2, f.leg, 1.62, -0.32, COAT_DARK)
	f:both("ShinR", "ShinL", "BootTop", 0.8, 0.24, 0.84, f.leg, 1.38, 0, FUR_DARK)
	f:both("ShinR", "ShinL", "BootBand", 0.78, 0.12, 0.82, f.leg, 0.72, 0, STEEL_DARK)
	-- A heavy tail.
	f:add("Tail1", "Tail", 0.4, 0.9, 0.44, 0, 2.6, 0.78, FUR, { -44, 0, 0 })
	f:add("Tail2", "Tail", 0.54, 1.1, 0.54, 0, 1.86, 1.32, FUR, { -26, 0, 0 })
	f:add("Tail2", "TailTip", 0.36, 0.7, 0.36, 0, 1.18, 1.6, PALE, { -16, 0, 0 })
	-- Forearms: tufts at the elbow, steel bracers, and claws of light over his own.
	f:both("ForeR", "ForeL", "ElbowTuft", 0.3, 0.6, 0.3, x, 3.4, 0.34, FUR_LIGHT, { 28, 0, 0 })
	f:both("ForeR", "ForeL", "Bracer", 0.6, 0.4, 0.62, x, 3.06, 0, STEEL_DARK)
	f:both("ForeR", "ForeL", "BracerBand", 0.64, 0.09, 0.66, x, 3.22, 0, INDIGO)
	f:both("ForeR", "ForeL", "Knuckles", 0.52, 0.2, 0.56, x, 2.62, 0, STEEL)
	for joint, side in { Weapon = 1, ForeL = -1 } do
		for claw = -1, 1 do
			local z = claw * 0.19
			f:add(joint, "ClawRoot", 0.14, 0.3, 0.14, side * x, 2.42, z, STEEL)
			f:add(joint, if claw == 0 and side == 1 then "Edge" else "Claw", 0.1, 0.8, 0.13, side * x, 1.94, z * 1.25, CLAW, { claw * -7, 0, side * -6 }, "neon")
			f:add(joint, "ClawTip", 0.07, 0.42, 0.08, side * (x + 0.02) - side * 0.08, 1.4, z * 1.6, CLAW_LIGHT, { claw * -12, 0, side * -14 }, "neon")
		end
	end

	-- He stands low with both hands open, and his tail sways.
	local function sway(t)
		local s = sin(t * 2 * pi)
		return { Tail1 = { 6, 0, 8 * s }, Tail2 = { 4, 0, 14 * sin(t * 2 * pi - 0.8) } }
	end
	calm(f, { ArmR = { 10, 0, 20 }, ForeR = { 30, 0, -8 }, Weapon = { 4, 0, 0 }, ArmL = { 10, 0, -20 }, ForeL = { 30, 0, 8 } }, 8, sway)
	-- A rake from high on the right, then one from high on the left.
	local readyRight = { ArmR = { 150, 0, 34 }, ForeR = { 44, 0, 0 }, Weapon = {}, ArmL = { 30, 0, -34 }, ForeL = { 70, 0, 0 }, Body = { 0, -22, 0, 0, -0.12, 0.1 }, Chest = { 6, -34, 0 }, Head = { 0, 50, 0 } }
	local rakeRight = { ArmR = { 44, 0, -44 }, ForeR = { 14, 0, -8 }, Weapon = {}, ArmL = { -20, 0, -46 }, ForeL = { 60, 0, 0 }, Body = { -18, 24, 0, 0, -0.34, -0.35 }, Chest = { -16, 36, 0 }, Head = { 26, -54, 0 }, Cape1 = { -34, 0, 18 }, Cape2 = { -20, 0, 14 }, Hair1 = { -20, 0, 12 }, Hair2 = { -10, 0, 10 } }
	local function mirrored(pose)
		local result = {}
		local other = { ArmR = "ArmL", ArmL = "ArmR", ForeR = "ForeL", ForeL = "ForeR" }
		for joint, v in pose do
			result[other[joint] or joint] = { v[1] or 0, -(v[2] or 0), -(v[3] or 0), v[4], v[5], v[6] }
		end
		return result
	end
	local readyLeft, rakeLeft = mirrored(readyRight), mirrored(rakeRight)
	f:keys("Leap", 1, 2, with(Figure.AIR, { ArmR = { 150, 0, 30 }, ForeR = { 40, 0, 0 }, Weapon = {}, ArmL = { 150, 0, -30 }, ForeL = { 40, 0, 0 } }), { { 0, {} }, { 0.5, { Cape2 = { -30, 0, 0 } } } }, sway)
	f:keys("Attack", 1, 24, Figure.PLANTED, { { 0, readyRight }, { 0.12, rakeRight }, { 0.24, rakeRight }, { 0.38, readyLeft }, { 0.42, readyLeft }, { 0.54, rakeLeft }, { 0.68, rakeLeft }, { 0.9, readyRight } }, sway)
	table.insert(models, f:finish(7.7))
end

-- Sidonie: a puppeteer who left the stage for quieter work. Wine-red hair, a white blouse, two small machine guns, and a sword
-- that hangs beside her on strings of light. ------------------------------------------------------------------------------
do
	local HAIR, HAIR_LIGHT, HAIR_DARK, STREAK = hex("8a1d4c"), hex("bf3a70"), hex("5c1236"), hex("ff8cbc")
	local BLOUSE, BLOUSE_SHADE, BLACK, BLACK_LIGHT, PLUM = hex("f4eef3"), hex("d3c6d4"), hex("211c27"), hex("3b3344"), hex("33233f")
	local LINING, GOLD, THREAD, THREAD_LIGHT = hex("e0906e"), hex("d8a94c"), hex("ff78be"), hex("ffd0e8")
	local STEEL, STEEL_DARK, WOOD, TIGHTS = hex("c4c4d2"), hex("565366"), hex("6b4030"), hex("2c2433")
	local SKIN = hex("f6d6ca")
	local f = figure("Sidonie", {
		legs = BLACK, boots = BLACK_LIGHT, metal = GOLD, body = BLOUSE, waist = BLACK, sleeve = BLOUSE, hand = BLACK, skin = SKIN, shade = hex("dcaea2"),
	}, 0.95)
	local x = f.arm
	-- Half-closed violet eyes and a knowing smile.
	face(f, {
		skin = SKIN, shade = hex("e6bcb0"), iris = hex("b04ad8"), brow = HAIR_DARK, eye = { 0.33, 0.28, 0.3, 0, 7 }, lid = 0.3, lidColor = hex("c9788c"), lash = "wing",
		brows = { 0.3, 0.045, 7, 0.07 }, nose = "small", mouth = "lips", mouthWidth = 0.21, lip = hex("a82848"), lipLight = hex("d8486a"), chin = { 0.46, 0.11 },
	})
	-- Hair: a full, rounded crown, swept back over the ears.
	f:add("Head", "HairCap", 1.4, 0.5, 1.32, 0, 5.86, 0.08, HAIR)
	f:add("Head", "HairTop", 1.12, 0.2, 1.04, 0, 6.18, 0.12, HAIR)
	f:both("Head", "Head", "HairCurve", 0.26, 0.26, 1.16, 0.56, 6.06, 0.1, HAIR, { 0, 0, 45 })
	f:add("Head", "HairBack", 1.36, 0.94, 0.42, 0, 5.5, 0.62, HAIR)
	f:add("Head", "HairNape", 1.02, 0.5, 0.34, 0, 4.9, 0.56, HAIR_DARK)
	f:both("Head", "Head", "HairSide", 0.18, 0.86, 1.0, 0.68, 5.5, 0.12, HAIR)
	f:both("Head", "Head", "HairSideLow", 0.16, 0.5, 0.56, 0.67, 4.92, 0.34, HAIR, { -14, 0, 0 })
	for _, side in { 1, -1 } do -- strands gathered towards the tie
		f:add("Head", "Swept", 0.16, 0.74, 0.08, side * 0.42, 5.52, 0.84, HAIR_LIGHT, { 0, 0, side * -52 })
		f:add("Head", "SweptLow", 0.14, 0.56, 0.08, side * 0.3, 5.06, 0.76, HAIR, { 0, 0, side * 46 })
	end
	-- Bangs parted off the middle, with loose strands between the eyes.
	for _, tuft in {
		{ 0.3, 5.76, 0.44, 0.46, 30, HAIR }, { 0.53, 5.62, 0.26, 0.7, 14, HAIR_LIGHT }, { -0.2, 5.78, 0.42, 0.44, -26, HAIR },
		{ -0.44, 5.68, 0.3, 0.56, -20, HAIR_LIGHT }, { -0.57, 5.54, 0.2, 0.74, -8, HAIR }, { 0.07, 5.6, 0.15, 0.56, 7, HAIR_DARK }, { -0.05, 5.66, 0.12, 0.44, -9, HAIR_LIGHT },
	} do
		f:add("Head", "Tuft", tuft[3], tuft[4], 0.2, tuft[1], tuft[2], -0.6 - tuft[4] * 0.05, tuft[6], { 0, 0, tuft[5] })
	end
	-- A long lock down each side of her face, one of them with a pink streak.
	for _, side in { 1, -1 } do
		f:add("Head", "Lock", 0.2, 1.24, 0.34, side * 0.66, 5.18, -0.46, HAIR, { 0, 0, side * 3 })
		f:add("Head", "LockLow", 0.16, 0.72, 0.22, side * 0.67, 4.28, -0.52, HAIR_LIGHT, { 0, 0, side * -4 })
		f:add("Head", "LockTip", 0.1, 0.32, 0.14, side * 0.62, 3.84, -0.53, HAIR, { 0, 0, side * -14 })
	end
	f:add("Head", "Streak", 0.08, 1.3, 0.05, -0.68, 4.84, -0.64, STREAK, { 0, 0, -1 })
	-- A ponytail tied with thread. It leaves her head, falls and curls in at the end.
	f:add("Hair1", "TailRoot", 0.4, 0.4, 0.34, 0, 5.3, 0.92, HAIR_DARK)
	f:add("Hair1", "TailTie", 0.44, 0.14, 0.4, 0, 5.28, 1.06, THREAD, { -52, 0, 0 }, "neon")
	f:add("Hair1", "TailTop", 0.46, 0.6, 0.42, 0, 5.12, 1.26, HAIR, { -48, 0, 0 })
	f:add("Hair1", "TailUpper", 0.54, 0.76, 0.46, 0, 4.62, 1.46, HAIR, { -10, 0, 0 })
	f:both("Hair1", "Hair1", "TailStrand", 0.14, 0.8, 0.3, 0.27, 4.6, 1.48, HAIR_LIGHT, { -12, 0, 8 })
	f:add("Hair2", "TailLower", 0.46, 0.8, 0.4, 0, 3.98, 1.5, HAIR, { 6, 0, 0 })
	f:add("Hair2", "TailWisp", 0.14, 0.72, 0.18, 0.27, 3.84, 1.52, HAIR_LIGHT, { 4, 0, 14 })
	f:add("Hair2", "TailWisp", 0.13, 0.6, 0.18, -0.26, 3.94, 1.52, HAIR_DARK, { 4, 0, -14 })
	f:add("Hair2", "TailEnd", 0.32, 0.56, 0.28, 0.02, 3.46, 1.4, HAIR_LIGHT, { 20, 0, 4 })
	f:add("Hair2", "TailTip", 0.17, 0.4, 0.16, 0.05, 3.12, 1.24, HAIR, { 36, 0, 8 })
	-- Round sunglasses with wine-red lenses, pushed up into her hair: they lean back, and the arms run down to her ears.
	for _, side in { 1, -1 } do
		for turn = 0, 3 do -- four bars across each other make a round lens in a gold rim
			f:add("Head", "Rim", 0.54, 0.224, 0.08, side * 0.33, 6.06, -0.74, GOLD, { 26, 0, turn * 45 })
			f:add("Head", "Lens", 0.45, 0.186, 0.12, side * 0.33, 6.06, -0.745, hex("4a1030"), { 26, 0, turn * 45 })
		end
		f:add("Head", "LensGlint", 0.05, 0.2, 0.14, side * 0.33 - 0.09, 6.1, -0.735, hex("ff9cc4"), { 26, 0, -35 })
		f:add("Head", "BrowBar", 0.36, 0.08, 0.1, side * 0.35, 6.3, -0.63, GOLD, { 26, 0, 0 })
		f:add("Head", "Temple", 0.06, 0.08, 1.16, side * 0.74, 6.04, -0.12, GOLD, { 20, 0, 0 })
	end
	f:add("Head", "Bridge", 0.2, 0.07, 0.09, 0, 6.18, -0.7, GOLD, { 26, 0, 0 })
	f:both("Head", "Head", "Earring", 0.1, 0.1, 0.1, 0.68, 4.86, -0.3, hex("fbf5f0"), nil, "ball")
	-- A blouse with full sleeves under a laced black corset.
	f:both("Chest", "Chest", "Collar", 0.36, 0.2, 0.14, 0.2, 4.52, -0.42, BLOUSE, { 0, 0, -24 })
	f:add("Chest", "Bust", 1.0, 0.44, 0.24, 0, 4.12, -0.4, BLOUSE)
	f:add("Chest", "Ribbon", 0.22, 0.2, 0.12, 0, 4.42, -0.5, BLACK)
	f:both("Chest", "Chest", "RibbonTail", 0.13, 0.6, 0.06, 0.09, 4.1, -0.54, BLACK, { 0, 0, 7 })
	f:add("Chest", "Corset", 1.04, 0.78, 0.74, 0, 3.54, 0, BLACK)
	f:add("Chest", "CorsetTop", 1.08, 0.08, 0.78, 0, 3.92, 0, GOLD)
	for step = 0, 3 do
		f:add("Chest", "Lace", 0.3, 0.045, 0.05, 0, 3.8 - step * 0.16, -0.39, THREAD, { 0, 0, if step % 2 == 0 then 18 else -18 })
	end
	f:both("ArmR", "ArmL", "Puff", 0.58, 0.8, 0.62, x + 0.02, 3.96, 0, BLOUSE)
	f:both("ForeR", "ForeL", "Puff", 0.64, 0.46, 0.68, x + 0.02, 3.4, 0.02, BLOUSE)
	f:both("ForeR", "ForeL", "PuffShade", 0.56, 0.12, 0.6, x + 0.01, 3.14, 0.01, BLOUSE_SHADE)
	f:both("ForeR", "ForeL", "GloveTop", 0.48, 0.26, 0.5, x, 2.98, 0, BLACK)
	f:both("ForeR", "ForeL", "GloveThread", 0.5, 0.05, 0.52, x, 2.96, 0, THREAD, nil, "neon")
	-- A short cape over one shoulder, and long tails lined in apricot.
	f:add("Chest", "CapeShoulder", 0.8, 0.24, 0.98, -0.72, 4.52, 0.04, PLUM, { 0, 0, 14 })
	f:add("Chest", "CapeSide", 0.12, 1.2, 0.96, -1.18, 3.98, 0.1, PLUM, { 0, 0, -5 })
	f:add("Chest", "CapeHem", 0.15, 0.09, 1.0, -1.23, 3.4, 0.1, GOLD, { 0, 0, -5 })
	f:add("Chest", "CapeClasp", 0.2, 0.2, 0.1, -0.42, 4.48, -0.48, GOLD, { 0, 0, 45 })
	f:add("Cape1", "CapeBack", 1.3, 1.5, 0.12, -0.14, 3.7, 0.54, PLUM, { -5, 0, 0 })
	for _, side in { 1, -1 } do
		f:add("Cape2", "Tail", 0.56, 2.1, 0.1, side * 0.4, 1.98, 0.76, PLUM, { -8, 0, side * 9 })
		f:add("Cape2", "TailLining", 0.5, 2.04, 0.06, side * 0.4, 2.0, 0.68, LINING, { -8, 0, side * 9 })
		f:add("Cape2", "TailHem", 0.6, 0.09, 0.14, side * 0.56, 0.96, 0.9, GOLD, { -8, 0, side * 9 })
	end
	f:add("Body", "Belt", 1.16, 0.16, 0.82, 0, 3.12, 0, BLACK_LIGHT)
	f:add("Body", "Buckle", 0.26, 0.24, 0.1, 0, 3.12, -0.43, GOLD)
	-- Spools of thread on the hip, tights, a thigh strap and heeled boots.
	for index = 0, 1 do
		f:add("Body", "Spool", 0.2, 0.26, 0.26, 0.62, 2.88, -0.18 + index * 0.34, if index == 0 then THREAD else THREAD_LIGHT)
		f:add("Body", "SpoolEnd", 0.26, 0.06, 0.3, 0.62, 2.72, -0.18 + index * 0.34, GOLD)
	end
	f:both("LegR", "LegL", "Tights", 0.58, 0.72, 0.62, f.leg, 1.9, 0, TIGHTS)
	f:add("LegR", "ThighStrap", 0.62, 0.12, 0.66, f.leg, 2.1, 0, THREAD)
	f:add("LegR", "Clips", 0.14, 0.34, 0.4, f.leg + 0.34, 2.06, 0, STEEL_DARK)
	f:both("ShinR", "ShinL", "BootTop", 0.66, 0.1, 0.7, f.leg, 1.58, 0, GOLD)
	f:both("ShinR", "ShinL", "BootLace", 0.2, 0.9, 0.06, f.leg, 1.0, -0.32, BLACK)
	f:both("ShinR", "ShinL", "Heel", 0.24, 0.3, 0.2, f.leg, 0.14, 0.32, GOLD)
	-- Two small machine guns: a square body, a long magazine and a short barrel.
	for joint, gx in { Weapon = x, ForeL = -x } do
		f:add(joint, "Grip", 0.18, 0.28, 0.5, gx, 2.6, 0.08, INK, { 10, 0, 0 })
		f:add(joint, "Receiver", 0.28, 1.16, 0.36, gx, 2.2, -0.28, BLACK_LIGHT)
		f:add(joint, "TopRail", 0.14, 1.06, 0.09, gx, 2.18, -0.49, STEEL_DARK)
		f:add(joint, "Magazine", 0.17, 0.26, 0.96, gx, 2.42, 0.42, STEEL_DARK, { 6, 0, 0 })
		f:add(joint, "MagazineEnd", 0.2, 0.3, 0.1, gx, 2.46, 0.88, GOLD, { 6, 0, 0 })
		f:add(joint, "Bolt", 0.34, 0.12, 0.12, gx, 2.4, -0.38, GOLD)
		f:add(joint, "Stripe", 0.3, 0.6, 0.06, gx, 2.1, -0.24, THREAD, nil, "neon")
		f:add(joint, "Barrel", 0.16, 0.4, 0.16, gx, 1.46, -0.3, STEEL)
		f:add(joint, if joint == "Weapon" then "Muzzle" else "MuzzleL", 0.22, 0.14, 0.22, gx, 1.24, -0.3, INK)
	end
	-- The sword: it hangs from a puppet's cross on strings of light.
	f:joint("Sword", "Chest", -1.75, 4.6, 0.5)
	local sx, sz = -1.75, 0.5
	f:add("Sword", "Cross", 1.1, 0.12, 0.14, sx, 6.5, sz, WOOD)
	f:add("Sword", "Cross", 0.14, 0.12, 0.8, sx, 6.52, sz, WOOD)
	for _, side in { 1, -1 } do
		f:add("Sword", "CrossTip", 0.1, 0.17, 0.19, sx + side * 0.55, 6.5, sz, GOLD)
		f:add("Sword", "String", 0.035, 1.72, 0.035, sx + side * 0.46, 5.6, sz, THREAD, { 0, 0, side * -3 }, "neon")
	end
	f:add("Sword", "String", 0.035, 1.3, 0.035, sx, 5.84, sz, THREAD, nil, "neon")
	f:add("Sword", "Pommel", 0.2, 0.18, 0.2, sx, 5.2, sz, GOLD)
	f:add("Sword", "Handle", 0.14, 0.52, 0.16, sx, 4.92, sz, PLUM)
	f:add("Sword", "Guard", 1.0, 0.13, 0.24, sx, 4.66, sz, GOLD)
	f:add("Sword", "GuardGem", 0.2, 0.2, 0.28, sx, 4.66, sz, THREAD, { 0, 0, 45 }, "neon")
	f:add("Sword", "Blade", 0.34, 2.5, 0.09, sx, 3.36, sz, STEEL)
	f:add("Sword", "BladeLine", 0.09, 2.2, 0.11, sx, 3.46, sz, THREAD_LIGHT, nil, "neon")
	f:add("Sword", "BladeTip", 0.24, 0.24, 0.085, sx, 2.12, sz, STEEL, { 0, 0, 45 })

	-- It sways on its strings, and jerks towards the enemy when she fires.
	local function hang(t)
		local s = sin(t * 2 * pi)
		return { Sword = { 3 * s, 14 * sin(t * 2 * pi - 0.6), 5 * s, 0, 0.12 * s, 0 } }
	end
	calm(f, { ArmR = { 16, 0, 24 }, ForeR = { 104, 0, 20 }, Weapon = { 28, 0, 0 }, ArmL = { 6, 0, -18 }, ForeL = { 24, 0, 4 } }, 14, hang)
	Moves.twin(f, function(t)
		local out = math.max(sin(math.min(t / 0.6, 1) * pi), 0)
		return { Sword = { 34 * out, 20 * out, 0, 0.1 * out, 0.4 * out, -0.7 * out } }
	end)
	table.insert(models, f:finish(7.2))
end

fs.writeFile("assets/Nightfall.rbxm", roblox.serializeModel(models))
print("wrote assets/Nightfall.rbxm with " .. #models .. " companions")
