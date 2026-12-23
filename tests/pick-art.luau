-- Copies the models the zones use out of the Creator Store packs into assets/Art.rbxm.
-- Each one is moved so the middle of its base sits at the origin. Then: lune run tests/pick-art <path to "Creator Store.rbxm">
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3

-- [folder in Art] = { Mobs and Props, each [our name] = name in the pack }
local PICKS = {
	Meadow = {
		Mobs = {
			Blobling = "monstres_blobling",
			Acornlet = "monstres_acornlet",
			Dandeleech = "monstres_dandeleech",
			Chonk = "monstres_chonk",
			["Baron Broccoli"] = "boss_baronbroccoli",
		},
		Props = {
			Tree1 = "decor2_prairie_arbre1",
			Tree2 = "decor2_prairie_arbre2",
			Tree3 = "decor2_prairie_arbre3",
			Bush = "decor2_prairie_buisson",
			Flowers = "decor2_prairie_fleurs",
			Plant = "decor2_prairie_plante",
			Grass = "decor2_prairie_touffe",
			Rock1 = "decor2_prairie_rocher1",
			Rock2 = "decor2_prairie_rocher2",
			Ruin1 = "decor2_prairie_ruine1",
			Ruin3 = "decor2_prairie_ruine3",
			Ruin2 = "decor2_prairie_ruine2",
			Stump = "decor2_prairie_souche",
			Hut = "decor2_prairie_hutte",
			Totem = "decor2_prairie_totem",
			Portal = "decor2_prairie_portail",
		},
	},
}

local packs = roblox.deserializeModel(fs.readFile(process.args[1]))[1]
local art = roblox.Instance.new("Folder")
art.Name = "Art"

local function copy(source, name)
	local model = roblox.Instance.new("Model")
	model.Name = name
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	local parts = {}
	for _, part in source:GetDescendants() do
		if part:IsA("MeshPart") then
			-- The packs keep every part upright, so its size is its bounding box.
			assert((part.CFrame.Rotation.LookVector - Vector3.new(0, 0, -1)).Magnitude < 0.01, name .. " is turned")
			low, high = low:Min(part.CFrame.Position - part.Size / 2), high:Max(part.CFrame.Position + part.Size / 2)
			table.insert(parts, part:Clone())
		end
	end
	assert(#parts > 0, name .. " has no meshes")
	local base = Vector3.new((low.X + high.X) / 2, low.Y, (low.Z + high.Z) / 2)
	for _, part in parts do
		part.CFrame = CFrame.new(part.CFrame.Position - base)
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Parent = model
	end
	return model
end

for zone, groups in PICKS do
	local zoneFolder = roblox.Instance.new("Folder")
	zoneFolder.Name = zone
	for group, picks in groups do
		local folder = roblox.Instance.new("Folder")
		folder.Name = group
		for name, source in picks do
			copy(assert(packs:FindFirstChild(source, true), "The packs have no " .. source), name).Parent = folder
		end
		folder.Parent = zoneFolder
	end
	zoneFolder.Parent = art
end
fs.writeFile("assets/Art.rbxm", roblox.serializeModel({ art }))
print("saved assets/Art.rbxm")
