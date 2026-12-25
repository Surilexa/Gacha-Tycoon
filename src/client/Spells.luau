-- What companions' attacks look like: spells from the mages, and slashes and shockwaves from the melee fighters.
-- Each is built from a few glowing blocks, with particles from ReplicatedStorage.Effects on top. These are visuals
-- only: the server works out the damage. A companion's Vfx and Glow in GameConfig pick the attack and its colour.
local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)
local Formulas = require(game:GetService("ReplicatedStorage").Shared.Formulas)
local Effects = require(script.Parent.Effects)
local Pace = require(script.Parent.Pace)

local PLAIN = Color3.fromRGB(255, 240, 190) -- for companions without a Glow
-- Sidonie's strings.
local THREAD, THREAD_LIGHT = Color3.fromRGB(172, 84, 255), Color3.fromRGB(232, 204, 255)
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
	if part.Shape ~= Enum.PartType.Block then
		part.Shape = Enum.PartType.Block
	end
	if part.Material ~= Enum.Material.Neon then
		part.Material = Enum.Material.Neon
	end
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

-- A crescent that sweeps across, from the right with direction 1 and from the left with -1. tilt turns it: 0 is level, and at
-- 90 the right side is up, so it comes straight down. size makes it smaller.
local function slash(hit, tilt, direction, width, color, size)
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
	local radius = (3.6 + hit.reach * 0.3) * (size or 1)
	local front = math.max(distance - hit.reach, 1.5) + 0.5
	local frame = CFrame.lookAt(hit.from, ahead) * CFrame.new(0, if tilt == 90 then 1.4 else 0.4, radius - front) * CFrame.Angles(0, 0, math.rad(tilt))
	play(0, 0.3, parts, function(t)
		local swept = math.min(t / 0.45, 1) * (count + 1)
		for index, part in parts do
			local along = (index - (count + 1) / 2) / count -- -0.5 to 0.5
			local size = math.cos(along * math.pi)
			local shown = index <= swept
			local angle = direction * along * math.rad(150)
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

-- Lucan: broad level cuts, one each way.
function ATTACKS.Sweep(hit, turn)
	slash(hit, if turn == 1 then 12 else -12, if turn == 1 then 1 else -1, 1.7)
end

-- Nyra: two broad, steep cuts that draw an X.
function ATTACKS.Cleave(hit, turn)
	local direction = if turn == 1 then 1 else -1
	slash(hit, 55 * direction, direction, 1.7)
end

-- Varek: the same X, but each cut is a pair of thin ones.
function ATTACKS.Cross(hit, turn)
	local direction = if turn == 1 then 1 else -1
	slash(hit, 58 * direction, direction, 0.9)
	slash(hit, 46 * direction, direction, 0.5)
end

-- Ragna: two pokes with the spear, then two short cuts.
function ATTACKS.Spear(hit, turn)
	if turn > 2 then
		local direction = if turn == 3 then 1 else -1
		slash(hit, 45 * direction, direction, 0.9, nil, 0.62)
		return
	end
	local parts = takeMany(4, "Spear", hit.glow)
	if not parts then
		return
	end
	parts[1].Color = hit.light
	local target = hit.target + Vector3.new(0, if turn == 1 then -0.4 else 0.8, 0)
	local line = CFrame.lookAt(hit.from, target)
	local long = math.max((target - hit.from).Magnitude - hit.reach * 0.5, 1.5)
	play(0, 0.26, parts, function(t)
		local out = math.min(t / 0.3, 1)
		place(parts[1], line * CFrame.new(0, 0, -long * out * 0.5), 0.15 + 0.85 * t, Vector3.new(0.26 * (1 - t) + 0.03, 0.26 * (1 - t) + 0.03, long * out + 0.05))
		-- Three short sparks open around the point.
		for index = 1, 3 do
			local spin = CFrame.Angles(0, 0, index / 3 * 2 * math.pi) * CFrame.Angles(math.rad(40), 0, 0)
			place(parts[index + 1], line * CFrame.new(0, 0, -long * out) * spin * CFrame.new(0, 0, -0.9 - 1.4 * t), fadeOut(t), Vector3.new(0.22 * (1 - t) + 0.03, 0.16, 1.5))
		end
	end)
end

-- Rose: a long line of light through the enemy, and a few petals.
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

-- Kohaku: the ring blade itself flies to the enemy, bounces on to the ones around it and comes back to her hand.
function ATTACKS.Chakram(hit)
	local count, hooks = 8, 4
	local parts = takeMany(count + hooks + 2, "Chakram", hit.glow)
	if not parts then
		return nil
	end
	local size = 1.15
	local out = math.clamp((hit.target - hit.from).Magnitude / 70, 0.18, 0.34)
	-- The places it goes through, each with the moment it gets there.
	local stops, moments = { hit.from, hit.target }, { 0, out }
	for _, other in hit.also or {} do
		table.insert(stops, Vector3.new(other.at.X, hit.target.Y, other.at.Z))
		table.insert(moments, moments[#moments] + 0.09)
	end
	local flight, last = moments[#moments] + 0.3, #stops
	local function at(now)
		for index = 2, last do
			if now <= moments[index] then
				local along = (now - moments[index - 1]) / (moments[index] - moments[index - 1])
				local side = (stops[index] - stops[index - 1]):Cross(Vector3.yAxis) * 0.16 * math.sin(along * math.pi)
				return stops[index - 1]:Lerp(stops[index], along) + side
			end
		end
		-- Home, wherever she is by then.
		local along = math.min((now - moments[last]) / 0.3, 1)
		local home = Vector3.new(hit.body.Position.X, hit.from.Y, hit.body.Position.Z)
		return stops[last]:Lerp(home, along) + (home - stops[last]):Cross(Vector3.yAxis) * 0.2 * math.sin(along * math.pi)
	end
	local trail = {}
	play(0, flight, parts, function(t)
		local now = t * flight
		local here = at(now)
		local frame = CFrame.new(here) * CFrame.Angles(0.28, 0, 0.18) * CFrame.Angles(0, now * 30, 0)
		for index = 1, count do
			local part = parts[index]
			part.Color = if index % 2 == 0 then hit.light else hit.glow
			place(part, frame * CFrame.Angles(0, index / count * 2 * math.pi, 0) * CFrame.new(0, 0, -size), 0, Vector3.new(size * 0.86, 0.2, 0.32))
		end
		for index = 1, hooks do
			place(parts[count + index], frame * CFrame.Angles(0, index / hooks * 2 * math.pi, 0) * CFrame.new(0, 0, -size - 0.45) * CFrame.Angles(0, 0.6, 0), 0, Vector3.new(0.2, 0.14, 0.8))
		end
		-- A short ribbon of light behind it.
		table.insert(trail, 1, here)
		for index = 1, 2 do
			local front, back = trail[index * 3 - 2], trail[index * 3 + 1]
			local part = parts[count + hooks + index]
			if back and (front - back).Magnitude > 0.05 then
				place(part, CFrame.lookAt(front:Lerp(back, 0.5), front), 0.35 + index * 0.2, Vector3.new(1.5 - index * 0.5, 0.1, (front - back).Magnitude))
			else
				part.Transparency = 1
			end
		end
	end)
	for index = 2, last do
		Pace.delay(moments[index], Effects.burst, "SpellSpark", stops[index], hit.glow, if index == 2 then 1 else 0.7)
	end
	return flight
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

-- Lucifer: two wide, steep reaping cuts with a dark edge that draw an X, and falling feathers.
function ATTACKS.Reap(hit, turn)
	local direction = if turn == 1 then 1 else -1
	slash(hit, 55 * direction, direction, 2)
	slash(hit, 47 * direction, direction, 0.9, Color3.fromRGB(70, 26, 96))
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

-- Splinters of ice that jump off an enemy, turn over and fall.
local function splinters(hit, count, size)
	local parts = takeMany(count, "Splinter", hit.light)
	if not parts then
		return
	end
	local away = {}
	for index, part in parts do
		part.Material = Enum.Material.Glass
		local angle = index / count * 2 * math.pi + math.random()
		away[index] = Vector3.new(math.cos(angle) * (4 + 3 * math.random()), 5 + 4 * math.random(), math.sin(angle) * (4 + 3 * math.random()))
	end
	play(0.03, 0.55, parts, function(t)
		for index, part in parts do
			local at = hit.target + away[index] * t - Vector3.new(0, 9 * t * t, 0)
			place(part, CFrame.new(at) * CFrame.Angles(index + t * 7, index * 2, t * 5), 0.1 + 0.9 * fadeOut(t), Vector3.new(0.3, 1.2, 0.3) * size * (1 - 0.5 * t))
		end
	end)
end

-- Yukihana: thin, quick cuts, one after the other in a narrow X, and splinters of ice.
function ATTACKS.Snowcut(hit, turn)
	local direction = if turn == 1 then 1 else -1
	slash(hit, 34 * direction, direction, 1.2)
	slash(hit, 27 * direction, direction, 0.45, hit.light, 1.12)
	splinters(hit, 5, 0.9 + hit.reach * 0.08)
	Effects.burst("SpellSpark", hit.target, hit.glow, 0.9)
end

-- Halvard: heavy cuts with a dark edge, and thorns of ice that break out of the ground with the second.
function ATTACKS.Rimecleave(hit, turn)
	local direction = if turn == 1 then 1 else -1
	slash(hit, 50 * direction, direction, 2)
	slash(hit, 42 * direction, direction, 0.8, Color3.fromRGB(44, 62, 156))
	if turn == 2 then
		spikes(hit, 6, hit.reach + 1.4, 2.6 + hit.reach * 0.5, hit.light)
	end
	Effects.burst("SpellSpark", hit.target, hit.glow, 1.1)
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

-- Numbers made of seven bars each, like on an old clock, in two shades of gold.
local GOLD, PALE_GOLD = Color3.fromRGB(255, 186, 48), Color3.fromRGB(255, 228, 140)
local BARS = { { 0, 0.5, true }, { 0.27, 0.25 }, { 0.27, -0.25 }, { 0, -0.5, true }, { -0.27, -0.25 }, { -0.27, 0.25 }, { 0, 0, true } } -- x, y, lying down
local LIT = { [0] = "1111110", "0110000", "1101101", "1111001", "0110011", "1011011", "1011111", "1110000", "1111111", "1111011" }
local PI = "31415926535897932384626433832795028841971693993751"
Spells.GOLD, Spells.PALE_GOLD = GOLD, PALE_GOLD
function Spells.piDigit(place)
	place = (place - 1) % #PI + 1
	return tonumber(PI:sub(place, place))
end

-- Draws number with the seven parts after first, size studs tall. It always faces the camera, so it can be read.
function Spells.digit(parts, first, at, size, number, transparency, color)
	local camera = workspace.CurrentCamera
	local way = if camera then (camera.CFrame.Position - at) * Vector3.new(1, 0, 1) else Vector3.zAxis
	local frame = CFrame.lookAt(at, at - (if way.Magnitude > 0.1 then way else Vector3.zAxis))
	for index, bar in BARS do
		local part = parts[first + index]
		if LIT[number]:sub(index, index) == "1" then
			part.Color = color
			place(part, frame * CFrame.new(bar[1] * size, bar[2] * size, 0), transparency, Vector3.new(if bar[3] then 0.46 else 0.15, if bar[3] then 0.15 else 0.4, 0.13) * size)
		else
			part.Transparency = 1
		end
	end
end

-- A clock of light on the ground with a turning hand, under a dome or in a cylinder. parts holds the shell, the floor and
-- two hands. up is how far it has risen.
local function clockwork(parts, foot, across, tall, up, now, beat)
	local dome = parts[1].Shape == Enum.PartType.Ball
	if dome then
		place(parts[1], foot * CFrame.new(0, (tall - across / 2) * up, 0), 0.84 - 0.1 * beat, Vector3.one * across * up)
	else
		place(parts[1], foot * CFrame.new(0, tall * up / 2, 0) * CFrame.Angles(0, 0, math.pi / 2), 0.84 - 0.1 * beat, Vector3.new(tall * up, across, across))
	end
	local wide = if dome then 2 * math.sqrt(math.max((across / 2) ^ 2 - (across / 2 - tall) ^ 2, 0)) else across
	place(parts[2], foot * CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0, math.pi / 2), 0.68 - 0.15 * beat, Vector3.new(0.1, wide * up, wide * up))
	for index, speed in { 1.6, 0.25 } do
		local long = wide * (if index == 1 then 0.42 else 0.27) * up
		parts[2 + index].Color = GOLD
		place(parts[2 + index], foot * CFrame.Angles(0, -now * speed, 0) * CFrame.new(0, 0.2 + index * 0.06, -long / 2), 0.1, Vector3.new(0.25 + index * 0.2, 0.12, long))
	end
end

-- Orrin: he writes a number and sends it off. Where it lands it opens a small dome, and three more numbers count it out.
function ATTACKS.Theorem(hit)
	local seconds = math.max(flightTime(hit, 62), 0.24)
	local number = math.random(0, 9)
	local parts = takeMany(7, "Number", hit.light)
	if not parts then
		return
	end
	play(0, seconds, parts, function(t)
		Spells.digit(parts, 0, hit.from:Lerp(hit.target, t) + Vector3.new(0, 5 * t * (1 - t), 0), 1.2 + 0.8 * t, number, 0, if number % 2 == 0 then PALE_GOLD else GOLD)
	end, function()
		shockwave(hit, hit.reach + 3)
		Effects.burst("SpellStar", hit.target, hit.glow, 1.1)
		local shell, around = takeMany(4, "Clock", hit.glow), takeMany(21, "Number", hit.light)
		local foot, radius = CFrame.new(hit.target.X, hit.ground, hit.target.Z), hit.reach + 3
		if shell then
			shell[1].Shape, shell[2].Shape = Enum.PartType.Ball, Enum.PartType.Cylinder
			play(0, 1.3, shell, function(t)
				clockwork(shell, foot, 2 * radius, radius, math.clamp(math.min(t / 0.15, (1 - t) / 0.2), 0.01, 1), t * 6, 0)
			end)
		end
		if around then
			play(0, 1.3, around, function(t)
				local up = math.clamp(math.min(t / 0.15, (1 - t) / 0.2), 0.01, 1)
				for index = 0, 2 do
					local angle = index / 3 * 2 * math.pi + t * 1.5
					Spells.digit(around, index * 7, foot * Vector3.new(math.sin(angle) * radius * 0.92, 1.6 * up, math.cos(angle) * radius * 0.92), 1.9 * up, (number + math.floor(t * 5) + index) % 10, 0.05, if index == 0 then GOLD else PALE_GOLD)
				end
			end)
		end
	end)
end

-- Sunniva: quick jabs with the lance. Each throws a slice of light that flies on through whatever stands behind, a little to
-- one side or the other, and the last one throws three.
local FAN = { -16, 13, -7, 20, 0 }
function ATTACKS.Jabs(hit, turn)
	local ahead = Vector3.new(hit.target.X, hit.from.Y, hit.target.Z)
	if (ahead - hit.from).Magnitude < 0.5 then
		return
	end
	local count, last = 5, turn == #FAN
	for slice = if last then -1 else 0, if last then 1 else 0 do
		local parts = takeMany(count + 1, "Jab", hit.glow)
		if not parts then
			return
		end
		local line = CFrame.lookAt(hit.from, ahead) * CFrame.Angles(0, math.rad(FAN[turn] + slice * 27), 0)
		local tilt = CFrame.Angles(0, 0, math.rad(if last then slice * 20 else FAN[turn] * 3))
		local reach = (ahead - hit.from).Magnitude + 9
		local size = 1.7 + hit.reach * 0.25
		play(0, 0.34, parts, function(t)
			local out = 1 - (1 - t) ^ 2
			parts[1].Color = hit.light
			place(parts[1], line * CFrame.new(0, 0, -reach * out * 0.45), 0.1 + 0.9 * t, Vector3.new(0.34 * (1 - t) + 0.04, 0.34 * (1 - t) + 0.04, reach * out * 0.9 + 0.1))
			local middle = line * CFrame.new(0, 0, -1.5 - reach * out) * tilt
			for index = 1, count do
				local along = (index - (count + 1) / 2) / count -- widest in the middle, with its tips swept back
				local part = parts[index + 1]
				part.Color = if index == 3 then hit.light else hit.glow
				place(part, middle * CFrame.new(along * size * 3.4 * (0.6 + 0.6 * out), 0, math.abs(along) * size * 1.7) * CFrame.Angles(0, -along * 1.6, 0),
					0.08 + 0.92 * fadeOut(t), Vector3.new(size * 0.85, 0.16, size * (0.95 - math.abs(along) * 1.3)))
			end
		end)
	end
	if last then
		Effects.burst("SpellSpark", hit.target, hit.glow, 1.2)
	end
end

-- Three claw marks side by side, torn from one side to the other. frame looks at what is torn, tilted along the marks.
-- It can also be a function that returns it, for marks that move along. Returns nil when too much is on screen. draw them
-- with their share of the time, t.
local MARKS, MARK_LONG = 3, 7
local function clawMarks(name, frame, size, glow, light)
	local parts = takeMany(MARKS * MARK_LONG, name, glow)
	if not parts then
		return nil
	end
	return parts, function(t)
		local swept = math.min(t / 0.3, 1) * (MARK_LONG + 1)
		local middle = if type(frame) == "function" then frame() else frame
		for index, part in parts do
			local mark, step = (index - 1) % MARKS - 1, (index - 1) // MARKS + 1
			local along = (step - (MARK_LONG + 1) / 2) / MARK_LONG
			part.Color = if mark == 0 then light else glow
			-- Widest in the middle, bowed away from what they hit.
			local thick = math.cos(along * math.pi) * (1 - 0.7 * fadeOut(t))
			place(part, middle * CFrame.new(along * size, mark * size * 0.24 + (0.25 - along * along) * size * 0.3, (0.25 - along * along) * size * -0.5) * CFrame.Angles(0, along * 0.9, -along * 0.7),
				if step <= swept then 0.04 + 0.96 * fadeOut(t) else 1, Vector3.new(size * 0.185, size * 0.1 * thick + 0.03, size * 0.05))
		end
	end
end

-- Hugo: a rake with one hand, then with the other. The marks cross.
function ATTACKS.Rend(hit, turn)
	local flatWay = (hit.target - hit.from) * Vector3.new(1, 0, 1)
	if flatWay.Magnitude < 0.5 then
		return
	end
	local direction = if turn == 1 then 1 else -1
	local frame = CFrame.lookAt(hit.target, hit.target - flatWay) * CFrame.new(0, 0.3, -hit.reach - 0.4) * CFrame.Angles(0, 0, math.rad(32 * direction))
	local parts, draw = clawMarks("Rend", if direction == 1 then frame else frame * CFrame.Angles(0, 0, math.pi), 5 + hit.reach * 1.3, hit.glow, hit.light)
	if parts then
		play(0, 0.42, parts, draw)
	end
	Effects.burst("SpellSpark", hit.target, hit.glow, 1.1)
end

-- A sword that swings on strings: it flies out from a place, cuts once around the enemy and is pulled back.
local function puppetSword(hit, seconds)
	local parts = takeMany(7, "String", THREAD)
	if not parts then
		return
	end
	parts[1].Color, parts[2].Color = Color3.fromRGB(226, 224, 236), hit.light
	local entry = math.atan2(hit.from.Z - hit.target.Z, hit.from.X - hit.target.X)
	local around = hit.reach + 1.6
	local function at(t)
		local angle = entry + (t - 0.25) / 0.5 * 2 * math.pi
		local ring = Vector3.new(hit.target.X + math.cos(angle) * around, hit.target.Y + 0.4 + math.sin(angle * 2) * 0.6, hit.target.Z + math.sin(angle) * around)
		local out = math.clamp(math.min(t, 1 - t) / 0.25, 0, 1)
		return hit.from:Lerp(ring, out)
	end
	play(0, seconds, parts, function(t)
		local here, ahead = at(t), at(math.min(t + 0.03, 1)) + Vector3.new(0, 0.001, 0)
		local frame = CFrame.lookAt(here, if (ahead - here).Magnitude < 0.02 then here + Vector3.new(0, 0.001, 1) else ahead)
		local hidden = 0.9 * math.clamp((t - 0.85) / 0.15, 0, 1)
		place(parts[1], frame, hidden, Vector3.new(0.12, 0.5, 3.4))
		place(parts[2], frame, hidden, Vector3.new(0.16, 0.14, 3))
		place(parts[3], frame * CFrame.new(0, 0, 1.8), hidden, Vector3.new(0.2, 1.3, 0.2))
		-- The strings, from her hand to the hilt, and the bright path the blade leaves.
		local hilt = (frame * CFrame.new(0, 0, 2)).Position
		for index = 0, 1 do
			local hand = hit.from + Vector3.new(0, 0.5 + index * 0.5, 0)
			local long = (hilt - hand).Magnitude
			place(parts[4 + index], CFrame.lookAt(hand:Lerp(hilt, 0.5), hilt + Vector3.new(0, 0.001, 0)), 0.15, Vector3.new(0.07, 0.07, long))
		end
		for index = 1, 2 do
			local a, b = at(math.max(t - index * 0.05, 0)), at(math.max(t - (index - 1) * 0.05, 0))
			place(parts[5 + index], CFrame.lookAt(a:Lerp(b, 0.5), b + Vector3.new(0, 0.001, 0)), 0.1 + index * 0.3, Vector3.new(0.1, 1.3 - index * 0.4, (b - a).Magnitude + 0.1))
		end
	end)
end

-- Sidonie: a short burst from both guns. Every third time the sword joins in.
local volleys = setmetatable({}, { __mode = "k" }) -- [companion's body] = how often it has fired
function ATTACKS.Puppet(hit)
	local count = (volleys[hit.body] or 0) + 1
	volleys[hit.body] = count
	local side = CFrame.lookAt(hit.from, hit.target).RightVector
	for index = 0, 5 do
		local shot = table.clone(hit)
		shot.from = hit.from + side * (if index % 2 == 0 then 0 else -1.3)
		shot.target = hit.target + side * (math.random() - 0.5) * hit.reach * 1.3 + Vector3.new(0, (math.random() - 0.5) * hit.reach, 0)
		missile(shot, index * 0.05, 0.16, Vector3.zero, { { 0.2, 0.22 }, { 0.1, 0.45 } }, "Tracer", if index % 3 == 2 then function()
			Effects.burst("SpellSpark", shot.target, hit.glow, 0.45)
		end else nil)
	end
	if count % 3 == 0 then
		puppetSword(hit, 0.7)
	end
end

-- A straight string of light between two places. shown is how much of it is out.
local function string3d(part, from, to, shown, transparency, thick)
	local tip = from:Lerp(to, shown)
	local long = (tip - from).Magnitude
	if long < 0.05 then
		part.Transparency = 1
	else
		place(part, CFrame.lookAt(from:Lerp(tip, 0.5), tip + Vector3.new(0, 0, 0.001)), transparency, Vector3.new(thick, thick, long))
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
		elseif ability.Kind == "Chain" and companion.Vfx == "Puppet" then
			local strand, start = takeMany(1, "String", THREAD), from
			if strand then
				play(0.08 + (index - 1) * 0.06, 0.6, strand, function(t)
					string3d(strand[1], start, other.at, math.min(t / 0.2, 1), fadeOut(t), 0.09 + 0.12 * (1 - t))
				end)
			end
			from = other.at
		elseif ability.Kind == "Chain" then
			bolt(from, other.at, glow, 0.1 + (index - 1) * 0.09)
			from = other.at
		else
			furthest = math.max(furthest, (Vector3.new(other.at.X, 0, other.at.Z) - Vector3.new(from.X, 0, from.Z)).Magnitude)
		end
		Pace.delay(0.12 + index * 0.09, Effects.burst, "SpellSpark", other.at, glow, 1.1)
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
		Pace.delay((index - 1) * 0.07, ATTACKS[companion.Vfx or "Shot"], hit, 1 + index % 3)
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

-- Rose: a thrust for everyone, and small slashes of wind that fan out from the first.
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
		Pace.delay(0.35, Effects.burst, burst, other.target, nil, if index == 1 then 2.4 else 1.2)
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
			Pace.delay(0.35, Effects.burst, burst, other.target, other.glow, 1.4)
		end
	end
end

-- Enkaro: a cylinder of burning light closes around every enemy, with bars in front and a chain wound round it. They stand
-- for as long as the enemies inside are locked up. The first ones have all of it, and the rest only the light.
function CASTS.Shackles(hits, _, burst, ability)
	local ember = Color3.fromRGB(255, 176, 70)
	local bars, links = 6, 10
	shockwave(hits[1], hits[1].reach + 8)
	for index, hit in hits do
		local whole = index <= 5
		local parts = takeMany(if whole then 2 + bars + links else 2, "Prison", hit.glow)
		if not parts then
			return
		end
		local across, tall = 2 * (hit.reach + ability.Wide), hit.reach * 2 + 5
		local foot = CFrame.new(hit.target.X, hit.ground, hit.target.Z)
		parts[1].Shape, parts[2].Shape = Enum.PartType.Cylinder, Enum.PartType.Cylinder
		parts[2].Color = ember
		for number = 3 + bars, #parts do
			parts[number].Name = "Chain"
		end
		local flame = 0.4 + index * 0.35
		play(index * 0.03, ability.Duration, parts, function(t)
			local now = t * ability.Duration
			-- It shoots up out of the ground, and sinks back at the end.
			local up = math.clamp(math.min(now / 0.3, (ability.Duration - now) / 0.5), 0.01, 1)
			local high = tall * up
			local pulse = 0.05 * math.sin(now * 5 + index)
			place(parts[1], foot * CFrame.new(0, high / 2, 0) * CFrame.Angles(0, 0, math.pi / 2), 0.78 + pulse, Vector3.new(high, across, across))
			place(parts[2], foot * CFrame.new(0, 0.12, 0) * CFrame.Angles(0, 0, math.pi / 2), 0.45 + pulse, Vector3.new(0.12, across * up * 1.08, across * up * 1.08))
			if not whole then
				return
			end
			for bar = 1, bars do
				local part = parts[2 + bar]
				place(part, foot * CFrame.Angles(0, bar / bars * 2 * math.pi + now * 0.25, 0) * CFrame.new(0, high / 2, -across / 2), 0.1, Vector3.new(0.35, high + 0.5, 0.35))
			end
			local step = across / 2 * 2 * math.pi * 1.5 / links -- the chain goes round one and a half times
			for link = 1, links do
				local part, share = parts[2 + bars + link], (link - 0.5) / links
				part.Color = if link % 2 == 0 then ember else hit.glow
				place(part, foot * CFrame.Angles(0, share * 3 * math.pi - now * 0.9, 0) * CFrame.new(0, high * (0.15 + 0.7 * share), -across / 2 - 0.15) * CFrame.Angles(0, 0, -0.12), 0.05,
					Vector3.new(step * 0.92, if link % 2 == 0 then 0.75 else 0.35, if link % 2 == 0 then 0.35 else 0.75))
			end
			if index <= 3 and now >= flame and now < ability.Duration - 0.6 then
				flame += 1.4
				Effects.burst(burst, hit.target, nil, 1)
			end
		end)
		if whole then
			Pace.delay(0.42, Effects.burst, burst, hit.target, nil, if index == 1 then 2 else 1.2)
		end
	end
end

-- Orrin: time stops under one great dome. Pillars of numbers hold it up all around, two on top of each other, and tick on
-- through the digits of pi for as long as it stands.
function CASTS.Dome(hits, _, burst, ability)
	local hit, pillars = hits[1], 7
	local foot = CFrame.new(hit.target.X, hit.ground, hit.target.Z)
	local shell, numbers = takeMany(4, "Clock", hit.glow), takeMany(pillars * 14, "Number", hit.light)
	local radius, tall = ability.Dome + 1, 15
	local function rise(now)
		return math.clamp(math.min(now / 0.4, (ability.Duration - now) / 0.4), 0.01, 1)
	end
	if shell then
		shell[1].Shape, shell[2].Shape = Enum.PartType.Ball, Enum.PartType.Cylinder
		-- The ball it is cut from is a little larger, so the dome is wide and low.
		local ball = (radius ^ 2 + tall ^ 2) / tall
		play(0, ability.Duration, shell, function(t)
			local now = t * ability.Duration
			clockwork(shell, foot, ball, tall, rise(now), now, math.max(1 - now % ability.Tick * 4, 0))
		end)
	end
	if numbers then
		play(0, ability.Duration, numbers, function(t)
			local now = t * ability.Duration
			local up, step = rise(now), math.floor(now / ability.Tick)
			for pillar = 0, pillars - 1 do
				local angle = pillar / pillars * 2 * math.pi + now * 0.12
				for level = 0, 1 do
					local at = foot * Vector3.new(math.sin(angle) * radius * 0.86, (2.4 + level * 4.2) * up + 0.25 * math.sin(now * 2.4 + pillar + level), math.cos(angle) * radius * 0.86)
					Spells.digit(numbers, pillar * 14 + level * 7, at, 3.5 * up, Spells.piDigit(pillar * 2 + level + step), 0.05, if (pillar + level) % 2 == 0 then PALE_GOLD else GOLD)
				end
			end
		end)
	end
	-- Lines of light rush in from far outside and drag everyone along.
	local lines = takeMany(16, "Pull", hit.glow)
	if lines then
		play(0, 1, lines, function(t)
			for index, part in lines do
				local along = math.clamp(t * 1.5 - (index % 4) * 0.12, 0, 1)
				local out = ability.Radius * (1 - along) ^ 1.4 + 2
				part.Color = if index % 3 == 0 then GOLD else hit.glow
				place(part, foot * CFrame.Angles(0, index / 16 * 2 * math.pi + along * 1.6, 0) * CFrame.new(0, 1 + index % 3 * 1.2, -out) * CFrame.Angles(0, 0.5, 0),
					if along <= 0 or along >= 1 then 1 else 0.15 + 0.4 * along, Vector3.new(0.3, 0.3, 2 + 7 * (1 - along)))
			end
		end)
	end
	shockwave(hit, radius)
	for index, other in hits do
		if index <= 6 then
			Pace.delay(0.35, Effects.burst, burst, other.target, other.glow, 1.4)
		end
	end
end

-- And cylinders of light around several enemies, each held up by three numbers that count down together.
function CASTS.Columns(hits, _, burst, ability)
	for index, hit in hits do
		local parts = takeMany(4 + 21, "Column", hit.glow)
		if not parts then
			return
		end
		parts[1].Shape, parts[2].Shape = Enum.PartType.Cylinder, Enum.PartType.Cylinder
		local radius, tall = hit.reach + ability.Wide, hit.reach * 2 + 7
		local foot = CFrame.new(hit.target.X, hit.ground, hit.target.Z)
		play((index - 1) * 0.08, ability.Duration, parts, function(t)
			local now = t * ability.Duration
			local up = math.clamp(math.min(now / 0.35, (ability.Duration - now) / 0.4), 0.01, 1)
			clockwork(parts, foot, 2 * radius, tall, up, now + index, math.max(1 - now % ability.Tick * 4, 0))
			local left = math.floor(math.max(ability.Duration - now, 0)) % 10
			for pillar = 0, 2 do
				local angle = pillar / 3 * 2 * math.pi - now * 0.5
				local at = foot * Vector3.new(math.sin(angle) * radius, tall * 0.42 * up + 0.3 * math.sin(now * 2 + pillar), math.cos(angle) * radius)
				Spells.digit(parts, 4 + pillar * 7, at, tall * 0.62 * up, left, 0.05, if pillar == 0 then GOLD else PALE_GOLD)
			end
		end)
		Pace.delay(0.35, Effects.burst, burst, hit.target, hit.glow, 1.3)
	end
end

-- Tamsin: crystals of ice that shoot up, stand for a moment and break into pieces. Each entry of list is { foot (a frame that
-- points up along the crystal), tall, thick, wait }. They break after stands seconds, all at once.
local ICE, FROST = Color3.fromRGB(150, 222, 255), Color3.fromRGB(226, 246, 255)
function Spells.ice(list, stands, name)
	local parts = takeMany(#list * 3, name, ICE)
	if not parts then
		return
	end
	for index, part in parts do
		part.Material = Enum.Material.Glass
		part.Color = if index % 3 == 1 then ICE else FROST
	end
	local seconds = stands + 0.7
	play(0, seconds, parts, function(t)
		local now = t * seconds
		for index, crystal in list do
			local trunk, middle, tip = parts[index * 3 - 2], parts[index * 3 - 1], parts[index * 3]
			local tall, thick = crystal.tall, crystal.thick
			if now < stands then
				local up = 1 - (1 - math.clamp((now - crystal.wait) / 0.22, 0, 1)) ^ 3
				-- It shivers just before it breaks.
				local shiver = if now > stands - 0.25 then math.sin(now * 90 + index) * 0.07 else 0
				local frame = crystal.foot * CFrame.new(shiver, tall * (up - 1), 0)
				local hidden = if up <= 0 then 1 else 0.22
				-- Three pieces, each thinner than the one below and turned a little, end in a point.
				place(trunk, frame * CFrame.new(0, tall * 0.29, 0) * CFrame.Angles(0, 0.78, 0), hidden, Vector3.new(thick, tall * 0.58, thick))
				place(middle, frame * CFrame.new(0, tall * 0.62, 0) * CFrame.Angles(0, 0.4, 0), hidden, Vector3.new(thick * 0.68, tall * 0.32, thick * 0.68))
				place(tip, frame * CFrame.new(0, tall * 0.86, 0) * CFrame.Angles(0, 0.78, 0), hidden, Vector3.new(thick * 0.32, tall * 0.28, thick * 0.32))
			else
				-- The pieces fly apart, turn over and fall.
				local since = now - stands
				local gone = math.clamp((since - 0.25) / 0.45, 0, 1)
				for half, part in { trunk, middle, tip } do
					local angle = index * 2.4 + half * 1.9
					local away = Vector3.new(math.cos(angle) * 13, 9 + half * 5, math.sin(angle) * 13) * since - Vector3.new(0, 34 * since * since, 0)
					place(part, CFrame.new((crystal.foot * CFrame.new(0, tall * (half * 0.28), 0)).Position + away) * CFrame.Angles(since * 9 + index, since * 7, since * 5),
						0.2 + 0.8 * gone, Vector3.new(thick * 0.7, math.min(tall * 0.2, 3), thick * 0.5) * (1 - 0.5 * gone))
				end
			end
		end
	end)
end

function CASTS.Spires(hits, _, burst, ability)
	local list = {}
	for index, hit in hits do
		if index > 8 then
			break
		end
		local foot = CFrame.new(hit.target.X, hit.ground, hit.target.Z) * CFrame.Angles(0, index * 1.3, 0)
		local wait = (index - 1) * 0.04
		-- One tall crystal behind the enemy and four that lean out around it.
		table.insert(list, { foot = foot * CFrame.new(0, 0, hit.reach + 0.6), tall = 8 + hit.reach * 2, thick = 1.7, wait = wait })
		for side = 1, 4 do
			local lean = foot * CFrame.Angles(0, side * 1.26, 0) * CFrame.new(0, 0, hit.reach + 1) * CFrame.Angles(0.42, 0, 0)
			table.insert(list, { foot = lean, tall = 4.5 + side % 2 * 1.6 + hit.reach, thick = 1.15, wait = wait + side * 0.03 })
		end
		Pace.delay(ability.Duration, Effects.burst, burst, hit.target, FROST, 1.5)
	end
	Spells.ice(list, ability.Duration, "Ice")
	Pace.delay(ability.Duration, shockwave, hits[1], hits[1].reach + 8)
end

-- And a palace of ice around them: a high tower in the middle, a wall of spires and a frozen floor.
function CASTS.Palace(hits, _, burst, ability)
	local hit, list = hits[1], {}
	local foot, radius = CFrame.new(hit.target.X, hit.ground, hit.target.Z), ability.Dome
	for index = 1, 14 do
		local tower = index % 2 == 0
		table.insert(list, { foot = foot * CFrame.Angles(0, index / 14 * 2 * math.pi, 0) * CFrame.new(0, 0, radius) * CFrame.Angles(if tower then 0 else 0.22, 0, 0), tall = if tower then 14 else 7.5, thick = if tower then 2.3 else 3, wait = index * 0.03 })
	end
	for index = 1, 5 do
		table.insert(list, { foot = foot * CFrame.Angles(0, index / 5 * 2 * math.pi, 0) * CFrame.new(0, 0, hit.reach + 2.4) * CFrame.Angles(0.12, 0, 0), tall = 11 + index % 2 * 6, thick = 1.6, wait = 0.3 + index * 0.04 })
	end
	Spells.ice(list, ability.Duration, "Ice")
	local floor = takeMany(1, "Ice", ICE)
	if floor then
		floor[1].Shape, floor[1].Material = Enum.PartType.Cylinder, Enum.Material.Glass
		play(0, ability.Duration + 0.3, floor, function(t)
			local wide = 2 * radius * math.min(t * 8, 1)
			place(floor[1], foot * CFrame.new(0, 0.12, 0) * CFrame.Angles(0, 0, math.pi / 2), 0.35 + 0.65 * math.clamp((t - 0.92) / 0.08, 0, 1), Vector3.new(0.14, wide, wide))
		end)
	end
	Pace.delay(ability.Duration, function()
		shockwave(hit, radius + 3)
		for index, other in hits do
			if index <= 6 then
				Effects.burst(burst, other.target, FROST, 1.8)
			end
		end
	end)
end

-- A flat point of ice made of two wedges. frame is the middle of its foot, and it points upwards from there.
function Spells.point(left, right, frame, wide, long, thick, transparency)
	for side, part in { left, right } do
		local way = if side == 1 then 1 else -1
		if part.Shape ~= Enum.PartType.Wedge then
			part.Shape = Enum.PartType.Wedge
		end
		place(part, frame * CFrame.new(way * wide / 4, long / 2, 0) * CFrame.Angles(0, way * -math.pi / 2, 0), transparency, Vector3.new(thick, long, wide / 2))
	end
end

-- A flower of ice that opens on the ground, stands for a moment and melts: pointed petals (12 at most) around a glowing heart.
function Spells.flower(at, size, petals, wait, stands, name)
	local parts = takeMany(petals * 2 + 1, name, ICE)
	if not parts then
		return
	end
	for index = 1, petals * 2 do
		parts[index].Color = if index > 12 then FROST elseif index % 2 == 0 then ICE else ICE:Lerp(FROST, 0.5)
	end
	local seconds = stands + 0.3
	play(wait, seconds, parts, function(t)
		local now = t * seconds
		local open = 1 - (1 - math.min(now / 0.28, 1)) ^ 3
		local gone = math.clamp((now - stands) / 0.3, 0, 1)
		for index = 1, petals do
			-- The inner petals stand up more than the outer ones.
			local inner = index > 6
			local long = size * (if inner then 0.8 else 1.05) * open + 0.05
			local lean = math.rad(if inner then 34 else 62) * open
			local petal = CFrame.new(at) * CFrame.Angles(0, index * math.pi / 3 + (if inner then 0.52 else 0) + now * 0.4, 0) * CFrame.Angles(-lean, 0, 0)
			Spells.point(parts[index * 2 - 1], parts[index * 2], petal, size * 0.46, long, size * 0.08, 0.12 + 0.88 * gone)
		end
		place(parts[petals * 2 + 1], CFrame.new(at + Vector3.new(0, size * 0.2, 0)) * CFrame.Angles(0.78, now * 3, 0.78), 0.05 + 0.95 * gone, Vector3.one * size * 0.24 * open + Vector3.one * 0.05)
	end)
end

-- Yukihana: five crescents fan out from her sword, and a flower of ice opens under everyone they meet.
function CASTS.Crescents(hits, _, burst)
	local main = hits[1]
	local way = (main.target - main.from) * Vector3.new(1, 0, 1)
	way = if way.Magnitude > 0.5 then way.Unit else Vector3.zAxis
	for index = -2, 2 do
		crescent(main.from, CFrame.Angles(0, index * 0.42, 0) * way, 27, if index == 0 then 7 else 5, main.ground, main.glow, main.light, math.abs(index) * 0.06)
	end
	for index, hit in hits do
		if index > 8 then
			break
		end
		Spells.flower(Vector3.new(hit.target.X, hit.ground + 0.1, hit.target.Z), 3 + hit.reach * 0.9, 6, 0.1 + index * 0.03, 0.9, "Bloom")
		if index <= 5 then
			Pace.delay(0.12 + index * 0.03, Effects.burst, burst, hit.target, FROST, 1.1)
		end
	end
end

-- And the big flower that opens when an enemy has gathered all of its petals.
function CASTS.Frostbloom(hits, _, burst)
	local hit = hits[1]
	Spells.flower(Vector3.new(hit.target.X, hit.ground + 0.1, hit.target.Z), 6 + hit.reach, 12, 0, 0.9, "Bloom")
	shockwave(hit, hit.reach + 9)
	splinters(hit, 8, 1.6)
	Effects.burst(burst, hit.target, FROST, 1.8)
end

-- Halvard: a ridge of ice like the back of a dragon runs from his sword to the enemy and closes around everyone there.
function CASTS.Ridge(hits, _, burst, ability)
	local main, list = hits[1], {}
	local start, finish = Vector3.new(main.from.X, main.ground, main.from.Z), Vector3.new(main.target.X, main.ground, main.target.Z)
	local long = (finish - start).Magnitude
	if long > 3 then
		local line = CFrame.lookAt(start, finish)
		for index = 1, 9 do
			local along = index / 9
			table.insert(list, { foot = line * CFrame.new(if index % 2 == 0 then 0.7 else -0.7, 0, -long * along * 0.92) * CFrame.Angles(-0.5, 0, 0), tall = 2.4 + 4 * along, thick = 0.9 + 0.7 * along, wait = along * 0.24 })
		end
	end
	for index, hit in hits do
		if index > 10 then
			break
		end
		local foot = CFrame.new(hit.target.X, hit.ground, hit.target.Z) * CFrame.Angles(0, index * 1.3, 0)
		for side = 1, 3 do
			table.insert(list, { foot = foot * CFrame.Angles(0, side * 2.09, 0) * CFrame.new(0, 0, hit.reach + 1) * CFrame.Angles(0.3, 0, 0), tall = 4.6 + side % 2 * 1.4 + hit.reach, thick = 1.2, wait = 0.24 + index * 0.02 + side * 0.03 })
		end
		if index <= 6 then
			Pace.delay(ability.Duration, Effects.burst, burst, hit.target, FROST, 1.4)
		end
	end
	Spells.ice(list, ability.Duration, "Ice")
end

-- And the breath of his dragon, that rolls over everyone from behind him.
function CASTS.Frostbreath(hits, _, burst)
	local hit = hits[1]
	local flat = (hit.target - hit.from) * Vector3.new(1, 0, 1)
	local way = if flat.Magnitude > 0.5 then flat.Unit else Vector3.zAxis
	local mouth, land = hit.from + Vector3.new(0, 5, 0) + way, Vector3.new(hit.target.X, hit.ground + 1, hit.target.Z)
	local side = way:Cross(Vector3.yAxis)
	local time = 0
	play(0, 1.1, {}, function(t)
		time = t
	end)
	Spells.breath(function()
		return mouth
	end, function()
		return land + way * 6 + side * math.sin(time * 5.5) * 7
	end, 0, 1.1, 6, 34, Spells.RIME)
	for index, other in hits do
		if index <= 9 then
			Spells.flower(Vector3.new(other.target.X, other.ground + 0.1, other.target.Z), 3 + other.reach * 0.8, 6, 0.35 + index * 0.03, 0.9, "Bloom")
		end
		if index <= 5 then
			Pace.delay(0.4, Effects.burst, burst, other.target, FROST, 1.3)
		end
	end
end

-- Sunniva's soldiers of light and sand: a winged helmet, a cape and a lance, in eight see-through blocks after first. frame
-- is between the feet, lunge from 0 to 1 is how far the lance is thrust out.
local SAND = Color3.fromRGB(226, 176, 92)
Spells.SOLDIER = 8
function Spells.soldier(parts, first, frame, size, hidden, lunge, glow, light)
	local function put(number, x, y, z, turn, sx, sy, sz, color)
		local part = parts[first + number]
		part.Color = color
		place(part, frame * CFrame.new(Vector3.new(x, y, z) * size) * turn, hidden, Vector3.new(sx, sy, sz) * size)
	end
	put(1, 0, 0.95, 0, CFrame.identity, 1.0, 1.9, 0.6, SAND)
	put(2, 0, 2.6, -0.15 * lunge, CFrame.Angles(-0.25 * lunge, 0, 0), 1.6, 1.5, 0.9, glow)
	put(3, 0, 3.75, -0.4 * lunge, CFrame.identity, 0.8, 0.85, 0.85, light)
	put(4, 0.5, 4.4, 0.1 - 0.4 * lunge, CFrame.Angles(0.3, 0, -0.35), 0.16, 1.4, 0.5, glow)
	put(5, -0.5, 4.4, 0.1 - 0.4 * lunge, CFrame.Angles(0.3, 0, 0.35), 0.16, 1.4, 0.5, glow)
	put(6, 0, 2.2, 0.75, CFrame.Angles(-0.2 - 0.5 * lunge, 0, 0), 1.7, 2.8, 0.14, SAND)
	put(7, 0.95, 2.5, -2.2 - 2.6 * lunge, CFrame.identity, 0.26, 0.26, 7, light)
	put(8, 0.95, 2.5, -0.6 - 2.6 * lunge, CFrame.Angles(0, 0, 0.78), 0.75, 0.75, 1.6, glow)
end

-- One wave of them: they rise out of the sand beside the enemies, strike as one and blow away.
function CASTS.Soldiers(hits, _, burst)
	local start = math.random(0, #hits - 1)
	for number = 1, 5 do
		local hit = hits[(start + number - 1) % #hits + 1]
		local parts = takeMany(Spells.SOLDIER, "Soldier", hit.glow)
		if not parts then
			return
		end
		local angle = math.random() * 2 * math.pi
		local middle = Vector3.new(hit.target.X, hit.ground, hit.target.Z)
		local frame = CFrame.lookAt(middle + Vector3.new(math.cos(angle), 0, math.sin(angle)) * (hit.reach + 5.2), middle)
		play((number - 1) * 0.03, 0.75, parts, function(t)
			local up = math.clamp(t / 0.25, 0, 1)
			local lunge = math.clamp((t - 0.38) / 0.14, 0, 1)
			local gone = math.clamp((t - 0.72) / 0.28, 0, 1)
			Spells.soldier(parts, 0, frame * CFrame.new(0, -4 * (1 - up) ^ 2, -1.6 * lunge), 1 - 0.25 * gone, 0.3 + 0.7 * gone, lunge, hit.glow, hit.light)
		end)
		if number <= 3 then
			Pace.delay(0.36, Effects.burst, burst, hit.target, hit.glow, 1)
		end
	end
end

-- One of them, called by a critical attack: it charges at the enemy, strikes once and is gone.
function CASTS.Soldier(hits, _, burst)
	local hit = hits[1]
	local parts = takeMany(Spells.SOLDIER, "Soldier", hit.glow)
	if not parts then
		return
	end
	local angle = math.random() * 2 * math.pi
	local middle = Vector3.new(hit.target.X, hit.ground, hit.target.Z)
	local frame = CFrame.lookAt(middle + Vector3.new(math.cos(angle), 0, math.sin(angle)) * (hit.reach + 4.6), middle)
	play(0, 0.75, parts, function(t)
		local up = math.clamp(t / 0.3, 0, 1)
		local lunge = math.clamp((t - 0.46) / 0.12, 0, 1)
		local gone = math.clamp((t - 0.72) / 0.28, 0, 1)
		Spells.soldier(parts, 0, frame * CFrame.new(0, -3 * (1 - up) ^ 2, 5 * (1 - up) - 1.2 * lunge), 0.9, 0.2 + 0.8 * gone, lunge, hit.glow, hit.light)
	end)
	Pace.delay(GameConfig.CastImpact, Effects.burst, burst, hit.target, hit.glow, 0.8)
end

-- Enkaro's full rage: a burning blade as tall as a house comes down on the target, and where it lands the ground splits into
-- lines of fire.
function CASTS.Meltdown(hits, _, burst, ability)
	local hit = hits[1]
	local ember, blood = Color3.fromRGB(255, 176, 70), Color3.fromRGB(120, 8, 20)
	local middle = Vector3.new(hit.target.X, hit.ground, hit.target.Z)
	local way = CFrame.lookAt(middle, Vector3.new(hit.from.X, hit.ground, hit.from.Z) + Vector3.new(0, 0, 0.01))
	local land = GameConfig.CastImpact
	local blade = takeMany(5, "Meltdown", hit.glow)
	if blade then
		blade[2].Color, blade[3].Color, blade[4].Color, blade[5].Color = ember, blood, blood, ember
		play(0, land + 0.5, blade, function(t)
			local now = t * (land + 0.5)
			local fall = math.clamp((now - 0.16) / (land - 0.16), 0, 1) ^ 2
			local shown = math.clamp(now / 0.12, 0, 1)
			local gone = math.clamp((now - land - 0.1) / 0.4, 0, 1)
			-- It hangs over the enemy, point down.
			local frame = way * CFrame.new(0, 30 * (1 - fall) - 1.5, 0) * CFrame.Angles(0, 0, math.rad(5))
			local hidden = 0.05 + 0.95 * math.max(1 - shown, gone)
			place(blade[1], frame * CFrame.new(0, 11, 0), hidden, Vector3.new(4.2, 20, 0.9))
			place(blade[2], frame * CFrame.new(0, 11, 0), hidden, Vector3.new(1.6, 22, 1.2))
			place(blade[3], frame * CFrame.new(0, 21.5, 0), hidden, Vector3.new(9, 1.6, 1.7))
			place(blade[4], frame * CFrame.new(0, 25, 0), hidden, Vector3.new(1.2, 6, 1.2))
			place(blade[5], frame * CFrame.new(0, 1.2, 0) * CFrame.Angles(0, 0, math.pi / 4), hidden, Vector3.new(3, 3, 0.9))
		end)
	end
	local lines, long = 8, 6
	local cracks = takeMany(lines * long, "Meltdown", hit.glow)
	if cracks then
		local start = math.random() * math.pi
		play(land, 0.8, cracks, function(t)
			for index, part in cracks do
				local line, step = (index - 1) % lines, (index - 1) // lines + 1
				local own = math.clamp((t - step / long * 0.3) / 0.65, 0, 1)
				local tall = (6.5 - step * 0.7) * math.sin(math.min(own * 1.3, 1) * math.pi)
				part.Color = if step % 3 == 0 then ember elseif step % 3 == 1 then hit.glow else blood
				place(part, CFrame.new(middle) * CFrame.Angles(0, start + line / lines * 2 * math.pi + math.sin(step * 2.3) * 0.12, 0) * CFrame.new(0, tall * 0.4, -1.5 - step / long * ability.Radius * 0.6) * CFrame.Angles(math.rad(-18), step, 0),
					if own > 0 and own < 1 then 0.05 + 0.5 * own else 1, Vector3.new(1.5, tall + 0.05, 1.5))
			end
		end)
	end
	Pace.delay(land, function()
		shockwave(hit, ability.Radius * 0.55)
		Effects.burst(burst, hit.target, nil, 2.6)
		for index = 2, math.min(#hits, 6) do
			Effects.burst(burst, hits[index].target, nil, 1.2)
		end
	end)
end

-- Hugo: a howl. Rings of sound stand up out of the ground and run outwards, and claws tear at everyone they pass.
function CASTS.Warcry(hits, _, burst, ability)
	local hit = hits[1]
	local count = 16
	local middle = CFrame.new(hit.from.X, hit.ground, hit.from.Z)
	for ring = 0, 2 do
		local parts = takeMany(count, "Warcry", if ring == 1 then hit.light else hit.glow)
		if parts then
			play(ring * 0.12, 0.6, parts, function(t)
				local out = 1.5 + (ability.Radius * 0.95 - ring * 4) * (1 - (1 - t) ^ 2)
				for index, part in parts do
					-- High and low by turns, like the edge of a sound wave.
					local tall = (if index % 2 == 0 then 4.4 else 2.2) * (1 - t) + 0.25
					place(part, middle * CFrame.Angles(0, (index + ring * 0.5) / count * 2 * math.pi, 0) * CFrame.new(0, tall / 2 + ring * 0.5, -out) * CFrame.Angles(math.rad(-24), 0, 0),
						0.12 + 0.88 * fadeOut(t), Vector3.new(out * 0.36, tall, 0.35))
				end
			end)
		end
	end
	for index, other in hits do
		if index <= 5 then
			local frame = CFrame.lookAt(other.target, Vector3.new(hit.from.X, other.target.Y, hit.from.Z) + Vector3.new(0, 0, 0.01)) * CFrame.new(0, 0.3, -other.reach - 0.4) * CFrame.Angles(0, 0, 0.6)
			local parts, draw = clawMarks("Rend", frame, 5 + other.reach * 1.5, other.glow, other.light)
			if parts then
				play(0.3, 0.45, parts, draw)
			end
		end
		Pace.delay(0.36, Effects.burst, burst, other.target, other.glow, if index == 1 then 1.6 else 1)
	end
end

-- Hugo: a roar that splits the ground. Lines of broken rock run out from him, a little further round with every roar.
function CASTS.Quake(hits, _, burst, ability)
	local hit = hits[1]
	local lines, long = 7, 7
	local parts = takeMany(lines * long, "Quake", hit.glow)
	if not parts then
		return
	end
	local dark = hit.glow:Lerp(Color3.fromRGB(30, 24, 40), 0.75)
	local start = math.random() * math.pi
	local middle = CFrame.new(hit.from.X, hit.ground, hit.from.Z)
	play(0, 0.85, parts, function(t)
		for index, part in parts do
			local line, step = (index - 1) % lines, (index - 1) // lines + 1
			local own = math.clamp((t - step / long * 0.4) / 0.55, 0, 1)
			local up = math.sin(math.min(own * 1.25, 1) * math.pi)
			local tall = (2.2 + step * 0.8) * up
			part.Color = if step % 3 == 0 then hit.light elseif step % 3 == 1 then hit.glow else dark
			place(part, middle * CFrame.Angles(0, start + line / lines * 2 * math.pi + math.sin(step * 2.1) * 0.09, 0) * CFrame.new(0, tall * 0.4, -2 - step / long * ability.Radius * 0.8) * CFrame.Angles(math.rad(-26), step, 0),
				if own > 0 and own < 1 then 0.03 else 1, Vector3.new(0.7 + step * 0.13, tall + 0.05, 0.7 + step * 0.13))
		end
	end)
	shockwave({ target = hit.from, ground = hit.ground, glow = hit.glow }, ability.Radius * 0.7)
	for index, other in hits do
		if index <= 5 then
			Pace.delay(0.35, Effects.burst, burst, Vector3.new(other.target.X, other.ground + 0.15, other.target.Z), other.glow, 1.2)
		end
	end
end

-- Sidonie: strings shoot from enemy to enemy until all of them hang in one web. It pulls tight, and the sword cuts through.
function CASTS.Cradle(hits, _, burst)
	local main, points = hits[1], {}
	for index, hit in hits do
		if index <= 8 then
			table.insert(points, hit.target)
		end
	end
	-- Pegs around the target, so that even one enemy ends up in a web.
	for index = 1, math.max(4, 9 - #points) do
		local angle = index / math.max(4, 9 - #points) * 2 * math.pi + 0.4
		table.insert(points, Vector3.new(main.target.X + math.cos(angle) * (main.reach + 7), main.ground + 0.3 + index % 2 * 5, main.target.Z + math.sin(angle) * (main.reach + 7)))
	end
	local lines = {}
	for index in points do
		for _, skip in { 1, 3 } do
			table.insert(lines, { points[index], points[(index + skip - 1) % #points + 1] })
		end
	end
	local parts = takeMany(#lines, "String", THREAD)
	if not parts then
		return
	end
	play(0, 0.95, parts, function(t)
		local tight = math.clamp((t - 0.32) / 0.12, 0, 1)
		for index, part in parts do
			part.Color = if tight > 0 and t < 0.6 then THREAD_LIGHT else THREAD
			local shown = math.clamp((t - index / #parts * 0.14) / 0.14, 0, 1)
			string3d(part, lines[index][1], lines[index][2], shown, 0.1 + 0.9 * fadeOut(t), if tight > 0 then 0.26 * (1 - t) + 0.04 else 0.09)
		end
	end)
	for index, hit in hits do
		if index <= 4 then
			Pace.delay(0.2 + index * 0.04, puppetSword, hit, 0.6)
		end
		Pace.delay(0.42, Effects.burst, burst, hit.target, hit.glow, if index == 1 then 1.7 else 1.1)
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
			Pace.delay(wait + 0.1, Effects.burst, "SpellSpark", hit.target, hit.glow, 1.5)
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
			Pace.delay(0.35, Effects.burst, "SpellStar", hit.target, hit.glow, 1.2)
		end
	end
end

-- A dragon does these two herself (see fly in Followers). Here the enemies only catch fire.
function CASTS.Breath(hits, _, burst)
	for index, hit in hits do
		if index <= 8 then
			Pace.delay(0.25 + index * 0.03, Effects.burst, burst, hit.target, nil, if index == 1 then 1.8 else 1.1)
		end
	end
	shockwave(hits[1], hits[1].reach + 5)
end
CASTS.Strafe = CASTS.Breath

-- Spirit wolves, one for each enemy.
function CASTS.Pack(hits)
	for index, hit in hits do
		if index <= 7 then
			Pace.delay((index - 1) * 0.05, wolfAttack, hit)
		end
	end
	shockwave(hits[1], hits[1].reach + 5)
end

-- The small ones that go with a trait. They come often, so each is only a few blocks.

-- Vesna: an enemy that got too hot goes up in a column of fire.
function CASTS.Flare(hits, _, burst, ability)
	local hit, count = hits[1], 9
	local parts = takeMany(count, "Flare", hit.glow)
	if parts then
		local middle = Vector3.new(hit.target.X, hit.ground, hit.target.Z)
		play(0.12, 0.6, parts, function(t)
			for index, part in parts do
				local out = (hit.reach + 5) * (1 - (1 - t) ^ 2)
				local tall = (5 - index % 3) * math.sin(math.min(t * 1.2 + 0.1, 1) * math.pi)
				part.Color = if index % 3 == 0 then Color3.fromRGB(255, 232, 150) elseif index % 3 == 1 then Color3.fromRGB(255, 146, 50) else Color3.fromRGB(214, 58, 26)
				place(part, CFrame.new(middle) * CFrame.Angles(0, index / count * 2 * math.pi, 0) * CFrame.new(0, tall * 0.5, -out) * CFrame.Angles(0, index, 0),
					0.08 + 0.92 * fadeOut(t), Vector3.new(1.5, tall + 0.05, 1.5))
			end
		end)
	end
	shockwave(hit, ability.Radius * 0.8)
	Pace.delay(0.12, Effects.burst, burst, hit.target, nil, 2)
end

-- Sidonie: the strings between tied enemies glint for a moment as they pass on the damage.
function CASTS.Threads(hits)
	local lines = {}
	for index = 2, math.min(#hits, 7) do
		table.insert(lines, { hits[index - 1].target, hits[index].target })
	end
	local parts = if #lines > 0 then takeMany(#lines, "String", THREAD) else nil
	if parts then
		play(0, 0.5, parts, function(t)
			for index, part in parts do
				string3d(part, lines[index][1], lines[index][2], math.min(t / 0.25, 1), 0.1 + 0.9 * fadeOut(t), 0.1)
			end
		end)
	end
end

-- Tamsin: the ice around an enemy bursts, and its splinters fly in every direction.
function CASTS.Shards(hits, _, burst)
	local hit, count = hits[1], 8
	local parts = takeMany(count, "Ice", FROST)
	if parts then
		play(0, 0.45, parts, function(t)
			for index, part in parts do
				local aim = CFrame.new(hit.target) * CFrame.Angles(0, index / count * 2 * math.pi, 0) * CFrame.Angles(math.rad(12 + index % 3 * 22), 0, 0)
				place(part, aim * CFrame.new(0, -4 * t * t, -(hit.reach + 1 + 7 * (1 - (1 - t) ^ 2))) * CFrame.Angles(0, 0, index + t * 5), 0.1 + 0.9 * fadeOut(t), Vector3.new(0.5, 0.5, 2.2))
			end
		end)
	end
	Effects.burst(burst, hit.target, FROST, 1.4)
end

-- Lucifer: the soul of a fallen enemy drifts over to her.
function CASTS.Soul(hits)
	local hit = hits[1]
	local way = { from = hit.target, target = hit.from, glow = hit.glow, light = hit.light }
	missile(way, 0.1, 0.7, Vector3.new(0, 5, 0), { { 0.7, 0.08 }, { 0.4, 0.2 } }, "Soul")
end

-- Nyra: a spark carries the fire from one enemy to the next.
function CASTS.Leap(hits, _, burst)
	local from, to = hits[1], hits[2] or hits[1]
	missile({ from = from.target, target = to.target, glow = Color3.fromRGB(255, 130, 44), light = Color3.fromRGB(255, 226, 140) }, 0, 0.35, Vector3.new(0, 5, 0), { { 0.6, 0.1 }, { 0.35, 0.25 } }, "Leap", function()
		Effects.burst(burst, to.target, nil, 0.7)
	end)
end

-- Corvin: one straight cut of pale light, and the enemy is gone.
function CASTS.Cull(hits, _, burst)
	local hit = hits[1]
	local parts = takeMany(1, "Cull", hit.light)
	if parts then
		local frame = CFrame.new(hit.target) * CFrame.Angles(0, math.random() * math.pi, math.rad(35))
		play(0, 0.3, parts, function(t)
			place(parts[1], frame, 0.05 + 0.95 * fadeOut(t), Vector3.new((hit.reach + 5) * 2 * math.min(t / 0.3, 1) + 0.1, 0.3 * (1 - t) + 0.03, 0.3 * (1 - t) + 0.03))
		end)
	end
	Effects.burst(burst, hit.target, hit.glow, 0.9)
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

-- One strike of a companion that blinks from enemy to enemy: cuts for fighters, or a hail of shots
-- from close by. One that is in the middle of a storm only leaves a spark.
function Spells.flick(companion, ability, from, spot, ground, turn)
	if tooFar(spot.at) then
		return
	end
	local glow = companion.Glow or PLAIN
	local hit = { body = {}, from = from, target = spot.at, ground = ground, reach = spot.width / 2, glow = glow, light = glow:Lerp(Color3.new(1, 1, 1), 0.6) }
	if ability.Look == "Cuts" then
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

-- Lucifer: a cyclone of dark blades and feathers with her in the eye of it.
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

-- Sunniva: a legion of light stands around her. Its soldiers charge out at the enemies in turn, and come back for the next.
function STORMS.Legion(storm)
	local count, round = 8, 0.8
	local parts = takeMany(count * Spells.SOLDIER, "Soldier", storm.glow)
	if not parts then
		return
	end
	local charges = {}
	play(0, storm.seconds, parts, function(t)
		local now, foot = t * storm.seconds, storm.at()
		if not foot then
			return giveHidden(parts)
		end
		local targets = storm.near()
		for number = 1, count do
			local angle = number / count * 2 * math.pi + now * 0.5
			local post = foot + Vector3.new(math.cos(angle), 0, math.sin(angle)) * 6.5
			local clock = now / round + number / count
			local turn, along = math.floor(clock), clock % 1
			local charge = charges[number]
			if not charge or charge.turn ~= turn then
				local target = #targets > 0 and targets[(turn * 3 + number) % #targets + 1]
				charge = { turn = turn, to = target and Vector3.new(target.X, foot.Y, target.Z) }
				charges[number] = charge
			end
			local at, look, lunge = post, post + (post - foot), 0
			if charge.to then
				local way = charge.to - post
				local stop = charge.to - (if way.Magnitude > 0.1 then way.Unit else Vector3.xAxis) * 4.5
				-- Out in a rush, a thrust, and it dissolves to stand at its post again.
				at, look, lunge = post:Lerp(stop, math.min(along / 0.45, 1) ^ 2), charge.to, math.clamp((along - 0.45) / 0.12, 0, 1)
			end
			local ends = math.clamp(math.min(now / 0.4, (storm.seconds - now) / 0.4), 0, 1)
			local shown = ends * math.clamp(math.min(along / 0.12, if charge.to then (1 - along) / 0.25 else 1), 0, 1)
			local level = Vector3.new(look.X, at.Y, look.Z)
			if (level - at).Magnitude < 0.1 then
				level = at + Vector3.zAxis
			end
			Spells.soldier(parts, (number - 1) * Spells.SOLDIER, CFrame.lookAt(at, level), 1, 1 - 0.7 * shown, lunge, storm.glow, storm.light)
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

-- Yukihana: she dances through her own snowfall. Petals of ice whirl around her and long, thin cuts draw circles in them.
function STORMS.Flurry(storm)
	local petals, arcs, long = 34, 3, 7
	local parts = takeMany(petals + arcs * long, "Flurry", storm.glow)
	if not parts then
		return
	end
	local sparkle = 0
	play(0, storm.seconds, parts, function(t)
		local now, foot = t * storm.seconds, storm.at()
		if not foot then
			return giveHidden(parts)
		end
		local size = math.min(now / 0.5, (storm.seconds - now) / 0.4, 1)
		local middle = CFrame.new(foot)
		for index = 1, petals do
			local out = storm.radius * (0.18 + 0.56 * (index * 0.618 % 1)) * size
			local high = 9 * (1 - (now * 0.35 + index * 0.37) % 1) + 0.3
			parts[index].Color = if index % 3 == 0 then storm.glow else storm.light
			place(parts[index], middle * CFrame.Angles(0, index * 2.4 + now * (2.6 - index % 3 * 0.5), 0) * CFrame.new(0, high, -out) * CFrame.Angles(now * 3 + index, now * 2, index), 0.12 + 0.88 * (1 - size), Vector3.new(0.9, 0.1, 0.55))
		end
		for index = 1, arcs * long do
			local arc, along = (index - 1) % arcs, (index - 1) // arcs
			local radius = storm.radius * (0.34 + arc * 0.17) * size + 0.1
			local part = parts[petals + index]
			part.Color = if along < 2 then storm.light else storm.glow
			place(part, middle * CFrame.new(0, 2 + arc * 1.2, 0) * CFrame.Angles(0.1 * (arc - 1), arc * 2.1 + now * (7.5 - arc) - along * 0.24, 0) * CFrame.new(0, 0, -radius), 0.1 + along * 0.12, Vector3.new(radius * 0.27, 0.16, 1.5 * (1 - along / long) + 0.15))
		end
		if now >= sparkle then
			sparkle += 0.8
			Effects.burst("SpellSpark", foot + Vector3.new(0, 3, 0), storm.light, 1.4)
		end
	end)
end

-- Halvard: the Rimewyrm uncoils and circles him, close to the ground, with a crest of ice along its back.
function STORMS.Coil(storm)
	local long = 26
	local parts = takeMany(long * 2 + 5, "Coil", storm.glow)
	if not parts then
		return
	end
	for index = 1, long do
		parts[index].Material = Enum.Material.Glass
	end
	play(0, storm.seconds, parts, function(t)
		local now, foot = t * storm.seconds, storm.at()
		if not foot then
			return giveHidden(parts)
		end
		local size = math.min(now / 0.5, (storm.seconds - now) / 0.4, 1)
		local hidden = 1 - size
		-- Where its body is, that many turns behind the head. It rises and dips, and winds in and out.
		local function at(behind)
			local angle = now * 4.2 - behind
			local out = storm.radius * (0.52 + 0.1 * math.sin(now * 2 - behind * 1.5)) * size + 0.5
			return foot + Vector3.new(math.cos(angle) * out, 3 + 1.5 * math.sin(now * 5 - behind * 2.4), math.sin(angle) * out)
		end
		for index = 1, long do
			local front, back = at((index - 1) * 0.16), at(index * 0.16)
			local wide = 2.5 * (1 - (index / long) ^ 2 * 0.85)
			local frame = CFrame.lookAt(front:Lerp(back, 0.5), front)
			parts[index].Color = if index % 2 == 0 then storm.glow else storm.light
			place(parts[index], frame, 0.12 + 0.88 * hidden, Vector3.new(wide, wide, (front - back).Magnitude * 1.12))
			parts[long + index].Color = storm.light
			place(parts[long + index], frame * CFrame.new(0, wide * 0.62, wide * 0.2) * CFrame.Angles(math.rad(-38), 0, 0), hidden, Vector3.new(0.16, wide * 0.9, wide * 0.45))
		end
		local head = CFrame.lookAt(at(-0.1), at(-0.2))
		local skull, snout, eyes = parts[long * 2 + 1], parts[long * 2 + 2], parts[long * 2 + 3]
		skull.Color, snout.Color, eyes.Color = storm.glow, storm.light, Color3.fromRGB(230, 255, 255)
		place(skull, head, 0.05 + 0.95 * hidden, Vector3.new(3.2, 2.5, 3.2))
		place(snout, head * CFrame.new(0, -0.3, -2.4), 0.05 + 0.95 * hidden, Vector3.new(2, 1.5, 2.6))
		place(eyes, head * CFrame.new(0, 0.7, -1.3), hidden, Vector3.new(3.4, 0.4, 0.7))
		for side = -1, 1, 2 do
			local horn = parts[long * 2 + 4 + (side + 1) / 2]
			horn.Color = storm.light
			place(horn, head * CFrame.new(side * 1.1, 1.7, 2.1) * CFrame.Angles(math.rad(28), side * 0.25, 0), hidden, Vector3.new(0.5, 0.5, 3.6))
		end
	end)
end

-- Sidonie: she turns on her heel with both guns firing, while three swords swing round her on their strings.
function STORMS.Waltz(storm)
	local swords, each = 3, 6
	local parts = takeMany(swords * each, "String", storm.glow)
	if not parts then
		return
	end
	local steel = Color3.fromRGB(226, 224, 236)
	local nextShot, turn = 0, 0
	play(0, storm.seconds, parts, function(t)
		local now, foot = t * storm.seconds, storm.at()
		if not foot then
			return giveHidden(parts)
		end
		local size = math.min(now / 0.4, (storm.seconds - now) / 0.4, 1)
		local hand = foot + Vector3.new(0, 4.4, 0)
		for sword = 0, swords - 1 do
			-- They swing out and in as they go round.
			local reach = storm.radius * (0.4 + 0.22 * math.sin(now * 2.6 + sword * 2.1)) * size
			local frame = CFrame.new(foot + Vector3.new(0, 2 + math.sin(now * 4 + sword * 2) * 0.8, 0)) * CFrame.Angles(0, sword / swords * 2 * math.pi - now * 6, 0) * CFrame.new(0, 0, -reach - 1) * CFrame.Angles(0, -math.pi / 2, 0)
			local first = sword * each
			parts[first + 1].Color, parts[first + 2].Color, parts[first + 3].Color = steel, storm.light, storm.light
			place(parts[first + 1], frame, 0, Vector3.new(0.2, 0.9, 5))
			place(parts[first + 2], frame, 0.05, Vector3.new(0.26, 0.24, 4.5))
			place(parts[first + 3], frame * CFrame.new(0, 0, 2.6), 0, Vector3.new(0.3, 2, 0.3))
			parts[first + 4].Color = THREAD
			string3d(parts[first + 4], hand, (frame * CFrame.new(0, 0.6, 2.6)).Position, 1, 0.1, 0.12)
			parts[first + 5].Color = THREAD
			string3d(parts[first + 5], hand, (frame * CFrame.new(0, 0.4, -1.6)).Position, 1, 0.1, 0.12)
			-- The path the blade leaves.
			place(parts[first + 6], frame * CFrame.new(-0.5, 0, 4.4) * CFrame.Angles(0, -0.2, 0), 0.5, Vector3.new(0.1, 0.5, 4))
		end
		while now >= nextShot do
			nextShot += 0.12
			turn += 1
			local targets = storm.near()
			local from = foot + Vector3.new(0, 2.6, 0)
			local aim = #targets > 0 and targets[turn % #targets + 1]
			local angle = -now * 11
			local to = aim or from + Vector3.new(math.cos(angle), 0, math.sin(angle)) * storm.radius * 0.8
			missile({ from = from + (to - from).Unit * 1.6, target = to, glow = storm.glow, light = storm.light }, 0, 0.16, Vector3.zero, { { 0.26, 0.3 }, { 0.12, 0.55 } }, "Tracer", if aim and turn % 2 == 0 then function()
				Effects.burst("SpellSpark", to, storm.glow, 0.6)
			end else nil)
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

-- Fire ----------------------------------------------------------------------------------------------------

Spells.RIME = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(206, 240, 255), Color3.fromRGB(134, 208, 255), Color3.fromRGB(92, 140, 236) } -- or of frost
local FIRE = { Color3.fromRGB(255, 244, 190), Color3.fromRGB(255, 200, 74), Color3.fromRGB(255, 124, 34), Color3.fromRGB(190, 44, 18) }
-- The colour of fire of this age, from 0 (white hot) to 1.
local function fireColor(age, colors)
	colors = colors or FIRE
	local place = math.clamp(age, 0, 0.999) * (#colors - 1)
	local index = math.floor(place)
	return colors[index + 1]:Lerp(colors[index + 2], place - index)
end

-- A stream of fire out of a mouth for some seconds. maw() and aim() give where it starts and what it is blown at on every
-- frame, or nil once there is nothing to draw. wide is how far it has spread by the time it gets there.
-- colors makes it something else than fire.
function Spells.breath(maw, aim, wait, seconds, wide, count, colors)
	local parts = takeMany(count, "Breath", FIRE[2])
	if not parts then
		return
	end
	play(wait, seconds, parts, function(t)
		local now, from, to = t * seconds, maw(), aim()
		for index, part in parts do
			-- Each piece flies the same way over and over, one after the other.
			local flight = now * 2.6 - index / count
			local along = flight % 1
			local born = now - along / 2.6
			if not from or not to or flight < 0 or born > seconds - 0.45 then
				part.Transparency = 1
			else
				local angle, out = index * 2.4 + math.floor(flight) * 1.7, (index * 0.618 % 1) ^ 0.5 * wide * along
				local line = CFrame.lookAt(from, to + Vector3.new(0, 0, 0.001))
				local size = wide * (0.12 + 0.5 * along)
				part.Color = fireColor(along * 0.9 + (index % 3) * 0.05, colors)
				place(part, line * CFrame.new(math.cos(angle) * out, math.sin(angle) * out, -(to - from).Magnitude * along) * CFrame.Angles(now * 5 + index, index, now * 4),
					0.08 + 0.6 * along ^ 2, Vector3.new(size, size, size * 1.5))
			end
		end
	end)
end

-- Flames that lick up from the ground. places is a list of { at = spot on the ground, wait = when it lights, size }.
function Spells.flames(places, seconds)
	local parts = takeMany(#places, "Flame", FIRE[3])
	if not parts then
		return
	end
	play(0, seconds, parts, function(t)
		local now = t * seconds
		for index, part in parts do
			local spot = places[index]
			local age, left = now - spot.wait, seconds - now
			if age < 0 then
				part.Transparency = 1
			else
				local lick = 0.7 + 0.3 * math.sin(now * 11 + index * 1.9)
				local tall = spot.size * lick * math.min(age / 0.2, 1) * math.clamp(left / 0.6, 0, 1) + 0.05
				part.Color = fireColor(0.3 + (index * 0.37 + now * 0.9) % 1 * 0.6)
				place(part, CFrame.new(spot.at + Vector3.new(0, tall * 0.45, 0)) * CFrame.Angles(0.14 * math.sin(now * 6 + index), index * 1.3, 0.14 * math.cos(now * 5 + index)), 0.18, Vector3.new(spot.size * 0.36, tall, spot.size * 0.36))
			end
		end
	end)
end

-- Burnt ground: black patches with glowing cracks in them, embers that rise and only here and there a low flame. places is
-- like that of the flames, with size how wide a patch is.
function Spells.scorch(places, seconds)
	local ash, soot = Color3.fromRGB(34, 26, 26), Color3.fromRGB(41, 30, 28)
	local ground = takeMany(#places, "Scorch", ash)
	local cracks = takeMany(#places * 2, "ScorchCrack", FIRE[3])
	local embers = takeMany(#places, "Ember", FIRE[2])
	local function strength(spot, now)
		return math.min((now - spot.wait) / 0.35, 1) * math.clamp((seconds - now) / 1.2, 0, 1)
	end
	for index, part in ground or {} do
		part.Material = Enum.Material.Slate
		part.Shape = Enum.PartType.Cylinder
		part.Color = if index % 3 == 0 then soot else ash
	end
	if ground then
		play(0, seconds, ground, function(t)
			local now = t * seconds
			for index, part in ground do
				local spot = places[index]
				if now < spot.wait then
					part.Transparency = 1
				else
					local power = strength(spot, now)
					local wide = spot.size * (0.6 + 0.4 * math.min((now - spot.wait) / 0.35, 1))
					-- Each lies a hair higher than the one before, so they never flicker through each other.
					place(part, CFrame.new(spot.at + Vector3.new(0, 0.04 + index * 0.004, 0)) * CFrame.Angles(0, 0, math.pi / 2), 1 - power, Vector3.new(0.08, wide, wide))
				end
			end
		end)
	end
	if cracks then
		play(0, seconds, cracks, function(t)
			local now = t * seconds
			for number, part in cracks do
				local index = (number + 1) // 2
				local spot, second = places[index], number % 2 == 0
				if now < spot.wait then
					part.Transparency = 1
				else
					local age = now - spot.wait
					-- White hot at first, then a slow glow that comes and goes.
					part.Color = fireColor(math.clamp(0.1 + age * 0.35, 0, 0.62) + 0.16 * math.sin(now * 2.3 + index))
					-- The second one goes on where the first one ends, but another way.
					local grown = math.min(age / 0.3, 1)
					local turn, first = index * 2.1, spot.size * 0.42 * grown
					local long = if second then spot.size * 0.3 * grown else first
					local frame = CFrame.new(spot.at + Vector3.new(0, 0.1 + #places * 0.004, 0)) * CFrame.Angles(0, turn, 0)
					if second then
						frame *= CFrame.new(0, 0, -first / 2) * CFrame.Angles(0, if index % 2 == 0 then 0.9 else -0.9, 0) * CFrame.new(0, 0, -long / 2)
					end
					place(part, frame, 1 - 0.92 * strength(spot, now), Vector3.new(0.2 + index % 3 * 0.07, 0.07, long))
				end
			end
		end)
	end
	if embers then
		play(0, seconds, embers, function(t)
			local now = t * seconds
			for index, part in embers do
				local spot = places[index]
				local age = now - spot.wait
				if age < 0 then
					part.Transparency = 1
				elseif index % 5 == 0 then
					-- A low flame at the edge of the patch.
					local tall = (1.1 + 0.4 * math.sin(now * 10 + index)) * strength(spot, now) + 0.05
					part.Color = fireColor(0.45 + 0.2 * math.sin(now * 7 + index))
					place(part, CFrame.new(spot.at + Vector3.new(spot.size * 0.3, tall / 2, 0)) * CFrame.Angles(0.15 * math.sin(now * 6 + index), index, 0), 0.25, Vector3.new(0.6, tall, 0.6))
				else
					local rise = (age * 0.55 + index * 0.37) % 1
					part.Color = fireColor(0.25 + rise * 0.6)
					local drift = Vector3.new(math.sin(index * 2.4 + rise * 3), 0, math.cos(index * 1.9 + rise * 2)) * spot.size * 0.3
					place(part, CFrame.new(spot.at + drift + Vector3.new(0, 0.2 + rise * 4.5, 0)) * CFrame.Angles(now * 3, index, now * 2), 1 - (1 - rise) * 0.85 * strength(spot, now), Vector3.one * (0.26 - 0.14 * rise))
				end
			end
		end)
	end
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
-- Returns how long a thrown weapon is out of the hand, if it throws one. also is the list of enemies it goes on to.
function Spells.perform(companion, body, from, target, turn, also)
	if tooFar(target.at) then
		return nil
	end
	local glow = companion.Glow or PLAIN
	return ATTACKS[companion.Vfx or "Shot"]({
		body = body, mob = target.mob, from = from, target = target.at, ground = target.ground, reach = target.width / 2,
		glow = glow, light = glow:Lerp(Color3.new(1, 1, 1), 0.6), also = also,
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
Spells.THREAD, Spells.THREAD_LIGHT = THREAD, THREAD_LIGHT
Spells.takeMany, Spells.play, Spells.place, Spells.fadeOut, Spells.bolt, Spells.sword, Spells.hang, Spells.clawMarks, Spells.string3d =
	takeMany, play, place, fadeOut, bolt, sword, hang, clawMarks, string3d

function Spells.start()
	folder = Instance.new("Folder")
	folder.Name = "Spells"
	folder.Parent = workspace
end

return Spells
