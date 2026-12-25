-- The characters in the menus. They stand still until the player drags them around or presses one of the round arrows under them. In the
-- enlarged view the player can also zoom in and move up and down.
local UserInputService = game:GetService("UserInputService")

local FRONT = 0.25 -- the angle that shows a character best
local AWAY = 13.4 -- studs from the camera to the character
local PRESS = math.rad(45) -- how far one press on an arrow turns it
local ARROWS = 0.8 -- how far down the view the arrows begin
local MOST = 4 -- how far one can zoom in
local TALL = 2 * AWAY * math.tan(math.rad(15)) -- studs that fit into the view from top to bottom
local LARGE = 1.15 -- how many times farther away the enlarged one stands
local LIFT = 0.35 -- how many studs higher it stands, to leave room for the buttons under it

local Spin = {}
local shown = {} -- { viewport, camera, root, added, large = whether it is the enlarged one }
local angle, zoom, height = FRONT, 1, 0
local drag -- { input, x, y, large, tall = pixels } while the player holds the character
local still = 0 -- how far it still has to turn after a press on an arrow
local last = 0

local function place(entry)
	local away, up = AWAY * entry.far, 0.25
	if entry.large then
		away, up = AWAY * LARGE / zoom, 0.25 + height - LIFT / zoom
	end
	local side = Vector3.new(math.sin(angle), 0, -math.cos(angle)) * away
	entry.camera.CFrame = entry.root * CFrame.lookAt(side + Vector3.new(0, up + 1.15 * away / AWAY, 0), Vector3.new(0, up, 0))
end

-- Shows a character in this viewport from now on. root is where it stands. far is how many times farther away than usual, so that what
-- floats beside it is seen too.
function Spin.add(viewport, camera, root, large, far)
	local entry = { viewport = viewport, camera = camera, root = root, added = os.clock(), large = large, far = far }
	table.insert(shown, entry)
	place(entry)
end

function Spin.reset()
	angle, zoom, height, still = FRONT, 1, 0, 0
end

local function limit()
	local most = 3.2 * (1 - 1 / zoom)
	height = math.clamp(height, -most, most)
end

-- Makes the enlarged character this many times bigger.
function Spin.zoom(times)
	zoom = math.clamp(zoom * times, 1, MOST)
	limit()
end

-- Turns the character a little to this side, 1 or -1.
function Spin.turn(side)
	still += side * PRESS
end

-- Lets the player drag the character with this button, which lies over its viewport.
function Spin.handle(button, large)
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			local corner, room = button.AbsolutePosition, button.AbsoluteSize
			local low = not large and input.Position.Y - corner.Y > room.Y * ARROWS
			drag = {
				input = input, x = input.Position.X, y = input.Position.Y, large = large, tall = math.max(room.Y, 1), way = 0,
				arrow = if low then (if input.Position.X > corner.X + room.X / 2 then 1 else -1) else nil,
			}
			still = 0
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
	drag.way += math.abs(x)
	angle += x * 0.011 / (if drag.large then math.sqrt(zoom) else 1)
	if drag.large then
		height += y / drag.tall * TALL * LARGE / zoom
		limit()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if drag and (input == drag.input or input.UserInputType == drag.input.UserInputType) then
		if drag.arrow and drag.way < 5 then
			Spin.turn(drag.arrow)
		end
		drag = nil
	end
end)

-- Runs every frame.
function Spin.step(now)
	local passed = math.min(now - last, 0.1)
	last = now
	local part = still * math.min(passed * 9, 1)
	angle, still = angle + part, still - part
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
