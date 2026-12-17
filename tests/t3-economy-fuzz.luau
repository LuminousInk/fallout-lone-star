--!nonstrict
-- T3 regression: random play sessions against the pure camp rules.
-- Stock, roster, caps, hull and the save code must stay legal after any order of
-- jobs, production, trade, vehicle and repair actions. Deterministic seed.
local pacts = require("../fresh/Pacts")
local E = require("../fresh/Enterprise")(pacts)
local Round = require("../fresh/Round")
local codec = E.codec(E.new(), Round)

local seed = 20261216
local function rnd(n)
	seed = (seed * 1103515245 + 12345) % 2147483648
	return (seed // 65536) % n + 1
end
local ACTIONS = {
	"buyCare", "cancel", "coverShift", "deposit", "dispatch", "drivers", "engine", "fitKit", "housing", "load",
	"locker", "medkits", "militia", "moveSite", "munitions", "recover", "recoverTo", "recruit", "refine", "sell",
	"water", "withdraw", "workers",
}
local DISTANCES = { 600, 700, 800, 900, 1000, 1100, 1200 }

local function legal(t, s, label)
	for _, name in { "population", "housing", "water", "militia", "workers", "drivers", "injured", "goods", "ammo", "caps", "ore" } do
		local v = t[name]
		assert(type(v) == "number" and v == v and v >= 0 and v < math.huge, label .. " illegal " .. name .. " " .. tostring(v))
	end
	assert(t.goods <= 999 and t.ammo <= 999 and t.caps <= 999999, label .. " stock over cap")
	assert(E.free(t) >= 0, label .. " more posts than settlers " .. E.free(t))
	assert(s.scrap >= 0 and s.scrap <= 999999, label .. " scrap " .. tostring(s.scrap))
	assert(s.hull >= 0 and s.hull <= 100, label .. " hull " .. tostring(s.hull))
	assert(s.barricades >= 0 and s.barricades <= 4, label .. " fences " .. tostring(s.barricades))
end

local runs, saved = 0, 0
for session = 1, 200 do
	local t, s = E.new(), Round.new()
	t.goods, t.caps, s.scrap = rnd(8), rnd(300), rnd(40)
	for i = 1, 7 do
		if rnd(2) == 1 then
			E.clear(t, i)
		end
	end
	for step = 1, 80 do
		local label = ("session %d step %d"):format(session, step)
		local roll = rnd(10)
		if roll <= 6 then
			local action = ACTIONS[rnd(#ACTIONS)]
			local ok, err = pcall(E.work, t, s, action, rnd(9) - 2, DISTANCES, rnd(3), rnd(7), rnd(3))
			assert(ok, label .. " " .. action .. " threw: " .. tostring(err))
		elseif roll == 7 then
			assert(pcall(E.step, t), label .. " production tick threw")
		elseif roll == 8 then
			s.scrap = math.min(999999, s.scrap + rnd(6))
			Round.build(s, rnd(4))
			Round.repair(s, rnd(4), rnd(20))
		elseif roll == 9 then
			-- A wave begins only on a standing yard and the failed state is final.
			if Round.begin(s, rnd(4)) then
				assert(s.hull > 0, label .. " wave began on a fallen yard")
				s.hull = math.max(0, s.hull - rnd(40))
				s.remaining = 0
				if s.hull > 0 then
					E.victory(t, s)
				end
			end
		else
			local code = codec.save(s)
			assert(#code <= 256, label .. " save code too long " .. #code)
			local loaded = codec.load(code)
			assert(loaded, label .. " save code rejected by loader: " .. code)
			local t2, s2 = E.new(), Round.new()
			local c2 = E.codec(t2, Round)
			c2.restore(s2, c2.load(code))
			assert(c2.save(s2) == code, label .. " unstable round trip " .. code)
			saved += 1
		end
		legal(t, s, label)
		if s.hull <= 0 then
			assert(not Round.begin(s, 1) and not Round.build(s, 1) and not Round.repair(s, 1, 10), "fallen yard accepted work")
			break
		end
		runs += 1
	end
end

-- Garbage never crashes the loader and never produces a camp.
for _, bad in { "", "STR", "STR1", "STR1-", "STR1-a-b-c-d", "STR9-1-2-3", "STR1-0-0-0-100-" .. string.rep("9", 400), "../../etc", "STR1-99999999999-0-0-100" } do
	local ok, result = pcall(codec.load, bad)
	assert(ok, "loader threw on " .. bad:sub(1, 30))
	assert(not result, "hostile code accepted " .. bad:sub(1, 30))
end
for _, bad in { 12, true, {}, nil } do
	assert(pcall(codec.load, bad), "loader threw on non-string")
	assert(not codec.load(bad), "non-string accepted")
end
print(("PASS %d random camp turns, %d save round trips, hostile codes rejected"):format(runs, saved))
