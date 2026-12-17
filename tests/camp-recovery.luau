local round = require("../fresh/Round")
for players = 1, 4 do
	local s = assert(round.load("STR1-16-3-2-73"))
	assert(round.repair(s, 4, 40) and s.hull == 100 and s.scrap == 12, "repair cap")
	assert(not round.repair(s, 4, 40) and s.scrap == 12, "double repair")
	assert(round.begin(s, players) and s.remaining == 4 + players, "party scaling")
	assert(round.save(s) == "STR1-12-3-2-100", "partial wave")
	round.resolve(s, true)
	assert(s.hull == 88, "fence mitigation")
	while s.remaining > 0 do
		round.resolve(s, false)
	end
	assert(round.load(round.save(s)).wave == 4, "wave completion")
	round.restore(s, assert(round.load("STR1-12-4-2-1")))
	assert(round.begin(s, players), "begin loss")
	assert(not round.resolve(s, true), "false victory")
	-- The yard fell: wave zero signals the loss, the hull stays at zero and the
	-- save is no longer a loadable camp.
	assert(round.save(s) == "STR1-12-0-0-0" and s.remaining == 0 and s.hull == 0 and s.wave == 0, "fallen yard")
	assert(round.load(round.save(s)) == nil, "a fallen yard is not a loadable camp")
	assert(not round.resolve(s, false) and s.scrap == 12, "late payout")
	assert(not round.begin(s, players) and s.wave == 0 and s.remaining == 0, "no restart after the fall")
	assert(not round.build(s) and not round.repair(s, 1, 10) and s.hull == 0, "no building or repair on a fallen yard")
end
local s = assert(round.load("STR1-999999-99999-4-100"))
assert(round.begin(s, 4) and s.remaining == 12, "enemy cap")
while s.remaining > 0 do
	round.resolve(s, false)
end
assert(round.load(round.save(s)), "maximum wave produced an unreadable checkpoint")
print("PASS parties 1-4, repairs, loss reset, restart and checkpoint cap")
