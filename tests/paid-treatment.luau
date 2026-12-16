-- One camp medkit can be bought and used atomically, optionally filling a post.
local E = require("../fresh/Enterprise")(require("../fresh/Pacts"))
local Round = require("../fresh/Round")
local posts = { "workers", "militia", "drivers" }

local function patient()
	local t = E.new()
	t.caps = 6
	E.breach(t, 1)
	assert(t.injured == 1 and E.free(t) == 0 and t.medkits == 0, "expected one patient and no free hand")
	return t, Round.new()
end

local function unchanged(before, after)
	for k, value in before do
		assert(after[k] == value, "failed transaction changed " .. k)
	end
	for k in after do
		assert(before[k] ~= nil, "failed transaction added " .. k)
	end
end

local function reject(t, s, index)
	local town, state = table.clone(t), table.clone(s)
	assert(not E.work(t, s, "buyCare", index), "unexpected treatment at " .. tostring(index))
	unchanged(town, t)
	unchanged(state, s)
end

local function resume(t, s)
	local code = E.codec(t, Round).save(s)
	local town, state = E.new(), Round.new()
	local codec = E.codec(town, Round)
	codec.restore(state, assert(codec.load(code), "unreadable treatment checkpoint"))
	assert(codec.save(state) == code, "checkpoint drift")
	return town, state
end

for i = 0, 3 do
	local t, s = patient()
	local before = table.clone(t)
	local index = if i == 0 then nil else i
	assert(E.work(t, s, "buyCare", index), "treatment failed")
	assert(t.caps == 0 and E.stock(t, 5) == 1 and t.medkits == 0, "wrong medicine debit")
	assert(t.injured == 0 and t.recovery == 0 and E.free(t) == (if index then 0 else 1), "wrong discharge")
	for j, role in posts do
		assert(t[role] == before[role] + (if j == index then 1 else 0), "wrong post " .. role)
	end
	local town, state = resume(t, s)
	assert(town.caps == 0 and E.stock(town, 5) == 1 and town.injured == 0, "lost receipt")
	town.caps = 6
	reject(town, state, index)
end

local t, s = patient()
t.caps = 5
reject(t, s, nil)
reject(t, s, 1)
t.caps, t.medkits = 6, 1
reject(t, s, 1)
reject(t, s, nil)
t.medkits = 0
reject(t, s, 0)
reject(t, s, 4)
s.remaining = 1
for i = 1, 3 do
	reject(t, s, i)
end
local siege = table.clone(t)
assert(E.work(siege, s, "buyCare", nil) and E.free(siege) == 1, "siege blocked treatment without assignment")
s.remaining, t.eta = 0, 15
reject(t, s, 3)
for i, role in posts do
	local full = patient()
	full.housing, full.water = 9, 9
	full.population += 4 - full[role]
	full[role] = 4
	assert(E.free(full) == 0, "invalid full-post setup")
	reject(full, s, i)
end

local ward, state = patient()
ward.caps = 18
E.breach(ward, 1)
local seconds = ward.recovery
assert(E.work(ward, state, "buyCare", nil))
assert(ward.injured == 1 and ward.recovery == seconds, "second patient lost recovery timer")
ward, state = resume(ward, state)
assert(E.work(ward, state, "buyCare", 1))
assert(E.stock(ward, 5) == 0 and ward.caps == 6 and ward.medkits == 0, "last medicine not consumed")
E.breach(ward, 1)
ward, state = resume(ward, state)
reject(ward, state, 1)
reject(ward, state, nil)
print("PASS paid treatment, three posts, rollback, duplicate, last medicine and save/restore")
