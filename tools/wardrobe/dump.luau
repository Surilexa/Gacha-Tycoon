-- Writes the shapes of the clothes in the shelves next to this file as JSON, for build.py. Run: lune run dump <out.json> <shelf>...
local fs, luau, process, roblox, serde = require("@lune/fs"), require("@lune/luau"), require("@lune/process"), require("@lune/roblox"), require("@lune/serde")
local folder = process.args[1]
local loaded = {}
local function load(name)
	if not loaded[name] then
		loaded[name] = luau.load(luau.compile(fs.readFile(folder .. "/" .. name .. ".luau")), {
			debugName = name,
			environment = {
				Color3 = roblox.Color3, Vector3 = roblox.Vector3, CFrame = roblox.CFrame, require = load,
				script = { Parent = setmetatable({}, { __index = function(_, key) return key end }) },
			},
			injectGlobals = true,
		})()
	end
	return loaded[name]
end
local Tailor = load("Tailor")

-- Colours, places and lists as plain numbers.
local function plain(value)
	local kind = typeof(value)
	if kind == "Color3" then
		return { value.R, value.G, value.B }
	elseif kind == "Vector3" then
		return { value.X, value.Y, value.Z }
	elseif kind == "CFrame" then
		return { value:GetComponents() }
	elseif kind == "table" then
		local result = {}
		for key, inner in value do
			result[key] = plain(inner)
		end
		return if next(result) == nil then nil else result
	end
	return value
end

local out = {}
for index = 3, #process.args do
	local shelf = load(process.args[index])
	for id, drawings in shelf.Clothes do
		local parts = {}
		for name, drawing in drawings do
			if name == "Covers" or name == "Swing" then
				continue
			end
			local double = not (name == "Head" or string.find(name, "Torso") or (name == "Hand" and string.sub(id, 1, 4) == "Hand"))
			for _, side in if double then { 1, -1 } else { 0 } do
				table.insert(parts, { part = name, side = side, list = plain(Tailor.draw(name, side, drawing)) or {} })
			end
		end
		out[id] = { parts = parts, covers = drawings.Covers }
	end
end
fs.writeFile(process.args[2], serde.encode("json", out))
