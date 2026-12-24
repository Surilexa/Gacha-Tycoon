-- A question over the open menu, with one button that does it and one that does not.
local Theme = require(script.Parent.Theme)
local make, text, frame = Theme.make, Theme.text, Theme.frame

local CENTER = Enum.TextXAlignment.Center

local Confirm = {}
local cover

function Confirm.start(holder)
	-- Covers the menu, so a press beside the question only closes it.
	cover = make("TextButton", {
		Name = "Confirm",
		Quiet = true,
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Theme.Night,
		BackgroundTransparency = 0.35,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		ZIndex = 9,
		Parent = holder,
	}, { Theme.corner(18) })
	cover.Activated:Connect(Confirm.close)
end

function Confirm.close()
	cover.Visible = false
	Theme.clear(cover)
end

-- question is { title, detail, pictures = things to show side by side, each 64 pixels, yes = the word on the button,
-- run = what it does }.
function Confirm.ask(question)
	Confirm.close()
	local pictures = make("Frame", { Name = "Pictures", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 0, 64) })
	local wide = #question.pictures * 64 + (#question.pictures - 1) * 44
	for index, picture in question.pictures do
		local x = -wide / 2 + (index - 1) * 108
		picture.Position = UDim2.new(0.5, x, 0, 0)
		picture.Parent = pictures
		if index > 1 then
			text("›", 34, Theme.Gold, UDim2.new(0.5, x - 44, 0, 10), UDim2.fromOffset(44, 40), { Font = Theme.Black, TextXAlignment = CENTER, Parent = pictures })
		end
	end
	local yes = Theme.button(question.yes, Theme.Good, UDim2.new(0.5, 6, 1, -54), UDim2.new(0.5, -24, 0, 40), function()
		Confirm.close()
		question.run()
	end)
	yes.Name = "Yes"
	local no = Theme.button("Cancel", Theme.Off, UDim2.new(0, 18, 1, -54), UDim2.new(0.5, -24, 0, 40), Confirm.close)
	no.Name = "No"
	local card = frame(Theme.Panel, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(430, 236), {
		Theme.corner(18),
		Theme.stroke(Theme.Gold, 2),
		text(question.title, 18, Theme.Text, UDim2.fromOffset(14, 14), UDim2.new(1, -28, 0, 24), { Name = "Title", Font = Theme.Black, TextXAlignment = CENTER }),
		pictures,
		text(question.detail, 13, Theme.Text, UDim2.fromOffset(20, 122), UDim2.new(1, -40, 0, 52), { Name = "Detail", TextXAlignment = CENTER, TextWrapped = true }),
		yes,
		no,
	}, { Name = "Card", AnchorPoint = Vector2.new(0.5, 0.5), Active = true })
	card.Parent = cover
	cover.Visible = true
end

return Confirm
