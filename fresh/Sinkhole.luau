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
	return label
end

return function(root, g, site)
	local club = Instance.new("Model")
	club.Name = "Shaft 92"
	club.Parent = root
	local origin = F(site.x, 0, site.z)
	local function y(x, z)
		return g.required(site.x + x, site.z + z).Y
	end
	local function part(name, cf, w, h, d, c, m, solid, round)
		if g.checkpoint then
			g.checkpoint()
		end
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
		return part("Stay", CFrame.lookAt((a + b) * 0.5, b), w, w, (a - b).Magnitude + 0.25, color, metal)
	end
	local function pier(x, z, top, w, d)
		-- The flooded crater now reaches the cable seats. Extend each pier
		-- through the water surface to the actual rock under the shaft.
		local bottom = (if g.bed then g.bed(site.x + x, site.z + z) else y(x, z)) - 2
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
	-- Passengers coming back from the van can see the boarding gate above the ramp.
	for _, s in { -1, 1 } do
		part("Ticket stanchion", at(97, 6, s * 9), 1, 12, 1, brass, metal, true)
	end
	local gate = part("Boarding gate", at(97, 13, 0) * A(0, pi / 2, 0), 22, 4.5, 1, wine, steel, true)
	lettering(gate, Enum.NormalId.Front, "THE NINETY TWO   /   SALOON", cream)
	lettering(gate, Enum.NormalId.Back, "←  VALET      /      KEYS  →", cream)

	-- A swimmer can climb either span. Turn the opening sideways so a
	-- player walking straight out from the deck meets a solid guard.
	local function rescue(x, edge, s, run)
		local z = edge + s * 3.5
		part("Rescue landing", at(x, -0.7, z), 9, 1.4, 6.2, ink, metal, true)
		for _, dir in { -1, 1 } do
			local length = (run - 9) / 2
			part("Rail", at(x + dir * (4.5 + length / 2), 3.5, edge), length, 0.7, 0.8, cream, steel, true)
			part("Post", at(x + dir * 4.5, 1.8, edge), 0.65, 3.6, 0.65, brass, steel)
		end
		part("Return rail", at(x - 4.25, 3.5, z), 0.6, 0.7, 7, brass, steel, true)
		local guardZ = z + 2.7 * s
		local panel = part("Life station", at(x, 1.9, guardZ), 9, 3.8, 0.6, jade, steel, true)
		lettering(
			panel,
			if s < 0 then Enum.NormalId.Front else Enum.NormalId.Back,
			if s < 0 then "← LADDER" else "LADDER →",
			cream
		)
		part("Marker", at(x, 3.95, guardZ), 6, 0.3, 0.9, aqua, light)
		-- The surface ray hits water in the flooded shaft. Extend the foot
		-- six studs below it and keep the last rung flush with the landing.
		local span = 2 * math.ceil((deck - y(x + 5.5, z) + 6) / 2)
		local ladder = Instance.new("TrussPart")
		ladder.Name = "Rescue ladder"
		ladder.Size = V(2, span, 2)
		ladder.CFrame = origin * at(x + 5.5, -span / 2, z)
		ladder.Color = brass
		ladder.Material = steel
		ladder.Anchored = true
		ladder.CanCollide = true
		ladder.CanTouch = false
		ladder.Parent = club
	end
	local function bridge(a, b, width, ladderSide)
		local count = math.ceil((b - a) / 38)
		local run = (b - a) / count
		for j = 1, count do
			local x = a + (j - 0.5) * run
			part("Gangway", at(x, -0.7, 0), run + 0.04, 1.4, width, if j % 3 == 0 then rust else ink, metal, true)
			for _, s in { -1, 1 } do
				local z = s * (width / 2 - 0.5)
				part("Stringer", at(x, -2.6, z), run, 3.1, 1, brass, metal, true)
				if j == 4 and s == ladderSide then
					part("Post", at(x - run / 2, 1.8, z), 0.65, 3.6, 0.65, ink, steel)
					rescue(x, z, s, run)
					continue
				end
				part("Rail", at(x, 3.5, z), run, 0.7, 0.8, cream, steel, true)
				for _, f in { -0.5, 0 } do
					part("Post", at(x + f * run, 1.8, z), 0.65, 3.6, 0.65, ink, steel)
				end
				part("Marker", at(x, 3.95, z), 6, 0.22, 0.9, aqua, light)
			end
		end
	end
	bridge(97, 306, 19, -1)
	bridge(554, 832, 16, 1)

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
		if i ~= 6 and i ~= 0 then
			part("Pylon", at(x, 10, z), 2.4, 20, 2.4, jade, steel, true)
		end
		if i ~= 5 and i ~= 6 and i ~= 0 and i ~= 11 then
			local p = at(890, 3, 0) * A(0, -a - pi / 12, 0) * F(54, 0, 0)
			part("Guard", p, 1, 1, 30, rust, steel, true)
		end
	end
	-- The service crossing survives between the intake and East Bank.
	-- Land on the existing street grade beyond the submerged shelf.
	local shore = y(1140, 0) - 0.22
	for _, side in { -1, 1 } do
		local a = at(890 + math.cos(pi / 6) * 54, 3, side * 27).Position
		local b = at(944, 3, side * 6).Position
		part("Guard", CFrame.lookAt((a + b) / 2, b), 1, 1, (a - b).Magnitude + 0.35, rust, steel, true)
		part("Toll post", at(944, 10, side * 6), 1.3, 20, 1.3, jade, steel, true)
		guard(944, 1044, side * 6, 0, brass)
		part("Crossing beam", at(998, -2.3, side * 5.2), 94, 2, 1, rust, metal, true)
	end
	-- Both painted faces must stand proud of the two 1.3-stud toll posts.
	local toll = part("East bank sign", at(944, 12, 0) * A(0, pi / 2, 0), 22, 4, 1.6, wine, steel, true)
	lettering(toll, Enum.NormalId.Back, "VALET   /   VIA SALOON", cream)
	lettering(toll, Enum.NormalId.Front, "EAST BANK   /   FLATS", cream)
	part("Service crossing", at(998, -0.81, 0), 93, 1.5, 13, ink, metal, true)
	for _, x in { 991, 1044, 1092 } do
		local h = deck + (shore - deck) * math.max(0, (x - 1044) / 96)
		pier(x, 0, h - 1.4, 5, 6)
		part("Bearing", F(x, h - 1.6, 0), 6, 1.35, 12, rust, metal, true)
	end
	ramp(1044, 1140, 0, 0, shore - deck, 13)
	drum("Intake canopy", at(890, 21, 0), 114, 2, jade, steel, true)
	drum("Intake crown", at(890, 22.5, 0), 86, 1, ink, metal)
	drum("Beacon plinth", at(890, 25, 0), 14, 4, rust, metal)
	drum("Signal", at(890, 28, 0), 9, 2, aqua, light)
	drum("Storm hood", at(890, 29.5, 0), 12, 1, ink, metal)
	-- Tie the fork sign between the two existing intake pylons.
	local fork =
		part("Water fork", at(890 - 54 * math.cos(pi / 6), 14.7, 0) * A(0, pi / 2, 0), 54, 6, 0.8, wine, steel, true)
	lettering(fork, Enum.NormalId.Front, "<  FILL LINE     /     WATER RIGHTS  >", cream)
	lettering(fork, Enum.NormalId.Back, "RETURN   /   NINETY TWO", cream)
	drum("Registry", at(890, 3, 0), 18, 6, ink, metal, true)
	drum("Hatch", at(890, 6, 0), 14, 1.6, brass, steel, true)
	-- The salvaged gear stands on the steamer and intake floors, high above the
	-- rock. Set its final pivot from the supported deck, not the ravine bottom.
	local function cargo(key, x, h, z, yaw, scale, mode)
		local model = g.put(club, key, site.x + x, site.z + z, yaw, scale, mode or "solid")
		model:PivotTo(origin * at(x, h, z) * A(0, math.rad(yaw), 0))
	end
	-- Pruitt's poker table hides the abandoned shaft. A pair of timbers
	-- across the hatch and a stack of unpaid markers are all that remain.
	drum("Sealed 92", at(416, 0.09, -17), 12.8, 0.18, ink, metal)
	for _, side in { -1, 1 } do
		part(
			"Hatch brace",
			at(416, 0.25, -17 + side * 2.45) * A(0, 0.14, 0),
			11.8,
			0.19,
			1.32,
			rust,
			Enum.Material.WoodPlanks
		)
	end
	local plaque = part("Closure order", at(416, 3.2, -11.0), 7, 1.45, 0.24, ink, steel)
	lettering(plaque, Enum.NormalId.Back, "92   /   KEEP SEALED", cream)
	for i, v in { { -2, 1.2, 0.27 }, { -1.1, 2, 0.15 }, { 0.1, 1.5, -0.21 } } do
		part(
			"Cut deck",
			at(416 + v[1], 3.87, -17 + v[2]) * A(0, v[3], 0),
			0.71,
			0.04,
			1.03,
			if i == 1 then wine else cream,
			Enum.Material.SmoothPlastic
		)
	end
	drum("House markers", at(418, 4.15, -16), 0.76, 0.6, brass, steel)
	cargo("Scrapper", 416, 0, -25, 0, 0.88, "upright")
	cargo("Scrapper", 428, 17, -14, 0, 0.92, "upright")
	cargo("Drum", 454, 17, -14, 34, 0.95)
	cargo("Crate", 459, 17, -14, 12, 0.83)
	-- Project the board inboard from the first column so both gangways see it.
	local route = part("Saloon stairs", at(362, 10, 24.8) * A(0, pi / 2, 0), 13, 3.1, 0.6, wine, steel)
	lettering(route, Enum.NormalId.Front, "BAR   /   UPPER DECK", cream)
	lettering(route, Enum.NormalId.Back, "←  BAR   /   VALET  ↑", cream)
	-- Shaft 91 still produces water. Follow the overhead header from the
	-- intake standpipe to a pair of pressure vessels at the north wall.
	local function header(a, b)
		local cf = CFrame.lookAt((a + b) / 2, b) * A(0, pi / 2, 0)
		part("Runoff main", cf, (b - a).Magnitude + 1.25, 1.75, 1.75, jade, metal, true, true)
	end
	-- The return line rides under the south girder and disappears
	-- into the bank below the kiosk. Keep it below both walking surfaces.
	local elbow = at(1044, -4, 5.2).Position
	header(at(890, -4, 5.2).Position, elbow)
	header(elbow, F(1140, shore - 4, 5.2).Position)
	drum("Shaft 91 riser", at(890, 10.3, -5), 2.4, 7.8, jade, metal, true)
	header(at(890, 14, -5).Position, at(890, 14, -38).Position)
	header(at(882, 14, -38).Position, at(898, 14, -38).Position)
	for _, x in { 882, 898 } do
		drum("Filter", at(x, 6, -38), 9, 12, jade, metal, true)
		drum("Band", at(x, 9, -38), 9.23, 0.85, brass, steel)
		drum("Neck", at(x, 13, -38), 2.1, 2.6, ink, metal, true)
		cargo("Drum", x, 0, -30, 9, 1.12)
		cargo("Pump", x, 5.4, -33.2, 0, 1.18, "upright")
	end
	local source = part("Vault water", at(890, 9.5, -33.22), 22, 4, 0.7, ink, steel)
	lettering(source, Enum.NormalId.Back, "91   /   VAULT 39 RUNOFF", aqua)
	-- A collector guards the dispatch ledger, across from the filling line.
	part("Collector desk", at(890, 1.8, 33), 24, 3.6, 4, wine, Enum.Material.WoodPlanks, true)
	part("Ledger lip", at(890, 3.8, 33), 25, 0.4, 4.5, brass, steel, true)
	cargo("Scrapper", 888, 0, 38, 180, 0.96, "upright")
	cargo("Meter", 905, 0, 34, 178, 0.94)
	cargo("Crate", 876, 0, 36, 7, 1.05)
	cargo("Bench", 863, 0, 25, 98, 1.02)
	local ledger = part("Pruitt ledger", at(890, 2.1, 30.93), 21, 3, 0.25, ink, steel)
	lettering(ledger, Enum.NormalId.Front, "WATER  4   /   PROTECTION  6", cream)
	for _, x in { 885, 897 } do
		part("Float rod", at(x, 16, 33), 0.22, 8, 0.22, brass, steel)
	end
	local rate = part("Water office", at(891, 11, 33), 22, 4.2, 0.65, jade, steel)
	local office = lettering(rate, Enum.NormalId.Front, "PRUITT   /   WATER RIGHTS", cream)
	for i, x in { 883, 885, 895 } do
		part("Waybill", at(x, 4.04, 33) * A(0, i * 0.21, 0), 1.45, 0.08, 2, cream, Enum.Material.SmoothPlastic)
	end
	-- A water racket makes the front page. The rack's glass faces local +X.
	local press = g.put(club, "NewsRack", site.x - 85, site.z + 92, 5, 1.12, "solid")
	local front = lettering(press.glass, Enum.NormalId.Right, "BRAZOS POST\nPRUITT HIKES\nWATER FEES\nAGAIN", ink)
	front.Parent.CanvasSize = Vector2.new(420, 324)
	front.Parent.MaxDistance = 60
	front.BackgroundTransparency = 0
	front.BackgroundColor3 = cream
	-- Use the west end of the canopy. The counter, van and freight lane stay clear.
	local headline = front.Text
	local assignment, group, waterBoard
	local function waterRights()
		local plan = club:GetAttribute("SinkholePlan")
		if club:GetAttribute("FieldStep") ~= 3 or (plan ~= 1 and plan ~= 2) then
			plan = 0
		end
		if assignment == plan then
			return
		end
		assignment = plan
		if group then
			group:Destroy()
			group = nil
		end
		if plan == 0 then
			office.Text = "PRUITT   /   WATER RIGHTS"
			front.Text = headline
			if waterBoard then
				waterBoard.Text = office.Text
			end
			return
		end
		group = Instance.new("Folder")
		group.Name = "Valet water desk"
		local function place(id, role, x, z, yaw, scale)
			local asset = g.put(group, id, site.x + x, site.z + z, yaw, scale, "upright")
			asset.Name = role
			if id == "Scrapper" then
				asset.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
				asset:SetAttribute("DistrictRole", asset.Name)
				asset:SetAttribute("DistrictFaction", 7)
				asset:AddTag("DistrictStaff")
			end
		end
		if plan == 1 then
			office.Text = "WATER CONTRACT   /   +4 CAPS PER SHIPMENT"
			front.Text = "BRAZOS POST\nWATER CONTRACT\n+4 CAPS PER\nWATER SHIPMENT"
			place("Meter", "Waybills", -113, 91, -64, 0.96)
			place("Crate", "Water shipment", -126, 91, 8, 1.04)
			place("Crate", "Sealed cases", -121, 90, -7, 0.86)
			place("Scrapper", "Shipping clerk", -116, 92, 108, 1)
			place("Scrapper", "Freight porter", -123, 95, -148, 0.97)
		else
			office.Text = "OPEN CISTERN   /   BEDS AND WATER REQUIRED"
			front.Text = "BRAZOS POST\nCISTERN OPEN\n+1 RESIDENT PER WIN\nWITH A BED AND WATER"
			place("Cistern", "Public tank", -126, 91, -8, 0.92)
			place("Hydrant", "Draw point", -121, 92, 8, 0.96)
			place("Scrapper", "Attendant", -119, 89, -34, 1)
			place("Scrapper", "Traveler", -118, 94, -124, 0.96)
			place("Scrapper", "Arrival", -114, 93, -105, 1.02)
		end
		if waterBoard then
			waterBoard.Text = office.Text
		end
		group.Parent = club
	end
	club:GetAttributeChangedSignal("SinkholePlan"):Connect(waterRights)
	-- The valet sends bags straight to the steamer. The far sheave clamps to
	-- the south hanger of the first hull frame, just outside the curved rail.
	local function baggageLine(roof)
		local west, east = V(-92, roof + 17, 94), at(337, 15, 53).Position
		local run = east - west
		local yaw = math.atan2(-run.Z, run.X)
		for _, dx in { -11, 11 } do
			cable(V(west.X + dx, roof, west.Z), west, 1.3, rust)
		end
		for _, axle in { west, east } do
			part("Baggage sheave", F(axle) * A(0, yaw + pi / 2, 0), 2, 4, 4, brass, metal, false, true)
		end
		cable(west, east, 0.55, ink)
		local car = Instance.new("Model")
		car.Name = "Pruitt Express"
		car.Parent = club
		local pickup, delivery = west:Lerp(east, 0.048), west:Lerp(east, 0.973)
		local tray = F(pickup - V(0, 11, 0)) * A(0, yaw, 0)
		local wheel = tray * F(0, 11, 0) * A(0, pi / 2, 0)
		part("Traveler", wheel, 1.6, 3.2, 3.2, wine, steel, false, true).Parent = car
		part("Baggage tray", tray * F(0, -0.35, 0), 12, 0.7, 6, rust, metal).Parent = car
		for _, side in { -1, 1 } do
			local sill = tray * F(0, 0, side * 2.85)
			for _, dx in { -5.6, 5.6 } do
				cable((sill * F(dx, 0, 0)).Position, pickup, 0.28, ink).Parent = car
			end
			local rail = part("Porter rail", sill * F(0, 1, 0), 12, 2, 0.3, wine, steel)
			rail.Parent = car
			lettering(rail, if side == 1 then Enum.NormalId.Back else Enum.NormalId.Front, "PRUITT  EXPRESS", cream)
		end
		local signal = part("Dispatch lamp", tray * F(0, 9.35, 0), 1.3, 1, 1.4, pink, light)
		signal.Parent = car
		return function(stage)
			if stage == 2 then
				signal.Color = brass
			elseif stage == 3 then
				signal.Color = aqua
				for i, scale in { 0.94, 0.79 } do
					local seat = origin * tray * F(if i == 1 then -2.2 else 2.2, 0, 0)
					local case = g.put(car, "Crate", seat.X, seat.Z, 0, scale, "upright")
					case:PivotTo(seat)
				end
				-- A single departure, with no simulation loop. Keep detached
				-- district previews at the arrival position.
				local live = car:FindFirstAncestorOfClass("Workspace")
				local flight = if live
					then TweenInfo.new(12, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
					else nil
				local shift = delivery - pickup
				for _, item in car:GetDescendants() do
					if item:IsA("BasePart") then
						local arrival = item.CFrame + shift
						if flight then
							game:GetService("TweenService"):Create(item, flight, { CFrame = arrival }):Play()
						else
							item.CFrame = arrival
						end
					end
				end
			end
		end
	end
	-- Both inbound roads reach the blank sides of the key booth.
	local approachSigns = {}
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
				local dx, dz = w / 2 - 4, d / 2 - 4
				if x < 0 and s == 1 and u == 1 then
					dx -= 13
					dz -= 7
				end
				pier(x + s * dx, z + u * dz, floor + height, 2, 2)
			end
		end
		part("Toll roof", F(x, floor + height, z), w, 2, d, jade, steel, true)
		pier(x, z, floor, w * 0.35, d * 0.57)
		part("Kiosk", F(x, floor + 5, z), w * 0.35, 13, d * 0.57, wine, steel, true)
		part("Glass", F(x, floor + 11, z), w * 0.37, 5, d * 0.59, ink, steel, true)
		local sign = part("Route", F(x, floor + height - 1, z + d / 2), w, 5, 1, ink, steel, true)
		if x < 0 then
			-- Suspend the water allocation directly over the staff. The office
			-- ledger is across the shaft and cannot be read from the van.
			local rail = F(-119, floor + height - 9, 94)
			for _, dx in { -7, 7 } do
				part("Office hanger", rail * F(dx, 4.75, 0), 0.2, 6.5, 0.2, rust, metal)
			end
			local contractSign = part("Water allocation", rail, 18, 3, 0.5, ink, steel)
			waterBoard = lettering(contractSign, Enum.NormalId.Back, office.Text, cream)
			waterBoard.Parent.LightInfluence = 0
			waterBoard.Parent.MaxDistance = 95
			local lens = part("Office light", rail * F(0, -1.65, 0), 12, 0.3, 0.55, cream, light)
			local pool = Instance.new("SpotLight")
			pool.Face = Enum.NormalId.Bottom
			pool.Range, pool.Angle, pool.Brightness = 23, 112, 3.5
			pool.Color = rgb(255, 221, 176)
			pool.Parent = lens
			-- Hang the freight blade from the open end of the valet roof.
			local edge = F(x + w / 2 - 5, floor + height - 3, z + 8) * A(0, -pi / 3, 0)
			local blade = part("Freight bay", edge, 20, 4.5, 0.8, ink, metal)
			local freight = lettering(blade, Enum.NormalId.Front, "FREIGHT LOCKED", pink)
			freight.Parent.LightInfluence = 0
			local strip = part("Bay light", edge * F(0, -2.5, 0), 20, 0.5, 0.85, pink, light)
			local marquee = lettering(sign, Enum.NormalId.Back, "SYNDICATE  /  VALET", pink)
			local dispatch = baggageLine(floor + height + 1)
			-- The shuttered claim window is fitted by Valet before the job starts.
			local link
			link = club:GetAttributeChangedSignal("FieldStep"):Connect(function()
				local stage = club:GetAttribute("FieldStep")
				if stage == 2 or stage == 3 then
					for _, label in approachSigns do
						if stage == 2 then
							label.Text = if label.Parent.Face == Enum.NormalId.Back
								then "←  VAN AT VALET"
								else "VAN AT VALET  →"
						else
							label.Text = "SYNDICATE  /  VAULT 39"
						end
						label.TextColor3 = if stage == 2 then cream else aqua
					end
				end
				if stage == 2 then
					marquee.Text = "←   LAST FARE   /   CHECK THE VAN"
				elseif stage == 3 then
					link:Disconnect()
					waterRights()
					freight.Text = "FREIGHT OPEN"
					freight.TextColor3 = aqua
					strip.Color = aqua
					marquee.Text = "BAGS CHECKED IN   /   SALOON  →"
					marquee.TextColor3 = aqua
					for _, board in club:GetChildren() do
						if board.Name == "Claim board" and board.CFrame.X < site.x then
							local label = board:FindFirstChildWhichIsA("TextLabel", true)
							if label then
								label.Text = "LAST FARE   /   RECEIVED"
								board.Color = jade
							end
							break
						end
					end
				end
				dispatch(stage)
			end)
		else
			table.insert(approachSigns, lettering(sign, Enum.NormalId.Back, "SHAFT 92  /  KEYS →", pink))
			local north = part("North fares", F(x, floor + height - 1, z - d / 2), w, 5, 1, ink, steel)
			local west = part("West fares", F(x - w / 2, floor + height - 1, z), 1, 5, d - 1, ink, steel)
			for _, pair in { { north, Enum.NormalId.Front }, { west, Enum.NormalId.Left } } do
				local text = if pair[1] == north then "← KEYS  /  SYNDICATE" else "SYNDICATE  /  KEYS →"
				local label = lettering(pair[1], pair[2], text, cream)
				table.insert(approachSigns, label)
			end
		end
	end
	return club
end
