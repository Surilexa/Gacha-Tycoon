-- Simulates a free player who spends sensibly, and prints when each milestone happens: first one long run without
-- rebirths, then many runs with a rebirth whenever it pays.
-- Run from the project folder: lune run tests/economy
local shared = require("./load")
local C, F = shared.GameConfig, shared.Formulas
local WALK = 1.5 -- seconds spent moving between mobs
local RUNS = 11
local CROWD = 0.5 -- share of an ability's extra enemies that are really there to be hit

for tier, entry in C.Tiers do
	local sum, each = 0, 0
	for _, chance in entry.Odds do sum += chance end
	for _, item in C.Companions do each += F.chance("companion", item, tier) / 2 end
	for _, item in C.Gear do each += F.chance("gear", item, tier) / 2 end
	assert(math.abs(sum - 100) < 1e-9 and math.abs(each - 100) < 1e-9, "odds must sum to 100")
	-- The selector banner has to add up too, for everyone it can be set to.
	for _, star in C.Companions do
		if F.canPick(star.Id, tier) then
			local total = 0
			for _, count in { 0, F.riseFrom(star.Rarity), C.Selector.Pity[star.Rarity] - 1 } do
				total = 0
				for _, item in C.Companions do total += F.selectorChance(item, tier, star.Id, count) end
				assert(math.abs(total - 100) < 1e-9, star.Id)
			end
			assert( F.selectorChance(star, tier, star.Id) > F.chance("companion", star, tier), star.Id)
		end
	end
	-- And the Christmas banner, before and at the guarantee.
	for _, count in { 0, C.Christmas.Pity - 2, C.Christmas.Pity - 1 } do
		local total, special = 0, 0
		for _, item in F.christmasItems() do
			local chance = F.christmasChance(item, tier, count)
			total += chance
			special += if item.Season then chance else 0
		end
		assert(math.abs(total - 100) < 1e-9 and special == (if count == C.Christmas.Pity - 1 then 100 else C.Christmas.Odds[tier]), "Christmas odds")
	end
	for _, hero in F.christmasHeroes() do
		assert(F.chance("companion", hero, tier) == 0 and not F.canPick(hero.Id, tier), "only at Christmas")
		for _, other in C.Companions do
			assert(other.Season or other.Rarity ~= hero.Rarity or F.christmasChance(hero, tier) > F.chance("companion", other, tier) * 5, "a far better chance than of the other Ultimates")
		end
	end
	local least = F.chance("companion", F.getCompanion("l1"), tier)
	print(string.format("tier %d from zone %d: Legendary %.2f%%, Ultimate %.2f%%, a picked Legendary %.2f%% instead of %.2f%%", tier, entry.Zone, entry.Odds.Legendary, entry.Odds.Ultimate, F.selectorChance(F.getCompanion("l1"), tier, "l1"), least))
end
-- The last zone must still be made of real numbers.
for _, value in { F.zone(C.MaxZone).UnlockCost, F.boss(C.MaxZone).health, F.trainCost(C.Training.MaxLevel), F.xpToNext(C.MaxPlayerLevel), F.rebirthCoins(C.MaxZone) } do
	assert(value == value and value < C.MaxCash, "a number is too large for the game")
end
assert(F.zone(C.MaxZone).MaxLevel + 10 <= C.MaxPlayerLevel + 20)
-- Rolling to recycle must cost more dust than it returns, and combining must not create dust.
local function dustPerRoll(tier)
	local sum = 0
	for rarity, chance in C.Tiers[tier].Odds do sum += chance / 100 * C.Dust.Recycle[rarity] end
	return sum
end
for index, rarity in C.RarityOrder do
	assert(C.Dust.Recycle[rarity] < C.Dust.Price[rarity] / 3)
	assert((C.Dust.Duplicate[rarity] or 0) < C.Dust.Recycle[rarity] + 1)
	local up, chance = C.RarityOrder[index + 1], C.Combine.Chance[rarity]
	if chance then
		assert(chance * C.Dust.Recycle[up] + (1 - chance) * C.Dust.Recycle[rarity] < C.Combine.Copies * C.Dust.Recycle[rarity], rarity)
		-- nor beat buying the next rarity and recycling it
		assert(chance * C.Dust.Recycle[up] + (1 - chance) * C.Dust.Recycle[rarity] < C.Combine.Copies * C.Dust.Price[rarity])
	end
end
print(string.format("rolls of dust for a chosen Legendary: %d in tier 1, %d in tier 5", C.Dust.Price.Legendary / dustPerRoll(1), C.Dust.Price.Legendary / dustPerRoll(5)))
local counts = {}
for i = 0, 99999 do
	local id = F.pick("companion", 1, i / 1000)
	counts[id] = (counts[id] or 0) + 1
end
for _, companion in C.Companions do
	assert(math.abs((counts[companion.Id] or 0) / 1000 - F.chance("companion", companion, 1)) < 0.01, companion.Id)
end

local function newPlayer()
	local p = { cash = 0, level = 1, xp = 0, zone = 1, slots = 1, vac = 0, owned = { c1 = { level = 1, dupes = 0 }, c2 = { level = 1, dupes = 0 }, c3 = { level = 1, dupes = 0 } }, rolls = 0, gear = {}, equipped = {}, perks = {}, passes = {}, coins = 0, best = 1 }
	p.companions = p.owned
	return p
end

-- Plays until stop(p, seconds) says so. Returns when things happened, and how long it took.
local function play(p, stop)
	local t, marks, rollNext = 0, {}, true
	local function team()
		local list = {}
		for id, owned in p.owned do table.insert(list, { id = id, dps = F.companionDps(id, owned, p) }) end
		table.sort(list, function(a, b) return a.dps > b.dps end)
		local dps = 0
		for i = 1, math.min(p.slots, #list) do dps += list[i].dps end
		return dps, list
	end
	-- Damage across every enemy, for farming. Bosses stand alone.
	local function spread(list)
		local sum = 0
		for i = 1, math.min(p.slots, #list) do
			local id, level, dupes = list[i].id, p.owned[list[i].id].level, p.owned[list[i].id].dupes
			local splash = F.ability(id, 1, level, dupes)
			local extra = if splash then splash.Power * splash.Targets else 0
			for index, ability in F.timed(id, level, dupes) do
				if ability.Kind == "Cast" or ability.Kind == "Storm" or ability.Kind == "Prison" then
					extra += F.fullPower(ability) / F.every(id, index, level, nil, nil, dupes) * (ability.Targets or 0)
				end
			end
			sum += list[i].dps * (1 + CROWD * extra)
		end
		return sum
	end
	local nextBoss, beaten = 0, 0
	while not stop(p, t) do
		local single, list = team()
		local dps = spread(list)
		-- fight the best paying mob available
		local best, rate
		for level = F.zone(math.max(1, p.zone - 3)).MinLevel, F.zone(p.zone).MaxLevel do
			local r = (F.mobCash(level) * F.perk(p, "fortune") + F.mobXp(level) * F.perk(p, "wisdom")) / (F.mobHealth(level) / dps + WALK)
			if not rate or r > rate then best, rate = level, r end
		end
		local each = F.mobHealth(best) / dps + WALK
		local kills = math.max(1, math.floor((if t > 1800 then 10 else 1) / each)) -- several at a time later on, to run faster
		t += kills * each
		p.cash += kills * F.mobCash(best) * F.perk(p, "fortune")
		p.worth = (p.worth or 0) + kills * F.mobCash(best) * F.perk(p, "fortune") / F.rollPrice(F.tierFor(p.zone), p, "companion") -- in rolls
		p.xp += kills * F.mobXp(best) * F.perk(p, "wisdom")
		if math.random() < C.GearDropChance then
			local piece = F.pick("gear", F.tierFor(p.zone), math.random() * 100)
			p.gear[piece] = (p.gear[piece] or 0) + 1
		end
		-- fight the zone boss whenever it is up and falls within the time limit
		local boss = F.boss(p.zone, F.perk(p, "fortune"))
		local bossLevel, bossTime = boss.level, boss.health / single
		if t >= nextBoss and bossTime < C.Boss.TimeLimit then
			t += bossTime
			nextBoss = t + C.Boss.RespawnTime
			marks["boss" .. p.zone] = marks["boss" .. p.zone] or t
			beaten = p.zone
			p.cash += boss.cash
			p.xp += F.mobXp(bossLevel) * C.Boss.Xp * F.perk(p, "wisdom")
			local piece = F.pick("gear", F.tierFor(p.zone), math.random() * 100)
			p.gear[piece] = (p.gear[piece] or 0) + 1
		end
		while p.level < C.MaxPlayerLevel and p.xp >= F.xpToNext(p.level) do p.xp -= F.xpToNext(p.level); p.level += 1 end
		local zone, slot = F.zone(p.zone + 1), C.Slots[p.slots + 1]
		local vac = C.MagnetPet[p.vac + 1]
		if vac and math.max(p.best, p.zone) < vac.Zone then vac = nil end
		local saving = false
		-- save up for the cheapest unlock once it is within ten minutes of income, otherwise get stronger
		local income = F.mobCash(best) * F.perk(p, "fortune") / (F.mobHealth(best) / dps + WALK)
		local goal, cost
		if zone then goal, cost = "zone", zone.UnlockCost end
		if slot and math.max(p.best, p.zone) >= slot.Zone and (not cost or slot.Cost < cost) then goal, cost = "slots", slot.Cost end
		if vac and (not cost or vac.Cost < cost) then goal, cost = "vac", vac.Cost end
		-- Levels that cost next to nothing beside the goal are always worth it.
		for i = 1, math.min(p.slots, #list) do
			local owned = p.owned[list[i].id]
			while cost and owned.level < C.Training.MaxLevel and F.trainCost(owned.level) < math.min(cost * 0.01, p.cash) do
				p.cash -= F.trainCost(owned.level)
				owned.level += 1
			end
		end
		if cost and p.cash >= cost then
			p.cash -= cost; p[goal] += 1; marks[goal .. p[goal]] = t
			if goal == "zone" then
				p.equipped = {}
				for i = 1, math.min(p.slots, #list) do p.equipped[i] = list[i].id end
				marks["ready" .. p.zone] = F.teamDps(p) / F.recommendedDps(p.zone)
			end
		elseif cost and (cost - p.cash) / income < (if goal == "zone" and beaten < p.zone then 45 else 600) then
			saving = true
		end
		if not saving then
			-- alternate between rolling and training the cheapest equipped companion
			local pick
			for i = 1, math.min(p.slots, #list) do
				local owned = p.owned[list[i].id]
				if not pick or owned.level < pick.level then pick = owned end
			end
			local cost = F.trainCost(pick.level)
			local canTrain = pick.level < C.Training.MaxLevel
			if rollNext or not canTrain then
				local price = F.rollPrice(F.tierFor(p.zone), p, "companion")
				if p.cash >= price then
					p.cash -= price; p.rolls += 1; rollNext = false
					-- a companion roll buys two gear rolls, so every other turn goes to gear
					if p.rolls % 2 == 0 then
						for _ = 1, 2 do
							local piece = F.pick("gear", F.tierFor(p.zone), math.random() * 100)
							p.gear[piece] = (p.gear[piece] or 0) + 1
						end
						p.equipped = {}
						for i = 1, math.min(p.slots, #list) do p.equipped[i] = list[i].id end
						F.autoEquip(p)
						continue
					end
					local id = F.pick("companion", F.tierFor(p.zone), math.random() * 100)
					if p.owned[id] then p.owned[id].dupes += 1 else p.owned[id] = { level = 1, dupes = 0 } end
				end
			elseif p.cash >= cost then
				p.cash -= cost; pick.level += 1; rollNext = true
				-- one press can buy many levels when they are cheap
				while pick.level < C.Training.MaxLevel and F.trainCost(pick.level) < p.cash * 0.05 do
					p.cash -= F.trainCost(pick.level)
					pick.level += 1
				end
			end
		end
	end
	return marks, t
end

local function simulate(seed)
	math.randomseed(seed)
	local p = newPlayer()
	local marks = play(p, function(_, now) return now >= 6 * 3600 or p.zone >= 26 end)
	marks.rolls = p.rolls * 60
	return marks
end

local results = {}
for seed = 1, RUNS do
	for key, value in simulate(seed) do results[key] = results[key] or {}; table.insert(results[key], value) end
end
print("milestone: fastest / median / slowest minutes, runs that got there (the rolls row is a count)")
for _, key in { "vac1", "slots2", "zone2", "slots3", "zone3", "zone4", "slots4", "zone5", "zone6", "zone7", "zone8", "zone9", "zone10", "zone15", "zone20", "zone25", "boss1", "boss2", "boss3", "boss4", "boss5", "rolls" } do
	local v = results[key] or {}
	table.sort(v)
	if #v > 0 then
		print(string.format("%-8s %7.1f %7.1f %7.1f   %d/%d", key, v[1] / 60, v[math.ceil(#v / 2)] / 60, v[#v] / 60, #v, RUNS))
	else print(key, "never") end
end

print("team damage as a share of what is recommended, when each zone opens, and seconds that one monster takes on the last ones:")
for zone = 2, 25 do
	local v = results["ready" .. zone] or {}
	table.sort(v)
	if #v > 0 then print(zone, string.format("%.2f / %.2f / %.2f", v[1], v[math.ceil(#v / 2)], v[#v])) end
end

-- Rebirths. The player goes on until no zone has opened for eight minutes, then spends the coins on the cheapest useful perks.
print("rebirths: run, minutes, zone reached, coins earned, companion level, perks afterwards")
math.randomseed(1)
local p, total = newPlayer(), 0
for run = 1, 10 do
	local goal, last, since = F.rebirthZone(p), 0, 0
	local _, took = play(p, function(_, now)
		if p.zone ~= last then last, since = p.zone, now end
		p.best = math.max(p.best, p.zone)
		return p.zone >= goal and now - since > 480 or now > 8 * 3600
	end)
	total += took
	local top = 0
	for _, owned in p.owned do top = math.max(top, owned.level) end
	local earned = F.rebirthCoins(p.zone)
	p.coins += earned
	local reached, pace = p.zone, p.worth / took * 3600
	p.worth = 0
	repeat
		local best
		for _, perk in C.Perks do
			local cost = F.perkCost(perk.Id, p.perks[perk.Id] or 0)
			if perk.Id ~= "swift" and cost and cost <= p.coins and (not best or cost < best.cost) then best = { id = perk.Id, cost = cost } end
		end
		if best then p.coins -= best.cost; p.perks[best.id] = (p.perks[best.id] or 0) + 1 end
	until not best
	local perks = ""
	for _, perk in C.Perks do perks ..= perk.Id .. " " .. (p.perks[perk.Id] or 0) .. "  " end
	print(string.format("%2d %8.1f   zone %-3d coins %-9s Lv. %-4d %6.1f rolls an hour  %s", run, took / 60, reached, F.short(earned), top, pace, perks))
	p.level, p.xp, p.zone = 1, 0, F.startZone(p)
	for _, owned in p.owned do owned.level = F.startLevel(p) end
	p.cash = if p.zone > 1 then F.zone(p.zone).RollPrice * C.Rebirth.StartRolls * F.fortunePrice(p) else 0
end
print(string.format("ten rebirths take %.1f hours", total / 3600))
-- And how far one run goes when nobody ever rebirths.
local alone = newPlayer()
local marks = play(alone, function(_, now) return now > 40 * 3600 end)
print("without rebirths, hours to each zone:")
for zone = 10, alone.zone, 10 do print(zone, string.format("%.1f", (marks["zone" .. zone] or 0) / 3600)) end
