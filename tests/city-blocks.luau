local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local function read(n)
	return require("@lune/luau").load(fs.readFile(n .. ".luau"), { environment = table.clone(rb) })()
end
local slots = read("fresh/Slots")(read("src/shared/WorldBibleCatalog"))
local plan = read("fresh/Plan")(slots)
local n = read("strawn-world/WastelandNoise")
local kit = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local env = table.clone(rb)
env.task = { wait = function() end }
local city = require("@lune/luau").load(fs.readFile("fresh/CityBlocks.luau"), { environment = env })()(kit)
local expected, actual, homeCount = 0, 0, 0
local districts = read("fresh/DistrictPlan")
local function footprint(e)
	local yaw = math.rad(if e[1] == "hall" then (e[8] or 0) elseif e[1] == "tower" then 0 else e[5])
	local c, q = math.cos(yaw), math.sin(yaw)
	local w, d
	if e[1] == "hall" then
		w, d = e[5], e[6]
	elseif e[1] == "tower" then
		w, d = e[5], e[5]
	else
		local dim = kit[e[2]]:GetAttribute("Span") * e[6]
		w, d = dim.X, dim.Z
	end
	return {
		x = e[3],
		z = e[4],
		u = { c, -q },
		v = { q, c },
		w = w * 0.5,
		d = d * 0.5,
		city = e.city,
		tag = e[2],
		entry = e,
	}
end
local function dot(u, v)
	return u[1] * v[1] + u[2] * v[2]
end
local function length(b, u)
	return b.w * math.abs(dot(u, b.u)) + b.d * math.abs(dot(u, b.v))
end
local function overlaps(a, b)
	for _, u in { a.u, a.v, b.u, b.v } do
		if math.abs((b.x - a.x) * u[1] + (b.z - a.z) * u[2]) > length(a, u) + length(b, u) then
			return false
		end
	end
	return true
end
local function gap(x, z, road)
	local dx, dz = road.bx - road.ax, road.bz - road.az
	local t = math.clamp(((x - road.ax) * dx + (z - road.az) * dz) / (dx * dx + dz * dz), 0, 1)
	return math.sqrt((x - road.ax - dx * t) ^ 2 + (z - road.az - dz * t) ^ 2) - road.halfWidth
end
local issues = 0
local function problem(...)
	issues += 1
	print(...)
end
for _, i in { 7, 8, 3, 5 } do
	local s = slots[i]
	local function h(x, z)
		return n.SampleColumn(x + s.x, z + s.z, plan.seed, plan.craters, {}, {}, plan.biomes).height
	end
	local name = ({ [7] = "Sinkhole", [5] = "Ordo", [8] = "Comanches", [3] = "Wattz" })[i]
	local lanes = {}
	local entries = districts(read("fresh/" .. name .. "Blocks"), s, lanes)
	local core = city.split(s, entries)
	expected += #entries - #core
	for _, e in core do
		assert(not e.city, "double registration")
	end
	local lots = {}
	for _, e in entries do
		if e[1] ~= "wall" then
			table.insert(lots, footprint(e))
		end
	end
	local count, worst = 0, 0
	local function pt(l)
		return string.format("%s(%d,%d)", l.tag, math.round(l.x), math.round(l.z))
	end
	for ai, a in lots do
		if not a.city or a.entry[7] == "scatter" then
			continue
		end
		count += 1
		if a.tag == "Tenement" then
			homeCount += 1
		end
		assert(city.reserved(s.x + a.x, s.z + a.z, 0), "unreserved city lot")
		for bi, b in lots do
			if a ~= b and b.entry[7] ~= "scatter" and (not b.city or ai < bi) and overlaps(a, b) then
				problem("Overlap", pt(a), pt(b))
			end
		end
		local lo, hi, minGap, alley = math.huge, -math.huge, math.huge, math.huge
		for j = -2, 2 do
			for k = -2, 2 do
				local x, z =
					a.x + 0.5 * (a.w * j * a.u[1] + a.d * k * a.v[1]), a.z + 0.5 * (a.w * j * a.u[2] + a.d * k * a.v[2])
				local y = h(x, z)
				lo, hi = math.min(lo, y), math.max(hi, y)
				for _, r in plan.roads do
					minGap = math.min(minGap, gap(s.x + x, s.z + z, r))
				end
				for _, r in lanes do
					alley = math.min(alley, gap(s.x + x, s.z + z, r))
				end
			end
		end
		if a.tag == "Tenement" then
			local bottom = math.huge
			for j = -2, 2 do
				for k = -2, 2 do
					local x, z =
						a.x + 0.49 * (a.w * j * a.u[1] + a.d * k * a.v[1]),
						a.z + 0.49 * (a.w * j * a.u[2] + a.d * k * a.v[2])
					bottom = math.min(bottom, h(x, z) - 0.51)
				end
			end
			assert(bottom <= lo, "exposed footing at " .. pt(a))
		end
		worst = math.max(worst, hi - lo)
		if hi - lo > 10 or lo < -20 then
			problem("Rise", pt(a), math.round(lo), math.round(hi))
		end
		if minGap < 3 then
			problem("Road", pt(a), math.floor(minGap))
		end
		if alley < 0 then
			problem("Alley", pt(a), math.floor(alley))
		end
	end
	print(name, count, "height span", worst, #entries - #core)
end

assert(issues == 0, "city conflicts")
assert(homeCount >= 220, "missing city blocks")
local stops, tiles = {}, {}
local function key(x, z)
	return math.floor(x / 128) * 1024 + math.floor(z / 128)
end
local ground = {}
function ground.put(_, tag, x, z, yaw, scale)
	local dim = kit[tag]:GetAttribute("Span") * scale
	local frame = rb.CFrame.new(x, 0, z) * rb.CFrame.Angles(0, math.rad(yaw), 0)
	for dx = -1, 1 do
		for dz = -1, 1 do
			local v = frame * rb.Vector3.new(dim.X * dx / 2, 0, dim.Z * dz / 2)
			assert(tiles[key(v.X, v.Z)], "prop before its surface " .. tag)
			assert(city.reserved(v.X, v.Z, 0), "scatter on " .. tag)
		end
	end
	actual += 1
end
local root = rb.Instance.new("Folder")
city.register(stops, root, ground)
local scheduler = require("../fresh/MovingCrew")(slots, function(x, z)
	local k = x * 1024 + z
	if tiles[k] then
		return false
	end
	tiles[k] = true
	return true
end, function(fn, idx)
	fn(idx)
end, function() end, stops)
local centers = {}
for _, stop in stops do
	table.insert(centers, { X = stop.x, Z = stop.z })
end
for _ = 1, 300 do
	if not scheduler(centers) then
		break
	end
end
assert(
	not scheduler(centers) and #root:GetChildren() == #stops and actual == expected,
	"street build skipped or duplicated"
)
print("PASS", homeCount, "tenements", actual - homeCount, "other kit placements", #stops, "independently loaded blocks")
