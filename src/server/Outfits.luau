-- Puts the artifacts a player wears, or chose to look like, on their character, where everyone can see them.
local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local ArtifactModels = require(Shared.ArtifactModels)

local Outfits = {}
local looks = {} -- [player] = { [slot name] = artifact id }

local function dress(player, character)
	ArtifactModels.dress(character, looks[player] or {})
end

-- shown is from Formulas.artifactLooks. Only a real change touches the character.
function Outfits.wear(player, shown)
	local before = looks[player] or {}
	local same = true
	for _, slot in GameConfig.ArtifactSlots do
		same = same and before[slot.Name] == shown[slot.Name]
	end
	if not same then
		looks[player] = shown
		if player.Character then
			dress(player, player.Character)
		end
	end
end

function Outfits.watch(player)
	player.CharacterAppearanceLoaded:Connect(function(character)
		dress(player, character)
	end)
	if player.Character then
		dress(player, player.Character)
	end
end

function Outfits.forget(player)
	looks[player] = nil
end

return Outfits
