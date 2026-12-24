-- Puts the artifacts and accessories a player wears, or chose to look like, on their character, where everyone can see them.
local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Formulas = require(Shared.Formulas)
local ArtifactModels = require(Shared.ArtifactModels)

local Outfits = {}
local looks = {} -- [player] = { [slot name] = artifact or accessory id }
local trails = {} -- [player] = shop item id

local function dress(player, character)
	ArtifactModels.dress(character, looks[player] or {})
end

-- A ribbon of light behind the player, as wide as their back is tall.
local function ribbon(player, character)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	for _, name in { "ShopTrail", "ShopTrailTop", "ShopTrailBottom" } do
		local old = root:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	local item = Formulas.getShopItem(trails[player] or "")
	if not item then
		return
	end
	local ends = {}
	for name, height in { ShopTrailTop = 0.8, ShopTrailBottom = -1.6 } do
		local point = Instance.new("Attachment")
		point.Name = name
		point.CFrame = CFrame.new(0, height, 0.6)
		point.Parent = root
		ends[name] = point
	end
	local trail = Instance.new("Trail")
	trail.Name = "ShopTrail"
	trail.Attachment0, trail.Attachment1 = ends.ShopTrailTop, ends.ShopTrailBottom
	trail.Color = ColorSequence.new(item.Colors[1], item.Colors[2])
	trail.Transparency = NumberSequence.new(0.35, 1)
	trail.WidthScale = NumberSequence.new(1, 0.2)
	trail.LightEmission = 0.5
	trail.Lifetime = 0.9
	trail.Parent = root
end

-- id is a trail from the shop, or "" for none.
function Outfits.trail(player, id)
	if (trails[player] or "") ~= id then
		trails[player] = id
		if player.Character then
			ribbon(player, player.Character)
		end
	end
end

-- shown is from Formulas.looks. Only a real change touches the character.
function Outfits.wear(player, shown)
	local before = looks[player] or {}
	local same = true
	for _, slots in { GameConfig.ArtifactSlots, GameConfig.AccessorySlots } do
		for _, slot in slots do
			same = same and before[slot.Name] == shown[slot.Name]
		end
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
		ribbon(player, character)
	end)
	if player.Character then
		dress(player, player.Character)
	end
end

function Outfits.forget(player)
	looks[player], trails[player] = nil, nil
end

return Outfits
