-- Builds the mage companions out of smooth blocks and saves them to assets/Mages.rbxm.
-- Run from the project folder:  lune run tests/build-mages.luau
-- The part named "Muzzle" is where a spell leaves from (src/client/Spells.luau).
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Character = require("./character")
local Figure = require("./figure")
local Moves = require("./moves")

local hex = Character.hex
local sin, cos, pi = math.sin, math.cos, math.pi
local INK, WHITE = hex("1d1820"), hex("ffffff")
local figure, face, calm, with = Figure.new, Figure.face, Figure.calm, Figure.with
local robe, sleeves, point, raise, throw = Moves.robe, Moves.sleeves, Moves.point, Moves.raise, Moves.throw
-- The staff stands a little away from the face.
local UPRIGHT = with(Figure.UPRIGHT, { ArmR = { 30, 0, 30 }, Weapon = { 92, 0, 20 } })
local mages = {}

-- Liora: a star caller. White and rose gold robes, periwinkle hair, a wide hat inside turning rings. -------------
do
	local ROBE, SHADE, GOLD, GOLD_DARK = hex("f3f0f4"), hex("d4cfe0"), hex("e8b878"), hex("b9834e")
	local DEEP, STAR, STAR_LIGHT, HAIR, HAIR_LIGHT = hex("3f4aa8"), hex("7fd4ff"), hex("d6f4ff"), hex("8fa4ec"), hex("bccbfa")
	local f = figure("Liora", {
		legs = SHADE, boots = ROBE, metal = GOLD, body = ROBE, waist = DEEP, sleeve = ROBE, hand = SHADE, skin = hex("f8d9c4"), shade = hex("e8b9a0"),
	}, 0.98)
	-- Gentle: big round eyes, soft high brows, a blush and a small smile.
	face(f, {
		skin = hex("f8d9c4"), shade = hex("ebbfa8"), iris = hex("3f7fd8"), brow = hex("6f82cc"), eye = { 0.32, 0.36, 0.3, -0.03, -4 }, lash = "thin",
		brows = { 0.26, 0.05, -12, 0.08 }, nose = "button", mouth = "smile", mouthWidth = 0.14, lip = hex("c8606a"), chin = { 0.6, 0.06 },
	})
	f:both("Head", "Head", "Blush", 0.2, 0.09, 0.03, 0.44, 4.96, -0.562, hex("f5a9a0"))
	f:add("Head", "StarMark", 0.1, 0.1, 0.04, 0, 5.56, -0.57, STAR, { 0, 0, 45 }, "neon")
	f:add("Head", "HairCap", 1.38, 0.5, 1.24, 0, 5.82, 0.08, HAIR)
	f:add("Head", "HairBack", 1.4, 1.3, 0.4, 0, 5.3, 0.6, HAIR)
	f:both("Head", "Head", "HairSide", 0.2, 1.1, 0.72, 0.68, 5.28, 0.22, HAIR)
	f:add("Head", "Fringe", 0.84, 0.28, 0.16, 0.22, 5.82, -0.6, HAIR_LIGHT, { 0, 0, 8 })
	f:add("Head", "Fringe", 0.42, 0.42, 0.16, -0.44, 5.7, -0.6, HAIR, { 0, 0, -20 })
	f:both("Head", "Head", "Lock", 0.24, 1.5, 0.24, 0.7, 4.7, -0.38, HAIR_LIGHT, { 3, 0, 5 })
	for _, strand in { { -0.5, 0.6, 1.8, -8, HAIR }, { 0.5, 0.6, 1.7, 8, HAIR }, { 0, 0.5, 1.9, 0, HAIR_LIGHT }, { -0.95, 0.3, 1.4, -20, HAIR_LIGHT }, { 0.95, 0.3, 1.5, 20, HAIR_LIGHT } } do
		f:add("Hair1", "Strand", strand[2], strand[3], 0.34, strand[1], 4.6, 0.92 + strand[2] * 0.2, strand[5], { -8, 0, strand[4] })
	end
	for _, strand in { { -0.66, 0.5, 1.9, -14, HAIR }, { 0.66, 0.5, 1.8, 14, HAIR }, { 0, 0.44, 2.2, 0, HAIR }, { -1.2, 0.26, 1.2, -30, HAIR_LIGHT }, { 1.2, 0.26, 1.2, 30, HAIR_LIGHT } } do
		f:add("Hair2", "Strand", strand[2], strand[3], 0.28, strand[1], 3.0, 1.14, strand[5], { -10, 0, strand[4] })
	end
	-- The hat: a wide brim and a crown that narrows in steps and leans back.
	f:add("Head", "Brim", 2.5, 0.12, 2.3, 0, 6.02, 0.06, ROBE, { 5, 0, 0 })
	f:add("Head", "Brim", 1.9, 0.12, 2.8, 0, 6.03, 0.06, ROBE, { 5, 0, 0 })
	f:add("Head", "BrimUnder", 2.2, 0.06, 2.2, 0, 5.94, 0.06, DEEP, { 5, 0, 0 })
	f:add("Head", "HatBand", 1.4, 0.26, 1.34, 0, 6.2, 0.1, DEEP, { 5, 0, 0 })
	f:add("Head", "HatTrim", 1.44, 0.08, 1.38, 0, 6.34, 0.1, GOLD, { 5, 0, 0 })
	f:add("Head", "Crown", 1.24, 0.5, 1.18, 0, 6.56, 0.14, ROBE, { -4, 0, 0 })
	f:add("Head", "Crown", 0.92, 0.5, 0.88, 0, 7.0, 0.24, ROBE, { -14, 0, 0 })
	f:add("Head", "Crown", 0.6, 0.56, 0.58, 0, 7.4, 0.42, SHADE, { -30, 0, 0 })
	f:add("Head", "Crown", 0.32, 0.62, 0.32, 0, 7.7, 0.78, SHADE, { -62, 0, 0 })
	f:add("Head", "HatStar", 0.26, 0.26, 0.26, 0, 7.72, 1.16, STAR, { 45, 0, 45 }, "neon")
	f:add("Head", "Badge", 0.36, 0.36, 0.1, 0, 6.3, -0.64, GOLD, { 0, 0, 45 })
	f:add("Head", "BadgeGem", 0.2, 0.2, 0.12, 0, 6.3, -0.68, STAR, nil, "neon")
	-- Two rings of small stars turn around the hat.
	f:joint("Orbit", "Head", 0, 6.75, 0.1)
	for step = 0, 11 do
		local angle = step / 12 * 2 * pi
		f:add("Orbit", "Ring", 0.86, 0.07, 0.07, cos(angle) * 1.6, 6.75 + sin(angle) * 0.36, 0.1 + sin(angle) * 1.6, GOLD, { 0, -90 - math.deg(angle), 0 })
	end
	for step = 0, 2 do
		local angle = step / 3 * 2 * pi
		f:add("Orbit", "Star", 0.24, 0.24, 0.24, cos(angle) * 1.6, 6.75 + sin(angle) * 0.36, 0.1 + sin(angle) * 1.6, if step == 0 then STAR_LIGHT else STAR, { 45, 0, 45 }, "neon")
	end
	f:add("Chest", "Collar", 0.8, 0.26, 0.7, 0, 4.58, 0, GOLD)
	f:add("Chest", "CapeletFront", 1.5, 0.4, 0.2, 0, 4.36, -0.42, DEEP, { 6, 0, 0 })
	f:both("Chest", "Chest", "Capelet", 0.5, 0.3, 1.0, 0.86, 4.44, 0.04, DEEP, { 0, 0, -18 })
	f:both("Chest", "Chest", "CapeletTrim", 0.54, 0.08, 1.04, 0.92, 4.28, 0.04, GOLD, { 0, 0, -18 })
	f:add("Chest", "Gem", 0.3, 0.3, 0.12, 0, 4.36, -0.54, STAR, { 0, 0, 45 }, "neon")
	f:add("Chest", "Panel", 0.4, 1.0, 0.1, 0, 3.8, -0.42, ROBE)
	f:both("Chest", "Chest", "PanelTrim", 0.07, 1.0, 0.12, 0.22, 3.8, -0.43, GOLD)
	f:add("Cape1", "Cape", 1.4, 1.6, 0.12, 0, 3.6, 0.56, ROBE, { -4, 0, 0 })
	f:add("Body", "Belt", 1.18, 0.2, 0.82, 0, 3.14, 0, GOLD)
	f:add("Body", "BeltStar", 0.3, 0.3, 0.1, 0, 3.14, -0.44, GOLD_DARK, { 0, 0, 45 })
	robe(f, ROBE, DEEP, GOLD)
	f:both("LegR", "LegL", "RobeStar", 0.18, 0.18, 0.06, f.leg + 0.08, 1.78, -0.5, STAR, { 3, 0, 45 }, "neon")
	sleeves(f, ROBE, GOLD)
	-- The staff ends in a ring with a star caught in it.
	local x = f.arm
	f:add("Weapon", "Shaft", 0.16, 5.4, 0.16, x, 2.1, 0, GOLD)
	f:add("Weapon", "Wrap", 0.22, 0.7, 0.22, x, 2.76, 0, DEEP)
	f:add("Weapon", "Butt", 0.22, 0.6, 0.22, x, 4.9, 0, STAR, { 0, 45, 0 }, "neon")
	f:add("Weapon", "Collar", 0.32, 0.24, 0.32, x, -0.5, 0, GOLD_DARK, { 0, 45, 0 })
	for step = 0, 7 do
		local angle = (step + 0.5) / 8 * 2 * pi
		if step ~= 3 and step ~= 4 then
			f:add("Weapon", "Hoop", 0.15, 0.17, 0.6, x, -1.36 - cos(angle) * 0.7, sin(angle) * 0.7, GOLD, { -math.deg(angle), 0, 0 })
		else
			f:add("Weapon", "Hoop", 0.18, 0.22, 0.6, x, -1.36 - cos(angle) * 0.7, sin(angle) * 0.7, GOLD_DARK, { -math.deg(angle), 0, 0 })
		end
	end
	f:add("Weapon", "Muzzle", 0.46, 0.46, 0.46, x, -1.36, 0, STAR, { 45, 0, 45 }, "neon")
	f:add("Weapon", "StarCore", 0.4, 0.4, 0.4, x, -1.36, 0, STAR_LIGHT, { 0, 45, 0 }, "neon")
	f:add("Weapon", "Point", 0.13, 0.7, 0.18, x, -2.36, 0, GOLD)
	local function orbit(t)
		return { Orbit = { 0, 360 * t, 0 } }
	end
	calm(f, UPRIGHT, 10, orbit)
	raise(f, orbit)
	table.insert(mages, f:finish(8))
end

-- Maren: a keeper of fates. Ivory hood, plum lining, copper-brown hair, a floating book and an hourglass staff. ----
do
	local IVORY, SHADE, GOLD, GOLD_DARK = hex("efe6d6"), hex("cfc2ac"), hex("dcae52"), hex("a47a32")
	local PLUM, PLUM_DARK, LIGHT, LIGHT_PALE = hex("5a3a78"), hex("3a2552"), hex("46e0c0"), hex("c4fff0")
	local HAIR, HAIR_LIGHT, PAGE = hex("b8683a"), hex("db8e55"), hex("fbf3dc")
	local f = figure("Maren", {
		legs = SHADE, boots = PLUM_DARK, metal = GOLD, body = IVORY, waist = PLUM, sleeve = IVORY, hand = hex("e9b894"), skin = hex("ecbd9a"), shade = hex("cd9874"),
	}, 1)
	-- Serene: eyes nearly closed, drooping outwards, freckles and full lips.
	face(f, {
		skin = hex("ecbd9a"), shade = hex("d6a07c"), iris = hex("2f9f88"), brow = hex("8a4a28"), eye = { 0.36, 0.26, 0.3, -0.03, -8 }, lid = 0.4, lash = "thin",
		brows = { 0.32, 0.05, -14, -0.04 }, nose = "long", mouth = "lips", mouthWidth = 0.14, lip = hex("a8564a"), lipLight = hex("c8786a"), chin = { 0.68, 0.08 },
	})
	for _, spot in { { 0.34, 5.0 }, { 0.44, 4.95 }, { 0.5, 5.03 } } do
		f:both("Head", "Head", "Freckle", 0.04, 0.04, 0.03, spot[1], spot[2], -0.555, hex("b87850"))
	end
	f:add("Head", "HairFront", 1.26, 0.3, 0.2, 0, 5.74, -0.54, HAIR)
	f:both("Head", "Head", "Parting", 0.6, 0.24, 0.14, 0.36, 5.72, -0.6, HAIR_LIGHT, { 0, 0, -18 })
	-- Two long braids fall over the front of the shoulders.
	for step = 0, 4 do
		f:both("Head", "Head", "Braid", 0.3 - step * 0.02, 0.36, 0.3, 0.66 + step * 0.03, 4.86 - step * 0.34, -0.42 - step * 0.02, if step % 2 == 0 then HAIR else HAIR_LIGHT, { 0, 0, if step % 2 == 0 then 10 else -10 })
	end
	f:both("Head", "Head", "BraidRing", 0.34, 0.12, 0.34, 0.8, 3.22, -0.5, GOLD)
	-- The hood: a shell around the head with a gold band and a pointed back.
	f:add("Head", "Hood", 1.62, 0.34, 1.5, 0, 6.02, 0.14, IVORY)
	f:add("Head", "Hood", 1.2, 0.3, 1.2, 0, 6.28, 0.26, IVORY, { -8, 0, 0 })
	f:both("Head", "Head", "HoodSide", 0.2, 1.5, 1.24, 0.76, 5.3, 0.24, IVORY, { 0, 0, 4 })
	f:both("Head", "Head", "HoodEdge", 0.12, 1.5, 0.12, 0.74, 5.3, -0.42, GOLD, { 0, 0, 4 })
	f:add("Head", "HoodEdge", 1.6, 0.12, 0.12, 0, 6.06, -0.62, GOLD)
	f:add("Head", "HoodBack", 1.6, 1.6, 0.24, 0, 5.32, 0.86, IVORY)
	f:add("Head", "HoodPoint", 0.7, 0.4, 0.8, 0, 6.1, 1.0, SHADE, { 24, 0, 0 })
	f:add("Head", "Diadem", 0.3, 0.3, 0.1, 0, 6.02, -0.68, GOLD, { 0, 0, 45 })
	f:add("Head", "DiademGem", 0.17, 0.17, 0.12, 0, 6.02, -0.72, LIGHT, { 0, 0, 45 }, "neon")
	f:both("Head", "Head", "DiademRay", 0.08, 0.42, 0.08, 0.24, 6.22, -0.66, GOLD, { 0, 0, -36 })
	f:add("Head", "DiademRay", 0.08, 0.56, 0.08, 0, 6.38, -0.66, GOLD)
	f:add("Chest", "Mantle", 1.7, 0.46, 1.1, 0, 4.44, 0.06, IVORY)
	f:add("Chest", "MantleTrim", 1.76, 0.1, 1.16, 0, 4.22, 0.06, GOLD)
	f:both("Chest", "Chest", "Stole", 0.3, 1.5, 0.1, 0.34, 3.6, -0.46, PLUM, { 3, 0, 3 })
	f:both("Chest", "Chest", "StoleMark", 0.16, 0.16, 0.06, 0.36, 3.3, -0.52, GOLD, { 0, 0, 45 })
	f:add("Chest", "Clasp", 0.34, 0.34, 0.12, 0, 4.4, -0.54, GOLD, { 0, 0, 45 })
	f:add("Chest", "ClaspGem", 0.18, 0.18, 0.14, 0, 4.4, -0.58, LIGHT, { 0, 0, 45 }, "neon")
	f:add("Cape1", "Cape", 1.6, 1.7, 0.12, 0, 3.6, 0.66, IVORY, { -4, 0, 0 })
	f:add("Cape1", "CapeSun", 0.6, 0.6, 0.06, 0, 3.7, 0.75, GOLD, { -4, 0, 45 })
	f:add("Cape1", "CapeSun", 0.6, 0.6, 0.06, 0, 3.7, 0.74, GOLD_DARK, { -4, 0, 0 })
	f:add("Body", "Cord", 1.2, 0.14, 0.84, 0, 3.16, 0, GOLD)
	robe(f, IVORY, PLUM, GOLD)
	sleeves(f, IVORY, PLUM)
	-- The book floats open by the left hand.
	f:joint("Book", "Chest", -1.5, 4.1, -0.9)
	for _, side in { 1, -1 } do
		f:add("Book", "Cover", 0.74, 0.08, 1.0, -1.5 + side * 0.36, 4.0, -0.9, PLUM_DARK, { 26, 0, side * 14 })
		f:add("Book", "Pages", 0.66, 0.12, 0.88, -1.5 + side * 0.34, 4.09, -0.94, PAGE, { 26, 0, side * 14 })
		for line = -1, 1 do
			f:add("Book", "Writing", 0.44, 0.03, 0.07, -1.5 + side * 0.34, 4.16 + line * 0.1, -0.97 - line * 0.22, LIGHT, { 26, 0, side * 14 }, "neon")
		end
	end
	f:add("Book", "Spine", 0.14, 0.1, 1.04, -1.5, 3.9, -0.88, GOLD, { 26, 0, 0 })
	f:add("Book", "LoosePage", 0.36, 0.03, 0.44, -1.86, 4.7, -0.8, PAGE, { 40, 30, 20 })
	f:add("Book", "LoosePage", 0.3, 0.03, 0.38, -1.1, 4.86, -1.1, PAGE, { -20, 50, -24 })
	-- The staff carries an hourglass.
	local x = f.arm
	f:add("Weapon", "Shaft", 0.17, 5.4, 0.17, x, 2.1, 0, PLUM_DARK)
	f:add("Weapon", "Wrap", 0.23, 0.7, 0.23, x, 2.76, 0, GOLD_DARK)
	f:add("Weapon", "Butt", 0.24, 0.5, 0.24, x, 4.9, 0, GOLD, { 0, 45, 0 })
	f:add("Weapon", "Plate", 0.86, 0.14, 0.86, x, -0.6, 0, GOLD)
	f:add("Weapon", "Plate", 0.86, 0.14, 0.86, x, -2.0, 0, GOLD)
	for _, corner in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
		f:add("Weapon", "Post", 0.09, 1.3, 0.09, x + corner[1] * 0.34, -1.3, corner[2] * 0.34, GOLD_DARK)
	end
	f:add("Weapon", "Glass", 0.54, 0.34, 0.54, x, -0.86, 0, LIGHT_PALE, nil, "neon")
	f:add("Weapon", "Glass", 0.3, 0.26, 0.3, x, -1.14, 0, LIGHT_PALE, nil, "neon")
	f:add("Weapon", "Neck", 0.14, 0.2, 0.14, x, -1.32, 0, LIGHT, nil, "neon")
	f:add("Weapon", "Glass", 0.3, 0.2, 0.3, x, -1.5, 0, LIGHT, nil, "neon")
	f:add("Weapon", "Muzzle", 0.54, 0.34, 0.54, x, -1.74, 0, LIGHT, nil, "neon")
	f:add("Weapon", "Spire", 0.13, 0.6, 0.13, x, -2.36, 0, GOLD, { 0, 45, 0 })
	local function book(t)
		return { Book = { 3 * sin(t * 2 * pi), 5 * cos(t * 2 * pi), 0, 0, 0.12 * sin(t * 2 * pi), 0 } }
	end
	calm(f, with(UPRIGHT, { ArmL = { 40, 0, -14 }, ForeL = { 66, 0, 10 } }), 10, book)
	point(f, book)
	table.insert(mages, f:finish(6.9))
end

-- Vesna: a dragon tamer. Black and ember coat, pale strawberry hair, a horned circlet and a young dragon. ----------
do
	local COAT, COAT_LIGHT, EMBER, EMBER_LIGHT = hex("2a2028"), hex("43323c"), hex("ff7a2a"), hex("ffd07a")
	local RUST, GOLD, GOLD_DARK, HAIR, HAIR_LIGHT = hex("b8401f"), hex("dcab4a"), hex("a0742c"), hex("e8b48a"), hex("f8d6b2")
	local SCALE, SCALE_LIGHT, SCALE_DARK, MEMBRANE = hex("4b5a6e"), hex("6f8196"), hex("333f50"), hex("c8552a")
	local f = figure("Vesna", {
		legs = COAT, boots = hex("1f171d"), metal = GOLD, body = COAT, waist = RUST, sleeve = COAT, fore = COAT_LIGHT, hand = hex("1f171d"),
		skin = hex("f4cdb0"), shade = hex("d8a488"),
	}, 1.02)
	-- Haughty: slit pupils under heavy shadowed lids, thin arched brows, bold lips and a beauty mark.
	face(f, {
		skin = hex("f4cdb0"), shade = hex("e2b092"), iris = hex("e8962a"), brow = hex("a8683e"), eye = { 0.36, 0.28, 0.3, 0, 11 }, lid = 0.3, lidColor = hex("a84a34"), lash = "wing", pupil = "slit",
		brows = { 0.42, 0.045, 20, 0.08 }, nose = "small", mouth = "lips", mouthWidth = 0.22, lip = hex("a82a24"), lipLight = hex("d0443a"), chin = { 0.5, 0.12 },
	})
	f:add("Head", "BeautyMark", 0.05, 0.05, 0.03, 0.26, 4.88, -0.56, INK)
	f:add("Head", "HairCap", 1.4, 0.54, 1.26, 0, 5.86, 0.08, HAIR)
	f:add("Head", "HairBack", 1.42, 1.3, 0.4, 0, 5.3, 0.6, HAIR)
	f:add("Head", "Wave", 0.94, 0.42, 0.24, 0.24, 5.86, -0.6, HAIR_LIGHT, { 0, 0, 16 })
	f:add("Head", "Wave", 0.4, 0.5, 0.2, -0.5, 5.78, -0.58, HAIR, { 0, 0, -26 })
	f:both("Head", "Head", "HairSide", 0.26, 1.2, 0.74, 0.7, 5.2, 0.16, HAIR)
	f:add("Head", "Curl", 0.3, 0.9, 0.3, 0.76, 4.5, -0.26, HAIR_LIGHT, { 0, 0, 12 })
	f:add("Head", "Curl", 0.24, 0.6, 0.24, 0.72, 3.9, -0.3, HAIR, { 0, 0, -16 })
	for _, strand in { { -0.5, 0.6, 1.6, -10, HAIR }, { 0.5, 0.6, 1.7, 10, HAIR }, { 0, 0.54, 1.7, 0, HAIR_LIGHT }, { -0.96, 0.34, 1.2, -24, HAIR_LIGHT }, { 0.98, 0.34, 1.1, 22, HAIR_LIGHT } } do
		f:add("Hair1", "Strand", strand[2], strand[3], 0.4, strand[1], 4.6, 0.92, strand[5], { -8, 0, strand[4] })
	end
	for _, strand in { { -0.54, 0.46, 1.2, 14, HAIR }, { 0.5, 0.46, 1.1, -14, HAIR }, { 0, 0.4, 1.3, 6, HAIR_LIGHT } } do
		f:add("Hair2", "Strand", strand[2], strand[3], 0.32, strand[1], 3.4, 1.12, strand[5], { -8, 0, strand[4] })
	end
	-- Dragon horns curl back from a gold circlet.
	f:add("Head", "Circlet", 1.46, 0.13, 1.34, 0, 6.06, 0.06, GOLD)
	f:add("Head", "CircletGem", 0.22, 0.22, 0.12, 0, 6.1, -0.64, EMBER, { 0, 0, 45 }, "neon")
	f:both("Head", "Head", "Horn", 0.28, 0.6, 0.3, 0.58, 6.34, 0.1, COAT_LIGHT, { 24, 0, -24 })
	f:both("Head", "Head", "Horn", 0.22, 0.6, 0.24, 0.72, 6.72, 0.4, COAT, { 56, 0, -14 })
	f:both("Head", "Head", "HornTip", 0.14, 0.6, 0.15, 0.78, 6.96, 0.84, EMBER, { 40, 0, -6 })
	f:both("Head", "Head", "Earring", 0.1, 0.36, 0.1, 0.72, 4.72, -0.2, GOLD)
	-- A high-collared coat fastened with gold, a scaled mantle on one shoulder.
	f:both("Chest", "Chest", "Collar", 0.2, 0.7, 0.6, 0.48, 4.8, 0.14, COAT, { 0, 0, -20 })
	f:add("Chest", "CollarBack", 0.9, 0.66, 0.14, 0, 4.8, 0.44, RUST)
	f:add("Chest", "Front", 0.5, 1.2, 0.12, 0, 3.94, -0.42, RUST)
	for step = 0, 3 do
		f:add("Chest", "Button", 0.42, 0.07, 0.08, 0, 4.3 - step * 0.26, -0.5, GOLD, { 0, 0, if step % 2 == 0 then 8 else -8 })
	end
	f:both("Chest", "Chest", "CoatSide", 0.36, 1.2, 0.14, 0.44, 3.9, -0.42, COAT_LIGHT, { 0, 0, -5 })
	for step = 0, 2 do
		f:add("ArmR", "ScalePlate", 0.74 - step * 0.08, 0.2, 0.8 - step * 0.06, f.arm * (1 + step * 0.05), 4.5 - step * 0.2, 0, if step % 2 == 0 then GOLD else RUST, { 0, 0, -14 })
	end
	f:add("Body", "Belt", 1.26, 0.24, 0.86, 0, 3.14, 0, GOLD_DARK)
	f:add("Body", "Buckle", 0.42, 0.42, 0.12, 0, 3.12, -0.46, GOLD, { 0, 0, 45 })
	f:add("Body", "BuckleGem", 0.2, 0.2, 0.14, 0, 3.12, -0.5, EMBER, { 0, 0, 45 }, "neon")
	robe(f, COAT, RUST, GOLD)
	f:both("ForeR", "ForeL", "Cuff", 0.6, 0.3, 0.62, f.arm, 3.02, 0, COAT)
	f:both("ForeR", "ForeL", "CuffTrim", 0.63, 0.09, 0.65, f.arm, 3.2, 0, GOLD)
	f:add("ForeR", "Claw", 0.36, 0.12, 0.42, f.arm, 2.6, 0, GOLD)
	-- A flame always burns in the open right hand.
	local x = f.arm
	f:add("Weapon", "Muzzle", 0.42, 0.42, 0.42, x, 2.22, -0.1, EMBER, { 45, 20, 45 }, "neon")
	f:add("Weapon", "Flame", 0.3, 0.42, 0.3, x, 2.18, -0.1, EMBER_LIGHT, { 0, 45, 0 }, "neon")
	-- The young dragon flies at the left shoulder.
	f:joint("Pet", "Chest", -1.9, 5.3, 0.3)
	f:joint("PetHead", "Pet", -1.9, 5.7, -0.2)
	f:joint("PetWingR", "Pet", -1.66, 5.6, 0.4)
	f:joint("PetWingL", "Pet", -2.14, 5.6, 0.4)
	f:joint("PetTail", "Pet", -1.9, 5.1, 0.8)
	f:add("Pet", "DragonBody", 0.56, 0.6, 0.9, -1.9, 5.3, 0.3, SCALE, { -16, 0, 0 })
	f:add("Pet", "DragonBelly", 0.42, 0.44, 0.8, -1.9, 5.16, 0.18, SCALE_LIGHT, { -16, 0, 0 })
	f:add("Pet", "DragonNeck", 0.36, 0.5, 0.36, -1.9, 5.62, -0.1, SCALE, { -24, 0, 0 })
	for step = 0, 2 do
		f:add("Pet", "DragonSpine", 0.1, 0.24, 0.18, -1.9, 5.8 - step * 0.1, 0.06 + step * 0.28, EMBER, { 26, 0, 0 })
	end
	for _, side in { 1, -1 } do
		f:add("Pet", "DragonLeg", 0.2, 0.36, 0.26, -1.9 + side * 0.24, 4.94, 0.4, SCALE_DARK, { 20, 0, 0 })
		f:add("Pet", "DragonArm", 0.15, 0.3, 0.18, -1.9 + side * 0.24, 5.08, -0.1, SCALE_DARK, { -20, 0, 0 })
	end
	f:add("PetHead", "DragonHead", 0.52, 0.42, 0.5, -1.9, 5.94, -0.32, SCALE)
	f:add("PetHead", "DragonSnout", 0.38, 0.22, 0.42, -1.9, 5.9, -0.7, SCALE_LIGHT)
	f:add("PetHead", "DragonJaw", 0.34, 0.1, 0.4, -1.9, 5.74, -0.66, SCALE_DARK, { 8, 0, 0 })
	for _, side in { 1, -1 } do
		f:add("PetHead", "DragonEye", 0.05, 0.13, 0.17, -1.9 + side * 0.26, 6.0, -0.42, EMBER_LIGHT, nil, "neon")
		f:add("PetHead", "DragonHorn", 0.11, 0.42, 0.11, -1.9 + side * 0.18, 6.26, -0.1, SCALE_DARK, { 46, 0, side * -10 })
	end
	for name, side in { PetWingR = 1, PetWingL = -1 } do
		f:add(name, "WingArm", 1.1, 0.12, 0.14, -1.9 + side * 0.78, 5.72, 0.3, SCALE_DARK, { 0, side * -14, side * 12 })
		f:add(name, "WingSkin", 0.6, 0.06, 0.8, -1.9 + side * 0.56, 5.66, 0.72, MEMBRANE, { 0, side * -6, side * 12 })
		f:add(name, "WingSkin", 0.5, 0.06, 0.54, -1.9 + side * 1.08, 5.78, 0.7, RUST, { 0, side * -20, side * 12 })
	end
	f:add("PetTail", "DragonTail", 0.26, 0.26, 0.7, -1.9, 5.04, 1.04, SCALE, { 14, 0, 0 })
	f:add("PetTail", "DragonTail", 0.17, 0.17, 0.6, -1.9, 4.94, 1.6, SCALE_DARK, { 4, 0, 0 })
	f:add("PetTail", "DragonTailTip", 0.32, 0.08, 0.32, -1.9, 4.94, 1.98, EMBER, { 0, 45, 0 })
	local function dragon(beats)
		return function(t)
			local a = t * 2 * pi
			local flap = sin(a * beats)
			return {
				Pet = { 3 * sin(a), 6 * cos(a), 0, 0, 0.16 * sin(a) - 0.05 * flap, 0 },
				PetHead = { 4 * sin(a + 1), 8 * sin(a), 0 },
				PetWingR = { 0, 0, 10 + 32 * flap },
				PetWingL = { 0, 0, -10 - 32 * flap },
				PetTail = { 6 * sin(a), 16 * sin(a + 0.6), 0 },
			}
		end
	end
	calm(f, { ArmR = { 24, 0, 18 }, ForeR = { 92, 0, -8 }, Weapon = { 60, 0, 0 }, ArmL = { -8, 0, -26 }, ForeL = { 62, 0, 46 } }, -12, dragon(2))
	throw(f, dragon(2))
	table.insert(mages, f:finish(7.1))
end

-- Sable: a witch of the deep wood. Dark green feathers, antique gold, ash hair in a long braid, a tame crow. --------
do
	local DRESS, DRESS_LIGHT, FEATHER, FEATHER_LIGHT = hex("20302f"), hex("344b48"), hex("16211f"), hex("2f5a50")
	local GOLD, GOLD_DARK, HEX, HEX_LIGHT = hex("c9a050"), hex("8a6a2e"), hex("e0305e"), hex("ff8aa6")
	local HAIR, HAIR_SHADE, WINE = hex("cfcad2"), hex("a39ca8"), hex("6e1f36")
	local f = figure("Sable", {
		legs = FEATHER, boots = FEATHER, metal = GOLD, body = DRESS, waist = DRESS_LIGHT, sleeve = DRESS, hand = WINE, skin = hex("ead2cc"), shade = hex("c8a5a0"),
	}, 1)
	-- Uncanny: tall narrow eyes in dark shadow, no smile, and a painted line down the face.
	face(f, {
		skin = hex("ead2cc"), shade = hex("d3b2ac"), iris = hex("d02850"), brow = HAIR_SHADE, eye = { 0.24, 0.32, 0.27, -0.01, 9 }, lid = 0.22, lidColor = hex("4a2836"), lash = "thin",
		brows = { 0.24, 0.05, 28, 0.06 }, nose = "long", mouth = "line", mouthWidth = 0.14, lip = hex("5a1c30"), chin = { 0.44, 0.16 },
	})
	f:both("Head", "Head", "Shadow", 0.28, 0.07, 0.03, 0.28, 4.99, -0.562, hex("b08890"))
	f:both("Head", "Head", "Paint", 0.05, 0.3, 0.03, 0.27, 4.8, -0.558, HEX)
	f:add("Head", "Paint", 0.09, 0.2, 0.03, 0, 5.54, -0.565, HEX, { 0, 0, 0 })
	f:add("Head", "HairCap", 1.4, 0.5, 1.26, 0, 5.86, 0.08, HAIR)
	f:add("Head", "HairBack", 1.4, 1.1, 0.4, 0, 5.4, 0.6, HAIR_SHADE)
	f:both("Head", "Head", "Curtain", 0.4, 0.62, 0.16, 0.46, 5.62, -0.58, HAIR, { 0, 0, 26 })
	f:both("Head", "Head", "HairSide", 0.2, 1.4, 0.7, 0.68, 5.16, 0.18, HAIR)
	f:both("Head", "Head", "Lock", 0.18, 1.1, 0.2, 0.7, 4.6, -0.4, HAIR_SHADE, { 0, 0, 4 })
	-- One thick braid down the back, tied with gold.
	for step = 0, 3 do
		f:add("Hair1", "Braid", 0.6 - step * 0.03, 0.46, 0.44, if step % 2 == 0 then 0.06 else -0.06, 5.1 - step * 0.4, 0.96, if step % 2 == 0 then HAIR else HAIR_SHADE, { -6, 0, if step % 2 == 0 then 14 else -14 })
		f:add("Hair2", "Braid", 0.46 - step * 0.05, 0.44, 0.36, if step % 2 == 0 then 0.05 else -0.05, 3.5 - step * 0.38, 1.06, if step % 2 == 0 then HAIR else HAIR_SHADE, { -6, 0, if step % 2 == 0 then 14 else -14 })
	end
	f:add("Hair1", "BraidRing", 0.66, 0.14, 0.52, 0, 5.32, 0.92, GOLD)
	f:add("Hair2", "BraidRing", 0.36, 0.14, 0.4, 0, 2.2, 1.1, GOLD)
	-- A plumed half circlet: feathers fan out from the temples.
	f:add("Head", "Circlet", 1.44, 0.1, 1.32, 0, 5.98, 0.06, GOLD)
	f:add("Head", "CircletDrop", 0.16, 0.24, 0.1, 0, 5.88, -0.64, HEX, { 0, 0, 45 }, "neon")
	for step = 0, 3 do
		f:both("Head", "Head", "Plume", 0.12, 1.0 - step * 0.14, 0.32, 0.78 + step * 0.1, 6.42 - step * 0.2, 0.16 + step * 0.12, if step % 2 == 0 then FEATHER else FEATHER_LIGHT, { -20 - step * 10, 0, -14 - step * 20 })
	end
	-- A mantle of layered feathers.
	for row = 0, 2 do
		for index = -3, 3 do
			f:add("Chest", "Feather", 0.36, 0.56, 0.12, index * (0.3 + row * 0.03), 4.6 - row * 0.26, 0.44 + row * 0.06, if (index + row) % 2 == 0 then FEATHER else FEATHER_LIGHT, { -16, 0, -index * 7 })
		end
		f:both("Chest", "Chest", "ShoulderFeather", 0.56 - row * 0.06, 0.18, 0.96 - row * 0.12, 0.8 + row * 0.18, 4.58 - row * 0.16, 0, if row % 2 == 0 then FEATHER else FEATHER_LIGHT, { 0, 0, -16 - row * 16 })
	end
	f:add("Chest", "Collar", 0.66, 0.3, 0.6, 0, 4.6, 0, GOLD_DARK)
	f:add("Chest", "CollarGem", 0.2, 0.26, 0.1, 0, 4.56, -0.34, HEX, { 0, 0, 45 }, "neon")
	f:both("Chest", "Chest", "Filigree", 0.1, 0.8, 0.08, 0.26, 4.04, -0.43, GOLD, { 0, 0, -20 })
	f:both("Chest", "Chest", "Filigree", 0.09, 0.5, 0.08, 0.2, 3.56, -0.38, GOLD, { 0, 0, 24 })
	f:add("Body", "Belt", 1.18, 0.18, 0.82, 0, 3.16, 0, GOLD)
	f:both("Body", "Body", "HipFeather", 0.18, 0.8, 0.5, 0.74, 2.86, -0.06, FEATHER_LIGHT, { 0, 0, 24 })
	f:both("Body", "Body", "HipFeather", 0.36, 0.7, 0.12, 0.44, 2.8, -0.48, FEATHER, { 6, 0, 18 })
	f:add("Body", "BeltGem", 0.28, 0.28, 0.12, 0, 3.1, -0.46, HEX, { 0, 0, 45 }, "neon")
	robe(f, DRESS, WINE, GOLD_DARK)
	f:both("ForeR", "ForeL", "Bracer", 0.54, 0.4, 0.56, f.arm, 3.2, 0, GOLD_DARK)
	f:both("ForeR", "ForeL", "BracerFeather", 0.14, 0.5, 0.4, f.arm + 0.28, 3.34, 0.1, FEATHER_LIGHT, { 0, 0, -18 })
	-- A crooked staff with a thorned crescent holding a red light.
	local x = f.arm
	f:add("Weapon", "Shaft", 0.18, 3.0, 0.18, x, 3.0, 0, hex("3a2a26"))
	f:add("Weapon", "Shaft", 0.18, 2.2, 0.18, x, 0.5, 0.05, hex("3a2a26"), { 4, 0, 0 })
	f:add("Weapon", "Knot", 0.28, 0.3, 0.28, x, 1.56, 0, GOLD_DARK, { 0, 45, 0 })
	f:add("Weapon", "Butt", 0.12, 0.6, 0.12, x, 4.7, 0, GOLD)
	for step = 0, 5 do
		local angle = math.rad(20 + step * 48)
		local size = 0.24 - math.abs(step - 1.5) * 0.025
		f:add("Weapon", "Crook", size, size, 0.66, x, -1.3 + cos(angle) * 0.74, sin(angle) * 0.74, hex("3a2a26"), { math.deg(angle), 0, 0 })
		f:add("Weapon", "Thorn", 0.08, 0.34, 0.08, x, -1.3 + cos(angle) * 0.96, sin(angle) * 0.96, HEX, { math.deg(angle) + 24, 0, 0 })
	end
	f:add("Weapon", "Muzzle", 0.44, 0.6, 0.44, x, -1.3, 0, HEX, { 0, 45, 0 }, "neon")
	f:add("Weapon", "Light", 0.26, 0.8, 0.26, x, -1.3, 0, HEX_LIGHT, nil, "neon")
	-- The crow sits on her left shoulder. Its parts are measured from its feet.
	local cx, cy = -1.34, 5.0
	local CROW, CROW_LIGHT = hex("39435e"), hex("5f6d92")
	f:joint("Pet", "Chest", cx, cy, 0.05)
	f:joint("PetWingR", "Pet", cx + 0.18, cy + 0.48, 0.1)
	f:joint("PetWingL", "Pet", cx - 0.18, cy + 0.48, 0.1)
	f:add("Pet", "CrowBody", 0.42, 0.48, 0.72, cx, cy + 0.30, 0.1, CROW, { 28, 0, 0 })
	f:add("Pet", "CrowTail", 0.32, 0.1, 0.6, cx, cy + 0.08, 0.62, CROW_LIGHT, { 24, 0, 0 })
	f:add("Pet", "CrowHead", 0.36, 0.34, 0.38, cx, cy + 0.70, -0.22, CROW)
	f:add("Pet", "CrowBeak", 0.13, 0.13, 0.36, cx, cy + 0.66, -0.54, GOLD_DARK, { -10, 0, 0 })
	for _, side in { 1, -1 } do
		f:add("Pet", "CrowEye", 0.04, 0.1, 0.1, cx + side * 0.18, cy + 0.76, -0.3, HEX, nil, "neon")
		f:add("Pet", "CrowFoot", 0.08, 0.2, 0.12, cx + side * 0.12, cy + 0.02, 0.0, GOLD_DARK)
	end
	for name, side in { PetWingR = 1, PetWingL = -1 } do
		f:add(name, "CrowWing", 0.09, 0.42, 0.72, cx + side * 0.25, cy + 0.30, 0.22, CROW_LIGHT, { 24, 0, 0 })
		f:add(name, "CrowWing", 0.07, 0.24, 0.6, cx + side * 0.28, cy + 0.16, 0.46, CROW_LIGHT, { 24, 0, 0 })
	end
	local function crow(spread)
		return function(t)
			local a = t * 2 * pi
			local flap = spread * (0.6 + 0.4 * sin(a * 3))
			return {
				Pet = { 0, 10 * sin(a), 0, 0, 0.1 * (spread / 90) * (1 + sin(a * 3)), 0 },
				PetWingR = { 0, 0, flap },
				PetWingL = { 0, 0, -flap },
			}
		end
	end
	calm(f, UPRIGHT, 12, crow(4))
	raise(f, crow(95))
	table.insert(mages, f:finish(7.1))
end

fs.writeFile("assets/Mages.rbxm", roblox.serializeModel(mages))
print("wrote assets/Mages.rbxm")
