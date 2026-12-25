-- Clothes for the outfit shop, fourth shelf: star cargo, the cocoa pup, spiked headphones, the crane festival, the strawberry cap, the
-- nightshade duke and the ivory commander.
local Tailor, Basics, Shapes = require(script.Parent.Tailor), require(script.Parent.Shelf1), require(script.Parent.Shelf3)
local hex, V, C, A, rad = Color3.fromHex, Vector3.new, CFrame.new, CFrame.Angles, math.rad
local dark, light = Tailor.dark, Tailor.light
local sleeves, trousers, waistband = Basics.Sleeves, Basics.Trousers, Basics.Waistband
local SPARK, GEM, LEAF = Shapes.Spark, Shapes.Gem, Shapes.Leaf
local STEEL, INK, SNOW, GOLD = hex("dfe3ec"), hex("17171c"), hex("fdfcfb"), hex("d9b26a")

local Clothes = {}

-- A pointed metal badge: four long tips, small leaves between them and a stone in the middle.
local function badge(b, name, x, y, lift, size, metal, stone, turn)
	local at = b:at(name, x, y, lift, turn)
	Tailor.badge(b.list, at, size, metal, stone)
end
function Tailor.badge(list, at, size, metal, stone)
	local tips = {}
	for index = 0, 7 do
		local angle, reach = rad(index * 45), if index % 2 == 0 then (if index % 4 == 0 then 1 else 0.72) else 0.26
		table.insert(tips, math.sin(angle) * reach * size)
		table.insert(tips, math.cos(angle) * reach * size)
	end
	Tailor.special(list, "shape", at, metal, { points = tips, deep = 0.05, edge = light(metal, 0.45) })
	for _, turn in { 45, 135, 225, 315 } do
		Tailor.special(list, "shape", at * A(0, 0, rad(turn)) * C(0, size * 0.42, 0.01), metal, { points = { 0, size * 0.26, size * 0.1, 0, 0, -size * 0.2, -size * 0.1, 0 }, deep = 0.035, edge = light(metal, 0.3) })
	end
	Tailor.special(list, "shape", at * C(0, 0, -0.03), stone, { points = { 0, size * 0.24, size * 0.16, 0, 0, -size * 0.24, -size * 0.16, 0 }, deep = 0.05, edge = light(stone, 0.4) })
end
-- A curl of metal wire on a side. flip mirrors it.
local function curl(b, name, x, y, size, lift, metal, flip, turn)
	local way, points = if flip then -1 else 1, {}
	for step = 0, 12 do
		local t = step / 12
		local angle, reach = t * math.pi * 1.9 + rad(turn or 0), size * (1 - t * 0.72)
		table.insert(points, x + way * math.cos(angle) * reach)
		table.insert(points, y + math.sin(angle) * reach)
	end
	b:cord(name, points, { 0.045, 0.02 }, lift, metal, { sides = 5, steps = 2 })
end

-- Star cargo -------------------------------------------------------------------------------------------------
do
	local PINK, SHADE = hex("eebfe9"), hex("d79fd6")
	Clothes.Legs_StarCargo = trousers(PINK, {
		thigh = 0.11, calf = 0.24, bottom = -0.5, seam = SHADE, waist = light(PINK, 0.2), cloth = { belly = 0.04 }, bunch = 0.15, force = 0.05,
		hips = function(b)
			b:button("front", 0, 0.12, 0.12, 0.11, INK)
			b:button("front", 0.16, 0.12, 0.08, 0.1, INK)
			b:stitch("front", { 0.08, 0.02, 0.08, -0.2 }, 0.07, SHADE)
			b:cord("front", { -0.06, 0.1, -0.1, -0.06, -0.08, -0.2 }, 0.035, 0.12, INK)
			b:cord("front", { 0.04, 0.1, 0.1, -0.02, 0.06, -0.18 }, 0.035, 0.12, INK)
			b:put("back", 0, 0.1, 0.4, 0.12, 0.1, INK)
			b:star("back", 0, 0.1, 0.12, 0, 0.1, PINK, 5, 0.45, 0.03)
		end,
		upper = function(b, side)
			for index = 0, 1 do
				b:pocket("out", 0, 0.24 - index * 0.56, 0.66, 0.46, 0.17, light(PINK, 0.12), { flap = true, stitch = SHADE, button = INK, deep = 0.1 })
			end
			b:star("front", side * 0.18, if side == 1 then -0.24 else 0.12, 0.19, side * 14, 0.42, INK, 5, 0.46, 0.04)
			b:star("front", side * 0.18, if side == 1 then -0.24 else 0.12, 0.215, side * 14, 0.17, PINK, 5, 0.46, 0.04)
			b:line("front", { side * 0.06, 0.6, side * 0.02, 0.24 }, 0.025, 0.16, SHADE)
			b:cord("front", { side * 0.1, 0.58, side * 0.26, 0.38, side * 0.52, 0.3 }, 0.03, 0.17, SHADE)
			b:pocket("back", 0, 0.24, 0.6, 0.5, 0.15, light(PINK, 0.12), { stitch = SHADE, deep = 0.03 })
			b:star("back", 0, 0.2, 0.2, 0, 0.26, INK, 5, 0.46, 0.03)
		end,
		lower = function(b, side)
			if side == 1 then
				b:star("front", 0.04, 0.24, 0.3, -12, 0.5, INK, 5, 0.46, 0.04)
				b:star("front", 0.04, 0.24, 0.325, -12, 0.2, PINK, 5, 0.46, 0.04)
				b:star("out", 0.1, 0.0, 0.3, 10, 0.3, INK, 5, 0.46, 0.04)
			else
				-- Three small stars and lightning down the leg.
				for index = 0, 2 do
					b:star("front", -0.22 + index * 0.16, 0.36 - index * 0.24, 0.3, index * 16, 0.2, INK, 5, 0.46, 0.04)
				end
				b:shape("out", 0, 0.1, { 0.06, 0.4, -0.2, -0.04, -0.03, -0.02, -0.1, -0.42, 0.2, 0.08, 0.03, 0.06, 0.16, 0.4 }, 0.31, INK, { edge = hex("4b3a55") })
			end
			b:wrap(-0.62, -0.48, 0.14, SHADE)
		end,
	})
end

-- The cocoa pup ----------------------------------------------------------------------------------------------
do
	local COCOA, BARK, CREAM, BONE = hex("5b4038"), hex("3f2b26"), hex("f2dcc6"), hex("fbf6ec")
	Clothes.Outfit_CocoaPup = sleeves({
		UpperTorso = function(b)
			-- A thin strap top, and a hoodie that slides off one shoulder.
			b:wrap(-0.82, 0.42, 0.05, CREAM)
			b:put("front", -0.44, 0.6, 0.07, 0.4, 0.045, CREAM)
			b:put("front", 0.44, 0.6, 0.07, 0.4, 0.045, CREAM)
			b:put("back", -0.44, 0.6, 0.07, 0.4, 0.045, CREAM)
			b:put("back", 0.44, 0.6, 0.07, 0.4, 0.045, CREAM)
			b:wrap(-0.82, 0.26, 0.12, COCOA)
			b:folds(-0.76, 0.16, 0.24, 0.036, 5)
			-- The wide fold of the hood around the arms.
			b:tube({ V(0.3, 0.26, -0.68), V(0.9, 0.36, -0.52), V(1.12, 0.44, 0), V(0.86, 0.4, 0.56), V(0, 0.3, 0.76), V(-0.86, 0.26, 0.56), V(-1.12, 0.22, 0), V(-0.9, 0.2, -0.52), V(-0.3, 0.2, -0.68), V(0.3, 0.26, -0.68) }, { 0.3, 0.34, 0.36, 0.42, 0.5, 0.44, 0.36, 0.34, 0.3 }, COCOA, { sides = 12, steps = 6, flat = 1.2 })
			b:tube({ V(0.3, 0.36, -0.74), V(0.86, 0.5, -0.54), V(1.06, 0.6, 0), V(0.82, 0.58, 0.54), V(0, 0.5, 0.74), V(-0.82, 0.44, 0.54), V(-1.06, 0.38, 0), V(-0.86, 0.34, -0.54), V(-0.3, 0.3, -0.74), V(0.3, 0.36, -0.74) }, { 0.07, 0.07 }, BARK, { sides = 7, steps = 5 })
			table.insert(b.list, { size = V(1.5, 0.95, 0.6), at = C(0, 0.02, 0.62) * A(rad(-10), 0, 0), color = COCOA, shape = "Ball" })
			b:tube({ V(0, 0.46, 0.94), V(0, 0.1, 0.94), V(0, -0.2, 0.86), V(0, -0.42, 0.68) }, { 0.03, 0.03 }, BARK, { sides = 5 })
			b:cords(0.2, 0.12, 0.44, 0.16, BARK, CREAM)
			b:cord("front", { -0.62, 0.1, -0.56, -0.4, -0.64, -0.8 }, 0.03, 0.13, BARK)
			b:cord("front", { 0.62, 0.1, 0.56, -0.4, 0.64, -0.8 }, 0.03, 0.13, BARK)
			b:put("front", 0, -0.5, 1.0, 0.4, 0.17, light(COCOA, 0.08), 0, nil, 0.08)
			b:stitch("front", { -0.46, -0.34, 0.46, -0.34 }, 0.18, CREAM)
			b:paw("front", 0, -0.54, 0.18, 0, 0.24, CREAM)
			b:line("back", { 0, -0.1, 0, -0.8 }, 0.03, 0.13, BARK)
		end,
		LowerTorso = waistband(COCOA, BARK, 0.17),
	}, COCOA, BARK, 0.14, function(b, _, isLower)
		if isLower then
			b:paw("out", 0, 0.12, 0.24, 14, 0.3, CREAM)
		end
	end, { belly = 0.05 })
	-- The sleeves start below the shoulders.
	Clothes.Outfit_CocoaPup.UpperArm = function(b, side)
		b:wrap(-0.61, 0.16, 0.16, COCOA, { belly = 0.05, rim = 0.08 })
		b:folds(-0.56, 0.1, 0.2, 0.04, 3 + side)
		b:put("out", 0, 0.05, 0.4, 0.04, 0.23, BARK, 8)
	end

	Clothes.Neck_BoneCollar = { Head = function(b)
		local round = {}
		for index = 0, 16 do
			local angle = index / 16 * math.pi * 2
			table.insert(round, V(math.sin(angle) * 0.62, 0.02, -math.cos(angle) * 0.62))
		end
		b:tube(round, { 0.17, 0.17 }, BARK, { sides = 8, steps = 2, flat = 1.2 })
		for index = 0, 9 do
			local turn = A(0, rad(18 + index * 36), 0)
			Tailor.plate(b.list, 0.075, 0.03, turn * C(0, 0.02, -0.71), STEEL, { shine = 0.4 })
		end
		b:box(0.22, 0.2, 0.05, C(0.3, 0.02, -0.63) * A(0, rad(-26), 0), STEEL)
		b:box(0.13, 0.11, 0.06, C(0.3, 0.02, -0.64) * A(0, rad(-26), 0), BARK)
		-- The bone on a ring.
		b:tube({ V(0, -0.02, -0.74), V(0.05, -0.08, -0.76), V(0, -0.14, -0.76), V(-0.05, -0.08, -0.76), V(0, -0.02, -0.74) }, { 0.028, 0.028 }, STEEL, { sides = 6, steps = 4 })
		local at = C(0, -0.22, -0.77) * A(0, 0, rad(-10))
		b:box(0.26, 0.1, 0.09, at, BONE)
		for _, x in { -1, 1 } do
			for _, y in { -1, 1 } do
				Tailor.ball(b.list, 0.13, at * C(x * 0.15, y * 0.05, 0), BONE)
			end
		end
		Tailor.heart(b.list, at * C(0, 0, -0.05), 0.07, COCOA, 0.03)
	end }
end

-- Spiked cat headphones --------------------------------------------------------------------------------------
do
	local BLACK, PINK, ROSE = hex("1b191e"), hex("f7a8c4"), hex("f07fa8")
	Clothes.Head_SpikeCat = { Head = function(b)
		local list = b.list
		local function arch(radius, z, degrees)
			local line = {}
			for index = 0, 12 do
				local angle = rad(-degrees + index * degrees / 6)
				table.insert(line, V(math.sin(angle) * radius, 0.06 + math.cos(angle) * radius, z))
			end
			return line
		end
		local function spike(at, long)
			b:tube({ at.Position, (at * C(0, long * 0.5, 0)).Position, (at * C(0, long, 0)).Position }, { 0.075, 0.05, 0.008 }, STEEL, { sides = 6, steps = 1, tip = "cut" })
		end
		b:tube(arch(0.84, 0, 80), { 0.2, 0.2 }, BLACK, { sides = 10, steps = 2, flat = 1.4 })
		b:tube(arch(0.77, 0, 78), { 0.14, 0.14 }, PINK, { sides = 8, steps = 2 })
		for index = -6, 6 do
			local turn = C(0, 0.06, 0) * A(0, 0, rad(-index * 11.5))
			for _, z in { -1, 1 } do
				Tailor.ball(list, 0.06, turn * C(0, 0.85, z * 0.13), if index % 2 == 0 then PINK else ROSE)
			end
			if math.abs(index) < 3 or math.abs(index) == 6 then
				spike(turn * C(0, 0.92, 0), 0.17)
			end
		end
		for _, x in { -1, 1 } do
			-- The ears, with spikes along their edge.
			local ear = C(x * 0.52, 0.72, 0.02) * A(0, rad(-x * 6), rad(-x * 24))
			Tailor.special(list, "shape", ear, BLACK, { points = { -0.3, 0, 0.3, 0, 0.2, 0.4, 0, 0.72, -0.2, 0.4 }, deep = 0.2, bevel = 0.05, back = true })
			for _, z in { -1, 1 } do
				Tailor.special(list, "shape", ear * C(0, 0.05, z * 0.1) * A(0, if z == 1 then math.pi else 0, 0), PINK, { points = { -0.2, 0.02, 0.2, 0.02, 0.13, 0.32, 0, 0.52, -0.13, 0.32 }, deep = 0.03 })
				Tailor.heart(list, ear * C(0, 0.24, z * 0.125) * A(0, if z == 1 then math.pi else 0, 0), 0.17, ROSE, 0.03)
			end
			for _, edge in { -1, 1 } do
				for index = 0, 2 do
					local t = 0.18 + index * 0.28
					spike(ear * C(edge * (0.3 - t * 0.27), t * 0.86, 0) * A(0, 0, rad(-edge * 66)), 0.12)
				end
			end
			-- The cups: a cushion, a studded ring and a heart.
			local cup = C(x * 0.7, -0.04, 0) * A(0, rad(-x * 90), 0)
			Tailor.plate(list, 0.86, 0.2, cup * C(0, 0, 0.0), BLACK)
			Tailor.plate(list, 0.92, 0.09, cup * C(0, 0, -0.12), PINK)
			Tailor.plate(list, 0.78, 0.1, cup * C(0, 0, -0.17), BLACK)
			Tailor.heart(list, cup * C(0, -0.03, -0.235), 0.4, PINK, 0.05)
			for index = 0, 9 do
				local turn = cup * A(0, 0, rad(index * 36))
				Tailor.ball(list, 0.055, turn * C(0, 0.44, 0.02), ROSE)
				spike(turn * C(0, 0.32, -0.21) * A(rad(-90), 0, 0), 0.1)
			end
			b:box(0.16, 0.34, 0.1, cup * C(0, 0.5, -0.04), STEEL)
			Tailor.bow(list, cup * C(0, 0.42, -0.24), 0.52, PINK, ROSE, 0.7)
			-- Chains: a heart on one side, a small bar on the other.
			local links = {}
			for index = 0, 4 do
				table.insert(links, (cup * C(0, -0.46 - index * 0.1, -0.12)).Position)
			end
			Tailor.chain(list, links, 0.07, STEEL)
			if x == 1 then
				Tailor.heart(list, cup * C(0, -0.98, -0.12), 0.24, STEEL, 0.05)
				Tailor.heart(list, cup * C(0, -0.975, -0.15), 0.13, BLACK, 0.03)
			else
				b:box(0.34, 0.05, 0.05, cup * C(0, -0.92, -0.12), STEEL)
				for index = -1, 1 do
					b:box(0.04, 0.12, 0.04, cup * C(index * 0.12, -0.95, -0.12), STEEL)
				end
			end
			for _, side in { -1, 1 } do
				local short = { (cup * C(side * 0.16, 0.26, -0.27)).Position, (cup * C(side * 0.17, 0.08, -0.28)).Position }
				b:tube(short, { 0.025, 0.025 }, STEEL, { sides = 5 })
				Tailor.ball(list, 0.08, C(short[2]), ROSE)
			end
		end
	end }
end

-- The strawberry cap -----------------------------------------------------------------------------------------
do
	local PINK, ROSE, WOOL, LACE, BERRY, LEAFY = hex("ef9aa0"), hex("d97c86"), hex("fbf9f8"), hex("fbf3e2"), hex("e2354a"), hex("4b9a43")
	Clothes.Head_StrawberryCap = { Head = function(b)
		local list = b.list
		Tailor.cap(list, C(0, 0.12, 0.06), 1.66, 0.92, PINK, { band = 0.12, line = ROSE, power = 2.5 })
		Tailor.disc(list, 1.5, 0.12, C(0, 0.12, 0.04), ROSE)
		Tailor.disc(list, 0.24, 0.09, C(0, 1.05, 0.06), PINK)
		Tailor.ball(list, 0.21, C(0, 1.11, 0.06), ROSE)
		Tailor.brim(list, C(0, 0.18, 0.02), 1.44, 0.6, PINK, { edge = ROSE, line = ROSE, droop = 0.16 })
		-- Two rows of lace over the brim, with bows and a candy.
		local line = {}
		for index = 0, 10 do
			local angle = rad(-78 + index * 15.6)
			table.insert(line, V(math.sin(angle) * 0.83, 0.32 - math.abs(math.sin(angle)) ^ 3 * 0.06, 0.05 - math.cos(angle) * 0.83))
		end
		b:special("ruffle", C(), LACE, { points = line, up = V(0, 0, -1), round = true, side = -1, lean = 1.1, wide = 0.3, step = 0.2, deep = 0.06, trim = hex("e9dcc0") })
		b:special("ruffle", C(0, 0.05, 0), LACE, { points = line, up = V(0, 0, -1), round = true, side = 1, lean = 0.35, wide = 0.13, step = 0.17, deep = 0.04, trim = hex("e9dcc0") })
		b:tube(line, { 0.05, 0.05 }, PINK, { sides = 6, steps = 2 })
		for _, angle in { -42, 0 } do
			Tailor.bow(list, A(0, rad(-angle), 0) * C(0, 0.33, -0.86), 0.34, PINK, ROSE, 0.6)
		end
		local candy = A(0, rad(-26), 0) * C(0, 0.3, -0.92) * A(0, 0, rad(-24))
		Tailor.ball(list, 0.2, candy, hex("f6a9c6"))
		for _, x in { -1, 1 } do
			Tailor.special(list, "shape", candy * C(x * 0.17, 0, 0), hex("f6c3d6"), { points = { 0, 0, x * 0.12, 0.1, x * 0.09, 0, x * 0.12, -0.1 }, deep = 0.05, back = true })
		end
		-- The strawberry, at the wearer's left.
		local berry = C(-0.66, 0.6, -0.6) * A(rad(14), rad(42), rad(10))
		Tailor.special(list, "shape", berry, BERRY, { points = { -0.24, 0.12, -0.14, 0.22, 0.14, 0.22, 0.24, 0.12, 0.2, -0.08, 0.08, -0.26, 0, -0.31, -0.08, -0.26, -0.2, -0.08 }, deep = 0.2, bevel = 0.08, back = true, edge = light(BERRY, 0.22) })
		for index, seed in { { -0.1, 0.08 }, { 0.1, 0.08 }, { 0, -0.02 }, { -0.12, -0.08 }, { 0.12, -0.08 }, { 0, -0.17 } } do
			Tailor.special(list, "shape", berry * C(seed[1], seed[2], -0.11), hex("ffe9b0"), { points = { 0, 0.035, 0.02, 0, 0, -0.03, -0.02, 0 }, deep = 0.03 })
		end
		for index = -2, 2 do
			Tailor.special(list, "shape", berry * C(index * 0.07, 0.2, -0.08) * A(0, 0, rad(180 - index * 34)), LEAFY, { points = { -0.05, 0, 0.05, 0, 0.06, 0.1, 0, 0.2, -0.06, 0.1 }, deep = 0.06, back = true })
		end
		b:tube({ (berry * C(0, 0.2, 0)).Position, (berry * C(0.04, 0.34, 0)).Position }, { 0.06, 0.05 }, LEAFY, { sides = 6 })
		-- The bunny ears that hang down.
		for _, x in { -1, 1 } do
			b:tube({ V(x * 0.6, 0.78, 0.16), V(x * 0.9, 0.62, 0.14), V(x * 1.04, 0.16, 0.1), V(x * 1.1, -0.42, 0.06), V(x * 1.08, -0.86, 0.04) }, { 0.16, 0.36, 0.46, 0.56, 0.36 }, WOOL, { sides = 14, flat = 0.5, steps = 7 })
			b:tube({ V(x * 0.97, 0.38, -0.02), V(x * 1.04, 0.1, -0.06), V(x * 1.09, -0.42, -0.12), V(x * 1.07, -0.76, -0.08) }, { 0.1, 0.26, 0.36, 0.12 }, PINK, { sides = 10, flat = 0.24, steps = 6 })
		end
	end }
end

-- The crane festival -----------------------------------------------------------------------------------------
do
	local PEARL, ROYAL, SKY, NAVY = hex("f6f6fb"), hex("3557bd"), hex("b4d3f7"), hex("26376f")
	-- A crane that flies up, drawn with its wings open.
	local function crane(list, at, size, flip)
		local way = if flip then -1 else 1
		local function part(points, color, off)
			local result = {}
			for index = 1, #points, 2 do
				table.insert(result, points[index] * size * way)
				table.insert(result, points[index + 1] * size)
			end
			Tailor.special(list, "shape", at * C(0, 0, -(off or 0)), color, { points = result, deep = 0.035, back = true, edge = GOLD })
		end
		part({ -0.1, -0.12, 0.12, -0.04, 0.2, 0.12, 0.02, 0.1, -0.16, 0.0 }, SNOW, 0.01)
		part({ 0.0, 0.06, 0.12, 0.08, 0.02, 0.56, -0.12, 0.72, -0.12, 0.56, -0.24, 0.6, -0.18, 0.42, -0.28, 0.38, -0.1, 0.24 }, SNOW)
		part({ -0.06, -0.06, 0.08, -0.08, 0.36, -0.2, 0.62, -0.18, 0.5, -0.28, 0.56, -0.36, 0.38, -0.34, 0.34, -0.42, 0.14, -0.28 }, SNOW, 0.004)
		part({ 0.14, 0.08, 0.2, 0.1, 0.3, 0.34, 0.42, 0.46, 0.36, 0.48, 0.24, 0.38 }, SNOW, 0.006)
		part({ 0.36, 0.44, 0.42, 0.43, 0.62, 0.52, 0.42, 0.5 }, GOLD, 0.012)
		part({ 0.33, 0.47, 0.41, 0.49, 0.36, 0.53 }, hex("d2455a"), 0.016)
		part({ -0.14, -0.02, -0.1, -0.1, -0.4, -0.3, -0.36, -0.2, -0.46, -0.18 }, NAVY)
	end
	local function plum(b, at, size, color)
		Tailor.blossom(b.list, at, size, color or ROYAL, GOLD)
	end
	Clothes.Outfit_CraneFestival = {
		UpperTorso = function(b)
			-- The wrapped top on straps that meet at the neck.
			b:wrap(-0.5, 0.2, 0.06, PEARL)
			for _, x in { -1, 1 } do
				b:shape("front", x * 0.42, 0.24, { -0.46, -0.34, 0.5, -0.34, 0.52, 0.0, 0.2, 0.3, -0.06, 0.28 }, if x == 1 then 0.12 else 0.09, PEARL, { flip = x == -1, edge = GOLD, deep = 0.07, bevel = 0.02 })
				b:line("front", { x * 0.36, 0.5, x * 0.24, 0.82 }, 0.13, 0.08, ROYAL)
				b:line("front", { x * 0.3, 0.5, x * 0.18, 0.82 }, 0.025, 0.095, GOLD)
				b:cord("front", { x * 0.5, 0.3, x * 0.44, 0.05, x * 0.5, -0.12 }, 0.02, 0.13, hex("ccd3ea"))
				b:line("back", { x * 0.5, 0.2, x * 0.2, 0.82 }, 0.1, 0.06, ROYAL)
			end
			-- The wide sash with cords and a gold crane knot.
			b:wrap(-0.82, -0.24, 0.12, ROYAL)
			b:wrap(-0.3, -0.24, 0.14, GOLD)
			b:wrap(-0.82, -0.76, 0.14, GOLD)
			b:wrap(-0.58, -0.48, 0.15, NAVY)
			b:wrap(-0.55, -0.51, 0.165, GOLD)
			for index = -4, 4 do
				Tailor.special(b.list, "shape", b:at("front", index * 0.23, -0.67, 0.14), SKY, { points = { 0, 0.05, 0.05, 0, 0, -0.05, -0.05, 0 }, deep = 0.03 })
			end
			for _, x in { -1, 1 } do
				b:shape("front", x * 0.2, -0.46, { 0, 0, 0.24, 0.16, 0.32, 0.06, 0.24, -0.02, 0.3, -0.1, 0.16, -0.12 }, 0.22, GOLD, { flip = x == -1, edge = light(GOLD, 0.5) })
			end
			b:shape("front", 0, -0.48, GEM, 0.26, ROYAL, { size = 0.14, edge = GOLD, deep = 0.07 })
			Tailor.bow(b.list, b:at("back", 0, -0.36, 0.26), 1.35, ROYAL, GOLD, 0.8)
			Tailor.bow(b.list, b:at("back", 0, -0.36, 0.42), 0.7, SKY, ROYAL, 0.6)
			-- The band around the neck.
			b:collar(ROYAL, { rise = 0.18, flare = 0.0, front = 0.02, lift = 0.02, low = 0.82, trim = GOLD })
			b:shape("front", 0, 0.8, GEM, 0.14, SKY, { size = 0.1, edge = GOLD, deep = 0.06 })
		end,
		LowerTorso = function(b)
			b:wrap(0.06, 0.21, 0.15, NAVY)
			b:wrap(0.17, 0.215, 0.165, GOLD)
			for _, x in { -1, 1 } do -- tassels
				b:cord("front", { x * 0.16, 0.16, x * 0.24, 0.0, x * 0.22, -0.16 }, 0.035, 0.3, GOLD)
				Tailor.ball(b.list, 0.1, b:at("front", x * 0.22, -0.2, 0.32), GOLD)
				b:tube({ b:at("front", x * 0.22, -0.24, 0.32).Position, b:at("front", x * 0.22, -0.5, 0.34).Position }, { 0.1, 0.16 }, ROYAL, { sides = 9, tip = "cut" })
				b:put("front", x * 0.22, -0.3, 0.13, 0.03, 0.4, GOLD, 0, nil, 0.14)
			end
		end,
		UpperArm = function(b, side)
			-- Wide sleeves that hang from a gold band below the shoulder.
			b:wrap(0.12, 0.3, 0.08, ROYAL)
			b:wrap(0.27, 0.32, 0.1, GOLD)
			b:wrap(0.1, 0.15, 0.1, GOLD)
			b:drape(-0.98, 0.14, 0.09, PEARL, { flare = 0.44, waves = 10, deep = 0.05, start = 0.05, lining = SKY, below = hex("dbe8fb"), points = 0.16, spikes = 2, bands = { { 0, 0.05, GOLD }, { 0.08, 0.035, ROYAL } } })
			for _, spot in { { "out", -0.24, 0.3 }, { "out", 0.22, 0.5 }, { "out", -0.1, 0.74 }, { "front", 0.1, 0.4 }, { "front", -0.18, 0.7 }, { "back", 0, 0.5 } } do
				plum(b, b:onDrape(spot[1], spot[2], spot[3], -0.98, 0.14, 0.09, 0.44, 0.07), 0.24)
			end
			b:cord("out", { -0.4, -0.3, -0.24, -0.14, 0.0, -0.18, 0.2, -0.36 }, 0.03, 0.36, NAVY)
		end,
		LowerArm = function(b, side)
			b:wrap(-0.54, 0.1, 0.05, ROYAL)
			b:wrap(0.06, 0.12, 0.07, GOLD)
			b:wrap(-0.36, -0.3, 0.07, GOLD)
			b:shape("out", 0, -0.12, { 0, 0.26, 0.3, 0.1, 0.24, -0.18, 0, -0.3, -0.24, -0.18, -0.3, 0.1 }, 0.12, PEARL, { edge = GOLD })
			plum(b, b:at("out", 0, -0.12, 0.15), 0.3)
		end,
		Hand = function(b)
			b:wrap(-0.02, 0.17, 0.045, ROYAL)
			b:wrap(-0.03, 0.01, 0.06, GOLD)
		end,
	}

	Clothes.Legs_CranePanels = {
		LowerTorso = function(b)
			b:cover(0.04, NAVY)
			b:drape(-0.92, 0.05, 0.08, PEARL, { flare = 0.42, curve = 1.6, waves = 24, deep = 0.04, start = 0.1, lining = SKY, bands = { { 0, 0.03, SKY } } })
			b:drape(-0.78, 0.2, 0.09, ROYAL, { flare = 0.42, waves = 16, pleats = true, deep = 0.045, start = 0.1, lining = NAVY, bands = { { 0.0, 0.035, GOLD }, { 0.09, 0.05, PEARL } } })
			-- Long panels at both sides, from blue to sky with cranes over the waves.
			for _, side in { -1, 1 } do
				local face = if side == 1 then "right" else "left"
				local top = b:at(face, 0, 0.12, 0.2) * A(rad(20), 0, 0)
				local function cloth(points, color, off, edge)
					Tailor.special(b.list, "shape", top * C(0, 0, -(off or 0)), color, { points = points, deep = 0.045, back = true, edge = edge or GOLD })
				end
				cloth({ -0.42, 0, 0.42, 0, 0.6, -0.8, 0.86, -1.9, 0.6, -2.12, 0.1, -2.02, -0.3, -2.14, -0.74, -1.94, -0.58, -0.8 }, ROYAL)
				cloth({ -0.62, -1.2, 0.68, -1.2, 0.82, -1.86, 0.58, -2.06, 0.1, -1.96, -0.3, -2.08, -0.7, -1.9 }, hex("7ea6ec"), 0.03, hex("7ea6ec"))
				local wave = { -0.68, -1.86, -0.3, -2.05, 0.1, -1.94, 0.58, -2.03, 0.8, -1.84 }
				for index = 0, 15 do
					table.insert(wave, 0.78 - index / 15 * 1.44)
					table.insert(wave, -1.62 + math.abs(math.sin(index * 0.84)) * 0.13)
				end
				cloth(wave, PEARL, 0.055, SKY)
				for index = 0, 3 do
					local ring = {}
					for step = 0, 6 do
						table.insert(ring, (top * C(-0.5 + index * 0.36 + math.cos(step / 6 * math.pi) * 0.13, -1.8 + math.sin(step / 6 * math.pi) * 0.12, -0.09)).Position)
					end
					b:tube(ring, { 0.025, 0.025 }, ROYAL, { sides = 5, steps = 2 })
				end
				crane(b.list, top * C(-0.12, -1.24, -0.09), 0.72, side == -1)
				crane(b.list, top * C(0.24, -0.62, -0.09), 0.42, side == 1)
				for index, spot in { { -0.26, -0.3 }, { 0.2, -0.22 }, { -0.34, -0.72 }, { 0.46, -1.08 }, { 0.02, -0.46 } } do
					plum(b, top * C(spot[1], spot[2], -0.06), 0.2 + index % 2 * 0.06, PEARL)
				end
				Tailor.blossom(b.list, b:at("front", side * 0.86, 0.08, 0.2), 0.3, PEARL, GOLD)
			end
			b:wrap(0.1, 0.2, 0.12, GOLD)
		end,
	}

	Clothes.Feet_CraneSteps = {
		UpperLeg = function(b, side)
			b:wrap(-0.61, -0.08, 0.045, PEARL)
			b:wrap(-0.2, -0.06, 0.06, ROYAL)
			b:frills(-0.08, 0.05, 0.13, ROYAL, { trim = SKY, step = 0.14, lean = 0.4 })
			b:wrap(-0.23, -0.19, 0.07, GOLD)
			b:line("front", { side * 0.2, -0.06, side * 0.24, 0.6 }, 0.07, 0.03, ROYAL)
			b:shape("front", side * 0.21, -0.02, GEM, 0.1, GOLD, { size = 0.09 })
		end,
		LowerLeg = function(b)
			b:wrap(-0.61, 0.61, 0.07, PEARL)
			b:shape("front", 0, 0.36, { -0.42, 0.12, 0, 0.24, 0.42, 0.12, 0.3, -0.12, 0, -0.32, -0.3, -0.12 }, 0.13, ROYAL, { edge = GOLD })
			b:shape("front", 0, 0.36, GEM, 0.155, SKY, { size = 0.1, edge = GOLD })
			b:wrap(0.42, 0.47, 0.09, GOLD)
			b:wrap(-0.62, -0.3, 0.1, ROYAL)
			b:wrap(-0.34, -0.28, 0.12, GOLD)
			b:shape("front", 0, -0.2, { -0.24, -0.12, 0.24, -0.12, 0.3, 0.06, 0, 0.24, -0.3, 0.06 }, 0.14, PEARL, { edge = GOLD })
			for _, face in { "out", "in" } do
				plum(b, b:at(face, 0, 0.02, 0.09), 0.24)
			end
		end,
		Foot = function(b)
			b:bootFoot({ sole = GOLD, upper = ROYAL, toe = PEARL, heel = 0.16, thick = 0.12, trim = GOLD })
			plum(b, C(b.side * 0.04, 0.3, -0.84) * A(rad(66), 0, 0), 0.34, PEARL)
		end,
	}
end

-- The nightshade duke ----------------------------------------------------------------------------------------
do
	local COAL, SOOT, WINE, VIOLET, SILVER = hex("35313c"), hex("25222b"), hex("8a2f45"), hex("6a4bc4"), hex("c3c4d0")
	Clothes.Outfit_NightshadeDuke = {
		UpperTorso = function(b)
			-- The waistcoat, the shirt and the violet tie.
			b:cover(0.06, SOOT)
			b:shape("front", 0, 0.5, { -0.3, 0.32, 0.3, 0.32, 0.18, 0.0, 0, -0.32, -0.18, 0.0 }, 0.085, hex("4a4552"), { deep = 0.03 })
			b:shape("front", 0, 0.42, { -0.08, 0.3, 0.08, 0.3, 0.13, 0.06, 0, -0.34, -0.13, 0.06 }, 0.13, VIOLET, { deep = 0.06 })
			b:shape("front", 0, 0.68, GEM, 0.17, light(VIOLET, 0.3), { size = 0.1, edge = SILVER, deep = 0.06 })
			for index = 0, 2 do
				b:button("front", 0, -0.04 - index * 0.2, 0.08, 0.075, SILVER)
			end
			-- The long coat, open in front, with wine edges.
			b:wrap(-0.82, 0.82, 0.13, COAL, { gap = 0.84, lining = VIOLET })
			b:folds(-0.7, 0.3, 0.4, 0.022, 4)
			for _, x in { -1, 1 } do
				b:shape("front", x * 0.52, 0.1, { -0.12, 0.72, 0.36, 0.72, 0.26, 0.24, 0.36, 0.14, 0.1, -0.3, -0.1, -0.92, -0.16, -0.92 }, 0.18, SOOT, { flip = x == -1, edge = WINE })
				b:cord("front", { x * 0.78, 0.7, x * 0.7, 0.3, x * 0.6, -0.1 }, 0.025, 0.2, SILVER)
				badge(b, "front", x * 0.72, 0.42, 0.21, 0.2, SILVER, WINE)
				curl(b, "front", x * 0.78, 0.02, 0.12, 0.16, SILVER, x == -1, 90)
				curl(b, "front", x * 0.78, -0.3, 0.1, 0.16, SILVER, x == 1, 200)
				b:cord("back", { x * 0.9, 0.6, x * 0.6, 0.1, x * 0.52, -0.8 }, 0.03, 0.14, WINE)
			end
			-- Three belts that cross.
			for index, turn in { -7, 6, 0 } do
				b:put("front", 0, -0.36 - index * 0.13, 1.9, 0.085, 0.2 + index * 0.02, INK, turn)
				b:buckle("front", -0.3 + index * 0.22, -0.36 - index * 0.13, 0.17, 0.14, 0.225 + index * 0.02, SILVER, turn)
				for hole = 1, 4 do
					b:button("front", 0.2 + hole * 0.15 + index * 0.05, -0.36 - index * 0.13 + math.sin(rad(turn)) * (0.2 + hole * 0.15), 0.035, 0.205 + index * 0.02, SILVER)
				end
			end
			badge(b, "back", 0, 0.46, 0.16, 0.24, SILVER, WINE)
			badge(b, "back", 0, -0.5, 0.19, 0.3, SILVER, VIOLET)
			for _, x in { -1, 1 } do
				b:line("back", { x * 0.26, -0.5, x * 0.98, -0.44 }, 0.09, 0.16, INK)
				b:line("back", { x * 0.26, -0.5, x * 0.98, -0.44 }, 0.02, 0.175, SILVER)
				curl(b, "back", x * 0.5, -0.24, 0.13, 0.16, SILVER, x == 1, 180)
			end
			b:collar(SOOT, { rise = 0.24, drop = 0.16, point = 0.1, wide = 0.3, front = 0.34, lift = 0.13, trim = WINE })
		end,
		LowerTorso = function(b)
			b:wrap(-0.02, 0.22, 0.15, COAL, { gap = 0.8, lining = VIOLET })
			b:put("front", 0, 0.12, 0.9, 0.12, 0.13, SOOT)
			-- The skirt of the coat: long, open in front, with silver along the hem.
			b:drape(-1.95, 0.1, 0.13, COAL, { flare = 0.62, waves = 11, deep = 0.08, start = 0.04, gap = 0.9, curve = 0.85, lining = VIOLET, points = 0.12, spikes = 11, bands = { { 0.0, 0.05, WINE }, { 0.09, 0.03, SILVER }, { 0.3, 0.018, SILVER } } })
			local function onCoat(face, x, share, more)
				return b:at(face, x, 0.1 - 2.05 * share, 0.13 + 0.62 * share ^ 0.85 + (more or 0.1)) * A(rad(18), 0, 0)
			end
			Tailor.special(b.list, "shape", onCoat("back", 0, 0.3, 0.06), VIOLET, { points = { 0, 0.06, 0.34, -1.4, 0.1, -1.36, 0, -1.44, -0.1, -1.36, -0.34, -1.4 }, deep = 0.06, edge = WINE })
			for _, x in { -0.12, 0, 0.12 } do
				b:tube({ onCoat("back", x * 0.3, 0.42, 0.1).Position, onCoat("back", x, 0.94, 0.12).Position }, { 0.02, 0.03 }, dark(VIOLET, 0.3), { sides = 5 })
			end
			for _, face in { "back", "left", "right" } do
				for _, x in if face == "back" then { -0.95, 0.95 } else { -0.36, 0.42 } do
					Tailor.badge(b.list, onCoat(face, x, 0.8), 0.2, SILVER, WINE)
					for _, side in { -1, 1 } do
						local line = {}
						for step = 0, 10 do
							local t = step / 10
							local angle = t * math.pi * 1.8
							table.insert(line, onCoat(face, x + side * (0.22 + math.cos(angle) * 0.13 * (1 - t * 0.7)), 0.84 - math.sin(angle) * 0.07 * (1 - t * 0.7)).Position)
						end
						b:tube(line, { 0.035, 0.018 }, SILVER, { sides = 5, steps = 2 })
					end
				end
			end
			-- A chain with a charm at the hip.
			local drop = {}
			for step = 0, 6 do
				table.insert(drop, b:at("front", -0.5 - step * 0.02, 0.02 - step * 0.1, 0.32 + step * 0.03).Position)
			end
			Tailor.chain(b.list, drop, 0.05, SILVER)
			Tailor.badge(b.list, b:at("front", -0.62, -0.68, 0.54), 0.13, SILVER, VIOLET)
		end,
		UpperArm = function(b, side)
			b:cover(0.09, COAL)
			b:folds(-0.5, 0.2, 0.26, 0.03, 5 + side)
			b:shape("out", 0, 0.4, { -0.62, 0.22, 0.62, 0.22, 0.66, 0.02, 0.3, -0.12, 0, -0.32, -0.3, -0.12, -0.66, 0.02 }, 0.2, SOOT, { deep = 0.1, edge = WINE })
			b:box(1.24, 0.09, 1.26, C(side * 0.03, 0.6, 0), SOOT)
			badge(b, "out", 0, 0.34, 0.24, 0.22, SILVER, WINE)
			curl(b, "out", -0.24, -0.14, 0.13, 0.11, SILVER, false, 60)
			curl(b, "out", 0.24, -0.14, 0.13, 0.11, SILVER, true, 60)
		end,
		LowerArm = function(b, side)
			b:wrap(-0.3, 0.54, 0.12, COAL)
			b:folds(-0.1, 0.46, 0.2, 0.034, 8 + side)
			b:wrap(-0.5, -0.14, 0.15, SOOT)
			b:wrap(-0.18, -0.13, 0.165, WINE)
			b:wrap(-0.5, -0.46, 0.165, SILVER)
			badge(b, "out", 0, -0.3, 0.19, 0.16, SILVER, VIOLET)
			for index = 0, 2 do
				b:button("back", 0.2, -0.4 + index * 0.1, 0.06, 0.17, SILVER)
			end
		end,
	}

	Clothes.Legs_NightshadeDuke = trousers(hex("2c2932"), {
		thigh = 0.06, calf = 0.08, bottom = -0.61, waist = INK, seam = hex("46414f"), force = 0.026,
		hips = function(b)
			b:wrap(0.03, 0.16, 0.1, INK)
			b:buckle("front", 0, 0.1, 0.24, 0.18, 0.12, SILVER)
		end,
		upper = function(b, side)
			b:cord("front", { side * 0.08, 0.55, side * 0.26, 0.36, side * 0.52, 0.3 }, 0.03, 0.08, hex("4a4555"))
			b:strap(-0.02, 0.08, 0.08, INK, SILVER, "front", side * 0.16)
			b:strap(-0.18, 0.05, 0.075, INK)
			badge(b, "out", 0, 0.2, 0.09, 0.14, SILVER, WINE)
		end,
	})

	Clothes.Feet_NightshadeBoots = {
		LowerLeg = function(b)
			b:wrap(-0.62, 0.3, 0.13, SOOT, { low = 0.12 })
			b:wrap(0.2, 0.36, 0.17, COAL)
			b:wrap(0.33, 0.37, 0.185, SILVER)
			b:shape("front", 0, 0.34, { -0.44, -0.16, 0.44, -0.16, 0.46, 0.06, 0, 0.3, -0.46, 0.06 }, 0.22, COAL, { edge = SILVER, deep = 0.07 })
			badge(b, "front", 0, 0.3, 0.25, 0.16, SILVER, VIOLET)
			for index = 0, 1 do
				b:strap(-0.08 - index * 0.26, 0.09, 0.155, INK, SILVER, "out")
			end
			curl(b, "front", 0.2, -0.24, 0.12, 0.145, SILVER, false, 120)
			curl(b, "front", -0.2, -0.24, 0.12, 0.145, SILVER, true, 120)
		end,
		Foot = function(b)
			b:bootFoot({ sole = INK, upper = SOOT, toe = COAL, heel = 0.08, thick = 0.12, trim = SILVER })
			b:shape("front", b.side * 0.04, 0.1, { -0.3, -0.12, 0.3, -0.12, 0.24, 0.1, 0, 0.18, -0.24, 0.1 }, 0.5, COAL, { edge = SILVER })
		end,
	}
end

-- The ivory commander ----------------------------------------------------------------------------------------
do
	local IVORY, PEARL, NAVY, BRASS = hex("f4f1ec"), hex("fffdf9"), hex("25283c"), hex("c6a265")
	Clothes.Outfit_IvoryCommander = {
		UpperTorso = function(b)
			-- The waistcoat with a dark tie and gold lines.
			b:cover(0.06, PEARL)
			b:shape("front", 0, 0.5, { -0.34, 0.32, 0.34, 0.32, 0.2, -0.04, 0, -0.36, -0.2, -0.04 }, 0.08, hex("d9d6da"), { deep = 0.03 })
			b:shape("front", 0, 0.42, { -0.09, 0.32, 0.09, 0.32, 0.14, 0.04, 0, -0.36, -0.14, 0.04 }, 0.13, NAVY, { deep = 0.06 })
			Tailor.cross(b.list, b:at("front", 0, 0.38, 0.17), 0.12, BRASS, 0.03)
			for _, x in { -1, 1 } do
				b:cord("front", { x * 0.36, 0.8, x * 0.22, 0.4, 0.02 * x, 0.08 }, 0.035, 0.09, BRASS)
				b:cord("front", { x * 0.02, 0.06, x * 0.03, -0.4, x * 0.24, -0.74 }, 0.025, 0.08, BRASS)
				for index = 0, 2 do
					b:button("front", x * 0.13, -0.06 - index * 0.18, 0.08, 0.08, BRASS)
				end
				b:put("front", x * 0.34, -0.32, 0.22, 0.05, 0.08, IVORY, x * -8)
			end
			-- The long coat.
			b:wrap(-0.82, 0.82, 0.13, IVORY, { gap = 0.96, lining = NAVY })
			b:folds(-0.7, 0.3, 0.42, 0.02, 6)
			for _, x in { -1, 1 } do
				b:shape("front", x * 0.56, 0.24, { -0.1, 0.58, 0.32, 0.58, 0.22, 0.2, 0.34, 0.1, 0.0, -0.56, -0.1, -0.56 }, 0.18, PEARL, { flip = x == -1, edge = BRASS })
				b:cord("front", { x * 0.47, -0.3, x * 0.46, -0.8 }, 0.045, 0.15, BRASS)
				badge(b, "front", x * 0.76, 0.24, 0.17, 0.17, BRASS, NAVY)
				curl(b, "front", x * 0.62, 0.62, 0.09, 0.2, BRASS, x == -1, 30)
				b:put("front", x * 0.74, -0.44, 0.38, 0.1, 0.17, PEARL, x * 8)
				b:line("front", { x * 0.56, -0.5, x * 0.92, -0.46 }, 0.025, 0.18, BRASS)
				b:cord("back", { x * 0.96, 0.3, x * 0.56, 0.0, x * 0.5, -0.8 }, 0.03, 0.14, BRASS)
			end
			-- The belt, and the gold line down the back.
			b:put("front", 0, -0.62, 0.98, 0.13, 0.13, INK)
			b:buckle("front", 0, -0.62, 0.24, 0.2, 0.15, BRASS)
			b:cord("back", { -0.05, 0.78, -0.05, -0.8 }, 0.035, 0.145, BRASS)
			b:cord("back", { 0.05, 0.78, 0.05, -0.8 }, 0.035, 0.145, BRASS)
			badge(b, "back", 0, 0.36, 0.17, 0.26, BRASS, NAVY)
			b:collar(PEARL, { rise = 0.2, drop = 0.2, point = 0.16, wide = 0.32, front = 0.36, lift = 0.13, trim = BRASS })
		end,
		LowerTorso = function(b)
			b:wrap(-0.02, 0.22, 0.15, IVORY, { gap = 0.92, lining = NAVY })
			b:drape(-1.7, 0.1, 0.13, IVORY, { flare = 0.58, waves = 9, deep = 0.08, start = 0.04, gap = 1.0, curve = 0.85, lining = NAVY, points = 0.42, spikes = 6, bands = { { 0.0, 0.05, BRASS }, { 0.1, 0.02, BRASS } } })
			local function onCoat(face, x, share, more)
				return b:at(face, x, 0.1 - 1.8 * share, 0.13 + 0.58 * share ^ 0.85 + (more or 0.1)) * A(rad(20), 0, 0)
			end
			for _, x in { -0.05, 0.05 } do
				b:tube({ onCoat("back", x, 0.02).Position, onCoat("back", x, 0.4).Position, onCoat("back", x, 0.98).Position }, { 0.035, 0.035 }, BRASS, { sides = 5 })
			end
			for _, face in { "back", "left", "right" } do
				for _, x in if face == "back" then { -0.7, 0.7 } else { 0 } do
					Tailor.badge(b.list, onCoat(face, x, 0.7), 0.24, BRASS, NAVY)
				end
			end
			for _, x in { -1, 1 } do -- small lanterns that hang from the points
				local top = onCoat(if x == 1 then "right" else "left", -0.4, 1.0, 0.04)
				local links = {}
				for index = 0, 3 do
					table.insert(links, top.Position - V(0, index * 0.09, 0))
				end
				Tailor.chain(b.list, links, 0.045, BRASS)
				Tailor.badge(b.list, C(links[4] - V(0, 0.14, 0)) * A(0, rad(-90 * x), 0), 0.12, BRASS, NAVY)
				b:hanging("front", x * 0.34, 0.04, 0.5, 0.07, 0.2, INK, BRASS, x * 6)
			end
		end,
		UpperArm = function(b, side)
			b:cover(0.09, IVORY)
			b:folds(-0.5, 0.15, 0.28, 0.028, 5 + side)
			-- The shoulder board with a fringe.
			b:box(1.14, 0.1, 0.86, C(side * 0.06, 0.65, 0), NAVY)
			b:box(1.18, 0.05, 0.92, C(side * 0.06, 0.63, 0), BRASS)
			for index = -3, 3 do
				b:put("out", index * 0.13, 0.5, 0.08, 0.2, 0.16, BRASS)
			end
			b:button("out", 0, 0.62, 0.14, 0.18, PEARL)
			-- A leaf emblem.
			for index = -2, 2 do
				b:shape("out", index * 0.1, 0.06 - math.abs(index) * 0.05, LEAF, 0.115, BRASS, { size = 0.22 - math.abs(index) * 0.03, turn = -index * 26 })
			end
			b:shape("out", 0, -0.08, GEM, 0.15, NAVY, { size = 0.11, edge = BRASS })
		end,
		LowerArm = function(b, side)
			b:wrap(-0.2, 0.54, 0.12, IVORY)
			b:folds(0, 0.46, 0.24, 0.03, 9 + side)
			b:wrap(-0.5, -0.1, 0.16, PEARL)
			b:wrap(-0.14, -0.09, 0.175, BRASS)
			b:wrap(-0.5, -0.45, 0.175, NAVY)
			b:shape("out", 0, -0.28, { -0.26, 0.12, 0, 0.0, 0.26, 0.12, 0.26, 0.04, 0, -0.12, -0.26, 0.04 }, 0.19, BRASS)
			for index = 0, 2 do
				b:button("back", 0.24, -0.38 + index * 0.1, 0.07, 0.18, BRASS)
			end
		end,
	}

	Clothes.Legs_IvoryCommander = trousers(PEARL, {
		thigh = 0.07, calf = 0.09, bottom = -0.61, waist = IVORY, seam = BRASS, force = 0.028,
		hips = function(b)
			b:wrap(0.03, 0.16, 0.1, INK)
			b:buckle("front", 0, 0.1, 0.24, 0.18, 0.12, BRASS)
		end,
		upper = function(b, side)
			b:cord("front", { side * 0.08, 0.55, side * 0.26, 0.36, side * 0.52, 0.3 }, 0.03, 0.09, hex("cfc9c0"))
			if side == -1 then
				b:strap(-0.06, 0.13, 0.1, INK, BRASS, "front", -0.1)
				for index = -1, 1 do
					b:shape("out", index * 0.24, -0.06, GEM, 0.135, BRASS, { size = 0.06 })
				end
				b:hanging("out", 0.2, 0.5, 0.5, 0.06, 0.13, INK, BRASS)
			end
		end,
	})

	Clothes.Feet_IvoryCommander = {
		LowerLeg = function(b)
			b:wrap(-0.62, -0.02, 0.13, PEARL)
			b:wrap(-0.12, 0.04, 0.17, NAVY)
			b:wrap(0.02, 0.06, 0.185, BRASS)
			b:wrap(-0.14, -0.1, 0.185, BRASS)
			for index = -1, 1 do
				b:shape("front", index * 0.3, -0.04, GEM, 0.2, BRASS, { size = 0.07 })
				b:shape("out", index * 0.3, -0.04, GEM, 0.2, BRASS, { size = 0.07 })
			end
			b:laces("front", 0, -0.58, -0.18, 0.36, 0.145, BRASS, 4)
			b:strap(-0.36, 0.08, 0.15, IVORY, BRASS, "out")
		end,
		Foot = function(b)
			b:bootFoot({ sole = INK, upper = PEARL, toe = IVORY, heel = 0.08, thick = 0.12, trim = BRASS })
		end,
	}
end

return { Clothes = Clothes, Badge = badge, Curl = curl }
