-- Owns the screen: the HUD, the toast, and one window that shows a menu or a companion.
local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Achievements = require(Shared.Achievements)
local Formulas = require(Shared.Formulas)
local ArtifactScreen = require(script.Parent.ArtifactScreen)
local CompanionWindow = require(script.Parent.CompanionWindow)
local Effects = require(script.Parent.Effects)
local Forge = require(script.Parent.Forge)
local GachaScreen = require(script.Parent.GachaScreen)
local Hud = require(script.Parent.Hud)
local Notices = require(script.Parent.Notices)
local ProfileScreen = require(script.Parent.ProfileScreen)
local Reveal = require(script.Parent.Reveal)
local Sounds = require(script.Parent.Sounds)
local Theme = require(script.Parent.Theme)
local make, text = Theme.make, Theme.text

local player = Players.LocalPlayer
local WINDOW_SIZE = Vector2.new(752, 476)
local HUD_WIDTH = 226 -- the team column and its margins, before scaling
local ZONES_LISTED = 30
-- Everything that is paid for makes the same sound. Rolls have their own.
local PURCHASES = { train = true, buySlot = true, buyMagnet = true, unlockZone = true, unlockBest = true, buyPerk = true }
-- Choices that make a small sound once the server has agreed.
local CHOICES = { autoEquip = true, borrow = true, acceptInvite = true, invite = true, wearArtifact = true, lend = true, title = true, pickHero = true }

local Interface = {}
local actions = {}
local state
local callServer
local toast, window, windowStroke, windowTitle, content, windowPop, devButton
local list
local openMenu, openCompanion
local resetArmed, rebirthArmed = false, false
local borrowList, borrowAsked, borrowFrom -- the friends list, whether it was asked for, and whose heroes are unfolded
local rosterOrder = {} -- [companion id] = place in the list, kept while it is open so rows never jump under the mouse
local toastId = 0

-- Rebuilding a menu under the mouse would swallow clicks, so earning cash only runs these small
-- updates. The menu itself is rebuilt when something else changes.
local liveUpdates = {}
local function live(update)
	table.insert(liveUpdates, update)
	update(state.cash)
end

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
end

local menus = {}

-- What a companion is closest to: its next ability, or else its next star.
local function nextGoal(id, owned)
	for _, index in Formulas.abilityOrder(id) do
		local level = GameConfig.AbilityLevels[index]
		if owned.level < level then
			return string.format("Learns %s at level %d", Formulas.abilities(id)[index].Name, level)
		end
	end
	local copies = Formulas.copiesToNextStar(owned.dupes)
	if copies then
		return string.format("Next star in %d %s", copies, if copies == 1 then "copy" else "copies")
	end
	local cost, rarity = Formulas.evolution(id, owned)
	return if cost then string.format("Can evolve to %s for 🧬 %s", rarity, Formulas.short(cost)) else "Every ability and star unlocked"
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
	-- The team first, in slot order, then everyone else from strongest to weakest.
	local bench = #GameConfig.Slots + 1
	table.sort(ids, function(a, b)
		local slotA, slotB = table.find(state.equipped, a) or bench, table.find(state.equipped, b) or bench
		if slotA ~= slotB then
			return slotA < slotB
		end
		if rosterOrder[a] and rosterOrder[b] then
			return rosterOrder[a] < rosterOrder[b]
		end
		local first = Formulas.companionDps(a, Formulas.owned(state, a), state)
		local second = Formulas.companionDps(b, Formulas.owned(state, b), state)
		return if first == second then a < b else first > second
	end)
	for index, id in ids do
		rosterOrder[id] = index
	end
	row(0, 40, {
		text(string.format("Team %d of %d. Extra copies add stars.", #state.equipped, state.slots), 13, Theme.Muted, UDim2.fromOffset(14, 0), UDim2.new(1, -370, 1, 0)),
		text("Levels per press", 12, Theme.Text, UDim2.new(1, -354, 0, 0), UDim2.new(0, 110, 1, 0), { Font = Theme.Bold, TextXAlignment = Enum.TextXAlignment.Right }),
		Theme.steps("level", UDim2.new(1, -236, 0.5, -14), UDim2.fromOffset(226, 28), function()
			actions.redraw()
		end),
	})
	if #ids > #state.equipped then
		note(#state.equipped * 2 + 1, "Not on your team")
	end
	for index, id in ids do
		local owned, companion = Formulas.owned(state, id), Formulas.getCompanion(id)
		local inTeam = table.find(state.equipped, id) ~= nil
		local detail = string.format("%s    Lv. %d    DPS %s", Theme.className(companion), owned.level, Formulas.short(Formulas.companionDps(id, owned, state)))
		row(index * 2, 76, {
			Theme.portrait(id, UDim2.fromOffset(10, 11), UDim2.fromOffset(54, 54), Formulas.rarity(id, owned)),
			Theme.rarityText(Formulas.rarity(id, owned), text(companion.Name, 16, Theme.Text, UDim2.fromOffset(76, 8), UDim2.fromOffset(150, 20), { Font = Theme.Bold })),
			text(Theme.stars(Formulas.stars(owned.dupes)), 15, Theme.Gold, UDim2.fromOffset(230, 8), UDim2.fromOffset(96, 20)),
			text(detail, 13, Theme.Text, UDim2.fromOffset(76, 30), UDim2.new(1, -424, 0, 18)),
			text(if owned.from then "Borrowed from " .. owned.from else nextGoal(id, owned), 12, Theme.Muted, UDim2.fromOffset(76, 50), UDim2.new(1, -424, 0, 16)),
			Theme.button(if owned.from then "View" else "Gear", Theme.Accent, UDim2.new(1, -344, 0.5, -19), UDim2.fromOffset(80, 38), function()
				actions.openCompanion(id)
			end),
			if owned.from then Theme.button("Borrow another", Theme.Accent, UDim2.new(1, -258, 0.5, -19), UDim2.fromOffset(152, 38), function()
				actions.openMenu("Borrow")
			end) else Theme.levelButton(owned, UDim2.new(1, -258, 0.5, -19), UDim2.fromOffset(152, 38), live, function(levels)
				actions.levelUp(id, levels)
			end),
			Theme.button(if inTeam then "Remove" else "Add", if inTeam then Theme.Off else Theme.Accent, UDim2.new(1, -98, 0.5, -19), UDim2.fromOffset(88, 38), request("equip", id)),
		})
	end
end

-- These lay out the whole window themselves and hand back their scrolling list, if any.
local screens = { Gacha = GachaScreen, Forge = Forge, Artifacts = ArtifactScreen, Profile = ProfileScreen }

function menus.Upgrades()
	local slot = GameConfig.Slots[state.slots + 1]
	if slot then
		actionRow(1, "Companion slot " .. state.slots + 1, "Needs level " .. slot.Level, Theme.Text, "$" .. Formulas.short(slot.Cost), state.level >= slot.Level, request("buySlot"), slot.Cost)
	else
		actionRow(1, "Companion slots", "You have all " .. state.slots, Theme.Text, "Max", false, request("buySlot"))
	end
	local magnet = GameConfig.MagnetPet[state.magnet + 1]
	local reach = "Pickup reach " .. Formulas.pickupRadius(state.magnet)
	if magnet then
		local title = if state.magnet == 0 then "Get the magnet pet" else "Magnet pet level " .. state.magnet + 1
		actionRow(2, title, reach .. " > " .. magnet.Radius, Theme.Text, "$" .. Formulas.short(magnet.Cost), true, request("buyMagnet"), magnet.Cost)
	else
		actionRow(2, "Magnet pet", reach, Theme.Text, "Max", false, request("buyMagnet"))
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

-- Group members first, then the furthest zone the cash reaches, then the next zone, then every open one from the furthest back. Zones never end, so only the nearest are listed.
function menus.Zones()
	local here = player:GetAttribute("Zone")
	groupRows(-10)
	note(-1, "Your team's DPS: " .. Formulas.short(Formulas.teamDps(state)))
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
		end, coming.UnlockCost)
	end
	for index = state.zone, math.max(1, state.zone - ZONES_LISTED + 1), -1 do
		local zone = Formulas.zone(index)
		local title = string.format("%s   Lv. %d to %d", zone.Name, zone.MinLevel, zone.MaxLevel)
		local detail = advice(index) .. "   " .. (if index == here then "You are here" else "Boss Lv. " .. zone.MaxLevel + GameConfig.Boss.LevelsAboveZone)
		actionRow(2 + state.zone - index, title, detail, zone.Color:Lerp(Theme.Text, 0.4), if index == here then "Here" else "Travel", index ~= here, request("travel", index))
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
	local pending = if ready then string.format("Rebirth now for %s coins. Zone %d would give %s.", Formulas.short(coins), state.zone + 1, Formulas.short(Formulas.rebirthCoins(state.zone + 1)))
		else string.format("Open Zone %d to rebirth for %s coins", needed, Formulas.short(Formulas.rebirthCoins(needed)))
	actionRow(1, string.format("🌀 %s rebirth coins", Formulas.short(state.coins)), pending, Theme.Gold, if rebirthArmed then "Press to confirm" else "Rebirth", ready, function()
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
	note(2, "Starts over: cash, player level, zones, companion levels.   Kept: companions, stars, gear, slots, magnet, dust.")
	row(3, 40, {
		text("Rebirth upgrades last for good", 13, Theme.Muted, UDim2.fromOffset(14, 0), UDim2.new(1, -430, 1, 0)),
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
		local label = if not cost then "Max" else (if count > 1 then "+" .. count .. "   " else "") .. "🌀 " .. Formulas.short(if count > 0 then total else cost)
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
	note(order, string.format("Your group: %d of %d. Members in the same zone fight together and share rewards by damage.", #group.members, GameConfig.Group.Size))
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
	actionRow(order, "Bring friends to this server", "Sends them a Roblox invite. Then invite them to your group here.", Theme.Text, "Invite friends", true, function()
		-- Roblox refuses this in Studio and for players who may not send invites.
		local ok = pcall(SocialService.PromptGameInvite, SocialService, player)
		if not ok then
			Interface.toast("Roblox invites are not available right now.")
		end
	end)
end

-- Heroes of friends and group members. The list is asked for once each time the menu opens.
function menus.Borrow()
	note(1, "A borrowed hero takes a place in your team. It keeps its stars and gear, and fights at your highest hero level.")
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
	note(0, "Only you and testers see this. Everything except infinite cash is saved to your progress.")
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
		{ "magnet", "Magnet pet level", state.magnet },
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
	actionRow(10, "Unlock everything", "Every companion, plus one more of every piece of gear", Theme.Text, "Give me all", true, request("devUnlockAll"))
	actionRow(11, "Roll tickets", "You have " .. state.tickets, Theme.Text, "Add 10", true, request("devTickets"))
	actionRow(12, "Dust", "You have " .. Formulas.short(state.dust), Theme.Text, "Add 1000", true, request("devDust"))
	actionRow(13, "Rebirth coins", "You have " .. Formulas.short(state.coins), Theme.Text, "Add more", true, request("devCoins"))
	actionRow(13, "Essence", "You have " .. Formulas.short(state.essence), Theme.Text, "Add 20K", true, request("devEssence"))
	actionRow(13, "Artifacts", "Every artifact, so you can try the looks", Theme.Text, "Give me all", true, request("devArtifacts"))
	actionRow(14, "Preview the Legendary animation", "Only plays the animation. You do not win anything.", Theme.Gold, "Play", true, function()
		Reveal.play({
			{ id = "c1" }, { id = "c2" }, { id = "u1" }, { id = "c3" }, { id = "r1" },
			{ id = "u2" }, { id = "c4" }, { id = "e1" }, { id = "u3" }, { id = "l1", new = true },
		})
	end)
	actionRow(15, "Preview the Ultimate animation", "Only plays the animation. You do not win anything.", Theme.Gold, "Play", true, function()
		Reveal.play({ { id = "r2" }, { id = "x1", new = true } })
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

local function draw(fromTop)
	window.Visible = state ~= nil and (openMenu ~= nil or openCompanion ~= nil)
	table.clear(liveUpdates)
	local scroll = if list and not fromTop then list.CanvasPosition else Vector2.new()
	Theme.clear(content)
	list = nil
	if not window.Visible then
		return
	end
	if openCompanion then
		if not Formulas.owned(state, openCompanion) then
			openCompanion = nil
			return draw()
		end
		local title, color = CompanionWindow.draw(content, openCompanion, state, actions, live)
		windowTitle.Text, windowTitle.TextColor3 = title, color
		windowStroke.Color = Theme.Line
		return
	end
	windowTitle.Text = if openMenu == "Dev" then "Dev tools" elseif openMenu == "Borrow" then "Borrow a hero" elseif openMenu == "Profile" then ProfileScreen.title() else openMenu
	windowTitle.TextColor3 = if openMenu == "Gacha" then Theme.Gold else Theme.Text
	windowStroke.Color = if openMenu == "Gacha" then Theme.Gold else Theme.Line
	if screens[openMenu] then
		list = screens[openMenu].draw(content, state, actions, live)
	else
		list = Theme.list(content, UDim2.new(), UDim2.fromScale(1, 1))
		menus[openMenu]()
	end
	if list then
		list.CanvasPosition = scroll
	end
end
actions.redraw = draw

actions.toast = Interface.toast

local function show(menu, companion)
	openMenu, openCompanion = menu, companion
	-- Opening the screen a notification points to is what clears it.
	Notices.inspect(menu or companion)
	Hud.renderNotices()
	resetArmed, rebirthArmed = false, false
	borrowList, borrowAsked, borrowFrom = nil, false, nil
	table.clear(rosterOrder)
	GachaScreen.reset()
	Forge.reset()
	ProfileScreen.reset(nil)
	toast.Visible = false -- it would sit on the new window's title
	draw(true)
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

function actions.openCompanion(id)
	show(nil, if openCompanion == id then nil else id)
end

function Interface.render(newState)
	local rebuilt = state == nil or newState.revision ~= state.revision
	if state and newState.level > state.level then
		Interface.toast("Level up! You are now level " .. newState.level .. ".")
		Effects.atPlayer("LevelUp")
		Sounds.play("LevelUp")
	end
	state = newState
	if state.infiniteCash then
		state.cash = math.huge
	end
	Hud.renderCash(state)
	Notices.update(state, rebuilt)
	-- Whatever is already open on screen counts as seen.
	Notices.inspect(openMenu or openCompanion)
	Hud.renderNotices()
	if rebuilt then
		devButton.Visible = state.dev
		Hud.render(state)
		draw()
	else
		for _, update in liveUpdates do
			update(state.cash)
		end
	end
end

-- Something worth shouting about: gear or an artifact found (winner is then the dust for a repeat), an achievement, an invite (id is then the user id), or a Legendary or Ultimate won by someone else in the server.
-- The winner is left out because their own animation shows it.
function Interface.news(kind, id, winner, winnerId)
	if kind == "boss" then
		Interface.toast("👑 The " .. id .. " boss has appeared at the far end!")
		Sounds.play("Notify")
		return
	end
	if kind == "invite" then
		Interface.toast(winner .. " invited you to their group. Open Group to join.")
		Sounds.play("Invite")
		return
	end
	if kind == "artifact" then
		local artifact = Formulas.getArtifact(id)
		Effects.atPlayer("Gear", Theme.rarityColor(artifact.Rarity))
		Interface.toast(if winner then string.format("Another %s: +%s dust.", artifact.Name, Formulas.short(winner)) else string.format("Artifact found: %s!  %s", artifact.Name, Formulas.artifactText(id)))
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
		Interface.toast("A monster dropped " .. item.Name .. "!  " .. Formulas.gearText(id))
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
			local hudScale = math.clamp(size.Y / 660, 0.7, 1.25)
			for _, scale in hudScales do
				scale.Scale = hudScale
			end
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
	-- Each HUD piece has its own scale so it stays pinned to its screen edge.
	local hudScales = {}
	for _, piece in hud:GetChildren() do
		table.insert(hudScales, make("UIScale", { Parent = piece }))
	end

	-- The middle of the left side, or on phones right of the team, which is up there.
	devButton = Theme.button("DEV", Theme.Danger, if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then UDim2.new(0, 290, 0.5, -15) else UDim2.new(0, 10, 0.5, -15), UDim2.fromOffset(56, 30), function()
		actions.openMenu("Dev")
	end)
	devButton.Visible = false
	devButton.Parent = hud

	windowTitle = text("", 21, Theme.Text, UDim2.fromOffset(18, 10), UDim2.new(1, -80, 0, 32), { Font = Theme.Black })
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
		content,
	}, { Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5) })
	local windowScale = make("UIScale", {})
	local holder = make("Frame", {
		Name = "WindowHolder",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(WINDOW_SIZE.X, WINDOW_SIZE.Y),
		BackgroundTransparency = 1,
		ZIndex = 5,
	}, { windowScale, window })
	window.Visible = false

	toast = text("", 16, Theme.Text, UDim2.new(0.5, 0, 0, 44), UDim2.fromOffset(440, 50), {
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
