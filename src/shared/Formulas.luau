-- Pure game maths, shared by the server (which decides) and the client (which only displays).
local GameConfig = require(script.Parent.GameConfig)

local Formulas = {}

-- The two gacha banners. Both use the same rarity odds.
local banners = {
	companion = { items = GameConfig.Companions, byId = {}, perRarity = {} },
	gear = { items = GameConfig.Gear, byId = {}, perRarity = {} },
}
for _, banner in banners do
	for _, item in banner.items do
		banner.byId[item.Id] = item
		banner.perRarity[item.Rarity] = (banner.perRarity[item.Rarity] or 0) + 1
	end
end

local gearSlots = {}
for _, slot in GameConfig.GearSlots do
	gearSlots[slot.Name] = slot
end

-- A borrowed hero goes by its id with a star behind it, so it can fight beside the player's own copy.
function Formulas.isBorrowed(id)
	return id:sub(-1) == "*"
end

function Formulas.getCompanion(id)
	return banners.companion.byId[id] or banners.companion.byId[id:gsub("%*$", "")]
end

function Formulas.getGear(id)
	return banners.gear.byId[id]
end

function Formulas.getGearSlot(name)
	return gearSlots[name]
end

function Formulas.getItem(id)
	return Formulas.getCompanion(id) or Formulas.getGear(id)
end

function Formulas.isBanner(name)
	return type(name) == "string" and banners[name] ~= nil
end

function Formulas.gearValue(id)
	local gear = Formulas.getGear(id)
	return gearSlots[gear.Slot].Values[gear.Rarity]
end

-- For example "+18% Attack".
function Formulas.gearText(id)
	return string.format("+%d%% %s", Formulas.gearValue(id) * 100 + 0.5, gearSlots[Formulas.getGear(id).Slot].Stat)
end

-- Zones -------------------------------------------------------------------------------------------------

-- Turns a colour a little around the colour wheel for every full round of the themes. Greys stay grey.
function Formulas.tint(color, cycle)
	if cycle == 0 then
		return color
	end
	local hue, saturation, value = color:ToHSV()
	return Color3.fromHSV((hue + cycle * GameConfig.Endless.HueShift) % 1, saturation, value)
end

local function round(value)
	local unit = 10 ^ math.max(math.floor(math.log10(value)) - 1, 0)
	return math.floor(value / unit + 0.5) * unit
end

-- Everything about one zone, or nil past the last one. The first few are written in GameConfig; the rest are worked
-- out here from their number, so there is nothing to store or load for a zone until someone goes there.
local zones = {}
function Formulas.zone(index)
	if type(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > GameConfig.MaxZone then
		return nil
	end
	if zones[index] then
		return zones[index]
	end
	local written = GameConfig.Zones
	local cycle = (index - 1) // #written
	local theme = written[(index - 1) % #written + 1]
	local zone = table.clone(theme)
	zone.Cycle = cycle
	if cycle > 0 then
		local last, endless = written[#written], GameConfig.Endless
		zone.Name = "Zone " .. index
		zone.MinLevel = last.MaxLevel + 1 + (index - #written - 1) * endless.LevelsPerZone
		zone.MaxLevel = zone.MinLevel + endless.LevelsPerZone - 1
		zone.UnlockCost = round(endless.UnlockKills * Formulas.mobCash(zone.MinLevel))
		zone.RollPrice = round(endless.RollKills * Formulas.mobCash(zone.MinLevel))
		zone.Color = Formulas.tint(theme.Color, cycle)
	end
	zones[index] = zone
	return zone
end

-- Gacha tiers -------------------------------------------------------------------------------------------

-- The best tier open to someone whose furthest zone ever is this one.
function Formulas.tierFor(zone)
	local best = 1
	for index, tier in GameConfig.Tiers do
		if zone >= tier.Zone then
			best = index
		end
	end
	return best
end

-- The percent chance of each rarity. Gear has no Ultimate pieces, so there that share goes to Legendary.
function Formulas.odds(tier, bannerName)
	local odds = GameConfig.Tiers[tier].Odds
	if bannerName == "gear" and odds.Ultimate > 0 then
		odds = table.clone(odds)
		odds.Legendary += odds.Ultimate
		odds.Ultimate = 0
	end
	return odds
end

-- Rebirth -----------------------------------------------------------------------------------------------

local perks = {}
for _, perk in GameConfig.Perks do
	perks[perk.Id] = perk
end

function Formulas.getPerk(id)
	return perks[id]
end

-- What a perk gives at a level: a multiplier for those with a Factor, otherwise the amount added.
function Formulas.perkValue(id, level)
	local perk = perks[id]
	return if perk.Factor then perk.Factor ^ level else perk.Step * math.min(level, perk.Max)
end

function Formulas.perk(data, id)
	return Formulas.perkValue(id, data.perks and data.perks[id] or 0)
end

-- The price of the next level, or nil at the top.
function Formulas.perkCost(id, level)
	local perk = perks[id]
	return if level < (perk.Max or math.huge) then math.floor(perk.Cost * perk.CostGrowth ^ level) else nil
end

-- How many of the wanted levels this many coins buy, and what they cost together.
function Formulas.affordPerk(id, level, wanted, coins)
	local count, total = 0, 0
	while count < math.min(wanted, 1000) do
		local cost = Formulas.perkCost(id, level + count)
		if not cost or total + cost > coins then
			break
		end
		count += 1
		total += cost
	end
	return count, total
end

function Formulas.startZone(data)
	return 1 + math.floor(Formulas.perk(data, "start") * (data.best or 1))
end

-- The level companions begin a run at. A head start brings them up to the zone it opens.
function Formulas.startLevel(data)
	local zone = Formulas.startZone(data)
	return if zone == 1 then 1 else math.floor(Formulas.zone(zone).MinLevel * GameConfig.Rebirth.StartLevel)
end

-- The zone this run has to open before a rebirth is allowed.
function Formulas.rebirthZone(data)
	return math.max(GameConfig.Rebirth.Zone, Formulas.startZone(data) + GameConfig.Rebirth.MinZones)
end

function Formulas.rebirthCoins(zone)
	local rebirth = GameConfig.Rebirth
	return if zone < rebirth.Zone then 0 else math.floor(rebirth.Coins * rebirth.CoinGrowth ^ (zone - rebirth.Zone))
end

-- Monsters and levels ------------------------------------------------------------------------------------

function Formulas.mobHealth(level)
	return math.floor(GameConfig.Mob.Health * GameConfig.Mob.HealthGrowth ^ (level - 1))
end

function Formulas.mobCash(level)
	return math.floor(GameConfig.Mob.Cash * GameConfig.Mob.CashGrowth ^ (level - 1))
end

function Formulas.mobXp(level)
	return math.floor(GameConfig.Mob.Xp * GameConfig.Mob.XpGrowth ^ (level - 1))
end

function Formulas.xpToNext(level)
	return math.floor(GameConfig.PlayerXp.Base * GameConfig.PlayerXp.Growth ^ (level - 1))
end

-- The star level that this many extra copies give.
function Formulas.stars(dupes)
	local stars = 0
	while GameConfig.Stars[stars + 1] and dupes >= GameConfig.Stars[stars + 1].Copies do
		stars += 1
	end
	return stars
end

-- Copies still missing for the next star, or nil at the top star.
function Formulas.copiesToNextStar(dupes)
	local nextStar = GameConfig.Stars[Formulas.stars(dupes) + 1]
	return nextStar and nextStar.Copies - dupes
end

function Formulas.abilities(id)
	local companion = Formulas.getCompanion(id)
	return GameConfig.Abilities[companion.Id] or GameConfig.Abilities[companion.Class]
end

-- One of a companion's abilities by its number (GameConfig.AbilityLevels), or nil while its level is too low or it has none.
function Formulas.ability(id, index, level)
	return if level >= GameConfig.AbilityLevels[index] then Formulas.abilities(id)[index] else nil
end

-- The ability of one kind that a companion has learned, such as its Echo.
function Formulas.learned(id, kind, level)
	for index in GameConfig.AbilityLevels do
		local ability = Formulas.ability(id, index, level)
		if ability and ability.Kind == kind then
			return ability
		end
	end
	return nil
end

-- The big abilities a companion uses by itself every few seconds, as { [number] = ability }.
function Formulas.timed(id, level)
	local result = {}
	for index in GameConfig.AbilityLevels do
		local ability = index ~= 3 and Formulas.ability(id, index, level)
		if ability and ability.Every then
			result[index] = ability
		end
	end
	return result
end

-- The power of all the strikes of one use together, against a single enemy that survives them all.
function Formulas.fullPower(ability)
	if ability.Kind == "Buff" then
		return 0
	elseif ability.Kind == "Storm" then
		return ability.Power * math.floor(ability.Duration / ability.Tick + 0.5)
	end
	return ability.Power * (ability.Strikes or ability.Waves or 1)
end

-- Level bonuses -----------------------------------------------------------------------------------------

local milestoneOrder = {}
for index, companion in GameConfig.Companions do
	milestoneOrder[companion.Id] = GameConfig.Milestones.Orders[(index - 1) % #GameConfig.Milestones.Orders + 1]
end

-- Everything a companion's level bonuses add up to: attack (a multiplier), team, cast and ultimate (shares), and a list with
-- the kind of each one.
local milestoneCache = {}
function Formulas.milestones(id, level)
	id = Formulas.getCompanion(id).Id
	local rules, count = GameConfig.Milestones, level // GameConfig.Milestones.Every
	local key = id .. count
	if milestoneCache[key] then
		return milestoneCache[key]
	end
	local total = { attack = 1, team = 0, cast = 0, ultimate = 0, kinds = {} }
	for number = 1, count do
		local kind = milestoneOrder[id][(number - 1) % #milestoneOrder[id] + 1]
		if kind == "Cast" and total.cast < rules.MostSooner - 1e-6 then
			total.cast += rules.Cast
		elseif kind == "Ultimate" and total.ultimate < rules.MostSooner - 1e-6 then
			total.ultimate += rules.Ultimate
		elseif kind == "Team" then
			total.team += rules.Team
		else
			kind = "Attack"
			total.attack *= rules.Attack
		end
		total.kinds[number] = kind
	end
	milestoneCache[key] = total
	return total
end

-- The level of the next bonus and what it will be, in words.
function Formulas.nextMilestone(id, level)
	local rules = GameConfig.Milestones
	local coming = (level // rules.Every + 1) * rules.Every
	local kinds = Formulas.milestones(id, coming).kinds
	return coming, Formulas.milestoneText(kinds[#kinds])
end

function Formulas.milestoneText(kind)
	local rules = GameConfig.Milestones
	if kind == "Attack" then
		return string.format("+%d%% own attack", (rules.Attack - 1) * 100 + 0.5)
	elseif kind == "Team" then
		return string.format("+%d%% team damage", rules.Team * 100 + 0.5)
	end
	return string.format("%s ready %d%% sooner", if kind == "Cast" then "abilities" else "ultimate", rules[kind] * 100 + 0.5)
end

-- Seconds between two uses of a timed ability or the ultimate, with the companion's level bonuses.
function Formulas.every(id, index, level)
	local bonus = Formulas.milestones(id, level)
	return Formulas.abilities(id)[index].Every * (1 - (if index == 3 then bonus.ultimate else bonus.cast))
end

-- The numbers of a companion's abilities in the order it learns them.
function Formulas.abilityOrder(id)
	local order = {}
	for index in GameConfig.AbilityLevels do
		if Formulas.abilities(id)[index] then
			table.insert(order, index)
		end
	end
	table.sort(order, function(a, b)
		return GameConfig.AbilityLevels[a] < GameConfig.AbilityLevels[b]
	end)
	return order
end

-- The level, extra copies and gear of a companion on someone's team, their own or borrowed. A borrowed hero keeps its
-- stars and gear, but is never above the best level the borrower has trained a companion of their own to.
function Formulas.owned(data, id)
	local own, helper = data.companions and data.companions[id], data.helper
	if own or not helper or id ~= helper.id .. "*" then
		return own
	end
	local highest = 1
	for _, owned in data.companions do
		highest = math.max(highest, owned.level)
	end
	return { level = math.min(helper.level, highest), dupes = helper.dupes, gear = helper.gear, evolved = helper.evolved, from = helper.name }
end

-- What this team's blessings give everyone in the group, as a share.
function Formulas.aura(data)
	local total = 0
	for _, id in data.equipped or {} do
		local owned = Formulas.owned(data, id)
		local blessing = owned and Formulas.learned(id, "Blessing", owned.level)
		total += if blessing then blessing.Power else 0
	end
	return total
end

-- What blessings, from here and from the rest of the group (data.aura), and level bonuses add to everyone's damage.
local function teamBonus(data)
	local total = Formulas.aura(data) + (data.aura or 0)
	for _, id in data.equipped or {} do
		local owned = Formulas.owned(data, id)
		total += if owned then Formulas.milestones(id, owned.level).team else 0
	end
	return total
end

-- Built from the numbers, so what the menus promise is always what the server does. every is the wait with bonuses.
function Formulas.abilityText(ability, every)
	local power = math.floor(ability.Power * 100 + 0.5)
	local wait = ability.Every and string.format("Every %ss: ", (string.format("%.1f", every or ability.Every):gsub("%.0$", "")))
	if ability.Kind == "Ultimate" then
		return wait .. string.format("%d%% damage to every enemy in the arena", power) .. (if ability.Waves then string.format(", then %d x %d%% to survivors", ability.Waves, ability.WavePower * 100) else "")
	elseif ability.Kind == "Cast" then
		return wait .. string.format("%d%% damage to %d enemies", power, ability.Targets + 1) .. (if ability.Waves then string.format(", up to %d times while they stand", ability.Waves) else "")
	elseif ability.Kind == "Flicker" then
		return wait .. string.format("blinks between enemies for %d strikes of %d%%", ability.Strikes, power)
	elseif ability.Kind == "Storm" then
		return wait .. string.format("%d%% to everything near, %d times in %ds", power, math.floor(ability.Duration / ability.Tick + 0.5), ability.Duration)
	elseif ability.Kind == "Buff" then
		return wait .. string.format("for %ds, +%d%% own damage, +%d%% for the group", ability.Duration, ability.Self * 100 + 0.5, power)
	elseif ability.Kind == "Echo" then
		return string.format("The summoned spirit strikes with every attack for %d%% damage", power)
	elseif ability.Kind == "Blessing" then
		return string.format("Every hero in your group deals %d%% more damage", power)
	elseif ability.Kind == "Chain" then
		return string.format("Attacks jump to %d more enemies for %d%% damage", ability.Targets, power)
	end
	return string.format("Attacks also hit %d enemies nearby for %d%% damage", ability.Targets, power)
end

-- The enemies an ability hits besides its target. others is a list of tables with a position in at.
-- Chains measure each jump from the enemy before; everything else measures from the target.
function Formulas.reached(ability, from, others)
	local left, found = table.clone(others), {}
	while #found < ability.Targets do
		local best, nearest = nil, ability.Radius
		for index, other in left do
			local distance = ((other.at - from) * Vector3.new(1, 0, 1)).Magnitude
			if distance <= nearest then
				best, nearest = index, distance
			end
		end
		if not best then
			break
		end
		local other = table.remove(left, best)
		table.insert(found, other)
		if ability.Kind == "Chain" then
			from = other.at
		end
	end
	return found
end

-- Evolution ---------------------------------------------------------------------------------------------

-- The rarity a companion has now, after any evolutions. owned may be nil.
function Formulas.rarity(id, owned)
	local born = table.find(GameConfig.RarityOrder, Formulas.getCompanion(id).Rarity)
	return GameConfig.RarityOrder[math.min(born + (owned and owned.evolved or 0), #GameConfig.RarityOrder)]
end

-- The attack a companion starts from: that of its rarity, less for each time it had to evolve to get there.
function Formulas.baseAttack(id, owned)
	local rules, rarity, steps = GameConfig.Evolution, Formulas.rarity(id, owned), owned and owned.evolved or 0
	local share = rules.Power ^ steps
	if steps > 0 and rarity == "Ultimate" then
		share = rules.Power ^ (steps - 1) * rules.UltimatePower
	end
	return GameConfig.Rarities[rarity].Damage * share
end

-- What the next evolution costs in essence and the rarity it leads to, or nil at the top.
function Formulas.evolution(id, owned)
	local rarity = Formulas.rarity(id, owned)
	local cost = GameConfig.Evolution.Cost[rarity]
	return cost, cost and Formulas.nextRarity(rarity)
end

-- Artifacts ---------------------------------------------------------------------------------------------

local artifacts, artifactSlots = {}, {}
for _, artifact in GameConfig.Artifacts do
	artifacts[artifact.Id] = artifact
end
for _, slot in GameConfig.ArtifactSlots do
	artifactSlots[slot.Name] = slot
end

function Formulas.getArtifact(id)
	return artifacts[id]
end

function Formulas.getArtifactSlot(name)
	return artifactSlots[name]
end

function Formulas.artifactValue(id)
	return artifactSlots[artifacts[id].Slot].Values[artifacts[id].Rarity]
end

function Formulas.artifactText(id)
	return string.format("+%d%% %s", Formulas.artifactValue(id) * 100 + 0.5, artifactSlots[artifacts[id].Slot].Text)
end

-- What the worn artifacts add to one stat, as a share.
function Formulas.artifactBonus(data, stat)
	local total = 0
	for _, id in data.artifacts and data.artifacts.worn or {} do
		if artifactSlots[artifacts[id].Slot].Stat == stat then
			total += Formulas.artifactValue(id)
		end
	end
	return total
end

-- The artifact each slot shows, as { [slot name] = id }. It is the worn one unless the player chose another look.
function Formulas.artifactLooks(data)
	local shown = {}
	local mine = data.artifacts
	for _, slot in GameConfig.ArtifactSlots do
		local look = mine.look[slot.Name] or mine.worn[slot.Name]
		if mine.show and look and look ~= "None" then
			shown[slot.Name] = look
		end
	end
	return shown
end

-- Strength ----------------------------------------------------------------------------------------------

-- owned is { level = training level, dupes = extra copies, evolved = times evolved, gear = { [slot name] = gear id } }
-- data is the player's data or the state sent to the menus: its level, perks and team matter here.
-- dps is against a single enemy, so it counts casts and ultimates but not the extra enemies that abilities hit.
function Formulas.companionStats(id, owned, data)
	local bonus = { Attack = 0, Crit = 0, Speed = 0 }
	for slotName, gearId in owned.gear or {} do
		bonus[gearSlots[slotName].Stat] += Formulas.gearValue(gearId)
	end
	local base = GameConfig.BaseStats
	local star = GameConfig.Stars[Formulas.stars(owned.dupes)]
	local milestones = Formulas.milestones(id, owned.level)
	local stats = {
		attack = Formulas.baseAttack(id, owned)
			* GameConfig.Training.DamageGrowth ^ (owned.level - 1)
			* milestones.attack
			* (1 + (if star then star.Attack else 0))
			* (1 + GameConfig.DamagePerPlayerLevel * (data.level - 1))
			* Formulas.perk(data, "might")
			* (1 + Formulas.artifactBonus(data, "Might"))
			* (1 + teamBonus(data))
			* (1 + bonus.Attack),
		speed = base.Speed * (1 + bonus.Speed) * (1 + Formulas.perk(data, "haste")) * (1 + Formulas.artifactBonus(data, "Haste")),
		crit = math.min(1, base.Crit + bonus.Crit),
	}
	local each, boost = 1, 1
	for index, ability in Formulas.timed(id, owned.level) do
		-- Attack speed does not hurry the ones that last.
		each += Formulas.fullPower(ability) / Formulas.every(id, index, owned.level) / (if ability.Duration then stats.speed else 1)
		if ability.Kind == "Buff" then
			boost += (ability.Self + ability.Power) * ability.Duration / Formulas.every(id, index, owned.level)
		end
	end
	local echo, ultimate = Formulas.learned(id, "Echo", owned.level), Formulas.ability(id, 3, owned.level)
	each += if echo then echo.Power else 0
	local perSecond = each * stats.speed + (if ultimate then ultimate.Power / Formulas.every(id, 3, owned.level) else 0)
	stats.dps = stats.attack * perSecond * (1 + stats.crit * base.CritDamage) * boost
	return stats
end

-- What everyone on the team deals together.
function Formulas.teamDps(data)
	local total = 0
	for _, id in data.equipped do
		local owned = Formulas.owned(data, id)
		total += if owned then Formulas.companionDps(id, owned, data) else 0
	end
	return total
end

-- The team damage that makes a zone comfortable.
function Formulas.recommendedDps(index)
	local zone = Formulas.zone(index)
	return Formulas.mobHealth(math.floor((zone.MinLevel + zone.MaxLevel) / 2)) / GameConfig.RecommendedKill
end

-- How much one attack fills a timed ability. Attack speed fills them faster, except those that last for a while.
function Formulas.chargePerAttack(id, index, level, speed)
	local lasts = Formulas.abilities(id)[index].Duration
	return 1 / Formulas.every(id, index, level) / (if lasts then speed else 1)
end

function Formulas.companionDps(id, owned, data)
	return Formulas.companionStats(id, owned, data).dps
end

-- When an attack's damage lands, as a share of the swing.
function Formulas.impact(companion)
	local strikes = if companion.Class == "Melee" then GameConfig.Strikes[companion.Vfx] else nil
	return if strikes then strikes[#strikes] else GameConfig.RangedImpact
end

-- Copies of a piece that no companion is wearing.
function Formulas.freeGear(gearId, gear, companions)
	local free = gear[gearId] or 0
	local slotName = Formulas.getGear(gearId).Slot
	for _, owned in companions do
		if owned.gear and owned.gear[slotName] == gearId then
			free -= 1
		end
	end
	return free
end

-- Strips every companion, then gives the strongest equipped companion the best piece for each slot,
-- the next strongest the second best, and so on. That order gives the team the most damage.
function Formulas.autoEquip(data)
	for _, owned in data.companions do
		owned.gear = {}
	end
	local team = {}
	for _, id in data.equipped do
		if data.companions[id] then -- a borrowed hero keeps what it came with
			table.insert(team, id)
		end
	end
	table.sort(team, function(a, b)
		return Formulas.companionDps(a, data.companions[a], data) > Formulas.companionDps(b, data.companions[b], data)
	end)
	for _, slot in GameConfig.GearSlots do
		local nextMember = 1
		for index = #GameConfig.RarityOrder, 1, -1 do
			local gearId = slot.Name .. "_" .. GameConfig.RarityOrder[index]
			for _ = 1, data.gear[gearId] or 0 do
				local member = team[nextMember]
				if member then
					data.companions[member].gear[slot.Name] = gearId
					nextMember += 1
				end
			end
		end
	end
end

-- Copies that can be recycled or combined, as { [id] = count }. For gear this leaves out anything being
-- worn and anything auto-equip would put on the team. For companions it is the copies
-- that have not gone into a star, so recycling never lowers a star level.
function Formulas.spares(bannerName, data)
	local result = {}
	if bannerName == "companion" then
		for id, owned in data.companions do
			local star = GameConfig.Stars[Formulas.stars(owned.dupes)]
			local spare = owned.dupes - (if star then star.Copies else 0)
			if spare > 0 then
				result[id] = spare
			end
		end
		return result
	end

	local trial = { level = data.level, perks = data.perks, artifacts = data.artifacts, equipped = data.equipped, gear = data.gear, companions = {} }
	for id, owned in data.companions do
		trial.companions[id] = { level = owned.level, dupes = owned.dupes, evolved = owned.evolved }
	end
	Formulas.autoEquip(trial)
	for id, count in data.gear do
		local spare = math.min(Formulas.freeGear(id, data.gear, data.companions), Formulas.freeGear(id, data.gear, trial.companions))
		if spare > 0 and count > 0 then
			result[id] = spare
		end
	end
	return result
end

function Formulas.nextRarity(rarity)
	return GameConfig.RarityOrder[table.find(GameConfig.RarityOrder, rarity) + 1]
end

-- What a successful combine can give: the same kind of gear, or any companion, one rarity up.
function Formulas.combineResults(bannerName, id)
	local item = Formulas.getItem(id)
	local rarity = Formulas.nextRarity(item.Rarity)
	local results = {}
	for _, other in banners[bannerName].items do
		if other.Rarity == rarity and other.Slot == item.Slot then
			table.insert(results, other.Id)
		end
	end
	return results
end

-- The furthest zone this much cash opens, paying for every zone on the way, and what that costs. Returns the current zone
-- when even the next one is out of reach.
function Formulas.affordZone(zone, cash)
	local total = 0
	while Formulas.zone(zone + 1) and total + Formulas.zone(zone + 1).UnlockCost <= cash do
		zone += 1
		total += Formulas.zone(zone).UnlockCost
	end
	return zone, total
end

function Formulas.trainCost(level)
	return math.floor(GameConfig.Training.BaseCost * GameConfig.Training.CostGrowth ^ (level - 1))
end

-- How many of the wanted levels this much cash buys, and what they cost together.
function Formulas.affordLevels(level, wanted, cash)
	local count, total = 0, 0
	wanted = math.min(wanted, GameConfig.Training.MaxPerPress)
	while count < wanted and level + count < GameConfig.Training.MaxLevel do
		local cost = Formulas.trainCost(level + count)
		if total + cost > cash then
			break
		end
		count += 1
		total += cost
	end
	return count, total
end

-- zone is how far this run has come. bannerName is "companion", "gear" or "selector".
function Formulas.rollPrice(tier, zone, bannerName)
	local entry = GameConfig.Tiers[tier]
	local share = if bannerName == "gear" then GameConfig.GearPriceShare elseif bannerName == "selector" then GameConfig.Selector.Price else 1
	return math.floor(Formulas.zone(math.max(zone, entry.Zone)).RollPrice * entry.Price * share)
end

function Formulas.bannerItems(bannerName)
	return banners[bannerName].items
end

-- Exact percent chance of one item. This drives both the odds screen and Formulas.pick.
function Formulas.chance(bannerName, item, tier)
	return Formulas.odds(tier, bannerName)[item.Rarity] / banners[bannerName].perRarity[item.Rarity]
end

-- roll is a number in [0, 100). picked is the companion chosen on the selector banner, or nil on the others.
function Formulas.pick(bannerName, tier, roll, picked)
	local items = banners[bannerName].items
	local total = 0
	for _, item in items do
		total += if picked then Formulas.selectorChance(item, tier, picked) else Formulas.chance(bannerName, item, tier)
		if roll < total then
			return item.Id
		end
	end
	return items[1].Id
end

-- Selector banner ---------------------------------------------------------------------------------------

-- Whether this companion can be picked by someone whose best tier is this one.
function Formulas.canPick(id, bestTier)
	local companion = type(id) == "string" and Formulas.getCompanion(id)
	return companion and companion.Id == id and GameConfig.Selector.Pity[companion.Rarity] ~= nil and Formulas.odds(bestTier)[companion.Rarity] > 0
end

-- The selector uses the best tier this run has reached, and at least one that can hold the picked companion.
function Formulas.selectorTier(data)
	local tier = Formulas.tierFor(data.zone)
	local star = Formulas.getCompanion(data.picked)
	while star and Formulas.odds(tier)[star.Rarity] == 0 do
		tier += 1
	end
	return tier
end

-- Exact percent chance of one companion while another (or itself) is picked. Everyone else shares what is left, in the
-- usual proportions.
function Formulas.selectorChance(item, tier, picked)
	local star = Formulas.getCompanion(picked)
	local usual = Formulas.chance("companion", star, tier)
	local raised = math.max(usual * GameConfig.Selector.Boost, GameConfig.Selector.Least[star.Rarity])
	return if item.Id == picked then raised else Formulas.chance("companion", item, tier) * (100 - raised) / (100 - usual)
end

function Formulas.pickupRadius(vacLevel)
	local vac = GameConfig.MagnetPet[vacLevel]
	return if vac then vac.Radius else GameConfig.WalkPickupRadius
end

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }
function Formulas.short(value)
	if value == math.huge then
		return "∞"
	end
	if value >= 1e36 then
		return (string.format("%.2e", value):gsub("e%+", "e"))
	end
	local index = 1
	while value >= 1000 and index < #SUFFIXES do
		value /= 1000
		index += 1
	end
	if index == 1 then
		return tostring(math.floor(value))
	end
	local digits = string.format("%.2f", math.floor(value * 100) / 100):gsub("%.?0+$", "")
	return digits .. SUFFIXES[index]
end

return Formulas
