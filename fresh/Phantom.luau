-- Fort Phantom. Roads to Wattz and Rust-Maw fork south of the radio compound.
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local concrete, metal, oxide = Enum.Material.Concrete, Enum.Material.Metal, Enum.Material.CorrodedMetal
local chalk = Color3.fromRGB(219, 209, 179)
local sand = Color3.fromRGB(155, 141, 112)
local enamel = Color3.fromRGB(57, 83, 77)
local dark = Color3.fromRGB(49, 55, 54)
local red = Color3.fromRGB(158, 60, 37)

return function(root, g, site, entries)
	local post = Instance.new("Model")
	post.Name = "Fort Phantom"
	post.Parent = root
	local function ground(x, z)
		return g.required(site.x + x, site.z + z).Y
	end
	local function part(name, cf, size, paint, material, solid, shape, parent)
		if g.checkpoint then
			g.checkpoint()
		end
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanTouch = false
		p.CanCollide = solid == true
		p.CanQuery = p.CanCollide
		p.CastShadow = math.min(size.X, size.Y, size.Z) > 1 and size.Magnitude > 7
		if shape then
			p.Shape = shape
		end
		p.Size = size
		p.Color = paint
		p.Material = material
		p.CFrame = cf
		p.Parent = parent or post
		return p
	end
	-- Measure the full site footprint. Raise only the building, leaving the rock untouched.
	local function footing(x, z, r)
		local lo, hi = math.huge, -math.huge
		for i = -1, 1 do
			for j = -1, 1 do
				local y = ground(x + r * i, z + r * j)
				lo, hi = math.min(lo, y), math.max(hi, y)
			end
		end
		return F(site.x + x, hi + 0.25, site.z + z), hi - lo + 1.4
	end
	-- Open-front concrete vaults sit above the highest sampled corner.
	-- The apron runs to the existing terrain rather than reshaping the slope.
	local function plate(cf, width, text)
		local p = part("Unit placard", cf, V(width, 4, 0.45), enamel, metal)
		local face = Instance.new("SurfaceGui")
		face.Face = Enum.NormalId.Back
		face.CanvasSize = Vector2.new(width * 30, 120)
		face.MaxDistance = 380
		face.LightInfluence = 0.42
		face.Parent = p
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.Highway
		l.TextColor3 = chalk
		l.TextSize = 78
		l.Text = text
		l.Parent = face
		return l
	end
	local function girder(a, b, w, color, parent)
		part("Truss", CFrame.lookAt((a + b) / 2, b), V(w, w, (b - a).Magnitude), color, metal, false, nil, parent)
	end
	local indicators = {}
	local aimArray
	local function array(cf)
		-- Two heavy piers carry the steel screen above the eastern cliff.
		local base = cf * F(0, 31, 0)
		for _, s in { -1, 1 } do
			part("Array pedestal", base * F(s * 35, 29, 0), V(13, 59, 24), sand, concrete, true)
			part("Pivot bearing", base * F(s * 35, 60, 0), V(16, 19, 19), dark, metal, true, Enum.PartType.Cylinder)
			girder(base * V(s * 65, 0, -32), base * V(s * 35, 50, -6), 3, enamel)
			girder(base * V(s * 65, 0, 32), base * V(s * 35, 50, 6), 3, enamel)
			girder(base * V(s * 35, 3, 0), base * V(-s * 35, 52, 0), 2, enamel)
		end
		-- Only the receiver and screen turn. Both concrete piers stay fixed.
		local hinge = base * F(0, 60, 0)
		local dish = Instance.new("Model")
		dish.Name = "Big Ear reflector"
		dish.Parent = post
		local function mounted(name, at, size, paint, material, solid)
			return part(name, at, size, paint, material, solid, nil, dish)
		end
		local panel = hinge * F(0, 0, 6)
		mounted("Bearing rail", panel, V(148, 5, 8), dark, metal, true)
		-- Faceted long-range reflector with a split lower corner and a ribbed back.
		for i = -4, 4 do
			local x = i * 16
			local bay = panel * F(x, 0, x * x / 480 + 4) * A(0, -x / 240, 0)
			local height = if i == -4 then 43 elseif math.abs(i) == 4 then 62 else 78
			local section = bay * F(0, if i == -4 then 10 else 0, 0)
			mounted(
				"Reflector",
				section,
				V(16.3, height, 1.1),
				if i % 3 == 0 then enamel else dark,
				Enum.Material.DiamondPlate,
				true
			)
			mounted("Rib", section * F(-7.5, 0, 0), V(1.1, height, 2), sand, metal)
			mounted(
				"Warning stripe",
				section * F(0, height / 2 - 2, 0.65),
				V(16, 4, 0.3),
				if i % 2 == 0 then red else chalk,
				metal
			)
			girder(bay * V(0, 0, -4), section * V(0, height / 2, -1), 1.1, sand, dish)
		end
		for _, s in { -1, 1 } do
			girder(panel * V(s * 48, -30, 9), panel * V(0, 0, 42), 1.1, chalk, dish)
			girder(panel * V(s * 48, 30, 9), panel * V(0, 0, 42), 1.1, chalk, dish)
			table.insert(indicators, mounted("Beacon", panel * F(s * 48, 40, 9), V(3, 3, 3), dark, metal))
		end
		mounted("Receiver", panel * F(0, 0, 42), V(10, 6, 6), red, metal, true)
		dish.WorldPivot = hinge
		local readout = plate(cf * F(0, 21, 47.8), 38, "NO CARRIER")
		readout.TextSize = 58
		aimArray = function(stage)
			local pitch = if stage == 3 then -0.28 elseif stage == 2 then 0 else 0.22
			dish:PivotTo(hinge * A(pitch, 0, 0))
			readout.Text = if stage == 3
				then "AUSTIN 00:11   /   TAPE ARCHIVE"
				elseif stage == 2 then "BAND 4   SEARCH"
				else "NO CARRIER"
		end
	end
	local function furnish(cf, id, x, z, yaw, scale, mode)
		local p = cf * F(x, 0, z) * A(0, math.rad(yaw), 0)
		local m = g.put(post, id, p.X, p.Z, 0, scale, mode)
		m:PivotTo(p)
	end
	-- The Rangers still keep a county register. Legible stamps survive the rust.
	local function register(board, heading, rows)
		local face = Instance.new("SurfaceGui")
		face.Name = "Ranger record"
		face.Face = Enum.NormalId.Back
		face.CanvasSize = Vector2.new(960, 420)
		face.MaxDistance = 160
		face.LightInfluence = 0.35
		face.Parent = board
		local function stamp(y, h, text, paint, background)
			local line = Instance.new("TextLabel")
			line.Size = UDim2.fromOffset(960, h)
			line.Position = UDim2.fromOffset(0, y)
			line.Font = Enum.Font.Code
			line.TextColor3 = paint
			line.TextSize = if y == 0 then 51 else 43
			line.BackgroundColor3 = background
			line.BorderSizePixel = 0
			line.Text = text
			line.Parent = face
			return line
		end
		stamp(0, 96, heading, chalk, red)
		local last
		for i, text in rows do
			last = stamp(96 + (i - 1) * 81, 81, text, chalk, if i % 2 == 0 then dark else enamel)
		end
		return face, last
	end
	local function clerk(cf, gear)
		for _, s in { -1, 1 } do
			part("File pedestal", cf * F(6 * s, 1.65, 0), V(3.5, 3.3, 4), enamel, metal, true)
		end
		part("Clerk table", cf * F(0, 3.5, 0), V(16, 0.4, 4.5), sand, Enum.Material.Wood, true)
		furnish(cf, "Scrapper", 2, -4, 0, 1, "upright")
		furnish(cf * F(0, 3.7, 0), "Pump", 4.7, 0, 90, 1.35, "upright")
		if gear then
			for _, x in { -5, -2 } do
				local panel = cf * F(x, 4.84, 0) * A(0.12, 0, 0)
				part("Receiver case", panel, V(2.9, 2.1, 2.1), dark, metal)
				table.insert(
					indicators,
					part("Tuning scale", panel * F(0, 0.32, 1.09), V(2.35, 0.38, 0.1), dark, metal)
				)
			end
		else
			part("Warrant ledger", cf * F(-3, 3.86, 0) * A(0, 0.23, 0), V(4, 0.32, 2.8), red, Enum.Material.Wood)
			part(
				"Carbon copies",
				cf * F(-3, 4.06, 0) * A(0, 0.23, 0),
				V(3.8, 0.1, 2.62),
				chalk,
				Enum.Material.SmoothPlastic
			)
		end
	end
	local function standard(cf)
		-- A salvaged sheet-metal Texas standard catches light above the briefing room.
		local navy = Color3.fromRGB(49, 70, 89)
		part("Parade mast", cf * F(0, 13, 0), V(0.85, 28, 0.85), dark, oxide)
		girder(cf * V(-5, 0, 0), cf * V(0, 10, 0), 0.6, sand)
		girder(cf * V(0, 10, 0), cf * V(0, 0, -7), 0.6, sand)
		local hoist = cf * F(3.55, 20, 0)
		local panel = part("Rangers standard", hoist, V(6.5, 12, 0.35), navy, oxide)
		for _, side in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local face = Instance.new("SurfaceGui")
			face.CanvasSize = Vector2.new(195, 360)
			face.Face = side
			face.MaxDistance = 560
			face.LightInfluence = 0.6
			face.Parent = panel
			local badge = Instance.new("TextLabel")
			badge.Size = UDim2.fromScale(1, 1)
			badge.BackgroundTransparency = 1
			badge.TextColor3 = chalk
			badge.Font = Enum.Font.GothamBold
			badge.TextSize = 164
			badge.Text = "\u{2605}"
			badge.Parent = face
		end
		local fly = hoist * F(3.25, 0, 0) * A(0, -0.18, 0)
		part("Ivory field", fly * F(6.5, 3, 0), V(13, 6, 0.32), chalk, oxide)
		part("Red field", fly * F(4.5, -3, 0), V(9, 6, 0.32), red, oxide)
		part("Buckled edge", fly * F(9, -3, 0) * A(0.06, 0.62, 0) * F(1.9, 0, 0), V(3.8, 6, 0.32), red, oxide)
	end
	local relayStatus, transcript, warrant
	local relayFeed
	local function vault(e)
		local _, _, sx, sz, w, d, h, yaw, name = table.unpack(e)
		local origin = F(site.x + sx, 0, site.z + sz) * A(0, math.rad(yaw), 0)
		local lo, hi = math.huge, -math.huge
		for i = -2, 2 do
			for j = -2, 2 do
				local pos = origin * V(i * w / 4, 0, j * d / 4)
				local y = g.required(pos.X, pos.Z).Y
				lo, hi = math.min(lo, y), math.max(hi, y)
			end
		end
		local cf = origin + V(0, hi + 0.4, 0)
		local height = if name == "BIG EAR" then 32 else h
		local wall = height - 4
		local depth = hi - lo + 1.6
		local opening = if w >= 120 then 24 else 14
		local wing = (w - 16 - opening) / 2
		local umber = Color3.fromRGB(126, 111, 84)
		part("Raft", cf * F(0, -depth / 2, 0), V(w, depth, d), sand, concrete, true)
		part("Back", cf * F(0, wall / 2, -d / 2 + 3), V(w - 12, wall, 6), umber, concrete, true)
		if name == "RELAY" then
			-- Split roof at the scar. The dropped panel remains attached at its high edge.
			part("Broken cap", cf * F(-11, wall + 2, 0), V(w - 32, 4, d + 2), umber, concrete, true)
			-- The old shore station still carries its direction finder on the intact roof.
			local mast = cf * F(-14, height, -12)
			relayFeed = mast * V(0, 24, 0)
			for i = 0, 3 do
				part(
					"Marine aerial",
					mast * F(0, 8 + 16 * i, 0),
					V(2.4, 16, 2.4),
					if i % 2 == 0 then red else chalk,
					oxide
				)
			end
			for _, s in { -1, 1 } do
				girder(mast * V(s * 10, 0, 14), mast * V(0, 42, 0), 0.5, dark)
				part("Signal yardarm", mast * F(0, 42 + s * 9, 0), V(if s == 1 then 21 else 34, 1, 1), enamel, metal)
				part("Receiver", mast * F(s * 15, 37, 0), V(0.7, 10, 0.7), chalk, metal)
				table.insert(indicators, part("Relay lamp", mast * F(s * 15, 42.45, 0), V(1, 1, 1), dark, metal))
			end
			girder(mast * V(0, 0, -18), mast * V(0, 42, 0), 0.5, dark)
			for i = 0, 7 do
				local angle = i * math.pi / 4
				part("Loop antenna", mast * F(0, 64, 0) * A(0, 0, angle) * F(0, 7, 0), V(6.1, 0.85, 0.85), dark, metal)
			end
			local run = 25
			local rise = wall + 3
			part(
				"Dropped slab",
				cf * F(5 + run / 2, rise / 2, 0) * A(0, 0, -math.atan2(rise, run)),
				V(math.sqrt(run * run + rise * rise), 2, 24),
				sand,
				concrete,
				true
			)
			-- Two channel markers salvaged from the dry lake. One has been stripped
			-- down to its float. The taller one retains its beacon.
			for i, x in { -18, -11 } do
				local buoy = cf * F(x, 0, 10)
				local function ring(y, thickness, r, c)
					part(
						"Channel buoy",
						buoy * F(0, y, 0) * A(0, 0, math.pi / 2),
						V(thickness, r, r),
						c,
						oxide,
						false,
						Enum.PartType.Cylinder
					)
				end
				ring(1.1, 2.2, 5, if i == 1 then red else enamel)
				ring(2.38, 0.36, 5.2, chalk)
				if i == 1 then
					ring(4.3, 3.5, 0.8, red)
					ring(6.4, 0.8, 1.4, chalk)
				end
			end
			plate(cf * F(-13, 8, -25.7), 20, "LAKE PATROL")
			furnish(cf, "Bench", -15, -19, 0, 1.1, "solid")
			furnish(cf, "Pump", -14, 4, 70, 1.8, "upright")
			furnish(cf, "Drum", -16, -12, 0, 1)
			furnish(cf, "Crate", -17, -6, 13, 1, "solid")
		else
			part("Cap", cf * F(0, wall + 2, 0), V(w - 10, 4, d + 2), umber, concrete, true)
			part("Packed roof", cf * F(0, wall + 4, 0), V(w - 20, 1.4, d - 7), sand, Enum.Material.Ground, true)
		end
		for _, side in { -1, 1 } do
			local xw = side * (wing + opening) / 2
			local front = cf * F(xw, 0, d / 2 - 4)
			part(
				"Vault shoulder",
				cf * F(side * (w / 2 - 8), wall / 2, 0) * A(0, 0, side * 0.23),
				V(9, wall + 2, d),
				umber,
				concrete,
				true
			)
			part("Return", front * F(0, wall / 2, 0), V(wing, wall, 7), sand, concrete, true)
			part("Louver", front * F(0, wall * 0.64, 3.6), V(wing * 0.72, 2, 0.55), dark, metal)
			part("Hood", front * F(0, wall * 0.64 + 1.6, 4), V(wing * 0.77, 0.8, 3), umber, concrete, true)
			part("Portal edge", cf * F(side * (opening / 2 + 1), 5, d / 2), V(1.6, 10, 1), red, metal)
		end
		if wall > 12 then
			part("Lintel", cf * F(0, wall - 7, d / 2 - 4), V(opening, 14, 7), sand, concrete, true)
		end
		plate(cf * F(0, wall + 1.5, d / 2 + 1.3), math.min(38, w * 0.5), name)
		local toe = cf * V(0, 0, d / 2 + 14)
		local rise = cf.Position.Y - g.required(toe.X, toe.Z).Y + 0.22
		local slope = math.atan2(rise, 14)
		part(
			"Threshold",
			cf * F(0, -rise / 2, d / 2 + 7) * A(slope, 0, 0) * F(0, -0.6, 0),
			V(opening, 1.2, math.sqrt(196 + rise * rise) + 0.3),
			sand,
			concrete,
			true
		)
		if name == "BIG EAR" then
			array(cf)
			for _, side in { -1, 1 } do
				for i = -1, 1 do
					part("Load pier", cf * F(35 * side, wall / 2, i * 25), V(6, wall, 6), umber, concrete, true)
				end
				furnish(cf, "Stop", side * 50, -26, 0, 1, "solid")
			end
			furnish(cf, "Sentry", -24, -14, 0, 1.35, "upright")
		elseif name == "BAND 4" then
			clerk(cf * F(0, 0, -12), true)
			local log = part("Signal log", cf * F(0, 9, -25.6), V(26, 10, 0.9), dark, metal, true)
			register(log, "BAND 4   /   SIGNAL LOG 2274", {
				"0610   BIG EAR        CHECK",
				"0830   LAKE PATROL    CHECK",
				"1240   AUSTIN         NO REPLY",
				"1810   AUSTIN         NO REPLY",
			})
			furnish(cf, "Bench", 18, -7, 88, 1.3, "solid")
			furnish(cf, "Meter", -24, -19, 4, 1.2, "solid")
			furnish(cf, "Crate", -31, -19, -9, 1.32, "solid")
			furnish(cf, "Drum", -36, -17, 9, 1)
			relayStatus = plate(cf * F(32, 8, -25.7), 28, "KEEP THE DISH HOT")

			for i = -2, 2 do
				local m = cf * F(i * 23, height, -7)
				part("Listening mast", m * F(0, 17, 0), V(0.9, 34, 0.9), dark, metal, true)
				for j = 1, 3 do
					part("Yagi", m * F(0, 20 + 4 * j, 0), V(16 - j * 2, 0.65, 0.65), chalk, metal)
				end
			end
		elseif name == "COLE HALL" then
			standard(cf * F(-22, height + 10, 0))
			local canopy = cf * F(0, 13.2, d / 2 - 0.5)
			part("Muster canopy", canopy * A(0.09, 0, 0) * F(0, 0, 6), V(32, 0.95, 13), enamel, oxide, true)
			for _, s in { -1, 1 } do
				girder(canopy * V(s * 14, 5, 0), canopy * V(s * 14, -1, 11), 0.58, red)
			end
			for _, x in { -28, 28 } do
				for i = 0, 2 do
					furnish(cf, "Bench", x, 14 - i * 13, 180, 1.5, "solid")
				end
			end
			local ledger = part("Briefing board", cf * F(0, 10, -d / 2 + 6.6), V(34, 13, 1), enamel, metal, true)
			local _, current = register(ledger, "TEXAS REPUBLIC RANGERS", {
				"COLE   /   COUNTY WARRANTS",
				"042   RUST-MAW      OPEN",
				"043   WEST ROAD     SERVED",
				"044   WEST RELAY    TRACE",
			})
			warrant = current
			clerk(cf * F(0, 0, -18), false)
			furnish(cf, "Meter", -13, -19, 5, 1.3, "solid")
			furnish(cf, "Meter", 13, -19, -8, 1.3, "solid")
			plate(cf * F(0, 16, d / 2 - 0.25), 24, "WARRANT OFFICE")
			part("Observation band", cf * F(0, height + 4, 0), V(65, 8, 24), dark, metal, true)
			part("Command overhang", cf * F(0, height + 9, 0), V(75, 2, 30), sand, concrete, true)
			for k = -2, 2 do
				part("Mullion", cf * F(k * 14, height + 4, 12), V(1, 8, 1), sand, metal)
			end
		elseif name == "CONTROL" then
			furnish(cf, "Scrapper", 12, -8, 0, 1.05, "upright")
			furnish(cf, "Bench", -12, -7, 0, 1.35, "solid")
			part("Roof vent", cf * F(0, height + 4, -6), V(35, 8, 10), enamel, metal, true)
			part("Vent cap", cf * F(0, height + 8, -6), V(40, 1.5, 13), sand, concrete, true)
		elseif name == "TAPE ARCHIVE" then
			-- Preserve the old signal log. The new recording sits between the stacks.
			local tape = part("Reel 044", cf * F(0, 6, -d / 2 + 6.6), V(21, 9, 1), enamel, metal)
			transcript = register(tape, "BAND 4   /   AUSTIN   00:11", {
				"Phantom, this is Austin.",
				"We've got your supplies here.",
				"Is Cole still on the desk?",
				"[ END OF TAPE ]",
			})
			for i = -2, 2 do
				if i == 0 then
					continue
				end
				local x = i * 15
				part("Archive rack", cf * F(x, 4, -3), V(5, 8, 32), enamel, metal, true)
				part("Rack crown", cf * F(x, 8, -3), V(6, 1, 33), dark, metal, true)
			end
		elseif name == "RESERVE" then
			for i = 1, 4 do
				furnish(cf, "Crate", 11 + i * 8, -9, i * 7, 1.5, "solid")
			end
			furnish(cf, "Van", -25, 1, 74, 1, "solid")
		elseif name == "SOUTH" then
			furnish(cf, "Pickup", 28, 0, 83, 0.9, "solid")
			furnish(cf, "Sentry", -14, 10, 0, 1.2, "upright")
		elseif name == "WEST" then
			furnish(cf, "Bench", -17, 4, 87, 1.2, "solid")
			furnish(cf, "Drum", 16, -4, 0, 1)
			part("Duct", cf * F(w * 0.21, height + 2, -d * 0.24), V(10, 5, 10), enamel, oxide, true)
		end
	end
	for _, e in entries or {} do
		if e[2] == "phantom" then
			vault(e)
			task.wait()
		end
	end
	local function dome(x, z, r, h, number)
		local cf, depth = footing(x, z, r)
		local function ring(name, y, height, radius, paint, mat, solid)
			return part(
				name,
				cf * F(0, y, 0) * A(0, 0, math.pi / 2),
				V(height, 2 * radius, 2 * radius),
				paint,
				mat,
				solid,
				Enum.PartType.Cylinder
			)
		end
		ring("Caisson", -depth / 2, depth, r, sand, concrete, true)
		ring("Receiver enclosure", h / 2, h, r * 0.89, sand, concrete, true)
		ring("Storm band", h * 0.62, 3, r * 0.90, enamel, metal)
		ring("Catwalk", h, 1.6, r + 2, dark, metal, true)
		ring("Equatorial seam", h + 2, 3, r + 0.3, red, oxide, true)
		local sphere = cf * F(0, h + 4, 0)
		part(
			"Radome " .. number,
			sphere,
			V(2 * r, 2 * r, 2 * r),
			Color3.fromRGB(196, 186, 160),
			concrete,
			true,
			Enum.PartType.Ball
		)
		-- The chorded steel bands sit partly inside the concrete all the way around.
		local ribCount = 24
		local step = 2 * math.pi / ribCount
		local radius = r + 0.15
		local offset = radius * math.cos(step / 2)
		local size = V(2 * radius * math.sin(step / 2) + 0.08, 0.45, 0.45)
		for _, plane in { sphere, sphere * A(math.pi / 2, 0, 0), sphere * A(0, math.pi / 2, 0) } do
			for i = 0, ribCount - 1 do
				local rib = plane * A(0, 0, i * step) * F(0, offset, 0)
				part("Radome rib", rib, size, dark, oxide, false)
			end
		end
		for i = 0, 7 do
			local base = cf * A(0, math.pi * i / 4, 0) * F(0, 0, r * 0.88)
			part("Rib", base * F(0, h / 2, 0), V(1.6, h, 2.3), sand, concrete, true)
		end
		local face = cf * F(0, 0, r * 0.9)
		part("Shutter", face * F(0, 5, 0), V(9, 10, 1), dark, metal, true)
		part("Rain hood", face * F(0, 10.5, 1.5), V(11, 0.75, 5), enamel, oxide, true)
		local plaque = part("Station ID", face * F(0, 13, 0), V(12, 4, 0.55), enamel, metal)
		local stamp = Instance.new("SurfaceGui")
		stamp.Face = Enum.NormalId.Back
		stamp.CanvasSize = Vector2.new(440, 144)
		stamp.MaxDistance = 230
		stamp.LightInfluence = 0.6
		stamp.Parent = plaque
		local title = Instance.new("TextLabel")
		title.Size = UDim2.fromScale(1, 1)
		title.BackgroundTransparency = 1
		title.Font = Enum.Font.Highway
		title.TextColor3 = chalk
		title.Text = "PHANTOM  " .. number
		title.TextSize = 69
		title.Parent = stamp
	end
	dome(-89, -89, 25, 32, "01")
	dome(86, -96, 19, 22, "02")

	-- Open steel observation tower. The ladder is outside the south face so the
	-- upper edge is unobstructed between the player's hands and the landing.
	local tower, depth = footing(13, -124, 9)
	part("Mast footing", tower * F(0, -depth / 2, 0), V(18, depth, 18), sand, concrete, true)
	for i = 0, 3 do
		local side = tower * A(0, i * math.pi / 2, 0)
		part("Leg", side * F(6, 24, 6), V(1.5, 48, 1.5), dark, metal, true)
		for j = 0, 3 do
			local cf = side * F(0, 6 + 12 * j, 6) * A(0, 0, if j % 2 == 0 then 0.785 else -0.785)
			part("Diagonal", cf, V(0.78, 17, 0.78), enamel, oxide)
		end
		if i ~= 0 then
			part("Guard", side * F(0, 52, 8), V(16, 0.6, 0.6), red, metal, true)
			part("Rail post", side * F(8, 50, 8), V(0.65, 4, 0.65), dark, metal, true)
		end
	end
	part("Rail post", tower * F(8, 50, 8), V(0.65, 4, 0.65), dark, metal, true)
	part("Landing", tower * F(0, 48, 0), V(17, 1, 17), dark, metal, true)
	local ladder = Instance.new("TrussPart")
	ladder.Name = "Overlook ladder"
	ladder.Size = V(2, 50, 2)
	ladder.CFrame = tower * F(0, 24, 9.6)
	ladder.Anchored = true
	ladder.CanTouch = false
	ladder.Parent = post
	local mast = tower * F(-4, 48, -3)
	for i = 0, 4 do
		part("Aerial", mast * F(0, 4 + 8 * i, 0), V(1.25, 8, 1.25), if i % 2 == 0 then red else chalk, metal, true)
	end
	for i = 0, 2 do
		part("Dipole", mast * F(0, 20 + i * 6, 0), V(15 - i * 3, 0.65, 0.65), dark, metal)
	end
	local lamp = part("Obstruction lamp", mast * F(0, 41, 0), V(3, 3, 3), dark, metal, false, Enum.PartType.Ball)
	table.insert(indicators, lamp)

	local function put(id, x, z, yaw, scale, mode)
		return g.put(post, id, site.x + x, site.z + z, yaw, scale, mode)
	end
	put("Shop", -34, -84, 0, 1.5, "building")
	put("Shed", 42, -69, -14, 1.17, "building")
	put("Stop", -36, -55, 7, 1, "solid")
	put("Bench", -36, -49, 7, 1, "solid")
	put("Sentry", -20, -58, 0, 1.1, "upright")
	put("Lamp", -17, -70, -38, 0.89, "upright")
	put("Van", 71, -44, 63, 0.97, "solid")
	local _, exchange = put("Pole", -61, -43, 82, 1, "upright")
	if relayFeed then
		-- The overhead feed turns at the west fork toward the relay mast.
		local _, bend = put("Pole", -132, -2, 88, 1, "upright")
		local function span(a, b, sag)
			local prev = a
			for i = 1, 6 do
				local t = i / 6
				local point = a:Lerp(b, t) - V(0, 4 * sag * t * (1 - t), 0)
				part(
					"Relay cable",
					CFrame.lookAt((prev + point) / 2, point),
					V(0.35, 0.35, (point - prev).Magnitude + 0.08),
					dark,
					metal
				)
				prev = point
			end
		end
		span(exchange * V(0, 28, 0), bend * V(0, 28, 0), 6)
		span(bend * V(0, 28, 0), relayFeed, 9)
	end
	put("Sign", 24, -27, 155, 1.5, "upright")
	put("Crate", 30, -53, 8, 1, "solid")
	put("Crate", 34, -52, -7, 0.83, "solid")
	put("Drum", 49, -51, 0, 1)
	put("Drum", 52, -51, 0, 0.8)
	put("Drum", 48, -47, 0, 1)
	put("Fence", -34, -28, -8, 1, "solid")
	put("Fence", -42, -29, -8, 1, "solid")
	put("Fence", 32, -27, 4, 1, "solid")
	put("Fence", 40, -28, 10, 1, "solid")
	put("Snag", -105, -33, 38, 1.8)
	put("Shale", -114, -52, 25, 0.32)
	put("Rock", 117, -65, -39, 0.5)
	put("Brush", 111, -53, 7, 2.2)
	-- The route comes in from two highways. At each fork, crews returning
	-- from a crate need the same bearing as a player arriving late.
	local function marker(x, z, yaw, text)
		local cf = F(site.x + x, ground(x, z), site.z + z) * A(0, math.rad(yaw), 0)
		-- Seat the board on the post so its reverse lettering stays clear.
		part("Radio route post", cf * F(0, 2, 0), V(0.8, 6, 0.8), dark, oxide)
		local label = plate(cf * F(0, 7, 0), 22, text)
		part("Station band", cf * F(0, 4, 0), V(0.95, 1.2, 0.95), red, metal)
		return label
	end
	local function fork(x, z, yaw)
		local front = marker(x, z, yaw, "")
		local back = front.Parent:Clone()
		back.Face = Enum.NormalId.Front
		back.Parent = front.Parent.Parent
		return { front, back.TextLabel }
	end
	marker(-22, 150, 180, "RANGERS")
	marker(-76, 331, 180, "COLE HALL")
	marker(-362, -135, 14, "BAND 4")
	local relay = marker(-250, 18, 22, "01   RELAY")
	local westFork = fork(-137, 50, -74)
	-- Both the archive path and the eastbound lane need the outbound face.
	local checkpoint = fork(389, 135, 58)
	checkpoint[1].Text = "TEXAS RANGERS"
	checkpoint[2].Text = "DRY JACK   SE\nAT SADDLE  ↘ WATTZ"
	checkpoint[2].TextSize = 48
	local eastFork = fork(386, -15, -46)
	local parts = marker(443, -205, -14, "01 RELAY   W")
	-- Keep both deployments east of the parts crate and the archive approach.
	local deployment, current
	local function updateChannel()
		local stage = post:GetAttribute("FieldStep")
		local plan = post:GetAttribute("PhantomPlan")
		if stage ~= 3 or (plan ~= 1 and plan ~= 2) then
			plan = 0
			parts.Text = if stage == 3 then "BAND 4 LIVE" elseif stage == 2 then "02   PARTS" else "01 RELAY   W"
			parts.TextSize = 78
		end
		if current == plan then
			return
		end
		current = plan
		if deployment then
			deployment:Destroy()
			deployment = nil
		end
		if plan == 0 then
			return
		end
		deployment = Instance.new("Folder")
		deployment.Name = "Band 4 crew"
		local function place(id, name, x, z, yaw, scale, pose)
			local asset = g.put(deployment, id, site.x + x, site.z + z, yaw, scale, "upright")
			asset.Name = name
			if pose then
				asset:PivotTo(pose)
			end
			if id == "Scrapper" then
				asset.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
				asset:SetAttribute("DistrictRole", asset.Name)
				asset:SetAttribute("DistrictFaction", 2)
				asset:AddTag("DistrictStaff")
			end
		end
		if plan == 1 then
			place("Van", "Caravan van", 475, -188, 73, 0.95)
			place("Crate", "Freight", 461, -193, -18, 0.92)
			place("Crate", "Parcel", 464, -197, 8, 0.62)
			place("Scrapper", "Courier", 462, -188, 85, 1)
			parts.Text = "CARAVAN CHANNEL\n+1 SAFETY"
		else
			place("Sentry", "Warning patrol", 464, -185, -34, 1.2)
			place("Scrapper", "Radio operator", 462, -190, 24, 1)
			-- The south half of the platform faces the gate. Keep the ladder open.
			local pose = tower * F(4, 48.5, 5) * A(0, math.rad(18), 0)
			place("Scrapper", "Lookout", 17, -119, 0, 1, pose)
			parts.Text = "SIEGE WARNING\n+8 SECONDS"
		end
		parts.TextSize = 48
		deployment.Parent = post
	end
	-- All players see the repair, even if only one approaches the second crate.
	local restored = Color3.fromRGB(156, 226, 175)
	local function updateRelay()
		local stage = post:GetAttribute("FieldStep")
		local powered = stage == 3
		-- The mine road leaves southwest here before bending west to the gate.
		local station = if powered then "ARCHIVE   E" elseif stage == 2 then "02 BIG EAR   E" else "01 RELAY   W"
		for _, label in westFork do
			label.Text = station .. "\nRUST-MAW   SW"
			label.TextSize = 48
			label.TextColor3 = if powered then restored else chalk
		end
		for _, label in eastFork do
			label.Text = if powered
				then "ARCHIVE   W\nDRY JACK   S"
				elseif stage == 2 then "02 BIG EAR   N"
				else "01 RELAY   W"
			label.TextSize = if powered then 48 else 78
			label.TextColor3 = if powered then restored else chalk
		end
		if aimArray then
			aimArray(stage)
		end
		if transcript then
			transcript.Enabled = powered
		end
		-- Cole's active warrant follows the crew. The dated Band 4 log
		-- remains the original record of Austin falling silent.
		if warrant then
			warrant.Text = if powered
				then "044   AUSTIN        FILED"
				elseif stage == 2 then "044   BIG EAR       PARTS"
				else "044   WEST RELAY    TRACE"
			warrant.TextColor3 = if powered then restored else chalk
		end
		relay.Text = if powered then "BAND 4 LIVE" elseif stage == 2 then "BIG EAR   E" else "01   RELAY"
		updateChannel()
		if relayStatus then
			relayStatus.Text = if powered
				then "BAND 4   ON AIR"
				elseif stage == 2 then "AWAITING PARTS"
				else "KEEP THE DISH HOT"
			relayStatus.TextColor3 = if powered then restored else chalk
		end
		for _, label in { relay, parts } do
			label.TextColor3 = if powered then restored else chalk
		end
		for _, dial in indicators do
			dial.Material = if powered then Enum.Material.Neon else metal
			dial.Color = if powered then restored else dark
		end
	end
	post:GetAttributeChangedSignal("FieldStep"):Connect(updateRelay)
	post:GetAttributeChangedSignal("PhantomPlan"):Connect(updateChannel)
	updateRelay()
	return post
end
