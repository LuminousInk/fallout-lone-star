local E = require("../fresh/Enterprise")(require("../fresh/Pacts"))
local R = require("../fresh/Round")
local state = R.new()
local camp, other = E.new(), E.new()
local writer, reader = E.codec(camp, R), E.codec(other, R)
local first = writer.save(state)
assert(first == R.save(state), "unchanged crew must keep STR1")
camp.roster = 0x321
local only = writer.save(state)
assert(only:match("^STR15%-") and only:match("%-801$"), "reassignment alone needs STR15")
reader.restore(state, assert(reader.load(only), "empty decision channels must be legal"))
assert(other.roster == 0x321 and reader.save(state) == only, "lost first shift")
reader.restore(state, assert(reader.load(first)))
assert((other.roster or 0) == 0 and reader.save(state) == first, "legacy restore retained names")

camp.housing, camp.water, camp.roster = 12, 12, 0
local choices = {
	E.allocateWebb, E.allocatePhantom, E.allocateDressings, E.allocateWattz,
	E.allocatePerdido, E.allocateLoop, E.allocateSinkhole,
}
for i, choose in choices do
	E.clear(camp, i)
	assert(choose(camp, 1 + i % 2), "decision missing")
end
for n = 3, 12 do
	camp.population, camp.roster = n, 0
	local prior = writer.save(state)
	assert(prior:match("^STR14%-"), "identity order changed the legacy format")
	local prefix = prior:gsub("^STR14", "STR15") .. "-"
	local digits = ("123456789ABC"):sub(1, n)
	local reversed = digits:reverse()
	for shift = 1, n do
		local order = reversed:sub(shift) .. reversed:sub(1, shift - 1)
		camp.roster = tonumber(order, 16)
		local code = writer.save(state)
		assert(code == prefix .. string.format("%.0f", camp.roster) and #code <= 256, "wrong roster suffix")
		reader.restore(state, assert(reader.load(code), "invalid rotation " .. order))
		assert(other.roster == camp.roster and reader.save(state) == code, "reordered residents or decisions")
	end
	reader.restore(state, assert(reader.load(prior)))
	assert((other.roster or 0) == 0 and reader.save(state) == prior, "STR14 reset failed")
	for _, order in {
		digits, reversed:sub(2), reversed .. "1", "F" .. reversed:sub(2),
		reversed:sub(1, -2) .. "2", reversed:sub(1, -2) .. "0",
	} do
		assert(not reader.load(prefix .. string.format("%.0f", tonumber(order, 16))), "accepted " .. order)
	end
	for _, bad in { "", "0", "-1", "1.5", "9999999999999999999999999" } do
		assert(not reader.load(prefix .. bad), "invalid roster accepted")
	end
end
print("PASS 75 roster permutations, seven decisions, STR1 and STR14 fallback and malformed identities")
