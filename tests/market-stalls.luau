local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local env = table.clone(rb)
local clock, blocked, wet, ground = 0, true, false, false
local lowRoof = false
env.os = {
	clock = function()
		return clock
	end,
}
env.workspace = {
	GetPartBoundsInBox = function(_, _, size)
		if lowRoof and size.Y > 5 then
			return { "overhang" }
		end
		return if blocked then { "warehouse" } else {}
	end,
}
local texts = {}
env.Instance = {
	new = function(kind)
		local object = {}
		if kind == "TextLabel" then
			table.insert(texts, object)
		end
		return object
	end,
}
local Freight = luau.load(fs.readFile("fresh/TruckFreight.luau"), { environment = env })()
local slots =
	require("../fresh/Slots")(luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = env })())
local data = { districts = slots, roads = require("../fresh/Plan")(slots).roads }
local route = require("../cab/Route")
local poses, prompts, calls = {}, {}, {}
local g = {
	sample = function(x, z)
		if ground then
			return rb.Vector3.new(x, 34, z), rb.Vector3.yAxis, { Name = if wet then "Water" else "Sand" }
		end
	end,
	put = function(parent, kind, x, z, _, scale, mode)
		if parent == poses[#poses] then
			assert(kind == "StreetBarrel" or kind == "Crate", "counter side stock")
			parent.sides = (parent.sides or 0) + 1
			return {}
		end
		assert(kind == "Crate" and scale < 0.7 and mode == "solid", "counter template")
		local item = {
			x = x,
			z = z,
			SetAttribute = function(self, key, value)
				self[key] = value
			end,
			AddTag = function(self, tag)
				assert(self.VendorStock ~= nil and self.VendorPost and self.VendorHub, "premature vendor tag")
				self.tag = tag
			end,
			FindFirstChildWhichIsA = function()
				return {}
			end,
			Destroy = function(self)
				self.removed = true
			end,
		}
		table.insert(poses, item)
		return item
	end,
}
local function prompt(_, _, _, callback)
	local p = { press = callback }
	p.PromptButtonHoldBegan = { Connect = function(_, fn)
		p.begin = fn
	end }
	table.insert(prompts, p)
	return p
end
local function buy(player, hub, ...)
	assert(select("#", ...) == 0, "price came from prompt")
	table.insert(calls, { player, hub })
end
local streets = luau.load(fs.readFile("fresh/CityBlocks.luau"), { environment = env })()(rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1])
for i, name in { [3] = "Wattz", [7] = "Sinkhole", [8] = "Comanches" } do
	local entries = require("../fresh/DistrictPlan")(require("../fresh/" .. name .. "Blocks"), slots[i], {})
	streets.split(slots[i], entries)
end
g.streetReserved = streets.reserved
local refresh = Freight.stalls({}, slots, g, prompt, buy)
local offer = { label = "Medkit", price = 6 }
refresh(1, offer, 2)
ground = true
refresh(1, offer, 2)
blocked = false
wet = true
refresh(1, offer, 2)
assert(#poses == 0, "counter outside terrain, inside structure or in water")
wet = false
for hub = 1, 4 do
	local pos = refresh(hub, offer, 2)
	assert(
		pos and pos == rb.Vector3.new(poses[hub].x, 34, poses[hub].z) and refresh(hub, offer, 2) == pos,
		"counter routing"
	)
	assert(#poses == hub, "duplicate bench")
	local x, z, r = Freight.zone(slots, hub)
	local bench = poses[hub]
	assert(not streets.reserved(bench.x, bench.z, 9), "street streams over counter " .. hub)
	assert(bench.sides == 2, "missing counter stock")
	local vendor = bench.VendorPost
	assert(bench.tag == "FreightVendor" and bench.VendorHub == hub and bench.VendorStock == 2, "wrong buyer")
	assert(vendor.Position.Y == 34 and (pos - vendor.Position):Dot(vendor.LookVector) > 3, "vendor behind counter")
	assert((rb.Vector3.new(x, 34, z) - vendor.Position):Dot(vendor.LookVector) > r, "vendor faces away from lane")
	local path = route.itinerary(data, { x = x, z = z, kind = "wilderness", hub = hub })
	local start = path[#path - (if hub == 4 then 2 else 1)]
	local dx, dz = x - start.x, z - start.z
	local length = math.sqrt(dx * dx + dz * dz)
	local px, pz = poses[hub].x - x, poses[hub].z - z
	if hub == 1 then
		-- Actual loaded cab center at the interchange and its diagonal to the bay.
		local approach = rb.Vector3.new(-35.26, 0, -32.30)
		local benchPoint = rb.Vector3.new(px, 0, pz)
		assert((benchPoint - rb.Vector3.new(19.54, 0, -17.40)).Magnitude > 16, "counter blocks buggy turn home")
		local closest = approach * math.clamp(benchPoint:Dot(approach) / approach:Dot(approach), 0, 1)
		assert((benchPoint - closest).Magnitude > 16, "counter blocks loaded pickup at Last Exit")
	end
	assert(math.abs(px * dz - pz * dx) / length > r + 4, "in approach lane")
	assert(math.abs(px * dx + pz * dz) / length > 24, "overlap with storm marker or unloading")
	local base = texts[hub].Text
	local notice = "New loads / +50% / Water +5"
	refresh(hub, offer, 2, notice)
	assert(texts[hub].Text == base .. "\n" .. notice and texts[hub].Parent.Size.Y.Offset == 68, "missing premium")
	local order = notice .. "\nBuyer / Apron Hands Local 9"
	refresh(hub, offer, 2, order)
	assert(texts[hub].Text == base .. "\n" .. order and texts[hub].Parent.Size.Y.Offset == 86, "missing buyer")
	refresh(hub, offer, 2)
	assert(texts[hub].Text == base and texts[hub].Parent.Size.Y.Offset == 50, "expired premium retained")
	local p = prompts[hub]
	assert(p.Enabled and p.HoldDuration > 0.7 and p.RequiresLineOfSight, "unsafe hold")
	assert(p.ActionText == "Buy / 6 Caps" and p.ObjectText == "Medkit / 2 left", "missing live price")
	local a, b = {}, {}
	p.press(a)
	p.press(a)
	p.press(b)
	assert(#calls == 2 * hub and calls[2 * hub][1] == b and calls[2 * hub][2] == hub, "duplicate or wrong hub")
	clock += 1
	refresh(hub, offer, 0)
	assert(bench.VendorStock == 0, "sold out vendor")
	p.press(a)
	assert(#calls == 2 * hub and not p.Enabled, "sold out sale")
	assert(texts[hub].Text:find("Sold out") and texts[hub].Text:find("Deliver to restock"), "missing restock hint")
	refresh(hub, { label = "Medkit", price = 4 }, 1)
	assert(bench.VendorStock == 1, "vendor not restocked")
	assert(p.Enabled and p.ActionText == "Buy / 4 Caps", "stale discount")
	refresh(hub, { label = "Medkit", price = 3, sponsor = "Wet Line" }, 1)
	assert(p.ActionText == "Trust price / 3 Caps", "unmarked discount")
	p.begin(a)
	refresh(hub, offer, 1)
	p.press(a)
	assert(#calls == 2 * hub, "charged more after discount expired during hold")
end
refresh(3, nil, 0)
prompts[3].press({})
assert(poses[3].removed and #calls == 8, "old counter charged after restore")
lowRoof = true
assert(refresh(3, offer, 2) and not poses[#poses].tag and prompts[#prompts].Enabled, "unsafe vendor or lost counter")
lowRoof = false
print(
	"PASS four roadside stalls, streamed and dry footprints, approach clearance, held price, duplicate, stock and relock"
)

-- Sample the actual county heightfield as well as the synthetic clearance cases.
local noise = require("../strawn-world/WastelandNoise")
local plan = require("../fresh/Plan")(slots)
local function sample(x, z)
	return noise.SampleColumn(x, z, plan.seed, plan.craters, {}, plan.pads, plan.biomes).height
end
g.sample = function(x, z)
	local n = rb.Vector3.new(sample(x - 2, z) - sample(x + 2, z), 4, sample(x, z - 2) - sample(x, z + 2)).Unit
	return rb.Vector3.new(x, sample(x, z), z), n, rb.Enum.Material.Sand
end
local localSites = Freight.stalls({}, slots, g, prompt, buy)
for hub = 1, 4 do
	local point = localSites(hub, offer, 2)
	assert(point, "no supported candidate at buyer " .. hub)
	assert(poses[#poses].VendorPost, "unsupported vendor at buyer " .. hub)
end
print("PASS four heightfield footprints before runtime obstacle checks")
