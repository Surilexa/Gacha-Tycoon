-- Turns spare gear and extra companion copies into dust or a shot at a higher rarity,
-- and sells any item outright for dust. Everything is on a grid, and the panel beside it tells all about one item: the one
-- under the mouse, or else the one that was pressed last.
local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Formulas = require(Shared.Formulas)
local Reveal = require(script.Parent.Reveal)
local Theme = require(script.Parent.Theme)
local make, text, frame = Theme.make, Theme.text, Theme.frame

local CENTER = Enum.TextXAlignment.Center
local CELL = Vector2.new(68, 72)
local PANEL = 268
local STATS = { "Attack", "Speed", "Crit", "CritDamage", "Cooldown" }
local ALL_RARITIES = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Ultimate", "Mythic" }
local TABS = { { "gear", "Spare gear" }, { "companion", "Extra copies" }, { "shop", "Dust shop" } }

local Forge = {}
local tab = "gear"
local armed = false -- "Recycle all" waits for a second press
local filtering = false -- the filter is unfolded
local chosen = {} -- [tab] = the item that was pressed last
-- What is shown and used.
local picked = { Common = true, Uncommon = true, Rare = true, Epic = true, Legendary = true, Ultimate = true, Mythic = true }
local stats = { Attack = true, Speed = true, Crit = true, CritDamage = true, Cooldown = true }

function Forge.reset()
	armed, filtering = false, false
end

local function rarityIndex(id)
	return Formulas.rank(Formulas.getItem(id).Rarity)
end

local function passes(id)
	local item = Formulas.getItem(id)
	return picked[item.Rarity] and (not item.Stat or stats[item.Stat])
end

-- The rarities and stats there are to choose from on this tab.
local function choices()
	return if tab == "shop" then ALL_RARITIES else Formulas.rarities(tab), if tab == "companion" then {} else STATS
end

local function countOff(names, set)
	local count = 0
	for _, name in names do
		count += if set[name] then 0 else 1
	end
	return count
end

local function combine(actions, id)
	actions.request("combine", { id = id }, function(prize)
		if prize then
			Reveal.play({ prize })
		else
			actions.toast("No luck this time. You got one copy back.")
		end
	end)
end

-- The panel about one item ------------------------------------------------------------------------------

local function describe(panel, id, spares, state, actions)
	Theme.clear(panel)
	if not id then
		return
	end
	local item = Formulas.getItem(id)
	local color, gear = Theme.rarityColor(item.Rarity), Formulas.getGear(id)
	local function line(content, size, tint, x, y, width, height, extra)
		extra = extra or {}
		extra.Parent = panel
		return text(content, size, tint, UDim2.fromOffset(x, y), UDim2.fromOffset(width, height), extra)
	end
	panel:SetAttribute("Item", id)
	panel.UIStroke.Color = color
	Theme.picture(id, UDim2.fromOffset(12, 12), 76).Parent = panel
	Theme.rarityText(item.Rarity, line(item.Name, 15, color, 98, 12, PANEL - 108, 38, { Name = "Title", Font = Theme.Black, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }))
	if gear then
		local copies, stars = Formulas.gearCopies(state, id), Formulas.gearStars(state, id)
		line(gear.Slot, 12, Theme.Muted, 98, 50, 80, 16)
		line(Theme.stars(stars), 14, Theme.Gold, 98, 68, 150, 18)
		Theme.statSign(gear.Stat, UDim2.fromOffset(14, 98), 24, Theme.Night).Parent = panel
		line(Formulas.gearText(id, stars), 17, Theme.Text, 46, 98, PANEL - 56, 24, { Name = "Gives", Font = Theme.Black })
		local more = Formulas.copiesToNextStar(copies - 1)
		line(if copies < 1 then "You have not found this one yet." elseif more then string.format("★%d in %d more: %s", stars + 1, more, Formulas.gearText(id, stars + 1)) else "All stars reached", 12, Theme.Gold, 14, 126, PANEL - 24, 16)
		local names = {}
		for _, wearer in Formulas.wearers(state, id) do
			table.insert(names, Formulas.getCompanion(wearer).Name)
		end
		line(if #names > 0 then "Worn by " .. table.concat(names, ", ") else "Nobody wears this", 12, Theme.Muted, 14, 144, PANEL - 24, 16)
	else
		local owned = state.companions[id]
		line(Theme.className(item), 12, Theme.Muted, 98, 50, PANEL - 108, 16)
		line(if owned then Theme.stars(Formulas.stars(owned.dupes)) else "Not summoned yet", if owned then 14 else 12, Theme.Gold, 98, 68, 150, 18)
		if owned then
			line(string.format("Level %d    DPS %s", owned.level, Formulas.short(Formulas.companionDps(id, owned, state))), 15, Theme.Text, 14, 100, PANEL - 24, 20, { Font = Theme.Bold })
			local more = Formulas.copiesToNextStar(owned.dupes)
			line(if more then string.format("Next ★ in %d more %s", more, if more == 1 then "copy" else "copies") else "All stars reached", 12, Theme.Gold, 14, 126, PANEL - 24, 16)
		else
			line(Formulas.abilities(id)[1].Name .. ", " .. Formulas.abilities(id)[2].Name, 13, Theme.Text, 14, 100, PANEL - 24, 34, { TextWrapped = true })
		end
	end
	frame(Theme.Line, UDim2.fromOffset(14, 167), UDim2.fromOffset(PANEL - 28, 1), nil, { BackgroundTransparency = 0.5, Parent = panel })

	if tab == "shop" then
		local price, tier = GameConfig.Dust.Price[item.Rarity], Formulas.tierWith(item.Rarity)
		-- Ultimate heroes and Mythic gear open with the tier that has them.
		local locked = state.best < GameConfig.Tiers[tier].Zone
		line("No luck involved: dust buys exactly this item. Top heroes you summon twice give some dust too.", 12, Theme.Muted, 14, 176, PANEL - 28, 48, { TextWrapped = true })
		local buy = Theme.button(if locked then "🔒 Tier " .. tier else Formulas.short(price) .. " dust", if not locked and state.dust >= price then Theme.Good else Theme.Off, UDim2.new(0, 12, 1, -54), UDim2.new(1, -24, 0, 42), function()
			actions.request("buyWithDust", { id = id }, function(prize)
				Reveal.play({ prize })
			end)
		end)
		buy.Name = "BuyWithDust"
		buy.Parent = panel
		return
	end
	local count, chance = spares[id] or 0, GameConfig.Combine.Chance[item.Rarity]
	line(count .. (if count == 1 then " spare" else " spares"), 14, Theme.Text, 14, 174, 140, 18, { Name = "Spares", Font = Theme.Black })
	if chance then
		-- Every outcome and its odds are here, before anything is spent.
		local prizes, nextRarity = Formulas.combineResults(tab, id), Formulas.nextRarity(item.Rarity)
		line(string.format("Combine %d:  %s %s", GameConfig.Combine.Copies, Theme.percent(chance), nextRarity), 13, Theme.rarityColor(nextRarity), 14, 196, PANEL - 24, 16, { Font = Theme.Bold })
		line(if #prizes > 1 then string.format("%s for each of %d kinds", Theme.odds(chance * 100 / #prizes), #prizes) else Formulas.getItem(prizes[1]).Name, 12, Theme.Muted, 14, 214, PANEL - 24, 15)
		line(Theme.percent(1 - chance) .. " one copy back", 12, Theme.Muted, 14, 231, PANEL - 24, 15)
		local try = Theme.button("Combine " .. GameConfig.Combine.Copies, if count >= GameConfig.Combine.Copies then Theme.Accent else Theme.Off, UDim2.new(0, 12, 1, -54), UDim2.new(0.5, -16, 0, 42), function()
			combine(actions, id)
		end)
		try.Name = "Combine"
		try.Parent = panel
	else
		line("This rarity cannot be combined.", 12, Theme.Muted, 14, 196, PANEL - 24, 16)
	end
	local recycle = Theme.button("Recycle 1  +" .. Formulas.short(GameConfig.Dust.Recycle[item.Rarity]), Theme.Row, if chance then UDim2.new(0.5, 4, 1, -54) else UDim2.new(0, 12, 1, -54), if chance then UDim2.new(0.5, -16, 0, 42) else UDim2.new(1, -24, 0, 42), function()
		actions.request("recycle", { id = id, count = 1 })
	end)
	recycle.Name = "Recycle"
	recycle.Label.TextSize = 13
	recycle.Parent = panel
end

-- The grid ----------------------------------------------------------------------------------------------

-- corner is the word in the lower left of the cell, and ready lights it up.
local function cell(list, order, id, corner, ready, onHover, onPress)
	local item = Formulas.getItem(id)
	local color = Theme.rarityColor(item.Rarity)
	local lit = chosen[tab] == id
	local stroke = Theme.stroke(if lit then Theme.Gold else color, if lit then 3 else 1.5, if lit then 0 else 0.4)
	local gear = item.Stat ~= nil
	local shade = color:Lerp(Theme.Night, 0.7)
	local button = make("TextButton", {
		Name = "Item_" .. id,
		Text = "",
		LayoutOrder = order,
		BackgroundColor3 = shade,
		Parent = list,
	}, {
		Theme.corner(11),
		stroke,
		if gear then frame(color, UDim2.fromOffset(11, 3), UDim2.fromOffset(46, 46), { Theme.gearLook(id) }, { BackgroundTransparency = 1 })
			else Theme.portrait(id, UDim2.fromOffset(13, 5), UDim2.fromOffset(42, 42)),
		if gear then Theme.statSign(item.Stat, UDim2.fromOffset(5, 51), 17, shade) else nil,
		text(corner, 12, if ready then Color3.fromRGB(150, 240, 180) else Theme.Text, UDim2.fromOffset(if gear then 24 else 4, 51), UDim2.new(1, if gear then -29 else -8, 0, 17), { Name = "Count", Font = Theme.Black, TextXAlignment = if gear then Enum.TextXAlignment.Right else CENTER }),
	})
	button.MouseEnter:Connect(function()
		stroke.Color, stroke.Transparency = Theme.Text, 0
		onHover(id)
	end)
	button.MouseLeave:Connect(function()
		stroke.Color, stroke.Transparency = if chosen[tab] == id then Theme.Gold else color, if chosen[tab] == id then 0 else 0.4
	end)
	button.Activated:Connect(function()
		onPress(id)
	end)
	return button
end

-- A drop-down with a switch per rarity, and for equipment one per stat.
local function drawFilter(content, actions)
	local rarities, signs = choices()
	local count = countOff(rarities, picked) + countOff(signs, stats)
	local open = Theme.button("Filter" .. (if count > 0 then string.format(" (%d off)", count) else "") .. (if filtering then "  ▴" else "  ▾"), if count > 0 or filtering then Theme.Accent else Theme.Row, UDim2.fromOffset(0, 46), UDim2.fromOffset(136, 34), function()
		filtering = not filtering
		actions.redraw()
	end)
	open.Name = "Filter"
	open.Parent = content
	if not filtering then
		return
	end
	-- A press anywhere else folds it up.
	make("TextButton", { Name = "FilterAway", Quiet = true, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 84), Size = UDim2.new(1, 0, 1, -84), ZIndex = 5, Parent = content }).Activated:Connect(function()
		filtering = false
		actions.redraw()
	end)
	local rows = math.max(#rarities, #signs)
	local menu = frame(Theme.Panel, UDim2.fromOffset(0, 84), UDim2.fromOffset(if #signs > 0 then 336 else 172, 74 + rows * 32), {
		Theme.corner(14),
		Theme.stroke(Theme.Accent, 2, 0.2),
		text("RARITY", 11, Theme.Muted, UDim2.fromOffset(14, 8), UDim2.fromOffset(120, 16), { Font = Theme.Black }),
		if #signs > 0 then text("STAT", 11, Theme.Muted, UDim2.fromOffset(176, 8), UDim2.fromOffset(120, 16), { Font = Theme.Black }) else nil,
	}, { Name = "FilterMenu", Active = true, ZIndex = 6, Parent = content })
	local function switch(name, label, set, color, x, index, sign)
		local on = set[name]
		local shade = if on then color:Lerp(Theme.Night, 0.55) else Theme.Night
		local button = make("TextButton", {
			Name = "Filter" .. name, Text = "", BackgroundColor3 = shade,
			Position = UDim2.fromOffset(x, 28 + (index - 1) * 32), Size = UDim2.fromOffset(152, 28), Parent = menu,
		}, {
			Theme.corner(8),
			Theme.stroke(if on then color else Theme.Line, 1.5, if on then 0.2 else 0.5),
			if sign then Theme.statSign(name, UDim2.fromOffset(8, 5), 18, shade, if on then nil else Theme.Muted) else nil,
			text(label, 12, if on then Theme.Text else Theme.Muted, UDim2.fromOffset(if sign then 34 else 10, 0), UDim2.new(1, -66, 1, 0), { Name = "Label", Font = Theme.Bold }),
			-- A little switch.
			frame(if on then Theme.Good else Theme.Off, UDim2.new(1, -36, 0.5, -8), UDim2.fromOffset(28, 16), {
				Theme.round(),
				frame(Theme.Text, UDim2.fromOffset(if on then 14 else 2, 2), UDim2.fromOffset(12, 12), { Theme.round() }),
			}),
		})
		button.Activated:Connect(function()
			set[name] = not on
			armed = false
			actions.redraw(true)
		end)
	end
	for index, rarity in rarities do
		switch(rarity, rarity, picked, Theme.rarityColor(rarity), 10, index)
	end
	for index, stat in signs do
		local name = GameConfig.GearStats[stat]
		switch(stat, name:sub(1, 1):upper() .. name:sub(2), stats, Color3.fromRGB(168, 160, 220), 172, index, true)
	end
	-- One press for a whole column.
	for index, column in { { rarities, picked }, { signs, stats } } do
		local names, set = column[1], column[2]
		if #names > 0 then
			local on = countOff(names, set) > 0
			local button = Theme.button(if on then "All on" else "All off", Theme.Row, UDim2.new(0, 10 + (index - 1) * 162, 1, -38), UDim2.fromOffset(152, 28), function()
				for _, name in names do
					set[name] = on
				end
				armed = false
				actions.redraw(true)
			end)
			button.Name = "Every" .. index
			button.Label.TextSize = 12
			button.Parent = menu
		end
	end
end

-- The two buttons that work on everything the filter lets through.
local function drawAll(content, spares, state, actions)
	local dust, sets = 0, 0
	for id, count in Formulas.recyclable(tab, state) do
		local rarity = Formulas.getItem(id).Rarity
		dust += if passes(id) and GameConfig.Dust.RecycleAll[rarity] then count * GameConfig.Dust.Recycle[rarity] else 0
	end
	for id, count in spares do
		sets += if passes(id) and GameConfig.Combine.Chance[Formulas.getItem(id).Rarity] then count // GameConfig.Combine.Copies else 0
	end
	local chosenOnes = { banner = tab, rarities = picked, stats = stats }
	local all = Theme.button(if sets > 0 then "Combine all" else "Nothing to combine", if sets > 0 then Theme.Accent else Theme.Off, UDim2.fromOffset(452, 46), UDim2.fromOffset(130, 34), function()
		actions.request("combineAll", chosenOnes, function(result)
			local summary = string.format("%s combined, %s went up a rarity", Formulas.short(result.tries), Formulas.short(result.wins))
			if result.wins == 0 then
				actions.toast(summary .. ".")
			else
				Reveal.play(result.best, nil, summary .. (if result.wins > #result.best then ". The best " .. #result.best .. ":" else ""))
			end
		end)
	end)
	all.Name = "CombineAll"
	all.Label.TextSize = if sets > 0 then 14 else 11
	all.Parent = content
	local recycle = Theme.button(if armed then "Sure? +" .. Formulas.short(dust) else "Recycle all", if dust == 0 then Theme.Off elseif armed then Theme.Danger else Theme.Row, UDim2.fromOffset(590, 46), UDim2.fromOffset(130, 34), function()
		if armed or dust == 0 then
			armed = false
			actions.request("recycleAll", chosenOnes, function(gained)
				actions.toast("Recycled for " .. Formulas.short(gained) .. " dust.")
			end)
		else
			armed = true
			actions.redraw()
		end
	end)
	recycle.Name = "RecycleAll"
	recycle.Parent = content
end

function Forge.draw(content, state, actions)
	for index, entry in TABS do
		Theme.button(entry[2], if tab == entry[1] then Theme.Accent else Theme.Off, UDim2.fromOffset((index - 1) * 158, 0), UDim2.fromOffset(150, 36), function()
			tab = entry[1]
			armed, filtering = false, false
			actions.redraw(true)
		end).Parent = content
	end
	frame(Theme.Night, UDim2.fromOffset(530, 0), UDim2.fromOffset(190, 36), {
		Theme.round(),
		text("✨ " .. Formulas.short(state.dust) .. " dust", 16, Theme.Gold, UDim2.new(), UDim2.fromScale(1, 1), { Font = Theme.Black, TextXAlignment = CENTER }),
	}, { Parent = content })

	-- What there is, sorted: the lowest rarity first for spares, the highest first in the shop.
	local spares, ids, any = if tab == "shop" then {} else Formulas.spares(tab, state), {}, false
	if tab == "shop" then
		for _, bannerName in { "companion", "gear" } do
			for _, item in Formulas.bannerItems(bannerName) do
				any = true
				if passes(item.Id) then
					table.insert(ids, item.Id)
				end
			end
		end
	else
		for id in spares do
			any = true
			if passes(id) then
				table.insert(ids, id)
			end
		end
	end
	local up = if tab == "shop" then -1 else 1
	table.sort(ids, function(a, b)
		local first, second = rarityIndex(a), rarityIndex(b)
		return if first == second then a < b else first * up < second * up
	end)
	if not table.find(ids, chosen[tab]) then
		chosen[tab] = ids[1]
	end

	local panel = frame(Theme.Night, UDim2.fromOffset(452, 90), UDim2.fromOffset(PANEL, 316), { Theme.corner(14), Theme.stroke(Theme.Line, 1.5, 0.3) }, { Name = "About", Parent = content })
	local list = make("ScrollingFrame", {
		Name = "Grid",
		Position = UDim2.fromOffset(0, 90),
		Size = UDim2.fromOffset(444, 316),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = content,
	}, {
		make("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3) }),
		make("UIGridLayout", { CellSize = UDim2.fromOffset(CELL.X, CELL.Y), CellPadding = UDim2.fromOffset(4, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	list:SetAttribute("Page", tab)
	local function show(id)
		describe(panel, id, spares, state, actions)
	end
	for order, id in ids do
		local rarity = Formulas.getItem(id).Rarity
		local corner, ready
		if tab == "shop" then
			local price = GameConfig.Dust.Price[rarity]
			local locked = state.best < GameConfig.Tiers[Formulas.tierWith(rarity)].Zone
			corner, ready = if locked then "🔒" else Formulas.short(price), not locked and state.dust >= price
		else
			corner, ready = "x" .. Formulas.short(spares[id]), GameConfig.Combine.Chance[rarity] ~= nil and spares[id] >= GameConfig.Combine.Copies
		end
		cell(list, order, id, corner, ready, show, function(pressed)
			chosen[tab] = pressed
			actions.redraw()
		end)
	end
	-- Off the grid, the panel goes back to the one that was pressed.
	list.MouseLeave:Connect(function()
		if panel.Parent and panel:GetAttribute("Item") ~= chosen[tab] then
			show(chosen[tab])
		end
	end)
	show(chosen[tab])
	if tab ~= "shop" then
		drawAll(content, spares, state, actions)
	end
	drawFilter(content, actions)
	text(string.format("%d %s", #ids, if #ids == 1 then "kind" else "kinds"), 13, Theme.Muted, UDim2.fromOffset(148, 46), UDim2.fromOffset(100, 34), { Name = "Shown", Parent = content })
	if tab ~= "shop" and #ids > 0 then
		text("Green: enough to combine", 12, Theme.Muted, UDim2.fromOffset(236, 46), UDim2.fromOffset(206, 34), { TextXAlignment = Enum.TextXAlignment.Right, Parent = content })
	end
	if #ids == 0 then
		local message = if any then "Nothing here with this filter." elseif tab == "companion"
			then "Nothing spare yet. Copies that raised a star level stay with the companion."
			else "Nothing spare yet. Your team's best gear is always kept out of this list."
		text(message, 14, Theme.Muted, UDim2.fromOffset(20, 200), UDim2.fromOffset(404, 50), { TextXAlignment = CENTER, TextWrapped = true, Parent = content })
	end
	return list
end

return Forge
