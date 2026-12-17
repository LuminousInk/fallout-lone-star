-- Deterministic pressure, save compatibility and ETA handoff for every party size.
local horde = require("../fresh/Horde")
local approach = require("../fresh/Approach")
local round = require("../fresh/Round")
local seen = {}
local cases = 0
for party = 1, 4 do
	for wave = 1, 60 do
		local state = round.new()
		state.wave = wave - 1
		assert(round.begin(state, party), "wave rejected")
		local roster = horde.plan(approach, wave, party, state.remaining)
		assert(#roster == state.remaining and roster[1].at == 0, "no vanguard")
		local last, chiefs = -1, 0
		local first = {}
		local active = {}
		for _, p in roster do
			assert(p.at >= last and p.at < 45, "invalid delay")
			last = p.at
			assert(p.distance <= p.lane.range + 15 and math.abs(p.offset) <= 6, "unverified lane")
			local arrival = p.at + (p.distance - approach.breach) / p.speed
			assert(arrival < 85, "wave too long")
			first[p.lane.name] = math.min(first[p.lane.name] or math.huge, arrival)
			if p.role == "Colossus" or p.clan == "Boss" then
				local special = { [30] = "Scrapjaw", [50] = "Bullhorn" }
				assert(p.role == (special[wave] or "Colossus"), "wrong milestone boss")
				chiefs += 1
			end
			seen[p.role] = p.hp
		end
		assert(chiefs == (if wave % 5 == 0 then 1 else 0), "chief cadence")
		if party == 1 and wave == 1 then
			assert(first.East - first.South > 8 and first.West - first.East > 8, "solo gate rotation")
		elseif party >= 3 and wave == 1 then
			assert(first.West - first.South < 3, "crew pressure")
		end
		while #roster > 0 do
			local p = roster[1]
			local count, eta, live = horde.forecast(p.lane, approach.breach, active, roster, p.at)
			table.remove(roster, 1)
			active[p] = p
			local n, t, a = horde.forecast(p.lane, approach.breach, active, roster, p.at)
			assert(n == count and eta == t and a == live + 1, "forecast jumped on spawn")
			active[p] = nil
			local cleared = round.resolve(state, false, p.role)
			assert(cleared == (#roster == 0), "early completion")
		end
		assert(state.scrap > 0 and round.load(round.save(state)).wave == wave, "progress lost")
		cases += 1
	end
end
assert(
	seen.Scrapper == 2
		and seen.Runner == 1
		and seen.Brute == 4
		and seen.Colossus == 8
		and seen.Bullhorn == 16
		and seen.Wrecker == 3,
	"missing rank"
)
local base = round.new()
base.remaining = 4
base.barricades = 4
assert(round.damage(base, "Wrecker") == 13 and round.damage(base, "Scrapper") == 6, "breach calculation")
round.resolve(base, true, "Wrecker")
round.resolve(base, false, "Bullhorn")
round.resolve(base, false, "Colossus")
assert(base.scrap == 12 and base.hull == 87 and base.remaining == 1, "shared bonuses")
base.hull = 5
assert(round.damage(base, "Bullhorn") == 5, "overkill")
round.resolve(base, true, "Bullhorn")
assert(base.barricades == 0 and base.hull == 0 and base.wave == 0 and base.remaining == 0 and base.scrap == 12, "defeat leaves no hull")
-- Overkill past zero never leaves a negative or revived hull.
local over = round.new()
over.remaining, over.hull = 2, 4
assert(not round.resolve(over, true, "Bullhorn", 9) and over.hull == 0 and over.wave == 0, "overkill clamps at zero")
-- Bullhorn calls Tank Rats at 75% of his health, then Stampede and Dog Boys
-- together at 40%. Each reserve comes once. All three come if he falls first.
local function reserves(roster)
	local held = {}
	for _, unit in roster do
		if unit.threshold then
			held[unit.clan] = unit
		end
	end
	return held
end
local function ordered(roster, clock)
	local last = -1
	for _, unit in roster do
		assert(unit.at >= last, "stale dispatch order")
		last = unit.at
	end
	return clock
end
local boss = horde.plan(approach, 50, 4, 12)
local held = reserves(boss)
assert(held["Tank Rats"].threshold == 12 and math.abs(held.Stampede.threshold - 6.4) < 1e-9 and math.abs(held["Dog Boys"].threshold - 6.4) < 1e-9, "75% and 40% of sixteen")
assert(not horde.call(boss, 13, 10), "early first horn")
local clan, called = horde.call(boss, 12, 11)
assert(clan == "Tank Rats" and #called == 1 and called[1] == "Tank Rats", "first call releases only Tank Rats")
assert(held["Tank Rats"].at == 11 and held["Tank Rats"].threshold == nil, "first reserve released")
assert(not horde.call(boss, 12, 12) and not horde.call(boss, 7, 12), "no second horn between the thresholds")
assert(held.Stampede.threshold and held["Dog Boys"].threshold, "second reserves still held")
clan, called = horde.call(boss, 6, 13)
assert(#called == 2 and table.concat(called, "+") == "Stampede+Dog Boys" and clan == "Dog Boys", "second call releases both")
assert(held.Stampede.at == 13 and held["Dog Boys"].at == 13, "both released at the call time")
assert(not horde.call(boss, 0, 14) and not horde.call(boss, 6, 15), "every reserve is released once")
ordered(boss, 13)
-- A single heavy hit that crosses both thresholds releases all three in one call.
local rush = horde.plan(approach, 50, 4, 12)
clan, called = horde.call(rush, 5, 20)
assert(#called == 3 and table.concat(called, "+") == "Tank Rats+Stampede+Dog Boys", "one call can release everything once")
assert(not horde.call(rush, 0, 21), "nothing left to release")
-- A boss killed outright (health zero) still calls any unreleased reserve.
local dead = horde.plan(approach, 50, 4, 12)
_, called = horde.call(dead, 0, 30)
assert(#called == 3, "death releases the remaining reserves")
-- A boss that never reaches a threshold keeps them queued until the late fallback.
local patient = horde.plan(approach, 50, 4, 12)
local late = 0
for _, unit in patient do
	if unit.threshold then
		assert(unit.at >= 41 and unit.at <= 43, "fallback arrival")
		late += 1
	end
end
assert(late == 3, "three planned reserves")
-- A crew-scaled boss reports its health in base hits.
local scaled = horde.plan(approach, 50, 4, 12)
assert(not horde.call(scaled, 25 * 16 / 25 * 0.8 + 0.01, 5), "80% is not enough")
assert(horde.call(scaled, 25 * 0.75 * 16 / 25, 5) == "Tank Rats", "75% of a scaled boss")
assert(#boss == 12, "changed roster size")
print("PASS", cases, "horde rosters, gate forecasts, reinforcements, completion and reload")

-- Compare a scaling wave and a capped wave against one query per movement tick.
for _, wave in { 6, 20 } do
	for party = 1, 4 do
		local state = round.new()
		state.wave = wave - 1
		assert(round.begin(state, party))
		local calls, steps = 0, 0
		local function sample(x, z)
			calls += 1
			return { Y = 12 + x * 0.05 + z * 0.08 }
		end
		for _, p in horde.plan(approach, wave, party, state.remaining) do
			while p.distance > approach.breach do
				local x, z = approach.point(p.lane, p.distance, p.offset)
				local y = approach.elevation(p, sample)
				assert(math.abs(y - (12 + x * 0.05 + z * 0.08)) < 0.02, "off lane surface")
				steps += 1
				p.distance -= p.speed * 0.05
			end
		end
		assert(calls < steps / 3, "terrain query budget")
		print("PASS siege terrain queries", wave, party, calls, "for", steps, "movement steps")
	end
end

-- Measure interpolation error against the rebuild heightfield on all three approaches.
local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local bible = luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
local plan = require("../fresh/Plan")(require("../fresh/Slots")(bible))
local terrain = require("../strawn-world/WastelandNoise")
local function surface(x, z)
	return { Y = terrain.SampleColumn(x, z, plan.seed, plan.craters, {}, {}, plan.biomes).height }
end
local peak = 0
for _, lane in approach.lanes do
	for _, offset in { -7, 0, 7 } do
		local p = { lane = lane, offset = offset }
		for d = lane.range + 30, approach.breach, -0.5 do
			p.distance = d
			local x, z = approach.point(lane, d, offset)
			peak = math.max(peak, math.abs(approach.elevation(p, surface) - surface(x, z).Y))
		end
	end
end
assert(peak < 0.25, "siege foot height error " .. peak)
print("PASS approach heightfield peak error", peak)
