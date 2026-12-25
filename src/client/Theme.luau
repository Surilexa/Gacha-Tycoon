-- Colours and building blocks shared by the HUD and every menu, so one change restyles them all.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)
local Formulas = require(game:GetService("ReplicatedStorage").Shared.Formulas)
local OutfitModels = require(game:GetService("ReplicatedStorage").Shared.OutfitModels)
local GearModels = require(script.Parent.GearModels)
local Glyphs = require(script.Parent.Glyphs)
local Rig = require(script.Parent.Rig)
local Sounds = require(script.Parent.Sounds)
local Spin = require(script.Parent.Spin)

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
-- The same for Mythic equipment, in molten red.
local MOLTEN = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(196, 16, 36)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 62, 58)),
	ColorSequenceKeypoint.new(0.46, Color3.fromRGB(255, 196, 170)),
	ColorSequenceKeypoint.new(0.54, Color3.fromRGB(255, 196, 170)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(255, 62, 58)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(196, 16, 36)),
})
local rainbows = {}
function Theme.rainbow(motion, transparency, rarity)
	local gradient = make("UIGradient", { Name = "Rainbow", Rotation = 20, Color = if rarity == "Mythic" then MOLTEN else CHROME, Transparency = NumberSequence.new(transparency or 0) })
	table.insert(rainbows, { gradient = gradient, motion = motion, added = os.clock() })
	return gradient
end

-- Whether a rarity gets the moving colours.
function Theme.isTop(rarity)
	return rarity == "Ultimate" or rarity == "Mythic"
end

-- The ribbon over a top prize.
function Theme.rarityTitle(rarity)
	return if Theme.isTop(rarity) then "✦  " .. rarity:upper() .. "  ✦" else "★  " .. rarity:upper() .. "  ★"
end

-- A border in a rarity's colour.
function Theme.rarityStroke(rarity, thickness, transparency)
	if not Theme.isTop(rarity) then
		return Theme.stroke(Theme.rarityColor(rarity), thickness, transparency)
	end
	local stroke = Theme.stroke(Color3.new(1, 1, 1), (thickness or 1) + 1, 0)
	Theme.rainbow("turn", 0, rarity).Parent = stroke
	return stroke
end

-- A label in a rarity's colour.
function Theme.rarityText(rarity, label)
	if Theme.isTop(rarity) then
		label.TextColor3 = Color3.new(1, 1, 1)
		Theme.rainbow("slide", 0, rarity).Parent = label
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

-- A hero's picture that opens their info. It grows a little under the mouse, and the "i" tells phone players to press it.
function Theme.infoPortrait(id, position, pixels, rarity, onClick)
	local grow = make("UIScale", {})
	local button = make("TextButton", {
		Name = "Info_" .. id,
		Text = "",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = position + UDim2.fromOffset(pixels / 2, pixels / 2),
		Size = UDim2.fromOffset(pixels, pixels),
		ZIndex = 3,
	}, {
		grow,
		Theme.portrait(id, UDim2.new(), UDim2.fromScale(1, 1), rarity),
		Theme.frame(Theme.Accent, UDim2.new(1, -10, 0, -6), UDim2.fromOffset(16, 16), {
			Theme.round(),
			Theme.text("i", 12, Theme.Text, UDim2.new(), UDim2.fromScale(1, 1), { Font = Theme.Black, TextXAlignment = Enum.TextXAlignment.Center }),
		}, { Name = "Mark", ZIndex = 4 }),
	})
	button.MouseEnter:Connect(function()
		TweenService:Create(grow, TweenInfo.new(0.12), { Scale = 1.12 }):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(grow, TweenInfo.new(0.15), { Scale = 1 }):Play()
	end)
	button.Activated:Connect(onClick)
	return button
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
-- It turns golden, with a star, when the press teaches the companion something new.
function Theme.levelButton(id, owned, position, size, live, onClick)
	local button = Theme.button("", Theme.Off, position, size, function()
		onClick(Theme.picked.level)
	end)
	button.Name = "LevelUp"
	local lesson -- the level of the next ability
	for _, index in Formulas.abilityOrder(id) do
		local level = Formulas.abilityLevel(id, index)
		if level > owned.level then
			lesson = math.min(lesson or level, level)
		end
	end
	live(function(cash)
		if owned.level >= GameConfig.Training.MaxLevel then
			button.Label.Text = "Max level"
			return
		end
		local count, cost = Formulas.affordLevels(owned.level, Theme.picked.level, cash)
		local golden = lesson ~= nil and count > 0 and owned.level + count >= lesson
		button.BackgroundColor3 = if golden then Theme.Gold elseif count > 0 then Theme.Good else Theme.Off
		button.Label.TextColor3 = if golden then Color3.fromRGB(74, 40, 4) else Theme.Text
		-- The levels gained and what they cost together. Out of reach, it shows what the next level costs.
		button.Label.Text = (if golden then "★ " else "") .. (if count > 0 then string.format("+%d Lv.", count) else "Level up") .. "  $" .. Formulas.short(if count > 0 then cost else Formulas.trainCost(owned.level))
	end)
	return button
end

-- How a companion fights and what it is for, such as "Ranged, support".
local ROLES = { Damage = "damage", Support = "support", Debuff = "debuffer" }
function Theme.className(companion)
	return companion.Class .. ", " .. ROLES[companion.Role]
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

-- The sign of a stat, which is the same on everything that gives it. behind is the colour it is drawn on.
function Theme.statSign(stat, position, pixels, behind, color)
	return Glyphs.draw(stat, color or Glyphs.StatColors[stat], behind or Theme.Night, position, UDim2.fromOffset(pixels, pixels))
end

-- What a piece of equipment looks like, without a background. Fills its parent.
local gearLooks = {} -- [gear id] = the finished view, which is copied from then on
function Theme.gearLook(id, transparency)
	if not gearLooks[id] then
		local gear = Formulas.getGear(id)
		local camera = Instance.new("Camera")
		camera.FieldOfView = 30
		camera.CFrame = CFrame.lookAt(Vector3.new(2.2, 1.2, -9.6), Vector3.zero)
		local view = make("ViewportFrame", {
			Name = "Look_" .. id,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Ambient = Color3.fromRGB(185, 182, 200),
			LightColor = Color3.fromRGB(255, 246, 230),
			LightDirection = Vector3.new(-0.6, -1, 1.4),
			CurrentCamera = camera,
		}, { camera })
		for _, part in GearModels.build(gear, Theme.rarityColor(gear.Rarity)) do
			part.Parent = view
		end
		gearLooks[id] = view
	end
	local copy = gearLooks[id]:Clone()
	copy.CurrentCamera = copy:FindFirstChildOfClass("Camera")
	copy.ImageTransparency = transparency or 0
	return copy
end

-- A square with a piece of equipment: its look, its rarity's border and the sign of its stat in the corner. size is in
-- pixels or in shares of the parent. Without an id it shows what belongs in that slot, faintly.
function Theme.gearPicture(id, slotName, position, size, radius)
	local gear = if id then Formulas.getGear(id) else nil
	local color = if gear then Theme.rarityColor(gear.Rarity) else Theme.Line
	return Theme.frame(if gear then color:Lerp(Theme.Night, 0.68) else Theme.Night, position, size, {
		make("UICorner", { CornerRadius = UDim.new(radius or 0.2, 0) }),
		if gear then Theme.rarityStroke(gear.Rarity, 2) else Theme.stroke(color, 1.5, 0.6),
		Theme.gearLook(id or slotName .. "_Common", if gear then 0 else 0.7),
		if gear then Theme.frame(Theme.Night, UDim2.fromScale(0.62, 0.62), UDim2.fromScale(0.42, 0.42), {
			Theme.round(),
			Theme.stroke(Glyphs.StatColors[gear.Stat], 1, 0.35),
			Glyphs.draw(gear.Stat, Glyphs.StatColors[gear.Stat], Theme.Night, UDim2.fromScale(0.16, 0.16), UDim2.fromScale(0.68, 0.68)),
		}, { Name = "Stat", ZIndex = 2 }) else nil,
	})
end

-- A square picture of any item, pixels wide.
function Theme.picture(id, position, pixels)
	local size = UDim2.fromOffset(pixels, pixels)
	if Formulas.getCompanion(id) then
		return Theme.portrait(id, position, size)
	end
	return Theme.gearPicture(id, nil, position, size)
end

-- A small 3D view of a creature, seen from the front and a little to the side. Nil when there is no such model.
function Theme.creature(name)
	local rig = Rig.new(name, 1)
	if not rig then
		return nil
	end
	local middle, span = Vector3.new(0, rig.top * 0.48, 0), math.max(rig.top, GameConfig.CreatureSpan * 1.25)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.CFrame = CFrame.lookAt(middle + Vector3.new(0.75, 0.35, -1).Unit * span * 2.3, middle)
	rig.model.Parent = nil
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

-- How to look at an outfit piece of each slot: the middle of it, how much has to fit, and from where.
local VIEWS = {
	Head = { Vector3.new(0, 0.85, 0), 4, Vector3.new(0.45, 0.3, -1) },
	Face = { Vector3.new(0, 0.1, -0.4), 2.2, Vector3.new(0.35, 0.12, -1) },
	Weapon = { Vector3.new(0, 0.2, 0), 6.4, Vector3.new(0.3, 0.1, 1) },
	Hand = { Vector3.new(0, 0.6, 0), 1.9, Vector3.new(0.4, 0.25, -1) },
	Back = { Vector3.new(0, 0.6, 0), 9.5, Vector3.new(0.15, 0.05, 1) },
	Outfit = { Vector3.new(0, -2, 0), 5.2, Vector3.new(0.4, 0.15, -1) },
	Neck = { Vector3.new(0, -0.05, 0), 1.9, Vector3.new(0.25, 0.25, -1) },
	Legs = { Vector3.new(0, -2.2, 0), 3.4, Vector3.new(0.4, 0.2, -1) },
	Feet = { Vector3.new(0, -3.2, 0), 3.4, Vector3.new(0.6, 0.3, -1) },
	-- Some are better seen another way than the rest of their slot.
	Head_SatinBow = { Vector3.new(0, 0, 0.3), 3.2, Vector3.new(0.5, 0.2, 1) },
	Outfit_RibbonHoodie = { Vector3.new(0, -1.3, 0), 4.2, Vector3.new(0.4, 0.15, -1) },
	Outfit_NightBat = { Vector3.new(0, -1, 0), 3.7, Vector3.new(0.4, 0.15, -1) },
	Outfit_SignalRunner = { Vector3.new(0, -1, 0), 3.7, Vector3.new(0.4, 0.15, -1) },
	Head_NightBat = { Vector3.new(0, 0.2, 0), 2.9, Vector3.new(0.45, 0.2, -1) },
	Head_SignalHood = { Vector3.new(0, 0.1, 0), 2.6, Vector3.new(0.55, 0.2, -1) },
	Outfit_Foxfire = { Vector3.new(0, -1.5, 0), 4.6, Vector3.new(0.4, 0.15, -1) },
	Head_Foxfire = { Vector3.new(0, 0.6, 0), 3, Vector3.new(0.35, 0.15, -1) },
	Back_NineFlames = { Vector3.new(0, 0.9, 0), 8, Vector3.new(0.15, 0.1, 1) },
	Legs_SignalRunner = { Vector3.new(0, -2.7, 0), 3.6, Vector3.new(0.4, 0.15, -1) },
}
-- From where the pieces of sets and the hairstyles are seen. How far away follows from their size.
local MESH_VIEWS = { Hair = Vector3.new(0.5, 0.15, -1), Back = Vector3.new(0.45, 0.1, 1), Head = Vector3.new(0.4, 0.2, -1) }

local function viewOf(item)
	local middle, size = OutfitModels.box(item.Id)
	if not middle then
		return VIEWS[item.Id] or VIEWS[item.Slot]
	end
	local room = if item.Slot == "Hair" then 1.08 else 1.25 -- the front of blocky pieces comes closer to the camera
	return { middle, math.max(size.Y, size.X * 0.95, size.Z * 0.8) * room, MESH_VIEWS[item.Slot] or Vector3.new(0.45, 0.15, -1) }
end

local SKIN = Color3.fromRGB(226, 196, 178) -- of the mannequins

-- A mannequin of the usual size in these looks, with the middle of its head at the origin.
local function mannequin(looks)
	local model = Instance.new("Model")
	local function limb(name, size, x, y, shape)
		local part = OutfitModels.shape({ size = size, color = SKIN, shape = shape }, 1)
		part.Name, part.CFrame, part.Parent = name, CFrame.new(x, y, 0), model
	end
	limb("Head", Vector3.one * 1.2, 0, 0, "Ball")
	limb("UpperTorso", Vector3.new(2, 1.6, 1), 0, -1.4)
	limb("LowerTorso", Vector3.new(2, 0.4, 1), 0, -2.4)
	for side, x in { Left = -1, Right = 1 } do
		limb(side .. "UpperArm", Vector3.new(1, 1.17, 1), x * 1.5, -1.23)
		limb(side .. "LowerArm", Vector3.new(1, 1.05, 1), x * 1.5, -1.82)
		limb(side .. "Hand", Vector3.new(1, 0.3, 1), x * 1.5, -2.45)
		limb(side .. "UpperLeg", Vector3.new(1, 1.2, 1), x * 0.5, -3.02)
		limb(side .. "LowerLeg", Vector3.new(1, 1.2, 1), x * 0.5, -3.8)
		limb(side .. "Foot", Vector3.new(1, 0.3, 1), x * 0.5, -4.45)
	end
	OutfitModels.dress(model, looks)
	return model
end

-- Long lists show many models, and every one costs memory. So a picture is only filled once it is close to the visible part of its list,
-- and emptied again when it is far away.
local pictures = {} -- { view, fill = adds the models, added, list, full }
local function look(entry)
	local view = entry.view
	entry.list = entry.list or view:FindFirstAncestorOfClass("ScrollingFrame")
	local list, away = entry.list, 0 -- how many lists long the way to it is
	if list and list.AbsoluteSize.Y > 0 then
		local offset = view.AbsolutePosition + view.AbsoluteSize / 2 - list.AbsolutePosition
		away = math.max(-offset.X / list.AbsoluteSize.X, offset.X / list.AbsoluteSize.X - 1, -offset.Y / list.AbsoluteSize.Y, offset.Y / list.AbsoluteSize.Y - 1)
	end
	if away < 0.5 and not entry.full then
		entry.full = true
		entry.fill(view)
	elseif away > 2 and entry.full then
		entry.full = false
		for _, child in view:GetChildren() do
			if child:IsA("PVInstance") then
				child:Destroy()
			end
		end
	end
end

local function whenSeen(view, fill)
	local entry = { view = view, fill = fill, added = os.clock() }
	table.insert(pictures, entry)
	task.defer(function()
		if view.Parent then
			look(entry)
		end
	end)
	return view
end

-- A mannequin that wears all of these outfit pieces, from the front and a little to the side.
function Theme.setPicture(pieces, position, size)
	local looks = {}
	for _, piece in pieces do
		looks[piece.Slot] = piece.Id
	end
	local camera, middle, way = Instance.new("Camera"), Vector3.new(0, -1.9, 0), Vector3.new(0.45, 0.12, -1)
	camera.FieldOfView = 30
	camera.CFrame = CFrame.lookAt(middle + way.Unit * 13.4, middle)
	return whenSeen(make("ViewportFrame", {
		Name = "Mannequin", BackgroundTransparency = 1, Position = position, Size = size, Ambient = Color3.fromRGB(190, 185, 200),
		LightColor = Color3.fromRGB(255, 246, 230), LightDirection = Vector3.new(-0.6, -1, 1), CurrentCamera = camera,
	}, { camera }), function(view)
		mannequin(looks).Parent = view
	end)
end

-- A small 3D view of an outfit piece.
function Theme.outfitPicture(id, position, size)
	local item = Formulas.getAccessory(id)
	local view = viewOf(item)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.CFrame = CFrame.lookAt(view[1] + view[3].Unit * view[2] * 1.9, view[1])
	local color = Theme.rarityColor(item.Rarity)
	local viewport = whenSeen(make("ViewportFrame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Ambient = Color3.fromRGB(190, 185, 200),
		LightColor = Color3.fromRGB(255, 246, 230),
		LightDirection = -view[3] + Vector3.new(0.4, -1, 0),
		CurrentCamera = camera,
	}, { camera }), function(viewport)
		for _, piece in OutfitModels.build(id, 1) do
			-- Weapons lie from corner to corner.
			piece.part.CFrame = if item.Slot == "Weapon" then CFrame.Angles(0, 0, math.rad(-40)) * piece.frame else piece.frame
			piece.part.Parent = viewport
		end
		if item.Slot == "Hair" then
			OutfitModels.shape({ size = Vector3.one * 1.2, color = SKIN, shape = "Ball" }, 1).Parent = viewport
		end
	end)
	return Theme.frame(color:Lerp(Theme.Night, 0.68), position, size, {
		make("UICorner", { CornerRadius = UDim.new(0.14, 0) }),
		Theme.stroke(color, 1.5, 0.2),
		viewport,
	}, { ClipsDescendants = true })
end

-- Characters take a moment to load from Roblox and are then kept. This one waits. When Roblox has none, a player who is here
-- is copied as they stand. Returns nil when that does not work either.
local bodies = {} -- [user id, and "+" for the body that clothes are made for] = the character without an outfit
local function bodyOf(userId, dressed)
	local key = userId .. if dressed then "+" else ""
	if not bodies[key] then
		local ok, model = pcall(function()
			local look = Players:GetHumanoidDescriptionFromUserId(userId)
			return Players:CreateHumanoidModelFromDescription(if dressed then OutfitModels.withBody(look) else look, Enum.HumanoidRigType.R15)
		end)
		bodies[key] = if ok then model else nil
	end
	local player = Players:GetPlayerByUserId(userId)
	local character = if bodies[key] then nil else player and player.Character
	if character then
		character.Archivable = true -- characters cannot be copied otherwise
		return character:Clone()
	end
	return bodies[key]
end

-- A round picture of a player's own face, in a gold ring. A plain smiling head stands in until the character is there.
function Theme.face(userId, pixels)
	local function blob(color, x, y, width, height, radius)
		return Theme.frame(color, UDim2.fromScale(x, y), UDim2.fromScale(width, height), { make("UICorner", { CornerRadius = UDim.new(radius, 0) }) })
	end
	local yellow = Color3.fromRGB(255, 208, 74)
	local plain = make("Frame", { Name = "Plain", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, {
		blob(yellow, 0.36, 0.13, 0.28, 0.14, 0.25), blob(yellow, 0.22, 0.22, 0.56, 0.6, 0.28), blob(Theme.Night, 0.35, 0.42, 0.08, 0.12, 0.5),
		blob(Theme.Night, 0.57, 0.42, 0.08, 0.12, 0.5), blob(Theme.Night, 0.38, 0.65, 0.24, 0.06, 0.5),
	})
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	local world = Instance.new("WorldModel")
	local view = make("ViewportFrame", {
		Name = "Face", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = Color3.fromRGB(190, 185, 200),
		LightColor = Color3.fromRGB(255, 246, 230), LightDirection = Vector3.new(-0.6, -1, 1), CurrentCamera = camera,
	}, { camera, world, Theme.round() })
	task.spawn(function()
		local body = bodyOf(userId)
		if not body then
			return
		end
		local model = body:Clone()
		model.Parent = world
		local root = model:FindFirstChild("HumanoidRootPart")
		if root then
			local head = model:FindFirstChild("Head")
			local middle = if head then head.Position else root.Position + Vector3.new(0, 1.5, 0)
			local size = if head then math.max(head.Size.Y, 0.8) else 1.2
			camera.CFrame = CFrame.lookAt(middle + root.CFrame:VectorToWorldSpace(Vector3.new(0.26, 0.06, -0.96)) * size * 3.7, middle + Vector3.new(0, size * 0.08, 0))
			-- Only the head and what it wears.
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") and (part.Position - middle).Magnitude > size then
					part.Transparency = 1
				end
			end
			plain.Visible = false
		end
	end)
	return Theme.frame(Color3.new(1, 1, 1), UDim2.new(), UDim2.fromOffset(pixels, pixels), {
		Theme.round(),
		Theme.stroke(Theme.Gold, 2.5),
		make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(96, 170, 255), Color3.fromRGB(34, 62, 150)) }),
		plain,
		view,
	}, { Name = "FaceIcon" })
end

-- Two round arrows, like the front half of a ring on the floor. They show that a character can be turned around.
function Theme.spinArrows(center, width, height)
	local ring = make("Frame", { Name = "Arrows", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = center, Size = UDim2.fromOffset(width, height) })
	local function at(turn)
		return Vector2.new(width / 2 + math.sin(turn) * (width / 2 - 8), 4 + math.cos(turn) * (height - 8))
	end
	local function line(from, to)
		local way, middle = to - from, (from + to) / 2
		Theme.frame(Color3.new(1, 1, 1), UDim2.fromOffset(middle.X, middle.Y), UDim2.fromOffset(way.Magnitude + 2, 3), { Theme.corner(2) }, {
			Name = "Line", AnchorPoint = Vector2.new(0.5, 0.5), Rotation = math.deg(math.atan2(way.Y, way.X)), BackgroundTransparency = 0.15, Parent = ring,
		})
	end
	for _, side in { -1, 1 } do
		for index = 0, 7 do
			line(at(side * (0.16 + index * 0.16)), at(side * (0.16 + (index + 1) * 0.16)))
		end
		local tip, before = at(side * 1.5), at(side * 1.2)
		local back = (before - tip).Unit * 10
		for _, turn in { -0.62, 0.62 } do
			line(tip, tip + Vector2.new(back.X * math.cos(turn) - back.Y * math.sin(turn), back.X * math.sin(turn) + back.Y * math.cos(turn)))
		end
	end
	return ring
end

-- A player's own character with this outfit on. With hands "small" the player can spin it, and with "large" also zoom in (see Spin). The
-- frame starts empty.
function Theme.character(userId, looks, position, size, hands)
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
	if hands then
		local button = make("TextButton", { Name = "Spin", Quiet = true, Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = viewport })
		Spin.handle(button, hands == "large")
		if hands == "small" then
			Theme.spinArrows(UDim2.new(0.5, 0, 1, -1), 128, 30).Parent = button
		end
	end
	task.spawn(function()
		local body = bodyOf(userId, OutfitModels.needsBody(looks))
		if not body then
			Theme.text("Character not available", 12, Theme.Muted, UDim2.new(), UDim2.fromScale(1, 1), { TextXAlignment = Enum.TextXAlignment.Center, Parent = viewport })
			return
		end
		local model = body:Clone()
		model.Parent = world
		OutfitModels.dress(model, looks)
		local root = model:FindFirstChild("HumanoidRootPart")
		if root then
			Spin.add(viewport, camera, root.CFrame, hands == "large", if looks.Hand then 1.35 else 1)
		end
	end)
	return viewport
end

-- The badge a level is shown on. It grows from a plain diamond to a star, and takes the colours of its rarity.
function Theme.levelBadge(level, position, pixels)
	local rarity, rank = Formulas.levelBadge(level)
	local color = Theme.rarityColor(rarity)
	local function plate(turn, share, shade, thickness)
		local side = pixels * share
		local plain = Theme.frame(color:Lerp(Theme.Night, shade), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(side, side), { Theme.corner(math.floor(side * 0.16)), Theme.shade(0.35), Theme.rarityStroke(rarity, thickness) }, { Name = "Plate", AnchorPoint = Vector2.new(0.5, 0.5), Rotation = turn })
		return plain
	end
	local badge = make("Frame", { Name = "LevelBadge", BackgroundTransparency = 1, Position = position, Size = UDim2.fromOffset(pixels, pixels) })
	if rank >= 5 then
		plate(22.5, 0.74, 0.6, 1).Parent = badge
		plate(67.5, 0.74, 0.6, 1).Parent = badge
	end
	if rank >= 3 then
		plate(0, 0.74, 0.45, 1).Parent = badge
	end
	plate(45, 0.74, 0.25, if rank >= 2 then 2 else 1.5).Parent = badge
	if rank >= 4 then
		-- Light across the front plate, and a gem at the top.
		local gem = pixels * 0.2
		Theme.frame(color:Lerp(Color3.new(1, 1, 1), 0.6), UDim2.new(0.5, 0, 0, -pixels * 0.03), UDim2.fromOffset(gem, gem), { Theme.corner(2), Theme.stroke(Theme.Night, 1) }, { Name = "Gem", AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 45, Parent = badge })
	end
	local digits = #tostring(level)
	Theme.text(tostring(level), pixels * (if digits <= 2 then 0.42 elseif digits == 3 then 0.33 else 0.27), Theme.Text, UDim2.new(), UDim2.fromScale(1, 1), { Name = "Level", Font = Theme.Black, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.2, Parent = badge })
	return badge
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

-- One button for each place on the body an outfit piece can go, with how many of those the player has. columns is how many
-- stand beside each other. first and last are more buttons, before and after those.
function Theme.accessoryTabs(chosen, state, position, width, onPick, columns, first, last)
	local tabs, found, all = {}, {}, {}
	for _, accessory in Formulas.accessoriesByRarity() do
		all[accessory.Slot] = (all[accessory.Slot] or 0) + 1
		found[accessory.Slot] = (found[accessory.Slot] or 0) + (if state.accessories.owned[accessory.Id] then 1 else 0)
	end
	for _, name in first or {} do
		table.insert(tabs, { name = name, label = name })
	end
	for _, slot in GameConfig.AccessorySlots do
		table.insert(tabs, { name = slot.Name, label = string.format("%s\n%d/%d", slot.Label or slot.Name, found[slot.Name] or 0, all[slot.Name] or 0) })
	end
	for _, name in last or {} do
		table.insert(tabs, { name = name, label = name })
	end
	columns = columns or #tabs
	local each = width / columns
	local row = make("Frame", { Name = "AccessoryTabs", BackgroundTransparency = 1, Position = position, Size = UDim2.fromOffset(width, math.ceil(#tabs / columns) * 34 - 4) })
	for index, tab in tabs do
		local button = Theme.button(tab.label, if tab.name == chosen then Theme.Accent else Theme.Row, UDim2.fromOffset((index - 1) % columns * each, (index - 1) // columns * 34), UDim2.fromOffset(each - 4, 30), function()
			onPick(tab.name)
		end)
		button.Name = "Accessories" .. tab.name
		button.Label.TextSize = if each < 52 then 10 else 11
		button.Parent = row
	end
	return row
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
	local rank = Formulas.rank(rarity)
	local color = Theme.rarityColor(rarity)
	local deep = color:Lerp(Theme.Night, 0.82)
	local bright = color:Lerp(Theme.Night, 0.62 - rank * 0.05)
	local gradient = make("UIGradient", {
		Name = "Wash",
		Rotation = 20,
		Color = ColorSequence.new(bright, deep),
	})
	gradient.Parent = parent
	if Theme.isTop(rarity) then
		gradient.Color = if rarity == "Mythic" then ColorSequence.new(Color3.fromRGB(120, 18, 32), Color3.fromRGB(30, 8, 20)) else ColorSequence.new(Color3.fromRGB(70, 44, 110), Color3.fromRGB(16, 14, 40))
		Theme.frame(Color3.new(1, 1, 1), UDim2.new(), UDim2.fromScale(1, 1), { Theme.corner(radius), Theme.rainbow("slide", 0.5, rarity) }, { Name = "Chrome", Parent = parent })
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
	Spin.step(now)
	for index = #pictures, 1, -1 do
		local entry = pictures[index]
		if entry.view.Parent and entry.view:IsDescendantOf(game) then
			look(entry)
		elseif now - entry.added > 5 then
			table.remove(pictures, index)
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
