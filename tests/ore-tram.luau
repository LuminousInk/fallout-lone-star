local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local load = require("@lune/luau").load
local env = table.clone(rb)
local cfg = require("../fresh/Plan")(
	require("../fresh/Slots")(load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = env })())
)
local n = require("../strawn-world/WastelandNoise")
local V = rb.Vector3.new
local function ground(x, z)
	return V(x, n.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height, z)
end
local g = { required = ground, put = function() end }
local m = load(fs.readFile("fresh/OreTram.luau"), { environment = env })()(
	rb.Instance.new("Folder"),
	g,
	-1430,
	760,
	function() end
)
local ropes, stages, cars = 0, 0, 0
local clearance = math.huge
local profile = { surface = {}, cables = {}, parts = {} }
for x = -1550, -1300, 2 do
	table.insert(profile.surface, { x, ground(x, 852).Y })
end
for _, p in m:GetChildren() do
	if p:IsA("Beam") then
		local curve = {}
		local a, b = p.Attachment0, p.Attachment1
		local u, v = a.Parent.CFrame.Position + a.Position, b.Parent.CFrame.Position + b.Position
		local h = u + a.Axis * p.CurveSize0
		local k = v - b.Axis * p.CurveSize1
		for i = 0, 100 do
			local t = i / 100
			local s = 1 - t
			local q = u * s ^ 3 + h * (3 * t * s * s) + k * (3 * t * t * s) + v * t ^ 3
			clearance = math.min(clearance, q.Y - ground(q.X, q.Z).Y)
			if i == 42 or i == 69 then
				for _, car in m:GetChildren() do
					if car.Name == "Carriage" and (car.CFrame.Position - q).Magnitude < 0.08 then
						cars += 1
					end
				end
			end
			table.insert(curve, { q.X, q.Y })
		end
		table.insert(profile.cables, curve)
		ropes += 1
	elseif p:IsA("BasePart") then
		assert(p.Anchored and not p.CanTouch and p.CanQuery == p.CanCollide, p.Name)
		local a, b = p.CFrame * V(0, 0, -p.Size.Z / 2), p.CFrame * V(0, 0, p.Size.Z / 2)
		table.insert(profile.parts, { p.Name, a.X, a.Y, b.X, b.Y, p.Size.X, p.Size.Y })
		if p.Name == "Loading stage" then
			stages += 1
			for x = -6, 6, 3 do
				for z = -6, 6, 3 do
					assert(
						ground(p.CFrame.Position.X + x, p.CFrame.Position.Z + z).Y <= p.CFrame.Position.Y + 0.35,
						"floor intrusion"
					)
				end
			end
		elseif p.Name == "Apron" then
			assert(math.abs(p.CFrame.LookVector.Y) < 0.45, "steep apron")
		elseif p.Name == "Ore skip" then
			assert(p.CFrame.Position.Y - ground(p.CFrame.Position.X, p.CFrame.Position.Z).Y > 6, "buried skip")
		end
	end
end
assert(ropes == 2 and cars == 2 and stages == 2 and clearance > 10, "cable fit " .. cars .. " " .. clearance)
fs.writeFile("build/tram-profile.json", require("@lune/serde").encode("json", profile))
print("PASS Copper tram", cars, "cars, minimum cable clearance", clearance)
