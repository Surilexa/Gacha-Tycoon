-- A player's profile: their character with its artifacts, their title, and the heroes they show off with their gear.
-- For your own there are two more pages: choosing the heroes, and the achievements that give titles.
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Achievements = require(Shared.Achievements)
local Formulas = require(Shared.Formulas)
local Keywords = require(script.Parent.Keywords)
local Theme = require(script.Parent.Theme)
local Titles = require(script.Parent.Titles)
local make, text, frame = Theme.make, Theme.text, Theme.frame

local CENTER, RIGHT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local LEFT, WIDTH = 238, 482
local PAGES = { "My card", "Heroes", "Achievements" }

local ProfileScreen = {}
local other -- the user id of someone else's profile, or nil for your own
local card -- what the server said about them
local page = "My card"
local inspected -- the place of the hero that is open, or nil

function ProfileScreen.reset(userId)
	other, card, page, inspected = userId, nil, "My card", nil
end

function ProfileScreen.title()
	return if other then (if card then card.name .. "'s profile" else "Profile") else "My profile"
end

-- The same card as the server's Friends.profile, made from this player's own state.
local function ownCard(state)
	local shown, heroes, achievements = state.profile.heroes, {}, 0
	for _, id in if #shown > 0 then shown else state.equipped do
		local owned = state.companions[id]
		if owned then
			table.insert(heroes, { id = id, level = owned.level, dupes = owned.dupes, evolved = owned.evolved, gear = owned.gear or {}, gearStars = Formulas.wornStars(owned, state), stats = Formulas.companionStats(id, owned, state) })
		end
	end
	for _ in state.achievements do
		achievements += 1
	end
	return {
		id = Players.LocalPlayer.UserId, name = Players.LocalPlayer.DisplayName, level = state.level, rebirths = state.rebirths, best = state.best,
		dps = Formulas.teamDps(state), title = state.profile.title, heroes = heroes, artifacts = state.artifacts, accessories = state.accessories, achievements = achievements,
	}
end

local function tile(label, value, position, width, color)
	return frame(Theme.Row, position, UDim2.fromOffset(width, 42), {
		Theme.corner(10),
		text(label, 10, Theme.Muted, UDim2.fromOffset(4, 5), UDim2.new(1, -8, 0, 12), { TextXAlignment = CENTER }),
		text(value, 16, color or Theme.Text, UDim2.fromOffset(4, 19), UDim2.new(1, -8, 0, 18), { Font = Theme.Black, TextXAlignment = CENTER }),
	})
end

local function gearSquare(slot, gearId, position, pixels)
	if pixels > 30 or not gearId then
		return Theme.gearPicture(gearId, slot.Name, position, UDim2.fromOffset(pixels, pixels))
	end
	-- Small ones only show the sign of the stat.
	local gear = Formulas.getGear(gearId)
	local color = Theme.rarityColor(gear.Rarity)
	return frame(color:Lerp(Theme.Night, 0.6), position, UDim2.fromOffset(pixels, pixels), {
		Theme.corner(5),
		Theme.stroke(color, 1.5),
		Theme.statSign(gear.Stat, UDim2.fromOffset(2, 2), pixels - 4, color:Lerp(Theme.Night, 0.6), Theme.Text),
	})
end

-- One hero on show: border in its rarity, stars, damage and what it wears. Pressing it opens the details.
local function heroCard(hero, index, actions)
	local companion, rarity = Formulas.getCompanion(hero.id), Formulas.rarity(hero.id, hero)
	local ultimate = rarity == "Ultimate"
	local backdrop = frame(Color3.new(1, 1, 1), UDim2.new(), UDim2.fromScale(1, 1), { Theme.corner(14) }, { ZIndex = 0 })
	Theme.rarityBackdrop(backdrop, rarity, 14)
	local button = make("TextButton", {
		Name = "Hero" .. index,
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Theme.Night,
		Position = UDim2.fromOffset(LEFT + (index - 1) * 122, 148),
		Size = UDim2.fromOffset(114, 236),
	}, {
		Theme.corner(14),
		Theme.rarityStroke(rarity, if ultimate or rarity == "Legendary" then 3 else 2),
		backdrop,
		Theme.portrait(hero.id, UDim2.fromOffset(12, 14), UDim2.fromOffset(90, 90), rarity),
		Theme.rarityText(rarity, text(companion.Name, 14, Theme.Text, UDim2.fromOffset(4, 108), UDim2.new(1, -8, 0, 18), { Font = Theme.Black, TextXAlignment = CENTER, TextStrokeTransparency = 0.4 })),
		text(Theme.stars(Formulas.stars(hero.dupes)), 15, Theme.Gold, UDim2.fromOffset(4, 126), UDim2.new(1, -8, 0, 18), { TextXAlignment = CENTER, TextStrokeTransparency = 0.5 }),
		text("Lv. " .. hero.level, 12, Theme.Text, UDim2.fromOffset(4, 146), UDim2.new(1, -8, 0, 16), { Font = Theme.Bold, TextXAlignment = CENTER }),
		text("DPS " .. Formulas.short(hero.stats.dps), 14, Theme.Gold, UDim2.fromOffset(4, 164), UDim2.new(1, -8, 0, 18), { Font = Theme.Black, TextXAlignment = CENTER, TextStrokeTransparency = 0.5 }),
	})
	for place, slot in GameConfig.GearSlots do
		gearSquare(slot, hero.gear[slot.Name], UDim2.fromOffset(5 + (place - 1) * 17.6, 196), 16).Parent = button
	end
	button.Activated:Connect(function()
		inspected = index
		actions.redraw()
	end)
	return button
end

-- Everything about one hero on the profile: stats, each piece of gear, and what it has learned.
local function drawHero(content, hero, actions)
	local companion, rarity = Formulas.getCompanion(hero.id), Formulas.rarity(hero.id, hero)
	local stage = frame(Color3.new(1, 1, 1), UDim2.new(), UDim2.fromOffset(250, 406), {
		Theme.corner(16),
		Theme.rarityStroke(rarity, 3),
		Theme.portrait(hero.id, UDim2.fromOffset(45, 18), UDim2.fromOffset(160, 160), rarity),
		Theme.rarityText(rarity, text(companion.Name, 22, Theme.Text, UDim2.fromOffset(6, 186), UDim2.new(1, -12, 0, 28), { Font = Theme.Black, TextXAlignment = CENTER, TextStrokeTransparency = 0.4 })),
		text(Theme.stars(Formulas.stars(hero.dupes)), 22, Theme.Gold, UDim2.fromOffset(6, 214), UDim2.new(1, -12, 0, 26), { TextXAlignment = CENTER, TextStrokeTransparency = 0.5 }),
		text(string.format("%s   Lv. %d   %s", rarity, hero.level, Theme.className(companion)), 13, Theme.Text, UDim2.fromOffset(6, 242), UDim2.new(1, -12, 0, 18), { Font = Theme.Bold, TextXAlignment = CENTER }),
		tile("DPS", Formulas.short(hero.stats.dps), UDim2.fromOffset(16, 268), 106, Theme.Gold),
		tile("Attack", Formulas.short(hero.stats.attack), UDim2.fromOffset(128, 268), 106),
		tile("Attacks/sec", string.format("%.2f", hero.stats.speed), UDim2.fromOffset(16, 314), 106),
		tile("Crit chance / damage", string.format("%s  +%s", Theme.percent(hero.stats.crit), Theme.percent(hero.stats.critDamage)), UDim2.fromOffset(128, 314), 106),
	}, { Name = "Inspected", Parent = content })
	Theme.rarityBackdrop(stage, rarity, 16)
	Theme.button("Back", Theme.Off, UDim2.fromOffset(16, 364), UDim2.fromOffset(218, 34), function()
		inspected = nil
		actions.redraw()
	end).Parent = stage

	for place, slot in GameConfig.GearSlots do
		local gearId, stars = hero.gear[slot.Name], hero.gearStars[slot.Name] or 0
		local row = frame(Theme.Row, UDim2.fromOffset(264 + (place - 1) % 2 * 230, (place - 1) // 2 * 64), UDim2.fromOffset(224, 58), {
			Theme.corner(12),
			gearSquare(slot, gearId, UDim2.fromOffset(8, 8), 42),
			text(if gearId then Formulas.getGear(gearId).Name .. (if stars > 0 then "  ★" .. stars else "") else "No " .. slot.Name:lower(), 14, if gearId then Theme.rarityColor(Formulas.getGear(gearId).Rarity) else Theme.Muted, UDim2.fromOffset(60, 11), UDim2.fromOffset(158, 18), { Font = Theme.Bold }),
			text(if gearId then Formulas.gearText(gearId, stars) else "Empty slot", 12, Theme.Muted, UDim2.fromOffset(60, 31), UDim2.fromOffset(158, 16)),
		}, { Parent = content })
		row.Name = "Gear" .. slot.Name
	end
	local list = Theme.list(content, UDim2.fromOffset(264, 198), UDim2.fromOffset(456, 208))
	for order, index in Formulas.abilityOrder(hero.id) do
		local ability = Formulas.abilities(hero.id)[index]
		local open = Formulas.ability(hero.id, index, hero.level) ~= nil
		local detail = Formulas.abilityText(ability, ability.Every and Formulas.every(hero.id, index, hero.level, hero.stats.cooldown, hero.stats.tempo))
		local row = frame(if open then Theme.Row else Theme.Night, UDim2.new(), UDim2.new(1, -12, 0, 40), {
			Theme.corner(10),
			text(ability.Name, 13, if open then Theme.Text else Theme.Muted, UDim2.fromOffset(12, 4), UDim2.fromOffset(260, 16), { Font = Theme.Bold }),
			text(if open then "Unlocked" else "Level " .. GameConfig.AbilityLevels[index], 11, if open then Theme.Gold else Theme.Muted, UDim2.new(1, -130, 0, 4), UDim2.fromOffset(118, 16), { Font = Theme.Bold, TextXAlignment = RIGHT }),
			Keywords.text(detail, 11, Theme.Muted, UDim2.fromOffset(12, 21), UDim2.new(1, -20, 0, 14), 420),
		}, { LayoutOrder = order, Parent = list })
		Keywords.whole(row, ability.Name, Theme.Gold, detail, 11, 410, 14)
	end
	return list
end

local function drawCard(content, shown, top, actions)
	-- Left: the character, and the artifacts it wears.
	frame(Theme.Night, UDim2.fromOffset(0, top), UDim2.fromOffset(224, 406 - top), {
		Theme.corner(14),
		Theme.character(shown.id, Formulas.looks(shown), UDim2.new(), UDim2.new(1, 0, 1, -140)),
	}, { Parent = content })
	for index, slot in GameConfig.ArtifactSlots do
		local id = shown.artifacts.worn[slot.Name]
		local y = 270 + (index - 1) * 33
		if not other then
			-- Pressing a row on your own card goes to where it is changed.
			local row = Theme.button("›", Theme.Night, UDim2.fromOffset(3, y - 2), UDim2.fromOffset(218, 32), function()
				actions.openArtifacts(slot.Name)
			end)
			row.Name = "Wear" .. slot.Name
			row.Label.TextXAlignment = RIGHT
			row.Label.Size = UDim2.new(1, -10, 1, 0)
			row.Parent = content
		end
		if id then
			Theme.artifactPicture(id, UDim2.fromOffset(8, y), UDim2.fromOffset(29, 29)).Parent = content
		else
			text(slot.Icon, 17, Theme.Text, UDim2.fromOffset(8, y), UDim2.fromOffset(29, 29), { TextXAlignment = CENTER, TextTransparency = 0.6, Parent = content })
		end
		text(if id then Formulas.getArtifact(id).Name else "No " .. slot.Name:lower(), 12, if id then Theme.rarityColor(Formulas.getArtifact(id).Rarity) else Theme.Muted, UDim2.fromOffset(44, if id then y else y + 7), UDim2.fromOffset(176, 15), { Font = Theme.Bold, Parent = content })
		text(if id then Formulas.artifactText(id) else "", 10, Theme.Muted, UDim2.fromOffset(44, y + 15), UDim2.fromOffset(176, 13), { Parent = content })
	end

	-- Right: who it is.
	local title = Achievements.get(shown.title)
	-- The name with the title right above it, the way others see it over the player's head. The plate cuts off the title's rays.
	local plate = frame(Theme.Night, UDim2.fromOffset(LEFT, top), UDim2.fromOffset(WIDTH, 60), { Theme.corner(12) }, { Name = "NamePlate", ClipsDescendants = true, Parent = content })
	make("Frame", { Name = "Who", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 33), Size = UDim2.new(1, 0, 0, 26), Parent = plate }, {
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		Theme.levelBadge(shown.level, UDim2.new(), 25),
		text(shown.name, 21, Theme.Text, UDim2.new(), UDim2.fromOffset(0, 26), { Name = "PlayerName", LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.X, Font = Theme.Black, TextTruncate = Enum.TextTruncate.None }),
	})
	if title then
		local drawing = Titles.card(title.Title, title.Rarity, WIDTH - 20, 30)
		drawing.Position = UDim2.fromOffset(WIDTH / 2, 33)
		drawing.Parent = plate
	else
		text("No title yet", 13, Theme.Muted, UDim2.fromOffset(0, 11), UDim2.new(1, 0, 0, 18), { Name = "Title", TextXAlignment = CENTER, Parent = plate })
	end
	for index, entry in {
		{ "Highest zone", tostring(shown.best), Theme.Gold }, { "Team DPS", Formulas.short(shown.dps), Theme.Gold }, { "Level", tostring(shown.level), Theme.rarityColor((Formulas.levelBadge(shown.level))) },
		{ "Rebirths", tostring(shown.rebirths) }, { "Achievements", shown.achievements .. " / " .. #Achievements.List },
	} do
		tile(entry[1], entry[2], UDim2.fromOffset(LEFT + (index - 1) * 97, top + 64), 91, entry[3]).Parent = content
	end
	for index, hero in shown.heroes do
		heroCard(hero, index, actions).Parent = content
	end
	text(if #shown.heroes > 0 then "Press a hero to see its gear, stats and abilities." else "No heroes on show.", 12, Theme.Muted, UDim2.fromOffset(LEFT, 388), UDim2.fromOffset(480, 16), { TextXAlignment = CENTER, Parent = content })
end

-- Your own heroes, with a button to show each one.
local function drawHeroes(content, state, actions)
	text(string.format("Show up to %d heroes. Friends can borrow the ones you show, and no others, also while you are offline.", GameConfig.Showcase), 13, Theme.Muted, UDim2.fromOffset(4, 38), UDim2.fromOffset(710, 20), { Parent = content })
	local list = Theme.list(content, UDim2.fromOffset(0, 62), UDim2.fromOffset(720, 344))
	local ids, power = {}, {}
	for id, owned in state.companions do
		table.insert(ids, id)
		power[id] = Formulas.companionDps(id, owned, state)
	end
	table.sort(ids, function(a, b)
		return if power[a] == power[b] then a < b else power[a] > power[b]
	end)
	for order, id in ids do
		local owned = state.companions[id]
		local rarity = Formulas.rarity(id, owned)
		local shown = table.find(state.profile.heroes, id) ~= nil
		frame(Theme.Row, UDim2.new(), UDim2.new(1, -12, 0, 56), {
			Theme.corner(12),
			Theme.portrait(id, UDim2.fromOffset(10, 7), UDim2.fromOffset(42, 42), rarity),
			Theme.rarityText(rarity, text(Formulas.getCompanion(id).Name, 16, Theme.Text, UDim2.fromOffset(64, 8), UDim2.fromOffset(170, 20), { Font = Theme.Bold })),
			text(Theme.stars(Formulas.stars(owned.dupes)), 15, Theme.Gold, UDim2.fromOffset(240, 8), UDim2.fromOffset(100, 20)),
			text(string.format("Lv. %d    DPS %s", owned.level, Formulas.short(power[id])), 13, Theme.Muted, UDim2.fromOffset(64, 30), UDim2.fromOffset(300, 18)),
			Theme.button(if shown then "On profile ✓" else "Show", if shown then Theme.Accent else Theme.Off, UDim2.new(1, -138, 0.5, -17), UDim2.fromOffset(126, 34), function()
				actions.request("showcase", id)
			end),
		}, { Name = "Hero_" .. id, LayoutOrder = order, Parent = list })
	end
	return list
end

local function drawAchievements(content, state, actions)
	local list = Theme.list(content, UDim2.fromOffset(0, 40), UDim2.fromOffset(720, 366))
	for order, achievement in Achievements.List do
		local done = state.achievements[achievement.Id] == true
		local have = if done then achievement.Need else Achievements.progress(state, achievement)
		local used = state.profile.title == achievement.Id
		local row = frame(if done then Theme.Row else Theme.Night, UDim2.new(), UDim2.new(1, -12, 0, 60), {
			Theme.corner(12),
			Theme.stroke(Theme.rarityColor(achievement.Rarity), 1.5, if done then 0.2 else 0.75),
			text(if done then "🏆" else "🔒", 26, Theme.Text, UDim2.fromOffset(8, 0), UDim2.fromOffset(44, 60), { TextXAlignment = CENTER, TextTransparency = if done then 0 else 0.4 }),
			Theme.rarityText(achievement.Rarity, text(achievement.Title, 16, Theme.Text, UDim2.fromOffset(60, 8), UDim2.fromOffset(220, 20), { Font = Theme.Black })),
			text(achievement.Text, 13, Theme.Muted, UDim2.fromOffset(60, 31), UDim2.fromOffset(300, 18)),
			text("✨ " .. Achievements.Dust[achievement.Rarity] .. " dust", 12, if done then Theme.Muted else Theme.Gold, UDim2.fromOffset(286, 10), UDim2.fromOffset(100, 16), { Font = Theme.Bold }),
		}, { Name = achievement.Id, LayoutOrder = if done then order else order + #Achievements.List, Parent = list })
		if done then
			Theme.button(if used then "Your title ✓" else "Use title", if used then Theme.Accent else Theme.Off, UDim2.new(1, -142, 0.5, -17), UDim2.fromOffset(130, 34), function()
				actions.request("title", achievement.Id)
			end).Parent = row
		else
			frame(Theme.Row, UDim2.new(1, -252, 0, 34), UDim2.fromOffset(240, 10), {
				Theme.round(),
				frame(Theme.rarityColor(achievement.Rarity), UDim2.new(), UDim2.fromScale(have / achievement.Need, 1), { Theme.round() }),
			}, { Parent = row })
			text(Formulas.short(have) .. " / " .. Formulas.short(achievement.Need), 12, Theme.Text, UDim2.new(1, -252, 0, 12), UDim2.fromOffset(240, 16), { Font = Theme.Bold, TextXAlignment = RIGHT, Parent = row })
		end
	end
	return list
end

-- content is an empty 720 x 410 frame.
function ProfileScreen.draw(content, state, actions)
	if other and not card then
		text("Loading their profile...", 15, Theme.Muted, UDim2.new(), UDim2.fromOffset(720, 60), { TextXAlignment = CENTER, Parent = content })
		return nil
	end
	local shown = card or ownCard(state)
	if inspected and shown.heroes[inspected] then
		return drawHero(content, shown.heroes[inspected], actions)
	end
	if other then
		drawCard(content, shown, 0, actions)
		return nil
	end
	for index, name in PAGES do
		Theme.button(name, if page == name then Theme.Accent else Theme.Row, UDim2.fromOffset((index - 1) * 126, 0), UDim2.fromOffset(120, 30), function()
			page = name
			actions.redraw(true)
		end).Parent = content
	end
	if page == "Heroes" then
		return drawHeroes(content, state, actions)
	elseif page == "Achievements" then
		return drawAchievements(content, state, actions)
	end
	drawCard(content, shown, 38, actions)
	return nil
end

-- What the server answered for the profile that was asked for.
function ProfileScreen.receive(userId, answer)
	if other == userId then
		card = answer
	end
end

return ProfileScreen
