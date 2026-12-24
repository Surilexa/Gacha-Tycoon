-- Turns down Roblox's own walking sound for every character, so it does not drown out the game.
local Players = game:GetService("Players")

local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)

local Footsteps = {}

local function quieten(sound)
	if sound.Name == "Running" and (sound:IsA("Sound") or sound:IsA("AudioPlayer")) then
		sound.Volume = GameConfig.FootstepVolume
	end
end

local function onCharacter(character)
	-- Roblox adds its sounds a moment after the character appears, and again if it is rebuilt.
	character.DescendantAdded:Connect(quieten)
	for _, item in character:GetDescendants() do
		quieten(item)
	end
end

local function onPlayer(player)
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		onCharacter(player.Character)
	end
end

function Footsteps.start()
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
end

return Footsteps
