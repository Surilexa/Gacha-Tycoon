-- Owns the screen: the HUD, the toast, and one window that shows a menu or a companion.
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")
local SocialService = game:GetService("SocialService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Achievements = require(Shared.Achievements)
local Formulas = require(Shared.Formulas)
local Guide = require(Shared.Guide)
local Banner = require(script.Parent.Banner)
local Coach = require(script.Parent.Coach)
local CompanionWindow = require(script.Parent.CompanionWindow)
local Confirm = require(script.Parent.Confirm)
local DamageChart = require(script.Parent.DamageChart)
local Effects = require(script.Parent.Effects)
local Forge = require(script.Parent.Forge)
local GachaScreen = require(script.Parent.GachaScreen)
local Glyphs = require(script.Parent.Glyphs)
local Hud = require(script.Parent.Hud)
local Loot = require(script.Parent.Loot)
local Notices = require(script.Parent.Notices)
local OutfitScreen = require(script.Parent.OutfitScreen)
local ProfileScreen = require(script.Parent.ProfileScreen)
local RewardsScreen = require(script.Parent.RewardsScreen)
local Reveal = require(script.Parent.Reveal)
local Scroll = require(script.Parent.Scroll)
local ShopScreen = require(script.Parent.ShopScreen)
local Sounds = require(script.Parent.Sounds)
local Theme = require(script.Parent.Theme)
local Viewer = require(script.Parent.Viewer)
local make, text = Theme.make, Theme.text

local player = Players.LocalPlayer
local WINDOW_SIZE = Vector2.new(752, 476)
local HUD_WIDTH = 292 -- the card with the tips and its margins, the widest piece on the left, before scaling
local ZONES_LISTED = 30 -- the newest zones are listed one by one, the older ones fold out in blocks of ZONE_BLOCK
local ZONE_BLOCK = 50
-- Everything that is paid for makes the same sound. Rolls have their own.
local PURCHASES = { train = true, trainTeam = true, buyUpgrade = true, buyPet = true, buySlot = true, buyMagnet = true, unlockZone = true, unlockBest = true, buyPerk = true, buyAccessory = true, buySet = true }
-- Choices that make a small sound once the server has agreed.
local CHOICES = { autoEquip = true, takeOffAll = true, clearTeam = true, equipBest = true, borrow = true, acceptInvite = true, invite = true, wearAccessory = true, wearNothing = true, wearSet = true, title = true, pickHero = true, useItem = true }

local Interface = {}
local actions = {}
local state
local callServer
local toast, window, windowStroke, windowTitle, content, windowPop, windowScale, devButton
local list
local openMenu, openCompanion
local openInfo -- the hero whose info covers that window, or nil
local infoReturn -- where the lists of the window under it were scrolled
local redrawLater = false -- whether a redraw waits for a list to stop moving
local resetArmed, rebirthArmed = false, false
local welcomed = false -- whether the login rewards had their chance to open by themselves
local borrowList, borrowAsked, borrowFrom -- the friends list, whether it was asked for, and whose heroes are unfolded
local HEADER = 108 -- the height of what stays above the companions
local rosterSort = "DPS" -- or "Rarity" or "Stars"
local rosterOrder = {} -- [companion id] = place in the list, kept while it is open so rows never jump under the mouse
local toastId = 0
local zoneBlock, zoneTyped, typing = nil, "", false -- the block of older zones that is unfolded, and the zone number being typed

-- Rebuilding a menu under the mouse would swallow clicks, so earning cash only runs these small
-- updates. The menu itself is rebuilt when something else changes.
local liveUpdates = {}
local function live(update)
	table.insert(liveUpdates, update)
	update(state.cash)
end

-- A short message at the top. A newer one takes its place. What was found is shown by Loot instead, which keeps every piece.
function Interface.toast(message)
	toastId += 1
	local id = toastId
	toast.Text = message
	toast.Visible = true
	task.delay(4, function()
		if id == toastId then
			toast.Visible = false
		end
	end)
end

function actions.request(name, argument, onSuccess)
	local ok, result = callServer(name, argument)
	if not ok then
		Interface.toast(result or "Something went wrong.")
		Sounds.play("Deny")
		return
	end
	if PURCHASES[name] then
		Sounds.play("Buy")
	elseif CHOICES[name] then
		Sounds.play("Confirm")
	end
	if onSuccess then
		onSuccess(result)
	end
end

local function request(...)
	local arguments = table.pack(...)
	return function()
		actions.request(table.unpack(arguments, 1, arguments.n))
	end
end

function actions.autoEquip()
	actions.request("autoEquip", nil, function()
		Interface.toast("Your team is wearing its best gear.")
	end)
end

-- Levels for the whole team, spread evenly, in the steps picked in the Companions menu.
function actions.trainTeam()
	actions.request("trainTeam", Theme.picked.level, function(result)
		Interface.toast(string.format("+%d levels, spread over your team.", result.count) .. (if #result.learned > 0 then " Unlocked " .. table.concat(result.learned, ", ") .. "!" else ""))
	end)
end

-- The best gear for one hero that no other hero wears.
function actions.equipBest(id)
	local name = Formulas.getCompanion(id).Name
	actions.request("equipBest", id, function(better)
		Interface.toast(if better then name .. " is wearing the best free gear." else name .. " already wears the best gear that is free.")
	end)
end

-- Asks before a piece moves from the hero who wears it to another one.
function actions.moveGear(gearId, fromId, toId)
	local from, to = Formulas.getCompanion(fromId).Name, Formulas.getCompanion(toId).Name
	local size = UDim2.fromOffset(64, 64)
	Confirm.ask({
		title = "Take it off " .. from .. "?",
		detail = string.format("%s is wearing your %s (%s). Do you want to move it to %s?", from, Formulas.getGear(gearId).Name, Formulas.gearText(gearId, Formulas.gearStars(state, gearId)), to),
		pictures = {
			Theme.portrait(fromId, UDim2.new(), size, Formulas.rarity(fromId, Formulas.owned(state, fromId))),
			Theme.picture(gearId, UDim2.new(), 64),
			Theme.portrait(toId, UDim2.new(), size, Formulas.rarity(toId, Formulas.owned(state, toId))),
		},
		yes = "Move to " .. to,
		run = function()
			actions.request("wear", { companion = toId, gear = gearId, from = fromId }, function()
				Sounds.play("Confirm")
			end)
		end,
	})
end

function actions.toggleAttack()
	actions.request("hold", nil, function()
		Interface.toast(if state.settings.hold then "Auto-attack off. Click a monster to attack it." else "Auto-attack on.")
	end)
end

function actions.setSpeed(speed)
	actions.request("speed", speed, function(real)
		Interface.toast(if real < speed then string.format("You picked %gx. This zone runs at %gx, because someone in your group picked that.", speed, real) else string.format("Fights run at %gx now.", speed))
	end)
end

function actions.levelUp(id, levels)
	actions.request("train", { id = id, levels = levels }, function(ability)
		if ability then
			Interface.toast(Formulas.getCompanion(id).Name .. " learned " .. ability .. "!")
			Effects.atPlayer("LevelUp")
			Sounds.play("Learn")
		end
	end)
end

function actions.evolve(id)
	actions.request("evolve", id, function(rarity)
		Interface.toast(string.format("%s evolved! Now %s.", Formulas.getCompanion(id).Name, rarity))
		Effects.atPlayer("LevelUp")
		Sounds.play("Learn")
	end)
end

function actions.openProfile(userId)
	actions.openMenu("Profile")
	if userId ~= player.UserId then
		ProfileScreen.reset(userId)
		actions.redraw()
		task.spawn(function()
			actions.request("viewProfile", userId, function(card)
				ProfileScreen.receive(userId, card)
				if openMenu == "Profile" then
					actions.redraw()
				end
			end)
		end)
	end
end

local function row(order, height, children)
	return make("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, -12, 0, height),
		BackgroundColor3 = Theme.Row,
		BorderSizePixel = 0,
		Parent = list,
	}, { Theme.corner(12), table.unpack(children) })
end

local function note(order, message)
	row(order, 32, { text(message, 13, Theme.Muted, UDim2.fromOffset(14, 0), UDim2.new(1, -28, 1, 0)) })
end

-- A title, a line of detail and one button. With a cost, the button lights up once it is affordable.
-- userId adds a second button that opens that player's profile.
local function actionRow(order, title, detail, color, label, enabled, onClick, cost, userId)
	local action = Theme.button(label, Theme.Good, UDim2.new(1, -154, 0.5, -19), UDim2.fromOffset(142, 38), onClick)
	row(order, 62, {
		text(title, 16, color, UDim2.fromOffset(14, 9), UDim2.new(1, -180, 0, 20), { Font = Theme.Bold }),
		text(detail, 13, Theme.Muted, UDim2.fromOffset(14, 33), UDim2.new(1, if userId then -280 else -180, 0, 18), { RichText = detail:find("<font") ~= nil }),
		action,
		if userId then Theme.button("Profile", Theme.Accent, UDim2.new(1, -252, 0.5, -19), UDim2.fromOffset(90, 38), function()
			actions.openProfile(userId)
		end) else nil,
	})
	live(function(cash)
		action.BackgroundColor3 = if enabled and cash >= (cost or 0) then Theme.Good else Theme.Off
	end)
	return action
end

local function ticketText(count)
	return if count == 1 then "1 ticket" else count .. " tickets"
end

local menus = {}

-- Every tip there is, under the name of its menu.
function menus.Guide()
	for index, name in Guide.Order do
		local tips = Guide.Tips[name]
		local children = { text(tips[1], 16, Theme.Gold, UDim2.fromOffset(14, 8), UDim2.new(1, -28, 0, 20), { Font = Theme.Bold }) }
		for line, tip in tips[2] do
			table.insert(children, text("•  " .. tip, 13, Theme.Text, UDim2.fromOffset(14, 12 + line * 20), UDim2.new(1, -28, 0, 18)))
		end
		row(index, 40 + #tips[2] * 20, children).Name = "Tips" .. name
	end
end

-- What a companion is closest to: its next ability, or else its next star.
local function nextGoal(id, owned)
	for _, index in Formulas.abilityOrder(id) do
		local level = Formulas.abilityLevel(id, index)
		if owned.level < level then
			return string.format("Learns %s at level %d", Formulas.abilities(id)[index].Name, level)
		end
	end
	local copies = Formulas.copiesToNextStar(owned.dupes)
	if copies then
		return string.format("Next star in %d %s", copies, if copies == 1 then "copy" else "copies")
	end
	local cost, rarity = Formulas.evolution(id, owned)
	return if cost then string.format("Can evolve to %s: %s / %s essence", rarity, Formulas.short(state.essence), Formulas.short(cost)) else "Every ability and star unlocked"
end

function menus.Companions()
	local ids = {}
	for id in state.companions do
		table.insert(ids, id)
	end
	for _, id in state.equipped do
		if not state.companions[id] then
			table.insert(ids, id) -- borrowed
		end
	end
	-- The team first, in slot order, then everyone else from highest to lowest in what was picked, and by DPS where that is equal.
	local function value(id)
		local owned = Formulas.owned(state, id)
		return if rosterSort == "Rarity" then Formulas.rank(Formulas.rarity(id, owned)) elseif rosterSort == "Stars" then Formulas.stars(owned.dupes) else 0
	end
	local bench = #GameConfig.Slots + 1
	table.sort(ids, function(a, b)
		local slotA, slotB = table.find(state.equipped, a) or bench, table.find(state.equipped, b) or bench
		if slotA ~= slotB then
			return slotA < slotB
		end
		if rosterOrder[a] and rosterOrder[b] then
			return rosterOrder[a] < rosterOrder[b]
		end
		if value(a) ~= value(b) then
			return value(a) > value(b)
		end
		local first = Formulas.companionDps(a, Formulas.owned(state, a), state)
		local second = Formulas.companionDps(b, Formulas.owned(state, b), state)
		return if first == second then a < b else first > second
	end)
	for index, id in ids do
		rosterOrder[id] = index
	end
	-- Above the list, so it stays in sight while the list scrolls.
	list.Position, list.Size = UDim2.fromOffset(0, HEADER + 8), UDim2.new(1, 0, 1, -HEADER - 8)
	local header = Theme.frame(Theme.Row, UDim2.new(), UDim2.new(1, -12, 0, HEADER), {
		Theme.corner(12),
		text(Formulas.short(state.essence) .. " essence", 16, Color3.fromRGB(150, 240, 180), UDim2.fromOffset(14, 6), UDim2.fromOffset(170, 28), { Name = "Essence", Font = Theme.Black }),
		text("Evolves 5 star heroes", 12, Theme.Muted, UDim2.fromOffset(186, 6), UDim2.new(1, -546, 0, 28)),
		text("Levels per press", 12, Theme.Text, UDim2.new(1, -354, 0, 6), UDim2.fromOffset(110, 28), { Font = Theme.Bold, TextXAlignment = Enum.TextXAlignment.Right }),
		Theme.steps("level", UDim2.new(1, -236, 0, 6), UDim2.fromOffset(226, 28), function()
			actions.redraw()
		end),
		text(string.format("Team %d of %d", #state.equipped, state.slots), 13, Theme.Muted, UDim2.fromOffset(14, 40), UDim2.fromOffset(90, 28)),
		Theme.button("Clear team", if #state.equipped > 0 then Theme.Danger else Theme.Off, UDim2.fromOffset(106, 40), UDim2.fromOffset(104, 28), request("clearTeam")),
		text("Levels your lowest hero first", 12, Theme.Muted, UDim2.fromOffset(222, 74), UDim2.new(1, -396, 0, 28)),
		text("Sort by", 12, Theme.Text, UDim2.new(1, -354, 0, 40), UDim2.fromOffset(110, 28), { Font = Theme.Bold, TextXAlignment = Enum.TextXAlignment.Right }),
	}, { Name = "Header", Parent = content })
	local even = Theme.button("", Theme.Good, UDim2.fromOffset(12, 74), UDim2.fromOffset(200, 28), actions.trainTeam)
	even.Name, even.Label.TextSize, even.Parent = "TrainTeam", 12, header
	live(function(cash)
		local _, count, cost = Formulas.affordTeam(state, Theme.picked.level, cash)
		even.BackgroundColor3 = if count > 0 then Theme.Good else Theme.Off
		even.Label.Text = if count > 0 then string.format("Level evenly  +%d  $%s", count, Formulas.short(cost)) else "Level evenly"
	end)
	local summon = Theme.button("Summon heroes  ›", Theme.Accent, UDim2.new(1, -162, 0, 74), UDim2.fromOffset(152, 28), function()
		GachaScreen.banner = "companion"
		actions.openMenu("Gacha")
	end)
	summon.Name, summon.Label.TextSize, summon.Parent = "Summon", 12, header
	for index, name in { "DPS", "Rarity", "Stars" } do
		local button = Theme.button(name, if rosterSort == name then Theme.Good else Theme.Off, UDim2.new(1, -234 + (index - 1) * 75, 0, 40), UDim2.fromOffset(71, 28), function()
			rosterSort = name
			table.clear(rosterOrder)
			actions.redraw(true)
		end)
		button.Name = "Sort" .. name
		button.Label.TextSize = 12
		button.Parent = header
	end
	if #ids > #state.equipped then
		note(#state.equipped * 2 + 1, "Not on your team")
	end
	for index, id in ids do
		local owned, companion = Formulas.owned(state, id), Formulas.getCompanion(id)
		local inTeam = table.find(state.equipped, id) ~= nil
		local detail = string.format("%s    Lv. %d    DPS %s", Theme.className(companion), owned.level, Formulas.short(Formulas.companionDps(id, owned, state)))
		row(index * 2, 76, {
			Theme.infoPortrait(id, UDim2.fromOffset(10, 11), 54, Formulas.rarity(id, owned), function()
				actions.heroInfo(id)
			end),
			Theme.rarityText(Formulas.rarity(id, owned), text(companion.Name, 16, Theme.Text, UDim2.fromOffset(76, 8), UDim2.fromOffset(150, 20), { Font = Theme.Bold })),
			text(Theme.stars(Formulas.stars(owned.dupes)), 15, Theme.Gold, UDim2.fromOffset(230, 8), UDim2.fromOffset(96, 20)),
			text(detail, 13, Theme.Text, UDim2.fromOffset(76, 30), UDim2.new(1, -424, 0, 18)),
			text(if owned.from then "Borrowed from " .. owned.from else nextGoal(id, owned), 12, Theme.Muted, UDim2.fromOffset(76, 50), UDim2.new(1, -424, 0, 16)),
			Theme.button(if owned.from then "View" else "Gear", Theme.Accent, UDim2.new(1, -344, 0.5, -19), UDim2.fromOffset(80, 38), function()
				actions.openCompanion(id)
			end),
			if owned.from then Theme.button("Borrow another", Theme.Accent, UDim2.new(1, -258, 0.5, -19), UDim2.fromOffset(152, 38), function()
				actions.openMenu("Borrow")
			end) else Theme.levelButton(id, owned, UDim2.new(1, -258, 0.5, -19), UDim2.fromOffset(152, 38), live, function(levels)
				actions.levelUp(id, levels)
			end),
			Theme.button(if inTeam then "Remove" else "Add", if inTeam then Theme.Off else Theme.Accent, UDim2.new(1, -98, 0.5, -19), UDim2.fromOffset(88, 38), request("equip", id)),
		})
	end
end

-- These lay out the whole window themselves and hand back their scrolling list, if any.
local screens = { Gacha = GachaScreen, Forge = Forge, Outfit = OutfitScreen, Profile = ProfileScreen, Shop = ShopScreen, Pets = { draw = ShopScreen.drawPets }, Rewards = RewardsScreen }

-- A step of something in the Upgrades menu: how far it is, what the next level gives, and the zone it needs.
local function upgradeRow(order, name, level, most, detail, step, cost, onClick)
	local open = Formulas.reachedZone(state, step)
	return actionRow(order, string.format("%s   %d / %d", name, level, most), "Next: " .. detail, Theme.Text,
		if open then "$" .. Formulas.short(cost) else "🔒 Zone " .. step.Zone, open, onClick, cost)
end

function menus.Upgrades()
	-- The player's own level, what it has given the party so far, and what comes next.
	local bonus = Formulas.levelBonuses(state.level)
	local have = { string.format("x%.2f attack", bonus.Attack * (1 + GameConfig.DamagePerPlayerLevel * (state.level - 1))) }
	for _, stat in { "Crit", "CritDamage", "Speed", "Cooldown" } do
		if bonus[stat] > 0 then
			table.insert(have, string.format("%s%d%% %s", if stat == "Cooldown" then "-" else "+", bonus[stat] * 100 + 0.5, GameConfig.GearStats[stat]))
		end
	end
	local ahead, level = {}, state.level
	for _ = 1, 4 do
		local at, what = Formulas.nextLevelBonus(level)
		table.insert(ahead, string.format("Level %d: %s", at, what))
		level = at
	end
	local needed = Formulas.xpToNext(state.level)
	row(0, 112, {
		Theme.levelBadge(state.level, UDim2.fromOffset(12, 14), 44),
		text("Your level makes the whole party stronger", 16, Theme.Gold, UDim2.fromOffset(70, 8), UDim2.new(1, -84, 0, 20), { Font = Theme.Bold }),
		text("So far: " .. table.concat(have, ", "), 13, Theme.Text, UDim2.fromOffset(70, 30), UDim2.new(1, -84, 0, 18)),
		Theme.frame(Theme.Night, UDim2.fromOffset(70, 53), UDim2.new(1, -84, 0, 8), {
			Theme.round(),
			Theme.frame(Theme.Gold, UDim2.new(), UDim2.fromScale(math.clamp(state.xp / needed, 0, 1), 1), { Theme.round() }),
		}),
		text(table.concat(ahead, "     "), 12, Theme.Text, UDim2.fromOffset(14, 68), UDim2.new(1, -28, 0, 18), { Name = "Ahead", Font = Theme.Bold }),
		text("A rebirth resets your level, not the upgrades below.", 12, Theme.Muted, UDim2.fromOffset(14, 88), UDim2.new(1, -28, 0, 16)),
	}).Name = "PlayerLevel"
	local slot = GameConfig.Slots[state.slots + 1]
	if slot then
		upgradeRow(1, "Companion slot", state.slots, #GameConfig.Slots, "Room for one more hero in your team", slot, slot.Cost, request("buySlot")).Name = "BuySlot"
	else
		actionRow(1, "Companion slots", "You have all " .. state.slots, Theme.Text, "Max", false, request("buySlot"))
	end
	local magnet = GameConfig.MagnetPet[state.magnet + 1]
	if magnet then
		upgradeRow(2, "Vac pet", state.magnet, #GameConfig.MagnetPet, string.format("Fetches coins within %d studs%s, %g a second", magnet.Radius, if magnet.Behind then " behind and beside you" else " all around you", magnet.Rate), magnet, magnet.Cost, request("buyMagnet"))
	else
		-- Always about this one. A better one from the shop shows its own numbers there.
		local vac = GameConfig.MagnetPet[state.magnet]
		actionRow(2, string.format("Vac pet   %d / %d", state.magnet, #GameConfig.MagnetPet), string.format("Fetches coins within %d studs, %g a second", vac.Radius, vac.Rate), Theme.Text, "Better ones", true, function()
			actions.openMenu("Shop")
		end)
	end
	for index, upgrade in GameConfig.Upgrades do
		local level = state.upgrades[upgrade.Id] or 0
		local function says(at)
			local value = Formulas.upgrade(state, upgrade.Id, at)
			return string.format(upgrade.Text, if upgrade.Percent then value * 100 + 0.5 else value)
		end
		local step = upgrade.Levels[level + 1]
		if step then
			upgradeRow(2 + index, upgrade.Name, level, #upgrade.Levels, says(level + 1), step, step.Cost, request("buyUpgrade", upgrade.Id))
		else
			actionRow(2 + index, upgrade.Name, says(level), Theme.Text, "Max", false, request("buyUpgrade", upgrade.Id))
		end
	end
end

-- One row for everyone else in the group, with a way to their side. Returns how many there were.
local function groupRows(order)
	local count = 0
	for _, member in state.group.members do
		if member.id ~= player.UserId then
			local place = if not member.zone then "Loading" elseif member.zone == player:GetAttribute("Zone") then "In this zone" else "In Zone " .. member.zone
			actionRow(order + count, "👥  " .. member.name, place, Theme.Text, "Teleport", member.zone ~= nil, function()
				if member.zone then
					actions.request("teleport", member.id, function()
						Interface.toast("You are with " .. member.name .. ".")
					end)
				end
			end, nil, member.id)
			count += 1
		end
	end
	return count
end

-- The damage a zone asks for, coloured by how this team compares.
local function advice(index)
	local needed = Formulas.recommendedDps(index)
	return string.format('<font color="#%s"><b>Recommended DPS %s</b></font>', Theme.compare(Formulas.teamDps(state), needed):ToHex(), Formulas.short(needed))
end

-- Group members first, then the zone that suits the team, then the furthest zone the cash reaches, then the next zone, then every open one from the furthest back. Zones never end, so only the nearest are listed.
function menus.Zones()
	local here = player:GetAttribute("Zone")
	groupRows(-10)
	note(-2, "Your team's DPS: " .. Formulas.short(Formulas.teamDps(state)))
	local best = Formulas.recommendedZone(state)
	local ready = best == state.zone and best < GameConfig.MaxZone and Formulas.teamDps(state) >= Formulas.recommendedDps(best + 1)
	local why = advice(best) .. "   " .. (if ready then "Strong enough for the next zone too" elseif best == here then "You are here" else "The furthest your team can handle")
	local fits = actionRow(-1, "⭐  Best for your team: " .. Formulas.zone(best).Name, why, Theme.Good:Lerp(Theme.Text, 0.45), if best == here then "Here" else "Teleport", best ~= here, request("travel", best))
	fits.Name = "Recommended"
	fits.Parent.BackgroundColor3 = Theme.Good:Lerp(Theme.Row, 0.72)
	-- Buying and showing the furthest one follows the cash, so its words change by themselves.
	local furthest
	local jump = Theme.button("", Theme.Off, UDim2.new(1, -154, 0.5, -19), UDim2.fromOffset(142, 38), function()
		actions.request("unlockBest", nil, function(zone)
			Interface.toast("Welcome to " .. Formulas.zone(zone).Name .. "!")
		end)
	end)
	local detail = text("", 13, Theme.Muted, UDim2.fromOffset(14, 33), UDim2.new(1, -180, 0, 18), { RichText = true })
	row(0, 62, {
		text("⏩  Highest zone you can afford", 16, Theme.Gold, UDim2.fromOffset(14, 9), UDim2.new(1, -180, 0, 20), { Font = Theme.Bold }),
		detail,
		jump,
	}).Name = "Furthest"
	live(function(cash)
		local zone, cost = Formulas.affordZone(state.zone, if cash == math.huge then 0 else cash)
		if cash == math.huge then
			zone = math.min(state.zone + 100, GameConfig.MaxZone)
		end
		if zone ~= furthest then
			furthest = zone
			local any = zone > state.zone
			detail.Text = if any then string.format("%s, opening %d on the way.   %s", Formulas.zone(zone).Name, zone - state.zone, advice(zone)) else "Earn a little more for the next one"
			jump.BackgroundColor3 = if any then Theme.Good else Theme.Off
			jump.Label.Text = if any then "Go   $" .. Formulas.short(cost) else "Not yet"
		end
	end)
	local coming = Formulas.zone(state.zone + 1)
	if coming then
		local tier = Formulas.tierFor(state.zone + 1)
		local opens = tier > Formulas.tierFor(state.best)
		local detail = if opens then "Also opens gacha tier " .. tier .. " for good" else "Opens it for this run"
		detail = advice(state.zone + 1) .. "   " .. detail
		actionRow(1, string.format("%s   Lv. %d to %d", coming.Name, coming.MinLevel, coming.MaxLevel), detail, Theme.Gold, "$" .. Formulas.short(coming.UnlockCost), true, function()
			actions.request("unlockZone", nil, function()
				if opens then
					Interface.toast("Gacha tier " .. tier .. " is open: better odds for good!")
				end
			end)
		end, coming.UnlockCost).Name = "NextZone"
	end
	local function zoneRow(index)
		local zone = Formulas.zone(index)
		local title = string.format("%s   Lv. %d to %d", zone.Name, zone.MinLevel, zone.MaxLevel)
		local detail = advice(index) .. "   " .. (if index == here then "You are here" else "Boss Lv. " .. zone.MaxLevel + GameConfig.Boss.LevelsAboveZone .. ", " .. ticketText(Formulas.bossTickets(index, state)))
		actionRow(3 + 2 * (state.zone - index), title, detail, zone.Color:Lerp(Theme.Text, 0.4), if index == here then "Here" else "Travel", index ~= here, request("travel", index))
	end
	if state.zone > 10 then
		-- Straight to any zone by its number.
		local box = make("TextBox", {
			Name = "ZoneNumber", BackgroundColor3 = Theme.Night, Position = UDim2.new(1, -262, 0.5, -17), Size = UDim2.fromOffset(100, 34), ClearTextOnFocus = false,
			Font = Theme.Bold, TextSize = 16, TextColor3 = Theme.Text, PlaceholderText = "1 to " .. state.zone, PlaceholderColor3 = Theme.Muted, Text = zoneTyped,
		}, { Theme.corner(10), Theme.stroke(Theme.Line, 1.5) })
		local function go()
			local number = tonumber(box.Text)
			if number and number % 1 == 0 and number >= 1 and number <= state.zone then
				zoneTyped, box.Text = "", ""
				actions.request("travel", number)
			else
				Interface.toast("Type a zone from 1 to " .. state.zone .. ".")
			end
		end
		-- Nothing is rebuilt while the player types, or the box would vanish under the keyboard.
		box.Focused:Connect(function()
			typing = true
		end)
		box.FocusLost:Connect(function(enter)
			typing, zoneTyped = false, box.Text
			if enter then
				go()
			end
		end)
		row(2, 50, {
			text("🧭  Go to any zone you have opened", 15, Theme.Text, UDim2.fromOffset(14, 0), UDim2.new(1, -290, 1, 0), { Font = Theme.Bold }),
			box,
			Theme.button("Go", Theme.Good, UDim2.new(1, -154, 0.5, -17), UDim2.fromOffset(142, 34), go),
		}).Name = "GoTo"
	end
	local oldest = math.max(1, state.zone - ZONES_LISTED + 1)
	for index = state.zone, oldest, -1 do
		zoneRow(index)
	end
	-- Everything older, newest block first.
	local last = oldest - 1
	while last >= 1 do
		local first = (last - 1) // ZONE_BLOCK * ZONE_BLOCK + 1
		local open = zoneBlock == first
		local inside = here >= first and here <= last
		local fold = Theme.button(string.format("%s   Zones %d to %d%s", if open then "▾" else "▸", first, last, if inside then "   (you are here)" else ""), if open then Theme.Accent else Theme.Row, UDim2.new(), UDim2.new(1, -12, 0, 42), function()
			zoneBlock = if open then nil else first
			actions.redraw()
		end)
		fold.Name = "Zones" .. first
		fold.LayoutOrder = 2 + 2 * (state.zone - last) -- just before the first zone inside
		fold.Parent = list
		if open then
			for index = last, first, -1 do
				zoneRow(index)
			end
		end
		last = first - 1
	end
end

local function perkText(perk, level)
	local value = Formulas.perkValue(perk.Id, level)
	if perk.Factor then
		return "x" .. (if value < 100 then string.format("%.2f", value) else Formulas.short(value))
	end
	return if perk.Step >= 1 then "+" .. value else "+" .. Theme.percent(value)
end

function menus.Rebirth()
	local needed, coins = Formulas.rebirthZone(state), Formulas.rebirthCoins(state.zone)
	local ready = state.zone >= needed
	-- The prize is the biggest thing on the page.
	local button = Theme.button(if rebirthArmed then "Press to confirm" else "Rebirth", if not ready then Theme.Off elseif rebirthArmed then Theme.Danger else Theme.Good, UDim2.new(1, -216, 0, 62), UDim2.fromOffset(200, 58), function()
		if not ready then
			Interface.toast("Open Zone " .. needed .. " first.")
		elseif rebirthArmed then
			rebirthArmed = false
			actions.request("rebirth", nil, function(earned)
				Interface.toast("Reborn! You earned " .. Formulas.short(earned) .. " rebirth coins.")
				Effects.atPlayer("LevelUp")
				Sounds.play("Triumph")
			end)
		else
			rebirthArmed = true
			actions.redraw()
		end
	end)
	button.Label.TextSize = 20
	local prize = row(1, 136, {
		Theme.stroke(Theme.Gold, if ready then 2.5 else 1, if ready then 0 else 0.6),
		text(if ready then "REBIRTH NOW AND YOU GAIN" else string.format("OPEN ZONE %d TO REBIRTH FOR", needed), 13, if ready then Theme.Text else Theme.Muted, UDim2.fromOffset(18, 10), UDim2.fromOffset(400, 18), { Font = Theme.Black }),
		text("🌀 +" .. Formulas.short(if ready then coins else Formulas.rebirthCoins(needed)), 52, if ready then Theme.Gold else Theme.Muted, UDim2.fromOffset(16, 30), UDim2.fromOffset(460, 60), { Name = "Gain", Font = Theme.Black, TextStrokeTransparency = 0.4 }),
		text(if ready then string.format("rebirth coins.  Zone %d would give <font color=\"#%s\"><b>+%s</b></font>.", state.zone + 1, Theme.Gold:ToHex(), Formulas.short(Formulas.rebirthCoins(state.zone + 1))) else string.format("rebirth coins.  You are at Zone %d.", state.zone), 15, Theme.Text, UDim2.fromOffset(18, 98), UDim2.fromOffset(460, 22), { Name = "Next", RichText = true }),
		text("You have", 12, Theme.Muted, UDim2.new(1, -216, 0, 10), UDim2.fromOffset(200, 16), { TextXAlignment = Enum.TextXAlignment.Center }),
		text("🌀 " .. Formulas.short(state.coins), 20, Theme.Gold, UDim2.new(1, -216, 0, 28), UDim2.fromOffset(200, 26), { Name = "Coins", Font = Theme.Black, TextXAlignment = Enum.TextXAlignment.Center }),
		button,
	})
	prize.Name = "Prize"
	prize.BackgroundColor3 = if ready then Color3.fromRGB(74, 52, 96) else Theme.Row
	note(2, "Resets cash, zones, player level and hero levels. You keep upgrades, heroes, stars, gear and dust.")
	row(3, 40, {
		text("Rebirth upgrades are permanent", 13, Theme.Muted, UDim2.fromOffset(14, 0), UDim2.new(1, -430, 1, 0)),
		text("Levels per press", 12, Theme.Text, UDim2.new(1, -412, 0, 0), UDim2.new(0, 110, 1, 0), { Font = Theme.Bold, TextXAlignment = Enum.TextXAlignment.Right }),
		Theme.steps("perk", UDim2.new(1, -294, 0.5, -14), UDim2.fromOffset(284, 28), function()
			actions.redraw()
		end),
	})
	for index, perk in GameConfig.Perks do
		local level = state.perks[perk.Id] or 0
		local cost = Formulas.perkCost(perk.Id, level)
		-- As many levels as were picked, or fewer when the coins run out. Out of reach, show what the next one costs.
		local count, total = Formulas.affordPerk(perk.Id, level, Theme.picked.perk, state.coins)
		local gain = math.max(count, 1)
		local detail = perkText(perk, level) .. (if cost then "  >  " .. perkText(perk, level + gain) else "") .. "  " .. perk.Text
		local label = if not cost then "Max" else (if count > 0 then "+" .. count .. " Lv.  " else "") .. "🌀 " .. Formulas.short(if count > 0 then total else cost)
		actionRow(3 + index, string.format("%s  %s   Lv. %d", perk.Icon, perk.Name, level), detail, Theme.Text, label, count > 0, request("buyPerk", { id = perk.Id, levels = Theme.picked.perk }))
	end
end

function menus.Group()
	local group, order = state.group, 1
	local together = {}
	for _, invite in group.invites do
		order += 1
		actionRow(order, invite.name .. " invited you", "Joining takes you to their zone", Theme.Gold, "Join", true, request("acceptInvite", invite.id))
	end
	order += 1
	note(order, string.format("Your group: %d of %d. Fight together in the same zone. Rewards are split by damage dealt.", #group.members, GameConfig.Group.Size))
	for _, member in group.members do
		together[member.id] = true
	end
	order += 1 + groupRows(order + 1)
	actionRow(order, "Borrow a friend's hero", "Works while they are offline too", Theme.Gold, "Choose", true, function()
		actions.openMenu("Borrow")
	end)
	if #group.members > 1 then
		order += 1
		actionRow(order, "Leave the group", "You go back to a zone of your own", Theme.Danger, "Leave", true, request("leaveGroup"))
	end
	order += 1
	note(order, "Players in this server")
	local alone = true
	for _, other in Players:GetPlayers() do
		if not together[other.UserId] and other ~= player then
			alone = false
			order += 1
			actionRow(order, other.DisplayName, "Playing in their own zone", Theme.Text, "Invite", #group.members < GameConfig.Group.Size, function()
				actions.request("invite", other.UserId, function()
					Interface.toast("Invite sent to " .. other.DisplayName .. ".")
				end)
			end, nil, other.UserId)
		end
	end
	if alone then
		order += 1
		note(order, "Nobody else is here yet.")
	end
	order += 1
	actionRow(order, "Bring friends to this server", "Sends a Roblox invite.", Theme.Text, "Invite friends", true, function()
		-- Roblox refuses this in Studio and for players who may not send invites.
		local ok = pcall(SocialService.PromptGameInvite, SocialService, player)
		if not ok then
			Interface.toast("Roblox invites are not available right now.")
		end
	end)
end

-- Heroes of friends and group members. The list is asked for once each time the menu opens.
function menus.Borrow()
	note(1, "You can borrow heroes from friends' profiles. They keep their stars and gear, and are capped at your highest hero level.")
	if not borrowList then
		note(2, "Looking for friends who play...")
		if not borrowAsked then
			borrowAsked = true
			task.spawn(function()
				actions.request("friends", nil, function(friends)
					borrowList = friends
					if openMenu == "Borrow" then
						actions.redraw()
					end
				end)
			end)
		end
		return
	end
	if #borrowList == 0 then
		note(2, "None of your friends have played yet. Invite one from the Group menu.")
	end
	local highest = 1
	for _, owned in state.companions do
		highest = math.max(highest, owned.level)
	end
	for index, friend in borrowList do
		local order = index * 20
		local open = borrowFrom == friend.id
		actionRow(order, friend.name, string.format("%s   Level %d   %d %s to borrow", if friend.online then "🟢 Here now" else "Offline", friend.level, #friend.heroes, if #friend.heroes == 1 then "hero" else "heroes"),
			Theme.Text, if open then "Close" else "See heroes", true, function()
				borrowFrom = if open then nil else friend.id
				actions.redraw()
			end, nil, friend.id)
		for place, hero in if open then friend.heroes else {} do
			local companion, level = Formulas.getCompanion(hero.id), math.min(hero.level, highest)
			local pieces = 0
			for _ in hero.gear do
				pieces += 1
			end
			local helper = state.helper
			local borrowed = helper and helper.id == hero.id and helper.name == friend.name
			row(order + place, 60, {
				Theme.portrait(hero.id, UDim2.fromOffset(26, 8), UDim2.fromOffset(44, 44), Formulas.rarity(hero.id, hero)),
				Theme.rarityText(Formulas.rarity(hero.id, hero), text(companion.Name, 16, Theme.Text, UDim2.fromOffset(82, 9), UDim2.fromOffset(160, 20), { Font = Theme.Bold })),
				text(Theme.stars(Formulas.stars(hero.dupes)), 15, Theme.Gold, UDim2.fromOffset(246, 9), UDim2.fromOffset(100, 20)),
				text(string.format("%s    Lv. %d%s    %d of %d gear", Theme.className(companion), level, if level < hero.level then " (theirs " .. hero.level .. ")" else "", pieces, #GameConfig.GearSlots), 13, Theme.Muted, UDim2.fromOffset(82, 32), UDim2.new(1, -250, 0, 18)),
				Theme.button(if borrowed then "Send back" else "Borrow", if borrowed then Theme.Off else Theme.Good, UDim2.new(1, -154, 0.5, -19), UDim2.fromOffset(142, 38), function()
					if borrowed then
						actions.request("returnHero")
					else
						actions.request("borrow", { from = friend.id, id = hero.id }, function()
							Interface.toast(companion.Name .. " joins your team, thanks to " .. friend.name .. ".")
						end)
					end
				end),
			})
		end
	end
end

function menus.Dev()
	note(0, (if GameConfig.TestBuild then "Test build: everyone in this game has these tools. " else "Only you and testers see this. ") .. "Shop items last until you leave.")
	actionRow(1, "Infinite cash", if state.infiniteCash then "On: everything is free" else "Off", Theme.Gold, if state.infiniteCash then "Turn off" else "Turn on", true, request("devCash"))
	local lowest, copies = GameConfig.Training.MaxLevel, math.huge
	for _, id in state.equipped do
		lowest = math.min(lowest, Formulas.owned(state, id).level)
		copies = math.min(copies, Formulas.owned(state, id).dupes)
	end
	local stats = {
		{ "level", "Player level", state.level },
		{ "zone", "Zones open", state.zone },
		{ "slots", "Companion slots", state.slots },
		{ "magnet", "Vac pet", state.magnet },
		{ "training", "Team level (lowest)", if #state.equipped == 0 then "no team" else lowest },
		{ "copies", "Team extra copies (lowest)", if #state.equipped == 0 then "no team" else copies },
	}
	for index, stat in stats do
		local children = {
			text(stat[2], 16, Theme.Text, UDim2.fromOffset(14, 0), UDim2.new(1, -380, 1, 0), { Font = Theme.Bold }),
			text(tostring(stat[3]), 18, Theme.Gold, UDim2.new(1, -360, 0, 0), UDim2.new(0, 80, 1, 0), { Font = Theme.Black }),
		}
		for buttonIndex, step in { -10, 1, 10, 100 } do
			local label = if step > 0 then "+" .. step else tostring(step)
			table.insert(children, Theme.button(label, if step > 0 then Theme.Good else Theme.Off, UDim2.new(1, -272 + (buttonIndex - 1) * 66, 0.5, -17), UDim2.fromOffset(60, 34), request("devStat", { stat = stat[1], step = step })))
		end
		row(1 + index, 48, children)
	end
	actionRow(0, "Unlock everything", "All zones, slots, heroes at level 100, gear, outfits, pets and plenty to spend", Theme.Gold, "Unlock all", true, request("devEverything"))
	actionRow(10, "Heroes and gear", "Every companion, plus one more of every piece of gear", Theme.Text, "Give me all", true, request("devUnlockAll"))
	actionRow(11, "Roll tickets", "You have " .. state.tickets, Theme.Text, "Add 10", true, request("devTickets"))
	actionRow(12, "Login rewards", string.format("%d claimed. Makes the next day's reward ready now.", state.login.claimed), Theme.Text, "Skip a day", true, request("devLogin"))
	actionRow(12, "Dust", "You have " .. Formulas.short(state.dust), Theme.Text, "Add 1000", true, request("devDust"))
	actionRow(13, "Rebirth coins", "You have " .. Formulas.short(state.coins), Theme.Text, "Add more", true, request("devCoins"))
	actionRow(13, "Essence", "You have " .. Formulas.short(state.essence), Theme.Text, "Add 20K", true, request("devEssence"))
	actionRow(13, "Outfits", "Every outfit piece, so you can try the looks", Theme.Text, "Give me all", true, request("devOutfit"))
	actionRow(13, "Treasure chest", "Puts one in this zone now", Theme.Text, "Place it", true, request("devChest"))
	actionRow(1, "Ultimates without cooldown", if state.endlessUltimates then "On: use them again right away" else "Off", Theme.Gold, if state.endlessUltimates then "Turn off" else "Turn on", true, request("devUltimates"))
	actionRow(14, "Preview the Legendary animation", "Only plays the animation. You do not win anything.", Theme.Gold, "Play", true, function()
		Reveal.play({
			{ id = "c1" }, { id = "c2" }, { id = "u1" }, { id = "c3" }, { id = "r1" },
			{ id = "u2" }, { id = "c4" }, { id = "e1" }, { id = "u3" }, { id = "l1", new = true },
		})
	end)
	actionRow(15, "Preview the Ultimate animation", "Only plays the animation. You do not win anything.", Theme.Gold, "Play", true, function()
		Reveal.play({ { id = "r2" }, { id = "x1", new = true } })
	end)
	actionRow(15, "Preview the Mythic animation", "Only plays the animation. You do not win anything.", Theme.Gold, "Play", true, function()
		Reveal.play({ { id = "Ring_Rare" }, { id = "Weapon_Mythic", new = true } })
	end)
	actionRow(16, "Selector guarantee", "Puts the selector one roll away from the companion you picked", Theme.Text, "Almost there", true, request("devPity"))
	actionRow(17, "Reset my progress", "Back to a brand new player. This cannot be undone.", Theme.Danger, if resetArmed then "Press to confirm" else "Reset", true, function()
		if resetArmed then
			resetArmed = false
			actions.request("devReset")
		else
			resetArmed = true
			actions.redraw()
		end
	end)
end

-- Roblox draws its chat over everything, and the chat takes the clicks meant for what is under it. So it steps aside while
-- a menu or the roll animation is on screen.
local chatShown, revealing = true, false
local function updateChat()
	local show = not (window.Visible or revealing)
	if show ~= chatShown then
		chatShown = show
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, show)
	end
end

-- The info of one hero over the Companions menu or the gear window, with a way back to the same place there.
local function drawInfo()
	local ids = {}
	for id in state.companions do
		table.insert(ids, id)
	end
	for _, id in state.equipped do
		if not state.companions[id] then
			table.insert(ids, id) -- borrowed
		end
	end
	table.sort(ids, function(a, b)
		local first, second = rosterOrder[a] or math.huge, rosterOrder[b] or math.huge
		return if first == second then a < b else first < second
	end)
	list = GachaScreen.drawInfo(content, state, openInfo, ids, function(id)
		openInfo = id
		actions.redraw(true)
	end, function()
		openInfo = nil
		actions.redraw(true, infoReturn)
	end, function()
		local id = openInfo
		openInfo = nil
		if openCompanion == id then
			actions.redraw(true, infoReturn)
		else
			actions.openCompanion(id)
		end
	end)
	local color = Theme.rarityColor(Formulas.rarity(openInfo, Formulas.owned(state, openInfo)))
	windowTitle.Text, windowTitle.TextColor3 = Formulas.getCompanion(openInfo).Name .. "   ·   Info", color
	windowStroke.Color = Theme.Line
end

local function drawWindow()
	window.Visible = state ~= nil and (openMenu ~= nil or openCompanion ~= nil)
	updateChat()
	table.clear(liveUpdates)
	Theme.clear(content)
	list = nil
	if not window.Visible then
		return
	end
	if openInfo and Formulas.owned(state, openInfo) then
		return drawInfo()
	end
	openInfo = nil
	if openCompanion then
		if not Formulas.owned(state, openCompanion) then
			openCompanion = nil
			return drawWindow()
		end
		local title, color = CompanionWindow.draw(content, openCompanion, state, actions, live)
		windowTitle.Text, windowTitle.TextColor3 = title, color
		windowStroke.Color = Theme.Line
		return
	end
	windowTitle.Text = if openMenu == "Dev" then "Dev tools" elseif openMenu == "Borrow" then "Borrow a hero" elseif openMenu == "Pets" then "My pets" elseif openMenu == "Guide" then "Tips" elseif openMenu == "Profile" then ProfileScreen.title() else openMenu
	windowTitle.TextColor3 = if openMenu == "Gacha" then Theme.Gold else Theme.Text
	windowStroke.Color = if openMenu == "Gacha" then Theme.Gold else Theme.Line
	if screens[openMenu] then
		list = screens[openMenu].draw(content, state, actions, live)
	else
		list = Theme.list(content, UDim2.new(), UDim2.fromScale(1, 1))
		menus[openMenu]()
	end
end

-- Draws the window again. Its lists stay where they were scrolled, or go to the top, or to the given places.
local function draw(fromTop, places)
	places = places or (if fromTop then {} else Scroll.places())
	drawWindow()
	Scroll.restore(places)
end
actions.redraw = draw

-- For news from the server: a list that is being scrolled is left alone until it stops.
local function drawNews()
	if not Scroll.busy() then
		draw()
	elseif not redrawLater then
		redrawLater = true
		task.delay(0.3, function()
			redrawLater = false
			if not typing then
				drawNews()
			end
		end)
	end
end

function actions.heroInfo(id)
	infoReturn = Scroll.places()
	openInfo = id
	draw(true)
	Sounds.play("Open")
end

-- For answers that arrive late: only if that menu is still open.
function actions.redrawIf(menu)
	if openMenu == menu then
		draw()
	end
end

actions.toast = Interface.toast

-- Opens the shop at one of its tabs.
function actions.openShop(tab)
	ShopScreen.tab = tab
	if openMenu == "Shop" then
		actions.redraw()
	else
		actions.openMenu("Shop")
	end
end

-- Opens the Outfit menu at one place on the body.
function actions.openOutfit(slotName)
	OutfitScreen.open(slotName)
	actions.openMenu("Outfit")
end

local function show(menu, companion)
	openMenu, openCompanion, openInfo = menu, companion, nil
	-- Opening the screen a notification points to is what clears it.
	Notices.inspect(menu or companion)
	Hud.renderNotices()
	resetArmed, rebirthArmed = false, false
	zoneBlock, zoneTyped, typing = nil, "", false
	RewardsScreen.reset()
	borrowList, borrowAsked, borrowFrom = nil, false, nil
	table.clear(rosterOrder)
	GachaScreen.reset()
	Forge.reset()
	ProfileScreen.reset(nil)
	Confirm.close()
	Viewer.close()
	Coach.close()
	toast.Visible = false -- it would sit on the new window's title
	draw(true)
	-- The first look at each menu counts for an achievement.
	if menu and state and table.find(Achievements.Menus, menu) and not state.stats.menus[menu] then
		task.spawn(callServer, "visit", menu)
		-- New players get a short explanation with it.
		if Guide.step(state) and Guide.Tips[menu] then
			Coach.help(menu)
		end
	elseif companion and state and Guide.step(state) and not state.stats.menus.Gear then
		task.spawn(callServer, "visit", "Gear")
		Coach.help("Gear")
	end
	if window.Visible then
		Sounds.play("Open")
		windowPop.Scale = 0.94
		TweenService:Create(windowPop, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
end

function actions.openMenu(name, bannerName)
	GachaScreen.banner = bannerName or GachaScreen.banner
	show(if openMenu == name and not bannerName then nil else name, nil)
end

-- The tips about something that has no menu of its own, over the list of all tips.
function actions.explain(name)
	if openMenu ~= "Guide" then
		show("Guide", nil)
	end
	Coach.help(name)
end

function actions.openCompanion(id)
	show(nil, if openCompanion == id then nil else id)
end

function Interface.render(newState)
	local rebuilt = state == nil or newState.revision ~= state.revision
	if not state then
		Interface.toast(if newState.settings.hold then "Auto-attack is off. Press F or the Attack button to turn it on." else if Guide.step(newState) and newState.equipped[1] then "Welcome! " .. Formulas.getCompanion(newState.equipped[1]).Name .. " fights for you. Walk up to a monster." else "These heroes are yours. They fight once you walk around.")
	end
	if state and newState.level > state.level then
		local before, now = Formulas.levelBadge(state.level), Formulas.levelBadge(newState.level)
		-- The breakpoint that was passed last, if any.
		local reached = newState.level // GameConfig.PlayerBonuses.Every * GameConfig.PlayerBonuses.Every
		local _, gained = Formulas.nextLevelBonus(math.max(reached - 1, 0))
		Banner.level(newState.level, if now ~= before then now else nil, if reached > state.level then gained else nil)
		Effects.atPlayer("LevelUp")
		Sounds.play("LevelUp")
	end
	state = newState
	if state.infiniteCash then
		state.cash = math.huge
	end
	Hud.renderCash(state)
	Notices.update(state, rebuilt)
	for _, menu in Hud.reveal(state) do
		-- Not when they all appear at once, after the last step or when a player skips them.
		if Guide.step(state) then
			Notices.introduce(menu)
		end
	end
	DamageChart.reveal(state.best > 1 or Guide.step(state) == nil)
	Coach.update(state)
	-- Whatever is already open on screen counts as seen.
	Notices.inspect(openMenu or openCompanion)
	Hud.renderNotices()
	if rebuilt then
		devButton.Visible = state.dev
		Hud.render(state)
		if not typing then
			drawNews()
		end
		if not welcomed then
			welcomed = true
			-- Someone who comes back is shown the reward that is waiting. A new player gets to play first.
			local _, _, ready = Formulas.nextLogin(state.login, (Formulas.today()))
			if ready and state.login.claimed > 0 and not openMenu then
				actions.openMenu("Rewards")
			end
		end
	else
		for _, update in liveUpdates do
			update(state.cash)
		end
	end
end

-- A card for an outfit piece that is new to the player. It ends up in the Outfit button.
local function showLoot(id, title, detail)
	local item = Formulas.getAccessory(id)
	Loot.show({
		picture = function(position, pixels)
			return Theme.outfitPicture(id, position, UDim2.fromOffset(pixels, pixels))
		end,
		title = title,
		name = item.Name,
		detail = detail,
		color = Theme.rarityColor(item.Rarity),
		menu = "Outfit",
	})
end

-- Something worth shouting about: gear found (winner is then its new star, if any, and winnerId is true for the first copy ever), an outfit piece found (the dust for a repeat), a chest nearby, an achievement, an invite (id is then the user id), or a top prize won by someone else in the server.
-- The winner is left out because their own animation shows it.
function Interface.news(kind, id, winner, winnerId)
	if kind == "boss" then
		Interface.toast("👑 The " .. id .. " boss has appeared at the far end!")
		Sounds.play("Notify")
		return
	end
	if kind == "tickets" then
		-- id is how many, winner how many the player has now.
		Loot.show({
			picture = function(position, pixels)
				return Theme.frame(Theme.Night, position, UDim2.fromOffset(pixels, pixels), {
					Theme.corner(12),
					Glyphs.draw("Ticket", Theme.Gold, Theme.Night, UDim2.fromScale(0.12, 0.12), UDim2.fromScale(0.76, 0.76)),
				})
			end,
			title = "BOSS DEFEATED",
			name = "+" .. id .. (if id == 1 then " golden ticket" else " golden tickets"),
			detail = "You have " .. winner,
			color = Theme.Gold,
			menu = "Gacha",
		})
		Sounds.play("Notify")
		return
	end
	if kind == "guide" then
		local step = Guide.Steps[id]
		local reward = Guide.rewardText(step)
		Interface.toast(if id == #Guide.Steps then "You know the basics! Your next goals are on the card." else "Done: " .. step.Title .. (if reward ~= "" then "   +" .. reward else ""))
		Effects.atPlayer("LevelUp")
		Sounds.play("Learn")
		return
	end
	if kind == "bossReset" then
		Interface.toast("⏱ Time is up! The " .. id .. " is back at full health. Click it to try again.")
		Sounds.play("Deny")
		return
	elseif kind == "mission" then
		for _, mission in GameConfig.Missions.List do
			if mission.Id == id then
				Interface.toast(string.format("✓ %s: +%d season points.", mission.Text, GameConfig.SeasonPoints.Mission))
			end
		end
		Sounds.play("Notify")
		return
	elseif kind == "tier" then
		Interface.toast("Season tier " .. id .. " reached! Collect your reward in the shop.")
		Sounds.play("Learn")
		return
	elseif kind == "seasonPass" then
		Interface.toast("Thank you! The season pass is yours. Collect your rewards in the shop.")
		Effects.atPlayer("LevelUp")
		Sounds.play("Learn")
		return
	elseif kind == "dust" then
		Interface.toast("Thank you! +" .. Formulas.short(id) .. " dust for outfits.")
		Sounds.play("Learn")
		return
	elseif kind == "bought" then
		Interface.toast("Thank you! " .. Formulas.getShopItem(id).Name .. " is yours permanently.")
		Effects.atPlayer("LevelUp")
		Sounds.play("Learn")
		return
	end
	if kind == "invite" then
		Interface.toast(winner .. " invited you to their group. Open Group to join.")
		Sounds.play("Invite")
		return
	end
	if kind == "chest" then
		Interface.toast("🎁 A treasure chest appeared in this zone! Look for the golden beam.")
		Sounds.play("Notify")
		return
	elseif kind == "accessory" then
		local accessory = Formulas.getAccessory(id)
		Effects.atPlayer("Gear", Theme.rarityColor(accessory.Rarity))
		if winner then
			Interface.toast(string.format("Another %s: +%s dust.", accessory.Name, Formulas.short(winner)))
		else
			showLoot(id, "NEW OUTFIT PIECE", accessory.Rarity .. ", worn on: " .. Formulas.slotLabel(accessory.Slot):lower())
		end
		Sounds.play("Learn")
		return
	end
	if kind == "achievement" then
		-- winner is how many were earned at once.
		local title = Achievements.get(id).Title
		Interface.toast(if winner > 1 then string.format("🏆 %d achievements earned, including %s! See your profile.", winner, title) else string.format("🏆 %s! New title unlocked.", title))
		Effects.atPlayer("LevelUp")
		Sounds.play("Learn")
		return
	end
	local item = Formulas.getItem(id)
	if kind == "found" then
		Sounds.play("Notify")
		Effects.atPlayer("Gear", Theme.rarityColor(item.Rarity))
		if winnerId == true or winner then
			Loot.show({
				picture = function(position, pixels)
					return Theme.picture(id, position, pixels)
				end,
				title = if winner then "NOW " .. string.rep("★", winner) else "NEW GEAR",
				name = item.Name,
				detail = Formulas.gearText(id, winner or Formulas.gearStars(state, id)),
				color = Theme.rarityColor(item.Rarity),
				stat = item.Stat,
			})
			return
		end
		Interface.toast("A monster dropped another " .. item.Name .. ".")
	elseif winnerId ~= player.UserId then
		Sounds.play("Notify")
		Interface.toast("★ " .. winner .. " just won " .. (if item.Rarity == "Ultimate" then "the Ultimate hero " else "") .. item.Name .. "! ★")
	end
end

-- Shrinks the layout on small screens such as phones.
local function fitToScreen(gui, hudScales, windowScale, holder)
	local function fit()
		local size = gui.AbsoluteSize
		if size.X > 0 and size.Y > 0 then
			local hudScale = math.clamp(math.min(size.Y / 660, size.X / 1040), 0.7, 1.25)
			for _, scale in hudScales do
				scale.Scale = hudScale
			end
			Hud.fit(size.X, hudScale)
			devButton.Position = Coach.fit(size.Y, hudScale)
			windowScale.Scale = math.min(1.25, (size.X - 16) / WINDOW_SIZE.X, (size.Y - 16) / WINDOW_SIZE.Y)
			-- Centred, but moved right when needed to keep the team in view.
			local width = WINDOW_SIZE.X * windowScale.Scale
			local left = math.clamp(HUD_WIDTH * hudScale, (size.X - width) / 2, math.max((size.X - width) / 2, size.X - width - 8))
			holder.Position = UDim2.new(0, left + width / 2, 0.5, 0)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
end

-- The player walked into a portal.
function Interface.enterPortal(zone, isOpen)
	if isOpen then
		actions.request("travel", zone)
		return
	end
	Interface.toast(string.format("%s costs $%s to open.", Formulas.zone(zone).Name, Formulas.short(Formulas.zone(zone).UnlockCost)))
	if not window.Visible then
		show("Zones", nil)
	end
end

-- The player arrived in another zone. zone is from Formulas.zone.
function Interface.enterZone(zone)
	Banner.zone(zone)
end

function Interface.start(call, remotes)
	callServer = call
	remotes:WaitForChild("Cast").OnClientEvent:Connect(function(caster, id, _, index, wave)
		if caster == player and index == 2 and wave == 1 then
			Hud.cast(id)
		end
	end)
	remotes:WaitForChild("Ultimate").OnClientEvent:Connect(function(caster, id)
		if caster == player then
			Hud.ultimate(id)
			Sounds.play("Ultimate")
		end
	end)
	local function redrawGroup()
		if openMenu == "Group" then
			task.defer(draw)
		end
	end
	Players.PlayerAdded:Connect(redrawGroup)
	Players.PlayerRemoving:Connect(redrawGroup)

	local hud = make("Frame", { Name = "Hud", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
	Hud.build(hud, actions)
	Banner.build(hud)
	Coach.build(hud, actions)
	-- Each HUD piece has its own scale so it stays pinned to its screen edge.
	local hudScales = {}
	for _, piece in hud:GetChildren() do
		table.insert(hudScales, make("UIScale", { Parent = piece }))
	end

	-- Stands right under the card with the tips.
	devButton = Theme.button("DEV", Theme.Danger, UDim2.new(), UDim2.fromOffset(56, 30), function()
		actions.openMenu("Dev")
	end)
	devButton.Visible = false
	devButton.Parent = hud
	if GameConfig.TestBuild then
		-- Always in sight, so nobody forgets to turn it off for the release.
		text("TEST BUILD", 11, Theme.Danger, UDim2.new(0, 0, 1, 2), UDim2.fromOffset(80, 14), { Name = "TestBuild", Font = Theme.Black, TextStrokeTransparency = 0.4, Parent = devButton })
	end

	windowTitle = text("", 21, Theme.Text, UDim2.fromOffset(18, 10), UDim2.new(1, -124, 0, 32), { Font = Theme.Black })
	content = make("Frame", { Name = "Content", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 52), Size = UDim2.fromOffset(720, 410) })
	windowPop = make("UIScale", {})
	windowStroke = Theme.stroke(Theme.Line, 2, 0.2)
	window = Theme.frame(Theme.Panel, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), {
		Theme.corner(18),
		Theme.shade(0.3),
		windowStroke,
		windowPop,
		windowTitle,
		Theme.button("✕", Theme.Danger, UDim2.new(1, -52, 0, 10), UDim2.fromOffset(38, 32), function()
			show(nil, nil)
		end),
		Theme.button("?", Theme.Accent, UDim2.new(1, -96, 0, 10), UDim2.fromOffset(38, 32), function()
			Coach.help(openMenu or "Gear")
		end),
		content,
	}, { Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5) })
	windowScale = make("UIScale", {})
	local holder = make("Frame", {
		Name = "WindowHolder",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(WINDOW_SIZE.X, WINDOW_SIZE.Y),
		BackgroundTransparency = 1,
		ZIndex = 5,
	}, { windowScale, window })
	window.Visible = false
	Scroll.start(content, function()
		return revealing or not window.Visible or window.Confirm.Visible or window.Help.Visible or Viewer.isOpen()
	end)
	Confirm.start(window)
	Coach.start(window, content, function()
		return if window.Visible then openMenu or "Companion" else nil
	end)

	toast = text("", 16, Theme.Text, UDim2.new(0.5, 0, 0, if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then 62 else 44), UDim2.fromOffset(440, 50), {
		Name = "Toast",
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Theme.Night,
		BackgroundTransparency = 0.1,
		Font = Theme.Bold,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextWrapped = true,
		Visible = false,
		ZIndex = 7, -- under the roll animation
	})
	Theme.corner(12).Parent = toast
	table.insert(hudScales, make("UIScale", { Parent = toast }))
	Theme.stroke(Theme.Accent, 1.5, 0.3).Parent = toast

	local gui = make("ScreenGui", {
		Name = "GameInterface",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, { hud, holder, toast })
	gui.Parent = player:WaitForChild("PlayerGui")
	table.insert(hudScales, make("UIScale", { Parent = Loot.start(gui, Hud.button) }))
	for _, scale in Viewer.start(gui) do
		table.insert(hudScales, scale)
	end
	Reveal.onChange = function(open)
		revealing = open
		updateChat()
	end
	-- A smaller chat leaves more of the screen to the game.
	local chat = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
	if chat then
		chat.WidthScale, chat.HeightScale = 0.8, 0.6
	end
	Reveal.start(gui)
	GachaScreen.start()

	fitToScreen(gui, hudScales, windowScale, holder)
	player:GetAttributeChangedSignal("PaidRollsAllowed"):Connect(function()
		if state then
			draw()
		end
	end)
end

return Interface
