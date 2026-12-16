-- Cars arrive at the east gate, pass under the chain hoist and leave as sorted metal.
local yard = { name = "Last Pull", x = 1088, z = 64 }
function yard.reserved(x, z, r)
	return math.abs(x - yard.x) < 55 + r and math.abs(z - yard.z) < 48 + r
end
function yard.build(root, g, reward, sign)
	local model = Instance.new("Model")
	model.Name = yard.name
	local function place(key, dx, dz, angle, scale, mode)
		return g.put(model, key, yard.x + dx, yard.z + dz, angle, scale, mode or "solid")
	end
	-- Keep the central aisle open from the rail side to the recovery crate.
	place("Shed", -34, -24, -12, 1.12)
	place("Pickup", 37, -21, 82, 0.78)
	place("Sedan", 15, -20, 87, 0.92)
	place("Van", 33, 17, 32, 0.94)
	place("Taxi", 18, 23, -10, 0.82)
	for i, angle in { -6, 11, 3 } do
		place("Bin", -38 + (i - 1) * 12, 16, angle, 0.68)
	end
	for i, p in { { -43, 27 }, { -39, 28 }, { -41, 31 }, { -18, -26 }, { -14, -25 } } do
		place("Drum", p[1], p[2], i * 33, 0.9)
	end
	for _, x in { -44, -36, -28, -20, -12, 16, 24, 32 } do
		place("Fence", x, 38, if x == 32 then 14 else 0, 1)
	end
	for i, p in { { -37, 33 }, { -25, 10 }, { -16, 22 }, { 16, 14 }, { 37, 27 }, { 48, -10 } } do
		place("Gravel", p[1], p[2], i * 24, 0.86, "scatter")
		place("Brush", p[1] + 2, p[2] - 1, i * 40, 1.7, "scatter")
	end
	local V = Vector3.new
	local function iron(name, dx, y, dz, size, solid)
		local p = Instance.new("Part")
		p.Name, p.Size = name, size
		p.CFrame = CFrame.new(yard.x + dx, y, yard.z + dz)
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, solid, false, solid, solid
		p.Material = Enum.Material.CorrodedMetal
		p.Color = Color3.fromRGB(136, 78, 42)
		p.Parent = model
		return p
	end
	local function height(x, z)
		return g.required(yard.x + x, yard.z + z).Y
	end
	local top = math.max(height(15, -30), height(15, -10)) + 15
	for _, z in { -30, -10 } do
		local base = height(15, z) - 1
		iron("Upright", 15, (base + top) / 2, z, V(1.1, top - base, 1.1), true)
		iron("Runner", 15, base + 1, z, V(10, 1, 1.8), true)
	end
	iron("Travelling beam", 15, top, -20, V(1.5, 1.3, 23), true)
	iron("Trolley", 15, top - 1, -19, V(2.5, 1.8, 3), false)
	iron("Chain", 15, top - 4, -19, V(0.18, 6, 0.18), false)
	iron("Lifting block", 15, top - 7, -19, V(1.2, 1.5, 1.2), false)
	local board = iron("Rate board", 15, top, -9, V(10, 4, 0.4), false)
	sign(board, Enum.NormalId.Back, "LAST PULL", "COPPER / 4 SCRAP")
	sign(board, Enum.NormalId.Front, "LAST PULL", "4 SCRAP / NO CASH")
	-- Use the clear end of the hoist as a two-way route blade.
	local blade = iron("Route blade", 15, top + 3.75, -10, V(13, 3.5, 0.4), false)
	blade.CFrame *= CFrame.Angles(0, -math.pi / 2, 0)
	sign(blade, Enum.NormalId.Back, "LAST EXIT", "SOUTHEAST")
	sign(blade, Enum.NormalId.Front, "STRAWN", "WEST")
	local box = place("Crate", -10, -13, 9, 1)
	reward(box, yard.name, "Strip copper leads · 4 scrap")
	model.Parent = root
	return model
end
return yard
