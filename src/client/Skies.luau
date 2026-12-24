-- The air of each zone: its sky, light, mist and what drifts through it. Only on this screen, and it changes with the
-- arena (see Arena). The themes repeat every five zones, and each round has another mood (GameConfig.Endless.Moods).
-- Every zone uses the sky and the clouds that come with Roblox. The hour, the mist and the cloud colours make them different.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Skies = {}

local rgb = Color3.fromRGB
local FADE = TweenInfo.new(1.4, Enum.EasingStyle.Sine)
local RADIUS, HEIGHT = 58, 30 -- where the drifting pieces are
local FACES = { "Bk", "Dn", "Ft", "Lf", "Rt", "Up" }
local PICTURE = "rbxasset://textures/sky/sky512_%s.tex" -- part of Roblox itself, so there is nothing to license

-- Sun and Moon are their sizes in the sky, and Stars is how many show at night. Light multiplies the brightness set in Studio. Ambient lights the shadows.
-- Air is the mist, and Tint colours the whole picture a little. Drift is small blocks in the air: Fall is studs a second,
-- and below zero they rise.
local THEMES = {
	Oak = {
		Sun = 11, Moon = 11, Stars = 0,
		Clouds = { Cover = 0.55, Density = 0.6, Color = rgb(255, 255, 255) },
		Clock = 14, Light = 1, Ambient = rgb(128, 130, 124),
		Air = { Density = 0.28, Offset = 0.2, Color = rgb(200, 216, 214), Decay = rgb(110, 134, 120), Glare = 0, Haze = 0.6 },
		Tint = rgb(255, 255, 250), Contrast = 0.02, Saturation = 0.05,
		Drift = { Count = 18, Size = Vector3.new(0.5, 0.08, 0.36), Colors = { rgb(122, 176, 74), rgb(168, 196, 84), rgb(214, 160, 66) }, Fall = 1.6, Sway = 2.4 },
	},
	Blossom = {
		Sun = 11, Moon = 0, Stars = 0,
		Clouds = { Cover = 0.66, Density = 0.5, Color = rgb(255, 196, 220) },
		Clock = 8, Light = 0.95, Ambient = rgb(146, 128, 140),
		Air = { Density = 0.33, Offset = 0.1, Color = rgb(255, 200, 222), Decay = rgb(232, 146, 188), Glare = 0, Haze = 2.4 },
		Tint = rgb(255, 246, 250), Contrast = 0, Saturation = 0.08,
		Drift = { Count = 34, Size = Vector3.new(0.4, 0.06, 0.3), Colors = { rgb(255, 176, 206), rgb(255, 210, 226), rgb(244, 138, 184) }, Fall = 1.8, Sway = 3 },
	},
	Frost = {
		Sun = 7, Moon = 0, Stars = 0,
		Clouds = { Cover = 0.8, Density = 0.75, Color = rgb(222, 234, 246) },
		Clock = 9, Light = 0.75, Ambient = rgb(126, 140, 160),
		Air = { Density = 0.44, Offset = 0, Color = rgb(206, 224, 242), Decay = rgb(140, 172, 208), Glare = 0, Haze = 3 },
		Tint = rgb(236, 246, 255), Contrast = 0.04, Saturation = -0.08,
		Drift = { Count = 44, Size = Vector3.new(0.22, 0.22, 0.22), Colors = { rgb(255, 255, 255), rgb(224, 240, 255) }, Fall = 4, Sway = 1.6 },
	},
	Glow = {
		Sun = 0, Moon = 14, Stars = 5000,
		Clouds = { Cover = 0.45, Density = 0.35, Color = rgb(120, 92, 190) },
		Clock = 0, Light = 0.6, Ambient = rgb(124, 112, 168),
		Air = { Density = 0.38, Offset = 0, Color = rgb(122, 96, 190), Decay = rgb(52, 44, 116), Glare = 0, Haze = 1.8 },
		Tint = rgb(240, 234, 255), Contrast = 0.06, Saturation = 0.12,
		Drift = { Count = 30, Size = Vector3.new(0.2, 0.2, 0.2), Colors = { rgb(90, 255, 226), rgb(190, 255, 130), rgb(206, 140, 255) }, Fall = -0.4, Sway = 3.4, Neon = true },
	},
	Scorched = {
		Sun = 16, Moon = 0, Stars = 0,
		Clouds = { Cover = 0.74, Density = 0.8, Color = rgb(150, 72, 52) },
		Clock = 17.6, Light = 0.8, Ambient = rgb(150, 116, 104),
		Air = { Density = 0.42, Offset = 0, Color = rgb(255, 156, 104), Decay = rgb(150, 44, 28), Glare = 0.3, Haze = 2.8 },
		Tint = rgb(255, 240, 228), Contrast = 0.08, Saturation = 0.06,
		Drift = { Count = 34, Size = Vector3.new(0.18, 0.18, 0.18), Colors = { rgb(255, 140, 40), rgb(255, 84, 30), rgb(255, 206, 90) }, Fall = -3.2, Sway = 1.8, Neon = true },
	},
}

local sky, air, grade, clouds, folder, brightness
local drift, pieces, middle = nil, {}, Vector3.zero

local function multiply(a, b)
	return Color3.new(a.R * b.R, a.G * b.G, a.B * b.B)
end

local function buildDrift(center)
	folder:ClearAllChildren()
	pieces, middle = {}, center
	local random = Random.new(7)
	for index = 1, drift.Count do
		local part = Instance.new("Part")
		part.Name = "Drift"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Size = drift.Size * random:NextNumber(0.75, 1.3)
		part.Color = drift.Colors[(index - 1) % #drift.Colors + 1]
		part.Material = if drift.Neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.Parent = folder
		local angle, away = random:NextNumber(0, 2 * math.pi), RADIUS * math.sqrt(random:NextNumber())
		table.insert(pieces, {
			part = part, x = math.cos(angle) * away, z = math.sin(angle) * away, y = random:NextNumber(0, HEIGHT),
			speed = random:NextNumber(0.7, 1.3), phase = random:NextNumber(0, 6), turn = random:NextNumber(0.4, 1.4),
		})
	end
end

local function step()
	local now = os.clock()
	for _, piece in pieces do
		local swing = now * 0.6 * piece.speed + piece.phase
		local height = (piece.y - drift.Fall * piece.speed * now) % HEIGHT
		piece.part.CFrame = CFrame.new(middle.X + piece.x + math.sin(swing) * drift.Sway, middle.Y + height, middle.Z + piece.z + math.cos(swing * 0.8) * drift.Sway)
			* CFrame.Angles(now * piece.turn + piece.phase, piece.phase, now * piece.turn * 0.7)
	end
end

-- zone is from Formulas.zone, and center is the middle of the arena's ground.
function Skies.show(zone, center)
	local theme, mood = THEMES[zone.Art] or THEMES.Oak, zone.Mood
	sky.SunAngularSize, sky.MoonAngularSize, sky.StarCount = theme.Sun, theme.Moon, theme.Stars
	Lighting.ClockTime = theme.Clock
	TweenService:Create(Lighting, FADE, { Brightness = brightness * theme.Light * mood.Light, Ambient = theme.Ambient, OutdoorAmbient = theme.Ambient }):Play()
	local look = table.clone(theme.Air)
	look.Density += mood.Density
	look.Haze += mood.Haze
	TweenService:Create(air, FADE, look):Play()
	TweenService:Create(clouds, FADE, theme.Clouds):Play()
	TweenService:Create(grade, FADE, { TintColor = multiply(theme.Tint, mood.Tint), Contrast = theme.Contrast, Saturation = theme.Saturation }):Play()
	drift = theme.Drift
	buildDrift(center)
end

function Skies.start()
	brightness = Lighting.Brightness
	sky = Lighting:FindFirstChildOfClass("Sky") or Instance.new("Sky")
	for _, face in FACES do
		sky["Skybox" .. face] = string.format(PICTURE, string.lower(face))
	end
	clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Parent = workspace.Terrain
	air = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "ZoneTint"
	for _, item in { sky, air, grade } do
		item.Parent = Lighting
	end
	folder = Instance.new("Folder")
	folder.Name = "Drift"
	folder.Parent = workspace
	RunService.Heartbeat:Connect(step)
end

return Skies
