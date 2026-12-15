-- I-20, approach from the west. Local X points towards the broken east abutment.
local Flyover = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local concrete, steel = Enum.Material.Concrete, Enum.Material.CorrodedMetal
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local stone, shade, rust, cream, amber =
	rgb(160, 143, 118), rgb(106, 94, 78), rgb(118, 69, 43), rgb(232, 210, 167), rgb(217, 148, 48)

function Flyover.build(root, g, site)
	local model = Instance.new("Model")
	model.Name = "I-20 • Eastbound break"
	local z = site.z + 72
	local function floor(x, d)
		return g.required(site.x + x, z + d).Y
	end
	local function beam(name, cf, size, paint, solid, mat)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = F(site.x, 0, z) * cf
		p.Anchored = true
		p.CanTouch = false
		p.CanCollide = solid
		p.CanQuery = solid
		p.CastShadow = math.min(size.X, size.Y, size.Z) > 0.65
		p.Color = paint
		p.Material = mat or concrete
		p.Parent = model
		return p
	end
	-- Keep the playing surface tangent at the crest. The toe starts slightly
	-- inside the terrain so that players can walk directly onto the asphalt.
	local toe, crest = -198, -50
	local low, top = math.huge, -math.huge
	for _, d in { -20, 0, 20 } do
		low = math.min(low, floor(toe, d) - 1)
		for _, x in { crest, 16, 50, 84 } do
			top = math.max(top, floor(x, d) + 31)
		end
	end
	local function height(x)
		return low + (top - low) * math.min(1, (x - toe) / (crest - toe))
	end
	for _, x in { -131, crest, 16, 84 } do
		local h = height(x)
		for _, d in { -12, 12 } do
			local y = floor(x, d)
			local span = h - 6 - y
			beam("Footing", F(x, y, d), V(10, 4, 10), shade, true)
			beam("Pier", F(x, y + span / 2, d), V(6, span, 6), stone, true)
			beam("Capital", F(x, h - 7, d), V(8, 3, 12), shade, true)
		end
		beam("Hammerhead", F(x, h - 5.6, 0), V(10, 3.4, 40), stone, true)
	end
	local function span(a, b)
		local dy = height(b) - height(a)
		local length = math.sqrt((b - a) ^ 2 + dy ^ 2)
		local mid = F((a + b) / 2, (height(a) + height(b)) / 2, 0) * A(0, 0, math.atan2(dy, b - a))
		beam("Road slab", mid * F(0, -1.95, 0), V(length + 0.12, 3.5, 42), stone, true)
		beam("Asphalt", mid * F(0, -0.1, 0), V(length + 0.1, 0.2, 41), rgb(70, 68, 61), true, Enum.Material.Asphalt)
		beam("Expansion joint", mid * F(-length / 2, 0.02, 0), V(0.35, 0.05, 39), shade, false, steel)
		for i = 7, length - 4, 22 do
			beam("Lane dash", mid * F(i - length / 2, 0.035, 0), V(7, 0.06, 0.55), cream, false)
		end
		for _, side in { -1, 1 } do
			beam("Edge stripe", mid * F(0, 0.035, side * 17), V(length, 0.06, 0.4), amber, false)
			beam("Stringer", mid * F(0, -4, side * 13), V(length, 1.3, 2), shade, false, steel)
			beam("Kerb", mid * F(0, 0.45, side * 20), V(length, 1, 1.8), shade, true)
			local n = math.ceil(length / 28)
			for j = 0, n - 1 do
				beam("Post", mid * F(length * (j / n - 0.5), 1.8, side * 20), V(0.6, 3.1, 0.65), rust, false, steel)
			end
			local loss = if side == -1 and a == 16 then 19 else 0
			beam("Guardrail", mid * F(-loss / 2, 2.7, side * 20), V(length - loss, 1.5, 0.6), rust, true, steel)
		end
	end
	span(toe, crest)
	span(crest, 16)
	span(16, 96)
	-- Slabs sheared along the construction joints, with exposed reinforcing rods.
	for i, length in { 16, 25, 13, 7, 11 } do
		local d = (i - 3) * 8.4
		local edge = F(96, top, d) * A(0, 0, -0.035 * i)
		beam("Fracture", edge * F(length / 2, -1.85, 0), V(length, 3.7, 8.4), if i % 2 == 0 then shade else stone, true)
		for _, k in { -2, 2 } do
			beam("Rebar", edge * F(length + 2, -1, k) * A(0, 0.07 * k, -0.13 * i), V(6, 0.25, 0.25), rust, false, steel)
		end
	end
	-- A weathered green destination board faces north, towards the junction.
	local sign = F(46, top + 13, -20) * A(0, 0, -0.06)
	for _, x in { -14, 14 } do
		beam("Sign support", sign * F(x, -6, 0), V(0.8, 14, 0.8), rust, false, steel)
	end
	beam("Frame", sign, V(41, 12, 0.9), shade, true, steel)
	local board =
		beam("Route marker", sign * F(0, 0, -0.52), V(40, 11, 0.25), rgb(41, 82, 67), false, Enum.Material.Metal)
	local face = Instance.new("SurfaceGui")
	face.Face = Enum.NormalId.Front
	face.CanvasSize = Vector2.new(800, 220)
	face.MaxDistance = 600
	face.Parent = board
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.Highway
	text.TextColor3 = cream
	text.TextSize = 86
	text.Text = "I-20    EAST\nPERDIDO    ←"
	text.Parent = face
	model.Parent = root
	return model
end
return Flyover
