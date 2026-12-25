-- The characters in the menus. They turn around slowly, and rest a little at the front, as that is where most of what they wear is.
-- Players can take over: drag to spin, and in the enlarged view also zoom in and move up and down.
local UserInputService = game:GetService("UserInputService")

local FRONT = 0.25 -- the angle that shows a character best
local AWAY = 13.4 -- studs from the camera to the character
local LAP = 17 -- seconds for one turn
local REST = 6 -- seconds after the player let go until it turns by itself again
local MOST = 4 -- how far one can zoom in
local TALL = 2 * AWAY * math.tan(math.rad(15)) -- studs that fit into the view from top to bottom
local LARGE = 1.15 -- how many times farther away the enlarged one stands
local LIFT = 0.35 -- how many studs higher it stands, to leave room for the buttons under it

local Spin = {}
local shown = {} -- { viewport, camera, root, added, large = whether it is the enlarged one }
local angle, zoom, height = FRONT, 1, 0
local drag -- { input, x, y, large, tall = pixels } while the player holds the character
local touched, last = -math.huge, 0

local function place(entry)
	local away, up = AWAY, 0.25
	if entry.large then
		away, up = AWAY * LARGE / zoom, 0.25 + height - LIFT / zoom
	end
	local side = Vector3.new(math.sin(angle), 0, -math.cos(angle)) * away
	entry.camera.CFrame = entry.root * CFrame.lookAt(side + Vector3.new(0, up + 1.15 * away / AWAY, 0), Vector3.new(0, up, 0))
end

-- Shows a character in this viewport from now on. root is where it stands.
function Spin.add(viewport, camera, root, large)
	local entry = { viewport = viewport, camera = camera, root = root, added = os.clock(), large = large }
	table.insert(shown, entry)
	place(entry)
end

function Spin.reset()
	angle, zoom, height = FRONT, 1, 0
	touched = -math.huge
end

local function limit()
	local most = 3.2 * (1 - 1 / zoom)
	height = math.clamp(height, -most, most)
end

-- Makes the enlarged character this many times bigger.
function Spin.zoom(times)
	zoom = math.clamp(zoom * times, 1, MOST)
	touched = os.clock()
	limit()
end

-- Lets the player drag the character with this button, which lies over its viewport.
function Spin.handle(button, large)
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			drag = { input = input, x = input.Position.X, y = input.Position.Y, large = large, tall = math.max(button.AbsoluteSize.Y, 1) }
		end
	end)
	if large then
		local before = 1
		button.TouchPinch:Connect(function(_, scale, _, state)
			drag = nil
			if state == Enum.UserInputState.Begin then
				before = 1
			end
			Spin.zoom(scale / before)
			before = scale
		end)
	end
end

UserInputService.InputChanged:Connect(function(input)
	local mouse = input.UserInputType == Enum.UserInputType.MouseMovement
	if not drag or not (input == drag.input or mouse and drag.input.UserInputType == Enum.UserInputType.MouseButton1) then
		return
	end
	local x, y = input.Position.X - drag.x, input.Position.Y - drag.y
	drag.x, drag.y = input.Position.X, input.Position.Y
	angle += x * 0.011 / (if drag.large then math.sqrt(zoom) else 1)
	if drag.large then
		height += y / drag.tall * TALL * LARGE / zoom
		limit()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if drag and (input == drag.input or input.UserInputType == drag.input.UserInputType) then
		drag, touched = nil, os.clock()
	end
end)

-- Runs every frame.
function Spin.step(now)
	local passed = math.min(now - last, 0.1)
	last = now
	if not drag and now - touched > REST and zoom == 1 then
		angle += passed * 2 * math.pi / LAP * 1.25 * (1 - 0.6 * math.cos(angle - FRONT))
	end
	for index = #shown, 1, -1 do
		local entry = shown[index]
		if entry.viewport.Parent then
			place(entry)
		elseif now - entry.added > 5 then
			table.remove(shown, index)
		end
	end
end

return Spin
