local E = require("../fresh/Enterprise")(require("../fresh/Pacts"))
local Round = require("../fresh/Round")

local function reject(t, state, index)
	local before = table.clone(t)
	assert(not E.work(t, state, "recoverTo", index), "invalid treatment accepted")
	for key, value in before do
		assert(t[key] == value, "failed treatment changed " .. key)
	end
end

for i, role in { "workers", "militia", "drivers" } do
	local t, state = E.new(), Round.new()
	t.injured, t.recovery, t.medkits = 2, 34, 3
	t.militia, t.drivers = 0, 0
	local codec = E.codec(t, Round)
	assert(E.free(t) == 0, "fixture has spare labor")
	local count = t[role]
	assert(E.work(t, state, "recoverTo", i), "assignment rejected")
	assert(t[role] == count + 1 and t.medkits == 2 and E.free(t) == 0, "wrong treatment cost or post")
	assert(t.injured == 1 and t.recovery == 34, "second patient clock changed")
	local saved = assert(codec.load(codec.save(state)), "treatment checkpoint rejected")
	assert(E.work(t, state, "recoverTo", i), "final assignment rejected")
	assert(t[role] == count + 2 and t.medkits == 1 and t.injured == 0 and t.recovery == 0, "final patient")
	reject(t, state, i)
	codec.restore(state, saved)
	assert(t[role] == count + 1 and t.medkits == 2 and t.injured == 1 and t.recovery == 34, "restore")
	state.remaining = 1
	reject(t, state, i)
	assert(E.work(t, state, "recover") and E.free(t) == 1, "treatment without assignment during siege")
	state.remaining = 0
	t.population, t.water, t.housing = 6, 6, 6
	t[role], t.injured, t.recovery = 4, 1, 12
	reject(t, state, i)
end

local t, state = E.new(), Round.new()
t.workers, t.militia = 0, 0
t.injured, t.recovery = 1, 10
reject(t, state, 1)
t.medkits = 1
reject(t, state, nil)
for _, invalid in { 0, -1, 4, "1", true, {}, 1.5, math.huge, 0 / 0 } do
	reject(t, state, invalid)
end
t.eta, t.drivers = 7, 1
reject(t, state, 3)
assert(E.work(t, state, "recoverTo", 1) and E.free(t) == 1, "non-driver blocked by caravan")
assert(t.drivers == 1 and t.workers == 1 and t.medkits == 0, "caravan or cost changed")
print("PASS treatment and assignment, three roles, shared recovery, checkpoint, locks and atomic rejection")
