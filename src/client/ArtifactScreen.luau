-- The artifacts a player wears: what each one does, what each slot looks like, and a view of their character.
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

-- content is an empty 720 x 410 frame.
function ArtifactScreen.draw(content, state, actions)
	local mine = state.artifacts
	frame(Theme.Night, UDim2.new(), UDim2.fromOffset(222, 406), {
		Theme.corner(14),
		Theme.character(Players.LocalPlayer.UserId, Formulas.artifactLooks(state), UDim2.fromOffset(0, 0), UDim2.fromOffset(222, 340)),
		Theme.button(if mine.show then "Shown on you: On" else "Shown on you: Off", if mine.show then Theme.Good else Theme.Off, UDim2.fromOffset(12, 354), UDim2.fromOffset(198, 40), function()
			actions.request("showArtifacts")
		end),
	}, { Parent = content })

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
		text(slot.Name, 13, Theme.Text, UDim2.fromOffset(54, 10), UDim2.fromOffset(60, 16), { Font = Theme.Bold, Parent = button })
		text(if worn then "+" .. Theme.percent(Formulas.artifactValue(worn)) else "Empty", 12, if worn then Theme.Gold else Theme.Muted, UDim2.fromOffset(54, 28), UDim2.fromOffset(60, 16), { Font = Theme.Bold, Parent = button })
	end

	local slot = Formulas.getArtifactSlot(slotName)
	local worn, look = mine.worn[slotName], mine.look[slotName]
	text(string.format("%ss add %s.", slot.Name, slot.Text), 13, Theme.Muted, UDim2.fromOffset(LEFT, 64), UDim2.fromOffset(480, 18), { Parent = content })
	local place = 0
	for _, artifact in GameConfig.Artifacts do
		if artifact.Slot == slotName then
			local found = mine.owned[artifact.Id] == true
			local color = Theme.rarityColor(artifact.Rarity)
			local cell = frame(Theme.Row, UDim2.fromOffset(LEFT + place * 98, 88), UDim2.fromOffset(92, 232), {
				Theme.corner(12),
				Theme.stroke(if worn == artifact.Id then Theme.Gold else color, if worn == artifact.Id then 3 else 1.5, 0.3),
				Theme.artifactPicture(artifact.Id, UDim2.fromOffset(8, 8), UDim2.fromOffset(76, 76), found),
				text(if found then artifact.Name else "Not found yet", 11, if found then color:Lerp(Theme.Text, 0.35) else Theme.Muted, UDim2.fromOffset(4, 90), UDim2.fromOffset(84, 40), { Font = Theme.Bold, TextXAlignment = CENTER, TextWrapped = true }),
				text("+" .. Theme.percent(Formulas.artifactValue(artifact.Id)), 15, if found then Theme.Gold else Theme.Muted, UDim2.fromOffset(4, 134), UDim2.fromOffset(84, 20), { Font = Theme.Black, TextXAlignment = CENTER }),
			}, { Name = artifact.Id, Parent = content })
			if found then
				Theme.button(if worn == artifact.Id then "Take off" else "Wear", if worn == artifact.Id then Theme.Off else Theme.Good, UDim2.fromOffset(8, 160), UDim2.fromOffset(76, 30), function()
					actions.request("wearArtifact", artifact.Id)
				end).Parent = cell
				Theme.button(if look == artifact.Id then "Look ✓" else "Look", if look == artifact.Id then Theme.Accent else Theme.Off, UDim2.fromOffset(8, 195), UDim2.fromOffset(76, 30), function()
					actions.request("artifactLook", { slot = slotName, id = if look ~= artifact.Id then artifact.Id else nil })
				end).Parent = cell
			end
			place += 1
		end
	end

	local shown = if look == "None" then "nothing" elseif look then Formulas.getArtifact(look).Name elseif worn then Formulas.getArtifact(worn).Name else "nothing"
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
