-- The gacha: tiers to choose from, a spotlight on the best prize, the exact odds beside it, and the roll buttons. The
-- selector banner raises the chance of one companion the player picks.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Formulas = require(Shared.Formulas)
local Reveal = require(script.Parent.Reveal)
local Theme = require(script.Parent.Theme)
local make, text, frame = Theme.make, Theme.text, Theme.frame

local CENTER = Enum.TextXAlignment.Center

-- tier is the one the player picked, or nil for the best one this run has reached.
local GachaScreen = { banner = "companion", tier = nil }
local view = "main" -- or "odds" or "tickets"
local rays, hero, sparkles
local player = Players.LocalPlayer

function GachaScreen.reset()
	view = "main"
	GachaScreen.tier = nil
end

local function currentTier(state)
	return math.min(GachaScreen.tier or Formulas.tierFor(state.zone), Formulas.tierFor(state.best))
end

-- The selector holds the same companions as the main banner.
local function bannerItems()
	return Formulas.bannerItems(if GachaScreen.banner == "gear" then "gear" else "companion")
end

-- The items worth dreaming of, Ultimate first.
local function topItems(tier)
	local result = {}
	for index = #GameConfig.RarityOrder, 1, -1 do
		local rarity = GameConfig.RarityOrder[index]
		if rarity == "Legendary" or rarity == "Ultimate" and (not tier or Formulas.odds(tier).Ultimate > 0) then
			for _, item in bannerItems() do
				if item.Rarity == rarity then
					table.insert(result, item)
				end
			end
		end
	end
	return result
end

local function owns(state, id)
	return state.companions[id] ~= nil or (state.gear[id] or 0) > 0
end

local function roll(actions, action, argument)
	actions.request(action, argument, function(results)
		Reveal.play(results, function()
			roll(actions, action, argument)
		end)
	end)
end

-- The stage every banner shares: one hero in front of turning beams, a ribbon with its rarity and a plate with its name.
local function drawStage(content, item, position, size, title, detail, chance, chanceText)
	local top = item.Rarity == "Ultimate"
	local color = Theme.rarityColor(item.Rarity)
	local middle = size.Y.Offset / 2 - 18
	rays = Theme.rays(color, UDim2.fromOffset(210, middle), 112, 9, 0.6)
	hero = frame(color, UDim2.fromOffset(210, middle), UDim2.fromOffset(110, 110), {
		Theme.picture(item.Id, UDim2.new(), 110),
	}, { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1 })
	sparkles = {}
	for index = 1, 10 do
		local angle = index * 2.4
		local reach = 84 + index * 9
		sparkles[index] = text("✦", 12 + index % 3 * 6, if top then Color3.fromHSV(index / 10, 0.35, 1) else Color3.fromRGB(255, 240, 190), UDim2.fromOffset(198 + math.cos(angle) * reach, middle - 12 + math.sin(angle) * reach * 0.5), UDim2.fromOffset(24, 24), { TextXAlignment = CENTER })
	end
	local ribbon = frame(if top then Color3.new(1, 1, 1) else color, UDim2.fromOffset(130, 8), UDim2.fromOffset(160, 24), {
		Theme.round(),
		if top then Theme.rainbow("slide") else Theme.shade(0.25),
		text(title, 13, if top then Color3.fromRGB(44, 20, 84) else Color3.fromRGB(84, 44, 4), UDim2.new(), UDim2.fromScale(1, 1), { Font = Theme.Black, TextXAlignment = CENTER }),
	})
	local stage = frame(Color3.new(1, 1, 1), position, size, {
		Theme.corner(18),
		make("UIGradient", { Rotation = 90, Color = if top then ColorSequence.new(Color3.fromRGB(34, 24, 92), Color3.fromRGB(116, 52, 142)) else ColorSequence.new(Color3.fromRGB(58, 30, 112), Color3.fromRGB(150, 74, 40)) }),
		Theme.rarityStroke(item.Rarity, 2.5),
		rays,
		hero,
		ribbon,
		frame(Theme.Night, UDim2.new(0, 12, 1, -66), UDim2.fromOffset(396, 56), {
			Theme.corner(14),
			Theme.rarityText(item.Rarity, text(item.Name, 22, color, UDim2.fromOffset(16, 4), UDim2.fromOffset(230, 28), { Font = Theme.Black })),
			text(detail, 12, Theme.Text, UDim2.fromOffset(16, 32), UDim2.fromOffset(250, 18)),
			text(chance, 24, Theme.Gold, UDim2.fromOffset(250, 3), UDim2.fromOffset(130, 30), { Font = Theme.Black, TextXAlignment = Enum.TextXAlignment.Right }),
			text(chanceText, 12, Theme.Muted, UDim2.fromOffset(250, 32), UDim2.fromOffset(130, 18), { TextXAlignment = Enum.TextXAlignment.Right }),
		}, { BackgroundTransparency = 0.25 }),
	}, { Name = "Spotlight", Parent = content })
	for _, sparkle in sparkles do
		sparkle.Parent = stage
	end
	return stage
end

local function power(rarity)
	return string.format("%.1fx the attack of a Common", GameConfig.Rarities[rarity].Damage / GameConfig.Rarities.Common.Damage)
end

local function drawSpotlight(content, state)
	local tier = currentTier(state)
	local items = topItems(tier)
	local star = items[1]
	local stage = drawStage(content, star, UDim2.fromOffset(0, 88), UDim2.fromOffset(420, 250),
		if star.Rarity == "Ultimate" then "✦  ULTIMATE  ✦" else "★  LEGENDARY  ★",
		if GachaScreen.banner == "gear" then Formulas.gearText(star.Id) .. ", the strongest there is" else power(star.Rarity),
		Theme.odds(Formulas.odds(tier, GachaScreen.banner)[star.Rarity]), "chance per roll")
	-- Other top prizes on this banner stand beside the main one.
	local spots = { UDim2.fromOffset(38, 82), UDim2.fromOffset(326, 32), UDim2.fromOffset(326, 112) }
	for index = 2, math.min(#items, #spots + 1) do
		Theme.picture(items[index].Id, spots[index - 1], 56).Parent = stage
	end
	if owns(state, star.Id) then
		text("✓ Owned", 13, Color3.fromRGB(150, 240, 180), UDim2.fromOffset(18, 9), UDim2.fromOffset(90, 22), { Font = Theme.Bold, Parent = stage })
	end
end

-- One button per gacha tier: its price, or the zone that opens it.
local function drawTiers(content, state, actions)
	local current, best = currentTier(state), Formulas.tierFor(state.best)
	local count = #GameConfig.Tiers
	local width = (720 - (count - 1) * 6) / count
	for index, tier in GameConfig.Tiers do
		local open = index <= best
		local detail = if open then "$" .. Formulas.short(Formulas.rollPrice(index, state.zone, GachaScreen.banner)) else "🔒 Zone " .. tier.Zone
		local button = Theme.button("", if index == current then Theme.Accent elseif open then Theme.Row else Theme.Night, UDim2.fromOffset((index - 1) * (width + 6), 44), UDim2.fromOffset(width, 36), function()
			if open then
				GachaScreen.tier = index
				actions.redraw(true)
			else
				actions.toast("Reach Zone " .. tier.Zone .. " once to open tier " .. index .. " for good.")
			end
		end)
		button.Name = "Tier" .. index
		text("TIER " .. index, 13, if open then Theme.Text else Theme.Muted, UDim2.fromOffset(10, 0), UDim2.new(0.45, 0, 1, 0), { Font = Theme.Black, Parent = button })
		text(detail, 12, if open then Theme.Gold else Theme.Muted, UDim2.fromScale(0.42, 0), UDim2.new(0.58, -10, 1, 0), { Font = Theme.Bold, TextXAlignment = Enum.TextXAlignment.Right, Parent = button })
		if tier.Odds.Ultimate > 0 and GachaScreen.banner == "companion" then
			-- A rainbow edge marks the tiers with Ultimate companions in them.
			local stroke = button:FindFirstChildOfClass("UIStroke")
			stroke.Color = Color3.new(1, 1, 1)
			Theme.rainbow("turn", if open then 0 else 0.6).Parent = stroke
		end
		button.Parent = content
	end
end

local function drawOdds(content, state, actions)
	local tier = currentTier(state)
	local gear = GachaScreen.banner == "gear"
	local odds = Formulas.odds(tier, GachaScreen.banner)
	local side = frame(Theme.Row, UDim2.fromOffset(432, 88), UDim2.fromOffset(288, 250), {
		Theme.corner(18),
		Theme.shade(0.3),
		text("TIER " .. tier .. " ODDS PER ROLL", 12, Theme.Muted, UDim2.fromOffset(16, 7), UDim2.fromOffset(256, 18), { Font = Theme.Black }),
	}, { Parent = content })
	local place = 0
	for index = #GameConfig.RarityOrder, 1, -1 do
		local rarity = GameConfig.RarityOrder[index]
		if gear and rarity == "Ultimate" then
			continue
		end
		local color = Theme.rarityColor(rarity)
		local top = rarity == "Legendary" or rarity == "Ultimate"
		local locked = odds[rarity] == 0
		frame(color:Lerp(Theme.Night, if top and not locked then 0.5 else 0.78), UDim2.fromOffset(12, 28 + place * 27), UDim2.fromOffset(264, 24), {
			Theme.corner(8),
			if locked then Theme.stroke(color, 1, 0.6) else Theme.rarityStroke(rarity, if top then 1.5 else 1, if top then 0 else 0.6),
			Theme.rarityText(rarity, text((if top then "★ " else "") .. rarity, 13, color, UDim2.fromOffset(12, 0), UDim2.new(0.6, 0, 1, 0), { Font = Theme.Bold })),
			text(if locked then "from tier 3" else Theme.odds(odds[rarity]), if locked then 12 else 14, if locked then Theme.Muted else Theme.Text, UDim2.fromScale(0.5, 0), UDim2.new(0.5, -12, 1, 0), { Font = Theme.Black, TextXAlignment = Enum.TextXAlignment.Right }),
		}, { Name = "Odds" .. rarity, Parent = side })
		place += 1
	end
	local better = GameConfig.Tiers[tier + 1]
	local hint = if better
		then string.format("Tier %d raises Legendary to %s", tier + 1, Theme.odds(Formulas.odds(tier + 1, GachaScreen.banner).Legendary))
		else "These are the best odds in the game"
	text(hint, 12, Theme.Gold, UDim2.fromOffset(16, 191), UDim2.fromOffset(256, 18), { Parent = side })
	Theme.button("See every item and its odds", Theme.Off, UDim2.fromOffset(12, 212), UDim2.fromOffset(264, 30), function()
		view = "odds"
		actions.redraw(true)
	end).Parent = side
end

-- A big button with a price line. Gold marks the main one.
local function rollButton(content, title, detail, x, width, golden, onClick)
	local base = if golden then Theme.Gold else Theme.Accent
	local button = Theme.button("", base, UDim2.fromOffset(x, 346), UDim2.fromOffset(width, 60), onClick)
	button.Name = title
	local ink = if golden then Color3.fromRGB(74, 40, 4) else Theme.Text
	text(title, 18, ink, UDim2.fromOffset(0, 8), UDim2.new(1, 0, 0, 24), { Font = Theme.Black, TextXAlignment = CENTER, Parent = button })
	text(detail, 13, ink, UDim2.fromOffset(0, 32), UDim2.new(1, 0, 0, 18), { Font = Theme.Bold, TextXAlignment = CENTER, Parent = button })
	button.Parent = content
	return button, base
end

local function sellsTickets()
	for _, product in GameConfig.TicketProducts do
		if product.ProductId ~= 0 then
			return true
		end
	end
	return false
end

local function drawButtons(content, state, actions, live)
	local banner = GachaScreen.banner
	local tier = currentTier(state)
	local price = Formulas.rollPrice(tier, state.zone, banner)
	local paid = player:GetAttribute("PaidRollsAllowed") and (sellsTickets() or state.tickets > 0)
	local width = if paid then 234 else 354
	for index, count in { 1, 10 } do
		local button, base = rollButton(content, if count == 1 then "ROLL ONCE" else "ROLL 10", "$" .. Formulas.short(price * count), (index - 1) * (width + 9), width, count == 10, function()
			roll(actions, "roll", { banner = banner, count = count, tier = tier })
		end)
		live(function(cash)
			button.BackgroundColor3 = if cash >= price * count then base else base:Lerp(Theme.Off, 0.75)
		end)
	end
	if paid then
		rollButton(content, "TICKETS", state.tickets .. " to use", 486, 234, false, function()
			view = "tickets"
			actions.redraw(true)
		end)
	end
end

-- The selector: who to pick on the right, and on the left the pick, its raised chance and the guarantee.
local function drawSelector(content, state, actions, live)
	local best = Formulas.tierFor(state.best)
	local heroes = topItems()
	local side = frame(Theme.Row, UDim2.fromOffset(432, 46), UDim2.fromOffset(288, 292), {
		Theme.corner(18),
		Theme.shade(0.3),
		text("PICK ONE HERO TO AIM FOR", 12, Theme.Muted, UDim2.fromOffset(16, 8), UDim2.fromOffset(256, 18), { Font = Theme.Black }),
	}, { Name = "Heroes", Parent = content })
	for index, companion in heroes do
		local open = Formulas.canPick(companion.Id, best)
		local cell = make("TextButton", {
			Name = "Pick_" .. companion.Id,
			Text = "",
			BackgroundColor3 = if companion.Id == state.picked then Theme.Good else Theme.Night,
			Position = UDim2.fromOffset(12 + (index - 1) % 4 * 67, 32 + (index - 1) // 4 * 74),
			Size = UDim2.fromOffset(63, 70),
		}, {
			Theme.corner(10),
			Theme.picture(companion.Id, UDim2.fromOffset(9, 5), 45),
			text(if open then companion.Name:match("%S+$") else "🔒 Tier 3", 10, if open then Theme.Text else Theme.Muted, UDim2.fromOffset(2, 53), UDim2.new(1, -4, 0, 14), { Font = Theme.Bold, TextXAlignment = CENTER }),
		})
		cell.Activated:Connect(function()
			if open then
				actions.request("pickHero", companion.Id)
			else
				actions.toast("Ultimate heroes can be picked once you have reached Zone " .. GameConfig.Tiers[3].Zone .. ".")
			end
		end)
		cell.Parent = side
	end
	local star = Formulas.getCompanion(state.picked)
	if not star then
		rays, hero, sparkles = nil, nil, nil
		frame(Theme.Row, UDim2.fromOffset(0, 46), UDim2.fromOffset(420, 292), {
			Theme.corner(18),
			Theme.shade(0.3),
			text("Choose your hero", 24, Theme.Gold, UDim2.fromOffset(0, 90), UDim2.new(1, 0, 0, 32), { Font = Theme.Black, TextXAlignment = CENTER }),
			text("Pick a Legendary or Ultimate hero on the right. Their chance goes up here, and enough rolls without them make the next one certain.", 14, Theme.Text, UDim2.fromOffset(50, 130), UDim2.fromOffset(320, 70), { TextXAlignment = CENTER, TextWrapped = true }),
		}, { Name = "Choose", Parent = content })
		return
	end
	local tier = Formulas.selectorTier(state)
	local pity, count = GameConfig.Selector.Pity[star.Rarity], state.pity[star.Rarity]
	drawStage(content, star, UDim2.fromOffset(0, 46), UDim2.fromOffset(420, 240),
		if star.Rarity == "Ultimate" then "✦  ULTIMATE  ✦" else "★  LEGENDARY  ★",
		"Usually " .. Theme.odds(math.floor(Formulas.chance("companion", star, tier) * 1000 + 0.5) / 1000) .. " at tier " .. tier,
		Theme.odds(math.floor(Formulas.selectorChance(star, tier, star.Id) * 1000 + 0.5) / 1000), "chance per roll")
	local left = pity - count
	frame(Theme.Night, UDim2.fromOffset(0, 292), UDim2.fromOffset(420, 46), {
		Theme.corner(12),
		text(if left <= 1 then star.Name .. " is guaranteed on the next roll" else string.format("%s is guaranteed within %d rolls", star.Name, left), 13, Theme.Text, UDim2.fromOffset(14, 5), UDim2.fromOffset(310, 18), { Font = Theme.Bold }),
		text(count .. " / " .. pity, 13, Theme.Gold, UDim2.new(1, -94, 0, 5), UDim2.fromOffset(80, 18), { Font = Theme.Black, TextXAlignment = Enum.TextXAlignment.Right }),
		frame(Theme.Off, UDim2.fromOffset(14, 28), UDim2.new(1, -28, 0, 9), {
			Theme.round(),
			frame(Theme.rarityColor(star.Rarity), UDim2.new(), UDim2.fromScale(math.clamp(count / (pity - 1), 0, 1), 1), { Theme.round() }, { Name = "Fill" }),
		}, { Name = "Pity" }),
	}, { Name = "Guarantee", Parent = content })
	Theme.button("Odds", Theme.Off, UDim2.fromOffset(212, 254), UDim2.fromOffset(64, 28), function()
		view = "odds"
		actions.redraw(true)
	end).Parent = side
	local price = Formulas.rollPrice(tier, state.zone, "selector")
	for index, rolls in { 1, 10 } do
		local button, base = rollButton(content, if rolls == 1 then "ROLL ONCE" else "ROLL 10", "$" .. Formulas.short(price * rolls), (index - 1) * 363, 354, rolls == 10, function()
			roll(actions, "rollSelector", rolls)
		end)
		live(function(cash)
			button.BackgroundColor3 = if cash >= price * rolls then base else base:Lerp(Theme.Off, 0.75)
		end)
	end
end

local function backButton(content, actions)
	Theme.button("‹  Back", Theme.Off, UDim2.fromOffset(0, 0), UDim2.fromOffset(110, 36), function()
		view = "main"
		actions.redraw(true)
	end).Parent = content
end

local function drawFullOdds(content, state, actions)
	backButton(content, actions)
	local picked = GachaScreen.banner == "selector" and Formulas.getCompanion(state.picked)
	local tier = if picked then Formulas.selectorTier(state) else currentTier(state)
	local heading = if picked then string.format("Selector odds per roll, aiming for %s. Certain by roll %d.", picked.Name, GameConfig.Selector.Pity[picked.Rarity]) else "Odds per roll at tier " .. tier .. ". They add up to 100%."
	text(heading, 14, Theme.Muted, UDim2.fromOffset(126, 0), UDim2.fromOffset(590, 36)).Parent = content
	local list = Theme.list(content, UDim2.fromOffset(0, 46), UDim2.fromOffset(720, 364))
	for index, item in bannerItems() do
		local chance = if picked then Formulas.selectorChance(item, tier, picked.Id) else Formulas.chance(if GachaScreen.banner == "gear" then "gear" else "companion", item, tier)
		if chance == 0 then
			continue
		end
		local name = item.Name .. (if GachaScreen.banner == "gear" then "   " .. Formulas.gearText(item.Id) else "")
		frame(Theme.Row, UDim2.new(), UDim2.new(1, -12, 0, 40), {
			Theme.corner(10),
			Theme.picture(item.Id, UDim2.fromOffset(6, 5), 30),
			Theme.rarityText(item.Rarity, text(name, 14, Theme.Text, UDim2.fromOffset(48, 0), UDim2.new(0.7, -48, 1, 0), { Font = Theme.Bold })),
			text(Theme.odds(chance), 15, Theme.Text, UDim2.fromScale(0.7, 0), UDim2.new(0.3, -14, 1, 0), { Font = Theme.Bold, TextXAlignment = Enum.TextXAlignment.Right }),
		}, { LayoutOrder = -index, Parent = list })
	end
	return list
end

local function drawTickets(content, state, actions)
	backButton(content, actions)
	local tier = Formulas.tierFor(state.best)
	local odds = Formulas.odds(tier, GachaScreen.banner)
	local lines = {
		text("One ticket is one roll at tier " .. tier .. ", the best you have opened.", 14, Theme.Text, UDim2.fromOffset(16, 10), UDim2.fromOffset(680, 20)),
	}
	-- The odds stay next to the Robux buttons, so nobody has to go looking before they buy.
	for index, rarity in GameConfig.RarityOrder do
		table.insert(lines, text(rarity .. " " .. Theme.odds(odds[rarity]), 13, Theme.rarityColor(rarity), UDim2.fromOffset(16 + (index - 1) * 116, 36), UDim2.fromOffset(114, 20), { Font = Theme.Bold }))
	end
	frame(Theme.Row, UDim2.fromOffset(0, 46), UDim2.fromOffset(720, 68), { Theme.corner(12), table.unpack(lines) }, { Parent = content })
	Theme.button("See every item and its odds", Theme.Off, UDim2.fromOffset(456, 0), UDim2.fromOffset(264, 36), function()
		view = "odds"
		GachaScreen.tier = tier
		actions.redraw(true)
	end).Parent = content
	local use = Theme.button("Use a ticket   (" .. state.tickets .. " left)", if state.tickets > 0 then Theme.Good else Theme.Off, UDim2.fromOffset(0, 126), UDim2.fromOffset(720, 60), function()
		roll(actions, "rollTicket", GachaScreen.banner)
	end)
	use.Parent = content
	local shown = 0
	for _, product in GameConfig.TicketProducts do
		if product.ProductId ~= 0 then
			local label = "Buy " .. product.Tickets .. (if product.Tickets == 1 then " ticket" else " tickets") .. " with Robux"
			Theme.button(label, Theme.Accent, UDim2.fromOffset(0, 198 + shown * 68), UDim2.fromOffset(720, 58), function()
				MarketplaceService:PromptProductPurchase(player, product.ProductId)
			end).Parent = content
			shown += 1
		end
	end
end

function GachaScreen.draw(content, state, actions, live)
	rays, hero, sparkles = nil, nil, nil
	if view == "odds" then
		return drawFullOdds(content, state, actions)
	elseif view == "tickets" then
		return drawTickets(content, state, actions)
	end
	for index, tab in { { "companion", "Heroes" }, { "selector", "Pick a hero" }, { "gear", "Equipment" } } do
		local button = Theme.button(tab[2], if GachaScreen.banner == tab[1] then Theme.Accent else Theme.Off, UDim2.fromOffset((index - 1) * 146, 0), UDim2.fromOffset(140, 36), function()
			GachaScreen.banner = tab[1]
			actions.redraw(true)
		end)
		button.Name = "Tab_" .. tab[1]
		button.Parent = content
	end
	local found, items = 0, topItems()
	for _, item in items do
		found += if owns(state, item.Id) then 1 else 0
	end
	text(string.format("★ Top prizes found  %d / %d", found, #items), 14, Theme.Gold, UDim2.fromOffset(450, 0), UDim2.fromOffset(266, 36), { Font = Theme.Bold, TextXAlignment = Enum.TextXAlignment.Right, Parent = content })
	if GachaScreen.banner == "selector" then
		drawSelector(content, state, actions, live)
		return nil
	end
	drawTiers(content, state, actions)
	drawSpotlight(content, state)
	drawOdds(content, state, actions)
	drawButtons(content, state, actions, live)
	return nil
end

function GachaScreen.start()
	RunService.RenderStepped:Connect(function()
		if not rays or not rays.Parent then
			return
		end
		local now = os.clock()
		rays.Rotation = now * 12 % 360
		hero.Position = UDim2.fromOffset(210, hero.Parent.Size.Y.Offset / 2 - 18 + 4 * math.sin(now * 1.8))
		for index, sparkle in sparkles do
			sparkle.TextTransparency = 0.5 + 0.5 * math.sin(now * 2 + index * 1.7)
		end
	end)
end

return GachaScreen
