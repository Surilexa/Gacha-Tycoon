-- Loads, holds and saves player data. A lock stops two servers from writing the same player at once.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)
local Guide = require(game:GetService("ReplicatedStorage").Shared.Guide)

local LOCK_TIMEOUT = 300
local SERVER_ID = HttpService:GenerateGUID(false)

local Profiles = {}
local profiles = {}
local releasing = 0
local random = Random.new()

local storeOk, store = pcall(function()
	return DataStoreService:GetDataStore("PlayerData_v1")
end)

function Profiles.newData()
	local starters = {}
	for _, id in GameConfig.StarterCompanions do
		starters[id] = { level = 1, dupes = 0 }
	end
	return {
		cash = GameConfig.StartingCash,
		level = 1,
		xp = 0,
		zone = 1,
		best = 1, -- the furthest zone ever, which opens gacha tiers
		slots = 1,
		magnet = 0,
		upgrades = {}, -- [upgrade id] = level
		pets = {}, -- [shop item id] = true, the ones bought with game money
		tickets = 0,
		dust = 0,
		boughtDust = 0, -- bought with Robux, only for outfit pieces
		essence = 0, -- from summoning, for evolving companions
		guide = 1, -- the number of the first step (Guide.Steps) they are at
		starterPull = false, -- whether the free ten pull has been used
		usedTickets = false, -- true once paid rolls may have fed this player's items
		companions = starters,
		equipped = { GameConfig.StarterCompanions[random:NextInteger(1, #GameConfig.StarterCompanions)] },
		gear = {}, -- [gear id] = copies owned, worn or not
		gearFound = {}, -- [gear id] = copies ever found, for its stars
		here = 1, -- the zone to come back to
		rebirths = 0,
		coins = 0, -- from rebirths
		perks = {}, -- [perk id] = level
		picked = "", -- the companion chosen on the selector banner
		pity = { Legendary = 0, Ultimate = 0 }, -- selector rolls since the last picked companion of that rarity
		christmasPity = 0, -- Christmas rolls since the last hero who only comes there
		helper = false, -- a hero borrowed from a friend: { id, level, dupes, gear, gearStars, name of the friend }
		accessories = { owned = {}, worn = {} }, -- the outfit: owned is { [id] = true } and worn { [slot] = id }
		aura = 0,
		profile = { heroes = {}, title = "" }, -- what others see: heroes to show, which friends can also borrow, and an achievement id
		achievements = {}, -- [achievement id] = true
		stats = {
			minutes = 0, kills = 0, bosses = 0, rolls = 0, borrowed = 0, combined = 0, upgraded = 0, gearRolls = 0, group = 1, returned = 0, chests = 0,
			menus = {}, -- [menu name] = true once it has been opened
			did = {}, -- [action name] = how often, for the ones in Achievements.Counted
		}, -- counted for achievements
		passes = {}, -- [shop item id] = true, looked up again on every visit
		party = {}, -- [stat] = what the pets of the group add, set while they play together
		shop = { pets = {}, trail = "" }, -- what is shown of the things bought
		beaten = {}, -- [tostring(zone)] = true once its boss fell to this player, also in an earlier run
		golden = 0, -- golden tickets, from login rewards and bosses
		login = { claimed = 0, last = 0 }, -- how many login rewards were claimed, and the day number of the last one
		settings = { autoUltimate = true, hold = false, speed = 1, speedPicked = false }, -- hold keeps the team from picking fights, speed is from GameConfig.Speed
		season = { id = 0, points = 0, free = 0, pass = 0, bought = false, day = 0, base = {}, done = {} }, -- the season pass, see Formulas
		receipts = {},
	}
end

local function fillMissing(data)
	-- Saves from before the first steps: whoever has come further than the first zone knows the game.
	if not data.guide and ((data.best or data.zone or 1) > 1 or (data.rebirths or 0) > 0) then
		data.guide = Guide.Over
	end
	-- Saves from before the game speed: that step came in between.
	if data.guide and data.guide >= Guide.SpeedStep and (data.settings or {}).speed == nil and data.guide < Guide.Over then
		data.guide += 1
	end
	-- The free ten pull is for those who start with it.
	if data.starterPull == nil then
		data.starterPull = (data.guide or 1) > 1
	end
	for key, value in Profiles.newData() do
		if data[key] == nil then
			data[key] = value
		end
	end
	-- Newer counters and choices are missing from older saves.
	for _, name in { "stats", "shop", "login", "settings", "season" } do
		for key, value in Profiles.newData()[name] do
			if data[name][key] == nil then
				data[name][key] = value
			end
		end
	end
	if data.artifacts then -- there used to be artifacts: each one found turns into dust
		for id in data.artifacts.owned do
			data.dust += (GameConfig.Dust.Recycle[id:match("%a+$")] or 0) * 4
		end
		data.artifacts = nil
		data.achievements.artifacts1, data.achievements.artifactsAll = nil, nil
	end
	if data.shop.pet then -- there used to be room for one pet
		data.shop.pets = if data.shop.pet ~= "" then { data.shop.pet } else data.shop.pets
		data.shop.pet = nil
	end
	data.passes, data.party = table.clone(data.pets), {}
	data.magnet = math.min(data.magnet, #GameConfig.MagnetPet)
	data.aura = 0 -- blessings from the rest of the group, set while they play together
	data.best = math.max(data.best, data.zone)
	-- A team member that no longer exists would stop every fight.
	for index = #data.equipped, 1, -1 do
		local id = data.equipped[index]
		if not data.companions[id] and not (data.helper and id == data.helper.id .. "*") then
			table.remove(data.equipped, index)
		end
	end
	return data
end

local function keyFor(userId)
	return "player_" .. userId
end

-- Returns "ok" and the data, "locked" when another server still owns it, or "error".
local function tryLoad(userId)
	local loaded
	local ok, err = pcall(function()
		store:UpdateAsync(keyFor(userId), function(saved)
			loaded = nil
			saved = saved or {}
			local lock = saved.lock
			if lock and lock.server ~= SERVER_ID and os.time() - lock.time < LOCK_TIMEOUT then
				return nil
			end
			loaded = fillMissing(saved.data or {})
			return { data = loaded, lock = { server = SERVER_ID, time = os.time() } }
		end)
	end)
	if not ok then
		warn("Loading player data failed:", err)
		return "error"
	end
	return if loaded then "ok" else "locked", loaded
end

function Profiles.save(profile, release)
	if not profile.persistent then
		return false
	end
	local written = false
	local ok, err = pcall(function()
		store:UpdateAsync(keyFor(profile.userId), function(saved)
			written = false
			if saved and saved.lock and saved.lock.server ~= SERVER_ID then
				return nil
			end
			written = true
			return {
				data = profile.data,
				lock = if release then nil else { server = SERVER_ID, time = os.time() },
			}
		end)
	end)
	if not ok then
		warn("Saving player data failed:", err)
	end
	return ok and written
end

function Profiles.load(player)
	local status, data = "error", nil
	if storeOk then
		for attempt = 1, 6 do
			status, data = tryLoad(player.UserId)
			if status == "ok" or player.Parent == nil or (status == "error" and RunService:IsStudio()) then
				break
			end
			task.wait(attempt * 2)
		end
	end

	local profile
	if status == "ok" then
		profile = { userId = player.UserId, data = data, persistent = true }
	elseif RunService:IsStudio() then
		warn("Saving is off for this test. Publish the place and turn on Studio access to API services to use it.")
		profile = { userId = player.UserId, data = Profiles.newData(), persistent = false }
	else
		-- Never play on blank data: saving it later would wipe the real progress.
		player:Kick("Your progress could not be loaded. Please rejoin in a few minutes.")
		return nil
	end

	if player.Parent == nil then
		Profiles.save(profile, true)
		return nil
	end
	-- These two last for the session and are never saved.
	profile.revision = 0
	profile.infiniteCash = false
	profiles[player] = profile
	return profile
end

function Profiles.get(player)
	return profiles[player]
end

-- Someone's data for looking at only: live while they play in this server, otherwise their last save. Nil without one.
function Profiles.peek(userId)
	for player, profile in profiles do
		if player.UserId == userId then
			return profile.data
		end
	end
	if not storeOk then
		return nil
	end
	local ok, saved = pcall(store.GetAsync, store, keyFor(userId))
	return if ok and saved and saved.data then fillMissing(saved.data) else nil
end

function Profiles.release(player)
	local profile = profiles[player]
	if profile then
		profiles[player] = nil
		releasing += 1
		if not Profiles.save(profile, true) and profile.persistent then
			task.wait(2)
			Profiles.save(profile, true)
		end
		releasing -= 1
	end
end

function Profiles.start()
	task.spawn(function()
		while true do
			task.wait(90)
			for _, profile in table.clone(profiles) do
				task.spawn(Profiles.save, profile, false)
			end
		end
	end)

	game:BindToClose(function()
		for _, player in Players:GetPlayers() do
			task.spawn(Profiles.release, player)
		end
		while releasing > 0 do
			task.wait()
		end
	end)
end

return Profiles
