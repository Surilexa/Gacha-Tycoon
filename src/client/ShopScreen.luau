-- The shop: pets, vac pets, longer boss fights and trails for Robux, and accessories for dust. Everything is bought once and
-- shows exactly what it does. Nothing here is random, and no heroes are sold. The Pets menu, with the player's own, is here too.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Formulas = require(Shared.Formulas)
local Theme = require(script.Parent.Theme)
local make, text, frame = Theme.make, Theme.text, Theme.frame

local CENTER = Enum.TextXAlignment.Center
local WIDTH, HEIGHT = 172, 196
local SECTIONS = {
	{ Title = "Vac pets: they run for your money while they are out. The longest reach counts.", Kinds = { "Pet", "Vac" }, Vacuum = true },
	{ Title = "Pets for you and your group", Kinds = { "Pet" } },
	{ Title = "Longer boss fights", Kinds = { "Time" } },
	{ Title = "Trails", Kinds = { "Trail" } },
	{ Title = "Accessories: looks only, also found in treasure chests", Kinds = { "Accessory" } },
}
local COLUMNS = 4

local ShopScreen = {}
local slotName = GameConfig.AccessorySlots[1].Name -- which accessories are shown
local prices = {} -- [pass id] = the price in Robux once Roblox has told it, or false while it is being asked

-- Asks for the price once and redraws when it is known. The purchase window shows it again either way.
local function priceOf(item, actions)
	if prices[item.PassId] == nil then
		prices[item.PassId] = false
		task.spawn(function()
			local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, item.PassId, Enum.InfoType.GamePass)
			if ok and info.PriceInRobux then
				prices[item.PassId] = info.PriceInRobux
				actions.redrawIf("Shop")
				actions.redrawIf("Pets")
			end
		end)
	end
	return prices[item.PassId]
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
	if item.PassId == 0 then
		return "Coming soon", Theme.Off, function()
			actions.toast(item.Name .. " is not for sale yet.")
		end
	end
	local price = priceOf(item, actions)
	return if price then "R$ " .. price else "Buy", Theme.Good, function()
		MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, item.PassId)
	end
end

local function card(item, position, state, actions)
	local owned = state.passes[item.Id] == true
	local accent = item.Color or (item.Colors and item.Colors[1]) or Theme.Gold
	local label, color, onClick = offer(item, state, actions)
	local button = Theme.button(label, color, UDim2.new(0, 10, 1, -44), UDim2.new(1, if state.dev then -62 else -20, 0, 34), onClick)
	button.Name = "Get"
	local body = frame(Theme.Row, position, UDim2.fromOffset(WIDTH, HEIGHT), {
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

-- An accessory costs dust. One with a game pass can be bought for Robux too.
local function accessoryCard(item, position, state, actions)
	local color, price = Theme.rarityColor(item.Rarity), Formulas.accessoryPrice(item.Id)
	local owned, worn = state.accessories.owned[item.Id] == true, state.accessories.worn[item.Slot] == item.Id
	local both = not owned and item.PassId ~= 0
	local body = frame(Theme.Row, position, UDim2.fromOffset(WIDTH, HEIGHT), {
		Theme.corner(14),
		Theme.shade(0.25),
		Theme.stroke(if owned then Theme.Good else color, if owned then 2.5 else 1.5, if owned then 0 else 0.5),
		Theme.artifactPicture(item.Id, UDim2.fromOffset(38, 8), UDim2.fromOffset(96, 96)),
		text(item.Name, 14, Theme.Text, UDim2.fromOffset(6, 108), UDim2.new(1, -12, 0, 18), { Font = Theme.Black, TextXAlignment = CENTER }),
		text(item.Rarity, 11, color, UDim2.fromOffset(6, 127), UDim2.new(1, -12, 0, 16), { Font = Theme.Bold, TextXAlignment = CENTER }),
	}, { Name = item.Id })
	local label, shade = "✨ " .. Formulas.short(price) .. " dust", if state.dust >= price then Theme.Good else Theme.Off
	if owned then
		label, shade = if worn then "Take off" else "Wear", if worn then Theme.Off else Theme.Accent
	end
	local button = Theme.button(label, shade, UDim2.new(0, 10, 1, -44), if both then UDim2.new(0.5, -13, 0, 34) else UDim2.new(1, -20, 0, 34), function()
		actions.request(if owned then "wearAccessory" else "buyAccessory", item.Id)
	end)
	button.Name = "Get"
	button.Parent = body
	if both then
		button.Label.Text = "✨ " .. Formulas.short(price)
		local robux = priceOf(item, actions)
		Theme.button(if robux then "R$ " .. robux else "Buy", Theme.Good, UDim2.new(0.5, 3, 1, -44), UDim2.new(0.5, -13, 0, 34), function()
			MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, item.PassId)
		end).Parent = body
	end
	return body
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
	text("In a group the strongest bonus of each kind counts.", 10, Theme.Muted, UDim2.fromOffset(14, 350), UDim2.fromOffset(250, 12), { Parent = side })
	local list = make("ScrollingFrame", {
		Name = "Owned", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(284, 0), Size = UDim2.fromOffset(436, 406),
		ScrollBarThickness = 5, CanvasSize = UDim2.fromOffset(0, math.ceil(#owned / 2) * (HEIGHT + 8)), Parent = content,
	})
	for index, item in owned do
		card(item, UDim2.fromOffset(30 + (index - 1) % 2 * (WIDTH + 14), 2 + (index - 1) // 2 * (HEIGHT + 8)), state, actions).Parent = list
	end
	if #owned == 0 then
		text("No pets yet", 22, Theme.Text, UDim2.fromOffset(0, 110), UDim2.new(1, -8, 0, 30), { Font = Theme.Black, TextXAlignment = CENTER, Parent = list })
		text("Every pet you buy shows up here. Up to four can walk with you at once, and their bonuses add up.", 13, Theme.Muted, UDim2.fromOffset(60, 144), UDim2.new(1, -128, 0, 50), { TextWrapped = true, TextXAlignment = CENTER, Parent = list })
		Theme.button("See the pets", Theme.Good, UDim2.fromOffset(134, 204), UDim2.fromOffset(160, 40), function()
			actions.openMenu("Shop")
		end).Parent = list
	end
	return list
end

function ShopScreen.draw(content, state, actions)
	text("Everything is bought once and is yours for good.", 13, Theme.Muted, UDim2.fromOffset(6, 0), UDim2.fromOffset(500, 34), { Parent = content })
	Theme.button("My pets", Theme.Accent, UDim2.new(1, -134, 0, 0), UDim2.fromOffset(128, 34), function()
		actions.openMenu("Pets")
	end).Parent = content
	local list = make("ScrollingFrame", {
		Name = "Shelves",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 40),
		Size = UDim2.new(1, 0, 1, -40),
		ScrollBarThickness = 5,
		Parent = content,
	})
	local top = 0
	for _, section in SECTIONS do
		text(section.Title, 15, Theme.Gold, UDim2.fromOffset(4, top), UDim2.fromOffset(700, 26), { Font = Theme.Black, Parent = list })
		local place = 0
		local function add(draw, item)
			draw(item, UDim2.fromOffset(2 + place % COLUMNS * (WIDTH + 6), top + 30 + place // COLUMNS * (HEIGHT + 8)), state, actions).Parent = list
			place += 1
		end
		for _, item in GameConfig.Shop do
			if table.find(section.Kinds, item.Kind) and (item.Radius ~= nil) == (section.Vacuum == true) then
				add(card, item)
			end
		end
		if section.Kinds[1] == "Accessory" then
			top += 38
			Theme.accessoryTabs(slotName, state, UDim2.fromOffset(2, top - 8), 700, function(name)
				slotName = name
				actions.redraw()
			end).Parent = list
			for _, item in Formulas.accessoriesByRarity() do
				if item.Slot == slotName then
					add(accessoryCard, item)
				end
			end
		end
		top += 34 + math.ceil(place / COLUMNS) * (HEIGHT + 8)
	end
	list.CanvasSize = UDim2.fromOffset(0, top)
	return list
end

return ShopScreen
