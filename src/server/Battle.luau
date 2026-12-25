-- Runs every fight. Each companion picks its own enemy and swings at its own pace. The attack is announced when the
-- swing starts and its damage lands when the drawn weapon or shot does, so what players see is what happens, and an
-- attack that has started always plays to its end.
local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Formulas = require(Shared.Formulas)
local Arenas = require(script.Parent.Arenas)
local Clock = require(script.Parent.Clock)
local Groups = require(script.Parent.Groups)
local Mobs = require(script.Parent.Mobs)

local Battle = {}
local fighters = {} -- [player] = { focus = the mob they clicked, members = { [companion id] = member }, buffs, lastUltimate,
-- walked = studs since they joined, last = where they were, quiet = true while the team holds back }
local landing = {} -- damage on its way: { arena, at = when it lands, run = what then happens }
local random = Random.new()
local remotes

Battle.endless = {} -- [player] = true for a tester whose ultimates need no waiting
Battle.onUltimate = nil -- set by Main: function(player), when an ultimate starts

-- Every time in here is that of the arena (see Clock), not real time, so that a fight can run slower.
local function timeOf(mob)
	return Clock.now(mob.arena.clock)
end

local dealt = {} -- [player] = { at, time = the seconds it covers, heroes = { [companion id] = { own = recent damage, support = what it added to others } } }
local blessed = {} -- [player] = the blessings from the rest of the group: a list of { player, id, power }

local function fighterOf(player)
	local fighter = fighters[player]
	if not fighter then
		fighter = { members = {}, buffs = {}, lastUltimate = -math.huge, walked = 0 }
		fighters[player] = fighter
	end
	return fighter
end

-- ready is when the next swing may start, charges is the progress towards each timed ability, busy is when the one in use
-- ends, gauge is how full its gauge is, and ultimateAt is when the ultimate is ready. order is the Order it was given, if any,
-- and dupes is how many extra copies the player has.
local function memberOf(fighter, id, now)
	local member = fighter.members[id]
	if not member then
		member = { ready = 0, charges = {}, busy = 0, gauge = 0, ultimateAt = now + GameConfig.Ultimate.FirstWait }
		fighter.members[id] = member
	end
	return member
end

-- A companion's trait with what its stars change about it, and its number.
local function traitOf(player, id, kind)
	local member = fighterOf(player).members[id]
	return Formulas.trait(id, kind, member and member.dupes)
end

-- Damage ------------------------------------------------------------------------------------------------

-- Buffs last a while: { [who used it] = { finish, power, own = the companion that gets more, self, haste, tempo,
-- critDamage, player, id } }.
-- Returns what they multiply damage by, who gives how much of that, and the strongest haste and combat speed, which do not
-- add up, as { share, player, id }.
local function boost(fighter, id, now)
	local total, givers = 1, {}
	local haste, tempo = { share = 0 }, { share = 0 }
	for key, buff in fighter.buffs do
		if now >= buff.finish then
			fighter.buffs[key] = nil
		else
			if buff.own == id then
				total += buff.self
			else
				total += buff.power
				table.insert(givers, buff)
			end
			if (buff.haste or 0) > haste.share then
				haste = { share = buff.haste, player = buff.player, id = buff.id }
			end
			if (buff.tempo or 0) > tempo.share then
				tempo = { share = buff.tempo, player = buff.player, id = buff.id }
			end
		end
	end
	return total, givers, haste, tempo
end

-- The gifts of a hit once later ones come on top: those take their share first, and the others split what is left.
local function withGifts(gifts, later)
	if not later or #later == 0 then
		return gifts
	end
	local list, left = table.clone(later), 1
	for _, gift in later do
		left -= gift.share
	end
	for _, gift in gifts do
		table.insert(list, { player = gift.player, id = gift.id, share = gift.share * left })
	end
	return list
end

-- Who else made this companion's damage bigger, and which share of it is theirs: a list of { player, id, share }.
-- The team's bonuses multiply its own damage, bonds multiply that and buffs the result, so each gets the part it added.
local function giftsTo(player, data, id, more, givers, bonds, bonders)
	local gifts = {}
	local team, total = Formulas.teamGifts(data)
	local bond = 1 + bonds.Attack
	for _, giver in bonders do
		if giver.stat == "Attack" and giver.id ~= id then
			table.insert(gifts, { player = player, id = giver.id, share = giver.share / bond })
		end
	end
	more *= bond
	local before = (1 + total + data.aura) * more
	for giver, power in team do
		if giver ~= id then
			table.insert(gifts, { player = player, id = giver, share = power / before })
		end
	end
	for _, blessing in blessed[player] or {} do
		table.insert(gifts, { player = blessing.player, id = blessing.id, share = blessing.power / before })
	end
	for _, buff in givers do
		table.insert(gifts, { player = buff.player, id = buff.id, share = buff.power / more })
	end
	return gifts
end

local function statsOf(player, data, id, now)
	local stats = Formulas.companionStats(id, Formulas.owned(data, id), data)
	local more, givers, haste, tempo = boost(fighterOf(player), id, now)
	local bonds, bonders = Formulas.bonds(data)
	stats.attack *= more
	stats.dps *= more
	stats.gifts = giftsTo(player, data, id, more, givers, bonds, bonders)
	-- Crit damage from buffs works like that from a bond. Those from several heroes add up.
	stats.bonds, stats.bonders = table.clone(bonds), table.clone(bonders)
	for _, buff in fighterOf(player).buffs do
		if buff.critDamage then
			stats.critDamage += buff.critDamage
			stats.bonds.CritDamage += buff.critDamage
			table.insert(stats.bonders, { player = buff.player, id = buff.id, stat = "CritDamage", share = buff.critDamage })
		end
	end
	stats.speed *= (1 + haste.share) * (1 + tempo.share)
	stats.hurry = stats.tempo + tempo.share -- how much faster lasting abilities charge right now
	-- Attacks that only happened because somebody else made this one faster are that hero's gift. Abilities are no faster.
	local faster, extra = { haste, tempo }, 0
	for _, giver in bonders do
		if giver.stat == "Speed" then
			table.insert(faster, { share = giver.share, player = player, id = giver.id })
		end
	end
	for _, giver in faster do
		extra += giver.share
	end
	local slower = 1 / ((1 + haste.share) * (1 + tempo.share) * (1 + bonds.Speed)) -- the speed without any of them
	local hurried = {}
	for _, giver in faster do
		if giver.share > 0 and (giver.player ~= player or giver.id ~= id) then
			table.insert(hurried, { player = giver.player, id = giver.id, share = (1 - slower) * giver.share / extra })
		end
	end
	stats.attackGifts = withGifts(stats.gifts, hurried)
	return stats
end

-- The crit a companion's Mark helps with: the strongest on this enemy that is about that stat, or nil.
local function markOn(mob, stat)
	local best
	for _, mark in mob and mob.critMarks or {} do
		if mark.stat == stat and timeOf(mob) < mark.finish and (not best or mark.share > best.share) then
			best = mark
		end
	end
	return best
end

-- Rolls one hit of a companion on an enemy. Returns the damage, whether it is a crit, and what others get of it because they
-- made it a crit or a harder one: gifts for withGifts, or nil.
local function rollDamage(player, id, stats, power, mob)
	local sure, hard = markOn(mob, "Crit"), markOn(mob, "CritDamage")
	local roll = random:NextNumber()
	if roll >= stats.crit + (if sure then sure.share else 0) then
		return stats.attack * power, false
	end
	local extra = stats.critDamage + (if hard then hard.share else 0)
	local gifts = {}
	if roll >= stats.crit then
		table.insert(gifts, { player = sure.player, id = sure.id, share = extra / (1 + extra) })
	else
		if hard then
			table.insert(gifts, { player = hard.player, id = hard.id, share = hard.share / (1 + extra) })
		end
		for _, giver in stats.bonders do
			if giver.stat == "CritDamage" then
				table.insert(gifts, { player = giver.player or player, id = giver.id, share = giver.share / (1 + extra) })
			elseif giver.stat == "Crit" and roll >= stats.ownCrit then
				-- Only the part that is not somebody's extra crit damage already.
				table.insert(gifts, { player = player, id = giver.id, share = (stats.critDamage - stats.bonds.CritDamage) / (1 + extra) * giver.share / stats.bonds.Crit })
			end
		end
	end
	for index = #gifts, 1, -1 do
		if gifts[index].player == player and gifts[index].id == id then
			table.remove(gifts, index) -- its own doing
		end
	end
	return stats.attack * power * (1 + extra), true, if #gifts > 0 then gifts else nil
end

-- Older damage counts for less and less, so the charts show about the last GameConfig.DamageMemory seconds.
local function recentDamage(player)
	local entry, now = dealt[player], Arenas.now(player)
	if not entry then
		entry = { at = now, time = 0, heroes = {} }
		dealt[player] = entry
	end
	local kept = math.exp((entry.at - now) / GameConfig.DamageMemory)
	entry.at = now
	entry.time = entry.time * kept + GameConfig.DamageMemory * (1 - kept) -- older seconds count for less as well
	for _, hero in entry.heroes do
		hero.own *= kept
		hero.support *= kept
	end
	return entry.heroes, math.max(entry.time, 1)
end

local function credit(player, id, kind, amount)
	local heroes = recentDamage(player)
	heroes[id] = heroes[id] or { own = 0, support = 0 }
	heroes[id][kind] += amount
end

-- For the charts: what each of the player's heroes did lately as a share of the whole team, { own, support }, and
-- the damage per second of them all. What a hero added to the damage of others counts as its support, and not for them.
function Battle.damageOf(player, data)
	local heroes, time = recentDamage(player)
	local total, shares = 0, {}
	for id, hero in heroes do
		if table.find(data.equipped, id) then
			total += hero.own + hero.support
		else
			heroes[id] = nil -- it left the team
		end
	end
	for id, hero in heroes do
		shares[id] = if total > 0 then { own = hero.own / total, support = hero.support / total } else { own = 0, support = 0 }
	end
	return shares, total / time
end

-- How much more damage a monster takes right now, and who made it so: a list of { player, id, share }.
local function exposedBy(mob)
	local total, list, now = 0, {}, timeOf(mob)
	for key, mark in mob.exposed or {} do
		if now >= mark.finish then
			mob.exposed[key] = nil
		else
			total += mark.power
			table.insert(list, { player = mark.player, id = mark.id, share = mark.power })
		end
	end
	local most = GameConfig.Wounds.MostExposed
	if total > most then
		for _, mark in list do
			mark.share *= most / total
		end
		total = most
	end
	return total, list
end

local function later(arena, at, run)
	table.insert(landing, { arena = arena, at = at, run = run })
end

local function spotsOf(mobs)
	local spots = {}
	for index, mob in mobs do
		spots[index] = { at = Mobs.position(mob), width = mob.width }
	end
	return spots
end

local function keyOf(player, id)
	return player.UserId .. ":" .. id
end

-- Shows what a trait does. Only calls its name out loud with aloud.
local function showTrait(player, id, kind, arena, mobs, aloud)
	local _, index = Formulas.trait(id, kind)
	Arenas.tell(arena, remotes.Cast, player, id, spotsOf(mobs), index, if aloud then 1 else 2)
end

local function setGauge(player, member, id, share)
	member.gauge = share
	local _, name = Formulas.gauge(id)
	player:SetAttribute(name, math.floor(share * 100 + 0.5) / 100) -- everyone sees how full it is
end

local webs = {} -- enemies tied together, by keyOf: { player, id, arena, tied = { [mob] = when it ends }, taken = { [mob] = damage }, next }
local hurt, strike, showMarks

-- An enemy fell to this player's team: everyone on it who gathers souls gets one,
-- and ultimates with the Reap star power come sooner.
local function harvest(player, mob)
	for id, member in fighters[player] and fighters[player].members or {} do
		local souls = traitOf(player, id, "Souls")
		if souls and member.active and member.gauge < 1 then
			setGauge(player, member, id, math.min(member.gauge + 1 / souls.Most, 1))
			showTrait(player, id, "Souls", mob.arena, { mob })
		end
		for _, power in if member.active then Formulas.starPowers(id, member.dupes, "Reap") else {} do
			member.ultimateAt -= power.Seconds
		end
	end
end

-- What other heroes left on an enemy, now that it was hit. Whatever they do in return is their own damage. wound also names those
-- extra hits, which set off nothing more.
local function react(report, player, id, mob, counted, crit, wound)
	if wound ~= "Thread" then
		for key in mob.ties or {} do
			local web = webs[key]
			if web and web.tied[mob] then
				web.taken[mob] = (web.taken[mob] or 0) + counted
			end
		end
	end
	if not Mobs.isAlive(mob) then
		harvest(player, mob)
		return
	end
	if wound then
		return
	end
	local own, now = keyOf(player, id), timeOf(mob)
	for key, stars in mob.stars or {} do
		if not Mobs.isAlive(mob) then
			return
		elseif now >= stars.finish or stars.count == 0 or not stars.player.Parent then
			mob.stars[key] = nil
		elseif key ~= own then
			stars.count -= 1
			showMarks(mob)
			hurt(report, stars.player, stars.id, mob, stars.damage, stars.gifts, false, true, true, "Star")
		end
	end
	for key, ice in if crit then mob.frozen or {} else {} do
		mob.frozen[key] = nil
		if now < ice.finish and ice.player.Parent and Mobs.isAlive(mob) then
			showTrait(ice.player, ice.id, "Shatter", mob.arena, { mob })
			hurt(report, ice.player, ice.id, mob, ice.damage, ice.gifts, false, true, false, "Shatter")
		end
	end
end

-- Adds one hit by a companion to what will be shown to this player. skill marks an ability, splash marks damage that
-- spread from another enemy, and wound is the kind of wound it came from. gifts is described at giftsTo.
function hurt(report, player, id, mob, damage, gifts, crit, skill, splash, wound)
	if not Mobs.isAlive(mob) then
		return
	end
	-- An exposed enemy takes more. That part belongs to whoever exposed it.
	local more, exposers = exposedBy(mob)
	damage *= 1 + more
	local cull = traitOf(player, id, "Cull")
	if cull and not mob.boss and damage < mob.health and mob.health - damage < mob.maxHealth * cull.Below then
		damage = mob.health
		showTrait(player, id, "Cull", mob.arena, { mob })
	end
	local counted = math.min(damage, mob.health)
	local own = counted
	for _, exposer in exposers do
		if exposer.player.Parent and (exposer.player ~= player or exposer.id ~= id) then
			local part = counted * exposer.share / (1 + more)
			own -= part
			credit(exposer.player, exposer.id, "support", part)
		end
	end
	for _, gift in gifts do
		if gift.player.Parent then
			local part = counted / (1 + more) * gift.share
			own -= part
			credit(gift.player, gift.id, "support", part)
		end
	end
	credit(player, id, "own", own)
	local entry = report[mob]
	if not entry then
		entry = { mob.body.Position, mob.width, {}, false }
		report[mob] = entry
	end
	table.insert(entry[3], { damage, crit, skill and id, splash, wound })
	Mobs.hurt(mob, player, damage)
	entry[4] = mob.health <= 0
	react(report, player, id, mob, counted, crit, wound)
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

-- Stars -------------------------------------------------------------------------------------------------

local wounded = {} -- a list of { mob, player, id, kind, each = damage a second, gifts, next, left = how many more times }

-- Holds a monster on its spot and shows by which keyword.
local function stun(mob, keyword, seconds, place, near)
	if place then
		Mobs.pull(mob, place, near, seconds)
	else
		Mobs.hold(mob, seconds)
	end
	mob.stun = { keyword = keyword, finish = timeOf(mob) + seconds }
	showMarks(mob)
end

-- An enemy that a companion holds in place takes more damage meanwhile, if the companion has something for that.
local function exposeHeld(player, id, level, mob, seconds)
	local power = Formulas.heldPower(id, level, fighterOf(player).members[id].dupes)
	if power > 0 then
		mob.exposed = mob.exposed or {}
		mob.exposed[keyOf(player, id) .. ":held"] = { finish = timeOf(mob) + seconds, power = power, player = player, id = id }
		showMarks(mob)
	end
end

-- The signs above a monster's health bar, which clients draw (see Debuffs): the names of the keywords, always in this order,
-- and for heat and stars how many. When one that runs out by itself is among them, this is called again at that moment.
function showMarks(mob)
	local marks, now, ends = {}, timeOf(mob), math.huge
	-- Adds a sign that is there until some moment.
	local function add(name, finish)
		if finish and now < finish and not table.find(marks, name) then
			table.insert(marks, name)
		end
		if finish and now < finish then
			ends = math.min(ends, finish)
		end
	end
	add(if mob.stun then mob.stun.keyword else nil, mob.stun and mob.stun.finish)
	add("Prey", mob.prey)
	local heat, stars = {}, 0
	for key, amount in mob.heat or {} do
		local word = Formulas.trait(key:match(":(.+)$"), "Heat").Keyword
		heat[word] = math.max(heat[word] or 0, amount)
	end
	for _, word in { "Heat", "Frostbloom" } do
		if heat[word] then
			table.insert(marks, word .. ":" .. heat[word])
		end
	end
	for _, name in { "Burn", "Bleed", "Frost", "Poison", "Shock" } do
		for _, wound in mob.wounds or {} do
			if wound.kind == name then
				table.insert(marks, GameConfig.Wounds.Kinds[name].Keyword)
				break
			end
		end
	end
	for key, mark in mob.exposed or {} do
		-- What comes with being hunted has its own sign.
		if not key:find(":hunt", 1, true) then
			local trait = if key:find(":held", 1, true) then nil else Formulas.trait(mark.id, "Mark")
			add(trait and trait.Keyword or "Exposed", mark.finish)
		end
	end
	for _, name in { "Crit", "CritDamage" } do
		local mark = markOn(mob, name)
		add(if name == "Crit" then "Marked" else "Brittle", mark and mark.finish)
	end
	if mob.ties and next(mob.ties) then
		table.insert(marks, "Threaded")
	end
	for _, left in mob.stars or {} do
		if now < left.finish and left.count > 0 then
			stars = math.max(stars, left.count)
			ends = math.min(ends, left.finish)
		end
	end
	if stars > 0 then
		table.insert(marks, "Constellation:" .. stars)
	end
	Mobs.mark(mob, table.concat(marks, ","))
	if ends < math.huge and (not mob.marksAt or mob.marksAt <= now or ends < mob.marksAt) then
		mob.marksAt = ends
		later(mob.arena, ends + 0.05, function()
			if mob.marksAt == ends then
				mob.marksAt = nil
				if Mobs.isAlive(mob) then
					showMarks(mob)
				end
			end
		end)
	end
end

-- What a companion with enough stars leaves behind on whoever its abilities hit.
local function afflict(player, id, mob, stats)
	local power, now = stats.power, timeOf(mob)
	if power.wound == 0 and power.expose == 0 and not power.mark and #power.debuffs == 0 or not Mobs.isAlive(mob) then
		return
	end
	local key = keyOf(player, id)
	if power.expose > 0 then
		mob.exposed = mob.exposed or {}
		mob.exposed[key] = { finish = now + GameConfig.Wounds.ExposeSeconds, power = power.expose, player = player, id = id }
	end
	if power.mark then
		mob.critMarks = mob.critMarks or {}
		mob.critMarks[key] = { finish = now + GameConfig.Wounds.ExposeSeconds, stat = power.mark.stat, share = power.mark.share, player = player, id = id }
	end
	for _, debuff in power.debuffs do
		mob.critMarks = mob.critMarks or {}
		mob.critMarks[key .. ":" .. debuff.Stat] = { finish = now + GameConfig.Wounds.ExposeSeconds, stat = debuff.Stat, share = debuff.Power, player = player, id = id }
	end
	if power.wound > 0 then
		mob.wounds = mob.wounds or {}
		local wound = mob.wounds[key]
		if not wound then
			wound = { mob = mob, key = key, player = player, id = id, kind = power.kind, each = 0, next = now + 1 }
			mob.wounds[key] = wound
			table.insert(wounded, wound)
		end
		wound.each = math.max(wound.each, stats.attack * power.wound / GameConfig.Wounds.Seconds)
		wound.gifts, wound.left = stats.gifts, GameConfig.Wounds.Seconds
		wound.hops, wound.jumped = 0, false
	end
	showMarks(mob)
end

-- A wound that Spreads: the nearest enemy without it gets the same, once for each wound.
local function jump(wound)
	local spread = traitOf(wound.player, wound.id, "Spread")
	if not spread or wound.jumped or wound.hops >= spread.Hops then
		return
	end
	local best, nearest = nil, spread.Radius
	for _, other in Mobs.around(wound.mob, spread.Radius) do
		local distance = (other.at - wound.mob.body.Position).Magnitude
		if distance <= nearest and not (other.mob.wounds and other.mob.wounds[wound.key]) then
			best, nearest = other.mob, distance
		end
	end
	if best then
		wound.jumped = true
		local copy = { mob = best, key = wound.key, player = wound.player, id = wound.id, kind = wound.kind, each = wound.each, gifts = wound.gifts, next = timeOf(best) + 1, left = GameConfig.Wounds.Seconds, hops = wound.hops + 1 }
		best.wounds = best.wounds or {}
		best.wounds[wound.key] = copy
		table.insert(wounded, copy)
		showTrait(wound.player, wound.id, "Spread", best.arena, { wound.mob, best })
		showMarks(best)
	end
end

-- Every wound hurts once a second. What one player's team does this way is shown together.
local function bleed()
	local reports = {}
	for index = #wounded, 1, -1 do
		local wound = wounded[index]
		local mob, player = wound.mob, wound.player
		if timeOf(mob) >= wound.next and Mobs.isAlive(mob) and player.Parent and Arenas.of(player) == mob.arena then
			wound.next += 1
			wound.left -= 1
			reports[player] = reports[player] or {}
			jump(wound) -- before it hurts, so that a dying enemy passes the fire on too
			hurt(reports[player], player, wound.id, mob, wound.each, wound.gifts, false, false, false, wound.kind)
		end
		if wound.left <= 0 or not Mobs.isAlive(mob) or not player.Parent or Arenas.of(player) ~= mob.arena then
			table.remove(wounded, index)
			mob.wounds[wound.key] = nil
			if Mobs.isAlive(mob) then
				showMarks(mob)
			end
		end
	end
	for player, report in reports do
		send(player, report)
	end
end

-- How much harder a companion with the stars for it hits an enemy that is nearly done.
local function finishing(stats, mob)
	local more = 1
	for _, execute in stats.power.executes do
		more += if mob.health < mob.maxHealth * execute.Below then execute.Power else 0
	end
	return more
end

-- Choosing ----------------------------------------------------------------------------------------------

-- Enemies near the player that will not already be dead from attacks on their way.
local function openTargets(arena, position, data)
	local list, range = {}, Formulas.upgrade(data, "range")
	for _, mob in arena.mobs do
		if not mob.boss and mob.health > mob.pending then
			local distance = (mob.body.Position - position).Magnitude
			if distance <= range then
				table.insert(list, { mob = mob, distance = distance })
			end
		end
	end
	return list
end

local function choose(fighter, member, stats, targets)
	local prey = fighter.prey
	for _, target in if prey and timeOf(prey.mob) < prey.finish then targets else {} do
		if target.mob == prey.mob then
			return prey.mob
		end
	end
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

-- The target and the enemies around it that an ability reaches.
local function reach(ability, mob)
	local mobs = { mob }
	for _, other in Formulas.reached(ability, mob.body.Position, Mobs.around(mob, GameConfig.Combat.AbilityRange)) do
		table.insert(mobs, other.mob)
	end
	return mobs
end

-- A companion with Heat hit an enemy. The one that gets too hot explodes, at most one of them each second.
local function warm(player, id, mob, stats)
	local heat = traitOf(player, id, "Heat")
	if not heat or not Mobs.isAlive(mob) then
		return
	end
	local key, member, now = keyOf(player, id), fighterOf(player).members[id], timeOf(mob)
	mob.heat = mob.heat or {}
	mob.heat[key] = math.min((mob.heat[key] or 0) + 1, heat.Full)
	if mob.heat[key] == heat.Full and member and now >= (member.nextHeat or 0) then
		mob.heat[key], member.nextHeat = nil, now + 1
		local mobs = reach(heat, mob)
		showTrait(player, id, "Heat", mob.arena, mobs, true)
		strike(player, id, mobs, stats, heat.Power, GameConfig.CastImpact, now, true)
	end
	showMarks(mob)
end

-- What the abilities of some companions leave on whoever they hit: heat, strings or stars.
local function leave(player, id, mob, stats)
	if not Mobs.isAlive(mob) then
		return
	end
	warm(player, id, mob, stats)
	local key, now = keyOf(player, id), timeOf(mob)
	local threads, stars = traitOf(player, id, "Threads"), traitOf(player, id, "Stars")
	if threads then
		local web = webs[key]
		if not web or web.arena ~= mob.arena then
			web = { player = player, id = id, arena = mob.arena, tied = {}, taken = {}, next = now + threads.Tick }
			webs[key] = web
		end
		web.tied[mob] = now + threads.Duration
		mob.ties = mob.ties or {}
		mob.ties[key] = true
	elseif stars then
		mob.stars = mob.stars or {}
		local before = mob.stars[key]
		mob.stars[key] = {
			player = player, id = id, count = math.min((if before then before.count else 0) + 1, stars.Most), finish = now + stars.Duration,
			damage = stats.attack * stars.Power * stats.power.ability, gifts = stats.gifts,
		}
	end
	if threads or stars then
		showMarks(mob)
	end
end

-- Passes on what the tied enemies suffered since the last time. Each gets its part of what happened to the others.
local function pullStrings()
	for key, web in webs do
		local now = Clock.now(web.arena.clock)
		local threads = traitOf(web.player, web.id, "Threads")
		if now >= web.next then
			web.next = now + threads.Tick
			local there = web.player.Parent and Arenas.of(web.player) == web.arena
			local standing, count, total = {}, 0, 0
			for mob, finish in web.tied do
				count += 1
				total += web.taken[mob] or 0
				if Mobs.isAlive(mob) and now < finish and there then
					table.insert(standing, mob)
				else
					web.tied[mob] = nil
					mob.ties[key] = nil
					if Mobs.isAlive(mob) then
						showMarks(mob)
					end
				end
			end
			local report, taken = {}, web.taken
			web.taken = {}
			if count > 1 and total > 0 and #standing > 0 then
				showTrait(web.player, web.id, "Threads", web.arena, standing)
				for _, mob in standing do
					local part = (total - (taken[mob] or 0)) * threads.Power / (count - 1)
					if part > 0 then
						hurt(report, web.player, web.id, mob, part, { { player = web.player, id = web.id, share = 1 } }, false, true, true, "Thread")
					end
				end
				send(web.player, report)
			end
			if not next(web.tied) then
				webs[key] = nil
			end
		end
	end
end

-- Enemies that a companion with Shatter froze for this long break at the next critical hit.
local function freeze(player, id, mobs, stats, seconds)
	local shatter = traitOf(player, id, "Shatter")
	for _, mob in if shatter then mobs else {} do
		mob.frozen = mob.frozen or {}
		-- A little longer, for the blow that ends it.
		mob.frozen[keyOf(player, id)] = { player = player, id = id, finish = timeOf(mob) + seconds + 0.3, damage = stats.attack * shatter.Power * stats.power.ability, gifts = stats.gifts }
	end
end

-- The stats for one big ability, with the souls that are waiting and, unless it is an ultimate, the Order that was given.
local function empowered(player, id, member, stats, isUltimate)
	local souls, order = traitOf(player, id, "Souls"), if isUltimate then nil else member.order
	if not order and (not souls or member.gauge == 0) then
		return stats
	end
	stats = table.clone(stats)
	stats.power = table.clone(stats.power)
	if souls then
		stats.power.ability *= 1 + math.floor(member.gauge * souls.Most + 0.5) * souls.Power
		setGauge(player, member, id, 0)
	end
	if order then
		stats.power.ability *= 1 + order.power
		stats.gifts = withGifts(stats.gifts, { { player = player, id = order.id, share = order.power / (1 + order.power) } })
		member.order = nil
	end
	return stats
end

-- One strike of an ability on several enemies, landing after wait seconds. Enemies that are gone by then are left out.
-- An echo leaves none of the things that leave is about.
function strike(player, id, mobs, stats, power, wait, now, echo)
	if #mobs == 0 then
		return
	end
	local hits = {}
	for _, mob in mobs do
		local damage, crit, helped = rollDamage(player, id, stats, power * stats.power.ability, mob)
		mob.pending += damage -- so nobody wastes a swing on an enemy that is about to go
		table.insert(hits, { mob = mob, damage = damage, crit = crit, gifts = withGifts(stats.gifts, helped) })
	end
	later(mobs[1].arena, now + wait, function()
		local report = {}
		for _, hit in hits do
			hit.mob.pending -= hit.damage
			hurt(report, player, id, hit.mob, hit.damage * finishing(stats, hit.mob), hit.gifts, hit.crit, true)
			afflict(player, id, hit.mob, stats)
			if not echo then
				leave(player, id, hit.mob, stats)
			end
		end
		send(player, report)
	end)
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

-- How each kind of timed ability plays out. use holds player, data, id, index, ability, stats, mob, member and now.
local USES = {}

function USES.Cast(use)
	local ability, arena = use.ability, use.mob.arena
	local function wave(mobs, number)
		Arenas.tell(arena, remotes.Cast, use.player, use.id, spotsOf(mobs), use.index, number)
		strike(use.player, use.id, mobs, use.stats, ability.Power, GameConfig.CastImpact, Clock.now(arena.clock))
		if number < (ability.Waves or 1) then
			later(arena, Clock.now(arena.clock) + ability.Gap, function()
				local left = standing(mobs)
				if #left > 0 and arena.open then
					wave(left, number + 1)
				end
			end)
		end
	end
	wave(reach(ability, use.mob), 1)
end

-- Cylinders close around the enemies and stay where they are, also when whoever was inside has fallen.
function USES.Prison(use)
	local ability, arena = use.ability, use.mob.arena
	local mobs, cells = reach(ability, use.mob), {}
	for _, mob in mobs do
		if not ability.Dome then
			table.insert(cells, { at = mob.body.Position, radius = mob.width / 2 + ability.Wide })
		elseif mob == use.mob then
			table.insert(cells, { at = mob.body.Position, radius = ability.Dome })
		end
		if ability.Pull then
			stun(mob, ability.Keyword or "Bound", ability.Duration, use.mob.body.Position, ability.Pull)
		else
			stun(mob, ability.Keyword or (if ability.Break then "Frozen" else "Bound"), ability.Duration)
		end
		exposeHeld(use.player, use.id, use.level, mob, ability.Duration)
	end
	Arenas.tell(arena, remotes.Cast, use.player, use.id, spotsOf(mobs), use.index, 1)
	strike(use.player, use.id, mobs, use.stats, ability.Power, GameConfig.CastImpact, use.now)
	later(arena, use.now + GameConfig.CastImpact, function()
		freeze(use.player, use.id, mobs, use.stats, ability.Duration - GameConfig.CastImpact)
	end)
	-- What happens to whoever is inside, after this many seconds.
	local function again(wait, power)
		later(arena, use.now + wait, function()
			if not arena.open then
				return
			end
			local inside = {}
			for _, mob in arena.mobs do
				if Mobs.isAlive(mob) and (not mob.boss or mob == use.mob) then
					for _, cell in cells do
						if ((mob.body.Position - cell.at) * Vector3.new(1, 0, 1)).Magnitude <= cell.radius then
							table.insert(inside, mob) -- once, however many cylinders it stands in
							break
						end
					end
				end
			end
			if #inside > 0 then
				strike(use.player, use.id, inside, use.stats, power, 0, Clock.now(arena.clock))
			end
		end)
	end
	for number = 1, if ability.Burn then math.floor(ability.Duration / ability.Tick + 0.5) else 0 do
		again(number * ability.Tick, ability.Burn)
	end
	if ability.Break then
		again(ability.Duration, ability.Break)
	end
end

-- Whoever a blinking companion goes to next. The enemy the player clicked comes before everyone else for as long as it
-- stands, and a new click counts from the next blink. Otherwise: of the enemies standing right now, the one it has struck the
-- fewest times, and the nearest to where it is. trip holds { struck = { [mob] = times }, at = where it is, home = where it started }.
local function nextStop(use, trip)
	local best, lowest
	local clicked = fighterOf(use.player).focus
	if clicked and clicked.arena == use.mob.arena and Mobs.isAlive(clicked) then
		best = clicked
	end
	for _, mob in if best then {} else use.mob.arena.mobs do
		local at = mob.body.Position
		local allowed = Mobs.isAlive(mob) and (not mob.boss or mob == use.mob or mob == use.member.target)
		if allowed and (use.ability.Anywhere or (at - trip.home).Magnitude <= use.ability.Radius) then
			-- One that is about to fall to other blows comes last.
			local score = (at - trip.at).Magnitude + (trip.struck[mob] or 0) * 1000 + (if mob.health <= mob.pending then 1e6 else 0)
			if not best or score < lowest then
				best, lowest = mob, score
			end
		end
	end
	if best then
		trip.struck[best], trip.at = (trip.struck[best] or 0) + 1, best.body.Position
	end
	return best
end

local function newTrip(use)
	local at = use.mob.body.Position
	return { struck = {}, at = at, home = at }
end

-- Whether a companion that has started something long is still there and allowed to fight.
local function goesOn(use, arena)
	return arena.open and Arenas.of(use.player) == arena and use.member.active and not fighterOf(use.player).quiet
end

-- Goes round the enemies one at a time, and on to new ones when they fall. It stays on an enemy the player clicked.
function USES.Flicker(use)
	local ability, arena = use.ability, use.mob.arena
	local trip, landed = newTrip(use), 0
	use.member.busy = use.now + ability.Strikes * ability.Gap
	use.member.ready = math.max(use.member.ready, use.member.busy)
	for number = 1, ability.Strikes do
		later(arena, use.now + (number - 0.5) * ability.Gap, function()
			local mob = goesOn(use, arena) and nextStop(use, trip)
			if mob then
				landed += 1
				Arenas.tell(arena, remotes.Cast, use.player, use.id, spotsOf({ mob }), use.index, landed)
				strike(use.player, use.id, { mob }, use.stats, ability.Power, 0, Clock.now(arena.clock))
			end
		end)
	end
end

-- Hits everything around the companion: a fighter stands beside its target, and a shooter beside its
-- player. With Anywhere it blinks to another enemy before every hit.
function USES.Storm(use)
	local ability, arena, member, player = use.ability, use.mob.arena, use.member, use.player
	Arenas.tell(arena, remotes.Cast, player, use.id, spotsOf({ use.mob }), use.index, 1)
	member.busy = use.now + ability.Duration
	local center, trip = use.mob.body.Position, newTrip(use)
	for number = 1, math.floor(ability.Duration / ability.Tick + 0.5) do
		later(arena, use.now + number * ability.Tick, function()
			if not goesOn(use, arena) then
				return
			end
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if ability.Anywhere then
				local stop = nextStop(use, trip)
				if not stop then
					return
				end
				center = trip.at
				Arenas.tell(arena, remotes.Cast, player, use.id, spotsOf({ stop }), use.index, number + 1)
			elseif Formulas.getCompanion(use.id).Class == "Ranged" then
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
				strike(player, use.id, mobs, use.stats, ability.Power, 0, Clock.now(arena.clock))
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
				haste = ability.Haste, critDamage = ability.CritDamage, player = use.player, id = use.id,
			}
			table.insert(reached, member)
		end
	end
	Arenas.tell(arena, remotes.Cast, use.player, use.id, spotsOf({ use.mob }), use.index, 1, reached)
end

-- A critical attack of a companion with Soldiers calls one. It strikes once, at the same enemy, or at the nearest when that one
-- has fallen by then.
local function callSoldier(player, id, stats, mob)
	local soldiers, arena, at = traitOf(player, id, "Soldiers"), mob.arena, mob.body.Position
	local function next()
		if Mobs.isAlive(mob) then
			return mob
		end
		local best, nearest = nil, GameConfig.Combat.AbilityRange
		for _, other in if arena.open then arena.mobs else {} do
			local distance = (other.body.Position - at).Magnitude
			if Mobs.isAlive(other) and not other.boss and distance <= nearest then
				best, nearest = other, distance
			end
		end
		return best
	end
	local first = next()
	if not first then
		return
	end
	Arenas.tell(arena, remotes.Cast, player, id, spotsOf({ first }), 7, 2) -- 2, so its name is not called out every time
	local expected = stats.attack * soldiers.Power * stats.power.ability
	first.pending += expected
	later(arena, Clock.now(arena.clock) + GameConfig.CastImpact, function()
		first.pending -= expected
		local target = if Mobs.isAlive(first) then first else next()
		if target then
			local report = {}
			hurt(report, player, id, target, expected * finishing(stats, target), stats.attackGifts, false, true)
			send(player, report)
		end
	end)
end

-- The full Gauge of a companion lets loose on whoever it is fighting and everyone around.
local function rage(player, id, stats, mob, now)
	local gauge = traitOf(player, id, "Gauge")
	local mobs = reach(gauge, mob)
	Arenas.tell(mob.arena, remotes.Cast, player, id, spotsOf(mobs), 7, 1)
	strike(player, id, mobs, stats, gauge.Power, GameConfig.CastImpact, now)
end

-- The whole team goes for this enemy for a while.
local function hunt(player, id, mob, now)
	local rules = traitOf(player, id, "Hunt")
	if rules and Mobs.isAlive(mob) then
		fighterOf(player).prey = { mob = mob, finish = now + rules.Duration }
		mob.prey = now + rules.Duration
		mob.exposed = mob.exposed or {}
		mob.exposed[keyOf(player, id) .. ":hunt"] = { finish = now + rules.Duration, power = rules.Power, player = player, id = id }
		showMarks(mob)
	end
end

-- The strongest of the others on the team gets an Order.
local function giveOrder(player, data, id, mob, now)
	local orders, index = traitOf(player, id, "Orders")
	if not orders then
		return
	end
	local best, most = nil, 0
	for _, other in data.equipped do
		local dps = if other ~= id then Formulas.companionDps(other, Formulas.owned(data, other), data) else 0
		if dps > most then
			best, most = other, dps
		end
	end
	if best then
		memberOf(fighterOf(player), best, now).order = { id = id, power = orders.Power }
		Arenas.tell(mob.arena, remotes.Cast, player, id, spotsOf({ mob }), index, 2, best)
	end
end

-- What the star powers of a companion do when it uses ability number index: Rally and Recharge.
local function followUp(player, data, id, index, arena, now)
	local dupes = Formulas.owned(data, id).dupes
	for number, power in Formulas.starPowers(id, dupes, "Rally") do
		for _, other in if power.Of == index then Groups.of(player).members else {} do
			if Arenas.of(other) == arena then
				fighterOf(other).buffs[player.UserId .. ":" .. id .. ":star" .. number] = {
					finish = now + power.Duration, power = power.Attack or 0, own = if other == player then id else nil, self = power.Attack or 0,
					haste = power.Haste, critDamage = power.CritDamage, player = player, id = id,
				}
			end
		end
	end
	for _, power in Formulas.starPowers(id, dupes, "Recharge") do
		for _, other in if power.Of == index then data.equipped else {} do
			if other == id or power.Team then
				local owned, member = Formulas.owned(data, other), memberOf(fighterOf(player), other, now)
				for number in Formulas.timed(other, owned.level, owned.dupes) do
					-- Never itself, or it would go on forever.
					if other ~= id or number ~= index then
						member.charges[number] = math.min((member.charges[number] or 0) + power.Share, 1)
					end
				end
			end
		end
	end
end

local function attack(player, data, id, owned, member, stats, mob, now)
	local companion = Formulas.getCompanion(id)
	local rhythm = traitOf(player, id, "Rhythm")
	if rhythm then
		setGauge(player, member, id, if member.target == mob then math.min(member.gauge + 1 / rhythm.Most, 1) else 0)
		stats.speed *= 1 + math.floor(member.gauge * rhythm.Most + 0.5) * rhythm.Power
	end
	local period = 1 / stats.speed
	-- A melee companion has to leap first. The swing is a little quicker then, so it costs no damage.
	local travel = if companion.Class == "Melee" and member.target ~= mob then GameConfig.Combat.Travel * math.min(period, 1) else 0
	member.target = mob
	-- Counting on from the last swing keeps the pace exact, whatever the length of a tick.
	member.ready = (if now - member.ready < 0.3 then member.ready else now) + period
	local soldiers = traitOf(player, id, "Soldiers")
	local damage, crit, helped = rollDamage(player, id, stats, if soldiers then soldiers.Basic else 1, mob)
	local gifts = withGifts(stats.attackGifts, helped)
	local echo, signature = Formulas.learned(id, "Echo", owned.level, owned.dupes), stats.power.signature
	-- Second strikes: from its summon, and from its stars.
	local second = (if echo then echo.Power * stats.power.ability else 0) + (if signature and signature.Kind == "Echo" then signature.Power else 0)
	local expected = damage * (1 + second)
	mob.pending += expected
	Arenas.tell(mob.arena, remotes.Attack, player, id, mob.id, mob.body.Position, mob.width, travel, period)
	later(mob.arena, now + travel + (period - travel) * Formulas.impact(companion), function()
		mob.pending -= expected
		local report, at = {}, Mobs.position(mob)
		local spread = Formulas.ability(id, 1, owned.level, owned.dupes)
		local reached = if spread and mob.arena.open then Formulas.reached(spread, at, Mobs.around(mob, GameConfig.Combat.AbilityRange)) else {}
		hurt(report, player, id, mob, damage * finishing(stats, mob), gifts, crit, false)
		if second > 0 then
			hurt(report, player, id, mob, damage * second * finishing(stats, mob), gifts, false, true)
		end
		for _, other in reached do
			hurt(report, player, id, other.mob, damage * spread.Power * stats.power.ability * finishing(stats, other.mob), gifts, false, true, true)
		end
		warm(player, id, mob, stats)
		if signature and signature.Kind == "Fester" then
			afflict(player, id, mob, stats)
			for _, other in reached do
				afflict(player, id, other.mob, stats)
			end
		end
		send(player, report)
		if crit and soldiers and mob.arena.open then
			callSoldier(player, id, stats, mob)
		end
	end)

	local gauge, gaugeIndex = traitOf(player, id, "Gauge")
	if gauge then
		if member.gauge >= 0.9999 then
			rage(player, id, stats, mob, now + travel)
			followUp(player, data, id, gaugeIndex, mob.arena, now)
			setGauge(player, member, id, 0)
		else
			setGauge(player, member, id, math.min(member.gauge + gauge.Fill, 1))
		end
	end

	-- Every attack fills the timed abilities a little. One is used at a time, the last learned first.
	local ready
	for index in Formulas.timed(id, owned.level, owned.dupes) do
		member.charges[index] = math.min((member.charges[index] or 0) + Formulas.chargePerAttack(id, index, owned.level, stats.speed, stats.cooldown, stats.hurry, owned.dupes), 1)
		if member.charges[index] >= 0.9999 and (not ready or (GameConfig.AbilityLevels[index] or 0) > (GameConfig.AbilityLevels[ready] or 0)) then
			ready = index
		end
	end
	if ready and now >= member.busy then
		member.charges[ready] = 0
		local ability = Formulas.tuned(id, ready, owned.dupes)
		local strong = if ability.Kind == "Buff" then stats else empowered(player, id, member, stats, false)
		local use = { player = player, data = data, id = id, level = owned.level, index = ready, ability = ability, stats = strong, mob = mob, member = member, now = now }
		USES[ability.Kind](use)
		if ready == 2 then
			hunt(player, id, mob, now)
			giveOrder(player, data, id, mob, now)
		end
		followUp(player, data, id, ready, mob.arena, now)
		local again = if ready == 2 and signature and signature.Kind == "Encore" then signature.Power else 0
		for _, power in Formulas.starPowers(id, owned.dupes, "Twice") do
			again += if power.Of == ready then power.Power else 0
		end
		if again > 0 then
			-- The same once more, on whoever it is fighting by then.
			local arena = mob.arena
			later(arena, now + math.max(ability.Duration or 0, (ability.Waves or ability.Strikes or 0) * (ability.Gap or 0)) + 1, function()
				local target = if Mobs.isAlive(mob) then mob else member.target
				if target and Mobs.isAlive(target) and goesOn(use, arena) then
					local second = table.clone(use)
					second.stats, second.mob, second.now = table.clone(strong), target, Clock.now(arena.clock)
					second.stats.attack *= again
					USES[ability.Kind](second)
				end
			end)
		end
	end
end

-- Ultimates ---------------------------------------------------------------------------------------------

local function ultimate(player, data, fighter, id, arena, now)
	local member, owned = fighter.members[id], Formulas.owned(data, id)
	member.dupes = owned.dupes
	local ability = Formulas.ability(id, 3, owned.level, owned.dupes)
	local stats = empowered(player, id, member, statsOf(player, data, id, now), true)
	local function everyone()
		local list = {}
		for _, mob in arena.mobs do
			if Mobs.isAlive(mob) and (not mob.boss or mob == fighter.focus) then
				table.insert(list, mob)
			end
		end
		return list
	end
	local mobs = everyone()
	member.ultimateAt = now + (if Battle.endless[player] then 0 else Formulas.every(id, 3, owned.level, stats.cooldown, stats.tempo, owned.dupes))
	member.ready = math.max(member.ready, now + ability.Length)
	fighter.lastUltimate = now
	Arenas.tell(arena, remotes.Ultimate, player, id, arena.center, spotsOf(mobs))
	strike(player, id, mobs, stats, ability.Power, ability.Impact, now)
	for number = 1, ability.Cuts or 0 do
		later(arena, now + ability.CutFrom + (number - 1) * ability.CutGap, function()
			strike(player, id, standing(mobs), stats, ability.CutPower, 0.05, Clock.now(arena.clock))
		end)
	end
	if ability.Freezes then
		for _, mob in mobs do
			stun(mob, "Frozen", ability.Impact)
			exposeHeld(player, id, owned.level, mob, ability.Impact + 0.1) -- the big blow counts too
		end
		freeze(player, id, mobs, stats, ability.Impact)
	end
	followUp(player, data, id, 3, arena, now)
	local signature = stats.power.signature
	if signature and signature.Kind == "Rally" then
		for _, other in Groups.of(player).members do
			if Arenas.of(other) == arena then
				fighterOf(other).buffs[player.UserId .. ":" .. id .. ":rally"] = {
					finish = now + signature.Duration, power = signature.Power, own = if other == player then id else nil, self = signature.Power, player = player, id = id,
				}
			end
		end
	end
	if traitOf(player, id, "Gauge") then
		setGauge(player, member, id, 1)
	end
	if ability.BuffTime then
		for _, other in Groups.of(player).members do
			if Arenas.of(other) == arena then
				local theirs = fighterOf(other)
				theirs.buffs[player.UserId .. ":" .. id .. ":gift"] = {
					finish = now + ability.BuffTime, power = ability.Might, own = if other == player then id else nil, self = ability.Might,
					haste = ability.Haste, tempo = ability.Tempo, player = player, id = id,
				}
				-- Combat speed hurries ultimates too: this many seconds over the whole time.
				for _, one in theirs.members do
					one.ultimateAt -= ability.Tempo * ability.BuffTime
				end
			end
		end
	end
	-- One small sun after another, at the enemy the player clicked. Without one, each goes to the enemy that has had the fewest.
	-- Everyone close to it is hit too.
	local struck = {}
	for number = 1, ability.Suns or 0 do
		later(arena, now + ability.Impact + number * ability.SunGap, function()
			local clicked = fighter.focus
			local best = if arena.open and clicked and clicked.arena == arena and Mobs.isAlive(clicked) then clicked else nil
			for _, mob in if best or not arena.open then {} else everyone() do
				if not best or (struck[mob] or 0) < struck[best] then
					best = mob
					struck[mob] = struck[mob] or 0
				end
			end
			if not best then
				return
			end
			struck[best] = (struck[best] or 0) + 1
			local at, near = best.body.Position, { best }
			for _, mob in everyone() do
				if mob ~= best and (mob.body.Position - at).Magnitude <= ability.SunRadius then
					table.insert(near, mob)
				end
			end
			Arenas.tell(arena, remotes.Cast, player, id, spotsOf({ best }), 3, number + 1)
			strike(player, id, near, stats, ability.SunPower, 0.3, Clock.now(arena.clock))
		end)
	end
	-- Some ultimates keep coming down on whatever is still standing.
	for number = 1, ability.Waves or 0 do
		later(arena, now + ability.Impact + number * ability.Gap, function()
			local left = if ability.Lingers and arena.open then everyone() else standing(mobs)
			if #left > 0 and arena.open then
				Arenas.tell(arena, remotes.Cast, player, id, spotsOf(left), 3, number + 1)
				strike(player, id, left, stats, ability.WavePower, if ability.Lingers then 0.1 else GameConfig.CastImpact, Clock.now(arena.clock))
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
	local arena, fighter, now = Arenas.of(player), fighterOf(player), Arenas.now(player)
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
	fighter.walked = GameConfig.Combat.WakeAfter
	ultimate(player, data, fighter, id, arena, now)
	return true
end

-- For testers: ultimates without waiting, on or off.
function Battle.setEndless(player, on)
	Battle.endless[player] = on or nil
	for _, member in if on then fighterOf(player).members else {} do
		member.ultimateAt = Arenas.now(player)
	end
end

-- Seconds until each ultimate is ready, at full game speed, for the buttons on screen.
function Battle.ultimateWaits(player, data)
	local fighter, now, waits = fighterOf(player), Arenas.now(player), {}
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

-- Leaves a monster alone again, unless the player clicked another one since.
function Battle.unfocus(player, mob)
	local fighter = fighterOf(player)
	if fighter.focus == mob then
		fighter.focus = nil
	end
	for _, member in fighter.members do
		if member.target == mob then
			member.target = nil
		end
	end
end

-- Whether the team picks fights by itself: not before the player has walked a little, so everyone sees whose companions
-- they are, and not while the player holds them back.
local function mayAttack(fighter, data, root)
	if fighter.walked < GameConfig.Combat.WakeAfter then
		local step = if fighter.last then ((root.Position - fighter.last) * Vector3.new(1, 0, 1)).Magnitude else 0
		fighter.last = root.Position
		fighter.walked += if step < 6 then step else 0 -- a longer one is a teleport
		return false
	end
	return not data.settings.hold
end

-- root is the player's body, or nil while they are dead or loading.
function Battle.think(player, data, root)
	local fighter, arena, now = fighterOf(player), Arenas.of(player), Arenas.now(player)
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
	-- A monster the player clicked is fought all the same.
	fighter.quiet = not mayAttack(fighter, data, root) and not focus
	if fighter.quiet then
		for _, member in fighter.members do
			member.target = nil
		end
		player:SetAttribute("Target", nil)
		return
	end
	local targets = if data.settings.hold then {} else openTargets(arena, root.Position, data)
	if data.settings.autoUltimate then
		autoUltimate(player, data, fighter, arena, targets, now)
	end
	for _, id in data.equipped do
		local member = memberOf(fighter, id, now)
		local owned = Formulas.owned(data, id)
		member.active, member.dupes = true, owned.dupes
		if now >= member.ready then
			local stats = statsOf(player, data, id, now)
			local mob = focus
			if not mob then
				targets = openTargets(arena, root.Position, data) -- the attacks just started count too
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
	local index = 1
	while index <= #landing do
		local blow = landing[index]
		if blow.at <= Clock.now(blow.arena.clock) then
			table.remove(landing, index)
			blow.run()
		else
			index += 1
		end
	end
	bleed()
	pullStrings()
end

-- list holds the blessings that reach this player from the rest of the group.
function Battle.setBlessings(player, list)
	blessed[player] = list
end

function Battle.forget(player)
	blessed[player] = nil
	Battle.endless[player] = nil
	fighters[player] = nil
	dealt[player] = nil
	for key, web in webs do
		if web.player == player then
			webs[key] = nil
		end
	end
end

-- The player went to an arena whose time is this many seconds ahead of the last one's.
local function moved(player, seconds)
	local fighter, entry = fighterOf(player), dealt[player]
	fighter.lastUltimate += seconds
	for _, member in fighter.members do
		member.ready += seconds
		member.busy += seconds
		member.ultimateAt += seconds
		member.nextHeat = if member.nextHeat then member.nextHeat + seconds else nil
	end
	for _, buff in fighter.buffs do
		buff.finish += seconds
	end
	if entry then
		entry.at += seconds
	end
end

function Battle.start(allRemotes)
	remotes = allRemotes
	Arenas.onMoved = moved
end

return Battle
