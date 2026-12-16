-- Architectural shells. Local +Z is the street side. Keep walk-through bays clear.
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local mat = Enum.Material
local iron, oxide, stone, wood = mat.Metal, mat.CorrodedMetal, mat.Concrete, mat.WoodPlanks
local rust, tar, cream, ash = rgb(121, 65, 42), rgb(52, 50, 45), rgb(210, 185, 141), rgb(132, 120, 103)
local roofParts =
	{ Vault = true, Sawtooth = true, Deck = true, Pitch = true, ["Roof remnant"] = true, ["Patch awning"] = true }
local schemes = {
	mission = { rgb(169, 122, 83), rgb(132, 64, 36), rgb(190, 161, 115) },
	phantom = { rgb(105, 112, 91), rgb(58, 83, 79), rgb(164, 152, 124) },
	webb = { rgb(121, 122, 107), rgb(147, 58, 41), rgb(95, 97, 75) },
	loop = { rgb(175, 153, 116), rgb(153, 57, 33), rgb(203, 177, 136) },
	sinkhole = { rgb(118, 83, 62), rgb(53, 100, 95), rgb(154, 131, 96) },
	wattz = { rgb(142, 130, 105), rgb(52, 97, 105), rgb(181, 161, 116) },
	perdido = { rgb(125, 105, 85), rgb(158, 80, 37), rgb(155, 148, 122) },
}
return function(root, g, site, entries, yieldWork, finishMotel)
	local paint = schemes[site.key]
	-- Historic damage changes the architecture, never the ground under a building.
	local scar = ({
		mission = { -80, -340 },
		wattz = { -185, -330 },
		webb = { -320, 153 },
		perdido = { -335, -158 },
		phantom = { -291, -149 },
		sinkhole = { -281, -328 },
		loop = { -377, -82 },
	})[site.key]
	local function y(x, z)
		return g.required(site.x + x, site.z + z).Y
	end
	local building = root
	local function start(kind)
		building = Instance.new("Model")
		building.Name = kind
		building.Parent = root
	end
	local function box(name, cf, w, h, d, color, m, solid, shape)
		if g.checkpoint then
			g.checkpoint()
		end
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanTouch = false
		p.CanCollide = solid == true
		p.CanQuery = p.CanCollide
		p.CastShadow = roofParts[name] == true or (math.min(w, h, d) > 0.55 and math.max(w, h, d) > 6)
		if shape then
			p.Shape = shape
		end
		p.Size = V(w, h, d)
		p.CFrame = cf
		p.Material = m
		p.Color = color
		p.Parent = building
		return p
	end
	local function cylinder(base, bottom, h, d, color, solid)
		box(
			"Shell",
			base * F(0, bottom + h / 2, 0) * A(0, 0, math.pi / 2),
			h,
			d,
			d,
			color,
			iron,
			solid,
			Enum.PartType.Cylinder
		)
	end
	local function ground(cf)
		local p = cf.Position
		return g.required(p.X, p.Z).Y
	end
	local function footing(x, z, w, d, yaw)
		local basis = F(site.x + x, 0, site.z + z) * A(0, math.rad(yaw), 0)
		local low, high = math.huge, -math.huge
		local nx, nz = math.ceil(w / 13), math.ceil(d / 13)
		for i = 0, nx do
			for j = 0, nz do
				local level = ground(basis * F(w * (i / nx - 0.5), 0, d * (j / nz - 0.5)))
				low, high = math.min(low, level), math.max(high, level)
			end
		end
		local base = basis + V(0, high + 0.55, 0)
		local depth = high - low + 1.6
		local plinth = box("Plinth", base * F(0, -depth / 2, 0), w, depth, d, ash, stone, true)
		if depth > 4 then
			local edge = if w >= d then plinth.CFrame else plinth.CFrame * A(0, math.pi / 2, 0)
			local length, width = math.max(w, d), math.min(w, d)
			local span = length - 2.2
			local count = math.max(2, math.ceil(span / 18))
			local tint = plinth.Color:Lerp(rgb(78, 72, 66), 0.18)
			-- Limit the batter on deep foundations so the pilasters stay against the wall.
			local batter = math.min(0.08, 0.9 / depth)
			for i = 0, count do
				for _, side in { -1, 1 } do
					local cf = edge * F((i / count - 0.5) * span, -0.15, side * (width / 2 + 0.65))
					local pilaster =
						box("RetainingPilaster", cf * A(-side * batter, 0, 0), 2.2, depth, 2.4, tint, plinth.Material)
					pilaster.CastShadow = true
				end
			end
		end
		return base
	end
	local function hall(kind, x, z, w, d, h, yaw)
		if kind == "custom" or kind == "phantom" then
			return
		end
		start(kind)
		local base = footing(x, z, w, d, yaw or 0)
		local half, front = w / 2, d / 2
		local function part(name, xx, yy, zz, ww, hh, dd, c, m, solid, tilt)
			return box(name, base * F(xx, yy, zz) * A(0, 0, tilt or 0), ww, hh, dd, c, m, solid)
		end
		-- Carry the front edge to actual ground, including on stepped foundations.
		local function post(xx, zz, upper, width)
			local lower = ground(base * F(xx, 0, zz)) - base.Y - 0.45
			if upper > lower then
				part("Post", xx, (upper + lower) / 2, zz, width, upper - lower, width, tar, iron, true)
			end
		end
		local seed = math.abs(math.floor(x * 7 + z * 13))
		local damage = math.sqrt((x - scar[1]) ^ 2 + (z - scar[2]) ^ 2) / 300
		local collapsed = damage < 0.45
		local fractured = damage < 0.85
		local tint = paint[if seed % 3 == 0 then 3 else 1]
		local accent = paint[2]
		local open = kind == "canopy" or kind == "arcade"
		local columnSpans = math.max(2, math.ceil(w / 18))
		local shop = kind == "hangar" or kind == "warehouse" or kind == "works"
		local wall = if shop then mat.DiamondPlate elseif kind == "barracks" then wood else mat.Limestone
		local door = if shop then w * 0.55 else math.min(16, w * 0.45)
		local bay = if shop then h * 0.8 else math.min(h * 0.77, 12)
		local approachRun = 8
		for _ = 1, 3 do
			local drop = base.Y - ground(base * F(0, 0, front + approachRun)) + 0.42
			if drop < approachRun * 0.5 then
				break
			end
			approachRun = math.min(38, drop * 2.3)
		end
		local folded = approachRun > 18
		if collapsed then
			-- Supported remnant of the upper floor with a traversable fallen slab.
			local landing = math.min(12, (w - 15) * 0.4, h * 0.68)
			local run = landing / math.tan(math.rad(26))
			local back = -front + 7
			part("Standing corner", -half + 1, h * 0.42, -front + d * 0.28, 2, h * 0.84, d * 0.56, tint, wall, true)
			part("Remnant", -half + w * 0.29, h * 0.36, -front + 1, w * 0.58, h * 0.72, 2, tint, wall, true)
			part("Broken facade", half - 1, 2.5, 0, 2, 5, d, ash, stone, true)
			part("Landing", -half + 7, landing - 0.55, back, 14, 1.1, 13, ash, stone, true)
			part(
				"Fallen slab",
				-half + 14 + run / 2,
				landing / 2 - 0.45,
				back,
				math.sqrt(run ^ 2 + landing ^ 2) + 0.5,
				1.1,
				11,
				ash,
				stone,
				true,
				-math.rad(26)
			)
			part("Exposed column", -half + 13, landing / 2, back + 5, 1.6, landing, 1.6, tar, iron, true)
			-- Set the post beside the standing return, just inside the landing's open edge.
			part("Landing post", -half + 2.6, landing / 2, back + 5.5, 1.1, landing, 1.1, tar, oxide, true)
			for j = 1, 3 do
				local angle = seed + j * 35
				local pt = base * V(half - 4 - j * 3, 0.25, front - 4 - (j - 1) * 3)
				local rubble = g.put(
					building,
					if j == 1 then "Talus" else "Scree",
					pt.X,
					pt.Z,
					angle,
					if j == 1 then 0.23 else 0.8,
					"scatter"
				)
				-- Keep the stock finish and scale, but seat the mound on the deck.
				rubble:PivotTo(F(pt) * A(0, math.rad(angle), 0))
			end
		elseif not open then
			part("Rear", 0, h / 2, -front + 0.7, w, h, 1.4, tint, wall, true)
			for _, s in { -1, 1 } do
				local X = s * (half - 0.7)
				local gap = if s == 1 and (fractured or seed % 3 == 1) then math.min(18, d * 0.42) else 0
				if gap > 0 then
					-- Carry the eave across the breach. Only the torn upper strip leans.
					part("Edge girder", X, h - 0.65, 0, 1.8, 1.3, gap + 4, tar, iron, true)
					local torn = math.min(4, h - 9)
					part(
						"Peeling sheet",
						X + 0.35,
						h - 1 - torn / 2,
						gap * 0.23,
						0.56,
						torn,
						gap * 0.52,
						rust,
						oxide,
						false,
						math.rad(2)
					)
					for _, k in { -1, 1 } do
						part("Broken return", X, h / 2, k * (d + gap) / 4, 1.4, h, (d - gap) / 2, tint, wall, true)
					end
				else
					part("Return", X, h / 2, 0, 1.4, h, d, tint, wall, true)
				end
				part("Pier", s * (w + door) / 4, bay / 2, front - 0.7, (w - door) / 2, bay, 1.4, tint, wall, true)
				part("Jamb", s * (door / 2 + 0.55), bay / 2, front, 1.1, bay, 1.2, tar, iron)
				part("Wainscot", s * (w + door) / 4, 1.5, front + 0.13, (w - door) / 2, 3, 0.44, accent, stone)
				if w - door > 23 then
					part(
						"Recess",
						s * (w + door) / 4,
						bay * 0.59,
						front + 0.13,
						(w - door) * 0.26,
						bay * 0.36,
						0.3,
						tar,
						iron
					)
					part("Mullion", s * (w + door) / 4, bay * 0.59, front + 0.38, 0.42, bay * 0.39, 0.46, ash, iron)
				end
				for i = 0, math.floor(d / 18) do
					local at = (i / math.max(1, math.floor(d / 18)) - 0.5) * (d - 2)
					if math.abs(at) > gap / 2 or gap == 0 then
						part(
							"Buttress",
							s * half,
							h / 2,
							at,
							1.7,
							h,
							1.2,
							if shop then tar else ash,
							if shop then iron else stone
						)
					end
				end
			end
			-- The motel's ground and upper doors share an axis.
			if kind == "motel" then
				local mid = h * 0.5
				for _, s in { -1, 1 } do
					part(
						"Gallery wall",
						s * (w + door) / 4,
						(mid + h) / 2,
						front - 0.7,
						(w - door) / 2,
						h - mid,
						1.4,
						tint,
						wall,
						true
					)
				end
				part("Header", 0, h - 0.75, front - 0.7, door, 1.5, 1.4, tint, wall, true)
				if mid > bay then
					part("Spandrel", 0, (mid + bay) / 2, front - 0.7, w, mid - bay, 1.4, tint, wall, true)
				end
			else
				part("Header", 0, (h + bay) / 2, front - 0.7, w, h - bay, 1.4, tint, wall, true)
			end
			part("Fascia", 0, h - 1.5, front + 0.35, w + 1, 2, 0.8, accent, iron)
		else
			for i = 0, columnSpans do
				for _, s in { -1, 1 } do
					part(
						"Column",
						(i / columnSpans - 0.5) * (w - 4),
						h / 2,
						s * (front - 2),
						1.8,
						h,
						1.8,
						if kind == "arcade" then cream else tar,
						stone,
						true
					)
				end
			end
			for _, s in { -1, 1 } do
				part("Lintel", 0, h - 1, s * (front - 2), w, 2.5, 2.5, accent, iron, true)
			end
		end
		local roof = if kind == "chapel" or kind == "arcade" then rust else paint[2]
		if collapsed then
			part("Spalled footing", half - 5, 1.5, front - 1, 10, 3, 2, ash, stone, true)
		elseif kind == "hangar" then
			-- Tied arch. The steel truss continues across missing roof cladding.
			part("Tie", 0, h, front + 0.75, w, 1.6, 1.6, tar, iron, true)
			local lastX, lastY = -half, h
			for j = 1, 8 do
				local nextX = (j / 8 - 0.5) * w
				local nextY = h + math.sin(j * math.pi / 8) * w * 0.18
				local dx, dy = nextX - lastX, nextY - lastY
				local ribLength = math.sqrt(dx * dx + dy * dy)
				part(
					"Arch rib",
					(lastX + nextX) / 2,
					(lastY + nextY) / 2,
					front + 1.55,
					ribLength + 0.3,
					1.8,
					1.5,
					tar,
					iron,
					true,
					math.atan2(dy, dx)
				)
				if j % 2 == 0 and j < 8 then
					part(
						"King post",
						nextX,
						(h + nextY) / 2,
						front + 1,
						nextX == 0 and 1.5 or 0.95,
						nextY - h,
						1.4,
						tar,
						iron,
						true
					)
				end
				if fractured and (j == 4 or j == 5) then
					lastX, lastY = nextX, nextY
					continue
				end
				part(
					"Vault",
					(lastX + nextX) / 2,
					(lastY + nextY) / 2,
					0,
					math.sqrt(dx * dx + dy * dy) + 0.4,
					1.2,
					d + 3,
					if j == 3 then rust else ash,
					oxide,
					true,
					math.atan2(dy, dx)
				)
				lastX, lastY = nextX, nextY
			end
		elseif kind == "warehouse" or kind == "works" then
			local count = math.max(2, math.ceil(w / 29))
			local pitch = w / count
			-- Run purlins across the front and back wall heads, exposing the last
			-- bay under a missing sheet instead of leaving an unsupported monitor.
			for _, side in { -1, 1 } do
				part("Eave beam", 0, h, side * (front - 0.6), w + 1.2, 1.4, 1.7, tar, iron, true)
			end
			for i = 1, count do
				if fractured and i == count then
					local run = pitch * 0.56
					local rise = 6 * run / pitch
					part(
						"Roof remnant",
						half - pitch + run / 2,
						h + rise / 2,
						0,
						math.sqrt(run ^ 2 + rise ^ 2),
						1,
						d + 2,
						rust,
						oxide,
						true,
						math.atan2(rise, run)
					)
					part("Exposed purlin", half - pitch + run - 0.4, h + rise - 0.8, 0, 1.4, 1.2, d, tar, iron, true)
					for _, s in { -1, 1 } do
						part(
							"Web",
							half - pitch + run - 0.4,
							h + rise / 2,
							s * (front - 0.6),
							1.2,
							rise,
							1.4,
							tar,
							iron,
							true
						)
					end
					continue
				end
				part(
					"Sawtooth",
					(i - 0.5) * pitch - half,
					h + 3,
					0,
					math.sqrt(pitch * pitch + 36) + 0.35,
					1,
					d + 2,
					if i % 3 == 0 then rust else tar,
					oxide,
					true,
					math.atan2(6, pitch)
				)
				part("Monitor", i * pitch - half, h + 3, 0, 0.8, 6, d, ash, iron, true)
				part("Ridge flashing", i * pitch - half, h + 6, 0, 1.45, 0.65, d + 2.2, accent, oxide, false)
				part("Clerestory", i * pitch - half + 0.44, h + 3, 0, 0.15, 3.7, d - 3, paint[3], mat.Glass, false)
			end
		elseif kind == "diner" or kind == "motel" or kind == "canopy" then
			part("Deck", 0, h, 0, w + 3, 1.4, d + 3, tar, stone, true)
			part("Brow", 0, h, front + 1.6, w + 4, 2, 1.1, accent, iron)
			if kind ~= "canopy" then
				local level = if kind == "motel" then h * 0.5 else bay + 0.4
				part("Veranda", 0, level, front + 3.7, w, 1, 8, ash, stone, true)
				local postZ = front + (if folded then 7.1 else 6)
				for _, s in { -1, 1 } do
					post(s * (half - 3), postZ, level, 1.2)
					if w > 84 then
						post(s * math.max(door / 2 + 2, w * 0.17), postZ, level, 1.2)
					end
				end
				if kind == "motel" then
					-- Cut the floor around a 26-degree ramp along the back wall.
					local rise = level + 0.5
					local run = rise / math.tan(math.rad(26))
					local endX = half - 15
					local startX = endX - run
					local back = -front + 8
					part("Gallery", 0, level, 7.5, w - 2, 1, d - 15, ash, stone, true)
					local beamZ = back + 8
					part("Gallery girder", 0, level - 1, beamZ, w - 2, 1.3, 1.6, tar, iron, true)
					for _, side in { -1, 1 } do
						part("Interior pier", side * w * 0.26, level / 2, beamZ, 1.65, level, 1.65, tar, iron, true)
					end
					part(
						"Gallery return",
						(-half + 1 + startX) / 2,
						level,
						back,
						startX + half - 1,
						1,
						14,
						ash,
						stone,
						true
					)
					part("Upper landing", endX + 7, level, back, 14, 1, 14, ash, stone, true)
					local tilt = math.atan2(rise, run)
					part(
						"Gallery ramp",
						startX + run / 2,
						rise / 2 - 0.5,
						back,
						math.sqrt(run ^ 2 + rise ^ 2) + 0.6,
						1,
						12,
						ash,
						stone,
						true,
						tilt
					)
					part(
						"Stringer",
						startX + run / 2,
						rise / 2 - 0.86,
						back + 5.7,
						math.sqrt(run ^ 2 + rise ^ 2),
						1,
						1,
						tar,
						iron,
						true,
						tilt
					)
					part("Landing post", endX + 1, level / 2, back + 5, 1.5, level, 1.5, tar, iron, true)
					part("Guard", startX + run / 2, level + 3, back + 7, run, 0.6, 0.65, accent, iron, true)
					for _, xx in { startX, endX } do
						part("Stanchion", xx, level + 1.5, back + 7, 0.65, 3, 0.65, tar, iron, true)
					end
					if finishMotel then
						finishMotel(building, g, base, w, d, h, x)
					end
					part("Parapet", 0, level + 3, front + 7.4, w, 0.6, 0.6, tar, iron, true)
					for i = 1, math.floor(w / 13) do
						local xx = (i - 0.5) * w / math.floor(w / 13) - half
						if math.abs(xx) > door / 2 + 2.5 then
							part("Room", xx, level + 4, front + 0.2, 5, 7, 0.44, accent, wood)
							part("Room transom", xx, level + 8.1, front + 0.28, 5, 1, 0.36, tar, iron)
							part("Handle", xx + 1.85, level + 3.8, front + 0.54, 0.38, 0.86, 0.26, cream, iron)
							local plaque =
								part("Room number", xx, level + 5.8, front + 0.5, 1.86, 0.84, 0.15, tar, iron)
							local sign = Instance.new("SurfaceGui")
							sign.Face = Enum.NormalId.Back
							sign.CanvasSize = Vector2.new(128, 58)
							sign.MaxDistance = 110
							sign.Parent = plaque
							local glyph = Instance.new("TextLabel")
							glyph.BackgroundTransparency = 1
							glyph.TextColor3 = cream
							glyph.Font = Enum.Font.Highway
							glyph.TextScaled = true
							glyph.Size = UDim2.fromScale(1, 1)
							glyph.Text = tostring(200 + i)
							glyph.Parent = sign
						end
						part("Rail", xx, level + 1.5, front + 7.4, 0.5, 3, 0.5, tar, iron)
					end
				end
			end
		else
			local pitch = if kind == "chapel" then 0.46 else 0.21
			local ridge = half * math.tan(pitch)
			part("Ridge cap", 0, h + ridge, 0, 2, 0.74, d + 4, tar, oxide, false)
			for _, s in { -1, 1 } do
				if open then
					part("Cross tie", 0, h - 0.4, s * (front - 2), w, 1.25, 1.9, ash, wood, true)
				end
				part("King post", 0, h + ridge / 2, s * (front - 1), 1.8, ridge, 1.8, tar, wood, true)
				part(
					"Pitch",
					s * half * 0.5,
					h + half * math.tan(pitch) * 0.5,
					0,
					half / math.cos(pitch) + 2,
					1.15,
					d + 3,
					roof,
					if kind == "chapel" then mat.Brick else oxide,
					true,
					-s * pitch
				)
			end
		end
		if not collapsed and not open then
			local left = if seed % 2 == 0 then -1 else 1
			local length = math.min(w * 0.35, 28)
			local u = left * (half - length * 0.5 - 1)
			if kind ~= "diner" and kind ~= "motel" then
				box(
					"Patch awning",
					base * F(u, bay * 0.88, front + 2.9) * A(0.15, 0, if fractured then 0.034 else 0),
					length,
					0.55,
					6.4,
					if fractured then rust else accent,
					oxide,
					true
				)
			end
			local point = base * V(-left * (half - 2), 0, front + 4)
			for j = 1, 3 do
				g.put(
					building,
					if j == 3 then "Gravel" else "Brush",
					point.X + math.sin(seed + j * 2) * 2.9,
					point.Z + math.cos(seed + j * 2) * 2.9,
					seed + 42 * j,
					if j == 3 then 0.79 else 1.45,
					"scatter"
				)
			end
		end
		local width = math.min(door, 18)
		if folded then
			-- Use a neighboring bay when an open shell has a column on the centerline.
			local bayShift = if open and not collapsed and columnSpans % 2 == 0 then (w - 4) / (2 * columnSpans) else 0
			local rampRun = math.min(approachRun, math.max(8, half - width / 2 + bayShift - 0.3))
			local edge = width / 2 + rampRun - bayShift
			local lane = front + 3.4
			local left = ground(base * F(-edge, 0, lane))
			local right = ground(base * F(edge, 0, lane))
			local side = if math.abs(base.Y - left) < math.abs(base.Y - right) then -1 else 1
			local entrance = -side * bayShift
			part("Threshold landing", entrance, -0.375, front + 5, width, 0.75, 10, ash, stone, true)
			for _, s in { -1, 1 } do
				post(entrance + s * (width / 2 - 0.7), front + 9.3, -0.35, 1.2)
			end
			local top = base * V(entrance + side * width / 2, 0, lane)
			local toe = base * V(side * edge, (if side == -1 then left else right) - base.Y - 0.15, lane)
			local surface = CFrame.lookAt((top + toe) / 2, top)
			box(
				"Ramp",
				surface * F(0, -0.375, 0),
				math.min(width, 6),
				0.75,
				(top - toe).Magnitude + 0.5,
				ash,
				stone,
				true
			)
		else
			local fall = base.Y - ground(base * F(0, 0, front + approachRun)) + 0.42
			box(
				"Threshold",
				base * F(0, -fall / 2 - 0.32, front + approachRun / 2) * A(math.atan2(fall, approachRun), 0, 0),
				width,
				0.75,
				math.sqrt(approachRun * approachRun + fall * fall) + 0.65,
				ash,
				stone,
				true
			)
		end
	end
	local function tower(kind, x, z, d, h)
		start(kind)
		local base = footing(x, z, d, d, 0)
		if kind == "silo" or kind == "stack" or kind == "tank" then
			cylinder(base, 0, h, d, if kind == "stack" then rust else paint[1], true)
			for i = 1, 4 do
				cylinder(base, h * i / 4 - 1.5, 1.55, d + 0.55, if i == 3 then cream else tar, false)
			end
			if kind == "stack" then
				cylinder(base, h, 0.24, d * 0.85, tar, false)
			end
		else
			local shaft = kind == "bell" or kind == "radar"
			if shaft then
				box("Drum", base * F(0, h * 0.36, 0), d * 0.94, h * 0.72, d * 0.94, paint[3], stone, true)
			end
			for _, i in { -1, 1 } do
				for _, j in { -1, 1 } do
					box(
						"Upright",
						base * F(i * d * 0.41, h / 2, j * d * 0.41),
						1.6,
						h,
						1.6,
						if shaft then ash else tar,
						iron,
						true
					)
				end
			end
			box("Lookout", base * F(0, h * 0.72, 0), d, 1.6, d, paint[2], iron, true)
			box("Crown", base * F(0, h, 0), d + 2, 1.6, d + 2, paint[2], oxide, true)
			if kind == "radar" then
				box(
					"Radome",
					base * F(0, h + d * 0.23, 0),
					d * 1.14,
					d * 1.14,
					d * 1.14,
					cream,
					mat.SmoothPlastic,
					true,
					Enum.PartType.Ball
				)
			elseif kind == "bell" then
				cylinder(base, h * 0.82, h * 0.18, d * 0.37, rust, false)
				cylinder(base, h * 0.82, 1, d * 0.55, tar, false)
			else
				for _, s in { -1, 1 } do
					box("Guard", base * F(0, h * 0.72 + 2, s * d * 0.43), d, 3, 1, paint[2], oxide, true)
					box(
						"Brace",
						base * F(s * d * 0.41, h * 0.36, 0) * A(math.atan2(d * 0.82, h * 0.72), 0, 0),
						1,
						math.sqrt((d * 0.82) ^ 2 + (h * 0.72) ^ 2),
						1,
						tar,
						iron
					)
				end
			end
		end
	end
	local function wall(x, z, ex, ez, h)
		start("Perimeter")
		local dx, dz = ex - x, ez - z
		local length = math.sqrt(dx * dx + dz * dz)
		local count = math.ceil(length / 16)
		for i = 1, count do
			local t = (i - 0.5) / count
			local px, pz = x + dx * t, z + dz * t
			local lo = y(px - dx / (2 * count), pz - dz / (2 * count))
			local hi = y(px + dx / (2 * count), pz + dz / (2 * count))
			local H = h + math.abs(hi - lo) + 0.6
			box(
				"Wall",
				F(site.x + px, math.min(lo, hi) + H / 2 - 0.6, site.z + pz) * A(0, -math.atan2(dz, dx), 0),
				length / count + 0.1,
				H,
				1.4,
				ash,
				stone,
				true
			)
		end
	end
	local function prop(key, x, z, yaw, scale, mode)
		g.put(root, key, site.x + x, site.z + z, yaw, scale, mode or "scatter")
	end
	local builders = { hall = hall, tower = tower, prop = prop, wall = wall }
	local deadline = os.clock() + 0.008
	for i, e in entries do
		builders[e[1]](table.unpack(e, 2))
		if yieldWork and (i % 4 == 0 or os.clock() >= deadline) then
			yieldWork()
			deadline = os.clock() + 0.008
		end
	end
end
