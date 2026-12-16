-- Run the real finishing pass on copies of each vehicle. Only transforms are mocked.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local source = fs.readFile("fresh/Ground.luau")
local V = rb.Vector3.new
local normal = rb.Vector3.yAxis
local env = table.clone(rb)
env.game = {
	GetService = function()
		return {
			WaitForChild = function()
				return setmetatable({}, {
					__index = function(_, name)
						local original = bank[name]
						return {
							GetAttribute = function(_, key)
								return original:GetAttribute(key)
							end,
							Clone = function()
								local copy = original:Clone()
								return {
									AddTag = function(self, tag)
										self.tag = tag
									end,
									ScaleTo = function(self, s)
										self.scale = s
									end,
									GetChildren = function()
										return copy:GetChildren()
									end,
									PivotTo = function(self, cf)
										self.cf = cf
									end,
								}
							end,
						}
					end,
				})
			end,
		}
	end,
}
env.workspace = {
	Terrain = {},
	Raycast = function(_, start)
		return { Position = V(start.X, 1, start.Z), Normal = normal, Material = rb.Enum.Material.Sand }
	end,
}
env.RaycastParams = {
	new = function()
		return {}
	end,
}

local ground = luau.load(source, { environment = env })()
for _, key in { "Van", "Sedan", "Taxi", "Pickup", "Buggy", "Oxide", "Stripped", "Husk" } do
	local originals = bank[key]:GetChildren()
	local function paint(x)
		local clone = ground.put({}, key, x, 96, 0, 1, "solid")
		local parts = clone:GetChildren()
		assert(#parts == #originals, "geometry changed")
		local colors = {}
		for i, p in parts do
			local src = originals[i]
			assert(p.Name == src.Name and p.Size == src.Size, "changed vehicle part")
			if p:IsA("MeshPart") then
				assert(src.MeshId == p.MeshId, "changed vehicle mesh")
				if key == "Husk" then
					assert(p.TextureID == "" and p.Material == rb.Enum.Material.CorrodedMetal, "painted shell")
				else
					assert(src.TextureID == p.TextureID, "lost livery")
				end
			end
			table.insert(colors, p.Color:ToHex())
		end
		return table.concat(colors)
	end
	local finishes = {}
	for i = 1, 24 do
		local look = paint(60 * i)
		assert(look == paint(60 * i), "paint changed on reload")
		finishes[look] = true
	end
	local count = 0
	for _ in finishes do
		count += 1
	end
	print(key, #originals, count)
	assert(count >= 6, "too few distinct finishes")
end
