-- Clothes for the outfit shop, first shelf: streets, cats and cosy days. Built with Tailor. Heights are measured from the middle of
-- each body part: the chest goes from -0.8 to 0.8, the hips from -0.2 to 0.2, arms and legs from about -0.6 to 0.6.
local Tailor = require(script.Parent.Tailor)
local hex, V, C, A, rad = Color3.fromHex, Vector3.new, CFrame.new, CFrame.Angles, math.rad
local dark, light = Tailor.dark, Tailor.light
local STEEL, INK, SNOW = hex("dfe3ec"), hex("17171c"), hex("fdfcfb")

local Clothes = {}

-- Parts that many tops share -----------------------------------------------------------------------------------

-- The lower part of a sweatshirt, over the hips.
-- Tops stand off further here than any trousers or skirt, so that every top goes with every pair of trousers.
local function waistband(color, rib, lift, how)
	return function(b)
		b:wrap(-0.02, 0.215, lift or 0.17, color, how)
		b:ribs(-0.2, 0.02, (lift or 0.17) - 0.015, rib or dark(color, 0.08), 6)
	end
end

-- Loose sleeves that gather over a knitted cuff. more(board, side, isLower) adds to them.
local function sleeves(drawings, color, cuff, lift, more, how)
	lift = lift or 0.09
	drawings.UpperArm = function(b, side)
		b:cover(lift, color, how)
		b:folds(-0.5, 0.25, 0.24, 0.036, 2 + side)
		b:line("out", { -0.5, 0.47, 0.5, 0.47 }, 0.03, lift + 0.01, dark(color, 0.2))
		if more then
			more(b, side, false)
		end
	end
	drawings.LowerArm = function(b, side)
		b:wrap(-0.24, 0.54, lift + 0.03, color, how)
		b:folds(-0.2, 0.45, 0.17, 0.04, 7 + side)
		b:ribs(-0.48, -0.22, lift - 0.035, cuff, 5)
		if more then
			more(b, side, true)
		end
	end
	return drawings
end

-- Trousers: more is how wide they are at the thigh, the knee and the ankle.
local function trousers(color, how)
	how = how or {}
	local thigh, calf, seam = how.thigh or 0.08, how.calf or 0.1, how.seam or dark(color, 0.25)
	return {
		LowerTorso = function(b)
			b:cover(0.05, color, how.cloth)
			b:wrap(0.04, 0.2, 0.075, how.waist or dark(color, 0.12))
			b:put("front", 0, -0.09, 0.035, 0.22, 0.075, seam)
			for _, x in { -0.62, -0.3, 0.3, 0.62 } do
				b:put("front", x, 0.12, 0.05, 0.18, 0.095, dark(color, 0.2))
				b:put("back", x, 0.12, 0.05, 0.18, 0.095, dark(color, 0.2))
			end
			if how.hips then
				how.hips(b)
			end
		end,
		UpperLeg = function(b, side)
			b:cover(thigh, color, how.cloth)
			b:folds(-0.55, 0.45, how.crease or 0.26, how.force or 0.036, 3 + side)
			b:line("out", { 0, -0.6, 0, 0.6 }, 0.028, thigh + 0.012, seam)
			if how.upper then
				how.upper(b, side)
			end
		end,
		LowerLeg = function(b, side)
			b:wrap(how.bottom or -0.5, 0.61, calf, color, how.cloth)
			b:folds((how.bottom or -0.5) + 0.04, 0.5, how.bunch or 0.2, how.force or 0.042, 9 + side)
			b:line("out", { 0, how.bottom or -0.5, 0, 0.6 }, 0.028, calf + 0.012, seam)
			if how.lower then
				how.lower(b, side)
			end
		end,
	}
end

-- Black street wear -----------------------------------------------------------------------------------------
do
	local COAL, SHADOW, ASH, RED = hex("35353f"), hex("26262e"), hex("6b6b78"), hex("c8433c")
	Clothes.Outfit_ChainStreet = sleeves({
		UpperTorso = function(b)
			b:cover(0.06, COAL)
			-- The shirt inside, and the open jacket with its zip on both edges.
			b:put("front", 0, 0, 0.62, 1.6, 0.075, SHADOW)
			b:folds(-0.7, 0.2, 0.24, 0.032, 3)
			b:put("front", 0, 0.66, 0.44, 0.14, 0.085, hex("eec9a4"))
			for _, x in { -1, 1 } do
				b:put("front", x * 0.66, 0, 0.72, 1.62, 0.13, COAL, 0, nil, 0.1)
				b:zip("front", x * 0.315, -0.8, 0.72, 0.15, STEEL, SHADOW, if x == 1 then 0.6 else -0.45)
				b:put("front", x * 0.66, 0.28, 0.6, 0.06, 0.155, light(COAL, 0.1), x * 12)
				b:put("front", x * 0.66, 0.2, 0.56, 0.035, 0.145, SHADOW, x * 12)
				b:line("front", { x * 0.52, -0.2, x * 0.84, -0.52 }, 0.06, 0.155, SHADOW)
				b:stitch("front", { x * 0.47, -0.24, x * 0.79, -0.56 }, 0.15, ASH)
				b:put("front", x * 0.74, -0.42, 0.1, 0.05, 0.16, ASH, x * 45)
			end
			b:folds(-0.7, 0.4, 0.22, 0.032, 5)
			b:star("front", 0.64, 0.5, 0.17, 0, 0.26, STEEL, 4, 0.34, 0.03)
			b:put("front", 0.64, 0.33, 0.2, 0.035, 0.16, STEEL)
			-- A cross on a chain.
			local neck = {}
			for index = -4, 4 do
				table.insert(neck, b:at("front", index * 0.075, 0.36 + (index / 4) ^ 2 * 0.36, 0.14).Position)
			end
			Tailor.chain(b.list, neck, 0.06, STEEL)
			b:cross("front", 0, 0.22, 0.16, 0, 0.26, STEEL, 0.05, { shine = 0.35 })
			b:hood(COAL, SHADOW, SHADOW)
		end,
		LowerTorso = function(b)
			waistband(COAL, SHADOW)(b)
			b:put("front", 0, 0.02, 0.6, 0.4, 0.185, SHADOW)
			for _, x in { -1, 1 } do
				b:zip("front", x * 0.315, -0.18, 0.2, 0.2, STEEL, SHADOW, false)
			end
		end,
	}, COAL, SHADOW, 0.09, function(b, side, isLower)
		if side == 1 then
			return
		elseif isLower then
			b:put("out", 0, 0.34, 0.3, 0.12, 0.16, STEEL, 0, { shine = 0.2 })
			return
		end
		-- A patch, a pocket and a red tag on the left sleeve.
		b:button("out", 0, 0.24, 0.4, 0.12, ASH)
		b:button("out", 0, 0.24, 0.32, 0.135, SHADOW)
		b:star("out", 0, 0.24, 0.15, 0, 0.26, STEEL, 6, 0.4, 0.03)
		b:pocket("out", 0, -0.2, 0.36, 0.36, 0.1, SHADOW, { flap = true, stitch = ASH, button = STEEL })
		b:hanging("out", 0.12, -0.3, 0.34, 0.07, 0.21, RED, STEEL)
	end)

	Clothes.Legs_ChainCargo = trousers(COAL, {
		thigh = 0.1, calf = 0.14, bottom = -0.42, waist = SHADOW,
		hips = function(b)
			b:wrap(0.03, 0.17, 0.1, INK)
			b:buckle("front", 0, 0.1, 0.24, 0.17, 0.13, STEEL)
			for index = 1, 2 do -- chains at the wearer's left
				local drop = {}
				for step = 0, 6 do
					table.insert(drop, V(-0.3 - step * 0.13, 0.06 - math.sin(step / 6 * math.pi) * (0.2 + index * 0.12), -0.64 + step * 0.012))
				end
				Tailor.chain(b.list, drop, 0.075, STEEL)
			end
		end,
		upper = function(b, side)
			b:pocket("out", 0, -0.22, 0.62, 0.62, 0.1, hex("2d2d36"), { flap = true, stitch = ASH, button = STEEL, deep = 0.11 })
			for _, x in { -0.17, 0.17 } do
				b:hanging("out", x, 0.02, 0.7, 0.075, 0.28, INK, STEEL)
			end
			b:put("front", side * 0.2, 0.42, 0.36, 0.05, 0.125, SHADOW, side * 24)
			b:strap(-0.5, 0.09, 0.125, INK)
		end,
		lower = function(b)
			b:put("front", 0, 0.42, 0.7, 0.34, 0.165, hex("3e3e49"))
			b:stitch("front", { -0.32, 0.56, 0.32, 0.56, 0.32, 0.28, -0.32, 0.28, -0.32, 0.56 }, 0.175, ASH, 0.1)
			b:ribs(-0.55, -0.4, 0.07, SHADOW, 6)
			b:hanging("out", 0.2, 0.0, 0.34, 0.06, 0.2, INK, STEEL)
		end,
	})

	Clothes.Feet_ChainTops = {
		LowerLeg = function(b)
			b:wrap(-0.6, -0.36, 0.09, COAL)
			b:wrap(-0.4, -0.33, 0.12, SNOW)
			b:strap(-0.5, 0.12, 0.12, INK, STEEL, "out")
			b:laces("front", 0, -0.62, -0.38, 0.46, 0.12, SNOW, 2, 0.5)
		end,
		Foot = function(b)
			b:shoe({ sole = SNOW, tread = hex("e4e4ea"), upper = COAL, toe = hex("454552"), heel = SHADOW, side = SNOW, tongue = SNOW, lace = SNOW, tall = 0.5, thick = 0.2 })
		end,
	}
end

-- Cats and a rainbow ----------------------------------------------------------------------------------------
do
	local CREAM, PEACH, LINE, ORANGE, MILK, SMOKE, BLUSH = hex("f8ead2"), hex("f4cdb2"), hex("4a3440"), hex("f0a064"), hex("fffaf2"), hex("85707f"), hex("f39aa4")
	Clothes.Outfit_CatNap = sleeves({
		UpperTorso = function(b)
			b:cover(0.09, CREAM)
			b:folds(-0.76, 0.35, 0.24, 0.036, 6)
			-- Three cats in a row, sitting.
			for index, fur in { SMOKE, MILK, ORANGE } do
				local x = (index - 2) * 0.36
				b:put("front", x, 0.0, 0.25, 0.4, 0.13, fur)
				b:put("front", x, -0.08, 0.31, 0.24, 0.13, fur)
				b:cat("front", x, 0.25, 0.155, 0, 0.32, fur, LINE, BLUSH, 0.06)
				for _, foot in { -1, 1 } do
					b:put("front", x + foot * 0.07, -0.18, 0.09, 0.07, 0.145, light(fur, 0.3))
				end
			end
			b:line("front", { -0.52, -0.16, -0.66, -0.1, -0.64, 0.1 }, 0.06, 0.13, SMOKE)
			b:put("front", 0, 0.02, 0.16, 0.2, 0.14, light(MILK, 0.5))
			-- The pocket for both hands.
			b:put("front", 0, -0.56, 1.24, 0.44, 0.145, light(CREAM, 0.1), 0, nil, 0.08)
			for _, x in { -1, 1 } do
				b:put("front", x * 0.6, -0.5, 0.22, 0.4, 0.15, light(CREAM, 0.1), x * -24, nil, 0.08)
				b:line("front", { x * 0.52, -0.33, x * 0.74, -0.74 }, 0.04, 0.165, dark(CREAM, 0.16))
			end
			b:stitch("front", { -0.52, -0.38, 0.52, -0.38 }, 0.155, dark(CREAM, 0.25))
			b:cords(0.2, 0.68, 0.46, 0.1, PEACH, hex("e58f8f"))
			b:hood(CREAM, PEACH, light(CREAM, 0.2), { wide = 0.32 })
		end,
		LowerTorso = waistband(CREAM, PEACH, 0.18),
	}, CREAM, PEACH, 0.13, function(b, _, isLower)
		if isLower then
			b:cat("out", -0.2, 0.2, 0.2, 14, 0.32, ORANGE, LINE, BLUSH)
			b:cat("out", 0.22, -0.02, 0.2, -12, 0.3, SMOKE, LINE, BLUSH)
			b:cat("front", 0, 0.12, 0.2, 8, 0.32, MILK, LINE, BLUSH)
		else
			b:cat("out", 0.05, 0.12, 0.17, -8, 0.4, ORANGE, LINE, BLUSH)
			b:cat("out", -0.16, -0.34, 0.17, 12, 0.32, MILK, LINE, BLUSH)
			b:cat("back", 0.1, -0.1, 0.17, 10, 0.32, SMOKE, LINE, BLUSH)
		end
	end)

	local PLUM, GRAPE, LILAC = hex("46345f"), hex("352650"), hex("a58fd4")
	Clothes.Legs_PlumPleats = {
		LowerTorso = function(b)
			b:cover(0.04, GRAPE)
			b:pleats(PLUM, GRAPE, { long = 0.78, lines = { { 0.1, 0.035, LILAC } }, under = hex("251b38"), each = function(list, at, _, index)
				Tailor.star(list, at * C(0, if index % 2 == 0 then -0.1 else 0.08, 0), 0.1, hex("d6c8f5"), 4, 0.3, 0.02)
			end })
			b:put("front", -0.62, 0.02, 0.09, 0.09, 0.1, hex("f7c96a"), 45, { shine = 0.2 })
		end,
	}

	local RAINBOW = { hex("ff9ec2"), hex("ffc58e"), hex("fff0a0"), hex("a9ecc6"), hex("9fd8f7"), hex("c3b2f2") }
	local PALE = { hex("e7b5e6"), hex("d8c0f4"), hex("c6cdfa"), hex("b8dcf8"), hex("b6e8f2"), hex("c4dcf8"), hex("d6c6f6"), hex("eab9e4") }
	-- One striped sock and one that fades from pink to blue.
	local function socks(b, side, bottom, top, lift, first)
		local colors = if side == 1 then RAINBOW else PALE
		local count = math.round((top - bottom) / 0.2)
		local each, bands = (top - bottom) / count, {}
		for index = 1, count do
			table.insert(bands, { (count - index) * each, each - 0.004, colors[(index + first - 1) % #colors + 1] })
		end
		b:wrap(bottom, top, lift, colors[1], { bands = bands })
	end
	Clothes.Feet_RainbowKicks = {
		UpperLeg = function(b, side)
			socks(b, side, -0.61, -0.1, 0.05, 0)
			b:ribs(-0.12, 0.02, 0.09, if side == 1 then RAINBOW[1] else hex("e2a2dd"), 6)
		end,
		LowerLeg = function(b, side)
			socks(b, side, -0.61, 0.61, 0.075, 0)
			b:wrap(-0.5, -0.38, 0.12, SNOW)
			b:heart("out", 0, 0.1, 0.12, 0, 0.24, if side == 1 then SNOW else hex("ff9ec2"))
		end,
		Foot = function(b)
			b:shoe({ sole = hex("fff7fb"), tread = hex("d9c5f5"), mid = hex("ffb7d0"), upper = hex("eedcfa"), toe = hex("ffe3ee"), heel = hex("c9b2f0"), side = hex("a6e4ee"), stripes = hex("ffe08a"),
				tongue = hex("fff1f7"), lace = hex("ff8fb6"), tall = 0.48, thick = 0.24, bow = 0.5 })
		end,
	}
end

-- A pastel cat from the alley --------------------------------------------------------------------------------
do
	local PINK, ROSE, FUR, FUR_DARK, FUR_LIGHT = hex("f8b8cf"), hex("e78db0"), hex("a8806a"), hex("85604d"), hex("cdab96")
	Clothes.Head_PinkCatCap = { Head = function(b)
		local list = b.list
		for _, side in { -1, 1 } do
			Tailor.ear(list, C(side * 0.42, 0.72, 0.06) * A(rad(4), rad(-side * 14), rad(-side * 14)), 0.66, 0.5, FUR, hex("f1c1b8"), hex("fff4ec"))
		end
		Tailor.cap(list, C(0, 0.27, 0.02), 1.42, 0.74, PINK, { band = 0.14, line = ROSE, power = 2.6 })
		Tailor.disc(list, 1.445, 0.05, C(0, 0.29, 0.02), ROSE)
		Tailor.ball(list, 0.13, C(0, 1.02, 0.02), ROSE)
		for index = 0, 5 do -- air holes
			local at = C(0, 0.27, 0.02) * A(0, (index + 0.5) * math.pi / 3, 0)
			Tailor.plate(list, 0.075, 0.03, at * C(0, 0.5, -0.635) * A(rad(28), 0, 0), ROSE)
		end
		Tailor.brim(list, C(0, 0.35, 0.02) * A(rad(5), 0, 0), 1.42, 0.86, PINK, { edge = ROSE, line = ROSE, droop = 0.1 })
		Tailor.cat(list, C(0, 0.62, -0.7) * A(rad(12), 0, 0), 0.32, SNOW, hex("8a4c66"), hex("ff9ebc"))
	end }

	local DYE = { pattern = { "clouds", "f9bfdd", "a9e3ee", "fbe7ae", "cdbdf7", "b6f0d3" } }
	local BASE = hex("efe6fa")
	Clothes.Outfit_TieDye = sleeves({
		UpperTorso = function(b)
			b:cover(0.1, BASE, DYE)
			b:folds(-0.75, 0.1, 0.24, 0.035, 5)
			b:put("front", 0, -0.52, 1.2, 0.46, 0.19, hex("e4d8fa"), 0, nil, 0.08)
			for _, x in { -1, 1 } do
				b:put("front", x * 0.58, -0.47, 0.22, 0.42, 0.19, hex("e4d8fa"), x * -24, nil, 0.08)
				b:line("front", { x * 0.5, -0.29, x * 0.72, -0.72 }, 0.045, 0.205, hex("c3b1ea"))
			end
			b:folds(0.1, 0.5, 0.16, 0.032, 2)
			b:cords(0.2, 0.68, 0.56, 0.13, SNOW, hex("f3a5cf"))
			b:hood(hex("dcdcfa"), hex("f7c4e2"), hex("f3bfe0"), { wide = 0.32 })
			b:star("front", 0.62, 0.42, 0.2, 10, 0.26, SNOW, 5, 0.5, 0.03)
		end,
		LowerTorso = waistband(hex("e9dff9"), hex("f5c2e0"), 0.18),
	}, BASE, hex("bfe4f2"), 0.14, nil, DYE)

	local DENIM, FADED, THREAD, SKIN = hex("6389b8"), hex("a9c3e2"), hex("dba764"), hex("e3b690")
	Clothes.Legs_RippedJeans = trousers(DENIM, {
		cloth = { pattern = { "denim", 0.4 } }, thigh = 0.1, calf = 0.17, bottom = -0.6, seam = dark(DENIM, 0.3), waist = dark(DENIM, 0.08),
		hips = function(b)
			b:button("front", 0, 0.12, 0.11, 0.11, hex("e0bd7c"))
			b:stitch("front", { 0.07, 0.0, 0.07, -0.2 }, 0.085, THREAD)
			b:stitch("back", { -0.95, 0.03, 0.95, 0.03 }, 0.085, THREAD, 0.14)
			b:stitch("front", { -0.95, 0.03, 0.95, 0.03 }, 0.085, THREAD, 0.14)
			b:put("back", 0.45, 0.11, 0.3, 0.13, 0.1, hex("b5713e"))
		end,
		upper = function(b, side)
			b:rip("front", 0.06, 0.12, 0.46, 0.18, 0.115, SKIN, FADED, 6)
			b:rip("front", -0.12, -0.18, 0.32, 0.12, 0.115, SKIN, FADED, -8)
			b:line("front", { side * 0.12, 0.6, side * 0.5, 0.34 }, 0.03, 0.116, dark(DENIM, 0.3))
			b:stitch("front", { side * 0.12, 0.55, side * 0.5, 0.29 }, 0.12, THREAD)
			b:pocket("back", 0, 0.24, 0.6, 0.56, 0.1, light(DENIM, 0.06), { stitch = THREAD, deep = 0.03 })
			b:line("back", { -0.22, 0.28, 0, 0.18, 0.22, 0.28 }, 0.02, 0.15, THREAD)
			b:stitch("out", { side * 0.05, -0.6, side * 0.05, 0.6 }, 0.115, THREAD)
		end,
		lower = function(b, side)
			b:rip("front", 0, 0.3, 0.6, 0.27, 0.19, SKIN, FADED, -4)
			b:rip("front", side * 0.16, -0.12, 0.32, 0.12, 0.19, SKIN, FADED, 9)
			b:stitch("out", { side * 0.05, -0.6, side * 0.05, 0.6 }, 0.185, THREAD)
			b:wrap(-0.63, -0.54, 0.185, light(DENIM, 0.16))
			b:stitch("front", { -0.55, -0.52, 0.55, -0.52 }, 0.195, THREAD, 0.12)
		end,
	})

	Clothes.Feet_RoseRunners = {
		LowerLeg = function(b)
			b:ribs(-0.6, -0.3, 0.05, SNOW, 6)
			b:wrap(-0.38, -0.34, 0.07, ROSE)
		end,
		Foot = function(b)
			b:shoe({ sole = SNOW, tread = PINK, upper = hex("fbd5e0"), toe = hex("f5a6bc"), heel = hex("f5a6bc"), side = SNOW, stripes = ROSE, tongue = SNOW, lace = SNOW, tall = 0.46, thick = 0.2 })
		end,
	}

	Clothes.Back_AlleyTail = {
		LowerTorso = function(b)
			b:tube({ V(0, -0.02, 0.5), V(0.04, -0.3, 0.86), V(0.26, -0.78, 1.14), V(0.74, -1.02, 1.2), V(1.24, -0.82, 1.18), V(1.42, -0.32, 1.12), V(1.18, 0.04, 1.08), V(0.86, -0.1, 1.06) },
				{ 0.2, 0.27, 0.32, 0.35, 0.36, 0.34, 0.3, 0.16 }, FUR, { fur = 0.2, sides = 14, colors = { FUR_DARK, FUR, FUR, FUR, FUR, FUR, FUR_LIGHT, FUR_LIGHT } })
			Tailor.bow(b.list, C(0.1, -0.42, 1.12) * A(0, math.pi, 0), 0.6, PINK, ROSE)
		end,
	}
end

return { Clothes = Clothes, Sleeves = sleeves, Trousers = trousers, Waistband = waistband }
