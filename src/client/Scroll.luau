-- The scrolling lists in the menu window: how long they are, where they were before a redraw, and the mouse wheel.
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent.Theme)

local WHEEL = 90 -- how far one notch of the wheel moves a list, before the window is scaled
local SETTLE = 0.05 -- how long Roblox needs to lay out new rows
local ANSWER = 0.03 -- how long Roblox gets to answer the wheel by itself

local Scroll = {}
local content, blocked
local waiting = {} -- [list] = where it goes once its rows are laid out
local placed = {} -- [list] = where the wheel was helped to put it
local lastMove, lastOwn = 0, 0 -- when a list last moved, and when Roblox last moved one by itself
local notches = {} -- [name of a list] = how far the wheel was turned since the last answer

-- A list is known by its name and, if it shows one of several pages, that page.
local function lists()
	local found = {}
	for _, item in content:GetDescendants() do
		if item:IsA("ScrollingFrame") then
			found[item.Name .. (item:GetAttribute("Page") or "")] = item
		end
	end
	return found
end

local function windowScale()
	local scale = content.AbsoluteSize.X / content.Size.X.Offset
	return if scale > 0 then scale else 1 -- not on screen yet
end

-- Roblox measures the rows of a list by itself, but in a scaled window it can get stuck on an old length, and then there
-- is nothing left to scroll. So the length is also set from the rows.
local function measure(item)
	if not item.Parent or waiting[item] then
		return
	end
	local layout = item:FindFirstChildWhichIsA("UIGridStyleLayout")
	if not layout then
		return
	end
	local padding = item:FindFirstChildOfClass("UIPadding")
	local edges = if padding then padding.PaddingTop.Offset + padding.PaddingBottom.Offset else 0
	item.CanvasSize = UDim2.fromOffset(0, math.ceil(layout.AbsoluteContentSize.Y / windowScale()) + edges)
end

-- Whether a list moved in the last moment, so that a redraw would interrupt it.
function Scroll.busy()
	return os.clock() - lastMove < 0.25
end

function Scroll.places()
	local places = {}
	for name, item in lists() do
		places[name] = waiting[item] or item.CanvasPosition
	end
	return places
end

-- Gets the lists of a new page ready and puts them back where they were. A list only knows its length a moment later, and
-- until then it would jump to the top, so it is given enough length for that moment.
function Scroll.restore(places)
	table.clear(waiting)
	table.clear(placed)
	for name, item in lists() do
		local measured = item.AutomaticCanvasSize ~= Enum.AutomaticSize.None
		local place = places[name]
		if place and item.ScrollingDirection == Enum.ScrollingDirection.X then
			item.CanvasPosition = place
		elseif place and place.Y > 0 then
			waiting[item] = place
			if measured then
				item.CanvasSize = UDim2.fromOffset(0, place.Y / windowScale() + content.Size.Y.Offset)
			end
			item.CanvasPosition = place
			task.delay(SETTLE, function()
				local goal = waiting[item]
				if goal then
					waiting[item] = nil
					if measured then
						measure(item)
					end
					item.CanvasPosition = goal
				end
			end)
		end
		if measured then
			local layout = item:FindFirstChildWhichIsA("UIGridStyleLayout")
			if layout then
				layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
					task.defer(measure, item)
				end)
			end
			task.defer(measure, item)
		end
		item:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
			if not waiting[item] then
				lastMove = os.clock()
				if item.CanvasPosition ~= placed[item] then
					lastOwn = lastMove
				end
			end
		end)
	end
end

local function covers(item, x, y)
	local corner, size = item.AbsolutePosition, item.AbsoluteSize
	return x >= corner.X and y >= corner.Y and x <= corner.X + size.X and y <= corner.Y + size.Y
end

-- Roblox moves the list under the mouse by itself, but a list that was just redrawn can miss the wheel. When it does not
-- answer, it is moved here. The list is looked up again by its name, because it may be redrawn in between.
local function turn(input)
	if input.UserInputType ~= Enum.UserInputType.MouseWheel or blocked() then
		return
	end
	local x, y = input.Position.X, input.Position.Y
	local menu = content:FindFirstChild("FilterMenu")
	if menu and covers(menu, x, y) then
		return
	end
	for name, item in lists() do
		if not covers(item, x, y) then
			continue
		end
		local now = os.clock()
		lastMove = now -- news from the server waits while the wheel turns
		if notches[name] then
			notches[name] += input.Position.Z
			return
		end
		notches[name] = input.Position.Z
		task.delay(ANSWER, function()
			local turned, target = notches[name], lists()[name]
			notches[name] = nil
			if target and lastOwn < now - ANSWER then
				local from = waiting[target] or target.CanvasPosition
				local way = turned * WHEEL * windowScale()
				local goal = if target.ScrollingDirection == Enum.ScrollingDirection.X then Vector2.new(math.max(from.X - way, 0), from.Y) else Vector2.new(from.X, math.max(from.Y - way, 0))
				if waiting[target] then
					waiting[target] = goal
				end
				placed[target] = goal
				target.CanvasPosition = goal
				placed[target] = target.CanvasPosition -- it stops at the end of the list
			end
		end)
		return
	end
end

-- inside is where the menus are drawn, and isBlocked tells whether something lies over them.
function Scroll.start(inside, isBlocked)
	content, blocked = inside, isBlocked
	UserInputService.InputChanged:Connect(turn)
end

return Scroll
