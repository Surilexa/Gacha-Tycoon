-- The damage chart at the right edge: how much of the damage each hero does, and with a group, each player.
-- Damage from about the last minute counts, so it follows changes to a team. The server measures it (Battle.damageOf).
-- What a hero adds to the damage of others, with buffs, blessings and team bonuses, is its support: it is shown on that
-- hero's own row, in green after its own damage. A switch at the top shows it all as percentages or as damage per second.
local Players = game:GetService("Players")

local Formulas = require(game:GetService("ReplicatedStorage").Shared.Formulas)
local Theme = require(script.Parent.Theme)
local make, text, frame = Theme.make, Theme.text, Theme.frame

local WIDTH = 214
local HEADER, TABS, ROW = 30, 28, 40
local SUPPORT = Color3.fromRGB(98, 226, 150)
local RIGHT = Enum.TextXAlignment.Right

local DamageChart = {}
local panel, header, units, body, tabs, empty
local open, tab, perSecond = true, "team", false
local rows = {} -- [hero id or user id] = { frame, bar, extra, share, name, detail, face, hero }
local latest = { heroes = {}, members = {}, dps = 0, groupDps = 0 }

local function makeRow()
	local row = {
		bar = frame(Theme.Accent, UDim2.new(), UDim2.fromScale(0, 1), { Theme.corner(4) }),
		extra = frame(SUPPORT, UDim2.new(), UDim2.fromScale(0, 1), { Theme.corner(4) }, { Name = "Support" }),
		name = text("", 12, Theme.Text, UDim2.fromOffset(42, 3), UDim2.new(1, -106, 0, 15), { Font = Theme.Bold, TextTruncate = Enum.TextTruncate.AtEnd }),
		share = text("", 13, Theme.Text, UDim2.new(1, -66, 0, 3), UDim2.fromOffset(58, 15), { Font = Theme.Black, TextXAlignment = RIGHT }),
		detail = text("", 10, Theme.Muted, UDim2.fromOffset(42, 18), UDim2.new(1, -50, 0, 11), { RichText = true, TextTruncate = Enum.TextTruncate.AtEnd }),
		face = frame(Theme.Night, UDim2.fromOffset(8, 5), UDim2.fromOffset(28, 28), nil, { BackgroundTransparency = 1 }),
	}
	row.frame = frame(Theme.Night, UDim2.new(), UDim2.new(1, 0, 0, ROW), {
		row.face, row.name, row.share, row.detail,
		frame(Theme.Row, UDim2.fromOffset(42, 31), UDim2.new(1, -50, 0, 5), { Theme.corner(4), row.bar, row.extra }),
	}, { BackgroundTransparency = 1, Parent = body })
	return row
end

local function percent(share)
	return string.format("%d%%", math.floor(share * 100 + 0.5))
end

-- entries is a list of { key, hero, name, detail, own, support }, and dps is the damage per second of them all.
local function show(entries, dps)
	local function amount(share)
		return if perSecond then Formulas.short(share * dps) else percent(share)
	end
	table.sort(entries, function(a, b)
		local first, second = a.own + a.support, b.own + b.support
		return if first == second then tostring(a.key) < tostring(b.key) else first > second
	end)
	local used = {}
	for index, entry in entries do
		local row = rows[entry.key]
		if not row then
			row = makeRow()
			rows[entry.key] = row
		end
		used[entry.key] = true
		if row.hero ~= entry.hero then
			row.hero = entry.hero
			Theme.clear(row.face)
			if entry.hero then
				Theme.portrait(entry.hero, UDim2.new(), UDim2.fromScale(1, 1)).Parent = row.face
			end
		end
		local supports = entry.support >= 0.005
		row.name.Text = entry.name
		-- Every hero shows both, also one that boosts nobody. A player without boosts shows their best hero instead.
		row.detail.Text = if supports or entry.hero == entry.key then string.format('%s own  <font color="#62E296">+ %s boosts</font>', amount(entry.own), amount(entry.support)) else entry.detail
		row.share.Text = amount(entry.own + entry.support)
		row.bar.Size = UDim2.fromScale(entry.own, 1)
		row.extra.Visible = supports
		row.extra.Position, row.extra.Size = UDim2.fromScale(entry.own, 0), UDim2.fromScale(entry.support, 1)
		row.frame.Position = UDim2.fromOffset(0, (index - 1) * ROW)
	end
	for key, row in rows do
		if not used[key] then
			row.frame:Destroy()
			rows[key] = nil
		end
	end
	empty.Visible = #entries == 0
	return #entries
end

local function draw()
	local grouped = #latest.members > 1
	if not grouped then
		tab = "team"
	end
	local entries = {}
	if tab == "team" then
		for id, share in latest.heroes do
			local companion = Formulas.getCompanion(id)
			table.insert(entries, { key = id, hero = id, name = companion.Name .. (if Formulas.isBorrowed(id) then " (borrowed)" else ""), own = share.own, support = share.support })
		end
	else
		for _, member in latest.members do
			local you = member.id == Players.LocalPlayer.UserId
			table.insert(entries, {
				key = member.id, hero = member.top, name = if you then member.name .. " (you)" else member.name, own = member.own, support = member.support,
				detail = if member.top then string.format("Top hero: %s, %s", Formulas.getCompanion(member.top).Name, percent(member.topShare)) else "No damage yet",
			})
		end
	end
	local count = show(entries, if tab == "team" then latest.dps else latest.groupDps)
	units.Visible = open
	units.Percent.BackgroundColor3 = if perSecond then Theme.Off else Theme.Accent
	units.Dps.BackgroundColor3 = if perSecond then Theme.Accent else Theme.Off
	header.Label.Text = "📊  Damage  " .. (if open then "▾" else "◂")
	tabs.Visible = open and grouped
	tabs.Team.BackgroundColor3 = if tab == "team" then Theme.Accent else Theme.Off
	tabs.Group.BackgroundColor3 = if tab == "group" then Theme.Accent else Theme.Off
	body.Visible = open
	body.Position = UDim2.fromOffset(0, HEADER + (if grouped then TABS else 0))
	panel.Size = UDim2.fromOffset(if open then WIDTH else 112, HEADER + (if open then (if grouped then TABS else 0) + math.max(count, 1) * ROW + 6 else 0))
	panel.BackgroundTransparency = if open then 0.2 else 1
end

-- data is { heroes = { [hero id] = { own, support } }, members = a list of { id, name, own, support, top, topShare } }, all as
-- shares of the whole, and dps and groupDps, the damage per second of the team and of the group.
function DamageChart.update(data)
	latest = data
	draw()
end

-- Starts closed on small screens, where space is short.
-- New players do not see it before there is something to compare.
function DamageChart.reveal(shows)
	panel.Visible = shows
end

function DamageChart.build(parent, startsOpen)
	open = startsOpen
	header = Theme.button("", Theme.Night, UDim2.new(1, -112, 0, 0), UDim2.fromOffset(112, HEADER - 4), function()
		open = not open
		draw()
	end)
	local function unitButton(name, label, x, value)
		local button = Theme.button(label, Theme.Off, UDim2.fromOffset(x, 0), UDim2.fromOffset(44, 20), function()
			perSecond = value
			draw()
		end)
		button.Name = name
		button.Label.TextSize = 12
		return button
	end
	units = make("Frame", { Name = "Units", BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 5), Size = UDim2.fromOffset(92, 20) }, {
		unitButton("Percent", "%", 0, false), unitButton("Dps", "DPS", 48, true),
	})
	local function tabButton(name, label, key, x)
		local button = Theme.button(label, Theme.Off, UDim2.new(x, 4, 0, 0), UDim2.new(0.5, -8, 0, TABS - 6), function()
			tab = key
			draw()
		end)
		button.Name = name
		return button
	end
	tabs = make("Frame", { Name = "Tabs", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, HEADER), Size = UDim2.new(1, 0, 0, TABS) }, {
		tabButton("Team", "My team", "team", 0), tabButton("Group", "Group", "group", 0.5),
	})
	empty = text("Fight something to see who does the most.", 11, Theme.Muted, UDim2.fromOffset(10, 4), UDim2.new(1, -20, 0, 32), { TextWrapped = true })
	body = make("Frame", { Name = "Body", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0) }, { empty })
	panel = frame(Theme.Night, UDim2.new(1, -12, 0, 100), UDim2.fromOffset(WIDTH, 60), { Theme.corner(12), header, units, tabs, body }, { Name = "DamageChart", AnchorPoint = Vector2.new(1, 0), Parent = parent })
	draw()
end

return DamageChart
