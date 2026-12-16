local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local env = table.clone(rb)
local function run(path)
	return require("@lune/luau").load(fs.readFile(path), { environment = env })()
end
local slots = require("../fresh/Slots")(run("src/shared/WorldBibleCatalog.luau"))
local site = slots[5]
-- Start builds ring one around slots[5] before the unit or governor appears.
local west = (math.floor(site.x / 128) - 1) * 128
local north = (math.floor(site.z / 128) - 1) * 128
local cfg = require("../fresh/Plan")(slots)
local noise = require("../strawn-world/WastelandNoise")
local function required(x, z)
	return rb.Vector3.new(x, noise.SampleColumn(x, z, cfg.seed, cfg.craters, cfg.roads, cfg.pads, cfg.biomes).height, z)
end
local model = run("fresh/CrackingUnit.luau").build(rb.Instance.new("Folder"), { required = required }, site)
local count = 0
local deck = model["Inspection deck"]
local ladder = model["Access truss"]
local top = deck.CFrame.Y + deck.Size.Y / 2
assert(ladder:IsA("TrussPart") and ladder.CanCollide, "non-climbable ladder")
assert(math.abs(ladder.CFrame.Y + ladder.Size.Y / 2 - top) < 0.01, "landing mismatch")
assert(ladder.CFrame.Y - ladder.Size.Y / 2 <= required(ladder.CFrame.X, ladder.CFrame.Z).Y, "floating truss")
assert(math.abs(ladder.CFrame.Z - 1 - deck.CFrame.Z - deck.Size.Z / 2) < 0.01, "gap at ladder")
for _, p in model:GetChildren() do
	count += 1
	assert(p.Anchored and not p.CanTouch and p.CanQuery == p.CanCollide, "physics")
	local at = p.CFrame.Position
	local half = if p:IsA("Part")
			and p.Shape == rb.Enum.PartType.Cylinder
			and math.abs(p.CFrame.RightVector.Y) > 0.9
		then rb.Vector3.new(p.Size.Y, p.Size.X, p.Size.Z) / 2
		else p.Size / 2
	assert((math.abs(at.X - site.x) + half.X) ^ 2 + (math.abs(at.Z - site.z) + half.Z) ^ 2 < 110 ^ 2, "scatter zone")
	assert(
		at.X - half.X > west and at.X + half.X < west + 384 and at.Z - half.Z > north and at.Z + half.Z < north + 384,
		"unbuilt tile"
	)
	assert(math.abs(at.X - site.x - 56) >= half.X + 4 or math.abs(at.Z - site.z + 21) >= half.Z + 4, "crate overlap")
	if p.Name == "Pier" or p.Name == "Plinth" or p.Name == "Riser" then
		assert(at.Y - half.Y < required(at.X, at.Z).Y, "floating support")
	end
	if
		p.CanCollide
		and at.Y + half.Y > top + 0.1
		and at.Y - half.Y < top + 6
		and math.abs(at.X - ladder.CFrame.X) < half.X + 1.5
	then
		assert(at.Z + half.Z < ladder.CFrame.Z - 5, "blocked landing")
	end
end
assert(count < 90, "cracking unit budget")
print("Perdido unit", count, "parts, supports, landing and governor clearance")
