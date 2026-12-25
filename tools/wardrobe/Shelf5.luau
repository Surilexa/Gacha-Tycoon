-- Clothes for the outfit shop, fifth shelf: the midnight rider, the azure drake, the shadow runner, the crimson count and cloud overalls.
local Tailor, Basics, Shapes, Metal = require(script.Parent.Tailor), require(script.Parent.Shelf1), require(script.Parent.Shelf3), require(script.Parent.Shelf4)
local hex, V, C, A, rad = Color3.fromHex, Vector3.new, CFrame.new, CFrame.Angles, math.rad
local dark, light = Tailor.dark, Tailor.light
local sleeves, trousers, waistband = Basics.Sleeves, Basics.Trousers, Basics.Waistband
local SPARK, GEM, LEAF = Shapes.Spark, Shapes.Gem, Shapes.Leaf
local badge, curl = Metal.Badge, Metal.Curl
local STEEL, INK, SNOW = hex("dfe3ec"), hex("17171c"), hex("fdfcfb")

local Clothes = {}

-- The midnight rider -----------------------------------------------------------------------------------------
do
	local HIDE, SHEEN, SHIRT, SEAM = hex("2f2d33"), hex("4a4751"), hex("201f25"), hex("6e6a78")
	Clothes.Outfit_MidnightRider = {
		UpperTorso = function(b)
			b:cover(0.05, SHIRT)
			b:folds(-0.7, 0.2, 0.32, 0.022, 3)
			b:collar(SHIRT, { rise = 0.12, flare = 0.02, front = 0.05, lift = 0.05, low = 0.76 })
			local neck = {}
			for index = -5, 5 do
				table.insert(neck, b:at("front", index * 0.07, 0.24 + (index / 5) ^ 2 * 0.5, 0.09).Position)
			end
			Tailor.chain(b.list, neck, 0.05, STEEL)
			Tailor.cross(b.list, b:at("front", 0, 0.1, 0.12), 0.26, STEEL, 0.05, { shine = 0.35 })
			-- The leather jacket with wide lapels.
			b:wrap(-0.8, 0.82, 0.13, HIDE, { gap = 0.8, lining = INK })
			b:folds(-0.7, 0.2, 0.3, 0.028, 8)
			for _, x in { -1, 1 } do
				b:shape("front", x * 0.52, 0.34, { -0.14, 0.44, 0.36, 0.44, 0.3, 0.18, 0.42, 0.1, 0.12, -0.42, -0.12, -0.42 }, 0.19, SHEEN, { flip = x == -1, edge = SEAM })
				b:button("front", x * 0.82, 0.42, 0.075, 0.2, STEEL)
				b:button("front", x * 0.66, 0.02, 0.075, 0.2, STEEL)
				b:zip("front", x * 0.41, -0.78, -0.02, 0.15, STEEL, INK, if x == 1 then -0.6 else false)
				-- Slanted zip pockets.
				b:line("front", { x * 0.58, -0.32, x * 0.88, -0.14 }, 0.07, 0.15, INK)
				b:line("front", { x * 0.58, -0.32, x * 0.88, -0.14 }, 0.03, 0.165, STEEL)
				b:hanging("front", x * 0.57, -0.3, 0.16, 0.05, 0.17, INK, STEEL)
				b:line("back", { x * 0.5, 0.42, x * 0.44, -0.78 }, 0.025, 0.14, SEAM)
				b:line("front", { x * 0.56, 0.1, x * 0.94, 0.1 }, 0.02, 0.14, SEAM)
			end
			b:line("back", { -0.96, 0.42, 0.96, 0.42 }, 0.03, 0.14, SEAM)
			b:stitch("back", { -0.96, 0.37, 0.96, 0.37 }, 0.14, SEAM)
			b:put("back", 0, 0.62, 0.05, 0.22, 0.16, INK)
			b:line("back", { 0, 0.4, 0, -0.78 }, 0.025, 0.14, SEAM)
			b:star("back", 0, 0.02, 0.15, 0, 0.42, SHEEN, 5, 0.42, 0.03)
			b:collar(SHEEN, { rise = 0.2, drop = 0.22, point = 0.14, wide = 0.34, front = 0.36, lift = 0.13, trim = SEAM })
		end,
		LowerTorso = function(b)
			b:wrap(0.0, 0.22, 0.16, HIDE, { gap = 0.8, lining = INK })
			b:strap(0.08, 0.1, 0.18, SHEEN)
			b:put("front", 0, 0.08, 0.8, 0.18, 0.14, INK)
			b:buckle("front", 0, 0.08, 0.25, 0.19, 0.16, STEEL)
			for _, x in { -0.7, 0.7 } do
				b:button("back", x, 0.08, 0.07, 0.2, STEEL)
			end
		end,
		UpperArm = function(b, side)
			b:cover(0.1, HIDE)
			b:folds(-0.5, 0.2, 0.2, 0.034, 5 + side)
			b:put("front", 0, 0.5, 1.1, 0.12, 0.13, SHEEN)
			b:put("back", 0, 0.5, 1.1, 0.12, 0.13, SHEEN)
			b:button("front", side * 0.36, 0.5, 0.06, 0.15, STEEL)
			b:stitch("out", { -0.5, 0.42, 0.5, 0.42 }, 0.115, SEAM)
		end,
		LowerArm = function(b, side)
			-- Pushed up to the elbow.
			b:wrap(-0.02, 0.54, 0.14, HIDE, { belly = 0.04 })
			b:folds(0.0, 0.5, 0.12, 0.045, 8 + side)
			b:wrap(-0.08, 0.02, 0.12, SHEEN)
			b:zip("out", 0.2, 0.0, 0.3, 0.19, STEEL, INK, 0.06)
			-- Gloves without fingertips.
			b:wrap(-0.54, -0.36, 0.05, INK)
			b:strap(-0.44, 0.07, 0.065, SHEEN, STEEL, "out")
		end,
		Hand = function(b)
			b:wrap(-0.04, 0.17, 0.045, INK)
			for index = -1, 1 do
				b:button("front", index * 0.22, 0.08, 0.08, 0.06, STEEL)
			end
			b:put("out", 0, 0.06, 0.4, 0.12, 0.06, SHEEN)
		end,
	}

	Clothes.Legs_MidnightCargo = trousers(hex("2b292e"), {
		thigh = 0.09, calf = 0.13, bottom = -0.46, seam = SEAM, waist = INK,
		hips = function(b)
			b:wrap(0.03, 0.17, 0.1, INK)
			b:buckle("front", 0, 0.1, 0.25, 0.19, 0.12, STEEL)
			for _, x in { -1, 1 } do
				b:hanging("front", x * 0.6, 0.02, 0.6, 0.07, 0.13, INK, STEEL)
			end
		end,
		upper = function(b, side)
			b:pocket("out", 0, -0.12, 0.66, 0.6, 0.1, hex("38353c"), { flap = true, stitch = SEAM, button = STEEL, deep = 0.12 })
			b:hanging("out", 0.2, 0.14, 0.72, 0.07, 0.27, INK, STEEL)
			b:strap(-0.46, 0.08, 0.13, INK, STEEL, "front", side * -0.2)
			b:cord("front", { side * 0.08, 0.55, side * 0.26, 0.36, side * 0.52, 0.28 }, 0.03, 0.12, SEAM)
		end,
		lower = function(b)
			b:shape("front", 0, 0.38, { -0.36, 0.2, 0.36, 0.2, 0.4, -0.2, 0.2, -0.28, -0.2, -0.28, -0.4, -0.2 }, 0.17, hex("38353c"), { edge = SEAM })
			for index = -1, 1 do
				b:put("front", 0, 0.38 + index * 0.1, 0.6, 0.03, 0.18, INK)
			end
		end,
	})

	Clothes.Feet_MidnightBoots = {
		LowerLeg = function(b)
			b:wrap(-0.62, 0.02, 0.12, HIDE)
			b:wrap(-0.03, 0.05, 0.15, SHEEN)
			b:laces("front", 0, -0.6, -0.08, 0.38, 0.135, SEAM, 5, 0.3)
			b:strap(-0.14, 0.09, 0.145, INK, STEEL, "out")
			b:strap(-0.4, 0.09, 0.145, INK, STEEL, "out")
			b:put("back", 0, -0.02, 0.12, 0.2, 0.17, INK)
		end,
		Foot = function(b)
			b:bootFoot({ sole = INK, upper = HIDE, toe = SHEEN, thick = 0.22, trim = SEAM })
			for index = -2, 2 do
				b:box(0.1, 0.12, 0.06, C(b.side * 0.045 + index * 0.21, -0.13, -0.94), hex("3a3840"))
			end
		end,
	}
end

-- The azure drake --------------------------------------------------------------------------------------------
do
	local ICE, BLACK, AZURE, DEEP, ASH = hex("f4f7fb"), hex("23252e"), hex("3f7ff0"), hex("2a4bb0"), hex("8d94a8")
	Clothes.Outfit_AzureDrake = {
		UpperTorso = function(b)
			b:cover(0.05, BLACK)
			-- Crossed straps on the chest with a blue gem.
			b:line("front", { -0.34, 0.6, 0.3, -0.3 }, 0.08, 0.075, AZURE)
			b:line("front", { 0.34, 0.6, -0.3, -0.3 }, 0.08, 0.08, AZURE)
			b:shape("front", 0, 0.12, SPARK, 0.13, hex("a8d4ff"), { size = 0.17, edge = SNOW })
			b:collar(BLACK, { rise = 0.22, flare = 0.04, front = 0.12, lift = 0.05, low = 0.74, trim = AZURE })
			for index = 0, 2 do
				b:put("front", 0, -0.42 - index * 0.13, 0.4 - index * 0.05, 0.03, 0.065, DEEP)
			end
			b:wrap(-0.74, 0.82, 0.13, ICE, { gap = 0.86, lining = DEEP, belly = 0.02 })
			b:folds(-0.6, 0.3, 0.3, 0.03, 6)
			for _, x in { -1, 1 } do
				b:zip("front", x * 0.44, -0.7, 0.72, 0.155, ASH, BLACK, if x == 1 then 0.1 else false)
				b:shape("front", x * 0.8, 0.42, { -0.24, 0.4, 0.22, 0.4, 0.22, -0.3, 0.02, -0.2, -0.14, 0.1 }, 0.17, BLACK, { flip = x == -1, edge = AZURE })
				b:shape("front", x * 0.74, -0.36, { -0.2, 0.16, 0.24, 0.22, 0.24, 0.1, -0.2, 0.04 }, 0.165, BLACK, { flip = x == -1, edge = AZURE })
				b:shape("back", x * 0.34, 0.36, { 0, 0.14, 0.2, 0.2, 0.34, 0.08, 0.22, 0.1, 0.24, -0.04, 0.12, 0.04, 0.06, -0.12, 0, -0.02 }, 0.2, hex("8fa3c4"), { flip = x == -1, size = 0.95 })
				b:cord("back", { x * 0.98, 0.14, x * 0.5, 0.06, x * 0.3, -0.7 }, 0.03, 0.145, hex("c4cddd"))
			end
			b:shape("back", 0, 0.38, GEM, 0.17, AZURE, { size = 0.2, edge = hex("a8d4ff") })
			b:ribs(-0.82, -0.7, 0.12, BLACK, 8, { gap = 0.86, lining = DEEP })
			b:collar(ICE, { rise = 0.3, flare = 0.14, front = 0.42, lift = 0.13, trim = AZURE })
		end,
		LowerTorso = function(b)
			b:wrap(0.0, 0.2, 0.15, BLACK)
			b:wrap(0.05, 0.13, 0.165, AZURE)
			b:buckle("front", 0, 0.09, 0.26, 0.2, 0.18, STEEL)
			b:shape("front", 0.34, 0.09, SPARK, 0.19, hex("a8d4ff"), { size = 0.1 })
			for _, x in { -0.55, 0.6 } do
				b:hanging("front", x, 0.04, 0.5, 0.09, 0.2, AZURE, STEEL, x * 8)
			end
		end,
		UpperArm = function(b, side)
			b:cover(0.12, ICE, { belly = 0.04 })
			b:folds(-0.5, 0.1, 0.22, 0.036, 4 + side)
			b:shape("out", 0, 0.24, { -0.6, 0.36, 0.6, 0.36, 0.6, -0.1, 0, -0.44, -0.6, -0.1 }, 0.19, BLACK, { edge = AZURE })
			b:shape("out", 0, 0.24, SPARK, 0.22, STEEL, { size = 0.2 })
			b:shape("out", 0, 0.24, GEM, 0.24, AZURE, { size = 0.09 })
			for _, face in { "front", "back" } do
				b:shape(face, side * 0.24, 0.4, { -0.3, 0.2, 0.36, 0.2, 0.36, -0.2 }, 0.18, BLACK, { flip = side == -1, edge = AZURE })
			end
			b:strap(-0.36, 0.09, 0.19, BLACK, STEEL, "out")
		end,
		LowerArm = function(b, side)
			b:wrap(0.12, 0.54, 0.16, ICE, { belly = 0.05 })
			b:folds(0.14, 0.5, 0.16, 0.042, 7 + side)
			b:ribs(0.04, 0.14, 0.11, BLACK, 7)
			b:wrap(-0.54, 0.06, 0.05, BLACK)
			b:wrap(-0.5, -0.34, 0.09, AZURE)
			b:strap(-0.42, 0.06, 0.11, ICE, STEEL, "out")
			b:put("out", 0, -0.12, 0.34, 0.2, 0.08, ASH)
			b:shape("out", 0, -0.12, SPARK, 0.1, AZURE, { size = 0.09 })
		end,
		Hand = function(b)
			b:wrap(-0.02, 0.17, 0.045, BLACK)
			b:put("out", 0, 0.08, 0.5, 0.1, 0.065, AZURE)
			b:put("front", 0, 0.08, 0.6, 0.08, 0.065, ASH)
		end,
	}

	Clothes.Legs_DrakeStraps = trousers(hex("282a33"), {
		thigh = 0.1, calf = 0.15, bottom = -0.4, seam = DEEP, waist = BLACK, cloth = { belly = 0.02 },
		hips = function(b)
			b:wrap(0.03, 0.17, 0.1, BLACK)
			b:wrap(0.08, 0.12, 0.112, AZURE)
			b:buckle("front", 0, 0.1, 0.25, 0.19, 0.12, STEEL)
		end,
		upper = function(b, side)
			for index = 0, 1 do
				b:strap(0.0 - index * 0.24, 0.09, 0.135, if index == 0 then AZURE else BLACK, STEEL, "front", side * 0.14)
			end
			-- A long ribbon with chevrons at the side.
			b:put("out", 0.06, -0.1, 0.22, 1.0, 0.15, AZURE)
			for index = -2, 2 do
				b:shape("out", 0.06, -0.1 + index * 0.18, { -0.08, 0.03, 0, -0.04, 0.08, 0.03, 0.08, -0.02, 0, -0.09, -0.08, -0.02 }, 0.165, ICE)
			end
			b:pocket("out", -0.3, -0.16, 0.3, 0.5, 0.12, BLACK, { flap = true, stitch = AZURE, button = STEEL, deep = 0.08 })
		end,
		lower = function(b, side)
			b:shape("front", 0, 0.36, { -0.34, 0.22, 0.34, 0.22, 0.42, 0, 0.2, -0.28, -0.2, -0.28, -0.42, 0 }, 0.2, BLACK, { edge = AZURE })
			b:shape("front", 0, 0.36, GEM, 0.22, AZURE, { size = 0.11, edge = STEEL })
			b:hanging("out", 0.06, 0.5, 0.7, 0.14, 0.21, AZURE, STEEL)
			b:strap(-0.24, 0.08, 0.18, BLACK, STEEL, "out")
			b:ribs(-0.5, -0.38, 0.08, BLACK, 7)
		end,
	})

	Clothes.Feet_DrakeRunners = {
		LowerLeg = function(b)
			b:wrap(-0.62, -0.32, 0.1, BLACK)
			b:wrap(-0.38, -0.3, 0.13, AZURE)
			b:strap(-0.5, 0.1, 0.13, ICE, STEEL, "out")
		end,
		Foot = function(b)
			b:shoe({ sole = ICE, tread = AZURE, mid = AZURE, upper = ICE, toe = BLACK, heel = AZURE, side = AZURE, stripes = BLACK, tongue = BLACK, lace = AZURE, tall = 0.52, thick = 0.26 })
			for _, name in { "out", "in" } do
				b:shape(name, 0, 0.14, { -0.44, -0.14, -0.1, 0.16, 0.06, 0.02, 0.4, 0.2, 0.2, -0.14 }, 0.155, BLACK, { edge = AZURE })
			end
		end,
	}

	Clothes.Back_DrakeTail = {
		LowerTorso = function(b)
			local path = { V(0, 0, 0.48), V(0.04, -0.3, 0.94), V(0.16, -0.86, 1.28), V(0.46, -1.42, 1.44), V(0.9, -1.8, 1.5), V(1.4, -1.86, 1.5), V(1.76, -1.56, 1.46) }
			local wide = { 0.56, 0.5, 0.42, 0.34, 0.25, 0.16, 0.04 }
			b:tube(path, wide, DEEP, { sides = 14, steps = 7, colors = { hex("263a7c"), DEEP, DEEP, AZURE } })
			local line = Tailor.curve(path, 6)
			for index = 3, #line - 2 do
				local share = index / #line
				local at = CFrame.lookAt(line[index], line[index + 1])
				local thick = 0.56 - share * 0.5
				if index % 2 == 1 then -- the crest: blue fins along its back
					Tailor.special(b.list, "shape", at * C(0, thick * 0.46, 0.05) * A(0, rad(90), 0), AZURE, { points = { -0.13, -0.05, 0.13, -0.05, 0.22, 0.2 * (1.25 - share), 0.02, 0.1 }, deep = 0.06, bevel = 0.02, back = true, size = 1, edge = hex("8fc0ff") })
				end
				-- Pale plates below.
				Tailor.special(b.list, "shape", at * C(0, -thick * 0.47, 0) * A(rad(-90), 0, 0), ICE, { points = { -thick * 0.34, 0.09, thick * 0.34, 0.09, thick * 0.26, -0.07, 0, -0.1, -thick * 0.26, -0.07 }, deep = 0.05, bevel = 0.018 })
				for _, x in { -1, 1 } do
					if index % 2 == 0 and share < 0.8 then
						Tailor.special(b.list, "shape", at * C(x * thick * 0.485, 0.02, 0) * A(0, rad(-90 * x), 0) * A(0, 0, rad(90 * x)), hex("35509c"), { points = { 0, 0.1, 0.08, 0, 0, -0.1, -0.08, 0 }, deep = 0.03 })
					end
				end
			end
		end,
	}

	Clothes.Hand_DrakeBlade = { Hand = function(b)
		local list = b.list
		local at = C(0, 0, 0) * A(rad(-78), 0, 0)
		local function part(points, color, deep, off, edge, extra)
			local more = extra or {}
			more.points, more.deep, more.edge, more.back = points, deep, edge, true
			Tailor.special(list, "shape", at * A(0, rad(90), 0) * C(0, 0, off or 0), color, more)
		end
		-- The grip with its wrap, the guard and the long single edge.
		b:tube({ (at * C(0, -0.62, 0)).Position, (at * C(0, 0.5, 0)).Position }, { 0.13, 0.13 }, BLACK, { sides = 8, tip = "cut" })
		for index = -3, 2 do
			for _, x in { -1, 1 } do
				b:box(0.03, 0.2, 0.05, at * C(x * 0.065, index * 0.17 + 0.06, 0) * A(rad(40), 0, 0), AZURE)
			end
		end
		b:box(0.18, 0.12, 0.18, at * C(0, -0.68, 0), STEEL)
		part({ 0, 0.16, 0.12, 0, 0, -0.16, -0.12, 0 }, AZURE, 0.2, 0, hex("8fc0ff"))
		part({ -0.36, 0.52, -0.2, 0.62, 0.2, 0.62, 0.42, 0.74, 0.3, 0.5, -0.24, 0.46 }, ASH, 0.18, 0, STEEL, { bevel = 0.04 })
		part({ -0.12, 0.6, 0.1, 0.6, 0.12, 2.6, 0.02, 3.5, -0.1, 2.7 }, hex("dfeaf8"), 0.07, 0, SNOW, { bevel = 0.03 })
		part({ 0.02, 0.62, 0.1, 0.62, 0.115, 2.6, 0.03, 3.3, 0.04, 2.5 }, AZURE, 0.085, 0, hex("8fc0ff"), { bevel = 0.02 })
		for _, x in { -1, 1 } do
			Tailor.special(list, "shape", at * C(x * 0.105, 0.6, 0) * A(0, rad(-90 * x), 0), AZURE, { points = { 0, 0.1, 0.07, 0, 0, -0.1, -0.07, 0 }, deep = 0.04, edge = SNOW })
		end
		b:tube({ (at * C(0, -0.72, 0)).Position, (at * C(0.06, -0.9, 0.05)).Position, (at * C(0.02, -1.1, 0.2)).Position }, { 0.03, 0.03 }, AZURE, { sides = 5 })
		b:box(0.06, 0.24, 0.03, at * C(0.02, -1.16, 0.26) * A(rad(-30), 0, 0), AZURE)
	end }
end

-- The shadow runner ------------------------------------------------------------------------------------------
do
	local NIGHT, CHALK, IRON = hex("26262c"), hex("f5f5f7"), hex("9a9ba6")
	Clothes.Face_ShadowScarf = { Head = function(b)
		-- A mask over the nose, and a scarf in three loose rolls around the neck.
		local points = {}
		for index = 0, 10 do
			local angle = rad(-100 + index * 20)
			table.insert(points, V(math.sin(angle) * 0.63, -0.24 + math.cos(angle) * 0.05, -math.cos(angle) * 0.63))
		end
		b:tube(points, { 0.3, 0.42, 0.44, 0.42, 0.3 }, NIGHT, { sides = 10, steps = 2, flat = 1.15 })
		b:tube({ V(-0.3, -0.06, -0.72), V(0, -0.02, -0.8), V(0.3, -0.06, -0.72) }, { 0.04, 0.04 }, IRON, { sides = 6 })
		for index, spot in { { 0.74, -0.56, 0.36 }, { 0.82, -0.7, 0.34 }, { 0.72, -0.44, 0.24 } } do
			local round = {}
			for step = 0, 14 do
				local angle = step / 14 * math.pi * 2
				table.insert(round, V(math.sin(angle) * spot[1], spot[2] - math.cos(angle) * 0.07 * (if index == 2 then -1 else 1), -math.cos(angle) * spot[1]))
			end
			b:tube(round, { spot[3], spot[3] }, if index == 2 then light(NIGHT, 0.06) else NIGHT, { sides = 9, steps = 2 })
		end
		b:special("shape", C(0.4, -0.98, -0.76) * A(rad(8), rad(-14), rad(8)), NIGHT, { points = { -0.16, 0.2, 0.16, 0.2, 0.2, -0.36, 0.08, -0.28, -0.04, -0.4, -0.2, -0.3 }, deep = 0.08, bevel = 0.025, back = true, edge = light(NIGHT, 0.14) })
	end }

	Clothes.Outfit_ShadowRunner = {
		UpperTorso = function(b)
			b:cover(0.12, NIGHT)
			b:folds(-0.7, 0.3, 0.28, 0.032, 5)
			for _, x in { -1, 1 } do
				b:shape("front", x * 0.84, 0.24, { -0.12, 0.56, 0.24, 0.56, 0.24, -0.5, 0.08, -0.36, -0.06, 0.0 }, 0.155, CHALK, { flip = x == -1 })
				b:shape("back", x * 0.84, 0.24, { -0.12, 0.56, 0.24, 0.56, 0.24, -0.5, 0.08, -0.36, -0.06, 0.0 }, 0.155, CHALK, { flip = x == -1 })
				b:shape("front", x * 0.52, -0.5, { -0.06, 0.24, 0.06, 0.24, 0.24, -0.2, 0.1, -0.24 }, 0.165, CHALK, { flip = x == -1 })
			end
			b:zip("front", 0, -0.8, 0.7, 0.14, IRON, INK, 0.52)
			b:shape("front", 0.42, 0.3, { -0.13, 0.1, 0.13, 0.1, 0, -0.14 }, 0.15, CHALK)
			b:shape("front", 0.42, 0.31, { -0.06, 0.05, 0.06, 0.05, 0, -0.06 }, 0.165, NIGHT)
			-- The mark on the back: a triangle inside a triangle.
			b:shape("back", 0, 0.06, { -0.36, 0.26, 0.36, 0.26, 0, -0.36 }, 0.15, CHALK)
			b:shape("back", 0, 0.08, { -0.21, 0.14, 0.21, 0.14, 0, -0.2 }, 0.17, NIGHT)
			b:shape("back", 0.05, 0.11, { -0.05, 0.05, 0.13, 0.05, 0.02, -0.12 }, 0.185, CHALK)
			b:cords(0.2, 0.6, 0.62, 0.13, CHALK, CHALK, 0.06)
			b:hood(NIGHT, INK, CHALK, { wide = 0.34 })
		end,
		LowerTorso = function(b)
			b:wrap(0.0, 0.215, 0.17, NIGHT)
			b:wrap(-0.18, 0.02, 0.165, CHALK)
			b:wrap(-0.11, -0.05, 0.18, NIGHT)
		end,
		UpperArm = function(b, side)
			b:cover(0.13, CHALK, { belly = 0.03 })
			b:folds(-0.5, 0.2, 0.22, 0.034, 3 + side)
			for index = 0, 1 do
				b:shape("out", 0, 0.16 - index * 0.24, { -0.3, -0.1, 0, 0.12, 0.3, -0.1, 0.3, 0.02, 0, 0.24, -0.3, 0.02 }, 0.185, NIGHT)
			end
		end,
		LowerArm = function(b, side)
			b:wrap(-0.2, 0.54, 0.17, CHALK, { belly = 0.07, round = 0.22 })
			b:folds(-0.14, 0.46, 0.18, 0.042, 7 + side)
			b:ribs(-0.36, -0.18, 0.1, NIGHT, 7)
			b:wrap(-0.54, -0.34, 0.05, INK)
			b:strap(-0.45, 0.06, 0.065, IRON)
		end,
		Hand = function(b)
			b:wrap(-0.02, 0.17, 0.045, INK)
			b:shape("out", 0, 0.08, { -0.1, 0.06, 0.1, 0.06, 0, -0.08 }, 0.065, CHALK)
		end,
	}

	Clothes.Legs_ShadowJoggers = trousers(hex("2a2a31"), {
		thigh = 0.12, calf = 0.17, bottom = -0.4, seam = hex("4b4b55"), waist = NIGHT, cloth = { belly = 0.03 },
		hips = function(b)
			b:wrap(0.03, 0.17, 0.1, INK)
			for index, x in { -0.52, 0.46 } do -- two straps through steel rings
				b:hanging("front", x, 0.1, if index == 1 then 0.95 else 0.74, 0.13, 0.17, IRON, STEEL, x * -6)
				b:buckle("front", x, -0.06, 0.22, 0.2, 0.2, STEEL)
			end
		end,
		upper = function(b, side)
			b:pocket("out", 0, -0.14, 0.62, 0.62, 0.14, NIGHT, { flap = true, stitch = IRON, button = STEEL, deep = 0.12 })
			b:put("out", 0, -0.24, 0.16, 0.44, 0.29, CHALK)
			b:buckle("out", 0, -0.12, 0.22, 0.16, 0.31, STEEL)
			b:hanging("out", 0.26, 0.0, 0.5, 0.06, 0.28, INK, STEEL)
			b:cord("front", { side * 0.1, 0.55, side * 0.28, 0.34, side * 0.52, 0.26 }, 0.035, 0.155, CHALK)
		end,
		lower = function(b)
			b:line("front", { -0.4, 0.44, 0.4, 0.36 }, 0.03, 0.2, hex("4b4b55"))
			b:shape("out", 0, 0.1, { -0.1, 0.24, 0.1, 0.24, 0.02, -0.24, -0.02, -0.24 }, 0.215, CHALK)
			b:ribs(-0.52, -0.38, 0.09, NIGHT, 7)
		end,
	})

	Clothes.Feet_ShadowTops = {
		LowerLeg = function(b)
			b:wrap(-0.62, -0.26, 0.11, NIGHT)
			b:wrap(-0.32, -0.24, 0.14, CHALK)
			b:strap(-0.46, 0.12, 0.145, CHALK, nil)
			b:put("front", 0, -0.24, 0.4, 0.2, 0.15, CHALK)
		end,
		Foot = function(b)
			b:shoe({ sole = CHALK, tread = hex("dcdce2"), upper = CHALK, toe = CHALK, heel = NIGHT, side = NIGHT, tongue = NIGHT, lace = NIGHT, tall = 0.54, thick = 0.26 })
			for _, name in { "out", "in" } do
				b:shape(name, 0.02, 0.16, { -0.2, -0.12, 0.2, -0.12, 0, 0.18 }, 0.16, CHALK)
				b:shape(name, 0.02, 0.14, { -0.1, -0.06, 0.1, -0.06, 0, 0.1 }, 0.175, NIGHT)
			end
			b:box(1.12, 0.14, 0.2, C(b.side * 0.045, 0.36, -0.58) * A(rad(-20), 0, 0), NIGHT)
		end,
	}
end

-- The crimson count ------------------------------------------------------------------------------------------
do
	local BLACK, SOOT, BLOOD, GARNET, SILVER = hex("26222a"), hex("37313c"), hex("a81f36"), hex("e0364f"), hex("cfc6c4")
	-- Torn cloth: a strip that gets narrower in points, with a red end.
	local function rag(list, at, long, wide, seed, tail)
		local left, right = {}, {}
		for index = 0, 5 do
			local t = index / 5
			local roll = math.sin((index * 5.7 + seed * 2.9) * 12.9898) * 43758.5453
			roll -= math.floor(roll)
			local w = wide * (1 - t * 0.55) * (0.75 + roll * 0.4)
			table.insert(right, { w / 2 + math.sin(t * 3 + seed) * wide * 0.3 * t, -long * t })
			table.insert(left, 1, { -w / 2 + math.sin(t * 3 + seed) * wide * 0.3 * t, -long * (t - (if index == 5 then 0.13 else 0)) })
		end
		local whole = {}
		for _, point in right do
			table.insert(whole, point[1])
			table.insert(whole, point[2])
		end
		table.insert(whole, (right[6][1] + left[1][1]) / 2)
		table.insert(whole, -long * 0.9)
		for _, point in left do
			table.insert(whole, point[1])
			table.insert(whole, point[2])
		end
		Tailor.special(list, "shape", at, BLACK, { points = whole, deep = 0.045, back = true, edge = BLOOD, lining = BLOOD })
		-- Its red end, in front and behind.
		local e, f = right[5], left[2]
		local ends = { e[1], e[2], right[6][1], right[6][2] - 0.03, (right[6][1] + left[1][1]) / 2, -long * 0.89, left[1][1], left[1][2] - 0.03, f[1], f[2], (e[1] + f[1]) / 2, e[2] + long * (tail or 0.14) }
		Tailor.special(list, "shape", at * C(0, 0, -0.012), BLOOD, { points = ends, deep = 0.05, edge = GARNET })
	end

	Clothes.Outfit_CrimsonCount = {
		UpperTorso = function(b)
			b:cover(0.06, BLACK)
			-- An open shirt with a cross, and a waistcoat with silver lines.
			b:shape("front", 0, 0.46, { -0.26, 0.36, 0.26, 0.36, 0.0, -0.34 }, 0.075, hex("e8c0a6"), { deep = 0.03, edge = BLOOD })
			b:shape("front", 0, 0.42, { -0.035, 0.24, 0.035, 0.24, 0.035, 0.08, 0.13, 0.08, 0.13, 0.01, 0.035, 0.01, 0.035, -0.22, 0, -0.27, -0.035, -0.22, -0.035, 0.01, -0.13, 0.01, -0.13, 0.08, -0.035, 0.08 }, 0.11, GARNET, { edge = SILVER })
			for _, x in { -1, 1 } do
				b:cord("front", { x * 0.3, 0.8, x * 0.24, 0.5, 0, 0.06 }, 0.035, 0.09, SILVER)
				b:shape("front", x * 0.62, 0.12, { -0.2, 0.68, 0.34, 0.68, 0.36, -0.86, -0.02, -0.86, -0.14, -0.3, -0.3, 0.02 }, 0.13, SOOT, { flip = x == -1, edge = BLOOD, deep = 0.07 })
				curl(b, "front", x * 0.7, -0.1, 0.15, 0.145, SILVER, x == -1, 60)
				curl(b, "front", x * 0.7, -0.42, 0.13, 0.145, SILVER, x == 1, 220)
				b:cord("front", { x * 0.36, 0.0, x * 0.5, -0.24, x * 0.46, -0.7 }, 0.03, 0.145, SILVER)
				-- The filigree collar piece on the chest.
				b:cord("front", { 0, 0.02, x * 0.26, 0.16, x * 0.5, 0.42, x * 0.86, 0.5 }, 0.05, 0.16, SILVER)
				curl(b, "front", x * 0.5, 0.5, 0.13, 0.17, SILVER, x == 1, 0)
				b:shape("front", x * 0.8, 0.4, GEM, 0.18, GARNET, { size = 0.1, edge = SILVER })
			end
			for index = 0, 3 do
				b:button("front", 0, -0.14 - index * 0.17, 0.07, 0.075, SILVER)
			end
			badge(b, "front", 0, 0.02, 0.18, 0.2, SILVER, GARNET)
			-- The back: a silver net between the shoulders with a red heart stone.
			for _, x in { -1, 1 } do
				b:cord("back", { 0, 0.32, x * 0.34, 0.46, x * 0.6, 0.38, x * 0.98, 0.56 }, 0.05, 0.12, SILVER)
				b:cord("back", { 0, 0.62, x * 0.3, 0.5, x * 0.64, 0.6, x * 0.98, 0.46 }, 0.045, 0.12, SILVER)
				curl(b, "back", x * 0.5, 0.22, 0.13, 0.11, SILVER, x == -1, 90)
				b:cord("back", { x * 0.08, 0.1, x * 0.2, -0.24, x * 0.06, -0.5 }, 0.03, 0.08, BLOOD)
			end
			badge(b, "back", 0, 0.48, 0.15, 0.24, SILVER, GARNET)
			for index = 0, 2 do
				b:shape("back", 0, 0.02 - index * 0.26, GEM, 0.09, GARNET, { size = 0.07, edge = SILVER })
			end
			b:collar(BLACK, { rise = 0.44, flare = 0.26, front = 0.36, lift = 0.1, trim = BLOOD, trimWide = 0.05 })
			b:collar(BLOOD, { rise = 0.4, flare = 0.2, front = 0.36, lift = 0.09 })
		end,
		LowerTorso = function(b)
			b:wrap(-0.04, 0.22, 0.15, BLACK)
			b:wrap(0.05, 0.17, 0.17, SILVER)
			b:wrap(0.08, 0.14, 0.18, BLOOD)
			badge(b, "front", 0, 0.1, 0.22, 0.24, SILVER, GARNET)
			-- Chains across the front.
			for index = 1, 3 do
				for _, side in { -1, 1 } do
					local drop = {}
					for step = 0, 9 do
						local t = step / 9
						table.insert(drop, V(side * (0.14 + t * 0.92), 0.08 - math.sin(t * math.pi) * (0.06 + index * 0.13), -0.72 - math.sin(t * math.pi) * 0.12 + t * 0.2))
					end
					Tailor.chain(b.list, drop, 0.045, SILVER)
				end
			end
			-- The coat below the belt, torn at the hem.
			b:drape(-1.62, 0.1, 0.12, BLACK, { flare = 0.5, waves = 11, deep = 0.07, start = 0.05, gap = 0.8, curve = 0.9, lining = BLOOD, points = 0.5, spikes = 15, bands = { { 0, 0.1, BLOOD } } })
			for _, x in { -1, 1 } do
				Tailor.special(b.list, "shape", b:at("front", x * 0.62, -0.9, 0.5) * A(rad(16), 0, 0), SILVER, { points = { 0, 0.3, 0.05, 0.1, 0.16, 0, 0.05, -0.1, 0, -0.34, -0.05, -0.1, -0.16, 0, -0.05, 0.1 }, deep = 0.04, edge = light(SILVER, 0.4) })
				Tailor.special(b.list, "shape", b:at("front", x * 0.62, -0.9, 0.53) * A(rad(16), 0, 0), GARNET, { points = { 0, 0.08, 0.05, 0, 0, -0.08, -0.05, 0 }, deep = 0.04 })
			end
		end,
		UpperArm = function(b, side)
			b:cover(0.09, BLACK)
			b:folds(-0.5, 0.0, 0.24, 0.03, 4 + side)
			-- The pauldron: silver thorns around red stones.
			b:shape("out", 0, 0.36, { -0.68, 0.24, 0.68, 0.24, 0.72, 0.0, 0.4, -0.12, 0.2, -0.34, 0, -0.22, -0.2, -0.34, -0.4, -0.12, -0.72, 0.0 }, 0.22, SOOT, { deep = 0.12, edge = SILVER })
			b:box(1.26, 0.1, 1.3, C(side * 0.04, 0.62, 0), SOOT)
			for index = -2, 2 do
				b:tube({ b:at("out", index * 0.25, 0.46, 0.2).Position, b:at("out", index * 0.3, 0.72, 0.32).Position, b:at("out", index * 0.36, 0.98 - math.abs(index) * 0.08, 0.3).Position }, { 0.1, 0.07, 0.01 }, SILVER, { sides = 6, steps = 3, tip = "cut" })
				curl(b, "out", index * 0.24, 0.38, 0.11, 0.25, SILVER, index % 2 == 0, 40)
			end
			badge(b, "out", 0, 0.34, 0.28, 0.22, SILVER, GARNET)
			for _, face in { "front", "back" } do
				curl(b, face, side * 0.1, 0.44, 0.16, 0.13, SILVER, side == -1, 30)
				b:shape(face, side * 0.36, 0.42, GEM, 0.15, GARNET, { size = 0.09, edge = SILVER })
			end
			-- Torn red cloth that hangs from it.
			for index = 0, 2 do
				rag(b.list, b:at("back", (index - 1) * 0.36, 0.2, 0.13) * A(rad(12 + index * 4), 0, rad((index - 1) * 6)), 1.0 + index % 2 * 0.3, 0.4, index + side * 2, 0.2)
			end
			rag(b.list, b:at("out", -0.42, 0.2, 0.14) * A(rad(10), 0, rad(-6)), 0.9, 0.34, 4 + side, 0.2)
			for index = 0, 1 do
				local drop = {}
				for step = 0, 6 do
					local t = step / 6
					table.insert(drop, b:at("out", -0.44 + t * 0.88, 0.14 - math.sin(t * math.pi) * (0.16 + index * 0.16), 0.17).Position)
				end
				Tailor.chain(b.list, drop, 0.04, SILVER)
			end
		end,
		LowerArm = function(b, side)
			b:wrap(-0.3, 0.54, 0.11, BLACK)
			b:folds(0.1, 0.46, 0.2, 0.032, 8 + side)
			b:wrap(-0.5, 0.04, 0.14, SOOT)
			b:wrap(0.0, 0.05, 0.155, SILVER)
			b:wrap(-0.5, -0.45, 0.155, SILVER)
			badge(b, "out", 0, -0.22, 0.19, 0.2, SILVER, GARNET)
			for _, x in { -1, 1 } do
				curl(b, "out", x * 0.32, -0.22, 0.12, 0.155, SILVER, x == -1, 20)
			end
			b:shape("front", 0, -0.22, GEM, 0.165, GARNET, { size = 0.1, edge = SILVER })
			b:frills(-0.48, 0.02, 0.12, BLOOD, { side = -1, step = 0.16, lean = 0.5 })
		end,
	}

	Clothes.Legs_CrimsonCount = trousers(hex("29242c"), {
		thigh = 0.06, calf = 0.08, bottom = -0.61, waist = INK, seam = BLOOD, force = 0.026,
		hips = function(b)
			b:wrap(0.03, 0.16, 0.1, INK)
			b:buckle("front", 0, 0.1, 0.24, 0.18, 0.12, SILVER)
		end,
		upper = function(b, side)
			curl(b, "front", side * 0.24, 0.0, 0.13, 0.08, SILVER, side == -1, 70)
			curl(b, "out", 0, 0.1, 0.16, 0.08, SILVER, false, 70)
			b:shape("out", 0, -0.24, GEM, 0.09, GARNET, { size = 0.09, edge = SILVER })
			b:line("out", { -0.12, -0.6, -0.12, 0.6 }, 0.02, 0.072, SILVER)
			b:line("out", { 0.12, -0.6, 0.12, 0.6 }, 0.02, 0.072, SILVER)
		end,
	})

	Clothes.Feet_CrimsonBoots = {
		LowerLeg = function(b)
			b:wrap(-0.62, 0.32, 0.13, BLACK, { low = 0.12 })
			b:wrap(0.28, 0.34, 0.15, SILVER)
			b:shape("front", 0, 0.36, { -0.44, -0.18, -0.2, -0.04, 0, -0.26, 0.2, -0.04, 0.44, -0.18, 0.46, 0.08, 0.2, 0.1, 0, 0.36, -0.2, 0.1, -0.46, 0.08 }, 0.2, SOOT, { edge = SILVER, deep = 0.08 })
			badge(b, "front", 0, 0.34, 0.24, 0.18, SILVER, GARNET)
			badge(b, "front", 0, -0.2, 0.17, 0.18, SILVER, GARNET)
			for _, x in { -1, 1 } do
				curl(b, "front", x * 0.24, 0.08, 0.11, 0.145, SILVER, x == -1, 80)
				curl(b, "front", x * 0.24, -0.36, 0.1, 0.145, SILVER, x == 1, 200)
			end
			for _, face in { "out", "in" } do
				b:cord(face, { -0.3, 0.26, 0.1, 0.06, -0.16, -0.16, 0.16, -0.5 }, 0.035, 0.14, SILVER)
				b:shape(face, 0.0, -0.04, GEM, 0.15, GARNET, { size = 0.08, edge = SILVER })
			end
			b:strap(-0.4, 0.07, 0.15, INK)
		end,
		Foot = function(b)
			b:bootFoot({ sole = INK, upper = BLACK, toe = SILVER, heel = 0.1, thick = 0.12, trim = SILVER })
			b:shape("front", b.side * 0.04, 0.1, { -0.3, -0.12, 0.3, -0.12, 0.24, 0.1, 0, 0.2, -0.24, 0.1 }, 0.5, BLACK, { edge = SILVER })
			b:shape("front", b.side * 0.04, 0.08, GEM, 0.53, GARNET, { size = 0.08, edge = SILVER })
		end,
	}

	Clothes.Back_CountCape = {
		UpperTorso = function(b)
			-- The long cape in overlapping torn panels.
			for index = -3, 3 do
				local at = C(index * 0.3, 0.6, 0.72 + (3 - math.abs(index)) * 0.02) * A(0, math.pi, 0) * A(rad(13 + math.abs(index) * 1.5), 0, rad(-index * 6))
				rag(b.list, at, 4.0 - math.abs(index) * 0.22, 0.78, index + 5, 0.1)
			end
			for index = -2, 2 do
				local at = C(index * 0.4, 0.62, 0.86) * A(0, math.pi, 0) * A(rad(15), 0, rad(-index * 9))
				rag(b.list, at, 2.5 + math.abs(index) % 2 * 0.3, 0.5, index + 11, 0.12)
			end
			b:tube({ V(-0.94, 0.66, 0.6), V(-0.5, 0.68, 0.84), V(0, 0.64, 0.92), V(0.5, 0.68, 0.84), V(0.94, 0.66, 0.6) }, { 0.12, 0.14, 0.12 }, SILVER, { sides = 8 })
			for _, x in { -1, 1 } do
				badge(b, "back", x * 0.7, 0.62, 0.4, 0.17, SILVER, GARNET)
			end
			badge(b, "back", 0, 0.6, 0.52, 0.24, SILVER, GARNET)
		end,
	}
end

-- Cloud overalls ---------------------------------------------------------------------------------------------
do
	local CLOUD, DENIM, PALE, SEAM = hex("fbf8f4"), hex("6283b4"), hex("a9c1e4"), hex("41608d")
	local BLUE = { pattern = { "denim", 0.15 } }
	Clothes.Outfit_CloudBib = {
		UpperTorso = function(b)
			b:cover(0.08, CLOUD)
			b:folds(0.0, 0.6, 0.22, 0.032, 4)
			b:collar(CLOUD, { rise = 0.1, flare = 0.03, front = 0.02, lift = 0.08, low = 0.78 })
			-- The bib with its pocket and the straps.
			b:wrap(-0.82, -0.3, 0.12, DENIM, BLUE)
			b:shape("front", 0, -0.08, { -0.78, -0.3, 0.78, -0.3, 0.6, 0.0, 0.56, 0.36, -0.56, 0.36, -0.6, 0.0 }, 0.16, DENIM, { edge = SEAM, deep = 0.06 })
			b:shape("back", 0, -0.08, { -0.78, -0.3, 0.78, -0.3, 0.6, 0.0, 0.5, 0.36, -0.5, 0.36, -0.6, 0.0 }, 0.16, DENIM, { edge = SEAM, deep = 0.06 })
			b:pocket("front", 0, -0.02, 0.6, 0.38, 0.15, PALE, { stitch = SNOW, deep = 0.05 })
			b:shape("front", 0, 0.02, { -0.13, -0.04, -0.08, 0.05, 0, 0.09, 0.08, 0.05, 0.14, 0.05, 0.17, -0.02, 0.12, -0.07, -0.12, -0.07 }, 0.225, SNOW) -- a little cloud
			b:stitch("front", { -0.52, 0.23, 0.52, 0.23 }, 0.17, SNOW)
			for _, x in { -1, 1 } do
				b:line("front", { x * 0.46, 0.22, x * 0.52, 0.82 }, 0.17, 0.14, DENIM)
				b:line("back", { x * 0.36, 0.22, x * 0.54, 0.82 }, 0.17, 0.14, DENIM)
				b:box(0.17, 0.05, 1.16, C(x * 0.53, 0.86, 0), DENIM)
				b:stitch("front", { x * 0.4, 0.26, x * 0.46, 0.8 }, 0.15, SNOW)
				b:buckle("front", x * 0.46, 0.24, 0.24, 0.17, 0.18, STEEL)
				b:button("front", x * 0.46, 0.14, 0.1, 0.18, hex("d9a65c"))
				b:put("front", x * 0.8, -0.5, 0.05, 0.4, 0.14, SEAM)
			end
			b:put("back", 0, -0.1, 0.04, 0.6, 0.175, SEAM)
		end,
		LowerTorso = function(b)
			b:wrap(-0.04, 0.22, 0.15, DENIM, BLUE)
			b:wrap(0.03, 0.15, 0.165, SEAM)
			for _, x in { -0.62, 0.62 } do
				b:put("front", x, 0.09, 0.07, 0.18, 0.19, PALE)
				b:put("back", x, 0.09, 0.07, 0.18, 0.19, PALE)
			end
			b:button("front", 0, 0.09, 0.12, 0.185, hex("d9a65c"))
		end,
		UpperArm = function(b, side)
			b:cover(0.15, CLOUD, { belly = 0.07, round = 0.24 })
			b:folds(-0.5, 0.4, 0.2, 0.042, 3 + side)
		end,
		LowerArm = function(b, side)
			b:wrap(-0.32, 0.54, 0.19, CLOUD, { belly = 0.12, round = 0.28, rim = 0.12 })
			b:folds(-0.26, 0.46, 0.17, 0.05, 7 + side)
			b:ribs(-0.5, -0.3, 0.12, hex("ece6df"), 7)
		end,
	}

	Clothes.Legs_CloudShorts = {
		LowerTorso = function(b)
			b:cover(0.06, DENIM, BLUE)
			b:wrap(0.06, 0.2, 0.085, SEAM)
			b:put("front", 0, -0.09, 0.035, 0.22, 0.08, SEAM)
			b:stitch("front", { 0.06, 0.02, 0.06, -0.2 }, 0.08, SNOW)
			b:button("front", 0, 0.13, 0.11, 0.1, hex("d9a65c"))
		end,
		UpperLeg = function(b, side)
			b:wrap(0.0, 0.61, 0.1, DENIM, { low = 0.15, pattern = BLUE.pattern })
			b:folds(0.1, 0.56, 0.24, 0.028, 4 + side)
			b:wrap(-0.08, 0.08, 0.19, PALE)
			b:stitch("front", { -0.6, 0.05, 0.6, 0.05 }, 0.2, SNOW)
			b:stitch("out", { -0.6, 0.05, 0.6, 0.05 }, 0.2, SNOW)
			b:cord("front", { side * 0.08, 0.56, side * 0.26, 0.36, side * 0.54, 0.32 }, 0.035, 0.125, SEAM)
			b:stitch("front", { side * 0.1, 0.5, side * 0.27, 0.31, side * 0.54, 0.27 }, 0.125, SNOW)
			b:pocket("back", 0, 0.34, 0.6, 0.44, 0.12, PALE, { stitch = SNOW, deep = 0.04 })
			b:line("out", { 0, 0.08, 0, 0.6 }, 0.03, 0.13, SEAM)
		end,
	}

	Clothes.Feet_CloudSlouch = {
		LowerLeg = function(b, side)
			-- Thick socks pushed down in soft rolls.
			for index = 0, 3 do
				local lift = 0.13 + (index + side) % 2 * 0.03
				b:wrap(-0.46 + index * 0.2, -0.22 + index * 0.2, lift, CLOUD, { belly = 0.06, round = 0.3, rim = 0.1 })
			end
			b:ribs(0.32, 0.46, 0.11, hex("ece6df"), 7)
			b:wrap(-0.62, -0.42, 0.1, INK)
		end,
		Foot = function(b)
			b:shoe({ sole = SNOW, tread = hex("e6e2dc"), mid = hex("cfd9ea"), upper = hex("2b2b33"), toe = SNOW, heel = hex("2b2b33"), side = SNOW, tongue = hex("3a3a44"), lace = SNOW, tall = 0.46, thick = 0.2 })
			for _, name in { "out", "in" } do
				b:star(name, 0.12, 0.16, 0.14, 0, 0.2, SNOW, 5, 0.48, 0.04)
			end
		end,
	}
end

return { Clothes = Clothes }
