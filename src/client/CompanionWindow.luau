-- One companion: its picture with a gear slot at each corner, its stats and abilities, and the gear bag beside it.
local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Formulas = require(Shared.Formulas)
local Theme = require(script.Parent.Theme)
local make, text, frame = Theme.make, Theme.text, Theme.frame

local CENTER = Enum.TextXAlignment.Center
local SLOT_SIZE = 70
local CELL = 86

local CompanionWindow = {}
local bag
local filter = "All"

local function gearSlot(slot, position, companionId, owned, actions)
	local gearId = owned.gear and owned.gear[slot.Name]
	local color = if gearId then Theme.rarityColor(Formulas.getGear(gearId).Rarity) else Theme.Line
	local stroke = Theme.stroke(color, if filter == slot.Name then 3 else 1.5, 0.4)
	local button = make("TextButton", {
		Name = "Slot" .. slot.Name,
		Text = "",
		BackgroundColor3 = if gearId then color:Lerp(Theme.Night, 0.65) else Theme.Night,
		Position = position,
		Size = UDim2.fromOffset(SLOT_SIZE, SLOT_SIZE),
	}, {
		Theme.corner(12),
		stroke,
		text(slot.Icon, 28, Theme.Text, UDim2.fromOffset(0, 6), UDim2.new(1, 0, 0, 36), { TextXAlignment = CENTER, TextTransparency = if gearId then 0 else 0.7 }),
		text(if gearId then "+" .. Theme.percent(Formulas.gearValue(gearId)) else slot.Name, 12, if gearId then Theme.Text else Theme.Muted, UDim2.fromOffset(0, 47), UDim2.new(1, 0, 0, 16), { TextXAlignment = CENTER, Font = Theme.Bold }),
	})
	Theme.hover(button, stroke, color, Theme.Text)
	button.Activated:Connect(function()
		filter = slot.Name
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
	local free = Formulas.freeGear(gear.Id, state.gear, state.companions)
	local stroke = Theme.stroke(if worn then Theme.Gold else color, if worn then 3 else 1.5, 0.4)
	local usable = worn or free > 0
	local button = make("TextButton", {
		Name = gear.Id,
		Text = "",
		LayoutOrder = order,
		BackgroundColor3 = color:Lerp(Theme.Night, if usable then 0.65 else 0.85),
	}, {
		Theme.corner(12),
		stroke,
		text(Formulas.getGearSlot(gear.Slot).Icon, 26, Theme.Text, UDim2.fromOffset(0, 16), UDim2.new(1, 0, 0, 30), { TextXAlignment = CENTER, TextTransparency = if usable then 0 else 0.5 }),
		text(if worn then "WORN" else free .. " free", 10, if worn then Theme.Gold else Theme.Muted, UDim2.fromOffset(6, 4), UDim2.new(1, -12, 0, 12), { TextXAlignment = Enum.TextXAlignment.Right, Font = Theme.Bold }),
		text("+" .. Theme.percent(Formulas.gearValue(gear.Id)), 14, Theme.Text, UDim2.fromOffset(0, 49), UDim2.new(1, 0, 0, 16), { TextXAlignment = CENTER, Font = Theme.Black }),
		text(Formulas.getGearSlot(gear.Slot).Stat, 11, Theme.Muted, UDim2.fromOffset(0, 65), UDim2.new(1, 0, 0, 14), { TextXAlignment = CENTER }),
	})
	Theme.hover(button, stroke, stroke.Color, Theme.Text)
	button.Activated:Connect(function()
		if worn then
			actions.request("takeOff", { companion = companionId, slot = gear.Slot })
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

	-- Left: the companion with a slot at each corner.
	local stage = frame(Color3.new(1, 1, 1), UDim2.fromOffset(0, 50), UDim2.fromOffset(330, 160), {
		Theme.corner(16),
		Theme.rarityStroke(rarity, if rarity == "Legendary" then 3 else 2),
		Theme.portrait(id, UDim2.fromOffset(115, 8), UDim2.fromOffset(100, 100), rarity),
		text(Theme.stars(Formulas.stars(owned.dupes)), 18, Theme.Gold, UDim2.fromOffset(90, 108), UDim2.fromOffset(150, 20), { TextXAlignment = CENTER, TextStrokeTransparency = 0.5 }),
		text(if missing then string.format("%d more %s for the next ★", missing, if missing == 1 then "copy" else "copies") else "Top star level", 10, Theme.Text, UDim2.fromOffset(86, 126), UDim2.fromOffset(158, 14), { TextXAlignment = CENTER }),
		text(string.format("Lv. %d   %s", owned.level, Theme.className(companion)), 12, Theme.Text, UDim2.fromOffset(86, 140), UDim2.fromOffset(158, 16), { TextXAlignment = CENTER, Font = Theme.Bold }),
	}, { Parent = content })
	Theme.rarityBackdrop(stage, rarity, 16)
	local corners = { UDim2.fromOffset(14, 8), UDim2.fromOffset(246, 8), UDim2.fromOffset(14, 83), UDim2.fromOffset(246, 83) }
	for index, slot in GameConfig.GearSlots do
		gearSlot(slot, corners[index], id, owned, actions).Parent = stage
	end

	-- Left: stats.
	local rows = {
		{ "Attack", Formulas.short(stats.attack) },
		{ "Attacks/sec", string.format("%.2f", stats.speed) },
		{ "Critical", Theme.percent(stats.crit) },
		{ "DPS", Formulas.short(stats.dps) },
	}
	for index, entry in rows do
		frame(Theme.Row, UDim2.fromOffset((index - 1) * 84, 216), UDim2.fromOffset(78, 36), {
			Theme.corner(9),
			text(entry[1], 10, Theme.Muted, UDim2.fromOffset(4, 3), UDim2.new(1, -8, 0, 12), { TextXAlignment = CENTER }),
			text(entry[2], 15, if index == 4 then Theme.Gold else Theme.Text, UDim2.fromOffset(4, 15), UDim2.new(1, -8, 0, 17), { Font = Theme.Black, TextXAlignment = CENTER }),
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
		frame(if open then color:Lerp(Theme.Night, 0.6) else Theme.Night, UDim2.fromOffset(0, place * 33), UDim2.fromOffset(324, 31), {
			Theme.corner(9),
			Theme.stroke(if open then color else Theme.Line, 1, 0.4),
			text(title, 12, if open then Theme.Text else Theme.Muted, UDim2.fromOffset(10, 2), UDim2.fromOffset(200, 15), { Font = Theme.Bold }),
			text(note, 11, extra or (if open then Theme.Gold else Theme.Muted), UDim2.new(1, -120, 0, 2), UDim2.fromOffset(110, 15), { Font = Theme.Bold, TextXAlignment = Enum.TextXAlignment.Right }),
			text(detail, 10, Theme.Muted, UDim2.fromOffset(10, 16), UDim2.new(1, -16, 0, 12)),
		}, { Name = name, Parent = abilities })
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
		local ability = Formulas.abilities(id)[index]
		local open = Formulas.ability(id, index, owned.level) ~= nil
		local every = ability.Every and Formulas.every(id, index, owned.level)
		abilityRow(place, "Ability" .. index, ability.Name, if open then "Unlocked" else "🔒 Level " .. GameConfig.AbilityLevels[index], Formulas.abilityText(ability, every), open)
	end

	local inTeam = table.find(state.equipped, id) ~= nil
	if owned.from then
		-- Someone else's hero: it can be looked at and sent back, not changed.
		frame(Theme.Row, UDim2.fromOffset(346, 0), UDim2.fromOffset(374, 406), {
			Theme.corner(12),
			text("🤝", 54, Theme.Text, UDim2.fromOffset(0, 70), UDim2.new(1, 0, 0, 64), { TextXAlignment = CENTER }),
			text("Borrowed from " .. owned.from, 20, Theme.Text, UDim2.fromOffset(16, 142), UDim2.new(1, -32, 0, 26), { Font = Theme.Black, TextXAlignment = CENTER }),
			text("Keeps its own stars and gear.\nFights at the level of your highest hero, or its own level when that is lower.", 14, Theme.Muted, UDim2.fromOffset(30, 176), UDim2.new(1, -60, 0, 70), { TextXAlignment = CENTER, TextWrapped = true }),
			Theme.button("Borrow another", Theme.Accent, UDim2.new(0.5, -90, 0, 268), UDim2.fromOffset(180, 42), function()
				actions.openMenu("Borrow")
			end),
		}, { Parent = content })
		Theme.button("Send back", Theme.Off, UDim2.fromOffset(0, 362), UDim2.fromOffset(330, 44), function()
			actions.request("returnHero")
		end).Parent = content
		return companion.Name .. "   ·   " .. rarity .. (if rarity ~= companion.Rarity then " (evolved)" else ""), color
	end
	Theme.levelButton(owned, UDim2.fromOffset(0, 362), UDim2.fromOffset(168, 44), live, function(levels)
		actions.levelUp(id, levels)
	end).Parent = content
	Theme.steps("level", UDim2.fromOffset(174, 362), UDim2.fromOffset(156, 44), function()
		actions.redraw()
	end).Parent = content
	Theme.button(if inTeam then "Remove" else "Add to team", if inTeam then Theme.Off else Theme.Accent, UDim2.fromOffset(220, 8), UDim2.fromOffset(110, 30), function()
		actions.request("equip", id)
	end).Parent = content

	-- Right: the gear bag.
	local names = { "All" }
	for _, slot in GameConfig.GearSlots do
		table.insert(names, slot.Name)
	end
	for index, name in names do
		Theme.button(name, if filter == name then Theme.Accent else Theme.Row, UDim2.fromOffset(346 + (index - 1) * 75, 0), UDim2.fromOffset(71, 34), function()
			filter = name
			actions.redraw()
		end).Parent = content
	end
	local scrolled = if bag then bag.CanvasPosition else Vector2.new()
	bag = make("ScrollingFrame", {
		Name = "Bag",
		Position = UDim2.fromOffset(346, 44),
		Size = UDim2.fromOffset(374, 262),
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
	local slotCount = #GameConfig.GearSlots
	for index, gear in GameConfig.Gear do
		if (state.gear[gear.Id] or 0) > 0 and (filter == "All" or filter == gear.Slot) then
			count += 1
			local rarityIndex, slotIndex = (index - 1) // slotCount, (index - 1) % slotCount
			local order = slotIndex - rarityIndex * slotCount -- best rarity first
			bagCell(gear, order, id, owned, state, actions).Parent = bag
		end
	end
	bag.Parent = content
	bag.CanvasPosition = scrolled
	if count == 0 then
		text("No gear here yet. Roll the gear banner to find some.", 14, Theme.Muted, UDim2.fromOffset(346, 150), UDim2.fromOffset(374, 40), { TextXAlignment = CENTER, Parent = content })
	end

	-- Right: evolving, once it has every star.
	local cost, higher = Formulas.evolution(id, owned)
	local able = cost and not missing and state.essence >= cost
	local need = if not cost then "The highest rarity there is" elseif missing then "Needs every star first" else string.format("Costs %s essence", Formulas.short(cost))
	frame(Theme.Row, UDim2.fromOffset(346, 312), UDim2.fromOffset(374, 44), {
		Theme.corner(12),
		text(if cost then "Evolve to " .. higher else "Fully evolved", 14, if cost then Theme.rarityColor(higher) else Theme.Gold, UDim2.fromOffset(12, 5), UDim2.fromOffset(210, 18), { Font = Theme.Bold }),
		text(string.format("%s   ·   🧬 %s", need, Formulas.short(state.essence)), 11, Theme.Muted, UDim2.fromOffset(12, 24), UDim2.fromOffset(230, 14)),
	}, { Name = "Evolve", Parent = content })
	if cost then
		Theme.button("Evolve", if able then Theme.Good else Theme.Off, UDim2.fromOffset(606, 318), UDim2.fromOffset(106, 32), function()
			actions.evolve(id)
		end).Parent = content
	end

	Theme.button("Auto-equip team", Theme.Good, UDim2.fromOffset(346, 362), UDim2.fromOffset(182, 44), actions.autoEquip).Parent = content
	Theme.button("Roll for gear", Theme.Accent, UDim2.fromOffset(536, 362), UDim2.fromOffset(184, 44), function()
		actions.openMenu("Gacha", "gear")
	end).Parent = content
	return companion.Name .. "   ·   " .. rarity .. (if rarity ~= companion.Rarity then " (evolved)" else ""), color
end

return CompanionWindow
