-- Builds the outfit pieces that players wear. The server puts them on characters, and the menus show them.
-- Each piece is measured from a spot on the body: the middle of the head, the top of the chest or the middle of the back (see
-- PLACES). Everything faces -Z, for a body part of ordinary size. What they look like is in AccessoryLooks.
-- Hairstyles and the pieces of outfit sets are meshes instead (see OutfitLibrary).
local AccessoryLooks = require(script.Parent.AccessoryLooks)
local OutfitLibrary = require(script.Parent.OutfitLibrary)
local looks = AccessoryLooks.Looks

local OutfitModels = {}

-- The place of a piece on a body this much bigger. The scale is a number, or a Vector3 for each direction.
local function scaled(at, scale)
	return CFrame.new(Vector3.new(at.X, at.Y, at.Z) * scale) * at.Rotation
end

-- How much a turned piece grows along its own sides on such a body.
local function grown(at, scale)
	if type(scale) == "number" then
		return scale
	end
	local function along(side)
		return (at:VectorToWorldSpace(side) * scale).Magnitude
	end
	return Vector3.new(along(Vector3.new(1, 0, 0)), along(Vector3.new(0, 1, 0)), along(Vector3.new(0, 0, 1)))
end

local function shape(piece, scale)
	local kind = piece.shape or (if piece.look == "wedge" then "Wedge" else nil)
	local part = Instance.new(if kind == "Wedge" then "WedgePart" else "Part")
	part.Name = "Piece"
	if kind == "Ball" or kind == "Cylinder" then
		part.Shape = Enum.PartType[kind]
	end
	part.Size = (piece.size or Vector3.new(piece[1], piece[2], piece[3])) * scale
	part.Color = piece.color or piece[7]
	part.Material = if piece.glow or piece.look == "neon" then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.Transparency = piece.glass or 0
	part.Reflectance = piece.shine or 0
	for _, side in { "Top", "Bottom", "Left", "Right", "Front", "Back" } do
		part[side .. "Surface"] = Enum.SurfaceType.Smooth
	end
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = false
	return part
end

OutfitModels.shape = shape

-- The body parts that meshes are made for: how big each usually is, and where, from the top of the chest. Left and right share
-- a mesh. The older kind of character has fewer parts, so Old is the one that takes its place there: its name, its usual size,
-- the middle of the mesh on it, and how the mesh is stretched to fit there.
local OLD_ARM, OLD_LEG = Vector3.new(1.08, 0.92, 1.08), Vector3.new(1.16, 0.87, 1.16)
local BODY = {
	UpperTorso = { Size = Vector3.new(2, 1.6, 1), At = Vector3.new(0, -0.8, 0), Old = { "Torso", Vector3.new(2, 2, 1), Vector3.new(0, 0.2, 0), Vector3.one } },
	LowerTorso = { Size = Vector3.new(2, 0.4, 1), At = Vector3.new(0, -1.8, 0), Old = { "Torso", Vector3.new(2, 2, 1), Vector3.new(0, -0.8, 0), Vector3.one } },
	UpperArm = { Size = Vector3.new(1, 1.17, 1), At = Vector3.new(1.5, -0.63, 0), Old = { " Arm", Vector3.new(1, 2, 1), Vector3.new(0, 0.46, 0), OLD_ARM } },
	LowerArm = { Size = Vector3.new(1, 1.05, 1), At = Vector3.new(1.5, -1.22, 0), Old = { " Arm", Vector3.new(1, 2, 1), Vector3.new(0, -0.32, 0), OLD_ARM } },
	Hand = { Size = Vector3.new(1, 0.3, 1), At = Vector3.new(1.5, -1.85, 0), Old = { " Arm", Vector3.new(1, 2, 1), Vector3.new(0, -0.86, 0), OLD_ARM } },
	UpperLeg = { Size = Vector3.new(1, 1.2, 1), At = Vector3.new(0.5, -2.42, 0), Old = { " Leg", Vector3.new(1, 2, 1), Vector3.new(0, 0.48, 0), OLD_LEG } },
	LowerLeg = { Size = Vector3.new(1, 1.2, 1), At = Vector3.new(0.5, -3.2, 0), Old = { " Leg", Vector3.new(1, 2, 1), Vector3.new(0, -0.26, 0), OLD_LEG } },
	Foot = { Size = Vector3.new(1, 0.3, 1), At = Vector3.new(0.5, -3.85, 0), Old = { " Leg", Vector3.new(1, 2, 1), Vector3.new(0, -0.87, 0), OLD_LEG } },
}

-- On which sides a mesh goes: 1 is right, -1 is left. In the middle of the body there is only one.
local function sidesOf(entry)
	if entry.Side then
		return { if entry.Side == "Right" then 1 else -1 }
	end
	return if entry.Part and BODY[entry.Part].At.X ~= 0 then { 1, -1 } else { 1 }
end

-- The meshes of a piece at their places on a body this much bigger. Pieces that are not in the place yet have none. loose leaves out
-- those that belong to a body part.
local function meshes(id, scale, loose)
	local result = {}
	for _, entry in if OutfitLibrary.ready(id) then OutfitLibrary.meshes(id) or {} else {} do
		local spot = if entry.Part then BODY[entry.Part].At else Vector3.zero
		for _, side in if loose and entry.Part then {} else sidesOf(entry) do
			local part, turn = OutfitLibrary.copy(entry, Vector3.one * scale)
			table.insert(result, { part = part, frame = CFrame.new((spot * Vector3.new(side, 1, 1) + entry.Middle) * scale) * turn, top = entry.Top })
		end
	end
	return result
end

-- The middle of a piece that is made of meshes, and how much room it takes. Nil for any other.
function OutfitModels.box(id)
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, entry in OutfitLibrary.meshes(id) or {} do
		local spot = if entry.Part then BODY[entry.Part].At else Vector3.zero
		for _, side in sidesOf(entry) do
			local middle = spot * Vector3.new(side, 1, 1) + entry.Middle
			low, high = low:Min(middle - entry.Size / 2), high:Max(middle + entry.Size / 2)
		end
	end
	if low.X < high.X then
		return (low + high) / 2, high - low
	end
	return nil
end

-- The parts of an outfit piece at their places, as a list of { part, frame, wing }. They are not anchored and touch
-- nothing. A suit is made to fit a body of ordinary size here, measured from the top of the chest. loose leaves out the meshes that
-- belong to a body part.
function OutfitModels.build(id, scale, loose)
	local result = meshes(id, scale, loose)
	for _, entry in AccessoryLooks.Outfits[id] or {} do
		if entry[2] then
			for _, piece in entry[4](entry[2]) do
				table.insert(result, { part = shape(piece, scale), frame = CFrame.new(entry[3] * scale) * scaled(piece.at, scale) })
			end
		end
	end
	for _, piece in looks[id] or {} do
		local frame
		if piece.at then
			frame = scaled(piece.at, scale)
		else
			frame = CFrame.new(Vector3.new(piece[4], piece[5], piece[6]) * scale)
			if piece.turn then
				frame *= CFrame.Angles(math.rad(piece.turn[1]), math.rad(piece.turn[2]), math.rad(piece.turn[3]))
			end
		end
		table.insert(result, { part = shape(piece, grown(frame, scale)), frame = frame, wing = piece.wing })
	end
	return result
end

-- Every avatar has marks on its body for the things it wears, put there by whoever made it. They say more than the size of a part,
-- which counts horns, ears and shoulder pads too. Plain bodies in the menus have none.
local function mark(body, name, otherwise)
	local found = body:FindFirstChild(name)
	return if found then found.CFrame.Position else otherwise
end

-- How much bigger a head is than an ordinary one in each direction, and where its middle is.
local function headFit(head)
	local size = head.Size
	-- The older head is a wide block that only looks round, and a hidden one is tiny. Both count as ordinary.
	if (size.X > 1.5 and not head:IsA("MeshPart")) or size.Y < 0.4 then
		return Vector3.one, CFrame.new()
	end
	local middle = mark(head, "FaceCenterAttachment", Vector3.zero)
	local high = (mark(head, "HatAttachment", middle + Vector3.new(0, size.Y / 2, 0)).Y - middle.Y) / 0.6
	local deep = (middle.Z - mark(head, "FaceFrontAttachment", middle - Vector3.new(0, 0, size.Z / 2)).Z) / 0.6
	local usual = math.clamp((high + deep) / 2, 0.7, 1.7)
	-- A little out of shape is fine. More would squash what is worn.
	local function near(scale)
		return math.clamp(scale, usual * 0.85, usual * 1.2)
	end
	return Vector3.new(near(size.X / 1.2), near(high), near(deep)), CFrame.new(middle)
end

-- By how much a piece grows on a part that is usually this wide. low and high are the limits.
local function widthFit(usual, low, high)
	return function(body)
		return math.clamp(body.Size.X / usual, low, high)
	end
end

local function backOf(body)
	return mark(body, "BodyBackAttachment", Vector3.new(0, 0, body.Size.Z / 2))
end

-- Where the things float that are for the hand: from the middle of the body, and how big they are there.
local function floating(x, y, z, pitch, yaw, roll, size)
	return { at = CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yaw), 0) * CFrame.Angles(math.rad(pitch), 0, 0) * CFrame.Angles(0, 0, math.rad(roll)), size = size }
end
local FLOATS = {
	Hand_LotusStaff = floating(2.75, 0.5, 0.35, 0, 0, -3, 0.9),
	Hand_LaceParasol = floating(2.9, -0.7, 0.3, -9, 0, -11, 0.85),
	Hand_DrakeBlade = floating(2.6, 0.9, 0.35, -106, 90, 0, 0.9),
	Hand_NightOwlet = floating(2.4, 1.7, 0.1, 0, -12, 0, 1.15),
	Hand_MilkTea = floating(2.4, 0.5, -0.2, 0, -12, -6, 1.15),
	Hand_NeonPhone = floating(2.45, 0.5, -0.3, 0, -14, 0, 1.1),
	Hand_StreetBall = floating(2.6, 0.7, 0, 0, -20, 0, 1),
}

-- Where each slot goes: the body part in the newer and the older kind of character, how much the piece grows, and the spot on it.
local TORSO = { "UpperTorso", "Torso" }
local PLACES = {
	Head = { names = { "Head" }, fit = headFit },
	Hair = { names = { "Head" }, fit = headFit },
	Face = { names = { "Head" }, fit = headFit },
	Neck = { names = TORSO, fit = widthFit(2, 0.6, 1.6), spot = function(body)
		return CFrame.new(mark(body, "NeckRigAttachment", Vector3.new(0, body.Size.Y / 2, 0)))
	end },
	Back = { names = TORSO, fit = widthFit(2, 0.8, 1.4), spot = function(body)
		return CFrame.new(backOf(body))
	end },
	-- Across the back, with the grip over the right shoulder, and behind any wings.
	Weapon = { names = TORSO, fit = widthFit(2, 0.8, 1.4), spot = function(body, worn)
		return CFrame.new(backOf(body) + Vector3.new(0, 0, if worn.Back then 0.75 else 0.32)) * CFrame.Angles(0, 0, math.rad(-42))
	end },
	-- Things for the hand float beside the player instead. In the hand they would cut through the arms and shoulders of a runner.
	Hand = { names = { "HumanoidRootPart" }, fit = function(body, id)
		return widthFit(2, 0.8, 1.3)(body) * (FLOATS[id] and FLOATS[id].size or 1)
	end, spot = function(body, worn)
		local float = FLOATS[worn.Hand] or { at = CFrame.new(2.4, 0.3, -0.2) }
		return CFrame.new(Vector3.new(float.at.X, float.at.Y, float.at.Z) * widthFit(2, 0.8, 1.3)(body)) * float.at.Rotation
	end },
	-- What hangs from the hip, below the reach of the arm.
	Hip = { names = { "LowerTorso", "Torso" }, fit = widthFit(2, 0.7, 1.3), spot = function(body)
		return CFrame.new(-body.Size.X / 2 - 0.2, (if body.Name == "Torso" then -1 else -0.2) * body.Size.Y / 2 - 0.35, 0) * CFrame.Angles(0, math.rad(90), 0)
	end },
}
local HIP = { Hand_SugarSatchel = true }

-- Clothes are sewn for one body, so whoever wears some gets that body: the plain one from Roblox at its ordinary size. The face, the
-- skin colour, the hair and the avatar's own accessories stay. Everyone keeps their own body while they wear none.
function OutfitModels.needsBody(worn)
	return worn.Outfit ~= nil or worn.Legs ~= nil or worn.Feet ~= nil
end

-- The description of an avatar with that body.
function OutfitModels.withBody(description)
	local copy = description:Clone()
	for _, name in { "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" } do
		copy[name] = 0
	end
	for _, name in { "HeightScale", "WidthScale", "DepthScale", "HeadScale" } do
		copy[name] = 1
	end
	copy.BodyTypeScale, copy.ProportionScale = 0, 0
	return copy
end

-- The avatar's own things that would poke through, by what is worn instead.
local HIDES = { Head = { "Hat" }, Hair = { "Hair" }, Face = { "Face" }, Back = { "Back" }, Outfit = { "TShirt", "Shirt", "Pants", "Jacket", "Sweater", "Shorts", "LeftShoe", "RightShoe", "DressSkirt", "Front", "Waist" },
	Legs = { "Pants", "Shorts", "DressSkirt", "Waist" }, Feet = { "LeftShoe", "RightShoe" },
	-- Hoods bring their own hair.
	Head_NightBat = { "Hat", "Hair" }, Head_SignalHood = { "Hat", "Hair" }, Head_PixelPal = { "Hat", "Hair" }, Head_NightRabbit = { "Hat", "Hair" }, Head_TeddyHood = { "Hat", "Hair" } }
-- Those that only cover the upper body leave the rest alone.
local UPPER = { "TShirt", "Shirt", "Jacket", "Sweater", "Front" }
for _, id in { "Outfit_RibbonHoodie", "Outfit_NightBat", "Outfit_SignalRunner", "Outfit_Foxfire" } do
	HIDES[id] = UPPER
end

-- Makes a part unseen, or as it was before. The holder remembers how that was.
local function unseen(holder, part, hide)
	local own = holder:GetAttribute("OwnTransparency")
	if hide and not own then
		holder:SetAttribute("OwnTransparency", part.Transparency)
		part.Transparency = 1
	elseif own and not hide then
		part.Transparency = own
		holder:SetAttribute("OwnTransparency", nil)
	end
end

local function hideOwn(character, worn)
	local hidden = {}
	for slot, id in worn do
		for _, kind in HIDES[id] or (if slot == "Outfit" and OutfitLibrary.meshes(id) then UPPER else HIDES[slot]) or {} do
			hidden[kind] = true
		end
	end
	for _, item in character:GetChildren() do
		local handle = item:IsA("Accessory") and item:FindFirstChild("Handle")
		if handle then
			unseen(item, handle, hidden[item.AccessoryType.Name] == true)
		end
	end
end

local function attach(folder, body, part, offset)
	part.CFrame = body.CFrame * offset
	local weld = Instance.new("Weld")
	weld.Part0 = body
	weld.Part1 = part
	weld.C0 = offset
	weld.Parent = part
	part.Parent = folder
end

-- Puts on what is made of meshes and goes around the body. Body parts that are inside are not shown, so that they do not poke
-- through.
local function dressBody(character, folder, worn)
	local inside = {}
	for _, id in worn do
		for _, entry in if OutfitLibrary.ready(id) then OutfitLibrary.meshes(id) or {} else {} do
			local place = BODY[entry.Part]
			for _, number in if place then sidesOf(entry) else {} do
				local side = if place.At.X == 0 then "" elseif number == 1 then "Right" else "Left"
				local body, usual, at, fit = character:FindFirstChild(side .. entry.Part), place.Size, Vector3.zero, Vector3.one
				if body then
					inside[body] = inside[body] or entry.Covers == true
				else
					body, usual, at, fit = character:FindFirstChild(side .. place.Old[1]), place.Old[2], place.Old[3], place.Old[4]
				end
				if body then
					local stretch = body.Size / usual
					local part, turn = OutfitLibrary.copy(entry, stretch * fit)
					attach(folder, body, part, CFrame.new((at + entry.Middle * fit) * stretch) * turn)
				end
			end
		end
	end
	for _, body in character:GetChildren() do
		if body:IsA("BasePart") and body.Name ~= "HumanoidRootPart" then
			unseen(body, body, inside[body] == true)
		end
	end
end

-- What is worn on the head and leaves the hair free, like most of what comes in a set. Any other hat presses the top of a hairstyle flat,
-- and hoods cover all of it.
local OPEN = { Head_Kitty = true, Head_DaisyLop = true, Head_SugarImp = true, Head_SatinBow = true, Head_Foxfire = true, Head_TeaParty = true }
local FLAT, BRIM = Vector3.new(0.87, 0.6, 0.87), 0.245 -- how flat, and the height where the top of a hairstyle begins
local HOODS = { Head_NightBat = true, Head_SignalHood = true, Head_PixelPal = true, Head_NightRabbit = true, Head_TeddyHood = true }
local CAPS = { Head_PinkCatCap = true, Head_MoonBeret = true, Head_StrawberryCap = true, Head_KittyTrapper = true, Head_PatchBunny = true } -- the hats among the meshes
-- Everything for the head is made to fit without hair. Over a hairstyle it is this much bigger.
local OVER_HAIR = Vector3.new(1.18, 1.1, 1.18)

-- Whether hair shows on this character: one of ours, or the avatar's own.
local function hasHair(character, worn)
	if worn.Hair then
		return OutfitLibrary.meshes(worn.Hair) ~= nil and OutfitLibrary.ready(worn.Hair)
	end
	for _, item in character:GetChildren() do
		if item:IsA("Accessory") and item.AccessoryType == Enum.AccessoryType.Hair and not item:GetAttribute("OwnTransparency") then
			return true
		end
	end
	return false
end

local JOINTS = { [-1] = "LeftWing", [0] = "Floater", [1] = "RightWing" }

-- Puts these looks ({ [slot name] = accessory id }) on a character, in place of any it had.
function OutfitModels.dress(character, worn)
	local old = character:FindFirstChild("Outfit")
	if old then
		old:Destroy()
	end
	hideOwn(character, worn)
	local folder = Instance.new("Folder")
	folder.Name = "Outfit"
	dressBody(character, folder, worn)
	for slot, id in worn do
		for _, entry in AccessoryLooks.Outfits[id] or {} do
			local body = character:FindFirstChild(entry[1])
			for _, piece in if body then entry[4](body.Size) else {} do
				attach(folder, body, shape(piece, 1), piece.at)
			end
		end
		local place, body = PLACES[if HIP[id] then "Hip" else slot], nil
		for _, name in if place then place.names else {} do
			body = body or character:FindFirstChild(name)
		end
		if body then
			local scale, spot = place.fit(body, id)
			spot = spot or place.spot(body, worn)
			local joints = {}
			local hat = if slot == "Hair" then worn.Head else nil
			local covered = CAPS[hat] or hat ~= nil and not OPEN[hat] and not OutfitLibrary.meshes(hat)
			if slot == "Head" and not HOODS[id] and hasHair(character, worn) then
				scale *= OVER_HAIR
			elseif covered then
				scale *= Vector3.new(0.95, 1, 0.95) -- hair is pressed together a little below a hat
			end
			for _, piece in if HOODS[hat] then {} else OutfitModels.build(id, scale, true) do
				if covered and piece.top then
					local at, edge = Vector3.new(piece.frame.X, piece.frame.Y, piece.frame.Z), Vector3.new(0, BRIM * scale.Y, 0)
					piece.part.Size *= FLAT
					piece.frame = CFrame.new(edge + (at - edge) * FLAT) * piece.frame.Rotation
				end
				local hung = if slot == "Hand" and not HIP[id] then 0 else piece.wing
				if hung then
					-- Every feather hangs on one unseen block per wing, so that clients can beat it (see Wings). So does what floats.
					if not joints[hung] then
						local joint = shape({ size = Vector3.one * 0.2, color = Color3.new() }, 1)
						joint.Name = JOINTS[hung]
						joint.Transparency = 1
						attach(folder, body, joint, spot)
						joint:SetAttribute("Rest", spot) -- where the beat swings around
						joints[hung] = joint
					end
					attach(folder, joints[hung], piece.part, piece.frame)
				else
					attach(folder, body, piece.part, spot * piece.frame)
				end
			end
		end
	end
	folder.Parent = character
end

return OutfitModels
