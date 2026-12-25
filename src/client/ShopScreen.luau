-- The shop, in tabs: cosmetics, the season pass, pets, dust and longer boss fights. Outfit pieces cost dust and can be tried on first. Everything
-- shows exactly what it does. Nothing here is random, and no heroes are sold. The Pets menu, with the player's own, is here too.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Formulas = require(Shared.Formulas)
local SeasonScreen = require(script.Parent.SeasonScreen)
local Theme = require(script.Parent.Theme)
local Viewer = require(script.Parent.Viewer)
local make, text, frame = Theme.make, Theme.text, Theme.frame

local CENTER = Enum.TextXAlignment.Center
local WIDTH, HEIGHT = 172, 196
-- The tabs with a plain list of shelves.
local SHELVES = {
	Pets = {
		{ Title = "Pets for you and your group", Kinds = { "Pet" } },
		{ Title = "Vac pets: pick up money for you. Only the longest reach applies.", Kinds = { "Pet", "Vac" }, Vacuum = true },
		{ Title = "Small pets for in-game cash", Kinds = { "Pet" }, Cash = true },
	},
	Extras = {
		{ Title = "Longer boss fights. Only the longest applies.", Kinds = { "Time" } },
	},
}
local TABS = { "Cosmetics", "Season", "Pets", "Dust", "Extras" }
local TITLES = { Season = "Season pass" } -- where that is not the name
local WIDTHS = { Cosmetics = 96, Season = 116 } -- the others are 80 wide
local COLUMNS = 4
local LIMIT = string.format("Only %d pets can be equipped at once.", GameConfig.PetSlots)
local DAMAGE_LIMIT = string.format("All pets together multiply damage by %g at most.", GameConfig.MostPetDamage)
local SETS, TRAILS = "Sets", "Trails" -- stand beside the places on the body

local ShopScreen = { tab = TABS[1] }
local slotName = SETS -- which outfit pieces are shown, or SETS or TRAILS
local trying = {} -- [slot] = the outfit piece on the character in the shop, whether it is owned or not
local picked = nil -- the piece or set that was tried on last
local prices = {} -- [pass or product id] = the price in Robux once Roblox has told it, or false while it is being asked

-- Asks for the price once and redraws when it is known. The purchase window shows it again either way.
local function priceOf(item, actions)
	local id = item.PassId or item.ProductId
	if prices[id] == nil then
		prices[id] = false
		task.spawn(function()
			local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, id, if item.PassId then Enum.InfoType.GamePass else Enum.InfoType.Product)
			if ok and info.PriceInRobux then
				prices[id] = info.PriceInRobux
				actions.redrawIf("Shop")
				actions.redrawIf("Pets")
			end
		end)
	end
	return prices[id]
end

local function picture(item)
	if item.Model then
		return { Theme.creature(item.Model) }
	elseif item.Kind == "Time" then
		return {
			text("⏳", 52, Theme.Text, UDim2.new(), UDim2.fromScale(1, 0.82), { TextXAlignment = CENTER }),
			text("+" .. item.Seconds .. "s", 16, item.Color, UDim2.fromScale(0, 0.72), UDim2.fromScale(1, 0.24), { Font = Theme.Black, TextXAlignment = CENTER, TextStrokeTransparency = 0.4 }),
		}
	end
	local ribbon = frame(Color3.new(1, 1, 1), UDim2.fromScale(0.1, 0.34), UDim2.fromScale(0.8, 0.32), {
		Theme.round(),
		make("UIGradient", { Color = ColorSequence.new(item.Colors[2], item.Colors[1]), Transparency = NumberSequence.new(0.9, 0) }),
	}, { Rotation = -8 })
	return { ribbon }
end

-- What the button says, its colour and what it does.
local function offer(item, state, actions)
	if state.passes[item.Id] then
		local shown = table.find(state.shop.pets, item.Id) ~= nil or state.shop.trail == item.Id
		if item.Kind == "Pet" or item.Kind == "Trail" then
			return if shown then "Put away" else "Use", if shown then Theme.Off else Theme.Accent, function()
				actions.request("useItem", item.Id)
			end
		end
		return "✓ Yours", Theme.Row, function() end
	end
	if item.Cash then
		if not Formulas.reachedZone(state, item) then
			return "🔒 Zone " .. item.Zone, Theme.Off, function()
				actions.toast("Reach Zone " .. item.Zone .. " to buy the " .. item.Name .. ".")
			end
		end
		return "$" .. Formulas.short(item.Cash), if state.cash >= item.Cash then Theme.Good else Theme.Off, function()
			actions.request("buyPet", item.Id)
		end
	end
	if item.PassId == 0 then
		return if item.Price then string.format("R$ %d  (soon)", item.Price) else "Coming soon", Theme.Off, function()
			actions.toast(item.Name .. " is not for sale yet.")
		end
	end
	local price = priceOf(item, actions)
	price = price or item.Price
	return if price then "R$ " .. price else "Buy", Theme.Good, function()
		MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, item.PassId)
	end
end

local function card(item, position, state, actions, width)
	width = width or WIDTH
	local owned = state.passes[item.Id] == true
	local accent = item.Color or (item.Colors and item.Colors[1]) or Theme.Gold
	local label, color, onClick = offer(item, state, actions)
	local button = Theme.button(label, color, UDim2.new(0, 10, 1, -44), UDim2.new(1, if state.dev then -62 else -20, 0, 34), onClick)
	button.Name = "Get"
	local body = frame(Theme.Row, position, UDim2.fromOffset(width, HEIGHT), {
		Theme.corner(14),
		Theme.shade(0.25),
		Theme.stroke(if owned then Theme.Good else accent, if owned then 2.5 else 1.5, if owned then 0 else 0.5),
		frame(accent:Lerp(Theme.Night, 0.75), UDim2.fromOffset(10, 10), UDim2.new(1, -20, 0, 92), { Theme.corner(10), table.unpack(picture(item)) }, { ClipsDescendants = true }),
		text(item.Name, 14, Theme.Text, UDim2.fromOffset(10, 106), UDim2.new(1, -20, 0, 18), { Font = Theme.Black, TextXAlignment = CENTER }),
		text(Formulas.shopText(item), 11, Theme.Gold, UDim2.fromOffset(6, 124), UDim2.new(1, -12, 0, 28), { TextXAlignment = CENTER, TextWrapped = true }),
		button,
	}, { Name = item.Id })
	if item.Radius then
		local tag = text("VACUUM", 10, Theme.Night, UDim2.fromOffset(14, 14), UDim2.fromOffset(58, 16), {
			Name = "Vacuum", BackgroundColor3 = Theme.Gold, BackgroundTransparency = 0, Font = Theme.Black, TextXAlignment = CENTER, ZIndex = 3, Parent = body,
		})
		Theme.corner(8).Parent = tag
	end
	if state.dev then
		-- Only testers see this one.
		local try = Theme.button("DEV", Theme.Danger, UDim2.new(1, -48, 1, -44), UDim2.fromOffset(38, 34), function()
			actions.request("devShop", item.Id)
		end)
		try.Name = "Try"
		try.Label.TextSize = 10
		try.Parent = body
	end
	return body
end

-- The buttons to get an outfit piece or a set, or to wear it. It costs dust. One with a price in Robux has a button for that too.
local function getButtons(item, state, actions, position, size)
	local row = frame(Theme.Night, position, size, nil, { BackgroundTransparency = 1 })
	if item.Season and not state.accessories.owned[item.Id] then
		local pass = Theme.button("Season pass", Theme.Accent, UDim2.new(), UDim2.fromScale(1, 1), function()
			Viewer.close()
			actions.openShop("Season")
		end)
		pass.Name, pass.Label.TextSize, pass.Parent = "Get", 12, row
		return row
	end
	local _, pieces = Formulas.getSet(item.Id)
	local owned, worn, price
	if pieces then
		price, owned, worn = Formulas.setPrice(state, item.Id), true, true
		for _, piece in pieces do
			owned = owned and state.accessories.owned[piece.Id] == true
			worn = worn and state.accessories.worn[piece.Slot] == piece.Id
		end
	else
		price, owned, worn = Formulas.accessoryPrice(item.Id), state.accessories.owned[item.Id] == true, state.accessories.worn[item.Slot] == item.Id
	end
	local both = not owned and (item.PassId ~= 0 or item.Price ~= nil)
	local label, shade = "✨ " .. Formulas.short(price), if Formulas.outfitDust(state) >= price then Theme.Good else Theme.Off
	if owned then
		label, shade = if not worn then "Wear" elseif pieces then "✓ Worn" else "Take off", if worn then Theme.Off else Theme.Accent
	end
	local button = Theme.button(label, shade, UDim2.new(), UDim2.new(if both then 0.5 else 1, if both then -3 else 0, 1, 0), function()
		if pieces then
			actions.request(if owned then "wearSet" else "buySet", item.Id)
		else
			actions.request(if owned then "wearAccessory" else "buyAccessory", item.Id)
		end
	end)
	button.Name, button.Label.TextSize, button.Parent = "Get", 12, row
	if both then
		local ready = item.PassId ~= 0
		local robux = ready and priceOf(item, actions) or item.Price
		local buy = Theme.button(if robux then "R$ " .. robux else "Buy", if ready then Theme.Good else Theme.Off, UDim2.new(0.5, 3, 0, 0), UDim2.new(0.5, -3, 1, 0), function()
			if ready then
				MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, item.PassId)
			else
				actions.toast(item.Name .. " is not for sale for Robux yet.")
			end
		end)
		buy.Name, buy.Label.TextSize, buy.Parent = "Buy", 12, row
	end
	return row
end

-- One outfit piece on the shelf. Pressing its picture puts it on the character beside it.
local function pieceCard(item, position, state, actions)
	local color = Theme.rarityColor(item.Rarity)
	local owned, on = state.accessories.owned[item.Id] == true, trying[item.Slot] == item.Id
	local body = frame(Theme.Row, position, UDim2.fromOffset(121, 146), {
		Theme.corner(12),
		Theme.stroke(if on then Theme.Gold elseif owned then Theme.Good else color, if on then 3 else 1.5, if on then 0 else 0.3),
		Theme.outfitPicture(item.Id, UDim2.fromOffset(22, 7), UDim2.fromOffset(77, 77)),
		text(item.Name, 11, color:Lerp(Theme.Text, 0.35), UDim2.fromOffset(3, 85), UDim2.fromOffset(115, 28), { Font = Theme.Bold, TextXAlignment = CENTER, TextWrapped = true }),
		getButtons(item, state, actions, UDim2.fromOffset(8, 115), UDim2.fromOffset(105, 25)),
	}, { Name = item.Id })
	local try = make("TextButton", { Name = "TryOn", Text = "", BackgroundTransparency = 1, Size = UDim2.fromOffset(121, 113), ZIndex = 4, Parent = body })
	try.Activated:Connect(function()
		trying[item.Slot] = if on then nil else item.Id
		picked = if on then nil else item.Id
		actions.redraw()
	end)
	return body
end

-- One outfit set, worn by a mannequin. Pressing it puts the whole set on the character beside it.
local function setCard(set, position, state, actions)
	local _, pieces = Formulas.getSet(set.Id)
	local price, single, owned = Formulas.setPrice(state, set.Id)
	local on, have, missing = picked == set.Id, {}, {}
	for _, piece in pieces do
		table.insert(if state.accessories.owned[piece.Id] then have else missing, piece)
	end
	local lines = {}
	for _, piece in table.move(missing, 1, #missing, #have + 1, have) do
		table.insert(lines, (if state.accessories.owned[piece.Id] then "✓ " else "• ") .. piece.Name)
	end
	local body = frame(Theme.Row, position, UDim2.fromOffset(249, 214), {
		Theme.corner(14),
		Theme.stroke(if on then Theme.Gold elseif price == 0 then Theme.Good else Theme.Accent, if on then 3 else 1.5, if on then 0 else 0.3),
		frame(Theme.Night, UDim2.fromOffset(8, 8), UDim2.fromOffset(108, 162), { Theme.corner(10), Theme.setPicture(pieces, UDim2.new(), UDim2.fromScale(1, 1)) }, { ClipsDescendants = true }),
		text(set.Name, 15, Theme.Text, UDim2.fromOffset(124, 8), UDim2.fromOffset(120, 18), { Font = Theme.Black }),
		text(string.format("%d / %d pieces", owned, #pieces), 11, Theme.Gold, UDim2.fromOffset(124, 26), UDim2.fromOffset(120, 14), { Name = "Owned", Font = Theme.Bold }),
		text(table.concat(lines, "\n"), 10, Theme.Muted, UDim2.fromOffset(124, 43), UDim2.fromOffset(122, 98), { Name = "Pieces", TextYAlignment = Enum.TextYAlignment.Top }),
		text(if price == 0 then "" else "One by one: ✨ " .. Formulas.short(single), 10, Theme.Muted, UDim2.fromOffset(124, 152), UDim2.fromOffset(120, 16), { Name = "Single" }),
		getButtons(set, state, actions, UDim2.fromOffset(8, 178), UDim2.fromOffset(233, 28)),
	}, { Name = set.Id })
	local try = make("TextButton", { Name = "TryOn", Text = "", BackgroundTransparency = 1, Size = UDim2.fromOffset(249, 174), ZIndex = 4, Parent = body })
	try.Activated:Connect(function()
		table.clear(trying)
		picked = if on then nil else set.Id
		for _, piece in if on then {} else pieces do
			trying[piece.Slot] = piece.Id
		end
		actions.redraw()
	end)
	return body
end

-- The player's own character in what they try on. words are shown until they pick something.
local function drawFitting(content, state, actions, words)
	local looks = Formulas.looks(state)
	for slot, id in trying do
		looks[slot] = id
	end
	local item = picked and Formulas.getAccessory(picked)
	local about = if item then item.Rarity .. " · " .. Formulas.slotLabel(item.Slot) else ""
	if picked and not item then
		item, about = Formulas.getSet(picked), "Outfit set"
	end
	local shade = if item and item.Rarity then Theme.rarityColor(item.Rarity) else Theme.Text
	local view = {
		looks = looks, title = if item then item.Name else "Your character", about = about, color = shade,
		buttons = item and function(position, size)
			return getButtons(item, state, actions, position, size)
		end,
	}
	Viewer.update(view)
	local side = frame(Theme.Night, UDim2.fromOffset(0, 42), UDim2.fromOffset(198, 366), {
		Theme.corner(14),
		Theme.character(Players.LocalPlayer.UserId, looks, UDim2.fromOffset(0, 24), UDim2.fromOffset(198, 262), "small"),
		text(if item then item.Name else words, if item then 14 else 12, if item then shade else Theme.Muted, UDim2.fromOffset(6, 292), UDim2.fromOffset(186, if item then 18 else 68), {
			Name = "Trying", Font = Theme.Bold, TextXAlignment = CENTER, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
		}),
		if item then text(about, 11, Theme.Muted, UDim2.fromOffset(6, 309), UDim2.fromOffset(186, 14), { TextXAlignment = CENTER }) else nil,
		if item then getButtons(item, state, actions, UDim2.fromOffset(16, 328), UDim2.fromOffset(166, 30)) else nil,
	}, { Name = "Fitting", Parent = content })
	local larger = Theme.button("Enlarge", Theme.Accent, UDim2.fromOffset(6, 8), UDim2.fromOffset(58, 22), function()
		Viewer.open(view)
	end)
	larger.Name, larger.Label.TextSize, larger.Parent = "Enlarge", 11, side
	if next(trying) then
		local reset = Theme.button("Reset", Theme.Off, UDim2.fromOffset(68, 8), UDim2.fromOffset(46, 22), function()
			table.clear(trying)
			picked = nil
			actions.redraw()
		end)
		reset.Name, reset.Label.TextSize, reset.Parent = "ResetTry", 11, side
	end
	if next(looks) then
		-- Off with everything, tried on or worn.
		local none = Theme.button("Remove all", Theme.Danger, UDim2.fromOffset(118, 8), UDim2.fromOffset(74, 22), function()
			table.clear(trying)
			picked = nil
			if next(state.accessories.worn) then
				actions.request("wearNothing")
			else
				actions.redraw()
			end
		end)
		none.Name, none.Label.TextSize, none.Parent = "RemoveAll", 11, side
	end
end

-- Every outfit piece, set and trail, with the character beside them.
local function drawCosmetics(content, state, actions)
	drawFitting(content, state, actions, "Press a piece to try it on")
	local function show(name)
		slotName = name
		actions.redraw()
	end
	Theme.accessoryTabs(slotName, state, UDim2.fromOffset(208, 42), 514, show, 6, { SETS }, { TRAILS }).Parent = content
	local list = make("ScrollingFrame", {
		Name = "Shelves", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(208, 112), Size = UDim2.fromOffset(512, 296), ScrollBarThickness = 5, Parent = content,
	})
	local place = 0
	if slotName == TRAILS then
		for _, trail in GameConfig.Shop do
			if trail.Kind == "Trail" then
				card(trail, UDim2.fromOffset(2 + place % 3 * 168, 3 + place // 3 * (HEIGHT + 8)), state, actions, 162).Parent = list
				place += 1
			end
		end
		list.CanvasSize = UDim2.fromOffset(0, math.ceil(place / 3) * (HEIGHT + 8))
	elseif slotName == SETS then
		for _, set in GameConfig.Sets do
			if Formulas.getSet(set.Id) then
				setCard(set, UDim2.fromOffset(2 + place % 2 * 254, 3 + place // 2 * 220), state, actions).Parent = list
				place += 1
			end
		end
		if place == 0 then
			text("Outfit sets are coming soon.", 14, Theme.Muted, UDim2.fromOffset(0, 60), UDim2.fromOffset(506, 24), { Name = "Nothing", TextXAlignment = CENTER, Parent = list })
		end
		list.CanvasSize = UDim2.fromOffset(0, math.ceil(place / 2) * 220 + 4)
	else
		for _, piece in Formulas.accessoriesByRarity() do
			if piece.Slot == slotName then
				pieceCard(piece, UDim2.fromOffset(2 + place % 4 * 126, 3 + place // 4 * 152), state, actions).Parent = list
				place += 1
			end
		end
		list.CanvasSize = UDim2.fromOffset(0, math.ceil(place / 4) * 152 + 4)
	end
	list:SetAttribute("Page", slotName)
	return list
end

-- The dust packs.
local function drawDust(content, state, actions)
	text("Dust bought here can only be spent on outfits, never on heroes or gear.", 14, Theme.Text, UDim2.fromOffset(6, 50), UDim2.fromOffset(700, 20), { Name = "OnlyOutfits", Font = Theme.Bold, Parent = content })
	text("You also get dust for free from recycling, achievements and login rewards.", 12, Theme.Muted, UDim2.fromOffset(6, 72), UDim2.fromOffset(700, 16), { Parent = content })
	for index, pack in GameConfig.DustProducts do
		local ready = pack.ProductId ~= 0
		local price = ready and priceOf(pack, actions) or pack.Price
		local body = frame(Theme.Row, UDim2.fromOffset(2 + (index - 1) * (WIDTH + 6), 104), UDim2.fromOffset(WIDTH, HEIGHT + 14), {
			Theme.corner(14),
			Theme.shade(0.25),
			Theme.stroke(Theme.Gold, 1.5, 0.5),
			text("✨", 24 + index * 8, Theme.Gold, UDim2.fromOffset(0, 14), UDim2.new(1, 0, 0, 62), { TextXAlignment = CENTER }),
			text(Formulas.short(pack.Dust) .. " dust", 19, Theme.Text, UDim2.fromOffset(6, 82), UDim2.new(1, -12, 0, 24), { Font = Theme.Black, TextXAlignment = CENTER }),
			text("Enough for:\n" .. pack.Text, 12, Theme.Gold, UDim2.fromOffset(8, 108), UDim2.new(1, -16, 0, 48), { TextXAlignment = CENTER, TextWrapped = true }),
		}, { Name = "Dust" .. index, Parent = content })
		local buy = Theme.button(if ready then "R$ " .. price else string.format("R$ %d  (soon)", price), if ready then Theme.Good else Theme.Off, UDim2.new(0, 10, 1, -44), UDim2.new(1, if state.dev then -62 else -20, 0, 34), function()
			if ready then
				MarketplaceService:PromptProductPurchase(Players.LocalPlayer, pack.ProductId)
			else
				actions.toast("Dust is not for sale yet.")
			end
		end)
		buy.Name, buy.Parent = "Get", body
		if state.dev then
			local try = Theme.button("DEV", Theme.Danger, UDim2.new(1, -48, 1, -44), UDim2.fromOffset(38, 34), function()
				actions.request("devDustPack", index)
			end)
			try.Name, try.Label.TextSize, try.Parent = "Try", 10, body
		end
	end
	return nil
end

-- The four places for pets with what they add up to, and every pet the player owns.
function ShopScreen.drawPets(content, state, actions)
	local out, owned = {}, {}
	for _, item in GameConfig.Shop do
		if item.Kind == "Pet" and state.passes[item.Id] then
			table.insert(owned, item)
		end
	end
	for _, id in state.shop.pets do
		if state.passes[id] then
			table.insert(out, Formulas.getShopItem(id))
		end
	end
	local side = frame(Theme.Row, UDim2.fromOffset(0, 20), UDim2.fromOffset(272, 364), {
		Theme.corner(14),
		text(string.format("Out with you   %d / %d", #out, GameConfig.PetSlots), 15, Theme.Text, UDim2.fromOffset(14, 8), UDim2.fromOffset(240, 20), { Font = Theme.Black }),
	}, { Name = "Out", Parent = content })
	for index = 1, GameConfig.PetSlots do
		local item = out[index]
		local cell = make("TextButton", {
			Name = "Place" .. index, Text = "", BackgroundColor3 = Theme.Night,
			Position = UDim2.fromOffset(12 + (index - 1) % 2 * 126, 34 + (index - 1) // 2 * 116), Size = UDim2.fromOffset(120, 110), Parent = side,
		}, {
			Theme.corner(12),
			Theme.stroke(if item then Theme.Good else Theme.Line, if item then 2 else 1),
			if item then frame(Theme.Night, UDim2.fromOffset(10, 4), UDim2.fromOffset(100, 82), { Theme.creature(item.Model) }, { BackgroundTransparency = 1 })
				else text("+", 34, Theme.Line, UDim2.new(), UDim2.new(1, 0, 0, 88), { TextXAlignment = CENTER }),
			text(if item then item.Name else "Free", 12, if item then Theme.Text else Theme.Muted, UDim2.fromOffset(2, 88), UDim2.new(1, -4, 0, 16), { Font = Theme.Bold, TextXAlignment = CENTER }),
		})
		if item then
			cell.Activated:Connect(function()
				actions.request("useItem", item.Id)
			end)
		end
	end
	local total = Formulas.petTotals(state.shop.pets)
	text("TOGETHER, FOR YOUR WHOLE GROUP", 10, Theme.Muted, UDim2.fromOffset(14, 265), UDim2.fromOffset(250, 12), { Font = Theme.Bold, Parent = side })
	for index, stat in GameConfig.PetStatOrder do
		local amount = total[stat] or 0
		text(string.format("+%d%% %s", amount * 100 + 0.5, GameConfig.PetStats[stat]), 11, if amount > 0 then Theme.Gold else Theme.Muted, UDim2.fromOffset(14 + (index - 1) % 2 * 140, 279 + (index - 1) // 2 * 15), UDim2.fromOffset(if index % 2 == 1 then 138 else 114, 14), { Font = Theme.Black, Name = "Total" .. stat, Parent = side })
	end
	local vac = Formulas.vac(Formulas.vacNumber(state))
	text(if vac then string.format("🧲 %s fetches money, reach %d", vac.Name, vac.Radius) else "🧲 No pet that fetches money", 11, if vac then Theme.Gold else Theme.Muted, UDim2.fromOffset(14, 338), UDim2.fromOffset(250, 13), { Font = Theme.Bold, Name = "Vacuum", Parent = side })
	text(string.format("Damage from pets: x%.2f of x%g at most", math.min(Formulas.petDamage(total), GameConfig.MostPetDamage), GameConfig.MostPetDamage), 10, Theme.Muted, UDim2.fromOffset(14, 350), UDim2.fromOffset(250, 12), { Name = "Most", Parent = side })
	text(LIMIT, 13, Theme.Gold, UDim2.fromOffset(292, 0), UDim2.fromOffset(270, 36), { Name = "Limit", Font = Theme.Bold, Parent = content })
	local toShop = Theme.button("Pet shop  ›", Theme.Good, UDim2.fromOffset(584, 0), UDim2.fromOffset(128, 36), function()
		actions.openShop("Pets")
	end)
	toShop.Name, toShop.Parent = "PetShop", content
	local list = make("ScrollingFrame", {
		Name = "Owned", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(284, 42), Size = UDim2.fromOffset(436, 364),
		ScrollBarThickness = 5, CanvasSize = UDim2.fromOffset(0, math.ceil(#owned / 2) * (HEIGHT + 8)), Parent = content,
	})
	for index, item in owned do
		card(item, UDim2.fromOffset(30 + (index - 1) % 2 * (WIDTH + 14), 2 + (index - 1) // 2 * (HEIGHT + 8)), state, actions).Parent = list
	end
	if #owned == 0 then
		text("No pets yet", 22, Theme.Text, UDim2.fromOffset(0, 110), UDim2.new(1, -8, 0, 30), { Font = Theme.Black, TextXAlignment = CENTER, Parent = list })
		text("Small pets can be bought with in-game cash.", 13, Theme.Muted, UDim2.fromOffset(60, 144), UDim2.new(1, -128, 0, 50), { TextWrapped = true, TextXAlignment = CENTER, Parent = list })
	end
	return list
end

-- Shelves of cards, one under the other.
local function drawShelves(sections, content, state, actions)
	local list = make("ScrollingFrame", {
		Name = "Shelves", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 1, -62), ScrollBarThickness = 5, Parent = content,
	})
	local top = 0
	for _, section in sections do
		text(section.Title, 15, Theme.Gold, UDim2.fromOffset(4, top), UDim2.fromOffset(700, 26), { Font = Theme.Black, Parent = list })
		local place = 0
		for _, item in GameConfig.Shop do
			if table.find(section.Kinds, item.Kind) and (item.Radius ~= nil) == (section.Vacuum == true) and (item.Cash ~= nil) == (section.Cash == true) then
				card(item, UDim2.fromOffset(2 + place % COLUMNS * (WIDTH + 6), top + 30 + place // COLUMNS * (HEIGHT + 8)), state, actions).Parent = list
				place += 1
			end
		end
		top += 34 + math.ceil(place / COLUMNS) * (HEIGHT + 8)
	end
	list.CanvasSize = UDim2.fromOffset(0, top)
	list:SetAttribute("Page", ShopScreen.tab)
	return list
end

function ShopScreen.draw(content, state, actions)
	local at = 0
	for _, name in TABS do
		local width = WIDTHS[name] or 80
		local button = Theme.button(TITLES[name] or name, if name == ShopScreen.tab then Theme.Accent else Theme.Row, UDim2.fromOffset(at, 0), UDim2.fromOffset(width, 34), function()
			ShopScreen.tab = name
			actions.redraw()
		end)
		button.Name, button.Parent = "Shop" .. name, content
		at += width + 4
	end
	if ShopScreen.tab == "Pets" then
		Theme.button("My pets", Theme.Good, UDim2.new(1, -134, 0, 0), UDim2.fromOffset(128, 34), function()
			actions.openMenu("Pets")
		end).Parent = content
		text(LIMIT .. " " .. DAMAGE_LIMIT, 13, Theme.Gold, UDim2.fromOffset(6, 40), UDim2.fromOffset(700, 18), { Name = "Limit", Font = Theme.Bold, Parent = content })
	elseif ShopScreen.tab == "Extras" then
		text("All purchases here are permanent.", 13, Theme.Muted, UDim2.fromOffset(6, 40), UDim2.fromOffset(700, 18), { Parent = content })
	else
		text("✨ " .. Formulas.short(Formulas.outfitDust(state)) .. " dust", 15, Theme.Gold, UDim2.fromOffset(474, 0), UDim2.fromOffset(if ShopScreen.tab == "Dust" then 244 else 130, 34), { Name = "Balance", Font = Theme.Black, TextXAlignment = Enum.TextXAlignment.Right, Parent = content })
	end
	if ShopScreen.tab == "Cosmetics" or ShopScreen.tab == "Season" then
		local more = Theme.button("Get dust", Theme.Good, UDim2.fromOffset(614, 0), UDim2.fromOffset(104, 34), function()
			actions.openShop("Dust")
		end)
		more.Name, more.Parent = "GetDust", content
		if ShopScreen.tab == "Season" then
			local only, dust = 0, 0
			for _, rewards in Formulas.season().Rewards do
				only += if rewards.Pass.Kind == "Outfit" then 1 else 0
				dust += rewards.Pass.Amount or 0
			end
			drawFitting(content, state, actions, string.format("The pass gives %d outfit pieces that are only here, and %s dust. Buy it late and you still get everything up to your tier.", only, Formulas.short(dust)))
			return SeasonScreen.draw(content, state, actions, trying, function(piece)
				local on = trying[piece.Slot] == piece.Id
				trying[piece.Slot] = if on then nil else piece.Id
				picked = if on then nil else piece.Id
				actions.redraw()
			end, priceOf)
		end
		return drawCosmetics(content, state, actions)
	elseif ShopScreen.tab == "Dust" then
		return drawDust(content, state, actions)
	end
	return drawShelves(SHELVES[ShopScreen.tab], content, state, actions)
end

return ShopScreen
