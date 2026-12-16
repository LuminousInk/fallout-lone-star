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
			if p.role == "Colossus" or p.role == "Bullhorn" then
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
assert(base.barricades == 0 and base.hull == 100 and base.scrap == 12, "defeat")
local boss = horde.plan(approach, 50, 4, 12)
for i, clan in { "Tank Rats", "Stampede", "Dog Boys" } do
	local hp = 16 - i * 4
	assert(not horde.call(boss, hp + 1, 10 + i), "early horn")
	assert(horde.call(boss, hp, 10 + i) == clan, "wrong clan")
	assert(not horde.call(boss, hp, 10 + i), "duplicate horn")
	local last = -1
	for _, unit in boss do
		assert(unit.at >= last, "stale dispatch order")
		if unit.index == 9 + i then
			assert(unit.at == 10 + i, "reserve held")
		end
		last = unit.at
	end
end
assert(#boss == 12, "changed roster size")
print("PASS", cases, "horde rosters, gate forecasts, reinforcements, completion and reload")
