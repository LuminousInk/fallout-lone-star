-- Exercise the production ring loop with a simulated driver crossing tile
-- boundaries during terrain yields and a second player at another district.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local source = fs.readFile("fresh/Start.server.luau")
local ring = assert(source:match("(local function around%b().-\nend)"), "missing ring builder")
local pass = assert(
	source:match("%-%- Generate near ground.-while true do(.-)if districts%(centers%) then"),
	"missing crew pass"
)
local crew = {}
local starts = { { X = 127, Z = 127 }, { X = -2500, Z = -3100 }, { X = 3601, Z = -679 }, { X = 1100, Z = 4250 } }
local function region(x, z)
	return math.floor(x / 128), math.floor(z / 128)
end
local function key(cx, cz)
	return cx * 10000 + cz
end
for count = 1, 4 do
	local reads, loaded, landmarks = 0, {}, 0
	local function complete()
		for i = 1, count do
			local cx, cz = region(starts[i].X, starts[i].Z)
			for x = cx - 5, cx + 5 do
				for z = cz - 5, cz + 5 do
					assert(loaded[key(x, z)], string.format("player %d missing tile %d,%d", i, x, z))
				end
			end
		end
	end
	local function tile(x, z)
		loaded[key(x, z)] = true
	end
	local function landmark()
		complete()
		landmarks += 1
	end
	for i = 1, count do
		local start = starts[i]
		crew[i] = {
			Character = {
				GetPivot = function()
					reads += 1
					local shift = if next(loaded) then 130 else 0
					return { Position = { X = start.X + shift, Z = start.Z } }
				end,
			},
		}
	end
	luau.load(ring .. "\n" .. pass, {
		environment = {
			Players = {
				GetPlayers = function()
					return crew
				end,
			},
			tile = tile,
			buildNear = landmark,
		},
	})()
	complete()
	assert(landmarks == count, "missing district checks")
	assert(reads == count, "expected one position sample per player")
end
print("PASS moving crew, complete 11x11 near rings before landmarks for 1-4 players")

-- Test the actual production dispatcher independently from Roblox task timing.
-- Hold the deferred assembly callback while the writer keeps servicing other sites.
local rb = require("@lune/roblox")
local bible = luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
local slots = require("../fresh/Slots")(bible)
local scheduler = require("../fresh/MovingCrew")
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
	return { X = s.x - (if i == 4 then 1650 else 0), Z = s.z }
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
