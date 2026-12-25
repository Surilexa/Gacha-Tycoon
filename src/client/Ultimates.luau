-- The ultimates: big effects that cross the whole arena. Each companion has its own mix of look, colour and particles
-- (Ultimates in GameConfig). They are built from the same reused blocks as every other attack, so they add nothing to
-- load. The damage lands Impact seconds in, which is when every look peaks.
local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Formulas = require(Shared.Formulas)
local Effects = require(script.Parent.Effects)
local Pace = require(script.Parent.Pace)
local Rig = require(script.Parent.Rig)
local Spells = require(script.Parent.Spells)

local RADIUS = 58 -- how far they reach from the middle of the arena
local WHITE = Color3.new(1, 1, 1)

local Ultimates = {}
local random = Random.new()

-- show describes one ultimate: center (the middle of the ground), glow and light (colours), burst (particles),
-- spots (a list of { at, width }, one per enemy), length and impact (seconds), ability (from GameConfig), feet, own and
-- away (from the camera), and cheer (a function that lights up every hero on their side). Some return a path for the companion; see Ultimates.play.
local LOOKS = {}

local function eased(t)
	return 1 - (1 - t) ^ 2
end

-- Particles on every enemy at the moment the damage lands. when(spot) can give each its own moment instead.
local function burstAll(show, when)
	for index, spot in show.spots do
		if index <= 12 then
			Pace.delay(if when then when(spot) else show.impact, Effects.burst, show.burst, spot.at, show.tinted, 1.6)
		end
	end
end

-- A ring along the ground that runs out from a point.
local function ring(show, at, radius, wait, seconds, height)
	local count = 18
	local parts = Spells.takeMany(count, "UltimateRing", show.glow)
	if not parts then
		return
	end
	local middle = CFrame.new(at.X, show.center.Y + 0.3, at.Z)
	Spells.play(wait, seconds, parts, function(t)
		local out = 1 + radius * eased(t)
		for index, part in parts do
			part.Color = if index % 3 == 0 then show.light else show.glow
			local tall = height * (1 - t) + 0.3
			Spells.place(part, middle * CFrame.Angles(0, index / count * 2 * math.pi, 0) * CFrame.new(0, tall / 2, -out), 0.15 + 0.85 * Spells.fadeOut(t), Vector3.new(out * 0.36, tall, 1.2))
		end
	end)
end

-- A tall wave that rolls from the entrance to the far end, over everything.
function LOOKS.Wave(show)
	local columns = 22
	local parts = Spells.takeMany(columns * 2, "UltimateWave", show.glow)
	if not parts then
		return
	end
	Spells.play(0, show.length, parts, function(t)
		local front = -RADIUS + 2 * RADIUS * math.min(t / 0.92, 1)
		for index = 1, columns do
			local z = ((index - 0.5) / columns * 2 - 1) * RADIUS
			local edge = math.sqrt(math.max(1 - (z / RADIUS) ^ 2, 0))
			-- The crest bows forwards in the middle and ripples from side to side.
			local x = front + 9 * edge + 2.5 * math.sin(index * 1.3 + t * 14)
			local inside = x * x + z * z < (RADIUS + 6) ^ 2
			local tall = (7 + 5 * edge + 2.5 * math.sin(index * 0.9 + t * 11)) * math.min(t * 6, 1)
			local hidden = if inside then 0.12 + 0.88 * math.clamp((t - 0.88) / 0.12, 0, 1) else 1
			local wide = 2 * RADIUS / columns + 0.3
			local base = CFrame.new(show.center + Vector3.new(x, 0, z))
			parts[index].Color = show.glow
			Spells.place(parts[index], base * CFrame.new(-1.5, tall * 0.42, 0) * CFrame.Angles(0, 0, -0.25), math.max(hidden, 0.3), Vector3.new(3, tall * 0.85, wide))
			parts[columns + index].Color = show.light
			Spells.place(parts[columns + index], base * CFrame.new(1.2, tall * 0.86, 0) * CFrame.Angles(0, 0, -0.9), hidden, Vector3.new(1.2, tall * 0.4, wide))
		end
	end)
	burstAll(show, function(spot)
		return math.clamp((spot.at.X - show.center.X + RADIUS) / (2 * RADIUS), 0, 1) * show.length * 0.85
	end)
end

-- Something falls on every enemy, and all over the arena around them.
function LOOKS.Storm(show)
	local places = {}
	for index, spot in show.spots do
		if index <= 12 then
			table.insert(places, spot.at)
		end
	end
	while #places < 38 do
		local angle, out = random:NextNumber() * 2 * math.pi, RADIUS * math.sqrt(random:NextNumber()) * 0.95
		table.insert(places, show.center + Vector3.new(math.cos(angle) * out, 0, math.sin(angle) * out))
	end
	for index, at in places do
		local parts = Spells.takeMany(3, "UltimateStar", show.glow)
		if not parts then
			break
		end
		parts[1].Color = show.light
		local real = index <= #show.spots and index <= 12
		local fall = 0.5
		local wait = if real then show.impact - fall else random:NextNumber() * (show.length - fall)
		local size = if real then 4.6 else 3
		local land = Vector3.new(at.X, show.center.Y + 0.8, at.Z)
		local sky = land + Vector3.new(10, 44, 6)
		Spells.play(wait, fall, parts, function(t)
			local here = sky:Lerp(land, t * t)
			local spin = CFrame.new(here) * CFrame.Angles(t * 7, t * 5, 0)
			Spells.place(parts[1], spin * CFrame.Angles(0.78, 0, 0.78), 0, Vector3.one * size)
			Spells.place(parts[2], spin, 0.1, Vector3.one * size)
			Spells.place(parts[3], CFrame.lookAt(here + (sky - land).Unit * 12, sky), 0.35, Vector3.new(size * 0.55, size * 0.55, 22))
		end, function()
			if real or index % 3 == 0 then
				Effects.burst(show.burst, land, show.tinted, if real then 1.6 else 1)
			end
		end)
	end
	ring(show, show.center, RADIUS, show.impact, show.length - show.impact, 3)
end

-- A crescent the size of the arena that cuts across it. turn is the way it goes and tilt how much it leans, in radians.
local function greatCut(center, glow, light, number, turn, tilt, wait, seconds)
	local count = 15
	local parts = Spells.takeMany(count, "UltimateBlade", glow)
	if not parts then
		return
	end
	local direction = if number % 2 == 0 then 1 else -1
	local frame = CFrame.new(center + Vector3.new(0, 5, 0)) * CFrame.Angles(0, turn, 0) * CFrame.Angles(0, 0, tilt)
	Spells.play(wait, seconds, parts, function(t)
		local forward = -RADIUS * 0.9 + 1.8 * RADIUS * t
		for index, part in parts do
			local along = (index - (count + 1) / 2) / count
			local size = math.cos(along * math.pi)
			part.Color = if size > 0.7 then light else glow
			local shown = index / count <= math.min(t / 0.3, 1)
			local bow = CFrame.Angles(0, -direction * along * math.rad(120), 0) * CFrame.new(0, 0, -34)
			Spells.place(part, frame * CFrame.new(0, 0, 34 - forward) * bow, if shown then 0.1 + 0.9 * Spells.fadeOut(t) else 1, Vector3.new(7, 0.5, 1 + 10 * size))
		end
	end)
end

-- Four crescents the size of the arena, cutting across it one after another.
function LOOKS.Blades(show)
	for cut = 0, 3 do
		greatCut(show.center, show.glow, show.light, cut, cut * math.pi / 4, math.rad(({ 14, -14, 26, -26 })[cut + 1]), cut * 0.26, 0.62)
	end
	burstAll(show)
	ring(show, show.center, RADIUS, show.impact - 0.1, 0.6, 2)
end

-- A star gathers over the arena, then bursts into rings and a dome of light.
function LOOKS.Nova(show)
	local peak = show.impact / show.length
	local core = Spells.takeMany(3, "UltimateCore", show.glow)
	if core then
		core[1].Color = show.light
		Spells.play(0, show.length, core, function(t)
			local grown = math.min(t / peak, 1)
			local after = math.max(t - peak, 0) / (1 - peak)
			local size = 2 + 9 * grown ^ 2 + 26 * after
			local at = CFrame.new(show.center + Vector3.new(0, 26 - 20 * grown ^ 4, 0))
			Spells.place(core[1], at * CFrame.Angles(t * 5, t * 7, 0), 0.05 + 0.95 * after, Vector3.one * size * 0.8)
			Spells.place(core[2], at * CFrame.Angles(0.8 - t * 6, 0, t * 5), 0.35 + 0.65 * after, Vector3.one * size)
			Spells.place(core[3], CFrame.new(show.center + Vector3.new(0, 30, 0)), 0.55 + 0.45 * after, Vector3.new(1 + size * 0.25, 60, 1 + size * 0.25))
		end)
	end
	-- Sparks drawn in from the edge while it gathers.
	local count = 16
	local sparks = Spells.takeMany(count, "UltimateSpark", show.light)
	if sparks then
		Spells.play(0, show.impact, sparks, function(t)
			for index, part in sparks do
				local along = (t * 1.6 + index * 0.37) % 1
				local out = RADIUS * 0.8 * (1 - along) + 1
				local angle = index / count * 2 * math.pi + along * 2.2
				local at = show.center + Vector3.new(math.cos(angle) * out, 1 + 20 * along * (1 - t), math.sin(angle) * out)
				Spells.place(part, CFrame.lookAt(at, show.center + Vector3.new(0, 12, 0)), 0.2 + 0.5 * (1 - along), Vector3.new(0.4, 0.4, 5))
			end
		end)
	end
	for index = 0, 2 do
		ring(show, show.center, RADIUS, show.impact - 0.08 + index * 0.13, 0.55, 9 - index * 3)
	end
	burstAll(show)
end

-- Pillars of light come down on every enemy.
function LOOKS.Pillars(show)
	local places = {}
	for index, spot in show.spots do
		if index <= 14 then
			table.insert(places, { at = spot.at, wide = spot.width * 0.7 + 1, wait = 0.35 + index * 0.05 })
		end
	end
	for index = 1, 8 do -- and a circle of them around the edge
		local angle = index / 8 * 2 * math.pi
		table.insert(places, { at = show.center + Vector3.new(math.cos(angle) * 48, 0, math.sin(angle) * 48), wide = 3, wait = index * 0.04 })
	end
	for _, spot in places do
		local parts = Spells.takeMany(3, "UltimatePillar", show.glow)
		if not parts then
			break
		end
		parts[2].Color = show.light
		local foot = Vector3.new(spot.at.X, show.center.Y, spot.at.Z)
		Spells.play(spot.wait, show.length - spot.wait, parts, function(t)
			local wide = spot.wide * (math.min(t / 0.15, 1) + 0.12 * math.sin(t * 30)) * (1 - Spells.fadeOut(t) * 0.8)
			local fall = math.min(t / 0.18, 1)
			local tall = 62 * fall
			local beam = CFrame.new(foot + Vector3.new(0, 62 - tall / 2, 0)) * CFrame.Angles(0, t * 3, 0)
			Spells.place(parts[1], beam, 0.35 + 0.65 * Spells.fadeOut(t), Vector3.new(wide, tall, wide))
			Spells.place(parts[2], beam, 0.05 + 0.95 * Spells.fadeOut(t), Vector3.new(wide * 0.45, tall, wide * 0.45))
			Spells.place(parts[3], CFrame.new(foot + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, -t * 5, 0), 0.2 + 0.8 * Spells.fadeOut(t), Vector3.new(wide * 2.4 * fall, 0.4, wide * 2.4 * fall))
		end)
	end
	burstAll(show)
end

-- A spiral that opens from the middle until it fills the arena.
function LOOKS.Vortex(show)
	local peak = show.impact / show.length
	local arms, long = 5, 13
	local parts = Spells.takeMany(arms * long, "UltimateVortex", show.glow)
	if not parts then
		return
	end
	Spells.play(0, show.length, parts, function(t)
		local reach = RADIUS * eased(math.min(t / peak, 1))
		for index, part in parts do
			local arm, along = (index - 1) % arms, ((index - 1) // arms + 1) / long
			local angle = arm / arms * 2 * math.pi + t * 7 - along * 2.6
			local out = 2 + reach * along
			local high = 1.2 + 7 * math.sin(along * math.pi) * (1 - along * 0.4) + math.sin(t * 12 + along * 9)
			part.Color = if (arm + index // arms) % 3 == 0 then show.light else show.glow
			local size = 1.4 + 2.6 * along
			Spells.place(part, CFrame.new(show.center + Vector3.new(0, high, 0)) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -out) * CFrame.Angles(0.5, 0.5, t * 6 + index),
				0.08 + 0.92 * Spells.fadeOut(t), Vector3.new(size * 1.9, size * 0.3, size))
		end
	end)
	burstAll(show)
	ring(show, show.center, RADIUS, show.impact - 0.1, 0.55, 4)
end

-- A pack of spirit wolves that runs through the whole arena, from the entrance to the far end.
function LOOKS.Pack(show)
	local count = 11
	for index = 1, count do
		local parts = Spells.takeMany(Spells.WOLF_BLOCKS, "UltimateWolf", show.glow)
		if not parts then
			break
		end
		parts[4].Color, parts[5].Color = show.light, show.light
		local z = ((index - 0.5) / count * 2 - 1) * RADIUS * 0.86
		local edge = math.sqrt(1 - (z / RADIUS) ^ 2) * RADIUS
		local size = 3 + random:NextNumber()
		local wait = random:NextNumber() * show.length * 0.22
		Spells.play(wait, show.length - wait, parts, function(t)
			local at = show.center + Vector3.new(-edge + 2 * edge * t, 0, z + 2 * math.sin(t * 5 + index))
			Spells.wolf(parts, CFrame.lookAt(at, at + Vector3.xAxis), size, t * 5 + index * 0.3, 0.08 + 0.92 * math.max(math.clamp(1 - t * 8, 0, 1), Spells.fadeOut(t)))
		end)
	end
	burstAll(show, function(spot)
		return math.clamp((spot.at.X - show.center.X + RADIUS) / (2 * RADIUS), 0, 1) * show.length * 0.8 + 0.15
	end)
	ring(show, show.center, RADIUS, show.impact, 0.5, 3)
end

-- What strikes the arena along with the giant.
local STRIKES = {}

-- The Storm God: lightning gathers in the drawn sword, then two cuts sweep from side to side across the whole arena, one
-- after the other, and cross in the middle.
STRIKES["Storm God"] = function(show, foot, towards)
	for index = 0, 3 do
		local tip = foot + Vector3.new(0, 44, 0) - towards * 6
		Spells.bolt(tip + Vector3.new(14 - index * 9, 40, index * 6 - 9), tip, show.glow, show.impact * (0.62 + index * 0.08), 2.4)
	end
	for cut = 0, 1 do
		local count = 21
		local parts = Spells.takeMany(count, "UltimateCut", show.glow)
		if not parts then
			break
		end
		local direction = if cut == 0 then 1 else -1
		-- Each one starts at the giant and is as wide as the arena.
		local frame = CFrame.lookAt(foot + Vector3.new(0, 8, 0), foot + Vector3.new(0, 8, 0) + towards) * CFrame.Angles(0, 0, math.rad(9 * direction))
		Spells.play(show.impact - 0.12 + cut * 0.42, 0.6, parts, function(t)
			local swept = math.min(t / 0.4, 1) * (count + 1)
			for index, part in parts do
				local along = (index - (count + 1) / 2) / count
				local size = math.cos(along * math.pi)
				part.Color = if size > 0.6 then show.light else show.glow
				Spells.place(part, frame * CFrame.Angles(0, -direction * along * math.rad(120), 0) * CFrame.new(0, 0, -58 - t * 12),
					if index <= swept then 0.1 + 0.9 * Spells.fadeOut(t) else 1, Vector3.new(7.5, 0.9, 2 + 13 * size * (1 - 0.5 * t)))
			end
		end)
	end
	local camera = workspace.CurrentCamera
	for index, spot in show.spots do
		-- Nothing right in front of the camera, where it would hide the rest.
		if index <= 12 and (not camera or (camera.CFrame.Position - spot.at).Magnitude > 26) then
			Spells.bolt(spot.at + Vector3.new(6, 58, 5), Vector3.new(spot.at.X, show.center.Y, spot.at.Z), show.glow, show.impact - 0.1 + (index % 4) * 0.09, 1.3)
		end
	end
end

-- The World Cradle: a ring of swords hangs over the arena and falls with the great one.
STRIKES["World Cradle"] = function(show)
	for index = 1, 10 do
		local angle = index / 10 * 2 * math.pi
		Spells.sword(show.center + Vector3.new(math.cos(angle) * 44, 0, math.sin(angle) * 44), show.glow, show.light, show.impact * 0.4 + index * 0.05, 5, show.impact * 0.6 - index * 0.05)
	end
	for index, spot in show.spots do
		if index <= 10 then
			Spells.sword(Vector3.new(spot.at.X, show.center.Y, spot.at.Z), show.glow, show.light, show.impact - 0.35, 3.4, 0.35)
		end
	end
end

-- The Rimewyrm: its breath sweeps from one side of the arena to the other, and whoever it touches is caught in ice.
STRIKES.Rimewyrm = function(show, foot, towards, giant)
	local maw = giant and giant.model:FindFirstChild("Maw")
	local side = towards:Cross(Vector3.yAxis)
	local seconds, along = show.length - show.impact + 0.1, 0
	Spells.play(show.impact - 0.15, seconds, {}, function(t)
		along = t
	end)
	Spells.breath(function()
		return if maw and maw.Parent then maw.Position else foot + Vector3.new(0, 30, 0) + towards * 20
	end, function()
		return show.center + towards * 6 - side * 34 * (1 - 2 * along)
	end, show.impact - 0.15, seconds, 15, 60, Spells.RIME)
	local list = {}
	for index, spot in show.spots do
		if index <= 12 then
			for lean = 1, 2 do
				table.insert(list, { foot = CFrame.new(spot.at.X, show.center.Y, spot.at.Z) * CFrame.Angles(0, index * 2 + lean * 3.1, 0) * CFrame.new(0, 0, spot.width / 2 + 0.8) * CFrame.Angles(0.32, 0, 0), tall = spot.width + 4 + lean, thick = 1.9, wait = show.impact + index * 0.02 })
			end
		end
	end
	for index = 1, 14 do -- and a jagged edge around the arena
		local angle = index / 14 * 2 * math.pi
		table.insert(list, { foot = CFrame.new(show.center) * CFrame.Angles(0, angle, 0) * CFrame.new(0, -0.5, 50) * CFrame.Angles(0.3, 0, 0), tall = 9 + index * 5 % 4 * 2.5, thick = 3.4, wait = show.impact + 0.1 + index * 0.03 })
	end
	Spells.ice(list, show.length - 0.35, "UltimateIce")
end

-- Returns a function that hides a model: 0 shows it as it is, 1 makes it invisible.
local function fader(rig)
	local parts, faded = {}, nil
	for _, part in rig.model:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			part.CastShadow = false
			parts[part] = part.Transparency -- spirits are a little see-through
		end
	end
	return function(hidden)
		if hidden ~= faded then
			faded = hidden
			for part, solid in parts do
				part.Transparency = solid + (1 - solid) * hidden
			end
		end
	end
end

-- A spirit as tall as the sky rises at the far side of the arena and acts out its Ultimate animation.
function LOOKS.Colossus(show)
	local ability, away = show.ability, show.away
	local foot = show.center + away * ability.Out
	local giant = Rig.new(ability.Model, ability.Scale, workspace)
	if giant then
		giant:play("Ultimate")
		local fade = fader(giant)
		Spells.play(0, show.length, {}, function(t)
			fade(math.clamp(math.max(1 - t / 0.14, (t - 0.86) / 0.14), 0, 1))
			-- A whole second passes for each frame, so the giant takes every pose exactly on time.
			giant:step(1, CFrame.lookAt(foot, foot - away), t)
		end, function()
			giant:destroy()
		end)
	end
	STRIKES[ability.Model](show, foot, -away, giant)
	ring(show, foot, 30, 0, 0.7, 3)
	for index = 0, 2 do
		ring(show, show.center, RADIUS, show.impact + index * 0.14, 0.6, 5 - index)
	end
	burstAll(show)
	if show.companion.Class ~= "Ranged" then
		return nil
	end
	-- A mage appears in front of it, floating higher and higher, and commands it with one gesture.
	local before, stand = 0.3, foot - away * ability.Front
	Pace.delay(before, Spells.streak, show.companion, show.feet + Vector3.new(0, 2, 0), stand + Vector3.new(0, 6, 0))
	Pace.delay(before, Effects.burst, "SpellStar", stand + Vector3.new(0, 6, 0), show.glow, 1.8)
	-- How high its feet are by now.
	local function height(now)
		return 4 + 5 * eased(math.min(now / show.impact, 1)) + 0.4 * math.sin(now * 2.5)
	end
	-- Blades of light open behind them like a halo.
	local blades = 11
	local halo = Spells.takeMany(blades, "UltimateHalo", show.glow)
	if halo then
		Spells.play(before, show.length - before, halo, function(t)
			local now = before + t * (show.length - before)
			local open = eased(math.clamp((now - before) / 0.6, 0, 1))
			local middle = CFrame.lookAt(stand, stand + away) * CFrame.new(0, height(now) + 3, -1.6)
			for index, part in halo do
				part.Color = if index % 2 == 0 then show.light else show.glow
				Spells.place(part, middle * CFrame.Angles(0, 0, ((index - 1) / (blades - 1) - 0.5) * math.rad(230) * open) * CFrame.new(0, 3.4 + 2.2 * open, 0),
					0.1 + 0.9 * math.clamp((t - 0.88) / 0.12, 0, 1), Vector3.new(0.55, if index % 2 == 0 then 5.4 else 3.8, 0.2))
			end
		end)
	end
	return function(now)
		if now < before then
			return { at = show.feet, look = show.center }
		elseif now < show.length then
			local gesture = math.clamp((now - show.impact + 0.45) / 0.9, 0, 1)
			return { at = stand + Vector3.new(0, height(now), 0), look = show.center - away * 60, play = if gesture > 0 and gesture < 1 then "Attack" else "Idle", swing = if gesture > 0 and gesture < 1 then gesture else nil }
		end
		return nil
	end
end

-- Enkaro: he leaps into the sky and blinks from enemy to enemy up there, each time with a cut down at them. Then he rises
-- over the middle, burning chains reach up and take hold of a blood red meteor, and he brings it down on everything.
function LOOKS.Inferno(show)
	local ability = show.ability
	local dark, ember = show.glow:Lerp(Color3.new(0, 0, 0), 0.55), Color3.fromRGB(255, 176, 70)
	local hot = Color3.fromRGB(255, 226, 170)
	local top = show.center + Vector3.new(0, 22, 0)
	local cuts = {}
	for number = 1, ability.Cuts do
		local spot = show.spots[(number - 1) % math.max(#show.spots, 1) + 1]
		local angle = number * 2.4
		local target = if spot then spot.at else show.center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * 22
		target = Vector3.new(target.X, show.center.Y + 1, target.Z)
		local from = target + Vector3.new(math.cos(angle) * 9, 14, math.sin(angle) * 9)
		local at = ability.CutFrom + (number - 1) * ability.CutGap
		cuts[number] = { from = from, target = target, at = at }
		local before = if number > 1 then cuts[number - 1].from else show.feet + Vector3.new(0, 12, 0)
		Pace.delay(at - 0.07, Spells.streak, show.companion, before, from + Vector3.new(0, 3, 0))
		-- A crescent that comes down over them from high above, and the burning line it leaves in the ground.
		local count = 9
		local parts = Spells.takeMany(count + 1, "UltimateSlash", show.glow)
		if parts then
			local hand = from + Vector3.new(0, 3, 0)
			local reach = (target - hand).Magnitude
			local frame = CFrame.lookAt(hand, target)
			local line = CFrame.lookAt(target, target + (target - from) * Vector3.new(1, 0, 1)) * CFrame.new(0, -0.8, 0)
			parts[count + 1].Color = ember
			Spells.play(at - 0.04, 0.5, parts, function(t)
				local swept = math.min(t / 0.22, 1) * (count + 1)
				for index = 1, count do
					local along = (index - (count + 1) / 2) / count
					local size = math.cos(along * math.pi)
					parts[index].Color = if size > 0.75 then hot else show.glow
					Spells.place(parts[index], frame * CFrame.Angles(math.rad(-105) * along, 0, 0) * CFrame.new(0, 0, -reach), if index <= swept then 0.08 + 0.92 * Spells.fadeOut(t) else 1,
						Vector3.new(0.5, reach * 0.22, 0.6 + 4.6 * size * (1 - 0.6 * t)))
				end
				Spells.place(parts[count + 1], line, if t > 0.15 then 0.05 + 0.95 * Spells.fadeOut(t) else 1, Vector3.new(0.9 * (1 - 0.7 * t), 0.3, 15))
			end)
		end
		Pace.delay(at, Effects.burst, show.burst, target, nil, 1)
	end
	local last = cuts[#cuts].at + 0.2
	Pace.delay(last, Spells.streak, show.companion, cuts[#cuts].from, top)

	-- The meteor: a glowing core in a dark crust, with flames behind it as it falls.
	local grow, drop = last - 0.35, show.impact - 0.42
	local sky = top + Vector3.new(0, 17, 0)
	local function meteorAt(now)
		return sky:Lerp(show.center + Vector3.new(0, 5, 0), math.clamp((now - drop) / (show.impact - drop), 0, 1) ^ 2)
	end
	local crust = 8
	local meteor = Spells.takeMany(6 + crust, "UltimateMeteor", show.glow)
	if meteor then
		meteor[2].Color, meteor[3].Color = ember, hot
		for index = 7, #meteor do
			meteor[index].Color = dark
		end
		Spells.play(grow, show.length - grow, meteor, function(t)
			local now = grow + t * (show.length - grow)
			local up, after = eased(math.clamp((now - grow) / 0.7, 0, 1)), math.clamp((now - show.impact) / (show.length - show.impact), 0, 1)
			local falling = now > drop and now < show.impact
			local at = CFrame.new(meteorAt(now)) * CFrame.Angles(now * 1.3, now * 0.9, 0.4)
			local size = 17 * up * (1 + 1.3 * after)
			for index = 1, 3 do
				Spells.place(meteor[index], at * CFrame.Angles(index * 0.8, index * 1.1, 0), (if index == 1 then 0.05 else 0.35) + (if index == 1 then 0.95 else 0.65) * math.min(after * 1.6, 1), Vector3.one * size * (0.62 + index * 0.05))
			end
			for index = 4, 6 do
				Spells.place(meteor[index], CFrame.new(meteorAt(now) + Vector3.new(0, size * (0.3 + (index - 3) * 0.42), 0)) * CFrame.Angles(0, now * 9 + index, 0), if falling then 0.25 + (index - 4) * 0.2 else 1, Vector3.new(1, 1.6, 1) * size * (1 - (index - 3) * 0.2))
			end
			for index = 1, crust do
				local turn = CFrame.Angles(index * 2.4, index * 1.7, index)
				Spells.place(meteor[6 + index], at * turn * CFrame.new(0, 0, size * 0.42 * (1 + 2.6 * after)), if after > 0.7 then 1 else 0, Vector3.new(0.42, 0.36, 0.2) * size * (1 - after))
			end
		end)
	end
	local count, long = 4, 14
	for chain = 1, count do
		local parts = Spells.takeMany(long, "UltimateChain", show.glow)
		if not parts then
			break
		end
		local angle = (chain + 0.5) / count * 2 * math.pi
		local foot = show.center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * RADIUS * 0.8
		for index, part in parts do
			part.Color = if index % 2 == 0 then ember else dark
		end
		local wait = grow + 0.25 + chain * 0.05
		Spells.play(wait, show.impact - wait + 0.2, parts, function(t)
			Spells.hang(parts, foot, meteorAt(wait + t * (show.impact - wait + 0.2)), math.min(t / 0.35, 1), 2.5 * (1 - t), if t > 0.9 then (t - 0.9) * 10 else 0, 2)
		end)
	end
	-- Columns of fire, first where the enemies stand and then all around.
	local places = {}
	for index, spot in show.spots do
		if index <= 12 then
			table.insert(places, { at = spot.at, wait = show.impact - 0.06, tall = 17 })
		end
	end
	for index = 1, 10 do
		local angle = index / 10 * 2 * math.pi
		table.insert(places, { at = show.center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * (18 + index % 3 * 15), wait = show.impact + index % 3 * 0.14, tall = 12 })
	end
	for _, spot in places do
		local parts = Spells.takeMany(3, "UltimateFlame", show.glow)
		if not parts then
			break
		end
		parts[2].Color, parts[3].Color = ember, show.light
		Spells.play(spot.wait, 0.9, parts, function(t)
			local tall = spot.tall * math.min(t / 0.18, 1) * (1 - 0.35 * t)
			for index, part in parts do
				local high = tall * (1.15 - index * 0.25)
				Spells.place(part, CFrame.new(spot.at.X, show.center.Y + high / 2, spot.at.Z) * CFrame.Angles(0, t * 8 + index * 0.5, 0), 0.1 + index * 0.08 + 0.7 * Spells.fadeOut(t), Vector3.new(3.6 - index * 0.8, high, 3.6 - index * 0.8) * (1 - 0.6 * t) + Vector3.new(0, high * 0.6 * t, 0))
			end
		end)
	end
	for index = 0, 2 do
		ring(show, show.center, RADIUS, show.impact + index * 0.15, 0.6, 7 - index * 2)
	end
	burstAll(show)
	return function(now)
		if now < ability.CutFrom - 0.07 then
			-- The leap.
			local along = now / (ability.CutFrom - 0.07)
			return { at = show.feet + Vector3.new(0, 14 * eased(along), 0), look = cuts[1].target, play = "Leap" }
		elseif now < last then
			local number = math.clamp(math.floor((now + 0.07 - ability.CutFrom) / ability.CutGap) + 1, 1, #cuts)
			local cut = cuts[number]
			local along = math.clamp((now + 0.07 - cut.at) / ability.CutGap, 0, 1)
			return { at = cut.from - Vector3.new(0, 1.5 * along, 0), look = cut.target, play = "Attack", swing = along * 0.4 + (if number % 2 == 0 then 0.46 else 0), tilt = math.rad(-38) }
		elseif now < show.impact + 0.15 then
			-- He holds the meteor up and then throws it down.
			local thrown = math.clamp((now - drop + 0.1) / 0.3, 0, 1)
			return { at = top + Vector3.new(0, 1.5 * math.sin(now * 3), 0), look = top - show.away, play = "Attack", swing = 0.02 + 0.38 * thrown, tilt = math.rad(20 - 60 * thrown) }
		end
		return nil
	end
end

-- Hugo: he howls at the far side of the arena and the Great Wolf rises behind him, made of moonlight and as big as a
-- house. They pounce together, and where they land its claws tear through the whole arena, and through the screen.
function LOOKS.Howl(show)
	local ability, towards = show.ability, -show.away
	local far, land = show.center + show.away * 42, show.center + towards * 6
	local rise, leap = 0.12, 0.62
	local dark = show.glow:Lerp(Color3.new(0, 0, 0), 0.6)
	Pace.delay(rise, Spells.streak, show.companion, show.feet + Vector3.new(0, 2, 0), far + Vector3.new(0, 2, 0))
	for index = 0, 1 do
		ring(show, far, 34, rise + index * 0.2, 0.5, 6 - index * 2)
	end
	local wolf = Rig.new(ability.Model, ability.Scale, workspace)
	if wolf then
		local parts, faded = {}, nil
		for _, part in wolf.model:GetDescendants() do
			if part:IsA("BasePart") and part.Transparency < 1 then
				part.CastShadow = false
				part.Material = Enum.Material.Neon
				local bright = math.max(part.Color.R, part.Color.G, part.Color.B)
				part.Color = if bright > 0.75 then show.light else dark:Lerp(show.glow, bright)
				table.insert(parts, part)
			end
		end
		Spells.play(0, show.length, {}, function(t)
			local now = t * show.length
			local hidden = math.clamp(math.max(1 - (now - rise) / 0.35, (now - show.impact - 0.3) / 0.6), 0, 1)
			if hidden ~= faded then
				faded = hidden
				for _, part in parts do
					part.Transparency = 0.35 + 0.65 * hidden
				end
			end
			local along = math.clamp((now - leap) / (show.impact - leap), 0, 1)
			local on = math.max(now - show.impact, 0) * 9
			local at = (far + show.away * 8):Lerp(land + show.away * 17, along) + towards * on + Vector3.new(0, 14 * along * (1 - along), 0)
			wolf:play(if along == 0 then "Idle" elseif along < 1 then "Leap" else "Attack")
			-- A big step in time, so it is in each pose at once.
			wolf:step(0.12, CFrame.lookAt(at, at + towards), if along == 0 then nil elseif along < 1 then along else math.min((now - show.impact) / 0.6, 1))
		end, function()
			wolf:destroy()
		end)
	end
	-- Two rakes over the ground, high enough to pass above the enemies.
	for cut = 0, 1 do
		local way = if cut == 0 then 1 else -1
		local frame = CFrame.new(show.center + Vector3.new(0, 7, 0)) * CFrame.Angles(0, way * math.pi / 4, 0) * CFrame.Angles(math.rad(-62), 0, 0)
		local parts, draw = Spells.clawMarks("UltimateClaw", frame, 96, show.glow, show.light)
		if parts then
			Spells.play(show.impact - 0.1 + cut * 0.25, 0.7, parts, draw)
		end
		-- And the same right in front of the player's own eyes, from corner to corner.
		if show.own then
			local torn, tear = Spells.clawMarks("ScreenClaw", function()
				return workspace.CurrentCamera.CFrame * CFrame.new(0, 0, -9) * CFrame.Angles(0, 0, math.rad(-32) * way)
			end, 24, show.glow, show.light)
			if torn then
				Spells.play(show.impact + cut * 0.2, 0.45, torn, tear)
			end
		end
	end
	for index = 0, 2 do
		ring(show, show.center, RADIUS, show.impact + index * 0.13, 0.6, 8 - index * 2)
	end
	burstAll(show)
	return function(now)
		if now < rise then
			return { at = show.feet, look = show.center }
		elseif now < leap then
			return { at = far, look = show.center, tilt = math.rad(24) } -- the howl
		elseif now < show.impact then
			local along = (now - leap) / (show.impact - leap)
			return { at = (far + towards * 8):Lerp(land + towards * 6, along) + Vector3.new(0, 18 * along * (1 - along), 0), look = show.center + towards * 60, play = "Leap" }
		elseif now < show.length - 0.4 then
			return { at = land + towards * 6, look = show.center + towards * 60, play = "Attack", swing = math.min((now - show.impact) / 0.5, 1) }
		end
		return nil
	end
end

-- Lucifer: one cut from high above opens a tear in the world. It hangs there, pulls at everything and closes once it has
-- struck its last.
local TEAR = 12 -- pieces from top to bottom
local BENDS = { 0, 1.3, -0.4, 1.7, 0.1, -1.5, 0.2, -1, 1, -0.4, 1, -0.3, 0.6 } -- where it turns, one more than its pieces
local tear -- the middle of the last one
function LOOKS.Rift(show)
	local ability = show.ability
	local opens, tall = 0.5, 33
	local lasts = show.impact + ability.Waves * ability.Gap + 0.7
	local void, deep = Color3.fromRGB(10, 2, 18), Color3.fromRGB(104, 24, 130)
	local face = CFrame.lookAt(show.center, show.center - show.away) * CFrame.Angles(0, 0, math.rad(-13))
	tear = show.center + Vector3.new(0, tall * 0.5, 0)
	local high = face:PointToWorldSpace(Vector3.new(0, tall + 1, 0))
	Pace.delay(0.18, Spells.streak, show.companion, show.feet + Vector3.new(0, 2, 0), high)
	-- Three layers: a dark glow, a bright edge and nothing at all.
	local parts = Spells.takeMany(TEAR * 3, "UltimateRift", show.glow)
	if parts then
		for index, part in parts do
			part.Color = if index <= TEAR then deep elseif index <= TEAR * 2 then show.glow else void
		end
		Spells.play(opens, lasts - opens, parts, function(t)
			local now = opens + t * (lasts - opens)
			local cut = math.clamp((now - opens) / (show.impact - opens), 0, 1)
			local open = eased(math.clamp((now - show.impact + 0.15) / 0.5, 0, 1)) * math.clamp((lasts - now) / 0.45, 0, 1)
			for index, part in parts do
				local layer, piece = (index - 1) // TEAR, (index - 1) % TEAR + 1
				local along = (piece - 0.5) / TEAR -- from the top
				local wide = 0.5 + 8.5 * math.sin(along * math.pi) ^ 0.8 * open * (1 + 0.1 * math.sin(now * 5 + piece * 1.7))
				local shown = along <= cut and now < lasts - 0.04
				local bend = 0.4 + 0.9 * open
				local over, under, high = BENDS[piece] * bend, BENDS[piece + 1] * bend, tall / TEAR
				Spells.place(part, face * CFrame.new((over + under) / 2, tall * (1 - along) + 1, 0) * CFrame.Angles(0, 0, math.atan2(under - over, high)),
					if not shown then 1 elseif layer == 0 then 0.5 else 0, Vector3.new(wide + (if layer == 0 then 3.4 elseif layer == 1 then 1.1 else 0), math.sqrt(high * high + (over - under) ^ 2) * 1.12, 0.4 + layer * 0.5))
			end
		end)
	end
	-- What it pulls in from all over the arena.
	local count = 22
	local shards = Spells.takeMany(count, "UltimateShard", show.glow)
	if shards then
		for index, part in shards do
			part.Color = if index % 3 == 0 then show.light elseif index % 3 == 1 then deep else show.glow
		end
		Spells.play(show.impact, lasts - show.impact - 0.2, shards, function(t)
			local now = t * (lasts - show.impact - 0.2)
			for index, part in shards do
				local along = (now * 0.55 + index * 0.618) % 1
				local angle = index * 2.4 + along * 3
				local out = 52 * (1 - along) ^ 1.3
				local at = tear + Vector3.new(math.cos(angle) * out, (index % 7 - 3) * 4 * (1 - along) - tall * 0.4 * (1 - along), math.sin(angle) * out)
				Spells.place(part, CFrame.lookAt(at, tear + Vector3.new(0, 0.01, 0)), if now < along * 0.3 or t > 0.96 then 1 else 0.15 + 0.5 * (1 - along), Vector3.new(0.5, 0.5, 2 + 5 * along))
			end
		end)
	end
	ring(show, show.center, RADIUS, show.impact, 0.6, 6)
	ring(show, show.center, RADIUS, show.impact + 0.15, 0.6, 3)
	burstAll(show)
	return function(now)
		local along = math.clamp((now - opens) / (show.impact - opens), 0, 1)
		if now < 0.18 then
			return { at = show.feet, look = show.center }
		elseif now < show.length then
			-- Down along the tear with her scythe in it.
			return { at = high:Lerp(show.center, along) - show.away * 4, look = show.center + show.away * 60, play = "Attack", swing = 0.4 * along, tilt = math.rad(-20 * (1 - along)) }
		end
		return nil
	end
end

-- Each time the tear strikes, a dark thread snaps from it to everyone.
local AGAIN = {}
function AGAIN.Rift(companion, spots)
	local camera = workspace.CurrentCamera
	if not tear or camera and (camera.CFrame.Position - tear).Magnitude > GameConfig.Vfx.ViewDistance + RADIUS then
		return
	end
	local glow, from = companion.Glow or WHITE, tear
	for index = 1, math.min(#spots, 8) do
		local parts = Spells.takeMany(2, "UltimateThread", glow)
		if not parts then
			break
		end
		parts[2].Color = Color3.fromRGB(10, 2, 18)
		local at = spots[index].at
		Spells.play(0, 0.34, parts, function(t)
			for place, part in parts do
				Spells.string3d(part, from, at, math.min(t / 0.3, 1), 0.1 + 0.9 * Spells.fadeOut(t), (if place == 1 then 0.75 else 0.4) * (1 - 0.6 * t))
			end
		end)
		Pace.delay(0.1, Effects.burst, "SpellSpark", at, glow, 0.8)
	end
end

-- Every time an ultimate that lingers strikes.
function Ultimates.again(companion, ability, spots)
	AGAIN[ability.Look](companion, spots, ability)
end

-- Orrin: the arena becomes a clock under a dome of light. Twelve pillars of numbers hold it up. The hands race round, and
-- when they meet, the sum is done. It stands until the last hour has struck, and with every hour the numbers change.
local HOURS = 12
local APEX = 40 -- how high the dome is in the middle
function LOOKS.Equation(show)
	local ability = show.ability
	local lasts = show.impact + ability.Waves * ability.Gap + 0.5
	local gold = Spells.GOLD
	local count = HOURS * 14
	local shell = Spells.takeMany(2, "UltimateDome", show.glow)
	if not shell then
		return
	end
	local out = RADIUS * 0.84
	local floor = CFrame.new(show.center + Vector3.new(0, 0.15, 0))
	local function closing(now) -- 1 while it stands, 0 once it is gone
		return math.clamp((lasts - now) / 0.45, 0, 1)
	end
	shell[1].Shape, shell[2].Shape = Enum.PartType.Ball, Enum.PartType.Cylinder
	-- A ball that is mostly under the ground leaves a wide, low dome above it.
	local ball = (RADIUS ^ 2 + APEX ^ 2) / (2 * APEX)
	Spells.play(0, lasts, shell, function(t)
		local now = t * lasts
		local up = eased(math.clamp(now / 1.2, 0, 1)) * closing(now)
		local beat = math.max(1 - (now - show.impact) % ability.Gap * 3, 0) * (if now > show.impact then 1 else 0)
		Spells.place(shell[1], CFrame.new(show.center + Vector3.new(0, (APEX - ball) * up, 0)), 1 - (0.13 + 0.09 * beat) * up, Vector3.one * math.max(2 * ball * up, 0.05))
		Spells.place(shell[2], floor * CFrame.Angles(0, 0, math.pi / 2), 1 - (0.2 + 0.2 * beat) * up, Vector3.new(0.1, 2 * RADIUS * up, 2 * RADIUS * up))
	end)
	local pillars = Spells.takeMany(count, "UltimateNumber", show.light)
	if pillars then
		Spells.play(0.2, lasts - 0.2, pillars, function(t)
			local now = 0.2 + t * (lasts - 0.2)
			-- They spin fast until the big strike, and change once an hour after it.
			local step = if now < show.impact then math.floor(now * 14) else 100 + math.floor((now - show.impact) / ability.Gap)
			for hour = 1, HOURS do
				local angle = hour / HOURS * 2 * math.pi + now * 0.05
				local rise = eased(math.clamp((now - 0.2 - hour * 0.06) / 0.5, 0, 1)) * closing(now)
				for level = 0, 1 do
					local first = (hour - 1) * 14 + level * 7
					local float = 0.5 * math.sin(now * 2 + hour + level)
					local at = show.center + Vector3.new(math.sin(angle) * out, (5.2 + level * 9.6) * rise + float, math.cos(angle) * out)
					Spells.digit(pillars, first, at, 8 * math.max(rise, 0.05), Spells.piDigit(hour * 2 + level + step * 3), if rise < 0.05 then 1 else 0.05, if level == 0 then Spells.PALE_GOLD else gold)
				end
			end
		end)
	end
	-- The clock on the ground: a mark for every hour and two hands.
	local clock = Spells.takeMany(HOURS + 4, "UltimateClock", show.light)
	if clock then
		Spells.play(0.1, lasts - 0.1, clock, function(t)
			local now = 0.1 + t * (lasts - 0.1)
			local shown = math.clamp(now / 0.5, 0, 1) * closing(now)
			for hour = 1, HOURS do
				local long = if hour % 3 == 0 then 7 else 4
				Spells.place(clock[hour], floor * CFrame.Angles(0, hour / HOURS * 2 * math.pi, 0) * CFrame.new(0, 0.1, -RADIUS * 0.72), 1 - 0.8 * shown, Vector3.new(if hour % 3 == 0 then 1.6 else 0.8, 0.12, long * shown + 0.05))
			end
			-- Both hands race towards twelve. After that the long one jumps on by an hour at every strike.
			local along = math.min((now - 0.1) / (show.impact - 0.1), 1)
			local hours = math.max(now - show.impact, 0) / ability.Gap
			local jump = math.floor(hours) + math.min(hours % 1 / 0.15, 1) - (if now > show.impact then 1 else 0)
			local minute = (1 - along) ^ 2 * 10 * math.pi - (if now > show.impact then jump else 0) / HOURS * 2 * math.pi
			local hourly = (1 - along) ^ 2 * 2 * math.pi
			for index, hand in { { minute, RADIUS * 0.62, 1.1 }, { hourly, RADIUS * 0.4, 1.8 } } do
				local line, tip = clock[HOURS + index * 2 - 1], clock[HOURS + index * 2]
				local frame = floor * CFrame.Angles(0, hand[1], 0) * CFrame.new(0, 0.3 + index * 0.1, 0)
				line.Color, tip.Color = gold, gold
				Spells.place(line, frame * CFrame.new(0, 0, -hand[2] * 0.45), 1 - 0.95 * shown, Vector3.new(hand[3], 0.25, hand[2] * 1.1 * shown + 0.05))
				Spells.place(tip, frame * CFrame.new(0, 0, -hand[2] * 0.86) * CFrame.Angles(0, math.pi / 4, 0), 1 - 0.95 * shown, Vector3.new(hand[3] * 2.4, 0.25, hand[3] * 2.4))
			end
		end)
	end
	ring(show, show.center, RADIUS, show.impact, 0.7, 9)
	burstAll(show)
	-- He floats in the middle for as long as it stands, with a whole library turning around him.
	local begins = 0.4
	local function height(now)
		return 10 * eased(math.clamp(now / 0.9, 0, 1)) * math.clamp((lasts - now) / 0.4, 0, 1) + 0.6 * math.sin(now * 1.7) * closing(now)
	end
	local library = Rig.new(ability.Model, ability.Scale, workspace)
	if library then
		local fade, last = fader(library), 0
		Spells.play(0, lasts, {}, function(t)
			local now = t * lasts
			fade(1 - math.clamp((now - begins) / 0.4, 0, 1) * closing(now))
			library:step(now - last, CFrame.new(show.center + Vector3.new(0, height(now), 0)))
			last = now
		end, function()
			library:destroy()
		end)
	end
	-- Everyone on his side is faster until the end.
	Pace.delay(show.impact, show.cheer)
	return function(now)
		if now > lasts then
			return nil
		end
		return {
			at = show.feet:Lerp(show.center, eased(math.min(now / begins, 1))) + Vector3.new(0, height(now), 0), look = show.center - show.away * 60,
			play = if now < show.impact then "Attack" else "Idle", swing = if now < show.impact then now % 1 else nil,
		}
	end
end
function AGAIN.Equation(companion, spots)
	for index = 1, math.min(#spots, 8) do
		Effects.burst("SpellStar", spots[index].at, if index % 2 == 0 then Spells.GOLD else companion.Glow, 1.2)
	end
end

-- Tamsin: the whole arena freezes over. Mountains of ice grow out from the middle, hold everything still and then break, all
-- in the same moment.
function LOOKS.Glacier(show)
	local ability, list = show.ability, {}
	local ground = CFrame.new(show.center)
	for ringNumber, shape in { { 5, 5, 26, 4.4 }, { 9, 19, 17, 3.8 }, { 13, 36, 21, 4.4 }, { 14, 52, 13, 4 } } do
		local count, out, tall, thick = table.unpack(shape)
		for index = 1, count do
			local angle = (index + ringNumber * 0.37) / count * 2 * math.pi
			table.insert(list, { foot = ground * CFrame.Angles(0, angle, 0) * CFrame.new(0, -0.5, out + index % 3 * 1.6) * CFrame.Angles(0.1 + index % 2 * 0.16, 0, 0), tall = tall * (0.7 + index * 7 % 5 * 0.11), thick = thick * (0.8 + index % 3 * 0.15), wait = 0.1 + out * 0.011 + index % 4 * 0.03 })
		end
	end
	for index, spot in show.spots do
		if index <= 12 then
			table.insert(list, { foot = CFrame.new(spot.at.X, show.center.Y, spot.at.Z) * CFrame.Angles(0, index * 2, 0) * CFrame.new(0, 0, spot.width / 2 + 0.8) * CFrame.Angles(-0.12, 0, 0), tall = spot.width + 6, thick = 2.2, wait = ability.CutFrom - 0.1 })
		end
	end
	Spells.ice(list, show.impact, "UltimateIce")
	local floor = Spells.takeMany(1, "UltimateIce", show.light)
	if floor then
		floor[1].Shape, floor[1].Material = Enum.PartType.Cylinder, Enum.Material.Glass
		Spells.play(0, show.length, floor, function(t)
			local wide = 2 * RADIUS * eased(math.min(t * show.length / 0.8, 1))
			Spells.place(floor[1], ground * CFrame.new(0, 0.12, 0) * CFrame.Angles(0, 0, math.pi / 2), 0.4 + 0.6 * math.clamp((t * show.length - show.impact) / (show.length - show.impact), 0, 1), Vector3.new(0.16, wide, wide))
		end)
	end
	ring(show, show.center, RADIUS, 0, 0.8, 5)
	for index = 0, 2 do
		ring(show, show.center, RADIUS, show.impact + index * 0.1, 0.55, 8 - index * 2)
	end
	burstAll(show)
end

-- Yukihana: she rises over the arena in front of a wheel of frost as big as a house, while everything goes quiet and snow
-- begins to fall. She cuts six times. Then the wheel breaks, and flowers of ice open under everyone.
function LOOKS.Whiteout(show)
	local ability, away = show.ability, show.away
	local stand = show.center + away * 24
	local rises, breaks = 0.55, show.impact
	local face = CFrame.lookAt(stand + away * 5 + Vector3.new(0, 25, 0), show.center + Vector3.new(0, 25, 0) - away * 60)
	local deep = show.glow:Lerp(Color3.fromRGB(40, 90, 200), 0.55)
	-- The wheel: a ring, and nine points of ice that stand on it.
	local around, points = 24, 9
	local wheel = Spells.takeMany(around + points * 2, "UltimateWheel", show.glow)
	if wheel then
		for index, part in wheel do
			part.Color = if index <= around then (if index % 2 == 0 then show.glow else deep) elseif index % 2 == 0 then show.light else show.glow
		end
		Spells.play(0.25, show.length - 0.25, wheel, function(t)
			local now = 0.25 + t * (show.length - 0.25)
			local open = eased(math.clamp((now - 0.25) / 0.7, 0, 1))
			local broken = math.clamp((now - breaks) / 0.7, 0, 1)
			local radius = 15 * open + 40 * eased(broken) + 0.5
			local turned = face * CFrame.Angles(0, 0, now * 0.7 + broken)
			for index = 1, around do
				Spells.place(wheel[index], turned * CFrame.Angles(0, 0, index / around * 2 * math.pi) * CFrame.new(0, radius, 0), 0.1 + 0.9 * broken, Vector3.new(radius * 0.25, 1.3 * (1 - 0.6 * broken), 1))
			end
			for index = 1, points do
				local spoke = turned * CFrame.Angles(0, 0, index / points * 2 * math.pi)
				local long = (if index % 3 == 0 then 13 else 8) * open + 0.1
				Spells.point(wheel[around + index * 2 - 1], wheel[around + index * 2], spoke * CFrame.new(0, radius - 1, 0), 4.6 * open + 0.1, long, 0.9, 0.08 + 0.92 * broken)
			end
		end)
	end
	-- Snow over the whole arena. It hangs in the air until the wheel breaks, and then is blown away.
	local flakes = 60
	local snow = Spells.takeMany(flakes, "UltimateSnow", show.light)
	if snow then
		Spells.play(0.1, show.length - 0.1, snow, function(t)
			local now = 0.1 + t * (show.length - 0.1)
			local blown = math.clamp((now - breaks) / (show.length - breaks), 0, 1)
			for index, part in snow do
				local angle = index * 2.4 + blown * 1.6
				local out = RADIUS * (index * 0.618 % 1) ^ 0.5 * (1 + 0.5 * eased(blown))
				local high = 2 + 26 * (1 - (now * 0.16 + index * 0.37) % 1)
				Spells.place(part, CFrame.new(show.center + Vector3.new(math.cos(angle) * out, high, math.sin(angle) * out)) * CFrame.Angles(now * 1.5 + index, index, now),
					0.1 + 0.9 * math.max(1 - math.min(now * 2, 1), blown), Vector3.new(1.5, 0.16, 0.9))
			end
		end)
	end
	for cut = 1, ability.Cuts do
		greatCut(show.center, show.glow, show.light, cut, cut * 1.05, math.rad(({ 12, -16, 24, -10, 18, -26 })[(cut - 1) % 6 + 1]), ability.CutFrom + (cut - 1) * ability.CutGap - 0.12, 0.42)
	end
	for index, spot in show.spots do
		if index <= 9 then
			Spells.flower(Vector3.new(spot.at.X, show.center.Y + 0.1, spot.at.Z), spot.width * 0.7 + 4, 6, breaks - 0.05 + index * 0.02, show.length - breaks - 0.4, "UltimateBloom")
		end
	end
	Spells.flower(show.center + Vector3.new(0, 0.1, 0), 26, 12, breaks - 0.08, show.length - breaks - 0.3, "UltimateBloom")
	Pace.delay(0.1, Spells.streak, show.companion, show.feet + Vector3.new(0, 2, 0), stand + Vector3.new(0, 14, 0))
	for index = 0, 1 do
		ring(show, show.center, RADIUS, breaks + index * 0.16, 0.6, 7 - index * 3)
	end
	burstAll(show)
	return function(now)
		if now < 0.1 then
			return { at = show.feet, look = show.center }
		elseif now >= show.length - 0.35 then
			return nil
		end
		local at = stand + Vector3.new(0, 14 + 4 * eased(math.min(now / rises, 1)) + 0.4 * math.sin(now * 2.4), 0)
		local swing
		if now >= ability.CutFrom - 0.12 and now < breaks - 0.35 then
			swing = (now - ability.CutFrom + 0.12) / (ability.CutGap * 2) % 1
		elseif now >= breaks - 0.35 then
			swing = math.min((now - breaks + 0.35) / 0.9, 0.4)
		end
		return { at = at, look = show.center - away * 60, play = if swing then "Attack" else "Idle", swing = swing }
	end
end

-- Liora: a snowflake as wide as the arena turns on the ground, and a blizzard howls over it until it melts.
function LOOKS.Snowflake(show)
	local ability = show.ability
	local lasts = show.impact + ability.Waves * ability.Gap + 0.5
	local ground = CFrame.new(show.center + Vector3.new(0, 0.25, 0))
	local function closing(now)
		return math.clamp((lasts - now) / 0.5, 0, 1)
	end
	-- Every arm is a long bar with four pairs of branches, and rings of six bars join them.
	local bars = {} -- { arm, from the middle, sideways, turn, length, width }
	for arm = 0, 5 do
		table.insert(bars, { arm, 27, 0, 0, 54, 2.8 })
		for pair, out in { 14, 26, 37, 47 } do
			local long = ({ 10, 15, 12, 7 })[pair]
			for _, side in { 1, -1 } do
				table.insert(bars, { arm, out + long * 0.35, side * long * 0.35, side * -math.pi / 4, long, 2 })
			end
		end
		table.insert(bars, { arm + 0.5, 7, 0, math.pi / 2, 8.4, 2 })
	end
	local flake = Spells.takeMany(#bars, "UltimateSnowflake", show.glow)
	if flake then
		Spells.play(0, lasts, flake, function(t)
			local now = t * lasts
			local beat = if now > show.impact then math.max(1 - (now - show.impact) % ability.Gap * 3, 0) else 0
			for index, part in flake do
				local arm, out, side, turn, long, wide = table.unpack(bars[index])
				-- It grows outwards from the middle.
				local grown = math.clamp((now * RADIUS / show.impact - out * 0.8) / 12, 0, 1) * closing(now)
				part.Color = show.glow:Lerp(show.light, 0.3 + 0.7 * beat)
				Spells.place(part, ground * CFrame.Angles(0, arm / 6 * 2 * math.pi + now * 0.12, 0) * CFrame.new(side, 0, -out) * CFrame.Angles(0, turn, 0),
					1 - (0.65 + 0.3 * beat) * grown, Vector3.new(wide * grown + 0.05, 0.18, long * grown + 0.05))
			end
		end)
	end
	-- A sheet of ice under it.
	local sheet = Spells.takeMany(1, "UltimateSnow", show.light)
	if sheet then
		sheet[1].Shape = Enum.PartType.Cylinder
		Spells.play(0, lasts, sheet, function(t)
			local now = t * lasts
			local wide = 2 * RADIUS * eased(math.min(now / show.impact, 1))
			Spells.place(sheet[1], ground * CFrame.new(0, -0.15, 0) * CFrame.Angles(0, 0, math.pi / 2), 1 - 0.42 * closing(now), Vector3.new(0.1, wide, wide))
		end)
	end
	-- The storm: streaks of snow on the wind and slow flakes between them.
	local count = 90
	local snow = Spells.takeMany(count, "UltimateSnow", show.light)
	if snow then
		Spells.play(show.impact * 0.4, lasts - show.impact * 0.4, snow, function(t)
			local now = t * (lasts - show.impact * 0.4)
			local thick = math.clamp(now / 0.6, 0, 1) * math.clamp((1 - t) * 8, 0, 1)
			for index, part in snow do
				local streak = index % 3 ~= 0
				local speed = if streak then 1.5 + index % 5 * 0.16 else 0.6
				local angle = index * 2.4 + now * speed
				local out = 8 + (index * 0.618 % 1) * 48
				local high = 1 + ((index * 0.37 - now * (if streak then 0.55 else 0.25)) % 1) * 20
				local at = ground * CFrame.Angles(0, -angle, 0) * CFrame.new(0, high, -out)
				Spells.place(part, if streak then at * CFrame.Angles(0, 0, 0.12) else at * CFrame.Angles(now * 2 + index, now, 0.7), 1 - (if streak then 0.6 else 0.95) * thick, if streak then Vector3.new(6 + index % 4, 0.24, 0.24) else Vector3.one * 0.8)
			end
		end)
	end
	ring(show, show.center, RADIUS, show.impact, 0.7, 6)
	burstAll(show)
end
function AGAIN.Snowflake(companion, spots)
	for index = 1, math.min(#spots, 7) do
		Effects.burst("SpellStar", spots[index].at, companion.Glow, 1)
	end
end

-- Asahi: she rises into the sky with the sun behind her, and throws small suns down as fast as she can.
local thrower -- { at = where she floats, ground } of the last one
function LOOKS.Suns(show)
	local ability = show.ability
	local lasts = show.length - 0.2
	local stand = show.center + show.away * 6
	local hot, white = Color3.fromRGB(255, 120, 34), Color3.fromRGB(255, 240, 196)
	local function height(now)
		return 19 * eased(math.clamp(now / 0.8, 0, 1)) * math.clamp((show.length - now) / 0.35, 0, 1) + 0.6 * math.sin(now * 3)
	end
	thrower = { at = stand + Vector3.new(0, 22, 0), ground = show.center.Y }
	local rays = 16
	local sun = Spells.takeMany(3 + rays, "UltimateSun", show.glow)
	if sun then
		sun[1].Shape, sun[2].Shape, sun[3].Shape = Enum.PartType.Ball, Enum.PartType.Ball, Enum.PartType.Ball
		sun[1].Color, sun[3].Color = white, hot
		Spells.play(0, lasts, sun, function(t)
			local now = t * lasts
			local up = eased(math.clamp(now / show.impact, 0, 1)) * math.clamp((lasts - now) / 0.35, 0, 1)
			local beat = if now > show.impact then math.max(1 - (now - show.impact) % ability.SunGap * 5, 0) else 0
			-- It hangs behind her as the camera sees it.
			local middle = CFrame.lookAt(stand + show.away * 11 + Vector3.new(0, 30 * up - 4, 0), stand + Vector3.new(0, 20, 0))
			Spells.place(sun[1], middle, 0.02, Vector3.one * (12 * up + 0.05))
			Spells.place(sun[2], middle, 0.45, Vector3.one * (14.5 * up + beat + 0.05))
			Spells.place(sun[3], middle, 0.78, Vector3.one * (18.5 * up + 2 * beat + 0.05))
			for index = 1, rays do
				local long = (if index % 2 == 0 then 11 else 6.5) * up * (1 + 0.15 * math.sin(now * 6 + index))
				sun[3 + index].Color = if index % 2 == 0 then show.glow else white
				Spells.place(sun[3 + index], middle * CFrame.Angles(0, 0, index / rays * 2 * math.pi + now * 0.5) * CFrame.new(0, 10.5 * up + long / 2, 0), if up < 0.05 then 1 else 0.12, Vector3.new(1.3, long + 0.05, 0.5))
			end
		end)
	end
	for index = 0, 2 do
		ring(show, show.center, RADIUS, show.impact + index * 0.12, 0.6, 7 - index * 2)
	end
	burstAll(show)
	return function(now)
		if now > show.length then
			return nil
		end
		local at = show.feet:Lerp(stand, eased(math.min(now / 0.5, 1))) + Vector3.new(0, height(now), 0)
		thrower.at = at + Vector3.new(0, 3, 0)
		-- The suns come at her call: she only holds her sword out level in front of her, in both hands.
		return { at = at, look = show.center - show.away * 60, play = "Ultimate" }
	end
end
-- One small sun: it flies down and bursts into a ball of fire as wide as what it hits.
function AGAIN.Suns(companion, spots, ability)
	local parts = thrower and Spells.takeMany(4, "UltimateSun", companion.Glow or WHITE)
	if not parts then
		return
	end
	local from, spot = thrower.at, spots[1]
	local to = Vector3.new(spot.at.X, thrower.ground + 1, spot.at.Z)
	local flight, blast = 0.3, 0.35
	for index = 1, 3 do
		parts[index].Shape = Enum.PartType.Ball
	end
	parts[1].Color, parts[3].Color = Color3.fromRGB(255, 244, 206), Color3.fromRGB(255, 120, 34)
	Spells.play(0, flight + blast, parts, function(t)
		local now = t * (flight + blast)
		if now < flight then
			local along = now / flight
			local at = CFrame.lookAt(from:Lerp(to, along), to + Vector3.new(0, 0, 0.001))
			Spells.place(parts[1], at, 0, Vector3.one * 2.4)
			Spells.place(parts[2], at, 0.4, Vector3.one * 3.4)
			Spells.place(parts[3], at, 0.72, Vector3.one * 4.6)
			Spells.place(parts[4], at * CFrame.new(0, 0, 5), 0.35, Vector3.new(1.6, 1.6, 8))
		else
			local along = (now - flight) / blast
			local wide = 2 * ability.SunRadius * eased(along)
			Spells.place(parts[1], CFrame.new(to), 0.1 + 0.9 * along, Vector3.one * (wide * 0.4 + 2))
			Spells.place(parts[2], CFrame.new(to), 0.45 + 0.55 * along, Vector3.one * (wide * 0.7 + 2))
			Spells.place(parts[3], CFrame.new(to), 0.75 + 0.25 * along, Vector3.one * (wide + 2))
			parts[4].Transparency = 1
		end
	end)
	Pace.delay(flight, Effects.burst, "SpellFire", spot.at, nil, 1.2)
end

-- Rose: a rose as wide as the arena opens on the ground and its petals whirl around. As long as it blooms, she darts across
-- it again and again, with a great cut every time.
local bloom -- { center, cuts } of the last one
function LOOKS.Roses(show)
	local ability = show.ability
	local opens = 0.35
	local lasts = show.impact + ability.Waves * ability.Gap + 0.8
	local deep = show.glow:Lerp(Color3.fromRGB(150, 10, 40), 0.6)
	bloom = { center = show.center, cuts = 0 }
	local LAYERS = { { 5, 9, 0.9 }, { 8, 20, 0.55 }, { 11, 33, 0.3 } } -- petals, how far out, how steep
	local parts = Spells.takeMany(24, "UltimateRose", show.glow)
	if parts then
		Spells.play(opens, lasts - opens, parts, function(t)
			local now = t * (lasts - opens)
			local shut = math.clamp((lasts - opens - now) / 0.5, 0, 1)
			local index = 0
			for layer, petals in LAYERS do
				local open = eased(math.clamp((now - (3 - layer) * 0.12) / 0.55, 0, 1))
				for petal = 1, petals[1] do
					index += 1
					local angle = petal / petals[1] * 2 * math.pi + layer * 0.5 + now * (if layer % 2 == 0 then 0.25 else -0.25)
					local out, wide = petals[2] * open, petals[2] * 2 * math.pi / petals[1] * 0.86 * open + 0.05
					parts[index].Color = if layer == 1 then show.light elseif petal % 2 == 0 then show.glow else deep
					Spells.place(parts[index], CFrame.new(show.center + Vector3.new(0, 0.5 + petals[3] * 2, 0)) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -out) * CFrame.Angles(petals[3], 0, 0),
						1 - (0.72 - layer * 0.14) * shut * open, Vector3.new(wide, 0.35, 4 + petals[2] * 0.3))
				end
			end
		end)
	end
	local whirl = Spells.takeMany(44, "UltimatePetal", show.glow)
	if whirl then
		Spells.play(opens, lasts - opens, whirl, function(t)
			local now = t * (lasts - opens)
			local shown = math.min(now / 0.6, 1) * math.clamp((lasts - opens - now) / 0.5, 0, 1)
			for index, part in whirl do
				local out = 7 + (index * 0.618 % 1) * 47
				local high = 1.5 + ((index * 0.37 + now * 0.16) % 1) * 17
				part.Color = if index % 4 == 0 then show.light elseif index % 4 == 1 then deep else show.glow
				Spells.place(part, CFrame.new(show.center + Vector3.new(0, high, 0)) * CFrame.Angles(0, index * 2.4 + now * (1.9 - out * 0.016), 0) * CFrame.new(0, 0, -out) * CFrame.Angles(now * 3 + index, 0.5, now * 2), 1 - 0.9 * shown, Vector3.new(1.5, 0.14, 1.1))
			end
		end)
	end
	greatCut(show.center, show.glow, show.light, 0, 0.4, 0.2, show.impact - 0.25, 0.5)
	ring(show, show.center, RADIUS, show.impact, 0.6, 4)
	burstAll(show)
	local side = show.away:Cross(Vector3.yAxis)
	local from, to = show.center - side * 40, show.center + side * 34
	Pace.delay(opens, Spells.streak, show.companion, show.feet + Vector3.new(0, 2, 0), from + Vector3.new(0, 2, 0))
	return function(now)
		if now < opens then
			return { at = show.feet, look = show.center }
		elseif now < show.impact - 0.2 then
			return { at = from, look = to, tilt = math.rad(-12) }
		elseif now < show.length then
			local along = eased(math.clamp((now - show.impact + 0.2) / 0.35, 0, 1))
			return { at = from:Lerp(to, along), look = to + side * 20, play = "Attack", swing = math.min(0.1 + along * 0.4, 0.5) }
		end
		return nil
	end
end
function AGAIN.Roses(companion, spots)
	if not bloom then
		return
	end
	bloom.cuts += 1
	local glow, number = companion.Glow or WHITE, bloom.cuts
	local turn = number * 2.4
	greatCut(bloom.center, glow, glow:Lerp(WHITE, 0.6), number, turn, math.rad((number % 3 - 1) * 16), 0, 0.5)
	local across = CFrame.Angles(0, turn, 0):VectorToWorldSpace(Vector3.new(0, 0, 46))
	Spells.streak(companion, bloom.center + across + Vector3.new(0, 3, 0), bloom.center - across + Vector3.new(0, 3, 0))
	for index = 1, math.min(#spots, 7) do
		Effects.burst("SpellSpark", spots[index].at, glow, 1.1)
	end
end

-- Captain Marlowe: cannons rise out of the ground all around the arena and fire at everything in it, as fast as they can.
local CANNONS = 10
local CANNON = { -- the size and place of each block, seen from the side it fires to (-Z)
	{ Vector3.new(3.4, 3.4, 11.4), Vector3.new(0, 0, -2.4), "Iron" },
	{ Vector3.new(4.6, 4.6, 1.5), Vector3.new(0, 0, -6.8), "Gold" },
	{ Vector3.new(4.3, 4.3, 1.1), Vector3.new(0, 0, 1.7), "Gold" },
	{ Vector3.new(3.6, 2.2, 7.2), Vector3.new(0, -2.8, 0.8), "Wood" },
	{ Vector3.new(1.1, 4.2, 4.2), Vector3.new(2.6, -3.3, 0), "Wood" },
	{ Vector3.new(1.1, 4.2, 4.2), Vector3.new(-2.6, -3.3, 0), "Wood" },
}
local PAINT = { Iron = Color3.fromRGB(56, 60, 72), Gold = Color3.fromRGB(222, 172, 74), Wood = Color3.fromRGB(110, 66, 40) }
local battery -- a list of { at = where it stands, aim, fired = when it last did } from the last one, and next = whose turn it is
local function fire(cannon, to, glow)
	local parts = Spells.takeMany(5, "UltimateBall", glow)
	cannon.aim, cannon.fired = to, os.clock()
	if not parts then
		return
	end
	local line = CFrame.lookAt(cannon.at + Vector3.new(0, 5.4, 0), to)
	local from = (line * CFrame.new(0, 0, -8)).Position
	local flight, blast = 0.16, 0.26
	parts[1].Shape, parts[3].Shape, parts[4].Shape = Enum.PartType.Ball, Enum.PartType.Ball, Enum.PartType.Ball
	parts[1].Color, parts[3].Color, parts[4].Color, parts[5].Color = Color3.fromRGB(44, 40, 48), Color3.fromRGB(255, 240, 190), Color3.fromRGB(255, 134, 40), glow
	Spells.play(0, flight + blast, parts, function(t)
		local now = t * (flight + blast)
		local flash = math.max(1 - now / 0.12, 0)
		Spells.place(parts[5], line * CFrame.new(0, 0, -9.5) * CFrame.Angles(0, 0, 0.78), 1 - 0.95 * flash, Vector3.new(4.8, 4.8, 4) * (1.3 - 0.5 * flash))
		if now < flight then
			local here = from:Lerp(to, now / flight)
			Spells.place(parts[1], CFrame.new(here), 0, Vector3.one * 2)
			Spells.place(parts[2], CFrame.lookAt(from:Lerp(here, 0.6), to), 0.45, Vector3.new(0.8, 0.8, (here - from).Magnitude * 0.8 + 0.1))
			parts[3].Transparency, parts[4].Transparency = 1, 1
		else
			local along = (now - flight) / blast
			parts[1].Transparency, parts[2].Transparency = 1, 1
			Spells.place(parts[3], CFrame.new(to), 0.05 + 0.95 * along, Vector3.one * (2 + 5 * eased(along)))
			Spells.place(parts[4], CFrame.new(to), 0.4 + 0.6 * along, Vector3.one * (2.5 + 8 * eased(along)))
		end
	end)
end
function LOOKS.Cannons(show)
	local ability = show.ability
	local lasts = show.impact + ability.Waves * ability.Gap + 0.8
	battery = { next = 0 }
	local parts = Spells.takeMany(CANNONS * #CANNON, "UltimateCannon", PAINT.Iron)
	for index = 1, CANNONS do
		local angle = (index - 0.5) / CANNONS * 2 * math.pi
		battery[index] = { at = show.center + Vector3.new(math.cos(angle) * RADIUS * 0.74, 0, math.sin(angle) * RADIUS * 0.74), aim = show.center + Vector3.new(0, 2, 0), fired = 0 }
		Pace.delay(0.15 + index * 0.05, Effects.burst, "SpellSpark", battery[index].at + Vector3.new(0, 1, 0), show.glow, 1.5)
	end
	if parts then
		local mine = battery
		for index, part in parts do
			local piece = CANNON[(index - 1) % #CANNON + 1]
			part.Material, part.Color = if piece[3] == "Wood" then Enum.Material.SmoothPlastic else Enum.Material.Metal, PAINT[piece[3]]
			if piece[3] ~= "Wood" then
				part.Shape = Enum.PartType.Cylinder
			end
		end
		Spells.play(0, lasts, parts, function(t)
			local now, clock = t * lasts, os.clock()
			for number = 1, CANNONS do
				local cannon = mine[number]
				local up = eased(math.clamp((now - 0.1 - number * 0.05) / 0.35, 0, 1)) * math.clamp((lasts - now) / 0.4, 0, 1)
				local kick = math.max(1 - (clock - cannon.fired) / 0.22, 0)
				-- The barrel follows its target up and down, the carriage only turns.
				local level = CFrame.lookAt(cannon.at, Vector3.new(cannon.aim.X, cannon.at.Y, cannon.aim.Z)) * CFrame.new(0, 5.4 - 11 * (1 - up), 2.2 * kick)
				for index, piece in CANNON do
					local size = piece[1]
					local part = parts[(number - 1) * #CANNON + index]
					local frame = level * CFrame.new(piece[2])
					if piece[3] ~= "Wood" then
						-- A cylinder lies along its X axis.
						frame, size = frame * CFrame.Angles(0, math.pi / 2, 0), Vector3.new(size.Z, size.X, size.Y)
					end
					Spells.place(part, frame, if up < 0.03 then 1 else 0, size)
				end
			end
		end)
	end
	-- Together at first, each at another enemy.
	Pace.delay(show.impact - 0.16, function()
		for index = 1, CANNONS do
			local spot = show.spots[(index - 1) % math.max(#show.spots, 1) + 1]
			fire(battery[index] or { at = show.center }, if spot then spot.at else show.center, show.glow)
		end
	end)
	ring(show, show.center, RADIUS, show.impact, 0.6, 3)
	burstAll(show)
	return function(now)
		if now < show.length then
			-- She gives the order.
			local order = math.clamp((now - 0.5) / (show.impact - 0.5), 0, 1)
			return { at = show.feet, look = show.center + show.away * 40, play = if now > 0.5 and now < show.impact + 0.3 then "Attack" else "Idle", swing = if now > 0.5 and now < show.impact + 0.3 then order * 0.5 else nil }
		end
		return nil
	end
end
-- Three more cannons fire, each at somebody else.
function AGAIN.Cannons(companion, spots)
	for _ = 1, if battery then math.min(#spots, 3) else 0 do
		battery.next += 1
		-- Not the neighbour, but one across the arena.
		fire(battery[battery.next * 3 % CANNONS + 1], spots[battery.next % #spots + 1].at, companion.Glow or WHITE)
	end
end

-- Vesna: on the back of the great dragon, she flies across the whole arena, and a wave of fire rolls along under them. It
-- leaves scorched earth that glows from below.
function LOOKS.Flyby(show)
	local ability = show.ability
	local across = show.away:Cross(Vector3.yAxis) -- from left to right on screen
	local face = CFrame.lookAt(Vector3.zero, across)
	local enters, seconds = -115, show.length + 0.5
	local lasts = show.impact + ability.Waves * ability.Gap + 0.6
	local course = show.center + show.away * 10 -- a little further from the camera, so all of her is in view
	-- Where the dragon is along the way, and the fire a little behind her.
	local function along(now)
		return enters - enters * 2 * now / seconds
	end
	local function height(now)
		return 15 + 8 * (along(now) / enters) ^ 2
	end
	local dragon = Rig.new(ability.Model, ability.Scale, workspace)
	if dragon then
		dragon:play("Ultimate")
		local fade, maw = fader(dragon), dragon.model:FindFirstChild("Maw", true)
		Spells.play(0, seconds, {}, function(t)
			local now = t * seconds
			fade(math.clamp(math.max(1 - now / 0.25, (now - seconds + 0.3) / 0.3), 0, 1))
			dragon:step(1 / 30, CFrame.new(course + across * along(now) + Vector3.new(0, height(now), 0)) * face)
		end, function()
			dragon:destroy()
			dragon = nil
		end)
		Spells.breath(function()
			return dragon and maw.Position
		end, function()
			return dragon and Vector3.new(maw.Position.X, show.center.Y, maw.Position.Z) + across * 8
		end, 0.4, seconds - 0.7, 13, 40)
	end
	-- The wave: a wall of fire from one side of the arena to the other.
	local columns = 26
	local wall = Spells.takeMany(columns * 2, "UltimateFire", show.glow)
	local function front(now)
		return along(now) + 16
	end
	if wall then
		local hot, deep = Color3.fromRGB(255, 222, 120), Color3.fromRGB(214, 62, 22)
		Spells.play(0, seconds, wall, function(t)
			local now = t * seconds
			local x = front(now)
			for index = 1, columns do
				local z = ((index - 0.5) / columns * 2 - 1) * RADIUS
				local bend = x - 0.004 * z * z
				local inside = bend * bend + z * z < RADIUS * RADIUS
				local tall = 8 + 3 * math.sin(index * 1.7 + now * 13) + 2 * math.sin(index * 0.6 - now * 9)
				local base = CFrame.new(show.center) * face * CFrame.new(z, 0, -bend)
				wall[index].Color, wall[columns + index].Color = if index % 3 == 0 then deep else show.glow, hot
				Spells.place(wall[index], base * CFrame.new(0, tall / 2, 0) * CFrame.Angles(-0.3, index, 0), if inside then 0.2 else 1, Vector3.new(4.4, tall, 3.2))
				Spells.place(wall[columns + index], base * CFrame.new(0, tall * 0.3, -1.4) * CFrame.Angles(-0.35, index * 0.7, 0), if inside then 0.12 else 1, Vector3.new(2.6, tall * 0.6, 2.2))
			end
		end)
	end
	local places = {}
	for index = 1, 44 do
		local angle, out = index * 2.4, RADIUS * 0.92 * math.sqrt((index - 0.5) / 44)
		local at = Vector3.new(math.cos(angle) * out, 0, math.sin(angle) * out)
		-- It lights when the wave gets there.
		table.insert(places, { at = show.center + at, wait = (at:Dot(across) - 16 - enters) / (-enters * 2) * seconds, size = 19 + index % 5 * 2 })
	end
	Spells.scorch(places, lasts)
	burstAll(show, function(spot)
		return math.max(((spot.at - show.center):Dot(across) - 16 - enters) / (-enters * 2) * seconds, 0)
	end)
	return function(now)
		if now < 0.2 then
			return { at = show.feet, look = show.center }
		elseif now < show.length then
			-- She rides between the wings.
			return { at = course + across * (along(now) + 0.4 * ability.Scale) + Vector3.new(0, height(now) + 2.45 * ability.Scale, 0), look = show.center + across * 400, play = "Idle" }
		end
		return nil
	end
end
function AGAIN.Flyby(companion, spots)
	for index = 1, math.min(#spots, 6) do
		Effects.burst("SpellFire", spots[index].at, nil, 1)
	end
end

-- Sunniva: two ranks of golden soldiers, each three times as tall as she is, charge across the arena with their lances down.
-- She rides out in front of them.
function LOOKS.Host(show)
	local across = CFrame.lookAt(Vector3.zero, show.away):VectorToWorldSpace(Vector3.new(1, 0, 0)) -- from left to right on screen
	local seconds = show.length - 0.1
	local start = 0.45
	-- How far along the way they are, so that the first rank is in the middle at the moment of the damage.
	local function along(now)
		return (now - show.impact) / (show.impact - start) * (RADIUS + 4)
	end
	local count = 9
	for rank = 0, 1 do
		local parts = Spells.takeMany(count * Spells.SOLDIER, "UltimateSoldier", show.glow)
		if not parts then
			break
		end
		Spells.play(0.15 + rank * 0.1, seconds - 0.25, parts, function(t)
			local now = 0.15 + rank * 0.1 + t * (seconds - 0.25)
			for number = 1, count do
				local side = (number - (count + 1) / 2) * 11.5 + rank * 5.5
				local edge = math.sqrt(math.max(1 - (side / RADIUS) ^ 2, 0)) * RADIUS
				-- They wait at the edge, run through, and turn to dust at the other one.
				local far = math.max(along(now), -RADIUS) - rank * 15 - math.abs(side) * 0.12
				local shown = math.clamp(math.min((t * seconds) / 0.3, (edge + 6 - far) / 8), 0, 1) * (if math.abs(far) > edge + 14 then 0 else 1)
				local bounce = if now > start then math.abs(math.sin(now * 13 + number)) * 1.2 else 0
				local foot = show.center + across * far + show.away * side + Vector3.new(0, bounce, 0)
				Spells.soldier(parts, (number - 1) * Spells.SOLDIER, CFrame.lookAt(foot, foot + across), 2.9, if shown <= 0 then 1 else 1 - 0.72 * shown, math.clamp((now - start) / 0.3, 0, 1), show.glow, show.light)
			end
		end)
	end
	-- What the charge leaves: sand thrown up in a line behind it.
	local dust = Spells.takeMany(20, "UltimateDust", Color3.fromRGB(226, 176, 92))
	if dust then
		Spells.play(start, seconds - start, dust, function(t)
			local now = start + t * (seconds - start)
			for index, part in dust do
				local far = along(now) - 8 - (index * 0.618 % 1) * 26
				local side = (index / 20 - 0.5) * 2 * 48
				local hidden = if math.abs(far) > RADIUS then 1 else 0.45 + (index * 0.618 % 1) * 0.45
				Spells.place(part, CFrame.new(show.center + across * far + show.away * side + Vector3.new(0, 1.5 + math.sin(now * 8 + index), 0)) * CFrame.Angles(now * 3 + index, now * 2, 0), hidden, Vector3.one * (2 + index % 3))
			end
		end)
	end
	ring(show, show.center, RADIUS, show.impact, 0.6, 5)
	burstAll(show, function(spot)
		return math.clamp(show.impact + (spot.at - show.center):Dot(across) / (RADIUS + 4) * (show.impact - start), 0.1, show.length)
	end)
	return function(now)
		if now > show.length - 0.15 then
			return nil
		end
		local far = math.min(math.max(along(now), -RADIUS) + 13, RADIUS + 10)
		local at = show.center + across * far
		if now < start then
			at = show.feet:Lerp(at, eased(now / start))
		end
		return { at = at + Vector3.new(0, 1.5, 0), look = at + across * 10, play = if now < start then "Idle" else "Walk" }
	end
end

-- Sidonie: thin purple strings shoot straight across the arena, one after another and from every side, each cutting into the
-- ground where it lands. They hang there, taut, until she closes her hand. Then they burst, a few at a time and very fast.
function LOOKS.Strings(show)
	local thread, light = Spells.THREAD, Spells.THREAD_LIGHT
	local ability, count = show.ability, 54
	local lasts = show.impact + ability.Waves * ability.Gap + 0.3
	local lines = {}
	for index = 1, count do
		-- Every third one goes through an enemy, the others cross somewhere in the arena.
		local spot = if index % 3 == 0 and #show.spots > 0 then show.spots[(index // 3 - 1) % #show.spots + 1] else nil
		local angle, out = random:NextNumber() * 2 * math.pi, RADIUS * 0.75 * math.sqrt(random:NextNumber())
		local through = if spot then spot.at - show.center else Vector3.new(math.cos(angle) * out, 0, math.sin(angle) * out)
		through *= Vector3.new(1, 0, 1)
		local turn = index * 2.4 + random:NextNumber() * 0.6 -- so neighbours never run the same way
		local along = Vector3.new(math.cos(turn), 0, math.sin(turn))
		-- From where the line enters the arena to where it leaves it.
		local middle = through:Dot(along)
		local half = math.sqrt(math.max(middle ^ 2 - through:Dot(through) + RADIUS ^ 2, 1))
		-- One end is in the ground, the other up to a few studs above the enemies.
		local high = if index % 4 == 0 then 1 + random:NextNumber() * 3 else 5 + random:NextNumber() * 17
		lines[index] = {
			from = show.center + through + along * (-middle - half) + Vector3.new(0, high, 0),
			to = show.center + through + along * (half - middle) + Vector3.new(0, 0.2, 0),
			out = 0.08 + (index - 1) / count * (show.impact - 0.45),
			bursts = show.impact + (index * 7 % count) / count * ability.Waves * ability.Gap,
		}
	end
	local strings = Spells.takeMany(count, "UltimateString", thread)
	local scars = Spells.takeMany(count, "UltimateScar", thread)
	if not strings or not scars then
		return
	end
	Spells.play(0, lasts, strings, function(t)
		local now = t * lasts
		local pull = math.clamp((now - show.impact + 0.3) / 0.25, 0, 1) -- they light up just before the first one bursts
		for index, line in lines do
			local shown = math.clamp((now - line.out) / 0.09, 0, 1)
			local gone = (now - line.bursts) / 0.16
			local fresh = math.clamp(1 - (now - line.out) / 0.25, 0, 1)
			strings[index].Color = if gone > 0 or fresh > 0.4 then light else thread:Lerp(light, pull * 0.5)
			if gone >= 1 then
				strings[index].Transparency = 1
			elseif gone > 0 then
				Spells.string3d(strings[index], line.from, line.to, 1, gone, 0.6 * (1 - gone))
			else
				Spells.string3d(strings[index], line.from, line.to, shown, 0.05, 0.07 + 0.13 * fresh + 0.03 * pull)
			end
		end
	end)
	-- Under every string, the cut it leaves in the ground.
	Spells.play(0, lasts, scars, function(t)
		local now = t * lasts
		for index, line in lines do
			local shown = math.clamp((now - line.out - 0.04) / 0.12, 0, 1)
			local gone = math.clamp((now - line.bursts) / 0.3, 0, 1)
			local flat = Vector3.new(line.from.X, line.to.Y, line.from.Z)
			scars[index].Color = if gone > 0 then light else thread
			Spells.string3d(scars[index], flat, line.to, shown, if gone >= 1 then 1 else 0.45 + 0.55 * gone, 0.1 + 0.4 * gone)
		end
	end)
	-- Bursts along the strings, wherever one goes off.
	for index, line in lines do
		if index % 2 == 0 then
			local at = line.from:Lerp(line.to, 0.25 + random:NextNumber() * 0.5)
			Pace.delay(line.bursts, Effects.burst, "SpellSpark", at, thread, 1.3)
		end
	end
	burstAll(show)
	ring({ center = show.center, glow = thread, light = light }, show.center, RADIUS, show.impact - 0.05, 0.6, 4)
	ring({ center = show.center, glow = thread, light = light }, show.center, RADIUS, lasts - 0.3, 0.6, 6)
	return function(now)
		if now < lasts then
			-- One slow swing of the hands while she spins the web, then she closes them.
			return { at = show.feet, look = show.center, play = "Attack", swing = if now < show.impact then 0.45 * now / show.impact else math.min(0.45 + (now - show.impact) * 2, 0.7) }
		end
		return nil
	end
end

-- Each time some strings burst, thin cuts cross on a few of the enemies.
local turn = 0
function AGAIN.Strings(_, spots)
	local camera = workspace.CurrentCamera
	if camera and (camera.CFrame.Position - spots[1].at).Magnitude > GameConfig.Vfx.ViewDistance then
		return
	end
	for index = 1, math.min(#spots, 5) do
		turn += 1
		local spot = spots[turn % #spots + 1]
		local parts = Spells.takeMany(2, "UltimateSlit", Spells.THREAD)
		if not parts then
			break
		end
		parts[2].Color = Spells.THREAD_LIGHT
		local reach = spot.width * 0.8 + 3
		local frame = CFrame.new(spot.at) * CFrame.Angles(0, turn * 2.4, 0) * CFrame.Angles((turn % 5 - 2) * 0.35, 0, 0)
		Spells.play(0, 0.2, parts, function(t)
			for place, part in parts do
				local line = frame * CFrame.Angles(0, (place - 1) * 1.3, 0)
				Spells.string3d(part, (line * CFrame.new(0, 0, reach)).Position, (line * CFrame.new(0, 0, -reach)).Position, math.min(t / 0.35, 1), Spells.fadeOut(t), 0.22 * (1 - t) + 0.04)
			end
		end)
		if index <= 3 then
			Effects.burst("SpellSpark", spot.at, Spells.THREAD, 0.9)
		end
	end
end

-- feet is where the companion stands and own whether it belongs to this player. Returns nil, or a function that moves the
-- companion: given the seconds since the start, { at = its feet, look, play, swing, tilt }, or nil when it may go home.
function Ultimates.play(companion, center, spots, feet, own, cheer)
	local camera = workspace.CurrentCamera
	if camera and (camera.CFrame.Position - center).Magnitude > GameConfig.Vfx.ViewDistance + RADIUS then
		return nil
	end
	local ability = Formulas.abilities(companion.Id)[3]
	local glow = companion.Glow or WHITE
	-- Away from the camera, over the ground.
	local away = if camera then (center - camera.CFrame.Position) * Vector3.new(1, 0, 1) else Vector3.xAxis
	return LOOKS[ability.Look]({
		companion = companion, feet = feet, own = own, away = if away.Magnitude > 1 then away.Unit else Vector3.xAxis,
		center = center, spots = spots, cheer = cheer, glow = glow, light = glow:Lerp(WHITE, 0.6),
		length = ability.Length, impact = ability.Impact, ability = ability, burst = ability.Burst, tinted = if ability.Burst == "SpellFire" then nil else glow,
	})
end

return Ultimates
