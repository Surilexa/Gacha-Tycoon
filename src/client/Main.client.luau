local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Arena = require(script.Parent.Arena)
local Coins = require(script.Parent.Coins)
local Creatures = require(script.Parent.Creatures)
local DamageChart = require(script.Parent.DamageChart)
local Effects = require(script.Parent.Effects)
local Followers = require(script.Parent.Followers)
local Interface = require(script.Parent.Interface)
local Footsteps = require(script.Parent.Footsteps)
local Sounds = require(script.Parent.Sounds)
local Target = require(script.Parent.Target)
local Titles = require(script.Parent.Titles)
local Sway = require(script.Parent.Sway)
local Wings = require(script.Parent.Wings)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local actionRemote = remotes:WaitForChild("Action")
local stateRemote = remotes:WaitForChild("State")
local dropRemote = remotes:WaitForChild("Drop")
local newsRemote = remotes:WaitForChild("News")

-- Roblox's player list sits where the menu icons are.
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)

Sounds.start()
Footsteps.start()
Effects.start(remotes:WaitForChild("Hits"))
Interface.start(function(name, argument)
	return actionRemote:InvokeServer(name, argument)
end, remotes)
Arena.start(Interface.enterPortal, Interface.enterZone)
Creatures.start()
Target.start()
Wings.start()
Sway.start()
Titles.start()
Followers.start(remotes)
Coins.start(dropRemote, Followers.collectorPosition)

newsRemote.OnClientEvent:Connect(Interface.news)
remotes:WaitForChild("Damage").OnClientEvent:Connect(DamageChart.update)

stateRemote.OnClientEvent:Connect(function(state)
	Arena.update(state)
	Interface.render(state)
end)

-- The server ignores this until the player's data has loaded, so ask again if needed.
while not actionRemote:InvokeServer("ready") do
	task.wait(1)
end
