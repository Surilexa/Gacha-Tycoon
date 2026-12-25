-- Everything a player can ask for from the menus. Nothing sent by the client is trusted:
-- each action checks its arguments, the requirements and the price here.
local Players = game:GetService("Players")

local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)
local Formulas = require(game:GetService("ReplicatedStorage").Shared.Formulas)
local Achievements = require(game:GetService("ReplicatedStorage").Shared.Achievements)
local Guide = require(game:GetService("ReplicatedStorage").Shared.Guide)
local Arenas = require(script.Parent.Arenas)
local Battle = require(script.Parent.Battle)
local Drops = require(script.Parent.Drops)
local Friends = require(script.Parent.Friends)
local Groups = require(script.Parent.Groups)
local Seasons = require(script.Parent.Seasons)
local Shop = require(script.Parent.Shop)

local Actions = {}

local function spend(profile, cost)
	if profile.infiniteCash then
		return true
	end
	if profile.data.cash < cost then
		return false
	end
	profile.data.cash -= cost
	return true
end

Actions.onTopPrize = nil -- set by Main: function(player, item id), when someone wins a Legendary or better
Actions.onInvite = nil -- set by Main: function(player invited, player who invited)

-- summoned is true for gacha rolls, which also give essence for evolving companions, and dust for a second Legendary or
-- Ultimate.
local function give(data, banner, id, summoned)
	if banner == "gear" then
		local new, star = Formulas.addGear(data, id)
		return { id = id, new = new, star = star }
	end
	if summoned then
		data.essence += Formulas.essence(id)
	end
	local owned = data.companions[id]
	if not owned then
		data.companions[id] = { level = 1, dupes = 0 }
		return { id = id, new = true }
	end
	local before = Formulas.stars(owned.dupes)
	owned.dupes += 1
	local after = Formulas.stars(owned.dupes)
	local dust = if summoned then GameConfig.Dust.Duplicate[Formulas.getCompanion(id).Rarity] else nil
	data.dust += dust or 0
	return { id = id, new = false, star = if after > before then after else nil, dust = dust }
end

local function announce(player, id)
	if Formulas.rank(Formulas.getItem(id).Rarity) >= 5 and Actions.onTopPrize then
		Actions.onTopPrize(player, id)
	end
end

local function rollMany(player, data, banner, count, tier)
	local random = Random.new()
	local results = {}
	data.stats.rolls += count
	data.stats.gearRolls += if banner == "gear" then count else 0
	for _ = 1, count do
		local id = Formulas.pick(banner, tier, random:NextNumber() * 100)
		table.insert(results, give(data, banner, id, true))
		announce(player, id)
	end
	return true, results
end

-- argument is { banner = "companion" or "gear", count = 1 or 10, tier = a gacha tier the player has opened }
function Actions.roll(player, profile, argument)
	if type(argument) ~= "table" or not Formulas.isBanner(argument.banner) then
		return false, "Unknown banner."
	end
	local banner, count = argument.banner, argument.count
	if count ~= 1 and count ~= 10 then
		return false, "Pick 1 or 10 rolls."
	end
	local data, tier = profile.data, argument.tier
	if not GameConfig.Tiers[tier] or tier > Formulas.tierFor(data.best) then
		return false, "That tier is still locked."
	end
	if not spend(profile, Formulas.rollPrice(tier, data, banner) * count) then
		return false, "Not enough cash."
	end
	return rollMany(player, data, banner, count, tier)
end

-- The free ten pull of a new player: nine rolls at the odds of tier 1, and one Epic companion for sure.
function Actions.rollStarter(player, profile)
	local data = profile.data
	if not Guide.freePull(data) then
		return false, "You have no free pull."
	end
	data.starterPull = true
	local _, results = rollMany(player, data, "companion", 9, 1)
	local epics = {}
	for _, companion in GameConfig.Companions do
		if companion.Rarity == "Epic" then
			table.insert(epics, companion.Id)
		end
	end
	data.stats.rolls += 1
	table.insert(results, give(data, "companion", epics[Random.new():NextInteger(1, #epics)], true))
	return true, results
end

-- Rolls the Christmas banner. argument is { count = 1 or 10, tier = a gacha tier the player has opened }
function Actions.rollChristmas(player, profile, argument)
	if not Formulas.isChristmas(os.time()) then
		return false, "The Christmas gacha is over for this year."
	end
	if type(argument) ~= "table" or (argument.count ~= 1 and argument.count ~= 10) then
		return false, "Pick 1 or 10 rolls."
	end
	local data, tier, count = profile.data, argument.tier, argument.count
	if not GameConfig.Tiers[tier] or tier > Formulas.tierFor(data.best) then
		return false, "That tier is still locked."
	end
	if not spend(profile, Formulas.rollPrice(tier, data, "christmas") * count) then
		return false, "Not enough cash."
	end
	data.stats.rolls += count
	local random = Random.new()
	local results = {}
	for _ = 1, count do
		local id = Formulas.pickChristmas(tier, random:NextNumber() * 100, data.christmasPity)
		data.christmasPity = if Formulas.getCompanion(id).Season then 0 else data.christmasPity + 1
		table.insert(results, give(data, "companion", id, true))
		announce(player, id)
	end
	return true, results
end

-- Chooses who the selector banner is for. The pity counts stay as they are.
function Actions.pickHero(_, profile, id)
	if not Formulas.canPick(id, Formulas.tierFor(profile.data.best)) and not Formulas.canPickGolden(id, profile.data.golden) then
		return false, "You cannot pick that companion yet."
	end
	profile.data.picked = id
	return true
end

-- Rolls for the picked companion at one tier. Every roll counts towards the guarantee.
local function rollPicked(player, data, tier, count)
	local rarity = Formulas.getCompanion(data.picked).Rarity
	data.stats.rolls += count
	local random = Random.new()
	local results = {}
	for _ = 1, count do
		local id = Formulas.pick("companion", tier, random:NextNumber() * 100, data.picked, data.pity[rarity])
		data.pity[rarity] = if id == data.picked then 0 else data.pity[rarity] + 1
		table.insert(results, give(data, "companion", id, true))
		announce(player, id)
	end
	return true, results
end

-- Uses golden tickets, count = 1 or 10: free rolls for the picked companion at the best tier, whatever zone the player is in.
function Actions.rollGolden(player, profile, count)
	local data = profile.data
	if count ~= 1 and count ~= 10 then
		return false, "Pick 1 or 10 rolls."
	end
	if data.picked == "" then
		return false, "Pick a companion first."
	end
	if data.golden < count then
		return false, if data.golden == 0 then "You have no golden tickets." else "You need " .. count .. " golden tickets."
	end
	data.golden -= count
	return rollPicked(player, data, #GameConfig.Tiers, count)
end

-- Rolls the selector banner for the picked companion. argument is { count = 1 or 10, tier = a gacha tier the player has
-- opened, or nil for the best this run has reached }.
function Actions.rollSelector(player, profile, argument)
	local data = profile.data
	if type(argument) ~= "table" or (argument.tier ~= nil and not GameConfig.Tiers[argument.tier]) then
		return false, "Unknown tier."
	end
	local count = argument.count
	if data.picked == "" then
		return false, "Pick a companion first."
	end
	if count ~= 1 and count ~= 10 then
		return false, "Pick 1 or 10 rolls."
	end
	if not Formulas.canPick(data.picked, Formulas.tierFor(data.best)) then
		return false, "Only golden tickets can roll for this hero before Zone " .. GameConfig.Tiers[Formulas.tierWith("Ultimate")].Zone .. "."
	end
	local tier = Formulas.selectorTier(data, argument.tier)
	if not spend(profile, Formulas.rollPrice(tier, data, "selector", data.picked) * count) then
		return false, "Not enough cash."
	end
	return rollPicked(player, data, tier, count)
end

-- argument is { banner = "companion" or "gear", count = 1 or 10 }. Every roll takes one ticket.
function Actions.rollTicket(player, profile, argument)
	local data = profile.data
	if type(argument) ~= "table" or not Formulas.isBanner(argument.banner) then
		return false, "Unknown banner."
	end
	local banner, count = argument.banner, argument.count
	if count ~= 1 and count ~= 10 then
		return false, "Pick 1 or 10 rolls."
	end
	if not player:GetAttribute("PaidRollsAllowed") then
		return false, "Ticket rolls are not available in your region."
	end
	if data.tickets < count then
		return false, if data.tickets == 0 then "You have no tickets." else "You need " .. count .. " tickets."
	end
	data.tickets -= count
	data.usedTickets = true
	return rollMany(player, data, banner, count, Formulas.tierFor(data.best))
end

local function checkItem(argument)
	if type(argument) ~= "table" or type(argument.id) ~= "string" then
		return nil
	end
	local item = Formulas.getItem(argument.id)
	return item, item and (if Formulas.getGear(argument.id) then "gear" else "companion")
end

local function takeSpares(data, banner, id, count)
	if banner == "gear" then
		-- Stars never go down again, so the copies stay counted.
		data.gearFound = data.gearFound or {}
		data.gearFound[id] = Formulas.gearCopies(data, id)
		data.gear[id] -= count
	else
		data.companions[id].dupes -= count
	end
end

-- argument is { id = item id, count = how many, or "all" }
function Actions.recycle(_, profile, argument)
	local item, banner = checkItem(argument)
	if not item then
		return false, "Unknown item."
	end
	local spare = Formulas.spares(banner, profile.data)[item.Id] or 0
	local count = if argument.count == "all" then spare else argument.count
	if type(count) ~= "number" or count % 1 ~= 0 or count < 1 or count > spare then
		return false, "You have no spares of that."
	end
	takeSpares(profile.data, banner, item.Id, count)
	local dust = count * GameConfig.Dust.Recycle[item.Rarity]
	profile.data.dust += dust
	return true, dust
end

-- Whether an item is among what the player picked in the filter: a rarity, and for equipment also a stat.
local function wanted(argument, item)
	return argument.rarities[item.Rarity] == true and (not item.Stat or type(argument.stats) ~= "table" or argument.stats[item.Stat] == true)
end

-- argument is { banner = "companion" or "gear", rarities = { [rarity name] = true }, stats = { [stat name] = true } or nil }.
-- Recycles every spare of those.
function Actions.recycleAll(_, profile, argument)
	if type(argument) ~= "table" or not Formulas.isBanner(argument.banner) or type(argument.rarities) ~= "table" then
		return false, "Unknown item."
	end
	local dust = 0
	for id, count in Formulas.recyclable(argument.banner, profile.data) do
		local item = Formulas.getItem(id)
		local rarity = item.Rarity
		if wanted(argument, item) and GameConfig.Dust.RecycleAll[rarity] then
			takeSpares(profile.data, argument.banner, id, count)
			dust += count * GameConfig.Dust.Recycle[rarity]
		end
	end
	if dust == 0 then
		return false, "Nothing spare to recycle."
	end
	profile.data.dust += dust
	return true, dust
end

-- Uses up one set of spares. Returns the prize on a win, or nil on a miss.
local function combineOnce(player, data, banner, item, random)
	takeSpares(data, banner, item.Id, GameConfig.Combine.Copies)
	data.stats.combined += 1
	if random:NextNumber() < GameConfig.Combine.Chance[item.Rarity] then
		local prizes = Formulas.combineResults(banner, item.Id)
		local id = prizes[math.min(#prizes, 1 + math.floor(random:NextNumber() * #prizes))]
		announce(player, id)
		data.stats.upgraded += 1
		return give(data, banner, id)
	end
	-- The copy that comes back is not a new one, so it does not count towards a star.
	if banner == "gear" then
		data.gear[item.Id] += 1
	else
		data.companions[item.Id].dupes += 1
	end
	return nil
end

-- Roblox counts combining as a paid random item once Robux may have paid for what goes in.
local function mayCombine(player, data)
	return not data.usedTickets or player:GetAttribute("PaidRollsAllowed") == true
end
local NOT_HERE = "Combining is not available in your region. You can still recycle."

-- argument is { banner = "companion" or "gear", rarities = { [rarity name] = true } }. Combines the spares of those rarities,
-- the lowest first, until no set is left. Returns { tries, wins, best = up to ten of the best prizes }.
function Actions.combineAll(player, profile, argument)
	local data = profile.data
	if type(argument) ~= "table" or not Formulas.isBanner(argument.banner) or type(argument.rarities) ~= "table" then
		return false, "Unknown item."
	end
	if not mayCombine(player, data) then
		return false, NOT_HERE
	end
	local banner, copies = argument.banner, GameConfig.Combine.Copies
	local random, tries, prizes = Random.new(), 0, {}
	for _, rarity in Formulas.rarities(banner) do
		local again = argument.rarities[rarity] == true and GameConfig.Combine.Chance[rarity] ~= nil
		while again do
			again = false
			for id, count in Formulas.spares(banner, data) do
				local item = Formulas.getItem(id)
				if item.Rarity == rarity and wanted(argument, item) then
					for _ = 1, math.min(count // copies, GameConfig.Combine.MostAtOnce - tries) do
						tries += 1
						again = true -- a miss leaves a copy, which may make another set
						table.insert(prizes, combineOnce(player, data, banner, item, random))
					end
				end
			end
		end
	end
	if tries == 0 then
		return false, "No spares to combine. It takes " .. copies .. " of the same item."
	end
	local function rank(prize)
		return Formulas.rank(Formulas.getItem(prize.id).Rarity)
	end
	table.sort(prizes, function(a, b)
		return rank(a) > rank(b)
	end)
	return true, { tries = tries, wins = #prizes, best = table.move(prizes, 1, math.min(#prizes, 10), 1, {}) }
end

-- argument is { id = item id }. Returns the prize on a win, or nil on a miss.
function Actions.combine(player, profile, argument)
	local data = profile.data
	local item, banner = checkItem(argument)
	if not item then
		return false, "Unknown item."
	end
	if not GameConfig.Combine.Chance[item.Rarity] then
		return false, "That rarity cannot be combined."
	end
	if not mayCombine(player, data) then
		return false, NOT_HERE
	end
	if (Formulas.spares(banner, data)[item.Id] or 0) < GameConfig.Combine.Copies then
		return false, "You need " .. GameConfig.Combine.Copies .. " spares of the same item."
	end
	return true, combineOnce(player, data, banner, item, Random.new())
end

-- argument is { id = item id }. No luck involved: dust buys exactly this item.
function Actions.buyWithDust(_, profile, argument)
	local item, banner = checkItem(argument)
	if not item then
		return false, "Unknown item."
	end
	if item.Season then
		return false, item.Name .. " only comes from the " .. item.Season .. " gacha."
	end
	local price = GameConfig.Dust.Price[item.Rarity]
	if Formulas.tierWith(item.Rarity) > Formulas.tierFor(profile.data.best) then
		return false, item.Rarity .. (if banner == "gear" then " gear opens" else " heroes open") .. " with tier " .. Formulas.tierWith(item.Rarity) .. "."
	end
	if profile.data.dust < price then
		return false, "You need " .. price .. " dust."
	end
	profile.data.dust -= price
	return true, give(profile.data, banner, item.Id)
end

-- argument is { companion = id, gear = id, from = the id of the companion to take it from, when none is free }
function Actions.wear(_, profile, argument)
	local data = profile.data
	if type(argument) ~= "table" or type(argument.companion) ~= "string" or type(argument.gear) ~= "string" then
		return false, "Pick a piece first."
	end
	local owned, gear = data.companions[argument.companion], Formulas.getGear(argument.gear)
	if not owned or not gear then
		return false, "You do not own that."
	end
	if owned.gear and owned.gear[gear.Slot] == gear.Id then
		return true
	end
	if Formulas.freeGear(gear.Id, data.gear, data.companions) < 1 then
		local from = type(argument.from) == "string" and data.companions[argument.from]
		if not from or not from.gear or from.gear[gear.Slot] ~= gear.Id then
			return false, "Another companion is wearing that."
		end
		from.gear[gear.Slot] = nil
	end
	owned.gear = owned.gear or {}
	owned.gear[gear.Slot] = gear.Id
	return true
end

-- argument is { companion = id, slot = slot name }
function Actions.takeOff(_, profile, argument)
	if type(argument) ~= "table" or type(argument.companion) ~= "string" or type(argument.slot) ~= "string" then
		return false, "Pick a slot first."
	end
	local owned = profile.data.companions[argument.companion]
	if not owned or not owned.gear or not owned.gear[argument.slot] then
		return false, "That slot is empty."
	end
	owned.gear[argument.slot] = nil
	return true
end

-- Takes everything off one hero.
function Actions.takeOffAll(_, profile, id)
	local owned = type(id) == "string" and profile.data.companions[id]
	if not owned or not owned.gear or not next(owned.gear) then
		return false, "There is no gear to take off."
	end
	owned.gear = {}
	return true
end

function Actions.autoEquip(_, profile)
	Formulas.autoEquip(profile.data)
	return true
end

-- The best gear for one hero, out of what nobody else wears. Returns whether anything changed.
function Actions.equipBest(_, profile, id)
	if type(id) ~= "string" or not profile.data.companions[id] then
		return false, "You do not own that companion."
	end
	return true, Formulas.equipBest(profile.data, id)
end

function Actions.equip(_, profile, id)
	local data = profile.data
	if data.helper and id == data.helper.id .. "*" then
		return Actions.returnHero(nil, profile)
	end
	if type(id) ~= "string" or not data.companions[id] then
		return false, "You do not own that companion."
	end
	local index = table.find(data.equipped, id)
	if index then
		table.remove(data.equipped, index)
		return true
	end
	if #data.equipped >= data.slots then
		return false, "All your slots are full."
	end
	table.insert(data.equipped, id)
	return true
end

-- Sends the whole team to the bench, and a borrowed hero home.
function Actions.clearTeam(_, profile)
	local data = profile.data
	if #data.equipped == 0 then
		return false, "Your team is already empty."
	end
	if data.helper then
		Actions.returnHero(nil, profile)
	end
	data.equipped = {}
	return true
end

-- Borrowing ---------------------------------------------------------------------------------------------

-- Friends and group members who have played, with the heroes on their profiles.
function Actions.friends(player)
	return true, Friends.list(player)
end

-- argument is { from = user id, id = companion id }. The hero takes a place in the team, and replaces the one borrowed before.
function Actions.borrow(player, profile, argument)
	if type(argument) ~= "table" then
		return false, "Pick a hero first."
	end
	local data = profile.data
	local hero, name = Friends.hero(player, argument.from, argument.id)
	if not hero then
		return false, "That hero is not available. Open the list again."
	end
	Actions.returnHero(player, profile)
	if #data.equipped >= data.slots then
		return false, "Your team is full. Remove someone first."
	end
	data.helper = { id = hero.id, level = hero.level, dupes = hero.dupes, evolved = hero.evolved, gear = table.clone(hero.gear), gearStars = table.clone(hero.gearStars), name = name }
	table.insert(data.equipped, hero.id .. "*")
	data.stats.borrowed += 1
	return true
end

function Actions.returnHero(_, profile)
	local data = profile.data
	local index = data.helper and table.find(data.equipped, data.helper.id .. "*")
	if index then
		table.remove(data.equipped, index)
	end
	data.helper = false
	return true
end

-- Adds levels to a companion. Returns the names of the abilities and bonuses unlocked on the way.
local function raise(id, owned, count)
	local before = owned.level
	owned.level += count
	local learned = {}
	for _, index in Formulas.abilityOrder(id) do
		local level = Formulas.abilityLevel(id, index)
		if before < level and owned.level >= level then
			table.insert(learned, Formulas.abilities(id)[index].Name)
		end
	end
	local bonus = Formulas.milestones(id, owned.level).kinds
	if owned.level // GameConfig.Milestones.Every > before // GameConfig.Milestones.Every then
		table.insert(learned, Formulas.milestoneText(bonus[#bonus]))
	end
	return learned
end

-- argument is { id = companion id, levels = one of GameConfig.LevelSteps }. Buys as many of those levels as the
-- player can pay for. Returns the names of the abilities unlocked on the way, if any.
function Actions.train(_, profile, argument)
	local data = profile.data
	if type(argument) ~= "table" or type(argument.id) ~= "string" or not table.find(GameConfig.LevelSteps, argument.levels) then
		return false, "Pick a companion first."
	end
	local owned = data.companions[argument.id]
	if not owned then
		return false, "You do not own that companion."
	end
	if owned.level >= GameConfig.Training.MaxLevel then
		return false, "Already at the top level."
	end
	local count, cost = Formulas.affordLevels(owned.level, argument.levels, if profile.infiniteCash then math.huge else data.cash)
	if count == 0 or not spend(profile, cost) then
		return false, "Not enough cash."
	end
	local learned = raise(argument.id, owned, count)
	return true, if #learned > 0 then table.concat(learned, " and ") else nil
end

-- Spreads levels evenly over the player's own heroes in the team, the lowest first. levels is one of GameConfig.LevelSteps, for
-- each hero. Returns { count = levels bought, learned = a list of what they unlocked }.
function Actions.trainTeam(_, profile, levels)
	local data = profile.data
	if not table.find(GameConfig.LevelSteps, levels) then
		return false, "Pick how many levels first."
	end
	local gains, count, cost = Formulas.affordTeam(data, levels, if profile.infiniteCash then math.huge else data.cash)
	if count == 0 or not spend(profile, cost) then
		return false, "Not enough cash."
	end
	local learned = {}
	for id, gained in gains do
		for _, name in raise(id, data.companions[id], gained) do
			table.insert(learned, name)
		end
	end
	return true, { count = count, learned = learned }
end

-- Raises a companion with every star by one rarity, for essence. Returns its new rarity.
function Actions.evolve(_, profile, id)
	local data = profile.data
	local owned = type(id) == "string" and data.companions[id]
	if not owned then
		return false, "You do not own that companion."
	end
	local cost, rarity = Formulas.evolution(id, owned)
	if not cost then
		return false, "Already at the top."
	end
	if Formulas.copiesToNextStar(owned.dupes) then
		return false, "It needs every star first."
	end
	if data.essence < cost then
		return false, "You need " .. cost .. " essence."
	end
	data.essence -= cost
	owned.evolved = (owned.evolved or 0) + 1
	return true, rarity
end

-- Outfit ------------------------------------------------------------------------------------------------

-- Puts an accessory on, or takes it off if it is already worn.
function Actions.wearAccessory(_, profile, id)
	local mine, accessory = profile.data.accessories, type(id) == "string" and Formulas.getAccessory(id)
	if not accessory or not mine.owned[id] then
		return false, "You do not have that yet."
	end
	mine.worn[accessory.Slot] = if mine.worn[accessory.Slot] ~= id then id else nil
	return true
end

-- Takes off every outfit piece.
function Actions.wearNothing(_, profile)
	local worn = profile.data.accessories.worn
	if not next(worn) then
		return false, "You are not wearing anything."
	end
	table.clear(worn)
	return true
end

-- Takes dust for outfit pieces. Bought dust goes first: found dust can buy heroes and gear too.
local function payForOutfit(data, price)
	if Formulas.outfitDust(data) < price then
		return false, string.format("That costs %s dust.", Formulas.short(price))
	end
	local bought = math.min(data.boughtDust, price)
	data.boughtDust -= bought
	data.dust -= price - bought
	return true
end

function Actions.buyAccessory(_, profile, id)
	local data, accessory = profile.data, type(id) == "string" and Formulas.getAccessory(id)
	if not accessory or data.accessories.owned[id] then
		return false, "You already have that."
	end
	if accessory.Season then
		return false, "That comes from the season pass."
	end
	local paid, problem = payForOutfit(data, Formulas.accessoryPrice(id))
	if not paid then
		return false, problem
	end
	data.accessories.owned[id] = true
	data.accessories.worn[accessory.Slot] = id -- straight on
	return true
end

-- Puts on every piece of a set the player has.
function Actions.wearSet(_, profile, id)
	local mine = profile.data.accessories
	local set, pieces = nil, nil
	if type(id) == "string" then
		set, pieces = Formulas.getSet(id)
	end
	if not set then
		return false, "Unknown set."
	end
	for _, piece in pieces do
		if mine.owned[piece.Id] then
			mine.worn[piece.Slot] = piece.Id
		end
	end
	return true
end

-- Buys the pieces of a set that are missing, all at once.
function Actions.buySet(player, profile, id)
	local data = profile.data
	if type(id) ~= "string" or not Formulas.getSet(id) then
		return false, "Unknown set."
	end
	local price = Formulas.setPrice(data, id)
	if price == 0 then
		return false, "You already have that."
	end
	local paid, problem = payForOutfit(data, price)
	if not paid then
		return false, problem
	end
	Shop.giveSet(data, id)
	return Actions.wearSet(player, profile, id)
end

function Actions.buySlot(_, profile)
	local data = profile.data
	local slot = GameConfig.Slots[data.slots + 1]
	if not slot then
		return false, "You have every slot."
	end
	if not Formulas.reachedZone(data, slot) then
		return false, "Reach Zone " .. slot.Zone .. " first."
	end
	if not spend(profile, slot.Cost) then
		return false, "Not enough cash."
	end
	data.slots += 1
	return true
end

function Actions.buyMagnet(_, profile)
	local data = profile.data
	local magnet = GameConfig.MagnetPet[data.magnet + 1]
	if not magnet then
		return false, "Already at the top level."
	end
	if not Formulas.reachedZone(data, magnet) then
		return false, "Reach Zone " .. magnet.Zone .. " first."
	end
	if not spend(profile, magnet.Cost) then
		return false, "Not enough cash."
	end
	data.magnet += 1
	return true
end

-- Buys the next level of something in GameConfig.Upgrades.
function Actions.buyUpgrade(_, profile, id)
	local data = profile.data
	local upgrade = type(id) == "string" and Formulas.getUpgrade(id)
	if not upgrade then
		return false, "Unknown upgrade."
	end
	local level = (data.upgrades[id] or 0) + 1
	local step = upgrade.Levels[level]
	if not step then
		return false, "Already at the top level."
	end
	if not Formulas.reachedZone(data, step) then
		return false, "Reach Zone " .. step.Zone .. " first."
	end
	if not spend(profile, step.Cost) then
		return false, "Not enough cash."
	end
	data.upgrades[id] = level
	return true
end

-- Buys one of the pets that cost game money.
function Actions.buyPet(_, profile, id)
	local data = profile.data
	local item = type(id) == "string" and Formulas.getShopItem(id)
	if not item or not item.Cash then
		return false, "That pet is not sold for cash."
	end
	if data.passes[id] then
		return false, "You already have it."
	end
	if not Formulas.reachedZone(data, item) then
		return false, "Reach Zone " .. item.Zone .. " first."
	end
	if not spend(profile, item.Cash) then
		return false, "Not enough cash."
	end
	Shop.give(data, item)
	return true
end

function Actions.unlockZone(_, profile)
	local data = profile.data
	local zone = Formulas.zone(data.zone + 1)
	if not zone then
		return false, "Every zone is open."
	end
	if not spend(profile, zone.UnlockCost) then
		return false, "Not enough cash."
	end
	data.zone += 1
	data.best = math.max(data.best, data.zone)
	return true
end

-- Pays for every zone up to the furthest one the cash covers, and goes there. Returns that zone.
function Actions.unlockBest(player, profile)
	local data = profile.data
	-- Free cash would run to the last zone of all, so there it goes a hundred at a time.
	local zone, cost = Formulas.affordZone(data.zone, data.cash)
	if profile.infiniteCash then
		zone, cost = math.min(data.zone + 100, GameConfig.MaxZone), 0
	end
	if zone == data.zone then
		return false, "Not enough cash for the next zone."
	end
	data.cash -= cost
	data.zone = zone
	data.best = math.max(data.best, zone)
	Actions.travel(player, profile, zone)
	return true, zone
end

-- A zone the player has opened, or any zone where someone from their group is.
function Actions.travel(player, profile, zone)
	if not Formulas.zone(zone) or (zone > profile.data.zone and not Arenas.hasFriendIn(player, zone)) then
		return false, "That zone is locked."
	end
	if not player.Character then
		return false, "You cannot travel right now."
	end
	profile.data.here = math.min(zone, profile.data.zone)
	profile.data.stats.returned += if zone < profile.data.zone then 1 else 0
	Arenas.enter(player, zone)
	return true
end

-- Profile and achievements ------------------------------------------------------------------------------

-- The profile of this player, someone in the server, or a friend from the last list they looked at.
function Actions.viewProfile(player, _, userId)
	local card = Friends.profile(player, userId)
	return card ~= nil, card or "That profile is not available right now."
end

-- Puts a hero on the profile, or takes it off.
function Actions.showcase(_, profile, id)
	local heroes = profile.data.profile.heroes
	local place = table.find(heroes, id)
	if place then
		table.remove(heroes, place)
		return true
	end
	if type(id) ~= "string" or not profile.data.companions[id] then
		return false, "You do not own that companion."
	end
	if #heroes >= GameConfig.Showcase then
		return false, "Your profile is full. Take a hero off it first."
	end
	table.insert(heroes, id)
	return true
end

-- Shows the title of an achievement, or none if it is already the one shown.
function Actions.title(_, profile, id)
	if type(id) ~= "string" or not profile.data.achievements[id] then
		return false, "You have not earned that title yet."
	end
	local mine = profile.data.profile
	mine.title = if mine.title == id then "" else id
	return true
end

-- Notes that a menu has been opened, for the achievements and for the tips that greet a first visit.
function Actions.visit(_, profile, menu)
	if type(menu) == "string" and (table.find(Achievements.Menus, menu) or Guide.Tips[menu]) then
		profile.data.stats.menus[menu] = true
		return true
	end
	return false, "Unknown menu."
end

-- Ends the first steps for players who know their way. The rewards of the steps that are left are not given.
function Actions.skipGuide(_, profile)
	profile.data.guide = Guide.Over
	return true
end

-- Login rewards -----------------------------------------------------------------------------------------

-- Claims today's reward. id is the hero picked on a day with a choice. Returns { day, kind, result = a won item like those of
-- a roll, dust = for an outfit piece they already had }.
function Actions.claimLogin(player, profile, id)
	local data = profile.data
	local today = Formulas.today()
	local day, reward, ready = Formulas.nextLogin(data.login, today)
	if not ready then
		return false, "Come back tomorrow for the next one."
	end
	local answer = { day = day, kind = reward.Kind }
	if reward.Kind == "Choice" then
		if type(id) ~= "string" or not table.find(reward.Heroes, id) then
			return false, "Pick one of the heroes first."
		end
		answer.result = give(data, "companion", id, true)
	elseif reward.Kind == "Hero" then
		local choices = {}
		for _, companion in GameConfig.Companions do
			if companion.Rarity == reward.Rarity and not companion.Season then
				table.insert(choices, companion.Id)
			end
		end
		answer.result = give(data, "companion", choices[Random.new():NextInteger(1, #choices)], true)
	elseif reward.Kind == "Gear" then
		answer.result = give(data, "gear", reward.Id)
	elseif reward.Kind == "Outfit" then
		local mine, slot = data.accessories, Formulas.getAccessory(reward.Id).Slot
		if mine.owned[reward.Id] then
			answer.dust = math.floor(Formulas.accessoryPrice(reward.Id) * GameConfig.Chests.RepeatDust)
			data.dust += answer.dust
		else
			mine.owned[reward.Id] = true
			mine.worn[slot] = mine.worn[slot] or reward.Id
		end
	else
		local pocket = if reward.Kind == "Tickets" then "golden" elseif reward.Kind == "Dust" then "dust" else "essence"
		data[pocket] += reward.Amount
	end
	data.login.claimed += 1
	data.login.last = today
	if reward.Kind == "Choice" or reward.Kind == "Hero" then
		announce(player, answer.result.id)
	end
	return true, answer
end

-- Season pass --------------------------------------------------------------------------------------------

-- Collects every reward that waits. Returns them as a list of { tier, row, reward, dust = for a piece they already had }.
function Actions.claimSeason(_, profile)
	Seasons.renew(profile.data)
	local given = Seasons.collect(profile.data)
	if #given == 0 then
		return false, "Nothing to collect yet."
	end
	return true, given
end

-- Rebirth -----------------------------------------------------------------------------------------------

function Actions.rebirth(player, profile)
	local data = profile.data
	local needed = Formulas.rebirthZone(data)
	if data.zone < needed then
		return false, "Open Zone " .. needed .. " first."
	end
	local coins = Formulas.rebirthCoins(data.zone)
	data.coins = math.min(data.coins + coins, GameConfig.MaxCash)
	data.rebirths += 1
	data.level, data.xp = 1, 0
	data.zone = Formulas.startZone(data)
	data.best = math.max(data.best, data.zone)
	-- A head start comes with enough for a few rolls and levels there.
	data.cash = if data.zone > 1 then math.floor(Formulas.zone(data.zone).RollPrice * GameConfig.Rebirth.StartRolls * Formulas.fortunePrice(data)) else GameConfig.StartingCash
	for _, owned in data.companions do
		owned.level = Formulas.startLevel(data)
	end
	data.here = data.zone
	Drops.forget(player) -- money left on the ground belongs to the old run
	Arenas.enter(player, data.zone)
	return true, coins
end

-- argument is { id = upgrade id, levels = one of GameConfig.PerkSteps }. Buys as many of those levels as the coins cover.
function Actions.buyPerk(_, profile, argument)
	local data = profile.data
	if type(argument) ~= "table" or type(argument.id) ~= "string" or not Formulas.getPerk(argument.id) or not table.find(GameConfig.PerkSteps, argument.levels) then
		return false, "Unknown upgrade."
	end
	local id = argument.id
	local level = data.perks[id] or 0
	if not Formulas.perkCost(id, level) then
		return false, "Already at the top level."
	end
	local count, cost = Formulas.affordPerk(id, level, argument.levels, data.coins)
	if count == 0 then
		return false, "Not enough rebirth coins."
	end
	data.coins -= cost
	data.perks[id] = level + count
	return true
end

-- Ultimates and settings --------------------------------------------------------------------------------

function Actions.ultimate(player, profile, id)
	return Battle.useUltimate(player, profile.data, id)
end

function Actions.autoUltimate(_, profile)
	profile.data.settings.autoUltimate = not profile.data.settings.autoUltimate
	return true
end

-- Lets the team pick fights by itself, or holds it back.
function Actions.hold(_, profile)
	profile.data.settings.hold = not profile.data.settings.hold
	return true
end

-- Picks one of the game speeds. Returns the one the zone runs at now, which is slower when someone in the group picked that.
function Actions.speed(player, profile, speed)
	if type(speed) ~= "number" or not table.find(GameConfig.Speed.Choices, speed) then
		return false, "There is no such speed."
	end
	profile.data.settings.speed, profile.data.settings.speedPicked = speed, true
	local arena = Arenas.of(player)
	return true, if arena then Arenas.updatePace(arena) / GameConfig.Speed.Base else speed
end

-- Shows a pet or trail from the shop, or puts it away.
function Actions.useItem(_, profile, id)
	return Shop.use(profile.data, id)
end

-- Groups ------------------------------------------------------------------------------------------------
-- Other players are named by their user id.

local function playerFrom(userId)
	return if type(userId) == "number" then Players:GetPlayerByUserId(userId) else nil
end

-- After changing group a player moves to their new group's copy of the zone.
local function rejoin(player, profile)
	Arenas.enter(player, math.clamp(profile.data.here, 1, profile.data.zone))
end

function Actions.invite(player, _, userId)
	local other = playerFrom(userId)
	if not other then
		return false, "They have left."
	end
	local ok, reason = Groups.invite(player, other)
	if ok then
		Actions.onInvite(other, player)
	end
	return ok, reason
end

-- Takes the player to the side of someone in their group, whatever zone that is.
function Actions.teleport(player, profile, userId)
	local other = playerFrom(userId)
	local arena = other and Arenas.of(other)
	if not arena or other == player or not table.find(Groups.of(player).members, other) then
		return false, "They are not in your group any more."
	end
	if not player.Character then
		return false, "You cannot travel right now."
	end
	profile.data.here = math.min(arena.zone, profile.data.zone)
	Arenas.enter(player, arena.zone)
	Arenas.placeBeside(player, other)
	return true
end

-- Joining takes the player straight to whoever invited them.
function Actions.acceptInvite(player, _, userId)
	local from = playerFrom(userId)
	if not from then
		return false, "They have left."
	end
	local ok, reason = Groups.accept(player, from)
	local arena = Arenas.of(from)
	if ok and arena then
		Arenas.enter(player, arena.zone)
	end
	return ok, reason
end

function Actions.declineInvite(player, _, userId)
	local from = playerFrom(userId)
	return if from then Groups.decline(player, from) else true
end

function Actions.leaveGroup(player, profile)
	local ok, reason = Groups.leave(player)
	if ok then
		rejoin(player, profile)
	end
	return ok, reason
end

return Actions
