-- Heroes that can be borrowed from friends and group members, also while they are offline: their last save is read
-- straight from the data store and never changed. The borrower keeps a copy of the hero's stars and gear.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Formulas = require(Shared.Formulas)
local Groups = require(script.Parent.Groups)
local Profiles = require(script.Parent.Profiles)

local RULES = GameConfig.Borrow
local READERS = 6 -- saves read at the same time
local SPARE_READS = 15 -- reads left for loading players who join

local Friends = {}
local found = {} -- [player] = { at = when it was made, list }

-- Everyone this player may borrow from, group members first, as { id, name }.
local function people(player)
	local list, known = {}, { [player.UserId] = true }
	local function add(id, name)
		if not known[id] and #list < RULES.Friends then
			known[id] = true
			table.insert(list, { id = id, name = name })
		end
	end
	for _, member in Groups.of(player).members do
		add(member.UserId, member.DisplayName)
	end
	local ok, problem = pcall(function()
		local pages = Players:GetFriendsAsync(player.UserId)
		while true do
			for _, friend in pages:GetCurrentPage() do
				add(friend.Id, friend.DisplayName)
			end
			if pages.IsFinished or #list >= RULES.Friends then
				break
			end
			pages:AdvanceToNextPageAsync()
		end
	end)
	if not ok then
		warn("Reading the friends list failed:", problem)
	end
	return list
end

-- A copy of one hero in someone's save.
local function heroIn(data, id)
	local owned, gear = data.companions[id], {}
	for slot, gearId in owned.gear or {} do
		gear[slot] = if Formulas.getGear(gearId) then gearId else nil
	end
	return { id = id, level = owned.level, dupes = owned.dupes, evolved = owned.evolved, gear = gear }
end

-- The heroes someone lends: the one they chose, or else their strongest, judged by level, stars, gear and rarity.
local function heroesIn(data)
	local chosen = data.profile.lend
	if data.companions[chosen] and Formulas.getCompanion(chosen) then
		return { heroIn(data, chosen) }
	end
	local heroes = {}
	for id in data.companions do
		if Formulas.getCompanion(id) then
			local hero = heroIn(data, id)
			hero.power = Formulas.companionDps(id, hero, { level = 1, perks = {} })
			table.insert(heroes, hero)
		end
	end
	table.sort(heroes, function(a, b)
		return if a.power == b.power then a.id < b.id else a.power > b.power
	end)
	return table.move(heroes, 1, RULES.Heroes, 1, {})
end

local function canRead()
	local ok, left = pcall(DataStoreService.GetRequestBudgetForRequestType, DataStoreService, Enum.DataStoreRequestType.GetAsync)
	return ok and left > SPARE_READS
end

-- A list of { id, name, online, level, heroes = { { id, level, dupes, gear } } } of those who have played. Takes a moment.
function Friends.list(player)
	local before = found[player]
	if before and os.clock() - before.at < RULES.Refresh then
		return before.list
	end
	local everyone, list = people(player), {}
	local nextOne, working = 1, READERS
	for _ = 1, READERS do
		task.spawn(function()
			while everyone[nextOne] do
				local person = everyone[nextOne]
				local place = nextOne
				nextOne += 1
				local online = Players:GetPlayerByUserId(person.id) ~= nil
				local data = if online or canRead() then Profiles.peek(person.id) else nil
				if data then
					table.insert(list, { id = person.id, name = person.name, online = online, level = data.level, heroes = heroesIn(data), place = place })
				end
			end
			working -= 1
		end)
	end
	while working > 0 do
		task.wait()
	end
	table.sort(list, function(a, b)
		return a.place < b.place
	end)
	if player.Parent then
		found[player] = { at = os.clock(), list = list }
	end
	return list
end

-- One hero from the list this player was last shown, or nil.
function Friends.hero(player, userId, id)
	for _, friend in if found[player] then found[player].list else {} do
		if friend.id == userId then
			for _, hero in friend.heroes do
				if hero.id == id then
					return hero, friend.name
				end
			end
		end
	end
	return nil
end

-- What a player looks like to others, or nil when this one may not or cannot see it: { id, name, level, rebirths, best,
-- dps, title, lend, heroes, artifacts, achievements = how many }. Each hero also has its stats.
function Friends.profile(player, userId)
	if type(userId) ~= "number" then
		return nil
	end
	local other = Players:GetPlayerByUserId(userId)
	local name = other and other.DisplayName
	for _, friend in if found[player] then found[player].list else {} do
		name = name or friend.id == userId and friend.name
	end
	local data = name and (other or canRead()) and Profiles.peek(userId)
	if not data then
		return nil
	end
	local shown = {}
	local function show(id)
		if #shown < GameConfig.Showcase and data.companions[id] and Formulas.getCompanion(id) then
			table.insert(shown, id)
		end
	end
	for _, id in data.profile.heroes do
		show(id)
	end
	if #shown == 0 then -- nothing chosen yet: the team
		for _, id in data.equipped do
			show(id)
		end
	end
	local heroes = {}
	for index, id in shown do
		heroes[index] = heroIn(data, id)
		heroes[index].stats = Formulas.companionStats(id, data.companions[id], data)
	end
	local achievements = 0
	for _ in data.achievements do
		achievements += 1
	end
	return {
		id = userId, name = name, level = data.level, rebirths = data.rebirths, best = data.best, dps = Formulas.teamDps(data),
		title = data.profile.title, lend = data.profile.lend, heroes = heroes, artifacts = data.artifacts, achievements = achievements,
	}
end

function Friends.forget(player)
	found[player] = nil
end

return Friends
