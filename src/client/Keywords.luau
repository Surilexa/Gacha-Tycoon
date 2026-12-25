-- Text with keywords in it. Each word from GameConfig.Keywords is coloured and underlined, and pointing at it or tapping it opens
-- a small note that says what it means.
local TextService = game:GetService("TextService")

local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)
local Theme = require(script.Parent.Theme)
local make, text, frame = Theme.make, Theme.text, Theme.frame

local Keywords = {}
local WIDE = 250 -- the width of a note
local EVER = Vector2.new(10000, 10000)
local note -- the open one: { panel, title, owner = the button it belongs to }

local function width(content, size, font)
	return TextService:GetTextSize(content, size, font, EVER).X
end

-- The keywords in a text, in order, as { name, from, to }.
local function find(content)
	local found = {}
	for name in GameConfig.Keywords do
		local from, to = content:find("%f[%a]" .. name .. "%f[%A]")
		while from do
			table.insert(found, { name = name, from = from, to = to })
			from, to = content:find("%f[%a]" .. name .. "%f[%A]", to + 1)
		end
	end
	table.sort(found, function(a, b)
		return a.from < b.from
	end)
	return found
end

-- Breaks a text into lines that fit. A keyword of two words stays together.
local function wrap(content, size, font, room)
	for _, word in find(content) do
		content = content:sub(1, word.from - 1) .. word.name:gsub(" ", "\0") .. content:sub(word.to + 1)
	end
	local lines = {}
	for _, paragraph in string.split(content, "\n") do
		local line = ""
		for _, word in string.split(paragraph, " ") do
			local longer = if line == "" then word else line .. " " .. word
			if line ~= "" and width(longer:gsub("%z", " "), size, font) > room then
				table.insert(lines, line)
				line = word
			else
				line = longer
			end
		end
		table.insert(lines, line)
	end
	for index, line in lines do
		lines[index] = line:gsub("%z", " ")
	end
	return lines
end

local function hide(owner)
	if note and (not owner or note.owner == owner) then
		note.panel:Destroy()
		note = nil
	end
end

-- The coloured word itself, for RichText.
local function painted(name)
	return string.format('<font color="#%s"><u>%s</u></font>', GameConfig.Keywords[name].Color:ToHex(), name)
end

local function escape(content)
	return (content:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

-- A line with its keywords coloured, for RichText.
local function rich(line)
	local result, last = "", 0
	for _, word in find(line) do
		result ..= escape(line:sub(last + 1, word.from - 1)) .. painted(word.name)
		last = word.to
	end
	return result .. escape(line:sub(last + 1))
end

-- Puts a note above its owner, or below it when there is no room, and always on the screen.
local function show(owner, title, color, content, wide)
	if note and note.owner == owner then
		return
	end
	hide()
	local screen = owner:FindFirstAncestorWhichIsA("ScreenGui")
	if not screen then
		return
	end
	local lines = wrap(content, 13, Theme.Medium, wide - 30)
	for index, line in lines do
		lines[index] = rich(line)
	end
	local tall = 38 + #lines * 16
	local at, room = owner.AbsolutePosition - screen.AbsolutePosition, screen.AbsoluteSize
	local x = math.clamp(at.X + owner.AbsoluteSize.X / 2 - wide / 2, 6, math.max(room.X - wide - 6, 6))
	local y = if at.Y - tall - 4 > 6 then at.Y - tall - 4 else math.min(at.Y + owner.AbsoluteSize.Y + 4, math.max(room.Y - tall - 6, 6))
	local panel = frame(Theme.Night, UDim2.fromOffset(x, y), UDim2.fromOffset(wide, tall), {
		Theme.corner(10),
		Theme.stroke(color, 1.5, 0.1),
		text(title, 15, color, UDim2.fromOffset(13, 8), UDim2.new(1, -26, 0, 18), { Name = "Title", Font = Theme.Black }),
		text(table.concat(lines, "\n"), 13, Theme.Text, UDim2.fromOffset(13, 29), UDim2.new(1, -20, 0, #lines * 16), { Name = "Meaning", RichText = true, TextYAlignment = Enum.TextYAlignment.Top }),
	}, { Name = "KeywordNote", ZIndex = 1000 })
	panel.Parent = screen
	note = { panel = panel, title = title, owner = owner }
end

-- Opens a note while the mouse is on a button, or when it is tapped.
local function link(button, title, open)
	button.MouseEnter:Connect(open)
	button.Activated:Connect(open)
	button.MouseLeave:Connect(function()
		hide(button)
	end)
	button.Destroying:Connect(function()
		-- When the window is drawn again the same button is there once more, so the note stays.
		task.delay(0.1, hide, button)
	end)
	if note and note.title == title and note.owner.Parent == nil then
		note.owner = button
	end
end

-- Lets a row show all of a description that is cut off in it: high and room are the space it has there. What its keywords
-- mean is listed below it.
function Keywords.whole(row, title, color, content, size, room, high)
	if #wrap(content, size, Theme.Medium, room) <= math.max(high // (size + 2), 1) then
		return
	end
	local button = make("TextButton", { Name = "Whole", Text = "", Quiet = true, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = row })
	text("...", size + 3, Theme.Text, UDim2.new(1, -20, 1, -size - 9), UDim2.fromOffset(16, size + 4), { Name = "More", Font = Theme.Black, Parent = row })
	local function open()
		local all, told = content, {}
		for _, word in find(content) do
			if not told[word.name] then
				told[word.name] = true
				all ..= "\n" .. word.name .. ": " .. GameConfig.Keywords[word.name].Text
			end
		end
		show(button, title, color, all, 330)
	end
	link(button, title, open)
	-- Coming back from a keyword in the row, whose own note was open.
	button.MouseMoved:Connect(open)
end

-- Like Theme.text. room is how many pixels wide it may be, and the text goes on in the next line when area is tall enough for one.
function Keywords.text(content, size, color, position, area, room, extra)
	if #find(content) == 0 then
		return text(content, size, color, position, area, extra)
	end
	local font = extra and extra.Font or Theme.Medium
	local high = size + 2
	local lines = wrap(content, size, font, room)
	local most = math.max(area.Y.Offset // high, 1)
	local holder = make("Frame", { Name = "Words", BackgroundTransparency = 1, Position = position, Size = area, ZIndex = 3, Parent = extra and extra.Parent })
	for index = 1, math.min(#lines, most) do
		local line = lines[index]
		if index == most and #lines > most then
			line ..= " " .. table.concat(lines, " ", index + 1) -- cut off at the edge
		end
		local top = (index - 1) * high
		for _, word in find(line) do
			local start = width(line:sub(1, word.from - 1), size, font)
			if start > room - 12 then
				continue -- past the edge, where nobody sees it
			end
			local button = make("TextButton", {
				Name = "Keyword" .. word.name:gsub(" ", ""),
				Text = "",
				Quiet = true,
				BackgroundTransparency = 1,
				-- Larger than the word, so a finger finds it too.
				Position = UDim2.fromOffset(start - 3, top - 4),
				Size = UDim2.fromOffset(width(word.name, size, font) + 6, high + 8),
				ZIndex = 5,
				Parent = holder,
			})
			local keyword = GameConfig.Keywords[word.name]
			link(button, word.name, function()
				show(button, word.name, keyword.Color, keyword.Text, WIDE)
			end)
		end
		text(rich(line), size, color, UDim2.fromOffset(0, top), UDim2.new(1, 0, 0, high), { Name = "Line" .. index, Font = font, RichText = true, Parent = holder })
	end
	return holder
end

return Keywords
