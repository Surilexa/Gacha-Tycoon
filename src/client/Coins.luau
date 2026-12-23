-- Draws the money that belongs to this player and flies it to them when the server says it was collected.
local Shared = game:GetService("ReplicatedStorage").Shared
local TweenService = game:GetService("TweenService")

local Formulas = require(Shared.Formulas)
local Theme = require(script.Parent.Theme)

local Coins = {}
local coins = {}
local folder

function Coins.start(remote, getCollector)
	folder = Instance.new("Folder")
	folder.Name = "Coins"
	folder.Parent = workspace

	remote.OnClientEvent:Connect(function(kind, id, position, value, gear)
		if kind == "spawn" then
			local coin = Instance.new("Part")
			coin.Shape = Enum.PartType.Cylinder
			coin.Size = Vector3.new(0.3, 1.4, 1.4)
			coin.Color = Color3.fromRGB(255, 206, 70)
			coin.Material = Enum.Material.Neon
			coin.Anchored = true
			coin.CanCollide = false
			coin.CanQuery = false
			coin.CanTouch = false
			coin.CFrame = CFrame.new(position) * CFrame.Angles(0, math.random() * math.pi, 0)
			coin:SetAttribute("Value", value)
			if gear then
				-- Equipment is a glowing cube in its rarity colour under a tall beam, easy to spot in a fight.
				local color = Theme.rarityColor(Formulas.getGear(gear).Rarity)
				coin.Shape = Enum.PartType.Block
				coin.Size = Vector3.one * 1.8
				coin.Color = color
				local beam = Instance.new("Part")
				beam.Size = Vector3.new(0.5, 24, 0.5)
				beam.Color = color
				beam.Material = Enum.Material.Neon
				beam.Transparency = 0.6
				beam.Anchored = true
				beam.CanCollide = false
				beam.CanQuery = false
				beam.CanTouch = false
				beam.Position = position + Vector3.new(0, 12, 0)
				beam.Parent = coin
			end
			coin.Parent = folder
			coins[id] = coin
			return
		end

		local coin = coins[id]
		if not coin then
			return
		end
		coins[id] = nil
		coin:ClearAllChildren()
		local target = kind == "collect" and getCollector()
		if target then
			local tween = TweenService:Create(coin, TweenInfo.new(0.25), { Position = target, Size = Vector3.new(0.1, 0.4, 0.4) })
			tween.Completed:Connect(function()
				coin:Destroy()
			end)
			tween:Play()
		else
			coin:Destroy()
		end
	end)
end

-- Position of the closest coin, so the magnet pet can chase it.
function Coins.nearest(position, range)
	local best
	for _, coin in coins do
		local distance = (coin.Position - position).Magnitude
		if distance <= range then
			best, range = coin.Position, distance
		end
	end
	return best
end

return Coins
