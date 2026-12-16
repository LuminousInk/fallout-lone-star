-- Lune substitutes the terrain hit and engine model operations. The shipped
-- Ground.put handles the actual mesh offsets, placement mode and sink depth.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
rb.implementMethod("Model", "ScaleTo", function(self, scale)
	for _, p in self:GetChildren() do
		p.Size *= scale
		p.CFrame = p.CFrame.Rotation + p.CFrame.Position * scale
	end
end)
rb.implementMethod("Model", "PivotTo", function(self, cf)
	for _, p in self:GetChildren() do
		p.CFrame = cf * self.WorldPivot:ToObjectSpace(p.CFrame)
	end
	self.WorldPivot = cf
end)
rb.implementMethod("Model", "GetPivot", function(self)
	return self.WorldPivot
end)
return function(bank, sample, overlaps)
	local env = table.clone(rb)
	env.game = {
		GetService = function()
			return {
				WaitForChild = function()
					return bank
				end,
			}
		end,
	}
	env.RaycastParams = {
		new = function()
			return {}
		end,
	}
	env.workspace = {
		Terrain = {},
		GetPartBoundsInBox = overlaps,
		Raycast = function(_, origin)
			local x, z = origin.X, origin.Z
			local direction =
				rb.Vector3.new(sample(x - 2, z).Y - sample(x + 2, z).Y, 4, sample(x, z - 2).Y - sample(x, z + 2).Y)
			return { Position = sample(x, z), Normal = direction.Unit, Material = rb.Enum.Material.Ground }
		end,
	}
	return luau.load(fs.readFile("fresh/Ground.luau"), { environment = env })()
end
