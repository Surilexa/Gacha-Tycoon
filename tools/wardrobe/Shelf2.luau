-- Clothes for the outfit shop, second shelf: a lazy Sunday, the robot, the moon idol and the puffer pup.
local Tailor, Basics = require(script.Parent.Tailor), require(script.Parent.Shelf1)
local hex, V, C, A, rad = Color3.fromHex, Vector3.new, CFrame.new, CFrame.Angles, math.rad
local dark, light = Tailor.dark, Tailor.light
local sleeves, trousers, waistband = Basics.Sleeves, Basics.Trousers, Basics.Waistband
local STEEL, INK, SNOW, GOLD = hex("dfe3ec"), hex("17171c"), hex("fdfcfb"), hex("e8b85a")

local Clothes = {}

-- A tail or a ring of fur needs points on a flat loop around the body part.
local function ring(x, y, z, count, drop)
	local points = {}
	for index = 0, count do
		local angle = index / count * math.pi * 2
		table.insert(points, V(math.sin(angle) * x, y - (drop or 0) * (1 - math.cos(angle)) / 2, math.cos(angle) * z))
	end
	return points
end

-- Three stripes down a side.
local function stripes(b, bottom, top, lift, color)
	for index = -1, 1 do
		b:put("out", index * 0.13, (bottom + top) / 2, 0.07, top - bottom, lift + 0.012, color)
	end
end

-- A lazy Sunday ---------------------------------------------------------------------------------------------
do
	local GREY, SHADE, GLOSS, LILAC = hex("d3d3de"), hex("b9b9c9"), hex("1d1b22"), hex("a49bb8")
	Clothes.Outfit_LazySunday = sleeves({
		UpperTorso = function(b)
			-- The shiny bodice: panels, seams, a lace-up middle and a heart neckline.
			b:wrap(-0.82, 0.26, 0.05, GLOSS)
			b:shape("front", 0, 0.24, { -1, -0.1, 1, -0.1, 0.98, 0.1, 0.62, 0.2, 0.3, 0.17, 0.05, 0.04, -0.05, 0.04, -0.3, 0.17, -0.62, 0.2, -0.98, 0.1 }, 0.07, GLOSS, { edge = hex("4a4756") })
			for _, x in { -1, 1 } do
				b:cord("front", { x * 0.3, 0.38, x * 0.36, 0.05, x * 0.22, -0.4, x * 0.3, -0.8 }, 0.035, 0.065, hex("55525f"))
				b:cord("front", { x * 0.72, 0.4, x * 0.66, 0, x * 0.56, -0.4, x * 0.66, -0.8 }, 0.03, 0.065, hex("3e3b47"))
				b:shape("front", x * 0.52, 0.14, { -0.03, -0.18, 0.04, -0.14, 0.05, 0.1, -0.01, 0.16 }, 0.066, hex("8d8a9c"), { flip = x == -1, deep = 0.03 }) -- light on the gloss
				b:shape("front", x * 0.45, -0.52, { -0.02, -0.16, 0.03, -0.1, 0.03, 0.12, -0.01, 0.16 }, 0.066, hex("6b6878"), { flip = x == -1, deep = 0.03 })
			end
			b:laces("front", 0, -0.72, 0.18, 0.2, 0.07, STEEL, 6, 0.3)
			-- The cropped track jacket, open in front.
			b:wrap(0.12, 0.82, 0.13, GREY, { gap = 1.0, lining = SHADE })
			b:folds(0.2, 0.7, 0.22, 0.035, 4)
			for _, x in { -1, 1 } do
				b:zip("front", x * 0.52, 0.12, 0.8, 0.15, STEEL, SHADE, if x == 1 then 0.28 else false)
				b:put("front", x * 0.8, 0.62, 0.42, 0.045, 0.15, SHADE, x * -8)
			end
			b:ribs(0.04, 0.16, 0.1, SHADE, 8, { gap = 1.02 })
			b:hood(GREY, SHADE, light(GREY, 0.3), { wide = 0.34, front = 0.42 })
			b:cord("front", { -0.4, 0.66, -0.36, 0.5, -0.38, 0.24 }, 0.05, 0.2, SNOW)
			b:cord("front", { 0.4, 0.66, 0.37, 0.46, 0.4, 0.32 }, 0.05, 0.2, SNOW)
			b:put("front", -0.38, 0.2, 0.06, 0.1, 0.23, STEEL, 0, { shine = 0.3 })
			b:put("front", 0.4, 0.28, 0.06, 0.1, 0.23, STEEL, 0, { shine = 0.3 })
			b:shape("back", 0, -0.1, { -0.9, 0.22, -0.4, 0.2, 0, 0.12, 0.4, 0.2, 0.9, 0.22, 0.9, 0.3, -0.9, 0.3 }, 0.07, hex("33303c"))
		end,
		LowerTorso = function(b)
			b:shape("front", 0, 0, { -0.98, 0.22, 0.98, 0.22, 0.6, 0.02, 0.26, -0.24, -0.26, -0.24, -0.6, 0.02 }, 0.035, GLOSS, { edge = hex("4a4756"), deep = 0.03 })
			b:shape("back", 0, 0, { -0.98, 0.22, 0.98, 0.22, 0.7, -0.04, 0.3, -0.24, -0.3, -0.24, -0.7, -0.04 }, 0.035, GLOSS, { edge = hex("4a4756"), deep = 0.03 })
		end,
	}, GREY, SHADE, 0.14, function(b, side, isLower)
		stripes(b, if isLower then -0.23 else -0.6, if isLower then 0.5 else 0.44, if isLower then 0.18 else 0.15, SNOW)
	end, { belly = 0.03 })

	Clothes.Legs_LazyJoggers = trousers(GREY, {
		thigh = 0.13, calf = 0.17, bottom = -0.32, waist = SHADE, seam = SHADE, cloth = { belly = 0.03 },
		hips = function(b)
			b:ribs(0.0, 0.2, 0.1, SHADE, 12)
			Tailor.bow(b.list, b:at("front", 0, 0.08, 0.16), 0.36, SNOW, light(GREY, 0.3), 0.9)
			for _, x in { -1, 1 } do
				b:cord("front", { x * 0.95, 0.0, x * 0.72, -0.06, x * 0.66, -0.2 }, 0.05, 0.08, SNOW)
			end
		end,
		upper = function(b)
			stripes(b, -0.6, 0.6, 0.16, SNOW)
			b:cord("front", { b.side * 0.1, 0.55, b.side * 0.24, 0.3, b.side * 0.5, 0.12 }, 0.05, 0.14, SNOW)
		end,
		lower = function(b)
			stripes(b, -0.3, 0.6, 0.2, SNOW)
			b:ribs(-0.5, -0.3, 0.07, SHADE, 7)
		end,
	})

	-- Slippers with a sleepy bunny.
	local FLUFF, PINK = hex("f1eef6"), hex("f4b7c8")
	Clothes.Feet_BunnySlippers = {
		LowerLeg = function(b)
			b:tube(ring(0.56, -0.5, 0.56, 14), { 0.17, 0.17 }, FLUFF, { fur = 0.13, sides = 8 })
		end,
		Foot = function(b)
			local x = b.side * 0.04
			b:box(1.14, 0.1, 1.72, C(x, -0.12, -0.16), hex("cfc9dc"))
			b:box(1.1, 0.34, 1.12, C(x, 0.08, 0.06), FLUFF)
			b:box(1.12, 0.44, 0.78, C(x, 0.12, -0.6), FLUFF)
			b:box(1.0, 0.16, 0.6, C(x, 0.36, -0.52) * A(rad(-8), 0, 0), light(FLUFF, 0.4))
			for _, side in { -1, 1 } do
				Tailor.ear(b.list, C(x + side * 0.2, 0.36, -0.7) * A(rad(-14), rad(side * -14), rad(side * -34)), 0.6, 0.3, FLUFF, PINK, nil, 0.2)
				Tailor.plate(b.list, 0.085, 0.03, C(x + side * 0.24, 0.17, -1.0), INK)
				Tailor.plate(b.list, 0.03, 0.03, C(x + side * 0.22, 0.19, -1.015), SNOW)
				Tailor.plate(b.list, 0.13, 0.03, C(x + side * 0.36, 0.06, -0.995), PINK)
			end
			Tailor.heart(b.list, C(x, 0.09, -1.0), 0.09, hex("e98aa4"), 0.03)
			b:box(0.09, 0.014, 0.02, C(x - 0.035, 0.03, -0.995) * A(0, 0, rad(24)), hex("8a6b7c"))
			b:box(0.09, 0.014, 0.02, C(x + 0.035, 0.03, -0.995) * A(0, 0, rad(-24)), hex("8a6b7c"))
		end,
	}
end

-- The robot -------------------------------------------------------------------------------------------------
do
	local PINK, ROSE, PALE, MINT, SUIT, CREAM = hex("f58fb4"), hex("d9618f"), hex("fbc6d8"), hex("8df0d2"), hex("26262d"), hex("f7f4f4")
	Clothes.Head_PixelPal = { Head = function(b)
		local list = b.list
		-- A round white helmet, close to the head.
		b:special("helmet", C(0, 0.04, 0), CREAM, { size = V(1.52, 1.4, 1.46), round = 0.36 })
		b:special("helmet", C(0, 0.04, 0.34), hex("e9e2e3"), { size = V(1.55, 1.43, 0.05), round = 0.37, flat = true })
		b:special("helmet", C(0, -0.64, 0.02), hex("d9ced1"), { size = V(1.36, 0.14, 1.3), round = 0.06 })
		-- The screen, with a frame and a face.
		local screen = C(0, 0.06, -0.72)
		b:special("helmet", screen, PINK, { size = V(1.24, 1.06, 0.1), round = 0.2, flat = true })
		b:special("helmet", screen * C(0, 0, -0.035), PALE, { size = V(1.12, 0.94, 0.08), round = 0.16, flat = true })
		b:special("helmet", screen * C(0, 0, -0.055), hex("4fb89c"), { size = V(1.02, 0.84, 0.07), round = 0.13, flat = true })
		b:special("helmet", screen * C(0, -0.01, -0.062), MINT, { size = V(0.97, 0.79, 0.07), round = 0.11, flat = true })
		for index = 0, 4 do
			b:box(0.93, 0.012, 0.02, screen * C(0, -0.28 + index * 0.14, -0.092), hex("a9f7e0"))
		end
		for _, x in { -1, 1 } do
			b:special("helmet", screen * C(x * 0.23, 0.07, -0.095), SUIT, { size = V(0.13, 0.3, 0.03), round = 0.05, flat = true })
			b:box(0.055, 0.075, 0.03, screen * C(x * 0.23 + 0.025, 0.15, -0.105), SNOW)
			b:special("helmet", screen * C(x * 0.38, -0.12, -0.095), PINK, { size = V(0.13, 0.06, 0.02), round = 0.028, flat = true })
			b:box(0.09, 0.04, 0.03, screen * C(x * 0.04, -0.16, -0.098) * A(0, 0, rad(x * 34)), SUIT)
			-- The round speakers and the ears.
			local cup = C(x * 0.76, 0.04, 0.02) * A(0, 0, rad(90))
			Tailor.disc(list, 0.6, 0.16, cup, ROSE)
			Tailor.disc(list, 0.46, 0.05, cup * C(0, -x * 0.09, 0), MINT)
			Tailor.disc(list, 0.3, 0.06, cup * C(0, -x * 0.1, 0), SUIT)
			local ear = C(x * 0.44, 0.9, -0.08) * A(rad(6), 0, rad(-x * 9))
			b:special("helmet", ear, PINK, { size = V(0.28, 0.56, 0.24), round = 0.1 })
			b:special("helmet", ear * C(0, 0.02, -0.11), MINT, { size = V(0.15, 0.36, 0.05), round = 0.06, flat = true })
			b:box(0.3, 0.08, 0.26, ear * C(0, -0.14, 0), ROSE)
		end
	end }

	Clothes.Outfit_PixelPal = {
		UpperTorso = function(b)
			b:cover(0.04, SUIT)
			-- Armour plates on the belly.
			b:shape("front", 0, -0.46, { -0.4, 0.3, 0.4, 0.3, 0.46, 0.05, 0.3, -0.34, -0.3, -0.34, -0.46, 0.05 }, 0.1, PINK, { deep = 0.08, edge = PALE })
			b:shape("front", 0, -0.42, { -0.24, 0.2, 0.24, 0.2, 0.27, 0, 0.16, -0.2, -0.16, -0.2, -0.27, 0 }, 0.125, SUIT, { deep = 0.06, edge = hex("4a4a56") })
			for _, x in { -1, 1 } do
				b:shape("front", x * 0.78, -0.5, { -0.16, 0.2, 0.2, 0.24, 0.2, -0.3, -0.06, -0.3 }, 0.09, PINK, { deep = 0.07, edge = PALE, flip = x == -1 })
				b:line("front", { x * 0.55, -0.24, x * 0.52, -0.78 }, 0.025, 0.055, hex("4a4a56"))
				b:shape("back", x * 0.5, -0.5, { -0.28, 0.2, 0.3, 0.24, 0.24, -0.3, -0.12, -0.3 }, 0.09, PINK, { deep = 0.07, edge = PALE, flip = x == -1 })
			end
			-- The cropped jacket.
			b:wrap(-0.12, 0.82, 0.13, CREAM, { gap = 0.62, lining = hex("d8d0d2") })
			b:folds(-0.05, 0.7, 0.24, 0.032, 8)
			b:wrap(-0.18, -0.08, 0.15, SUIT, { gap = 0.6 })
			for _, x in { -1, 1 } do
				b:zip("front", x * 0.34, -0.12, 0.8, 0.155, STEEL, SUIT, if x == 1 then 0.15 else 0.4)
				b:zip("front", x * 0.68, -0.08, 0.46, 0.155, STEEL, SUIT, 0.1)
				b:put("front", x * 0.68, 0.56, 0.16, 0.12, 0.165, MINT)
			end
			b:shape("front", 0, 0.4, { -0.16, 0.1, 0.16, 0.1, 0.1, -0.08, 0, -0.14, -0.1, -0.08 }, 0.1, MINT, { deep = 0.06, edge = SNOW })
			b:put("front", 0, 0.12, 0.44, 0.08, 0.075, PINK)
			b:put("front", 0, 0.0, 0.36, 0.05, 0.075, ROSE)
			b:put("back", 0, 0.1, 1.1, 0.09, 0.155, SUIT)
			b:heart("back", 0, 0.42, 0.15, 0, 0.3, PINK)
			b:collar(CREAM, { rise = 0.2, flare = 0.1, front = 0.34, lift = 0.13, trim = SUIT })
		end,
		LowerTorso = function(b)
			b:wrap(-0.21, 0.21, 0.04, SUIT)
			b:shape("front", 0, -0.02, { -0.3, 0.2, 0.3, 0.2, 0.2, -0.16, 0, -0.26, -0.2, -0.16 }, 0.13, PINK, { deep = 0.09, edge = PALE })
			b:button("front", 0, 0.03, 0.14, 0.145, MINT)
		end,
		UpperArm = function(b, side)
			b:cover(0.13, CREAM, { belly = 0.03 })
			b:folds(-0.5, 0.2, 0.24, 0.036, 5 + side)
			b:strap(0.36, 0.07, 0.16, SUIT)
			b:line("out", { -0.3, 0.3, 0.1, -0.1 }, 0.06, 0.15, SUIT)
			b:put("out", 0, 0.16, 0.3, 0.2, 0.16, PINK)
			b:heart("out", 0, 0.16, 0.175, 0, 0.13, SNOW)
		end,
		LowerArm = function(b, side)
			b:wrap(-0.34, 0.54, 0.17, CREAM, { belly = 0.05 })
			b:folds(-0.3, 0.46, 0.18, 0.042, 9 + side)
			b:line("out", { -0.36, 0.2, 0.1, -0.16 }, 0.05, 0.2, SUIT)
			b:ribs(-0.5, -0.32, 0.09, SUIT, 7)
		end,
		Hand = function(b)
			b:wrap(-0.17, 0.12, 0.05, SNOW)
			for index = -1, 1 do
				b:put("front", index * 0.3, -0.02, 0.22, 0.2, 0.08, SNOW)
				b:put("front", index * 0.3, 0.04, 0.12, 0.05, 0.09, MINT)
			end
			b:put("out", 0, 0, 0.5, 0.2, 0.075, PINK)
		end,
	}

	Clothes.Legs_PixelPal = {
		LowerTorso = function(b)
			b:cover(0.05, SUIT)
			for _, x in { -1, 1 } do
				b:shape("front", x * 0.66, 0.0, { -0.24, 0.18, 0.34, 0.2, 0.34, -0.2, 0.04, -0.2 }, 0.1, PINK, { edge = PALE, flip = x == -1 })
				b:button(if x == 1 then "right" else "left", 0, 0, 0.26, 0.1, ROSE)
				b:button(if x == 1 then "right" else "left", 0, 0, 0.15, 0.115, MINT)
			end
		end,
		UpperLeg = function(b)
			b:cover(0.05, SUIT)
			b:line("in", { 0, -0.6, 0, 0.6 }, 0.03, 0.06, hex("44444f"))
			for _, face in { "front", "back" } do
				b:shape(face, 0, 0.2, { -0.5, 0.42, 0.5, 0.42, 0.5, -0.1, 0.24, -0.34, -0.24, -0.34, -0.5, -0.1 }, 0.11, PINK, { edge = PALE, deep = 0.08 })
				b:shape(face, 0, 0.2, { -0.24, 0.2, 0.24, 0.2, 0.12, -0.12, -0.12, -0.12 }, 0.125, ROSE, { edge = PINK })
			end
			b:shape("out", 0, 0.16, { -0.5, 0.46, 0.5, 0.46, 0.5, -0.12, 0, -0.42, -0.5, -0.12 }, 0.115, PINK, { edge = PALE, deep = 0.08 })
			b:shape("out", 0, 0.24, { -0.12, 0.2, 0.12, 0.2, 0.12, -0.2, 0, -0.3, -0.12, -0.2 }, 0.13, MINT, { edge = SNOW })
		end,
		LowerLeg = function(b)
			b:wrap(-0.61, 0.61, 0.07, SUIT)
			-- The knee and its joint.
			b:shape("front", 0, 0.4, { -0.36, 0.26, 0.36, 0.26, 0.5, 0, 0.3, -0.3, -0.3, -0.3, -0.5, 0 }, 0.2, PINK, { edge = PALE, deep = 0.14 })
			b:shape("front", 0, 0.42, { -0.18, 0.1, 0.18, 0.1, 0.1, -0.12, -0.1, -0.12 }, 0.215, SNOW, { edge = PALE })
			for _, face in { "out", "in" } do
				Tailor.plate(b.list, 0.52, 0.1, b:at(face, 0, 0.4, 0.13), ROSE)
				Tailor.plate(b.list, 0.38, 0.05, b:at(face, 0, 0.4, 0.19), MINT)
				Tailor.plate(b.list, 0.24, 0.05, b:at(face, 0, 0.4, 0.21), SUIT)
			end
			b:shape("out", 0, -0.2, { -0.12, 0.36, 0.3, 0.36, 0.44, 0.1, 0.2, -0.38, -0.1, -0.38, 0.1, 0 }, 0.12, PINK, { edge = PALE, deep = 0.06 })
			b:shape("back", 0, -0.12, { -0.34, 0.42, 0.34, 0.42, 0.42, 0.1, 0.24, -0.4, -0.24, -0.4, -0.42, 0.1 }, 0.12, ROSE, { edge = PINK, deep = 0.06 })
			b:put("front", 0, -0.2, 0.05, 0.6, 0.085, MINT)
			b:strap(-0.06, 0.05, 0.085, hex("44444f"))
		end,
	}

	Clothes.Feet_PixelBoots = {
		LowerLeg = function(b)
			b:shape("front", 0, -0.42, { -0.4, 0.2, 0.4, 0.2, 0.46, -0.2, -0.46, -0.2 }, 0.17, PINK, { edge = PALE, deep = 0.1 })
			b:put("front", 0, -0.36, 0.34, 0.18, 0.19, MINT)
			b:put("front", 0, -0.36, 0.26, 0.1, 0.2, light(MINT, 0.5))
			b:wrap(-0.62, -0.4, 0.13, SNOW)
			b:wrap(-0.42, -0.36, 0.15, ROSE)
			b:put("back", 0, -0.44, 0.5, 0.24, 0.17, PINK)
		end,
		Foot = function(b)
			b:shoe({ sole = PINK, tread = SUIT, mid = ROSE, upper = SNOW, toe = SUIT, heel = PINK, side = MINT, stripes = ROSE, tongue = PINK, lace = SUIT, tall = 0.46, thick = 0.26 })
			for _, x in { -1, 1 } do
				b:shape(if x == 1 then "out" else "in", -0.2, 0.06, { -0.3, 0.12, 0.2, 0.14, 0.34, -0.1, -0.34, -0.1 }, 0.17, PINK, { edge = PALE, deep = 0.05, flip = false })
			end
		end,
	}

	Clothes.Back_PlugTail = {
		LowerTorso = function(b)
			local path = { V(0, 0, 0.5), V(0.02, -0.34, 0.92), V(0.24, -0.92, 1.24), V(0.8, -1.2, 1.4), V(1.34, -0.9, 1.42), V(1.5, -0.3, 1.36), V(1.36, 0.2, 1.3) }
			b:tube(path, { 0.16, 0.16 }, SUIT, { sides = 10, steps = 8 })
			local line = Tailor.curve(path, 6)
			for index = 3, #line - 1, 2 do -- the ribs of the cable
				Tailor.disc(b.list, 0.2, 0.04, CFrame.lookAt(line[index], line[index + 1]) * A(rad(90), 0, 0), hex("3c3c46"))
			end
			for _, index in { 12, 24 } do
				local at = CFrame.lookAt(line[index], line[index + 1])
				b:box(0.3, 0.3, 0.22, at, PINK)
				b:box(0.32, 0.32, 0.06, at, MINT)
			end
			local tip = CFrame.lookAt(line[#line], line[#line] * 2 - line[#line - 1])
			b:box(0.36, 0.28, 0.34, tip * C(0, 0, -0.1), PINK)
			b:box(0.3, 0.22, 0.16, tip * C(0, 0, -0.32), PALE)
			for _, x in { -1, 1 } do
				b:box(0.07, 0.11, 0.26, tip * C(x * 0.08, 0, -0.48), STEEL, { shine = 0.4 })
			end
			b:box(0.1, 0.03, 0.2, tip * C(0, 0.15, -0.1), MINT)
			Tailor.disc(b.list, 0.42, 0.12, C(0, 0, 0.56) * A(rad(90), 0, 0), ROSE)
		end,
	}
end

-- The moon idol ---------------------------------------------------------------------------------------------
do
	local TWEED, TEAL, DEEP, NIGHT, CREAM = hex("c9bcd6"), hex("2c9c98"), hex("1c6f70"), hex("211d2b"), hex("fbf7f0")
	local PLAID = { pattern = { "plaid", 0.42, { 0, 0.05, "4b3d63" }, { 0.14, 0.02, "7b6b95" }, { 0.5, 0.035, "f6f0fb" }, { 0.76, 0.02, "2c9c98" } } }
	local function plaid(more)
		local how = table.clone(PLAID)
		for key, value in more or {} do
			how[key] = value
		end
		return how
	end
	Clothes.Head_MoonBeret = { Head = function(b)
		local list = b.list
		local at = C(0.1, 0.5, 0.04) * A(0, 0, rad(-8))
		Tailor.special(list, "dome", at, TWEED, { across = 1.72, tall = 0.42, band = 0.06, power = 2.2, parts = false })
		Tailor.disc(list, 1.36, 0.16, at * C(0, -0.04, 0), NIGHT)
		Tailor.disc(list, 1.7, 0.06, at * C(0, 0.04, 0), dark(TWEED, 0.14))
		for index = 0, 5 do -- checks on the cloth
			local turn = at * A(0, index * math.pi / 3, 0)
			local arc, thin = {}, {}
			for step = 0, 6 do
				local u = step / 6 * 0.96
				table.insert(arc, turn:PointToWorldSpace(V(0, 0.07 + u * 0.36, -(1 - u ^ 2.2) ^ (1 / 2.2) * 0.865)))
				table.insert(thin, (turn * A(0, 0.12, 0)):PointToWorldSpace(V(0, 0.07 + u * 0.36, -(1 - u ^ 2.2) ^ (1 / 2.2) * 0.862)))
			end
			b:tube(arc, { 0.035, 0.035 }, hex("4b3d63"), { sides = 5, steps = 2 })
			b:tube(thin, { 0.018, 0.018 }, TEAL, { sides = 5, steps = 2 })
		end
		-- A crescent moon with a star, and a bow behind it.
		local pin = C(-0.44, 0.78, -0.56) * A(rad(16), rad(30), rad(8))
		local moon = {}
		for index = 0, 10 do
			local angle = rad(40 + index * 28)
			table.insert(moon, math.cos(angle) * 0.2)
			table.insert(moon, math.sin(angle) * 0.2)
		end
		for index = 9, 1, -1 do
			local angle = rad(40 + index * 28)
			table.insert(moon, math.cos(angle) * 0.155 + 0.07)
			table.insert(moon, math.sin(angle) * 0.155 + 0.02)
		end
		Tailor.special(list, "shape", pin, GOLD, { points = moon, deep = 0.06, edge = hex("fbe3a4"), back = true })
		Tailor.star(list, pin * C(0.1, 0.03, -0.02), 0.17, hex("fff0c4"), 5, 0.5, 0.05)
		Tailor.bow(list, C(0.74, 0.5, 0.26) * A(0, rad(-70), 0), 0.62, NIGHT, TEAL, 0.8)
	end }

	Clothes.Outfit_MoonIdol = {
		UpperTorso = function(b)
			b:cover(0.08, TWEED, plaid())
			b:folds(-0.7, 0.1, 0.32, 0.022, 3)
			-- The front edge, the buttons and the pockets.
			b:put("front", 0.08, -0.12, 0.035, 1.36, 0.1, NIGHT)
			for _, x in { -1, 1 } do
				for index = 0, 2 do
					b:button("front", x * 0.2 + 0.02, -0.02 - index * 0.28, 0.12, 0.11, GOLD, { shine = 0.4 })
					b:button("front", x * 0.2 + 0.02, -0.02 - index * 0.28, 0.06, 0.122, light(GOLD, 0.5))
				end
				b:put("front", x * 0.64, -0.36, 0.42, 0.09, 0.11, NIGHT, x * 6)
				b:put("front", x * 0.64, -0.34, 0.4, 0.05, 0.12, CREAM, x * 6)
				b:cord("front", { x * 0.95, 0.5, x * 0.6, 0.1, x * 0.56, -0.4, x * 0.66, -0.8 }, 0.03, 0.09, hex("8b7ba4"))
				b:cord("back", { x * 0.95, 0.4, x * 0.56, 0.0, x * 0.4, -0.8 }, 0.03, 0.09, hex("8b7ba4"))
			end
			b:put("back", 0, 0, 0.03, 1.5, 0.095, hex("8b7ba4"))
			b:collar(CREAM, { rise = 0.12, drop = 0.24, point = 0.26, wide = 0.34, front = 0.1, lift = 0.1, trim = NIGHT })
			-- The cravat with a brooch.
			b:shape("front", -0.02, 0.36, { -0.1, 0.2, 0.1, 0.2, 0.17, -0.12, 0, -0.34, -0.17, -0.12 }, 0.2, TEAL, { deep = 0.07 })
			b:shape("front", 0.05, 0.3, { -0.02, 0.2, 0.08, 0.2, 0.15, -0.14, 0.03, -0.22 }, 0.225, dark(TEAL, 0.12), { deep = 0.05 })
			b:shape("front", 0, 0.58, { 0, 0.11, 0.09, 0, 0, -0.11, -0.09, 0 }, 0.27, hex("7fe8e0"), { deep = 0.06, edge = GOLD })
			b:star("front", 0.66, 0.3, 0.12, 0, 0.17, GOLD, 5, 0.5, 0.04)
		end,
		LowerTorso = function(b)
			b:wrap(-0.06, 0.22, 0.15, TWEED, plaid())
			b:wrap(0.0, 0.17, 0.175, TEAL)
			b:buckle("front", 0, 0.085, 0.26, 0.2, 0.2, GOLD)
			for index = 1, 3 do -- gold chains on both sides
				for _, side in { -1, 1 } do
					local drop = {}
					for step = 0, 8 do
						table.insert(drop, V(side * (0.2 + step / 8 * 0.72), 0.04 - math.sin(step / 8 * math.pi) * (0.08 + index * 0.1), -0.71 - index * 0.01 - math.sin(step / 8 * math.pi) * (0.05 + index * 0.05)))
					end
					if index < 3 or side == 1 then
						Tailor.chain(b.list, drop, 0.05, GOLD)
					end
				end
			end
			Tailor.bow(b.list, b:at("front", 0.92, 0.08, 0.24), 0.36, TEAL, DEEP, 0.6)
		end,
		UpperArm = function(b, side)
			b:cover(0.08, TWEED, plaid())
			b:folds(-0.5, 0.2, 0.3, 0.026, 4 + side)
			b:cord("out", { -0.52, 0.46, 0, 0.5, 0.52, 0.46 }, 0.035, 0.09, hex("8b7ba4"))
		end,
		LowerArm = function(b, side)
			b:wrap(-0.2, 0.54, 0.105, TWEED, plaid())
			b:folds(-0.1, 0.46, 0.24, 0.03, 8 + side)
			b:wrap(-0.46, -0.18, 0.15, CREAM)
			b:wrap(-0.24, -0.2, 0.165, NIGHT)
			b:wrap(-0.45, -0.41, 0.165, NIGHT)
			b:button("out", 0, -0.32, 0.12, 0.17, GOLD, { shine = 0.4 })
		end,
		Hand = function(b)
			b:wrap(-0.1, 0.16, 0.04, NIGHT)
			b:strap(0.1, 0.05, 0.06, TEAL)
			b:button("front", 0, 0.02, 0.09, 0.055, GOLD)
		end,
	}

	Clothes.Legs_MoonRuffles = {
		LowerTorso = function(b)
			b:cover(0.04, NIGHT)
			for index = 0, 2 do -- three frills
				b:drape(-0.3 - index * 0.24, 0.05 - index * 0.2, 0.07 + index * 0.06, if index == 1 then dark(TEAL, 0.1) else TEAL, { flare = 0.14, waves = 20, deep = 0.045, start = 0.2, lining = DEEP, bands = { { 0, 0.05, NIGHT }, { 0.08, 0.02, light(TEAL, 0.5) } } })
			end
			-- The checked skirt over them, open in front.
			b:drape(-0.86, 0.2, 0.1, TWEED, plaid({ flare = 0.5, waves = 16, pleats = true, deep = 0.045, start = 0.15, gap = 0.7, lining = hex("6d5f86"), bands = { { 0.0, 0.06, NIGHT }, { 0.1, 0.025, GOLD } } }))
			-- The long sash behind.
			local at = C(0, 0.06, 0.78) * A(0, math.pi, 0)
			Tailor.bow(b.list, at, 1.3, NIGHT, TEAL, false)
			for _, side in { -1, 1 } do
				for layer = 0, 1 do
					Tailor.special(b.list, "shape", at * C(side * (0.24 + layer * 0.16), -0.1, 0.02 + layer * 0.1) * A(rad(36 + layer * 7), 0, rad(side * (13 + layer * 9))), if layer == 0 then NIGHT else TEAL, {
						points = { -0.1, 0.1, 0.1, 0.1, 0.27, -0.8, 0.36, -1.72, 0.06, -1.44, -0.24, -1.8, -0.2, -0.8 }, deep = 0.05, back = true, edge = if layer == 0 then hex("3d3750") else light(TEAL, 0.35),
					})
				end
			end
		end,
	}

	Clothes.Feet_MoonBoots = {
		UpperLeg = function(b, side)
			if side == -1 then
				b:wrap(-0.61, -0.02, 0.04, NIGHT)
				b:strap(0.0, 0.07, 0.06, NIGHT)
				b:strap(0.15, 0.06, 0.05, NIGHT)
				b:heart("front", 0, 0.0, 0.075, 0, 0.11, GOLD)
			end
		end,
		LowerLeg = function(b, side)
			local color = if side == -1 then NIGHT else TEAL
			b:wrap(-0.61, if side == -1 then 0.61 else 0.26, 0.06, color)
			if side == 1 then
				b:wrap(0.2, 0.28, 0.08, CREAM)
				b:shape("out", 0, 0.08, { 0, 0.07, 0.06, 0, 0, -0.07, -0.06, 0 }, 0.08, GOLD)
			end
			-- The boot with its turned-down cuff.
			b:wrap(-0.62, -0.18, 0.11, NIGHT)
			b:wrap(-0.26, -0.08, 0.16, TEAL)
			b:wrap(-0.27, -0.235, 0.175, GOLD)
			b:laces("front", 0, -0.6, -0.3, 0.34, 0.125, GOLD, 3)
			b:star("out", 0, -0.18, 0.19, 0, 0.2, GOLD, 5, 0.5, 0.04)
		end,
		Foot = function(b)
			b:bootFoot({ sole = hex("e3c690"), upper = NIGHT, toe = hex("332d42"), heel = 0.1, thick = 0.12, trim = GOLD })
		end,
	}
end

-- The puffer pup --------------------------------------------------------------------------------------------
do
	local COAL, MINT, LILAC, FUR, TOP = hex("33323d"), hex("6fe0c0"), hex("b79cf0"), hex("fbfafd"), hex("9c9aa8")
	Clothes.Outfit_PufferPup = {
		UpperTorso = function(b)
			-- A short top, then the open puffer jacket.
			b:wrap(-0.1, 0.56, 0.04, TOP)
			b:folds(-0.05, 0.5, 0.3, 0.02, 3)
			b:wrap(-0.13, -0.07, 0.055, COAL)
			b:put("front", 0, 0.2, 0.03, 0.62, 0.05, COAL)
			b:put("front", -0.24, 0.6, 0.08, 0.36, 0.045, TOP)
			b:put("front", 0.24, 0.6, 0.08, 0.36, 0.045, TOP)
			for index = 0, 1 do
				b:wrap(-0.2 + index * 0.29, 0.1 + index * 0.29, 0.13, COAL, { gap = 0.86, belly = 0.07, lining = hex("22212a"), round = 0.24 })
				b:folds(-0.16 + index * 0.29, 0.08 + index * 0.29, 0.14, 0.02, 3 + index, "gather")
			end
			b:wrap(0.38, 0.62, 0.16, MINT, { gap = 0.86, belly = 0.06, lining = hex("22212a"), round = 0.24 })
			b:wrap(-0.24, -0.17, 0.15, MINT, { gap = 0.88 })
			for _, x in { -1, 1 } do
				b:zip("front", x * 0.44, -0.2, 0.4, 0.2, STEEL, INK, if x == 1 then -0.02 else false)
				b:put("front", x * 0.74, 0.02, 0.32, 0.24, 0.215, hex("44424f"))
				b:put("front", x * 0.74, 0.12, 0.34, 0.07, 0.23, MINT)
				b:hanging("front", x * 0.52, 0.1, 0.3, 0.05, 0.24, MINT, STEEL)
			end
			b:shape("front", 0.74, 0.0, { 0, 0.1, 0.035, 0.03, 0.09, 0, 0.035, -0.03, 0, -0.1, -0.035, -0.03, -0.09, 0, -0.035, 0.03 }, 0.235, LILAC)
			b:shape("back", 0, 0.06, { 0, 0.26, 0.07, 0.08, 0.2, 0, 0.07, -0.08, 0, -0.26, -0.07, -0.08, -0.2, 0, -0.07, 0.08 }, 0.23, MINT, { edge = SNOW })
			-- The fur of the hood, and headphones around the neck.
			b:tube({ V(-0.5, 0.5, -0.7), V(-0.9, 0.72, -0.4), V(-1.0, 0.8, 0.1), V(-0.7, 0.78, 0.62), V(0, 0.72, 0.8), V(0.7, 0.78, 0.62), V(1.0, 0.8, 0.1), V(0.9, 0.72, -0.4), V(0.5, 0.5, -0.7) }, { 0.26, 0.36, 0.42, 0.5, 0.58, 0.5, 0.42, 0.36, 0.26 }, FUR, { fur = 0.22, sides = 12 })
			b:tube({ V(-0.62, 0.86, -0.42), V(-0.72, 0.98, 0.1), V(-0.4, 1.02, 0.64), V(0, 1.02, 0.74), V(0.4, 1.02, 0.64), V(0.72, 0.98, 0.1), V(0.62, 0.86, -0.42) }, { 0.1, 0.1 }, SNOW, { sides = 8 })
			for _, x in { -1, 1 } do
				local at = C(x * 0.56, 0.78, -0.62) * A(rad(20), rad(x * -28), 0)
				Tailor.plate(b.list, 0.44, 0.22, at, SNOW)
				Tailor.plate(b.list, 0.36, 0.06, at * C(0, 0, -0.12), INK)
				Tailor.cross(b.list, at * C(0, 0, -0.16) * A(0, 0, rad(45)), 0.18, MINT, 0.04)
			end
		end,
		UpperArm = function(b, side)
			for index = 0, 2 do
				b:wrap(-0.62 + index * 0.4, -0.21 + index * 0.4, 0.12, COAL, { belly = 0.09, round = 0.24 })
				b:folds(-0.58 + index * 0.4, -0.24 + index * 0.4, 0.14, 0.02, index + 2, "gather")
			end
			b:strap(-0.2, 0.1, 0.235, SNOW, STEEL, "out")
			b:hanging("out", 0.3, -0.2, 0.34, 0.09, 0.3, SNOW, MINT)
			b:shape("out", 0, 0.24, { 0, 0.13, 0.045, 0.04, 0.12, 0, 0.045, -0.04, 0, -0.13, -0.045, -0.04, -0.12, 0, -0.045, 0.04 }, 0.23, if side == 1 then MINT else LILAC)
		end,
		LowerArm = function(b, side)
			for index = 0, 1 do
				b:wrap(-0.3 + index * 0.42, 0.14 + index * 0.42, 0.16, COAL, { belly = 0.1, round = 0.24 })
				b:folds(-0.27 + index * 0.42, 0.11 + index * 0.42, 0.14, 0.022, index + 5, "gather")
			end
			b:strap(0.13, 0.1, 0.285, SNOW, STEEL, "out")
			b:hanging("out", -0.28, 0.13, 0.3, 0.09, 0.35, SNOW, MINT)
			b:wrap(-0.37, -0.28, 0.18, MINT)
			b:ribs(-0.5, -0.36, 0.1, COAL, 7)
			-- A fringe that fades from mint to lilac.
			for index = -2, 2 do
				local long = 0.62 - math.abs(index) * 0.09
				for part = 0, 2 do
					b:shape("out", index * 0.1, -0.4 - part * long / 3, { -0.06, 0, 0.06, 0, if part == 2 then 0.0 else 0.055, -long / 3 - 0.01, if part == 2 then -0.01 else -0.055, -long / 3 - 0.01 }, 0.16 + (index % 2) * 0.02, MINT:Lerp(LILAC, part / 2), { deep = 0.03, back = true })
				end
			end
		end,
	}

	Clothes.Legs_PupShorts = {
		LowerTorso = function(b)
			b:cover(0.06, SNOW)
			b:wrap(0.06, 0.2, 0.08, hex("e6e4ee"))
			b:put("front", 0, -0.08, 0.03, 0.22, 0.075, hex("c9c6d6"))
			b:wrap(0.03, 0.15, 0.1, MINT, {})
			b:buckle("front", 0, 0.09, 0.25, 0.18, 0.13, STEEL)
			for index = 1, 4 do
				b:button("front", 0.2 + index * 0.13, 0.09, 0.045, 0.115, SNOW)
			end
			b:hanging("front", -0.34, 0.06, 0.42, 0.08, 0.15, MINT, STEEL, 12)
			for _, x in { -0.62, 0.62 } do
				b:put("front", x, 0.1, 0.06, 0.2, 0.13, SNOW)
				b:put("back", x, 0.1, 0.06, 0.2, 0.13, SNOW)
			end
		end,
		UpperLeg = function(b, side)
			b:wrap(0.12, 0.61, 0.09, SNOW, { low = 0.12 })
			b:folds(0.16, 0.56, 0.22, 0.026, 4 + side)
			b:stitch("front", { -0.55, 0.2, 0.55, 0.2 }, 0.125, hex("b9b5cb"))
			b:cord("front", { side * 0.1, 0.55, side * 0.26, 0.38, side * 0.52, 0.34 }, 0.03, 0.115, hex("c9c6d6"))
			b:pocket("back", 0, 0.42, 0.5, 0.3, 0.1, hex("f0eef6"), { stitch = hex("b9b5cb"), deep = 0.03 })
			b:jagged(0.13, 0.13, 0.115, SNOW, 0.09)
			b:put("out", 0, 0.3, 0.09, 0.3, 0.125, MINT)
		end,
	}

	Clothes.Feet_DripKicks = {
		LowerLeg = function(b)
			b:wrap(-0.61, 0.28, 0.05, hex("8d83a8"), { below = hex("a79dc4") })
			b:wrap(0.2, 0.3, 0.07, MINT)
			b:wrap(0.09, 0.13, 0.06, LILAC)
			b:wrap(-0.62, -0.36, 0.13, SNOW)
			b:wrap(-0.42, -0.35, 0.15, COAL)
			b:strap(-0.52, 0.09, 0.15, COAL, STEEL, "out")
		end,
		Foot = function(b)
			b:shoe({ sole = MINT, tread = hex("4fc7a6"), upper = SNOW, toe = SNOW, heel = COAL, side = COAL, tongue = LILAC, lace = COAL, tall = 0.5, thick = 0.24 })
			-- The sole drips up over the shoe.
			for seed, name in { "front", "out", "back" } do
				b:drips(name, -0.1, 0.12, 0.26, if name == "front" then 0.485 elseif name == "back" then 0.17 else 0.16, MINT, 5, seed)
			end
			for index = 0, 1 do
				b:box(1.12, 0.09, 0.14, C(b.side * 0.045, 0.32 + index * 0.13, -0.62 + index * 0.2) * A(rad(-20), 0, 0), COAL)
				b:box(0.14, 0.12, 0.16, C(b.side * 0.4, 0.33 + index * 0.13, -0.63 + index * 0.2) * A(rad(-20), 0, 0), LILAC)
			end
		end,
	}

	Clothes.Back_CreamTail = {
		LowerTorso = function(b)
			b:tube({ V(0, 0.05, 0.5), V(0.04, 0.12, 0.9), V(0.12, 0.05, 1.36), V(0.2, -0.32, 1.72), V(0.24, -0.86, 1.78), V(0.2, -1.36, 1.56) }, { 0.2, 0.46, 0.66, 0.72, 0.56, 0.1 }, hex("f4e6cf"), { fur = 0.23, sides = 16, colors = { hex("eedcc0"), hex("f4e6cf"), hex("f4e6cf"), hex("f8efdf"), SNOW, SNOW } })
			Tailor.bow(b.list, C(0.03, 0.34, 0.78) * A(rad(-20), math.pi, 0), 0.5, MINT, LILAC)
		end,
	}
end

return { Clothes = Clothes, Ring = ring, Stripes = stripes }
