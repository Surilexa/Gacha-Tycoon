-- Copies the stud models the game uses out of the packs in the assets folder, recoloured to suit each zone.
-- Run from the project folder:  lune run tests/pick-stud.luau [folder with the packs]
-- It writes assets/Creatures.rbxm (monsters and companions) and assets/Art.rbxm (scenery).
--   studdednature.rbxm: SYLINKTEN Stud Nature Starter Pack, free for commercial games
--   studMonsters.rbxm:  Stud Deco pet packs and Frost Medieval Town
-- Nothing with a script inside is copied: only parts, joints and poses.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local Vector3, CFrame, Color3, Instance, Enum = roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Instance, roblox.Enum

local packs = process.args[1] or "assets"
local monsters = roblox.deserializeModel(fs.readFile(packs .. "/studMonsters.rbxm"))[1]
local nature = roblox.deserializeModel(fs.readFile(packs .. "/studdednature.rbxm"))[1]

local function hex(text)
	return { tonumber(text:sub(1, 2), 16), tonumber(text:sub(3, 4), 16), tonumber(text:sub(5, 6), 16) }
end
local function brightness(color)
	return math.max(0.3 * color[1] + 0.59 * color[2] + 0.11 * color[3], 8)
end
-- palette maps the pack's colours to ours. Every part takes the closest entry and keeps its own shade.
local function recolor(part, palette)
	if not palette then
		return
	end
	local mine = { part.Color.R * 255, part.Color.G * 255, part.Color.B * 255 }
	local best, bestFrom, bestTo = 60 ^ 2, nil, nil
	for from, to in palette do
		local source = hex(from)
		local distance = (source[1] - mine[1]) ^ 2 + (source[2] - mine[2]) ^ 2 + (source[3] - mine[3]) ^ 2
		if distance < best then
			best, bestFrom, bestTo = distance, source, hex(to)
		end
	end
	if bestTo then
		local shade = math.clamp(brightness(mine) / brightness(bestFrom), 0.75, 1.25)
		part.Color = Color3.fromRGB(math.min(bestTo[1] * shade, 255) // 1, math.min(bestTo[2] * shade, 255) // 1, math.min(bestTo[3] * shade, 255) // 1)
	end
end

local function quiet(part)
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
end

-- The corners of the space a list of { part, frame } fills.
local function bounds(items)
	local low, high = Vector3.new(1e9, 1e9, 1e9), Vector3.new(-1e9, -1e9, -1e9)
	for _, item in items do
		local x, y, z, a, b, c, d, e, f, g, h, i = item[2]:GetComponents()
		local s = item[1].Size
		local reach = Vector3.new(
			math.abs(a) * s.X + math.abs(b) * s.Y + math.abs(c) * s.Z,
			math.abs(d) * s.X + math.abs(e) * s.Y + math.abs(f) * s.Z,
			math.abs(g) * s.X + math.abs(h) * s.Y + math.abs(i) * s.Z
		) / 2
		low, high = low:Min(Vector3.new(x, y, z) - reach), high:Max(Vector3.new(x, y, z) + reach)
	end
	return low, high
end

-- Creatures ----------------------------------------------------------------------------------------

-- Every creature is resized so that a cube of the same volume as the space it fills is this wide.
local SPAN = 4
local FRAMES = { Idle = 10, Walk = 12, Attack = 14 }

local function rounded(value)
	return math.round(value * 1000) / 1000
end
-- The turn as angles about X, then Y, then Z: what CFrame.Angles takes.
local function angles(frame)
	local _, _, _, m00, m01, m02, _, _, m12, _, _, m22 = frame:GetComponents()
	return math.atan2(-m12, m22), math.asin(math.clamp(m02, -1, 1)), math.atan2(-m01, m00)
end

-- Turns a KeyframeSequence into a few evenly spaced poses, leaving out joints that never move.
local function bake(sequence, frames, scale)
	local keys, length = {}, 0
	for _, keyframe in sequence:GetChildren() do
		if keyframe:IsA("Keyframe") then
			local poses = {}
			for _, pose in keyframe:GetDescendants() do
				if pose:IsA("Pose") then
					poses[pose.Name] = pose.CFrame
				end
			end
			table.insert(keys, { time = keyframe.Time, poses = poses })
			length = math.max(length, keyframe.Time)
		end
	end
	table.sort(keys, function(a, b)
		return a.time < b.time
	end)
	local tracks, names = {}, {}
	for _, key in keys do
		for name in key.poses do
			names[name] = true
		end
	end
	for name in names do
		local track, moves = {}, false
		for frame = 0, frames - 1 do
			local time = length * frame / frames
			local before, after
			for _, key in keys do
				if key.poses[name] then
					if key.time <= time then
						before = key
					elseif not after then
						after = key
					end
				end
			end
			before = before or after
			after = after or before
			local gap = after.time - before.time
			local pose = before.poses[name]:Lerp(after.poses[name], if gap > 0 then math.clamp((time - before.time) / gap, 0, 1) else 0)
			local rx, ry, rz = angles(pose)
			for _, value in { rx, ry, rz, pose.X * scale, pose.Y * scale, pose.Z * scale } do
				value = rounded(value)
				moves = moves or math.abs(value) > 0.002
				table.insert(track, value)
			end
		end
		if moves then
			tracks[name:gsub("^J_", "")] = track
		end
	end
	return serde.encode("json", { length = rounded(length), frames = frames, joints = tracks })
end

-- options: Drop lists parts to leave out, Eyes and Brow colour a fiercer face, Size makes winged creatures bigger
-- (their wings fill most of the space), and Extra puts more blocks on.
local function creature(folder, title, source, palette, options)
	options = options or {}
	local original = monsters:FindFirstChild(source, true)
	assert(original, "no creature called " .. source)
	local items = {}
	local root = original:FindFirstChild("RootPart")
	local toRoot = root.CFrame:Inverse()
	local motors, holders = {}, {}
	for _, item in original:GetDescendants() do
		if item:IsA("Motor6D") then
			motors[item.Part1] = item
		elseif item:IsA("JointInstance") or item:IsA("WeldConstraint") then
			holders[item.Part1] = item.Part0
		end
	end
	for _, part in original:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 and not (options.Drop and table.find(options.Drop, part.Name)) then
			table.insert(items, { part, toRoot * part.CFrame, holders[part] })
		end
	end
	local low, high = bounds(items)
	local size = high - low
	local scale = SPAN * (options.Size or 1) / (size.X * size.Y * size.Z) ^ (1 / 3)
	local middle = Vector3.new((low.X + high.X) / 2, low.Y, (low.Z + high.Z) / 2)

	local model = Instance.new("Model")
	model.Name = title
	local base = Instance.new("Part")
	base.Name = "Root"
	base.Size = Vector3.new(0.2, 0.2, 0.2)
	base.Transparency = 1
	base.Anchored = true
	quiet(base)
	base.CFrame = CFrame.new()
	base.Parent = model
	model.PrimaryPart = base

	-- The root sits on the ground, under the middle of the creature.
	local function moved(frame)
		return CFrame.new((frame.Position - middle) * scale) * (frame - frame.Position)
	end
	local copies, frames = { [root] = base }, { [root] = CFrame.new() }
	for joint in motors do
		local copy = Instance.new("Part")
		copy.Name = joint.Name:gsub("^J_", "")
		copy.Size = Vector3.new(0.2, 0.2, 0.2)
		copy.Transparency = 1
		copy.Massless = true
		quiet(copy)
		copies[joint], frames[joint] = copy, moved(toRoot * joint.CFrame)
		copy.CFrame = frames[joint]
		copy.Parent = model
	end
	for joint, motor in motors do
		local copy = Instance.new("Motor6D")
		copy.Name = copies[joint].Name
		copy.Part0, copy.Part1 = copies[motor.Part0], copies[joint]
		copy.C0 = frames[motor.Part0]:Inverse() * frames[joint]
		copy.Parent = copies[joint]
	end

	local count = 0
	local function attach(part, joint, frame)
		quiet(part)
		part.Anchored = false
		part.Massless = true
		part.CFrame = frame
		part.Parent = model
		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1 = copies[joint], part
		weld.C0 = frames[joint]:Inverse() * frame
		weld.Parent = part
		count += 1
	end
	for _, item in items do
		local part, holder = item[1], item[3]
		assert(copies[holder], source .. ": " .. part.Name .. " is not held by a joint")
		local copy = Instance.new(part.ClassName)
		copy.Name = part.Name
		if part:IsA("Part") then
			copy.Shape = part.Shape
		end
		copy.Size = part.Size * scale
		copy.Color = part.Color
		copy.Material = part.Material
		copy.Transparency = part.Transparency
		for _, side in { "Top", "Bottom", "Left", "Right", "Front", "Back" } do
			copy[side .. "Surface"] = part[side .. "Surface"]
		end
		recolor(copy, palette)
		attach(copy, holder, moved(item[2]))
		-- The packs give everything big friendly eyes. Glowing pupils under a slanted brow look wilder.
		if options.Eyes and part.Name:find("Eye") then
			if part.Name:find("Shine") then
				local glow = hex(options.Eyes)
				copy.Color = Color3.fromRGB(glow[1], glow[2], glow[3])
				copy.Material = Enum.Material.Neon
				copy.Size *= Vector3.new(1.5, 1.2, 1)
			elseif (part.Name == "Eye" or part.Name == "BackEye") and math.min(part.Size.X, part.Size.Y) > part.Size.Z then
				local brow = Instance.new("Part")
				brow.Name = "Brow"
				brow.Size = Vector3.new(copy.Size.X * 1.5, copy.Size.Y * 0.45, copy.Size.Z * 2.4)
				local tint = hex(options.Brow)
				brow.Color = Color3.fromRGB(tint[1], tint[2], tint[3])
				brow.Material = Enum.Material.Plastic
				local side = if (moved(item[2]).Position - frames[holder].Position).X > 0 then 1 else -1
				attach(brow, holder, moved(item[2]) * CFrame.new(0, copy.Size.Y * 0.42, 0) * CFrame.Angles(0, 0, side * math.rad(20)))
			end
		end
	end
	if options.Extra then
		options.Extra(function(joint, name, partSize, frame, color, class)
			for original, copy in copies do
				if copy.Name == joint then
					local part = Instance.new(class or "Part")
					part.Name = name
					part.Size = partSize
					local tint = hex(color)
					part.Color = Color3.fromRGB(tint[1], tint[2], tint[3])
					attach(part, original, frames[original] * frame)
					return
				end
			end
			error(title .. " has no joint called " .. joint)
		end)
	end

	for name, frameCount in FRAMES do
		local sequence = original:FindFirstChild("AnimSaves"):FindFirstChild(name)
		assert(sequence, source .. " has no " .. name)
		model:SetAttribute(name, bake(sequence, frameCount, scale))
	end
	model:SetAttribute("Top", rounded(size.Y * scale))
	model.Parent = folder
	print(string.format("%-18s %4d blocks  %.1f wide %.1f tall %.1f long", title, count, size.X * scale, size.Y * scale, size.Z * scale))
end

local creatures = Instance.new("Folder")
creatures.Name = "Creatures"

-- Zone 1: old forest.
creature(creatures, "Kobold", "Lava Allosaur Chick", { ["433d3c"] = "7d8a45", ["3b3635"] = "4f5a2c", ["fa4d0c"] = "c9b98a", ["cc1818"] = "8a4a30", ["ffbf1a"] = "e8dcb8" }, {
	Eyes = "ffb020", Brow = "4f5a2c",
	Extra = function(add)
		-- A crude spear in the right claw and a strap across the chest.
		local spear = CFrame.new(0.32, -0.15, -0.55) * CFrame.Angles(math.rad(-68), 0, 0)
		add("ArmR", "Shaft", Vector3.new(0.18, 4.6, 0.18), spear, "6b4428")
		add("ArmR", "Tip", Vector3.new(0.34, 0.8, 0.14), spear * CFrame.new(0, 2.6, 0), "b9bcc4", "WedgePart")
		add("ArmR", "Binding", Vector3.new(0.28, 0.3, 0.28), spear * CFrame.new(0, 2.15, 0), "a83a2c")
	end,
})
creature(creatures, "Timber Wolf", "Toxic Werewolf Pup", { ["673380"] = "6d6a68", ["f3f725"] = "b9b0a2", ["4a2e66"] = "3a3738", ["2e9b5a"] = "5a3b28", ["26804a"] = "1d1a1c", ["5fd12a"] = "d9c69a" }, { Eyes = "ffc23d", Brow = "3a3738" })
creature(creatures, "Stag Beetle", "Sunset Goliath Beetle", { ["bf69b7"] = "3f5a3a", ["d95341"] = "2f2622", ["f79045"] = "5c7a48" }, { Eyes = "ff5a3c", Brow = "1d1714" })
creature(creatures, "Basilisk", "Toxic Basilisk", { ["f4f925"] = "4f8a4c", ["e2e623"] = "39683c", ["4a2e66"] = "c08a3c", ["f2b020"] = "ffb020" })
creature(creatures, "Mossback Troll", "Galaxy Mountain Troll", { ["382561"] = "5f7a58", ["eb6ad6"] = "8aa37a", ["55d6f2"] = "4f9a3a", ["3a2664"] = "46593f", ["fff48c"] = "e8dcb8", ["4d5099"] = "6b4428" }, { Eyes = "ff8a2a", Brow = "3a4a34" })

-- Zone 2: blossom grove.
creature(creatures, "Grove Spider", "Toxic Jumping Spider", { ["5fd12a"] = "c14f7e", ["673380"] = "3c2a3e", ["f4f4f4"] = "f0d8e2" }, { Drop = { "Hat", "HatBrim", "HatBand" }, Eyes = "ff4f7a", Brow = "2a1c2c" })
creature(creatures, "Griffin", "Galaxy Tawny Griffin Cub", { ["fff48c"] = "b07a42", ["e7dd7f"] = "8a5a30", ["4d509a"] = "f0e6d4", ["382561"] = "3a2a20", ["4c4f98"] = "e0a83c" }, { Eyes = "ffd23d", Brow = "f0e6d4" })
creature(creatures, "Peryton", "Galaxy Peryton", { ["382561"] = "5a4038", ["35235c"] = "3a2824", ["eb6ad6"] = "c9a07a", ["332259"] = "c9628e", ["37245f"] = "8a4a5c", ["3f296d"] = "d8c4a4", ["55d6f2"] = "e8b0a0", ["fff48c"] = "2a1c1c" }, { Eyes = "8affd0", Brow = "3a2824" })
creature(creatures, "River Drake", "Sunset Spectacled Caiman", { ["ffc940"] = "3f7f78", ["bf69b7"] = "d8cfa4", ["e8b73a"] = "2c5a58", ["6e8a58"] = "3f7f78" }, { Drop = { "CrownVine", "CrownLeaf", "CrownFlower" }, Eyes = "ffd23d", Brow = "2c5a58" })
creature(creatures, "Great Chimera", "Galaxy Great Chimera", { ["3a2665"] = "a8743c", ["332158"] = "6b2f24", ["e969d5"] = "7d7468", ["55d6f2"] = "4f8a4c", ["37245e"] = "5c3a20", ["f06cdb"] = "e0c290", ["ed6bd8"] = "3a322c", ["fff48c"] = "d8b080" }, { Eyes = "ff5a2a", Brow = "4a1f18" })

-- Zone 3: frozen pines.
creature(creatures, "Glacier Wolf", "Galaxy Glacier Wolf", { ["f2f0ec"] = "dfe8f0", ["fff48c"] = "a9bccd", ["4d5099"] = "5a86b0", ["55d7f4"] = "8fd0ea" }, { Eyes = "48e0ff", Brow = "8ba4ba" })
creature(creatures, "Sabertooth", "Peppermint Frost Sabertooth", { ["fbc94b"] = "9fb0bf", ["e5b945"] = "6d8093", ["f26dad"] = "f7f3e6", ["eb2a36"] = "2a2f38" }, { Eyes = "7fe0ff", Brow = "5d7084" })
creature(creatures, "Boulder Drake", "Frost Boulder Drake", { ["79f2f2"] = "6f8fae", ["6fdddd"] = "55728f", ["8e99b6"] = "c3ccd6", ["85b7cc"] = "9aa7b5", ["80ffff"] = "b8c9d8" })
creature(creatures, "Frost Wyvern", "Frost Wyvern Rider Mount", { ["d0edfd"] = "8ec2e0", ["c0daea"] = "cfe8f5", ["b2cbd9"] = "5f94b8" }, { Drop = { "SaddleCloth", "Seat", "Saddlebag", "BitRing", "PommelHorn", "Buckle", "Trim", "Stirrup", "Browband", "CheekStrap", "Rein", "Girth", "Cantle", "StirrupStrap", "Strap", "BrowPlate" }, Size = 1.2 })
creature(creatures, "Elder Wyrm", "Frost Ancient Elder Wyrm Boss", nil, { Size = 1.9 })

-- Zone 4: glowing hollow.
creature(creatures, "Bat Wolf", "Toxic Bat Wolf", { ["5fd12a"] = "3b2f52", ["673380"] = "57457a", ["f3f725"] = "8a6fc0", ["4a2e66"] = "7a3fae", ["2e9b5a"] = "221a30", ["257c48"] = "15101e" }, { Eyes = "c86bff", Brow = "221a30" })
creature(creatures, "Cave Spider", "Toxic Jumping Spider", { ["5fd12a"] = "1f3f4a", ["673380"] = "1b1a2a", ["f4f4f4"] = "38f0d8" }, { Drop = { "Hat", "HatBrim", "HatBand" }, Eyes = "38f0d8", Brow = "12111c" })
creature(creatures, "Crystal Golem", "Galaxy Lava Golem", { ["55d6f2"] = "5b5470", ["151014"] = "2e2840", ["fff48c"] = "6ff0ff", ["ff5a10"] = "6ff0ff" }, {
	Extra = function(add)
		for index, spot in { { 0.7, 1.5, 0.5, 20 }, { -0.6, 1.7, 0.6, -14 }, { 0.1, 1.9, 0.8, 4 } } do
			add("Body", "Crystal", Vector3.new(0.5, 1.6 + index * 0.2, 0.5), CFrame.new(spot[1], spot[2], spot[3]) * CFrame.Angles(math.rad(24), 0, math.rad(-spot[4])), "9a6bff")
		end
	end,
})
creature(creatures, "Manticore", "Galaxy Ember Manticore Kit", { ["fff48c"] = "7a3a4e", ["4d5099"] = "2c1c30", ["e5db7e"] = "56283a", ["f3e886"] = "a0405a", ["382561"] = "d8b8a8", ["eb6ad6"] = "c0607a" }, { Eyes = "ffd23d", Brow = "2c1c30" })
creature(creatures, "Cerberus", "Toxic Cerberus Boss", { ["5fd12a"] = "2b2533", ["673380"] = "4a3f58", ["f3f725"] = "7a3fae", ["4a2e66"] = "8a2f4a", ["2e9959"] = "d0a03c", ["482d63"] = "8a2f4a", ["4e316c"] = "c86bff" })

-- Zone 5: scorched caldera.
creature(creatures, "Ember Raptor", "Lava Feathered Raptor", nil, { Eyes = "ffb020", Brow = "2a2524" })
creature(creatures, "Lava Golem", "Galaxy Lava Golem", { ["55d6f2"] = "3a3230", ["151014"] = "1c1615", ["fff48c"] = "ff7a1e" })
creature(creatures, "Phoenix", "Galaxy Inferno Phoenix", { ["56d8f5"] = "d0401c", ["4ec5e0"] = "a82c14", ["fef38c"] = "ffb52e", ["4d5099"] = "5c1410", ["4c4f98"] = "e8a030", ["fff48c"] = "ffd24a" }, { Eyes = "fff0a0", Brow = "5c1410" })
creature(creatures, "Lava Dragon", "Frost Young Lava Dragon", { ["79f1f1"] = "5a2320", ["909bb8"] = "c8461e", ["85b7cc"] = "2e1a1a", ["80ffff"] = "ff8a2a", ["7e88a2"] = "e0c090", ["cbe7f7"] = "e8dcb8", ["5a98e0"] = "ff5a1e" }, { Size = 1.2 })
creature(creatures, "Infernal Dragon", "Frost Cosmic Dragon God Boss", { ["78f0f0"] = "3a1a1e", ["6cd8d8"] = "8a1f1c", ["80ffff"] = "c8361e", ["8f9bb8"] = "1f1214", ["85b7cc"] = "e8a030", ["f0f8ff"] = "ffd24a", ["cbe7f7"] = "ffae3a", ["5b9ae4"] = "ff5a1e", ["79f2f2"] = "ff8a2a", ["5792d9"] = "e0502a", ["30e0ff"] = "fff0a0" }, { Size = 1.9 })

-- Vac pets for the shop.
creature(creatures, "Gilded Macaw", "Sunset Hyacinth Macaw", { ["f99146"] = "1f6f78", ["f18c43"] = "d9a02c", ["f79045"] = "2a2430", ["f27996"] = "3a2f2a", ["f6d04a"] = "ffe08a", ["ffc940"] = "3a2f2a" }, { Drop = { "Fruit", "FruitLeaf", "Flower", "FlowerMid" }, Eyes = "ffd23d", Brow = "174f56" })
creature(creatures, "Fortune Nekomata", "Toxic Nekomata", { ["f6f2ec"] = "2f2838", ["673380"] = "4e3b5e", ["4a2e66"] = "b0506e", ["f3f725"] = "ffc93c", ["2e9959"] = "ffd86a" }, { Eyes = "ffd23d", Brow = "1d1824" })
creature(creatures, "Hoard Crab", "Glow Treasure Hermit Crab Boss", { ["24f2f2"] = "b5482e", ["20d8d8"] = "6e251c", ["ac4cd9"] = "d8a02c", ["54468c"] = "8a5a1c", ["a5d3ec"] = "f0c860", ["a4d1ea"] = "4fd0e8", ["a1cde6"] = "e8506a", ["395180"] = "7a2a20", ["4c407f"] = "3a1c18" }, { Eyes = "ffe08a", Brow = "6e251c" })
creature(creatures, "Golden Qilin", "Galaxy Qilin Fawn", { ["382561"] = "c98a24", ["ec6ad7"] = "2f9a86", ["e969d5"] = "f2e8d4", ["3c2767"] = "8a5a1c", ["55d6f2"] = "3a2410" }, { Eyes = "6ff0d0", Brow = "8a5a1c" })

-- The helpers that only fetch money, and the pets for speed and cooldowns.
local GOLD, RUBY = "ffce54", "e0405a"
-- high and ahead lead from the neck to the top of the head.
local function crown(high, ahead, wide)
	return function(add)
		for side = 0, 3 do
			local turn = CFrame.new(0, high, -ahead) * CFrame.Angles(0, side * math.pi / 2, 0)
			add("Head", "Crown", Vector3.new(1.12, 0.3, 0.14) * wide, turn * CFrame.new(0, 0, -wide / 2), GOLD)
			add("Head", "CrownPoint", Vector3.new(0.24, 0.6, 0.24) * wide, turn * CFrame.new(-wide / 2, 0.24 * wide, -wide / 2), GOLD)
			add("Head", "CrownGem", Vector3.new(0.24, 0.24, 0.08) * wide, turn * CFrame.new(0, 0.02, -wide * 0.6), RUBY)
		end
	end
end
creature(creatures, "Piggy", "Pastel Teacup Piglet", { ["ffb8d6"] = "ff8fb0", ["aaf2cf"] = "c25a7c", ["d7b4fa"] = "ffce54", ["ffeba6"] = "fff0b0" })
creature(creatures, "Turbo Otter", "Glow River Otter", { ["24f1f1"] = "3aa8f0", ["26ffff"] = "e8f6ff", ["22e2e2"] = "2470c8", ["ac4cd9"] = "ffce54", ["54468c"] = "e0a030" })
creature(creatures, "Royal Lion", "Galaxy Snow Lion Cub", { ["f2f0ec"] = "f0c060", ["fff48c"] = "a04a24", ["4d5099"] = "fff0cc", ["382561"] = "fff0cc", ["eb6ad6"] = "7a3420" }, { Extra = crown(1.55, 0.4, 1.1) })
creature(creatures, "Royal Star Dragon", "Frost Young Star Dragon", { ["8f9bb8"] = "f4ecdc", ["85b7cc"] = "ffce54", ["8e99b6"] = "d8a83c", ["919dba"] = "ffe08a", ["f0f8ff"] = "9ae8ff", ["cbe7f7"] = "c08a2c" }, { Extra = crown(0.4, 0.15, 0.42) })
creature(creatures, "Storm Jaguar", "Sunset Jaguar", { ["ffc940"] = "2c3a64", ["be68b5"] = "7ff0ff", ["c16ab8"] = "a8c4ec", ["f79045"] = "5ce0ff", ["f0be3c"] = "2c3a64" }, { Drop = { "CrownVine", "CrownLeaf", "CrownFlower" }, Eyes = "9cf6ff", Brow = "18203c" })
creature(creatures, "Clockwork Drake", "Frost Gear Drake", { ["909cb9"] = "a8683a", ["7b859e"] = "5c3a26", ["85b7cc"] = "e8d0a0", ["cae7f7"] = "ffce54", ["d1eeff"] = "ffe08a", ["30e0ff"] = "5cffd0" })
creature(creatures, "Hourglass Owl", "Toxic Ghost Owl", { ["f2f4f8"] = "4a3a7c", ["5fd12a"] = "e0b050", ["f4f4f4"] = "efe4ff", ["673380"] = "f4d890", ["f3f725"] = "ffb040" }, { Eyes = "8af0ff", Brow = "2c2050" })

-- Companions, from the tests/build-*.luau files.
for _, file in { "Pirate", "Fighters", "Mages", "Outriders", "Luminaries", "Ascended" } do
	for _, companion in roblox.deserializeModel(fs.readFile("assets/" .. file .. ".rbxm")) do
		companion.Parent = creatures
	end
end
fs.writeFile("assets/Creatures.rbxm", roblox.serializeModel({ creatures }))
print("wrote assets/Creatures.rbxm")

-- Scenery ------------------------------------------------------------------------------------------

local art = Instance.new("Folder")
art.Name = "Art"

-- A copy of a model as plain anchored parts, with the middle of its base at the origin.
-- Flat paints every union one colour, because a union cannot be tinted piece by piece.
local function prop(theme, name, source, options)
	options = options or {}
	local original = nature:FindFirstChild(source, true) or monsters:FindFirstChild(source, true)
	assert(original, "no prop called " .. source)
	local items = {}
	for _, part in original:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 and part.Name ~= "Collider" and not (options.Drop and options.Drop(part)) then
			table.insert(items, { part, part.CFrame })
		end
	end
	local low, high = bounds(items)
	local shift = Vector3.new((low.X + high.X) / 2, low.Y, (low.Z + high.Z) / 2)
	local model = Instance.new("Model")
	model.Name = name
	for _, item in items do
		local copy = item[1]:Clone()
		for _, child in copy:GetChildren() do
			if not child:IsA("Texture") then
				child:Destroy()
			end
		end
		copy.Anchored = true
		quiet(copy)
		copy.CFrame = item[2] - shift
		if options.Flat and copy:IsA("UnionOperation") then
			local tint = options.Flat[item[1].Parent.Name] or options.Flat[1]
			if tint then
				tint = hex(tint)
				copy.UsePartColor = true
				copy.Color = Color3.fromRGB(tint[1], tint[2], tint[3])
			end
		end
		recolor(copy, options.Palette)
		copy.Parent = model
	end
	local size = high - low
	model:SetAttribute("Size", size)
	model.Parent = theme
	return #items
end

local function theme(name, list)
	local folder = Instance.new("Folder")
	folder.Name = name
	local parts = 0
	for prefix, entries in list do
		for index, entry in entries do
			parts += prop(folder, prefix .. index, entry[1], entry[2])
		end
	end
	folder.Parent = art
	print(name, #folder:GetChildren() .. " props", parts .. " parts")
end

local function town(wood, accent, stone, pale, light)
	return { Palette = { ["5a98e0"] = wood, ["79f2f2"] = accent, ["8f9bb8"] = stone, ["cbe7f7"] = pale, ["85b7cc"] = light } }
end
local function isCanopy(part)
	return part.Parent.Name == "Canopy"
end

local OAK_TOWN = town("6b4a30", "a83a2c", "8a8c90", "b8b4a8", "5c7a48")
theme("Oak", {
	Tree = { { "Stud_Oak_Large" }, { "Stud_Oak_Large_Lite" }, { "Stud_Oak_Large" }, { "Stud_Pine_Medium" } },
	Sapling = { { "Stud_Pine_Small" }, { "Stud_Bush_Round" } },
	Bush = { { "Stud_Bush_Round" }, { "Stud_Bush_Berry" }, { "Stud_Bush_Round_Small" }, { "Stud_Bush_Berry_Small" }, { "Stud_Bush_BlossomYellow_Small" } },
	Rock = { { "Stud_Rock_Mossy_Large" }, { "Stud_Rock_Mossy_Medium" }, { "Stud_Rock_Mossy_Small" } },
	Low = { { "Stud_GrassTuft" }, { "Stud_GrassTuft" }, { "Stud_GrassTuft" }, { "Stud_Flower_Daisy" }, { "Stud_Flower_TulipYellow" }, { "Stud_Fern" }, { "Stud_Flower_Daisy" }, { "Stud_Flower_Bluebell" }, { "Stud_Flower_TulipRed" }, { "Stud_Mushroom_Red" }, { "Stud_Mushroom_BrownCluster" } },
	Fallen = { { "Stud_Log_Mossy" } },
	Wall = { { "Frost Crumbling Wall Section", OAK_TOWN } },
	Banner = { { "Frost War Banner", OAK_TOWN } },
	Lamp = { { "Frost Twin Lantern Post", OAK_TOWN } },
	Landmark = { { "Frost Wooden Watchtower", OAK_TOWN }, { "Frost Windlass Village Well", OAK_TOWN } },
	Arch = { { "Stud_Fantasy_Arch_Overgrown" } },
})

local BLOSSOM_TOWN = town("5a2f2c", "d8608e", "9a8f94", "e8dcd4", "f0a8c0")
theme("Blossom", {
	Tree = { { "Stud_CherryBlossom_Large" }, { "Stud_CherryBlossom_Large_Lite" }, { "Stud_CherryBlossom_Large" } },
	Sapling = { { "Stud_Bush_BlossomPink" }, { "Stud_Pine_Small" } },
	Bush = { { "Stud_Bush_BlossomPink" }, { "Stud_Bush_BlossomPink_Small" }, { "Stud_Bush_Round_Small" }, { "Stud_Bush_BlossomYellow_Small" } },
	Rock = { { "Stud_Rock_Mossy_Large" }, { "Stud_Rock_Mossy_Medium" }, { "Stud_Rock_Mossy_Small" } },
	Low = { { "Stud_GrassTuft" }, { "Stud_FallenPetals" }, { "Stud_FallenPetals" }, { "Stud_Flower_TulipPink" }, { "Stud_Flower_Lavender" }, { "Stud_Flower_Daisy" }, { "Stud_Fern" } },
	Fallen = { { "Stud_Log_Mossy" } },
	Wall = { { "Frost Crumbling Wall Section", BLOSSOM_TOWN } },
	Banner = { { "Frost War Banner", BLOSSOM_TOWN } },
	Lamp = { { "Frost Twin Lantern Post", BLOSSOM_TOWN } },
	Landmark = { { "Frost Windlass Village Well", BLOSSOM_TOWN }, { "Frost Stone Planter Bench", BLOSSOM_TOWN } },
	Arch = { { "Stud_Fantasy_Arch_Overgrown" } },
})

local SNOW = { Flat = { "e4eef6" } }
local ICE = { Palette = { ["2f6b4a"] = "5f94b8", ["3a7a50"] = "7fb8d8" } }
theme("Frost", {
	Tree = { { "Stud_Pine_Large" }, { "Stud_Pine_Large", { Flat = { Canopy = "dbe8f2" } } }, { "Stud_Pine_Medium" }, { "Stud_Pine_Large_Lite", { Flat = { Canopy = "b9d2e4" } } } },
	Sapling = { { "Stud_Pine_Small" }, { "Stud_Pine_Small", { Flat = { Canopy = "dbe8f2" } } } },
	Bush = { { "Stud_Bush_Round", SNOW }, { "Stud_Bush_Round_Small", SNOW }, { "Stud_Bush_Berry_Small", { Flat = { "c9dcea" } } } },
	Rock = { { "Stud_Rock_Mossy_Large", { Flat = { "93a5b8" } } }, { "Stud_Rock_Mossy_Medium", { Flat = { "b4c4d3" } } }, { "Stud_Rock_Mossy_Small", { Flat = { "7d90a4" } } } },
	Low = { { "Stud_GrassTuft", { Flat = { "8fc4dc" } } }, { "Stud_Rock_Mossy_Small", { Flat = { "dbe8f2" } } }, { "Stud_GrassTuft", { Flat = { "a9d4e6" } } }, { "Stud_Fern", { Flat = { "7fb4d0" } } }, { "Stud_GrassTuft", { Flat = { "8fc4dc" } } }, { "Stud_Fantasy_CrystalBloom", ICE } },
	Fallen = { { "Stud_Log_Mossy", { Flat = { "8a94a4" } } } },
	Wall = { { "Frost Crumbling Wall Section" } },
	Banner = { { "Frost War Banner" } },
	Lamp = { { "Frost Twin Lantern Post" } },
	Landmark = { { "Frost Wooden Watchtower" }, { "Frost Staddle Stone Granary" } },
	Arch = { { "Stud_Fantasy_Arch_Overgrown", { Flat = { "a8bccd" } } } },
})

local GLOW_TOWN = town("2e2440", "7a3fae", "4a4560", "6a6484", "38f0d8")
local HOLLOW = { Palette = { ["54a83c"] = "4a3f74", ["6cc04a"] = "5a4c8a", ["3f7f2c"] = "3c3360" } }
theme("Glow", {
	Tree = { { "Stud_Fantasy_Glowshroom_Cluster", HOLLOW }, { "Stud_Pine_Large", { Flat = { Canopy = "3d2f66", Trunk = "221a30" } } }, { "Stud_Fantasy_Glowshroom_Cluster", HOLLOW }, { "Stud_Pine_Medium", { Flat = { Canopy = "52408a", Trunk = "221a30" } } } },
	Sapling = { { "Stud_Fantasy_CrystalBloom" }, { "Stud_Pine_Small", { Flat = { Canopy = "2f4a6e", Trunk = "221a30" } } } },
	Bush = { { "Stud_Bush_Round", { Flat = { "4a3a78" } } }, { "Stud_Bush_Round_Small", { Flat = { "2f5a78" } } }, { "Stud_Mushroom_Red", { Flat = { "8a5fd0" } } } },
	Rock = { { "Stud_Rock_Mossy_Large", { Flat = { "3d3850" } } }, { "Stud_Rock_Mossy_Medium", { Flat = { "4a4560" } } }, { "Stud_Rock_Mossy_Small", { Flat = { "5a5474" } } } },
	Low = { { "Stud_GrassTuft", { Flat = { "38b8b0" } } }, { "Stud_GrassTuft", { Flat = { "8a5fd0" } } }, { "Stud_Fantasy_CrystalBloom" }, { "Stud_Mushroom_BrownCluster" }, { "Stud_Mushroom_Red", { Flat = { "38e0d0" } } }, { "Stud_Fern", { Flat = { "2f7a8a" } } } },
	Fallen = { { "Stud_Log_Mossy", { Flat = { "2f7a8a" } } } },
	Wall = { { "Frost Crumbling Wall Section", GLOW_TOWN } },
	Banner = { { "Frost War Banner", GLOW_TOWN } },
	Lamp = { { "Frost Twin Lantern Post", GLOW_TOWN } },
	Landmark = { { "Frost Windlass Village Well", GLOW_TOWN }, { "Frost Crumbling Wall Section", GLOW_TOWN } },
	Arch = { { "Stud_Fantasy_Arch_Overgrown", { Flat = { "4a4560" } } } },
})

local ASH_TOWN = town("2a201e", "a82c14", "4a4240", "5c5350", "ff8a2a")
theme("Scorched", {
	-- Burnt trees: the trunks without their leaves.
	Tree = { { "Stud_Oak_Large", { Drop = isCanopy, Flat = { "2a2120" } } }, { "Stud_CherryBlossom_Large", { Drop = isCanopy, Flat = { "3a2c28" } } }, { "Stud_Oak_Large_Lite", { Drop = isCanopy, Flat = { "221b1a" } } } },
	Sapling = { { "Stud_Pine_Small", { Flat = { Canopy = "3a302e", Trunk = "221b1a" } } }, { "Stud_Rock_Mossy_Large", { Flat = { "2e2625" } } } },
	Bush = { { "Stud_Bush_Round", { Flat = { "6b2a1c" } } }, { "Stud_Bush_Round_Small", { Flat = { "a8441c" } } }, { "Stud_Bush_Berry_Small", { Flat = { "3a302e" } } } },
	Rock = { { "Stud_Rock_Mossy_Large", { Flat = { "3a3230" } } }, { "Stud_Rock_Mossy_Medium", { Flat = { "2a2322" } } }, { "Stud_Rock_Mossy_Small", { Flat = { "4a403d" } } } },
	Low = { { "Stud_GrassTuft", { Flat = { "8a4a24" } } }, { "Stud_Rock_Mossy_Small", { Flat = { "2a2322" } } }, { "Stud_Fern", { Flat = { "6b3420" } } }, { "Stud_GrassTuft", { Flat = { "c8641e" } } } },
	Fallen = { { "Stud_Log_Mossy", { Flat = { "2a2120" } } } },
	Wall = { { "Frost Crumbling Wall Section", ASH_TOWN } },
	Banner = { { "Frost War Banner", ASH_TOWN } },
	Lamp = { { "Frost Twin Lantern Post", ASH_TOWN } },
	Landmark = { { "Frost Wooden Watchtower", ASH_TOWN }, { "Frost Crumbling Wall Section", ASH_TOWN } },
	Arch = { { "Stud_Fantasy_Arch_Overgrown", { Flat = { "3a3230" } } } },
})

fs.writeFile("assets/Art.rbxm", roblox.serializeModel({ art }))
print("wrote assets/Art.rbxm")
