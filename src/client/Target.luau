-- Shows which enemy the player has just clicked: a circle around its feet, and an arrow on the ground that points at it.
-- They blink for a moment and are gone again.
local RunService = game:GetService("RunService")

local Theme = require(script.Parent.Theme)

local SECONDS, BLINKS = 1, 3
local PIECES = 24 -- straight pieces that make the circle
local ABOVE = 0.2 -- over the ground, so it does not flicker with it
local THICK = Vector3.new(0.35, 0.12)

local Target = {}
local folder
local marked -- { body, time, circle = parts, arrow = parts }

local function bar(length)
	local part = Instance.new("Part")
	part.Name = "TargetMark"
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Material = Enum.Material.Neon
	part.Color = Theme.Gold
	part.Size = Vector3.new(THICK.X, THICK.Y, length)
	part.Parent = folder
	return part
end

local function clear()
	if marked then
		for _, list in { marked.circle, marked.arrow } do
			for _, part in list do
				part:Destroy()
			end
		end
		marked = nil
	end
end

local function radiusOf(body)
	return body.Size.X / 2 + 1.2
end

-- Lays everything around the feet of the enemy, wherever it is now. The arrow is on the side of the camera.
local function place()
	local body = marked.body
	local feet = body.Position - Vector3.new(0, body.Size.Y / 2 - ABOVE, 0)
	local radius = radiusOf(body)
	for index, part in marked.circle do
		part.CFrame = CFrame.new(feet) * CFrame.Angles(0, index / PIECES * 2 * math.pi, 0) * CFrame.new(radius, 0, 0)
	end
	local camera = workspace.CurrentCamera
	local towards = if camera then (camera.CFrame.Position - feet) * Vector3.new(1, 0, 1) else Vector3.zAxis
	towards = if towards.Magnitude > 0.1 then towards.Unit else Vector3.zAxis
	-- The tip is just outside the circle, and forward is towards the enemy.
	local tip = CFrame.lookAt(feet + towards * (radius + 0.6), feet)
	local shaft, left, right = table.unpack(marked.arrow)
	shaft.CFrame = tip * CFrame.new(0, 0, shaft.Size.Z / 2)
	left.CFrame = tip * CFrame.Angles(0, math.rad(40), 0) * CFrame.new(0, 0, left.Size.Z / 2)
	right.CFrame = tip * CFrame.Angles(0, -math.rad(40), 0) * CFrame.new(0, 0, right.Size.Z / 2)
end

function Target.show(body)
	clear()
	local radius = radiusOf(body)
	marked = { body = body, time = 0, circle = {}, arrow = {} }
	for index = 1, PIECES do
		marked.circle[index] = bar(2 * math.pi * radius / PIECES + 0.1)
	end
	local long = 1.6 + radius * 0.4
	for index, length in { long, long * 0.6, long * 0.6 } do
		marked.arrow[index] = bar(length)
	end
	place()
end

local function step(delta)
	if not marked then
		return
	end
	marked.time += delta
	if marked.time >= SECONDS or not marked.body.Parent then
		clear()
		return
	end
	place()
	-- On first, then off, as often as it blinks.
	local on = marked.time / SECONDS * BLINKS % 1 < 0.6
	for _, list in { marked.circle, marked.arrow } do
		for _, part in list do
			part.Transparency = if on then 0 else 1
		end
	end
end

-- Listens for clicks of this player on an enemy.
local function watch(body)
	local function check(item)
		if item:IsA("ClickDetector") then
			item.MouseClick:Connect(function()
				Target.show(body)
			end)
		end
	end
	body.ChildAdded:Connect(check)
	for _, item in body:GetChildren() do
		check(item)
	end
end

function Target.start()
	folder = Instance.new("Folder")
	folder.Name = "TargetMarks"
	folder.Parent = workspace
	task.spawn(function()
		local mobs = workspace:WaitForChild("Mobs")
		mobs.ChildAdded:Connect(watch)
		for _, body in mobs:GetChildren() do
			watch(body)
		end
	end)
	RunService.RenderStepped:Connect(step)
end

return Target
