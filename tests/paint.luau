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
										for _, part in copy:GetChildren() do
											part.CFrame = part.CFrame.Rotation + part.CFrame.Position * s
											part.Size *= s
										end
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
for _, key in { "Buggy", "Pickup" } do
	local scale = if key == "Buggy" then 0.87 else 0.82
	normal = V(0.22, 1, 0.12).Unit
	local clone, cf = ground.put({}, key, 32, 96, 23, scale, "solid")
	local count, wheels = 0, {}
	for _, part in clone:GetChildren() do
		if part.Name == "tire" then
			local p = part.CFrame.Position
			local localY = p.Y - part.Size.Y / 2
			assert(math.abs(localY) < 0.001, key .. " tire clearance " .. localY)
			local contact = cf * V(p.X, localY, p.Z)
			assert(math.abs(normal:Dot(contact - V(32, 1, 96))) < 0.001, key .. " parked tire not on slope")
			local corner = (if p.X < 0 then "L" else "R") .. (if p.Z < 0 then "F" else "R")
			wheels[corner] = p.Y
			count += 1
		end
	end
	assert(count == 4, "missing tires")
	for _, part in clone:GetChildren() do
		local corner = part.Name:match("^(%u%u)_wheel")
		if corner then
			assert(math.abs(part.CFrame.Y - wheels[corner]) < 0.01, key .. " detached " .. part.Name)
		end
	end
end
normal = rb.Vector3.yAxis
print("PASS imported tire, wheel and trim contact at buggy and pickup fleet scale")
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
