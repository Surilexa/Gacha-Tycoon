-- Colours and building blocks shared by the HUD and every menu, so one change restyles them all.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)
local Formulas = require(game:GetService("ReplicatedStorage").Shared.Formulas)
local ArtifactModels = require(game:GetService("ReplicatedStorage").Shared.ArtifactModels)
local Rig = require(script.Parent.Rig)
local Sounds = require(script.Parent.Sounds)

local Theme = {
	Night = Color3.fromRGB(19, 18, 34),
	Panel = Color3.fromRGB(32, 30, 54),
	Row = Color3.fromRGB(45, 42, 74),
	Line = Color3.fromRGB(92, 86, 140),
	Accent = Color3.fromRGB(124, 104, 255),
	Good = Color3.fromRGB(46, 176, 124),
	Off = Color3.fromRGB(76, 73, 106),
	Danger = Color3.fromRGB(208, 72, 92),
	Text = Color3.fromRGB(246, 244, 255),
	Muted = Color3.fromRGB(180, 175, 212),
	Gold = Color3.fromRGB(255, 208, 84),
	Bold = Enum.Font.GothamBold,
	Black = Enum.Font.GothamBlack,
	Medium = Enum.Font.GothamMedium,
}

-- Buttons make a soft click unless they are Quiet.
function Theme.make(className, properties, children)
	local instance = Instance.new(className)
	if className == "TextButton" and not properties.Quiet then
		instance.Activated:Connect(function()
			Sounds.play("Click")
		end)
	end
	for key, value in properties do
		if key ~= "Parent" and key ~= "Quiet" then
			instance[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	instance.Parent = properties.Parent
	return instance
end
local make = Theme.make

function Theme.corner(radius)
	return make("UICorner", { CornerRadius = UDim.new(0, radius) })
end

function Theme.round()
	return make("UICorner", { CornerRadius = UDim.new(0.5, 0) })
end

function Theme.stroke(color, thickness, transparency)
	return make("UIStroke", {
		Color = color,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

-- The rainbow chrome of Ultimate companions. Put it on a stroke to run around the border ("turn"), or on a frame or
-- a label to shift back and forth ("slide"). The instance it goes on should be white.
local CHROME = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 96, 168)),
	ColorSequenceKeypoint.new(0.16, Color3.fromRGB(255, 204, 92)),
	ColorSequenceKeypoint.new(0.32, Color3.fromRGB(124, 255, 176)),
	ColorSequenceKeypoint.new(0.46, Color3.fromRGB(240, 255, 255)),
	ColorSequenceKeypoint.new(0.54, Color3.fromRGB(240, 255, 255)),
	ColorSequenceKeypoint.new(0.7, Color3.fromRGB(92, 196, 255)),
	ColorSequenceKeypoint.new(0.86, Color3.fromRGB(184, 116, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 96, 168)),
})
local rainbows = {}
function Theme.rainbow(motion, transparency)
	local gradient = make("UIGradient", { Name = "Rainbow", Rotation = 20, Color = CHROME, Transparency = NumberSequence.new(transparency or 0) })
	table.insert(rainbows, { gradient = gradient, motion = motion, added = os.clock() })
	return gradient
end

-- A border in a rarity's colour.
function Theme.rarityStroke(rarity, thickness, transparency)
	if rarity ~= "Ultimate" then
		return Theme.stroke(Theme.rarityColor(rarity), thickness, transparency)
	end
	local stroke = Theme.stroke(Color3.new(1, 1, 1), (thickness or 1) + 1, 0)
	Theme.rainbow("turn").Parent = stroke
	return stroke
end

-- A label in a rarity's colour.
function Theme.rarityText(rarity, label)
	if rarity == "Ultimate" then
		label.TextColor3 = Color3.new(1, 1, 1)
		Theme.rainbow("slide").Parent = label
	else
		label.TextColor3 = Theme.rarityColor(rarity)
	end
	return label
end

-- Darkens towards the bottom. Works on any background colour.
function Theme.shade(amount)
	local low = 1 - (amount or 0.25)
	return make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(low, low, low)),
	})
end

function Theme.frame(color, position, size, children, extra)
	local frame = make("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, Position = position, Size = size }, children)
	for key, value in extra or {} do
		frame[key] = value
	end
	return frame
end

function Theme.text(content, size, color, position, area, extra)
	local label = make("TextLabel", {
		BackgroundTransparency = 1,
		Font = Theme.Medium,
		Text = content,
		TextSize = size,
		TextColor3 = color,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = position,
		Size = area,
	})
	for key, value in extra or {} do
		label[key] = value
	end
	return label
end

-- Brightens the border while the mouse is over a button.
function Theme.hover(button, stroke, normal, bright)
	button.MouseEnter:Connect(function()
		TweenService:Create(stroke, TweenInfo.new(0.12), { Color = bright, Transparency = 0 }):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(stroke, TweenInfo.new(0.2), { Color = normal, Transparency = 0.4 }):Play()
	end)
end

function Theme.button(content, color, position, size, onClick)
	local stroke = Theme.stroke(color:Lerp(Theme.Text, 0.35), 1.5, 0.4)
	local button = make("TextButton", {
		Text = "",
		AutoButtonColor = true,
		BackgroundColor3 = color,
		Position = position,
		Size = size,
	}, {
		Theme.corner(9),
		Theme.shade(0.22),
		stroke,
		-- The label is separate so the shading does not dim the words.
		Theme.text(content, 14, Theme.Text, UDim2.new(), UDim2.fromScale(1, 1), {
			Name = "Label",
			Font = Theme.Bold,
			TextXAlignment = Enum.TextXAlignment.Center,
		}),
	})
	Theme.hover(button, stroke, stroke.Color, Theme.Text)
	button.Activated:Connect(onClick)
	return button
end

-- One small button per choice of how many levels a press buys, with the picked one lit. what is "level" for companions
-- (GameConfig.LevelSteps) or "perk" for rebirth upgrades (GameConfig.PerkSteps).
Theme.picked = { level = 1, perk = 1 }
function Theme.steps(what, position, size, onPick)
	local choices = if what == "perk" then GameConfig.PerkSteps else GameConfig.LevelSteps
	local row = make("Frame", { Name = "LevelSteps", BackgroundTransparency = 1, Position = position, Size = size })
	for index, step in choices do
		local button = Theme.button(if step == math.huge then "Max" else step .. "x", if step == Theme.picked[what] then Theme.Good else Theme.Off, UDim2.new((index - 1) / #choices, 2, 0, 0), UDim2.new(1 / #choices, -4, 1, 0), function()
			Theme.picked[what] = step
			onPick()
		end)
		button.Label.TextSize = 12
		button.Parent = row
	end
	return row
end

-- The button that buys levels for a companion: as many as were picked, or fewer when the cash runs out.
-- live runs an update now and again whenever the cash changes.
function Theme.levelButton(owned, position, size, live, onClick)
	local button = Theme.button("", Theme.Off, position, size, function()
		onClick(Theme.picked.level)
	end)
	button.Name = "LevelUp"
	live(function(cash)
		if owned.level >= GameConfig.Training.MaxLevel then
			button.Label.Text = "Max level"
			return
		end
		local count, cost = Formulas.affordLevels(owned.level, Theme.picked.level, cash)
		button.BackgroundColor3 = if count > 0 then Theme.Good else Theme.Off
		-- Out of reach, so show what the next level costs.
		button.Label.Text = (if count > 1 then "Level +" .. count else "Level up") .. "  $" .. Formulas.short(if count > 0 then cost else Formulas.trainCost(owned.level))
	end)
	return button
end

-- "⚔️ Melee" or "🎯 Ranged".
function Theme.className(companion)
	return (if companion.Class == "Ranged" then "🎯 " else "⚔️ ") .. companion.Class
end

-- For example "★★☆☆☆".
function Theme.stars(count)
	return string.rep("★", count) .. string.rep("☆", #GameConfig.Stars - count)
end

function Theme.rarityColor(rarity)
	return GameConfig.Rarities[rarity].Color
end

-- A close-up of a character model's face, or nil when the companion has no model.
local function modelPicture(companion)
	local rig = Rig.new(companion.Model, 1)
	local head = rig and rig.model:FindFirstChild("Face")
	if not head then
		return nil
	end
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	local face = head.Position + Vector3.new(0, 0.25, 0)
	camera.CFrame = CFrame.lookAt(face + Vector3.new(1.9, 0.3, -5), face)
	local view = make("ViewportFrame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Ambient = Color3.fromRGB(190, 185, 200),
		LightColor = Color3.fromRGB(255, 246, 230),
		LightDirection = Vector3.new(-1, -1.5, 2),
		CurrentCamera = camera,
	}, { camera })
	rig.model.Parent = view
	return view
end

-- A profile picture. Uses the companion's Image when it has one, then its model, otherwise draws a simple face.
-- rarity is only needed for a companion that has evolved.
function Theme.portrait(id, position, size, rarity)
	local companion = Formulas.getCompanion(id)
	rarity = rarity or companion.Rarity
	local color = Theme.rarityColor(rarity)
	local dark = color:Lerp(Theme.Night, 0.72)
	local content
	local view = if companion.Image == "" and companion.Model then modelPicture(companion) else nil
	if view then
		content = { view }
	elseif companion.Image ~= "" then
		content = { make("ImageLabel", { Image = companion.Image, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop }, { make("UICorner", { CornerRadius = UDim.new(0.2, 0) }) }) }
	else
		local skin = Color3.fromRGB(255, 226, 206)
		local function blob(tint, x, y, width, height, radius)
			return Theme.frame(tint, UDim2.fromScale(x, y), UDim2.fromScale(width, height), { make("UICorner", { CornerRadius = UDim.new(radius, 0) }) })
		end
		content = {
			blob(color:Lerp(Theme.Night, 0.25), 0.17, 0.14, 0.66, 0.68, 0.45), -- hair behind
			blob(skin, 0.24, 0.3, 0.52, 0.5, 0.45), -- face
			blob(color, 0.2, 0.17, 0.6, 0.24, 0.45), -- fringe
			blob(Theme.Night, 0.35, 0.5, 0.08, 0.14, 0.5), -- eyes
			blob(Theme.Night, 0.57, 0.5, 0.08, 0.14, 0.5),
		}
	end
	return Theme.frame(dark, position, size, {
		make("UICorner", { CornerRadius = UDim.new(0.2, 0) }),
		Theme.rarityStroke(rarity, 2),
		table.unpack(content),
	}, { ClipsDescendants = true })
end

-- Green when there is enough of something, gold when it is close, red when it is far off.
function Theme.compare(have, need)
	return if have >= need then Color3.fromRGB(110, 230, 150) elseif have >= need * 0.4 then Theme.Gold else Color3.fromRGB(255, 122, 122)
end

-- A square picture of any item. pixels is the drawn size, needed to scale the gear icons.
function Theme.picture(id, position, pixels)
	local size = UDim2.fromOffset(pixels, pixels)
	if Formulas.getCompanion(id) then
		return Theme.portrait(id, position, size)
	end
	local gear = Formulas.getGear(id)
	local color = Theme.rarityColor(gear.Rarity)
	return Theme.frame(color:Lerp(Theme.Night, 0.68), position, size, {
		make("UICorner", { CornerRadius = UDim.new(0.2, 0) }),
		Theme.stroke(color, 2),
		Theme.text(Formulas.getGearSlot(gear.Slot).Icon, pixels * 0.56, Theme.Text, UDim2.new(), UDim2.fromScale(1, 1), { TextXAlignment = Enum.TextXAlignment.Center }),
	})
end

-- How to look at an artifact of each slot: the middle of it, how much has to fit, and from where.
local VIEWS = {
	Hat = { Vector3.new(0, 0.75, 0), 3.1, Vector3.new(0.5, 0.35, -1) },
	Necklace = { Vector3.new(0, -0.7, -0.5), 1.9, Vector3.new(0.2, 0.1, -1) },
	Bracelet = { Vector3.new(0, 0.1, 0), 2, Vector3.new(-1, 0.4, -0.5) },
	Weapon = { Vector3.new(0, 0.3, 0), 6.6, Vector3.new(0.25, 0, 1) },
}

-- A small 3D view of an artifact. Dark while it has not been found.
function Theme.artifactPicture(id, position, size, found)
	local artifact = Formulas.getArtifact(id)
	local view = VIEWS[artifact.Slot]
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.CFrame = CFrame.lookAt(view[1] + view[3].Unit * view[2] * 1.9, view[1])
	local color = Theme.rarityColor(artifact.Rarity)
	local viewport = make("ViewportFrame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Ambient = Color3.fromRGB(190, 185, 200),
		LightColor = Color3.fromRGB(255, 246, 230),
		LightDirection = -view[3] + Vector3.new(0.4, -1, 0),
		ImageColor3 = if found == false then Color3.new(0.08, 0.08, 0.12) else Color3.new(1, 1, 1),
		CurrentCamera = camera,
	}, { camera })
	for _, piece in ArtifactModels.build(id, 1) do
		piece.part.CFrame = if artifact.Slot == "Weapon" then CFrame.Angles(0, 0, math.rad(-35)) * piece.frame else piece.frame
		piece.part.Parent = viewport
	end
	return Theme.frame(color:Lerp(Theme.Night, if found == false then 0.88 else 0.68), position, size, {
		make("UICorner", { CornerRadius = UDim.new(0.14, 0) }),
		Theme.stroke(color, 1.5, if found == false then 0.7 else 0.2),
		viewport,
	}, { ClipsDescendants = true })
end

-- A player's own character with these artifact looks on. It takes a moment to load from Roblox, so the frame starts empty.
local bodies = {} -- [user id] = the character without artifacts
function Theme.character(userId, looks, position, size)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	local world = Instance.new("WorldModel")
	local viewport = make("ViewportFrame", {
		Name = "Character",
		BackgroundTransparency = 1,
		Position = position,
		Size = size,
		Ambient = Color3.fromRGB(180, 176, 196),
		LightColor = Color3.fromRGB(255, 246, 230),
		LightDirection = Vector3.new(-0.6, -1, 1),
		CurrentCamera = camera,
	}, { camera, world })
	task.spawn(function()
		if not bodies[userId] then
			local ok, model = pcall(Players.CreateHumanoidModelFromUserId, Players, userId)
			if not ok then
				Theme.text("Character not available", 12, Theme.Muted, UDim2.new(), UDim2.fromScale(1, 1), { TextXAlignment = Enum.TextXAlignment.Center, Parent = viewport })
				return
			end
			bodies[userId] = model
		end
		if not viewport.Parent then
			return -- the menu was drawn again meanwhile
		end
		local model = bodies[userId]:Clone()
		model.Parent = world
		ArtifactModels.dress(model, looks)
		local root = model:FindFirstChild("HumanoidRootPart")
		if root then
			local middle = root.Position + Vector3.new(0, 0.25, 0)
			camera.CFrame = CFrame.lookAt(root.CFrame:PointToWorldSpace(Vector3.new(3.4, 1.2, -13)), middle)
		end
	end)
	return viewport
end

-- A sunburst centred on a point. Turn the returned frame's Rotation to spin it.
function Theme.rays(color, center, radius, count, strength)
	local holder = Theme.frame(color, center, UDim2.fromOffset(radius * 2, radius * 2), nil, {
		Name = "Rays",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
	})
	for index = 1, count do
		-- Each beam crosses the whole circle, so it draws two rays.
		Theme.frame(color, UDim2.fromScale(0.5, 0.5), UDim2.new(0, radius * 0.16, 1, 0), {
			make("UIGradient", {
				Rotation = 90,
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.5, 1 - strength),
					NumberSequenceKeypoint.new(1, 1),
				}),
			}),
		}, { AnchorPoint = Vector2.new(0.5, 0.5), Rotation = index * 180 / count, Parent = holder })
	end
	return holder
end

-- Exact odds with trailing zeros removed, such as "0.2%".
function Theme.odds(value)
	local digits = string.format("%.6f", value):gsub("%.?0+$", "")
	return digits .. "%"
end

-- A scrolling column. Rows are placed by LayoutOrder.
function Theme.list(parent, position, size)
	return make("ScrollingFrame", {
		Name = "List",
		Position = position,
		Size = size,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = parent,
	}, { make("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }) })
end

-- Fills a frame with a backdrop that gets richer with rarity: a plain wash for Common, then a brighter
-- gradient, then stars, a moving band of light for Epic and Legendary, and rainbow chrome for Ultimate. The frame must be
-- white.
local sheens = {}
function Theme.rarityBackdrop(parent, rarity, radius)
	local rank = table.find(GameConfig.RarityOrder, rarity)
	local color = Theme.rarityColor(rarity)
	local deep = color:Lerp(Theme.Night, 0.82)
	local bright = color:Lerp(Theme.Night, 0.62 - rank * 0.05)
	local gradient = make("UIGradient", {
		Name = "Wash",
		Rotation = 20,
		Color = ColorSequence.new(bright, deep),
	})
	gradient.Parent = parent
	if rarity == "Ultimate" then
		gradient.Color = ColorSequence.new(Color3.fromRGB(70, 44, 110), Color3.fromRGB(16, 14, 40))
		Theme.frame(Color3.new(1, 1, 1), UDim2.new(), UDim2.fromScale(1, 1), { Theme.corner(radius), Theme.rainbow("slide", 0.5) }, { Name = "Chrome", Parent = parent })
	end
	local spots = { { 0.44, 0.1, 9 }, { 0.93, 0.5, 13 }, { 0.62, 0.62, 8 }, { 0.75, 0.04, 11 }, { 0.3, 0.7, 10 }, { 0.86, 0.78, 9 } }
	for index = 1, math.min(#spots, math.max(0, rank - 2) * 2) do
		local spot = spots[index]
		Theme.text("✦", spot[3], color:Lerp(Theme.Text, 0.4), UDim2.fromScale(spot[1], spot[2]), UDim2.fromOffset(14, 14), { Name = "Star", TextTransparency = 0.55, Parent = parent })
	end
	if rank >= 4 then
		local band = make("UIGradient", {
			Rotation = 20,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.42, 1),
				NumberSequenceKeypoint.new(0.5, 0.72),
				NumberSequenceKeypoint.new(0.58, 1),
				NumberSequenceKeypoint.new(1, 1),
			}),
		})
		Theme.frame(color:Lerp(Theme.Text, 0.6), UDim2.new(), UDim2.fromScale(1, 1), { Theme.corner(radius), band }, { Name = "Sheen", Parent = parent })
		table.insert(sheens, band)
	end
end

-- Slides the bands of light across, with a rest between passes.
function Theme.animate(now)
	for index = #sheens, 1, -1 do
		local band = sheens[index]
		if band.Parent then
			band.Offset = Vector2.new(-1 + 2 * math.min(1, (now % 4) / 1.2), 0)
		else
			table.remove(sheens, index)
		end
	end
	for index = #rainbows, 1, -1 do
		local entry = rainbows[index]
		if entry.gradient.Parent then
			if entry.motion == "turn" then
				entry.gradient.Rotation = now * 90 % 360
			else
				entry.gradient.Offset = Vector2.new(0.4 * math.sin(now * 1.3), 0)
			end
		elseif now - entry.added > 5 then
			table.remove(rainbows, index)
		end
	end
end

-- Right-click with a mouse, or hold with a finger.
function Theme.onRightClick(button, run)
	button.MouseButton2Click:Connect(run)
	button.TouchLongPress:Connect(function(_, state)
		if state == Enum.UserInputState.Begin then
			run()
		end
	end)
end

function Theme.clear(parent)
	for _, child in parent:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

function Theme.percent(value)
	return string.format("%d%%", value * 100 + 0.5)
end

return Theme
