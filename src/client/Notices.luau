-- Works out where the player could make progress, for the red "!" marks on the HUD.
-- Each reason has its own key. Opening the matching screen marks its current reasons as seen, and a mark
-- only comes back for a reason the player has not looked at yet, such as the next zone.
local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local Formulas = require(Shared.Formulas)
local Achievements = require(Shared.Achievements)
local Guide = require(Shared.Guide)

local Notices = {}
local active = {} -- [area] = { reason keys }. An area is a menu name or a companion id.
local seen = {}
local fresh = {} -- [menu] = true for a button that has only just appeared

local function add(area, key)
	active[area] = active[area] or {}
	table.insert(active[area], key)
end

-- Companions on the bench that belong in the strongest possible team. Gear is ignored because it can be moved.
local function betterCompanions(state)
	local ids, power = {}, {}
	for id, owned in state.companions do
		table.insert(ids, id)
		power[id] = Formulas.companionDps(id, { level = owned.level, dupes = owned.dupes, evolved = owned.evolved }, state)
	end
	table.sort(ids, function(a, b)
		return if power[a] == power[b] then a < b else power[a] > power[b]
	end)
	local weakest = math.huge
	for _, id in state.equipped do
		weakest = math.min(weakest, power[id] or math.huge) -- a borrowed hero is not counted
	end
	local hasRoom = #state.equipped < state.slots
	for index = 1, math.min(state.slots, #ids) do
		local id = ids[index]
		if not table.find(state.equipped, id) and (hasRoom or power[id] > weakest) then
			add("Companions", "team:" .. id .. ":" .. state.slots)
		end
	end
end

-- Team members that auto-equip would make stronger.
local function betterGear(state)
	local trial = { level = state.level, perks = state.perks, aura = state.aura, party = state.party, equipped = state.equipped, gear = state.gear, gearFound = state.gearFound, companions = {} }
	for id, owned in state.companions do
		trial.companions[id] = { level = owned.level, dupes = owned.dupes, evolved = owned.evolved }
	end
	Formulas.autoEquip(trial)
	local before, after = 0, 0
	local gains = {}
	for _, id in state.equipped do
		if not state.companions[id] then
			continue -- borrowed
		end
		local now = Formulas.companionDps(id, state.companions[id], state)
		local best = Formulas.companionDps(id, trial.companions[id], state)
		before += now
		after += best
		if best > now * 1.0001 then
			local pieces = {}
			for _, slot in GameConfig.GearSlots do
				table.insert(pieces, trial.companions[id].gear[slot.Name] or "none")
			end
			gains[id] = "gear:" .. id .. ":" .. table.concat(pieces, ",")
		end
	end
	Notices.gearUpgrade = after > before * 1.0001
	if Notices.gearUpgrade then
		for id, key in gains do
			add(id, key)
		end
	end
end

-- rebuilt is false when only cash and XP changed, which cannot affect companions or gear.
function Notices.update(state, rebuilt)
	if rebuilt then
		active = {}
		betterCompanions(state)
		betterGear(state)
		for id, owned in state.companions do
			local cost = Formulas.evolution(id, owned)
			if cost and state.essence >= cost and not Formulas.copiesToNextStar(owned.dupes) then
				add(id, "evolve:" .. id .. (owned.evolved or 0))
				add("Companions", "evolve:" .. id .. (owned.evolved or 0))
			end
		end
		for id in state.achievements do
			if Achievements.get(id) then
				add("Profile", "achievement:" .. id)
			end
		end
		for id in state.accessories.owned do
			add("Outfit", "accessory:" .. id)
		end
		for _, banner in { "gear", "companion" } do
			for id, count in Formulas.spares(banner, state) do
				-- Copies that still count towards a star are better kept.
				local saving = banner == "companion" and Formulas.copiesToNextStar(state.companions[id].dupes)
				if not saving and count >= GameConfig.Combine.Copies and GameConfig.Combine.Chance[Formulas.getItem(id).Rarity] then
					add("Forge", "combine:" .. id)
				end
			end
		end
	end
	active.Zones, active.Upgrades, active.Rebirth, active.Group, active.Rewards, active.Gacha, active.Shop = nil, nil, nil, nil, nil, nil, nil
	local waiting = Formulas.seasonWaiting((Formulas.season()), state.season)
	if waiting[1] then
		add("Shop", "season:" .. waiting[#waiting].tier .. tostring(state.season.bought))
	end
	if Guide.freePull(state) then
		add("Gacha", "freePull")
	end
	local _, _, ready = Formulas.nextLogin(state.login, (Formulas.today()))
	if ready then
		add("Rewards", "login:" .. state.login.claimed)
	end
	for _, invite in state.group.invites do
		add("Group", "invite:" .. invite.id)
	end
	if state.zone >= Formulas.rebirthZone(state) then
		add("Rebirth", "rebirth:" .. state.rebirths)
	end
	for _, perk in GameConfig.Perks do
		local cost = Formulas.perkCost(perk.Id, state.perks[perk.Id] or 0)
		if cost and state.coins >= cost then
			add("Rebirth", "coins:" .. state.rebirths)
			break
		end
	end
	local zone = Formulas.zone(state.zone + 1)
	if zone and state.cash >= zone.UnlockCost then
		add("Zones", "zone:" .. state.zone + 1)
	end
	local slot = GameConfig.Slots[state.slots + 1]
	if slot and Formulas.reachedZone(state, slot) and state.cash >= slot.Cost then
		add("Upgrades", "slot:" .. state.slots + 1)
	end
	local magnet = GameConfig.MagnetPet[state.magnet + 1]
	if magnet and Formulas.reachedZone(state, magnet) and state.cash >= magnet.Cost then
		add("Upgrades", "magnet:" .. state.magnet + 1)
	end
	for _, upgrade in GameConfig.Upgrades do
		local level = (state.upgrades[upgrade.Id] or 0) + 1
		local step = upgrade.Levels[level]
		if step and Formulas.reachedZone(state, step) and state.cash >= step.Cost then
			add("Upgrades", upgrade.Id .. ":" .. level)
		end
	end
end

-- Marks a menu until it is opened for the first time.
function Notices.introduce(menu)
	fresh[menu] = true
end

-- Whether there is a reason at all, looked at or not.
function Notices.waits(area)
	return active[area] ~= nil
end

function Notices.has(area)
	if fresh[area] then
		return true
	end
	for _, key in active[area] or {} do
		if not seen[key] then
			return true
		end
	end
	return false
end

function Notices.inspect(area)
	if area then
		fresh[area] = nil
	end
	for _, key in area and active[area] or {} do
		seen[key] = true
	end
end

return Notices
