local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local function read(path)
	return require("@lune/luau").load(fs.readFile(path), { environment = table.clone(rb) })()
end
local slots = require("../fresh/Slots")(read("src/shared/WorldBibleCatalog.luau"))
local cfg = require("../fresh/Plan")(slots)
local noise = require("../strawn-world/WastelandNoise")
local function required(x, z)
	return rb.Vector3.new(x, noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height, z)
end
local tiles = {}
local function tile(u, v)
	tiles[u * 128 + v] = true
end
local model = read("fresh/Signs.luau").install(rb.Instance.new("Folder"), { required = required }, slots, cfg, tile)
local boards, legs = 0, 0
local function built(x, z)
	local u, v = math.floor(x / 128), math.floor(z / 128)
	if tiles[u * 128 + v] then
		return true
	end
	for i, r in { [1] = 3, [8] = 1, [5] = 1 } do
		local a, b = math.floor(slots[i].x / 128), math.floor(slots[i].z / 128)
		if math.abs(u - a) <= r and math.abs(v - b) <= r then
			return true
		end
	end
	return false
end
for _, part in model:GetChildren() do
	local cf = part.CFrame
	assert(not part.CanTouch and not part.CanQuery and not part.CanCollide and part.Anchored, "Unsafe sign")
	for i = -1, 1 do
		local pos = cf * rb.Vector3.new(part.Size.X * i * 0.5, 0, 0)
		assert(built(pos.X, pos.Z), "Missing terrain")
		for _, r in cfg.roads do
			local x, z = r.bx - r.ax, r.bz - r.az
			local dx, dz = pos.X - r.ax, pos.Z - r.az
			local t = math.clamp((dx * x + dz * z) / (x * x + z * z), 0, 1)
			assert(math.sqrt((dx - t * x) ^ 2 + (dz - t * z) ^ 2) > r.halfWidth + r.shoulder, "Road intrusion")
		end
	end
	if part.Name == "Guide" then
		boards += 1
		local distance, facing = math.huge, 0
		for _, r in cfg.roads do
			local axis = rb.Vector3.new(r.bx - r.ax, 0, r.bz - r.az)
			local v = cf.Position - rb.Vector3.new(r.ax, cf.Position.Y, r.az)
			local gap = (v - axis * math.clamp(v:Dot(axis) / axis:Dot(axis), 0, 1)).Magnitude
			if gap < distance then
				distance = gap
				facing = -cf.LookVector:Dot(axis.Unit)
			end
		end
		assert(facing > 0.999, "Board facing away from approach")
		assert(#part:GetChildren() == 2, "Missing return directions")
	elseif part.Name == "Post" then
		legs += 1
		local p = cf.Position
		assert(math.abs(p.Y - part.Size.Y / 2 + 2 - required(p.X, p.Z).Y) < 0.02, "Post off ground")
	end
end
assert(boards == 9 and legs == 18, "Missing signs")
print("Outbound and return boards grounded on prebuilt shoulders")
