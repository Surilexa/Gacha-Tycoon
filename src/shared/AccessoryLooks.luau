-- What each cosmetic accessory looks like, built from smooth blocks, cylinders and balls. ArtifactModels puts them on
-- characters. Like artifacts they are measured from a spot on the body (see PLACES there) and face -Z.
-- A piece is { size, at = CFrame, color, shape = "Ball", "Cylinder" or "Wedge", glow, glass = transparency, shine,
-- wing = 1 or -1 for the wing it beats with }. Cylinders lie along X, as they do in Roblox.
local hex = Color3.fromHex
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local rad = math.rad
local UPRIGHT = A(0, 0, rad(90))

local AccessoryLooks = { Looks = {} }
local looks = AccessoryLooks.Looks

local function block(list, width, height, depth, at, color, extra)
	local piece = { size = V(width, height, depth), at = at, color = color }
	for key, value in extra or {} do
		piece[key] = value
	end
	table.insert(list, piece)
	return list
end

-- A flat round disc, and a round plate that faces the front.
local function disc(list, across, height, at, color, extra)
	extra = table.clone(extra or {})
	extra.shape = "Cylinder"
	return block(list, height, across, across, at * UPRIGHT, color, extra)
end

local function plate(list, across, depth, at, color, extra)
	extra = table.clone(extra or {})
	extra.shape = "Cylinder"
	return block(list, depth, across, across, at * A(0, rad(90), 0), color, extra)
end

local function ball(list, across, at, color, extra)
	extra = table.clone(extra or {})
	extra.shape = "Ball"
	return block(list, across, across, across, at, color, extra)
end

-- count places on a flat circle, each facing outwards.
local function around(count, radius, height, place)
	for index = 1, count do
		local angle = index / count * 2 * math.pi
		place(C(0, height, 0) * A(0, angle, 0) * C(0, 0, -radius), index, angle)
	end
end

-- Heads ---------------------------------------------------------------------------------------------------

do -- A knitted alley cat: tabby stripes, sleepy green eyes and one tooth.
	local hat = {}
	local MUSTARD, BROWN, DARK, PINK, EYE, INK, WHITE = hex("e9ab1c"), hex("8a4634"), hex("6b3326"), hex("f0a08e"), hex("b9dc4c"), hex("241a18"), hex("fbf6ee")
	disc(hat, 1.6, 0.36, C(0, 0.34, 0), BROWN)
	disc(hat, 1.64, 0.05, C(0, 0.24, 0), DARK)
	disc(hat, 1.64, 0.05, C(0, 0.36, 0), DARK)
	disc(hat, 1.64, 0.05, C(0, 0.48, 0), DARK)
	for index, across in { 1.5, 1.46, 1.36, 1.18, 0.9, 0.5 } do
		disc(hat, across, 0.13, C(0, 0.5 + index * 0.12, 0), MUSTARD)
	end
	for _, side in { -1, 1 } do
		local ear = C(side * 0.5, 1.12, 0.02) * A(0, 0, rad(-side * 22))
		block(hat, 0.5, 0.5, 0.2, ear * A(0, 0, rad(45)), MUSTARD)
		block(hat, 0.3, 0.3, 0.06, ear * C(0, 0, -0.1) * A(0, 0, rad(45)), PINK)
		local eye = A(0, rad(-side * 26), 0) * C(0, 0.82, -0.7)
		plate(hat, 0.28, 0.08, eye, EYE)
		block(hat, 0.07, 0.2, 0.04, eye * C(0, -0.02, -0.04), INK)
		block(hat, 0.32, 0.12, 0.1, eye * C(0, 0.11, -0.01) * A(0, 0, rad(side * 10)), MUSTARD)
		block(hat, 0.2, 0.045, 0.05, C(side * 0.09, 0.61, -0.74) * A(0, 0, rad(side * 14)), INK)
		for row = 0, 1 do
			block(hat, 0.26, 0.06, 0.06, A(0, rad(-side * (62 + row * 6)), 0) * C(0, 0.68 + row * 0.16, -0.72), BROWN)
		end
	end
	for layer, across in { [3] = 1.36, [4] = 1.18, [5] = 0.9 } do -- three stripes over the forehead
		for index = -1, 1 do
			block(hat, 0.1, 0.135, 0.12, A(0, rad(-index * (10 + layer * 3)), 0) * C(0, 0.5 + layer * 0.12, -across / 2 + 0.03), BROWN)
		end
	end
	block(hat, 0.13, 0.09, 0.07, C(0, 0.72, -0.73), PINK)
	block(hat, 0.08, 0.1, 0.05, C(0.12, 0.56, -0.75), WHITE)
	looks.Head_AlleyCat = hat
end

-- A pointed hat: stacked rings that lean over more and more towards the tip.
local function cone(list, rings, colors)
	for index, ring in rings do
		local across, height, x, z, lean = table.unpack(ring)
		disc(list, across, ring[6] or 0.24, C(x, height, z) * A(rad(lean * 0.6), 0, rad(-lean)), colors[(index - 1) % #colors + 1])
	end
end

do -- Pale as moonlight, with a silver branch around it and stars hanging from the brim.
	local hat = {}
	local ICE, PALE, SHADE, DEEP, SILVER, STAR = hex("c4d7ea"), hex("dfeaf5"), hex("8ea9cb"), hex("4a628f"), hex("e6e9f2"), hex("9fe8ff")
	disc(hat, 2.76, 0.07, C(0, 0.5, 0), ICE)
	disc(hat, 2.7, 0.05, C(0, 0.45, 0), DEEP)
	around(22, 1.6, 0.42, function(at)
		block(hat, 0.54, 0.06, 0.62, at * A(rad(-20), 0, 0), ICE)
		block(hat, 0.5, 0.04, 0.56, at * C(0, -0.05, 0.02) * A(rad(-20), 0, 0), DEEP)
	end)
	cone(hat, {
		{ 1.5, 0.62, 0, 0, 0, 0.26 }, { 1.34, 0.84, 0, 0.01, 2 }, { 1.16, 1.05, 0.01, 0.03, 4 }, { 0.98, 1.26, 0.03, 0.07, 8 }, { 0.8, 1.46, 0.07, 0.13, 14 },
		{ 0.64, 1.64, 0.14, 0.2, 24 }, { 0.5, 1.79, 0.25, 0.28, 38 }, { 0.36, 1.89, 0.4, 0.36, 54 }, { 0.22, 1.93, 0.57, 0.42, 74 },
	}, { ICE, ICE, PALE })
	disc(hat, 1.56, 0.1, C(0, 0.6, 0), SHADE)
	around(14, 0.8, 0.68, function(at, index) -- the branch, with a twig now and then
		block(hat, 0.42, 0.06, 0.06, at * A(0, 0, rad(if index % 2 == 0 then 16 else -16)), SILVER, { shine = 0.15 })
		if index % 2 == 0 then
			block(hat, 0.05, 0.34, 0.05, at * C(0, 0.13, -0.05) * A(rad(-24), 0, rad(if index % 4 == 0 then 32 else -32)), SILVER, { shine = 0.15 })
			ball(hat, 0.09, at * C(if index % 4 == 0 then -0.1 else 0.1, 0.28, -0.12), STAR, { glow = true })
		end
	end)
	for index, angle in { 38, 62, 300, 322 } do
		local drop = A(0, rad(angle), 0) * C(0, 0.28, -1.78)
		local length = if index % 2 == 0 then 0.34 else 0.22
		block(hat, 0.02, length, 0.02, drop * C(0, -length / 2, 0), SILVER)
		block(hat, 0.13, 0.13, 0.04, drop * C(0, -length - 0.06, 0) * A(0, 0, rad(45)), STAR, { glow = true })
	end
	ball(hat, 0.14, C(0.68, 1.9, 0.46), STAR, { glow = true })
	looks.Head_Frostveil = hat
end

do -- Black felt with one side of the brim turned up, violet flames and orchids.
	local hat = {}
	local BLACK, SOFT, VIOLET, LILAC, BLOOM, GOLD, RED = hex("2c2630"), hex("443b4c"), hex("5f4a9e"), hex("9d95f5"), hex("8250dc"), hex("e8bd68"), hex("d8324a")
	local tilt = C(0, 0.5, 0) * A(rad(-3), 0, rad(-7))
	disc(hat, 2.6, 0.07, tilt, BLACK)
	disc(hat, 2.44, 0.05, tilt * C(0, -0.05, 0), VIOLET)
	for index = 1, 30 do
		local angle = index / 30 * 2 * math.pi
		local lift = math.max(-math.sin(angle), 0) ^ 1.5 -- 1 at the side that is turned up
		local edge = tilt * A(0, angle, 0) * C(0, 0.02, -1.24) * A(rad(-10 + lift * 62), 0, 0) * C(0, 0, -0.26 - lift * 0.14)
		local long = 0.6 + lift * 0.3
		block(hat, 0.38 + lift * 0.05, 0.06, long, edge, BLACK)
		block(hat, 0.37 + lift * 0.05, 0.04, long, edge * C(0, -0.045, 0.01), VIOLET)
	end
	cone(hat, {
		{ 1.5, 0.64, 0, 0, 2, 0.3 }, { 1.36, 0.88, -0.02, 0.01, 3 }, { 1.18, 1.1, -0.04, 0.03, 2 }, { 1.0, 1.32, -0.07, 0.05, 0 },
		{ 0.82, 1.54, -0.08, 0.08, -4 }, { 0.64, 1.75, -0.06, 0.11, -8 }, { 0.46, 1.95, -0.02, 0.15, -14 }, { 0.3, 2.13, 0.05, 0.19, -20 }, { 0.16, 2.29, 0.12, 0.23, -26 },
	}, { BLACK })
	around(12, 0.7, 0.98, function(at, index) -- flames licking up the crown
		local tall = if index % 3 == 0 then 0.62 elseif index % 3 == 1 then 0.42 else 0.3
		block(hat, 0.15, tall, 0.06, at * C(0, tall / 2 - 0.16, 0.02 + tall * 0.13) * A(rad(-15), 0, rad(4)), LILAC)
		if index % 2 == 0 then
			ball(hat, 0.08, at * C(0.17, tall / 2, 0.06), GOLD)
		end
	end)
	disc(hat, 1.58, 0.2, tilt * C(0, 0.17, 0), hex("3d3358"))
	disc(hat, 1.61, 0.04, tilt * C(0, 0.18, 0), RED)
	for index, spot in { { 20, 0.34 }, { 48, 0.24 }, { -4, 0.22 } } do
		local flower = tilt * A(0, rad(spot[1]), 0) * C(0, 0.2, -0.84)
		for petal = 0, 4 do
			block(hat, spot[2], spot[2] * 1.15, 0.05, flower * A(0, 0, rad(petal * 72)) * C(0, spot[2] * 0.72, 0) * A(rad(16), 0, rad(45)), if petal % 2 == 0 then BLOOM else BLOOM:Lerp(LILAC, 0.35))
		end
		ball(hat, spot[2] * 0.5, flower * C(0, 0, -0.04), if index == 1 then GOLD else LILAC)
	end
	for index = 0, 1 do
		around(8, 0.1, 0, function(at)
			block(hat, 0.09, 0.03, 0.03, tilt * A(0, rad(-28 - index * 14), 0) * C(0, 0.17, -0.83) * A(rad(90), 0, 0) * at, GOLD, { shine = 0.2 })
		end)
	end
	looks.Head_NightOrchid = hat
end

do -- Headphones with ears that light up.
	local set = {}
	local BLACK, SOFT, WHITE, GOLD, GLOW = hex("231c2b"), hex("3b3147"), hex("f6f2f4"), hex("e5b765"), hex("7fd8ff")
	for index = -6, 6 do
		local along = A(0, 0, rad(-index * 14.5))
		block(set, 0.24, 0.12, 0.3, along * C(0, 0.8, 0), BLACK)
		if math.abs(index) < 5 then
			block(set, 0.22, 0.05, 0.24, along * C(0, 0.72, 0), WHITE)
		end
	end
	for _, side in { -1, 1 } do
		block(set, 0.12, 0.34, 0.24, C(side * 0.77, 0.22, 0), SOFT)
		block(set, 0.18, 0.7, 0.7, C(side * 0.66, -0.02, 0), WHITE, { shape = "Cylinder" })
		block(set, 0.2, 0.64, 0.64, C(side * 0.79, -0.02, 0), BLACK, { shape = "Cylinder" })
		block(set, 0.04, 0.5, 0.5, C(side * 0.89, -0.02, 0), GLOW, { shape = "Cylinder", glow = true })
		block(set, 0.05, 0.42, 0.42, C(side * 0.895, -0.02, 0), BLACK, { shape = "Cylinder" })
		-- A paw print on the cup.
		block(set, 0.05, 0.17, 0.17, C(side * 0.91, -0.07, 0), WHITE, { shape = "Cylinder" })
		for toe = -1, 1 do
			block(set, 0.05, 0.08, 0.08, C(side * 0.91, 0.09 - math.abs(toe) * 0.03, toe * 0.11), WHITE, { shape = "Cylinder" })
		end
		local ear = A(0, 0, rad(-side * 34)) * C(0, 0.86, 0)
		for step = 0, 4 do
			block(set, 0.52 - step * 0.1, 0.12, 0.18 - step * 0.02, ear * C(0, 0.05 + step * 0.11, 0), BLACK)
			if step < 3 then
				block(set, 0.3 - step * 0.09, 0.12, 0.03, ear * C(0, 0.06 + step * 0.11, -0.1 + step * 0.01), GLOW, { glow = true })
			end
		end
		block(set, 0.56, 0.05, 0.22, ear * C(0, 0, 0), GOLD)
	end
	looks.Head_Kitty = set
end

do -- A night train conductor's cap.
	local cap = {}
	local BLACK, SOFT, WHITE, SILVER, GLOSS = hex("22232b"), hex("363845"), hex("f1f3f7"), hex("cfd6e4"), hex("101116")
	disc(cap, 1.52, 0.3, C(0, 0.46, 0), BLACK)
	disc(cap, 1.56, 0.06, C(0, 0.4, 0), WHITE)
	disc(cap, 1.56, 0.06, C(0, 0.52, 0), WHITE)
	local top = C(0, 0.72, 0.02) * A(rad(7), 0, 0)
	disc(cap, 1.66, 0.12, top * C(0, -0.05, 0), BLACK)
	disc(cap, 1.86, 0.12, top * C(0, 0.05, 0), BLACK)
	disc(cap, 1.9, 0.05, top * C(0, 0.1, 0), SOFT)
	disc(cap, 1.76, 0.06, top * C(0, 0.14, 0), BLACK)
	for index = -4, 4 do -- the visor
		local at = A(0, rad(-index * 14), 0) * C(0, 0.3, -0.84) * A(rad(-24), 0, 0)
		block(cap, 0.26, 0.05, 0.42 - math.abs(index) * 0.035, at, GLOSS, { shine = 0.25 })
		block(cap, 0.24, 0.07, 0.04, at * C(0, 0, -0.2 + math.abs(index) * 0.018), SILVER, { shine = 0.2 })
	end
	-- The badge: a crescent moon between two small wings.
	plate(cap, 0.3, 0.06, C(0, 0.72, -0.86), SILVER, { shine = 0.25 })
	plate(cap, 0.22, 0.07, C(0.05, 0.75, -0.87), BLACK)
	for _, side in { -1, 1 } do
		for step = 0, 2 do
			block(cap, 0.2 - step * 0.04, 0.04, 0.05, C(side * (0.24 - step * 0.01), 0.78 - step * 0.06, -0.84) * A(0, rad(side * 14), rad(side * 12)), SILVER, { shine = 0.25 })
		end
		ball(cap, 0.09, A(0, rad(-side * 68), 0) * C(0, 0.4, -0.8), SILVER)
	end
	looks.Head_NightLine = cap
end

-- Shared pieces for the garden party hats. Turning by a positive angle goes towards the wearer's left.
local CREAM, WHITE, LIME, FERN, PLUM, PLUM_LIGHT, YOLK = hex("fbf5e4"), hex("ffffff"), hex("bfdc8a"), hex("8fb75e"), hex("55283a"), hex("7d4a5c"), hex("f3d36b")

-- A rounded cap made of flat rings, from its base upwards. across is its width at the base.
local function dome(list, at, across, tall, rings, color)
	for index = 1, rings do
		local share = (index - 1) / rings
		disc(list, across * math.sqrt(1 - share * share * 0.94), tall / rings + 0.03, at * C(0, (index - 0.5) * tall / rings, 0), color)
	end
end

-- Two loops, two tails and a knot, facing the front.
local function bow(list, at, size, color, knot)
	for _, side in { -1, 1 } do
		block(list, 0.5 * size, 0.34 * size, 0.14 * size, at * C(side * 0.29 * size, 0.03 * size, 0) * A(0, rad(side * 14), rad(side * 12)), color)
		block(list, 0.2 * size, 0.44 * size, 0.1 * size, at * C(side * 0.5 * size, 0.07 * size, -0.02) * A(0, rad(side * 14), rad(side * 12)), color)
		block(list, 0.16 * size, 0.42 * size, 0.06 * size, at * C(side * 0.15 * size, -0.28 * size, 0.02) * A(0, 0, rad(side * 24)), color)
	end
	block(list, 0.18 * size, 0.22 * size, 0.2 * size, at * C(0, 0, -0.03 * size), knot)
end

-- Five round petals and a heart, facing the front.
local function blossom(list, at, size, petals, heart)
	for index = 1, 5 do
		plate(list, 0.42 * size, 0.07, at * A(0, 0, rad(index * 72)) * C(0, 0.29 * size, 0), petals)
	end
	plate(list, 0.28 * size, 0.1, at * C(0, 0, -0.03), heart)
end

local function leaf(list, at, size, color)
	block(list, 0.34 * size, 0.34 * size, 0.06, at * A(0, 0, rad(45)), color)
	block(list, 0.03, 0.42 * size, 0.07, at, color:Lerp(PLUM, 0.25))
end

do -- A puffy cap with a green frill, and a posy at one side.
	local cap = {}
	disc(cap, 1.62, 0.16, C(0, 0.4, 0), CREAM)
	disc(cap, 1.84, 0.16, C(0, 0.54, 0.02), CREAM)
	dome(cap, C(0, 0.6, 0.04), 1.96, 0.72, 6, CREAM)
	around(20, 0.84, 0.4, function(at, index)
		block(cap, 0.3, 0.2, 0.12, at * A(rad(if index % 2 == 0 then 28 else 8), 0, rad(if index % 2 == 0 then 8 else -8)), if index % 2 == 0 then LIME else CREAM)
	end)
	local posy = A(0, rad(42), 0) * C(0, 0.6, -0.98)
	leaf(cap, posy * C(0.26, 0.16, 0.03) * A(0, 0, rad(50)), 1.1, LIME)
	leaf(cap, posy * C(-0.27, -0.14, 0.03) * A(0, 0, rad(60)), 1.1, FERN)
	leaf(cap, posy * C(-0.2, 0.2, 0.03) * A(0, 0, rad(-40)), 0.8, LIME)
	blossom(cap, posy, 0.66, WHITE, YOLK)
	blossom(cap, posy * C(0.2, -0.24, -0.02), 0.4, WHITE, YOLK)
	looks.Head_GardenCap = cap
end

do -- A cloth over the hair that falls to the neck, with a bow in front.
	local scarf = {}
	dome(scarf, C(0, 0.36, 0.04), 1.6, 0.56, 6, CREAM)
	for index = 0, 12 do -- the fall, round the back from one ear to the other
		local turn = A(0, rad(84 + index * 16), 0)
		block(scarf, 0.46, 0.74, 0.07, turn * C(0, 0.06, -0.86) * A(rad(-9), 0, 0), if index % 3 == 1 then CREAM:Lerp(LIME, 0.12) else CREAM)
		block(scarf, 0.47, 0.12, 0.08, turn * C(0, -0.32, -0.92) * A(rad(-9), 0, 0), LIME)
	end
	for index = -5, 5 do -- the hem over the forehead
		block(scarf, 0.27, 0.1, 0.07, A(0, rad(index * 15), 0) * C(0, 0.4, -0.81), LIME)
	end
	bow(scarf, C(0, 0.68, -0.8) * A(rad(14), 0, 0), 1, LIME, FERN)
	looks.Head_RibbonScarf = scarf
end

do -- Two cloths sewn together, with cat ears, and a star on a string.
	local scarf = {}
	local rings = 6
	for ring = 1, rings do
		local share = (ring - 1) / rings
		local radius, count = 0.8 * math.sqrt(1 - share * share * 0.94), 14 - ring
		around(count, radius * 0.74, 0.36 + (ring - 0.5) * 0.1, function(at)
			block(scarf, radius * 2 * math.pi / count + 0.05, 0.13, radius * 0.52, at, if at.X < 0 then LIME else CREAM)
		end)
	end
	for _, side in { -1, 1 } do
		block(scarf, 0.36, 0.1, 0.6, C(side * 0.18, 0.95, 0), if side < 0 then LIME else CREAM)
		local ear = C(side * 0.78, 0.74, 0) * A(0, 0, rad(-side * 58))
		for step = 0, 4 do
			block(scarf, 0.74 - step * 0.15, 0.14, 0.34 - step * 0.05, ear * C(0, step * 0.125, 0), if side < 0 then LIME else CREAM)
		end
		block(scarf, 0.3, 0.3, 0.04, ear * C(0, 0.12, -0.16) * A(0, 0, rad(45)), if side < 0 then FERN else hex("f4d9cf"))
		for tail = -1, 1, 2 do -- the ties
			block(scarf, 0.05, 0.4, 0.05, C(side * 0.86, 0.02, 0.1) * A(rad(tail * 26), 0, rad(side * 24)), PLUM)
		end
		ball(scarf, 0.12, C(side * 0.8, 0.2, 0.1), PLUM)
	end
	for index = -6, 6 do
		block(scarf, 0.24, 0.09, 0.06, A(0, rad(index * 14), 0) * C(0, 0.35, -0.83), PLUM)
	end
	for _, side in { -1, 1 } do -- a stitched heart
		block(scarf, 0.08, 0.15, 0.04, A(0, rad(-22), 0) * C(side * 0.028, 0.62, -0.79) * A(0, 0, rad(-side * 45)), PLUM_LIGHT)
	end
	blossom(scarf, A(0, rad(24), 0) * C(0, 0.64, -0.8), 0.32, WHITE, YOLK)
	local string = C(-1.2, 0.98, 0)
	block(scarf, 0.025, 0.66, 0.025, string * C(0, -0.33, 0), PLUM)
	bow(scarf, string * C(0, -0.36, 0), 0.24, PLUM, PLUM)
	for turn = 0, 1 do
		block(scarf, 0.2, 0.2, 0.06, string * C(0, -0.74, 0) * A(0, 0, rad(turn * 45)), YOLK, { glow = true })
	end
	looks.Head_PatchKitty = scarf
end

-- An ear that hangs down: a row of blocks that follows points of { x, y, width, depth }.
local function flop(list, side, points, color, tip)
	for index = 1, #points - 1 do
		local a, b = points[index], points[index + 1]
		local dx, dy = b[1] - a[1], b[2] - a[2]
		local at = C(side * (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, 0.02) * A(0, 0, rad(side * math.deg(math.atan2(dx, -dy))))
		block(list, a[3], math.sqrt(dx * dx + dy * dy) + 0.12, a[4], at, if index >= #points - 1 then tip else color)
	end
end

do -- A plush pup that has dozed off on someone's head, with a sprout growing out of it.
	local pup = {}
	disc(pup, 1.72, 0.2, C(0, 0.42, 0), WHITE)
	disc(pup, 1.8, 0.2, C(0, 0.58, 0), WHITE)
	dome(pup, C(0, 0.66, 0), 1.78, 0.56, 6, WHITE)
	for _, side in { -1, 1 } do
		flop(pup, side, { { 0.62, 1.02, 0.36, 0.3 }, { 0.98, 0.84, 0.44, 0.32 }, { 1.2, 0.46, 0.46, 0.32 }, { 1.26, 0.1, 0.36, 0.28 }, { 1.24, -0.04, 0.3, 0.24 } }, WHITE, LIME)
		local eye = A(0, rad(side * 20), 0) * C(0, 0.72, -0.9)
		for _, half in { -1, 1 } do -- closed, and content
			block(pup, 0.12, 0.045, 0.04, eye * C(half * 0.05, 0, 0) * A(0, 0, rad(-half * 28)), PLUM)
		end
		plate(pup, 0.2, 0.04, A(0, rad(side * 34), 0) * C(0, 0.58, -0.9), hex("f7c6c0"))
		block(pup, 0.1, 0.035, 0.04, C(side * 0.045, 0.56, -0.92) * A(0, 0, rad(side * 24)), PLUM)
		leaf(pup, C(side * 0.15, 1.42, 0) * A(rad(-20), 0, rad(-side * 58)), 0.8, if side == 1 then LIME else FERN)
	end
	plate(pup, 0.11, 0.06, C(0, 0.63, -0.92), PLUM)
	block(pup, 0.05, 0.24, 0.05, C(0, 1.28, 0), FERN)
	looks.Head_SleepyPup = pup
end

do -- Long ears that hang to the shoulders, on a soft band with daisies.
	local ears = {}
	for index = -6, 6 do
		local along = A(0, 0, rad(-index * 14)) * C(0, 0.78, 0)
		block(ears, 0.27, 0.2, 0.46, along, CREAM)
		block(ears, 0.24, 0.09, 0.1, along * C(0, -0.04, -0.24), PLUM)
	end
	for _, side in { -1, 1 } do
		flop(ears, side, { { 0.42, 0.92, 0.38, 0.32 }, { 0.92, 0.72, 0.46, 0.34 }, { 1.2, 0.24, 0.52, 0.34 }, { 1.42, -0.32, 0.54, 0.32 }, { 1.58, -0.8, 0.42, 0.28 }, { 1.62, -0.92, 0.3, 0.24 } }, CREAM, CREAM)
		block(ears, 0.24, 1, 0.04, C(side * 1.32, -0.12, -0.15) * A(0, 0, rad(side * 20)), hex("f8d8d2"))
	end
	blossom(ears, C(-0.52, 0.72, -0.34) * A(0, rad(24), 0), 0.72, WHITE, LIME)
	blossom(ears, C(-0.76, 0.3, -0.36) * A(0, rad(34), 0), 0.56, WHITE, YOLK)
	leaf(ears, C(-0.86, 0.62, -0.26) * A(0, rad(34), rad(-50)), 0.8, FERN)
	looks.Head_DaisyLop = ears
end

do -- A wide brim, striped like a melon and turned up in front, under a dark crown.
	local hat = {}
	local tilt = C(0, 0.6, 0.12) * A(rad(20), 0, rad(6))
	disc(hat, 2.7, 0.08, tilt, LIME)
	around(24, 1.38, 0.03, function(at, index)
		block(hat, 0.38, 0.09, 0.3, tilt * at * A(rad(-12), 0, 0), if index % 2 == 0 then LIME else FERN)
	end)
	around(12, 0.86, 0, function(at)
		block(hat, 0.09, 0.1, 0.92, tilt * at, FERN)
	end)
	for index, across in { 1.42, 1.38, 1.34, 1.32 } do
		disc(hat, across, 0.18, tilt * C(0, -0.02 + index * 0.16, 0.06), PLUM)
	end
	disc(hat, 1.46, 0.13, tilt * C(0, 0.15, 0.06), LIME)
	bow(hat, tilt * A(0, rad(48), 0) * C(0, 0.2, -0.7), 0.6, CREAM, YOLK)
	looks.Head_MelonStripe = hat
end

do -- A little topper worn at an angle, with lace, a rosette and a ribbon.
	local hat = {}
	local tilt = C(-0.34, 0.76, -0.2) * A(rad(12), 0, rad(24))
	disc(hat, 1.36, 0.07, tilt, LIME)
	disc(hat, 1.44, 0.05, tilt * C(0, 0.02, 0), FERN)
	for index, across in { 0.72, 0.75, 0.79, 0.84, 0.9 } do
		disc(hat, across, 0.17, tilt * C(0, 0.02 + index * 0.145, 0), LIME)
	end
	disc(hat, 0.93, 0.07, tilt * C(0, 0.84, 0), PLUM)
	disc(hat, 0.8, 0.1, tilt * C(0, 0.12, 0), PLUM)
	around(14, 0.42, 0.2, function(at)
		ball(hat, 0.13, tilt * at, WHITE)
	end)
	leaf(hat, tilt * C(0, 0.5, -0.43), 0.62, FERN)
	local rosette = tilt * A(0, rad(50), 0) * C(0, 0.12, -0.56)
	for index = 1, 8 do
		block(hat, 0.17, 0.15, 0.06, rosette * A(0, 0, rad(index * 45)) * C(0, 0.15, 0), if index % 2 == 0 then PLUM_LIGHT else hex("e9c4c6"))
	end
	plate(hat, 0.2, 0.1, rosette * C(0, 0, -0.03), PLUM)
	for index = -1, 1 do
		block(hat, 0.16, 0.5, 0.05, rosette * C(index * 0.13, -0.36, 0.02) * A(0, 0, rad(-24 + index * 16)), WHITE)
		block(hat, 0.17, 0.06, 0.055, rosette * C(index * 0.16, -0.58, 0.02) * A(0, 0, rad(-24 + index * 16)), PLUM_LIGHT)
	end
	looks.Head_TeaParty = hat
end

-- A soft flat beret.
local function beret(list, tilt, color, band)
	disc(list, 1.24, 0.14, tilt * C(0, -0.08, 0), band)
	for index, across in { 1.56, 1.78, 1.82, 1.68, 1.36, 0.86 } do
		disc(list, across, 0.1, tilt * C(0, -0.04 + index * 0.075, 0), color)
	end
end

do -- A dark beret pulled to one side, with a checked bow.
	local hat = {}
	local tilt = C(-0.16, 0.54, -0.02) * A(rad(8), 0, rad(18))
	beret(hat, tilt, PLUM, PLUM_LIGHT)
	block(hat, 0.08, 0.2, 0.08, tilt * C(0.02, 0.52, 0) * A(0, 0, rad(-14)), PLUM_LIGHT)
	local at = tilt * A(0, rad(44), 0) * C(0, 0.04, -0.92)
	bow(hat, at, 0.8, LIME, YOLK)
	for _, side in { -1, 1 } do
		for line = 0, 1 do
			block(hat, 0.04, 0.32, 0.03, at * C(side * (0.17 + line * 0.13), 0.03 + line * 0.02, -0.075) * A(0, rad(side * 14), rad(side * 12)), FERN)
		end
	end
	looks.Head_PlumBeret = hat
end

do -- A spring green beret with three pompoms, two of them on a string.
	local hat = {}
	local tilt = C(0.14, 0.53, 0.12) * A(rad(-8), 0, rad(-16))
	beret(hat, tilt, LIME, FERN)
	ball(hat, 0.36, tilt * C(0, 0.6, 0), WHITE)
	local string = C(0.94, 0.4, -0.12)
	block(hat, 0.035, 0.66, 0.035, string * C(0, -0.33, 0), PLUM)
	ball(hat, 0.28, string * C(0, -0.72, 0), PLUM_LIGHT)
	block(hat, 0.035, 0.42, 0.035, string * C(0.06, -0.95, -0.04) * A(0, 0, rad(14)), PLUM)
	ball(hat, 0.24, string * C(0.12, -1.2, -0.04), WHITE)
	leaf(hat, tilt * A(0, rad(-30), 0) * C(0, 0.1, -0.93), 0.6, FERN)
	looks.Head_PompomBeret = hat
end

-- The pair for the seaside.
local SLATE, SLATE_DARK, SAND, SAND_DARK = hex("6d8aa0"), hex("48606f"), hex("f0d9a0"), hex("d6b56c")

do -- A tall hat that widens towards the top.
	local hat = {}
	local tilt = C(0, 0.46, 0) * A(rad(4), 0, rad(-5))
	disc(hat, 2.3, 0.08, tilt, SLATE)
	around(20, 1.18, 0.05, function(at, _, angle)
		block(hat, 0.42, 0.07, 0.24, tilt * at * A(rad(8 + 16 * math.sin(angle) ^ 2), 0, 0), SLATE)
	end)
	for index, across in { 1.4, 1.4, 1.42, 1.46, 1.52, 1.58 } do
		disc(hat, across, 0.22, tilt * C(0, index * 0.2 - 0.06, 0), SLATE)
	end
	disc(hat, 1.44, 0.06, tilt * C(0, 1.23, 0), SLATE_DARK)
	disc(hat, 1.49, 0.26, tilt * C(0, 0.2, 0), SLATE_DARK)
	disc(hat, 1.52, 0.04, tilt * C(0, 0.35, 0), SAND)
	local pin = tilt * A(0, rad(30), 0) * C(0, 0.22, -0.78)
	plate(hat, 0.3, 0.06, pin, SAND_DARK, { shine = 0.2 })
	for spoke = 0, 1 do
		block(hat, 0.4, 0.05, 0.05, pin * C(0, 0, -0.03) * A(0, 0, rad(45 + spoke * 90)), SAND, { shine = 0.2 })
	end
	looks.Head_HarborTop = hat
end

do -- A wide sun hat, blue above and the colour of sand below.
	local hat = {}
	local tilt = C(0, 0.52, 0.06) * A(rad(13), 0, rad(4))
	disc(hat, 3, 0.06, tilt * C(0, 0.03, 0), SLATE)
	disc(hat, 2.94, 0.06, tilt * C(0, -0.03, 0), SAND)
	around(26, 1.6, 0, function(at, index)
		local wave = A(rad(-8 + 7 * math.sin(index * 1.45)), 0, 0)
		block(hat, 0.42, 0.06, 0.38, tilt * at * wave * C(0, 0.03, 0), SLATE)
		block(hat, 0.41, 0.05, 0.36, tilt * at * wave * C(0, -0.03, 0), SAND)
	end)
	disc(hat, 1.54, 0.16, tilt * C(0, 0.12, 0), SAND_DARK)
	dome(hat, tilt * C(0, 0.12, 0), 1.48, 0.66, 5, SLATE)
	disc(hat, 1.53, 0.05, tilt * C(0, 0.24, 0), SAND)
	bow(hat, tilt * A(0, rad(130), 0) * C(0, 0.14, -0.82), 0.9, SAND, SAND_DARK)
	plate(hat, 0.24, 0.06, tilt * A(0, rad(38), 0) * C(0, 0.16, -0.79), WHITE)
	for ray = -2, 2 do -- a scallop shell
		block(hat, 0.07, 0.3, 0.06, tilt * A(0, rad(38), 0) * C(0, 0.14, -0.81) * A(0, 0, rad(ray * 24)) * C(0, 0.13, 0), if ray % 2 == 0 then WHITE else hex("f8d8d2"))
	end
	looks.Head_SeasideSun = hat
end

-- Faces ---------------------------------------------------------------------------------------------------

local function rounds(metal, glass, sheen)
	local pair = {}
	for _, side in { -1, 1 } do
		local eye = C(side * 0.29, 0.08, -0.68) * A(0, rad(-side * 7), 0)
		plate(pair, 0.5, 0.03, eye, glass, { glass = 0.08, shine = 0.3 })
		block(pair, 0.3, 0.05, 0.01, eye * C(-0.02, 0.07, -0.02) * A(0, 0, rad(38)), sheen, { glass = 0.35 })
		block(pair, 0.18, 0.03, 0.01, eye * C(0.05, 0.0, -0.02) * A(0, 0, rad(38)), sheen, { glass = 0.35 })
		for index = 1, 16 do
			block(pair, 0.11, 0.04, 0.06, eye * A(0, 0, index / 16 * 2 * math.pi) * C(0, 0.25, 0), metal, { shine = 0.2 })
		end
		block(pair, 0.14, 0.04, 0.04, C(side * 0.58, 0.14, -0.62) * A(0, rad(-side * 35), 0), metal, { shine = 0.2 })
		block(pair, 0.04, 0.04, 0.66, C(side * 0.64, 0.14, -0.27), metal, { shine = 0.2 })
		block(pair, 0.05, 0.07, 0.2, C(side * 0.64, 0.1, 0.12) * A(rad(24), 0, 0), hex("1b1c22"))
	end
	block(pair, 0.14, 0.04, 0.04, C(0, 0.14, -0.71), metal, { shine = 0.2 })
	return pair
end
looks.Face_BlueRounds = rounds(hex("d9dee8"), hex("2f3ec2"), hex("9a7bff"))
looks.Face_BlackRounds = rounds(hex("15161b"), hex("1d2030"), hex("6f7a96"))

do -- A silk blindfold, tied at the back.
	local wrap = {}
	local BLACK, FOLD, TRIM = hex("17161c"), hex("2b2934"), hex("6a4bd0")
	disc(wrap, 1.36, 0.42, C(0, 0.14, 0), BLACK)
	disc(wrap, 1.38, 0.035, C(0, 0.34, 0), TRIM)
	disc(wrap, 1.38, 0.035, C(0, -0.06, 0), TRIM)
	for _, side in { -1, 1 } do
		for index, fold in { { 22, 0.23, 0.44, 8 }, { 26, 0.05, 0.4, -7 }, { 60, 0.17, 0.4, 5 } } do
			block(wrap, fold[3], 0.035, 0.03, A(0, rad(side * fold[1]), 0) * C(0, fold[2], -0.68) * A(0, 0, rad(-side * fold[4])), FOLD, { shine = if index == 1 then 0.1 else 0 })
		end
		-- The loose ends.
		block(wrap, 0.17, 0.62, 0.05, C(side * 0.14, -0.2, 0.78) * A(rad(-14), 0, rad(side * 16)), BLACK)
		block(wrap, 0.17, 0.06, 0.055, C(side * 0.22, -0.47, 0.85) * A(rad(-14), 0, rad(side * 16)), TRIM)
	end
	block(wrap, 0.2, 0.2, 0.16, C(0, 0.12, 0.7) * A(0, 0, rad(45)), FOLD)
	looks.Face_Unseeing = wrap
end

do -- Sharp red glasses with two points on each side.
	local shades = {}
	local WHITE, RED, DEEP = hex("fbf4f2"), hex("e8412f"), hex("8f1a1c")
	for _, side in { -1, 1 } do
		local lens = C(side * 0.35, 0.1, -0.69) * A(0, rad(-side * 9), rad(side * 20))
		block(shades, 0.56, 0.24, 0.03, lens, RED, { glass = 0.2, shine = 0.15 })
		block(shades, 0.18, 0.18, 0.04, lens * C(-side * 0.06, -0.1, 0.002) * A(0, 0, rad(45)), RED, { glass = 0.2 })
		block(shades, 0.12, 0.05, 0.01, lens * C(side * 0.1, 0.06, -0.02) * A(0, 0, rad(40)), WHITE, { glass = 0.4 })
		block(shades, 0.72, 0.06, 0.06, lens * C(side * 0.05, 0.14, 0), WHITE)
		block(shades, 0.32, 0.055, 0.06, lens * C(-side * 0.16, -0.17, 0) * A(0, 0, rad(-side * 20)), WHITE)
		block(shades, 0.42, 0.055, 0.06, lens * C(side * 0.13, -0.14, 0) * A(0, 0, rad(side * 20)), WHITE)
		-- The points sweep up and back past the temples.
		for index, point in { { 0.62, 27, 0.17 }, { 0.42, 4, 0.02 } } do
			local tip = C(side * 0.62, point[3] + 0.05, -0.62) * A(0, rad(-side * 32), rad(side * point[2])) * C(side * point[1] / 2, 0, 0)
			block(shades, point[1], 0.13 - index * 0.015, 0.05, tip, if index == 1 then WHITE else DEEP)
			block(shades, point[1] * 0.45, 0.07, 0.045, tip * C(side * point[1] * 0.62, 0.02, 0), if index == 1 then WHITE else DEEP)
		end
		block(shades, 0.05, 0.06, 0.6, C(side * 0.65, 0.16, -0.28), WHITE)
	end
	block(shades, 0.14, 0.1, 0.07, C(0, 0.05, -0.72), WHITE)
	looks.Face_Rebel = shades
end

-- Hands ---------------------------------------------------------------------------------------------------

do -- Brown sugar milk tea. The bottom of the cup is a little below the hand.
	local tea = {}
	local TEA, SYRUP, PEARL, LID, STRAW, LABEL = hex("dcab7c"), hex("a9683d"), hex("241712"), hex("f7f1ec"), hex("3f8f86"), hex("ff9fb2")
	for index = 0, 5 do
		disc(tea, 0.56 + index * 0.035, 0.15, C(0, index * 0.14, 0), if index == 0 then SYRUP else TEA:Lerp(LID, index * 0.07))
	end
	around(9, 0.255, 0, function(at, index)
		ball(tea, 0.13, at * C(0, if index % 2 == 0 then 0.09 else -0.02, 0), PEARL)
		if index % 2 == 0 then
			ball(tea, 0.11, at * C(0.05, 0.2, -0.015), PEARL)
		end
		if index % 3 == 0 then -- syrup running down the inside
			block(tea, 0.06, 0.4, 0.03, at * C(0, 0.42, -0.06) * A(rad(-6), 0, rad(8)), SYRUP)
		end
	end)
	disc(tea, 0.8, 0.94, C(0, 0.37, 0), Color3.new(1, 1, 1), { glass = 0.82 })
	disc(tea, 0.86, 0.07, C(0, 0.84, 0), LID)
	disc(tea, 0.76, 0.05, C(0, 0.9, 0), LID)
	block(tea, 0.62, 0.13, 0.13, C(0.09, 1.14, 0) * A(0, 0, rad(-14)) * UPRIGHT, STRAW, { shape = "Cylinder" })
	plate(tea, 0.3, 0.04, C(0, 0.46, -0.4), LABEL) -- a heart on a round label
	for _, side in { -1, 1 } do
		block(tea, 0.08, 0.14, 0.02, C(side * 0.028, 0.45, -0.425) * A(0, 0, rad(-side * 45)), LID)
	end
	looks.Hand_MilkTea = tea
end

-- Backs ---------------------------------------------------------------------------------------------------

-- A pair of wings, raised above the shoulders and hanging to the feet. Each side has its own colours: the bone, and the top
-- and the tip of a feather.
local function wings(left, right)
	local pair = {}
	for _, side in { -1, 1 } do
		local colors = if side == 1 then right else left
		local bone, top, tip = table.unpack(colors)
		-- Drawn flat with X outwards, then turned back a little.
		local root = C(side * 0.2, 0.35, 0.12) * A(0, rad(-side * 24), 0)
		local function flat(x, y, z, turn)
			return root * C(side * x, y, z) * A(0, 0, rad(side * turn))
		end
		local joints = { { 0, 0 }, { 0.85, 0.9 }, { 1.55, 2.15 }, { 2.2, 3.05 } }
		for index = 1, 3 do
			local a, b = joints[index], joints[index + 1]
			local dx, dy = b[1] - a[1], b[2] - a[2]
			block(pair, 0.36 - index * 0.05, math.sqrt(dx * dx + dy * dy) + 0.14, 0.2 - index * 0.03, flat((a[1] + b[1]) / 2, (a[2] + b[2]) / 2, 0, -math.deg(math.atan2(dx, dy))), bone, { wing = side })
		end
		-- A place on the arm, 0 at the back and 1 at the tip.
		local function along(share)
			local reach = share * 3
			local index = math.min(math.floor(reach) + 1, 3)
			local a, b, part = joints[index], joints[index + 1], reach - index + 1
			return a[1] + (b[1] - a[1]) * part, a[2] + (b[2] - a[2]) * part
		end
		local function feather(share, length, width, turn, depth, shade)
			local x, y = along(share)
			local at = flat(x, y, depth, turn)
			local upper, lower = top:Lerp(bone, shade), tip:Lerp(bone, shade * 0.6)
			block(pair, width, length * 0.62, 0.05, at * C(0, -length * 0.31, 0), upper, { wing = side })
			block(pair, width * 0.86, length * 0.36, 0.045, at * C(0, -length * 0.78, 0), upper:Lerp(lower, 0.7), { wing = side })
			block(pair, width * 0.6, width * 0.6, 0.04, at * C(0, -length * 0.96, 0) * A(0, 0, rad(45)), lower, { wing = side })
		end
		for index = 0, 6 do -- the long ones, fanning out from the tip
			feather(1 - index * 0.055, 5.6 - index * 0.34, 0.42, 26 - index * 4.5, 0.05 + index * 0.012, index % 2 * 0.12)
		end
		for index = 0, 6 do -- the ones behind them, shorter towards the back
			feather(0.6 - index * 0.085, 3.1 - index * 0.3, 0.42, 2 + index * 1.5, 0.1 + index % 2 * 0.02, 0.1 + index % 2 * 0.14)
		end
		for index = 0, 8 do -- and a short row over the arm
			feather(0.98 - index * 0.11, 1.35 - index * 0.06, 0.36, 24 - index * 3, -0.06 - index % 2 * 0.02, 0.22 + index % 2 * 0.12)
		end
	end
	return pair
end
do
	local white = { hex("d5d3dd"), hex("ffffff"), hex("dfe4f6") }
	looks.Back_Seraph = wings(white, white)
	looks.Back_Twilight = wings({ hex("17151c"), hex("2d2a35"), hex("d02a48") }, { hex("8f1730"), hex("d92a45"), hex("3a1420") })
end

-- Outfits -------------------------------------------------------------------------------------------------

-- An outfit covers whole body parts, so its pieces are made to measure: each entry names the body part in the newer and
-- the older kind of character, how big it usually is, where it is from the top of the chest, and what goes on it.
local BLACK, LAPEL, WHITE, TIE, STRIPE, SILVER, SHOE = hex("23242c"), hex("363844"), hex("f6f6f8"), hex("30323e"), hex("b9bfce"), hex("d5dbe8"), hex("121217")

-- A block around the body part, from one share of its height to another (0 is the bottom), and a little wider.
local function sleeve(list, size, from, to, more, color)
	block(list, size.X + more, size.Y * (to - from) + 0.02, size.Z + more, C(0, size.Y * ((from + to) / 2 - 0.5), 0), color)
end

local function arm(isLower, isWhole)
	return function(size)
		local list = {}
		if isWhole then -- the older kind: one block down to the hand
			sleeve(list, size, 0.26, 1, 0.1, BLACK)
			sleeve(list, size, 0.29, 0.33, 0.14, WHITE)
			sleeve(list, size, 0.36, 0.4, 0.14, WHITE)
			sleeve(list, size, 0.2, 0.26, 0.07, WHITE)
			sleeve(list, size, 0, 0.2, 0.04, SILVER:Lerp(WHITE, 0.6))
		elseif isLower then
			sleeve(list, size, 0.16, 1, 0.12, BLACK)
			sleeve(list, size, 0.22, 0.28, 0.16, WHITE)
			sleeve(list, size, 0.34, 0.4, 0.16, WHITE)
			sleeve(list, size, 0, 0.16, 0.08, WHITE)
		else
			sleeve(list, size, 0, 1, 0.12, BLACK)
		end
		return list
	end
end

local function chest(size)
	local list = {}
	local w, h, front = size.X, size.Y, -size.Z / 2 - 0.07
	sleeve(list, size, 0, 1, 0.12, BLACK)
	-- The shirt shows between the lapels, wide at the neck and narrow at the button.
	for step = 0, 4 do
		block(list, w * (0.46 - step * 0.08), h * 0.13, 0.03, C(0, h * (0.43 - step * 0.125), front), WHITE)
	end
	for _, side in { -1, 1 } do
		block(list, w * 0.15, h * 0.68, 0.05, C(side * w * 0.21, h * 0.17, front - 0.01) * A(0, 0, rad(-side * 17)), LAPEL)
		block(list, w * 0.15, w * 0.15, 0.055, C(side * w * 0.27, h * 0.25, front - 0.01) * A(0, 0, rad(45)), LAPEL)
		block(list, w * 0.13, h * 0.09, 0.06, C(side * w * 0.09, h * 0.46, front - 0.02) * A(0, 0, rad(side * 28)), WHITE) -- the collar
	end
	block(list, w * 0.1, h * 0.09, 0.07, C(0, h * 0.42, front - 0.04), TIE) -- the knot
	block(list, w * 0.12, h * 0.56, 0.04, C(0, h * 0.1, front - 0.035), TIE)
	block(list, w * 0.085, w * 0.085, 0.04, C(0, -h * 0.18, front - 0.035) * A(0, 0, rad(45)), TIE)
	for step = 0, 3 do
		block(list, w * 0.125, h * 0.03, 0.02, C(0, h * (0.32 - step * 0.13), front - 0.05) * A(0, 0, rad(18)), STRIPE)
	end
	for step = 0, 1 do
		plate(list, 0.1, 0.04, C(w * 0.03, -h * (0.27 + step * 0.13), front - 0.01), SILVER, { shine = 0.2 })
	end
	block(list, w * 0.17, h * 0.05, 0.04, C(w * 0.3, h * 0.05, front - 0.01) * A(0, 0, rad(6)), WHITE) -- the folded cloth in the pocket
	return list
end

local function hips(size)
	local list = {}
	sleeve(list, size, 0, 1, 0.1, BLACK)
	sleeve(list, size, 0.5, 0.95, 0.14, SHOE)
	block(list, 0.3, size.Y * 0.5, 0.05, C(0, size.Y * 0.22, -size.Z / 2 - 0.08), SILVER, { shine = 0.25 })
	block(list, 0.16, size.Y * 0.24, 0.06, C(0, size.Y * 0.22, -size.Z / 2 - 0.085), SHOE)
	return list
end

local function plain(color, more, from)
	return function(size)
		local list = {}
		sleeve(list, size, from or 0, 1, more, color)
		return list
	end
end

local function wholeLeg(size)
	local list = {}
	sleeve(list, size, 0.14, 1, 0.08, BLACK)
	sleeve(list, size, 0, 0.14, 0.12, SHOE)
	return list
end

local GLOVE = SILVER:Lerp(WHITE, 0.6)
AccessoryLooks.Outfits = {
	Outfit_NightLine = {
		{ "UpperTorso", V(2, 1.6, 1), V(0, -0.8, 0), chest },
		{ "LowerTorso", V(2, 0.4, 1), V(0, -1.8, 0), hips },
		{ "Torso", nil, nil, chest },
	},
}
for _, side in { { "Left", -1 }, { "Right", 1 } } do
	for _, entry in {
		{ "UpperArm", V(1, 1.17, 1), V(1.5, -0.5, 0), arm(false) }, { "LowerArm", V(1, 1.05, 1), V(1.5, -1.35, 0), arm(true) }, { "Hand", V(1, 0.3, 1), V(1.5, -1.95, 0), plain(GLOVE, 0.05) },
		{ "UpperLeg", V(1, 1.2, 1), V(0.5, -2.45, 0), plain(BLACK, 0.08) }, { "LowerLeg", V(1, 1.2, 1), V(0.5, -3.3, 0), plain(BLACK, 0.09) }, { "Foot", V(1, 0.3, 1), V(0.5, -4.0, 0), plain(SHOE, 0.1) },
		{ " Arm", nil, nil, arm(false, true) }, { " Leg", nil, nil, wholeLeg },
	} do
		table.insert(AccessoryLooks.Outfits.Outfit_NightLine, { side[1] .. entry[1], entry[2], entry[3] and entry[3] * V(side[2], 1, 1), entry[4] })
	end
end

return AccessoryLooks
