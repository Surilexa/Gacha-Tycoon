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
