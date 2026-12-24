-- Menu icons drawn from shapes, for the ones no emoji covers. Each fills a 42 x 42 box.
local Glyphs = require(script.Parent.Glyphs)
local Theme = require(script.Parent.Theme)
local frame = Theme.frame

local Icons = {}
local INK = Color3.fromRGB(26, 22, 44)

local function box(color, x, y, width, height, radius, extra)
	return frame(color, UDim2.fromOffset(x, y), UDim2.fromOffset(width, height), { Theme.corner(radius) }, extra)
end

-- A white sign on a dark tile, for the menus about heroes, pets and summoning.
function Icons.Sign(name)
	local dark = Color3.fromRGB(24, 23, 34)
	return {
		frame(dark, UDim2.fromOffset(1, 1), UDim2.fromOffset(40, 40), {
			Theme.corner(9),
			Theme.stroke(Color3.fromRGB(214, 210, 235), 1.5, 0.45),
			Glyphs.draw(name, Color3.new(1, 1, 1), dark, UDim2.fromOffset(4, 4), UDim2.fromOffset(32, 32)),
		}),
	}
end

-- A paper shopping bag with a gold star on it.
function Icons.Bag()
	local red, light, deep, gold = Color3.fromRGB(232, 78, 96), Color3.fromRGB(255, 150, 152), Color3.fromRGB(172, 42, 70), Color3.fromRGB(255, 208, 84)
	local middle = Vector2.new(0.5, 0.5)
	local function handle(color, thick)
		local loop = box(color, 14, 3, 12, 19, 6, { BackgroundTransparency = 1 })
		Theme.stroke(color, thick).Parent = loop
		return loop
	end
	return {
		-- The open top, seen from a little above.
		box(INK, 7, 9, 28, 12, 2),
		box(deep, 9, 11, 24, 8, 1),
		handle(INK, 4.5), handle(gold, 2),
		box(INK, 4, 13, 34, 29, 3),
		box(red, 6, 15, 25, 25, 1),
		box(deep, 31, 15, 5, 25, 1), -- the folded side
		box(light, 6, 15, 30, 3, 1),
		-- The star.
		box(gold, 18, 29.5, 9, 9, 1, { AnchorPoint = middle }), box(gold, 18, 29.5, 9, 9, 1, { AnchorPoint = middle, Rotation = 45 }),
		box(Color3.fromRGB(255, 240, 180), 18, 29.5, 5, 5, 1, { AnchorPoint = middle, Rotation = 45 }),
	}
end

function Icons.Anvil()
	local steel, shine, shadow = Color3.fromRGB(142, 152, 184), Color3.fromRGB(214, 222, 244), Color3.fromRGB(98, 106, 138)
	-- Each piece is { colour, x, y, width, height, corner radius }.
	local pieces = {
		{ steel, 2, 12, 20, 9, 5 }, -- horn
		{ steel, 12, 10, 28, 12, 2 }, -- top
		{ shadow, 17, 21, 15, 9, 1 }, -- waist
		{ steel, 10, 29, 29, 9, 3 }, -- foot
	}
	local children = {}
	-- A dark copy behind every piece makes one clean outline.
	for _, piece in pieces do
		table.insert(children, box(INK, piece[2] - 2, piece[3] - 2, piece[4] + 4, piece[5] + 4, piece[6] + 2))
	end
	for _, piece in pieces do
		table.insert(children, box(table.unpack(piece)))
	end
	table.insert(children, box(shine, 14, 11, 24, 3, 1))
	table.insert(children, box(shine, 12, 30, 25, 2, 1))
	table.insert(children, Theme.text("✦", 17, Color3.fromRGB(255, 170, 40), UDim2.fromOffset(24, -7), UDim2.fromOffset(18, 18), { TextXAlignment = Enum.TextXAlignment.Center }))
	table.insert(children, Theme.text("✦", 10, Color3.fromRGB(255, 220, 110), UDim2.fromOffset(16, -4), UDim2.fromOffset(12, 12), { TextXAlignment = Enum.TextXAlignment.Center }))
	return children
end

-- A glossy green badge with a chunky arrow, like the upgrade button in a phone game.
function Icons.Upgrade()
	local middle = { AnchorPoint = Vector2.new(0.5, 0.5) }
	local function arrow(color, grow, drop)
		local function bar(x, y, width, height, turn)
			return box(color, x, y + drop, width + grow, height + grow, 3, { AnchorPoint = middle.AnchorPoint, Rotation = turn })
		end
		return bar(15.5, 17, 19, 8, -45), bar(26.5, 17, 19, 8, 45), bar(21, 24, 9, 20, 0)
	end
	local children = {
		box(INK, 0, 0, 42, 42, 12),
		box(Color3.fromRGB(28, 132, 60), 2, 2, 38, 38, 10),
		frame(Color3.fromRGB(96, 226, 92), UDim2.fromOffset(2, 2), UDim2.fromOffset(38, 34), { Theme.corner(10), Theme.shade(0.25) }),
		box(Color3.fromRGB(214, 255, 190), 7, 5, 28, 5, 3, { BackgroundTransparency = 0.45 }),
	}
	for _, color in { { Color3.fromRGB(20, 92, 44), 4, 1 }, { Color3.new(1, 1, 1), 0, 0 } } do
		for _, bar in { arrow(table.unpack(color)) } do
			table.insert(children, bar)
		end
	end
	return children
end

-- A gold chain of beads with a ruby in a gold setting.
function Icons.Necklace()
	local gold, light, ruby = Color3.fromRGB(240, 180, 50), Color3.fromRGB(255, 232, 150), Color3.fromRGB(226, 40, 70)
	local children, beads = {}, {}
	local middle = Vector2.new(0.5, 0.5)
	for index = 0, 10 do
		-- Down one side and up the other.
		local along = index / 10 * 2 - 1
		table.insert(beads, { 21 + 17 * math.sin(along * math.pi * 0.56), 3 + 23 * (1 - math.abs(along) ^ 2.2) })
	end
	local function dot(color, at, size, turn, radius)
		return box(color, at[1], at[2], size, size, radius or size / 2, { AnchorPoint = middle, Rotation = turn or 0 })
	end
	for _, at in beads do
		table.insert(children, dot(INK, at, 9))
	end
	table.insert(children, dot(INK, { 21, 31 }, 18, 45, 5))
	for index, at in beads do
		table.insert(children, dot(if index % 2 == 0 then light else gold, at, 6))
	end
	table.insert(children, dot(gold, { 21, 31 }, 15, 45, 4))
	table.insert(children, dot(ruby, { 21, 31 }, 10, 45, 2))
	table.insert(children, box(Color3.fromRGB(255, 176, 190), 17, 27, 4, 4, 2, { Rotation = 45 }))
	return children
end

-- An old map with an island floating over it.
function Icons.Island()
	local paper, fold = Color3.fromRGB(246, 222, 170), Color3.fromRGB(222, 190, 130)
	local grass, bright, rock, deep = Color3.fromRGB(70, 178, 82), Color3.fromRGB(132, 224, 112), Color3.fromRGB(146, 100, 66), Color3.fromRGB(104, 68, 48)
	local red = Color3.fromRGB(214, 62, 56)
	local children = {
		box(INK, 0, 6, 42, 36, 4),
		-- Three folds of paper.
		box(paper, 2, 8, 13, 32, 2), box(fold, 14, 8, 14, 32, 1), box(paper, 27, 8, 13, 32, 2),
		-- The way there, and the sea.
		box(red, 5, 34, 4, 2, 1), box(red, 11, 35, 4, 2, 1), box(red, 17, 36, 4, 2, 1),
		box(Color3.fromRGB(120, 184, 214), 28, 33, 9, 2, 1), box(Color3.fromRGB(120, 184, 214), 31, 36, 7, 2, 1),
	}
	-- Each piece is { colour, x, y, width, height, corner radius }.
	local island = {
		{ deep, 17, 26, 8, 6, 3 }, { rock, 12, 21, 18, 7, 3 }, { rock, 8, 17, 26, 6, 3 },
		{ grass, 5, 11, 32, 8, 4 },
		{ deep, 25, 4, 3, 8, 1 }, { grass, 20, -3, 13, 10, 5 }, -- a tree
	}
	for _, piece in island do
		table.insert(children, box(INK, piece[2] - 1.5, piece[3] - 1.5, piece[4] + 3, piece[5] + 3, piece[6] + 1.5))
	end
	for _, piece in island do
		table.insert(children, box(table.unpack(piece)))
	end
	table.insert(children, box(bright, 7, 12, 28, 3, 1.5))
	table.insert(children, box(bright, 22, -2, 7, 3, 1.5))
	table.insert(children, box(Color3.new(1, 1, 1), 2, 22, 11, 4, 2))
	table.insert(children, box(Color3.new(1, 1, 1), 5, 19, 6, 5, 2.5))
	return children
end

return Icons
