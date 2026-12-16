-- The old county bus transfer marks the descent to the broken overpass.
local site = { name = "Crown Transfer", x = 1311, z = 2630 }
local face = require(script.Parent.Signs).face
local V, F = Vector3.new, CFrame.new
local yaw = -math.atan(900 / 4140)
local frame = F(site.x, 0, site.z) * CFrame.Angles(0, yaw, 0)
function site.reserved(x, z, radius)
	local p = frame:PointToObjectSpace(V(x, 0, z))
	return math.abs(p.X) < 24 + radius and math.abs(p.Z - 6) < 33 + radius
end

function site.build(root, ground)
	local model = Instance.new("Model")
	model.Name = site.name
	local function place(key, x, z, turn, scale, mode)
		local p = frame * V(x, 0, z)
		return ground.put(model, key, p.X, p.Z, math.deg(yaw) + turn, scale, mode or "solid")
	end
	-- Billboard set above the two crossarms so neither pole clips the lettering.
	-- Lower signs vanish behind the rise on the road out of the interchange.
	local _, a, span = place("Pole", -6, -13, 0, 1, "upright")
	local _, b = place("Pole", 12, -13, 0, 1, "upright")
	local bottom = math.min(a.Position.Y, b.Position.Y) + span.Y - 0.3
	local depth = math.abs(a.Position.Y - b.Position.Y) + 0.8
	local function sheet(name, y, size, paint)
		local p = Instance.new("Part")
		p.Name, p.Size = name, size
		p.Anchored = true
		p.CanTouch, p.CanQuery, p.CanCollide, p.CastShadow = false, false, false, false
		p.Material, p.Color = Enum.Material.CorrodedMetal, paint
		p.CFrame = frame * F(3, bottom + y, -13)
		p.Parent = model
		return p
	end
	sheet("Crossarm saddle", depth / 2, V(31, depth, 2.3), Color3.fromRGB(116, 68, 40))
	local panel = sheet("Route blade", depth + 6, V(28, 12, 0.85), Color3.fromRGB(34, 69, 70))
	face(panel, Enum.NormalId.Front, "SPLIT CROWN ↑", "KEEP CENTER")
	face(panel, Enum.NormalId.Back, "I-20 LOOP ↑", "PIT ROW")
	place("Stop", -10, 8, -90, 1, "building")
	place("Bench", -3, 5, -90, 1)
	place("Taxi", 9, 18, 170, 1)
	place("Fence", -5, 26, 16, 1)
	place("Brush", -1, 23, 32, 1.8, "scatter")
	place("Brush", -9, 21, -38, 1.5, "scatter")
	model.Parent = root
	return model
end
return site
