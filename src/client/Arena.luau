-- Builds the one arena this player is in, on this computer only: ground, walls, scenery and the two portals.
-- When the player goes to another zone the old one is removed first, so there is never more than one to draw. The
-- scenery is placed a little on each frame, so arriving does not freeze the game.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage").Shared
local Formulas = require(Shared.Formulas)
local Scenery = require(script.Parent.Scenery)
local Skies = require(script.Parent.Skies)
local Theme = require(script.Parent.Theme)

local RADIUS = 65
local WALL_HEIGHT = 24
local WALL_PIECES = 36
local PIECES_PER_FRAME = 45
local PORTAL_X = RADIUS - 5
local PORTAL_REACH = 5

local Arena = {}
local player = Players.LocalPlayer
local folder
local built -- the zone and place that are drawn now
local portals = {}
local openZone, zoneHere = 1, 1
local named -- the zone whose name was shown last
local cash, teamDps = 0, 0
local onPortal, onEnter
local rested = 0 -- portals work again after this time

local function part(name, size, frame, color, parent)
	local instance = Instance.new("Part")
	instance.Name = name
	instance.Anchored = true
	instance.CanQuery = false
	instance.CastShadow = false
	instance.Size = size
	instance.CFrame = frame
	instance.Color = color
	instance.Material = Enum.Material.SmoothPlastic
	instance.Parent = parent
	return instance
end

local function walls(center, parent)
	local length = 2 * RADIUS * math.tan(math.pi / WALL_PIECES) + 1
	for index = 1, WALL_PIECES do
		local angle = (index - 0.5) / WALL_PIECES * 2 * math.pi
		local offset = Vector3.new(math.cos(angle) * RADIUS, WALL_HEIGHT / 2, math.sin(angle) * RADIUS)
		part("Wall", Vector3.new(2, WALL_HEIGHT, length), CFrame.new(center + offset) * CFrame.Angles(0, -angle, 0), Color3.new(), parent).Transparency = 1
	end
end

local function labelPortal(portal)
	local zone = Formulas.zone(portal.zone)
	portal.label.Text = if portal.zone <= openZone then zone.Name else "🔒 " .. zone.Name .. "\n$" .. Formulas.short(zone.UnlockCost)
	local needed = Formulas.recommendedDps(portal.zone)
	portal.advice.Text = "Recommended DPS " .. Formulas.short(needed)
	portal.advice.TextColor3 = Theme.compare(teamDps, needed)
	portal.advice.Visible = portal.zone > zoneHere
	-- The next door calls out once there is money for it.
	portal.mark.Enabled = portal.zone == openZone + 1 and cash >= zone.UnlockCost
	portal.plane.Transparency = if portal.zone <= openZone then 0.35 else 0.75
end

-- side is 1 for the way on, at the boss's end, and -1 for the way back.
local function portal(center, side, zone, parent)
	local config = Formulas.zone(zone)
	if not config then
		return
	end
	local at = center + Vector3.new(side * PORTAL_X, 5.5, 0)
	local frame = CFrame.new(at)
	local plane = part("Portal", Vector3.new(0.4, 11, 9), frame, config.Color:Lerp(Color3.new(1, 1, 1), 0.35), parent)
	plane.Material = Enum.Material.Neon
	plane.CanCollide = false
	for _, edge in { 1, -1 } do
		part("PortalFrame", Vector3.new(1.4, 12.5, 1.4), frame * CFrame.new(0, 0.6, edge * 5.2), Color3.fromRGB(74, 70, 92), parent)
	end
	part("PortalFrame", Vector3.new(1.6, 1.4, 12.4), frame * CFrame.new(0, 6.4, 0), Color3.fromRGB(74, 70, 92), parent)
	local label = Theme.text("", 18, Theme.Text, UDim2.new(), UDim2.new(1, 0, 0, 44), { Font = Theme.Black, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.2 })
	local advice = Theme.text("", 13, Theme.Text, UDim2.fromOffset(0, 46), UDim2.new(1, 0, 0, 16), { Font = Theme.Bold, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.2 })
	Theme.make("BillboardGui", { Name = "Sign", Size = UDim2.fromOffset(210, 64), StudsOffset = Vector3.new(0, 9, 0), MaxDistance = 130, Parent = plane }, { label, advice })
	local mark = Theme.make("BillboardGui", { Name = "Mark", Size = UDim2.fromOffset(44, 44), StudsOffset = Vector3.new(0, 13.5, 0), AlwaysOnTop = true, Enabled = false, Parent = plane }, {
		Theme.frame(Color3.fromRGB(236, 44, 60), UDim2.fromOffset(4, 4), UDim2.fromOffset(36, 36), {
			Theme.round(),
			Theme.stroke(Theme.Text, 3),
			Theme.text("!", 28, Theme.Text, UDim2.new(), UDim2.fromScale(1, 1), { Font = Theme.Black, TextXAlignment = Enum.TextXAlignment.Center }),
		}),
	})
	local entry = { zone = zone, plane = plane, label = label, advice = advice, mark = mark, at = at }
	labelPortal(entry)
	table.insert(portals, entry)
end

local function build()
	local zone, center = player:GetAttribute("Zone"), player:GetAttribute("Center")
	if not zone or not center then
		return
	end
	local key = zone .. "@" .. center.X
	if built == key then
		return
	end
	built = key
	local arrived = named ~= zone
	zoneHere, named = zone, zone
	rested = os.clock() + 2
	folder:ClearAllChildren()
	portals = {}
	local mine = Instance.new("Folder")
	mine.Name = "Zone" .. zone
	mine.Parent = folder
	local config = Formulas.zone(zone)
	Skies.show(config, center)
	if arrived then
		onEnter(config)
	end
	Scenery.round("Floor", center, RADIUS + 2, 2, config.Color, mine)
	walls(center, mine)
	portal(center, 1, zone + 1, mine)
	portal(center, -1, zone - 1, mine)
	local placed = 0
	Scenery.dress(zone, center, RADIUS, mine, function()
		placed += 1
		if placed % PIECES_PER_FRAME == 0 then
			task.wait()
			return built == key -- false stops the work when the player has already moved on
		end
		return true
	end)
end

local function step()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or os.clock() < rested then
		return
	end
	-- The mark bobs up and down.
	for _, entry in portals do
		if entry.mark.Enabled then
			entry.mark.StudsOffset = Vector3.new(0, 13.5 + 0.7 * math.sin(os.clock() * 4), 0)
		end
	end
	for _, entry in portals do
		local away = root.Position - entry.at
		if math.abs(away.X) < PORTAL_REACH and math.abs(away.Z) < 5 then
			rested = os.clock() + 3
			onPortal(entry.zone, entry.zone <= openZone)
			return
		end
	end
end

function Arena.update(state)
	openZone = state.zone
	cash = if state.infiniteCash then math.huge else state.cash
	teamDps = Formulas.teamDps(state)
	for _, entry in portals do
		labelPortal(entry)
	end
end

-- enterPortal(zone, isOpen) runs when the player walks into a portal, and enterZone(zone) on arrival in another zone.
function Arena.start(enterPortal, enterZone)
	onPortal, onEnter = enterPortal, enterZone
	Skies.start()
	folder = Instance.new("Folder")
	folder.Name = "Arena"
	folder.Parent = workspace
	-- Zone and Center change together, so wait for both before building.
	for _, name in { "Zone", "Center" } do
		player:GetAttributeChangedSignal(name):Connect(function()
			task.defer(build)
		end)
	end
	task.defer(build)
	RunService.Heartbeat:Connect(step)
end

return Arena
