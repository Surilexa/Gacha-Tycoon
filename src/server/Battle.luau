-- Runs every fight. Each companion picks its own enemy and swings at its own pace. The attack is announced when the
-- swing starts and its damage lands when the drawn weapon or shot does, so what players see is what happens, and an
-- attack that has started always plays to its end.
local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Formulas = require(Shared.Formulas)
local Arenas = require(script.Parent.Arenas)
local Groups = require(script.Parent.Groups)
local Mobs = require(script.Parent.Mobs)

local Battle = {}
local fighters = {} -- [player] = { focus = the mob they clicked, members = { [companion id] = member }, buffs, lastUltimate }
local landing = {} -- damage on its way: { at = when it lands, run = what then happens }
local random = Random.new()
local remotes

Battle.onUltimate = nil -- set by Main: function(player), when an ultimate starts

local dealt = {} -- [player] = { at, heroes = { [companion id] = recent damage } }

local function fighterOf(player)
	local fighter = fighters[player]
	if not fighter then
		fighter = { members = {}, buffs = {}, lastUltimate = -math.huge }
		fighters[player] = fighter
	end
	return fighter
end

-- ready is when the next swing may start, charges is the progress towards each timed ability, busy is when the one in use
-- ends, and ultimateAt is when the ultimate is ready.
local function memberOf(fighter, id, now)
	local member = fighter.members[id]
	if not member then
		member = { ready = 0, charges = {}, busy = 0, ultimateAt = now + GameConfig.Ultimate.FirstWait }
		fighter.members[id] = member
	end
	return member
end

-- Damage ------------------------------------------------------------------------------------------------

-- Buffs last a while: { [who used it] = { finish, power, own = the companion that gets more, self } }.
local function boost(fighter, id, now)
	local total = 1
	for key, buff in fighter.buffs do
		if now >= buff.finish then
			fighter.buffs[key] = nil
		else
			total += if buff.own == id then buff.self else buff.power
		end
	end
	return total
end

local function statsOf(player, data, id, now)
	local stats = Formulas.companionStats(id, Formulas.owned(data, id), data)
	local more = boost(fighterOf(player), id, now)
	stats.attack *= more
	stats.dps *= more
	return stats
end

local function rollDamage(stats, power)
	local crit = random:NextNumber() < stats.crit
	return stats.attack * power * (if crit then 1 + GameConfig.BaseStats.CritDamage else 1), crit
end

-- Older damage counts for less and less, so the charts show about the last GameConfig.DamageMemory seconds.
local function recentDamage(player)
	local entry, now = dealt[player], os.clock()
	if not entry then
		entry = { at = now, heroes = {} }
		dealt[player] = entry
	end
	local kept = math.exp((entry.at - now) / GameConfig.DamageMemory)
	entry.at = now
	for id, amount in entry.heroes do
		entry.heroes[id] = amount * kept
	end
	return entry.heroes
end

-- For the charts: what each of the player's heroes did lately as a share of the whole team, and the total.
function Battle.damageOf(player, data)
	local heroes, total, shares = recentDamage(player), 0, {}
	for id, amount in heroes do
		if table.find(data.equipped, id) then
			total += amount
		else
			heroes[id] = nil -- it left the team
		end
	end
	for id, amount in heroes do
		shares[id] = if total > 0 then amount / total else 0
	end
	return shares, total
end

-- Adds one hit by a companion to what will be shown to this player. skill marks an ability, and splash marks damage that
-- spread from another enemy.
local function hurt(report, player, id, mob, damage, crit, skill, splash)
	if not Mobs.isAlive(mob) then
		return
	end
	local heroes = recentDamage(player)
	heroes[id] = (heroes[id] or 0) + math.min(damage, mob.health)
	local entry = report[mob]
	if not entry then
		entry = { mob.body.Position, mob.width, {}, false }
		report[mob] = entry
	end
	table.insert(entry[3], { damage, crit, skill and id, splash })
	Mobs.hurt(mob, player, damage)
	entry[4] = mob.health <= 0
end

local function send(player, report)
	local list = {}
	for _, entry in report do
		table.insert(list, entry)
	end
	if #list > 0 then
		remotes.Hits:FireClient(player, list)
	end
end

local function later(at, run)
	table.insert(landing, { at = at, run = run })
end

-- Choosing ----------------------------------------------------------------------------------------------

-- Enemies near the player that will not already be dead from attacks on their way.
local function openTargets(arena, position)
	local list = {}
	for _, mob in arena.mobs do
		if not mob.boss and mob.health > mob.pending then
			local distance = (mob.body.Position - position).Magnitude
			if distance <= GameConfig.Combat.AutoRange then
				table.insert(list, { mob = mob, distance = distance })
			end
		end
	end
	return list
end

local function choose(fighter, member, stats, targets)
	for _, target in targets do
		if target.mob == member.target then
			return member.target -- finish what it started
		end
	end
	local best, lowest = nil, math.huge
	for _, target in targets do
		local crowd = 0
		for _, other in fighter.members do
			if other ~= member and other.active and other.target == target.mob then
				crowd += 1
			end
		end
		-- Strong companions spread out. Weak ones gang up.
		local alone = stats.dps * GameConfig.Combat.SoloKillTime >= target.mob.health
		local score = target.distance + crowd * (if alone then 1000 else -1000)
		if score < lowest then
			best, lowest = target.mob, score
		end
	end
	return best
end

-- Attacking ---------------------------------------------------------------------------------------------

-- One strike of an ability on several enemies, landing after wait seconds. Enemies that are gone by then are left out.
local function strike(player, id, mobs, stats, power, wait, now)
	local hits = {}
	for _, mob in mobs do
		local damage, crit = rollDamage(stats, power)
		mob.pending += damage -- so nobody wastes a swing on an enemy that is about to go
		table.insert(hits, { mob = mob, damage = damage, crit = crit })
	end
	later(now + wait, function()
		local report = {}
		for _, hit in hits do
			hit.mob.pending -= hit.damage
			hurt(report, player, id, hit.mob, hit.damage, hit.crit, true)
		end
		send(player, report)
	end)
end

local function spotsOf(mobs)
	local spots = {}
	for index, mob in mobs do
		spots[index] = { at = mob.body.Position, width = mob.width }
	end
	return spots
end

local function standing(mobs)
	local left = {}
	for _, mob in mobs do
		if Mobs.isAlive(mob) then
			table.insert(left, mob)
		end
	end
	return left
end

-- The target and the enemies around it that an ability reaches.
local function reach(ability, mob)
	local mobs = { mob }
	for _, other in Formulas.reached(ability, mob.body.Position, Mobs.around(mob, GameConfig.Combat.AbilityRange)) do
		table.insert(mobs, other.mob)
	end
	return mobs
end

-- How each kind of timed ability plays out. use holds player, data, id, index, ability, stats, mob, member and now.
local USES = {}

function USES.Cast(use)
	local ability, arena = use.ability, use.mob.arena
	local function wave(mobs, number)
		Arenas.tell(arena, remotes.Cast, use.player, use.id, spotsOf(mobs), use.index, number)
		strike(use.player, use.id, mobs, use.stats, ability.Power, GameConfig.CastImpact, os.clock())
		if number < (ability.Waves or 1) then
			later(os.clock() + ability.Gap, function()
				local left = standing(mobs)
				if #left > 0 and arena.open then
					wave(left, number + 1)
				end
			end)
		end
	end
	wave(reach(ability, use.mob), 1)
end

-- Goes round the enemies one at a time. Later strikes skip whoever has fallen.
function USES.Flicker(use)
	local ability, arena = use.ability, use.mob.arena
	local mobs = reach(ability, use.mob)
	Arenas.tell(arena, remotes.Cast, use.player, use.id, spotsOf(mobs), use.index, 1)
	use.member.busy = use.now + ability.Strikes * ability.Gap
	use.member.ready = math.max(use.member.ready, use.member.busy)
	for number = 1, ability.Strikes do
		later(use.now + (number - 0.5) * ability.Gap, function()
			local left = standing(mobs)
			if #left > 0 then
				strike(use.player, use.id, { left[(number - 1) % #left + 1] }, use.stats, ability.Power, 0, os.clock())
			end
		end)
	end
end

-- Hits everything around the companion: a fighter stands beside its target, and a shooter beside its player.
function USES.Storm(use)
	local ability, arena, member, player = use.ability, use.mob.arena, use.member, use.player
	Arenas.tell(arena, remotes.Cast, player, use.id, spotsOf({ use.mob }), use.index, 1)
	member.busy = use.now + ability.Duration
	local center = use.mob.body.Position
	for number = 1, math.floor(ability.Duration / ability.Tick + 0.5) do
		later(use.now + number * ability.Tick, function()
			if not arena.open or Arenas.of(player) ~= arena or not member.active then
				return
			end
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if Formulas.getCompanion(use.id).Class == "Ranged" then
				center = if root then root.Position else center
			elseif member.target and Mobs.isAlive(member.target) then
				center = member.target.body.Position
			end
			local near = {}
			for _, mob in arena.mobs do
				if Mobs.isAlive(mob) and (not mob.boss or mob == member.target) then
					table.insert(near, { mob = mob, at = mob.body.Position })
				end
			end
			local mobs = {}
			for _, other in Formulas.reached({ Kind = "Splash", Targets = ability.Targets + 1, Radius = ability.Radius }, center, near) do
				table.insert(mobs, other.mob)
			end
			if #mobs > 0 then
				strike(player, use.id, mobs, use.stats, ability.Power, 0, os.clock())
			end
		end)
	end
end

-- Reaches every hero of everyone in the group who is in the same zone.
function USES.Buff(use)
	local ability, arena = use.ability, use.mob.arena
	local reached = {}
	for _, member in Groups.of(use.player).members do
		if Arenas.of(member) == arena then
			local mine = member == use.player
			fighterOf(member).buffs[use.player.UserId .. ":" .. use.id] = {
				finish = use.now + ability.Duration, power = ability.Power, own = if mine then use.id else nil, self = ability.Self,
			}
			table.insert(reached, member)
		end
	end
	Arenas.tell(arena, remotes.Cast, use.player, use.id, spotsOf({ use.mob }), use.index, 1, reached)
end

local function attack(player, data, id, owned, member, stats, mob, now)
	local companion = Formulas.getCompanion(id)
	local period = 1 / stats.speed
	-- A melee companion has to leap first. The swing is a little quicker then, so it costs no damage.
	local travel = if companion.Class == "Melee" and member.target ~= mob then GameConfig.Combat.Travel * math.min(period, 1) else 0
	member.target = mob
	-- Counting on from the last swing keeps the pace exact, whatever the length of a tick.
	member.ready = (if now - member.ready < 0.3 then member.ready else now) + period
	local damage, crit = rollDamage(stats, 1)
	local echo = Formulas.learned(id, "Echo", owned.level)
	local expected = damage * (1 + (if echo then echo.Power else 0))
	mob.pending += expected
	Arenas.tell(mob.arena, remotes.Attack, player, id, mob.id, mob.body.Position, mob.width, travel, period)
	later(now + travel + (period - travel) * Formulas.impact(companion), function()
		mob.pending -= expected
		local report, at = {}, Mobs.position(mob)
		local spread = Formulas.ability(id, 1, owned.level)
		local reached = if spread and mob.arena.open then Formulas.reached(spread, at, Mobs.around(mob, GameConfig.Combat.AbilityRange)) else {}
		hurt(report, player, id, mob, damage, crit, false)
		if echo then
			hurt(report, player, id, mob, damage * echo.Power, false, true)
		end
		for _, other in reached do
			hurt(report, player, id, other.mob, damage * spread.Power, false, true, true)
		end
		send(player, report)
	end)

	-- Every attack fills the timed abilities a little. One is used at a time, the last learned first.
	local ready
	for index, ability in Formulas.timed(id, owned.level) do
		member.charges[index] = math.min((member.charges[index] or 0) + Formulas.chargePerAttack(id, index, owned.level, stats.speed), 1)
		if member.charges[index] >= 0.9999 and (not ready or GameConfig.AbilityLevels[index] > GameConfig.AbilityLevels[ready]) then
			ready = index
		end
	end
	if ready and now >= member.busy then
		member.charges[ready] = 0
		local ability = Formulas.abilities(id)[ready]
		USES[ability.Kind]({ player = player, data = data, id = id, index = ready, ability = ability, stats = stats, mob = mob, member = member, now = now })
	end
end

-- Ultimates ---------------------------------------------------------------------------------------------

local function ultimate(player, data, fighter, id, arena, now)
	local member = fighter.members[id]
	local ability = Formulas.ability(id, 3, Formulas.owned(data, id).level)
	local stats = statsOf(player, data, id, now)
	local mobs = {}
	for _, mob in arena.mobs do
		if Mobs.isAlive(mob) and (not mob.boss or mob == fighter.focus) then
			table.insert(mobs, mob)
		end
	end
	member.ultimateAt = now + Formulas.every(id, 3, Formulas.owned(data, id).level)
	member.ready = math.max(member.ready, now + ability.Length)
	fighter.lastUltimate = now
	Arenas.tell(arena, remotes.Ultimate, player, id, arena.center, spotsOf(mobs))
	strike(player, id, mobs, stats, ability.Power, ability.Impact, now)
	-- Some ultimates keep coming down on whatever is still standing.
	for number = 1, ability.Waves or 0 do
		later(now + ability.Impact + number * ability.Gap, function()
			local left = standing(mobs)
			if #left > 0 and arena.open then
				Arenas.tell(arena, remotes.Cast, player, id, spotsOf(left), 3, number + 1)
				strike(player, id, left, stats, ability.WavePower, GameConfig.CastImpact, os.clock())
			end
		end)
	end
	Battle.onUltimate(player)
end

-- Uses one ready ultimate by itself: the one that has waited longest, a while after the one before.
local function autoUltimate(player, data, fighter, arena, targets, now)
	local rules = GameConfig.Ultimate
	if now - fighter.lastUltimate < rules.Gap or (#targets < rules.MinTargets and not fighter.focus) then
		return
	end
	local best
	for _, id in data.equipped do
		local member = memberOf(fighter, id, now)
		if Formulas.ability(id, 3, Formulas.owned(data, id).level) and now >= member.ultimateAt then
			if not best or member.ultimateAt < fighter.members[best].ultimateAt then
				best = id
			end
		end
	end
	if best then
		ultimate(player, data, fighter, best, arena, now)
	end
end

-- The player pressed the button for one. Returns whether it worked, and why not.
function Battle.useUltimate(player, data, id)
	local arena, fighter, now = Arenas.of(player), fighterOf(player), os.clock()
	if type(id) ~= "string" or not table.find(data.equipped, id) or not Formulas.ability(id, 3, Formulas.owned(data, id).level) then
		return false, "That companion has no ultimate yet."
	end
	if now < memberOf(fighter, id, now).ultimateAt then
		return false, "That ultimate is still charging."
	end
	if now - fighter.lastUltimate < GameConfig.Ultimate.ManualGap then
		return false, "One at a time."
	end
	if not arena or not next(arena.mobs) then
		return false, "There is nothing to fight here."
	end
	ultimate(player, data, fighter, id, arena, now)
	return true
end

-- Seconds until each ultimate is ready, for the buttons on screen.
function Battle.ultimateWaits(player, data)
	local fighter, now, waits = fighterOf(player), os.clock(), {}
	for _, id in data.equipped do
		waits[id] = math.max(0, memberOf(fighter, id, now).ultimateAt - now)
	end
	return waits
end

-- Every tick --------------------------------------------------------------------------------------------

-- The player clicked a monster: the whole team goes for it.
function Battle.focus(player, mob)
	if mob.arena == Arenas.of(player) then
		fighterOf(player).focus = mob
	end
end

-- root is the player's body, or nil while they are dead or loading.
function Battle.think(player, data, root)
	local fighter, arena, now = fighterOf(player), Arenas.of(player), os.clock()
	local focus = fighter.focus
	if focus and (not root or focus.arena ~= arena or not Mobs.isAlive(focus) or (focus.body.Position - root.Position).Magnitude > GameConfig.Combat.TargetRange) then
		focus = nil
		fighter.focus = nil
	end
	if not root or not arena or #data.equipped == 0 then
		player:SetAttribute("Target", nil)
		return
	end
	for id, member in fighter.members do
		member.active = table.find(data.equipped, id) ~= nil
	end
	local targets = openTargets(arena, root.Position)
	if data.settings.autoUltimate then
		autoUltimate(player, data, fighter, arena, targets, now)
	end
	for _, id in data.equipped do
		local member = memberOf(fighter, id, now)
		member.active = true
		if now >= member.ready then
			local owned = Formulas.owned(data, id)
			local stats = statsOf(player, data, id, now)
			local mob = focus
			if not mob then
				targets = openTargets(arena, root.Position) -- the attacks just started count too
				mob = choose(fighter, member, stats, targets)
			end
			if mob then
				attack(player, data, id, owned, member, stats, mob, now)
			else
				member.target = nil
			end
		end
	end
	-- What the boss bar and the ability gauges follow.
	local shown = focus
	for _, id in data.equipped do
		local target = fighter.members[id].target
		shown = shown or (target and Mobs.isAlive(target) and target)
	end
	player:SetAttribute("Target", shown and shown.id or nil)
end

-- Lands the damage whose moment has come.
function Battle.land()
	local now = os.clock()
	local index = 1
	while index <= #landing do
		local blow = landing[index]
		if blow.at <= now then
			table.remove(landing, index)
			blow.run()
		else
			index += 1
		end
	end
end

function Battle.forget(player)
	fighters[player] = nil
	dealt[player] = nil
end

function Battle.start(allRemotes)
	remotes = allRemotes
end

return Battle
