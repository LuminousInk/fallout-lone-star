-- Sample the production height grid, including the shoulder between the two prompts.
local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local slots = require("../fresh/Slots")(
	luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
)
local plan = require("../fresh/Plan")(slots)
local sample = require("./helpers/terrain-grid")(require("../strawn-world/WastelandNoise"), plan)
local env = table.clone(rb)
env.workspace = {
	GetServerTimeNow = function()
		return 99
	end,
	GetPartBoundsInBox = function()
		return {}
	end,
}
local Freight = luau.load(fs.readFile("fresh/TruckFreight.luau"), { environment = env })()
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local ground = require("./helpers/job-ground")(bank, sample)

local function checkTraffic(truck)
	assert(truck and truck:HasTag("BypassTraffic"), "missing return traffic")
	assert(truck:HasTag("StaffedCaravan") and truck:GetAttribute("CrewNames") == "Freight driver", "empty pickup")
	local count = truck:GetAttribute("BypassCount")
	assert(count and count >= 2 and truck:GetAttribute("BypassSeconds") > 0, "empty approach")
	local parked = truck.FloorPanel.CFrame * truck:GetAttribute("BypassFloor"):Inverse()
	local last, maxGap = nil, 0
	for i = 1, count do
		local pose = truck:GetAttribute("BypassPath" .. i)
		assert(pose and pose.UpVector.Y > 0.9, "missing or tilted approach pose")
		for j = 1, 4 do
			local cf = if last then last:Lerp(pose, j / 4) else pose
			local clearance = cf.Y - sample(cf.X, cf.Z).Y
			for _, side in { -3.1, 3.1 } do
				for _, axle in { -6.4, 6.4 } do
					local wheel = cf * rb.Vector3.new(side, 0, axle)
					maxGap = math.max(maxGap, math.abs(wheel.Y - sample(wheel.X, wheel.Z).Y))
				end
			end
			assert(math.abs(clearance) < 0.5, "unsupported chassis " .. clearance)
		end
		last = pose
	end
	assert(parked.Position:FuzzyEq(last.Position, 0.01), "arrival missed unloading point")
	assert(parked.LookVector:Dot(last.LookVector) > 0.999, "arrival heading mismatch")
	assert(maxGap <= 0.85, "wheel gap " .. maxGap)
	return maxGap
end

local route = require("../cab/Route")
for hub = 1, 4 do
	local root = rb.Instance.new("Folder")
	local day, paid = hub + 1, 0
	local callbacks, kinds = {}, {}
	local g = table.clone(ground)
	g.put = function(parent, kind, ...)
		local model, basis, size = ground.put(parent, kind, ...)
		kinds[model] = kind
		return model, basis, size
	end
	local function prompt(model, _, _, callback)
		callbacks[kinds[model]] = callback
		return {}
	end
	local refresh = Freight.detour(root, slots, g, prompt)
	local function repair(id, when)
		assert(id == hub and when == day, "repair changed buyer or day")
		paid += 1
	end
	local x, z, first = refresh(hub, day, repair)
	assert(first == 1 and callbacks.StreetBarrel, "missing first marker at hub " .. hub)
	callbacks.StreetBarrel()
	assert(paid == 0, "survey credited without repair")
	local ex, ez, second = refresh(hub, day, repair)
	local finish = callbacks.Meter
	assert(second == 2 and finish, "missing repair site at hub " .. hub)
	local length = math.sqrt((ex - x) ^ 2 + (ez - z) ^ 2)
	assert(length >= 41.9 and length <= 76.2, "invalid bypass length at hub " .. hub)
	local cx, cz = Freight.zone(slots, hub)
	local path = route.itinerary({ districts = slots, roads = plan.roads }, { x = cx, z = cz, kind = "wilderness", hub = hub })
	local start = path[#path - (if hub == 4 then 2 else 1)]
	local dx, dz = cx - start.x, cz - start.z
	local function side(px, pz)
		return (px - cx) * dz - (pz - cz) * dx
	end
	assert(side(x, z) * side(ex, ez) > 0, "route crosses traffic")
	local steps, minY = math.ceil(length / 2), 1
	for j = 0, steps do
		local u = j / steps
		local _, normal = ground.sample(x + u * (ex - x), z + u * (ez - z))
		minY = math.min(minY, normal.Y)
	end
	assert(minY >= 0.9, "steep shoulder at hub " .. hub .. " normal Y " .. minY)
	finish()
	assert(paid == 1, "no repair credit")
	refresh(0, day, repair, hub)
	local gap = checkTraffic(root:FindFirstChild("Returning freight", true))
	callbacks.StreetBarrel()
	finish()
	assert(paid == 1, "old bypass prompt paid twice")
	refresh(0, day + 1, repair)
	assert(#root:GetChildren() == 0, "bypass left after rollover")
	print(string.format("PASS hub %d, %.1f studs, minimum normal Y %.3f, max wheel gap %.3f", hub, length, minY, gap))
end
