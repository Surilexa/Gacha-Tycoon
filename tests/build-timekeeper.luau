-- Builds the Ultimate companion Orrin and his library out of smooth blocks and saves them to assets/Timekeeper.rbxm.
-- Run from the project folder:  lune run tests/build-timekeeper.luau
-- "Muzzle" is where a shot leaves from.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Character = require("./character")
local Figure = require("./figure")
local Moves = require("./moves")

local hex = Character.hex
local Vector3 = roblox.Vector3
local sin, cos, pi = math.sin, math.cos, math.pi

-- Orrin: a scholar who counts what time has left. A cream shirt with wide lapels, a dark green coat slipped off his
-- shoulders, a brass dial, an armful of books and numbers that circle him.
local HAIR, HAIR_LIGHT, HAIR_DARK, HAIR_GLOSS = hex("3a2f30"), hex("57473f"), hex("271f23"), hex("7a6557")
local SHIRT, SHIRT_LIGHT, SHIRT_SHADE, BLACK, BLACK_LIGHT = hex("ece8d3"), hex("fbf8ea"), hex("c9c7ac"), hex("22222c"), hex("363744")
local COAT, COAT_LIGHT, COAT_DARK, MINT, MINT_SHADE = hex("1f2f30"), hex("30484a"), hex("141e21"), hex("aee0cf"), hex("6fa99b")
local TROUSERS, TROUSERS_DARK, LEATHER, LEATHER_LIGHT = hex("76592f"), hex("584121"), hex("3a251c"), hex("553829")
local GOLD, GOLD_LIGHT, GOLD_DARK, SILVER = hex("c99b45"), hex("f0d08a"), hex("86622a"), hex("b9bfc4")
local PAPER, PAPER_SHADE, ORANGE, GLOW, INK = hex("f4efdf"), hex("d5ccb6"), hex("ec5a1e"), hex("a8ffe0"), hex("2a2430")
local SKIN, SKIN_SHADE = hex("f0d0b8"), hex("d3a88f")

local f = Figure.new("Orrin", {
	legs = TROUSERS, boots = LEATHER, metal = LEATHER_LIGHT, body = SHIRT, waist = SHIRT, sleeve = SHIRT, hand = SKIN, skin = SKIN, shade = BLACK,
}, 1.06)
local x = f.arm
local add = function(...) f:add(...) end

-- Tired amber eyes, a straight mouth and a shadow of a beard.
Figure.face(f, {
	skin = SKIN, shade = SKIN_SHADE, iris = hex("c98a34"), brow = HAIR_DARK, eye = { 0.31, 0.2, 0.3, 0, -3 }, lid = 0.38, lidColor = hex("c79a86"), lash = "thin",
	brows = { 0.36, 0.07, -5, 0.06 }, nose = "small", mouth = "line", mouthWidth = 0.23, lip = hex("a8645a"), chin = { 0.66, 0.16 },
})
f:both("Head", "Head", "EyeShadow", 0.26, 0.04, 0.03, 0.3, 5.06, -0.565, SKIN_SHADE, { 0, 0, -8 })
f:both("Head", "Head", "Jaw", 0.1, 0.3, 0.03, 0.56, 4.8, -0.55, hex("dfbba4"), { 0, 0, -20 })

-- Hair: a rumpled crown, long bangs that fall over his eyes, and a low tail over the right shoulder with a white bow.
add("Head", "HairCap", 1.42, 0.52, 1.34, 0, 5.86, 0.06, HAIR)
add("Head", "HairTop", 1.14, 0.24, 1.06, 0.02, 6.18, 0.08, HAIR)
f:both("Head", "Head", "HairCurve", 0.28, 0.28, 1.2, 0.56, 6.06, 0.08, HAIR, { 0, 0, 45 })
add("Head", "HairBack", 1.4, 1.0, 0.44, 0, 5.46, 0.6, HAIR)
add("Head", "HairNape", 1.1, 0.5, 0.36, 0.08, 4.88, 0.54, HAIR_DARK, { 0, 0, 8 })
f:both("Head", "Head", "HairSide", 0.18, 0.8, 0.94, 0.68, 5.6, 0.14, HAIR)
f:both("Head", "Head", "Ear", 0.1, 0.26, 0.2, 0.66, 5.1, -0.02, SKIN)
for _, w in { -- locks that stand up and wave: x, y, z, width, height, tilt, lean, colour
	{ -0.34, 6.3, -0.12, 0.4, 0.3, 34, 10, HAIR_LIGHT }, { 0.12, 6.36, -0.2, 0.46, 0.24, -14, 14, HAIR_LIGHT }, { 0.44, 6.24, 0.1, 0.36, 0.34, -36, 0, HAIR },
	{ -0.1, 6.34, 0.32, 0.5, 0.26, 12, -16, HAIR }, { -0.7, 5.94, 0.22, 0.22, 0.5, 24, -10, HAIR_LIGHT }, { 0.72, 5.9, 0.26, 0.22, 0.52, -22, -10, HAIR_LIGHT },
	{ -0.36, 5.9, 0.8, 0.44, 0.6, 16, -22, HAIR_LIGHT }, { 0.3, 5.8, 0.84, 0.42, 0.66, -14, -18, HAIR }, { 0.02, 5.36, 0.86, 0.36, 0.7, -10, -8, HAIR_LIGHT },
	{ -0.5, 5.2, 0.74, 0.32, 0.66, 14, -4, HAIR }, { 0.46, 5.16, 0.74, 0.32, 0.6, 10, 0, HAIR_DARK },
	{ -0.84, 5.6, 0.1, 0.16, 0.5, -26, 0, HAIR }, { -0.8, 5.22, 0.2, 0.15, 0.44, 32, 0, HAIR_LIGHT }, { 0.84, 5.58, 0.12, 0.16, 0.48, 28, 0, HAIR }, { 0.8, 5.2, 0.24, 0.15, 0.4, -30, 0, HAIR_LIGHT },
	{ -0.62, 4.78, 0.44, 0.2, 0.46, -28, 0, HAIR }, { -0.34, 4.6, 0.66, 0.2, 0.5, 18, -14, HAIR_LIGHT }, { -0.06, 4.56, 0.7, 0.18, 0.46, -16, -14, HAIR },
	{ -0.24, 6.52, 0.02, 0.12, 0.26, 40, 0, HAIR }, { 0.28, 6.48, 0.06, 0.12, 0.22, -48, 0, HAIR_LIGHT },
} do
	add("Head", "Wave", w[4], w[5], 0.26, w[1], w[2], w[3], w[8], { w[7], 0, w[6] })
end
-- Each bang is a root and a tip that bends the other way, so it falls in a wave.
for _, b in { -- x, top, width, length, bend, z, colour
	{ -0.54, 6.02, 0.26, 1.12, -14, -0.62, HAIR }, { -0.36, 6.08, 0.24, 0.92, 16, -0.66, HAIR_LIGHT }, { -0.14, 6.12, 0.24, 1.14, -12, -0.65, HAIR },
	{ 0.06, 6.12, 0.22, 0.96, 18, -0.68, HAIR_LIGHT }, { 0.24, 6.1, 0.24, 0.84, -18, -0.64, HAIR }, { 0.42, 6.06, 0.24, 1.06, 14, -0.67, HAIR_LIGHT }, { 0.58, 6.0, 0.24, 1.14, -10, -0.61, HAIR },
} do
	local turn, half = math.rad(b[5]), b[4] / 2
	add("Head", "Bang", b[3], half + 0.08, 0.16, b[1] - sin(-turn) * half / 2, b[2] - half / 2, b[6], b[7], { 0, 0, b[5] })
	add("Head", "BangTip", b[3] * 0.56, half, 0.12, b[1] + sin(turn) * half * 0.6, b[2] - half * 1.42, b[6] + 0.01, b[7], { 0, 0, -b[5] * 1.4 })
end
add("Head", "Gloss", 0.5, 0.05, 0.05, -0.2, 6.0, -0.75, HAIR_GLOSS, { 0, 0, 8 })
add("Head", "Gloss", 0.28, 0.05, 0.05, 0.32, 5.98, -0.75, HAIR_GLOSS, { 0, 0, -10 })
for _, side in { 1, -1 } do -- long loose strands in front of the ears
	add("Head", "Lock", 0.17, 0.7, 0.26, side * 0.67, 5.36, -0.42, HAIR, { 0, 0, side * 4 })
	add("Head", "Lock", 0.13, 0.56, 0.18, side * 0.64, 4.84, -0.44, HAIR_LIGHT, { 0, 0, side * -14 })
	add("Head", "LockTip", 0.08, 0.3, 0.1, side * 0.64, 4.5, -0.45, HAIR, { 0, 0, side * 24 })
end
add("Hair1", "TailRoot", 0.36, 0.34, 0.36, 0.6, 4.92, 0.42, HAIR_DARK, { 0, 0, 30 })
add("Head", "TailTie", 0.3, 0.13, 0.32, 0.76, 4.82, 0.12, SHIRT_LIGHT, { 0, 0, 34 })
for _, side in { 1, -1 } do
	add("Head", "BowLoop", 0.36, 0.17, 0.07, 0.8 + side * 0.2, 4.9 + side * 0.07, -0.24, SHIRT_LIGHT, { 0, 0, side * 22 + 14 })
	add("Head", "BowTail", 0.09, 0.56, 0.05, 0.82 + side * 0.13, 4.54, -0.25, SHIRT_LIGHT, { 0, 0, side * 16 })
end
add("Head", "BowKnot", 0.13, 0.15, 0.11, 0.8, 4.86, -0.26, SHIRT_SHADE)
add("Head", "Tail", 0.36, 0.56, 0.34, 0.8, 4.5, -0.08, HAIR, { 10, 0, 12 })
add("Head", "Tail", 0.14, 0.5, 0.2, 0.99, 4.5, -0.02, HAIR_LIGHT, { 10, 0, 30 })
add("Head", "Tail", 0.26, 0.5, 0.26, 0.8, 4.12, -0.2, HAIR_LIGHT, { 14, 0, -14 })
add("Head", "TailTip", 0.13, 0.4, 0.15, 0.74, 3.84, -0.32, HAIR, { 10, 0, 14 })

-- A high black collar with small gold buttons, and the open shirt with its wide pointed lapels.
add("Chest", "HighCollar", 0.62, 0.36, 0.62, 0, 4.66, -0.02, BLACK)
add("Chest", "CollarFold", 0.66, 0.1, 0.66, 0, 4.6, -0.02, BLACK_LIGHT)
add("Chest", "Under", 0.56, 0.66, 0.1, 0, 4.24, -0.42, BLACK)
add("Chest", "Under", 0.34, 0.36, 0.1, 0, 3.84, -0.42, BLACK, { 0, 0, 45 })
for step = 0, 3 do
	add("Chest", "Button", 0.07, 0.07, 0.06, 0.09, 4.66 - step * 0.13, -0.36 - math.min(step, 1) * 0.13, GOLD_LIGHT, nil, "ball")
	add("Chest", "Stitch", 0.13, 0.025, 0.03, 0.2, 4.4 - step * 0.09, -0.475, GOLD, { 0, 0, 14 })
end
for _, side in { 1, -1 } do
	add("Chest", "Shirt", 0.42, 1.16, 0.12, side * 0.46, 3.94, -0.45, SHIRT, { 0, 0, side * -8 })
	add("Chest", "Lapel", 0.36, 0.72, 0.08, side * 0.45, 4.18, -0.54, SHIRT_LIGHT, { 0, 0, side * -22 })
	add("Chest", "LapelPoint", 0.3, 0.3, 0.075, side * 0.6, 4.02, -0.535, SHIRT_LIGHT, { 0, 0, side * 20 })
	add("Chest", "LapelEdge", 0.04, 0.8, 0.09, side * 0.26, 4.12, -0.545, SHIRT_SHADE, { 0, 0, side * -22 })
	add("Chest", "CollarWing", 0.46, 0.3, 0.09, side * 0.42, 4.6, -0.42, SHIRT_LIGHT, { -18, 0, side * -30 })
	add("Chest", "CollarBack", 0.12, 0.3, 0.6, side * 0.42, 4.66, -0.04, SHIRT_LIGHT, { 0, 0, side * -16 })
	add("Chest", "Fold", 0.05, 0.6, 0.05, side * 0.42, 3.42, -0.42, SHIRT_SHADE, { 0, 0, side * 14 })
end
add("Chest", "ShirtLow", 1.08, 0.6, 0.76, 0, 3.46, 0, SHIRT)
add("Chest", "ShirtSeam", 0.04, 0.5, 0.05, 0, 3.44, -0.385, SHIRT_SHADE)
-- Loose sleeves, gathered at the cuff.
f:both("ArmR", "ArmL", "Sleeve", 0.58, 0.84, 0.62, x + 0.02, 3.94, 0, SHIRT)
f:both("ForeR", "ForeL", "Sleeve", 0.62, 0.42, 0.66, x + 0.01, 3.38, 0.02, SHIRT)
f:both("ForeR", "ForeL", "SleeveFold", 0.55, 0.12, 0.59, x + 0.01, 3.16, 0.01, SHIRT_SHADE)
f:both("ForeR", "ForeL", "Cuff", 0.5, 0.2, 0.52, x, 3.02, 0, SHIRT_LIGHT)
-- Gold needles through the left lapel, with mint thread.
for step = 0, 4 do
	add("Chest", "Needle", 0.035, 0.3, 0.035, -0.4 - step * 0.05, 4.34 - step * 0.11, -0.6, if step % 2 == 0 then GOLD else MINT_SHADE, { 0, 0, 58 - step * 7 })
end

-- The brass dial on his right shoulder: a fan of letters, a drum of rings and long needles, tied on with paper.
local dx, dy, dz = 0.92, 4.36, -0.5
for step = -3, 3 do
	local turn = step * 24
	local r = math.rad(turn)
	add("Chest", "DialBand", 0.19, 0.12, 0.07, dx + sin(r) * 0.42, dy - cos(r) * 0.42, dz, GOLD, { 0, 0, turn })
	add("Chest", "DialRing", 0.15, 0.13, 0.065, dx + sin(r) * 0.31, dy - cos(r) * 0.31, dz, PAPER, { 0, 0, turn })
	add("Chest", "DialMark", 0.03, 0.08, 0.075, dx + sin(r) * 0.31, dy - cos(r) * 0.31, dz, INK, { 0, 0, turn })
	if step % 2 ~= 0 then
		add("Chest", "DialNeedle", 0.035, 0.66, 0.035, dx + sin(r) * 0.34, dy - cos(r) * 0.34, dz - 0.05, GOLD_LIGHT, { 0, 0, turn })
	end
end
add("Chest", "DialPlate", 0.4, 0.26, 0.05, dx, dy - 0.14, dz, GOLD_DARK)
for step = -2, 2 do
	add("Chest", "Drum", 0.11, 0.19, 0.19, dx + step * 0.12, dy + 0.06, dz - 0.03, if step % 2 == 0 then GOLD_LIGHT else SILVER)
end
f:add("Chest", "DrumBar", 0.76, 0.06, 0.06, dx, dy + 0.2, dz - 0.02, GOLD, { 0, 0, 6 })
add("Chest", "PaperTie", 0.22, 0.46, 0.05, dx - 0.12, dy + 0.34, dz + 0.1, PAPER, { -30, 0, 14 })
add("Chest", "PaperTie", 0.2, 0.05, 0.5, dx - 0.16, dy + 0.5, dz + 0.42, PAPER, { 0, 0, 14 })

-- The coat has slipped off his shoulders: it wraps his upper arms and falls behind him, mint inside.
for joint, side in { ArmR = 1, ArmL = -1 } do
	add(joint, "CoatArm", 0.16, 1.0, 0.94, side * (x + 0.36), 3.66, 0.1, COAT, { 0, 0, side * 5 })
	add(joint, "CoatArmTurn", 0.2, 0.2, 1.0, side * (x + 0.34), 4.14, 0.1, MINT, { 0, 0, side * 14 })
	add(joint, "CoatEdge", 0.18, 1.02, 0.09, side * (x + 0.36), 3.66, -0.38, MINT_SHADE, { 0, 0, side * 5 })
	add(joint, "CoatArmBack", 0.66, 1.0, 0.14, side * x, 3.6, 0.5, COAT)
end
add("Cape1", "CoatBack", 2.0, 1.5, 0.14, 0, 3.36, 0.68, COAT, { -5, 0, 0 })
add("Cape1", "CoatCollar", 2.06, 0.34, 0.2, 0, 4.1, 0.64, COAT_LIGHT, { -14, 0, 0 })
add("Cape1", "CollarLining", 2.0, 0.12, 0.24, 0, 4.28, 0.64, MINT, { -14, 0, 0 })
add("Cape1", "CoatSeam", 0.05, 1.4, 0.16, 0, 3.32, 0.69, COAT_DARK, { -5, 0, 0 })
for _, side in { 1, -1 } do
	add("Cape2", "CoatTail", 1.0, 2.2, 0.13, side * 0.56, 1.72, 0.84, COAT, { -7, 0, side * 6 })
	add("Cape2", "CoatLining", 0.92, 2.12, 0.05, side * 0.56, 1.74, 0.75, MINT_SHADE, { -7, 0, side * 6 })
	add("Cape2", "CoatHem", 1.04, 0.1, 0.17, side * 0.67, 0.64, 0.97, COAT_LIGHT, { -7, 0, side * 6 })
	add("Cape2", "CoatWing", 0.12, 1.9, 0.5, side * 1.06, 1.9, 0.6, COAT_DARK, { -7, side * 20, side * 8 })
	add("Cape2", "WingEdge", 0.14, 1.9, 0.06, side * 0.99, 1.9, 0.34, MINT, { -7, side * 20, side * 8 })
	add("Cape2", "CoatSnap", 0.12, 0.12, 0.16, side * 0.3, 0.84, 0.95, SILVER)
end

-- Belt with a silver buckle and a hanging end; brown trousers with mint stitches; plain leather boots.
add("Body", "Belt", 1.24, 0.2, 0.86, 0, 3.12, 0, SILVER)
add("Body", "BeltDark", 1.25, 0.07, 0.87, 0, 3.12, 0, BLACK_LIGHT)
add("Body", "Buckle", 0.32, 0.27, 0.1, 0.08, 3.12, -0.43, SILVER)
add("Body", "BuckleHole", 0.18, 0.13, 0.11, 0.08, 3.12, -0.435, BLACK)
add("LegR", "BeltEnd", 0.13, 0.96, 0.05, 0.28, 2.6, -0.4, SHIRT_SHADE, { 4, 0, 9 })
f:both("Body", "Body", "Trousers", 0.62, 0.36, 0.8, f.leg - 0.05, 2.86, 0, TROUSERS)
f:both("LegR", "LegL", "Trousers", 0.64, 1.36, 0.68, f.leg, 2.2, 0, TROUSERS)
f:both("LegR", "LegL", "Crease", 0.05, 1.2, 0.05, f.leg - 0.06, 2.16, -0.34, TROUSERS_DARK, { 0, 0, 4 })
f:both("ShinR", "ShinL", "Trousers", 0.66, 0.5, 0.7, f.leg, 1.36, 0, TROUSERS)
f:both("ShinR", "ShinL", "TurnUp", 0.72, 0.24, 0.76, f.leg, 1.04, 0, TROUSERS_DARK)
f:both("ShinR", "ShinL", "BootSole", 0.64, 0.08, 1.02, f.leg, 0.05, -0.16, INK)
f:both("ShinR", "ShinL", "BootFold", 0.63, 0.07, 0.68, f.leg, 0.6, 0, LEATHER_LIGHT)
for step = 0, 2 do
	add("LegL", "Thread", 0.22, 0.035, 0.04, -f.leg - 0.06, 2.5 - step * 0.12, -0.355, MINT, { 0, 0, -24 })
	add("ShinR", "Thread", 0.2, 0.035, 0.04, f.leg + 0.04, 1.5 - step * 0.11, -0.365, MINT, { 0, 0, 22 })
end
add("LegL", "ThreadEnd", 0.08, 0.08, 0.05, -f.leg - 0.2, 2.44, -0.35, MINT, nil, "ball")

-- The books under his left arm: a grey one with a blue tab, a brown one with a brass frame, and loose pages in front.
f:joint("Books", "ForeL", -x - 0.1, 2.9, 0)
local bx = -x - 0.42
add("Books", "BookGrey", 1.1, 1.4, 0.14, bx - 0.1, 3.16, 0.38, hex("6d747c"), { 0, 0, 7 })
add("Books", "BookGreyPages", 1.04, 1.34, 0.1, bx - 0.13, 3.18, 0.28, PAPER_SHADE, { 0, 0, 7 })
add("Books", "BlueTab", 0.18, 0.14, 0.05, bx - 0.36, 3.9, 0.3, hex("6fb6d8"), { 0, 0, 7 })
add("Books", "BookBrown", 1.16, 1.24, 0.16, bx - 0.14, 3.02, 0.16, hex("5d4029"), { 0, 0, 13 })
add("Books", "BookPages", 1.18, 1.14, 0.09, bx - 0.15, 3.02, 0.16, PAPER, { 0, 0, 13 })
local tilt = math.rad(13)
local function onBook(name, w, h, u, v, colour) -- on the brown cover, turned with it
	add("Books", name, w, h, 0.22, bx - 0.14 + cos(tilt) * u - sin(tilt) * v, 3.02 + sin(tilt) * u + cos(tilt) * v, 0.15, colour, { 0, 0, 13 })
end
for _, side in { 1, -1 } do
	onBook("BrassFrame", 1.2, 0.06, 0, side * 0.6, GOLD)
	onBook("BrassFrame", 0.06, 1.24, side * 0.57, 0, GOLD)
	for _, high in { 1, -1 } do
		onBook("BrassCorner", 0.2, 0.2, side * 0.5, high * 0.53, GOLD_LIGHT)
	end
end
onBook("Clasp", 0.16, 0.26, -0.1, 0.56, GOLD_LIGHT)
for index, sheet in { { 0.02, 2.9, 4, 1.16 }, { -0.12, 2.84, 14, 1.1 }, { -0.28, 2.76, 25, 1.04 }, { -0.42, 2.72, 37, 0.92 } } do
	add("Books", "Sheet", 0.78, sheet[4], 0.045, bx + 0.12 + sheet[1], sheet[2], 0.02 - (5 - index) * 0.035, if index % 2 == 0 then PAPER_SHADE else PAPER, { 0, 0, sheet[3] })
end
for step = 0, 4 do
	add("Books", "Writing", 0.44 - (step % 3) * 0.09, 0.03, 0.03, bx + 0.16, 3.26 - step * 0.13, -0.15, hex("8d8676"), { 0, 0, 4 })
end
add("Books", "Fingers", 0.34, 0.12, 0.12, -x - 0.08, 2.52, -0.22, SKIN, { 0, 0, 10 })

-- A gold pen in his right hand, writing in light.
add("Weapon", "Pen", 0.09, 0.84, 0.09, x, 2.4, -0.1, GOLD_DARK)
add("Weapon", "PenBand", 0.11, 0.08, 0.11, x, 2.5, -0.1, GOLD_LIGHT)
add("Weapon", "PenCap", 0.1, 0.24, 0.1, x, 2.84, -0.1, INK)
add("Weapon", "Muzzle", 0.07, 0.2, 0.07, x, 1.9, -0.1, GLOW, nil, "neon")

-- An open book with an orange cover floats at his side.
f:joint("Tome", "Chest", 1.75, 3.3, -0.5)
local tx, ty, tz = 1.75, 3.3, -0.5
for _, side in { 1, -1 } do
	add("Tome", "Cover", 0.68, 0.06, 0.96, tx + side * 0.33, ty - 0.02, tz, ORANGE, { 0, 0, side * 14 })
	add("Tome", "Page", 0.62, 0.1, 0.88, tx + side * 0.31, ty + 0.06, tz, PAPER, { 0, 0, side * 12 })
	for step = 0, 2 do
		add("Tome", "Writing", 0.4, 0.02, 0.04, tx + side * 0.32, ty + 0.13, tz - 0.24 + step * 0.22, hex("8d8676"), { 0, 0, side * 12 })
	end
end
add("Tome", "LoosePage", 0.56, 0.03, 0.84, tx + 0.18, ty + 0.36, tz, PAPER_SHADE, { 0, 0, 56 })

local NUMBER, NUMBER_LIGHT = hex("ffba30"), hex("ffe48c")
-- Paper ribbons curl around him and glowing numbers ride between them.
f:joint("Orbit", "Body", 0, 3.2, 0)
local SEGMENTS = { { 0, 0.5, true }, { 0.26, 0.25 }, { 0.26, -0.25 }, { 0, -0.5, true }, { -0.26, -0.25 }, { -0.26, 0.25 }, { 0, 0, true } }
local DIGITS = { [2] = "12457", [5] = "13467", [8] = "1234567", [1] = "23" } -- these also read well from behind
for index, digit in { 2, 8, 5, 1 } do
	local angle = (index - 1) * 90 + 45
	local a, size, high = math.rad(angle), 0.62, 3.5 + (index % 2) * 1.5
	local ox, oz = sin(a) * 2.15, cos(a) * 2.15
	for place in DIGITS[digit]:gmatch("%d") do
		local s = SEGMENTS[tonumber(place)]
		-- Drawn to be read from outside.
		local u, v = s[1] * size, s[2] * size
		add("Orbit", "Digit", if s[3] then 0.3 else 0.07, if s[3] then 0.07 else 0.28, 0.05, ox + cos(a) * u, high + v, oz - sin(a) * u, if index % 2 == 0 then NUMBER else NUMBER_LIGHT, { 0, angle, 0 }, "neon")
	end
end
for ribbon = 0, 1 do
	for step = 0, 8 do
		local angle = ribbon * 180 + step * 17
		local a = math.rad(angle)
		local out = 1.75 + 0.05 * step
		add("Orbit", "Ribbon", 0.58, 0.2, 0.03, sin(a) * out, 1.9 + step * 0.26 + ribbon * 0.5 + 0.14 * sin(step * 1.3), cos(a) * out, if step % 3 == 2 then MINT else PAPER, { 0, angle, 22 })
		if step % 2 == 0 then
			add("Orbit", "RibbonInk", 0.4, 0.025, 0.04, sin(a) * out, 1.9 + step * 0.26 + ribbon * 0.5 + 0.14 * sin(step * 1.3), cos(a) * out, INK, { 0, angle, 22 })
		end
	end
end

local function around(t)
	local s = sin(t * 2 * pi)
	return { Orbit = { 0, 360 * t, 0, 0, 0.1 * s, 0 }, Tome = { 8 * s, 0, 4 * s, 0, 0.14 * sin(t * 2 * pi - 0.7), 0 } }
end
local BOOKS = { ArmL = { 6, 0, -14 }, ForeL = { 14, 0, 6 } }
Figure.calm(f, Figure.with(BOOKS, { ArmR = { 30, 0, 52 }, ForeR = { 92, 0, 24 }, Weapon = { -30, 0, 0 } }), -10, around)
-- He keeps hold of his books: only the pen arm writes. A stroke out, and back.
local out = { ArmR = { 88, 0, -10 }, ForeR = { 8, 0, 0 }, Weapon = { 20, 0, 0 }, ArmL = { 10, 0, -18 }, ForeL = { 16, 0, 6 }, Body = { -5, 14, 0, 0, -0.12, -0.1 }, Chest = { -2, 14, 0 }, Head = { 6, -26, 0 } }
local up = { ArmR = { 112, 0, 26 }, ForeR = { 54, 0, 0 }, Weapon = { 10, 0, 0 }, ArmL = { 8, 0, -16 }, ForeL = { 18, 0, 6 }, Body = { 2, -10, 0, 0, -0.06, 0.06 }, Chest = { 4, -12, 0 }, Head = { -2, 20, 0 } }
f:keys("Attack", 1, 20, Figure.PLANTED, { { 0, out }, { 0.14, Figure.with(out, { ArmR = { 76, 0, -34 }, Cape1 = { -24, 0, 6 }, Hair1 = { -8, 0, 6 } }) }, { 0.42, Figure.with(out, { ArmR = { 82, 0, -26 } }) }, { 0.76, up }, { 0.9, up } }, around)

-- His library, for the ultimate: books, open books and loose pages that circle him in two rings. ------------------------
local library = Character.new("Orrin Library")
library:joint("Inner", "Root", 0, 3.4, 0)
library:joint("Outer", "Root", 0, 3.4, 0)
local COVERS = { hex("5d4029"), hex("6d747c"), hex("ec5a1e"), hex("1f2f30"), hex("7a2f3a"), hex("30484a"), hex("8a6a2e") }
for index = 1, 12 do
	local inner = index <= 5
	local ring, out = if inner then "Inner" else "Outer", if inner then 4.2 else 7
	local angle = if inner then index * 72 else (index - 5) * 360 / 7
	local a = math.rad(angle)
	local bx, by, bz = sin(a) * out, (if inner then 3.4 else 4.4) + (index * 7 % 5 - 2) * 0.55, cos(a) * out
	local cover = COVERS[index % #COVERS + 1]
	local right, front = Vector3.new(cos(a), 0, -sin(a)), Vector3.new(sin(a), 0, cos(a))
	local function put(name, u, v, w, sx, sy, sz, color, turn, look)
		local at = Vector3.new(bx, by, bz) + right * u + Vector3.new(0, v, 0) + front * w
		library:add(ring, name, sx, sy, sz, at.X, at.Y, at.Z, color, { turn and turn[1] or 0, angle + (turn and turn[2] or 0), turn and turn[3] or 0 }, look)
	end
	if index % 3 == 0 then -- an open one, that faces him
		for _, side in { 1, -1 } do
			put("Cover", side * 0.62, 0, 0.1, 1.25, 1.7, 0.1, cover, { 0, side * 16, 0 })
			put("Page", side * 0.58, 0, 0, 1.12, 1.54, 0.16, PAPER, { 0, side * 13, 0 })
			for line = 0, 3 do
				put("Writing", side * 0.58, 0.45 - line * 0.28, -0.1, 0.8 - line % 2 * 0.2, 0.05, 0.04, hex("8d8676"), { 0, side * 13, 0 })
			end
		end
	else
		local lean = index * 23 % 40 - 20
		put("Cover", 0, 0, 0, 1.25, 1.7, 0.5, cover, { 0, 0, lean })
		put("Pages", 0, 0, 0, 1.29, 1.5, 0.36, PAPER, { 0, 0, lean })
		put("Emblem", 0, 0, 0, 0.42, 0.42, 0.56, GOLD_LIGHT, { 0, 0, lean + 45 })
		put("Band", 0, 0, 0, 1.31, 0.12, 0.54, GOLD, { 0, 0, lean })
	end
	put("Sheet", 1.7, 0.6 - index % 3 * 0.7, 0.4, 0.8, 1.1, 0.03, if index % 2 == 0 then PAPER else PAPER_SHADE, { 20, index * 31, index * 47 % 70 - 35 })
end
library:record("Idle", 8, 24, function(t)
	return { Inner = { 0, 360 * t, 0, 0, 0.3 * sin(t * 4 * pi), 0 }, Outer = { 0, -360 * t, 0, 0, 0.4 * cos(t * 4 * pi), 0 } }
end)

fs.writeFile("assets/Timekeeper.rbxm", roblox.serializeModel({ f:finish(7.4), library:finish(6) }))
print("wrote assets/Timekeeper.rbxm")
