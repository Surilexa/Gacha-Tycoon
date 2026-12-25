-- Lets hair and everything else that has bones hang and swing, only on this screen. Each strand is a row of bones (see
-- tools/outfits/rig.py). It is pulled down, trails behind while its wearer moves, and lies on the body instead of going through it.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local FAR = 90 -- studs from the camera
local STEP = 1 / 60 -- seconds
local JUMP = 14 -- studs in one frame: a teleport, not walking
local FALL = 34 -- studs per second, every second
local KEEP = 0.90 -- how much of its speed a strand keeps each step
local CARRY = 0.72 -- how much of its wearer's movement a strand makes along with them
local HOLD = 0.20 -- how firmly the top of a strand keeps its shape. Further down it is looser
local WIND = 2.2

local Sway = {}
local seen = {} -- [Outfit folder] = { rigs, count, checked }

-- How far a body reaches to each side of the middle of its chest.
local function reach(character, folder)
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if not torso then
		return nil
	end
	local slim = folder:GetAttribute("Slim") == true
	return torso, torso.Size.X * (if slim then 0.34 else 0.52), torso.Size.Z * (if slim then 0.36 else 0.56), torso.Size.Y / 2 + 0.02
end

-- Everything about the strands of a part, which sits at this place on the head or the body. Nil when it has no bones.
function Sway.rig(part, place)
	local root = part:FindFirstChildOfClass("Bone")
	if not root then
		return nil
	end
	local rows = {}
	for _, first in root:GetChildren() do
		if first:IsA("Bone") then
			-- A whole tail of hair is thicker than a single strand.
			local row = { bones = {}, rest = {}, at = {}, was = {}, long = {}, side = {}, thick = if string.find(first.Name, "_T%d") then 0.2 else 0 }
			local bone, spot = first, place * root.CFrame
			while bone do
				table.insert(row.bones, bone)
				table.insert(row.rest, bone.CFrame)
				spot *= bone.CFrame
				table.insert(row.side, spot.Position)
				bone = bone:FindFirstChildOfClass("Bone")
			end
			for index = 2, #row.rest do
				row.long[index] = row.rest[index].Position.Magnitude
			end
			if #row.bones > 1 then
				table.insert(rows, row)
			end
		end
	end
	return { part = part, root = root.CFrame, rows = rows, time = 0, clock = math.random() * 10 }
end

-- The turn that brings one direction to another the short way.
local function align(from, to)
	local axis = from:Cross(to)
	local size = axis.Magnitude
	if size < 1e-6 then
		return CFrame.new()
	end
	return CFrame.fromAxisAngle(axis / size, math.atan2(size, from:Dot(to)))
end

-- Keeps a spot in front of the body, behind it or beside it, wherever the strand belongs.
local function outside(point, side, body, thick)
	local spot = body.frame:PointToObjectSpace(point)
	local beside = math.abs(side.X) > body.wide * 0.9 and math.abs(side.Z) < body.deep
	local wide = if beside then body.wide else body.wide * 1.9 -- in front and behind, the arms count too
	if spot.Y > body.top or spot.Y < -3.2 or math.abs(spot.X) >= wide then
		return point
	end
	local edge = (body.deep + thick) * (1 - math.abs(spot.X / wide) ^ 5) ^ (1 / 5)
	local x, z = spot.X, spot.Z
	if beside then
		if math.abs(z) < edge then
			x = math.sign(side.X) * body.wide
		end
	elseif side.Z < 0 then
		z = math.min(z, -edge)
	else
		z = math.max(z, edge)
	end
	return if x == spot.X and z == spot.Z then point else body.frame:PointToWorldSpace(Vector3.new(x, spot.Y, z))
end

local function rest(rig, frame)
	for _, row in rig.rows do
		local world = frame
		for index, own in row.rest do
			world *= own
			row.at[index], row.was[index] = world.Position, world.Position
		end
	end
end

-- Moves the strands on by delta seconds. frame is where the part is now, and body is { frame, wide, deep, top } or nil.
function Sway.move(rig, delta, frame, body)
	local top = frame * rig.root
	local shift = if rig.last then top.Position - rig.last else Vector3.zero
	if not rig.last or shift.Magnitude > JUMP or delta > 0.3 then
		rest(rig, top)
		shift = Vector3.zero
	end
	rig.last = top.Position
	rig.time += delta
	rig.clock += delta
	local steps = math.min(math.floor(rig.time / STEP), 4)
	rig.time = if steps == 4 then 0 else rig.time - steps * STEP
	local carried = shift * CARRY
	local wind = Vector3.new(math.sin(rig.clock * 0.9), 0, math.sin(rig.clock * 1.3 + 1)) * WIND
	local pull = (Vector3.new(0, -FALL, 0) + wind) * STEP * STEP
	for _, row in rig.rows do
		local at, was = row.at, row.was
		for index = 2, #at do
			at[index] += carried
			was[index] += carried
		end
		for _ = 1, steps do
			local world = top * row.rest[1]
			at[1] = world.Position
			for index = 2, #at do
				local goal = world:PointToWorldSpace(row.rest[index].Position)
				local now = at[index]
				local spot = now + (now - was[index]) * KEEP + pull
				spot += (goal - spot) * (HOLD / (index - 1))
				if body then
					spot = outside(spot, row.side[index], body, row.thick)
				end
				local way = spot - at[index - 1]
				spot = at[index - 1] + way * (row.long[index] / math.max(way.Magnitude, 1e-4))
				was[index], at[index] = now, spot
				world = align(goal - world.Position, spot - at[index - 1]) * world.Rotation + spot
			end
		end
	end
end

-- Turns the bones to where the strands are.
function Sway.pose(rig, frame)
	local top = frame * rig.root
	for _, row in rig.rows do
		local world = top
		row.at[1] = (top * row.rest[1]).Position
		for index = 1, #row.bones - 1 do
			local still = world * row.rest[index]
			local spot = row.at[index]
			local turned = align(still:VectorToWorldSpace(row.rest[index + 1].Position), row.at[index + 1] - spot) * still.Rotation + spot
			row.bones[index].Transform = still:ToObjectSpace(turned)
			world = turned
		end
	end
end

local function step(delta)
	local eye, now = workspace.CurrentCamera.CFrame.Position, os.clock()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local folder = character and character:FindFirstChild("Outfit")
		local head = folder and character:FindFirstChild("Head")
		if head and (head.Position - eye).Magnitude < FAR then
			local own = seen[folder]
			if not own or now > own.checked then
				local count = #folder:GetDescendants()
				if not own or own.count ~= count then
					own = { rigs = {}, count = count }
					seen[folder] = own
					for _, part in folder:GetChildren() do
						local weld = part:IsA("MeshPart") and part:FindFirstChildOfClass("Weld")
						local rig = weld and Sway.rig(part, weld.C0)
						if rig then
							table.insert(own.rigs, rig)
						end
					end
				end
				own.checked = now + 1
			end
			if #own.rigs > 0 then
				local torso, wide, deep, top = reach(character, folder)
				local body = torso and { frame = torso.CFrame, wide = wide, deep = deep, top = top }
				for _, rig in own.rigs do
					if rig.part.Parent == folder then
						Sway.move(rig, delta, rig.part.CFrame, body)
						Sway.pose(rig, rig.part.CFrame)
					end
				end
			end
		end
	end
	for folder in seen do
		if not folder:IsDescendantOf(workspace) then
			seen[folder] = nil
		end
	end
end

function Sway.start()
	RunService.RenderStepped:Connect(step)
end

return Sway
