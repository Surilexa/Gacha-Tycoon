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
-- The hairstyles and outfit sets, as if they had just been imported. A place that has the real ones keeps those.
local meshPieces = luau.load(game:GetService("ReplicatedStorage").Shared.OutfitMeshes.Source, { environment = { Vector3 = Vector3 } })()
if not game:GetService("ReplicatedStorage"):FindFirstChild("OutfitMeshes") then
	for _, model in require("./meshes")(roblox, meshPieces, true) do model.Parent = game:GetService("Workspace") end
end
if process.args[5] == "rewards" then -- the season pass as if it were for sale
	local config = game:GetService("ReplicatedStorage").Shared.GameConfig
	config.Source = config.Source:gsub("Ends = (%d+), ProductId = 0", "Ends = %1, ProductId = 4242")
end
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
event("RunService", "Heartbeat"); event("Player", "CharacterAdded"); event("Player", "CharacterAppearanceLoaded"); event("UserInputService", "InputBegan"); event("UserInputService", "InputChanged"); event("UserInputService", "InputEnded"); event("GuiObject", "InputBegan"); event("GuiObject", "TouchPinch")
roblox.implementProperty("Instance", "SimContent", function() return roblox.Vector2.new(0, 900) end); roblox.implementProperty("Instance", "SimSize", function(i) return if i.Name == "Content" then roblox.Vector2.new(720, 410) else roblox.Vector2.new(300, 300) end)
roblox.implementMethod("TextService", "GetTextSize", function(_, content, size) return roblox.Vector2.new(#content * size * 0.52, size) end)
roblox.implementProperty("Instance", "SimAbsolute", function(i) return if i:IsA("ScreenGui") then roblox.Vector2.new(0, 0) else roblox.Vector2.new(420, 260) end)
event("Instance", "Destroying")
event("GuiObject", "MouseMoved"); event("GuiObject", "MouseEnter"); event("GuiObject", "MouseLeave"); event("TextBox", "Focused"); event("TextBox", "FocusLost")
event("RunService", "RenderStepped"); event("RemoteEvent", "OnClientEvent"); event("UnreliableRemoteEvent", "OnClientEvent"); event("Instance", "ChildAdded"); event("Instance", "DescendantAdded"); event("Instance", "ChildRemoved")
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
-- What an avatar is made of. The tester's own has a body of its own and is very tall.
local function description()
	local look = Instance.new("HumanoidDescription")
	for _, name in { "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" } do look[name] = 77 end
	look.HeightScale = 1.05; look.BodyTypeScale = 1
	return look
end
local applied = {} -- [humanoid] = the descriptions it was given, the newest last
roblox.implementMethod("Humanoid", "GetAppliedDescription", function(h) local list = applied[h] or {}; return (list[#list] or description()):Clone() end)
roblox.implementMethod("Humanoid", "ApplyDescription", function(h, look)
	task.wait(0.05) -- as long as Roblox needs
	applied[h] = applied[h] or {}; table.insert(applied[h], look)
end)
roblox.implementMethod("Player", "HasAppearanceLoaded", function() return true end)
roblox.implementMethod("Players", "GetHumanoidDescriptionFromUserId", description)
roblox.implementMethod("Players", "CreateHumanoidModelFromDescription", function()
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
roblox.implementMethod("Workspace", "GetServerTimeNow", function() return os.time() end)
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
CHAT = true -- whether the chat is on screen
roblox.implementMethod("StarterGui", "SetCoreGuiEnabled", function(_, kind, on) if tostring(kind):find("Chat") then CHAT = on end end)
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
stored("MarketplaceService", "ProcessReceipt"); event("MarketplaceService", "PromptGamePassPurchaseFinished")
local ownedPasses = {}
roblox.implementMethod("MarketplaceService", "UserOwnsGamePassAsync", function(_, _, id) return ownedPasses[id] == true end)
roblox.implementMethod("MarketplaceService", "PromptGamePassPurchase", function() end)
roblox.implementMethod("MarketplaceService", "GetProductInfo", function() return { PriceInRobux = 149 } end)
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
		:gsub("gui%.AbsoluteSize", "SIM.ScreenSize"):gsub("screen%.AbsoluteSize", "SIM.ScreenSize"):gsub("owner%.AbsoluteSize", "Vector2.new(60, 16)"):gsub("card%.Picture%.AbsoluteSize", "Vector2.new(64, 64)"):gsub("button%.AbsoluteSize", "Vector2.new(50, 58)"):gsub("content%.AbsoluteSize", "content.SimSize"):gsub("item%.AbsoluteSize", "item.SimSize"):gsub("(%w)%.AbsoluteSize", "%1.SimSize"):gsub("%.AbsoluteContentSize", ".SimContent"):gsub("%.AbsolutePosition", ".SimAbsolute"):gsub("UserInputService%.(%a+)Enabled", "SIM.%1")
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

task.delay(240, function()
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
	for index = #watched, 1, -1 do
		local entry = watched[index]
		-- Something destroyed is no longer watched, as in the real engine.
		local there, value = pcall(entry.instance.GetAttribute, entry.instance, entry.name)
		if not there then table.remove(watched, index); continue end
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
do -- Three heroes to begin with, and any of them in the team.
	local first, seen = data.equipped[1], {}
	check(#data.equipped == 1 and data.companions[first] ~= nil and data.companions.c1 ~= nil and data.companions.c2 ~= nil and data.companions.c3 ~= nil, "a new player owns the three commons")
	check(player:GetAttribute("Equipped") == first, "the picked one is out")
	for _ = 1, 200 do local new = loaded[server.Profiles:GetFullName()].newData(); seen[new.equipped[1]] = (seen[new.equipped[1]] or 0) + 1; check(new.companions[new.equipped[1]] ~= data.companions[new.equipped[1]], "nobody shares heroes") end
	check((seen.c1 or 0) > 35 and (seen.c2 or 0) > 35 and (seen.c3 or 0) > 35, "each about as often")
	data.companions, data.equipped = { c1 = { level = 1, dupes = 0 } }, { "c1" } -- the rest starts with just one
	loaded[server.Battle:GetFullName()].forget(player)
end
data.upgrades.range = 3 -- the fights below count on the full attack range
check(data.settings.speed == 1 and player:GetAttribute("Pace") == 0.5, "everyone starts at 1x, which is half speed")
act("speed", 2); data.settings.speedPicked = process.args[5] ~= "guide" -- the times in the checks below are those of full speed
check(player:GetAttribute("Pace") == 1 and act("speed", 3) == false and act("speed", "2") == false, "2x is full speed, and there is nothing beyond")
if process.args[5] ~= "guide" then data.guide = loaded[game:GetService("ReplicatedStorage").Shared.Guide:GetFullName()].Over; data.starterPull = true end -- and everything on not being new

-- Nobody fights before the player has walked a little. A teleport does not count.
do
	local near = nil
	for _, m in env.workspace.Mobs:GetChildren() do if not m:GetAttribute("Boss") then near = m end end
	local from = near.CFrame.Position + Vector3.new(0, 0, 9)
	root.CFrame = CFrame.new(from); task.wait(0.8)
	check(player:GetAttribute("Target") == nil, "companions wait for the first steps")
	for index = 1, 5 do root.CFrame = CFrame.new(from + Vector3.new(index * 2, 0, 0)); task.wait(0.13) end
	task.wait(0.3)
	check(player:GetAttribute("Target") ~= nil, "and fight after them")
	local action = game:GetService("ReplicatedStorage").Remotes.Action
	check(action:InvokeServer("hold") and data.settings.hold, "the team can hold back"); task.wait(0.3)
	check(player:GetAttribute("Target") == nil, "and then leaves monsters alone")
	action:InvokeServer("hold"); task.wait(0.3)
	check(player:GetAttribute("Target") ~= nil, "until it may attack again")
	root.CFrame = CFrame.new(player:GetAttribute("Center") + Vector3.new(-50, 3, 0)); task.wait(0.5)
	data.cash, data.xp, data.level = 0, 0, 1
	loaded[server.Drops:GetFullName()].forget(player); data.cash = 0
end

-- Exploits must be refused.
for _, attempt in { { "rollTicket", "gear" }, { "combineAll", {} }, { "combineAll", { banner = "gear", rarities = 3 } }, { "recycleAll", { banner = "gear" } }, { "useItem", "pet_drake" }, { "useItem", 4 }, { "roll", 1 }, { "roll", { banner = "gear", count = 1, tier = 1 } }, { "roll", { banner = "gear", count = 1, tier = 2 } }, { "rollSelector", 1 }, { "pickHero", "c1" }, { "pickHero", "x1" }, { "borrow", { from = 50, id = "x1" } }, { "teleport", 1 }, { "roll", { banner = "gear", count = -5, tier = 1 } }, { "roll", { banner = "x", count = 1 } }, { "wear", { companion = "c1", gear = "Weapon_Legendary" } }, { "takeOff", { companion = "c1", slot = "Weapon" } }, { "equip", "l1" }, { "train", {} }, { "train", { id = "c1", levels = 1 } }, { "train", { id = "c1", levels = 3 } }, { "train", { id = "c1", levels = -1 } }, { "travel", 3 }, { "travel", 1.5 }, { "buySlot" } } do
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
		for _, key in { "BackgroundTransparency", "Text", "TextSize", "TextTransparency", "LayoutOrder", "Visible", "Scale", "Thickness", "Transparency", "ImageTransparency", "Rotation", "ZIndex", "ClipsDescendants" } do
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
		local camera = i.ClassName == "ViewportFrame" and i:FindFirstChildWhichIsA("Camera")
		if camera then -- what it shows, for a 3D view
			node.View = { camera = { camera.CFrame:GetComponents() }, fov = camera.FieldOfView, parts = {} }
			for _, part in i:GetDescendants() do
				if part:IsA("BasePart") and part.Transparency < 1 then
					local shape = if part:IsA("MeshPart") then "Mesh" elseif part:IsA("WedgePart") then "Wedge" elseif part:FindFirstChildWhichIsA("SpecialMesh") then "Ball" elseif part.ClassName == "Part" then part.Shape.Name else "Block"
					table.insert(node.View.parts, { shape, part.Size.X, part.Size.Y, part.Size.Z, { part.CFrame:GetComponents() }, { part.Color.R, part.Color.G, part.Color.B }, part.Material.Name, part.Transparency, part.Name })
				end
			end
		elseif i.ClassName ~= "ViewportFrame" then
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
	do
		local F, seen, counts = loaded[game:GetService("ReplicatedStorage").Shared.Formulas:GetFullName()], {}, { 0, 0, 0, 0, 0 }
		for zone = 1, 1000 do
			local layout = F.layout(zone); seen[zone] = layout; counts[layout] += 1
			check(layout ~= seen[zone - 1] and layout ~= seen[zone - 5], "zone " .. zone .. " looks different from the last one and from the last of its theme")
		end
		for layout, count in counts do check(count == 200, "every layout is used as often: " .. count) end
	end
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
				local flat = part.Name == "Bank" or part.Name == "Trail" or part.Name == "Patch" or part.Name == "BossGround" or part.Name == "Bridge" or part.Name == "Floor" or part.Name:match("^Portal") or part.Name == "Wall"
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
do -- Nothing found by luck, or the counts below would change.
	local chests = loaded[game:GetService("ReplicatedStorage").Shared.GameConfig:GetFullName()].Chests
	chests.First, chests.BossChance = 1e6, 0
	data.accessories = { owned = {}, worn = {} }
end
-- The slow, independent parts can run on their own, side by side: a fourth argument names the only one to run.
local only = process.args[5]
local function part(name) return not only or only == name end
-- A brand new player, step by step.
if only == "guide" then
	local Guide, F = loaded[game:GetService("ReplicatedStorage").Shared.Guide:GetFullName()], loaded[game:GetService("ReplicatedStorage").Shared.Formulas:GetFullName()]
	local gui = player.PlayerGui.GameInterface
	local top, bottom, card, inside = gui.Hud.MenuIcons.Buttons, gui.Hud.CornerIcons.Buttons, gui.Hud.GuideCard, gui.WindowHolder.Window
	local function press(name)
		for _, b in gui:GetDescendants() do if b:IsA("TextButton") and (b.Name == name or (b:FindFirstChild("Label") and b.Label.Text == name)) then bag(b).Activated:Fire(); task.wait(0.1); frame(); return end end
		error("no button " .. name)
	end
	local function settle() task.wait(1.4); for _ = 1, 6 do frame(); task.wait(0.05) end end
	local function around() for _, item in gui:GetDescendants() do if item.Name == "Pointer" then return item.Parent end end return nil end
	local function seen() local list = {}; for _, place in { top, bottom } do for _, b in place:GetChildren() do if b.Visible then table.insert(list, b.Name) end end end; table.sort(list); return table.concat(list, " ") end
	data.companions = { c1 = { level = 1, dupes = 0 }, c2 = { level = 1, dupes = 0 }, c3 = { level = 1, dupes = 0 } }; data.equipped = { "c1" }; data.settings.hold = true
	data.stats.kills, data.cash, data.xp, data.stats.menus, data.starterPull = 0, 0, 0, {}, false; root.CFrame = CFrame.new(player:GetAttribute("Center") + Vector3.new(0, 3, 0)) -- away from the portal
	if inside.Visible then press("✕") end
	act("devStat", { stat = "zone", step = 0 }); data.guide = 1; settle()
	check(data.guide == 1 and seen() == "Companions Zones", "a new player sees two buttons: " .. seen())
	check(card.Visible and card.Face.Title.Text == "Defeat 3 monsters" and not gui.Hud.DamageChart.Visible and around() == nil, "and one thing to do"); check(not bottom.Companions.Badge.Visible and not gui.Hud.MenuIcons.Visible, "no mark on Companions yet, and nothing at the top"); snapshot("guide-start")
	data.stats.kills = 3; settle()
	check(data.guide == 2 and data.cash == 10 and gui.Toast.Text:find("Done: Defeat 3 monsters", 1, true) ~= nil, "a finished step gives its reward: " .. gui.Toast.Text)
	data.cash = 40; settle()
	check(data.guide == 3 and around() == bottom.Companions, "on to levels"); snapshot("guide-companions")
	press("Companions"); task.wait(0.3); frame()
	check(inside.Help.Visible and around() == nil, "a first visit explains the menu"); snapshot("guide-tips")
	press("GotIt"); task.wait(0.3); frame()
	check(not inside.Help.Visible and around() and around().Name == "LevelUp" and around().Parent.LayoutOrder == 2, "then it shows what to press: the level button of the first hero"); snapshot("guide-level")
	press("✕"); press("Companions"); check(not inside.Help.Visible, "only the first time"); press("?"); check(inside.Help.Visible, "and again when asked"); press("GotIt"); press("✕")
	data.companions.c1.level = 2; data.cash = 500; settle()
	check(data.guide == 4 and gui.Hud.Team.Speed.Visible and around() == gui.Hud.Team.Speed and card.Face.Title.Text == "Pick your game speed", "then the game speed"); snapshot("guide-speed")
	press("GuideOpen"); check(inside.Help.Visible and inside.Help.Tips.Title.Text == "Game speed", "with its own explanation"); snapshot("guide-speed-tips"); press("GotIt"); press("✕")
	press("Speed1.5"); check(data.settings.speed == 1.5 and gui.Toast.Text == "Fights run at 1.5x now." and math.abs(player:GetAttribute("Pace") - 0.75) < 1e-9, "a press picks it: " .. gui.Toast.Text); settle(); snapshot("guide-speed-picked")
	check(data.guide == 5 and around() == bottom.Zones, "on to zones"); snapshot("guide-zone"); press("Zones"); press("GotIt"); task.wait(0.3); frame()
	check(around() and around().Name == "NextZone", "the next zone is marked"); snapshot("guide-zones"); bag(around()).Activated:Fire(); press("✕"); settle()
	check(data.guide == 6 and data.best == 2 and seen() == "Companions Profile Rewards Upgrades Zones" and gui.Hud.DamageChart.Visible, "zone 2 opens more: " .. seen())
	check(act("rollStarter") == false, "no free pull before its step")
	press("Upgrades"); press("GotIt"); task.wait(0.3); frame(); check(around() and around().Name == "BuySlot", "the slot is marked"); snapshot("guide-slot"); bag(around()).Activated:Fire(); press("✕"); settle()
	check(data.guide == 7 and data.slots == 2 and seen():find("Gacha") ~= nil and around() == top.Gacha and top.Gacha.Badge.Visible, "a second slot, and now the gacha: " .. seen()); snapshot("guide-gacha")
	press("Gacha"); press("GotIt"); task.wait(0.3); frame(); check(around() and around().Name == "FREE TEN PULL", "the free pull is marked"); snapshot("guide-pull")
	local cash, rolls = data.cash, data.stats.rolls; press("FREE TEN PULL"); task.wait(0.5); frame()
	local epics, copies = 0, 0; for id, owned in data.companions do copies += 1 + owned.dupes; if F.rank(F.getCompanion(id).Rarity) >= 4 then epics += 1 end end
	check(epics >= 1 and copies == 13 and data.cash >= cash and data.stats.rolls == rolls + 10 and data.starterPull, "ten heroes for free, one Epic: " .. epics .. " " .. copies); snapshot("guide-reveal")
	check(act("rollStarter") == false, "only once"); for _, module in loaded do if type(module) == "table" and module.play and module.close and module.onChange then module.close() end end
	press("✕"); settle(); check(data.guide == 8 and around() == bottom.Companions, "on to the squad: " .. data.guide)
	press("Companions"); task.wait(0.3); frame(); check(around() and around().Label.Text == "Add", "someone to add"); snapshot("guide-squad"); bag(around()).Activated:Fire(); press("✕"); settle()
	check(data.guide == 9 and #data.equipped == 2, "two heroes"); data.gear.Weapon_Common, data.gearFound.Weapon_Common = 1, 1; act("devStat", { stat = "zone", step = 0 }); settle(); task.wait(0.3); frame()
	check(data.guide == 10 and around() == gui.Hud.Team.Helpers:GetChildren()[1] or (around() and around().Label.Text:find("Auto") ~= nil), "gear to put on"); snapshot("guide-gear")
	act("autoEquip"); settle(); check(data.guide == 11 and seen():find("Forge") ~= nil, "worn: " .. seen())
	data.companions.c1.level = 10; settle(); check(data.guide == 12 and data.dust >= 25, "level 10"); data.stats.bosses = 1; settle()
	local golden = data.golden; data.zone, data.best = 5, 5; settle()
	check(data.guide == Guide.Over and data.golden == golden + 1, "the end: " .. data.guide); act("devStat", { stat = "zone", step = 0 }); settle()
	check(card.Visible and card.Face.Kicker.Text == "NEXT GOAL" and around() == nil, "then come goals: " .. card.Face.Title.Text); snapshot("guide-goal")
	press("GuideTips"); snapshot("guide-all"); press("✕"); press("GuideAway"); check(not card.Visible and gui.Hud.GuidePill.Visible, "the card can be put away"); press("GuidePill"); check(card.Visible, "and comes back")
	-- The buttons at the bottom.
	press("Rewards"); press("✕"); local most = 0; for _ = 1, 90 do task.wait(0.05); frame(); most = math.max(most, math.abs(top.Rewards.Icon.Rotation)) end
	check(most > 5, "the gift shakes while there is something to claim: " .. most)
	data.login.last, data.login.claimed = F.today(), 1; act("devStat", { stat = "zone", step = 0 }); task.wait(0.1); most = 0; for _ = 1, 90 do task.wait(0.05); frame(); most = math.max(most, math.abs(top.Rewards.Icon.Rotation)) end
	check(most == 0, "and rests afterwards: " .. most)
	press("Tuck"); check(not bottom.Visible, "the bottom buttons fold away"); snapshot("guide-tucked"); press("Tuck"); check(bottom.Visible, "and come back")
	-- Someone who skips, and older saves.
	press("Shop"); press("✕"); data.guide, data.best, data.zone = 1, 1, 1; act("devStat", { stat = "zone", step = 0 }); settle(); data.guide = 2; act("skipGuide"); check(data.guide == Guide.Over, "the first steps can be skipped"); settle(); check(top.Shop.Visible and not top.Shop.Badge.Visible, "and then nothing shouts for attention"); snapshot("guide-skipped")
	for step, rule in Guide.Steps do check(#rule.Text <= 66 and #rule.Title <= 34, "step " .. step .. " fits the card") end
	for _, name in Guide.Order do check(Guide.Tips[name] ~= nil and #Guide.Tips[name][2] <= 6, name .. " has tips"); for _, tip in Guide.Tips[name][2] do check(#tip <= 90, "a short tip: " .. tip) end end
	check(act("visit", "Gear") and act("visit", "Nope") == false and act("visit", 5) == false, "only real menus count")
	finish()
end
-- The game speed: everything in a fight slows down together.
if only == "speed" then
	local C, F = loaded[game:GetService("ReplicatedStorage").Shared.GameConfig:GetFullName()], loaded[game:GetService("ReplicatedStorage").Shared.Formulas:GetFullName()]
	local Arenas, Battle, Clock, Profiles, Mobs = loaded[server.Arenas:GetFullName()], loaded[server.Battle:GetFullName()], loaded[server.Clock:GetFullName()], loaded[server.Profiles:GetFullName()], loaded[server.Mobs:GetFullName()]
	local gui, arena = player.PlayerGui.GameInterface, Arenas.of(player)
	data.companions, data.equipped, data.settings.autoUltimate = { e3 = { level = 100, dupes = 0 }, c1 = { level = 30, dupes = 0 } }, { "e3", "c1" }, false
	data.magnet, data.slots = 3, 4; act("devStat", { stat = "zone", step = 0 })
	for step = 1, 8 do root.CFrame = CFrame.new(player:GetAttribute("Center") + Vector3.new(step * 2 - 16, 3, 0)); task.wait(0.13) end
	local swings, periods, total = 0, {}, 0
	bag(game:GetService("ReplicatedStorage").Remotes.Attack).OnClientEvent:Connect(function(_, id, _, _, _, _, period) if id == "c1" then swings += 1; periods[period] = true end end)
	local function measure(speed)
		act("speed", speed); for _, m in arena.mobs do m.health, m.maxHealth, m.pending = 1e12, 1e12, 0 end
		task.wait(1.5); swings = 0; local wait, time = Battle.ultimateWaits(player, data).e3, Clock.now(arena.clock)
		for _ = 1, 60 do task.wait(0.1); frame() end
		return swings, wait - Battle.ultimateWaits(player, data).e3, Clock.now(arena.clock) - time
	end
	local rows = {}
	for _, speed in C.Speed.Choices do rows[speed] = { measure(speed) }; print("at", speed, rows[speed][1], "attacks, ultimate charged", rows[speed][2], "time", rows[speed][3]) end
	check(math.abs(rows[1][1] / rows[2][1] - 0.5) < 0.12 and math.abs(rows[1.5][1] / rows[2][1] - 0.75) < 0.12, "attacks follow the speed")
	check(math.abs(rows[1][2] - rows[1][3]) < 0.2 and math.abs(rows[1][3] / rows[2][3] - 0.5) < 0.05 and math.abs(rows[1.5][3] / rows[2][3] - 0.75) < 0.05, "ultimates and the time too")
	-- The ability bars and the clock on screen.
	check(gui.Hud.Team.Speed.Visible and gui.Hud.Team.Speed.Speed2.BackgroundColor3 == loaded[game:GetService("StarterPlayer").StarterPlayerScripts.Client.Theme:GetFullName()].Good, "the picked speed is lit"); snapshot("speed")
	-- Another zone has its own clock: what a hero waits for does not change by going there.
	act("speed", 1); task.wait(2); local waits = Battle.ultimateWaits(player, data).e3; Clock.setPace(arena.clock, 40); task.wait(1.2); Clock.setPace(arena.clock, 0.5)
	local before = Battle.ultimateWaits(player, data).e3; data.zone, data.best, data.settings.hold = 2, 2, true; check(act("travel", 2), "to zone 2"); local after = Battle.ultimateWaits(player, data).e3
	check(math.abs(after - before) < 0.3 and player:GetAttribute("Pace") == 0.5, "waits come along: " .. waits .. " " .. before .. " " .. after)
	arena = Arenas.of(player)
	-- A click marks the enemy for a second, and the mark goes with it.
	local prey; for _, m in arena.mobs do if not m.boss then prey = m.body; m.health, m.maxHealth = 1e12, 1e12 end end
	bag(env.workspace.Mobs).ChildAdded:Fire(prey); local marks = env.workspace.TargetMarks; bag(prey.ClickDetector).MouseClick:Fire(player)
	check(#marks:GetChildren() == 27, "a circle and an arrow around a clicked enemy: " .. #marks:GetChildren())
	local middle = Vector3.zero; for index = 1, 24 do middle += marks:GetChildren()[index].CFrame.Position / 24 end
	check(((middle - prey.CFrame.Position) * Vector3.new(1, 0, 1)).Magnitude < 0.1 and math.abs(middle.Y - (prey.CFrame.Position.Y - prey.Size.Y / 2)) < 0.3, "at its feet")
	fs.writeFile("/tmp/w/target.rbxm", roblox.serializeModel({ marks }))
	local flips, was, left2 = 0, false, 2; while left2 > 0 and #marks:GetChildren() > 0 do frame(); local on = #marks:GetChildren() > 0 and marks:GetChildren()[1].Transparency == 0; if on and not was then flips += 1 end; was = on; left2 -= task.wait(0.03) end
	check(flips == 3 and #marks:GetChildren() == 0, "it blinks three times and is gone: " .. flips)
	bag(prey.ClickDetector).MouseClick:Fire(player); bag(prey.ClickDetector).MouseClick:Fire(player); check(#marks:GetChildren() == 27, "never two at once")
	-- The boss timer.
	local boss; for _, m in arena.mobs do if m.boss then boss = m end end
	boss.health, boss.maxHealth = 1e15, 1e15; Mobs.hurt(boss, player, 1); local left = boss.finish - Clock.now(arena.clock); task.wait(3)
	check(math.abs(left - (boss.finish - Clock.now(arena.clock)) - 1.5) < 0.15 and left > 59, "the boss clock runs at half speed")
	-- In a group the slowest one counts.
	local real, other = Profiles.get, Instance.new("Folder")
	Profiles.get = function(who) if who == other then return { data = { settings = { speed = 1.5 } } } end; return real(who) end
	arena.players[other] = true; local _, runs = act("speed", 2); check(runs == 1.5 and other:GetAttribute("Pace") == 0.75, "a group runs at its slowest speed")
	for _, b in gui.Hud.Team.Speed:GetChildren() do if b.Name == "Speed2" then bag(b).Activated:Fire() end end; task.wait(0.1)
	check(gui.Toast.Text:find("runs at 1.5x", 1, true) ~= nil, "and says so: " .. gui.Toast.Text); arena.players[other] = nil; Profiles.get = real
	check(Arenas.updatePace(arena) == 1, "alone it is full speed again")
	-- Players from before: the card shows them the buttons once.
	data.settings.speedPicked = false; act("devStat", { stat = "zone", step = 0 }); task.wait(0.4); frame(); task.wait(0.3); frame()
	check(gui.Hud.GuideCard.Face.Title.Text == "Pick your game speed" and gui.Hud.Team.Speed:FindFirstChild("Pointer") ~= nil, "someone who knows the game is shown it too"); snapshot("speed-goal")
	act("speed", 1); task.wait(0.4); frame(); check(gui.Hud.GuideCard.Face.Title.Text ~= "Pick your game speed" and not gui.Hud.Team.Speed:FindFirstChild("Pointer"), "only once")
	-- The free vac pet.
	check(C.MagnetPet[3].Radius == 18 and F.vac(F.vacNumber(data)).Radius == 18, "the free vac pet reaches 18 studs")
	for _, item in C.Shop do if item.Radius then check(item.Radius > 18 and item.Rate > C.MagnetPet[3].Rate, item.Name .. " is better") end end
	data.passes.vac_royal = true; act("devStat", { stat = "zone", step = 0 }); task.wait(0.2)
	for _, b in gui.Hud.CornerIcons.Buttons:GetChildren() do if b.Name == "Upgrades" then bag(b).Activated:Fire() end end; task.wait(0.2)
	local said = false; for _, label in gui.WindowHolder.Window.Content:GetDescendants() do said = said or (label:IsA("TextLabel") and label.Text == "Fetches coins within 18 studs, 6 a second") end
	check(said, "Upgrades tells about the free one, also next to a bought one"); snapshot("speed-upgrades"); data.passes.vac_royal = nil
	finish()
end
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
		local function at() -- the server may have told everyone about the real team meanwhile
			if player:GetAttribute("Equipped") ~= companion.Id then
				player:SetAttribute("Equipped", companion.Id)
				for _ = 1, 180 do frame() end
			end
			thing = if companion.Model then modelOf(companion.Model) else followers:FindFirstChild(companion.Name)
			return if companion.Model then thing.Root.CFrame.Position else thing.CFrame.Position
		end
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
				Punch = "Punch", Maul = "Claw", Stormcut = "Slash", Snowcut = "Slash", Rimecleave = "Slash", Bloodfire = "Slash", Rend = "Rend", Puppet = "Tracer", Radiance = "Radiance", Jabs = "Jab", Theorem = "Number", Crossfire = "Crossfire", Snipe = "Beam", Roses = "Petal", Chakram = "Chakram", Cleave = "Slash", Spear = "Spear", Foxfire = "Foxfire", Reap = "Slash", Sunblade = "Ray", Lance = "Lance" }
			check(seen[looks[companion.Vfx or "Shot"]], companion.Name .. " shows its attack")
			check((seen.Field == true) == (companion.Vfx == "Stars" or companion.Vfx == "Roses" or companion.Vfx == "Thorns" or companion.Vfx == "Fireball"), companion.Name .. " has a circle only if its spell makes one")
			print(companion.Name, companion.Vfx, "most glowing blocks at once", most)
		end
		player:SetAttribute("Target", nil)
		for _ = 1, 150 do frame() end
		for _, part in env.workspace.Spells:GetChildren() do check(part.Transparency == 1, companion.Name .. " leaves nothing behind: " .. part.Name) end
		if companion.Model then
			check(companion.Height >= 5 and companion.Height <= 8, companion.Name .. " has a height that fits a person")
			local drawn = thing.Head.CFrame.Position.Y - thing.Root.CFrame.Position.Y -- the neck, at 4.6 of 5.82 studs
			check(math.abs(drawn / (companion.Height * 0.9 * 4.6 / 5.82) - 1) < 0.1, companion.Name .. " is drawn at that height, neck at " .. drawn)
			check(math.abs(at().Y) < 0.7, companion.Name .. " stands on the ground, not at " .. at().Y)
			local view = theme.portrait(companion.Id, roblox.UDim2.new(), roblox.UDim2.fromOffset(40, 40)):FindFirstChildWhichIsA("ViewportFrame")
			check(view and view:FindFirstChildWhichIsA("Model"), companion.Name .. " has a profile picture")
		end
		-- Its big abilities, one after another, and the first one spreading the ordinary attack.
		local spots = { { at = mob.CFrame.Position, width = mob.Size.X } }
		for index = 1, 4 do table.insert(spots, { at = mob.CFrame.Position + Vector3.new(index * 4 - 10, 0, 12), width = 4 }) end
		local look = config.Abilities[companion.Id] or config.Abilities[companion.Class]
		local casts = { Meteor = "Meteor", Rain = "Star", Whirl = "Whirl", Eruption = "Spike", Barrage = "Barrage", Each = "Shockwave", Thunder = "Arc", Swords = "Sword", Pack = "Wolf",
			Flare = "Flare", Threads = "String", Shards = "Ice", Soul = "Soul", Leap = "Leap", Cull = "Cull", Petals = "Crescent", Sunrise = "Sun", Horizon = "Horizon", Shackles = "Chain", Warcry = "Warcry", Quake = "Quake", Cradle = "String", Waltz = "String", Cyclone = "Cyclone", Gunspin = "Gunspin", Chains = "Chain", Dome = "Number", Spires = "Ice", Palace = "Ice", Soldiers = "Soldier", Legion = "Soldier", Soldier = "Soldier", Meltdown = "Meltdown", Columns = "Column", Cuts = "Flicker", Shots = "Flicker", Breath = "Breath", Strafe = "Breath", Crescents = "Bloom", Frostbloom = "Bloom", Flurry = "Flurry", Ridge = "Ice", Coil = "Coil", Frostbreath = "Breath" }
		for index, ability in look do
			if (ability.Every or ability.Look) and ability.Kind ~= "Ultimate" then
				local seenCast, most = {}, 0
				send(remotes.Cast, player, companion.Id, spots, index, 1, { player })
				task.wait(0.4)
				for _ = 1, math.max(100, ((ability.Duration or 0) + ((ability.Strikes or 0) + (ability.Waves or 0)) * (ability.Gap or 0)) * 60 + (if ability.Waves then 120 else 60)) do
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
		local giant, tallest, highest, farthest = false, 0, 0, 0
		for step = 1, math.max(215, math.ceil(60 * (if look[3].Lingers then math.max(look[3].Impact + look[3].Waves * look[3].Gap, look[3].Length) + 0.8 else look[3].Length + 0.2))) do
			frame()
			local showing = 0
			for _, part in env.workspace.Spells:GetChildren() do
				if part.Transparency < 1 then showing += 1; blocks[part.Name] = true; wide = math.max(wide, apart(part.CFrame.Position, player:GetAttribute("Center"))) end
			end
			busiest = math.max(busiest, showing)
			if companion.Model then highest, farthest = math.max(highest, thing.Root.CFrame.Position.Y), math.max(farthest, apart(at(), root.CFrame.Position)) end
			local model = look[3].Model and env.workspace:FindFirstChild(look[3].Model)
			if model then
				giant = true
				for _, part in model:GetChildren() do if part.Name == "Horn" or part.Name == "Halo" then tallest = math.max(tallest, part.Size.Y) end end
			end
		end
		check(wide > 40 and busiest > 20 and busiest <= 340, companion.Name .. " fills the arena with its ultimate: " .. wide .. " studs, " .. busiest .. " blocks")
		if companion.Id == "x3" or companion.Id == "e6" or companion.Id == "x5" then check(highest > 14, companion.Name .. " takes to the sky: " .. highest) end
		if companion.Id == "x2" or companion.Id == "l7" then check(farthest > 14, companion.Name .. " appears elsewhere: " .. farthest) end
		check(giant == (look[3].Model ~= nil), companion.Name .. " shows a giant only if it has one")
		for _ = 1, 20 do frame() end
		check(not look[3].Model or not env.workspace:FindFirstChild(look[3].Model), "the giant leaves again")
		if companion.Rarity == "Ultimate" or companion.Rarity == "Legendary" or companion.Rarity == "Common" then print(companion.Name, config.Ultimates[companion.Id][1], "most blocks at once", busiest) end
		-- Frames run faster than the clock here, and Orrin's gift to the team waits for the clock.
		if companion.Id == "x4" then task.wait(look[3].Impact + 0.2); for _ = 1, 80 do frame() end end
		for _ = 1, 60 do frame() end
		check(apart(at(), root.CFrame.Position) < 9 and (not companion.Model or thing.Root.CFrame.Position.Y < 3), companion.Name .. " comes back after its ultimate")
		for _, part in env.workspace.Spells:GetChildren() do check(part.Transparency == 1, companion.Name .. " ultimate leaves nothing behind: " .. part.Name) end
	end
	do -- The wyrm lies around the neck and goes wherever the shoulders go, on any body.
		local pets, torso = player:GetAttribute("Pets"), character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
		local size0, at0 = torso.Size, torso.CFrame
		player:SetAttribute("Pets", "pet_wyrm")
		for _, size in { Vector3.new(2, 1.6, 1), Vector3.new(3, 2.4, 1.5) } do
			torso.Size, torso.CFrame = size, CFrame.new(40, 9, 12) * CFrame.Angles(0, 1, 0)
			for _ = 1, 30 do frame() end
			local wyrm = modelOf("Celestial Wyrm")
			local neck = torso.CFrame * CFrame.new(0, size.Y / 2 - 4 * size.X / 2, 0)
			check(wyrm and (wyrm.Root.CFrame.Position - neck.Position).Magnitude < 0.01, "the wyrm rests on its owner's shoulders")
			check(wyrm and math.abs(wyrm.Body.Body.C0.Position.Y - 4 * size.X / 2) < 0.2, "and is made to fit: " .. (wyrm and wyrm.Body.Body.C0.Position.Y or 0))
		end
		torso.Size, torso.CFrame = size0, at0; player:SetAttribute("Pets", pets); frame()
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
check(mobs:GetChildren()[1].Health.Frame.Amount.Text:match("^%d+ / %d+$"), "mobs show their max HP")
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
do -- Out of time, the boss starts over and the team leaves it alone until the next click.
	local rules, arena1 = loaded[game:GetService("ReplicatedStorage").Shared.GameConfig:GetFullName()].Boss, loaded[server.Arenas:GetFullName()].of(player)
	local mob1; for _, m in arena1.mobs do if m.boss then mob1 = m end end
	check(boss:GetAttribute("TimeLeft") > 50 and boss:GetAttribute("TimeLeft") <= 60, "the clock runs from 60 seconds")
	check(player.PlayerGui.GameInterface.Hud.BossBar.Clock.Visible, "and shows on the boss bar")
	mob1.finish = os.clock(); task.wait(1.2)
	check(mob1.health == mob1.maxHealth and boss:GetAttribute("Health") == 1 and player:GetAttribute("Target") ~= boss.Name, "out of time, the boss is as good as new")
	task.wait(rules.Rest)
	bag(boss.ClickDetector).MouseClick:Fire(player)
	for _ = 1, 20 do task.wait(0.25); if mob1.finish then break end end
	check(mob1.health < mob1.maxHealth and mob1.finish ~= nil, "a new click starts a new fight")
	local F1 = loaded[game:GetService("ReplicatedStorage").Shared.Formulas:GetFullName()]
	for _, zone in { 1, 4, 5, 6, 40, 999 } do
		local share = F1.boss(zone).cash / F1.zone(zone + 1).UnlockCost
		check(share >= 0.75 and share < 1, "a boss pays most of the next zone, not all: zone " .. zone .. " " .. share)
		check(F1.mobHealth(F1.zone(zone + 1).MinLevel) / F1.mobHealth(F1.zone(zone).MaxLevel) > 1.3, "a new zone is a real step up")
	end
end
local gearBefore, cashBefore = gearCount(), data.cash
data.companions.c1.level = 90
task.wait(3.5); frame()
check(gearCount() == gearBefore + 1, "boss drops one piece of gear, got " .. gearCount() - gearBefore)
root.CFrame = CFrame.new(boss_at + Vector3.new(6, -4, 6)); task.wait(0.4)
root.CFrame = CFrame.new(boss_at + Vector3.new(-6, -4, -6)); task.wait(0.4)
print("picked up from the boss: $" .. data.cash - cashBefore)
check(data.cash > cashBefore + loaded[game:GetService("ReplicatedStorage").Shared.Formulas:GetFullName()].boss(1).cash * 0.3, "boss money is a pile")
check(not player.PlayerGui.GameInterface.Hud.BossBar.Visible, "boss bar hides afterwards")
data.companions.c1.level = 1

-- Stars and abilities.
if part("fights") or only == "focus" then -- focus is the second half, which has no time left after the first
	local F0, C0 = loaded[game:GetService("ReplicatedStorage").Shared.Formulas:GetFullName()], loaded[game:GetService("ReplicatedStorage").Shared.GameConfig:GetFullName()]
	for copies, stars in { [0] = 0, [1] = 1, [2] = 1, [3] = 2, [6] = 3, [14] = 4, [15] = 5, [99] = 5 } do check(F0.stars(copies) == stars, copies .. " copies give " .. stars .. " stars") end
	check(F0.copiesToNextStar(4) == 2 and F0.copiesToNextStar(15) == nil, "copies to the next star")
	local plain, starred = F0.companionStats("l1", { level = 1, dupes = 0 }, { level = 1 }).attack, F0.companionStats("l1", { level = 1, dupes = 3 }, { level = 1 }).attack
	check(math.abs(starred / plain - 1.3) < 1e-9, "two stars give 30% attack")
	check(F0.spares("companion", { companions = { l1 = { level = 1, dupes = 5 }, c1 = { level = 1, dupes = 3 } } }).l1 == 2, "copies in a star are not spare")
	for _, companion in C0.Companions do
		check(#F0.abilityOrder(companion.Id) == (if companion.Rarity == "Ultimate" then 6 elseif companion.Rarity == "Legendary" then 4 else 3) + (if C0.Abilities[companion.Id][7] then 1 else 0) + (if C0.Abilities[companion.Id][8] then 1 else 0) and F0.ability(companion.Id, 3, F0.abilityLevel(companion.Id, 3) - 1) == nil and F0.ability(companion.Id, 3, 100).Kind == "Ultimate" and F0.ability(companion.Id, 1, 9) == nil and F0.ability(companion.Id, 1, 10) and F0.ability(companion.Id, 2, 24) == nil and F0.ability(companion.Id, 2, 25), companion.Name .. " has its abilities")
	end
	-- Level bonuses, evolution, outfits and the furthest zone.
	do
		for _, companion in C0.Companions do
			local bonus = F0.milestones(companion.Id, 2000)
			check(#bonus.kinds == 40 and bonus.attack > 1 and bonus.team > 0 and bonus.cast > 0 and bonus.ultimate > 0 and bonus.cast <= 0.41 and bonus.ultimate <= 0.41, companion.Name .. " gets every kind of bonus, and waits never vanish")
			check(#F0.milestones(companion.Id, 49).kinds == 0 and #F0.milestones(companion.Id, 50).kinds == 1, "one bonus every 50 levels")
			if companion.Rarity == "Legendary" then
				local early = 0
				for _, index in F0.abilityOrder(companion.Id) do early += if index < 7 and F0.abilityLevel(companion.Id, index) < 100 then 1 else 0 end
				check(early == 3, companion.Name .. " has three abilities before level 100")
			end
			local ultimate = F0.abilityLevel(companion.Id, 3)
			check(ultimate == (({ Common = 40, Uncommon = 45, Rare = 50, Epic = 60 })[companion.Rarity] or 100) and F0.ability(companion.Id, 3, ultimate) ~= nil and F0.ability(companion.Id, 3, ultimate - 1) == nil, companion.Name .. "'s ultimate comes at level " .. ultimate)
			-- Later big abilities do more than the first one.
			local first, second = F0.abilities(companion.Id)[1], F0.abilities(companion.Id)[2]
			check(first.Power < F0.fullPower(second), companion.Name .. "'s second ability is stronger than the first")
		end
		local plainTeam = { level = 1, equipped = { "l1" }, companions = { l1 = { level = 1, dupes = 0 } } }
		local evolved = F0.companionDps("l1", { level = 1, dupes = 0, evolved = 1 }, plainTeam)
		check(F0.rarity("l1", { evolved = 1 }) == "Ultimate" and evolved > F0.companionDps("l1", { level = 1, dupes = 0 }, plainTeam) and evolved < F0.companionDps("x1", { level = 1, dupes = 0 }, plainTeam) * 0.7, "an evolved Legendary is stronger, but well behind a real Ultimate")
		local data1 = profile.data
		local before = { data1.companions, data1.equipped, data1.essence, data1.cash, data1.zone, data1.best }
		data1.companions, data1.equipped, data1.essence = { l1 = { level = 1, dupes = 14 }, c1 = { level = 1, dupes = 15 } }, { "l1" }, 1e6
		check(act("evolve", "l1") == false, "not before every star"); data1.companions.l1.dupes = 15
		local fine, rarity = act("evolve", "l1")
		check(fine and rarity == "Ultimate" and data1.essence == 1e6 - C0.Evolution.Cost.Legendary and act("evolve", "l1") == false, "evolving pays essence and stops at the top")
		check(act("combine", { id = "l1" }) == false, "a Legendary cannot be combined")
		data1.essence = 0; check(act("evolve", "c1") == false and act("evolve", "x9") == false and act("evolve") == false, "not without essence")
		task.wait(1.1)
		do -- Only what is worn shows.
			local function pieces() local folder, n = character:FindFirstChild("Outfit"), 0; for _ in if folder then folder:GetChildren() else {} do n += 1 end return n end
			local head; for _, a in C0.Accessories do if a.Slot == "Head" then head = a.Id break end end
			local stored = data1.accessories; data1.accessories = { owned = { [head] = true }, worn = {} }
			check(act("wearAccessory", head) and F0.looks(data1).Head == head and pieces() > 5, "an outfit piece shows: " .. pieces())
			check(act("wearAccessory", head) and next(F0.looks(data1)) == nil and pieces() == 0, "and comes off")
			data1.accessories = stored
			local last, sorted = math.huge, true
			for _, a in F0.accessoriesByRarity() do local r = F0.rank(a.Rarity); sorted = sorted and r <= last; last = r end
			check(sorted and #F0.accessoriesByRarity() == #C0.Accessories, "outfit pieces are listed rarest first")
			-- The recommended zone is the last open one the team can handle.
			for _, level in { 1, 20, 60, 200, 1000 } do
				local trial = { level = 1, zone = 300, equipped = { "l1" }, companions = { l1 = { level = level, dupes = 0 } } }
				local zone, dps = F0.recommendedZone(trial), F0.teamDps(trial)
				check((zone == 1 or F0.recommendedDps(zone) <= dps) and (zone == 300 or F0.recommendedDps(zone + 1) > dps), "level " .. level .. " suits zone " .. zone)
				trial.zone = 1; check(F0.recommendedZone(trial) == 1, "never a closed zone")
			end
		end
		task.wait(1.1)
		-- Straight to the furthest zone the cash covers.
		data1.zone, data1.best = 1, 1
		local cost = 0; for index = 2, 7 do cost += F0.zone(index).UnlockCost end
		data1.cash = cost + 5
		local went, where = act("unlockBest")
		check(went and where == 7 and data1.zone == 7 and data1.cash >= 5 and data1.cash < 2000 and player:GetAttribute("Zone") == 7, "opens every zone on the way and goes there")
		check(act("unlockBest") == false, "not without the cash")
		-- Profile.
		check(act("showcase", "l1") and act("showcase", "zz") == false and act("title", "kills100") == false, "heroes can be put on the profile")
		local seen, card = act("viewProfile", 1)
		check(seen and card.best == 7 and #card.heroes == 1 and card.heroes[1].id == "l1" and card.heroes[1].stats.dps > 0 and act("viewProfile", 77) == false, "the profile shows them")
		task.wait(1.1)
		check(data1.achievements.zone5 and data1.achievements.starred1 and data1.achievements.ascended1 and not data1.achievements.ultimate1, "achievements are awarded")
		check(act("title", "zone5") and data1.profile.title == "zone5", "and give titles")
		data1.companions, data1.equipped, data1.essence, data1.cash, data1.zone, data1.best = table.unpack(before)
		data1.profile = { heroes = {}, title = "" }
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
	bag(remotes.Cast).OnClientEvent:Connect(function(_, id, _, index, wave) if id == "e3" and index == 2 and wave == 1 then casts += 1 end end)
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
	check(casts == 1, "one breath in eleven seconds at nine seconds each, got " .. casts)
	for _, m in arena.mobs do if m.boss then check(not m.damage[player], "the boss is left alone") end end

	-- Weak companions gang up on one enemy; strong ones each take their own.
	local four = { c1 = { level = 1, dupes = 0 }, c2 = { level = 1, dupes = 0 }, c3 = { level = 1, dupes = 0 }, c4 = { level = 1, dupes = 0 } }
	data.companions, data.equipped, data.level = four, { "c1", "c2", "c3", "c4" }, 1
	tough(1e6); task.wait(5.6); table.clear(attacks); tough(1e6); task.wait(1.6) -- by then the fires from before are out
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
	if only ~= "focus" then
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
	do -- Cuts before the big strike, and a tear that goes on after it.
		local keep = data.equipped
		data.settings.hold, data.settings.autoUltimate = true, false
		local tears = 0
		bag(remotes.Cast).OnClientEvent:Connect(function(_, id, _, index) if id == "e6" and index == 3 then tears += 1 end end)
		local function dealt()
			local sum = 0
			for _, m in arena.mobs do sum += m.damage[player] or 0 end
			return sum
		end
		for id, moments in { x3 = { 0.4, 2.4, 3.6 }, l5 = { 0.4, 1.3, 5.4 }, l4 = { 0.4, 1.9, 8 }, e6 = { 0.4, 1.6, 4 } } do
			data.companions[id] = data.companions[id] or { level = 1, dupes = 0 }; data.companions[id].level = 100
			data.equipped = { id }; fightersOf.forget(player); tough(1e12); rules.FirstWait = 0; task.wait(1.3)
			local start, sums = dealt(), {}
			check(act("ultimate", id) == true, id .. " uses its ultimate")
			local before = 0
			for index, moment in moments do task.wait(moment - before); before = moment; sums[index] = dealt() - start end
			check(sums[1] < sums[2] * 0.2 and sums[3] > sums[2] * 1.3, id .. " strikes again and again: " .. sums[1] .. " " .. sums[2] .. " " .. sums[3])
		end
		check(tears >= 4 and tears <= 10, "the tear keeps striking: " .. tears)
		task.wait(3.5)
		check(tears == 10, "and then closes: " .. tears)
		do -- Orrin's clock makes the team faster for as long as it stands.
			data.companions = table.clone(data.companions); C0.Combat.WakeAfter = 0 -- nobody walks from here on
			data.companions.x4, data.companions.c2 = { level = 100, dupes = 0 }, { level = 1, dupes = 0 }
			data.equipped, data.settings.hold = { "x4", "c2" }, false
			root.CFrame = CFrame.new(center + Vector3.new(0, 3, 0)); tough(1e12); rules.FirstWait = 60; fightersOf.forget(player); task.wait(2.2)
			local function busy() for _, entry in attacks do if entry.id == "c2" then return true end end return false end
			table.clear(attacks); for _ = 1, 150 do if busy() then break end task.wait(0.1) end
			table.clear(attacks); task.wait(5)
			local plain = 0; for _, entry in attacks do if entry.id == "c2" then plain += 1 end end
			rules.FirstWait = 0; fightersOf.forget(player); task.wait(1.2)
			check(act("ultimate", "x4") == true, "Orrin uses his ultimate")
			table.clear(attacks); task.wait(5)
			local fast, own = 0, 0; for _, entry in attacks do if entry.id == "c2" then fast += 1 elseif entry.id == "x4" then own += 1 end end
			print("attacks in 5s", plain, "under the clock", fast, own)
			check(fast >= plain + 1 and own <= 1, "the clock speeds up the others while he floats: " .. plain .. " to " .. fast)
			task.wait(6.5); data.settings.hold = true
		end
		rules.FirstWait = 20
		data.settings.hold, data.equipped = false, keep
	end
	-- A dome and cylinders lock enemies in and keep striking whoever is inside.
	for _, case in { { "x4", 2 }, { "x4", 4 }, { "x3", 2 }, { "u1", 2 }, { "u1", 4 } } do
		local id, index = case[1], case[2]
		local ability = C0.Abilities[id][index]
		local every, lasts, casts, first = ability.Every, ability.Duration, 0, nil
		ability.Every, ability.Duration = 1.2, 2 -- one that lasts is never used again before it ends
		for _, m in arena.mobs do m.heldUntil = nil end
		data.companions, data.equipped = { [id] = { level = C0.AbilityLevels[index], dupes = 0 } }, { id }
		tough(1e12)
		local listening = true
		bag(remotes.Cast).OnClientEvent:Connect(function(_, who, spots, number) if listening and who == id and number == index then casts += 1; first = first or spots end end)
		task.wait(6)
		check(first and #first <= ability.Targets + 1, id .. " locks up no more than it can: " .. (first and #first or 0))
		local held = 0
		for _, m in arena.mobs do if m.heldUntil then held += 1 end end
		check(held >= 1, id .. " holds enemies: " .. held)
		listening = false; ability.Every, ability.Duration = every, lasts
		print(ability.Name, "used", casts, "caught", first and #first, "held", held)
		task.wait(0.2)
	end
	-- Blinking goes all over the arena, and on to other enemies when one falls.
	for id, index in { x1 = 4, l8 = 4 } do
		local ability = C0.Abilities[id][index]
		local every, struck, last, furthest = ability.Every, 0, nil, 0
		local learned = C0.AbilityLevels[index]
		ability.Every = 1.5
		data.companions, data.equipped = { [id] = { level = learned, dupes = 0 } }, { id }
		tough(1e12)
		local listener = true
		bag(remotes.Cast).OnClientEvent:Connect(function(_, who, spots, number)
			if listener and who == id and number == index then
				struck += 1
				furthest = math.max(furthest, last and (spots[1].at - last).Magnitude or 0, (spots[1].at - center).Magnitude)
				last = last or spots[1].at
			end
		end)
		task.wait(if ability.Duration then 11.5 else 8) -- one that lasts is never used again before it ends
		local _, all = targets()
		print(ability.Name, "strikes", struck, "enemies", all, "furthest", furthest)
		check(struck >= 10 and all >= 9 and furthest > 44, ability.Name .. " reaches the whole arena: " .. struck .. " strikes, " .. all .. " enemies, " .. furthest .. " studs")
		listener, ability.Every = false, every
	end
	end
	if only ~= "fights" then
	data.settings.hold, data.settings.autoUltimate = false, false
	rules.FirstWait, rules.Every, rules.Gap, C0.Combat.WakeAfter = 20, 90, 10, 0
	root.CFrame = CFrame.new(center + Vector3.new(0, 3, 0))
	local Battle0, Mobs0 = loaded[server.Battle:GetFullName()], loaded[server.Mobs:GetFullName()]
	-- They stay on an enemy the player clicked, switch with a new click, and move on once it falls.
	for id, index in { x1 = 4, l8 = 4 } do
		local ability = C0.Abilities[id][index]
		if ability.Kind == "Flicker" or ability.Anywhere then
			local every, listening, spotsSeen = ability.Every, true, {}
			ability.Every = 1.2
			data.companions, data.equipped = { [id] = { level = C0.AbilityLevels[index], dupes = 0 } }, { id }
			tough(1e12)
			local near = {}
			for _, m in arena.mobs do if Mobs0.isAlive(m) and not m.boss and (m.body.CFrame.Position - root.CFrame.Position).Magnitude < 60 then table.insert(near, m) end end
			local first, second = near[1], near[2]
			Battle0.focus(player, first); task.wait(1.5)
			bag(remotes.Cast).OnClientEvent:Connect(function(_, who, spots, number) if listening and who == id and number == index then table.insert(spotsSeen, spots[1].at) end end)
			local function count(mob) local on = 0; for _, at in spotsSeen do if (at - mob.body.CFrame.Position).Magnitude < 6 then on += 1 end end; return on, #spotsSeen end
			local function gather(least) local stop = os.clock() + 9; while #spotsSeen < least and os.clock() < stop do task.wait(0.1) end end
			gather(8); local on, all = count(first)
			check(all >= 6 and on == all, ability.Name .. " stays on the clicked enemy: " .. on .. " of " .. all)
			table.clear(spotsSeen); Battle0.focus(player, second); gather(6); on, all = count(second)
			check(all >= 4 and on >= all - 1, ability.Name .. " follows a new click: " .. on .. " of " .. all)
			second.health = 1; task.wait(1); table.clear(spotsSeen); gather(4)
			check(#spotsSeen >= 4, ability.Name .. " goes on to others after it falls: " .. #spotsSeen)
			listening, ability.Every = false, every
		end
	end
	do -- What makes heroes special: roles, bonds, marks, soldiers, rage, aimed suns.
		local low = { Common = true, Uncommon = true, Rare = true }
		for _, companion in C0.Companions do
			local trait = F0.trait(companion.Id)
			check(companion.Role == "Damage" or companion.Role == "Support" or companion.Role == "Debuff", companion.Name .. " has a role")
			check(not low[companion.Rarity] or (trait and (trait.Kind == "Bond" or trait.Kind == "Mark")), companion.Name .. " is still worth a slot later on")
			local wait = C0.Abilities[companion.Id][3].Every
			check(wait >= 40 and wait <= 60 and F0.every(companion.Id, 3, 4000, 0.5, 0.35) >= 20, companion.Name .. "'s ultimate is ready every " .. wait .. "s")
		end
		check(F0.getCompanion("x1").Name == "Ascended Kohaku" and F0.getCompanion("x1").From == "r6", "Ascended Kohaku knows who she was")
		local function team(list) local d = { level = 1, equipped = {}, companions = {} }; for id, dupes in list do table.insert(d.equipped, id); d.companions[id] = { level = 1, dupes = dupes } end return d end
		local function of(id, list) local d = team(list) return F0.companionStats(id, d.companions[id], d) end
		check(math.abs(of("l5", { l5 = 0, c3 = 15 }).attack / of("l5", { l5 = 0, c3 = 0 }).attack - 1.25) < 1e-9, "Lucan with every star gives the team a quarter more attack")
		check(math.abs(of("l5", { l5 = 0, r1 = 3 }).crit - of("l5", { l5 = 0 }).crit - 0.04) < 1e-9 and of("l5", { l5 = 0, r6 = 1 }).speed > of("l5", { l5 = 0 }).speed and of("l5", { l5 = 0, r3 = 1 }).cooldown > 0 and of("l5", { l5 = 0, u2 = 1 }).critDamage > 1, "the other bonds work too")
		check(math.abs(F0.starPower("c4", 0).expose - 0.05) < 1e-9 and math.abs(F0.starPower("c4", 15).expose - 0.4) < 1e-9 and F0.starPower("u3", 15).mark.share == 0.5, "marks grow with stars")
		check(math.abs(F0.ultimatePower(C0.Abilities.x4[3]) - 10) < 1e-9, "Orrin's ultimate deals 1,000%")
		local seen = {}
		local listening = true
		bag(remotes.Cast).OnClientEvent:Connect(function(_, who, spots, number, wave) if listening then table.insert(seen, { id = who, at = spots[1].at, number = number, wave = wave }) end end)
		local function count(id, number, from) local n = 0; for _, entry in seen do if entry.id == id and entry.number == number and (not from or (entry.at - from).Magnitude < 6) then n += 1 end end return n end
		local function use(id, level) data.companions, data.equipped = { [id] = { level = level, dupes = 0 } }, { id }; fightersOf.forget(player); tough(1e12); table.clear(seen) end
		local base = C0.BaseStats.Crit
		-- Every attack of Sunniva crits, so each one calls a soldier.
		use("l9", 5); C0.BaseStats.Crit = 1; table.clear(attacks); task.wait(6)
		local swings = 0; for _, entry in attacks do if entry.id == "l9" then swings += 1 end end
		check(swings >= 3 and math.abs(count("l9", 7) - swings) <= 1, "one soldier for each crit: " .. count("l9", 7) .. " of " .. swings)
		C0.BaseStats.Crit = -1; task.wait(1); table.clear(seen); task.wait(3)
		check(count("l9", 7) == 0, "and none without"); C0.BaseStats.Crit = base
		-- Enkaro lets loose once his gauge is full, and his ultimate fills it.
		local gauge = C0.Abilities.x3[7]; local fill = gauge.Fill
		use("x3", 5); gauge.Fill = 0.34; task.wait(6.5)
		check(count("x3", 7) >= 1 and count("x3", 7) <= 3, "Enkaro's rage breaks out: " .. count("x3", 7))
		gauge.Fill = 0; rules.FirstWait = 0; use("x3", 100); task.wait(1.2)
		check(player:GetAttribute("Gauge_x3") ~= nil and act("ultimate", "x3") == true and player:GetAttribute("Gauge_x3") == 1, "his ultimate fills the gauge")
		task.wait(6.5); check(count("x3", 7) == 1 and player:GetAttribute("Gauge_x3") == 0, "and it breaks out after it: " .. count("x3", 7)); gauge.Fill = fill
		-- All of Asahi's suns go to the clicked enemy.
		use("l5", 100); task.wait(1.3)
		local clicked; for _, m in arena.mobs do if Mobs0.isAlive(m) and not m.boss and (m.body.CFrame.Position - root.CFrame.Position).Magnitude < 60 then clicked = m; break end end
		Battle0.focus(player, clicked); check(act("ultimate", "l5") == true, "Asahi uses his ultimate"); task.wait(6)
		check(count("l5", 3) >= 14 and count("l5", 3, clicked.body.CFrame.Position) == count("l5", 3), "every sun falls on the clicked enemy: " .. count("l5", 3, clicked.body.CFrame.Position) .. " of " .. count("l5", 3))
		-- Quill's mark makes others crit, and that counts as his.
		data.companions, data.equipped = { c2 = { level = 25, dupes = 15 }, l5 = { level = 1, dupes = 0 } }, { "c2", "l5" }
		fightersOf.forget(player); tough(1e12); task.wait(10)
		local marked = 0; for _, m in arena.mobs do for _, mark in m.critMarks or {} do if mark.stat == "Crit" and mark.id == "c2" then marked += 1 end end end
		check(marked >= 1, "Quill marks enemies: " .. marked)
		listening = false; rules.FirstWait = 15; Battle0.unfocus(player, clicked)
	end
	do -- The first vac pet leaves what lies ahead, and only while the player runs.
		local vac, better = F0.vac(1), F0.getShopItem("vac_turbo")
		local run = Vector3.new(16, 0, 0)
		check(not F0.vacWants(vac, Vector3.new(10, 0, 1), run) and F0.vacWants(vac, Vector3.new(-10, 0, 1), run) and F0.vacWants(vac, Vector3.new(0, 0, 9), run), "coins ahead are left alone")
		check(F0.vacWants(vac, Vector3.new(10, 0, 1), Vector3.zero) and F0.vacWants(better, Vector3.new(10, 0, 1), run), "but not when standing still, nor by better pets")
	end
	end
	C0.Mob.RespawnTime = 4
	tough(30)
	data.companions, data.equipped, data.level = table.unpack(keep)
	act("devStat", { stat = "zone", step = 0 })
	task.wait(1.1)
end

-- What sets each hero apart: heat, souls, rhythm, strings, prey, shattering, stars, orders, culling and spreading fire.
if part("heroes") or only == "marks" then
	local F0, C0 = loaded[game:GetService("ReplicatedStorage").Shared.Formulas:GetFullName()], loaded[game:GetService("ReplicatedStorage").Shared.GameConfig:GetFullName()]
	local Battle0, Mobs0 = loaded[server.Battle:GetFullName()], loaded[server.Mobs:GetFullName()]
	local arena, remotes = loaded[server.Arenas:GetFullName()].of(player), game:GetService("ReplicatedStorage").Remotes
	for id, list in C0.Abilities do for index = 7, 8 do if list[index] then print(id, list[index].Name .. ": " .. F0.abilityText(list[index])) end end end
	C0.Combat.WakeAfter = 0; data.level = 1; C0.Ultimate.FirstWait = 1000
	root.CFrame = CFrame.new(player:GetAttribute("Center") + Vector3.new(0, 3, 0))
	local seen, shown, attacks = {}, {}, {}
	bag(remotes.Cast).OnClientEvent:Connect(function(_, who, spots, number, wave, extra) table.insert(seen, { id = who, number = number, count = #spots, extra = extra }) end)
	bag(remotes.Hits).OnClientEvent:Connect(function(list) for _, entry in list do for _, hit in entry[3] do table.insert(shown, { damage = hit[1], skill = hit[3], wound = hit[5] }) end end end)
	bag(remotes.Attack).OnClientEvent:Connect(function(_, id, mobId, _, _, _, period) table.insert(attacks, { id = id, mob = mobId, period = period }) end)
	local function tough(health) for _, m in arena.mobs do m.health, m.maxHealth, m.damage, m.pending, m.wounds, m.stars, m.heat, m.frozen, m.exposed = health, health, {}, 0, {}, {}, {}, {}, {} end end
	local function use(team, health)
		data.companions, data.equipped = {}, {}
		for _, entry in team do data.companions[entry[1]] = { level = entry[2], dupes = entry[3] or 0 }; table.insert(data.equipped, entry[1]) end
		task.wait(1.2); Battle0.forget(player); tough(health or 1e12); table.clear(seen); table.clear(shown); table.clear(attacks)
	end
	local function casts(id, number) local n = 0; for _, entry in seen do if entry.id == id and entry.number == number then n += 1 end end return n end
	local function extras(wound) local n = 0; for _, hit in shown do if hit.wound == wound then n += 1 end end return n end
	local function near() local list = {}; for _, m in arena.mobs do if Mobs0.isAlive(m) and not m.boss and (m.body.CFrame.Position - root.CFrame.Position).Magnitude < 60 then table.insert(list, m) end end return list end
	-- The signs over enemies, and the little dragon.
	do
		local function marks() local all = {}; for _, m in arena.mobs do for _, mark in (m.body:GetAttribute("Marks") or ""):split(",") do local name, count = table.unpack(mark:split(":")); if name ~= "" then all[name] = { mob = m, count = tonumber(count) } end end end return all end
		local function until_(name, seconds) for _ = 1, seconds * 10 do if marks()[name] then return marks()[name] end; task.wait(0.1); frame() end end
		-- Nothing tells the client here that an enemy came back, as the engine would.
		local function greet() for _, m in arena.mobs do bag(env.workspace.Mobs).ChildAdded:Fire(m.body) end end
		use({ { "e3", 25 } }); task.wait(4); greet()
		local heat = until_("Heat", 8); check(heat and heat.count >= 1 and marks().Ignite == nil or until_("Ignite", 8), "heat has a sign with its number")
		check(until_("Ignite", 10), "and fire has one too")
		greet(); for _ = 1, 3 do frame() end
		local burning = marks().Ignite.mob.body; local row = burning.Health:FindFirstChild("Debuffs")
		check(row and row:FindFirstChild("Ignite") and burning.Health.Title.Position.Y.Offset < 0, "clients draw them above the bar, under the name")
		local places, wide = {}, true; for _, tile in row:GetChildren() do wide = wide and not places[tile.Position.X.Offset] and tile.Position.X.Offset >= 0; places[tile.Position.X.Offset] = true end
		check(wide and places[0], "from left to right, one beside the other")
		-- Its wings beat while it breathes.
		local dragon; for _, model in env.workspace.Followers:GetChildren() do if model.Name == "Cinder" then dragon = model end end
		local wing; for _, item in dragon:GetDescendants() do if item:IsA("Motor6D") and item.Name == "WingL" then wing = item end end
		table.clear(seen); for _ = 1, 120 do if casts("e3", 2) > 0 then break end; task.wait(0.1); frame() end
		for _ = 1, 25 do frame() end
		local least, most, turns, last, up = 9, -9, 0, nil, nil
		for _ = 1, 60 do frame(); local _, _, z = wing.C0:ToEulerAnglesXYZ(); if last and (z > last) ~= up then turns += 1; up = z > last end; last = z; least, most = math.min(least, z), math.max(most, z) end
		check(casts("e3", 2) > 0 and most - least > 0.6 and turns >= 2, string.format("the dragon flaps while it breathes fire: %.2f, %d turns", most - least, turns))
		data.settings.hold = true; task.wait(9); check(marks().Ignite == nil, "a sign goes when the fire is out"); data.settings.hold = false
		use({ { "x4", 60 } }); local still = until_("Stasis", 14); check(still ~= nil, "being held has a sign")
		data.settings.hold = true; task.wait(9.5); check(marks().Stasis == nil, "until time runs again"); data.settings.hold = false
		use({ { "u1", 60, 4 }, { "l4", 60, 4 }, { "l5", 60, 4 } }); task.wait(8)
		local list = {}; for name in marks() do table.insert(list, name); check(C0.Keywords[name] ~= nil and loaded[game:GetService("StarterPlayer").StarterPlayerScripts.Client.Glyphs:GetFullName()].shapes(name) ~= nil, name .. " has a sign and a meaning") end
		print("signs seen:", table.concat(list, ", "))
	end
	if only == "marks" then finish() end
	-- Vesna: ten attacks on one enemy make it explode.
	use({ { "e3", 5 } }); Battle0.focus(player, near()[1]); task.wait(5)
	local hottest = 0; for _, m in arena.mobs do for _, heat in m.heat or {} do hottest = math.max(hottest, heat) end end
	check(casts("e3", 8) == 0 and hottest >= 3 and hottest <= 9, "an enemy heats up: " .. hottest); task.wait(7.5)
	check(casts("e3", 8) == 1, "and explodes at ten, once: " .. casts("e3", 8))
	-- Lucifer: kills give souls, and the next big ability spends them.
	use({ { "e6", 24 } }, 1); C0.Mob.RespawnTime = 0.3; task.wait(4)
	local souls = player:GetAttribute("Gauge_e6")
	check(souls > 0.15 and casts("e6", 7) >= 3, "souls gather: " .. souls)
	data.companions.e6.level = 25; for _ = 1, 100 do if player:GetAttribute("Gauge_e6") < souls then break end; souls = player:GetAttribute("Gauge_e6"); task.wait(0.1) end
	check(player:GetAttribute("Gauge_e6") < souls, "and are used up: " .. souls); C0.Mob.RespawnTime = 4
	-- Rose: faster on the same enemy, and slow again on another.
	use({ { "l2", 5 } }); local list = near(); Battle0.focus(player, list[1]); task.wait(11)
	local first, last = attacks[1].period, attacks[#attacks].period
	check(math.abs(first / last - 1.4) < 0.02 and player:GetAttribute("Gauge_l2") == 1, "her rhythm builds up: " .. first / last)
	Battle0.focus(player, list[2]); table.clear(attacks); task.wait(1.5)
	check(#attacks > 0 and math.abs(attacks[1].period - first) < 0.01, "and starts over on a new enemy")
	-- Sidonie: what one tied enemy suffers reaches the others, and she gets the credit.
	local cradle = C0.Abilities.l8[2]; local every = cradle.Every; cradle.Every = 2
	use({ { "l8", 25 }, { "c2", 60 } }); task.wait(9)
	check(extras("Thread") >= 2 and casts("l8", 7) >= 1 and Battle0.damageOf(player, data).l8.support > 0, "strings pass damage on: " .. extras("Thread")); cradle.Every = every
	-- Hugo: the whole team attacks his prey.
	local howl = C0.Abilities.l7[2]; every = howl.Every; howl.Every = 2
	use({ { "l7", 25 }, { "c1", 60 }, { "c2", 60 }, { "c3", 60 } })
	local prey; for _ = 1, 120 do for _, m in arena.mobs do if m.prey and m.prey > os.clock() then prey = m end end; if prey then break end; task.wait(0.1) end
	table.clear(attacks); task.wait(1.4); local on = 0; for _, entry in attacks do if prey and entry.mob == prey.id then on += 1 end end
	check(prey and #attacks >= 3 and on == #attacks, "everyone goes for his prey: " .. on .. " of " .. #attacks); howl.Every = every
	-- Tamsin: a critical hit breaks a frozen enemy.
	local garden = C0.Abilities.u1[2]; every = garden.Every; garden.Every = 2; local crit = C0.BaseStats.Crit; C0.BaseStats.Crit = -1
	use({ { "u1", 25 } }); task.wait(5); check(casts("u1", 2) >= 1 and casts("u1", 8) == 0, "no shattering without a critical hit")
	C0.BaseStats.Crit = 1; table.clear(seen); task.wait(5); check(casts("u1", 8) >= 1 and extras("Shatter") >= 1, "a critical hit shatters the ice: " .. casts("u1", 8)); C0.BaseStats.Crit, garden.Every = crit, every
	-- Liora: her stars wait for somebody else.
	local fall = C0.Abilities.l4[2]; every = fall.Every; fall.Every = 2
	use({ { "l4", 25 } }); task.wait(6); local stars = 0; for _, m in arena.mobs do for _, left in m.stars or {} do stars = math.max(stars, left.count) end end
	check(stars >= 2 and stars <= 5 and extras("Star") == 0, "stars gather: " .. stars)
	use({ { "l4", 25 }, { "c2", 60 } }); task.wait(8); check(extras("Star") >= 1, "and others use them up: " .. extras("Star")); fall.Every = every
	-- Marlowe: the strongest other hero gets an order, and hits twice as hard with it.
	local broad = C0.Abilities.l1[2]; every = broad.Every; broad.Every = 2; C0.BaseStats.Crit = -1
	use({ { "l1", 25 }, { "c2", 60 }, { "c1", 25 } }); task.wait(24)
	local given = 0; for _, entry in seen do if entry.id == "l1" and entry.number == 7 then given += 1; check(entry.extra == "c2", "the order goes to the strongest: " .. tostring(entry.extra)) end end
	local least, most = math.huge, 0; for _, hit in shown do if hit.skill == "c2" and not hit.wound then least, most = math.min(least, hit.damage), math.max(most, hit.damage) end end
	check(given >= 2 and most > 0 and Battle0.damageOf(player, data).l1.support > 0, "orders are given: " .. given .. ", hits from " .. least .. " to " .. most); broad.Every = every
	-- Corvin: nobody is left with a sliver of health.
	use({ { "e1", 5 } }); local hit = 0; task.wait(3); for _, entry in shown do hit = math.max(hit, entry.damage) end
	Battle0.forget(player); tough(hit * 100); for _, m in arena.mobs do if not m.boss then m.health = hit * 12 end end; task.wait(4)
	check(casts("e1", 7) >= 1, "Corvin finishes them: " .. casts("e1", 7)); C0.BaseStats.Crit = crit
	-- Nyra: fire jumps on, and goes out in the end.
	local cyclone = C0.Abilities.e2[2]; local targets = cyclone.Targets; cyclone.Targets, C0.Abilities.e2[8].Radius = 0, 60
	use({ { "e2", 25 } }); task.wait(4.5); tough(1e12); for _ = 1, 120 do if casts("e2", 2) > 0 then break end; task.wait(0.1) end; task.wait(5)
	check(casts("e2", 8) == 3, "the fire jumps three times: " .. casts("e2", 8)); data.settings.hold = true; task.wait(10)
	local burning = 0; for _, m in arena.mobs do if m.wounds and next(m.wounds) then burning += 1 end end
	check(burning == 0, "and then goes out: " .. burning); data.settings.hold = false; cyclone.Targets, C0.Abilities.e2[8].Radius = targets, 14
	-- Coins stream in, even with the fastest pet.
	local folder = env.workspace.Coins; local many = 0
	send(remotes.Drop, "spawn", 900001, root.CFrame.Position + Vector3.new(20, 0, 0), 98765); send(remotes.Drop, "collect", 900001); task.wait(0.3); frame()
	for _, coin in folder:GetChildren() do if coin:GetAttribute("Value") == 98765 then many += 1 end end
	check(many >= 1, "a collected coin is still to be seen"); task.wait(2.5); frame(); many = 0
	for _, coin in folder:GetChildren() do if coin:GetAttribute("Value") == 98765 then many += 1 end end
	check(many == 0, "and is gone once it arrived")
end

-- The star powers of Legendary and Ultimate heroes.
if part("stars") or only == "allstars" then
	local F0, C0 = loaded[game:GetService("ReplicatedStorage").Shared.Formulas:GetFullName()], loaded[game:GetService("ReplicatedStorage").Shared.GameConfig:GetFullName()]
	local Battle0 = loaded[server.Battle:GetFullName()]
	local arena, remotes = loaded[server.Arenas:GetFullName()].of(player), game:GetService("ReplicatedStorage").Remotes
	C0.Combat.WakeAfter = 0; data.level = 1
	root.CFrame = CFrame.new(player:GetAttribute("Center") + Vector3.new(0, 3, 0))
	local seen, attacks = {}, {}
	bag(remotes.Cast).OnClientEvent:Connect(function(_, who, _, number) seen[who .. number] = (seen[who .. number] or 0) + 1 end)
	bag(remotes.Attack).OnClientEvent:Connect(function(_, id, _, _, _, _, period) attacks[id] = period end)
	local function tough(health) for _, m in arena.mobs do m.health, m.maxHealth, m.damage, m.pending, m.wounds, m.stars, m.heat, m.frozen, m.exposed, m.critMarks = health, health, {}, 0, {}, {}, {}, {}, {}, {} end end
	local function use(team, health)
		data.companions, data.equipped = {}, {}
		for _, entry in team do data.companions[entry[1]] = { level = entry[2], dupes = entry[3] or 0 }; table.insert(data.equipped, entry[1]) end
		task.wait(1.2); Battle0.forget(player); tough(health or 1e15); table.clear(seen); table.clear(attacks)
	end
	local function until_(test, seconds) for _ = 1, seconds * 10 do local found = test(); if found then return found end; task.wait(0.1); frame() end end
	local function mark(list, ending) for _, m in arena.mobs do for key, entry in m[list] or {} do if key:sub(-#ending) == ending then return entry, m end end end end
	for _, companion in C0.Companions do check((C0.StarPowers[companion.Id] ~= nil) == (companion.Rarity == "Legendary" or companion.Rarity == "Ultimate"), companion.Name .. " has star powers when it should") end
	for id, list in C0.StarPowers do check(#list == 4, id .. " has four"); for number, power in list do check(F0.starSteps(id, number)[1][1] == power.Name and #F0.starSteps(id, number)[1][2] <= 110, id .. " " .. number .. " comes first") end end
	if only ~= "allstars" then
	-- Orrin: whoever is in stasis is exposed, from level 75. His domes come sooner here, to save time.
	local dome, columns = C0.Abilities.x4[2], C0.Abilities.x4[4]; dome.Every, columns.Every = 8.5, 9
	use({ { "x4", 74 } }); check(until_(function() return seen.x42 end, 25) and mark("exposed", ":held") == nil, "not before he has learned it")
	use({ { "x4", 75 } }); local found = until_(function() return mark("exposed", ":held") end, 25); local _, mob = mark("exposed", ":held")
	check(found and found.power == 0.5 and mob.stun.keyword == "Stasis" and mob.body:GetAttribute("Marks"):find("Exposed"), "stasis exposes for 50%"); print("orrin", found and found.power)
	data.settings.hold = true; task.wait(10); check(mob.body:GetAttribute("Marks") == "", "until it ends: " .. mob.body:GetAttribute("Marks")); data.settings.hold = false
	-- His first star: a new ability for everyone.
	use({ { "x4", 1, 0 }, { "c2", 60 } }); task.wait(3); local slow = attacks.c2; check(not seen.x49, "no star, no new ability")
	use({ { "x4", 1, 1 }, { "c2", 60 } }); check(until_(function() return seen.x49 end, 30), "one star teaches it"); task.wait(2)
	check(math.abs(slow / attacks.c2 - 1.25) < 0.01, "others attack faster: " .. slow / attacks.c2); data.companions.c2.level = 24; Battle0.forget(player); seen.x49 = nil; until_(function() return seen.x49 end, 30); for _ = 1, 4 do task.wait(2); print("support", Battle0.damageOf(player, data).x4.support, seen.x49, attacks.c2) end; check(Battle0.damageOf(player, data).x4.support > 0.02, "and it counts as his support: " .. Battle0.damageOf(player, data).x4.support)
	-- His fourth: the ultimate readies everyone.
	use({ { "x4", 100, 10 }, { "c2", 60 } }); C0.Ultimate.FirstWait = 2; Battle0.forget(player); table.clear(seen); check(until_(function() return seen.c22 end, 5.5), "his ultimate resets cooldowns"); C0.Ultimate.FirstWait = 1000
	-- Vesna heats up faster, and Rose steps twice.
	use({ { "e3", 5, 1 } }); check(until_(function() return seen.e38 end, 15), "Vesna's enemies explode"); local hottest = 0; for _ = 1, 60 do for _, m in arena.mobs do for _, heat in m.heat or {} do hottest = math.max(hottest, heat) end end; task.wait(0.1) end; check(hottest <= 7, "at seven: " .. hottest)
	use({ { "l2", 60, 10 } }); check(until_(function() return seen.l24 end, 20)); task.wait(6.5); check(seen.l24 == 28, "fourteen strikes, twice: " .. tostring(seen.l24))
	-- Tamsin and Halvard.
	use({ { "u1", 25, 1 } }); found = until_(function() return mark("exposed", ":held") end, 15); check(found and found.power == 0.25, "thin ice exposes")
	use({ { "x6", 25, 3 } }); found = until_(function() return mark("critMarks", ":CritDamage") end, 20); check(found and found.share == 0.5, "Halvard makes them brittle")
	dome.Every, columns.Every = 15, 17
	-- Kohaku: kills bring the ultimate closer.
	use({ { "x1", 100, 6 } }, 1); C0.Mob.RespawnTime = 0.3; task.wait(0.5); local before = Battle0.ultimateWaits(player, data).x1; task.wait(4); local sooner = before - Battle0.ultimateWaits(player, data).x1
	check(sooner > 7, "kills shorten the wait: " .. sooner); C0.Mob.RespawnTime = 4
	end
	if only == "stars" then finish() end
	-- Everybody at five stars, with their ultimates.
	local all = {}; for id in C0.StarPowers do table.insert(all, id) end; table.sort(all)
	C0.Ultimate.FirstWait = 0
	for first = 1, #all, 4 do
		local team = {}; for index = first, first + 3 do table.insert(team, { all[index], 100, 15 }) end
		use(team); task.wait(15)
		for _, entry in team do act("ultimate", entry[1]); task.wait(1.2); check((seen[entry[1] .. 2] or seen[entry[1] .. 4] or seen[entry[1] .. 5] or 0) > 0, entry[1] .. " fights with every star") end
		task.wait(3); frame()
	end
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
	local had = { slots = data.slots, magnet = data.magnet, upgrades = data.upgrades }
	data.slots, data.magnet, data.upgrades = 3, 2, { range = 2, speed = 3, pickup = 4 }
	local ok, coins = act("rebirth")
	task.wait(1.1); check(data.slots == 3 and data.magnet == 2 and data.upgrades.range == 2 and data.upgrades.speed == 3 and data.upgrades.pickup == 4, "everything from the Upgrades menu stays after a rebirth")
	check(F0.upgrade(data, "range") == 38 and F0.pickupRadius(data) > C0.WalkPickupRadius * 1.79 and math.abs(humanoid.WalkSpeed - 16 * 1.3) < 1e-4, "and still works, " .. humanoid.WalkSpeed)
	for key, value in had do data[key] = value end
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
	bag(chart.Units.Dps).Activated:Fire(); snapshot("chart-dps")
	local percents = 0
	for _, label in chart.Body:GetDescendants() do if label:IsA("TextLabel") and label.Visible and label.Text:match("^%d+%%$") then percents += 1 end end
	check(percents == 0, "the chart switches to damage per second"); bag(chart.Units.Percent).Activated:Fire()
	do -- Boosts count for whoever gives them, with the total unchanged. The friend brings a blessing, Asahi a buff.
		local Battle, F1 = loaded[server.Battle:GetFullName()], loaded[game:GetService("ReplicatedStorage").Shared.Formulas:GetFullName()]
		local mine, his = { data.companions, data.equipped, data.slots }, { theirs.data.companions, theirs.data.equipped }
		data.companions = { c2 = { level = 1, dupes = 0, gear = {} }, l5 = { level = 100, dupes = 0, gear = {} } }
		data.equipped, data.slots = { "c2", "l5" }, 2
		theirs.data.companions, theirs.data.equipped = { x3 = { level = 90, dupes = 0, gear = {} } }, { "x3" }
		task.wait(1.2)
		check(math.abs(data.aura - 0.25) < 1e-9, "the friend's blessing arrives")
		local gifts, total = F1.teamGifts(data)
		check(gifts.l5 and gifts.l5 > 0 and total == gifts.l5, "level bonuses are Asahi's gift to the team")
		Battle.forget(friend)
		task.wait(3.5)
		local shares, all = Battle.damageOf(player, data)
		local friendShares = Battle.damageOf(friend, theirs.data)
		local sum = 0
		for _, share in shares do sum += share.own + share.support end
		check(all > 0 and math.abs(sum - 1) < 1e-9 and shares.l5.support > 0 and shares.c2.support == 0, "support is counted for the giver")
		check(friendShares.x3 and friendShares.x3.support > 0, "and reaches the friend's own chart")
		frame(); snapshot("chart-support")
		data.companions, data.equipped, data.slots = table.unpack(mine)
		theirs.data.companions, theirs.data.equipped = table.unpack(his)
		task.wait(1.1)
	end
	check(act("travel", 2) and Arenas.of(friend).zone == 5 and Arenas.of(player).zone == 2, "members can split up")
	check(Actions.travel(friend, theirs, 2) and Arenas.of(friend) == Arenas.of(player), "and follow each other")
	check(act("travel", 3) and act("teleport", 2) and Arenas.of(friend) == Arenas.of(player) and (body.HumanoidRootPart.CFrame.Position - root.CFrame.Position).Magnitude < 8, "a teleport ends beside the friend")
	check(act("teleport", 1) == false and act("teleport", 99) == false and act("teleport", "x") == false, "but only to group members")
	snapshot("hud")
	do -- The arrow puts the menu buttons at the top away.
		local icons = player.PlayerGui.GameInterface.Hud.MenuIcons
		local wide = icons.Size.X.Offset
		bag(icons.Fold).Activated:Fire()
		check(not icons.Buttons.Visible and icons.Size.X.Offset < wide / 4, "the buttons fold away"); snapshot("hud-folded")
		bag(icons.Fold).Activated:Fire()
		check(icons.Buttons.Visible and icons.Size.X.Offset == wide, "and come back")
	end
	bag(player.PlayerGui.GameInterface.Hud.CornerIcons.Buttons.Zones).Activated:Fire(); task.wait(0.1); snapshot("ZonesGroup")
	check(Actions.leaveGroup(friend, theirs) and Arenas.of(friend) ~= Arenas.of(player) and Arenas.of(friend).zone == 1, "leaving goes back to a zone of their own")
	-- Borrowing from someone who is offline.
	task.wait(1.1)
	local _, list = act("friends")
	check(#list == 2 and list[1].name == "Dana" and not list[1].online and #list[1].heroes == 1 and list[1].heroes[1].id == "x1" and list[2].name == "Old Sam", "friends who have played are listed, " .. #list)
	local seen, dana = act("viewProfile", 50)
	check(seen and dana.name == "Dana" and dana.heroes[1].id == "x1" and dana.best == 20, "an offline friend's profile can be seen")
	data.companions.c1.level, data.slots, data.equipped = 30, 2, { "c1" }
	check(act("borrow", { from = 50, id = "gone" }) == false and act("borrow", { from = 50, id = "c1" }) == false and act("borrow", { from = 7, id = "x1" }) == false and act("borrow", 5) == false, "only heroes from the list")
	check(act("borrow", { from = 50, id = "x1" }) and data.equipped[2] == "x1*", "a borrowed hero joins the team")
	local owned = F0.owned(data, "x1*")
	check(owned.level == 30 and owned.dupes == 3 and owned.gear.Weapon == "Weapon_Legendary", "scaled to the borrower's level, with its stars and gear")
	check(data.companions.x1 == nil and act("train", { id = "x1*", levels = 1 }) == false and act("takeOff", { companion = "x1*", slot = "Weapon" }) == false and act("pickHero", "x1*") == false, "but it is not theirs to change")
	check(act("recycle", { id = "x1*", count = 1 }) == false and act("combine", { id = "x1*" }) == false, "or to take apart")
	act("autoEquip"); check(F0.owned(data, "x1*").gear.Weapon == "Weapon_Legendary", "auto-equip leaves its gear alone")
	for _ = 1, 24 do -- until it has found something to hit
		task.wait(0.5)
		if loaded[server.Battle:GetFullName()].damageOf(player, data)["x1*"] then break end
	end
	for _ = 1, 5 do frame() end
	local shares, total = loaded[server.Battle:GetFullName()].damageOf(player, data)
	local sum = 0
	for _, share in shares do sum += share.own + share.support end
	check(shares["x1*"] and math.abs(sum - 1) < 1e-9, "the chart counts the borrowed hero and adds up: " .. tostring(shares["x1*"] ~= nil) .. " " .. sum)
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

-- What the Upgrades menu sells, pets for cash, even levels, tickets from bosses and the reach for coins.
if part("rewards") or only == "upgrades" then
	local F0, C0 = loaded[game:GetService("ReplicatedStorage").Shared.Formulas:GetFullName()], loaded[game:GetService("ReplicatedStorage").Shared.GameConfig:GetFullName()]
	local keep = copy(data)
	local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
	data.settings.hold = true
	data.upgrades, data.magnet, data.slots, data.best, data.cash, data.perks = {}, 0, 1, 1, 1e12, {}
	check(act("buySlot") == false and act("buyMagnet") == false and act("buyUpgrade", "range") == false and act("buyUpgrade", "nope") == false and act("buyUpgrade") == false, "nothing before its zone")
	data.best = 2; check(act("buySlot") and act("buySlot") == false and data.slots == 2, "the first extra slot comes in zone 2"); task.wait(1.1)
	data.best = 10; for _ = 1, 4 do act("buyUpgrade", "range"); act("buyMagnet") end; task.wait(1.1)
	for _ = 1, 4 do act("buyUpgrade", "speed"); act("buyUpgrade", "pickup") end
	check(data.upgrades.range == 3 and F0.upgrade(data, "range") == 45 and data.magnet == 3 and data.upgrades.speed == 3, "range, speed and the vac pet are complete in zone 10")
	check(math.abs(humanoid.WalkSpeed / (1 + F0.petBonus(data, "Swift")) - 16 * 1.3) < 1e-4, "thirty percent faster: " .. humanoid.WalkSpeed)
	check(data.upgrades.pickup == 2, "but not the reach for coins"); data.best = 25; task.wait(1.1)
	for _ = 1, 4 do act("buyUpgrade", "pickup") end; for _ = 1, 3 do act("buySlot") end
	check(data.upgrades.pickup == 5 and data.slots == 4 and act("buyUpgrade", "pickup") == false, "that one ends in zone 25")
	check(math.abs(F0.pickupRadius(data) - 14) < 1e-9, "twice as far")
	for _ = 1, 3 do frame() end
	-- No level of the vac pet for cash beats one that is sold.
	local last = C0.MagnetPet[3]; for _, item in C0.Shop do if item.Radius then check(item.Radius > last.Radius and item.Rate > last.Rate, item.Name .. " is better than the free one") end end
	local prices = {}; for _, item in C0.Shop do if item.Kind == "Pet" and not item.Cash then prices[item.Name] = item.Price; check(item.Price, item.Name .. " has a price") end end
	check(prices["Gilded Macaw"] == 100 and prices["Hoard Crab"] == 300 and prices["Celestial Wyrm"] == 1500 and prices.Griffin == 500, "the prices asked for")
	do -- Every pet has a model that can stand and walk.
		local creatures = game:GetService("ReplicatedStorage").Creatures
		for _, item in C0.Shop do if item.Kind == "Pet" then local model = creatures:FindFirstChild(item.Model); check(model and model:GetAttribute("Idle") and model:GetAttribute("Walk") and model:GetAttribute("Top"), item.Name .. " has a model that walks") end end
	end
	-- Pets for cash.
	data.best, data.shop.pets = 2, {}; for id in data.passes do data.passes[id] = nil end
	check(act("buyPet", "pet_pup") == false and act("buyPet", "pet_drake") == false and act("buyPet", 3) == false, "only cash pets from open zones")
	local cash = data.cash; check(act("buyPet", "pet_beetle") and cash - data.cash == 300 and data.pets.pet_beetle and data.shop.pets[1] == "pet_beetle" and act("buyPet", "pet_beetle") == false, "a small pet for cash comes along, once"); task.wait(1.2)
	check(data.party.Might == 0.03, "and helps a little: " .. tostring(data.party.Might))
	-- Levels spread evenly.
	data.companions = { c1 = { level = 1, dupes = 0 }, c2 = { level = 9, dupes = 0 }, c3 = { level = 4, dupes = 0 } }; data.equipped, data.cash = { "c1", "c2", "c3" }, 1e12
	local ok, result = act("trainTeam", 5); check(ok and result.count == 15 and data.companions.c1.level == 10 and data.companions.c2.level == 10 and data.companions.c3.level == 9 or ok and data.companions.c1.level + data.companions.c2.level + data.companions.c3.level == 29 and math.abs(data.companions.c1.level - data.companions.c3.level) <= 1, "the lowest catch up first")
	loaded[server.Drops:GetFullName()].forget(player); task.wait(0.6)
	data.cash = F0.trainCost(9) + 1; data.companions.c1.level, data.companions.c2.level, data.companions.c3.level = 9, 9, 9
	check(act("trainTeam", 10) and data.cash == 1 and data.companions.c1.level == 10, "as far as the cash goes"); check(act("trainTeam", 5) == false and act("trainTeam", 7) == false and act("trainTeam") == false, "and not without"); task.wait(1.1)
	-- Heroes only go for what is near at first.
	data.upgrades.range, data.zone = nil, 9; act("travel", 9); task.wait(0.2); local arena = loaded[server.Arenas:GetFullName()].of(player)
	check(F0.upgrade(data, "range") == 24, "a short range to begin with")
	-- A boss pays by the tier of its zone.
	local new, won = { beaten = {} }, { beaten = { ["25"] = true } }; data.beaten = {}
	check(F0.bossTickets(1, new) == 1 and F0.bossTickets(5, new) == 2 and F0.bossTickets(10, new) == 3 and F0.bossTickets(25, new) == 4 and F0.bossTickets(900, new) == 5, "one more ticket for each tier")
	check(F0.bossTickets(25, won) == 1 and F0.bossTickets(26, won) == 4, "but only one from a boss that was beaten before")
	for level = 0, 60 do local few, more = { zone = 30, perks = { fortune = level } }, { zone = 30, perks = { fortune = level + 1 } }; local function rolls(who) return F0.perk(who, "fortune") / F0.rollPrice(4, who, "companion") end
		check(F0.rollPrice(4, more, "companion") >= F0.rollPrice(4, few, "companion") and rolls(more) > rolls(few) and (level < 30 or rolls(more) < rolls(few) * 1.05), "Fortune " .. level .. " makes rolls dearer, and still buys more of them") end
	local boss; for _ = 1, 30 do for _, m in arena.mobs do if m.boss then boss = m end end; if boss then break end; task.wait(0.1) end
	if boss then
		local golden, told = data.golden, 0; bag(game:GetService("ReplicatedStorage").Remotes.News).OnClientEvent:Connect(function(kind, count) if kind == "tickets" then told += count end end)
		boss.position = boss.body.CFrame.Position; boss.damage = { [player] = boss.maxHealth }; loaded[server.Mobs:GetFullName()].onKilled(boss); task.wait(0.1)
		check(data.golden == golden + 2 and told == 2, "the boss of zone 9 gives two tickets"); for _ = 1, 20 do frame() end; snapshot("BossTicket")
		boss.damage = { [player] = boss.maxHealth * 0.01 }; loaded[server.Mobs:GetFullName()].onKilled(boss); check(data.golden == golden + 2, "but not for a scratch")
		boss.damage = { [player] = boss.maxHealth }; loaded[server.Mobs:GetFullName()].onKilled(boss); check(data.golden == golden + 3 and data.beaten["9"], "one ticket the second time")
	else check(false, "a boss to beat") end
	for key, value in keep do data[key] = value end
	task.wait(1.1); act("travel", data.zone); task.wait(1.1)
end
if only == "upgrades" then finish() end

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
data.cash, data.level, data.best = 1e7, 60, 15
for _ = 1, 4 do act("buySlot"); act("buyMagnet") end
check(data.slots == 4 and data.magnet == 3, "slots and the vac pet stop at their last level"); data.best = 2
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
	data.golden = 0 -- the boss before gave tickets
	check(act("pickHero", "x1") == false and act("pickHero", "e1") == false and act("pickHero", "l1") and data.picked == "l1", "picking follows the tiers")
	data.pity.Legendary = G.Selector.Pity.Legendary - 1
	local FS = loaded[game:GetService("ReplicatedStorage").Shared.Formulas:GetFullName()]
	local fine, won = act("rollSelector", { count = 1 })
	check(fine and won[1].id == "l1" and data.pity.Legendary == 0, "the guarantee pays out and starts over")
	check(act("rollSelector", { count = 1, tier = 9 }) == false and act("rollSelector", 1) == false, "nonsense tiers are refused")
	check(FS.selectorTier(data, 5) == 2 and FS.selectorTier({ zone = 1, best = 50, picked = "x1" }, 2) == 5, "the selector stays within the open tiers")
	do -- the picked hero's chance follows the tier, then rises over the last fifth of the way
		local star, before = FS.getCompanion("l1"), 0
		for tier in G.Tiers do
			local now = FS.selectorChance(star, tier, "l1", 0)
			check(now > before and now > FS.odds(tier).Legendary, "a picked hero is likelier with every tier"); before = now
		end
		check(FS.selectorChance(star, 4, "l1", 119) == FS.selectorChance(star, 4, "l1", 0) and FS.selectorChance(star, 4, "l1", 120) > FS.selectorChance(star, 4, "l1", 119)
			and FS.selectorChance(star, 4, "l1", 140) > FS.selectorChance(star, 4, "l1", 130) and FS.selectorChance(star, 4, "l1", 149) == 100, "and rises from 80% of the guarantee")
		check(FS.selectorChance(FS.getCompanion("l2"), 4, "l1", 130) == 0, "for nobody else of its rarity")
	end
	do -- a second Legendary gives dust
		data.companions.l1 = data.companions.l1 or { level = 1, dupes = 0 }
		data.pity.Legendary = G.Selector.Pity.Legendary - 1
		local dustBefore, dupes = data.dust, data.companions.l1.dupes
		task.wait(1.1)
		local good, again = act("rollSelector", { count = 1 })
		check(good and again[1].dust == G.Dust.Duplicate.Legendary and data.dust >= dustBefore + again[1].dust and data.companions.l1.dupes == dupes + 1, "a duplicate Legendary gives dust and a star copy")
	end
	task.wait(1.1); data.best = 49
	check(act("pickHero", "x1") == false, "no Ultimate heroes before tier 5")
	data.best = 50
	check(act("pickHero", "x1") == true, "tier 5 opens the Ultimate heroes")
	data.best = 1000
	local dear = loaded[game:GetService("ReplicatedStorage").Shared.Formulas:GetFullName()]
	check(dear.rollPrice(5, { zone = 50 }, "selector", "l1") < dear.rollPrice(5, { zone = 50 }, "selector", "x1"), "a Legendary pick is cheaper than an Ultimate one")
	for index, tier in G.Tiers do check((tier.Odds.Ultimate > 0) == (index == 5), "Ultimates only in tier 5") end
	do -- the Christmas banner
		local rules, before = G.Christmas, data.cash
		local first, second = rules.From, rules.Until
		local function on(month, day) rules.On = nil; return dear.isChristmas(os.time({ year = 2026, month = month, day = day, hour = 12 })) end
		check(on(12, 1) and on(12, 25) and on(1, 6) and not on(11, 30) and not on(1, 7) and not on(7, 4) and first[1] == 12 and second[1] == 1, "Christmas comes every year")
		rules.On = false; task.wait(1.1)
		check(act("rollChristmas", { count = 1, tier = 1 }) == false, "no Christmas rolls outside the season")
		rules.On = true; data.cash, data.christmasPity = 1e18, 0
		check(act("rollChristmas", { count = 10, tier = 9 }) == false and act("rollChristmas", { count = 3, tier = 1 }) == false and act("rollChristmas", 1) == false and act("roll", { banner = "christmas", count = 1, tier = 1 }) == false, "bad Christmas requests are refused")
		data.best = 1
		check(act("rollChristmas", { count = 1, tier = 5 }) == false, "a locked tier stays locked"); data.best = 1000
		data.christmasPity = rules.Pity - 1; data.companions.x5, data.companions.x6 = nil, nil
		local cash = data.cash
		task.wait(1.1)
		local good, got = act("rollChristmas", { count = 1, tier = 1 })
		check(good and (data.companions.x5 or data.companions.x6) and #got == 1 and data.christmasPity == 0 and data.cash < cash, "the guarantee gives one of the two heroes")
		data.christmasPity = 0
		good, got = act("rollChristmas", { count = 10, tier = 5 })
		check(good and #got == 10, "ten Christmas rolls")
		task.wait(1.1); data.dust = 1e9
		check(act("buyWithDust", { banner = "companion", id = "x5" }) == false, "they are not for dust"); check(act("pickHero", "x6") == false, "nor for the selector")
		data.cash = 1; check(act("rollChristmas", { count = 10, tier = 5 }) == false, "Christmas rolls cost cash"); data.cash = before
	end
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

-- Star powers, login rewards, golden tickets, titles and achievements.
if part("rewards") then
	local F0, C0 = loaded[game:GetService("ReplicatedStorage").Shared.Formulas:GetFullName()], loaded[game:GetService("ReplicatedStorage").Shared.GameConfig:GetFullName()]
	local Awards = loaded[game:GetService("ReplicatedStorage").Shared.Achievements:GetFullName()]
	local keep = copy(data)
	-- Old saves.
	local old = copy(data); old.shop = { pet = "pet_griffin", trail = "" }; old.stats = { kills = 5, bosses = 1, rolls = 3, borrowed = 0 }; old.login, old.golden = nil, nil
	for _, achievement in Awards.List do check(type(Awards.progress(old, achievement)) == "number", achievement.Title .. " can be counted from an old save") end
	for _, companion in C0.Companions do
		local last = 0
		for number in C0.Stars do
			local steps = F0.starSteps(companion.Id, number)
			for _, step in steps do check(type(step[1]) == "string" and #step[2] > 5, companion.Name .. " star " .. number .. " is explained") end
			local dps = F0.companionStats(companion.Id, { level = 100, dupes = C0.Stars[number].Copies }, { level = 1 }).dps
			check(dps > last, companion.Name .. " gets stronger with star " .. number); last = dps
		end
		check(F0.starPower(companion.Id, 15).signature ~= nil and F0.starPower(companion.Id, 14).signature == nil, companion.Name .. " has a signature at five stars")
	end
	check(F0.starPower("e3", 0).wound == 1 and F0.starPower("e3", 0).kind == "Burn" and F0.starPower("e3", 3).wound == 2, "Vesna ignites from the start")
	for _, kind in C0.Wounds.Kinds do check(C0.Keywords[kind.Keyword] and kind.Text:find(kind.Keyword), kind.Keyword .. " is a keyword") end
	for _, keyword in C0.MarkWords do check(C0.Keywords[keyword] ~= nil, keyword .. " is a keyword") end
	for id, list in C0.Abilities do for _, ability in list do check(not ability.Keyword or C0.Keywords[ability.Keyword] and F0.abilityText(ability):find(ability.Keyword), id .. " uses a known keyword"); if ability.Kind == "Mark" or ability.Kind == "Inflict" or ability.Kind == "Prison" then print(id, F0.abilityText(ability)) end end end
	-- Wounds and exposed enemies: a five star hero leaves both, and others hit harder for it.
	local arena = loaded[server.Arenas:GetFullName()].of(player)
	local fighters = loaded[server.Battle:GetFullName()]
	C0.Combat.WakeAfter = 0
	data.companions, data.equipped, data.level = { l1 = { level = 60, dupes = 15 } }, { "l1" }, 5
	act("devStat", { stat = "zone", step = 0 }); fighters.forget(player)
	local kinds = {}
	bag(game:GetService("ReplicatedStorage").Remotes.Hits).OnClientEvent:Connect(function(list) for _, entry in list do if entry[5] then kinds[entry[5]] = true end end end)
	local wounded, exposed = false, false
	for _ = 1, 180 do
		for _, m in arena.mobs do if m.maxHealth ~= 1e12 then m.health, m.maxHealth = 1e12, 1e12 end; wounded = wounded or (m.wounds ~= nil and next(m.wounds) ~= nil); exposed = exposed or (m.exposed ~= nil and next(m.exposed) ~= nil) end
		task.wait(0.1)
	end
	check(wounded and exposed, "a five star hero wounds and exposes: " .. tostring(wounded) .. " " .. tostring(exposed))
	check(next(kinds) ~= nil, "and the wounds deal damage")
	-- Ultimates without cooldown.
	data.companions.l1.level = 100
	check(act("devUltimates") == true, "the switch works")
	local cast = 0
	bag(game:GetService("ReplicatedStorage").Remotes.Ultimate).OnClientEvent:Connect(function() cast += 1 end)
	task.wait(1.1); act("ultimate", "l1"); task.wait(C0.Ultimate.Gap + 1.5); act("ultimate", "l1"); task.wait(0.3)
	check(cast >= 2, "an ultimate can be used again right away, " .. cast); act("devUltimates")
	for _, m in arena.mobs do m.health, m.maxHealth = 30, 30 end
	-- The season pass.
	do
		task.wait(1.1)
		local season, left = F0.season()
		local mine = data.season
		check(left > 0 and #season.Rewards == 30 and mine.id == season.Id and mine.day == F0.today() and mine.points == 0 and not mine.bought, "a season runs")
		local only = 0
		for index, rewards in season.Rewards do
			for row, reward in rewards do
				local piece = reward.Kind == "Outfit" and F0.getAccessory(reward.Id)
				check(piece and (row == "Pass") == (piece.Season == season.Id) or reward.Kind == "Dust" and reward.Amount > 0 or row == "Free" and reward.Kind == "Tickets", "tier " .. index .. " gives looks and dust, and tickets only for free")
				only += if row == "Pass" and piece then 1 else 0
			end
		end
		local listed = 0; for _, piece in C0.Accessories do listed += if piece.Season then 1 else 0 end
		check(only == listed and only == 16, "every season piece is in the pass: " .. only)
		local days = {}; for day = 1, 8 do local list = F0.missions(day); check(#list == 3 and list[1].Id == "minutes" and list[2].Id ~= list[3].Id, "three missions a day"); days[list[2].Id], days[list[3].Id] = true, true end
		check(days.kills and days.chests and days.bosses and days.upgraded, "they take turns")
		check(act("claimSeason") == false, "nothing to collect at first")
		for _ = 1, 3 do check(act("devSeason"), "a tester gets a tier") end
		data.accessories.owned.Head_StrawberryCap = nil
		local dust, tickets = data.dust, data.golden
		local ok, given = act("claimSeason")
		check(ok and #given == 3 and data.dust == dust + 200 and data.golden == tickets + 1 and mine.free == 3 and mine.pass == 0, "three free tiers: " .. data.dust - dust)
		check(act("claimSeason") == false, "only once")
		local pay = game:GetService("MarketplaceService").ProcessReceipt
		local receipt = { ProductId = 4242, PlayerId = 1, PurchaseId = "pass1" }
		pay(receipt); check(mine.bought, "the pass is bought"); task.wait(1.1)
		ok, given = act("claimSeason")
		check(ok and #given == 3 and data.accessories.owned.Hair_RavenCrop and data.accessories.owned.Feet_CrimsonBoots and mine.pass == 3, "a late buyer gets the earlier tiers")
		act("devSeason"); act("devSeason"); data.accessories.owned.Head_StrawberryCap = true
		ok, given = act("claimSeason"); local repeated; for _, entry in given do repeated = repeated or entry.dust end
		check(ok and repeated == 360, "a free piece that is already owned gives dust: " .. tostring(repeated))
		-- Playing and missions give points.
		local before = mine.points
		for _, mission in F0.missions(mine.day) do data.stats[mission.Stat] = (mine.base[mission.Stat] or 0) + mission.Need end
		task.wait(1.3); check(mine.points >= before + 900 and mine.done.minutes, "missions give points: " .. mine.points - before)
		before = mine.points; task.wait(1.2); check(mine.points < before + 300, "once a day")
		mine.day -= 1; task.wait(1.2); check(next(mine.done) == nil and mine.day == F0.today(), "and again the next day")
		-- A new season: what was not collected is handed over.
		mine.points, mine.id = 30000, 1
		C0.Seasons[2] = { Id = 2, Name = "Test", Ends = season.Ends, ProductId = 0, Price = 1000, TierPoints = 1000, Rewards = season.Rewards }
		task.wait(1.3); check(mine.id == 2 and mine.points <= 10 and mine.free == 0 and not mine.bought and data.accessories.owned.Outfit_LotusPaladin and data.accessories.owned.Outfit_WebCorset, "a new season starts, and nothing earned is lost")
		C0.Seasons[2] = nil; mine.id = 1; mine.bought = true
		act("devSeasonPass"); check(mine.bought == false, "testers can turn it off")
		mine.points = 0
	end
	-- Fourteen days.
	data.zone, data.best, data.golden, data.login = 3, 3, 0, { claimed = 0, last = 0 }
	local dust, essence, won = data.dust, data.essence, 0
	for day = 1, 13 do
		if day % 4 == 0 then task.wait(1.1) end
		local ok, answer = act("claimLogin")
		check(ok and answer.day == day, "day " .. day .. " can be claimed"); won += if ok and answer.kind == "Hero" and F0.getCompanion(answer.result.id).Rarity == "Legendary" then 1 else 0
		check(act("claimLogin") == false, "but only once a day")
		data.login.last -= 1
	end
	check(data.golden == 30 and won == 2 and data.dust >= dust + 1500 and data.essence >= essence + 2500 and (data.gear.Weapon_Legendary or 0) >= 1 and data.accessories.owned.Head_Kitty and data.accessories.owned.Back_Twilight, "everything arrived")
	task.wait(1.1)
	check(act("claimLogin") == false and act("claimLogin", "l1") == false and act("claimLogin", 5) == false, "the last day needs a choice")
	local had = data.companions.x3 ~= nil
	check(act("claimLogin", "x3") and not had and data.companions.x3 and data.login.claimed == 14, "and gives the hero that was picked")
	data.login.last -= 1
	check(act("claimLogin") and data.golden == 35, "then it starts over")
	check(F0.loginReward(data.login, 14).Kind == "Tickets", "without a second free Ultimate hero")
	task.wait(1.1)
	-- Golden tickets.
	check(act("pickHero", "x1") == true and data.picked == "x1", "an Ultimate hero can be picked with golden tickets")
	data.cash = 1e30
	check(act("rollSelector", { count = 1 }) == false and data.cash == 1e30, "but not rolled for cash before its zone")
	local ok, results = act("rollGolden", 10)
	check(ok and #results == 10 and data.golden == 25 and data.pity.Ultimate <= 10 and data.usedTickets ~= true, "ten golden rolls")
	check(act("rollGolden", 3) == false and act("rollGolden") == false, "only one or ten")
	data.golden = 9; check(act("rollGolden", 10) == false and data.golden == 9, "never more than there are")
	data.golden = 0; check(act("pickHero", "x2") == false, "and without tickets the zone counts again")
	task.wait(1.1)
	-- Titles over the head, and the new achievements.
	local head = player.Character:FindFirstChild("Head")
	if not head then head = roblox.Instance.new("Part"); head.Name = "Head"; head.Parent = player.Character end
	check(act("visit", "Forge") and act("visit", "Nope") == false and data.stats.menus.Forge, "opened menus are noted")
	data.stats.combined, data.slots = 1, 4
	act("devStat", { stat = "zone", step = 0 }); task.wait(1.2)
	check(data.achievements.combined1 and data.achievements.slots4 and data.achievements.logins14, "achievements are awarded")
	check(act("title", "slots4"), "a title can be worn"); task.wait(0.1); frame()
	check(head:FindFirstChild("PlayerTitle") and head.PlayerTitle.Title.Words.Text:find("Squad Complete") ~= nil, "and floats over the player")
	act("title", "logins14"); task.wait(0.1); frame(); check(#head:GetChildren() >= 1 and head.PlayerTitle.Title.Words.Text:find("DEVOTED") ~= nil, "a new one replaces it")
	act("title", "logins14"); task.wait(0.1); frame(); check(head:FindFirstChild("PlayerTitle") == nil, "and taking it off removes it")
	for key, value in keep do data[key] = value end
	act("devStat", { stat = "zone", step = 0 }); task.wait(1.1)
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
task.wait(1.1)
check(act("wear", { companion = "c1", gear = "Weapon_Rare", from = "u2" }) == false and act("wear", { companion = "c1", gear = "Weapon_Rare", from = {} }) == false, "nor taken from someone who does not wear it")
check(F.wearers(data, "Weapon_Rare", "c1")[1] == "e1" and #F.wearers(data, "Weapon_Rare", "e1") == 0, "the wearer is known")
check(act("wear", { companion = "c1", gear = "Weapon_Rare", from = "e1" }) and data.companions.c1.gear.Weapon == "Weapon_Rare" and data.companions.e1.gear.Weapon == nil, "but it can move from one hero to another")
check(act("wear", { companion = "e1", gear = "Weapon_Rare", from = "c1" }) and act("wear", { companion = "c1", gear = "Weapon_Common" }), "and back")
task.wait(1.1)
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
do -- One hero alone: the best of what is free, and nothing off anyone else.
	local weapon = { Weapon_Mythic = 1, Weapon_Epic = 1, Weapon_Common = 1, Ring_Rare = 1 }
	local me = { level = 1, perks = {}, gear = weapon, gearFound = {}, equipped = { "l1", "c1" }, companions = { l1 = { level = 50, dupes = 0, gear = { Weapon = "Weapon_Mythic" } }, c1 = { level = 1, dupes = 0, gear = { Weapon = "Weapon_Common" } }, r1 = { level = 1, dupes = 0 } } }
	check(F.equipBest(me, "c1") and me.companions.c1.gear.Weapon == "Weapon_Epic" and me.companions.c1.gear.Ring == "Ring_Rare" and me.companions.l1.gear.Weapon == "Weapon_Mythic", "one hero takes the best free gear")
	check(F.equipBest(me, "c1") == false and me.companions.c1.gear.Weapon == "Weapon_Epic", "and keeps it when nothing is better")
	check(F.equipBest(me, "r1") and me.companions.r1.gear.Weapon == "Weapon_Common" and me.companions.r1.gear.Ring == nil, "someone else gets what is left")
	check(act("equipBest", "zz") == false and act("equipBest", {}) == false and act("equipBest", "c1") == true, "the button works")
	task.wait(1.1)
	check(act("takeOffAll", "c1") == true and next(data.companions.c1.gear) == nil and act("takeOffAll", "c1") == false and act("takeOffAll", 5) == false, "all gear comes off at once")
	local team = data.equipped
	check(act("clearTeam") == true and #data.equipped == 0 and act("clearTeam") == false, "the whole team goes to the bench")
	data.equipped = team; act("autoEquip")
end
do -- Every stat that builds are made of can be found in its slots.
	local wants = { Weapon = { "Attack", "CritDamage", "Crit", "Speed", "Cooldown" }, Ring = { "Attack", "Crit", "CritDamage", "Speed", "Cooldown" }, Gloves = { "CritDamage", "Attack", "Cooldown", "Speed" }, Necklace = { "Crit", "Attack", "CritDamage", "Cooldown" }, Charm = { "Speed", "Attack", "Cooldown", "Crit", "CritDamage" }, Relic = { "Cooldown", "Attack" } }
	local config = loaded[game:GetService("ReplicatedStorage").Shared.GameConfig:GetFullName()]
	for slot, stats in wants do
		for _, stat in stats do
			local found = 0
			for _, kind in config.GearKinds do found += if kind.Slot == slot and kind.Stat == stat then 1 else 0 end
			check(found == 1, slot .. " has one piece for " .. stat)
		end
	end
	-- A full crit set beats plain attack once both halves are there, although neither half does alone.
	local bag2 = {}
	for _, piece in { "Dagger", "Axe", "Weapon", "Necklace", "Pendant", "Ring", "Signet", "Band", "Gloves", "Gauntlets" } do bag2[piece .. "_Mythic"] = 1 end
	local me = { level = 1, perks = {}, gear = bag2, gearFound = {}, equipped = { "c1" }, companions = { c1 = { level = 1, dupes = 0 } } }
	F.autoEquip(me)
	local worn, most = F.companionDps("c1", me.companions.c1, me), 0
	for _, weapon in { "Dagger", "Axe", "Weapon" } do for _, neck in { "Necklace", "Pendant" } do for _, ring in { "Ring", "Signet", "Band" } do for _, glove in { "Gloves", "Gauntlets" } do
		most = math.max(most, F.companionDps("c1", { level = 1, dupes = 0, gear = { Weapon = weapon .. "_Mythic", Necklace = neck .. "_Mythic", Ring = ring .. "_Mythic", Gloves = glove .. "_Mythic" } }, me))
	end end end end
	check(worn > most * 0.999, "auto-equip finds the best build: " .. worn .. " of " .. most)
	-- Recycling everything leaves one of the best of each kind.
	local spare = F.recyclable("gear", { level = 1, perks = {}, gear = { Idol_Rare = 3, Idol_Common = 2, Amulet_Epic = 1, Relic_Mythic = 1, Pendant_Mythic = 1 }, gearFound = {}, equipped = { "c1" }, companions = { c1 = { level = 1, dupes = 0 } } })
	check(spare.Idol_Rare == 2 and spare.Idol_Common == 2 and spare.Amulet_Epic == nil, "recycling everything keeps the best of each kind")
	-- Player levels.
	local at, what = F.nextLevelBonus(1)
	check(at == 10 and what == "+10% attack" and F.levelBonuses(9).Attack == 1 and math.abs(F.levelBonuses(10).Attack - 1.1) < 1e-6, "the first breakpoint gives attack")
	check(select(2, F.nextLevelBonus(10)) == "+5% crit chance" and F.levelBonuses(20).Crit == 0.05, "the second gives crit chance")
	local high = F.levelBonuses(4000)
	check(high.Crit <= 0.2501 and high.Speed <= 0.2501 and high.Cooldown <= 0.1501 and high.Attack < 1e30, "the others stop somewhere, attack goes on")
	local function stats(level, party) return F.companionStats("l1", { level = 100, dupes = 0 }, { level = level, perks = {}, equipped = { "l1" }, companions = {}, party = party }) end
	check(stats(20).crit > stats(19).crit + 0.049 and stats(50).critDamage > stats(49).critDamage + 0.24, "the party feels them")
	check(math.abs(stats(1, { Focus = 0.2 }).cooldown - 0.2) < 1e-6 and stats(1, { Focus = 0.9 }).cooldown == 0.5, "a pet shortens cooldowns, up to half")
	check(math.abs(stats(1, { Tempo = 0.25 }).speed / stats(1).speed - 1.25) < 1e-6 and stats(1, { Tempo = 0.25 }).dps > stats(1, { Haste = 0.25 }).dps, "combat speed is more than attack speed")
	check(math.abs(F.every("l1", 3, 1, 0, 0.25) - 40) < 1e-6 and F.every("l1", 2, 1, 0, 0.25) == F.every("l1", 2, 1), "it hurries ultimates, and attacks bring it to the rest")
end
do -- Crit damage, cooldown and slots with two kinds.
	local me = { level = 1, perks = {}, gear = { Weapon_Rare = 1, Axe_Rare = 1, Necklace_Mythic = 1, Signet_Legendary = 1, Relic_Epic = 1 }, gearFound = { Necklace_Mythic = 40 }, equipped = { "l1" }, companions = { l1 = { level = 100, dupes = 0 } } }
	F.autoEquip(me)
	local hero = me.companions.l1
	check(hero.gear.Weapon == "Axe_Rare" and hero.gear.Necklace and hero.gear.Relic and hero.gear.Ring == "Signet_Legendary", "with a lot of crit chance the axe wins, not " .. tostring(hero.gear.Weapon))
	local stats = F.companionStats("l1", hero, me)
	check(math.abs(stats.critDamage - 1.75) < 1e-6 and math.abs(stats.cooldown - 0.12) < 1e-6 and stats.dps > F.companionDps("l1", { level = 100, dupes = 0 }, me), "axe and hourglass add their stats")
	me.gear.Necklace_Mythic = nil; F.autoEquip(me)
	check(hero.gear.Weapon == "Weapon_Rare" and hero.gear.Necklace == nil, "without it the plain weapon does")
	check(math.abs(F.every("l1", 3, 1, 0.12) - 50 * 0.88) < 1e-6 and F.every("x3", 5, 1, 0.5) == 7, "waits get shorter, but what lasts always ends first")
	for _, item in F.bannerItems("gear") do check(F.gearText(item.Id, 5):match("^[+-]%d+%% %l"), "every piece says what it gives") end
	check(#F.combineResults("gear", "Signet_Rare") == 1 and F.combineResults("gear", "Signet_Rare")[1] == "Signet_Epic", "combining keeps the kind")
	-- Accessories.
	local config, sum = loaded[game:GetService("ReplicatedStorage").Shared.GameConfig:GetFullName()], 0
	local models = loaded[game:GetService("ReplicatedStorage").Shared.OutfitModels:GetFullName()]
	for _, accessory in config.Accessories do
		sum += F.accessoryChance(accessory.Id)
		local count = #models.build(accessory.Id, 1)
		if meshPieces[accessory.Id] then
			check(count >= 1 and count <= 12 and F.isSpecialPiece(accessory), accessory.Name .. " is made of " .. count .. " meshes")
		else
			check(count > 10 and count < 270, accessory.Name .. " is built from " .. count .. " parts")
		end
	end
	check(math.abs(sum - 100) < 1e-6 and F.pickAccessory(0) and F.getAccessory(F.pickAccessory(99.999)).Season == nil and F.accessoryChance("Outfit_LotusPaladin") == 0, "chest odds add up, without the season's pieces")
	check(F.accessoryChance("Outfit_Foxfire") == 4 * F.accessoryChance("Outfit_OniCloak") and F.accessoryChance("Hair_FrostWolf") == F.accessoryChance("Outfit_OniCloak"), "hair and pieces of sets are rarer: " .. F.accessoryChance("Hair_FrostWolf"))
	for id in meshPieces do check(F.getAccessory(id), id .. " can be had") end
	-- Outfit sets.
	do
		local folder, inside = game:GetService("ReplicatedStorage"):FindFirstChild("OutfitMeshes"), 0
		for _, model in env.workspace:GetDescendants() do inside += if model.Name == "GG_Middle" then 1 else 0 end
		check(folder and #folder:GetChildren() >= 2 and inside == 0, "imported models go where clients can copy them")
		local kept, dust, bought = data.accessories, data.dust, data.boughtDust
		data.achievements.accessoryOn = true -- its dust would mix up the counts
		data.accessories, data.dust, data.boughtDust = { owned = {}, worn = {} }, 5499, 0; task.wait(1.1)
		for _, set in config.Sets do
			local _, list = F.getSet(set.Id)
			local price, single, owned = F.setPrice(data, set.Id)
			local slots = {}; for _, piece in list do slots[piece.Slot] = true end
			local places = 0; for _ in slots do places += 1 end
			check(#list >= 2 and places == #list and price == set.Dust and price < single * 0.5 and set.Price > price / 20 and owned == 0, set.Name .. ": " .. #list .. " pieces for " .. price .. " instead of " .. single)
		end
		check(act("buySet", "SugarBunny") == false and act("buySet", "zz") == false and act("buySet") == false and act("wearSet", 5) == false and next(data.accessories.owned) == nil, "no set without the dust")
		data.accessories.owned.Back_BunnyPack = true
		local price = F.setPrice(data, "SugarBunny")
		check(price == math.ceil(5500 * 7200 / 12200 / 10) * 10, "a set costs less with pieces of it: " .. price)
		data.boughtDust = 100
		check(act("buySet", "SugarBunny") and data.boughtDust == 0 and data.dust == 5499 - price + 100, "a set is bought, with bought dust first")
		check(data.accessories.owned.Hair_CottonBob and data.accessories.worn.Hair == "Hair_CottonBob" and data.accessories.worn.Outfit == "Outfit_SugarPuff" and data.accessories.worn.Hand == "Hand_SugarSatchel", "and worn at once")
		check(act("buySet", "SugarBunny") == false and data.dust == 5499 - price + 100, "but not twice")
		task.wait(1.1)
		-- Pieces of different sets go together.
		data.accessories.owned.Legs_PlaidPleats = true
		check(act("wearAccessory", "Legs_PlaidPleats") and data.accessories.worn.Legs == "Legs_PlaidPleats" and data.accessories.worn.Outfit == "Outfit_SugarPuff", "pieces can be mixed")
		check(act("wearSet", "SugarBunny") and data.accessories.worn.Legs == "Legs_SugarPleats", "and the set goes back on together")
		local dummy = roblox.Instance.new("Model")
		for _, name in { "Head", "UpperTorso", "LowerTorso", "LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm", "LeftHand", "RightHand", "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg", "LeftFoot", "RightFoot" } do local limb = roblox.Instance.new("Part"); limb.Name = name; limb.Size = Vector3.new(1, 1.2, 1); limb.CFrame = CFrame.new(5, 0, 0); limb.Parent = dummy end
		models.dress(dummy, F.looks(data))
		local sleeve; for _, part in dummy.Outfit:GetChildren() do if part.Name == "Outfit_SugarPuff2__RightUpperArm" then sleeve = part end end
		local entry; for _, e in meshPieces.Outfit_SugarPuff do if e.Mesh == "Outfit_SugarPuff2__RightUpperArm" then entry = e end end
		check(#dummy.Outfit:GetChildren() > 12 and sleeve and math.abs(sleeve.Size.X - entry.Size.X) < 1e-3 and math.abs(sleeve.CFrame.X - 5 - entry.Middle.X) < 1e-3 and (folder:FindFirstChild("GG_Sets") or sleeve.CFrame.LookVector.Z < -0.99), "an imported set is turned the right way and fits: " .. #dummy.Outfit:GetChildren())
		for _, name in { "LeftUpperArm", "RightUpperArm" } do local worn = 0; for _, part in dummy.Outfit:GetChildren() do if part:FindFirstChildOfClass("Weld") and part.Weld.Part0 == dummy[name] then worn += 1; check(part.Name:find(name, 1, true), part.Name .. " is on the " .. name) end end; check(worn == 1, "one sleeve for each arm") end
		local bob = meshPieces.Hair_CottonBob[1].Mesh
		models.dress(dummy, { Hair = "Hair_CottonBob", Head = "Head_AlleyCat" })
		check(dummy.UpperTorso.Transparency == 0 and dummy.Outfit:FindFirstChild(bob) and dummy.Outfit:FindFirstChild(bob .. "__Top").Size.Y < 0.5, "a hat presses the hair flat, and leaves no bald spot")
		local bare = roblox.Instance.new("Model"); dummy.Head:Clone().Parent = bare; models.dress(bare, { Head = "Head_MoonBeret" }); local alone = bare.Outfit.Head_MoonBeret.Size.X
		models.dress(bare, { Head = "Head_MoonBeret", Hair = "Hair_CottonBob" }); check(bare.Outfit.Head_MoonBeret.Size.X > alone * 1.15 and bare.Outfit[bob .. "__Top"].Size.Y < 0.5, "a cap grows over the hair")
		models.dress(dummy, { Hair = "Hair_CottonBob", Head = "Head_NightBat" })
		check(not dummy.Outfit:FindFirstChild(bob), "a hood hides it")
		models.dress(dummy, { Hair = "Hair_CottonBob", Head = "Head_TeddyHood" }); check(not dummy.Outfit:FindFirstChild(bob) and dummy.Outfit:FindFirstChild("Head_TeddyHood"), "so does a new one")
		-- What is for the hand floats beside the body or hangs from the hip, and what is for the back is there once.
		local root = dummy:FindFirstChild("HumanoidRootPart") or dummy.UpperTorso:Clone(); root.Name = "HumanoidRootPart"; root.Parent = dummy
		for _, id in { "Hand_LotusStaff", "Hand_LaceParasol", "Hand_DrakeBlade" } do
			models.dress(dummy, { Hand = id }); local floater = dummy.Outfit:FindFirstChild("Floater")
			check(floater and floater.Weld.Part0 == root and floater:GetAttribute("Rest"), id .. " floats beside the player")
		end
		models.dress(dummy, { Hand = "Hand_SugarSatchel" }); check(#dummy.Outfit:GetChildren() > 1 and not dummy.Outfit:FindFirstChild("Floater"), "the satchel hangs from the hip")
		for id, list in meshPieces do
			if F.getAccessory(id).Slot == "Back" then
				models.dress(dummy, { Back = id }); local seen, twice = {}, nil
				for _, part in dummy.Outfit:GetChildren() do twice = twice or part.Name:match("^Back_") and seen[part.Name] and part.Name; seen[part.Name] = true end
				check(not twice, id .. " is worn once, not twice: " .. tostring(twice))
			end
		end
		-- Without the import nothing of this is offered.
		local empty = luau.load(game:GetService("ReplicatedStorage").Shared.OutfitLibrary.Source, { environment = { game = { GetService = function() return roblox.Instance.new("Folder") end }, workspace = env.workspace, script = { Parent = {} }, require = function() return meshPieces end, CFrame = CFrame, Vector3 = Vector3, Instance = Instance }, injectGlobals = true })()
		check(empty.ready("Head_Kitty") and not empty.ready("Hair_CottonBob"), "pieces that were not imported are left out")
		-- What only comes from the season pass.
		data.dust = 99999; check(act("buyAccessory", "Outfit_LotusPaladin") == false and data.dust == 99999, "season pieces are not sold")
		act("devStat", { stat = "zone", step = 0 }); task.wait(0.1) -- so that achievements pay now, and not into the next counts
		data.accessories, data.dust, data.boughtDust = kept, dust, bought
	end
	local dust = data.dust; data.dust, data.accessories = 700, { owned = {}, worn = {} }; task.wait(1.1)
	check(act("wearAccessory", "Head_Kitty") == false and act("buyAccessory", "Head_Kitty") == false and act("buyAccessory", "zz") == false and act("buyAccessory") == false, "not without the dust")
	check(act("buyAccessory", "Head_AlleyCat") and data.dust == 100 and data.accessories.worn.Head == "Head_AlleyCat" and act("buyAccessory", "Head_AlleyCat") == false, "an accessory is bought once and goes on: " .. data.dust .. " " .. tostring(data.accessories.worn.Head))
	task.wait(0.2) -- the body may have to change first
	check(character:FindFirstChild("Outfit") and #character.Outfit:GetChildren() > 20, "and shows on the character")
	check(act("wearAccessory", "Head_AlleyCat") and data.accessories.worn.Head == nil, "and comes off")
	-- Hats and hair fit any head. Clothes come with the one body they are made for, and the avatar's own comes back without them.
	do
		local function near(a, b) return math.abs(a - b) < 0.02 end
		local function head(size, marks, kind)
			local dummy, part = roblox.Instance.new("Model"), roblox.Instance.new(kind or "MeshPart")
			part.Name, part.Size, part.Parent = "Head", size, dummy
			for name, at in marks or {} do local point = roblox.Instance.new("Attachment"); point.Name, point.CFrame, point.Parent = name, CFrame.new(at), part end
			models.dress(dummy, { Head = "Head_AlleyCat" })
			local low, high = Vector3.one * 99, Vector3.one * -99
			for _, piece in dummy.Outfit:GetChildren() do low, high = low:Min(piece.CFrame.Position), high:Max(piece.CFrame.Position) end
			return high - low, low
		end
		local plain, lowest = head(Vector3.one * 1.2)
		local big = head(Vector3.one * 1.8); check(near(big.X, plain.X * 1.5) and near(big.Y, plain.Y * 1.5), "a hat grows with the head: " .. tostring(big))
		local eared = head(Vector3.new(1.2, 2.4, 1.2), { HatAttachment = Vector3.new(0, 0.1, 0), FaceCenterAttachment = Vector3.new(0, -0.5, 0), FaceFrontAttachment = Vector3.new(0, -0.5, -0.6) }); check(near(eared.Y, plain.Y), "tall ears on a head do not stretch a hat: " .. tostring(eared))
		local _, low = head(Vector3.new(1.2, 2.4, 1.2), { HatAttachment = Vector3.new(0, 0.1, 0), FaceCenterAttachment = Vector3.new(0, -0.5, 0), FaceFrontAttachment = Vector3.new(0, -0.5, -0.6) }); check(near(low.Y, lowest.Y - 0.5), "and it sits where the face is")
		check(near(head(Vector3.new(2, 1, 1), nil, "Part").X, plain.X) and near(head(Vector3.one * 0.1).X, plain.X), "old and hidden heads count as ordinary")
		local wide = head(Vector3.new(1.8, 1.2, 1.2)); check(wide.X > plain.X * 1.1 and wide.X < plain.X * 1.25, "a wide head stretches it only a little: " .. tostring(wide))
		local kept = data.accessories
		data.accessories = { owned = { Legs_PlumPlaid = true, Outfit_RibbonHoodie = true, Head_AlleyCat = true }, worn = {} }
		act("wearAccessory", "Head_AlleyCat"); act("wearAccessory", "Head_AlleyCat"); task.wait(0.3)
		local list = applied[humanoid] or {}; local before = #list
		act("wearAccessory", "Head_AlleyCat"); task.wait(0.2); check(#(applied[humanoid] or {}) == before and character:FindFirstChild("Outfit"), "a hat leaves the body alone")
		act("wearAccessory", "Legs_PlumPlaid"); act("wearAccessory", "Outfit_RibbonHoodie"); task.wait(0.3)
		list = applied[humanoid] or {}; local now = list[#list]
		check(#list == before + 1 and now.Torso == 0 and now.LeftLeg == 0 and now.Head == 77 and near(now.HeightScale, 1) and now.BodyTypeScale == 0, "clothes come with their body, once, and the face stays: " .. #list - before)
		check(character:FindFirstChild("Outfit") and #character.Outfit:GetChildren() > 60, "and both pieces are on")
		act("wearAccessory", "Legs_PlumPlaid"); act("wearAccessory", "Outfit_RibbonHoodie"); task.wait(0.3)
		list = applied[humanoid]; now = list[#list]
		check(#list == before + 2 and now.Torso == 77 and near(now.HeightScale, 1.05) and now.BodyTypeScale == 1, "the own body comes back: " .. #list - before)
		act("wearAccessory", "Head_AlleyCat"); data.accessories = kept
	end
	task.wait(1.1)
	-- A whole outfit on both kinds of character.
	for _, names in { { "Head", "UpperTorso", "LowerTorso", "RightHand", "LeftUpperArm", "RightFoot" }, { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" } } do
		local dummy = roblox.Instance.new("Model")
		for _, name in names do local limb = roblox.Instance.new("Part"); limb.Name = name; limb.Size = Vector3.new(1, 2, 1); limb.Parent = dummy end
		models.dress(dummy, { Outfit = "Outfit_NightLine", Back = "Back_Seraph", Hand = "Hand_MilkTea", Face = "Face_Rebel" })
		check(#dummy.Outfit:GetChildren() > 180 and dummy.Outfit:FindFirstChild("LeftWing") and dummy.Outfit:FindFirstChild("RightWing"), "accessories fit both kinds of character: " .. #dummy.Outfit:GetChildren())
	end
	-- Clothes that only cover a part leave the avatar's own on the rest. All places can be filled at once.
	do
		local dummy = roblox.Instance.new("Model")
		for _, name in { "Head", "UpperTorso", "LowerTorso", "LeftUpperArm", "LeftLowerArm", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot" } do local limb = roblox.Instance.new("Part"); limb.Name = name; limb.Size = Vector3.new(1, 1, 1); limb.Parent = dummy end
		local own = {}
		for _, kind in { "Shirt", "Pants", "LeftShoe" } do
			local item, handle = roblox.Instance.new("Accessory"), roblox.Instance.new("Part"); item.AccessoryType = roblox.Enum.AccessoryType[kind]; handle.Name = "Handle"; handle.Parent = item; item.Parent = dummy; own[kind] = handle
		end
		models.dress(dummy, { Outfit = "Outfit_RibbonHoodie" })
		check(own.Shirt.Transparency == 1 and own.Pants.Transparency == 0 and own.LeftShoe.Transparency == 0, "the hoodie leaves trousers and shoes")
		models.dress(dummy, { Outfit = "Outfit_RibbonHoodie", Legs = "Legs_PlumPlaid", Feet = "Feet_RibbonKicks", Neck = "Neck_Heartlock", Head = "Head_SugarImp", Back = "Back_CottonCandy" })
		check(own.Pants.Transparency == 1 and own.LeftShoe.Transparency == 1 and #dummy.Outfit:GetChildren() > 250, "the whole set goes on together: " .. #dummy.Outfit:GetChildren())
		models.dress(dummy, {})
		check(own.Shirt.Transparency == 0 and own.Pants.Transparency == 0 and own.LeftShoe.Transparency == 0, "and comes off again")
	end
	-- A chest waits to be walked to, and stays behind when its zone is left.
	data.dust = 0
	local function chest() for _, item in env.workspace.Coins:GetChildren() do if item:GetAttribute("Chest") then return item end end end
	act("devChest"); task.wait(0.1)
	check(chest() ~= nil and data.accessories.owned.Head_AlleyCat, "a chest appears")
	local before = 0; for _ in data.accessories.owned do before += 1 end
	root.CFrame = CFrame.new(chest().CFrame.Position); task.wait(0.4)
	local after = 0; for _ in data.accessories.owned do after += 1 end
	check(chest() == nil and (after == before + 1 or data.dust >= 40), "and is opened by walking into it")
	act("devChest"); task.wait(0.1); root.CFrame = CFrame.new(player:GetAttribute("Center") + Vector3.new(-50, 3, 0))
	data.dust = dust
end

-- Recycling, combining and the dust shop.
data.equipped = { "c1" }
do -- Equipment stars: every copy ever found counts, and they never go down again.
	local own = { gear = {}, gearFound = {}, level = 1, perks = {} }
	local new = F.addGear(own, "Weapon_Rare")
	check(new and F.gearStars(own, "Weapon_Rare") == 0, "a first copy has no star")
	local _, star = F.addGear(own, "Weapon_Rare")
	check(star == 1 and F.gearValue("Weapon_Rare", 1) > F.gearValue("Weapon_Rare"), "a second copy gives one")
	own.gear.Weapon_Rare = 1
	check(F.gearStars(own, "Weapon_Rare") == 1, "and it stays when a copy is recycled")
	local hero = { level = 1, dupes = 0, gear = { Weapon = "Weapon_Rare" } }
	check(math.abs(F.companionStats("c1", hero, own).attack / F.companionStats("c1", hero, { gear = {}, level = 1, perks = {} }).attack - 1.33 / 1.3) < 1e-6, "stars add to the piece's bonus")
	hero.gearStars = { Weapon = 5 }
	check(math.abs(F.wornStars(hero, own).Weapon - 5) < 1e-6, "someone else's hero keeps its own stars")
	own = { gear = { Weapon_Rare = 1, Weapon_Epic = 1 }, gearFound = { Weapon_Rare = 40 }, level = 1, perks = {}, equipped = { "c1" }, companions = { c1 = { level = 1, dupes = 0 } } }
	F.autoEquip(own); check(own.companions.c1.gear.Weapon == "Weapon_Rare", "auto-equip compares what pieces give")
	own.gearFound.Weapon_Legendary, own.gear.Weapon_Legendary, own.gear.Weapon_Mythic = 40, 1, 1
	F.autoEquip(own); check(own.companions.c1.gear.Weapon == "Weapon_Legendary", "so a five star Legendary beats a plain Mythic")
	check(F.odds(5, "gear").Mythic == 0.6 and F.odds(4, "gear").Mythic == 0 and F.tierWith("Mythic") == 5 and F.rank("Mythic") == 6, "Mythic gear comes from tier 5")
	check(act("combine", { id = "Weapon_Legendary" }) == false, "and never from combining")
end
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
check(act("recycleAll", { banner = "companion", rarities = { Common = true } }) and data.companions.c1.dupes == 15, "recycling a whole rarity keeps the stars")
data.dust = 2999
check(act("buyWithDust", { id = "l1" }) == false, "dust shop checks the price")
data.dust = 3000
check(act("buyWithDust", { id = "l1" }) and data.companions.l1.dupes == 1 and data.dust == 0, "dust buys the exact item")
task.wait(1.1)
-- Combine odds, measured on the real action.
local Actions, wins = loaded[server.Actions:GetFullName()], 0
Actions.onLegendary = nil
for _ = 1, 20000 do
	local fake = { data = { level = 1, equipped = {}, companions = {}, gear = { Ring_Uncommon = 3 }, usedTickets = false, stats = { combined = 0, upgraded = 0 } } }
	local _, prize = Actions.combine(player, fake, { id = "Ring_Uncommon" })
	if prize then wins += 1 end
end
check(math.abs(wins / 20000 - 0.45) < 0.015, "combine odds match the screen: " .. wins / 20000)
do -- Everything at once: only the rarities asked for, until no set is left, and nothing appears or vanishes by itself.
	local fake = { data = { level = 1, equipped = {}, companions = {}, stats = { combined = 0, upgraded = 0 }, gear = { Ring_Common = 100, Ring_Rare = 9, Weapon_Epic = 9 }, usedTickets = false } }
	local fine, all = Actions.combineAll(player, fake, { banner = "gear", rarities = { Common = true, Uncommon = true } })
	local bag2 = fake.data.gear
	check(fine and bag2.Ring_Common < 3 and bag2.Ring_Uncommon < 3 and bag2.Ring_Rare >= 9 and bag2.Weapon_Epic == 9, "combine all follows the filter")
	check(all.tries >= 40 and all.wins > 15 and #all.best == 10, "and reports what happened: " .. all.tries .. " tries")
	check(Actions.combineAll(player, fake, { banner = "gear", rarities = { Common = true } }) == false, "nothing left to combine")
	local _, dust = Actions.recycleAll(player, { data = { level = 1, equipped = {}, companions = {}, stats = { combined = 0, upgraded = 0 }, dust = 0, gear = { Ring_Legendary = 2 } } }, { banner = "gear", rarities = { Legendary = true } })
	check(type(dust) == "string", "Legendary pieces are never recycled all at once")
end
do -- Money nobody picks up goes away after a while.
	local rules, list = loaded[game:GetService("ReplicatedStorage").Shared.GameConfig:GetFullName()].Drops, env.workspace.Coins
	check(rules.Lifetime == 30, "money lies there for 30 seconds")
	rules.Lifetime = 0.6; local cash, there = data.cash, #list:GetChildren()
	loaded[server.Drops:GetFullName()].spawn(player, root.CFrame.Position + Vector3.new(0, 0, 90), 123456)
	task.wait(0.2); check(#list:GetChildren() > there, "it lies there"); task.wait(1)
	local gone = true; for _, coin in list:GetChildren() do gone = gone and coin:GetAttribute("Value") ~= 123456 end
	check(gone and data.cash < cash + 123456, "money left alone is gone and not paid out"); rules.Lifetime = 30
end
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
loaded[game:GetService("ReplicatedStorage").Shared.GameConfig:GetFullName()].TestBuild = false
check(act("devCash") == false and act("devUnlockAll") == false and act("devEverything") == false, "other players cannot use dev tools")
loaded[game:GetService("ReplicatedStorage").Shared.GameConfig:GetFullName()].TestBuild = true
check(act("devStat", { stat = "zone", step = 0 }), "but everyone can in a test build")
SIM.CreatorId = 1
act("devStat", { stat = "slots", step = 10 })
act("devUnlockAll")
check(#C_all(data.companions) == 34, "unlock everything")
do -- One button opens the whole game. Everything is put back after.
	local function copy(value) if type(value) ~= "table" then return value end; local new = {}; for k, v in value do new[k] = copy(v) end; return new end
	local kept = copy(data)
	local C1 = loaded[game:GetService("ReplicatedStorage").Shared.GameConfig:GetFullName()]
	check(act("devEverything") == true, "unlock all runs"); task.wait(0.2)
	local owned = 0; for _, item in C1.Shop do owned += if data.passes[item.Id] then 1 else 0 end
	check(data.zone == C1.MaxZone and data.slots == 4 and data.companions.x1.level >= 100 and owned == #C1.Shop and #data.shop.pets == 4 and data.dust >= 1e6 and next(data.accessories.owned) ~= nil, "one button opens the whole game")
	check(act("roll", { banner = "gear", count = 1, tier = 1 }) ~= nil, "and the game goes on")
	for key in data do data[key] = kept[key] end; for key, value in kept do data[key] = value end
	task.wait(1.1); act("devStat", { stat = "zone", step = 0 })
end
act("devOutfit"); act("devEssence")
for _, id in { "l1", "r2", "u2" } do act("equip", id) end
task.wait(1.1)
act("devStat", { stat = "slots", step = -1 })
data.companions.l1.level, data.companions.r2.level, data.companions.l1.dupes, data.companions.r2.dupes = 26, 17, 7, 1
data.equipped = { "l1", "r2", "u2" }
act("autoEquip")
task.wait(0.3)

-- The shop: bought passes work at once, for the group too, and the best vac pet counts.
do
	local S, F2 = loaded[game:GetService("ReplicatedStorage").Shared.GameConfig:GetFullName()], loaded[game:GetService("ReplicatedStorage").Shared.Formulas:GetFullName()]
	check(F2.bossTime(data) == 60 and F2.vacNumber(data) == data.magnet, "nothing extra without a purchase")
	F2.getShopItem("pet_drake").PassId = 777
	bag(game:GetService("MarketplaceService")).PromptGamePassPurchaseFinished:Fire(player, 777, false); task.wait(0.05)
	check(not data.passes.pet_drake, "closing the window buys nothing")
	bag(game:GetService("MarketplaceService")).PromptGamePassPurchaseFinished:Fire(player, 777, true); task.wait(1.3)
	check(data.passes.pet_drake and player:GetAttribute("Pets") == "pet_drake" and data.party.Fortune == 0.75 and data.party.Might == 0.08, "a bought pet comes along and helps")
	check(act("useItem", "pet_drake") and player:GetAttribute("Pets") == "", "and can be put away"); act("useItem", "pet_drake"); task.wait(1.1)
	for _, id in { "pet_cinder", "pet_phoenix", "pet_griffin", "pet_moonwolf" } do act("devShop", id) end; task.wait(1.2)
	check(player:GetAttribute("Pets") == "pet_drake,pet_cinder,pet_phoenix,pet_griffin" and math.abs(data.party.Might - 0.41) < 1e-9, "four pets come along and add up: " .. player:GetAttribute("Pets") .. " " .. tostring(data.party.Might))
	do -- What pets can do to damage.
		local paid = {}; for _, item in S.Shop do if item.Kind == "Pet" and not item.Cash then table.insert(paid, item.Id) end end
		local most = 0
		for a = 1, #paid do for b = a + 1, #paid do for c = b + 1, #paid do for d = c + 1, #paid do most = math.max(most, F2.petDamage(F2.petTotals({ paid[a], paid[b], paid[c], paid[d] }))) end end end end
		check(most > 1.9 and most <= S.MostPetDamage, "the best four pets stay under the limit: " .. most)
		local group = F2.limitPets({ Might = 0.5, Haste = 0.5, Tempo = 0.2, Fortune = 3 })
		check(math.abs(F2.petDamage(group) - 2) < 1e-6 and group.Fortune == 3, "a group is held to twice the damage, money is not")
	end
	check(act("useItem", "pet_moonwolf") == false and #data.shop.pets == 4, "a fifth one has to wait")
	for _ = 1, 40 do frame() end
	local out = 0
	for _, m in env.workspace.Followers:GetChildren() do if m.Name == "Cinder" or m.Name == "Phoenix" or m.Name == "Griffin" or m.Name == "River Drake" then out += 1 end end
	check(out >= 4, "all four are drawn, " .. out); task.wait(1.1)
	act("devShop", "vac_turbo"); act("devShop", "time_gold"); act("devShop", "trail_ember")
	check(F2.vac(player:GetAttribute("Magnet")).Name == "Turbo vac" and F2.bossTime(data) == 120, "vac pet and hourglass count")
	check(root:FindFirstChild("ShopTrail") ~= nil, "the trail shows")
	for _ = 1, 40 do frame() end
	local pet
	for _, m in env.workspace.Followers:GetChildren() do if m.Name == "River Drake" then pet = m end end
	check(pet ~= nil and (pet.Root.CFrame.Position - root.CFrame.Position).Magnitude < 12, "the pet walks along")
	task.wait(1.1)
	act("devShop", "vac_turbo"); act("devShop", "time_gold")
	-- A pet that vacuums does so only while it is out, and runs for the money itself.
	data.magnet = 0; task.wait(1.1)
	for _, id in { "pet_cinder", "pet_phoenix", "pet_griffin", "pet_moonwolf" } do act("devShop", id) end; act("devShop", "pet_crab"); task.wait(1.2)
	check(table.find(data.shop.pets, "pet_crab") and F2.vac(F2.vacNumber(data)).Id == "pet_crab", "a vac pet that is out fetches money")
	local cash = data.cash
	loaded[server.Drops:GetFullName()].spawn(player, root.CFrame.Position + Vector3.new(0, 0, 38), 5000)
	for _ = 1, 30 do frame() end
	task.wait(1); check(data.cash > cash or data.stats.best and data.cash ~= cash, "it picks up far away money: " .. data.cash - cash)
	act("useItem", "pet_crab"); check(F2.vacNumber(data) == 0, "and not once it is put away")
	act("devShop", "pet_crab"); task.wait(1.1)
	F2.getShopItem("pet_drake").PassId = 0
end

-- A purchase is granted once even if Roblox sends the receipt again.
local C = loaded[game:GetService("ReplicatedStorage").Shared.GameConfig:GetFullName()]
local buy = game:GetService("MarketplaceService").ProcessReceipt
check(buy({ ProductId = 999, PlayerId = 1, PurchaseId = "x" }) == roblox.Enum.ProductPurchaseDecision.NotProcessedYet, "unknown product refused")
do -- Dust packs.
	local dust, bought, mine = data.dust, data.boughtDust, data.accessories
	data.dust, data.boughtDust, data.accessories = 500, 0, { owned = {}, worn = {} }; task.wait(1.1)
	check(act("devDustPack", 1) and data.boughtDust == 600 and act("devDustPack", 99) == false, "a dust pack")
	check(act("buyWithDust", { id = "l1" }) == false and act("buyWithDust", { id = "c1" }) and data.boughtDust == 600 and data.dust == 490, "bought dust never pays for heroes")
	check(act("buyAccessory", "Head_AlleyCat") and data.boughtDust == 0 and data.dust == 490, "it pays for outfits first")
	data.boughtDust = 100; check(act("buyAccessory", "Head_SatinBow") and data.boughtDust == 0 and data.dust == 390, "found dust adds the rest")
	data.dust, data.boughtDust, data.accessories = dust, bought, mine
end
if C.TicketProducts[1].ProductId ~= 0 then
	local receipt = { ProductId = C.TicketProducts[1].ProductId, PlayerId = 1, PurchaseId = "abc" }
	check(buy(receipt) == roblox.Enum.ProductPurchaseDecision.PurchaseGranted and data.tickets == 1, "ticket granted")
	buy(receipt)
	check(data.tickets == 1, "receipt is not granted twice")
	check(act("rollTicket", { banner = "gear", count = 10 }) == false and data.tickets == 1, "ten rolls need ten tickets")
	check(act("rollTicket", { banner = "gear", count = 1 }) == true and data.tickets == 0, "ticket rolls")
	data.tickets = 12
	local _, many = act("rollTicket", { banner = "companion", count = 10 })
	check(#many == 10 and data.tickets == 2, "ten rolls for ten tickets")
	player:SetAttribute("PaidRollsAllowed", false)
	data.tickets = 1
	check(act("rollTicket", { banner = "gear", count = 1 }) == false and data.tickets == 1, "restricted player cannot use tickets")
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
	local pair, off = hud.Team.Helpers, loaded[game:GetService("StarterPlayer").StarterPlayerScripts.Client.Theme:GetFullName()].Off
	local function lit() local n = 0; for _, one in pair:GetChildren() do check(one.Visible, one.Label.Text .. " stays on screen"); n += if one.BackgroundColor3 ~= off then 1 else 0 end return n end
	check(pair.Visible and lit() == 0, "with nothing to level or wear both team buttons are grey: " .. lit()); snapshot("team-buttons-off")
	for _, name in { "Zones", "Upgrades", "Companions", "Forge", "Card1" } do check(not marked(name), "no " .. name .. " mark for a new player") end
	data.cash, data.level = 1000, 7
	data.companions.r1 = { level = 1, dupes = 0 }
	data.gear = { Weapon_Common = 4 }
	act("devStat", { stat = "zone", step = 0 })
	task.wait(0.3)
	for _, name in { "Zones", "Upgrades", "Companions", "Forge", "Card1" } do check(marked(name), name .. " is marked, in zone " .. data.zone .. " with $" .. data.cash) end
	check(pair.Visible and lit() == 2, "and light up when they help: " .. lit()); snapshot("team-buttons-on")
	snapshot("hud-marks")
	for _, name in { "Zones", "Upgrades", "Companions", "Forge", "Card1" } do open(name) end
	act("devStat", { stat = "zone", step = 0 })
	task.wait(0.3)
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
press("Card1"); snapshot("companion"); press("StarButton"); snapshot("StarPowers"); check(gui.WindowHolder.Window.Content:FindFirstChild("StarPowers") ~= nil and gui.WindowHolder.Window.Content.StarPowers:FindFirstChild("Star5") ~= nil, "every star says what it gives"); check(gui.WindowHolder.Window.Content.StarPowers.Star5:FindFirstChild("Words") ~= nil, "lines with a keyword are shown too"); press("Back to gear"); frame(); check(gui.WindowHolder.Window.Visible, "clicking a card opens the window"); press("✕")
check(not gui.WindowHolder.Window.Visible, "window closes")
for key, name in { M = "Zones", P = "Profile" } do
	local function tap(typing) game:GetService("UserInputService").InputBegan:Fire({ KeyCode = roblox.Enum.KeyCode[key] }, typing); task.wait(0.05); frame() end
	tap(true); check(not gui.WindowHolder.Window.Visible, key .. " does nothing while typing")
	tap(false); check(gui.WindowHolder.Window.Visible, key .. " opens a menu"); snapshot("key-" .. name)
	tap(false); check(not gui.WindowHolder.Window.Visible, key .. " closes it again")
end
-- A sixth argument such as "Forge,Shop" looks at those menus only.
for _, name in if process.args[6] then process.args[6]:split(",") else { "Shop", "Companions", "Gacha", "Borrow", "Forge", "Upgrades", "Zones", "Group", "Rebirth", "Outfit", "Rewards", "Profile", "DEV" } do
	if name == "Borrow" then
		press("Group"); press("Choose"); task.wait(0.2); press("See heroes"); snapshot(name)
		press("Borrow"); task.wait(0.1)
	else
		press(name); snapshot(name)
	end
	if name ~= "Attack" then check(CHAT == not gui.WindowHolder.Window.Visible, "the chat steps aside for " .. name) end
	if name == "Gacha" then press("Tab_companion"); snapshot("Gacha")
		if player:GetAttribute("PaidRollsAllowed") and button("TICKETS", true) then press("TICKETS"); snapshot("Tickets"); press("‹  Back") end
		press("See every item and its odds"); snapshot("AllOdds"); press("‹  Back")
		press("Tab_gear"); snapshot("GearGacha"); press("Tier5"); snapshot("MythicGacha"); press("Tier1")
		loaded[game:GetService("ReplicatedStorage").Shared.GameConfig:GetFullName()].Christmas.On = true; press("Tab_companion"); press("Tab_christmas"); snapshot("Christmas"); press("Tier5"); frame(); snapshot("Christmas5")
		press("Inspect_x5"); check(gui.WindowHolder.Window.Content:FindFirstChild("OnlyThere") ~= nil and button("Aim for this hero", true) == nil, "a Christmas hero cannot be aimed for"); frame(); snapshot("ChristmasInspect"); press("NextHero"); snapshot("ChristmasNext"); press("‹  Back")
		press("See every hero and their odds"); snapshot("ChristmasOdds"); press("‹  Back"); press("Tier1")
		press("Tab_selector"); task.wait(0.1); snapshot("Selector"); act("pickHero", "l1"); data.pity.Legendary = 130; task.wait(1.1); data.golden = 37; act("devStat", { stat = "zone", step = 0 }); task.wait(0.1); snapshot("SelectorLegendary"); check(button("ROLL 10", true) ~= nil and button("GoldenRoll10", true) ~= nil, "one and ten rolls, for cash and for tickets"); data.golden = 0; press("Odds"); snapshot("SelectorOdds"); press("‹  Back"); press("Inspect_l8"); check(gui.WindowHolder.Window.Content.Stage:FindFirstChild("Model") ~= nil and button("Aim for this hero", true) ~= nil, "a hero can be inspected"); frame(); snapshot("Inspect"); press("NextHero"); snapshot("InspectNext"); press("‹  Back") end
	if name == "Profile" then press("Hero1"); snapshot("ProfileHero"); press("Back"); press("Heroes"); snapshot("ProfileHeroes"); press("Achievements"); snapshot("Achievements"); press("My card")
		local function shown() -- how many parts the character in the window is made of
			local count = 0
			for _, view in gui.WindowHolder.Window.Content:GetDescendants() do
				if view.Name == "Character" then for _, part in view:GetDescendants() do count += if part:IsA("BasePart") then 1 else 0 end end
			end
			return count
		end
		local before, bare = data.accessories.worn.Head, shown()
		check(bare >= 8, "the profile shows the character, " .. bare)
		press("WearFace"); if button("✓ Owned only", true) then press("✓ Owned only") end; check(gui.WindowHolder.Window.Content:FindFirstChild("Face_Rebel", true) ~= nil, "a slot of the profile opens the outfit there")
		data.accessories.worn.Head = nil; act("devStat", { stat = "zone", step = 0 }); task.wait(0.3); local without = shown()
		data.accessories.owned.Head_Kitty = true; act("wearAccessory", "Head_Kitty"); task.wait(0.3)
		check(without >= 8 and shown() > without, "a new piece shows on the character at once, " .. without .. " to " .. shown())
		data.accessories.worn.Head = before
		-- Pictures come with things that are found for the first time.
		local client = game:GetService("StarterPlayer").StarterPlayerScripts.Client
		local news = loaded[client.Interface:GetFullName()].news
		for index, first in { { "accessory", "Head_Kitty" }, { "accessory", C.Accessories[1].Id }, { "found", "Weapon_Epic", nil, true } } do
			news(table.unpack(first, 1, 4)); check(#gui.Loot:GetChildren() == index + 1, "a card for a new " .. first[1])
		end
		press("Profile"); news("invite", 5, "Dana"); check(#gui.Loot:GetChildren() == 4 and gui.Toast.Visible, "a message leaves the cards alone"); task.wait(0.3); snapshot("loot")
		news("accessory", "Head_Kitty", 40); check(#gui.Loot:GetChildren() == 4, "no card for a repeat")
		news("found", "Ring_Rare", nil, true); news("found", "Axe_Rare", 2); check(#gui.Loot:GetChildren() == 4, "more than three wait")
		task.wait(1.5); check(gui:FindFirstChild("Flying") == nil and gui.Loot.Found.Picture.Visible, "nothing takes off while the cards are up")
		local early = {}; for _, card in gui.Loot:GetChildren() do if card.Name == "Found" then table.insert(early, card) end end
		local left = 8; while left > 0 and not gui:FindFirstChild("Flying") do left -= task.wait(0.03) end
		local flown = 0; for _, item in gui:GetChildren() do flown += if item.Name == "Flying" then 1 else 0 end
		check(flown == 2, "outfit pieces stay behind for their menu, gear does not: " .. flown)
		local flying = gui:FindFirstChild("Flying"); local from = flying and flying.Position.X.Offset
		while left > 0 and flying and flying.Position.X.Offset == from do left -= task.wait(0.03) end
		local up = 0; for _, card in early do up += if card.Parent then 1 else 0 end
		check(flying and up == 0, "they fly once the cards are gone: " .. up); task.wait(0.3); snapshot("loot-flying")
		task.wait(1.5); check(#gui.Loot:GetChildren() == 3 and gui:FindFirstChild("Flying") == nil, "then the others get their turn, " .. #gui.Loot:GetChildren()); press("Profile")
		local Banner, Theme = loaded[client.Banner:GetFullName()], loaded[client.Theme:GetFullName()]
		local F = loaded[game:GetService("ReplicatedStorage").Shared.Formulas:GetFullName()]
		gui.Toast.Visible = false; Banner.zone(F.zone(8)); Banner.level(25, "Rare"); snapshot("banners")
		check(F.zone(3).Theme == "Frostfall Expanse" and F.zone(8).Theme == "Misty Frostfall Expanse" and F.zone(23).Theme == F.zone(3).Theme, "every zone has a theme name")
		local row = roblox.Instance.new("Frame"); row.Name = "Badges"; row.Size = roblox.UDim2.fromScale(1, 1); row.BackgroundColor3 = Theme.Night; row.Parent = gui
		for index, badge in C.LevelBadges do Theme.levelBadge(badge.Level + 3, roblox.UDim2.fromOffset(20 + index * 150, 100), 110).Parent = row; Theme.levelBadge(badge.Level + 3, roblox.UDim2.fromOffset(50 + index * 150, 300), 44).Parent = row end
		snapshot("badges"); row:ClearAllChildren()
		local Titles, Awards = loaded[client.Titles:GetFullName()], loaded[game:GetService("ReplicatedStorage").Shared.Achievements:GetFullName()]
		for _, achievement in Awards.List do local drawing, parts = Titles.draw(achievement.Title, achievement.Rarity); Titles.step(parts, 3); drawing:Destroy() end
		for index, id in { "rolls1", "upgraded1", "slots4", "zone100", "upgraded25", "accessoriesAll", "zone300", "bosses250", "zoneAll", "heroesAll" } do
			local award = Awards.get(id)
			local drawing, parts = Titles.draw(award.Title, award.Rarity); drawing.Position = roblox.UDim2.fromOffset(330 + (index - 1) % 2 * 600, 70 + (index - 1) // 2 * 135); drawing.Parent = row; Titles.step(parts, 0.65)
		end
		snapshot("titles"); row:Destroy(); press("Profile")
	end
	if name == "Outfit" then
		data.accessories = { owned = { Head_Frostveil = true, Hand_MilkTea = true }, worn = { Head = "Head_Frostveil" } }; data.dust = 900; act("devStat", { stat = "zone", step = 0 }); task.wait(0.1)
		press("AccessoriesHair"); snapshot("OutfitHair")
		press("AccessoriesFace"); check(gui.WindowHolder.Window.Content:FindFirstChild("Head_Frostveil", true) == nil, "accessories are sorted by where they go"); press("AccessoriesHead"); snapshot("Accessories"); check(button("Head_Frostveil", true) or gui.WindowHolder.Window.Content:FindFirstChild("Head_Frostveil", true), "the wardrobe lists accessories")
		local function pieces() local n = 0; for _, cell in gui.WindowHolder.Window.Content.List:GetChildren() do n += if cell:FindFirstChild("Get") then 1 else 0 end return n end
		local all = pieces(); press("OwnedOnly"); check(all > 1 and pieces() == 2 and gui.WindowHolder.Window.Content.List:FindFirstChild("Hand_MilkTea"), "the filter shows all the player owns: " .. pieces()); snapshot("OutfitOwned")
		press("AccessoriesHead"); check(pieces() == 1 and gui.WindowHolder.Window.Content.List:FindFirstChild("Head_Frostveil"), "a place narrows it down: " .. pieces())
		press("AccessoriesFace"); check(pieces() == 0 and gui.WindowHolder.Window.Content.List:FindFirstChild("Nothing"), "and says so when there is nothing"); snapshot("OutfitNone")
		press("AccessoriesHead"); press("OwnedOnly"); check(pieces() == all, "another press shows everything again")
		press("AccessoriesOutfit"); check(gui.WindowHolder.Window.Content.List.Outfit_LotusPaladin.Get.Label.Text == "Season pass", "season pieces say where they come from"); snapshot("OutfitBody")
		local viewer = gui.Viewer; check(not viewer.Visible, "the enlarged view is closed"); press("Enlarge"); check(viewer.Visible and viewer.Stage:FindFirstChild("Character"), "it opens"); snapshot("OutfitLarge")
		bag(viewer.Tools.Close).Activated:Fire(); task.wait(0.1); check(not viewer.Visible and #viewer.Stage:GetChildren() == 0, "and closes")
	end
	local inside = gui.WindowHolder.Window.Content
	if name == "Shop" then
		snapshot("ShopSets"); local card = inside.Shelves:FindFirstChild("SugarBunny"); check(card and card:FindFirstChild("Mannequin", true) and #inside.Shelves:GetChildren() == #C.Sets, "the shop opens on the sets")
		-- Spinning.
		do
			local input, types = game:GetService("UserInputService"), roblox.Enum.UserInputType
			local function camera() return inside.Fitting.Character:FindFirstChildWhichIsA("Camera") end
			task.wait(0.2); frame(); frame()
			local view = camera(); local from = view.CFrame.Position
			bag(inside.Fitting.Character.Spin).InputBegan:Fire({ UserInputType = types.MouseButton1, SimPosition = Vector3.new(100, 100, 0) })
			input.InputChanged:Fire({ UserInputType = types.MouseMovement, SimPosition = Vector3.new(386, 100, 0) }); task.wait(0.05); frame()
			local to = view.CFrame.Position; check((from - to).Magnitude > 20 and math.abs(from.Y - to.Y) < 1e-3, "half a turn by dragging: " .. (from - to).Magnitude)
			input.InputEnded:Fire({ UserInputType = types.MouseButton1, SimPosition = Vector3.new(386, 100, 0) }); task.wait(0.05)
			input.InputChanged:Fire({ UserInputType = types.MouseMovement, SimPosition = Vector3.new(100, 100, 0) }); task.wait(0.05); frame()
			check((view.CFrame.Position - to).Magnitude < 1e-3, "it stays there once let go"); for _ = 1, 40 do frame() end; check((view.CFrame.Position - to).Magnitude < 1e-3, "and never turns by itself")
			check(inside.Fitting.Character.Spin:FindFirstChild("Arrows"), "round arrows show that it turns"); loaded[game:GetService("StarterPlayer").StarterPlayerScripts.Client.Spin:GetFullName()].turn(1); for _ = 1, 20 do task.wait(0.05); frame() end
			check(math.abs((view.CFrame.Position - to).Magnitude - 2 * 13.4 * math.sin(math.rad(22.5))) < 0.4, "a press on an arrow turns it by 45 degrees: " .. (view.CFrame.Position - to).Magnitude)
			bag(inside.Shelves.SnowOni.TryOn).Activated:Fire(); task.wait(0.1); press("Enlarge"); local viewer = gui.Viewer; snapshot("ShopLarge")
			check(viewer.Visible and viewer.Top.Title.Text == "Snow Oni" and viewer.Bottom.Offer:FindFirstChild("Get", true), "the enlarged view sells what it shows")
			frame(); local large = viewer.Stage.Character:FindFirstChildWhichIsA("Camera");
			local far = large.CFrame.Position; for _ = 1, 3 do bag(viewer.Tools.Nearer).Activated:Fire() end; task.wait(0.05); frame()
			check((large.CFrame.Position - far).Magnitude > 5, "zooming in moves closer"); snapshot("ShopZoom"); bag(viewer.Tools.Close).Activated:Fire(); task.wait(0.1); press("ResetTry")
		end
		data.dust = 9000; data.accessories = { owned = { Hair_CottonBob = true }, worn = {} }; act("devStat", { stat = "zone", step = 0 }); task.wait(0.1)
		bag(inside.Shelves.SugarBunny.TryOn).Activated:Fire(); task.wait(0.1); snapshot("ShopSetTry"); check(inside.Fitting.Trying.Text == "Sugar Bunny" and data.accessories.worn.Outfit == nil, "a whole set is tried on")
			press("RemoveAll"); check(inside.Fitting:FindFirstChild("ResetTry") == nil and inside.Fitting:FindFirstChild("RemoveAll") == nil, "everything comes off that was tried on")
		bag(inside.Shelves.SugarBunny:FindFirstChild("Get", true)).Activated:Fire(); task.wait(0.2); check(data.accessories.worn.Outfit == "Outfit_SugarPuff" and inside.Shelves.SugarBunny:FindFirstChild("Owned", true).Text == "7 / 7 pieces", "and bought"); press("RemoveAll"); task.wait(0.2); check(next(data.accessories.worn) == nil and inside.Fitting:FindFirstChild("RemoveAll") == nil and data.accessories.owned.Outfit_SugarPuff, "and everything that was worn")
		press("AccessoriesHair"); snapshot("ShopHair"); check(inside.Shelves:FindFirstChild("Hair_FrostWolf") and inside.Shelves.Hair_FrostWolf:FindFirstChild("Buy", true), "hairstyles are sold by themselves")
		press("AccessoriesOutfit"); snapshot("ShopBody")
		local id; for _, cell in inside.Shelves:GetChildren() do if cell:FindFirstChild("TryOn") then id = cell.Name break end end
		bag(inside.Shelves[id].TryOn).Activated:Fire(); task.wait(0.1); snapshot("ShopTrying"); check(inside.Fitting:FindFirstChild("ResetTry") and inside.Fitting:FindFirstChild("Get", true) and data.accessories.worn.Outfit ~= id, "a piece is tried on without buying it: " .. tostring(id))
		press("ResetTry"); check(inside.Fitting:FindFirstChild("ResetTry") == nil, "and taken off again")
		press("AccessoriesTrails"); snapshot("ShopTrails"); check(inside.Shelves:FindFirstChild("trail_ember"), "trails are cosmetics")
		press("AccessoriesOutfit"); check(inside.Shelves.Outfit_LotusPaladin:FindFirstChild("Get", true).Label.Text == "Season pass", "season pieces lead to the pass")
		data.season.points, data.season.free, data.season.pass, data.season.bought = 6400, 2, 0, false; act("devStat", { stat = "zone", step = 0 }); task.wait(0.1)
		press("ShopSeason"); snapshot("ShopSeason"); check(inside.Season.Tiers:FindFirstChild("Tier30") and inside.Season.Tier.Text == "Tier 6" and inside.Season.Points.Text == "400 / 1000 to tier 7" and inside.Season.Collect.Label.Text == "Collect 4 rewards" and inside.Season.BuyPass.Label.Text:find("1000"), "the season pass shows how far it is")
		bag(inside.Season.Tiers.Tier10.Pass).Activated:Fire(); task.wait(0.1); snapshot("ShopSeasonTry"); check(inside.Fitting.Trying.Text == "Crimson Count Coat" and inside.Season.Tiers.Tier10.Pass:FindFirstChild("Locked"), "a reward is tried on"); press("ResetTry")
		press("Collect"); check(data.season.free == 6 and data.accessories.owned.Head_StrawberryCap and inside.Season.Collect.Label.Text == "Nothing to collect yet", "the rewards are collected")
		press("devSeasonPass"); snapshot("ShopSeasonOwned"); check(data.season.bought and inside.Season.Collect.Label.Text == "Collect 6 rewards" and not inside.Season:FindFirstChild("BuyPass"), "with the pass the lower row opens")
		press("GetDust"); snapshot("ShopDust"); check(inside:FindFirstChild("Dust4") and inside:FindFirstChild("OnlyOutfits"), "dust packs are shown")
		press("ShopExtras"); snapshot("ShopExtras"); check(inside.Shelves:FindFirstChild("time_gold") and not inside.Shelves:FindFirstChild("pet_drake"), "hourglasses have a tab")
		press("ShopPets"); snapshot("ShopPets"); check(inside.Shelves:FindFirstChild("pet_drake") and inside.Shelves:FindFirstChild("vac_turbo") and not inside.Shelves:FindFirstChild("trail_ember"), "pets have a tab")
		press("My pets"); snapshot("Pets"); check(inside:FindFirstChild("Out") and inside:FindFirstChild("pet_drake", true), "the player's pets have a page"); press("Pets"); check(not gui.WindowHolder.Window.Visible, "the Pets button closes it"); press("Shop")
	elseif name == "Rewards" then
		check(inside:FindFirstChild("Day14") ~= nil, "fourteen days are shown"); bag(button("Day14")).Activated:Fire(); task.wait(0.1); snapshot("RewardChoice"); check(inside:FindFirstChild("Choice_x4") ~= nil, "the last day shows its heroes"); press("Back")
		local had = data.golden
		press("Claim"); task.wait(0.2); check(data.login.claimed == 1 and data.golden == had + 5, "the first day is claimed"); check(button("Claim").Label.Text:find("Next gift in") ~= nil, "and the next one shows when it comes"); snapshot("Rewards2")
		data.zone, data.best = 3, 3; data.picked = "x1"; act("devStat", { stat = "zone", step = 0 }); press("Gacha"); press("Tab_selector"); task.wait(0.1); snapshot("GoldenSelector")
		check(button("GoldenRoll", true) ~= nil and button("GoldenRoll10", true) ~= nil and button("ROLL ONCE", true) == nil, "golden tickets roll for a hero that cash cannot reach yet"); press("Rewards")
	elseif name == "Rebirth" then
		check(inside.List.Prize.Gain.Text:find("🌀 +", 1, true) ~= nil, "the coins to gain are the big number")
		local zone, best = data.zone, data.best
		data.zone, data.best = 60, 60; act("devStat", { stat = "zone", step = 0 }); task.wait(0.1); snapshot("RebirthReady")
		data.zone, data.best = zone, best; act("devStat", { stat = "zone", step = 0 }); task.wait(0.1)
	elseif name == "Zones" then
		local zone, best = data.zone, data.best
		data.zone, data.best = 700, 700; act("devStat", { stat = "zone", step = 0 }); task.wait(0.1)
		check(button("Zones651", true) and button("Zones1", true) and inside.List:FindFirstChild("Zones601"), "older zones are folded into blocks"); snapshot("ZonesFolded"); do local fits = loaded[game:GetService("ReplicatedStorage").Shared.Formulas:GetFullName()].recommendedZone(data); press("Recommended"); task.wait(0.3); check(fits < 700 and player:GetAttribute("Zone") == fits, "one press goes to the recommended zone, " .. fits) end; if not gui.WindowHolder.Window.Visible then press("Zones") end
		press("Zones101"); inside.List.CanvasPosition = roblox.Vector2.new(0, 2250); snapshot("ZonesOpen")
		local rows = 0
		for _, item in inside.List:GetChildren() do rows += if item:IsA("Frame") then 1 else 0 end
		check(rows >= 80, "a block unfolds into its zones: " .. rows .. " rows")
		press("Zones101")
		inside.List.GoTo.ZoneNumber.Text = "312"; press("Go"); task.wait(0.2)
		check(player:GetAttribute("Zone") == 312, "a typed number leads to that zone, not " .. tostring(player:GetAttribute("Zone")))
		inside.List.GoTo.ZoneNumber.Text = "701"; press("Go"); check(player:GetAttribute("Zone") == 312, "but only to an opened one")
		act("travel", 1); data.zone, data.best = zone, best; act("devStat", { stat = "zone", step = 0 }); task.wait(1.1)
	end
	if name == "Forge" then
		local bag2, worn2 = data.gear, {}
		for id, owned in data.companions do worn2[id] = owned.gear; owned.gear = {} end
		data.gear = {}
		for index, gear in C.Gear do if index % 3 ~= 0 then data.gear[gear.Id] = 1 + index % 7 end end
		task.wait(1.1); act("devStat", { stat = "zone", step = 0 }); task.wait(0.1)
		local function cells() local count = 0; for _, item in gui.WindowHolder.Window.Content.Grid:GetChildren() do count += if item:IsA("TextButton") then 1 else 0 end return count end
		local content = function() return gui.WindowHolder.Window.Content end
		local before = cells(); check(before > 50, "the forge shows everything on a grid, " .. before); snapshot("Spares")
		bag(button("Item_Dagger_Rare", true)).MouseEnter:Fire(); check(content().About:GetAttribute("Item") == "Dagger_Rare" and content().About.Gives.Text:find("crit chance") ~= nil, "pointing at a piece tells all about it"); snapshot("SparesHover")
		bag(content().Grid).MouseLeave:Fire(); check(content().About:GetAttribute("Item") ~= "Dagger_Rare", "until the mouse leaves")
		bag(button("Item_Dagger_Rare", true)).Activated:Fire(); check(content().About:GetAttribute("Item") == "Dagger_Rare", "a press keeps it"); bag(content().Grid).MouseLeave:Fire(); check(content().About:GetAttribute("Item") == "Dagger_Rare", "also after the mouse left")
		press("Filter"); snapshot("SparesFilter"); press("FilterCrit"); check(content():FindFirstChild("FilterMenu") ~= nil and cells() < before, "a switch hides one stat and the menu stays open")
		press("Every2"); check(cells() >= before - 1, "all on brings them back, " .. cells() .. " of " .. before); press("Every2"); press("FilterCritDamage")
		for _, item in content().Grid:GetChildren() do check(not item:IsA("TextButton") or F.getItem(item.Name:sub(6)).Stat == "CritDamage", "only that stat is left") end
		press("FilterAway"); check(content():FindFirstChild("FilterMenu") == nil, "a press beside it folds it up")
		task.wait(1.1); local kept = data.gear.Weapon_Common; press("RecycleAll"); press("RecycleAll"); task.wait(0.1); check(data.gear.Weapon_Common == kept and data.gear.Axe_Common == 0, "recycle all only takes what the filter shows")
		press("Filter"); press("Every2"); press("FilterAway")
		press("Extra copies"); snapshot("ExtraCopies"); press("Dust shop"); snapshot("DustShop"); press("Spare gear")
		-- Moving a piece between heroes asks first.
		data.gear = { Axe_Epic = 1 }; data.companions.c1.gear = { Weapon = "Axe_Epic" }; task.wait(1.1); act("devStat", { stat = "zone", step = 0 }); task.wait(0.1)
		local other; for _, id in data.equipped do if id ~= "c1" and data.companions[id] then other = id end end
		press("Card" .. table.find(data.equipped, other))
		press("FilterAll"); press("Axe_Epic"); check(gui.WindowHolder.Window.Confirm.Visible and data.companions[other].gear.Weapon == nil, "it asks first"); snapshot("MoveGear")
		press("No"); check(not gui.WindowHolder.Window.Confirm.Visible and data.companions.c1.gear.Weapon == "Axe_Epic", "cancel leaves it"); press("Axe_Epic"); press("Yes"); task.wait(0.1)
		check(data.companions[other].gear.Weapon == "Axe_Epic" and data.companions.c1.gear.Weapon == nil, "yes moves it"); frame(); snapshot("Moved"); press("✕")
		data.gear = bag2; for id, owned in data.companions do owned.gear = worn2[id] end
		task.wait(1.1); act("devStat", { stat = "zone", step = 0 }); task.wait(0.1); press("Forge")
	end
	if name == "Companions" then
		-- Rows by LayoutOrder: the team in slot order must come first.
		local rows = {}
		for _, r in gui.WindowHolder.Window.Content.List:GetChildren() do if r:IsA("Frame") then table.insert(rows, r) end end
		table.sort(rows, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
		for index, id in data.equipped do
			local found = false
			for _, label in rows[index]:GetChildren() do
				if label:IsA("TextLabel") and label.Text == F.getCompanion(id).Name then found = true end
			end
			check(found, "team member " .. index .. " is listed in place " .. index)
		end
		-- News from the server leaves the list where it was scrolled.
		local place = roblox.Vector2.new(0, 130)
		inside.List.CanvasPosition = place; act("devStat", { stat = "level", step = 1 }); task.wait(0.9)
		check(inside.List.CanvasPosition == place, "a level up keeps the list where it was, not at " .. tostring(inside.List.CanvasPosition))
		-- The wheel moves the list even when Roblox itself does not, and a redraw in between does not lose it.
		local function wheel(turns, x) game:GetService("UserInputService").InputChanged:Fire({ UserInputType = roblox.Enum.UserInputType.MouseWheel, SimPosition = roblox.Vector3.new(x or 500, 300, turns) }) end
		wheel(-1); wheel(-1); task.wait(0.15); check(inside.List.CanvasPosition.Y == 310, "two notches move the list, now at " .. inside.List.CanvasPosition.Y)
		wheel(-1); press("SortRarity"); task.wait(0.15); check(inside.List.CanvasPosition.Y == 90, "the wheel reaches a list that was just redrawn, now at " .. inside.List.CanvasPosition.Y)
		wheel(1); wheel(1); task.wait(0.15); check(inside.List.CanvasPosition.Y == 0, "the wheel stops at the top")
		wheel(-1, 5); task.wait(0.15); check(inside.List.CanvasPosition.Y == 0, "beside the list the wheel does nothing")
		check(inside.List.CanvasSize.Y.Offset == 900, "the list is as long as its rows, " .. inside.List.CanvasSize.Y.Offset)
		press("SortDPS"); inside.List.CanvasPosition = place
		local id = data.equipped[1]
		press("Info_" .. id); snapshot("hero-info"); check(inside:FindFirstChild("Stage") and inside.List:FindFirstChild("Ability1"), "a hero's picture opens their info")
		act("devStat", { stat = "level", step = 1 }); task.wait(0.1); check(inside:FindFirstChild("Stage") ~= nil, "a level up leaves the info open")
		press("NextHero"); check(inside:FindFirstChild("Stage") ~= nil, "the next hero is one press away")
		press("Back"); task.wait(0.1); check(inside:FindFirstChild("Header") and inside.List.CanvasPosition == place, "back leads to the same place in the list")
		-- Drawn on a sheet of its own, so the menu below keeps what it updates.
		local sheet = inside:Clone(); sheet:ClearAllChildren(); sheet.Parent = inside.Parent; inside.Visible = false
		for name, module in loaded do if name:match("GachaScreen$") then
			for hero, words in { x1 = "Awakened form of Kohaku", r6 = false } do
				for _, item in sheet:GetChildren() do item:Destroy() end
				module.drawInfo(sheet, data, hero, { hero }, print, print, print); snapshot("hero-info-" .. hero)
				local found = false
				local row = sheet.List:FindFirstChild("Awakening")
				check((row ~= nil) == (words ~= false), hero .. " says who it was only if it awakened")
				if not row then continue end
				for _, label in row:GetDescendants() do found = found or (label:IsA("TextLabel") and label.Text == words) end
				check(found, hero .. " shows who it is connected to")
			end
		end end
		-- A description that is cut off can be read whole.
		for name, module in loaded do if name:match("GachaScreen$") then
			for _, item in sheet:GetChildren() do item:Destroy() end
			module.drawInfo(sheet, data, "x4", { "x4" }, print, print, print)
			local cut = sheet.List.Ability3:FindFirstChild("Whole")
			check(cut ~= nil, "Orrin's ultimate is too long for its row")
			if cut then
				bag(cut).MouseEnter:Fire(); local note = gui:FindFirstChild("KeywordNote")
				check(note and note.Meaning.Text:find("combat speed") ~= nil, "its note tells all of it"); snapshot("whole-note")
				bag(cut).MouseLeave:Fire(); check(gui:FindFirstChild("KeywordNote") == nil, "and closes again")
			end
		end end
		-- Keywords explain themselves.
		for name, module in loaded do if name:match("GachaScreen$") then
			for hero, word in { e3 = "Ignite", l7 = "BloodLoss", x4 = "Stasis", u1 = "Brittle", l9 = "SandSoldier", x3 = "BloodRage", e6 = "Soul", l2 = "Rhythm", l8 = "Threaded", l4 = "Constellation", l1 = "Order", e1 = "Culled", e2 = "Spreads", x5 = "Frostbloom", x6 = "Wyrmheart" } do
				for _, item in sheet:GetChildren() do item:Destroy() end
				module.drawInfo(sheet, data, hero, { hero }, print, print, print); snapshot("keyword-" .. hero)
				local link = sheet:FindFirstChild("Keyword" .. word, true)
				check(link ~= nil, hero .. " has the keyword " .. word)
				if link then
					bag(link).MouseEnter:Fire(); local note = gui:FindFirstChild("KeywordNote")
					check(note and #note.Meaning.Text > 8, word .. " is explained"); if hero == "e3" then snapshot("keyword-note") end
					bag(link).MouseLeave:Fire(); check(gui:FindFirstChild("KeywordNote") == nil, "and the note goes away again")
				end
			end
			for _, item in sheet:GetChildren() do item:Destroy() end
		end end
		sheet:Destroy(); inside.Visible = true
		press("Companions"); if not gui.WindowHolder.Window.Visible then press("Companions") end
		press("Card1"); press("Info_" .. id); check(inside:FindFirstChild("Stage") ~= nil, "the gear window has it too"); snapshot("hero-info-gear")
		press("Back"); check(inside:FindFirstChild("Bag") ~= nil and button("Remove all gear", true) ~= nil, "back leads to the gear"); press("Companions"); task.wait(1.1)
	end
	pressAll(name)
	loaded[game:GetService("StarterPlayer").StarterPlayerScripts.Client.Reveal:GetFullName()].close()
	if gui.WindowHolder.Window.Visible then press("✕") end
end
-- The roll animation, sampled at a few moments.
local Reveal = loaded[game:GetService("StarterPlayer").StarterPlayerScripts.Client.Reveal:GetFullName()]
local ten = {}
for _, id in { "c1", "e1", "u1", "c2", "u3", "c3", "r1", "l1", "c4", "u2" } do table.insert(ten, { id = id, new = id == "l1", star = if id == "r1" then 2 else nil }) end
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
do -- In the order they were rolled.
	local names, before = {}, {}
	for _, item in gui.Reveal.Stage:GetChildren() do if item.Name == "Card" then table.insert(names, item) end end
	table.sort(names, function(a, b) return a.Position.Y.Offset * 10000 + a.Position.X.Offset < b.Position.Y.Offset * 10000 + b.Position.X.Offset end)
	for index, result in ten do
		local right = false
		for _, label in names[index].Words:GetChildren() do right = right or label.Text == F.getCompanion(result.id).Name end
		check(right, "card " .. index .. " is the one rolled at that place")
	end
	check(gui.Reveal.Stage:FindFirstChild("Essence") ~= nil, "the essence gained is shown")
end
press("Done")
check(gui:FindFirstChild("Reveal") == nil, "reveal closes")
do -- Flip all, then Skip: straight to the table, whatever was being shown.
	Reveal.play(ten, function() end); task.wait(1.3)
	press("Flip all"); task.wait(0.3); press("Skip  »"); task.wait(0.4)
	local cards = 0
	for _, item in gui.Reveal.Stage:GetChildren() do cards += if item.Name == "Card" then 1 else 0 end
	check(cards == 10 and button("Roll again", true) ~= nil and gui.Reveal.Stage:FindFirstChild("Spotlight") == nil, "skipping lays out all the cards at once, not " .. cards)
	Reveal.close()
	Reveal.play({ { id = "Weapon_Rare" }, { id = "Ring_Epic" } }, nil, "9 combined, 2 went up a rarity"); task.wait(0.3)
	check(button("Done", true) ~= nil and gui.Reveal.Stage:FindFirstChild("Pack") == nil, "combining shows its results without a pack"); snapshot("reveal-combined")
	Reveal.close()
end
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
