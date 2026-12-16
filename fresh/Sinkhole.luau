-- The Syndicate's stranded paddle steamer, suspended across the drowned Shaft 92 fault.
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local pi = math.pi
local metal, steel, light = Enum.Material.CorrodedMetal, Enum.Material.Metal, Enum.Material.Neon
local rgb = Color3.fromRGB
local ink, rust, cream, jade = rgb(47, 43, 48), rgb(129, 63, 47), rgb(232, 207, 152), rgb(35, 97, 88)
local brass, aqua, pink, wine = rgb(202, 143, 52), rgb(66, 237, 204), rgb(255, 91, 125), rgb(129, 34, 55)
local function lettering(p, face, text, color)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Paint"
	gui.Face = face
	gui.CanvasSize = Vector2.new(960, 180)
	gui.MaxDistance = 550
	gui.LightInfluence = 0.3
	gui.Parent = p
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(0.96, 0.91)
	label.Position = UDim2.fromScale(0.02, 0.045)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = color
	label.Text = text
	label.Parent = gui
end

return function(root, g, site)
	local club = Instance.new("Model")
	club.Name = "Shaft 92"
	local origin = F(site.x, 0, site.z)
	local function y(x, z)
		return g.required(site.x + x, site.z + z).Y
	end
	local function part(name, cf, w, h, d, c, m, solid, round)
		local p = Instance.new("Part")
		p.Name = name
		if round then
			p.Shape = Enum.PartType.Cylinder
		end
		p.Anchored = true
		p.CanTouch = false
		p.CanCollide = solid == true
		p.CanQuery = p.CanCollide
		p.CastShadow = math.min(w, h, d) > 0.8 and math.max(w, h, d) > 6
		p.Size = V(w, h, d)
		p.Color = c
		p.Material = m or steel
		p.CFrame = origin * cf
		p.Parent = club
		return p
	end
	local function drum(name, cf, d, h, c, m, solid)
		return part(name, cf * A(0, 0, pi / 2), h, d, d, c, m, solid, true)
	end
	local function cable(a, b, w, color)
		part("Stay", CFrame.lookAt((a + b) * 0.5, b), w, w, (a - b).Magnitude + 0.25, color, metal)
	end
	local function pier(x, z, top, w, d)
		local bottom = y(x, z) - 2
		assert(top > bottom, "Cable seat below ground")
		part("Anchorage", F(x, (top + bottom) * 0.5, z), w, top - bottom, d, ink, Enum.Material.Concrete, true)
	end
	local deck = y(35, 0) + 7
	for x = 40, 126, 6 do
		deck = math.max(deck, y(x, 0) + 3)
	end
	club:SetAttribute("DeckY", deck)
	local function at(x, h, z)
		return F(x, deck + h, z)
	end
	local function guard(x1, x2, z, level, c)
		part("Rail", at((x1 + x2) / 2, level + 3.4, z), x2 - x1, 0.64, 0.72, c, steel, true)
		local steps = math.ceil((x2 - x1) / 22)
		for j = 0, steps do
			part("Baluster", at(x1 + (x2 - x1) * j / steps, level + 1.7, z), 0.65, 3.4, 0.65, c, steel)
		end
	end
	local function ramp(x1, x2, z, lo, hi, width)
		local rise = hi - lo
		local length = math.sqrt((x2 - x1) ^ 2 + rise ^ 2)
		local basis = at((x1 + x2) / 2, (lo + hi) / 2, z) * A(0, 0, math.atan2(rise, x2 - x1))
		part("Ramp", basis * F(0, -0.56, 0), length + 0.35, 1.12, width, cream, Enum.Material.WoodPlanks, true)
		for _, s in { -1, 1 } do
			local edge = basis * F(0, 0, s * (width / 2 - 0.32))
			part("Handrail", edge * F(0, 3, 0), length, 0.65, 0.65, brass, steel, true)
			for _, u in { -0.48, 0, 0.48 } do
				part("Post", edge * F(length * u, 1.5, 0), 0.55, 3, 0.55, ink, steel)
			end
		end
	end
	-- Ride over the lip on the west, then use the same grade across both spans.
	ramp(35, 97, 0, y(35, 0) - deck - 0.28, 0, 19)
	local function bridge(a, b, width)
		local count = math.ceil((b - a) / 38)
		local run = (b - a) / count
		for j = 1, count do
			local x = a + (j - 0.5) * run
			part("Gangway", at(x, -0.7, 0), run + 0.04, 1.4, width, if j % 3 == 0 then rust else ink, metal, true)
			for _, s in { -1, 1 } do
				local z = s * (width / 2 - 0.5)
				part("Stringer", at(x, -2.6, z), run, 3.1, 1, brass, metal, true)
				part("Rail", at(x, 3.5, z), run, 0.7, 0.8, cream, steel, true)
				for _, f in { -0.5, 0 } do
					part("Post", at(x + f * run, 1.8, z), 0.65, 3.6, 0.65, ink, steel)
				end
				part("Marker", at(x, 3.95, z), 6, 0.22, 0.9, aqua, light)
			end
		end
	end
	bridge(97, 306, 19)
	bridge(554, 832, 16)

	-- Each paired tower has independent pier lengths and a winch station on the far ridge.
	local function suspension(x, spread, low, top)
		local peak = deck + top
		local function sag(z)
			return V(x, deck + low + (top - low) * (z / 183) ^ 2, z)
		end
		for _, s in { -1, 1 } do
			local z = s * 183
			local shoe = math.max(y(x - 10, z), y(x + 10, z), y(x, z)) + 6
			peak = math.max(peak, shoe + 38)
		end
		top = peak - deck
		for _, s in { -1, 1 } do
			local z = s * 183
			local shoe = math.max(y(x - 10, z), y(x + 10, z), y(x, z)) + 6
			for _, u in { -1, 1 } do
				pier(x + 10 * u, z, shoe, 10, 13)
				part("Headframe", F(x + 10 * u, (peak + shoe) / 2, z), 4, peak - shoe, 5, rust, metal, true)
				cable(V(x + 10 * u, shoe, z), V(x - 10 * u, peak, z), 1.6, ink)
			end
			part("Cable saddle", F(x, peak, z), 28, 6, 9, brass, steel, true)
			part("Headlight", F(x, peak + 3.6, z), 6, 1.3, 3, pink, light)
			local hoist = s * 302
			local floor = -math.huge
			for _, i in { -14, 0, 14 } do
				for _, j in { -11, 0, 11 } do
					floor = math.max(floor, y(x + i, hoist + j) + 3)
				end
			end
			for _, i in { -14, 14 } do
				for _, j in { -11, 11 } do
					pier(x + i, hoist + j, floor, 5, 5)
				end
			end
			local frame = F(x, floor, hoist)
			part("Winch deck", frame, 40, 2, 34, ink, steel, true)
			for _, u in { -1, 1 } do
				part("Winch cheek", frame * F(15 * u, 10, 0), 3, 20, 28, rust, metal, true)
				part("Spool flange", frame * F(10 * u, 10, 0), 2, 17, 17, brass, steel, true, true)
			end
			part("Hauling drum", frame * F(0, 10, 0), 32, 12, 12, ink, steel, true, true)
			part("Winch roof", frame * F(0, 20, 0) * A(-0.13 * s, 0, 0), 40, 2, 32, jade, metal, true)
			cable(V(x, peak, z), V(x, floor + 10, hoist), 1.8, ink)
			local points = { 0, spread, math.max(92, spread + 28), 140, 183 }
			for j = 2, #points do
				cable(sag(s * points[j - 1]), sag(s * points[j]), 1.4, ink)
			end
			cable(sag(spread * s), V(x, deck - 3, spread * s), 1.25, brass)
			part("Hanger", at(x, -1, spread * s), 4, 6, 3, rust, steel, true)
		end
		part("Keel beam", at(x, -3, 0), 5, 4, spread * 2 + 4, ink, steel, true)
	end
	suspension(178, 10, 29, 111)
	suspension(337, 53, 75, 158)
	suspension(525, 53, 77, 166)
	suspension(715, 9, 27, 106)
	suspension(887, 44, 47, 123)

	-- A broad packet hull with round ends and stepped promenade decks.
	local function packet(name, x1, x2, zRadius, level, depth, c)
		part(name, at((x1 + x2) / 2, level - depth / 2, 0), x2 - x1, depth, 2 * zRadius, c, steel, true)
		for _, x in { x1, x2 } do
			drum(name, at(x, level - depth / 2, 0), zRadius * 2, depth, c, steel, true)
		end
	end
	packet("Bilge", 353, 508, 43, -11, 10, rust)
	packet("Hull", 350, 510, 51, -2, 10, ink)
	packet("Main deck", 350, 510, 54, 0, 2, cream)
	packet("Promenade", 375, 488, 39, 17, 1.7, cream)
	packet("Texas deck", 400, 472, 26, 34, 1.7, jade)
	-- Faceted steel bulwarks follow the circular ends. At the main deck, stop
	-- beside the existing bridge rails so both gangways remain unobstructed.
	local function bulwark(a, b, color)
		local mid = (a + b) * 0.5
		part("Bulwark", CFrame.lookAt(mid, b), 0.8, 3.6, (b - a).Magnitude + 0.36, color, metal, true)
	end
	local function roundGuard(x, dir, radius, level, mouth)
		local limit = math.acos(mouth / radius)
		for _, side in { -1, 1 } do
			local prev = at(x, level + 1.8, radius * side).Position
			for i = 1, 4 do
				local angle = limit * i / 4
				local nextPoint =
					at(x + dir * radius * math.sin(angle), level + 1.8, side * radius * math.cos(angle)).Position
				bulwark(prev, nextPoint, if level == 17 then brass else jade)
				prev = nextPoint
			end
		end
	end
	roundGuard(350, -1, 53, 0, 9)
	roundGuard(510, 1, 53, 0, 7.5)
	roundGuard(375, -1, 38, 17, 0)
	roundGuard(488, 1, 38, 17, 0)
	roundGuard(400, -1, 25, 34, 0)
	roundGuard(472, 1, 25, 34, 0)
	for _, s in { -1, 1 } do
		part("Boot stripe", at(430, -5, s * 51), 161, 1.1, 0.5, brass, steel)
		part("Neon ribbon", at(430, -1, s * 54), 161, 0.5, 0.45, pink, light)
		for _, u in { 0, 17 } do
			local limit = if u == 0 then 32 else 20
			local first, last = if u == 0 then 362 else 390, if u == 0 then 501 else 480
			for i = 0, 6 do
				local x = first + (last - first) * i / 6
				part("Colonnade", at(x, u + 8, s * limit), 1.8, 16, 1.8, cream, steel, true)
				part("Capital", at(x, u + 14.6, s * limit), 3.5, 2, 3.5, brass, steel)
			end
			part("Cornice", at((first + last) / 2, u + 15, s * limit), last - first + 4, 1.4, 3, jade, steel, true)
		end
		guard(350, 510, 53 * s, 0, cream)
		if s < 0 then
			guard(375, 488, -38, 17, brass)
			guard(400, 472, -25, 34, cream)
		else
			guard(375, 386, 38, 17, brass)
			guard(407, 488, 38, 17, brass)
			guard(400, 434, 25, 34, cream)
			guard(452, 472, 25, 34, cream)
		end
		-- Starboard and port paddle drums, with a cast rim and radial spokes.
		local side = at(397, -4, s * 59) * A(0, pi / 2, 0)
		part("Paddle casing", side, 11, 37, 37, wine, steel, true, true)
		part("Paddle rim", side * F(-s * 5.8, 0, 0), 1.1, 35, 35, brass, steel, true, true)
		part("Paddle disk", side * F(-s * 6.4, 0, 0), 0.65, 32, 32, jade, steel, true, true)
		for i = 1, 6 do
			part("Spoke", side * F(-s * 7, 0, 0) * A(i * pi / 6, 0, 0), 1, 1.4, 33, cream, steel)
		end
		part("Hub", side * F(-s * 7.7, 0, 0), 2.5, 7, 7, brass, steel, true, true)
		local stack = at(449, 34, 14 * s)
		drum("Funnel", stack * F(0, 26, 0), 13, 52, ink, metal, true)
		for _, u in { 6, 39, 44 } do
			drum("Steam band", stack * F(0, u, 0), 14, 2, brass, steel)
		end
		drum("Flared cap", stack * F(0, 53, 0), 17, 5, wine, steel, true)
		drum("Flue lip", stack * F(0, 55.8, 0), 18, 1, aqua, light)
		drum("Throat", stack * F(0, 56.4, 0), 15, 0.35, ink, steel)
		cable(V(449, deck + 71, 14 * s), V(412, deck + 34, 24 * s), 0.65, ink)
		cable(V(449, deck + 71, 14 * s), V(477, deck + 34, 23 * s), 0.65, ink)
	end
	-- Ramps run alongside the smaller deck above, leaving the central route open.
	ramp(346, 387, 43, 0, 17, 8)
	-- Leave a full turning bay between the top of the first ramp and the second handrail.
	ramp(399, 435, 30, 17, 34, 8)
	part("Upper gangway", at(397, 16.1, 42), 21, 1.8, 12, cream, steel, true)
	guard(387, 407, 47.7, 17, brass)
	guard(435, 451, 33.6, 34, cream)
	part("Stack landing", at(443, 33, 29), 17, 2, 10, jade, steel, true)
	-- Close the free end of each landing and brace its projecting edge back to the deck.
	for _, landing in { { 407, 38, 47.7, 17 }, { 451, 25, 33.6, 34 } } do
		local x, inner, outer, h = table.unpack(landing)
		bulwark(at(x, h + 1.8, inner).Position, at(x, h + 1.8, outer).Position, brass)
		for _, dx in { -12, -2 } do
			local low = at(x + dx, h - 17, outer - 1).Position
			local high = at(x + dx, h - 1, outer - 1).Position
			part("Landing stanchion", F((low + high) * 0.5), 1.2, 16, 1.2, ink, steel, true)
		end
	end
	-- Pilot house, backlit sign and steam whistle.
	part("Pilot base", at(407, 38, 0), 33, 8, 25, cream, steel, true)
	part("Wheelhouse glass", at(407, 46, 0), 35, 8, 26, jade, Enum.Material.Glass, true)
	part("Visor", at(407, 51, 0), 40, 2, 31, cream, steel, true)
	for _, xx in { 394, 401, 408, 415, 422 } do
		for _, s in { -1, 1 } do
			part("Mullion", at(xx, 46, s * 13), 0.8, 8, 1, brass, steel)
		end
	end
	for _, step in { 0, 1, 2 } do
		part(
			"Crown",
			at(407, 53 + step * 2, 0),
			30 - step * 6,
			2,
			21 - step * 4,
			if step == 1 then brass else wine,
			steel,
			true
		)
	end
	for _, s in { -1, 1 } do
		local sign = part("Marquee", at(446, 26, s * 21.6), 48, 10, 1.2, wine, steel, true)
		lettering(sign, if s == 1 then Enum.NormalId.Back else Enum.NormalId.Front, "THE  NINETY TWO", cream)
		part("Marquee neon", at(446, 31, s * 21.6), 49, 0.45, 1.5, pink, light)
	end
	-- Felt tables share the wide lower saloon. The upper level has the cocktail bar.
	for _, x in { 382, 416, 450, 484 } do
		for _, s in { -1, 1 } do
			local cf = at(x, 0, s * 17)
			-- Low enamel shades bring the felt out of the shadow of the promenade.
			drum("Shade", cf * F(0, 14.85, 0), 6.1, 0.9, brass, steel)
			local lens = drum("Opal glass", cf * F(0, 14.28, 0), 5.3, 0.32, rgb(255, 219, 154), light)
			local lamp = Instance.new("SurfaceLight")
			lamp.Face = Enum.NormalId.Left
			lamp.Color = rgb(255, 206, 143)
			lamp.Range = 24
			lamp.Brightness = 2.25
			lamp.Angle = 114
			lamp.Shadows = false
			lamp.Parent = lens
			drum("Pedestal", cf * F(0, 1.6, 0), 3, 3.2, brass, steel, true)
			drum("Table rail", cf * F(0, 3.2, 0), 12, 1, wine, Enum.Material.WoodPlanks, true)
			drum("Felt", cf * F(0, 3.75, 0), 11, 0.2, jade, steel)
			for _, angle in { 0, 2.1, 4.2 } do
				drum("Stool", cf * F(math.cos(angle) * 8, 1.25, math.sin(angle) * 8), 3, 2.5, ink, steel, true)
			end
		end
	end
	part("Cocktail counter", at(430, 19, -9), 52, 4, 5, ink, steel, true)
	part("Bar rail", at(430, 21, -9), 54, 0.8, 6, brass, steel, true)
	part("Light well", at(430, 32, -9), 54, 0.7, 4, aqua, light)
	-- Suspended eastern intake, with an exposed cage dipping toward Vault 39.
	drum("Satellite", at(890, -1, 0), 126, 2, cream, steel, true)
	drum("Satellite rim", at(890, -3, 0), 124, 3, brass, steel, true)
	drum("Intake", at(890, -18, 0), 26, 32, ink, metal, true)
	for i = 0, 11 do
		local a = pi * i / 6
		local x, z = 890 + math.cos(a) * 54, math.sin(a) * 54
		if i ~= 6 then
			part("Pylon", at(x, 10, z), 2.4, 20, 2.4, jade, steel, true)
		end
		if i ~= 5 and i ~= 6 then
			local p = at(890, 3, 0) * A(0, -a - pi / 12, 0) * F(54, 0, 0)
			part("Guard", p, 1, 1, 30, rust, steel, true)
		end
	end
	drum("Intake canopy", at(890, 21, 0), 114, 2, jade, steel, true)
	drum("Signal", at(890, 22.5, 0), 86, 1, aqua, light)
	drum("Registry", at(890, 3, 0), 18, 6, ink, metal, true)
	drum("Hatch", at(890, 6, 0), 14, 1.6, brass, steel, true)
	-- Toll booths and ticket gate on the west bank.
	for _, v in { { -92, 77, 90, 40, 21 }, { 68, -64, 44, 28, 28 } } do
		local x, z, w, d, height = unpack(v)
		local floor = math.max(
			y(x - w / 2, z - d / 2),
			y(x + w / 2, z - d / 2),
			y(x - w / 2, z + d / 2),
			y(x + w / 2, z + d / 2)
		) + 1
		for _, s in { -1, 1 } do
			for _, u in { -1, 1 } do
				-- Inset the southeast support clear of the diagonal valet approach.
				local inset = if x < 0 and s == 1 and u == 1 then 17 else 4
				pier(x + s * (w / 2 - inset), z + u * (d / 2 - 4), floor + height, 2, 2)
			end
		end
		part("Toll roof", F(x, floor + height, z), w, 2, d, jade, steel, true)
		pier(x, z, floor, w * 0.35, d * 0.57)
		part("Kiosk", F(x, floor + 5, z), w * 0.35, 13, d * 0.57, wine, steel, true)
		part("Glass", F(x, floor + 11, z), w * 0.37, 5, d * 0.59, ink, steel, true)
		local sign = part("Route", F(x, floor + height - 1, z + d / 2), w, 5, 1, ink, steel, true)
		lettering(sign, Enum.NormalId.Back, if x < 0 then "SYNDICATE  /  VALET" else "SHAFT 92  /  KEYS >", pink)
	end
	club.Parent = root
	return club
end
