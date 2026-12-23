-- Shared tools for building companions out of smooth blocks. See tests/build-pirate.luau and tests/build-fighters.luau.
-- A character uses the same layout as the stud creatures (tests/pick-stud.luau): a "Root" part on the ground, joint
-- parts moved by Motor6Ds, and blocks welded to the joints. Animations are attributes holding a few poses each.
-- Everything faces -Z, stands about 6 studs tall, and has its right hand at +X.
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local Vector3, CFrame, Color3, Instance, Enum = roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Instance, roblox.Enum

local Character = {}
Character.__index = Character

function Character.hex(text)
	return Color3.fromRGB(tonumber(text:sub(1, 2), 16), tonumber(text:sub(3, 4), 16), tonumber(text:sub(5, 6), 16))
end

function Character.new(name)
	local model = Instance.new("Model")
	model.Name = name
	local self = setmetatable({ model = model, joints = {}, count = 0 }, Character)
	self:joint("Root", nil, 0, 0, 0)
	return self
end

local function finish(part)
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	-- Characters are smooth, so they stand out from the studded monsters and scenery.
	part.Material = Enum.Material.SmoothPlastic
	for _, side in { "Top", "Bottom", "Left", "Right", "Front", "Back" } do
		part[side .. "Surface"] = Enum.SurfaceType.Smooth
	end
end

-- A pivot, in studs from the ground.
function Character:joint(name, parent, x, y, z)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.Transparency = 1
	part.CFrame = CFrame.new(x, y, z)
	finish(part)
	part.Anchored = parent == nil
	part.Parent = self.model
	self.joints[name] = { part = part, at = Vector3.new(x, y, z) }
	if parent then
		local motor = Instance.new("Motor6D")
		motor.Name = name
		motor.Part0 = self.joints[parent].part
		motor.Part1 = part
		motor.C0 = CFrame.new(self.joints[name].at - self.joints[parent].at)
		motor.Parent = part
	end
end

-- One block: joint, name, size, position, colour, and optionally degrees to turn it and how it looks:
-- "neon", "wedge" or "ball".
function Character:add(to, name, sx, sy, sz, x, y, z, color, turn, look)
	local part = Instance.new(if look == "wedge" then "WedgePart" else "Part")
	part.Name = name
	part.Size = Vector3.new(sx, sy, sz)
	part.Color = color
	local frame = CFrame.new(x, y, z)
	if turn then
		frame *= CFrame.Angles(math.rad(turn[1]), math.rad(turn[2]), math.rad(turn[3]))
	end
	part.CFrame = frame
	finish(part)
	if look == "neon" then
		part.Material = Enum.Material.Neon
	elseif look == "ball" then
		part.Shape = Enum.PartType.Ball
	end
	part.Parent = self.model
	local weld = Instance.new("Weld")
	weld.Part0 = self.joints[to].part
	weld.Part1 = part
	weld.C0 = CFrame.new(-self.joints[to].at) * frame
	weld.Parent = part
	self.count += 1
	return part
end

-- The same block on both sides, mirrored.
function Character:both(right, left, name, sx, sy, sz, x, y, z, color, turn, look)
	self:add(right, name, sx, sy, sz, x, y, z, color, turn, look)
	self:add(left, name, sx, sy, sz, -x, y, z, color, turn and { turn[1], -turn[2], -turn[3] }, look)
end

-- pose(t) returns { joint = { turn x, y, z in degrees, then move x, y, z } } for t from 0 to 1.
function Character:record(name, length, frames, pose)
	local tracks = {}
	for frame = 0, frames - 1 do
		for joint, values in pose(frame / frames) do
			local track = tracks[joint] or {}
			tracks[joint] = track
			for index = 1, 6 do
				local value = values[index] or 0
				table.insert(track, math.round((if index <= 3 then math.rad(value) else value) * 1000) / 1000)
			end
		end
	end
	for joint, track in tracks do
		assert(self.joints[joint] and #track == frames * 6, joint .. " is missing from some poses of " .. name)
	end
	self.model:SetAttribute(name, serde.encode("json", { length = length, frames = frames, joints = tracks }))
end

-- Records an animation from a few key poses: { { time, pose }, ... }. Times run from 0 to 1, and it loops.
-- A joint left out of a key stays as it was in base. extra(t) can move more joints.
function Character:keys(name, length, frames, base, keys, extra)
	local function value(key, joint, index)
		local values = key[2][joint] or base[joint]
		return values and values[index] or 0
	end
	local names = {}
	for joint in base do
		names[joint] = true
	end
	for _, key in keys do
		for joint in key[2] do
			names[joint] = true
		end
	end
	self:record(name, length, frames, function(t)
		local from, to = keys[#keys], keys[1]
		local start, finishAt = from[1] - 1, to[1]
		for index, key in keys do
			if key[1] <= t then
				from, to = key, keys[index + 1] or keys[1]
				start, finishAt = key[1], if keys[index + 1] then to[1] else to[1] + 1
			end
		end
		local along = if finishAt > start then (t - start) / (finishAt - start) else 0
		along = along * along * (3 - 2 * along)
		local pose = {}
		for joint in names do
			local values = {}
			for index = 1, 6 do
				local a, b = value(from, joint, index), value(to, joint, index)
				values[index] = a + (b - a) * along
			end
			pose[joint] = values
		end
		if extra then
			for joint, values in extra(t) do
				pose[joint] = values
			end
		end
		return pose
	end)
end

function Character:finish(top)
	self.model:SetAttribute("Top", top)
	self.model.PrimaryPart = self.joints.Root.part
	local joints = 0
	for _ in self.joints do
		joints += 1
	end
	print(self.model.Name .. ": " .. self.count .. " blocks, " .. joints - 1 .. " joints")
	return self.model
end

return Character
