local E = require("../fresh/Enterprise")(require("../fresh/Pacts"))
local R = require("../fresh/Round")
local camp, run = E.new(), R.new()
local codec = E.codec(camp, R)
local legal, legacy = 0, 0
-- Build through the actual ledger for every bit pattern, highest plots first.
-- A fourth upgrade of either kind must fail without spending any scrap.
for mask = 0, 1023 do
	local t, s = E.new(), R.new()
	s.scrap = 32
	local cabins, tanks = 0, 0
	for i = 10, 1, -1 do
		if not bit32.btest(mask, 2 ^ (i - 1)) then
			continue
		end
		local cabin = i <= 5
		if cabin then
			cabins += 1
		else
			tanks += 1
		end
		local before = s.scrap
		local ok = E.work(t, s, if cabin then "housing" else "water", i)
		local allowed = (if cabin then cabins else tanks) <= 3
		assert(ok == allowed, "upgrade eligibility " .. mask)
		assert(before - s.scrap == (if ok then (if cabin then 4 else 3) else 0), "plot charged incorrectly")
	end
	local save = E.codec(t, R).save(s)
	local canonical = 2 ^ cabins - 1 + 32 * (2 ^ tanks - 1)
	if cabins > 3 or tanks > 3 then
		t.plots = mask
		assert(not codec.load(E.codec(t, R).save(s)), "accepted overcapacity mask " .. mask)
		continue
	end
	legal += 1
	assert(t.housing == 3 + 3 * cabins and t.water == 3 + 3 * tanks, "capacity mismatch")
	assert(E.layout(t) == mask, "wrong layout after construction")
	if mask == canonical then
		legacy += 1
		assert(save:sub(1, 4) == (if mask == 0 then "STR1" else "STR2"), "legacy encoding changed")
		if mask > 0 then
			t.plots = mask
			assert(not codec.load(E.codec(t, R).save(s)), "noncanonical explicit mask")
		end
	else
		assert(save:sub(1, 4) == "STR6", "missing custom layout")
		local corrupted = bit32.bxor(mask, 1)
		assert(not codec.load((save:gsub("%d+$", tostring(corrupted)))), "capacity mismatch accepted")
	end
	local decoded = codec.load(save)
	assert(decoded, "load failed " .. mask)
	codec.restore(run, decoded)
	assert(E.layout(camp) == mask and codec.save(run) == save, "restore drift " .. mask)
end
assert(legal == 676 and legacy == 16, "unexpected mask coverage")
print("PASS 676 layouts including 16 legacy defaults, 348 overcapacity masks rejected")

local t, s = E.new(), R.new()
local c = E.codec(t, R)
s.scrap = 20
assert(E.work(t, s, "housing") and E.work(t, s, "water"), "automatic build")
local old = c.save(s)
assert(E.layout(t) == 33 and old:sub(1, 4) == "STR2", "default placement")
assert(E.work(t, s, "moveSite", 16 + 5) and E.work(t, s, "moveSite", 6 * 16 + 10), "valid move")
local moved = c.save(s)
assert(E.layout(t) == 528 and s.scrap == 13, "move changed cost or mask")
local function reject(action, index)
	assert(not E.work(t, s, action, index) and c.save(s) == moved, "invalid action changed save")
end
for _, id in
	{ 0, 1, -1, 1.5, 171, math.huge, 0 / 0, "5", false, 16 + 3, 5 * 16 + 5, 5 * 16 + 6, 10 * 16 + 1, 11 * 16 + 8 }
do
	reject("moveSite", id)
end
reject("moveSite", nil)
reject("housing", 5)
reject("housing", 6)
reject("water", 1)
reject("water", 10)
for _, suffix in { "0", "1024", "1025", "-1", "528-1", "", "1.5" } do
	assert(not c.load((moved:gsub("%d+$", suffix))), "bad plot suffix " .. suffix)
end
s.remaining = 1
reject("housing", 2)
reject("water", 7)
reject("moveSite", 5 * 16 + 1)
s.remaining = 0
assert(E.work(t, s, "moveSite", 5 * 16 + 1) and E.work(t, s, "moveSite", 10 * 16 + 6), "return to original plots")
assert(c.save(s) == old, "original code not recovered")
print("PASS relocation, malformed requests, siege lock and canonical restore")
