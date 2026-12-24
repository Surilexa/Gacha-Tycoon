-- The roll animation: a pack of cards is torn open, and the player turns the cards over one by one. The server has already
-- granted everything before this starts, so skipping or leaving never loses a prize. Every card has the same back, so
-- nothing hints at a prize the player did not get.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage").Shared
local Formulas = require(Shared.Formulas)
local Sounds = require(script.Parent.Sounds)
local Theme = require(script.Parent.Theme)
local make, text, frame = Theme.make, Theme.text, Theme.frame

local CENTER = Enum.TextXAlignment.Center
local MIDDLE = Vector2.new(0.5, 0.5)
local STAGE = Vector2.new(900, 520)
local BIG = Vector2.new(230, 310) -- the card being turned over
local PACK_AT = UDim2.fromOffset(STAGE.X / 2, 215)

local Reveal = {}
Reveal.onChange = nil -- set by Interface: function(whether the animation is on screen)
local gui, overlay
local spinning = {}
local run = 0 -- goes up with every play or close, so an old animation knows to stop
local taps = 0 -- every press on the screen
local fast = false -- "Flip all" was pressed
local skipped = false -- and then "Skip", which goes straight to all the cards on the table

local function tween(instance, seconds, goals, style)
	TweenService:Create(instance, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad), goals):Play()
end

local function rank(id)
	return Formulas.rank(Formulas.getItem(id).Rarity)
end

-- Little squares thrown outwards from the middle.
local function burst(stage, color, count, reach)
	for index = 1, count do
		local angle = index / count * math.pi * 2 + math.random()
		local distance = reach * (0.5 + math.random() * 0.5)
		local size = math.random(6, 14)
		local piece = frame(color:Lerp(Theme.Text, math.random() * 0.6), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(size, size), { Theme.corner(3) }, {
			AnchorPoint = MIDDLE,
			Rotation = math.random(0, 90),
			ZIndex = 6,
			Parent = stage,
		})
		tween(piece, 0.9 + math.random() * 0.5, {
			Position = UDim2.new(0.5, math.cos(angle) * distance, 0.5, math.sin(angle) * distance),
			Rotation = math.random(180, 540),
			BackgroundTransparency = 1,
		})
	end
end

-- The picture on a card. It is measured in shares of the card, so it narrows with it while the card turns.
local function picture(id)
	local position, size = UDim2.fromScale(0.2, 0.13), UDim2.fromScale(0.6, 0.46)
	if Formulas.getCompanion(id) then
		return Theme.portrait(id, position, size)
	end
	return Theme.gearPicture(id, nil, position, size)
end

-- The front of a card, sized in pixels.
local function face(result, position, size, stage)
	local item = Formulas.getItem(result.id)
	local color = Theme.rarityColor(item.Rarity)
	local width = size.X
	local words = make("Frame", { Name = "Words", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, {
		Theme.rarityText(item.Rarity, text(item.Name, width * 0.105, color, UDim2.new(0, 6, 0.67, 0), UDim2.new(1, -12, 0.12, 0), { Font = Theme.Black, TextXAlignment = CENTER })),
		text(if item.Class then item.Rarity .. "  " .. item.Class else item.Rarity, width * 0.085, Theme.Text, UDim2.new(0, 6, 0.8, 0), UDim2.new(1, -12, 0.1, 0), { TextXAlignment = CENTER }),
	})
	local body = frame(color:Lerp(Theme.Night, 0.62), position, UDim2.fromOffset(size.X, size.Y), {
		Theme.corner(14),
		Theme.shade(0.5),
		Theme.rarityStroke(item.Rarity, if rank(result.id) >= 4 then 4 else 2),
		picture(result.id),
		words,
	}, { Name = "Card", AnchorPoint = MIDDLE, ZIndex = 4, Parent = stage })
	if result.new or result.star then
		local tag = if result.new then "NEW" else "★ " .. result.star .. " UP"
		frame(if result.new then Theme.Danger else Theme.Gold, UDim2.new(1, -56, 0, -8), UDim2.fromOffset(62, 22), {
			Theme.round(),
			text(tag, 12, if result.new then Theme.Text else Theme.Night, UDim2.new(), UDim2.fromScale(1, 1), { Font = Theme.Black, TextXAlignment = CENTER }),
		}, { Name = "Tag", ZIndex = 5, Parent = words })
	end
	return body
end

-- The back of a card: the same for every prize.
local function back(position, size, stage, order)
	local edge = Color3.fromRGB(214, 176, 92)
	return frame(Color3.new(1, 1, 1), position, UDim2.fromOffset(size.X, size.Y), {
		Theme.corner(14),
		make("UIGradient", { Rotation = 60, Color = ColorSequence.new(Color3.fromRGB(70, 48, 140), Color3.fromRGB(26, 20, 62)) }),
		Theme.stroke(edge, 3),
		frame(edge, UDim2.fromScale(0.06, 0.045), UDim2.fromScale(0.88, 0.91), { Theme.corner(10), Theme.stroke(edge, 1.5, 0.3) }, { BackgroundTransparency = 1 }),
		frame(edge, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.44, 0.33), { Theme.corner(8), Theme.stroke(edge, 2, 0.1) }, { AnchorPoint = MIDDLE, BackgroundTransparency = 0.85, Rotation = 45 }),
		text("★", size.X * 0.3, edge, UDim2.new(), UDim2.fromScale(1, 1), { Font = Theme.Black, TextXAlignment = CENTER }),
	}, { Name = "CardBack", AnchorPoint = MIDDLE, ZIndex = order, Parent = stage })
end

-- A sealed pack. Returns the wrapper and the strip that is torn off.
local function pack(stage, gear)
	local pop = make("UIScale", { Scale = 0.3 })
	local light, dark = Color3.fromRGB(150, 116, 255), Color3.fromRGB(58, 40, 140)
	if gear then
		light, dark = Color3.fromRGB(255, 176, 92), Color3.fromRGB(140, 58, 32)
	end
	local strip = frame(light:Lerp(Theme.Text, 0.25), UDim2.fromOffset(-4, -14), UDim2.fromOffset(238, 34), { Theme.shade(0.35) }, { Name = "Strip", ZIndex = 2 })
	for index = 0, 13 do -- the crimped edge
		frame(dark, UDim2.fromOffset(4 + index * 17, 4), UDim2.fromOffset(5, 26), nil, { BackgroundTransparency = 0.6, Parent = strip })
	end
	local wrapper = frame(Color3.new(1, 1, 1), PACK_AT, UDim2.fromOffset(230, 310), {
		pop,
		make("UIGradient", { Rotation = 65, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, light), ColorSequenceKeypoint.new(0.45, dark), ColorSequenceKeypoint.new(0.55, light), ColorSequenceKeypoint.new(1, dark) }) }),
		Theme.corner(6),
		text("★", 120, Theme.Gold, UDim2.fromOffset(0, 60), UDim2.new(1, 0, 0, 130), { Font = Theme.Black, TextXAlignment = CENTER, TextStrokeTransparency = 0.5 }),
		text(if gear then "GEAR PACK" else "HERO PACK", 26, Theme.Text, UDim2.fromOffset(0, 214), UDim2.new(1, 0, 0, 32), { Font = Theme.Black, TextXAlignment = CENTER, TextStrokeTransparency = 0.3 }),
		strip,
	}, { Name = "Pack", AnchorPoint = MIDDLE, ZIndex = 5, Parent = stage })
	tween(pop, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	return wrapper, strip
end

local function spin(rays, speed)
	table.insert(spinning, { rays = rays, speed = speed })
	return rays
end

-- Something great is under this card: light leaks out from behind it, sparks are drawn in, and it trembles. Returns a
-- function that shows it with a strength from 0 to 1, for every frame, and one that ends it. Only real top prizes do this.
local function omen(stage, card, rarity)
	local color = Theme.rarityColor(rarity)
	local grow = make("UIScale", { Scale = 0.5 })
	local holder = make("Frame", { Name = "Omen", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = stage }, {
		spin(Theme.rays(color, PACK_AT, 400, 14, 0.7), 50),
		spin(Theme.rays(Theme.Text, PACK_AT, 300, 9, 0.4), -70),
		frame(Color3.new(1, 1, 1), PACK_AT, UDim2.fromOffset(BIG.X + 70, BIG.Y + 70), { Theme.corner(60), Theme.rainbow("turn", 0.3, rarity), grow }, { Name = "Halo", AnchorPoint = MIDDLE }),
	})
	local edge = card:FindFirstChildOfClass("UIStroke")
	edge.Color, edge.Thickness = Color3.new(1, 1, 1), 5
	Theme.rainbow("turn", 0, rarity).Parent = edge
	local shine = frame(color:Lerp(Theme.Text, 0.55), UDim2.new(), UDim2.fromScale(1, 1), { Theme.corner(14) }, { Name = "Shine", BackgroundTransparency = 1, ZIndex = 5, Parent = card })
	local nextSpark = 0
	local function show(strength)
		local now, reach = os.clock(), 1.5 + strength * 10
		card.Position = PACK_AT + UDim2.fromOffset((math.random() - 0.5) * 2 * reach, (math.random() - 0.5) * 2 * reach)
		card.Rotation = (math.random() - 0.5) * (1 + strength * 8)
		grow.Scale = 0.86 + strength * 0.4 + 0.03 * math.sin(now * 9)
		shine.BackgroundTransparency = 1 - strength ^ 2 * 0.85
		if now >= nextSpark then
			nextSpark = now + 0.16 - strength * 0.11
			local angle, size = math.random() * 2 * math.pi, math.random(6, 13)
			local spark = frame(color:Lerp(Theme.Text, math.random() * 0.7), PACK_AT + UDim2.fromOffset(math.cos(angle) * 340, math.sin(angle) * 300), UDim2.fromOffset(size, size), { Theme.corner(3) }, { AnchorPoint = MIDDLE, Rotation = 45, Parent = holder })
			tween(spark, 0.5, { Position = PACK_AT, BackgroundTransparency = 0.6, Rotation = 260 })
			task.delay(0.5, spark.Destroy, spark)
		end
	end
	return show, function()
		table.clear(spinning)
		holder:Destroy()
		shine:Destroy()
		card.Rotation = 0
	end
end

function Reveal.close()
	run += 1
	table.clear(spinning)
	if overlay then
		overlay:Destroy()
		overlay = nil
		if Reveal.onChange then
			Reveal.onChange(false)
		end
	end
end

-- Fills the screen for one Legendary, Ultimate or Mythic before it joins the rest.
local function spotlight(stage, result, wait)
	local item = Formulas.getItem(result.id)
	local gold = Theme.rarityColor(item.Rarity)
	local ultimate, mythic = Theme.isTop(item.Rarity), item.Rarity == "Mythic"
	-- Oversized and dark, so the cards already on the table do not compete with it.
	local holder = make("Frame", { Name = "Spotlight", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = stage })
	local dim = frame(Color3.fromRGB(26, 14, 40), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(4, 4), nil, { AnchorPoint = MIDDLE, BackgroundTransparency = 1, ZIndex = 0, Parent = holder })
	tween(dim, 0.2, { BackgroundTransparency = 0.06 })
	spin(Theme.rays(gold, UDim2.fromScale(0.5, 0.46), 420, 12, 0.75), 24).Parent = holder
	local pop = make("UIScale", { Scale = 0.1 })
	frame(gold, UDim2.fromScale(0.5, 0.46), UDim2.fromOffset(220, 220), { pop, Theme.picture(result.id, UDim2.new(), 220) }, { AnchorPoint = MIDDLE, BackgroundTransparency = 1, ZIndex = 2, Parent = holder })
	if ultimate then
		-- A second set of beams turning the other way, and a ring of moving colours behind the picture.
		spin(Theme.rays(if mythic then Color3.fromRGB(255, 150, 90) else Color3.fromRGB(120, 220, 255), UDim2.fromScale(0.5, 0.46), 470, 9, 0.6), -16).Parent = holder
		local halo = frame(Color3.new(1, 1, 1), UDim2.fromScale(0.5, 0.46), UDim2.fromOffset(300, 300), { Theme.round(), Theme.rainbow("turn", 0.35, item.Rarity) }, { AnchorPoint = MIDDLE, Parent = holder })
		local ring = make("UIScale", { Scale = 0.1, Parent = halo })
		tween(ring, 0.6, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	Theme.rarityText(item.Rarity, text(Theme.rarityTitle(item.Rarity), 54, gold, UDim2.fromOffset(0, 12), UDim2.new(1, 0, 0, 70), { Font = Theme.Black, TextXAlignment = CENTER, TextStrokeTransparency = 0.2, TextStrokeColor3 = if mythic then Color3.fromRGB(60, 4, 16) elseif ultimate then Color3.fromRGB(40, 20, 90) else Color3.fromRGB(84, 40, 4), ZIndex = 3, Parent = holder }))
	text(item.Name, 34, Theme.Text, UDim2.new(0, 0, 1, -124), UDim2.new(1, 0, 0, 44), { Font = Theme.Black, TextXAlignment = CENTER, TextStrokeTransparency = 0.4, ZIndex = 3, Parent = holder })
	tween(pop, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
	Sounds.play(if ultimate then "Triumph" else "Legendary")
	for _ = 0, if ultimate then 5 else 3 do
		burst(stage, gold, 26, 460)
		wait(0.35)
	end
	wait(1.6)
	holder:Destroy()
end

-- results is the list the server returned. again, if given, runs when "Roll again" is pressed. With a summary, a line of
-- text, there is no pack: the cards lie on the table at once under that line.
function Reveal.play(results, again, summary)
	Reveal.close()
	local mine = run
	taps, fast, skipped = 0, false, summary ~= nil
	Sounds.stop()
	local function check()
		if run ~= mine then
			coroutine.yield() -- closed: this thread is never resumed
		end
	end
	-- Ends early when the screen is pressed.
	local function wait(seconds)
		local finish, before = os.clock() + seconds, taps
		repeat
			task.wait()
		until skipped or taps > before or run ~= mine or os.clock() >= finish
		check()
	end

	-- The cards lie in the order they were rolled.
	local order, best, essence, dust = results, 0, 0, 0
	for _, result in order do
		best = math.max(best, rank(result.id))
		dust += result.dust or 0
		if Formulas.getCompanion(result.id) and not summary then
			essence += Formulas.essence(result.id)
		end
	end

	overlay = make("TextButton", {
		Name = "Reveal",
		Quiet = true,
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.fromRGB(12, 8, 26),
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, -80),
		Size = UDim2.new(1, 0, 1, 160),
		ZIndex = 8,
		Parent = gui,
	})
	overlay.Activated:Connect(function()
		taps += 1
	end)
	tween(overlay, 0.25, { BackgroundTransparency = 0.12 })
	if Reveal.onChange then
		Reveal.onChange(true)
	end
	local screen = gui.AbsoluteSize
	local stage = make("Frame", {
		Name = "Stage",
		AnchorPoint = MIDDLE,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(STAGE.X, STAGE.Y),
		BackgroundTransparency = 1,
		Parent = overlay,
	}, { make("UIScale", { Scale = math.clamp(math.min(screen.X / STAGE.X, screen.Y / STAGE.Y), 0.4, 1.3) }) })
	local hint = text("", 16, Theme.Text, UDim2.new(0, 0, 0, 2), UDim2.new(1, 0, 0, 24), { Name = "Hint", Font = Theme.Bold, TextXAlignment = CENTER, TextStrokeTransparency = 0.5, Parent = stage })
	local single = #order == 1 and not summary

	-- 1. The pack is torn open and slides off the cards inside.
	local function open()
		local wrapper, strip = pack(stage, Formulas.getGear(order[1].id) ~= nil)
		wait(0.45)
		local backs = {}
		for index = #order, 1, -1 do
			-- The first to be turned lies on top. The deck shows its thickness.
			local depth = index - 1
			backs[index] = back(PACK_AT + UDim2.fromOffset(depth * 3, depth * -2), BIG, stage, 3)
		end
		Sounds.play("Pack")
		tween(strip, 0.35, { Position = UDim2.fromOffset(190, -120), Rotation = 50 })
		wait(0.16)
		tween(wrapper, 0.4, { Position = PACK_AT + UDim2.fromOffset(0, 640), Rotation = 8 }, Enum.EasingStyle.Quint)
		wait(0.3)
		wrapper:Destroy()
		return backs
	end

	-- 2. One card at a time. "Flip all" does it by itself, and pressing the button once more skips the rest.
	local function flip(backs)
		if not single then
			local flipAll
			flipAll = Theme.button("Flip all", Theme.Accent, UDim2.new(1, -150, 0, 4), UDim2.fromOffset(140, 40), function()
				if fast then
					skipped = true
				else
					fast = true
					flipAll.Label.Text = "Skip  »"
				end
			end)
			flipAll.Name = "FlipAll"
			flipAll.ZIndex = 7
			flipAll.Parent = stage
		end
		for index, result in order do
			if skipped then
				return
			end
			local level = rank(result.id)
			hint.Text = if single then "Tap to flip the card" else string.format("Tap to flip card %d of %d", index, #order)
			local before = taps
			local turning = backs[index]
			turning.ZIndex = 4
			local tremble, calm
			if level == 6 then
				tremble, calm = omen(stage, turning, Formulas.getItem(result.id).Rarity)
			end
			while not fast and taps == before do
				if tremble then
					tremble(0.12)
				end
				task.wait()
				check()
			end
			hint.Text = ""
			if tremble then
				-- It shakes harder and harder until it bursts open. Another tap opens it at once.
				local from, length = os.clock(), if fast then 1 else 1.6
				before = taps
				Sounds.play("Ultimate")
				repeat
					tremble(0.15 + 0.85 * math.min((os.clock() - from) / length, 1))
					task.wait()
					check()
				until skipped or taps > before or os.clock() - from >= length
				calm()
				if not skipped then
					burst(stage, Theme.rarityColor(Formulas.getItem(result.id).Rarity), 34, 460)
				end
			end
			tween(turning, 0.1, { Size = UDim2.fromOffset(0, BIG.Y), Position = PACK_AT })
			wait(0.1)
			if skipped then
				return
			end
			turning:Destroy()
			Sounds.play("Flip")
			local shown = face(result, PACK_AT, BIG, stage)
			local words = shown.Words
			words.Visible = false
			shown.Size = UDim2.fromOffset(0, BIG.Y)
			tween(shown, 0.16, { Size = UDim2.fromOffset(BIG.X, BIG.Y) }, Enum.EasingStyle.Back)
			wait(0.14)
			shown.Size = UDim2.fromOffset(BIG.X, BIG.Y)
			words.Visible = true
			if skipped then
				return
			elseif level >= 5 then
				spotlight(stage, result, wait)
				table.clear(spinning)
			elseif level == 4 then
				burst(stage, Theme.rarityColor(Formulas.getItem(result.id).Rarity), 18, 300)
			end
			if single then
				break
			end
			if fast then
				wait(if level >= 4 then 0.5 else 0.16)
			else
				-- Looked at for as long as they like.
				hint.Text = if index < #order then "Tap for the next card" else "Tap to see them all"
				before = taps
				while not fast and taps == before do
					task.wait()
					check()
				end
			end
			-- It joins the ones already turned over.
			words.Visible = false
			tween(shown, 0.18, { Position = UDim2.fromOffset(STAGE.X / 2 + (index - (#order + 1) / 2) * 74, 462), Size = UDim2.fromOffset(62, 84) })
			shown.Name = "Turned"
		end
		wait(0.2)
	end

	task.spawn(function()
		if not summary then
			flip(open())
		end

		-- 3. Everything on the table, and what next.
		if not single then
			table.clear(spinning)
			for _, item in stage:GetChildren() do
				if item:IsA("GuiObject") then
					item:Destroy()
				end
			end
			if summary then
				text(summary, 18, Theme.Gold, UDim2.new(0, 0, 0, -20), UDim2.new(1, 0, 0, 26), { Name = "Summary", Font = Theme.Black, TextXAlignment = CENTER, TextStrokeTransparency = 0.5, Parent = stage })
			end
			-- Skipping past a big win still gets its fanfare.
			Sounds.play(if skipped and best == 6 then "Triumph" elseif skipped and best == 5 then "Legendary" else "Deck")
			for index, result in order do
				local level, position = rank(result.id), UDim2.fromOffset(110 + (index - 1) % 5 * 170, 112 + (index - 1) // 5 * 210)
				if level >= 4 then
					spin(Theme.rays(Theme.rarityColor(Formulas.getItem(result.id).Rarity), position, 156, 8, 0.6), 30).Parent = stage
				end
				local pop = make("UIScale", { Scale = 0.6 })
				pop.Parent = face(result, position, Vector2.new(140, 184), stage)
				tween(pop, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
			end
		elseif rank(order[1].id) >= 4 then
			spin(Theme.rays(Theme.rarityColor(Formulas.getItem(order[1].id).Rarity), PACK_AT, 250, 8, 0.6), 30).Parent = stage
		end
		if essence > 0 then
			local gained = string.format("+%s essence, for evolving your heroes", Formulas.short(essence))
			if dust > 0 then
				gained ..= string.format("     +%s dust for top heroes you already had", Formulas.short(dust))
			end
			text(gained, 15, Color3.fromRGB(150, 240, 180), UDim2.new(0, 0, 1, -98), UDim2.new(1, 0, 0, 24), { Name = "Essence", Font = Theme.Bold, TextXAlignment = CENTER, TextStrokeTransparency = 0.5, ZIndex = 7, Parent = stage })
		end
		local width = if again then 210 else 240
		local left = if again then STAGE.X / 2 - width - 6 else (STAGE.X - width) / 2
		local done = Theme.button("Done", Theme.Off, UDim2.new(0, left, 1, -62), UDim2.fromOffset(width, 50), Reveal.close)
		done.Name = "Done"
		done.ZIndex = 7
		done.Parent = stage
		if again then
			local more = Theme.button("Roll again", Theme.Accent, UDim2.new(0, STAGE.X / 2 + 6, 1, -62), UDim2.fromOffset(width, 50), function()
				Reveal.close()
				again()
			end)
			more.Name = "Again"
			more.ZIndex = 7
			more.Parent = stage
		end
	end)
end

function Reveal.start(screenGui)
	gui = screenGui
	RunService.RenderStepped:Connect(function(delta)
		for _, entry in spinning do
			entry.rays.Rotation += entry.speed * delta
		end
	end)
end

return Reveal
