-- Local regression suite for the shipped co-op wave and camp rules.
local rb, fs = require("@lune/roblox"), require("@lune/fs")
local luau = require("@lune/luau")
local place = rb.deserializePlace(fs.readFile(assert(require("@lune/process").args[1], "place path required")))
local server = place:GetService("ServerScriptService").Strawn
local round = luau.load(server.Round.Source)()
local horde = luau.load(server.Horde.Source)()
local approach = luau.load(server.Approach.Source)()
local value = { Scrapjaw = 6, Bullhorn = 8, Brute = 2, Wrecker = 2, Colossus = 4 }
local waves = 0
for n = 1, 4 do
	local state = round.new()
	assert(not round.begin(state, 0) and not round.begin(state, 5), "invalid party")
	for wave = 1, 50 do
		assert(round.begin(state, n) and not round.begin(state, n), "duplicate wave")
		assert(assert(round.load(round.save(state)), "invalid camp save").wave == wave - 1, "skipped incomplete wave")
		local queue = horde.plan(approach, wave, n, state.remaining)
		assert(#queue == state.remaining, "roster size")
		local expected = state.scrap
		for i, enemy in queue do
			expected += value[enemy.role] or 1
			assert(round.resolve(state, false, enemy.role) == (i == #queue), "incorrect completion")
		end
		assert(not round.resolve(state, false, "Bullhorn") and state.scrap == expected, "duplicate salvage")
		state = assert(round.load(round.save(state)), "invalid camp save")
		assert(state.wave == wave, "lost wave")
		waves += 1
	end
end
for walls = 0, 4 do
	local s = round.new()
	s.scrap = 12
	for _ = 1, walls do
		assert(round.build(s), "missing barricade")
	end
	assert(round.begin(s, 4), "wave start")
	assert(round.damage(s, "Bullhorn") == 36 - 3 * walls, "boss damage")
	assert(not round.resolve(s, true, "Wrecker") and s.hull == 75 + 3 * walls, "breach outcome")
	s.hull = 1
	assert(not round.resolve(s, true, "Bullhorn"), "defeat counted as win")
	assert(s.wave == 0 and s.remaining == 0 and s.hull == 0 and s.barricades == 0, "the yard fell with no hull")
	assert(not round.begin(s, 1) and not round.build(s) and not round.repair(s, 1, 10), "no restart, build or repair")
	assert(s.wave == 0 and s.hull == 0 and s.scrap >= 0, "refusals change nothing")
end
print("PASS", waves, "co-op waves, salvage, mid-wave reloads, breach and recovery at 0-4 barricades")
