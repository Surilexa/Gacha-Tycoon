-- What a player wears: artifacts and what each one does, accessories that are looks only, and a view of their character.
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Formulas = require(Shared.Formulas)
local Theme = require(script.Parent.Theme)
local text, frame = Theme.text, Theme.frame

local CENTER = Enum.TextXAlignment.Center
local LEFT = 236

local ArtifactScreen = {}
local slotName = GameConfig.ArtifactSlots[1].Name
local tab = "Artifacts"
local COLUMNS = 5
local accessorySlot = GameConfig.AccessorySlots[1].Name -- which accessories are shown

-- Shows this kind of artifact the next time the screen is drawn.
function ArtifactScreen.open(slot)
	tab, slotName = "Artifacts", slot
end

-- The accessories for one place on the body, each with a button to wear it, or its price in dust.
local function drawAccessories(content, state, actions)
	local mine = state.accessories
	local chests = GameConfig.Chests
	text(string.format("Looks only. Find them in treasure chests, one every %d minutes, or buy them with dust.", chests.Every / 60), 12, Theme.Muted, UDim2.fromOffset(LEFT, 0), UDim2.fromOffset(370, 22), { TextWrapped = true, Parent = content })
	text("✨ " .. Formulas.short(state.dust) .. " dust", 14, Theme.Gold, UDim2.fromOffset(600, 0), UDim2.fromOffset(116, 22), { Font = Theme.Black, TextXAlignment = Enum.TextXAlignment.Right, Parent = content })
	Theme.accessoryTabs(accessorySlot, state, UDim2.fromOffset(LEFT, 26), 484, function(name)
		accessorySlot = name
		actions.redraw()
	end).Parent = content
	local shown = {}
	for _, accessory in Formulas.accessoriesByRarity() do
		if accessory.Slot == accessorySlot then
			table.insert(shown, accessory)
		end
	end
	local rows = math.ceil(#shown / COLUMNS)
	local list = Theme.make("ScrollingFrame", {
		Name = "List", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(LEFT, 62), Size = UDim2.fromOffset(484, 346),
		CanvasSize = UDim2.fromOffset(0, rows * 127 + 4), ScrollBarThickness = 6, ScrollBarImageColor3 = Theme.Accent, Parent = content,
	})
	for place, accessory in shown do
		local found = mine.owned[accessory.Id] == true
		local worn = mine.worn[accessory.Slot] == accessory.Id
		local color, price = Theme.rarityColor(accessory.Rarity), Formulas.accessoryPrice(accessory.Id)
		local cell = frame(Theme.Row, UDim2.fromOffset(2 + (place - 1) % COLUMNS * 95, 3 + (place - 1) // COLUMNS * 127), UDim2.fromOffset(90, 121), {
			Theme.corner(12),
			Theme.stroke(if worn then Theme.Gold else color, if worn then 3 else 1.5, 0.3),
			Theme.artifactPicture(accessory.Id, UDim2.fromOffset(16, 6), UDim2.fromOffset(60, 60)),
			text(accessory.Name, 10, color:Lerp(Theme.Text, 0.35), UDim2.fromOffset(3, 67), UDim2.fromOffset(86, 24), { Font = Theme.Bold, TextXAlignment = CENTER, TextWrapped = true }),
		}, { Name = accessory.Id, Parent = list })
		local button
		if found then
			button = Theme.button(if worn then "Take off" else "Wear", if worn then Theme.Off else Theme.Good, UDim2.fromOffset(6, 92), UDim2.fromOffset(80, 24), function()
				actions.request("wearAccessory", accessory.Id)
			end)
		else
			button = Theme.button("✨ " .. Formulas.short(price), if state.dust >= price then Theme.Accent else Theme.Off, UDim2.fromOffset(6, 92), UDim2.fromOffset(80, 24), function()
				actions.request("buyAccessory", accessory.Id)
			end)
		end
		button.Name = "Get"
		button.Label.TextSize = 12
		button.Parent = cell
	end
	list:SetAttribute("Page", accessorySlot)
	return list
end

-- content is an empty 720 x 410 frame.
function ArtifactScreen.draw(content, state, actions)
	local mine = state.artifacts
	frame(Theme.Night, UDim2.new(), UDim2.fromOffset(222, 406), {
		Theme.corner(14),
		Theme.character(Players.LocalPlayer.UserId, Formulas.looks(state), UDim2.fromOffset(0, 40), UDim2.fromOffset(222, 306)),
		Theme.button(if mine.show then "Artifacts on you: Shown" else "Artifacts on you: Hidden", if mine.show then Theme.Good else Theme.Off, UDim2.fromOffset(12, 354), UDim2.fromOffset(198, 40), function()
			actions.request("showArtifacts")
		end),
	}, { Parent = content })
	for index, name in { "Artifacts", "Accessories" } do
		Theme.button(name, if tab == name then Theme.Accent else Theme.Off, UDim2.fromOffset(8 + (index - 1) * 104, 8), UDim2.fromOffset(102, 32), function()
			tab = name
			actions.redraw(true)
		end).Parent = content
	end
	if tab == "Accessories" then
		return drawAccessories(content, state, actions)
	end

	for index, slot in GameConfig.ArtifactSlots do
		local worn = mine.worn[slot.Name]
		local button = Theme.button("", if slot.Name == slotName then Theme.Accent else Theme.Row, UDim2.fromOffset(LEFT + (index - 1) * 122, 0), UDim2.fromOffset(116, 56), function()
			slotName = slot.Name
			actions.redraw()
		end)
		button.Name = "Slot" .. slot.Name
		button.Parent = content
		if worn then
			Theme.artifactPicture(worn, UDim2.fromOffset(6, 7), UDim2.fromOffset(42, 42)).Parent = button
		else
			text(slot.Icon, 24, Theme.Text, UDim2.fromOffset(6, 7), UDim2.fromOffset(42, 42), { TextXAlignment = CENTER, TextTransparency = 0.6, Parent = button })
		end
		text(slot.Name, 13, Theme.Text, UDim2.fromOffset(54, if worn then 5 else 10), UDim2.fromOffset(60, 16), { Font = Theme.Bold, Parent = button })
		text(if worn then "+" .. Theme.percent(Formulas.artifactValue(worn)) else "Empty", 12, if worn then Theme.Gold else Theme.Muted, UDim2.fromOffset(54, if worn then 21 else 28), UDim2.fromOffset(60, 16), { Font = Theme.Bold, Parent = button })
		if worn then
			text(slot.Short, 10, Theme.Text, UDim2.fromOffset(54, 37), UDim2.fromOffset(60, 12), { Font = Theme.Bold, Parent = button })
		end
	end

	local slot = Formulas.getArtifactSlot(slotName)
	local worn, look = mine.worn[slotName], mine.look[slotName]
	local place = 0
	for _, artifact in GameConfig.Artifacts do
		if artifact.Slot == slotName then
			local found = mine.owned[artifact.Id] == true
			local color = Theme.rarityColor(artifact.Rarity)
			local cell = frame(Theme.Row, UDim2.fromOffset(LEFT + place * 98, 70), UDim2.fromOffset(92, 244), {
				Theme.corner(12),
				Theme.stroke(if worn == artifact.Id then Theme.Gold else color, if worn == artifact.Id then 3 else 1.5, 0.3),
				Theme.artifactPicture(artifact.Id, UDim2.fromOffset(8, 8), UDim2.fromOffset(76, 76), found),
				text(if found then artifact.Name else "Not found yet", 11, if found then color:Lerp(Theme.Text, 0.35) else Theme.Muted, UDim2.fromOffset(4, 90), UDim2.fromOffset(84, 40), { Font = Theme.Bold, TextXAlignment = CENTER, TextWrapped = true }),
				text("+" .. Theme.percent(Formulas.artifactValue(artifact.Id)) .. " " .. slot.Short, if #slot.Short > 5 then 12 else 14, if found then Theme.Gold else Theme.Muted, UDim2.fromOffset(1, 136), UDim2.fromOffset(90, 20), { Name = "Bonus", Font = Theme.Black, TextXAlignment = CENTER }),
			}, { Name = artifact.Id, Parent = content })
			if found then
				Theme.button(if worn == artifact.Id then "Take off" else "Wear", if worn == artifact.Id then Theme.Off else Theme.Good, UDim2.fromOffset(8, 168), UDim2.fromOffset(76, 30), function()
					actions.request("wearArtifact", artifact.Id)
				end).Parent = cell
				Theme.button(if look == artifact.Id then "Look ✓" else "Look", if look == artifact.Id then Theme.Accent else Theme.Off, UDim2.fromOffset(8, 205), UDim2.fromOffset(76, 30), function()
					actions.request("artifactLook", { slot = slotName, id = if look ~= artifact.Id then artifact.Id else nil })
				end).Parent = cell
			end
			place += 1
		end
	end

	-- An accessory in this place shows unless an artifact's look is turned on.
	local over
	for _, entry in GameConfig.AccessorySlots do
		if entry.Replaces == slotName and mine.show and not Formulas.lookCovers(state, entry) then
			over = Formulas.getAccessory(state.accessories.worn[entry.Name])
		end
	end
	local shown = if not mine.show then "hidden" elseif over then over.Name elseif look == "None" then "nothing" elseif look then Formulas.getArtifact(look).Name elseif worn then Formulas.getArtifact(worn).Name else "nothing"
	frame(Theme.Row, UDim2.fromOffset(LEFT, 328), UDim2.fromOffset(484, 42), {
		Theme.corner(12),
		text("Looks like: " .. shown, 13, Theme.Text, UDim2.fromOffset(12, 0), UDim2.fromOffset(222, 42), { Font = Theme.Bold }),
		Theme.button("What I wear", if look == nil then Theme.Accent else Theme.Off, UDim2.fromOffset(240, 6), UDim2.fromOffset(116, 30), function()
			actions.request("artifactLook", { slot = slotName })
		end),
		Theme.button("Nothing", if look == "None" then Theme.Accent else Theme.Off, UDim2.fromOffset(362, 6), UDim2.fromOffset(114, 30), function()
			actions.request("artifactLook", { slot = slotName, id = "None" })
		end),
	}, { Parent = content })
	text(string.format("Zone bosses drop artifacts %d%% of the time. Repeats turn into dust.", GameConfig.ArtifactDrops.BossChance * 100), 12, Theme.Muted, UDim2.fromOffset(LEFT, 380), UDim2.fromOffset(484, 18), { Parent = content })
	return nil
end

return ArtifactScreen
