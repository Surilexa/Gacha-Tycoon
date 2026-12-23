-- Menu icons drawn from shapes, for the ones no emoji covers. Each fills a 42 x 42 box.
local Theme = require(script.Parent.Theme)
local frame = Theme.frame

local Icons = {}
local INK = Color3.fromRGB(26, 22, 44)

local function box(color, x, y, width, height, radius, extra)
	return frame(color, UDim2.fromOffset(x, y), UDim2.fromOffset(width, height), { Theme.corner(radius) }, extra)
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

return Icons
