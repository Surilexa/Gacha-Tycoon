-- How fast fights run where the player is (see GameConfig.Speed). What belongs to a fight is drawn at this pace, so it stays in
-- step with the server. Walking, menus and coins always run at full speed.
local Players = game:GetService("Players")

local Pace = {}

-- 1 is full speed.
function Pace.share()
	return Players.LocalPlayer:GetAttribute("Pace") or 1
end

-- Like task.delay, with seconds of the fight.
function Pace.delay(seconds, run, ...)
	return task.delay(seconds / Pace.share(), run, ...)
end

return Pace
