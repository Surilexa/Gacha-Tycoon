-- Builds two small spirits that follow the player as pets, and saves them to assets/Sprites.rbxm.
-- Run from the project folder:  lune run tests/build-sprites.luau
-- Both have a big round head on a small body. They face -Z and have their right hand at +X.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Character = require("./character")
local Figure = require("./figure")
local Vector3, CFrame, Enum = roblox.Vector3, roblox.CFrame, roblox.Enum
local hex = Character.hex
local sin, pi, rad = math.sin, math.pi, math.rad
local INK, WHITE = hex("1d1820"), hex("ffffff")
local V = Vector3.new
local models = {}

-- A flat round disc, leaning by these degrees.
local function disc(f, joint, name, across, thick, x, y, z, color, lean, tilt)
	local part = f:add(joint, name, thick, across, across, x, y, z, color)
	part.Shape = Enum.PartType.Cylinder
	Figure.put(f, part, joint, CFrame.new(x, y, z) * CFrame.Angles(rad(lean or 0), 0, rad(tilt or 0)) * CFrame.Angles(0, 0, rad(90)))
	return part
end

-- A pointed star or gem that hangs or sits somewhere.
local function gem(f, joint, x, y, z, wide, tall, color, look)
	f:add(joint, "Gem", wide, wide, wide * 0.7, x, y, z, color, { 0, 0, 45 }, look)
	Figure.shard(f, joint, "GemTip", V(x, y, z), V(x, y - tall, z), wide * 0.9, wide * 0.6, color)
	Figure.shard(f, joint, "GemTip", V(x, y, z), V(x, y + tall * 0.8, z), wide * 0.9, wide * 0.6, color)
end

-- A small body, a big head with a face, and a round cap of hair. c names the colours.
local function sprite(name, c)
	local f = Character.new(name)
	f:joint("Body", "Root", 0, 1.35, 0)
	f:joint("Head", "Body", 0, 2.6, 0)
	f:joint("Hair", "Head", 0, 4.3, 0.9)
	f:joint("HairLow", "Hair", 0, 2.6, 1.5)
	f:joint("ArmR", "Body", 0.6, 2.35, 0)
	f:joint("ForeR", "ArmR", 0.86, 1.86, 0)
	f:joint("ArmL", "Body", -0.6, 2.35, 0)
	f:joint("ForeL", "ArmL", -0.86, 1.86, 0)
	f:joint("LegR", "Body", 0.34, 1.2, 0)
	f:joint("LegL", "Body", -0.34, 1.2, 0)
	-- Legs in stockings.
	f:both("LegR", "LegL", "Leg", 0.4, 0.95, 0.42, 0.34, 0.8, 0, c.legs)
	f:both("LegR", "LegL", "Shoe", 0.5, 0.34, 0.78, 0.34, 0.17, -0.12, c.shoes)
	f:both("LegR", "LegL", "ShoeToe", 0.46, 0.46, 0.46, 0.34, 0.2, -0.38, c.shoes, nil, "ball")
	-- The head has eight sides and gets narrower at the top and at the chin.
	f:add("Head", "Face", 2.0, 1.9, 2.3, 0, 3.95, 0, c.skin)
	f:add("Head", "FaceWide", 2.66, 1.7, 1.7, 0, 3.95, 0, c.skin)
	for _, z in { 1, -1 } do
		f:both("Head", "Head", "FaceCorner", 0.46, 1.8, 0.5, 0.99, 3.95, z * 0.83, c.skin, { 0, z * 45, 0 })
	end
	f:add("Head", "Jaw", 1.56, 0.3, 1.7, 0, 2.87, 0, c.skin)
	f:add("Head", "JawFront", 1.62, 0.24, 0.44, 0, 2.95, -0.915, c.skin, { 45, 0, 0 })
	f:both("Head", "Head", "JawCorner", 0.5, 0.5, 0.5, 0.74, 3.02, -0.82, c.skin, nil, "ball")
	f:both("Head", "Head", "JawSide", 0.34, 0.62, 1.86, 0.88, 3.1, -0.04, c.skin, { 0, 0, -46 })
	f:both("Head", "Head", "CheekSide", 0.3, 0.6, 1.3, 1.12, 3.2, 0, c.skin, { 0, 0, -40 })
	-- Big eyes, darker at the top, with two lights in them.
	for _, side in { 1, -1 } do
		local x, y = side * 0.56, 3.62
		f:add("Head", "Socket", 0.68, 0.82, 0.04, x, y, -1.14, c.skin:Lerp(c.blush, 0.5))
		f:add("Head", "EyeWhite", 0.6, 0.74, 0.04, x, y, -1.155, hex("fbf7fb"))
		f:add("Head", "Iris", 0.46, 0.7, 0.04, x - side * 0.03, y, -1.168, c.eyeDark)
		f:add("Head", "IrisLow", 0.42, 0.34, 0.04, x - side * 0.03, y - 0.16, -1.176, c.eye)
		f:add("Head", "Pupil", 0.15, 0.3, 0.04, x - side * 0.03, y + 0.02, -1.184, INK)
		f:add("Head", "Glint", 0.17, 0.19, 0.04, x - side * 0.03 + 0.11, y + 0.2, -1.194, WHITE)
		f:add("Head", "Glint", 0.09, 0.1, 0.04, x - side * 0.03 - 0.1, y - 0.2, -1.194, WHITE)
		f:add("Head", "Lash", 0.7, 0.11, 0.06, x, y + 0.38, -1.19, INK, { 0, 0, side * c.lash })
		f:add("Head", "LashTip", 0.2, 0.08, 0.06, x + side * 0.38, y + 0.34, -1.17, INK, { 0, 0, side * -36 })
		f:add("Head", "Brow", 0.44, 0.07, 0.05, x, y + 0.66, -1.17, c.brow, { 0, 0, side * c.browTilt })
		f:add("Head", "Blush", 0.34, 0.14, 0.03, side * 0.74, 3.1, -1.15, c.blush)
		f:add("Head", "Ear", 0.16, 0.44, 0.3, side * 1.38, 3.6, 0, c.skin)
	end
	f:add("Head", "Nose", 0.12, 0.13, 0.1, 0, 3.24, -1.19, c.skin:Lerp(c.blush, 0.4), nil, "wedge")
	-- Hair: a round cap that leaves the face free.
	f:add("Head", "HairCap", 3.02, 3.02, 3.02, 0, 4.4, 0.36, c.hair, nil, "ball")
	f:add("Head", "HairBack", 2.5, 2.2, 0.9, 0, 3.8, 1.1, c.hair)
	f:add("Head", "HairFront", 2.2, 0.5, 0.2, 0, 4.78, -1.1, c.hair)
	f:both("Head", "Head", "HairTemple", 0.56, 0.56, 0.24, 1.14, 4.72, -0.9, c.hair, { 0, -45, 0 })
	f:both("Head", "Head", "HairSide", 0.2, 1.0, 1.9, 1.36, 4.48, 0.1, c.hair)
	f:both("Head", "Head", "HairSideLow", 0.24, 1.5, 1.0, 1.32, 3.7, 0.72, c.hair)
	return f
end

-- Strands that hang over the forehead: { x at the top, x at the tip, height of the tip, width, colour }.
local function fringe(f, strands)
	for _, s in strands do
		Figure.shard(f, "Head", "Fringe", V(s[1], 5.0, -1.02), V(s[2], s[3], -1.32), s[4], 0.16, s[5])
	end
end

-- Long wavy locks down the back and sides. Each is { x, how far it reaches out, lowest point, width }.
local function locks(f, list, top, tip)
	for index, lock in list do
		local x, out, low, wide = table.unpack(lock)
		local points = {}
		for step = 0, 6 do
			local share = step / 6
			local wave = sin(share * 5 + index) * 0.13
			table.insert(points, V(x + (out - x) * share ^ 1.3 + wave, 4.6 + (low - 4.6) * share, 1.05 + 0.55 * sin(share * 2.2) + (index % 2) * 0.1))
		end
		local line = {}
		for step, point in Figure.smooth(points, 7) do
			local share = (step - 1) / 7
			table.insert(line, { point.X, point.Y, point.Z, wide * (1 - share ^ 3 * 0.7), top:Lerp(tip, share ^ 1.4) })
		end
		Figure.ribbon(f, "Lock", line, 0.32, Figure.BACK, function(y)
			return if y > 2.9 then "Hair" else "HairLow"
		end)
	end
end

-- arms: { ArmR = …, ForeR = …, ArmL = …, ForeL = … }. extra(t, speed) moves what only one of them has.
local function moves(f, arms, extra)
	local function pose(t, walking)
		local a = t * 2 * pi
		local s, late = sin(a), sin(a - 0.9)
		local result = {
			Body = if walking then { -8, 5 * s, 0, 0, 0.16 * math.abs(math.cos(a)), 0 } else { 0, 0, 0, 0, 0.04 * s, 0 },
			Head = if walking then { 7, -4 * s, 4 * s } else { 2 * s, 5 * late, 3 * s },
			Hair = { -3 - 3 * late - (if walking then 12 else 0), 0, 2 * s }, HairLow = { -4 * late - (if walking then 10 else 0), 0, 4 * late },
			LegR = if walking then { 46 * s, 0, 0 } else { 0, 0, 3 }, LegL = if walking then { -46 * s, 0, 0 } else { 0, 0, -3 },
		}
		for joint, turn in arms do
			local swing = if walking then 14 * (if joint:sub(-1) == "R" then -s else s) else 3 * s
			result[joint] = { turn[1] + (if joint:sub(1, 3) == "Arm" then swing else 0), turn[2], turn[3] }
		end
		for joint, values in extra(t, walking) do
			result[joint] = values
		end
		return result
	end
	f:record("Idle", 2.8, 16, function(t)
		return pose(t, false)
	end)
	f:record("Walk", 0.6, 12, function(t)
		return pose(t, true)
	end)
end

-- Tidebell: a whale spirit who keeps a tidy house and picks up every coin on the floor. ---------------------------------
do
	local HAIR, TIP, STREAK = hex("3a55c8"), hex("7ec4ff"), hex("5b7ae6")
	local NAVY, NAVY_LIGHT, FRILL, SHADE, AQUA = hex("222858"), hex("38418a"), hex("f8f7fc"), hex("d5d8ea"), hex("7fd8f5")
	local WHALE, BELLY, GOLD = hex("2c4bb0"), hex("dfe8ff"), hex("f0c860")
	local f = sprite("Tidebell", {
		legs = FRILL, shoes = NAVY, skin = hex("fbe0d4"), blush = hex("f3a3a0"), eye = hex("54b4ff"), eyeDark = hex("2440a0"), hair = HAIR, brow = hex("24367e"), lash = 8, browTilt = 16,
	})
	f:joint("Tail1", "Body", 0, 1.6, 0.5)
	f:joint("Tail2", "Tail1", 0, 1.1, 1.7)
	f:joint("Fluke", "Tail2", 0, 1.9, 2.6)
	fringe(f, { { -0.95, -1.12, 3.5, 0.6, HAIR }, { -0.6, -0.74, 3.96, 0.6, STREAK }, { -0.2, -0.24, 3.84, 0.62, HAIR }, { 0.2, 0.12, 3.98, 0.58, STREAK }, { 0.58, 0.62, 3.88, 0.6, HAIR }, { 0.95, 1.14, 3.5, 0.6, STREAK } })
	f:add("Head", "Mouth", 0.2, 0.06, 0.04, 0, 3.07, -1.142, hex("c4585c"))
	f:both("Head", "Head", "MouthCorner", 0.1, 0.06, 0.04, 0.12, 3.1, -1.142, hex("c4585c"), { 0, 0, 34 })
	locks(f, { { -1.15, -1.75, 1.5, 0.62 }, { -0.7, -0.95, 1.2, 0.66 }, { -0.24, -0.3, 1.1, 0.66 }, { 0.24, 0.32, 1.15, 0.66 }, { 0.7, 0.98, 1.2, 0.66 }, { 1.15, 1.75, 1.5, 0.62 } }, HAIR, TIP)
	for _, side in { 1, -1 } do
		-- One lock in front of each ear, and a fin where the ear would be.
		Figure.shard(f, "Head", "SideLock", V(side * 1.32, 4.4, -0.72), V(side * 1.3, 2.4, -0.86), 0.5, 0.34, STREAK)
		Figure.shard(f, "Head", "SideTip", V(side * 1.3, 3.1, -0.84), V(side * 1.42, 2.1, -0.92), 0.34, 0.26, TIP)
		Figure.shard(f, "Head", "Fin", V(side * 1.3, 3.95, 0.05), V(side * 2.7, 3.3, 0.2), 0.86, 0.2, WHALE, V(0, 0, 1))
		Figure.shard(f, "Head", "FinUnder", V(side * 1.3, 3.76, 0.02), V(side * 2.5, 3.2, 0.17), 0.6, 0.24, BELLY, V(0, 0, 1))
		for _, turn in { 1, -1 } do
			f:add("Head", "EarBow", 0.34, 0.26, 0.12, side * 1.46 + turn * 0.18, 4.36, -0.22, AQUA, { 0, 0, turn * 18 })
		end
		f:add("Head", "EarBowKnot", 0.14, 0.16, 0.16, side * 1.46, 4.34, -0.24, GOLD)
	end
	-- A frilled band from ear to ear, and a little spout of water on top.
	for step = -5, 5 do
		local angle = rad(step * 15)
		local out = 1.56
		local at = V(math.sin(angle) * out, 4.4 + math.cos(angle) * out, 0.02)
		f:add("Head", "Band", 0.5, 0.16, 0.34, at.X, at.Y, at.Z, FRILL, { 0, 0, -step * 15 })
		f:add("Head", "Ruffle", 0.36, 0.3, 0.18, math.sin(angle) * 1.74, 4.4 + math.cos(angle) * 1.74, 0.02, if step % 2 == 0 then FRILL else SHADE, { if step % 2 == 0 then 14 else -14, 0, -step * 15 })
	end
	for _, side in { 1, -1 } do
		local line = {}
		for step = 0, 4 do
			local angle = step * 0.75
			table.insert(line, { side * (0.42 - 0.42 * math.cos(angle)), 6.0 + math.sin(angle) * 0.5 + step * 0.05, 0.12, 0.2 - step * 0.025, AQUA })
		end
		Figure.ribbon(f, "Spout", line, 0.14, Figure.BACK, function()
			return "Head"
		end)
		f:add("Head", "Drop", 0.2, 0.2, 0.2, side * 0.86, 5.95, 0.12, hex("d3f4ff"), nil, "ball")
	end
	-- The dress: a bodice, puffed sleeves, and a wide skirt with a frill.
	f:add("Body", "Bodice", 1.02, 0.9, 0.76, 0, 2.2, 0, NAVY)
	f:add("Body", "Bib", 0.62, 0.7, 0.1, 0, 2.24, -0.4, FRILL)
	f:both("Body", "Body", "Strap", 0.16, 0.86, 0.12, 0.38, 2.24, -0.4, SHADE, { 0, 0, -6 })
	f:add("Body", "Collar", 0.9, 0.16, 0.86, 0, 2.6, 0, FRILL)
	for _, side in { 1, -1 } do
		f:add("Body", "Bow", 0.36, 0.26, 0.12, side * 0.2, 2.5, -0.5, NAVY_LIGHT, { 0, 0, side * 16 })
		f:add("Body", "BowTail", 0.13, 0.36, 0.06, side * 0.1, 2.28, -0.5, NAVY_LIGHT, { 0, 0, side * 14 })
	end
	f:add("Body", "BowPearl", 0.17, 0.17, 0.17, 0, 2.5, -0.56, hex("eef6ff"), nil, "ball")
	for _, layer in { { 1.18, 1.86, 0.26 }, { 1.56, 1.64, 0.26 }, { 1.92, 1.42, 0.26 }, { 2.2, 1.2, 0.26 } } do
		disc(f, "Body", "Skirt", layer[1], layer[3], 0, layer[2], 0, NAVY)
	end
	disc(f, "Body", "SkirtTrim", 2.23, 0.05, 0, 1.2, 0, AQUA)
	disc(f, "Body", "Petticoat", 1.9, 0.2, 0, 1.0, 0, SHADE)
	for index = 1, 16 do
		local angle = index / 16 * 2 * pi
		f:add("Body", "Frill", 0.46, 0.22, 0.14, math.sin(angle) * 1.1, 1.04, math.cos(angle) * 1.1, if index % 2 == 0 then FRILL else SHADE, { 0, math.deg(angle), 0 })
	end
	-- An apron with a shell on it, tied at the back.
	f:add("Body", "ApronTop", 0.9, 0.34, 0.1, 0, 1.76, -0.74, FRILL, { 28, 0, 0 })
	f:add("Body", "Apron", 1.14, 0.62, 0.1, 0, 1.4, -1.0, FRILL, { 24, 0, 0 })
	for step = -2, 2 do
		f:add("Body", "ApronFrill", 0.27, 0.2, 0.1, step * 0.24, 1.1 + math.abs(step) * 0.04, -1.16, if step % 2 == 0 then FRILL else SHADE, { 24, 0, step * 8 })
		f:add("Body", "Shell", 0.09, 0.28, 0.08, step * 0.07, 1.46, -1.06, if step % 2 == 0 then WHALE else AQUA, { 24, 0, step * -24 })
	end
	disc(f, "Body", "Sash", 1.14, 0.16, 0, 1.96, 0, FRILL)
	f:both("Body", "Body", "SashBow", 0.46, 0.34, 0.14, 0.26, 1.98, 0.64, FRILL, { 0, 0, 18 })
	-- Arms: a round puff, a long cuff, a small hand. She holds a coin she has just found.
	for _, side in { { "ArmR", "ForeR", 1 }, { "ArmL", "ForeL", -1 } } do
		local s = side[3]
		f:add(side[1], "Puff", 0.62, 0.62, 0.62, s * 0.7, 2.24, 0, NAVY, nil, "ball")
		f:add(side[1], "Sleeve", 0.34, 0.4, 0.36, s * 0.82, 1.98, 0, NAVY, { 0, 0, s * 22 })
		f:add(side[2], "Fore", 0.34, 0.42, 0.36, s * 0.9, 1.7, 0, NAVY)
		f:add(side[2], "Cuff", 0.42, 0.14, 0.44, s * 0.9, 1.54, 0, FRILL)
		f:add(side[2], "Hand", 0.32, 0.32, 0.32, s * 0.9, 1.36, 0, hex("fbe0d4"), nil, "ball")
	end
	local coin = disc(f, "ForeR", "Coin", 0.5, 0.1, 0.9, 1.1, -0.06, GOLD)
	Figure.put(f, coin, "ForeR", CFrame.new(0.9, 1.1, -0.06))
	f:both("LegR", "LegL", "SockFrill", 0.54, 0.13, 0.56, 0.34, 0.52, 0, SHADE)
	f:both("LegR", "LegL", "ShoeStrap", 0.52, 0.09, 0.2, 0.34, 0.37, -0.24, AQUA)
	-- The whale's tail: thick at the root, pale below, with two flukes that point up.
	local points = { V(0, 1.6, 0.5), V(0, 1.05, 1.1), V(0, 0.95, 1.8), V(0, 1.35, 2.4), V(0, 2.0, 2.65) }
	local line = Figure.smooth(points, 8)
	for index = 1, #line - 1 do
		local a, b = line[index], line[index + 1]
		local joint = if index <= 4 then "Tail1" else "Tail2"
		local wide = 0.98 - index * 0.085
		local frame = CFrame.lookAt(a:Lerp(b, 0.5), b, V(0, 1, -0.2))
		local long = (b - a).Magnitude + 0.16
		Figure.put(f, f:add(joint, "Tail", wide, wide * 0.8, long, 0, 0, 0, WHALE), joint, frame)
		Figure.put(f, f:add(joint, "TailSide", wide * 1.12, wide * 0.42, long, 0, 0, 0, WHALE), joint, frame)
		Figure.put(f, f:add(joint, "TailBelly", wide * 0.8, 0.12, long, 0, 0, 0, BELLY), joint, frame * CFrame.new(0, -wide * 0.4, 0))
	end
	for _, side in { 1, -1 } do
		Figure.shard(f, "Fluke", "Fluke", V(side * 0.02, 2.0, 2.64), V(side * 1.15, 2.75, 2.9), 0.74, 0.2, WHALE)
		Figure.shard(f, "Fluke", "FlukePale", V(side * 0.05, 1.96, 2.74), V(side * 0.98, 2.62, 3.0), 0.46, 0.1, BELLY)
	end
	moves(f, { ArmR = { 34, 0, 10 }, ForeR = { 58, 0, -10 }, ArmL = { 0, 0, -30 }, ForeL = { 0, 0, 66 } }, function(t, walking)
		local a = t * 2 * pi
		local wild = if walking then 1.4 else 1
		return { Tail1 = { 5 * wild * sin(a), 7 * wild * sin(a - 0.4), 0 }, Tail2 = { 8 * wild * sin(a - 0.7), 9 * wild * sin(a - 1), 0 }, Fluke = { 12 * wild * sin(a - 1.4), 0, 0 } }
	end)
	table.insert(models, f:finish(6.3))
end

-- Starlace: a star spirit in a hat far too big for her. She floats, and her staff holds a small night sky. ---------------
do
	local HAIR, TIP, STREAK = hex("eef1fb"), hex("a9c4f2"), hex("d3defa")
	local NIGHT, NIGHT_LIGHT, CREAM, SHADE = hex("252a6a"), hex("3b449a"), hex("fbf6ea"), hex("d9d6dc")
	local GOLD, GOLD_DARK, TEAL, SKY = hex("f0b85a"), hex("b97c30"), hex("6fd6d8"), hex("2f62e8")
	local SKIN = hex("fbe2d6")
	local f = sprite("Starlace", {
		legs = CREAM, shoes = NIGHT, skin = SKIN, blush = hex("f4b0a8"), eye = hex("8fd0ff"), eyeDark = hex("3f5fd0"), hair = HAIR, brow = hex("b7bfd8"), lash = -7, browTilt = -12,
	})
	f:joint("Hat", "Head", 0, 5.2, 0.1)
	f:joint("HatTip", "Hat", 0.5, 6.9, 0.5)
	f:joint("Coat", "Body", 0, 1.9, 0.4)
	fringe(f, { { -0.95, -1.1, 3.4, 0.6, HAIR }, { -0.56, -0.66, 3.9, 0.62, STREAK }, { -0.12, 0.06, 3.76, 0.66, HAIR }, { 0.34, 0.42, 3.96, 0.58, STREAK }, { 0.76, 0.86, 3.86, 0.56, HAIR }, { 1.02, 1.18, 3.4, 0.5, STREAK } })
	f:add("Head", "Mouth", 0.13, 0.13, 0.04, 0, 3.09, -1.142, hex("c25a60"), { 0, 0, 45 })
	locks(f, { { -1.2, -2.15, 1.3, 0.66 }, { -0.8, -1.3, 0.9, 0.7 }, { -0.3, -0.45, 0.75, 0.72 }, { 0.25, 0.4, 0.8, 0.72 }, { 0.8, 1.3, 0.9, 0.7 }, { 1.2, 2.15, 1.3, 0.66 } }, HAIR, TIP)
	for _, side in { 1, -1 } do
		Figure.shard(f, "Head", "SideLock", V(side * 1.32, 4.4, -0.72), V(side * 1.34, 2.3, -0.88), 0.54, 0.34, HAIR)
		Figure.shard(f, "Head", "SideTip", V(side * 1.32, 3.2, -0.86), V(side * 1.5, 2.0, -0.92), 0.36, 0.26, TIP)
	end
	for turn = 0, 1 do -- two small crosses and a moon in her hair
		f:add("Head", "Pin", 0.32, 0.1, 0.08, -0.98, 4.42, -1.26, SKY, { 0, 24, turn * 90 })
		f:add("Head", "Pin", 0.26, 0.09, 0.08, -1.18, 4.1, -1.14, TEAL, { 0, 30, turn * 90 })
	end
	f:add("Head", "Moon", 0.14, 0.42, 0.1, 0.98, 4.4, -1.24, GOLD, { 0, -24, 34 })
	f:add("Head", "Moon", 0.12, 0.26, 0.1, 0.94, 4.17, -1.24, GOLD, { 0, -24, 84 })

	-- The hat sits askew: a very wide brim, a cream band with a bow, and a point that folds over.
	local lean = CFrame.new(0, 5.3, 0.12) * CFrame.Angles(rad(9), 0, rad(-13))
	local function hat(name, across, thick, x, y, z, color, more)
		local part = f:add("Hat", name, thick, across, across, 0, 0, 0, color)
		part.Shape = Enum.PartType.Cylinder
		Figure.put(f, part, "Hat", lean * CFrame.new(x, y, z) * (more or CFrame.identity) * CFrame.Angles(0, 0, rad(90)))
	end
	hat("Brim", 4.5, 0.12, 0, 0.02, 0, NIGHT)
	hat("BrimEdge", 4.6, 0.06, 0, 0.02, 0, GOLD_DARK)
	hat("BrimUnder", 4.3, 0.05, 0, -0.07, 0, NIGHT_LIGHT)
	for index = 1, 8 do -- a star on the brim now and then
		local angle = index / 8 * 2 * pi
		for turn = 0, 1 do
			Figure.put(f, f:add("Hat", "BrimStar", 0.2, 0.07, 0.2, 0, 0, 0, GOLD), "Hat", lean * CFrame.new(math.sin(angle) * 1.95, 0.08, math.cos(angle) * 1.95) * CFrame.Angles(0, angle + rad(turn * 45), 0))
		end
	end
	for index, ring in { { 2.7, 0.2, 0, 0 }, { 2.5, 0.52, 0, 0 }, { 2.2, 0.84, 0.03, 0.05 }, { 1.86, 1.14, 0.1, 0.1 }, { 1.52, 1.42, 0.22, 0.2 } } do
		hat("Crown", ring[1], 0.36, ring[3], ring[2], ring[4], if index == 1 then CREAM else NIGHT, CFrame.Angles(rad(index * 2), 0, rad(-index * 4)))
	end
	local bend = { V(0.62, 6.72, 0.52), V(1.05, 7.02, 0.66), V(1.6, 7.02, 0.78), V(2.02, 6.66, 0.84), V(2.2, 6.2, 0.86) }
	for index = 1, 4 do
		local a, b = bend[index], bend[index + 1]
		local wide = 1.28 - index * 0.25
		local part = f:add("HatTip", "Point", (b - a).Magnitude + 0.24, wide, wide, 0, 0, 0, NIGHT)
		part.Shape = Enum.PartType.Cylinder
		Figure.put(f, part, "HatTip", CFrame.lookAt(a:Lerp(b, 0.5), b) * CFrame.Angles(0, rad(90), 0))
	end
	f:add("HatTip", "TipTie", 0.34, 0.2, 0.34, 2.21, 6.16, 0.86, TEAL)
	gem(f, "HatTip", 2.22, 5.72, 0.86, 0.26, 0.36, GOLD)
	for _, side in { 1, -1 } do
		Figure.put(f, f:add("Hat", "HatBow", 0.82, 0.5, 0.2, 0, 0, 0, CREAM), "Hat", lean * CFrame.new(-0.8, 0.42, -1.12) * CFrame.Angles(0, rad(34), 0) * CFrame.new(side * 0.44, 0.06, 0) * CFrame.Angles(0, 0, rad(side * 16)))
		Figure.put(f, f:add("Hat", "HatBowTail", 0.26, 0.56, 0.1, 0, 0, 0, TEAL), "Hat", lean * CFrame.new(-0.8, 0.42, -1.12) * CFrame.Angles(0, rad(34), 0) * CFrame.new(side * 0.2, -0.26, -0.06) * CFrame.Angles(0, 0, rad(side * 24)))
	end
	for turn = 0, 1 do
		Figure.put(f, f:add("Hat", "HatStar", 0.34, 0.34, 0.22, 0, 0, 0, GOLD), "Hat", lean * CFrame.new(-0.8, 0.44, -1.12) * CFrame.Angles(0, rad(34), rad(turn * 45)) * CFrame.new(0, 0, -0.1))
	end
	gem(f, "Hat", -1.66, 4.62, -1.0, 0.2, 0.28, GOLD)
	f:add("Hat", "Chain", 0.05, 0.5, 0.05, -1.66, 5.04, -1.0, GOLD_DARK)

	-- A cream dress in layers under a night-blue coat.
	f:add("Body", "Bodice", 1.0, 0.9, 0.74, 0, 2.2, 0, CREAM)
	f:both("Body", "Body", "CoatFront", 0.3, 0.92, 0.16, 0.42, 2.2, -0.36, NIGHT, { 0, 0, -6 })
	f:both("Body", "Body", "CoatHem", 0.07, 0.92, 0.18, 0.26, 2.2, -0.37, GOLD, { 0, 0, -6 })
	f:add("Body", "CoatBack", 1.1, 0.92, 0.2, 0, 2.2, 0.34, NIGHT)
	f:add("Body", "Collar", 1.0, 0.18, 0.86, 0, 2.6, 0, NIGHT_LIGHT)
	for _, side in { 1, -1 } do
		f:add("Body", "Bow", 0.42, 0.32, 0.14, side * 0.24, 2.44, -0.5, TEAL, { 0, 0, side * 16 })
		f:add("Body", "BowTail", 0.16, 0.46, 0.07, side * 0.13, 2.16, -0.5, TEAL, { 0, 0, side * 14 })
	end
	gem(f, "Body", 0, 2.44, -0.58, 0.2, 0.22, GOLD)
	disc(f, "Body", "Belt", 1.12, 0.14, 0, 1.92, 0, NIGHT)
	for index, layer in { { 1.24, 1.78, CREAM }, { 1.6, 1.58, SHADE }, { 1.86, 1.38, CREAM }, { 1.7, 1.18, STREAK } } do
		disc(f, "Body", "Skirt", layer[1], 0.24, 0, layer[2], 0, layer[3])
		if index > 1 then
			for step = 1, 12 do
				local angle = (step + index * 0.5) / 12 * 2 * pi
				f:add("Body", "Pleat", 0.34, 0.26, 0.1, math.sin(angle) * layer[1] / 2, layer[2] - 0.08, math.cos(angle) * layer[1] / 2, if step % 2 == 0 then layer[3] else layer[3]:Lerp(TIP, 0.3), { 0, math.deg(angle), 0 })
			end
		end
	end
	for _, side in { 1, -1 } do -- the coat's long tails, with gold at the ends
		for index, tail in { { 0.42, 0.78, 0.66, -12, 8 }, { 0.94, 0.72, 0.36, -12, 22 } } do
			f:add("Coat", "CoatTail", tail[2], 1.4, 0.12, side * tail[1], 1.24, tail[3] + 0.2, NIGHT, { tail[4], side * index * 14, side * tail[5] })
			f:add("Coat", "CoatTailHem", tail[2] + 0.03, 0.1, 0.15, side * (tail[1] + 0.012 * tail[5]), 0.58, tail[3] + 0.35, GOLD, { tail[4], side * index * 14, side * tail[5] })
			f:add("Coat", "CoatStar", 0.16, 0.16, 0.16, side * tail[1], 1.06, tail[3] + 0.26, GOLD, { 0, side * index * 14, 45 })
		end
	end
	-- Wide sleeves with deep cream cuffs.
	for _, side in { { "ArmR", "ForeR", 1 }, { "ArmL", "ForeL", -1 } } do
		local s = side[3]
		f:add(side[1], "Sleeve", 0.46, 0.66, 0.5, s * 0.74, 2.16, 0, NIGHT, { 0, 0, s * 24 })
		f:add(side[1], "SleeveStar", 0.14, 0.14, 0.54, s * 0.76, 2.2, 0, GOLD, { 0, 0, 45 })
		f:add(side[2], "SleeveWide", 0.66, 0.46, 0.7, s * 0.9, 1.72, 0, NIGHT)
		f:add(side[2], "SleeveTrim", 0.7, 0.07, 0.74, s * 0.9, 1.5, 0, GOLD)
		f:add(side[2], "Cuff", 0.78, 0.26, 0.82, s * 0.9, 1.36, 0, CREAM)
		f:add(side[2], "Hand", 0.34, 0.34, 0.34, s * 0.9, 1.14, 0, SKIN, nil, "ball")
	end
	f:both("LegR", "LegL", "BootShaft", 0.5, 0.36, 0.52, 0.34, 0.44, 0, NIGHT)
	f:both("LegR", "LegL", "BootCuff", 0.58, 0.18, 0.6, 0.34, 0.68, 0, CREAM)
	f:both("LegR", "LegL", "BootStar", 0.17, 0.17, 0.1, 0.34, 0.44, -0.3, GOLD, { 0, 0, 45 })
	-- The staff: it stands up from her right hand, which points forward. A moon of gold holds a blue globe.
	f:joint("Staff", "ForeR", 0.9, 1.14, 0)
	f:add("Staff", "Rod", 0.15, 0.15, 2.7, 0.9, 1.14, -0.3, hex("6a4030"))
	for _, z in { 0.7, -0.5, -1.3 } do
		f:add("Staff", "RodRing", 0.24, 0.24, 0.16, 0.9, 1.14, z, GOLD)
	end
	Figure.shard(f, "Staff", "RodTip", V(0.9, 1.14, 0.95), V(0.9, 1.14, 1.5), 0.36, 0.3, GOLD, V(1, 0, 0))
	f:add("Staff", "Globe", 0.94, 0.94, 0.94, 0.9, 1.14, -2.3, SKY, nil, "ball")
	for step = -4, 4 do
		local angle = rad(180 + step * 29)
		local wide = 0.3 - math.abs(step) * 0.045
		Figure.put(f, f:add("Staff", "MoonRing", 0.2, wide, 0.4, 0, 0, 0, GOLD), "Staff", CFrame.new(0.9, 1.14, -2.3) * CFrame.Angles(0, 0, rad(90)) * CFrame.Angles(angle, 0, 0) * CFrame.new(0, 0.66, 0))
	end
	for turn = 0, 1 do
		f:add("Staff", "GlobeStar", 0.24, 0.1, 0.24, 0.9, 1.64, -2.3, hex("fff0c4"), { 0, turn * 45, 0 }, "neon")
	end
	for _, spot in { { 0.32, -0.14 }, { -0.28, 0.2 }, { 0.1, 0.3 } } do
		f:add("Staff", "GlobeSpark", 0.09, 0.09, 0.09, 0.9 + spot[1], 1.56, -2.3 + spot[2], WHITE, { 45, 0, 45 }, "neon")
	end
	-- Her left hand waves.
	moves(f, { ArmR = { 24, 0, 36 }, ForeR = { 60, 0, -14 }, ArmL = { 20, 0, -84 }, ForeL = { 0, 0, -44 } }, function(t, walking)
		local a = t * 2 * pi
		return {
			Hat = { 1.5 * sin(a - 0.4), 0, 1.5 * sin(a) }, HatTip = { 3 * sin(a - 0.8), 0, 5 * sin(a - 1) }, Coat = { -4 - (if walking then 20 else 0) + 3 * sin(a - 0.6), 0, 3 * sin(a) },
			ForeL = { 0, 0, -40 + 18 * sin(a * 2) }, Staff = { 6 + 2 * sin(a), -30, 0 },
		}
	end)
	table.insert(models, f:finish(7.4))
end

fs.writeFile("assets/Sprites.rbxm", roblox.serializeModel(models))
print("wrote assets/Sprites.rbxm with " .. #models .. " pets")
