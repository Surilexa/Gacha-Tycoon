-- Login rewards: fourteen days side by side, one to claim each day. Missing a day costs nothing. Day 14 lets the player pick a hero.
local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Formulas = require(Shared.Formulas)
local Effects = require(script.Parent.Effects)
local Reveal = require(script.Parent.Reveal)
local Sounds = require(script.Parent.Sounds)
local Theme = require(script.Parent.Theme)
local make, text, frame = Theme.make, Theme.text, Theme.frame

local CENTER = Enum.TextXAlignment.Center
local WIDTH, HEIGHT = 99, 138
local DONE = Color3.fromRGB(150, 240, 180)
local COLORS = { Tickets = Color3.fromRGB(255, 205, 80), Dust = Color3.fromRGB(150, 220, 255), Essence = Color3.fromRGB(150, 240, 180) }

local RewardsScreen = {}
local choosing, armed = false, nil -- whether the heroes of the last day are open, and the one that waits for a second press

function RewardsScreen.reset()
	choosing, armed = false, nil
end

local function colorOf(reward)
	if reward.Kind == "Gear" then
		return Theme.rarityColor(Formulas.getGear(reward.Id).Rarity)
	elseif reward.Kind == "Artifact" then
		return Theme.rarityColor(Formulas.getArtifact(reward.Id).Rarity)
	end
	return COLORS[reward.Kind] or Theme.rarityColor(reward.Rarity or "Ultimate")
end

-- The reward in a word or two.
local function nameOf(reward)
	if reward.Kind == "Tickets" then
		return reward.Amount .. " golden tickets"
	elseif reward.Kind == "Gear" then
		return Formulas.getGear(reward.Id).Name
	elseif reward.Kind == "Artifact" then
		return Formulas.getArtifact(reward.Id).Name
	elseif reward.Kind == "Hero" then
		return "Random " .. reward.Rarity .. " hero"
	elseif reward.Kind == "Choice" then
		return "Pick an Ultimate hero"
	end
	return Formulas.short(reward.Amount) .. " " .. reward.Kind:lower()
end

-- Its picture in a square of that many pixels.
local function pictureOf(reward, position, pixels)
	if reward.Kind == "Gear" then
		return Theme.picture(reward.Id, position, pixels)
	elseif reward.Kind == "Artifact" then
		return Theme.artifactPicture(reward.Id, position, UDim2.fromOffset(pixels, pixels))
	end
	local icon = if reward.Kind == "Tickets" then "🎟" elseif reward.Kind == "Dust" then "✨" elseif reward.Kind == "Essence" then "🧬" elseif reward.Kind == "Hero" then "🌟" else "👑"
	return text(icon, pixels * 0.72, Theme.Text, position, UDim2.fromOffset(pixels, pixels), { TextXAlignment = CENTER })
end

local function claim(actions, reward, id)
	actions.request("claimLogin", id, function(answer)
		choosing, armed = false, nil
		if answer.result then
			Reveal.play({ answer.result }, nil, if answer.kind == "Gear" then "Day " .. answer.day .. " login reward" else nil)
			return
		end
		Effects.atPlayer("LevelUp")
		Sounds.play("Learn")
		actions.toast(if answer.dust then string.format("You already have %s: +%s dust.", nameOf(reward), Formulas.short(answer.dust)) else "🎁 " .. nameOf(reward) .. "!")
		actions.redraw()
	end)
end

-- The heroes of the last day. They can be looked at from the first day on.
local function drawChoice(content, reward, ready, actions)
	text("Pick one of these Ultimate heroes, yours for good", 18, Theme.Gold, UDim2.fromOffset(4, 0), UDim2.fromOffset(560, 34), { Font = Theme.Black, Parent = content })
	Theme.button("Back", Theme.Off, UDim2.fromOffset(620, 0), UDim2.fromOffset(100, 34), function()
		RewardsScreen.reset()
		actions.redraw(true)
	end).Parent = content
	for index, id in reward.Heroes do
		local companion = Formulas.getCompanion(id)
		local ultimate
		for _, ability in Formulas.abilities(id) do
			ultimate = if ability.Kind == "Ultimate" then ability else ultimate
		end
		local card = frame(Color3.new(1, 1, 1), UDim2.fromOffset((index - 1) * 182, 44), UDim2.fromOffset(174, 362), {
			Theme.corner(14),
			Theme.rarityStroke(companion.Rarity, 2.5),
			Theme.portrait(id, UDim2.fromOffset(27, 14), UDim2.fromOffset(120, 120), companion.Rarity),
			text(companion.Name, 16, Theme.Text, UDim2.fromOffset(4, 140), UDim2.new(1, -8, 0, 22), { Font = Theme.Black, TextXAlignment = CENTER, TextStrokeTransparency = 0.4 }),
			text(Theme.className(companion), 12, Theme.Text, UDim2.fromOffset(4, 162), UDim2.new(1, -8, 0, 16), { TextXAlignment = CENTER }),
			frame(Theme.Night, UDim2.fromOffset(8, 184), UDim2.new(1, -16, 0, 124), {
				Theme.corner(10),
				text(ultimate.Name, 12, Theme.Gold, UDim2.fromOffset(8, 5), UDim2.new(1, -16, 0, 30), { Font = Theme.Bold, TextWrapped = true, TextXAlignment = CENTER }),
				text(Formulas.abilityText(ultimate), 11, Theme.Text, UDim2.fromOffset(8, 37), UDim2.new(1, -16, 0, 84), { TextWrapped = true, TextXAlignment = CENTER, TextYAlignment = Enum.TextYAlignment.Top }),
			}, { BackgroundTransparency = 0.2 }),
		}, { Name = "Choice_" .. id, Parent = content })
		Theme.rarityBackdrop(card, companion.Rarity, 14)
		local button = Theme.button(if not ready then "On day " .. #GameConfig.Logins.Days elseif armed == id then "Press to confirm" else "Choose", if not ready then Theme.Off elseif armed == id then Theme.Danger else Theme.Good, UDim2.fromOffset(8, 316), UDim2.new(1, -16, 0, 38), function()
			if not ready then
				actions.toast("Claim the other days first. A missed day costs nothing.")
			elseif armed == id then
				claim(actions, reward, id)
			else
				armed = id
				actions.redraw()
			end
		end)
		button.Name = "Choose"
		button.Parent = card
	end
end

function RewardsScreen.draw(content, state, actions, live)
	local days = #GameConfig.Logins.Days
	local today, left = Formulas.today()
	local day, reward, ready = Formulas.nextLogin(state.login, today)
	if choosing then
		drawChoice(content, Formulas.loginReward(state.login, days), ready and day == days, actions)
		return
	end
	text("A gift for every day you play", 18, Theme.Gold, UDim2.fromOffset(4, 0), UDim2.fromOffset(400, 24), { Font = Theme.Black, Parent = content })
	text("Missed a day? You carry on where you left off.", 13, Theme.Muted, UDim2.fromOffset(4, 24), UDim2.fromOffset(400, 18), { Parent = content })
	text("🎟 " .. state.golden .. " golden tickets", 16, Theme.Gold, UDim2.fromOffset(470, 0), UDim2.fromOffset(246, 24), { Name = "Golden", Font = Theme.Black, TextXAlignment = Enum.TextXAlignment.Right, Parent = content })
	text("Roll for any hero, Ultimate heroes too", 12, Theme.Muted, UDim2.fromOffset(450, 24), UDim2.fromOffset(266, 18), { TextXAlignment = Enum.TextXAlignment.Right, Parent = content })
	for index = 1, days do
		local gift = Formulas.loginReward(state.login, index)
		local color, done, now = colorOf(gift), index < day, index == day
		local cell = make("TextButton", {
			Name = "Day" .. index,
			Text = "",
			AutoButtonColor = false,
			BackgroundColor3 = color:Lerp(Theme.Night, if done then 0.88 elseif now then 0.55 else 0.74),
			Position = UDim2.fromOffset(2 + (index - 1) % 7 * (WIDTH + 4), 52 + (index - 1) // 7 * (HEIGHT + 8)),
			Size = UDim2.fromOffset(WIDTH, HEIGHT),
			Parent = content,
		}, {
			Theme.corner(12),
			if now and ready then Theme.stroke(Theme.Gold, 3) elseif gift.Kind == "Choice" then Theme.rarityStroke("Ultimate", 2) else Theme.stroke(color, 1.5, if done then 0.7 else 0.3),
			text("Day " .. index, 12, if now then Theme.Gold else Theme.Muted, UDim2.fromOffset(0, 6), UDim2.new(1, 0, 0, 16), { Font = Theme.Black, TextXAlignment = CENTER }),
			pictureOf(gift, UDim2.fromOffset((WIDTH - 62) / 2, 26), 62),
			text(nameOf(gift), 11, if done then Theme.Muted else Theme.Text, UDim2.fromOffset(4, 94), UDim2.new(1, -8, 0, 38), { Font = Theme.Bold, TextWrapped = true, TextXAlignment = CENTER, TextYAlignment = Enum.TextYAlignment.Top }),
		})
		if done then
			frame(Theme.Night, UDim2.new(), UDim2.fromScale(1, 1), {
				Theme.corner(12),
				text("✓", 46, DONE, UDim2.fromOffset(0, 26), UDim2.new(1, 0, 0, 62), { Font = Theme.Black, TextXAlignment = CENTER }),
			}, { Name = "Done", BackgroundTransparency = 0.45, ZIndex = 3, Parent = cell })
		end
		cell.Activated:Connect(function()
			if gift.Kind == "Choice" then
				choosing = true
				actions.redraw(true)
			elseif now and ready then
				claim(actions, gift)
			else
				actions.toast(if done then "Claimed already." else nameOf(gift) .. " on day " .. index .. ".")
			end
		end)
	end
	local button = Theme.button("", if ready then Theme.Good else Theme.Off, UDim2.fromOffset(2, 350), UDim2.fromOffset(716, 56), function()
		if not ready then
			actions.toast("Come back tomorrow for the next one.")
		elseif reward.Kind == "Choice" then
			choosing = true
			actions.redraw(true)
		else
			claim(actions, reward)
		end
	end)
	button.Name = "Claim"
	button.Label.TextSize = 20
	button.Label.Text = if not ready then string.format("Next gift in %dh %dm", left // 3600, left % 3600 // 60) elseif reward.Kind == "Choice" then "Day " .. day .. ": pick your Ultimate hero" else "Claim day " .. day .. ": " .. nameOf(reward)
	button.Parent = content
	-- The day can change while the page is open.
	live(function()
		local now = Formulas.today()
		if not ready and now > today then
			task.defer(actions.redrawIf, "Rewards")
		end
	end)
end

return RewardsScreen
