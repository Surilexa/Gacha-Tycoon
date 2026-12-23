-- Runs the real server and client scripts from a built place against a small stand-in for the Roblox engine.
-- It catches script errors, bad property names and broken rules. It does not check looks or physics.
-- Run from the project folder: rojo build -o build.rbxl && lune run tests/smoke build.rbxl
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local task = require("@lune/task")

local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local Instance, Vector3, CFrame = roblox.Instance, roblox.Vector3, roblox.CFrame
local errors = {}

local function signal()
	local handlers = {}
	return {
		Connect = function(_, handler) table.insert(handlers, handler) end,
		Fire = function(_, ...)
			for _, handler in handlers do
				task.spawn(function(...)
					local ok, err = pcall(handler, ...)
					if not ok then table.insert(errors, tostring(err)) end
				end, ...)
			end
		end,
	}
end

-- Per-instance signals and extra state, keyed by a hidden attribute since Lune instances have no identity.
local extra, nextKey = {}, 0
local function bag(instance)
	local key = instance:GetAttribute("__key")
	if not key then
		nextKey += 1
		key = nextKey
		instance:SetAttribute("__key", key)
		extra[key] = {}
	end
	return extra[key]
end
local function event(class, name)
	roblox.implementProperty(class, name, function(instance)
		local data = bag(instance)
		data[name] = data[name] or signal()
		return data[name]
	end)
end
local function stored(class, name)
	roblox.implementProperty(class, name, function(instance) return bag(instance)[name] end, function(instance, value) bag(instance)[name] = value end)
end

-- Lune does not link a part's Position to its CFrame, so scripts are run with part positions renamed to this.
roblox.implementProperty("Instance", "SimPosition", function(i)
	return if i:IsA("BasePart") then i.CFrame.Position else i.Position
end, function(i, v)
	if i:IsA("BasePart") then i.CFrame = CFrame.new(v) else i.Position = v end
end)
stored("Player", "Character"); stored("Players", "LocalPlayer")
event("ClickDetector", "MouseClick"); event("GuiButton", "Activated"); event("GuiButton", "MouseButton2Click"); event("GuiObject", "TouchLongPress")
event("RunService", "Heartbeat"); event("Player", "CharacterAdded"); event("Player", "CharacterAppearanceLoaded"); event("UserInputService", "InputBegan")
event("GuiObject", "MouseEnter"); event("GuiObject", "MouseLeave")
event("RunService", "RenderStepped"); event("RemoteEvent", "OnClientEvent"); event("UnreliableRemoteEvent", "OnClientEvent"); event("Instance", "ChildAdded"); event("Instance", "ChildRemoved")
local emitted = {}
roblox.implementMethod("ParticleEmitter", "Emit", function(e, count) emitted[e.Name] = (emitted[e.Name] or 0) + count end)
-- One sound at a time: every start and stop is noted.
local playing, clashes, started = {}, 0, {}
stored("Sound", "TimePosition")
roblox.implementMethod("Sound", "Play", function(sound)
	local name = sound.Name:gsub("%d+$", "")
	for other in playing do if other ~= name then clashes += 1 end end
	playing[name] = true
	started[name] = (started[name] or 0) + 1
end)
roblox.implementMethod("Sound", "Stop", function(sound) playing[sound.Name:gsub("%d+$", "")] = nil end)
event("Players", "PlayerAdded"); event("Players", "PlayerRemoving")
roblox.implementMethod("Instance", "WaitForChild", function(i, name)
	for _ = 1, 100 do
		local child = i:FindFirstChild(name)
		if child then return child end
		task.wait(0.05)
	end
	error("never appeared: " .. name)
end)
roblox.implementMethod("Instance", "GetPropertyChangedSignal", function() return signal() end)
local watched = {} -- attribute signals, checked on every frame
roblox.implementMethod("Instance", "GetAttributeChangedSignal", function(i, name)
	local entry = { instance = i, name = name, last = i:GetAttribute(name), signal = signal() }
	table.insert(watched, entry)
	return entry.signal
end)
roblox.implementMethod("BasePart", "SetNetworkOwner", function() end)
roblox.implementMethod("PVInstance", "PivotTo", function(m, cf) m:FindFirstChild("HumanoidRootPart").CFrame = cf end)
roblox.implementMethod("Players", "GetPlayers", function(p) return p:GetChildren() end)
roblox.implementMethod("Player", "Kick", function(_, why) error("kicked: " .. why) end)
-- A plain character in the newer style, for profile pictures and outfits.
local function addBody(model)
	for name, spec in { Head = { 1.2, 1.2, 1.2, 0, 4.6 }, UpperTorso = { 2, 1.6, 1, 0, 3.2 }, LowerTorso = { 2, 0.4, 1, 0, 2.2 }, LeftLowerArm = { 1, 1.1, 1, -1.5, 2.6 }, RightLowerArm = { 1, 1.1, 1, 1.5, 2.6 }, LeftUpperLeg = { 1, 2, 1, -0.5, 1 }, RightUpperLeg = { 1, 2, 1, 0.5, 1 } } do
		local part = Instance.new("Part"); part.Name = name; part.Size = Vector3.new(spec[1], spec[2], spec[3]); part.CFrame = CFrame.new(spec[4], spec[5], 0); part.Parent = model
	end
end
roblox.implementMethod("Players", "CreateHumanoidModelFromUserId", function()
	local model = Instance.new("Model")
	local base = Instance.new("Part"); base.Name = "HumanoidRootPart"; base.CFrame = CFrame.new(0, 3, 0); base.Parent = model
	addBody(model)
	return model
end)
roblox.implementMethod("RunService", "IsStudio", function() return false end)
roblox.implementMethod("HttpService", "GenerateGUID", function() return "server-a" end)
roblox.implementMethod("HttpService", "JSONDecode", function(_, text) return require("@lune/serde").decode("json", text) end)
roblox.implementMethod("Model", "ScaleTo", function(m, scale)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then d.Size *= scale; d.CFrame = CFrame.new(d.CFrame.Position * scale) * (d.CFrame - d.CFrame.Position) end
		if d:IsA("JointInstance") then d.C0 = CFrame.new(d.C0.Position * scale) * (d.C0 - d.C0.Position) end
	end
end)
roblox.implementMethod("WorldRoot", "Raycast", function() return { SimPosition = Vector3.new(0, 0, 0) } end) -- the zones' ground
roblox.implementMethod("PolicyService", "GetPolicyInfoForPlayerAsync", function() return { ArePaidRandomItemsRestricted = false } end)
roblox.implementMethod("DataModel", "BindToClose", function() end)
roblox.implementMethod("CollectionService", "GetTagged", function(_, tag)
	local found = {}
	for _, i in game:GetService("Workspace"):GetDescendants() do if i:HasTag(tag) then table.insert(found, i) end end
	return found
end)
roblox.implementMethod("ContentProvider", "PreloadAsync", function() end)
roblox.implementMethod("GuiService", "GetGuiInset", function() return roblox.Vector2.new(0, 58), roblox.Vector2.new() end)
roblox.implementMethod("StarterGui", "SetCoreGuiEnabled", function() end)
roblox.implementMethod("CollectionService", "GetInstanceAddedSignal", function() return signal() end)
roblox.implementMethod("TweenService", "Create", function(_, i, _, goals)
	local done = signal()
	return { Completed = done, Play = function() for k, v in goals do i[if k == "Position" then "SimPosition" else k] = v end; done:Fire() end }
end)

-- Copies survive the trip only if a real data store could hold them.
local saved = {}
local function copy(value)
	if type(value) ~= "table" then
		assert(type(value) ~= "userdata", "data store cannot hold this")
		return value
	end
	local result = {}
	for k, v in value do result[k] = copy(v) end
	return result
end
roblox.implementMethod("DataStoreService", "GetDataStore", function()
	return { UpdateAsync = function(_, key, change)
		local result = change(copy(saved[key]))
		if result ~= nil then saved[key] = copy(result) end
	end, GetAsync = function(_, key) return copy(saved[key]) end }
end)
roblox.implementMethod("DataStoreService", "GetRequestBudgetForRequestType", function() return 100 end)
-- Three friends: one with a save, one who never played, and one whose save is from an older version of the game.
saved.player_50 = { data = { cash = 5, level = 70, zone = 20, slots = 4, equipped = { "x1" }, gear = { Weapon_Legendary = 1 }, companions = {
	x1 = { level = 90, dupes = 3, gear = { Weapon = "Weapon_Legendary" } }, c1 = { level = 3, dupes = 0 }, gone = { level = 9, dupes = 0 } } } }
saved.player_52 = { data = { level = 4, zone = 2, companions = { c3 = { level = 6, dupes = 1 } }, equipped = { "c3" } } }
roblox.implementMethod("Players", "GetFriendsAsync", function()
	return { IsFinished = true, GetCurrentPage = function() return { { Id = 50, DisplayName = "Dana" }, { Id = 51, DisplayName = "Nobody" }, { Id = 52, DisplayName = "Old Sam" } } end }
end)

local Players = game:GetService("Players")
local function send(remote, ...) bag(remote).OnClientEvent = bag(remote).OnClientEvent or signal(); bag(remote).OnClientEvent:Fire(...) end
roblox.implementMethod("RemoteEvent", "FireAllClients", function(remote, ...) send(remote, ...) end)
for _, class in { "RemoteEvent", "UnreliableRemoteEvent" } do
	roblox.implementMethod(class, "FireClient", function(remote, who, ...) if who == Players.LocalPlayer then send(remote, ...) end end)
end
stored("RemoteFunction", "OnServerInvoke")
roblox.implementMethod("RemoteFunction", "InvokeServer", function(remote, ...) return bag(remote).OnServerInvoke(Players.LocalPlayer, ...) end)
stored("MarketplaceService", "ProcessReceipt")
roblox.implementMethod("MarketplaceService", "PromptProductPurchase", function() end)
roblox.implementMethod("Players", "GetPlayerByUserId", function(_, id) for _, p in Players:GetPlayers() do if p.UserId == id then return p end end return nil end)
roblox.implementMethod("SocialService", "PromptGameInvite", function() end)

local loaded = {}
local SIM = { Touch = (tonumber(process.args[4]) or 660) < 400, Keyboard = false, CreatorId = 1, CreatorType = roblox.Enum.CreatorType.User, ScreenSize = roblox.Vector2.new(tonumber(process.args[3]) or 1280, tonumber(process.args[4]) or 660), Scroll = roblox.Vector2.new() }
function SIM.Remove(child)
	bag(child.Parent).ChildRemoved = bag(child.Parent).ChildRemoved or signal()
	bag(child.Parent).ChildRemoved:Fire(child)
	child:Destroy()
end
local env
local function run(scriptInstance)
	local moduleEnv = table.clone(env)
	moduleEnv.script = scriptInstance
	return luau.load((scriptInstance.Source
		:gsub("game%.Creator", "SIM.Creator") -- read-only engine values Lune does not have
		:gsub("gui%.AbsoluteSize", "SIM.ScreenSize"):gsub("UserInputService%.(%a+)Enabled", "SIM.%1")
		:gsub("(%w+)%[key%] = value", "%1[key] = value; if key == 'Font' then %1:SetAttribute('__font', value.Name) end")
		:gsub("list%.CanvasPosition", "SIM.Scroll"):gsub("bag%.CanvasPosition", "SIM.Scroll")
		:gsub("(%w)%.Position%f[%W]", "%1.SimPosition"):gsub("(CFrame)%.Sim", "%1."):gsub("(C0)%.Sim", "%1.")
		:gsub("mob%.body:Destroy%(%)", "SIM.Remove(mob.body)")), { debugName = scriptInstance.Name, environment = moduleEnv, injectGlobals = true })()
end
env = {
	SIM = SIM,
	game = game, workspace = game:GetService("Workspace"), Instance = Instance, Enum = roblox.Enum,
	Vector3 = Vector3, Vector2 = roblox.Vector2, CFrame = CFrame, Color3 = roblox.Color3, UDim = roblox.UDim, UDim2 = roblox.UDim2,
	ColorSequence = roblox.ColorSequence, NumberSequence = roblox.NumberSequence, NumberRange = roblox.NumberRange, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	TweenInfo = { new = function() return {} end },
	RaycastParams = { new = function() return {} end },
	Random = { new = function() return { NextNumber = function() return math.random() end, NextInteger = function(_, a, b) return math.random(a, b) end } end },
	task = task,
	warn = function(...) table.insert(errors, "warn: " .. table.concat({ ... }, " ")) end,
	require = function(module)
		local key = module:GetFullName()
		if loaded[key] == nil then loaded[key] = run(module) end
		return loaded[key]
	end,
}

-- One player. The server moves them into their own arena.
local player = Instance.new("Player")
player.Name = "Tester"
player.UserId = 1
player.DisplayName = "Tester"
Instance.new("PlayerGui").Parent = player
local character = Instance.new("Model")
local root = Instance.new("Part"); root.Name = "HumanoidRootPart"; root.Parent = character
root.CFrame = CFrame.new(-20, 4, 0)
local humanoid = Instance.new("Humanoid"); humanoid.Health = 100; humanoid.Parent = character
addBody(character)
character.Parent = env.workspace
player.Character = character
player.Parent = Players
Players.LocalPlayer = player

local function guarded(scriptInstance)
	task.spawn(function()
		local ok, err = pcall(run, scriptInstance)
		if not ok then table.insert(errors, tostring(err)) end
	end)
end
local server = game:GetService("ServerScriptService").Server
guarded(server.Main)
task.wait(0.3)
guarded(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Main)
task.wait(0.3)
if #errors > 0 then
	print("the client did not start:")
	for _, e in errors do print(e) end
	process.exit(1)
end

task.delay(150, function()
	print("timed out")
	for _, e in errors do print(e) end
	process.exit(1)
end)

local function check(condition, message)
	if not condition then table.insert(errors, "CHECK FAILED: " .. message) end
end
local function C_all(map)
	local keys = {}
	for key in map do table.insert(keys, key) end
	return keys
end
local function frame()
	local camera = env.workspace.CurrentCamera
	if camera then camera.CFrame = CFrame.new(root.CFrame.Position + Vector3.new(0, 15, 25)) end
	for _, entry in watched do
		local value = entry.instance:GetAttribute(entry.name)
		if value ~= entry.last then entry.last = value; entry.signal:Fire() end
	end
	bag(game:GetService("RunService")).RenderStepped:Fire(1 / 60)
	bag(game:GetService("RunService")).Heartbeat:Fire(1 / 60)
end
local function finish()
	if #errors > 0 then
		print("PROBLEMS:")
		for _, e in errors do print("  " .. e) end
		process.exit(1)
	end
	print("all checks passed")
	process.exit(0)
end
local act = function(...) return game:GetService("ReplicatedStorage").Remotes.Action:InvokeServer(...) end
if not loaded[server.Profiles:GetFullName()] then for _, e in errors do print(e) end process.exit(1) end
local profile = loaded[server.Profiles:GetFullName()].get(player)
check(profile ~= nil, "profile loads")
if not profile then for _, e in errors do print(e) end process.exit(1) end
local data = profile.data

-- Exploits must be refused.
for _, attempt in { { "roll", 1 }, { "roll", { banner = "gear", count = 1, tier = 1 } }, { "roll", { banner = "gear", count = 1, tier = 2 } }, { "rollSelector", 1 }, { "pickHero", "c1" }, { "pickHero", "x1" }, { "borrow", { from = 50, id = "x1" } }, { "teleport", 1 }, { "roll", { banner = "gear", count = -5, tier = 1 } }, { "roll", { banner = "x", count = 1 } }, { "wear", { companion = "c1", gear = "Weapon_Legendary" } }, { "takeOff", { companion = "c1", slot = "Weapon" } }, { "equip", "l1" }, { "train", {} }, { "train", { id = "c1", levels = 1 } }, { "train", { id = "c1", levels = 3 } }, { "train", { id = "c1", levels = -1 } }, { "travel", 3 }, { "travel", 1.5 }, { "buySlot" } } do
	check(act(attempt[1], attempt[2]) == false, "must refuse " .. attempt[1])
end
check(data.cash == 0, "refused actions cost nothing")
check(act("grant") == false, "unknown action refused")
task.wait(1.1)

-- With a second argument, each screen's layout is written there for tests/preview.mjs.
local snapshotFolder = process.args[2]
local function snapshot(name)
	if not snapshotFolder then return end
	for _ = 1, 30 do frame() end
	local function dump(i)
		local node = { class = i.ClassName, name = i.Name, children = {} }
		for _, key in { "BackgroundTransparency", "Text", "TextSize", "TextTransparency", "LayoutOrder", "Visible", "Scale", "Thickness", "Transparency", "Rotation", "ZIndex", "ClipsDescendants" } do
			local ok, value = pcall(function() return i[key] end)
			if ok and type(value) ~= "userdata" then node[key] = value end
		end
		for _, key in { "BackgroundColor3", "TextColor3", "Color" } do
			local ok, value = pcall(function() return i[key] end)
			if ok and value then
				if key == "Color" and i.ClassName == "UIGradient" then
					node.Stops = {}
					for _, k in value.Keypoints do table.insert(node.Stops, { k.Value.R, k.Value.G, k.Value.B }) end
				else node[key] = { value.R, value.G, value.B } end
			end
		end
		for _, key in { "Position", "Size", "CellSize", "CellPadding" } do
			local ok, value = pcall(function() return i[key] end)
			if ok and value then node[key] = { value.X.Scale, value.X.Offset, value.Y.Scale, value.Y.Offset } end
		end
		do
			local ok, value = pcall(function() return i.Transparency end)
			if ok and i.ClassName == "UIGradient" then
				node.Fade = {}
				for _, k in value.Keypoints do table.insert(node.Fade, { k.Time, k.Value }) end
			end
		end
		for _, key in { "CornerRadius", "Padding", "PaddingTop", "PaddingLeft" } do
			local ok, value = pcall(function() return i[key] end)
			if ok and value then node[key] = { value.Scale, value.Offset } end
		end
		local okV, vertical = pcall(function() return i.VerticalAlignment.Name end)
		if okV and i.ClassName == "UIListLayout" then node.Bottom = vertical == "Bottom" end
		local ok, anchor = pcall(function() return i.AnchorPoint end)
		if ok and anchor then node.AnchorPoint = { anchor.X, anchor.Y } end
		local ok2, align = pcall(function() return i.TextXAlignment.Name end)
		if ok2 then node.Align = align; node.Font = i:GetAttribute("__font"); node.Wrapped = i.TextWrapped end
		if i.ClassName ~= "ViewportFrame" then -- 3D models are not part of the layout
			for _, child in i:GetChildren() do table.insert(node.children, dump(child)) end
		end
		return node
	end
	fs.writeFile(snapshotFolder .. "/" .. name .. ".json", require("@lune/serde").encode("json", dump(player.PlayerGui.GameInterface)))
end

-- Fight for a few seconds, standing next to a mob, and collect the money.
local mobs = env.workspace:FindFirstChild("Mobs")
-- Mob models: chosen for every mob, drawn near the camera, standing on the ground and moving. Scenery blocks nobody.
do
	for _, body in mobs:GetChildren() do
		check(body:GetAttribute("Model") and body.Transparency == 1, body.Name .. " has a model")
	end
	local models = env.workspace.CreatureModels
	frame(); task.wait(0.1); frame()
	check(#models:GetChildren() >= 11, "nearby mobs are drawn, got " .. #models:GetChildren())
	local moved, sampled = 0, {}
	for _, model in models:GetChildren() do
		check(math.abs(model.Root.CFrame.Position.Y) < 0.7, model.Name .. " stands on the ground, not at " .. model.Root.CFrame.Position.Y)
		for _, motor in model:GetDescendants() do if motor:IsA("Motor6D") then sampled[motor] = motor.C0 end end
	end
	for _ = 1, 4 do task.wait(0.05); frame() end
	for motor, before in sampled do if motor.C0 ~= before then moved += 1 end end
	check(moved > 20, "creatures are animated: " .. moved)
	-- Only one arena is ever drawn, whichever zone it is and however often the player moves on.
	local center = player:GetAttribute("Center")
	check((root.CFrame.Position - center).Magnitude < 65, "the player starts inside their arena")
	data.zone = 12
	for _, zone in { 2, 3, 4, 5, 8, 12, 1 } do
		check(act("travel", zone), "travel to zone " .. zone)
		for _ = 1, 3 do frame(); task.wait(0.03) end
		if zone == 3 then act("travel", 4); frame(); task.wait(); act("travel", 3); frame() end -- leaving while it is still being built
		task.wait(1.2); frame()
		center = player:GetAttribute("Center")
		check(player:GetAttribute("Zone") == zone and (root.CFrame.Position - center).Magnitude < 65, "arrives in zone " .. zone)
		local arena = env.workspace.Arena
		check(#arena:GetChildren() == 1 and arena:FindFirstChild("Zone" .. zone) ~= nil, "one arena is drawn")
		check(#mobs:GetChildren() == 13 and #env.workspace.Arenas:GetChildren() == 2, "the server keeps one floor and 13 mobs, got " .. #mobs:GetChildren())
		local pieces = arena:GetDescendants()
		local parts = 0
		for _, part in pieces do if part:IsA("BasePart") then parts += 1 end end
		print("zone " .. zone .. " parts drawn", parts, "of", #pieces)
		check(parts > 400 and parts < 3300, "zone " .. zone .. " has scenery: " .. parts)
		for _, part in pieces do
			if part:IsA("BasePart") then
				local at = part.CFrame.Position - center
				check(part.Anchored and (not part.CanCollide or part.Name == "Wall" or part.Name == "PortalFrame"), part.Name .. " cannot fall or block anyone")
				local flat = part.Name == "Bank" or part.Name == "Trail" or part.Name == "Patch" or part.Name == "BossGround" or part.Name == "Floor" or part.Name:match("^Portal") or part.Name == "Wall"
				check(flat or math.abs(at.Z) > 4 or math.abs(at.X) < 50 or math.abs(at.X) > 66, part.Name .. " keeps the portal clear in zone " .. zone)
			end
		end
		for _, body in mobs:GetChildren() do check((body.CFrame.Position - center).Magnitude < 65, body.Name .. " is inside its arena") end
	end
	data.zone = 1
	-- Portals: a locked one says so, an open one leads on.
	task.wait(1.1)
	root.CFrame = CFrame.new(center + Vector3.new(60, 3, 0)); frame(); task.wait(0.2)
	check(player:GetAttribute("Zone") == 1, "a locked portal does not let anyone through")
	root.CFrame = CFrame.new(center + Vector3.new(-50, 3, 0))
	if process.args[2] then
		local serde, plan = require("@lune/serde"), {}
		for _, part in env.workspace.Arena:GetDescendants() do
			if part:IsA("BasePart") then
				local p, s = part.CFrame.Position, part.Size
				local round = part:IsA("Part") and part.Shape == roblox.Enum.PartType.Cylinder
				table.insert(plan, { part.Name, p.X, p.Y, p.Z, if round then s.Y else s.X, if round then s.X else s.Y, s.Z, round, math.floor(part.Color.R * 255), math.floor(part.Color.G * 255), math.floor(part.Color.B * 255), part.Transparency, math.atan2(part.CFrame.RightVector.Z, part.CFrame.RightVector.X) })
			end
		end
		for _, body in mobs:GetChildren() do
			local p, s = body.CFrame.Position, body.Size
			table.insert(plan, { "Mob", p.X, p.Y, p.Z, s.X, s.Y, s.Z, true, 220, 40, 60, 0, 0 })
		end
		fs.writeFile(process.args[2] .. "/map.plan", serde.encode("json", plan))
	end
end
-- The slow, independent parts can run on their own, side by side: a fourth argument names the only one to run.
local only = process.args[5]
local function part(name) return not only or only == name end
-- Classes: ranged companions shoot from beside the player, melee ones leap to the mob and hit it up close.
if part("looks") then
	local before, team = player:GetAttribute("Equipped"), data.equipped
	data.equipped = {} -- so the server picks no targets of its own meanwhile
	local mob -- a boss, because the server never attacks one by itself during this test
	for _, body in mobs:GetChildren() do if body:GetAttribute("Boss") then mob = body end end
	local remotes = game:GetService("ReplicatedStorage").Remotes
	local function announce(id, travel, period) send(remotes.Attack, player, id, mob.Name, mob.CFrame.Position, mob.Size.X, travel, period) end
	local followers = env.workspace.Followers
	local function modelOf(name)
		for _, item in followers:GetChildren() do if item.Name == name and item:IsA("Model") then return item end end
	end
	local function apart(a, b) return ((a - b) * Vector3.new(1, 0, 1)).Magnitude end
	local config = loaded[game:GetService("ReplicatedStorage").Shared.GameConfig:GetFullName()]
	local theme
	for name, module in loaded do if name:match("Theme$") then theme = module end end
	for _, companion in config.Companions do
		check(companion.Class == "Melee" or companion.Class == "Ranged", companion.Id .. " has a class")
		player:SetAttribute("Target", nil); player:SetAttribute("Equipped", companion.Id)
		root.CFrame = CFrame.new(mob.CFrame.Position.X - 24, 5, mob.CFrame.Position.Z)
		for _ = 1, 180 do frame() end
		local thing = if companion.Model then modelOf(companion.Model) else followers:FindFirstChild(companion.Name)
		check(thing ~= nil, companion.Name .. " appears")
		local function at() return if companion.Model then thing.Root.CFrame.Position else thing.CFrame.Position end
		check(apart(at(), root.CFrame.Position) < 8, companion.Name .. " follows the player, " .. apart(at(), root.CFrame.Position) .. " away, " .. apart(at(), mob.CFrame.Position) .. " from the mob")
		local summon = companion.Summon and modelOf(companion.Summon.Model)
		check((summon ~= nil) == (companion.Summon ~= nil), companion.Name .. " brings a summon")
		check(not summon or apart(summon.Root.CFrame.Position, root.CFrame.Position) < 14, companion.Name .. "'s summon stays close")
		announce(companion.Id, if companion.Class == "Melee" then 0.35 else 0, 1)
		local highest, floor, seen, most, settled = 0, at().Y, {}, 0, nil
		for step = 1, 100 do -- one whole attack, then the slowest spell in flight
			frame()
			if step == 62 then settled = at() end
			if step == 40 and companion.Summon and companion.Summon.Hunts then
				check(apart(summon.Root.CFrame.Position, mob.CFrame.Position) < mob.Size.X / 2 + 7, "the wolf attacks up close, not " .. apart(summon.Root.CFrame.Position, mob.CFrame.Position))
			end
			highest = math.max(highest, at().Y - floor)
			local showing = 0
			for _, part in env.workspace.Spells:GetChildren() do
				if part.Transparency < 1 then showing += 1; seen[part.Name] = true end
			end
			most = math.max(most, showing)
		end
		if companion.Class == "Ranged" then
			check(apart(settled, root.CFrame.Position) < 7.5, companion.Name .. " shoots from beside the player, not " .. apart(at(), root.CFrame.Position))
		else
			check(math.abs(apart(settled, mob.CFrame.Position) - mob.Size.X / 2 - 2) < 1, companion.Name .. " fights up close, not " .. apart(at(), mob.CFrame.Position))
			check(highest > 2.5, companion.Name .. " leaps, highest " .. highest)
		end
		if companion.Model or companion.Class == "Ranged" then
			local looks = { Shot = "Shot", Stars = "Star", Bolts = "Bolt", Fireball = "Fireball", Thorns = "Spike", Chop = "Slash", Slam = "Shockwave", Sweep = "Slash", Cross = "Slash", Thrust = "Thrust", Serpent = "Serpent",
				Punch = "Punch", Maul = "Claw", Stormcut = "Slash", Bloodfire = "Slash", Radiance = "Radiance", Crossfire = "Crossfire", Snipe = "Beam", Roses = "Petal", Halo = "Halo", Foxfire = "Foxfire", Reap = "Slash", Sunblade = "Ray", Lance = "Lance" }
			check(seen[looks[companion.Vfx or "Shot"]], companion.Name .. " shows its attack")
			check((seen.Field == true) == (companion.Vfx == "Stars" or companion.Vfx == "Roses" or companion.Vfx == "Thorns" or companion.Vfx == "Fireball"), companion.Name .. " has a circle only if its spell makes one")
			print(companion.Name, companion.Vfx, "most glowing blocks at once", most)
		end
		player:SetAttribute("Target", nil)
		for _ = 1, 150 do frame() end
		for _, part in env.workspace.Spells:GetChildren() do check(part.Transparency == 1, companion.Name .. " leaves nothing behind: " .. part.Name) end
		if companion.Model then
			check(math.abs(at().Y) < 0.7, companion.Name .. " stands on the ground, not at " .. at().Y)
			local view = theme.portrait(companion.Id, roblox.UDim2.new(), roblox.UDim2.fromOffset(40, 40)):FindFirstChildWhichIsA("ViewportFrame")
			check(view and view:FindFirstChildWhichIsA("Model"), companion.Name .. " has a profile picture")
		end
		-- Its big abilities, one after another, and the first one spreading the ordinary attack.
		local spots = { { at = mob.CFrame.Position, width = mob.Size.X } }
		for index = 1, 4 do table.insert(spots, { at = mob.CFrame.Position + Vector3.new(index * 4 - 10, 0, 12), width = 4 }) end
		local look = config.Abilities[companion.Id] or config.Abilities[companion.Class]
		local casts = { Meteor = "Meteor", Rain = "Star", Whirl = "Whirl", Eruption = "Spike", Barrage = "Barrage", Each = "Shockwave", Thunder = "Arc", Swords = "Sword", Pack = "Wolf",
			Petals = "Crescent", Sunrise = "Sun", Horizon = "Horizon", Shackles = "Chain", Cyclone = "Cyclone", Gunspin = "Gunspin", Chains = "Chain", Cuts = "Flicker", Shots = "Flicker" }
		for index, ability in look do
			if ability.Every and ability.Kind ~= "Ultimate" then
				local seenCast, most = {}, 0
				send(remotes.Cast, player, companion.Id, spots, index, 1, { player })
				task.wait(0.4)
				for _ = 1, math.max(100, ((ability.Duration or 0) + (ability.Strikes or 0) * (ability.Gap or 0)) * 60 + 60) do
					frame()
					local showing = 0
					for _, part in env.workspace.Spells:GetChildren() do if part.Transparency < 1 then showing += 1; seenCast[part.Name] = true end end
					most = math.max(most, showing)
				end
				check(seenCast[if ability.Kind == "Buff" then "Buff" else casts[ability.Look]] and most <= 160, companion.Name .. " shows " .. ability.Name .. " with blocks: " .. most)
				print(companion.Name, ability.Name, "most glowing blocks at once", most)
				task.wait(0.1)
				for _ = 1, 60 do frame() end
				for _, part in env.workspace.Spells:GetChildren() do check(part.Transparency == 1, companion.Name .. " " .. ability.Name .. " leaves nothing behind: " .. part.Name) end
				check(apart(at(), root.CFrame.Position) < 9, companion.Name .. " comes back after " .. ability.Name)
			end
		end
		-- Its ultimate, over the whole arena.
		send(remotes.Ultimate, player, companion.Id, player:GetAttribute("Center"), spots)
		local wide, busiest, blocks = 0, 0, {}
		local giant, tallest = false, 0
		for step = 1, 215 do
			frame()
			local showing = 0
			for _, part in env.workspace.Spells:GetChildren() do
				if part.Transparency < 1 then showing += 1; blocks[part.Name] = true; wide = math.max(wide, apart(part.CFrame.Position, player:GetAttribute("Center"))) end
			end
			busiest = math.max(busiest, showing)
			local model = look[3].Model and env.workspace:FindFirstChild(look[3].Model)
			if model then
				giant = true
				for _, part in model:GetChildren() do if part.Name == "Horn" or part.Name == "Halo" then tallest = math.max(tallest, part.Size.Y) end end
			end
		end
		check(wide > 40 and busiest > 20 and busiest <= 340, companion.Name .. " fills the arena with its ultimate: " .. wide .. " studs, " .. busiest .. " blocks")
		check(giant == (look[3].Model ~= nil), companion.Name .. " shows a giant only if it has one")
		for _ = 1, 20 do frame() end
		check(not look[3].Model or not env.workspace:FindFirstChild(look[3].Model), "the giant leaves again")
		if companion.Rarity == "Ultimate" or companion.Rarity == "Legendary" or companion.Rarity == "Common" then print(companion.Name, config.Ultimates[companion.Id][1], "most blocks at once", busiest) end
		for _ = 1, 60 do frame() end
		for _, part in env.workspace.Spells:GetChildren() do check(part.Transparency == 1, companion.Name .. " ultimate leaves nothing behind: " .. part.Name) end
	end
	player:SetAttribute("Target", nil); player:SetAttribute("Equipped", before); data.equipped = team; frame()
end
root.CFrame = CFrame.new(mobs:GetChildren()[1].CFrame.Position)
local mostNumbers, sampleBar = 0, nil
for _ = 1, 30 do
	task.wait(0.25)
	local shown = 0
	for _, part in env.workspace.EffectParts:GetChildren() do if part:FindFirstChild("Damage") then shown += 1 end end
	mostNumbers = math.max(mostNumbers, shown)
	frame()
	local target = mobs:FindFirstChild(player:GetAttribute("Target") or "")
	if target then root.CFrame = CFrame.new(target.CFrame.Position) end
end
check(data.xp > 0 or data.level > 1, "kills give xp")
check(data.cash > 0, "money is picked up")
check(mostNumbers >= 1 and mostNumbers <= 18, "damage numbers appear, most at once: " .. mostNumbers)
check((emitted.Hit or 0) > 0 and (emitted.Kill or 0) > 0, "hit and kill effects play")
check(mobs:GetChildren()[1].Health.Frame.TextLabel.Text:match("^%d+ / %d+$"), "mobs show their max HP")
print("after 6s of fighting: cash", data.cash, "xp", data.xp, "level", data.level)

-- Bosses: ignored until clicked, then drop gear and come back.
local boss
for _, body in mobs:GetChildren() do if body:GetAttribute("Boss") then boss = body end end
root.CFrame = CFrame.new(boss.CFrame.Position)
local boss_at = boss.CFrame.Position
task.wait(0.8)
check(player:GetAttribute("Target") ~= boss.Name, "walking past a boss does not start the fight")
bag(boss.ClickDetector).MouseClick:Fire(player)
task.wait(2.5); frame()
check(player:GetAttribute("Target") == boss.Name and boss:GetAttribute("Health") < 1, "clicking a boss starts the fight " .. tostring(player:GetAttribute("Target")) .. boss:GetAttribute("Health"))
check(player.PlayerGui.GameInterface.Hud.BossBar.Visible, "boss health bar shows")
snapshot("hud-boss")
local function gearCount() local n = 0; for _, c in data.gear do n += c end; return n end
local gearBefore, cashBefore = gearCount(), data.cash
data.companions.c1.level = 90
task.wait(3.5); frame()
check(gearCount() == gearBefore + 1, "boss drops one piece of gear, got " .. gearCount() - gearBefore)
root.CFrame = CFrame.new(boss_at + Vector3.new(6, -4, 6)); task.wait(0.4)
root.CFrame = CFrame.new(boss_at + Vector3.new(-6, -4, -6)); task.wait(0.4)
print("picked up from the boss: $" .. data.cash - cashBefore)
check(data.cash > cashBefore + 60, "boss money is a pile")
check(not player.PlayerGui.GameInterface.Hud.BossBar.Visible, "boss bar hides afterwards")
data.companions.c1.level = 1

-- Stars and abilities.
if part("fights") then
	local F0, C0 = loaded[game:GetService("ReplicatedStorage").Shared.Formulas:GetFullName()], loaded[game:GetService("ReplicatedStorage").Shared.GameConfig:GetFullName()]
	for copies, stars in { [0] = 0, [1] = 1, [2] = 1, [3] = 2, [6] = 3, [14] = 4, [15] = 5, [99] = 5 } do check(F0.stars(copies) == stars, copies .. " copies give " .. stars .. " stars") end
	check(F0.copiesToNextStar(4) == 2 and F0.copiesToNextStar(15) == nil, "copies to the next star")
	local plain, starred = F0.companionStats("l1", { level = 1, dupes = 0 }, { level = 1 }).attack, F0.companionStats("l1", { level = 1, dupes = 3 }, { level = 1 }).attack
	check(math.abs(starred / plain - 1.25) < 1e-9, "two stars give 25% attack")
	check(F0.spares("companion", { companions = { l1 = { level = 1, dupes = 5 }, c1 = { level = 1, dupes = 3 } } }).l1 == 2, "copies in a star are not spare")
	for _, companion in C0.Companions do
		check(#F0.abilityOrder(companion.Id) == (if companion.Rarity == "Ultimate" then 6 elseif companion.Rarity == "Legendary" then 4 else 3) and F0.ability(companion.Id, 3, 99) == nil and F0.ability(companion.Id, 3, 100).Kind == "Ultimate" and F0.ability(companion.Id, 1, 9) == nil and F0.ability(companion.Id, 1, 10) and F0.ability(companion.Id, 2, 24) == nil and F0.ability(companion.Id, 2, 25), companion.Name .. " has its abilities")
	end
	-- Level bonuses, evolution, artifacts and the furthest zone.
	do
		for _, companion in C0.Companions do
			local bonus = F0.milestones(companion.Id, 2000)
			check(#bonus.kinds == 40 and bonus.attack > 1 and bonus.team > 0 and bonus.cast > 0 and bonus.ultimate > 0 and bonus.cast <= 0.41 and bonus.ultimate <= 0.41, companion.Name .. " gets every kind of bonus, and waits never vanish")
			check(#F0.milestones(companion.Id, 49).kinds == 0 and #F0.milestones(companion.Id, 50).kinds == 1, "one bonus every 50 levels")
			if companion.Rarity == "Legendary" then
				local early = 0
				for _, index in F0.abilityOrder(companion.Id) do early += if C0.AbilityLevels[index] < 100 then 1 else 0 end
				check(early == 3, companion.Name .. " has three abilities before level 100")
			end
			-- Later big abilities do more than the first one.
			local first, second = F0.abilities(companion.Id)[1], F0.abilities(companion.Id)[2]
			check(first.Power < F0.fullPower(second), companion.Name .. "'s second ability is stronger than the first")
		end
		local plainTeam = { level = 1, equipped = { "l1" }, companions = { l1 = { level = 1, dupes = 0 } } }
		local evolved = F0.companionDps("l1", { level = 1, dupes = 0, evolved = 1 }, plainTeam)
		check(F0.rarity("l1", { evolved = 1 }) == "Ultimate" and evolved > F0.companionDps("l1", { level = 1, dupes = 0 }, plainTeam) and evolved < F0.companionDps("x1", { level = 1, dupes = 0 }, plainTeam) * 0.7, "an evolved Legendary is stronger, but well behind a real Ultimate")
		local data1 = profile.data
		local before = { data1.companions, data1.equipped, data1.essence, data1.cash, data1.zone, data1.best, data1.artifacts }
		data1.companions, data1.equipped, data1.essence = { l1 = { level = 1, dupes = 14 }, c1 = { level = 1, dupes = 15 } }, { "l1" }, 1e6
		check(act("evolve", "l1") == false, "not before every star"); data1.companions.l1.dupes = 15
		local fine, rarity = act("evolve", "l1")
		check(fine and rarity == "Ultimate" and data1.essence == 1e6 - C0.Evolution.Cost.Legendary and act("evolve", "l1") == false, "evolving pays essence and stops at the top")
		check(act("combine", { id = "l1" }) == false, "a Legendary cannot be combined")
		data1.essence = 0; check(act("evolve", "c1") == false and act("evolve", "x9") == false and act("evolve") == false, "not without essence")
		task.wait(1.1)
		data1.artifacts = { owned = { Artifact_Hat_Rare = true, Artifact_Hat_Epic = true, Artifact_Weapon_Legendary = true }, worn = {}, look = {}, show = true }
		local attack = F0.companionStats("l1", data1.companions.l1, data1).attack
		check(act("wearArtifact", "Artifact_Weapon_Legendary") and act("wearArtifact", "Artifact_Hat_Rare") and act("wearArtifact", "Artifact_Hat_Common") == false, "only artifacts that were found")
		check(math.abs(F0.companionStats("l1", data1.companions.l1, data1).attack / attack - 1.5) < 1e-6, "the weapon adds its damage")
		local function pieces() local folder, n = character:FindFirstChild("Artifacts"), 0; for _ in if folder then folder:GetChildren() else {} do n += 1 end return n end
		local both = pieces(); check(both > 20, "they show on the character: " .. both)
		check(act("artifactLook", { slot = "Hat", id = "Artifact_Hat_Epic" }) and F0.artifactLooks(data1).Hat == "Artifact_Hat_Epic" and data1.artifacts.worn.Hat == "Artifact_Hat_Rare" and pieces() ~= both, "a slot can look like another one")
		check(act("artifactLook", { slot = "Hat", id = "Artifact_Weapon_Legendary" }) == false and act("artifactLook", { slot = "x" }) == false, "but only of its own kind")
		check(act("artifactLook", { slot = "Hat", id = "None" }) and F0.artifactLooks(data1).Hat == nil, "or like nothing")
		check(act("showArtifacts") and pieces() == 0, "all of them can be hidden")
		task.wait(1.1)
		-- Straight to the furthest zone the cash covers.
		data1.zone, data1.best = 1, 1
		local cost = 0; for index = 2, 7 do cost += F0.zone(index).UnlockCost end
		data1.cash = cost + 5
		local went, where = act("unlockBest")
		check(went and where == 7 and data1.zone == 7 and data1.cash >= 5 and data1.cash < 2000 and player:GetAttribute("Zone") == 7, "opens every zone on the way and goes there")
		check(act("unlockBest") == false, "not without the cash")
		-- Profile.
		check(act("showcase", "l1") and act("lend", "l1") and act("showcase", "zz") == false and act("lend", {}) == false and act("title", "kills100") == false, "heroes can be put on the profile")
		local seen, card = act("viewProfile", 1)
		check(seen and card.best == 7 and #card.heroes == 1 and card.heroes[1].id == "l1" and card.lend == "l1" and card.heroes[1].stats.dps > 0 and act("viewProfile", 77) == false, "the profile shows them")
		task.wait(1.1)
		check(data1.achievements.zone5 and data1.achievements.starred1 and data1.achievements.ascended1 and not data1.achievements.ultimate1, "achievements are awarded")
		check(act("title", "zone5") and data1.profile.title == "zone5", "and give titles")
		data1.companions, data1.equipped, data1.essence, data1.cash, data1.zone, data1.best, data1.artifacts = table.unpack(before)
		data1.profile = { heroes = {}, lend = "", title = "" }
		act("travel", 1); task.wait(1.2)
		for index = 5, 1000, 97 do check(F0.recommendedDps(index) > F0.recommendedDps(index - 1), "each zone asks for more") end
	end
	local chain = { Kind = "Chain", Targets = 3, Radius = 10 }
	local line = { { at = Vector3.new(24, 0, 0) }, { at = Vector3.new(8, 0, 0) }, { at = Vector3.new(16, 0, 0) }, { at = Vector3.new(60, 0, 0) } }
	check(#F0.reached(chain, Vector3.zero, line) == 3 and #F0.reached({ Kind = "Splash", Targets = 3, Radius = 10 }, Vector3.zero, line) == 1, "chains jump on, splashes do not")

	-- In a real fight the extra enemies lose health too, bosses nearby do not, and a cast arrives on time.
	local keep = { data.companions, data.equipped, data.level }
	local arena = loaded[server.Arenas:GetFullName()].of(player)
	local center = player:GetAttribute("Center")
	local function tough(health) for _, m in arena.mobs do m.health, m.maxHealth, m.damage, m.pending = health, health, {}, 0 end end
	local function targets() local list, count = {}, 0; for id, m in arena.mobs do if m.damage[player] then list[id] = m.damage[player]; count += 1 end end return list, count end
	local attacks, casts, ults = {}, 0, 0
	local remotes = game:GetService("ReplicatedStorage").Remotes
	bag(remotes.Attack).OnClientEvent:Connect(function(_, id, mobId, _, _, travel, period) table.insert(attacks, { id = id, mob = mobId, at = os.clock(), travel = travel, period = period }) end)
	bag(remotes.Cast).OnClientEvent:Connect(function(_, id) if id == "e3" then casts += 1 end end)
	bag(remotes.Ultimate).OnClientEvent:Connect(function(_, id) ults += 1; table.insert(attacks, { ultimate = id, at = os.clock() }) end)
	tough(1e9)
	data.companions, data.equipped = { e3 = { level = 25, dupes = 0 } }, { "e3" }
	act("devStat", { stat = "zone", step = 0 })
	check(player:GetAttribute("Levels") == "25", "levels are shared for drawing")
	root.CFrame = CFrame.new(center + Vector3.new(0, 3, 0))
	task.wait(3)
	local _, hurt = targets()
	print("hurt by Wildfire:", hurt)
	check(hurt >= 2 and hurt <= 6, "abilities hurt enemies nearby")
	check(casts == 0, "no cast before its time"); task.wait(7.9); frame()
	check(casts == 1, "one cast in eleven seconds at ten seconds each, got " .. casts)
	for _, m in arena.mobs do if m.boss then check(not m.damage[player], "the boss is left alone") end end

	-- Weak companions gang up on one enemy; strong ones each take their own.
	local four = { c1 = { level = 1, dupes = 0 }, c2 = { level = 1, dupes = 0 }, c3 = { level = 1, dupes = 0 }, c4 = { level = 1, dupes = 0 } }
	data.companions, data.equipped, data.level = four, { "c1", "c2", "c3", "c4" }, 1
	tough(1e6); task.wait(1.2); table.clear(attacks); tough(1e6); task.wait(1.6)
	local _, count = targets()
	check(count == 1, "a weak team fights one enemy, not " .. count)
	local dps = F0.companionDps("c1", four.c1, data)
	tough(dps * 1.5); task.wait(0.4); table.clear(attacks); task.wait(1.3)
	local last, shared = {}, 0
	for _, entry in attacks do last[entry.id] = entry.mob end
	for a, mobA in last do for b, mobB in last do if a < b and mobA == mobB then shared += 1 end end end
	check(shared <= 1, "a strong team spreads out, sharing " .. shared)
	C0.Mob.RespawnTime = 0.3
	-- One-hit kills: attacks keep their full length, no hit is wasted and the pace is right.
	for _, owned in four do owned.level = 60 end
	task.wait(1); table.clear(attacks); task.wait(5)
	local by, wasted = {}, 0
	for _, entry in attacks do
		if entry.id then
			local before = by[entry.id]
			if before and entry.at - before.at < before.period - 0.13 then check(false, "an attack was cut short: " .. entry.at - before.at) end
			by[entry.id] = entry
			check(entry.travel < entry.period, "the leap leaves time for the swing")
		end
	end
	print("attacks in 5s by four one-hit companions:", #attacks)
	check(#attacks >= 9 and #attacks <= 21, "a sensible number of attacks: " .. #attacks)

	-- Ultimates: one at a time, spaced out, only with enough enemies, and by hand when auto is off.
	local rules = C0.Ultimate
	local fightersOf = loaded[server.Battle:GetFullName()]
	for _, owned in four do owned.level = 100 end
	tough(1e12)
	check(act("autoUltimate") and data.settings.autoUltimate == false, "auto can be turned off")
	rules.FirstWait, rules.Every, rules.Gap = 0, 90, 2
	fightersOf.forget(player); task.wait(1.2)
	ults = 0; task.wait(1)
	check(ults == 0, "no ultimates while auto is off")
	check(act("ultimate", "e3") == false and act("ultimate", 5) == false, "only for team members")
	check(act("ultimate", "c2") == true and act("ultimate", "c2") == false, "one press, one ultimate")
	task.wait(1.4)
	local _, all = targets()
	check(ults == 1 and all >= 6, "an ultimate hits the whole arena: " .. all)
	for _, m in arena.mobs do if m.boss then check(not m.damage[player], "ultimates leave a boss alone until it is fought") end end
	table.clear(attacks); ults = 0
	act("autoUltimate"); task.wait(5.2)
	local times = {}
	for _, entry in attacks do if entry.ultimate then table.insert(times, entry.at) end end
	check(#times == 3 or #times == 2, "auto uses the others one after another: " .. #times)
	for index = 2, #times do check(times[index] - times[index - 1] >= 1.95, "spaced out by " .. times[index] - times[index - 1]) end
	rules.FirstWait, rules.Gap = 20, 10
	C0.Mob.RespawnTime = 4
	tough(30)
	data.companions, data.equipped, data.level = table.unpack(keep)
	act("devStat", { stat = "zone", step = 0 })
	task.wait(1.1)
end

-- Endless zones, rebirth and groups.
if part("groups") then
	local F0, C0 = loaded[game:GetService("ReplicatedStorage").Shared.Formulas:GetFullName()], loaded[game:GetService("ReplicatedStorage").Shared.GameConfig:GetFullName()]
	for index = 2, C0.MaxZone do
		local a, b = F0.zone(index - 1), F0.zone(index)
		check(b.MinLevel == a.MaxLevel + 1 and b.UnlockCost > a.UnlockCost and b.RollPrice > a.RollPrice and b.UnlockCost < 1e300, "zone " .. index .. " follows on")
	end
	check(F0.zone(C0.MaxZone + 1) == nil and F0.zone(1.5) == nil and F0.zone("2") == nil and F0.mobHealth(F0.zone(C0.MaxZone).MaxLevel + 1) * 20 < math.huge, "zones have a far end")
	for value, words in { [999] = "999", [1234567] = "1.23M", [2.5e15] = "2.5Qa", [1.5e45] = "1.50e45" } do check(F0.short(value) == words, words .. " is written " .. F0.short(value)) end
	local keep = copy(data)
	check(act("rebirth") == false, "no rebirth in zone " .. data.zone)
	data.zone, data.level, data.cash, data.companions.c1.level, data.companions.c1.dupes = 10, 40, 777, 30, 4
	data.gear.Ring_Rare = 1
	local ok, coins = act("rebirth")
	check(ok and coins == F0.rebirthCoins(10) and data.coins == coins and data.rebirths == 1, "a rebirth pays for the furthest zone")
	check(data.zone == 1 and data.level == 1 and data.cash == 0 and data.companions.c1.level == 1 and data.companions.c1.dupes == 4 and data.gear.Ring_Rare == 1, "and starts the run over but keeps the collection")
	check(player:GetAttribute("Zone") == 1, "back in zone 1")
	local before = F0.companionDps("c1", data.companions.c1, data)
	check(act("buyPerk", { id = "might", levels = 1 }) and math.abs(F0.companionDps("c1", data.companions.c1, data) / before - 1.25) < 1e-9 and data.coins == coins - F0.perkCost("might", 0), "Might adds 25% damage")
	check(act("buyPerk", { id = "nope", levels = 1 }) == false and act("buyPerk", nil) == false and act("buyPerk", { id = "might", levels = 7 }) == false, "unknown perks refused")
	data.coins = F0.perkCost("might", 1) + F0.perkCost("might", 2) + 1
	check(act("buyPerk", { id = "might", levels = 25 }) and data.perks.might == 3 and data.coins == 1, "25x buys what the coins cover")
	data.coins = 0; check(act("buyPerk", { id = "might", levels = 1 }) == false, "perks cost coins")
	data.perks.start, data.best, data.zone = 4, 40, 9
	check(F0.startZone(data) == 9 and F0.rebirthZone(data) == 14 and act("rebirth") == false, "a head start cannot be cashed in at once")
	data.zone = 14
	check(act("rebirth") and data.zone == 9 and data.cash == F0.zone(9).RollPrice * C0.Rebirth.StartRolls and data.companions.c1.level > 1, "a head start opens zones")
	data.zone = 5; act("travel", 5)
	task.wait(1.1)
	data.perks.swift = 5; act("devStat", { stat = "zone", step = 0 })
	check(math.abs(humanoid.WalkSpeed - 16 * 1.3) < 1e-4, "swift feet")

	-- A second player: alone at first, then a guest in zone 5, which they have not opened.
	local friend = Instance.new("Player"); friend.Name = "Friend"; friend.UserId = 2; friend.DisplayName = "Friend"
	local body = character:Clone(); body.Parent = env.workspace; friend.Character = body
	friend.Parent = Players
	bag(Players).PlayerAdded:Fire(friend); task.wait(0.3)
	local Arenas, Actions = loaded[server.Arenas:GetFullName()], loaded[server.Actions:GetFullName()]
	local theirs = loaded[server.Profiles:GetFullName()].get(friend)
	check(theirs and Arenas.of(friend) ~= Arenas.of(player) and Arenas.of(friend).zone == 1 and #env.workspace.Arenas:GetChildren() == 3, "a second player gets an arena of their own")
	check((body.HumanoidRootPart.CFrame.Position - root.CFrame.Position).Magnitude > 400, "far from the first")
	check(Actions.travel(friend, theirs, 5) == false, "locked zones stay locked for strangers")
	check(Actions.acceptInvite(friend, theirs, 1) == false, "nobody can join uninvited")
	check(act("invite", 2) and act("invite", 2) == false and act("invite", 99) == false, "one invite at a time")
	check(Actions.acceptInvite(friend, theirs, 1) and Arenas.of(friend) == Arenas.of(player) and #env.workspace.Arenas:GetChildren() == 2, "accepting takes them to the same arena, and theirs closes")
	check(Arenas.of(player).crowd == 2, "two in the arena")
	frame(); task.wait(0.1); frame()
	snapshot("hud-group")
	-- The damage charts, with someone else in the group.
	task.wait(2.2); frame()
	local chart = player.PlayerGui.GameInterface.Hud.DamageChart
	check(chart.Visible and chart.Tabs.Visible == chart.Body.Visible, "a group has its own chart")
	bag(chart.Tabs.Group).Activated:Fire()
	local names = {}
	for _, label in chart.Body:GetDescendants() do if label:IsA("TextLabel") then names[label.Text] = true end end
	check(names["Tester (you)"] and names.Friend, "both members are in it")
	snapshot("chart-group")
	check(act("travel", 2) and Arenas.of(friend).zone == 5 and Arenas.of(player).zone == 2, "members can split up")
	check(Actions.travel(friend, theirs, 2) and Arenas.of(friend) == Arenas.of(player), "and follow each other")
	check(act("travel", 3) and act("teleport", 2) and Arenas.of(friend) == Arenas.of(player) and (body.HumanoidRootPart.CFrame.Position - root.CFrame.Position).Magnitude < 8, "a teleport ends beside the friend")
	check(act("teleport", 1) == false and act("teleport", 99) == false and act("teleport", "x") == false, "but only to group members")
	snapshot("hud")
	bag(player.PlayerGui.GameInterface.Hud.CornerIcons.Zones).Activated:Fire(); task.wait(0.1); snapshot("ZonesGroup")
	check(Actions.leaveGroup(friend, theirs) and Arenas.of(friend) ~= Arenas.of(player) and Arenas.of(friend).zone == 1, "leaving goes back to a zone of their own")
	-- Borrowing from someone who is offline.
	task.wait(1.1)
	local _, list = act("friends")
	check(#list == 2 and list[1].name == "Dana" and not list[1].online and #list[1].heroes == 2 and list[1].heroes[1].id == "x1" and list[2].name == "Old Sam", "friends who have played are listed, " .. #list)
	local seen, dana = act("viewProfile", 50)
	check(seen and dana.name == "Dana" and dana.heroes[1].id == "x1" and dana.best == 20, "an offline friend's profile can be seen")
	data.companions.c1.level, data.slots, data.equipped = 30, 2, { "c1" }
	check(act("borrow", { from = 50, id = "gone" }) == false and act("borrow", { from = 7, id = "x1" }) == false and act("borrow", 5) == false, "only heroes from the list")
	check(act("borrow", { from = 50, id = "x1" }) and data.equipped[2] == "x1*", "a borrowed hero joins the team")
	local owned = F0.owned(data, "x1*")
	check(owned.level == 30 and owned.dupes == 3 and owned.gear.Weapon == "Weapon_Legendary", "scaled to the borrower's level, with its stars and gear")
	check(data.companions.x1 == nil and act("train", { id = "x1*", levels = 1 }) == false and act("takeOff", { companion = "x1*", slot = "Weapon" }) == false and act("pickHero", "x1*") == false, "but it is not theirs to change")
	check(act("recycle", { id = "x1*", count = 1 }) == false and act("combine", { id = "x1*" }) == false, "or to take apart")
	act("autoEquip"); check(F0.owned(data, "x1*").gear.Weapon == "Weapon_Legendary", "auto-equip leaves its gear alone")
	task.wait(2.5); for _ = 1, 5 do frame() end
	local shares, total = loaded[server.Battle:GetFullName()].damageOf(player, data)
	print("damage shares", shares.c1, shares["x1*"], total)
	check(shares["x1*"] and math.abs(shares["x1*"] + (shares.c1 or 0) - 1) < 1e-9, "the chart counts the borrowed hero and adds up")
	snapshot("hud-borrow")
	check(act("borrow", { from = 52, id = "c3" }) and #data.equipped == 2 and data.equipped[2] == "c3*", "a second one takes its place")
	data.level += 0; check(act("equip", "c3*") and #data.equipped == 1 and data.helper == false, "and can be sent back")
	task.wait(1.1)
	bag(Players).PlayerRemoving:Fire(friend); friend.Parent = nil; body.Parent = nil
	task.wait(0.2)
	check(#env.workspace.Arenas:GetChildren() == 2, "a player who leaves takes their arena with them")
	for key, value in keep do data[key] = value end
	data.zone = 1
	act("travel", 1)
	task.wait(1.1)
end

if not part("menus") then finish() end
-- Buy everything.
do
	local F = loaded[game:GetService("ReplicatedStorage").Shared.Formulas:GetFullName()]
	local level = data.level
	data.cash, data.level, data.zone = F.zone(2).UnlockCost, 1, 1
	check(act("unlockZone") and data.zone == 2 and data.cash == 0, "a level 1 player can buy zone 2")
	check(act("unlockZone") == false, "but not without the cash")
	data.level = level
	-- Hits must average out to the DPS on the card.
	local mobsModule, F0 = loaded[server.Mobs:GetFullName()], loaded[game:GetService("ReplicatedStorage").Shared.Formulas:GetFullName()]
	local s0 = F0.companionStats("c1", { level = 1, dupes = 0, gear = { Necklace = "Necklace_Epic", Charm = "Charm_Rare" } }, { level = 1 })
	local sum = 0
	for _ = 1, 40000 do sum += s0.attack * (if math.random() < s0.crit then 2 else 1) * s0.speed end
	check(mobsModule and math.abs(sum / 40000 / s0.dps - 1) < 0.02, "crit hits average to DPS")
end
data.cash, data.level = 1e7, 60
for _ = 1, 4 do act("buySlot"); act("buyMagnet") end
check(data.slots == 4 and data.magnet == 4, "slots stop at 4, magnet at 4")
task.wait(1.1)
for _ = 1, 5 do act("unlockZone") end
check(data.zone > 5, "zones go on past 5: " .. data.zone)
data.cash, data.zone = 1e9, 5
check(act("travel", 5) == true and player:GetAttribute("Zone") == 5, "travel moves the player")
local ok, results = act("roll", { banner = "companion", count = 10, tier = 1 })
check(ok and #results == 10, "ten rolls")
do -- The selector: only top companions, and a sure win at the pity count.
	local G = loaded[game:GetService("ReplicatedStorage").Shared.GameConfig:GetFullName()]
	data.best = 5
	check(act("pickHero", "x1") == false and act("pickHero", "e1") == false and act("pickHero", "l1") and data.picked == "l1", "picking follows the tiers")
	data.pity.Legendary = G.Selector.Pity.Legendary - 1
	local fine, won = act("rollSelector", 1)
	check(fine and won[1].id == "l1" and data.pity.Legendary == 0, "the guarantee pays out and starts over")
	data.best = 1000
	check(act("pickHero", "x1") == true, "a later tier opens the Ultimate heroes")
	task.wait(1.1)
end
for id in data.companions do if not table.find(data.equipped, id) and #data.equipped < 5 then act("equip", id) end end
check(#data.equipped <= 4 and #data.equipped >= 2, "team is capped at 4")
task.wait(1.1)
check(act("train", { id = "c1", levels = 1 }) == true and data.companions.c1.level == 2, "levelling up works")
data.companions.c1.level = 9
do
	local F0c = loaded[game:GetService("ReplicatedStorage").Shared.Formulas:GetFullName()]
	local ok, learned = act("train", { id = "c1", levels = 1 }); check(ok and learned == F0c.abilities("c1")[1].Name, "level 10 teaches the first ability")
	-- Several levels at once: never more than asked for, never more than the cash pays for.
	local keepCash = data.cash
	data.companions.c1.level = 1
	data.cash = F0c.trainCost(1) + F0c.trainCost(2) + F0c.trainCost(3) + 5
	check(act("train", { id = "c1", levels = 5 }) and data.companions.c1.level == 4 and data.cash == 5, "5x stops when the cash runs out")
	check(act("train", { id = "c1", levels = 5 }) == false and data.cash == 5, "and refuses when not even one level is affordable")
	data.cash = 1e9
	check(act("train", { id = "c1", levels = 10 }) and data.companions.c1.level == 14, "10x buys ten levels")
	local ok, both = act("train", { id = "c1", levels = math.huge })
	check(ok and data.companions.c1.level > 80 and data.companions.c1.level < 114 and data.cash > 0 and F0c.trainCost(data.companions.c1.level) > data.cash and both:find(F0c.abilities("c1")[2].Name .. " and " .. F0c.abilities("c1")[3].Name, 1, true) == 1, "Max spends what there is: level " .. data.companions.c1.level .. " cash " .. data.cash .. " " .. tostring(both))
	check(select(1, F0c.affordLevels(1, math.huge, math.huge)) == 100, "at most a hundred levels a press")
	data.companions.c1.level, data.cash = 9, keepCash
end

-- Equipment.
local ok2, pieces = act("roll", { banner = "gear", count = 10, tier = 1 })
check(ok2 and #pieces == 10 and data.gear[pieces[1].id] ~= nil, "gear rolls land in the bag")
local F = loaded[game:GetService("ReplicatedStorage").Shared.Formulas:GetFullName()]
data.gear = { Weapon_Rare = 1, Weapon_Common = 1, Ring_Epic = 1 }
data.companions = { c1 = { level = 9, dupes = 0 }, e1 = { level = 5, dupes = 0 }, u2 = { level = 1, dupes = 0 }, r1 = { level = 1, dupes = 0 } }
data.equipped = { "c1", "e1", "u2" }
check(act("autoEquip") == true, "auto-equip runs")
check(data.companions.e1.gear.Weapon == "Weapon_Rare" and data.companions.e1.gear.Ring == "Ring_Epic", "strongest companion gets the best")
check(data.companions.c1.gear.Weapon == "Weapon_Common" and data.companions.u2.gear.Weapon == nil, "next gets the rest")
check(act("wear", { companion = "c1", gear = "Weapon_Rare" }) == false, "one copy cannot be worn twice")
check(act("takeOff", { companion = "e1", slot = "Weapon" }) == true, "take off")
check(act("wear", { companion = "c1", gear = "Weapon_Rare" }) == true and F.freeGear("Weapon_Common", data.gear, data.companions) == 1, "swap frees the old piece")
task.wait(1.1)
-- Auto-equip must match the best of every possible arrangement for a small case.
local best = 0
for _, order in { { 1, 2, 3 }, { 1, 3, 2 }, { 2, 1, 3 }, { 2, 3, 1 }, { 3, 1, 2 }, { 3, 2, 1 } } do
	for _, ring in { 1, 2, 3 } do
		local weapons, total = { "Weapon_Rare", "Weapon_Common" }, 0
		for index, id in data.equipped do
			total += F.companionDps(id, { level = data.companions[id].level, dupes = 0, gear = { Weapon = weapons[order[index]], Ring = if ring == index then "Ring_Epic" else nil } }, { level = 60 })
		end
		best = math.max(best, total)
	end
end
act("autoEquip")
local got = 0
for _, id in data.equipped do got += F.companionDps(id, data.companions[id], { level = 60 }) end
check(math.abs(got - best) < 1e-6, "auto-equip is optimal")

-- Recycling, combining and the dust shop.
data.equipped = { "c1" }
data.gear = { Weapon_Common = 5, Weapon_Legendary = 1, Ring_Epic = 1 }
data.companions = { c1 = { level = 1, dupes = 19 }, l1 = { level = 1, dupes = 0 } }
data.dust = 0
local spare = F.spares("gear", data)
check(spare.Weapon_Common == 5 and spare.Weapon_Legendary == nil and spare.Ring_Epic == nil, "best unworn gear is never spare")
check(act("recycle", { id = "Weapon_Legendary", count = 1 }) == false, "cannot recycle the best piece")
for _, count in { 6, -1, 0.5, 0 / 0, math.huge } do check(act("recycle", { id = "Weapon_Common", count = count }) == false, "bad recycle count") end
check(act("recycle", { id = "Weapon_Common", count = 1 }) and data.gear.Weapon_Common == 4 and data.dust == 2, "recycle one")
task.wait(1.1)
check(act("combine", { id = "Ring_Epic" }) == false and act("combine", { id = "nope" }) == false, "combine needs three spares")
local worked = act("combine", { id = "Weapon_Common" })
check(worked and (data.gear.Weapon_Common == 1 and data.gear.Weapon_Uncommon == 1 or data.gear.Weapon_Common == 2), "combine wins one or returns one")
check(act("combine", { id = "c1" }) and data.companions.c1.dupes <= 17 and data.companions.c1.dupes >= 15, "companion copies combine")
data.usedTickets = true
player:SetAttribute("PaidRollsAllowed", false)
data.companions.c1.dupes = 18
check(act("combine", { id = "c1" }) == false and data.companions.c1.dupes == 18, "restricted players cannot combine paid items")
player:SetAttribute("PaidRollsAllowed", true)
check(act("recycleRarity", { banner = "companion", rarity = "Common" }) and data.companions.c1.dupes == 15, "recycling a whole rarity keeps the stars")
data.dust = 2999
check(act("buyWithDust", { id = "l1" }) == false, "dust shop checks the price")
data.dust = 3000
check(act("buyWithDust", { id = "l1" }) and data.companions.l1.dupes == 1 and data.dust == 0, "dust buys the exact item")
task.wait(1.1)
-- Combine odds, measured on the real action.
local Actions, wins = loaded[server.Actions:GetFullName()], 0
Actions.onLegendary = nil
for _ = 1, 20000 do
	local fake = { data = { level = 1, equipped = {}, companions = {}, gear = { Ring_Uncommon = 3 }, usedTickets = false } }
	local _, prize = Actions.combine(player, fake, { id = "Ring_Uncommon" })
	if prize then wins += 1 end
end
check(math.abs(wins / 20000 - 0.45) < 0.015, "combine odds match the screen: " .. wins / 20000)
-- Monster gear is picked up like money.
local before = data.gear.Charm_Rare or 0
loaded[server.Drops:GetFullName()].spawn(player, root.CFrame.Position, 0, "Charm_Rare")
task.wait(0.6)
check(data.gear.Charm_Rare == before + 1, "dropped gear is collected")
data.equipped = { "c1" }

-- Dev tools.
data.cash = 0
check(act("devCash") == true and act("roll", { banner = "gear", count = 10, tier = 1 }) == true and data.cash == 0, "infinite cash")
check(act("devStat", { stat = "slots", step = -10 }) and data.slots == 1 and #data.equipped == 1, "fewer slots trims the team")
check(act("devStat", { stat = "level", step = -10 }) and data.level == 50 and act("devStat", { stat = "level", step = 0 / 0 }) == false, "level steps")
task.wait(1.1)
SIM.CreatorId = 2
check(act("devCash") == false and act("devUnlockAll") == false, "other players cannot use dev tools")
SIM.CreatorId = 1
act("devStat", { stat = "slots", step = 10 })
act("devUnlockAll")
check(#C_all(data.companions) == 28, "unlock everything")
act("devArtifacts"); act("devEssence")
for _, id in { "l1", "r2", "u2" } do act("equip", id) end
task.wait(1.1)
act("devStat", { stat = "slots", step = -1 })
data.companions.l1.level, data.companions.r2.level, data.companions.l1.dupes, data.companions.r2.dupes = 26, 17, 7, 1
data.equipped = { "l1", "r2", "u2" }
act("autoEquip")
task.wait(0.3)

-- A purchase is granted once even if Roblox sends the receipt again.
local C = loaded[game:GetService("ReplicatedStorage").Shared.GameConfig:GetFullName()]
local buy = game:GetService("MarketplaceService").ProcessReceipt
check(buy({ ProductId = 999, PlayerId = 1, PurchaseId = "x" }) == roblox.Enum.ProductPurchaseDecision.NotProcessedYet, "unknown product refused")
if C.TicketProducts[1].ProductId ~= 0 then
	local receipt = { ProductId = C.TicketProducts[1].ProductId, PlayerId = 1, PurchaseId = "abc" }
	check(buy(receipt) == roblox.Enum.ProductPurchaseDecision.PurchaseGranted and data.tickets == 1, "ticket granted")
	buy(receipt)
	check(data.tickets == 1, "receipt is not granted twice")
	check(act("rollTicket", "gear") == true and data.tickets == 0, "ticket rolls")
	player:SetAttribute("PaidRollsAllowed", false)
	data.tickets = 1
	check(act("rollTicket", "gear") == false and data.tickets == 1, "restricted player cannot use tickets")
	player:SetAttribute("PaidRollsAllowed", true)
end

-- Notifications: shown for each new reason, gone once inspected.
do
	local hud = player.PlayerGui.GameInterface.Hud
	local function marked(name) return hud:FindFirstChild(name, true).Badge.Visible end
	local function open(name)
		bag(hud:FindFirstChild(name, true)).Activated:Fire(); task.wait(0.05)
		check(not marked(name), name .. " mark clears when opened")
		bag(hud:FindFirstChild(name, true)).Activated:Fire(); task.wait(0.05)
	end
	local keep = { cash = data.cash, level = data.level, zone = data.zone, slots = data.slots, magnet = data.magnet, gear = data.gear, companions = data.companions, equipped = data.equipped }
	act("devCash")
	data.cash, data.level, data.zone, data.slots, data.magnet = 0, 1, 1, 1, 0
	data.gear, data.companions, data.equipped = {}, { c1 = { level = 1, dupes = 0 } }, { "c1" }
	act("devStat", { stat = "zone", step = 0 })
	task.wait(1.1)
	for _, name in { "Zones", "Upgrades", "Companions", "Forge", "Card1" } do check(not marked(name), "no " .. name .. " mark for a new player") end
	data.cash, data.level = 1000, 7
	data.companions.r1 = { level = 1, dupes = 0 }
	data.gear = { Weapon_Common = 4 }
	act("devStat", { stat = "zone", step = 0 })
	task.wait(0.05)
	for _, name in { "Zones", "Upgrades", "Companions", "Forge", "Card1" } do check(marked(name), name .. " is marked") end
	snapshot("hud-marks")
	for _, name in { "Zones", "Upgrades", "Companions", "Forge", "Card1" } do open(name) end
	act("devStat", { stat = "zone", step = 0 })
	task.wait(0.05)
	for _, name in { "Zones", "Card1" } do check(not marked(name), name .. " stays clear after another update") end
	data.gear.Weapon_Rare = 1
	act("devStat", { stat = "zone", step = 0 })
	task.wait(0.05)
	check(marked("Card1"), "a better piece brings the mark back")
	task.wait(1.1)
	for _, key in { "cash", "level", "zone", "slots", "magnet", "gear", "companions", "equipped" } do data[key] = keep[key] end
	data.slots = 4; data.level = 30; data.zone = 3
	act("devCash")
end

-- Open every menu through its real button, then press everything inside.
local gui = player.PlayerGui.GameInterface
local function button(label, optional)
	for _, b in gui:GetDescendants() do
		if b:IsA("TextButton") and (b.Name == label or (b:FindFirstChild("Label") and b.Label.Text == label)) then return b end
	end
	if optional then return nil end
	error("no button " .. label)
end
local function press(label) bag(button(label)).Activated:Fire(); task.wait(0.05) end
local function pressAll(name)
	-- Buttons are looked up again each time, because pressing one can rebuild the menu.
	local pressed = 0
	while pressed < 18 do
		local buttons = {}
		for _, b in gui.WindowHolder.Window.Content:GetDescendants() do
			if b:IsA("TextButton") then table.insert(buttons, b) end
		end
		if pressed >= #buttons then break end
		pressed += 1
		bag(buttons[pressed]).Activated:Fire()
		task.wait(0.05)
	end
	print(name .. ":", pressed, "buttons")
	check(pressed > 0, name .. " has content")
	task.wait(1.1)
	frame()
end
-- The ultimate buttons, their countdown and the banner.
do
	local before = {}
	for _, id in data.equipped do before[id] = data.companions[id].level; data.companions[id].level = 100 end
	act("devStat", { stat = "zone", step = 0 }); task.wait(0.1)
	send(game:GetService("ReplicatedStorage").Remotes.Ultimate, player, data.equipped[1], player:GetAttribute("Center"), {})
	frame(); task.wait(0.1); frame()
	local face = gui.Hud:FindFirstChild("Ultimate1", true)
	check(face and face.Visible and gui.Hud:FindFirstChild("UltimateBanner", true).Visible, "the ultimate button and banner show")
	snapshot("hud-ultimate")
	for id, level in before do data.companions[id].level = level end
	act("devStat", { stat = "zone", step = 0 }); task.wait(1.7); frame()
	check(not face.Visible and not gui.Hud:FindFirstChild("UltimateBanner", true).Visible, "and hide again")
end
snapshot("hud")
press("Card1"); snapshot("companion"); frame(); check(gui.WindowHolder.Window.Visible, "clicking a card opens the window"); press("✕")
check(not gui.WindowHolder.Window.Visible, "window closes")
for _, name in { "Companions", "Gacha", "Borrow", "Forge", "Upgrades", "Zones", "Group", "Rebirth", "Artifacts", "Profile", "DEV" } do
	if name == "Borrow" then
		press("Group"); press("Choose"); task.wait(0.2); press("See heroes"); snapshot(name)
		press("Borrow"); task.wait(0.1)
	else
		press(name); snapshot(name)
	end
	if name == "Gacha" then press("Tab_companion"); snapshot("Gacha")
		if player:GetAttribute("PaidRollsAllowed") and button("TICKETS", true) then press("TICKETS"); snapshot("Tickets"); press("‹  Back") end
		press("See every item and its odds"); snapshot("AllOdds"); press("‹  Back")
		press("Tab_gear"); snapshot("GearGacha")
		press("Tab_selector"); task.wait(0.1); snapshot("Selector") end
	if name == "Profile" then press("Hero1"); snapshot("ProfileHero"); press("Back"); press("Heroes"); snapshot("ProfileHeroes"); press("Achievements"); snapshot("Achievements"); press("My card") end
	if name == "Forge" then press("Dust shop"); snapshot("DustShop"); press("Spare gear") end
	if name == "Companions" then
		-- Rows by LayoutOrder: the team in slot order must come first.
		local rows = {}
		for _, r in gui.WindowHolder.Window.Content.List:GetChildren() do if r:IsA("Frame") then table.insert(rows, r) end end
		table.sort(rows, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
		for index, id in data.equipped do
			local found = false
			for _, label in rows[index + 1]:GetChildren() do
				if label:IsA("TextLabel") and label.Text == F.getCompanion(id).Name then found = true end
			end
			check(found, "team member " .. index .. " is listed in place " .. index)
		end
	end
	pressAll(name)
	loaded[game:GetService("StarterPlayer").StarterPlayerScripts.Client.Reveal:GetFullName()].close()
	if gui.WindowHolder.Window.Visible then press("✕") end
end
-- The roll animation, sampled at a few moments.
local Reveal = loaded[game:GetService("StarterPlayer").StarterPlayerScripts.Client.Reveal:GetFullName()]
local ten = {}
for _, id in { "c1", "l1", "u1", "c2", "e1", "c3", "r1", "u2", "c4", "u3" } do table.insert(ten, { id = id, new = id == "l1", star = if id == "r1" then 2 else nil }) end
local function tap() bag(gui.Reveal).Activated:Fire(); task.wait(0.6) end
Reveal.play(ten, function() end)
task.wait(0.3); snapshot("reveal-pack"); task.wait(1.2)
check(#gui.Reveal.Stage:GetChildren() >= 11 and gui.Reveal.Stage:FindFirstChild("Card") == nil, "every card lies face down first")
tap(); check(gui.Reveal.Stage:FindFirstChild("Card") ~= nil, "a tap turns one over"); tap(); tap(); tap(); tap(); snapshot("reveal-cards")
press("Flip all")
for _ = 1, 80 do if gui.Reveal.Stage:FindFirstChild("Spotlight") then break end; task.wait(0.1) end
task.wait(0.3); snapshot("reveal-legendary")
for _ = 1, 40 do if button("Roll again", true) then break end; tap() end
local laid = 0
for _, item in gui.Reveal.Stage:GetChildren() do laid += if item.Name == "Card" then 1 else 0 end
check(laid == 10, "all ten cards end on the table, not " .. laid)
snapshot("reveal-table")
press("Done")
check(gui:FindFirstChild("Reveal") == nil, "reveal closes")
Reveal.play({ { id = "Weapon_Rare" } }); task.wait(1.4); tap(); check(button("Done", true) ~= nil, "a single card needs one tap"); snapshot("reveal-single")
Reveal.play({ { id = "c1" } }); task.wait(0.1); Reveal.close(); task.wait(0.2) -- closing part way is safe
do -- Rolling again and again: one pack is opened for each roll, never two sounds at once.
	local rolls = started.Pack
	for _ = 1, 5 do Reveal.play(ten, function() end); task.wait(0.8) end
	Reveal.close()
	print("sounds started:", require("@lune/serde").encode("json", started))
	check(started.Pack - rolls == 5, "one pack for each roll, not " .. started.Pack - rolls)
	check(started.Click and started.Open and started.Flip, "the new sounds are used")
	check(clashes == 0, "never two sounds at once: " .. clashes)
	check(started.Buy ~= nil, "buying makes a sound")
end
press("Card1")
pressAll("Companion window")
act("devStat", { stat = "zone", step = 10 })
task.wait(1.1)
-- Right-clicking a worn piece takes it off, in either place it is shown.
do
	data.equipped = { "l1" }; data.gear = { Ring_Epic = 1, Weapon_Epic = 1 }
	for _, owned in data.companions do owned.gear = {} end
	act("autoEquip"); task.wait(0.1)
	if gui.WindowHolder.Window.Visible then press("✕") end
	press("Card1"); press("All")
	bag(button("SlotRing")).MouseButton2Click:Fire(); task.wait(0.05)
	check(data.companions.l1.gear.Ring == nil and data.companions.l1.gear.Weapon == "Weapon_Epic", "right click empties the slot")
	bag(button("Weapon_Epic")).MouseButton2Click:Fire(); task.wait(0.05)
	check(data.companions.l1.gear.Weapon == nil, "right click works in the bag too")
	bag(button("SlotRing")).MouseButton2Click:Fire()
end
local finalZone = data.zone

-- Leaving saves, and coming back restores.
bag(Players).PlayerRemoving:Fire(player)
task.wait(0.2)
local record = saved["player_" .. player.UserId]
check(record and record.data.zone == finalZone and record.lock == nil, "leaving saves and unlocks")
record.lock = { server = "server-b", time = os.time() }
local before = record.data.cash
loaded[server.Profiles:GetFullName()].save(profile, false)
check(saved["player_" .. player.UserId].data.cash == before and saved["player_" .. player.UserId].lock.server == "server-b", "cannot overwrite another server's lock")

finish()
