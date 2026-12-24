-- The small signs right above an enemy's health bar, from left to right: what is wrong with it and who made it so. The server
-- lists them in the "Marks" attribute, such as "Heat:4,Bleed", with the names of GameConfig.Keywords.
local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)
local Glyphs = require(script.Parent.Glyphs)

local SIZE, GAP = 18, 3
local NIGHT = Color3.fromRGB(19, 18, 34)

local Debuffs = {}

local function corner(parent)
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.3, 0)
	round.Parent = parent
end

local function sign(name, count, place)
	local color = GameConfig.Keywords[name].Color
	local shade = color:Lerp(NIGHT, 0.82)
	local tile = Instance.new("Frame")
	tile.Name = name
	tile.BackgroundColor3 = shade
	tile.BorderSizePixel = 0
	tile.Position = UDim2.fromOffset((place - 1) * (SIZE + GAP), 0)
	tile.Size = UDim2.fromOffset(SIZE, SIZE)
	corner(tile)
	Glyphs.draw(name, color, shade, UDim2.fromScale(0.14, 0.14), UDim2.fromScale(0.72, 0.72)).Parent = tile
	if count then
		local label = Instance.new("TextLabel")
		label.Name = "Count"
		label.BackgroundTransparency = 1
		label.Position = UDim2.new(1, -9, 1, -9)
		label.Size = UDim2.fromOffset(13, 11)
		label.Font = Enum.Font.GothamBlack
		label.TextSize = 11
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextStrokeTransparency = 0
		label.Text = count
		label.ZIndex = 3
		label.Parent = tile
	end
	return tile
end

local function draw(body)
	local gui = body:FindFirstChild("Health")
	local title = gui and gui:FindFirstChild("Title")
	if not title then
		return
	end
	local row = gui:FindFirstChild("Debuffs")
	if row then
		row:Destroy()
	end
	local marks = body:GetAttribute("Marks") or ""
	-- The name makes room for them.
	title.Position = UDim2.fromOffset(0, if marks == "" then 0 else -SIZE - 1)
	if marks == "" then
		return
	end
	row = Instance.new("Frame")
	row.Name = "Debuffs"
	row.BackgroundTransparency = 1
	row.Position = UDim2.fromOffset(0, -1)
	row.Size = UDim2.new(1, 0, 0, SIZE)
	for place, mark in marks:split(",") do
		local name, count = table.unpack(mark:split(":"))
		sign(name, count, place).Parent = row
	end
	row.Parent = gui
end

-- Keeps the signs of one enemy up to date for as long as it is there.
function Debuffs.watch(body)
	body:GetAttributeChangedSignal("Marks"):Connect(function()
		draw(body)
	end)
	draw(body)
end

return Debuffs
