-- Beats the wings that players wear, only on this screen. Each wing hangs on one unseen block (see ArtifactModels.dress).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local FAR = 120 -- studs from the camera

local Wings = {}
local JUMP = 25 -- a longer way than this in one frame is a teleport, not walking
local beats = {} -- [player] = { turn = how far through a beat they are, at = where they were, speed }

local function step(delta)
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local folder = root and character:FindFirstChild("Artifacts")
		if folder and folder:FindFirstChild("LeftWing") and (root.Position - eye).Magnitude < FAR then
			local beat = beats[player] or { turn = 0, at = root.Position, speed = 0 }
			beats[player] = beat
			-- Quicker while they move, changing smoothly.
			local way = (root.Position - beat.at).Magnitude
			local moving = if way > JUMP then 0 else math.min(way / math.max(delta, 1 / 240) / 16, 1.5)
			beat.speed += (moving - beat.speed) * math.min(delta * 5, 1)
			beat.at = root.Position
			beat.turn = (beat.turn + delta * (1.6 + beat.speed * 4)) % (2 * math.pi)
			local turn = math.sin(beat.turn) * (0.1 + beat.speed * 0.12)
			for name, side in { LeftWing = -1, RightWing = 1 } do
				local wing = folder:FindFirstChild(name)
				local weld = wing and wing:FindFirstChildOfClass("Weld")
				-- Always counted from the place it was made for, never from where the last beat left it.
				local rest = wing and wing:GetAttribute("Rest")
				if weld and rest then
					weld.C0 = rest * CFrame.Angles(0, side * turn, 0)
				end
			end
		end
	end
end

function Wings.start()
	Players.PlayerRemoving:Connect(function(player)
		beats[player] = nil
	end)
	RunService.RenderStepped:Connect(step)
end

return Wings
