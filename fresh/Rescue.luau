-- A mine rescue crew left the emergency winch rigged beside the gorge road.
local site = { name = "Rescue 92", x = -1088, z = 4785 }
local V, F = Vector3.new, CFrame.new
local yaw = math.atan(4910 / 2020)
local basis = F(site.x, 0, site.z) * CFrame.Angles(0, yaw, 0)
function site.reserved(x, z, radius)
	local p = basis:PointToObjectSpace(V(x, 0, z))
	return math.abs(p.X) < 29 + radius and math.abs(p.Z) < 39 + radius
end
function site.build(root, g, sign)
	local model = Instance.new("Model")
	model.Name = site.name
	local function ground(x, z)
		local point = basis * V(x, 0, z)
		return g.required(point.X, point.Z)
	end
	local function place(key, x, z, angle, scale, mode)
		local p = ground(x, z)
		g.put(model, key, p.X, p.Z, math.deg(yaw) + angle, scale, mode or "solid")
	end
	local oxide, ochre, steel = Color3.fromRGB(128, 63, 38), Color3.fromRGB(202, 151, 61), Color3.fromRGB(66, 69, 66)
	local function bar(name, cf, size, tint, solid)
		local p = Instance.new("Part")
		p.Name, p.CFrame, p.Size = name, cf, size
		p.Color, p.Material = tint, Enum.Material.CorrodedMetal
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, solid, false, solid, solid
		p.Parent = model
		return p
	end
	local function span(name, a, b, width, tint, solid)
		local cf = CFrame.lookAt((a + b) / 2, b, basis.RightVector)
		bar(name, cf, V(width, width, (a - b).Magnitude), tint, solid)
	end
	local crown = ground(3, 0) + V(0, 36, 0)
	local frame = F(crown) * basis.Rotation
	for _, side in { -1, 1 } do
		local endPoint = frame * V(side * 4, 0, 0)
		local feet = {}
		for _, z in { -8, 8 } do
			local foot = ground(3 + side * 7, z) - V(0, 1, 0)
			span("Derrick leg", foot, endPoint, 1.2, oxide, true)
			table.insert(feet, foot:Lerp(endPoint, 0.46))
		end
		span("Cross tie", feet[1], feet[2], 0.75, steel, false)
	end
	bar("Headframe", frame, V(11, 2, 2), ochre, true)
	bar("Pulley", frame * F(0, -1, 0), V(2, 3, 3), steel, false)
	bar("Cable", frame * F(0, -12, 0), V(0.15, 22, 0.15), steel, false)
	bar("Rescue sling", frame * F(0, -23, 0), V(2.6, 1, 6), ochre, false)
	local top = math.max(ground(-22, 0).Y, ground(-13, 0).Y) + 10
	for _, x in { -22, -13 } do
		local foot = ground(x, 0) - V(0, 1, 0)
		local height = top - foot.Y
		bar("Signpost", F(foot + V(0, height / 2, 0)), V(0.7, height, 0.7), steel, true)
	end
	local guide = bar("Rescue placard", basis * F(-17.5, top, 0), V(12, 5.5, 0.5), oxide, false)
	sign(guide, Enum.NormalId.Front, "SINKHOLE", "SHAFT 92  /  CAVE-IN")
	sign(guide, Enum.NormalId.Back, "WEBB FIELD", "MEDICAL EVAC")
	place("Van", 3, -23, 8, 1)
	place("Lamp", 14, -14, 86, 0.8, "upright")
	place("Crate", 13, 7, -17, 1.1)
	place("Drum", 15, 12, 3, 0.95)
	place("Fence", 3, 18, 5, 1)
	place("Fence", 11, 17, 14, 1)
	place("Warning", -9, 16, -12, 1.3, "upright")
	place("Gravel", -7, -12, 31, 1.3, "scatter")
	place("Brush", 15, 15, 11, 1.7, "scatter")
	place("Brush", 13, 16, 48, 1.2, "scatter")
	place("Branch", 9, 22, 72, 1.4, "scatter")
	model.Parent = root
	return model
end
return site
