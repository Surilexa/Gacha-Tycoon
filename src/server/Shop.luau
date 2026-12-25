-- What players own in the shop. Everything there is a game pass, so Roblox itself remembers who bought what: it is asked
-- once when somebody joins and told by the purchase window after that. Nothing here is random.
local MarketplaceService = game:GetService("MarketplaceService")

local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)
local Formulas = require(game:GetService("ReplicatedStorage").Shared.Formulas)
local Profiles = require(script.Parent.Profiles)

local ATTEMPTS = 4

local Shop = {}

-- The pets that are out, only those that are owned, as a new list.
function Shop.pets(data)
	local pets = {}
	for _, id in data.shop.pets do
		if data.passes[id] then
			table.insert(pets, id)
		end
	end
	return pets
end

-- Pets and trails go on by themselves when they are new.
local function show(data, item)
	if item.Kind == "Pet" then
		if not table.find(data.shop.pets, item.Id) and #Shop.pets(data) < GameConfig.PetSlots then
			table.insert(data.shop.pets, item.Id)
		end
	elseif item.Kind == "Trail" then
		data.shop.trail = item.Id
	end
end

-- The player owns every piece of an outfit set now.
function Shop.giveSet(data, id)
	local _, pieces = Formulas.getSet(id)
	for _, piece in pieces do
		data.accessories.owned[piece.Id] = true
	end
end

-- Remembers that an item is owned. Outfit pieces and pets for game money stay in the player's data, everything else is looked up on every visit.
local function own(data, item)
	if Formulas.getSet(item.Id) then
		Shop.giveSet(data, item.Id)
	elseif Formulas.getAccessory(item.Id) then
		data.accessories.owned[item.Id] = true
	else
		data.passes[item.Id] = true
		if item.Cash then
			data.pets[item.Id] = true
		end
	end
end

-- Hands over something that was paid for with game money.
function Shop.give(data, item)
	own(data, item)
	show(data, item)
end

local forSale = {}
for _, list in { GameConfig.Shop, GameConfig.Accessories, GameConfig.Sets } do
	table.move(list, 1, #list, #forSale + 1, forSale)
end

-- Looks up everything the player bought before. onFound runs once at the end if there was anything.
function Shop.check(player, onFound)
	local profile = Profiles.get(player)
	local found = false
	for _, item in forSale do
		for attempt = 1, if item.PassId == 0 then 0 else ATTEMPTS do
			local ok, owned = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, item.PassId)
			if ok then
				if owned then
					own(profile.data, item)
					found = true
				end
				break
			end
			task.wait(attempt * 2)
		end
	end
	if found then
		onFound(player)
	end
end

-- Puts a pet or trail that is owned on show, or away again.
function Shop.use(data, id)
	local item = type(id) == "string" and Formulas.getShopItem(id)
	if not item or not data.passes[id] then
		return false, "You do not own that yet."
	end
	if item.Kind == "Pet" then
		local pets = Shop.pets(data)
		local place = table.find(pets, id)
		if place then
			table.remove(pets, place)
		elseif #pets >= GameConfig.PetSlots then
			return false, string.format("%d pets can be out at once. Put one away first.", GameConfig.PetSlots)
		else
			table.insert(pets, id)
		end
		data.shop.pets = pets
		return true
	elseif item.Kind ~= "Trail" then
		return false, "That always works by itself."
	end
	data.shop.trail = if data.shop.trail == id then "" else id
	return true
end

-- For testers: has an item without buying it, until they leave.
function Shop.try(data, id)
	local item = type(id) == "string" and Formulas.getShopItem(id)
	if not item then
		return false, "Unknown item."
	end
	if data.passes[id] then
		data.passes[id] = nil
	else
		data.passes[id] = true
		show(data, item)
	end
	return true
end

-- The trail that others see: only one that is owned.
function Shop.trail(data)
	return if data.passes[data.shop.trail] then data.shop.trail else ""
end

function Shop.start(onBought)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, bought)
		local profile = Profiles.get(player)
		for _, item in if bought and profile then forSale else {} do
			if item.PassId == passId and passId ~= 0 then
				own(profile.data, item)
				show(profile.data, item)
				onBought(player, item)
			end
		end
	end)
end

return Shop
