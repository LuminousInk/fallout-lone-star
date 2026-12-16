-- Exercise the production ring loop with a simulated driver crossing tile
-- boundaries during terrain yields and a second player at another district.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local stream = require("../fresh/StreamPass")
local crew = {}
local starts = { { X = 127, Z = 127 }, { X = -2500, Z = -3100 }, { X = 3601, Z = -679 }, { X = 1100, Z = 4250 } }
local function region(x, z)
	return math.floor(x / 128), math.floor(z / 128)
end
local function key(cx, cz)
	return cx * 10000 + cz
end
for count = 1, 4 do
	local reads, loaded = 0, {}
	local function complete(radius)
		for i = 1, count do
			local cx, cz = region(starts[i].X, starts[i].Z)
			for x = cx - radius, cx + radius do
				for z = cz - radius, cz + radius do
					local expected = if math.max(math.abs(x - cx), math.abs(z - cz)) > 5 then 1 else 2
					assert(loaded[key(x, z)] == expected, string.format("player %d missing tile %d,%d", i, x, z))
				end
			end
		end
	end
	local writes, far, probes = 0, 0, 0
	local function tile(x, z, distant)
		probes += 1
		local k = key(x, z)
		if loaded[k] then
			return false
		end
		if distant then
			complete(5)
			far += 1
		else
			writes += 1
		end
		loaded[k] = if distant then 1 else 2
		return true
	end
	for i = 1, count do
		local start = starts[i]
		crew[i] = {
			Character = {
				FindFirstChildOfClass = function()
					return { Health = 100 }
				end,
				GetPivot = function()
					reads += 1
					local shift = if next(loaded) then 130 else 0
					return { Position = { X = start.X + shift, Z = start.Z } }
				end,
			},
		}
	end
	local focus = stream.focus(crew)
	for step = 1, 72 do
		writes, far = 0, 0
		local pending = stream.step(focus, tile, function()
			complete(1)
			if step == 1 then
				assert(writes == count * 9, "safety pass incomplete")
			end
			return false
		end)
		assert(writes <= count * (if step == 1 then 13 else 4) and far <= count * 6, "per-player tile budget exceeded")
		if not pending then
			break
		end
	end
	complete(9)
	assert(probes == count * 361, "duplicate tile scan during ring fill")
	local settled = probes
	local checks = 0
	for i = 1, 10 do
		local active = stream.step(focus, tile, function()
			checks += 1
			return i < 10
		end)
		assert(active == (i < 10), "district readiness was cached")
	end
	assert(probes == settled and checks == 10, "stationary tiles reprobed or district stalled")
	assert(reads == count, "coverage or repeated reads")
	assert(stream.focus(crew)[1].X == 257, "stale moving driver")
end
local driver = { Health = 100 }
driver.SeatPart = { Occupant = driver, AssemblyRootPart = { Position = { X = 131, Z = 0 } } }
local passenger = {
	Character = {
		FindFirstChildOfClass = function()
			return driver
		end,
		GetPivot = function()
			return { Position = { X = 127, Z = 0 } }
		end,
	},
}
assert(#stream.focus({ passenger, passenger }) == 2, "vehicle focus or deduplication")
driver.Health = 0
assert(#stream.focus({ passenger }) == 0, "dead driver held a focus")
local focusPart = {
	Position = { X = 16, Z = 0 },
	IsA = function(_, class)
		return class == "BasePart"
	end,
}
local stable = stream.focus({ { ReplicationFocus = focusPart } })
assert(stable[1] == focusPart.Position, "missing replication focus during handoff")
table.insert(stable, { X = 4096, Z = 0 })
local distantWrites = 0
stream.step(stable, function(x, _, distant)
	if distant then
		assert(x < 10, "driver spent horizon budget before near coverage")
		distantWrites += 1
		return true
	end
	return x > 20
end, function()
	return true
end)
assert(distantWrites == 6, "stationary player lost horizon")
print("PASS moving crew, 1-4 players and seat priority, 11x11 near and 19x19 skyline")

-- Test the actual production dispatcher independently from Roblox task timing.
-- Hold the deferred assembly callback while the writer keeps servicing other sites.
local rb = require("@lune/roblox")
local bible = luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
local slots = require("../fresh/Slots")(bible)
local scheduler = require("../fresh/MovingCrew")
-- A street's approach can start halfway through a tile. Terrain shares one
-- quota, but the location check must still see every character and chassis.
do
	local function rider(x, seatX)
		local human = { Health = 100 }
		if seatX then
			human.SeatPart = { Occupant = human, AssemblyRootPart = { Position = { X = seatX, Z = 960 } } }
		end
		return {
			Character = {
				FindFirstChildOfClass = function()
					return human
				end,
				GetPivot = function()
					return { Position = { X = x, Z = 960 } }
				end,
			},
		}
	end
	local outside, inside = rider(-4802), rider(-4750)
	for _, people in { { outside, inside }, { inside, outside }, { rider(-4774, -4770) } } do
		local stops, done = {}, 0
		stream.stopAt(stops, { name = "Starlight Diner", kind = "wilderness", x = -4352, z = 960 }, function()
			done += 1
		end)
		local loaded, count = {}, 0
		local function tile(x, z)
			local k = key(x, z)
			if loaded[k] then
				return false
			end
			loaded[k] = true
			count += 1
			return true
		end
		local dispatch = scheduler(slots, tile, function(fn, i)
			fn(i)
		end, nil, stops)
		stream.step(stream.focus(people), tile, dispatch)
		assert(done == 1, "nearer diner visitor hidden by shared terrain tile")
		assert(count == 14, "one occupied tile received duplicate terrain quotas")
		stream.step(stream.focus(people), tile, dispatch)
		assert(done == 1 and count == 18, "duplicate diner or doubled work on next pass")
	end
end
print("PASS both player orders and occupied chassis at a shared tile threshold")
local centers = {}
local built = {}
local assembled = {}
local pending
local writes = 0
local function write(x, z)
	local k = key(x, z)
	if built[k] then
		return false
	end
	built[k] = true
	writes += 1
	return true
end
local function defer(fn, index)
	assert(not pending, "concurrent assembly")
	pending = function()
		fn(index)
	end
end
local function assemble(index)
	assert(not assembled[index], "repeated construction")
	local site = slots[index]
	local function check(w, e, n, s)
		for x = math.floor((site.x + w) / 128), math.floor((site.x + e) / 128) do
			for z = math.floor((site.z + n) / 128), math.floor((site.z + s) / 128) do
				assert(built[key(x, z)], "assembly before all terrain")
			end
		end
	end
	check(-570, if index == 7 then 1360 else 570, if index == 7 then -556 else -510, 510)
	if index == 4 then
		check(-1450, -570, -310, 60)
	end
	assembled[index] = true
end
local step = scheduler(slots, write, defer, assemble)
local function center(i)
	local s = slots[i]
	return { X = s.x + (if i == 4 then -1650 elseif i == 7 then 1210 else 0), Z = s.z }
end
for _, i in { 2, 4, 5, 7 } do
	table.insert(centers, center(i))
end
assert(step(centers) and writes == 8, "budget on cold approaches")
for _, i in { 2, 4, 5, 7 } do
	local s = slots[i]
	local x, z = region(s.x - 570, s.z - (if i == 7 then 556 else 510))
	assert(built[key(x, z)] and built[key(x, z + 1)], "first batch starves one district")
end
assert(not step({}) and writes == 8, "abandoned districts must pause")
local busyPasses = 0
local function drain()
	for _ = 1, 120 do
		local before = writes
		local more = step(centers)
		assert(writes - before <= 8, "district batch exceeds tile limit")
		if pending then
			busyPasses += 1
			if busyPasses % 3 == 0 then
				pending()
				pending = nil
			end
		end
		if not more then
			return
		end
	end
	error("dispatcher never drained")
end
drain()
for _, i in { 2, 4, 5, 7 } do
	assert(assembled[i], "missing first-wave district")
end
centers = { center(3), center(6), center(8), center(3) }
drain()
for i = 2, 8 do
	assert(assembled[i], "missing district")
end
assert(not step(centers), "built district requeued")
print(
	"PASS bounded district preparation, shared visits, paused construction, both outlying footprints and one assembler"
)

-- A moving player promotes a previous horizon while the stationary driver
-- remains covered. Both players can cross district boundaries inside a tile.
local map, probes = {}, 0
local function writer(x, z, distant)
	local k = key(x, z)
	local level = if distant then 1 else 2
	probes += 1
	if (map[k] or 0) >= level then
		return false
	end
	map[k] = level
	return true
end
local a, b = { X = 0, Z = 0 }, { X = 4096, Z = 0 }
local function settle()
	for _ = 1, 80 do
		if not stream.step({ a, b }, writer, function()
			return false
		end) then
			return
		end
	end
	error("driver never finished streaming")
end
settle()
assert(map[key(6, 0)] == 1 and probes == 722, "bad starting ring")
a.X = 128
b.X += 70
local before = probes
local observed
stream.step({ b, a }, writer, function(points)
	observed = points[1].X
	return false
end)
assert(observed == 4166, "stale within-tile district position")
settle()
assert(
	map[key(6, 0)] == 2 and map[key(10, 0)] == 1 and probes - before == 361,
	"missed promotion or repeated stationary ring"
)
stream.step({}, writer, function()
	return false
end)
before = probes
settle()
assert(probes - before == 722, "departed players retained cursor state")
print(
	"PASS warm four-player rings skip 1444 tile probes per sweep, district checks stay live and moving crews promote horizons"
)
