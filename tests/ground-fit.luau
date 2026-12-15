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
local foot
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
		assert(kind == "Part")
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
		assert(o.cf == cf and (o.scale or 1) == scale)
		if kind == "building" then
			assert(foot.CanCollide == nil and foot.CanTouch == false)
			assert(math.abs(foot.CFrame.Y + foot.Size.Y * 0.5 - cf.Y) < 0.001)
			for i = -1, 1 do
				for j = -1, 1 do
					local v = cf * V(i * size.X * 0.49, 0, j * size.Z * 0.49)
					local y = h(v.X, v.Z)
					assert(y <= cf.Y and y > cf.Y - foot.Size.Y)
				end
			end
		elseif kind ~= "upright" then
			local target = if name == "Pole" or name == "Snag" then V(0, 1, 0):Lerp(normal, 0.12).Unit else normal
			assert(cf.UpVector:Dot(target) > 0.999)
			if name == "Brush" then
				assert(o.tag == "WindShake")
			end
		end
		n += 1
	end
end
print("PASS", n, "ground transforms on synthetic slope")
