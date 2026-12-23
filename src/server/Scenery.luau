-- Builds the ground of a zone and dresses it with the stud models in ServerStorage.Art.
-- Apart from the floor everything here is for looks: nothing blocks players or mobs.
-- The models come from tests/pick-stud.luau, which puts the middle of each one's base at the origin.
local ServerStorage = game:GetService("ServerStorage")

local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)

local Scenery = {}

-- How far the ground carries on past the edge of the arena, so the zone does not end at a cliff.
local OUTSKIRTS = 34
-- Round ground is made of straight rows of blocks, so its edge steps like the stud trees and rocks do.
local ROW = 4

-- Trail is the worn path and boss ground. Pool is what fills the two hollows, and Glow makes it shine.
local THEMES = {
	Oak = { Trail = Color3.fromRGB(150, 112, 74), Pool = Color3.fromRGB(70, 150, 200) },
	Blossom = { Trail = Color3.fromRGB(196, 168, 140), Pool = Color3.fromRGB(96, 176, 206) },
	Frost = { Trail = Color3.fromRGB(142, 160, 180), Pool = Color3.fromRGB(150, 214, 240) },
	Glow = { Trail = Color3.fromRGB(122, 108, 152), Pool = Color3.fromRGB(56, 224, 208), Glow = true },
	Scorched = { Trail = Color3.fromRGB(58, 48, 46), Pool = Color3.fromRGB(255, 104, 28), Glow = true },
}

local function art(zone)
	local folder = ServerStorage:FindFirstChild("Art")
	local name = GameConfig.Zones[zone].Art
	return folder and name and folder:FindFirstChild(name)
end

function Scenery.has(zone)
	return art(zone) ~= nil
end

-- A round piece of studded ground. position is the middle of its surface.
function Scenery.round(name, position, radius, thickness, color, parent, solid)
	local row = if radius < 13 then ROW / 2 else ROW
	local rows = math.ceil(2 * radius / row)
	for index = 1, rows do
		local z = (index - (rows + 1) / 2) * row
		local half = math.sqrt(math.max(radius * radius - z * z, 0))
		half = math.floor(half / 2 + 0.5) * 2 -- whole studs, so the steps line up
		if half > 0 then
			local part = Instance.new("Part")
			part.Name = name
			part.Anchored = true
			part.CanCollide = solid or false
			part.CanQuery = solid or false
			part.CanTouch = false
			part.CastShadow = false
			part.Size = Vector3.new(half * 2, thickness, row)
			part.CFrame = CFrame.new(position + Vector3.new(0, -thickness / 2, z))
			part.Color = color
			part.Material = Enum.Material.Plastic
			part.TopSurface = Enum.SurfaceType.Studs
			part.Parent = parent
		end
	end
end

-- center is the middle of the arena's surface. The scenery is built in rings, from the middle outwards:
-- worn ground, small plants, a broken edge of rocks and bushes, then trees on banks that rise away from the arena.
-- Things are placed in clumps around one big piece, with sizes and gaps that vary, and never on a grid.
-- pitch is the distance to the middle of the next zone.
function Scenery.dress(zone, center, radius, passage, parent)
	local props = art(zone)
	local theme = THEMES[props.Name]
	local color = GameConfig.Zones[zone].Color
	local random = Random.new(zone) -- the same seed every time, so every server looks alike
	local pitch = 2 * radius + passage
	local folder = Instance.new("Folder")
	folder.Name = "Scenery" .. zone
	local openLeft, openRight = zone > 1, zone < #GameConfig.Zones
	-- { x, z, radius } of every big piece, so they do not grow through each other. It starts with the
	-- place where players arrive.
	local taken = { { -radius * 0.8, 0, 11 } }

	local function between(low, high)
		return low + (high - low) * random:NextNumber()
	end
	-- Props come in numbered variants: Tree1, Tree2 and so on.
	local variants = {}
	local function pick(kind)
		if not variants[kind] then
			variants[kind] = 0
			while props:FindFirstChild(kind .. variants[kind] + 1) do
				variants[kind] += 1
			end
		end
		return props[kind .. random:NextInteger(1, variants[kind])]
	end

	-- Puts a prop at x, z measured from the middle of the arena's surface. lean tips it a little.
	local function place(prop, x, z, scale, height, turn, lean)
		local spot = CFrame.new(center + Vector3.new(x, height or 0, z))
			* CFrame.Angles(between(-1, 1) * (lean or 0), turn or between(0, 2 * math.pi), between(-1, 1) * (lean or 0))
		for _, part in prop:GetChildren() do
			local copy = part:Clone()
			copy.Name = prop.Name
			copy.CastShadow = part.CastShadow and not prop.Name:find("^Low") -- small plants are too many to shade
			copy.Size = part.Size * scale
			copy.CFrame = spot * CFrame.new(part.CFrame.Position * scale) * part.CFrame.Rotation
			copy.Parent = folder
		end
	end
	local function round(name, x, z, size, top, thickness, tint)
		Scenery.round(name, center + Vector3.new(x, top, z), size, thickness, tint, folder)
	end

	-- Keeps the passages open, big pieces apart, and everything out of the neighbouring arenas.
	local function free(x, z, size)
		if math.abs(z) < 12 + size and math.abs(x) > radius * 0.6 and (if x > 0 then openRight else openLeft) then
			return false
		end
		local side = pitch - math.abs(x)
		if (if x > 0 then openRight else openLeft) and side * side + z * z < (radius + 3 + math.max(size, 0)) ^ 2 then
			return false
		end
		for _, other in taken do
			if (x - other[1]) ^ 2 + (z - other[2]) ^ 2 < math.max(size + other[3], 0) ^ 2 then
				return false
			end
		end
		return true
	end
	-- Tries a few spots in a ring and returns the first free one, or nothing.
	local function spotIn(inner, outer, size)
		for _ = 1, 14 do
			local angle, distance = between(0, 2 * math.pi), between(inner, outer)
			local x, z = math.cos(angle) * distance, math.sin(angle) * distance
			if free(x, z, size) then
				table.insert(taken, { x, z, size })
				return x, z
			end
		end
		return nil
	end
	-- Small plants crowded around a bigger piece. They stay off the arena when inner is given.
	local function skirt(x, z, spread, count, height, inner)
		for _ = 1, count do
			local angle, distance = between(0, 2 * math.pi), spread * between(0.6, 1.3)
			local px, pz = x + math.cos(angle) * distance, z + math.sin(angle) * distance
			if (not inner or px * px + pz * pz > inner * inner) and free(px, pz, -1000) and (math.abs(pz) > 12 or math.abs(px) < radius * 0.8) then
				place(pick("Low"), px, pz, between(0.8, 1.5), height)
			end
		end
	end

	-- Ground: the outer bank, then worn earth that winds from the entrance to the boss in overlapping patches.
	-- Neighbouring banks overlap, so odd and even zones sit at slightly different heights.
	local bankTop = -0.3 - 0.15 * (zone % 2)
	round("Bank", 0, 0, radius + OUTSKIRTS, bankTop, 3, color:Lerp(Color3.new(0, 0, 0), 0.14))
	local bossX = radius * 0.6
	for index = 1, 9 do
		local angle, distance = between(0, 2 * math.pi), radius * math.sqrt(between(0.02, 0.66))
		local tint = if index % 3 == 0 then color:Lerp(Color3.new(0, 0, 0), 0.08) else color:Lerp(Color3.new(1, 1, 0.8), between(0.06, 0.16))
		round("Patch", math.cos(angle) * distance, math.sin(angle) * distance, between(5, 11), 0.02 + index * 0.004, 0.4, tint)
	end
	for step = 0, 16 do
		local along = step / 16
		local x = -radius * 0.86 + along * (bossX + radius * 0.86)
		local z = math.sin(along * math.pi * 2) * 11 + between(-1.5, 1.5)
		round("Trail", x, z, between(3.8, 6), 0.08 + step * 0.004, 0.4, theme.Trail:Lerp(color, between(0, 0.22)))
	end
	round("BossGround", bossX, 0, 20, 0.17, 0.4, theme.Trail:Lerp(color, 0.45))
	round("BossGround", bossX, 0, 15, 0.22, 0.4, theme.Trail)
	round("BossGround", bossX, 0, 8, 0.27, 0.4, theme.Trail:Lerp(Color3.new(0, 0, 0), 0.2))

	-- Two hollows by the edge: a dark rim, then water, ice or lava, with rocks around it.
	for index, angle in { math.pi * between(0.3, 0.42), math.pi * between(1.55, 1.68) } do
		local size = between(7.5, 10)
		local distance = radius - size * 0.9
		local x, z = math.cos(angle) * distance, math.sin(angle) * distance
		table.insert(taken, { x, z, size })
		round("Rim", x, z, size + 1.6, 0.12, 0.4, theme.Trail:Lerp(Color3.new(0, 0, 0), 0.25))
		round("Pool", x, z, size, 0.16, 0.4, theme.Pool)
		round("Pool", x + between(-1, 1), z + between(-1, 1), size * 0.6, 0.19, 0.4, theme.Pool:Lerp(if theme.Glow then Color3.new(1, 1, 0.6) else Color3.new(0, 0, 0.2), 0.22))
		for step = 1, 7 do
			local turn = angle + index + step * 0.9 + between(-0.25, 0.25)
			place(pick(if step % 3 == 0 then "Bush" else "Rock"), x + math.cos(turn) * (size + 1.5), z + math.sin(turn) * (size + 1.5), between(0.35, 0.9), -0.2, nil, 0.1)
		end
	end
	if theme.Glow then
		for _, part in folder:GetChildren() do
			if part.Name == "Pool" then
				part.Material = Enum.Material.Neon
			end
		end
	end

	-- Broken walls, banners and rocks in a ring around the boss, open towards the path.
	for step = 1, 9 do
		local angle = math.pi + (step / 10) * 2 * math.pi + between(-0.12, 0.12)
		local distance = 20.5 + between(-1, 2)
		local x, z = bossX + math.cos(angle) * distance, math.sin(angle) * distance
		if x * x + z * z < (radius - 4) ^ 2 and free(x, z, 1) then
			table.insert(taken, { x, z, 3 })
			if step == 1 or step == 9 then
				place(pick("Banner"), x, z, 1.15, 0, -angle + math.pi / 2)
			elseif step % 3 == 0 then
				place(pick("Wall"), x, z, between(0.6, 0.8), -0.3, -angle + math.pi / 2, 0.04)
			else
				place(pick("Rock"), x, z, between(0.6, 1.1), -0.3, nil, 0.1)
			end
			skirt(x, z, 4, random:NextInteger(1, 3))
		end
	end

	-- Inside the arena: loose tufts that thin out towards the middle, lamps by the path and islands of rock.
	for _ = 1, 52 do
		local angle, distance = between(0, 2 * math.pi), radius * (1 - 0.75 * random:NextNumber() ^ 1.6) - 3
		local x, z = math.cos(angle) * distance, math.sin(angle) * distance
		if (x - bossX) ^ 2 + z * z > 18 ^ 2 and (math.abs(z) > 11 or math.abs(x) < radius * 0.8) and free(x, z, -1) then
			place(pick("Low"), x, z, between(0.7, 1.5))
		end
	end
	for index, along in { 0.16, 0.42, 0.68 } do
		local x = -radius * 0.86 + along * (bossX + radius * 0.86)
		local side = if index % 2 == 0 then 1 else -1
		local z = math.sin(along * math.pi * 2) * 11 + side * between(8, 10)
		table.insert(taken, { x, z, 3 })
		place(pick("Lamp"), x, z, between(0.9, 1.05), 0, between(-0.5, 0.5), 0.03)
	end
	for _ = 1, 6 do
		local x, z = spotIn(radius * 0.7, radius * 0.86, 5)
		if x then
			place(pick(if random:NextNumber() < 0.7 then "Rock" else "Fallen"), x, z, between(0.7, 1.1), -0.3, nil, 0.1)
			skirt(x, z, 5, random:NextInteger(2, 4))
		end
	end

	-- The edge: rocks and bushes of very different sizes pushed together, some half buried.
	local angle = between(0, 0.1)
	while angle < 2 * math.pi do
		local distance = radius + between(0, 4)
		local x, z = math.cos(angle) * distance, math.sin(angle) * distance
		local scale = 0.45 + 0.75 * random:NextNumber() ^ 1.7
		if free(x, z, -2) and (math.abs(z) > 14 or (if x > 0 then not openRight else not openLeft)) then
			local roll = random:NextNumber()
			local kind = if roll < 0.46 then "Rock" elseif roll < 0.9 then "Bush" elseif roll < 0.96 then "Fallen" else "Sapling"
			place(pick(kind), x, z, scale, -0.6 * scale, nil, 0.1)
		end
		angle += (1.6 + 5 * scale * between(0.6, 1.2)) / radius
	end

	-- Two landmarks tucked behind the edge near the entrance.
	for index, turn in { math.pi * 1.3, math.pi * 0.74 } do
		local distance = radius + 9
		local x, z = math.cos(turn) * distance, math.sin(turn) * distance
		table.insert(taken, { x, z, 8 })
		round("Bank", x, z, 9, 1.2, 4, color:Lerp(Color3.new(0, 0, 0), 0.06))
		place(props["Landmark" .. index], x, z, 1.25, 1.2, -turn - math.pi / 2 + between(-0.3, 0.3))
		skirt(x, z, 6, 3, 1.2, radius + 2)
	end

	-- Banks: stacked rounds of raised ground outside the edge, each topped with a clump of trees.
	for _ = 1, 18 do
		local size = between(7, 12)
		local x, z = spotIn(radius + size + 1, radius + OUTSKIRTS - size * 0.4, size * 0.75)
		if x then
			local levels = random:NextInteger(1, 3)
			local height = bankTop
			local shade = between(0, 0.14)
			for level = 1, levels do
				height += between(1.8, 3.2)
				local shift = (level - 1) * 1.2
				round("Bank", x + between(-shift, shift), z + between(-shift, shift), size * (1 - 0.24 * (level - 1)), height, 4, color:Lerp(Color3.new(0, 0, 0), math.max(shade + 0.09 - 0.04 * level, 0)))
			end
			-- Trees are sized by how tall they should be, because the packs' trees and mushrooms differ a lot.
			local function tree(px, pz, tall)
				local prop = pick("Tree")
				local size3 = prop:GetAttribute("Size")
				local scale = tall / size3.Y
				-- Wide crowns stay out of the arena, so they do not hide the fight from the camera.
				local room = math.sqrt(px * px + pz * pz) - radius + 2
				scale = math.min(scale, 2 * room / math.max(size3.X, size3.Z))
				place(prop, px, pz, scale, height - 0.4, nil, 0.04)
			end
			tree(x, z, between(20, 30))
			local reach = size * (1 - 0.24 * (levels - 1)) * 0.7
			for _ = 1, random:NextInteger(0, 1) do
				local turn = between(0, 2 * math.pi)
				local px, pz = x + math.cos(turn) * reach, z + math.sin(turn) * reach
				if math.abs(pz) > 18 then -- clear of the passages
					tree(px, pz, between(11, 16))
				end
			end
			skirt(x, z, reach * 0.8, random:NextInteger(2, 4), height - 0.1, radius + 2)
		end
	end
	-- Saplings, bushes and rocks fill the gaps between the banks.
	for _ = 1, 34 do
		local x, z = spotIn(radius + 6, radius + OUTSKIRTS - 3, 3)
		if x then
			local roll = random:NextNumber()
			place(pick(if roll < 0.45 then "Sapling" elseif roll < 0.8 then "Bush" else "Rock"), x, z, between(0.5, 1), bankTop - 0.2, nil, 0.07)
			skirt(x, z, 3.5, random:NextInteger(0, 2), bankTop, radius + 2)
		end
	end

	if openRight then
		place(props.Arch1, radius + passage / 2 - 3, 0, 1.75, -0.3, math.pi / 2)
	end
	folder.Parent = parent
end

return Scenery
