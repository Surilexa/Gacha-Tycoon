-- Where everyone is. Each group of players has its own copy of a zone, called an arena. An arena exists only while
-- somebody is in it, and the server keeps just a floor and the monsters for it: every player's own computer draws the
-- scenery of the one arena that player is in. So the cost depends on how many people are playing, never on how many
-- zones there are.
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Formulas = require(Shared.Formulas)
local Clock = require(script.Parent.Clock)
local Drops = require(script.Parent.Drops)
local Groups = require(script.Parent.Groups)
local Mobs = require(script.Parent.Mobs)
local Profiles = require(script.Parent.Profiles)

local SPACING = 800 -- far enough apart that nobody sees or reaches another arena
local FLOOR = Vector3.new(210, 8, 210)

local Arenas = {}
local arenas = {} -- [group id .. ":" .. zone] = arena
local where = {} -- [player] = arena
local usedSpots = {}
local folder

Arenas.onMoved = nil -- set by Battle: function(player, seconds) when their time jumps by this much, because every arena has its own

function Arenas.of(player)
	return where[player]
end

-- The time in the arena a player is in.
function Arenas.now(player)
	local arena = where[player]
	return if arena then Clock.now(arena.clock) else os.clock()
end

-- Sets how fast an arena runs: the slowest speed that somebody in it picked.
function Arenas.updatePace(arena)
	local pace = math.huge
	for player in arena.players do
		local profile = Profiles.get(player)
		pace = math.min(pace, if profile then Formulas.pace(profile.data) else math.huge)
	end
	pace = if pace < math.huge then pace else GameConfig.Speed.Base
	Clock.setPace(arena.clock, pace)
	for player in arena.players do
		player:SetAttribute("Pace", pace)
	end
	return pace
end

-- Sends a remote to everyone who can see what happens in an arena.
function Arenas.tell(arena, remote, ...)
	for player in arena.players do
		remote:FireClient(player, ...)
	end
end

local function open(key, zone, player)
	local spot = 1
	while usedSpots[spot] do
		spot += 1
	end
	usedSpots[spot] = true
	-- center is the middle of the ground.
	local arena = { key = key, zone = zone, spot = spot, center = Vector3.new(spot * SPACING, 0, 0), players = { [player] = true }, crowd = 1, mobs = {}, open = true, clock = Clock.new() }
	arenas[key] = arena
	local floor = Instance.new("Part")
	floor.Name = "Floor" .. spot
	floor.Anchored = true
	floor.Transparency = 1
	floor.Size = FLOOR
	floor.Position = arena.center - Vector3.new(0, FLOOR.Y / 2, 0)
	floor.Parent = folder
	arena.floor = floor
	Mobs.fill(arena)
	return arena
end

local function leave(player)
	local arena = where[player]
	if not arena then
		return
	end
	where[player] = nil
	arena.players[player] = nil
	arena.crowd -= 1
	if arena.crowd == 0 then
		arena.open = false
		arenas[arena.key] = nil
		usedSpots[arena.spot] = nil
		Mobs.clear(arena)
		arena.floor:Destroy()
	else
		Mobs.forget(arena, player)
		Arenas.updatePace(arena)
	end
end

local function place(player)
	local arena, character = where[player], player.Character
	if arena and character and character:FindFirstChild("HumanoidRootPart") then
		character:PivotTo(CFrame.new(arena.center + Vector3.new(-50, 4, 0)) * CFrame.Angles(0, -math.pi / 2, 0))
	end
end

-- Moves a player to their group's arena in a zone, making it if nobody is there yet.
function Arenas.enter(player, zone)
	local key = Groups.of(player).id .. ":" .. zone
	local arena = arenas[key]
	if arena and where[player] == arena then
		place(player)
		return
	end
	if arena then
		arena.players[player] = true
		arena.crowd += 1
	else
		arena = open(key, zone, player)
	end
	-- The old arena closes after the new one is ready, so the player always has ground under them.
	Drops.collectAll(player)
	local before = Arenas.now(player)
	leave(player)
	where[player] = arena
	Arenas.updatePace(arena)
	Arenas.onMoved(player, Arenas.now(player) - before)
	player:SetAttribute("Zone", zone)
	player:SetAttribute("Center", arena.center)
	place(player)
	for _, member in Groups.of(player).members do
		if member ~= player then
			Groups.onChanged(member) -- their menu shows where everyone is
		end
	end
end

-- Moves a player to the side of someone in the same arena.
function Arenas.placeBeside(player, other)
	local character = player.Character
	local root = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
	if where[player] and where[player] == where[other] and root and character and character:FindFirstChild("HumanoidRootPart") then
		character:PivotTo(root.CFrame * CFrame.new(4, 0.5, 2))
	end
end

-- True when someone else in the player's group is in that zone. Friends may visit zones they have not opened.
function Arenas.hasFriendIn(player, zone)
	for _, member in Groups.of(player).members do
		if member ~= player and where[member] and where[member].zone == zone then
			return true
		end
	end
	return false
end

function Arenas.forget(player)
	leave(player)
end

local function onCharacter(player, character)
	character:WaitForChild("HumanoidRootPart")
	task.wait() -- Roblox moves a new character to a spawn point first
	place(player)
end

function Arenas.watch(player)
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
end

function Arenas.start()
	folder = Instance.new("Folder")
	folder.Name = "Arenas"
	-- Somewhere to stand while a player's progress loads.
	local pad = Instance.new("SpawnLocation")
	pad.Name = "Waiting"
	pad.Anchored = true
	pad.Neutral = true
	pad.Size = Vector3.new(40, 1, 40)
	pad.Position = Vector3.new(0, -0.5, 0)
	pad.Transparency = 1
	pad.Parent = folder
	folder.Parent = workspace
	Mobs.start()
end

return Arenas
