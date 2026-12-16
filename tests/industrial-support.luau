-- Check the assembled industrial supports against the terrain, belts and pipework.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local env = table.clone(rb)
local function load(path)
	return luau.load(fs.readFile(path), { environment = env })()
end
local slots = require("../fresh/Slots")(load("src/shared/WorldBibleCatalog.luau"))
local cfg = require("../fresh/Plan")(slots)
local noise = require("../strawn-world/WastelandNoise")
local V = rb.Vector3.new
local function sample(x, z)
	return V(x, noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height, z)
end
local ground = {
	required = sample,
	put = function()
		return { PivotTo = function() end }
	end,
}
rb.implementMethod("Model", "GetAttributeChangedSignal", function()
	return { Connect = function() end, Once = function() end }
end)
local sign = load("fresh/FreightSign.luau")
env.script = { Parent = { FreightSign = {} } }
env.require = function()
	return sign
end
local root = rb.Instance.new("Folder")
local function partsNamed(model, name)
	local parts = {}
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p.Name == name then
			table.insert(parts, p)
		end
	end
	return parts
end
local function contains(part, worldPoint)
	local p = part.CFrame:PointToObjectSpace(worldPoint)
	local h = part.Size / 2
	return math.abs(p.X) <= h.X + 0.01 and math.abs(p.Y) <= h.Y + 0.01 and math.abs(p.Z) <= h.Z + 0.01
end
local function ends(part)
	local y = part.CFrame.Y
	return y - part.Size.Y / 2, y + part.Size.Y / 2
end

local site = slots[3]
local wattz = load("fresh/Wattz.luau")(root, ground, site)
require("../fresh/DistrictPlan")(load("fresh/WattzBlocks.luau"), site, cfg.roads)
local shoes = partsNamed(wattz, "Bridge shoe")
local boots = partsNamed(wattz, "Boot")
for _, pier in partsNamed(wattz, "Pier") do
	if pier.Size.X ~= 5 then
		continue
	end
	local foot = pier.CFrame.Position
	local bottom, top = ends(pier)
	assert(bottom < sample(foot.X, foot.Z).Y and top > foot.Y, "pier misses terrain")
	local seat, boot
	for _, shoe in shoes do
		if contains(shoe, V(foot.X, top, foot.Z)) then
			seat = shoe
			break
		end
	end
	for _, base in boots do
		if (V(base.CFrame.X - foot.X, 0, base.CFrame.Z - foot.Z)).Magnitude < 0.01 then
			boot = base
			break
		end
	end
	assert(seat and boot and pier.CanCollide and boot.CanCollide, "pier needs a grounded seat")
	local radius = V(boot.Size.X, 0, boot.Size.Z).Magnitude / 2
	for _, road in cfg.roads do
		local delta = V(road.bx - road.ax, 0, road.bz - road.az)
		local offset = V(foot.X - road.ax, 0, foot.Z - road.az)
		local along = math.clamp(offset:Dot(delta) / delta:Dot(delta), 0, 1)
		local clearance = (offset - delta * along).Magnitude - road.halfWidth - road.shoulder
		assert(
			clearance > radius,
			string.format("pier clips road shoulder at (%.1f, %.1f)", foot.X - site.x, foot.Z - site.z)
		)
	end
end
local bearings = table.clone(shoes)
for _, name in { "Long span roof", "Annex transfer", "Side cladding", "Outlet belt saddle" } do
	for _, part in partsNamed(wattz, name) do
		table.insert(bearings, part)
	end
end
local sorters = partsNamed(wattz, "Overhead sorter")
assert(#sorters == 11, "missing sorter run")
local longest, terminals = 0, 0
for _, belt in sorters do
	local length = belt.Size.Z - 0.5
	local steps = math.ceil(length)
	local lastSeat, seated = 0, false
	for step = 0, steps do
		local distance = length * step / steps
		local under = belt.CFrame * V(0, -belt.Size.Y / 2, length / 2 - distance)
		for _, bearing in bearings do
			if contains(bearing, under) then
				longest = math.max(longest, distance - lastSeat)
				lastSeat, seated = distance, true
				break
			end
		end
	end
	assert(seated, "unsupported sorter run")
	longest = math.max(longest, length - lastSeat)
	if math.abs(length - 137) < 0.01 then
		assert(length - lastSeat <= 3, "unsupported south spur terminal")
		terminals += 1
	end
end
assert(longest <= 160 and terminals == 2, "sorter span exceeds 160 studs or is missing")
local saddle = wattz["Outlet belt saddle"]
local hangers = partsNamed(wattz, "Outlet belt hanger")
assert(#hangers == 2, "outlet saddle needs two hangers")
for _, hanger in hangers do
	local bottom, top = ends(hanger)
	assert(contains(saddle, V(hanger.CFrame.X, bottom, hanger.CFrame.Z)), "hanger misses outlet saddle")
	assert(contains(wattz["Outlet roof"], V(hanger.CFrame.X, top, hanger.CFrame.Z)), "hanger misses outlet roof")
end
print(
	string.format(
		"PASS Wattz bearings, both spur terminals and road shoulders (longest clear span %.1f studs)",
		longest
	)
)

local ordo = load("fresh/Ordo.luau")(root, ground, slots[5])
local beams = partsNamed(ordo, "Roof beam")
local rods = partsNamed(ordo, "Court pipe hanger")
local clamps = partsNamed(ordo, "Court pipe clamp")
local headers = partsNamed(ordo, "Header")
local lines = partsNamed(ordo, "Transfer line")
assert(#beams == 3 and #headers == 3 and #rods == 15 and #clamps == 60, "incomplete court hangers")
for _, group in { rods, clamps } do
	for _, p in group do
		assert(p.Anchored and not (p.CanCollide or p.CanTouch or p.CanQuery), "court hardware blocks traffic")
		assert(p.Material == rb.Enum.Material.CorrodedMetal, "court hardware needs corroded steel")
	end
end
for _, beam in beams do
	local pipeCount = 0
	local roofBottom = ends(beam)
	for _, line in lines do
		-- The long, straight section of each elbow passes under all three beams.
		local center = line.CFrame.Position
		local x, z = beam.CFrame.X, center.Z
		if line.Size.X < 230 or math.abs(line.CFrame.RightVector.X) < 0.999 or math.abs(z - beam.CFrame.Z) > 20 then
			continue
		end
		assert(contains(line, V(x, center.Y, z)), "court pipe misses gantry")
		local radius = line.Size.Y / 2
		local rod
		for _, candidate in rods do
			if math.abs(candidate.CFrame.X - x) < 0.01 and math.abs(candidate.CFrame.Z - z) < 0.01 then
				rod = candidate
				break
			end
		end
		assert(rod, "court pipe is missing a hanger")
		local rodBottom, rodTop = ends(rod)
		assert(roofBottom > center.Y + radius and contains(beam, V(x, rodTop, z)), "rod or pipe clips the roof beam")
		local bars, cap, saddleSeat = 0, false, false
		for _, bar in clamps do
			if math.abs(bar.CFrame.X - x) < 0.01 and math.abs(bar.CFrame.Z - z) <= radius + 0.1 then
				bars += 1
				cap = cap or contains(bar, V(x, rodBottom, z))
				saddleSeat = saddleSeat or contains(bar, V(x, center.Y - radius + 0.03, z))
				local bottom = ends(bar)
				for _, header in headers do
					if math.abs(header.CFrame.X - x) < 0.01 then
						local _, headerTop = ends(header)
						assert(bottom > headerTop, "clamp clips lower header")
					end
				end
			end
		end
		assert(bars == 4 and cap and saddleSeat, "missing connection between pipe, clamp and rod")
		for _, stay in lines do
			local p = stay.CFrame.Position
			if math.abs(stay.CFrame.RightVector.Y) > 0.999 and math.abs(p.X - x) < 0.01 then
				assert(math.abs(p.Z - z) > radius + 0.2 + stay.Size.Y / 2, "gantry stay clips a court pipe clamp")
			end
		end
		pipeCount += 1
	end
	assert(pipeCount == 5, "missing court pipe at gantry")
end
print("PASS all five Ordo court lines seated at all three gantries, clear of headers and stays")
