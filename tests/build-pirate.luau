-- Builds the pirate gunner companion out of smooth blocks and saves it to assets/Pirate.rbxm.
-- Run from the project folder:  lune run tests/build-pirate.luau
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Character = require("./character")
local Figure = require("./figure")

local hex = Character.hex
local NAVY, NAVY_LIGHT, NAVY_DARK = hex("26345f"), hex("35497f"), hex("1a2342")
local GOLD, GOLD_DARK = hex("e6b84c"), hex("b5842f")
local SKIN, SKIN_SHADE = hex("f6cfb4"), hex("e3ab90")
local HAIR, HAIR_LIGHT, HAIR_DARK = hex("d9506e"), hex("f0809a"), hex("a83654")
local LEATHER, LEATHER_DARK = hex("7a4a2c"), hex("4e2f1e")
local CREAM, TEAL, TEAL_LIGHT = hex("f3e9d8"), hex("2a9d9a"), hex("63d6cf")
local STEEL, STEEL_DARK, INK = hex("aab4c4"), hex("5d6678"), hex("231a24")

local pirate = Character.new("Captain Marlowe")
local function joint(...)
	pirate:joint(...)
end
local function add(...)
	pirate:add(...)
end
local function both(...)
	pirate:both(...)
end

joint("Body", "Root", 0, 2.9, 0)
joint("Chest", "Body", 0, 3.35, 0)
joint("Head", "Chest", 0, 4.6, 0)
joint("Hair1", "Head", 0, 5.5, 0.62)
joint("Hair2", "Hair1", 0, 4.1, 0.85)
joint("Hair3", "Hair2", 0, 2.8, 0.95)
joint("ArmR", "Chest", 0.86, 4.3, 0)
joint("ForeR", "ArmR", 0.86, 3.5, 0)
joint("Gun", "ForeR", 0.86, 2.72, 0)
joint("ArmL", "Chest", -0.86, 4.3, 0)
joint("ForeL", "ArmL", -0.86, 3.5, 0)
joint("LegR", "Body", 0.36, 2.85, 0)
joint("ShinR", "LegR", 0.36, 1.5, 0)
joint("LegL", "Body", -0.36, 2.85, 0)
joint("ShinL", "LegL", -0.36, 1.5, 0)
joint("CoatR", "Body", 0.38, 3.0, 0.4)
joint("CoatL", "Body", -0.38, 3.0, 0.4)

-- Legs: a bare strip of thigh, then tall navy boots with gold cuffs.
both("LegR", "LegL", "Thigh", 0.56, 0.6, 0.58, 0.36, 2.55, 0, SKIN)
both("LegR", "LegL", "Stocking", 0.54, 0.8, 0.56, 0.36, 1.85, 0, INK)
both("LegR", "LegL", "Garter", 0.6, 0.1, 0.62, 0.36, 2.3, 0, GOLD_DARK)
both("ShinR", "ShinL", "Boot", 0.58, 1.3, 0.62, 0.36, 0.95, 0, NAVY)
both("ShinR", "ShinL", "Cuff", 0.76, 0.34, 0.8, 0.36, 1.6, 0, NAVY_LIGHT)
both("ShinR", "ShinL", "CuffTrim", 0.8, 0.09, 0.84, 0.36, 1.78, 0, GOLD)
both("ShinR", "ShinL", "Strap", 0.62, 0.1, 0.66, 0.36, 0.75, 0, LEATHER)
both("ShinR", "ShinL", "StrapBuckle", 0.16, 0.16, 0.06, 0.36, 0.75, -0.34, GOLD)
both("ShinR", "ShinL", "Foot", 0.58, 0.3, 0.95, 0.36, 0.23, -0.16, NAVY_DARK)
both("ShinR", "ShinL", "ToeCap", 0.6, 0.2, 0.2, 0.36, 0.2, -0.58, GOLD)
both("ShinR", "ShinL", "Heel", 0.4, 0.14, 0.3, 0.36, 0.07, 0.18, LEATHER_DARK)

-- Hips: skirt, two belts and a teal sash knotted at the side.
add("Body", "Skirt", 1.2, 0.5, 0.78, 0, 2.95, 0, NAVY)
add("Body", "SkirtTrim", 1.26, 0.09, 0.84, 0, 2.72, 0, GOLD)
add("Body", "Belt", 1.18, 0.16, 0.8, 0, 3.16, 0, LEATHER, { 0, 0, -4 })
add("Body", "LowBelt", 1.3, 0.13, 0.86, 0.02, 2.95, 0, LEATHER_DARK, { 0, 0, 9 })
add("Body", "Buckle", 0.32, 0.3, 0.08, 0, 3.16, -0.42, GOLD)
add("Body", "BuckleHole", 0.16, 0.14, 0.04, 0, 3.16, -0.46, LEATHER_DARK)
add("Body", "Pouch", 0.32, 0.36, 0.24, -0.62, 2.86, -0.2, LEATHER)
add("Body", "PouchFlap", 0.35, 0.14, 0.27, -0.62, 3.0, -0.2, LEATHER_DARK)
add("Body", "Sash", 0.24, 0.85, 0.12, 0.62, 2.62, -0.22, TEAL, { 0, 0, 7 })
add("Body", "SashEnd", 0.2, 0.62, 0.1, 0.8, 2.68, -0.12, TEAL_LIGHT, { 6, 0, 17 })
add("Body", "SashKnot", 0.26, 0.24, 0.26, 0.6, 3.08, -0.24, TEAL)

-- Coat tails hang from the hips on their own joints, so they swing.
both("CoatR", "CoatL", "Tail", 0.62, 1.6, 0.16, 0.44, 2.3, 0.5, NAVY, { -7, 0, 5 })
both("CoatR", "CoatL", "TailSide", 0.16, 1.4, 0.55, 0.76, 2.4, 0.26, NAVY, { -4, 0, 8 })
both("CoatR", "CoatL", "TailLining", 0.52, 1.5, 0.08, 0.42, 2.33, 0.41, TEAL, { -7, 0, 5 })
both("CoatR", "CoatL", "TailTrim", 0.68, 0.12, 0.2, 0.51, 1.52, 0.6, GOLD, { -7, 0, 5 })
both("CoatR", "CoatL", "TailEdge", 0.09, 1.56, 0.2, 0.13, 2.32, 0.5, GOLD, { -7, 0, 5 })

-- Upper body: laced waist, cream blouse and an open coat.
add("Chest", "Waist", 0.94, 0.62, 0.64, 0, 3.5, 0, LEATHER_DARK)
for step = 0, 2 do
	add("Chest", "Lace", 0.34, 0.06, 0.05, 0, 3.32 + step * 0.17, -0.34, GOLD)
end
add("Chest", "Bodice", 1.12, 0.52, 0.74, 0, 4.0, -0.02, NAVY)
add("Chest", "BodiceTrim", 1.0, 0.09, 0.1, 0, 4.27, -0.37, GOLD)
add("Chest", "Blouse", 1.0, 0.3, 0.6, 0, 4.36, -0.02, CREAM)
add("Chest", "Neck", 0.42, 0.34, 0.42, 0, 4.56, 0, SKIN_SHADE)
add("Chest", "CoatBack", 1.26, 1.2, 0.2, 0, 3.95, 0.36, NAVY)
both("Chest", "Chest", "Lapel", 0.24, 1.12, 0.14, 0.5, 3.94, -0.36, NAVY_LIGHT, { 0, 0, -7 })
both("Chest", "Chest", "LapelEdge", 0.06, 1.12, 0.16, 0.385, 3.94, -0.38, GOLD, { 0, 0, -7 })
both("Chest", "Chest", "CoatSide", 0.14, 1.12, 0.72, 0.62, 3.95, 0.02, NAVY)
both("Chest", "Chest", "Collar", 0.3, 0.36, 0.5, 0.42, 4.62, 0.16, NAVY_LIGHT, { 0, 0, -16 })
add("Chest", "CollarBack", 0.8, 0.4, 0.14, 0, 4.64, 0.4, NAVY_LIGHT)
add("Chest", "Cravat", 0.3, 0.3, 0.12, 0, 4.38, -0.36, CREAM)
add("Chest", "GemFrame", 0.24, 0.24, 0.08, 0, 4.2, -0.44, GOLD, { 0, 0, 45 })
add("Chest", "Gem", 0.15, 0.15, 0.08, 0, 4.2, -0.48, TEAL_LIGHT, { 0, 0, 45 }, "neon")
add("Chest", "Bandolier", 0.18, 1.35, 0.06, -0.02, 3.88, -0.46, LEATHER, { 0, 0, 38 })
for step = -1, 1 do
	add("Chest", "Shot", 0.09, 0.2, 0.08, -0.02 - step * 0.26, 3.88 + step * 0.33, -0.5, GOLD, { 0, 0, 38 })
end

-- Arms: puffed shoulders with gold plates, wide cuffs, dark gloves.
for _, side in { { "ArmR", "ForeR", 1 }, { "ArmL", "ForeL", -1 } } do
	local x = 0.86 * side[3]
	add(side[1], "Sleeve", 0.46, 0.86, 0.5, x, 3.92, 0, NAVY)
	add(side[1], "Epaulette", 0.62, 0.14, 0.64, x * 1.03, 4.42, 0, GOLD, { 0, 0, -8 * side[3] })
	add(side[1], "Fringe", 0.66, 0.1, 0.68, x * 1.04, 4.31, 0, GOLD_DARK, { 0, 0, -8 * side[3] })
	add(side[2], "Forearm", 0.42, 0.5, 0.44, x, 3.32, 0, NAVY)
	add(side[2], "SleeveCuff", 0.58, 0.3, 0.6, x, 3.1, 0, NAVY_LIGHT)
	add(side[2], "SleeveTrim", 0.61, 0.08, 0.63, x, 3.26, 0, GOLD)
	add(side[2], "Frill", 0.5, 0.08, 0.52, x, 2.93, 0, CREAM)
	add(side[2], "Glove", 0.38, 0.34, 0.4, x, 2.74, 0, LEATHER_DARK)
end

-- Head: one bright eye, an eyepatch, and hair that frames the face.
Figure.skull(pirate, SKIN)
Figure.jaw(pirate, SKIN, SKIN_SHADE, 0.6, 0.12, true)
add("Head", "EyeWhite", 0.3, 0.32, 0.04, 0.29, 5.2, -0.57, CREAM)
add("Head", "Iris", 0.2, 0.28, 0.04, 0.27, 5.2, -0.585, TEAL)
add("Head", "Pupil", 0.1, 0.17, 0.04, 0.27, 5.19, -0.6, INK)
add("Head", "Glint", 0.07, 0.08, 0.04, 0.31, 5.27, -0.615, hex("ffffff"))
add("Head", "Lash", 0.37, 0.07, 0.05, 0.3, 5.38, -0.59, INK, { 0, 0, 8 })
add("Head", "LashTip", 0.1, 0.06, 0.05, 0.48, 5.35, -0.58, INK, { 0, 0, 40 })
add("Head", "Brow", 0.34, 0.06, 0.05, 0.29, 5.51, -0.58, HAIR_DARK, { 0, 0, 14 })
add("Head", "Patch", 0.42, 0.38, 0.06, -0.29, 5.2, -0.58, INK)
add("Head", "PatchTrim", 0.46, 0.06, 0.07, -0.29, 5.38, -0.58, GOLD_DARK)
add("Head", "PatchStrap", 1.3, 0.08, 0.06, 0, 5.42, -0.57, INK, { 0, 0, -12 })
add("Head", "PatchStar", 0.13, 0.13, 0.04, -0.29, 5.19, -0.62, GOLD, { 0, 0, 45 })
-- A lopsided grin.
add("Head", "Mouth", 0.3, 0.13, 0.04, 0.05, 4.84, -0.565, hex("6a2430"), { 0, 0, 9 })
add("Head", "Teeth", 0.27, 0.06, 0.04, 0.045, 4.87, -0.575, hex("fbf7ee"), { 0, 0, 9 })
add("Head", "MouthCorner", 0.1, 0.055, 0.04, 0.23, 4.93, -0.572, hex("b3485a"), { 0, 0, 48 })
add("Head", "Nose", 0.14, 0.32, 0.15, 0, 5.12, -0.625, SKIN:Lerp(SKIN_SHADE, 0.45), nil, "wedge")
add("Head", "NoseShade", 0.13, 0.035, 0.12, 0, 4.95, -0.61, SKIN_SHADE)
both("Head", "Head", "Blush", 0.16, 0.08, 0.03, 0.4, 4.99, -0.565, hex("f2a093"))
both("Head", "Head", "Earring", 0.08, 0.2, 0.08, 0.66, 4.86, -0.12, GOLD)
add("Head", "HairCap", 1.4, 0.72, 1.2, 0, 5.62, 0.1, HAIR)
add("Head", "HairBack", 1.42, 1.3, 0.4, 0, 5.2, 0.6, HAIR_DARK)
both("Head", "Head", "HairSide", 0.2, 1.1, 0.7, 0.68, 5.2, 0.22, HAIR)
add("Head", "FringeA", 0.5, 0.52, 0.14, -0.38, 5.6, -0.6, HAIR, { 0, 0, -14 })
add("Head", "FringeB", 0.44, 0.46, 0.16, -0.02, 5.64, -0.62, HAIR_LIGHT, { 0, 0, -6 })
add("Head", "FringeC", 0.44, 0.36, 0.14, 0.4, 5.7, -0.6, HAIR, { 0, 0, 16 })
add("Head", "FringeTip", 0.16, 0.34, 0.1, 0.04, 5.48, -0.62, HAIR, { 0, 0, 12 })
both("Head", "Head", "Lock", 0.24, 0.95, 0.26, 0.66, 5.0, -0.42, HAIR, { 3, 0, 3 })
both("Head", "Head", "LockTip", 0.18, 0.7, 0.2, 0.68, 4.28, -0.44, HAIR_LIGHT, { -4, 0, -4 })

-- The long hair hangs in three sections of uneven strands.
add("Hair1", "Strand", 0.6, 1.7, 0.36, -0.42, 4.72, 0.86, HAIR, { -6, 0, -4 })
add("Hair1", "Strand", 0.6, 1.8, 0.4, 0.38, 4.68, 0.86, HAIR, { -6, 0, 5 })
add("Hair1", "Strand", 0.5, 1.7, 0.34, -0.02, 4.74, 0.98, HAIR_LIGHT, { -8, 0, 1 })
add("Hair1", "Strand", 0.3, 1.3, 0.3, -0.8, 4.66, 0.7, HAIR_DARK, { -4, 0, -10 })
add("Hair1", "Strand", 0.3, 1.45, 0.3, 0.8, 4.62, 0.7, HAIR_DARK, { -4, 0, 11 })
add("Hair2", "Strand", 0.62, 1.6, 0.34, -0.42, 3.42, 1.02, HAIR, { -5, 0, -5 })
add("Hair2", "Strand", 0.54, 1.5, 0.36, 0.44, 3.44, 1.0, HAIR, { -4, 0, 6 })
add("Hair2", "Strand", 0.46, 1.7, 0.3, 0.02, 3.38, 1.12, HAIR_LIGHT, { -6, 0, 2 })
add("Hair2", "Strand", 0.28, 1.2, 0.26, -0.9, 3.5, 0.86, HAIR_DARK, { -3, 0, -9 })
add("Hair2", "Strand", 0.26, 1.0, 0.26, 0.94, 3.56, 0.84, HAIR_DARK, { -3, 0, 8 })
add("Hair3", "Strand", 0.44, 1.5, 0.28, -0.5, 2.1, 1.1, HAIR, { -4, 0, -6 })
add("Hair3", "Strand", 0.4, 1.3, 0.28, 0.5, 2.2, 1.08, HAIR, { -4, 0, 8 })
add("Hair3", "Strand", 0.36, 1.7, 0.24, 0.0, 1.95, 1.18, HAIR_LIGHT, { -6, 0, -2 })
add("Hair3", "StrandTip", 0.22, 0.7, 0.2, -0.62, 1.2, 1.16, HAIR_DARK, { -8, 0, -14 })
add("Hair3", "StrandTip", 0.2, 0.6, 0.18, 0.64, 1.4, 1.14, HAIR_DARK, { -8, 0, 16 })

-- Tricorn: a crown, a brim folded up on three sides with gold edges, a compass badge and three plumes.
add("Head", "Crown", 1.24, 0.5, 1.16, 0, 6.12, 0.06, NAVY)
add("Head", "HatBand", 1.3, 0.14, 1.22, 0, 5.98, 0.06, TEAL)
add("Head", "Brim", 1.86, 0.12, 1.7, 0, 5.92, 0.06, NAVY_DARK)
for _, side in { 1, -1 } do
	add("Head", "Fold", 1.62, 0.5, 0.14, side * 0.62, 6.14, -0.5, NAVY, { -16, side * -40, 0 })
	add("Head", "FoldEdge", 1.7, 0.1, 0.2, side * 0.65, 6.4, -0.57, GOLD, { -16, side * -40, 0 })
end
add("Head", "FoldBack", 1.9, 0.52, 0.14, 0, 6.14, 0.98, NAVY, { 14, 0, 0 })
add("Head", "FoldBackEdge", 1.98, 0.1, 0.2, 0, 6.41, 1.05, GOLD, { 14, 0, 0 })
add("Head", "Badge", 0.3, 0.3, 0.08, 0, 6.14, -1.02, GOLD, { -16, 0, 45 })
add("Head", "BadgeGem", 0.16, 0.16, 0.08, 0, 6.14, -1.07, TEAL_LIGHT, { -16, 0, 0 }, "neon")
add("Head", "Plume", 0.16, 1.3, 0.42, -0.84, 6.72, 0.32, TEAL, { 28, 0, 22 })
add("Head", "Plume", 0.14, 1.15, 0.36, -0.74, 6.62, 0.62, TEAL_LIGHT, { 48, 0, 16 })
add("Head", "Plume", 0.12, 0.9, 0.3, -0.9, 6.5, 0.02, CREAM, { 8, 0, 34 })

-- One long flintlock. It is built pointing down the arm, so raising the arm aims it.
local gx = 0.86
add("Gun", "Grip", 0.18, 0.3, 0.4, gx, 2.74, 0.2, LEATHER, { 20, 0, 0 })
add("Gun", "Stock", 0.22, 0.85, 0.34, gx, 3.24, 0.12, LEATHER, { -8, 0, 0 })
add("Gun", "StockPlate", 0.25, 0.1, 0.44, gx, 3.68, 0.18, GOLD, { -8, 0, 0 })
add("Gun", "Body", 0.24, 1.7, 0.26, gx, 2.0, -0.06, LEATHER_DARK)
add("Gun", "Barrel", 0.17, 3.0, 0.17, gx, 1.2, -0.2, STEEL_DARK)
add("Gun", "Muzzle", 0.28, 0.24, 0.28, gx, -0.36, -0.2, GOLD)
add("Gun", "MuzzleHole", 0.14, 0.04, 0.14, gx, -0.49, -0.2, INK)
for step = 0, 2 do
	add("Gun", "Band", 0.28, 0.1, 0.34, gx, 0.5 + step * 0.7, -0.12, GOLD)
end
add("Gun", "Lock", 0.3, 0.3, 0.2, gx, 2.5, -0.14, STEEL)
add("Gun", "Hammer", 0.1, 0.2, 0.14, gx, 2.68, -0.28, GOLD, { 30, 0, 0 })
add("Gun", "GunGem", 0.27, 0.14, 0.14, gx, 2.18, -0.06, TEAL_LIGHT, nil, "neon")

-- Animations. Each pose gives a joint { turn x, y, z in degrees, then move x, y, z }.
local HOLD = { ArmR = { -14, 0, 16 }, ForeR = { 122, 0, -6 }, Gun = { 116, 0, 14 }, ArmL = { 6, 0, -14 }, ForeL = { 26, 0, 24 } }
local sin, pi = math.sin, math.pi

pirate:record("Idle", 2.6, 12, function(t)
	local s, late = sin(t * 2 * pi), sin(t * 2 * pi - 0.9)
	return {
		Body = { 0, -8, 0, 0, 0.03 * s, 0 },
		Chest = { 1.5 * s, 0, 0 },
		Head = { -1.5 * s, 10 + 3 * late, 2 },
		ArmR = { HOLD.ArmR[1] + 2 * s, 0, HOLD.ArmR[3] },
		ForeR = HOLD.ForeR,
		Gun = { HOLD.Gun[1] - 1.5 * s, 0, HOLD.Gun[3] },
		ArmL = { HOLD.ArmL[1], 0, HOLD.ArmL[3] - 2 * s },
		ForeL = HOLD.ForeL,
		LegR = { -3, 0, 4 },
		LegL = { 5, 0, -5 },
		ShinR = { 0, 0, -4 },
		ShinL = { -5, 0, 5 },
		Hair1 = { -2 * late, 0, 1.5 * s },
		Hair2 = { -3 * late, 0, 2.5 * late },
		Hair3 = { -4 * late, 0, 4 * late },
		CoatR = { -2 * late, 0, 1 },
		CoatL = { -2 * late, 0, -1 },
	}
end)

pirate:record("Walk", 0.62, 12, function(t)
	local a = t * 2 * pi
	local s, bounce = sin(a), math.abs(math.cos(a))
	return {
		Body = { -6, 5 * s, 0, 0, 0.14 * bounce - 0.08, 0 },
		Chest = { -4, -9 * s, 0 },
		Head = { 7, 5 * s, 0 },
		ArmR = { HOLD.ArmR[1] - 6 * s, 0, HOLD.ArmR[3] },
		ForeR = HOLD.ForeR,
		Gun = { HOLD.Gun[1] + 3 * bounce, 0, HOLD.Gun[3] },
		ArmL = { 34 * s, 0, -10 },
		ForeL = { 38 + 14 * s, 0, 8 },
		LegR = { 38 * s, 0, 0 },
		LegL = { -38 * s, 0, 0 },
		-- Knees bend while the leg swings forward.
		ShinR = { -12 - 46 * math.max(math.cos(a), 0), 0, 0 },
		ShinL = { -12 - 46 * math.max(-math.cos(a), 0), 0, 0 },
		Hair1 = { -12 - 5 * bounce, 0, 4 * s },
		Hair2 = { -10 - 6 * bounce, 0, 5 * sin(a - 0.7) },
		Hair3 = { -8 - 8 * bounce, 0, 7 * sin(a - 1.4) },
		CoatR = { -18 - 10 * math.max(-s, 0), 0, 4 },
		CoatL = { -18 - 10 * math.max(s, 0), 0, -4 },
	}
end)

-- She holds the gun level and it kicks once a second, on the first pose.
pirate:record("Attack", 1, 20, function(t)
	local kick = if t < 0.05 then t / 0.05 else math.exp(-(t - 0.05) * 7)
	local sway = sin(t * 2 * pi)
	return {
		-- Left shoulder forward, with the left hand under the barrel.
		Body = { 2 * kick, -24, 0, 0, -0.1, 0.16 * kick },
		Chest = { 3 * kick, -8 - 5 * kick, 0 },
		Head = { -3 * kick, 30 + 5 * kick, 0 },
		ArmR = { 60 + 6 * kick, 0, -20 },
		ForeR = { 29 + 4 * kick, 0, -12 },
		Gun = { 2 * kick, 0, 0, 0, 0.14 * kick, 0 },
		ArmL = { 78 + 6 * kick, 0, 26 },
		ForeL = { 12, 0, 4 },
		LegR = { -22, 0, 7 },
		LegL = { 24, 0, -5 },
		ShinR = { -10, 0, 0 },
		ShinL = { -18, 0, 0 },
		Hair1 = { -4 - 8 * kick, 0, 2 * sway },
		Hair2 = { -4 - 10 * kick, 0, 3 * sway },
		Hair3 = { -4 - 14 * kick, 0, 5 * sway },
		CoatR = { -6 - 12 * kick, 0, 3 },
		CoatL = { -6 - 12 * kick, 0, -3 },
	}
end)

fs.writeFile("assets/Pirate.rbxm", roblox.serializeModel({ pirate:finish(7.3) }))
