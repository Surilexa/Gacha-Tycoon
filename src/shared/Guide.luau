-- Helps new players find their way: the first steps one by one, which menu buttons are there yet, what to aim for afterwards,
-- and a few tips for every menu. The server decides when a step is done and gives its reward, the client only shows it.
local GameConfig = require(script.Parent.GameConfig)
local Formulas = require(script.Parent.Formulas)

local Guide = {}

local function wearsGear(data)
	for _, owned in data.companions do
		if owned.gear and next(owned.gear) then
			return true
		end
	end
	return false
end

local function highest(data)
	local level = 1
	for _, owned in data.companions do
		level = math.max(level, owned.level)
	end
	return level
end

-- Whether someone Epic or better is in the team. Also true for a player who owns nobody like that.
local function hasStar(data)
	local any = false
	for id, owned in data.companions do
		if Formulas.rank(Formulas.rarity(id, owned)) >= Formulas.rank("Epic") then
			any = true
			if table.find(data.equipped, id) then
				return true
			end
		end
	end
	return not any
end

-- Each step has count(data), which returns how far it is and how far it has to go, and the menu it happens in, if any.
-- Reward is added to the player's data under the same names.
Guide.Steps = {
	{ Id = "fight", Title = "Defeat 3 monsters", Text = "Walk up to a monster. Your hero attacks automatically.", Reward = { cash = 10 },
		count = function(data) return data.stats.kills, 3 end },
	{ Id = "coins", Title = "Collect some money", Text = "Walk over coins to pick them up.", Reward = {}, Money = true,
		count = function(data)
			local price = Formulas.trainCost(1)
			return if highest(data) > 1 then price else data.cash, price
		end },
	{ Id = "level", Title = "Level up a companion", Text = "Leveling up increases damage.", Menu = "Companions", Reward = { cash = 50 },
		count = function(data) return highest(data), 2 end },
	{ Id = "speed", Title = "Pick your game speed", Text = "Press 1x, 1.5x or 2x above your team.", Menu = "Speed", Reward = { cash = 25 },
		count = function(data) return if data.settings.speedPicked then 1 else 0, 1 end },
	{ Id = "zone", Title = "Open zone 2", Text = "Later zones drop more money.", Menu = "Zones", Reward = { cash = 100 },
		count = function(data) return data.best, 2 end },
	{ Id = "slot", Title = "Make room in your squad", Text = "Buy a companion slot in Upgrades.", Menu = "Upgrades", Reward = {},
		count = function(data) return data.slots, 2 end },
	{ Id = "summon", Title = "Use your free ten pull", Text = "Open Gacha. Includes one guaranteed Epic.", Menu = "Gacha", Reward = {},
		count = function(data) return if data.starterPull then 1 else 0, 1 end },
	{ Id = "team", Title = "Grow your squad", Text = "Add your new Epic companion to the team.", Menu = "Companions", Reward = { cash = 50 },
		count = function(data) return if hasStar(data) then 1 else 0, 1 end },
	{ Id = "gear", Title = "Find a piece of gear", Text = "Dropped by monsters or rolled in Gacha.", Menu = "Gacha", Reward = { cash = 50 },
		count = function(data) return if next(data.gearFound) then 1 else 0, 1 end },
	{ Id = "wear", Title = "Put your gear on", Text = "Press Auto-equip above your team.", Reward = { cash = 100 },
		count = function(data) return if wearsGear(data) then 1 else 0, 1 end },
	{ Id = "ability", Title = "Get a companion to level 10", Text = "Unlocks their first ability.", Menu = "Companions", Reward = { dust = 25 },
		count = function(data) return highest(data), 10 end },
	{ Id = "boss", Title = "Beat a zone boss", Text = "Click the boss to start, then kill it before time runs out.", Reward = { dust = 25 },
		count = function(data) return data.stats.bosses, 1 end },
	{ Id = "five", Title = "Reach zone 5", Text = "Stuck? Level your team, equip gear and summon heroes.", Menu = "Zones", Reward = { golden = 1, dust = 50 },
		count = function(data) return data.best, 5 end },
}
Guide.Over = #Guide.Steps + 1

function Guide.step(data)
	return Guide.Steps[data.guide]
end

function Guide.isDone(data)
	local step = Guide.step(data)
	if not step then
		return false
	end
	local have, need = step.count(data)
	return have >= need
end

function Guide.rewardText(step)
	local parts = {}
	if step.Reward.cash then
		table.insert(parts, "$" .. step.Reward.cash)
	end
	if step.Reward.golden then
		table.insert(parts, step.Reward.golden .. (if step.Reward.golden == 1 then " golden ticket" else " golden tickets"))
	end
	if step.Reward.dust then
		table.insert(parts, step.Reward.dust .. " dust")
	end
	return table.concat(parts, " + ")
end

local places = {}
for index, step in Guide.Steps do
	places[step.Id] = index
end

Guide.SpeedStep = places.speed

-- Whether the buttons for the game speed are on the screen yet.
function Guide.showsSpeed(data)
	return data.guide >= places.speed or data.rebirths > 0
end

-- Whether a player who is done with the first steps still has to be shown the game speed.
function Guide.asksSpeed(data)
	return data.guide >= Guide.Over and not data.settings.speedPicked
end

-- Whether the button of a menu is on the screen yet. It appears with the step that needs it, or once the player has come far
-- enough or owns something for it. Companions and Zones are always there.
local OPENS = {
	Gacha = { Step = "summon", Zone = 3 },
	Upgrades = { Zone = 2 },
	Profile = { Zone = 2 },
	Rewards = { Zone = 2, When = function(data) return data.login.claimed > 0 end },
	Forge = { Zone = 3, When = function(data) return next(data.gearFound) ~= nil end },
	Outfit = { Zone = 3, When = function(data) return next(data.accessories.owned) ~= nil end },
	Pets = { Zone = 3, When = function(data) return next(data.passes) ~= nil end },
	Shop = { Zone = 3 },
	Group = { Zone = 3, When = function(data) return data.group ~= nil and (#data.group.members > 1 or #data.group.invites > 0) end },
	Rebirth = { Zone = 8 },
}
function Guide.shows(data, menu)
	local rule = OPENS[menu]
	return rule == nil or data.guide >= Guide.Over or data.rebirths > 0 or data.best >= rule.Zone
		or (rule.Step ~= nil and data.guide >= places[rule.Step]) or (rule.When ~= nil and rule.When(data))
end

-- One free ten pull for every new player, from the step that explains it. It stays there for those who skip the steps.
function Guide.freePull(data)
	return not data.starterPull and data.guide >= places.summon
end

-- After the first steps: the next thing worth doing, as { title, text, have, need, menu }, or nil at the very end.
function Guide.goal(data)
	if Guide.asksSpeed(data) then
		return { title = "Pick your game speed", text = "Press 1x, 1.5x or 2x above your team.", menu = "Speed", have = 0, need = 1 }
	end
	if Guide.freePull(data) then
		return { title = "Use your free ten pull", text = "Includes one guaranteed Epic.", menu = "Gacha", have = 0, need = 1 }
	end
	if #data.equipped < data.slots then
		for id in data.companions do
			if not table.find(data.equipped, id) then
				return { title = "Fill your empty team spot", text = "Press Add on a hero in Companions.", menu = "Companions", have = #data.equipped, need = data.slots }
			end
		end
	end
	local slot = GameConfig.Slots[data.slots + 1]
	if slot and Formulas.reachedZone(data, slot) then
		return { title = "Buy your next companion slot", text = "Adds one more hero to your team.", menu = "Upgrades", have = data.cash, need = slot.Cost, money = true }
	end
	if data.zone >= Formulas.rebirthZone(data) and data.rebirths == 0 then
		return { title = "Try your first rebirth", text = "Reset your progress for permanent upgrades.", menu = "Rebirth", have = 1, need = 1 }
	end
	-- The hero closest to a new ability, if it is only a few levels away.
	local near, who, ability
	for _, id in data.equipped do
		local owned = data.companions[id]
		for _, index in if owned then Formulas.abilityOrder(id) else {} do
			local left = Formulas.abilityLevel(id, index) - owned.level
			if left > 0 and left <= 8 and left < (near or math.huge) then
				near, who, ability = left, id, index
			end
		end
	end
	if near then
		return { title = "Teach " .. Formulas.getCompanion(who).Name .. " a new ability", text = string.format("%s, at level %d.", Formulas.abilities(who)[ability].Name, Formulas.abilityLevel(who, ability)),
			menu = "Companions", have = data.companions[who].level, need = Formulas.abilityLevel(who, ability) }
	end
	local zone = Formulas.zone(data.zone + 1)
	if zone then
		return { title = "Open " .. zone.Name, text = "Too hard? Level up, equip gear and summon heroes.", menu = "Zones", have = data.cash, need = zone.UnlockCost, money = true }
	end
	return nil
end

-- Tips ---------------------------------------------------------------------------------------------------

-- The first ones have no menu of their own and are only in the guide.
Guide.Order = { "Stronger", "Fighting", "Speed", "Companions", "Gacha", "Gear", "Zones", "Upgrades", "Forge", "Outfit", "Pets", "Rebirth", "Group", "Rewards", "Shop" }
Guide.Tips = {
	Stronger = { "Getting stronger", {
		"Kill monsters, level up your heroes and unlock the next zone.",
		"Stuck? Fill your team, equip better gear, level up or summon new heroes.",
		"A red ! means there is something to claim or upgrade.",
	} },
	Fighting = { "Fighting", {
		"Heroes automatically attack nearby monsters.",
		"Click a monster to focus your team on it.",
		"Click a boss to start the fight. Kill it before time runs out.",
		"Press F or the Attack button to turn auto-attack on or off.",
		"Press ULT next to a hero to use their ultimate.",
	} },
	Speed = { "Game speed", {
		"Use the 1x, 1.5x and 2x buttons to change combat speed.",
		"Faster speeds earn rewards faster. Difficulty does not change.",
		"In a group, the slowest speed picked in the zone is used.",
	} },
	Companions = { "Companions", {
		"Leveling up increases damage and unlocks abilities.",
		"Duplicate heroes unlock stars, which make them stronger.",
		"Equip gear to increase their stats.",
	} },
	Gacha = { "Gacha", {
		"Each roll gives a random hero or piece of gear. Press Odds to see the rates.",
		"Pick a hero increases the rate of one hero, guaranteed after enough rolls.",
		"Reach new zones to unlock better tiers.",
		"Golden tickets roll at the highest tier. Earned from bosses and login rewards.",
	} },
	Gear = { "Gear", {
		"Each hero has six gear slots.",
		"Equip best gears up one hero. Auto-equip gears up the whole team.",
		"Gear can be moved between heroes for free.",
	} },
	Zones = { "Zones", {
		"Each new zone has stronger monsters that drop more money.",
		"Check the recommended DPS before you buy one.",
	} },
	Upgrades = { "Upgrades", {
		"Companion slots let you bring more heroes.",
		"The vac pet picks up coins for you.",
		"Attack range lets heroes attack from further away.",
	} },
	Forge = { "Forge", {
		"Combine duplicates for a chance at the next rarity.",
		"Recycle duplicates into dust, then spend it on items you want.",
		"Equipped gear is never used up.",
	} },
	Outfit = { "Outfit", {
		"Outfits are cosmetic only.",
		"Found in treasure chests, dropped by bosses or bought with dust.",
		"Hairstyles and set pieces drop more rarely.",
		"You can mix pieces from different sets.",
	} },
	Pets = { "Pets", {
		"You can have up to four pets out at once.",
		string.format("All pets together can multiply damage by %g at most.", GameConfig.MostPetDamage),
		"Some pets can be bought with in-game money.",
	} },
	Rebirth = { "Rebirth", {
		"Resets zones, money and levels. You keep heroes, stars, gear and upgrades.",
		"Earn coins for permanent upgrades. Higher zones give more.",
		"Fortune raises gacha prices too, but you still get more rolls.",
	} },
	Group = { "Group", {
		"Fight together in the same zone. Rewards are split by damage dealt.",
		"You can borrow one hero from a friend.",
	} },
	Rewards = { "Rewards", {
		"Claim one reward each day. Missing a day does not reset your progress.",
	} },
	Shop = { "Shop", {
		"All purchases are optional.",
		"Cosmetics never make you stronger.",
		"A set costs less than its pieces one by one. Pieces you own lower its price.",
		"Dust bought with Robux can only be spent on outfits.",
		"Playing and daily missions earn season points. The free row is open to everyone.",
	} },
}

return Guide
