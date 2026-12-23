-- The always-visible display: money and level at the top middle, icon buttons in the top right corner,
-- and the team in the bottom left.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Formulas = require(Shared.Formulas)
local Icons = require(script.Parent.Icons)
local DamageChart = require(script.Parent.DamageChart)
local Notices = require(script.Parent.Notices)
local Theme = require(script.Parent.Theme)
local make, text, frame = Theme.make, Theme.text, Theme.frame

local CENTER = Enum.TextXAlignment.Center
local TEAM_WIDTH = 206
local CARD_HEIGHT = 48
local ICON = 58
local ULTIMATE_KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four }

local Hud = {}
local cashLabel, cashPop, levelLabel, xpLabel, xpFill, autoButton
local autoUltimate, banner, veil
local bossBar, bossName, bossFill
local cards = {}
local charges = {} -- [companion id] = progress towards its next cast, from 0 to 1. Only for show: the server decides.
local charging = {} -- [companion id] = how much that grows per second of fighting
local levels = {} -- [companion id] = its level
local ultimateAt = {} -- [companion id] = when its ultimate is ready
local badges = {} -- { area = function or menu name, mark = the red badge }
local shownCash, realCash = 0, 0

-- The red "!" in the corner of a button. area is a menu name, or a function returning a companion id.
local function badge(parent, position, area)
	local mark = frame(Color3.fromRGB(236, 44, 60), position, UDim2.fromOffset(20, 20), {
		Theme.round(),
		Theme.stroke(Theme.Text, 2),
		make("UIScale", {}),
		text("!", 15, Theme.Text, UDim2.new(), UDim2.fromScale(1, 1), { Font = Theme.Black, TextXAlignment = CENTER }),
	}, { Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, ZIndex = 4, Parent = parent })
	table.insert(badges, { area = area, mark = mark })
end

local function makeCard(index, actions)
	local card = { slot = index, border = Theme.Line }
	card.stroke = Theme.stroke(Theme.Line, 1.5, 0.4)
	card.portrait = frame(Theme.Panel, UDim2.fromOffset(6, 6), UDim2.fromOffset(36, 36), nil, { BackgroundTransparency = 1 })
	card.name = text("", 13, Theme.Text, UDim2.fromOffset(50, 5), UDim2.fromOffset(104, 18), { Font = Theme.Bold })
	card.level = text("", 11, Theme.Muted, UDim2.fromOffset(152, 6), UDim2.fromOffset(46, 16), { TextXAlignment = Enum.TextXAlignment.Right, Font = Theme.Bold })
	card.damage = text("", 14, Theme.Gold, UDim2.fromOffset(50, 21), UDim2.fromOffset(86, 20), { Font = Theme.Black })
	card.backdrop = frame(Color3.new(1, 1, 1), UDim2.new(), UDim2.fromScale(1, 1), nil, { BackgroundTransparency = 1 })
	-- Stars sit on the lower edge of the picture.
	card.stars = text("", 10, Theme.Gold, UDim2.fromOffset(3, 33), UDim2.fromOffset(42, 12), { TextXAlignment = CENTER, TextStrokeTransparency = 0.2, ZIndex = 3 })
	-- Fills up until the big ability fires.
	card.charge = frame(Theme.Text, UDim2.new(), UDim2.fromScale(0, 1), { Theme.round() })
	card.gauge = frame(Theme.Night, UDim2.new(0, 50, 1, -6), UDim2.new(1, -58, 0, 3), { Theme.round(), card.charge }, { Name = "Charge" })
	-- One small square per equipment slot, lit in the colour of the piece worn there.
	card.slots = {}
	local slotRow = frame(Theme.Night, UDim2.fromOffset(136, 23), UDim2.fromOffset(66, 16), nil, { BackgroundTransparency = 1 })
	for slotIndex, slot in GameConfig.GearSlots do
		card.slots[slot.Name] = frame(Theme.Night, UDim2.fromOffset((slotIndex - 1) * 16, 0), UDim2.fromOffset(15, 15), {
			Theme.corner(4),
			Theme.stroke(Theme.Text, 1, 0.75),
			text(slot.Icon, 10, Theme.Text, UDim2.new(), UDim2.fromScale(1, 1), { Name = "Icon", TextXAlignment = CENTER }),
		}, { Parent = slotRow })
	end
	card.details = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, {
		card.backdrop, card.portrait, card.name, card.level, card.damage, slotRow, card.stars, card.gauge,
	})
	-- The ultimate: a countdown, then a button that uses it. The number is its key on the keyboard.
	card.ultimateLabel = text("", 14, Theme.Text, UDim2.new(), UDim2.fromScale(1, 1), { Font = Theme.Black, TextXAlignment = CENTER })
	card.ultimateStroke = Theme.stroke(Theme.Line, 2)
	card.ultimate = make("TextButton", {
		Name = "Ultimate" .. index,
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Theme.Night,
		Position = UDim2.new(1, 8, 0, 2),
		Size = UDim2.fromOffset(44, 44),
		Visible = false,
	}, {
		Theme.round(),
		card.ultimateStroke,
		card.ultimateLabel,
		text(tostring(index), 10, Theme.Muted, UDim2.fromOffset(0, 30), UDim2.new(1, 0, 0, 12), { Name = "Key", Font = Theme.Bold, TextXAlignment = CENTER }),
	})
	card.ultimate.Activated:Connect(function()
		if card.id then
			actions.request("ultimate", card.id)
		end
	end)
	card.halo = frame(Color3.new(1, 1, 1), UDim2.fromOffset(-6, -6), UDim2.new(1, 12, 1, 12), { Theme.corner(17), Theme.rainbow("slide", 0.62) }, { Name = "Halo", ZIndex = -1, Visible = false })
	card.empty = text("", 12, Theme.Muted, UDim2.new(), UDim2.fromScale(1, 1), { TextXAlignment = CENTER })
	card.button = make("TextButton", {
		Name = "Card" .. index,
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = 0.1,
		LayoutOrder = index,
		Size = UDim2.new(1, 0, 0, CARD_HEIGHT),
	}, { Theme.corner(12), Theme.shade(0.3), card.stroke, card.halo, card.details, card.empty, card.ultimate })
	-- The border keeps the rarity colour, so hovering only brightens it.
	card.button.MouseEnter:Connect(function()
		card.stroke.Color = Theme.Text
	end)
	card.button.MouseLeave:Connect(function()
		card.stroke.Color = card.border
	end)
	badge(card.button, UDim2.fromOffset(41, 7), function()
		return card.id
	end)
	card.button.Activated:Connect(function()
		if card.id then
			actions.openCompanion(card.id)
		elseif card.locked then
			actions.openMenu("Upgrades")
		else
			actions.openMenu("Companions")
		end
	end)
	return card
end

local function drawCard(card, state)
	local id = state.equipped[card.slot]
	card.locked = card.slot > state.slots
	card.details.Visible = id ~= nil
	card.empty.Visible = id == nil
	-- Only the next locked slot is worth showing.
	card.button.Visible = card.slot <= state.slots + 1
	card.button.Size = UDim2.new(1, 0, 0, if id then CARD_HEIGHT else 28)
	card.ultimate.Visible = id ~= nil and Formulas.ability(id, 3, Formulas.owned(state, id).level) ~= nil
	if not id then
		card.id = nil
		card.halo.Visible = false
		card.stroke:ClearAllChildren()
		card.border = Theme.Line
		card.stroke.Color, card.stroke.Thickness = card.border, 1.5
		local slot = GameConfig.Slots[card.slot]
		card.empty.Text = if card.locked
			then string.format("🔒 Lv. %d   $%s", slot.Level, Formulas.short(slot.Cost))
			else "+  Choose a companion"
		return
	end

	local companion, owned = Formulas.getCompanion(id), Formulas.owned(state, id)
	local rarity = Formulas.rarity(id, owned)
	levels[id] = owned.level
	if card.id ~= id or card.rarity ~= rarity then
		card.id, card.rarity = id, rarity
		Theme.clear(card.portrait)
		Theme.portrait(id, UDim2.new(), UDim2.fromScale(1, 1), rarity).Parent = card.portrait
		local fresh = frame(Color3.new(1, 1, 1), UDim2.new(), UDim2.fromScale(1, 1), { Theme.corner(12) })
		Theme.rarityBackdrop(fresh, rarity, 12)
		card.backdrop:Destroy()
		card.backdrop = fresh
		fresh.ZIndex = 0
		fresh.Parent = card.details
		card.border = if rarity == "Ultimate" then Color3.new(1, 1, 1) else Theme.rarityColor(rarity)
		card.stroke.Color = card.border
		card.stroke.Thickness = if rarity == "Ultimate" then 3.5 elseif rarity == "Legendary" then 2.5 else 1.5
		-- Ultimate companions wear rainbow chrome: a border that turns, a glow around the card and a rainbow name.
		card.stroke:ClearAllChildren()
		card.name:ClearAllChildren()
		card.halo.Visible = rarity == "Ultimate"
		if rarity == "Ultimate" then
			card.stroke.Transparency = 0
			Theme.rainbow("turn").Parent = card.stroke
		end
	end
	card.name.Text = (if owned.from then "🤝 " else "") .. companion.Name
	card.name.TextColor3 = if rarity == "Ultimate" then Theme.Text else Theme.rarityColor(rarity):Lerp(Theme.Text, 0.55)
	card.name.TextStrokeTransparency = if rarity == "Ultimate" then 0.4 else 1
	card.level.Text = "Lv. " .. owned.level
	card.stars.Text = string.rep("★", Formulas.stars(owned.dupes))
	local cast = Formulas.ability(id, 2, owned.level)
	local speed = Formulas.companionStats(id, owned, state).speed
	charging[id] = cast and speed * Formulas.chargePerAttack(id, 2, owned.level, speed)
	card.gauge.Visible = cast ~= nil
	card.glow = companion.Glow or Theme.Gold
	card.charge.BackgroundColor3 = card.glow
	card.damage.Text = "DPS " .. Formulas.short(Formulas.companionDps(id, owned, state))
	for slotName, square in card.slots do
		local gearId = owned.gear and owned.gear[slotName]
		square.BackgroundColor3 = if gearId then Theme.rarityColor(Formulas.getGear(gearId).Rarity):Lerp(Theme.Night, 0.25) else Theme.Night
		square.Icon.TextTransparency = if gearId then 0 else 0.65
	end
end

function Hud.renderCash(state)
	if state.cash > realCash and realCash > 0 then
		cashPop.Scale = 1.08
		TweenService:Create(cashPop, TweenInfo.new(0.25), { Scale = 1 }):Play()
	end
	realCash = state.cash
	for id, wait in state.ultimates do
		ultimateAt[id] = os.clock() + wait
	end
	if state.level >= GameConfig.MaxPlayerLevel then
		xpLabel.Text = "MAX LEVEL"
		xpFill.Size = UDim2.fromScale(1, 1)
	else
		local needed = Formulas.xpToNext(state.level)
		xpLabel.Text = Formulas.short(state.xp) .. " / " .. Formulas.short(needed) .. " XP"
		TweenService:Create(xpFill, TweenInfo.new(0.25), { Size = UDim2.fromScale(math.clamp(state.xp / needed, 0, 1), 1) }):Play()
	end
end

function Hud.renderNotices()
	for _, entry in badges do
		local area = if type(entry.area) == "function" then entry.area() else entry.area
		entry.mark.Visible = area ~= nil and Notices.has(area)
	end
end

function Hud.render(state)
	levelLabel.Text = tostring(state.level)
	for _, card in cards do
		drawCard(card, state)
	end
	autoButton.Visible = Notices.gearUpgrade == true
	local any = false
	for _, card in cards do
		any = any or card.ultimate.Visible
	end
	local on = state.settings.autoUltimate
	autoUltimate.Visible = any
	autoUltimate.BackgroundColor3 = if on then Theme.Accent else Theme.Off
	autoUltimate.Label.Text = if on then "Auto ultimates: On" else "Auto ultimates: Off"
	Hud.renderNotices() -- cards may now show different companions
end

-- A companion of this player just used its big ability.
function Hud.cast(id)
	charges[id] = 0
end

-- A strip slides across with the companion's face and the name of its ultimate, over a soft wash of its colour.
function Hud.ultimate(id)
	local companion = Formulas.getCompanion(id)
	local glow = companion.Glow or Theme.Gold
	ultimateAt[id] = os.clock() + Formulas.every(id, 3, levels[id] or 1)
	Theme.clear(banner.Face)
	Theme.portrait(id, UDim2.new(), UDim2.fromScale(1, 1)).Parent = banner.Face
	local ability = Formulas.abilities(id)[3]
	banner.Title.Text = ability.Name
	banner.Title.TextColor3 = glow:Lerp(Theme.Text, 0.45)
	banner.Who.Text = companion.Name .. "'s ultimate"
	banner.UIStroke.Color = glow
	banner.Position = UDim2.new(0.5, -420, 0.3, 0)
	banner.Visible = true
	veil.BackgroundColor3 = glow
	veil.BackgroundTransparency = 0.82
	TweenService:Create(banner, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0.3, 0) }):Play()
	TweenService:Create(veil, TweenInfo.new(ability.Length), { BackgroundTransparency = 1 }):Play()
	banner:SetAttribute("Shown", id)
	task.delay(ability.Length, function()
		if banner:GetAttribute("Shown") == id then
			banner.Visible = false
		end
	end)
end

local function updateUltimates()
	local now = os.clock()
	for _, card in cards do
		if card.id and card.ultimate.Visible then
			local wait = (ultimateAt[card.id] or 0) - now
			local ready = wait <= 0
			card.ultimateLabel.Text = if ready then "ULT" else tostring(math.ceil(wait))
			card.ultimateLabel.TextColor3 = if ready then Theme.Text else Theme.Muted
			card.ultimateStroke.Color = if ready then card.glow else Theme.Line
			card.ultimate.BackgroundColor3 = if ready then card.glow:Lerp(Theme.Night, 0.45 + 0.12 * math.sin(now * 4)) else Theme.Night
		end
	end
end

local function updateCharges(delta)
	local fighting = Players.LocalPlayer:GetAttribute("Target") ~= nil
	for _, card in cards do
		local id = card.id
		if id and charging[id] then
			charges[id] = math.min((charges[id] or 0) + (if fighting then delta * charging[id] else 0), 1)
			card.charge.Size = UDim2.fromScale(charges[id], 1)
		end
	end
end

local function buildWallet(parent, top)
	cashLabel = text("$0", 19, Theme.Gold, UDim2.fromOffset(42, 0), UDim2.fromOffset(100, 36), { Font = Theme.Black })
	cashPop = make("UIScale", { Parent = cashLabel })
	levelLabel = text("1", 13, Theme.Text, UDim2.new(), UDim2.fromScale(1, 1), { Font = Theme.Black, TextXAlignment = CENTER })
	xpLabel = text("Loading", 10, Theme.Text, UDim2.new(), UDim2.fromScale(1, 1), { Font = Theme.Bold, TextXAlignment = CENTER, ZIndex = 3 })
	xpFill = frame(Color3.new(1, 1, 1), UDim2.new(), UDim2.fromScale(0, 1), {
		Theme.round(),
		make("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(96, 92, 255), Color3.fromRGB(206, 96, 255)) }),
	})
	frame(Theme.Night, UDim2.new(0.5, 0, 0, 8 + top), UDim2.fromOffset(350, 36), {
		Theme.round(),
		Theme.stroke(Theme.Gold, 1, 0.65),
		frame(Theme.Gold, UDim2.fromOffset(8, 6), UDim2.fromOffset(24, 24), {
			Theme.round(),
			Theme.shade(0.3),
			text("$", 15, Color3.fromRGB(120, 76, 10), UDim2.new(), UDim2.fromScale(1, 1), { Font = Theme.Black, TextXAlignment = CENTER }),
		}),
		cashLabel,
		frame(Theme.Accent, UDim2.fromOffset(148, 6), UDim2.fromOffset(28, 24), { Theme.corner(8), Theme.shade(0.3), levelLabel }),
		frame(Theme.Row, UDim2.fromOffset(182, 11), UDim2.fromOffset(154, 14), { Theme.round(), xpFill, xpLabel }),
	}, { Name = "Wallet", AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 0.15, Parent = parent })
end

local function buildBossBar(parent, top)
	bossName = text("", 13, Theme.Text, UDim2.fromOffset(0, 3), UDim2.new(1, 0, 0, 16), { Font = Theme.Black, TextXAlignment = CENTER })
	bossFill = frame(Color3.fromRGB(236, 60, 80), UDim2.new(), UDim2.fromScale(1, 1), { Theme.round(), Theme.shade(0.3) })
	bossBar = frame(Theme.Night, UDim2.new(0.5, 0, 0, 52 + top), UDim2.fromOffset(350, 38), {
		Theme.corner(12),
		Theme.stroke(Color3.fromRGB(236, 60, 80), 1.5, 0.3),
		bossName,
		frame(Theme.Row, UDim2.fromOffset(12, 22), UDim2.new(1, -24, 0, 10), { Theme.round(), bossFill }),
	}, { Name = "BossBar", AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 0.15, Visible = false, Parent = parent })
end

local function updateBossBar()
	local target = Players.LocalPlayer:GetAttribute("Target")
	local mobs = target and workspace:FindFirstChild("Mobs")
	local body = mobs and mobs:FindFirstChild(target)
	local title = body and body:GetAttribute("Boss")
	bossBar.Visible = title ~= nil
	if title then
		local health = body:GetAttribute("Health")
		bossName.Text = string.format("👑 %s   Lv. %d   %s / %s", title, body:GetAttribute("Level"), Formulas.short(math.ceil(health * body:GetAttribute("MaxHealth"))), Formulas.short(body:GetAttribute("MaxHealth")))
		bossFill.Size = UDim2.fromScale(health, 1)
	end
end

-- icon is an emoji or a list of shapes from Icons.
-- The icon is the button: no box behind it, just a small caption and a grow on hover.
local function iconButton(name, icon, position, onClick)
	local grow = make("UIScale", {})
	local face = text(if type(icon) == "string" then icon else "", 36, Theme.Text, UDim2.fromScale(0.5, 0), UDim2.fromOffset(ICON, 42), { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0), TextXAlignment = CENTER })
	grow.Parent = face
	if type(icon) == "table" then
		frame(Theme.Night, UDim2.fromScale(0.5, 0), UDim2.fromOffset(42, 42), icon, { AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1, Parent = face })
	end
	local button = make("TextButton", {
		Name = name,
		Text = "",
		BackgroundTransparency = 1,
		Position = position,
		Size = UDim2.fromOffset(ICON, 58),
	}, {
		face,
		text(name, 10, Theme.Text, UDim2.fromOffset(-6, 42), UDim2.new(1, 12, 0, 14), { Font = Theme.Bold, TextXAlignment = CENTER, TextStrokeTransparency = 0.3 }),
	})
	button.MouseEnter:Connect(function()
		TweenService:Create(grow, TweenInfo.new(0.12), { Scale = 1.18 }):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(grow, TweenInfo.new(0.15), { Scale = 1 }):Play()
	end)
	button.Activated:Connect(onClick)
	badge(button, UDim2.fromOffset(ICON - 8, 8), name)
	return button
end

function Hud.build(parent, actions)
	-- Roblox keeps a strip free at the top of the screen for its own buttons, which sit on the left.
	-- Going up by its height puts these pieces against the real edge.
	local top = -GuiService:GetGuiInset().Y
	buildWallet(parent, top)
	buildBossBar(parent, top)

	-- Phones have the thumbstick in the bottom left corner, so there the team stays at the top.
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local column = make("Frame", {
		Name = "Team",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, if touch then 0 else 1),
		Position = if touch then UDim2.fromOffset(10, 10) else UDim2.new(0, 10, 1, -12),
		Size = UDim2.fromOffset(TEAM_WIDTH, 300),
		Parent = parent,
	}, {
		make("UIListLayout", {
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = if touch then Enum.VerticalAlignment.Top else Enum.VerticalAlignment.Bottom,
		}),
	})
	for index in GameConfig.Slots do
		cards[index] = makeCard(index, actions)
		cards[index].button.Parent = column
	end
	DamageChart.build(parent, not touch)
	-- Only appears when it would help.
	autoButton = Theme.button("⬆  Auto-equip", Theme.Good, UDim2.new(), UDim2.new(1, 0, 0, 28), actions.autoEquip)
	autoButton.LayoutOrder = 0 -- above the cards
	autoButton.Visible = false
	autoButton.Parent = column

	autoUltimate = Theme.button("", Theme.Accent, UDim2.new(), UDim2.new(1, 0, 0, 24), function()
		actions.request("autoUltimate")
	end)
	autoUltimate.LayoutOrder = -1
	autoUltimate.Visible = false
	autoUltimate.Parent = column
	UserInputService.InputBegan:Connect(function(input, typing)
		local card = not typing and cards[table.find(ULTIMATE_KEYS, input.KeyCode)]
		if card and card.id and card.ultimate.Visible then
			actions.request("ultimate", card.id)
		end
	end)

	veil = frame(Theme.Gold, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(2, 2), nil, { Name = "Veil", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 0, Parent = parent })
	banner = frame(Theme.Night, UDim2.fromScale(0.5, 0.3), UDim2.fromOffset(400, 74), {
		Theme.corner(16),
		Theme.stroke(Theme.Gold, 2.5),
		frame(Theme.Panel, UDim2.fromOffset(9, 9), UDim2.fromOffset(56, 56), nil, { Name = "Face", BackgroundTransparency = 1 }),
		text("", 13, Theme.Muted, UDim2.fromOffset(80, 12), UDim2.new(1, -92, 0, 16), { Name = "Who", Font = Theme.Bold }),
		text("", 25, Theme.Gold, UDim2.fromOffset(80, 29), UDim2.new(1, -92, 0, 32), { Name = "Title", Font = Theme.Black }),
	}, { Name = "UltimateBanner", AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 0.12, Visible = false, Parent = parent })

	local menus = {
		{ "Companions", "🐾" }, { "Gacha", "⭐" }, { "Forge", Icons.Anvil() }, { "Upgrades", Icons.Upgrade() }, { "Rebirth", "🌀" }, { "Group", "👥" },
	}
	local strip = make("Frame", {
		Name = "MenuIcons",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 6 + top),
		Size = UDim2.fromOffset(#menus * 66 - 8, 58),
		BackgroundTransparency = 1,
		Parent = parent,
	})
	for index, menu in menus do
		iconButton(menu[1], menu[2], UDim2.fromOffset((index - 1) * 66, 0), function()
			actions.openMenu(menu[1])
		end).Parent = strip
	end
	local side = { { "Profile", "🏆" }, { "Artifacts", "👑" }, { "Zones", "🗺️" } }
	local corner = make("Frame", {
		Name = "CornerIcons",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -14, 1, -12),
		Size = UDim2.fromOffset(#side * 66 - 8, 58),
		BackgroundTransparency = 1,
		Parent = parent,
	})
	for index, menu in side do
		iconButton(menu[1], menu[2], UDim2.fromOffset((index - 1) * 66, 0), function()
			actions.openMenu(menu[1])
		end).Parent = corner
	end

	RunService.RenderStepped:Connect(function(delta)
		-- Count the money up instead of jumping to the new total.
		if realCash == math.huge or shownCash == math.huge or math.abs(realCash - shownCash) < 1 then
			shownCash = realCash
		else
			shownCash += (realCash - shownCash) * (1 - math.exp(-10 * delta))
		end
		cashLabel.Text = "$" .. Formulas.short(shownCash)
		updateBossBar()
		updateCharges(delta)
		updateUltimates()
		Theme.animate(os.clock())
		-- A gentle pulse, so the marks catch the eye without flashing.
		local pulse = 1 + 0.1 * math.sin(os.clock() * 4)
		for _, entry in badges do
			entry.mark.UIScale.Scale = pulse
		end
	end)
end

return Hud
