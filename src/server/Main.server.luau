local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local Achievements = require(ReplicatedStorage.Shared.Achievements)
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
	player:SetAttribute("Magnet", data.magnet)
	local evolved = {}
	for index, id in data.equipped do
		evolved[index] = Formulas.owned(data, id).evolved or 0
	end
	player:SetAttribute("Evolved", table.concat(evolved, ","))
	Outfits.wear(player, Formulas.artifactLooks(data))
	stateRemote:FireClient(player, {
		cash = data.cash,
		level = data.level,
		xp = data.xp,
		zone = data.zone,
		best = data.best,
		picked = data.picked,
		pity = data.pity,
		slots = data.slots,
		magnet = data.magnet,
		tickets = data.tickets,
		dust = data.dust,
		essence = data.essence,
		artifacts = data.artifacts,
		aura = data.aura,
		profile = data.profile,
		achievements = data.achievements,
		stats = data.stats,
		companions = data.companions,
		equipped = data.equipped,
		helper = data.helper,
		gear = data.gear,
		perks = data.perks,
		coins = data.coins,
		rebirths = data.rebirths,
		settings = data.settings,
		ultimates = Battle.ultimateWaits(player, data),
		group = groupState(player),
		infiniteCash = profile.infiniteCash,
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
			local top
			for id, share in shares[member] or {} do
				if share > 0 and (not top or share > shares[member][top]) then
					top = id
				end
			end
			table.insert(members, {
				id = member.UserId, name = member.DisplayName, share = if sum > 0 then (totals[member] or 0) / sum else 0,
				top = top, topShare = if top then shares[member][top] else 0,
			})
		end
		damageRemote:FireClient(player, { heroes = heroes, members = members })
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

-- Blessings reach the heroes of everyone in the group who is in the same zone.
local function shareAuras()
	for _, player in Players:GetPlayers() do
		local profile = Profiles.get(player)
		if profile then
			local total = 0
			for _, member in Groups.of(player).members do
				local other = member ~= player and Arenas.of(member) == Arenas.of(player) and Profiles.get(member)
				total += if other then Formulas.aura(other.data) else 0
			end
			if math.abs(total - profile.data.aura) > 1e-6 then
				profile.data.aura = total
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

-- Artifacts go straight to their owner. A repeat turns into dust.
local function giveArtifact(player, profile, zone)
	local slot = GameConfig.ArtifactSlots[random:NextInteger(1, #GameConfig.ArtifactSlots)]
	local rarity = Formulas.getGear(Formulas.pick("gear", Formulas.tierFor(zone), random:NextNumber() * 100)).Rarity
	local id = "Artifact_" .. slot.Name .. "_" .. rarity
	local mine = profile.data.artifacts
	local dust = mine.owned[id] and GameConfig.Dust.Recycle[rarity] * GameConfig.ArtifactDrops.RepeatDust
	if dust then
		profile.data.dust += dust
	else
		mine.owned[id] = true
		mine.worn[slot.Name] = mine.worn[slot.Name] or id -- the first one goes on by itself
	end
	profile.revision += 1
	newsRemote:FireClient(player, "artifact", id, dust)
end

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
			addXp(profile, math.floor(Formulas.mobXp(mob.level) * (if boss then boss.Xp else 1) * Formulas.perk(profile.data, "wisdom") * (1 + Formulas.artifactBonus(profile.data, "Wisdom")) * share + 0.5))
			local cash = math.floor(Formulas.mobCash(mob.level) * (if boss then boss.Cash else 1) * Formulas.perk(profile.data, "fortune") * (1 + Formulas.artifactBonus(profile.data, "Fortune")) * share + 0.5)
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
			if random:NextNumber() < (if boss then GameConfig.ArtifactDrops.BossChance else GameConfig.ArtifactDrops.Chance) * share then
				giveArtifact(player, profile, mob.zone)
			end
			sync(player)
		end
	end
end

-- A boss that was beaten earlier has come back.
Mobs.onBoss = function(mob)
	Arenas.tell(mob.arena, newsRemote, "boss", Formulas.zone(mob.zone).Name)
end

Drops.onCollected = sync
Drops.onGear = function(player, gear)
	newsRemote:FireClient(player, "found", gear)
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

-- Swift feet from the rebirth shop.
local function updateSpeed(player, profile)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = 16 * (1 + Formulas.perk(profile.data, "swift"))
	end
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
Purchases.start(syncAll)
Profiles.start()

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end
Players.PlayerRemoving:Connect(function(player)
	budgets[player] = nil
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
				award(player, profile)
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
