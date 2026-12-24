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

-- The rarities a banner has, the lowest first.
function Formulas.rarities(bannerName)
	return if bannerName == "gear" then GameConfig.GearRarities else GameConfig.RarityOrder
end

-- 1 for Common up to 6 for the best heroes and the best equipment.
function Formulas.rank(rarity)
	return table.find(GameConfig.RarityOrder, rarity) or table.find(GameConfig.GearRarities, rarity)
end

-- Every copy of a piece this player has ever had.
function Formulas.gearCopies(data, id)
	return math.max(data.gearFound and data.gearFound[id] or 0, data.gear and data.gear[id] or 0)
end

function Formulas.gearStars(data, id)
	return Formulas.stars(Formulas.gearCopies(data, id) - 1)
end

-- Adds one newly found copy. Returns whether it is the first, and the star it brought, if any.
function Formulas.addGear(data, id)
	local copies, before = Formulas.gearCopies(data, id), Formulas.gearStars(data, id)
	data.gear[id] = (data.gear[id] or 0) + 1
	data.gearFound = data.gearFound or {}
	data.gearFound[id] = copies + 1
	local after = Formulas.gearStars(data, id)
	return copies == 0, if after > before then after else nil
end

-- What a piece gives, with its stars.
function Formulas.gearValue(id, stars)
	local gear = Formulas.getGear(id)
	return gear.Value * (1 + (GameConfig.GearStars[stars or 0] or 0))
end

-- The same as a short number, for example "+18%", or "-8%" for a cooldown.
function Formulas.gearAmount(id, stars)
	return string.format("%s%d%%", if Formulas.getGear(id).Stat == "Cooldown" then "-" else "+", Formulas.gearValue(id, stars) * 100 + 0.5)
end

-- For example "+18% attack".
function Formulas.gearText(id, stars)
	return Formulas.gearAmount(id, stars) .. " " .. GameConfig.GearStats[Formulas.getGear(id).Stat]
end

-- The stars of everything a companion wears, as { [slot name] = stars }. Heroes of other players bring their own.
function Formulas.wornStars(owned, data)
	if owned.gearStars then
		return owned.gearStars
	end
	local result = {}
	for slotName, id in owned.gear or {} do
		result[slotName] = Formulas.gearStars(data, id)
	end
	return result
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
	zone.Mood = GameConfig.Endless.Moods[cycle % #GameConfig.Endless.Moods + 1]
	zone.Theme = zone.Mood.Name .. theme.Theme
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

-- The percent chance of each rarity. Gear has Mythic pieces where heroes have Ultimates.
function Formulas.odds(tier, bannerName)
	local odds = GameConfig.Tiers[tier].Odds
	if bannerName == "gear" then
		odds = table.clone(odds)
		odds.Mythic, odds.Ultimate = odds.Ultimate, nil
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

-- The zone whose monsters have this level.
function Formulas.zoneAt(level)
	local written = GameConfig.Zones
	for index, zone in written do
		if level <= zone.MaxLevel then
			return index
		end
	end
	return #written + math.ceil((level - written[#written].MaxLevel) / GameConfig.Endless.LevelsPerZone)
end

-- zone is only needed for a boss, whose level belongs to the zone after its own.
function Formulas.mobHealth(level, zone)
	local mob = GameConfig.Mob
	return math.floor(mob.Health * mob.HealthGrowth ^ (level - 1) * mob.ZoneHealth ^ ((zone or Formulas.zoneAt(level)) - 1))
end

function Formulas.mobCash(level, zone)
	local mob = GameConfig.Mob
	return math.floor(mob.Cash * mob.CashGrowth ^ (level - 1) * mob.ZoneCash ^ ((zone or Formulas.zoneAt(level)) - 1))
end

-- The level, health and cash of a zone's boss. bonus is what the player's money bonuses multiply by: they never lift the
-- share of the next zone's price, only the usual pay.
function Formulas.boss(index, bonus)
	local zone, rules, after = Formulas.zone(index), GameConfig.Boss, Formulas.zone(index + 1)
	local level = zone.MaxLevel + rules.LevelsAboveZone
	local cash = Formulas.mobCash(level, index) * rules.Cash * (bonus or 1)
	return {
		level = level,
		health = Formulas.mobHealth(level, index) * rules.Health,
		-- A good part of the way to the next zone, but never all of it.
		cash = if after then math.clamp(cash, after.UnlockCost * rules.NextZone, after.UnlockCost * rules.NextZoneMost) else cash,
	}
end

function Formulas.mobXp(level)
	return math.floor(GameConfig.Mob.Xp * GameConfig.Mob.XpGrowth ^ (level - 1))
end

function Formulas.xpToNext(level)
	return math.floor(GameConfig.PlayerXp.Base * GameConfig.PlayerXp.Growth ^ (level - 1))
end

-- The rarity of the badge that shows this level, and its place in GameConfig.LevelBadges.
function Formulas.levelBadge(level)
	local reached = 1
	for index, badge in GameConfig.LevelBadges do
		if level >= badge.Level then
			reached = index
		end
	end
	return GameConfig.LevelBadges[reached].Rarity, reached
end

-- The star level that this many extra copies give.
function Formulas.stars(dupes)
	local stars = 0
	while GameConfig.Stars[stars + 1] and dupes >= GameConfig.Stars[stars + 1].Copies do
		stars += 1
	end
	return stars
end

-- What makes a companion special (numbers 7 and 8 in GameConfig.Abilities) and its number, or nil. With kind, only one of that kind.
function Formulas.trait(id, kind)
	for index = 7, 8 do
		local trait = Formulas.abilities(id)[index]
		if trait and (not kind or trait.Kind == kind) then
			return trait, index
		end
	end
	return nil
end

-- The trait that fills a gauge over the companion's head, if it has one, and the attribute of the player that says how full it is.
function Formulas.gauge(id)
	local trait = Formulas.trait(id, "Gauge") or Formulas.trait(id, "Souls") or Formulas.trait(id, "Rhythm")
	return trait, "Gauge_" .. id:gsub("%*", "_borrowed")
end

-- What the Bonds of the companions on this team give every hero on it, as { [stat] = share }, and a list with who gives it:
-- { id, stat, share }.
function Formulas.bonds(data)
	local total, givers = { Attack = 0, Crit = 0, CritDamage = 0, Speed = 0, Cooldown = 0 }, {}
	for _, id in data.equipped or {} do
		local owned, bond = Formulas.owned(data, id), Formulas.trait(id, "Bond")
		local stars = if owned and bond then Formulas.stars(owned.dupes) else 0
		if stars > 0 then
			total[bond.Stat] += bond.Power * stars
			table.insert(givers, { id = id, stat = bond.Stat, share = bond.Power * stars })
		end
	end
	return total, givers
end

-- What the stars add to a companion's abilities: { ability = what their damage is multiplied by, wound, expose, kind = the wound
-- in GameConfig.Wounds.Kinds, mark = { stat, share } when its Mark is about crits, signature = its own star power, or nil until
-- it has every star }.
function Formulas.starPower(id, dupes)
	local star, companion = GameConfig.Stars[Formulas.stars(dupes)], Formulas.getCompanion(id)
	local kit = GameConfig.StarKits[companion.Id] or GameConfig.StarKits[companion.Class]
	local mark = Formulas.trait(id, "Mark")
	local marked = if mark then mark.Power + mark.Star * Formulas.stars(dupes) else 0
	local weakens, inflicts = mark ~= nil and mark.Stat == "Damage", Formulas.trait(id, "Inflict")
	return {
		ability = 1 + (if star then star.Ability else 0),
		wound = (if star then star.Wound else 0) + (if inflicts then inflicts.Power else 0),
		expose = (if star then star.Expose else 0) + (if weakens then marked else 0),
		mark = if mark and not weakens then { stat = mark.Stat, share = marked } else nil,
		kind = kit.Wound,
		signature = if star and star.Signature then kit.Signature else nil,
	}
end

function Formulas.signatureText(signature)
	local power = math.floor((signature.Power or 0) * 100 + 0.5)
	if signature.Kind == "Encore" then
		return string.format("Its first big ability is used twice, the second time for %d%% of the damage", power)
	elseif signature.Kind == "Echo" then
		return string.format("Every attack strikes a second time for %d%% damage", power)
	elseif signature.Kind == "Execute" then
		return string.format("Execute: +%d%% damage to enemies below %d%% health", power, signature.Below * 100 + 0.5)
	elseif signature.Kind == "Rally" then
		return string.format("Its ultimate gives your group +%d%% damage for %ds", power, signature.Duration)
	end
	return "Its normal attacks leave wounds as well"
end

function Formulas.statName(stat)
	return if stat == "Cooldown" then "cooldown reduction" else GameConfig.GearStats[stat]
end

-- What a Mark does to an enemy, in words.
function Formulas.markText(mark, share)
	local words = { Damage = "+%d%% damage from everyone", Crit = "+%d%% chance to be crit by everyone", CritDamage = "+%d%% crit damage from everyone" }
	local keyword = mark.Keyword or GameConfig.MarkWords[mark.Stat]
	return (if keyword == "Blood Loss" then "suffer " else "are ") .. keyword .. string.format(": " .. words[mark.Stat], share * 100 + 0.5)
end

-- What one star brings on top of the one before, as a list of { title, detail }.
function Formulas.starSteps(id, number)
	local star, before = GameConfig.Stars[number], GameConfig.Stars[number - 1] or { Attack = 0, Ability = 0, Wound = 0, Expose = 0 }
	local companion, wounds = Formulas.getCompanion(id), GameConfig.Wounds
	local kit = GameConfig.StarKits[companion.Id] or GameConfig.StarKits[companion.Class]
	local kind = wounds.Kinds[kit.Wound]
	local steps = { { "Power", string.format("Attack +%d%%, ability damage +%d%%", star.Attack * 100 + 0.5, star.Ability * 100 + 0.5) } }
	if star.Wound > before.Wound then
		table.insert(steps, { kind.Keyword, string.format("%s Its abilities %s for %d%% of its attack over %ds", kind.Icon, kind.Text, Formulas.starPower(id, star.Copies).wound * 100 + 0.5, wounds.Seconds) })
	end
	if star.Expose > before.Expose then
		table.insert(steps, { "Exposed", string.format("%s They are Exposed: +%d%% damage from everyone for %ds", wounds.ExposeIcon, star.Expose * 100 + 0.5, wounds.ExposeSeconds) })
	end
	local trait = Formulas.trait(id)
	if trait and trait.Kind == "Bond" then
		table.insert(steps, { trait.Name, string.format("Your whole team has +%d%% %s", trait.Power * number * 100 + 0.5, Formulas.statName(trait.Stat)) })
	elseif trait and trait.Kind == "Mark" then
		table.insert(steps, { trait.Name, string.format("Enemies its abilities hit %s", Formulas.markText(trait, trait.Power + trait.Star * number)) })
	end
	if star.Signature then
		table.insert(steps, { kit.Signature.Name, Formulas.signatureText(kit.Signature) })
	end
	return steps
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
	elseif ability.Kind == "Prison" then
		return ability.Power + (ability.Break or 0) + (if ability.Burn then ability.Burn * math.floor(ability.Duration / ability.Tick + 0.5) else 0)
	end
	return ability.Power * (ability.Strikes or ability.Waves or 1)
end

-- The same for an ultimate, with everything that comes before and after its big strike.
function Formulas.ultimatePower(ability)
	return ability.Power + (ability.Cuts or 0) * (ability.CutPower or 0) + (ability.Waves or 0) * (ability.WavePower or 0) + (ability.Suns or 0) * (ability.SunPower or 0)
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

-- Seconds between two uses of a timed ability or the ultimate, with the companion's level bonuses and the cooldown reduction
-- from its equipment. One that lasts for a while always ends first. tempo is extra combat speed: attacks already bring it to
-- the abilities they charge, so here it only hurries the others.
function Formulas.every(id, index, level, cooldown, tempo)
	local bonus, ability = Formulas.milestones(id, level), Formulas.abilities(id)[index]
	local hurry = if index == 3 or ability.Duration then 1 + (tempo or 0) else 1
	local least = if index == 3 then GameConfig.Ultimate.Least else (ability.Duration or 0) + 1
	return math.max(ability.Every * (1 - (if index == 3 then bonus.ultimate else bonus.cast)) * (1 - (cooldown or 0)) / hurry, least)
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
		local first, second = GameConfig.AbilityLevels[a], GameConfig.AbilityLevels[b]
		return if first == second then a < b else first < second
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
	return { level = math.min(helper.level, highest), dupes = helper.dupes, gear = helper.gear, gearStars = helper.gearStars or {}, evolved = helper.evolved, from = helper.name }
end

-- What this team's blessings give everyone in the group, as { [companion id] = share }, and all of it together.
function Formulas.blessings(data)
	local gifts, total = {}, 0
	for _, id in data.equipped or {} do
		local owned = Formulas.owned(data, id)
		local blessing = owned and Formulas.learned(id, "Blessing", owned.level)
		if blessing then
			gifts[id] = blessing.Power
			total += blessing.Power
		end
	end
	return gifts, total
end

-- What each companion here adds to the damage of its own team, with a blessing and with level bonuses, in the same form.
function Formulas.teamGifts(data)
	local gifts, total = Formulas.blessings(data)
	for _, id in data.equipped or {} do
		local owned = Formulas.owned(data, id)
		local team = if owned then Formulas.milestones(id, owned.level).team else 0
		if team > 0 then
			gifts[id] = (gifts[id] or 0) + team
			total += team
		end
	end
	return gifts, total
end

-- The same with the blessings from the rest of the group (data.aura): what is added to everyone's damage here.
local function teamBonus(data)
	local _, total = Formulas.teamGifts(data)
	return total + (data.aura or 0)
end

-- Built from the numbers, so what the menus promise is always what the server does. every is the wait with bonuses.
function Formulas.abilityText(ability, every)
	local power = math.floor((ability.Power or 0) * 100 + 0.5)
	local wait = ability.Every and string.format("Every %ss: ", (string.format("%.1f", every or ability.Every):gsub("%.0$", "")))
	if ability.Kind == "Ultimate" then
		return wait .. (if ability.Freezes then string.format("freezes the arena for %d%%, then ", ability.CutPower * 100 + 0.5) elseif ability.Cuts then string.format("%d cuts of %d%%, then ", ability.Cuts, ability.CutPower * 100 + 0.5) else "") .. string.format("%d%% damage to every enemy in the arena", power)
			.. (if ability.WavePower == ability.Power and ability.Waves then string.format(" every %gs, %d times", ability.Gap, ability.Waves + 1) elseif ability.Waves then string.format(", then %d x %d%% to %s", ability.Waves, ability.WavePower * 100 + 0.5, if ability.Lingers then "all of them" else "survivors") else "")
			.. (if ability.Suns then string.format(", then %d small suns of %d%% at the enemy you click", ability.Suns, ability.SunPower * 100 + 0.5) else "")
			.. (if ability.Haste then string.format(". Your group gains +%d%% attack speed, +%d%% attack and +%d%% combat speed for %ds", ability.Haste * 100 + 0.5, ability.Might * 100 + 0.5, ability.Tempo * 100 + 0.5, ability.BuffTime) else "")
	elseif ability.Kind == "Bond" then
		return string.format("Each of its stars gives your whole team +%d%% %s", power, Formulas.statName(ability.Stat))
	elseif ability.Kind == "Mark" then
		return string.format("Enemies its abilities hit %s for %ds. +%d%% for each star", Formulas.markText(ability, ability.Power), GameConfig.Wounds.ExposeSeconds, ability.Star * 100 + 0.5)
	elseif ability.Kind == "Inflict" then
		return string.format("Its abilities %s for %d%% of its attack over %ds. Stars add to it", GameConfig.Wounds.Kinds[ability.Wound].Text, power, GameConfig.Wounds.Seconds)
	elseif ability.Kind == "Soldiers" then
		return string.format("+%d%% crit chance. Every critical attack calls a Sand Soldier that strikes once for %d%%. Normal attacks deal %d%%", ability.Crit * 100 + 0.5, power, ability.Basic * 100 + 0.5)
	elseif ability.Kind == "Gauge" then
		return string.format("Attacks fill his Blood Rage. When full, it bursts for %d%% damage to %d enemies", power, ability.Targets + 1)
	elseif ability.Kind == "Heat" then
		return string.format("Each of her hits adds Heat to an enemy. At %d Heat it explodes for %d%% damage to %d enemies", ability.Full, power, ability.Targets + 1)
	elseif ability.Kind == "Souls" then
		return string.format("Each enemy your team defeats leaves her a Soul, up to %d. Her next big ability uses them all: +%d%% damage for each", ability.Most, power)
	elseif ability.Kind == "Rhythm" then
		return string.format("Each attack on the same enemy builds Rhythm: +%d%% attack speed, up to +%d%%. A new enemy starts it over", power, ability.Most * power)
	elseif ability.Kind == "Threads" then
		return string.format("Enemies her abilities hit are Threaded for %ds: %d%% of the damage one takes is shared among the others", ability.Duration, power)
	elseif ability.Kind == "Hunt" then
		return string.format("Dread Howl makes its target Prey for %ds: your whole team attacks it, and it takes +%d%% damage", ability.Duration, power)
	elseif ability.Kind == "Shatter" then
		return string.format("The next critical hit on an enemy she has Frozen makes it Shatter for %d%% of her damage", power)
	elseif ability.Kind == "Stars" then
		return string.format("Her abilities add stars to an enemy's Constellation, up to %d. Each hit by another hero uses one up for %d%% of her damage", ability.Most, power)
	elseif ability.Kind == "Orders" then
		return string.format("Broadside gives your strongest other hero an Order: their next big ability deals +%d%% damage", power)
	elseif ability.Kind == "Cull" then
		return string.format("Enemies he leaves below %d%% health are Culled at once. Bosses are not", ability.Below * 100 + 0.5)
	elseif ability.Kind == "Spread" then
		return string.format("Her Ignite Spreads from one enemy to the nearest, up to %d times in a row", ability.Hops)
	elseif ability.Kind == "Cast" then
		return wait .. string.format("%d%% damage to %d enemies", power, ability.Targets + 1) .. (if ability.Waves then string.format(", up to %d times while they stand", ability.Waves) else "")
	elseif ability.Kind == "Prison" then
		local state = if ability.Pull then "pulled into Stasis" elseif ability.Keyword then "held in " .. ability.Keyword elseif ability.Break then "Frozen" else "Bound"
		local text = string.format("up to %d enemies are %s for %gs and take %d%%", ability.Targets + 1, state, ability.Duration, power)
		if ability.Burn then
			text ..= string.format(". %d%% a second to everyone inside", ability.Burn / ability.Tick * 100 + 0.5)
		end
		return wait .. text .. (if ability.Break then string.format(". Then it shatters for %d%%", ability.Break * 100 + 0.5) else "")
	elseif ability.Kind == "Flicker" then
		return wait .. string.format("blinks %s for %d strikes of %d%%", if ability.Anywhere then "to enemies all over the arena" else "between enemies", ability.Strikes, power) .. ". Stays on the enemy you click until it falls"
	elseif ability.Kind == "Storm" then
		return wait .. string.format("%d%% to everything near, %d times in %ds", power, math.floor(ability.Duration / ability.Tick + 0.5), ability.Duration) .. (if ability.Anywhere then ", blinking all over the arena, or on the enemy you click until it falls" else "")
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

-- How many times stronger the next evolution makes a companion's attack.
function Formulas.evolutionGain(id, owned)
	local after = { evolved = (owned.evolved or 0) + 1 }
	return Formulas.baseAttack(id, after) / Formulas.baseAttack(id, owned)
end

-- The essence a companion gives when it is summoned.
function Formulas.essence(id)
	return GameConfig.Evolution.Essence[Formulas.getCompanion(id).Rarity]
end

-- The attack the next star adds, as a share, or nil with every star.
function Formulas.nextStarGain(dupes)
	local stars = Formulas.stars(dupes)
	local coming = GameConfig.Stars[stars + 1]
	return coming and coming.Attack - (if stars > 0 then GameConfig.Stars[stars].Attack else 0)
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

-- Accessories -------------------------------------------------------------------------------------------

local accessories, chestShares = {}, 0
for _, accessory in GameConfig.Accessories do
	accessories[accessory.Id] = accessory
	chestShares += GameConfig.Chests.Odds[accessory.Rarity]
end

function Formulas.getAccessory(id)
	return accessories[id]
end

-- Every accessory, the rarest first and in the order of the config within a rarity.
local byRarity = table.clone(GameConfig.Accessories)
table.sort(byRarity, function(a, b)
	local first, second = Formulas.rank(a.Rarity), Formulas.rank(b.Rarity)
	return if first == second then table.find(GameConfig.Accessories, a) < table.find(GameConfig.Accessories, b) else first > second
end)
function Formulas.accessoriesByRarity()
	return byRarity
end

-- What one costs in dust.
function Formulas.accessoryPrice(id)
	return GameConfig.Chests.Price[accessories[id].Rarity]
end

-- The percent chance of one accessory in a chest.
function Formulas.accessoryChance(id)
	return GameConfig.Chests.Odds[accessories[id].Rarity] / chestShares * 100
end

-- roll is a number in [0, 100).
function Formulas.pickAccessory(roll)
	local total = 0
	for _, accessory in GameConfig.Accessories do
		total += Formulas.accessoryChance(accessory.Id)
		if roll < total then
			return accessory.Id
		end
	end
	return GameConfig.Accessories[1].Id
end

-- Whether an artifact's look is turned on in the place of this accessory slot.
function Formulas.lookCovers(data, slot)
	local look = slot.Replaces and data.artifacts.look[slot.Replaces]
	return data.artifacts.show and type(look) == "string" and look ~= "None"
end

-- Everything that shows on the character, as { [slot name] = id }: the artifacts, with the accessories over
-- them. An artifact picked with its Look button goes over the accessory in its place until the look is turned off.
function Formulas.looks(data)
	local shown = Formulas.artifactLooks(data)
	for _, slot in GameConfig.AccessorySlots do
		local id = data.accessories and data.accessories.worn[slot.Name]
		if id and accessories[id] and not Formulas.lookCovers(data, slot) then
			shown[slot.Name] = id
			if slot.Replaces then
				shown[slot.Replaces] = nil
			end
		end
	end
	return shown
end

-- Shop --------------------------------------------------------------------------------------------------
-- data.passes holds what the player owns there as { [id] = true }, and data.party what the pets of the group give.

local shop, vacs = {}, {}
for _, item in GameConfig.Shop do
	shop[item.Id] = item
end
for _, item in GameConfig.MagnetPet do
	table.insert(vacs, item)
end
for _, item in GameConfig.Shop do
	if item.Radius then
		table.insert(vacs, item)
	end
end

function Formulas.getShopItem(id)
	return shop[id]
end

-- What some pets add up to: { [stat] = share }. ids is a list of shop item ids.
function Formulas.petTotals(ids)
	local total = {}
	for _, id in ids do
		for stat, amount in shop[id] and shop[id].Bonus or {} do
			total[stat] = (total[stat] or 0) + amount
		end
	end
	return total
end

-- Such a list in words, the damage first.
function Formulas.bonusText(bonus)
	local parts = {}
	for _, stat in GameConfig.PetStatOrder do
		if (bonus[stat] or 0) > 0 then
			table.insert(parts, string.format("+%d%% %s", bonus[stat] * 100 + 0.5, GameConfig.PetStats[stat]))
		end
	end
	return table.concat(parts, ", ")
end

-- What it does, in a few words.
function Formulas.shopText(item)
	if item.Kind == "Pet" then
		local reach = if item.Radius then string.format("Reach %d, %s. ", item.Radius, if item.Rate >= 60 then "all at once" else item.Rate .. " a second") else ""
		return reach .. (item.Text or Formulas.bonusText(item.Bonus))
	elseif item.Kind == "Vac" then
		return string.format("Reach %d, %s", item.Radius, if item.Rate >= 60 then "grabs all at once" else item.Rate .. " coins a second")
	elseif item.Kind == "Time" then
		return string.format("+%d seconds in boss fights", item.Seconds)
	end
	return "A look for you to wear"
end

function Formulas.petBonus(data, stat)
	return data.party and data.party[stat] or 0
end

-- The number of the player's vac pet with the longest reach, or 0 without one. Formulas.vac tells what that number stands
-- for. Pets that can vacuum only do it while they are out.
function Formulas.vacNumber(data)
	local best = data.magnet
	for number, item in vacs do
		local works = item.Id and data.passes[item.Id] and (item.Kind == "Vac" or table.find(data.shop.pets, item.Id))
		if works and (best == 0 or item.Radius > vacs[best].Radius) then
			best = number
		end
	end
	return best
end

function Formulas.vac(number)
	return vacs[number]
end

-- Whether a vac pet goes for a piece of money. offset leads from the player to it and heading is how the player moves, in
-- studs a second. A pet with Behind leaves what the player is about to run over, and sweeps up what is beside and behind.
function Formulas.vacWants(vac, offset, heading)
	offset, heading = offset * Vector3.new(1, 0, 1), heading * Vector3.new(1, 0, 1)
	if not vac.Behind or heading.Magnitude < 4 or offset.Magnitude < 0.1 then
		return true
	end
	return offset.Unit:Dot(heading.Unit) < 0.3
end

-- Seconds a boss fight may last for this player.
function Formulas.bossTime(data)
	local extra = 0
	for id in data.passes do
		extra = math.max(extra, shop[id] and shop[id].Seconds or 0)
	end
	return GameConfig.Boss.TimeLimit + extra
end

-- Login rewards -----------------------------------------------------------------------------------------

-- The day of the reward that comes next, what it is, and whether it can be claimed today. today is a day number (see today()).
function Formulas.nextLogin(login, today)
	local rules = GameConfig.Logins
	local day = login.claimed % #rules.Days + 1
	return day, Formulas.loginReward(login, day), today > login.last
end

function Formulas.loginReward(login, day)
	local rules = GameConfig.Logins
	local reward = rules.Days[day]
	return if reward.Kind == "Choice" and login.claimed >= #rules.Days then rules.Again else reward
end

-- The number of the day, the same everywhere in the world, and the seconds until the next one.
function Formulas.today()
	local now = math.floor(workspace:GetServerTimeNow())
	return now // 86400, 86400 - now % 86400
end

-- Strength ----------------------------------------------------------------------------------------------

-- What the player's own level gives the whole party: { Attack = a multiplier, and Crit, Speed, CritDamage and Cooldown =
-- what is added }.
local levelBonuses = { [0] = { Attack = 1, Crit = 0, Speed = 0, CritDamage = 0, Cooldown = 0 } }
-- The stat and amount that a number of breakpoints ends with. before is what came before it.
local function bonusStep(number, before)
	local rules = GameConfig.PlayerBonuses
	local step = rules.Cycle[(number - 1) % #rules.Cycle + 1]
	local stat, amount = step[1], step[2]
	if rules.Most[stat] and before[stat] + amount > rules.Most[stat] + 1e-6 then
		return rules.Cycle[1][1], rules.Cycle[1][2]
	end
	return stat, amount
end
function Formulas.levelBonuses(level)
	local count = level // GameConfig.PlayerBonuses.Every
	for number = #levelBonuses + 1, count do
		local before = levelBonuses[number - 1]
		local stat, amount = bonusStep(number, before)
		local after = table.clone(before)
		after[stat] = if stat == "Attack" then before.Attack * (1 + amount) else before[stat] + amount
		levelBonuses[number] = after
	end
	return levelBonuses[count]
end

-- The breakpoint after this level, and what it brings in words, such as "+5% crit chance".
function Formulas.nextLevelBonus(level)
	local every = GameConfig.PlayerBonuses.Every
	local number = level // every + 1
	local stat, amount = bonusStep(number, Formulas.levelBonuses(level))
	return number * every, string.format("+%d%% %s", amount * 100 + 0.5, Formulas.statName(stat))
end

-- owned is { level = training level, dupes = extra copies, evolved = times evolved, gear = { [slot name] = gear id } }
-- data is the player's data or the state sent to the menus: its level, perks and team matter here.
-- dps is against a single enemy, so it counts casts and ultimates but not the extra enemies that abilities hit.
function Formulas.companionStats(id, owned, data)
	local bonus = { Attack = 0, Crit = 0, Speed = 0, CritDamage = 0, Cooldown = 0 }
	local worn = Formulas.wornStars(owned, data)
	for slotName, gearId in owned.gear or {} do
		bonus[Formulas.getGear(gearId).Stat] += Formulas.gearValue(gearId, worn[slotName])
	end
	local base, own = GameConfig.BaseStats, Formulas.levelBonuses(data.level)
	local tempo, bond = Formulas.petBonus(data, "Tempo"), Formulas.bonds(data)
	local soldiers = Formulas.trait(id, "Soldiers")
	local ownCrit = math.min(1, base.Crit + bonus.Crit + own.Crit + (if soldiers then soldiers.Crit else 0))
	local star = GameConfig.Stars[Formulas.stars(owned.dupes)]
	local milestones = Formulas.milestones(id, owned.level)
	local stats = {
		attack = Formulas.baseAttack(id, owned)
			* GameConfig.Training.DamageGrowth ^ (owned.level - 1)
			* milestones.attack
			* (1 + (if star then star.Attack else 0))
			* (1 + GameConfig.DamagePerPlayerLevel * (data.level - 1))
			* own.Attack
			* Formulas.perk(data, "might")
			* (1 + Formulas.artifactBonus(data, "Might"))
			* (1 + Formulas.petBonus(data, "Might"))
			* (1 + teamBonus(data))
			* (1 + bond.Attack)
			* (1 + bonus.Attack),
		speed = base.Speed * (1 + bonus.Speed) * (1 + Formulas.perk(data, "haste")) * (1 + Formulas.artifactBonus(data, "Haste")) * (1 + Formulas.petBonus(data, "Haste")) * (1 + own.Speed) * (1 + bond.Speed) * (1 + tempo),
		tempo = tempo,
		crit = math.min(1, ownCrit + bond.Crit),
		ownCrit = ownCrit, -- without the help of others
		critDamage = base.CritDamage + bonus.CritDamage + own.CritDamage + bond.CritDamage, -- what a critical hit adds
		cooldown = math.min(bonus.Cooldown + own.Cooldown + Formulas.petBonus(data, "Focus") + bond.Cooldown, GameConfig.MostCooldown),
	}
	-- What the stars add. A wound lasts from one use of an ability to the next, or not quite.
	local power = Formulas.starPower(id, owned.dupes)
	local signature = power.signature
	stats.power = power
	local big, often = 0, math.huge
	local boost = 1
	local souls, rhythm, heat, shatter = Formulas.trait(id, "Souls"), Formulas.trait(id, "Rhythm"), Formulas.trait(id, "Heat"), Formulas.trait(id, "Shatter")
	local hunt, written = Formulas.trait(id, "Hunt"), if #(data.equipped or {}) > 1 then Formulas.trait(id, "Stars") else nil
	local pace = stats.speed * (if rhythm then 1 + rhythm.Most * rhythm.Power else 1) -- against one enemy it finds its full rhythm
	local reaping = if souls then 1 + souls.Most * souls.Power / 2 else 1 -- half of the souls, most of the time
	for index, ability in Formulas.timed(id, owned.level) do
		-- Attack speed does not hurry the ones that last.
		local every = Formulas.every(id, index, owned.level, stats.cooldown, stats.tempo)
		local again = if index == 2 and signature and signature.Kind == "Encore" then 1 + signature.Power else 1
		local lasts = if ability.Duration then pace else 1
		big += Formulas.fullPower(ability) * again * reaping / every / lasts
		if ability.Kind == "Cast" then
			-- What each of its strikes leaves behind.
			big += (ability.Waves or 1) * again / every * ((if heat then heat.Power / heat.Full else 0) + (if written then written.Power else 0))
		elseif ability.Kind == "Prison" and shatter then
			big += shatter.Power * math.min(stats.crit * 3, 1) * again / every / lasts
		end
		if ability.Kind ~= "Buff" then
			often = math.min(often, every)
		end
		if ability.Kind == "Buff" then
			boost += (ability.Self + ability.Power) * ability.Duration / every
		end
	end
	local echo, ultimate = Formulas.learned(id, "Echo", owned.level), Formulas.ability(id, 3, owned.level)
	local gauge = Formulas.trait(id, "Gauge")
	big += (if echo then echo.Power else 0) + (if gauge then gauge.Fill * gauge.Power else 0) + (if heat then heat.Power / heat.Full else 0)
	local kind = signature and signature.Kind
	local each = (if soldiers then soldiers.Basic else 1) + big * power.ability + (if kind == "Echo" then signature.Power else 0)
	local wait = if ultimate then Formulas.every(id, 3, owned.level, stats.cooldown, stats.tempo) else math.huge
	local perSecond = each * pace + (if ultimate then Formulas.ultimatePower(ultimate) * reaping * power.ability / wait else 0)
	boost += (if kind == "Rally" and ultimate then signature.Power * signature.Duration / wait else 0) + (if ultimate and ultimate.Might then ultimate.Might * ultimate.BuffTime / wait else 0)
	local wounds = GameConfig.Wounds
	local hurting = if kind == "Fester" then 1 else math.min(wounds.Seconds / often, 1)
	-- Its own mark on the enemy, for as much of the time as it lasts.
	local marked = math.min(wounds.ExposeSeconds / often, 1)
	local crit = math.min(1, stats.crit + (if power.mark and power.mark.stat == "Crit" then power.mark.share * marked else 0))
	local critDamage = stats.critDamage + (if power.mark and power.mark.stat == "CritDamage" then power.mark.share * marked else 0)
	stats.dps = stats.attack * (perSecond * (1 + crit * critDamage) + (if soldiers then stats.speed * crit * soldiers.Power * power.ability else 0) + power.wound / wounds.Seconds * hurting) * boost
		* (1 + math.min(power.expose + (if hunt then hunt.Power * hunt.Duration / wounds.ExposeSeconds else 0), wounds.MostExposed) * marked)
		* (if kind == "Execute" then 1 + signature.Below * signature.Power else 1)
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

-- The team damage that beats a zone's boss with a little time to spare.
function Formulas.recommendedDps(index)
	return Formulas.boss(index).health / (GameConfig.Boss.TimeLimit * GameConfig.RecommendedTime)
end

-- How much one attack fills a timed ability. Attack speed fills them faster, except those that last for a while.
function Formulas.chargePerAttack(id, index, level, speed, cooldown, tempo)
	local lasts = Formulas.abilities(id)[index].Duration
	return 1 / Formulas.every(id, index, level, cooldown, tempo) / (if lasts then speed else 1)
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

-- Everyone but one hero who wears a piece. Those off the team come first, and then the weakest, as they miss it the least.
function Formulas.wearers(data, gearId, except)
	local slotName, ids, dps = Formulas.getGear(gearId).Slot, {}, {}
	for id, owned in data.companions do
		if id ~= except and owned.gear and owned.gear[slotName] == gearId then
			table.insert(ids, id)
			dps[id] = Formulas.companionDps(id, owned, data)
		end
	end
	table.sort(ids, function(a, b)
		local busyA, busyB = table.find(data.equipped, a) ~= nil, table.find(data.equipped, b) ~= nil
		if busyA ~= busyB then
			return busyB
		end
		return if dps[a] == dps[b] then a < b else dps[a] < dps[b]
	end)
	return ids
end

-- The best copy left of one kind, or nil. With enough stars a lower rarity can be the better one. left is
-- { [gear id] = copies }.
local function bestCopy(data, kind, left)
	local id, value
	for _, rarity in GameConfig.GearRarities do
		local piece = kind.Id .. "_" .. rarity
		local worth = (left[piece] or 0) > 0 and Formulas.gearValue(piece, Formulas.gearStars(data, piece))
		if worth and (not value or worth > value) then
			id, value = piece, worth
		end
	end
	return id
end

-- Of all kinds for one slot of a hero, the piece that gives this hero the most damage.
local function bestPiece(data, member, slot, left)
	local choice, most
	for _, kind in GameConfig.GearKinds do
		local id = if kind.Slot == slot.Name then bestCopy(data, kind, left) else nil
		if id then
			local owned = data.companions[member]
			owned.gear[slot.Name] = id
			local dps = Formulas.companionDps(member, owned, data)
			owned.gear[slot.Name] = nil
			if not choice or dps > most then
				choice, most = id, dps
			end
		end
	end
	return choice
end

-- Swaps pieces of one hero for better ones out of what is left.
local function improve(data, member, left)
	local gear = data.companions[member].gear
	-- Twice, because the worth of a piece depends on the others.
	for _ = 1, 2 do
		for _, slot in GameConfig.GearSlots do
			if gear[slot.Name] then
				left[gear[slot.Name]] += 1
				gear[slot.Name] = nil
			end
			local id = bestPiece(data, member, slot, left)
			if id then
				left[id] -= 1
				gear[slot.Name] = id
			end
		end
	end
end

-- Swaps pieces of one hero two at a time, which finds pairs that are only worth it together.
local function improvePairs(data, member, left)
	local gear, owned = data.companions[member].gear, data.companions[member]
	local function put(slot, id)
		if gear[slot] then
			left[gear[slot]] += 1
		end
		if id then
			left[id] -= 1
		end
		gear[slot] = id
	end
	for index, first in GameConfig.GearSlots do
		for other = index + 1, #GameConfig.GearSlots do
			local second = GameConfig.GearSlots[other]
			local one, two, most = gear[first.Name], gear[second.Name], Formulas.companionDps(member, owned, data)
			for _, kind in GameConfig.GearKinds do
				if kind.Slot == first.Name then
					put(first.Name, nil)
					put(second.Name, nil)
					put(first.Name, bestCopy(data, kind, left))
					put(second.Name, bestPiece(data, member, second, left))
					local dps = Formulas.companionDps(member, owned, data)
					if dps > most then
						one, two, most = gear[first.Name], gear[second.Name], dps
					end
				end
			end
			put(first.Name, nil)
			put(second.Name, nil)
			put(first.Name, one)
			put(second.Name, two)
		end
	end
end

-- Puts the best of what is left on one hero, whose own gear must already be part of left or still on.
local function dress(data, member, left)
	local owned = data.companions[member]
	local function wear(gear)
		for _, id in owned.gear do
			left[id] += 1
		end
		for _, id in gear do
			left[id] -= 1
		end
		owned.gear = gear
	end
	-- Crit chance and crit damage are only worth it together, so two tries start from those and one from nothing.
	local best, most
	for _, wants in { {}, { "Crit", "CritDamage" }, { "CritDamage", "Crit" } } do
		wear({})
		for _, stat in wants do
			for _, kind in GameConfig.GearKinds do
				local id = if kind.Stat == stat and not owned.gear[kind.Slot] then bestCopy(data, kind, left) else nil
				if id then
					left[id] -= 1
					owned.gear[kind.Slot] = id
				end
			end
		end
		improve(data, member, left)
		improvePairs(data, member, left)
		local dps = Formulas.companionDps(member, owned, data)
		if not best or dps > most then
			best, most = table.clone(owned.gear), dps
		end
	end
	wear(best)
end

-- Gives one hero the best gear that no other hero wears. Returns whether that made it stronger.
function Formulas.equipBest(data, id)
	local owned = data.companions[id]
	local before, dps = table.clone(owned.gear or {}), Formulas.companionDps(id, owned, data)
	owned.gear = table.clone(before)
	local left = {}
	for piece in data.gear do
		left[piece] = Formulas.freeGear(piece, data.gear, data.companions)
	end
	dress(data, id, left)
	if Formulas.companionDps(id, owned, data) <= dps then
		owned.gear = before
		return false
	end
	return true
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
	local left = table.clone(data.gear)
	for _, member in team do
		dress(data, member, left)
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

	local trial = { level = data.level, perks = data.perks, artifacts = data.artifacts, equipped = data.equipped, gear = data.gear, gearFound = data.gearFound, companions = {} }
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

-- The same without one copy of the best piece of each kind, which another build may need. For recycling many at once.
function Formulas.recyclable(bannerName, data)
	local result = Formulas.spares(bannerName, data)
	for _, kind in if bannerName == "gear" then GameConfig.GearKinds else {} do
		local best = bestCopy(data, kind, data.gear)
		if best and result[best] == data.gear[best] then
			result[best] = if result[best] > 1 then result[best] - 1 else nil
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
		if other.Rarity == rarity and other.Kind == item.Kind then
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

-- zone is how far this run has come. bannerName is "companion", "gear" or "selector", and picked is the selector's hero.
function Formulas.rollPrice(tier, zone, bannerName, picked)
	local entry = GameConfig.Tiers[tier]
	local share = if bannerName == "gear" then GameConfig.GearPriceShare elseif bannerName == "selector" then GameConfig.Selector.Price[Formulas.getCompanion(picked).Rarity] else 1
	return math.floor(Formulas.zone(math.max(zone, entry.Zone)).RollPrice * entry.Price * share)
end

function Formulas.bannerItems(bannerName)
	return banners[bannerName].items
end

-- Exact percent chance of one item. This drives both the odds screen and Formulas.pick.
function Formulas.chance(bannerName, item, tier)
	return Formulas.odds(tier, bannerName)[item.Rarity] / banners[bannerName].perRarity[item.Rarity]
end

-- roll is a number in [0, 100). picked is the companion chosen on the selector banner, or nil on the others, and count is how
-- many rolls there have gone without it.
function Formulas.pick(bannerName, tier, roll, picked, count)
	local items = banners[bannerName].items
	local total = 0
	for _, item in items do
		total += if picked then Formulas.selectorChance(item, tier, picked, count) else Formulas.chance(bannerName, item, tier)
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

-- The tier the selector rolls at: the one asked for if the player has opened it, or else the best this run has reached.
-- It is never below the first one with companions of the picked rarity.
function Formulas.selectorTier(data, wanted)
	local tier = math.min(wanted or Formulas.tierFor(data.zone), Formulas.tierFor(data.best))
	local star = Formulas.getCompanion(data.picked)
	return if star then math.max(tier, Formulas.tierWith(star.Rarity)) else tier
end

-- How many rolls without the picked companion it takes before its chance starts to rise.
function Formulas.riseFrom(rarity)
	return math.floor(GameConfig.Selector.Pity[rarity] * GameConfig.Selector.RiseFrom + 0.5)
end

-- Exact percent chance of one companion on the next roll while another (or itself) is picked, after count rolls without
-- it. Nobody else of that rarity comes, and the other rarities share what is left in the usual proportions.
function Formulas.selectorChance(item, tier, picked, count)
	local rules, star, odds = GameConfig.Selector, Formulas.getCompanion(picked), Formulas.odds(tier)
	local pity, rise = rules.Pity[star.Rarity], Formulas.riseFrom(star.Rarity)
	local raised = rules.Base[star.Rarity] + odds[star.Rarity]
	count = count or 0
	if count + 1 >= pity then
		raised = 100
	elseif count >= rise then
		raised += rules.Rise[star.Rarity] * (count + 1 - rise) / (pity - rise)
	end
	if item.Rarity == star.Rarity then
		return if item.Id == star.Id then raised else 0
	end
	return Formulas.chance("companion", item, tier) * (100 - raised) / (100 - odds[star.Rarity])
end

-- Whether someone with a golden ticket may pick this companion: any that the best tier has.
function Formulas.canPickGolden(id, tickets)
	return tickets > 0 and Formulas.canPick(id, #GameConfig.Tiers)
end

-- The first tier whose odds hold this rarity.
function Formulas.tierWith(rarity)
	for index, tier in GameConfig.Tiers do
		if tier.Odds[if rarity == "Mythic" then "Ultimate" else rarity] > 0 then
			return index
		end
	end
	return nil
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
