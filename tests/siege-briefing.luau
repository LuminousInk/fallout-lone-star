-- Compare the workshop forecast against a real wave started on a second copy.
local Approach = require("../fresh/Approach")
local Round = require("../fresh/Round")
local Horde = require("../fresh/Horde")

local cases = 0
for mask = 0, 15 do
	local camp = Round.new()
	camp.scrap = 12
	local bonus = { West = 0, South = 0, East = 0 }
	for site, name in { "South", "East", "West", "South" } do
		if bit32.btest(mask, 2 ^ (site - 1)) then
			assert(Round.build(camp, site), "fixture build")
			bonus[name] += if name == "South" then 1 else 2
		end
	end
	for wave = 1, 50 do
		local state = table.clone(camp)
		state.wave = wave - 1
		-- A damaged camp still needs to see the full value of its fences.
		state.hull = if wave % 2 == 0 then 1 else 100
		table.freeze(state)
		for party = 1, 4 do
			local live = table.clone(state)
			assert(Round.begin(live, party), "fixture start")
			table.freeze(live)
			assert(Horde.briefing(Approach, Round, live, party, 8) == nil, "active siege preview")
			for _, warning in { 0, 8 } do
				local roster = Horde.plan(Approach, live.wave, party, live.remaining, warning)
				local brief = assert(Horde.briefing(Approach, Round, state, party, warning), "missing forecast")
				assert(brief.wave == wave and brief.total == #roster, "wrong siege or party size")
				for _, lane in Approach.lanes do
					local row = assert(brief.lanes[lane.name], "missing lane")
					local count, eta = Horde.forecast(lane, Approach.breach, {}, roster, 0)
					local strongest
					for _, unit in roster do
						if unit.lane == lane and (not strongest or unit.hp > strongest.hp) then
							strongest = unit
						end
					end
					assert(row.count == count and row.eta == eta, lane.name .. " arrival")
					assert(row.role == strongest.role, lane.name .. " threat")
					assert(row.bonus == bonus[lane.name], lane.name .. " local protection")
				end
				cases += 1
			end
		end
	end
end
print("PASS siege briefing", cases, "forecasts across 16 layouts, waves 1–50, crews 1–4 and both warning times")
