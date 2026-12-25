-- Builds the ground of a zone and dresses it with the stud models in ReplicatedStorage.Art.
-- Everything here is for looks: nothing blocks players or mobs, and the server never sees it.
-- The models come from tests/pick-stud.luau, which puts the middle of each one's base at the origin.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formulas = require(ReplicatedStorage.Shared.Formulas)

local Scenery = {}

-- How far the ground carries on past the edge of the arena, so the zone does not end at a cliff.
local OUTSKIRTS = 34
-- Round ground is made of straight rows of blocks, so its edge steps like the stud trees and rocks do.
local ROW = 4
local WOOD, WOOD_DARK = Color3.fromRGB(150, 104, 62), Color3.fromRGB(116, 78, 46)

-- Trail is the worn path and boss ground. Pool is what fills the two hollows, and Glow makes it shine.
local THEMES = {
	Oak = { Trail = Color3.fromRGB(150, 112, 74), Pool = Color3.fromRGB(70, 150, 200) },
	Blossom = { Trail = Color3.fromRGB(196, 168, 140), Pool = Color3.fromRGB(96, 176, 206) },
	Frost = { Trail = Color3.fromRGB(142, 160, 180), Pool = Color3.fromRGB(150, 214, 240) },
	Glow = { Trail = Color3.fromRGB(122, 108, 152), Pool = Color3.fromRGB(56, 224, 208), Glow = true },
	Scorched = { Trail = Color3.fromRGB(58, 48, 46), Pool = Color3.fromRGB(255, 104, 28), Glow = true },
}

local function art(config)
	local folder = ReplicatedStorage:FindFirstChild("Art")
	return folder and config.Art and folder:FindFirstChild(config.Art)
end

-- One plain block that is only there to be seen. position is its middle.
function Scenery.piece(name, size, position, color, parent)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Size = size
	part.CFrame = CFrame.new(position)
	part.Color = color
	part.Material = Enum.Material.Plastic
	part.Parent = parent
	return part
end

-- A round piece of studded ground. position is the middle of its surface.
function Scenery.round(name, position, radius, thickness, color, parent)
	local row = if radius < 13 then ROW / 2 else ROW
	local rows = math.ceil(2 * radius / row)
	for index = 1, rows do
		local z = (index - (rows + 1) / 2) * row
		local half = math.sqrt(math.max(radius * radius - z * z, 0))
		half = math.floor(half / 2 + 0.5) * 2 -- whole studs, so the steps line up
		if half > 0 then
			local part = Scenery.piece(name, Vector3.new(half * 2, thickness, row), position + Vector3.new(0, -thickness / 2, z), color, parent)
			part.TopSurface = Enum.SurfaceType.Studs
		end
	end
end

-- The layouts ------------------------------------------------------------------------------------------
-- There are five, and Formulas.layout deals them out over the zones. Each draws the ground and what stands inside the arena:
-- the way from the entrance to the boss, the water and the landmarks. here holds the tools that Scenery.dress hands over;
-- places are x (the entrance is at -radius, the boss at bossX) and z. What a layout returns shapes the edge:
--   Trees: banks with trees around the arena. Levels: how many steps those banks have at least and at most.
--   Edge: the shares of rocks, bushes, fallen logs and broken walls along the edge; the rest are saplings.
--   Landmarks: where the two big pieces stand, in half turns from the boss's side.
local LAYOUTS = {}

-- The winding path, with a pond on either side.
LAYOUTS[1] = function(here)
	local start = -here.radius * 0.86
	local function bend(along)
		return math.sin(along * math.pi * 2) * 11
	end
	for step = 0, 16 do
		here.trail(start + step / 16 * (here.bossX - start), bend(step / 16))
	end
	for _, angle in { here.between(0.3, 0.42), here.between(1.55, 1.68) } do
		local size = here.between(7.5, 10)
		here.pond(math.cos(angle * math.pi) * (here.radius - size * 0.9), math.sin(angle * math.pi) * (here.radius - size * 0.9), size)
	end
	for index, along in { 0.16, 0.42, 0.68 } do
		here.lamp(start + along * (here.bossX - start), bend(along) + (if index % 2 == 0 then 1 else -1) * here.between(8, 10))
	end
	return { Trees = 18, Levels = { 1, 3 }, Edge = { 0.46, 0.44, 0.06, 0 }, Landmarks = { 1.3, 0.74 } }
end

-- A river from one side to the other, and a wooden bridge where the straight path crosses it.
LAYOUTS[2] = function(here)
	local start, far = -here.radius * 0.86, here.radius + 30
	local function course(z)
		return -14 + 9 * math.sin(z / 17)
	end
	for step = 0, 14 do
		here.trail(start + step / 14 * (here.bossX - start), 2 * math.sin(step * 0.9))
	end
	for row = 0, math.floor(2 * far / ROW) do
		local z = -far + row * ROW
		local x = math.floor(course(z) / 2 + 0.5) * 2
		-- It lies a little lower outside the arena, as the ground there does.
		local low = if math.abs(z) > here.radius + 2 then -0.32 else 0
		here.strip("Rim", x, z, 16, 0.15 + low, "Rim")
		here.strip("Pool", x, z, 12, 0.19 + low, "Pool")
		here.strip("Pool", x + (if row % 2 == 0 then 0 else 2), z, 4, 0.22 + low, "Deep")
		if row % 2 == 0 then
			here.take(x, z, 7)
			if math.abs(z) > 10 then
				for _, side in { 1, -1 } do
					if here.between(0, 1) < 0.62 then
						here.place(here.pick(if here.between(0, 1) < 0.6 then "Rock" else "Bush"), x + side * here.between(8, 9.5), z, here.between(0.3, 0.75), -0.2 + low, nil, 0.1)
					end
				end
			end
		end
	end
	local x = math.floor(course(0) / 2 + 0.5) * 2
	for plank = -5, 5 do
		here.block("Bridge", x + plank * 2, 0, Vector3.new(1.8, 0.5, 11), 0.3, if plank % 2 == 0 then WOOD else WOOD_DARK)
	end
	for _, side in { 1, -1 } do
		here.block("Bridge", x, side * 5.6, Vector3.new(22, 0.5, 0.7), 2.4, WOOD)
		for post = -2, 2 do
			here.block("Bridge", x + post * 5, side * 5.6, Vector3.new(0.9, 3, 0.9), 2.9, WOOD_DARK)
		end
	end
	here.lamp(x - 14, 8)
	here.lamp(x + 14, -8)
	here.lamp(16, 8)
	return { Trees = 15, Levels = { 1, 2 }, Edge = { 0.32, 0.4, 0.14, 0 }, Landmarks = { 1.3, 0.72 } }
end

-- The ruins: a paved square inside broken walls where four paths meet, below high terraces.
LAYOUTS[3] = function(here)
	local middle, size = -14, 16
	for step = 0, 5 do
		here.trail(-here.radius * 0.86 + step * 5.4, 0)
	end
	for step = 0, 3 do
		here.trail(middle + size + step * 5, 0)
	end
	for _, side in { 1, -1 } do
		for step = 0, 8 do
			here.trail(middle + step * 0.7, side * (size + step * 4.8))
		end
	end
	here.floor("Trail", middle, 0, size + 2, 0.17, "Dark")
	here.floor("Trail", middle, 0, size, 0.2, "Stone")
	here.floor("Trail", middle, 0, 9, 0.23, "Dark")
	here.floor("Trail", middle, 0, 7, 0.26, "Stone")
	here.floor("Trail", middle, 0, 2.6, 0.29, "Dark")
	-- A banner between a broken wall and a rock in every quarter, open where the paths come in.
	for quarter = 0, 3 do
		for step, turn in { 0.17, 0.25, 0.33 } do
			local angle = (quarter / 2 + turn) * math.pi
			local x, z = middle + math.cos(angle) * (size + 2), math.sin(angle) * (size + 2)
			here.take(x, z, 3.5)
			here.place(here.pick(if step == 2 then "Banner" elseif (step == 1) == (quarter % 2 == 0) then "Wall" else "Rock"), x, z, if step == 2 then 1.05 else here.between(0.55, 0.8), if step == 2 then 0 else -0.3, -angle + math.pi / 2, 0.03)
			here.skirt(x, z, 4, 2)
		end
	end
	for _, side in { 1, -1 } do
		here.lamp(middle + 5 + here.between(-1, 1), side * 34)
		here.lamp(middle - 4 + here.between(-1, 1), side * 46)
	end
	return { Trees = 12, Levels = { 2, 4 }, Edge = { 0.58, 0.33, 0.04, 0.04 }, Landmarks = { 0.6, 1.42 } }
end

-- A lake that fills one side of the arena, an island in it, a pier, and a path that swings around the other side.
LAYOUTS[4] = function(here)
	local start = -here.radius * 0.86
	local lakeX, lakeZ, size = -8, here.radius - 8, 30
	here.floor("Rim", lakeX, lakeZ, size + 2, 0.1, "Rim")
	here.floor("Pool", lakeX, lakeZ, size, 0.14, "Pool")
	here.floor("Pool", lakeX + 2, lakeZ + 4, size * 0.62, 0.17, "Deep")
	here.take(lakeX, lakeZ, size)
	for step = 0, 18 do
		local along = step / 18
		here.trail(start + along * (here.bossX - start), -18 * math.sin(along * math.pi))
	end
	for step = 0, 5 do
		here.trail(-8, -14 + step * 5.2)
	end
	for plank = 0, 7 do
		here.block("Bridge", -8, lakeZ - size - 3 + plank * 2, Vector3.new(6, 0.5, 1.8), 0.42, if plank % 2 == 0 then WOOD else WOOD_DARK)
	end
	for _, side in { 1, -1 } do
		here.block("Bridge", -8 + side * 3, lakeZ - size + 12, Vector3.new(0.9, 3, 0.9), 2.2, WOOD_DARK)
	end
	here.floor("Bank", lakeX + 9, lakeZ + 3, 7, 1, "Grass", 2)
	here.place(here.pick("Sapling"), lakeX + 9, lakeZ + 3, 1.3, 0.9)
	for step = 1, 6 do
		local angle = step * 1.05 + here.between(-0.2, 0.2)
		here.place(here.pick(if step % 2 == 0 then "Rock" else "Bush"), lakeX + 9 + math.cos(angle) * 6, lakeZ + 3 + math.sin(angle) * 6, here.between(0.35, 0.6), 0.6, nil, 0.1)
	end
	-- Stones and reeds along the shore, with a gap for the pier.
	for step = 0, 15 do
		local angle = (1.04 + step / 15 * 0.92) * math.pi
		if math.abs(math.cos(angle)) > 0.2 then
			here.place(here.pick(if step % 3 == 0 then "Rock" else "Bush"), lakeX + math.cos(angle) * (size + 1.5), lakeZ + math.sin(angle) * (size + 1.5), here.between(0.3, 0.8), -0.2, nil, 0.1)
		end
	end
	here.lamp(-14, lakeZ - size - 4)
	here.lamp(-26, -24)
	here.lamp(12, -26)
	return { Trees = 13, Levels = { 1, 1 }, Edge = { 0.3, 0.54, 0.05, 0 }, Landmarks = { 1.36, 1.72 } }
end

-- A round spring in the middle, a road around it with four lamps, and a thick forest close by.
LAYOUTS[5] = function(here)
	local middle, road = -10, 20
	for step = 0, 23 do
		local angle = step / 24 * 2 * math.pi
		here.trail(middle + math.cos(angle) * road, math.sin(angle) * road)
	end
	for step = 0, 4 do
		here.trail(-here.radius * 0.86 + step * 5.4, 0)
	end
	for step = 0, 2 do
		here.trail(middle + road + step * 5, 0)
	end
	here.pond(middle, 0, 11)
	for step = 0, 3 do
		local angle = (step / 2 + 0.25) * math.pi
		here.lamp(middle + math.cos(angle) * 27, math.sin(angle) * 27)
	end
	for _, side in { 1, -1 } do
		here.pond(middle + 22 * side, side * 50, 6)
	end
	return { Trees = 24, Levels = { 1, 2 }, Edge = { 0.24, 0.46, 0.14, 0 }, Landmarks = { 0.5, 1.28 } }
end

-- center is the middle of the arena's surface. The scenery is built in rings, from the middle outwards:
-- worn ground, small plants, a broken edge of rocks and bushes, then trees on banks that rise away from the arena.
-- Things are placed in clumps around one big piece, with sizes and gaps that vary, and never on a grid.
-- pause runs before every piece. It may wait, and returns false to stop.
function Scenery.dress(zone, center, radius, parent, pause)
	local config = Formulas.zone(zone)
	local props = art(config)
	if not props then
		return
	end
	local theme = THEMES[props.Name]
	local color, cycle = config.Color, config.Cycle
	local trail, pool = Formulas.tint(theme.Trail, cycle), Formulas.tint(theme.Pool, cycle)
	local random = Random.new(zone) -- the same seed every time, so a zone looks alike whenever it is visited
	local folder = Instance.new("Folder")
	folder.Name = "Scenery"
	folder.Parent = parent
	-- { x, z, radius } of every big piece, so they do not grow through each other. It starts with the
	-- places where players arrive and where the portals stand.
	local taken = { { -radius * 0.8, 0, 11 }, { radius * 0.92, 0, 7 }, { -radius * 0.92, 0, 7 } }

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
		if not pause() then
			coroutine.yield() -- never resumed: the arena this was for is gone
		end
		local spot = CFrame.new(center + Vector3.new(x, height or 0, z))
			* CFrame.Angles(between(-1, 1) * (lean or 0), turn or between(0, 2 * math.pi), between(-1, 1) * (lean or 0))
		for _, part in prop:GetChildren() do
			local copy = part:Clone()
			copy.Name = prop.Name
			copy.CastShadow = part.CastShadow and not prop.Name:find("^Low") -- small plants are too many to shade
			copy.Size = part.Size * scale
			copy.Color = Formulas.tint(part.Color, cycle)
			copy.CFrame = spot * CFrame.new(part.CFrame.Position * scale) * part.CFrame.Rotation
			copy.Parent = folder
		end
	end
	local function round(name, x, z, size, top, thickness, tint)
		Scenery.round(name, center + Vector3.new(x, top, z), size, thickness, tint, folder)
	end

	-- Keeps the ways to the portals open and big pieces apart.
	local function free(x, z, size)
		if math.abs(z) < 9 + size and math.abs(x) > radius * 0.6 and math.abs(x) < radius + 4 then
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

	-- Ground: the outer bank and patches of other shades, then what the layout of this zone draws on it.
	local bankTop = -0.3
	round("Bank", 0, 0, radius + OUTSKIRTS, bankTop, 3, color:Lerp(Color3.new(0, 0, 0), 0.14))
	local bossX = radius * 0.6
	for index = 1, 9 do
		local angle, distance = between(0, 2 * math.pi), radius * math.sqrt(between(0.02, 0.66))
		local tint = if index % 3 == 0 then color:Lerp(Color3.new(0, 0, 0), 0.08) else color:Lerp(Color3.new(1, 1, 0.8), between(0.06, 0.16))
		round("Patch", math.cos(angle) * distance, math.sin(angle) * distance, between(5, 11), 0.02 + index * 0.004, 0.4, tint)
	end
	-- Every other time a layout is the other way around.
	local side = if random:NextInteger(1, 2) == 1 then 1 else -1
	local dark = trail:Lerp(Color3.new(0, 0, 0), 0.25)
	local colors = {
		Rim = dark, Pool = pool, Deep = pool:Lerp(if theme.Glow then Color3.new(1, 1, 0.6) else Color3.new(0, 0, 0.2), 0.22),
		Dark = dark, Stone = trail:Lerp(Color3.fromRGB(172, 172, 180), 0.5), Grass = color:Lerp(Color3.new(0, 0, 0), 0.06),
	}
	local steps = 0
	local here = { radius = radius, bossX = bossX, between = between, pick = pick }
	function here.place(prop, x, z, ...)
		place(prop, x, z * side, ...)
	end
	function here.skirt(x, z, ...)
		skirt(x, z * side, ...)
	end
	-- Keeps other big pieces away from a place.
	function here.take(x, z, size)
		table.insert(taken, { x, z * side, size })
	end
	-- One patch of worn earth. A path is a row of them, and each lies a little higher than the last.
	function here.trail(x, z)
		round("Trail", x, z * side + between(-1.2, 1.2), between(3.8, 6), 0.05 + steps % 24 * 0.003, 0.4, trail:Lerp(color, between(0, 0.22)))
		steps += 1
	end
	function here.floor(name, x, z, size, top, tint, thickness)
		round(name, x, z * side, size, top, thickness or 0.4, colors[tint])
	end
	-- One row of studded ground, as wide as asked.
	function here.strip(name, x, z, wide, top, tint)
		local row = Scenery.piece(name, Vector3.new(wide, 0.6, ROW), center + Vector3.new(x, top - 0.3, z * side), colors[tint], folder)
		row.TopSurface = Enum.SurfaceType.Studs
	end
	function here.block(name, x, z, size, top, tint)
		Scenery.piece(name, size, center + Vector3.new(x, top - size.Y / 2, z * side), Formulas.tint(tint, cycle), folder).CastShadow = true
	end
	function here.lamp(x, z)
		here.take(x, z, 3)
		here.place(pick("Lamp"), x, z, between(0.9, 1.05), 0, between(-0.5, 0.5), 0.03)
	end
	-- A hollow: a dark rim, then water, ice or lava, with rocks around it.
	function here.pond(x, z, size)
		here.take(x, z, size)
		here.floor("Rim", x, z, size + 1.6, 0.14, "Rim")
		here.floor("Pool", x, z, size, 0.18, "Pool")
		here.floor("Pool", x + between(-1, 1), z + between(-1, 1), size * 0.6, 0.21, "Deep")
		local first = between(0, 2 * math.pi)
		for step = 1, 7 do
			local turn = first + step * 0.9 + between(-0.25, 0.25)
			here.place(pick(if step % 3 == 0 then "Bush" else "Rock"), x + math.cos(turn) * (size + 1.5), z + math.sin(turn) * (size + 1.5), between(0.35, 0.9), -0.2, nil, 0.1)
		end
	end
	local edge = LAYOUTS[Formulas.layout(zone)](here)
	round("BossGround", bossX, 0, 20, 0.17, 0.4, trail:Lerp(color, 0.45))
	round("BossGround", bossX, 0, 15, 0.22, 0.4, trail)
	round("BossGround", bossX, 0, 8, 0.27, 0.4, trail:Lerp(Color3.new(0, 0, 0), 0.2))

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

	-- Inside the arena: loose tufts that thin out towards the middle, and islands of rock.
	for _ = 1, 52 do
		local angle, distance = between(0, 2 * math.pi), radius * (1 - 0.75 * random:NextNumber() ^ 1.6) - 3
		local x, z = math.cos(angle) * distance, math.sin(angle) * distance
		if (x - bossX) ^ 2 + z * z > 18 ^ 2 and (math.abs(z) > 11 or math.abs(x) < radius * 0.8) and free(x, z, -1) then
			place(pick("Low"), x, z, between(0.7, 1.5))
		end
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
		if free(x, z, -2) then
			local roll = random:NextNumber()
			local kind = "Sapling"
			for index, name in { "Rock", "Bush", "Fallen", "Wall" } do
				if roll < edge.Edge[index] then
					kind = name
					break
				end
				roll -= edge.Edge[index]
			end
			-- Walls stand along the edge.
			place(pick(kind), x, z, if kind == "Wall" then math.min(scale, 0.8) else scale, -0.6 * scale, if kind == "Wall" then -angle + math.pi / 2 else nil, 0.1)
		end
		angle += (1.6 + 5 * scale * between(0.6, 1.2)) / radius
	end

	-- Two landmarks tucked behind the edge.
	for index, share in edge.Landmarks do
		local turn = share * math.pi * side
		local distance = radius + 9
		local x, z = math.cos(turn) * distance, math.sin(turn) * distance
		table.insert(taken, { x, z, 8 })
		round("Bank", x, z, 9, 1.2, 4, color:Lerp(Color3.new(0, 0, 0), 0.06))
		place(props["Landmark" .. index], x, z, 1.25, 1.2, -turn - math.pi / 2 + between(-0.3, 0.3))
		skirt(x, z, 6, 3, 1.2, radius + 2)
	end

	-- Banks: stacked rounds of raised ground outside the edge, each topped with a clump of trees.
	for _ = 1, edge.Trees do
		local size = between(7, 12)
		local x, z = spotIn(radius + size + 1, radius + OUTSKIRTS - size * 0.4, size * 0.75)
		if x then
			local levels = random:NextInteger(edge.Levels[1], edge.Levels[2])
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
				if math.abs(pz) > 18 then -- clear of the portals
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
end

return Scenery
