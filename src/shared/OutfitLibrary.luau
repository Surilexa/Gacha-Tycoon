-- Finds the meshes of the hairstyles and clothes. They are made outside of Studio by tools/wardrobe/export.py and come into the place
-- with the 3D importer, from the files assets/GG_Hair1.glb, assets/GG_Clothes1.glb and so on. A piece whose meshes are not in the
-- place is left out of the shop, the chests and the outfit menu.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PIECES = require(script.Parent.OutfitMeshes)
local FOLDER = "OutfitMeshes"

local OutfitLibrary = {}
local complete = {} -- [piece id] = true once all of its meshes were found
local known = {} -- [mesh name] = { part, turn = how the importer turned it, bones, at = where the first bone is on the part }
local seen, looked = 0, -1 -- how much was in the folder when it was last read, and when that was last checked

-- The importer may turn everything. Three marks in every file show how: one in the middle, one to the right and one above. It may
-- also put every mesh into a model of its own, which then has the name.
local function read(model)
	local parts = {}
	for _, part in model:GetDescendants() do
		if part:IsA("MeshPart") then
			parts[part.Name] = part
			parts[part.Parent.Name] = parts[part.Parent.Name] or part
		end
	end
	local middle, right, up = parts.GG_Middle, parts.GG_Right, parts.GG_Up
	local world = CFrame.new()
	if middle and right and up then
		world = CFrame.fromMatrix(Vector3.zero, (right.CFrame.Position - middle.CFrame.Position).Unit, (up.CFrame.Position - middle.CFrame.Position).Unit)
	end
	-- What can swing has bones. The importer keeps them together in one place, and the first one is named after its mesh.
	local bones = {}
	for _, bone in model:GetDescendants() do
		if bone:IsA("Bone") and not bone.Parent:IsA("Bone") then
			bones[string.match(bone.Name, "^(.*)_Root$") or bone.Name] = bone
		end
	end
	for name, part in parts do
		local bone = bones[part.Name]
		local own = string.gsub(name, "^Test", "")
		if bone or not known[own] or not known[own].bones then
			known[own] = { part = part, turn = world:Inverse() * part.CFrame.Rotation, bones = bone, at = bone and part.CFrame:ToObjectSpace(bone.Parent.CFrame * bone.CFrame) }
		end
	end
end

local function refresh()
	if os.clock() - looked < 0.5 then
		return
	end
	looked = os.clock()
	local folder = ReplicatedStorage:FindFirstChild(FOLDER)
	local count = if folder then #folder:GetDescendants() else 0
	if count ~= seen then
		seen = count
		table.clear(known)
		for _, model in folder:GetChildren() do
			read(model)
		end
	end
end

local function found(entries)
	for _, entry in entries do
		if not known[entry.Mesh] then
			refresh()
			if not known[entry.Mesh] then
				return false
			end
		end
	end
	return true
end

-- The meshes of a piece as listed in OutfitMeshes, or nil for a piece that is built from blocks.
function OutfitLibrary.meshes(id)
	return PIECES[id]
end

-- Whether a piece can be shown.
function OutfitLibrary.ready(id)
	if PIECES[id] and not complete[id] then
		complete[id] = found(PIECES[id]) or nil
	end
	return PIECES[id] == nil or complete[id] == true
end

-- A new part for one of the meshes, this much bigger than usual along each side, and how it is turned.
function OutfitLibrary.copy(entry, stretch)
	local source = known[entry.Mesh]
	local part = source.part:Clone()
	local size = source.turn:VectorToObjectSpace(entry.Size * stretch)
	part.Size = Vector3.new(math.abs(size.X), math.abs(size.Y), math.abs(size.Z))
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	for _, joint in part:GetChildren() do
		if joint:IsA("JointInstance") or joint:IsA("Bone") then
			joint:Destroy()
		end
	end
	if source.bones then
		local grow = part.Size / source.part.Size
		local first, at = source.bones:Clone(), source.at
		first.CFrame = CFrame.new(at.X * grow.X, at.Y * grow.Y, at.Z * grow.Z) * at.Rotation
		for _, bone in first:GetDescendants() do
			bone.CFrame = CFrame.new(bone.CFrame.Position * grow) * bone.CFrame.Rotation
		end
		first.Parent = part
	end
	return part, source.turn
end

-- For the server when it starts: imported models stand in the Workspace, and go where every client can copy them.
function OutfitLibrary.collect()
	local folder = ReplicatedStorage:FindFirstChild(FOLDER)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = FOLDER
		folder.Parent = ReplicatedStorage
	end
	for _, mark in workspace:GetDescendants() do
		if mark.Name == "GG_Middle" then
			local model = mark.Parent
			while model.Parent and model.Parent ~= workspace do
				model = model.Parent
			end
			model.Parent = folder
			looked = -1
		end
	end
end

return OutfitLibrary
