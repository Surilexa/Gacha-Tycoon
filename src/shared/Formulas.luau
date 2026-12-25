-- Pure game maths, shared by the server (which decides) and the client (which only displays).
local GameConfig = require(script.Parent.GameConfig)
local OutfitLibrary = require(script.Parent.OutfitLibrary)

local Formulas = {}

-- The two gacha banners. Both use the same rarity odds. Companions of a season are not on them.
local banners = {
	companion = { items = {}, byId = {}, perRarity = {} },
	gear = { items = GameConfig.Gear, byId = {}, perRarity = {} },
}
local seasonal = {} -- [season] = the companions that only come in it
for _, companion in GameConfig.Companions do
	if companion.Season then
		seasonal[companion.Season] = seasonal[companion.Season] or {}
		table.insert(seasonal[companion.Season], companion)
	else
		table.insert(banners.companion.items, companion)
	end
end
for _, banner in banners do
	for _, item in banner.items do
		banner.byId[item.Id] = item
		banner.perRarity[item.Rarity] = (banner.perRarity[item.Rarity] or 0) + 1
	end
end

for _, companions in seasonal do
	for _, companion in companions do
		banners.companion.byId[companion.Id] = companion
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

-- The powers in GameConfig.StarPowers that a companion has with this many copies. With kind, only those of that kind.
function Formulas.starPowers(id, dupes, kind)
	local list = {}
	for number, power in GameConfig.StarPowers[Formulas.getCompanion(id).Id] or {} do
		if number <= Formulas.stars(dupes or 0) and (not kind or power.Kind == kind) then
			table.insert(list, power)
		end
	end
	return list
end

-- An ability with what the companion's star powers change about it, or nil if there is none with that number.
local tunedCache = {}
function Formulas.tuned(id, index, dupes)
	local ability = Formulas.abilities(id)[index]
	local tunes = if ability and (dupes or 0) > 0 then Formulas.starPowers(id, dupes, "Tune") else {}
	if #tunes == 0 then
		return ability
	end
	local key = Formulas.getCompanion(id).Id .. ":" .. index .. ":" .. Formulas.stars(dupes)
	if not tunedCache[key] then
		local copy = table.clone(ability)
		for _, tune in tunes do
			for stat, amount in if tune.Of == index then tune.Add else {} do
				copy[stat] += amount
			end
			for stat, factor in if tune.Of == index then tune.Times else {} do
				copy[stat] *= factor
			end
		end
		tunedCache[key] = copy
	end
	return tunedCache[key]
end

-- What makes a companion special (numbers 7 and 8 in GameConfig.Abilities) and its number, or nil. With kind, only one of that kind.
-- dupes is only needed for its numbers with the star powers.
function Formulas.trait(id, kind, dupes)
	for index = 7, 8 do
		local trait = Formulas.tuned(id, index, dupes)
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

-- What the Bonds and star powers of the companions on this team give every hero on it, as { [stat] = share }, and a list with who gives it:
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
		for _, power in if owned then Formulas.starPowers(id, owned.dupes, "Team") else {} do
			for stat, share in power.Stats do
				total[stat] += share
				table.insert(givers, { id = id, stat = stat, share = share })
			end
		end
	end
	return total, givers
end

-- What the stars add to a companion's abilities: { ability = what their damage is multiplied by, wound, expose, kind = the wound
-- in GameConfig.Wounds.Kinds, mark = { stat, share } when its Mark is about crits, signature = its own star power, or nil until
-- it has every star, debuffs = the Debuffs among its star powers, executes = what makes it hit weak enemies harder }.
function Formulas.starPower(id, dupes)
	local star, companion = GameConfig.Stars[Formulas.stars(dupes)], Formulas.getCompanion(id)
	local kit = GameConfig.StarKits[companion.Id] or GameConfig.StarKits[companion.Class]
	local mark = Formulas.trait(id, "Mark")
	local marked = if mark then mark.Power + mark.Star * Formulas.stars(dupes) else 0
	local weakens, inflicts = mark ~= nil and mark.Stat == "Damage", Formulas.trait(id, "Inflict")
	local signature, executes = if star and star.Signature then kit.Signature else nil, Formulas.starPowers(id, dupes, "Execute")
	if signature and signature.Kind == "Execute" then
		table.insert(executes, signature)
	end
	return {
		ability = 1 + (if star then star.Ability else 0),
		wound = (if star then star.Wound else 0) + (if inflicts then inflicts.Power else 0),
		expose = (if star then star.Expose else 0) + (if weakens then marked else 0),
		mark = if mark and not weakens then { stat = mark.Stat, share = marked } else nil,
		kind = kit.Wound,
		signature = signature,
		debuffs = Formulas.starPowers(id, dupes, "Debuff"),
		executes = executes,
	}
end

-- wound is the kind of wound the hero causes, from GameConfig.Wounds.Kinds, and first the name of its first big ability.
function Formulas.signatureText(signature, wound, first)
	local power = math.floor((signature.Power or 0) * 100 + 0.5)
	if signature.Kind == "Encore" then
		return string.format("%s casts twice, the second time for %d%% damage", first, power)
	elseif signature.Kind == "Echo" then
		return string.format("Attacks hit a second time for %d%% damage", power)
	elseif signature.Kind == "Execute" then
		return string.format("Execute: Deals %d%% more damage to enemies below %d%% health", power, signature.Below * 100 + 0.5)
	elseif signature.Kind == "Rally" then
		return string.format("The ultimate grants your group %d%% more damage for %ds", power, signature.Duration)
	end
	return "Normal attacks also " .. wound.Text
end

function Formulas.statName(stat)
	return if stat == "Cooldown" then "cooldown reduction" else GameConfig.GearStats[stat]
end

-- What a Mark does to an enemy, in words.
function Formulas.markText(mark, share)
	return string.format("inflict a %d%% %s debuff", share * 100 + 0.5, mark.Keyword or GameConfig.MarkWords[mark.Stat])
end

-- Some stats and their shares as "20% attack, 10% crit chance and 10% cooldown reduction".
local function statList(stats)
	local parts = {}
	for _, stat in { "Attack", "Speed", "Haste", "Crit", "CritDamage", "Cooldown" } do
		if stats[stat] then
			table.insert(parts, string.format("%d%% %s", stats[stat] * 100 + 0.5, if stat == "Haste" then "attack speed" else Formulas.statName(stat)))
		end
	end
	local last = table.remove(parts)
	return if #parts > 0 then table.concat(parts, ", ") .. " and " .. last else last
end

local function percent(share)
	return string.format("%d%%", share * 100 + 0.5)
end

-- What a Tune does to one ability, in words. ability is how it was and after how it is now.
local function tuneText(power, ability, after)
	local add, times, kind = power.Add, power.Times, ability.Kind
	if kind == "Heat" then
		if add.Full then
			return string.format("%s %s at %d %s instead of %d", ability.Keyword, if ability.Keyword == "Heat" then "explodes" else "bursts", after.Full, if ability.Keyword == "Heat" then "Heat" else "petals", ability.Full)
		end
		return string.format("%s deals %s damage instead of %s and hits %d more enemies", ability.Keyword, percent(after.Power), percent(ability.Power), add.Targets)
	elseif kind == "Shatter" then
		return string.format("Shatter deals %s damage instead of %s", percent(after.Power), percent(ability.Power))
	elseif kind == "Souls" then
		return string.format("Each Soul grants +%s damage instead of +%s", percent(after.Power), percent(ability.Power))
	elseif kind == "Orders" then
		return string.format("An Order grants %s more damage instead of %s", percent(after.Power), percent(ability.Power))
	elseif kind == "Rhythm" then
		return string.format("Rhythm grants up to %s attack speed instead of %s", percent(after.Power * after.Most), percent(ability.Power * ability.Most))
	elseif kind == "Stars" then
		if add.Most then
			return string.format("A Constellation holds up to %d stars instead of %d", after.Most, ability.Most)
		end
		return string.format("Constellation stars deal %s damage instead of %s", percent(after.Power), percent(ability.Power))
	elseif kind == "Hunt" then
		return string.format("Prey takes %s more damage instead of %s", percent(after.Power), percent(ability.Power))
	elseif kind == "Threads" then
		return string.format("Threaded enemies share %s of the damage they take instead of %s", percent(after.Power), percent(ability.Power))
	elseif kind == "Soldiers" then
		return string.format("Each Sand Soldier deals %s damage instead of %s", percent(after.Power), percent(ability.Power))
	elseif kind == "Gauge" then
		return string.format("%s builds %s faster", ability.Keyword, percent(add.Fill / ability.Fill))
	elseif kind == "Buff" then
		if after.Self == after.Power then
			return string.format("%s grants %s more damage instead of %s", ability.Name, percent(after.Power), percent(ability.Power))
		end
		return string.format("%s now grants the group %s more damage, and the hero %s", ability.Name, percent(after.Power), percent(after.Self))
	end
	local parts = {}
	if add.Targets then
		table.insert(parts, string.format("hits %d more enemies", add.Targets))
	end
	if add.Waves then
		table.insert(parts, string.format("strikes %d more times", add.Waves))
	end
	if add.Strikes then
		table.insert(parts, string.format("strikes %d more times", add.Strikes))
	end
	if add.Suns then
		table.insert(parts, string.format("launches %d more suns", add.Suns))
	end
	if times.Power then
		table.insert(parts, string.format("deals %s more damage", percent(times.Power - 1)))
	end
	if times.Every then
		table.insert(parts, string.format("has a %s shorter cooldown", percent(1 - times.Every)))
	end
	local last = table.remove(parts)
	return ability.Name .. " " .. (if #parts > 0 then table.concat(parts, ", ") .. " and " .. last else last)
end

-- One of a hero's star powers in words, for the star with this number.
function Formulas.starPowerText(id, power, number)
	local before = GameConfig.Stars[number - 1]
	local ability = power.Of and Formulas.tuned(id, power.Of, if before then before.Copies else 0)
	if power.Kind == "Team" then
		return "Your team gains " .. statList(power.Stats)
	elseif power.Kind == "Own" then
		return "Gains " .. statList(power.Stats)
	elseif power.Kind == "Rally" then
		return string.format(if ability.Kind == "Gauge" then "When %s is full, your group gains %s for %ds" else "%s grants your group %s for %ds", ability.Name, statList(power), power.Duration)
	elseif power.Kind == "Recharge" then
		return string.format("%s %s", ability.Name, if power.Team then string.format(if power.Share < 1 then "restores %d%% of the cooldown of your team's big abilities" else "resets the cooldown of your team's big abilities", power.Share * 100 + 0.5) else "resets the cooldown of all big abilities")
	elseif power.Kind == "Reap" then
		return string.format("Each enemy your team kills reduces the ultimate's cooldown by %gs", power.Seconds)
	elseif power.Kind == "Debuff" then
		return string.format("Abilities also inflict a %s %s debuff for %ds", percent(power.Power), GameConfig.MarkWords[power.Stat], GameConfig.Wounds.ExposeSeconds)
	elseif power.Kind == "Held" then
		return string.format("%s enemies suffer a %s Exposed debuff", power.Keyword, percent(power.Power))
	elseif power.Kind == "Execute" then
		return string.format("Execute: Deals %s more damage to enemies below %s health", percent(power.Power), percent(power.Below))
	elseif power.Kind == "Twice" then
		return string.format("%s casts twice, the second time for %s damage", ability.Name, percent(power.Power))
	elseif power.Kind == "Learn" then
		return "New ability. " .. Formulas.abilityText(ability)
	end
	return tuneText(power, ability, Formulas.tuned(id, power.Of, GameConfig.Stars[number].Copies))
end

-- What one star brings on top of the one before, as a list of { title, detail }.
function Formulas.starSteps(id, number)
	local star, before = GameConfig.Stars[number], GameConfig.Stars[number - 1] or { Attack = 0, Ability = 0, Wound = 0, Expose = 0 }
	local companion, wounds = Formulas.getCompanion(id), GameConfig.Wounds
	local kit = GameConfig.StarKits[companion.Id] or GameConfig.StarKits[companion.Class]
	local kind = wounds.Kinds[kit.Wound]
	local steps, special = {}, (GameConfig.StarPowers[companion.Id] or {})[number]
	if special then
		table.insert(steps, { special.Name, Formulas.starPowerText(id, special, number) })
	elseif star.Signature then
		table.insert(steps, { kit.Signature.Name, Formulas.signatureText(kit.Signature, kind, Formulas.abilities(id)[2].Name) })
	end
	table.insert(steps, { "Power", string.format("Attack +%d%%, ability damage +%d%%", star.Attack * 100 + 0.5, star.Ability * 100 + 0.5) })
	if star.Wound > before.Wound then
		table.insert(steps, { kind.Keyword, string.format("%s Abilities %s, dealing %d%% of attack over %ds", kind.Icon, kind.Text, Formulas.starPower(id, star.Copies).wound * 100 + 0.5, wounds.Seconds) })
	end
	if star.Expose > before.Expose then
		table.insert(steps, { "Exposed", string.format("%s Abilities inflict a %d%% Exposed debuff for %ds", wounds.ExposeIcon, star.Expose * 100 + 0.5, wounds.ExposeSeconds) })
	end
	local trait = Formulas.trait(id)
	if trait and trait.Kind == "Bond" then
		table.insert(steps, { trait.Name, string.format("Your team gains %d%% %s", trait.Power * number * 100 + 0.5, Formulas.statName(trait.Stat)) })
	elseif trait and trait.Kind == "Mark" then
		table.insert(steps, { trait.Name, string.format("Abilities %s", Formulas.markText(trait, trait.Power + trait.Star * number)) })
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

-- The level at which a companion learns one of its abilities. An evolved one keeps the levels it started with.
function Formulas.abilityLevel(id, index)
	return index == 3 and GameConfig.UltimateLevels[Formulas.getCompanion(id).Rarity] or GameConfig.AbilityLevels[index]
end

-- One of a companion's abilities by its number (GameConfig.AbilityLevels), or nil while its level is too low or it has none.
-- dupes is for what its stars change about them.
function Formulas.ability(id, index, level, dupes)
	return if level >= Formulas.abilityLevel(id, index) then Formulas.tuned(id, index, dupes) else nil
end

-- The ability of one kind that a companion has learned, such as its Echo.
function Formulas.learned(id, kind, level, dupes)
	for index in GameConfig.AbilityLevels do
		local ability = Formulas.ability(id, index, level, dupes)
		if ability and ability.Kind == kind then
			return ability
		end
	end
	return nil
end

-- The big abilities a companion uses by itself every few seconds, as { [number] = ability }.
function Formulas.timed(id, level, dupes)
	local result = {}
	for index in GameConfig.AbilityLevels do
		local ability = index ~= 3 and Formulas.ability(id, index, level, dupes)
		if ability and ability.Every then
			result[index] = ability
		end
	end
	for _, power in Formulas.starPowers(id, dupes, "Learn") do
		result[power.Of] = Formulas.abilities(id)[power.Of]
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
function Formulas.every(id, index, level, cooldown, tempo, dupes)
	local bonus, ability = Formulas.milestones(id, level), Formulas.tuned(id, index, dupes)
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
		local first, second = Formulas.abilityLevel(id, a), Formulas.abilityLevel(id, b)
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
	local wait = ability.Every and string.format("Every %ss, ", (string.format("%.1f", every or ability.Every):gsub("%.0$", "")))
	if ability.Kind == "Ultimate" then
		return wait .. (if ability.Freezes then string.format("freezes all enemies for %d%% damage, then ", ability.CutPower * 100 + 0.5) elseif ability.Cuts then string.format("slashes all enemies %d times for %d%% damage each, then ", ability.Cuts, ability.CutPower * 100 + 0.5) else "") .. string.format("deals %d%% damage to all enemies", power)
			.. (if ability.WavePower == ability.Power and ability.Waves then string.format(" every %gs, %d times", ability.Gap, ability.Waves + 1) elseif ability.Waves then string.format(", then hits %s %d more times for %d%% damage each", if ability.Lingers then "them" else "survivors", ability.Waves, ability.WavePower * 100 + 0.5) else "")
			.. (if ability.Suns then string.format(", then launches %d suns for %d%% damage each, prioritizing your target", ability.Suns, ability.SunPower * 100 + 0.5) else "")
			.. (if ability.Haste then string.format(". Your group gains %d%% attack speed, %d%% attack and %d%% combat speed for %ds", ability.Haste * 100 + 0.5, ability.Might * 100 + 0.5, ability.Tempo * 100 + 0.5, ability.BuffTime) else "")
	elseif ability.Kind == "Bond" then
		return string.format("Your team gains %d%% %s per star", power, Formulas.statName(ability.Stat))
	elseif ability.Kind == "Mark" then
		return string.format("Abilities %s for %ds. +%d%% per star", Formulas.markText(ability, ability.Power), GameConfig.Wounds.ExposeSeconds, ability.Star * 100 + 0.5)
	elseif ability.Kind == "Inflict" then
		return string.format("Abilities %s, dealing %d%% of attack over %ds. Increases with stars", GameConfig.Wounds.Kinds[ability.Wound].Text, power, GameConfig.Wounds.Seconds)
	elseif ability.Kind == "Soldiers" then
		return string.format("+%d%% crit chance. Critical hits summon a Sand Soldier that deals %d%% damage. Normal attacks deal %d%% damage", ability.Crit * 100 + 0.5, power, ability.Basic * 100 + 0.5)
	elseif ability.Kind == "Gauge" then
		return string.format("Attacks build %s. At full, the next attack deals %d%% damage to %d enemies", ability.Keyword, power, ability.Targets + 1)
	elseif ability.Kind == "Heat" then
		return string.format(if ability.Keyword == "Heat" then "Hits build Heat. At %d Heat, the enemy explodes for %d%% damage to %d enemies" else "Hits build " .. ability.Keyword .. ". At %d petals, it bursts for %d%% damage to %d enemies", ability.Full, power, ability.Targets + 1)
	elseif ability.Kind == "Souls" then
		return string.format("Gain a Soul for each enemy your team kills, up to %d. The next big ability consumes them for +%d%% damage each", ability.Most, power)
	elseif ability.Kind == "Rhythm" then
		return string.format("Attacks on the same enemy build Rhythm, granting %d%% attack speed each, up to %d%%", power, ability.Most * power)
	elseif ability.Kind == "Threads" then
		return string.format("Abilities leave enemies Threaded for %ds, sharing %d%% of the damage they take", ability.Duration, power)
	elseif ability.Kind == "Hunt" then
		return string.format("Dread Howl turns its target into Prey for %ds, making it take %d%% more damage", ability.Duration, power)
	elseif ability.Kind == "Shatter" then
		return string.format("Critical hits Shatter Frozen enemies for %d%% damage", power)
	elseif ability.Kind == "Stars" then
		return string.format("Abilities add up to %d stars to an enemy's Constellation. Hits from other heroes consume a star to deal %d%% damage", ability.Most, power)
	elseif ability.Kind == "Orders" then
		return string.format("Broadside gives your strongest other hero an Order, granting %d%% more damage on their next big ability", power)
	elseif ability.Kind == "Cull" then
		return string.format("Enemies hit below %d%% health are Culled", ability.Below * 100 + 0.5)
	elseif ability.Kind == "Spread" then
		return string.format("Ignite Spreads to a nearby enemy, up to %d times", ability.Hops)
	elseif ability.Kind == "Cast" then
		return wait .. string.format("deals %d%% damage to %d enemies", power, ability.Targets + 1) .. (if ability.Waves then string.format(", repeating up to %d times", ability.Waves) else "")
	elseif ability.Kind == "Prison" then
		local state = if ability.Pull then "pulled into Stasis" elseif ability.Keyword then "held in " .. ability.Keyword elseif ability.Break then "Frozen" else "Bound"
		local text = string.format("up to %d enemies are %s for %gs, taking %d%% damage", ability.Targets + 1, state, ability.Duration, power)
		if ability.Burn then
			text ..= string.format(" plus %d%% per second", ability.Burn / ability.Tick * 100 + 0.5)
		end
		return wait .. text .. (if ability.Break then string.format(", then %d%% when it ends", ability.Break * 100 + 0.5) else "")
	elseif ability.Kind == "Flicker" then
		return wait .. string.format("strikes %s %d times for %d%% damage each, prioritizing your target", if ability.Anywhere then "enemies across the arena" else "nearby enemies", ability.Strikes, power)
	elseif ability.Kind == "Storm" then
		return wait .. string.format("hits nearby enemies %d times over %ds for %d%% damage each", math.floor(ability.Duration / ability.Tick + 0.5), ability.Duration, power) .. (if ability.Anywhere then ", blinking across the arena and prioritizing your target" else "")
	elseif ability.Kind == "Buff" then
		if ability.Haste then
			return wait .. string.format("grants your group %d%% attack, %d%% attack speed and %d%% crit damage for %ds", power, ability.Haste * 100 + 0.5, ability.CritDamage * 100 + 0.5, ability.Duration)
		end
		return wait .. string.format("gains %d%% more damage and grants the group %d%% more damage for %ds", ability.Self * 100 + 0.5, power, ability.Duration)
	elseif ability.Kind == "Echo" then
		return string.format("A spirit joins each attack, dealing %d%% damage", power)
	elseif ability.Kind == "Blessing" then
		return string.format("Your group deals %d%% more damage", power) .. (if ability.Held then string.format(". Enemies in %s suffer a %d%% Exposed debuff", ability.Keyword, ability.Held * 100 + 0.5) else "")
	elseif ability.Kind == "Chain" then
		return string.format("Attacks chain to %d more enemies for %d%% damage", ability.Targets, power)
	end
	return string.format("Attacks hit %d more enemies for %d%% damage", ability.Targets, power)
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

-- Outfit pieces -----------------------------------------------------------------------------------------

local accessories, sets = {}, {} -- sets is [set id] = { set, pieces }
for _, set in GameConfig.Sets do
	sets[set.Id] = { set = set, pieces = {} }
end
for _, accessory in GameConfig.Accessories do
	accessories[accessory.Id] = accessory
	if accessory.Set then
		table.insert(sets[accessory.Set].pieces, accessory)
	end
end

-- Nil for an unknown piece, and for one whose meshes are not in the place.
function Formulas.getAccessory(id)
	return if accessories[id] and OutfitLibrary.ready(id) then accessories[id] else nil
end

-- Every accessory, the rarest first and in the order of the config within a rarity.
local byRarity = table.clone(GameConfig.Accessories)
table.sort(byRarity, function(a, b)
	local first, second = Formulas.rank(a.Rarity), Formulas.rank(b.Rarity)
	return if first == second then table.find(GameConfig.Accessories, a) < table.find(GameConfig.Accessories, b) else first > second
end)
function Formulas.accessoriesByRarity()
	local ready = {}
	for _, accessory in byRarity do
		if OutfitLibrary.ready(accessory.Id) then
			table.insert(ready, accessory)
		end
	end
	return ready
end

-- The dust a player can spend on outfit pieces: what they found and what they bought.
function Formulas.outfitDust(data)
	return data.dust + data.boughtDust
end

-- What one costs in dust.
function Formulas.accessoryPrice(id)
	return GameConfig.Chests.Price[accessories[id].Rarity]
end

-- Whether a piece is one of those that drop more rarely: hairstyles and the clothes that are drawn as meshes, like all in sets.
function Formulas.isSpecialPiece(accessory)
	return OutfitLibrary.meshes(accessory.Id) ~= nil
end

-- Pieces from a season pass are not sold and not found.
local function chestShare(accessory)
	return if accessory.Season then 0 else GameConfig.Chests.Odds[accessory.Rarity] * (if Formulas.isSpecialPiece(accessory) then GameConfig.Chests.SetShare else 1)
end

local function chestShares()
	local total = 0
	for _, accessory in Formulas.accessoriesByRarity() do
		total += chestShare(accessory)
	end
	return total
end

-- The percent chance of one accessory in a chest.
function Formulas.accessoryChance(id)
	return chestShare(accessories[id]) / chestShares() * 100
end

-- roll is a number in [0, 100).
function Formulas.pickAccessory(roll)
	local all, total, last = chestShares(), 0, nil
	for _, accessory in GameConfig.Accessories do
		if not accessory.Season and OutfitLibrary.ready(accessory.Id) then
			total += chestShare(accessory) / all * 100
			last = accessory.Id
			if roll < total then
				break
			end
		end
	end
	return last
end

-- An outfit set and a list of its pieces. Nil for an unknown one, and for one whose meshes are not in the place.
function Formulas.getSet(id)
	local entry = sets[id]
	for _, piece in if entry then entry.pieces else {} do
		if not OutfitLibrary.ready(piece.Id) then
			return nil
		end
	end
	if entry then
		return entry.set, entry.pieces
	end
	return nil
end

-- What the rest of a set costs in dust, what the same pieces cost one by one, and how many of them the player has.
function Formulas.setPrice(data, id)
	local set, pieces = Formulas.getSet(id)
	local all, missing, owned = 0, 0, 0
	for _, piece in pieces do
		local price = Formulas.accessoryPrice(piece.Id)
		all += price
		if data.accessories.owned[piece.Id] then
			owned += 1
		else
			missing += price
		end
	end
	return math.ceil(set.Dust * missing / all / 10) * 10, missing, owned
end

-- What shows on the character, as { [slot name] = id }.
function Formulas.looks(data)
	local shown = {}
	for _, slot in GameConfig.AccessorySlots do
		local id = data.accessories.worn[slot.Name]
		shown[slot.Name] = if id and Formulas.getAccessory(id) then id else nil
	end
	return shown
end

-- What players read for one of the slots.
function Formulas.slotLabel(name)
	for _, slot in GameConfig.AccessorySlots do
		if slot.Name == name then
			return slot.Label or name
		end
	end
	return name
end

-- Upgrades ----------------------------------------------------------------------------------------------
-- data.upgrades holds how many levels of each the player has bought, as { [id] = level }.

local upgrades = {}
for _, upgrade in GameConfig.Upgrades do
	upgrades[upgrade.Id] = upgrade
end

function Formulas.getUpgrade(id)
	return upgrades[id]
end

-- What an upgrade gives at a level, or at the player's own when it is left out.
function Formulas.upgrade(data, id, level)
	level = level or data.upgrades[id] or 0
	return if level == 0 then upgrades[id].Start else upgrades[id].Levels[level].Value
end

-- Whether the player has come far enough for a step of an upgrade, a slot or a pet that is sold for cash.
function Formulas.reachedZone(data, step)
	return data.best >= step.Zone
end

-- How close the player has to be to money to pick it up themselves, in studs.
function Formulas.pickupRadius(data)
	return GameConfig.WalkPickupRadius * (1 + Formulas.upgrade(data, "pickup"))
end

-- Golden tickets for beating the boss of a zone. data is the player's: a boss they have beaten before gives fewer.
function Formulas.bossTickets(zone, data)
	if data.beaten[tostring(zone)] then
		return GameConfig.BossTickets.Again
	end
	return GameConfig.BossTickets.PerTier * Formulas.tierFor(zone)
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

-- How much such a list multiplies a hero's damage, at the very most.
local HITS = { "Might", "Haste", "Tempo", "Focus" }
function Formulas.petDamage(total)
	local times = 1
	for _, stat in HITS do
		times *= 1 + (total[stat] or 0)
	end
	return times
end

-- The same list with everything that adds damage lowered by one share, so that it stays within MostPetDamage.
function Formulas.limitPets(total)
	local limited = table.clone(total)
	if Formulas.petDamage(total) <= GameConfig.MostPetDamage then
		return limited
	end
	local low, high = 0, 1
	for _ = 1, 30 do
		local share = (low + high) / 2
		for _, stat in HITS do
			limited[stat] = (total[stat] or 0) * share
		end
		if Formulas.petDamage(limited) > GameConfig.MostPetDamage then
			high = share
		else
			low = share
		end
	end
	return limited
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

-- How fast fights run for the game speed this player picked, where 1 is full speed.
function Formulas.pace(data)
	local speed = data.settings.speed
	return GameConfig.Speed.Base * (if table.find(GameConfig.Speed.Choices, speed) then speed else 1)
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

-- Season pass --------------------------------------------------------------------------------------------
-- data.season is { id, points, free, pass = up to which tier each row was collected, bought, day, base, done }. base holds the counters as
-- they were when the day began, and done the missions of that day that are finished.

-- The season that runs, and how many seconds are left of it. 0 means that it is over.
function Formulas.season()
	local season = GameConfig.Seasons[#GameConfig.Seasons]
	return season, math.max(season.Ends - math.floor(workspace:GetServerTimeNow()), 0)
end

-- The tier someone has reached, and their points towards the next one.
function Formulas.seasonTier(season, points)
	local tier = math.min(points // season.TierPoints, #season.Rewards)
	return tier, points - tier * season.TierPoints
end

-- The rewards that wait to be collected, as a list of { tier, row = "Free" or "Pass", reward }.
function Formulas.seasonWaiting(season, mine)
	local waiting = {}
	local tier = Formulas.seasonTier(season, mine.points)
	for index, rewards in season.Rewards do
		if index <= tier and index > mine.free then
			table.insert(waiting, { tier = index, row = "Free", reward = rewards.Free })
		end
		if index <= tier and index > mine.pass and mine.bought then
			table.insert(waiting, { tier = index, row = "Pass", reward = rewards.Pass })
		end
	end
	return waiting
end

-- The missions of a day. The first in the list always comes, and the others take turns.
function Formulas.missions(day)
	local list = GameConfig.Missions.List
	local result = { list[1] }
	for index = 1, GameConfig.Missions.Count - 1 do
		table.insert(result, list[2 + (day * (GameConfig.Missions.Count - 1) + index) % (#list - 1)])
	end
	return result
end

-- How far a mission of today is.
function Formulas.missionProgress(data, mission)
	return math.clamp((data.stats[mission.Stat] or 0) - (data.season.base[mission.Stat] or 0), 0, mission.Need)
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

-- How much more damage a companion makes enemies take for as long as it holds them in place.
function Formulas.heldPower(id, level, dupes)
	local blessing, total = Formulas.learned(id, "Blessing", level), 0
	for _, power in Formulas.starPowers(id, dupes, "Held") do
		total += power.Power
	end
	return total + (if blessing and blessing.Held then blessing.Held else 0)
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
	local soldiers = Formulas.trait(id, "Soldiers", owned.dupes)
	for _, power in Formulas.starPowers(id, owned.dupes, "Own") do
		for stat, share in power.Stats do
			bonus[stat] += share
		end
	end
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
			* (1 + Formulas.petBonus(data, "Might"))
			* (1 + teamBonus(data))
			* (1 + bond.Attack)
			* (1 + bonus.Attack),
		speed = base.Speed * (1 + bonus.Speed) * (1 + Formulas.perk(data, "haste")) * (1 + Formulas.petBonus(data, "Haste")) * (1 + own.Speed) * (1 + bond.Speed) * (1 + tempo),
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
	local function trait(kind)
		return Formulas.trait(id, kind, owned.dupes)
	end
	local souls, rhythm, heat, shatter = trait("Souls"), trait("Rhythm"), trait("Heat"), trait("Shatter")
	local hunt, written = trait("Hunt"), if #(data.equipped or {}) > 1 then trait("Stars") else nil
	local twice, stunned = Formulas.starPowers(id, owned.dupes, "Twice")[1], Formulas.heldPower(id, owned.level, owned.dupes)
	local heldFor, rallied = 0, 0 -- how much of the time it holds an enemy, and what its rallies add to its damage
	local pace = stats.speed * (if rhythm then 1 + rhythm.Most * rhythm.Power else 1) -- against one enemy it finds its full rhythm
	local reaping = if souls then 1 + souls.Most * souls.Power / 2 else 1 -- half of the souls, most of the time
	local critGift = 0
	local function rally(index, every)
		for _, power in Formulas.starPowers(id, owned.dupes, "Rally") do
			if power.Of == index then
				local share = math.min(power.Duration / every, 1)
				rallied += ((power.Attack or 0) + (power.Haste or 0)) * share
				critGift += (power.CritDamage or 0) * share
			end
		end
	end
	for index, ability in Formulas.timed(id, owned.level, owned.dupes) do
		-- Attack speed does not hurry the ones that last.
		local every = Formulas.every(id, index, owned.level, stats.cooldown, stats.tempo, owned.dupes)
		local again = 1 + (if index == 2 and signature and signature.Kind == "Encore" then signature.Power else 0) + (if twice and twice.Of == index then twice.Power else 0)
		rally(index, every)
		if ability.Kind == "Prison" then
			heldFor = math.min(heldFor + ability.Duration / every, 1)
		end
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
			boost += (if ability.Haste then ability.Self + ability.Haste else ability.Self + ability.Power) * ability.Duration / every
			critGift += (ability.CritDamage or 0) * ability.Duration / every
		end
	end
	local echo, ultimate = Formulas.learned(id, "Echo", owned.level), Formulas.ability(id, 3, owned.level, owned.dupes)
	local gauge, gaugeIndex = trait("Gauge")
	if gauge then
		rally(gaugeIndex, 1 / gauge.Fill / pace)
	end
	boost += rallied
	big += (if echo then echo.Power else 0) + (if gauge then gauge.Fill * gauge.Power else 0) + (if heat then heat.Power / heat.Full else 0)
	local kind = signature and signature.Kind
	local each = (if soldiers then soldiers.Basic else 1) + big * power.ability + (if kind == "Echo" then signature.Power else 0)
	local wait = if ultimate then Formulas.every(id, 3, owned.level, stats.cooldown, stats.tempo, owned.dupes) else math.huge
	local perSecond = each * pace + (if ultimate then Formulas.ultimatePower(ultimate) * reaping * power.ability / wait else 0)
	boost += (if kind == "Rally" and ultimate then signature.Power * signature.Duration / wait else 0) + (if ultimate and ultimate.Might then ultimate.Might * ultimate.BuffTime / wait else 0)
	local wounds = GameConfig.Wounds
	local hurting = if kind == "Fester" then 1 else math.min(wounds.Seconds / often, 1)
	-- Its own mark on the enemy, for as much of the time as it lasts.
	local marked = math.min(wounds.ExposeSeconds / often, 1)
	local crit = math.min(1, stats.crit + (if power.mark and power.mark.stat == "Crit" then power.mark.share * marked else 0))
	for _, debuff in power.debuffs do
		if debuff.Stat == "Crit" then
			crit = math.min(1, crit + debuff.Power * marked)
		else
			critGift += debuff.Power * marked
		end
	end
	local execute = 1
	for _, rule in power.executes do
		execute *= 1 + rule.Below * rule.Power
	end
	local critDamage = stats.critDamage + critGift + (if power.mark and power.mark.stat == "CritDamage" then power.mark.share * marked else 0)
	stats.dps = stats.attack * (perSecond * (1 + crit * critDamage) + (if soldiers then stats.speed * crit * soldiers.Power * power.ability else 0) + power.wound / wounds.Seconds * hurting) * boost
		* (1 + math.min(power.expose + (if hunt then hunt.Power * hunt.Duration / wounds.ExposeSeconds else 0), wounds.MostExposed) * marked)
		* (1 + stunned * heldFor)
		* execute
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

-- The furthest open zone this team is strong enough for, or the first one.
function Formulas.recommendedZone(data)
	local dps = Formulas.teamDps(data)
	local low, high = 1, data.zone
	while low < high do -- every zone asks for more than the one before
		local middle = (low + high + 1) // 2
		if Formulas.recommendedDps(middle) <= dps then
			low = middle
		else
			high = middle - 1
		end
	end
	return low
end

-- How much one attack fills a timed ability. Attack speed fills them faster, except those that last for a while.
function Formulas.chargePerAttack(id, index, level, speed, cooldown, tempo, dupes)
	local lasts = Formulas.abilities(id)[index].Duration
	return 1 / Formulas.every(id, index, level, cooldown, tempo, dupes) / (if lasts then speed else 1)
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

	local trial = { level = data.level, perks = data.perks, equipped = data.equipped, gear = data.gear, gearFound = data.gearFound, companions = {} }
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

-- Spreads levels over the player's own heroes in the team, always to the lowest one first, so that they end up even. Each
-- counts for up to wanted levels. Returns { [id] = levels }, how many that is and what they cost together.
function Formulas.affordTeam(data, wanted, cash)
	local levels, gains, count, total = {}, {}, 0, 0
	local most = 0
	for _, id in data.equipped do
		if data.companions[id] then -- not a borrowed one
			levels[id] = data.companions[id].level
			most += math.min(wanted, GameConfig.Training.MaxPerPress)
		end
	end
	while count < most do
		local lowest
		for _, id in data.equipped do
			if levels[id] and levels[id] < GameConfig.Training.MaxLevel and (not lowest or levels[id] < levels[lowest]) then
				lowest = id
			end
		end
		local cost = lowest and Formulas.trainCost(levels[lowest])
		if not cost or total + cost > cash then
			break
		end
		levels[lowest] += 1
		gains[lowest] = (gains[lowest] or 0) + 1
		count += 1
		total += cost
	end
	return gains, count, total
end

-- What the player's Fortune multiplies the price of every roll by. It goes up a little slower than the money does.
function Formulas.fortunePrice(data)
	local rules, level = GameConfig.FortuneRolls, data.perks and data.perks.fortune or 0
	local ahead = level - rules.PerZone * (data.zone - 1)
	return math.max(Formulas.perkValue("fortune", ahead) / (1 + rules.PerLevel * level), 1)
end

-- data holds how far this run has come (zone) and the rebirth upgrades (perks). bannerName is "companion", "gear", "christmas" or "selector", and picked is the selector's hero.
function Formulas.rollPrice(tier, data, bannerName, picked)
	local entry = GameConfig.Tiers[tier]
	local share = if bannerName == "gear" then GameConfig.GearPriceShare elseif bannerName == "christmas" then GameConfig.Christmas.Price elseif bannerName == "selector" then GameConfig.Selector.Price[Formulas.getCompanion(picked).Rarity] else 1
	return math.floor(Formulas.zone(math.max(data.zone, entry.Zone)).RollPrice * entry.Price * share * Formulas.fortunePrice(data))
end

function Formulas.bannerItems(bannerName)
	return banners[bannerName].items
end

-- Exact percent chance of one item. This drives both the odds screen and Formulas.pick.
function Formulas.chance(bannerName, item, tier)
	if item.Season then
		return 0
	end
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
	return companion and companion.Id == id and not companion.Season and GameConfig.Selector.Pity[companion.Rarity] ~= nil and Formulas.odds(bestTier)[companion.Rarity] > 0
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

-- Layouts -----------------------------------------------------------------------------------------------

-- Every five zones have the five layouts of the arena (src/client/Scenery.luau) in an order of their own.
local LAYOUTS = 5
local dealt = {} -- [zone] = layout
local seed = 2024

-- A number from 1 to most. It is the same list of numbers for everyone, so friends see the same arena.
local function nextLayout(most)
	seed = (seed * 16807) % 2147483647
	return seed % most + 1
end

-- Which layout a zone has. It is never that of the zone before, nor the one this theme had the last time.
function Formulas.layout(zone)
	while #dealt < zone do
		local order
		repeat
			order = {}
			for index = 1, LAYOUTS do
				table.insert(order, nextLayout(index), index)
			end
			local fits = #dealt == 0 or order[1] ~= dealt[#dealt]
			for index, layout in order do
				fits = fits and dealt[#dealt - LAYOUTS + index] ~= layout
			end
		until fits
		table.move(order, 1, LAYOUTS, #dealt + 1, dealt)
	end
	return dealt[zone]
end

-- Christmas banner --------------------------------------------------------------------------------------

-- Whether the Christmas banner is there at a moment (os.time).
function Formulas.isChristmas(now)
	local rules = GameConfig.Christmas
	if rules.On ~= nil then
		return rules.On
	end
	local date = os.date("!*t", now)
	local today, from, till = date.month * 100 + date.day, rules.From[1] * 100 + rules.From[2], rules.Until[1] * 100 + rules.Until[2]
	return if from <= till then today >= from and today <= till else today >= from or today <= till
end

-- The heroes who only come at Christmas.
function Formulas.christmasHeroes()
	return seasonal.Christmas
end

-- Everyone on the Christmas banner, the special ones first.
function Formulas.christmasItems()
	local items = table.clone(seasonal.Christmas)
	table.move(banners.companion.items, 1, #banners.companion.items, #items + 1, items)
	return items
end

-- Exact percent chance of one hero on the next roll of the Christmas banner, after count rolls without a special one.
function Formulas.christmasChance(item, tier, count)
	local rules = GameConfig.Christmas
	local special = if (count or 0) + 1 >= rules.Pity then 100 else rules.Odds[tier]
	if item.Season then
		return special / #seasonal.Christmas
	end
	return Formulas.chance("companion", item, tier) * (100 - special) / 100
end

-- roll is a number in [0, 100).
function Formulas.pickChristmas(tier, roll, count)
	local total, items = 0, Formulas.christmasItems()
	for _, item in items do
		total += Formulas.christmasChance(item, tier, count)
		if roll < total then
			return item.Id
		end
	end
	return items[#items].Id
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
