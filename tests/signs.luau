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
local signs = read("fresh/Signs.luau")
local model = signs.install(rb.Instance.new("Folder"), { required = required }, slots, cfg, tile)
local dryJack = read("fresh/DryJack.luau")
local scenes = signs.routeFive(cfg.roads)
local fork = rb.Vector3.new(125, 0, -4400)
local west = rb.Vector3.new(-820, 0, -4480)
local starlite = rb.Vector3.new(1200, 0, -3700)
local forecourt = rb.Vector3.new(428, 0, -4398)
local approaches = {
	["Phantom bend"] = { west, west - rb.Vector3.new(-1010, 0, -4940), "DRY JACK", "↖" },
	["Dry Jack fork"] = { fork, fork - west, "WATTZ", "↗" },
	["Dry Jack exit"] = { fork, fork - forecourt, "WATTZ", "←" },
	["Wash return"] = { fork, fork - starlite, "DRY JACK", "→" },
}
assert(#scenes == 4, "missing Route 5 guides")
for _, scene in scenes do
	local u, v = math.floor(scene.x / 128), math.floor(scene.z / 128)
	local function localGround(x, z)
		assert(math.floor(x / 128) == u and math.floor(z / 128) == v, "extra terrain at " .. scene.name)
		assert(scene.reserved(x, z, 0) and not dryJack.reserved(x, z, 10), "forecourt or scatter conflict")
		return required(x, z)
	end
	tile(u, v)
	local sign = scene.build(model, { required = localGround })
	local cf = sign.Guide.CFrame
	for _, post in sign:GetChildren() do
		if post.Name == "Post" then
			local top = cf:PointToObjectSpace(post.CFrame.Position + rb.Vector3.new(0, post.Size.Y / 2, 0))
			assert(math.abs(top.Z) + post.Size.Z / 2 < sign.Guide.Size.Z / 2, "Post pierces lettering")
			assert(math.abs(top.Y + sign.Guide.Size.Y / 2) < 0.2, "Post misses bottom edge")
		end
	end
	local junction, axis, destination, arrow = table.unpack(approaches[scene.name])
	local approach = axis.Unit
	local distance = (junction - cf.Position):Dot(approach)
	assert(distance >= 95 and distance <= 200, "too close to react at " .. scene.name)
	local lane = junction - approach * (distance + 100)
	local eye = required(lane.X, lane.Z) + rb.Vector3.new(0, 5, 0)
	for i = 1, 19 do
		local ray = eye:Lerp(cf.Position, i / 20)
		assert(ray.Y > required(ray.X, ray.Z).Y + 1, "terrain blocks " .. scene.name)
	end
	local front = cf.LookVector:Dot(-approach)
	assert(math.abs(front) > 0.999, "wrong lane")
	local found = false
	for _, panel in sign.Guide:GetChildren() do
		if (panel.Face == rb.Enum.NormalId.Front) == (front > 0) then
			for _, item in panel:GetChildren() do
				if item:IsA("TextLabel") and item.Text:find(destination, 1, true) then
					assert(item.Text:find(arrow, 1, true), "wrong turn at " .. scene.name)
					found = true
				end
			end
		end
	end
	assert(found, "missing approach at " .. scene.name)
end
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
for _, part in model:GetDescendants() do
	if not part:IsA("BasePart") then
		continue
	end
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
assert(boards == 13 and legs == 26, "Missing signs")
print("PASS 13 grounded two-sided guides, including all Dry Jack approaches and Phantom bend")
