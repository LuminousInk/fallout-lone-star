-- Build the shipped exchange so changes to the shop or van affect freight clearance.
local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local slots = require("../fresh/Slots")(
	luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
)
local plan = require("../fresh/Plan")(slots)
local sample = require("./helpers/terrain-grid")(require("../strawn-world/WastelandNoise"), plan)
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local ground = require("./helpers/job-ground")(bank, sample)
local Roadside = luau.load(fs.readFile("fresh/Roadside.luau"), { environment = table.clone(rb) })()
local root = rb.Instance.new("Folder")
Roadside.install(root, ground, function(target)
	return { Parent = target }
end, function() end)

local walls = {}
for _, part in root:GetDescendants() do
	if part:IsA("BasePart") and part.CanCollide then
		table.insert(walls, { name = part:GetFullName(), cf = part.CFrame, size = part.Size })
	end
end
assert(#walls > 0, "Dead Letter Exchange has no colliders")
require("./helpers/bypass-site")(4, slots, walls)
