local rules = require("../fresh/Founders")
for group, expected in
	{ Settlers = { 0, 0, 2 }, Raiders = { 2, 0, 0 }, Pilgrims = { 0, 15, 0 }, Traders = { 1, 0, 1 }, Soldiers = { 0, 8, 1 } }
do
	local join, stats = rules.new()
	assert(not join(1, "Invalid", group) and not join(1, "Scout", "Invalid"))
	for id, trade in { "Scout", "Guard", "Mechanic" } do
		local chosen, scrap = join(id, trade, if id == 1 then group else "Traders")
		assert(chosen == group and scrap == (if id == 1 then expected[3] else 0))
		assert(not join(id, "Guard", "Raiders"))
		local speed, hp, extra, saved = stats(id)
		assert(saved == trade and speed == expected[1] + (if id == 1 then 3 else 0))
		assert(hp == expected[2] + (if id == 2 then 25 else 0))
		assert(extra == (if id == 3 then 1 else 0))
	end
end
print("PASS 15 class/charter combinations, locked group, one grant, invalid choices and repeat joins")
