-- One companion: its picture with a gear slot at each corner, its stats and abilities, and the gear bag beside it.
local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Formulas = require(Shared.Formulas)
local Keywords = require(script.Parent.Keywords)
local Theme = require(script.Parent.Theme)
local make, text, frame = Theme.make, Theme.text, Theme.frame

local CENTER = Enum.TextXAlignment.Center
local SLOT_SIZE = UDim2.fromOffset(78, 46)
local CELL = 86

local CompanionWindow = {}
local filter = "All"
local showStars = false -- the star powers take the place of the gear bag

local function gearSlot(slot, position, companionId, owned, state, actions)
	local gearId = owned.gear and owned.gear[slot.Name]
	local color = if gearId then Theme.rarityColor(Formulas.getGear(gearId).Rarity) else Theme.Line
	local stars = if gearId then Formulas.wornStars(owned, state)[slot.Name] or 0 else 0
	local stroke = Theme.stroke(color, if filter == slot.Name then 3 else 1.5, 0.4)
	local button = make("TextButton", {
		Name = "Slot" .. slot.Name,
		Text = "",
		BackgroundColor3 = if gearId then color:Lerp(Theme.Night, 0.65) else Theme.Night,
		Position = position,
		Size = SLOT_SIZE,
	}, {
		Theme.corner(12),
		stroke,
		frame(color, UDim2.fromOffset(2, 6), UDim2.fromOffset(34, 34), { Theme.gearLook(gearId or slot.Name .. "_Common", if gearId then 0 else 0.7) }, { BackgroundTransparency = 1 }),
		text(if gearId then Formulas.gearAmount(gearId, stars) else slot.Name, if gearId then 12 else 9, if gearId then Theme.Text else Theme.Muted, UDim2.fromOffset(34, if gearId then 18 else 15), UDim2.new(1, -36, 0, if gearId then 14 else 16), { TextXAlignment = CENTER, Font = Theme.Bold }),
		text(if gearId then GameConfig.GearShort[Formulas.getGear(gearId).Stat] else "", 10, Theme.Text, UDim2.fromOffset(34, 31), UDim2.new(1, -36, 0, 12), { Name = "Stat", TextXAlignment = CENTER, Font = Theme.Bold }),
		text(if stars > 0 then "★" .. stars else "", 10, Theme.Gold, UDim2.fromOffset(55, 3), UDim2.fromOffset(22, 14), { TextXAlignment = CENTER, Name = "Stars", Font = Theme.Black }),
		if gearId then Theme.statSign(Formulas.getGear(gearId).Stat, UDim2.fromOffset(if stars > 0 then 39 else 48, 3), 14, color:Lerp(Theme.Night, 0.65)) else nil,
	})
	Theme.hover(button, stroke, color, Theme.Text)
	button.Activated:Connect(function()
		filter, showStars = slot.Name, false
		actions.redraw()
	end)
	Theme.onRightClick(button, function()
		if gearId then
			actions.request("takeOff", { companion = companionId, slot = slot.Name })
		end
	end)
	return button
end

local function bagCell(gear, order, companionId, owned, state, actions)
	local color = Theme.rarityColor(gear.Rarity)
	local worn = owned.gear ~= nil and owned.gear[gear.Slot] == gear.Id
	local free, stars = Formulas.freeGear(gear.Id, state.gear, state.companions), Formulas.gearStars(state, gear.Id)
	local stroke = Theme.stroke(if worn then Theme.Gold else color, if worn then 3 else 1.5, 0.4)
	local usable = worn or free > 0
	local shade = color:Lerp(Theme.Night, if usable then 0.65 else 0.8)
	-- Someone else may be wearing the last one.
	local wearer = if usable then nil else Formulas.wearers(state, gear.Id, companionId)[1]
	local button = make("TextButton", {
		Name = gear.Id,
		Text = "",
		LayoutOrder = order,
		BackgroundColor3 = shade,
	}, {
		Theme.corner(12),
		stroke,
		frame(color, UDim2.fromOffset(23, 15), UDim2.fromOffset(38, 38), { Theme.gearLook(gear.Id, if usable then 0 else 0.35) }, { BackgroundTransparency = 1 }),
		text(if worn then "WORN" elseif wearer then "on " .. Formulas.getCompanion(wearer).Name else free .. " free", 10, if worn then Theme.Gold else Theme.Muted, UDim2.fromOffset(6, 4), UDim2.new(1, -12, 0, 12), { TextXAlignment = Enum.TextXAlignment.Right, Font = Theme.Bold }),
		text(Formulas.gearAmount(gear.Id, stars), 14, Theme.Text, UDim2.fromOffset(24, 53), UDim2.new(1, -28, 0, 16), { TextXAlignment = CENTER, Font = Theme.Black }),
		Theme.statSign(gear.Stat, UDim2.fromOffset(7, 52), 17, shade),
		text(if stars > 0 then "★" .. stars else "", 11, Theme.Gold, UDim2.fromOffset(6, 4), UDim2.fromOffset(30, 12), { Name = "Stars", Font = Theme.Black }),
		text(GameConfig.GearStats[gear.Stat], 11, Theme.Muted, UDim2.fromOffset(0, 69), UDim2.new(1, 0, 0, 13), { TextXAlignment = CENTER }),
	})
	Theme.hover(button, stroke, stroke.Color, Theme.Text)
	button.Activated:Connect(function()
		if worn then
			actions.request("takeOff", { companion = companionId, slot = gear.Slot })
		elseif wearer then
			actions.moveGear(gear.Id, wearer, companionId)
		else
			actions.request("wear", { companion = companionId, gear = gear.Id })
		end
	end)
	Theme.onRightClick(button, function()
		if worn then
			actions.request("takeOff", { companion = companionId, slot = gear.Slot })
		end
	end)
	return button
end

-- What every star gives this companion, with the ones it has lit up.
local function drawStars(content, id, dupes, color, actions)
	local have = Formulas.stars(dupes)
	text("★ Star powers", 17, Theme.Gold, UDim2.fromOffset(350, 0), UDim2.fromOffset(200, 34), { Font = Theme.Black, Parent = content })
	Theme.button("Back to gear", Theme.Off, UDim2.fromOffset(596, 0), UDim2.fromOffset(124, 34), function()
		showStars = false
		actions.redraw()
	end).Parent = content
	local list = Theme.list(content, UDim2.fromOffset(346, 42), UDim2.fromOffset(378, 364))
	list.Name = "StarPowers"
	for number, star in GameConfig.Stars do
		local steps, open = Formulas.starSteps(id, number), number <= have
		local missing = star.Copies - dupes
		local card = frame(if open then color:Lerp(Theme.Night, 0.6) else Theme.Night, UDim2.new(), UDim2.new(1, -12, 0, 32 + #steps * 31), {
			Theme.corner(10),
			Theme.stroke(if open then color else Theme.Line, if open then 1.5 else 1, 0.3),
			text(Theme.stars(number), 15, if open then Theme.Gold else Theme.Muted, UDim2.fromOffset(12, 6), UDim2.fromOffset(120, 18)),
			text(if open then "✓ Active" else string.format("%d more %s", missing, if missing == 1 then "copy" else "copies"), 12, if open then Color3.fromRGB(150, 240, 180) else Theme.Gold, UDim2.new(1, -142, 0, 6), UDim2.fromOffset(130, 18), { Font = Theme.Bold, TextXAlignment = Enum.TextXAlignment.Right }),
		}, { Name = "Star" .. number, LayoutOrder = number, Parent = list })
		for index, step in steps do
			-- What only this hero gets stands out.
			local special = index == 1 and GameConfig.StarPowers[Formulas.getCompanion(id).Id] ~= nil
			text(step[1], 12, if special then Theme.Gold elseif open then Theme.Text else Theme.Muted, UDim2.fromOffset(12, index * 31 - 3), UDim2.fromOffset(98, 28), { Font = Theme.Bold, TextWrapped = true, Parent = card })
			Keywords.whole(frame(color, UDim2.fromOffset(6, index * 31 - 4), UDim2.new(1, -12, 0, 30), {}, { Name = "Step" .. index, BackgroundTransparency = 1, Parent = card }), step[1], color, step[2], 11, 236, 28)
			Keywords.text(step[2], 11, if open then Theme.Text else Theme.Muted, UDim2.fromOffset(112, index * 31 - 3), UDim2.new(1, -122, 0, 28), 240, { TextWrapped = true, Parent = card })
		end
	end
end

-- content is an empty 720 x 410 frame. Returns the window title.
function CompanionWindow.draw(content, id, state, actions, live)
	local companion, owned = Formulas.getCompanion(id), Formulas.owned(state, id)
	local rarity = Formulas.rarity(id, owned)
	local color = Theme.rarityColor(rarity)
	local stats = Formulas.companionStats(id, owned, state)
	local missing = Formulas.copiesToNextStar(owned.dupes)

	-- Left: switch between team members.
	for index, memberId in state.equipped do
		local tab = make("TextButton", {
			Name = "Tab" .. index,
			Text = "",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset((index - 1) * 50, 0),
			Size = UDim2.fromOffset(42, 42),
			Parent = content,
		}, { Theme.portrait(memberId, UDim2.fromOffset(2, 2), UDim2.fromOffset(38, 38), Formulas.rarity(memberId, Formulas.owned(state, memberId))) })
		if memberId == id then
			frame(Theme.Gold, UDim2.fromOffset(8, 43), UDim2.fromOffset(26, 3), { Theme.round() }, { Parent = tab })
		end
		tab.Activated:Connect(function()
			if memberId ~= id then
				actions.openCompanion(memberId)
			end
		end)
	end

	-- Left: the companion with three slots on each side.
	local stage = frame(Color3.new(1, 1, 1), UDim2.fromOffset(0, 50), UDim2.fromOffset(330, 160), {
		Theme.corner(16),
		Theme.rarityStroke(rarity, if rarity == "Legendary" then 3 else 2),
		Theme.infoPortrait(id, UDim2.fromOffset(122, 30), 86, rarity, function()
			actions.heroInfo(id)
		end),
		text(Theme.stars(Formulas.stars(owned.dupes)), 18, Theme.Gold, UDim2.fromOffset(90, 114), UDim2.fromOffset(150, 17), { TextXAlignment = CENTER, TextStrokeTransparency = 0.5 }),
		text("Level " .. owned.level, 20, Theme.Text, UDim2.fromOffset(86, 4), UDim2.fromOffset(158, 24), { Name = "Level", TextXAlignment = CENTER, Font = Theme.Black, TextStrokeTransparency = 0.4 }),
		text(Theme.className(companion), 11, Theme.Text, UDim2.fromOffset(86, 129), UDim2.fromOffset(158, 12), { TextXAlignment = CENTER, Font = Theme.Bold }),
	}, { Parent = content })
	Theme.rarityBackdrop(stage, rarity, 16)
	local powers = Theme.button(if missing then string.format("★ Powers: %d more %s", missing, if missing == 1 then "copy" else "copies") else "★ Powers: all active", if showStars then Theme.Accent else Theme.Night, UDim2.fromOffset(90, 141), UDim2.fromOffset(150, 17), function()
		showStars = not showStars
		actions.redraw()
	end)
	powers.Name = "StarButton"
	powers.Label.TextSize = 11
	powers.Label.TextColor3 = Theme.Gold
	powers.Parent = stage
	for index, slot in GameConfig.GearSlots do
		gearSlot(slot, UDim2.fromOffset(if index % 2 == 1 then 6 else 246, 6 + (index - 1) // 2 * 51), id, owned, state, actions).Parent = stage
	end

	-- Left: stats.
	local rows = {
		{ "Attack", Formulas.short(stats.attack), "Attack" },
		{ "Speed", string.format("%.2f", stats.speed), "Speed" },
		{ "Crit", Theme.percent(stats.crit), "Crit" },
		{ "Crit dmg", "+" .. Theme.percent(stats.critDamage), "CritDamage" },
		{ "Cooldown", (if stats.cooldown > 0 then "-" else "") .. Theme.percent(stats.cooldown), "Cooldown" },
		{ "DPS", Formulas.short(stats.dps) },
	}
	for index, entry in rows do
		frame(Theme.Row, UDim2.fromOffset((index - 1) * 55.6, 216), UDim2.fromOffset(52, 36), {
			Theme.corner(9),
			if entry[3] then Theme.statSign(entry[3], UDim2.fromOffset(3, 3), 12, Theme.Row) else nil,
			text(entry[1], if #entry[1] > 6 then 8 else 9, Theme.Muted, UDim2.fromOffset(if entry[3] then 16 else 0, 3), UDim2.new(1, if entry[3] then -16 else 0, 0, 12), { TextXAlignment = CENTER }),
			text(entry[2], 13, if index == #rows then Theme.Gold else Theme.Text, UDim2.fromOffset(0, 15), UDim2.new(1, 0, 0, 17), { Font = Theme.Black, TextXAlignment = CENTER }),
		}, { Parent = content })
	end

	-- Left: what the levels give. First the next level bonus, then the abilities in the order they are learned. A locked one
	-- shows the level that unlocks it.
	local order = Formulas.abilityOrder(id)
	local abilities = make("ScrollingFrame", {
		Name = "Abilities",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 257),
		Size = UDim2.fromOffset(334, 99),
		CanvasSize = UDim2.fromOffset(0, (#order + 1) * 33),
		ScrollBarThickness = 5,
		Parent = content,
	})
	local function abilityRow(place, name, title, note, detail, open, extra)
		local row = frame(if open then color:Lerp(Theme.Night, 0.6) else Theme.Night, UDim2.fromOffset(0, place * 33), UDim2.fromOffset(324, 31), {
			Theme.corner(9),
			Theme.stroke(if open then color else Theme.Line, 1, 0.4),
			text(title, 12, if open then Theme.Text else Theme.Muted, UDim2.fromOffset(10, 2), UDim2.fromOffset(200, 15), { Font = Theme.Bold }),
			text(note, 11, extra or (if open then Theme.Gold else Theme.Muted), UDim2.new(1, -120, 0, 2), UDim2.fromOffset(110, 15), { Font = Theme.Bold, TextXAlignment = Enum.TextXAlignment.Right }),
			Keywords.text(detail, 10, Theme.Muted, UDim2.fromOffset(10, 16), UDim2.new(1, -16, 0, 12), 308),
		}, { Name = name, Parent = abilities })
		Keywords.whole(row, title, color, detail, 10, 296, 12)
	end
	local at, bonus = Formulas.nextMilestone(id, owned.level)
	local so = Formulas.milestones(id, owned.level)
	local have = { string.format("x%.2f attack", so.attack) }
	for _, entry in { { so.team, "+%d%% team damage" }, { so.cast, "abilities %d%% sooner" }, { so.ultimate, "ultimate %d%% sooner" } } do
		if entry[1] > 0 then
			table.insert(have, string.format(entry[2], entry[1] * 100 + 0.5))
		end
	end
	abilityRow(0, "Bonus", "Next bonus: " .. bonus, "Level " .. at, if #so.kinds > 0 then "So far: " .. table.concat(have, ", ") else string.format("One every %d levels", GameConfig.Milestones.Every), true, Theme.Text)
	for place, index in order do
		local ability = Formulas.tuned(id, index, owned.dupes)
		local open = Formulas.ability(id, index, owned.level) ~= nil
		local every = ability.Every and Formulas.every(id, index, owned.level, stats.cooldown, stats.tempo, owned.dupes)
		abilityRow(place, "Ability" .. index, ability.Name, if open then "Unlocked" else "Level " .. Formulas.abilityLevel(id, index), Formulas.abilityText(ability, every), open)
	end

	local inTeam = table.find(state.equipped, id) ~= nil
	if owned.from then
		-- Someone else's hero: it can be looked at and sent back, not changed.
		local lent = frame(Theme.Row, UDim2.fromOffset(346, 0), UDim2.fromOffset(374, 406), {
			Theme.corner(12),
			text("Borrowed from " .. owned.from, 20, Theme.Text, UDim2.fromOffset(16, 142), UDim2.new(1, -32, 0, 26), { Font = Theme.Black, TextXAlignment = CENTER }),
			text("Keeps its own stars and gear.\nCapped at your highest hero level.", 14, Theme.Muted, UDim2.fromOffset(30, 176), UDim2.new(1, -60, 0, 70), { TextXAlignment = CENTER, TextWrapped = true }),
			Theme.button("Borrow another", Theme.Accent, UDim2.new(0.5, -90, 0, 268), UDim2.fromOffset(180, 42), function()
				actions.openMenu("Borrow")
			end),
		})
		if showStars then
			drawStars(content, id, owned.dupes, color, actions)
		else
			lent.Parent = content
		end
		Theme.button("Send back", Theme.Off, UDim2.fromOffset(0, 362), UDim2.fromOffset(330, 44), function()
			actions.request("returnHero")
		end).Parent = content
		return companion.Name .. "   ·   " .. rarity .. (if rarity ~= companion.Rarity then " (evolved)" else ""), color
	end
	Theme.levelButton(id, owned, UDim2.fromOffset(0, 362), UDim2.fromOffset(168, 44), live, function(levels)
		actions.levelUp(id, levels)
	end).Parent = content
	Theme.steps("level", UDim2.fromOffset(174, 362), UDim2.fromOffset(156, 44), function()
		actions.redraw()
	end).Parent = content
	Theme.button(if inTeam then "Remove" else "Add to team", if inTeam then Theme.Off else Theme.Accent, UDim2.fromOffset(220, 8), UDim2.fromOffset(110, 30), function()
		actions.request("equip", id)
	end).Parent = content

	local title = companion.Name .. "   ·   " .. rarity .. (if rarity ~= companion.Rarity then " (evolved)" else "")
	if showStars then
		drawStars(content, id, owned.dupes, color, actions)
		return title, color
	end

	-- Right: the gear bag.
	local tabs = { { Name = "All" }, table.unpack(GameConfig.GearSlots) }
	for index, entry in tabs do
		local button = Theme.button(if index == 1 then "All" else "", if filter == entry.Name then Theme.Accent else Theme.Row, UDim2.fromOffset(346 + (index - 1) * 54, 0), UDim2.fromOffset(50, 34), function()
			filter = entry.Name
			actions.redraw()
		end)
		button.Name = "Filter" .. entry.Name
		if index > 1 then
			frame(Theme.Night, UDim2.fromOffset(10, 2), UDim2.fromOffset(30, 30), { Theme.gearLook(entry.Name .. "_Common") }, { BackgroundTransparency = 1, Parent = button })
		end
		button.Parent = content
	end
	local bag = make("ScrollingFrame", {
		Name = "Bag",
		Position = UDim2.fromOffset(346, 44),
		Size = UDim2.fromOffset(374, 198),
		BackgroundColor3 = Theme.Night,
		BorderSizePixel = 0,
		ScrollBarThickness = 5,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, {
		Theme.corner(12),
		make("UIPadding", { PaddingTop = UDim.new(0, 7), PaddingLeft = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7) }),
		make("UIGridLayout", { CellSize = UDim2.fromOffset(CELL - 2, CELL), CellPadding = UDim2.fromOffset(5, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local count = 0
	local kinds = #GameConfig.GearKinds
	for index, gear in GameConfig.Gear do
		if (state.gear[gear.Id] or 0) > 0 and (filter == "All" or filter == gear.Slot) then
			count += 1
			local rarityIndex, kindIndex = (index - 1) // kinds, (index - 1) % kinds
			local order = kindIndex - rarityIndex * kinds -- best rarity first
			bagCell(gear, order, id, owned, state, actions).Parent = bag
		end
	end
	bag:SetAttribute("Page", filter) -- another kind of gear starts at the top
	bag.Parent = content
	if count == 0 then
		text("No gear here yet. Roll the gear banner to find some.", 14, Theme.Muted, UDim2.fromOffset(346, 120), UDim2.fromOffset(374, 40), { TextXAlignment = CENTER, Parent = content })
	end

	-- Right: evolving. What it takes, how far along that is, what it gives and where essence comes from.
	local cost, higher = Formulas.evolution(id, owned)
	local stars, most = Formulas.stars(owned.dupes), #GameConfig.Stars
	local panel = frame(Theme.Row, UDim2.fromOffset(346, 248), UDim2.fromOffset(374, 108), {
		Theme.corner(12),
		text(if cost then "Evolve to " .. higher else "Fully evolved", 14, if cost then Theme.rarityColor(higher) else Theme.Gold, UDim2.fromOffset(12, 6), UDim2.fromOffset(240, 18), { Font = Theme.Bold }),
		text(if cost then string.format("x%.2f attack. Keeps its level, stars and abilities.", Formulas.evolutionGain(id, owned)) else "This is the highest rarity there is.", 11, Theme.Text, UDim2.fromOffset(12, 25), UDim2.fromOffset(250, 14)),
	}, { Name = "Evolve", Parent = content })
	local gives = {}
	for _, name in GameConfig.RarityOrder do
		table.insert(gives, name .. " " .. GameConfig.Evolution.Essence[name])
	end
	text("Summons give essence:\n" .. table.concat(gives, ", "), 10, Theme.Muted, UDim2.fromOffset(12, 76), UDim2.new(1, -24, 0, 26), { Parent = panel })
	if cost then
		local able = not missing and state.essence >= cost
		for index, need in { { string.format("★ %d / %d stars", stars, most), stars / most }, { string.format("%s / %s essence", Formulas.short(state.essence), Formulas.short(cost)), state.essence / cost } } do
			local done = need[2] >= 1
			local x = 12 + (index - 1) * 178
			text((if done then "✓ " else "") .. need[1], 11, if done then Color3.fromRGB(150, 240, 180) else Theme.Gold, UDim2.fromOffset(x, 44), UDim2.fromOffset(170, 16), { Font = Theme.Bold, Parent = panel })
			frame(Theme.Night, UDim2.fromOffset(x, 62), UDim2.fromOffset(170, 8), {
				Theme.round(),
				frame(if done then Theme.Good else Theme.Gold, UDim2.new(), UDim2.fromScale(math.clamp(need[2], 0, 1), 1), { Theme.round() }),
			}, { Parent = panel })
		end
		Theme.button("Evolve", if able then Theme.Good else Theme.Off, UDim2.fromOffset(606, 256), UDim2.fromOffset(106, 32), function()
			actions.evolve(id)
		end).Parent = content
	end

	local bare = next(owned.gear or {}) == nil
	Theme.button("Remove all gear", if bare then Theme.Off else Theme.Danger, UDim2.fromOffset(480, 362), UDim2.fromOffset(126, 44), function()
		actions.request("takeOffAll", id)
	end).Parent = content
	Theme.button("Equip best gear", Theme.Good, UDim2.fromOffset(346, 362), UDim2.fromOffset(128, 44), function()
		actions.equipBest(id)
	end).Parent = content
	Theme.button("Roll for gear", Theme.Accent, UDim2.fromOffset(612, 362), UDim2.fromOffset(108, 44), function()
		actions.openMenu("Gacha", "gear")
	end).Parent = content
	return title, color
end

return CompanionWindow
