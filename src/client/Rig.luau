-- Draws an animated model from ReplicatedStorage.Creatures: a monster or a companion.
-- Each model is a "Root" part on the ground, joint parts held by Motor6Ds, and blocks welded to the joints.
-- Its Idle, Walk, Attack, Leap and Ultimate attributes (none has all of them) hold a few poses per joint, which are blended here on every frame.
-- (Roblox only plays animations uploaded to the game's owner, so these work without uploading anything.)
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formulas = require(ReplicatedStorage.Shared.Formulas)

local ANIMATIONS = { "Idle", "Walk", "Attack", "Leap", "Ultimate" }

local Rig = {}
Rig.__index = Rig
local library = {} -- model name -> its animations, unpacked once

function Rig.template(name)
	local folder = ReplicatedStorage:FindFirstChild("Creatures")
	return folder and name and folder:FindFirstChild(name)
end

local function animations(template)
	local found = library[template.Name]
	if found then
		return found
	end
	found = {}
	for _, name in ANIMATIONS do
		local saved = template:GetAttribute(name)
		if not saved then
			continue
		end
		local data = HttpService:JSONDecode(saved)
		local joints = {}
		for joint, numbers in data.joints do
			local poses = {}
			for index = 1, #numbers, 6 do
				table.insert(poses, {
					turn = CFrame.Angles(numbers[index], numbers[index + 1], numbers[index + 2]),
					move = Vector3.new(numbers[index + 3], numbers[index + 4], numbers[index + 5]),
				})
			end
			joints[joint] = poses
		end
		found[name] = { length = data.length, frames = data.frames, joints = joints }
	end
	library[template.Name] = found
	return found
end

-- cycle turns the colours for repeated zone themes. Returns nil when there is no model by that name.
function Rig.new(name, scale, parent, cycle)
	local template = Rig.template(name)
	if not template then
		return nil
	end
	local model = template:Clone()
	model:ScaleTo(scale)
	if cycle and cycle > 0 then
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				part.Color = Formulas.tint(part.Color, cycle)
			end
		end
	end
	local joints = {}
	for _, motor in model:GetDescendants() do
		if motor:IsA("Motor6D") then
			joints[motor.Name] = { motor = motor, rest = motor.C0, pose = CFrame.identity }
		end
	end
	local self = setmetatable({
		model = model,
		root = model.Root,
		top = template:GetAttribute("Top") * scale,
		scale = scale,
		joints = joints,
		animations = animations(template),
		playing = "Idle",
		time = math.random() * 2,
	}, Rig)
	model.Parent = parent
	return self
end

-- Starts an animation from the beginning, unless it is already playing.
function Rig:play(name)
	if self.playing ~= name then
		self.playing = name
		self.time = 0
	end
end

-- Moves the model's feet to a frame and advances its animation. With at, a share from 0 to 1, it shows that moment of
-- the animation instead.
function Rig:step(delta, frame, at)
	local animation = self.animations[self.playing]
	self.time = if at then math.min(at, 0.999) * animation.length else (self.time + delta) % animation.length
	local position = self.time / animation.length * animation.frames
	local index = math.floor(position)
	local between = position - index
	-- Poses ease towards the animation, so changing from one to another never snaps.
	local ease = 1 - math.exp(-16 * delta)
	for name, joint in self.joints do
		local poses = animation.joints[name]
		local goal = CFrame.identity
		if poses then
			local from, to = poses[index % #poses + 1], poses[(index + 1) % #poses + 1]
			goal = from.turn:Lerp(to.turn, between) + from.move:Lerp(to.move, between) * self.scale
		end
		joint.pose = joint.pose:Lerp(goal, ease)
		joint.motor.C0 = joint.rest * joint.pose
	end
	self.root.CFrame = frame
end

function Rig:destroy()
	self.model:Destroy()
end

return Rig
