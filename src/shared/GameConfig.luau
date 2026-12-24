-- Every tunable number in the game lives here. Balance changes should not need code changes.
local GameConfig = {}

GameConfig.StartingCash = 0
-- High enough that nobody gets there. They only keep the numbers inside what a computer can store.
GameConfig.MaxPlayerLevel = 4000
GameConfig.MaxCash = 1e300
GameConfig.MaxZone = 1000
GameConfig.DamagePerPlayerLevel = 0.04
-- Every so many player levels the whole party gets a bonus, in this order and then from the top again. Attack multiplies what
-- came before, the others add up. Once one has reached its Most, its turn gives attack instead.
GameConfig.PlayerBonuses = {
	Every = 10,
	Cycle = { { "Attack", 0.1 }, { "Crit", 0.05 }, { "Speed", 0.05 }, { "Attack", 0.1 }, { "CritDamage", 0.25 }, { "Cooldown", 0.03 } },
	Most = { Crit = 0.25, Speed = 0.25, Cooldown = 0.15 },
}

-- Mob stats at level 1, and how much each further level multiplies them. On top of that every new zone multiplies them by
-- ZoneHealth and ZoneCash, so moving on is always a clear step up in both danger and pay.
GameConfig.Mob = {
	Health = 18.2,
	HealthGrowth = 1.11,
	ZoneHealth = 1.2,
	ZoneCash = 1.15,
	Cash = 9,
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
		Art = "Oak", Theme = "Oakwood Glade", Mobs = { "Kobold", "Timber Wolf", "Stag Beetle", "Basilisk" }, Boss = "Mossback Troll" },
	{ Name = "Zone 2", MinLevel = 6, MaxLevel = 10, UnlockCost = 130, MobCount = 12, RollPrice = 50, Color = Color3.fromRGB(150, 196, 104),
		Art = "Blossom", Theme = "Blossom Vale", Mobs = { "Grove Spider", "Griffin", "Peryton", "River Drake" }, Boss = "Great Chimera" },
	{ Name = "Zone 3", MinLevel = 11, MaxLevel = 15, UnlockCost = 450, MobCount = 12, RollPrice = 85, Color = Color3.fromRGB(214, 228, 240),
		Art = "Frost", Theme = "Frostfall Expanse", Mobs = { "Glacier Wolf", "Sabertooth", "Boulder Drake", "Frost Wyvern" }, Boss = "Elder Wyrm" },
	{ Name = "Zone 4", MinLevel = 16, MaxLevel = 20, UnlockCost = 1200, MobCount = 12, RollPrice = 150, Color = Color3.fromRGB(70, 62, 108),
		Art = "Glow", Theme = "Glowshade Hollow", Mobs = { "Bat Wolf", "Cave Spider", "Crystal Golem", "Manticore" }, Boss = "Cerberus" },
	{ Name = "Zone 5", MinLevel = 21, MaxLevel = 24, UnlockCost = 2400, MobCount = 12, RollPrice = 240, Color = Color3.fromRGB(86, 68, 62),
		Art = "Scorched", Theme = "Scorched Wastes", Mobs = { "Ember Raptor", "Lava Golem", "Phoenix", "Lava Dragon" }, Boss = "Infernal Dragon" },
}

-- Past the zones above the game builds more by itself, repeating the same five themes in new colours and layouts.
-- Costs count kills of the new zone's first monster. HueShift turns the colours a little further on each round.
-- Each round of the five also has the next mood, which goes before the theme's name and changes the air a little: Light
-- multiplies the brightness, Density and Haze thicken the mist, and Tint colours the picture (see src/client/Skies.luau).
GameConfig.Endless = { LevelsPerZone = 3, UnlockKills = 30, RollKills = 6, HueShift = 0.13, Moods = {
	{ Name = "", Light = 1, Density = 0, Haze = 0, Tint = Color3.fromRGB(255, 255, 255) },
	{ Name = "Misty ", Light = 0.92, Density = 0.08, Haze = 1.4, Tint = Color3.fromRGB(240, 248, 255) },
	{ Name = "Golden ", Light = 1.05, Density = 0.02, Haze = 0.6, Tint = Color3.fromRGB(255, 234, 200) },
	{ Name = "Moonlit ", Light = 0.7, Density = 0.03, Haze = 0.4, Tint = Color3.fromRGB(206, 216, 255) },
} }

-- The level badge on the screen looks rarer from each of these levels on.
GameConfig.LevelBadges = {
	{ Level = 1, Rarity = "Common" }, { Level = 10, Rarity = "Uncommon" }, { Level = 25, Rarity = "Rare" }, { Level = 50, Rarity = "Epic" },
	{ Level = 100, Rarity = "Legendary" }, { Level = 200, Rarity = "Mythic" }, { Level = 400, Rarity = "Ultimate" },
}

-- Creature models are saved this many studs wide on average, and grow to fit the width of each mob.
GameConfig.CreatureSpan = 4

GameConfig.RarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Ultimate" }
-- Equipment ends in the red Mythic instead, which is worth as much as an Ultimate and is just as hard to find.
GameConfig.GearRarities = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }
GameConfig.Rarities = {
	Common = { Damage = 6, Color = Color3.fromRGB(190, 196, 204) },
	Uncommon = { Damage = 9, Color = Color3.fromRGB(104, 200, 120) },
	Rare = { Damage = 14, Color = Color3.fromRGB(80, 150, 240) },
	Epic = { Damage = 23, Color = Color3.fromRGB(176, 104, 240) },
	Legendary = { Damage = 40, Color = Color3.fromRGB(250, 184, 60) },
	Ultimate = { Damage = 75, Color = Color3.fromRGB(232, 150, 255) }, -- the menus paint this one in moving rainbow chrome
	Mythic = { Color = Color3.fromRGB(240, 48, 62) },
}

-- Gacha tiers. Each opens for good once the player has reached its Zone, and a rebirth does not close it again.
-- Price multiplies the roll price of the zone the player is in (or of the tier's own zone, if that is dearer).
-- Odds are the percent chance of each rarity and add up to 100. On the gear banner the Ultimate share is for Mythic pieces.
GameConfig.Tiers = {
	{ Zone = 1, Price = 1, Odds = { Common = 61.1, Uncommon = 27, Rare = 10, Epic = 1.8, Legendary = 0.1, Ultimate = 0 } },
	{ Zone = 5, Price = 1.5, Odds = { Common = 46.3, Uncommon = 32, Rare = 17, Epic = 4.4, Legendary = 0.3, Ultimate = 0 } },
	{ Zone = 10, Price = 2.5, Odds = { Common = 33, Uncommon = 32.4, Rare = 24.6, Epic = 9, Legendary = 1, Ultimate = 0 } },
	{ Zone = 25, Price = 4, Odds = { Common = 20, Uncommon = 31, Rare = 32, Epic = 14.5, Legendary = 2.5, Ultimate = 0 } },
	{ Zone = 50, Price = 6, Odds = { Common = 10, Uncommon = 27, Rare = 38, Epic = 20.4, Legendary = 4, Ultimate = 0.6 } },
}

-- The selector banner. The player picks one Legendary or Ultimate companion. Its chance is Base plus everything the tier
-- gives that rarity, and nobody else of that rarity comes out of this banner. Every roll without it counts towards Pity,
-- where it is certain. From RiseFrom of the way there its chance goes up with every roll, by Rise points at the end.
-- The count is kept for each rarity, even when the player picks somebody else or leaves, and starts over once the picked
-- companion is won. The menus always show the chance as it is right now.
GameConfig.Selector = {
	Price = { Legendary = 1.25, Ultimate = 2.5 }, -- times the usual price of a roll
	Base = { Legendary = 1.2, Ultimate = 0.4 },
	Pity = { Legendary = 150, Ultimate = 450 },
	RiseFrom = 0.8,
	Rise = { Legendary = 15, Ultimate = 6 },
}

-- Class decides how a companion fights. Melee companions leap at the enemy and strike up close. Ranged ones stay
-- beside their player and shoot. The damage is the same either way.
-- Vfx names how the attack looks (the ATTACKS in src/client/Spells.luau) and Glow is its colour.
-- Model names a character in ReplicatedStorage.Creatures; a companion without one is a ball. Height is how tall they are in
-- feet, up to the top of the head: hats, horns and ears come on top. A player is about 6 feet tall.
-- Image is a profile picture (an rbxassetid). While it is empty the menus draw the model, or a simple face.
-- Summon is a spirit that belongs to the companion: a model that hovers at Place (studs from its owner, -Z is ahead) and
-- strikes along with it. One that Hunts runs to the enemy and does the attacking itself. One that Flies swoops at the enemy and
-- breathes fire: every attack and ability of its owner comes out of its mouth.
-- Role is what a companion is for: Damage, Support (it makes the team stronger) or Debuff (it makes enemies weaker).
-- From is the companion it is the awakened form of. They stay two companions, and the menus show the connection.
-- Ids are saved in player data, so keep them stable, even when a companion changes rarity.
GameConfig.Companions = {
	{ Id = "c1", Name = "Torren", Rarity = "Common", Class = "Melee", Role = "Debuff", Image = "", Model = "Torren", Height = 6.1,
		Vfx = "Punch", Glow = Color3.fromRGB(255, 118, 48) },
	{ Id = "c2", Name = "Quill", Rarity = "Common", Class = "Ranged", Role = "Debuff", Image = "", Model = "Quill", Height = 6,
		Vfx = "Shot", Glow = Color3.fromRGB(96, 150, 255) },
	{ Id = "c3", Name = "Lucan", Rarity = "Common", Class = "Melee", Role = "Support", Image = "", Model = "Lucan", Height = 5.9,
		Vfx = "Sweep", Glow = Color3.fromRGB(214, 228, 255) },
	{ Id = "c4", Name = "Wren", Rarity = "Rare", Class = "Ranged", Role = "Debuff", Image = "", Model = "Wren", Height = 5.4,
		Vfx = "Maul", Glow = Color3.fromRGB(150, 226, 150), Summon = { Model = "Ash", Scale = 3, Hunts = true, Place = Vector3.new(-9, 0, 2) } },
	{ Id = "u1", Name = "Tamsin", Rarity = "Legendary", Class = "Ranged", Role = "Debuff", Image = "", Model = "Tamsin", Height = 5.7,
		Vfx = "Crossfire", Glow = Color3.fromRGB(132, 222, 255) },
	{ Id = "u2", Name = "Ragna", Rarity = "Uncommon", Class = "Melee", Role = "Support", Image = "", Model = "Ragna", Height = 6,
		Vfx = "Spear", Glow = Color3.fromRGB(255, 66, 66) },
	{ Id = "u3", Name = "Orsen", Rarity = "Uncommon", Class = "Ranged", Role = "Debuff", Image = "", Model = "Orsen", Height = 6,
		Vfx = "Snipe", Glow = Color3.fromRGB(90, 190, 255) },
	{ Id = "r1", Name = "Ryo", Rarity = "Rare", Class = "Melee", Role = "Support", Image = "", Model = "Ryo", Height = 5.8,
		Vfx = "Serpent", Glow = Color3.fromRGB(72, 184, 255) },
	{ Id = "r2", Name = "Varek", Rarity = "Rare", Class = "Melee", Role = "Debuff", Image = "", Model = "Varek", Height = 6.1,
		Vfx = "Cross", Glow = Color3.fromRGB(180, 255, 74) },
	{ Id = "r3", Name = "Maren", Rarity = "Rare", Class = "Ranged", Role = "Support", Image = "", Model = "Maren", Height = 5.6,
		Vfx = "Bolts", Glow = Color3.fromRGB(70, 224, 192) },
	{ Id = "r4", Name = "Ivo", Rarity = "Rare", Class = "Ranged", Role = "Support", Image = "", Model = "Ivo", Height = 5.9,
		Vfx = "Bolts", Glow = Color3.fromRGB(162, 124, 255) },
	{ Id = "r5", Name = "Ambrose", Rarity = "Rare", Class = "Ranged", Role = "Debuff", Image = "", Model = "Ambrose", Height = 6.2,
		Vfx = "Roses", Glow = Color3.fromRGB(236, 62, 88) },
	{ Id = "r6", Name = "Kohaku", Rarity = "Rare", Class = "Ranged", Role = "Support", Image = "", Model = "Kohaku", Height = 5.2,
		Vfx = "Chakram", Glow = Color3.fromRGB(255, 206, 72) },
	{ Id = "e1", Name = "Corvin", Rarity = "Epic", Class = "Melee", Role = "Damage", Image = "", Model = "Corvin", Height = 6.4,
		Vfx = "Chop", Glow = Color3.fromRGB(176, 124, 255) },
	{ Id = "e2", Name = "Nyra", Rarity = "Epic", Class = "Melee", Role = "Damage", Image = "", Model = "Nyra", Height = 6.2,
		Vfx = "Cleave", Glow = Color3.fromRGB(255, 138, 46) },
	{ Id = "e3", Name = "Vesna", Rarity = "Legendary", Class = "Ranged", Role = "Damage", Image = "", Model = "Vesna", Height = 5.8,
		Vfx = "Fireball", Glow = Color3.fromRGB(255, 122, 42), Summon = { Model = "Cinder", Scale = 0.55, Flies = true, Place = Vector3.new(-3.4, 3.6, 0.4) } },
	{ Id = "e4", Name = "Sable", Rarity = "Epic", Class = "Ranged", Role = "Debuff", Image = "", Model = "Sable", Height = 5.7,
		Vfx = "Thorns", Glow = Color3.fromRGB(224, 48, 94) },
	{ Id = "e5", Name = "Yorune", Rarity = "Epic", Class = "Ranged", Role = "Debuff", Image = "", Model = "Yorune", Height = 5.5,
		Vfx = "Foxfire", Glow = Color3.fromRGB(63, 168, 255) },
	{ Id = "e6", Name = "Morwen", Rarity = "Legendary", Class = "Melee", Role = "Damage", Image = "", Model = "Morwen", Height = 5.6,
		Vfx = "Reap", Glow = Color3.fromRGB(240, 63, 174) },
	{ Id = "l1", Name = "Captain Marlowe", Rarity = "Legendary", Class = "Ranged", Role = "Support", Image = "",
		Model = "Captain Marlowe", Height = 5.8, Vfx = "Shot", Glow = Color3.fromRGB(255, 214, 120) },
	{ Id = "l2", Name = "Rose", Rarity = "Legendary", Class = "Melee", Role = "Damage", Image = "", Model = "Rosalind", Height = 5.5,
		Vfx = "Thrust", Glow = Color3.fromRGB(255, 96, 120) },
	{ Id = "l3", Name = "Brannoc", Rarity = "Rare", Class = "Melee", Role = "Debuff", Image = "", Model = "Brannoc", Height = 8,
		Vfx = "Slam", Glow = Color3.fromRGB(47, 224, 204) },
	{ Id = "l4", Name = "Liora", Rarity = "Legendary", Class = "Ranged", Role = "Support", Image = "", Model = "Liora", Height = 5.5,
		Vfx = "Stars", Glow = Color3.fromRGB(127, 212, 255) },
	{ Id = "l5", Name = "Asahi", Rarity = "Legendary", Class = "Melee", Role = "Damage", Image = "", Model = "Asahi", Height = 5.9,
		Vfx = "Sunblade", Glow = Color3.fromRGB(255, 181, 46) },
	{ Id = "l6", Name = "Aurelian", Rarity = "Epic", Class = "Melee", Role = "Damage", Image = "", Model = "Aurelian", Height = 6.6,
		Vfx = "Lance", Glow = Color3.fromRGB(255, 146, 56) },
	{ Id = "l7", Name = "Hadrik", Rarity = "Legendary", Class = "Melee", Role = "Debuff", Image = "", Model = "Hadrik", Height = 7.2,
		Vfx = "Rend", Glow = Color3.fromRGB(170, 104, 255) },
	{ Id = "l8", Name = "Sidonie", Rarity = "Legendary", Class = "Ranged", Role = "Damage", Image = "", Model = "Sidonie", Height = 5.6,
		Vfx = "Puppet", Glow = Color3.fromRGB(255, 120, 190) },
	{ Id = "x1", Name = "Ascended Kohaku", From = "r6", Rarity = "Ultimate", Class = "Melee", Role = "Damage", Image = "", Model = "Amaya", Height = 5.9,
		Vfx = "Stormcut", Glow = Color3.fromRGB(255, 212, 84), Summon = { Model = "Storm God", Scale = 1.25, Place = Vector3.new(0, 1.2, 3.2) } },
	{ Id = "x2", Name = "Eiran", Rarity = "Ultimate", Class = "Ranged", Role = "Support", Image = "", Model = "Eiran", Height = 6.2,
		Vfx = "Radiance", Glow = Color3.fromRGB(96, 190, 255), Summon = { Model = "Silent World", Scale = 1.1, Place = Vector3.new(0, 1.6, 2.6) } },
	{ Id = "x3", Name = "Enkaro", Rarity = "Ultimate", Class = "Melee", Role = "Damage", Image = "", Model = "Enkaro", Height = 6.8,
		Vfx = "Bloodfire", Glow = Color3.fromRGB(255, 62, 40) },
	{ Id = "x4", Name = "Orrin", Rarity = "Ultimate", Class = "Ranged", Role = "Support", Image = "", Model = "Orrin", Height = 6,
		Vfx = "Theorem", Glow = Color3.fromRGB(132, 246, 208) },
	{ Id = "l9", Name = "Sunniva", Rarity = "Legendary", Class = "Melee", Role = "Damage", Image = "", Model = "Sunniva", Height = 5.7,
		Vfx = "Jabs", Glow = Color3.fromRGB(255, 208, 112) },
}
GameConfig.StarterCompanion = "c1"

-- Artifacts are worn by the player. Each is found once and kept for good, and finding it again gives dust. Every slot can
-- look like another artifact the player has found, or like nothing at all, without changing what it does.
-- Values is what each rarity gives. Sets names the five looks, drawn in src/shared/ArtifactModels.luau.
GameConfig.ArtifactSlots = {
	{ Name = "Hat", Stat = "Wisdom", Icon = "🎩", Text = "XP from monsters", Short = "XP", Values = { Common = 0.1, Uncommon = 0.2, Rare = 0.35, Epic = 0.6, Legendary = 1 } },
	{ Name = "Necklace", Stat = "Fortune", Icon = "📿", Text = "money from monsters", Short = "MONEY", Values = { Common = 0.1, Uncommon = 0.2, Rare = 0.35, Epic = 0.6, Legendary = 1 } },
	{ Name = "Bracelet", Stat = "Haste", Icon = "⭕", Text = "team attack speed", Short = "ATK SPD", Values = { Common = 0.03, Uncommon = 0.05, Rare = 0.08, Epic = 0.12, Legendary = 0.18 } },
	{ Name = "Weapon", Stat = "Might", Icon = "⚔️", Text = "team damage", Short = "DMG", Values = { Common = 0.06, Uncommon = 0.12, Rare = 0.2, Epic = 0.32, Legendary = 0.5 } },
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

-- Accessories are looks only: they do nothing in a fight. Each is found once in a treasure chest or on a boss, or bought for
-- dust, and kept for good. They are drawn in src/shared/AccessoryLooks.luau. An accessory shows instead of what an artifact
-- in Replaces would look like; the artifact goes on working. To sell one for Robux as well, create a game pass for it and paste
-- its id into PassId. The shop then has a second button.
GameConfig.AccessorySlots = {
	{ Name = "Head", Replaces = "Hat" }, { Name = "Face" }, { Name = "Hand" }, { Name = "Back", Replaces = "Weapon" }, { Name = "Outfit", Replaces = "Necklace" },
}
GameConfig.Accessories = {
	{ Id = "Head_AlleyCat", Name = "Alley Cat Beanie", Slot = "Head", Rarity = "Rare", PassId = 0 },
	{ Id = "Head_NightLine", Name = "Night Line Cap", Slot = "Head", Rarity = "Rare", PassId = 0 },
	{ Id = "Head_Kitty", Name = "Kitty Headphones", Slot = "Head", Rarity = "Epic", PassId = 0 },
	{ Id = "Head_Frostveil", Name = "Frostveil Witch Hat", Slot = "Head", Rarity = "Legendary", PassId = 0 },
	{ Id = "Head_NightOrchid", Name = "Night Orchid Hat", Slot = "Head", Rarity = "Legendary", PassId = 0 },
	{ Id = "Head_GardenCap", Name = "Garden Party Cap", Slot = "Head", Rarity = "Rare", PassId = 0 },
	{ Id = "Head_RibbonScarf", Name = "Ribbon Kerchief", Slot = "Head", Rarity = "Uncommon", PassId = 0 },
	{ Id = "Head_PatchKitty", Name = "Patchwork Kitty Scarf", Slot = "Head", Rarity = "Epic", PassId = 0 },
	{ Id = "Head_SleepyPup", Name = "Sleepy Pup Hat", Slot = "Head", Rarity = "Rare", PassId = 0 },
	{ Id = "Head_DaisyLop", Name = "Daisy Lop Ears", Slot = "Head", Rarity = "Epic", PassId = 0 },
	{ Id = "Head_MelonStripe", Name = "Melon Stripe Hat", Slot = "Head", Rarity = "Rare", PassId = 0 },
	{ Id = "Head_TeaParty", Name = "Tea Party Topper", Slot = "Head", Rarity = "Epic", PassId = 0 },
	{ Id = "Head_PlumBeret", Name = "Plum Beret", Slot = "Head", Rarity = "Uncommon", PassId = 0 },
	{ Id = "Head_PompomBeret", Name = "Pompom Beret", Slot = "Head", Rarity = "Uncommon", PassId = 0 },
	{ Id = "Head_HarborTop", Name = "Harbor Top Hat", Slot = "Head", Rarity = "Rare", PassId = 0 },
	{ Id = "Head_SeasideSun", Name = "Seaside Sun Hat", Slot = "Head", Rarity = "Epic", PassId = 0 },
	{ Id = "Face_BlueRounds", Name = "Blue Moon Shades", Slot = "Face", Rarity = "Uncommon", PassId = 0 },
	{ Id = "Face_BlackRounds", Name = "Midnight Shades", Slot = "Face", Rarity = "Uncommon", PassId = 0 },
	{ Id = "Face_Unseeing", Name = "Unseeing Wrap", Slot = "Face", Rarity = "Epic", PassId = 0 },
	{ Id = "Face_Rebel", Name = "Rebel Shades", Slot = "Face", Rarity = "Epic", PassId = 0 },
	{ Id = "Hand_MilkTea", Name = "Brown Sugar Boba", Slot = "Hand", Rarity = "Uncommon", PassId = 0 },
	{ Id = "Outfit_NightLine", Name = "Night Line Suit", Slot = "Outfit", Rarity = "Epic", PassId = 0 },
	{ Id = "Back_Seraph", Name = "Seraph Wings", Slot = "Back", Rarity = "Legendary", PassId = 0 },
	{ Id = "Back_Twilight", Name = "Twilight Wings", Slot = "Back", Rarity = "Legendary", PassId = 0 },
}
-- A chest appears somewhere in the player's zone, First seconds after they arrive in the game and then every Every seconds. It
-- stays for Lifetime seconds, only its owner sees it, and the vac pet leaves it alone. Bosses drop an accessory with
-- BossChance. Odds are how often each rarity comes compared with the others, for every accessory of it. A repeat gives
-- RepeatDust times its price.
GameConfig.Chests = {
	First = 120, Every = 480, Lifetime = 180, BossChance = 0.06, RepeatDust = 0.2,
	Odds = { Uncommon = 10, Rare = 6, Epic = 3, Legendary = 1 },
	Price = { Uncommon = 200, Rare = 600, Epic = 1800, Legendary = 5000 }, -- in dust
}

-- Every companion attacks once a second with a small critical chance before equipment.
-- A critical hit deals this much extra damage (1 = double damage).
GameConfig.BaseStats = { Speed = 1, Crit = 0.05, CritDamage = 1 }
-- Cooldown reduction from equipment, pets and player levels together never takes more than this off a wait.
GameConfig.MostCooldown = 0.5

-- What companions wear.
GameConfig.GearSlots = {
	{ Name = "Weapon" },
	{ Name = "Necklace" },
	{ Name = "Ring" },
	{ Name = "Charm" },
	{ Name = "Gloves" },
	{ Name = "Relic" },
}
-- What each stat is called. Attack and Speed are bonuses to the base, Crit is added chance, CritDamage is added to what a
-- critical hit does on top, and Cooldown is taken off the wait for abilities and ultimates.
GameConfig.GearStats = { Attack = "attack", Speed = "attack speed", Crit = "crit chance", CritDamage = "crit damage", Cooldown = "cooldown" }
-- The kinds of equipment. Every slot has more than one, so each hero can be built for something else. Values is what each rarity gives.
GameConfig.GearKinds = {
	{ Id = "Weapon", Name = "Weapon", Slot = "Weapon", Stat = "Attack", Values = { Common = 0.1, Uncommon = 0.18, Rare = 0.3, Epic = 0.5, Legendary = 0.9, Mythic = 1.6 } },
	{ Id = "Axe", Name = "War Axe", Slot = "Weapon", Stat = "CritDamage", Values = { Common = 0.25, Uncommon = 0.45, Rare = 0.75, Epic = 1.25, Legendary = 2.25, Mythic = 4 } },
	{ Id = "Necklace", Name = "Necklace", Slot = "Necklace", Stat = "Crit", Values = { Common = 0.04, Uncommon = 0.07, Rare = 0.11, Epic = 0.17, Legendary = 0.25, Mythic = 0.4 } },
	{ Id = "Ring", Name = "Ring", Slot = "Ring", Stat = "Attack", Values = { Common = 0.05, Uncommon = 0.09, Rare = 0.15, Epic = 0.25, Legendary = 0.45, Mythic = 0.8 } },
	{ Id = "Signet", Name = "Signet", Slot = "Ring", Stat = "Crit", Values = { Common = 0.03, Uncommon = 0.05, Rare = 0.08, Epic = 0.12, Legendary = 0.18, Mythic = 0.28 } },
	{ Id = "Charm", Name = "Charm", Slot = "Charm", Stat = "Speed", Values = { Common = 0.04, Uncommon = 0.07, Rare = 0.11, Epic = 0.17, Legendary = 0.28, Mythic = 0.45 } },
	{ Id = "Gloves", Name = "Gloves", Slot = "Gloves", Stat = "CritDamage", Values = { Common = 0.1, Uncommon = 0.18, Rare = 0.3, Epic = 0.5, Legendary = 0.9, Mythic = 1.6 } },
	{ Id = "Relic", Name = "Hourglass", Slot = "Relic", Stat = "Cooldown", Values = { Common = 0.03, Uncommon = 0.05, Rare = 0.08, Epic = 0.12, Legendary = 0.18, Mythic = 0.27 } },
	{ Id = "Dagger", Name = "Dagger", Slot = "Weapon", Stat = "Crit", Values = { Common = 0.05, Uncommon = 0.09, Rare = 0.14, Epic = 0.22, Legendary = 0.32, Mythic = 0.5 } },
	{ Id = "Pendant", Name = "War Pendant", Slot = "Necklace", Stat = "Attack", Values = { Common = 0.05, Uncommon = 0.09, Rare = 0.15, Epic = 0.25, Legendary = 0.45, Mythic = 0.8 } },
	{ Id = "Choker", Name = "Fang Choker", Slot = "Necklace", Stat = "CritDamage", Values = { Common = 0.12, Uncommon = 0.22, Rare = 0.37, Epic = 0.62, Legendary = 1.1, Mythic = 2 } },
	{ Id = "Amulet", Name = "Moon Amulet", Slot = "Necklace", Stat = "Cooldown", Values = { Common = 0.02, Uncommon = 0.03, Rare = 0.05, Epic = 0.08, Legendary = 0.12, Mythic = 0.18 } },
	{ Id = "Band", Name = "Blood Band", Slot = "Ring", Stat = "CritDamage", Values = { Common = 0.12, Uncommon = 0.22, Rare = 0.37, Epic = 0.62, Legendary = 1.1, Mythic = 2 } },
	{ Id = "Banner", Name = "War Charm", Slot = "Charm", Stat = "Attack", Values = { Common = 0.05, Uncommon = 0.09, Rare = 0.15, Epic = 0.25, Legendary = 0.45, Mythic = 0.8 } },
	{ Id = "Star", Name = "Star Charm", Slot = "Charm", Stat = "Cooldown", Values = { Common = 0.02, Uncommon = 0.03, Rare = 0.05, Epic = 0.08, Legendary = 0.12, Mythic = 0.18 } },
	{ Id = "Gauntlets", Name = "Gauntlets", Slot = "Gloves", Stat = "Attack", Values = { Common = 0.05, Uncommon = 0.09, Rare = 0.15, Epic = 0.25, Legendary = 0.45, Mythic = 0.8 } },
	{ Id = "Wraps", Name = "Swift Wraps", Slot = "Gloves", Stat = "Speed", Values = { Common = 0.04, Uncommon = 0.07, Rare = 0.11, Epic = 0.17, Legendary = 0.28, Mythic = 0.45 } },
	{ Id = "Mittens", Name = "Spellweave Gloves", Slot = "Gloves", Stat = "Cooldown", Values = { Common = 0.02, Uncommon = 0.03, Rare = 0.05, Epic = 0.08, Legendary = 0.12, Mythic = 0.18 } },
	{ Id = "Idol", Name = "War Idol", Slot = "Relic", Stat = "Attack", Values = { Common = 0.05, Uncommon = 0.09, Rare = 0.15, Epic = 0.25, Legendary = 0.45, Mythic = 0.8 } },
}

-- One piece per kind and rarity, with ids such as "Weapon_Rare". Ids are saved in player data.
GameConfig.Gear = {}
for _, rarity in GameConfig.GearRarities do
	for _, kind in GameConfig.GearKinds do
		table.insert(GameConfig.Gear, { Id = kind.Id .. "_" .. rarity, Name = rarity .. " " .. kind.Name, Kind = kind.Id, Slot = kind.Slot, Stat = kind.Stat, Value = kind.Values[rarity], Rarity = rarity })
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
-- the total bonus at that star. Every star needs more copies than the last, and gives more for each of them. Copies that paid for a star stay with the companion; later ones can go to the Forge.
-- The rest is about its abilities, also as totals:
--   Ability: they deal this much more damage, the ultimate too.
--   Wound: whoever they hit loses this much of its attack as damage over Wounds.Seconds (see StarKits for which kind).
--   Expose: whoever they hit takes this much more damage from everyone for a while.
--   Signature: opens the companion's own star power in StarKits.
GameConfig.Stars = {
	{ Copies = 1, Attack = 0.1, Ability = 0.15, Wound = 0, Expose = 0 },
	{ Copies = 3, Attack = 0.3, Ability = 0.35, Wound = 1, Expose = 0 },
	{ Copies = 6, Attack = 0.65, Ability = 0.7, Wound = 1, Expose = 0.1 },
	{ Copies = 10, Attack = 1.2, Ability = 1.2, Wound = 2.5, Expose = 0.15 },
	{ Copies = 15, Attack = 2, Ability = 2, Wound = 4, Expose = 0.2, Signature = true },
}

-- ExposeIcon stands before what makes enemies take more damage. The signs over enemies are in the client's Glyphs.
-- What the wounds are called and how they look. A new one from the same companion starts the old one over. Exposes from several
-- companions add up to at most MostExposed.
GameConfig.Wounds = {
	Seconds = 5, ExposeSeconds = 8, MostExposed = 0.5, ExposeIcon = "🎯",
	Kinds = {
		Bleed = { Text = "make enemies Bleed", Keyword = "Bleed", Icon = "🩸", Color = Color3.fromRGB(255, 84, 96) },
		Burn = { Text = "Ignite enemies", Keyword = "Ignite", Icon = "🔥", Color = Color3.fromRGB(255, 146, 60) },
		Frost = { Text = "give enemies Frostbite", Keyword = "Frostbite", Icon = "❄️", Color = Color3.fromRGB(140, 218, 255) },
		Poison = { Text = "Poison enemies", Keyword = "Poison", Icon = "☠️", Color = Color3.fromRGB(154, 226, 92) },
		Shock = { Text = "Electrocute enemies", Keyword = "Electrocute", Icon = "⚡", Color = Color3.fromRGB(255, 232, 110) },
	},
}

-- Words with a meaning of their own. Wherever one of these stands in the description of an ability or a star, spelled just like
-- this, it is coloured, and pointing at it (or tapping it) explains it. A longer explanation can go on with "\n".
local function every(kind, what)
	local color = GameConfig.Wounds.Kinds[kind].Color
	return { Color = color, Text = string.format("%s every second for %d seconds. The harder the hero who caused it hits, the more it hurts.", what, GameConfig.Wounds.Seconds) }
end
local MARKED = string.format("Lasts %d seconds after the last hit, and works for the whole group.", GameConfig.Wounds.ExposeSeconds)
GameConfig.Keywords = {
	["Ignite"] = every("Burn", "The enemy is on fire and takes fire damage"),
	["Bleed"] = every("Bleed", "The enemy has an open wound and takes damage"),
	["Frostbite"] = every("Frost", "The cold bites and the enemy takes ice damage"),
	["Poison"] = every("Poison", "The enemy is poisoned and takes damage"),
	["Electrocute"] = every("Shock", "Lightning runs through the enemy, which takes damage"),
	["Exposed"] = { Color = Color3.fromRGB(255, 176, 92), Text = "The enemy's guard is down: it takes more damage from everyone. " .. MARKED },
	["Blood Loss"] = { Color = Color3.fromRGB(255, 72, 88), Text = "The enemy is weak from its wounds: it takes more damage from everyone. " .. MARKED },
	["Marked"] = { Color = Color3.fromRGB(255, 226, 120), Text = "The enemy's weak spots are known: everyone is more likely to land critical hits on it. " .. MARKED },
	["Brittle"] = { Color = Color3.fromRGB(150, 224, 255), Text = "The enemy is about to crack: critical hits on it deal more damage. " .. MARKED },
	["Bound"] = { Color = Color3.fromRGB(255, 120, 84), Text = "The enemy is chained to the spot and cannot move until the chains are gone." },
	["Frozen"] = { Color = Color3.fromRGB(140, 218, 255), Text = "The enemy is locked in ice and cannot move until it shatters." },
	["Stasis"] = { Color = Color3.fromRGB(132, 246, 208), Text = "Time stands still for the enemy: it cannot move until time runs again." },
	["Execute"] = { Color = Color3.fromRGB(240, 96, 190), Text = "Enemies that are low on health take much more damage from this hero." },
	["Sand Soldier"] = { Color = Color3.fromRGB(255, 208, 112), Text = "A soldier of sand who appears beside an enemy, strikes once and falls apart.\nIts strike goes to the enemy the hero is fighting, or else to the nearest one, and grows with the hero's attack." },
	["Blood Rage"] = { Color = Color3.fromRGB(255, 62, 40), Text = "A gauge over the hero's head that fills with every attack. His ultimate fills it at once.\nWhen it is full, the next attack lets it all out in one huge blow, and it starts again from empty." },
	["Heat"] = { Color = Color3.fromRGB(255, 118, 48), Text = "The number beside the flame over an enemy. Every hit by the hero adds one.\nWhen it is full the enemy explodes, everyone close to it is hit too, and it starts again from nothing." },
	["Soul"] = { Color = Color3.fromRGB(190, 140, 255), Text = "Left behind by every enemy your team defeats. The gauge over the hero's head shows how many are waiting.\nThe next big ability or ultimate uses all of them up. The more there are, the harder it hits." },
	["Rhythm"] = { Color = Color3.fromRGB(255, 92, 128), Text = "A gauge over the hero's head that fills with every attack on the same enemy and makes the next one come faster.\nIt starts over when the hero turns to a new enemy, so it is best against bosses and tough monsters." },
	["Threaded"] = { Color = Color3.fromRGB(204, 136, 255), Text = "The enemy hangs on the same strings as the others. Part of the damage it takes, from anyone, is passed on to all of them." },
	["Prey"] = { Color = Color3.fromRGB(255, 150, 96), Text = "Your whole team attacks this enemy together, and it takes more damage from everyone.\nAn enemy you click still comes first." },
	["Shatter"] = { Color = Color3.fromRGB(176, 236, 255), Text = "An enemy this hero has Frozen cracks open at the first critical hit it takes, from anyone. Once each time it is Frozen." },
	["Constellation"] = { Color = Color3.fromRGB(255, 236, 150), Text = "The stars over an enemy. The next hits by your other heroes each use up one star and deal extra damage, as strong as an attack of the hero who left them." },
	["Order"] = { Color = Color3.fromRGB(255, 206, 84), Text = "Given to the hero on your team with the most damage. Their next big ability hits twice as hard.\nIt does not count for ultimates, or for abilities that deal no damage." },
	["Culled"] = { Color = Color3.fromRGB(126, 232, 214), Text = "The enemy falls at once, however much health it had left. Bosses are too strong for this." },
	["Spreads"] = { Color = Color3.fromRGB(255, 146, 60), Text = "The fire jumps to the nearest enemy that is not burning from it yet, and from there to the next." },
}

-- Each companion's wound, and the power it gets with every star:
--   Encore: its first big ability is used a second time right away, at Power of the damage.
--   Echo: every attack strikes a second time for Power of the damage.
--   Execute: it deals Power more damage to enemies with less than Below of their health left.
--   Rally: its ultimate also gives every hero in the group Power more damage for Duration seconds.
--   Fester: its normal attacks wound as well.
local function kit(wound, name, kind, power)
	return { Wound = wound, Signature = { Name = name, Kind = kind, Power = power, Below = 0.35, Duration = 12 } }
end
GameConfig.StarKits = {
	Melee = kit("Bleed", "Second Wind", "Echo", 0.5),
	Ranged = kit("Bleed", "Second Shot", "Echo", 0.5),
	c1 = kit("Burn", "Never Goes Out", "Fester"),
	c2 = kit("Bleed", "Case Closed", "Execute", 1),
	c3 = kit("Bleed", "For the Colours", "Rally", 0.3),
	c4 = kit("Bleed", "The Pack Returns", "Encore", 0.75),
	u1 = kit("Frost", "Second Winter", "Encore", 0.75),
	u2 = kit("Bleed", "Open Wounds", "Fester"),
	u3 = kit("Bleed", "One Shot Left", "Execute", 1),
	r1 = kit("Frost", "Twin Serpent", "Echo", 0.6),
	r2 = kit("Poison", "Envenomed Edges", "Fester"),
	r3 = kit("Frost", "Second Tide", "Encore", 0.75),
	r4 = kit("Shock", "Bells of Victory", "Rally", 0.3),
	r5 = kit("Poison", "Blooms Twice", "Encore", 0.75),
	r6 = kit("Burn", "The Second Ring", "Echo", 0.6),
	e1 = kit("Burn", "The Reaper's Due", "Execute", 1),
	e2 = kit("Burn", "Embers Everywhere", "Fester"),
	e3 = kit("Burn", "The Second Head", "Echo", 0.7),
	e4 = kit("Poison", "Last Rites", "Execute", 1),
	e5 = kit("Burn", "Nine More Lanterns", "Encore", 0.75),
	e6 = kit("Bleed", "The Harvest Is Due", "Execute", 1.2),
	l1 = kit("Burn", "Captain's Orders", "Rally", 0.4),
	l2 = kit("Bleed", "Every Thorn Draws Blood", "Fester"),
	l3 = kit("Bleed", "The Ground Remembers", "Encore", 0.75),
	l4 = kit("Frost", "Under One Sky", "Rally", 0.4),
	l5 = kit("Burn", "Second Sunrise", "Encore", 0.8),
	l6 = kit("Burn", "Shadow of Dawn", "Echo", 0.6),
	l7 = kit("Bleed", "Scent of Blood", "Execute", 1.2),
	l8 = kit("Bleed", "One Doll in Each Hand", "Echo", 0.7),
	l9 = kit("Bleed", "Song of Victory", "Rally", 0.4),
	x1 = kit("Shock", "Sixteen Thunders", "Encore", 1),
	x2 = kit("Burn", "The Covenant Renewed", "Rally", 0.5),
	x3 = kit("Burn", "Blood That Never Cools", "Fester"),
	x4 = kit("Shock", "Carry the One", "Encore", 1),
}

-- Equipment has stars too. Every copy of a piece ever found counts, also after it was recycled or combined, and each star
-- takes as many as a companion's. This is the total bonus to what the piece gives, at each star.
GameConfig.GearStars = { 0.1, 0.2, 0.35, 0.55, 0.8 }

-- What a companion learns, and the level it learns it at. 1 changes every attack, 2 is its first big ability and 3 is its
-- ultimate, set further down. Legendary companions have a 4 as well, and Ultimate ones 4, 5 and 6.
-- When adding a companion, make each ability matter more than the one learned before it.
-- Power is a share of its attack, Targets is how many enemies are hit besides the one it is fighting, and Radius is in
-- studs. Abilities with Every are used again after that many seconds.
--   Splash: every attack also hits enemies around the target.
--   Chain: every attack jumps on from enemy to enemy, up to Radius each time.
--   Cast: a big attack on the target and enemies around it. With Waves it strikes again, every Gap seconds, for as long as
--     any of them is still standing.
--   Flicker: the companion vanishes and appears beside one enemy after another within Radius, Strikes times, Gap seconds apart.
--   Storm: for Duration seconds everything around the companion is hit once every Tick seconds.
--     A Flicker or Storm with Anywhere blinks to enemies all over the arena, however far away they are.
--   Prison: like a Cast, but it locks each enemy inside a cylinder for Duration seconds, Wide studs wider than the enemy on every
--     side. Whoever is in one, also a newcomer, burns for Burn once every Tick seconds. With Dome there is one
--     dome instead, that many studs around the target. With Pull everyone caught is dragged to within that many studs of the
--     target. With Break it ends in one last blow of that power to whoever is inside.
--   Buff: for Duration seconds the companion deals Self more damage, and every hero in the group Power more.
--   Echo: the companion's summon strikes the same enemy with every attack.
--   Blessing: while it is on the team, every hero in the group deals this much more damage.
-- 7 is what makes a companion special, and some have an 8 as well. They have both from level 1:
--   Bond: every hero on the team gets Power more of Stat for each star of this one.
--   Mark: enemies hit by its abilities take Power more damage from everyone, or are crit that much more often (Crit) or
--     harder (CritDamage), and Star more of it for each star. It lasts as long as an Expose.
--     Keyword is the word for it, when it is not the usual one for that Stat in MarkWords.
--   Inflict: its abilities leave Wound, the same as in its StarKits, from the start, for Power of its attack. Stars add to that.
--   Soldiers: it crits Crit more often, and its normal attacks deal only Basic of the damage, but each critical one also calls a soldier that strikes once
--     for Power, at the enemy it is fighting or else the nearest.
--   Gauge: every normal attack fills a gauge by Fill, and its ultimate fills all of it. When it is full the next attack
--     unleashes a blow of Power on the target and enemies around it.
--   Heat: every hit of its attacks and abilities heats the enemy up. At Full it explodes for Power on it and enemies around.
--   Souls: every enemy the team defeats fills a gauge by one, up to Most. Its next big ability or ultimate uses them up and
--     deals Power more damage for each.
--   Rhythm: every attack on the same enemy makes it attack Power faster, up to Most times. A new enemy starts that over.
--   Threads: its abilities tie enemies together for Duration seconds. Power of what one of them suffers is split among the
--     others, once every Tick seconds.
--   Hunt: whoever its first big ability is aimed at is attacked by the whole team for Duration seconds and takes Power more damage.
--   Shatter: the next critical hit by anyone on an enemy that it froze does Power on top.
--   Stars: every hit of its abilities leaves a star, up to Most on one enemy, for Duration seconds. The next hits by other heroes
--     use up one star each and do Power of this companion's attack on top.
--   Orders: its first big ability makes the next big ability of the strongest other hero on the team deal Power more damage.
--   Cull: an enemy it leaves with less than Below of its health falls at once. Bosses do not.
--   Spread: its wounds jump on to the nearest enemy without one, up to Radius studs away and Hops times in a row.
-- Look and Burst pick how it is drawn (the CASTS and STORMS in src/client/Spells.luau).
-- A companion without its own entry uses the one named after its class.
GameConfig.MarkWords = { Damage = "Exposed", Crit = "Marked", CritDamage = "Brittle" }
GameConfig.AbilityLevels = { 10, 25, 100, 50, 75, 90, 1, 1 }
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
		[7] = { Name = "Molten Armour", Kind = "Mark", Stat = "Damage", Power = 0.05, Star = 0.03 },
	},
	c2 = { -- Quill
		{ Name = "Trick Shot", Kind = "Chain", Power = 0.4, Targets = 2, Radius = 22 },
		{ Name = "Closing Argument", Kind = "Cast", Power = 3, Every = 8, Targets = 4, Radius = 24, Look = "Barrage" },
		[7] = { Name = "Exhibit A", Kind = "Mark", Stat = "Crit", Power = 0.05, Star = 0.02 },
	},
	c3 = { -- Lucan
		{ Name = "Sabre Sweep", Kind = "Splash", Power = 0.4, Targets = 2, Radius = 18 },
		{ Name = "Cavalry Charge", Kind = "Cast", Power = 3, Every = 8, Targets = 4, Radius = 22, Look = "Whirl" },
		[7] = { Name = "Flag Bearer", Kind = "Bond", Stat = "Attack", Power = 0.05 },
	},
	c4 = { -- Wren
		{ Name = "Pack Instinct", Kind = "Chain", Power = 0.4, Targets = 3, Radius = 22 },
		{ Name = "Call the Pack", Kind = "Cast", Power = 3, Every = 8, Targets = 5, Radius = 26, Look = "Each" },
		[7] = { Name = "Marked as Prey", Kind = "Mark", Stat = "Damage", Power = 0.05, Star = 0.03 },
	},
	u1 = { -- Tamsin
		{ Name = "Cold Rebound", Kind = "Chain", Power = 0.5, Targets = 4, Radius = 24 },
		{ Name = "Glass Garden", Kind = "Prison", Power = 2, Every = 9, Targets = 7, Radius = 30, Duration = 1.6, Break = 4.4, Wide = 4, Look = "Spires", Burst = "SpellStar" },
		[4] = { Name = "Winter Palace", Kind = "Prison", Dome = 15, Power = 2, Every = 14, Targets = 11, Radius = 15, Duration = 4, Tick = 0.8, Burn = 1, Break = 4.5, Look = "Palace", Burst = "SpellStar" },
		[7] = { Name = "Brittle Ice", Kind = "Mark", Stat = "CritDamage", Power = 0.2, Star = 0.06 },
		[8] = { Name = "Breaking Point", Kind = "Shatter", Keyword = "Shatter", Power = 5, Look = "Shards", Burst = "SpellStar" },
	},
	u2 = { -- Ragna
		{ Name = "Red Harvest", Kind = "Splash", Power = 0.4, Targets = 2, Radius = 18 },
		{ Name = "Wolf Moon", Kind = "Cast", Power = 3, Every = 8, Targets = 4, Radius = 22, Look = "Meteor", Burst = "SpellSpark" },
		[7] = { Name = "Blood Frenzy", Kind = "Bond", Stat = "CritDamage", Power = 0.08 },
	},
	u3 = { -- Orsen
		{ Name = "Overpenetrate", Kind = "Chain", Power = 0.4, Targets = 2, Radius = 22 },
		{ Name = "Full Salvo", Kind = "Cast", Power = 3, Every = 8, Targets = 4, Radius = 24, Look = "Each" },
		[7] = { Name = "Called Shot", Kind = "Mark", Stat = "CritDamage", Power = 0.1, Star = 0.08 },
	},
	r1 = { -- Ryo
		{ Name = "Coiling Strike", Kind = "Chain", Power = 0.4, Targets = 2, Radius = 22 },
		{ Name = "Serpent Storm", Kind = "Cast", Power = 3, Every = 8, Targets = 4, Radius = 24, Look = "Each" },
		[7] = { Name = "Flowing Water", Kind = "Bond", Stat = "Crit", Power = 0.02 },
	},
	r2 = { -- Varek
		{ Name = "Twin Cleave", Kind = "Splash", Power = 0.4, Targets = 3, Radius = 18 },
		{ Name = "Blade Dance", Kind = "Cast", Power = 2.2, Every = 6, Targets = 4, Radius = 22, Look = "Whirl" },
		[7] = { Name = "Rotten Armour", Kind = "Mark", Stat = "CritDamage", Power = 0.1, Star = 0.08 },
	},
	r3 = { -- Maren
		{ Name = "Arc Light", Kind = "Chain", Power = 0.35, Targets = 3, Radius = 22 },
		{ Name = "Tidal Barrage", Kind = "Cast", Power = 2.8, Every = 8, Targets = 5, Radius = 26, Look = "Barrage" },
		[7] = { Name = "Turning Tide", Kind = "Bond", Stat = "Cooldown", Power = 0.02 },
	},
	r4 = { -- Ivo
		{ Name = "Echoing Toll", Kind = "Chain", Power = 0.35, Targets = 3, Radius = 22 },
		{ Name = "Requiem", Kind = "Cast", Power = 2.8, Every = 8, Targets = 5, Radius = 26, Look = "Barrage" },
		[7] = { Name = "Marching Bells", Kind = "Bond", Stat = "Attack", Power = 0.05 },
	},
	r5 = { -- Ambrose
		{ Name = "Scattered Petals", Kind = "Splash", Power = 0.4, Targets = 3, Radius = 20 },
		{ Name = "Thorned Bower", Kind = "Cast", Power = 3, Every = 8, Targets = 4, Radius = 24, Look = "Eruption", Burst = "SpellSpark" },
		[7] = { Name = "Numbing Scent", Kind = "Mark", Stat = "Damage", Power = 0.05, Star = 0.03 },
	},
	r6 = { -- Kohaku
		{ Name = "Ring Dance", Kind = "Chain", Power = 0.4, Targets = 3, Radius = 18 },
		{ Name = "Festival of Blades", Kind = "Cast", Power = 2.2, Every = 6, Targets = 4, Radius = 22, Look = "Whirl" },
		[7] = { Name = "First Spark", Kind = "Bond", Stat = "Speed", Power = 0.03 },
	},
	e1 = { -- Corvin
		{ Name = "Ghost Flames", Kind = "Splash", Power = 0.45, Targets = 3, Radius = 18 },
		{ Name = "Moonfall", Kind = "Cast", Power = 4, Every = 10, Targets = 5, Radius = 24, Look = "Meteor", Burst = "SpellGhost" },
		[7] = { Name = "No Second Breath", Kind = "Cull", Keyword = "Culled", Below = 0.12, Look = "Cull", Burst = "SpellGhost" },
	},
	e2 = { -- Nyra
		{ Name = "Wide Arc", Kind = "Splash", Power = 0.45, Targets = 3, Radius = 20 },
		{ Name = "Ember Cyclone", Kind = "Cast", Power = 3, Every = 7, Targets = 5, Radius = 24, Look = "Whirl", Burst = "SpellFire" },
		[7] = { Name = "Kindling", Kind = "Inflict", Wound = "Burn", Power = 0.6 },
		[8] = { Name = "Spreading Flames", Kind = "Spread", Keyword = "Spreads", Hops = 3, Radius = 14, Look = "Leap", Burst = "SpellFire" },
	},
	e3 = { -- Vesna
		{ Name = "Wildfire", Kind = "Splash", Power = 0.55, Targets = 4, Radius = 22 },
		{ Name = "Dragon's Breath", Kind = "Cast", Power = 1.9, Every = 9, Targets = 7, Radius = 28, Look = "Breath", Burst = "SpellFire", Waves = 3, Gap = 0.5 },
		[4] = { Name = "Strafing Run", Kind = "Cast", Power = 2.6, Every = 12, Targets = 11, Radius = 42, Look = "Strafe", Burst = "SpellFire", Waves = 4, Gap = 0.6 },
		[7] = { Name = "Dragonfire", Kind = "Inflict", Wound = "Burn", Power = 1 },
		[8] = { Name = "Boiling Point", Kind = "Heat", Keyword = "Heat", Full = 10, Power = 4, Targets = 7, Radius = 16, Look = "Flare", Burst = "SpellFire" },
	},
	e4 = { -- Sable
		{ Name = "Creeping Thorns", Kind = "Splash", Power = 0.4, Targets = 4, Radius = 20 },
		{ Name = "Black Garden", Kind = "Cast", Power = 3.5, Every = 9, Targets = 6, Radius = 26, Look = "Eruption", Burst = "SpellFeathers" },
		[7] = { Name = "Crown of Thorns", Kind = "Mark", Stat = "Damage", Power = 0.08, Star = 0.02 },
	},
	e5 = { -- Yorune
		{ Name = "Will-o-Wisp", Kind = "Chain", Power = 0.45, Targets = 3, Radius = 22 },
		{ Name = "Nine Lanterns", Kind = "Cast", Power = 3.5, Every = 9, Targets = 6, Radius = 26, Look = "Rain" },
		[7] = { Name = "Haunted", Kind = "Mark", Stat = "Crit", Power = 0.08, Star = 0.02 },
	},
	e6 = { -- Morwen
		{ Name = "Severance", Kind = "Splash", Power = 0.55, Targets = 4, Radius = 22 },
		{ Name = "Black Harvest", Kind = "Cast", Power = 3.5, Every = 7, Targets = 6, Radius = 26, Look = "Whirl", Burst = "SpellFeathers" },
		[4] = { Name = "Raven Cyclone", Kind = "Storm", Power = 0.75, Every = 12, Duration = 6, Tick = 0.4, Targets = 9, Radius = 24, Look = "Cyclone" },
		[7] = { Name = "Soul Reaper", Kind = "Souls", Keyword = "Soul", Most = 20, Power = 0.04, Look = "Soul" },
	},
	l1 = { -- Captain Marlowe
		{ Name = "Ricochet", Kind = "Chain", Power = 0.5, Targets = 4, Radius = 24 },
		{ Name = "Broadside", Kind = "Cast", Power = 4, Every = 8, Targets = 6, Radius = 28, Look = "Barrage" },
		[4] = { Name = "All Hands on Deck", Kind = "Buff", Power = 0.35, Self = 0.35, Every = 20, Duration = 10 },
		[7] = { Name = "Pick of the Crew", Kind = "Orders", Keyword = "Order", Power = 1 },
	},
	l2 = { -- Rose
		{ Name = "Piercing Lunge", Kind = "Chain", Power = 0.55, Targets = 3, Radius = 22 },
		{ Name = "Thousand Petals", Kind = "Cast", Power = 3.4, Every = 6, Targets = 6, Radius = 26, Look = "Petals" },
		[4] = { Name = "Scarlet Step", Kind = "Flicker", Power = 1.3, Every = 11, Strikes = 8, Gap = 0.18, Targets = 7, Radius = 30, Look = "Cuts" },
		[7] = { Name = "Rose Waltz", Kind = "Rhythm", Keyword = "Rhythm", Most = 10, Power = 0.04 },
	},
	l3 = { -- Brannoc
		{ Name = "Aftershock", Kind = "Splash", Power = 0.4, Targets = 3, Radius = 20 },
		{ Name = "Earthshatter", Kind = "Cast", Power = 3.6, Every = 10, Targets = 4, Radius = 24, Look = "Eruption", Burst = "SpellCrack" },
		[7] = { Name = "Cracked Shell", Kind = "Mark", Stat = "Crit", Power = 0.05, Star = 0.02 },
	},
	l4 = { -- Liora
		{ Name = "Stardust", Kind = "Splash", Power = 0.5, Targets = 4, Radius = 22 },
		{ Name = "Starfall", Kind = "Cast", Power = 4, Every = 8, Targets = 7, Radius = 28, Look = "Rain" },
		[4] = { Name = "Endless Night Sky", Kind = "Cast", Power = 2.6, Every = 13, Targets = 10, Radius = 36, Look = "Rain", Waves = 4, Gap = 0.8 },
		[7] = { Name = "Written in the Stars", Kind = "Stars", Keyword = "Constellation", Most = 5, Power = 1, Duration = 12 },
	},
	l5 = { -- Asahi
		{ Name = "Dawnlight", Kind = "Splash", Power = 0.55, Targets = 2, Radius = 13 },
		{ Name = "Rising Sun", Kind = "Cast", Power = 5.5, Every = 10, Targets = 11, Radius = 40, Look = "Sunrise", Burst = "SpellFire" },
		[4] = { Name = "High Noon", Kind = "Buff", Power = 0.25, Self = 0.6, Every = 20, Duration = 10 },
	},
	l7 = { -- Hadrik
		{ Name = "Shredding Claws", Kind = "Splash", Power = 0.55, Targets = 4, Radius = 20 },
		{ Name = "Dread Howl", Kind = "Cast", Power = 3.6, Every = 7, Targets = 9, Radius = 32, Look = "Warcry", Burst = "SpellSpark" },
		[4] = { Name = "Earthshaker Roar", Kind = "Cast", Power = 2, Every = 13, Targets = 11, Radius = 38, Look = "Quake", Burst = "SpellCrack", Waves = 4, Gap = 0.75 },
		[7] = { Name = "Scent of Fear", Kind = "Mark", Stat = "Damage", Keyword = "Blood Loss", Power = 0.1, Star = 0.02 },
		[8] = { Name = "Pack Leader", Kind = "Hunt", Keyword = "Prey", Duration = 6, Power = 0.1 },
	},
	l8 = { -- Sidonie
		{ Name = "Tied Together", Kind = "Chain", Power = 0.5, Targets = 4, Radius = 26 },
		{ Name = "Cat's Cradle", Kind = "Cast", Power = 3.8, Every = 8, Targets = 8, Radius = 30, Look = "Cradle", Burst = "SpellSpark" },
		[4] = { Name = "Marionette Waltz", Kind = "Storm", Power = 0.8, Every = 13, Duration = 5, Tick = 0.4, Targets = 10, Radius = 32, Anywhere = true, Look = "Waltz" },
		[7] = { Name = "One String, Many Dolls", Kind = "Threads", Keyword = "Threaded", Duration = 6, Tick = 1, Power = 0.25, Look = "Threads" },
	},
	l6 = { -- Aurelian
		{ Name = "Burning Wake", Kind = "Chain", Power = 0.45, Targets = 3, Radius = 22 },
		{ Name = "Pillars of Dawn", Kind = "Cast", Power = 2.7, Every = 6, Targets = 5, Radius = 24, Look = "Each" },
	},
	x1 = { -- Ascended Kohaku
		{ Name = "Skyrender", Kind = "Chain", Power = 0.6, Targets = 5, Radius = 26 },
		{ Name = "Eight Thunders", Kind = "Cast", Power = 6, Every = 8, Targets = 8, Radius = 32, Look = "Thunder" },
		[4] = { Name = "Stormstep", Kind = "Flicker", Power = 1.8, Every = 12, Strikes = 12, Gap = 0.15, Targets = 11, Radius = 44, Anywhere = true, Look = "Cuts" },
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
		{ Name = "Burning Shackles", Kind = "Prison", Power = 4, Every = 16, Targets = 13, Radius = 44, Duration = 6, Tick = 0.75, Burn = 1, Wide = 3.5, Look = "Shackles", Burst = "SpellFire" },
		[4] = { Name = "Rite of Boiling Blood", Kind = "Buff", Power = 0.35, Self = 0.7, Every = 20, Duration = 10 },
		[5] = { Name = "Chains of the Pit", Kind = "Storm", Power = 1.1, Every = 14, Duration = 6, Tick = 0.4, Targets = 12, Radius = 36, Look = "Chains" },
		[6] = { Name = "Oath Written in Blood", Kind = "Blessing", Power = 0.25 },
		[7] = { Name = "Blood Rage", Kind = "Gauge", Keyword = "Blood Rage", Fill = 0.04, Power = 22, Targets = 14, Radius = 44, Look = "Meltdown", Burst = "SpellFire" },
	},
	x4 = { -- Orrin
		{ Name = "Remainder", Kind = "Splash", Power = 0.7, Targets = 3, Radius = 13 },
		{ Name = "The Hour Stands Still", Kind = "Prison", Keyword = "Stasis", Dome = 17, Pull = 6, Power = 3, Every = 15, Targets = 14, Radius = 30, Duration = 7, Tick = 0.7, Burn = 0.75, Look = "Dome", Burst = "SpellStar" },
		[4] = { Name = "Long Division", Kind = "Prison", Keyword = "Stasis", Power = 2, Every = 17, Targets = 4, Radius = 44, Duration = 8, Tick = 0.8, Burn = 1.4, Wide = 6.5, Look = "Columns", Burst = "SpellStar" },
		[5] = { Name = "Borrowed Time", Kind = "Blessing", Power = 0.2 },
		[6] = { Name = "Carried Over", Kind = "Echo", Power = 0.8 },
	},
	l9 = { -- Sunniva
		{ Name = "Victory's Edge", Kind = "Splash", Power = 0.55, Targets = 5, Radius = 16 },
		{ Name = "Golden Phalanx", Kind = "Cast", Power = 0.7, Every = 9, Targets = 9, Radius = 34, Look = "Soldiers", Burst = "SpellSpark", Waves = 5, Gap = 0.4 },
		[4] = { Name = "Legion of Sand", Kind = "Storm", Power = 0.6, Every = 13, Duration = 5, Tick = 0.4, Targets = 11, Radius = 34, Look = "Legion" },
		[7] = { Name = "Sand Soldiers", Kind = "Soldiers", Basic = 0.35, Crit = 0.15, Power = 6.5, Targets = 0, Radius = 0, Look = "Soldier", Burst = "SpellSpark" },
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
	UltimatePower = 0.68,
	Essence = { Common = 1, Uncommon = 2, Rare = 5, Epic = 15, Legendary = 60, Ultimate = 300 },
	Cost = { Common = 150, Uncommon = 400, Rare = 1200, Epic = 4000, Legendary = 15000 },
}

-- Each companion's ultimate: its name, how it is drawn (the LOOKS in src/client/Ultimates.luau) and its particles.
-- Power, Impact and Length replace the usual ones in GameConfig.Ultimate. Model is the giant a Colossus shows, Scale its
-- size, and Out how far beyond the middle of the arena it stands, in studs. A mage appears Front studs before it. With Waves, whatever survives is struck that many
-- times more for WavePower, every Gap seconds. One that Lingers strikes whoever is in the arena by then, also newcomers.
-- Every replaces the usual wait for that rarity. For BuffTime seconds every hero of the group in the arena attacks Haste
-- faster, deals Might more damage and has Tempo more combat speed. Freezes holds every enemy
-- still until Impact. With Suns, that many small suns follow, one every SunGap seconds, each at the enemy the player
-- clicked, or else at each in turn, and everyone within SunRadius studs of it, for SunPower.
-- With Cuts, that many smaller strikes of CutPower come before the big one, every CutGap seconds from CutFrom.
GameConfig.Ultimates = {
	Melee = { "Final Strike", "Blades", "SpellSpark" },
	Ranged = { "Final Volley", "Storm", "SpellSpark" },
	c1 = { "Molten Uprising", "Pillars", "SpellFire" },
	c2 = { "Final Verdict", "Pillars", "SpellSpark" },
	c3 = { "Grand Charge", "Blades", "SpellSpark" },
	c4 = { "Night of the Pack", "Pack", "SpellSpark" },
	u1 = { "Absolute Zero", "Glacier", "SpellStar", Power = 16, Impact = 2.3, Length = 3, Cuts = 1, CutFrom = 0.6, CutGap = 0, CutPower = 5, Freezes = true },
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
	e3 = { "Mother of Embers", "Flyby", "SpellFire", Power = 14, Impact = 2, Length = 2.6, Waves = 8, Gap = 0.5, WavePower = 1.6, Lingers = true, Model = "Cinder", Scale = 6.5 },
	e4 = { "World of Thorns", "Vortex", "SpellFeathers" },
	e5 = { "Parade of Spirits", "Storm", "SpellGhost" },
	e6 = { "The Last Harvest", "Rift", "SpellFeathers", Power = 10, Impact = 0.95, Length = 1.7, Waves = 10, Gap = 0.6, WavePower = 1.2, Lingers = true },
	l1 = { "All Cannons Fire", "Cannons", "SpellFire", Power = 4, Impact = 1.3, Length = 1.9, Waves = 20, Gap = 0.28, WavePower = 1.3, Lingers = true },
	l2 = { "Scarlet Finale", "Roses", "SpellSpark", Power = 3.5, Impact = 1, Length = 1.7, Waves = 9, Gap = 0.65, WavePower = 3.5, Lingers = true },
	l3 = { "World Splitter", "Nova", "SpellCrack" },
	l4 = { "Winter Without End", "Snowflake", "SpellStar", Power = 8, Impact = 1, Length = 1.6, Waves = 12, Gap = 0.6, WavePower = 1.2, Lingers = true },
	l5 = { "Dawn Without End", "Suns", "SpellFire", Power = 8, Impact = 1, Length = 5.4, Suns = 16, SunGap = 0.25, SunPower = 1.6, SunRadius = 18 },
	l6 = { "Judgement of Flame", "Pillars", "SpellFire" },
	l7 = { "Night of the Great Wolf", "Howl", "SpellSpark", Impact = 1.35, Length = 2.6, Model = "Ash", Scale = 10.5 },
	l8 = { "Final Curtain", "Strings", "SpellSpark", Power = 4, Impact = 1.7, Length = 4.2, Cuts = 6, CutFrom = 0.35, CutGap = 0.2, CutPower = 1, Waves = 16, Gap = 0.13, WavePower = 1.5, Lingers = true },
	x1 = { "Wrath of the Storm God", "Colossus", "SpellSpark", Power = 80, Impact = 2, Length = 3.2, Model = "Storm God", Scale = 7.5, Out = 60 },
	x2 = { "The World's First Judgement", "Colossus", "SpellStar", Power = 40, Impact = 2, Length = 3.4, Model = "World Cradle", Scale = 5.5, Out = 34, Front = 25, Waves = 3, Gap = 0.9, WavePower = 10 },
	x3 = { "A Thousand Burning Chains", "Inferno", "SpellFire", Power = 36, Impact = 3, Length = 4, Cuts = 8, CutFrom = 0.55, CutGap = 0.21, CutPower = 6 },
	x4 = { "The Last Equation", "Equation", "SpellStar", Every = 45, Power = 2, Impact = 2.2, Length = 10.7, Waves = 8, Gap = 1, WavePower = 1, Lingers = true, BuffTime = 10, Haste = 0.35, Might = 0.2, Tempo = 0.1, Model = "Orrin Library", Scale = 1.5 },
	l9 = { "Charge of the Golden Host", "Host", "SpellSpark", Impact = 1.5, Length = 2.9 },
}

-- Slot 1 is free.
GameConfig.Slots = {
	{ Level = 1, Cost = 0 },
	{ Level = 3, Cost = 250 },
	{ Level = 7, Cost = 1500 },
	{ Level = 12, Cost = 5000 },
}

-- Money is always picked up by walking over it. The vac pet fetches it from further away: Radius in studs, and Rate pieces
-- a second. Only this first one is sold for cash. The better ones are in GameConfig.Shop.
GameConfig.WalkPickupRadius = 7
GameConfig.MagnetPet = {
	{ Name = "Vac pet", Level = 5, Cost = 900, Radius = 15, Rate = 3, Behind = true, Color = Color3.fromRGB(255, 110, 130), Model = "Piggy", Scale = 0.42 },
}

-- The shop: only looks and comforts, never heroes. Everything is bought once for Robux and kept for good. Create a game pass
-- for each in the Creator Dashboard and paste its id into PassId. While an id is 0 the shop says it is coming soon, and only
-- testers can try it.
--   Pet: walks along and helps everyone in the group. Bonus is what it raises and by how much. A player can have PetSlots pets out,
--     and those add up. In a group the pets of the player with the most of a stat count for everyone. Model is a creature, Scale
--     its size and Lift how high it flies.
--     Text replaces the list of its bonuses in the shop. With Radius and Rate it is a vac pet too: it runs for the player's money while it is out (see MagnetPet above).
--     One that Wraps lies around its owner's neck instead of walking along.
--   Vac: only fetches money, and does not take one of the pet places. Of all vac pets the one with the longest reach is used.
--   Time: longer boss fights, in Seconds. For a group the longest counts.
--   Trail: a ribbon of light behind the player, in Colors.
GameConfig.Shop = {
	{ Id = "pet_cinder", Kind = "Pet", Name = "Cinder Hatchling", PassId = 0, Bonus = { Might = 0.4, Haste = 0.1, Fortune = 0.25 }, Model = "Cinder", Scale = 0.42, Lift = 1.6 },
	{ Id = "pet_drake", Kind = "Pet", Name = "River Drake", PassId = 0, Bonus = { Fortune = 0.75, Might = 0.15 }, Model = "River Drake", Scale = 0.55 },
	{ Id = "pet_phoenix", Kind = "Pet", Name = "Phoenix", PassId = 0, Bonus = { Wisdom = 0.75, Haste = 0.1 }, Model = "Phoenix", Scale = 0.55 },
	{ Id = "pet_griffin", Kind = "Pet", Name = "Griffin", PassId = 0, Bonus = { Might = 0.35, Wisdom = 0.25 }, Model = "Griffin", Scale = 0.55 },
	{ Id = "pet_wyvern", Kind = "Pet", Name = "Frost Wyvern", PassId = 0, Bonus = { Haste = 0.2, Fortune = 0.25 }, Model = "Frost Wyvern", Scale = 0.55 },
	{ Id = "pet_moonwolf", Kind = "Pet", Name = "Moon Wolf", PassId = 0, Bonus = { Might = 0.25, Fortune = 0.3, Wisdom = 0.3 }, Model = "Ash", Scale = 0.8 },
	{ Id = "pet_macaw", Kind = "Pet", Name = "Gilded Macaw", PassId = 0, Bonus = { Fortune = 0.2 }, Radius = 25, Rate = 8, Model = "Gilded Macaw", Scale = 0.5, Lift = 2.2 },
	{ Id = "pet_nekomata", Kind = "Pet", Name = "Fortune Nekomata", PassId = 0, Bonus = { Fortune = 0.3, Wisdom = 0.15 }, Radius = 35, Rate = 14, Model = "Fortune Nekomata", Scale = 0.5 },
	{ Id = "pet_crab", Kind = "Pet", Name = "Hoard Crab", PassId = 0, Bonus = { Fortune = 0.6 }, Radius = 45, Rate = 28, Model = "Hoard Crab", Scale = 0.55 },
	{ Id = "pet_qilin", Kind = "Pet", Name = "Golden Qilin", PassId = 0, Bonus = { Fortune = 0.5, Might = 0.25 }, Radius = 60, Rate = 60, Model = "Golden Qilin", Scale = 0.6 },
	{ Id = "pet_jaguar", Kind = "Pet", Name = "Storm Jaguar", PassId = 0, Bonus = { Swift = 0.25, Haste = 0.3 }, Model = "Storm Jaguar", Scale = 0.6 },
	{ Id = "pet_clockwork", Kind = "Pet", Name = "Clockwork Drake", PassId = 0, Bonus = { Tempo = 0.25 }, Model = "Clockwork Drake", Scale = 0.55 },
	{ Id = "pet_owl", Kind = "Pet", Name = "Hourglass Owl", PassId = 0, Bonus = { Focus = 0.2 }, Model = "Hourglass Owl", Scale = 0.5, Lift = 2 },
	{ Id = "pet_stardragon", Kind = "Pet", Name = "Royal Star Dragon", PassId = 0, Bonus = { Might = 0.1, Haste = 0.1, Focus = 0.1, Swift = 0.1, Fortune = 0.1, Wisdom = 0.1 }, Text = "+10% to every stat except combat speed", Radius = 75, Rate = 60, Color = Color3.fromRGB(255, 206, 84), Model = "Royal Star Dragon", Scale = 0.6, Lift = 1.4 },
	{ Id = "pet_wyrm", Kind = "Pet", Name = "Celestial Wyrm", PassId = 0, Bonus = { Might = 0.3, Haste = 0.2, Focus = 0.15, Swift = 0.2, Tempo = 0.1, Fortune = 0.3, Wisdom = 0.3 }, Text = "+30% damage, money and XP, and everything is faster", Wrap = true, Model = "Celestial Wyrm", Scale = 1 },
	{ Id = "vac_turbo", Kind = "Vac", Name = "Turbo vac", PassId = 0, Radius = 30, Rate = 9, Color = Color3.fromRGB(90, 200, 255), Model = "Turbo Otter", Scale = 0.45 },
	{ Id = "vac_royal", Kind = "Vac", Name = "Royal vac", PassId = 0, Radius = 55, Rate = 60, Color = Color3.fromRGB(255, 206, 84), Model = "Royal Lion", Scale = 0.5 },
	{ Id = "time_silver", Kind = "Time", Name = "Silver hourglass", PassId = 0, Seconds = 30, Color = Color3.fromRGB(206, 216, 232) },
	{ Id = "time_gold", Kind = "Time", Name = "Golden hourglass", PassId = 0, Seconds = 60, Color = Color3.fromRGB(255, 206, 84) },
	{ Id = "trail_ember", Kind = "Trail", Name = "Ember trail", PassId = 0, Colors = { Color3.fromRGB(255, 190, 70), Color3.fromRGB(230, 60, 30) } },
	{ Id = "trail_frost", Kind = "Trail", Name = "Frost trail", PassId = 0, Colors = { Color3.fromRGB(214, 246, 255), Color3.fromRGB(70, 150, 255) } },
	{ Id = "trail_astral", Kind = "Trail", Name = "Astral trail", PassId = 0, Colors = { Color3.fromRGB(255, 150, 230), Color3.fromRGB(110, 80, 255) } },
}
GameConfig.PetSlots = 4
-- What each stat of a pet is called, and the order they are listed in. Haste only hurries attacks and what they charge. Tempo
-- hurries everything a hero does, ultimates and lasting abilities too. Focus is cooldown reduction, within MostCooldown.
GameConfig.PetStats = { Fortune = "money", Wisdom = "XP", Might = "damage", Haste = "attack speed", Tempo = "combat speed", Focus = "cooldown reduction", Swift = "movement speed" }
GameConfig.PetStatOrder = { "Might", "Haste", "Focus", "Tempo", "Swift", "Fortune", "Wisdom" }

-- Rewards for logging in: one a day for 14 days, in order. A missed day costs nothing, the next one simply waits. After the last
-- day it starts over with Again in the place of the hero of choice, which everyone gets once.
--   Tickets: golden tickets. Each is one free roll for the hero picked on the selector banner, at the best tier, whatever
--     zone the player has reached. They are only given, never sold.
--   Hero: a random companion of that rarity. Choice: the player picks one of these.
GameConfig.Logins = {
	Days = {
		{ Kind = "Tickets", Amount = 5 },
		{ Kind = "Gear", Id = "Weapon_Epic" },
		{ Kind = "Artifact", Id = "Artifact_Necklace_Epic" },
		{ Kind = "Tickets", Amount = 5 },
		{ Kind = "Gear", Id = "Charm_Legendary" },
		{ Kind = "Dust", Amount = 1500 },
		{ Kind = "Hero", Rarity = "Legendary" },
		{ Kind = "Tickets", Amount = 10 },
		{ Kind = "Artifact", Id = "Artifact_Bracelet_Legendary" },
		{ Kind = "Gear", Id = "Weapon_Legendary" },
		{ Kind = "Essence", Amount = 2500 },
		{ Kind = "Tickets", Amount = 10 },
		{ Kind = "Hero", Rarity = "Legendary" },
		{ Kind = "Choice", Heroes = { "x1", "x2", "x3", "x4" } },
	},
	Again = { Kind = "Tickets", Amount = 40 },
}

-- AbilityRange is how far from the target enemies are considered for abilities. Chains can use all of it.
-- Each companion picks its own enemy. One that could kill an enemy alone within SoloKillTime seconds goes for one that
-- nobody else has taken; weaker ones gang up. Travel is how long a melee companion may take to leap to a new enemy.
-- Companions join the fight once their player has walked WakeAfter studs.
GameConfig.Combat = { WakeAfter = 8, AutoRange = 45, TargetRange = 70, AbilityRange = 70, Tick = 0.1, SoloKillTime = 3, Travel = 0.35, MaxDamageNumbers = 18 }

-- When each kind of attack strikes, as shares of the swing. Its damage lands on the last strike.
GameConfig.Strikes = {
	Chop = { 0.1 }, Slam = { 0.1 }, Sweep = { 0.06, 0.46 }, Cleave = { 0.06, 0.46 }, Spear = { 0.06, 0.24, 0.4, 0.58 }, Cross = { 0.06, 0.46 }, Thrust = { 0.08, 0.28, 0.52 }, Serpent = { 0.5 },
	Punch = { 0.08, 0.24, 0.5 }, Reap = { 0.06, 0.46 }, Sunblade = { 0.1 }, Stormcut = { 0.06, 0.46 }, Bloodfire = { 0.06, 0.46 }, Rend = { 0.06, 0.46 }, Lance = { 0.08, 0.28, 0.52 },
	Jabs = { 0.06, 0.18, 0.3, 0.42, 0.56 },
}
GameConfig.RangedImpact = 0.4 -- ranged shots leave at the start of the attack and arrive about here
GameConfig.CastImpact = 0.45 -- seconds until a cast's damage lands

-- Ultimates hit every enemy in the arena, and a boss only if it is being fought. At least Gap seconds pass between two
-- of the same player's automatic ones, and they wait for MinTargets enemies (or a boss) so they are never wasted.
-- Every is the wait in seconds for each rarity, and no bonus brings it below Least.
GameConfig.Ultimate = {
	Every = { Common = 40, Uncommon = 40, Rare = 40, Epic = 45, Legendary = 50, Ultimate = 60 }, Least = 20,
	FirstWait = 15, Power = 20, Gap = 6, ManualGap = 1, MinTargets = 4, Impact = 1.2, Length = 1.7,
}
-- Limits on attack effects: the most glowing blocks on screen, and how far away an attack is still drawn, in studs.
GameConfig.Vfx = { MaxBlocks = 440, ViewDistance = 140 }
-- Money on the ground is gone after Lifetime seconds. Equipment goes to the bag instead.
-- How a collected piece flies to the player is only for the eye: it lies there for at least Rest seconds, sets off FlyGap seconds
-- after the one before (FlyQueue at most), and covers FlySpeed studs a second, in FlyLeast to FlyMost seconds. One that would
-- have to go beyond FlyFurthest studs, after a teleport, just disappears.
GameConfig.Drops = { Lifetime = 30, MaxPerPlayer = 120, Rest = 0.5, FlyGap = 0.05, FlyQueue = 1.2, FlySpeed = 40, FlyLeast = 0.55, FlyMost = 1.1, FlyFurthest = 130 }

-- Each zone has one boss at its far end. Its health, cash and XP are multiples of a normal monster of its level.
-- Its cash is always between NextZone and NextZoneMost times the price of the next zone. A fight lasts TimeLimit seconds from the first hit;
-- then the boss is back at full health and takes no damage for Rest seconds.
-- Companions only attack it once the player clicks it. After a kill it stays away for RespawnTime, even if the player
-- leaves the zone and comes back.
GameConfig.Boss = {
	LevelsAboveZone = 1,
	Health = 12,
	Cash = 20,
	Xp = 15,
	NextZone = 0.75,
	NextZoneMost = 0.9,
	TimeLimit = 60,
	Rest = 3,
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

-- Borrowing a hero: how many friends are looked up, and how long that list is kept, in seconds. Friends lend the heroes on
-- their profile (Showcase below).
GameConfig.Borrow = { Friends = 60, Refresh = 60 }

-- A zone's recommended damage beats its boss in this share of the time limit.
GameConfig.RecommendedTime = 0.8

-- How many heroes a player can put on their profile.
GameConfig.Showcase = 4

-- The damage charts look back about this many seconds.
GameConfig.DamageMemory = 40

-- Every sound (see src/client/Sounds.luau). Layers start together, or Wait seconds later, and count as one sound. It fades out
-- after Length seconds. One marked Once never starts again while it is still playing. While one plays, another with a lower Rank stays silent. To swap a sound, change its Id.
-- The ones here by Id are from Pro Sound Effects and APM Music, whose libraries Roblox licenses for every experience.
-- A sound with a File uses the Sound of that name once it has been imported (assets/Sounds to import), and its Id until then.
GameConfig.MaxVolume = 0.5
GameConfig.FootstepVolume = 0.12 -- Roblox plays them at 0.65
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
	Learn = { File = "GG_Learn", Rank = 3, Length = 2.4, Once = true, Layers = { { Id = 9116394876, Volume = 0.35, Speed = 0.9 } } },
	LevelUp = { File = "GG_LevelUp", Rank = 4, Length = 1, Once = true, Layers = { { Id = 9119979594, Volume = 0.4 } } }, -- three rising notes
	Legendary = { Rank = 5, Length = 4.5, Layers = { { Id = 1840525342, Volume = 0.45 } } }, -- a harp glissando
	Triumph = { Rank = 6, Length = 6, Layers = { { Id = 1836473422, Volume = 0.45 } } }, -- a victory fanfare, for Ultimate heroes and rebirths
}

-- Chance that a kill drops a piece of equipment. Its rarity uses the odds of the best gacha tier open in the zone the monster is in.
GameConfig.GearDropChance = 0.01

-- Dust comes from recycling spare gear and extra companion copies, and buys any item outright.
-- Keep Recycle far below Price, or players could turn a profit going back and forth.
GameConfig.Dust = {
	Recycle = { Common = 2, Uncommon = 5, Rare = 15, Epic = 50, Legendary = 250, Ultimate = 1500, Mythic = 1500 },
	RecycleAll = { Common = true, Uncommon = true, Rare = true, Epic = true }, -- better ones go one at a time
	Price = { Common = 10, Uncommon = 25, Rare = 100, Epic = 600, Legendary = 3000, Ultimate = 20000, Mythic = 20000 },
	Duplicate = { Legendary = 150, Ultimate = 900 }, -- on top of the star copy, for summoning a companion the player already has
}

-- Combining uses up spares of one item for a chance at the next rarity. A miss gives one copy back.
-- Legendary is left out on purpose: an Ultimate only comes from summoning, dust and evolution, and Mythic gear from
-- rolls, monsters and dust.
GameConfig.Combine = {
	Copies = 3,
	Chance = { Common = 0.6, Uncommon = 0.45, Rare = 0.3, Epic = 0.15 },
	MostAtOnce = 2000, -- sets in one press of "Combine all"
}

-- Robux products that grant roll tickets. Create them in the Creator Dashboard and paste the ids here.
-- While an id is 0 its button stays hidden.
GameConfig.TicketProducts = {
	{ ProductId = 0, Tickets = 1 },
	{ ProductId = 0, Tickets = 10 },
}

-- While TestBuild is true, everyone who can join gets the dev tools, and the screen says "TEST BUILD". That is meant for
-- a private game that only invited friends can open. SET IT TO FALSE BEFORE THE GAME GOES PUBLIC.
-- The tools always work in Studio, for the owner of the published game, and for the user ids in DevUserIds.
GameConfig.TestBuild = true
GameConfig.DevUserIds = {}

-- Every character is modelled 5.82 studs tall, and a foot is 0.9 studs next to a player.
for _, companion in GameConfig.Companions do
	companion.Scale = companion.Height * 0.9 / 5.82
end

local rarities = {}
for _, companion in GameConfig.Companions do
	rarities[companion.Id] = companion.Rarity
end

-- The ultimate joins each companion's list as its third ability.
for id, list in GameConfig.Abilities do
	local ultimate = GameConfig.Ultimates[id]
	local ability = {
		Name = ultimate[1], Kind = "Ultimate", Look = ultimate[2], Burst = ultimate[3], Targets = 0, Radius = 0,
		Power = GameConfig.Ultimate.Power, Every = GameConfig.Ultimate.Every[rarities[id] or "Common"], Impact = GameConfig.Ultimate.Impact, Length = GameConfig.Ultimate.Length,
	}
	for key, value in ultimate do
		if type(key) == "string" then
			ability[key] = value
		end
	end
	list[3] = ability
end

return GameConfig
