local Pacts = require("../fresh/Pacts")
local E = require("../fresh/Enterprise")(Pacts)
local Round = require("../fresh/Round")

local cases = 0
local function check(allies, reactor, plan, room, scrap)
	local t, state = E.new(), Round.new()
	t.allies, t.reactor, t.perdidoPlan = allies, reactor, plan
	t.workers, t.population, t.water, t.housing = 4, 6, 6, 6
	t.goods, state.scrap = 999 - room, scrap
	local bonus = Pacts.effects(allies)
	-- Enumerate every affordable staffing choice independently of the inverse
	-- rounding in the quote. Only a strictly larger batch warrants more scrap.
	local best, spend, paidHands = 0, 0, 0
	for n = 1, t.workers + bonus.robots do
		local price = 2 * n - plan
		local output = math.min(room, math.floor(n * bonus.production + 0.5) + reactor)
		if price <= scrap and output > best then
			best, spend, paidHands = output, price, n
		end
	end
	local cost, batch, blocked = E.previewShift(t, state, bonus)
	assert(cost == spend and batch == best and (blocked ~= nil) == (best == 0), "bad shelf quote")
	local ok = E.work(t, state, "refine", paidHands)
	assert(ok == (best > 0) and state.scrap == scrap - spend and t.batch == best, "wrong debit")
	cases += 1
	if not ok then
		return
	end
	local _, required = E.line(t)
	assert(required == paidHands, "paid for unnecessary hands")
	if required > bonus.robots then
		local remaining = t.shift
		t.workers = required - bonus.robots - 1
		E.step(t)
		assert(t.shift == remaining and not E.assist(t, "Sorting"), "understaffed line advanced")
		t.workers += 1
	else
		t.workers = 0
	end
	for _ = 1, t.shift do
		E.step(t)
	end
	assert(t.goods == 999 - room + best and t.ammo == 3 * best and t.shift == 0, "wrong packed output")
	assert(state.scrap == scrap - spend, "charged again on resume")
end

for _, allies in { 0, 1, 3, 5, 15, 45 } do
	assert(Pacts.valid(allies), "invalid test coalition")
	for reactor = 0, 1 do
		for plan = 0, 1 do
			for room = 0, 10 do
				for scrap = 0, 12 do
					check(allies, reactor, plan, room, scrap)
				end
			end
		end
	end
end
print("PASS workshop capacity, production bonuses, reactor, robots, discounts and paid pauses", cases)
