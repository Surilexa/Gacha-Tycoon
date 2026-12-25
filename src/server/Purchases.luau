-- Robux purchases of roll tickets, dust and the season pass, and the regional rules for paid random items.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")

local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)
local Profiles = require(script.Parent.Profiles)
local Seasons = require(script.Parent.Seasons)

local MAX_RECEIPTS = 200

local Purchases = {}
local ticketsByProduct = {}
for _, product in GameConfig.TicketProducts do
	if product.ProductId ~= 0 then
		ticketsByProduct[product.ProductId] = product.Tickets
	end
end

local dustByProduct = {}
for _, product in GameConfig.DustProducts do
	if product.ProductId ~= 0 then
		dustByProduct[product.ProductId] = product.Dust
	end
end

local seasonProducts = {}
for _, season in GameConfig.Seasons do
	if season.ProductId ~= 0 then
		seasonProducts[season.ProductId] = true
	end
end

-- Paid rolls stay off unless Roblox says this player may use them.
function Purchases.checkPolicy(player)
	local ok, policy = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	player:SetAttribute("PaidRollsAllowed", ok and policy.ArePaidRandomItemsRestricted == false)
end

-- onGranted(player, dust, pass) runs after each purchase. dust is how much was bought, and pass is true for the season pass.
function Purchases.start(onGranted)
	MarketplaceService.ProcessReceipt = function(receipt)
		local notYet = Enum.ProductPurchaseDecision.NotProcessedYet
		local tickets, dust, pass = ticketsByProduct[receipt.ProductId], dustByProduct[receipt.ProductId], seasonProducts[receipt.ProductId]
		local player = Players:GetPlayerByUserId(receipt.PlayerId)
		local profile = player and Profiles.get(player)
		if not (tickets or dust or pass) or not profile then
			return notYet
		end
		local data = profile.data
		if not table.find(data.receipts, receipt.PurchaseId) then
			data.tickets += tickets or 0
			data.boughtDust += dust or 0
			if pass then
				Seasons.renew(data)
				data.season.bought = true
			end
			table.insert(data.receipts, receipt.PurchaseId)
			if #data.receipts > MAX_RECEIPTS then
				table.remove(data.receipts, 1)
			end
			onGranted(player, dust, pass)
		end
		-- Only tell Roblox the purchase is done once it is saved. A retry cannot grant them twice.
		return if Profiles.save(profile, false) then Enum.ProductPurchaseDecision.PurchaseGranted else notYet
	end
end

return Purchases
