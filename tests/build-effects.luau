-- Builds the particle effects of assets/Effects.rbxm. Every picture comes from TheAngelGaming1's "12 Animated Auras VFX Pack
-- (Free)" (Creator Store 132623210362916), whose page says "Free to use. Credit appreciated."
-- Edit EFFECTS to change a look, then: lune run tests/build-effects
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Color3, NumberRange, NumberSequence, Vector2 = roblox.Color3, roblox.NumberRange, roblox.NumberSequence, roblox.Vector2
local Enum = roblox.Enum

local PICTURES = {
	glint = 125126122670701, starburst = 116176581319188, star = 125933307276215, flare = 105447803909531, glow = 77283141596566,
	ring = 124241173449698, halo = 74468346157674, cracks = 83461867665357, feathers = 107365635214378, flames = 96154090671583,
	smoke = 103013252772376,
}
local WHITE, GOLD = Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 212, 57)

-- { time, value, time, value ... }
local function curve(points)
	local keys = {}
	for index = 1, #points, 2 do
		table.insert(keys, roblox.NumberSequenceKeypoint.new(points[index], points[index + 1]))
	end
	return NumberSequence.new(keys)
end

local function colors(...)
	local list, keys = { ... }, {}
	for index, color in list do
		table.insert(keys, roblox.ColorSequenceKeypoint.new((index - 1) / (#list - 1), color))
	end
	return roblox.ColorSequence.new(keys)
end

local FLAT = { Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, Speed = NumberRange.new(0.05) }
local FLAMES = {
	FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.Random, FlipbookFramerate = NumberRange.new(10, 14),
	Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, EmissionDirection = Enum.NormalId.Top, Rotation = NumberRange.new(-12, 12),
}
local SMOKE = { FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot }
local FEATHERS = {
	FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = NumberRange.new(0),
	FlipbookStartRandom = true,
}
local OUT = Vector2.new(180, 180)
local SHOW, FADE = { 0, 1, 0.15, 0, 0.6, 0.1, 1, 1 }, { 0, 0, 0.5, 0.15, 1, 1 }

-- Count is the particles in a burst, Rate is for the ones that run all the time, and Life is in seconds. Style is one of the
-- tables above. Spells give their own colour, so those pictures are white here.
local EFFECTS = {
	Hit = { { Picture = "glint", Count = 1, Life = 0.2, Size = { 0, 1.3, 1, 2.7 }, Fade = FADE, Z = 1 } },
	Crit = {
		{ Picture = "starburst", Count = 1, Life = 0.35, Size = { 0, 1, 0.2, 4.4, 1, 3 }, Fade = FADE, Z = 1 },
		{ Picture = "ring", Count = 1, Life = 0.35, Size = { 0, 1, 1, 4.6 }, Fade = { 0, 0.2, 1, 1 }, Z = 1 },
	},
	Kill = { { Picture = "smoke", Style = SMOKE, Count = 2, Life = 0.7, Size = { 0, 2, 1, 3.8 }, Fade = { 0, 0.1, 0.6, 0.3, 1, 1 }, Color = Color3.fromRGB(214, 210, 222), Shine = 0.1, Turn = 50, Z = 1 } },
	LevelUp = {
		{ Picture = "star", Count = 3, Life = 1, Size = { 0, 0.5, 0.3, 3.2, 1, 0 }, Fade = SHOW, Color = GOLD, Speed = NumberRange.new(2, 5), Spread = OUT, Glare = 3 },
		{ Picture = "glow", Count = 1, Life = 1, Size = { 0, 3, 1, 7.2 }, Fade = { 0, 1, 0.3, 0.55, 1, 1 }, Color = GOLD, Glare = 2, Z = -1 },
	},
	Gear = {
		{ Picture = "star", Count = 1, Life = 1.4, Size = { 0, 0.4, 0.2, 2.4, 1, 1.4 }, Fade = SHOW, Color = GOLD, Turn = 40, Glare = 3, Z = 1 },
		{ Picture = "flare", Count = 4, Life = 0.9, Size = { 0, 0, 0.3, 1.1, 1, 0 }, Fade = SHOW, Color = Color3.fromRGB(255, 227, 114), Speed = NumberRange.new(3, 6), Spread = OUT, Drag = 2, Z = 0.5 },
	},
	BossAura = { { Picture = "flames", Style = FLAMES, Rate = 7, Life = 0.9, Size = { 0, 2.4, 0.35, 4.8, 1, 1.4 }, Fade = { 0, 1, 0.2, 0.15, 0.7, 0.3, 1, 1 },
		Colors = colors(Color3.fromRGB(255, 96, 40), Color3.fromRGB(200, 30, 30), Color3.fromRGB(90, 12, 24)), Shine = 0.5, Speed = NumberRange.new(2, 4), Spread = Vector2.new(20, 20), Z = -2 } },
	LegendaryAura = { { Picture = "flare", Rate = 2, Life = 1, Size = { 0, 0, 0.4, 1.4, 1, 0 }, Fade = SHOW, Color = GOLD, Glare = 3, Speed = NumberRange.new(0.5, 1.2), Spread = OUT } },
	SpellCircle = {
		{ Picture = "halo", Style = FLAT, Count = 1, Life = 1, Size = { 0, 0, 0.3, 4.2, 1, 4.4 }, Fade = SHOW, Turn = 60, Glare = 2 },
		{ Picture = "ring", Style = FLAT, Count = 1, Life = 0.8, Size = { 0, 0, 1, 4.6 }, Fade = { 0, 0.2, 0.6, 0.5, 1, 1 }, Glare = 1.5 },
	},
	SpellStar = {
		{ Picture = "star", Count = 1, Life = 0.6, Size = { 0, 0.5, 0.25, 2.8, 1, 1.4 }, Fade = FADE, Glare = 2.5, Turn = 60, Z = 1 },
		{ Picture = "flare", Count = 2, Life = 0.7, Size = { 0, 0.4, 0.3, 1.6, 1, 0 }, Fade = FADE, Speed = NumberRange.new(2, 4), Spread = OUT, Z = 0.5 },
	},
	SpellSpark = {
		{ Picture = "starburst", Count = 1, Life = 0.3, Size = { 0, 0.8, 0.25, 2.4, 1, 1.6 }, Fade = FADE, Glare = 2.5, Z = 1 },
		{ Picture = "glint", Count = 3, Life = 0.35, Size = { 0, 0.8, 0.3, 0.6, 1, 0 }, Fade = FADE, Speed = NumberRange.new(9, 15), Spread = OUT, Drag = 6, Glare = 2, Z = 1 },
	},
	SpellFire = { { Picture = "flames", Style = FLAMES, Count = 5, Life = 0.6, Size = { 0, 1.2, 0.35, 2.8, 1, 0.6 }, Fade = { 0, 0, 0.7, 0.15, 1, 1 },
		Colors = colors(Color3.fromRGB(255, 211, 107), Color3.fromRGB(255, 132, 31), Color3.fromRGB(224, 44, 26)), Shine = 0.8, Glare = 1.5, Speed = NumberRange.new(2, 6), Spread = Vector2.new(60, 60), Drag = 2, Z = 1.7 } },
	SpellGhost = { { Picture = "smoke", Style = SMOKE, Count = 2, Life = 0.7, Size = { 0, 1, 0.5, 2.5, 1, 2.8 }, Fade = { 0, 0, 0.5, 0.25, 1, 1 }, Shine = 0.6, Glare = 2, Turn = 20, Speed = NumberRange.new(0.5, 1.5), Z = 1.7 } },
	SpellCrack = {
		{ Picture = "cracks", Style = FLAT, Count = 1, Life = 0.6, Size = { 0, 3, 0.2, 6.4, 1, 7 }, Fade = { 0, 0, 0.6, 0.1, 1, 1 }, Glare = 2 },
		{ Picture = "ring", Style = FLAT, Count = 1, Life = 0.4, Size = { 0, 0.9, 1, 6 }, Fade = { 0, 0.1, 1, 1 }, Glare = 2 },
	},
	SpellFeathers = { { Picture = "feathers", Style = FEATHERS, Count = 6, Life = 1, Size = { 0, 0, 0.16, 0.9, 0.7, 0.8, 1, 0 }, Fade = { 0, 0, 0.7, 0.1, 1, 1 }, Speed = NumberRange.new(2, 6), Spread = OUT, Drag = 2, Turn = 90, Glare = 1.5 } },
}

local folder = roblox.Instance.new("Folder")
folder.Name = "Effects"
for name, layers in EFFECTS do
	local holder = roblox.Instance.new("Folder")
	holder.Name = name
	for _, layer in layers do
		local emitter = roblox.Instance.new("ParticleEmitter")
		emitter.Name = name
		emitter.Texture = "rbxassetid://" .. string.format("%.0f", PICTURES[layer.Picture])
		emitter.Enabled = false
		emitter.Rate = layer.Rate or 0
		emitter.Lifetime = NumberRange.new(layer.Life * 0.85, layer.Life)
		emitter.Size = curve(layer.Size)
		emitter.Transparency = curve(layer.Fade)
		emitter.Color = layer.Colors or roblox.ColorSequence.new(layer.Color or WHITE)
		emitter.LightEmission = layer.Shine or 1
		emitter.LightInfluence = 0
		emitter.Brightness = layer.Glare or 1
		emitter.Speed = layer.Speed or NumberRange.new(0.01)
		emitter.SpreadAngle = layer.Spread or Vector2.new(0, 0)
		emitter.Drag = layer.Drag or 0
		emitter.Rotation = NumberRange.new(0, 360)
		emitter.RotSpeed = NumberRange.new(-(layer.Turn or 0), layer.Turn or 0)
		emitter.ZOffset = layer.Z or 0
		emitter.LockedToPart = false
		for property, value in layer.Style or {} do
			emitter[property] = value
		end
		emitter:SetAttribute("Count", layer.Count or 0)
		emitter.Parent = holder
	end
	holder.Parent = folder
end
fs.writeFile("assets/Effects.rbxm", roblox.serializeModel({ folder }))
print("built assets/Effects.rbxm")
