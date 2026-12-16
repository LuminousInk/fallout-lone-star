local E = require("../fresh/Enterprise")(require("../fresh/Pacts"))
local Round = require("../fresh/Round")
local t, state = E.new(), Round.new()
state.scrap = 20

local function reject(index)
	local before = table.clone(t)
	assert(not E.work(t, state, "coverShift", index), "accepted invalid reassignment")
	for key, value in before do
		assert(t[key] == value, "failed transfer changed " .. key)
	end
end

reject(2)
assert(E.work(t, state, "refine", 1), "initial shift")
reject(3)
assert(E.work(t, state, "workers", -1), "vacate")
reject(nil)
reject(0)
reject(4)
reject(2.5)
state.remaining = 1
for i = 1, 3 do
	reject(i)
end
state.remaining = 0
t.eta = 1
reject(3)
t.eta = 0
assert(E.work(t, state, "coverShift", 1) and E.free(t) == 0, "idle hand")
assert(E.work(t, state, "workers", -1), "second vacancy")
local ok, _, from = E.work(t, state, "coverShift", 2)
assert(ok and from == "militia" and t.militia == 0 and t.workers == 1, "guard transfer")
reject(3)
assert(E.work(t, state, "workers", -1), "third vacancy")
reject(2)
assert(E.work(t, state, "coverShift", 3) and t.drivers == 0 and t.workers == 1, "driver transfer")
assert(state.scrap == 18 and t.goods == 0, "double charge or early output")
-- Storage alone cannot be fixed by moving a hand.
t.shift, t.goods = 2, 999
reject(1)
local _, _, pause, short = E.line(t)
assert(pause and short == 0, "full shelf mistaken for missing labor")
print("PASS free hand, watch, driver, stale click, siege, caravan and storage locks")
