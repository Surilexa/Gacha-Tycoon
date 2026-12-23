-- Turns spare gear and extra companion copies into dust or a shot at a higher rarity,
-- and sells any item outright for dust.
local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Formulas = require(Shared.Formulas)
local Reveal = require(script.Parent.Reveal)
local Theme = require(script.Parent.Theme)
local make, text, frame = Theme.make, Theme.text, Theme.frame

local Forge = {}
local tab = "gear"
local armed -- rarity waiting for a second press before everything of it is recycled

function Forge.reset()
	armed = nil
end

local function rarityIndex(id)
	return table.find(GameConfig.RarityOrder, Formulas.getItem(id).Rarity)
end

local function itemRow(list, order, id, detail, children)
	local item = Formulas.getItem(id)
	return make("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, -12, 0, 60),
		BackgroundColor3 = Theme.Row,
		BorderSizePixel = 0,
		Parent = list,
	}, {
		Theme.corner(12),
		Theme.picture(id, UDim2.fromOffset(8, 8), 44),
		text(item.Name, 15, Theme.rarityColor(item.Rarity), UDim2.fromOffset(64, 9), UDim2.fromOffset(200, 20), { Font = Theme.Bold }),
		text(detail, 12, Theme.Muted, UDim2.fromOffset(64, 32), UDim2.fromOffset(200, 18)),
		table.unpack(children),
	})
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

local function drawSpares(content, list, state, actions)
	local spares = Formulas.spares(tab, state)
	local ids = {}
	for id in spares do
		table.insert(ids, id)
	end
	table.sort(ids, function(a, b)
		local first, second = rarityIndex(a), rarityIndex(b)
		return if first == second then a < b else first < second
	end)

	-- Clear out a whole low rarity at once, with a second press to confirm.
	for index, rarity in { "Common", "Uncommon", "Rare" } do
		local dust = 0
		for id, count in spares do
			if Formulas.getItem(id).Rarity == rarity then
				dust += count * GameConfig.Dust.Recycle[rarity]
			end
		end
		local label = if armed == rarity then "Confirm: +" .. dust .. " dust" else "Recycle all " .. rarity
		local color = if dust == 0 then Theme.Off elseif armed == rarity then Theme.Danger else Theme.Row
		Theme.button(label, color, UDim2.fromOffset((index - 1) * 243, 46), UDim2.fromOffset(234, 34), function()
			if armed == rarity or dust == 0 then
				armed = nil
				actions.request("recycleRarity", { banner = tab, rarity = rarity }, function(gained)
					actions.toast("Recycled for " .. gained .. " dust.")
				end)
			else
				armed = rarity
				actions.redraw()
			end
		end).Parent = content
	end

	local copies = GameConfig.Combine.Copies
	for order, id in ids do
		local rarity = Formulas.getItem(id).Rarity
		local count, chance = spares[id], GameConfig.Combine.Chance[rarity]
		local children = {
			Theme.button("Recycle 1  +" .. GameConfig.Dust.Recycle[rarity], Theme.Off, UDim2.new(1, -426, 0.5, -18), UDim2.fromOffset(122, 36), function()
				actions.request("recycle", { id = id, count = 1 })
			end),
		}
		if chance then
			-- Every outcome and its odds are on the row, before anything is spent.
			local prizes = Formulas.combineResults(tab, id)
			local nextRarity = Formulas.nextRarity(rarity)
			local outcome = Theme.percent(chance) .. " " .. nextRarity
			local each = if #prizes > 1 then string.format("%s each of %d", Theme.odds(chance * 100 / #prizes), #prizes) else Formulas.getItem(prizes[1]).Name
			table.insert(children, text(outcome, 13, Theme.rarityColor(nextRarity), UDim2.new(1, -294, 0, 6), UDim2.fromOffset(152, 16), { Font = Theme.Bold }))
			table.insert(children, text(each, 11, Theme.Muted, UDim2.new(1, -294, 0, 23), UDim2.fromOffset(152, 14)))
			table.insert(children, text(Theme.percent(1 - chance) .. " one copy back", 11, Theme.Muted, UDim2.new(1, -294, 0, 38), UDim2.fromOffset(152, 14)))
			table.insert(children, Theme.button("Combine " .. copies, if count >= copies then Theme.Accent else Theme.Off, UDim2.new(1, -134, 0.5, -18), UDim2.fromOffset(122, 36), function()
				combine(actions, id)
			end))
		end
		local detail = count .. (if count == 1 then " spare" else " spares")
		local missing = tab == "companion" and Formulas.copiesToNextStar(state.companions[id].dupes)
		if missing then
			detail ..= string.format(", next ★ in %d", missing)
		end
		itemRow(list, order, id, detail, children)
	end
	if #ids == 0 then
		local message = if tab == "companion"
			then "Nothing spare yet. Copies that raised a star level stay with the companion."
			else "Nothing spare yet. Your team's best gear is always kept out of this list."
		text(message, 14, Theme.Muted, UDim2.fromOffset(0, 200), UDim2.fromOffset(720, 30), { TextXAlignment = Enum.TextXAlignment.Center, Parent = content })
	end
end

local function drawShop(content, list, state, actions)
	text("No luck involved: dust buys exactly the item you pick.", 13, Theme.Muted, UDim2.fromOffset(6, 46), UDim2.fromOffset(700, 34)).Parent = content
	local order = 0
	for _, bannerName in { "companion", "gear" } do
		for index, item in Formulas.bannerItems(bannerName) do
			order += 1
			local price = GameConfig.Dust.Price[item.Rarity]
			local detail = if bannerName == "gear" then Formulas.gearText(item.Id) else "Companion"
			itemRow(list, order - rarityIndex(item.Id) * 100, item.Id, detail, {
				Theme.button(price .. " dust", if state.dust >= price then Theme.Good else Theme.Off, UDim2.new(1, -154, 0.5, -18), UDim2.fromOffset(142, 36), function()
					actions.request("buyWithDust", { id = item.Id }, function(prize)
						Reveal.play({ prize })
					end)
				end),
			})
		end
	end
end

function Forge.draw(content, state, actions)
	for index, entry in { { "gear", "Spare gear" }, { "companion", "Extra copies" }, { "shop", "Dust shop" } } do
		Theme.button(entry[2], if tab == entry[1] then Theme.Accent else Theme.Off, UDim2.fromOffset((index - 1) * 158, 0), UDim2.fromOffset(150, 36), function()
			tab = entry[1]
			armed = nil
			actions.redraw(true)
		end).Parent = content
	end
	frame(Theme.Night, UDim2.fromOffset(530, 0), UDim2.fromOffset(190, 36), {
		Theme.round(),
		text("✨ " .. Formulas.short(state.dust) .. " dust", 16, Theme.Gold, UDim2.new(), UDim2.fromScale(1, 1), { Font = Theme.Black, TextXAlignment = Enum.TextXAlignment.Center }),
	}, { Parent = content })
	local list = Theme.list(content, UDim2.fromOffset(0, 90), UDim2.fromOffset(720, 320))
	if tab == "shop" then
		drawShop(content, list, state, actions)
	else
		drawSpares(content, list, state, actions)
	end
	return list
end

return Forge
