-- What a player wears: outfit pieces for every place on the body, which are looks only, and a view of their character.
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Formulas = require(Shared.Formulas)
local Theme = require(script.Parent.Theme)
local Viewer = require(script.Parent.Viewer)
local text, frame = Theme.text, Theme.frame

local CENTER = Enum.TextXAlignment.Center
local LEFT = 236
local COLUMNS = 5

local OutfitScreen = {}
local slotName = GameConfig.AccessorySlots[1].Name -- which pieces are shown
local ownedOnly = false -- hides the pieces the player does not have
local everyPlace = false -- with that filter: the pieces for the whole body, until a place is picked

-- Shows the pieces for this place the next time the screen is drawn.
function OutfitScreen.open(slot)
	slotName = slot
	everyPlace = false
end

-- content is an empty 720 x 410 frame. Every piece has a button to wear it, or its price in dust.
function OutfitScreen.draw(content, state, actions)
	local view = { looks = Formulas.looks(state), title = "Your outfit", about = "", color = Theme.Text }
	Viewer.update(view)
	local larger = Theme.button("Enlarge", Theme.Accent, UDim2.fromOffset(8, 8), UDim2.fromOffset(66, 22), function()
		Viewer.open(view)
	end)
	larger.Name, larger.Label.TextSize, larger.ZIndex = "Enlarge", 11, 3
	local none
	if next(view.looks) then
		none = Theme.button("Remove all", Theme.Danger, UDim2.fromOffset(138, 8), UDim2.fromOffset(76, 22), function()
			actions.request("wearNothing")
		end)
		none.Name, none.Label.TextSize, none.ZIndex = "RemoveAll", 11, 3
	end
	frame(Theme.Night, UDim2.new(), UDim2.fromOffset(222, 406), {
		Theme.corner(14),
		Theme.character(Players.LocalPlayer.UserId, view.looks, UDim2.fromOffset(0, 20), UDim2.fromOffset(222, 366), "small"),
		larger,
		none,
	}, { Name = "Mirror", Parent = content })
	local mine = state.accessories
	text("Cosmetic only. From chests or dust", 12, Theme.Muted, UDim2.fromOffset(LEFT, 0), UDim2.fromOffset(254, 22), { Parent = content })
	local filter = Theme.button(if ownedOnly then "✓ Owned only" else "Owned only", if ownedOnly then Theme.Good else Theme.Off, UDim2.fromOffset(LEFT + 258, 0), UDim2.fromOffset(112, 22), function()
		ownedOnly = not ownedOnly
		everyPlace = ownedOnly
		actions.redraw()
	end)
	filter.Name = "OwnedOnly"
	filter.Label.TextSize = 12
	filter.Parent = content
	local dust = Formulas.outfitDust(state)
	local more = Theme.button("✨ " .. Formulas.short(dust) .. "  +", Theme.Row, UDim2.fromOffset(612, 0), UDim2.fromOffset(106, 22), function()
		actions.openShop("Dust")
	end)
	more.Name = "GetDust"
	more.Label.TextSize = 12
	more.Parent = content
	Theme.accessoryTabs(if everyPlace then nil else slotName, state, UDim2.fromOffset(LEFT, 26), 484, function(name)
		slotName = name
		everyPlace = false
		actions.redraw()
	end).Parent = content
	local shown = {}
	for _, accessory in Formulas.accessoriesByRarity() do
		if (everyPlace or accessory.Slot == slotName) and (mine.owned[accessory.Id] or not ownedOnly) then
			table.insert(shown, accessory)
		end
	end
	local rows = math.ceil(#shown / COLUMNS)
	local list = Theme.make("ScrollingFrame", {
		Name = "List", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(LEFT, 62), Size = UDim2.fromOffset(484, 346),
		CanvasSize = UDim2.fromOffset(0, rows * 127 + 4), ScrollBarThickness = 6, ScrollBarImageColor3 = Theme.Accent, Parent = content,
	})
	if #shown == 0 then
		text(if everyPlace then "You don't own any pieces yet." else "You don't own anything for this place yet.", 14, Theme.Muted, UDim2.fromOffset(0, 60), UDim2.fromOffset(478, 24), { Name = "Nothing", TextXAlignment = CENTER, Parent = list })
	end
	for place, accessory in shown do
		local found = mine.owned[accessory.Id] == true
		local worn = mine.worn[accessory.Slot] == accessory.Id
		local color, price = Theme.rarityColor(accessory.Rarity), Formulas.accessoryPrice(accessory.Id)
		local cell = frame(Theme.Row, UDim2.fromOffset(2 + (place - 1) % COLUMNS * 95, 3 + (place - 1) // COLUMNS * 127), UDim2.fromOffset(90, 121), {
			Theme.corner(12),
			Theme.stroke(if worn then Theme.Gold else color, if worn then 3 else 1.5, 0.3),
			Theme.outfitPicture(accessory.Id, UDim2.fromOffset(16, 6), UDim2.fromOffset(60, 60)),
			text(accessory.Name, 10, color:Lerp(Theme.Text, 0.35), UDim2.fromOffset(3, 67), UDim2.fromOffset(86, 24), { Font = Theme.Bold, TextXAlignment = CENTER, TextWrapped = true }),
		}, { Name = accessory.Id, Parent = list })
		local button
		if found then
			button = Theme.button(if worn then "Take off" else "Wear", if worn then Theme.Off else Theme.Good, UDim2.fromOffset(6, 92), UDim2.fromOffset(80, 24), function()
				actions.request("wearAccessory", accessory.Id)
			end)
		elseif accessory.Season then
			button = Theme.button("Season pass", Theme.Accent, UDim2.fromOffset(6, 92), UDim2.fromOffset(80, 24), function()
				actions.openShop("Season")
			end)
		else
			button = Theme.button("✨ " .. Formulas.short(price), if dust >= price then Theme.Accent else Theme.Off, UDim2.fromOffset(6, 92), UDim2.fromOffset(80, 24), function()
				actions.request("buyAccessory", accessory.Id)
			end)
		end
		button.Name = "Get"
		button.Label.TextSize = if accessory.Season and not found then 11 else 12
		button.Parent = cell
	end
	list:SetAttribute("Page", if everyPlace then "Owned" elseif ownedOnly then "Owned" .. slotName else slotName)
	return list
end

return OutfitScreen
