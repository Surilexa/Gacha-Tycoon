local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local Achievements = require(ReplicatedStorage.Shared.Achievements)
local Guide = require(ReplicatedStorage.Shared.Guide)
local OutfitLibrary = require(ReplicatedStorage.Shared.OutfitLibrary)
local Actions = require(script.Parent.Actions)
local Arenas = require(script.Parent.Arenas)
local Battle = require(script.Parent.Battle)
local DevTools = require(script.Parent.DevTools)
local Drops = require(script.Parent.Drops)
local Friends = require(script.Parent.Friends)
local Groups = require(script.Parent.Groups)
local Mobs = require(script.Parent.Mobs)
local Outfits = require(script.Parent.Outfits)
local Profiles = require(script.Parent.Profiles)
local Purchases = require(script.Parent.Purchases)
local Seasons = require(script.Parent.Seasons)
local Shop = require(script.Parent.Shop)

OutfitLibrary.collect()

local ACTIONS_PER_SECOND = 12
local LOOKS = { friends = true, viewProfile = true } -- actions that change nothing

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local function remote(className, name)
	local instance = Instance.new(className)
	instance.Name = name
	instance.Parent = remotes
	return instance
end
local actionRemote = remote("RemoteFunction", "Action")
local stateRemote = remote("RemoteEvent", "State")
local dropRemote = remote("RemoteEvent", "Drop")
local newsRemote = remote("RemoteEvent", "News")
local damageRemote = remote("UnreliableRemoteEvent", "Damage")
remote("RemoteEvent", "Attack")
remote("RemoteEvent", "Cast")
remote("RemoteEvent", "Ultimate")
-- Unreliable because a lost damage number does not matter.
remote("UnreliableRemoteEvent", "Hits")
remotes.Parent = ReplicatedStorage

local random = Random.new()
local budgets = {}

-- What the group menu shows: who is in the group and where, and who sent an invite.
local function groupState(player)
	local group = { members = {}, invites = {} }
	for _, member in Groups.of(player).members do
		local arena = Arenas.of(member)
		table.insert(group.members, { id = member.UserId, name = member.DisplayName, zone = arena and arena.zone })
	end
	for _, from in Groups.invitesFor(player) do
		table.insert(group.invites, { id = from.UserId, name = from.DisplayName })
	end
	return group
end

local function sync(player)
	local profile = Profiles.get(player)
	if not profile then
		return
	end
	local data = profile.data
	-- Attributes are visible to everyone, so other players can see these companions.
	player:SetAttribute("Equipped", table.concat(data.equipped, ","))
	local levels = {}
	for index, id in data.equipped do
		levels[index] = Formulas.owned(data, id).level
	end
	player:SetAttribute("Levels", table.concat(levels, ",")) -- in the same order, for drawing abilities
	player:SetAttribute("Magnet", Formulas.vacNumber(data))
	player:SetAttribute("Pets", table.concat(Shop.pets(data), ","))
	Outfits.trail(player, Shop.trail(data))
	player:SetAttribute("Title", data.profile.title)
	local evolved = {}
	for index, id in data.equipped do
		evolved[index] = Formulas.owned(data, id).evolved or 0
	end
	player:SetAttribute("Evolved", table.concat(evolved, ","))
	Outfits.wear(player, Formulas.looks(data))
	stateRemote:FireClient(player, {
		cash = data.cash,
		level = data.level,
		xp = data.xp,
		zone = data.zone,
		best = data.best,
		guide = data.guide,
		starterPull = data.starterPull,
		picked = data.picked,
		pity = data.pity,
		christmasPity = data.christmasPity,
		slots = data.slots,
		magnet = data.magnet,
		upgrades = data.upgrades,
		tickets = data.tickets,
		golden = data.golden,
		beaten = data.beaten,
		login = data.login,
		season = data.season,
		dust = data.dust,
		boughtDust = data.boughtDust,
		essence = data.essence,
		accessories = data.accessories,
		aura = data.aura,
		passes = data.passes,
		party = data.party,
		shop = data.shop,
		profile = data.profile,
		achievements = data.achievements,
		stats = data.stats,
		companions = data.companions,
		equipped = data.equipped,
		helper = data.helper,
		gear = data.gear,
		gearFound = data.gearFound,
		perks = data.perks,
		coins = data.coins,
		rebirths = data.rebirths,
		settings = data.settings,
		ultimates = Battle.ultimateWaits(player, data),
		group = groupState(player),
		infiniteCash = profile.infiniteCash,
		endlessUltimates = profile.endlessUltimates == true,
		dev = DevTools.allowed(player),
		revision = profile.revision,
	})
end

-- Sends each player the damage charts: their own heroes, and everyone in their group.
local function sendDamage()
	local shares, totals = {}, {}
	for _, player in Players:GetPlayers() do
		local profile = Profiles.get(player)
		if profile then
			shares[player], totals[player] = Battle.damageOf(player, profile.data)
		end
	end
	for player, heroes in shares do
		local members, sum = {}, 0
		for _, member in Groups.of(player).members do
			sum += totals[member] or 0
		end
		for _, member in Groups.of(player).members do
			local top, most, support = nil, 0, 0
			for id, share in shares[member] or {} do
				support += share.support
				if share.own + share.support > most then
					top, most = id, share.own + share.support
				end
			end
			local part = if sum > 0 then (totals[member] or 0) / sum else 0
			table.insert(members, {
				id = member.UserId, name = member.DisplayName, own = part * (1 - support), support = part * support, top = top, topShare = most,
			})
		end
		damageRemote:FireClient(player, { heroes = heroes, members = members, dps = totals[player], groupDps = sum })
	end
end

-- Menus only rebuild when the revision changes, so call this for anything beyond cash and XP.
local function syncAll(player)
	local profile = Profiles.get(player)
	if profile then
		profile.revision += 1
		sync(player)
	end
end

-- Swift feet from the Upgrades menu, the rebirth shop and pets.
local function updateSpeed(player, profile)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = 16 * (1 + Formulas.perk(profile.data, "swift")) * (1 + Formulas.petBonus(profile.data, "Swift")) * (1 + Formulas.upgrade(profile.data, "speed"))
	end
end

-- Blessings and pets reach everyone in the group who is in the same zone.
local function shareAuras()
	for _, player in Players:GetPlayers() do
		local profile = Profiles.get(player)
		if profile then
			local total, party, blessings = 0, {}, {}
			for _, member in Groups.of(player).members do
				local other = Arenas.of(member) == Arenas.of(player) and Profiles.get(member)
				if other then
					if member ~= player then
						for id, power in Formulas.blessings(other.data) do
							total += power
							table.insert(blessings, { player = member, id = id, power = power })
						end
					end
					for stat, amount in Formulas.petTotals(Shop.pets(other.data)) do
						party[stat] = math.max(party[stat] or 0, amount)
					end
				end
			end
			party = Formulas.limitPets(party)
			Battle.setBlessings(player, blessings)
			local data = profile.data
			local changed = math.abs(total - data.aura) > 1e-6
			for stat in GameConfig.PetStats do
				changed = changed or party[stat] ~= data.party[stat]
			end
			if changed then
				data.aura, data.party = total, party
				updateSpeed(player, profile)
				syncAll(player)
			end
		end
	end
end

-- Gives every achievement whose goal has been reached. The news names the best of them and says how many there were.
local function award(player, profile)
	local data, best, count = profile.data, nil, 0
	for _, achievement in Achievements.List do
		if not data.achievements[achievement.Id] and Achievements.progress(data, achievement) >= achievement.Need then
			data.achievements[achievement.Id] = true
			data.dust += Achievements.Dust[achievement.Rarity]
			count += 1
			if not best or Achievements.Dust[achievement.Rarity] > Achievements.Dust[best.Rarity] then
				best = achievement
			end
		end
	end
	if best then
		newsRemote:FireClient(player, "achievement", best.Id, count)
		syncAll(player)
	end
end

-- Ends the step of the guide that a new player has just finished, one at a time so that each can be read.
local function advance(player, profile)
	local data = profile.data
	if Guide.isDone(data) then
		local index = data.guide
		data.guide += 1
		for name, amount in Guide.Steps[index].Reward do
			data[name] += amount
		end
		newsRemote:FireClient(player, "guide", index)
		syncAll(player)
	end
end

local function addXp(profile, amount)
	local data = profile.data
	data.xp += amount
	while data.level < GameConfig.MaxPlayerLevel and data.xp >= Formulas.xpToNext(data.level) do
		data.xp -= Formulas.xpToNext(data.level)
		data.level += 1
		profile.revision += 1
	end
	if data.level >= GameConfig.MaxPlayerLevel then
		data.xp = 0
	end
end

-- An outfit piece from a chest or a boss goes straight to its owner. A repeat turns into dust.
local function giveAccessory(player)
	local profile = Profiles.get(player)
	local id = Formulas.pickAccessory(random:NextNumber() * 100)
	local mine, slot = profile.data.accessories, Formulas.getAccessory(id).Slot
	local dust = mine.owned[id] and math.floor(Formulas.accessoryPrice(id) * GameConfig.Chests.RepeatDust)
	if dust then
		profile.data.dust += dust
	else
		mine.owned[id] = true
		mine.worn[slot] = mine.worn[slot] or id
	end
	newsRemote:FireClient(player, "accessory", id, dust)
	syncAll(player)
end
Drops.onChest = function(player)
	Profiles.get(player).data.stats.chests += 1
	giveAccessory(player)
end

-- Puts a treasure chest somewhere in the zone, a good walk from the player where there is room.
local nextChest = {} -- [player] = when
local function placeChest(player)
	local arena, root = Arenas.of(player), player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not arena or not root then
		return
	end
	nextChest[player] = os.clock() + GameConfig.Chests.Every
	local spot
	for _ = 1, 8 do
		local angle, out = random:NextNumber() * 2 * math.pi, 15 + random:NextNumber() * 30
		spot = arena.center + Vector3.new(math.cos(angle) * out, 1.2, math.sin(angle) * out)
		if (spot - root.Position).Magnitude > 25 then
			break
		end
	end
	Drops.spawn(player, spot, 0, "chest")
	newsRemote:FireClient(player, "chest")
end
DevTools.onChest = placeChest

Mobs.onClicked = Battle.focus

-- Rewards are split by damage dealt, so sharing a mob is always fair.
Mobs.onKilled = function(mob)
	for player, damage in mob.damage do
		local profile = Profiles.get(player)
		if profile then
			local share = damage / mob.maxHealth
			local boss, stats = mob.boss, profile.data.stats
			stats.kills += 1
			stats.bosses += if boss then 1 else 0
			local function bonus(perk, stat)
				return Formulas.perk(profile.data, perk) * (1 + Formulas.petBonus(profile.data, stat))
			end
			addXp(profile, math.floor(Formulas.mobXp(mob.level) * (if boss then boss.Xp else 1) * bonus("wisdom", "Wisdom") * share + 0.5))
			local pay = if boss then Formulas.boss(mob.zone, bonus("fortune", "Fortune")).cash else Formulas.mobCash(mob.level) * bonus("fortune", "Fortune")
			local cash = math.floor(pay * share + 0.5)
			local coins = math.min(if boss then 12 else 3, cash)
			for index = 1, coins do
				local value = cash // coins + (if index <= cash % coins then 1 else 0)
				local reach = if boss then 9 else 3
				local spread = Vector3.new(math.random(-reach, reach), 1 - mob.width / 2, math.random(-reach, reach))
				Drops.spawn(player, mob.position + spread, value)
			end
			-- The chance is shared the same way as the money.
			if random:NextNumber() < (boss or GameConfig).GearDropChance * share then
				local gear = Formulas.pick("gear", Formulas.tierFor(mob.zone), random:NextNumber() * 100)
				Drops.spawn(player, mob.position + Vector3.new(0, 1.5 - mob.width / 2, 0), 0, gear)
			end
			if boss and random:NextNumber() < GameConfig.Chests.BossChance * share then
				giveAccessory(player)
			end
			if boss and share >= GameConfig.BossTickets.LeastShare then
				local tickets = Formulas.bossTickets(mob.zone, profile.data)
				profile.data.beaten[tostring(mob.zone)] = true
				profile.data.golden += tickets
				profile.revision += 1
				newsRemote:FireClient(player, "tickets", tickets, profile.data.golden)
			end
			sync(player)
		end
	end
end

Mobs.bossTime = function(player)
	local profile = Profiles.get(player)
	return if profile then Formulas.bossTime(profile.data) else GameConfig.Boss.TimeLimit
end
-- Out of time: the team turns to other monsters until the player clicks the boss again.
Mobs.onReset = function(mob, damage)
	for player in mob.arena.players do
		Battle.unfocus(player, mob)
	end
	for player in damage do
		newsRemote:FireClient(player, "bossReset", Formulas.zone(mob.zone).Boss or "boss")
	end
end
-- A boss that was beaten earlier has come back.
Mobs.onBoss = function(mob)
	Arenas.tell(mob.arena, newsRemote, "boss", Formulas.zone(mob.zone).Name)
end

Drops.onCollected = sync
Drops.onGear = function(player, gear, star)
	local profile = Profiles.get(player)
	newsRemote:FireClient(player, "found", gear, star, profile ~= nil and Formulas.gearCopies(profile.data, gear) <= 1)
	syncAll(player)
end
Groups.onChanged = syncAll
Actions.onInvite = function(player, from)
	newsRemote:FireClient(player, "invite", from.UserId, from.DisplayName)
end
Battle.onUltimate = sync
-- Real wins only: everyone in the server hears about each Legendary and Ultimate.
Actions.onTopPrize = function(player, item)
	newsRemote:FireAllClients("prize", item, player.DisplayName, player.UserId)
end

local function rootOf(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		return character:FindFirstChild("HumanoidRootPart")
	end
	return nil
end

actionRemote.OnServerInvoke = function(player, name, argument)
	local now = os.clock()
	local budget = budgets[player]
	if not budget or now - budget.start >= 1 then
		budget = { start = now, used = 0 }
		budgets[player] = budget
	end
	budget.used += 1
	if budget.used > ACTIONS_PER_SECOND then
		return false, "Slow down a little."
	end

	local profile = Profiles.get(player)
	if not profile then
		return false, "Still loading."
	end
	if name == "ready" then
		sync(player)
		return true
	end
	-- Names starting with "on" are callbacks for this script, not actions.
	local action = type(name) == "string" and not name:find("^on%u") and (Actions[name] or DevTools.allowed(player) and DevTools.actions[name])
	if not action then
		return false, "Unknown action."
	end
	local ok, result = action(player, profile, argument)
	if ok and Achievements.Counted[name] then
		local did = profile.data.stats.did
		did[name] = (did[name] or 0) + 1
	end
	if ok and not LOOKS[name] then
		updateSpeed(player, profile)
		syncAll(player)
	end
	return ok, result
end

local function onPlayerAdded(player)
	task.spawn(Purchases.checkPolicy, player)
	local profile = Profiles.load(player)
	if profile then
		task.spawn(Shop.check, player, syncAll)
		player.CharacterAdded:Connect(function(character)
			character:WaitForChild("Humanoid")
			updateSpeed(player, profile)
		end)
		updateSpeed(player, profile)
		-- Everyone starts on their own, in the last zone they were in.
		Arenas.watch(player)
		Outfits.watch(player)
		Arenas.enter(player, math.clamp(profile.data.here, 1, profile.data.zone))
		syncAll(player)
	end
end

Arenas.start()
Battle.start(remotes)
Drops.start(dropRemote)
Purchases.start(function(player, dust, pass)
	if dust then
		newsRemote:FireClient(player, "dust", dust)
	elseif pass then
		newsRemote:FireClient(player, "seasonPass")
	end
	syncAll(player)
end)
Shop.start(function(player, item)
	newsRemote:FireClient(player, "bought", item.Id)
	syncAll(player)
end)
Profiles.start()

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end
Players.PlayerRemoving:Connect(function(player)
	budgets[player] = nil
	nextChest[player] = nil
	Battle.forget(player)
	Arenas.forget(player)
	Outfits.forget(player)
	Groups.forget(player)
	Drops.forget(player)
	Friends.forget(player)
	Profiles.release(player)
end)

local nextDamage = 0
while true do
	task.wait(GameConfig.Combat.Tick)
	Battle.land()
	if os.clock() >= nextDamage then
		nextDamage = os.clock() + 1
		shareAuras()
		sendDamage()
		for _, player in Players:GetPlayers() do
			local profile = Profiles.get(player)
			if profile then
				profile.data.stats.group = math.max(profile.data.stats.group, #Groups.of(player).members)
				local changed, missions, tiers = Seasons.step(profile, os.clock())
				for _, id in missions do
					newsRemote:FireClient(player, "mission", id)
				end
				if tiers > 0 then
					newsRemote:FireClient(player, "tier", (Formulas.seasonTier(Formulas.season(), profile.data.season.points)))
				end
				if changed then
					syncAll(player)
				end
				award(player, profile)
				advance(player, profile)
				nextChest[player] = nextChest[player] or os.clock() + GameConfig.Chests.First
				if os.clock() >= nextChest[player] then
					placeChest(player)
				end
			end
		end
	end
	for _, player in Players:GetPlayers() do
		local profile, root = Profiles.get(player), rootOf(player)
		if profile then
			if root then
				Drops.step(player, root.Position)
			end
			Battle.think(player, profile.data, root)
		end
	end
end
