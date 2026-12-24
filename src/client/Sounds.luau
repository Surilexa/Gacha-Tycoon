-- Every sound in the game goes through here, and only one plays at a time: a new sound cuts off the one before, and
-- a less important one stays silent while a more important one plays (Rank in GameConfig.Sounds). Volume is capped and
-- the treble is turned down, so nothing can come out shrill or loud, whatever sound is added later.
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")

local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)

local REPEAT_AFTER = 0.25 -- seconds before the same sound may start again, so fast clicking does not rattle
local FADE = 0.35 -- seconds

local Sounds = {}
local library = {} -- [name] = { layers = { { sound, settings } }, settings }
local current -- { name, layers, rank, started, finish }
local run = 0

-- The id of an imported sound, wherever in the place it was inserted, or nil.
local function imported(name)
	for _, place in { SoundService, game:GetService("ReplicatedStorage"), workspace } do
		for _, item in place:GetDescendants() do
			if (item:IsA("Sound") or item:IsA("AudioPlayer")) and item.Name:lower():gsub("%.%w+$", "") == name:lower() then
				local id = if item:IsA("Sound") then item.SoundId else item.AssetId
				if id ~= "" then
					return id
				end
			end
		end
	end
	return nil
end

function Sounds.start()
	local group = Instance.new("SoundGroup")
	group.Name = "GameSounds"
	local softener = Instance.new("EqualizerSoundEffect")
	softener.HighGain = -14
	softener.MidGain = -2
	softener.LowGain = 1
	softener.Parent = group
	group.Parent = SoundService
	local all = {}
	for name, settings in GameConfig.Sounds do
		local layers = {}
		local file = settings.File and imported(settings.File)
		for index, layer in settings.Layers do
			local sound = Instance.new("Sound")
			sound.Name = name .. index
			sound.SoundId = file or "rbxassetid://" .. layer.Id
			sound.PlaybackSpeed = if file then 1 else layer.Speed or 1
			sound.SoundGroup = group
			sound.Parent = SoundService
			table.insert(layers, { sound = sound, volume = math.min(layer.Volume, GameConfig.MaxVolume), wait = layer.Wait or 0 })
			table.insert(all, sound)
		end
		library[name] = { layers = layers, settings = settings }
	end
	-- Loaded early, so the first purchase is not silent.
	task.spawn(function()
		ContentProvider:PreloadAsync(all)
	end)
end

function Sounds.stop()
	run += 1
	if current then
		for _, layer in current.layers do
			layer.sound:Stop()
		end
		current = nil
	end
end

function Sounds.play(name)
	local entry = library[name]
	if not entry then
		return
	end
	local now = os.clock()
	if current and now < current.finish then
		local same = current.name == name
		if (same and (entry.settings.Once or now - current.started < REPEAT_AFTER)) or (not same and entry.settings.Rank < current.rank) then
			return
		end
	end
	Sounds.stop()
	local mine, length = run, entry.settings.Length
	current = { name = name, layers = entry.layers, rank = entry.settings.Rank, started = now, finish = now + length }
	for _, layer in entry.layers do
		task.delay(layer.wait, function()
			if run == mine then
				layer.sound.Volume = layer.volume
				layer.sound:Play()
			end
		end)
	end
	-- A long recording fades out instead of ringing on.
	task.delay(length - FADE, function()
		for step = 1, 7 do
			if run ~= mine then
				return
			end
			for _, layer in entry.layers do
				layer.sound.Volume = layer.volume * (1 - step / 7)
			end
			task.wait(FADE / 7)
		end
		if run == mine then
			Sounds.stop()
		end
	end)
end

return Sounds
