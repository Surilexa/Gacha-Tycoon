-- Money and equipment on the ground. The server owns every drop; clients only draw the ones that belong to them.
local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)
local Formulas = require(game:GetService("ReplicatedStorage").Shared.Formulas)
local Profiles = require(script.Parent.Profiles)

local Drops = {}
local byPlayer = {}
local pulls = {} -- [player] = { at, ready = how many pieces the vac pet may fetch now, position = where the player was }
local nextId = 0
local remote

Drops.onCollected = nil -- set by Main: function(player)
Drops.onGear = nil -- set by Main: function(player, gear id, the star it brought or nil)
Drops.onChest = nil -- set by Main: function(player), when they open a treasure chest

local function collect(player, profile, index)
	local drop = table.remove(byPlayer[player], index)
	remote:FireClient(player, "collect", drop.id)
	if drop.chest then
		Drops.onChest(player)
	elseif drop.gear then
		local _, star = Formulas.addGear(profile.data, drop.gear)
		if Drops.onGear then
			Drops.onGear(player, drop.gear, star)
		end
	else
		profile.data.cash = math.min(profile.data.cash + drop.value, GameConfig.MaxCash)
	end
end

-- Pass a value for money, a gear id for equipment, or "chest" in its place for a treasure chest.
function Drops.spawn(player, position, value, gear)
	local profile = Profiles.get(player)
	if not profile then
		return
	end
	local list = byPlayer[player] or {}
	byPlayer[player] = list
	if #list >= GameConfig.Drops.MaxPerPlayer then
		collect(player, profile, if list[1].chest then 2 else 1)
	end
	nextId += 1
	local chest = gear == "chest"
	table.insert(list, {
		id = nextId, position = position, value = value, gear = if chest then nil else gear, chest = chest,
		expires = os.clock() + (if chest then GameConfig.Chests.Lifetime else GameConfig.Drops.Lifetime),
	})
	remote:FireClient(player, "spawn", nextId, position, value, gear)
end

-- Picks up what the player walks over, and lets their vac pet fetch the nearest pieces it wants within
-- its reach at its own pace.
function Drops.step(player, position)
	local profile, list = Profiles.get(player), byPlayer[player]
	if not profile or not list then
		return
	end
	local now, walk = os.clock(), Formulas.pickupRadius(profile.data)
	local vac = Formulas.vac(Formulas.vacNumber(profile.data))
	local pull = pulls[player] or { at = now, ready = 0, position = position }
	pulls[player] = pull
	pull.ready = if vac then math.min(pull.ready + (now - pull.at) * vac.Rate, math.max(1, vac.Rate * 0.5)) else 0
	local heading = (position - pull.position) / math.max(now - pull.at, 1 / 60)
	pull.at, pull.position = now, position
	local collected = false
	for index = #list, 1, -1 do
		local drop = list[index]
		if (drop.position - position).Magnitude <= walk then
			collect(player, profile, index)
			collected = true
		elseif now > drop.expires then
			if drop.gear then
				collect(player, profile, index) -- equipment is too rare to lose
			else
				table.remove(list, index)
				remote:FireClient(player, "expire", drop.id)
			end
		end
	end
	while pull.ready >= 1 do
		local best, nearest = nil, vac.Radius
		for index, drop in list do
			local distance = (drop.position - position).Magnitude
			if distance <= nearest and not drop.chest and Formulas.vacWants(vac, drop.position - position, heading) then
				best, nearest = index, distance
			end
		end
		if not best then
			break
		end
		collect(player, profile, best)
		pull.ready -= 1
		collected = true
	end
	if collected and Drops.onCollected then
		Drops.onCollected(player)
	end
end

-- Picks up everything at once, when the player goes to another zone.
function Drops.collectAll(player)
	local profile = Profiles.get(player)
	local list = profile and byPlayer[player] or {}
	for index = #list, 1, -1 do
		if list[index].chest then -- a chest has to be walked to
			remote:FireClient(player, "expire", table.remove(list, index).id)
		else
			collect(player, profile, index)
		end
	end
end

-- Drops that are lost: the player left the game or started over.
function Drops.forget(player)
	for _, drop in byPlayer[player] or {} do
		remote:FireClient(player, "expire", drop.id)
	end
	byPlayer[player] = nil
	pulls[player] = nil
end

function Drops.start(dropRemote)
	remote = dropRemote
end

return Drops
