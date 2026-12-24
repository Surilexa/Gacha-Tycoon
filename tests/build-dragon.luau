-- Builds Cinder, Vesna's dragon, into assets/Dragon.rbxm. Run it from the project folder: lune run tests/build-dragon.luau
-- She is drawn small, flying beside Vesna, and once huge, in Vesna's ultimate. Her body floats a little above the Root.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Character = require("./character")
local hex = Character.hex
local sin, pi = math.sin, math.pi

local SCALE, SCALE_LIGHT, SCALE_DARK, BELLY = hex("5a2026"), hex("86313a"), hex("2c1319"), hex("e0a25a")
local MEMBRANE, MEMBRANE_DARK, HORN, EMBER, EMBER_LIGHT = hex("e0602a"), hex("a83a1e"), hex("efd9a8"), hex("ff7a2a"), hex("ffd07a")

local f = Character.new("Cinder")
f:joint("Body", "Root", 0, 1.6, 0)
f:joint("Neck1", "Body", 0, 1.9, -1.0)
f:joint("Neck2", "Neck1", 0, 2.35, -1.6)
f:joint("Head", "Neck2", 0, 2.8, -2.05)
f:joint("Jaw", "Head", 0, 2.68, -2.2)
for name, side in { R = 1, L = -1 } do
	f:joint("Wing" .. name, "Body", side * 0.5, 2.15, -0.5)
	f:joint("Tip" .. name, "Wing" .. name, side * 2.3, 2.15, -0.7)
	f:joint("Leg" .. name, "Body", side * 0.45, 1.3, 0.7)
	f:joint("Arm" .. name, "Body", side * 0.42, 1.3, -0.7)
end
f:joint("Tail1", "Body", 0, 1.6, 1.2)
f:joint("Tail2", "Tail1", 0, 1.6, 2.3)
f:joint("Tail3", "Tail2", 0, 1.6, 3.3)

-- Body: a deep chest, plates along the belly and a row of glowing spines.
f:add("Body", "Chest", 1.2, 1.24, 1.5, 0, 1.66, -0.5, SCALE, { 8, 0, 0 })
f:add("Body", "Middle", 1.04, 1.04, 1.4, 0, 1.6, 0.5, SCALE, { -4, 0, 0 })
f:add("Body", "Back", 0.7, 0.3, 2.3, 0, 2.2, 0, SCALE_LIGHT)
for step = 0, 4 do
	f:add("Body", "Plate", 0.86 - step * 0.05, 0.22, 0.44, 0, 1.06 + math.abs(step - 1.4) * 0.03, -1.0 + step * 0.5, BELLY, { 10, 0, 0 })
end
for step = 0, 3 do
	f:add("Body", "Spine", 0.14, 0.56 - step * 0.05, 0.34, 0, 2.52 - step * 0.04, -0.8 + step * 0.62, EMBER, { 32, 0, 0 }, "neon")
end
f:both("Body", "Body", "Shoulder", 0.46, 0.7, 0.9, 0.62, 1.94, -0.55, SCALE_LIGHT, { 0, 0, -18 })
-- Neck and head.
f:add("Neck1", "Neck", 0.78, 0.82, 0.96, 0, 2.1, -1.3, SCALE, { 34, 0, 0 })
f:add("Neck1", "Throat", 0.52, 0.2, 0.9, 0, 1.72, -1.36, BELLY, { 34, 0, 0 })
f:add("Neck2", "Neck", 0.62, 0.66, 0.86, 0, 2.6, -1.82, SCALE, { 40, 0, 0 })
f:add("Neck2", "Throat", 0.42, 0.18, 0.8, 0, 2.28, -1.92, BELLY, { 40, 0, 0 })
f:add("Neck1", "Spine", 0.12, 0.44, 0.28, 0, 2.62, -1.12, EMBER, { 50, 0, 0 }, "neon")
f:add("Neck2", "Spine", 0.12, 0.38, 0.24, 0, 3.0, -1.62, EMBER, { 54, 0, 0 }, "neon")
f:add("Head", "Skull", 0.84, 0.66, 0.84, 0, 3.0, -2.3, SCALE)
f:add("Head", "Crown", 0.6, 0.2, 0.8, 0, 3.38, -2.2, SCALE_LIGHT, { 6, 0, 0 })
f:add("Head", "Snout", 0.56, 0.36, 0.84, 0, 2.94, -2.96, SCALE_LIGHT, { -6, 0, 0 })
f:add("Head", "Nose", 0.44, 0.2, 0.24, 0, 3.12, -3.3, SCALE)
f:both("Head", "Head", "Nostril", 0.08, 0.08, 0.06, 0.12, 3.08, -3.43, EMBER, nil, "neon")
f:both("Head", "Head", "Brow", 0.16, 0.14, 0.52, 0.36, 3.26, -2.58, SCALE_DARK, { -14, -10, 0 })
f:both("Head", "Head", "Eye", 0.05, 0.17, 0.26, 0.425, 3.09, -2.54, EMBER_LIGHT, { -12, 0, 0 }, "neon")
f:both("Head", "Head", "Pupil", 0.05, 0.16, 0.06, 0.435, 3.09, -2.56, hex("1a0b0d"))
f:both("Head", "Head", "Horn", 0.2, 0.2, 0.74, 0.3, 3.5, -1.74, HORN, { -28, 8, 0 })
f:both("Head", "Head", "HornTip", 0.14, 0.14, 0.62, 0.36, 3.88, -1.2, HORN, { -50, 6, 0 })
f:both("Head", "Head", "Cheek", 0.1, 0.12, 0.46, 0.5, 2.8, -1.92, HORN, { 0, 30, 0 })
f:both("Head", "Head", "Fang", 0.09, 0.2, 0.09, 0.19, 2.7, -3.2, HORN)
f:add("Jaw", "Jaw", 0.5, 0.16, 1.0, 0, 2.6, -2.72, SCALE_DARK)
f:add("Jaw", "Tongue", 0.3, 0.06, 0.8, 0, 2.7, -2.72, EMBER, nil, "neon")
f:add("Jaw", "Maw", 0.1, 0.1, 0.1, 0, 2.72, -3.24, EMBER, nil, "neon") -- her fire comes from here
f:both("Jaw", "Jaw", "Fang", 0.08, 0.15, 0.08, 0.18, 2.74, -3.1, HORN)
-- Wings: an arm, three fingers and the skin between them. The outer half folds on its own joint.
for name, side in { R = 1, L = -1 } do
	local wing, tip = "Wing" .. name, "Tip" .. name
	local function part(joint, label, sx, sy, sz, x, y, z, color, yaw, look)
		f:add(joint, label, sx, sy, sz, side * x, y, z, color, { 0, side * yaw, 0 }, look)
	end
	part(wing, "Arm", 1.9, 0.24, 0.28, 1.42, 2.16, -0.62, SCALE_DARK, 6)
	part(wing, "Elbow", 0.34, 0.34, 0.34, 2.3, 2.16, -0.72, SCALE_LIGHT, 45)
	part(wing, "Claw", 0.12, 0.12, 0.5, 2.34, 2.2, -1.06, HORN, 0)
	part(wing, "Skin", 0.86, 0.07, 1.9, 0.94, 2.12, 0.36, MEMBRANE_DARK, -4)
	part(wing, "Skin", 0.86, 0.07, 2.16, 1.76, 2.12, 0.42, MEMBRANE, 4)
	part(wing, "Finger", 0.1, 0.13, 2.4, 1.34, 2.16, 0.5, SCALE_DARK, 0)
	part(wing, "Finger", 0.1, 0.13, 2.5, 2.2, 2.16, 0.5, SCALE_DARK, 6)
	part(tip, "Finger", 2.6, 0.16, 0.18, 3.5, 2.16, -0.42, SCALE_DARK, -14)
	part(tip, "Skin", 0.94, 0.07, 1.8, 2.72, 2.12, 0.36, MEMBRANE, 12)
	part(tip, "Skin", 0.94, 0.07, 1.36, 3.5, 2.12, 0.34, MEMBRANE_DARK, 24)
	part(tip, "Skin", 0.76, 0.07, 0.8, 4.16, 2.12, 0.24, MEMBRANE, 34)
	part(tip, "Finger", 0.09, 0.12, 2.1, 3.1, 2.16, 0.42, SCALE_DARK, 20)
	part(tip, "Finger", 0.08, 0.12, 1.5, 3.9, 2.16, 0.36, SCALE_DARK, 32)
	part(tip, "TipClaw", 0.4, 0.1, 0.1, 4.9, 2.16, -0.06, HORN, -14)
end
-- Legs are tucked up while she flies.
f:both("LegR", "LegL", "Thigh", 0.4, 0.7, 0.56, 0.52, 1.1, 0.8, SCALE, { 40, 0, 0 })
f:both("LegR", "LegL", "Shin", 0.26, 0.6, 0.28, 0.54, 0.72, 1.12, SCALE_DARK, { 62, 0, 0 })
f:both("LegR", "LegL", "Talon", 0.36, 0.12, 0.36, 0.54, 0.56, 1.44, HORN, { 40, 0, 0 })
f:both("ArmR", "ArmL", "Foreleg", 0.24, 0.56, 0.26, 0.5, 1.02, -0.78, SCALE_DARK, { -28, 0, 0 })
f:both("ArmR", "ArmL", "Claws", 0.28, 0.12, 0.26, 0.5, 0.74, -0.96, HORN, { -20, 0, 0 })
-- Tail, with a blade of ember at the end.
f:add("Tail1", "Tail", 0.7, 0.66, 1.3, 0, 1.6, 1.74, SCALE)
f:add("Tail1", "Under", 0.44, 0.16, 1.2, 0, 1.28, 1.74, BELLY)
f:add("Tail1", "Spine", 0.12, 0.36, 0.28, 0, 2.02, 1.6, EMBER, { 32, 0, 0 }, "neon")
f:add("Tail2", "Tail", 0.48, 0.46, 1.2, 0, 1.6, 2.8, SCALE)
f:add("Tail2", "Spine", 0.1, 0.3, 0.24, 0, 1.92, 2.6, EMBER, { 32, 0, 0 }, "neon")
f:add("Tail3", "Tail", 0.3, 0.28, 1.2, 0, 1.6, 3.8, SCALE_DARK)
f:add("Tail3", "Blade", 0.9, 0.1, 0.9, 0, 1.6, 4.5, MEMBRANE, { 0, 45, 0 })
f:add("Tail3", "BladeCore", 0.4, 0.14, 0.4, 0, 1.6, 4.5, EMBER_LIGHT, { 0, 45, 0 }, "neon")

-- beats is how often the wings go down in one loop, and wide how far. The outer half follows a little later.
local function wings(pose, a, wide, lift)
	local flap, late = sin(a), sin(a - 0.9)
	pose.WingR, pose.WingL = { 0, 0, lift + wide * flap }, { 0, 0, -lift - wide * flap }
	pose.TipR, pose.TipL = { 0, 0, wide * 0.7 * late - 6 }, { 0, 0, -wide * 0.7 * late + 6 }
	return pose
end
local function tail(pose, a, wide)
	for index = 1, 3 do
		pose["Tail" .. index] = { 5 * sin(a - index * 0.7), wide * sin(a * 1 - index * 0.8), 0 }
	end
	return pose
end
-- Hovering upright beside Vesna.
f:record("Idle", 1.5, 16, function(t)
	local a = t * 2 * pi
	return tail(wings({
		Body = { 24, 0, 0, 0, -0.16 * sin(a - 0.4), 0 }, Neck1 = { -8 + 2 * sin(a), 0, 0 }, Neck2 = { -12, 0, 0 }, Head = { -10 + 3 * sin(a - 1), 6 * sin(a), 0 }, Jaw = { -4, 0, 0 },
		LegR = { -30, 0, 0 }, LegL = { -30, 0, 0 }, ArmR = { 10, 0, 0 }, ArmL = { 10, 0, 0 },
	}, a, 36, 14), a, 12)
end)
-- Flying fast, stretched out.
f:record("Walk", 0.8, 16, function(t)
	local a = t * 2 * pi
	return tail(wings({
		Body = { -4, 0, 0, 0, -0.2 * sin(a - 0.4), 0 }, Neck1 = { -14, 0, 0 }, Neck2 = { -16, 0, 0 }, Head = { 24, 0, 0 }, Jaw = { -4, 0, 0 },
		LegR = { 12, 0, 0 }, LegL = { 12, 0, 0 }, ArmR = { 30, 0, 0 }, ArmL = { 30, 0, 0 },
	}, a, 42, 8), a, 8)
end)
-- Breathing fire: the head draws back, then shoots forward with the jaws wide open.
f:keys("Attack", 1, 20, {
	Body = { 20, 0, 0 }, Neck1 = { -8, 0, 0 }, Neck2 = { -12, 0, 0 }, Head = { -10, 0, 0 }, Jaw = { -4, 0, 0 },
	LegR = { -30, 0, 0 }, LegL = { -30, 0, 0 }, ArmR = { 10, 0, 0 }, ArmL = { 10, 0, 0 },
}, {
	{ 0, {} },
	{ 0.14, { Body = { 32, 0, 0, 0, 0.1, 0.2 }, Neck1 = { 26, 0, 0 }, Neck2 = { 20, 0, 0 }, Head = { -26, 0, 0 }, Jaw = { -10, 0, 0 } } },
	{ 0.3, { Body = { 8, 0, 0, 0, 0, -0.3 }, Neck1 = { -26, 0, 0 }, Neck2 = { -20, 0, 0 }, Head = { 22, 0, 0 }, Jaw = { -40, 0, 0 } } },
	{ 0.72, { Body = { 8, 0, 0, 0, 0, -0.3 }, Neck1 = { -24, 0, 0 }, Neck2 = { -20, 0, 0 }, Head = { 18, 0, 0 }, Jaw = { -38, 0, 0 } } },
	{ 0.9, {} },
}, function(t)
	return tail(wings({}, t * 2 * pi, 34, 12), t * 2 * pi, 10)
end)
-- The flyby: long, slow beats, jaws open the whole way.
f:record("Ultimate", 2.6, 20, function(t)
	local a = t * 4 * pi
	return tail(wings({
		Body = { -2, 0, 0, 0, -0.2 * sin(a - 0.4), 0 }, Neck1 = { -20, 0, 0 }, Neck2 = { -20, 3 * sin(a / 2), 0 }, Head = { -14, 6 * sin(a / 2), 0 }, Jaw = { -36, 0, 0 },
		LegR = { 14, 0, 0 }, LegL = { 14, 0, 0 }, ArmR = { 34, 0, 0 }, ArmL = { 34, 0, 0 },
	}, a, 26, 8), a / 2, 9)
end)

fs.writeFile("assets/Dragon.rbxm", roblox.serializeModel({ f:finish(3.4) }))
print("wrote assets/Dragon.rbxm")
