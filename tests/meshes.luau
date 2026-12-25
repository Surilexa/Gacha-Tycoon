-- Stands in for the models that the 3D importer makes from the files that tools/wardrobe/export.py writes: parts with the same names, sizes
-- and places, but without the shapes. turned = the importer turned everything halfway around, and moved it.
return function(roblox, pieces, turned)
	local world = if turned then roblox.CFrame.new(30, 5, -12) * roblox.CFrame.Angles(0, math.rad(180), 0) else roblox.CFrame.new()
	local models = {}
	for _, file in { "GG_Hair1", "GG_Clothes1" } do
		local model = roblox.Instance.new("Model")
		model.Name = file
		local function add(name, size, at)
			local part = roblox.Instance.new("MeshPart")
			part.Name, part.Size, part.CFrame, part.Anchored = name, size, world * roblox.CFrame.new(at), true
			part.Parent = model
		end
		add("GG_Middle", roblox.Vector3.one * 0.4, roblox.Vector3.new(-6, 0, 0))
		add("GG_Right", roblox.Vector3.one * 0.4, roblox.Vector3.new(-4, 0, 0))
		add("GG_Up", roblox.Vector3.one * 0.4, roblox.Vector3.new(-6, 2, 0))
		for id, entries in pieces do
			for _, entry in if (id:sub(1, 5) == "Hair_") == (file == "GG_Hair1") then entries else {} do
				add(entry.Mesh, entry.Size, entry.Middle)
			end
		end
		table.insert(models, model)
	end
	return models
end
