-- What each artifact looks like, built from smooth blocks. The server puts them on characters, and the
-- menus show them.
-- Each piece is measured from a spot on the body: the middle of the head, the top of the chest, the wrist, the front of
-- the belt or the middle of the back. Everything faces -Z, for a body part of ordinary size.
local AccessoryLooks = require(script.Parent.AccessoryLooks)
local hex = Color3.fromHex

local ArtifactModels = {}
local looks = {} -- [artifact id] = list of pieces

-- A piece is { width, height, depth, x, y, z, colour, turn = { degrees }, look = "neon", "ball" or "wedge" }.
local function add(slot, rarity, pieces)
	looks["Artifact_" .. slot .. "_" .. rarity] = pieces
end

-- A ring of blocks lying flat around the middle.
local function ring(pieces, count, radius, width, height, depth, y, color, look, tilt)
	for index = 1, count do
		local angle = index / count * 2 * math.pi
		table.insert(pieces, { width, height, depth, math.sin(angle) * radius, y, math.cos(angle) * radius, color, turn = { tilt or 0, math.deg(angle), 0 }, look = look })
	end
	return pieces
end

-- A chain around the neck that hangs down to the front, with something at the end.
local function necklace(color, bead, pendant)
	local pieces = {}
	for index = -4, 4 do
		local along = math.abs(index) / 4
		table.insert(pieces, { bead, bead, bead, index * 0.17, -0.78 + along ^ 1.5 * 0.74, -0.57 + along ^ 3 * 0.14, color, turn = { 0, 0, index * 20 } })
	end
	return table.move(pendant, 1, #pendant, #pieces + 1, pieces)
end

-- A band around the wrist.
local function band(color, height, y, look)
	return { 1.14, height, 1.14, 0, y, 0, color, look = look }
end

-- A bag that hangs from the belt: its body, a flap over the front, and what makes it special.
local function pouch(body, flap, trim, extra)
	return table.move(extra, 1, #extra, 6, {
		{ 0.78, 0.56, 0.4, 0, -0.16, -0.22, body }, { 0.62, 0.16, 0.36, 0, -0.5, -0.22, body }, { 0.82, 0.3, 0.44, 0, 0.12, -0.22, flap },
		{ 0.14, 0.34, 0.1, 0.24, 0.34, -0.04, trim }, { 0.14, 0.34, 0.1, -0.24, 0.34, -0.04, trim },
	})
end

-- Common: a traveller with nothing but a stick.
local STRAW, STRAW_DARK, WOOD, WOOD_DARK, RED = hex("e0bd72"), hex("b98f48"), hex("9b6b3f"), hex("6d4627"), hex("b8432f")
add("Hat", "Common", ring({
	{ 2.5, 0.12, 2.5, 0, 0.52, 0, STRAW }, { 2.5, 0.1, 2.5, 0, 0.53, 0, STRAW_DARK, turn = { 0, 45, 0 } }, { 1.7, 0.26, 1.7, 0, 0.7, 0, STRAW },
	{ 1.1, 0.26, 1.1, 0, 0.94, 0, STRAW_DARK, turn = { 0, 45, 0 } }, { 0.5, 0.26, 0.5, 0, 1.16, 0, STRAW }, { 1.78, 0.1, 1.78, 0, 0.62, 0, RED },
}, 8, 1.28, 0.5, 0.1, 0.12, 0.5, STRAW_DARK))
add("Necklace", "Common", necklace(WOOD, 0.2, { { 0.26, 0.26, 0.2, 0, -1.0, -0.6, RED }, { 0.1, 0.4, 0.1, 0, -1.3, -0.6, RED } }))
add("Bracelet", "Common", { band(STRAW_DARK, 0.12, 0.14), band(STRAW, 0.12, 0), band(STRAW_DARK, 0.12, -0.14), { 0.24, 0.24, 0.24, -0.6, 0, 0, RED, turn = { 45, 0, 0 } } })
add("Weapon", "Common", { { 0.2, 1.1, 0.24, 0, 2.2, 0, WOOD_DARK }, { 0.5, 0.14, 0.4, 0, 1.6, 0, WOOD_DARK }, { 0.24, 3.4, 0.4, 0, -0.1, 0, WOOD }, { 0.24, 0.3, 0.3, 0, -1.9, 0, WOOD, turn = { 45, 0, 0 } } })

add("Pouch", "Common", pouch(WOOD, WOOD_DARK, STRAW_DARK, { { 0.26, 0.24, 0.05, 0.16, -0.24, -0.43, RED, turn = { 0, 0, 12 } }, { 0.84, 0.07, 0.46, 0, -0.03, -0.22, STRAW }, { 0.16, 0.16, 0.12, 0, -0.03, -0.46, STRAW, turn = { 0, 0, 45 } } }))

-- Uncommon: a hunter of the green wood.
local LEAF, LEAF_LIGHT, LEATHER, FANG, IRON = hex("3f7d4a"), hex("79b85f"), hex("6a4a36"), hex("f2ead6"), hex("b9c2cf")
add("Hat", "Uncommon", {
	{ 1.44, 0.5, 1.44, 0, 0.62, 0.04, LEAF }, { 1.2, 0.3, 1.2, 0, 0.96, 0.1, LEAF }, { 0.7, 0.22, 0.8, 0, 1.14, 0.24, LEAF_LIGHT }, { 1.52, 0.14, 1.52, 0, 0.44, 0, LEATHER },
	{ 1.0, 0.1, 0.8, 0, 0.44, -1.0, LEAF, turn = { 10, 0, 0 } }, { 0.1, 1.3, 0.34, 0.78, 1.2, 0.3, FANG, turn = { -30, 0, -14 } }, { 0.12, 0.5, 0.3, 0.92, 1.62, 0.56, RED, turn = { -30, 0, -14 } }, { 0.12, 0.8, 0.26, 0.74, 0.9, -0.1, LEAF_LIGHT, turn = { -46, 0, -10 } },
})
add("Necklace", "Uncommon", necklace(LEATHER, 0.13, {
	{ 0.2, 0.5, 0.18, 0, -1.02, -0.62, FANG, turn = { 0, 0, 6 } }, { 0.15, 0.34, 0.14, 0.26, -0.9, -0.6, FANG, turn = { 0, 0, 16 } }, { 0.15, 0.34, 0.14, -0.26, -0.9, -0.6, FANG, turn = { 0, 0, -16 } },
	{ 0.2, 0.12, 0.2, 0, -0.8, -0.62, LEAF_LIGHT },
}))
add("Bracelet", "Uncommon", {
	band(LEATHER, 0.34, 0), { 1.22, 0.08, 1.22, 0, 0.02, 0, LEAF_LIGHT, turn = { 0, 0, 12 } }, { 1.22, 0.08, 1.22, 0, 0.02, 0, LEAF, turn = { 0, 0, -12 } },
	{ 0.1, 0.3, 0.2, -0.64, 0.14, 0.1, LEAF_LIGHT, turn = { 40, 0, 0 } }, { 0.1, 0.3, 0.2, -0.64, -0.08, -0.2, LEAF, turn = { -40, 0, 0 } },
})
do -- two short blades, crossed
	local pieces = {}
	for _, side in { 1, -1 } do
		local z = 0.12 * side
		for _, piece in { { 0.18, 0.8, 0.18, 1.5, LEATHER }, { 0.5, 0.14, 0.2, 1.06, LEAF }, { 0.34, 1.9, 0.1, 0.06, IRON }, { 0.1, 1.9, 0.14, 0.06, LEAF_LIGHT }, { 0.24, 0.24, 0.1, -0.9, IRON } } do
			local turn = math.rad(side * 40)
			table.insert(pieces, { piece[1], piece[2], piece[3], -math.sin(turn) * piece[4], math.cos(turn) * piece[4], z, piece[5], turn = { 0, 0, side * 40 } })
		end
	end
	add("Weapon", "Uncommon", pieces)
end

add("Pouch", "Uncommon", pouch(LEATHER, LEAF, LEATHER, {
	{ 0.3, 0.14, 0.06, 0.1, 0.02, -0.46, LEAF_LIGHT, turn = { 0, 0, 35 } }, { 0.3, 0.14, 0.06, -0.1, 0.02, -0.46, LEAF_LIGHT, turn = { 0, 0, -35 } }, { 0.12, 0.12, 0.1, 0, -0.06, -0.47, FANG, turn = { 0, 0, 45 } },
	{ 0.14, 0.36, 0.14, 0.44, -0.24, -0.2, FANG, turn = { 0, 0, 10 } },
}))

-- Rare: plate and ice from the north.
local STEEL, STEEL_DARK, ICE, ICE_LIGHT, FUR = hex("8fa3bd"), hex("4f6079"), hex("62c4ff"), hex("d2f1ff"), hex("eef2f6")
add("Hat", "Rare", {
	{ 1.46, 0.6, 1.46, 0, 0.56, 0, STEEL }, { 1.14, 0.26, 1.14, 0, 0.96, 0, STEEL_DARK }, { 0.22, 0.34, 1.56, 0, 0.98, 0, ICE, look = "neon" }, { 1.56, 0.16, 1.56, 0, 0.32, 0, STEEL_DARK },
	{ 0.2, 0.56, 0.12, 0, 0.12, -0.74, STEEL_DARK }, { 0.2, 0.7, 1.0, 0.72, 0.0, 0.14, STEEL }, { 0.2, 0.7, 1.0, -0.72, 0.0, 0.14, STEEL },
	{ 0.34, 0.8, 0.34, 0.94, 0.86, 0, FUR, turn = { 0, 0, -58 } }, { 0.34, 0.8, 0.34, -0.94, 0.86, 0, FUR, turn = { 0, 0, 58 } }, { 0.26, 0.8, 0.26, 1.34, 1.32, 0, ICE_LIGHT, turn = { 0, 0, -14 } }, { 0.26, 0.8, 0.26, -1.34, 1.32, 0, ICE_LIGHT, turn = { 0, 0, 14 } },
	{ 0.16, 0.6, 0.16, 1.34, 1.9, 0, ICE, turn = { 0, 0, 16 }, look = "neon" }, { 0.16, 0.6, 0.16, -1.34, 1.9, 0, ICE, turn = { 0, 0, -16 }, look = "neon" },
})
add("Necklace", "Rare", necklace(STEEL, 0.15, { { 0.42, 0.42, 0.16, 0, -1.0, -0.6, STEEL_DARK, turn = { 0, 0, 45 } }, { 0.26, 0.6, 0.22, 0, -1.04, -0.62, ICE, look = "neon" }, { 0.12, 0.3, 0.26, 0, -0.98, -0.63, ICE_LIGHT, look = "neon" } }))
add("Bracelet", "Rare", {
	band(STEEL, 0.62, 0.1), band(STEEL_DARK, 0.1, 0.42), band(STEEL_DARK, 0.1, -0.22), { 0.2, 0.56, 0.34, -0.62, 0.12, 0, ICE, look = "neon" },
	{ 0.16, 0.6, 0.16, -0.72, 0.42, 0.22, ICE_LIGHT, turn = { 14, 0, 24 } }, { 0.16, 0.5, 0.16, -0.72, 0.38, -0.22, ICE_LIGHT, turn = { -14, 0, 24 } },
})
add("Weapon", "Rare", {
	{ 0.22, 1.2, 0.24, 0, 2.3, 0, STEEL_DARK }, { 0.36, 0.3, 0.36, 0, 2.96, 0, ICE, turn = { 0, 45, 0 }, look = "neon" }, { 1.5, 0.22, 0.32, 0, 1.64, 0, STEEL }, { 0.24, 0.5, 0.26, 0.8, 1.8, 0, FUR, turn = { 0, 0, -20 } }, { 0.24, 0.5, 0.26, -0.8, 1.8, 0, FUR, turn = { 0, 0, 20 } },
	{ 0.6, 3.2, 0.16, 0, -0.05, 0, ICE_LIGHT }, { 0.16, 3.0, 0.22, 0, 0.05, 0, ICE, look = "neon" }, { 0.43, 0.43, 0.16, 0, -1.66, 0, ICE_LIGHT, turn = { 0, 0, 45 } }, { 0.2, 0.5, 0.14, 0.38, 0.7, 0, ICE, turn = { 0, 0, -30 } }, { 0.2, 0.5, 0.14, -0.38, 0.0, 0, ICE, turn = { 0, 0, 30 } },
})

add("Pouch", "Rare", pouch(STEEL_DARK, STEEL, FUR, {
	{ 0.86, 0.12, 0.48, 0, 0.28, -0.22, FUR }, { 0.24, 0.24, 0.12, 0, -0.04, -0.46, ICE, turn = { 0, 0, 45 }, look = "neon" }, { 0.1, 0.1, 0.16, 0, -0.04, -0.46, ICE_LIGHT, turn = { 0, 0, 45 }, look = "neon" },
	{ 0.1, 0.3, 0.1, 0.2, -0.68, -0.22, ICE_LIGHT }, { 0.1, 0.22, 0.1, -0.16, -0.66, -0.22, ICE },
}))

-- Epic: night, moons and violet fire.
local NIGHT, NIGHT_LIGHT, MOON, VIOLET, SILVER = hex("2b2146"), hex("4c3a7a"), hex("f4e3a4"), hex("b06cff"), hex("cfd3e6")
add("Hat", "Epic", {
	{ 2.7, 0.12, 2.7, 0, 0.46, 0, NIGHT }, { 2.6, 0.1, 2.6, 0, 0.47, 0, NIGHT_LIGHT, turn = { 0, 45, 0 } }, { 1.4, 0.5, 1.4, 0, 0.74, 0, NIGHT }, { 1.48, 0.16, 1.48, 0, 0.6, 0, VIOLET, look = "neon" },
	{ 1.1, 0.5, 1.1, 0.03, 1.16, 0.06, NIGHT, turn = { -6, 0, -4 } }, { 0.76, 0.5, 0.76, 0.1, 1.56, 0.16, NIGHT_LIGHT, turn = { -14, 0, -10 } }, { 0.46, 0.5, 0.46, 0.26, 1.92, 0.34, NIGHT, turn = { -26, 0, -26 } }, { 0.24, 0.4, 0.24, 0.52, 2.12, 0.5, NIGHT_LIGHT, turn = { -30, 0, -60 } },
	{ 0.2, 0.2, 0.2, 0.74, 2.06, 0.56, MOON, turn = { 45, 0, 45 }, look = "neon" }, { 0.44, 0.44, 0.1, 0, 0.74, -0.74, MOON, turn = { 0, 0, 45 } }, { 0.34, 0.34, 0.12, 0.09, 0.78, -0.75, NIGHT, turn = { 0, 0, 45 } },
})
add("Necklace", "Epic", necklace(SILVER, 0.13, {
	{ 0.16, 0.5, 0.14, -0.2, -1.04, -0.6, MOON, look = "neon" }, { 0.34, 0.16, 0.14, -0.04, -1.32, -0.6, MOON, turn = { 0, 0, 24 }, look = "neon" }, { 0.34, 0.16, 0.14, -0.04, -0.78, -0.6, MOON, turn = { 0, 0, -24 }, look = "neon" }, { 0.18, 0.18, 0.16, 0.12, -1.05, -0.6, VIOLET, turn = { 0, 0, 45 }, look = "neon" },
}))
add("Bracelet", "Epic", { band(NIGHT, 0.14, 0.3), band(VIOLET, 0.08, 0.16, "neon"), band(NIGHT_LIGHT, 0.14, 0.02), band(SILVER, 0.08, -0.12), band(NIGHT, 0.14, -0.26), { 0.12, 0.3, 0.3, -0.62, 0.02, 0, MOON, turn = { 45, 0, 0 }, look = "neon" } })
add("Weapon", "Epic", { -- a scythe
	{ 0.18, 5.2, 0.18, 0, 0, 0, NIGHT_LIGHT }, { 0.26, 0.3, 0.26, 0, -2.6, 0, SILVER }, { 0.4, 0.5, 0.34, 0, 2.3, 0, NIGHT }, { 0.3, 0.3, 0.4, 0, 2.3, 0, VIOLET, turn = { 0, 0, 45 }, look = "neon" },
	{ 0.9, 0.44, 0.12, -0.56, 2.5, 0, SILVER, turn = { 0, 0, 6 } }, { 0.9, 0.36, 0.12, -1.28, 2.32, 0, SILVER, turn = { 0, 0, 24 } }, { 0.8, 0.24, 0.12, -1.9, 1.94, 0, SILVER, turn = { 0, 0, 42 } }, { 0.5, 0.12, 0.12, -2.3, 1.5, 0, VIOLET, turn = { 0, 0, 58 }, look = "neon" },
	{ 0.9, 0.1, 0.16, -0.58, 2.28, 0, VIOLET, turn = { 0, 0, 6 }, look = "neon" }, { 0.86, 0.1, 0.16, -1.22, 2.13, 0, VIOLET, turn = { 0, 0, 24 }, look = "neon" },
})

add("Pouch", "Epic", pouch(NIGHT, NIGHT_LIGHT, SILVER, {
	{ 0.84, 0.06, 0.46, 0, -0.04, -0.22, VIOLET, look = "neon" }, { 0.3, 0.3, 0.08, 0, -0.08, -0.46, MOON, turn = { 0, 0, 45 }, look = "neon" }, { 0.22, 0.22, 0.1, 0.07, -0.04, -0.47, NIGHT, turn = { 0, 0, 45 } },
	{ 0.1, 0.1, 0.08, 0.26, -0.34, -0.42, MOON, turn = { 0, 0, 45 }, look = "neon" }, { 0.07, 0.07, 0.08, -0.26, -0.3, -0.42, VIOLET, turn = { 0, 0, 45 }, look = "neon" },
}))

-- Legendary: gold and sunlight.
local GOLD, GOLD_LIGHT, GOLD_DARK, SUN, WHITE = hex("eeb740"), hex("ffe08a"), hex("a8741f"), hex("ffc24a"), hex("fffaf0")
do
	local crown = ring({ { 1.42, 0.24, 1.42, 0, 0.62, 0, GOLD }, { 1.5, 0.08, 1.5, 0, 0.5, 0, GOLD_DARK }, { 1.5, 0.08, 1.5, 0, 0.76, 0, GOLD_LIGHT }, { 0.3, 0.3, 0.16, 0, 0.64, -0.74, hex("e2413c"), turn = { 0, 0, 45 }, look = "neon" } }, 8, 0.68, 0.24, 0.5, 0.14, 0.96, GOLD)
	-- A sun that floats behind the head.
	for index = 0, 11 do
		local angle = math.rad(index * 30)
		local long = if index % 2 == 0 then 0.8 else 0.5
		local out = 1.18 + long / 2
		table.insert(crown, { 0.16, long, 0.1, math.sin(angle) * out, 0.5 + math.cos(angle) * out, 0.86, if index % 2 == 0 then SUN else GOLD_LIGHT, turn = { 0, 0, -index * 30 }, look = "neon" })
		table.insert(crown, { 0.62, 0.12, 0.12, math.sin(angle) * 1.12, 0.5 + math.cos(angle) * 1.12, 0.86, GOLD, turn = { 0, 0, -index * 30 } })
	end
	add("Hat", "Legendary", crown)
end
add("Necklace", "Legendary", necklace(GOLD, 0.2, {
	{ 0.56, 0.56, 0.14, 0, -1.02, -0.6, GOLD_DARK }, { 0.56, 0.56, 0.16, 0, -1.02, -0.6, GOLD, turn = { 0, 0, 45 } }, { 0.32, 0.32, 0.24, 0, -1.02, -0.62, SUN, turn = { 0, 0, 45 }, look = "neon" }, { 0.12, 0.44, 0.12, 0, -1.56, -0.6, GOLD_LIGHT }, { 0.1, 0.32, 0.1, 0.24, -1.42, -0.6, GOLD_LIGHT }, { 0.1, 0.32, 0.1, -0.24, -1.42, -0.6, GOLD_LIGHT },
}))
add("Bracelet", "Legendary", {
	band(GOLD, 0.7, 0.12), band(GOLD_DARK, 0.1, 0.48), band(GOLD_DARK, 0.1, -0.24), band(SUN, 0.08, 0.12, "neon"), { 0.16, 0.46, 0.46, -0.6, 0.12, 0, GOLD_LIGHT, turn = { 45, 0, 0 } }, { 0.22, 0.24, 0.24, -0.62, 0.12, 0, SUN, turn = { 45, 0, 0 }, look = "neon" },
	{ 0.14, 0.7, 0.2, -0.72, 0.6, 0.24, GOLD, turn = { 16, 0, 22 } }, { 0.14, 0.7, 0.2, -0.72, 0.6, -0.24, GOLD, turn = { -16, 0, 22 } },
})
add("Weapon", "Legendary", {
	{ 0.24, 1.3, 0.26, 0, 2.6, 0, hex("7a2430") }, { 0.44, 0.44, 0.3, 0, 3.34, 0, GOLD, turn = { 0, 0, 45 } }, { 0.7, 0.7, 0.34, 0, 1.76, 0, GOLD, turn = { 0, 0, 45 } }, { 0.36, 0.36, 0.42, 0, 1.76, 0, SUN, turn = { 0, 0, 45 }, look = "neon" },
	{ 1.0, 0.26, 0.28, 0.72, 1.92, 0, GOLD, turn = { 0, 0, 22 } }, { 1.0, 0.26, 0.28, -0.72, 1.92, 0, GOLD, turn = { 0, 0, -22 } }, { 0.3, 0.5, 0.24, 1.2, 2.28, 0, GOLD_LIGHT, turn = { 0, 0, -12 } }, { 0.3, 0.5, 0.24, -1.2, 2.28, 0, GOLD_LIGHT, turn = { 0, 0, 12 } },
	{ 0.76, 3.5, 0.16, 0, -0.3, 0, WHITE }, { 0.22, 3.3, 0.24, 0, -0.2, 0, SUN, look = "neon" }, { 0.1, 3.5, 0.18, 0.42, -0.3, 0, GOLD_LIGHT, look = "neon" }, { 0.1, 3.5, 0.18, -0.42, -0.3, 0, GOLD_LIGHT, look = "neon" }, { 0.56, 0.56, 0.16, 0, -2.06, 0, WHITE, turn = { 0, 0, 45 } },
})

add("Pouch", "Legendary", pouch(hex("7a2430"), GOLD, GOLD_DARK, { -- so full that the coins show
	{ 0.86, 0.08, 0.48, 0, -0.04, -0.22, GOLD_DARK }, { 0.34, 0.34, 0.1, 0, -0.04, -0.46, GOLD_LIGHT, turn = { 0, 0, 45 } }, { 0.34, 0.34, 0.1, 0, -0.04, -0.455, GOLD }, { 0.18, 0.18, 0.16, 0, -0.04, -0.46, SUN, turn = { 0, 0, 45 }, look = "neon" },
	{ 0.26, 0.26, 0.08, 0.2, 0.32, -0.28, SUN, turn = { 20, 0, 20 }, look = "neon" }, { 0.26, 0.26, 0.08, -0.08, 0.36, -0.24, GOLD_LIGHT, turn = { -10, 0, 38 } }, { 0.24, 0.24, 0.08, -0.28, 0.3, -0.3, GOLD, turn = { 15, 0, -12 } }, { 0.82, 0.08, 0.42, 0, -0.44, -0.22, GOLD },
}))

-- Cosmetic accessories are drawn in their own file and have the same kind of ids.
for id, pieces in AccessoryLooks.Looks do
	looks[id] = pieces
end

-- The place of a piece on a body this much bigger.
local function scaled(at, scale)
	return CFrame.new(at.X * scale, at.Y * scale, at.Z * scale) * at.Rotation
end

local function shape(piece, scale)
	local kind = piece.shape or (if piece.look == "wedge" then "Wedge" else nil)
	local part = Instance.new(if kind == "Wedge" then "WedgePart" else "Part")
	part.Name = "Artifact"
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

ArtifactModels.shape = shape

-- The parts of an artifact or accessory at their places, as a list of { part, frame, wing }. They are not anchored and touch
-- nothing. An outfit is made to fit a body of ordinary size here, measured from the top of the chest.
function ArtifactModels.build(id, scale)
	local result = {}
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
		table.insert(result, { part = shape(piece, scale), frame = frame, wing = piece.wing })
	end
	return result
end

-- Where each slot goes: the body part in the newer and the older kind of character, how wide it usually is, and the spot
-- on it, given its size.
local function middle()
	return CFrame.new()
end
local PLACES = {
	Hat = { names = { "Head" }, axis = "Y", usual = 1.2, spot = middle },
	Head = { names = { "Head" }, axis = "Y", usual = 1.2, spot = middle },
	Face = { names = { "Head" }, axis = "Y", usual = 1.2, spot = middle },
	Neck = { names = { "UpperTorso", "Torso" }, axis = "X", usual = 2, spot = function(size)
		return CFrame.new(0, size.Y / 2, 0)
	end },
	Necklace = { names = { "UpperTorso", "Torso" }, axis = "X", usual = 2, spot = function(size)
		return CFrame.new(0, size.Y / 2, 0)
	end },
	Bracelet = { names = { "LeftLowerArm", "Left Arm" }, axis = "X", usual = 1, spot = function(size)
		return CFrame.new(0, -size.Y * 0.25, 0)
	end },
	Weapon = { names = { "UpperTorso", "Torso" }, axis = "X", usual = 2, spot = function(size)
		return CFrame.new(0, 0, size.Z / 2 + 0.28) * CFrame.Angles(0, 0, math.rad(-42))
	end },
	-- On the front of the belt, to the left.
	Pouch = { names = { "LowerTorso", "Torso" }, axis = "X", usual = 2, spot = function(size)
		return CFrame.new(-size.X * 0.27, if size.Y > 1 then -size.Y * 0.42 else 0, -size.Z / 2)
	end },
	Back = { names = { "UpperTorso", "Torso" }, axis = "X", usual = 2, spot = function(size)
		return CFrame.new(0, 0, size.Z / 2)
	end },
	-- Held in front of the fist.
	Hand = { names = { "RightHand", "Right Arm" }, axis = "X", usual = 1, spot = function(size)
		return CFrame.new(0, -size.Y / 2 - 0.1, -size.Z / 2 - 0.3)
	end },
}

-- The avatar's own things that would poke through, by what is worn instead.
local HIDES = { Hat = { "Hat" }, Head = { "Hat" }, Face = { "Face" }, Back = { "Back" }, Outfit = { "TShirt", "Shirt", "Pants", "Jacket", "Sweater", "Shorts", "LeftShoe", "RightShoe", "DressSkirt", "Front", "Waist" },
	Legs = { "Pants", "Shorts", "DressSkirt", "Waist" }, Feet = { "LeftShoe", "RightShoe" },
	-- Hoods bring their own hair.
	Head_NightBat = { "Hat", "Hair" }, Head_SignalHood = { "Hat", "Hair" } }
-- Those that only cover the upper body leave the rest alone.
for _, id in { "Outfit_RibbonHoodie", "Outfit_NightBat", "Outfit_SignalRunner" } do
	HIDES[id] = { "TShirt", "Shirt", "Jacket", "Sweater", "Front" }
end

local function hideOwn(character, worn)
	local hidden = {}
	for slot, id in worn do
		for _, kind in HIDES[id] or HIDES[slot] or {} do
			hidden[kind] = true
		end
	end
	for _, item in character:GetChildren() do
		local handle = item:IsA("Accessory") and item:FindFirstChild("Handle")
		if handle then
			local hide = hidden[item.AccessoryType.Name] == true
			if hide and not item:GetAttribute("OwnTransparency") then
				item:SetAttribute("OwnTransparency", handle.Transparency)
				handle.Transparency = 1
			elseif not hide and item:GetAttribute("OwnTransparency") then
				handle.Transparency = item:GetAttribute("OwnTransparency")
				item:SetAttribute("OwnTransparency", nil)
			end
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

-- Puts these looks ({ [slot name] = artifact or accessory id }) on a character, in place of any it had.
function ArtifactModels.dress(character, worn)
	local old = character:FindFirstChild("Artifacts")
	if old then
		old:Destroy()
	end
	hideOwn(character, worn)
	local folder = Instance.new("Folder")
	folder.Name = "Artifacts"
	for slot, id in worn do
		for _, entry in AccessoryLooks.Outfits[id] or {} do
			local body = character:FindFirstChild(entry[1])
			for _, piece in if body then entry[4](body.Size) else {} do
				attach(folder, body, shape(piece, 1), piece.at)
			end
		end
		local place, body = PLACES[slot], nil
		for _, name in if place then place.names else {} do
			body = body or character:FindFirstChild(name)
		end
		if body then
			-- The older head is a wide block that only looks round, so it counts as ordinary.
			local scale = if body.Name == "Head" and body.Size.X > 1.5 then 1 else math.clamp(body.Size[place.axis] / place.usual, 0.6, 1.8)
			local spot, joints = place.spot(body.Size), {}
			for _, piece in ArtifactModels.build(id, scale) do
				if piece.wing then
					-- Every feather hangs on one unseen block per wing, so that clients can beat it (see Wings).
					if not joints[piece.wing] then
						local joint = shape({ size = Vector3.one * 0.2, color = Color3.new() }, 1)
						joint.Name = if piece.wing == 1 then "RightWing" else "LeftWing"
						joint.Transparency = 1
						attach(folder, body, joint, spot)
						joint:SetAttribute("Rest", spot) -- where the beat swings around
						joints[piece.wing] = joint
					end
					attach(folder, joints[piece.wing], piece.part, piece.frame)
				else
					attach(folder, body, piece.part, spot * piece.frame)
				end
			end
		end
	end
	folder.Parent = character
end

return ArtifactModels
