-- Run with lune run tests/horizon. Distances are in studs, times in seconds.
local Horizon = require("../cab/Horizon")

local function expect(actual, expected, label)
	assert(math.abs(actual - expected) < 0.0001, string.format("%s expected %.3f, got %.3f", label, expected, actual))
end

local probes = 0
local all = Horizon.coverage(function()
	probes += 1
	return true
end)
expect(all, 640, "complete view")
expect(probes, 12, "maximum probes per sweep")
for _, shoulder in { -1, 0, 1 } do
	for gap = 256, 640, 128 do
		local reach = Horizon.coverage(function(radius, side)
			return radius ~= gap or side ~= shoulder
		end)
		expect(reach, gap - 128, "first missing ring")
		assert(Horizon.limit(0, 0, 8192, reach) < gap, "visible gap")
	end
end

local clear = Horizon.limit(0, 0, 8192, 640)
local storm = Horizon.limit(1, 0, 8192, 640)
expect(clear, 608, "clear view")
expect(storm, 316, "storm peak")
expect(Horizon.limit(0.5, 0, 8192, 640), 462, "storm onset")
expect(Horizon.limit(0, 92, 8192, 640), 516, "camera behind vehicle")
expect(Horizon.limit(0, 0, 190, 640), 174, "map edge")
expect(Horizon.limit(1, 75, 200, 160), 128, "coverage tighter than storm and edge")
expect(Horizon.limit(0, 800, -3, 0), 48, "minimum at unloaded border")

-- A sudden turn into unloaded terrain must contract immediately. Returning to
-- full visibility should take the same time at different frame rates.
for _, hz in { 10, 30, 60 } do
	local dt = 1 / hz
	local view = Horizon.advance(clear, storm, dt)
	expect(view, storm, "storm contraction")
	view = Horizon.advance(view, Horizon.limit(0, 0, 8192, 192), dt)
	expect(view, 160, "coverage loss")
	for _ = 1, hz * 2 do
		view = Horizon.advance(view, clear, dt)
	end
	expect(view, 328, "two seconds of recovery")
	expect(Horizon.advance(view, clear, 0), view, "paused recovery")
	expect(Horizon.advance(view, clear, 10), clear, "recovery ceiling")
end
print("PASS horizon limits, storm timing, coverage loss and gradual recovery")

expect(Horizon.roadDust(240, 0), 0.8, "dust at yard")
expect(Horizon.roadDust(0, -560), 0.4, "dust approach")
expect(Horizon.roadDust(880, 0), 0, "clear beyond buyer")
print("PASS buyer dust falloff")
