-- Flat signs in one colour, built from rounded bars so they are sharp at any size. The five stat signs mean the same thing
-- everywhere: a piece with crit chance always carries the same cross-hairs, whatever the piece itself looks like.
local Glyphs = {}

-- Every sign is a list of bars on a square of 100. A bar is { x, y, width, height, turn, corner }: the middle, the size, the
-- angle in degrees and how round the corners are, from 0 to 0.5. With cut = true it takes the background colour instead.
local shapes = {}

-- Every stat also has its own colour.
Glyphs.StatColors = {
	Attack = Color3.fromRGB(255, 172, 104),
	Speed = Color3.fromRGB(116, 214, 255),
	Crit = Color3.fromRGB(255, 212, 84),
	CritDamage = Color3.fromRGB(255, 128, 208),
	Cooldown = Color3.fromRGB(142, 240, 176),
}

local function bar(list, x, y, width, height, turn, corner, cut)
	table.insert(list, { x, y, width, height, turn or 0, corner or 0.5, cut = cut })
end

local function dot(list, x, y, size, cut)
	bar(list, x, y, size, size, 0, 0.5, cut)
end

-- A straight stroke with round ends.
local function line(list, x1, y1, x2, y2, thick, cut)
	local length = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
	bar(list, (x1 + x2) / 2, (y1 + y2) / 2, length + thick, thick, math.deg(math.atan2(y2 - y1, x2 - x1)), 0.5, cut)
end

-- A bent stroke through a start, a pull and an end, that goes from one thickness to another.
local function curve(list, from, pull, to, thick, thin, steps, cut)
	local lastX, lastY = from[1], from[2]
	for step = 1, steps do
		local t = step / steps
		local x = (1 - t) ^ 2 * from[1] + 2 * t * (1 - t) * pull[1] + t ^ 2 * to[1]
		local y = (1 - t) ^ 2 * from[2] + 2 * t * (1 - t) * pull[2] + t ^ 2 * to[2]
		line(list, lastX, lastY, x, y, thick + (thin - thick) * (t - 0.5 / steps), cut)
		lastX, lastY = x, y
	end
end

local function sign(name, build)
	local list = {}
	build(list)
	shapes[name] = list
end

-- Stats --------------------------------------------------------------------------------------------------

sign("Attack", function(list) -- a sword
	bar(list, 56, 44, 62, 16, -45, 0) -- the blade
	bar(list, 77.9, 22.1, 11.4, 11.4, 0, 0) -- and its point
	line(list, 42, 58, 72, 28, 3.5, true)
	line(list, 22, 50, 50, 78, 10)
	line(list, 18, 82, 32, 68, 10)
	dot(list, 16, 84, 17)
end)

sign("Speed", function(list) -- two arrow heads and the wind behind them
	for _, x in { 0, 27 } do
		line(list, 38 + x, 24, 62 + x, 50, 12)
		line(list, 38 + x, 76, 62 + x, 50, 12)
	end
	line(list, 10, 35, 26, 35, 7)
	line(list, 6, 50, 34, 50, 7)
	line(list, 10, 65, 26, 65, 7)
end)

sign("Crit", function(list) -- cross-hairs
	dot(list, 50, 50, 70)
	dot(list, 50, 50, 50, true)
	for _, turn in { 0, 90 } do
		bar(list, 50, 50, 96, 10, turn)
	end
	dot(list, 50, 50, 34, true)
	dot(list, 50, 50, 17)
end)

sign("CritDamage", function(list) -- a skull
	bar(list, 50, 41, 78, 70, 0, 0.48)
	bar(list, 50, 74, 46, 34, 0, 0.18)
	dot(list, 33, 46, 21, true)
	dot(list, 67, 46, 21, true)
	bar(list, 50, 62, 9, 9, 45, 0.1, true)
	bar(list, 42, 85, 4.5, 14, 0, 0.3, true)
	bar(list, 58, 85, 4.5, 14, 0, 0.3, true)
end)

sign("Cooldown", function(list) -- a stopwatch
	bar(list, 50, 10, 26, 10, 0, 0.4)
	bar(list, 50, 18, 9, 14, 0, 0.2)
	line(list, 80, 23, 84, 27, 10)
	dot(list, 50, 57, 76)
	dot(list, 50, 57, 56, true)
	line(list, 50, 57, 50, 39, 8)
	line(list, 50, 57, 62, 64, 8)
end)

-- What can be wrong with an enemy. The names are those of GameConfig.Keywords --------------------------------

local function flame(list)
	dot(list, 50, 64, 58)
	curve(list, { 32, 60 }, { 26, 34 }, { 52, 5 }, 40, 6, 6)
	curve(list, { 66, 62 }, { 80, 44 }, { 74, 26 }, 26, 5, 4)
	dot(list, 50, 74, 28, true)
	curve(list, { 48, 72 }, { 44, 58 }, { 54, 48 }, 18, 4, 3, true)
end
sign("Ignite", flame)

sign("Heat", function(list) -- a bomb with a lit fuse
	dot(list, 43, 61, 66)
	bar(list, 64, 33, 26, 16, 45, 0.1)
	curve(list, { 68, 28 }, { 74, 16 }, { 84, 20 }, 8, 7, 3)
	bar(list, 88, 20, 16, 16, 0, 0.1)
	bar(list, 88, 20, 16, 16, 45, 0.1)
	curve(list, { 24, 60 }, { 25, 44 }, { 39, 42 }, 8, 6, 3, true)
end)

local function drop(list)
	dot(list, 50, 62, 58)
	curve(list, { 50, 52 }, { 50, 30 }, { 50, 6 }, 48, 5, 5)
end
sign("Bleed", function(list)
	drop(list)
	curve(list, { 33, 62 }, { 34, 76 }, { 48, 79 }, 8, 6, 3, true)
end)

sign("Blood Loss", function(list) -- a broken heart
	dot(list, 32, 36, 42)
	dot(list, 68, 36, 42)
	bar(list, 50, 50, 48, 48, 45, 0.08)
	line(list, 50, 12, 42, 32, 8, true)
	line(list, 42, 32, 58, 48, 8, true)
	line(list, 58, 48, 48, 70, 8, true)
end)

sign("Frostbite", function(list) -- a snowflake
	for _, turn in { 0, 60, 120 } do
		bar(list, 50, 50, 94, 11, turn + 30)
	end
	for index = 0, 5 do
		local angle = math.rad(index * 60 + 30)
		local x, y = 50 + math.cos(angle) * 33, 50 + math.sin(angle) * 33
		bar(list, x, y, 28, 9, index * 60 + 120)
	end
end)

sign("Poison", function(list) -- a flask that bubbles
	bar(list, 50, 24, 26, 34, 0, 0.1)
	bar(list, 50, 10, 42, 11)
	dot(list, 50, 64, 64)
	dot(list, 42, 58, 13, true)
	dot(list, 60, 70, 18, true)
	dot(list, 58, 46, 9, true)
end)

sign("Electrocute", function(list) -- lightning
	curve(list, { 66, 6 }, { 52, 30 }, { 38, 52 }, 10, 26, 3)
	bar(list, 50, 50, 50, 15, 0, 0.2)
	curve(list, { 62, 48 }, { 48, 72 }, { 32, 96 }, 26, 5, 3)
end)

sign("Exposed", function(list) -- a cracked shield
	bar(list, 50, 34, 76, 52, 0, 0.16)
	bar(list, 50, 60, 52, 52, 45, 0.1)
	line(list, 56, 6, 44, 34, 8, true)
	line(list, 44, 34, 60, 52, 8, true)
	line(list, 60, 52, 48, 94, 8, true)
end)

shapes.Marked = shapes.Crit

sign("Brittle", function(list) -- a cracked crystal
	bar(list, 50, 50, 64, 64, 45, 0.04)
	line(list, 50, 6, 58, 32, 7, true)
	line(list, 58, 32, 40, 52, 7, true)
	line(list, 40, 52, 52, 72, 7, true)
end)

sign("Bound", function(list) -- two links of a chain
	bar(list, 33, 67, 58, 38, -45)
	bar(list, 33, 67, 32, 13, -45, 0.5, true)
	bar(list, 67, 33, 74, 52, -45, 0.5, true)
	bar(list, 67, 33, 58, 38, -45)
	bar(list, 67, 33, 32, 13, -45, 0.5, true)
	bar(list, 50, 50, 34, 12, -45)
end)

sign("Frozen", function(list) -- a block of ice
	bar(list, 50, 52, 82, 78, 0, 0.14)
	line(list, 26, 44, 42, 28, 8, true)
	line(list, 28, 66, 64, 30, 8, true)
	line(list, 58, 74, 74, 58, 8, true)
end)

sign("Stasis", function(list) -- an hourglass
	bar(list, 50, 9, 70, 13, 0, 0.4)
	bar(list, 50, 91, 70, 13, 0, 0.4)
	for step = 0, 3 do
		local wide = 56 - step * 14
		bar(list, 50, 20 + step * 8.5, wide, 11, 0, 0.3)
		bar(list, 50, 80 - step * 8.5, wide, 11, 0, 0.3)
	end
	bar(list, 50, 50, 9, 24)
end)

sign("Prey", function(list) -- a paw
	bar(list, 50, 68, 52, 42, 0, 0.48)
	bar(list, 18, 46, 18, 26, -20)
	bar(list, 82, 46, 18, 26, 20)
	bar(list, 38, 24, 19, 30, -6)
	bar(list, 62, 24, 19, 30, 6)
end)

sign("Threaded", function(list) -- strings on a cross of wood
	bar(list, 50, 18, 84, 12)
	bar(list, 50, 18, 12, 32)
	for index, x in { 16, 50, 84 } do
		bar(list, x, 52, 6, 62)
		dot(list, x, if index == 2 then 88 else 80, 18)
	end
end)

sign("Constellation", function(list) -- a star
	for _, tip in { { 50, 2 }, { 98, 50 }, { 50, 98 }, { 2, 50 } } do
		curve(list, { 50, 50 }, { (50 + tip[1]) / 2, (50 + tip[2]) / 2 }, tip, 34, 2, 4)
	end
end)

-- Menus --------------------------------------------------------------------------------------------------

sign("Heroes", function(list) -- a hero with swept hair and a cape
	-- Shoulders and collar.
	curve(list, { 50, 82 }, { 28, 82 }, { 20, 97 }, 14, 12, 5)
	curve(list, { 50, 82 }, { 72, 82 }, { 80, 97 }, 14, 12, 5)
	bar(list, 50, 94, 56, 14, 0, 0.1)
	line(list, 40, 80, 50, 96, 4, true)
	line(list, 60, 80, 50, 96, 4, true)
	-- Hair behind the head, with ends that flick outwards.
	dot(list, 50, 42, 66)
	curve(list, { 23, 40 }, { 16, 66 }, { 8, 76 }, 18, 3, 7)
	curve(list, { 77, 40 }, { 84, 66 }, { 92, 76 }, 18, 3, 7)
	curve(list, { 28, 50 }, { 28, 72 }, { 20, 84 }, 14, 3, 6)
	curve(list, { 72, 50 }, { 72, 72 }, { 80, 84 }, 14, 3, 6)
	-- The face.
	dot(list, 50, 53, 43, true)
	bar(list, 50, 61, 27, 27, 45, 0.25, true)
	-- The fringe.
	curve(list, { 58, 22 }, { 40, 30 }, { 33, 58 }, 17, 3, 7)
	curve(list, { 56, 24 }, { 50, 38 }, { 47, 55 }, 15, 3, 6)
	curve(list, { 56, 22 }, { 68, 34 }, { 67, 58 }, 17, 3, 7)
	-- One lock that will not lie flat.
	curve(list, { 48, 14 }, { 50, 2 }, { 66, 4 }, 9, 2.5, 6)
end)

sign("Wish", function(list) -- a star woven through a ring
	-- Each point of the star, and where the line to the next point bends.
	local tips = { { 50, 2 }, { 98, 50 }, { 50, 98 }, { 2, 50 } }
	local bends = { { 60, 40 }, { 60, 60 }, { 40, 60 }, { 40, 40 } }
	local corners = { { 26, 26 }, { 74, 26 }, { 74, 74 }, { 26, 74 } }
	local function side(index, from, to, thick, cut)
		local a, b = corners[index], corners[index % 4 + 1]
		line(list, a[1] + (b[1] - a[1]) * from, a[2] + (b[2] - a[2]) * from, a[1] + (b[1] - a[1]) * to, a[2] + (b[2] - a[2]) * to, thick, cut)
	end
	for index = 1, 4 do
		side(index, 0, 1, 7.5)
	end
	for _, look in { { 14, true }, { 7.5 } } do
		for index, tip in tips do
			curve(list, tip, bends[index], tips[index % 4 + 1], look[1], look[1], 8, look[2])
		end
	end
	-- The ring passes over the star once on every side.
	for index = 1, 4 do
		side(index, 0.66, 0.78, 14, true)
	end
	for index = 1, 4 do
		side(index, 0.56, 1, 7.5)
	end
	bar(list, 50, 50, 16, 16, 45, 0.1)
end)

sign("Dragon", function(list) -- a dragon's head, looking left
	-- Neck.
	curve(list, { 62, 48 }, { 88, 60 }, { 76, 97 }, 32, 40, 8)
	-- Horns.
	curve(list, { 58, 30 }, { 74, 22 }, { 95, 4 }, 14, 2.5, 8)
	curve(list, { 66, 40 }, { 84, 36 }, { 98, 22 }, 11, 2.5, 7)
	-- Skull and snout.
	dot(list, 58, 42, 36)
	curve(list, { 56, 38 }, { 34, 36 }, { 12, 50 }, 29, 15, 8)
	curve(list, { 14, 46 }, { 9, 42 }, { 9, 36 }, 10, 3, 4) -- nose horn
	-- Lower jaw.
	curve(list, { 60, 58 }, { 44, 70 }, { 22, 70 }, 18, 6, 7)
	-- The mouth, and two teeth.
	curve(list, { 52, 57 }, { 36, 60 }, { 10, 62 }, 4, 8, 6, true)
	bar(list, 19, 58, 7, 7, 45, 0.1)
	bar(list, 31, 57, 6, 6, 45, 0.1)
	-- Cheek spikes.
	curve(list, { 62, 62 }, { 60, 76 }, { 50, 84 }, 12, 2.5, 5)
	-- Eye, nostril and the plates of the neck.
	line(list, 45, 37, 55, 42, 6, true)
	dot(list, 14, 46, 4.5, true)
	curve(list, { 66, 72 }, { 76, 76 }, { 86, 70 }, 3.5, 3.5, 4, true)
	curve(list, { 62, 86 }, { 74, 90 }, { 88, 84 }, 3.5, 3.5, 4, true)
end)

function Glyphs.shapes(name)
	return shapes[name]
end

-- A sign as a frame without a background. cut is the colour behind it.
function Glyphs.draw(name, color, cut, position, size)
	local holder = Instance.new("Frame")
	holder.Name = "Sign" .. name
	holder.BackgroundTransparency = 1
	holder.Position = position or UDim2.new()
	holder.Size = size or UDim2.fromScale(1, 1)
	for _, shape in shapes[name] do
		local piece = Instance.new("Frame")
		piece.AnchorPoint = Vector2.new(0.5, 0.5)
		piece.BorderSizePixel = 0
		piece.BackgroundColor3 = if shape.cut then cut else color
		piece.Position = UDim2.fromScale(shape[1] / 100, shape[2] / 100)
		piece.Size = UDim2.fromScale(shape[3] / 100, shape[4] / 100)
		piece.Rotation = shape[5]
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(shape[6], 0)
		corner.Parent = piece
		piece.Parent = holder
	end
	return holder
end

return Glyphs
