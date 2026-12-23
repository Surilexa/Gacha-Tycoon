-- What companions' attacks look like: spells from the mages, and slashes and shockwaves from the melee fighters.
-- Each is built from a few glowing blocks, with particles from ReplicatedStorage.Effects on top. These are visuals
-- only: the server works out the damage. A companion's Vfx and Glow in GameConfig pick the attack and its colour.
local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)
local Formulas = require(game:GetService("ReplicatedStorage").Shared.Formulas)
local Effects = require(script.Parent.Effects)

local PLAIN = Color3.fromRGB(255, 240, 190) -- for companions without a Glow
local RING = 10 -- blocks in the circle under an enemy
local INNER = 4 -- bars in the square inside it

local Spells = {}
local folder
local spare = {} -- finished blocks, kept to be used again
local blocks = 0
local running = {}
local fields = {} -- [companion's body] = the circle it keeps under its enemy

-- Blocks -------------------------------------------------------------------------------------------------

local function take(name, size, color)
	local part = table.remove(spare)
	if not part then
		if blocks >= GameConfig.Vfx.MaxBlocks then
			return nil
		end
		blocks += 1
		part = Instance.new("Part")
		part.Material = Enum.Material.Neon
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Parent = folder
	end
	part.Name = name
	part.Size = size
	part.Color = color
	part.Transparency = 1 -- until its attack places it
	return part
end

local function giveBack(parts)
	for _, part in parts do
		part.Name = "Spare"
		part.Transparency = 1
		table.insert(spare, part)
	end
end

-- Runs draw(t) on every frame with t from 0 to 1, after an optional wait, then gives the blocks back.
local function play(wait, seconds, parts, draw, finish)
	table.insert(running, { time = -wait, seconds = seconds, parts = parts, draw = draw, finish = finish })
end

local function place(part, frame, transparency, size)
	part.CFrame = frame
	part.Transparency = transparency
	if size then
		part.Size = size
	end
end

local function giveHidden(parts)
	for _, part in parts do
		part.Transparency = 1
	end
end

-- Asks for several blocks at once. Returns nil when too much is already on screen.
local function takeMany(count, name, color)
	local parts = {}
	for index = 1, count do
		local part = take(name, Vector3.one, color)
		if not part then
			giveBack(parts)
			return nil
		end
		parts[index] = part
	end
	return parts
end

local function fadeOut(t)
	return math.clamp((t - 0.55) / 0.45, 0, 1)
end

local function tooFar(position)
	local camera = workspace.CurrentCamera
	return camera ~= nil and (camera.CFrame.Position - position).Magnitude > GameConfig.Vfx.ViewDistance
end

-- Building pieces ----------------------------------------------------------------------------------------
-- hit describes one attack: from, target (positions), ground (a height), reach (half the enemy's width),
-- body (the companion), mob (nil for a cast or once it is dead), glow and light (colours).

-- A turning circle on the ground around the enemy. It stays while the companion keeps casting.
local function field(hit, radius)
	local circle = fields[hit.body]
	if not circle then
		local parts = takeMany(RING + INNER, "Field", hit.glow)
		if not parts then
			return
		end
		circle = { parts = parts, size = 0, turn = 0 }
		fields[hit.body] = circle
	end
	circle.mob, circle.ground, circle.radius = hit.mob, hit.ground, radius
	circle.at = hit.target
	circle.remaining = 1.4
	Effects.burst("SpellCircle", Vector3.new(hit.target.X, hit.ground + 0.15, hit.target.Z), hit.glow, radius / 3)
end

local function stepFields(delta)
	for body, circle in fields do
		circle.remaining -= delta
		if circle.mob and circle.mob.Parent then
			circle.at = circle.mob.Position
		end
		circle.size = math.clamp(circle.size + (if circle.remaining > 0 then 5 else -4) * delta, 0, 1)
		circle.turn += delta * 0.9
		if circle.size <= 0 then
			giveBack(circle.parts)
			fields[body] = nil
			continue
		end
		local radius = circle.radius * circle.size
		local middle = CFrame.new(circle.at.X, circle.ground + 0.12, circle.at.Z) * CFrame.Angles(0, circle.turn, 0)
		local bar = 0.2 + radius * 0.04
		for index = 1, RING do
			local long = index % 2 == 0
			place(circle.parts[index], middle * CFrame.Angles(0, index / RING * 2 * math.pi, 0) * CFrame.new(0, 0, -radius), 0.15,
				if long then Vector3.new(radius * 0.56, 0.12, bar) else Vector3.new(bar * 2, 0.16, bar * 2))
		end
		-- The square turns the other way.
		for index = 1, INNER do
			place(circle.parts[RING + index], middle * CFrame.Angles(0, -2.5 * circle.turn + index * math.pi / 2, 0) * CFrame.new(0, 0, -radius * 0.55), 0.35,
				Vector3.new(radius * 1.1, 0.1, bar * 0.7))
		end
	end
end

-- A crescent that sweeps from one side to the other. tilt turns it: 0 is level, 90 is straight down.
local function slash(hit, tilt, direction, width, color)
	local count = 9
	local parts = takeMany(count, "Slash", color or hit.glow)
	if not parts then
		return
	end
	local ahead = Vector3.new(hit.target.X, hit.from.Y, hit.target.Z)
	local distance = (ahead - hit.from).Magnitude
	if distance < 0.5 then
		giveBack(parts)
		return
	end
	-- The middle of the crescent meets the front of the enemy, so a big enemy never hides it.
	local radius = 3.6 + hit.reach * 0.3
	local front = math.max(distance - hit.reach, 1.5) + 0.5
	local frame = CFrame.lookAt(hit.from, ahead) * CFrame.new(0, if tilt == 90 then 1.4 else 0.4, radius - front) * CFrame.Angles(0, 0, math.rad(tilt))
	play(0, 0.3, parts, function(t)
		local swept = math.min(t / 0.45, 1) * (count + 1)
		for index, part in parts do
			local along = (index - (count + 1) / 2) / count -- -0.5 to 0.5
			local size = math.cos(along * math.pi)
			local shown = index <= swept
			local angle = -direction * along * math.rad(150)
			place(part, frame * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -radius),
				if shown then 0.25 + 0.75 * fadeOut(t) else 1,
				Vector3.new(radius * 0.32, 0.16, (0.15 + size) * width * (1 - 0.6 * fadeOut(t))))
		end
	end)
end

-- Blocks that burst up out of the ground around the enemy and sink again.
local function spikes(hit, count, radius, height, color)
	local parts = takeMany(count * 2, "Spike", color)
	if not parts then
		return
	end
	local start = math.random() * math.pi * 2
	local frames, heights = {}, {}
	for index = 1, count do
		local angle = start + index / count * 2 * math.pi
		local out = radius * (0.75 + math.random() * 0.3)
		-- They lean in over the enemy.
		frames[index] = CFrame.new(hit.target.X, hit.ground, hit.target.Z) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -out) * CFrame.Angles(math.rad(-22), math.random() * 3, 0)
		heights[index] = height * (0.7 + math.random() * 0.5)
		parts[count + index].Color = hit.glow
	end
	play(0, 0.75, parts, function(t)
		local up = if t < 0.2 then t / 0.2 else 1 - math.clamp((t - 0.65) / 0.35, 0, 1)
		for index = 1, count do
			local tall = heights[index]
			local base = frames[index] * CFrame.new(0, (up - 1) * tall, 0)
			place(parts[index], base * CFrame.new(0, tall * 0.35, 0), 0, Vector3.new(0.6, tall * 0.7, 0.6))
			place(parts[count + index], base * CFrame.new(0, tall * 0.85, 0), 0, Vector3.new(0.32, tall * 0.34, 0.32))
		end
	end)
end

-- A ring that runs outwards along the ground.
local function shockwave(hit, radius)
	local count = 12
	local parts = takeMany(count, "Shockwave", hit.glow)
	if not parts then
		return
	end
	local middle = CFrame.new(hit.target.X, hit.ground + 0.2, hit.target.Z)
	play(0, 0.4, parts, function(t)
		local out = radius * (0.3 + 0.9 * (1 - (1 - t) ^ 2))
		for index, part in parts do
			place(part, middle * CFrame.Angles(0, index / count * 2 * math.pi, 0) * CFrame.new(0, 0, -out) * CFrame.Angles(math.rad(35), 0, 0),
				0.15 + 0.85 * fadeOut(t), Vector3.new(out * 0.44, 0.16, 0.7 * (1 - t) + 0.1))
		end
	end)
end

-- A shot that curves through a middle point. shape lists the width of each piece from front to back, and how far
-- behind the front it ends. Each piece stretches to meet the next, so the tail has no gaps.
local function missile(hit, wait, seconds, bend, shape, name, finish)
	local parts = takeMany(#shape, name, hit.glow)
	if not parts then
		return
	end
	parts[1].Color = hit.light
	local middle = hit.from:Lerp(hit.target, 0.5) + bend
	local function at(t)
		return hit.from:Lerp(middle, t):Lerp(middle:Lerp(hit.target, t), t)
	end
	play(wait, seconds, parts, function(t)
		local before = t
		for index, piece in shape do
			local after = math.max(t - piece[2], 0)
			local front, back = at(before), at(after)
			local long = (front - back).Magnitude
			if long > 0.02 then
				place(parts[index], CFrame.lookAt(front:Lerp(back, 0.5), front), (index - 1) * 0.16, Vector3.new(piece[1], piece[1], long * 1.05))
			else
				parts[index].Transparency = 1
			end
			before = after
		end
	end, finish)
end

local function flightTime(hit, speed)
	return math.clamp((hit.target - hit.from).Magnitude / speed, 0.14, 0.6)
end

-- The attacks --------------------------------------------------------------------------------------------

local ATTACKS = {}

-- Ranged: one quick shot.
function ATTACKS.Shot(hit)
	missile(hit, 0, flightTime(hit, 130), Vector3.zero, { { 0.28, 0.12 } }, "Shot")
end

-- One star that falls to a spot on the ground.
local function fallingStar(hit, spot, wait, size)
	local parts = takeMany(3, "Star", hit.glow)
	if not parts then
		return
	end
	parts[1].Color = hit.light
	local land = Vector3.new(spot.X, hit.ground + 0.4, spot.Z)
	local sky = land + Vector3.new(3, 12 + hit.reach, 3)
	play(wait, 0.3, parts, function(t)
		local here = sky:Lerp(land, t * t)
		local spin = CFrame.new(here) * CFrame.Angles(t * 6, t * 4, 0)
		place(parts[1], spin * CFrame.Angles(0.78, 0, 0.78), 0, Vector3.one * size)
		place(parts[2], spin, 0.1, Vector3.one * size)
		place(parts[3], CFrame.lookAt(here + (sky - land).Unit * 2.4, sky), 0.45, Vector3.new(size * 0.4, size * 0.4, 4.4))
	end, function()
		Effects.burst("SpellStar", land, hit.glow)
	end)
end

-- Liora: a star circle under the enemy, and three stars that fall into it.
function ATTACKS.Stars(hit)
	local radius = hit.reach + 2.5
	local size = 0.7 + hit.reach * 0.12
	field(hit, radius)
	for index = 0, 2 do
		local angle = math.random() * 2 * math.pi
		local out = radius * (0.25 + 0.5 * math.random())
		fallingStar(hit, hit.target + Vector3.new(math.cos(angle) * out, 0, math.sin(angle) * out), 0.12 + index * 0.16, size)
	end
end

-- Maren: three bolts of light that curve in from different sides.
function ATTACKS.Bolts(hit)
	local side = CFrame.lookAt(hit.from, hit.target).RightVector
	local seconds = math.max(flightTime(hit, 60), 0.28)
	local shape = { { 0.6, 0.06 }, { 0.45, 0.14 }, { 0.28, 0.24 }, { 0.14, 0.36 } }
	for index, bend in { side * 7 + Vector3.new(0, 2, 0), side * -7 + Vector3.new(0, 2, 0), Vector3.new(0, 8, 0) } do
		missile(hit, (index - 1) * 0.1, seconds, bend, shape, "Bolt", function()
			Effects.burst("SpellSpark", hit.target, hit.glow, 0.8)
		end)
	end
end

-- Vesna: a ball of fire that leaves the ground around the enemy burning.
function ATTACKS.Fireball(hit)
	local seconds = math.max(flightTime(hit, 48), 0.3)
	local shape = { { 1, 0.05 }, { 1.5, 0.13 }, { 1, 0.2 }, { 0.6, 0.29 }, { 0.3, 0.4 } }
	missile(hit, 0, seconds, Vector3.new(0, 5, 0), shape, "Fireball", function()
		field(hit, hit.reach + 1.8)
		shockwave(hit, hit.reach + 2.5)
		Effects.burst("SpellFire", hit.target, nil, 1 + hit.reach / 4)
	end)
end

-- Sable: a dark circle of thorns that close in on the enemy, under falling feathers.
function ATTACKS.Thorns(hit)
	local radius = hit.reach + 2
	field(hit, radius)
	spikes(hit, 7, radius, 2.5 + hit.reach * 0.7, Color3.fromRGB(58, 22, 40))
	Effects.burst("SpellFeathers", hit.target + Vector3.new(0, hit.reach, 0), hit.glow)
end

-- Corvin: the moon axe comes down and ghost fire jumps out of the ground.
function ATTACKS.Chop(hit)
	slash(hit, 90, 1, 1.1)
	Effects.burst("SpellGhost", Vector3.new(hit.target.X, hit.ground + 1.2, hit.target.Z), hit.glow, 1 + hit.reach / 5)
end

-- Brannoc: a slam that cracks the ground and throws up crystals.
function ATTACKS.Slam(hit)
	slash(hit, 90, 1, 1.3)
	shockwave(hit, hit.reach + 3.5)
	spikes(hit, 5, hit.reach + 1, 2.2, hit.glow)
	Effects.burst("SpellCrack", Vector3.new(hit.target.X, hit.ground + 0.15, hit.target.Z), hit.glow, 1 + hit.reach / 4)
end

-- Nyra: broad level cuts, one each way.
function ATTACKS.Sweep(hit, turn)
	slash(hit, if turn == 1 then 12 else -12, if turn == 1 then 1 else -1, 1.7)
end

-- Varek: two thin crossing cuts for each swing.
function ATTACKS.Cross(hit, turn)
	local direction = if turn == 1 then 1 else -1
	slash(hit, 38, direction, 0.8)
	slash(hit, -38, direction, 0.8)
end

-- Rosalind: a long line of light through the enemy, and a few petals.
function ATTACKS.Thrust(hit, turn)
	local parts = takeMany(6, "Thrust", hit.glow)
	if not parts then
		return
	end
	parts[1].Color = hit.light
	local target = hit.target + Vector3.new(0, (turn - 2) * 0.8, 0)
	local line = CFrame.lookAt(hit.from, target)
	local length = (target - hit.from).Magnitude + 2
	local drift = {}
	for index = 1, 5 do
		drift[index] = Vector3.new(math.random() * 5 - 2.5, 1 + math.random() * 2.5, math.random() * 5 - 2.5)
	end
	play(0, 0.55, parts, function(t)
		local out = math.min(t / 0.15, 1)
		place(parts[1], line * CFrame.new(0, 0, -length * out / 2), math.clamp(t / 0.4, 0, 1), Vector3.new(0.3 * (1 - t), 0.3 * (1 - t), length * out))
		for index, away in drift do
			place(parts[index + 1], CFrame.new(target + away * (1 - (1 - t) ^ 2) - Vector3.new(0, 3 * t * t, 0)) * CFrame.Angles(t * 5 + index, t * 4, index),
				fadeOut(t), Vector3.new(0.45, 0.08, 0.35))
		end
	end)
end

-- Ryo: the serpent springs from his fist, loops around the enemy and bites.
function ATTACKS.Serpent(hit)
	local count = 12
	local parts = takeMany(count + 2, "Serpent", hit.glow)
	if not parts then
		return
	end
	local start = CFrame.lookAt(hit.from, Vector3.new(hit.target.X, hit.from.Y, hit.target.Z))
	local around = hit.reach + 1.2
	local entry = math.atan2(hit.from.Z - hit.target.Z, hit.from.X - hit.target.X)
	local function at(t)
		local angle = entry + t * 1.7 * math.pi
		local loop = Vector3.new(hit.target.X + math.cos(angle) * around, hit.ground + 1 + t * (hit.reach * 2 + 1), hit.target.Z + math.sin(angle) * around)
		return if t < 0.25 then (start * CFrame.new(0, 0, -1)).Position:Lerp(loop, math.max(t, 0) / 0.25) else loop
	end
	local thick = 0.7 + hit.reach * 0.1
	play(0, 0.6, parts, function(t)
		local head = t * 1.35
		for index = 1, count do
			local front, back = at(head - (index - 1) * 0.045), at(head - index * 0.045)
			local size = thick * (1 - (index - 1) / count * 0.7)
			local started = head - index * 0.045 > 0 and (front - back).Magnitude > 0.05
			if started then
				place(parts[index], CFrame.lookAt(front:Lerp(back, 0.5), front), fadeOut(t), Vector3.new(size, size, (front - back).Magnitude * 1.15))
			else
				parts[index].Transparency = 1
			end
		end
		local skull = CFrame.lookAt(at(head), at(head + 0.04) + Vector3.new(0, 0.001, 0))
		parts[count + 1].Color = hit.light
		place(parts[count + 1], skull, fadeOut(t), Vector3.new(1.5, 1.2, 1.8) * thick)
		-- Swept-back horns.
		place(parts[count + 2], skull * CFrame.new(0, 0.8 * thick, 0.8 * thick) * CFrame.Angles(math.rad(35), 0, 0), fadeOut(t), Vector3.new(1, 0.22, 1.3) * thick)
	end, function()
		Effects.burst("SpellSpark", hit.target, hit.glow, 1.3)
	end)
end

-- Torren: burning fists. Embers jump off every hit, and the last one shakes the ground.
function ATTACKS.Punch(hit, turn)
	local parts = takeMany(7, "Punch", hit.glow)
	if not parts then
		return
	end
	parts[1].Color = hit.light
	local ahead = Vector3.new(hit.target.X, hit.from.Y, hit.target.Z)
	local line = CFrame.lookAt(hit.from, ahead)
	-- The front of the enemy, where the fist lands.
	local frontCFrame = line * CFrame.new(0, 0, -math.max((ahead - hit.from).Magnitude - hit.reach, 1.2))
	local size = 1 + hit.reach * 0.12
	play(0, 0.32, parts, function(t)
		local out = 1 - (1 - t) ^ 2
		place(parts[1], frontCFrame * CFrame.Angles(0.78, 0, 0.78), t, Vector3.one * size * (0.5 + out))
		for index = 2, 7 do
			local angle = index / 6 * 2 * math.pi + turn
			place(parts[index], frontCFrame * CFrame.Angles(0, 0, angle) * CFrame.new(0, (0.7 + 2 * out) * size, 0.6 * out), fadeOut(t),
				Vector3.new(0.34 * (1 - 0.6 * t), 1 - 0.5 * t, 0.34 * (1 - 0.6 * t)) * size)
		end
	end)
	if turn == 3 then
		shockwave(hit, hit.reach + 2.5)
		Effects.burst("SpellFire", frontCFrame.Position, nil, 0.8)
	end
end

-- A spirit wolf that runs along the ground and pounces.
local WOLF = { -- the size and place of each block, facing forwards (-Z)
	{ 0.8, 0.8, 1.5, 0, 1.25, 0.1 }, { 0.95, 1, 0.8, 0, 1.35, -0.75 }, { 0.75, 0.7, 0.75, 0, 1.9, -1.35 }, { 0.4, 0.35, 0.6, 0, 1.75, -1.9 },
	{ 0.6, 0.4, 0.15, 0, 2.4, -1.2 }, { 0.3, 0.3, 1.1, 0, 1.6, 1.25 },
	{ 0.24, 1, 0.28, 0.32, 0.5, -0.8 }, { 0.24, 1, 0.28, -0.32, 0.5, -0.8 }, { 0.24, 1, 0.28, 0.3, 0.5, 0.65 }, { 0.24, 1, 0.28, -0.3, 0.5, 0.65 },
}
Spells.WOLF_BLOCKS = #WOLF

-- Shows one wolf standing on a frame. stride counts its steps.
function Spells.wolf(parts, middle, size, stride, transparency)
	for index, block in WOLF do
		local swing = 0
		if index > 6 then
			swing = (if index > 8 then -1 else 1) * math.sin(stride * 2 * math.pi)
		end
		place(parts[index], middle * CFrame.new(Vector3.new(block[4], block[5], block[6]) * size) * CFrame.Angles(swing * 0.8, 0, 0), transparency, Vector3.new(block[1], block[2], block[3]) * size)
	end
end

local function wolfAttack(hit)
	local parts = takeMany(#WOLF, "Wolf", hit.glow)
	if not parts then
		return
	end
	parts[4].Color, parts[5].Color = hit.light, hit.light
	local start = Vector3.new(hit.from.X, hit.ground, hit.from.Z)
	local finish = Vector3.new(hit.target.X, hit.ground, hit.target.Z)
	local distance = (finish - start).Magnitude
	if distance < 0.5 then
		giveBack(parts)
		return
	end
	finish = finish:Lerp(start, math.clamp(hit.reach * 0.7 / distance, 0, 0.8))
	local size = 1.6 + hit.reach * 0.12
	play(0, math.clamp(distance / 42, 0.35, 0.6), parts, function(t)
		local jump = math.clamp((t - 0.6) / 0.4, 0, 1)
		local hop = 0.35 * math.abs(math.sin(t * 3 * math.pi)) + jump * hit.reach * 0.9
		local middle = CFrame.lookAt(start:Lerp(finish, t), finish + (finish - start)) * CFrame.new(0, hop, 0) * CFrame.Angles(0.4 * jump, 0, 0)
		Spells.wolf(parts, middle, size, t * 3, 0.2 + 0.8 * math.clamp((t - 0.85) / 0.15, 0, 1))
	end, function()
		Effects.burst("SpellSpark", hit.target, hit.glow, 1.2)
	end)
end

-- Wren: her wolf Ash is a model of its own (Followers runs it). This is what its claws leave on the enemy.
function ATTACKS.Maul(hit)
	local claws, long = 3, 4
	local parts = takeMany(claws * long, "Claw", hit.glow)
	if not parts then
		return
	end
	local ahead = Vector3.new(hit.target.X, hit.from.Y, hit.target.Z)
	local size = 1.4 + hit.reach * 0.55
	local frontCFrame = CFrame.lookAt(hit.target, hit.target + (hit.target - hit.from) * Vector3.new(1, 0, 1) + Vector3.new(0, 0, 0.001)) * CFrame.new(0, 0.3, hit.reach + 0.4) * CFrame.Angles(0, 0, math.rad(32))
	if (ahead - hit.from).Magnitude < 0.5 then
		giveBack(parts)
		return
	end
	play(0, 0.42, parts, function(t)
		local swept = math.min(t / 0.3, 1) * (long + 1)
		for index, part in parts do
			local claw, step = (index - 1) % claws - 1, (index - 1) // claws + 1
			local along = (step - (long + 1) / 2) / long
			part.Color = if claw == 0 then hit.light else hit.glow
			-- Each mark is widest in the middle and bows away from the enemy.
			place(part, frontCFrame * CFrame.new(claw * size * 0.42, -along * size * 1.9, (0.25 - along * along) * size * 0.8) * CFrame.Angles(along * 0.9, 0, 0),
				if step <= swept then 0.05 + 0.95 * fadeOut(t) else 1, Vector3.new(size * 0.2 * (1.15 - math.abs(along) * 1.5) * (1 - 0.6 * t), size * 0.52, 0.16))
		end
	end)
	Effects.burst("SpellSpark", hit.target, hit.glow, 1.1)
end

-- Tamsin: a shot from each pistol, crossing at the enemy.
function ATTACKS.Crossfire(hit)
	local side = CFrame.lookAt(hit.from, hit.target).RightVector
	for index, way in { 0, -1.3 } do
		local shot = table.clone(hit)
		shot.from = hit.from + side * way
		missile(shot, (index - 1) * 0.16, flightTime(hit, 110), Vector3.zero, { { 0.24, 0.16 }, { 0.12, 0.34 } }, "Crossfire", function()
			Effects.burst("SpellSpark", hit.target, hit.glow, 0.5)
		end)
	end
end

-- Orsen: one straight beam, and a ring where it strikes.
function ATTACKS.Snipe(hit)
	local parts = takeMany(9, "Beam", hit.glow)
	if not parts then
		return
	end
	parts[1].Color = hit.light
	local line = CFrame.lookAt(hit.from, hit.target)
	local length = (hit.target - hit.from).Magnitude
	local frontCFrame = line * CFrame.new(0, 0, -math.max(length - hit.reach - 0.3, 0.5))
	play(0, 0.4, parts, function(t)
		local thin = (1 - t) ^ 2
		place(parts[1], line * CFrame.new(0, 0, -length / 2), t * 0.7, Vector3.new(0.12 + 0.3 * thin, 0.12 + 0.3 * thin, length))
		local out = 0.5 + (1.4 + hit.reach * 0.3) * (1 - (1 - t) ^ 2)
		for index = 2, 9 do
			place(parts[index], frontCFrame * CFrame.Angles(0, 0, index / 8 * 2 * math.pi) * CFrame.new(0, out, 0), fadeOut(t), Vector3.new(out * 0.7, 0.2 * (1 - t) + 0.05, 0.12))
		end
	end)
	Effects.burst("SpellSpark", frontCFrame.Position, hit.glow, 0.8)
end

-- Ambrose: petals spiral in around the enemy and burst into a bloom.
function ATTACKS.Roses(hit)
	field(hit, hit.reach + 2.2)
	local count = 12
	local parts = takeMany(count, "Petal", hit.glow)
	if not parts then
		return
	end
	local start = math.random() * 2 * math.pi
	play(0, 0.8, parts, function(t)
		local close = math.min(t / 0.6, 1)
		local open = math.max(t - 0.6, 0) / 0.4
		local out = (hit.reach + 3) * (1 - 0.7 * close) + open * (hit.reach + 1.5)
		for index, part in parts do
			local angle = start + index / count * 2 * math.pi + close * 5
			local high = 0.6 + (index % 3) * (0.7 + hit.reach * 0.35) + open * 1.2
			place(part, CFrame.new(hit.target.X, hit.ground + high, hit.target.Z) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -out) * CFrame.Angles(0.7, t * 6, index),
				0.05 + 0.95 * open, Vector3.new(0.7, 0.12, 0.5) * (1 + hit.reach * 0.08))
		end
	end, function()
		Effects.burst("SpellSpark", hit.target, hit.glow, 0.8)
	end)
end

-- Kohaku: a spinning ring that flies all the way around the enemy, one way and then the other.
function ATTACKS.Halo(hit, turn)
	local count = 10
	local parts = takeMany(count, "Halo", hit.glow)
	if not parts then
		return
	end
	local direction = if turn == 1 then 1 else -1
	local entry = math.atan2(hit.from.Z - hit.target.Z, hit.from.X - hit.target.X)
	local size = 1.1 + hit.reach * 0.12
	play(0, 0.42, parts, function(t)
		local angle = entry + direction * t * 2 * math.pi
		local out = hit.reach + 1.6
		local middle = CFrame.new(hit.target.X + math.cos(angle) * out, hit.from.Y + 0.3 + math.sin(t * math.pi) * hit.reach * 0.4, hit.target.Z + math.sin(angle) * out)
			* CFrame.Angles(0.35, 0, 0.2 * direction)
		for index, part in parts do
			local along = index / count * 2 * math.pi + t * 9
			part.Color = if index % 5 == 0 then hit.light else hit.glow
			place(part, middle * CFrame.Angles(0, along, 0) * CFrame.new(0, 0, -size), fadeOut(t) * 0.9,
				if index % 5 == 0 then Vector3.new(0.3, 0.2, size * 0.8) else Vector3.new(size * 0.68, 0.16, 0.3))
		end
	end)
	slash(hit, 8 * direction, direction, 0.7)
end

-- Yorune: five fox fires that fan out like tails and curl in on the enemy.
function ATTACKS.Foxfire(hit)
	local side = CFrame.lookAt(hit.from, hit.target).RightVector
	local seconds = math.max(flightTime(hit, 50), 0.34)
	for index = -2, 2 do
		missile(hit, (index + 2) * 0.05, seconds, side * index * 4 + Vector3.new(0, 9 - math.abs(index) * 2.4, 0), { { 0.7, 0.05 }, { 0.5, 0.13 }, { 0.22, 0.25 } }, "Foxfire", function()
			if index % 2 == 0 then
				Effects.burst("SpellGhost", hit.target, hit.glow, 0.6)
			end
		end)
	end
end

-- Morwen: a wide reaping cut with a dark edge, and falling feathers.
function ATTACKS.Reap(hit, turn)
	local direction = if turn == 1 then 1 else -1
	slash(hit, 16 * direction, direction, 2)
	slash(hit, 7 * direction, direction, 0.9, Color3.fromRGB(70, 26, 96))
	if turn == 1 then
		Effects.burst("SpellFeathers", hit.target + Vector3.new(0, hit.reach, 0), hit.glow, 0.8)
	end
end

-- Asahi: a downward cut that opens into the rays of a rising sun.
function ATTACKS.Sunblade(hit)
	slash(hit, 90, 1, 1.2)
	local count = 9
	local parts = takeMany(count, "Ray", hit.glow)
	if not parts then
		return
	end
	local ahead = Vector3.new(hit.target.X, hit.from.Y, hit.target.Z)
	-- Behind the enemy, so the rays stand up over its back like a sunrise.
	local middle = CFrame.lookAt(hit.target, hit.target + (ahead - hit.from))
	play(0.06, 0.5, parts, function(t)
		local out = 1 - (1 - t) ^ 3
		for index, part in parts do
			local angle = math.rad((index - 5) * 17)
			local long = (hit.reach * 1.1 + 2) * (if index % 2 == 0 then 0.7 else 1) * out
			part.Color = if index % 2 == 0 then hit.light else hit.glow
			place(part, middle * CFrame.Angles(0, 0, angle) * CFrame.new(0, hit.reach * 1.4 + 0.6 + long / 2, 0), 0.1 + 0.9 * fadeOut(t), Vector3.new(0.6 * (1 - 0.5 * t), long + 0.05, 0.2))
		end
	end)
	Effects.burst("SpellStar", Vector3.new(hit.target.X, hit.ground + 0.4, hit.target.Z), hit.glow, 1.3)
end

-- Aurelian: a burning lance. Fire opens behind each thrust, and the last one explodes.
function ATTACKS.Lance(hit, turn)
	local parts = takeMany(9, "Lance", hit.glow)
	if not parts then
		return
	end
	parts[1].Color = hit.light
	local target = hit.target + Vector3.new(0, (turn - 2) * 0.7, 0)
	local line = CFrame.lookAt(hit.from, target)
	local length = (target - hit.from).Magnitude + 1.5
	play(0, 0.38, parts, function(t)
		local out = math.min(t / 0.2, 1)
		local thin = 1 - t
		place(parts[1], line * CFrame.new(0, 0, -length * out / 2), t, Vector3.new(0.4 * thin + 0.05, 0.4 * thin + 0.05, length * out))
		for index = 2, 9 do
			-- Two rings of four flames that lean back along the lance.
			local ring = if index <= 5 then 0.35 else 0.7
			place(parts[index], line * CFrame.Angles(0, 0, index * math.pi / 2 + ring * 2) * CFrame.new(0, 0.3 + 1.5 * t * (1.3 - ring), -length * ring * out) * CFrame.Angles(0.7, 0, 0),
				0.1 + 0.9 * fadeOut(t), Vector3.new(0.3, 0.3, 1.5) * (1.2 - 0.6 * t))
		end
	end)
	if turn == 3 then
		shockwave(hit, hit.reach + 3)
		Effects.burst("SpellFire", hit.target, nil, 1.1)
	end
end

-- Abilities ----------------------------------------------------------------------------------------------

-- A bolt of lightning from one place to another, in jagged pieces that flicker while they fade.
local function bolt(from, to, glow, wait, size)
	size = size or 1
	local count = 5
	local parts = takeMany(count, "Arc", glow)
	if not parts then
		return
	end
	local side = CFrame.lookAt(from, to + Vector3.new(0, 0.001, 0)).RightVector
	local points
	local function crooked()
		points = { from }
		for index = 1, count - 1 do
			local along = index / count
			points[index + 1] = from:Lerp(to, along) + Vector3.new(0, 3 * math.sin(along * math.pi) + math.random() * 1.6 - 0.8, 0) + side * (math.random() * 3 - 1.5) * size
		end
		points[count + 1] = to
	end
	crooked()
	local flickers = 0
	play(wait, 0.65, parts, function(t)
		if t > 0.3 * (flickers + 1) and flickers < 2 then
			flickers += 1
			crooked()
		end
		local shown = math.min(t / 0.18, 1) * count
		local thick = (1.1 * (1 - t) + 0.15) * size
		for index, part in parts do
			local a, b = points[index], points[index + 1]
			part.Color = if index % 2 == 0 then glow else glow:Lerp(Color3.new(1, 1, 1), 0.65)
			place(part, CFrame.lookAt(a:Lerp(b, 0.5), b), if index <= shown + 1 then 0.05 + 0.95 * fadeOut(t) else 1, Vector3.new(thick, thick, (b - a).Magnitude + 0.2))
		end
	end, nil)
end

-- A blade of light that appears in the sky, hangs there for a moment, falls point first and stands in the ground.
local function sword(at, glow, light, wait, size, hang)
	local parts = takeMany(5, "Sword", glow)
	if not parts then
		return
	end
	parts[2].Color, parts[3].Color = light, light
	local turn = math.random() * math.pi
	local fall = 0.16
	local seconds = hang + fall + 0.5
	play(wait, seconds, parts, function(t)
		local time = t * seconds
		local down = math.clamp((time - hang) / fall, 0, 1)
		local high = 9 * size * (1 - down * down) + 0.8 * size
		local hidden = 0.1 + 0.9 * math.max(1 - math.min(time / 0.15, 1), math.clamp((time - hang - fall - 0.15) / 0.35, 0, 1))
		local pointCFrame = CFrame.new(at.X, at.Y + high, at.Z) * CFrame.Angles(0, turn + (1 - down) * 2, 0)
		place(parts[1], pointCFrame * CFrame.new(0, size * 0.7, 0), hidden, Vector3.new(0.62, 2.8, 0.14) * size)
		place(parts[2], pointCFrame * CFrame.new(0, size * 0.75, 0), hidden, Vector3.new(0.2, 2.7, 0.2) * size)
		place(parts[3], pointCFrame * CFrame.new(0, size * 2.2, 0), hidden, Vector3.new(1.5, 0.22, 0.26) * size)
		place(parts[4], pointCFrame * CFrame.new(0, size * 2.65, 0), hidden, Vector3.new(0.2, 0.8, 0.2) * size)
		place(parts[5], pointCFrame * CFrame.new(0, -size * 0.75, 0) * CFrame.Angles(0, 0, math.pi / 4), hidden, Vector3.new(0.43, 0.43, 0.13) * size)
	end)
end

-- A chain between two places, its links turned every other way. slack makes it sag. shown is how much of it is out, from 0
-- to 1, counted from the first place.
local LINK = 1.3
local function hang(parts, from, to, shown, slack, transparency, size)
	local count = #parts
	local function at(along)
		return from:Lerp(to, along) - Vector3.new(0, 4 * slack * along * (1 - along), 0)
	end
	for index, part in parts do
		local a, b = at((index - 1) / count * shown), at(index / count * shown)
		local long = (b - a).Magnitude
		if long < 0.05 then
			part.Transparency = 1
		else
			local wide = index % 2 == 0
			place(part, CFrame.lookAt(a:Lerp(b, 0.5), b), transparency, Vector3.new(if wide then 0.55 else 0.2, if wide then 0.2 else 0.55, long * LINK * 0.72) * Vector3.new(size, size, 1))
		end
	end
end

-- Amaya: gold cuts from side to side that cross in a wide X, with a little of the storm behind them.
function ATTACKS.Stormcut(hit, turn)
	local direction = if turn == 1 then 1 else -1
	slash(hit, 20 * direction, direction, 1.8)
	slash(hit, 14 * direction, direction, 0.7, hit.light)
	if turn == 2 then
		bolt(hit.target + Vector3.new(5, 24, 4), Vector3.new(hit.target.X, hit.ground, hit.target.Z), hit.glow, 0.02, 1)
	end
	Effects.burst("SpellSpark", hit.target, hit.glow, 1.2)
end

-- Enkaro: burning cuts that leave dark blood behind, and a chain that lashes out with the second one.
function ATTACKS.Bloodfire(hit, turn)
	local direction = if turn == 1 then 1 else -1
	slash(hit, 24 * direction, direction, 1.9)
	slash(hit, 15 * direction, direction, 1, Color3.fromRGB(120, 8, 20))
	if turn == 2 then
		local parts = takeMany(9, "Chain", Color3.fromRGB(255, 150, 60))
		if parts then
			play(0, 0.4, parts, function(t)
				hang(parts, hit.from, hit.target, math.min(t / 0.3, 1), -1.5 * (1 - t), fadeOut(t), 1)
			end)
		end
	end
	Effects.burst("SpellFire", hit.target, nil, 0.8 + hit.reach / 6)
end

-- Eiran: three blades of light, one straight and two that swing wide.
function ATTACKS.Radiance(hit)
	local side = CFrame.lookAt(hit.from, hit.target).RightVector
	local seconds = math.max(flightTime(hit, 70), 0.24)
	local shape = { { 0.3, 0.05 }, { 0.8, 0.13 }, { 0.5, 0.26 }, { 0.2, 0.42 } }
	for index, bend in { Vector3.zero, side * 8 + Vector3.new(0, 3, 0), side * -8 + Vector3.new(0, 3, 0) } do
		missile(hit, (index - 1) * 0.05, seconds, bend, shape, "Radiance", if index == 1 then function()
			shockwave(hit, hit.reach + 2)
			Effects.burst("SpellStar", hit.target, hit.glow, 1.3)
		end else nil)
	end
end

-- What the first ability adds to an attack: lightning that jumps from enemy to enemy, or a wave that runs out along
-- the ground to everyone it hits. others is a list of tables with a position in at.
function Spells.spread(companion, ability, from, ground, others)
	if #others == 0 or tooFar(from) then
		return
	end
	local glow = companion.Glow or PLAIN
	local furthest = 0
	for index, other in others do
		if ability.Kind == "Chain" and companion.Vfx == "Bloodfire" then
			local links, start = takeMany(8, "Chain", glow), from
			if links then
				play(0.1 + (index - 1) * 0.07, 0.6, links, function(t)
					hang(links, start, other.at, math.min(t / 0.25, 1), 0.6, fadeOut(t), 1)
				end)
			end
			from = other.at
		elseif ability.Kind == "Chain" then
			bolt(from, other.at, glow, 0.1 + (index - 1) * 0.09)
			from = other.at
		else
			furthest = math.max(furthest, (Vector3.new(other.at.X, 0, other.at.Z) - Vector3.new(from.X, 0, from.Z)).Magnitude)
		end
		task.delay(0.12 + index * 0.09, Effects.burst, "SpellSpark", other.at, glow, 1.1)
	end
	if ability.Kind ~= "Chain" then
		shockwave({ target = from, ground = ground, glow = glow }, furthest * 0.9 + 1)
	end
end

-- The big attacks. hits describes one attack per enemy, the main target first.
local CASTS = {}

-- Every enemy gets the companion's own attack, one after another.
function CASTS.Each(hits, companion)
	for index, hit in hits do
		task.delay((index - 1) * 0.07, ATTACKS[companion.Vfx or "Shot"], hit, 1 + index % 3)
	end
	shockwave(hits[1], hits[1].reach + 5)
end

-- Shots at every enemy, arcing over from both sides.
function CASTS.Barrage(hits)
	local side = CFrame.lookAt(hits[1].from, hits[1].target).RightVector
	local shape = { { 0.7, 0.06 }, { 0.5, 0.15 }, { 0.3, 0.27 }, { 0.15, 0.4 } }
	for index, hit in hits do
		for _, way in { 1, -1 } do
			missile(hit, (index - 1) * 0.06 + (way + 1) * 0.06, math.max(flightTime(hit, 55), 0.35), side * way * (3 + index) + Vector3.new(0, 7, 0), shape, "Barrage", function()
				if way == 1 then
					shockwave(hit, hit.reach + 1.5)
					Effects.burst("SpellSpark", hit.target, hit.glow, 1.2)
				end
			end)
		end
	end
end

-- A crescent of wind that flies away along the ground, cutting whatever it passes.
local function crescent(from, direction, distance, size, ground, glow, light, wait)
	local count = 7
	local parts = takeMany(count, "Crescent", glow)
	if not parts then
		return
	end
	local frame = CFrame.lookAt(Vector3.new(from.X, ground + 1.8, from.Z), Vector3.new(from.X, ground + 1.8, from.Z) + direction) * CFrame.Angles(0, 0, math.random() * 0.7 - 0.35)
	play(wait, 0.5, parts, function(t)
		local out = distance * (1 - (1 - t) ^ 2)
		for index, part in parts do
			local along = (index - (count + 1) / 2) / count
			local thick = math.cos(along * math.pi)
			part.Color = if thick > 0.7 then light else glow
			place(part, frame * CFrame.new(0, 0, size - out) * CFrame.Angles(0, along * 2.3, 0) * CFrame.new(0, 0, -size), 0.1 + 0.9 * fadeOut(t), Vector3.new(size * 0.38, 0.16, 0.2 + thick * size * 0.3))
		end
	end)
end

-- Rosalind: a thrust for everyone, and small slashes of wind that fan out from the first.
function CASTS.Petals(hits, companion)
	CASTS.Each(hits, companion)
	local hit = hits[1]
	for index = 1, 8 do
		local angle = index / 8 * 2 * math.pi + 0.3
		crescent(hit.target, Vector3.new(math.cos(angle), 0, math.sin(angle)), 17, 3.4, hit.ground, hit.glow, hit.light, 0.05 + index % 4 * 0.09)
	end
end

-- Asahi: the sun itself comes up out of the ground and its light rolls away over everything.
function CASTS.Sunrise(hits, _, burst, ability)
	local hit = hits[1]
	local rays = 14
	local parts = takeMany(3 + rays, "Sun", hit.glow)
	if not parts then
		return
	end
	parts[1].Color = hit.light
	local size = 9 + hit.reach * 0.5
	play(0, 1, parts, function(t)
		local up = 1 - (1 - math.min(t / 0.5, 1)) ^ 3
		local middle = CFrame.new(hit.target.X, hit.ground - size * 0.7 + up * size * 1.25, hit.target.Z)
		local hidden = fadeOut(t)
		place(parts[1], middle * CFrame.Angles(t * 2, t * 3, 0.7), 0.05 + 0.95 * hidden, Vector3.one * size * 0.66)
		place(parts[2], middle * CFrame.Angles(0.6, -t * 3, t * 2), 0.3 + 0.7 * hidden, Vector3.one * size * 0.7)
		place(parts[3], CFrame.new(hit.target.X, hit.ground + 0.3, hit.target.Z) * CFrame.Angles(0, t * 2, 0), 0.4 + 0.6 * hidden, Vector3.new(size * 1.5, 0.2, size * 1.5))
		for index = 1, rays do
			local long = (if index % 2 == 0 then ability.Radius * 0.75 else ability.Radius * 0.5) * up
			place(parts[3 + index], CFrame.new(hit.target.X, hit.ground + 0.6, hit.target.Z) * CFrame.Angles(0, index / rays * 2 * math.pi + t * 0.5, 0) * CFrame.new(0, 0, -size * 0.6 - long / 2) * CFrame.Angles(0, 0, 0.78),
				0.15 + 0.85 * hidden, Vector3.new(1.1 * (1 - t) + 0.1, 1.1 * (1 - t) + 0.1, long + 0.05))
		end
	end)
	shockwave(hit, ability.Radius * 0.8)
	for index, other in hits do
		task.delay(0.35, Effects.burst, burst, other.target, nil, if index == 1 then 2.4 else 1.2)
	end
end

-- Eiran: a line of dawn that spreads to the horizon, with a pillar of light on everyone it finds.
function CASTS.Horizon(hits, _, burst, ability)
	local hit = hits[1]
	local count = 22
	for wave = 0, 1 do
		local parts = takeMany(count, "Horizon", if wave == 0 then hit.light else hit.glow)
		if parts then
			local middle = CFrame.new(hit.target.X, hit.ground, hit.target.Z)
			play(wave * 0.14, 0.7, parts, function(t)
				local out = 2 + ability.Radius * (1 - (1 - t) ^ 2)
				local tall = 5 * (1 - t) + 0.3
				for index, part in parts do
					place(part, middle * CFrame.Angles(0, index / count * 2 * math.pi, 0) * CFrame.new(0, tall / 2, -out), 0.15 + 0.85 * fadeOut(t), Vector3.new(out * 0.3, tall, 0.5))
				end
			end)
		end
	end
	for index, other in hits do
		local beam = if index <= 9 then takeMany(2, "Pillar", other.glow) else nil
		if beam then
			beam[2].Color = other.light
			local wide = other.reach * 0.9 + 0.8
			play(0.14 + index * 0.03, 0.6, beam, function(t)
				local thin = wide * (1 - t * 0.8)
				local spot = CFrame.new(other.target.X, other.ground + 15, other.target.Z) * CFrame.Angles(0, t * 4, 0)
				place(beam[1], spot, 0.4 + 0.6 * fadeOut(t), Vector3.new(thin, 30, thin))
				place(beam[2], spot, 0.05 + 0.95 * fadeOut(t), Vector3.new(thin * 0.4, 30, thin * 0.4))
			end)
			task.delay(0.35, Effects.burst, burst, other.target, other.glow, 1.4)
		end
	end
end

-- Enkaro: chains burst out of the ground on both sides of every enemy, wrap over it and catch fire.
function CASTS.Shackles(hits, _, burst)
	shockwave(hits[1], hits[1].reach + 8)
	for index, hit in hits do
		if index > 9 then
			break
		end
		local turn = math.random() * math.pi
		for side = 0, if index <= 4 then 1 else 0 do
			local parts = takeMany(9, "Chain", hit.glow)
			if not parts then
				return
			end
			local way = Vector3.new(math.cos(turn + side * 1.6), 0, math.sin(turn + side * 1.6)) * (hit.reach + 2.4)
			local floor = Vector3.new(hit.target.X, hit.ground - 0.4, hit.target.Z)
			play(index * 0.03, 0.95, parts, function(t)
				for link, part in parts do
					part.Color = if t > 0.35 and link % 2 == 0 then Color3.fromRGB(255, 176, 70) else hit.glow
				end
				hang(parts, floor - way, floor + way, math.min(t / 0.25, 1), -(hit.reach * 2.4 + 2.5) * (1 - 0.3 * math.min(t / 0.45, 1)), fadeOut(t), 1.3)
			end)
		end
		task.delay(0.42, Effects.burst, burst, hit.target, nil, if index == 1 then 2 else 1.2)
	end
end

-- One huge ball out of the sky.
function CASTS.Meteor(hits, _, burst)
	local hit = hits[1]
	local parts = takeMany(4, "Meteor", hit.glow)
	if not parts then
		return
	end
	parts[1].Color = hit.light
	local size = 3 + hit.reach * 0.3
	local land = Vector3.new(hit.target.X, hit.ground + size / 2, hit.target.Z)
	local sky = land + Vector3.new(9, 30, 9)
	play(0, 0.45, parts, function(t)
		local here = sky:Lerp(land, t * t)
		local line = CFrame.lookAt(here, sky)
		place(parts[1], CFrame.new(here) * CFrame.Angles(t * 7, t * 5, 0.7), 0, Vector3.one * size * 0.95)
		place(parts[2], CFrame.new(here) * CFrame.Angles(t * 5, t * 7, 0), 0.15, Vector3.one * size)
		place(parts[3], line * CFrame.new(0, 0, -size * 1.1), 0.35, Vector3.new(size * 0.7, size * 0.7, size * 1.6))
		place(parts[4], line * CFrame.new(0, 0, -size * 2.4), 0.6, Vector3.new(size * 0.4, size * 0.4, size * 1.8))
	end, function()
		shockwave(hit, hit.reach + 9)
		Effects.burst(burst or "SpellFire", hit.target, nil, 2.2)
		for index = 2, #hits do
			Effects.burst(burst or "SpellFire", hits[index].target, nil, 1)
		end
	end)
end

-- Stars that fall on every enemy.
function CASTS.Rain(hits)
	field(hits[1], hits[1].reach + 6)
	for index, hit in hits do
		for drop = 1, if index == 1 then 5 else 2 do
			local angle = math.random() * 2 * math.pi
			local out = hit.reach * math.random()
			fallingStar(hit, hit.target + Vector3.new(math.cos(angle) * out, 0, math.sin(angle) * out), index * 0.05 + drop * 0.12, 0.8 + hit.reach * 0.12)
		end
	end
end

-- Blades that spin outwards around the target.
function CASTS.Whirl(hits, _, burst)
	local hit = hits[1]
	local arms, long = 3, 5
	local parts = takeMany(arms * long, "Whirl", hit.glow)
	if not parts then
		return
	end
	local middle = CFrame.new(hit.target.X, hit.ground + 1.6, hit.target.Z)
	play(0, 0.8, parts, function(t)
		local radius = hit.reach + 2 + 6 * (1 - (1 - t) ^ 2)
		for index, part in parts do
			local arm, along = (index - 1) % arms, (index - 1) // arms
			local angle = arm / arms * 2 * math.pi + t * 4 * math.pi - along * 0.28
			local thin = 1 - along / long
			place(part, middle * CFrame.new(0, arm * 0.7, 0) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -radius), 0.15 + along * 0.1 + (0.85 - along * 0.1) * fadeOut(t),
				Vector3.new(radius * 0.31, 0.18, 1.7 * thin + 0.2))
		end
	end)
	for index, other in hits do
		Effects.burst(burst or "SpellSpark", other.target, other.glow, if index == 1 then 1.5 else 0.9)
	end
end

-- The ground breaks open under every enemy.
function CASTS.Eruption(hits, _, burst)
	local main = hits[1]
	shockwave(main, main.reach + 9)
	for index, hit in hits do
		local spikesHere = if index == 1 then 9 else 4
		spikes(hit, spikesHere, hit.reach + 1, 2.6 + hit.reach * 0.8, hit.glow:Lerp(Color3.new(0, 0, 0), 0.6))
		if index <= 4 then
			Effects.burst(burst or "SpellCrack", Vector3.new(hit.target.X, hit.ground + 0.15, hit.target.Z), hit.glow, if index == 1 then 2 else 1)
		end
	end
end

-- Lightning out of the sky on every enemy.
function CASTS.Thunder(hits)
	field(hits[1], hits[1].reach + 5)
	for index, hit in hits do
		if index <= 8 then
			local wait = (index - 1) * 0.06
			bolt(hit.target + Vector3.new(7, 34, 5), Vector3.new(hit.target.X, hit.ground, hit.target.Z), hit.glow, wait, 1.7)
			task.delay(wait + 0.1, Effects.burst, "SpellSpark", hit.target, hit.glow, 1.5)
		end
	end
	shockwave(hits[1], hits[1].reach + 8)
end

-- Swords of light that fall on every enemy. The target gets three. It comes again and again while they stand.
function CASTS.Swords(hits)
	shockwave(hits[1], hits[1].reach + 4)
	for index, hit in hits do
		if index <= 8 then
			local size = 1.3 + hit.reach * 0.3
			for blade = 1, if index == 1 then 3 else 1 do
				local angle = blade / 3 * 2 * math.pi
				local out = if index == 1 then hit.reach * 0.8 else 0
				sword(Vector3.new(hit.target.X + math.cos(angle) * out, hit.ground, hit.target.Z + math.sin(angle) * out), hit.glow, hit.light, index * 0.03 + blade * 0.05, size, 0.12)
			end
			task.delay(0.35, Effects.burst, "SpellStar", hit.target, hit.glow, 1.2)
		end
	end
end

-- Spirit wolves, one for each enemy.
function CASTS.Pack(hits)
	for index, hit in hits do
		if index <= 7 then
			task.delay((index - 1) * 0.05, wolfAttack, hit)
		end
	end
	shockwave(hits[1], hits[1].reach + 5)
end

-- spots lists the enemies hit as { at = position, width }, the main target first.
function Spells.cast(companion, ability, from, spots, ground)
	if tooFar(spots[1].at) then
		return
	end
	local glow = companion.Glow or PLAIN
	local hits = {}
	for index, spot in spots do
		-- No mob here: the enemy may already be gone, so only its place matters.
		hits[index] = {
			body = {}, from = from, target = spot.at, ground = ground, reach = spot.width / 2,
			glow = glow, light = glow:Lerp(Color3.new(1, 1, 1), 0.6),
		}
	end
	-- What an ultimate leaves for the survivors has no look of its own: more swords.
	local look = if ability.Kind == "Ultimate" then "Swords" else ability.Look
	CASTS[look](hits, companion, ability.Burst, ability)
end

-- One strike of a companion that blinks from enemy to enemy: cuts for fighters, or a hail of shots from close by.
function Spells.flick(companion, ability, from, spot, ground, turn)
	if tooFar(spot.at) then
		return
	end
	local glow = companion.Glow or PLAIN
	local hit = { body = {}, from = from, target = spot.at, ground = ground, reach = spot.width / 2, glow = glow, light = glow:Lerp(Color3.new(1, 1, 1), 0.6) }
	if ability.Look == "Shots" then
		local side = CFrame.lookAt(from, spot.at + Vector3.new(0, 0, 0.001)).RightVector
		for shot = -1, 1 do
			local one = table.clone(hit)
			one.from, one.target = from + side * shot * 0.7, spot.at + side * shot * hit.reach * 0.5
			missile(one, (shot + 1) * 0.035, 0.12, Vector3.zero, { { 0.3, 0.4 }, { 0.14, 0.6 } }, "Flicker")
		end
	else
		local direction = if turn % 2 == 0 then 1 else -1
		slash(hit, direction * (12 + turn * 11 % 28), direction, 1.5)
		slash(hit, direction * (8 + turn * 11 % 28), direction, 0.5, hit.light)
	end
	Effects.burst("SpellSpark", spot.at, glow, 1)
end

-- The streak a blinking companion leaves between two places.
function Spells.streak(companion, from, to)
	local parts = if (to - from).Magnitude > 1 then takeMany(2, "Flicker", companion.Glow or PLAIN) else nil
	if parts then
		local line, long = CFrame.lookAt(from:Lerp(to, 0.5), to), (to - from).Magnitude
		parts[2].Color = parts[1].Color:Lerp(Color3.new(1, 1, 1), 0.6)
		play(0, 0.22, parts, function(t)
			place(parts[1], line, 0.35 + 0.65 * t, Vector3.new(0.9 * (1 - t), 2.6 * (1 - t), long))
			place(parts[2], line, 0.1 + 0.9 * t, Vector3.new(0.3 * (1 - t), 1 - t, long))
		end)
	end
end

-- What goes on around a companion for as long as its storm lasts. at() gives the spot on the ground under it on every
-- frame, or nil once it is gone, and near() the enemies as a list of positions.
local STORMS = {}

-- Morwen: a cyclone of dark blades and feathers with her in the eye of it.
function STORMS.Cyclone(storm)
	local arms, long = 4, 6
	local parts = takeMany(arms * long + 10, "Cyclone", storm.glow)
	if not parts then
		return
	end
	local dark, feathers = Color3.fromRGB(70, 26, 96), 0
	play(0, storm.seconds, parts, function(t)
		local now, foot = t * storm.seconds, storm.at()
		if not foot then
			return giveHidden(parts)
		end
		local size = math.min(now / 0.4, (storm.seconds - now) / 0.4, 1)
		for index, part in parts do
			if index <= arms * long then
				local arm, along = (index - 1) % arms, (index - 1) // arms
				local radius = (storm.radius * 0.62 - along * 0.6 + arm * 0.4) * size
				part.Color = if arm % 2 == 0 then storm.glow else dark
				place(part, CFrame.new(foot + Vector3.new(0, 1 + arm * 1.5, 0)) * CFrame.Angles(0, arm / arms * 2 * math.pi - now * (9 - arm) + along * 0.3, 0) * CFrame.new(0, 0, -radius) * CFrame.Angles(0, 0, 0.25),
					0.2 + along * 0.11, Vector3.new(radius * 0.34, 0.2, 1.9 * (1 - along / long) + 0.25))
			else
				-- A funnel of wind close around her.
				local high = (index - arms * long) / 10
				local radius = (2 + high * 3.4) * size
				part.Color = if index % 3 == 0 then storm.light else storm.glow
				place(part, CFrame.new(foot + Vector3.new(0, high * 8, 0)) * CFrame.Angles(0, index * 2.4 - now * 13, 0) * CFrame.new(0, 0, -radius), 0.45, Vector3.new(radius * 0.9, 0.16, 0.5))
			end
		end
		if now >= feathers then
			feathers += 0.9
			Effects.burst("SpellFeathers", foot + Vector3.new(0, 5, 0), storm.glow, 1)
		end
	end)
end

-- Tamsin: she spins on the spot and fires at everything around her.
function STORMS.Gunspin(storm)
	local nextShot, turn = 0, 0
	local ring = takeMany(8, "Gunspin", storm.glow)
	if not ring then
		return
	end
	play(0, storm.seconds, ring, function(t)
		local now, foot = t * storm.seconds, storm.at()
		if not foot then
			return giveHidden(ring)
		end
		for index, part in ring do
			place(part, CFrame.new(foot + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, index / 8 * 2 * math.pi - now * 8, 0) * CFrame.new(0, 0, -3.4), 0.2, Vector3.new(if index % 2 == 0 then 1.8 else 0.8, 0.14, 0.4))
		end
		while now >= nextShot do
			nextShot += 0.1
			turn += 1
			local targets = storm.near()
			local muzzleAt = foot + Vector3.new(0, 2.6, 0)
			-- Most shots find somebody. The rest fly out between them.
			local aim = #targets > 0 and turn % 3 ~= 0 and targets[turn % #targets + 1]
			local angle = -now * 13
			local to = aim or muzzleAt + Vector3.new(math.cos(angle), 0, math.sin(angle)) * storm.radius * 0.8
			missile({ from = muzzleAt + (to - muzzleAt).Unit * 1.6, target = to, glow = storm.glow, light = storm.light }, 0, 0.16, Vector3.zero, { { 0.32, 0.3 }, { 0.16, 0.55 } }, "Gunspin", if aim then function()
				Effects.burst("SpellSpark", to, storm.glow, 0.6)
			end else nil)
		end
	end)
end

-- Enkaro: burning chains whirl out of him, and fire runs along the ground beneath them.
function STORMS.Chains(storm)
	local count, long, flames = 5, 11, 14
	local parts = takeMany(count * long + flames, "Chain", storm.glow)
	if not parts then
		return
	end
	local ember, burn = Color3.fromRGB(255, 176, 70), 0
	play(0, storm.seconds, parts, function(t)
		local now, foot = t * storm.seconds, storm.at()
		if not foot then
			return giveHidden(parts)
		end
		local size = math.min(now / 0.5, (storm.seconds - now) / 0.4, 1)
		for chain = 0, count - 1 do
			local reach = storm.radius * (if chain % 2 == 0 then 0.72 else 0.5) * size
			for link = 1, long do
				local part = parts[chain * long + link]
				local out = link / long * reach
				-- The far end trails behind and rises and falls.
				local angle = chain / count * 2 * math.pi - now * 5.5 + link * 0.075
				local high = 2.4 + math.sin(now * 5 + chain * 2 + link * 0.4) * link * 0.16
				part.Color = if link >= long - 1 then ember elseif link % 2 == 0 then storm.glow else storm.deep
				local thick = if link == long then 2.2 else 1
				place(part, CFrame.new(foot + Vector3.new(0, high, 0)) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -out - 1), 0.05,
					Vector3.new(if link % 2 == 0 then 0.75 else 0.28, if link % 2 == 0 then 0.28 else 0.75, reach / long * 0.95) * Vector3.new(thick, thick, 1))
			end
		end
		for index = 1, flames do
			local angle = index / flames * 2 * math.pi + now * 1.5
			local tall = (1.6 + 1.4 * math.sin(now * 9 + index * 1.9) ^ 2) * size
			local part = parts[count * long + index]
			part.Color = if index % 2 == 0 then ember else storm.glow
			place(part, CFrame.new(foot + Vector3.new(math.cos(angle) * storm.radius * 0.72 * size, tall / 2, math.sin(angle) * storm.radius * 0.72 * size)) * CFrame.Angles(0.2, angle, 0.2), 0.25, Vector3.new(0.9, tall, 0.9))
		end
		if now >= burn then
			burn += 0.8
			Effects.burst("SpellFire", foot + Vector3.new(0, 1, 0), nil, 1.6)
		end
	end)
end

function Spells.storm(companion, ability, at, near)
	local foot = at()
	if not foot or tooFar(foot) then
		return
	end
	local glow = companion.Glow or PLAIN
	STORMS[ability.Look]({
		at = at, near = near, seconds = ability.Duration, radius = ability.Radius,
		glow = glow, light = glow:Lerp(Color3.new(1, 1, 1), 0.6), deep = glow:Lerp(Color3.new(0, 0, 0), 0.5),
	})
end

-- A buff takes hold: a ring and rising light around every hero it reaches. feet is a list of functions like at() above.
function Spells.buff(companion, feet)
	local glow = companion.Glow or PLAIN
	for index, at in feet do
		local foot = at()
		local parts = if index <= 8 and foot and not tooFar(foot) then takeMany(10, "Buff", glow) else nil
		if parts then
			play(index * 0.04, 1.1, parts, function(t)
				local here = at() or foot
				for number, part in parts do
					local angle = number / 10 * 2 * math.pi + t * 5
					local rising = number % 2 == 0
					part.Color = if rising then glow:Lerp(Color3.new(1, 1, 1), 0.5) else glow
					local high = if rising then 0.5 + t * 6 else 0.2 + t * 1.5
					place(part, CFrame.new(here + Vector3.new(0, high, 0)) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -2.3), 0.1 + 0.9 * fadeOut(t), if rising then Vector3.new(0.25, 1.6 * (1 - t) + 0.2, 0.25) else Vector3.new(1.4, 0.16, 0.4))
				end
			end)
		end
	end
end

-- One strike of an ordinary attack. target is { at, width, ground, mob }, with no mob once it is dead.
function Spells.perform(companion, body, from, target, turn)
	if tooFar(target.at) then
		return
	end
	local glow = companion.Glow or PLAIN
	ATTACKS[companion.Vfx or "Shot"]({
		body = body, mob = target.mob, from = from, target = target.at, ground = target.ground, reach = target.width / 2,
		glow = glow, light = glow:Lerp(Color3.new(1, 1, 1), 0.6),
	}, turn)
end

function Spells.step(delta)
	for index = #running, 1, -1 do
		local effect = running[index]
		effect.time += delta
		if effect.time >= effect.seconds then
			table.remove(running, index)
			giveBack(effect.parts)
			if effect.finish then
				effect.finish()
			end
		elseif effect.time >= 0 then
			effect.draw(effect.time / effect.seconds)
		end
	end
	stepFields(delta)
end

-- For Ultimates, which draws with the same blocks.
Spells.takeMany, Spells.play, Spells.place, Spells.fadeOut, Spells.bolt, Spells.sword, Spells.hang = takeMany, play, place, fadeOut, bolt, sword, hang

function Spells.start()
	folder = Instance.new("Folder")
	folder.Name = "Spells"
	folder.Parent = workspace
end

return Spells
