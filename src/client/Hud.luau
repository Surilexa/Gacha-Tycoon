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
local Guide = require(Shared.Guide)
local Icons = require(script.Parent.Icons)
local DamageChart = require(script.Parent.DamageChart)
local Notices = require(script.Parent.Notices)
local Pace = require(script.Parent.Pace)
local Theme = require(script.Parent.Theme)
local make, text, frame = Theme.make, Theme.text, Theme.frame

local CENTER = Enum.TextXAlignment.Center
local TEAM_WIDTH = 206
local CARD_HEIGHT = 48
local ICON = 50
local STEP = 52 -- from one icon to the next
local ARROW = 30 -- the room for the arrow that folds the buttons at the top
local MARGIN = 14 -- between the icons and the edge of the screen
local WALLET = 350 -- how wide the money and level at the top are
local BANNER_SECONDS = 2.2 -- the name of an ultimate is gone after this, however long the ultimate lasts
local GLOBE = 76 -- the circle of the Zones button
local SHAKE_EVERY, SHAKE = 4, 0.7 -- seconds between two shakes of the gift, and how long one lasts
local MENU_KEYS = { [Enum.KeyCode.M] = "Zones", [Enum.KeyCode.P] = "Profile" }
local ULTIMATE_KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four }

local Hud = {}
Hud.TeamWidth, Hud.TeamHeight = TEAM_WIDTH, 92 + #GameConfig.Slots * (CARD_HEIGHT + 6) -- with every slot filled, before scaling
local BADGE, BADGE_AT = 44, UDim2.fromOffset(142, -4) -- the level badge is a little taller than the bar it sits on
local cashLabel, cashPop, levelBadge, xpLabel, xpFill, autoButton
local teamButton
local speedRow -- the buttons for the game speed
local autoUltimate, attackButton, banner, veil
local wallet, strip, foldArrow
local folded = false -- the menu buttons at the top are put away
local corner, tuck -- the menu buttons at the bottom, and the arrow that puts them away
local tucked = false
local topMenus, sideMenus = {}, {} -- the names of the menus, in order
local pieces -- what sits in the middle of the top and moves aside together
local placed -- which buttons were there when they were last put in place
local bossBar, bossName, bossFill, bossClock
local cards = {}
local charges = {} -- [companion id] = progress towards its next cast, from 0 to 1. Only for show: the server decides.
local charging = {} -- [companion id] = how much that grows per second of fighting
local levels = {} -- [companion id] = its level
local cooldowns = {} -- [companion id] = the cooldown reduction from its equipment
local tempos = {} -- and their extra combat speed
local bannerId = 0
local ultimateWaits = {} -- [companion id] = seconds of fighting time until its ultimate is ready
local buttons = {} -- [menu name] = its button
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
	-- Only for heroes who fill something with their attacks, such as rage, souls or rhythm.
	card.filled = frame(Theme.Text, UDim2.new(), UDim2.fromScale(0, 1), { Theme.round() })
	card.gaugeBar = frame(Theme.Night, UDim2.new(0, 50, 1, -10), UDim2.new(1, -58, 0, 3), { Theme.round(), card.filled }, { Name = "Gauge", Visible = false })
	-- One small square per equipment slot, lit in the colour of the piece worn there.
	card.slots = {}
	local slotRow = frame(Theme.Night, UDim2.fromOffset(136, 23), UDim2.fromOffset(66, 16), nil, { BackgroundTransparency = 1 })
	for slotIndex, slot in GameConfig.GearSlots do
		card.slots[slot.Name] = frame(Theme.Night, UDim2.fromOffset((slotIndex - 1) * 11, 2), UDim2.fromOffset(10, 13), {
			Theme.corner(3),
			Theme.stroke(Theme.Text, 1, 0.75),
					}, { Parent = slotRow })
	end
	card.details = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, {
		card.backdrop, card.portrait, card.name, card.level, card.damage, slotRow, card.stars, card.gauge, card.gaugeBar,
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
			then string.format("🔒 Zone %d   $%s", slot.Zone, Formulas.short(slot.Cost))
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
	local stats = Formulas.companionStats(id, owned, state)
	cooldowns[id], tempos[id] = stats.cooldown, stats.tempo
	charging[id] = cast and stats.speed * Formulas.chargePerAttack(id, 2, owned.level, stats.speed, stats.cooldown, stats.tempo, owned.dupes)
	card.gauge.Visible = cast ~= nil
	local trait, attribute = Formulas.gauge(id)
	card.gaugeBar.Visible, card.attribute = trait ~= nil, attribute
	if trait then
		card.filled.BackgroundColor3 = GameConfig.Keywords[trait.Keyword].Color
	end
	card.glow = companion.Glow or Theme.Gold
	card.charge.BackgroundColor3 = card.glow
	card.damage.Text = "DPS " .. Formulas.short(stats.dps)
	for slotName, square in card.slots do
		local gearId = owned.gear and owned.gear[slotName]
		local gear = if gearId then Formulas.getGear(gearId) else nil
		local color = if gear then Theme.rarityColor(gear.Rarity):Lerp(Theme.Night, 0.45) else Theme.Night
		square.BackgroundColor3 = color
		-- Too small for the piece itself, so it shows the sign of its stat.
		if square:GetAttribute("Gear") ~= gearId then
			square:SetAttribute("Gear", gearId)
			Theme.clear(square)
			if gear then
				Theme.statSign(gear.Stat, UDim2.fromOffset(0.5, 2), 9, color, Theme.Text).Parent = square
			end
		end
	end
end

-- The buttons that do something for the whole team share a row. They always stay there, and are grey while they would not change anything.
local function renderHelpers(state)
	local _, count = Formulas.affordTeam(state, 1, state.cash)
	teamButton.BackgroundColor3 = if count > 0 then Theme.Good else Theme.Off
	autoButton.BackgroundColor3 = if Notices.gearUpgrade then Theme.Good else Theme.Off
end

function Hud.renderCash(state)
	renderHelpers(state)
	if state.cash > realCash and realCash > 0 then
		cashPop.Scale = 1.08
		TweenService:Create(cashPop, TweenInfo.new(0.25), { Scale = 1 }):Play()
	end
	realCash = state.cash
	for id, wait in state.ultimates do
		ultimateWaits[id] = wait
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
	if levelBadge.Level.Text ~= tostring(state.level) then
		levelBadge:Destroy()
		levelBadge = Theme.levelBadge(state.level, BADGE_AT, BADGE)
		levelBadge.Parent = wallet
		local color = Theme.rarityColor((Formulas.levelBadge(state.level)))
		xpFill.UIGradient.Color = ColorSequence.new(color:Lerp(Theme.Night, 0.35), color)
	end
	for _, card in cards do
		drawCard(card, state)
	end
	renderHelpers(state)
	local any = false
	for _, card in cards do
		any = any or card.ultimate.Visible
	end
	local on = state.settings.autoUltimate
	autoUltimate.Visible = any
	autoUltimate.BackgroundColor3 = if on then Theme.Accent else Theme.Off
	autoUltimate.Label.Text = if on then "Auto ULT: On" else "Auto ULT: Off"
	-- Alone in its row until there are ultimates.
	attackButton.Size = UDim2.new(if any then 0.5 else 1, if any then -3 else 0, 1, 0)
	attackButton.BackgroundColor3 = if state.settings.hold then Theme.Off else Theme.Good
	attackButton.Label.Text = (if state.settings.hold then "✋ Attack: Off" else "⚔️ Attack: On") .. (if any then "" else "   [F]")
	speedRow.Visible = Guide.showsSpeed(state)
	for _, speed in GameConfig.Speed.Choices do
		speedRow["Speed" .. speed].BackgroundColor3 = if speed == state.settings.speed then Theme.Good else Theme.Off
	end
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
	ultimateWaits[id] = Formulas.every(id, 3, levels[id] or 1, cooldowns[id], tempos[id])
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
	local seconds = math.min(ability.Length, BANNER_SECONDS)
	bannerId += 1
	local mine = bannerId
	TweenService:Create(veil, TweenInfo.new(seconds), { BackgroundTransparency = 1 }):Play()
	banner:SetAttribute("Shown", id)
	task.delay(seconds, function()
		if bannerId == mine then
			banner.Visible = false
		end
	end)
end

local function updateUltimates(delta)
	local now = os.clock()
	for id, wait in ultimateWaits do
		ultimateWaits[id] = math.max(wait - delta * Pace.share(), 0)
	end
	for _, card in cards do
		if card.id and card.ultimate.Visible then
			local wait = ultimateWaits[card.id] or 0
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
			charges[id] = math.min((charges[id] or 0) + (if fighting then delta * Pace.share() * charging[id] else 0), 1)
			card.charge.Size = UDim2.fromScale(charges[id], 1)
		end
		if card.gaugeBar.Visible then
			card.filled.Size = UDim2.fromScale(Players.LocalPlayer:GetAttribute(card.attribute) or 0, 1)
		end
	end
end

local function buildWallet(parent, top)
	cashLabel = text("$0", 19, Theme.Gold, UDim2.fromOffset(42, 0), UDim2.fromOffset(100, 36), { Font = Theme.Black })
	cashPop = make("UIScale", { Parent = cashLabel })
	levelBadge = Theme.levelBadge(1, BADGE_AT, BADGE)
	xpLabel = text("Loading", 10, Theme.Text, UDim2.new(), UDim2.fromScale(1, 1), { Font = Theme.Bold, TextXAlignment = CENTER, ZIndex = 3 })
	xpFill = frame(Color3.new(1, 1, 1), UDim2.new(), UDim2.fromScale(0, 1), {
		Theme.round(),
		make("UIGradient", { Color = ColorSequence.new(Theme.rarityColor("Common"):Lerp(Theme.Night, 0.35), Theme.rarityColor("Common")) }),
	})
	wallet = frame(Theme.Night, UDim2.new(0.5, 0, 0, 8 + top), UDim2.fromOffset(WALLET, 36), {
		Theme.round(),
		Theme.stroke(Theme.Gold, 1, 0.65),
		frame(Theme.Gold, UDim2.fromOffset(8, 6), UDim2.fromOffset(24, 24), {
			Theme.round(),
			Theme.shade(0.3),
			text("$", 15, Color3.fromRGB(120, 76, 10), UDim2.new(), UDim2.fromScale(1, 1), { Font = Theme.Black, TextXAlignment = CENTER }),
		}),
		cashLabel,
		levelBadge,
		frame(Theme.Row, UDim2.fromOffset(192, 11), UDim2.fromOffset(146, 14), { Theme.round(), xpFill, xpLabel }),
	}, { Name = "Wallet", AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 0.15, Parent = parent })
end

local function buildBossBar(parent, top)
	bossName = text("", 13, Theme.Text, UDim2.fromOffset(0, 3), UDim2.new(1, 0, 0, 16), { Font = Theme.Black, TextXAlignment = CENTER })
	bossClock = text("", 18, Theme.Gold, UDim2.fromOffset(-86, 0), UDim2.new(0, 80, 1, 0), { Name = "Clock", Font = Theme.Black, TextXAlignment = CENTER, BackgroundColor3 = Theme.Night, BackgroundTransparency = 0.15, Visible = false })
	Theme.corner(12).Parent = bossClock
	bossFill = frame(Color3.fromRGB(236, 60, 80), UDim2.new(), UDim2.fromScale(1, 1), { Theme.round(), Theme.shade(0.3) })
	bossBar = frame(Theme.Night, UDim2.new(0.5, 0, 0, 52 + top), UDim2.fromOffset(350, 38), {
		Theme.corner(12),
		Theme.stroke(Color3.fromRGB(236, 60, 80), 1.5, 0.3),
		bossName,
		bossClock,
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
		local health, left = body:GetAttribute("Health"), body:GetAttribute("TimeLeft")
		bossClock.Visible = left ~= nil
		bossClock.Text = string.format("⏱ %d:%02d", (left or 0) // 60, (left or 0) % 60)
		bossClock.TextColor3 = if (left or 99) <= 10 then Theme.Danger else Theme.Gold
		bossName.Text = string.format("👑 %s   Lv. %d   %s / %s", title, body:GetAttribute("Level"), Formulas.short(math.ceil(health * body:GetAttribute("MaxHealth"))), Formulas.short(body:GetAttribute("MaxHealth")))
		bossFill.Size = UDim2.fromScale(health, 1)
	end
end

-- icon is an emoji or a list of shapes from Icons.
-- The icon is the button: no box behind it, just a small caption and a grow on hover.
-- One round menu button; key is the keyboard key that does the same, if there is one.
local function iconButton(name, icon, position, onClick, key)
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
		text(if key then name .. " [" .. key .. "]" else name, 10, Theme.Text, UDim2.fromOffset(-6, 42), UDim2.new(1, 12, 0, 14), { Font = Theme.Bold, TextXAlignment = CENTER, TextStrokeTransparency = 0.3 }),
	})
	button.MouseEnter:Connect(function()
		TweenService:Create(grow, TweenInfo.new(0.12), { Scale = 1.18 }):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(grow, TweenInfo.new(0.15), { Scale = 1 }):Play()
	end)
	button.Activated:Connect(onClick)
	buttons[name] = button
	badge(button, UDim2.fromOffset(ICON - 8, 8), name)
	return button
end

-- The largest button: Zones, in a circle.
local function globeButton(onClick, key)
	local grow, stroke = make("UIScale", {}), Theme.stroke(Theme.Gold, 2.5, 0.15)
	local face = frame(Theme.Night, UDim2.new(0.5, 0, 0, GLOBE / 2), UDim2.fromOffset(GLOBE, GLOBE), {
		Theme.round(),
		Theme.shade(0.35),
		stroke,
		grow,
		frame(Theme.Night, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(42, 42), { make("UIScale", { Scale = 1.24 }), table.unpack(Icons.Island()) }, { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1 }),
	}, { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 0.1 })
	local button = make("TextButton", {
		Name = "Zones",
		Text = "",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(GLOBE, GLOBE + 16),
	}, {
		face,
		text(if key then "Zones [" .. key .. "]" else "Zones", 11, Theme.Text, UDim2.fromOffset(-6, GLOBE + 1), UDim2.new(1, 12, 0, 14), { Font = Theme.Black, TextXAlignment = CENTER, TextStrokeTransparency = 0.3 }),
	})
	button.MouseEnter:Connect(function()
		stroke.Color = Theme.Text
		TweenService:Create(grow, TweenInfo.new(0.12), { Scale = 1.08 }):Play()
	end)
	button.MouseLeave:Connect(function()
		stroke.Color = Theme.Gold
		TweenService:Create(grow, TweenInfo.new(0.15), { Scale = 1 }):Play()
	end)
	button.Activated:Connect(onClick)
	buttons.Zones = button
	badge(button, UDim2.fromOffset(GLOBE - 10, 10), "Zones")
	return button
end

local function placeTuck()
	tuck.Position = if tucked then UDim2.fromScale(0.5, 1) else UDim2.new(0.5, 0, 0, -5)
	tuck.Label.Rotation = if tucked then -90 else 90
end

-- The button of a menu, for things that fly there or point at it. While that is put away, the arrow that brings it back.
function Hud.button(name)
	local button = buttons[name]
	if not button or not button.Visible then
		return nil
	elseif folded and table.find(topMenus, name) then
		return foldArrow
	elseif tucked and not table.find(topMenus, name) then
		return tuck
	end
	return button
end

-- Puts the menu buttons that are there yet side by side: in a row at the top right, and around the Zones button at the bottom.
local function arrange()
	local count = 0
	for _, name in topMenus do
		if buttons[name].Visible then
			buttons[name].Position = UDim2.fromOffset(count * STEP, 0)
			count += 1
		end
	end
	strip.Visible = count > 0
	strip.Size = UDim2.fromOffset(if folded then ARROW else count * STEP + ARROW, 58)
	for side, names in sideMenus do
		-- From the middle outwards.
		local out = GLOBE / 2 + 12
		for _, name in names do
			if buttons[name].Visible then
				buttons[name].Position = UDim2.new(0.5, if side == "Left" then -out - ICON else out, 1, -58)
				out += STEP
			end
		end
	end
	Hud.fit()
end

-- New players only see the buttons they can use. Returns the menus whose button has just appeared.
function Hud.reveal(state)
	local names, new = {}, {}
	for name, button in buttons do
		local shows = Guide.shows(state, name)
		if shows and placed and not button.Visible then
			table.insert(new, name)
		end
		button.Visible = shows
		if shows then
			table.insert(names, name)
		end
	end
	table.sort(names)
	local now = table.concat(names, ",")
	if now ~= placed then
		placed = now
		arrange()
	end
	return new
end

-- The row of buttons for the game speed.
function Hud.speedButtons()
	return speedRow
end

-- The Auto-equip button while it would help, or nil.
function Hud.autoEquip()
	return if Notices.gearUpgrade then autoButton else nil
end

-- The money and level sit in the middle, and move aside when the menu buttons need that room. width is the screen's and
-- scale the size of the pieces on it. Without them, the last ones are used.
local screenWidth, screenScale = 1920, 1
function Hud.fit(width, scale)
	screenWidth, screenScale = width or screenWidth, scale or screenScale
	local free = screenWidth - (MARGIN + (strip.Size.X.Offset + 10 + WALLET / 2) * screenScale)
	local shift = math.min(free - screenWidth / 2, 0)
	for _, piece in pieces do
		piece.Position = UDim2.new(0.5, shift, piece.Position.Y.Scale, piece.Position.Y.Offset)
	end
end

function Hud.build(parent, actions)
	-- Roblox keeps a strip free at the top of the screen for its own buttons, which sit on the left.
	-- Going up by its height puts these pieces against the real edge.
	local top = -GuiService:GetGuiInset().Y
	buildWallet(parent, top)
	buildBossBar(parent, top)
	pieces = { wallet, bossBar }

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
	local helpers = make("Frame", { Name = "Helpers", LayoutOrder = 0, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 28), Parent = column }) -- above the cards
	autoButton = Theme.button("⬆  Auto-equip", Theme.Off, UDim2.new(), UDim2.new(0.5, -3, 1, 0), actions.autoEquip)
	autoButton.Parent = helpers
	teamButton = Theme.button("⬆  Level evenly", Theme.Off, UDim2.new(0.5, 3, 0, 0), UDim2.new(0.5, -3, 1, 0), actions.trainTeam)
	teamButton.Name = "LevelEvenly"
	teamButton.Parent = helpers
	for _, button in { autoButton, teamButton } do
		button.Label.TextSize = 12
	end

	-- How fast fights run.
	speedRow = make("Frame", { Name = "Speed", LayoutOrder = -2, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), Parent = column })
	local choices = GameConfig.Speed.Choices
	for index, speed in choices do
		local button = Theme.button(speed .. "x", Theme.Off, UDim2.new((index - 1) / #choices, (index - 1) * 6 / #choices, 0, 0), UDim2.new(1 / #choices, -4, 1, 0), function()
			actions.setSpeed(speed)
		end)
		button.Name = "Speed" .. speed
		button.Label.TextSize = 12
		button.Parent = speedRow
	end

	-- What the team does by itself: pick fights, and use ultimates.
	local orders = make("Frame", { Name = "Orders", LayoutOrder = -1, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), Parent = column })
	attackButton = Theme.button("", Theme.Good, UDim2.new(), UDim2.fromScale(1, 1), actions.toggleAttack)
	attackButton.Name = "Attack"
	attackButton.Label.TextSize = 12
	attackButton.Parent = orders
	autoUltimate = Theme.button("", Theme.Accent, UDim2.new(0.5, 3, 0, 0), UDim2.new(0.5, -3, 1, 0), function()
		actions.request("autoUltimate")
	end)
	autoUltimate.Label.TextSize = 12
	autoUltimate.Visible = false
	autoUltimate.Parent = orders
	UserInputService.InputBegan:Connect(function(input, typing)
		if not typing and input.KeyCode == Enum.KeyCode.F then
			actions.toggleAttack()
		elseif not typing and MENU_KEYS[input.KeyCode] then
			actions.openMenu(MENU_KEYS[input.KeyCode])
		end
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
		{ "Profile", { Theme.face(Players.LocalPlayer.UserId, 42) }, "P" }, { "Shop", Icons.Bag() }, { "Rewards", "🎁" }, { "Gacha", Icons.Sign("Wish") }, { "Forge", Icons.Sign("Forge") },
		{ "Rebirth", Icons.Sign("Rebirth") }, { "Group", Icons.Sign("Group") },
	}
	-- The arrow at the end puts the other buttons away and brings them back.
	local open = make("Frame", { Name = "Buttons", BackgroundTransparency = 1, Size = UDim2.new(1, -ARROW, 1, 0) })
	for index, menu in menus do
		topMenus[index] = menu[1]
		iconButton(menu[1], menu[2], UDim2.new(), function()
			actions.openMenu(menu[1])
		end, if touch then nil else menu[3]).Parent = open
	end
	foldArrow = Theme.button("›", Theme.Night, UDim2.new(1, -ARROW + 6, 0, 6), UDim2.fromOffset(ARROW - 6, 36), function()
		folded = not folded
		open.Visible = not folded
		foldArrow.Label.Text = if folded then "‹" else "›"
		arrange()
		Hud.renderNotices()
	end)
	foldArrow.Name = "Fold"
	foldArrow.Label.TextSize = 24
	foldArrow.BackgroundTransparency = 0.15
	-- Marks on hidden buttons show on the arrow.
	badge(foldArrow, UDim2.fromOffset(2, 0), function()
		for _, menu in menus do
			if folded and Notices.has(menu[1]) then
				return menu[1]
			end
		end
		return nil
	end)
	strip = make("Frame", {
		Name = "MenuIcons",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -MARGIN, 0, 6 + top),
		Size = UDim2.fromOffset(#menus * STEP + ARROW, 58),
		BackgroundTransparency = 1,
		Parent = parent,
	}, { open, foldArrow })
	-- At the bottom, with Zones in a large circle in the middle. That is also clear of the thumbstick and the jump button of phones.
	corner = make("Frame", {
		Name = "CornerIcons",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.fromOffset(4 * STEP + GLOBE + 24, GLOBE + 16),
		BackgroundTransparency = 1,
		Parent = parent,
	})
	local ring = make("Frame", { Name = "Buttons", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = corner })
	local around = {
		Left = { { "Pets", Icons.Sign("Dragon") }, { "Companions", Icons.Sign("Heroes") } },
		Right = { { "Outfit", Icons.Sign("Outfit") }, { "Upgrades", Icons.Sign("Upgrades") } },
	}
	for side, menusThere in around do
		sideMenus[side] = {}
		for index, menu in menusThere do
			sideMenus[side][index] = menu[1]
			iconButton(menu[1], menu[2], UDim2.new(), function()
				actions.openMenu(menu[1])
			end).Parent = ring
		end
	end
	globeButton(function()
		actions.openMenu("Zones")
	end, if touch then nil else "M").Parent = ring
	-- A small arrow on top of the circle, or at the very bottom while the buttons are away.
	tuck = Theme.button("›", Theme.Night, UDim2.new(), UDim2.fromOffset(44, 18), function()
		tucked = not tucked
		ring.Visible = not tucked
		placeTuck()
		Hud.renderNotices()
	end)
	tuck.Name = "Tuck"
	tuck.AnchorPoint = Vector2.new(0.5, 1)
	tuck.Label.TextSize = 20
	tuck.BackgroundTransparency = 0.15
	tuck.Parent = corner
	badge(tuck, UDim2.fromOffset(44, 0), function()
		for _, name in { "Zones", "Companions", "Pets", "Outfit", "Upgrades" } do
			if tucked and Notices.has(name) then
				return name
			end
		end
		return nil
	end)
	placeTuck()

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
		updateUltimates(delta)
		Theme.animate(os.clock())
		-- A gentle pulse, so the marks catch the eye without flashing.
		local pulse = 1 + 0.1 * math.sin(os.clock() * 4)
		-- The gift shakes now and then for as long as there is something to claim, also after a look at it.
		local at = os.clock() % SHAKE_EVERY
		buttons.Rewards.Icon.Rotation = if at < SHAKE and Notices.waits("Rewards") then 16 * math.sin(at * 38) * (1 - at / SHAKE) else 0
		for _, entry in badges do
			entry.mark.UIScale.Scale = pulse
		end
	end)
end

return Hud
