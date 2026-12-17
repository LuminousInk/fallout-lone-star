--!nonstrict
-- The first wave advice tells a new crew that a lost watch ends the run. Later waves stay short.
local NextStep = require("../fresh/NextStep")

local ready = { gates = 4, hull = 100, wave = 0, scrap = 0, caps = 0, remaining = 0, population = 0 }
local kind, line = NextStep.recommend(ready)
assert(kind == "wave", "ready crew should be told to start the wave, got " .. tostring(kind))
assert(line:find("Start wave 1", 1, true), "wave number missing")
assert(line:find("lost watch ends the run", 1, true), "no-retry warning missing before wave 1")

for wave = 1, 60 do
	local later = table.clone(ready)
	later.wave = wave
	local laterKind, laterLine = NextStep.recommend(later)
	assert(laterKind == "wave", "later wave advice changed")
	assert(laterLine == string.format("All four gates up. Start wave %d at the Pump.", wave + 1), "later wave text changed")
end

-- An active siege and an unbuilt gate still take priority over the warning.
local active = table.clone(ready)
active.remaining = 3
assert(select(1, NextStep.recommend(active)) == "defend", "active siege lost priority")
local early = table.clone(ready)
early.gates = 0
early.scrap = 3
assert(select(1, NextStep.recommend(early)) == "gate", "first gate lost priority")

print("PASS next step: no-retry warning before wave 1 only")
