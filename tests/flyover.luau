local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local env = table.clone(rb)
local function run(path)
	return require("@lune/luau").load(fs.readFile(path), { environment = env })()
end
local fly = run("fresh/Flyover.luau")
local site = require("../fresh/Slots")(run("src/shared/WorldBibleCatalog.luau"))[8]
local noise = require("../strawn-world/WastelandNoise")
local function required(x, z)
	return rb.Vector3.new(x, noise.SampleColumn(x, z, 2294, {}, {}, {}, {}).height, z)
end
local model = fly.build(rb.Instance.new("Folder"), { required = required }, site)
local piers, asphalt, count = 0, 0, 0
local top = -math.huge
for _, part in model:GetChildren() do
	local cf, s = part.CFrame, part.Size
	local pos = cf.Position
	count += 1
	assert(part.Anchored and not part.CanTouch and part.CanCollide == part.CanQuery, "Collision flags")
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local p = cf * rb.Vector3.new(x * s.X / 2, 0, z * s.Z / 2)
			assert(p.X > 1408 and p.X < 1792 and p.Z > 1280 and p.Z < 1664, "Outside prebuilt tiles")
		end
	end
	if part.Name == "Pier" then
		piers += 1
		assert(math.abs(pos.Y - s.Y / 2 - required(pos.X, pos.Z).Y) < 0.01, "Floating pier")
		assert(math.abs(pos.X - 1604) > 23, "South road blocked")
		assert(pos.X < 1640 or pos.X > 1700, "Market blocked")
	elseif part.Name == "Asphalt" then
		asphalt += 1
		assert(part.CanCollide and math.abs(cf.RightVector.Y) < 0.35, "Deck access")
		top = math.max(top, pos.Y + s.Y / 2)
	end
end
for x = 1644, 1696, 4 do
	for z = 1494, 1530, 4 do
		assert(top - 5 - required(x, z).Y > 18, "Market headroom")
	end
end

assert(piers == 8 and asphalt == 3 and count < 120, "Span count")
print("I-20", count, "parts, deck slope, grounded piers and market clearance")
