-- Builds the melee companions out of smooth blocks and saves them to assets/Fighters.rbxm.
-- Run from the project folder:  lune run tests/build-fighters.luau
-- Weapons are built pointing down the right arm, so raising the arm aims them. The part named "Edge" leaves the
-- trail when a fighter swings.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Character = require("./character")
local Figure = require("./figure")
local Moves = require("./moves")

local hex = Character.hex
local sin, pi = math.sin, math.pi
local INK, WHITE = hex("1d1820"), hex("ffffff")
local figure, face, calm, with = Figure.new, Figure.face, Figure.calm, Figure.with
local chop, thrust, punches = Moves.chop, Moves.thrust, Moves.punches
local SHOULDER, LOWERED, UPRIGHT, GUARD = Figure.SHOULDER, Figure.LOWERED, Figure.UPRIGHT, Figure.GUARD
local fighters = {}

-- Corvin: a keeper of graves. Charcoal coat, silver trim, raven collar, violet ghost light, moon axe. ---------
do
	local COAT, COAT_LIGHT, SILVER, SILVER_DARK = hex("2b2a35"), hex("41404f"), hex("c9ced8"), hex("858c9a")
	local GHOST, HAIR, HAIR_LIGHT, BONE = hex("b07cff"), hex("8a3a26"), hex("b4532f"), hex("e6dcc8")
	local f = figure("Corvin", {
		legs = hex("1c1b24"), boots = hex("232129"), metal = SILVER, body = hex("ded9d2"), waist = COAT, sleeve = COAT, fore = COAT_LIGHT,
		hand = hex("1c1b24"), skin = hex("efc8ab"), shade = hex("d9a98a"),
	}, 1.1)
	-- Aloof: half-closed eyes, a long nose and a thin frown.
	face(f, {
		skin = hex("efc8ab"), shade = hex("d3a184"), iris = hex("8a5fd0"), brow = HAIR, eye = { 0.3, 0.2, 0.29, 0, 4 }, lid = 0.34, lash = "thin",
		brows = { 0.36, 0.07, 6, -0.06 }, nose = "long", mouth = "frown", mouthWidth = 0.16, lip = hex("9c5a4c"), chin = { 0.72, 0.12 },
	})
	f:add("Head", "HairTop", 1.34, 0.42, 1.22, 0, 5.92, 0.06, HAIR)
	f:add("Head", "HairBack", 1.34, 0.95, 0.34, 0, 5.52, 0.56, HAIR)
	f:both("Head", "Head", "HairSide", 0.16, 0.66, 0.8, 0.66, 5.62, 0.18, HAIR)
	f:add("Head", "Swept", 0.8, 0.34, 0.34, 0.26, 5.98, -0.56, HAIR_LIGHT, { -18, 0, -14 })
	f:add("Head", "Swept", 0.52, 0.3, 0.3, -0.38, 5.92, -0.56, HAIR, { -14, 0, 24 })
	f:add("Head", "Swept", 0.9, 0.3, 0.7, 0.12, 6.2, -0.1, HAIR_LIGHT, { 12, 0, -8 })
	-- A bone circlet with uneven antler points instead of a crown.
	f:add("Head", "Circlet", 1.44, 0.12, 1.34, 0, 5.8, 0.05, BONE)
	for _, tine in { { -0.62, 0.7, 24 }, { -0.36, 0.95, 10 }, { 0.38, 0.8, -12 }, { 0.64, 1.1, -26 } } do
		f:add("Head", "Tine", 0.13, tine[2], 0.13, tine[1], 6.1 + tine[2] / 2, 0.16, BONE, { 8, 0, tine[3] })
	end
	f:add("Head", "Tine", 0.1, 0.42, 0.1, 0.92, 6.72, 0.2, BONE, { 0, 0, -70 })
	f:add("Head", "Tine", 0.1, 0.36, 0.1, -0.78, 6.42, 0.2, BONE, { 0, 0, 66 })
	-- Raven feathers over the shoulders.
	for index = -3, 3 do
		f:add("Chest", "Feather", 0.34, 0.62, 0.2, index * 0.29, 4.62 - math.abs(index) * 0.05, 0.42, if index % 2 == 0 then hex("15141c") else hex("2e2b3c"), { -24, 0, -index * 9 })
	end
	f:both("Chest", "Chest", "Feather", 0.5, 0.26, 0.86, 0.86, 4.55, 0.04, hex("15141c"), { 0, 0, -16 })
	f:both("Chest", "Chest", "Feather", 0.4, 0.22, 0.6, 1.1, 4.42, 0.04, hex("2e2b3c"), { 0, 0, -30 })
	f:both("Chest", "Chest", "Lapel", 0.4, 1.3, 0.14, 0.52, 3.86, -0.42, COAT, { 0, 0, -5 })
	f:both("Chest", "Chest", "LapelEdge", 0.07, 1.3, 0.16, 0.32, 3.86, -0.44, SILVER, { 0, 0, -5 })
	f:both("Chest", "Chest", "CoatSide", 0.16, 1.2, 0.86, 0.68, 3.85, 0, COAT)
	f:add("Chest", "Chain", 0.95, 0.06, 0.06, 0, 4.16, -0.5, SILVER, { 0, 0, 6 })
	f:add("Chest", "Clasp", 0.24, 0.24, 0.08, -0.42, 4.2, -0.52, SILVER, { 0, 0, 45 })
	f:add("Chest", "ClaspGem", 0.12, 0.12, 0.08, -0.42, 4.2, -0.56, GHOST, { 0, 0, 45 }, "neon")
	f:add("Body", "Belt", 1.3, 0.2, 0.86, 0, 3.14, 0, hex("4a3328"))
	f:add("Body", "Buckle", 0.34, 0.34, 0.1, 0, 3.14, -0.44, SILVER)
	f:add("Body", "Lantern", 0.3, 0.4, 0.3, -0.76, 2.72, -0.12, SILVER_DARK)
	f:add("Body", "LanternLight", 0.2, 0.26, 0.34, -0.76, 2.72, -0.12, GHOST, nil, "neon")
	f:both("LegR", "LegL", "Stripe", 0.06, 1.3, 0.3, f.leg + 0.31, 2.2, 0, SILVER_DARK)
	f:both("ShinR", "ShinL", "Guard", 0.5, 0.7, 0.14, f.leg, 1.2, -0.36, SILVER, { -6, 0, 0 })
	f:both("ForeR", "ForeL", "Cuff", 0.6, 0.24, 0.62, f.arm, 3.02, 0, SILVER)
	f:both("ArmR", "ArmL", "Band", 0.52, 0.12, 0.56, f.arm, 3.7, 0, SILVER_DARK)
	f:add("Cape1", "Coat", 1.34, 1.5, 0.14, 0, 3.62, 0.56, COAT, { -5, 0, 0 })
	f:both("Cape2", "Cape2", "CoatTail", 0.62, 1.9, 0.12, 0.36, 2.0, 0.74, COAT, { -5, 0, 5 })
	f:both("Cape2", "Cape2", "CoatLining", 0.54, 1.8, 0.06, 0.36, 2.02, 0.66, hex("5a3a8a"), { -5, 0, 5 })
	f:both("Cape2", "Cape2", "CoatHem", 0.68, 0.14, 0.18, 0.44, 1.06, 0.83, SILVER, { -5, 0, 5 })
	-- The axe: a dark haft and one huge half-moon blade, open in the middle, with ghost light along the edge.
	local x = f.arm
	f:add("Weapon", "Haft", 0.2, 5.6, 0.2, x, 1.5, 0, hex("3a2a2a"))
	f:add("Weapon", "Grip", 0.26, 0.9, 0.26, x, 2.76, 0, hex("5a3a8a"))
	f:add("Weapon", "Pommel", 0.36, 0.32, 0.36, x, 4.36, 0, SILVER, { 0, 45, 0 })
	f:add("Weapon", "Socket", 0.4, 1.0, 0.44, x, -0.6, 0, SILVER_DARK)
	f:add("Weapon", "SocketGem", 0.44, 0.3, 0.3, x, -0.6, 0, GHOST, { 45, 0, 0 }, "neon")
	f:add("Weapon", "Spike", 0.16, 0.8, 0.24, x, -1.5, 0, SILVER)
	for step = -3, 3 do
		local angle = math.rad(step * 26)
		local out, along = math.cos(angle), sin(angle)
		local thick = 0.86 - math.abs(step) * 0.17
		f:add("Weapon", "Blade", 0.17, 0.84, thick, x, -0.6 - along * 1.62, 0.1 - out * (1.72 - thick / 2), SILVER, { -math.deg(angle), 0, 0 })
		f:add("Weapon", if step == 0 then "Edge" else "EdgeLight", 0.1, 0.82, 0.13, x, -0.6 - along * 1.74, 0.1 - out * 1.8, GHOST, { -math.deg(angle), 0, 0 }, "neon")
	end
	f:add("Weapon", "Brace", 0.13, 0.16, 1.0, x, -0.2, -0.56, SILVER_DARK, { 26, 0, 0 })
	f:add("Weapon", "Brace", 0.13, 0.16, 1.0, x, -1.0, -0.56, SILVER_DARK, { -26, 0, 0 })
	f:add("Weapon", "Hook", 0.14, 0.3, 0.7, x, -0.5, 0.5, SILVER, { 16, 0, 0 })
	f:add("Weapon", "Hook", 0.12, 0.5, 0.22, x, -0.8, 0.84, SILVER, { -20, 0, 0 })
	-- A ghostly chain hangs from the end of the haft.
	for step = 0, 5 do
		f:add("Weapon", "Chain", if step % 2 == 0 then 0.08 else 0.2, 0.26, if step % 2 == 0 then 0.2 else 0.08, x, 4.5 - step * 0.2, 0.26 + step * 0.1, GHOST, { -26, 0, 0 }, "neon")
	end
	Figure.turnWeapon(f)
	calm(f, SHOULDER, -10)
	chop(f)
	table.insert(fighters, f:finish(7.4))
end

-- Rosalind: a rose knight. Silver plate, crimson roses, long copper hair, needle rapier. ---------------------
do
	local PLATE, PLATE_DARK, CRIMSON, CRIMSON_DARK = hex("dfe4ec"), hex("a3adbd"), hex("c22f45"), hex("8a1f36")
	local HAIR, HAIR_LIGHT, HAIR_DARK, ROSE = hex("d0692c"), hex("ee9348"), hex("9c4620"), hex("e8485e")
	local f = figure("Rosalind", {
		legs = hex("f0ebe4"), boots = PLATE, metal = CRIMSON, body = PLATE, waist = CRIMSON_DARK, sleeve = hex("f0ebe4"), fore = PLATE,
		hand = PLATE_DARK, skin = hex("f9d6bd"), shade = hex("e8b597"),
	}, 1)
	-- Proud: wide winged eyes, high brows and a sure smile.
	face(f, {
		skin = hex("f9d6bd"), shade = hex("ecb99b"), iris = hex("3f8f5a"), brow = HAIR_DARK, eye = { 0.32, 0.31, 0.3, 0.02, 7 }, lash = "wing",
		brows = { 0.32, 0.055, 16, 0.07 }, nose = "small", mouth = "lips", mouthWidth = 0.18, lip = hex("b8404e"), lipLight = hex("d9646e"), chin = { 0.56, 0.08 }, soft = true,
	})
	f:add("Head", "HairCap", 1.4, 0.56, 1.26, 0, 5.84, 0.08, HAIR)
	f:add("Head", "HairBack", 1.42, 1.3, 0.4, 0, 5.3, 0.6, HAIR_DARK)
	f:both("Head", "Head", "HairSide", 0.2, 1.1, 0.72, 0.68, 5.3, 0.22, HAIR)
	f:both("Head", "Head", "Fringe", 0.56, 0.4, 0.16, 0.34, 5.74, -0.6, HAIR_LIGHT, { 0, 0, 22 })
	f:both("Head", "Head", "Lock", 0.22, 1.25, 0.24, 0.68, 4.86, -0.4, HAIR, { 3, 0, 5 })
	f:both("Head", "Head", "LockTip", 0.17, 0.7, 0.18, 0.76, 4.0, -0.42, HAIR_LIGHT, { -3, 0, 10 })
	for _, strand in { { -0.5, 0.56, 1.7, -7, HAIR }, { 0.5, 0.56, 1.8, 7, HAIR }, { 0, 0.5, 1.8, 0, HAIR_LIGHT }, { -0.9, 0.3, 1.4, -16, HAIR_DARK }, { 0.9, 0.3, 1.5, 16, HAIR_DARK } } do
		f:add("Hair1", "Strand", strand[2], strand[3], 0.34, strand[1], 4.62, 0.88 + strand[2] * 0.2, strand[5], { -7, 0, strand[4] })
	end
	for _, strand in { { -0.62, 0.5, 1.8, -12, HAIR }, { 0.62, 0.5, 1.7, 12, HAIR }, { 0.02, 0.44, 2.1, 2, HAIR_LIGHT }, { -1.15, 0.26, 1.2, -26, HAIR_LIGHT }, { 1.15, 0.26, 1.1, 26, HAIR_LIGHT } } do
		f:add("Hair2", "Strand", strand[2], strand[3], 0.28, strand[1], 3.1, 1.06, strand[5], { -8, 0, strand[4] })
	end
	-- A briar halo behind the head: thorns around a ring of short bars.
	for step = 0, 7 do
		local angle = step / 8 * 2 * pi
		local cx, cy = math.cos(angle), sin(angle)
		f:add("Head", "Halo", 0.94, 0.1, 0.1, cx * 1.16, 5.9 + cy * 1.16, 0.98, PLATE_DARK, { 0, 0, math.deg(angle) + 90 })
		f:add("Head", "Thorn", 0.09, if step % 2 == 0 then 0.6 else 0.36, 0.09, cx * 1.4, 5.9 + cy * 1.4, 0.98, CRIMSON, { 0, 0, math.deg(angle) - 72 })
	end
	f:both("Head", "Head", "Earring", 0.1, 0.24, 0.1, 0.66, 4.82, -0.14, CRIMSON)
	-- Roses: a bud inside turned petals.
	local function rose(joint, x, y, z, size)
		f:add(joint, "Petal", size, size, size * 0.4, x, y, z, CRIMSON, { 0, 0, 0 })
		f:add(joint, "Petal", size, size, size * 0.42, x, y, z, ROSE, { 0, 0, 45 })
		f:add(joint, "Petal", size * 0.6, size * 0.6, size * 0.56, x, y, z, CRIMSON_DARK, { 0, 0, 20 })
		f:add(joint, "Bud", size * 0.3, size * 0.3, size * 0.68, x, y, z, hex("ffb0b8"), { 0, 0, 45 })
	end
	rose("Chest", -0.92, 4.5, -0.4, 0.62)
	rose("Chest", -0.52, 4.66, -0.46, 0.38)
	rose("Head", 0.62, 6.02, -0.5, 0.42)
	f:both("ArmR", "ArmL", "Pauldron", 0.7, 0.36, 0.74, f.arm * 1.06, 4.42, 0, PLATE, { 0, 0, -14 })
	f:both("ArmR", "ArmL", "PauldronTrim", 0.74, 0.1, 0.78, f.arm * 1.12, 4.24, 0, CRIMSON, { 0, 0, -14 })
	f:add("Chest", "Gorget", 0.72, 0.24, 0.6, 0, 4.56, 0, PLATE_DARK)
	f:add("Chest", "Breastplate", 1.06, 0.62, 0.16, 0, 4.12, -0.42, PLATE)
	f:add("Chest", "PlateLine", 0.1, 0.92, 0.1, 0, 3.96, -0.48, CRIMSON)
	f:add("Chest", "Gem", 0.2, 0.2, 0.1, 0, 4.42, -0.5, ROSE, { 0, 0, 45 }, "neon")
	f:add("Body", "Belt", 1.18, 0.18, 0.8, 0, 3.16, 0, hex("6b3a2a"), { 0, 0, 4 })
	f:add("Body", "Buckle", 0.26, 0.26, 0.1, 0, 3.16, -0.42, PLATE, { 0, 0, 45 })
	-- A tunic split at the front, longer at the sides.
	f:both("Body", "Body", "Tunic", 0.56, 0.86, 0.14, 0.34, 2.66, -0.4, CRIMSON, { 6, 0, 6 })
	f:both("Body", "Body", "TunicSide", 0.16, 1.2, 0.72, 0.64, 2.5, 0, CRIMSON, { 0, 0, 8 })
	f:both("Body", "Body", "TunicHem", 0.2, 0.1, 0.76, 0.72, 1.92, 0, PLATE, { 0, 0, 8 })
	f:add("Cape2", "TunicBack", 1.1, 1.8, 0.12, 0, 2.05, 0.6, CRIMSON, { -5, 0, 0 })
	f:add("Cape2", "TunicBackHem", 1.16, 0.12, 0.18, 0, 1.15, 0.68, PLATE, { -5, 0, 0 })
	f:both("ShinR", "ShinL", "Knee", 0.5, 0.46, 0.26, f.leg, 1.62, -0.3, PLATE, { -12, 0, 0 })
	f:both("ShinR", "ShinL", "KneeTrim", 0.54, 0.08, 0.3, f.leg, 1.42, -0.3, CRIMSON, { -12, 0, 0 })
	f:both("ForeR", "ForeL", "Gauntlet", 0.56, 0.36, 0.58, f.arm, 3.36, 0, PLATE_DARK)
	f:both("ForeR", "ForeL", "GauntletGem", 0.14, 0.2, 0.1, f.arm, 3.3, -0.3, ROSE)
	local x = f.arm
	f:add("Weapon", "Grip", 0.16, 0.74, 0.16, x, 2.82, 0, CRIMSON_DARK)
	f:add("Weapon", "Pommel", 0.26, 0.26, 0.26, x, 3.28, 0, PLATE, { 45, 0, 45 })
	-- A swept hilt: a rose at the hand, a curved knuckle bow and a thorned crossguard.
	f:add("Weapon", "Guard", 1.2, 0.11, 0.13, x, 2.4, 0, PLATE, { 0, 0, 12 })
	f:add("Weapon", "GuardThorn", 0.09, 0.36, 0.09, x + 0.56, 2.38, 0, PLATE, { 0, 0, 30 })
	f:add("Weapon", "GuardThorn", 0.09, 0.36, 0.09, x - 0.56, 2.42, 0, PLATE, { 0, 0, 30 })
	f:add("Weapon", "Bow", 0.1, 0.8, 0.1, x, 2.84, -0.38, PLATE_DARK, { 8, 0, 0 })
	f:add("Weapon", "Bow", 0.1, 0.1, 0.42, x, 3.24, -0.2, PLATE_DARK, { 20, 0, 0 })
	for step = 0, 2 do
		f:add("Weapon", "GuardRose", 0.62 - step * 0.12, 0.13, 0.62 - step * 0.12, x, 2.38 - step * 0.1, 0, if step % 2 == 0 then CRIMSON else ROSE, { 0, step * 30, 0 })
	end
	f:add("Weapon", "Needle", 0.17, 1.5, 0.17, x, 1.4, 0, PLATE, { 0, 45, 0 })
	f:add("Weapon", "Needle", 0.13, 1.6, 0.13, x, -0.1, 0, PLATE, { 0, 45, 0 })
	f:add("Weapon", "Edge", 0.09, 3.2, 0.09, x, -0.5, -0.05, hex("ffd6d2"), { 0, 45, 0 }, "neon")
	f:add("Weapon", "Vine", 0.24, 0.08, 0.24, x, 1.9, 0, CRIMSON_DARK, { 14, 0, 0 })
	f:add("Weapon", "Vine", 0.22, 0.07, 0.22, x, 1.5, 0, CRIMSON_DARK, { -14, 0, 0 })
	calm(f, LOWERED, 14)
	thrust(f)
	table.insert(fighters, f:finish(7.4))
end

-- Nyra: a siege breaker. Midnight ponytail with ember tips, bronze plate, ember-edged greatsword. -----------------
do
	local BRONZE, BRONZE_DARK, CLOTH, CLOTH_LIGHT = hex("b5793f"), hex("6e4527"), hex("332a3a"), hex("4d3f55")
	local EMBER, RUST, HAIR, HAIR_LIGHT = hex("ff8a2e"), hex("c4552a"), hex("26304f"), hex("3f5080")
	local f = figure("Nyra", {
		legs = CLOTH, boots = BRONZE_DARK, metal = BRONZE, body = CLOTH, waist = BRONZE_DARK, sleeve = CLOTH_LIGHT, fore = BRONZE,
		hand = BRONZE_DARK, skin = hex("d9a27c"), shade = hex("b98059"),
	}, 1.02)
	-- Fierce: sharp slanted eyes, low thick brows, war paint and a set jaw.
	face(f, {
		skin = hex("d9a27c"), shade = hex("b98059"), iris = hex("f0a030"), brow = HAIR, eye = { 0.34, 0.2, 0.31, 0.01, 17 }, lash = "long",
		brows = { 0.36, 0.1, 24, -0.05 }, nose = "small", mouth = "line", mouthWidth = 0.22, lip = hex("8a3d34"), chin = { 0.8, 0.07 }, soft = true,
	})
	f:both("Head", "Head", "Paint", 0.24, 0.05, 0.03, 0.44, 5.0, -0.565, RUST, { 0, 0, -10 })
	f:add("Head", "HairCap", 1.36, 0.56, 1.24, 0, 5.84, 0.08, HAIR)
	f:add("Head", "HairBack", 1.34, 0.9, 0.3, 0, 5.52, 0.6, HAIR)
	f:both("Head", "Head", "HairSide", 0.16, 0.8, 0.6, 0.66, 5.5, 0.26, HAIR)
	f:add("Head", "Fringe", 0.84, 0.44, 0.18, -0.2, 5.72, -0.6, HAIR_LIGHT, { 0, 0, -16 })
	f:add("Head", "Fringe", 0.42, 0.34, 0.16, 0.44, 5.76, -0.6, HAIR, { 0, 0, 24 })
	f:add("Head", "Lock", 0.2, 0.86, 0.22, -0.68, 5.02, -0.42, HAIR_LIGHT, { 0, 0, -4 })
	f:add("Head", "Band", 0.66, 0.3, 0.66, 0, 6.24, 0.36, BRONZE, { -30, 0, 0 })
	f:both("Head", "Head", "BandSpike", 0.12, 0.42, 0.12, 0.3, 6.42, 0.18, BRONZE, { -10, 0, -24 })
	-- The ponytail springs up from the band before it falls.
	f:add("Head", "Tail", 0.66, 0.66, 0.62, 0, 6.56, 0.62, HAIR, { -30, 0, 0 })
	f:add("Head", "Tail", 0.86, 0.62, 0.7, 0, 6.48, 1.06, HAIR_LIGHT, { 24, 0, 0 })
	f:add("Hair1", "Tail", 0.92, 1.5, 0.56, 0, 5.6, 1.32, HAIR, { -4, 0, 0 })
	f:add("Hair1", "Tail", 0.4, 1.4, 0.4, -0.52, 5.4, 1.34, HAIR_LIGHT, { -4, 0, -10 })
	f:add("Hair1", "Tail", 0.4, 1.5, 0.4, 0.52, 5.3, 1.34, HAIR, { -4, 0, 10 })
	f:add("Hair2", "Tail", 0.7, 1.5, 0.44, 0, 4.2, 1.42, HAIR, { -4, 0, 3 })
	f:add("Hair2", "Tail", 0.34, 1.3, 0.34, -0.5, 4.2, 1.42, RUST, { -4, 0, -8 })
	f:add("Hair2", "TailTip", 0.44, 0.9, 0.32, 0.12, 3.2, 1.46, EMBER, { -4, 0, 6 })
	f:add("Hair2", "TailTip", 0.24, 0.7, 0.24, 0.48, 3.8, 1.42, EMBER, { -4, 0, 14 })
	f:add("Chest", "Collar", 0.76, 0.34, 0.66, 0, 4.58, 0, BRONZE_DARK)
	f:add("Chest", "Breastplate", 1.14, 0.7, 0.18, 0, 4.1, -0.42, BRONZE)
	f:both("Chest", "Chest", "PlateRidge", 0.5, 0.1, 0.12, 0.26, 4.0, -0.52, BRONZE_DARK, { 0, 0, 20 })
	f:add("Chest", "Core", 0.22, 0.22, 0.1, 0, 4.2, -0.53, EMBER, { 0, 0, 45 }, "neon")
	-- One great pauldron on the sword arm, a small one on the other.
	f:add("ArmR", "Pauldron", 0.92, 0.46, 0.96, f.arm * 1.1, 4.5, 0, BRONZE, { 0, 0, -16 })
	f:add("ArmR", "Pauldron", 0.8, 0.3, 0.86, f.arm * 1.24, 4.16, 0, BRONZE_DARK, { 0, 0, -16 })
	f:add("ArmR", "PauldronSpike", 0.16, 0.6, 0.16, f.arm * 1.32, 4.92, 0, BRONZE_DARK, { 0, 0, -34 })
	f:add("ArmR", "PauldronSpike", 0.14, 0.44, 0.14, f.arm * 1.02, 4.94, 0, BRONZE_DARK, { 0, 0, -14 })
	f:add("ArmL", "Pauldron", 0.6, 0.3, 0.64, -f.arm * 1.04, 4.44, 0, BRONZE, { 0, 0, 12 })
	f:both("ForeR", "ForeL", "Vambrace", 0.54, 0.16, 0.56, f.arm, 3.46, 0, BRONZE_DARK)
	f:add("Body", "Belt", 1.24, 0.2, 0.84, 0, 3.14, 0, BRONZE_DARK)
	f:add("Body", "Buckle", 0.4, 0.34, 0.1, 0, 3.12, -0.44, BRONZE)
	-- Skirt plates like petals, rust red with a dark lining.
	f:both("Body", "Body", "Petal", 0.52, 0.95, 0.12, 0.42, 2.56, -0.42, RUST, { 12, 0, 12 })
	f:both("Body", "Body", "PetalSide", 0.14, 1.3, 0.66, 0.74, 2.44, 0.02, RUST, { 0, 0, 16 })
	f:both("Body", "Body", "PetalPlate", 0.2, 0.5, 0.5, 0.72, 2.84, 0, BRONZE, { 0, 0, 16 })
	f:both("Cape2", "Cape2", "PetalBack", 0.6, 2.0, 0.12, 0.36, 2.0, 0.66, CLOTH_LIGHT, { -8, 0, 8 })
	f:add("Cape2", "PetalBack", 0.5, 1.7, 0.12, 0, 2.1, 0.76, RUST, { -8, 0, 0 })
	f:both("ShinR", "ShinL", "Greave", 0.52, 0.86, 0.16, f.leg, 1.15, -0.34, BRONZE, { -5, 0, 0 })
	f:both("ShinR", "ShinL", "Knee", 0.44, 0.34, 0.24, f.leg, 1.66, -0.34, BRONZE, { -20, 0, 0 })
	local x = f.arm
	f:add("Weapon", "Grip", 0.22, 1.5, 0.22, x, 3.0, 0, CLOTH)
	f:add("Weapon", "Pommel", 0.4, 0.34, 0.34, x, 3.86, 0, BRONZE, { 0, 45, 0 })
	f:add("Weapon", "PommelGem", 0.44, 0.16, 0.16, x, 3.86, 0, EMBER, { 45, 0, 0 }, "neon")
	-- Wing-shaped guard, then a single-edged blade that widens towards a slanted tip.
	f:add("Weapon", "Guard", 0.34, 0.4, 0.6, x, 2.16, 0, BRONZE)
	for _, side in { 1, -1 } do
		f:add("Weapon", "GuardWing", 0.22, 0.24, 0.86, x, 2.06, side * 0.62, BRONZE, { side * 18, 0, 0 })
		f:add("Weapon", "GuardWing", 0.18, 0.18, 0.6, x, 1.78, side * 0.86, BRONZE_DARK, { side * 40, 0, 0 })
	end
	f:add("Weapon", "Blade", 0.2, 1.3, 0.72, x, 1.4, 0.04, hex("3d3f4c"))
	f:add("Weapon", "Blade", 0.19, 1.9, 0.9, x, -0.1, 0, hex("3d3f4c"))
	f:add("Weapon", "Blade", 0.18, 1.2, 1.06, x, -1.5, -0.04, hex("3d3f4c"))
	f:add("Weapon", "Tip", 0.17, 0.75, 0.75, x, -2.1, -0.04, hex("3d3f4c"), { 45, 0, 0 })
	f:add("Weapon", "Spine", 0.23, 3.6, 0.14, x, 0.0, 0.42, BRONZE_DARK)
	f:add("Weapon", "Fuller", 0.25, 2.6, 0.14, x, 0.2, 0.1, EMBER, nil, "neon")
	f:add("Weapon", "EdgeLight", 0.11, 1.3, 0.12, x, 1.4, -0.36, EMBER, nil, "neon")
	f:add("Weapon", "Edge", 0.11, 1.9, 0.14, x, -0.1, -0.5, EMBER, nil, "neon")
	f:add("Weapon", "EdgeLight", 0.11, 1.2, 0.14, x, -1.5, -0.62, EMBER, nil, "neon")
	f:add("Weapon", "EdgeTip", 0.11, 0.78, 0.12, x, -2.4, -0.35, EMBER, { -45, 0, 0 }, "neon")
	Figure.turnWeapon(f)
	calm(f, SHOULDER, -10)
	Moves.cleave(f)
	table.insert(fighters, f:finish(7.3))
end

-- Ryo: a blindfolded brawler. White hair, indigo and cream robes, a storm serpent coiled around him. -------------
do
	local INDIGO, INDIGO_DARK, CREAM, STEEL = hex("3a4a8a"), hex("26315f"), hex("ece4d2"), hex("9aa6b8")
	local STORM, STORM_LIGHT, HAIR, HAIR_SHADE, CORAL = hex("48b8ff"), hex("a8e4ff"), hex("eef1f6"), hex("bcc6d6"), hex("d9634a")
	local f = figure("Ryo", {
		legs = CREAM, boots = INDIGO_DARK, metal = STEEL, body = INDIGO, waist = CREAM, sleeve = hex("e2b18c"), fore = hex("f2ead8"),
		hand = hex("e2b18c"), skin = hex("e8b892"), shade = hex("c99670"),
	}, 1.12)
	-- A coral blindfold with a stitched eye and two loose ends.
	f:add("Head", "Blindfold", 1.3, 0.3, 1.18, 0, 5.24, 0, CORAL)
	f:add("Head", "Stitch", 0.5, 0.05, 0.05, 0, 5.24, -0.6, CREAM)
	f:add("Head", "Stitch", 0.2, 0.2, 0.05, 0, 5.24, -0.6, CREAM, { 0, 0, 45 })
	f:add("Hair1", "BlindfoldEnd", 0.2, 1.5, 0.08, -0.16, 4.6, 0.8, CORAL, { -10, 0, -8 })
	f:add("Hair1", "BlindfoldEnd", 0.2, 1.2, 0.08, 0.2, 4.7, 0.8, CORAL, { -8, 0, 10 })
	-- Cocky: raised brows over the blindfold and a wide grin.
	face(f, {
		skin = hex("e8b892"), shade = hex("cf9a74"), brow = HAIR_SHADE, brows = { 0.34, 0.1, -10, 0.04 },
		nose = "button", mouth = "grin", mouthWidth = 0.3, lip = hex("8a4438"), chin = { 0.9, 0.08 },
	})
	f:add("Head", "HairCap", 1.34, 0.4, 1.22, 0, 5.94, 0.06, HAIR)
	f:add("Head", "HairBack", 1.32, 0.6, 0.3, 0, 5.72, 0.58, HAIR_SHADE)
	f:both("Head", "Head", "HairSide", 0.14, 0.4, 0.7, 0.66, 5.74, 0.14, HAIR_SHADE)
	for _, tuft in { { -0.44, 6.18, -0.34, 26, -20 }, { -0.1, 6.3, -0.42, 6, -30 }, { 0.3, 6.2, -0.4, -22, -22 }, { 0.5, 6.18, 0.1, -36, 6 }, { -0.5, 6.18, 0.16, 38, 10 }, { 0.04, 6.32, 0.3, 4, 26 } } do
		f:add("Head", "Tuft", 0.42, 0.56, 0.36, tuft[1], tuft[2], tuft[3], if tuft[3] < 0 then HAIR else HAIR_SHADE, { tuft[5], 0, tuft[4] })
	end
	f:both("Head", "Head", "Fringe", 0.36, 0.36, 0.14, 0.3, 5.74, -0.6, HAIR, { 0, 0, -16 })
	-- A sleeveless jacket crossed at the front, a wide sash and long split robes.
	f:add("Chest", "Cross", 0.22, 1.36, 0.1, 0.12, 4.0, -0.46, CREAM, { 0, 0, -28 })
	f:add("Chest", "Cross", 0.22, 0.9, 0.12, -0.28, 4.2, -0.46, CREAM, { 0, 0, 30 })
	f:both("Chest", "Chest", "Shoulder", 0.46, 0.2, 0.86, 0.78, 4.5, 0, INDIGO, { 0, 0, -10 })
	f:both("Chest", "Chest", "ShoulderTrim", 0.5, 0.08, 0.9, 0.82, 4.4, 0, CORAL, { 0, 0, -10 })
	f:add("Body", "Sash", 1.34, 0.42, 0.92, 0, 3.2, 0, CORAL)
	f:add("Body", "SashCord", 1.38, 0.1, 0.96, 0, 3.2, 0, CREAM)
	f:add("Body", "SashEnd", 0.22, 1.2, 0.1, -0.5, 2.4, -0.5, CORAL, { 5, 0, -6 })
	f:add("Body", "SashEnd", 0.2, 0.9, 0.1, -0.26, 2.54, -0.52, CREAM, { 6, 0, 5 })
	f:both("Body", "Body", "Robe", 0.14, 1.7, 0.8, 0.76, 2.2, 0.06, INDIGO, { 0, 0, 8 })
	f:both("Body", "Body", "RobeHem", 0.18, 0.12, 0.84, 0.87, 1.4, 0.06, CREAM, { 0, 0, 8 })
	f:add("Cape2", "RobeBack", 1.3, 2.1, 0.12, 0, 2.0, 0.62, INDIGO, { -6, 0, 0 })
	f:add("Cape2", "RobeBackHem", 1.36, 0.14, 0.18, 0, 0.98, 0.72, CREAM, { -6, 0, 0 })
	f:both("LegR", "LegL", "Trouser", 0.76, 0.9, 0.78, f.leg, 1.96, 0, CREAM)
	f:both("ShinR", "ShinL", "Wrap", 0.68, 0.14, 0.72, f.leg, 1.4, 0, CORAL)
	f:both("ShinR", "ShinL", "Wrap", 0.66, 0.1, 0.7, f.leg, 1.1, 0, CREAM)
	-- Bare fists in wrapped cloth. The serpent is his weapon, so the light starts at his knuckles.
	f:both("ForeR", "ForeL", "Bracer", 0.52, 0.46, 0.54, f.arm, 3.22, 0, INDIGO_DARK)
	f:both("ForeR", "ForeL", "BracerTrim", 0.56, 0.08, 0.58, f.arm, 3.46, 0, STEEL)
	f:both("ForeR", "ForeL", "BracerTrim", 0.56, 0.08, 0.58, f.arm, 3.0, 0, STEEL)
	f:both("ForeR", "ForeL", "Fist", 0.44, 0.4, 0.46, f.arm, 2.74, 0, hex("e2b18c"))
	f:both("ForeR", "ForeL", "FistWrap", 0.47, 0.14, 0.49, f.arm, 2.78, 0, CORAL)
	f:add("Weapon", "Edge", 0.36, 0.1, 0.4, f.arm, 2.5, 0, STORM, nil, "neon")
	f:add("ForeL", "Glow", 0.36, 0.1, 0.4, -f.arm, 2.5, 0, STORM, nil, "neon")
	-- The serpent: short blocks along a rising coil, on the back joint so it sways, with a horned head over one shoulder.
	local last
	for step = 0, 15 do
		local t = step / 15
		local angle = 5 - t * 5.25
		local radius = 1.62 - 0.24 * t
		local x, y, z = math.cos(angle) * radius, 1.5 + t * 4.1, 0.2 + sin(angle) * radius
		local size = 0.2 + 0.16 * sin(t * pi) + 0.08 * t
		f:add("Cape1", "Serpent", size, size, 0.74, x, y, z, if step % 2 == 0 then STORM else STORM_LIGHT, { 0, -math.deg(angle), 0 }, "neon")
		last = { x, y, z }
	end
	local hx, hy, hz = last[1], last[2] + 0.3, last[3] - 0.5
	-- Its head: an open jaw, swept horns, a mane and two whiskers.
	local function serpent(name, sx, sy, sz, x, y, z, color, turn, look)
		f:add("Cape1", name, sx, sy, sz, hx + x, hy + y, hz + z, color, turn, look)
	end
	serpent("SerpentHead", 0.62, 0.5, 0.7, 0, 0.1, 0, STORM_LIGHT, { -8, 20, 0 }, "neon")
	serpent("SerpentSnout", 0.42, 0.22, 0.56, -0.18, 0.12, -0.54, STORM, { -8, 20, 0 }, "neon")
	serpent("SerpentJaw", 0.36, 0.14, 0.5, -0.15, -0.16, -0.46, STORM, { 14, 20, 0 }, "neon")
	serpent("SerpentTooth", 0.34, 0.09, 0.06, -0.26, -0.01, -0.76, WHITE, { 0, 20, 0 })
	serpent("SerpentEye", 0.66, 0.1, 0.14, -0.05, 0.2, -0.18, INK, { -8, 20, 0 })
	for _, side in { 1, -1 } do
		serpent("SerpentHorn", 0.1, 0.66, 0.1, side * 0.2 + 0.08, 0.56, 0.4, WHITE, { 50, 0, side * -14 })
		serpent("SerpentMane", 0.12, 0.36, 0.5, side * 0.36 + 0.06, 0.12, 0.34, STORM, { 20, side * 24, 0 }, "neon")
		serpent("SerpentWhisker", 0.05, 0.05, 0.8, side * 0.36 - 0.2, 0.02, -0.7, STORM_LIGHT, { 16, side * -34 + 10, 0 }, "neon")
	end
	calm(f, GUARD, -14)
	punches(f)
	table.insert(fighters, f:finish(6.7))
end

-- Brannoc: a living statue. Slate body with turquoise cracks, copper armour, a moon crown and a burning greatsword. ------
do
	local SLATE, SLATE_LIGHT, SLATE_DARK, COPPER, COPPER_DARK = hex("6c7480"), hex("8b949f"), hex("4b525d"), hex("c0703f"), hex("84452a")
	local GLOW, GLOW_LIGHT, CLOTH = hex("2fe0cc"), hex("a5fff2"), hex("4a2f3a")
	local f = figure("Brannoc", {
		legs = SLATE, boots = SLATE_DARK, metal = COPPER, body = SLATE, waist = SLATE_LIGHT, sleeve = SLATE, fore = SLATE_LIGHT,
		hand = SLATE_DARK, skin = SLATE_LIGHT, shade = SLATE_DARK,
	}, 1.42)
	-- Carved: shining slits under a heavy ridge, a broad nose and a square jaw.
	face(f, {
		skin = SLATE_LIGHT, shade = SLATE, iris = GLOW_LIGHT, glow = true, eye = { 0.32, 0.12, 0.3, 0, 8 }, lash = "none",
		nose = "broad", mouth = "frown", mouthWidth = 0.42, lip = SLATE_DARK, chin = { 1.12, 0.16 },
	})
	f:add("Head", "Ridge", 1.16, 0.16, 0.16, 0, 5.36, -0.58, SLATE)
	f:both("Head", "Head", "Cheek", 0.24, 0.12, 0.08, 0.46, 5.0, -0.57, SLATE, { 0, 0, 18 })
	f:add("Head", "Crack", 0.06, 0.5, 0.05, 0.5, 5.5, -0.56, GLOW, { 0, 0, 24 }, "neon")
	-- Hair of cold fire.
	f:add("Head", "Flame", 1.34, 0.34, 1.2, 0, 5.94, 0.08, GLOW, nil, "neon")
	f:both("Head", "Head", "Flame", 0.2, 1.2, 0.5, 0.68, 5.34, 0.3, GLOW, { 0, 0, 5 }, "neon")
	for _, tongue in { { -0.4, 0.7, 14 }, { 0.02, 0.95, -4 }, { 0.42, 0.65, -18 } } do
		f:add("Head", "Flame", 0.32, tongue[2], 0.34, tongue[1], 6.16 + tongue[2] * 0.2, 0.1, if tongue[2] > 0.9 then GLOW_LIGHT else GLOW, { -14, 0, tongue[3] }, "neon")
	end
	f:add("Hair1", "Flame", 1.1, 1.3, 0.24, 0, 4.86, 0.78, GLOW, { -8, 0, 0 }, "neon")
	f:both("Hair2", "Hair2", "Flame", 0.36, 1.0, 0.2, 0.32, 3.8, 0.94, GLOW_LIGHT, { -10, 0, 9 }, "neon")
	-- The moon crown floats behind his head, horns up.
	for step = 0, 6 do
		local angle = pi * (0.93 + step / 6 * 1.14)
		local cx, cy = math.cos(angle), sin(angle)
		f:add("Head", "Moon", 0.68, 0.34 - math.abs(step - 3) * 0.06, 0.14, cx * 1.3, 6.5 + cy * 1.3, 0.86, COPPER, { 0, 0, math.deg(angle) + 90 })
	end
	f:both("Head", "Head", "MoonTip", 0.14, 0.7, 0.12, 1.3, 7.0, 0.86, GLOW_LIGHT, { 0, 0, 8 }, "neon")
	-- Body: broad chest plates, a glowing crack, copper shoulders with crystals.
	f:both("Chest", "Chest", "Pec", 0.74, 0.5, 0.2, 0.42, 4.2, -0.54, SLATE_LIGHT, { 0, 0, 3 })
	for row = 0, 1 do
		f:both("Chest", "Chest", "Muscle", 0.4, 0.26, 0.14, 0.24, 3.72 - row * 0.32, -0.46, SLATE, nil)
	end
	f:add("Chest", "Crack", 0.1, 0.7, 0.08, 0.1, 4.16, -0.66, GLOW, { 0, 0, 22 }, "neon")
	f:add("Chest", "Crack", 0.09, 0.46, 0.08, 0.32, 4.34, -0.66, GLOW, { 0, 0, -52 }, "neon")
	f:add("Chest", "Crack", 0.08, 0.5, 0.08, -0.12, 3.74, -0.56, GLOW, { 0, 0, -20 }, "neon")
	f:both("ArmR", "ArmL", "Pauldron", 1.0, 0.44, 1.0, f.arm * 1.02, 4.62, 0, COPPER, { 0, 0, -14 })
	f:both("ArmR", "ArmL", "PauldronRim", 1.06, 0.14, 1.06, f.arm * 1.07, 4.38, 0, COPPER_DARK, { 0, 0, -14 })
	f:both("ArmR", "ArmL", "Crystal", 0.26, 0.86, 0.26, f.arm * 1.12, 5.14, 0.08, GLOW, { 0, 45, -16 }, "neon")
	f:both("ArmR", "ArmL", "Crystal", 0.18, 0.56, 0.18, f.arm * 0.86, 5.06, 0.2, GLOW_LIGHT, { 0, 45, 8 }, "neon")
	f:both("ArmR", "ArmL", "Band", 0.68, 0.14, 0.72, f.arm, 3.74, 0, COPPER_DARK)
	f:both("ForeR", "ForeL", "Bracer", 0.7, 0.46, 0.74, f.arm, 3.2, 0, COPPER)
	f:add("Body", "Belt", 1.76, 0.3, 1.06, 0, 3.12, 0, COPPER_DARK)
	f:add("Body", "Buckle", 0.56, 0.56, 0.14, 0, 3.1, -0.56, COPPER, { 0, 0, 45 })
	f:add("Body", "BuckleGem", 0.26, 0.26, 0.14, 0, 3.1, -0.62, GLOW, { 0, 0, 45 }, "neon")
	f:add("Body", "Loincloth", 0.7, 1.4, 0.12, 0, 2.2, -0.56, CLOTH, { 4, 0, 0 })
	f:add("Body", "LoinclothHem", 0.74, 0.3, 0.16, 0, 1.52, -0.6, COPPER, { 4, 0, 0 })
	f:both("Body", "Body", "Tasset", 0.2, 0.8, 0.8, 0.96, 2.72, 0, COPPER, { 0, 0, 12 })
	f:add("Cape1", "Cape", 1.7, 1.6, 0.14, 0, 3.6, 0.7, CLOTH, { -4, 0, 0 })
	f:add("Cape2", "Cape", 1.9, 2.0, 0.12, 0, 1.95, 0.86, CLOTH, { -6, 0, 0 })
	f:add("Cape2", "CapeHem", 1.96, 0.16, 0.18, 0, 0.98, 0.96, COPPER, { -6, 0, 0 })
	f:both("ShinR", "ShinL", "Greave", 0.7, 0.9, 0.2, f.leg, 1.1, -0.46, COPPER, { -4, 0, 0 })
	f:both("ShinR", "ShinL", "Knee", 0.56, 0.44, 0.3, f.leg, 1.66, -0.44, COPPER_DARK, { 0, 0, 45 })
	f:both("LegR", "LegL", "Crack", 0.07, 0.6, 0.06, f.leg + 0.12, 2.24, -0.42, GLOW, { 0, 0, 18 }, "neon")
	-- The greatsword: a round hub with a burning core, and a broad blade split down the middle.
	local x = f.arm
	f:add("Weapon", "Grip", 0.28, 1.7, 0.28, x, 3.0, 0, CLOTH)
	f:add("Weapon", "GripBand", 0.34, 0.12, 0.34, x, 3.3, 0, COPPER)
	f:add("Weapon", "Pommel", 0.46, 0.34, 0.46, x, 3.98, 0, COPPER, { 0, 45, 0 })
	for step = -1, 1 do
		f:add("Weapon", "PommelRay", 0.14, 0.5, 0.14, x, 4.3 - math.abs(step) * 0.1, step * 0.24, COPPER, { step * 34, 0, 0 })
	end
	for step = 0, 7 do
		local angle = step / 8 * 2 * pi
		f:add("Weapon", "Hub", 0.32, 0.26, 0.58, x, 1.5 + math.cos(angle) * 0.64, sin(angle) * 0.64, COPPER, { math.deg(angle), 0, 0 })
	end
	f:add("Weapon", "Core", 0.62, 0.62, 0.62, x, 1.5, 0, GLOW, nil, "neon")
	f:add("Weapon", "Core", 0.4, 0.56, 0.56, x, 1.5, 0, GLOW_LIGHT, { 45, 0, 0 }, "neon")
	for _, side in { 1, -1 } do
		f:add("Weapon", "Guard", 0.26, 0.3, 0.8, x, 1.3, side * 1.02, COPPER, { side * -24, 0, 0 })
		f:add("Weapon", "GuardTip", 0.2, 0.6, 0.24, x, 1.36, side * 1.42, COPPER_DARK, { side * -40, 0, 0 })
		f:add("Weapon", "Blade", 0.24, 2.9, 0.46, x, -0.76, side * 0.38, SLATE_LIGHT)
		f:add("Weapon", if side == -1 then "Edge" else "EdgeLight", 0.14, 2.9, 0.12, x, -0.76, side * 0.66, COPPER)
		f:add("Weapon", "Tip", 0.24, 0.96, 0.46, x, -2.5, side * 0.2, SLATE_LIGHT, { side * 28, 0, 0 })
		f:add("Weapon", "TipEdge", 0.14, 0.98, 0.12, x, -2.62, side * 0.45, COPPER, { side * 28, 0, 0 })
	end
	f:add("Weapon", "Vein", 0.18, 3.2, 0.26, x, -0.8, 0, GLOW, nil, "neon")
	calm(f, SHOULDER, -8)
	chop(f)
	table.insert(fighters, f:finish(7.6))
end

-- Varek: an exiled duelist. Long black hair, forest coat with bronze plates, a lime-edged halberd. ----------------
do
	local COAT, COAT_LIGHT, COAT_DARK, BRONZE, BRONZE_DARK = hex("24463a"), hex("34614f"), hex("172e27"), hex("c69a4e"), hex("86632c")
	local LIME, LIME_DARK, HAIR, HAIR_LIGHT, IVORY = hex("b4ff4a"), hex("6aa82e"), hex("1f1d26"), hex("3a3746"), hex("e9e0cc")
	local f = figure("Varek", {
		legs = hex("2a2622"), boots = hex("201c1a"), metal = BRONZE, body = IVORY, waist = COAT_DARK, sleeve = COAT, fore = COAT_LIGHT,
		hand = hex("2a2622"), skin = hex("c98f6a"), shade = hex("a87250"),
	}, 1.12)
	-- Dangerous: narrow slit-pupilled eyes, long brows, a crooked smile with one fang.
	face(f, {
		skin = hex("c98f6a"), shade = hex("a87250"), iris = hex("8fd038"), brow = HAIR, eye = { 0.36, 0.18, 0.31, 0, 13 }, lash = "thin", pupil = "slit",
		brows = { 0.44, 0.07, 19, -0.03 }, nose = "long", mouth = "smirk", mouthWidth = 0.26, lip = hex("7e3a36"), chin = { 0.64, 0.14 },
	})
	f:add("Head", "Fang", 0.05, 0.09, 0.04, 0.12, 4.77, -0.58, WHITE)
	f:add("Head", "Scar", 0.06, 0.5, 0.04, -0.42, 5.1, -0.58, hex("e8b898"), { 0, 0, 14 })
	f:add("Head", "HairCap", 1.38, 0.5, 1.26, 0, 5.9, 0.08, HAIR)
	f:add("Head", "HairBack", 1.4, 1.2, 0.36, 0, 5.4, 0.6, HAIR)
	f:both("Head", "Head", "HairSide", 0.18, 0.95, 0.66, 0.67, 5.4, 0.24, HAIR)
	f:both("Head", "Head", "Part", 0.6, 0.32, 0.2, 0.36, 5.86, -0.6, HAIR_LIGHT, { 0, 0, -20 })
	f:both("Head", "Head", "Lock", 0.18, 0.9, 0.2, 0.68, 5.1, -0.49, HAIR, { 0, 0, 5 })
	for _, spike in { { -0.4, 26 }, { 0.36, -22 } } do
		f:add("Head", "Tuft", 0.36, 0.5, 0.5, spike[1], 6.22, 0.1, HAIR_LIGHT, { -24, 0, spike[2] })
	end
	f:add("Hair1", "Strand", 1.2, 1.5, 0.3, 0, 4.66, 0.86, HAIR, { -6, 0, 0 })
	f:both("Hair1", "Hair1", "Strand", 0.34, 1.3, 0.28, 0.7, 4.56, 0.84, HAIR_LIGHT, { -6, 0, 12 })
	f:both("Hair2", "Hair2", "Strand", 0.46, 1.6, 0.26, 0.34, 3.3, 1.04, HAIR, { -8, 0, 8 })
	f:add("Hair2", "Strand", 0.4, 1.8, 0.24, 0, 3.2, 1.12, HAIR_LIGHT, { -8, 0, -2 })
	-- A high collar, an open coat over an ivory shirt, a bronze shoulder and hanging straps.
	f:both("Chest", "Chest", "Collar", 0.24, 0.8, 0.6, 0.52, 4.76, 0.16, COAT_DARK, { 0, 0, -18 })
	f:add("Chest", "CollarBack", 0.96, 0.66, 0.14, 0, 4.74, 0.46, COAT_DARK)
	f:both("Chest", "Chest", "Lapel", 0.36, 1.3, 0.14, 0.52, 3.86, -0.44, COAT, { 0, 0, -6 })
	f:both("Chest", "Chest", "LapelEdge", 0.07, 1.3, 0.16, 0.33, 3.86, -0.46, BRONZE, { 0, 0, -6 })
	f:both("Chest", "Chest", "CoatSide", 0.16, 1.2, 0.88, 0.7, 3.85, 0, COAT)
	f:add("Chest", "Torc", 0.7, 0.12, 0.12, 0, 4.4, -0.46, BRONZE)
	f:add("Chest", "TorcFang", 0.12, 0.3, 0.1, 0, 4.24, -0.48, IVORY)
	f:add("ArmL", "Pauldron", 0.86, 0.4, 0.92, -f.arm * 1.06, 4.5, 0, BRONZE, { 0, 0, 14 })
	f:add("ArmL", "PauldronFin", 0.16, 0.56, 0.7, -f.arm * 1.24, 4.78, 0.05, BRONZE_DARK, { 0, 0, 30 })
	f:add("ArmL", "PauldronRim", 0.92, 0.12, 0.98, -f.arm * 1.1, 4.28, 0, BRONZE_DARK, { 0, 0, 14 })
	f:add("ArmR", "Pauldron", 0.6, 0.24, 0.66, f.arm * 1.04, 4.46, 0, COAT_DARK, { 0, 0, -10 })
	for step = 0, 2 do
		f:both("ForeR", "ForeL", "Plate", 0.12, 0.18, 0.3, f.arm + 0.26, 3.44 - step * 0.22, 0, BRONZE, { 0, 0, 12 })
	end
	f:add("Body", "Belt", 1.34, 0.28, 0.88, 0, 3.14, 0, BRONZE)
	f:add("Body", "Buckle", 0.44, 0.44, 0.12, 0, 3.1, -0.46, BRONZE_DARK, { 0, 0, 45 })
	f:add("Body", "BuckleGem", 0.2, 0.2, 0.12, 0, 3.1, -0.52, LIME, { 0, 0, 45 }, "neon")
	for _, strap in { { 0.62, 1.0, 10 }, { 0.38, 0.76, 6 }, { -0.5, 0.9, -8 } } do
		f:add("Body", "Strap", 0.18, strap[2], 0.08, strap[1], 3.0 - strap[2] / 2, -0.46, COAT_DARK, { 5, 0, strap[3] })
		f:add("Body", "StrapTip", 0.22, 0.18, 0.1, strap[1] * 1.1, 2.96 - strap[2], -0.5, BRONZE, { 5, 0, strap[3] })
	end
	f:both("LegR", "LegL", "Chevron", 0.3, 0.12, 0.08, f.leg, 1.74, -0.36, BRONZE, { 0, 0, 0 })
	f:both("ShinR", "ShinL", "Chevron", 0.36, 0.14, 0.08, f.leg, 1.4, -0.36, BRONZE)
	f:both("ShinR", "ShinL", "Chevron", 0.28, 0.12, 0.08, f.leg, 1.14, -0.36, BRONZE_DARK)
	f:add("Cape1", "Coat", 1.4, 1.5, 0.14, 0, 3.6, 0.56, COAT, { -5, 0, 0 })
	-- Ragged tails of different lengths.
	for _, tail in { { -0.56, 2.1, -7, COAT }, { -0.18, 1.7, -2, LIME_DARK }, { 0.2, 2.2, 2, COAT }, { 0.58, 1.8, 8, LIME_DARK } } do
		f:add("Cape2", "CoatTail", 0.42, tail[2], 0.1, tail[1], 2.94 - tail[2] / 2, 0.74, tail[4], { -6, 0, tail[3] })
	end
	-- The halberd is held by the middle: a long shaft, a spear point, a hooked axe blade and a barbed butt.
	local x = f.arm
	f:add("Weapon", "Shaft", 0.19, 6.4, 0.19, x, 1.9, 0, hex("3a2c22"))
	f:add("Weapon", "Wrap", 0.25, 0.8, 0.25, x, 2.76, 0, COAT_LIGHT)
	for _, y in { 0.7, 1.0, 4.3, 4.6 } do
		f:add("Weapon", "Ring", 0.29, 0.12, 0.29, x, y, 0, BRONZE)
	end
	f:add("Weapon", "Butt", 0.26, 0.5, 0.26, x, 5.2, 0, BRONZE_DARK, { 0, 45, 0 })
	f:add("Weapon", "ButtSpike", 0.14, 0.7, 0.2, x, 5.7, 0, LIME, nil, "neon")
	f:add("Weapon", "ButtBarb", 0.12, 0.44, 0.16, x, 5.3, 0.26, LIME_DARK, { -34, 0, 0 })
	f:add("Weapon", "ButtBarb", 0.12, 0.44, 0.16, x, 5.3, -0.26, LIME_DARK, { 34, 0, 0 })
	f:add("Weapon", "Socket", 0.4, 0.9, 0.46, x, -0.9, 0, BRONZE)
	f:add("Weapon", "SocketGem", 0.44, 0.24, 0.24, x, -0.9, 0, LIME, { 45, 0, 0 }, "neon")
	-- The point.
	f:add("Weapon", "Point", 0.15, 1.3, 0.42, x, -1.9, 0, hex("4a5a3c"))
	f:add("Weapon", "Point", 0.14, 0.5, 0.3, x, -2.66, 0, hex("4a5a3c"), { 45, 0, 0 })
	f:add("Weapon", "PointLight", 0.18, 1.1, 0.1, x, -1.86, 0, LIME, nil, "neon")
	-- The axe blade: a crescent whose lower horn sweeps back towards the shaft.
	f:add("Weapon", "Neck", 0.16, 0.5, 0.6, x, -0.9, -0.46, BRONZE_DARK)
	for step = -2, 2 do
		local angle = math.rad(step * 30 - 6)
		local thick = 0.56 - math.abs(step) * 0.14
		f:add("Weapon", "Blade", 0.15, 0.62, thick, x, -0.9 - sin(angle) * 1.12, 0.06 - math.cos(angle) * (1.28 - thick / 2), hex("4a5a3c"), { -math.deg(angle), 0, 0 })
		f:add("Weapon", if step == 0 then "Edge" else "EdgeLight", 0.1, 0.64, 0.12, x, -0.9 - sin(angle) * 1.24, 0.06 - math.cos(angle) * 1.34, LIME, { -math.deg(angle), 0, 0 }, "neon")
	end
	-- The hook on the other side.
	f:add("Weapon", "Hook", 0.14, 0.3, 0.7, x, -0.8, 0.5, LIME_DARK, { -14, 0, 0 })
	f:add("Weapon", "Hook", 0.12, 0.62, 0.24, x, -0.5, 0.9, LIME_DARK, { 26, 0, 0 })
	f:add("Weapon", "HookLight", 0.1, 0.4, 0.14, x, -0.14, 1.0, LIME, { 10, 0, 0 }, "neon")
	Figure.turnWeapon(f)
	calm(f, UPRIGHT, 12)
	Moves.cleave(f)
	table.insert(fighters, f:finish(6.7))
end

fs.writeFile("assets/Fighters.rbxm", roblox.serializeModel(fighters))
print("wrote assets/Fighters.rbxm")
