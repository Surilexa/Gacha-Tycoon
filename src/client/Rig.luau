-- Draws an animated model from ReplicatedStorage.Creatures: a monster or a companion.
-- Each model is a "Root" part on the ground, joint parts held by Motor6Ds, and blocks welded to the joints.
-- Its Idle, Walk, Attack, Leap and Ultimate attributes (none has all of them) hold a few poses per joint, which are blended here on every frame.
-- (Roblox only plays animations uploaded to the game's owner, so these work without uploading anything.)
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formulas = require(ReplicatedStorage.Shared.Formulas)

local ANIMATIONS = { "Idle", "Walk", "Attack", "Leap", "Ultimate" }

local WINGS = { WingL = true, WingR = true, TipL = true, TipR = true }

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
	-- What is welded to a joint called "Mount" is something they ride. It is only there while they do not fight.
	local mount, thrown = {}, {}
	for _, weld in model:GetDescendants() do
		if weld:IsA("Weld") and weld.Part0 and weld.Part0.Name == "Mount" then
			table.insert(mount, weld.Part1)
		elseif weld:IsA("Weld") and weld.Part0 and weld.Part0.Name == "Thrown" then
			table.insert(thrown, weld.Part1)
		end
	end
	local self = setmetatable({
		mount = mount,
		thrown = thrown,
		holding = true,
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

-- Makes the model another size, also while it is shown.
function Rig:resize(scale)
	local by = scale / self.scale
	self.model:ScaleTo(scale)
	self.top *= by
	self.scale = scale
	for _, joint in self.joints do
		local rest = joint.rest
		joint.rest = CFrame.new(rest.X * by, rest.Y * by, rest.Z * by) * rest.Rotation
	end
end

-- Shows or hides the weapon that a hero throws: what is welded to a joint called "Thrown".
function Rig:hold(holding)
	if self.holding ~= holding then
		self.holding = holding
		for _, part in self.thrown do
			part.Transparency = if holding then 0 else 1
		end
	end
end

-- Starts an animation from the beginning, unless it is already playing.
function Rig:play(name)
	if self.playing ~= name then
		self.playing = name
		self.time = 0
		for _, part in self.mount do
			part.Transparency = if name == "Attack" or name == "Leap" then 1 else 0
		end
	end
end

-- Moves the model's feet to a frame and advances its animation. With at, a share from 0 to 1, it shows that moment of
-- the animation instead. With flying, the name of another animation, the wings go on beating as they do in that one.
function Rig:step(delta, frame, at, flying)
	local animation = self.animations[self.playing]
	self.time = if at then math.min(at, 0.999) * animation.length else (self.time + delta) % animation.length
	local position = self.time / animation.length * animation.frames
	local index = math.floor(position)
	local between = position - index
	-- Poses ease towards the animation, so changing from one to another never snaps.
	local ease = 1 - math.exp(-16 * delta)
	local beat = if flying then self.animations[flying] else nil
	local beatIndex, beatBetween = 0, 0
	if beat then
		self.beating = ((self.beating or 0) + delta) % beat.length
		beatIndex, beatBetween = math.modf(self.beating / beat.length * beat.frames)
	end
	for name, joint in self.joints do
		local wing = beat and WINGS[name]
		local poses = (if wing then beat else animation).joints[name]
		local index, between = if wing then beatIndex else index, if wing then beatBetween else between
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
