-- Money and equipment on the ground. The server owns every drop; clients only draw the ones that belong to them.
local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)
local Formulas = require(game:GetService("ReplicatedStorage").Shared.Formulas)
local Profiles = require(script.Parent.Profiles)

local Drops = {}
local byPlayer = {}
local nextId = 0
local remote

Drops.onCollected = nil -- set by Main: function(player)
Drops.onGear = nil -- set by Main: function(player, gear id)

local function collect(player, profile, index)
	local drop = table.remove(byPlayer[player], index)
	remote:FireClient(player, "collect", drop.id)
	if drop.gear then
		profile.data.gear[drop.gear] = (profile.data.gear[drop.gear] or 0) + 1
		if Drops.onGear then
			Drops.onGear(player, drop.gear)
		end
	else
		profile.data.cash = math.min(profile.data.cash + drop.value, GameConfig.MaxCash)
	end
end

-- Pass a value for money, or a gear id for equipment.
function Drops.spawn(player, position, value, gear)
	local profile = Profiles.get(player)
	if not profile then
		return
	end
	local list = byPlayer[player] or {}
	byPlayer[player] = list
	if #list >= GameConfig.Drops.MaxPerPlayer then
		collect(player, profile, 1)
	end
	nextId += 1
	table.insert(list, { id = nextId, position = position, value = value, gear = gear, expires = os.clock() + GameConfig.Drops.Lifetime })
	remote:FireClient(player, "spawn", nextId, position, value, gear)
end

-- Picks up everything in reach of the player, or of the magnet pet once they own one.
function Drops.step(player, position)
	local profile, list = Profiles.get(player), byPlayer[player]
	if not profile or not list then
		return
	end
	local radius = Formulas.pickupRadius(profile.data.magnet)
	local collected = false
	for index = #list, 1, -1 do
		local drop = list[index]
		if (drop.position - position).Magnitude <= radius then
			collect(player, profile, index)
			collected = true
		elseif os.clock() > drop.expires then
			if drop.gear then
				collect(player, profile, index) -- equipment is too rare to lose
			else
				table.remove(list, index)
				remote:FireClient(player, "expire", drop.id)
			end
		end
	end
	if collected and Drops.onCollected then
		Drops.onCollected(player)
	end
end

-- Picks up everything at once, when the player goes to another zone.
function Drops.collectAll(player)
	local profile = Profiles.get(player)
	while profile and byPlayer[player] and #byPlayer[player] > 0 do
		collect(player, profile, #byPlayer[player])
	end
end

-- Drops that are lost: the player left the game or started over.
function Drops.forget(player)
	for _, drop in byPlayer[player] or {} do
		remote:FireClient(player, "expire", drop.id)
	end
	byPlayer[player] = nil
end

function Drops.start(dropRemote)
	remote = dropRemote
end

return Drops
