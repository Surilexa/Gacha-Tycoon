-- Draws the money that belongs to this player and flies it to them when the server says it was collected.
local Shared = game:GetService("ReplicatedStorage").Shared
local RunService = game:GetService("RunService")

local GameConfig = require(Shared.GameConfig)
local Formulas = require(Shared.Formulas)
local Theme = require(script.Parent.Theme)

-- What a treasure chest is made of, on top of its box: { size, place, colour, glows }.
local WOOD, GOLD = Color3.fromRGB(122, 74, 42), Color3.fromRGB(255, 200, 70)
local CHEST = {
	{ Vector3.new(2.7, 0.7, 1.9), Vector3.new(0, 1, 0), Color3.fromRGB(146, 90, 50) }, { Vector3.new(2.5, 0.35, 1.3), Vector3.new(0, 1.5, 0), Color3.fromRGB(146, 90, 50) },
	{ Vector3.new(2.6, 0.16, 1.8), Vector3.new(0, 0.62, 0), GOLD, true }, { Vector3.new(0.5, 0.6, 0.2), Vector3.new(0, 0.6, -1), GOLD },
	{ Vector3.new(0.3, 2.5, 2), Vector3.new(-0.95, 0.2, 0), GOLD }, { Vector3.new(0.3, 2.5, 2), Vector3.new(0.95, 0.2, 0), GOLD },
	{ Vector3.new(0.7, 40, 0.7), Vector3.new(0, 21, 0), GOLD, true },
}

local SMALL = Vector3.new(0.1, 0.4, 0.4)

local Coins = {}
local coins = {}
local flying = {} -- collected ones on their way: { coin, from, size, start, seconds, turn }
local lastStart = 0 -- when the last of them sets off
local folder

-- The server counts a piece at once. On screen it lies there for a moment, waits its turn and then flies over, so that even
-- the fastest pet brings in a stream of coins that can be seen.
local function send(coin, target)
	local rules, now = GameConfig.Drops, os.clock()
	if coin:GetAttribute("Chest") then
		coin:Destroy() -- it was opened, and what was in it shows itself
		return
	end
	lastStart = math.clamp(lastStart + rules.FlyGap, now, now + rules.FlyQueue)
	table.insert(flying, {
		coin = coin, from = coin.Position, size = coin.Size,
		start = math.max(lastStart, (coin:GetAttribute("Since") or 0) + rules.Rest),
		seconds = math.clamp((target - coin.Position).Magnitude / rules.FlySpeed, rules.FlyLeast, rules.FlyMost),
		turn = math.random() * 2 * math.pi,
	})
end

-- It hops up and then falls towards whoever collects it, wherever they are by then.
local function fly(getCollector)
	local now, target = os.clock(), if #flying > 0 then getCollector() else nil
	for index = #flying, 1, -1 do
		local way = flying[index]
		local t = (now - way.start) / way.seconds
		if t >= 1 or not target or (target - way.from).Magnitude > GameConfig.Drops.FlyFurthest then
			table.remove(flying, index)
			way.coin:Destroy()
		elseif t > 0 then
			local at = way.from:Lerp(target, t * t) + Vector3.new(0, math.sin(math.min(t * 1.15, 1) * math.pi) * 3, 0)
			way.coin.CFrame = CFrame.new(at) * CFrame.Angles(0, way.turn + t * 9, 0)
			way.coin.Size = way.size:Lerp(SMALL, math.max(t - 0.6, 0) / 0.4)
		end
	end
end

function Coins.start(remote, getCollector)
	folder = Instance.new("Folder")
	folder.Name = "Coins"
	folder.Parent = workspace

	RunService.Heartbeat:Connect(function()
		fly(getCollector)
	end)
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
			coin:SetAttribute("Since", os.clock())
			if gear == "chest" then
				coin:SetAttribute("Chest", true)
				coin.Shape = Enum.PartType.Block
				coin.Size = Vector3.new(2.5, 1.3, 1.8)
				coin.Color = WOOD
				coin.Material = Enum.Material.SmoothPlastic
				coin.CFrame -= Vector3.new(0, 0.5, 0)
				for _, piece in CHEST do
					local part = coin:Clone()
					part.Size = piece[1]
					part.CFrame = coin.CFrame * CFrame.new(piece[2])
					part.Color = piece[3]
					part.Material = if piece[4] then Enum.Material.Neon else Enum.Material.SmoothPlastic
					part.Transparency = if piece[1].Y > 30 then 0.6 else 0
					part:ClearAllChildren()
					part.Parent = coin
				end
			elseif gear then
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
			send(coin, target)
		else
			coin:Destroy()
		end
	end)
end

-- Position of the closest coin the vac pet wants, so it can chase it. heading is how the player moves.
function Coins.nearest(position, vac, heading)
	local best, range = nil, vac.Radius
	for _, coin in coins do
		local distance = (coin.Position - position).Magnitude
		if distance <= range and not coin:GetAttribute("Chest") and Formulas.vacWants(vac, coin.Position - position, heading) then
			best, range = coin.Position, distance
		end
	end
	return best
end

return Coins
