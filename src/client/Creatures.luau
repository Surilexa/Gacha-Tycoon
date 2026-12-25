-- Draws the monsters on this player's screen: they walk about, face whoever is fighting them and attack.
-- The server only slides an invisible box around and names its model. Models exist only while they are near.
local RunService = game:GetService("RunService")

local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)
local Debuffs = require(script.Parent.Debuffs)
local Followers = require(script.Parent.Followers)
local Pace = require(script.Parent.Pace)
local Rig = require(script.Parent.Rig)

local SHOW_DISTANCE = 150
local HIDE_DISTANCE = 165
-- Past this distance a monster moves on every third frame.
local SMOOTH_DISTANCE = 70

local Creatures = {}
local shown = {}
local folder
local frame = 0

local function add(body)
	if body:GetAttribute("Model") and not shown[body] then
		shown[body] = { last = body.Position, heading = math.random() * math.pi * 2, speed = 0, wait = 0, offset = math.random(0, 2) }
		Debuffs.watch(body)
	end
end

local function hide(state)
	if state.rig then
		state.rig:destroy()
		state.rig = nil
	end
end

-- Turns from one angle towards another the short way round.
local function turnTowards(from, to, alpha)
	return from + ((to - from + math.pi) % (2 * math.pi) - math.pi) * alpha
end

local function step(delta)
	frame += 1
	local camera = workspace.CurrentCamera
	local eye = camera and camera.CFrame.Position
	for body, state in shown do
		local position = body.Position
		local distance = if eye then (position - eye).Magnitude else 0
		if distance > (if state.rig then HIDE_DISTANCE else SHOW_DISTANCE) then
			hide(state)
			state.last = position
			continue
		end
		state.wait += delta
		if state.rig and distance > SMOOTH_DISTANCE and (frame + state.offset) % 3 ~= 0 then
			continue
		end
		local passed = math.max(state.wait, 1e-3)
		state.wait = 0
		if not state.rig then
			state.rig = Rig.new(body:GetAttribute("Model"), body.Size.X / GameConfig.CreatureSpan, folder, body:GetAttribute("Cycle"))
			if not state.rig then
				shown[body] = nil
				continue
			end
		end
		local moved = (position - state.last) * Vector3.new(1, 0, 1)
		state.last = position
		state.speed += (moved.Magnitude / passed - state.speed) * (1 - math.exp(-8 * passed))
		local enemy = Followers.attackerOf(body.Name)
		local walking = state.speed > 0.8
		local direction = if enemy then (enemy - position) * Vector3.new(1, 0, 1) elseif walking then moved else Vector3.zero
		if direction.Magnitude > 1e-3 then
			state.heading = turnTowards(state.heading, math.atan2(-direction.X, -direction.Z), 1 - math.exp(-7 * passed))
		end
		state.rig:play(if enemy then "Attack" elseif walking then "Walk" else "Idle")
		state.rig:step(passed * Pace.share(), CFrame.new(position - Vector3.new(0, body.Size.Y / 2, 0)) * CFrame.Angles(0, state.heading, 0))
	end
end

function Creatures.start()
	folder = Instance.new("Folder")
	folder.Name = "CreatureModels"
	folder.Parent = workspace
	task.spawn(function()
		local mobs = workspace:WaitForChild("Mobs")
		mobs.ChildAdded:Connect(add)
		mobs.ChildRemoved:Connect(function(body)
			if shown[body] then
				hide(shown[body])
				shown[body] = nil
			end
		end)
		for _, body in mobs:GetChildren() do
			add(body)
		end
	end)
	RunService.RenderStepped:Connect(step)
end

return Creatures
