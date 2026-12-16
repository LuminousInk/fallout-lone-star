-- Run from rebuild with lune run tests/structure-support.luau.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local V, F = rb.Vector3.new, rb.CFrame.new
local function load(name)
	return luau.load(fs.readFile("fresh/" .. name .. ".luau"), { environment = table.clone(rb) })()
end
local kit = load("DistrictKit")
local function assemble(kind, x, z, w, d, h, yaw, height)
	local site = { key = "mission", x = 100, z = 235 }
	local basis = F(site.x + x, 0, site.z + z) * rb.CFrame.Angles(0, math.rad(yaw), 0)
	local function required(wx, wz)
		local p = basis:PointToObjectSpace(V(wx, 0, wz))
		return V(wx, height(p.X, p.Z), wz)
	end
	local rubble = {}
	local function put(_, key, wx, wz)
		return {
			PivotTo = function(_, cf)
				local pos = cf.Position
				assert((V(wx, 0, wz) - V(pos.X, 0, pos.Z)).Magnitude < 0.01, "rubble shifted after placement")
				table.insert(rubble, { key = key, cf = cf })
			end,
		}
	end
	local root = rb.Instance.new("Folder")
	kit(root, { required = required, put = put }, site, { { "hall", kind, x, z, w, d, h, yaw } })
	local model = root[kind]
	local plinth = model.Plinth
	local deck = plinth.CFrame * F(0, plinth.Size.Y / 2, 0)
	assert(plinth.Anchored and plinth.CanCollide and plinth.CanQuery and not plinth.CanTouch, "plinth collision")
	return model, deck, rubble, required
end

local function contains(part, point, margin)
	local p = part.CFrame:PointToObjectSpace(point)
	local half = part.Size / 2 + V(margin, margin, margin)
	return math.abs(p.X) <= half.X and math.abs(p.Y) <= half.Y and math.abs(p.Z) <= half.Z
end

local function checkPilasters(model, deck, long, short, turn)
	local edge = if turn then deck * rb.CFrame.Angles(0, math.pi / 2, 0) else deck
	local rows = { {}, {} }
	for _, p in model:GetChildren() do
		if p.Name == "RetainingPilaster" then
			assert(p.Anchored and p.CastShadow and not p.CanCollide and not p.CanQuery and not p.CanTouch, p.Name)
			local pos = edge:PointToObjectSpace(p.CFrame.Position)
			local side = if pos.Z < 0 then -1 else 1
			local row = rows[if side < 0 then 1 else 2]
			assert(math.abs(math.abs(pos.Z) - short / 2 - 0.65) < 0.01, "pilaster off long edge")
			assert(p.CFrame.UpVector:Dot(edge.ZVector) * side < 0, "pilaster leans away")
			local innerBottom = p.CFrame * V(0, -p.Size.Y / 2 + 0.5, -side * p.Size.Z / 2)
			assert(contains(model.Plinth, innerBottom, 0.01), "pilaster detached from plinth")
			table.insert(row, pos.X)
		end
	end
	for _, row in rows do
		table.sort(row)
		assert(#row >= 3 and math.abs(row[1] + long / 2 - 1.1) < 0.01, "pilaster row start")
		assert(math.abs(row[#row] - long / 2 + 1.1) < 0.01, "pilaster row end")
		for i = 2, #row do
			assert(row[i] - row[i - 1] <= 18.01, "pilaster spacing")
		end
	end
end
local flat = function()
	return 30
end
local level = assemble("canopy", 0, 0, 64, 32, 16, 29, flat)
assert(level:FindFirstChild("Threshold"), "short threshold missing")
assert(not level:FindFirstChild("RetainingPilaster") and not level:FindFirstChild("Ramp"), "flat entrance changed")
local narrow, narrowDeck = assemble("chapel", 0, 0, 64, 94, 22, 37, function(x, z)
	return flat() + x * 0.12 - z * 0.26
end)
checkPilasters(narrow, narrowDeck, 94, 64, true)

for _, direction in { -1, 1 } do
	local motel, deck, _, ground = assemble("motel", 0, 0, 96, 48, 23, 37, function(x, z)
		return flat() + direction * x * 0.075 - (z + 19) * 0.28
	end)
	checkPilasters(motel, deck, 96, 48, false)
	local ramp, landing = motel.Ramp, motel["Threshold landing"]
	assert(not motel:FindFirstChild("Threshold"), "straight ramp still present on tall threshold")
	assert(ramp.CanCollide and ramp.CanQuery and landing.CanCollide and landing.CanQuery, "folded threshold collision")
	assert(math.abs(ramp.CFrame.LookVector:Dot(deck.ZVector)) < 0.001, "folded ramp crosses frontage")
	assert((ramp.CFrame.Position - deck.Position):Dot(deck.XVector) * direction > 0, "ramp chose steeper side")
	for _, p in { ramp, landing } do
		for x = -1, 1, 2 do
			for z = -1, 1, 2 do
				local corner = p.CFrame * V(x * p.Size.X / 2, p.Size.Y / 2, z * p.Size.Z / 2)
				assert(deck:PointToObjectSpace(corner).Z <= 34.01, "folded entrance projects past ten studs")
			end
		end
	end

	local function walk(a, b)
		local steps = math.ceil((b - a).Magnitude)
		local previous
		for i = 0, steps do
			local p = deck * a:Lerp(b, i / steps)
			local floor = ground(p.X, p.Z).Y
			for _, surface in { ramp, landing, motel.Plinth } do
				local up = surface.CFrame.UpVector
				local y = p.Y + ((surface.CFrame.Position - p):Dot(up) + surface.Size.Y / 2) / up.Y
				if contains(surface, V(p.X, y, p.Z), 0.001) then
					floor = math.max(floor, y)
				end
			end
			assert(not previous or math.abs(previous - floor) < 0.5, "step on folded entrance")
			for _, part in motel:GetChildren() do
				if part:IsA("BasePart") and part.CanCollide then
					for h = 1, 7 do
						assert(not contains(part, V(p.X, floor + h, p.Z), 0.12), "blocked at " .. part.Name)
					end
				end
			end
			previous = floor
		end
	end
	for offset = -2, 2, 2 do
		walk(V(direction * 50, 0, 27.4 + offset), V(0, 0, 27.4 + offset))
		walk(V(offset, 0, 27.4), V(offset, 0, 21))
	end
end

local canopy, canopyDeck = assemble("canopy", 0, 0, 64, 48, 16, 37, function(_, z)
	return flat() - (z + 19) * 0.28
end)
local entry = canopyDeck:PointToObjectSpace(canopy["Threshold landing"].CFrame.Position).X
assert(math.abs(entry) > 6, "folded canopy entrance faces center column")
for _, part in canopy:GetChildren() do
	if part.Name == "Column" then
		for offset = -2, 2 do
			assert(not contains(part, canopyDeck * V(entry + offset, 3.5, 22), 0.12), "blocked canopy entry")
		end
	end
end

local ruin, deck, rubble = assemble("works", -80, -340, 72, 48, 22, 29, function(x, z)
	return flat() + x * 0.03 - z * 0.12
end)
local slab, post = ruin.Landing, ruin["Landing post"]
assert(post.CanCollide and post.Material == rb.Enum.Material.CorrodedMetal, "landing post material or collision")
assert(math.abs(deck:PointToObjectSpace(post.CFrame.Position).Y - post.Size.Y / 2) < 0.01, "post misses deck")
local cornerSupports = {
	{ ruin["Standing corner"], -6, -6 },
	{ ruin.Remnant, 6, -6 },
	{ post, -4.4, 5.5 },
	{ ruin["Exposed column"], 6, 5 },
}
for _, support in cornerSupports do
	local point = slab.CFrame * V(support[2], -slab.Size.Y / 2, support[3])
	assert(contains(support[1], point, 0.01), "landing corner lacks support")
end
assert(#rubble == 3, "missing collapse rubble")
for i, item in rubble do
	local p = deck:PointToObjectSpace(item.cf.Position)
	assert(item.key == (if i == 1 then "Talus" else "Scree"), "collapse rubble stock")
	assert(math.abs(p.Y - 0.25) < 0.01 and math.abs(p.X) < 33 and math.abs(p.Z) < 21, "rubble misses deck")
	assert(item.cf.UpVector.Y > 0.999, "rubble leans with terrain under deck")
end

local function shadows(model, names)
	local count = 0
	for _, p in model:GetDescendants() do
		if names[p.Name] then
			assert(p.CastShadow, p.Name .. " does not cast a shadow")
			count += 1
		end
	end
	return count
end
local hangar = assemble("hangar", 0, 0, 72, 48, 22, 0, flat)
local warehouse = assemble("warehouse", 0, 0, 72, 48, 22, 0, flat)
assert(shadows(level, { Deck = true }) == 1, "canopy deck")
assert(shadows(narrow, { Pitch = true, ["Patch awning"] = true }) == 3, "chapel cladding")
assert(shadows(hangar, { Vault = true }) == 8, "hangar cladding")
assert(shadows(warehouse, { Sawtooth = true }) == 3, "warehouse cladding")
local g = {
	required = function(x, z)
		return V(x, flat(), z)
	end,
	put = function() end,
}
local relay = load("RelayHut")(rb.Instance.new("Folder"), g, 100, 200)
local ore = rb.Instance.new("Folder")
load("OreCamp")(ore, g, 100, 200)
assert(shadows(relay, { Tin = true, Awning = true }) == 2, "relay roof panels")
assert(shadows(ore, { Tin = true, Porch = true, Hood = true, ["Monitor roof"] = true }) == 8, "ore roof panels")
print("PASS plinths, folded walking routes, collapse supports and debris, roof shadows")
