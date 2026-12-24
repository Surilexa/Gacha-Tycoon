-- Compares auto-equip with trying every possible set of gear, for random bags and heroes.
-- Run from the project folder: lune run tests/gearfit
local shared = require("./load")
local C, F = shared.GameConfig, shared.Formulas
math.randomseed(7)
local worst, spent, tries = 1, 0, 40
for _ = 1, tries do
	local bag = {}
	for _, kind in C.GearKinds do
		if math.random() < 0.75 then bag[kind.Id .. "_" .. C.GearRarities[math.random(1, #C.GearRarities)]] = 1 end
	end
	local id = C.Companions[math.random(1, #C.Companions)].Id
	local me = { level = math.random(1, 120), perks = {}, gear = bag, gearFound = {}, equipped = { id }, companions = { [id] = { level = math.random(1, 150), dupes = 0 } } }
	local owned, most, worn = me.companions[id], 0, {}
	local function try(index)
		local slot = C.GearSlots[index]
		if not slot then
			owned.gear = worn
			most = math.max(most, F.companionDps(id, owned, me))
			return
		end
		try(index + 1)
		for piece in bag do
			if F.getGear(piece).Slot == slot.Name then
				worn[slot.Name] = piece
				try(index + 1)
				worn[slot.Name] = nil
			end
		end
	end
	try(1)
	owned.gear = nil
	local start = os.clock()
	F.autoEquip(me)
	spent += os.clock() - start
	worst = math.min(worst, F.companionDps(id, owned, me) / most)
end
print(string.format("worst set found is %.2f%% of the best one, %.0f ms a hero", worst * 100, spent / tries * 1000))
assert(worst > 0.98, "auto-equip misses a much better set")
