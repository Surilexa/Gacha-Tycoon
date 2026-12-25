-- Draws every player's companions and magnet pet. These are visuals only: the server decides who attacks what, and
-- each attack it announces is played here from start to finish, even when the enemy dies halfway through.
-- Melee companions leap at the mob; ranged ones shoot from beside their player (Class in GameConfig).
-- Companions with a Model are animated characters. One without a Model is a coloured ball.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Formulas = require(Shared.Formulas)
local Coins = require(script.Parent.Coins)
local Effects = require(script.Parent.Effects)
local Pace = require(script.Parent.Pace)
local Rig = require(script.Parent.Rig)
local Spells = require(script.Parent.Spells)
local Ultimates = require(script.Parent.Ultimates)

-- Where the team walks: to the sides of the player and a little behind.
local FORMATION = {
	Vector3.new(-3.5, 0, 4),
	Vector3.new(3.5, 0, 4),
	Vector3.new(-6, 0, 7),
	Vector3.new(6, 0, 7),
}

-- Where ranged companions stand while shooting: level with the player, seen from the player towards the mob.
local FIRING_LINE = {
	Vector3.new(-4.5, 0, -1),
	Vector3.new(4.5, 0, -1),
	Vector3.new(-8, 0, 1.5),
	Vector3.new(8, 0, 1.5),
}
-- Where melee companions land around the mob, in degrees away from the player's side of it.
local LANDING = { -35, 35, -105, 105 }
local FULL = Color3.fromRGB(255, 226, 120) -- a full gauge flickers in this colour
local LINGER = 0.7 -- seconds a companion waits where it fought before walking back
local SHOW_DISTANCE = 260 -- other players' companions further away than this are not drawn

local Followers = {}
local teams = {}
local folder
local attackers = {} -- [enemy] = { at = where someone attacked it from, when }

local function makeBody(name, color, size, shape)
	local body = Instance.new("Part")
	body.Name = name
	body.Shape = shape
	body.Size = Vector3.one * size
	body.Color = color
	body.Material = Enum.Material.SmoothPlastic
	body.Anchored = true
	body.CanCollide = false
	body.CanQuery = false
	body.CanTouch = false
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(120, 18)
	gui.StudsOffset = Vector3.new(0, size / 2 + 1, 0)
	gui.MaxDistance = 60
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 13
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.4
	label.Text = name
	label.Parent = gui
	gui.Parent = body
	body.Parent = folder
	return body
end

-- Leaves a short trail behind a weapon's edge. Only shown during a leap or a swing.
local function addTrail(rig)
	local edge = rig.model:FindFirstChild("Edge")
	if not edge then
		return nil
	end
	local trail = Instance.new("Trail")
	for _, side in { 1, -1 } do
		local point = Instance.new("Attachment")
		point.CFrame = CFrame.new(0, side * math.max(edge.Size.Y, 0.5) / 2, 0)
		point.Parent = edge
		if side == 1 then
			trail.Attachment0 = point
		else
			trail.Attachment1 = point
		end
	end
	trail.Color = ColorSequence.new(edge.Color)
	trail.Transparency = NumberSequence.new(0.45, 1)
	trail.LightEmission = 0.6
	trail.Lifetime = 0.16
	trail.Enabled = false
	trail.Parent = edge
	return trail
end

-- The spirit or animal that belongs to a companion (Summon in GameConfig).
local function makeSummon(companion, body)
	local settings = companion.Summon
	local rig = settings and Rig.new(settings.Model, settings.Scale, folder)
	return if rig then { rig = rig, settings = settings, at = body.Position, speed = 0 } else nil
end

-- Everything needed to move one companion. Without a model the ball itself is what players see.
local function makeMember(id, companion, body)
	local member = { id = id, companion = companion, body = body, last = body.Position, speed = 0, level = 1 }
	member.rig = Rig.new(companion.Model, companion.Scale, folder)
	if member.rig then
		-- The hidden ball still carries the name and the aura.
		body.Transparency = 1
		body.BillboardGui.StudsOffset = Vector3.new(0, member.rig.top - 1.5, 0)
		member.trail = if companion.Class == "Melee" then addTrail(member.rig) else nil
	end
	member.summon = makeSummon(companion, body)
	local trait, attribute = Formulas.gauge(id)
	if trait then
		-- How full its rage, souls or rhythm is, over its head.
		local gui = Instance.new("BillboardGui")
		gui.Name = "Gauge"
		gui.Size = UDim2.fromOffset(64, 7)
		gui.StudsOffset = body.BillboardGui.StudsOffset + Vector3.new(0, 0.8, 0)
		gui.MaxDistance = 90
		member.gauge, member.gaugeColor, member.attribute = Instance.new("Frame"), GameConfig.Keywords[trait.Keyword].Color, attribute
		member.gauge.BackgroundColor3 = member.gaugeColor
		member.gauge.BorderSizePixel = 0
		member.gauge.Size = UDim2.fromScale(0, 1)
		local back = Instance.new("Frame")
		back.BackgroundColor3 = Color3.fromRGB(30, 12, 16)
		back.BorderSizePixel = 0
		back.Size = UDim2.fromScale(1, 1)
		for _, part in { back, member.gauge } do
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(1, 0)
			corner.Parent = part
		end
		member.gauge.Parent = back
		back.Parent = gui
		gui.Parent = body
	end
	return member
end

local function clear(team)
	for _, member in team.members do
		member.body:Destroy()
		if member.rig then
			member.rig:destroy()
		end
		if member.summon then
			member.summon.run = nil -- and with it, its breath
			member.summon.rig:destroy()
		end
	end
	team.members = {}
	for _, pet in team.pets or {} do
		pet.rig:destroy()
	end
	team.pets, team.vac, team.fetcher = {}, nil, nil -- fetcher is the pet that runs for the money, if one of them can
end

-- Where the pets from the shop walk: two on each side of the player.
local PET_PLACES = { Vector3.new(3.2, 0, 0.6), Vector3.new(-3.2, 0, 0.6), Vector3.new(6, 0, 2), Vector3.new(-6, 0, 2) }

-- Rebuilds a team only when what the player has equipped changes.
local function addPet(team, pet, place, fetches)
	local rig = Rig.new(pet.Model, pet.Scale, folder)
	if rig then
		local entry = { wraps = pet.Wrap, rig = rig, place = place, lift = pet.Lift or 0, at = nil, facing = CFrame.identity, speed = 0 }
		table.insert(team.pets, entry)
		team.fetcher = if fetches then entry else team.fetcher
	end
end

local function refresh(player)
	local team = teams[player]
	if not team then
		team = { members = {} }
		teams[player] = team
	end
	local equipped = player:GetAttribute("Equipped") or ""
	local vac, pets = Formulas.vac(player:GetAttribute("Magnet") or 0), player:GetAttribute("Pets") or ""
	local evolved = player:GetAttribute("Evolved") or ""
	local key = equipped .. "|" .. (if vac then vac.Name else "") .. "|" .. pets .. "|" .. evolved
	local steps = string.split(evolved, ",")
	if team.key ~= key then
		team.key = key
		clear(team)
		for index, id in string.split(equipped, ",") do
			local companion = Formulas.getCompanion(id)
			if companion then
				local rarity = Formulas.rarity(id, { evolved = tonumber(steps[index]) or 0 })
				local color = GameConfig.Rarities[rarity].Color
				local body = makeBody(companion.Name, color, 2, Enum.PartType.Ball)
				if rarity == "Legendary" then
					Effects.aura("LegendaryAura", body)
				elseif rarity == "Ultimate" then
					Effects.aura("LegendaryAura", body, companion.Glow)
					Effects.aura("UltimateAura", body, companion.Glow)
					local light = Instance.new("PointLight")
					light.Color = companion.Glow
					light.Range = 16
					light.Brightness = 1.6
					light.Parent = body
				end
				table.insert(team.members, makeMember(id, companion, body))
			end
		end
		team.levels = nil
		if vac then
			team.vac = vac
			if vac.Kind ~= "Pet" then -- it has its own place, behind the player
				addPet(team, vac, Vector3.new(0, 0, 4), true)
			end
		end
		for index, id in string.split(pets, ",") do
			local pet = Formulas.getShopItem(id)
			if pet then
				addPet(team, pet, PET_PLACES[index], pet == vac)
			end
		end
	end
	local levels = player:GetAttribute("Levels") or ""
	if team.levels ~= levels then
		team.levels = levels
		local list = string.split(levels, ",")
		for index, member in team.members do
			member.level = tonumber(list[index]) or 1
		end
	end
	return team
end

local function glide(body, goal, lookAt, alpha)
	if (body.Position - goal).Magnitude > 80 then
		alpha = 1 -- the player travelled, so catch up at once
	end
	local position = body.Position:Lerp(goal, alpha)
	local level = Vector3.new(lookAt.X, position.Y, lookAt.Z)
	if (level - position).Magnitude > 0.1 then
		body.CFrame = CFrame.lookAt(position, level)
	else
		body.CFrame = CFrame.new(position)
	end
end

local function flat(vector)
	return Vector3.new(vector.X, 0, vector.Z)
end

-- Shots leave from the part named "Muzzle".
local function muzzle(member)
	local part = member.rig and member.rig.model:FindFirstChild("Muzzle")
	return if part then part.Position else member.body.Position
end

-- One strike of an attack, with what it does to the enemies around once the companion has learned to spread it.
local function strike(member, action, from, turn)
	local mobs = workspace:FindFirstChild("Mobs")
	local ability = Formulas.ability(member.companion.Id, 1, member.level)
	-- Some fighters strike several times a swing. The damage spreads once.
	local reached
	if ability and mobs and turn == 1 then
		local others = {}
		for _, other in mobs:GetChildren() do
			if other ~= action.mob and not other:GetAttribute("Boss") then
				table.insert(others, { at = other.Position })
			end
		end
		reached = Formulas.reached(ability, action.at, others)
	end
	member.away = Spells.perform(member.companion, member.body, from, action, turn, reached)
	-- A thrown weapon goes to the others by itself.
	if reached and not member.away then
		Spells.spread(member.companion, ability, action.at, action.ground, reached)
	end
end

-- The enemies near a place, for the shots of a storm.
local function enemiesNear(at, radius)
	local list, mobs = {}, workspace:FindFirstChild("Mobs")
	for _, mob in mobs and mobs:GetChildren() or {} do
		if not mob:GetAttribute("Boss") and flat(mob.Position - at).Magnitude <= radius then
			table.insert(list, mob.Position)
		end
	end
	return list
end

-- Puts a companion beside an enemy at once. The server says where, at the moment each strike lands.
local function blink(member, ability, spot)
	local flicker = member.flicker or { number = 0 }
	member.flicker = flicker
	flicker.time, flicker.gap = 0, ability.Gap or ability.Tick
	flicker.number += 1
	-- A new side of the enemy each time.
	local angle = flicker.number * 2.4
	local away = spot.width / 2 + (if ability.Look == "Cuts" then 2 else 7)
	local to = Vector3.new(spot.at.X + math.cos(angle) * away, member.body.Position.Y, spot.at.Z + math.sin(angle) * away)
	Spells.streak(member.companion, member.body.Position, to)
	member.body.CFrame = CFrame.lookAt(to, Vector3.new(spot.at.X, to.Y, spot.at.Z))
	member.last = to -- or it would seem to have run there
	Spells.flick(member.companion, ability, to, spot, spot.at.Y - spot.width / 2, flicker.number)
end

-- Whether a companion is still blinking. It goes home when no strike has come for a moment.
local function blinking(member, delta)
	local flicker = member.flicker
	flicker.time += delta * Pace.share()
	if flicker.time > flicker.gap + 0.3 then
		member.flicker, member.action = nil, nil
		return false
	end
	return true
end

-- Moves one companion through its attack. Returns the height of its leap, or nil on the ground.
local function fight(member, action, index, root, delta, alpha)
	local body, companion = member.body, member.companion
	action.time += delta * Pace.share()
	if action.still then
		return nil
	end
	if action.mob and action.mob.Parent then
		action.at = action.mob.Position
	else
		action.mob = nil -- it is gone, so finish on the spot where it stood
	end
	if companion.Class == "Ranged" then
		local towards = flat(action.at - root.Position)
		local facing = if towards.Magnitude > 0.5 then CFrame.lookAt(root.Position, root.Position + towards) else root.CFrame
		glide(body, (facing * CFrame.new(FIRING_LINE[index] or FIRING_LINE[1])).Position, action.at, alpha)
		return nil
	end
	-- A bigger fighter needs more room for the swing.
	local spot = action.at + Vector3.new(math.cos(action.angle), 0, math.sin(action.angle)) * (action.width / 2 + 0.6 + 1.6 * companion.Scale)
	if action.time >= action.travel then
		glide(body, spot, action.at, alpha)
		return nil
	end
	local along = action.time / action.travel
	glide(body, action.from:Lerp(spot, along), action.at, 1)
	return 4 * action.height * along * (1 - along)
end

-- How far through the swing an attack is, from 0 to 1. Below 0 the companion is still on its way.
local function progress(action)
	return (action.time - action.travel) / (action.length - action.travel)
end

-- Picks the animation, puts the character's feet at the given height and lands the strikes.
local function animate(member, feet, leaping, delta)
	local position = member.body.Position
	local moved = flat(position - member.last).Magnitude / math.max(delta, 1e-3)
	member.last = position
	member.speed += (moved - member.speed) * (1 - math.exp(-10 * delta))
	local action, rig = member.action, member.rig
	local now = action and progress(action)
	if member.away then
		member.away = if member.away > delta then member.away - delta else nil
	end
	if rig then
		rig:hold(not member.away)
	end
	local frame = CFrame.new(position.X, feet, position.Z) * member.body.CFrame.Rotation
	local pose = action and action.pose
	if rig and pose then
		-- An ultimate that moves its hero around says how they stand, too.
		member.last = position
		rig:play(pose.play or "Idle")
		rig:step(delta, frame * CFrame.Angles(pose.tilt or 0, 0, 0), pose.swing)
		if member.trail then
			member.trail.Enabled = pose.play == "Attack"
		end
		return
	end
	if rig and member.flicker then
		-- The moment of the swing, a different one for each strike.
		rig:play("Attack")
		rig:step(delta, frame, math.min(member.flicker.time / member.flicker.gap, 1) * 0.4 + (if member.flicker.number % 2 == 0 then 0.46 else 0))
		if member.trail then
			member.trail.Enabled = true
		end
		return
	end
	if rig then
		if leaping then
			rig:play("Leap")
			rig:step(delta, frame)
		elseif now and now < 1 then
			rig:play("Attack")
			rig:step(delta, frame, now)
		else
			rig:play(if member.speed > 2.5 then "Walk" else "Idle")
			rig:step(delta, frame)
		end
		if member.trail then
			member.trail.Enabled = leaping or (now ~= nil and now < 1)
		end
	end
	if not action or now < 0 then
		return
	end
	local summon = member.summon
	if member.companion.Class == "Ranged" then
		-- An animal strikes when it gets there. Everyone else shoots at once.
		local hunts, flies = summon and summon.settings.Hunts, summon and summon.settings.Flies
		if not action.fired and now >= (if hunts then GameConfig.RangedImpact elseif flies then 0.14 else 0) then
			action.fired = true
			local maw = flies and summon.rig.model:FindFirstChild("Maw", true)
			strike(member, action, if hunts then summon.at + Vector3.new(0, 3, 0) elseif maw then maw.Position else muzzle(member), 1)
		end
	else
		local moments = GameConfig.Strikes[member.companion.Vfx]
		while moments and moments[action.strikes + 1] and now >= moments[action.strikes + 1] do
			action.strikes += 1
			strike(member, action, Vector3.new(position.X, feet + (if rig then rig.top else 4) * 0.45, position.Z), action.strikes)
		end
	end
end

-- A spirit floats behind its companion and strikes when they do. During their ultimate it is out in the arena instead,
-- so the small one is hidden.
local function hover(member, feet, delta)
	local summon, action = member.summon, member.action
	local now = action and progress(action)
	local rig, body = summon.rig, member.body
	if action and action.still then
		rig:step(delta, CFrame.new(0, -500, 0))
		return
	end
	local goal = (CFrame.new(body.Position.X, feet, body.Position.Z) * body.CFrame.Rotation * CFrame.new(summon.settings.Place)).Position
	summon.at = if (goal - summon.at).Magnitude > 60 then goal else summon.at:Lerp(goal, 1 - math.exp(-9 * delta))
	local frame = CFrame.new(summon.at) * body.CFrame.Rotation
	if now and now >= 0 and now < 1 then
		rig:play("Attack")
		rig:step(delta, frame, now)
	else
		rig:play("Idle")
		rig:step(delta, frame)
	end
end

-- A place on the way over an arena for a dragon: it comes from where it is, crosses over the enemy and flies on.
local function flightOver(summon, target, ground, seconds)
	local from = summon.at
	local line = flat(target - from)
	line = if line.Magnitude > 1 then line.Unit else Vector3.new(0, 0, -1)
	local over, on = target + Vector3.new(0, 9, 0), target + line * 34 + Vector3.new(0, 15, 0)
	return function(time)
		local t = math.clamp(time / seconds, 0, 1)
		-- Through the middle point exactly halfway.
		local middle = over * 2 - from:Lerp(on, 0.5)
		return from:Lerp(middle, t):Lerp(middle:Lerp(on, t), t)
	end
end

-- Starts what a dragon does for one of its owner's abilities: it breathes on them from close by, or flies over them all.
local function dragonCast(member, ability, spots)
	local summon = member.summon
	local maw = summon.rig.model:FindFirstChild("Maw", true)
	local target, ground = spots[1].at, spots[1].at.Y - spots[1].width / 2
	local seconds = ability.Waves * ability.Gap + 0.7
	local run = { time = 0, seconds = seconds, target = target }
	summon.run = run
	local function mouth()
		return if summon.run == run then maw.Position else nil
	end
	if ability.Look == "Strafe" then
		run.path = flightOver(summon, Vector3.new(target.X, ground, target.Z), ground, seconds)
		local places = {}
		for index = 1, 20 do
			local when = seconds * (0.25 + 0.7 * index / 20)
			local at = run.path(when)
			local side = (index % 3 - 1) * 2.4
			table.insert(places, { at = Vector3.new(at.X + side, ground, at.Z - side), wait = when + 0.1, size = 2.6 + index % 4 * 0.5 })
		end
		Spells.breath(mouth, function()
			local ahead = run.path(math.min(run.time + 0.25, seconds))
			return Vector3.new(ahead.X, ground, ahead.Z)
		end, seconds * 0.12, seconds * 0.9, 5, 30)
		Spells.flames(places, seconds + 1.6)
	else
		-- It hangs in the air before the target and sweeps its fire over everyone.
		local side = flat(summon.at - target)
		side = if side.Magnitude > 1 then side.Unit else Vector3.new(0, 0, 1)
		local from, stand = summon.at, Vector3.new(target.X, ground, target.Z) + side * (spots[1].width / 2 + 9) + Vector3.new(0, 5, 0)
		run.path = function(time)
			local t = math.min(time / 0.3, 1)
			return from:Lerp(stand, 1 - (1 - t) ^ 2)
		end
		run.breathes = true
		local around = CFrame.lookAt(stand, Vector3.new(target.X, stand.Y, target.Z))
		Spells.breath(mouth, function()
			local sweep = math.sin((run.time - 0.3) * 4.2) * math.rad(26)
			local at = around * CFrame.Angles(0, sweep, 0) * CFrame.new(0, 0, -(spots[1].width / 2 + 13))
			return Vector3.new(at.X, ground + 1, at.Z)
		end, 0.2, seconds - 0.1, 5.5, 36)
		local places = {}
		for index = 1, math.min(#spots, 8) do
			for lick = 1, 2 do
				local out = spots[index].width / 2
				table.insert(places, { at = Vector3.new(spots[index].at.X + (lick * 2 - 3) * out, ground, spots[index].at.Z + out * 0.6), wait = 0.4 + index * 0.05, size = 2.4 })
			end
		end
		Spells.flames(places, seconds + 1.2)
	end
end

-- A dragon hovers over its companion's shoulder, swoops at the enemy for every attack and breathes fire on it.
local function fly(member, feet, delta)
	local summon, action = member.summon, member.action
	local rig, body, run = summon.rig, member.body, summon.run
	if action and action.still then
		rig:step(delta, CFrame.new(0, -500, 0)) -- the great one is out
		summon.run = nil
		return
	end
	local before, now = summon.at, action and progress(action)
	local look, play, moment
	if run then
		run.time += delta * Pace.share()
		summon.at = run.path(run.time)
		look = if run.breathes then run.target - summon.at else run.path(run.time + 0.1) - summon.at
		if run.breathes then
			play, moment = "Attack", math.min(0.14 + run.time * 0.6, 0.5)
		else
			play = "Ultimate"
		end
		if run.time >= run.seconds then
			summon.run = nil
		end
	else
		local goal
		if action then
			-- Close to the enemy, a little to one side, so nobody's view is blocked.
			local side = flat(body.Position - action.at)
			side = if side.Magnitude > 1 then side.Unit else Vector3.new(0, 0, 1)
			local across = Vector3.new(-side.Z, 0, side.X)
			goal = Vector3.new(action.at.X, action.ground + 5, action.at.Z) + side * (action.width / 2 + 6) + across * 3
			look = action.at - summon.at
		else
			goal = (CFrame.new(body.Position.X, feet, body.Position.Z) * body.CFrame.Rotation * CFrame.new(summon.settings.Place)).Position
		end
		summon.at = if (goal - summon.at).Magnitude > 70 then goal else summon.at:Lerp(goal, 1 - math.exp(-6 * delta))
		if now and now >= 0 and now < 1 then
			play, moment = "Attack", now
		end
	end
	local moved = flat(summon.at - before)
	summon.speed += (moved.Magnitude / math.max(delta, 1e-3) - summon.speed) * (1 - math.exp(-8 * delta))
	play = play or (if summon.speed > 7 then "Walk" else "Idle")
	local ahead = if look then flat(look) elseif summon.speed > 7 and moved.Magnitude > 1e-3 then moved else flat(body.CFrame.LookVector)
	if ahead.Magnitude > 1e-3 then
		summon.facing = (summon.facing or CFrame.identity):Lerp(CFrame.lookAt(Vector3.zero, ahead), 1 - math.exp(-9 * delta))
	end
	rig:play(play)
	rig:step(delta, CFrame.new(summon.at) * (summon.facing or CFrame.identity), moment, if moment then "Walk" else nil)
end

-- An animal walks beside its companion. For each attack it runs to the enemy, pounces, and stays there while they fight it.
local function hunt(member, index, feet, delta)
	local summon, action = member.summon, member.action
	local rig, body, place = summon.rig, member.body, summon.settings.Place
	if action and not action.still then
		if summon.action ~= action then
			if not summon.action or summon.action.mobId ~= action.mobId then
				local side = flat(summon.at - action.at)
				summon.angle = math.atan2(side.Z, side.X)
			end
			summon.action, summon.from = action, summon.at
		end
		local now = progress(action)
		local spot = action.at + Vector3.new(math.cos(summon.angle), 0, math.sin(summon.angle)) * (action.width / 2 + 1.4 * summon.settings.Scale)
		spot = Vector3.new(spot.X, action.ground, spot.Z)
		local along = math.clamp(now / GameConfig.RangedImpact, 0, 1)
		local far = (summon.from - spot).Magnitude
		summon.at = summon.from:Lerp(spot, along) + Vector3.new(0, if far > 6 then math.min(far * 0.2, 7) * 4 * along * (1 - along) else 0, 0)
		local towards = flat(action.at - summon.at)
		if towards.Magnitude > 0.5 then
			summon.facing = CFrame.lookAt(Vector3.zero, towards)
		end
		local frame = CFrame.new(summon.at) * (summon.facing or CFrame.identity)
		if now >= 1 then
			rig:play("Idle")
			rig:step(delta, frame)
		elseif far > 6 and along < 0.5 then
			rig:play("Leap")
			rig:step(delta, frame)
		else
			rig:play("Attack")
			rig:step(delta, frame, now)
		end
		return
	end
	summon.action = nil
	-- On the outer side of the team, so it does not walk through anyone.
	local side = if (FORMATION[index] or FORMATION[1]).X < 0 then 1 else -1
	local goal = (CFrame.new(body.Position.X, feet, body.Position.Z) * body.CFrame.Rotation * CFrame.new(place.X * side, place.Y, place.Z)).Position
	local away = flat(goal - summon.at)
	local before = summon.at
	if away.Magnitude > 80 then
		summon.at = goal
	else
		-- It runs back, and slows down as it arrives.
		local step = math.min(away.Magnitude * (1 - math.exp(-6 * delta)), 46 * delta)
		local flatAt = if away.Magnitude > 0.05 then summon.at + away.Unit * step else summon.at
		summon.at = Vector3.new(flatAt.X, feet, flatAt.Z)
	end
	summon.speed += (flat(summon.at - before).Magnitude / math.max(delta, 1e-3) - summon.speed) * (1 - math.exp(-10 * delta))
	local running = summon.speed > 3
	local facing = if running and away.Magnitude > 1 then CFrame.lookAt(Vector3.zero, away) else body.CFrame.Rotation
	summon.facing = (summon.facing or facing):Lerp(facing, 1 - math.exp(-8 * delta))
	rig:play(if running then "Walk" else "Idle")
	rig:step(delta, CFrame.new(summon.at) * summon.facing)
end

-- A pet from the shop trots or flies along at the player's side and looks where they look.
-- coin is the piece of money it runs for, if any.
local function stroll(pet, root, ground, delta, coin)
	local ahead = flat(root.CFrame.LookVector)
	ahead = if ahead.Magnitude > 0.05 then ahead.Unit else Vector3.new(0, 0, -1)
	local side = coin or (root.CFrame * CFrame.new(pet.place)).Position
	local goal = Vector3.new(side.X, ground + pet.lift, side.Z)
	local before = pet.at or goal
	pet.at = if (goal - before).Magnitude > 40 then goal else before:Lerp(goal, 1 - math.exp(-5 * delta))
	local moved = flat(pet.at - before)
	pet.speed += (moved.Magnitude / math.max(delta, 1e-3) - pet.speed) * (1 - math.exp(-8 * delta))
	local running = pet.speed > 2
	local facing = CFrame.lookAt(Vector3.zero, if running and moved.Magnitude > 1e-3 then moved else ahead)
	pet.facing = pet.facing:Lerp(facing, 1 - math.exp(-7 * delta))
	pet.rig:play(if running then "Walk" else "Idle")
	local bob = if pet.lift > 0 then 0.25 * math.sin(os.clock() * 2.2) else 0
	pet.rig:step(delta, CFrame.new(pet.at + Vector3.new(0, bob, 0)) * pet.facing)
end

-- A pet that lies around its owner's neck. It is made for shoulders 4 studs up and a torso 2 studs wide, and fits itself to
-- whatever body the player has.
local function drape(pet, player, root, delta)
	local character = player.Character
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if not torso then
		return
	end
	local fit = math.clamp(torso.Size.X / 2, 0.5, 3)
	if math.abs(fit - pet.rig.scale) > 0.02 then
		pet.rig:resize(fit)
	end
	local moved = flat(root.Position - (pet.at or root.Position)).Magnitude
	pet.at = root.Position
	pet.speed += (moved / math.max(delta, 1e-3) - pet.speed) * (1 - math.exp(-8 * delta))
	pet.rig:play(if pet.speed > 2 then "Walk" else "Idle")
	-- Out of sight for its owner in first person, where it would fill the screen.
	local camera = workspace.CurrentCamera
	local inside = player == Players.LocalPlayer and camera and (camera.CFrame.Position - torso.Position).Magnitude < 2.5 * fit
	pet.rig:step(delta, torso.CFrame * CFrame.new(0, torso.Size.Y / 2 - 4 * fit - (if inside then 500 else 0), 0))
end

-- The height of the ground under a player, even while they jump.
local function groundUnder(character, root, mobs)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, folder, mobs }
	params.RespectCanCollide = true
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -40, 0), params)
	return if hit then hit.Position.Y else root.Position.Y - 3
end

local function step(delta)
	local now = os.clock()
	local alpha = 1 - math.exp(-8 * delta)
	local mobs = workspace:FindFirstChild("Mobs")
	local camera = workspace.CurrentCamera
	Spells.step(delta * Pace.share())
	for name, entry in attackers do
		if now - entry.when > 1.5 / Pace.share() then
			attackers[name] = nil
		end
	end
	for _, player in Players:GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and player ~= Players.LocalPlayer and camera and (camera.CFrame.Position - root.Position).Magnitude > SHOW_DISTANCE then
			root = nil -- in another arena
		end
		if root then
			local team = refresh(player)
			local ground = groundUnder(player.Character, root, mobs)
			for index, member in team.members do
				local body, action = member.body, member.action
				if member.gauge then
					local full = player:GetAttribute(member.attribute) or 0
					member.gauge.Size = UDim2.fromScale(full, 1)
					member.gauge.BackgroundColor3 = if full >= 1 then FULL:Lerp(member.gaugeColor, 0.5 + 0.5 * math.sin(now * 12)) else member.gaugeColor
				end
				if action and action.time > action.length + LINGER then
					member.action, action = nil, nil
				end
				local feet, height = ground, nil
				if member.flicker and blinking(member, delta) then
					action = nil
				elseif action then
					height = fight(member, action, index, root, delta, alpha)
					feet = action.ground + (height or 0)
					action.pose = action.path and action.path(action.time)
				end
				if action and action.pose then
					local at, look = action.pose.at, action.pose.look
					feet = at.Y
					body.CFrame = CFrame.lookAt(at, Vector3.new(look.X, at.Y, look.Z) + Vector3.new(0, 0, 0.001))
				elseif not member.flicker and (not action or action.path) then
					local goal = (root.CFrame * CFrame.new(FORMATION[index] or FORMATION[1])).Position
					glide(body, goal, goal + root.CFrame.LookVector * 5, alpha)
				end
				if member.summon then
					if member.summon.settings.Hunts then
						hunt(member, index, if action then action.ground else feet, delta)
					elseif member.summon.settings.Flies then
						fly(member, feet, delta)
					else
						hover(member, feet, delta)
					end
				end
				member.feet = feet
				animate(member, feet, height ~= nil, delta)
				-- The ball rides at chest height. On its own it bobs along and bounces while it fights.
				local bounce = if member.rig then 0 elseif action and not height then math.abs(math.sin(now * 6 + index)) else 0.4 * math.sin(now * 3 + index)
				body.CFrame = CFrame.new(body.Position.X, feet + 2 + bounce, body.Position.Z) * body.CFrame.Rotation
			end
			local coin
			if team.vac and player == Players.LocalPlayer then
				local heading = (root.Position - (team.place or root.Position)) / math.max(delta, 1e-3)
				team.place = root.Position
				team.heading = (team.heading or heading):Lerp(heading, alpha)
				coin = Coins.nearest(root.Position, team.vac, team.heading)
			end
			for _, pet in team.pets do
				if pet.wraps then
					drape(pet, player, root, delta)
				else
					stroll(pet, root, ground, delta, if pet == team.fetcher then coin else nil)
				end
			end
		elseif teams[player] then
			clear(teams[player])
			teams[player] = nil
		end
	end
end

-- Where collected coins fly to.
function Followers.collectorPosition()
	local player = Players.LocalPlayer
	local team = teams[player]
	if team and team.fetcher and team.fetcher.at then
		return team.fetcher.at + Vector3.new(0, 1, 0)
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root and root.Position
end

-- Where an enemy is being attacked from, so it can face that way. Nil when nobody is fighting it.
function Followers.attackerOf(name)
	local entry = attackers[name]
	return entry and entry.at
end

local function memberOf(player, id)
	local team = teams[player]
	for index, member in team and team.members or {} do
		if member.id == id then
			return member, index
		end
	end
	return nil
end

-- A companion starts an attack. travel is the time it has to reach the enemy, and length is the whole attack.
local function onAttack(player, id, mobId, at, width, travel, length)
	local member, index = memberOf(player, id)
	local mobs = workspace:FindFirstChild("Mobs")
	if not member then
		return
	end
	local before = member.action
	local from = member.body.Position
	local mob = mobs and mobs:FindFirstChild(mobId)
	local angle
	if before and before.mobId == mobId then
		angle = before.angle -- stay on the same side of it
	else
		local side = flat(from - at)
		-- Fanned out, so companions on one enemy do not stand inside each other.
		angle = math.atan2(side.Z, side.X) + math.rad(LANDING[index] or 0) * 0.6
	end
	member.action = {
		mob = mob, mobId = mobId, at = at, width = width, ground = at.Y - width / 2,
		from = from, angle = angle, height = math.clamp(flat(at - from).Magnitude * 0.28, 2, 8),
		time = 0, travel = travel, length = length, strikes = 0,
	}
	attackers[mobId] = { at = from, when = os.clock() }
end

-- The spot under a companion's feet, for as long as it is around.
local function footOf(player, member)
	return function()
		local team = teams[player]
		if not team or not table.find(team.members, member) then
			return nil
		end
		local at = member.body.Position
		return Vector3.new(at.X, member.feet or at.Y - 2, at.Z)
	end
end

-- Someone's companion used one of its big abilities: number index. spots is described at Spells.cast. wave counts how many times
-- it has struck, and reached lists the players a buff reaches, or is the companion that gets an Order.
local function onCast(player, id, spots, index, wave, reached)
	local member = memberOf(player, id)
	if not member then
		return
	end
	index = index or 2
	local companion, ability = member.companion, Formulas.abilities(id)[index]
	if ability.Kind == "Flicker" then
		blink(member, ability, spots[1])
	elseif ability.Kind == "Storm" and (wave or 1) > 1 then
		blink(member, ability, spots[1])
	elseif ability.Kind == "Storm" then
		local at = footOf(player, member)
		Spells.storm(companion, ability, at, function()
			return enemiesNear(at() or spots[1].at, ability.Radius)
		end)
	elseif ability.Kind == "Buff" then
		local feet = {}
		for _, other in reached or { player } do
			for _, hero in teams[other] and teams[other].members or {} do
				table.insert(feet, footOf(other, hero))
			end
		end
		Spells.buff(companion, feet)
	elseif ability.Kind == "Orders" then
		local chosen = memberOf(player, reached)
		if chosen then
			Spells.buff(companion, { footOf(player, chosen) })
			Effects.shout(chosen.body.Position + Vector3.new(0, if chosen.rig then chosen.rig.top - 0.5 else 4.5, 0), ability.Keyword .. "!", companion.Glow)
		end
	elseif ability.Kind == "Ultimate" and (ability.Lingers or ability.Suns) then
		Ultimates.again(companion, ability, spots)
	else
		if member.summon and member.summon.settings.Flies and ability.Every and (wave or 1) == 1 then
			dragonCast(member, ability, spots)
		end
		Spells.cast(companion, ability, muzzle(member), spots, spots[1].at.Y - spots[1].width / 2)
	end
	if (wave or 1) == 1 then
		Effects.shout(member.body.Position + Vector3.new(0, if member.rig then member.rig.top - 0.5 else 4.5, 0), ability.Name, companion.Glow)
	end
end

local function onUltimate(player, id, center, spots)
	local member = memberOf(player, id)
	if member then
		local ability = Formulas.abilities(id)[3]
		local feet = Vector3.new(member.body.Position.X, center.Y, member.body.Position.Z)
		local path = Ultimates.play(member.companion, center, spots, feet, player == Players.LocalPlayer, function()
			local places = {}
			for other, team in teams do
				for _, hero in team.members do
					table.insert(places, footOf(other, hero))
				end
			end
			Spells.buff(member.companion, places)
		end)
		member.flicker = nil
		member.action = {
			at = member.body.Position + member.body.CFrame.LookVector * 6, width = 4, ground = center.Y, from = member.body.Position, angle = 0, height = 0,
			time = 0, travel = 0, length = ability.Length, strikes = 9, fired = true, still = true, path = path,
		}
	end
end

function Followers.start(remotes)
	remotes:WaitForChild("Attack").OnClientEvent:Connect(onAttack)
	remotes:WaitForChild("Cast").OnClientEvent:Connect(onCast)
	remotes:WaitForChild("Ultimate").OnClientEvent:Connect(onUltimate)
	folder = Instance.new("Folder")
	folder.Name = "Followers"
	folder.Parent = workspace
	Spells.start()
	Players.PlayerRemoving:Connect(function(player)
		if teams[player] then
			clear(teams[player])
			teams[player] = nil
		end
	end)
	RunService.RenderStepped:Connect(step)
end

return Followers
