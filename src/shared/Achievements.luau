-- Achievements and the titles that come with them. Everything is counted from the player's saved data, so the server
-- (which awards them) and the menus (which show progress) always agree.
local GameConfig = require(script.Parent.GameConfig)
local Formulas = require(script.Parent.Formulas)

local Achievements = {}
local lasting = {} -- [outfit piece] = true for the ones that do not belong to a season
local pieces = 0
for _, accessory in GameConfig.Accessories do
	if not accessory.Season then
		lasting[accessory.Id] = true
		pieces += 1
	end
end

-- How much dust one gives, by its rarity.
Achievements.Dust = { Common = 20, Uncommon = 60, Rare = 150, Epic = 500, Legendary = 1500, Ultimate = 4000 }

-- The menus whose opening is noted, and the actions that are counted by name (in stats.menus and stats.did).
Achievements.Menus = { "Companions", "Gacha", "Forge", "Upgrades", "Shop", "Pets", "Profile", "Outfit", "Zones", "Rebirth", "Group", "Rewards" }
Achievements.Counted = { buyPerk = true, ultimate = true, wearAccessory = true, showcase = true, title = true, recycle = true, recycleAll = true, pickHero = true, buyWithDust = true }

-- What each kind counts in a player's data.
local COUNTS = {}

local function stat(name)
	return function(data)
		return data.stats[name] or 0
	end
end
for _, name in { "combined", "upgraded", "gearRolls", "group", "returned", "chests" } do
	COUNTS[name] = stat(name)
end
for name in Achievements.Counted do
	-- "ultimate" is already the number of Ultimate heroes.
	COUNTS[if name == "ultimate" then "ultimatesUsed" else name] = function(data)
		return data.stats.did and data.stats.did[name] or 0
	end
end
function COUNTS.recycled(data)
	return COUNTS.recycle(data) + COUNTS.recycleAll(data)
end
function COUNTS.menus(data)
	local count = 0
	for _, menu in Achievements.Menus do
		count += if data.stats.menus and data.stats.menus[menu] then 1 else 0
	end
	return count
end
function COUNTS.logins(data)
	return if data.login then data.login.claimed else 0
end
function COUNTS.slots(data)
	return data.slots
end
function COUNTS.magnet(data)
	return data.magnet
end
-- The most equipment that one hero wears.
function COUNTS.geared(data)
	local most = 0
	for _, owned in data.companions do
		local pieces = 0
		for _ in owned.gear or {} do
			pieces += 1
		end
		most = math.max(most, pieces)
	end
	return most
end
function COUNTS.stars(data)
	local most = 0
	for _, owned in data.companions do
		most = math.max(most, Formulas.stars(owned.dupes))
	end
	return most
end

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
function COUNTS.accessories(data)
	local count = 0
	for id in data.accessories.owned do
		count += if lasting[id] then 1 else 0
	end
	return count
end
function COUNTS.dressed(data)
	local count = 0
	for _ in data.accessories.worn do
		count += 1
	end
	return count
end

-- Each is { id, title, what to do, kind, how many, rarity }. Ids are saved in player data.
-- Those for unlocking everyone do not ask for the heroes who only come in one season.
local ultimates, heroes = 0, 0
for _, companion in GameConfig.Companions do
	if not companion.Season then
		ultimates += if companion.Rarity == "Ultimate" then 1 else 0
		heroes += 1
	end
end
Achievements.List = {}
for _, entry in {
	{ "rolls1", "First Summon", "Open your first card", "rolls", 1, "Common" },
	{ "gearRolls1", "Treasure Seeker", "Summon a piece of equipment", "gearRolls", 1, "Common" },
	{ "pickHero1", "Eyes on the Prize", "Pick a hero to aim for in the gacha", "pickHero", 1, "Common" },
	{ "slots2", "Dynamic Duo", "Unlock a second companion slot", "slots", 2, "Common" },
	{ "slots4", "Squad Complete", "Unlock all 4 companion slots", "slots", #GameConfig.Slots, "Rare" },
	{ "geared1", "Armed and Ready", "Put equipment on a hero", "geared", 1, "Common" },
	{ "gearedAll", "Dressed for War", "Have a hero wear something in all 6 slots", "geared", #GameConfig.GearSlots, "Rare" },
	{ "combined1", "Apprentice Smith", "Combine spares in the Forge", "combined", 1, "Common" },
	{ "upgraded1", "Lucky Hammer", "Win an upgrade in the Forge", "upgraded", 1, "Uncommon" },
	{ "upgraded25", "Master Smith", "Win 25 upgrades in the Forge", "upgraded", 25, "Epic" },
	{ "recycled1", "Nothing Wasted", "Recycle spares into dust", "recycled", 1, "Common" },
	{ "dustBuy1", "Exact Change", "Buy an item with dust", "buyWithDust", 1, "Uncommon" },
	{ "group2", "Better Together", "Join up in a group", "group", 2, "Uncommon" },
	{ "group4", "Full Party", "Fill a group with 4 players", "group", GameConfig.Group.Size, "Rare" },
	{ "menus5", "Curious", "Open 5 different menus", "menus", 5, "Common" },
	{ "menusAll", "Grand Tour", "Open every menu in the game", "menus", #Achievements.Menus, "Rare" },
	{ "magnet1", "Clean Sweep", "Get the vac pet", "magnet", 1, "Uncommon" },
	{ "returned1", "Nostalgia", "Travel back to an older zone", "returned", 1, "Common" },
	{ "ultimateUse1", "Center Stage", "Press the button of an ultimate yourself", "ultimatesUsed", 1, "Uncommon" },
	{ "chests1", "X Marks the Spot", "Open a treasure chest", "chests", 1, "Uncommon" },
	{ "chests25", "Treasure Hunter", "Open 25 treasure chests", "chests", 25, "Epic" },
	{ "accessoryOn", "Mirror, Mirror", "Put on an outfit piece", "wearAccessory", 1, "Common" },
	{ "showcase1", "Show Off", "Put a hero on your profile", "showcase", 1, "Common" },
	{ "title1", "Introduce Yourself", "Wear a title", "title", 1, "Common" },
	{ "perk1", "Investor", "Buy a rebirth upgrade", "buyPerk", 1, "Rare" },
	{ "stars3", "Rising Star", "Bring a hero to 3 stars", "stars", 3, "Rare" },
	{ "logins3", "Regular", "Claim 3 login rewards", "logins", 3, "Uncommon" },
	{ "logins14", "Devoted", "Claim 14 login rewards", "logins", 14, "Legendary" },
	{ "ultimate1", "Chosen by Fate", "Unlock your first Ultimate hero", "ultimate", 1, "Legendary" },
	{ "ultimateAll", "Keeper of Myths", "Unlock every Ultimate hero", "ultimate", ultimates, "Ultimate" },
	{ "legendary1", "Golden Touch", "Unlock your first Legendary hero", "legendary", 1, "Epic" },
	{ "legendary5", "Living Legend", "Unlock 5 Legendary heroes", "legendary", 5, "Legendary" },
	{ "heroes5", "Good Company", "Unlock 5 heroes", "heroes", 5, "Common" },
	{ "heroes15", "Recruiter", "Unlock 15 heroes", "heroes", 15, "Rare" },
	{ "heroesAll", "Full House", "Unlock every hero", "heroes", heroes, "Ultimate" },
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
	{ "dressed4", "Dressed to Impress", "Wear an outfit piece in every slot", "dressed", #GameConfig.AccessorySlots, "Rare" },
	{ "accessories1", "New Look", "Get an outfit piece", "accessories", 1, "Uncommon" },
	{ "accessoriesAll", "Fashion Icon", "Get every outfit piece, except those from seasons", "accessories", pieces, "Legendary" },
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
