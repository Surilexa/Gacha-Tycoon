-- Shortcuts for testing. The server checks who is asking, so normal players cannot use them.
-- Changes other than infinite cash are saved like normal progress; "devReset" starts over.
local RunService = game:GetService("RunService")

local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)
local Arenas = require(script.Parent.Arenas)
local Drops = require(script.Parent.Drops)
local Profiles = require(script.Parent.Profiles)

local DevTools = { actions = {} }

function DevTools.allowed(player)
	if RunService:IsStudio() or table.find(GameConfig.DevUserIds, player.UserId) then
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
		data.gear[gear.Id] = (data.gear[gear.Id] or 0) + 1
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

function DevTools.actions.devArtifacts(_, profile)
	for _, artifact in GameConfig.Artifacts do
		profile.data.artifacts.owned[artifact.Id] = true
	end
	return true
end

function DevTools.actions.devDust(_, profile)
	profile.data.dust += 1000
	return true
end

-- Puts the selector banner one roll away from its guarantee.
function DevTools.actions.devPity(_, profile)
	for rarity, count in GameConfig.Selector.Pity do
		profile.data.pity[rarity] = count - 1
	end
	return true
end

function DevTools.actions.devReset(player, profile)
	-- Keep receipts, so a past purchase can never be granted a second time.
	local receipts = profile.data.receipts
	profile.data = Profiles.newData()
	profile.data.receipts = receipts
	profile.infiniteCash = false
	Drops.forget(player)
	Arenas.enter(player, 1)
	return true
end

return DevTools
