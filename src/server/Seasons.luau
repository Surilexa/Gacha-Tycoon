-- The season pass on the server: points for playing, daily missions and handing over the rewards. See Seasons in GameConfig.
local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Formulas = require(Shared.Formulas)

local FIGHT = 45 -- seconds without a win until a player counts as idle

local Seasons = {}
local fights = setmetatable({}, { __mode = "k" }) -- [profile] = { kills, last = when that changed, seconds of fighting since the last full minute }

-- Hands over one reward. Returns the dust given instead of a piece that they already had.
local function give(data, reward)
	if reward.Kind == "Dust" then
		data.dust += reward.Amount
	elseif reward.Kind == "Tickets" then
		data.golden += reward.Amount
	elseif data.accessories.owned[reward.Id] then
		local dust = math.floor(Formulas.accessoryPrice(reward.Id) * GameConfig.Chests.RepeatDust)
		data.dust += dust
		return dust
	else
		data.accessories.owned[reward.Id] = true
	end
	return nil
end

-- Hands over everything that waits, and returns it: { { tier, row, reward, dust } }.
local function collect(data, season)
	local mine = data.season
	local waiting = Formulas.seasonWaiting(season, mine)
	for _, entry in waiting do
		entry.dust = give(data, entry.reward)
		local row = if entry.row == "Free" then "free" else "pass"
		mine[row] = math.max(mine[row], entry.tier)
	end
	return waiting
end
Seasons.collect = function(data)
	return collect(data, (Formulas.season()))
end

-- Starts a season for a player when a new one has begun, and a new day. Whatever they had not collected from the old season is theirs.
function Seasons.renew(data)
	local season, mine = Formulas.season(), data.season
	if mine.id ~= season.Id then
		for _, old in GameConfig.Seasons do
			if old.Id == mine.id then
				collect(data, old)
			end
		end
		mine.id, mine.points, mine.free, mine.pass, mine.bought = season.Id, 0, 0, 0, false
	end
	local today = Formulas.today()
	if mine.day ~= today then
		mine.day, mine.base, mine.done = today, {}, {}
		for _, mission in GameConfig.Missions.List do
			mine.base[mission.Stat] = data.stats[mission.Stat] or 0
		end
	end
end

local function addPoints(data, amount)
	local season, left = Formulas.season()
	local mine = data.season
	if left == 0 then
		return 0
	end
	local before = Formulas.seasonTier(season, mine.points)
	mine.points = math.min(mine.points + amount, #season.Rewards * season.TierPoints)
	return Formulas.seasonTier(season, mine.points) - before
end
Seasons.addPoints = addPoints

-- Runs once a second for every player. Returns whether anything changed, the finished missions, and how many tiers were reached.
function Seasons.step(profile, now)
	local data = profile.data
	Seasons.renew(data)
	local mine, tiers, finished, changed = data.season, 0, {}, false
	local fight = fights[profile]
	if not fight then
		fight = { kills = data.stats.kills, last = -math.huge, seconds = 0 }
		fights[profile] = fight
	end
	if fight.kills ~= data.stats.kills then
		fight.kills, fight.last = data.stats.kills, now
	end
	if now - fight.last < FIGHT then
		fight.seconds += 1
		if fight.seconds >= 60 then
			fight.seconds = 0
			data.stats.minutes += 1
			tiers += addPoints(data, GameConfig.SeasonPoints.Minute)
			changed = true
		end
	end
	for _, mission in Formulas.missions(mine.day) do
		if not mine.done[mission.Id] and Formulas.missionProgress(data, mission) >= mission.Need then
			mine.done[mission.Id] = true
			tiers += addPoints(data, GameConfig.SeasonPoints.Mission)
			table.insert(finished, mission.Id)
			changed = true
		end
	end
	return changed, finished, tiers
end

return Seasons
