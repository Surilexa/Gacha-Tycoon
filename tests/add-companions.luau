-- Puts the characters from the tests/build-*.luau files into assets/Creatures.rbxm, replacing the ones already there.
-- Run it after one of those files, from the project folder:  lune run tests/add-companions.luau
-- (tests/pick-stud.luau makes the whole file from scratch, but needs the stud packs.)
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local creatures = roblox.deserializeModel(fs.readFile("assets/Creatures.rbxm"))[1]
for _, file in { "Pirate", "Fighters", "Mages", "Outriders", "Luminaries", "Ascended", "Nightfall", "Timekeeper", "Lancer", "Dragon", "Wyrm", "Winter", "Sprites" } do
	for _, companion in roblox.deserializeModel(fs.readFile("assets/" .. file .. ".rbxm")) do
		local old = creatures:FindFirstChild(companion.Name)
		if old then
			old:Destroy()
		end
		companion.Parent = creatures
	end
end
fs.writeFile("assets/Creatures.rbxm", roblox.serializeModel({ creatures }))
print("wrote assets/Creatures.rbxm with " .. #creatures:GetChildren() .. " models")
