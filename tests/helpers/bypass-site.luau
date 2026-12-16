-- Exercise the production bypass after district buildings and roads have streamed in.
local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local env = table.clone(rb)
env.workspace = {
	GetServerTimeNow = function()
		return 99
	end,
}
local Freight = luau.load(fs.readFile("fresh/TruckFreight.luau"), { environment = env })()

local function radius(axes, size, axis)
	return (
		math.abs(axes[1]:Dot(axis)) * size.X
		+ math.abs(axes[2]:Dot(axis)) * size.Y
		+ math.abs(axes[3]:Dot(axis)) * size.Z
	) * 0.5
end

-- Separating axes are the six face normals and nine pairs of crossed edges.
local function intersects(cf, size, wall)
	local other = wall.cf
	local delta = other.Position - cf.Position
	if delta.Magnitude > (size.Magnitude + wall.size.Magnitude) * 0.5 then
		return false
	end
	local a = { cf.RightVector, cf.UpVector, cf.LookVector }
	local b = { other.RightVector, other.UpVector, other.LookVector }
	local function separate(axis)
		return math.abs(delta:Dot(axis)) > radius(a, size, axis) + radius(b, wall.size, axis)
	end
	for i, axis in a do
		if separate(axis) or separate(b[i]) then
			return false
		end
		for _, edge in b do
			if separate(axis:Cross(edge)) then
				return false
			end
		end
	end
	return true
end

return function(hub, slots, walls)
	local plan = require("../../fresh/Plan")(slots)
	local sample = require("./terrain-grid")(require("../../strawn-world/WastelandNoise"), plan)
	local queries, lastHit = 0, "none"
	local function overlaps(_, cf, size)
		queries += 1
		for _, wall in walls do
			if intersects(cf, size, wall) then
				lastHit = wall.name .. " at " .. tostring(wall.cf.Position)
				return { { Anchored = true, CanCollide = true } }
			end
		end
		return {}
	end
	local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
	local ground = require("./job-ground")(bank, sample, overlaps)
	local root = rb.Instance.new("Folder")
	local prompts = {}
	local function prompt(model, _, _, callback)
		local key = { Enabled = true, fire = callback }
		prompts[model.Name] = key
		return key
	end
	local refresh = Freight.detour(root, slots, ground, prompt)
	local day, paid = hub + 1, 0
	local function repair(id, when)
		assert(id == hub and when == day, "wrong hub or day")
		paid += 1
	end
	local _, _, first = refresh(hub, day, repair)
	assert(first == 1 and queries > 0, "no surveyed bypass at hub " .. hub .. ", last hit " .. lastHit)
	local marker, signal = prompts["Dust detour"], prompts["Bypass signal"]
	assert(marker.Enabled and not signal.Enabled, "repair already available")
	marker.fire()
	local _, _, second = refresh(hub, day, repair)
	assert(second == 2 and not marker.Enabled and signal.Enabled and paid == 0, "repair stage unavailable")
	signal.fire()
	assert(paid == 1 and not signal.Enabled, "repair did not finish")
	local before = queries
	refresh(0, day, repair, hub)
	local truck = root:FindFirstChild("Returning freight", true)
	assert(queries > before and truck and truck:HasTag("BypassTraffic"), "return blocked by " .. lastHit)
	assert(truck:GetAttribute("BypassCount") >= 2 and truck:HasTag("StaffedCaravan"), "missing pickup route or crew")
	root:Destroy()
	print(string.format("PASS hub %d bypass survey, repair and return through %d district bounds", hub, #walls))
end
