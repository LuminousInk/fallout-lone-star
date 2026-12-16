-- Execute Ground.put from the shipped place with synthetic slopes and transform spies.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local place = rb.deserializePlace(fs.readFile(require("@lune/process").args[1] or "build/check.rbxl"))
local bank = place:GetService("ServerStorage").Salvage
local source = place:GetService("ServerScriptService").Strawn.Ground.Source
local V = rb.Vector3.new
local normal = V(-0.09, 1, 0.04).Unit
local function h(x, z)
	return 13 + x * 0.09 - z * 0.04
end
local foot, placed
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
								placed = copy
								return {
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
		return { Position = V(start.X, h(start.X, start.Z), start.Z), Normal = normal, Material = rb.Enum.Material.Sand }
	end,
}
env.RaycastParams = {
	new = function()
		return {}
	end,
}
env.Instance = {
	new = function(kind)
		assert(kind == "Part", "Expected a footing part")
		foot = {}
		return foot
	end,
}
local g = luau.load(source, { environment = env })()
local scenes = luau.load(place:GetService("ServerScriptService").Strawn.Scenes.Source)()
local n = 0
for _, scene in scenes do
	for _, item in scene do
		local name, x, z, yaw, scale, kind = unpack(item)
		local o, cf, size = g.put({}, name, x, z, yaw, scale, kind)
		assert(o.cf == cf and (o.scale or 1) == scale, "Model transform or scale mismatch")
		if kind == "building" then
			assert(
				foot.CanCollide and foot.CanQuery and foot.Anchored and foot.CanTouch == false,
				"Unexpected footing collision flags"
			)
			assert(math.abs(foot.CFrame.Y + foot.Size.Y * 0.5 - cf.Y) < 0.001, "Footing top misaligned")
			for i = -1, 1 do
				for j = -1, 1 do
					local v = cf * V(i * size.X * 0.49, 0, j * size.Z * 0.49)
					local y = h(v.X, v.Z)
					assert(y <= cf.Y and y > cf.Y - foot.Size.Y, "Footing misses terrain")
				end
			end
		elseif kind ~= "upright" then
			local target = if name == "Pole"
					or name == "Snag"
					or name == "Oak"
				then V(0, 1, 0):Lerp(normal, 0.12).Unit
				else normal
			assert(cf.UpVector:Dot(target) > 0.999, name .. " slope alignment")
			if name == "Brush" then
				local leaf = placed:FindFirstChildWhichIsA("BasePart")
				assert(leaf:HasTag("WindShake") and not leaf.CanCollide, "Missing wind mesh tag")
				assert((leaf.CFrame * leaf.PivotOffset).Position.Magnitude < 0.01, "Floating wind pivot")
			end
		end
		n += 1
	end
end
print("PASS", n, "ground transforms on synthetic slope")

for _, name in { "Rock", "Talus", "Outcrop", "Shale", "Scree", "Gravel" } do
	g.put({}, name, 40, 57, 0, 1, "scatter")
	for _, mesh in placed:GetChildren() do
		if mesh:IsA("MeshPart") and not mesh:FindFirstChildOfClass("SurfaceAppearance") then
			assert(mesh.TextureID ~= "rbxassetid://6341664856", name .. " pale atlas on placed copy")
		end
	end
	local texture = "rbxassetid://123456"
	for _, mesh in bank[name]:GetChildren() do
		if mesh:IsA("MeshPart") then
			mesh.TextureID = texture
		end
	end
	g.put({}, name, 40, 57, 0, 1, "scatter")
	for _, mesh in placed:GetChildren() do
		if mesh:IsA("MeshPart") then
			local clear = name == "Shale" and not mesh:FindFirstChildOfClass("SurfaceAppearance")
			assert(mesh.TextureID == (if clear then "" else texture), name .. " texture policy")
		end
	end
end
print("PASS rock texture preservation and shale fallback")

local transport = bank.Pickup:Clone()
for _, panel in transport:GetChildren() do
	g.finishCaravan(panel)
end
assert(transport.roof.Material == rb.Enum.Material.CorrodedMetal, "caravan roof")
assert(transport.body.Color ~= bank.Pickup.body.Color, "showroom paint")
assert(transport.glass.Transparency > 0.6 and transport.RF_door_glass.Transparency > 0.6, "crew obscured")
assert(transport.light_white.Material == rb.Enum.Material.Metal, "bright headlamps")
assert(transport.LF_wheel_trim.Material == rb.Enum.Material.CorrodedMetal, "chrome wheel")
print("PASS weathered caravan and rider visibility")
