-- Players who play together. Everyone starts in a group of their own, and an accepted invite moves a player into the
-- group of whoever sent it. A group shares its arenas, so members in the same zone see and fight the same monsters.
local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)

local Groups = {}
local groups = {} -- [player] = { id, members = { players } }
local invites = {} -- [player invited] = { [player who invited] = when it runs out }
local nextId = 0

Groups.onChanged = nil -- set by Main: function(player) runs for everyone whose group menu changed

local function changed(players)
	for _, player in players do
		Groups.onChanged(player)
	end
end

function Groups.of(player)
	local group = groups[player]
	if not group then
		nextId += 1
		group = { id = nextId, members = { player } }
		groups[player] = group
	end
	return group
end

function Groups.invitesFor(player)
	local list = {}
	for from, ends in invites[player] or {} do
		if ends > os.clock() then
			table.insert(list, from)
		else
			invites[player][from] = nil
		end
	end
	return list
end

function Groups.invite(player, other)
	local group = Groups.of(player)
	if other == player or table.find(group.members, other) then
		return false, "They are already in your group."
	end
	if #group.members >= GameConfig.Group.Size then
		return false, "Your group is full."
	end
	invites[other] = invites[other] or {}
	if (invites[other][player] or 0) > os.clock() then
		return false, "They already have your invite."
	end
	invites[other][player] = os.clock() + GameConfig.Group.InviteTime
	changed({ other })
	return true
end

-- Takes the player out of their group. They get a fresh one when it is next asked for.
local function depart(player)
	local group = groups[player]
	groups[player] = nil
	if group then
		table.remove(group.members, table.find(group.members, player))
		changed(group.members)
	end
end

function Groups.accept(player, from)
	if not table.find(Groups.invitesFor(player), from) then
		return false, "That invite has run out."
	end
	local group = Groups.of(from)
	if #group.members >= GameConfig.Group.Size then
		return false, "That group is full."
	end
	invites[player][from] = nil
	depart(player)
	table.insert(group.members, player)
	groups[player] = group
	changed(group.members)
	return true
end

function Groups.decline(player, from)
	if invites[player] then
		invites[player][from] = nil
	end
	return true
end

function Groups.leave(player)
	if #Groups.of(player).members < 2 then
		return false, "You are not in a group."
	end
	depart(player)
	return true
end

function Groups.forget(player)
	depart(player)
	invites[player] = nil
	for _, list in invites do
		list[player] = nil
	end
end

return Groups
