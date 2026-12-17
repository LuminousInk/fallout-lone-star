-- The front faces traffic approaching in road order. Both posts follow the surface.
local Signs = {}
local V, F = Vector3.new, CFrame.new
local cream = Color3.fromRGB(242, 225, 183)
local rust = Color3.fromRGB(128, 74, 45)
local function face(board, side, heading, detail)
	local panel = Instance.new("SurfaceGui")
	panel.Name = "Route"
	panel.Face = side
	panel.CanvasSize = Vector2.new(850, 400)
	panel.MaxDistance = 460
	panel.LightInfluence = 0.38
	panel.Parent = board
	local function label(text, y, h, paint, size)
		local t = Instance.new("TextLabel")
		t.Name = "Legend"
		t.BackgroundTransparency = 1
		t.Position = UDim2.fromOffset(22, y)
		t.Size = UDim2.fromOffset(806, h)
		t.TextColor3 = paint
		t.Font = Enum.Font.Highway
		t.TextSize = size
		t.Text = text
		t.Parent = panel
	end
	label(heading, 24, 176, cream, 98)
	label(detail, 212, 152, Color3.fromRGB(245, 187, 94), 79)
	local bar = Instance.new("Frame")
	bar.BorderSizePixel = 0
	bar.BackgroundColor3 = cream
	bar.Size = UDim2.fromOffset(758, 6)
	bar.Position = UDim2.fromOffset(46, 205)
	bar.Parent = panel
end
local function part(zone, name, basis, size, paint, mat)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.CFrame = basis
	p.Size = size
	p.Material = mat
	p.Color = paint
	p.Parent = zone
	return p
end
local function shoulder(roads, x, z, side)
	local best = math.huge
	local center, right
	for _, r in roads do
		local dir = V(r.bx - r.ax, 0, r.bz - r.az)
		local origin = V(r.ax, 0, r.az)
		local probe = V(x, 0, z)
		local near = origin + dir * math.clamp((probe - origin):Dot(dir) / dir:Dot(dir), 0, 1)
		local dist = (near - probe).Magnitude
		if dist < best then
			best = dist
			right = dir.Unit:Cross(Vector3.yAxis)
			center = near + right * (r.halfWidth + r.shoulder + 10) * side
		end
	end
	return center, right
end
local function build(zone, ground, c, r, tile, heading, detail, back, sub)
	local near, far = c - r * 5, c + r * 5
	if tile then
		for _, pos in { near, far } do
			tile(math.floor(pos.X / 128), math.floor(pos.Z / 128))
		end
	end
	local a, b = ground.required(near.X, near.Z).Y, ground.required(far.X, far.Z).Y
	local h = math.max(a, b) + 11
	local cf = CFrame.fromMatrix(c + Vector3.yAxis * h, -r, Vector3.yAxis)
	for i, y in { a, b } do
		local depth = h - y - 1.9
		part(
			zone,
			"Post",
			cf * F(if i == 1 then 5 else -5, -3.9 - depth / 2, 0),
			V(0.65, depth, 0.45),
			rust,
			Enum.Material.CorrodedMetal
		)
	end
	local board = part(zone, "Guide", cf, V(17, 8, 0.6), Color3.fromRGB(39, 80, 71), Enum.Material.Metal)
	part(zone, "Drip cap", cf * F(0, 4, 0), V(17.6, 0.35, 0.96), rust, Enum.Material.CorrodedMetal)
	face(board, Enum.NormalId.Front, heading, detail)
	face(board, Enum.NormalId.Back, back, sub)
end

-- Stream with Saddle Junction. The north fork runs east to Dry Jack,
-- while the through road bends southeast. Cover all three approaches.
function Signs.routeFive(roads)
	local scenes = {}
	local function guide(name, x, z, side, heading, detail, back, sub)
		local c, r = shoulder(roads, x, z, side)
		table.insert(scenes, {
			name = name,
			kind = "scenery",
			x = c.X,
			z = c.Z,
			bounds = { -10, 10, -10, 10 },
			reserved = function(px, pz, radius)
				return math.abs(px - c.X) <= 10 + radius and math.abs(pz - c.Z) <= 10 + radius
			end,
			build = function(root, ground)
				local model = Instance.new("Model")
				model.Name = name
				model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
				build(model, ground, c, r, nil, heading, detail, back, sub)
				model.Parent = root
				return model
			end,
		})
	end
	guide("Phantom bend", -890, -4650, 1, "DRY JACK  ↖", "5  /  WATTZ", "PHANTOM  ↑", "EAST GATE")
	guide("Dry Jack fork", 14, -4410, 1, "DRY JACK  ↑", "5  /  WATTZ  ↗", "PHANTOM  ↑", "ROUTE  5")
	guide("Dry Jack exit", 271, -4399, -1, "DRY JACK  ↑", "FUEL  /  ICE", "PHANTOM  ↑", "←  WATTZ")
	guide("Wash return", 261, -4311, -1, "WATTZ  ↑", "VIA SADDLE", "↖  PHANTOM", "DRY JACK  →")
	return scenes
end

function Signs.install(root, ground, slots, cfg, tile)
	local zone = Instance.new("Folder")
	zone.Name = "Road signs"
	local home, loop, oil = slots[1], slots[8], slots[5]
	local function sign(site, x, z, side, heading, detail, back, sub)
		local c, r = shoulder(cfg.roads, site.x + x, site.z + z, side)
		build(zone, ground, c, r, tile, heading, detail, back, sub)
	end
	sign(home, 382, 0, 1, "I-20   ↑", "MARKET  /  OIL", "STRAWN   ↑", "EAST GATE")
	sign(home, 0, 350, 1, "I-20   ↑", "MARKET  /  OIL", "STRAWN   ↑", "SOUTH GATE")
	sign(loop, -87, -113, -1, "←  PERDIDO", "MARKET  →", "STRAWN   ↑", "EAST GATE")
	sign(loop, -142, -92, 1, "←  PERDIDO", "MARKET  →", "STRAWN   ↑", "SOUTH GATE")
	sign(loop, 107, -14, 1, "PERDIDO   ↑", "RELAY STOP", "STRAWN   →", "←  MARKET")
	sign(loop, 1085, -143, -1.22, "RELAY STOP", "PERDIDO  ↑", "RELAY STOP", "I-20  ↑")
	-- Approach each curve from its straight. Reverse faces confirm the exit.
	sign(loop, 1294, -172, 1, "PERDIDO   ↖", "SLOW  /  BEND", "RELAY STOP   ↑", "I-20   ↑")
	sign(oil, -674, 59, -1, "PERDIDO   ↑", "PIPE CROSSING", "↖   I-20", "SLOW  /  BEND")
	sign(oil, -142, 12, 1, "PERDIDO   ↑", "REFINERY", "I-20   ↑", "TO STRAWN")
	zone.Parent = root
	return zone
end
Signs.face = face
return Signs
