-- Puts the outfit a player wears on their character, where everyone can see them.
local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Formulas = require(Shared.Formulas)
local OutfitModels = require(Shared.OutfitModels)

local Outfits = {}
local looks = {} -- [player] = { [slot name] = accessory id }
local trails = {} -- [player] = shop item id

local avatars = setmetatable({}, { __mode = "k" }) -- [character] = the description of the player's own avatar, once it was changed
local dressing = setmetatable({}, { __mode = "k" }) -- [character] = true while its body changes, "again" when the looks changed since

-- Gives a character the body that clothes are made for, or its own back. This asks Roblox for the parts, so it can take a moment.
local function changeBody(character, worn)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local wanted = OutfitModels.needsBody(worn)
	if not humanoid or wanted == (character:GetAttribute("OutfitBody") == true) then
		return
	end
	local ok, problem = pcall(function()
		avatars[character] = avatars[character] or humanoid:GetAppliedDescription()
		-- What is worn hangs on the parts that are about to go.
		local old = character:FindFirstChild("Outfit")
		if old then
			old:Destroy()
		end
		humanoid:ApplyDescription(if wanted then OutfitModels.withBody(avatars[character]) else avatars[character])
	end)
	if ok then
		character:SetAttribute("OutfitBody", if wanted then true else nil)
	else
		warn("The body could not be changed: " .. tostring(problem))
	end
end

local function dress(player, character)
	if dressing[character] then
		dressing[character] = "again"
		return
	end
	repeat
		dressing[character] = true
		changeBody(character, looks[player] or {})
	until dressing[character] == true
	dressing[character] = nil
	OutfitModels.dress(character, looks[player] or {})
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
	for _, slot in GameConfig.AccessorySlots do
		same = same and before[slot.Name] == shown[slot.Name]
	end
	if not same then
		looks[player] = shown
		if player.Character then
			task.spawn(dress, player, player.Character)
		end
	end
end

function Outfits.watch(player)
	player.CharacterAppearanceLoaded:Connect(function(character)
		dress(player, character)
		ribbon(player, character)
	end)
	if player.Character and player:HasAppearanceLoaded() then
		task.spawn(dress, player, player.Character)
	end
end

function Outfits.forget(player)
	looks[player], trails[player] = nil, nil
end

return Outfits
