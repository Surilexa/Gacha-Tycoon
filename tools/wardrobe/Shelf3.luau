-- Clothes for the outfit shop, third shelf: the checkered imp, blush cargo, the lotus paladin, the tide maid, the patched bunny and the
-- ivory fox.
local Tailor, Basics = require(script.Parent.Tailor), require(script.Parent.Shelf1)
local hex, V, C, A, rad = Color3.fromHex, Vector3.new, CFrame.new, CFrame.Angles, math.rad
local dark, light = Tailor.dark, Tailor.light
local sleeves, trousers, waistband = Basics.Sleeves, Basics.Trousers, Basics.Waistband
local STEEL, INK, SNOW, GOLD = hex("dfe3ec"), hex("17171c"), hex("fdfcfb"), hex("e8b85a")

local Clothes = {}

-- Outlines that several clothes use.
local SPARK = { 0, 1, 0.24, 0.24, 1, 0, 0.24, -0.24, 0, -1, -0.24, -0.24, -1, 0, -0.24, 0.24 }
local GEM = { 0, 1, 0.62, 0, 0, -1, -0.62, 0 }
local LEAF = { 0, 1, 0.3, 0.5, 0.34, 0, 0.14, -0.6, 0, -1, -0.14, -0.6, -0.34, 0, -0.3, 0.5 }

-- The checkered imp ------------------------------------------------------------------------------------------
do
	local NIGHT, SKY, CORAL, MILK, DUSK = hex("322d52"), hex("86d3cf"), hex("ff9a8a"), hex("fdf8f4"), hex("57508a")
	Clothes.Outfit_CheckeredImp = {
		UpperTorso = function(b)
			b:cover(0.06, MILK)
			b:folds(-0.7, 0, 0.36, 0.02, 5)
			for index = 0, 2 do
				b:put("front", 0, -0.34 - index * 0.13, 0.56 - index * 0.08, 0.025, 0.07, SKY)
			end
			-- The short jacket, with a frilled collar and a striped bow.
			b:wrap(0.06, 0.82, 0.12, NIGHT, { gap = 0.5, lining = DUSK })
			b:folds(0.12, 0.7, 0.26, 0.024, 2)
			b:wrap(0.04, 0.1, 0.14, SKY, { gap = 0.5 })
			for _, x in { -1, 1 } do
				b:shape("front", x * 0.44, 0.42, { -0.16, 0.38, 0.12, 0.38, 0.2, 0.0, 0.02, -0.34, -0.16, -0.26 }, 0.17, DUSK, { flip = x == -1, edge = SKY })
				-- Two ribbons that end in a pompom.
				b:cord("front", { x * 0.34, 0.2, x * 0.46, -0.1, x * 0.44, -0.42 }, 0.045, 0.2, INK)
				b:cord("front", { x * 0.4, 0.2, x * 0.52, -0.1, x * 0.5, -0.42 }, 0.045, 0.2, CORAL)
				b:tube({ b:at("front", x * 0.47, -0.4, 0.24).Position, b:at("front", x * 0.47, -0.58, 0.24).Position }, { 0.2, 0.2 }, MILK, { fur = 0.08, sides = 10 })
			end
			b:frills(0.8, -0.06, 0.2, MILK, { trim = SKY, step = 0.16, lean = 1.2 })
			local bow = b:at("front", 0, 0.42, 0.24)
			Tailor.bow(b.list, bow, 0.92, SKY, CORAL, 0.62)
			for _, x in { -1, 1 } do
				for index = 1, 3 do
					b:box(0.05, 0.3 + index * 0.03, 0.02, bow * C(x * (0.07 + index * 0.1), 0.02, -0.13 + index * 0.012) * A(0, 0, rad(-x * 8)), MILK)
				end
			end
			b:shape("back", 0, 0.36, SPARK, 0.15, CORAL, { size = 0.2, edge = MILK })
			for index = -4, 4 do -- checks along the hem of the jacket
				if index % 2 == 0 then
					b:put("back", index * 0.22, 0.18, 0.22, 0.1, 0.14, MILK)
				end
			end
		end,
		LowerTorso = function(b)
			b:wrap(0.02, 0.21, 0.14, MILK)
			b:wrap(0.05, 0.16, 0.155, NIGHT)
			b:shape("front", 0, 0.1, GEM, 0.19, CORAL, { size = 0.1, edge = MILK })
		end,
		UpperArm = function(b, side)
			b:cover(0.14, NIGHT, { belly = 0.08, round = 0.24 })
			b:folds(-0.5, 0.5, 0.12, 0.026, 3 + side, "gather")
			b:shape("out", 0, 0.12, SPARK, 0.25, if side == 1 then CORAL else SKY, { size = 0.16, edge = MILK })
		end,
		LowerArm = function(b, side)
			b:wrap(-0.3, 0.54, 0.17, NIGHT, { belly = 0.06, round = 0.24 })
			b:folds(-0.26, 0.5, 0.2, 0.034, 6 + side)
			b:wrap(-0.4, -0.28, 0.12, MILK)
			b:wrap(-0.36, -0.32, 0.13, SKY)
			b:frills(-0.38, 0.08, 0.14, MILK, { trim = SKY, step = 0.14, side = -1, lean = 0.6 })
		end,
	}

	Clothes.Legs_HeartSkirt = {
		LowerTorso = function(b)
			b:cover(0.04, NIGHT)
			b:drape(-1.0, 0.04, 0.1, NIGHT, { flare = 0.62, waves = 18, deep = 0.05, start = 0.1, lining = INK, curve = 2.0 })
			b:drape(-0.9, 0.1, 0.12, MILK, { flare = 0.6, waves = 18, deep = 0.05, start = 0.1, lining = DUSK, curve = 1.7, bands = { { 0, 0.05, NIGHT } } })
			b:drape(-0.76, 0.21, 0.115, SKY, { flare = 0.56, waves = 9, deep = 0.05, start = 0.1, lining = DUSK, curve = 0.85, points = 0.1, spikes = 9, bands = { { 0, 0.04, NIGHT }, { 0.07, 0.02, MILK } } })
			for _, face in { "front", "back" } do
				for index = -1, 1 do
					Tailor.heart(b.list, b:onDrape(face, index * 0.72, 0.42, -0.76, 0.21, 0.13, 0.56, 0.11), 0.3, CORAL, 0.05)
					if index ~= 0 then
						Tailor.special(b.list, "shape", b:onDrape(face, index * 0.36, 0.68, -0.76, 0.21, 0.13, 0.56, 0.1), MILK, { points = { 0, 0.13, 0.035, 0.035, 0.13, 0, 0.035, -0.035, 0, -0.13, -0.035, -0.035, -0.13, 0, -0.035, 0.035 }, deep = 0.04 })
					end
				end
			end
			for _, face in { "left", "right" } do
				Tailor.heart(b.list, b:onDrape(face, 0, 0.45, -0.76, 0.21, 0.13, 0.56, 0.11), 0.3, CORAL, 0.05)
			end
			b:wrap(0.08, 0.2, 0.125, NIGHT)
		end,
	}

	-- One striped stocking, one dark one.
	local function bands(from, to, first, second)
		local result, count = {}, math.round((to - from) / 0.17)
		for index = 0, count - 1 do
			table.insert(result, { index * (to - from) / count, (to - from) / count - 0.004, if index % 2 == 0 then first else second })
		end
		return result
	end
	Clothes.Feet_ImpSteps = {
		UpperLeg = function(b, side)
			if side == 1 then
				b:wrap(-0.61, 0.02, 0.05, SKY, { bands = bands(-0.61, 0.02, CORAL, SKY) })
				b:wrap(-0.02, 0.06, 0.075, MILK)
				b:tube({ b:at("front", 0, 0.05, 0.14).Position, b:at("front", 0, -0.1, 0.14).Position }, { 0.2, 0.2 }, MILK, { fur = 0.08, sides = 10 })
			else
				b:wrap(-0.61, 0.1, 0.05, NIGHT)
				b:wrap(-0.2, -0.08, 0.075, MILK)
				for index = -1, 1 do
					b:put("front", index * 0.28, -0.3, 0.025, 0.6, 0.062, DUSK)
				end
				b:bow("out", 0, -0.14, 0.12, 0, 0.26, CORAL, NIGHT)
			end
		end,
		LowerLeg = function(b, side)
			if side == 1 then
				b:wrap(-0.61, 0.61, 0.075, SKY, { bands = bands(-0.61, 0.61, SKY, CORAL) })
			else
				b:wrap(-0.61, 0.61, 0.075, NIGHT)
				for index = -1, 1 do
					b:put("front", index * 0.28, 0.05, 0.025, 1.1, 0.087, DUSK)
				end
			end
			b:frills(-0.3, 0.08, 0.14, MILK, { trim = if side == 1 then NIGHT else SKY, step = 0.15, lean = 0.7 })
			b:wrap(-0.62, -0.32, 0.12, NIGHT)
			b:strap(-0.46, 0.09, 0.14, if side == 1 then SKY else CORAL, STEEL, "out")
		end,
		Foot = function(b, side)
			b:bootFoot({ sole = MILK, upper = NIGHT, toe = DUSK, thick = 0.16, trim = SKY })
			b:bow("front", side * 0.04, 0.3, 0.3, 0, 0.42, if side == 1 then CORAL else SKY, MILK)
		end,
	}

	Clothes.Back_ImpTail = {
		LowerTorso = function(b)
			local path = { V(0, 0, 0.5), V(0.06, -0.4, 0.98), V(-0.3, -1.04, 1.3), V(-0.9, -1.3, 1.4), V(-1.36, -0.94, 1.4), V(-1.3, -0.36, 1.34), V(-0.92, -0.2, 1.3) }
			local colors = {}
			for index = 1, 13 do
				table.insert(colors, if index % 2 == 0 then MILK else NIGHT)
			end
			b:tube(path, { 0.2, 0.17 }, NIGHT, { colors = colors, hard = true, sides = 12, steps = 9 })
			-- The heart at its end.
			local at = C(-0.62, -0.26, 1.28) * A(0, math.pi, rad(74))
			Tailor.special(b.list, "shape", at, CORAL, { points = { 0, -0.42, 0.26, -0.18, 0.4, 0.08, 0.36, 0.26, 0.22, 0.33, 0.08, 0.28, 0, 0.16, -0.08, 0.28, -0.22, 0.33, -0.36, 0.26, -0.4, 0.08, -0.26, -0.18 }, deep = 0.14, bevel = 0.045, back = true, edge = light(CORAL, 0.4) })
			Tailor.bow(b.list, C(-1.0, -0.2, 1.36) * A(0, math.pi, rad(74)), 0.52, SKY, NIGHT)
		end,
	}
end

-- Blush cargo ------------------------------------------------------------------------------------------------
do
	local MILK, BLUSH, ROSE, IRON, ASH = hex("f8f3ef"), hex("f6bccb"), hex("e58fa8"), hex("5a5560"), hex("8f8894")
	Clothes.Outfit_BlushTech = {
		UpperTorso = function(b)
			-- The zipped crop top with a high collar.
			b:wrap(-0.3, 0.82, 0.05, light(MILK, 0.5))
			b:folds(-0.22, 0.5, 0.3, 0.02, 4)
			b:zip("front", 0, -0.24, 0.84, 0.06, STEEL, ASH, 0.36)
			b:wrap(-0.32, -0.25, 0.065, ROSE)
			b:collar(MILK, { rise = 0.24, flare = 0.03, front = 0.06, lift = 0.05, low = 0.76, trim = ASH })
			for _, x in { -1, 1 } do
				b:line("front", { x * 0.18, 0.7, x * 0.42, 0.1, x * 0.4, -0.28 }, 0.025, 0.06, ASH)
			end
			-- The open jacket.
			b:wrap(-0.4, 0.82, 0.13, MILK, { gap = 0.96, lining = IRON, belly = 0.02 })
			b:folds(-0.3, 0.6, 0.26, 0.034, 7)
			b:wrap(-0.46, -0.36, 0.15, BLUSH, { gap = 0.94, lining = IRON })
			for _, x in { -1, 1 } do
				b:shape("front", x * 0.56, 0.36, { -0.1, 0.46, 0.34, 0.46, 0.2, 0.0, 0.02, -0.44, -0.1, -0.44 }, 0.18, IRON, { flip = x == -1, edge = BLUSH })
				b:zip("front", x * 0.47, -0.42, 0.7, 0.19, STEEL, IRON, if x == 1 then -0.3 else false)
				b:cord("front", { x * 0.92, 0.3, x * 0.8, 0.0, x * 0.82, -0.34 }, 0.05, 0.16, IRON)
				b:put("front", x * 0.74, 0.5, 0.34, 0.07, 0.17, ROSE, x * 14)
				b:shape("back", x * 0.62, 0.0, { -0.3, -0.36, 0.3, -0.36, 0.36, 0.1, 0.1, -0.1 }, 0.155, BLUSH, { flip = x == -1 })
			end
			-- A strap across the chest that closes it.
			b:put("front", 0, 0.2, 1.0, 0.08, 0.2, BLUSH)
			b:put("front", 0, 0.2, 0.2, 0.14, 0.22, IRON)
			b:put("front", 0, 0.2, 0.1, 0.07, 0.235, STEEL)
			b:line("back", { -0.7, 0.36, 0.7, 0.36 }, 0.03, 0.15, ROSE)
			b:put("back", 0, 0.12, 0.42, 0.2, 0.155, BLUSH)
			b:shape("back", 0, 0.12, SPARK, 0.17, SNOW, { size = 0.09 })
			b:collar(MILK, { rise = 0.16, drop = 0.3, point = 0.14, wide = 0.42, front = 0.44, lift = 0.13, trim = ROSE })
		end,
		UpperArm = function(b, side)
			b:cover(0.14, MILK, { belly = 0.04 })
			b:folds(-0.5, 0.4, 0.22, 0.036, 3 + side)
			b:shape("front", side * 0.1, 0.3, { -0.5, 0.3, 0.5, 0.3, 0.5, -0.06, -0.5, -0.3 }, 0.19, BLUSH, { flip = side == -1 })
			b:pocket("out", 0, -0.04, 0.56, 0.52, 0.15, BLUSH, { flap = true, stitch = ROSE, button = STEEL, deep = 0.1 })
			for _, x in { -0.18, 0.18 } do
				b:hanging("out", x, 0.24, 0.62, 0.07, 0.31, ROSE, STEEL)
			end
			b:strap(0.44, 0.08, 0.2, IRON)
		end,
		LowerArm = function(b, side)
			b:wrap(-0.26, 0.54, 0.18, MILK, { belly = 0.07, round = 0.22 })
			b:folds(-0.2, 0.46, 0.18, 0.042, 9 + side)
			b:strap(0.16, 0.09, 0.26, BLUSH, STEEL, "out")
			b:ribs(-0.48, -0.24, 0.1, BLUSH, 7)
			b:hanging("out", 0.1, -0.2, 0.5, 0.08, 0.2, ROSE, STEEL)
		end,
	}

	local cargo = trousers(MILK, {
		thigh = 0.13, calf = 0.18, bottom = -0.38, waist = BLUSH, seam = ROSE, cloth = { belly = 0.03 },
		hips = function(b)
			b:wrap(0.02, 0.17, 0.1, BLUSH)
			b:put("front", 0, 0.095, 0.32, 0.21, 0.13, IRON)
			b:put("front", 0, 0.095, 0.2, 0.12, 0.145, STEEL)
			for _, x in { -1, 1 } do -- rubber cords that hang in a curve
				b:cord("front", { x * 0.3, 0.05, x * 0.5, -0.24, x * 0.84, -0.28, x * 1.04, 0.0 }, 0.055, 0.22, IRON)
				b:cord("back", { x * 0.3, 0.05, x * 0.5, -0.22, x * 0.84, -0.26, x * 1.04, 0.0 }, 0.055, 0.22, IRON)
				b:put("front", x * 0.3, 0.06, 0.09, 0.14, 0.17, STEEL)
			end
		end,
		upper = function(b, side)
			b:shape("front", side * 0.32, 0, { -0.1, 0.6, 0.2, 0.6, 0.2, -0.6, -0.16, -0.6 }, 0.165, BLUSH, { flip = side == -1 })
			b:pocket("out", 0, -0.02, 0.72, 0.62, 0.16, MILK, { flap = true, stitch = ROSE, button = STEEL, deep = 0.16 })
			b:zip("out", 0.0, 0.22, 0.24, 0.34, STEEL, IRON, false)
			for _, x in { -0.22, 0.22 } do
				b:hanging("out", x, 0.28, 0.8, 0.075, 0.38, BLUSH, IRON)
			end
			b:strap(-0.34, 0.09, 0.19, BLUSH, IRON, "front", side * 0.1)
			b:cord("front", { side * 0.1, 0.55, side * 0.28, 0.3, side * 0.52, 0.18 }, 0.035, 0.175, ASH)
		end,
		lower = function(b, side)
			b:shape("front", side * -0.2, 0.3, { -0.3, 0.3, 0.26, 0.3, 0.3, -0.24, -0.16, -0.3 }, 0.22, BLUSH, { flip = side == -1 })
			b:line("front", { side * 0.38, 0.1, side * 0.06, -0.12 }, 0.09, 0.23, IRON)
			b:pocket("out", 0, 0.16, 0.6, 0.46, 0.2, BLUSH, { flap = true, stitch = ROSE, button = STEEL, deep = 0.12 })
			b:hanging("out", 0.2, 0.3, 0.7, 0.07, 0.36, ROSE, IRON)
			b:strap(-0.16, 0.08, 0.235, ROSE, STEEL, "front", side * -0.2)
			b:ribs(-0.52, -0.36, 0.09, BLUSH, 7)
		end,
	})
	Clothes.Legs_BlushCargo = cargo

	Clothes.Feet_BlushTread = {
		LowerLeg = function(b)
			b:wrap(-0.62, -0.3, 0.1, MILK)
			b:wrap(-0.34, -0.27, 0.13, IRON)
			b:strap(-0.44, 0.09, 0.13, BLUSH, STEEL, "front")
		end,
		Foot = function(b)
			b:shoe({ sole = MILK, tread = IRON, mid = BLUSH, upper = MILK, toe = BLUSH, heel = IRON, side = ROSE, stripes = BLUSH, tongue = BLUSH, lace = ROSE, tall = 0.5, thick = 0.28 })
			for _, name in { "out", "in" } do
				b:shape(name, 0.1, 0.0, { -0.7, -0.06, 0.6, -0.06, 0.7, 0.14, 0.3, 0.05, 0, 0.16, -0.3, 0.05, -0.62, 0.12 }, 0.155, BLUSH, { deep = 0.06 })
			end
		end,
	}
end

-- The lotus paladin ------------------------------------------------------------------------------------------
do
	local PEARL, PLUM, GILT, PETAL, MAUVE, ICE = hex("f0ebf2"), hex("4a2350"), hex("b79376"), hex("f7d6e2"), hex("a79fd6"), hex("8fe4f7")
	Clothes.Outfit_LotusPaladin = {
		UpperTorso = function(b)
			b:cover(0.05, PLUM)
			for _, x in { -1, 1 } do
				b:cord("front", { x * 0.98, -0.1, x * 0.78, -0.3, x * 0.82, -0.6, x * 0.66, -0.78 }, 0.035, 0.07, GILT)
				b:cord("back", { x * 0.9, 0.0, x * 0.6, -0.2, x * 0.66, -0.5, x * 0.4, -0.78 }, 0.035, 0.07, GILT)
			end
			-- The breastplate in three layers.
			b:shape("front", 0, 0.2, { -0.92, 0.42, -0.4, 0.5, 0, 0.36, 0.4, 0.5, 0.92, 0.42, 0.88, 0.0, 0.62, -0.26, 0.24, -0.34, 0, -0.5, -0.24, -0.34, -0.62, -0.26, -0.88, 0 }, 0.17, PEARL, { deep = 0.13, edge = GILT, bevel = 0.03 })
			for _, x in { -1, 1 } do
				b:shape("front", x * 0.44, 0.2, { -0.34, 0.26, 0.36, 0.3, 0.4, -0.02, 0.12, -0.26, -0.24, -0.24 }, 0.22, light(PEARL, 0.4), { flip = x == -1, deep = 0.07, bevel = 0.035 })
				b:shape("front", x * 0.3, -0.42, { -0.26, 0.24, 0.24, 0.16, 0.16, -0.3, -0.26, -0.36 }, 0.15, PEARL, { flip = x == -1, deep = 0.1, edge = GILT })
				b:cord("front", { x * 0.12, 0.5, x * 0.3, 0.62, x * 0.56, 0.56, x * 0.7, 0.64 }, 0.04, 0.19, GILT)
				b:cord("front", { x * 0.08, -0.1, x * 0.26, -0.2, x * 0.2, -0.36, x * 0.38, -0.5 }, 0.035, 0.18, GILT)
				b:shape("back", x * 0.42, 0.24, { -0.4, 0.42, 0.42, 0.42, 0.44, -0.1, 0.1, -0.5, -0.4, -0.34 }, 0.13, PEARL, { flip = x == -1, deep = 0.09, edge = GILT })
				b:cord("back", { x * 0.1, 0.5, x * 0.34, 0.36, x * 0.3, 0.1, x * 0.62, 0.0 }, 0.035, 0.145, GILT)
			end
			b:shape("front", 0, 0.52, GEM, 0.25, ICE, { size = 0.17, edge = GILT, deep = 0.08 })
			Tailor.lotus(b.list, b:at("front", 0, -0.1, 0.24), 0.26, hex("f3b6cd"), SNOW)
			b:shape("back", 0, 0.42, GEM, 0.17, ICE, { size = 0.13, edge = GILT, deep = 0.07 })
			-- The silk cape over the shoulders.
			b:drape(0.24, 0.82, 0.1, PETAL, { flare = 0.24, waves = 16, deep = 0.045, start = 0.1, gap = 1.7, lining = MAUVE, below = MAUVE, points = 0.1, spikes = 12, bands = { { 0, 0.035, GILT } } })
			b:collar(PEARL, { rise = 0.2, flare = 0.09, front = 0.2, lift = 0.08, trim = GILT })
		end,
		LowerTorso = function(b)
			b:wrap(-0.04, 0.22, 0.15, PLUM)
			b:wrap(0.1, 0.2, 0.17, GILT)
			b:shape("front", 0, 0.02, { -0.3, 0.2, 0.3, 0.2, 0.22, -0.08, 0, -0.32, -0.22, -0.08 }, 0.22, PEARL, { edge = GILT, deep = 0.07 })
			b:shape("front", 0, 0.03, GEM, 0.26, ICE, { size = 0.11, edge = GILT })
			-- Hip plates like leaves.
			for _, x in { -1, 1 } do
				for index = 0, 1 do
					b:shape(if x == 1 then "right" else "left", 0.24 - index * 0.48, -0.1, { -0.34, 0.26, 0.34, 0.26, 0.3, -0.12, 0, -0.42, -0.3, -0.12 }, 0.25 + index * 0.02, PEARL, { edge = GILT, deep = 0.06 })
				end
				b:shape("front", x * 0.7, -0.08, { -0.3, 0.26, 0.36, 0.26, 0.34, -0.2, 0.06, -0.34 }, 0.24, PEARL, { flip = x == -1, edge = GILT, deep = 0.07 })
				b:cord("front", { x * 0.46, 0.08, x * 0.7, 0.0, x * 0.78, -0.16, x * 0.98, -0.16 }, 0.035, 0.26, GILT)
				b:shape("back", x * 0.5, -0.06, { -0.42, 0.24, 0.5, 0.24, 0.46, -0.2, 0.0, -0.44, -0.4, -0.2 }, 0.24, PLUM, { flip = x == -1, edge = GILT, deep = 0.07 })
			end
		end,
		UpperArm = function(b, side)
			b:cover(0.05, PLUM)
			-- The pauldron: three plates and a point.
			b:shape("out", 0, 0.32, { -0.66, 0.3, 0.66, 0.3, 0.7, 0.0, 0.32, -0.2, 0, -0.36, -0.32, -0.2, -0.7, 0.0 }, 0.3, PEARL, { deep = 0.16, edge = GILT, bevel = 0.035 })
			b:shape("out", 0, 0.5, { -0.4, 0.2, -0.16, 0.12, 0, 0.42, 0.16, 0.12, 0.4, 0.2, 0.34, -0.12, 0, -0.26, -0.34, -0.12 }, 0.36, light(PEARL, 0.4), { deep = 0.1, edge = GILT, bevel = 0.03 })
			for _, face in { "front", "back" } do
				b:shape(face, side * 0.1, 0.34, { -0.5, 0.26, 0.5, 0.26, 0.56, 0, 0.1, -0.3, -0.42, -0.1 }, 0.2, PEARL, { flip = side == -1, deep = 0.12, edge = GILT, bevel = 0.03 })
			end
			b:box(1.3, 0.12, 1.3, C(side * 0.05, 0.64, 0), PEARL)
			Tailor.kite(b.list, b:at("out", 0, 0.72, 0.16) * A(rad(-24), 0, 0), 0.6, 0.24, 0.3, 0.1, GILT, light(GILT, 0.4))
			b:shape("out", 0, 0.36, GEM, 0.42, ICE, { size = 0.12, edge = GILT })
			-- Silk that falls from below it.
			b:drape(-0.46, 0.12, 0.08, PETAL, { flare = 0.2, waves = 12, deep = 0.04, start = 0.1, lining = MAUVE, below = MAUVE, points = 0.12, spikes = 8, bands = { { 0, 0.03, GILT } } })
		end,
		LowerArm = function(b, side)
			b:wrap(-0.54, 0.54, 0.06, PLUM)
			b:wrap(-0.5, 0.18, 0.11, PEARL, { low = 0.08 })
			b:wrap(-0.52, -0.46, 0.12, GILT)
			b:wrap(-0.06, -0.01, 0.13, GILT)
			for _, face in { "out", "front", "back" } do
				b:shape(face, 0, 0.14, { -0.44, -0.1, 0.44, -0.1, 0.46, 0.14, 0.18, 0.1, 0, 0.4, -0.18, 0.1, -0.46, 0.14 }, 0.16, PEARL, { deep = 0.06, edge = GILT })
			end
			b:shape("out", 0, -0.26, LEAF, 0.15, ICE, { size = 0.16, edge = GILT })
		end,
		Hand = function(b)
			b:wrap(-0.17, 0.17, 0.05, PEARL)
			b:shape("out", 0, 0.02, GEM, 0.09, GILT, { size = 0.12 })
			b:strap(0.1, 0.05, 0.07, GILT)
		end,
	}

	Clothes.Legs_LotusGown = {
		LowerTorso = function(b)
			b:cover(0.04, PLUM)
			-- Dark shorts with a scalloped skirt below the open gown.
			b:drape(-0.56, 0.1, 0.05, PLUM, { flare = 0.22, waves = 18, pleats = true, deep = 0.035, lining = INK, bands = { { 0.0, 0.035, GILT } } })
			local gown = { flare = 0.95, waves = 22, deep = 0.075, start = 0.05, gap = 1.15, rise = 0.5, curve = 1.5, below = MAUVE, lining = hex("c9b7dd"), bands = { { 0, 0.05, GILT }, { 0.1, 0.02, SNOW } } }
			b:drape(-1.94, 0.12, 0.1, PETAL, gown)
			b:drape(-0.62, 0.2, 0.105, PLUM, { flare = 0.42, waves = 8, deep = 0.03, gap = 1.1, curve = 1.0, points = 0.26, spikes = 8, lining = INK, bands = { { 0, 0.05, GILT }, { 0.12, 0.02, GILT } } })
			-- Lotuses and vines along the hem.
			local function onGown(face, x, share, more)
				local flare = 0.95 * share ^ 1.5
				return b:at(face, x, 0.12 - 2.06 * share, 0.1 + flare + (more or 0.09)) * A(rad(32), 0, 0)
			end
			for _, face in { "back", "left", "right" } do
				local spots = if face == "back" then { -1.1, -0.36, 0.36, 1.1 } else { -0.5, 0.36 }
				for index, x in spots do
					Tailor.lotus(b.list, onGown(face, x, 0.86), 0.36, hex("f59fc0"), hex("ffe3ee"))
					for _, side in { -1, 1 } do
						local line = {}
						for step = 0, 5 do
							local t = step / 5
							table.insert(line, onGown(face, x + side * (0.06 + t * 0.3), 0.84 - math.sin(t * math.pi) * 0.09 - t * 0.02).Position)
						end
						b:tube(line, { 0.03, 0.02 }, hex("7f9be0"), { sides = 5, steps = 3 })
						Tailor.special(b.list, "shape", onGown(face, x + side * 0.34, 0.8) * A(0, 0, rad(side * -50)), ICE, { points = { 0, 0.12, 0.045, 0.02, 0, -0.08, -0.045, 0.02 }, deep = 0.03, back = true })
					end
					Tailor.special(b.list, "shape", onGown(face, x, 0.68 - index % 2 * 0.06), hex("f9b9d2"), { points = { 0, 0.08, 0.05, 0, 0, -0.08, -0.05, 0 }, deep = 0.03, back = true })
				end
			end
			for _, face in { "back", "left", "right" } do -- gold scrolls on the dark skirt
				for _, side in { -1, 1 } do
					local line = {}
					for step = 0, 8 do
						local angle, reach = step / 8 * math.pi * 1.7, 0.24 - step * 0.02
						local share = 0.5 - math.sin(angle) * reach * 0.8
						table.insert(line, (b:onDrape(face, side * (0.3 + math.cos(angle) * reach), share, -0.62, 0.2, 0.105, 0.42, 0.045)).Position)
					end
					b:tube(line, { 0.035, 0.02 }, GILT, { sides = 5, steps = 2 })
				end
				Tailor.special(b.list, "shape", b:onDrape(face, 0, 0.52, -0.62, 0.2, 0.105, 0.42, 0.06), ICE, { points = { 0, 0.12, 0.07, 0, 0, -0.12, -0.07, 0 }, deep = 0.05, edge = GILT })
			end
		end,
	}

	Clothes.Feet_LotusGreaves = {
		UpperLeg = function(b)
			b:wrap(-0.61, 0.0, 0.05, PEARL)
			b:wrap(-0.05, 0.0, 0.07, GILT)
			for _, face in { "front", "out", "in", "back" } do
				b:shape(face, 0, 0.02, { -0.44, -0.14, 0.44, -0.14, 0.46, 0.04, 0.2, 0.0, 0, 0.26, -0.2, 0.0, -0.46, 0.04 }, 0.1, PEARL, { deep = 0.05, edge = GILT })
			end
		end,
		LowerLeg = function(b)
			b:wrap(-0.61, 0.61, 0.08, PEARL)
			b:shape("front", 0, 0.38, { -0.4, 0.16, 0, 0.34, 0.4, 0.16, 0.36, -0.1, 0, -0.34, -0.36, -0.1 }, 0.17, light(PEARL, 0.4), { deep = 0.09, edge = GILT, bevel = 0.03 })
			b:shape("front", 0, 0.4, GEM, 0.2, ICE, { size = 0.11, edge = GILT })
			b:shape("front", 0, -0.2, { -0.3, 0.3, 0, 0.14, 0.3, 0.3, 0.26, -0.3, 0, -0.42, -0.26, -0.3 }, 0.13, PEARL, { deep = 0.05, edge = GILT })
			for _, face in { "out", "in" } do
				b:cord(face, { -0.3, 0.3, 0.0, 0.1, -0.12, -0.14, 0.14, -0.4 }, 0.035, 0.095, GILT)
				b:shape(face, 0.1, 0.0, LEAF, 0.11, ICE, { size = 0.1, turn = -40, edge = GILT })
			end
			b:wrap(-0.56, -0.5, 0.1, GILT)
		end,
		Foot = function(b)
			b:bootFoot({ sole = GILT, upper = PEARL, toe = light(PEARL, 0.4), heel = 0.12, trim = GILT })
			b:shape("front", b.side * 0.04, 0.12, { -0.3, 0.16, 0, 0.26, 0.3, 0.16, 0.2, -0.14, 0, -0.24, -0.2, -0.14 }, 0.5, PEARL, { edge = GILT, deep = 0.07, size = 0.62 })
		end,
	}

	-- A tall staff of pale violet wood that floats beside the player. The top is a pointed frame around rings and a crystal, between two
	-- vines with blue leaves and butterflies. Measured from its middle.
	Clothes.Hand_LotusStaff = { Hand = function(b)
		local list, WOOD, BARK, LEAF = b.list, hex("9c8ba3"), hex("b7a5b8"), hex("8fc4f7")
		local TOP = 1.85 -- the middle of the rings
		local function line(points, from, to, color, steps)
			b:tube(points, { from, to }, color or WOOD, { sides = 7, steps = steps or 3, tip = "cut" })
		end
		local function leaf(at, long, color)
			local w = long * 0.42
			Tailor.special(list, "shape", at, color or LEAF, { points = { 0, long, w * 0.7, long * 0.62, w * 0.8, long * 0.32, 0, 0, -w * 0.8, long * 0.32, -w * 0.7, long * 0.62 }, deep = 0.05, bevel = 0.03, back = true, edge = light(color or LEAF, 0.35) })
		end
		local function butterfly(at, size)
			for _, side in { -1, 1 } do
				local wing = at * A(0, rad(side * 26), 0)
				leaf(wing * A(0, 0, rad(-side * 38)), 0.34 * size)
				leaf(wing * A(0, 0, rad(-side * 92)), 0.22 * size, hex("6fb0f0"))
			end
			b:tube({ (at * C(0, -0.09 * size, 0)).Position, (at * C(0, 0.12 * size, 0)).Position }, { 0.025 * size, 0.02 * size }, hex("5b8fd6"), { sides = 6 })
		end
		-- The shaft with its rings, and a vine that winds loosely around the upper end.
		b:tube({ V(0, -2.45, 0), V(0, 1.05, 0) }, { 0.075, 0.085 }, WOOD, { sides = 10, tip = "cut" })
		b:tube({ V(0, 0.35, 0), V(0, 0.75, 0), V(0, 1.12, 0) }, { 0.09, 0.13, 0.16 }, WOOD, { sides = 10, tip = "cut" })
		for _, ring in { { 1.12, 0.36 }, { 1.02, 0.4 }, { 0.34, 0.26 }, { 0.24, 0.24 }, { -0.35, 0.21 }, { -2.0, 0.21 } } do
			Tailor.disc(list, ring[2], 0.055, C(0, ring[1], 0), BARK)
		end
		local coil = {}
		for index = 0, 34 do
			local turn, down = index * 0.58, index / 34
			local wide = 0.15 + 0.12 * math.sin(down * math.pi) ^ 2 * (0.6 + 0.4 * math.sin(turn * 0.5))
			table.insert(coil, V(math.sin(turn) * wide, 0.95 - down * 1.15, math.cos(turn) * wide))
		end
		line(coil, 0.045, 0.025, BARK, 2)
		-- The pointed frame, two lines on each side, with rings and spokes inside.
		for _, side in { -1, 1 } do
			local outer, inner = {}, {}
			for _, spot in { { 0.05, 1.1 }, { 0.12, 1.22 }, { 0.33, 1.4 }, { 0.51, 1.72 }, { 0.5, 2.05 }, { 0.32, 2.34 }, { 0.11, 2.56 }, { 0.04, 2.74 } } do
				table.insert(outer, V(side * spot[1], spot[2], 0))
				table.insert(inner, V(side * spot[1] * 0.8, TOP + (spot[2] - TOP) * 0.84, 0))
			end
			line(outer, 0.055, 0.05, BARK)
			line(inner, 0.026, 0.024)
		end
		for _, ring in { { 0.34, 0.03 }, { 0.255, 0.026 } } do
			local round = {}
			for index = 0, 24 do
				table.insert(round, V(math.sin(rad(index * 15)) * ring[1], TOP + math.cos(rad(index * 15)) * ring[1], 0))
			end
			line(round, ring[2], ring[2], if ring[1] > 0.3 then WOOD else BARK, 1)
		end
		for _, turn in { 0, 58, 90, 122, 180, 238, 270, 302 } do
			local far = if turn % 180 == 0 then 0.8 elseif turn % 180 == 90 then 0.5 else 0.46
			line({ V(math.sin(rad(turn)) * 0.25, TOP + math.cos(rad(turn)) * 0.25, 0), V(math.sin(rad(turn)) * far, TOP + math.cos(rad(turn)) * far, 0) }, 0.02, 0.02, WOOD, 1)
		end
		for _, turn in { 0, 60, 120 } do
			Tailor.special(list, "shape", C(0, TOP, 0) * A(0, rad(turn), 0), hex("7fdcf7"), { points = { 0, 0.27, 0.17, 0.12, 0.17, -0.12, 0, -0.27, -0.17, -0.12, -0.17, 0.12 }, deep = 0.16, bevel = 0.08, back = true, edge = hex("c8f4ff") })
		end
		-- The point on top.
		b:tube({ V(0, 2.66, 0), V(0, 2.86, 0), V(0, 3.12, 0), V(0, 3.24, 0) }, { 0.06, 0.16, 0.055, 0.04 }, BARK, { sides = 8, tip = "cut" })
		Tailor.disc(list, 0.2, 0.04, C(0, 3.2, 0), WOOD)
		b:tube({ V(0, 3.2, 0), V(0, 3.38, 0), V(0, 3.62, 0) }, { 0.04, 0.085, 0.012 }, BARK, { sides = 8, tip = "cut" })
		-- Two vines around it.
		local vines = {
			{ { 0, 0.98 }, { -0.36, 1.02 }, { -0.74, 1.32 }, { -0.94, 1.8 }, { -0.88, 2.34 }, { -0.62, 2.7 }, { -0.24, 2.84 } },
			{ { 0, 0.82 }, { 0.42, 0.9 }, { 0.8, 1.2 }, { 0.98, 1.66 }, { 0.96, 2.14 }, { 0.72, 2.52 } },
		}
		for number, vine in vines do
			local path = {}
			for _, spot in vine do
				table.insert(path, V(spot[1], spot[2], 0))
			end
			line(path, 0.06, 0.018, BARK, 4)
			-- Leaves in pairs of a big and a small one, on the outside and the inside by turns.
			for index = 2, #vine - 1 do
				local from, to = vine[index], vine[index + 1]
				local along = math.atan2(to[2] - from[2], to[1] - from[1]) - math.pi / 2
				for step = 0, 2 do
					local part = 0.1 + step * 0.32
					local side = if step % 2 == 0 then 1 else -1
					leaf(C(from[1] + (to[1] - from[1]) * part, from[2] + (to[2] - from[2]) * part, (step - 1) * 0.02) * A(0, 0, along + rad(side * 48)), if step == 1 then 0.17 else 0.23, if (index + step) % 3 == 0 then hex("b9a9c4") else nil)
				end
			end
			local side = if number == 1 then -1 else 1
			local low = if number == 1 then 1.05 else 0.93
			line({ V(side * 0.36, low, 0), V(side * 0.52, low - 0.14, 0.03), V(side * 0.54, low - 0.32, 0.03), V(side * 0.42, low - 0.4, 0.02), V(side * 0.35, low - 0.33, 0) }, 0.042, 0.014, BARK)
		end
		butterfly(C(-0.72, 3.0, 0) * A(0, 0, rad(16)), 1.15)
		butterfly(C(0.8, 2.78, 0) * A(0, 0, rad(-14)), 1.05)
		-- The foot: two hooks, leaves and a long blade of ice.
		b:tube({ V(0, -2.35, 0), V(0, -2.55, 0), V(0, -2.85, 0) }, { 0.08, 0.13, 0.05 }, WOOD, { sides = 8, tip = "cut" })
		for _, side in { -1, 1 } do
			line({ V(side * 0.05, -2.3, 0), V(side * 0.24, -2.42, 0), V(side * 0.27, -2.64, 0), V(side * 0.15, -2.8, 0) }, 0.045, 0.014, BARK)
			leaf(C(side * 0.08, -2.14, 0) * A(0, 0, rad(-side * 40)), 0.26)
			leaf(C(side * 0.2, -2.36, 0.02) * A(0, 0, rad(-side * 78)), 0.2)
			leaf(C(side * 0.05, -1.95, 0) * A(0, 0, rad(-side * 28)), 0.18, hex("b9a9c4"))
			Tailor.special(list, "shape", C(0, -2.72, 0) * A(0, rad(side * 45), 0), hex("7fdcf7"), { points = { 0, 0.1, 0.11, -0.08, 0.06, -0.4, 0, -0.68, -0.06, -0.4, -0.11, -0.08 }, deep = 0.1, bevel = 0.05, back = true, edge = hex("c8f4ff") })
		end
	end }
end

-- The tide maid ----------------------------------------------------------------------------------------------
do
	local DEEP, GLOSS, FOAM, CORAL, SEA = hex("20333f"), hex("4f7486"), hex("fbfbfd"), hex("ff7e6b"), hex("2f6f86")
	Clothes.Head_TideBand = { Head = function(b)
		-- A frilled band over the head, with two small fins.
		local line = {}
		for index = 0, 12 do
			local angle = rad(-88 + index * 176 / 12)
			table.insert(line, V(math.sin(angle) * 0.74, 0.02 + math.cos(angle) * 0.72, -0.1))
		end
		b:tube(line, { 0.12, 0.12 }, DEEP, { sides = 8, steps = 2 })
		b:special("ruffle", C(), FOAM, { points = line, up = V(0, 0, -1), side = 1, wide = 0.24, step = 0.15, deep = 0.07, trim = hex("bfe6ee") })
		b:special("ruffle", C(0, 0, 0.1), FOAM, { points = line, up = V(0, 0, 1), side = -1, wide = 0.2, step = 0.15, deep = 0.06, trim = hex("bfe6ee") })
		for _, x in { -1, 1 } do
			Tailor.bow(b.list, C(x * 0.76, 0.2, -0.16) * A(0, rad(x * -52), 0), 0.46, CORAL, DEEP, 0.7)
			b:special("shape", C(x * 0.52, 0.86, 0.06) * A(rad(10), rad(x * 30), rad(-x * 24)), SEA, { points = { -0.17, -0.12, 0.17, -0.12, 0.1, 0.12, 0.14, 0.36, -0.06, 0.18 }, deep = 0.1, bevel = 0.03, back = true })
		end
	end }

	Clothes.Outfit_TideMaid = {
		UpperTorso = function(b)
			b:cover(0.06, DEEP)
			b:folds(-0.2, 0.4, 0.4, 0.02, 4)
			for _, x in { -1, 1 } do
				b:shape("front", x * 0.4, 0.16, { -0.05, -0.2, 0.04, -0.16, 0.06, 0.14, -0.02, 0.2 }, 0.075, GLOSS, { flip = x == -1, deep = 0.03 })
				b:cord("front", { x * 0.7, 0.8, x * 0.56, 0.2, x * 0.5, -0.3 }, 0.03, 0.07, GLOSS)
				-- The straps of the apron with their frills.
				b:put("front", x * 0.52, 0.2, 0.15, 1.2, 0.1, FOAM, x * 4)
				b:put("back", x * 0.52, 0.2, 0.15, 1.2, 0.1, FOAM, x * 4)
				b:frill("front", { x * 0.62, 0.84, x * 0.62, 0.3, x * 0.54, -0.3 }, x, 0.05, 0.26, 0.1, FOAM, { trim = hex("bfe6ee"), step = 0.17, out = -0.5 })
				b:frill("back", { x * 0.62, 0.84, x * 0.62, 0.3, x * 0.54, -0.3 }, x, 0.05, 0.26, 0.1, FOAM, { trim = hex("bfe6ee"), step = 0.17, out = -0.5 })
			end
			-- The corset belt.
			b:wrap(-0.8, -0.34, 0.09, hex("182730"))
			b:wrap(-0.4, -0.33, 0.11, FOAM)
			for index = 0, 1 do
				b:strap(-0.5 - index * 0.17, 0.07, 0.115, GLOSS, STEEL, "front")
			end
			b:laces("back", 0, -0.76, -0.4, 0.3, 0.11, FOAM, 3, 0.4)
			for index = 0, 2 do
				b:button("front", 0, 0.5 - index * 0.24, 0.09, 0.08, STEEL)
			end
			-- The high frilled collar with a coral brooch.
			b:collar(DEEP, { rise = 0.2, flare = 0.02, front = 0.08, lift = 0.06, low = 0.78 })
			b:frills(0.9, 0.0, 0.16, FOAM, { trim = hex("bfe6ee"), step = 0.15, lean = 1.0 })
			b:shape("front", 0, 0.7, GEM, 0.17, CORAL, { size = 0.14, edge = STEEL, deep = 0.08 })
			b:shape("front", 0, 0.5, { -0.09, 0.08, 0.09, 0.08, 0.13, -0.16, 0, -0.08, -0.13, -0.16 }, 0.13, CORAL)
		end,
		LowerTorso = function(b)
			b:wrap(0.0, 0.21, 0.15, hex("182730"))
			b:wrap(0.06, 0.16, 0.17, FOAM)
			Tailor.bow(b.list, b:at("front", 0, 0.1, 0.25), 0.62, CORAL, DEEP, 0.7)
			Tailor.bow(b.list, b:at("back", 0, 0.1, 0.26), 1.1, FOAM, FOAM, 0.9)
		end,
		UpperArm = function(b, side)
			-- A puffed sleeve that ends above the elbow.
			b:wrap(-0.28, 0.61, 0.12, DEEP, { belly = 0.13, round = 0.28, rim = 0.12 })
			b:folds(-0.24, 0.58, 0.12, 0.03, 4 + side, "gather")
			b:wrap(-0.34, -0.22, 0.1, FOAM)
			b:frills(-0.3, 0.08, 0.16, FOAM, { trim = hex("bfe6ee"), side = -1, step = 0.15, lean = 0.7 })
			b:bow("out", 0, -0.26, 0.17, 0, 0.3, CORAL, DEEP)
		end,
		LowerArm = function(b)
			b:wrap(-0.52, -0.34, 0.06, DEEP)
			b:frills(-0.36, 0.05, 0.13, hex("5d6f7c"), { trim = FOAM, step = 0.14, lean = 0.8 })
			b:button("out", 0, -0.44, 0.11, 0.07, STEEL)
		end,
	}

	Clothes.Legs_TideSkirt = {
		LowerTorso = function(b)
			b:cover(0.04, hex("182730"))
			b:drape(-1.0, 0.05, 0.09, FOAM, { flare = 0.56, curve = 1.8, waves = 30, deep = 0.045, start = 0.1, lining = hex("c9d6de"), bands = { { 0, 0.03, hex("bfe6ee") } } })
			b:drape(-0.84, 0.2, 0.1, DEEP, { flare = 0.52, waves = 12, deep = 0.06, start = 0.08, lining = INK, bands = { { 0.05, 0.03, GLOSS }, { 0.12, 0.015, GLOSS } } })
			-- The apron in front.
			b:drape(-0.62, 0.2, 0.17, FOAM, { flare = 0.42, waves = 14, deep = 0.03, start = 0.1, only = 1.3, lining = hex("c9d6de"), points = 0.06, spikes = 28, bands = { { 0, 0.03, hex("bfe6ee") }, { 0.09, 0.02, hex("bfe6ee") } } })
			for _, x in { -1, 1 } do
				Tailor.special(b.list, "shape", b:onDrape("front", x * 0.4, 0.62, -0.62, 0.2, 0.17, 0.42, 0.05), SEA, { points = { -0.14, 0.02, -0.02, 0.09, 0.12, 0.06, 0.2, 0.1, 0.17, 0, 0.2, -0.1, 0.12, -0.05, -0.02, -0.07 }, deep = 0.03 }) -- a small fish
				Tailor.special(b.list, "shape", b:onDrape("front", x * 0.95, 0.8, -0.84, 0.2, 0.1, 0.52, 0.09), STEEL, { points = { 0, 0.12, 0.05, 0, 0, -0.12, -0.05, 0 }, deep = 0.04 })
			end
			b:wrap(0.08, 0.2, 0.11, FOAM)
		end,
	}

	Clothes.Feet_TideBoots = {
		UpperLeg = function(b, side)
			b:cover(0.03, hex("33414b"), { below = hex("26323b") })
			if side == 1 then
				b:strap(-0.04, 0.09, 0.06, DEEP, STEEL, "front")
				b:hanging("front", 0.3, -0.02, 0.2, 0.06, 0.1, DEEP, STEEL)
			end
		end,
		LowerLeg = function(b)
			b:wrap(-0.61, 0.61, 0.045, hex("2c3942"), { below = hex("222d35") })
			b:wrap(-0.62, 0.02, 0.12, DEEP)
			b:wrap(-0.04, 0.05, 0.15, GLOSS)
			b:frills(0.03, 0.08, 0.13, FOAM, { trim = hex("bfe6ee"), step = 0.15, lean = 0.6 })
			for index = 0, 2 do
				b:strap(-0.12 - index * 0.17, 0.08, 0.145, hex("182730"), STEEL, "out")
			end
			b:laces("front", 0, -0.58, -0.08, 0.34, 0.135, CORAL, 4)
		end,
		Foot = function(b)
			b:bootFoot({ sole = hex("182730"), upper = DEEP, toe = GLOSS, heel = 0.12, thick = 0.16, trim = STEEL })
			b:box(1.14, 0.1, 0.16, C(b.side * 0.04, 0.28, -0.6), hex("182730"))
			b:box(0.2, 0.16, 0.06, C(b.side * 0.3, 0.28, -0.69), STEEL)
		end,
	}

	Clothes.Back_OrcaTail = {
		LowerTorso = function(b)
			local INKY = hex("24546a")
			b:tube({ V(0, 0.1, 0.48), V(0.06, 0.16, 0.96), V(0.2, -0.06, 1.44), V(0.36, -0.66, 1.72), V(0.46, -1.34, 1.66), V(0.5, -1.84, 1.44) }, { 0.42, 0.74, 0.8, 0.62, 0.36, 0.18 }, INKY, { sides = 18, steps = 7, colors = { INKY, INKY, dark(INKY, 0.12), dark(INKY, 0.12), dark(INKY, 0.2) } })
			-- Its white patches, the fins and the fluke.
			for _, x in { -1, 1 } do
				b:special("shape", C(0.2 + x * 0.385, 0.0, 1.36) * A(0, rad(-90 * x), rad(-x * 34)), FOAM, { points = { -0.24, 0, -0.1, 0.1, 0.12, 0.1, 0.26, 0, 0.1, -0.08, -0.12, -0.08 }, deep = 0.05, bevel = 0.02 })
				b:special("shape", C(0.54, -1.92, 1.36) * A(rad(-50), rad(180), rad(x * -12)), dark(INKY, 0.16), { points = { 0, 0.16, x * 0.24, 0.1, x * 0.62, -0.16, x * 0.72, -0.4, x * 0.4, -0.3, x * 0.12, -0.2, 0, -0.1 }, deep = 0.12, bevel = 0.045, back = true })
				b:special("shape", C(0.24 + x * 0.36, -0.36, 1.5) * A(rad(20), rad(x * 90), 0), dark(INKY, 0.16), { points = { -0.02, 0.1, 0.24, 0.02, 0.46, -0.24, 0.2, -0.2, 0, -0.1 }, deep = 0.09, bevel = 0.03, back = true, flip = false })
			end
			b:special("shape", C(0.16, 0.38, 1.36) * A(0, rad(90), rad(-20)), dark(INKY, 0.16), { points = { -0.24, -0.12, 0.24, -0.12, -0.02, 0.2, -0.2, 0.36 }, deep = 0.12, bevel = 0.04, back = true })
			for _, ringed in { { V(0.12, 0.09, 1.2), 0.82, -30 }, { V(0.44, -1.16, 1.71), 0.52, 80 } } do
				Tailor.disc(b.list, ringed[2], 0.1, C(ringed[1]) * A(rad(90 + ringed[3]), 0, 0), hex("182730"))
				Tailor.disc(b.list, ringed[2] + 0.02, 0.03, C(ringed[1]) * A(rad(90 + ringed[3]), 0, 0), STEEL)
			end
			Tailor.bow(b.list, C(0.02, 0.5, 0.86) * A(rad(-20), math.pi, 0), 0.6, CORAL, DEEP)
		end,
	}
end

-- The patched bunny ------------------------------------------------------------------------------------------
do
	local WOOL, ROSE, WINE, MILK, SOFT, STONE = hex("e8b9c4"), hex("b76a84"), hex("8b4a63"), hex("fcf5f0"), hex("f6dbe0"), hex("8d7f86")
	local function cross(b, name, x, y, size, lift, color)
		b:line(name, { x - size, y - size, x + size, y + size }, size * 0.4, lift, color)
		b:line(name, { x - size, y + size, x + size, y - size }, size * 0.4, lift + 0.008, color)
	end
	Clothes.Head_PatchBunny = { Head = function(b)
		local list = b.list
		local at = C(0, 0.42, 0.04)
		Tailor.special(list, "dome", at, MILK, { across = 1.74, tall = 0.62, band = 0.1, power = 2.3, parts = false })
		Tailor.disc(list, 1.44, 0.14, at * C(0, -0.03, 0), SOFT)
		for index = 0, 17 do
			local turn = at * A(0, rad(index * 20), 0)
			b:box(0.09, 0.022, 0.02, turn * C(0, 0.14, -0.868), STONE)
		end
		-- The long soft ears.
		for _, x in { -1, 1 } do
			b:tube({ V(x * 0.56, 0.86, 0.1), V(x * 0.96, 0.82, 0.06), V(x * 1.14, 0.36, 0.0), V(x * 1.16, -0.26, -0.04), V(x * 1.12, -0.74, -0.04) }, { 0.26, 0.4, 0.5, 0.52, 0.3 }, MILK, { sides = 14, flat = 0.5, steps = 7 })
			b:tube({ V(x * 1.0, 0.62, -0.13), V(x * 1.11, 0.3, -0.18), V(x * 1.13, -0.2, -0.21), V(x * 1.1, -0.6, -0.16) }, { 0.12, 0.3, 0.32, 0.12 }, SOFT, { sides = 10, flat = 0.22, steps = 6 })
			for index = 0, 2 do
				local spot = C(x * 1.15, 0.2 - index * 0.2, -0.235)
				b:box(0.15, 0.03, 0.03, spot * A(0, 0, rad(45)), if x == 1 then WINE else STONE)
				b:box(0.15, 0.03, 0.03, spot * A(0, 0, rad(-45)), if x == 1 then WINE else STONE)
			end
			b:box(0.24, 0.2, 0.03, C(x * 1.12, -0.5, -0.215) * A(0, 0, rad(x * 12)), if x == 1 then STONE else ROSE)
		end
		Tailor.bow(list, C(1.2, -0.1, -0.3), 0.56, ROSE, WINE, 0.8)
		-- A tiny bunny in front, with a button eye.
		local pal = C(-0.44, 0.94, -0.46) * A(rad(12), rad(16), rad(6))
		Tailor.ball(list, 0.36, pal, MILK)
		for _, x in { -1, 1 } do
			b:tube({ (pal * C(x * 0.08, 0.14, 0)).Position, (pal * C(x * 0.12, 0.42, 0.02)).Position }, { 0.1, 0.1 }, MILK, { sides = 8 })
			Tailor.plate(list, if x == 1 then 0.09 else 0.06, 0.03, pal * C(x * 0.08, 0.02, -0.18), if x == 1 then WINE else INK)
		end
		Tailor.plate(list, 0.045, 0.03, pal * C(0, -0.04, -0.185), ROSE)
		b:box(0.3, 0.1, 0.24, pal * C(0.12, 0.14, -0.02) * A(0, 0, rad(-20)), STONE)
		Tailor.bow(list, C(-0.66, 0.6, -0.62) * A(0, rad(44), 0), 0.34, WINE, ROSE)
	end }

	local KNIT = { pattern = { "knit", 0.085 } }
	Clothes.Outfit_PatchBunny = sleeves({
		UpperTorso = function(b)
			b:cover(0.06, WINE)
			-- The dress below: white pleats beside a wine panel, a belt and a big bow.
			b:put("front", 0, -0.1, 0.5, 1.4, 0.075, ROSE)
			for _, x in { -1, 1 } do
				b:put("front", x * 0.32, -0.1, 0.18, 1.4, 0.085, MILK)
				b:line("front", { x * 0.24, 0.6, x * 0.24, -0.8 }, 0.02, 0.095, WINE)
				cross(b, "front", x * 0.33, -0.2, 0.04, 0.1, WINE)
				cross(b, "front", x * 0.33, -0.62, 0.04, 0.1, WINE)
			end
			b:put("front", 0, -0.44, 0.92, 0.12, 0.11, STONE)
			b:buckle("front", 0, -0.44, 0.2, 0.17, 0.13, GOLD)
			b:wrap(-0.82, 0.82, 0.13, WOOL, { gap = 0.92, lining = dark(WOOL, 0.2), pattern = KNIT.pattern })
			b:folds(-0.75, 0.4, 0.3, 0.03, 6)
			for _, x in { -1, 1 } do
				b:put("front", x * 0.49, -0.1, 0.12, 1.4, 0.17, SOFT)
				for index = 0, 3 do
					b:button("front", x * 0.49, 0.36 - index * 0.34, 0.08, 0.18, WINE)
				end
			end
			-- Patches: an outlined heart, crossed stitches, a pocket with a bunny.
			b:heart("front", 0.76, -0.3, 0.16, 0, 0.34, WINE, 0.04)
			b:heart("front", 0.76, -0.3, 0.18, 0, 0.24, WOOL, 0.04)
			b:put("front", -0.76, -0.36, 0.36, 0.36, 0.17, MILK)
			b:stitch("front", { -0.92, -0.2, -0.6, -0.2, -0.6, -0.52, -0.92, -0.52, -0.92, -0.2 }, 0.18, WINE, 0.08)
			b:cat("front", -0.76, -0.36, 0.2, 0, 0.22, SOFT, WINE, ROSE)
			cross(b, "front", 0.8, 0.12, 0.07, 0.16, WINE)
			b:line("back", { -0.6, -0.4, -0.2, -0.2, 0.2, -0.4, 0.6, -0.2 }, 0.03, 0.15, WINE)
			b:collar(MILK, { rise = 0.08, drop = 0.4, point = 0.06, wide = 0.42, front = 0.2, lift = 0.13, trim = WINE, trimWide = 0.03 })
			Tailor.bow(b.list, b:at("front", 0, 0.42, 0.24), 0.96, ROSE, WINE, 0.7)
			b:shape("front", 0, 0.42, GEM, 0.42, GOLD, { size = 0.06 })
		end,
		LowerTorso = function(b)
			b:wrap(-0.02, 0.215, 0.18, WOOL, KNIT)
			b:ribs(-0.2, 0.02, 0.16, ROSE, 8)
			b:put("front", 0, 0.01, 0.8, 0.44, 0.2, ROSE)
			for _, x in { -1, 1 } do
				b:put("front", x * 0.32, 0.01, 0.18, 0.44, 0.21, MILK)
			end
		end,
	}, WOOL, ROSE, 0.15, function(b, side, isLower)
		if isLower then
			b:bow("out", 0, -0.12, 0.25, 0, 0.42, WINE, ROSE)
			cross(b, "front", 0, 0.1, 0.07, 0.26, WINE)
		else
			for index = 0, 2 do
				cross(b, "out", 0, 0.28 - index * 0.2, 0.09, 0.225, WINE)
			end
			if side == 1 then
				b:heart("front", 0, -0.1, 0.23, 0, 0.32, ROSE, 0.04)
			else
				b:put("front", 0, -0.1, 0.34, 0.34, 0.23, MILK, 12)
				cross(b, "front", 0, -0.1, 0.07, 0.25, WINE)
			end
		end
	end, { belly = 0.05, pattern = KNIT.pattern })

	Clothes.Legs_PatchPleats = {
		LowerTorso = function(b)
			b:cover(0.04, WINE)
			b:drape(-0.98, 0.05, 0.08, MILK, { flare = 0.52, curve = 1.8, waves = 30, deep = 0.045, start = 0.1, lining = SOFT, points = 0.04, spikes = 60, bands = { { 0.03, 0.025, SOFT } } })
			b:drape(-0.82, 0.2, 0.1, ROSE, { flare = 0.46, waves = 20, pleats = true, deep = 0.045, start = 0.2, lining = WINE, bands = { { 0.05, 0.03, MILK }, { 0.12, 0.02, MILK } } })
			for index = -1, 1, 2 do
				Tailor.bow(b.list, b:onDrape("front", index * 0.7, 0.72, -0.82, 0.2, 0.1, 0.46, 0.1), 0.34, WINE, MILK)
				Tailor.heart(b.list, b:onDrape("front", index * 0.28, 0.5, -0.82, 0.2, 0.1, 0.46, 0.07), 0.15, MILK, 0.04)
			end
			b:wrap(0.08, 0.2, 0.12, WINE)
		end,
	}

	Clothes.Feet_PatchBoots = {
		UpperLeg = function(b, side)
			b:wrap(-0.61, -0.04, 0.045, MILK, { pattern = { "argyle", 0.34, "d99aae", "8d7f86", "fffdfb" } })
			b:frills(-0.05, 0.03, 0.12, MILK, { trim = SOFT, step = 0.14, lean = 0.5 })
			b:strap(0.14, 0.09, 0.04, STONE, STEEL, "front", side * -0.2)
			b:bow("front", side * 0.24, 0.14, 0.09, 0, 0.3, WINE, ROSE)
		end,
		LowerLeg = function(b)
			b:wrap(-0.61, 0.61, 0.07, MILK, { pattern = { "argyle", 0.34, "d99aae", "8d7f86", "fffdfb" } })
			b:wrap(-0.62, -0.06, 0.13, hex("a98f96"))
			b:frills(-0.08, 0.1, 0.18, MILK, { trim = SOFT, step = 0.15, lean = 0.9 })
			b:laces("front", 0, -0.58, -0.12, 0.36, 0.145, MILK, 4, 0.42)
			b:bow("out", 0, -0.2, 0.2, 0, 0.46, ROSE, WINE)
			b:line("back", { 0, -0.6, 0, -0.1 }, 0.05, 0.145, STONE)
		end,
		Foot = function(b)
			b:bootFoot({ sole = STONE, upper = hex("a98f96"), toe = hex("c2a9af"), thick = 0.24, trim = MILK })
			for _, name in { "out", "in" } do
				b:stitch(name, { -0.5, 0.06, 0.5, 0.06 }, 0.15, MILK, 0.09)
			end
		end,
	}
end

-- The ivory fox ----------------------------------------------------------------------------------------------
do
	local IVORY, NIGHT, LACE, SMOKE = hex("f7f4f1"), hex("29262b"), hex("4b464f"), hex("8f8b92")
	Clothes.Outfit_IvoryFox = {
		UpperTorso = function(b)
			b:wrap(-0.82, 0.5, 0.06, NIGHT)
			-- Lace over the bodice, ribbons and a row of buttons.
			b:shape("front", 0, 0.46, { -1.02, -0.06, 1.02, -0.06, 1.0, 0.06, 0.6, 0.16, 0.3, 0.13, 0, 0.02, -0.3, 0.13, -0.6, 0.16, -1.0, 0.06 }, 0.08, NIGHT, { edge = LACE })
			for _, x in { -1, 1 } do
				b:frill("front", { x * 1.0, 0.5, x * 0.6, 0.62, x * 0.3, 0.58, 0, 0.46 }, 0, 1, 0.12, 0.08, IVORY, { step = 0.13, out = -0.6 })
				b:cord("front", { x * 0.34, 0.5, x * 0.4, 0.0, x * 0.28, -0.4, x * 0.34, -0.8 }, 0.05, 0.07, IVORY)
				b:cord("front", { x * 0.74, 0.5, x * 0.66, 0.0, x * 0.54, -0.4, x * 0.62, -0.8 }, 0.03, 0.07, LACE)
				b:cord("back", { x * 0.5, 0.5, x * 0.36, -0.2, x * 0.42, -0.8 }, 0.03, 0.07, LACE)
				for index = 0, 3 do -- a lace pattern of small leaves
					b:shape("front", x * 0.55, 0.3 - index * 0.3, LEAF, 0.075, LACE, { size = 0.12, turn = x * (if index % 2 == 0 then 35 else -35), deep = 0.03 })
				end
				-- Thin straps.
				b:put("front", x * 0.5, 0.68, 0.06, 0.3, 0.05, NIGHT)
				b:put("back", x * 0.5, 0.66, 0.06, 0.34, 0.05, NIGHT)
			end
			b:frill("back", { -1.0, 0.5, 0, 0.5, 1.0, 0.5 }, 0, 1, 0.12, 0.08, IVORY, { step = 0.13, out = -0.6 })
			b:laces("front", 0, -0.74, 0.32, 0.34, 0.08, IVORY, 6, 0.4)
			b:laces("back", 0, -0.74, 0.3, 0.3, 0.08, IVORY, 6, 0.5)
			-- The high lace collar with a pearl.
			b:collar(NIGHT, { rise = 0.24, flare = 0.0, front = 0.02, lift = 0.02, low = 0.78, trim = LACE })
			b:shape("front", 0, 0.66, { -0.16, 0.14, 0.16, 0.14, 0.1, -0.1, 0, -0.18, -0.1, -0.1 }, 0.05, NIGHT, { edge = LACE })
			Tailor.ball(b.list, 0.11, b:at("front", 0, 0.68, 0.08), IVORY, { shine = 0.3 })
		end,
		LowerTorso = function(b)
			b:wrap(0.02, 0.21, 0.15, NIGHT)
			b:wrap(0.09, 0.14, 0.165, IVORY)
			b:shape("front", 0, 0.0, { -0.3, 0.2, 0.3, 0.2, 0, -0.3 }, 0.19, NIGHT, { edge = LACE })
			Tailor.bow(b.list, b:at("back", 0, 0.1, 0.24), 0.9, NIGHT, IVORY, 0.8)
		end,
		LowerArm = function(b)
			b:wrap(-0.5, -0.3, 0.05, NIGHT)
			b:frills(-0.3, 0.04, 0.16, IVORY, { trim = SMOKE, step = 0.14, lean = 0.8 })
			b:frills(-0.48, 0.04, 0.14, IVORY, { trim = SMOKE, step = 0.14, side = -1, lean = 0.7 })
			b:bow("out", 0, -0.4, 0.1, 0, 0.3, NIGHT, IVORY)
		end,
	}

	Clothes.Legs_IvoryRuffles = {
		LowerTorso = function(b)
			b:cover(0.04, NIGHT)
			b:drape(-1.0, 0.05, 0.08, IVORY, { flare = 0.6, curve = 2.4, waves = 30, deep = 0.05, start = 0.1, lining = SMOKE, points = 0.04, spikes = 60, bands = { { 0.04, 0.02, SMOKE } } })
			b:drape(-0.86, 0.1, 0.09, IVORY, { flare = 0.54, curve = 1.5, waves = 14, deep = 0.06, start = 0.08, lining = SMOKE, bands = { { 0.03, 0.03, NIGHT } } })
			-- The upper layer, gathered at one side.
			b:drape(-0.5, 0.21, 0.11, light(IVORY, 0.5), { flare = 0.36, waves = 26, deep = 0.045, start = 0.1, lining = SMOKE, points = 0.05, spikes = 52, bands = { { 0.03, 0.02, SMOKE } } })
			for index, spot in { { -0.62, 0.86 }, { 0.62, 0.86 }, { 0.0, 0.92 } } do
				-- Small lanterns on ribbons.
				local at = b:onDrape("front", spot[1], spot[2], -0.86, 0.1, 0.09, 0.54, 0.12)
				b:box(0.035, 0.34, 0.02, at * C(0, 0.2, 0), NIGHT)
				Tailor.special(b.list, "shape", at, GOLD, { points = { 0, 0.12, 0.06, 0, 0, -0.12, -0.06, 0 }, deep = 0.05, edge = light(GOLD, 0.5) })
				if index < 3 then
					Tailor.bow(b.list, at * C(0, 0.36, -0.02), 0.32, NIGHT, IVORY)
				end
			end
			b:wrap(0.09, 0.2, 0.125, NIGHT)
		end,
	}

	Clothes.Feet_IvoryBoots = {
		UpperLeg = function(b)
			b:cover(0.03, hex("3a333a"), { below = hex("2b262c") })
		end,
		LowerLeg = function(b)
			b:wrap(-0.61, 0.61, 0.045, hex("342e35"), { below = hex("2b262c") })
			b:wrap(-0.62, -0.1, 0.12, IVORY)
			b:tube({ V(0, -0.08, 0.62), V(0.5, -0.08, 0.58), V(0.62, -0.08, 0), V(0.5, -0.08, -0.58), V(0, -0.08, -0.62), V(-0.5, -0.08, -0.58), V(-0.62, -0.08, 0), V(-0.5, -0.08, 0.58), V(0, -0.08, 0.62) }, { 0.24, 0.24 }, SNOW, { fur = 0.14, sides = 10 })
			b:strap(-0.32, 0.08, 0.145, NIGHT)
			b:bow("front", 0, -0.32, 0.2, 0, 0.42, NIGHT, SMOKE)
			b:line("out", { 0, -0.6, 0, -0.2 }, 0.03, 0.135, SMOKE)
		end,
		Foot = function(b)
			b:bootFoot({ sole = NIGHT, upper = IVORY, toe = light(IVORY, 0.5), heel = 0.14, thick = 0.12, trim = SMOKE })
		end,
	}

	Clothes.Back_IvoryTail = {
		LowerTorso = function(b)
			b:tube({ V(0, 0.0, 0.5), V(-0.04, -0.12, 0.92), V(-0.12, -0.44, 1.34), V(-0.2, -0.96, 1.6), V(-0.26, -1.5, 1.56), V(-0.24, -1.9, 1.32) }, { 0.2, 0.44, 0.66, 0.76, 0.6, 0.08 }, IVORY, { fur = 0.24, sides = 16, colors = { IVORY, IVORY, IVORY, hex("cfcbd0"), SMOKE, hex("57525b"), hex("3a363e") } })
		end,
	}

	Clothes.Hand_LaceParasol = { Hand = function(b)
		local list = b.list
		local lean = C(0, 0, 0.1) * A(rad(9), 0, rad(7))
		local function at(y)
			return (lean * C(0, y, 0)).Position
		end
		b:tube({ at(-0.9), at(4.9) }, { 0.075, 0.06 }, NIGHT, { sides = 8 })
		b:tube({ at(-0.5), at(-0.92), (lean * C(0, -1.1, -0.1)).Position, (lean * C(0, -1.08, -0.26)).Position }, { 0.12, 0.12, 0.12, 0.09 }, SMOKE, { sides = 9 })
		-- The canopy with its ribs, two frills and the dark inside.
		Tailor.special(list, "dome", lean * C(0, 4.12, 0), IVORY, { across = 3.3, tall = 0.86, band = 0.02, power = 1.9, line = nil })
		Tailor.disc(list, 3.24, 0.03, lean * C(0, 4.12, 0), LACE)
		local hem = {}
		for index = 0, 24 do
			local angle = index / 24 * math.pi * 2
			table.insert(hem, V(math.sin(angle) * 1.63, 0, math.cos(angle) * 1.63))
		end
		Tailor.special(list, "ruffle", lean * C(0, 4.16, 0), IVORY, { points = hem, up = V(0, 1, 0), round = true, side = -1, lean = 0.5, wide = 0.3, step = 0.24, deep = 0.08, trim = SMOKE })
		Tailor.special(list, "ruffle", lean * C(0, 4.26, 0), SNOW, { points = hem, up = V(0, 1, 0), round = true, side = -1, lean = 1.0, wide = 0.2, step = 0.22, deep = 0.06, trim = SMOKE })
		for index = 0, 5 do
			local turn = lean * C(0, 4.12, 0) * A(0, index * math.pi / 3, 0)
			b:tube({ (turn * C(0, -0.02, -0.1)).Position, (turn * C(0, -0.03, -1.5)).Position }, { 0.03, 0.03 }, NIGHT, { sides = 5 })
			local arc = {}
			for step = 0, 8 do
				local u = step / 8 * 0.98
				table.insert(arc, (turn * C(0, 0.03 + u * 0.84, -(1 - u ^ 1.9) ^ (1 / 1.9) * 1.655)).Position)
			end
			b:tube(arc, { 0.03, 0.03 }, SMOKE, { sides = 5, steps = 2 })
			Tailor.bow(list, turn * A(0, math.pi / 6, 0) * C(0, 0.12, -1.72) * A(rad(24), 0, 0), 0.34, NIGHT, IVORY)
		end
		b:tube({ at(4.92), at(5.08), at(5.3) }, { 0.2, 0.14, 0.03 }, NIGHT, { sides = 8 })
		Tailor.bow(list, lean * C(0, -0.42, -0.08), 0.42, NIGHT, IVORY, 0.8)
	end }
end

return { Clothes = Clothes, Spark = SPARK, Gem = GEM, Leaf = LEAF }
