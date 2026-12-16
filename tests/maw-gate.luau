local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local env = table.clone(rb)
local function load(path)
	return luau.load(fs.readFile(path), { environment = env })()
end
local slots = require("../fresh/Slots")(load("src/shared/WorldBibleCatalog.luau"))
local cfg = require("../fresh/Plan")(slots)
local noise = require("../strawn-world/WastelandNoise")
local V = rb.Vector3.new
local function sample(x, z)
	return V(x, noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height, z)
end
local g = require("./helpers/job-ground")(bank, sample)
env.game = {
	GetService = function()
		return {
			WaitForChild = function()
				return bank
			end,
		}
	end,
}
env.script = { Parent = { Signs = load("fresh/Signs.luau") } }
env.require = function(m)
	return m
end
local site = load("fresh/MawGate.luau")
local gate = site.build(rb.Instance.new("Folder"), g)
local lane = rb.CFrame.new(-5100, 0, -4725) * rb.CFrame.Angles(0, math.atan2(550, 415), 0)

local feet, boxes = {}, {}
local lamps = 0
local deck = gate["Bridge deck"]
local highest = -math.huge
for x = -13, 13 do
	for z = -20, 20 do
		local p = lane * V(x, 0, z)
		highest = math.max(highest, sample(p.X, p.Z).Y)
	end
end
for _, p in gate:GetDescendants() do
	if not p:IsA("BasePart") then
		continue
	end
	local lo, hi, bottom = math.huge, -math.huge, math.huge
	for _, i in { -1, 1 } do
		for _, j in { -1, 1 } do
			for _, k in { -1, 1 } do
				local pt = p.CFrame * (p.Size * V(i, j, k) / 2)
				assert(site.reserved(pt.X, pt.Z, 0), p.Name)
				-- Both highway branches depart southeast from the junction.
				assert((pt.X + 5040) * 0.8 + (pt.Z + 4680) * 0.6 < -15, "Inside highway shoulder")
				local x = lane:PointToObjectSpace(pt).X
				lo, hi, bottom = math.min(lo, x), math.max(hi, x), math.min(bottom, pt.Y)
			end
		end
	end
	assert(lo > 13 or hi < -13 or bottom > highest + 12, "Pickup lane blocked by " .. p.Name)
	if p.Name == "Work light" then
		assert(
			p.SpotLight.Face == rb.Enum.NormalId.Bottom and bottom - highest < p.SpotLight.Range,
			"misaligned approach light"
		)
		lamps += 1
	elseif p.Name == "Lamp shoe" then
		assert(bottom < sample(p.CFrame.X, p.CFrame.Z).Y, "unsupported light")
	elseif p.Name == "Trestle foot" then
		assert(bottom < sample(p.CFrame.X, p.CFrame.Z).Y, "Floating support")
		table.insert(feet, p)
	elseif p.Name == "Freight box" then
		table.insert(boxes, p)
	end
end
assert(lamps == 2, "missing span lights")
assert(#feet == 12 and #boxes == 4, "missing container supports or freight boxes")
local function onTop(a, b)
	local offset = b.CFrame:PointToObjectSpace(a.CFrame.Position)
	return math.abs(offset.X) < (a.Size.X + b.Size.X) / 2
		and math.abs(offset.Z) < (a.Size.Z + b.Size.Z) / 2
		and math.abs(offset.Y - (a.Size.Y + b.Size.Y) / 2) < 0.01
end
local bearings = 0
for _, box in boxes do
	local supports = 0
	for _, foot in feet do
		if onTop(box, foot) then
			supports += 1
		end
	end
	if onTop(deck, box) then
		bearings += 1
		for _, lower in boxes do
			if onTop(box, lower) then
				supports += 1
			end
		end
		assert(supports == 1, "Unsupported upper box")
	else
		assert(supports == 6, "Missing trestle")
	end
end
assert(bearings == 2, "Bridge must bear on both stacks")
local ramp, landing = gate["Watch ramp"], gate["Watch landing"]
local lip = ramp.CFrame * V(-ramp.Size.X / 2, ramp.Size.Y / 2, 0)
local toe = ramp.CFrame * V(ramp.Size.X / 2, ramp.Size.Y / 2, 0)
assert(ramp.CanCollide and landing.CanCollide and ramp.CFrame.UpVector.Y > 0.74, "unwalkable ramp")
assert(
	math.abs(lip.Y - deck.CFrame.Y - deck.Size.Y / 2) < 0.02
		and math.abs(lip.Y - landing.CFrame.Y - landing.Size.Y / 2) < 0.02,
	"watch platform step"
)
assert(toe.Y <= sample(toe.X, toe.Z).Y + 0.1, "ramp above ground")
print("PASS Rust-Maw pickup lane, terrain supports, freight stacks, watch ramp and bridge")
