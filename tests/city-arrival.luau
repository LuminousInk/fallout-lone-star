-- Cold arrivals, one deferred-builder resume per sweep. Keep the fixed item
-- quotas but remove clock jitter. These are queue turns, not device timings.
local fs, rb = require("@lune/fs"), require("@lune/roblox")
local load = require("@lune/luau").load
local stream = require("../fresh/StreamPass")
local plan = require("../fresh/DistrictPlan")
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local env = table.clone(rb)
env.os = {
	clock = function()
		return 0
	end,
}
env.task = { wait = coroutine.yield }
local function read(name)
	return load(fs.readFile("fresh/" .. name .. ".luau"), { environment = env })()
end
local slots = require("../fresh/Slots")(load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = env })())
local cfg = require("../fresh/Plan")(slots)
local noise = require("../strawn-world/WastelandNoise")
local scheduler, districtKit = read("MovingCrew"), read("DistrictKit")
local buildSlice = read("BuildSlice")
env.script = { Parent = { FreightSign = read("FreightSign") } }
env.require = function(module)
	return module
end

-- Use the real job lookup and waypoint publication. Stub only the GUI,
-- subscriptions and model pivot support missing in Lune.
rb.implementMethod("Model", "PivotTo", function(self, frame)
	self.WorldPivot = frame
end)
rb.implementMethod("Model", "GetPivot", function(self)
	return self.WorldPivot
end)
rb.implementMethod("Model", "GetAttributeChangedSignal", function()
	return { Connect = function() end }
end)
local jobs = table.clone(rb)
jobs.Instance = {
	new = function()
		return { Destroying = { Once = function() end } }
	end,
}
local install = load(fs.readFile("fresh/FieldJobs.luau"), { environment = jobs })()

local function arrival(index, name, westX, westZ, eastX, eastZ)
	local site = slots[index]
	-- Load modules outside the deferred builder. File reads can also yield.
	local buildDistrict = read(name)
	local valet = if index == 7 then read("Valet") else nil
	local city = read("CityBlocks")(bank)
	local entries = plan(read(name .. "Blocks"), site, {})
	local core = city.split(site, entries)
	local root, survey = rb.Instance.new("Folder"), rb.Instance.new("StringValue")
	local tiles, writes, sweep = {}, 0, 0
	local function tile(x, z, far)
		local k, target = x * 1024 + z, if far then 1 else 2
		if (tiles[k] or 0) >= target then
			return false
		end
		tiles[k] = target
		writes += 1
		return true
	end
	local function covered(x, z, w, e, n, s)
		for i = math.floor((x + w) / 128), math.floor((x + e) / 128) do
			for j = math.floor((z + n) / 128), math.floor((z + s) / 128) do
				if tiles[i * 1024 + j] ~= 2 then
					return false
				end
			end
		end
		return true
	end
	local ground = {}
	function ground.required(x, z)
		assert(covered(x, z, 0, 0, 0, 0), "model before near terrain")
		local h = noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height
		return rb.Vector3.new(x, h, z), rb.Vector3.yAxis
	end
	function ground.put(parent, key, x, z, yaw, scale)
		local model = bank[key]:Clone()
		local position = ground.required(x, z)
		local frame = rb.CFrame.new(position) * rb.CFrame.Angles(0, math.rad(yaw), 0)
		model:PivotTo(frame)
		model.Parent = parent
		return model, frame, model:GetAttribute("Span") * scale
	end
	local stops, scheduled = {}, {}
	city.register(stops, root, ground)
	local builder, buildingStreet, terrainReady, districtStart, objective, west, east, last
	local prompts = {}
	local function prompt(model)
		local key = { Parent = assert(model:FindFirstChildWhichIsA("BasePart")) }
		table.insert(prompts, key)
		return key
	end
	local function assemble(i)
		assert(i == index and terrainReady, "district before full footprint")
		districtStart = sweep
		local g, finish = buildSlice(ground, env.task.wait, env.os.clock)
		local district = buildDistrict(root, g, site, core)
		districtKit(district, g, site, core)
		if valet then
			for _, part in district:GetChildren() do
				if part.Name == "Glass" then
					part.Position = part.CFrame.Position
				end
			end
			valet(district, g, site)
		end
		finish()
		install(district, site, prompt, nil, survey)
		assert(survey:GetAttribute("Job_" .. site.key) and prompts[1].Enabled and not prompts[2].Enabled, "missing job")
		objective = sweep
	end
	local function defer(fn, i)
		assert(not builder and not scheduled[i], "concurrent or repeated builder")
		scheduled[i] = true
		local stop = stops[i - 8]
		if stop then
			assert(covered(stop.x, stop.z, table.unpack(stop.bounds)), "street before full footprint")
			buildingStreet = stop.name
		end
		builder = coroutine.create(function()
			fn(i)
			if stop then
				assert(root:FindFirstChild(stop.name), stop.name .. " incomplete")
				buildingStreet = nil
				last = sweep
				local x, z = stop.x - site.x, stop.z - site.z
				if (x - westX) ^ 2 + (z - westZ) ^ 2 <= 192 ^ 2 then
					west = west or sweep
				end
				if (x - eastX) ^ 2 + (z - eastZ) ^ 2 <= 192 ^ 2 then
					east = east or sweep
				end
			else
				assert(objective, "district did not publish its job")
			end
		end)
	end
	local dispatch = scheduler(slots, tile, defer, assemble, stops)
	local function step(players)
		sweep += 1
		local before = writes
		local pending = stream.step(stream.focus(players), tile, function(points)
			assert(#points == #players, "lost a player")
			for _, p in points do
				assert(covered(p.X, p.Z, -128, 128, -128, 128), "missing player safety ring")
			end
			local start = writes
			local active = dispatch(points)
			assert(writes - start <= 8, "exceeded shared preparation budget")
			return active
		end)
		if #players == 0 then
			assert(before == writes, "abandoned terrain advanced")
		end
		if
			not terrainReady
			and covered(site.x, site.z, -570, if index == 7 then 1360 else 570, if index == 7 then -556 else -510, 510)
		then
			terrainReady = sweep
		end
		if builder then
			local ok, err = coroutine.resume(builder)
			assert(ok, tostring(err))
			if coroutine.status(builder) == "dead" then
				builder = nil
			elseif districtStart and not objective then
				assert(#prompts == 0 and not survey:GetAttribute("Job_" .. site.key), "partial job exposed")
				assert(not ground.checkpoint, "district blocked shared terrain queries")
			end
		end
		return pending
	end
	local function visitor(x, z)
		return {
			Character = {
				FindFirstChildOfClass = function()
					return { Health = 100 }
				end,
				GetPivot = function()
					return rb.CFrame.new(site.x + x, 0, site.z + z)
				end,
			},
		}
	end
	local party = { visitor(westX, westZ) }
	assert(step(party) and not objective and not last, "expected a cold approach")
	table.insert(party, visitor(eastX, eastZ))
	repeat
		assert(step(party) and sweep < 50, "no suspended build")
	until builder
	assert(buildingStreet and not root:FindFirstChild(buildingStreet), "partial street exposed")
	local leave = sweep
	repeat
		assert(step({}) and sweep < 100, "lost in-flight build")
	until not builder
	assert(not step({}), "started a new build while absent")
	local back = sweep + 1
	while step(party) do
		assert(sweep < 200, "arrival did not drain")
	end
	assert(not step({}) and not step(party) and not builder, "re-entry requeued work")
	local lots = 0
	for _, stop in stops do
		local street = assert(root:FindFirstChild(stop.name), stop.name)
		lots += #street:GetChildren()
	end
	assert(lots == #entries - #core and #root:GetChildren() == #stops + 1, "missing or duplicate buildings")
	assert(objective and #prompts == 2 and objective < last, "distant streets blocked the job")
	assert(west and east and math.max(west, east) < districtStart, "one entrance waited behind the district")
	assert(districtStart <= terrainReady + 1, "ready district lost the next builder turn")
	print(
		string.format(
			"PASS %s sweeps: west %d, east %d, left after %d, returned %d, terrain %d, assembly %d, job %d, all streets %d",
			name,
			west,
			east,
			leave,
			back,
			terrainReady,
			districtStart,
			objective,
			last
		)
	)
end

arrival(7, "Sinkhole", -413, 67, 1200, 19)
arrival(3, "Wattz", -458, 608, 604, 307)
