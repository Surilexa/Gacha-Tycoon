-- The season pass, a tab of the shop: the tiers with a free row and a row for those who bought the pass, the points towards the next tier
-- and today's missions. Everything that can be won is shown, and pressing a piece puts it on the character beside it.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Formulas = require(Shared.Formulas)
local Effects = require(script.Parent.Effects)
local Sounds = require(script.Parent.Sounds)
local Theme = require(script.Parent.Theme)
local make, text, frame = Theme.make, Theme.text, Theme.frame

local CENTER, RIGHT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local LEFT, WIDTH = 208, 512 -- the character stands to the left of all this
local STEP = 86 -- from one tier to the next
local DONE = Color3.fromRGB(150, 240, 180)

local SeasonScreen = {}

local function nameOf(reward)
	if reward.Kind == "Outfit" then
		local piece = Formulas.getAccessory(reward.Id)
		return if piece then piece.Name else "Outfit piece"
	end
	return if reward.Kind == "Dust" then Formulas.short(reward.Amount) .. " dust" else reward.Amount .. (if reward.Amount == 1 then " golden ticket" else " golden tickets")
end

-- One reward. state is "done", "ready", "later" or, for the pass row of somebody who has not bought it, "locked".
local function cell(reward, position, tall, condition, on, onPress)
	local piece = reward.Kind == "Outfit" and Formulas.getAccessory(reward.Id)
	local color = if piece then Theme.rarityColor(piece.Rarity) elseif reward.Kind == "Dust" then Color3.fromRGB(150, 220, 255) else Theme.Gold
	local body = make("TextButton", {
		Name = "Reward", Text = "", AutoButtonColor = false, BackgroundColor3 = color:Lerp(Theme.Night, if condition == "done" then 0.88 elseif condition == "ready" then 0.55 else 0.76),
		Position = position, Size = UDim2.fromOffset(STEP - 6, tall),
	}, {
		Theme.corner(10),
		Theme.stroke(if on or condition == "ready" then Theme.Gold else color, if on or condition == "ready" then 2.5 else 1.2, if condition == "done" then 0.6 else 0.25),
		if piece then Theme.outfitPicture(piece.Id, UDim2.fromOffset((STEP - 6 - tall + 34) / 2, 5), UDim2.fromOffset(tall - 34, tall - 34))
			else text(if reward.Kind == "Dust" then "✨" elseif reward.Kind == "Outfit" then "🎁" else "🎟", 30, Theme.Text, UDim2.fromOffset(0, 4), UDim2.new(1, 0, 0, tall - 34), { TextXAlignment = CENTER }),
		text(nameOf(reward), 10, if condition == "done" then Theme.Muted else color:Lerp(Theme.Text, 0.5), UDim2.new(0, 3, 1, -28), UDim2.new(1, -6, 0, 26), { Font = Theme.Bold, TextWrapped = true, TextXAlignment = CENTER }),
	})
	if condition == "done" or condition == "locked" then
		text(if condition == "done" then "✓" else "🔒", if condition == "done" then 18 else 13, if condition == "done" then DONE else Theme.Text, UDim2.new(1, -22, 0, 2), UDim2.fromOffset(20, 20), {
			Name = if condition == "done" then "Done" else "Locked", Font = Theme.Black, TextXAlignment = CENTER, TextStrokeTransparency = 0.4, ZIndex = 4, Parent = body,
		})
	end
	body.Activated:Connect(onPress)
	return body
end

-- What the button says that sells the pass, and what it does.
local function sale(season, left, actions, priceOf)
	local ready = season.ProductId ~= 0 and left > 0
	local price = ready and priceOf(season, actions) or season.Price
	return if left == 0 then "Season over" elseif ready then "Get the pass   R$ " .. price else string.format("Get the pass   R$ %d  (soon)", price), if ready then Theme.Good else Theme.Off, function()
		if ready then
			MarketplaceService:PromptProductPurchase(Players.LocalPlayer, season.ProductId)
		else
			actions.toast(if left == 0 then "This season is over." else "The season pass is not for sale yet.")
		end
	end
end

-- wearing is { [slot] = the piece that is tried on }, tryOn puts one on or takes it off, and priceOf asks Roblox for a price.
function SeasonScreen.draw(content, state, actions, wearing, tryOn, priceOf)
	local season, left = Formulas.season()
	local mine = state.season
	local tier, points = Formulas.seasonTier(season, mine.points)
	local most, waiting = #season.Rewards, Formulas.seasonWaiting(season, mine)
	local days = math.ceil(left / 86400)
	local side = make("Frame", { Name = "Season", BackgroundTransparency = 1, Position = UDim2.fromOffset(LEFT, 42), Size = UDim2.fromOffset(WIDTH, 366), Parent = content })
	text("Season " .. season.Id .. ": " .. season.Name, 17, Theme.Gold, UDim2.new(), UDim2.fromOffset(330, 20), { Name = "Title", Font = Theme.Black, Parent = side })
	text(if left == 0 then "This season is over" elseif days == 1 then "Ends within a day" else "Ends in " .. days .. " days", 12, Theme.Muted, UDim2.fromOffset(330, 2), UDim2.fromOffset(WIDTH - 332, 16), { Name = "Ends", TextXAlignment = RIGHT, Parent = side })
	text(if tier == most then "Every tier reached" else string.format("Tier %d", tier), 13, Theme.Text, UDim2.fromOffset(0, 24), UDim2.fromOffset(120, 16), { Name = "Tier", Font = Theme.Black, Parent = side })
	frame(Theme.Night, UDim2.fromOffset(64, 27), UDim2.fromOffset(300, 10), {
		Theme.round(),
		frame(Theme.Gold, UDim2.new(), UDim2.fromScale(if tier == most then 1 else points / season.TierPoints, 1), { Theme.round() }),
	}, { Name = "Bar", Visible = tier < most, Parent = side })
	text(if tier == most then "" else string.format("%d / %d to tier %d", points, season.TierPoints, tier + 1), 12, Theme.Muted, UDim2.fromOffset(370, 24), UDim2.fromOffset(WIDTH - 372, 16), { Name = "Points", TextXAlignment = RIGHT, Parent = side })

	local wide = (WIDTH - 12) / 3
	for index, mission in Formulas.missions(mine.day) do
		local done = mine.done[mission.Id] == true
		local progress = if done then mission.Need else Formulas.missionProgress(state, mission)
		frame(Theme.Row, UDim2.fromOffset((index - 1) * (wide + 6), 46), UDim2.fromOffset(wide, 40), {
			Theme.corner(9),
			Theme.stroke(if done then Theme.Good else Theme.Line, 1.2, 0.2),
			text(mission.Text, 11, if done then DONE else Theme.Text, UDim2.fromOffset(8, 4), UDim2.new(1, -16, 0, 14), { Font = Theme.Bold }),
			text(if done then "✓ Done" else string.format("%d / %d", progress, mission.Need), 10, Theme.Muted, UDim2.fromOffset(8, 19), UDim2.fromOffset(80, 12), { Name = "Progress" }),
			text("+" .. GameConfig.SeasonPoints.Mission, 11, Theme.Gold, UDim2.new(1, -58, 0, 18), UDim2.fromOffset(50, 14), { Font = Theme.Black, TextXAlignment = RIGHT }),
			frame(Theme.Night, UDim2.new(0, 8, 1, -7), UDim2.new(1, -16, 0, 3), {
				Theme.round(),
				frame(if done then Theme.Good else Theme.Gold, UDim2.new(), UDim2.fromScale(progress / mission.Need, 1), { Theme.round() }),
			}),
		}, { Name = "Mission" .. index, Parent = side })
	end

	local function claim()
		actions.request("claimSeason", nil, function(given)
			local pieces, dust, tickets = {}, 0, 0
			for _, entry in given do
				if entry.dust then
					dust += entry.dust
				elseif entry.reward.Kind == "Outfit" then
					table.insert(pieces, nameOf(entry.reward))
				elseif entry.reward.Kind == "Dust" then
					dust += entry.reward.Amount
				else
					tickets += entry.reward.Amount
				end
			end
			if dust > 0 then
				table.insert(pieces, "+" .. Formulas.short(dust) .. " dust")
			end
			if tickets > 0 then
				table.insert(pieces, "+" .. tickets .. (if tickets == 1 then " golden ticket" else " golden tickets"))
			end
			Effects.atPlayer("LevelUp")
			Sounds.play("Learn")
			actions.toast("🎁 " .. table.concat(pieces, ", ", 1, math.min(#pieces, 4)) .. (if #pieces > 4 then " and more" else "") .. "!")
			actions.redraw()
		end)
	end

	text("FREE", 10, Theme.Text, UDim2.fromOffset(0, 112), UDim2.fromOffset(34, 84), { Font = Theme.Black, TextXAlignment = CENTER, Parent = side })
	text("PASS", 10, Theme.Gold, UDim2.fromOffset(0, 202), UDim2.fromOffset(34, 98), { Font = Theme.Black, TextXAlignment = CENTER, Parent = side })
	local list = make("ScrollingFrame", {
		Name = "Tiers", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(36, 92), Size = UDim2.fromOffset(WIDTH - 36, 220), ScrollBarThickness = 6,
		ScrollingDirection = Enum.ScrollingDirection.X, CanvasSize = UDim2.fromOffset(most * STEP + 4, 0), Parent = side,
		-- It opens at the first reward that waits, or at the tier that comes next.
		CanvasPosition = Vector2.new(math.max(0, ((if waiting[1] then waiting[1].tier else tier + 1) - 2) * STEP), 0),
	})
	for index, rewards in season.Rewards do
		local x = 3 + (index - 1) * STEP
		local column = make("Frame", { Name = "Tier" .. index, BackgroundTransparency = 1, Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(STEP - 6, 212), Parent = list }, {
			frame(if index <= tier then Theme.Gold else Theme.Row, UDim2.fromOffset(0, 1), UDim2.new(1, 0, 0, 16), {
				Theme.corner(6),
				text(tostring(index), 11, if index <= tier then Theme.Night else Theme.Muted, UDim2.new(), UDim2.fromScale(1, 1), { Font = Theme.Black, TextXAlignment = CENTER }),
			}, { Name = "Number" }),
		})
		for _, row in { { "Free", 21, 84, mine.free }, { "Pass", 110, 98, mine.pass } } do
			local reward = rewards[row[1]]
			local condition = if index <= row[4] then "done" elseif row[1] == "Pass" and not mine.bought then "locked" elseif index <= tier then "ready" else "later"
			local piece = reward.Kind == "Outfit" and Formulas.getAccessory(reward.Id)
			local button = cell(reward, UDim2.fromOffset(0, row[2]), row[3], condition, piece and wearing[piece.Slot] == piece.Id, function()
				if condition == "ready" then
					claim()
				elseif piece then
					tryOn(piece)
				else
					actions.toast(nameOf(reward) .. (if condition == "done" then ": collected already." elseif row[1] == "Pass" then " with the season pass at tier " .. index .. "." else " at tier " .. index .. "."))
				end
			end)
			button.Name, button.Parent = row[1], column
		end
	end
	list:SetAttribute("Page", "Season")

	local collect = Theme.button(if #waiting > 0 then string.format("Collect %d %s", #waiting, if #waiting == 1 then "reward" else "rewards") else "Nothing to collect yet", if #waiting > 0 then Theme.Good else Theme.Off, UDim2.fromOffset(0, 322), UDim2.fromOffset(if mine.bought then WIDTH - 2 else 210, 40), function()
		if #waiting > 0 then
			claim()
		else
			actions.toast("Fight and finish missions to reach the next tier.")
		end
	end)
	collect.Name, collect.Parent = "Collect", side
	if not mine.bought then
		local label, color, onClick = sale(season, left, actions, priceOf)
		local buy = Theme.button(label, color, UDim2.fromOffset(218, 322), UDim2.fromOffset(WIDTH - 220, 40), onClick)
		buy.Name, buy.Parent = "BuyPass", side
	end
	if state.dev then
		for index, tool in { { "DEV: +1 tier", "devSeason" }, { if mine.bought then "DEV: pass off" else "DEV: pass on", "devSeasonPass" } } do
			local button = Theme.button(tool[1], Theme.Danger, UDim2.fromOffset(WIDTH - 178 + (index - 1) * 90, 312), UDim2.fromOffset(86, 12), function()
				actions.request(tool[2])
			end)
			button.Name, button.Label.TextSize, button.Parent = tool[2], 9, side
		end
	end
	return list
end

return SeasonScreen
