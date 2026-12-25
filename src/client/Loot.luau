-- Shows what was just found: a card per piece, one under the other at the right edge. Other messages never replace them, and
-- when there are many they wait for a place. Once its card is gone, what belongs in the Outfit menu flies into its button.
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent.Theme)
local make, text, frame = Theme.make, Theme.text, Theme.frame

local WIDTH, HEIGHT, GAP, PICTURE = 272, 80, 8, 64
local PLACES = 3 -- how many fit under each other
local STAY = 5 -- seconds each is shown
local GONE = 0.27 -- seconds a card takes to slide away
local HANG = 0.15 -- and how long its picture then stays before it takes off
local FLIGHT = 0.8

local Loot = {}
local parent -- the ScreenGui
local column
local spot -- function(menu name) that returns that menu's button, or nil
local shown, waiting = {}, {}

local function tween(instance, seconds, goal, style, direction)
	local playing = TweenService:Create(instance, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal)
	playing:Play()
	return playing
end

-- The newest is at the bottom, and the others move up.
local function arrange()
	for index, card in shown do
		tween(card, 0.22, { Position = UDim2.new(0, 0, 1, -(#shown - index + 1) * (HEIGHT + GAP) + GAP) })
	end
end

-- A golden ring opens around a menu button, and the button jumps.
local function welcome(button, color)
	local ring = frame(color, UDim2.new(0.5, 0, 0, 21), UDim2.fromOffset(40, 40), { Theme.round(), Theme.stroke(color, 4) }, { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 3, Parent = button })
	tween(ring, 0.5, { Size = UDim2.fromOffset(96, 96) })
	tween(ring.UIStroke, 0.5, { Transparency = 1 })
	task.delay(0.55, ring.Destroy, ring)
	local jump = button.Icon:FindFirstChildOfClass("UIScale")
	jump.Scale = 1.5
	tween(jump, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
end

-- Leaves the picture behind while its card slides away, then sends it to the menu button in an arc.
local function fly(card, item)
	local button = spot(item.menu)
	if not button then
		return
	end
	local origin = parent.AbsolutePosition
	local from = card.Picture.AbsolutePosition + card.Picture.AbsoluteSize / 2 - origin
	local to = button.AbsolutePosition + button.AbsoluteSize / 2 - origin
	local big = card.Picture.AbsoluteSize.X / PICTURE
	local size = make("UIScale", { Scale = big })
	local flying = frame(Theme.Night, UDim2.fromOffset(from.X, from.Y), UDim2.fromOffset(PICTURE, PICTURE), { size, item.picture(UDim2.new(), PICTURE) }, { Name = "Flying", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 8, Parent = parent })
	card.Picture.Visible = false
	local height = math.max(90, math.abs(to.X - from.X) * 0.35)
	task.wait(GONE + HANG)
	local share = 0
	while share < 1 and flying.Parent do
		share = math.min(share + task.wait() / FLIGHT, 1)
		local along = share ^ 1.8 -- slow to leave, fast to land
		local lift = math.sin(along * math.pi) * height
		flying.Position = UDim2.fromOffset(from.X + (to.X - from.X) * along, from.Y + (to.Y - from.Y) * along - lift)
		size.Scale = big * (1 + 0.35 * math.sin(math.min(share * 2, 1) * math.pi) - 0.55 * share)
		flying.Rotation = -16 * math.sin(share * math.pi)
	end
	flying:Destroy()
	if share < 1 or not button.Parent then
		return
	end
	welcome(button, item.color)
end

local advance

local function leave(card, item)
	if item.menu then
		task.spawn(fly, card, item)
	end
	local index = table.find(shown, card)
	if index then
		table.remove(shown, index)
	end
	tween(card, GONE - 0.02, { Position = UDim2.new(1.2, 0, 1, card.Position.Y.Offset) }, nil, Enum.EasingDirection.In)
	task.delay(GONE, card.Destroy, card)
	arrange()
	advance()
end

function advance()
	while #waiting > 0 and #shown < PLACES do
		local item = table.remove(waiting, 1)
		local picture = item.picture(UDim2.fromOffset(8, 8), PICTURE)
		picture.Name = "Picture"
		local card = frame(item.color:Lerp(Theme.Night, 0.84), UDim2.new(1.2, 0, 1, -HEIGHT), UDim2.fromOffset(WIDTH, HEIGHT), {
			Theme.corner(14),
			Theme.stroke(item.color, 2, 0.1),
			picture,
			text(item.title, 11, Theme.Gold, UDim2.fromOffset(84, 9), UDim2.new(1, -94, 0, 14), { Name = "Title", Font = Theme.Black }),
			text(item.name, 15, item.color:Lerp(Theme.Text, 0.4), UDim2.fromOffset(84, 25), UDim2.new(1, -94, 0, 20), { Name = "Item", Font = Theme.Black }),
			if item.stat then Theme.statSign(item.stat, UDim2.fromOffset(84, 50), 16, item.color:Lerp(Theme.Night, 0.84)) else nil,
			text(item.detail, 12, Theme.Text, UDim2.fromOffset(if item.stat then 106 else 84, 49), UDim2.new(1, if item.stat then -114 else -92, 0, 18), { Name = "Detail", Font = Theme.Bold }),
		}, { Name = "Found", BackgroundTransparency = 0.05, Parent = column })
		table.insert(shown, card)
		arrange()
		task.delay(STAY, leave, card, item)
	end
end

-- item is { picture = function(position, pixels) that draws it, title, name, detail, color, stat = the stat it gives or nil,
-- menu = the menu whose button it flies into, or nil }.
function Loot.show(item)
	table.insert(waiting, item)
	advance()
end

function Loot.start(gui, find)
	parent, spot = gui, find
	-- Phones have the jump button in that corner, and other screens the card of the guide.
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	column = make("Frame", {
		Name = "Loot",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -14, 1, if touch then -170 else -116),
		Size = UDim2.fromOffset(WIDTH, PLACES * (HEIGHT + GAP)),
		BackgroundTransparency = 1,
		ZIndex = 6, -- over the menus, under the roll animation
		Parent = gui,
	})
	return column
end

return Loot
