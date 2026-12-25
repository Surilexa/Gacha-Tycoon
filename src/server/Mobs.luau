-- Spawns the monsters of each arena, moves them around their spot, and tracks who damaged them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local Clock = require(script.Parent.Clock)

local Mobs = {}
local WALK_SPEED, PULL_SPEED = 5, 32 -- studs a second
local RADIUS = 65 -- of an arena, the same as in the client's Arena
local arenas = {} -- every arena that has monsters
local bossBack = {} -- [user id .. ":" .. zone] = when that player may meet the boss again
local folder
local timers = {} -- [arena] = { sign = the part that shows it, label, ends }
local nextId = 0

Mobs.onClicked = nil -- set by Main: function(player, mob)
Mobs.onKilled = nil -- set by Main: function(mob)
Mobs.onBoss = nil -- set by Main: function(mob), when a boss comes back
Mobs.bossTime = nil -- set by Main: function(player), the seconds a boss fight may last for them
Mobs.onReset = nil -- set by Main: function(mob, damage), when a fight ran out of time. damage is who had hurt it.

local function healthBar(body, title, health, boss, height)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Health"
	gui.Size = UDim2.fromOffset(if boss then 220 else 120, 36)
	gui.ClipsDescendants = false
	gui.StudsOffset = Vector3.new(0, height, 0)
	gui.MaxDistance = 90
	local label = Instance.new("TextLabel")
	label.Name = "Title"
	label.Size = UDim2.new(1, 0, 0, 18)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 14
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.4
	label.Text = title
	label.Parent = gui
	local back = Instance.new("Frame")
	back.Position = UDim2.fromOffset(0, 20)
	back.Size = UDim2.new(1, 0, 0, 14)
	back.BackgroundColor3 = Color3.fromRGB(30, 30, 36)
	back.BorderSizePixel = 0
	back.Parent = gui
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(230, 80, 80)
	fill.BorderSizePixel = 0
	fill.Parent = back
	local amount = label:Clone()
	amount.Name = "Amount"
	amount.Size = UDim2.fromScale(1, 1)
	amount.TextSize = 11
	amount.Text = Formulas.short(health) .. " / " .. Formulas.short(health)
	amount.ZIndex = 2
	amount.Parent = back
	gui.Parent = body
	return fill, amount
end

-- Hides the mob's box and tells every client which model to draw in its place (see the client's Creatures).
-- Returns the height of the model's top above the box's middle, or nil when there is no such model.
local function wear(body, name)
	local creatures = ReplicatedStorage:FindFirstChild("Creatures")
	local model = creatures and name and creatures:FindFirstChild(name)
	if not model then
		return nil
	end
	local width = body.Size.X
	body.Transparency = 1
	body:SetAttribute("Model", name)
	return model:GetAttribute("Top") * width / GameConfig.CreatureSpan - width / 2
end

-- depth runs from 0 at the start of the zone to 1 for its strongest mobs, and past that for the boss.
-- across runs from 0 to 1. Every point falls inside the round arena.
local function pointIn(arena, depth, across, height)
	local along = 0.85 * depth - 0.5
	local side = (across * 2 - 1) * 0.76 * math.sqrt(1 - along * along)
	return arena.center + Vector3.new(along * RADIUS, height, side * RADIUS)
end

-- slot is a number from 1 to the zone's MobCount, or "boss".
local function spawnMob(arena, slot)
	if not arena.open then
		return
	end
	local zone = arena.zone
	local config = Formulas.zone(zone)
	local boss = if slot == "boss" then GameConfig.Boss else nil
	local depth = if boss then 1 else (slot - 1) / math.max(config.MobCount - 1, 1)
	local level = math.floor(config.MinLevel + depth * (config.MaxLevel - config.MinLevel) + 0.5)
	local width = 3 + 2.5 * depth
	if boss then
		level = config.MaxLevel + boss.LevelsAboveZone
		width = boss.Width
	end
	local home = pointIn(arena, if boss then 1.3 else depth, if boss then 0.5 else math.random(), width / 2)

	nextId += 1
	local body = Instance.new("Part")
	body.Name = "Mob" .. nextId
	body.Size = Vector3.one * width
	body.Color = config.Color:Lerp(Color3.fromRGB(60, 20, 40), 0.3 + 0.5 * depth)
	body.Material = Enum.Material.SmoothPlastic
	body.CanCollide = false
	body.Position = home
	body:SetAttribute("Level", level)
	body:SetAttribute("Cycle", config.Cycle) -- turns the model's colours in repeated themes
	if boss then
		body.Color = config.Color:Lerp(Color3.fromRGB(120, 0, 30), 0.65)
		body.Material = Enum.Material.Neon
		body:SetAttribute("Boss", config.Boss or config.Name .. " Boss")
		body:SetAttribute("Health", 1) -- share left, for the big health bar on screen
	end

	local kind = config.Boss
	if not boss and config.Mobs then
		kind = config.Mobs[math.min(1 + math.floor(depth * #config.Mobs), #config.Mobs)]
	end
	local height = wear(body, kind) or width / 2

	-- Constraints instead of anchoring, so movement replicates smoothly.
	local attachment = Instance.new("Attachment")
	attachment.Parent = body
	local mover = Instance.new("AlignPosition")
	mover.Mode = Enum.PositionAlignmentMode.OneAttachment
	mover.Attachment0 = attachment
	mover.Position = home
	mover.MaxForce = 1e7
	mover.MaxVelocity = WALK_SPEED * arena.clock.pace
	mover.Parent = body
	local upright = Instance.new("AlignOrientation")
	upright.Mode = Enum.OrientationAlignmentMode.OneAttachment
	upright.Attachment0 = attachment
	upright.MaxTorque = 1e7
	upright.Parent = body

	local click = Instance.new("ClickDetector")
	click.MaxActivationDistance = GameConfig.Combat.TargetRange
	click.Parent = body

	local health = if boss then Formulas.boss(zone).health else Formulas.mobHealth(level)
	body:SetAttribute("MaxHealth", health)
	local name = if kind then kind .. "  " else ""
	local title = if boss then "👑 " .. (kind or "BOSS") .. "  Lv. " .. level .. "  (click to fight)" else name .. "Lv. " .. level
	local fill, amount = healthBar(body, title, health, boss, height + 1.5)
	local mob = {
		id = body.Name,
		arena = arena,
		zone = zone,
		slot = slot,
		level = level,
		boss = boss,
		health = health,
		maxHealth = health,
		body = body,
		home = home,
		width = width,
		mover = mover,
		fill = fill,
		amount = amount,
		damage = {},
		pending = 0, -- damage already on its way
	}
	click.MouseClick:Connect(function(player)
		Mobs.onClicked(player, mob)
	end)
	arena.mobs[mob.id] = mob
	body.Parent = folder
	body:SetNetworkOwner(nil)
	return mob
end

local function bossKey(player, zone)
	return player.UserId .. ":" .. zone
end

-- A countdown over the spot where the boss will stand.
local function showTimer(arena, seconds)
	local sign = Instance.new("Part")
	sign.Name = "BossTimer"
	sign.Anchored = true
	sign.CanCollide, sign.CanQuery, sign.CanTouch = false, false, false
	sign.Transparency = 1
	sign.Size = Vector3.one
	sign.Position = pointIn(arena, 1.3, 0.5, 5)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 30)
	gui.MaxDistance = 90
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 16
	label.TextColor3 = Color3.fromRGB(255, 208, 84)
	label.TextStrokeTransparency = 0.4
	label.Text = ""
	label.Parent = gui
	gui.Parent = sign
	sign.Parent = workspace
	timers[arena] = { sign = sign, label = label, ends = os.clock() + seconds }
end

local function hideTimer(arena)
	if timers[arena] then
		timers[arena].sign:Destroy()
		timers[arena] = nil
	end
end

local function bossReturns(arena)
	hideTimer(arena)
	local mob = spawnMob(arena, "boss")
	if mob then
		Mobs.onBoss(mob)
	end
end

-- Where a monster is, or was when it died.
function Mobs.position(mob)
	return mob.position or mob.body.Position
end

function Mobs.isAlive(mob)
	return mob.health > 0 and mob.arena.open
end

-- Keeps a monster on its spot for this many seconds.
function Mobs.hold(mob, seconds)
	mob.heldUntil = Clock.now(mob.arena.clock) + seconds
	mob.mover.Position = Vector3.new(mob.body.Position.X, mob.home.Y, mob.body.Position.Z)
end

-- Drags a monster quickly to within this many studs of a place and keeps it there. Bosses are too heavy.
function Mobs.pull(mob, place, near, seconds)
	Mobs.hold(mob, seconds)
	local away = (mob.body.Position - place) * Vector3.new(1, 0, 1)
	if not mob.boss and away.Magnitude > near then
		local spot = place + away.Unit * near
		mob.mover.MaxVelocity = PULL_SPEED * mob.arena.clock.pace
		mob.mover.Position = Vector3.new(spot.X, mob.home.Y, spot.Z)
	end
end

-- Every enemy that an ability aimed at this one may also hit, as { mob, at = position }. Skips bosses, so nobody
-- starts a long fight by accident.
function Mobs.around(target, range)
	local found, from = {}, Mobs.position(target)
	for _, mob in target.arena.mobs do
		if mob ~= target and not mob.boss then
			local at = mob.body.Position
			if (at - from).Magnitude <= range then
				table.insert(found, { mob = mob, at = at })
			end
		end
	end
	return found
end

local function showHealth(mob)
	mob.fill.Size = UDim2.fromScale(mob.health / mob.maxHealth, 1)
	mob.amount.Text = Formulas.short(math.ceil(mob.health)) .. " / " .. Formulas.short(mob.maxHealth)
	if mob.boss then
		mob.body:SetAttribute("Health", mob.health / mob.maxHealth)
	end
end

-- Lists what is wrong with a monster for the clients, which draw a sign for each (see the client's Debuffs).
function Mobs.mark(mob, marks)
	if (mob.body:GetAttribute("Marks") or "") ~= marks then
		mob.body:SetAttribute("Marks", marks)
	end
end

-- Runs a boss fight's clock. Out of time, the boss is as good as new and shrugs off what is still in the air.
local function checkTime(mob, now)
	if not mob.finish then
		return
	end
	if now < mob.finish then
		mob.body:SetAttribute("TimeLeft", math.ceil(mob.finish - now))
		return
	end
	local damage = mob.damage
	mob.health, mob.damage, mob.finish = mob.maxHealth, {}, nil
	mob.restUntil = now + mob.boss.Rest
	mob.body:SetAttribute("TimeLeft", nil)
	showHealth(mob)
	Mobs.onReset(mob, damage)
end

function Mobs.hurt(mob, player, amount)
	if not Mobs.isAlive(mob) then
		return
	end
	if mob.boss then
		local now = Clock.now(mob.arena.clock)
		if now < (mob.restUntil or 0) then
			return
		end
		-- The first hit starts the clock.
		if not mob.finish then
			local limit = 0
			for other in mob.arena.players do
				limit = math.max(limit, Mobs.bossTime(other))
			end
			mob.finish = now + limit
			mob.body:SetAttribute("TimeLeft", limit)
		end
	end
	amount = math.min(amount, mob.health)
	mob.health -= amount
	mob.damage[player] = (mob.damage[player] or 0) + amount
	if mob.health > mob.maxHealth * 1e-9 then
		showHealth(mob)
		return
	end
	local arena = mob.arena
	mob.health = 0
	mob.position = mob.body.Position
	arena.mobs[mob.id] = nil
	mob.body:Destroy()
	Mobs.onKilled(mob)
	if mob.boss then
		local wait = mob.boss.RespawnTime / arena.clock.pace
		for other in arena.players do
			bossBack[bossKey(other, mob.zone)] = os.clock() + wait
		end
		showTimer(arena, wait)
		task.delay(wait, bossReturns, arena)
	else
		-- Monsters come back faster for a group, so everyone has something to fight.
		task.delay(GameConfig.Mob.RespawnTime / arena.crowd / arena.clock.pace, spawnMob, arena, mob.slot)
	end
end

function Mobs.forget(arena, player)
	for _, mob in arena.mobs do
		mob.damage[player] = nil
	end
end

function Mobs.fill(arena)
	arenas[arena] = true
	for slot = 1, Formulas.zone(arena.zone).MobCount do
		spawnMob(arena, slot)
	end
	local wait = 0
	for player in arena.players do
		wait = math.max(wait, (bossBack[bossKey(player, arena.zone)] or 0) - os.clock())
	end
	if wait > 0 then
		showTimer(arena, wait)
		task.delay(wait, bossReturns, arena)
	else
		spawnMob(arena, "boss")
	end
end

function Mobs.clear(arena)
	arenas[arena] = nil
	hideTimer(arena)
	for id, mob in arena.mobs do
		arena.mobs[id] = nil
		mob.position = mob.body.Position
		mob.body:Destroy()
	end
end

function Mobs.start()
	folder = Instance.new("Folder")
	folder.Name = "Mobs"
	folder.Parent = workspace
	task.spawn(function()
		while true do
			task.wait(1)
			for _, timer in timers do
				local left = math.max(0, math.ceil(timer.ends - os.clock()))
				timer.label.Text = string.format("👑 Boss returns in %d:%02d", left // 60, left % 60)
			end
			for arena in arenas do
				local now = Clock.now(arena.clock)
				for _, mob in arena.mobs do
					checkTime(mob, now)
					if now >= (mob.heldUntil or 0) and math.random() < 0.25 then
						mob.mover.MaxVelocity = WALK_SPEED * arena.clock.pace
						mob.mover.Position = mob.home + Vector3.new(math.random(-6, 6), 0, math.random(-6, 6))
					end
				end
			end
		end
	end)
end

return Mobs
