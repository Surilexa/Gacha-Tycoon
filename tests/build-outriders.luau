-- Builds the Common and Uncommon companions out of smooth blocks and saves them to assets/Outriders.rbxm.
-- Run from the project folder:  lune run tests/build-outriders.luau
-- "Edge" leaves the trail of a melee swing. "Muzzle" is where a shot leaves from.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Character = require("./character")
local Figure = require("./figure")
local Moves = require("./moves")

local Vector3 = roblox.Vector3
local hex = Character.hex
local sin, cos, pi = math.sin, math.cos, math.pi
local INK, WHITE = hex("1d1820"), hex("ffffff")
local figure, face, calm, with = Figure.new, Figure.face, Figure.calm, Figure.with
local spike, ribbon, snowflake, BACK = Figure.spike, Figure.ribbon, Figure.snowflake, Figure.BACK
local outriders = {}

-- A long coat that opens at the front: lapels, sides, and two tails that swing.
local function coat(f, main, lining, trim)
	f:both("Chest", "Chest", "Lapel", 0.36, 1.3, 0.14, 0.52, 3.88, -0.44, main, { 0, 0, -5 })
	f:both("Chest", "Chest", "LapelEdge", 0.06, 1.3, 0.16, 0.34, 3.88, -0.46, trim, { 0, 0, -5 })
	f:both("Chest", "Chest", "CoatSide", 0.16, 1.2, 0.9, 0.68, 3.85, 0, main)
	f:both("Body", "Body", "CoatHip", 0.14, 1.5, 0.84, 0.74, 2.4, 0.08, main, { 0, 0, 8 })
	f:both("Body", "Body", "CoatHipHem", 0.18, 0.1, 0.88, 0.85, 1.7, 0.08, trim, { 0, 0, 8 })
	f:add("Cape1", "CoatBack", 1.36, 1.5, 0.14, 0, 3.62, 0.56, main, { -5, 0, 0 })
	f:both("Cape2", "Cape2", "CoatTail", 0.66, 1.9, 0.12, 0.36, 2.0, 0.74, main, { -5, 0, 4 })
	f:both("Cape2", "Cape2", "CoatLining", 0.58, 1.8, 0.06, 0.36, 2.02, 0.66, lining, { -5, 0, 4 })
	f:both("Cape2", "Cape2", "CoatHem", 0.7, 0.1, 0.16, 0.43, 1.06, 0.83, trim, { -5, 0, 4 })
end

-- Hair over the top and back of the head. Each tuft is { x, y, z, width, height, lean, colour }.
local function hair(f, main, shade, tufts)
	f:add("Head", "HairCap", 1.38, 0.46, 1.26, 0, 5.92, 0.07, main)
	f:add("Head", "HairBack", 1.38, 1.2, 0.34, 0, 5.38, 0.58, shade)
	f:both("Head", "Head", "HairSide", 0.17, 1.0, 0.7, 0.67, 5.45, 0.24, shade)
	for _, tuft in tufts do
		f:add("Head", "Tuft", tuft[4], tuft[5], 0.22, tuft[1], tuft[2], tuft[3], tuft[7] or main, { 0, 0, tuft[6] })
	end
end

-- Torren: a runaway smith. One arm burns like the forge he left, held in check by broken chains. -------------------
do
	local HAIR, HAIR_LIGHT, SCARF, SCARF_DARK = hex("5a3428"), hex("a8433a"), hex("c2452e"), hex("8e2f22")
	local COAT, COAT_LIGHT, LEATHER, STEEL, STEEL_DARK = hex("2e3036"), hex("454953"), hex("6b4630"), hex("a9a7a4"), hex("6f6d6e")
	local LAVA, LAVA_LIGHT, CRUST = hex("ff6a1c"), hex("ffd056"), hex("4a2620")
	local SKIN = hex("dba986")
	local f = figure("Torren", {
		legs = COAT, boots = hex("3a2a24"), metal = STEEL_DARK, body = COAT_LIGHT, waist = LEATHER, sleeve = SKIN, hand = STEEL_DARK, skin = SKIN, shade = hex("bd8866"),
	}, 1.12)
	-- Stubborn: hard brows, a scar over the nose, a set jaw.
	face(f, {
		skin = SKIN, shade = hex("c08f6e"), iris = hex("d9792e"), brow = hex("43261e"), eye = { 0.3, 0.2, 0.29, 0, 8 }, lid = 0.18, lash = "thin",
		brows = { 0.4, 0.11, 18, -0.07 }, nose = "broad", mouth = "frown", mouthWidth = 0.2, lip = hex("8a5142"), chin = { 0.86, 0.12 },
	})
	f:add("Head", "Scar", 0.5, 0.05, 0.03, 0.04, 5.08, -0.66, hex("f0c9a8"), { 0, 0, -10 })
	hair(f, HAIR, hex("43261e"), {
		{ -0.42, 5.8, -0.6, 0.34, 0.5, -22 }, { 0, 5.86, -0.62, 0.3, 0.56, 6, HAIR_LIGHT }, { 0.42, 5.8, -0.6, 0.36, 0.5, 24 },
		{ -0.4, 6.24, -0.2, 0.4, 0.5, 26 }, { 0.1, 6.32, -0.24, 0.42, 0.54, -4, HAIR_LIGHT }, { 0.5, 6.2, 0, 0.38, 0.5, -30 }, { -0.16, 6.26, 0.3, 0.6, 0.44, 12 },
	})
	-- A scarf wound at the neck with one long end flying behind.
	f:add("Chest", "Scarf", 1.06, 0.34, 0.96, 0, 4.62, 0, SCARF)
	f:add("Chest", "Scarf", 0.8, 0.26, 0.3, 0.08, 4.4, -0.46, SCARF_DARK, { 0, 0, 14 })
	f:add("Hair1", "ScarfEnd", 0.4, 1.6, 0.1, 0.44, 4.3, 0.84, SCARF, { -14, 0, 12 })
	f:add("Hair2", "ScarfEnd", 0.34, 1.3, 0.1, 0.7, 3.1, 1.16, SCARF_DARK, { -14, 0, 14 })
	-- A smith's apron and straps over a sleeveless coat.
	f:both("Chest", "Chest", "Vest", 0.36, 1.24, 0.14, 0.48, 3.92, -0.45, COAT)
	f:add("Chest", "Strap", 0.18, 1.7, 0.1, 0, 3.95, -0.52, LEATHER, { 0, 0, 38 })
	f:add("Chest", "StrapBuckle", 0.24, 0.24, 0.08, 0.1, 3.86, -0.57, STEEL, { 0, 0, 38 })
	f:add("Body", "Belt", 1.36, 0.22, 0.96, 0, 3.14, 0, LEATHER)
	f:add("Body", "Buckle", 0.36, 0.32, 0.1, 0, 3.14, -0.5, STEEL)
	f:add("Body", "Apron", 0.94, 1.0, 0.12, 0, 2.56, -0.46, LEATHER, { 5, 0, 0 })
	f:add("Body", "ApronHem", 0.98, 0.1, 0.15, 0, 2.08, -0.5, STEEL_DARK, { 5, 0, 0 })
	f:add("Body", "Hammer", 0.14, 0.8, 0.14, -0.82, 2.72, 0, hex("8a5f3c"), { 0, 0, -6 })
	f:add("Body", "HammerHead", 0.28, 0.26, 0.56, -0.8, 3.1, 0, STEEL)
	f:add("Cape2", "CoatBack", 1.3, 1.7, 0.12, 0, 2.2, 0.66, COAT, { -6, 0, 0 })
	f:add("Cape2", "CoatHem", 1.36, 0.12, 0.16, 0, 1.36, 0.76, SCARF_DARK, { -6, 0, 0 })
	f:both("ShinR", "ShinL", "BootPlate", 0.5, 0.7, 0.16, f.leg, 1.1, -0.38, STEEL_DARK, { -5, 0, 0 })
	f:both("ShinR", "ShinL", "BootStrap", 0.7, 0.1, 0.74, f.leg, 0.72, 0, LEATHER)
	-- Left arm: an ordinary steel gauntlet and shoulder plate.
	f:add("ArmL", "Pauldron", 0.7, 0.4, 0.74, -f.arm * 1.05, 4.42, 0, STEEL_DARK, { 0, 0, 14 })
	f:add("ArmL", "PauldronTrim", 0.74, 0.1, 0.78, -f.arm * 1.1, 4.24, 0, STEEL, { 0, 0, 14 })
	for step = 0, 2 do
		f:add("ForeL", "Plate", 0.58 - step * 0.03, 0.18, 0.6 - step * 0.03, -f.arm, 3.44 - step * 0.22, 0, if step % 2 == 0 then STEEL else STEEL_DARK)
	end
	-- Right arm: crusted rock over fire, a cracked shoulder guard and loose chains.
	local x = f.arm
	f:add("ArmR", "Guard", 0.74, 0.44, 0.78, x * 1.05, 4.44, 0, STEEL_DARK, { 0, 0, -14 })
	f:add("ArmR", "GuardCrack", 0.78, 0.07, 0.4, x * 1.08, 4.42, -0.2, LAVA, { 0, 20, -14 }, "neon")
	f:add("ArmR", "Fire", 0.58, 0.72, 0.62, x, 3.9, 0, LAVA, nil, "neon")
	f:add("ForeR", "Fire", 0.62, 0.76, 0.64, x, 3.2, 0, LAVA, nil, "neon")
	for index, crust in { { 0.3, 4.0, -0.1 }, { -0.28, 3.8, 0.1 }, { 0.05, 4.06, -0.32 }, { -0.06, 3.76, 0.32 } } do
		f:add("ArmR", "Crust", 0.14 + index % 2 * 0.24, 0.34, 0.3, x + crust[1], crust[2], crust[3], CRUST, { 0, 0, index * 17 })
	end
	for index, crust in { { 0.3, 3.36, 0.1 }, { -0.3, 3.1, -0.1 }, { 0.02, 3.4, -0.32 }, { 0.1, 3.0, 0.32 } } do
		f:add("ForeR", "Crust", 0.14 + index % 2 * 0.26, 0.32, 0.32, x + crust[1], crust[2], crust[3], CRUST, { 0, 0, index * -21 })
	end
	f:add("ForeR", "Shackle", 0.76, 0.2, 0.78, x, 2.94, 0, STEEL)
	f:add("ForeR", "Fist", 0.52, 0.42, 0.54, x, 2.66, 0, CRUST)
	f:add("Weapon", "Edge", 0.44, 0.12, 0.46, x, 2.44, 0, LAVA_LIGHT, nil, "neon")
	f:add("Weapon", "Knuckle", 0.56, 0.12, 0.2, x, 2.6, -0.26, LAVA, nil, "neon")
	for step = 0, 5 do
		f:add("ForeR", "Chain", if step % 2 == 0 then 0.08 else 0.2, 0.24, if step % 2 == 0 then 0.2 else 0.08, x + 0.4 + step * 0.03, 2.86 - step * 0.18, 0.1, STEEL, { 0, 0, 8 })
		f:add("ArmR", "Chain", 0.18, if step % 2 == 0 then 0.08 else 0.18, if step % 2 == 0 then 0.18 else 0.08, x - 0.36 + step * 0.15, 3.62 + step * 0.04, -0.36, STEEL, { 0, 0, 14 })
	end
	calm(f, Figure.GUARD, -12)
	Moves.punches(f)
	table.insert(outriders, f:finish(6.8))
end

-- Quill: a debt collector. Slate suit, tinted glasses, a long coat over the shoulders and a heavy pistol. ----------
do
	local COAT, COAT_LIGHT, LINING, TIE = hex("26272e"), hex("3b3d48"), hex("7f9fd8"), hex("3f6fd0")
	local HAIR, HAIR_SHADE, BRASS, SHIRT, STEEL = hex("c3c7cf"), hex("949aa6"), hex("c9a24e"), hex("e9eaee"), hex("50545f")
	local SKIN = hex("f0cdb2")
	local f = figure("Quill", {
		legs = COAT_LIGHT, boots = INK, metal = STEEL, body = COAT_LIGHT, waist = COAT_LIGHT, sleeve = COAT, hand = INK, skin = SKIN, shade = hex("d4a88c"),
	}, 1.02)
	-- Unbothered: round glasses low on the nose and half a smile.
	face(f, {
		skin = SKIN, shade = hex("d9ae92"), iris = hex("5f86c8"), brow = HAIR_SHADE, eye = { 0.28, 0.2, 0.29, 0.02, 2 }, lid = 0.3, lash = "thin",
		brows = { 0.3, 0.06, 4, 0.05 }, nose = "long", mouth = "smirk", mouthWidth = 0.18, lip = hex("a86a5c"), chin = { 0.6, 0.12 },
	})
	f:both("Head", "Head", "Lens", 0.38, 0.32, 0.05, 0.3, 5.14, -0.66, hex("8a4fa8"))
	f:both("Head", "Head", "LensShine", 0.38, 0.13, 0.05, 0.3, 5.06, -0.67, hex("d9608a"))
	f:both("Head", "Head", "GlassArm", 0.04, 0.05, 0.7, 0.63, 5.24, -0.32, BRASS)
	f:add("Head", "Bridge", 0.24, 0.05, 0.05, 0, 5.22, -0.68, BRASS)
	hair(f, HAIR, HAIR_SHADE, {
		{ -0.4, 5.84, -0.6, 0.46, 0.44, -28 }, { 0.2, 5.92, -0.62, 0.72, 0.34, 16 }, { 0.56, 5.66, -0.52, 0.2, 0.5, 8, HAIR_SHADE },
		{ 0.1, 6.2, -0.1, 0.9, 0.24, -5 }, { -0.62, 5.52, -0.5, 0.18, 0.6, -6, HAIR_SHADE },
	})
	f:add("Chest", "Shirt", 0.5, 0.9, 0.1, 0, 4.12, -0.42, SHIRT)
	f:both("Chest", "Chest", "ShirtCollar", 0.4, 0.2, 0.12, 0.2, 4.54, -0.42, SHIRT, { 0, 0, 28 })
	f:add("Chest", "Knot", 0.2, 0.16, 0.12, 0, 4.42, -0.48, TIE)
	f:add("Chest", "Tie", 0.2, 0.9, 0.08, 0, 3.92, -0.49, TIE)
	f:add("Chest", "TieTip", 0.15, 0.15, 0.08, 0, 3.46, -0.49, TIE, { 0, 0, 45 })
	f:both("Chest", "Chest", "Waistcoat", 0.42, 0.8, 0.12, 0.34, 3.66, -0.43, COAT_LIGHT, { 0, 0, 8 })
	for step = 0, 2 do
		f:add("Chest", "Button", 0.09, 0.09, 0.06, 0.18, 3.8 - step * 0.2, -0.49, BRASS)
	end
	coat(f, COAT, LINING, STEEL)
	f:both("Chest", "Chest", "HighCollar", 0.2, 0.62, 0.7, 0.54, 4.78, 0.16, COAT, { 0, 0, -20 })
	f:add("Chest", "HighCollarBack", 1.0, 0.6, 0.14, 0, 4.78, 0.5, COAT)
	f:both("Chest", "Chest", "Epaulette", 0.56, 0.12, 0.7, 0.86, 4.62, 0.02, COAT_LIGHT, { 0, 0, -14 })
	f:add("Chest", "Badge", 0.24, 0.24, 0.08, -0.5, 4.2, -0.54, BRASS, { 0, 0, 45 })
	f:add("Chest", "BadgeChain", 0.06, 0.6, 0.06, -0.42, 3.86, -0.54, BRASS, { 0, 0, 14 })
	f:add("Body", "Belt", 1.22, 0.16, 0.84, 0, 3.16, 0, INK)
	f:add("Body", "Buckle", 0.26, 0.2, 0.08, 0, 3.16, -0.44, BRASS)
	f:add("LegL", "ThighStrap", 0.62, 0.1, 0.66, -f.leg, 2.4, 0, INK)
	f:both("ForeR", "ForeL", "CuffBand", 0.52, 0.12, 0.54, f.arm, 3.2, 0, STEEL)
	f:both("ForeR", "ForeL", "Cuff", 0.56, 0.24, 0.58, f.arm, 3.0, 0, COAT)
	-- A briefcase in the left hand.
	f:add("ForeL", "CaseHandle", 0.1, 0.12, 0.4, -f.arm, 2.52, 0, INK)
	f:add("ForeL", "Case", 0.34, 0.86, 1.3, -f.arm, 2.02, 0, hex("5a3a2c"))
	for _, z in { -0.5, 0.5 } do
		f:add("ForeL", "CaseCorner", 0.38, 0.9, 0.14, -f.arm, 2.02, z, BRASS)
	end
	-- The pistol. Its barrel runs on from the hand, and the slide sits above the grip once the arm is raised.
	local x = f.arm
	f:add("Weapon", "Grip", 0.2, 0.3, 0.6, x, 2.6, 0.06, INK, { 12, 0, 0 })
	f:add("Weapon", "Slide", 0.26, 1.3, 0.3, x, 2.2, -0.28, STEEL)
	f:add("Weapon", "Barrel", 0.16, 0.5, 0.18, x, 1.36, -0.3, hex("7c828f"))
	f:add("Weapon", "Sight", 0.08, 0.16, 0.08, x, 1.7, -0.46, BRASS)
	f:add("Weapon", "Inlay", 0.28, 0.6, 0.08, x, 2.26, -0.26, TIE)
	f:add("Weapon", "Muzzle", 0.2, 0.12, 0.22, x, 1.1, -0.3, INK)
	calm(f, { ArmR = { 16, 0, 12 }, ForeR = { 116, 0, 24 }, Weapon = { 40, 0, 0 }, ArmL = { 2, 0, -12 }, ForeL = { 8, 0, 8 } }, -10)
	Moves.pistol(f)
	table.insert(outriders, f:finish(6.6))
end

-- Lucan: a cavalry officer. Navy jacket with red cuffs, a plumed cap, a clockwork arm and a sabre. -----------------
do
	local NAVY, NAVY_LIGHT, RED, GOLD, GOLD_DARK = hex("242c48"), hex("37426a"), hex("b32c3a"), hex("d8b26a"), hex("a27c42")
	local CREAM, CREAM_DARK, HAIR, HAIR_SHADE, STEEL, STEEL_DARK = hex("efeae2"), hex("cfc8bc"), hex("eceef2"), hex("b9c0cc"), hex("a7aeb9"), hex("6a717e")
	local SKIN = hex("f0cbb0")
	local f = figure("Lucan", {
		legs = CREAM, boots = NAVY, metal = STEEL_DARK, body = NAVY, waist = CREAM, sleeve = NAVY, hand = CREAM, skin = SKIN, shade = hex("d3a589"),
	}, 1.06)
	-- Reckless: one raised brow, a scar and too many teeth.
	face(f, {
		skin = SKIN, shade = hex("d9ac90"), iris = hex("e0a63a"), brow = HAIR_SHADE, eye = { 0.3, 0.24, 0.29, 0, 6 }, lid = 0.1, lash = "thin",
		brows = { 0.34, 0.07, 12, 0.03 }, nose = "small", mouth = "grin", mouthWidth = 0.32, lip = hex("8f4c44"), chin = { 0.64, 0.14 },
	})
	f:add("Head", "Scar", 0.05, 0.5, 0.03, 0.4, 5.3, -0.615, hex("c98a78"), { 0, 0, 12 })
	hair(f, HAIR, HAIR_SHADE, { { -0.44, 5.72, -0.6, 0.3, 0.56, -18 }, { 0.1, 5.84, -0.62, 0.3, 0.44, 14 }, { 0.46, 5.74, -0.6, 0.28, 0.5, 20, HAIR_SHADE } })
	f:add("Head", "Braid", 0.2, 1.3, 0.2, 0.72, 4.8, -0.3, HAIR, { 0, 0, 4 })
	f:add("Head", "BraidTie", 0.24, 0.12, 0.24, 0.76, 4.3, -0.3, RED)
	f:add("Hair1", "Ponytail", 0.5, 1.6, 0.34, 0.1, 4.6, 0.94, HAIR, { -10, 0, 6 })
	f:add("Hair2", "Ponytail", 0.38, 1.4, 0.28, 0.22, 3.3, 1.16, HAIR_SHADE, { -10, 0, 8 })
	-- A tall cap with a cockade and a feather plume that falls to one side.
	f:add("Head", "Cap", 1.42, 0.7, 1.32, 0, 6.38, 0.04, NAVY)
	f:add("Head", "CapBand", 1.46, 0.16, 1.36, 0, 6.12, 0.04, RED)
	f:add("Head", "CapTop", 1.48, 0.1, 1.38, 0, 6.74, 0.04, GOLD)
	f:add("Head", "Peak", 1.3, 0.08, 0.42, 0, 6.04, -0.78, INK, { 14, 0, 0 })
	f:add("Head", "Cord", 1.0, 0.07, 0.06, 0, 6.34, -0.66, GOLD, { 0, 0, 10 })
	f:add("Head", "Cockade", 0.34, 0.34, 0.1, 0, 6.46, -0.66, GOLD, { 0, 0, 45 })
	f:add("Head", "CockadeGem", 0.18, 0.18, 0.12, 0, 6.46, -0.7, RED, { 0, 0, 45 }, "neon")
	for step, plume in { { 0.1, 7.1, 0.5, -10 }, { 0.34, 7.5, 0.5, -40 }, { 0.72, 7.62, 0.44, -82 }, { 1.06, 7.42, 0.36, -128 } } do
		f:add("Head", "Plume", plume[3], 0.52, 0.3, plume[1], plume[2], -0.2, if step % 2 == 0 then CREAM else WHITE, { 0, 0, plume[4] })
	end
	-- The jacket: braided gold bars, fringed shoulders and a tall red collar.
	f:add("Chest", "ShirtFront", 0.44, 1.1, 0.1, 0, 4.0, -0.44, CREAM)
	for step = 0, 3 do
		f:both("Chest", "Chest", "Frogging", 0.34, 0.08, 0.08, 0.42, 4.34 - step * 0.24, -0.46, GOLD, { 0, 0, 8 })
		f:both("Chest", "Chest", "FrogButton", 0.12, 0.12, 0.08, 0.24, 4.32 - step * 0.24, -0.47, GOLD_DARK)
	end
	f:both("Chest", "Chest", "Collar", 0.36, 0.34, 0.2, 0.26, 4.62, -0.3, RED, { 0, 0, -16 })
	f:add("Chest", "CollarBack", 0.8, 0.34, 0.2, 0, 4.66, 0.3, RED)
	f:both("ArmR", "ArmL", "Epaulette", 0.66, 0.14, 0.74, f.arm * 1.05, 4.52, 0, GOLD, { 0, 0, -8 })
	for index = -1, 1 do
		f:both("ArmR", "ArmL", "Fringe", 0.1, 0.34, 0.18, f.arm * 1.05 + 0.32, 4.3, index * 0.25, GOLD_DARK)
	end
	f:add("Chest", "Aiguillette", 0.08, 0.9, 0.08, -0.62, 4.04, -0.5, GOLD, { 0, 0, 30 })
	f:add("Body", "Belt", 1.28, 0.2, 0.86, 0, 3.12, 0, INK)
	f:add("Body", "Buckle", 0.3, 0.26, 0.1, 0, 3.12, -0.45, GOLD)
	f:both("LegR", "LegL", "Stripe", 0.06, 1.3, 0.2, f.leg + 0.3, 2.2, 0, RED)
	f:both("ShinR", "ShinL", "BootTop", 0.74, 0.3, 0.78, f.leg, 1.56, 0, NAVY_LIGHT)
	f:both("ShinR", "ShinL", "BootTrim", 0.78, 0.08, 0.82, f.leg, 1.72, 0, GOLD_DARK)
	-- A white cloak worn off one shoulder.
	f:add("Cape1", "Cloak", 1.3, 1.6, 0.14, -0.2, 3.6, 0.6, CREAM, { -5, 0, 0 })
	f:add("Cape1", "CloakShoulder", 0.9, 0.2, 0.9, -0.62, 4.6, 0.16, CREAM_DARK, { 0, 0, 10 })
	f:add("Cape2", "Cloak", 1.4, 1.9, 0.12, -0.2, 2.0, 0.78, CREAM, { -6, 0, 0 })
	f:add("Cape2", "CloakHem", 1.46, 0.16, 0.18, -0.2, 1.08, 0.88, GOLD, { -6, 0, 0 })
	f:add("ForeR", "Cuff", 0.58, 0.32, 0.6, f.arm, 3.06, 0, RED)
	f:add("ForeR", "CuffTrim", 0.62, 0.07, 0.64, f.arm, 3.22, 0, GOLD)
	-- The clockwork left forearm.
	f:add("ForeL", "Piston", 0.5, 0.6, 0.52, -f.arm, 3.22, 0, STEEL)
	f:add("ForeL", "Ring", 0.6, 0.12, 0.62, -f.arm, 3.44, 0, GOLD_DARK)
	f:add("ForeL", "Ring", 0.58, 0.1, 0.6, -f.arm, 3.0, 0, STEEL_DARK)
	f:add("ForeL", "Gear", 0.1, 0.32, 0.32, -f.arm - 0.28, 3.24, 0, GOLD, { 45, 0, 0 })
	f:add("ForeL", "SteelHand", 0.42, 0.38, 0.44, -f.arm, 2.74, 0, STEEL_DARK)
	-- The sabre curves away from the knuckle guard.
	local x = f.arm
	f:add("Weapon", "Grip", 0.16, 0.6, 0.18, x, 2.78, 0, INK)
	f:add("Weapon", "Pommel", 0.24, 0.18, 0.26, x, 3.14, 0, GOLD)
	f:add("Weapon", "Guard", 0.36, 0.12, 0.56, x, 2.44, -0.04, GOLD)
	f:add("Weapon", "Bow", 0.08, 0.74, 0.08, x, 2.8, -0.32, GOLD, { 6, 0, 0 })
	f:add("Weapon", "Tassel", 0.12, 0.44, 0.12, x, 3.3, 0.16, RED, { -24, 0, 0 })
	for step = 0, 4 do
		local down = 2.06 - step * 0.62
		local back = 0.04 * step * step
		f:add("Weapon", "Blade", 0.1, 0.72, 0.3 - step * 0.035, x, down, back, STEEL, { -step * 5, 0, 0 })
		f:add("Weapon", if step == 2 then "Edge" else "BladeEdge", 0.06, 0.72, 0.07, x, down, back - 0.17 + step * 0.015, hex("ffd9a0"), { -step * 5, 0, 0 }, "neon")
	end
	calm(f, Figure.LOWERED, 14)
	Moves.sweep(f)
	table.insert(outriders, f:finish(7.6))
end

-- Wren: a trapper. Brown winter coat with fur and stitched bands, and a whistle for Ash, the wolf who found her (tests/build-ascended.luau). -----------------
do
	local COAT, COAT_DARK, FUR, FUR_SHADE = hex("6a4a36"), hex("47332a"), hex("f0ebe2"), hex("cfc6b8")
	local GREEN, RED, CREAM, HAIR, HAIR_LIGHT = hex("4f8a56"), hex("c8553a"), hex("ece0c6"), hex("4a342c"), hex("6b4c3e")
	local MARK = hex("7fe07a")
	local SKIN = hex("f6d5bd")
	local f = figure("Wren", {
		legs = hex("33313c"), boots = COAT_DARK, metal = hex("8a6a4a"), body = COAT, waist = COAT_DARK, sleeve = COAT, hand = COAT_DARK, skin = SKIN, shade = hex("dcb096"),
	}, 0.94)
	-- Quiet and watchful.
	face(f, {
		skin = SKIN, shade = hex("e6bda2"), iris = hex("5fae4f"), brow = HAIR, eye = { 0.3, 0.32, 0.3, -0.02, 0 }, lash = "thin",
		brows = { 0.26, 0.055, -6, 0.06 }, nose = "button", mouth = "line", mouthWidth = 0.13, lip = hex("b86c60"), chin = { 0.58, 0.06 }, soft = true,
	})
	hair(f, HAIR, hex("3a2822"), { { -0.42, 5.7, -0.6, 0.38, 0.5, -12 }, { 0.02, 5.74, -0.62, 0.42, 0.42, 4, HAIR_LIGHT }, { 0.44, 5.7, -0.6, 0.38, 0.5, 14 } })
	-- Fuller sides, with a pointed lock in front of each ear.
	f:both("Head", "Head", "HairSide", 0.19, 1.16, 1.0, 0.68, 5.34, 0.14, HAIR)
	for _, side in { 1, -1 } do
		f:add("Head", "Lock", 0.19, 1.0, 0.26, side * 0.66, 5.24, -0.45, HAIR, { 0, 0, side * 3 })
		spike(f, "Head", "LockTip", 0.46, 0.19, 0.2, side * 0.64, 4.78, -0.46, HAIR_LIGHT, 0, 180 + side * 7)
	end
	for step = 0, 3 do
		f:both("Head", "Head", "Braid", 0.32 - step * 0.03, 0.4, 0.3, 0.74 + step * 0.02, 4.84 - step * 0.34, -0.2, if step % 2 == 0 then HAIR else HAIR_LIGHT, { 0, 0, if step % 2 == 0 then 10 else -10 })
	end
	f:both("Head", "Head", "BraidTie", 0.3, 0.12, 0.3, 0.8, 3.56, -0.2, RED)
	-- A stitched headband with a feather and a wooden charm.
	f:add("Head", "Headband", 1.44, 0.2, 1.34, 0, 5.98, 0.06, COAT_DARK)
	for index = -2, 2 do
		f:add("Head", "Stitch", 0.12, 0.12, 0.04, index * 0.26, 5.98, -0.62, if index % 2 == 0 then GREEN else CREAM, { 0, 0, 45 })
	end
	f:add("Head", "Feather", 0.2, 0.8, 0.08, 0.78, 6.3, 0.1, CREAM, { -10, 0, -26 })
	f:add("Head", "Feather", 0.16, 0.6, 0.08, 0.84, 6.2, 0.3, RED, { -20, 0, -40 })
	-- A fur collar and hood, a coat with coloured bands, a short bow on the back.
	f:add("Chest", "FurCollar", 1.5, 0.4, 1.16, 0, 4.58, 0.04, FUR)
	f:add("Chest", "FurCollar", 1.1, 0.3, 0.3, 0, 4.4, -0.5, FUR_SHADE)
	f:add("Chest", "Hood", 1.1, 0.7, 0.5, 0, 4.6, 0.72, COAT, { 16, 0, 0 })
	f:add("Chest", "Toggle", 0.36, 0.09, 0.08, 0, 4.06, -0.45, CREAM)
	f:add("Chest", "Toggle", 0.36, 0.09, 0.08, 0, 3.8, -0.45, CREAM)
	f:add("Chest", "Strap", 0.14, 1.6, 0.08, 0, 3.95, -0.47, hex("8a6a4a"), { 0, 0, -40 })
	f:add("Body", "Belt", 1.14, 0.18, 0.82, 0, 3.16, 0, hex("8a6a4a"))
	f:add("Body", "Pouch", 0.36, 0.36, 0.26, 0.56, 2.94, -0.36, COAT_DARK)
	f:both("Body", "Body", "CoatFront", 0.6, 1.1, 0.14, 0.32, 2.52, -0.42, COAT, { 7, 0, 5 })
	f:both("Body", "Body", "CoatSide", 0.14, 1.2, 0.84, 0.68, 2.5, 0.04, COAT, { 0, 0, 10 })
	f:add("Cape2", "CoatBack", 1.36, 1.3, 0.12, 0, 2.5, 0.6, COAT, { -8, 0, 0 })
	for step, band in { GREEN, CREAM, RED } do
		local y = 2.24 - step * 0.1
		f:both("Body", "Body", "Band", 0.64, 0.1, 0.17, 0.35, y, -0.45, band, { 7, 0, 5 })
		f:both("Body", "Body", "BandSide", 0.17, 0.1, 0.88, 0.71, y, 0.04, band, { 0, 0, 10 })
		f:add("Cape2", "BandBack", 1.4, 0.1, 0.16, 0, y, 0.64, band, { -8, 0, 0 })
	end
	f:both("ForeR", "ForeL", "FurCuff", 0.62, 0.26, 0.64, f.arm, 3.04, 0, FUR)
	f:both("ShinR", "ShinL", "FurTop", 0.8, 0.32, 0.84, f.leg, 1.56, 0, FUR)
	-- A bone whistle in the hand: her signal to Ash.
	local x = f.arm
	f:add("Weapon", "Muzzle", 0.14, 0.5, 0.14, x, 2.5, -0.1, CREAM)
	f:add("Weapon", "WhistleCharm", 0.12, 0.2, 0.12, x, 2.24, -0.1, MARK, nil, "neon")
	calm(f, { ArmR = { 22, 0, 6 }, ForeR = { 70, 0, -20 }, Weapon = { 20, 0, 0 }, ArmL = { 8, 0, -22 }, ForeL = { 26, 0, 6 } }, 8)
	Moves.throw(f)
	table.insert(outriders, f:finish(6.8))
end

-- Tamsin: a bounty hunter from the frozen north. A cropped black jacket with loose mint straps, a great ponytail that pales
-- towards its ends, one long coat tail and two pistols built into blades. ------------------------------------------
do
	local BLACK, CLOTH, GREY, GREY_LIGHT = hex("25262e"), hex("3a3e4c"), hex("5d6373"), hex("9aa1ae")
	local MINT, MINT_DARK, RED, ICE = hex("62e2b8"), hex("2f8f74"), hex("e8413a"), hex("cfeeff")
	local HAIR, HAIR_DARK, HAIR_LIGHT, HAIR_FADE, HAIR_PALE, HAIR_TIP = hex("41303a"), hex("2f2229"), hex("654a57"), hex("77627c"), hex("958ab0"), hex("c3caec")
	local STEEL, STEEL_DARK, SKIN = hex("c6ced9"), hex("5a616e"), hex("f6d5c0")
	local f = figure("Tamsin", {
		legs = SKIN, boots = BLACK, metal = GREY, body = BLACK, waist = BLACK, sleeve = CLOTH, hand = MINT_DARK, skin = SKIN, shade = hex("dcb09a"),
	}, 0.95)
	local x = f.arm
	-- Slimmer legs and waist than the body everyone shares.
	for _, part in f.model:GetChildren() do
		if part.Name == "Boot" then
			part.Size = Vector3.new(0.45, 1.3, 0.48)
		elseif part.Name == "Thigh" then
			part.Size = Vector3.new(0.5, 1.4, 0.54)
		elseif part.Name == "Waist" then
			part.Size = Vector3.new(0.8, 0.62, 0.58)
		end
	end
	-- Level and unimpressed: narrow ice-blue eyes under low brows.
	face(f, {
		skin = SKIN, shade = hex("e2b9a4"), iris = hex("35b4ea"), brow = HAIR_DARK, eye = { 0.33, 0.27, 0.3, 0, 8 }, lid = 0.14, lash = "wing",
		brows = { 0.34, 0.055, 13, -0.01 }, nose = "small", mouth = "line", mouthWidth = 0.15, lip = hex("b8685f"), chin = { 0.48, 0.11 }, soft = true,
	})

	-- Hair: combed up from all sides into a high tie.
	f:add("Head", "HairCap", 1.38, 0.48, 1.3, 0, 5.88, 0.07, HAIR)
	f:add("Head", "HairTop", 1.08, 0.2, 1.0, 0, 6.18, 0.14, HAIR)
	f:both("Head", "Head", "HairCurve", 0.25, 0.25, 1.14, 0.55, 6.07, 0.1, HAIR, { 0, 0, 45 })
	f:add("Head", "HairBack", 1.34, 0.94, 0.34, 0, 5.46, 0.6, HAIR)
	f:add("Head", "HairNape", 1.32, 0.5, 0.3, 0, 4.92, 0.54, HAIR_DARK)
	f:both("Head", "Head", "HairSide", 0.17, 1.16, 1.02, 0.67, 5.34, 0.16, HAIR)
	for _, side in { 1, -1 } do
		f:add("Head", "Swept", 0.15, 0.9, 0.07, side * 0.34, 5.64, 0.78, HAIR_LIGHT, { 0, 0, side * 28 })
		f:add("Head", "Lock", 0.17, 1.0, 0.24, side * 0.66, 5.2, -0.46, HAIR, { 0, 0, side * 3 })
		spike(f, "Head", "LockTip", 0.44, 0.17, 0.18, side * 0.64, 4.74, -0.47, HAIR_LIGHT, 0, 180 + side * 7)
	end
	-- Bangs: pointed locks that cross over her brow.
	for _, lock in {
		{ -0.5, 0.36, 0.74, 14, HAIR }, { -0.24, 0.32, 0.6, 8, HAIR_LIGHT }, { 0.03, 0.26, 0.86, -5, HAIR }, { 0.27, 0.34, 0.62, -12, HAIR_LIGHT }, { 0.52, 0.34, 0.76, -16, HAIR },
	} do
		spike(f, "Head", "Bang", lock[3], lock[2], 0.16, lock[1], 5.98, -0.64, lock[5], 4, 180 - lock[4])
	end
	-- The tie, the short tuft that stands up over it, and a pin of three ice shards.
	f:add("Head", "Knot", 0.62, 0.5, 0.56, 0, 6.38, 0.56, HAIR, { -30, 0, 0 })
	f:add("Head", "HairTie", 0.66, 0.13, 0.6, 0, 6.32, 0.54, MINT, { -30, 0, 0 })
	for _, tuft in { { -0.24, 0.62, 52, HAIR }, { -0.12, 0.74, 24, HAIR_LIGHT }, { 0.02, 0.8, -2, HAIR }, { 0.16, 0.7, -28, HAIR_LIGHT }, { 0.24, 0.6, -58, HAIR } } do
		spike(f, "Head", "TuftUp", tuft[2], 0.32, 0.26, tuft[1], 6.5, 0.6, tuft[4], -12, tuft[3])
	end
	for _, shard in { { 0.86, -34 }, { 0.68, -54 }, { 0.56, -76 } } do
		spike(f, "Head", "Shard", shard[1], 0.17, 0.08, 0.36, 6.3, 0.36, ICE, 0, shard[2])
	end
	-- The ponytail leaves the tie, falls behind her and sweeps out to her left. Each strand is a line of points { x, y, z, width, colour }.
	local function tail(points, thick)
		ribbon(f, "Tail", points, thick, BACK, function(y)
			return if y > 4.1 then "Hair1" else "Hair2"
		end)
	end
	tail({ { 0, 6.42, 0.76, 0.56, HAIR }, { -0.06, 6.2, 1.24, 0.7, HAIR }, { -0.16, 5.4, 1.52, 0.8, HAIR }, { -0.42, 4.6, 1.64, 0.76, HAIR_LIGHT }, { -0.7, 3.95, 1.68, 0.66, HAIR_FADE }, { -1.0, 3.4, 1.68, 0.54, HAIR_PALE }, { -1.34, 2.86, 1.64, 0.4, HAIR_TIP } }, 0.36)
	tail({ { -0.24, 6.3, 0.96, 0.3, HAIR_LIGHT }, { -0.5, 5.7, 1.4, 0.34, HAIR_LIGHT }, { -0.78, 4.8, 1.56, 0.36, HAIR }, { -1.2, 4.0, 1.56, 0.32, HAIR_FADE }, { -1.7, 3.4, 1.5, 0.24, HAIR_PALE }, { -2.14, 3.24, 1.46, 0.15, HAIR_TIP } }, 0.26)
	tail({ { 0.22, 6.3, 0.96, 0.3, HAIR }, { 0.34, 5.6, 1.42, 0.34, HAIR_LIGHT }, { 0.26, 4.6, 1.56, 0.34, HAIR }, { 0.04, 3.7, 1.58, 0.28, HAIR_FADE }, { -0.12, 2.9, 1.52, 0.2, HAIR_PALE } }, 0.28)
	tail({ { -0.6, 5.2, 1.6, 0.2, HAIR_DARK }, { -1.06, 4.6, 1.66, 0.2, HAIR_DARK }, { -1.5, 4.3, 1.66, 0.16, HAIR_LIGHT }, { -1.84, 4.42, 1.62, 0.1, HAIR_PALE } }, 0.16)
	spike(f, "Hair2", "TailTip", 0.66, 0.4, 0.24, -1.32, 2.9, 1.64, HAIR_TIP, 4, 146)
	spike(f, "Hair2", "TailTip", 0.5, 0.2, 0.18, -0.12, 2.94, 1.52, HAIR_TIP, 6, 170)

	-- A black top held by a harness, with a high collar.
	f:add("Chest", "Bust", 0.98, 0.42, 0.24, 0, 4.1, -0.4, BLACK)
	f:add("Chest", "NeckBand", 0.5, 0.14, 0.5, 0, 4.7, 0, hex("f2f1ef"))
	f:both("Chest", "Chest", "Collar", 0.36, 0.3, 0.16, 0.24, 4.56, -0.34, GREY, { 0, 0, -14 })
	f:add("Chest", "CollarBack", 0.82, 0.32, 0.5, 0, 4.62, 0.14, CLOTH)
	f:add("Chest", "CollarGem", 0.15, 0.15, 0.1, 0, 4.5, -0.45, MINT, { 0, 0, 45 }, "neon")
	f:add("Chest", "HarnessBand", 1.04, 0.1, 0.84, 0, 3.82, -0.03, GREY)
	f:add("Chest", "HarnessBuckle", 0.26, 0.15, 0.08, 0, 3.82, -0.46, GREY_LIGHT)
	f:both("Chest", "Chest", "Harness", 0.07, 0.62, 0.05, 0.26, 3.5, -0.3, GREY, { 0, 0, -5 })
	-- The cropped jacket: open at the front, with quilted shoulders and a steel spike on each side.
	f:both("Chest", "Chest", "Jacket", 0.3, 0.76, 0.2, 0.52, 4.16, -0.42, CLOTH, { 0, 0, -5 })
	f:both("Chest", "Chest", "JacketEdge", 0.06, 0.78, 0.22, 0.36, 4.16, -0.43, MINT_DARK, { 0, 0, -5 })
	f:add("Chest", "JacketBack", 1.24, 0.8, 0.2, 0, 4.14, 0.4, CLOTH)
	f:add("Chest", "JacketSeam", 1.28, 0.05, 0.22, 0, 4.12, 0.41, GREY)
	f:both("Chest", "Chest", "ShoulderPad", 0.6, 0.24, 0.78, 0.82, 4.46, 0, CLOTH, { 0, 0, -16 })
	f:both("Chest", "Chest", "ShoulderSeam", 0.62, 0.05, 0.8, 0.83, 4.5, 0, GREY, { 0, 0, -16 })
	for _, side in { 1, -1 } do
		spike(f, "Chest", "ShoulderSpike", 0.34, 0.16, 0.14, side * 0.52, 4.44, -0.5, STEEL, 12, side * -10)
	end
	-- Full sleeves that gather at the wrist, with a steel guard on the outside.
	f:both("ArmR", "ArmL", "Sleeve", 0.54, 0.62, 0.58, x + 0.02, 3.98, 0, CLOTH)
	f:both("ArmR", "ArmL", "SleeveBand", 0.57, 0.09, 0.61, x + 0.02, 3.72, 0, BLACK)
	f:both("ForeR", "ForeL", "SleeveLow", 0.62, 0.44, 0.66, x + 0.03, 3.36, 0.02, CLOTH)
	f:both("ForeR", "ForeL", "SleeveFold", 0.54, 0.16, 0.58, x + 0.02, 3.08, 0.01, BLACK)
	f:both("ForeR", "ForeL", "ArmGuard", 0.08, 0.36, 0.34, x + 0.35, 3.36, 0.02, GREY_LIGHT, { 45, 0, 0 })
	f:both("ForeR", "ForeL", "ArmGuardInner", 0.1, 0.2, 0.18, x + 0.36, 3.36, 0.02, CLOTH, { 45, 0, 0 })
	f:both("ForeR", "ForeL", "GloveBand", 0.42, 0.09, 0.44, x, 2.94, 0, MINT)
	f:both("ForeR", "ForeL", "GlovePlate", 0.08, 0.26, 0.28, x + 0.19, 2.76, 0, BLACK)
	-- Loose mint straps: a short one kicks out from her right arm, a long one hangs from the left.
	local function strap(joint, points)
		ribbon(f, "Strap", points, 0.05, BACK, function()
			return joint
		end)
	end
	strap("ArmR", { { x + 0.26, 4.02, 0.2, 0.15, MINT }, { x + 0.5, 3.7, 0.34, 0.15, MINT }, { x + 0.86, 3.5, 0.44, 0.15, MINT }, { x + 1.12, 3.46, 0.48, 0.16, BLACK } })
	strap("ArmL", { { -x - 0.16, 4.3, -0.34, 0.15, MINT }, { -x - 0.34, 3.86, -0.42, 0.15, MINT }, { -x - 0.42, 3.2, -0.44, 0.15, MINT }, { -x - 0.4, 2.62, -0.4, 0.15, MINT }, { -x - 0.36, 2.4, -0.38, 0.16, BLACK } })
	strap("Chest", { { -0.42, 4.4, -0.54, 0.09, MINT }, { -0.5, 4.1, -0.57, 0.09, MINT }, { -0.44, 3.8, -0.53, 0.09, MINT } })

	-- Shorts, and two belts that cross.
	f:add("Body", "Shorts", 1.1, 0.52, 0.76, 0, 2.94, 0, BLACK)
	f:both("LegR", "LegL", "ShortsLeg", 0.56, 0.54, 0.62, f.leg, 2.69, 0, BLACK)
	f:both("LegR", "LegL", "ShortsHem", 0.58, 0.05, 0.64, f.leg, 2.43, 0, GREY)
	f:add("Body", "Belt", 1.18, 0.16, 0.82, 0, 3.14, 0, CLOTH, { 0, 0, 6 })
	f:add("Body", "BeltLow", 1.22, 0.14, 0.84, 0, 2.96, 0, GREY, { 0, 0, -11 })
	f:add("Body", "Buckle", 0.42, 0.22, 0.1, 0.04, 3.14, -0.43, GREY_LIGHT, { 0, 0, 6 })
	f:add("Body", "BuckleLight", 0.07, 0.14, 0.12, -0.02, 3.13, -0.44, RED, { 0, 0, 6 }, "neon")
	f:add("Body", "BeltMint", 0.16, 0.17, 0.84, 0.38, 3.18, 0, MINT, { 0, 0, 6 })
	f:add("Body", "BeltMint", 0.1, 0.15, 0.86, -0.36, 3.03, 0, MINT, { 0, 0, -11 })
	f:add("Body", "Pouch", 0.24, 0.34, 0.4, 0.62, 2.98, -0.1, BLACK, { 0, 0, 6 })
	f:add("Body", "PouchFlap", 0.27, 0.12, 0.43, 0.62, 3.1, -0.1, GREY, { 0, 0, 6 })
	-- Long stockings, a strap round her left leg, knee guards and boots with soft folded tops.
	f:both("LegR", "LegL", "Stocking", 0.53, 0.52, 0.57, f.leg, 1.76, 0, BLACK)
	f:both("LegR", "LegL", "StockingTop", 0.55, 0.05, 0.59, f.leg, 2.02, 0, GREY_LIGHT)
	f:add("LegL", "ThighStrap", 0.55, 0.11, 0.59, -f.leg, 2.24, 0, CLOTH)
	f:add("LegL", "ThighBuckle", 0.2, 0.18, 0.08, -f.leg, 2.24, -0.3, GREY_LIGHT)
	f:both("ShinR", "ShinL", "Knee", 0.4, 0.34, 0.16, f.leg, 1.52, -0.26, GREY, { -8, 0, 0 })
	for _, side in { 1, -1 } do
		local joint = if side == 1 then "ShinR" else "ShinL"
		spike(f, joint, "KneePoint", 0.26, 0.38, 0.14, side * f.leg, 1.36, -0.27, GREY, 4, 180)
		f:add(joint, "KneeLight", 0.12, 0.12, 0.2, side * f.leg, 1.54, -0.27, MINT, { 0, 0, 45 }, "neon")
		snowflake(f, joint, side * f.leg, 1.02, -0.25, 0.24, GREY_LIGHT, 0)
	end
	f:both("ShinR", "ShinL", "Fold", 0.66, 0.2, 0.72, f.leg, 0.68, 0, GREY, { 0, 0, 5 })
	f:both("ShinR", "ShinL", "FoldLow", 0.58, 0.18, 0.64, f.leg, 0.52, 0, CLOTH, { 0, 0, -5 })
	f:both("ShinR", "ShinL", "Sole", 0.6, 0.06, 0.96, f.leg, 0.05, -0.16, MINT_DARK)
	f:both("ShinR", "ShinL", "Heel", 0.24, 0.26, 0.18, f.leg, 0.14, 0.32, GREY)

	-- One long coat tail that hangs to her left and ends in a point, over a shorter one on the right.
	f:add("Cape1", "TailTop", 1.1, 0.4, 0.1, 0, 3.0, 0.5, CLOTH, { -8, 0, 0 })
	f:add("Cape2", "CoatTail", 0.94, 1.5, 0.08, -0.38, 2.14, 0.7, CLOTH, { -10, 0, -5 })
	f:add("Cape2", "CoatEdge", 0.05, 1.5, 0.1, -0.87, 2.1, 0.7, MINT_DARK, { -10, 0, -5 })
	spike(f, "Cape2", "CoatPoint", 0.96, 0.94, 0.08, -0.45, 1.4, 0.83, CLOTH, 10, 175)
	f:add("Cape2", "CoatTailShort", 0.62, 1.1, 0.08, 0.38, 2.34, 0.64, BLACK, { -8, 0, 8 })
	spike(f, "Cape2", "CoatPoint", 0.7, 0.62, 0.08, 0.46, 1.8, 0.72, BLACK, 8, 188)
	snowflake(f, "Cape2", -0.42, 1.72, 0.84, 0.62, GREY_LIGHT, -10)

	-- The pistols. A canister sits along each barrel, and one long blade runs under it, past the muzzle and back over the wrist.
	for joint, gx in { Weapon = x, ForeL = -x } do
		f:add(joint, "Grip", 0.18, 0.3, 0.56, gx, 2.62, 0.08, GREY_LIGHT, { 12, 0, 0 })
		f:add(joint, "Frame", 0.27, 1.24, 0.34, gx, 2.12, -0.27, BLACK)
		f:add(joint, "FrameBack", 0.23, 0.28, 0.24, gx, 2.78, -0.3, GREY, { 20, 0, 0 })
		f:add(joint, "TopRail", 0.15, 1.0, 0.1, gx, 2.04, -0.48, GREY)
		f:add(joint, "Canister", 0.33, 0.62, 0.17, gx, 1.98, -0.3, GREY_LIGHT)
		f:add(joint, "CanisterCore", 0.35, 0.26, 0.12, gx, 1.98, -0.3, MINT, nil, "neon")
		f:add(joint, "Light", 0.3, 0.1, 0.1, gx, 2.48, -0.32, RED, nil, "neon")
		f:add(joint, "Barrel", 0.19, 0.5, 0.22, gx, 1.3, -0.29, STEEL_DARK)
		f:add(joint, if joint == "Weapon" then "Muzzle" else "MuzzleL", 0.24, 0.13, 0.27, gx, 1.02, -0.29, BLACK)
		f:add(joint, "BladeMount", 0.16, 0.24, 0.4, gx, 1.72, 0.08, GREY)
		f:add(joint, "Blade", 0.08, 1.2, 0.32, gx, 1.46, 0.3, STEEL, { 9, 0, 0 })
		f:add(joint, "BladeCore", 0.1, 1.1, 0.13, gx, 1.5, 0.24, BLACK, { 9, 0, 0 })
		f:add(joint, "BladeTip", 0.08, 1.05, 0.32, gx, 0.35, 0.12, STEEL, { 189, 0, 0 }, "wedge")
		f:add(joint, "BladeBack", 0.08, 0.8, 0.28, gx, 2.42, 0.48, STEEL, { -8, 0, 0 })
		f:add(joint, "BladeBackCore", 0.1, 0.7, 0.11, gx, 2.38, 0.44, BLACK, { -8, 0, 0 })
		f:add(joint, "BladeSpur", 0.08, 0.9, 0.28, gx, 3.24, 0.66, STEEL, { 16, 0, 0 }, "wedge")
	end
	-- One pistol held up beside her head, the other low at her side.
	calm(f, { ArmR = { 14, 0, 30 }, ForeR = { 112, 0, 30 }, Weapon = { 40, 65, 0 }, ArmL = { 2, 0, -24 }, ForeL = { 16, 0, 4 } }, 12)
	Moves.twin(f)
	table.insert(outriders, f:finish(7.1))
end

-- Ragna: a pack mother. Scarlet hair, ash-grey fur, dark leather and iron, a fanged glaive. ------------------------
do
	local HAIR, HAIR_LIGHT, HAIR_DARK = hex("b8261f"), hex("e0523a"), hex("7d1a1a")
	local FUR, FUR_LIGHT, LEATHER, LEATHER_LIGHT = hex("8d8791"), hex("c6c1c9"), hex("2a2228"), hex("4a3a40")
	local IRON, GOLD, FANG, FANG_LIGHT = hex("5b5660"), hex("c99844"), hex("ff3d5c"), hex("ffb0bc")
	local SKIN = hex("efc4a6")
	local f = figure("Ragna", {
		legs = LEATHER, boots = LEATHER_LIGHT, metal = GOLD, body = LEATHER, waist = LEATHER_LIGHT, sleeve = LEATHER, fore = LEATHER_LIGHT, hand = LEATHER, skin = SKIN, shade = hex("d0997a"),
	}, 1.06)
	-- Fierce: heavy lashes, war paint and a crooked smile.
	face(f, {
		skin = SKIN, shade = hex("d8a585"), iris = hex("e0483a"), brow = HAIR_DARK, eye = { 0.33, 0.27, 0.3, 0.01, 11 }, lash = "wing",
		brows = { 0.4, 0.075, 22, 0.02 }, nose = "small", mouth = "smirk", mouthWidth = 0.24, lip = hex("a02c34"), chin = { 0.6, 0.1 }, soft = true,
	})
	f:both("Head", "Head", "Paint", 0.34, 0.07, 0.03, 0.4, 5.0, -0.562, FANG, { 0, 0, -12 })
	hair(f, HAIR, HAIR_DARK, { { -0.42, 5.76, -0.6, 0.44, 0.54, -26 }, { 0.12, 5.88, -0.62, 0.5, 0.4, 20, HAIR_LIGHT }, { 0.54, 5.66, -0.56, 0.3, 0.6, 14 }, { -0.1, 6.24, -0.1, 0.8, 0.3, 6, HAIR_LIGHT } })
	f:both("Head", "Head", "Wave", 0.32, 1.3, 0.34, 0.76, 4.86, -0.1, HAIR, { 0, 0, 10 })
	f:both("Head", "Head", "Wave", 0.26, 0.8, 0.28, 0.86, 4.0, -0.16, HAIR_LIGHT, { 0, 0, -14 })
	for _, strand in { { -0.5, 0.6, 1.7, -12, HAIR }, { 0.5, 0.6, 1.7, 12, HAIR }, { 0, 0.7, 1.8, 0, HAIR_LIGHT }, { -0.98, 0.34, 1.3, -26, HAIR_DARK }, { 0.98, 0.34, 1.3, 26, HAIR_DARK } } do
		f:add("Hair1", "Strand", strand[2], strand[3], 0.38, strand[1], 4.6, 0.94, strand[5], { -8, 0, strand[4] })
	end
	-- A wolf skull worn as a crown.
	f:add("Head", "Skull", 0.7, 0.34, 0.6, 0, 6.3, -0.42, hex("e6dccb"), { -14, 0, 0 })
	f:add("Head", "SkullSnout", 0.42, 0.24, 0.36, 0, 6.2, -0.8, hex("cfc2ae"), { -4, 0, 0 })
	f:both("Head", "Head", "SkullEye", 0.16, 0.12, 0.08, 0.2, 6.32, -0.74, FANG, { 0, 0, 20 }, "neon")
	f:both("Head", "Head", "SkullEar", 0.16, 0.44, 0.12, 0.34, 6.58, -0.24, hex("e6dccb"), { -10, 0, -18 })
	-- A thick fur mantle that becomes a cape.
	f:add("Chest", "Mantle", 1.9, 0.44, 1.0, 0, 4.56, 0.22, FUR)
	f:both("Chest", "Chest", "MantleTuft", 0.56, 0.5, 0.96, 0.96, 4.46, 0.08, FUR_LIGHT, { 0, 0, -24 })
	f:both("Chest", "Chest", "MantleTuft", 0.4, 0.4, 0.8, 1.2, 4.2, 0.1, FUR, { 0, 0, -40 })
	f:add("Cape1", "FurCape", 1.7, 1.6, 0.26, 0, 3.6, 0.72, FUR, { -5, 0, 0 })
	f:both("Cape2", "Cape2", "FurCape", 0.7, 1.7, 0.22, 0.42, 2.1, 0.88, FUR, { -7, 0, 5 })
	f:both("Cape2", "Cape2", "FurTip", 0.5, 0.5, 0.27, 0.48, 1.2, 1.0, FUR_LIGHT, { -7, 0, 45 })
	-- Leather and iron with a tooth necklace.
	f:add("Chest", "Breastplate", 1.1, 0.6, 0.16, 0, 4.1, -0.44, LEATHER_LIGHT)
	f:both("Chest", "Chest", "PlateTrim", 0.5, 0.08, 0.1, 0.27, 3.84, -0.52, GOLD, { 0, 0, 12 })
	for index = -2, 2 do
		f:add("Chest", "Tooth", 0.1, 0.26, 0.08, index * 0.18, 4.42 - (2 - math.abs(index)) * 0.06, -0.54, hex("f0e8d8"), { 0, 0, index * 8 })
	end
	f:add("Chest", "Corset", 1.08, 0.5, 0.76, 0, 3.5, 0, LEATHER)
	for step = 0, 2 do
		f:add("Chest", "Lace", 0.34, 0.06, 0.06, 0, 3.66 - step * 0.15, -0.4, GOLD)
	end
	f:add("Body", "Belt", 1.3, 0.24, 0.9, 0, 3.12, 0, LEATHER_LIGHT)
	f:add("Body", "BeltGem", 0.32, 0.32, 0.12, 0, 3.12, -0.48, GOLD, { 0, 0, 45 })
	f:add("Body", "BeltGem", 0.18, 0.18, 0.14, 0, 3.12, -0.52, FANG, { 0, 0, 45 }, "neon")
	f:both("Body", "Body", "Tasset", 0.52, 0.8, 0.14, 0.36, 2.68, -0.44, LEATHER_LIGHT, { 8, 0, 7 })
	f:both("Body", "Body", "TassetSide", 0.16, 0.86, 0.76, 0.72, 2.66, 0, LEATHER_LIGHT, { 0, 0, 12 })
	f:both("Body", "Body", "TassetTrim", 0.56, 0.09, 0.17, 0.42, 2.3, -0.5, GOLD, { 8, 0, 7 })
	f:both("ShinR", "ShinL", "FurTop", 0.78, 0.3, 0.82, f.leg, 1.54, 0, FUR)
	f:both("ShinR", "ShinL", "Greave", 0.46, 0.76, 0.16, f.leg, 0.98, -0.38, IRON, { -4, 0, 0 })
	f:both("ForeR", "ForeL", "Bracer", 0.56, 0.42, 0.58, f.arm, 3.26, 0, IRON)
	f:both("ForeR", "ForeL", "Claw", 0.1, 0.34, 0.1, f.arm + 0.28, 3.0, -0.2, GOLD, { 0, 0, 14 })
	-- The glaive: a dark pole and a long hooked blade with three fangs down its back.
	local x = f.arm
	f:add("Weapon", "Shaft", 0.19, 5.6, 0.19, x, 1.9, 0, LEATHER)
	f:add("Weapon", "Wrap", 0.25, 0.8, 0.25, x, 2.76, 0, HAIR_DARK)
	f:add("Weapon", "Butt", 0.14, 0.6, 0.14, x, 4.9, 0, GOLD, { 0, 45, 0 })
	f:add("Weapon", "Socket", 0.36, 0.5, 0.4, x, -0.7, 0, GOLD)
	f:add("Weapon", "SocketGem", 0.4, 0.22, 0.22, x, -0.7, 0, FANG, { 45, 0, 0 }, "neon")
	for step = 0, 4 do
		local down, forward = -1.1 - step * 0.46, -0.02 * step * step - 0.1
		f:add("Weapon", "Blade", 0.13, 0.56, 0.62 - step * 0.1, x, down, forward, IRON, { step * 7, 0, 0 })
		f:add("Weapon", if step == 2 then "Edge" else "BladeEdge", 0.08, 0.56, 0.1, x, down, forward - 0.33 + step * 0.05, FANG, { step * 7, 0, 0 }, "neon")
	end
	for step = 0, 2 do
		f:add("Weapon", "Fang", 0.11, 0.18, 0.5 - step * 0.08, x, -1.1 - step * 0.5, 0.38 - step * 0.08, GOLD, { 34, 0, 0 })
	end
	f:add("Weapon", "FurTie", 0.36, 0.4, 0.36, x, -0.3, 0, FUR_LIGHT, { 0, 45, 0 })
	f:add("Weapon", "Point", 0.08, 0.3, 0.12, x, -3.2, -0.44, FANG_LIGHT, { 30, 0, 0 }, "neon")
	Figure.turnWeapon(f)
	calm(f, Figure.UPRIGHT, 12)
	Moves.spear(f)
	table.insert(outriders, f:finish(7.1))
end

-- Orsen: a long-range hunter. Midnight hair, graphite greatcoat, a pale half-cloak and a silver rifle. --------------
do
	local COAT, COAT_LIGHT, BLACK = hex("3a3b42"), hex("54565f"), hex("1f2026")
	local HAIR, HAIR_LIGHT, CLOAK, CLOAK_LINING = hex("2c49a8"), hex("4a6cd0"), hex("dfe3ea"), hex("8fa4d0")
	local BRASS, BRASS_DARK, SILVER, SILVER_DARK, GEM = hex("cba65c"), hex("94743a"), hex("bcc3ce"), hex("757d8b"), hex("6fb8ff")
	local SKIN = hex("f3d2ba")
	local f = figure("Orsen", {
		legs = COAT, boots = BLACK, metal = BRASS_DARK, body = COAT, waist = COAT, sleeve = COAT, fore = BLACK, hand = BLACK, skin = SKIN, shade = hex("d5a88d"),
	}, 1.06)
	-- Patient: calm grey eyes, straight brows, a slight smile.
	face(f, {
		skin = SKIN, shade = hex("deb498"), iris = hex("8fb0d8"), brow = hex("22388a"), eye = { 0.31, 0.22, 0.3, 0, 4 }, lid = 0.12, lash = "thin",
		brows = { 0.34, 0.06, 6, 0.01 }, nose = "long", mouth = "smile", mouthWidth = 0.13, lip = hex("ac7063"), chin = { 0.62, 0.14 },
	})
	hair(f, HAIR, hex("20367f"), { { -0.4, 5.72, -0.6, 0.34, 0.66, -16 }, { 0, 5.8, -0.62, 0.24, 0.56, 8, HAIR_LIGHT }, { 0.42, 5.7, -0.6, 0.36, 0.7, 18 }, { -0.66, 5.1, -0.44, 0.17, 1.2, -5 }, { 0.68, 5.0, -0.44, 0.17, 1.4, 5, HAIR_LIGHT } })
	f:add("Head", "HairTie", 0.42, 0.24, 0.4, 0, 6.2, 0.44, BRASS, { -30, 0, 0 })
	f:add("Head", "Topknot", 0.62, 0.56, 0.56, 0, 6.42, 0.56, HAIR, { -30, 0, 10 })
	f:add("Hair1", "Tail", 0.56, 1.9, 0.36, 0, 5.0, 1.0, HAIR, { -9, 0, 0 })
	f:add("Hair2", "Tail", 0.42, 1.7, 0.3, 0.06, 3.4, 1.24, HAIR_LIGHT, { -9, 0, 5 })
	-- A brass monocle sight pushed up on a band in place of anything modern.
	f:add("Head", "SightBand", 1.43, 0.09, 1.32, 0, 5.86, 0.05, BLACK, { 0, 0, -6 })
	f:add("Head", "Sight", 0.32, 0.32, 0.2, 0.42, 5.88, -0.7, BRASS)
	f:add("Head", "SightLens", 0.2, 0.2, 0.22, 0.42, 5.88, -0.72, GEM, nil, "neon")
	-- The greatcoat: one crossed flap, a row of buttons, a crescent buckle and long skirts.
	f:add("Chest", "HighCollar", 0.86, 0.36, 0.8, 0, 4.62, 0, BLACK)
	f:add("Chest", "Flap", 0.72, 1.2, 0.12, -0.18, 3.96, -0.44, COAT_LIGHT, { 0, 0, -8 })
	for step = 0, 3 do
		f:add("Chest", "Button", 0.13, 0.13, 0.08, 0.26 - step * 0.03, 4.34 - step * 0.26, -0.5, BRASS)
	end
	coat(f, COAT, CLOAK_LINING, BRASS_DARK)
	f:add("Body", "Belt", 1.3, 0.26, 0.88, 0, 3.14, 0, BLACK)
	f:add("Body", "Crescent", 0.36, 0.36, 0.1, 0, 3.14, -0.46, BRASS, { 0, 0, 45 })
	f:add("Body", "CrescentCut", 0.24, 0.24, 0.12, 0.08, 3.2, -0.47, BLACK, { 0, 0, 45 })
	f:both("LegR", "LegL", "Skirt", 0.6, 1.5, 0.12, f.leg + 0.05, 2.2, -0.42, COAT, { 4, 0, 5 })
	f:both("LegR", "LegL", "SkirtPoint", 0.24, 0.24, 0.14, f.leg + 0.12, 1.5, -0.47, BRASS, { 4, 0, 45 })
	f:both("ShinR", "ShinL", "BootTop", 0.72, 0.24, 0.76, f.leg, 1.6, 0, COAT_LIGHT)
	f:both("ShinR", "ShinL", "BootButton", 0.08, 0.12, 0.12, f.leg + 0.34, 1.3, -0.1, BRASS)
	-- A pale cloak hangs from the left shoulder under a sun brooch.
	f:add("Chest", "CloakShoulder", 0.86, 0.22, 1.06, -0.72, 4.58, 0.04, CLOAK, { 0, 0, 12 })
	f:add("Chest", "Brooch", 0.38, 0.38, 0.1, -0.5, 4.4, -0.5, BRASS, { 0, 0, 45 })
	f:add("Chest", "Brooch", 0.38, 0.38, 0.09, -0.5, 4.4, -0.5, BRASS_DARK)
	f:add("Chest", "BroochGem", 0.2, 0.2, 0.14, -0.5, 4.4, -0.53, GEM, { 0, 0, 45 }, "neon")
	f:add("Chest", "BroochChain", 0.06, 0.9, 0.06, -0.3, 3.9, -0.54, BRASS, { 0, 0, 10 })
	f:add("Cape1", "Cloak", 0.86, 1.7, 0.1, -0.68, 3.6, 0.76, CLOAK, { -6, 0, -5 })
	f:add("Cape2", "Cloak", 0.96, 2.2, 0.1, -0.78, 1.9, 1.0, CLOAK, { -8, 0, -7 })
	f:add("Cape2", "CloakLining", 0.86, 2.1, 0.05, -0.76, 1.92, 0.93, CLOAK_LINING, { -8, 0, -7 })
	f:both("ArmR", "ArmL", "ArmMark", 0.5, 0.12, 0.54, f.arm, 3.9, 0, BRASS_DARK)
	f:both("ForeR", "ForeL", "Cuff", 0.6, 0.3, 0.62, f.arm, 3.4, 0, COAT_LIGHT)
	-- The rifle: a dark stock behind the hand and a long engraved barrel.
	local x = f.arm
	f:add("Weapon", "Stock", 0.24, 1.2, 0.5, x, 3.6, 0.2, hex("3a2620"), { -10, 0, 0 })
	f:add("Weapon", "StockPlate", 0.28, 0.12, 0.54, x, 4.2, 0.32, BRASS, { -10, 0, 0 })
	f:add("Weapon", "Grip", 0.2, 0.5, 0.26, x, 2.78, 0.04, hex("3a2620"))
	f:add("Weapon", "Lock", 0.3, 0.8, 0.4, x, 2.3, -0.16, SILVER_DARK)
	f:add("Weapon", "LockPlate", 0.34, 0.4, 0.24, x, 2.3, -0.16, BRASS)
	f:add("Weapon", "Forestock", 0.24, 1.3, 0.24, x, 1.3, -0.12, hex("3a2620"))
	f:add("Weapon", "Barrel", 0.2, 3.6, 0.2, x, 0.2, -0.28, SILVER)
	for step = 0, 3 do
		f:add("Weapon", "Band", 0.26, 0.1, 0.27, x, 1.5 - step * 0.8, -0.27, if step % 2 == 0 then BRASS else SILVER_DARK)
	end
	f:add("Weapon", "Scope", 0.18, 0.9, 0.18, x, 1.9, -0.5, BLACK)
	f:add("Weapon", "ScopeLens", 0.2, 0.08, 0.2, x, 1.42, -0.5, GEM, nil, "neon")
	f:add("Weapon", "Muzzle", 0.28, 0.24, 0.28, x, -1.66, -0.28, BRASS)
	calm(f, Figure.SHOULDER, -10)
	Moves.aim(f)
	table.insert(outriders, f:finish(6.9))
end

fs.writeFile("assets/Outriders.rbxm", roblox.serializeModel(outriders))
print("wrote assets/Outriders.rbxm")
