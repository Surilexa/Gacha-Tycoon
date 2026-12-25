-- Damage numbers and particle effects, drawn only on this player's screen and kept few on purpose.
-- The art comes from the "Effects" folder in ReplicatedStorage. To swap a piece, replace the item (a
-- ParticleEmitter, or anything holding some) named Hit, Crit, Kill, LevelUp, Gear, BossAura, LegendaryAura, UltimateAura or one of the
-- Spell names below.
-- Anything missing from that folder uses the simple version below.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local Pace = require(script.Parent.Pace)
local Theme = require(script.Parent.Theme)

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local GOLD = Color3.fromRGB(255, 206, 70)

-- Burst effects emit Count particles once. The auras run at Rate for as long as they exist.
local SIMPLE = {
	Hit = { Count = 4, Texture = SPARKLE, Color = Color3.new(1, 1, 1), Size = 0.5, Speed = 9, Life = 0.25 },
	Crit = { Count = 10, Texture = SPARKLE, Color = GOLD, Size = 0.9, Speed = 14, Life = 0.35 },
	Kill = { Count = 9, Texture = SMOKE, Color = Color3.fromRGB(226, 220, 240), Size = 2.2, Speed = 7, Life = 0.5 },
	LevelUp = { Count = 34, Texture = SPARKLE, Color = GOLD, Size = 1.1, Speed = 16, Life = 0.9 },
	Gear = { Count = 16, Texture = SPARKLE, Color = Color3.new(1, 1, 1), Size = 0.9, Speed = 11, Life = 0.6 },
	BossAura = { Rate = 9, Texture = SMOKE, Color = Color3.fromRGB(190, 30, 60), Size = 5, Speed = 3, Life = 1.4 },
	LegendaryAura = { Rate = 5, Texture = SPARKLE, Color = GOLD, Size = 0.6, Speed = 1.5, Life = 1 },
	UltimateAura = { Rate = 14, Texture = SPARKLE, Color = Color3.new(1, 1, 1), Size = 1, Speed = 3, Life = 1.3 },
	SpellCircle = { Count = 6, Texture = SPARKLE, Color = Color3.new(1, 1, 1), Size = 0.5, Speed = 4, Life = 0.5 },
	SpellStar = { Count = 5, Texture = SPARKLE, Color = Color3.new(1, 1, 1), Size = 0.8, Speed = 9, Life = 0.35 },
	SpellSpark = { Count = 5, Texture = SPARKLE, Color = Color3.new(1, 1, 1), Size = 0.8, Speed = 10, Life = 0.3 },
	SpellFire = { Count = 8, Texture = SMOKE, Color = Color3.fromRGB(255, 140, 50), Size = 2, Speed = 6, Life = 0.5 },
	SpellGhost = { Count = 5, Texture = SMOKE, Color = Color3.new(1, 1, 1), Size = 1.6, Speed = 5, Life = 0.5 },
	SpellCrack = { Count = 6, Texture = SMOKE, Color = Color3.new(1, 1, 1), Size = 1.6, Speed = 8, Life = 0.4 },
	SpellFeathers = { Count = 6, Texture = SPARKLE, Color = Color3.new(1, 1, 1), Size = 0.6, Speed = 5, Life = 0.8 },
}

local Effects = {}
local folder
local numbers = 0
local lastHit = 0

local function simpleEmitter(name, color)
	local settings = SIMPLE[name]
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = name
	emitter.Texture = settings.Texture
	emitter.Color = ColorSequence.new(color or settings.Color)
	emitter.Size = NumberSequence.new(settings.Size, 0)
	emitter.Transparency = NumberSequence.new(0.25, 1)
	emitter.Speed = NumberRange.new(settings.Speed * 0.5, settings.Speed)
	emitter.Lifetime = NumberRange.new(settings.Life * 0.6, settings.Life)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.LightEmission = if settings.Texture == SPARKLE then 0.8 else 0.1
	emitter.Rate = settings.Rate or 0
	emitter:SetAttribute("Count", settings.Count)
	return emitter
end

-- Copies of the emitters for one effect: the swapped-in art when there is some, otherwise the simple one.
local function emittersFor(name, color)
	local custom = ReplicatedStorage:FindFirstChild("Effects")
	local source = custom and custom:FindFirstChild(name)
	if not source then
		return { simpleEmitter(name, color) }
	end
	local found = {}
	if source:IsA("ParticleEmitter") then
		table.insert(found, source:Clone())
	end
	for _, child in source:GetDescendants() do
		if child:IsA("ParticleEmitter") then
			table.insert(found, child:Clone())
		end
	end
	if color then
		for _, emitter in found do
			emitter.Color = ColorSequence.new(color)
		end
	end
	return found
end

local function anchor(position)
	local part = Instance.new("Part")
	part.Name = "Effect"
	part.Size = Vector3.one * 0.2
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Position = position
	part.Parent = folder
	return part
end

-- scale makes the particles bigger or smaller.
function Effects.burst(name, position, color, scale)
	local part = anchor(position)
	local longest = 0
	for _, emitter in emittersFor(name, color) do
		emitter.Enabled = false
		if scale then
			local points = {}
			for _, point in emitter.Size.Keypoints do
				table.insert(points, NumberSequenceKeypoint.new(point.Time, point.Value * scale, point.Envelope * scale))
			end
			emitter.Size = NumberSequence.new(points)
		end
		emitter.TimeScale = Pace.share()
		emitter.Parent = part
		emitter:Emit(emitter:GetAttribute("Count") or emitter:GetAttribute("EmitCount") or 12)
		longest = math.max(longest, emitter.Lifetime.Max)
	end
	Pace.delay(longest + 0.2, function()
		part:Destroy()
	end)
end

function Effects.aura(name, body, color)
	for _, emitter in emittersFor(name, color) do
		emitter.Enabled = true
		emitter.Parent = body
	end
end

-- skill is the companion whose ability did this, or false. splash marks damage that spread to another enemy, and wound is the
-- kind of wound that did it.
local function damageNumber(position, amount, crit, skill, splash, wound)
	if numbers >= GameConfig.Combat.MaxDamageNumbers then
		return
	end
	numbers += 1
	local part = anchor(position)
	local size, color = 26, Theme.Text
	local kind = GameConfig.Wounds.Kinds[wound]
	if kind then
		size, color = 20, kind.Color
	elseif skill and not splash then
		size, color = 34, (Formulas.getCompanion(skill).Glow or GOLD):Lerp(Theme.Text, 0.35)
	elseif crit then
		size, color = 38, GOLD
	elseif splash then
		size, color = 23, (Formulas.getCompanion(skill).Glow or GOLD):Lerp(Theme.Text, 0.45)
	end
	local label = Theme.text((if kind then kind.Icon else "") .. Formulas.short(amount) .. (if crit then "!" else ""), size, color, UDim2.new(), UDim2.fromScale(1, 1), {
		Font = Theme.Black,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextStrokeTransparency = 0.2,
		TextStrokeColor3 = if crit then Color3.fromRGB(110, 40, 0) else Color3.fromRGB(30, 24, 50),
	})
	local gui = Theme.make("BillboardGui", { Name = "Damage", Size = UDim2.fromOffset(190, 52), AlwaysOnTop = true, MaxDistance = 100, Parent = part }, { label })
	local seconds = if crit then 0.95 else 0.7
	TweenService:Create(gui, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffset = Vector3.new(0, 4, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(seconds, function()
		numbers -= 1
		part:Destroy()
	end)
end

-- The name of an ability, floating over the companion that uses it.
function Effects.shout(position, words, color)
	local part = anchor(position)
	local label = Theme.text(words, 20, (color or GOLD):Lerp(Theme.Text, 0.4), UDim2.new(), UDim2.fromScale(1, 1), {
		Font = Theme.Black,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextStrokeTransparency = 0.1,
		TextStrokeColor3 = Theme.Night,
	})
	local gui = Theme.make("BillboardGui", { Name = "Shout", Size = UDim2.fromOffset(240, 30), AlwaysOnTop = true, MaxDistance = 90, Parent = part }, { label })
	TweenService:Create(gui, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffset = Vector3.new(0, 2, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(1.2, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1.2, function()
		part:Destroy()
	end)
end

-- hits is a list of { damage, was it critical, skill, splash }, as in damageNumber.
local function showHits(position, width, hits, killed)
	for index, hit in hits do
		-- Fan the numbers out so four companions never print on top of each other.
		local side = (index - (#hits + 1) / 2) * 2.8 + math.random() - 0.5
		damageNumber(position + Vector3.new(side, width / 2 + 0.5, math.random() * 2 - 1), table.unpack(hit, 1, 5))
	end
	if killed then
		Effects.burst("Kill", position)
		return
	end
	-- One spark at a time is enough, however many companions are attacking.
	local crit = false
	for _, hit in hits do
		crit = crit or hit[2]
	end
	if crit or os.clock() - lastHit > 0.3 then
		lastHit = os.clock()
		Effects.burst(if crit then "Crit" else "Hit", position + Vector3.new(0, width / 4, 0))
	end
end

-- report lists every enemy hit at once, the main target first.
local function onHits(report)
	for _, entry in report do
		showHits(table.unpack(entry, 1, 4))
	end
end

function Effects.atPlayer(name, color)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		Effects.burst(name, root.Position, color)
	end
end

function Effects.start(hitRemote)
	folder = Instance.new("Folder")
	folder.Name = "EffectParts"
	folder.Parent = workspace
	hitRemote.OnClientEvent:Connect(onHits)

	-- Load the pictures early, so the first hit is not invisible.
	task.spawn(function()
		local art = ReplicatedStorage:FindFirstChild("Effects")
		if art then
			ContentProvider:PreloadAsync(art:GetDescendants())
		end
	end)

	task.spawn(function()
		local mobs = workspace:WaitForChild("Mobs")
		local function check(body)
			if body:GetAttribute("Boss") then
				Effects.aura("BossAura", body)
			end
		end
		mobs.ChildAdded:Connect(check)
		for _, body in mobs:GetChildren() do
			check(body)
		end
	end)
end

return Effects
