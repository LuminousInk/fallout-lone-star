local pulse = require("../fresh/Pulse")
local round = require("../fresh/Round")
for players = 1, 4 do
	local s = round.new()
	local hud = {}
	for i = 1, players do
		local ref = s
		hud[i] = function()
			return round.save(ref)
		end
	end
	assert(round.begin(s, players), "wave failed")
	local count = s.remaining
	for i = 1, count do
		local m = { hp = 2, swipe = 0, ready = 0 }
		assert(not pulse.hit(m, 0, 75, false), "through wall")
		assert(not pulse.hit(m, 0, 90, true), "too far")
		assert(not pulse.contact(m, 0, 4, false) and not pulse.contact(m, 0, 8, true), "invalid contact")
		assert(pulse.contact(m, 0, 6, true) and not pulse.contact(m, 1, 5, true), "contact debounce")
		if i % 2 == 0 then
			assert(pulse.hit(m, 2, 6, true), "near pulse")
		else
			assert(pulse.hit(m, 2, 64, true) and m.hp == 1, "first pulse")
			assert(not pulse.hit(m, 2, 64, true), "duplicate")
			assert(pulse.hit(m, 2.5, 64, true), "second pulse")
		end
		assert(m.hp == 0 and not pulse.hit(m, 3, 2, true) and not pulse.contact(m, 3, 2, true), "dead target")
		round.resolve(s, false)
	end
	assert(s.scrap == count and s.remaining == 0 and s.hull == 100, "wrong wave payout")
	round.restore(s, assert(round.load("STR1-12-3-2-73")))
	assert(round.build(s), "camp change")
	for _, view in hud do
		assert(view() == "STR1-9-3-3-73", "stale HUD data")
	end
end
print("PASS pulse range, obstruction flag, contact, shared rewards, four camp observers")
