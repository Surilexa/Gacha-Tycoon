-- What every kind of equipment looks like in the menus, built from blocks like the outfits. The look belongs to the piece
-- alone. What it gives is told by its stat sign (see Glyphs), so two pieces can look different and carry the same sign.
-- Everything is about four blocks tall around the middle, and is looked at from the front, which is -Z.
local Shared = game:GetService("ReplicatedStorage").Shared
local OutfitModels = require(Shared.OutfitModels)
local GameConfig = require(Shared.GameConfig)
local hex = Color3.fromHex

local GearModels = {}
local builders = {} -- [kind id] = function that adds the pieces with put, in the colours c
local LEATHER, LEATHER_DARK, BONE, GLASS = hex("8a5a3a"), hex("5b3825"), hex("f1e8d2"), hex("cfeaff")

-- The metal gets finer with the rarity, and the gems start to glow. Accent is the rarity's own colour.
local METALS = {
	Common = { hex("a9adb8"), hex("6d7080") },
	Uncommon = { hex("c2a071"), hex("7d5f3c") },
	Rare = { hex("c3d0e4"), hex("66789a") },
	Epic = { hex("d6cdf0"), hex("5a4694") },
	Legendary = { hex("ffcf5c"), hex("b57a1e") },
	Mythic = { hex("8a5f6c"), hex("4a2a33") },
}

-- A circle of blocks standing upright. from and to are in degrees, with 0 at the top.
local function hoop(put, count, radius, width, thick, depth, y, color, from, to)
	from, to = from or 0, to or 360
	for index = 0, count - 1 do
		local angle = from + (to - from) * (index + 0.5) / count
		put(width, thick, depth, math.sin(math.rad(angle)) * radius, y + math.cos(math.rad(angle)) * radius, 0, color, -angle)
	end
end

-- A flat point: its foot is in the middle of the wide end, and turn leans it, 0 being straight up.
local function spike(put, x, y, turn, long, wide, depth, color, glow, z)
	local cos, sin = math.cos(math.rad(turn)), math.sin(math.rad(turn))
	for _, side in { -1, 1 } do
		local across, up = side * wide / 4, long / 2
		put(depth, long, wide / 2, x + across * cos - up * sin, y + across * sin + up * cos, z or 0, color, turn, glow, "Wedge", { 0, side * -90, 0 })
	end
end

-- A chain that hangs from both sides and meets at the bottom.
local function chain(put, color)
	for index = -7, 7 do
		local along = math.abs(index) / 7
		put(0.34, 0.34, 0.3, index * 0.22, -0.35 + along ^ 1.8 * 2.2, 0, color, index * 10)
	end
end

function builders.Weapon(put, c) -- a silver blade that is split down the middle
	local silver, violet, light, grip = c.own("b9c0de"), c.own("6f6bb8"), c.own("eef1ff"), c.own("4a5488")
	for _, side in { -1, 1 } do
		put(0.3, 2.5, 0.24, side * 0.27, 0.75, 0, silver, side * -3)
		put(0.12, 2.3, 0.3, side * 0.41, 0.72, 0, light, side * -3)
		put(0.16, 0.95, 0.3, side * 0.1, 1.75, 0, violet, side * 5)
		spike(put, side * 0.12, -0.4, side * -128, 1.35, 0.5, 0.3, silver) -- the guard reaches out and down
		spike(put, side * 0.12, -0.42, side * -128, 0.95, 0.2, 0.38, violet)
	end
	spike(put, 0, 1.85, 0, 1.35, 0.78, 0.24, silver)
	spike(put, 0, 1.8, 0, 0.95, 0.3, 0.32, light)
	put(0.62, 0.62, 0.4, 0, -0.5, 0, silver, 45)
	put(0.36, 0.36, 0.52, 0, -0.5, 0, c.accent, 45, c.glow)
	put(0.28, 1.5, 0.3, 0, -1.55, 0, grip)
	for step = 0, 3 do
		put(0.36, 0.1, 0.36, 0, -1.0 - step * 0.36, 0, violet, 14)
	end
	put(0.44, 0.44, 0.36, 0, -2.4, 0, silver, 45)
	spike(put, 0, -2.4, 180, 0.5, 0.3, 0.3, light)
end

function builders.Sunblade(put, c) -- a golden sword that rises out of half a sun
	local gold, deep, light, red = c.own("e3a62c"), c.own("9a6716"), c.own("ffe28a"), c.own("d0402a")
	put(0.52, 2.5, 0.22, 0, 1.0, 0, gold)
	spike(put, 0, 2.25, 0, 0.95, 0.52, 0.22, gold)
	put(0.16, 2.7, 0.3, 0, 1.1, 0, light)
	hoop(put, 9, 0.86, 0.34, 0.26, 0.34, -0.55, c.own("e8e2cf"), -90, 90)
	for index = -2, 2 do -- the rays
		if index ~= 0 then
			local angle = math.rad(index * 30)
			spike(put, math.sin(angle) * 0.95, -0.55 + math.cos(angle) * 0.95, index * -30, 0.62, 0.24, 0.24, gold)
		end
	end
	for _, side in { -1, 1 } do
		put(1.15, 0.16, 0.26, side * 1.25, -0.55, 0, light)
	end
	put(0.4, 0.94, 0.94, 0, -0.55, -0.05, deep, 0, false, "Cylinder", { 0, 90, 0 })
	put(0.72, 0.72, 0.62, 0, -0.55, -0.1, gold, 0, false, "Ball")
	put(0.4, 0.4, 0.4, 0, -0.55, -0.32, c.accent, 0, c.glow, "Ball")
	put(0.3, 1.8, 0.32, 0, -1.9, 0, red)
	for step = 0, 2 do
		put(0.38, 0.12, 0.38, 0, -1.2 - step * 0.65, 0, gold)
	end
	put(0.5, 0.5, 0.5, 0, -2.95, 0, gold, 0, false, "Ball")
end

function builders.Axe(put, c) -- a black cleaver with a bright edge, torn along its back
	local black, soft, edge, gold = c.own("3b3540"), c.own("65596b"), c.own("ece8ea"), c.own("e2a53a")
	put(0.78, 2.7, 0.26, 0, 0.75, 0, black)
	put(0.62, 0.9, 0.26, -0.12, 2.15, 0, black, 10)
	put(0.2, 3.1, 0.32, 0.46, 0.75, 0, edge)
	put(0.2, 1.05, 0.32, 0.27, 2.6, 0, edge, 24)
	spike(put, 0.05, 2.45, 16, 0.75, 0.55, 0.26, black)
	for _, tear in { { 2.0, 150, 0.9 }, { 1.35, 125, 0.65 }, { 0.55, 60, 0.7 }, { -0.1, 120, 0.65 }, { -0.5, 75, 0.6 } } do
		spike(put, -0.25, tear[1], tear[2], tear[3], 0.42, 0.3, soft)
	end
	for step = 0, 3 do -- cords wound around it
		put(0.86, 0.16, 0.36, -0.03, -0.35 + step * 0.42, 0, soft, if step % 2 == 0 then 24 else -18)
	end
	put(0.4, 0.66, 0.66, 0, 0.3, -0.1, soft, 0, false, "Cylinder", { 0, 90, 0 })
	put(0.5, 0.4, 0.4, 0, 0.3, -0.12, c.accent, 0, c.glow, "Cylinder", { 0, 90, 0 })
	put(0.36, 1.5, 0.34, -0.02, -1.35, 0, c.own("4d4250"))
	for step = 0, 3 do
		put(0.44, 0.1, 0.42, -0.02, -0.85 - step * 0.34, 0, soft, -12)
	end
	put(0.62, 0.34, 0.42, 0.04, -2.2, 0, gold, 18)
	spike(put, 0.05, -2.25, 160, 0.42, 0.5, 0.36, gold)
end

function builders.Comet(put, c) -- a red blade with a golden crescent on top and a small world in a ring below
	local red, bright, gold, light, blue = c.own("c22a1c"), c.own("f0532e"), c.own("e6a132"), c.own("ffd873"), c.own("38b8d8")
	put(0.7, 1.5, 0.26, 0, 1.15, 0, red)
	put(0.3, 1.5, 0.34, 0, 1.15, 0, bright)
	put(0.42, 1.3, 0.28, 0, -0.1, 0, gold)
	for _, side in { -1, 1 } do
		spike(put, side * 0.3, 0.5, side * -168, 0.8, 0.3, 0.28, red)
	end
	for index = -4, 4 do -- the crescent
		local angle = index * 17
		put(0.5, 0.62 - math.abs(index) * 0.13, 0.36, math.sin(math.rad(angle)) * 1.3, 1.05 + math.cos(math.rad(angle)) * 1.3, 0, if math.abs(index) < 2 then light else gold, -angle)
	end
	put(0.42, 0.5, 0.5, 0, 2.15, -0.06, c.accent, 0, c.glow, "Cylinder", { 0, 90, 0 })
	put(1.06, 1.06, 0.9, 0, -0.85, 0, gold, 0, false, "Ball")
	for index = 0, 17 do -- the ring lies tilted around it, behind it on the far side
		local angle = math.rad(index * 20)
		local x, y = math.cos(angle) * 1.45, math.sin(angle) * 0.34
		put(0.52, 0.13, 0.13, x * 0.96 - y * 0.28, -0.85 + x * 0.28 + y * 0.96, math.sin(angle) * 0.9, light, 16 + math.deg(math.atan2(0.34 * math.cos(angle), -1.45 * math.sin(angle))))
	end
	for _, bit in { { -0.62, 0.15, 0.4, 20 }, { -0.85, -0.25, 0.26, 50 }, { 0.6, -0.1, 0.3, 35 } } do
		put(bit[3], bit[3], bit[3], bit[1], bit[2], -0.1, blue, bit[4])
	end
	for _, drop in { { 0.66, 0.35, 0.22 }, { 0.95, 0.05, 0.16 }, { -0.5, 0.6, 0.18 }, { 0.5, 0.75, 0.14 } } do
		put(drop[3], drop[3], drop[3], drop[1], drop[2], -0.1, light, 0, false, "Ball")
	end
	put(0.5, 0.26, 0.4, 0, -1.45, 0, blue)
	put(0.3, 1.1, 0.32, 0, -2.05, 0, c.own("d9d3c8"))
	spike(put, 0, -2.55, 180, 0.5, 0.3, 0.3, gold)
end

function builders.Dagger(put, c) -- a blade as thin as a needle
	local dark, steel, gold, violet = c.own("5a5560"), c.own("eef0f6"), c.own("e0ad3e"), c.own("8a7cc8")
	spike(put, 0, -0.1, 0, 3.3, 0.62, 0.24, dark)
	spike(put, 0.1, -0.1, 0, 3.1, 0.34, 0.32, steel)
	for _, side in { -1, 1 } do
		spike(put, side * 0.1, -0.3, side * -100, 0.75, 0.6, 0.3, steel)
	end
	put(0.72, 0.72, 0.34, 0, -0.3, 0, steel, 45)
	put(0.42, 0.5, 0.5, 0, -0.3, -0.05, dark, 0, false, "Cylinder", { 0, 90, 0 })
	put(0.52, 0.3, 0.3, 0, -0.3, -0.05, c.accent, 0, c.glow, "Cylinder", { 0, 90, 0 })
	put(0.62, 0.62, 0.36, 0, -1.0, 0, gold, 45)
	put(0.3, 0.3, 0.46, 0, -1.0, 0, dark, 45)
	for _, side in { -1, 1 } do
		spike(put, side * 0.2, -1.0, side * -90, 0.5, 0.3, 0.26, gold)
	end
	put(0.4, 0.4, 0.34, 0, -1.55, 0, violet, 45)
	put(0.28, 1.0, 0.3, 0, -2.15, 0, violet)
	put(0.36, 0.1, 0.36, 0, -1.95, 0, steel)
	put(0.36, 0.1, 0.36, 0, -2.35, 0, steel)
	spike(put, 0, -2.7, 180, 0.7, 0.5, 0.34, gold)
	spike(put, 0, -2.7, 0, 0.26, 0.5, 0.34, gold)
end

function builders.Tidesaber(put, c) -- a curved blue blade with a second point beside it
	local blue, deep, pale, dark = c.own("2b93c9"), c.own("1f4f9c"), c.own("d6eefb"), c.own("20304c")
	for step = 0, 6 do -- it bends away and back again
		local along = step / 6
		local x, turn = 0.42 * math.sin(along * math.pi * 0.95), 12 - along * 34
		local wide = 0.66 - along * 0.16
		put(wide, 0.58, 0.24, x, -0.3 + step * 0.44, 0, if step < 2 then deep else blue, -turn)
		put(0.16, 0.58, 0.32, x + wide / 2, -0.3 + step * 0.44, 0, pale, -turn)
	end
	spike(put, 0.05, 2.45, 26, 1.0, 0.54, 0.24, blue)
	spike(put, 0.12, 2.5, 24, 0.85, 0.24, 0.32, pale)
	spike(put, 0.05, 1.85, 118, 0.65, 0.34, 0.2, deep)
	spike(put, -0.35, -0.35, 10, 1.75, 0.5, 0.3, deep) -- the second point
	spike(put, -0.33, -0.35, 10, 1.3, 0.2, 0.38, blue)
	spike(put, 0.1, -0.5, -128, 1.1, 0.5, 0.32, deep)
	spike(put, 0.1, -0.5, -128, 0.75, 0.22, 0.4, pale)
	spike(put, -0.1, -0.5, 150, 0.95, 0.5, 0.32, blue)
	put(0.44, 0.44, 0.5, 0, -0.5, 0, c.accent, 45, c.glow)
	put(0.34, 0.8, 0.32, 0, -1.15, 0, dark, 8)
	put(0.32, 0.8, 0.32, 0.08, -1.8, 0, dark, 6)
	put(0.12, 1.4, 0.38, 0.05, -1.5, 0, blue, 7)
	spike(put, 0.12, -2.1, 188, 0.6, 0.38, 0.32, deep)
end

function builders.Gemblade(put, c) -- a blade cut from one crystal, with golden horns
	local pink, deep, light, gold = c.own("c4258a"), c.own("6f1450"), c.own("ff86cf"), c.own("e8b83e")
	put(0.8, 1.9, 0.3, 0, 0.75, 0, deep)
	spike(put, 0, 1.65, 0, 1.2, 0.8, 0.3, pink)
	put(0.5, 2.0, 0.38, 0, 0.75, 0, pink)
	spike(put, 0.02, 0.2, 0, 2.2, 0.3, 0.46, light)
	for _, side in { -1, 1 } do
		spike(put, side * 0.25, 0.1, side * -28, 1.0, 0.5, 0.32, pink)
		spike(put, side * 0.3, -0.25, side * -62, 0.95, 0.5, 0.36, deep)
		spike(put, side * 0.25, -0.5, side * -80, 0.75, 0.42, 0.4, gold) -- a horn that turns up
		spike(put, side * 0.85, -0.42, side * -42, 0.65, 0.34, 0.4, gold)
	end
	put(0.86, 0.86, 0.44, 0, -0.4, 0, deep, 45)
	for index = 0, 3 do
		spike(put, 0, -0.4, index * 90, 0.62, 0.3, 0.56, gold)
	end
	put(0.36, 0.36, 0.66, 0, -0.4, 0, c.accent, 45, c.glow)
	put(0.32, 1.3, 0.34, 0, -1.55, 0, c.own("cfd2dc"))
	for step = 0, 2 do
		put(0.4, 0.1, 0.4, 0, -1.15 - step * 0.4, 0, c.own("8f94a6"))
	end
	put(0.5, 0.2, 0.42, 0, -2.2, 0, gold)
	spike(put, 0, -2.25, 180, 0.5, 0.44, 0.36, c.own("35b58a"))
end

function builders.Necklace(put, c) -- two rows of diamonds with a great one in the middle and a drop below
	local gem, shade = c.own("f4f8ff"), c.own("b9c9e2")
	hoop(put, 12, 1.62, 0.5, 0.2, 0.24, 0.85, c.own("aeb6c6"), -92, 92)
	for index = -5, 5 do -- the inner row, then the outer one
		local angle = math.rad(180 + index * 19)
		if index ~= 0 then
			put(0.42, 0.42, 0.42, math.sin(angle) * 1.18, 0.95 + math.cos(angle) * 1.12, -0.1, if index % 2 == 0 then gem else shade, 0, false, "Ball")
		end
	end
	for index = -7, 7 do
		local angle = math.rad(180 + index * 13.5)
		put(0.5, 0.5, 0.5, math.sin(angle) * 1.86, 0.85 + math.cos(angle) * 1.82, 0, if index % 2 == 0 then shade else gem, 0, false, "Ball")
	end
	for step = 0, 2 do -- cut stones between the rows
		put(0.52, 0.32, 0.4, 0, -0.1 - step * 0.38, -0.2, if step == 1 then shade else gem)
	end
	put(1.06, 1.06, 0.5, 0, -1.4, -0.2, shade)
	put(0.76, 0.76, 0.62, 0, -1.4, -0.24, gem, 0, c.glow)
	put(0.5, 0.5, 0.66, 0, -1.4, -0.26, c.accent, 45, c.glow)
	put(0.26, 0.26, 0.26, 0, -2.04, -0.2, gem, 0, false, "Ball")
	put(0.52, 0.52, 0.46, 0, -2.58, -0.2, gem, 0, c.glow, "Ball")
	spike(put, 0, -2.5, 0, 0.42, 0.42, 0.36, gem, c.glow, -0.2)
end

function builders.Pendant(put, c) -- a broad golden collar with rubies and little bells
	local gold, deep, light, ruby = c.own("eaa52a"), c.own("a96a14"), c.own("ffd56e"), c.own("d8202c")
	hoop(put, 15, 1.72, 0.56, 0.72, 0.3, 0.75, gold, 72, 288)
	hoop(put, 15, 2.02, 0.6, 0.14, 0.4, 0.75, light, 72, 288)
	hoop(put, 13, 1.4, 0.5, 0.14, 0.4, 0.75, light, 72, 288)
	for index = -5, 5 do -- a row of beads, with a ruby here and there
		local angle = math.rad(180 + index * 19)
		local red = index % 3 == 0 and index ~= 0
		put(0.34, 0.34, 0.34, math.sin(angle) * 1.7, 0.75 + math.cos(angle) * 1.7, -0.18, if red then ruby else deep, 0, red and c.glow, "Ball")
	end
	for _, side in { -1, 1 } do
		spike(put, side * 1.68, 1.15, 0, 0.7, 0.66, 0.26, gold)
		for step = 0, 2 do -- bells along the lower edge
			local x, y = side * (0.98 + step * 0.36), -1.42 + step * 0.32
			put(0.08, 0.34, 0.08, x, y, 0, deep)
			spike(put, x, y - 0.5, 0, 0.42, 0.34, 0.3, light)
		end
	end
	-- The plate in the middle.
	put(0.4, 1.7, 1.7, 0, -1.2, -0.1, deep, 0, false, "Cylinder", { 0, 90, 0 })
	put(0.5, 1.46, 1.46, 0, -1.2, -0.12, gold, 0, false, "Cylinder", { 0, 90, 0 })
	for petal = 0, 7 do
		spike(put, 0, -1.2, petal * 45, 0.66, 0.34, 0.24, light, false, -0.36)
	end
	put(0.5, 0.5, 0.5, 0, -1.2, -0.5, ruby, 0, c.glow, "Ball")
	spike(put, 0, -1.82, 180, 0.5, 0.9, 0.3, gold)
	put(0.3, 0.3, 0.3, 0, -2.2, -0.12, ruby, 0, c.glow, "Ball")
	spike(put, 0, -2.75, 0, 0.5, 0.42, 0.3, light)
end

function builders.Choker(put, c) -- an eye that never closes, on black chains
	local iron, dark, white = c.own("9a8fa3"), c.own("574b62"), hex("f2ecf6")
	for index = -6, 6 do
		local along = index / 6
		local turn = index * 9
		put(0.42, if index % 2 == 0 then 0.3 else 0.16, 0.24, along * 1.95, 0.62 + 1.5 * along ^ 2, 0, iron, turn)
		if math.abs(index) < 6 and index ~= 0 then
			put(0.32, 0.17, 0.2, along * 1.9, -0.2 + 1.7 * along ^ 2 + 0.35 * (1 - math.abs(along)), 0.15, dark, turn)
		end
	end
	for index = -5, 5 do -- torn feathers behind the eye
		local long = if index % 2 == 0 then 2.25 else 1.8
		spike(put, index * 0.17, -0.7, 180 + index * 13, long, 0.6, 0.12, if index % 2 == 0 then dark else dark:Lerp(c.accent, 0.35), false, 0.25)
	end
	for index = 0, 7 do -- thorns around it
		spike(put, math.sin(math.rad(index * 45)) * 0.8, -0.8 + math.cos(math.rad(index * 45)) * 0.8, -index * 45, 0.6, 0.3, 0.24, iron)
	end
	put(0.4, 1.86, 1.86, 0, -0.8, -0.05, iron, 0, false, "Cylinder", { 0, 90, 0 })
	put(0.5, 1.54, 1.54, 0, -0.8, -0.1, white, 0, false, "Cylinder", { 0, 90, 0 })
	put(0.6, 1.0, 1.0, 0, -0.8, -0.12, hex("7a35c8"), 0, c.glow, "Cylinder", { 0, 90, 0 })
	put(0.7, 0.46, 0.46, 0, -0.8, -0.14, hex("120d18"), 0, false, "Cylinder", { 0, 90, 0 })
	put(0.2, 0.2, 0.1, -0.22, -0.56, -0.5, white, 0, true, "Ball")
	put(0.34, 0.34, 0.3, 0, -1.92, -0.15, c.accent, 45, c.glow)
	spike(put, 0, -2.05, 180, 0.8, 0.32, 0.26, iron, false, -0.15)
end

function builders.Amulet(put, c) -- a silver star between two wings
	local silver, shade, light = c.own("cfd6e4"), c.own("8b95ab"), c.own("f7f9ff")
	for index = -9, 9 do
		if math.abs(index) > 4 then -- thick links down to the wings
			local angle = math.rad(180 + index * 14.5)
			put(0.5, if index % 2 == 0 then 0.42 else 0.26, 0.3, math.sin(angle) * 1.7, 0.75 + math.cos(angle) * 1.6, 0, if index % 2 == 0 then silver else shade, index * 14.5)
		end
	end
	for _, side in { -1, 1 } do
		for feather = 0, 4 do
			spike(put, side * (0.75 - feather * 0.03), -0.75 + feather * 0.17, -side * (72 - feather * 13), 1.5 - feather * 0.14, 0.44, 0.2, if feather % 2 == 0 then shade else silver, false, 0.1 - feather * 0.05)
		end
	end
	for index = 0, 7 do -- short points behind the long ones
		spike(put, 0, -1, index * 45 + 22.5, 0.85, 0.42, 0.24, shade, false, 0.02)
	end
	for index = 0, 7 do
		spike(put, 0, -1, index * 45, if index % 4 == 0 then 1.4 elseif index % 2 == 0 then 1.05 else 0.95, 0.56, 0.34, if index % 2 == 0 then light else silver, false, -0.14)
	end
	for index = 0, 7 do
		put(0.24, 0.24, 0.24, math.sin(math.rad(index * 45 + 22.5)) * 0.52, -1 + math.cos(math.rad(index * 45 + 22.5)) * 0.52, -0.36, light, 0, false, "Ball")
	end
	put(0.72, 0.72, 0.6, 0, -1, -0.4, c.accent, 0, c.glow, "Ball")
end

function builders.Ring(put, c) -- a silver ring with a small sword laid across it
	local silver, dark, steel, light = c.own("a9a9ae"), c.own("5a5960"), c.own("9cc4d2"), c.own("d9f1f7")
	hoop(put, 18, 1.45, 0.56, 0.34, 0.6, -0.35, silver)
	hoop(put, 9, 1.72, 0.44, 0.18, 0.7, -0.35, dark, -95, 95)
	for _, side in { -1, 1 } do -- curls on the shoulders
		for curl = 0, 1 do
			local angle = math.rad(side * (38 + curl * 34))
			put(0.5, 0.62 - curl * 0.12, 0.62 - curl * 0.12, math.sin(angle) * 1.5, -0.35 + math.cos(angle) * 1.5, -0.2, silver, 0, false, "Cylinder", { 0, 90, 0 })
			put(0.6, 0.3 - curl * 0.06, 0.3 - curl * 0.06, math.sin(angle) * 1.5, -0.35 + math.cos(angle) * 1.5, -0.22, dark, 0, false, "Cylinder", { 0, 90, 0 })
		end
	end
	-- The sword, point down.
	put(0.64, 2.5, 0.24, 0, -0.45, -0.75, steel)
	spike(put, 0, -1.7, 180, 0.95, 0.64, 0.24, steel, false, -0.75)
	put(0.16, 2.6, 0.34, 0, -0.55, -0.75, if c.glow then c.accent else light, 0, c.glow)
	put(1.5, 0.34, 0.4, 0, 0.92, -0.75, steel)
	for _, side in { -1, 1 } do
		put(0.34, 0.34, 0.42, side * 0.75, 0.92, -0.75, light, 45)
	end
	put(0.28, 0.95, 0.3, 0, 1.5, -0.75, dark)
	put(0.44, 0.44, 0.4, 0, 2.1, -0.75, c.accent, 45, c.glow)
end

function builders.Signet(put, c) -- blue crystal points in a bronze frame, on a dark thorny ring
	local dark, soft, bronze, blue, bright = c.own("4b5270"), c.own("7780a0"), c.own("b98a68"), c.own("2a5fd0"), c.own("7db4ff")
	hoop(put, 16, 1.25, 0.56, 0.36, 0.6, -1.05, dark)
	for _, angle in { 48, 80, 112 } do -- leaves of iron up the sides
		for _, side in { -1, 1 } do
			local turn = math.rad(side * angle)
			spike(put, math.sin(turn) * 1.3, -1.05 + math.cos(turn) * 1.3, -side * (angle - 62), 0.95, 0.42, 0.4, soft)
		end
	end
	for _, point in { { 0.55, 0.35, -42, 1.75, 0.7 }, { -0.55, 0.35, 42, 1.75, 0.7 }, { 0.5, 0.2, -84, 1.3, 0.6 }, { -0.5, 0.2, 84, 1.3, 0.6 } } do
		spike(put, point[1] * 0.6, point[2], point[3], point[4], point[5], 0.4, bronze, false, -0.15)
		spike(put, point[1] * 0.6, point[2], point[3], point[4] - 0.3, point[5] - 0.2, 0.52, blue, false, -0.18)
	end
	-- The great crystal: a long point up and a shorter one down.
	spike(put, 0, 0.4, 0, 2.3, 1.3, 0.5, bronze, false, -0.4)
	spike(put, 0, 0.4, 180, 1.7, 1.3, 0.5, bronze, false, -0.4)
	spike(put, 0, 0.42, 0, 1.85, 0.98, 0.62, blue, c.glow, -0.42)
	spike(put, 0, 0.38, 180, 1.3, 0.98, 0.62, bright, c.glow, -0.42)
	spike(put, 0.05, 0.4, 0, 1.2, 0.36, 0.72, if c.glow then c.accent else bright, c.glow, -0.44)
end

function builders.Band(put, c) -- iron claws that hold an emerald
	local iron, dark, tip, gem, bright = c.own("827c76"), c.own("55504b"), c.own("d2ccc0"), hex("1f9a63"), hex("5fe3a4")
	for index = 0, 11 do -- a band of plates, like a tail
		local angle = 70 + index * 20
		put(0.52, 0.5, 0.66, math.sin(math.rad(angle)) * 1.3, -1.0 + math.cos(math.rad(angle)) * 1.3, 0, if index % 2 == 0 then iron else dark, -angle)
	end
	put(0.7, 2.5, 2.5, 0, 0.6, 0.1, dark, 0, false, "Cylinder", { 0, 90, 0 })
	put(1.9, 1.9, 1.5, 0, 0.6, -0.2, gem, 0, c.glow, "Ball")
	put(0.7, 0.7, 0.5, -0.3, 0.95, -0.8, bright, 0, c.glow, "Ball")
	for _, angle in { 28, 72, 118, 242, 288, 332 } do -- each finger bends over the edge and points at the middle
		local x, y = math.sin(math.rad(angle)), math.cos(math.rad(angle))
		put(0.5, 0.62, 0.7, x * 1.5, 0.6 + y * 1.5, -0.1, iron, -angle)
		put(0.44, 0.5, 0.6, x * 1.16, 0.6 + y * 1.16, -0.62, dark, -angle)
		spike(put, x * 0.98, 0.6 + y * 0.98, 180 - angle, 0.62, 0.4, 0.34, tip, false, -0.95)
	end
	put(0.4, 0.4, 0.4, 0, -2.3, -0.3, c.accent, 45, c.glow)
end

function builders.Plume(put, c) -- a golden ring with a pair of raised wings
	local gold, deep, light = c.own("dba53c"), c.own("8f6420"), c.own("ffe08c")
	hoop(put, 18, 1.12, 0.46, 0.42, 0.7, -0.75, gold)
	hoop(put, 16, 0.86, 0.38, 0.14, 0.8, -0.75, light)
	hoop(put, 16, 1.38, 0.52, 0.12, 0.6, -0.75, deep)
	for _, side in { -1, 1 } do
		for feather = 0, 5 do -- the longest one stands highest
			local long = 3.1 - feather * 0.36
			spike(put, side * (0.95 + feather * 0.05), -1.0 - feather * 0.1, -side * (10 + feather * 12), long, 0.62, 0.24, if feather % 2 == 0 then gold else deep:Lerp(gold, 0.45), false, -0.35 + feather * 0.07)
			spike(put, side * (0.95 + feather * 0.05), -0.8 - feather * 0.1, -side * (10 + feather * 12), long - 0.6, 0.18, 0.34, light, false, -0.35 + feather * 0.07)
		end
	end
	put(0.7, 0.7, 0.6, 0, -1.95, -0.3, deep, 45)
	put(0.46, 0.46, 0.7, 0, -1.95, -0.34, c.accent, 45, c.glow)
end

function builders.Whirl(put, c) -- copper wire wound into a whirl
	local copper, deep, light = c.own("b5673f"), c.own("5e2c1a"), c.own("eda679")
	hoop(put, 16, 1.2, 0.54, 0.3, 0.7, -1.15, copper)
	hoop(put, 16, 1.46, 0.6, 0.12, 0.5, -1.15, deep)
	put(0.5, 3.1, 3.1, 0, 0.45, 0, deep, 0, false, "Cylinder", { 0, 90, 0 })
	for arm = 0, 2 do -- three wires that run from the middle to the edge
		for step = 0, 15 do
			local along = (step / 15) ^ 0.75
			local angle = arm * 120 + along * 270
			local out = 0.3 + along * 1.2
			local x, y = math.sin(math.rad(angle)) * out, 0.45 + math.cos(math.rad(angle)) * out
			local turn = math.deg(math.atan2(1.2 / math.rad(270), out)) - angle -- along the wire
			put(0.26 + along * 0.34, 0.2 + along * 0.14, 0.5, x, y, -0.3 - (1 - along) * 0.3, if arm == 1 then light else copper, turn)
		end
	end
	put(0.5, 0.5, 0.5, 0, 0.45, -0.7, c.accent, 0, c.glow, "Ball")
end

-- A cut stone with flat sides: long points up and down, and lighter faces in front.
local function crystal(put, x, y, turn, wide, up, down, color, light, glow, z)
	z = z or 0
	spike(put, x, y, turn, up, wide, 0.6, color, glow, z)
	spike(put, x, y, turn + 180, down, wide, 0.6, color, glow, z)
	spike(put, x, y, turn, up * 0.6, wide * 0.5, 0.72, light, glow, z)
	spike(put, x, y, turn + 180, down * 0.45, wide * 0.5, 0.72, color:Lerp(light, 0.5), glow, z)
end

function builders.Charm(put, c) -- a leaf of silver vines around a moonstone
	local silver, dark, blue, pale = c.own("c3c5ca"), c.own("6d7078"), c.own("4d8fe0"), c.own("cfe6ff")
	put(1.5, 1.5, 0.16, 0, 0.2, 0.1, dark, 45)
	spike(put, 0, 0.2, 180, 2.3, 1.7, 0.16, dark, false, 0.1)
	for _, side in { -1, 1 } do
		spike(put, side * 0.5, 0.35, side * -66, 1.5, 0.75, 0.3, silver) -- leaves to both sides
		spike(put, side * 0.55, 0.42, side * -66, 1.05, 0.34, 0.38, dark)
		put(0.22, 1.5, 0.34, side * 0.6, 1.05, 0, silver, side * 42)
		put(0.22, 1.3, 0.34, side * 0.78, -0.5, 0, silver, side * -24)
		put(0.22, 1.2, 0.34, side * 0.36, -1.45, 0, silver, side * -26)
		for _, curl in { { 0.62, -0.42, 0.62 }, { 0.3, -1.05, 0.48 }, { 0.42, 1.1, 0.42 } } do
			put(0.4, curl[3], curl[3], side * curl[1], curl[2], -0.05, silver, 0, false, "Cylinder", { 0, 90, 0 })
			put(0.5, curl[3] * 0.5, curl[3] * 0.5, side * curl[1], curl[2], -0.05, dark, 0, false, "Cylinder", { 0, 90, 0 })
		end
	end
	spike(put, 0, 1.35, 0, 1.0, 0.6, 0.34, silver)
	spike(put, 0.05, -1.7, 190, 0.8, 0.34, 0.34, silver)
	put(1.16, 1.5, 0.5, 0, 0.3, -0.12, silver, 0, false, "Ball")
	put(0.9, 1.22, 0.62, 0, 0.3, -0.2, blue, 0, c.glow, "Ball")
	put(0.4, 0.5, 0.3, -0.12, 0.52, -0.42, pale, 0, true, "Ball")
	put(0.3, 0.3, 0.44, 0, 1.4, 0, c.accent, 45, c.glow)
end

function builders.Phoenix(put, c) -- a bird of fire with raised wings
	local orange, deep, light, red = c.own("f0882a"), c.own("b8480f"), c.own("ffc558"), c.own("e02a1c")
	for _, side in { -1, 1 } do
		for feather = 0, 6 do -- the wing opens like a fan
			local tint = if feather % 3 == 0 then light elseif feather % 3 == 1 then orange else deep
			spike(put, side * (0.45 + feather * 0.06), 0.35 - feather * 0.13, side * -(22 + feather * 10), 2.6 - feather * 0.2, 0.52, 0.2, tint, false, 0.14 - feather * 0.05)
		end
		spike(put, side * 0.35, 0.1, side * -46, 1.3, 0.7, 0.4, orange, false, -0.12)
		for tail = 0, 2 do
			spike(put, side * (0.1 + tail * 0.12), -0.65, 180 + side * (6 + tail * 15), 1.9 - tail * 0.35, 0.44, 0.24, if tail == 1 then light elseif tail == 0 then orange else deep, false, tail * 0.08)
		end
	end
	put(1.0, 1.5, 0.6, 0, -0.1, -0.05, orange, 0, false, "Ball")
	put(0.42, 0.8, 0.42, 0, 0.85, -0.05, orange, -8)
	put(0.56, 0.5, 0.5, 0.08, 1.35, -0.05, orange, 0, false, "Ball")
	spike(put, 0.22, 1.36, -112, 0.5, 0.26, 0.24, light)
	for index = 0, 2 do -- its crest
		spike(put, 0, 1.45, 8 + index * 24, 0.75 - index * 0.12, 0.2, 0.2, if index == 1 then light else deep)
	end
	put(0.14, 0.14, 0.14, 0.16, 1.42, -0.3, hex("3a1206"))
	put(0.84, 1.14, 0.5, 0, -0.1, -0.22, light, 0, false, "Ball")
	put(0.64, 0.92, 0.6, 0, -0.1, -0.3, red, 0, c.glow, "Ball")
	put(0.24, 0.24, 0.24, 0, -0.1, -0.62, c.accent, 45, c.glow)
end

function builders.Banner(put, c) -- a crest of silver thorns with a red gem
	local silver, dark, light, red = c.own("b4aeac"), c.own("5e5a5c"), c.own("dedada"), c.own("dd2a1a")
	hoop(put, 8, 0.32, 0.28, 0.16, 0.24, 2.05, silver)
	spike(put, 0, 0.6, 180, 2.8, 1.5, 0.24, dark, false, 0.1)
	for _, side in { -1, 1 } do
		spike(put, side * 0.12, 0.9, side * -14, 1.05, 0.44, 0.34, silver)
		spike(put, side * 0.35, 0.95, side * -118, 1.35, 0.6, 0.34, silver)
		spike(put, side * 0.4, 0.35, side * -72, 1.05, 0.5, 0.3, light)
		spike(put, side * 0.95, 0.75, 180 + side * 12, 1.5, 0.46, 0.34, silver)
		spike(put, side * 0.5, 0.0, 180 + side * -14, 1.7, 0.46, 0.36, light, false, -0.05)
		spike(put, side * 0.3, -0.8, side * -140, 0.75, 0.36, 0.3, silver)
	end
	spike(put, 0, -0.4, 180, 2.0, 0.5, 0.44, silver, false, -0.06)
	put(0.98, 0.98, 0.4, 0, 0.55, -0.1, dark, 45)
	spike(put, 0, 0.55, 0, 0.85, 0.86, 0.5, silver, false, -0.12)
	spike(put, 0, 0.55, 180, 0.85, 0.86, 0.5, silver, false, -0.12)
	crystal(put, 0, 0.55, 0, 0.6, 0.62, 0.62, red, c.own("ff8a5c"), c.glow, -0.16)
	put(0.3, 0.3, 0.4, 0, -0.65, -0.15, c.accent, 45, c.glow)
end

function builders.Skull(put, c) -- a horned skull that bites on a ruby
	local bone, dark, horn, red = c.own("b9ab93"), c.own("4a4138"), c.own("7d6c58"), c.own("d01c20")
	for _, side in { -1, 1 } do
		for step = 0, 5 do -- the horns swing out and curl back in
			local along = step / 5
			local angle = math.rad(-40 + along * 140)
			local size = 0.66 - along * 0.5
			put(0.44, size, size, side * (0.6 + math.cos(angle) * 0.55), 1.3 + math.sin(angle) * 0.85, 0, if step % 2 == 0 then horn else dark:Lerp(horn, 0.5), side * (math.deg(angle) + 90))
		end
		for fin = 0, 2 do
			spike(put, side * 0.65, 0.45 - fin * 0.2, side * -(62 + fin * 24), 0.95 - fin * 0.18, 0.34, 0.2, horn, false, 0.1)
		end
	end
	put(1.6, 1.36, 0.9, 0, 0.8, 0, bone, 0, false, "Ball")
	put(1.16, 0.6, 0.7, 0, 0.2, -0.05, bone)
	put(0.72, 0.4, 0.66, 0, -0.1, -0.08, bone)
	for _, side in { -1, 1 } do
		put(0.46, 0.36, 0.3, side * 0.34, 0.55, -0.4, hex("1d1614"), side * 16)
		put(0.16, 0.16, 0.2, side * 0.32, 0.52, -0.5, c.accent, 45, true)
		put(0.56, 0.16, 0.34, side * 0.34, 0.8, -0.42, horn, side * 20)
		spike(put, side * 0.3, -0.2, 180, 0.5, 0.2, 0.24, bone, false, -0.4)
	end
	spike(put, 0, 0.15, 0, 0.3, 0.24, 0.2, hex("1d1614"), false, -0.4)
	spike(put, 0, -0.65, 180, 1.75, 1.7, 0.4, horn, false, 0)
	spike(put, 0, -0.75, 0, 0.6, 1.7, 0.4, horn, false, 0)
	spike(put, 0, -0.68, 180, 1.4, 1.36, 0.54, red, c.glow, -0.04)
	put(1.0, 0.36, 0.54, 0, -0.52, -0.04, red, 0, c.glow)
	spike(put, 0, -0.68, 180, 0.85, 0.6, 0.66, c.own("ff6a60"), c.glow, -0.06)
end

function builders.Star(put, c) -- a silver tree with a clear drop below
	local bark, leaf, light, glass = c.own("9a9ca2"), c.own("cfd2d8"), c.own("f0f2f6"), c.own("dfeaf4")
	hoop(put, 8, 0.24, 0.22, 0.14, 0.2, 2.2, bark)
	put(0.42, 1.2, 0.36, 0, 0.35, 0, bark)
	put(0.28, 0.9, 0.3, 0.05, 1.2, 0, bark, 6)
	for _, side in { -1, 1 } do
		put(0.26, 1.2, 0.28, side * 0.45, 0.95, 0, bark, side * -48)
		put(0.22, 1.1, 0.26, side * 1.05, 0.95, 0, bark, side * -82)
		put(0.2, 0.9, 0.24, side * 0.65, 1.45, 0, bark, side * -28)
		spike(put, side * 0.1, 0.0, side * -128, 0.7, 0.24, 0.26, bark)
	end
	for index, at in { { -1.75, 0.8 }, { -1.45, 1.3 }, { -1.0, 1.65 }, { -0.5, 1.9 }, { 0, 1.75 }, { 0.5, 1.95 }, { 1.0, 1.65 }, { 1.45, 1.3 }, { 1.75, 0.8 }, { -1.3, 0.55 }, { 1.3, 0.55 }, { -0.75, 1.2 }, { 0.75, 1.2 } } do
		put(0.5, 0.5, 0.42, at[1], at[2], -0.1, if index % 3 == 0 then light else leaf, 0, false, "Ball")
		put(0.3, 0.3, 0.36, at[1] + 0.22, at[2] - 0.18, 0.05, bark, 0, false, "Ball")
	end
	put(0.44, 0.24, 0.4, 0, -0.35, 0, leaf)
	put(1.36, 1.36, 0.8, 0, -1.5, 0, glass, 0, c.glow, "Ball")
	spike(put, 0, -1.3, 0, 1.0, 1.2, 0.66, glass, c.glow)
	put(0.66, 0.66, 0.4, 0, -1.5, -0.3, light, 45, c.glow)
	put(0.36, 0.36, 0.4, 0, -1.5, -0.38, c.accent, 45, c.glow)
end

function builders.Crescent(put, c) -- a moon of open silver with a violet crystal
	local silver, dark, violet, pale = c.own("c0c2c8"), c.own("5c5f68"), c.own("a02fd8"), c.own("e29bff")
	for index = 0, 13 do
		local along = index / 13
		local angle = 95 + along * 260
		local wide = 0.16 + 0.8 * math.sin(math.rad(along * 180))
		local out = 1.75 - wide / 2
		local x, y = math.sin(math.rad(-angle)) * out, math.cos(math.rad(-angle)) * out
		put(0.76, wide, 0.3, x, y, 0, silver, angle)
		if wide > 0.5 then -- holes in the silver
			put(0.4, wide * 0.52, wide * 0.52, x, y, -0.02, dark, 0, false, "Cylinder", { 0, 90, 0 })
			put(0.46, wide * 0.2, wide * 0.2, x, y, -0.02, silver, 0, false, "Cylinder", { 0, 90, 0 })
		end
	end
	crystal(put, -0.6, -0.95, 24, 0.46, 0.95, 0.5, violet, pale, c.glow, -0.05)
	put(0.76, 1.6, 0.6, 0.25, -0.2, -0.2, violet, 0, c.glow)
	put(0.36, 1.6, 0.72, 0.25, -0.2, -0.2, pale, 0, c.glow)
	spike(put, 0.25, 0.6, 0, 0.75, 0.76, 0.6, violet, c.glow, -0.2)
	spike(put, 0.25, -1.0, 180, 1.05, 0.76, 0.6, violet, c.glow, -0.2)
	put(0.62, 0.1, 0.1, -0.58, 1.68, 0, silver) -- a star hangs from the tip
	put(0.07, 0.9, 0.07, -0.85, 1.28, 0, silver)
	for index = 0, 4 do
		spike(put, -0.85, 0.72, index * 72, 0.42, 0.26, 0.18, c.accent, c.glow)
	end
end

function builders.Eye(put, c) -- the eye of a dragon
	local bronze, dark, light, orange = c.own("a08a5c"), c.own("4c3f28"), c.own("d3bd86"), c.own("f07a1c")
	spike(put, 0, 0, 90, 2.0, 1.7, 0.3, dark)
	spike(put, 0, 0, -90, 2.0, 1.7, 0.3, dark)
	put(1.5, 1.5, 0.7, 0, 0, -0.1, orange, 0, c.glow, "Ball")
	put(0.9, 1.0, 0.5, 0, 0, -0.3, c.own("ffb53c"), 0, c.glow, "Ball")
	spike(put, 0, 0, 0, 0.66, 0.28, 0.3, hex("1a0d06"), false, -0.55)
	spike(put, 0, 0, 180, 0.66, 0.28, 0.3, hex("1a0d06"), false, -0.55)
	put(0.16, 0.16, 0.1, -0.26, 0.28, -0.62, hex("fff4dc"), 0, true, "Ball")
	for index = -4, 4 do -- the lids, and the scales that stand up behind them
		local along = index / 4
		local x, high = along * 1.75, 0.82 * (1 - along ^ 2)
		put(0.56, 0.3, 0.56, x, high + 0.05, -0.2, if index % 2 == 0 then bronze else light, -along * 40)
		put(0.56, 0.26, 0.52, x, -high - 0.02, -0.2, if index % 2 == 0 then light else bronze, along * 40)
		if index > -4 then
			spike(put, x, high + 0.1, -18 - along * 28, 0.95 - math.abs(along) * 0.35, 0.5, 0.26, if index % 2 == 0 then light else bronze)
		end
		if math.abs(index) < 4 then
			spike(put, x, -high, 180 - along * 30, 0.42, 0.4, 0.26, bronze)
		end
	end
	spike(put, 1.6, 0.05, -98, 0.9, 0.4, 0.34, bronze)
	spike(put, -1.6, 0.0, 104, 0.8, 0.4, 0.34, bronze)
	put(0.36, 0.36, 0.5, 0, -1.05, -0.15, c.accent, 45, c.glow)
end

function builders.Talon(put, c) -- a dragon's foot closed around an emerald
	local scale, dark, claw, green = c.own("a5a19c"), c.own("625e5c"), c.own("e4ded2"), c.own("1fa04a")
	for row = 0, 4 do -- scales up the leg
		for side = -1, 1 do
			put(0.5, 0.56, 0.42, side * (0.42 - row * 0.04), 0.35 + row * 0.38, if side == 0 then -0.2 else 0, if (row + side) % 2 == 0 then scale else dark, 45)
		end
	end
	for index = -2, 2 do -- spines on top
		spike(put, index * 0.2, 1.95, index * -14, 0.95 - math.abs(index) * 0.16, 0.34, 0.26, if index % 2 == 0 then scale else dark)
	end
	put(1.7, 2.0, 1.1, 0, -1.0, 0, green, 0, c.glow, "Ball")
	spike(put, 0, -1.0, 180, 1.25, 1.2, 0.8, green, c.glow)
	put(0.66, 0.66, 0.4, 0.1, -1.05, -0.45, c.own("7df0a0"), 45, c.glow)
	for index = -1, 1 do -- three toes, each ending in a claw
		local x = index * 0.72
		put(0.5, 0.6, 0.6, x * 0.8, -0.05, -0.35, scale, index * 24)
		put(0.44, 0.5, 0.56, x, -0.5, -0.5, dark, index * 8)
		spike(put, x, -0.65, 180 - index * -14, 0.95, 0.38, 0.32, claw, false, -0.6)
	end
	put(0.3, 0.3, 0.3, 0, 0.35, -0.5, c.accent, 45, c.glow)
end

function builders.Dragonheart(put, c) -- a dragon that sleeps around a heart of ice
	local scale, dark, light, blue, pale = c.own("aeb2b8"), c.own("646971"), c.own("dfe3e8"), c.own("1fb4cc"), c.own("a8f4ff")
	-- The heart.
	for _, side in { -1, 1 } do
		put(1.15, 1.15, 0.8, side * 0.45, 0.05, 0, blue, 0, c.glow, "Ball")
	end
	put(1.2, 1.2, 0.66, 0, -0.3, 0, blue, 45, c.glow)
	spike(put, 0, -0.4, 180, 1.35, 1.5, 0.6, blue, c.glow)
	spike(put, -0.3, -0.1, 180, 0.85, 0.5, 0.76, pale, c.glow)
	spike(put, 0.35, 0.1, 180, 0.55, 0.36, 0.84, pale, c.glow)
	-- The body goes round it.
	hoop(put, 14, 1.36, 0.62, 0.36, 0.6, -0.25, scale, 40, 330)
	hoop(put, 14, 1.55, 0.46, 0.14, 0.5, -0.25, dark, 40, 330)
	for _, side in { -1, 1 } do
		for feather = 0, 4 do -- wings that hang down both sides
			spike(put, side * (0.85 + feather * 0.13), 1.3 - feather * 0.12, side * -(88 + feather * 21), 1.35 + feather * 0.3, 0.56, 0.22, if feather % 2 == 0 then light else dark:Lerp(scale, 0.5), false, -0.2 - feather * 0.07)
		end
		put(0.3, 1.0, 0.4, side * 0.75, 1.15, 0, scale, side * -62)
	end
	for index = 0, 2 do
		spike(put, 0.15 + index * 0.3, 1.55 - index * 0.06, 25 - index * 30, 0.8, 0.3, 0.24, dark)
	end
	put(0.9, 0.7, 0.8, 0.2, 1.3, -0.35, scale, -14) -- its head rests on the heart
	spike(put, 0.05, 1.15, 165, 1.0, 0.62, 0.6, light, false, -0.5)
	for _, side in { -1, 1 } do
		put(0.16, 0.16, 0.16, 0.2 + side * 0.24, 1.32, -0.78, c.accent, 45, true)
	end
	spike(put, 0.4, -1.85, -118, 0.9, 0.36, 0.36, scale)
end

-- A hand with the fingers up. thumb is where the thumb goes.
local function hand(put, color, dark, cuff)
	put(1.7, 1.5, 0.6, 0, -0.2, 0, color)
	for index, long in { 0.9, 1.2, 1.3, 1 } do
		put(0.36, long, 0.5, -1.06 + index * 0.43, 0.5 + long / 2, 0, color)
	end
	put(0.4, 1.1, 0.5, 1.15, 0.1, 0, color, -32)
	put(1.5, 0.5, 0.62, 0, -1.1, 0, dark)
	put(2, 0.9, 0.8, 0, -1.65, 0, cuff)
end

function builders.Gloves(put, c) -- fighting gloves with claws
	hand(put, LEATHER, LEATHER_DARK, c.dark)
	for index = 1, 4 do
		put(0.42, 0.3, 0.6, -1.06 + index * 0.43, 0.62, -0.1, c.metal)
	end
	put(0.7, 0.7, 0.8, 0, -0.2, 0, c.accent, 45, c.glow)
	put(2.1, 0.2, 0.9, 0, -1.3, 0, c.accent)
end

function builders.Gauntlets(put, c) -- an armoured fist
	put(2, 1.7, 1, 0, 0.7, 0, c.metal)
	for index = 1, 4 do
		put(0.44, 0.7, 0.6, -1.22 + index * 0.49, 0.75, -0.45, c.metal:Lerp(Color3.new(1, 1, 1), 0.2))
		put(0.32, 0.32, 0.4, -1.22 + index * 0.49, 1.6, -0.2, c.accent, 45, c.glow)
	end
	put(1.2, 0.5, 0.6, 0.4, 0.1, -0.6, c.dark, 12)
	put(1.7, 0.8, 0.9, 0, -0.5, 0, c.dark)
	put(2.2, 0.6, 1.2, 0, -1, 0, c.metal)
	put(2.5, 0.7, 1.3, 0, -1.6, 0, c.metal)
	put(2.6, 0.18, 1.4, 0, -1.3, 0, c.accent)
end

function builders.Wraps(put, c) -- bandages with a feather
	hand(put, BONE, BONE:Lerp(LEATHER, 0.35), BONE:Lerp(LEATHER, 0.2))
	for index = 0, 2 do
		put(1.86, 0.22, 0.8, 0, -1.2 + index * 0.6, 0, c.accent, if index % 2 == 0 then 13 else -13)
	end
	put(2.1, 0.2, 0.9, 0, -1.7, 0, c.accent, -5)
	-- The feather.
	put(0.14, 2.8, 0.14, 1.2, 0.3, -0.5, c.dark, -14)
	for index = 0, 3 do
		put(0.7, 0.52, 0.12, 1.1 + index * 0.14, 0 + index * 0.5, -0.55, c.accent:Lerp(Color3.new(1, 1, 1), 0.45), 24 - index * 5)
	end
end

function builders.Mittens(put, c) -- gloves sewn with spells
	hand(put, c.dark, c.metal, c.accent:Lerp(Color3.new(), 0.35))
	hoop(put, 8, 0.55, 0.42, 0.12, 0.7, -0.2, c.accent, 0, 360)
	put(0.36, 0.36, 0.8, 0, -0.2, 0, BONE, 45, true)
	put(2.1, 0.16, 0.9, 0, -1.5, 0, c.metal)
	put(2.1, 0.16, 0.9, 0, -1.8, 0, c.metal)
end

function builders.Relic(put, c) -- an hourglass
	put(2.2, 0.36, 1.2, 0, 1.9, 0, c.dark)
	put(2.2, 0.36, 1.2, 0, -1.9, 0, c.dark)
	put(1.8, 0.2, 1, 0, 1.65, 0, c.metal)
	put(1.8, 0.2, 1, 0, -1.65, 0, c.metal)
	for _, side in { -0.92, 0.92 } do
		put(0.22, 3.3, 0.3, side, 0, 0, c.metal)
	end
	put(1.3, 0.9, 0.7, 0, 1.05, 0, GLASS)
	put(0.92, 0.92, 0.66, 0, 0.6, 0, GLASS, 45)
	put(0.92, 0.92, 0.66, 0, -0.6, 0, GLASS, 45)
	put(1.3, 0.9, 0.7, 0, -1.05, 0, GLASS)
	put(1, 0.4, 0.8, 0, 0.85, 0, c.accent, 0, c.glow)
	put(0.56, 0.56, 0.78, 0, 0.6, 0, c.accent, 45, c.glow)
	put(0.14, 1.2, 0.8, 0, 0, 0, c.accent, 0, c.glow)
	put(1.2, 0.5, 0.8, 0, -1.25, 0, c.accent, 0, c.glow)
end

function builders.Idol(put, c) -- a stone face
	local stone = hex("8d8f99")
	put(1.7, 2.7, 1.1, 0, 0.1, 0, stone)
	put(1.9, 0.5, 1.3, 0, 0.75, -0.1, stone:Lerp(Color3.new(), 0.25))
	put(0.5, 1.2, 0.6, 0, 0.1, -0.7, stone:Lerp(Color3.new(1, 1, 1), 0.2))
	put(0.42, 0.2, 0.3, 0.5, 0.36, -0.55, c.accent, 0, true)
	put(0.42, 0.2, 0.3, -0.5, 0.36, -0.55, c.accent, 0, true)
	put(0.9, 0.22, 0.3, 0, -0.85, -0.55, stone:Lerp(Color3.new(), 0.45))
	put(2, 0.5, 1.4, 0, 1.5, 0, c.metal)
	put(0.6, 0.6, 0.6, 0, 1.8, -0.4, c.accent, 45, c.glow)
	put(2.2, 0.5, 1.4, 0, -1.6, 0, c.dark)
	put(2.6, 0.4, 1.7, 0, -2, 0, c.metal)
end

-- How far simple pieces lose their own colours to the metal, and the finest ones too.
local DULL = { Common = 0.4, Uncommon = 0.2, Mythic = 0.1 }

local REACH = 2.35 -- how far from the middle a picture shows

-- Long things lie across the picture.
local LEAN = { Weapon = 38, Sunblade = 34, Axe = 32, Comet = 30, Dagger = 40, Tidesaber = 28, Gemblade = 36, Ring = 16, Signet = -8, Band = 8, Whirl = 6, Eye = 6 }

-- Moves a piece that would reach over the edge of its picture to the middle, and makes it as small as it has to be.
local function fit(parts)
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, part in parts do
		local half, at = part.Size / 2, part.CFrame * Vector3.new(0, 0, 0)
		local across, up, back = part.CFrame.RightVector * half.X, part.CFrame.UpVector * half.Y, part.CFrame.LookVector * half.Z
		local reach = Vector3.new(math.abs(across.X) + math.abs(up.X) + math.abs(back.X), math.abs(across.Y) + math.abs(up.Y) + math.abs(back.Y), 0)
		low, high = low:Min(at - reach), high:Max(at + reach)
	end
	local most = math.max(high.X, high.Y, -low.X, -low.Y)
	if most <= REACH then
		return
	end
	local middle = Vector3.new((low.X + high.X) / 2, (low.Y + high.Y) / 2, 0)
	local scale = math.min(1, REACH * 2 / math.max(high.X - low.X, high.Y - low.Y))
	for _, part in parts do
		local at = part.CFrame * Vector3.new(0, 0, 0)
		part.Size *= scale
		part.CFrame = CFrame.new((at - middle) * scale) * (part.CFrame - at)
	end
end

-- The parts of one piece of equipment, at their places. color is its rarity's.
function GearModels.build(gear, color)
	local metal = METALS[gear.Rarity]
	local bright = gear.Rarity == "Legendary" or gear.Rarity == "Mythic"
	local colors = { metal = metal[1], dark = metal[2], accent = color, glow = bright, leaf = if gear.Rarity == "Common" then hex("7fae72") else color }
	-- A colour of its own, dull on simple pieces and a little darker on Mythic ones.
	function colors.own(code)
		local dull = DULL[gear.Rarity]
		return if dull then hex(code):Lerp(metal[2], dull) else hex(code)
	end
	local look = gear.Look or gear.Kind
	local lean = CFrame.Angles(0, 0, math.rad(LEAN[look] or 0))
	local parts = {}
	builders[look](function(width, height, depth, x, y, z, tint, turn, glow, form, angles)
		local part = OutfitModels.shape({ width, height, depth, x, y, z, tint, look = if glow then "neon" else nil, shape = form }, 1)
		local spin = CFrame.Angles(0, 0, math.rad(turn or 0))
		if angles then
			spin *= CFrame.Angles(math.rad(angles[1]), math.rad(angles[2]), math.rad(angles[3]))
		end
		part.CFrame = lean * CFrame.new(x, y, z) * spin
		table.insert(parts, part)
	end, colors)
	fit(parts)
	return parts
end

-- Whether every kind has a look.
function GearModels.complete()
	for _, kind in GameConfig.GearKinds do
		if not builders[kind.Id] or (kind.Grand and not builders[kind.Grand.Look]) then
			return false, kind.Id
		end
	end
	return true
end

return GearModels
