-- A stranded cargo van halfway between the Strawn cutoff and San Saba.
local face = require(script.Parent.Signs).face
local site = { name = "West Relay", x = -1994, z = -854 }
function site.reserved(x, z, radius)
	return math.abs(x - site.x) < 30 + radius and math.abs(z - site.z) < 25 + radius
end
function site.build(root, ground, rewardOre)
	local model = Instance.new("Model")
	model.Name = site.name
	local function place(key, dx, dz, yaw, mode)
		return ground.put(model, key, site.x + dx, site.z + dz, yaw, 1, mode or "solid")
	end
	place("Van", 0, 0, 58)
	place("Meter", -11, 4, 148)
	place("Drum", 24, -5, 19)
	local crate = place("Crate", 14, -8, -22)
	local _, pole = place("Pole", -13, 14, 58)
	-- A snapped stay leaves the dispatch blade hanging down toward the road.
	local function enamel(name, offset, size, color)
		local part = Instance.new("Part")
		part.Name, part.Size = name, size
		part.Anchored = true
		part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
		part.CFrame = pole * CFrame.new(0, 21, 0) * CFrame.Angles(0, 0, -0.155) * offset
		part.Material, part.Color = Enum.Material.CorrodedMetal, color
		part.Parent = model
		return part
	end
	local board = enamel("Dispatch blade", CFrame.new(9, 0, 0), Vector3.new(18, 8, 0.6), Color3.fromRGB(115, 45, 32))
	enamel("Yellow tip", CFrame.new(18.6, 0, 0), Vector3.new(1.2, 8, 0.7), Color3.fromRGB(211, 145, 46))
	face(board, Enum.NormalId.Front, "WEST RELAY", "STRAWN   ↑")
	face(board, Enum.NormalId.Back, "WEST RELAY", "SAN SABA   ↑")
	place("Brush", -15, 6, 17, "scatter")
	place("Brush", 20, -2, 117, "scatter")
	model.Parent = root
	rewardOre(crate, site.name, "Recover sorting gears · 4 scrap")
	return model
end
return site
