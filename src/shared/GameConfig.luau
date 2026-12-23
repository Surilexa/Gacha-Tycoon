-- Every tunable number in the game lives here. Balance changes should not need code changes.
local GameConfig = {}

GameConfig.StartingCash = 0
-- High enough that nobody gets there. They only keep the numbers inside what a computer can store.
GameConfig.MaxPlayerLevel = 4000
GameConfig.MaxCash = 1e300
GameConfig.MaxZone = 1000
GameConfig.DamagePerPlayerLevel = 0.04

-- Mob stats at level 1, and how much each further level multiplies them.
GameConfig.Mob = {
	Health = 14,
	HealthGrowth = 1.11,
	Cash = 6,
	CashGrowth = 1.12,
	Xp = 10,
	XpGrowth = 1.11,
	RespawnTime = 4,
}

GameConfig.PlayerXp = { Base = 60, Growth = 1.16 }

-- Zones unlock in order, for cash alone. Mobs get stronger the further into the zone they stand.
-- Art names a folder in ServerStorage.Art. Mobs lists models in ReplicatedStorage.Creatures, from the start of
-- the zone to the end. Zones without them use plain ground and blocks.
GameConfig.Zones = {
	{ Name = "Zone 1", MinLevel = 1, MaxLevel = 5, UnlockCost = 0, MobCount = 12, RollPrice = 30, Color = Color3.fromRGB(106, 168, 92),
		Art = "Oak", Mobs = { "Kobold", "Timber Wolf", "Stag Beetle", "Basilisk" }, Boss = "Mossback Troll" },
	{ Name = "Zone 2", MinLevel = 6, MaxLevel = 10, UnlockCost = 130, MobCount = 12, RollPrice = 50, Color = Color3.fromRGB(150, 196, 104),
		Art = "Blossom", Mobs = { "Grove Spider", "Griffin", "Peryton", "River Drake" }, Boss = "Great Chimera" },
	{ Name = "Zone 3", MinLevel = 11, MaxLevel = 15, UnlockCost = 450, MobCount = 12, RollPrice = 85, Color = Color3.fromRGB(214, 228, 240),
		Art = "Frost", Mobs = { "Glacier Wolf", "Sabertooth", "Boulder Drake", "Frost Wyvern" }, Boss = "Elder Wyrm" },
	{ Name = "Zone 4", MinLevel = 16, MaxLevel = 20, UnlockCost = 1200, MobCount = 12, RollPrice = 150, Color = Color3.fromRGB(70, 62, 108),
		Art = "Glow", Mobs = { "Bat Wolf", "Cave Spider", "Crystal Golem", "Manticore" }, Boss = "Cerberus" },
	{ Name = "Zone 5", MinLevel = 21, MaxLevel = 24, UnlockCost = 2400, MobCount = 12, RollPrice = 240, Color = Color3.fromRGB(86, 68, 62),
		Art = "Scorched", Mobs = { "Ember Raptor", "Lava Golem", "Phoenix", "Lava Dragon" }, Boss = "Infernal Dragon" },
}

-- Past the zones above the game builds more by itself, repeating the same five themes in new colours and layouts.
-- Costs count kills of the new zone's first monster. HueShift turns the colours a little further on each round.
GameConfig.Endless = { LevelsPerZone = 3, UnlockKills = 40, RollKills = 6, HueShift = 0.13 }

-- Creature models are saved this many studs wide on average, and grow to fit the width of each mob.
GameConfig.CreatureSpan = 4

GameConfig.RarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Ultimate" }
GameConfig.Rarities = {
	Common = { Damage = 6, Color = Color3.fromRGB(190, 196, 204) },
	Uncommon = { Damage = 9, Color = Color3.fromRGB(104, 200, 120) },
	Rare = { Damage = 14, Color = Color3.fromRGB(80, 150, 240) },
	Epic = { Damage = 23, Color = Color3.fromRGB(176, 104, 240) },
	Legendary = { Damage = 40, Color = Color3.fromRGB(250, 184, 60) },
	Ultimate = { Damage = 75, Color = Color3.fromRGB(232, 150, 255) }, -- the menus paint this one in moving rainbow chrome
}

-- Gacha tiers. Each opens for good once the player has reached its Zone, and a rebirth does not close it again.
-- Price multiplies the roll price of the zone the player is in (or of the tier's own zone, if that is dearer).
-- Odds are the percent chance of each rarity and add up to 100. Only companions come in Ultimate, so on the gear banner
-- that share counts as Legendary.
GameConfig.Tiers = {
	{ Zone = 1, Price = 1, Odds = { Common = 61, Uncommon = 27, Rare = 10, Epic = 1.8, Legendary = 0.2, Ultimate = 0 } },
	{ Zone = 5, Price = 1.5, Odds = { Common = 46, Uncommon = 32, Rare = 17, Epic = 4.4, Legendary = 0.6, Ultimate = 0 } },
	{ Zone = 10, Price = 2.5, Odds = { Common = 33, Uncommon = 32.4, Rare = 24, Epic = 9, Legendary = 1.5, Ultimate = 0.1 } },
	{ Zone = 25, Price = 4, Odds = { Common = 20, Uncommon = 31, Rare = 32, Epic = 13.9, Legendary = 2.8, Ultimate = 0.3 } },
	{ Zone = 50, Price = 6, Odds = { Common = 10, Uncommon = 27, Rare = 38, Epic = 19.2, Legendary = 5.2, Ultimate = 0.6 } },
}

-- The selector banner. The player picks one Legendary or Ultimate companion, whose chance is Boost times the usual, and
-- never less than Least. Every roll without it counts towards Pity, where it is certain. The count is kept for each
-- rarity, even when the player picks somebody else or leaves, and starts over once the picked companion is won.
GameConfig.Selector = {
	Price = 2,
	Boost = 3,
	Least = { Legendary = 1.2, Ultimate = 0.4 },
	Pity = { Legendary = 150, Ultimate = 450 },
}

-- Class decides how a companion fights. Melee companions leap at the enemy and strike up close. Ranged ones stay
-- beside their player and shoot. The damage is the same either way.
-- Vfx names how the attack looks (the ATTACKS in src/client/Spells.luau) and Glow is its colour.
-- Model names a character in ReplicatedStorage.Creatures and Scale sets their size; a companion without one is a ball.
-- Image is a profile picture (an rbxassetid). While it is empty the menus draw the model, or a simple face.
-- Summon is a spirit that belongs to the companion: a model that hovers at Place (studs from its owner, -Z is ahead) and
-- strikes along with it. One that Hunts runs to the enemy and does the attacking itself.
-- Ids are saved in player data, so keep them stable, even when a companion changes rarity.
GameConfig.Companions = {
	{ Id = "c1", Name = "Torren", Rarity = "Common", Class = "Melee", Image = "", Model = "Torren", Scale = 0.77,
		Vfx = "Punch", Glow = Color3.fromRGB(255, 118, 48) },
	{ Id = "c2", Name = "Quill", Rarity = "Common", Class = "Ranged", Image = "", Model = "Quill", Scale = 0.75,
		Vfx = "Shot", Glow = Color3.fromRGB(96, 150, 255) },
	{ Id = "c3", Name = "Lucan", Rarity = "Common", Class = "Melee", Image = "", Model = "Lucan", Scale = 0.75,
		Vfx = "Sweep", Glow = Color3.fromRGB(214, 228, 255) },
	{ Id = "c4", Name = "Wren", Rarity = "Rare", Class = "Ranged", Image = "", Model = "Wren", Scale = 0.75,
		Vfx = "Maul", Glow = Color3.fromRGB(150, 226, 150), Summon = { Model = "Ash", Scale = 3, Hunts = true, Place = Vector3.new(-9, 0, 2) } },
	{ Id = "u1", Name = "Tamsin", Rarity = "Legendary", Class = "Ranged", Image = "", Model = "Tamsin", Scale = 0.75,
		Vfx = "Crossfire", Glow = Color3.fromRGB(94, 240, 190) },
	{ Id = "u2", Name = "Ragna", Rarity = "Uncommon", Class = "Melee", Image = "", Model = "Ragna", Scale = 0.75,
		Vfx = "Sweep", Glow = Color3.fromRGB(255, 66, 66) },
	{ Id = "u3", Name = "Orsen", Rarity = "Uncommon", Class = "Ranged", Image = "", Model = "Orsen", Scale = 0.75,
		Vfx = "Snipe", Glow = Color3.fromRGB(90, 190, 255) },
	{ Id = "r1", Name = "Ryo", Rarity = "Rare", Class = "Melee", Image = "", Model = "Ryo", Scale = 0.75,
		Vfx = "Serpent", Glow = Color3.fromRGB(72, 184, 255) },
	{ Id = "r2", Name = "Varek", Rarity = "Rare", Class = "Melee", Image = "", Model = "Varek", Scale = 0.77,
		Vfx = "Cross", Glow = Color3.fromRGB(180, 255, 74) },
	{ Id = "r3", Name = "Maren", Rarity = "Rare", Class = "Ranged", Image = "", Model = "Maren", Scale = 0.75,
		Vfx = "Bolts", Glow = Color3.fromRGB(70, 224, 192) },
	{ Id = "r4", Name = "Ivo", Rarity = "Rare", Class = "Ranged", Image = "", Model = "Ivo", Scale = 0.75,
		Vfx = "Bolts", Glow = Color3.fromRGB(162, 124, 255) },
	{ Id = "r5", Name = "Ambrose", Rarity = "Rare", Class = "Ranged", Image = "", Model = "Ambrose", Scale = 0.75,
		Vfx = "Roses", Glow = Color3.fromRGB(236, 62, 88) },
	{ Id = "r6", Name = "Kohaku", Rarity = "Rare", Class = "Melee", Image = "", Model = "Kohaku", Scale = 0.75,
		Vfx = "Halo", Glow = Color3.fromRGB(255, 206, 72) },
	{ Id = "e1", Name = "Corvin", Rarity = "Epic", Class = "Melee", Image = "", Model = "Corvin", Scale = 0.77,
		Vfx = "Chop", Glow = Color3.fromRGB(176, 124, 255) },
	{ Id = "e2", Name = "Nyra", Rarity = "Epic", Class = "Melee", Image = "", Model = "Nyra", Scale = 0.75,
		Vfx = "Sweep", Glow = Color3.fromRGB(255, 138, 46) },
	{ Id = "e3", Name = "Vesna", Rarity = "Legendary", Class = "Ranged", Image = "", Model = "Vesna", Scale = 0.75,
		Vfx = "Fireball", Glow = Color3.fromRGB(255, 122, 42) },
	{ Id = "e4", Name = "Sable", Rarity = "Epic", Class = "Ranged", Image = "", Model = "Sable", Scale = 0.75,
		Vfx = "Thorns", Glow = Color3.fromRGB(224, 48, 94) },
	{ Id = "e5", Name = "Yorune", Rarity = "Epic", Class = "Ranged", Image = "", Model = "Yorune", Scale = 0.75,
		Vfx = "Foxfire", Glow = Color3.fromRGB(63, 168, 255) },
	{ Id = "e6", Name = "Morwen", Rarity = "Legendary", Class = "Melee", Image = "", Model = "Morwen", Scale = 0.75,
		Vfx = "Reap", Glow = Color3.fromRGB(240, 63, 174) },
	{ Id = "l1", Name = "Captain Marlowe", Rarity = "Legendary", Class = "Ranged", Image = "",
		Model = "Captain Marlowe", Scale = 0.75, Vfx = "Shot", Glow = Color3.fromRGB(255, 214, 120) },
	{ Id = "l2", Name = "Rosalind", Rarity = "Legendary", Class = "Melee", Image = "", Model = "Rosalind", Scale = 0.75,
		Vfx = "Thrust", Glow = Color3.fromRGB(255, 96, 120) },
	{ Id = "l3", Name = "Brannoc", Rarity = "Rare", Class = "Melee", Image = "", Model = "Brannoc", Scale = 0.92,
		Vfx = "Slam", Glow = Color3.fromRGB(47, 224, 204) },
	{ Id = "l4", Name = "Liora", Rarity = "Legendary", Class = "Ranged", Image = "", Model = "Liora", Scale = 0.75,
		Vfx = "Stars", Glow = Color3.fromRGB(127, 212, 255) },
	{ Id = "l5", Name = "Asahi", Rarity = "Legendary", Class = "Melee", Image = "", Model = "Asahi", Scale = 0.75,
		Vfx = "Sunblade", Glow = Color3.fromRGB(255, 181, 46) },
	{ Id = "l6", Name = "Aurelian", Rarity = "Epic", Class = "Melee", Image = "", Model = "Aurelian", Scale = 0.78,
		Vfx = "Lance", Glow = Color3.fromRGB(255, 146, 56) },
	{ Id = "x1", Name = "Amaya", Rarity = "Ultimate", Class = "Melee", Image = "", Model = "Amaya", Scale = 0.8,
		Vfx = "Stormcut", Glow = Color3.fromRGB(255, 212, 84), Summon = { Model = "Storm God", Scale = 1.25, Place = Vector3.new(0, 1.2, 3.2) } },
	{ Id = "x2", Name = "Eiran", Rarity = "Ultimate", Class = "Ranged", Image = "", Model = "Eiran", Scale = 0.8,
		Vfx = "Radiance", Glow = Color3.fromRGB(96, 190, 255), Summon = { Model = "Silent World", Scale = 1.1, Place = Vector3.new(0, 1.6, 2.6) } },
	{ Id = "x3", Name = "Enkaro", Rarity = "Ultimate", Class = "Melee", Image = "", Model = "Enkaro", Scale = 0.82,
		Vfx = "Bloodfire", Glow = Color3.fromRGB(255, 62, 40) },
}
GameConfig.StarterCompanion = "c1"

-- Artifacts are worn by the player. Each is found once and kept for good, and finding it again gives dust. Every slot can
-- look like another artifact the player has found, or like nothing at all, without changing what it does.
-- Values is what each rarity gives. Sets names the five looks, drawn in src/shared/ArtifactModels.luau.
GameConfig.ArtifactSlots = {
	{ Name = "Hat", Stat = "Wisdom", Icon = "🎩", Text = "XP from monsters", Values = { Common = 0.1, Uncommon = 0.2, Rare = 0.35, Epic = 0.6, Legendary = 1 } },
	{ Name = "Necklace", Stat = "Fortune", Icon = "📿", Text = "money from monsters", Values = { Common = 0.1, Uncommon = 0.2, Rare = 0.35, Epic = 0.6, Legendary = 1 } },
	{ Name = "Bracelet", Stat = "Haste", Icon = "⭕", Text = "team attack speed", Values = { Common = 0.03, Uncommon = 0.05, Rare = 0.08, Epic = 0.12, Legendary = 0.18 } },
	{ Name = "Weapon", Stat = "Might", Icon = "⚔️", Text = "team damage", Values = { Common = 0.06, Uncommon = 0.12, Rare = 0.2, Epic = 0.32, Legendary = 0.5 } },
}
GameConfig.ArtifactNames = {
	Common = { Hat = "Wanderer's Straw Hat", Necklace = "Prayer Beads", Bracelet = "Rope Bracelet", Weapon = "Oak Training Sword" },
	Uncommon = { Hat = "Ranger's Feather Cap", Necklace = "Wolf Fang Necklace", Bracelet = "Ivy Bracelet", Weapon = "Hunter's Twin Blades" },
	Rare = { Hat = "Frosthorn Helm", Necklace = "Glacier Pendant", Bracelet = "Icebound Bracer", Weapon = "Winterfang" },
	Epic = { Hat = "Nightveil Hat", Necklace = "Crescent Amulet", Bracelet = "Shade Bangles", Weapon = "Moonreaper" },
	Legendary = { Hat = "Crown of the First Sun", Necklace = "Heart of Dawn", Bracelet = "Sunforged Bracer", Weapon = "Dawnbreaker" },
}
-- Bosses drop artifacts with BossChance, and any monster with Chance. Rarities follow the gear odds of the zone. A repeat
-- gives RepeatDust times the usual dust for its rarity.
GameConfig.ArtifactDrops = { BossChance = 0.5, Chance = 0.0015, RepeatDust = 4 }
GameConfig.Artifacts = {}
for _, rarity in { "Common", "Uncommon", "Rare", "Epic", "Legendary" } do
	for _, slot in GameConfig.ArtifactSlots do
		table.insert(GameConfig.Artifacts, { Id = "Artifact_" .. slot.Name .. "_" .. rarity, Name = GameConfig.ArtifactNames[rarity][slot.Name], Slot = slot.Name, Rarity = rarity })
	end
end

-- Every companion attacks once a second with a small critical chance before equipment.
-- A critical hit deals this much extra damage (1 = double damage).
GameConfig.BaseStats = { Speed = 1, Crit = 0.05, CritDamage = 1 }

-- What each equipment slot improves, by rarity. Attack and Speed are bonuses to the base; Crit is added chance.
GameConfig.GearSlots = {
	{ Name = "Weapon", Stat = "Attack", Icon = "🗡️", Values = { Common = 0.1, Uncommon = 0.18, Rare = 0.3, Epic = 0.5, Legendary = 0.9 } },
	{ Name = "Necklace", Stat = "Crit", Icon = "📿", Values = { Common = 0.04, Uncommon = 0.07, Rare = 0.11, Epic = 0.17, Legendary = 0.25 } },
	{ Name = "Ring", Stat = "Attack", Icon = "💍", Values = { Common = 0.05, Uncommon = 0.09, Rare = 0.15, Epic = 0.25, Legendary = 0.45 } },
	{ Name = "Charm", Stat = "Speed", Icon = "🍀", Values = { Common = 0.04, Uncommon = 0.07, Rare = 0.11, Epic = 0.17, Legendary = 0.28 } },
}

-- Placeholder pieces: one per slot and rarity, with ids such as "Weapon_Rare". Ids are saved in player data.
GameConfig.Gear = {}
for _, rarity in { "Common", "Uncommon", "Rare", "Epic", "Legendary" } do
	for _, slot in GameConfig.GearSlots do
		table.insert(GameConfig.Gear, { Id = slot.Name .. "_" .. rarity, Name = rarity .. " " .. slot.Name, Slot = slot.Name, Rarity = rarity })
	end
end

-- A gear roll costs this share of a companion roll.
GameConfig.GearPriceShare = 0.5

GameConfig.Training = { MaxLevel = 4000, DamageGrowth = 1.09, BaseCost = 40, CostGrowth = 1.16, MaxPerPress = 100 }
-- How many levels one press can buy. The menus let the player pick; huge means as many as the cash
-- allows, up to MaxPerPress.
GameConfig.LevelSteps = { 1, 5, 10, math.huge }
GameConfig.PerkSteps = { 1, 10, 25, 100, math.huge } -- the same for rebirth upgrades

-- Extra copies of a companion raise its star level by themselves. Copies counts every extra copy so far, and Attack is
-- the total bonus at that star. Copies that paid for a star stay with the companion; later ones can go to the Forge.
GameConfig.Stars = {
	{ Copies = 1, Attack = 0.1 },
	{ Copies = 3, Attack = 0.25 },
	{ Copies = 6, Attack = 0.45 },
	{ Copies = 10, Attack = 0.7 },
	{ Copies = 15, Attack = 1 },
}

-- What a companion learns, and the level it learns it at. 1 changes every attack, 2 is its first big ability and 3 is its
-- ultimate, set further down. Legendary companions have a 4 as well, and Ultimate ones 4, 5 and 6.
-- When adding a companion, make each ability matter more than the one learned before it.
-- Power is a share of its attack, Targets is how many enemies are hit besides the one it is fighting, and Radius is in
-- studs. Abilities with Every are used again after that many seconds.
--   Splash: every attack also hits enemies around the target.
--   Chain: every attack jumps on from enemy to enemy, up to Radius each time.
--   Cast: a big attack on the target and enemies around it. With Waves it strikes again, every Gap seconds, for as long as
--     any of them is still standing.
--   Flicker: the companion vanishes and appears beside one enemy after another, Strikes times, Gap seconds apart.
--   Storm: for Duration seconds everything around the companion is hit once every Tick seconds.
--   Buff: for Duration seconds the companion deals Self more damage, and every hero in the group Power more.
--   Echo: the companion's summon strikes the same enemy with every attack.
--   Blessing: while it is on the team, every hero in the group deals this much more damage.
-- Look and Burst pick how it is drawn (the CASTS and STORMS in src/client/Spells.luau).
-- A companion without its own entry uses the one named after its class.
GameConfig.AbilityLevels = { 10, 25, 100, 50, 75, 90 }
GameConfig.Abilities = {
	Melee = {
		{ Name = "Cleave", Kind = "Splash", Power = 0.4, Targets = 2, Radius = 18 },
		{ Name = "Whirlwind", Kind = "Cast", Power = 3, Every = 8, Targets = 4, Radius = 22, Look = "Whirl" },
	},
	Ranged = {
		{ Name = "Ricochet", Kind = "Chain", Power = 0.4, Targets = 2, Radius = 22 },
		{ Name = "Volley", Kind = "Cast", Power = 3, Every = 8, Targets = 4, Radius = 24, Look = "Barrage" },
	},
	c1 = { -- Torren
		{ Name = "Cinder Spray", Kind = "Splash", Power = 0.4, Targets = 2, Radius = 18 },
		{ Name = "Molten Quake", Kind = "Cast", Power = 3, Every = 8, Targets = 4, Radius = 22, Look = "Eruption", Burst = "SpellFire" },
	},
	c2 = { -- Quill
		{ Name = "Trick Shot", Kind = "Chain", Power = 0.4, Targets = 2, Radius = 22 },
		{ Name = "Closing Argument", Kind = "Cast", Power = 3, Every = 8, Targets = 4, Radius = 24, Look = "Barrage" },
	},
	c3 = { -- Lucan
		{ Name = "Sabre Sweep", Kind = "Splash", Power = 0.4, Targets = 2, Radius = 18 },
		{ Name = "Cavalry Charge", Kind = "Cast", Power = 3, Every = 8, Targets = 4, Radius = 22, Look = "Whirl" },
	},
	c4 = { -- Wren
		{ Name = "Pack Instinct", Kind = "Chain", Power = 0.4, Targets = 3, Radius = 22 },
		{ Name = "Call the Pack", Kind = "Cast", Power = 3, Every = 8, Targets = 5, Radius = 26, Look = "Each" },
	},
	u1 = { -- Tamsin
		{ Name = "Rebound", Kind = "Chain", Power = 0.5, Targets = 4, Radius = 24 },
		{ Name = "Blink Barrage", Kind = "Flicker", Power = 0.8, Every = 9, Strikes = 8, Gap = 0.16, Targets = 7, Radius = 30, Look = "Shots" },
		[4] = { Name = "Dead Center", Kind = "Storm", Power = 0.9, Every = 14, Duration = 3.6, Tick = 0.3, Targets = 11, Radius = 34, Look = "Gunspin" },
	},
	u2 = { -- Ragna
		{ Name = "Red Harvest", Kind = "Splash", Power = 0.4, Targets = 2, Radius = 18 },
		{ Name = "Wolf Moon", Kind = "Cast", Power = 3, Every = 8, Targets = 4, Radius = 22, Look = "Meteor", Burst = "SpellSpark" },
	},
	u3 = { -- Orsen
		{ Name = "Overpenetrate", Kind = "Chain", Power = 0.4, Targets = 2, Radius = 22 },
		{ Name = "Full Salvo", Kind = "Cast", Power = 3, Every = 8, Targets = 4, Radius = 24, Look = "Each" },
	},
	r1 = { -- Ryo
		{ Name = "Coiling Strike", Kind = "Chain", Power = 0.4, Targets = 2, Radius = 22 },
		{ Name = "Serpent Storm", Kind = "Cast", Power = 3, Every = 8, Targets = 4, Radius = 24, Look = "Each" },
	},
	r2 = { -- Varek
		{ Name = "Twin Cleave", Kind = "Splash", Power = 0.4, Targets = 3, Radius = 18 },
		{ Name = "Blade Dance", Kind = "Cast", Power = 2.2, Every = 6, Targets = 4, Radius = 22, Look = "Whirl" },
	},
	r3 = { -- Maren
		{ Name = "Arc Light", Kind = "Chain", Power = 0.35, Targets = 3, Radius = 22 },
		{ Name = "Tidal Barrage", Kind = "Cast", Power = 2.8, Every = 8, Targets = 5, Radius = 26, Look = "Barrage" },
	},
	r4 = { -- Ivo
		{ Name = "Echoing Toll", Kind = "Chain", Power = 0.35, Targets = 3, Radius = 22 },
		{ Name = "Requiem", Kind = "Cast", Power = 2.8, Every = 8, Targets = 5, Radius = 26, Look = "Barrage" },
	},
	r5 = { -- Ambrose
		{ Name = "Scattered Petals", Kind = "Splash", Power = 0.4, Targets = 3, Radius = 20 },
		{ Name = "Thorned Bower", Kind = "Cast", Power = 3, Every = 8, Targets = 4, Radius = 24, Look = "Eruption", Burst = "SpellSpark" },
	},
	r6 = { -- Kohaku
		{ Name = "Ring Dance", Kind = "Splash", Power = 0.4, Targets = 3, Radius = 18 },
		{ Name = "Festival of Blades", Kind = "Cast", Power = 2.2, Every = 6, Targets = 4, Radius = 22, Look = "Whirl" },
	},
	e1 = { -- Corvin
		{ Name = "Ghost Flames", Kind = "Splash", Power = 0.45, Targets = 3, Radius = 18 },
		{ Name = "Moonfall", Kind = "Cast", Power = 4, Every = 10, Targets = 5, Radius = 24, Look = "Meteor", Burst = "SpellGhost" },
	},
	e2 = { -- Nyra
		{ Name = "Wide Arc", Kind = "Splash", Power = 0.45, Targets = 3, Radius = 20 },
		{ Name = "Ember Cyclone", Kind = "Cast", Power = 3, Every = 7, Targets = 5, Radius = 24, Look = "Whirl", Burst = "SpellFire" },
	},
	e3 = { -- Vesna
		{ Name = "Wildfire", Kind = "Splash", Power = 0.55, Targets = 4, Radius = 22 },
		{ Name = "Meteor", Kind = "Cast", Power = 5, Every = 10, Targets = 7, Radius = 28, Look = "Meteor", Burst = "SpellFire" },
		[4] = { Name = "Phoenix Heart", Kind = "Buff", Power = 0.2, Self = 0.6, Every = 20, Duration = 10 },
	},
	e4 = { -- Sable
		{ Name = "Creeping Thorns", Kind = "Splash", Power = 0.4, Targets = 4, Radius = 20 },
		{ Name = "Black Garden", Kind = "Cast", Power = 3.5, Every = 9, Targets = 6, Radius = 26, Look = "Eruption", Burst = "SpellFeathers" },
	},
	e5 = { -- Yorune
		{ Name = "Will-o-Wisp", Kind = "Chain", Power = 0.45, Targets = 3, Radius = 22 },
		{ Name = "Nine Lanterns", Kind = "Cast", Power = 3.5, Every = 9, Targets = 6, Radius = 26, Look = "Rain" },
	},
	e6 = { -- Morwen
		{ Name = "Severance", Kind = "Splash", Power = 0.55, Targets = 4, Radius = 22 },
		{ Name = "Black Harvest", Kind = "Cast", Power = 3.5, Every = 7, Targets = 6, Radius = 26, Look = "Whirl", Burst = "SpellFeathers" },
		[4] = { Name = "Raven Cyclone", Kind = "Storm", Power = 0.75, Every = 12, Duration = 6, Tick = 0.4, Targets = 9, Radius = 24, Look = "Cyclone" },
	},
	l1 = { -- Captain Marlowe
		{ Name = "Ricochet", Kind = "Chain", Power = 0.5, Targets = 4, Radius = 24 },
		{ Name = "Broadside", Kind = "Cast", Power = 4, Every = 8, Targets = 6, Radius = 28, Look = "Barrage" },
		[4] = { Name = "All Hands on Deck", Kind = "Buff", Power = 0.35, Self = 0.35, Every = 20, Duration = 10 },
	},
	l2 = { -- Rosalind
		{ Name = "Piercing Lunge", Kind = "Chain", Power = 0.55, Targets = 3, Radius = 22 },
		{ Name = "Thousand Petals", Kind = "Cast", Power = 3.4, Every = 6, Targets = 6, Radius = 26, Look = "Petals" },
		[4] = { Name = "Scarlet Step", Kind = "Flicker", Power = 1.3, Every = 11, Strikes = 8, Gap = 0.18, Targets = 7, Radius = 30, Look = "Cuts" },
	},
	l3 = { -- Brannoc
		{ Name = "Aftershock", Kind = "Splash", Power = 0.4, Targets = 3, Radius = 20 },
		{ Name = "Earthshatter", Kind = "Cast", Power = 3.6, Every = 10, Targets = 4, Radius = 24, Look = "Eruption", Burst = "SpellCrack" },
	},
	l4 = { -- Liora
		{ Name = "Stardust", Kind = "Splash", Power = 0.5, Targets = 4, Radius = 22 },
		{ Name = "Starfall", Kind = "Cast", Power = 4, Every = 8, Targets = 7, Radius = 28, Look = "Rain" },
		[4] = { Name = "Endless Night Sky", Kind = "Cast", Power = 2.6, Every = 13, Targets = 10, Radius = 36, Look = "Rain", Waves = 4, Gap = 0.8 },
	},
	l5 = { -- Asahi
		{ Name = "Dawnlight", Kind = "Splash", Power = 0.55, Targets = 2, Radius = 13 },
		{ Name = "Rising Sun", Kind = "Cast", Power = 5.5, Every = 10, Targets = 11, Radius = 40, Look = "Sunrise", Burst = "SpellFire" },
		[4] = { Name = "High Noon", Kind = "Buff", Power = 0.25, Self = 0.6, Every = 20, Duration = 10 },
	},
	l6 = { -- Aurelian
		{ Name = "Burning Wake", Kind = "Chain", Power = 0.45, Targets = 3, Radius = 22 },
		{ Name = "Pillars of Dawn", Kind = "Cast", Power = 2.7, Every = 6, Targets = 5, Radius = 24, Look = "Each" },
	},
	x1 = { -- Amaya
		{ Name = "Skyrender", Kind = "Chain", Power = 0.6, Targets = 5, Radius = 26 },
		{ Name = "Eight Thunders", Kind = "Cast", Power = 6, Every = 8, Targets = 8, Radius = 32, Look = "Thunder" },
		[4] = { Name = "Stormstep", Kind = "Flicker", Power = 1.8, Every = 12, Strikes = 12, Gap = 0.15, Targets = 11, Radius = 44, Look = "Cuts" },
		[5] = { Name = "Heart of the Tempest", Kind = "Blessing", Power = 0.2 },
		[6] = { Name = "Storm God's Blade", Kind = "Echo", Power = 0.8 },
	},
	x2 = { -- Eiran
		{ Name = "Shattered Light", Kind = "Splash", Power = 0.7, Targets = 2, Radius = 13 },
		{ Name = "Horizon of the First Dawn", Kind = "Cast", Power = 6, Every = 9, Targets = 12, Radius = 44, Look = "Horizon", Burst = "SpellStar" },
		[4] = { Name = "Sky of Swords", Kind = "Cast", Power = 3, Every = 13, Targets = 11, Radius = 40, Look = "Swords", Waves = 5, Gap = 0.8 },
		[5] = { Name = "Ancient Covenant", Kind = "Blessing", Power = 0.2 },
		[6] = { Name = "Weight of the World", Kind = "Echo", Power = 0.8 },
	},
	x3 = { -- Enkaro
		{ Name = "Blood Links", Kind = "Chain", Power = 0.6, Targets = 5, Radius = 24 },
		{ Name = "Burning Shackles", Kind = "Cast", Power = 6, Every = 8, Targets = 8, Radius = 32, Look = "Shackles", Burst = "SpellFire" },
		[4] = { Name = "Rite of Boiling Blood", Kind = "Buff", Power = 0.35, Self = 0.7, Every = 20, Duration = 10 },
		[5] = { Name = "Chains of the Pit", Kind = "Storm", Power = 1.1, Every = 14, Duration = 6, Tick = 0.4, Targets = 12, Radius = 36, Look = "Chains" },
		[6] = { Name = "Oath Written in Blood", Kind = "Blessing", Power = 0.25 },
	},
}

-- Every companion gets a bonus each time it reaches another Every levels, for as long as it keeps the level.
--   Attack: multiplies its own attack.
--   Team: everyone on the team deals this much more damage. These add up.
--   Cast and Ultimate: its abilities, or its ultimate, are ready this much sooner. These add up to at most MostSooner,
--     and after that the companion gets Attack instead.
-- Companions take turns with the Orders below, so they do not all grow the same way.
GameConfig.Milestones = {
	Every = 50,
	MostSooner = 0.4,
	Attack = 1.25,
	Team = 0.06,
	Cast = 0.08,
	Ultimate = 0.08,
	Orders = {
		{ "Attack", "Team", "Cast", "Attack", "Ultimate", "Team" },
		{ "Team", "Attack", "Ultimate", "Attack", "Team", "Cast" },
		{ "Attack", "Cast", "Attack", "Team", "Attack", "Ultimate" },
		{ "Team", "Ultimate", "Attack", "Team", "Cast", "Attack" },
	},
}

-- Evolution moves a companion with every star up one rarity, for essence. Every summoned companion gives essence. An evolved
-- companion keeps its own abilities and has Power of the attack of a companion born in that rarity, once for each time it
-- evolved. UltimatePower replaces the last step on the way into Ultimate.
GameConfig.Evolution = {
	Power = 0.85,
	UltimatePower = 0.6,
	Essence = { Common = 1, Uncommon = 2, Rare = 5, Epic = 15, Legendary = 60, Ultimate = 300 },
	Cost = { Common = 150, Uncommon = 400, Rare = 1200, Epic = 4000, Legendary = 15000 },
}

-- Each companion's ultimate: its name, how it is drawn (the LOOKS in src/client/Ultimates.luau) and its particles.
-- Power, Impact and Length replace the usual ones in GameConfig.Ultimate. Model is the giant a Colossus shows, Scale its
-- size, and Out how far beyond the middle of the arena it stands, in studs. With Waves, whatever survives is struck that many
-- times more for WavePower, every Gap seconds.
GameConfig.Ultimates = {
	Melee = { "Final Strike", "Blades", "SpellSpark" },
	Ranged = { "Final Volley", "Storm", "SpellSpark" },
	c1 = { "Molten Uprising", "Pillars", "SpellFire" },
	c2 = { "Final Verdict", "Pillars", "SpellSpark" },
	c3 = { "Grand Charge", "Blades", "SpellSpark" },
	c4 = { "Night of the Pack", "Pack", "SpellSpark" },
	u1 = { "Last Dance", "Blades", "SpellSpark" },
	u2 = { "Blood Moon Rite", "Nova", "SpellFire" },
	u3 = { "Bombardment", "Storm", "SpellFire" },
	r1 = { "Dragon Tide", "Wave", "SpellSpark" },
	r2 = { "Thousand Cuts", "Blades", "SpellSpark" },
	r3 = { "Abyssal Tide", "Wave", "SpellSpark" },
	r4 = { "Funeral Bells", "Nova", "SpellGhost" },
	r5 = { "Eternal Bloom", "Vortex", "SpellSpark" },
	r6 = { "Wheel of Heaven", "Vortex", "SpellStar" },
	e1 = { "Lunar Collapse", "Nova", "SpellGhost" },
	e2 = { "Sea of Embers", "Wave", "SpellFire" },
	e3 = { "Rain of Fire", "Storm", "SpellFire" },
	e4 = { "World of Thorns", "Vortex", "SpellFeathers" },
	e5 = { "Parade of Spirits", "Storm", "SpellGhost" },
	e6 = { "The Last Harvest", "Blades", "SpellFeathers" },
	l1 = { "All Cannons Fire", "Storm", "SpellFire" },
	l2 = { "Scarlet Finale", "Blades", "SpellSpark" },
	l3 = { "World Splitter", "Nova", "SpellCrack" },
	l4 = { "Falling Heavens", "Storm", "SpellStar" },
	l5 = { "Dawn Without End", "Nova", "SpellFire" },
	l6 = { "Judgement of Flame", "Pillars", "SpellFire" },
	x1 = { "Wrath of the Storm God", "Colossus", "SpellSpark", Power = 40, Impact = 2, Length = 3.2, Model = "Storm God", Scale = 7.5, Out = 60 },
	x2 = { "The World's First Judgement", "Colossus", "SpellStar", Power = 40, Impact = 2, Length = 3.4, Model = "World Cradle", Scale = 5.5, Out = 34, Waves = 3, Gap = 0.9, WavePower = 5 },
	x3 = { "A Thousand Burning Chains", "Inferno", "SpellFire", Power = 42, Impact = 2, Length = 3.2 },
}

-- Slot 1 is free.
GameConfig.Slots = {
	{ Level = 1, Cost = 0 },
	{ Level = 3, Cost = 250 },
	{ Level = 7, Cost = 1500 },
	{ Level = 12, Cost = 5000 },
}

-- Level 0 means no magnet pet: money is picked up by walking over it.
GameConfig.WalkPickupRadius = 7
GameConfig.MagnetPet = {
	{ Cost = 250, Radius = 16 },
	{ Cost = 1500, Radius = 26 },
	{ Cost = 6000, Radius = 38 },
	{ Cost = 25000, Radius = 55 },
}

-- AbilityRange is how far from the target enemies are considered for abilities. Chains can use all of it.
-- Each companion picks its own enemy. One that could kill an enemy alone within SoloKillTime seconds goes for one that
-- nobody else has taken; weaker ones gang up. Travel is how long a melee companion may take to leap to a new enemy.
GameConfig.Combat = { AutoRange = 45, TargetRange = 70, AbilityRange = 70, Tick = 0.1, SoloKillTime = 3, Travel = 0.35, MaxDamageNumbers = 18 }

-- When each kind of attack strikes, as shares of the swing. Its damage lands on the last strike.
GameConfig.Strikes = {
	Chop = { 0.1 }, Slam = { 0.1 }, Sweep = { 0.06, 0.46 }, Cross = { 0.06, 0.46 }, Thrust = { 0.08, 0.28, 0.52 }, Serpent = { 0.5 },
	Punch = { 0.08, 0.24, 0.5 }, Halo = { 0.06, 0.46 }, Reap = { 0.06, 0.46 }, Sunblade = { 0.1 }, Stormcut = { 0.06, 0.46 }, Bloodfire = { 0.06, 0.46 }, Lance = { 0.08, 0.28, 0.52 },
}
GameConfig.RangedImpact = 0.4 -- ranged shots leave at the start of the attack and arrive about here
GameConfig.CastImpact = 0.45 -- seconds until a cast's damage lands

-- Ultimates hit every enemy in the arena, and a boss only if it is being fought. At least Gap seconds pass between two
-- of the same player's automatic ones, and they wait for MinTargets enemies (or a boss) so they are never wasted.
GameConfig.Ultimate = { Every = 90, FirstWait = 20, Power = 20, Gap = 10, ManualGap = 1, MinTargets = 4, Impact = 1.2, Length = 1.7 }
-- Limits on attack effects: the most glowing blocks on screen, and how far away an attack is still drawn, in studs.
GameConfig.Vfx = { MaxBlocks = 340, ViewDistance = 140 }
GameConfig.Drops = { Lifetime = 90, MaxPerPlayer = 120 }

-- Each zone has one boss at its far end. Its health, cash and XP are multiples of a normal monster of its level.
-- Companions only attack it once the player clicks it. After a kill it stays away for RespawnTime, even if the player
-- leaves the zone and comes back.
GameConfig.Boss = {
	LevelsAboveZone = 1,
	Health = 20,
	Cash = 20,
	Xp = 15,
	GearDropChance = 1, -- shared by damage dealt, like every other reward
	RespawnTime = 120,
	Width = 12,
}

-- A rebirth starts the run over (cash, player level, zones and companion levels) and pays coins for the furthest zone.
-- Companions, stars, gear, slots, the magnet pet and dust stay. Each run must open at least MinZones new zones.
-- A run with a head start begins with the money for StartRolls rolls there, and companions at StartLevel times the
-- level of the monsters.
GameConfig.Rebirth = { Zone = 10, MinZones = 5, Coins = 12, CoinGrowth = 1.17, StartRolls = 25, StartLevel = 0.75 }
-- What the coins buy, for the whole account and for good. Factor multiplies once per level; Step adds.
GameConfig.Perks = {
	{ Id = "might", Name = "Might", Icon = "⚔️", Text = "companion damage", Factor = 1.25, Cost = 4, CostGrowth = 1.5 },
	{ Id = "fortune", Name = "Fortune", Icon = "💰", Text = "money from monsters", Factor = 1.2, Cost = 3, CostGrowth = 1.5 },
	{ Id = "wisdom", Name = "Wisdom", Icon = "📘", Text = "XP from monsters", Factor = 1.2, Cost = 2, CostGrowth = 1.5 },
	{ Id = "haste", Name = "Haste", Icon = "⚡", Text = "attack speed", Step = 0.03, Max = 15, Cost = 5, CostGrowth = 1.6 },
	{ Id = "swift", Name = "Swift feet", Icon = "👟", Text = "walking speed", Step = 0.06, Max = 10, Cost = 2, CostGrowth = 1.5 },
	{ Id = "start", Name = "Head start", Icon = "🚩", Text = "of your furthest zone open from the start", Step = 0.05, Max = 14, Cost = 6, CostGrowth = 1.9 },
}

-- How many players can group up, and how many seconds an invite stays open.
GameConfig.Group = { Size = 4, InviteTime = 60 }

-- Borrowing a hero: how many friends are looked up, how many of each one's heroes are shown, and how long that list is
-- kept, in seconds.
GameConfig.Borrow = { Friends = 60, Heroes = 10, Refresh = 60 }

-- A zone's recommended damage kills one of its middling monsters in this many seconds.
GameConfig.RecommendedKill = 5

-- How many heroes a player can put on their profile.
GameConfig.Showcase = 4

-- The damage charts look back about this many seconds.
GameConfig.DamageMemory = 40

-- Every sound (see src/client/Sounds.luau). Layers start together, or Wait seconds later, and count as one sound. It fades out
-- after Length seconds. While one plays, another with a lower Rank stays silent. To swap a sound, change its Id.
-- The ones here by Id are from Pro Sound Effects and APM Music, whose libraries Roblox licenses for every experience.
-- A sound with a File uses the Sound of that name once it has been imported (assets/Sounds to import), and its Id until then.
GameConfig.MaxVolume = 0.5
GameConfig.Sounds = {
	Click = { File = "GG_Click", Rank = 0, Length = 0.3, Layers = { { Id = 9119668978, Volume = 0.16, Speed = 0.8 } } }, -- a hollow pop
	Open = { File = "GG_Open", Rank = 0, Length = 0.5, Layers = { { Id = 9119668978, Volume = 0.2, Speed = 0.65 } } }, -- a window opens
	Confirm = { File = "GG_Confirm", Rank = 1, Length = 0.6, Layers = { { Id = 9119975775, Volume = 0.25 } } }, -- soft temple blocks
	Deny = { File = "GG_Deny", Rank = 1, Length = 0.6, Layers = { { Id = 9119975775, Volume = 0.25, Speed = 0.6 } } },
	Notify = { File = "GG_Notify", Rank = 1, Length = 0.9, Layers = { { Id = 9119979594, Volume = 0.25, Speed = 0.85 } } },
	Pack = { File = "GG_Pack", Rank = 1, Length = 0.6, Layers = { { Id = 9117230665, Volume = 0.3, Speed = 0.85 } } }, -- a card pack is torn open
	Flip = { File = "GG_Flip", Rank = 1, Length = 0.5, Layers = { { Id = 9118835802, Volume = 0.35, Speed = 0.9 } } }, -- one card turns over
	Deck = { File = "GG_Deck", Rank = 1, Length = 0.6, Layers = { { Id = 9118835802, Volume = 0.35, Speed = 0.7 } } }, -- the cards land on the table
	Buy = { Rank = 1, Length = 1.6, Layers = { { Id = 9113728049, Volume = 0.4 }, { Id = 9125485591, Volume = 0.22, Wait = 0.14 } } }, -- a till drawer, then its bell
	Invite = { File = "GG_Invite", Rank = 2, Length = 2, Layers = { { Id = 9114132512, Volume = 0.35 } } }, -- one wooden door chime
	Ultimate = { Rank = 2, Length = 1.8, Layers = { { Id = 9125646918, Volume = 0.35, Speed = 0.8 } } }, -- a low magic whoosh
	Learn = { File = "GG_Learn", Rank = 3, Length = 2.4, Layers = { { Id = 9116394876, Volume = 0.35, Speed = 0.9 } } },
	LevelUp = { Rank = 4, Length = 1, Layers = { { Id = 125706237686412, Volume = 0.45 } } }, -- a glistening harp
	Legendary = { Rank = 5, Length = 4.5, Layers = { { Id = 1840525342, Volume = 0.45 } } }, -- a harp glissando
	Triumph = { Rank = 6, Length = 6, Layers = { { Id = 1836473422, Volume = 0.45 } } }, -- a victory fanfare, for Ultimate heroes and rebirths
}

-- Chance that a kill drops a piece of equipment. Its rarity uses the odds of the best gacha tier open in the zone the monster is in.
GameConfig.GearDropChance = 0.01

-- Dust comes from recycling spare gear and extra companion copies, and buys any item outright.
-- Keep Recycle far below Price, or players could turn a profit going back and forth.
GameConfig.Dust = {
	Recycle = { Common = 2, Uncommon = 5, Rare = 15, Epic = 50, Legendary = 250, Ultimate = 1500 },
	Price = { Common = 10, Uncommon = 25, Rare = 100, Epic = 600, Legendary = 3000, Ultimate = 20000 },
}

-- Combining uses up spares of one item for a chance at the next rarity. A miss gives one copy back.
-- Legendary is left out on purpose: the only ways to an Ultimate are summoning, dust and evolution.
GameConfig.Combine = {
	Copies = 3,
	Chance = { Common = 0.6, Uncommon = 0.45, Rare = 0.3, Epic = 0.15 },
}

-- Robux products that grant roll tickets. Create them in the Creator Dashboard and paste the ids here.
-- While an id is 0 its button stays hidden.
GameConfig.TicketProducts = {
	{ ProductId = 0, Tickets = 1 },
	{ ProductId = 0, Tickets = 10 },
}

-- The dev panel always works in Studio and for the owner of the published game.
-- Add other testers' user ids here.
GameConfig.DevUserIds = {}

-- The ultimate joins each companion's list as its third ability.
for id, list in GameConfig.Abilities do
	local ultimate = GameConfig.Ultimates[id]
	list[3] = {
		Name = ultimate[1], Kind = "Ultimate", Look = ultimate[2], Burst = ultimate[3],
		Power = ultimate.Power or GameConfig.Ultimate.Power, Every = GameConfig.Ultimate.Every, Targets = 0, Radius = 0,
		Impact = ultimate.Impact or GameConfig.Ultimate.Impact, Length = ultimate.Length or GameConfig.Ultimate.Length,
		Model = ultimate.Model, Scale = ultimate.Scale, Out = ultimate.Out,
		Waves = ultimate.Waves, Gap = ultimate.Gap, WavePower = ultimate.WavePower,
	}
end

return GameConfig
