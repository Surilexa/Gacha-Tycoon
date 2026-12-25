-- The player's character over the whole screen, in what they are trying on. They can spin it, zoom in and move up and down.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Spin = require(script.Parent.Spin)
local Theme = require(script.Parent.Theme)
local make, text, frame = Theme.make, Theme.text, Theme.frame

local CENTER = Enum.TextXAlignment.Center

local Viewer = {}
local cover, stage, title, about, offer
local worn = "" -- which looks are on the stage

local function hide()
	cover.Visible = false
	worn = ""
	stage:ClearAllChildren()
	Theme.clear(offer)
end
Viewer.close = hide

function Viewer.isOpen()
	return cover.Visible
end

-- Shows what is new while it is open. view is { looks, title, about, color, buttons = function(position, size) returning the ways to get it }.
function Viewer.update(view)
	if not cover.Visible then
		return
	end
	local names = {}
	for slot, id in view.looks do
		table.insert(names, slot .. id)
	end
	table.sort(names)
	local now = table.concat(names, ",") .. "."
	if now ~= worn then
		worn = now
		stage:ClearAllChildren()
		Theme.character(Players.LocalPlayer.UserId, view.looks, UDim2.new(), UDim2.fromScale(1, 1), "large").Parent = stage
	end
	title.Text, title.TextColor3, about.Text = view.title, view.color, view.about
	Theme.clear(offer)
	if view.buttons then
		view.buttons(UDim2.new(), UDim2.fromScale(1, 1)).Parent = offer
	end
end

function Viewer.open(view)
	Spin.reset()
	cover.Visible = true
	Viewer.update(view)
end

-- Returns the scales of its pieces, so that they fit small screens.
function Viewer.start(gui)
	stage = make("Frame", { Name = "Stage", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
	title = text("", 24, Theme.Text, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 30), { Name = "Title", Font = Theme.Black, TextStrokeTransparency = 0.5 })
	about = text("", 13, Theme.Muted, UDim2.fromOffset(0, 30), UDim2.new(1, 0, 0, 18), { Name = "About", TextStrokeTransparency = 0.6 })
	offer = make("Frame", { Name = "Offer", BackgroundTransparency = 1, Position = UDim2.fromOffset(60, 24), Size = UDim2.fromOffset(300, 40) })
	local function round(label, y, color, run)
		local button = Theme.button(label, color, UDim2.fromOffset(0, y), UDim2.fromOffset(44, 44), run)
		button.Label.TextSize = 22
		return button
	end
	local close, nearer, farther = round("✕", 0, Theme.Danger, hide), round("+", 60, Theme.Row, function()
		Spin.zoom(1.35)
	end), round("−", 110, Theme.Row, function()
		Spin.zoom(1 / 1.35)
	end)
	close.Name, nearer.Name, farther.Name = "Close", "Nearer", "Farther"
	local tools = make("Frame", { Name = "Tools", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14), Size = UDim2.fromOffset(44, 154), BackgroundTransparency = 1, ZIndex = 3 }, { close, nearer, farther })
	local top = make("Frame", { Name = "Top", Position = UDim2.fromOffset(18, 14), Size = UDim2.fromOffset(300, 50), BackgroundTransparency = 1, ZIndex = 3 }, { title, about })
	local touch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
	local bottom = make("Frame", { Name = "Bottom", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.fromOffset(420, 66), BackgroundTransparency = 1, ZIndex = 3 }, {
		Theme.spinArrows(UDim2.new(0.5, 0, 0, -4), 210, 40),
		text("Drag to spin, " .. (if touch then "pinch" else "scroll") .. " to zoom", 13, Theme.Muted, UDim2.new(), UDim2.new(1, 0, 0, 18), { Name = "Hint", TextXAlignment = CENTER, TextStrokeTransparency = 0.6 }),
		offer,
	})
	-- Covers everything, so nothing behind it reacts.
	cover = frame(Theme.Night, UDim2.new(), UDim2.fromScale(1, 1), { make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 140, 200)) }), stage, tools, top, bottom }, {
		Name = "Viewer", Active = true, Visible = false, ZIndex = 6, Parent = gui,
	})
	UserInputService.InputChanged:Connect(function(input)
		if cover.Visible and input.UserInputType == Enum.UserInputType.MouseWheel then
			Spin.zoom(1.15 ^ input.Position.Z)
		end
	end)
	local scales = {}
	for _, piece in { tools, top, bottom } do
		table.insert(scales, make("UIScale", { Parent = piece }))
	end
	return scales
end

return Viewer
