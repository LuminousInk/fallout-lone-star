local E = require("../fresh/Enterprise")(require("../fresh/Pacts"))
local Round = require("../fresh/Round")
for i = 1, 7 do
	local t, s = E.new(), Round.new()
	local codec = E.codec(t, Round)
	t.goods = 4
	assert(not E.relations(t, s, i, true), "unearned aid")
	E.clear(t, i)
	local legacy = codec.save(s)
	assert(legacy:match("^STR2") and E.trust(t, i) == 1, "legacy job credit")
	assert(E.beginJob(t, i % 7 + 1), "second job")
	local jobs = codec.save(s)
	assert(jobs:match("^STR3"), "pending job code")
	assert(E.relations(t, s, i, true) and E.relations(t, s, i, true), "first donations")
	assert(not E.relations(t, s, i, true) and t.goods == 2, "overfill")
	local code = codec.save(s)
	assert(code:match("^STR4") and #code <= 256, "standing code")
	assert(not codec.load(code .. "-1") and not codec.load((code:gsub("%d+$", "16384"))), "invalid suffix")
	assert(not codec.load((code:gsub("%d+$", tostring(4 ^ (i % 7))))), "trust before clearing")
	assert(not E.relations(t, s, i, false), "full hull")
	s.hull = 60
	E.victory(t, s)
	assert(s.hull == 64, "victory bonus")
	assert(E.relations(t, s, i, false) and s.hull == 76 and E.trust(t, i) == 1, "immediate aid")
	assert(E.relations(t, s, i, true) and E.relations(t, s, i, false) and E.trust(t, i) == 0, "spent all trust")
	assert(not E.relations(t, s, i, false), "overdraft")
	local low = codec.save(s)
	for _, snapshot in { jobs, code, low, legacy } do
		codec.restore(s, assert(codec.load(snapshot), "snapshot"))
		assert(codec.save(s) == snapshot, "unstable round trip")
	end
	s.remaining = 2
	assert(not E.relations(t, s, i, true), "active siege")
	s.remaining = 0
	t.allies = if i == 1 then 4 else 1
	if i == 1 then
		assert(not E.relations(t, s, 1, true) and t.goods == 4, "rival crew")
	end
	codec.restore(s, assert(codec.load("STR1-0-0-0-100"), "first camp"))
	assert(t.rapport == 0 and E.trust(t, i) == 0, "fresh save reset")
end
print("PASS trust: seven crews, earned and spent aid, repair, rivalry, STR1-4, invalid masks")
