-- The gacha: tiers to choose from, a spotlight on the best prize, the exact odds beside it, and the roll buttons. The
-- selector banner raises the chance of one companion the player picks, and the Christmas banner has two of its own.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Formulas = require(Shared.Formulas)
local Guide = require(Shared.Guide)
local Keywords = require(script.Parent.Keywords)
local Rig = require(script.Parent.Rig)
local Reveal = require(script.Parent.Reveal)
local Theme = require(script.Parent.Theme)
local make, text, frame = Theme.make, Theme.text, Theme.frame

local CENTER = Enum.TextXAlignment.Center

-- tier is the one the player picked, or nil for the best one this run has reached.
local GachaScreen = { banner = "companion", tier = nil }
local view = "main" -- or "odds", "tickets" or "inspect"
local inspected -- the id of the hero being inspected
local turning -- its model there: { id, rig, view, time }
local rays, hero, sparkles
local flakes -- the snow on the Christmas stage: { dot, x, speed, start }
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

-- The items worth dreaming of, the rarest first. With a tier, only those it can give.
local function topItems(tier)
	if GachaScreen.banner == "christmas" then
		return Formulas.christmasHeroes()
	end
	local result, rarities = {}, Formulas.rarities(GachaScreen.banner)
	for index = #rarities, #rarities - 1, -1 do
		local rarity = rarities[index]
		if not tier or Formulas.odds(tier, GachaScreen.banner)[rarity] > 0 then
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

-- Opens a close look at a hero, whether or not it can be picked yet.
local function inspect(actions, id)
	view, inspected = "inspect", id
	actions.redraw(true)
end

-- The stage every banner shares: one hero in front of turning beams, a ribbon with its rarity and a plate with its name.
local function drawStage(content, item, position, size, title, detail, chance, chanceText)
	local top, mythic = Theme.isTop(item.Rarity), item.Rarity == "Mythic"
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
		sparkles[index] = text("✦", 12 + index % 3 * 6, if mythic then Color3.fromRGB(255, 170, 150) elseif top then Color3.fromHSV(index / 10, 0.35, 1) else Color3.fromRGB(255, 240, 190), UDim2.fromOffset(198 + math.cos(angle) * reach, middle - 12 + math.sin(angle) * reach * 0.5), UDim2.fromOffset(24, 24), { TextXAlignment = CENTER })
	end
	local ribbon = frame(if top then Color3.new(1, 1, 1) else color, UDim2.fromOffset(130, 8), UDim2.fromOffset(160, 24), {
		Theme.round(),
		if top then Theme.rainbow("slide", 0, item.Rarity) else Theme.shade(0.25),
		text(title, 13, if mythic then Color3.fromRGB(74, 4, 14) elseif top then Color3.fromRGB(44, 20, 84) else Color3.fromRGB(84, 44, 4), UDim2.new(), UDim2.fromScale(1, 1), { Font = Theme.Black, TextXAlignment = CENTER }),
	})
	local stage = frame(Color3.new(1, 1, 1), position, size, {
		Theme.corner(18),
		make("UIGradient", { Rotation = 90, Color = if mythic then ColorSequence.new(Color3.fromRGB(44, 12, 34), Color3.fromRGB(150, 28, 36)) elseif top then ColorSequence.new(Color3.fromRGB(34, 24, 92), Color3.fromRGB(116, 52, 142)) else ColorSequence.new(Color3.fromRGB(58, 30, 112), Color3.fromRGB(150, 74, 40)) }),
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

local function drawSpotlight(content, state, actions)
	local tier = currentTier(state)
	local items = topItems(tier)
	local star = items[1]
	local stage = drawStage(content, star, UDim2.fromOffset(0, 88), UDim2.fromOffset(420, 250), Theme.rarityTitle(star.Rarity),
		if GachaScreen.banner == "gear" then Formulas.gearText(star.Id) .. ", the strongest there is" else power(star.Rarity),
		Theme.odds(Formulas.odds(tier, GachaScreen.banner)[star.Rarity]), "for any " .. star.Rarity)
	-- Other top prizes on this banner stand beside the main one.
	local spots = { UDim2.fromOffset(38, 82), UDim2.fromOffset(326, 32), UDim2.fromOffset(326, 112) }
	for index = 2, math.min(#items, #spots + 1) do
		Theme.picture(items[index].Id, spots[index - 1], 56).Parent = stage
	end
	if star.Class then
		local look = Theme.button("🔍 Inspect", Theme.Night, UDim2.fromOffset(14, 148), UDim2.fromOffset(92, 28), function()
			inspect(actions, star.Id)
		end)
		look.Label.TextSize = 12
		look.Parent = stage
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
		local detail = if open then "$" .. Formulas.short(Formulas.rollPrice(index, state, GachaScreen.banner)) else "🔒 Zone " .. tier.Zone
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
		if tier.Odds.Ultimate > 0 or GachaScreen.banner == "christmas" then
			-- A moving edge marks the tiers with Ultimate companions or Mythic equipment in them.
			local stroke = button:FindFirstChildOfClass("UIStroke")
			stroke.Color = Color3.new(1, 1, 1)
			Theme.rainbow("turn", if open then 0 else 0.6, if GachaScreen.banner == "gear" then "Mythic" else nil).Parent = stroke
		end
		button.Parent = content
	end
end

local function drawOdds(content, state, actions)
	local tier = currentTier(state)
	local odds, rarities = Formulas.odds(tier, GachaScreen.banner), Formulas.rarities(GachaScreen.banner)
	local side = frame(Theme.Row, UDim2.fromOffset(432, 88), UDim2.fromOffset(288, 250), {
		Theme.corner(18),
		Theme.shade(0.3),
		text("TIER " .. tier .. " ODDS PER ROLL", 12, Theme.Muted, UDim2.fromOffset(16, 7), UDim2.fromOffset(256, 18), { Font = Theme.Black }),
	}, { Parent = content })
	local place = 0
	for index = #rarities, 1, -1 do
		local rarity = rarities[index]
		local color = Theme.rarityColor(rarity)
		local top = index >= #rarities - 1
		local locked = odds[rarity] == 0
		frame(color:Lerp(Theme.Night, if top and not locked then 0.5 else 0.78), UDim2.fromOffset(12, 28 + place * 27), UDim2.fromOffset(264, 24), {
			Theme.corner(8),
			if locked then Theme.stroke(color, 1, 0.6) else Theme.rarityStroke(rarity, if top then 1.5 else 1, if top then 0 else 0.6),
			Theme.rarityText(rarity, text((if top then "★ " else "") .. rarity, 13, color, UDim2.fromOffset(12, 0), UDim2.new(0.6, 0, 1, 0), { Font = Theme.Bold })),
			text(if locked then "from tier " .. Formulas.tierWith(rarity) else Theme.odds(odds[rarity]), if locked then 12 else 14, if locked then Theme.Muted else Theme.Text, UDim2.fromScale(0.5, 0), UDim2.new(0.5, -12, 1, 0), { Font = Theme.Black, TextXAlignment = Enum.TextXAlignment.Right }),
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
	text(title, if width < 200 then 15 else 18, ink, UDim2.fromOffset(0, 8), UDim2.new(1, 0, 0, 24), { Font = Theme.Black, TextXAlignment = CENTER, Parent = button })
	text(detail, if width < 200 then 12 else 13, ink, UDim2.fromOffset(0, 32), UDim2.new(1, 0, 0, 18), { Font = Theme.Bold, TextXAlignment = CENTER, Parent = button })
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
	if banner == "companion" and Guide.freePull(state) then
		rollButton(content, "FREE TEN PULL", "1 guaranteed Epic, and 9 rolls at the tier 1 odds", 0, 717, true, function()
			actions.request("rollStarter", nil, function(results)
				Reveal.play(results)
			end)
		end)
		return
	end
	local tier = currentTier(state)
	local price = Formulas.rollPrice(tier, state, banner)
	local christmas = banner == "christmas"
	local paid = not christmas and player:GetAttribute("PaidRollsAllowed") and (sellsTickets() or state.tickets > 0)
	local width = if paid then 234 else 354
	for index, count in { 1, 10 } do
		local button, base = rollButton(content, if count == 1 then "ROLL ONCE" else "ROLL 10", "$" .. Formulas.short(price * count), (index - 1) * (width + 9), width, count == 10, function()
			roll(actions, if christmas then "rollChristmas" else "roll", { banner = banner, count = count, tier = tier })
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

local pickScroll = Vector2.new() -- how far down the heroes were scrolled, kept when the screen is drawn again

-- The selector: who to pick on the right, and on the left the pick, its raised chance and the guarantee.
local function drawSelector(content, state, actions, live)
	local best = Formulas.tierFor(state.best)
	local heroes = topItems()
	local side = frame(Theme.Row, UDim2.fromOffset(432, 46), UDim2.fromOffset(288, 292), {
		Theme.corner(18),
		Theme.shade(0.3),
		text("PICK A HERO TO AIM FOR.  i SHOWS MORE", 12, Theme.Muted, UDim2.fromOffset(16, 8), UDim2.fromOffset(264, 18), { Font = Theme.Black }),
	}, { Name = "Heroes", Parent = content })
	local rows = math.ceil(#heroes / 4)
	local shelf = make("ScrollingFrame", {
		Name = "Shelf", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(8, 30), Size = UDim2.fromOffset(274, 218),
		CanvasSize = UDim2.fromOffset(0, rows * 67 + 2), ScrollBarThickness = 8, ScrollBarImageColor3 = Theme.Gold, Parent = side,
	})
	shelf.CanvasPosition = pickScroll
	shelf:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		pickScroll = shelf.CanvasPosition
	end)
	for index, companion in heroes do
		local open = Formulas.canPick(companion.Id, best) or Formulas.canPickGolden(companion.Id, state.golden)
		local cell = make("TextButton", {
			Name = "Pick_" .. companion.Id,
			Text = "",
			BackgroundColor3 = if companion.Id == state.picked then Theme.Good else Theme.Night,
			Position = UDim2.fromOffset(2 + (index - 1) % 4 * 65, 2 + (index - 1) // 4 * 67),
			Size = UDim2.fromOffset(61, 64),
		}, {
			Theme.corner(10),
			Theme.picture(companion.Id, UDim2.fromOffset(8, 4), 45),
			text(if open then companion.Name:match("%S+$") else "🔒 Tier " .. Formulas.tierWith(companion.Rarity), 10, if open then Theme.Text else Theme.Muted, UDim2.fromOffset(2, 49), UDim2.new(1, -4, 0, 14), { Font = Theme.Bold, TextXAlignment = CENTER }),
		})
		cell.Activated:Connect(function()
			if open then
				actions.request("pickHero", companion.Id)
			else
				actions.toast("Ultimate heroes can be picked once you have reached Zone " .. GameConfig.Tiers[Formulas.tierWith("Ultimate")].Zone .. ".")
			end
		end)
		local look = Theme.button("i", Theme.Accent, UDim2.new(1, -23, 0, -1), UDim2.fromOffset(24, 24), function()
			inspect(actions, companion.Id)
		end)
		look.Name, look.ZIndex = "Inspect_" .. companion.Id, 3
		look.Parent = cell
		cell.Parent = shelf
	end
	local star = Formulas.getCompanion(state.picked)
	if not star then
		rays, hero, sparkles = nil, nil, nil
		frame(Theme.Row, UDim2.fromOffset(0, 46), UDim2.fromOffset(420, 292), {
			Theme.corner(18),
			Theme.shade(0.3),
			text("Choose your hero", 24, Theme.Gold, UDim2.fromOffset(0, 90), UDim2.new(1, 0, 0, 32), { Font = Theme.Black, TextXAlignment = CENTER }),
			text("Pick a Legendary or Ultimate hero on the right to raise their chance. After enough rolls they are guaranteed.", 14, Theme.Text, UDim2.fromOffset(50, 130), UDim2.fromOffset(320, 70), { TextXAlignment = CENTER, TextWrapped = true }),
		}, { Name = "Choose", Parent = content })
		return
	end
	-- Golden tickets roll at the best tier. A hero that is out of reach for cash only has those odds to show.
	local goldenTier, forCash = #GameConfig.Tiers, Formulas.canPick(star.Id, best)
	local tier = if forCash then Formulas.selectorTier(state, GachaScreen.tier) else goldenTier
	local pity, count = GameConfig.Selector.Pity[star.Rarity], state.pity[star.Rarity]
	local stage = drawStage(content, star, UDim2.fromOffset(0, 46), UDim2.fromOffset(420, 240), Theme.rarityTitle(star.Rarity),
		"Usually " .. Theme.odds(math.floor(Formulas.chance("companion", star, tier) * 1000 + 0.5) / 1000) .. " at tier " .. tier,
		Theme.odds(math.floor(Formulas.selectorChance(star, tier, star.Id, count) * 100 + 0.5) / 100), "on the next roll")
	-- The tiers that have this hero, each with its chance there.
	local place = 0
	for index, entry in GameConfig.Tiers do
		if entry.Odds[star.Rarity] == 0 then
			continue
		end
		local open = index <= best
		local label = if open then string.format("T%d   %s", index, Theme.odds(math.floor(Formulas.selectorChance(star, index, star.Id, count) * 100 + 0.5) / 100)) else string.format("🔒 Zone %d", entry.Zone)
		local button = Theme.button(label, if index == tier then Theme.Accent else Theme.Night, UDim2.fromOffset(10, 10 + place * 32), UDim2.fromOffset(94, 27), function()
			if open then
				GachaScreen.tier = index
				actions.redraw(true)
			else
				actions.toast("Reach Zone " .. entry.Zone .. " once to open tier " .. index .. " for good.")
			end
		end)
		button.Name = "Tier" .. index
		button.Label.TextSize = 12
		button.Label.TextColor3 = if open then Theme.Text else Theme.Muted
		button.Parent = stage
		place += 1
	end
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
	text(if state.golden > 0 then string.format("You have %s golden %s", Formulas.short(state.golden), if state.golden == 1 then "ticket" else "tickets") else "Bosses drop golden tickets", 12, Theme.Gold, UDim2.fromOffset(16, 258), UDim2.fromOffset(190, 20), { Font = Theme.Bold, Parent = side })
	Theme.button("Odds", Theme.Off, UDim2.fromOffset(212, 254), UDim2.fromOffset(64, 28), function()
		view = "odds"
		actions.redraw(true)
	end).Parent = side
	local price = Formulas.rollPrice(tier, state, "selector", state.picked)
	-- One and ten rolls for cash, and next to them the same for golden tickets.
	local both = forCash and state.golden > 0
	local width = if both then 173 else 354
	if state.golden > 0 or not forCash then
		local chance = Theme.odds(math.floor(Formulas.selectorChance(star, goldenTier, star.Id, count) * 100 + 0.5) / 100)
		for index, rolls in { 1, 10 } do
			local button, base = rollButton(content, if rolls == 1 then "TICKET ROLL" else "TICKET ROLL 10", if state.golden == 0 then "Beat bosses for golden tickets" else string.format("%d %s, %s at T%d", rolls, if rolls == 1 then "ticket" else "tickets", chance, goldenTier), ((if both then 2 else 0) + index - 1) * (width + 9), width, true, function()
				roll(actions, "rollGolden", rolls)
			end)
			button.Name = if rolls == 1 then "GoldenRoll" else "GoldenRoll10"
			if state.golden < rolls then
				button.BackgroundColor3 = base:Lerp(Theme.Off, 0.75)
			end
		end
	end
	for index, rolls in if forCash then { 1, 10 } else {} do
		local button, base = rollButton(content, if rolls == 1 then "ROLL ONCE" else "ROLL 10", "$" .. Formulas.short(price * rolls), (index - 1) * (width + 9), width, rolls == 10 and state.golden == 0, function()
			roll(actions, "rollSelector", { count = rolls, tier = tier })
		end)
		live(function(cash)
			button.BackgroundColor3 = if cash >= price * rolls then base else base:Lerp(Theme.Off, 0.75)
		end)
	end
end

local MONTHS = { "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December" }

-- The Christmas banner: its two heroes in the snow, the guarantee under them, and the odds of each beside them.
local function drawChristmas(content, state, actions)
	local rules, tier, heroes = GameConfig.Christmas, currentTier(state), Formulas.christmasHeroes()
	local rarity = heroes[1].Rarity
	local stage = frame(Color3.new(1, 1, 1), UDim2.fromOffset(0, 88), UDim2.fromOffset(420, 198), {
		Theme.corner(18),
		make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(18, 26, 74), Color3.fromRGB(86, 142, 206)) }),
		Theme.rarityStroke(rarity, 2.5),
	}, { Name = "Christmas", ClipsDescendants = true, Parent = content })
	flakes = {}
	for index = 1, 22 do
		local size = 3 + index % 3
		local dot = frame(Color3.new(1, 1, 1), UDim2.new(), UDim2.fromOffset(size, size), { Theme.round() }, { Name = "Flake", BackgroundTransparency = 0.35, Parent = stage })
		flakes[index] = { dot = dot, x = index * 0.618 % 1, speed = 0.05 + index % 4 * 0.018, start = index * 0.37 }
	end
	text("CHRISTMAS GACHA", 18, Color3.new(1, 1, 1), UDim2.fromOffset(0, 6), UDim2.new(1, 0, 0, 24), { Font = Theme.Black, TextXAlignment = CENTER, ZIndex = 2, Parent = stage })
	text(if rules.On then "Only here, while it lasts" else string.format("Only here, until %s %d", MONTHS[rules.Until[1]], rules.Until[2]), 12, Color3.fromRGB(214, 234, 255), UDim2.fromOffset(0, 28), UDim2.new(1, 0, 0, 16), { TextXAlignment = CENTER, ZIndex = 2, Parent = stage })
	for index, companion in heroes do
		local side = frame(Theme.Night, UDim2.fromOffset(14 + (index - 1) * 200, 50), UDim2.fromOffset(192, 138), {
			Theme.corner(14),
			Theme.rarityStroke(rarity, 1.5),
			Theme.picture(companion.Id, UDim2.fromOffset(8, 8), 86),
			Theme.rarityText(rarity, text(companion.Name, 17, Theme.Text, UDim2.fromOffset(8, 96), UDim2.fromOffset(120, 22), { Font = Theme.Black })),
			text(Theme.className(companion), 11, Theme.Text, UDim2.fromOffset(8, 117), UDim2.fromOffset(178, 15)),
			text(Theme.odds(Formulas.christmasChance(companion, tier, state.christmasPity)), 20, Theme.Gold, UDim2.fromOffset(100, 10), UDim2.fromOffset(84, 26), { Font = Theme.Black, TextXAlignment = Enum.TextXAlignment.Right }),
			text(if owns(state, companion.Id) then "✓ Owned" else "per roll", 11, if owns(state, companion.Id) then Color3.fromRGB(150, 240, 180) else Theme.Muted, UDim2.fromOffset(100, 35), UDim2.fromOffset(84, 15), { TextXAlignment = Enum.TextXAlignment.Right }),
		}, { Name = "Hero_" .. companion.Id, BackgroundTransparency = 0.25, ZIndex = 2, Parent = stage })
		local look = Theme.button("Inspect", Theme.Accent, UDim2.fromOffset(106, 62), UDim2.fromOffset(78, 28), function()
			inspect(actions, companion.Id)
		end)
		look.Name = "Inspect_" .. companion.Id
		look.Label.TextSize = 12
		look.Parent = side
	end

	local count = state.christmasPity
	local left = rules.Pity - count
	frame(Theme.Night, UDim2.fromOffset(0, 292), UDim2.fromOffset(420, 46), {
		Theme.corner(12),
		text(if left <= 1 then "One of the two is guaranteed on the next roll" else string.format("One of the two is guaranteed within %d rolls", left), 13, Theme.Text, UDim2.fromOffset(14, 5), UDim2.fromOffset(310, 18), { Font = Theme.Bold }),
		text(count .. " / " .. rules.Pity, 13, Theme.Gold, UDim2.new(1, -94, 0, 5), UDim2.fromOffset(80, 18), { Font = Theme.Black, TextXAlignment = Enum.TextXAlignment.Right }),
		frame(Theme.Off, UDim2.fromOffset(14, 28), UDim2.new(1, -28, 0, 9), {
			Theme.round(),
			frame(Color3.fromRGB(150, 214, 255), UDim2.new(), UDim2.fromScale(math.clamp(count / (rules.Pity - 1), 0, 1), 1), { Theme.round() }, { Name = "Fill" }),
		}, { Name = "Pity" }),
	}, { Name = "Guarantee", Parent = content })

	local side = frame(Theme.Row, UDim2.fromOffset(432, 88), UDim2.fromOffset(288, 250), {
		Theme.corner(18),
		Theme.shade(0.3),
		text("TIER " .. tier .. " ODDS PER ROLL", 12, Theme.Muted, UDim2.fromOffset(16, 6), UDim2.fromOffset(256, 16), { Font = Theme.Black }),
	}, { Name = "ChristmasOdds", Parent = content })
	-- The two heroes, and everyone else together by rarity.
	local rows, shared = {}, {}
	for _, item in Formulas.christmasItems() do
		local chance = Formulas.christmasChance(item, tier, count)
		if item.Season then
			table.insert(rows, { item.Name, item.Rarity, chance, true })
		else
			shared[item.Rarity] = (shared[item.Rarity] or 0) + chance
		end
	end
	local rarities = Formulas.rarities("companion")
	for index = #rarities, 1, -1 do
		local name = rarities[index]
		table.insert(rows, { if name == rarity then "Other " .. name .. " heroes" else name, name, shared[name] or 0 })
	end
	for index, row in rows do
		local name, kind, chance, special = table.unpack(row, 1, 4)
		local color = Theme.rarityColor(kind)
		frame(color:Lerp(Theme.Night, if special then 0.45 else 0.78), UDim2.fromOffset(12, 24 + (index - 1) * 23), UDim2.fromOffset(264, 21), {
			Theme.corner(7),
			Theme.rarityStroke(kind, if special then 1.5 else 1, if special then 0 else 0.6),
			Theme.rarityText(kind, text(name, 12, color, UDim2.fromOffset(12, 0), UDim2.new(0.68, 0, 1, 0), { Font = Theme.Bold })),
			text(if chance > 0 or count + 1 >= rules.Pity then Theme.odds(math.floor(chance * 1000 + 0.5) / 1000) else "from tier " .. Formulas.tierWith(kind), if chance > 0 then 13 else 11, if chance > 0 then Theme.Text else Theme.Muted, UDim2.fromScale(0.5, 0), UDim2.new(0.5, -12, 1, 0), { Font = Theme.Black, TextXAlignment = Enum.TextXAlignment.Right }),
		}, { Name = "Row" .. index, Parent = side })
	end
	Theme.button("See every hero and their odds", Theme.Off, UDim2.fromOffset(12, 212), UDim2.fromOffset(264, 30), function()
		view = "odds"
		actions.redraw(true)
	end).Parent = side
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
	local tier = if picked then Formulas.selectorTier(state, GachaScreen.tier) else currentTier(state)
	local heading = "Odds per roll at tier " .. tier .. ", the rarest first. They add up to 100%."
	if picked then
		heading = string.format("Odds on your next roll at tier %d. From roll %d without %s their chance goes up every time, and roll %d is certain.",
			tier, Formulas.riseFrom(picked.Rarity) + 1, picked.Name, GameConfig.Selector.Pity[picked.Rarity])
	end
	local christmas = GachaScreen.banner == "christmas"
	if christmas then
		heading = string.format("Odds on your next roll at tier %d. After %d rolls without one of the two Christmas heroes, the next one is certain to be one of them.", tier, GameConfig.Christmas.Pity - 1)
	end
	text(heading, 13, Theme.Muted, UDim2.fromOffset(126, 0), UDim2.fromOffset(590, 36), { TextWrapped = true }).Parent = content
	local list = Theme.list(content, UDim2.fromOffset(0, 46), UDim2.fromOffset(720, 364))
	local rows = {}
	for index, item in if christmas then Formulas.christmasItems() else bannerItems() do
		local chance = if christmas then Formulas.christmasChance(item, tier, state.christmasPity) elseif picked then Formulas.selectorChance(item, tier, picked.Id, state.pity[picked.Rarity]) else Formulas.chance(if GachaScreen.banner == "gear" then "gear" else "companion", item, tier)
		if chance > 0 then
			table.insert(rows, { item = item, chance = chance, index = index })
		end
	end
	table.sort(rows, function(a, b)
		if (a.item.Season ~= nil) ~= (b.item.Season ~= nil) then
			return a.item.Season ~= nil -- the ones this banner is about
		end
		return if a.chance == b.chance then a.index < b.index else a.chance < b.chance
	end)
	for order, entry in rows do
		local item, chance = entry.item, entry.chance
		local name = item.Name .. (if GachaScreen.banner == "gear" then "   " .. Formulas.gearText(item.Id) else "")
		frame(Theme.Row, UDim2.new(), UDim2.new(1, -12, 0, 40), {
			Theme.corner(10),
			Theme.picture(item.Id, UDim2.fromOffset(6, 5), 30),
			Theme.rarityText(item.Rarity, text(name, 14, Theme.Text, UDim2.fromOffset(48, 0), UDim2.new(0.7, -48, 1, 0), { Font = Theme.Bold })),
			text(Theme.odds(chance), 15, Theme.Text, UDim2.fromScale(0.7, 0), UDim2.new(0.3, -14, 1, 0), { Font = Theme.Bold, TextXAlignment = Enum.TextXAlignment.Right }),
		}, { Name = "Row" .. order, LayoutOrder = order, Parent = list })
	end
	return list
end

-- A hero up close: its model, turning and showing its attack, beside everything it can do. ids are the heroes to leaf through
-- and onTurn(id) shows another one.
local function drawUpClose(content, state, id, ids, onTurn)
	local companion, owned = Formulas.getCompanion(id), Formulas.owned(state, id)
	local rarity = Formulas.rarity(id, owned)
	local color = Theme.rarityColor(rarity)
	local place = table.find(ids, id) or 1
	for index, step in if #ids > 1 then { -1, 1 } else {} do
		local button = Theme.button(if step < 0 then "‹  Previous" else "Next  ›", Theme.Off, UDim2.fromOffset(480 + (index - 1) * 122, 0), UDim2.fromOffset(118, 36), function()
			onTurn(ids[(place - 1 + step) % #ids + 1])
		end)
		button.Name = if step < 0 then "PreviousHero" else "NextHero"
		button.Parent = content
	end

	local stage = frame(Color3.new(1, 1, 1), UDim2.fromOffset(0, 46), UDim2.fromOffset(290, 364), {
		Theme.corner(18),
		Theme.rarityStroke(rarity, 2.5),
	}, { Name = "Stage", ClipsDescendants = true, Parent = content })
	Theme.rarityBackdrop(stage, rarity, 18)
	local rig = Rig.new(companion.Model, 1)
	if rig then
		-- Far enough back for wings and long weapons.
		local middle, reach = Vector3.new(0, rig.top * 0.48, 0), 0
		for _, part in rig.model:GetChildren() do
			if part:IsA("BasePart") and part.Transparency < 1 then
				local at = part.Position
				reach = math.max(reach, Vector3.new(at.X, 0, at.Z).Magnitude)
			end
		end
		local camera = Instance.new("Camera")
		camera.FieldOfView = 30
		camera.CFrame = CFrame.lookAt(middle + Vector3.new(0, 0.2, -1).Unit * math.max(rig.top * 2.7, reach * 4.7), middle)
		local world = Instance.new("WorldModel") -- without it the joints do not move
		local viewport = make("ViewportFrame", {
			Name = "Model",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Ambient = Color3.fromRGB(190, 185, 200),
			LightColor = Color3.fromRGB(255, 246, 230),
			LightDirection = Vector3.new(-1, -1.5, 2),
			CurrentCamera = camera,
			Parent = stage,
		}, { camera, world })
		rig.model.Parent = world
		-- The same hero goes on turning from where it was when the window is drawn again.
		turning = { id = id, rig = rig, view = viewport, time = if turning and turning.id == id then turning.time else 0 }
	end

	Theme.rarityText(rarity, text(companion.Name, 24, color, UDim2.fromOffset(306, 44), UDim2.fromOffset(410, 30), { Font = Theme.Black, Parent = content }))
	text(string.format("%s%s    %s    %s", rarity, if rarity ~= companion.Rarity then " (evolved)" else "", Theme.className(companion), power(rarity)), 13, Theme.Text, UDim2.fromOffset(306, 74), UDim2.fromOffset(410, 18), { Font = Theme.Bold, Parent = content })
	text(if owned then string.format("✓ %s, Lv. %d  %s", if owned.from then "Borrowed from " .. owned.from else "Yours", owned.level, Theme.stars(Formulas.stars(owned.dupes))) else "Not yours yet", 12, if owned then Color3.fromRGB(150, 240, 180) else Theme.Muted, UDim2.fromOffset(306, 93), UDim2.fromOffset(410, 16), { Font = Theme.Bold, Parent = content })
	local list = Theme.list(content, UDim2.fromOffset(306, 114), UDim2.fromOffset(414, 240))
	local kin = companion.From
	if kin then
		frame(color:Lerp(Theme.Night, 0.65), UDim2.new(), UDim2.new(1, -12, 0, 50), {
			Theme.corner(10),
			Theme.stroke(color, 1.5, 0.3),
			Theme.portrait(kin, UDim2.fromOffset(6, 5), UDim2.fromOffset(40, 40)),
			text("Awakened form of " .. Formulas.getCompanion(kin).Name, 14, Theme.Text, UDim2.fromOffset(56, 6), UDim2.new(1, -66, 0, 18), { Font = Theme.Bold }),
			text("Two separate heroes to collect.", 12, Theme.Muted, UDim2.fromOffset(56, 25), UDim2.new(1, -66, 0, 16)),
		}, { Name = "Awakening", LayoutOrder = 0, Parent = list })
	end
	for order, index in Formulas.abilityOrder(id) do
		local ability = Formulas.tuned(id, index, owned and owned.dupes)
		local open = owned ~= nil and Formulas.ability(id, index, owned.level) ~= nil
		local row = frame(Theme.Row, UDim2.new(), UDim2.new(1, -12, 0, 54), {
			Theme.corner(10),
			text(ability.Name, 14, if ability.Kind == "Ultimate" then Theme.Gold else Theme.Text, UDim2.fromOffset(12, 5), UDim2.new(1, -110, 0, 18), { Font = Theme.Bold }),
			text((if ability.Kind == "Ultimate" then "Ultimate, " else "") .. (if open then "unlocked" else "level " .. Formulas.abilityLevel(id, index)), 12, if open then Color3.fromRGB(150, 240, 180) else Theme.Muted, UDim2.new(1, -132, 0, 5), UDim2.fromOffset(120, 18), { Font = Theme.Bold, TextXAlignment = Enum.TextXAlignment.Right }),
			Keywords.text(Formulas.abilityText(ability), 12, Theme.Muted, UDim2.fromOffset(12, 23), UDim2.new(1, -24, 0, 28), 372, { TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }),
		}, { Name = "Ability" .. index, LayoutOrder = order, Parent = list })
		Keywords.whole(row, ability.Name, color, Formulas.abilityText(ability), 12, 366, 28)
	end
	for number in GameConfig.Stars do
		local steps = Formulas.starSteps(id, number)
		local lines = {}
		for _, step in steps do
			table.insert(lines, step[1] .. ": " .. step[2])
		end
		local have = owned ~= nil and Formulas.stars(owned.dupes) >= number
		frame(Theme.Night, UDim2.new(), UDim2.new(1, -12, 0, 28 + #steps * 30), {
			Theme.corner(10),
			text(Theme.stars(number), 14, Theme.Gold, UDim2.fromOffset(12, 5), UDim2.fromOffset(120, 18)),
			text(if have then "✓ Active" else "At " .. number .. (if number == 1 then " star" else " stars"), 12, Theme.Muted, UDim2.new(1, -132, 0, 5), UDim2.fromOffset(120, 18), { Font = Theme.Bold, TextXAlignment = Enum.TextXAlignment.Right }),
			Keywords.text(table.concat(lines, "\n"), 12, Theme.Muted, UDim2.fromOffset(12, 24), UDim2.new(1, -24, 0, #steps * 30), 372, { TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }),
		}, { Name = "Star" .. number, LayoutOrder = 100 + number, Parent = list })
	end
	return list
end

-- The info of a hero the player owns or borrows, opened from the Companions menu or the gear window.
function GachaScreen.drawInfo(content, state, id, ids, onTurn, onBack, onGear)
	local back = Theme.button("‹  Back", Theme.Off, UDim2.fromOffset(0, 0), UDim2.fromOffset(110, 36), onBack)
	back.Name = "Back"
	back.Parent = content
	local list = drawUpClose(content, state, id, ids, onTurn)
	Theme.button("Gear and levels", Theme.Accent, UDim2.fromOffset(306, 362), UDim2.fromOffset(414, 48), onGear).Parent = content
	return list
end

-- The info of a top prize, with a button to aim for it.
local function drawInspect(content, state, actions)
	backButton(content, actions)
	local ids = {}
	for _, item in topItems() do
		table.insert(ids, item.Id)
	end
	local companion, best = Formulas.getCompanion(inspected), Formulas.tierFor(state.best)
	local list = drawUpClose(content, state, inspected, ids, function(id)
		inspect(actions, id)
	end)
	if companion.Season then
		text("Only comes from the " .. companion.Season .. " gacha", 14, Theme.Gold, UDim2.fromOffset(306, 362), UDim2.fromOffset(414, 48), { Name = "OnlyThere", Font = Theme.Bold, TextXAlignment = CENTER, Parent = content })
		return list
	end
	local open, aimed = Formulas.canPick(companion.Id, best) or Formulas.canPickGolden(companion.Id, state.golden), state.picked == companion.Id
	Theme.button(if aimed then "You are aiming for this hero" elseif open then "Aim for this hero" else "🔒 Can be picked from tier " .. Formulas.tierWith(companion.Rarity), if open and not aimed then Theme.Good else Theme.Off, UDim2.fromOffset(306, 362), UDim2.fromOffset(414, 48), function()
		if open and not aimed then
			actions.request("pickHero", companion.Id, function()
				view, GachaScreen.banner = "main", "selector"
				actions.redraw(true)
			end)
		end
	end).Parent = content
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
	for index, rarity in Formulas.rarities(GachaScreen.banner) do
		table.insert(lines, text(rarity .. " " .. Theme.odds(odds[rarity]), 13, Theme.rarityColor(rarity), UDim2.fromOffset(16 + (index - 1) * 116, 36), UDim2.fromOffset(114, 20), { Font = Theme.Bold }))
	end
	frame(Theme.Row, UDim2.fromOffset(0, 46), UDim2.fromOffset(720, 68), { Theme.corner(12), table.unpack(lines) }, { Parent = content })
	Theme.button("See every item and its odds", Theme.Off, UDim2.fromOffset(456, 0), UDim2.fromOffset(264, 36), function()
		view = "odds"
		GachaScreen.tier = tier
		actions.redraw(true)
	end).Parent = content
	text(string.format("🎟️ You have %d", state.tickets), 15, Theme.Gold, UDim2.fromOffset(126, 0), UDim2.fromOffset(200, 36), { Font = Theme.Bold, Parent = content })
	-- The selector is not for tickets, so from there they roll heroes.
	local banner = if GachaScreen.banner == "gear" then "gear" else "companion"
	for index, count in { 1, 10 } do
		local use = Theme.button(if count == 1 then "Use 1 ticket" else "Roll 10 for 10 tickets", if state.tickets < count then Theme.Off elseif count == 10 then Theme.Accent else Theme.Good, UDim2.fromOffset((index - 1) * 364, 126), UDim2.fromOffset(356, 60), function()
			roll(actions, "rollTicket", { banner = banner, count = count })
		end)
		use.Name = "Ticket" .. count
		use.Parent = content
	end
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
	rays, hero, sparkles, flakes = nil, nil, nil, nil
	local christmas = Formulas.isChristmas(os.time())
	if GachaScreen.banner == "christmas" and not christmas then
		view, GachaScreen.banner = "main", "companion"
	end
	if view == "inspect" and inspected then
		return drawInspect(content, state, actions)
	elseif view == "odds" then
		return drawFullOdds(content, state, actions)
	elseif view == "tickets" then
		return drawTickets(content, state, actions)
	end
	local tabs = { { "companion", "Heroes" }, { "selector", "Pick a hero" }, { "gear", "Equipment" } }
	if christmas then
		table.insert(tabs, { "christmas", "Christmas" })
	end
	local width = if christmas then 112 else 146
	for index, tab in tabs do
		local base = if tab[1] == "christmas" then Color3.fromRGB(196, 44, 56) else Theme.Off
		local button = Theme.button(tab[2], if GachaScreen.banner == tab[1] then Theme.Accent else base, UDim2.fromOffset((index - 1) * width, 0), UDim2.fromOffset(width - 6, 36), function()
			GachaScreen.banner = tab[1]
			actions.redraw(true)
		end)
		button.Name = "Tab_" .. tab[1]
		if christmas then
			button.Label.TextSize = 14
		end
		button.Parent = content
	end
	local found, items = 0, topItems()
	for _, item in items do
		found += if owns(state, item.Id) then 1 else 0
	end
	text(string.format("%s essence     ★ Top prizes %d / %d", Formulas.short(state.essence), found, #items), 14, Theme.Gold, UDim2.fromOffset(450, 0), UDim2.fromOffset(266, 36), { Font = Theme.Bold, TextXAlignment = Enum.TextXAlignment.Right, Parent = content })
	if GachaScreen.banner == "selector" then
		drawSelector(content, state, actions, live)
		return nil
	end
	drawTiers(content, state, actions)
	if GachaScreen.banner == "christmas" then
		drawChristmas(content, state, actions)
	else
		drawSpotlight(content, state, actions)
		drawOdds(content, state, actions)
	end
	drawButtons(content, state, actions, live)
	return nil
end

function GachaScreen.start()
	RunService.RenderStepped:Connect(function(delta)
		if turning and turning.view.Parent then
			-- A slow turn, and an attack every few seconds.
			turning.time += delta
			local swing = (turning.time % 4.5 - 3.1) / 1.4
			turning.rig:play(if swing > 0 then "Attack" else "Idle")
			turning.rig:step(delta, CFrame.Angles(0, math.rad(20) + turning.time * 0.6, 0), if swing > 0 then swing else nil)
		end
		if flakes and flakes[1].dot.Parent then
			for _, flake in flakes do
				local fallen = (os.clock() * flake.speed + flake.start) % 1
				flake.dot.Position = UDim2.fromScale(flake.x + 0.02 * math.sin(fallen * 12 + flake.start), fallen)
			end
		end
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
