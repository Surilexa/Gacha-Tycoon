-- What each outfit piece looks like, built from smooth blocks, cylinders and balls. OutfitModels puts them on
-- characters. They are measured from a spot on the body (see PLACES there) and face -Z.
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

-- A flat triangle between three points, made of two wedges.
local function triangle(list, a, b, c, thick, color, extra)
	local ab, ac, bc = b - a, c - a, c - b
	-- The longest side has to be the one from b to c.
	if ab.Magnitude > ac.Magnitude and ab.Magnitude > bc.Magnitude then
		a, c = c, a
	elseif ac.Magnitude > bc.Magnitude then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up, back = bc:Cross(right).Unit, bc.Unit
	for index, side in { ab, ac } do
		local flip = if index == 1 then 1 else -1
		local more = table.clone(extra or {})
		more.shape = "Wedge"
		block(list, thick, math.abs(ab:Dot(up)), math.abs(side:Dot(back)), CFrame.fromMatrix(a + side / 2, right * flip, up, back * flip), color, more)
	end
end

-- A flat diamond that starts at at and points up from there, widest at a share of its length. Its lower and upper part can
-- have their own colours.
local function kite(list, at, long, wide, share, thick, low, high, extra)
	local left, right = at * V(-wide / 2, long * share, 0), at * V(wide / 2, long * share, 0)
	triangle(list, left, right, at * V(0, 0, 0), thick, low, extra)
	triangle(list, left, right, at * V(0, long, 0), thick, high or low, extra)
end

-- A straight bar between two points.
local function bar(list, from, to, wide, deep, color, extra)
	block(list, wide, deep, (to - from).Magnitude + wide * 0.4, CFrame.lookAt(from:Lerp(to, 0.5), to, if math.abs((to - from).Unit.Z) > 0.9 then V(0, 1, 0) else V(0, 0, 1)), color, extra)
end

-- count places on a flat circle, each facing outwards.
local function around(count, radius, height, place)
	for index = 1, count do
		local angle = index / count * 2 * math.pi
		place(C(0, height, 0) * A(0, angle, 0) * C(0, 0, -radius), index, angle)
	end
end

-- Heads ---------------------------------------------------------------------------------------------------
-- They fit a head without hair: 1.2 studs in each direction, with eyes that reach up to 0.25 above its middle. OutfitModels makes them
-- bigger over a hairstyle.

-- Makes a finished hat this much bigger and moves it up and back.
local function settle(list, scale, up, back)
	for _, piece in list do
		piece.size *= scale
		piece.at = C(V(piece.at.X, piece.at.Y, piece.at.Z) * scale + V(0, up, back or 0)) * piece.at.Rotation
	end
	return list
end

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
	looks.Head_AlleyCat = settle(hat, 0.92, 0.15)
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
	looks.Head_Frostveil = settle(hat, 0.94, 0.16)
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
	looks.Head_NightOrchid = settle(hat, 0.94, 0.18)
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
	looks.Head_Kitty = settle(set, 0.9, 0)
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
	looks.Head_NightLine = settle(cap, 0.94, 0.13)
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
	looks.Head_GardenCap = settle(cap, 0.86, 0.12)
end

do -- A cloth over the top of the hair, with a bow in front.
	local scarf = {}
	dome(scarf, C(0, 0.36, 0.04), 1.6, 0.56, 6, CREAM)
	for index = 0, 23 do -- the hem all around
		block(scarf, 0.24, 0.12, 0.07, A(0, rad(index * 15), 0) * C(0, 0.41, -0.81), if index % 2 == 0 then LIME else FERN)
	end
	bow(scarf, C(0, 0.68, -0.8) * A(rad(14), 0, 0), 1, LIME, FERN)
	looks.Head_RibbonScarf = settle(scarf, 0.9, 0.02)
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
	looks.Head_PatchKitty = settle(scarf, 0.92, 0.05)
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
	looks.Head_SleepyPup = settle(pup, 0.88, 0.13)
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
	looks.Head_DaisyLop = settle(ears, 0.84, 0)
end

do -- A wide brim, striped like a melon and turned up in front, under a dark crown.
	local hat = {}
	local tilt = C(0, 0.4, 0.04) * A(rad(7), 0, rad(4))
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
	local tilt = C(-0.2, 0.6, -0.06) * A(rad(5), 0, rad(13))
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
	local tilt = C(0, 0.4, 0.04) * A(rad(7), 0, rad(3))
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

do -- Horns that curl up and in, pink at the root and lilac at the tip. A satin bow is tied to the left one.
	local horns = {}
	local PINK, LILAC, SATIN, KNOT = hex("ff8ec2"), hex("c3a4f0"), hex("ff9fcb"), hex("e2699f")
	for _, side in { -1, 1 } do
		local at = C(side * 0.42, 0.5, -0.08) * A(0, 0, rad(-side * 52))
		for step = 0, 8 do
			local share = step / 8
			disc(horns, 0.36 - share * 0.27, 0.19, at, PINK:Lerp(LILAC, share), { shine = 0.06 })
			if step % 2 == 0 and step < 7 then
				disc(horns, 0.39 - share * 0.27, 0.04, at * C(0, 0.08, 0), PINK:Lerp(LILAC, share):Lerp(Color3.new(1, 1, 1), 0.35))
			end
			at = at * C(0, 0.08, 0) * A(rad(-3), 0, rad(side * (6 + step * 2.6))) * C(0, 0.08, 0)
		end
		ball(horns, 0.1, at * C(0, -0.05, 0), LILAC)
	end
	local tie = C(-0.6, 0.42, -0.36) * A(0, rad(48), rad(-8))
	bow(horns, tie, 0.7, SATIN, KNOT)
	for _, side in { -1, 1 } do
		block(horns, 0.1, 0.62, 0.03, tie * C(side * 0.12, -0.5, 0.02) * A(0, 0, rad(side * 9)), SATIN)
	end
	looks.Head_SugarImp = horns
end

do -- A big satin bow at the back of the head, with long loose ends.
	local tie = {}
	local SATIN, FOLD, KNOT = hex("ff9fcb"), hex("f5c1dc"), hex("e2699f")
	local at = C(0, 0.4, 0.62) * A(0, rad(180), 0)
	bow(tie, at, 1.8, SATIN, KNOT)
	bow(tie, at * C(0, 0.02, -0.12), 1.15, FOLD, KNOT)
	for _, side in { -1, 1 } do
		for step = 0, 4 do -- the ends sway outwards on their way down
			block(tie, 0.24, 0.32, 0.05, at * C(side * (0.22 + step * 0.1 + math.sin(step) * 0.05), -0.42 - step * 0.27, -0.03 + step * 0.02) * A(0, 0, rad(side * (24 - step * 5))), if step == 4 then FOLD else SATIN)
		end
	end
	looks.Head_SatinBow = tie
end

-- A hood that is up: rows of cloth around the head, open at the front, with a soft edge around the face.
local function hood(list, cloth, edge)
	-- Height, how far out, how tall and how much it leans in. The lower four are open in front.
	for index, row in { { -0.56, 0.78, 0.34, -10 }, { -0.26, 0.83, 0.34, -3 }, { 0.06, 0.85, 0.34, 3 }, { 0.38, 0.82, 0.36, 12 }, { 0.66, 0.68, 0.4, 38 }, { 0.86, 0.4, 0.42, 66 } } do
		around(14, row[2], row[1], function(at, _, angle)
			local turn = math.deg(angle)
			if index > 4 or (turn > 48 and turn < 312) then
				block(list, row[2] * 0.47, row[3], 0.12, at * A(rad(row[4]), 0, 0), cloth)
			end
		end)
	end
	disc(list, 0.62, 0.1, C(0, 0.95, 0), cloth)
	-- The edge, as an arch from one side of the chin to the other.
	local points = { { 0.62, -0.7, -0.4 }, { 0.72, -0.35, -0.52 }, { 0.74, 0.05, -0.56 }, { 0.64, 0.42, -0.62 }, { 0.36, 0.68, -0.7 }, { 0, 0.76, -0.73 } }
	for _, side in { -1, 1 } do
		for index = 1, #points - 1 do
			local a, b = points[index], points[index + 1]
			local from, to = V(side * a[1], a[2], a[3]), V(side * b[1], b[2], b[3])
			block(list, 0.15, 0.15, (to - from).Magnitude + 0.09, CFrame.lookAt(from:Lerp(to, 0.5), to), edge)
		end
	end
	-- What is left of it lies on the shoulders.
	block(list, 1.5, 0.3, 0.5, C(0, -0.72, 0.62) * A(rad(-16), 0, 0), cloth)
end

-- Hair that shows under a hood: strands over the forehead and one down each side. Each strand is { x, width, length, colour }.
local function bangs(list, strands, sides)
	for _, strand in strands do
		block(list, strand[2], strand[3], 0.08, C(strand[1], 0.56 - strand[3] / 2, -0.66) * A(0, 0, rad(strand[1] * 16)), strand[4])
	end
	for _, side in { -1, 1 } do
		for index, color in sides do
			block(list, 0.17, 0.5, 0.12, C(side * (0.56 + index * 0.015), 0.5 - index * 0.36, -0.55) * A(0, rad(-side * 30), rad(side * 3)), color)
		end
	end
end

do -- A black hood with small bat wings on it, over dark hair with violet and pink strands.
	local cap = {}
	local BLACK, SOFT, VIOLET, PINK, HAIR, SILVER = hex("1d1924"), hex("352d42"), hex("9a5cf0"), hex("ff6fc4"), hex("2a2333"), hex("cfd2de")
	hood(cap, BLACK, SOFT)
	bangs(cap, { { -0.44, 0.18, 0.42, HAIR }, { -0.27, 0.18, 0.5, VIOLET }, { -0.09, 0.19, 0.4, HAIR }, { 0.1, 0.19, 0.46, HAIR }, { 0.28, 0.17, 0.52, PINK }, { 0.44, 0.17, 0.42, HAIR } }, { HAIR, HAIR, VIOLET })
	for _, side in { -1, 1 } do
		local root = C(side * 0.5, 0.86, 0) * A(0, rad(-side * 12), rad(-side * 16))
		local function spot(x, y)
			return root * V(side * x, y, 0)
		end
		local base, low, claw = spot(-0.1, 0), spot(0.24, -0.16), spot(0.3, 0.86)
		local tips = { spot(0.78, 0.5), spot(0.62, 0.1) }
		for _, bone in { { base, claw, 0.12 }, { claw, tips[1], 0.07 }, { spot(0.12, 0.42), tips[2], 0.06 } } do
			block(cap, bone[3], bone[3], (bone[2] - bone[1]).Magnitude + 0.05, CFrame.lookAt(bone[1]:Lerp(bone[2], 0.5), bone[2]), BLACK)
		end
		for _, skin in { { claw, tips[1], spot(0.12, 0.42) }, { tips[1], tips[2], spot(0.12, 0.42) }, { base, tips[2], spot(0.12, 0.42) }, { base, low, tips[2] } } do
			triangle(cap, skin[1], skin[2], skin[3], 0.06, VIOLET)
		end
	end
	-- Pins on the left side of the hood: a star, a cross and a ring.
	local pin = C(-0.6, 0.52, -0.62) * A(0, rad(40), 0)
	for turn = 0, 2 do
		block(cap, 0.05, 0.24, 0.04, pin * A(0, 0, rad(turn * 60)), PINK)
	end
	block(cap, 0.05, 0.2, 0.04, pin * C(-0.16, -0.26, 0) * A(0, 0, rad(45)), VIOLET)
	block(cap, 0.05, 0.2, 0.04, pin * C(-0.16, -0.26, 0) * A(0, 0, rad(-45)), VIOLET)
	plate(cap, 0.12, 0.05, pin * C(0.02, -0.4, 0), SILVER, { shine = 0.3 })
	looks.Head_NightBat = cap
end

do -- A white runner's hood with a pattern of black squares that comes apart, over pink hair that ends in orange.
	local cap = {}
	local WHITE, SHADE, BLACK, PINK, ROSE, ORANGE = hex("f6f6f8"), hex("d9dbe2"), hex("1b1c21"), hex("ff4fa0"), hex("ff7a94"), hex("ffb05c")
	hood(cap, WHITE, SHADE)
	bangs(cap, { { -0.4, 0.22, 0.4, PINK }, { -0.18, 0.22, 0.46, ROSE }, { 0.05, 0.22, 0.38, PINK }, { 0.27, 0.2, 0.44, PINK }, { 0.44, 0.17, 0.4, ROSE } }, { PINK, ROSE, ORANGE })
	for _, side in { -1, 1 } do
		for _, square in { { 0, 0, 0.17 }, { 0.22, 0.02, 0.17 }, { 0.1, 0.2, 0.15 }, { 0.33, 0.21, 0.14 }, { 0.47, 0.05, 0.12 }, { 0.6, 0.18, 0.09 }, { 0.71, 0.08, 0.06 } } do
			local turn = 70 + square[1] * 62
			block(cap, square[3], square[3], 0.05, A(0, rad(-side * turn), 0) * C(0, 0.24 + square[2], -0.91 + square[2] * 0.14) * A(rad(8), 0, rad(45)), BLACK)
		end
	end
	looks.Head_SignalHood = cap
end

do -- Tall white fox ears with a cold light inside, and a tassel on a violet cord under each.
	local ears = {}
	local FUR, SHADE, FLAME, GLOW, CORD = hex("f4f3fb"), hex("c9cbe6"), hex("5b6fd8"), hex("5fe6ff"), hex("7a5bd0")
	for _, side in { -1, 1 } do
		local ear = C(side * 0.4, 0.5, 0) * A(rad(4), rad(-side * 14), rad(-side * 15))
		kite(ears, ear * C(0, -0.12, 0.08), 1.5, 0.66, 0.28, 0.2, SHADE, FUR)
		kite(ears, ear * C(0, 0.06, -0.05), 1.18, 0.46, 0.26, 0.1, FUR, FLAME)
		kite(ears, ear * C(0, 0.14, -0.11), 0.88, 0.26, 0.26, 0.06, FLAME, GLOW, { glow = true })
		for tuft = -1, 1 do -- fur at the foot of the ear
			kite(ears, ear * C(tuft * 0.17, -0.06, -0.14) * A(0, 0, rad(-tuft * 16)), 0.42, 0.18, 0.35, 0.07, FUR)
		end
		local cord = C(side * 0.66, 0.05, -0.34)
		block(ears, 0.05, 0.7, 0.05, cord * C(0, -0.4, 0), CORD)
		ball(ears, 0.13, cord * C(0, -0.76, 0), GLOW, { glow = true })
		kite(ears, cord * C(0, -0.8, 0) * A(0, 0, rad(180)), 0.42, 0.15, 0.6, 0.08, CORD, FLAME)
	end
	looks.Head_Foxfire = ears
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

do -- A black visor with a signal running across its dots, and a light on each side.
	local visor = {}
	local BLACK, GLASS, DOT, CYAN, LIME, GREY = hex("17181d"), hex("23252d"), hex("8e94a6"), hex("35e0f0"), hex("b6f22e"), hex("4a4d59")
	for index = -2, 2 do -- five panes in a curve
		local pane = A(0, rad(-index * 21), 0) * C(0, 0.1, -0.69)
		block(visor, 0.28, 0.46, 0.08, pane, GLASS, { shine = 0.12 })
		block(visor, 0.29, 0.07, 0.12, pane * C(0, 0.24, 0), BLACK)
		block(visor, 0.29, 0.07, 0.12, pane * C(0, -0.24, 0), BLACK)
		for row = -1, 1 do
			block(visor, 0.035, 0.035, 0.02, pane * C(-0.07, row * 0.12, -0.045), DOT)
			block(visor, 0.035, 0.035, 0.02, pane * C(0.07, row * 0.12, -0.045), DOT)
		end
		-- A line that beats like a heart, made of one stroke or two for each pane.
		if math.abs(index) == 1 then
			block(visor, 0.045, 0.24, 0.03, pane * C(-0.05, 0, -0.05) * A(0, 0, rad(index * 24)), LIME, { glow = true })
			block(visor, 0.045, 0.24, 0.03, pane * C(0.05, 0, -0.05) * A(0, 0, rad(-index * 24)), LIME, { glow = true })
		else
			block(visor, 0.26, 0.045, 0.03, pane * C(0, 0, -0.05), LIME, { glow = true })
		end
	end
	for _, side in { -1, 1 } do
		local ear = C(side * 0.67, 0.1, -0.1) * A(0, rad(side * 90), 0)
		plate(visor, 0.34, 0.12, ear, BLACK)
		plate(visor, 0.22, 0.15, ear, CYAN, { glow = true })
		plate(visor, 0.12, 0.17, ear, BLACK)
		block(visor, 0.09, 0.16, 0.5, C(side * 0.64, 0.1, -0.33), GREY)
	end
	disc(visor, 1.3, 0.1, C(0, 0.1, 0.03), BLACK)
	looks.Face_PulseVisor = visor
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

do -- A round owlet with bat ears that sits on the fist.
	local owl = {}
	local DOWN, SOFT, DARK, EYE, IRIS, INK, BEAK = hex("2b2533"), hex("463c55"), hex("1a161f"), hex("fbf3ff"), hex("a868f5"), hex("120e16"), hex("f2a3c8")
	ball(owl, 0.92, C(0, 0.62, 0), DOWN)
	ball(owl, 0.74, C(0, 1.06, -0.04), DOWN)
	for row = 0, 2 do -- down that stands out all around
		around(9, 0.4 + (row % 2) * 0.05, 0.36 + row * 0.24, function(at, index)
			block(owl, 0.2, 0.26, 0.07, at * A(rad(14), 0, rad(if index % 2 == 0 then 12 else -12)), if (index + row) % 3 == 0 then SOFT else DARK)
		end)
	end
	for _, side in { -1, 1 } do
		local eye = C(side * 0.18, 1.1, -0.36) * A(0, rad(-side * 16), 0)
		plate(owl, 0.3, 0.06, eye, EYE)
		plate(owl, 0.2, 0.08, eye, IRIS)
		plate(owl, 0.11, 0.1, eye, INK)
		block(owl, 0.05, 0.05, 0.03, eye * C(0.05, 0.05, -0.05), EYE)
		triangle(owl, V(side * 0.08, 1.34, 0), V(side * 0.36, 1.24, 0), V(side * 0.4, 1.68, 0.02), 0.09, DARK)
		triangle(owl, V(side * 0.15, 1.36, -0.05), V(side * 0.32, 1.3, -0.05), V(side * 0.36, 1.56, -0.03), 0.04, IRIS)
		block(owl, 0.1, 0.62, 0.42, C(side * 0.46, 0.66, 0.08) * A(rad(14), 0, rad(side * 10)), DARK)
		block(owl, 0.08, 0.3, 0.26, C(side * 0.5, 0.36, 0.26) * A(rad(28), 0, rad(side * 8)), SOFT)
		block(owl, 0.1, 0.12, 0.2, C(side * 0.16, 0.14, -0.2), BEAK)
	end
	block(owl, 0.1, 0.14, 0.14, C(0, 1.0, -0.42) * A(rad(20), 0, 0), BEAK)
	block(owl, 0.36, 0.08, 0.4, C(0, 0.34, 0.5) * A(rad(-34), 0, 0), DARK)
	looks.Hand_NightOwlet = owl
end

do -- The strap that the bunny satchel hangs from the belt with. The bag itself is a mesh.
	local strap = {}
	for _, side in { -1, 1 } do
		block(strap, 0.07, 0.46, 0.05, C(side * 0.1, 0.37, 0.2) * A(0, 0, rad(-side * 4)), hex("e070aa"))
	end
	block(strap, 0.34, 0.09, 0.07, C(0, 0.6, 0.2), hex("d59a2e"), { shine = 0.15 })
	looks.Hand_SugarSatchel = strap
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

do -- Bat wings: thin skin between long fingers, violet at the wrist, pink in the middle and pale at the edge.
	local pair = {}
	local BONE, VIOLET, PINK, PALE = hex("f08cc0"), hex("a98be6"), hex("f7a3cd"), hex("fdeaf2")
	for _, side in { -1, 1 } do
		local wing = { wing = side }
		local root = C(side * 0.2, 0.3, 0.14) * A(0, rad(-side * 24), 0)
		local function spot(x, y, z)
			return root * V(side * x, y, z or 0)
		end
		local function bone(from, to, wide)
			block(pair, wide, wide, (to - from).Magnitude + wide * 0.5, CFrame.lookAt(from:Lerp(to, 0.5), to), BONE, wing)
		end
		local wrist = spot(1.35, 1.75, -0.1)
		bone(spot(0, 0), spot(0.7, 0.75, -0.06), 0.24)
		bone(spot(0.7, 0.75, -0.06), wrist, 0.2)
		bone(wrist, spot(1.72, 2.3, -0.06), 0.14) -- the claw at the top
		bone(spot(1.72, 2.3, -0.06), spot(2.1, 2.42, 0), 0.09)
		-- The tips of the fingers, from the longest to the one beside the body.
		local tips = { spot(3.5, -0.35, 0.3), spot(2.65, -1.35, 0.26), spot(1.55, -1.5, 0.2), spot(0.5, -0.75, 0.08) }
		for index, tip in tips do
			local bend = wrist:Lerp(tip, 0.45) + root:VectorToWorldSpace(V(side * (0.42 - index * 0.1), 0.2, -0.04))
			bone(wrist, bend, 0.13)
			bone(bend, tip, 0.09)
			local after = tips[index + 1]
			if after then
				-- The skin is cut in towards the wrist halfway between two fingers.
				local far = tip:Lerp(after, 0.5):Lerp(wrist, 0.26)
				for _, edge in { { tip, far }, { far, after } } do
					local a, b = edge[1], edge[2]
					local before = { wrist, wrist }
					for band, share in { 0.5, 0.8, 1 } do
						local first, second = wrist:Lerp(a, share), wrist:Lerp(b, share)
						local color = if band == 1 then VIOLET elseif band == 2 then PINK else PALE
						if band > 1 then
							triangle(pair, before[1], before[2], first, 0.05, color, wing)
						end
						triangle(pair, before[2], first, second, 0.05, color, wing)
						before = { first, second }
					end
				end
			end
		end
	end
	looks.Back_CottonCandy = pair
end

do -- Crystal wings: long opal feathers in gold frames that fan out from a jewel between the shoulders.
	local pair = {}
	local GOLD, BRONZE = hex("d9a857"), hex("8a6534")
	local OPALS = { { hex("fff0dc"), hex("c3bcff") }, { hex("ffe3ec"), hex("b4dcff") }, { hex("efe8ff"), hex("ffc9dc") }, { hex("dcfaec"), hex("cdbcff") }, { hex("fff2d8"), hex("a8eede") } }
	kite(pair, C(0, 0.85, 0.3) * A(0, 0, rad(180)), 1.5, 0.52, 0.34, 0.2, GOLD, GOLD)
	kite(pair, C(0, 0.68, 0.32) * A(0, 0, rad(180)), 1.1, 0.32, 0.34, 0.26, OPALS[1][1], OPALS[1][2], { glow = true })
	for _, side in { -1, 1 } do
		local wing = { wing = side }
		local root = C(side * 0.18, 0.3, 0.16) * A(0, rad(-side * 22), 0)
		-- A place on the wing with its Y axis pointing out at an angle above the horizon.
		local function out(x, y, z, angle)
			return root * C(side * x, y, z) * A(0, 0, rad(side * (angle - 90)))
		end
		for index, feather in {
			{ 48, 5.0, 0.8 }, { 38, 4.8, 0.78 }, { 28, 4.5, 0.76 }, { 17, 4.3, 0.76 }, { 5, 3.8, 0.7 }, { -8, 3.5, 0.68 }, { -21, 3.4, 0.68 }, { -34, 4.6, 0.8 }, { -49, 3.9, 0.7 }, { -62, 3.0, 0.6 }, { -74, 2.2, 0.5 },
		} do
			local at, colors = out(0.5, 0.25 + feather[1] * 0.006, index * 0.022, feather[1]), OPALS[index % #OPALS + 1]
			kite(pair, at, feather[2] + 0.18, feather[3] + 0.1, 0.7, 0.04, BRONZE, GOLD, wing)
			kite(pair, at * C(0, 0.1, 0), feather[2] - 0.1, feather[3], 0.7, 0.08, colors[1], colors[2], { wing = side, shine = 0.12 })
		end
		for index, thorn in { { 0.95, 0.75, 66, 2.3, 0.34 }, { 0.5, 0.45, 72, 1.7, 0.34 }, { 0.15, 0.2, 80, 1.0, 0.26 } } do
			kite(pair, out(thorn[1], thorn[2], -0.06, thorn[3]), thorn[4], thorn[5], 0.4, 0.14, BRONZE, GOLD, wing)
		end
		bar(pair, root * V(0, 0, -0.04), root * V(side * 0.6, 0.5, -0.04), 0.24, 0.2, GOLD, wing)
		bar(pair, root * V(side * 0.6, 0.5, -0.04), root * V(side * 1.5, 1.3, -0.04), 0.16, 0.16, GOLD, wing)
	end
	looks.Back_Prism = pair
end

-- Dark wings under a bronze shoulder plate with a violet stone, shards of the same stone in the feathers, and a pendant.
local function raven(dark, light)
	local pair = {}
	local BRONZE, BRONZE_DARK, STONE, STONE_LIGHT = hex("a07a48"), hex("5f4930"), hex("9a45f0"), hex("e0b4ff")
	for _, side in { -1, 1 } do
		local wing, glow = { wing = side }, { wing = side, glow = true }
		local root = C(side * 0.55, 0.3, 0.2) * A(0, rad(-side * 22), 0)
		local function out(x, y, z, angle)
			return root * C(side * x, y, z) * A(0, 0, rad(side * (angle - 90)))
		end
		for index, feather in {
			{ 58, 3.9, 0.7 }, { 42, 4.0, 0.72, true }, { 29, 3.8, 0.7 }, { 17, 3.8, 0.7, true }, { 4, 3.5, 0.68, true }, { -9, 3.0, 0.62 }, { -23, 3.1, 0.66, true }, { -36, 3.8, 0.72 }, { -48, 4.5, 0.76, true }, { -58, 4.0, 0.7 }, { -70, 3.0, 0.6, true },
		} do
			local at = out(0.1, 0.1, 0.05 + index % 2 * 0.07, feather[1])
			kite(pair, at, feather[2], feather[3], 0.55, 0.07, if index % 2 == 0 then dark else light, if index % 2 == 0 then light else dark:Lerp(light, 0.4), wing)
			if feather[4] then
				kite(pair, at * C(0, feather[2] * 0.66, 0), feather[2] * 0.26, 0.2, 0.45, 0.12, STONE, STONE_LIGHT, glow)
			end
		end
		for index = 0, 4 do -- a shorter row over them
			local angle = 46 - index * 27
			kite(pair, out(0.05, 0.1, -0.05 - index % 2 * 0.04, angle), 2.2 - index % 2 * 0.3, 0.66, 0.5, 0.07, light, light:Lerp(dark, 0.5), wing)
		end
		-- The plate: a stone in a frame with horns around it, seen from both sides.
		local stone = root * C(side * 0.1, 0.55, 0)
		kite(pair, stone, 1.0, 0.86, 0.5, 0.44, BRONZE_DARK, BRONZE, wing)
		kite(pair, stone * C(0, 0.16, 0), 0.68, 0.56, 0.5, 0.54, STONE, STONE_LIGHT, glow)
		for _, horn in { { 0.5, 1.0, 58, 1.7, 0.4 }, { 0.0, 1.3, 105, 0.95, 0.28 }, { -0.1, 0.8, 200, 0.62, 0.3 }, { 0.0, 0.6, 246, 1.2, 0.36 }, { 0.45, 0.8, 10, 0.8, 0.34 } } do
			kite(pair, out(horn[1], horn[2], 0, horn[3]), horn[4], horn[5], 0.35, 0.34, BRONZE_DARK, BRONZE, wing)
		end
		for link = 0, 3 do
			block(pair, 0.1, 0.2, 0.1, root * C(side * 0.22, 0.1 - link * 0.24, -0.22) * A(0, rad(link % 2 * 90), 0), BRONZE, wing)
		end
		kite(pair, root * C(side * 0.22, -1.6, -0.22), 0.82, 0.32, 0.6, 0.18, STONE, BRONZE, wing)
	end
	return pair
end
looks.Back_Duskraven = raven(hex("201c24"), hex("453d4c"))
looks.Back_Nightraven = raven(hex("171c36"), hex("36447c"))

do -- Grey wings with lightning running through them.
	local pair = {}
	local ASH, SMOKE, PALE, BOLT = hex("2f2a2c"), hex("5a5153"), hex("b9b0ae"), hex("fff6e2")
	for _, side in { -1, 1 } do
		local wing, glow = { wing = side }, { wing = side, glow = true }
		local root = C(side * 0.2, 0.2, 0.14) * A(0, rad(-side * 20), 0)
		local function spot(x, y, z)
			return root * V(side * x, y, z or 0)
		end
		local function out(x, y, z, angle)
			return root * C(side * x, y, z) * A(0, 0, rad(side * (angle - 90)))
		end
		local arm = { { 0, 0 }, { 0.75, 0.55 }, { 1.35, 1.5 }, { 2.5, 2.05 } }
		for index = 1, 3 do
			local a, b = arm[index], arm[index + 1]
			bar(pair, spot(a[1], a[2]), spot(b[1], b[2]), 0.44 - index * 0.07, 0.34 - index * 0.05, SMOKE, wing)
		end
		for index, feather in {
			{ 2.4, 2.0, 24, 2.9 }, { 2.2, 1.9, 13, 3.0 }, { 2.0, 1.8, 1, 3.0 }, { 1.8, 1.65, -12, 3.1 }, { 1.6, 1.5, -25, 3.3 }, { 1.4, 1.3, -38, 3.5 }, { 1.2, 1.0, -51, 3.3 }, { 1.0, 0.7, -63, 2.7 }, { 0.75, 0.4, -73, 2.2 }, { 0.5, 0.2, -82, 1.8 }, { 0.25, 0.05, -90, 1.4 },
		} do
			kite(pair, out(feather[1], feather[2], 0.03 + index % 2 * 0.06, feather[3]), feather[4], 0.78, 0.5, 0.06, ASH, if index % 2 == 0 then SMOKE else ASH:Lerp(SMOKE, 0.5), wing)
		end
		for index = 0, 5 do -- pale plumes along the top
			kite(pair, out(0.7 + index * 0.34, 0.6 + math.min(index * 0.36, 1.35), -0.02, 58 - index * 6), 1.25 + index * 0.08, 0.46, 0.45, 0.16, SMOKE, PALE, wing)
		end
		-- Each bolt is a crooked line that shows on both sides.
		for _, bolt in {
			{ { 1.0, 1.0 }, { 1.7, 1.35 }, { 2.1, 1.85 }, { 2.9, 1.95 }, { 3.5, 2.5 }, { 4.5, 2.9 } },
			{ { 1.7, 1.35 }, { 2.0, 0.75 }, { 2.6, 0.45 }, { 2.7, -0.2 }, { 3.4, -0.85 } },
			{ { 2.6, 0.45 }, { 3.2, 0.5 }, { 3.7, 0.15 } },
			{ { 1.0, 1.0 }, { 1.15, 0.2 }, { 1.0, -0.3 }, { 1.45, -1.0 } },
			{ { 2.9, 1.95 }, { 3.5, 1.6 }, { 4.1, 1.7 } },
		} do
			for index = 1, #bolt - 1 do
				local a, b = bolt[index], bolt[index + 1]
				bar(pair, spot(a[1], a[2], 0.06), spot(b[1], b[2], 0.06), 0.1 - index * 0.01, 0.26, BOLT, glow)
			end
		end
	end
	looks.Back_Stormfeather = pair
end

do -- Nine white tails that end in blue fire, spread like a fan behind the hips.
	local fan = {}
	local FUR, SHADE, DUSK, DEEP, GLOW, WISP = hex("f3f2fa"), hex("cfd0ea"), hex("8f93e0"), hex("3f55c8"), hex("58e4ff"), hex("a79bf5")
	for tail = -4, 4 do
		local side = if tail < 0 then -1 else 1
		local more = { wing = side }
		local glow = { wing = side, glow = true }
		local at = C(tail * 0.07, -0.95, 0.3 + math.abs(tail) % 2 * 0.24) * A(rad(20), 0, 0) * A(0, 0, rad(-tail * 20))
		local long = 4.6 - math.abs(tail) * 0.12
		-- Thin at the hips, full in the middle, and bent towards the top at the end.
		local wide = { 0.36, 0.62, 0.86, 1, 1.02, 0.9, 0.68, 0.44 }
		local colors = { SHADE, SHADE, FUR, FUR, FUR, SHADE:Lerp(DUSK, 0.6), DUSK:Lerp(DEEP, 0.5), DEEP }
		local step = long / (#wide + 1)
		for index, across in wide do
			disc(fan, across, step * 1.25, at, colors[index], more)
			at = at * C(0, step / 2, 0) * A(0, 0, rad(if index > 4 then side * 7 else 0)) * C(0, step / 2, 0)
		end
		kite(fan, at * C(0, -step * 0.75, 0), step * 2.9, 0.46, 0.24, 0.4, DEEP, WISP, more)
		kite(fan, at * C(side * 0.2, -step * 1.7, 0) * A(0, 0, rad(-side * 30)), 0.9, 0.24, 0.35, 0.14, DEEP, WISP, more)
		kite(fan, at * C(-side * 0.16, -step * 3.4, 0), 1.2, 0.2, 0.45, 0.98, GLOW, GLOW, glow)
	end
	looks.Back_NineFlames = fan
end

-- Weapons --------------------------------------------------------------------------------------------------

-- They hang across the back. Y runs along the weapon with the grip at the top, and X across the blade.
do -- A curved saber with teeth of red crystal along its edge.
	local saber = {}
	local COAL, RED, RED_LIGHT, BONE, GRIP = hex("2a2325"), hex("d42a4c"), hex("ff6f86"), hex("a88a6a"), hex("4a332a")
	local function along(share)
		return V(-1.15 * share * share, 0.75 - share * 3.7, 0)
	end
	local function frame(share) -- Y towards the tip
		local ahead = (along(share + 0.02) - along(share - 0.02)).Unit
		return CFrame.fromMatrix(along(share), ahead:Cross(V(0, 0, 1)), ahead, V(0, 0, 1))
	end
	for index = 0, 6 do
		local at, wide = frame((index + 0.5) / 8), 0.62 + math.sin(index / 6 * math.pi) * 0.16
		block(saber, wide, 0.56, 0.16, at, COAL)
		block(saber, 0.16, 0.56, 0.19, at * C(-wide / 2, 0, 0), RED)
		kite(saber, at * C(wide / 2 - 0.06, -0.22, 0) * A(0, 0, rad(-62)), 0.52, 0.42, 0.3, 0.13, BONE, RED_LIGHT) -- a tooth
		block(saber, 0.05, 0.5, 0.21, at * C(-0.02 + index % 2 * 0.1, 0, 0) * A(0, 0, rad(if index % 2 == 0 then 22 else -22)), RED_LIGHT, { glow = true })
	end
	for _, share in { 0.28, 0.5, 0.72 } do -- spikes on its back
		kite(saber, frame(share) * C(-0.36, 0, 0) * A(0, 0, rad(38)), 0.62, 0.3, 0.3, 0.14, RED, BONE)
	end
	kite(saber, frame(0.84) * A(0, 0, rad(6)), 1.35, 0.8, 0.18, 0.15, RED, RED_LIGHT)
	-- The guard.
	kite(saber, C(0, 0.2, 0), 1.3, 0.66, 0.5, 0.3, BONE, BONE)
	kite(saber, C(0, 0.4, 0), 0.9, 0.4, 0.5, 0.4, RED, RED_LIGHT, { glow = true })
	for _, side in { -1, 1 } do
		bar(saber, V(side * 0.15, 0.85, 0), V(side * 0.75, 0.95, 0), 0.24, 0.24, COAL)
		kite(saber, C(side * 0.72, 1.05, 0) * A(0, 0, rad(side * 168)), 0.95, 0.32, 0.3, 0.2, BONE, RED)
	end
	disc(saber, 0.24, 1.25, C(0, 1.95, 0), GRIP)
	for wrap = 0, 3 do
		disc(saber, 0.28, 0.07, C(0, 1.55 + wrap * 0.27, 0) * A(0, 0, rad(12)), COAL)
	end
	disc(saber, 0.36, 0.16, C(0, 2.56, 0), BONE)
	kite(saber, C(0, 2.56, 0), 0.6, 0.34, 0.3, 0.26, BONE, RED_LIGHT)
	block(saber, 0.04, 0.4, 0.04, C(0.72, 0.62, 0), BONE) -- a crystal on a chain
	kite(saber, C(0.72, -0.1, 0), 0.6, 0.24, 0.5, 0.14, RED, RED_LIGHT, { glow = true })
	looks.Weapon_Emberfang = saber
end

do -- A straight greatsword with a red groove full of golden runes.
	local sword = {}
	local STEEL, DARK, RED, RUNE, FIRE = hex("9a9ba3"), hex("53545e"), hex("8e1c22"), hex("ffd36a"), hex("ff8a54")
	block(sword, 0.62, 1.5, 0.14, C(0, 0.1, 0), STEEL)
	block(sword, 0.52, 1.5, 0.13, C(0, -1.3, 0), STEEL)
	kite(sword, C(0, -1.9, 0) * A(0, 0, rad(180)), 1.45, 0.5, 0.12, 0.12, STEEL, STEEL)
	for _, notch in { { 0.35, 0.36 }, { -0.62, 0.3 } } do
		for _, side in { -1, 1 } do
			kite(sword, C(side * notch[2] * 0.75, notch[1] - 0.35, 0), 0.62, 0.3, 0.5, 0.12, DARK, STEEL)
		end
	end
	block(sword, 0.17, 2.9, 0.18, C(0, -0.55, 0), RED)
	kite(sword, C(0, -1.98, 0) * A(0, 0, rad(180)), 1.0, 0.17, 0.05, 0.16, RED, RED)
	for index = 0, 9 do -- runes: a stroke with a tick, never twice the same way up
		local at = C(0, 0.72 - index * 0.27, 0)
		block(sword, 0.035, 0.17, 0.21, at * A(0, 0, rad((index * 47) % 70 - 35)), RUNE, { glow = true })
		block(sword, 0.09, 0.035, 0.21, at * C(0, (index % 3 - 1) * 0.05, 0) * A(0, 0, rad((index * 31) % 50 - 25)), RUNE, { glow = true })
	end
	-- The guard: a burning stone between two pairs of wings.
	ball(sword, 0.46, C(0, 1.18, 0), FIRE, { glow = true })
	plate(sword, 0.62, 0.3, C(0, 1.18, 0), DARK)
	for _, side in { -1, 1 } do
		for _, horn in { { 0.2, 1.25, -38, 0.95, RED }, { 0.25, 1.1, -82, 1.05, RED }, { 0.25, 0.95, -150, 0.85, STEEL }, { 0.1, 0.9, -176, 0.8, DARK } } do
			kite(sword, C(side * horn[1], horn[2], 0) * A(0, 0, rad(side * horn[3])), horn[4], 0.28, 0.35, 0.2, STEEL, horn[5])
		end
	end
	disc(sword, 0.24, 1.3, C(0, 2.1, 0), RED)
	for wrap = 0, 4 do
		disc(sword, 0.29, 0.08, C(0, 1.6 + wrap * 0.25, 0) * A(0, 0, rad(24)), STEEL)
	end
	block(sword, 0.3, 0.42, 0.24, C(0, 2.92, 0), DARK)
	block(sword, 0.1, 0.48, 0.28, C(0, 2.94, 0), RED)
	for _, side in { -1, 1 } do
		kite(sword, C(side * 0.1, 2.76, 0) * A(0, 0, rad(-side * 42)), 0.5, 0.2, 0.35, 0.18, STEEL)
	end
	looks.Weapon_Runebound = sword
end

do -- A long glaive with a jade blade, a golden wyrm around its neck and a red tassel.
	local glaive = {}
	local JADE, JADE_LIGHT, GOLD, GOLD_DARK, RED, POLE = hex("1f8a58"), hex("7fe0ac"), hex("dba83c"), hex("9a6f24"), hex("b3202a"), hex("1c181a")
	disc(glaive, 0.2, 4.6, C(0, -1.0, 0), POLE)
	for _, wrap in { { -2.55, 0.9 }, { 0.55, 0.9 } } do
		disc(glaive, 0.25, wrap[2], C(0, wrap[1], 0), RED)
		for _, side in { -1, 1 } do
			disc(glaive, 0.31, 0.12, C(0, wrap[1] + side * wrap[2] / 2, 0), GOLD)
		end
	end
	disc(glaive, 0.36, 0.42, C(0, -3.2, 0), GOLD)
	ball(glaive, 0.38, C(0, -3.42, 0), GOLD_DARK)
	disc(glaive, 0.4, 0.34, C(0, 1.42, 0), GOLD)
	disc(glaive, 0.5, 0.1, C(0, 1.6, 0), GOLD_DARK)
	-- The blade: slices that swing to one side, light along the edge.
	local slices = { { 0.02, 1.62, 0.34, 0.2 }, { 0.12, 2.1, 0.5, 0.3 }, { 0.16, 2.6, 0.56, 0.36 }, { 0.1, 3.1, 0.46, 0.44 }, { -0.1, 3.55, 0.3, 0.34 }, { -0.5, 4.1, 0, 0 } }
	for index = 1, #slices - 1 do
		local a, b = slices[index], slices[index + 1]
		local back, edge = V(a[1] - a[4], a[2], 0), V(a[1] + a[3], a[2], 0)
		local nextBack, nextEdge = V(b[1] - b[4], b[2], 0), V(b[1] + b[3], b[2], 0)
		triangle(glaive, back, edge, nextEdge, 0.12, JADE)
		if b[3] > 0 then
			triangle(glaive, back, nextEdge, nextBack, 0.12, JADE:Lerp(JADE_LIGHT, 0.2))
		end
		bar(glaive, edge, nextEdge, 0.1, 0.09, JADE_LIGHT)
	end
	kite(glaive, C(-0.3, 3.1, 0) * A(0, 0, rad(38)), 0.6, 0.26, 0.4, 0.12, JADE, JADE_LIGHT) -- the hook on its back
	-- The wyrm winds up the blade on both faces.
	local last
	for step = 0, 7 do
		local here = V(0.02 + math.sin(step * 1.25) * 0.2, 1.66 + step * 0.16, 0)
		if last then
			bar(glaive, last, here, 0.17 - step * 0.006, 0.26, if step % 2 == 0 then GOLD else GOLD_DARK)
		end
		last = here
	end
	block(glaive, 0.3, 0.22, 0.32, C(last) * A(0, 0, rad(25)), GOLD)
	block(glaive, 0.22, 0.12, 0.26, C(last) * A(0, 0, rad(25)) * C(0.22, 0.03, 0), GOLD)
	for _, side in { -1, 1 } do
		kite(glaive, C(last) * C(-0.08, 0.06, side * 0.1) * A(0, 0, rad(48)), 0.42, 0.1, 0.3, 0.06, GOLD_DARK, GOLD)
	end
	-- The knot and the tassel.
	bar(glaive, V(-0.1, 1.2, 0), V(-0.42, 0.95, 0), 0.06, 0.06, RED)
	block(glaive, 0.24, 0.24, 0.09, C(-0.46, 0.8, 0) * A(0, 0, rad(45)), RED)
	ball(glaive, 0.17, C(-0.46, 0.55, 0), GOLD)
	for strand = -2, 2 do
		block(glaive, 0.1, 0.8, 0.1, C(-0.46 + strand * 0.07, 0.12, 0) * A(0, 0, rad(strand * 5)), if strand % 2 == 0 then RED else RED:Lerp(POLE, 0.3))
	end
	looks.Weapon_JadeWyrm = glaive
end

do -- A slender white blade that grows out of leaves, with a golden wheel at the guard.
	local blade = {}
	local WHITE, PEARL, GOLD, LEAF, LEAF_DARK, NIGHT = hex("f1efe8"), hex("cbc7c4"), hex("d9cf7a"), hex("9aa84a"), hex("5f6e2c"), hex("1d1a22")
	local last = V(0, 0.55, 0)
	for step = 1, 7 do
		local share = step / 7
		local here = V(-0.75 * share * share, 0.55 - share * 3.7, 0)
		bar(blade, last, here, 0.34 - step * 0.018, 0.1, WHITE)
		bar(blade, last + V(0.11, 0, 0), here + V(0.11, 0, 0), 0.07, 0.13, PEARL)
		last = here
	end
	kite(blade, C(last + V(0, 0.08, 0)) * A(0, 0, rad(157)), 0.95, 0.24, 0.12, 0.09, WHITE)
	for _, plume in { { 0.1, 0.75, 168, 1.35, WHITE }, { 0.25, 0.85, 160, 1.05, PEARL }, { 0.35, 1.0, 152, 0.8, WHITE }, { -0.12, 0.8, 188, 1.2, LEAF }, { -0.2, 0.95, 200, 0.85, LEAF_DARK } } do
		kite(blade, C(plume[1], plume[2], 0) * A(0, 0, rad(plume[3])), plume[4], 0.26, 0.4, 0.18, plume[5])
	end
	ball(blade, 0.36, C(0, 0.92, 0), NIGHT, { shine = 0.3 })
	plate(blade, 0.46, 0.16, C(0, 0.92, 0), GOLD)
	-- The wheel.
	local hub = C(0, 1.5, 0)
	for index = 0, 11 do
		local at = hub * A(0, 0, rad(index * 30))
		block(blade, 0.3, 0.06, 0.08, at * C(0, 0.52, 0), GOLD)
		if index % 2 == 0 then
			block(blade, 0.05, 0.4, 0.07, at * C(0, 0.26, 0), LEAF)
		end
	end
	plate(blade, 0.52, 0.12, hub, GOLD)
	ball(blade, 0.22, hub, WHITE, { shine = 0.2 })
	block(blade, 1.5, 0.05, 0.05, hub * A(0, 0, rad(18)), GOLD)
	for _, plume in { { 0.12, 1.75, -24, 1.0, WHITE }, { 0.22, 1.7, -42, 0.85, PEARL }, { 0.05, 1.8, -8, 1.15, LEAF }, { -0.1, 1.75, 22, 0.7, WHITE } } do
		kite(blade, C(plume[1], plume[2], 0) * A(0, 0, rad(plume[3])), plume[4], 0.25, 0.45, 0.16, plume[5])
	end
	disc(blade, 0.19, 1.3, C(0, 2.5, 0), WHITE)
	disc(blade, 0.25, 0.14, C(0, 2.0, 0), LEAF_DARK)
	disc(blade, 0.25, 0.1, C(0, 2.95, 0), GOLD)
	kite(blade, C(0, 3.0, 0), 0.6, 0.3, 0.35, 0.22, LEAF_DARK, GOLD)
	looks.Weapon_Lilywind = blade
end

-- Necks ---------------------------------------------------------------------------------------------------

do -- A black band with a heart on a ring.
	local choker = {}
	local BLACK, EDGE, PINK, SHINE, SILVER = hex("211a24"), hex("3f3444"), hex("ff7fb8"), hex("ffd3e8"), hex("dfe3ee")
	disc(choker, 1.24, 0.14, C(0, 0.05, 0), BLACK)
	disc(choker, 1.27, 0.03, C(0, 0.1, 0), EDGE)
	disc(choker, 1.27, 0.03, C(0, 0, 0), EDGE)
	around(12, 0.62, 0.05, function(at, index)
		ball(choker, 0.07, at, if index % 3 == 0 then PINK else SILVER)
	end)
	plate(choker, 0.2, 0.05, C(0, -0.06, -0.65), SILVER, { shine = 0.3 })
	block(choker, 0.2, 0.2, 0.09, C(0, -0.24, -0.66) * A(0, 0, rad(45)), PINK)
	for _, side in { -1, 1 } do
		plate(choker, 0.2, 0.09, C(side * 0.071, -0.17, -0.66), PINK)
	end
	block(choker, 0.05, 0.1, 0.02, C(-0.08, -0.16, -0.71) * A(0, 0, rad(-24)), SHINE)
	looks.Neck_Heartlock = choker
end

do -- A plain black band with a pearl like a small moon.
	local choker = {}
	local BLACK, SILVER, MOON, GLOW = hex("1d1924"), hex("d5d8e4"), hex("c79bff"), hex("f0e2ff")
	disc(choker, 1.24, 0.15, C(0, 0.05, 0), BLACK)
	around(10, 0.625, 0.05, function(at)
		block(choker, 0.05, 0.05, 0.04, at * A(0, 0, rad(45)), SILVER, { shine = 0.3 })
	end)
	plate(choker, 0.16, 0.04, C(0, -0.04, -0.65), SILVER, { shine = 0.3 })
	ball(choker, 0.24, C(0, -0.2, -0.66), MOON, { glow = true })
	ball(choker, 0.09, C(-0.05, -0.15, -0.76), GLOW)
	for _, side in { -1, 1 } do
		block(choker, 0.03, 0.26, 0.03, C(side * 0.24, -0.1, -0.62) * A(0, 0, rad(side * 40)), SILVER, { shine = 0.3 })
	end
	looks.Neck_MoonPearl = choker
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

-- A hoodie, a skirt and sneakers that go together, or with anything else. Every piece also fits the older kind of character,
-- whose arms, legs and body are one block each.
local SNOW, SHADE, ROSE, DEEP_ROSE, DUSK = hex("fbf7fa"), hex("e3dbe6"), hex("ff9fcb"), hex("e2699f"), hex("2a1f30")
local PLUM, PLUM_LIGHT, LINE = hex("3a2140"), hex("5c3560"), hex("d9709f")

-- An open white jacket over a white blouse, with a hood on the back and a plaid bow at the neck.
local function hoodie(size)
	local list = {}
	local w, h, front, back = size.X, size.Y, -size.Z / 2 - 0.06, size.Z / 2 + 0.06
	sleeve(list, size, 0, 1, 0.1, SNOW)
	block(list, w * 0.36, h, 0.03, C(0, 0, front), SHADE:Lerp(SNOW, 0.5))
	for _, side in { -1, 1 } do
		block(list, w * 0.34, h * 1.02, 0.12, C(side * w * 0.35, -h * 0.01, front - 0.03) * A(0, 0, rad(side * 2)), SNOW)
		block(list, w * 0.03, h * 1.02, 0.14, C(side * w * 0.185, -h * 0.01, front - 0.03) * A(0, 0, rad(side * 2)), ROSE)
		block(list, w * 0.17, h * 0.05, 0.03, C(side * w * 0.36, -h * 0.24, front - 0.1) * A(0, 0, rad(side * 18)), ROSE) -- a pocket
		block(list, 0.05, h * 0.42, 0.05, C(side * w * 0.2, h * 0.08, front - 0.12), ROSE) -- the cords
		ball(list, 0.1, C(side * w * 0.2, -h * 0.14, front - 0.12), DEEP_ROSE)
		block(list, w * 0.14, h * 0.2, size.Z + 0.24, C(side * w * 0.36, h * 0.46, 0.06) * A(0, 0, rad(-side * 16)), SNOW) -- the hood lies on the shoulders
	end
	block(list, w * 0.66, h * 0.36, 0.3, C(0, h * 0.34, back + 0.12) * A(rad(-14), 0, 0), SNOW)
	block(list, w * 0.52, h * 0.22, 0.2, C(0, h * 0.2, back + 0.2) * A(rad(-20), 0, 0), SHADE)
	block(list, w * 0.6, 0.06, 0.32, C(0, h * 0.53, back + 0.12) * A(rad(-14), 0, 0), ROSE)
	for step = 0, 2 do
		plate(list, 0.09, 0.03, C(0, -h * (0.1 + step * 0.15), front - 0.03), DEEP_ROSE)
	end
	-- The plaid bow.
	local at = C(0, h * 0.34, front - 0.16)
	bow(list, at, 1.25, PLUM, DEEP_ROSE)
	for _, side in { -1, 1 } do
		block(list, 0.05, 0.42, 0.02, at * C(side * 0.34, 0.04, -0.12) * A(0, 0, rad(side * 12)), LINE)
		block(list, 0.5, 0.05, 0.02, at * C(side * 0.38, 0.06, -0.125) * A(0, rad(side * 14), rad(side * 12)), LINE)
	end
	return list
end

-- The jacket goes on below the waist, open at the front, with two long ribbons behind.
local function hoodieHem(size)
	local list = {}
	local w, d, top = size.X, size.Z, size.Y / 2
	-- One hanging piece: from its top edge down, leaning outwards over a skirt, with a pink hem.
	local function panel(at, wide)
		at = at * A(rad(21), 0, 0)
		block(list, wide, 0.76, 0.1, at * C(0, -0.36, 0), SNOW)
		block(list, wide + 0.02, 0.09, 0.12, at * C(0, -0.72, 0), ROSE)
	end
	panel(A(0, rad(180), 0) * C(0, top + 0.04, -d / 2 - 0.16), w + 0.34)
	for _, side in { -1, 1 } do
		panel(A(0, rad(side * -90), 0) * C(0, top + 0.04, -w / 2 - 0.14), d + 0.4)
		panel(C(side * w * 0.43, top + 0.04, -d / 2 - 0.16), w * 0.3)
		for _, corner in { 45, 135 } do -- the corners in front and behind
			panel(C(side * (w / 2 + 0.12), top + 0.03, if corner == 45 then -d / 2 - 0.13 else d / 2 + 0.13) * A(0, rad(-side * corner), 0), 0.42)
		end
		for step = 0, 3 do
			block(list, 0.2, 0.42, 0.04, C(side * (w * 0.3 + step * 0.08), top - 0.4 - step * 0.38, d / 2 + 0.44 + step * 0.05) * A(rad(-8), 0, rad(side * (14 - step * 4))), if step == 3 then DEEP_ROSE else ROSE)
		end
	end
	return list
end

-- A wide sleeve with a satin bow on the outside. from and to say how much of it this body part holds.
local function hoodieArm(side, upper, lower)
	return function(size)
		local list = {}
		if upper then
			sleeve(list, size, if lower then 0.5 else 0, 1, 0.12, SNOW)
			bow(list, C(side * (size.X / 2 + 0.12), size.Y * (if lower then 0.24 else 0.02), 0) * A(0, rad(-side * 90), 0), 0.72, ROSE, DEEP_ROSE)
		end
		if lower then
			sleeve(list, size, if upper then 0.2 else 0.18, if upper then 0.52 else 1, 0.26, SNOW)
			sleeve(list, size, if upper then 0.12 else 0.04, if upper then 0.2 else 0.18, 0.1, SHADE)
			sleeve(list, size, if upper then 0.19 else 0.17, if upper then 0.21 else 0.21, 0.28, ROSE)
		end
		return list
	end
end

-- Pleats all around in two shades with two lines, over dark shorts.
local function pleats(size, cloth, light, line)
	local list = {}
	local w, d, bottom = size.X, size.Z, -size.Y / 2
	local band = V(size.X, 0.4, size.Z)
	for _, part in { { band + V(0.14, -0.24, 0.14), bottom + 0.32, DUSK }, { band + V(0.2, -0.32, 0.2), bottom + 0.32, line } } do
		block(list, part[1].X, part[1].Y, part[1].Z, C(0, part[2], 0), part[3])
	end
	block(list, w + 0.06, 0.3, d + 0.06, C(0, bottom + 0.1, 0), DUSK)
	local function pleat(at, wide, index)
		local fold = at * A(rad(20), 0, 0) * C(0, -0.42, if index % 2 == 0 then 0.02 else -0.02)
		block(list, wide + 0.06, 0.86, 0.08, fold, if index % 2 == 0 then cloth else light)
		block(list, wide + 0.07, 0.05, 0.1, fold * C(0, -0.3, 0), line)
		block(list, wide + 0.07, 0.03, 0.1, fold * C(0, -0.08, 0), line)
	end
	for _, face in { { 0, w, d }, { 90, d, w }, { 180, w, d }, { 270, d, w } } do
		local count = math.max(math.round(face[2] / 0.34), 1)
		local wide = (face[2] + 0.16) / count
		for index = 1, count do
			pleat(A(0, rad(face[1]), 0) * C((index - (count + 1) / 2) * wide, bottom + 0.24, -face[3] / 2 - 0.07), wide, index)
		end
		-- The corner between this side and the next.
		pleat(A(0, rad(face[1]), 0) * C(face[2] / 2 + 0.07, bottom + 0.22, -face[3] / 2 - 0.07) * A(0, rad(-45), 0), 0.34, 0)
	end
	return list
end

local function skirt(size)
	return pleats(size, PLUM, PLUM_LIGHT, LINE)
end

-- Dark stockings with a small bow at the top, white frills, and chunky sneakers with pink laces.
local function stocking(size, from, to)
	local list = {}
	sleeve(list, size, from, to, 0.07, DUSK)
	return list
end

local function sneaker(list, size, bottom, tall)
	local w, d = size.X, size.Z
	local function piece(width, height, depth, x, y, z, color, turn)
		block(list, width, height, depth, C(x, bottom + y, z) * A(rad(turn or 0), 0, 0), color)
	end
	piece(w + 0.12, 0.13, d + 0.66, 0, 0.06, -0.14, DUSK)
	piece(w + 0.1, 0.12, d + 0.6, 0, 0.17, -0.14, SNOW)
	piece(w + 0.09, tall, d + 0.2, 0, 0.2 + tall / 2, 0.02, SNOW)
	piece(w + 0.08, tall * 0.62, 0.5, 0, 0.2 + tall * 0.31, -d / 2 - 0.16, SNOW)
	piece(w + 0.1, tall * 0.4, 0.2, 0, 0.2 + tall * 0.2, -d / 2 - 0.34, ROSE)
	piece(w + 0.11, tall * 0.5, 0.3, 0, 0.2 + tall * 0.35, d / 2 - 0.02, ROSE)
	piece(w * 0.44, 0.06, 0.5, 0, 0.24 + tall * 0.66, -d / 2 - 0.12, DUSK, -8)
	for step = 0, 2 do
		piece(w * 0.56, 0.05, 0.07, 0, 0.29 + tall * 0.66 + step * 0.02, -d / 2 - 0.26 + step * 0.14, ROSE)
	end
	bow(list, C(0, bottom + 0.3 + tall * 0.9, -d / 2 - 0.14) * A(rad(-20), 0, 0), 0.62, ROSE, DEEP_ROSE)
end

local function frill(list, size, y)
	for index = 1, 12 do
		local angle = index / 12 * 2 * math.pi
		local x, z = math.sin(angle), math.cos(angle)
		local reach = 1 / math.max(math.abs(x), math.abs(z)) -- out to the edge of a box
		block(list, 0.34, 0.13, 0.1, C(x * reach * (size.X / 2 + 0.08), y, z * reach * (size.Z / 2 + 0.08)) * A(0, angle, 0) * A(rad(if index % 2 == 0 then 24 else 10), 0, 0), if index % 2 == 0 then SNOW else SHADE)
	end
end

local function stockingTop(size)
	local list = stocking(size, 0, 0.42)
	sleeve(list, size, 0.37, 0.42, 0.11, ROSE)
	bow(list, C(0, size.Y * -0.1, -size.Z / 2 - 0.1), 0.42, ROSE, DEEP_ROSE)
	return list
end

local function stockingLow(size)
	local list = stocking(size, 0, 1)
	frill(list, size, size.Y * -0.34)
	return list
end

local function shoe(size)
	local list = {}
	sneaker(list, size, -size.Y / 2 - 0.03, size.Y + 0.22)
	return list
end

local function wholeSneakerLeg(size)
	local list = stocking(size, 0.2, 0.7)
	sleeve(list, size, 0.67, 0.7, 0.11, ROSE)
	frill(list, size, size.Y * -0.24)
	sneaker(list, size, -size.Y / 2 - 0.03, 0.36)
	return list
end

local function shorts(size)
	return stocking(size, 0.4, 1)
end

-- The second set: a black hoodie with neon marks, a skirt with a chain, striped stockings and tall buckled boots.
local BLACK_CLOTH, BLACK_SOFT, VIOLET, NEON_PINK, METAL = hex("1f1b27"), hex("393145"), hex("9a5cf0"), hex("ff62c0"), hex("cfd2de")

local function cross(list, at, across, color)
	for _, turn in { 45, -45 } do
		block(list, across * 0.22, across, 0.03, at * A(0, 0, rad(turn)), color)
	end
end

local function nightHoodie(size)
	local list = {}
	local w, h, front, back = size.X, size.Y, -size.Z / 2 - 0.08, size.Z / 2 + 0.08
	sleeve(list, size, 0, 1, 0.14, BLACK_CLOTH)
	sleeve(list, size, 0, 0.1, 0.2, BLACK_SOFT)
	block(list, 0.06, h, 0.05, C(0, 0, front), METAL, { shine = 0.2 }) -- the zip
	plate(list, 0.16, 0.05, C(0, -h * 0.34, front - 0.03), METAL, { shine = 0.3 })
	block(list, w * 0.66, h * 0.3, 0.09, C(0, -h * 0.24, front), BLACK_SOFT) -- one big pocket
	for _, side in { -1, 1 } do
		block(list, w * 0.2, h * 0.17, 0.12, C(side * w * 0.13, h * 0.44, front) * A(0, 0, rad(-side * 24)), BLACK_SOFT) -- the collar
		block(list, 0.07, h * 0.42, 0.05, C(side * w * 0.11, h * 0.16, front - 0.05), if side == 1 then VIOLET else NEON_PINK) -- the cords
		block(list, 0.09, 0.12, 0.07, C(side * w * 0.11, -h * 0.06, front - 0.05), METAL)
		block(list, 0.07, h * 0.24, 0.04, C(side * w * 0.3, -h * 0.24, front - 0.05) * A(0, 0, rad(side * 20)), if side == 1 then VIOLET else NEON_PINK, { glow = true })
		plate(list, 0.13, 0.05, C(side * w * 0.34, -h * 0.4, front - 0.05), METAL, { shine = 0.3 })
	end
	-- A small bat on one side, a dripping cat on the other.
	local bat = C(w * 0.3, h * 0.24, front - 0.01)
	block(list, 0.1, 0.14, 0.04, bat, VIOLET, { glow = true })
	for _, side in { -1, 1 } do
		triangle(list, (bat * C(side * 0.03, 0.06, 0)).Position, (bat * C(side * 0.28, 0.1, 0)).Position, (bat * C(side * 0.12, -0.1, 0)).Position, 0.04, VIOLET, { glow = true })
	end
	local cat = C(-w * 0.3, h * 0.2, front - 0.01)
	block(list, 0.36, 0.24, 0.03, cat, NEON_PINK, { glow = true })
	block(list, 0.29, 0.17, 0.04, cat, BLACK_CLOTH)
	for _, side in { -1, 1 } do
		block(list, 0.1, 0.1, 0.03, cat * C(side * 0.13, 0.13, 0) * A(0, 0, rad(45)), NEON_PINK, { glow = true })
		block(list, 0.05, 0.05, 0.05, cat * C(side * 0.07, 0.01, 0), NEON_PINK, { glow = true })
		block(list, 0.04, 0.16 + side * 0.05, 0.03, cat * C(side * 0.1, -0.2, 0), NEON_PINK, { glow = true })
	end
	-- On the back a star between two crosses.
	for turn = 0, 2 do
		block(list, 0.08, 0.46, 0.04, C(0, -h * 0.04, back) * A(0, 0, rad(turn * 60)), VIOLET, { glow = true })
	end
	cross(list, C(-w * 0.24, h * 0.08, back), 0.24, NEON_PINK)
	cross(list, C(w * 0.24, h * 0.08, back), 0.24, NEON_PINK)
	block(list, w * 0.66, h * 0.24, 0.24, C(0, h * 0.4, back + 0.08) * A(rad(-14), 0, 0), BLACK_SOFT)
	return list
end

-- The older kind of character has one block for the whole arm, so there the sleeve ends higher.
local function nightArm(side, upper, lower)
	return function(size)
		local list = {}
		local x = side * (size.X / 2 + (if lower then 0.15 else 0.1))
		local cuff = if upper and lower then 0.18 else 0.06
		sleeve(list, size, if lower then cuff else 0, 1, if lower then 0.24 else 0.16, BLACK_CLOTH)
		for _, z in { -0.2, 0.2 } do -- two stripes down the outside
			block(list, 0.05, size.Y * (if lower then 0.8 else 1), 0.09, C(x, size.Y * (if lower then 0.08 else 0), z * size.Z), if z < 0 then VIOLET else NEON_PINK, { glow = true })
		end
		if upper then
			local y = size.Y * (if lower then 0.3 else 0.05)
			block(list, size.X + 0.3, 0.12, size.Z + 0.3, C(0, y, 0), BLACK_SOFT) -- a strap with a ring
			block(list, 0.05, 0.2, 0.22, C(side * (size.X / 2 + 0.17), y, 0), METAL, { shine = 0.3 })
		end
		if lower then
			sleeve(list, size, cuff - 0.06, cuff + 0.08, 0.14, BLACK_SOFT)
			cross(list, C(0.05, -size.Y * 0.05, -size.Z / 2 - 0.13), 0.3, NEON_PINK)
			block(list, 0.06, 0.34, 0.03, C(-0.2, size.Y * 0.1, -size.Z / 2 - 0.13) * A(0, 0, rad(-24)), VIOLET)
			block(list, 0.06, 0.34, 0.03, C(0.28, size.Y * 0.1, -size.Z / 2 - 0.13) * A(0, 0, rad(24)), VIOLET)
		end
		return list
	end
end

local function chainSkirt(size)
	local list = pleats(size, BLACK_CLOTH, BLACK_SOFT, VIOLET)
	local bottom, front = -size.Y / 2, -size.Z / 2
	block(list, size.X + 0.24, 0.13, size.Z + 0.24, C(0, bottom + 0.3, 0), BLACK_CLOTH)
	for step = -3, 3 do -- studs on the belt
		block(list, 0.08, 0.08, 0.05, C(step * size.X * 0.14, bottom + 0.3, front - 0.13) * A(0, 0, rad(45)), METAL, { shine = 0.3 })
	end
	for link = 0, 8 do -- a chain that hangs in a bow from the belt
		local along = link / 8
		block(list, 0.15, 0.07, 0.05, C(-size.X * (0.02 + along * 0.4), bottom + 0.22 - math.sin(along * math.pi) * 0.42, front - 0.24 - math.sin(along * math.pi) * 0.14) * A(0, 0, rad(math.cos(along * math.pi) * 50)), METAL, { shine = 0.3 })
	end
	local charm = C(-size.X * 0.22, bottom - 0.42, front - 0.42)
	block(list, 0.06, 0.26, 0.05, charm, METAL, { shine = 0.3 })
	block(list, 0.17, 0.06, 0.05, charm * C(0, 0.04, 0), METAL, { shine = 0.3 })
	return list
end

-- White and black rings from one share of the height to another.
local function striped(list, size, from, to, count)
	for index = 0, count - 1 do
		local low, high = from + (to - from) * index / count, from + (to - from) * (index + 1) / count
		sleeve(list, size, low, high, if index % 2 == 0 then 0.09 else 0.07, if index % 2 == 0 then BLACK_CLOTH else SNOW)
	end
end

-- A strap around a leg with a buckle in front.
local function strap(list, size, y, more, color)
	block(list, size.X + more, 0.12, size.Z + more, C(0, y, 0), color)
	block(list, 0.24, 0.2, 0.05, C(0, y, -size.Z / 2 - more / 2 - 0.01), METAL, { shine = 0.3 })
	block(list, 0.13, 0.09, 0.06, C(0, y, -size.Z / 2 - more / 2 - 0.012), BLACK_CLOTH)
end

local function stomperShaft(list, size, from, to)
	sleeve(list, size, from, to, 0.18, BLACK_CLOTH)
	sleeve(list, size, to - 0.05, to, 0.24, BLACK_SOFT)
	for _, share in { 0.35, 0.75 } do
		strap(list, size, size.Y * (from + (to - from) * share - 0.5), 0.24, BLACK_SOFT)
	end
end

-- The thick sole takes most of the foot's height.
local function stomperSole(list, size, bottom)
	local w, d = size.X, size.Z
	block(list, w + 0.13, 0.26, d + 0.6, C(0, bottom + 0.13, -0.16), BLACK_SOFT)
	block(list, w + 0.14, 0.05, d + 0.62, C(0, bottom + 0.25, -0.16), VIOLET)
	block(list, w + 0.1, 0.2, d + 0.5, C(0, bottom + 0.36, -0.14), BLACK_CLOTH)
	block(list, w * 0.8, 0.12, 0.4, C(0, bottom + 0.48, -d / 2 - 0.14) * A(rad(-14), 0, 0), BLACK_CLOTH, { shine = 0.12 })
	for link = -2, 2 do -- a chain over the toes
		block(list, 0.15, 0.06, 0.06, C(link * 0.17, bottom + 0.5 - math.abs(link) * 0.03, -d / 2 - 0.3) * A(0, 0, rad(-link * 12)), METAL, { shine = 0.3 })
	end
end

-- The third set: a short white jacket over a black suit with lime lines, leggings with round knee joints, and boots with fins.
local SUIT, SUIT_LIGHT, LIME, PANEL, PANEL_DARK = hex("1b1c21"), hex("34363f"), hex("b6f22e"), hex("f6f6f8"), hex("d2d4dc")

local function runnerJacket(size)
	local list = {}
	local w, h, front, back = size.X, size.Y, -size.Z / 2 - 0.06, size.Z / 2 + 0.06
	sleeve(list, size, 0, 1, 0.08, SUIT)
	block(list, 0.06, h, 0.03, C(0, 0, front), LIME, { glow = true })
	for _, side in { -1, 1 } do
		block(list, 0.045, h * 0.42, 0.03, C(side * w * 0.2, -h * 0.29, front) * A(0, 0, rad(side * 12)), LIME, { glow = true })
		block(list, w * 0.33, h * 0.62, 0.14, C(side * w * 0.36, h * 0.2, front - 0.04), PANEL)
		block(list, w * 0.33, 0.1, 0.16, C(side * w * 0.36, -h * 0.1, front - 0.04), PANEL_DARK)
		block(list, w * 0.16, h * 0.62, size.Z + 0.26, C(side * w * 0.45, h * 0.2, 0), PANEL)
		block(list, w * 0.24, h * 0.17, 0.2, C(side * w * 0.21, h * 0.45, front - 0.03) * A(0, 0, rad(-side * 26)), PANEL_DARK)
		-- Straps that hang below the jacket, with clips.
		block(list, 0.12, h * 0.74, 0.05, C(side * w * 0.27, h * 0.1, front - 0.13), SUIT_LIGHT)
		block(list, 0.17, 0.13, 0.08, C(side * w * 0.27, h * 0.2, front - 0.14), METAL, { shine = 0.2 })
		block(list, 0.16, 0.16, 0.08, C(side * w * 0.27, -h * 0.29, front - 0.13), METAL, { shine = 0.2 })
		block(list, 0.13, h * 0.7, 0.05, C(side * w * 0.24, h * 0.06, back + 0.14), SUIT_LIGHT)
		block(list, 0.16, 0.16, 0.08, C(side * w * 0.24, -h * 0.3, back + 0.14), METAL, { shine = 0.2 })
	end
	block(list, w + 0.1, h * 0.62, 0.14, C(0, h * 0.2, back + 0.04), PANEL)
	block(list, w + 0.12, 0.1, 0.16, C(0, -h * 0.1, back + 0.04), PANEL_DARK)
	block(list, w * 0.6, h * 0.24, 0.26, C(0, h * 0.4, back + 0.16) * A(rad(-14), 0, 0), PANEL_DARK)
	for _, turn in { 1, -1 } do -- an arrow of light on the back
		block(list, 0.07, 0.36, 0.03, C(turn * 0.12, h * 0.12, back + 0.12) * A(0, 0, rad(turn * 45)), LIME, { glow = true })
	end
	return list
end

local function runnerArm(side, upper, lower)
	return function(size)
		local list = {}
		local both = upper and lower
		sleeve(list, size, if both then 0.24 elseif lower then 0.1 else 0, 1, if lower then 0.24 else 0.16, PANEL)
		local x = side * (size.X / 2 + (if lower then 0.13 else 0.09))
		if upper then -- two patches on the outside
			local y = size.Y * (if both then 0.3 else 0.12)
			block(list, 0.04, 0.34, 0.5, C(x, y, 0), SUIT)
			block(list, 0.05, 0.05, 0.36, C(x, y + 0.08, 0), LIME, { glow = true })
			block(list, 0.05, 0.05, 0.24, C(x, y - 0.06, 0.06), LIME, { glow = true })
			block(list, 0.04, 0.24, 0.5, C(x, y - 0.38, 0), SUIT)
			block(list, 0.05, 0.13, 0.13, C(x, y - 0.38, 0) * A(rad(45), 0, 0), LIME, { glow = true })
		end
		if lower then
			local y = size.Y * (if both then -0.12 else 0)
			block(list, size.X + 0.3, 0.2, size.Z + 0.3, C(0, y, 0), SUIT_LIGHT)
			block(list, 0.05, 0.14, 0.3, C(side * (size.X / 2 + 0.16), y, 0), METAL, { shine = 0.2 })
			sleeve(list, size, if both then 0.18 else 0, if both then 0.25 else 0.12, 0.12, PANEL_DARK)
		end
		if both then
			sleeve(list, size, 0, 0.18, 0.07, SUIT)
		end
		return list
	end
end

local function runnerGlove(size)
	local list = {}
	sleeve(list, size, 0, 1, 0.07, SUIT)
	block(list, size.X * 0.5, 0.05, 0.03, C(0, 0, -size.Z / 2 - 0.045), LIME, { glow = true })
	return list
end

local function runnerHips(size)
	local list = {}
	local bottom = -size.Y / 2
	block(list, size.X + 0.08, 0.42, size.Z + 0.08, C(0, bottom + 0.2, 0), SUIT)
	block(list, size.X + 0.16, 0.14, size.Z + 0.16, C(0, bottom + 0.28, 0), SUIT_LIGHT)
	block(list, 0.3, 0.2, 0.06, C(0, bottom + 0.28, -size.Z / 2 - 0.09), METAL, { shine = 0.2 })
	return list
end

-- A line down the front and one down the outside. knee and band are heights from the middle, if this part has them.
local function runnerLeg(side, from, knee, band)
	return function(size)
		local list = {}
		sleeve(list, size, from, 1, 0.08, SUIT)
		local long, y = size.Y * (1 - from), size.Y * from / 2
		block(list, 0.05, long, 0.03, C(side * 0.14, y, -size.Z / 2 - 0.045), LIME, { glow = true })
		block(list, 0.03, long, 0.05, C(side * (size.X / 2 + 0.045), y, 0), LIME, { glow = true })
		if knee then
			local at = C(0, size.Y * knee, -size.Z / 2 - 0.08)
			block(list, 0.56, 0.42, 0.1, at, SUIT_LIGHT)
			for _, turn in { 1, -1 } do
				block(list, 0.42, 0.045, 0.03, at * C(0, turn * 0.2, -0.05), LIME, { glow = true })
			end
			plate(list, 0.32, 0.08, C(side * (size.X / 2 + 0.07), size.Y * knee, 0) * A(0, rad(90), 0), SUIT_LIGHT)
			plate(list, 0.18, 0.12, C(side * (size.X / 2 + 0.07), size.Y * knee, 0) * A(0, rad(90), 0), METAL, { shine = 0.2 })
		end
		if band then
			strap(list, size, size.Y * band, 0.16, SUIT_LIGHT)
		end
		return list
	end
end

local function finBoot(side)
	return function(list, size, bottom, tall)
		local w, d = size.X, size.Z
		block(list, w + 0.12, 0.13, d + 0.56, C(0, bottom + 0.07, -0.14), SUIT)
		block(list, w + 0.1, 0.24, d + 0.5, C(0, bottom + 0.24, -0.12), PANEL)
		block(list, w + 0.12, 0.2, 0.24, C(0, bottom + 0.22, -d / 2 - 0.3), SUIT_LIGHT)
		block(list, w + 0.1, tall, d + 0.12, C(0, bottom + 0.3 + tall / 2, 0.02), PANEL)
		block(list, w + 0.14, 0.12, d + 0.16, C(0, bottom + 0.3 + tall, 0.02), SUIT)
		block(list, w + 0.15, 0.05, d + 0.17, C(0, bottom + 0.22 + tall, 0.02), LIME, { glow = true })
		for step = 0, 1 do
			block(list, w + 0.13, 0.13, 0.3, C(0, bottom + 0.42 + step * tall * 0.45, -d / 2 - 0.02 + step * 0.03) * A(rad(-14), 0, 0), PANEL_DARK)
		end
		for step = 0, 1 do -- round joints on the outside
			local at = C(side * (w / 2 + 0.08), bottom + 0.34 + step * tall * 0.6, 0.12) * A(0, rad(90), 0)
			plate(list, 0.32, 0.08, at, METAL, { shine = 0.15 })
			plate(list, 0.18, 0.12, at, SUIT)
		end
		-- Two fins behind, sharp and swept back.
		for step = 0, 1 do
			local base = V(side * (w / 2 - 0.12), bottom + 0.28 + step * 0.28, d / 2 + 0.05)
			triangle(list, base, base + V(0, 0.24, 0), base + V(side * 0.12, 0.42 + step * 0.16, 0.46 + step * 0.1), 0.07, LIME, { glow = true })
		end
	end
end

local worn = AccessoryLooks.Outfits
worn.Outfit_NightBat = { { "UpperTorso", V(2, 1.6, 1), V(0, -0.8, 0), nightHoodie }, { "Torso", nil, nil, nightHoodie } }
worn.Legs_ChainPlaid = { { "LowerTorso", V(2, 0.4, 1), V(0, -1.8, 0), chainSkirt }, { "Torso", nil, nil, chainSkirt } }
worn.Feet_MoonStompers = {}
worn.Outfit_SignalRunner = { { "UpperTorso", V(2, 1.6, 1), V(0, -0.8, 0), runnerJacket }, { "Torso", nil, nil, runnerJacket } }
worn.Legs_SignalRunner = { { "LowerTorso", V(2, 0.4, 1), V(0, -1.8, 0), runnerHips }, { "Torso", nil, nil, runnerHips } }
worn.Feet_FinBoots = {}
worn.Outfit_RibbonHoodie = {
	{ "UpperTorso", V(2, 1.6, 1), V(0, -0.8, 0), hoodie }, { "LowerTorso", V(2, 0.4, 1), V(0, -1.8, 0), hoodieHem }, { "Torso", nil, nil, hoodie },
}
worn.Legs_PlumPlaid = { { "LowerTorso", V(2, 0.4, 1), V(0, -1.8, 0), skirt }, { "Torso", nil, nil, skirt } }
worn.Feet_RibbonKicks = {}
for _, side in { { "Left", -1 }, { "Right", 1 } } do
	local name, way = side[1], side[2]
	for id, entries in {
		Outfit_RibbonHoodie = {
			{ "UpperArm", V(1, 1.17, 1), V(1.5, -0.5, 0), hoodieArm(way, true, false) }, { "LowerArm", V(1, 1.05, 1), V(1.5, -1.35, 0), hoodieArm(way, false, true) }, { " Arm", nil, nil, hoodieArm(way, true, true) },
		},
		Legs_PlumPlaid = { { "UpperLeg", V(1, 1.2, 1), V(0.5, -2.45, 0), shorts }, { " Leg", nil, nil, function(size)
			return stocking(size, 0.66, 1)
		end } },
		Outfit_NightBat = {
			{ "UpperArm", V(1, 1.17, 1), V(1.5, -0.5, 0), nightArm(way, true, false) }, { "LowerArm", V(1, 1.05, 1), V(1.5, -1.35, 0), nightArm(way, false, true) }, { " Arm", nil, nil, nightArm(way, true, true) },
		},
		Legs_ChainPlaid = { { "UpperLeg", V(1, 1.2, 1), V(0.5, -2.45, 0), shorts }, { " Leg", nil, nil, function(size)
			return stocking(size, 0.66, 1)
		end } },
		Feet_MoonStompers = {
			{ "UpperLeg", V(1, 1.2, 1), V(0.5, -2.45, 0), function(size)
				local list = {}
				striped(list, size, 0, 0.44, 3)
				return list
			end }, { "LowerLeg", V(1, 1.2, 1), V(0.5, -3.3, 0), function(size)
				local list = {}
				striped(list, size, 0.4, 1, 4)
				stomperShaft(list, size, 0, 0.45)
				return list
			end }, { "Foot", V(1, 0.3, 1), V(0.5, -4.0, 0), function(size)
				local list = {}
				stomperSole(list, size, -size.Y / 2 - 0.03)
				return list
			end }, { " Leg", nil, nil, function(size)
				local list = {}
				striped(list, size, 0.36, 0.72, 5)
				stomperShaft(list, size, 0.12, 0.38)
				stomperSole(list, size, -size.Y / 2 - 0.03)
				return list
			end },
		},
		Outfit_SignalRunner = {
			{ "UpperArm", V(1, 1.17, 1), V(1.5, -0.5, 0), runnerArm(way, true, false) }, { "LowerArm", V(1, 1.05, 1), V(1.5, -1.35, 0), runnerArm(way, false, true) },
			{ "Hand", V(1, 0.3, 1), V(1.5, -1.95, 0), runnerGlove }, { " Arm", nil, nil, runnerArm(way, true, true) },
		},
		Legs_SignalRunner = {
			{ "UpperLeg", V(1, 1.2, 1), V(0.5, -2.45, 0), runnerLeg(way, 0, nil, 0.1) }, { "LowerLeg", V(1, 1.2, 1), V(0.5, -3.3, 0), runnerLeg(way, 0, 0.34) }, { " Leg", nil, nil, runnerLeg(way, 0.1, 0.02, 0.26) },
		},
		Feet_FinBoots = {
			{ "LowerLeg", V(1, 1.2, 1), V(0.5, -3.3, 0), function(size)
				local list = {}
				sleeve(list, size, 0, 0.3, 0.13, PANEL)
				sleeve(list, size, 0.3, 0.38, 0.17, SUIT)
				sleeve(list, size, 0.22, 0.26, 0.15, LIME)
				return list
			end }, { "Foot", V(1, 0.3, 1), V(0.5, -4.0, 0), function(size)
				local list = {}
				finBoot(way)(list, size, -size.Y / 2 - 0.03, 0.36)
				return list
			end }, { " Leg", nil, nil, function(size)
				local list = {}
				finBoot(way)(list, size, -size.Y / 2 - 0.03, 0.36)
				return list
			end },
		},
		Feet_RibbonKicks = {
			{ "UpperLeg", V(1, 1.2, 1), V(0.5, -2.45, 0), stockingTop }, { "LowerLeg", V(1, 1.2, 1), V(0.5, -3.3, 0), stockingLow }, { "Foot", V(1, 0.3, 1), V(0.5, -4.0, 0), shoe }, { " Leg", nil, nil, wholeSneakerLeg },
		},
	} do
		for _, entry in entries do
			table.insert(worn[id], { name .. entry[1], entry[2], entry[3] and entry[3] * V(way, 1, 1), entry[4] })
		end
	end
end

-- A black hooded coat with violet cords, a burning seal on the chest and two charms on straps.
local COAT, COAT_SOFT, COAT_EDGE, CORD_VIOLET, SEAL = hex("18171d"), hex("2b2933"), hex("565261"), hex("6f57c9"), hex("55e0f5")
local function charm(list, at) -- a small tablet with a sign of light on it
	block(list, 0.28, 0.52, 0.06, at, COAT_EDGE)
	block(list, 0.2, 0.44, 0.08, at, COAT)
	for step = -1, 1 do
		block(list, 0.09, 0.09, 0.1, at * C(0, step * 0.12, 0) * A(0, 0, rad(45)), SEAL, { glow = true })
	end
	block(list, 0.05, 0.3, 0.04, at * C(0, 0.38, 0), CORD_VIOLET)
end
local function foxCoat(size)
	local list = {}
	local w, h, front, back = size.X, size.Y, -size.Z / 2 - 0.08, size.Z / 2 + 0.08
	sleeve(list, size, 0, 1, 0.14, COAT)
	block(list, w * 0.34, h, 0.03, C(0, 0, front), COAT_SOFT)
	for _, side in { -1, 1 } do
		block(list, w * 0.32, h * 1.02, 0.12, C(side * w * 0.36, 0, front - 0.03) * A(0, 0, rad(side * 3)), COAT)
		block(list, 0.05, h * 1.02, 0.14, C(side * w * 0.2, 0, front - 0.03) * A(0, 0, rad(side * 3)), COAT_EDGE)
		block(list, w * 0.62, 0.09, 0.05, C(0, -h * 0.24, front - 0.06) * A(0, 0, rad(side * 38)), COAT_EDGE) -- crossed straps
		block(list, w * 0.3, 0.12, size.Z + 0.3, C(side * w * 0.36, h * 0.42, 0) * A(0, 0, rad(side * -12)), COAT_SOFT)
		block(list, w * 0.2, h * 0.26, size.Z * 0.9, C(side * w * 0.3, h * 0.5, 0.05) * A(0, 0, rad(side * -28)), COAT_SOFT) -- the hood around the neck
		block(list, 0.06, h * 0.5, 0.05, C(side * w * 0.15, h * 0.1, front - 0.11), CORD_VIOLET)
		kite(list, C(side * w * 0.15, -h * 0.13, front - 0.11) * A(0, 0, rad(180)), 0.36, 0.14, 0.5, 0.06, CORD_VIOLET, SEAL)
		charm(list, C(side * w * 0.38, h * 0.02, front - 0.12))
	end
	-- The seal.
	local seal = C(0, h * 0.12, front - 0.12)
	plate(list, 0.44, 0.06, seal, COAT_EDGE, { shine = 0.15 })
	plate(list, 0.34, 0.08, seal, COAT)
	kite(list, seal * C(0, -0.15, -0.04), 0.3, 0.16, 0.4, 0.04, SEAL, SEAL, { glow = true })
	for turn = 0, 3 do
		kite(list, seal * A(0, 0, rad(turn * 90)) * C(0, 0.18, 0), 0.22, 0.13, 0.3, 0.05, COAT_EDGE)
	end
	block(list, w * 0.74, h * 0.36, 0.3, C(0, h * 0.38, back + 0.1) * A(rad(-14), 0, 0), COAT_SOFT)
	block(list, w * 0.5, h * 0.24, 0.2, C(0, h * 0.18, back + 0.16) * A(rad(-20), 0, 0), COAT)
	kite(list, C(0, -h * 0.42, back), 0.72, 0.4, 0.4, 0.04, CORD_VIOLET, SEAL, { glow = true })
	return list
end

-- The coat goes on to the knees, open in front.
local function foxHem(size)
	local list = {}
	local w, d, top = size.X, size.Z, size.Y / 2
	local function panel(at, wide)
		at = at * A(rad(9), 0, 0)
		block(list, wide, 1.7, 0.1, at * C(0, -0.82, 0), COAT)
		block(list, wide + 0.02, 0.07, 0.12, at * C(0, -1.56, 0), CORD_VIOLET)
	end
	sleeve(list, size, 0, 1, 0.12, COAT_SOFT)
	panel(A(0, rad(180), 0) * C(-w * 0.27, top, -d / 2 - 0.12), w * 0.52)
	panel(A(0, rad(180), 0) * C(w * 0.27, top, -d / 2 - 0.12), w * 0.52)
	for _, side in { -1, 1 } do
		panel(A(0, rad(side * -90), 0) * C(0, top, -w / 2 - 0.12), d + 0.24)
		panel(C(side * w * 0.4, top, -d / 2 - 0.12), w * 0.26)
	end
	block(list, w + 0.18, 0.14, d + 0.18, C(0, top - 0.16, 0), COAT_EDGE)
	return list
end

-- Wide sleeves with a line of light at the hem.
local function foxArm(side, upper, lower)
	return function(size)
		local list = {}
		if upper then
			sleeve(list, size, if lower then 0.5 else 0, 1, 0.16, COAT)
			block(list, 0.06, size.Y * (if lower then 0.3 else 0.6), size.Z * 0.5, C(side * (size.X / 2 + 0.09), size.Y * (if lower then 0.3 else 0.1), 0), COAT_SOFT)
			block(list, size.X + 0.22, 0.08, size.Z + 0.22, C(0, size.Y * (if lower then 0.24 else 0), 0), COAT_EDGE)
		end
		if lower then
			local from, to = if upper then 0.18 else 0.1, if upper then 0.52 else 1
			sleeve(list, size, from, to, 0.32, COAT)
			sleeve(list, size, from, from + 0.05, 0.36, CORD_VIOLET)
			for _, z in { -1, 1 } do
				kite(list, C(0, size.Y * (from + 0.06 - 0.5), z * (size.Z / 2 + 0.17)), size.Y * (to - from) * 0.7, 0.26, 0.35, 0.03, CORD_VIOLET, SEAL, { glow = true })
			end
		end
		return list
	end
end
AccessoryLooks.Outfits.Outfit_Foxfire = {
	{ "UpperTorso", V(2, 1.6, 1), V(0, -0.8, 0), foxCoat }, { "LowerTorso", V(2, 0.4, 1), V(0, -1.8, 0), foxHem }, { "Torso", nil, nil, foxCoat },
}
for _, side in { { "Left", -1 }, { "Right", 1 } } do
	for _, entry in {
		{ "UpperArm", V(1, 1.17, 1), V(1.5, -0.5, 0), foxArm(side[2], true, false) }, { "LowerArm", V(1, 1.05, 1), V(1.5, -1.35, 0), foxArm(side[2], false, true) }, { " Arm", nil, nil, foxArm(side[2], true, true) },
	} do
		table.insert(AccessoryLooks.Outfits.Outfit_Foxfire, { side[1] .. entry[1], entry[2], entry[3] and entry[3] * V(side[2], 1, 1), entry[4] })
	end
end

return AccessoryLooks
