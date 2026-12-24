-- The title a player has chosen, floating over their head for everyone. The rarer the achievement, the grander it looks:
--   Common, Uncommon: plain letters
--   Rare: letters like polished metal
--   Epic: larger, with light running through them, between two lines that end in gems
--   Legendary: a golden plate with wings, three gems and a few sparkles
--   Ultimate: letters and border in moving colours, larger wings, a crown of gems and turning rays of light
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Achievements = require(game:GetService("ReplicatedStorage").Shared.Achievements)
local Theme = require(script.Parent.Theme)
local make, text, frame = Theme.make, Theme.text, Theme.frame

local WHITE, INK = Color3.new(1, 1, 1), Color3.fromRGB(24, 18, 40)
local MIDDLE = Vector2.new(0.5, 0.5)
local HEIGHT = 2.7 -- studs from the head to the bottom of the title, just above the player's name
-- Seen: from how many studs away. Letter: how wide a letter is for its size, on average.
local STYLES = {
	Common = { Size = 15, Seen = 60 },
	Uncommon = { Size = 16, Seen = 60 },
	Rare = { Size = 18, Seen = 80, Metal = true },
	Epic = { Size = 20, Seen = 90, Metal = true, Sweep = true, Lines = 54 },
	Legendary = { Size = 21, Seen = 110, Metal = true, Sweep = true, Plate = true, Wings = 3, Feather = 44, Gems = 1, Sparkles = 5 },
	Ultimate = { Size = 25, Seen = 140, Plate = true, Wings = 5, Feather = 62, Gems = 2, Rays = 58, Sparkles = 8 },
}
local LETTER, WIDEST = 0.74, 460

local Titles = {}
local shown = {} -- [player] = { id, head, gui, parts }
local cards = {} -- { holder, parts } of the titles drawn on profile cards

-- Fades a bar out towards its far end, or towards both.
local function fade(color, both, turn)
	return make("UIGradient", {
		Rotation = turn or 0,
		Color = ColorSequence.new(color:Lerp(WHITE, 0.55), color),
		Transparency = if both then NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) else NumberSequence.new(0, 1),
	})
end

local function gem(color, x, y, pixels)
	return frame(color, UDim2.new(0.5, x, 1, y), UDim2.fromOffset(pixels, pixels), {
		make("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, color:Lerp(INK, 0.25)) }),
		Theme.stroke(INK, 1.5),
	}, { Name = "Gem", AnchorPoint = MIDDLE, Rotation = 45, ZIndex = 4 })
end

-- Draws a title into a new frame whose bottom middle is where the letters stand. Returns the frame and what step() moves.
function Titles.draw(title, rarity)
	local style, color = STYLES[rarity], Theme.rarityColor(rarity)
	local top = rarity == "Ultimate"
	local glow = if top then Color3.fromRGB(196, 150, 255) else color
	local words = if style.Plate then title:upper() else title
	local wide = math.ceil(utf8.len(words) * style.Size * LETTER) + (if style.Plate then 40 else 8)
	local tall = style.Size + (if style.Plate then 16 else 8)
	local middle = -tall / 2
	local holder = frame(INK, UDim2.fromScale(0.5, 1), UDim2.fromOffset(WIDEST, 120), nil, { Name = "Title", AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1 })
	local parts = { sparkles = {}, wide = wide + 2 * ((style.Feather or 0) + (style.Lines or 0)), tall = tall + (if style.Gems then 9 else 0) }

	if style.Rays then
		parts.rays = Theme.rays(glow, UDim2.new(0.5, 0, 1, -tall - 6), style.Rays, 7, 0.5)
		parts.rays.Parent = holder
	end
	-- Feathers fan out from both ends of the plate, the top one longest.
	for index = 1, style.Wings or 0 do
		local long = style.Feather * (1 - (index - 1) * 0.15)
		for _, side in { -1, 1 } do
			local tilt = math.rad(-34 + index * 13) -- upwards from the plate
			local reach = wide / 2 - 10 + math.cos(tilt) * long / 2
			frame(WHITE, UDim2.new(0.5, side * reach, 1, middle + math.sin(tilt) * long / 2 + (index - 1) * 2), UDim2.fromOffset(long, 7), {
				Theme.round(),
				fade(if top then Color3.fromHSV((0.52 + index * 0.09) % 1, 0.45, 1) else color, false, if side == 1 then 0 else 180),
			}, { Name = "Feather", AnchorPoint = MIDDLE, Rotation = side * math.deg(tilt), Parent = holder })
		end
	end
	if style.Plate then
		frame(WHITE, UDim2.fromScale(0.5, 1), UDim2.fromOffset(wide, tall), {
			Theme.corner(9),
			make("UIGradient", { Rotation = 90, Color = if top then ColorSequence.new(Color3.fromRGB(66, 36, 122), Color3.fromRGB(20, 14, 52)) else ColorSequence.new(Color3.fromRGB(116, 62, 12), Color3.fromRGB(44, 20, 8)) }),
			Theme.rarityStroke(rarity, 2),
		}, { Name = "Plate", AnchorPoint = Vector2.new(0.5, 1), ZIndex = 2, Parent = holder })
	end
	for _, side in if style.Lines then { -1, 1 } else {} do
		local from = wide / 2 + 6
		frame(WHITE, UDim2.new(0.5, side * (from + style.Lines / 2), 1, middle), UDim2.fromOffset(style.Lines, 3), { fade(color, false, if side == 1 then 0 else 180) }, { Name = "Line", AnchorPoint = MIDDLE, Parent = holder })
		gem(color, side * from, middle, 9).Parent = holder
	end

	local label = text(words, style.Size, color, UDim2.fromScale(0.5, 1), UDim2.fromOffset(wide + 20, tall), {
		Name = "Words", AnchorPoint = Vector2.new(0.5, 1), Font = Theme.Black, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.None,
		TextStrokeTransparency = if style.Plate then 0.5 else 0.2, TextStrokeColor3 = INK, ZIndex = 3, Parent = holder,
	})
	if top then
		Theme.rarityText(rarity, label)
	elseif style.Metal then
		label.TextColor3 = WHITE
		local bright = color:Lerp(WHITE, 0.75)
		local shine = make("UIGradient", {
			Rotation = if style.Sweep then 15 else 90,
			Color = if style.Sweep
				then ColorSequence.new({ ColorSequenceKeypoint.new(0, color), ColorSequenceKeypoint.new(0.38, color), ColorSequenceKeypoint.new(0.5, WHITE), ColorSequenceKeypoint.new(0.62, color), ColorSequenceKeypoint.new(1, color) })
				else ColorSequence.new(bright, color),
			Parent = label,
		})
		parts.sweep = if style.Sweep then shine else nil
	end

	-- One large gem over the plate, with smaller ones beside it.
	if style.Gems then
		local size = if top then 15 else 12
		gem(if top then Color3.fromRGB(255, 214, 110) else Color3.fromRGB(255, 120, 90), 0, -tall - 1, size).Parent = holder
		for index = 1, style.Gems do
			for _, side in { -1, 1 } do
				gem(if top then Color3.fromHSV(0.52 + index * 0.14, 0.5, 1) else color, side * index * (size + 3), -tall + index * 1.5, size - index * 3).Parent = holder
			end
		end
	end
	for index = 1, style.Sparkles or 0 do
		-- Spread along the plate, above and below by turns.
		local x = (index - 0.5) / style.Sparkles * (wide + 70) - (wide + 70) / 2
		local y = if index % 2 == 0 then -tall - 8 - index % 3 * 4 else 0
		local spark = text("✦", 11 + index % 3 * 3, if top then Color3.fromHSV(index / style.Sparkles, 0.3, 1) else Color3.fromRGB(255, 240, 190), UDim2.new(0.5, x, 1, y), UDim2.fromOffset(20, 20), {
			Name = "Sparkle", AnchorPoint = MIDDLE, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 5, Parent = holder,
		})
		table.insert(parts.sparkles, spark)
	end
	return holder, parts
end

-- Moves the light of one title.
function Titles.step(parts, now)
	if parts.sweep then
		parts.sweep.Offset = Vector2.new(-0.8 + 1.6 * math.min(1, now % 3.2 / 1.3), 0)
	end
	if parts.rays then
		parts.rays.Rotation = now * 14 % 360
	end
	for index, spark in parts.sparkles do
		spark.TextTransparency = 1 - math.max(0, math.sin(now * 2.1 + index * 2.4)) ^ 2
	end
end

-- The same title for a profile card, made to fit. It moves for as long as the card is there.
function Titles.card(title, rarity, width, height)
	local holder, parts = Titles.draw(title, rarity)
	make("UIScale", { Scale = math.min(1, width / parts.wide, height / parts.tall), Parent = holder })
	Titles.step(parts, os.clock())
	table.insert(cards, { holder = holder, parts = parts })
	return holder
end

local function remove(player)
	local entry = shown[player]
	if entry then
		shown[player] = nil
		if entry.gui then
			entry.gui:Destroy()
		end
	end
end

-- Draws a player's title again when they pick another one or come back with a new body.
local function refresh(player)
	local id = player:GetAttribute("Title") or ""
	local head = player.Character and player.Character:FindFirstChild("Head")
	local entry = shown[player]
	if entry and entry.id == id and entry.head == head then
		return entry
	end
	remove(player)
	entry = { id = id, head = head }
	shown[player] = entry
	local achievement = head and Achievements.get(id)
	if achievement then
		local drawing, parts = Titles.draw(achievement.Title, achievement.Rarity)
		entry.parts = parts
		entry.gui = make("BillboardGui", {
			Name = "PlayerTitle",
			Size = UDim2.fromOffset(WIDEST, 120),
			SizeOffset = Vector2.new(0, 0.5), -- grows upwards, away from the name
			StudsOffsetWorldSpace = Vector3.new(0, HEIGHT, 0),
			MaxDistance = STYLES[achievement.Rarity].Seen,
			LightInfluence = 0,
			Parent = head,
		}, { drawing })
	end
	return entry
end

function Titles.start()
	Players.PlayerRemoving:Connect(remove)
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for _, player in Players:GetPlayers() do
			local entry = refresh(player)
			if entry.parts then
				Titles.step(entry.parts, now)
			end
		end
		for index = #cards, 1, -1 do
			if cards[index].holder.Parent then
				Titles.step(cards[index].parts, now)
			else
				table.remove(cards, index)
			end
		end
	end)
end

return Titles
