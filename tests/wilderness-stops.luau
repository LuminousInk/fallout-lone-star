local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local V = rb.Vector3.new
local env = table.clone(rb)
local function load(path)
	return luau.load(fs.readFile(path .. ".luau"), { environment = env })()
end

local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local cfg = require("../fresh/Plan")(require("../fresh/Slots")(load("src/shared/WorldBibleCatalog")))
local noise = require("../strawn-world/WastelandNoise")
env.script = { Parent = { Signs = load("fresh/Signs"), RanchHouse = load("fresh/RanchHouse") } }
env.require = function(module)
	return module
end
local westMail = load("fresh/WestMail")
local sites = load("fresh/WildernessStops")
load("fresh/CopperBreaks").paint(cfg.roads)

-- Exercise real Ground.put with live kit meshes. Lune needs the two Roblox
-- model transforms and a terrain raycast supplied by the test.
rb.implementMethod("Model", "ScaleTo", function(model, scale)
	for _, part in model:GetChildren() do
		part.Size *= scale
		part.CFrame = part.CFrame.Rotation + part.CFrame.Position * scale
	end
end)
rb.implementMethod("Model", "PivotTo", function(model, frame)
	for _, part in model:GetChildren() do
		part.CFrame = frame * part.CFrame
	end
end)
local function height(x, z)
	return noise.SampleColumn(x, z, cfg.seed, cfg.craters, cfg.roads, {}, cfg.biomes).height
end

local site
local function inTile(x, z)
	return math.floor(x / 128) == math.floor(site.x / 128) and math.floor(z / 128) == math.floor(site.z / 128)
end
env.game = {
	GetService = function()
		return {
			WaitForChild = function()
				return bank
			end,
		}
	end,
}
env.workspace = {
	Terrain = {},
	Raycast = function(_, origin)
		local x, z = origin.X, origin.Z
		assert(inTile(x, z), site.name .. " sampled unbuilt terrain")
		local y = height(x, z)
		local normal = V(height(x - 2, z) - height(x + 2, z), 4, height(x, z - 2) - height(x, z + 2)).Unit
		return { Position = V(x, y, z), Normal = normal, Material = rb.Enum.Material.Ground }
	end,
}
env.RaycastParams = {
	new = function()
		return {}
	end,
}
local ground = load("fresh/Ground")

local finds = { "1 ore", "6 reserve scrap", "up to 30s care", "6 ammo", "7 scrap (hauler)" }
local expected = {
	{ "copper_adit", "Copper Breaks Adit", -1628, 744, "Adit roof" },
	{ "palo_pinto_ranch", "Palo Pinto Ranch", -2048, -960, "Ranch house", 84, -30, -15 },
	{ "brazos_diner", "Starlight Diner", -4352, 960, "Diner roof" },
	{ "phantom_diversion", "Phantom Wash Bypass", 640, -4224, "Spillway wall", 53, 33, 69 },
	{ "caliche_salvage", "Caliche Wrecker Yard", 1184, 3392, "Gantry beam", 64, 3, 23 },
}

local function shoulderGap(x, z)
	local gap = math.huge
	for _, road in cfg.roads do
		local dx, dz = road.bx - road.ax, road.bz - road.az
		local u, v = x - road.ax, z - road.az
		local t = math.clamp((u * dx + v * dz) / (dx * dx + dz * dz), 0, 1)
		gap = math.min(gap, math.sqrt((u - t * dx) ^ 2 + (v - t * dz) ^ 2) - road.halfWidth - road.shoulder)
	end
	return gap
end

assert(#sites == #expected, "Expected five survey stops")
local root = rb.Instance.new("Folder")
local survey = rb.Instance.new("StringValue")
for i, entry in expected do
	local id, name, x, z, signature, aisleX, aisleStart, aisleEnd = table.unpack(entry)
	site = sites[i]
	assert(site.id == id and site.name == name and site.x == x and site.z == z and site.kind == "wilderness", id)
	assert(not inTile(westMail.x, westMail.z), name .. " shares the West Relay tile")
	assert(not site.reserved(westMail.x, westMail.z, 0), name .. " covers West Relay")

	local calls = 0
	local model = site.build(root, ground, function(crate, objectText, action, onCycle, cacheId, alternative)
		assert(cacheId == id and alternative == finds[i], name .. " wrong alternate reward")
		assert(site.find == "4 scrap or " .. alternative, name .. " map preview")
		assert(crate.Name == "Crate" and crate.Parent.Name == name and crate:IsDescendantOf(root), name .. " crate")
		assert(objectText == name and action:find("4 scrap", 1, true), name .. " recovery prompt")
		local finish = crate:FindFirstChildWhichIsA("BasePart"):FindFirstChildOfClass("SurfaceAppearance")
		assert(finish.Color == rb.Color3.fromRGB(166, 138, 98), name .. " crate finish")
		assert(crate:HasTag("WildernessCache"), name .. " missing wildlife tag")
		assert(survey:GetAttribute("Loot_" .. id) == finish.Parent.CFrame.Position, name .. " GPS target")
		local function checkCycle(spent, deadline)
			assert(survey:GetAttribute("Restock_" .. id) == deadline, name .. " restock deadline")
			assert(crate:GetAttribute("Spent") == spent, name .. " local state")
			assert(survey:GetAttribute("Spent_" .. id) == spent, name .. " map state")
		end
		checkCycle(false)
		onCycle(true, 150.5)
		checkCycle(true, 150.5)
		onCycle(false)
		checkCycle(false)
		calls += 1
	end, survey)
	assert(calls == 1 and model.Name == name and model.Parent == root, name .. " build contract")
	assert(model:FindFirstChild(signature, true), name .. " missing landmark")
	assert(model:FindFirstChild("Enamel sign").Route.Legend.Text ~= "", name .. " missing sign")

	local solid = {}
	local leastGap = math.huge
	local westEdge, centerZ = math.huge, nil
	for _, p in model:GetDescendants() do
		if not p:IsA("BasePart") then
			continue
		end
		assert(p.Anchored and p.CanCollide == p.CanQuery, p.Name .. " physics flags")
		if p.CanCollide then
			table.insert(solid, p)
		end
		for dx = -1, 1, 2 do
			for dy = -1, 1, 2 do
				for dz = -1, 1, 2 do
					local corner = p.CFrame * (V(dx, dy, dz) * p.Size / 2)
					assert(inTile(corner.X, corner.Z), name .. " / " .. p.Name .. " crossed tile")
					assert(site.reserved(corner.X, corner.Z, 0), name .. " / " .. p.Name .. " crossed reservation")
					assert(
						not westMail.reserved(corner.X, corner.Z, 0),
						name .. " / " .. p.Name .. " overlaps West Relay"
					)
					leastGap = math.min(leastGap, shoulderGap(corner.X, corner.Z))
					if corner.X < westEdge then
						westEdge, centerZ = corner.X, corner.Z
					end
				end
			end
		end
		if
			p.Name == "Plinth"
			or p.Name == "Footing"
			or (p.Parent == model and p.Name:match(" post$"))
			or p.Name == "Adit timber"
			or p.Name == "Wrecker upright"
			or p.Name == "Stone pier"
		then
			assert(p.CanCollide and not p.CanTouch, p.Name .. " foundation collision")
			assert(p.CFrame.Y - p.Size.Y / 2 < height(p.CFrame.X, p.CFrame.Z), p.Name .. " floats")
		end
	end
	assert(leastGap > 8, string.format("%s is %.2f studs from a road shoulder", name, leastGap))
	assert(
		not site.reserved(westEdge - 32, centerZ, 0) and site.reserved(westEdge - 32, centerZ, 32),
		name .. " scatter radius"
	)

	if aisleX then
		for dx = aisleX - 2, aisleX + 2 do
			for dz = aisleStart, aisleEnd do
				for y = 1, 7, 2 do
					local point = V(x + dx, height(x + dx, z + dz) + y, z + dz)
					for _, p in solid do
						local q = p.CFrame:PointToObjectSpace(point)
						local half = p.Size / 2
						assert(
							math.abs(q.X) >= half.X or math.abs(q.Y) >= half.Y or math.abs(q.Z) >= half.Z,
							name .. " aisle blocked by " .. p.Name
						)
					end
				end
			end
		end
	end
	print("PASS", name, string.format("%.1f studs clear of the nearest road shoulder", leastGap))
end
