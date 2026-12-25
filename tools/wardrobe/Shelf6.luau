-- Clothes for the outfit shop, sixth shelf: the kitty trapper, the rose zip hoodie, the web corset, the ghost fish, the scarlet courier, the
-- night rabbit, rose and thorn, the plush cardigan and the teddy cape.
local Tailor, Basics, Shapes = require(script.Parent.Tailor), require(script.Parent.Shelf1), require(script.Parent.Shelf3)
local hex, V, C, A, rad = Color3.fromHex, Vector3.new, CFrame.new, CFrame.Angles, math.rad
local dark, light = Tailor.dark, Tailor.light
local sleeves, trousers, waistband = Basics.Sleeves, Basics.Trousers, Basics.Waistband
local SPARK, GEM, LEAF = Shapes.Spark, Shapes.Gem, Shapes.Leaf
local STEEL, INK, SNOW = hex("dfe3ec"), hex("17171c"), hex("fdfcfb")

local Clothes = {}

-- The kitty trapper hat --------------------------------------------------------------------------------------
do
	local MILK, PINK, ROSE, WINE = hex("fbf4f5"), hex("f6bfd4"), hex("ee8db2"), hex("c4557f")
	Clothes.Head_KittyTrapper = { Head = function(b)
		local list = b.list
		local top = C(0, 0.1, 0.02)
		Tailor.special(list, "dome", top, PINK, { across = 1.62, tall = 0.88, band = 0.14, power = 2.5, parts = false })
		-- Soft pink fur in rows.
		for row = 0, 5 do
			local u = 0.06 + row * 0.155
			local reach = (1 - u ^ 2.5) ^ (1 / 2.5) * 0.81
			local count = math.max(5, math.round(20 * reach / 0.81))
			for index = 0, count - 1 do
				local at = top * A(0, (index + row % 2 * 0.5) / count * math.pi * 2, 0) * C(0, 0.14 + u * 0.74, -reach) * A(rad(10 + u * 56), 0, 0)
				Tailor.special(list, "shape", at, if (index + row) % 3 == 0 then light(PINK, 0.3) elseif (index * 2 + row) % 5 == 0 then dark(PINK, 0.08) else PINK, { points = { -0.13, 0.1, 0.13, 0.1, 0.1, -0.06, 0, -0.17, -0.1, -0.06 }, deep = 0.09, bevel = 0.035 })
			end
		end
		-- The folded front with a sleepy cat face.
		for index = -4, 4 do
			local at = A(0, rad(-index * 15), 0) * C(0, 0.36, -0.86) * A(rad(-5), 0, 0)
			b:box(0.27, 0.52, 0.13, at, MILK)
			b:box(0.25, 0.07, 0.15, at * C(0, -0.25, 0), light(PINK, 0.4))
		end
		for _, x in { -1, 1 } do
			local eye = A(0, rad(-x * 19), 0) * C(0, 0.36, -0.94) * A(rad(-5), 0, 0)
			Tailor.plate(list, 0.13, 0.04, eye, ROSE)
			Tailor.plate(list, 0.045, 0.03, eye * C(-0.02, 0.025, -0.03), SNOW)
			for index = -1, 1 do
				b:box(0.02, 0.07, 0.03, A(0, rad(-x * (29 + index * 2.6)), 0) * C(0, 0.27, -0.935) * A(0, 0, rad(-16)), PINK)
			end
			b:box(0.09, 0.022, 0.03, A(0, rad(-x * 2.6), 0) * C(0, 0.305, -0.94) * A(0, 0, rad(x * 26)), ROSE)
			-- The ears.
			Tailor.ear(list, C(x * 0.56, 0.72, -0.04) * A(rad(2), rad(-x * 10), rad(-x * 20)), 0.66, 0.6, MILK, PINK, nil, 0.04)
			-- Flaps over the ears, with a bow and a pompom on a ribbon.
			b:box(0.2, 0.86, 0.74, C(x * 0.79, -0.24, 0.0) * A(0, 0, rad(x * 3)), MILK)
			b:box(0.05, 0.74, 0.6, C(x * 0.68, -0.24, 0.0) * A(0, 0, rad(x * 3)), PINK)
			b:box(0.17, 0.24, 0.54, C(x * 0.8, -0.74, 0.0), MILK)
			Tailor.bow(list, C(x * 0.86, 0.1, -0.44) * A(0, rad(-x * 40), 0), 0.56, ROSE, PINK, 0.8)
			b:cord("front", { x * 0.8, -0.84, x * 0.82, -1.04 }, 0.05, -0.6, ROSE)
			b:tube({ V(x * 0.82, -1.0, 0), V(x * 0.83, -1.22, 0), V(x * 0.83, -1.42, 0) }, { 0.3, 0.46, 0.3 }, MILK, { fur = 0.11, sides = 12, steps = 4 })
			Tailor.bow(list, C(x * 0.83, -0.98, -0.2), 0.42, PINK, ROSE, 0.6)
			for index = 0, 1 do
				b:tube({ (C(x * (0.7 + index * 0.2), 0.0, -0.52)).Position, (C(x * (0.7 + index * 0.22), -0.24 - index * 0.1, -0.54)).Position }, { 0.03, 0.07 }, PINK, { sides = 6 })
			end
		end
		-- A pin with a tiny bunny, and a bow on the ear.
		local pal = A(0, rad(34), 0) * C(0, 0.64, -0.92)
		Tailor.plate(list, 0.27, 0.12, pal, SNOW)
		for _, x in { -1, 1 } do
			b:box(0.075, 0.2, 0.09, pal * C(x * 0.07, 0.18, 0) * A(0, 0, rad(-x * 10)), SNOW)
			b:box(0.035, 0.13, 0.03, pal * C(x * 0.07, 0.18, -0.05) * A(0, 0, rad(-x * 10)), PINK)
			Tailor.plate(list, 0.04, 0.03, pal * C(x * 0.06, 0.0, -0.07), WINE)
		end
		Tailor.plate(list, 0.035, 0.03, pal * C(0, -0.04, -0.07), ROSE)
		Tailor.bow(list, C(-0.5, 0.96, -0.36) * A(rad(-14), rad(16), rad(14)), 0.56, ROSE, WINE, 0.5)
	end }
end

-- The rose zip hoodie ----------------------------------------------------------------------------------------
do
	local ROSE, SHADE, LINING = hex("f4a6bf"), hex("e287a5"), hex("e9e3e6")
	Clothes.Outfit_RoseZip = sleeves({
		UpperTorso = function(b)
			b:cover(0.11, ROSE)
			b:folds(-0.75, 0.4, 0.26, 0.034, 5)
			b:zip("front", 0, -0.82, 0.74, 0.135, STEEL, SHADE, 0.56)
			for _, x in { -1, 1 } do
				b:shape("front", x * 0.5, -0.46, { -0.38, -0.34, 0.4, -0.34, 0.4, 0.02, 0.14, 0.34, -0.38, 0.34 }, 0.17, light(ROSE, 0.12), { flip = x == -1, deep = 0.06, edge = SHADE })
				b:stitch("front", { x * 0.14, -0.17, x * 0.62, -0.17 }, 0.18, SHADE)
				b:cord("front", { x * 0.22, 0.66, x * 0.26, 0.5, x * 0.24, 0.42 }, 0.045, 0.19, SNOW)
				Tailor.bow(b.list, b:at("front", x * 0.28, 0.44, 0.22), 0.36, light(ROSE, 0.3), SHADE, 0.8)
				b:heart("back", x * 0.34, -0.5, 0.15, 0, 0.13, SHADE)
				b:cord("front", { x * 0.96, 0.44, x * 0.7, 0.3, x * 0.66, -0.1 }, 0.025, 0.125, SHADE)
			end
			b:heart("front", 0.6, 0.26, 0.15, 0, 0.22, SNOW)
			b:heart("front", 0.6, 0.26, 0.175, 0, 0.11, SHADE)
			b:line("back", { 0, -0.1, 0, -0.8 }, 0.025, 0.125, SHADE)
			b:hood(ROSE, LINING, light(ROSE, 0.25), { wide = 0.36, long = 0.9 })
		end,
		LowerTorso = function(b)
			waistband(ROSE, SHADE, 0.18)(b)
			b:zip("front", 0, -0.2, 0.2, 0.205, STEEL, SHADE, false)
		end,
	}, ROSE, SHADE, 0.14, function(b, side, isLower)
		if not isLower and side == -1 then
			b:heart("out", 0, 0.1, 0.18, 0, 0.26, SNOW)
			b:heart("out", 0, 0.1, 0.2, 0, 0.14, SHADE)
		elseif isLower then
			b:bow("out", 0, -0.18, 0.25, 0, 0.32, light(ROSE, 0.3), SHADE)
		end
	end, { belly = 0.04 })
end

-- The web corset ---------------------------------------------------------------------------------------------
do
	local WINE, DEEP, BLACK, SILK = hex("b3203c"), hex("8a1730"), hex("201d24"), hex("e8e3ea")
	-- A web in a corner: threads that spread out and rings between them.
	local function web(b, name, x, y, size, lift, from, to, color)
		local count, spokes = 4, {}
		for index = 0, count do
			local angle = rad(from + (to - from) * index / count)
			table.insert(spokes, angle)
			b:cord(name, { x, y, x + math.cos(angle) * size * 0.5, y + math.sin(angle) * size * 0.5, x + math.cos(angle) * size, y + math.sin(angle) * size }, 0.02, lift, color, { sides = 4, steps = 1 })
		end
		for ring = 1, 3 do
			local reach, line = size * ring / 3.3, {}
			for index, angle in spokes do
				table.insert(line, x + math.cos(angle) * reach)
				table.insert(line, y + math.sin(angle) * reach)
				if index < #spokes then
					local middle = (angle + spokes[index + 1]) / 2
					table.insert(line, x + math.cos(middle) * reach * 0.88)
					table.insert(line, y + math.sin(middle) * reach * 0.88)
				end
			end
			b:cord(name, line, 0.018, lift, color, { sides = 4, steps = 1 })
		end
	end
	local function spider(b, name, x, y, lift, size)
		local at = b:at(name, x, y, lift)
		Tailor.plate(b.list, size, 0.07, at * C(0, -size * 0.3, 0), BLACK)
		Tailor.plate(b.list, size * 0.62, 0.06, at * C(0, size * 0.4, 0), BLACK)
		Tailor.special(b.list, "shape", at * C(0, -size * 0.3, -0.045), WINE, { points = { 0, size * 0.3, size * 0.16, 0, 0, -size * 0.3, -size * 0.16, 0 }, deep = 0.03 })
		for _, side in { -1, 1 } do
			for leg = -1.5, 1.5 do
				b:tube({ (at * C(0, size * 0.1, 0)).Position, (at * C(side * size * 0.8, size * (0.2 + leg * 0.35), -0.03)).Position, (at * C(side * size * 1.15, size * (leg * 0.75), 0.01)).Position }, { 0.03, 0.02 }, BLACK, { sides = 4, steps = 2 })
			end
		end
	end
	Clothes.Outfit_WebCorset = sleeves({
		UpperTorso = function(b)
			b:wrap(-0.82, 0.34, 0.06, BLACK)
			-- The corset: a heart neckline, red seams and laces.
			b:shape("front", 0, 0.3, { -1.0, -0.08, 1.0, -0.08, 0.98, 0.06, 0.6, 0.17, 0.3, 0.13, 0, 0.0, -0.3, 0.13, -0.6, 0.17, -0.98, 0.06 }, 0.085, BLACK, { edge = WINE })
			for _, x in { -1, 1 } do
				b:cord("front", { x * 0.36, 0.4, x * 0.4, 0.0, x * 0.26, -0.4, x * 0.34, -0.82 }, 0.045, 0.075, WINE)
				b:cord("front", { x * 0.78, 0.3, x * 0.7, -0.1, x * 0.58, -0.4, x * 0.66, -0.82 }, 0.045, 0.075, WINE)
				b:cord("back", { x * 0.6, 0.3, x * 0.44, -0.3, x * 0.52, -0.82 }, 0.045, 0.075, WINE)
				b:shape("front", x * 0.56, -0.1, { -0.02, -0.2, 0.03, -0.16, 0.04, 0.12, -0.01, 0.18 }, 0.075, hex("5b5663"), { flip = x == -1, deep = 0.03 })
			end
			b:laces("front", 0, -0.74, 0.2, 0.26, 0.075, SILK, 6, 0.34)
			-- The short hooded jacket.
			b:wrap(0.34, 0.82, 0.13, WINE, { gap = 0.5, lining = DEEP })
			b:folds(0.38, 0.74, 0.22, 0.028, 3)
			b:wrap(0.28, 0.38, 0.14, DEEP, { gap = 0.5 })
			for _, x in { -1, 1 } do
				b:shape("front", x * 0.36, 0.56, { -0.12, 0.24, 0.1, 0.24, 0.1, -0.24, 0.0, -0.2, -0.12, 0.0 }, 0.17, WINE, { flip = x == -1, edge = DEEP })
				web(b, "front", x * 0.98, 0.8, 0.52, 0.15, if x == 1 then 180 else 270, if x == 1 then 270 else 360, SILK)
				web(b, "back", x * 0.98, 0.8, 0.52, 0.15, if x == 1 then 180 else 270, if x == 1 then 270 else 360, SILK)
			end
			b:cords(0.2, 0.62, 0.44, 0.17, DEEP, STEEL)
			b:hood(WINE, DEEP, DEEP, { wide = 0.34 })
			spider(b, "back", 0, -0.24, 0.09, 0.2)
		end,
		LowerTorso = function(b)
			b:wrap(-0.02, 0.21, 0.15, BLACK)
			b:ribs(-0.2, 0.04, 0.165, WINE, 8)
			spider(b, "front", 0.5, 0.1, 0.2, 0.1)
		end,
	}, WINE, DEEP, 0.14, function(b, side, isLower)
		if isLower then
			web(b, "out", -0.5, 0.5, 0.6, 0.24, 270, 360, SILK)
			web(b, "front", 0, 0.5, 0.4, 0.24, 200, 340, SILK)
		else
			web(b, "out", 0, 0.52, 0.66, 0.18, 200, 340, SILK)
			spider(b, "out", 0.1, -0.12, 0.2, 0.16)
			web(b, "front", side * 0.5, 0.55, 0.5, 0.18, if side == 1 then 180 else 270, if side == 1 then 270 else 360, SILK)
			web(b, "back", side * -0.5, 0.55, 0.5, 0.18, if side == 1 then 270 else 180, if side == 1 then 360 else 270, SILK)
		end
	end, { belly = 0.04 })
end

-- The ghost fish ---------------------------------------------------------------------------------------------
do
	local NIGHT, LIME, VIOLET, MIST, BONE = hex("26232e"), hex("a7ec6a"), hex("a06ae8"), hex("efeff6"), hex("fbf8f0")
	-- A jagged tear with the skin or another cloth inside.
	local function tear(b, name, x, y, size, lift, color, turn)
		b:shape(name, x, y, { -1, 0.1, -0.5, 0.42, -0.3, 0.24, 0.1, 0.5, 0.4, 0.2, 1, 0.06, 0.5, -0.2, 0.3, -0.46, 0, -0.26, -0.4, -0.44, -0.6, -0.1 }, lift, color, { size = size, turn = turn, deep = 0.03, edge = hex("5a5468") })
	end
	local function charm(b, name, x, y, lift, long, kind)
		b:cord(name, { x, y, x + 0.01, y - long }, 0.025, lift, STEEL)
		local at = b:at(name, x, y - long - 0.07, lift + 0.01)
		if kind == "skull" then
			Tailor.plate(b.list, 0.17, 0.07, at, BONE)
			b:box(0.1, 0.07, 0.07, at * C(0, -0.08, 0), BONE)
			for _, side in { -1, 1 } do
				Tailor.plate(b.list, 0.045, 0.03, at * C(side * 0.04, 0, -0.045), NIGHT)
			end
		elseif kind == "fish" then
			Tailor.special(b.list, "shape", at, LIME, { points = { -0.12, 0, -0.03, 0.06, 0.06, 0.03, 0.13, 0.07, 0.11, 0, 0.13, -0.07, 0.06, -0.03, -0.03, -0.06 }, deep = 0.05 })
		else
			Tailor.ball(b.list, 0.13, at, if kind == "lime" then LIME else VIOLET)
		end
	end
	Clothes.Outfit_GhostFish = {
		UpperTorso = function(b)
			b:cover(0.12, NIGHT)
			b:folds(-0.75, 0.4, 0.28, 0.034, 6)
			-- The bones of a fish: a skull, a spine with ribs, and a tail fin.
			b:shape("front", 0, 0.24, { 0, 0.2, 0.15, 0.04, 0.12, -0.1, 0, -0.13, -0.12, -0.1, -0.15, 0.04 }, 0.17, BONE)
			b:button("front", -0.045, 0.24, 0.07, 0.18, NIGHT)
			b:line("front", { 0.03, 0.17, 0.09, 0.2 }, 0.018, 0.185, NIGHT)
			b:line("front", { 0, 0.1, 0, -0.5 }, 0.05, 0.16, BONE)
			for index = 0, 3 do
				local wide = 0.27 - index * 0.045
				for _, x in { -1, 1 } do
					b:cord("front", { 0, 0.02 - index * 0.125, x * wide * 0.7, 0.03 - index * 0.125, x * wide, -0.05 - index * 0.125 }, 0.05, 0.16, BONE, { sides = 6, steps = 3 })
				end
			end
			b:shape("front", 0, -0.58, { 0, 0.12, 0.09, 0.0, 0.17, -0.12, 0.05, -0.07, 0, -0.12, -0.05, -0.07, -0.17, -0.12, -0.09, 0.0 }, 0.17, BONE)
			tear(b, "front", 0.72, -0.12, 0.15, 0.135, VIOLET, 20)
			tear(b, "front", -0.72, -0.42, 0.17, 0.135, LIME, -14)
			tear(b, "back", -0.5, -0.2, 0.17, 0.135, MIST, 30)
			tear(b, "back", 0.44, -0.44, 0.2, 0.135, VIOLET, -20)
			b:line("front", { -0.8, 0.4, -0.6, 0.2 }, 0.035, 0.14, VIOLET)
			b:line("front", { -0.6, 0.4, -0.8, 0.2 }, 0.035, 0.148, VIOLET)
			charm(b, "front", 0.68, 0.16, 0.17, 0.1, "skull")
			charm(b, "front", 0.86, 0.06, 0.17, 0.16, "fish")
			charm(b, "front", -0.66, -0.12, 0.17, 0.08, "lime")
			b:cords(0.24, 0.66, 0.36, 0.15, VIOLET, LIME)
			b:hood(NIGHT, VIOLET, LIME, { wide = 0.34 })
			-- A studded choker.
			b:collar(INK, { rise = 0.12, flare = 0.0, front = 0.02, lift = 0.02, low = 0.82 })
		end,
		LowerTorso = function(b)
			b:wrap(-0.18, 0.215, 0.17, NIGHT)
			b:jagged(-0.16, 0.2, 0.18, NIGHT, 0.16, nil, 4)
			for _, x in { -1, 1 } do
				b:cord("front", { x * 0.4, 0.1, x * 0.62, -0.3, x * 0.9, -0.26, x * 1.02, 0.08 }, 0.06, 0.22, VIOLET)
				b:buckle("front", x * 0.4, 0.08, 0.13, 0.13, 0.23, STEEL)
			end
			charm(b, "front", -0.66, 0.08, 0.26, 0.24, "skull")
			charm(b, "front", -0.5, 0.08, 0.26, 0.14, "violet")
		end,
		UpperArm = function(b, side)
			b:cover(0.13, NIGHT, { belly = 0.03 })
			b:folds(-0.5, 0.3, 0.22, 0.036, 4 + side)
			b:strap(0.1, 0.1, 0.19, if side == 1 then VIOLET else LIME, STEEL, "out")
			b:cord("out", { -0.3, 0.06, -0.1, -0.24, 0.24, -0.2, 0.34, 0.06 }, 0.04, 0.22, if side == 1 then LIME else VIOLET)
			tear(b, "out", 0.1, -0.36, 0.2, 0.17, MIST, 10)
			tear(b, "front", 0, -0.28, 0.17, 0.17, if side == 1 then VIOLET else MIST, -16)
			b:button("front", side * 0.2, 0.36, 0.13, 0.16, LIME)
		end,
		LowerArm = function(b, side)
			if side == 1 then -- the white sleeve that shows through the torn one
				b:wrap(-0.28, 0.54, 0.17, MIST, { belly = 0.09, round = 0.26 })
				b:folds(-0.22, 0.46, 0.18, 0.042, 8)
				b:drips("out", 0.56, 0.1, -0.34, 0.28, NIGHT, 4, 3, { wide = 1.3 })
				b:drips("front", 0.56, 0.1, -0.3, 0.28, NIGHT, 4, 6, { wide = 1.3 })
				b:drips("back", 0.56, 0.1, -0.3, 0.28, NIGHT, 4, 9, { wide = 1.3 })
				b:strap(-0.02, 0.08, 0.27, NIGHT, STEEL, "out")
				b:star("out", 0.26, 0.16, 0.27, 12, 0.14, VIOLET, 4, 0.34, 0.03)
			else
				b:wrap(-0.28, 0.54, 0.17, NIGHT, { belly = 0.08, round = 0.26 })
				b:folds(-0.22, 0.46, 0.18, 0.042, 9)
				tear(b, "out", 0, 0.1, 0.24, 0.265, LIME, 24)
				tear(b, "front", 0.1, 0.14, 0.2, 0.265, MIST, -10)
			end
			b:ribs(-0.48, -0.26, 0.1, NIGHT, 7)
			b:wrap(-0.3, -0.25, 0.15, if side == 1 then VIOLET else LIME)
		end,
	}

	Clothes.Legs_GhostWraps = {
		LowerTorso = function(b)
			b:cover(0.05, NIGHT)
			b:strap(0.1, 0.1, 0.09, INK, STEEL, "front")
		end,
		UpperLeg = function(b, side)
			if side == 1 then
				b:cover(0.05, NIGHT)
				b:folds(-0.5, 0.4, 0.3, 0.02, 3)
				tear(b, "front", 0.05, 0.12, 0.24, 0.065, hex("e8bf9f"), 14)
				tear(b, "front", -0.1, -0.24, 0.2, 0.065, hex("e8bf9f"), -20)
				tear(b, "out", 0, -0.05, 0.22, 0.065, hex("e8bf9f"), 40)
			else
				b:wrap(0.2, 0.61, 0.07, NIGHT)
				b:jagged(0.22, 0.16, 0.08, NIGHT, 0.15, nil, 3)
				for index = 0, 2 do -- bandages
					b:wrap(-0.42 + index * 0.15, -0.26 + index * 0.15, 0.03 + index % 2 * 0.015, if index % 2 == 0 then BONE else hex("e6e1d8"))
				end
				b:line("front", { -0.5, -0.3, 0.5, -0.12 }, 0.1, 0.06, BONE)
			end
			b:cord("out", { -0.4, 0.5, -0.2, 0.0, 0.2, 0.0, 0.4, 0.5 }, 0.055, 0.12, VIOLET)
		end,
		LowerLeg = function(b, side)
			if side == 1 then
				b:wrap(-0.61, 0.61, 0.065, NIGHT)
				b:folds(-0.4, 0.5, 0.3, 0.02, 7)
				tear(b, "front", 0.1, 0.3, 0.24, 0.08, hex("e8bf9f"), -8)
				tear(b, "front", -0.12, -0.02, 0.18, 0.08, hex("e8bf9f"), 24)
				b:line("out", { -0.1, 0.4, 0.1, 0.2 }, 0.03, 0.08, LIME)
				b:line("out", { 0.1, 0.4, -0.1, 0.2 }, 0.03, 0.088, LIME)
			else
				for index = 0, 3 do
					b:wrap(-0.4 + index * 0.15, -0.24 + index * 0.15, 0.045 + index % 2 * 0.015, if index % 2 == 0 then BONE else hex("e6e1d8"))
				end
				b:line("front", { -0.5, -0.2, 0.5, 0.06 }, 0.1, 0.075, BONE)
				b:line("front", { -0.5, 0.16, 0.5, -0.02 }, 0.08, 0.085, hex("e6e1d8"))
				b:put("out", 0.2, -0.34, 0.09, 0.24, 0.08, BONE, 12)
			end
		end,
	}

	Clothes.Feet_GhostPlatforms = {
		LowerLeg = function(b)
			b:wrap(-0.62, -0.06, 0.12, NIGHT)
			b:wrap(-0.12, -0.02, 0.15, MIST)
			b:laces("front", 0, -0.58, -0.14, 0.38, 0.135, LIME, 4, 0.36)
			for index = 0, 1 do
				b:strap(-0.24 - index * 0.2, 0.08, 0.145, INK)
				for spot = -2, 2 do
					Tailor.ball(b.list, 0.07, b:at("out", spot * 0.2, -0.24 - index * 0.2, 0.16), STEEL)
				end
			end
			b:put("back", 0, -0.02, 0.12, 0.2, 0.17, LIME)
		end,
		Foot = function(b)
			b:bootFoot({ sole = MIST, upper = NIGHT, toe = MIST, thick = 0.3, trim = LIME })
			for _, name in { "out", "in", "back" } do
				for index = -2, 2 do
					b:put(name, index * 0.2, -0.06, 0.05, 0.16, 0.155, if index % 2 == 0 then LIME else VIOLET)
				end
			end
			for index = -2, 2 do
				b:box(0.05, 0.16, 0.05, C(b.side * 0.045 + index * 0.2, -0.05, -0.95), if index % 2 == 0 then LIME else VIOLET)
			end
		end,
	}

	Clothes.Back_GhostTail = {
		LowerTorso = function(b)
			local path = { V(0, 0, 0.5), V(0.02, -0.24, 0.96), V(0.2, -0.76, 1.3), V(0.68, -1.12, 1.44), V(1.24, -0.98, 1.44), V(1.54, -0.42, 1.38), V(1.46, 0.14, 1.32) }
			b:tube(path, { 0.2, 0.34, 0.42, 0.44, 0.46, 0.5, 0.06 }, LIME, { sides = 14, steps = 7, colors = { VIOLET, hex("a58ae0"), LIME, LIME, LIME, hex("d3f7b0") } })
			local line = Tailor.curve(path, 6)
			for index = 9, 23 do -- wrapped in bandages
				local at = CFrame.lookAt(line[index], line[math.min(index + 1, #line)]) * A(rad(90), 0, 0)
				Tailor.disc(b.list, 0.5, 0.11, at * A(rad(if index % 2 == 0 then 9 else -9), 0, rad(6)), if index % 3 == 0 then hex("e2dccf") else BONE)
			end
			b:special("shape", CFrame.lookAt(line[10], line[11]) * C(0, -0.4, 0) * A(0, rad(90), rad(10)), BONE, { points = { -0.06, 0.16, 0.06, 0.16, 0.08, -0.2, 0.02, -0.14, -0.06, -0.22 }, deep = 0.03, back = true })
			-- A swirl of light, and small flames at the tip.
			local swirl = {}
			for step = 0, 12 do
				local t = step / 12
				local angle = t * math.pi * 3
				table.insert(swirl, V(1.53 + math.cos(angle) * 0.13 * (1 - t), -0.2 + math.sin(angle) * 0.13 * (1 - t), 1.64))
			end
			b:tube(swirl, { 0.045, 0.03 }, SNOW, { sides = 5, steps = 2 })
			for index = 0, 2 do
				b:tube({ V(1.36 + index * 0.13, 0.02, 1.32), V(1.3 + index * 0.16, 0.26, 1.32), V(1.2 + index * 0.16, 0.48 + index % 2 * 0.12, 1.3) }, { 0.2, 0.14, 0.01 }, LIME, { sides = 8, steps = 4, tip = "cut", colors = { LIME, hex("d3f7b0") } })
			end
		end,
	}
end

-- The scarlet courier ----------------------------------------------------------------------------------------
do
	local CHALK, BLACK, SCARLET, GREY = hex("f6f4f3"), hex("25242a"), hex("d02a36"), hex("c9c7cc")
	-- A small wing in three feathers.
	local function wing(b, name, x, y, lift, size, flip)
		for index = 0, 2 do
			b:shape(name, x, y - index * size * 0.26, { 0, 0, 0.5, 0.36, 1, 0.42, 0.7, 0.14, 0.2, -0.12 }, lift, SCARLET, { size = size * (1 - index * 0.2), flip = flip, turn = (if flip then -1 else 1) * -index * 10, deep = 0.035 })
		end
	end
	Clothes.Outfit_ScarletCourier = {
		UpperTorso = function(b)
			b:cover(0.05, BLACK)
			b:folds(-0.7, 0.2, 0.34, 0.02, 4)
			b:collar(BLACK, { rise = 0.16, flare = 0.0, front = 0.02, lift = 0.04, low = 0.8 })
			b:put("front", 0, 0.3, 0.6, 0.06, 0.07, INK)
			b:buckle("front", 0, 0.3, 0.15, 0.12, 0.09, STEEL)
			b:put("front", 0, -0.02, 0.6, 0.06, 0.07, INK)
			b:buckle("front", 0, -0.02, 0.15, 0.12, 0.09, STEEL)
			b:line("front", { 0, 0.7, 0, 0.34 }, 0.03, 0.065, GREY)
			-- The cropped jacket.
			b:wrap(-0.22, 0.82, 0.13, CHALK, { gap = 0.74, lining = BLACK, belly = 0.02 })
			b:folds(-0.1, 0.6, 0.28, 0.03, 7)
			b:wrap(-0.28, -0.18, 0.15, CHALK, { gap = 0.72 })
			for _, x in { -1, 1 } do
				b:zip("front", x * 0.37, -0.24, 0.76, 0.155, STEEL, BLACK, if x == 1 then 0.0 else false)
				b:line("front", { x * 0.56, 0.8, x * 0.56, 0.24 }, 0.09, 0.155, BLACK)
				b:buckle("front", x * 0.56, 0.4, 0.15, 0.12, 0.17, STEEL)
				b:pocket("front", x * 0.72, 0.06, 0.34, 0.3, 0.14, CHALK, { flap = true, stitch = GREY, button = STEEL, deep = 0.05 })
				b:button("front", x * 0.44, 0.62, 0.07, 0.17, SCARLET)
				b:cord("back", { x * 0.96, 0.2, x * 0.6, 0.0, x * 0.5, -0.24 }, 0.025, 0.14, GREY)
			end
			b:strap(-0.08, 0.05, 0.16, BLACK)
			wing(b, "back", 0.05, 0.42, 0.155, 0.34, false)
			wing(b, "back", -0.05, 0.42, 0.155, 0.34, true)
			b:shape("back", 0, 0.3, GEM, 0.17, SCARLET, { size = 0.13, edge = CHALK })
			b:collar(CHALK, { rise = 0.3, flare = 0.1, front = 0.4, lift = 0.13, trim = GREY })
		end,
		LowerTorso = function(b)
			b:wrap(0.0, 0.21, 0.15, INK)
			b:buckle("front", 0, 0.1, 0.27, 0.21, 0.18, STEEL)
			b:put("back", 0, 0.1, 1.2, 0.12, 0.17, CHALK)
		end,
		UpperArm = function(b, side)
			b:cover(0.12, CHALK, { belly = 0.03 })
			b:folds(-0.5, 0.2, 0.22, 0.036, 3 + side)
			if side == -1 then
				wing(b, "out", -0.18, 0.2, 0.18, 0.44, false)
			else
				b:strap(0.16, 0.1, 0.18, BLACK, STEEL, "out")
				b:pocket("out", 0, -0.12, 0.4, 0.3, 0.14, BLACK, { flap = true, stitch = GREY, button = STEEL, deep = 0.08 })
			end
		end,
		LowerArm = function(b, side)
			b:wrap(-0.06, 0.54, 0.16, CHALK, { belly = 0.05 })
			b:folds(0.0, 0.48, 0.16, 0.044, 7 + side)
			b:wrap(-0.14, -0.02, 0.17, light(CHALK, 0.5))
			b:button("out", 0.2, -0.08, 0.08, 0.18, SCARLET)
			b:wrap(-0.54, -0.34, 0.05, BLACK)
			b:strap(-0.42, 0.07, 0.065, INK, STEEL, "out")
		end,
		Hand = function(b)
			b:wrap(-0.03, 0.17, 0.045, BLACK)
			b:put("out", 0, 0.08, 0.4, 0.1, 0.06, SCARLET)
		end,
	}

	Clothes.Legs_CourierHalfcoat = trousers(hex("29282e"), {
		thigh = 0.065, calf = 0.085, bottom = -0.24, seam = hex("4a4952"), waist = BLACK, cloth = { belly = 0.03 },
		hips = function(b)
			b:wrap(0.03, 0.17, 0.1, INK)
			b:buckle("front", 0, 0.1, 0.25, 0.19, 0.12, STEEL)
			-- Half a coat, only behind and at the sides.
			b:drape(-1.4, 0.2, 0.11, CHALK, { flare = 0.62, waves = 10, deep = 0.08, start = 0.05, gap = 1.9, curve = 0.9, lining = SCARLET, points = 0.4, spikes = 6, bands = { { 0, 0.03, GREY } } })
			b:line("back", { 0, 0.1, 0, -0.1 }, 0.03, 0.2, GREY)
			-- A red strap with a buckle at the left.
			b:hanging("front", -0.5, 0.08, 0.9, 0.12, 0.16, SCARLET, STEEL, 6)
			b:buckle("front", -0.52, -0.16, 0.2, 0.18, 0.19, STEEL)
		end,
		upper = function(b, side)
			if side == 1 then
				-- The pouch, with a strap around the leg.
				b:box(0.24, 0.6, 0.52, C(0.66, -0.02, -0.06), BLACK)
				b:box(0.28, 0.22, 0.56, C(0.67, 0.18, -0.06), hex("3a3942"))
				b:box(0.05, 0.12, 0.14, C(0.82, 0.08, -0.06), STEEL)
				b:strap(-0.14, 0.09, 0.13, INK, STEEL, "front", 0.1)
			else
				b:pocket("out", 0, -0.18, 0.62, 0.56, 0.12, BLACK, { flap = true, stitch = GREY, button = STEEL, deep = 0.1 })
			end
			b:cord("front", { side * 0.08, 0.55, side * 0.26, 0.36, side * 0.52, 0.28 }, 0.03, 0.135, hex("5a5963"))
		end,
	})

	Clothes.Feet_CourierBoots = {
		LowerLeg = function(b)
			b:wrap(-0.62, 0.04, 0.12, BLACK)
			b:wrap(-0.02, 0.07, 0.15, hex("3a3942"))
			b:laces("front", 0, -0.6, -0.06, 0.38, 0.135, GREY, 6, 0.36)
			b:strap(-0.1, 0.09, 0.15, INK, STEEL, "out")
			b:put("back", 0, 0.0, 0.12, 0.2, 0.17, SCARLET)
		end,
		Foot = function(b)
			b:bootFoot({ sole = INK, upper = BLACK, toe = hex("3a3942"), thick = 0.2, heel = 0.06, trim = SCARLET })
			b:strap(0.02, 0.09, 0.1, INK, STEEL, "out")
		end,
	}
end

-- The night rabbit -------------------------------------------------------------------------------------------
do
	local BLACK, SOFT, PINK, GREY = hex("2a272c"), hex("38343b"), hex("f7bccb"), hex("5c5761")
	local PINS = { pattern = { "pinstripes", 0.2, "4d4852", 0.022 } }
	Clothes.Head_NightRabbit = { Head = function(b)
		b:special("cowl", C(), BLACK, { inside = hex("1c1a1e"), rim = SOFT, rimWide = 0.15 })
		for _, x in { -1, 1 } do
			-- Long ears that bend over at the top.
			b:tube({ V(x * 0.44, 0.82, 0.16), V(x * 0.62, 1.2, 0.12), V(x * 0.92, 1.26, 0.06), V(x * 1.16, 0.86, 0.0), V(x * 1.34, 0.3, -0.04), V(x * 1.42, -0.1, -0.04) }, { 0.2, 0.32, 0.4, 0.46, 0.42, 0.14 }, BLACK, { sides = 14, flat = 0.5, steps = 7 })
			b:tube({ V(x * 0.94, 1.12, -0.07), V(x * 1.14, 0.8, -0.14), V(x * 1.3, 0.32, -0.17), V(x * 1.38, 0.02, -0.12) }, { 0.12, 0.28, 0.26, 0.08 }, PINK, { sides = 10, flat = 0.22, steps = 6 })
			for index = 0, 4 do
				b:tube({ V(x * (0.98 + index * 0.09), 1.24 - index * 0.25, 0), V(x * (1.12 + index * 0.09), 1.24 - index * 0.25, -0.02) }, { 0.09, 0.01 }, SOFT, { sides = 5, steps = 1, tip = "cut" })
			end
		end
	end }

	Clothes.Outfit_NightRabbit = {
		UpperTorso = function(b)
			b:cover(0.07, BLACK, PINS)
			b:folds(-0.5, 0.3, 0.4, 0.016, 3)
			for _, x in { -1, 1 } do
				b:cord("front", { x * 0.34, 0.8, x * 0.44, 0.3, x * 0.3, -0.3, x * 0.4, -0.82 }, 0.03, 0.08, GREY)
				b:cord("front", { x * 0.8, 0.7, x * 0.72, 0.1, x * 0.58, -0.4, x * 0.7, -0.82 }, 0.025, 0.08, GREY)
				b:cord("back", { x * 0.5, 0.8, x * 0.4, -0.2, x * 0.48, -0.82 }, 0.025, 0.08, GREY)
			end
			-- Half a zip with a heart to pull.
			b:shape("front", 0, 0.62, { -0.16, 0.2, 0.16, 0.2, 0, -0.34 }, 0.08, hex("1c1a1e"), { deep = 0.03, edge = GREY })
			b:cord("front", { -0.17, 0.82, 0, 0.26, 0.17, 0.82 }, 0.045, 0.1, STEEL)
			b:line("front", { 0, 0.26, 0, -0.5 }, 0.035, 0.085, STEEL)
			b:heart("front", 0, 0.13, 0.15, 0, 0.21, STEEL, 0.05)
			b:heart("front", 0, 0.135, 0.18, 0, 0.11, BLACK, 0.03)
			b:collar(SOFT, { rise = 0.12, drop = 0.14, point = 0.1, wide = 0.26, front = 0.2, lift = 0.07 })
			b:laces("back", 0, -0.7, 0.3, 0.3, 0.085, GREY, 6, 0.5)
		end,
		LowerTorso = function(b)
			b:cover(0.05, BLACK, PINS)
			b:shape("front", 0, 0, { -0.3, 0.2, 0.3, 0.2, 0.1, -0.2, -0.1, -0.2 }, 0.07, SOFT, { edge = GREY, deep = 0.03 })
			-- A fluffy round tail.
			b:tube({ V(0, 0.04, 0.5), V(0, 0.06, 0.7), V(0, 0.06, 0.92) }, { 0.3, 0.5, 0.3 }, hex("4a454e"), { fur = 0.12, sides = 12, steps = 4 })
		end,
		UpperLeg = function(b)
			b:wrap(0.34, 0.61, 0.03, BLACK)
			b:frills(0.36, 0.0, 0.1, SOFT, { side = -1, step = 0.13, lean = 0.4, trim = GREY })
		end,
		UpperArm = function(b, side)
			b:cover(0.12, BLACK, { belly = 0.06, round = 0.26, pattern = PINS.pattern })
			b:folds(-0.6, 0.56, 0.14, 0.036, 5 + side, "gather")
		end,
		LowerArm = function(b, side)
			b:wrap(-0.3, 0.54, 0.17, BLACK, { belly = 0.16, round = 0.3, rim = 0.16, pattern = PINS.pattern })
			b:folds(-0.3, 0.54, 0.16, 0.045, 7 + side, "gather")
			b:wrap(-0.5, -0.26, 0.08, SOFT)
			b:wrap(-0.3, -0.26, 0.1, GREY)
			b:heart("out", 0, -0.38, 0.1, 0, 0.13, STEEL, 0.03)
		end,
	}
end

-- Rose and thorn ---------------------------------------------------------------------------------------------
do
	local ROSE, WINE, BLACK, ASH = hex("b92438"), hex("8c1a2c"), hex("231f24"), hex("5e5f68")
	-- A vine with thorns along { x, y, ... }.
	local function vine(b, name, points, lift, wide)
		b:cord(name, points, { wide or 0.05, 0.02 }, lift, BLACK, { sides = 5, steps = 4 })
		for index = 1, #points - 3, 2 do
			local x, y = (points[index] + points[index + 2]) / 2, (points[index + 1] + points[index + 3]) / 2
			local turn = math.deg(math.atan2(points[index + 3] - points[index + 1], points[index + 2] - points[index]))
			for _, side in { -1, 1 } do
				b:shape(name, x, y, { -0.035, 0, 0.05, 0, 0.09, side * 0.11 }, lift, BLACK, { turn = turn, deep = 0.03 })
			end
		end
	end
	Clothes.Outfit_RoseThorn = {
		UpperTorso = function(b)
			-- Off the shoulders, higher on one side.
			b:wrap(-0.62, 0.34, 0.08, ROSE)
			b:folds(-0.56, 0.1, 0.26, 0.03, 6)
			b:shape("front", 0, 0.32, { -1.08, -0.1, 1.08, -0.1, 1.08, 0.26, 0.3, 0.12, -0.5, 0.06, -1.08, 0.02 }, 0.13, ROSE, { deep = 0.08, edge = BLACK })
			b:shape("back", 0, 0.32, { -1.08, -0.1, 1.08, -0.1, 1.08, 0.02, 0.5, 0.06, -0.3, 0.12, -1.08, 0.26 }, 0.13, ROSE, { deep = 0.08, edge = BLACK })
			b:cord("front", { -1.08, 0.33, -0.5, 0.36, 0.3, 0.42, 1.08, 0.57 }, 0.09, 0.13, BLACK)
			b:cord("back", { 1.08, 0.33, 0.5, 0.36, -0.3, 0.42, -1.08, 0.57 }, 0.09, 0.13, BLACK)
			-- Vines that grow across the chest around a star.
			vine(b, "front", { 0.92, 0.3, 0.6, 0.12, 0.66, -0.16, 0.36, -0.3, 0.42, -0.52 }, 0.115, 0.07)
			vine(b, "front", { 0.6, 0.12, 0.26, 0.2, 0.02, 0.02, -0.26, 0.08 }, 0.12, 0.05)
			vine(b, "front", { 0.36, -0.3, 0.06, -0.24, -0.16, -0.42 }, 0.12, 0.05)
			b:shape("front", -0.02, 0.18, SPARK, 0.14, BLACK, { size = 0.13, turn = 20 })
			vine(b, "back", { -0.9, 0.2, -0.5, 0.02, -0.56, -0.24, -0.16, -0.36 }, 0.115, 0.06)
			vine(b, "back", { -0.5, 0.02, -0.1, 0.12, 0.3, -0.08, 0.7, 0.06 }, 0.12, 0.05)
			-- The slanted hem with rings and a cord.
			b:shape("front", 0, -0.62, { -1.09, 0.1, 1.09, 0.1, 1.09, -0.2, 0.4, -0.12, -0.3, 0.0, -1.09, 0.04 }, 0.12, ROSE, { edge = BLACK, deep = 0.06 })
			b:shape("back", 0, -0.62, { -1.09, 0.1, 1.09, 0.1, 1.09, 0.04, 0.3, 0.0, -0.4, -0.12, -1.09, -0.2 }, 0.12, ROSE, { edge = BLACK, deep = 0.06 })
			for index = 0, 2 do
				b:button("front", -0.5 + index * 0.03, -0.24 - index * 0.13, 0.09, 0.115, STEEL)
				b:button("front", -0.5 + index * 0.03, -0.24 - index * 0.13, 0.045, 0.125, BLACK)
			end
			b:cord("front", { -0.44, -0.5, -0.42, -0.64, -0.46, -0.78 }, 0.03, 0.17, BLACK)
		end,
		UpperArm = function(b, side)
			b:wrap(-0.61, if side == 1 then 0.3 else 0.12, 0.09, ROSE)
			b:folds(-0.5, 0.06, 0.24, 0.032, 4 + side)
			local top = if side == 1 then 0.3 else 0.12
			b:wrap(top - 0.06, top + 0.03, 0.11, BLACK)
			vine(b, "out", { 0.3, -0.5, 0.0, -0.2, 0.14, 0.04 }, 0.12, 0.05)
		end,
		LowerArm = function(b, side)
			b:drape(-0.62, 0.54, 0.12, ROSE, { flare = 0.28, waves = 8, deep = 0.05, start = 0.0, curve = 2.0, lining = BLACK, points = 0.14, spikes = 2, bands = { { 0, 0.04, BLACK } } })
			vine(b, "out", { -0.3, 0.46, 0.1, 0.24, -0.12, 0.0, 0.2, -0.2 }, 0.2, 0.06)
			vine(b, "front", { 0.24, 0.4, -0.1, 0.2, 0.1, -0.04 }, 0.18, 0.05)
			b:shape("out", 0, -0.4, { -0.1, -0.24, 0.1, -0.24, 0, 0.24 }, 0.4, BLACK, { deep = 0.03 })
		end,
	}

	local FLARE = { pattern = { "denim", 0.45 } }
	Clothes.Legs_ThornFlares = {
		LowerTorso = function(b)
			b:cover(0.05, ASH, FLARE)
			b:wrap(0.03, 0.18, 0.1, BLACK)
			b:buckle("front", 0, 0.1, 0.26, 0.2, 0.13, STEEL)
			for index = -4, 4 do
				if index ~= 0 then
					b:button("front", index * 0.22, 0.105, 0.06, 0.115, STEEL)
				end
				b:button("back", index * 0.22, 0.105, 0.06, 0.115, STEEL)
			end
			local drop = {}
			for step = 0, 7 do
				table.insert(drop, b:at("front", -0.2 - step * 0.1, 0.02 - math.sin(step / 7 * math.pi) * 0.3, 0.17).Position)
			end
			Tailor.chain(b.list, drop, 0.055, STEEL)
		end,
		UpperLeg = function(b, side)
			b:cover(0.08, ASH, FLARE)
			b:folds(-0.5, 0.4, 0.28, 0.026, 3 + side)
			b:rip("front", 0.1, 0.1, 0.28, 0.12, 0.095, hex("dcae90"), hex("a5a7b2"), 70)
			b:rip("front", -0.12, -0.26, 0.2, 0.1, 0.095, hex("dcae90"), hex("a5a7b2"), 60)
			b:put("out", 0, 0, 0.36, 1.2, 0.1, BLACK)
			b:put("out", 0, 0, 0.2, 1.2, 0.112, ROSE)
			for _, x in { -0.18, 0.18 } do
				b:line("out", { x, -0.6, x, 0.6 }, 0.025, 0.115, hex("c4c2cc"))
			end
			b:cord("front", { side * 0.08, 0.55, side * 0.26, 0.36, side * 0.52, 0.28 }, 0.035, 0.1, WINE)
			b:pocket("back", 0, 0.24, 0.6, 0.5, 0.09, ASH, { stitch = ROSE, deep = 0.03 })
			b:line("back", { -0.2, 0.3, 0, 0.18, 0.2, 0.3 }, 0.025, 0.135, ROSE)
		end,
		LowerLeg = function(b, side)
			-- Wide from the knee down, with a red wedge in the side.
			b:drape(-0.68, 0.61, 0.1, ASH, { flare = 0.3, waves = 6, deep = 0.03, start = 0.0, curve = 1.7, round = 0.3, inner = { side, 0.0 }, lining = BLACK, pattern = FLARE.pattern, bands = { { 0, 0.05, hex("8b8d98") } } })
			local function side3(points, color, more)
				Tailor.special(b.list, "shape", b:at("out", 0, 0.0, 0.225 + (more or 0)) * A(rad(14), 0, 0), color, { points = points, deep = 0.05, back = true })
			end
			side3({ -0.12, 0.5, 0.12, 0.5, 0.4, -0.66, -0.4, -0.66 }, BLACK)
			side3({ -0.07, 0.48, 0.07, 0.48, 0.3, -0.64, -0.3, -0.64 }, ROSE, 0.015)
			for _, x in { -1, 1 } do
				local at = b:at("out", 0, 0, 0.26) * A(rad(14), 0, 0)
				b:tube({ (at * C(x * 0.095, 0.49, 0)).Position, (at * C(x * 0.35, -0.65, 0)).Position }, { 0.03, 0.03 }, STEEL, { sides = 5 })
			end
			b:rip("front", side * -0.1, 0.36, 0.26, 0.12, 0.135, hex("dcae90"), hex("a5a7b2"), 66)
		end,
	}
end

-- The plush cardigan -----------------------------------------------------------------------------------------
do
	local BLUE, SHADE, CREAM, LEAFY, MOSS, SUN = hex("86a6d8"), hex("6b8bc2"), hex("fdf6ea"), hex("7be05a"), hex("3fae56"), hex("ffd95e")
	Clothes.Outfit_PlushCardigan = {
		UpperTorso = function(b)
			-- A cream camisole with lace.
			b:wrap(-0.74, 0.3, 0.05, CREAM)
			b:folds(-0.66, 0.0, 0.3, 0.02, 3)
			b:frill("front", { -0.62, 0.32, 0, 0.26, 0.62, 0.32 }, 0, 1, 0.11, 0.07, CREAM, { step = 0.12, out = -0.3, trim = hex("f2e2c6") })
			for _, x in { -1, 1 } do
				b:put("front", x * 0.4, 0.58, 0.06, 0.5, 0.045, CREAM)
			end
			b:bow("front", 0, 0.24, 0.1, 0, 0.24, CREAM, hex("f2e2c6"))
			-- The cable knit cardigan, open in front.
			b:wrap(-0.6, 0.82, 0.13, BLUE, { gap = 0.98, lining = SHADE, pattern = { "cable", -0.86, 0.86, -2.1, 2.1, -2.75, 2.75 } })
			b:ribs(-0.76, -0.56, 0.12, SHADE, 10, { gap = 0.98, lining = SHADE })
			for _, x in { -1, 1 } do
				b:line("front", { x * 0.56, -0.74, x * 0.54, 0.1, x * 0.36, 0.8 }, 0.15, 0.17, SHADE)
				b:frill("front", { x * 0.47, 0.06, x * 0.38, 0.44, x * 0.28, 0.8 }, -x, 0, 0.09, 0.15, CREAM, { step = 0.1, out = -0.1 })
				for index = 0, 3 do
					if x == -1 then
						b:button("front", x * 0.55, 0.02 - index * 0.2, 0.12, 0.185, CREAM)
						b:button("front", x * 0.55, 0.02 - index * 0.2, 0.05, 0.2, hex("e8d9bd"))
					else
						b:put("front", x * 0.55, 0.02 - index * 0.2, 0.09, 0.03, 0.18, dark(SHADE, 0.3))
					end
				end
			end
			b:frill("back", { -1.1, -0.74, 0, -0.74, 1.1, -0.74 }, 0, -1, 0.12, 0.1, CREAM, { step = 0.13, out = -0.3 })
			b:frills(0.84, -0.1, 0.1, CREAM, { step = 0.13, lean = 0.9 })
			-- The plush: a round little leaf dragon that sits under the arm.
			local pal = C(0.74, -0.24, -0.9) * A(rad(-4), rad(-8), rad(-8))
			local function lump(size, at, color)
				table.insert(b.list, { size = size, at = pal * at, color = color, shape = "Ball" })
			end
			lump(V(0.78, 0.66, 0.6), C(0, 0.12, 0), LEAFY)
			lump(V(0.6, 0.6, 0.5), C(0, -0.34, 0.04), LEAFY)
			lump(V(0.38, 0.4, 0.2), C(0, -0.34, -0.17), hex("c9f7a4"))
			for _, x in { -1, 1 } do
				b:tube({ (pal * C(x * 0.15, 0.36, 0)).Position, (pal * C(x * 0.2, 0.56, 0.02)).Position, (pal * C(x * 0.19, 0.68, 0.03)).Position }, { 0.13, 0.11, 0.08 }, SUN, { sides = 8 })
				lump(V(0.2, 0.26, 0.22), C(x * 0.32, -0.26, -0.14), MOSS)
				lump(V(0.24, 0.22, 0.26), C(x * 0.2, -0.58, -0.06), MOSS)
				Tailor.special(b.list, "shape", pal * C(x * 0.44, 0.16, 0.02) * A(0, 0, rad(x * -70)), MOSS, { points = { 0, 0.24, 0.1, 0.06, 0, -0.1, -0.1, 0.06 }, deep = 0.07, back = true })
				Tailor.plate(b.list, 0.1, 0.03, pal * C(x * 0.17, 0.14, -0.29) * A(0, rad(-x * 24), 0), INK)
				Tailor.plate(b.list, 0.035, 0.03, pal * C(x * 0.155, 0.165, -0.31) * A(0, rad(-x * 24), 0), SNOW)
				Tailor.plate(b.list, 0.1, 0.03, pal * C(x * 0.27, 0.04, -0.255) * A(0, rad(-x * 40), 0), hex("ffb1a0"))
				b:box(0.075, 0.022, 0.03, pal * C(x * 0.035, 0.05, -0.305) * A(0, 0, rad(x * 26)), INK)
			end
			Tailor.special(b.list, "shape", pal * C(0, 0.0, -0.3), SUN, { points = { -0.045, 0.02, 0.045, 0.02, 0, -0.05 }, deep = 0.03 })
			for index = -1, 1 do
				b:box(0.11, 0.05, 0.05, pal * C(index * 0.15, 0.37 - math.abs(index) * 0.04, -0.13) * A(rad(50), 0, 0), MOSS)
			end
		end,
		UpperArm = function(b, side)
			b:cover(0.13, BLUE, { belly = 0.03, pattern = { "cable", -1.24, 1.24 } })
			b:folds(-0.5, 0.0, 0.3, 0.024, 4 + side)
		end,
		LowerArm = function(b, side)
			b:wrap(-0.16, 0.54, 0.17, BLUE, { belly = 0.06, round = 0.22, pattern = { "cable", -1.3, 1.3 } })
			b:folds(-0.1, 0.4, 0.24, 0.03, 8 + side)
			b:ribs(-0.46, -0.14, 0.12, SHADE, 8)
			-- A white ribbon threaded through the cuff.
			for _, name in { "front", "back", "out", "in" } do
				for index = -1, 1 do
					b:put(name, index * 0.38, -0.17, 0.2, 0.07, 0.19, CREAM)
				end
			end
			b:bow("out", 0, -0.17, 0.26, 0, 0.4, CREAM, hex("f2e2c6"))
			b:frills(-0.45, 0.07, 0.1, CREAM, { side = -1, step = 0.12, lean = 0.5 })
		end,
	}
end

-- The teddy cape ---------------------------------------------------------------------------------------------
do
	local HONEY, CARAMEL, NAVY, STITCH, BRASS = hex("dfb67e"), hex("b98a52"), hex("2d3f63"), hex("d8b06a"), hex("e6c67c")
	local FLEECE = { "fleece", 0.018, 0.0028 }
	Clothes.Head_TeddyHood = { Head = function(b)
		b:special("cowl", C(), HONEY, { inside = hex("f4e2c4"), rim = light(HONEY, 0.2), rimWide = 0.17 })
		for _, x in { -1, 1 } do
			local ear = C(x * 0.56, 0.96, 0.1) * A(rad(-6), rad(-x * 14), rad(-x * 22))
			Tailor.plate(b.list, 0.52, 0.2, ear, HONEY)
			Tailor.plate(b.list, 0.32, 0.05, ear * C(0, -0.02, -0.11), hex("f4e2c4"))
		end
		-- A small sleepy face on the hood.
		for _, x in { -1, 1 } do
			Tailor.plate(b.list, 0.08, 0.04, C(x * 0.2, 0.98, -0.36) * A(rad(62), 0, 0), hex("5b3f2a"))
		end
		Tailor.ball(b.list, 0.12, C(0, 0.965, -0.46), hex("5b3f2a"))
	end }

	Clothes.Outfit_TeddyCape = {
		UpperTorso = function(b)
			-- The top of the pinafore over a white shirt.
			b:cover(0.05, hex("f7f1e8"))
			b:wrap(-0.82, 0.1, 0.08, NAVY, { pattern = { "denim", 0.12 } })
			b:shape("front", 0, 0.24, { -0.56, -0.2, 0.56, -0.2, 0.46, 0.2, 0.2, 0.16, 0, 0.1, -0.2, 0.16, -0.46, 0.2 }, 0.11, NAVY, { edge = STITCH })
			for index = 0, 3 do
				b:button("front", 0, 0.2 - index * 0.24, 0.09, 0.12, BRASS)
			end
			b:stitch("front", { -0.09, 0.3, -0.09, -0.8 }, 0.1, STITCH)
			b:stitch("front", { 0.09, 0.3, 0.09, -0.8 }, 0.1, STITCH)
			for _, x in { -1, 1 } do
				b:line("front", { x * 0.38, 0.4, x * 0.42, 0.82 }, 0.13, 0.09, NAVY)
				b:button("front", x * 0.38, 0.4, 0.1, 0.12, BRASS)
			end
			-- The fleece cape: open in front, wide at the hem, longer behind.
			b:drape(-1.3, 0.84, 0.13, HONEY, { flare = 0.66, waves = 15, deep = 0.07, start = 0.05, gap = 0.98, rise = 0.3, curve = 0.95, lining = hex("f0dcbc"), pattern = FLEECE, bands = { { 0, 0.07, CARAMEL } } })
			b:collar(HONEY, { rise = 0.1, drop = 0.16, point = 0.08, wide = 0.3, front = 0.34, lift = 0.13, trim = CARAMEL })
			-- A paw patch, and a toggle that closes it.
			b:put("front", 0, 0.62, 0.74, 0.05, 0.24, CARAMEL)
			b:put("front", 0, 0.62, 0.24, 0.1, 0.27, hex("7a5432"), 0, nil, 0.08)
			for _, x in { -1, 1 } do
				b:button("front", x * 0.4, 0.62, 0.15, 0.24, CARAMEL)
			end
			Tailor.paw(b.list, b:onDrape("back", 0, 0.62, -1.3, 0.84, 0.13, 0.66, 0.1), 0.42, CARAMEL)
		end,
		LowerTorso = function(b)
			b:wrap(-0.02, 0.21, 0.12, NAVY)
		end,
		UpperArm = function(b, side)
			b:wrap(-0.61, 0.61, 0.16, HONEY, { belly = 0.05, round = 0.24, pattern = FLEECE })
			b:folds(-0.5, 0.3, 0.26, 0.036, 4 + side)
		end,
		LowerArm = function(b, side)
			b:drape(-0.4, 0.54, 0.19, HONEY, { flare = 0.16, waves = 9, deep = 0.04, start = 0.05, lining = hex("f0dcbc"), pattern = FLEECE, bands = { { 0, 0.07, CARAMEL } } })
		end,
	}

	Clothes.Legs_DenimPinafore = {
		LowerTorso = function(b)
			b:cover(0.04, NAVY)
			b:drape(-1.16, 0.2, 0.09, NAVY, { flare = 0.32, waves = 6, deep = 0.03, start = 0.0, lining = dark(NAVY, 0.4), pattern = { "denim", 0.2 }, bands = { { 0.07, 0.018, STITCH }, { 0.12, 0.018, STITCH } } })
			b:wrap(0.06, 0.2, 0.11, NAVY)
			b:stitch("front", { -1.0, 0.08, 1.0, 0.08 }, 0.12, STITCH)
			b:stitch("back", { -1.0, 0.08, 1.0, 0.08 }, 0.12, STITCH)
			for index = 0, 4 do
				Tailor.plate(b.list, 0.09, 0.04, b:onDrape("front", 0, 0.1 + index * 0.19, -1.16, 0.2, 0.09, 0.32, 0.06), BRASS)
			end
			for _, x in { -1, 1 } do
				local at = b:onDrape("front", x * 0.56, 0.42, -1.16, 0.2, 0.09, 0.32, 0.07)
				b:box(0.5, 0.5, 0.05, at, light(NAVY, 0.06))
				b:box(0.5, 0.05, 0.06, at * C(0, 0.23, 0), light(NAVY, 0.16))
				for index = -2, 2 do
					b:box(0.05, 0.018, 0.02, at * C(index * 0.09, 0.17, -0.03), STITCH)
					b:box(0.05, 0.018, 0.02, at * C(index * 0.09, -0.21, -0.03), STITCH)
					b:box(0.018, 0.05, 0.02, at * C(-0.22, index * 0.08, -0.03), STITCH)
					b:box(0.018, 0.05, 0.02, at * C(0.22, index * 0.08, -0.03), STITCH)
				end
			end
		end,
	}
end

return { Clothes = Clothes }
