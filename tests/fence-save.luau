local E = require("../fresh/Enterprise")(require("../fresh/Pacts"))
local R = require("../fresh/Round")
local camp, other = E.new(), E.new()
local writer, reader = E.codec(camp, R), E.codec(other, R)
local restored = R.new()
for _, roster in { 0, 0x321 } do
	camp.roster = roster
	for mask = 0, 15 do
		local state = R.new()
		for _, bit in { 1, 2, 4, 8 } do
			if bit32.btest(mask, bit) then
				state.barricades += 1
			end
		end
		local legacy = writer.save(state)
		if roster == 0 then
			assert(legacy == R.save(state), "legacy count changed")
		else
			assert(legacy:match("^STR15%-") and legacy:match("%-801$"), "legacy names changed")
		end
		if mask ~= 2 ^ state.barricades - 1 then
			state.fenceMask = mask
		end
		local code = writer.save(state)
		if state.fenceMask then
			assert(code:match("^STR16%-") and code:match("%-" .. roster .. "%-" .. mask .. "$"), "layout suffix")
		else
			assert(code == legacy, "default layout changed")
		end
		reader.restore(restored, assert(reader.load(code), "invalid layout " .. mask))
		assert(restored.fenceMask == state.fenceMask and restored.barricades == state.barricades, "lost sites")
		assert(other.roster == roster and reader.save(restored) == code, "lost roster or layout")
		reader.restore(restored, assert(reader.load(legacy)))
		assert(restored.fenceMask == nil and reader.save(restored) == legacy, "old code retained sites")
	end
end

local defense = R.new()
defense.scrap = 12
assert(R.build(defense, 3) and R.nextSite(defense) == 1, "west first")
assert(not R.build(defense, 3) and not R.build(defense, 0) and not R.build(defense, 1.5), "invalid site")
assert(defense.scrap == 9 and R.damage(defense, nil, "West") == 13 and R.damage(defense, nil, "East") == 15, "west protection")
assert(R.build(defense, 4) and R.damage(defense, nil, "South") == 11, "southeast protection")
assert(R.build(defense, 1) and R.damage(defense, nil, "South") == 7, "both south fences")
assert(R.build(defense, 2) and defense.fenceMask == nil and not R.nextSite(defense), "full layout")
assert(R.damage(defense, "Colossus", "East") == 14, "boss pressure")
local loss = R.new()
loss.scrap, loss.remaining, loss.hull = 3, 1, 1
assert(R.build(loss, 2))
R.resolve(loss, true)
assert(not loss.fenceMask and loss.barricades == 0 and R.nextSite(loss) == 1, "clear on defeat")
local single = R.new()
single.barricades, single.fenceMask = 1, 2
local prefix = assert(writer.save(single):match("^(.*%-)801%-2$"))
for _, suffix in {
	"0-", "0-0", "0-1", "0-02", "0-3", "0-15", "0-16", "0-99", "0-4-2", "00-2", "291-2", "273-2",
} do
	assert(not reader.load(prefix .. suffix), "accepted invalid layout or roster " .. suffix)
end
camp.population, camp.housing, camp.water, camp.roster = 12, 12, 12, 0xCBA987654321
for i, choose in {
	E.allocateWebb, E.allocatePhantom, E.allocateDressings, E.allocateWattz,
	E.allocatePerdido, E.allocateLoop, E.allocateSinkhole,
} do
	E.clear(camp, i)
	assert(choose(camp, 1 + i % 2))
end
local full = writer.save(single)
assert(#full <= 256 and full:match("^STR16%-"), "full camp size")
reader.restore(restored, assert(reader.load(full)))
assert(other.roster == camp.roster and reader.save(restored) == full, "lost districts or names")
print("PASS 16 layouts, legacy resets, malformed suffixes, seven decisions and twelve residents")
