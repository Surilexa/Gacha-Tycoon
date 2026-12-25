-- Large words that flash up and fade by themselves: the name of a zone on arrival, and a new level.
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent.Theme)
local make, text = Theme.make, Theme.text

local CENTER = Enum.TextXAlignment.Center
local WIDTH = 560

local Banner = {}
local zoneBanner, levelBanner

local function build(name, position, size, parent)
	local banner = { shown = 0 }
	banner.title = text("", size, Theme.Text, UDim2.fromOffset(0, 22), UDim2.new(1, 0, 0, size + 10), { Name = "Title", Font = Theme.Black, TextXAlignment = CENTER, TextStrokeTransparency = 0.25 })
	banner.small = text("", 15, Theme.Text, UDim2.fromOffset(0, 2), UDim2.new(1, 0, 0, 20), { Name = "Small", Font = Theme.Black, TextXAlignment = CENTER, TextStrokeTransparency = 0.4 })
	banner.line = Theme.frame(Color3.new(1, 1, 1), UDim2.new(0.5, 0, 0, size + 36), UDim2.fromOffset(0, 3), {
		Theme.round(),
		make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }),
	}, { Name = "Line", AnchorPoint = Vector2.new(0.5, 0) })
	banner.group = make("CanvasGroup", {
		Name = name, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = position, Size = UDim2.fromOffset(WIDTH, size + 44),
		GroupTransparency = 1, Visible = false, Parent = parent,
	}, { banner.title, banner.small, banner.line })
	return banner
end

local function show(banner, title, small, color, seconds)
	banner.shown += 1
	local turn = banner.shown
	banner.title.Text, banner.small.Text = title, small
	banner.title.TextColor3 = color
	banner.line.BackgroundColor3 = color
	banner.line.Size = UDim2.fromOffset(0, 3)
	banner.group.Visible = true
	TweenService:Create(banner.group, TweenInfo.new(0.35), { GroupTransparency = 0 }):Play()
	TweenService:Create(banner.line, TweenInfo.new(0.7, Enum.EasingStyle.Quart), { Size = UDim2.fromOffset(WIDTH * 0.8, 3) }):Play()
	task.delay(seconds, function()
		if banner.shown == turn then
			TweenService:Create(banner.group, TweenInfo.new(0.6), { GroupTransparency = 1 }):Play()
			task.wait(0.6)
			banner.group.Visible = banner.shown ~= turn
		end
	end)
end

function Banner.zone(zone)
	show(zoneBanner, zone.Theme, zone.Name:upper(), zone.Color:Lerp(Color3.new(1, 1, 1), 0.45), 2.6)
end

-- badge is the rarity that the level badge has just reached and bonus what the party has just gained, or nil.
function Banner.level(level, badge, bonus)
	local small = "LEVEL " .. level .. (if badge then "   " .. badge:upper() .. " BADGE" else "") .. (if bonus then "   PARTY " .. bonus:upper() else "")
	show(levelBanner, "LEVEL UP!", small, if badge then Theme.rarityColor(badge) else Theme.Gold, if bonus then 3 else 1.8)
end

function Banner.build(parent)
	zoneBanner = build("ZoneBanner", UDim2.fromScale(0.5, 0.2), 40, parent)
	-- On phones the card with the tips is left of the middle, so this goes below it.
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	levelBanner = build("LevelBanner", UDim2.fromScale(0.5, if touch then 0.535 else 0.34), 30, parent)
end

return Banner
