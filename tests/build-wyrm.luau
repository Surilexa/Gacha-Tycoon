-- Builds the Celestial Wyrm, the pet that lies around its owner's neck, into assets/Wyrm.rbxm.
-- Run it from the project folder: lune run tests/build-wyrm.luau
-- It is made to fit a player standing on the Root: the shoulders are 4 studs up and 2 wide, the head is in the middle, and
-- everything faces -Z. src/client/Followers.luau moves it along with the player's shoulders.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Character = require("./character")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local hex = Character.hex
local sin, pi = math.sin, math.pi

local SCALE, SCALE_LIGHT, SCALE_DARK, BELLY = hex("2b2f7a"), hex("4a55b8"), hex("171a48"), hex("f1d79a")
local GOLD, STAR, STAR_LIGHT, INK = hex("ffc94d"), hex("69e6ff"), hex("d8fbff"), hex("0c0d22")

local f = Character.new("Celestial Wyrm")
f:joint("Body", "Root", 0, 4, 0.4)
f:joint("Tail1", "Body", -0.98, 3.75, -0.72)
f:joint("Tail2", "Tail1", -0.98, 3.0, -0.86)
f:joint("Neck1", "Body", 1.08, 4.5, 0.1)
f:joint("Neck2", "Neck1", 1.42, 4.95, -0.1)
f:joint("Head", "Neck2", 1.42, 5.45, -0.3)
f:joint("Jaw", "Head", 1.42, 5.38, -0.42)
f:joint("WingR", "Body", 0.42, 4.5, 0.95)
f:joint("WingL", "Body", -0.42, 4.5, 0.95)

-- A block between two points, with its back towards out. Gives it the degrees that Character:add wants.
local function along(joint, name, from, to, out, wide, tall, color, look, raise)
	local forward = (to - from).Unit
	local right = forward:Cross(out).Unit
	local up = right:Cross(forward)
	local middle = (from + to) / 2 + up * (raise or 0)
	local rx, ry, rz = CFrame.fromMatrix(middle, right, up, -forward):ToEulerAnglesXYZ()
	f:add(joint, name, wide, tall, (to - from).Magnitude, middle.X, middle.Y, middle.Z, color, { math.deg(rx), math.deg(ry), math.deg(rz) }, look)
end

-- The body as a smooth curve through these points, from the tip of the tail to the back of the head: { x, y, z, joint }.
local PATH = {
	{ -0.86, 1.95, -0.84, "Tail2" }, { -1.0, 2.45, -0.92, "Tail2" }, { -0.94, 3.0, -0.86, "Tail1" }, { -1.0, 3.55, -0.8, "Tail1" },
	{ -1.08, 4.1, -0.42, "Body" }, { -0.98, 4.32, 0.25, "Body" }, { -0.5, 4.38, 0.82, "Body" }, { 0.2, 4.4, 0.95, "Body" },
	{ 0.85, 4.36, 0.55, "Body" }, { 1.02, 4.24, -0.15, "Body" }, { 0.72, 3.98, -0.78, "Body" }, { 0.05, 3.8, -0.98, "Body" },
	{ -0.62, 3.98, -0.8, "Body" }, { -0.86, 4.5, -0.12, "Body" }, { -0.45, 4.78, 0.72, "Body" }, { 0.35, 4.74, 0.86, "Body" },
	{ 0.98, 4.62, 0.42, "Neck1" }, { 1.38, 4.86, 0.06, "Neck1" }, { 1.46, 5.22, 0.02, "Neck2" }, { 1.42, 5.5, -0.22, "Neck2" },
}
local function point(index)
	local entry = PATH[math.clamp(index, 1, #PATH)]
	return Vector3.new(entry[1], entry[2], entry[3])
end
local function curve(at)
	local index = math.min(math.floor(at), #PATH - 1)
	local t = at - index
	local a, b, c, d = point(index - 1), point(index), point(index + 1), point(index + 2)
	return (b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t ^ 2 + (b * 3 - a - c * 3 + d) * t ^ 3) / 2
end
local STEPS = 38
for step = 0, STEPS - 1 do
	local at, to = 1 + step / STEPS * (#PATH - 1), 1 + (step + 1) / STEPS * (#PATH - 1)
	local from, goal = curve(at), curve(to)
	local joint = PATH[math.floor(at + 0.5)][4]
	-- Thin at the tail, thickest around the shoulders and slimmer again at the neck.
	local share = step / STEPS
	local thick = if share < 0.35 then 0.16 + 0.34 * math.sin(share / 0.35 * pi / 2) elseif share > 0.75 then 0.5 - 0.1 * (share - 0.75) / 0.25 else 0.5
	local middle = (from + goal) / 2
	-- Its back points away from the owner.
	local out = (middle - Vector3.new(0, middle.Y - 0.45, 0)).Unit
	local reach = (goal - from).Unit * 0.07
	along(joint, "Scale", from - reach, goal + reach, out, thick, thick * 0.94, if step % 2 == 0 then SCALE else SCALE_LIGHT)
	along(joint, "Belly", from - reach, goal + reach, out, thick * 0.72, thick * 0.2, BELLY, nil, -thick * 0.42)
	if step % 2 == 1 then
		along(joint, "Fin", from + reach, goal, out, 0.07, 0.24, if step % 4 == 1 then GOLD else STAR, "neon", thick * 0.5 + 0.06)
	end
end
-- A tuft of starlight at the end of the tail.
f:add("Tail2", "Tuft", 0.34, 0.5, 0.12, -0.84, 1.78, -0.84, STAR, { 0, 0, 45 }, "neon")
f:add("Tail2", "TuftCore", 0.2, 0.62, 0.14, -0.84, 1.68, -0.84, STAR_LIGHT, { 0, 0, 0 }, "neon")

-- The head rests beside its owner's cheek.
local X = 1.42
local function head(joint, name, sx, sy, sz, x, y, z, color, turn, look)
	f:add(joint, name, sx, sy, sz, X + x, y, z, color, turn, look)
end
local function pair(joint, name, sx, sy, sz, x, y, z, color, turn, look)
	head(joint, name, sx, sy, sz, x, y, z, color, turn, look)
	head(joint, name, sx, sy, sz, -x, y, z, color, turn and { turn[1], -turn[2], -turn[3] }, look)
end
head("Head", "Skull", 0.56, 0.46, 0.58, 0, 5.62, -0.44, SCALE)
head("Head", "Crown", 0.36, 0.14, 0.56, 0, 5.88, -0.38, SCALE_LIGHT, { 6, 0, 0 })
head("Head", "Snout", 0.38, 0.24, 0.5, 0, 5.58, -0.92, SCALE_LIGHT, { -6, 0, 0 })
head("Head", "Nose", 0.3, 0.14, 0.14, 0, 5.7, -1.12, SCALE)
head("Head", "Gem", 0.14, 0.14, 0.08, 0, 5.88, -0.7, STAR_LIGHT, { 0, 0, 45 }, "neon")
pair("Head", "Brow", 0.12, 0.1, 0.34, 0.24, 5.8, -0.6, GOLD, { -14, -10, 0 })
pair("Head", "Eye", 0.04, 0.13, 0.19, 0.285, 5.67, -0.58, STAR, { -10, 0, 0 }, "neon")
pair("Head", "Pupil", 0.04, 0.12, 0.05, 0.293, 5.67, -0.6, INK)
pair("Head", "Horn", 0.11, 0.11, 0.5, 0.18, 6.02, -0.08, GOLD, { -30, 10, 0 })
pair("Head", "HornTip", 0.08, 0.08, 0.42, 0.24, 6.3, 0.22, GOLD, { -56, 8, 0 })
pair("Head", "Prong", 0.07, 0.07, 0.26, 0.27, 6.14, 0.04, GOLD, { 10, 34, 0 })
pair("Head", "Mane", 0.1, 0.34, 0.4, 0.3, 5.62, -0.06, STAR, { 0, 24, 0 }, "neon")
pair("Head", "Whisker", 0.04, 0.04, 0.66, 0.34, 5.46, -0.98, GOLD, { 14, 58, 0 })
pair("Head", "Nostril", 0.05, 0.05, 0.04, 0.09, 5.67, -1.18, STAR, nil, "neon")
pair("Head", "Fang", 0.05, 0.12, 0.05, 0.13, 5.43, -1.08, BELLY)
head("Jaw", "Jaw", 0.32, 0.1, 0.62, 0, 5.38, -0.78, SCALE_DARK)
head("Jaw", "Beard", 0.1, 0.24, 0.1, 0, 5.24, -0.98, STAR, { -14, 0, 0 }, "neon")

-- Little wings, half folded on the owner's back.
for name, side in { WingR = 1, WingL = -1 } do
	local function part(label, sx, sy, sz, x, y, z, color, turn, look)
		f:add(name, label, sx, sy, sz, side * x, y, z, color, { turn[1], side * turn[2], side * turn[3] }, look)
	end
	part("Arm", 1.2, 0.15, 0.16, 0.92, 4.82, 1.08, SCALE_DARK, { 0, -10, 28 })
	part("Claw", 0.1, 0.28, 0.1, 1.5, 5.24, 1.18, GOLD, { 0, 0, -10 })
	part("Skin", 0.42, 1.0, 0.05, 0.66, 4.24, 1.04, STAR, { 6, -10, 14 })
	part("Skin", 0.42, 1.24, 0.05, 1.04, 4.36, 1.1, SCALE_LIGHT, { 6, -10, 24 })
	part("Skin", 0.4, 1.3, 0.05, 1.42, 4.5, 1.16, STAR, { 6, -10, 34 })
	part("Finger", 0.08, 1.3, 0.09, 0.86, 4.28, 1.09, SCALE_DARK, { 6, -10, 19 })
	part("Finger", 0.08, 1.5, 0.09, 1.24, 4.4, 1.15, SCALE_DARK, { 6, -10, 30 })
	part("Finger", 0.08, 1.4, 0.09, 1.66, 4.6, 1.2, SCALE_DARK, { 6, -10, 42 })
end

-- It breathes, looks around, and now and then turns to its owner. wild is how much everything moves.
local function pose(t, wild)
	local a = t * 2 * pi
	local beat = sin(a * 4)
	return {
		Body = { 0, 0, 0, 0, 0.02 * beat, 0 },
		Tail1 = { 5 * wild * sin(a * 2), 0, 5 * wild * sin(a * 2 - 0.6) }, Tail2 = { 8 * wild * sin(a * 2 - 0.9), 0, 12 * wild * sin(a * 2 - 1.4) },
		Neck1 = { 3 * sin(a * 2), 0, 3 * sin(a) }, Neck2 = { 4 * sin(a * 2 - 0.5), 8 * sin(a), 0 },
		Head = { 5 * sin(a * 3), 34 * sin(a) + 10 * sin(a * 2), 8 * sin(a - 0.8) }, Jaw = { -5 - 5 * math.max(0, sin(a * 2 + 1)), 0, 0 },
		WingR = { 0, 7 * wild * beat, 5 * wild * beat }, WingL = { 0, -7 * wild * beat, -5 * wild * beat },
	}
end
f:record("Idle", 8, 48, function(t)
	return pose(t, 1)
end)
f:record("Walk", 4, 48, function(t)
	return pose(t, 1.8)
end)
fs.writeFile("assets/Wyrm.rbxm", roblox.serializeModel({ f:finish(6.2) }))
print("wrote assets/Wyrm.rbxm")
