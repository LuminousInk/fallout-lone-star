local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local env = table.clone(rb)
local yard = rb.deserializeModel(fs.readFile("yard/Boneyard.rbxm"))[1]
env.workspace = { Boneyard = yard }
local governor = luau.load(fs.readFile("fresh/Governor.luau"), { environment = env })()
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local bible = luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = env })()
local slots = require("../fresh/Slots")(bible)
local root = rb.Instance.new("Folder")
local function put(parent, id, x, z)
	local m = bank[id]:Clone()
	m.Parent = parent
	if id == "Crate" then
		assert(x == 4016 and z == 1959, "Crate coordinate changed")
		return m
	end
	assert(x == 25 and z == -56, "Control coordinate changed")
	return {
		FindFirstChildWhichIsA = function(_, class)
			return m:FindFirstChildWhichIsA(class)
		end,
		PivotTo = function(_, cf)
			assert(cf.Position.Y > 0, "Panel below turntable")
		end,
	},
		rb.CFrame.new(x, 0, z)
end
local triggers = {}
local function prompt(model, name, _, cb)
	local key = rb.Instance.new("ProximityPrompt")
	key.Enabled = true
	key.Parent = model:FindFirstChildWhichIsA("BasePart")
	triggers[name] = {
		key = key,
		fire = function(player)
			cb(player, key)
		end,
	}
	return key
end
local payout = 0
governor.install(root, { put = put }, slots, prompt, function(n)
	payout += n
end)
local crate, panel = triggers["Governor crate"], triggers["No. 6 control"]
assert(root:GetAttribute("GovernorStage") == "recover" and not panel.key.Enabled, "Initial stage")
panel.fire("B")
assert(payout == 0, "Early grant")
crate.fire("A")
crate.fire("A")
assert(root:GetAttribute("GovernorStage") == "deliver" and not crate.key.Enabled and panel.key.Enabled, "Key relay")
panel.fire("B")
panel.fire("C")
crate.fire("D")
assert(root:GetAttribute("GovernorStage") == "online" and not panel.key.Enabled and payout == 8, "Duplicate grant")
local lights, glass, curbs, roofs = 0, 0, 0, 0
for _, p in yard:GetDescendants() do
	if p:IsA("PointLight") and p.Parent.Name == "Governor feed" then
		lights += 1
	end
	if p.Name == "Glass" and p.Material == rb.Enum.Material.Neon then
		glass += 1
	end
	if p.Name == "Rooflight" and p.Material == rb.Enum.Material.Neon then
		roofs += 1
	end
	if p.Name == "Bridge curb" and p.Material == rb.Enum.Material.Neon then
		curbs += 1
	end
end
assert(lights == 3 and glass == 18 and curbs == 2 and roofs == 9, "Fixture count")
print("PASS shared governor recovery, one payout and powered fixtures", lights, glass, curbs, roofs)
return yard
