-- Finds the zones, or builds round arenas joined by short passages when the map has none.
-- To use your own map, add a folder named "Zones" to Workspace holding flat parts named Zone1 to Zone5.
-- Mobs spawn in a circle that fits each part and get stronger towards its positive X end.

local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)
local Scenery = require(script.Parent.Scenery)

local RADIUS = 65
local THICKNESS = 4
local PASSAGE_LENGTH = 24
local PASSAGE_WIDTH = 20
local WALL_HEIGHT = 24
local WALL_PIECES = 36

local World = {}
local areas = {}

local function part(parent, name, size, frame, color)
	local instance = Instance.new("Part")
	instance.Name = name
	instance.Anchored = true
	instance.Size = size
	instance.CFrame = frame
	instance.Color = color
	instance.Material = Enum.Material.SmoothPlastic
	instance.TopSurface = Enum.SurfaceType.Smooth
	instance.Parent = parent
	return instance
end

-- A ring of short walls, open where a passage meets the arena. Hidden when scenery marks the edge instead.
local function ring(parent, center, color, hidden, openLeft, openRight)
	local length = 2 * RADIUS * math.tan(math.pi / WALL_PIECES) + 1
	for index = 1, WALL_PIECES do
		local angle = (index - 0.5) / WALL_PIECES * 2 * math.pi
		local x, z = math.cos(angle) * RADIUS, math.sin(angle) * RADIUS
		local open = math.abs(z) < PASSAGE_WIDTH / 2 and (if x > 0 then openRight else openLeft)
		if not open then
			local frame = CFrame.new(center + Vector3.new(x, WALL_HEIGHT / 2, z)) * CFrame.Angles(0, -angle, 0)
			local wall = part(parent, "Wall", Vector3.new(2, WALL_HEIGHT, length), frame, color)
			wall.Transparency = if hidden then 1 else 0
		end
	end
end

local function build()
	local folder = Instance.new("Folder")
	folder.Name = "Zones"
	local scenery = Instance.new("Folder")
	scenery.Name = "ZoneWalls"

	for index, zone in GameConfig.Zones do
		local center = Vector3.new((index - 1) * (2 * RADIUS + PASSAGE_LENGTH), 0, 0)
		local area = part(folder, "Zone" .. index, Vector3.new(2 * RADIUS, THICKNESS, 2 * RADIUS), CFrame.new(center), zone.Color)
		area.Transparency = 1
		area.CanCollide = false
		area.CanQuery = false

		local dressed = Scenery.has(index)
		local wallColor = zone.Color:Lerp(Color3.new(0, 0, 0), 0.4)
		ring(scenery, center, wallColor, dressed, index > 1, index < #GameConfig.Zones)
		Scenery.round("Floor", center + Vector3.new(0, THICKNESS / 2, 0), RADIUS + 2, THICKNESS, zone.Color, scenery, true)
		if dressed then
			Scenery.dress(index, center + Vector3.new(0, THICKNESS / 2, 0), RADIUS, PASSAGE_LENGTH, scenery)
		end

		if index > 1 then
			local middle = center - Vector3.new(RADIUS + PASSAGE_LENGTH / 2, 0, 0)
			-- Slightly lower and longer than the gap, so it tucks under both round floors.
			local passage = part(scenery, "Passage", Vector3.new(PASSAGE_LENGTH + 6, THICKNESS, PASSAGE_WIDTH + 2), CFrame.new(middle - Vector3.new(0, 0.05, 0)), zone.Color)
			passage.Material = Enum.Material.Plastic
			passage.TopSurface = Enum.SurfaceType.Studs
			for _, side in { -1, 1 } do
				local offset = Vector3.new(0, WALL_HEIGHT / 2, side * PASSAGE_WIDTH / 2)
				part(scenery, "Wall", Vector3.new(PASSAGE_LENGTH + 2, WALL_HEIGHT, 1), CFrame.new(middle + offset), wallColor).Transparency = if dressed or Scenery.has(index - 1) then 1 else 0
			end
			-- Each client opens its own copy of a gate once that player owns the zone.
			local gate = part(scenery, "Gate", Vector3.new(2, WALL_HEIGHT, PASSAGE_WIDTH), CFrame.new(middle + Vector3.new(0, WALL_HEIGHT / 2, 0)), zone.Color)
			gate.Material = Enum.Material.ForceField
			gate:SetAttribute("Zone", index)
			gate:AddTag("ZoneGate")
		end
	end

	local spawnPad = Instance.new("SpawnLocation")
	spawnPad.Anchored = true
	spawnPad.Size = Vector3.new(12, 1, 12)
	spawnPad.Position = Vector3.new(-RADIUS + 14, THICKNESS / 2 + 0.5, 0)
	spawnPad.Neutral = true
	spawnPad.Parent = scenery

	scenery.Parent = workspace
	folder.Parent = workspace
	return folder
end

function World.start()
	local folder = workspace:FindFirstChild("Zones") or build()
	for index in GameConfig.Zones do
		local area = folder:FindFirstChild("Zone" .. index)
		if area then
			areas[index] = area
		else
			warn("Workspace.Zones has no part named Zone" .. index .. ", so that zone has no mobs.")
		end
	end
end

function World.area(zone)
	return areas[zone]
end

-- depth runs from 0 at the start of the zone to 1 for its strongest mobs, and past that for the boss.
-- across runs from 0 to 1. Every point falls inside the circle that fits the area.
function World.pointIn(zone, depth, across, height)
	local area = areas[zone]
	local along = 0.85 * depth - 0.5
	local side = (across * 2 - 1) * 0.76 * math.sqrt(1 - along * along)
	return (area.CFrame * CFrame.new(along * area.Size.X / 2, area.Size.Y / 2 + height, side * area.Size.Z / 2)).Position
end

function World.entrance(zone)
	local area = areas[zone]
	return area.CFrame * CFrame.new(-0.4 * area.Size.X, area.Size.Y / 2 + 4, 0) * CFrame.Angles(0, -math.pi / 2, 0)
end

return World
