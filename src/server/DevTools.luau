-- Shortcuts for testing. The server checks who is asking, so normal players cannot use them.
-- Changes other than infinite cash are saved like normal progress; "devReset" starts over.
local RunService = game:GetService("RunService")

local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)
local Formulas = require(game:GetService("ReplicatedStorage").Shared.Formulas)
local Arenas = require(script.Parent.Arenas)
local Battle = require(script.Parent.Battle)
local Drops = require(script.Parent.Drops)
local Profiles = require(script.Parent.Profiles)
local Seasons = require(script.Parent.Seasons)
local Shop = require(script.Parent.Shop)

local DevTools = { actions = {} }

function DevTools.allowed(player)
	if GameConfig.TestBuild or RunService:IsStudio() or table.find(GameConfig.DevUserIds, player.UserId) then
		return true
	end
	return game.CreatorType == Enum.CreatorType.User and game.CreatorId == player.UserId
end

-- Each stat takes a step such as 1, -1 or 10 and stays inside the game's limits.
local stats = {
	level = { 1, GameConfig.MaxPlayerLevel },
	zone = { 1, GameConfig.MaxZone },
	slots = { 1, #GameConfig.Slots },
	magnet = { 0, #GameConfig.MagnetPet },
}

local function trimTeam(data)
	while #data.equipped > data.slots do
		table.remove(data.equipped)
	end
end

function DevTools.actions.devCash(_, profile)
	profile.infiniteCash = not profile.infiniteCash
	return true
end

function DevTools.actions.devUltimates(player, profile)
	profile.endlessUltimates = not profile.endlessUltimates
	Battle.setEndless(player, profile.endlessUltimates)
	return true
end

-- argument is { stat = name, step = whole number }
function DevTools.actions.devStat(_, profile, argument)
	if type(argument) ~= "table" or type(argument.step) ~= "number" or argument.step % 1 ~= 0 then
		return false, "Bad step."
	end
	local data = profile.data
	if argument.stat == "training" then
		for _, id in data.equipped do
			local owned = data.companions[id] or {} -- not a borrowed hero
			owned.level = math.clamp((owned.level or 1) + argument.step, 1, GameConfig.Training.MaxLevel)
		end
		return true
	end
	if argument.stat == "copies" then
		for _, id in data.equipped do
			local owned = data.companions[id] or {}
			owned.dupes = math.max((owned.dupes or 0) + argument.step, 0)
		end
		return true
	end
	local limits = stats[argument.stat]
	if not limits then
		return false, "Unknown stat."
	end
	data[argument.stat] = math.clamp(data[argument.stat] + argument.step, limits[1], limits[2])
	data.best = math.max(data.best, data.zone)
	data.xp = if argument.stat == "level" then 0 else data.xp
	trimTeam(data)
	return true
end

function DevTools.actions.devUnlockAll(_, profile)
	local data = profile.data
	for _, companion in GameConfig.Companions do
		data.companions[companion.Id] = data.companions[companion.Id] or { level = 1, dupes = 0 }
	end
	for _, gear in GameConfig.Gear do
		Formulas.addGear(data, gear.Id)
	end
	return true
end

-- Opens the whole game at once: every zone, slot, hero, ability, item and shop purchase, and plenty of everything to spend.
function DevTools.actions.devEverything(player, profile)
	local data = profile.data
	DevTools.actions.devUnlockAll(player, profile)
	DevTools.actions.devOutfit(player, profile)
	local highest = 1
	for _, level in GameConfig.AbilityLevels do
		highest = math.max(highest, level)
	end
	for _, owned in data.companions do
		owned.level = math.max(owned.level, highest)
	end
	data.zone, data.best = GameConfig.MaxZone, GameConfig.MaxZone
	data.slots, data.magnet = #GameConfig.Slots, #GameConfig.MagnetPet
	for _, upgrade in GameConfig.Upgrades do
		data.upgrades[upgrade.Id] = #upgrade.Levels
	end
	data.level = math.max(data.level, 500)
	for name, least in { tickets = 100, golden = 100, coins = 1e6, essence = 1e6, dust = 1e6 } do
		data[name] = math.max(data[name], least)
	end
	for _, item in GameConfig.Shop do
		if not data.passes[item.Id] then
			Shop.try(data, item.Id)
		end
	end
	return true
end

function DevTools.actions.devTickets(_, profile)
	profile.data.tickets += 10
	return true
end

function DevTools.actions.devCoins(_, profile)
	profile.data.coins = math.max(1000, profile.data.coins * 10)
	return true
end

function DevTools.actions.devEssence(_, profile)
	profile.data.essence += 20000
	return true
end

function DevTools.actions.devOutfit(_, profile)
	for _, accessory in Formulas.accessoriesByRarity() do
		profile.data.accessories.owned[accessory.Id] = true
	end
	return true
end

DevTools.onChest = nil -- set by Main: function(player)
function DevTools.actions.devChest(player)
	DevTools.onChest(player)
	return true
end

function DevTools.actions.devShop(_, profile, id)
	return Shop.try(profile.data, id)
end

-- The next login reward can be claimed right away.
function DevTools.actions.devLogin(_, profile)
	profile.data.login.last = 0
	return true
end

-- One tier further on the season pass.
function DevTools.actions.devSeason(_, profile)
	Seasons.renew(profile.data)
	Seasons.addPoints(profile.data, (Formulas.season()).TierPoints)
	return true
end

-- Has the season pass without buying it, or not any more.
function DevTools.actions.devSeasonPass(_, profile)
	Seasons.renew(profile.data)
	profile.data.season.bought = not profile.data.season.bought
	return true
end

-- What buying this dust pack would give.
function DevTools.actions.devDustPack(_, profile, index)
	local pack = GameConfig.DustProducts[index]
	if not pack then
		return false, "Unknown pack."
	end
	profile.data.boughtDust += pack.Dust
	return true
end

function DevTools.actions.devDust(_, profile)
	profile.data.dust += 1000
	return true
end

-- Puts the selector and the Christmas banner one roll away from their guarantee.
function DevTools.actions.devPity(_, profile)
	for rarity, count in GameConfig.Selector.Pity do
		profile.data.pity[rarity] = count - 1
	end
	profile.data.christmasPity = GameConfig.Christmas.Pity - 1
	return true
end

function DevTools.actions.devReset(player, profile)
	-- Keep receipts, so a past purchase can never be granted a second time.
	local receipts, passes, bought = profile.data.receipts, profile.data.passes, profile.data.season.bought
	profile.data = Profiles.newData()
	for id in passes do
		-- Pets that were bought with game money go too.
		passes[id] = if Formulas.getShopItem(id).Cash then nil else true
	end
	profile.data.receipts, profile.data.passes = receipts, passes
	Seasons.renew(profile.data)
	profile.data.season.bought = bought
	profile.infiniteCash = false
	Drops.forget(player)
	Arenas.enter(player, 1)
	return true
end

return DevTools
