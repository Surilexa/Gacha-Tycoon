-- Shows the guide (src/shared/Guide.luau): a card with the current step or the next goal, a golden frame around what to press
-- for it, and the tips of a menu over that menu.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Guide = require(Shared.Guide)
local Formulas = require(Shared.Formulas)
local GachaScreen = require(script.Parent.GachaScreen)
local Hud = require(script.Parent.Hud)
local Theme = require(script.Parent.Theme)
local make, text, frame = Theme.make, Theme.text, Theme.frame

local CENTER, RIGHT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local WIDTH, HEIGHT = 272, 92
local UNDER = 58 -- room between the card and the team, for the DEV button

local Coach = {}
local state
local card, title, detail, kicker, reward, fill, count, away, folded, pill
local cover -- the tips, over the whole window
local content, current -- the inside of the window, and a function that returns which menu is open
local menu -- the menu that belongs to what the card says
local pointer, pointed -- the golden frame and what it is around
local touch = false

-- What to press inside the menu of a step: the name or the words of a button. The first one that is there counts.
local PRESS = {
	summon = function()
		return if GachaScreen.banner == "companion" then { "FREE TEN PULL" } else { "Tab_companion" }
	end,
	gear = function()
		return if GachaScreen.banner == "gear" then { "ROLL ONCE" } else { "Tab_gear" }
	end,
	level = function()
		return { "LevelUp" }
	end,
	zone = function()
		return { "NextZone" }
	end,
	slot = function()
		return { "BuySlot" }
	end,
	team = function()
		return if #state.equipped < state.slots then { "Add" } else { "Remove" }
	end,
	ability = function()
		return { "LevelUp" }
	end,
	five = function()
		return { "NextZone" }
	end,
}

local function find(names)
	for _, name in names do
		-- In a list the uppermost one: the rows are not always made in the order they are shown.
		local best
		for _, item in content:GetDescendants() do
			if item:IsA("TextButton") and (item.Name == name or (item:FindFirstChild("Label") and item.Label.Text == name)) and (not best or item.Parent.LayoutOrder < best.Parent.LayoutOrder) then
				best = item
			end
		end
		if best then
			return best
		end
	end
	return nil
end

-- What the player should press now, or nil when there is nothing to press or it cannot be paid for yet.
local function target()
	local step = state and Guide.step(state)
	if not state or cover.Visible or folded then
		return nil
	end
	if (step and step.Id == "speed") or Guide.asksSpeed(state) then
		return if current() then nil else Hud.speedButtons()
	end
	if not step then
		return nil
	end
	if step.Id == "wear" then
		return if current() then nil else Hud.autoEquip()
	end
	local press = PRESS[step.Id]
	if not press then
		return nil
	end
	local price = if step.Id == "zone" or step.Id == "five" then Formulas.zone(state.zone + 1).UnlockCost
		elseif step.Id == "slot" then GameConfig.Slots[2].Cost
		elseif step.Id == "level" or step.Id == "ability" then Formulas.trainCost(1)
		elseif step.Id == "gear" then Formulas.rollPrice(1, state, "gear")
		else 0
	if state.cash < price then
		return nil
	end
	local open = current()
	if open == step.Menu then
		return find(press())
	end
	return if open then nil else Hud.button(step.Menu)
end

local function point()
	local goal = target()
	if goal == pointed and (not pointer or pointer.Parent) then
		return
	end
	if pointer then
		pointer:Destroy()
		pointer = nil
	end
	pointed = goal
	if goal then
		local round = goal.Name == "Zones"
		pointer = frame(Theme.Gold, UDim2.fromOffset(-5, -5), UDim2.new(1, 10, 1, 10), {
			if round then Theme.corner(24) else Theme.corner(12),
			Theme.stroke(Theme.Gold, 4),
		}, { Name = "Pointer", BackgroundTransparency = 0.8, ZIndex = 8, Parent = goal })
	end
end

local function showCard()
	local step = state and Guide.step(state)
	local goal = state and not step and Guide.goal(state)
	menu = if step then step.Menu elseif goal then goal.menu else nil
	card.Visible = not folded and (step ~= nil or goal ~= nil)
	pill.Visible = not card.Visible
	if not card.Visible then
		return
	end
	local have, need, money
	if step then
		have, need = step.count(state)
		money = step.Money
		kicker.Text = string.format("FIRST STEPS  %d / %d", state.guide, #Guide.Steps)
		title.Text, detail.Text = step.Title, step.Text
		local gift = Guide.rewardText(step)
		reward.Text = if gift == "" then "" else "+" .. gift
	else
		have, need, money = goal.have, goal.need, goal.money
		kicker.Text = "NEXT GOAL"
		title.Text, detail.Text = goal.title, goal.text
		reward.Text = ""
	end
	away.Label.Text = if step then "Skip" else "Hide"
	have = math.min(have, need)
	fill.Size = UDim2.fromScale(math.clamp(have / need, 0, 1), 1)
	count.Text = if need == 1 then "" elseif money then "$" .. Formulas.short(have) .. " / $" .. Formulas.short(need) else string.format("%d / %d", have, need)
end

function Coach.update(newState)
	state = newState
	showCard()
	point()
end

-- The tips of one menu, over the window that is open.
function Coach.help(name)
	local tips = Guide.Tips[name] or Guide.Tips.Stronger
	Theme.clear(cover)
	local height = 118 + #tips[2] * 46
	local panel = frame(Theme.Panel, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(500, height), {
		Theme.corner(18),
		Theme.stroke(Theme.Gold, 2),
		text(tips[1], 22, Theme.Gold, UDim2.fromOffset(20, 14), UDim2.new(1, -40, 0, 28), { Name = "Title", Font = Theme.Black, TextXAlignment = CENTER }),
	}, { Name = "Tips", AnchorPoint = Vector2.new(0.5, 0.5), Active = true })
	for index, tip in tips[2] do
		local y = 50 + (index - 1) * 46
		frame(Theme.Accent, UDim2.fromOffset(20, y + 8), UDim2.fromOffset(24, 24), { Theme.round(), text(tostring(index), 13, Theme.Text, UDim2.new(), UDim2.fromScale(1, 1), { Font = Theme.Black, TextXAlignment = CENTER }) }, { Parent = panel })
		text(tip, 15, Theme.Text, UDim2.fromOffset(56, y), UDim2.new(1, -76, 0, 40), { TextWrapped = true, Parent = panel })
	end
	local got = Theme.button("Got it", Theme.Good, UDim2.new(0.5, -90, 1, -54), UDim2.fromOffset(180, 40), Coach.close)
	got.Name, got.Parent = "GotIt", panel
	panel.Parent = cover
	cover.Visible = true
	point()
end

function Coach.close()
	cover.Visible = false
	Theme.clear(cover)
end

-- window is what the tips cover, inside where its menu is drawn, and open returns the name of that menu, or nil.
function Coach.start(window, inside, open)
	content, current = inside, open
	cover = make("TextButton", {
		Name = "Help", Quiet = true, Text = "", AutoButtonColor = false, BackgroundColor3 = Theme.Night, BackgroundTransparency = 0.25,
		Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 8, Parent = window,
	}, { Theme.corner(18) })
	cover.Activated:Connect(Coach.close)
	local nextLook = 0
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if now >= nextLook then
			nextLook = now + 0.2
			point()
		end
		if pointer and pointer.Parent then
			local beat = 0.5 + 0.5 * math.sin(now * 6)
			pointer.BackgroundTransparency = 0.72 + 0.2 * beat
			pointer.UIStroke.Transparency = 0.6 * beat
		end
	end)
end

function Coach.build(parent, actions)
	touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	kicker = text("", 10, Theme.Gold, UDim2.fromOffset(14, 8), UDim2.fromOffset(150, 14), { Name = "Kicker", Font = Theme.Black })
	title = text("", 15, Theme.Text, UDim2.fromOffset(14, 22), UDim2.new(1, -28, 0, 20), { Name = "Title", Font = Theme.Black })
	detail = text("", 11, Theme.Muted, UDim2.fromOffset(14, 42), UDim2.new(1, -28, 0, 28), { Name = "Detail", TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
	count = text("", 10, Theme.Text, UDim2.new(1, -114, 1, -20), UDim2.fromOffset(100, 14), { Name = "Count", Font = Theme.Bold, TextXAlignment = RIGHT })
	reward = text("", 10, Theme.Gold, UDim2.new(0, 14, 1, -20), UDim2.fromOffset(150, 14), { Name = "Reward", Font = Theme.Bold })
	fill = frame(Theme.Gold, UDim2.new(), UDim2.fromScale(0, 1), { Theme.round() })
	away = Theme.button("Skip", Theme.Off, UDim2.new(1, -54, 0, 6), UDim2.fromOffset(46, 18), function()
		if state and Guide.step(state) then
			actions.request("skipGuide", nil, function()
				actions.toast("First steps skipped. Every menu has its tips under the ? button.")
			end)
		else
			folded = true
			showCard()
		end
	end)
	away.Name, away.Label.TextSize = "GuideAway", 10
	local tips = Theme.button("Tips", Theme.Accent, UDim2.new(1, -104, 0, 6), UDim2.fromOffset(46, 18), function()
		actions.openMenu("Guide")
	end)
	tips.Name, tips.Label.TextSize = "GuideTips", 10
	card = make("CanvasGroup", {
		Name = "GuideCard", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1),
		Size = UDim2.fromOffset(WIDTH, HEIGHT), Visible = false, Parent = parent,
	}, {
		frame(Theme.Night, UDim2.fromOffset(2, 2), UDim2.new(1, -4, 1, -4), {
			Theme.corner(14),
			Theme.stroke(Theme.Gold, 1.5, 0.3),
			kicker, title, detail, count, reward,
			frame(Theme.Row, UDim2.new(0, 14, 1, -6), UDim2.new(1, -28, 0, 3), { Theme.round(), fill }),
		}, { Name = "Face", BackgroundTransparency = 0.1 }),
	})
	-- A press anywhere on the card opens the menu it is about.
	local whole = make("TextButton", { Name = "GuideOpen", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = card })
	whole.Activated:Connect(function()
		if menu == "Speed" then
			actions.explain("Speed")
		else
			actions.openMenu(menu or "Guide")
		end
	end)
	away.Parent, tips.Parent = card, card
	pill = Theme.button("Goals and tips", Theme.Night, UDim2.new(), UDim2.fromOffset(110, 26), function()
		if folded then
			folded = false
			showCard()
		else
			actions.openMenu("Guide")
		end
	end)
	pill.Name, pill.AnchorPoint, pill.Label.TextSize, pill.Visible = "GuidePill", card.AnchorPoint, 11, false
	pill.Parent = parent
end

-- The card stands in the middle of the left side, above the team. Phones have the team up there, so it goes right of it.
-- height is the screen's and scale the size of the pieces on it. Returns the place right under the card.
function Coach.fit(height, scale)
	local left, bottom = 10, height / 2 - GuiService:GetGuiInset().Y / 2 + HEIGHT / 2 * scale
	if touch then
		left += (Hud.TeamWidth + 12) * scale
	else
		bottom = math.min(bottom, height - 12 - (Hud.TeamHeight + UNDER) * scale)
	end
	card.Position = UDim2.fromOffset(left, bottom)
	pill.Position = card.Position
	return UDim2.fromOffset(left, bottom + 6 * scale)
end

return Coach
