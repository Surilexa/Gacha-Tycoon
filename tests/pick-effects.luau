-- Copies the few effects the game uses out of the VFX box into assets/Effects.rbxm, resized to fit.
-- Edit PICKS to try others, then: lune run tests/pick-effects <path to vfxbox.rbxm>
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

-- [effect] = { path in the box, scale, rate when it runs all the time, { [emitter] = particles per burst } }
-- Emitters that are not listed are left out, which keeps every effect light.
local PICKS = {
	Hit = { "Anime/Punch-03", 0.8, 0, { Hit1 = 1 } },
	Crit = { "Anime/Punch-02", 1, 0, { Hit1 = 1 } },
	Kill = { "Anime/Smoke-01", 1.2, 0, { Smoke1 = 2 } },
	LevelUp = { "Anime/Stars-01", 1.6, 0, { Stars = 3, Light = 1 } },
	Gear = { "Anime/Shiny-01", 1.3, 0, { Core1 = 1, Lines1 = 5 } },
	BossAura = { "Auras/Fire-Aura-01/Head", 4.5, 7, { H = 0 } },
	LegendaryAura = { "Anime/Stars-01", 0.7, 2, { Stars = 0 } },
	SpellCircle = { "Auras/RNG-Aura-01", 1.4, 0, { Floor1 = 1 } },
	SpellStar = { "Anime/Shiny-01", 1, 0, { Core1 = 1, Lines1 = 2 } },
	SpellSpark = { "Anime/Slash-Impact-01", 1, 0, { SlashImpact1 = 1 } },
	SpellFire = { "Anime/Fire-02", 1.5, 0, { Fire1 = 3 } },
	SpellGhost = { "Anime/Fire-02", 1.1, 0, { Fire1 = 2 } },
	SpellCrack = { "Anime/Crack-01", 1, 0, { Floor1 = 1, Floor2 = 1 } },
	SpellFeathers = { "Sword/Krampus_Battle_Axe", 3, 0, { Feathers = 6 } },
}

local box = roblox.deserializeModel(fs.readFile(process.args[1]))[1]
local folder = roblox.Instance.new("Folder")
folder.Name = "Effects"
for name, pick in PICKS do
	local source = box
	for _, step in string.split(pick[1], "/") do
		source = assert(source:FindFirstChild(step), name .. ": nothing at " .. pick[1])
	end
	local holder = roblox.Instance.new("Folder")
	holder.Name = name
	local found = 0
	for _, emitter in source:GetDescendants() do
		local count = emitter:IsA("ParticleEmitter") and pick[4][emitter.Name]
		if count then
			local copy = emitter:Clone()
			local points = {}
			for _, point in emitter.Size.Keypoints do
				table.insert(points, roblox.NumberSequenceKeypoint.new(point.Time, point.Value * pick[2], point.Envelope * pick[2]))
			end
			copy.Size = roblox.NumberSequence.new(points)
			copy.Rate = pick[3]
			copy.Enabled = false
			copy:SetAttribute("Count", count)
			copy.Name = name
			copy.Parent = holder
			found += 1
		end
	end
	assert(found > 0, name .. ": no matching emitters")
	holder.Parent = folder
	print(name, found, "from " .. pick[1])
end
fs.writeFile("assets/Effects.rbxm", roblox.serializeModel({ folder }))
