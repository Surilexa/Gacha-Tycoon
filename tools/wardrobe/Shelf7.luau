-- Clothes for the outfit shop, seventh shelf: the first eight sets again in the blocky style. They keep their ids, so that everyone who owns
-- one gets the new shape.
local Tailor, Basics, Shapes = require(script.Parent.Tailor), require(script.Parent.Shelf1), require(script.Parent.Shelf3)
local hex, V, C, A, rad = Color3.fromHex, Vector3.new, CFrame.new, CFrame.Angles, math.rad
local dark, light = Tailor.dark, Tailor.light
local sleeves, trousers, waistband = Basics.Sleeves, Basics.Trousers, Basics.Waistband
local SPARK, GEM = Shapes.Spark, Shapes.Gem
local STEEL, INK, SNOW = hex("dfe3ec"), hex("17171c"), hex("fdfcfb")

local Clothes = {}

-- A pleated skirt with stripes above its hem.
local function pleated(color, how)
	how = how or {}
	return {
		LowerTorso = function(b)
			b:cover(0.04, how.under or dark(color, 0.3))
			b:drape(-(how.long or 0.92), 0.2, 0.085, color, { flare = how.flare or 0.36, waves = how.count or 24, deep = 0.045, pleats = true, start = 0.06, curve = 1.5, lining = how.lining or dark(color, 0.35), pattern = how.pattern, bands = how.bands })
			b:wrap(0.05, 0.2, 0.105, how.waist or dark(color, 0.1))
			if how.more then
				how.more(b)
			end
		end,
	}
end

-- The outline of an oval, a little boxy when power is over 2.
local function oval(x, y, power)
	local line = {}
	for index = 0, 27 do
		local angle = index / 28 * math.pi * 2
		local c, s = math.cos(angle), math.sin(angle)
		table.insert(line, x * math.sign(c) * math.abs(c) ^ (2 / power))
		table.insert(line, y * math.sign(s) * math.abs(s) ^ (2 / power))
	end
	return line
end

-- A sock in thick rolls, from the ankle up to top.
local function slouch(b, top, color, shade, lift)
	local rolls = math.round((top + 0.5) / 0.17)
	for index = 0, rolls - 1 do
		local y = -0.5 + index * 0.17
		b:wrap(y, y + 0.2, (lift or 0.1) + (if index % 2 == 0 then 0.02 else 0), if index % 2 == 0 then color else shade, { round = 0.26, rim = 0.08, belly = 0.02 })
	end
	b:ribs(top, top + 0.13, lift or 0.1, color, 9)
end

-- A line of round lace along a hem on hanging cloth.
local function hemDots(b, step, bottom, top, lift, flare, size, color, share)
	for _, name in { "front", "back", "out", "in" } do
		local _, wide = b:face(name)
		wide += (lift + flare) * 2
		local count = math.round(wide / step)
		for index = 1, count do
			Tailor.plate(b.list, size, 0.03, b:onDrape(name, ((index - 0.5) / count - 0.5) * wide, share or 0.94, bottom, top, lift, flare, 0.05), color)
		end
	end
end

-- Sugar bunny ------------------------------------------------------------------------------------------------
do
	local PINK, MINT, BUTTER, LILAC, CREAM = hex("f7a8cf"), hex("8fe3d4"), hex("ffe9a8"), hex("d6b6f0"), hex("fff8f4")
	Clothes.Outfit_SugarPuff = sleeves({
		UpperTorso = function(b)
			-- Four wide stripes of sorbet, one above the other.
			b:cover(0.12, PINK)
			b:folds(-0.76, 0.5, 0.28, 0.034, 5)
			b:wrap(-0.42, 0.0, 0.15, BUTTER)
			b:folds(-0.38, -0.04, 0.24, 0.024, 7)
			b:wrap(0.0, 0.4, 0.155, MINT)
			b:folds(0.04, 0.36, 0.24, 0.024, 9)
			for _, y in { -0.42, 0.0, 0.4 } do
				b:wrap(y - 0.02, y + 0.02, 0.17, CREAM)
			end
			-- A bunny pocket in front.
			b:shape("front", 0, -0.42, { -0.52, -0.3, 0.52, -0.3, 0.52, 0.0, 0.34, 0.3, -0.34, 0.3, -0.52, 0.0 }, 0.19, light(PINK, 0.25), { deep = 0.06, edge = CREAM })
			for _, x in { -1, 1 } do
				b:line("front", { x * 0.52, -0.42, x * 0.35, -0.13 }, 0.05, 0.2, CREAM)
				b:shape("front", x * 0.1, -0.22, { -0.05, -0.02, -0.065, 0.14, 0, 0.24, 0.065, 0.14, 0.05, -0.02 }, 0.215, CREAM, { turn = -x * 10 })
				b:shape("front", x * 0.105, -0.2, { -0.022, 0, -0.03, 0.1, 0, 0.16, 0.03, 0.1, 0.022, 0 }, 0.23, PINK, { turn = -x * 10, deep = 0.03 })
				b:button("front", x * 0.075, -0.33, 0.045, 0.245, hex("7a4a62"))
			end
			b:button("front", 0, -0.36, 0.3, 0.225, CREAM)
			b:heart("front", 0, -0.385, 0.25, 0, 0.055, PINK)
			b:cords(0.24, 0.66, 0.4, 0.16, CREAM, BUTTER)
			b:star("front", 0.62, 0.2, 0.17, 10, 0.2, BUTTER, 5, 0.5, 0.04)
			b:heart("front", -0.62, 0.2, 0.17, -8, 0.18, PINK)
			b:hood(LILAC, PINK, CREAM, { wide = 0.36 })
			for _, x in { -1, 1 } do -- ears on the hood
				b:tube({ V(x * 0.26, 0.66, 0.98), V(x * 0.36, 0.46, 1.14), V(x * 0.44, 0.1, 1.06), V(x * 0.46, -0.24, 0.86) }, { 0.16, 0.26, 0.3, 0.1 }, LILAC, { sides = 12, flat = 0.45, steps = 6 })
				b:tube({ V(x * 0.37, 0.4, 1.2), V(x * 0.44, 0.1, 1.14), V(x * 0.46, -0.12, 1.0) }, { 0.08, 0.17, 0.06 }, PINK, { sides = 10, flat = 0.2, steps = 5 })
			end
		end,
		LowerTorso = waistband(PINK, LILAC, 0.18),
	}, LILAC, PINK, 0.14, function(b, side, isLower)
		if isLower then
			b:wrap(-0.02, 0.16, 0.24, BUTTER)
			b:wrap(-0.05, -0.01, 0.25, CREAM)
			b:wrap(0.15, 0.19, 0.25, CREAM)
			b:heart("out", 0, 0.36, 0.25, 0, 0.18, PINK)
		else
			b:wrap(-0.3, -0.02, 0.2, MINT)
			b:wrap(-0.33, -0.29, 0.215, CREAM)
			b:wrap(-0.03, 0.01, 0.215, CREAM)
			b:star("out", 0, 0.24, 0.2, 0, 0.22, BUTTER, 5, 0.5, 0.04)
		end
	end, { belly = 0.03 })

	Clothes.Legs_SugarPleats = pleated(PINK, { bands = { { 0.05, 0.04, CREAM }, { 0.13, 0.03, MINT } }, waist = light(PINK, 0.3), more = function(b)
		b:bow("front", 0.66, 0.12, 0.16, 0, 0.36, MINT, hex("5cc4b2"))
		b:heart("front", 0.66, 0.12, 0.23, 0, 0.1, BUTTER)
		Tailor.chain(b.list, { V(-0.9, 0.06, -0.66), V(-0.7, -0.14, -0.72), V(-0.42, -0.14, -0.72), V(-0.24, 0.06, -0.66) }, 0.06, BUTTER)
	end })

	Clothes.Feet_SugarStripes = {
		UpperLeg = function(b)
			b:ribs(-0.36, -0.22, 0.05, CREAM, 9)
			b:wrap(-0.62, -0.36, 0.035, MINT)
			b:bow("front", 0, -0.29, 0.1, 0, 0.3, PINK, hex("e87fb2"))
		end,
		LowerLeg = function(b)
			for index = 0, 6 do
				local y = 0.61 - index * 0.17
				b:wrap(y - 0.17, y, if index % 2 == 0 then 0.055 else 0.06, if index % 2 == 0 then CREAM else MINT)
			end
			b:wrap(-0.62, -0.42, 0.09, PINK)
		end,
		Foot = function(b)
			b:shoe({ sole = CREAM, tread = MINT, upper = PINK, toe = CREAM, heel = MINT, side = LILAC, tongue = CREAM, lace = CREAM, tall = 0.46, thick = 0.2, bow = 0.36, tab = BUTTER })
			b:heart("out", 0, 0.24, 0.13, 0, 0.18, CREAM)
		end,
	}
end

-- Paw print --------------------------------------------------------------------------------------------------
do
	local MILK, SHADE, COCOA, PINK, BLACK = hex("faf7f4"), hex("e4ddd8"), hex("4a3a38"), hex("f3a9b8"), hex("2c2a30")
	Clothes.Outfit_PawHoodie = sleeves({
		UpperTorso = function(b)
			b:cover(0.12, MILK)
			b:folds(-0.76, -0.2, 0.28, 0.034, 5)
			-- A big cat face with round cheeks, whiskers and pink ears.
			local at = b:at("front", 0, 0.06, 0.15)
			for _, x in { -1, 1 } do
				Tailor.special(b.list, "shape", at * C(x * 0.3, 0.24, 0), COCOA, { points = { -0.17, -0.06, 0.17, -0.06, x * 0.1, 0.23 }, deep = 0.05 })
				Tailor.special(b.list, "shape", at * C(x * 0.305, 0.235, -0.02), PINK, { points = { -0.09, -0.04, 0.1, -0.04, x * 0.065, 0.13 }, deep = 0.05 })
			end
			b:shape("front", 0, 0.0, oval(0.5, 0.31, 2.5), 0.175, hex("fffdfa"), { edge = COCOA, deep = 0.06 })
			b:shape("front", -0.2, 0.14, { -0.2, 0.15, 0.1, 0.15, 0.13, -0.02, -0.04, -0.12, -0.22, -0.02 }, 0.19, hex("c99a72"), { deep = 0.03 })
			for _, x in { -1, 1 } do
				b:cord("front", { x * 0.12, 0.03, x * 0.19, 0.09, x * 0.27, 0.03 }, 0.04, 0.2, COCOA)
				b:button("front", x * 0.33, -0.08, 0.13, 0.195, PINK)
				b:line("front", { x * 0.42, 0.0, x * 0.6, 0.04 }, 0.022, 0.2, COCOA)
				b:line("front", { x * 0.42, -0.08, x * 0.6, -0.09 }, 0.022, 0.2, COCOA)
				b:cord("front", { 0, -0.09, x * 0.05, -0.15, x * 0.12, -0.12 }, 0.032, 0.2, COCOA)
			end
			b:heart("front", 0, -0.06, 0.2, 0, 0.075, PINK)
			-- Paw prints that walk around the hem.
			for index, spot in { { "front", -0.72, -0.56, 20 }, { "front", -0.28, -0.42, -14 }, { "front", 0.2, -0.58, 12 }, { "front", 0.68, -0.4, -16 }, { "back", -0.6, -0.44, 16 }, { "back", -0.1, -0.56, -12 }, { "back", 0.44, -0.4, 18 } } do
				b:paw(spot[1], spot[2], spot[3], 0.15, spot[4], 0.25, if index % 3 == 0 then PINK else COCOA)
			end
			b:cords(0.46, 0.66, 0.24, 0.15, COCOA, PINK)
			b:hood(MILK, PINK, SHADE, { wide = 0.36 })
			for _, x in { -1, 1 } do
				Tailor.ear(b.list, C(x * 0.42, 0.62, 0.92) * A(0, math.pi, 0) * A(rad(-34), 0, rad(x * 26)), 0.4, 0.42, MILK, PINK, nil, 0.03)
			end
		end,
		LowerTorso = waistband(MILK, SHADE, 0.18),
	}, MILK, SHADE, 0.14, function(b, side, isLower)
		if isLower then
			b:paw("out", 0, 0.16, 0.25, side * 14, 0.3, COCOA)
		else
			b:cat("out", 0, 0.06, 0.2, 0, 0.34, BLACK, PINK)
		end
	end, { belly = 0.03 })

	Clothes.Legs_InkPleats = pleated(BLACK, { bands = { { 0.06, 0.035, MILK } }, waist = hex("3a3840"), more = function(b)
		b:hanging("front", -0.62, 0.1, 0.5, 0.08, 0.2, hex("3a3840"), STEEL, 6)
		b:cat("front", 0.6, 0.11, 0.15, 0, 0.2, STEEL, PINK)
	end })

	Clothes.Feet_PawRunners = {
		LowerLeg = function(b)
			slouch(b, -0.02, MILK, SHADE)
			b:wrap(-0.02, 0.02, 0.125, PINK)
			b:paw("out", 0, -0.2, 0.15, 0, 0.2, COCOA)
		end,
		Foot = function(b)
			b:shoe({ sole = MILK, tread = COCOA, upper = MILK, toe = COCOA, heel = COCOA, side = PINK, tongue = PINK, lace = COCOA, tall = 0.46, thick = 0.2, tab = PINK })
			b:paw("out", -0.02, 0.24, 0.13, 0, 0.24, COCOA)
			for _, x in { -1, 1 } do -- ears on the toes
				b:box(0.16, 0.12, 0.08, C(b.side * 0.045 + x * 0.26, 0.26, -0.72) * A(rad(-20), 0, rad(-x * 14)), COCOA)
			end
		end,
	}
end

-- Violet blossom ---------------------------------------------------------------------------------------------
local NIGHT, GILT, CRIMSON, LILAC, PETAL = hex("38194f"), hex("f0c65f"), hex("c81f4a"), hex("e9d8fb"), hex("ffd0e8")
do
	local MILK, VIOLET, PLUM = hex("fbf7ff"), hex("9a5bd0"), hex("5c2790")
	-- Blossoms strewn over a side: { x, y, size, turn, colour }.
	local function strew(b, name, lift, list)
		for _, spot in list do
			b:blossom(name, spot[1], spot[2], lift, spot[4], spot[3], spot[5], GILT)
		end
	end
	local function strewn(b, name, bottom, top, lift, flare, list, wide)
		for _, spot in list do
			Tailor.blossom(b.list, b:onDrape(name, spot[1], spot[2], bottom, top, lift, flare, 0.055) * A(0, 0, rad(spot[4])), spot[3], spot[5], GILT)
		end
	end
	Clothes.Outfit_Blossom = {
		UpperTorso = function(b)
			b:cover(0.1, MILK)
			b:folds(-0.2, 0.5, 0.34, 0.024, 5)
			-- The collars cross in front.
			for _, x in { 1, -1 } do
				local lift = if x == -1 then 0.2 else 0.17
				b:line("front", { x * 0.46, 0.82, -x * 0.26, -0.14 }, 0.36, lift, NIGHT)
				b:line("front", { x * 0.41, 0.82, -x * 0.31, -0.14 }, 0.24, lift + 0.015, CRIMSON)
				b:line("front", { x * 0.36, 0.82, -x * 0.36, -0.14 }, 0.11, lift + 0.03, MILK)
				b:stitch("front", { x * 0.555, 0.82, -x * 0.165, -0.14 }, lift + 0.012, GILT, 0.1, 0.03)
			end
			b:collar(MILK, { rise = 0.12, flare = 0.02, front = 0.5, lift = 0.05, low = 0.76, trim = CRIMSON })
			strew(b, "front", 0.125, { { -0.8, 0.5, 0.24, 10, VIOLET }, { -0.72, 0.16, 0.17, 40, PETAL }, { 0.8, 0.54, 0.18, 22, PETAL }, { 0.76, 0.2, 0.26, 4, VIOLET } })
			strew(b, "back", 0.125, { { -0.66, 0.5, 0.3, 10, VIOLET }, { -0.24, 0.3, 0.2, 40, PETAL }, { 0.2, 0.56, 0.22, 22, VIOLET }, { 0.66, 0.36, 0.3, 4, PETAL }, { 0.78, 0.64, 0.16, 30, VIOLET } })
			-- The wide sash, with gold edges, blossoms, a cord and a flower knot.
			b:wrap(-0.78, -0.14, 0.17, CRIMSON)
			b:wrap(-0.17, -0.11, 0.19, GILT)
			b:wrap(-0.81, -0.75, 0.19, GILT)
			for _, name in { "front", "back" } do
				for index = -2, 2 do
					if index ~= 0 then
						b:blossom(name, index * 0.42, if index % 2 == 0 then -0.32 else -0.6, 0.19, index * 20, 0.17, hex("e8607f"), GILT)
					end
				end
			end
			b:wrap(-0.52, -0.4, 0.195, hex("7a0c28"))
			b:wrap(-0.49, -0.43, 0.215, GILT)
			for _, x in { -1, 1 } do
				b:cord("front", { x * 0.06, -0.5, x * 0.2, -0.68, x * 0.16, -0.92 }, 0.045, 0.25, GILT)
				b:tube({ b:at("front", x * 0.16, -0.92, 0.25).Position, b:at("front", x * 0.17, -1.2, 0.27).Position }, { 0.07, 0.13 }, VIOLET, { sides = 8, tip = "cut" })
				b:blossom("front", x * 0.25, -0.46, 0.26, x * 20, 0.24, PETAL, GILT)
			end
			b:blossom("front", 0, -0.46, 0.3, 0, 0.36, VIOLET, GILT)
			-- The folded knot behind.
			b:put("back", 0, -0.44, 0.96, 0.62, 0.36, CRIMSON, 0, nil, 0.22)
			b:put("back", 0, -0.12, 0.9, 0.1, 0.4, hex("8f1132"), 0, nil, 0.24)
			b:put("back", 0, -0.46, 1.0, 0.09, 0.385, GILT)
			b:blossom("back", 0, -0.46, 0.41, 0, 0.36, VIOLET, GILT)
		end,
		LowerTorso = function(b)
			b:wrap(-0.06, 0.21, 0.15, NIGHT)
			b:wrap(-0.09, -0.04, 0.17, GILT)
		end,
		UpperArm = function(b, side)
			b:cover(0.14, MILK)
			b:folds(-0.4, 0.3, 0.28, 0.034, 4 + side)
			b:wrap(0.44, 0.52, 0.16, CRIMSON)
			b:wrap(0.38, 0.41, 0.16, GILT)
			strew(b, "out", 0.165, { { -0.22, 0.12, 0.26, 10, VIOLET }, { 0.24, -0.1, 0.2, 40, PETAL }, { -0.16, -0.32, 0.17, 0, VIOLET } })
			strew(b, "front", 0.165, { { 0.0, 0.0, 0.22, 20, PETAL } })
			strew(b, "back", 0.165, { { 0.1, 0.0, 0.22, 20, VIOLET } })
		end,
		LowerArm = function(b, side)
			-- Wide sleeves that hang open, white at the elbow and violet at the hem.
			b:drape(-1.0, 0.54, 0.17, MILK, { flare = 0.42, waves = 7, deep = 0.04, start = 0.1, curve = 1.2, below = PLUM, lining = CRIMSON, bands = { { 0, 0.09, CRIMSON }, { 0.11, 0.03, GILT }, { 0.2, 0.03, GILT } } })
			local function sleeve(name, list)
				strewn(b, name, -1.0, 0.54, 0.17, 0.42, list)
			end
			sleeve("out", { { -0.3, 0.22, 0.22, 10, VIOLET }, { 0.26, 0.36, 0.3, 40, PETAL }, { -0.24, 0.6, 0.34, 0, SNOW }, { 0.34, 0.7, 0.22, 30, PETAL } })
			sleeve("front", { { 0.0, 0.3, 0.24, 20, VIOLET }, { -0.26, 0.6, 0.26, 0, PETAL }, { 0.3, 0.68, 0.3, 44, SNOW } })
			sleeve("back", { { 0.1, 0.3, 0.24, 20, VIOLET }, { 0.3, 0.62, 0.26, 0, PETAL }, { -0.26, 0.68, 0.3, 44, SNOW } })
		end,
	}

	Clothes.Legs_BlossomPleats = pleated(NIGHT, { flare = 0.42, count = 22, long = 1.0, bands = { { 0, 0.09, hex("7d1f5a") }, { 0.12, 0.03, GILT } }, waist = hex("2a1240"), more = function(b)
		for _, name in { "front", "back" } do
			strewn(b, name, -1.0, 0.2, 0.085, 0.42, { { -0.9, 0.5, 0.24, 10, VIOLET }, { -0.5, 0.68, 0.32, 40, PETAL }, { -0.16, 0.42, 0.18, 0, LILAC }, { 0.2, 0.7, 0.26, 20, VIOLET }, { 0.6, 0.46, 0.22, 30, PETAL }, { 0.94, 0.7, 0.32, 12, LILAC } })
		end
		for _, name in { "out", "in" } do
			strewn(b, name, -1.0, 0.2, 0.085, 0.42, { { -0.3, 0.6, 0.3, 10, PETAL }, { 0.26, 0.46, 0.22, 40, VIOLET } })
		end
		for _, x in { -1, 1 } do
			b:cord("front", { x * 0.1, 0.06, x * 0.4, -0.2, x * 0.76, -0.16, x * 0.98, 0.08 }, 0.045, 0.27, GILT)
			b:blossom("front", x * 0.58, -0.2, 0.31, 0, 0.24, VIOLET, GILT)
		end
	end })
	Clothes.Legs_BlossomPleats.UpperLeg = function(b)
		b:wrap(0.1, 0.61, 0.03, hex("2a1240"))
		b:wrap(-0.32, -0.18, 0.05, NIGHT)
		b:wrap(-0.2, -0.16, 0.065, GILT)
		b:wrap(-0.34, -0.3, 0.065, GILT)
		b:bow("front", 0, -0.25, 0.12, 0, 0.36, CRIMSON, hex("8f1132"))
		b:blossom("front", 0, -0.25, 0.19, 0, 0.14, PETAL, GILT)
	end

	Clothes.Feet_BlossomBoots = {
		LowerLeg = function(b)
			b:wrap(-0.62, 0.52, 0.05, MILK)
			b:ribs(0.36, 0.52, 0.065, MILK, 9)
			b:wrap(0.3, 0.35, 0.075, CRIMSON)
			b:wrap(-0.62, 0.0, 0.11, NIGHT)
			b:wrap(-0.04, 0.04, 0.14, CRIMSON)
			b:wrap(-0.07, -0.03, 0.155, GILT)
			b:blossom("out", -0.14, -0.26, 0.14, 0, 0.32, VIOLET, GILT)
			b:blossom("out", 0.2, -0.4, 0.14, 30, 0.2, PETAL, GILT)
			b:laces("front", 0, -0.56, -0.12, 0.32, 0.125, GILT, 4)
			b:bow("front", 0, 0.0, 0.19, 0, 0.44, CRIMSON, hex("8f1132"))
			b:bow("out", 0, 0.0, 0.18, 0, 0.36, CRIMSON, hex("8f1132"))
		end,
		Foot = function(b)
			b:bootFoot({ sole = hex("6a4028"), upper = NIGHT, toe = PLUM, thick = 0.24, heel = 0.06, trim = GILT })
			b:blossom("out", -0.1, 0.14, 0.13, 0, 0.26, PETAL, GILT)
			b:cord("front", { -0.42, 0.06, 0, 0.16, 0.42, 0.06 }, 0.04, 0.42, GILT)
		end,
	}

	Clothes.Back_BlossomTrain = {
		LowerTorso = function(b)
			-- The long coat behind, in two layers.
			b:drape(-2.0, 0.16, 0.2, PLUM, { flare = 0.62, waves = 12, deep = 0.07, start = 0.1, gap = 1.7, curve = 1.0, lining = hex("5b2a86"), bands = { { 0, 0.09, hex("6a2f9e") }, { 0.12, 0.03, GILT } } })
			b:drape(-1.5, 0.18, 0.24, MILK, { flare = 0.7, waves = 10, deep = 0.07, start = 0.1, gap = 1.9, curve = 0.9, below = hex("a04fc4"), lining = CRIMSON, points = 0.3, spikes = 6, bands = { { 0, 0.09, CRIMSON }, { 0.12, 0.03, GILT } } })
			strewn(b, "back", -1.5, 0.18, 0.24, 0.72, { { -0.9, 0.3, 0.3, 10, VIOLET }, { -0.4, 0.45, 0.24, 40, PETAL }, { 0.1, 0.3, 0.2, 0, VIOLET }, { 0.5, 0.5, 0.34, 20, PETAL }, { 0.95, 0.35, 0.26, 30, VIOLET }, { -0.8, 0.7, 0.36, 12, SNOW }, { 0.0, 0.7, 0.4, 0, SNOW }, { 1.0, 0.72, 0.34, 50, SNOW } })
			local back = A(0, math.pi, 0)
			Tailor.bow(b.list, back * C(0, 0.34, -0.98), 1.9, CRIMSON, hex("8f1132"), 1.3)
			b:blossom("back", 0, 0.36, 0.82, 0, 0.36, PETAL, GILT)
			for _, x in { -1, 1 } do
				Tailor.tube(b.list, { V(x * 0.12, 0.05, 0.9), V(x * 0.4, -0.7, 1.22), V(x * 0.3, -1.3, 1.5), V(x * 0.56, -1.8, 1.7) }, { 0.12, 0.3, 0.3, 0.24 }, CRIMSON, { flat = 0.16, sides = 8, steps = 6, tip = "cut" })
				Tailor.tube(b.list, { V(x * 0.9, 0.0, 0.76), V(x * 1.14, -0.3, 0.86), V(x * 1.16, -0.56, 0.9) }, { 0.045, 0.045 }, GILT, { sides = 6 })
				Tailor.ball(b.list, 0.2, C(x * 1.16, -0.64, 0.9), VIOLET)
				Tailor.tube(b.list, { V(x * 1.16, -0.72, 0.9), V(x * 1.17, -1.1, 0.92) }, { 0.1, 0.17 }, CRIMSON, { sides = 8, tip = "cut" })
			end
		end,
	}
end

-- Neon encore ------------------------------------------------------------------------------------------------
do
	local COAL, NEON, AQUA, ROSE, MILK, SMOKE = hex("23212a"), hex("ff4fa8"), hex("35d3f2"), hex("f08fb8"), hex("f8f5f8"), hex("3a3742")
	Clothes.Outfit_NeonBomber = sleeves({
		UpperTorso = function(b)
			-- A white top laced at the neck.
			b:cover(0.05, MILK)
			b:folds(-0.7, 0.2, 0.36, 0.02, 3)
			b:laces("front", 0, 0.12, 0.66, 0.24, 0.065, COAL, 4)
			b:collar(COAL, { rise = 0.12, flare = 0, front = 0.02, lift = 0.02, low = 0.82 })
			b:star("front", 0, -0.24, 0.075, 0, 0.44, NEON, 4, 0.3, 0.04)
			b:star("front", 0.22, -0.46, 0.075, 0, 0.18, AQUA, 4, 0.3, 0.04)
			b:star("front", -0.24, -0.04, 0.075, 0, 0.16, AQUA, 4, 0.3, 0.04)
			-- The bomber in three colours: white shoulders, a pink chest and a black hem.
			b:wrap(-0.82, 0.82, 0.13, ROSE, { gap = 0.92, lining = COAL })
			b:folds(-0.4, 0.3, 0.26, 0.034, 6)
			b:wrap(0.36, 0.82, 0.16, MILK, { gap = 0.92 })
			b:wrap(0.3, 0.36, 0.17, COAL, { gap = 0.92 })
			b:wrap(-0.82, -0.46, 0.16, COAL, { gap = 0.92 })
			b:wrap(-0.47, -0.42, 0.165, NEON, { gap = 0.92 })
			for _, x in { -1, 1 } do
				b:line("front", { x * 0.48, -0.82, x * 0.48, 0.82 }, 0.12, 0.175, COAL)
				b:zip("front", x * 0.44, -0.82, 0.8, 0.19, STEEL, SMOKE, if x == 1 then -0.5 else false)
				b:line("front", { x * 0.56, -0.8, x * 0.56, 0.8 }, 0.03, 0.185, NEON)
				b:pocket("front", x * 0.8, -0.08, 0.36, 0.34, 0.14, ROSE, { flap = COAL, stitch = MILK, button = NEON, deep = 0.05 })
				b:shape("front", x * 0.8, 0.58, SPARK, 0.17, if x == 1 then NEON else AQUA, { size = 0.13 })
				-- Straps that hang from the shoulders.
				b:line("front", { x * 0.7, 0.8, x * 0.7, 0.4 }, 0.08, 0.17, COAL)
				b:buckle("front", x * 0.7, 0.42, 0.13, 0.12, 0.19, STEEL)
			end
			-- Sound waves and a star on the back.
			local tall = { 0.12, 0.26, 0.44, 0.3, 0.56, 0.36, 0.62, 0.36, 0.56, 0.3, 0.44, 0.26, 0.12 }
			for index, high in tall do
				b:put("back", (index - 7) * 0.12, -0.04, 0.075, high, 0.165, if index % 3 == 0 then AQUA elseif index % 3 == 1 then COAL else NEON)
			end
			b:star("back", 0, 0.6, 0.18, 0, 0.3, NEON, 5, 0.5, 0.05)
			b:collar(COAL, { rise = 0.2, flare = 0.08, front = 0.46, lift = 0.13, trim = NEON })
		end,
		LowerTorso = function(b)
			b:ribs(-0.18, 0.21, 0.165, COAL, 7, { gap = 0.92, lining = COAL })
			b:wrap(0.0, 0.05, 0.185, NEON, { gap = 0.92 })
		end,
	}, ROSE, COAL, 0.14, function(b, side, isLower)
		if isLower then
			b:wrap(-0.06, 0.14, 0.23, COAL)
			b:wrap(0.13, 0.17, 0.245, NEON)
			b:wrap(-0.09, -0.05, 0.245, AQUA)
			b:shape("out", 0, 0.36, SPARK, 0.24, MILK, { size = 0.13 })
		else
			b:wrap(0.14, 0.61, 0.185, MILK)
			b:folds(0.18, 0.56, 0.2, 0.026, 9)
			b:wrap(0.1, 0.16, 0.2, COAL)
			if side == 1 then -- a cat patch
				b:cat("out", 0, -0.2, 0.19, 0, 0.42, COAL, NEON)
			else
				b:star("out", 0, -0.2, 0.19, 12, 0.36, COAL, 5, 0.5, 0.05)
				b:star("out", 0, -0.2, 0.21, 12, 0.2, NEON, 5, 0.5, 0.05)
			end
		end
	end, { belly = 0.02 })

	Clothes.Legs_NeonShorts = {
		LowerTorso = function(b)
			b:cover(0.06, COAL)
			b:wrap(0.04, 0.17, 0.09, SMOKE)
			b:buckle("front", 0, 0.1, 0.24, 0.19, 0.12, STEEL)
			b:shape("front", 0.4, 0.1, SPARK, 0.115, NEON, { size = 0.07 })
			b:hanging("front", -0.58, 0.06, 0.86, 0.12, 0.17, AQUA, STEEL, 5)
			b:hanging("front", 0.66, 0.06, 0.78, 0.12, 0.17, NEON, STEEL, -5)
			local drop = {}
			for step = 0, 7 do
				table.insert(drop, b:at("front", 0.2 + step * 0.1, 0.02 - math.sin(step / 7 * math.pi) * 0.26, 0.2).Position)
			end
			Tailor.chain(b.list, drop, 0.05, STEEL)
		end,
		UpperLeg = function(b, side)
			b:wrap(0.04, 0.61, 0.1, COAL)
			b:folds(0.1, 0.56, 0.22, 0.026, 4 + side)
			b:wrap(0.02, 0.09, 0.12, NEON)
			b:pocket("out", 0, 0.34, 0.5, 0.3, 0.1, SMOKE, { flap = true, button = NEON, stitch = AQUA })
			-- A garter with a clip.
			b:strap(-0.24, 0.08, 0.05, COAL, STEEL, "front", side * 0.16)
			b:put("front", side * 0.16, -0.08, 0.06, 0.26, 0.06, COAL)
		end,
	}

	Clothes.Feet_NeonBoots = {
		UpperLeg = function(b)
			b:wrap(-0.62, -0.42, 0.03, COAL)
			b:wrap(-0.46, -0.4, 0.045, NEON)
		end,
		LowerLeg = function(b)
			b:wrap(-0.2, 0.61, 0.055, COAL)
			for index, y in { 0.48, 0.3, 0.12 } do
				b:wrap(y - 0.03, y + 0.03, 0.07, if index == 2 then AQUA else NEON)
			end
			b:wrap(-0.62, 0.0, 0.12, SMOKE)
			b:ribs(-0.04, 0.06, 0.15, COAL, 8)
			b:laces("front", 0, -0.58, -0.08, 0.38, 0.135, NEON, 5, 0.36)
			b:strap(-0.3, 0.09, 0.14, COAL, STEEL, "out")
			b:shape("out", 0, -0.12, SPARK, 0.15, AQUA, { size = 0.09 })
		end,
		Foot = function(b)
			b:bootFoot({ sole = NEON, upper = SMOKE, toe = COAL, thick = 0.28, heel = 0.04, trim = AQUA })
			for index = -2, 2 do
				b:box(0.1, 0.13, 0.06, C(b.side * 0.045 + index * 0.2, -0.13, -0.95), COAL)
				b:put("out", index * 0.24, -0.13, 0.1, 0.13, 0.15, COAL)
				b:put("in", index * 0.24, -0.13, 0.1, 0.13, 0.12, COAL)
			end
		end,
	}
end

-- Gothic lamb ------------------------------------------------------------------------------------------------
do
	local BLACK, SOFT, ASH, ROSE, MILK = hex("242128"), hex("36323c"), hex("d9d5de"), hex("e58aa4"), hex("f6f3f6")
	Clothes.Outfit_GothicLace = {
		UpperTorso = function(b)
			-- A blouse with a pleated white front.
			b:cover(0.08, BLACK)
			b:folds(-0.2, 0.5, 0.34, 0.022, 4)
			b:shape("front", 0, 0.28, { -0.5, 0.5, 0.5, 0.5, 0.42, -0.44, -0.42, -0.44 }, 0.115, MILK, { edge = ASH, deep = 0.05 })
			for index = -4, 4 do
				if index ~= 0 then
					b:line("front", { index * 0.095, 0.74, index * 0.088, -0.12 }, 0.028, 0.125, ASH)
				end
			end
			for index = 0, 4 do
				b:button("front", 0, 0.42 - index * 0.13, 0.06, 0.135, BLACK)
			end
			for _, x in { -1, 1 } do
				b:frill("front", { x * 0.52, 0.76, x * 0.5, 0.3, x * 0.44, -0.12 }, x, 0, 0.14, 0.11, BLACK, { step = 0.12, trim = ASH })
				b:shape("front", x * 0.8, 0.28, { -0.05, -0.02, 0.05, -0.02, 0.05, 0.1, 0.03, 0.02 }, 0.1, ROSE)
			end
			-- The collar with lace, and a bow with a cross.
			b:collar(BLACK, { rise = 0.14, drop = 0.24, point = 0.1, wide = 0.4, front = 0.12, lift = 0.1, trim = ASH, trimWide = 0.035 })
			b:bow("front", 0, 0.52, 0.24, 0, 0.8, BLACK, SOFT)
			for _, x in { -1, 1 } do
				b:shape("front", x * 0.13, 0.26, { -0.08, 0.22, 0.05, 0.22, 0.09, -0.2, 0, -0.12, -0.09, -0.2 }, 0.2, SOFT, { turn = x * 10, edge = ASH })
			end
			b:cross("front", 0, 0.46, 0.34, 0, 0.26, STEEL)
			-- A corset with seams, clasps and laces at the back.
			b:wrap(-0.82, -0.14, 0.13, SOFT)
			b:wrap(-0.18, -0.12, 0.15, ASH)
			for _, x in { -0.72, -0.42, 0.42, 0.72 } do
				b:line("front", { x * 1.05, -0.16, x * 0.95, -0.82 }, 0.035, 0.145, BLACK)
				b:stitch("front", { x * 1.05 + 0.05, -0.18, x * 0.95 + 0.05, -0.82 }, 0.14, ASH, 0.08)
			end
			for index = 0, 3 do
				for _, x in { -1, 1 } do
					b:put("front", x * 0.1, -0.26 - index * 0.16, 0.13, 0.05, 0.155, STEEL, 0, { shine = 0.3 })
				end
				b:button("front", 0, -0.26 - index * 0.16, 0.07, 0.17, STEEL)
			end
			b:laces("back", 0, -0.78, -0.2, 0.4, 0.145, ROSE, 5, 0.5)
			b:cross("back", 0, 0.36, 0.1, 0, 0.4, ASH)
			b:scallops(-0.1, 0.13, ASH, 0.12, 0.13)
		end,
		LowerTorso = function(b)
			b:wrap(0.0, 0.21, 0.15, SOFT)
			b:wrap(-0.03, 0.03, 0.17, ASH)
			b:cross("front", 0.62, 0.0, 0.2, 0, 0.24, STEEL)
		end,
		UpperArm = function(b, side)
			b:cover(0.14, BLACK, { belly = 0.08, round = 0.28 })
			b:folds(-0.56, 0.54, 0.15, 0.036, 5 + side, "gather")
			b:stitch("out", { -0.56, 0.3, 0.56, 0.3 }, 0.25, ASH, 0.1, 0.03)
			b:cross("out", 0, 0.0, 0.25, 0, 0.32, ASH)
		end,
		LowerArm = function(b, side)
			b:wrap(-0.24, 0.54, 0.18, BLACK, { belly = 0.12, round = 0.3, rim = 0.12 })
			b:folds(-0.22, 0.5, 0.16, 0.042, 7 + side, "gather")
			b:wrap(-0.46, -0.2, 0.09, SOFT)
			b:wrap(-0.25, -0.2, 0.11, ASH)
			b:button("out", 0.14, -0.33, 0.07, 0.11, STEEL)
			b:button("out", -0.14, -0.33, 0.07, 0.11, STEEL)
			b:frills(-0.46, 0.06, 0.15, MILK, { side = -1, step = 0.12, lean = 0.7, trim = ASH })
			b:bow("out", 0, -0.22, 0.2, 0, 0.32, ROSE, hex("c26a86"))
		end,
	}

	Clothes.Legs_GothicRuffle = {
		LowerTorso = function(b)
			b:cover(0.04, BLACK)
			-- Three layers, each with an edge of lace.
			b:drape(-1.06, 0.14, 0.07, SOFT, { flare = 0.62, waves = 22, deep = 0.05, start = 0.1, curve = 1.5, lining = BLACK, bands = { { 0, 0.035, ASH } } })
			b:drape(-0.72, 0.16, 0.08, BLACK, { flare = 0.52, waves = 20, deep = 0.05, start = 0.1, curve = 1.1, lining = SOFT, bands = { { 0, 0.035, ASH } } })
			b:drape(-0.36, 0.18, 0.09, SOFT, { flare = 0.34, waves = 18, deep = 0.045, start = 0.1, curve = 0.9, lining = BLACK, bands = { { 0, 0.035, ASH } } })
			b:wrap(0.05, 0.2, 0.11, BLACK)
			for _, x in { -1, 1 } do
				b:bow("front", x * 0.74, -0.24, 0.42, 0, 0.34, ROSE, hex("c26a86"))
			end
		end,
		UpperLeg = function(b, side)
			b:wrap(0.2, 0.61, 0.03, BLACK)
			b:wrap(-0.3, -0.18, 0.05, BLACK)
			b:scallops(-0.31, 0.05, ASH, 0.1, 0.11)
			b:cross("front", side * 0.1, -0.24, 0.08, 0, 0.18, STEEL)
		end,
	}

	Clothes.Feet_GothicJanes = {
		LowerLeg = function(b)
			b:wrap(-0.62, 0.34, 0.05, BLACK)
			for index = -2, 2 do
				b:line("front", { index * 0.2, -0.6, index * 0.2, 0.3 }, 0.02, 0.06, SOFT)
			end
			b:ribs(0.24, 0.38, 0.065, BLACK, 9)
			b:frills(0.36, 0.06, 0.12, MILK, { step = 0.12, lean = 0.7, trim = ASH })
			b:bow("out", 0, 0.3, 0.14, 0, 0.34, ROSE, hex("c26a86"))
		end,
		Foot = function(b)
			b:bootFoot({ sole = hex("1b191e"), upper = BLACK, toe = SOFT, thick = 0.34, heel = 0.04 })
			for index = 0, 1 do
				b:box(1.18, 0.1, 0.12, C(b.side * 0.045, 0.36 + index * 0.05, -0.36 + index * 0.3), SOFT)
				b:box(0.15, 0.14, 0.06, C(b.side * 0.045 + b.side * 0.34, 0.36 + index * 0.05, -0.44 + index * 0.3), STEEL, { shine = 0.3 })
			end
			b:heart("out", 0, 0.12, 0.13, 0, 0.16, ROSE)
			for index = -2, 2 do
				b:box(0.07, 0.2, 0.05, C(b.side * 0.045 + index * 0.2, -0.08, -0.955), SOFT)
			end
		end,
	}
end

-- Butterfly denim --------------------------------------------------------------------------------------------
do
	local ROSE, SHADE, MILK, SKY, WING, DEEP = hex("ee8fa8"), hex("d8748f"), hex("fcf8f8"), hex("7fa9d6"), hex("9d8cf0"), hex("5f7fb0")
	-- A butterfly with two wings on each side.
	local function butterfly(b, at, size, upper, lower, body)
		for _, x in { -1, 1 } do
			local function wing(points, color, off)
				local line = {}
				for index = 1, #points, 2 do
					table.insert(line, points[index] * size * x)
					table.insert(line, points[index + 1] * size)
				end
				Tailor.special(b.list, "shape", at * C(0, 0, off) * A(0, rad(x * 12), 0), color, { points = line, deep = 0.035, back = true, edge = dark(color, 0.25) })
			end
			wing({ 0.03, 0.02, 0.18, 0.36, 0.42, 0.46, 0.52, 0.32, 0.42, 0.08, 0.1, -0.02 }, upper, 0)
			wing({ 0.03, 0.0, 0.3, -0.04, 0.38, -0.2, 0.26, -0.38, 0.12, -0.28 }, lower, 0.005)
			wing({ 0.16, 0.12, 0.24, 0.3, 0.38, 0.34, 0.38, 0.2 }, light(upper, 0.5), -0.025)
			Tailor.tube(b.list, { (at * C(x * 0.02 * size, 0.2 * size, -0.04)).Position, (at * C(x * 0.12 * size, 0.42 * size, -0.05)).Position }, { 0.018, 0.018 }, body, { sides = 4, steps = 1 })
		end
		Tailor.tube(b.list, { (at * C(0, 0.22 * size, -0.03)).Position, (at * C(0, -0.24 * size, -0.03)).Position }, { 0.08 * size, 0.06 * size }, body, { sides = 6, steps = 1 })
	end
	Clothes.Outfit_RoseCardigan = {
		UpperTorso = function(b)
			b:cover(0.05, MILK)
			b:folds(-0.7, 0.2, 0.34, 0.022, 3)
			b:collar(MILK, { rise = 0.06, flare = 0, front = 0.02, lift = 0.03, low = 0.8 })
			butterfly(b, b:at("front", 0, 0.14, 0.1), 0.52, WING, SKY, DEEP)
			-- The cardigan in thick knitted ribs, open in front, with butterfly buttons.
			b:wrap(-0.7, 0.82, 0.14, ROSE, { gap = 0.94, lining = SHADE, pattern = { "cable", -0.8, 0.8, -2.1, 2.1, -2.75, 2.75 } })
			b:folds(-0.6, 0.3, 0.32, 0.02, 7)
			b:ribs(-0.84, -0.62, 0.13, SHADE, 10, { gap = 0.94, lining = SHADE })
			for _, x in { -1, 1 } do
				b:line("front", { x * 0.52, -0.82, x * 0.52, 0.2, x * 0.36, 0.82 }, 0.15, 0.18, SHADE)
				for index = 0, 3 do
					b:button("front", x * 0.52, 0.1 - index * 0.25, 0.12, 0.2, if x == 1 then SKY else MILK)
					b:button("front", x * 0.52, 0.1 - index * 0.25, 0.05, 0.215, if x == 1 then DEEP else SKY)
				end
				b:pocket("front", x * 0.82, -0.4, 0.34, 0.32, 0.14, SHADE, { stitch = MILK, deep = 0.05 })
				b:hanging("front", x * 0.4, -0.72, 0.66, 0.09, 0.24, ROSE, STEEL, x * 4)
			end
			butterfly(b, b:at("front", 0.8, 0.46, 0.19), 0.26, SKY, WING, DEEP)
			butterfly(b, b:at("back", 0, 0.08, 0.2), 1.0, SKY, WING, DEEP)
			for _, spot in { { -0.7, 0.5 }, { 0.72, 0.42 }, { -0.62, -0.38 }, { 0.6, -0.42 } } do
				butterfly(b, b:at("back", spot[1], spot[2], 0.19, spot[1] * 30), 0.26, MILK, SKY, DEEP)
			end
			b:collar(SHADE, { rise = 0.14, flare = 0.06, front = 0.42, lift = 0.13, low = 0.7 })
		end,
		UpperArm = function(b, side)
			b:cover(0.14, ROSE, { belly = 0.03, pattern = { "cable", -1.24, 1.24 } })
			b:folds(-0.5, 0.1, 0.28, 0.026, 4 + side)
			b:wrap(0.28, 0.61, 0.18, MILK)
			b:folds(0.32, 0.58, 0.18, 0.02, 6)
			b:wrap(0.24, 0.3, 0.195, SKY)
			butterfly(b, b:at("out", 0, -0.12, 0.2), 0.42, SKY, WING, DEEP)
		end,
		LowerArm = function(b, side)
			b:wrap(-0.2, 0.54, 0.18, ROSE, { belly = 0.05, round = 0.22, pattern = { "cable", -1.3, 1.3 } })
			b:folds(-0.16, 0.4, 0.2, 0.034, 8 + side)
			b:ribs(-0.48, -0.18, 0.13, SHADE, 8)
			b:wrap(-0.36, -0.3, 0.15, MILK)
		end,
	}

	Clothes.Legs_DenimPleats = pleated(SKY, { pattern = { "denim", 0.2 }, bands = { { 0.05, 0.02, MILK }, { 0.09, 0.02, MILK } }, waist = DEEP, more = function(b)
		b:buckle("front", 0, 0.12, 0.22, 0.18, 0.14, STEEL)
		for index = -4, 4 do
			if index ~= 0 then
				b:put("front", index * 0.24, 0.12, 0.05, 0.17, 0.125, SKY)
			end
		end
		local drop = {}
		for step = 0, 9 do
			table.insert(drop, b:onDrape("front", -0.8 + step * 0.09, 0.14 + math.sin(step / 9 * math.pi) * 0.3, -0.92, 0.2, 0.085, 0.36, 0.09).Position)
		end
		Tailor.chain(b.list, drop, 0.055, STEEL)
		butterfly(b, b:onDrape("front", -0.38, 0.55, -0.92, 0.2, 0.085, 0.36, 0.1), 0.3, WING, ROSE, DEEP)
		butterfly(b, b:onDrape("front", 0.6, 0.55, -0.92, 0.2, 0.085, 0.36, 0.08), 0.44, WING, MILK, DEEP)
		butterfly(b, b:onDrape("back", 0.5, 0.55, -0.92, 0.2, 0.085, 0.36, 0.08), 0.44, MILK, WING, DEEP)
	end })

	Clothes.Feet_ButterflyKicks = {
		LowerLeg = function(b)
			b:wrap(-0.62, 0.46, 0.055, MILK)
			b:ribs(0.26, 0.48, 0.075, MILK, 9)
			b:wrap(0.33, 0.37, 0.09, ROSE)
			b:wrap(0.4, 0.44, 0.09, SKY)
			b:wrap(-0.62, -0.36, 0.1, ROSE)
			b:wrap(-0.4, -0.34, 0.12, SKY)
			butterfly(b, b:at("out", 0, 0.04, 0.11), 0.4, SKY, WING, DEEP)
		end,
		Foot = function(b)
			b:shoe({ sole = MILK, tread = SKY, mid = WING, upper = ROSE, toe = MILK, heel = SKY, side = MILK, tongue = MILK, lace = MILK, tall = 0.48, thick = 0.22, bow = 0.42, tab = SKY })
			-- Wings on both sides of the heel.
			for _, name in { "out", "in" } do
				butterfly(b, b:at(name, 0.08, 0.24, if name == "out" then 0.17 else 0.1), 0.42, WING, SKY, DEEP)
			end
		end,
	}
end

-- After school -----------------------------------------------------------------------------------------------
do
	local OAT, SHADE, NAVY, MILK, GOLD = hex("ecd4a4"), hex("d2b57f"), hex("2b3a63"), hex("fbfaf8"), hex("f0c65f")
	Clothes.Outfit_OatCardigan = sleeves({
		UpperTorso = function(b)
			b:cover(0.05, MILK)
			b:folds(-0.6, 0.2, 0.36, 0.02, 3)
			-- The tie with stripes, below a folded collar.
			b:shape("front", 0, 0.1, { -0.08, 0.42, 0.08, 0.42, 0.15, -0.36, 0, -0.52, -0.15, -0.36 }, 0.125, NAVY, { deep = 0.05 })
			for index = 0, 4 do
				b:put("front", 0, 0.34 - index * 0.16, 0.2 + index * 0.024, 0.045, 0.14, if index % 2 == 0 then GOLD else MILK, 28)
			end
			b:shape("front", 0, 0.58, { -0.1, 0.1, 0.1, 0.1, 0.07, -0.08, -0.07, -0.08 }, 0.17, light(NAVY, 0.1))
			b:collar(MILK, { rise = 0.1, drop = 0.15, point = 0.12, wide = 0.3, front = 0.1, lift = 0.05, low = 0.74 })
			-- The cardigan, cable knit with navy edges.
			b:wrap(-0.62, 0.82, 0.13, OAT, { gap = 0.88, lining = SHADE, pattern = { "cable", -0.8, 0.8, -2.1, 2.1, -2.75, 2.75 } })
			b:folds(-0.5, 0.3, 0.34, 0.018, 7)
			b:ribs(-0.84, -0.6, 0.12, SHADE, 10, { gap = 0.88, lining = SHADE })
			b:wrap(-0.66, -0.6, 0.15, NAVY, { gap = 0.88 })
			for _, x in { -1, 1 } do
				b:line("front", { x * 0.49, -0.82, x * 0.49, 0.1, x * 0.32, 0.8 }, 0.14, 0.17, SHADE)
				b:line("front", { x * 0.57, -0.82, x * 0.57, 0.1, x * 0.4, 0.8 }, 0.035, 0.18, NAVY)
				b:pocket("front", x * 0.8, -0.36, 0.36, 0.32, 0.13, OAT, { stitch = SHADE, deep = 0.05 })
				b:put("front", x * 0.8, -0.24, 0.38, 0.04, 0.22, NAVY)
			end
			for index = 0, 3 do
				b:button("front", 0.49, 0.04 - index * 0.24, 0.12, 0.185, hex("8a6238"))
				b:button("front", 0.49, 0.04 - index * 0.24, 0.05, 0.2, GOLD)
			end
			-- A school crest.
			b:shape("front", -0.78, 0.28, { -0.14, 0.15, 0.14, 0.15, 0.14, -0.04, 0, -0.18, -0.14, -0.04 }, 0.18, NAVY, { edge = GOLD })
			b:star("front", -0.78, 0.3, 0.2, 0, 0.16, GOLD, 5, 0.5, 0.04)
		end,
		LowerTorso = function(b)
			b:ribs(-0.18, 0.21, 0.165, SHADE, 8, { gap = 0.88, lining = SHADE })
		end,
	}, OAT, SHADE, 0.13, function(b, side, isLower)
		if isLower then
			b:wrap(-0.3, -0.25, 0.13, NAVY)
		else
			b:wrap(-0.04, 0.06, 0.16, NAVY)
			b:wrap(-0.14, -0.08, 0.16, NAVY)
		end
	end, { belly = 0.03, pattern = { "cable", -1.24, 1.24 } })

	Clothes.Legs_PlaidPleats = pleated(NAVY, { pattern = { "plaid", 0.44, { 0, 0.07, "7f93c8" }, { 0.16, 0.02, "f6f0fb" }, { 0.5, 0.03, "f0c65f" }, { 0.8, 0.02, "d8495e" } }, waist = dark(NAVY, 0.2), more = function(b)
		for index = 0, 1 do
			b:button("front", 0.66 + index * 0.16, 0.12, 0.09, 0.13, GOLD)
		end
	end })

	Clothes.Feet_SlouchSocks = {
		LowerLeg = function(b)
			slouch(b, 0.32, MILK, hex("ebe7e4"), 0.12)
		end,
		Foot = function(b)
			b:shoe({ sole = MILK, tread = hex("c9c4c0"), upper = MILK, toe = MILK, heel = NAVY, side = NAVY, stripes = NAVY, tongue = MILK, lace = MILK, tall = 0.46, thick = 0.18, tab = GOLD })
		end,
	}
end

-- Snow oni ---------------------------------------------------------------------------------------------------
do
	local SNOWY, GREY, COAL, SMOKE, BLOOD = hex("f4f3f5"), hex("cfcdd4"), hex("232128"), hex("3b3843"), hex("d42a3c")
	-- An oni mask with horns and teeth.
	local function mask(b, at, size)
		local function flat(points, color, off, edge)
			local line = {}
			for _, value in points do
				table.insert(line, value * size)
			end
			Tailor.special(b.list, "shape", at * C(0, 0, off), color, { points = line, deep = 0.045, edge = edge })
		end
		for _, x in { -1, 1 } do
			Tailor.tube(b.list, { (at * C(x * 0.26 * size, 0.24 * size, 0)).Position, (at * C(x * 0.44 * size, 0.44 * size, -0.02)).Position, (at * C(x * 0.4 * size, 0.7 * size, -0.04)).Position }, { 0.15 * size, 0.1 * size, 0.01 }, COAL, { sides = 7, tip = "cut" })
		end
		flat({ -0.4, 0.26, -0.14, 0.36, 0.14, 0.36, 0.4, 0.26, 0.42, -0.04, 0.24, -0.36, -0.24, -0.36, -0.42, -0.04 }, BLOOD, 0, dark(BLOOD, 0.4))
		for _, x in { -1, 1 } do
			flat({ x * 0.08, 0.06, x * 0.3, 0.18, x * 0.32, 0.06, x * 0.14, -0.01 }, COAL, -0.03)
			flat({ x * 0.05, 0.14, x * 0.32, 0.32, x * 0.34, 0.24, x * 0.08, 0.06 }, dark(BLOOD, 0.35), -0.04)
			flat({ x * 0.18, -0.12, x * 0.24, -0.12, x * 0.21, -0.34 }, SNOWY, -0.045)
		end
		flat({ -0.27, -0.12, 0.27, -0.12, 0.2, -0.27, -0.2, -0.27 }, COAL, -0.03)
		for index = -1.5, 1.5 do
			flat({ index * 0.085 - 0.034, -0.13, index * 0.085 + 0.034, -0.13, index * 0.085 + 0.028, -0.2, index * 0.085 - 0.028, -0.2 }, SNOWY, -0.045)
		end
		flat({ -0.05, -0.02, 0.05, -0.02, 0.07, -0.1, -0.07, -0.1 }, dark(BLOOD, 0.3), -0.045)
	end
	Clothes.Outfit_OniCloak = {
		UpperTorso = function(b)
			-- A black top with laces and a harness.
			b:cover(0.05, COAL)
			b:folds(-0.7, 0.2, 0.34, 0.02, 3)
			b:laces("front", 0, 0.06, 0.62, 0.26, 0.07, GREY, 5)
			b:put("front", 0, -0.22, 0.98, 0.08, 0.075, SMOKE)
			b:line("front", { -0.44, 0.7, 0, -0.2, 0.44, 0.7 }, 0.06, 0.09, SMOKE)
			b:shape("front", 0, -0.22, SPARK, 0.11, BLOOD, { size = 0.17, edge = STEEL })
			-- The white jacket: a high collar, black panels and red cords.
			b:wrap(-0.56, 0.82, 0.13, SNOWY, { gap = 0.94, lining = COAL })
			b:folds(-0.4, 0.5, 0.28, 0.034, 6)
			b:wrap(-0.62, -0.5, 0.155, COAL, { gap = 0.92 })
			for _, x in { -1, 1 } do
				b:line("front", { x * 0.5, -0.56, x * 0.46, 0.1, x * 0.36, 0.8 }, 0.1, 0.165, COAL)
				b:shape("front", x * 0.74, 0.62, { -0.24, 0.18, 0.3, 0.18, 0.3, -0.04, 0.1, -0.12, -0.16, -0.08 }, 0.17, COAL, { flip = x == -1, edge = GREY })
				b:pocket("front", x * 0.8, -0.16, 0.36, 0.36, 0.13, SNOWY, { flap = COAL, stitch = GREY, button = BLOOD, deep = 0.05 })
				b:cord("front", { x * 0.44, 0.28, x * 0.28, 0.1, x * 0.1, 0.2 }, 0.05, 0.2, BLOOD)
				b:button("front", x * 0.47, 0.28, 0.13, 0.2, STEEL)
				b:cord("back", { x * 1.0, 0.1, x * 0.62, -0.1, x * 0.5, -0.5 }, 0.03, 0.145, GREY)
			end
			mask(b, b:at("back", 0, 0.12, 0.19), 1.0)
			b:cord("back", { -0.9, 0.6, -0.42, 0.24 }, 0.05, 0.16, BLOOD)
			b:cord("back", { 0.9, 0.6, 0.42, 0.24 }, 0.05, 0.16, BLOOD)
			b:collar(SNOWY, { rise = 0.34, flare = 0.12, front = 0.46, lift = 0.13, trim = COAL, trimWide = 0.04 })
			for _, x in { -1, 1 } do -- red tassels at the collar
				b:cord("front", { x * 0.6, 0.72, x * 0.62, 0.5 }, 0.035, 0.21, BLOOD)
				Tailor.ball(b.list, 0.11, b:at("front", x * 0.62, 0.48, 0.23), STEEL)
				b:tube({ b:at("front", x * 0.62, 0.44, 0.23).Position, b:at("front", x * 0.63, 0.2, 0.25).Position }, { 0.06, 0.12 }, BLOOD, { sides = 8, tip = "cut" })
			end
		end,
		LowerTorso = function(b)
			b:wrap(-0.04, 0.21, 0.15, COAL)
			b:wrap(0.05, 0.13, 0.17, SMOKE)
			mask(b, b:at("front", 0, 0.08, 0.22), 0.44)
		end,
		UpperArm = function(b, side)
			b:cover(0.14, SNOWY, { belly = 0.04, round = 0.22 })
			b:folds(-0.5, 0.2, 0.22, 0.04, 4 + side)
			b:strap(0.22, 0.09, 0.2, COAL, STEEL, "out")
			b:shape("out", 0, -0.16, SPARK, 0.21, BLOOD, { size = 0.16, edge = COAL })
		end,
		LowerArm = function(b, side)
			b:wrap(-0.06, 0.54, 0.18, SNOWY, { belly = 0.08, round = 0.26 })
			b:folds(0.0, 0.48, 0.16, 0.044, 7 + side)
			b:wrap(-0.12, -0.02, 0.2, COAL)
			b:wrap(-0.54, -0.08, 0.07, COAL)
			for index = 0, 2 do -- plates on the gloves
				b:put("out", 0, -0.18 - index * 0.13, 0.66 - index * 0.06, 0.11, 0.13 - index * 0.012, if index == 1 then BLOOD else SMOKE)
			end
			b:strap(-0.34, 0.06, 0.085, SMOKE, STEEL, "front")
		end,
		Hand = function(b)
			b:wrap(-0.03, 0.17, 0.05, COAL)
			b:put("out", 0, 0.07, 0.5, 0.12, 0.09, SMOKE)
		end,
	}

	Clothes.Back_OniCape = {
		UpperTorso = function(b)
			-- A white cape with a torn hem that hangs from both shoulders.
			b:drape(-2.7, 0.8, 0.2, SNOWY, { flare = 0.95, waves = 11, deep = 0.12, start = 0.08, behind = 0.3, curve = 1.05, lining = COAL, points = 0.55, spikes = 9, bands = { { 0, 0.09, COAL } } })
			b:put("back", 0, 0.72, 1.9, 0.13, 0.27, COAL)
			for _, x in { -1, 1 } do
				b:button("front", x * 0.94, 0.68, 0.24, 0.27, STEEL)
				b:shape("front", x * 0.94, 0.68, SPARK, 0.3, BLOOD, { size = 0.09 })
				b:button("back", x * 0.82, 0.72, 0.18, 0.3, STEEL)
			end
			Tailor.chain(b.list, { b:at("back", -0.8, 0.68, 0.31).Position, b:at("back", -0.4, 0.5, 0.36).Position, b:at("back", 0, 0.44, 0.38).Position, b:at("back", 0.4, 0.5, 0.36).Position, b:at("back", 0.8, 0.68, 0.31).Position }, 0.07, STEEL)
			mask(b, b:onDrape("back", 0, 0.46, -2.7, 0.8, 0.2, 0.95, 0.17), 1.5)
		end,
	}

	Clothes.Legs_OniWraps = trousers(COAL, {
		thigh = 0.07, calf = 0.1, bottom = -0.3, seam = SMOKE,
		hips = function(b)
			b:wrap(0.02, 0.18, 0.1, SMOKE)
			-- A split black coat skirt with a pale edge, and a white cloth tied at the side.
			b:drape(-1.24, 0.18, 0.1, COAL, { flare = 0.5, waves = 8, deep = 0.05, start = 0.05, gap = 0.9, curve = 1.0, lining = SMOKE, bands = { { 0, 0.05, GREY } } })
			b:shape("front", -0.24, -0.42, { -0.12, 0.5, 0.12, 0.5, 0.2, -0.46, 0.06, -0.36, -0.06, -0.5, -0.17, -0.4 }, 0.22, SNOWY, { edge = GREY })
			b:shape("front", 0.04, -0.34, { -0.09, 0.42, 0.09, 0.42, 0.14, -0.3, 0.02, -0.22, -0.12, -0.36 }, 0.2, GREY, { turn = 8 })
			b:bow("front", -0.12, 0.08, 0.24, 0, 0.6, SNOWY, GREY)
			for _, x in { -1, 1 } do
				b:pocket("front", x * 0.82, -0.12, 0.38, 0.32, 0.17, SMOKE, { flap = true, stitch = GREY, button = STEEL, deep = 0.06 })
			end
			b:cord("front", { 0.3, 0.06, 0.36, -0.3 }, 0.05, 0.2, BLOOD)
			b:tube({ b:at("front", 0.36, -0.3, 0.2).Position, b:at("front", 0.37, -0.6, 0.22).Position }, { 0.07, 0.14 }, BLOOD, { sides = 8, tip = "cut" })
		end,
		upper = function(b, side)
			b:strap(-0.2, 0.08, 0.1, SMOKE, STEEL, "front")
			b:strap(-0.38, 0.08, 0.1, SMOKE, STEEL, "front")
		end,
	})

	Clothes.Feet_OniGreaves = {
		LowerLeg = function(b)
			b:wrap(-0.62, 0.3, 0.12, COAL)
			-- Shin plates, one above the other, with red edges.
			b:shape("front", 0, 0.16, { -0.46, 0.2, 0, 0.42, 0.46, 0.2, 0.4, -0.18, 0, -0.32, -0.4, -0.18 }, 0.22, SMOKE, { edge = BLOOD, deep = 0.08 })
			b:shape("front", 0, -0.16, { -0.42, 0.16, 0.42, 0.16, 0.36, -0.14, 0, -0.26, -0.36, -0.14 }, 0.2, SNOWY, { edge = GREY, deep = 0.08 })
			b:shape("front", 0, -0.42, { -0.4, 0.14, 0.4, 0.14, 0.34, -0.12, 0, -0.2, -0.34, -0.12 }, 0.18, SMOKE, { edge = BLOOD, deep = 0.08 })
			b:shape("front", 0, 0.2, GEM, 0.26, BLOOD, { size = 0.13, edge = STEEL })
			b:strap(0.1, 0.08, 0.14, SMOKE, STEEL, "out")
			b:strap(-0.24, 0.08, 0.14, SMOKE, STEEL, "out")
		end,
		Foot = function(b)
			b:bootFoot({ sole = INK, upper = COAL, toe = SMOKE, thick = 0.2, heel = 0.06, trim = BLOOD })
			for _, x in { -1, 1 } do -- claws
				b:box(0.16, 0.12, 0.24, C(b.side * 0.045 + x * 0.3, 0.02, -0.92) * A(rad(12), 0, 0), SNOWY)
			end
			b:box(0.16, 0.12, 0.28, C(b.side * 0.045, 0.02, -0.94) * A(rad(12), 0, 0), SNOWY)
		end,
	}
end

return { Clothes = Clothes }
