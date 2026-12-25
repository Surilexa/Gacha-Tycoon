-- The body, faces and movement shared by the companions in tests/build-fighters.luau and tests/build-mages.luau.
local Character = require("./character")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local hex = Character.hex
local sin, pi = math.sin, math.pi
local INK, WHITE = hex("1d1820"), hex("ffffff")

local Figure = {}

-- The parts everyone shares: legs, boots, torso, arms, hands and face. c names the colours, and
-- wide is how far apart the shoulders are (1 = slim).
function Figure.new(name, c, wide)
	local f = Character.new(name)
	local arm = 0.86 * wide
	local leg = 0.36 * (1 + (wide - 1) * 0.6)
	local limb = 1 + (wide - 1) * 0.8
	f:joint("Body", "Root", 0, 2.9, 0)
	f:joint("Chest", "Body", 0, 3.35, 0)
	f:joint("Head", "Chest", 0, 4.6, 0)
	f:joint("ArmR", "Chest", arm, 4.3, 0)
	f:joint("ForeR", "ArmR", arm, 3.5, 0)
	f:joint("Weapon", "ForeR", arm, 2.72, 0)
	f:joint("ArmL", "Chest", -arm, 4.3, 0)
	f:joint("ForeL", "ArmL", -arm, 3.5, 0)
	f:joint("LegR", "Body", leg, 2.85, 0)
	f:joint("ShinR", "LegR", leg, 1.5, 0)
	f:joint("LegL", "Body", -leg, 2.85, 0)
	f:joint("ShinL", "LegL", -leg, 1.5, 0)
	-- Whatever trails behind: a cape, coat or long hair. Two sections each, so they swing.
	f:joint("Cape1", "Chest", 0, 4.3, 0.45)
	f:joint("Cape2", "Cape1", 0, 2.9, 0.62)
	f:joint("Hair1", "Head", 0, 5.4, 0.6)
	f:joint("Hair2", "Hair1", 0, 4.0, 0.85)
	f.arm, f.leg, f.limb = arm, leg, limb

	f:both("LegR", "LegL", "Thigh", 0.56 * limb, 1.4, 0.6 * limb, leg, 2.2, 0, c.legs)
	f:both("ShinR", "ShinL", "Boot", 0.58 * limb, 1.3, 0.62 * limb, leg, 0.95, 0, c.boots)
	f:both("ShinR", "ShinL", "Foot", 0.58 * limb, 0.3, 0.95 * limb, leg, 0.2, -0.16, c.boots)
	f:both("ShinR", "ShinL", "Toe", 0.6 * limb, 0.2, 0.2, leg, 0.18, -0.16 - 0.45 * limb, c.metal)

	f:add("Body", "Hips", 1.12 * wide, 0.5, 0.74 * limb, 0, 2.95, 0, c.legs)
	f:add("Chest", "Waist", 0.98 * wide, 0.62, 0.66 * limb, 0, 3.5, 0, c.waist or c.body)
	f:add("Chest", "Torso", 1.24 * wide, 0.8, 0.8 * limb, 0, 4.12, 0, c.body)
	f:add("Chest", "Neck", 0.42 * limb, 0.34, 0.42 * limb, 0, 4.6, 0, c.shade)

	f:both("ArmR", "ArmL", "Upper", 0.44 * limb, 0.86, 0.48 * limb, arm, 3.92, 0, c.sleeve)
	f:both("ForeR", "ForeL", "Fore", 0.42 * limb, 0.66, 0.44 * limb, arm, 3.24, 0, c.fore or c.sleeve)
	f:both("ForeR", "ForeL", "Hand", 0.36 * limb, 0.34, 0.38 * limb, arm, 2.76, 0, c.hand)

	Figure.skull(f, c.skin)
	return f
end

-- The upper head: eight sides instead of four, and Figure.face adds the jaw.
function Figure.skull(f, skin)
	f:add("Head", "Face", 1.0, 0.72, 1.12, 0, 5.46, 0, skin)
	f:add("Head", "FaceWide", 1.24, 0.7, 0.88, 0, 5.46, 0, skin)
	for _, z in { 1, -1 } do -- between the corners of those two
		f:both("Head", "Head", "FaceCorner", 0.17, 0.71, 0.3, 0.454, 5.46, z * 0.394, skin, { 0, z * 45, 0 })
	end
end

-- The lower head. A soft one is round: discs from the front to the back, a little larger each time, down to a small chin.
-- Any other narrows from the cheeks in a gentle bend to a chin this wide and this far below the mouth.
function Figure.jaw(f, skin, shade, wide, drop, soft)
	local low = 4.68 - drop
	if soft then
		low = 4.57
		for _, ring in { { 0.5, 1.12 }, { 0.545, 1.07 }, { 0.585, 0.99 }, { 0.62, 0.88 } } do
			local part = f:add("Head", "Jaw", ring[2], ring[1] * 2, ring[1] * 2, 0, low + ring[1], 0, skin, { 0, 90, 0 })
			part.Shape = roblox.Enum.PartType.Cylinder
		end
		f:add("Head", "Chin", 0.26, 0.26, 0.26, 0, low + 0.1, -0.42, skin, nil, "ball")
	else
		f:add("Head", "Chin", wide, 5.16 - low, 1.0, 0, (5.16 + low) / 2, -0.05, skin)
		f:add("Head", "JawFill", 0.84, 0.32, 1.04, 0, 5.0, -0.03, skin)
		for _, part in { { 0.5, 1.04, -0.035 }, { 0.62, 0.86, 0 } } do -- the front, then the sides further back
			local bend = Vector3.new((part[1] + wide / 2) / 2 + 0.05, (5.14 + low) / 2 - 0.02, part[3])
			for _, line in { { Vector3.new(part[1], 5.14, part[3]), bend }, { bend, Vector3.new(wide / 2, low, part[3]) } } do
				local way = line[2] - line[1]
				-- A block along that line whose outer face lies on it.
				local out = Vector3.new(-way.Y, way.X, 0).Unit
				local middle = line[1]:Lerp(line[2], 0.5) - out * 0.13
				f:both("Head", "Head", "Jaw", 0.26, way.Magnitude, part[2], middle.X, middle.Y, middle.Z, skin, { 0, 0, math.deg(math.atan2(way.X, -way.Y)) })
			end
		end
	end
	f:add("Head", "UnderLip", 0.16, 0.03, 0.03, 0, 4.725, if soft then -0.552 else -0.556, skin:Lerp(shade, if soft then 0.4 else 0.7))
end

-- Faces. look can hold:
--   iris, brow (colours) · eye = { width, height, apart, up, tilt } · lid = how much of the eye the lid covers, 0 to 1
--   lidColor · lash = "thin", "long" or "wing" · pupil = "round" or "slit" · glow = true for eyes that shine
--   brows = { length, thickness, tilt, up } · nose = "small", "long", "broad" or "button"
--   mouth = "smile", "smirk", "frown", "grin", "line", "lips" or "open" · lip, lipLight (colours) · mouthWidth
--   chin = { width, height }: a narrower or wider jaw below the face · ears = false for heads that have their own
--   soft = true for round cheeks and a small chin, a smaller nose and no heavy brow
function Figure.face(f, look)
	local shade = look.shade
	local function add(...)
		f:add("Head", ...)
	end
	if look.iris then
		local w, h, apart, up, tilt = table.unpack(look.eye)
		for _, side in { 1, -1 } do
			local x, y = side * apart, 5.2 + up
			local turn = { 0, 0, side * tilt }
			add("Socket", w + 0.09, h + 0.08, 0.04, x, y, -0.548, look.skin:Lerp(shade, if look.soft then 0.35 else 0.6), turn)
			add("EyeWhite", w, h, 0.04, x, y, -0.57, if look.glow then look.iris else hex("f7f1ea"), turn, look.glow and "neon")
			if not look.glow then
				local iris = math.min(w * 0.6, 0.2)
				add("Iris", iris, h * 0.94, 0.04, x - side * 0.02, y, -0.583, look.iris, turn)
				add("Pupil", if look.pupil == "slit" then 0.05 else iris * 0.5, h * (if look.pupil == "slit" then 0.85 else 0.56), 0.04, x - side * 0.02, y - 0.01, -0.592, INK, turn)
				add("Glint", 0.06, 0.07, 0.04, x - side * 0.02 + 0.04, y + h * 0.24, -0.602, WHITE)
			end
			if (look.lid or 0) > 0 then
				add("Lid", w + 0.04, h * look.lid + 0.02, 0.05, x, y + h * (1 - look.lid) / 2 + 0.01, -0.6, look.lidColor or shade, turn)
			end
			local lashY = y + h * (0.5 - (look.lid or 0)) + 0.02
			if look.lash ~= "none" then
				add("Lash", w + 0.06, if look.lash == "thin" then 0.05 else 0.08, 0.05, x + side * 0.01, lashY, -0.612, INK, turn)
			end
			if look.lash == "wing" then
				add("LashTip", 0.17, 0.06, 0.05, x + side * (w / 2 + 0.06), lashY + 0.05, -0.605, INK, { 0, 0, side * 38 })
			elseif look.lash == "long" then
				add("LashTip", 0.06, 0.13, 0.05, x + side * (w / 2 + 0.01), lashY - 0.03, -0.605, INK, { 0, 0, side * -30 })
			end
		end
	end
	if look.brows then
		local length, thick, tilt, up = table.unpack(look.brows)
		f:both("Head", "Head", "Brow", length, thick, 0.06, 0.3, 5.5 + up, -0.59, look.brow, { 0, 0, tilt })
	end
	if not look.soft then
		add("BrowRidge", 0.86, 0.09, 0.06, 0, 5.52, -0.542, look.skin)
	end
	-- A nose is a wedge that comes out of the face on its way down, with a shadow below it. Width, height, how far out.
	local NOSES = { small = { 0.14, 0.27, 0.13 }, long = { 0.15, 0.42, 0.18 }, broad = { 0.27, 0.3, 0.18 }, button = { 0.16, 0.17, 0.13 } }
	local nose = NOSES[look.nose]
	if look.soft then
		nose = { nose[1] * 0.85, math.min(nose[2], 0.3) * 0.85, nose[3] * 0.8 }
		for _, side in { 1, -1 } do -- a hint of colour on round cheeks
			f:add("Head", "Blush", 0.02, 0.2, 0.2, side * 0.33, 4.93, -0.555, look.skin:Lerp(look.lip or shade, 0.11), { 0, 90, 0 }).Shape = roblox.Enum.PartType.Cylinder
		end
	end
	local tone = look.skin:Lerp(shade, 0.45)
	add("Nose", nose[1], nose[2], nose[3], 0, 4.96 + nose[2] / 2, -0.55 - nose[3] / 2, tone, nil, "wedge")
	add("NoseShade", nose[1] * 0.9, 0.035, nose[3] * 0.8, 0, 4.95, -0.55 - nose[3] * 0.4, shade)
	Figure.jaw(f, look.skin, shade, if look.chin then look.chin[1] else 0.7, if look.chin then look.chin[2] else 0.06, look.soft)
	if look.ears ~= false then
		f:both("Head", "Head", "Ear", 0.1, 0.3, 0.2, 0.64, 5.14, 0.04, look.skin, { 0, -14, -4 })
		f:both("Head", "Head", "EarShade", 0.03, 0.17, 0.09, 0.69, 5.14, 0.02, tone:Lerp(shade, 0.5), { 0, -14, -4 })
	end
	-- Mouths: a middle piece and turned corners.
	local lip, light, w, y = look.lip, look.lipLight or look.lip, look.mouthWidth or 0.24, 4.82
	local function corner(side, turn, lift)
		add("MouthCorner", 0.1, 0.055, 0.04, side * (w / 2 + 0.03), y + lift, -0.572, lip, { 0, 0, side * turn })
	end
	local mouth = look.mouth
	if mouth == "grin" then
		add("Mouth", w + 0.08, 0.15, 0.04, 0, y, -0.565, hex("5a2028"))
		add("Teeth", w + 0.04, 0.07, 0.04, 0, y + 0.035, -0.575, hex("fbf7ee"))
		corner(1, 40, 0.09)
		corner(-1, 40, 0.09)
	elseif mouth == "open" then
		add("Mouth", w * 0.7, 0.12, 0.04, 0, y, -0.57, lip)
		add("Tongue", w * 0.4, 0.05, 0.04, 0, y - 0.03, -0.58, light)
	elseif mouth == "lips" then
		add("Mouth", w, 0.055, 0.05, 0, y + 0.03, -0.572, lip)
		add("LowerLip", w * 0.7, 0.07, 0.05, 0, y - 0.035, -0.576, light)
		corner(1, 32, 0.05)
		corner(-1, 32, 0.05)
	else
		add("Mouth", w, 0.055, 0.04, 0, y, -0.572, lip)
		if mouth == "smile" then
			corner(1, 36, 0.03)
			corner(-1, 36, 0.03)
		elseif mouth == "frown" then
			corner(1, -34, -0.03)
			corner(-1, -34, -0.03)
		elseif mouth == "smirk" then
			corner(1, 42, 0.04)
		end
	end
end

-- Pieces ---------------------------------------------------------------------------------------------

-- Moves a block that was just added to any frame.
function Figure.put(f, part, joint, frame)
	part.CFrame = frame
	part.Weld.C0 = CFrame.new(-f.joints[joint].at) * frame
end

-- A flat point, such as a lock of hair or a spike: two wedges side by side. x, y, z is the middle of its base, lean tips it
-- backwards or forwards and tilt turns it sideways (0 points up, 180 down).
function Figure.spike(f, joint, name, long, wide, thick, x, y, z, color, lean, tilt)
	local base = CFrame.new(x, y, z) * CFrame.Angles(math.rad(lean), 0, 0) * CFrame.Angles(0, 0, math.rad(tilt))
	for _, side in { 1, -1 } do
		Figure.put(f, f:add(joint, name, thick, long, wide / 2, x, y, z, color, nil, "wedge"), joint, base * CFrame.new(side * wide / 4, long / 2, 0) * CFrame.Angles(0, side * -pi / 2, 0))
	end
end

Figure.BACK = Vector3.new(0, 0, 1)

-- A point between two places, flat towards the back unless up says otherwise.
function Figure.shard(f, joint, name, from, to, wide, thick, color, up)
	local long = (to - from).Magnitude
	local base = CFrame.lookAt(from, to, up or Figure.BACK) * CFrame.Angles(-pi / 2, 0, 0)
	for _, side in { 1, -1 } do
		Figure.put(f, f:add(joint, name, thick, long, wide / 2, 0, 0, 0, color, nil, "wedge"), joint, base * CFrame.new(side * wide / 4, long / 2, 0) * CFrame.Angles(0, side * -pi / 2, 0))
	end
end

-- count + 1 places on a smooth line through all the points.
function Figure.smooth(points, count)
	local places = {}
	for step = 0, count do
		local at = step / count * (#points - 1)
		local index = math.min(math.floor(at), #points - 2)
		local t = at - index
		local a, b, c, d = points[math.max(index, 1)], points[index + 1], points[index + 2], points[math.min(index + 3, #points)]
		table.insert(places, (b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t ^ 2 + (b * 3 - a - c * 3 + d) * t ^ 3) / 2)
	end
	return places
end

-- Blocks along a line of points { x, y, z, width, colour }: a strap or a strand of hair. flat is the way its flat side faces,
-- and jointAt(y) names the joint that carries the piece at that height.
function Figure.ribbon(f, name, points, thick, flat, jointAt)
	for index = 1, #points - 1 do
		local a, b = points[index], points[index + 1]
		local from, to = Vector3.new(a[1], a[2], a[3]), Vector3.new(b[1], b[2], b[3])
		local wide, joint = (a[4] + b[4]) / 2, jointAt((a[2] + b[2]) / 2)
		-- A little longer than the gap, so that bends stay closed.
		Figure.put(f, f:add(joint, name, wide, thick, (to - from).Magnitude + math.min(wide, thick * 2) * 0.5, 0, 0, 0, b[5]), joint, CFrame.lookAt(from:Lerp(to, 0.5), to, flat))
	end
end

-- A flat snowflake, leaning like the cloth it sits on.
function Figure.snowflake(f, joint, x, y, z, size, color, lean)
	for turn = 0, 2 do
		f:add(joint, "Snowflake", size * 0.13, size, 0.05, x, y, z, color, { lean, 0, turn * 60 })
	end
	f:add(joint, "Snowflake", size * 0.36, size * 0.36, 0.055, x, y, z, color, { lean, 0, 45 })
end

-- Movement ------------------------------------------------------------------------------------------

-- A curved blade in straight pieces that meet end to end. draw(step, y, z, tilt, offset) places each one; offset(d) gives
-- the y and z of a point d in front of the middle of that piece.
function Figure.curve(count, long, y, z, bend, draw)
	for step = 0, count - 1 do
		local angle = math.rad(-bend * step)
		local down, back = -math.cos(angle) * long, -math.sin(angle) * long
		local middleY, middleZ = y + down / 2, z + back / 2
		draw(step, middleY, middleZ, -bend * step, function(ahead)
			return middleY + math.sin(angle) * ahead, middleZ - math.cos(angle) * ahead
		end)
		y, z = y + down, z + back
	end
	return y, z
end

-- Turns the weapon half way around its handle. Raising the arm turns whatever is in front of a hanging weapon upwards, so
-- a blade has to hang at the back to face the enemy once it is held up, and to come down edge first in a swing.
function Figure.turnWeapon(f)
	local joint = f.joints.Weapon
	for _, part in f.model:GetChildren() do
		local weld = part:FindFirstChildOfClass("Weld")
		if weld and weld.Part0 == joint.part then
			weld.C0 = CFrame.Angles(0, pi, 0) * weld.C0
			part.CFrame = CFrame.new(joint.at) * weld.C0
		end
	end
end

-- hold is how a fighter carries the weapon at rest.
Figure.SHOULDER = { ArmR = { -14, 0, 16 }, ForeR = { 122, 0, -6 }, Weapon = { 122, 0, 12 }, ArmL = { 6, 0, -14 }, ForeL = { 26, 0, 24 } }
Figure.LOWERED = { ArmR = { 14, 0, 18 }, ForeR = { 34, 0, -4 }, Weapon = { 2, 0, 6 }, ArmL = { 4, 0, -20 }, ForeL = { 30, 0, 46 } }
Figure.UPRIGHT = { ArmR = { 34, 0, 22 }, ForeR = { 52, 0, -10 }, Weapon = { 92, 0, 26 }, ArmL = { 4, 0, -16 }, ForeL = { 24, 0, 20 } }
Figure.GUARD = { ArmR = { 34, 0, -4 }, ForeR = { 88, 0, -24 }, Weapon = {}, ArmL = { 58, 0, 6 }, ForeL = { 66, 0, 26 } }

local function merge(pose, extra, t)
	if extra then
		for joint, values in extra(t) do
			pose[joint] = values
		end
	end
	return pose
end
local function turned(values, x)
	return { (values[1] or 0) + x, values[2] or 0, values[3] or 0 }
end

-- extra(t) can move more joints, such as a pet that flaps its wings.
function Figure.calm(f, hold, stance, extra)
	f:record("Idle", 2.6, 12, function(t)
		local s, late = sin(t * 2 * pi), sin(t * 2 * pi - 0.9)
		return merge({
			Body = { 0, stance, 0, 0, 0.03 * s, 0 },
			Chest = { 1.5 * s, 0, 0 },
			Head = { -1.5 * s, -stance * 0.8 + 3 * late, 0 },
			ArmR = turned(hold.ArmR, 2 * s),
			ForeR = hold.ForeR,
			Weapon = turned(hold.Weapon, -1.5 * s),
			ArmL = turned(hold.ArmL, 1.5 * late),
			ForeL = hold.ForeL,
			LegR = { -4, 0, 7 },
			LegL = { 6, 0, -7 },
			ShinR = { 0, 0, -6 },
			ShinL = { -6, 0, 6 },
			Cape1 = { -4 - 2 * late, 0, 1.5 * s },
			Cape2 = { -3 - 3 * late, 0, 2.5 * late },
			Hair1 = { -2 * late, 0, 1.5 * s },
			Hair2 = { -3 * late, 0, 3 * late },
		}, extra, t)
	end)
	f:record("Walk", 0.6, 12, function(t)
		local a = t * 2 * pi
		local s, bounce = sin(a), math.abs(math.cos(a))
		return merge({
			Body = { -9, 5 * s, 0, 0, 0.14 * bounce - 0.08, 0 },
			Chest = { -5, -9 * s, 0 },
			Head = { 11, 5 * s, 0 },
			ArmR = turned(hold.ArmR, -7 * s),
			ForeR = hold.ForeR,
			Weapon = turned(hold.Weapon, 3 * bounce),
			ArmL = { 36 * s, 0, -10 },
			ForeL = { 40 + 14 * s, 0, 8 },
			LegR = { 40 * s, 0, 0 },
			LegL = { -40 * s, 0, 0 },
			ShinR = { -12 - 48 * math.max(math.cos(a), 0), 0, 0 },
			ShinL = { -12 - 48 * math.max(-math.cos(a), 0), 0, 0 },
			Cape1 = { -26 - 6 * bounce, 0, 3 * s },
			Cape2 = { -14 - 8 * bounce, 0, 5 * sin(a - 0.8) },
			Hair1 = { -14 - 5 * bounce, 0, 4 * s },
			Hair2 = { -12 - 7 * bounce, 0, 6 * sin(a - 0.8) },
		}, extra, t)
	end)
end

-- The jump at an enemy: knees up, weapon back, cape streaming.
Figure.AIR = {
	Body = { -14, 0, 0 }, Chest = { -6, 0, 0 }, Head = { 16, 0, 0 },
	LegR = { 62, 0, 4 }, ShinR = { -84, 0, 0 }, LegL = { -22, 0, -4 }, ShinL = { -48, 0, 0 },
	Cape1 = { -38, 0, 0 }, Cape2 = { -22, 0, 0 }, Hair1 = { -30, 0, 0 }, Hair2 = { -20, 0, 0 },
}
-- Feet planted wide, left foot forward.
Figure.PLANTED = {
	LegR = { -26, 0, 9 }, ShinR = { -12, 0, 0 }, LegL = { 28, 0, -7 }, ShinL = { -24, 0, 0 },
	Cape1 = { -10, 0, 0 }, Cape2 = { -6, 0, 0 }, Hair1 = { -4, 0, 0 }, Hair2 = { -4, 0, 0 },
}
function Figure.with(base, more)
	local result = table.clone(base)
	for joint, values in more do
		result[joint] = values
	end
	return result
end
return Figure
