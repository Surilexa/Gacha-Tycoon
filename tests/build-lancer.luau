-- Builds the Legendary companion Sunniva out of smooth blocks and saves her to assets/Lancer.rbxm.
-- Run from the project folder:  lune run tests/build-lancer.luau
-- "Edge" leaves the trail of a swing. Everything on the joint "Mount" is the scooter: src/client/Rig.luau hides it in a fight.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Character = require("./character")
local Figure = require("./figure")

local hex = Character.hex
local sin, pi = math.sin, math.pi

-- Sunniva: a cavalry officer of a kingdom of the sun. A dark uniform with a scarlet half cape, one arm in silver plate, a
-- crown of tall bronze feathers, and a sea of rose-gold hair.
local HAIR, HAIR_LIGHT, HAIR_DARK, HAIR_PALE = hex("d8a78f"), hex("f0ccb0"), hex("b27f70"), hex("fbe2c4")
local COAT, COAT_LIGHT, COAT_DARK, BRAID = hex("2b2c30"), hex("44464c"), hex("1a1b1f"), hex("8d8468")
local RED, RED_LIGHT, RED_DARK, OCHRE = hex("c8281e"), hex("ec4a34"), hex("8a1a18"), hex("c49a34")
local GOLD, GOLD_LIGHT, BRONZE, BRONZE_DARK = hex("d8a840"), hex("ffdf86"), hex("7d6233"), hex("4c3b22")
local SILVER, SILVER_LIGHT, SILVER_DARK = hex("a9a69e"), hex("dcd9cf"), hex("6b6862")
local WHITE, LEATHER, INK = hex("ece8e2"), hex("241f22"), hex("1d1820")
local SKIN, SKIN_SHADE = hex("fbe0d0"), hex("e0b09c")

local f = Figure.new("Sunniva", {
	legs = WHITE, boots = LEATHER, metal = BRONZE, body = COAT, waist = COAT, sleeve = COAT, fore = COAT, hand = RED_DARK, skin = SKIN, shade = COAT_LIGHT,
}, 0.96)
local x = f.arm
local function add(...) f:add(...) end

-- Bright blue eyes and an easy smile.
Figure.face(f, {
	skin = SKIN, shade = SKIN_SHADE, iris = hex("3f8fc4"), brow = HAIR_DARK, eye = { 0.32, 0.3, 0.3, 0, 5 }, lid = 0.12, lidColor = SKIN_SHADE, lash = "wing",
	brows = { 0.3, 0.05, 6, 0.09 }, nose = "small", mouth = "smile", mouthWidth = 0.22, lip = hex("c0605a"), chin = { 0.44, 0.11 }, soft = true,
})

-- Hair: loose feathered bangs, wild ends at the cheeks, a high tail and a great wave down the back.
add("Head", "HairCap", 1.42, 0.5, 1.34, 0, 5.86, 0.08, HAIR)
add("Head", "HairTop", 1.14, 0.22, 1.06, 0, 6.18, 0.12, HAIR_LIGHT)
f:both("Head", "Head", "HairCurve", 0.26, 0.26, 1.18, 0.56, 6.06, 0.1, HAIR, { 0, 0, 45 })
add("Head", "HairBack", 1.38, 1.2, 0.44, 0, 5.4, 0.62, HAIR)
f:both("Head", "Head", "HairSide", 0.18, 0.96, 1.0, 0.69, 5.44, 0.14, HAIR)
for _, b in { -- x, y, width, height, tilt, z, colour
	{ -0.52, 5.72, 0.3, 0.72, -22, -0.62, HAIR }, { -0.3, 5.8, 0.28, 0.6, -14, -0.67, HAIR_LIGHT }, { -0.08, 5.74, 0.22, 0.7, -5, -0.66, HAIR_PALE },
	{ 0.1, 5.8, 0.24, 0.54, 12, -0.69, HAIR_LIGHT }, { 0.3, 5.78, 0.28, 0.6, 20, -0.65, HAIR }, { 0.52, 5.7, 0.28, 0.76, 26, -0.61, HAIR_LIGHT },
} do
	add("Head", "Bang", b[3], b[4], 0.16, b[1], b[2], b[6], b[7], { 0, 0, b[5] })
	add("Head", "BangTip", b[3] * 0.5, b[4] * 0.5, 0.12, b[1] + b[5] * 0.006, b[2] - b[4] * 0.6, b[6] + 0.01, b[7], { 0, 0, b[5] * 1.9 })
end
for _, side in { 1, -1 } do
	for index, lock in { { 0.74, 5.5, 0.2, 0.6, 24 }, { 0.82, 5.12, 0.18, 0.54, 44 }, { 0.7, 4.86, 0.18, 0.62, 12 }, { 0.8, 4.56, 0.14, 0.46, 40 } } do
		add("Head", "Lock", lock[3], lock[4], 0.24, side * lock[1], lock[2], -0.34 + index * 0.05, if index % 2 == 0 then HAIR_PALE else HAIR_LIGHT, { 0, 0, side * lock[5] })
	end
end
add("Head", "TailBase", 0.6, 0.5, 0.5, 0, 6.3, 0.5, HAIR_LIGHT, { -30, 0, 0 })
add("Head", "TailTie", 0.4, 0.16, 0.44, 0, 6.24, 0.78, RED, { -50, 0, 0 })
add("Hair1", "Mane", 1.3, 1.5, 0.42, 0, 5.2, 0.98, HAIR, { -8, 0, 0 })
add("Hair1", "Mane", 0.8, 1.7, 0.4, 0.04, 5.1, 1.24, HAIR_LIGHT, { -12, 0, 4 })
for _, side in { 1, -1 } do
	add("Hair1", "Wave", 0.5, 1.4, 0.36, side * 0.66, 4.7, 1.0, HAIR_LIGHT, { -8, 0, side * 14 })
	add("Hair1", "Wave", 0.3, 0.9, 0.3, side * 0.98, 4.24, 1.02, HAIR_PALE, { -8, 0, side * 34 })
	add("Hair2", "Wave", 0.5, 1.4, 0.32, side * 0.66, 3.5, 1.16, HAIR, { -10, 0, side * 6 })
	add("Hair2", "Curl", 0.32, 0.8, 0.28, side * 1.0, 3.1, 1.24, HAIR_LIGHT, { -10, 0, side * 40 })
	add("Hair2", "Curl", 0.36, 1.0, 0.28, side * 0.5, 2.5, 1.36, HAIR_LIGHT, { -12, 0, side * -12 })
	add("Hair2", "Tip", 0.2, 0.62, 0.2, side * 0.62, 1.9, 1.48, HAIR_PALE, { -12, 0, side * 24 })
end
add("Hair2", "Mane", 1.1, 1.7, 0.4, 0, 3.4, 1.22, HAIR, { -10, 0, 0 })
add("Hair2", "Mane", 0.7, 1.1, 0.34, -0.06, 2.3, 1.42, HAIR_DARK, { -12, 0, 4 })
add("Hair2", "Tip", 0.26, 0.8, 0.22, 0.02, 1.6, 1.56, HAIR_LIGHT, { -12, 0, -8 })

-- The crown: a band with a small beak in front, wings at the temples, and two tall feathers of dark bronze.
add("Head", "Band", 1.5, 0.12, 0.1, 0, 5.98, -0.74, BRONZE)
f:both("Head", "Head", "BandSide", 0.09, 0.14, 1.2, 0.76, 6.0, -0.12, BRONZE, { -4, 0, 0 })
add("Head", "Beak", 0.2, 0.3, 0.14, 0, 5.9, -0.8, GOLD, { 0, 0, 45 })
add("Head", "BeakTip", 0.09, 0.3, 0.1, 0, 5.7, -0.8, GOLD_LIGHT)
for _, side in { 1, -1 } do
	for index, feather in { { 0.92, 6.12, 0.8, 62 }, { 0.96, 6.32, 0.72, 44 }, { 0.9, 6.5, 0.6, 28 }, { 1.0, 5.96, 0.62, 82 } } do
		add("Head", "Wing", 0.2, feather[3], 0.12, side * feather[1], feather[2], -0.06 + index * 0.05, if index % 2 == 0 then BRONZE_DARK else BRONZE, { 0, 0, side * -feather[4] })
	end
	-- Each tall feather has a stem and barbs that get shorter towards the tip.
	add("Head", "Plume", 0.32, 0.9, 0.2, side * 0.52, 6.62, 0.0, BRONZE, { -4, 0, side * -14 })
	add("Head", "Plume", 0.3, 0.9, 0.16, side * 0.66, 7.36, 0.06, BRONZE_DARK, { -4, 0, side * -7 })
	add("Head", "PlumeTip", 0.18, 0.72, 0.12, side * 0.7, 8.06, 0.12, BRONZE, { -4, 0, side * 2 })
	for barb = 0, 3 do
		add("Head", "Barb", 0.15, 0.56 - barb * 0.05, 0.12, side * (0.74 + barb * 0.035), 6.72 + barb * 0.32, 0.04, if barb % 2 == 0 then BRONZE_DARK else BRONZE, { 0, 0, side * -20 })
	end
end

-- The uniform: a high collar, rows of braid with buttons, and her left half in scarlet with a curling sun ray.
add("Chest", "Collar", 0.66, 0.34, 0.66, 0, 4.66, -0.02, COAT_DARK)
add("Chest", "Jacket", 1.16, 1.36, 0.82, 0, 3.86, 0, COAT)
add("Chest", "RedHalf", 0.34, 1.4, 0.06, -0.4, 3.84, -0.42, RED)
add("Chest", "RedEdge", 0.05, 1.4, 0.07, -0.22, 3.84, -0.43, GOLD)
for step = 0, 5 do
	local y = 4.32 - step * 0.21
	add("Chest", "Braid", 0.62 - step * 0.02, 0.06, 0.06, 0.12, y, -0.43, BRAID)
	add("Chest", "Button", 0.09, 0.09, 0.08, 0.44 - step * 0.01, y, -0.44, SILVER_LIGHT, nil, "ball")
	add("Chest", "Button", 0.09, 0.09, 0.08, -0.2, y, -0.45, GOLD_LIGHT, nil, "ball")
end
add("Chest", "RayMark", 0.1, 0.36, 0.05, -0.46, 4.02, -0.46, hex("f1b8a4"), { 0, 0, 30 })
add("Chest", "RayMark", 0.07, 0.26, 0.05, -0.36, 3.78, -0.46, hex("f1b8a4"), { 0, 0, -24 })
-- A sash of red, green and gold with a winged badge.
add("Chest", "Sash", 0.24, 1.0, 0.06, 0.2, 4.08, -0.49, RED, { 0, 0, -44 })
add("Chest", "SashEdge", 0.06, 1.0, 0.07, 0.11, 4.17, -0.49, hex("3f6b3a"), { 0, 0, -44 })
add("Chest", "SashEdge", 0.05, 1.0, 0.07, 0.3, 3.99, -0.49, GOLD, { 0, 0, -44 })
f:both("Chest", "Chest", "BadgeWing", 0.24, 0.1, 0.06, 0.13, 4.02, -0.56, GOLD_LIGHT, { 0, 0, 26 })
add("Chest", "BadgeDrop", 0.2, 0.3, 0.05, 0, 3.8, -0.54, RED)
add("Chest", "BadgeStar", 0.13, 0.13, 0.07, 0, 3.8, -0.55, GOLD_LIGHT, { 0, 0, 45 })
-- An epaulette on the right shoulder.
add("Chest", "Epaulette", 0.5, 0.12, 0.62, x - 0.02, 4.5, 0, COAT_LIGHT, { 0, 0, -12 })
add("Chest", "EpauletteEnd", 0.12, 0.16, 0.66, x + 0.2, 4.42, 0, GOLD, { 0, 0, -12 })
for step = -2, 2 do
	add("ArmR", "Fringe", 0.06, 0.24, 0.07, x + 0.25, 4.26, step * 0.13, BRONZE)
end

-- The sun brooch: a red stone in a ring of flames. It holds the half cape over her left shoulder.
local bx, by = -0.5, 4.42
for ray = 0, 9 do
	local a = math.rad(ray * 36)
	add("Chest", "SunRay", if ray % 2 == 0 then 0.13 else 0.09, if ray % 2 == 0 then 0.3 else 0.22, 0.06, bx - sin(a) * 0.32, by + math.cos(a) * 0.32, -0.68, if ray % 2 == 0 then GOLD else GOLD_LIGHT, { 0, 0, ray * 36 + 12 })
end
for turn = 0, 2 do
	add("Chest", "SunDisc", 0.44, 0.2, 0.08, bx, by, -0.69, GOLD, { 0, 0, turn * 60 })
end
add("Chest", "SunStone", 0.24, 0.24, 0.12, bx, by, -0.7, hex("e0201c"), nil, "ball")
add("Chest", "CapeRoll", 0.9, 0.3, 0.9, -0.66, 4.5, 0, RED, { 0, 0, 16 })
add("Chest", "CapeFold", 0.72, 0.26, 0.16, -0.62, 4.16, -0.5, RED_LIGHT, { 0, 0, -14 })
add("Chest", "CapeFold", 0.56, 0.22, 0.16, -0.78, 3.94, -0.5, RED, { 0, 0, -22 })
for step = 0, 4 do
	add("Chest", "CapeLace", 0.05, 0.22, 0.05, -0.36 - step * 0.13, 4.14 - step * 0.045, -0.6, GOLD_LIGHT, { 0, 0, 12 })
end
add("Chest", "CapeSide", 0.12, 1.5, 0.96, -1.42, 3.74, 0.18, RED, { 0, 0, -9 })
add("Chest", "CapeSideLining", 0.06, 1.44, 0.9, -1.35, 3.74, 0.18, OCHRE, { 0, 0, -9 })
add("Cape1", "Cape", 1.66, 1.6, 0.12, -0.42, 3.64, 0.62, RED, { -5, 0, 0 })
add("Cape1", "CapeLining", 1.56, 1.54, 0.05, -0.42, 3.64, 0.55, OCHRE, { -5, 0, 0 })
add("Cape2", "Cape", 1.6, 1.6, 0.12, -0.5, 2.1, 0.8, RED, { -8, 0, -4 })
add("Cape2", "CapeLining", 1.5, 1.54, 0.05, -0.5, 2.12, 0.72, OCHRE, { -8, 0, -4 })
for _, rag in { { -1.06, 0.4, 0.8, -12, RED_DARK }, { -0.62, 0.42, 1.0, -4, RED }, { -0.16, 0.36, 0.7, 10, RED_DARK } } do
	add("Cape2", "CapeEnd", rag[2], rag[3], 0.1, rag[1], 1.2, 0.94, rag[5], { -10, 0, rag[4] })
end
add("Cape2", "Streamer", 0.14, 2.0, 0.05, -1.4, 2.0, 0.9, RED_LIGHT, { -14, 0, -18 })

-- Her left arm in plate.
add("ArmL", "Pauldron", 0.76, 0.34, 0.86, -x - 0.12, 4.5, 0, SILVER_LIGHT, { 0, 0, 14 })
add("ArmL", "Pauldron", 0.7, 0.26, 0.8, -x - 0.22, 4.24, 0, SILVER, { 0, 0, 20 })
add("ArmL", "Pauldron", 0.62, 0.22, 0.74, -x - 0.24, 4.02, 0, SILVER_DARK, { 0, 0, 22 })
add("ArmL", "PauldronWing", 0.1, 0.5, 0.34, -x - 0.5, 4.54, 0.06, GOLD, { 0, 0, 30 })
add("ArmL", "Mail", 0.48, 0.5, 0.52, -x, 3.7, 0, SILVER_DARK)
add("ForeL", "Elbow", 0.6, 0.3, 0.62, -x, 3.46, 0, SILVER_LIGHT)
add("ForeL", "Vambrace", 0.52, 0.5, 0.54, -x, 3.14, 0, SILVER)
add("ForeL", "VambraceRim", 0.58, 0.1, 0.6, -x, 2.94, 0, GOLD)
add("ForeL", "Glove", 0.4, 0.36, 0.42, -x, 2.74, 0, INK)
-- A wide dark cuff on her right.
add("ForeR", "Cuff", 0.64, 0.42, 0.66, x, 3.2, 0, COAT_DARK)
add("ForeR", "CuffRim", 0.68, 0.07, 0.7, x, 3.4, 0, SILVER_DARK)
add("ForeR", "CuffMark", 0.24, 0.24, 0.72, x, 3.18, 0, BRAID, { 0, 0, 45 })
add("ForeR", "GloveRed", 0.4, 0.38, 0.42, x, 2.78, 0, RED_DARK)

-- Belts, a long coat skirt that opens over white breeches, pouches with tassels and tall boots with golden knees.
add("Body", "Belt", 1.18, 0.17, 0.84, 0, 3.16, 0, LEATHER)
add("Body", "Belt2", 1.2, 0.12, 0.86, 0, 2.98, 0, LEATHER, { 0, 0, -9 })
add("Body", "Buckle", 0.32, 0.26, 0.1, 0.1, 3.14, -0.44, SILVER)
add("Body", "BuckleHole", 0.18, 0.13, 0.11, 0.1, 3.14, -0.445, LEATHER)
add("LegR", "SkirtFront", 0.62, 1.7, 0.1, f.leg + 0.02, 2.14, -0.4, COAT, { 3, 0, 4 })
add("LegR", "SkirtEdge", 0.07, 1.7, 0.12, f.leg - 0.26, 2.14, -0.42, RED, { 3, 0, 4 })
for step = 0, 3 do
	add("LegR", "Button", 0.09, 0.09, 0.08, f.leg - 0.12, 2.76 - step * 0.36, -0.42 - step * 0.015, SILVER_LIGHT, nil, "ball")
end
add("Body", "SkirtSide", 0.12, 1.7, 0.84, 0.72, 2.2, 0.02, COAT, { 0, 0, 7 })
add("Body", "SkirtSide", 0.12, 1.3, 0.7, -0.72, 2.42, 0.1, COAT, { 0, 0, -8 })
add("Body", "SkirtSideLining", 0.05, 1.26, 0.66, -0.65, 2.42, 0.1, OCHRE, { 0, 0, -8 })
add("Cape2", "SkirtBack", 1.3, 1.9, 0.1, 0.06, 2.0, 0.5, COAT_DARK, { -4, 0, 0 })
add("LegL", "Pouch", 0.3, 0.3, 0.26, -f.leg - 0.3, 2.74, -0.24, LEATHER)
for step = 0, 2 do
	add("LegL", "Tassel", 0.09, 0.42, 0.1, -f.leg - 0.4 + step * 0.12, 2.44, -0.36, GOLD)
end
add("LegL", "Garter", 0.6, 0.1, 0.64, -f.leg, 2.2, 0, hex("8c6a4c"))
add("LegL", "GarterClip", 0.14, 0.34, 0.06, -f.leg, 2.4, -0.33, hex("8c6a4c"))
f:both("ShinR", "ShinL", "Knee", 0.5, 0.26, 0.2, f.leg, 1.62, -0.28, GOLD)
f:both("ShinR", "ShinL", "KneeWing", 0.1, 0.34, 0.12, f.leg + 0.22, 1.76, -0.3, GOLD_LIGHT, { 0, 0, -24 })
f:both("ShinR", "ShinL", "BootTop", 0.64, 0.12, 0.68, f.leg, 1.5, 0, BRONZE)
f:both("ShinR", "ShinL", "Greave", 0.34, 0.8, 0.1, f.leg, 0.98, -0.3, SILVER_DARK)
f:both("ShinR", "ShinL", "GreaveLine", 0.07, 0.74, 0.12, f.leg, 0.98, -0.31, GOLD)
f:both("ShinR", "ShinL", "Heel", 0.26, 0.26, 0.2, f.leg, 0.13, 0.3, BRONZE)

-- The lance, pointing down the right arm: a long cone of bronze with golden bands and a flared guard.
add("Weapon", "Grip", 0.16, 1.5, 0.16, x, 3.0, 0, LEATHER)
add("Weapon", "Pommel", 0.26, 0.2, 0.26, x, 3.8, 0, GOLD, { 0, 45, 0 })
add("Weapon", "PommelTip", 0.12, 0.26, 0.12, x, 4.0, 0, GOLD_LIGHT)
for ring, shape in { { 2.34, 0.96, BRONZE_DARK }, { 2.2, 0.78, BRONZE }, { 2.06, 0.6, GOLD } } do
	for turn = 0, 1 do
		add("Weapon", "Guard", shape[2], 0.15, shape[2], x, shape[1], 0, shape[3], { 0, turn * 45 + ring, 0 })
	end
end
for step = 0, 5 do
	local wide = 0.5 - step * 0.075
	local y = 1.62 - step * 0.74
	add("Weapon", if step == 5 then "Edge" else "Cone", wide, 0.78, wide, x, y, 0, if step % 2 == 0 then GOLD else BRONZE, { 0, step * 15, 0 })
	add("Weapon", "ConeBand", wide + 0.05, 0.07, wide + 0.05, x, y + 0.36, 0, GOLD_LIGHT, { 0, step * 15, 0 })
	if step < 4 then
		add("Weapon", "ConeLight", wide + 0.03, 0.44, 0.06, x, y - 0.04, 0, hex("ffe9a8"), { 0, step * 15 + 45, 0 }, "neon")
	end
end
add("Weapon", "Point", 0.09, 0.7, 0.09, x, -2.66, 0, hex("fff2c4"), { 0, 45, 0 }, "neon")
add("Weapon", "LanceRibbon", 0.12, 0.9, 0.04, x + 0.36, 2.7, 0.2, RED, { 20, 0, 24 })

-- The scooter: a long pipe that floats, with a saddle, handlebars, a round engine with rails around it, and tails of light.
f:joint("Mount", "Root", 0, 1.9, 0)
local IRON, IRON_LIGHT, IRON_DARK = hex("3f4146"), hex("666970"), hex("26272b")
local function part(...) f:add("Mount", ...) end
part("Pipe", 0.34, 0.34, 7.4, 0, 1.9, -0.4, IRON)
part("PipeTop", 0.2, 0.08, 6.6, 0, 2.1, -0.5, IRON_LIGHT)
part("Nose", 0.44, 0.44, 1.5, 0, 1.9, -3.9, IRON_DARK)
part("NoseBand", 0.5, 0.5, 0.14, 0, 1.9, -3.2, GOLD)
part("NoseTip", 0.3, 0.3, 0.4, 0, 1.9, -4.8, IRON_LIGHT)
part("NoseRail", 0.07, 0.07, 1.7, 0, 2.3, -3.9, IRON_LIGHT)
part("NoseRailEnd", 0.07, 0.5, 0.07, 0, 2.1, -4.72, IRON_LIGHT)
part("Fairing", 0.5, 0.5, 1.2, 0, 2.02, -2.4, IRON, { 14, 0, 0 })
part("Number", 0.52, 0.3, 0.4, 0, 2.04, -2.4, RED_LIGHT, { 14, 0, 0 })
part("Column", 0.13, 0.9, 0.13, 0, 2.5, -2.1, IRON_LIGHT, { 24, 0, 0 })
part("Handlebar", 1.7, 0.11, 0.11, 0, 2.9, -1.94, IRON_LIGHT)
for _, side in { 1, -1 } do
	part("Handle", 0.4, 0.17, 0.17, side * 0.8, 2.9, -1.94, INK)
	part("Brake", 0.3, 0.05, 0.05, side * 0.74, 2.84, -2.1, SILVER)
	part("FootRest", 0.5, 0.1, 0.2, side * 0.4, 1.5, -0.9, IRON_LIGHT)
	part("Engine", 0.5, 0.62, 1.9, side * 0.4, 1.86, 1.7, IRON_DARK)
	part("EngineTop", 0.36, 0.2, 1.6, side * 0.4, 2.2, 1.7, IRON)
	part("EngineBand", 0.54, 0.66, 0.12, side * 0.4, 1.86, 1.1, GOLD)
	part("EngineBand", 0.54, 0.66, 0.12, side * 0.4, 1.86, 2.3, IRON_LIGHT)
	part("Exhaust", 0.34, 0.34, 0.7, side * 0.4, 1.86, 2.95, IRON_LIGHT)
	part("Glow", 0.26, 0.26, 0.5, side * 0.4, 1.86, 3.36, hex("ffcf6a"), nil, "neon")
	part("GlowTail", 0.14, 0.14, 0.9, side * 0.4, 1.86, 3.9, hex("fff0bc"), nil, "neon")
	part("Rail", 0.08, 0.08, 3.0, side * 0.86, 1.5, 1.7, IRON_LIGHT)
	part("RailEnd", 0.5, 0.08, 0.08, side * 0.62, 1.5, 0.22, IRON_LIGHT)
	part("RailEnd", 0.08, 0.6, 0.08, side * 0.86, 1.78, 3.16, IRON_LIGHT)
	part("Fin", 0.08, 0.7, 1.1, side * 0.3, 2.5, 3.0, IRON, { 24, 0, side * -16 })
end
part("Tank", 0.5, 0.4, 1.1, 0, 2.22, -1.1, IRON)
part("TankStripe", 0.52, 0.1, 1.0, 0, 2.26, -1.1, RED)
part("TankStar", 0.2, 0.08, 0.2, 0, 2.43, -1.1, GOLD_LIGHT, { 0, 45, 0 })
part("Saddle", 0.66, 0.2, 1.3, 0, 2.2, 0.3, LEATHER)
part("SaddleBack", 0.66, 0.4, 0.18, 0, 2.38, 0.98, LEATHER, { -18, 0, 0 })
part("LampArm", 0.07, 0.6, 0.07, 0.34, 2.5, -2.9, IRON_LIGHT, { 20, 0, -20 })
part("Lamp", 0.24, 0.3, 0.24, 0.44, 2.86, -3.0, GOLD)
part("LampLight", 0.18, 0.2, 0.26, 0.44, 2.86, -3.02, hex("fff0bc"), nil, "neon")

-- Riding ------------------------------------------------------------------------------------------------------------
-- She sits back with one leg drawn up and the lance over her shoulder, as if the thing drove itself.
local UP = 0.85 -- how high the scooter floats, and she with it
f:record("Idle", 3.4, 14, function(t)
	local s, late = sin(t * 2 * pi), sin(t * 2 * pi - 0.9)
	local bob = UP + 0.13 * s
	return {
		Mount = { 1.5 * late, 0, 2.5 * late, 0, bob, 0 },
		Body = { 12, 0, 2 * late, 0, bob - 0.36, 0.42 }, Chest = { -3 + 1.5 * s, 6, 0 }, Head = { -8 - 1.5 * s, -10 + 5 * late, 3 },
		ArmR = { 26, 0, 20 }, ForeR = { 100, 0, -8 }, Weapon = { 96, 0, 24 }, ArmL = { 50, 0, -10 }, ForeL = { 34, 0, 12 },
		LegR = { 88, 0, 16 }, ShinR = { -84 + 3 * s, 0, 0 }, LegL = { 108, 0, -20 }, ShinL = { -112, 0, 0 },
		Cape1 = { -14 - 3 * late, 0, 2 * s }, Cape2 = { -16 - 4 * late, 0, 3 * late }, Hair1 = { -10 - 2 * late, 0, 1.5 * s }, Hair2 = { -14 - 4 * late, 0, 3 * late },
	}
end)
-- Off at speed: low over the handlebars, lance down along her side.
f:record("Walk", 0.8, 12, function(t)
	local a = t * 2 * pi
	local s, late = sin(a), sin(a - 0.9)
	local bob = UP + 0.07 * s
	return {
		Mount = { -4 + s, 0, 2 * late, 0, bob, 0 },
		Body = { -26, 0, 2 * late, 0, bob - 0.36, 0.3 }, Chest = { -10, 0, 0 }, Head = { 30, 0, 0 },
		ArmR = { 36, 0, 20 }, ForeR = { 40, 0, 0 }, Weapon = { 48 + 2 * s, 0, -12 }, ArmL = { 92, 0, 0 }, ForeL = { 26, 0, 6 },
		LegR = { 98, 0, 20 }, ShinR = { -104, 0, 0 }, LegL = { 98, 0, -20 }, ShinL = { -104, 0, 0 },
		Cape1 = { -46 + 4 * s, 0, 4 * s }, Cape2 = { -24 + 8 * late, 0, 6 * late }, Hair1 = { -40 + 4 * s, 0, 4 * s }, Hair2 = { -22 + 8 * late, 0, 6 * late },
	}
end)

-- Fighting ----------------------------------------------------------------------------------------------------------
-- Five jabs at once: the arm shoots out and back, a little to one side and then to the other.
local READY = { ArmR = { -34, 0, 14 }, ForeR = { 112, 0, 0 }, Weapon = { 8, 0, 0 }, ArmL = { 58, 0, -30 }, ForeL = { 58, 0, 0 }, Body = { -5, 14, 0, 0, -0.14, 0.12 }, Chest = { 0, -18, 0 }, Head = { 5, 6, 0 } }
local function jab(high, side, far)
	return { ArmR = { 86 + high, 0, -20 + side }, ForeR = { 4, 0, -4 }, Weapon = { 0, 0, 0 }, ArmL = { -36, 0, -36 }, ForeL = { 34, 0, 0 }, Body = { -11, 22, 0, 0, -0.24, -0.35 - far }, Chest = { -5, 14, 0 }, Head = { 14, -36, 0 }, Hair1 = { -18, 0, 8 }, Hair2 = { -14, 0, 10 }, Cape1 = { -30, 0, 0 }, Cape2 = { -20, 0, 0 } }
end
f:keys("Leap", 1, 2, Figure.with(Figure.AIR, { ArmR = { 40, 0, 10 }, ForeR = { 50, 0, 0 }, Weapon = { 0, 0, 0 }, ArmL = { -30, 0, -40 }, ForeL = { 30, 0, 0 }, Mount = {} }), { { 0, {} }, { 0.5, { Cape2 = { -30, 0, 0 } } } })
f:keys("Attack", 1, 34, Figure.with(Figure.PLANTED, { Mount = {} }), {
	{ 0, READY }, { 0.06, jab(8, 6, 0) }, { 0.12, READY }, { 0.18, jab(-4, -8, 0.05) }, { 0.24, READY }, { 0.3, jab(10, 2, 0.05) }, { 0.36, READY },
	{ 0.42, jab(-6, -4, 0.1) }, { 0.49, READY }, { 0.56, jab(2, 0, 0.5) }, { 0.76, jab(2, 0, 0.46) }, { 0.94, READY },
})

fs.writeFile("assets/Lancer.rbxm", roblox.serializeModel({ f:finish(8.6) }))
print("wrote assets/Lancer.rbxm")
