-- Achievements and the titles that come with them. Everything is counted from the player's saved data, so the server
-- (which awards them) and the menus (which show progress) always agree.
local GameConfig = require(script.Parent.GameConfig)
local Formulas = require(script.Parent.Formulas)

local Achievements = {}

-- How much dust one gives, by its rarity.
Achievements.Dust = { Common = 20, Uncommon = 60, Rare = 150, Epic = 500, Legendary = 1500, Ultimate = 4000 }

-- What each kind counts in a player's data.
local COUNTS = {}

function COUNTS.kills(data)
	return data.stats.kills
end
function COUNTS.bosses(data)
	return data.stats.bosses
end
function COUNTS.rolls(data)
	return data.stats.rolls
end
function COUNTS.borrowed(data)
	return data.stats.borrowed
end
function COUNTS.zone(data)
	return data.best
end
function COUNTS.rebirths(data)
	return data.rebirths
end
function COUNTS.damage(data)
	return Formulas.teamDps(data)
end

-- Counts the companions that pass a test.
local function companions(test)
	return function(data)
		local count = 0
		for id, owned in data.companions do
			if test(Formulas.getCompanion(id), owned) then
				count += 1
			end
		end
		return count
	end
end
COUNTS.heroes = companions(function()
	return true
end)
COUNTS.legendary = companions(function(companion)
	return companion.Rarity == "Legendary"
end)
COUNTS.ultimate = companions(function(companion)
	return companion.Rarity == "Ultimate"
end)
COUNTS.starred = companions(function(_, owned)
	return Formulas.copiesToNextStar(owned.dupes) == nil
end)
COUNTS.evolved = companions(function(_, owned)
	return (owned.evolved or 0) > 0
end)
COUNTS.ascended = companions(function(companion, owned)
	return (owned.evolved or 0) > 0 and Formulas.rarity(companion.Id, owned) == "Ultimate"
end)
function COUNTS.level(data)
	local highest = 1
	for _, owned in data.companions do
		highest = math.max(highest, owned.level)
	end
	return highest
end
function COUNTS.artifacts(data)
	local count = 0
	for _ in data.artifacts.owned do
		count += 1
	end
	return count
end
function COUNTS.dressed(data)
	local count = 0
	for _ in data.artifacts.worn do
		count += 1
	end
	return count
end

-- Each is { id, title, what to do, kind, how many, rarity }. Ids are saved in player data.
local ultimates = 0
for _, companion in GameConfig.Companions do
	ultimates += if companion.Rarity == "Ultimate" then 1 else 0
end
Achievements.List = {}
for _, entry in {
	{ "ultimate1", "Chosen by Fate", "Unlock your first Ultimate hero", "ultimate", 1, "Legendary" },
	{ "ultimateAll", "Keeper of Myths", "Unlock every Ultimate hero", "ultimate", ultimates, "Ultimate" },
	{ "legendary1", "Golden Touch", "Unlock your first Legendary hero", "legendary", 1, "Epic" },
	{ "legendary5", "Living Legend", "Unlock 5 Legendary heroes", "legendary", 5, "Legendary" },
	{ "heroes5", "Good Company", "Unlock 5 heroes", "heroes", 5, "Common" },
	{ "heroes15", "Recruiter", "Unlock 15 heroes", "heroes", 15, "Rare" },
	{ "heroesAll", "Full House", "Unlock every hero", "heroes", #GameConfig.Companions, "Ultimate" },
	{ "starred1", "Star Crowned", "Bring a hero to the top star level", "starred", 1, "Epic" },
	{ "evolved1", "Evolver", "Evolve a hero", "evolved", 1, "Epic" },
	{ "ascended1", "Ascendant", "Evolve a hero all the way to Ultimate", "ascended", 1, "Ultimate" },
	{ "level50", "Trainer", "Bring a hero to level 50", "level", 50, "Uncommon" },
	{ "level250", "Grandmaster", "Bring a hero to level 250", "level", 250, "Epic" },
	{ "level1000", "Limit Breaker", "Bring a hero to level 1,000", "level", 1000, "Legendary" },
	{ "kills100", "Monster Hunter", "Defeat 100 monsters", "kills", 100, "Common" },
	{ "kills2500", "Monster Slayer", "Defeat 2,500 monsters", "kills", 2500, "Rare" },
	{ "kills50000", "Exterminator", "Defeat 50,000 monsters", "kills", 50000, "Legendary" },
	{ "bosses1", "Giant Slayer", "Defeat a zone boss", "bosses", 1, "Uncommon" },
	{ "bosses25", "Bossbreaker", "Defeat 25 zone bosses", "bosses", 25, "Epic" },
	{ "bosses250", "Kingslayer", "Defeat 250 zone bosses", "bosses", 250, "Legendary" },
	{ "zone5", "Pathfinder", "Reach Zone 5", "zone", 5, "Common" },
	{ "zone25", "Trailblazer", "Reach Zone 25", "zone", 25, "Rare" },
	{ "zone100", "Worldwalker", "Reach Zone 100", "zone", 100, "Epic" },
	{ "zone300", "Beyond the Map", "Reach Zone 300", "zone", 300, "Legendary" },
	{ "zoneAll", "Edge of the World", "Reach the very last zone", "zone", GameConfig.MaxZone, "Ultimate" },
	{ "damage1", "Heavy Hitter", "Have a team with 1M DPS", "damage", 1e6, "Rare" },
	{ "damage2", "Unstoppable", "Have a team with 1T DPS", "damage", 1e12, "Epic" },
	{ "rebirths1", "Reborn", "Rebirth for the first time", "rebirths", 1, "Rare" },
	{ "rebirths25", "Eternal", "Rebirth 25 times", "rebirths", 25, "Legendary" },
	{ "rolls100", "Card Collector", "Open 100 cards", "rolls", 100, "Uncommon" },
	{ "rolls2500", "Deck Master", "Open 2,500 cards", "rolls", 2500, "Epic" },
	{ "artifacts1", "Relic Finder", "Find an artifact", "artifacts", 1, "Uncommon" },
	{ "artifactsAll", "Museum Keeper", "Find every artifact", "artifacts", #GameConfig.Artifacts, "Legendary" },
	{ "dressed4", "Dressed to Impress", "Wear an artifact in every slot", "dressed", #GameConfig.ArtifactSlots, "Rare" },
	{ "borrowed1", "Friend in Need", "Borrow a hero from a friend", "borrowed", 1, "Common" },
} do
	local achievement = { Id = entry[1], Title = entry[2], Text = entry[3], Kind = entry[4], Need = entry[5], Rarity = entry[6] }
	table.insert(Achievements.List, achievement)
end

local byId = {}
for _, achievement in Achievements.List do
	byId[achievement.Id] = achievement
end

function Achievements.get(id)
	return byId[id]
end

-- How far someone is, up to what is needed.
function Achievements.progress(data, achievement)
	return math.min(COUNTS[achievement.Kind](data), achievement.Need)
end

return Achievements
