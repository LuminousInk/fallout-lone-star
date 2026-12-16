-- A roadside water seller's abandoned salt separator on the Rust Maw climb.
local site = { name = "Bitter Well", x = -4170, z = -3256 }
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local oxide = Color3.fromRGB(134, 64, 39)
local bone = Color3.fromRGB(176, 154, 110)
local tar = Color3.fromRGB(60, 56, 50)
local face = require(script.Parent.Signs).face
function site.reserved(x, z, r)
	return math.abs(x - site.x) < 43 + r and math.abs(z - site.z) < 43 + r
end
function site.build(root, ground, reward)
	local model = Instance.new("Model")
	model.Name = site.name
	local function put(key, x, z, yaw, scale, mode)
		return ground.put(model, key, site.x + x, site.z + z, yaw, scale, mode or "solid")
	end
	local function part(name, cf, size, color, solid, round)
		local p = Instance.new("Part")
		p.Name = name
		if round then
			p.Shape = Enum.PartType.Cylinder
		end
		p.Size = size
		p.Anchored = true
		p.CanTouch = false
		p.CanCollide, p.CanQuery, p.CastShadow = solid, solid, solid
		p.CFrame = cf
		p.Color = color
		p.Material = Enum.Material.CorrodedMetal
		p.Parent = model
		return p
	end
	local function vessel(dx, dz, height, color)
		local x, z = site.x + dx, site.z + dz
		local y = math.huge
		for i = 0, 7 do
			local angle = i * math.pi / 4
			y = math.min(y, ground.required(x + 6 * math.cos(angle), z + 6 * math.sin(angle)).Y)
		end
		local function drum(name, h, length, r, tint, solid)
			return part(name, F(x, y + h, z) * A(0, 0, math.pi / 2), V(length, r * 2, r * 2), tint, solid, true)
		end
		drum("Settling tank", height / 2 - 0.25, height + 0.5, 6, color, true)
		drum("Tide mark", height * 0.43, 1.7, 6.04, oxide, false)
		drum("Rolled rim", height - 0.4, 0.8, 6.18, tar, false)
		drum("Inspection lid", height + 0.25, 0.5, 2.4, tar, false)
		return V(x, y + height - 3, z)
	end
	local high = vessel(9, -8, 31, bone)
	local low = vessel(17, 7, 18, oxide)
	local elbow = V(low.X, high.Y, low.Z)
	local function pipe(a, b)
		part(
			"Overflow",
			F((a + b) / 2)
				* A(
					0,
					-math.atan2(b.Z - a.Z, b.X - a.X),
					math.atan2(b.Y - a.Y, Vector2.new(b.X - a.X, b.Z - a.Z).Magnitude)
				),
			V((b - a).Magnitude + 0.7, 1.45, 1.45),
			tar,
			false,
			true
		)
	end
	pipe(high, elbow)
	pipe(elbow, low)
	local board =
		part("Well price", F(high - V(5.8, 6, 0)) * A(0, -math.pi / 2, 0), V(14, 7, 0.55), oxide, false, false)
	face(board, Enum.NormalId.Back, "WATER", "5c / GAL")
	put("Sedan", -18, 3, 13, 1)
	put("Pump", -8, 3, 90, 2.8, "upright")
	put("Drum", 0, 9, 22, 1)
	put("Drum", 4, 12, 52, 0.89)
	put("Fence", 18, -21, 19, 1.5)
	put("Fence", 28, -15, 68, 1)
	put("Snag", 24, 19, 77, 1.22, "scatter")
	put("Brush", -15, 12, 6, 1.8, "scatter")
	put("Brush", 5, 10, 13, 1.5, "scatter")
	local crate = put("Crate", -4, -5, 24, 1)
	model.Parent = root
	reward(crate, site.name, "Strip filter housing / 4 scrap")
	return model
end
return site
