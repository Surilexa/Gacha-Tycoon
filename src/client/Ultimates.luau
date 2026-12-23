-- The ultimates: big effects that cross the whole arena. Each companion has its own mix of look, colour and particles
-- (Ultimates in GameConfig). They are built from the same reused blocks as every other attack, so they add nothing to
-- load. The damage lands Impact seconds in, which is when every look peaks.
local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Formulas = require(Shared.Formulas)
local Effects = require(script.Parent.Effects)
local Rig = require(script.Parent.Rig)
local Spells = require(script.Parent.Spells)

local RADIUS = 58 -- how far they reach from the middle of the arena
local WHITE = Color3.new(1, 1, 1)

local Ultimates = {}
local random = Random.new()

-- show describes one ultimate: center (the middle of the ground), glow and light (colours), burst (particles),
-- spots (a list of { at, width }, one per enemy), length and impact (seconds) and ability (from GameConfig).
local LOOKS = {}

local function eased(t)
	return 1 - (1 - t) ^ 2
end

-- Particles on every enemy at the moment the damage lands. when(spot) can give each its own moment instead.
local function burstAll(show, when)
	for index, spot in show.spots do
		if index <= 12 then
			task.delay(if when then when(spot) else show.impact, Effects.burst, show.burst, spot.at, show.tinted, 1.6)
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

-- Four crescents the size of the arena, cutting across it one after another.
function LOOKS.Blades(show)
	for cut = 0, 3 do
		local count = 15
		local parts = Spells.takeMany(count, "UltimateBlade", show.glow)
		if not parts then
			break
		end
		local direction = if cut % 2 == 0 then 1 else -1
		local tilt = math.rad(({ 14, -14, 26, -26 })[cut + 1])
		local frame = CFrame.new(show.center + Vector3.new(0, 5, 0)) * CFrame.Angles(0, cut * math.pi / 4, 0) * CFrame.Angles(0, 0, tilt)
		Spells.play(cut * 0.26, 0.62, parts, function(t)
			local forward = -RADIUS * 0.9 + 1.8 * RADIUS * t
			for index, part in parts do
				local along = (index - (count + 1) / 2) / count
				local size = math.cos(along * math.pi)
				part.Color = if size > 0.7 then show.light else show.glow
				local shown = index / count <= math.min(t / 0.3, 1)
				local bow = CFrame.Angles(0, -direction * along * math.rad(120), 0) * CFrame.new(0, 0, -34)
				Spells.place(part, frame * CFrame.new(0, 0, 34 - forward) * bow, if shown then 0.1 + 0.9 * Spells.fadeOut(t) else 1, Vector3.new(7, 0.5, 1 + 10 * size))
			end
		end)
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

-- A spirit as tall as the sky rises at the far side of the arena and acts out its Ultimate animation.
function LOOKS.Colossus(show)
	local ability = show.ability
	local camera = workspace.CurrentCamera
	local away = if camera then show.center - camera.CFrame.Position else Vector3.xAxis
	away = Vector3.new(away.X, 0, away.Z)
	away = if away.Magnitude > 1 then away.Unit else Vector3.xAxis
	local foot = show.center + away * ability.Out
	local giant = Rig.new(ability.Model, ability.Scale, workspace)
	if giant then
		giant:play("Ultimate")
		local parts, faded = {}, nil
		for _, part in giant.model:GetDescendants() do
			if part:IsA("BasePart") and part.Transparency < 1 then
				part.CastShadow = false
				parts[part] = part.Transparency -- spirits are a little see-through
			end
		end
		Spells.play(0, show.length, {}, function(t)
			local hidden = math.clamp(math.max(1 - t / 0.14, (t - 0.86) / 0.14), 0, 1)
			if hidden ~= faded then
				faded = hidden
				for part, solid in parts do
					part.Transparency = solid + (1 - solid) * hidden
				end
			end
			-- A whole second passes for each frame, so the giant takes every pose exactly on time.
			giant:step(1, CFrame.lookAt(foot, foot - away), t)
		end, function()
			giant:destroy()
		end)
	end
	STRIKES[ability.Model](show, foot, -away)
	ring(show, foot, 30, 0, 0.7, 3)
	for index = 0, 2 do
		ring(show, show.center, RADIUS, show.impact + index * 0.14, 0.6, 5 - index)
	end
	burstAll(show)
end

-- Enkaro: a blood moon rises, burning chains shoot in from all around and pull tight over the arena, and where they meet
-- everything goes up in flames.
function LOOKS.Inferno(show)
	local peak = show.impact / show.length
	local dark, ember = show.glow:Lerp(Color3.new(0, 0, 0), 0.55), Color3.fromRGB(255, 176, 70)
	local moon = Spells.takeMany(3, "UltimateMoon", show.glow)
	if moon then
		moon[2].Color, moon[3].Color = dark, show.light
		Spells.play(0, show.length, moon, function(t)
			local up = eased(math.min(t / (peak * 0.7), 1))
			local fall = math.clamp((t - peak * 0.85) / (peak * 0.15), 0, 1)
			local after = math.max(t - peak, 0) / (1 - peak)
			local at = CFrame.new(show.center + Vector3.new(0, 8 + 30 * up - 34 * fall ^ 2, 0))
			local size = 15 * up * (1 + 2.4 * after)
			Spells.place(moon[1], at * CFrame.Angles(0.5 + t, t * 2, 0.7), 0.1 + 0.9 * after, Vector3.one * size * 0.7)
			Spells.place(moon[2], at * CFrame.Angles(-t * 2, 0.6, t), 0.25 + 0.75 * after, Vector3.one * size * 0.74)
			Spells.place(moon[3], at * CFrame.Angles(t, -t * 2, 0.2), 0.7 + 0.3 * after, Vector3.one * size * 0.95)
		end)
	end
	local count, long = 8, 18
	for chain = 1, count do
		local parts = Spells.takeMany(long, "UltimateChain", show.glow)
		if not parts then
			break
		end
		local angle = chain / count * 2 * math.pi
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle)) * RADIUS
		for index, part in parts do
			part.Color = if index % 2 == 0 then show.glow else dark
		end
		local wait = 0.25 + chain * 0.06
		Spells.play(wait, show.length - wait, parts, function(t)
			local now = t * (show.length - wait) + wait
			local tight = math.clamp((now - show.impact + 0.5) / 0.5, 0, 1)
			if now > show.impact then
				for index, part in parts do
					part.Color = if index % 2 == 0 then ember else show.glow
				end
			end
			-- From the edge to the far side, over the middle.
			Spells.hang(parts, show.center + out, show.center - out * 0.15 + Vector3.new(0, 3, 0), math.min(t / 0.25, 1), -9 * (1 - tight) - 1, Spells.fadeOut(t), 2.4)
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
end

function Ultimates.play(companion, center, spots)
	local camera = workspace.CurrentCamera
	if camera and (camera.CFrame.Position - center).Magnitude > GameConfig.Vfx.ViewDistance + RADIUS then
		return
	end
	local ability = Formulas.abilities(companion.Id)[3]
	local glow = companion.Glow or WHITE
	LOOKS[ability.Look]({
		center = center, spots = spots, glow = glow, light = glow:Lerp(WHITE, 0.6),
		length = ability.Length, impact = ability.Impact, ability = ability, burst = ability.Burst, tinted = if ability.Burst == "SpellFire" then nil else glow,
	})
end

return Ultimates
