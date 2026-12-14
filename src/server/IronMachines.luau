--!strict
-- Four bespoke rigs. All dimensions and pivots share Units' local actor space.
-- Sources of design: locomotive bells, enamel baggage scales, the remains of
-- toll-gate security machines, and a railway crew that repurposes everything.
local Machine = {}
type Add = (string, BasePart, Vector3, CFrame, Color3, Enum.Material, string?, Vector3?) -> BasePart
local v, cf, hex = Vector3.new, CFrame.new, Color3.fromHex
local function r(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end
local M = Enum.Material
local steel, iron, sand, cloth, hide, stone = M.Metal, M.CorrodedMetal, M.Marble, M.Fabric, M.Leather, M.Slate
local rubber, glow, enamel, wood = M.Rubber, M.Neon, M.SmoothPlastic, M.Wood
local black, coal, tin, brass, copper = hex("171B22"), hex("36393B"), hex("839492"), hex("E4A84F"), hex("A95531")
local gold, rust, patina, snow, navy = hex("F6CD6F"), hex("AF4327"), hex("356F6C"), hex("F7DEAC"), hex("263644")
local fire, sun, ice = hex("FF5320"), hex("FFBB3D"), hex("65FFDB")
local yAxis, face = r(0, 0, 90), r(0, 90, 0)
local function bar(add: Add, parent: BasePart, a: Vector3, b: Vector3, diameter: number, color: Color3)
	local axis = CFrame.lookAt((a + b) / 2, b) * face
	add("Stay", parent, v((a - b).Magnitude, diameter, diameter), axis, color, steel, "C")
end
local function sign(panel: BasePart, text: string, color: Color3)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Stamp"
	gui.Face = Enum.NormalId.Front
	gui.CanvasSize = Vector2.new(300, 90)
	gui.LightInfluence = 0.82
	gui.MaxDistance = 75
	gui.Parent = panel
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.Font = Enum.Font.GothamBlack
	label.TextColor3 = color
	label.TextScaled = true
	label.Parent = gui
end

-- The conductor has a locomotive front, brass trolley wheels, pull cord,
-- punch claws, a real ticket in the dispensing slot, and a railway porter's cap.
local function conductor(add: Add, root: BasePart)
	local midnight = hex("19363A")
	local dead = hex("283132")
	local function lamp(parent: BasePart, size: Vector3, at: CFrame, color: Color3, shape: string?)
		local p = add("Filament", parent, size, at, dead, enamel, shape)
		p:SetAttribute("LampColor", color)
	end
	local hips = add("Hips", root, v(1.51, 0.56, 1.36), cf(0, 0.72, 0), midnight, steel, nil, v(0, 0.5, 0))
	add("Trolley rim", hips, v(1.76, 0.14, 1.51), cf(0, 1, 0), brass, steel)
	add("Collar", hips, v(0.38, 0.85, 0.85), cf(0, 1.2, 0) * yAxis, coal, steel, "C")
	for _, side in { -1, 1 } do
		local s = if side == -1 then "L" else "R"
		local x = 0.79 * side
		local wheel = add("Wheel" .. s, root, v(0.36, 1, 1), cf(x, 0.5, 0), black, rubber, "C", v(x, 0.5, 0))
		add("Rail rim", wheel, v(0.078, 0.81, 0.81), cf(side * 0.99, 0.5, 0), brass, steel, "C")
		add("Inlay", wheel, v(0.072, 0.674, 0.674), cf(side * 1.02, 0.5, 0), midnight, steel, "C")
		for i = 0, 2 do
			add("Spoke", wheel, v(0.06, 0.61, 0.068), cf(side * 1.07, 0.5, 0) * r(i * 60, 0, 0), brass, steel)
		end
		add("Cog", wheel, v(0.11, 0.245, 0.245), cf(side * 1.12, 0.5, 0), gold, steel, "C")
		add("Mudguard", hips, v(0.55, 0.14, 0.84), cf(x, 1.04, 0), midnight, steel)
		add("Bell", hips, v(0.26, 0.23, 0.23), cf(side * 0.542, 0.805, -0.69) * face, brass, steel, "C")
		lamp(hips, v(0.036, 0.177, 0.177), cf(side * 0.542, 0.805, -0.83) * face, sun, "C")
	end
	for i = -2, 2 do
		add("Cowcatcher", hips, v(0.081, 0.42, 0.14), cf(i * 0.182, 0.532, -0.72) * r(23, 0, -i * 6), brass, steel)
	end
	local chest = add("Chest", hips, v(1.19, 1.76, 1.76), cf(0, 1.915, 0) * yAxis, midnight, steel, "C", v(0, 1.32, 0))
	for _, y in { 1.37, 1.52, 2.395, 2.52 } do
		add(
			"Gilt braid",
			chest,
			v(if y == 1.52 then 0.038 else 0.096, 1.795, 1.795),
			cf(0, y, 0) * yAxis,
			brass,
			steel,
			"C"
		)
	end
	add("Fare register", chest, v(1.07, 0.69, 0.28), cf(0, 1.919, -0.806), brass, steel)
	add("Slot frame", chest, v(0.95, 0.54, 0.08), cf(0, 1.926, -0.965), navy, steel)
	local panel = add("Fare notice", chest, v(0.864, 0.203, 0.055), cf(0, 2.048, -1.01), midnight, steel)
	sign(panel, "TICKETS", gold)
	add("Slot", chest, v(0.722, 0.125, 0.13), cf(0, 1.824, -1.056), black, rubber)
	local slip = add(
		"Slip",
		chest,
		v(0.53, 0.492, 0.031),
		cf(0, 1.614, -1.159) * r(19, 0, 0),
		snow,
		cloth,
		nil,
		v(0, 1.836, -1.093)
	)
	for j = 0, 2 do
		add(
			"Printing",
			slip,
			v(if j == 0 then 0.392 else 0.28, 0.029, 0.015),
			cf(0, 1.693 - j * 0.07, -1.163 - j * 0.025) * r(19, 0, 0),
			if j == 2 then rust else black,
			cloth
		)
	end
	for i = -1, 1 do
		add("Vent", chest, v(0.519, 0.055, 0.18), cf(0, 1.92 + i * 0.16, 0.851), coal, steel)
	end
	local bellLight = Instance.new("PointLight")
	bellLight.Name = "Porter light"
	bellLight.Color = gold
	bellLight.Brightness = 0.65
	bellLight.Range = 6
	bellLight.Enabled = false
	bellLight.Parent = chest
	add("Neck", chest, v(0.53, 0.72, 0.72), cf(0, 2.687, 0) * yAxis, copper, steel, "C")
	local head = add("Head", chest, v(0.95, 1.81, 1.81), cf(0, 3.266, 0) * yAxis, brass, steel, "C", v(0, 2.79, 0))
	add("Polished edge", head, v(0.117, 1.87, 1.87), cf(0, 2.833, 0) * yAxis, gold, steel, "C")
	add("Bakélite", head, v(1.51, 0.715, 0.615), cf(0, 3.282, -0.59), navy, enamel)
	add("Whistle", head, v(0.195, 0.225, 0.225), cf(0, 3.149, -1.014) * face, gold, steel, "C")
	for _, side in { -1, 1 } do
		local s = if side == -1 then "L" else "R"
		local eye = cf(side * 0.361, 3.345, -0.96)
		add("Ocular rim", head, v(0.208, 0.553, 0.553), eye * face, copper, steel, "C")
		add("Lens", head, v(0.112, 0.44, 0.44), eye * cf(0, 0, -0.068) * face, black, enamel, "C")
		lamp(head, v(0.037, 0.302, 0.302), eye * cf(0, 0, -0.116) * face, ice, "C")
		add("Iris", head, v(0.05, 0.215, 0.097), eye * cf(0, 0, -0.131) * face, navy, enamel, "C")
		add("Brow", head, v(0.49, 0.082, 0.132), cf(side * 0.391, 3.636, -1.05) * r(0, 0, side * 7 - 9), gold, steel)
		add(
			"Mustache",
			head,
			v(0.58, 0.121, 0.133),
			cf(side * 0.273, 3.012, -0.97) * r(0, 0, -side * 13),
			copper,
			steel
		)
		add("Whisker", head, v(0.237, 0.104, 0.156), cf(side * 0.622, 2.997, -0.97) * r(0, 0, side * 38), copper, steel)
		add("Receiver", head, v(0.23, 0.541, 0.541), cf(side * 0.931, 3.294, 0), midnight, steel, "C")
		add("Receiver trim", head, v(0.08, 0.341, 0.341), cf(side * 1.063, 3.293, 0), gold, steel, "C")
		add("Bow tie", chest, v(0.401, 0.254, 0.202), cf(side * 0.196, 2.548, -0.903) * r(0, 0, side * 13), rust, cloth)
		local upper = add(
			"Arm" .. s,
			chest,
			v(0.201, 0.771, 0.201),
			cf(side * 1.067, 1.956, 0.006) * r(-5, 0, side * 20) * yAxis,
			copper,
			steel,
			"C",
			v(side * 0.901, 2.3, 0)
		)
		add("Arm socket", upper, v(0.512, 0.478, 0.478), cf(side * 0.935, 2.265, 0.012), brass, steel, "B")
		add("Pin", upper, v(0.372, 0.37, 0.37), cf(side * 1.175, 1.61, 0.028), coal, steel, "B")
		local fore = add(
			"Elbow" .. s,
			upper,
			v(0.616, 0.354, 0.354),
			cf(side * 1.204, 1.493, -0.274) * r(-20, 0, 0) * face,
			midnight,
			steel,
			"C",
			v(side * 1.175, 1.61, 0.028)
		)
		add(
			"Cuff",
			fore,
			v(0.13, 0.439, 0.439),
			cf(side * 1.205, 1.413, -0.488) * r(-20, 0, 0) * face,
			brass,
			steel,
			"C"
		)
		for _, finger in { -1, 1 } do
			add(
				"Pincer",
				fore,
				v(0.14, 0.2, 0.369),
				cf(side * 1.197 + finger * 0.113, 1.323, -0.707) * r(-20, -finger * 18, 0),
				brass,
				steel
			)
		end
	end
	add("Tie stud", chest, v(0.156, 0.156, 0.156), cf(0, 2.556, -1.025) * r(0, 0, 45), gold, steel)
	local hat = add(
		"Hat",
		head,
		v(0.146, 2.033, 2.033),
		cf(0, 3.794, -0.091) * r(7, 0, 87),
		midnight,
		steel,
		"C",
		v(0, 3.76, 0)
	)
	add("Peak", hat, v(1.51, 0.076, 0.712), cf(0, 3.804, -0.898) * r(6, 0, -3), black, hide)
	add("Gold lip", hat, v(1.529, 0.045, 0.051), cf(0, 3.802, -1.24) * r(6, 0, -3), brass, steel)
	add("Cap", hat, v(0.55, 1.739, 1.739), cf(0.013, 4.062, -0.03) * r(4, 0, 87), navy, cloth, "C")
	add("Cap band", hat, v(0.149, 1.762, 1.762), cf(0, 3.956, -0.058) * r(4, 0, 87), brass, steel, "C")
	for j = 0, 2 do
		add("Wings", hat, v(1.01 - j * 0.19, 0.056, 0.071), cf(0, 4.173 - j * 0.083, -0.912) * r(0, 0, -3), gold, steel)
	end
	add("Badge", hat, v(0.299, 0.299, 0.11), cf(0, 4.107, -0.999) * r(0, 0, 42), copper, steel)
	lamp(hat, v(0.161, 0.161, 0.053), cf(0, 4.106, -1.06) * r(0, 0, 42), sun, nil)
end

function Machine.bindConductor(unit: Model)
	unit.Name = "Ticket"
	unit:SetAttribute("Awake", false)
	local lamps: { [BasePart]: Color3 } = {}
	for _, piece in unit:GetChildren() do
		if piece:IsA("BasePart") then
			local paint = piece:GetAttribute("LampColor")
			if typeof(paint) == "Color3" then
				lamps[piece] = paint
			end
		end
	end
	local bulb = unit:FindFirstChild("Porter light", true)
	unit:GetAttributeChangedSignal("Awake"):Connect(function()
		local on = unit:GetAttribute("Awake") == true
		for part, color in lamps do
			part.Color = if on then color else hex("283132")
			part.Material = if on then glow else enamel
		end
		if bulb and bulb:IsA("PointLight") then
			bulb.Enabled = on
		end
	end)
end

-- The hauler is a surviving county tow truck. The raiders replaced its cab
-- with a cage, patio roofing, and bed panels from three other vehicles.
local function hauler(add: Add, root: BasePart)
	local paint = hex("CB542A")
	local faded = hex("AE7237")
	local edge = hex("E5A340")
	local body = add("Hips", root, v(5.46, 0.65, 10.46), cf(0, 1.82, 0.25), coal, iron, nil, v(0, 1.3, 0))
	add("Bed", body, v(5.85, 0.36, 6.02), cf(0, 2.31, 2.79), patina, iron)
	add("Tailgate", body, v(5.93, 1.78, 0.25), cf(0, 3.18, 5.71), paint, iron)
	add("Rear bumper", body, v(6.11, 0.36, 0.48), cf(0.04, 1.52, 5.57), tin, steel)
	add("Patch", body, v(3.1, 0.99, 0.09), cf(0.11, 3.27, 5.882) * r(0, 0, 6), faded, iron)
	add("Engine", body, v(4.33, 1.72, 3.41), cf(0, 2.96, -3.46), paint, iron)
	add("Cowl", body, v(4.41, 0.285, 3.38), cf(0, 3.84, -3.501) * r(-3, 0, 0), rust, iron)
	add("Radiator", body, v(3.52, 1.542, 0.24), cf(0, 2.921, -5.191), black, steel)
	for i = -4, 4 do
		add(
			"Louvre",
			body,
			v(0.139, 1.228, 0.153),
			cf(i * 0.347, 2.927, -5.377) * r(0, 0, if i == 2 then -13 else 2),
			if i % 3 == 0 then copper else tin,
			steel
		)
	end
	add("Towing rail", body, v(6.45, 0.56, 0.55), cf(0, 1.63, -5.319) * r(0, 0, -2), coal, iron)
	for _, s in { -1, 1 } do
		local suffix = if s == -1 then "L" else "R"
		local shade = if s == -1 then patina else faded
		add("Mud wing", body, v(1.39, 0.28, 3.93), cf(s * 2.735, 3.15, -3.32), shade, iron)
		add("Headlamp", body, v(0.521, 0.911, 0.911), cf(s * 2.57, 2.59, -5.009) * face, coal, steel, "C")
		add(
			"Lens",
			body,
			v(0.082, 0.738, 0.738),
			cf(s * 2.57, 2.59, -5.288) * face,
			if s == 1 then sun else snow,
			glow,
			"C"
		)
		add("Tie", body, v(0.23, 0.96, 0.675), cf(s * 2.083, 1.727, -5.408) * r(-4, 0, -11 * s), faded, iron)
		add("Grille hoop", body, v(0.193, 1.645, 0.303), cf(s * 1.978, 2.93, -5.504) * r(9, 0, 0), tin, iron)
		add("Bed wall", body, v(0.226, 1.633, 5.17), cf(s * 2.893, 3.33, 3.083), shade, iron)
		add("Siderail", body, v(0.28, 0.18, 5.33), cf(s * 2.903, 4.157, 3.081), copper, steel)
		add("Bed plate", body, v(0.13, 0.773, 2.356), cf(s * 3.037, 3.516, 1.877) * r(-8, 0, 0), paint, iron)
		add("Rear lamp", body, v(0.806, 0.341, 0.141), cf(s * 2.19, 2.683, 5.88), fire, glow)
		for i = 1, 3 do
			local z = if i == 1 then -3.26 elseif i == 2 then 1.48 else 4.06
			local radius = if i == 1 then 1.373 else 1.208
			local axle = cf(s * 2.867, radius, z)
			local wheel = add(
				"Wheel" .. suffix .. i,
				root,
				v(1.322, radius * 2, radius * 2),
				axle,
				black,
				rubber,
				"C",
				axle.Position
			)
			-- Six twin diagonal lugs catch the light as each hub turns.
			for k = 1, 6 do
				add(
					"Tread",
					wheel,
					v(1.369, 0.236, 0.397),
					axle * r(k * 60, 0, 0) * cf(0, radius - 0.13, 0) * r(0, s * 6, 0),
					coal,
					rubber
				)
			end
			add(
				"Rim",
				wheel,
				v(0.16, 1.684, 1.684),
				axle * cf(s * 0.69, 0, 0),
				if i == 2 then shade else tin,
				iron,
				"C"
			)
			add("Well", wheel, v(0.139, 1.361, 1.361), axle * cf(s * 0.726, 0, 0), coal, steel, "C")
			add("Hub", wheel, v(0.453, 0.824, 0.824), axle * cf(s * 0.841, 0, 0), copper, iron, "C")
			add("Bolt", wheel, v(0.108, 0.411, 0.411), axle * cf(s * 1.101, 0, 0), tin, steel, "C")
			if i > 1 then
				add("Tail hinge", body, v(0.171, 1.649, 0.253), cf(s * 3.13, 3.292, z + 0.526), coal, steel)
			end
		end
		add("Cab panel", body, v(0.29, 1.753, 2.926), cf(s * 2.534, 3.022, -0.66), paint, iron)
		add("Cab side", body, v(0.13, 0.836, 2.336), cf(s * 2.763, 3.23, -0.706) * r(6 * s, 0, 0), shade, iron)
		bar(add, body, v(s * 2.35, 3.58, -2.11), v(s * 2.33, 6.33, -1.596), 0.182, coal)
		bar(add, body, v(s * 2.35, 3.21, 0.59), v(s * 2.31, 6.334, 0.418), 0.24, tin)
		bar(add, body, v(s * 2.41, 3.83, 0.317), v(s * 2.41, 4.62, -2.05), 0.14, tin)
		local height = if s == 1 then 3.797 else 2.944
		local stack = cf(s * 2.449, 3.337 + height * 0.5, 0.842) * r(3, 0, 90)
		add("Stack", body, v(height, 0.495, 0.495), stack, tin, iron, "C")
		add("Sleeve", body, v(0.637, 0.552, 0.552), stack * cf(0.32 * height, 0, 0), copper, iron, "C")
		add("Lip", body, v(0.052, 0.393, 0.393), stack * cf(0.5 * height, 0, 0), black, steel, "C")
	end
	add("Guard", body, v(4.124, 0.247, 0.283), cf(0, 3.777, -5.385), tin, steel)
	local badge = add("County serial", body, v(1.383, 0.527, 0.132), cf(-0.392, 1.692, -5.677) * r(0, 0, 9), snow, iron)
	sign(badge, "S-42", black)
	add("Roof", body, v(5.392, 0.213, 3.045), cf(-0.088, 6.376, -0.683) * r(3, 0, 2), patina, iron)
	for i = -2, 2 do
		add("Roof seam", body, v(0.129, 0.139, 2.978), cf(i, 6.491 + i * 0.035, -0.689) * r(3, 0, 2), tin, iron)
		add("Running light", body, v(0.294, 0.117, 0.139), cf(i, 6.471 + i * 0.035, -2.195), sun, glow)
	end
	add("Bench", body, v(4.296, 0.659, 1.262), cf(0, 2.572, -0.58), coal, hide)
	add("Dash", body, v(4.981, 0.64, 0.496), cf(0, 3.856, -2.003), coal, iron)
	add("Corner patch", body, v(1.163, 0.081, 1.973), cf(1.321, 3.963, -3.44) * r(-3, 7, 0), patina, iron)
	for n = 1, 4 do
		add("Hood slot", body, v(1.13, 0.141, 0.22), cf(-0.716, 3.963, -2.742 - 0.351 * n) * r(7, 0, 0), black, steel)
	end
	local function raider(tag: string, x: number, y: number, z: number, angle: number, pelt: Color3)
		local driver = tag == "Driver"
		local skin = if driver then hex("784D3B") elseif x < 0 then hex("805C6D") else hex("8C6550")
		local pos = cf(x, y, z) * r(0, angle, 0)
		local rider = add(tag, body, v(2.073, 1.983, 1.66), pos, skin, stone, "B", (pos * cf(0, -1, 0)).Position)
		add("Leathers", rider, v(1.776, 0.75, 1.321), pos * cf(0, -0.395, 0.024), hex("693A2A"), hide)
		add("Fascia", rider, v(0.27, 1.38, 0.314), pos * cf(0.178, -0.113, -0.754) * r(0, 0, 37), copper, hide)
		local skull = add(
			if driver then "Head" else "Rider head",
			rider,
			v(1.196, 1.203, 1.189),
			pos * cf(0, 1.041, -0.264),
			skin,
			stone,
			"B"
		)
		add("Coal lens", skull, v(1.089, 0.35, 0.317), pos * cf(0, 1.01, -0.748), black, steel)
		add("Rivet jaw", skull, v(0.909, 0.317, 0.693), pos * cf(0, 0.685, -0.633), tin, iron)
		add("Hardcap", skull, v(1.358, 0.441, 1.118), pos * cf(0, 1.436, -0.336) * r(0, 0, 6), pelt, iron)
		for _, side in { -1, 1 } do
			add(
				"Blinker",
				skull,
				v(0.293, 0.12, 0.095),
				pos * cf(side * 0.256, 1.035, -0.913) * r(0, 0, side * 14),
				fire,
				glow
			)
			add("Deltoid", rider, v(0.838, 0.854, 0.991), pos * cf(side * 0.927, 0.29, -0.03), pelt, iron, "B")
			add("Arm", rider, v(0.563, 0.72, 1.339), pos * cf(side * 1.029, 0.013, -0.466) * r(-19, 0, 0), skin, stone)
			add("Hand", rider, v(0.529, 0.517, 0.616), pos * cf(side * 0.977, -0.138, -1.174), coal, hide)
		end
		if not driver then
			add("Boots", rider, v(1.195, 1.954, 0.886), pos * cf(0, -1.468, 0.149), coal, cloth)
			add("Crest", skull, v(0.383, 0.947, 0.818), pos * cf(0, 1.937, -0.143) * r(24, 0, 0), snow, sand, "W")
		end
	end
	raider("Driver", -0.301, 4.183, -0.722, 0, paint)
	raider("RiderL", -1.337, 4.894, 2.151, 17, patina)
	raider("RiderR", 1.127, 5.111, 3.975, -25, edge)
	add("Canister", body, v(1.403, 1.245, 1.245), cf(-1.641, 3.166, 4.394) * yAxis, paint, iron, "C")
	add("Box", body, v(1.263, 1.027, 1.43), cf(1.25, 2.988, 1.657), faded, wood)
	local whip = add(
		"Flag",
		body,
		v(0.105, 4.009, 0.105),
		cf(-2.799, 5.705, 5.304) * r(0, 0, 5),
		tin,
		steel,
		nil,
		v(-2.652, 3.718, 5.304)
	)
	for i = 1, 2 do
		add(
			"Streamer",
			whip,
			v(0.092, 0.437, 1.738),
			cf(-2.952, 7.598 - i * 0.478, 6.079) * r(6 * i, 0, 0),
			if i == 1 then edge else rust,
			cloth
		)
	end
end

-- A walker made from a retired depot sentinel, one painted loading claw,
-- and an oversized compacting press. Only one half has the factory finish.
local function patchwork(add: Add, root: BasePart)
	local faded, rail = hex("DD9E2A"), hex("5F827D")
	local hips = add("Hips", root, v(3.14, 1.02, 1.694), cf(0, 4.004, 0.23), coal, iron, nil, v(0, 0, 0))
	add("Belly", hips, v(1.27, 2.042, 2.042), cf(0, 4.811, 0.126) * yAxis, tin, steel, "C")
	for i = 1, 3 do
		add("Coupling", hips, v(0.176, 2.263, 2.263), cf(0, 4.339 + i * 0.303, 0.126) * yAxis, black, rubber, "C")
	end
	local chest =
		add("Chest", hips, v(4.041, 2.663, 2.712), cf(0, 6.595, -0.085) * r(-7, 0, 0), rail, iron, nil, v(0, 5.152, 0))
	add("Bonnet", chest, v(3.63, 0.372, 2.923), cf(0, 7.926, -0.246) * r(-7, 0, 0), coal, steel)
	add("Stripe", chest, v(3.598, 0.163, 2.961), cf(0, 7.788, -0.227) * r(-7, 0, 0), snow, steel)
	add("Battery", chest, v(2.914, 2.188, 0.837), cf(0, 6.653, 1.44) * r(-7, 0, 0), tin, iron)
	for i = 1, 4 do
		add(
			"Cooler",
			chest,
			v(2.091, 0.185, 0.217),
			cf(0, 5.598 + i * 0.409, 2.102 - 0.053 * i) * r(-7, 0, 0),
			coal,
			steel
		)
	end
	add("Red plate", chest, v(1.683, 2.493, 0.259), cf(0.866, 6.527, -1.448) * r(-7, 0, 6), rust, iron)
	add("Mailer", chest, v(1.331, 1.781, 0.315), cf(-0.959, 6.136, -1.49) * r(-7, 0, 0), navy, steel)
	for i = 1, 4 do
		add(
			"Louver",
			chest,
			v(0.967, 0.125, 0.131),
			cf(-0.948, 5.462 + i * 0.297, -1.566 - 0.039 * i) * r(-7, 0, 0),
			tin,
			steel
		)
	end
	local number = add("Inventory", chest, v(1.353, 0.497, 0.112), cf(-0.921, 7.305, -1.663) * r(-7, 0, 0), snow, iron)
	sign(number, "MK I", black)
	add("Core ring", chest, v(0.252, 1.061, 1.061), cf(0.897, 6.903, -1.701) * face, brass, steel, "C")
	add("Scorch", chest, v(0.078, 0.873, 0.873), cf(0.897, 6.903, -1.848) * face, black, iron, "C")
	add("Core", chest, v(0.084, 0.641, 0.641), cf(0.897, 6.903, -1.907) * face, fire, glow, "C")
	add("Neck", chest, v(0.67, 1.358, 1.358), cf(0.203, 8.152, -0.683) * yAxis, copper, steel, "C")
	local head =
		add("Head", chest, v(2.365, 1.529, 1.629), cf(0.191, 8.923, -0.984), rail, iron, nil, v(0.191, 8.144, -0.686))
	add("Surveillance mask", head, v(2.111, 1.255, 0.296), cf(0.187, 8.93, -1.843), black, enamel)
	add("Rain hood", head, v(2.609, 0.196, 2.068), cf(0.164, 9.683, -1.059) * r(-4, 0, -2), faded, iron)
	add("Camera ring", head, v(0.414, 1.049, 1.049), cf(-0.164, 8.91, -2.056) * face, tin, steel, "C")
	add("Aperture", head, v(0.115, 0.874, 0.874), cf(-0.164, 8.91, -2.308) * face, coal, rubber, "C")
	add("Objective", head, v(0.115, 0.686, 0.686), cf(-0.164, 8.91, -2.391) * face, sun, glow, "C")
	add("Fovea", head, v(0.117, 0.381, 0.381), cf(-0.164, 8.91, -2.457) * face, rust, enamel, "C")
	add("Reflection", head, v(0.059, 0.148, 0.148), cf(-0.316, 9.092, -2.524) * face, snow, glow, "C")
	for j = 1, 3 do
		add(
			"Key",
			head,
			v(0.33, 0.172, 0.118),
			cf(0.776, 9.452 - j * 0.251, -2.054),
			if j == 1 then fire else copper,
			if j == 1 then glow else steel
		)
	end
	bar(add, head, v(1.237, 9.526, -0.697), v(1.414, 10.559, -0.614), 0.077, tin)
	add("Beacon", head, v(0.237, 0.264, 0.237), cf(1.414, 10.559, -0.614), fire, glow, "B")
	for _, side in { -1, 1 } do
		local s = if side == -1 then "L" else "R"
		local old = side == -1
		local accent = if old then faded else rust
		local x = side * 1.175
		local thigh = add(
			"Thigh" .. s,
			hips,
			v(1.103, 1.794, 1.069),
			cf(x, 3.129, -0.101) * r(22, 0, side * 5),
			coal,
			iron,
			nil,
			v(x, 3.971, 0.243)
		)
		add("Femur", thigh, v(0.489, 1.645, 1.071), cf(x * 1.36, 3.086, -0.146) * r(22, 0, side * 5), accent, iron)
		bar(add, thigh, v(x * 0.741, 3.676, 0.398), v(x * 0.83, 2.157, 0.043), 0.251, tin)
		local yoke = cf(x * 1.099, 2.257, -0.406)
		local shin = add("Shin" .. s, thigh, v(1.636, 1.101, 1.101), yoke, tin, steel, "C", yoke.Position)
		add("Knee pivot", shin, v(0.218, 0.751, 0.751), yoke * cf(side * 0.821, 0, 0), coal, steel, "C")
		add("Knee pin", shin, v(0.061, 0.369, 0.369), yoke * cf(side * 0.952, 0, 0), brass, steel, "C")
		add("Ram", shin, v(1.971, 0.855, 0.855), cf(x * 1.11, 1.542, 0.048) * r(-29, 0, 90), tin, steel, "C")
		add("Sheath", shin, v(1.167, 1.201, 1.201), cf(x * 1.11, 1.148, 0.207) * r(-29, 0, 90), rail, iron, "C")
		add(
			"Apron",
			shin,
			v(1.683, 1.08, 0.336),
			cf(x * 1.11, 1.421, -0.589) * r(-29, 0, 0),
			if old then rail else faded,
			iron
		)
		add("Heel", shin, v(1.915, 0.551, 2.453), cf(x * 1.11, 0.335, -0.068), coal, steel)
		add("Sole", shin, v(1.989, 0.155, 2.571), cf(x * 1.11, 0.0775, -0.072), black, rubber)
		for i = -1, 1 do
			add("Toes", shin, v(0.49, 0.355, 0.831), cf(x * 1.11 + i * 0.541, 0.248, -1.266), tin, iron, "W")
		end
		local ax = side * 2.906
		local arm = add(
			"Arm" .. s,
			chest,
			v(2.477, 1.826, 1.826),
			cf(ax, 7.082, 0.009),
			if old then faded else rail,
			iron,
			"C",
			v(side * 2.13, 7.116, 0)
		)
		add("Arm clip", arm, v(1.838, 0.858, 1.931), cf(ax, 7.609, 0.06) * r(0, 0, -side * 11), accent, iron)
		add("Bearing", arm, v(0.251, 1.344, 1.344), cf(ax * 1.44, 7.083, 0), coal, steel, "C")
		add("Rotator", arm, v(0.171, 0.805, 0.805), cf(ax * 1.5, 7.083, 0), tin, steel, "C")
		add("Beacon", arm, v(1.001, 0.124, 0.282), cf(ax, 7.093, -0.846), fire, glow)
		add("Strut", arm, v(2.551, 0.816, 0.816), cf(ax, 5.931, 0.254) * r(-14, 0, 90), black, steel, "C")
		bar(add, arm, v(ax + 0.45 * side, 6.764, -0.182), v(ax + 0.46 * side, 4.966, 0.216), 0.276, tin)
		add("Clamp", arm, v(0.752, 1.234, 1.234), cf(ax, 5.83, 0.292) * r(-14, 0, 90), rail, iron, "C")
		local elbow =
			add("Elbow" .. s, arm, v(1.784, 1.117, 1.117), cf(ax, 4.959, 0.498), coal, steel, "C", v(ax, 4.959, 0.498))
		add("Link", elbow, v(0.306, 0.717, 0.717), cf(ax * 1.295, 4.959, 0.498), tin, steel, "C")
		local wrist = cf(ax, 4, -0.238) * r(37, 0, 0)
		add("Socket", elbow, v(2.237, 1.63, 1.63), wrist * yAxis, accent, iron, "C")
		add("Gasket", elbow, v(0.263, 1.781, 1.781), wrist * cf(0, -0.86, 0) * yAxis, black, rubber, "C")
		if old then
			local palm = wrist * cf(0, -1.123, 0)
			for i = 1, 3 do
				local frame = palm * r(0, i * 120, 0)
				add("Claw", elbow, v(0.432, 1.249, 0.32), frame * cf(0, -0.489, 0.684) * r(-17, 0, 0), faded, iron)
				add("Tip", elbow, v(0.369, 0.871, 0.419), frame * cf(0, -1.298, 0.544) * r(45, 0, 0), tin, steel, "W")
			end
		else
			add("Press", elbow, v(1.192, 2.425, 2.425), wrist * cf(0, -1.593, 0) * yAxis, coal, steel, "C")
			add("Press rim", elbow, v(0.174, 2.481, 2.481), wrist * cf(0, -2.1, 0) * yAxis, faded, iron, "C")
			for j = 1, 4 do
				add(
					"Number",
					elbow,
					v(0.209, 0.697, 0.093),
					wrist * cf((j - 2.5) * 0.261, -1.542, -1.208) * r(0, 0, -17),
					faded,
					steel
				)
			end
		end
	end
end

-- Three stolen air horns, each with scraps of the old truck's paint on its
-- valve collar. The short stepped flares are open, with a dark throat and a
-- fresh bright cut at the outer lip. The bundle moves with the upper back.
local function trophies(add: Add, chest: BasePart)
	local base = cf(2.097, 5.412, 0.18) * r(0, 0, -6)
	add("Horn rack", chest, v(1.446, 0.194, 0.952), base, coal, iron)
	add("Rack rail", chest, v(1.401, 0.184, 0.151), base * cf(0, 0.077, 0.394), tin, steel)
	bar(add, chest, v(0.813, 4.58, 0.93), v(2.489, 5.469, 0.637), 0.197, coal)
	for _, sign in { -1, 1 } do
		add(
			"Harness",
			chest,
			v(0.197, 0.734, 1.57),
			base * cf(sign * 0.467, -0.336, 0.037) * r(0, 0, sign * 7),
			hex("492A21"),
			hide
		)
		add("Iron clasp", chest, v(0.235, 0.224, 0.194), base * cf(sign * 0.467, -0.25, -0.681), brass, iron)
	end
	local oldGold = hex("A56521")
	local function horn(name: string, start: CFrame, crew: Color3, length: number)
		local axis = start * face
		local function ring(
			label: string,
			distance: number,
			depth: number,
			width: number,
			c: Color3,
			material: Enum.Material
		)
			add(label, chest, v(depth, width, width), axis * cf(distance, 0, 0), c, material, "C")
		end
		ring(name, 0.257 * length, 0.514 * length, 0.219, oldGold, iron)
		ring("Ferrule", 0.074, 0.147, 0.377, copper, iron)
		ring("Flaked paint", 0.214, 0.183, 0.369, crew, steel)
		ring("Neck", 0.427 * length, 0.169, 0.307, gold, iron)
		ring("Bell foot", 0.574 * length, 0.187, 0.397, oldGold, steel)
		ring("Flare", 0.698 * length, 0.157, 0.511, brass, iron)
		ring("Bell", 0.819 * length, 0.16, 0.643, oldGold, iron)
		ring("Cut lip", 0.917 * length, 0.087, 0.728, gold, steel)
		ring("Bell shadow", 0.948 * length, 0.057, 0.613, hex("79391B"), iron)
		ring("Dark throat", 0.979 * length, 0.04, 0.465, black, enamel)
	end
	horn("Truck horn A", cf(1.698, 5.722, 0.253) * r(12, 2, 0), patina, 0.956)
	horn("Truck horn B", cf(2.151, 6.146, 0.25) * r(29, -11, 0), rust, 1.014)
	horn("Truck horn C", cf(2.509, 5.607, 0.253) * r(8, -16, 0), snow, 0.889)
	add("Binding", chest, v(0.143, 1.067, 0.154), cf(1.694, 5.966, 0.301) * r(0, 0, -33), coal, hide)
	add("Binding", chest, v(0.143, 1.073, 0.154), cf(2.451, 5.905, 0.319) * r(0, 0, 26), coal, hide)
end

-- The Warboss wears a salvaged fan wheel as a broken sun behind his head.
local function warboss(add: Add, root: BasePart)
	local flesh, shadow, sash, salt = hex("94A557"), hex("5B6E38"), hex("963123"), hex("F0CE9E")
	local hips = add("Hips", root, v(2.36, 1.20, 1.62), cf(0, 2.44, 0.163), coal, hide, "B", v(0, 0, 0))
	add("Band", hips, v(2.442, 0.331, 1.658), cf(0, 2.68, 0.121) * r(0, 0, -4), sash, cloth)
	add("Clock", hips, v(0.23, 0.704, 0.704), cf(0.187, 2.698, -0.759) * face, brass, steel, "C")
	add("Clock face", hips, v(0.107, 0.554, 0.554), cf(0.187, 2.698, -0.858) * face, patina, enamel, "C")
	add("Needle", hips, v(0.06, 0.434, 0.06), cf(0.187, 2.698, -0.926) * r(0, 0, 32), gold, steel)
	local banner = add(
		"Banner",
		hips,
		v(0.707, 1.132, 0.187),
		cf(-0.651, 2.118, -0.841) * r(17, 0, -9),
		sash,
		cloth,
		nil,
		v(-0.632, 2.561, -0.709)
	)
	for i = -1, 1 do
		add(
			"Rag",
			banner,
			v(0.218, 0.71 - 0.17 * i, 0.122),
			cf(-0.716 + i * 0.228, 1.459 + i * 0.1, -1.002) * r(13, 0, -7),
			if i == 0 then copper else sash,
			cloth,
			"W"
		)
	end
	for _, side in { -1, 1 } do
		local s = if side == -1 then "L" else "R"
		local x = side * 0.715
		local thigh = add(
			"Thigh" .. s,
			hips,
			v(1.196, 1.68, 1.286),
			cf(x, 1.837, 0.061) * r(13, 0, side * 11),
			shadow,
			stone,
			"B",
			v(side * 0.64, 2.331, 0.153)
		)
		add("Skirt", thigh, v(0.362, 0.91, 1.177), cf(1.568 * x, 1.921, 0.052) * r(13, 0, side * 11), patina, iron, "B")
		local shin = add(
			"Shin" .. s,
			thigh,
			v(1.175, 1.37, 1.245),
			cf(x * 1.167, 0.819, 0.059) * r(-10, 0, 0),
			coal,
			hide,
			"B",
			v(x * 1.146, 1.298, -0.094)
		)
		add("Greave", shin, v(1.151, 0.579, 0.261), cf(x * 1.167, 0.789, -0.535) * r(-9, 0, 0), copper, iron, "B")
		add("Knee", shin, v(0.439, 0.984, 0.984), cf(x * 1.167, 1.269, -0.663) * face, patina, iron, "C")
		add("Stud", shin, v(0.184, 0.433, 0.433), cf(x * 1.167, 1.269, -0.911) * face, brass, steel, "C")
		add("Boot", shin, v(1.38, 0.644, 1.855), cf(x * 1.167, 0.247, -0.172) * r(0, -7 * side, 0), black, hide, "B")
		add("Toe", shin, v(1.27, 0.48, 0.86), cf(x * 1.167, 0.249, -0.872) * r(0, -7 * side, 0), tin, iron, "B")
	end
	local chest = add(
		"Chest",
		hips,
		v(3.861, 2.346, 2.359),
		cf(0, 4.246, -0.101) * r(-17, 0, 0),
		flesh,
		stone,
		"B",
		v(0, 2.817, 0.16)
	)
	trophies(add, chest)
	add("Belly", chest, v(2.31, 1.92, 1.88), cf(0, 3.426, 0.032), flesh, stone, "B")
	add("Mantle", chest, v(3.529, 1.463, 2.155), cf(0, 4.911, 0.124) * r(-12, 0, 0), sash, cloth, "B")
	add("Shield", chest, v(2.192, 1.21, 0.33), cf(0.01, 4.102, -1.077) * r(-18, 0, -7), patina, iron)
	add("Back", chest, v(2.4, 1.786, 0.412), cf(0, 4.396, 1.113) * r(-18, 0, 0), coal, steel)
	add("Shoulder sash", chest, v(0.576, 2.748, 0.217), cf(-0.761, 4.068, -1.049) * r(-21, -17, 36), sash, cloth)
	for i = -3, 3 do
		local t = math.abs(i)
		local token = cf(i * 0.284, 3.567 + t * t * 0.077, -1.15 - t * 0.063) * r(-18, 0, i * 13)
		add("Fare", chest, v(0.099, 0.314, 0.314), token * face, if i % 2 == 0 then gold else tin, steel, "C")
		add("Punch hole", chest, v(0.026, 0.082, 0.082), token * cf(0, 0.032, -0.05) * face, black, iron, "C")
	end
	local head = add(
		"Head",
		chest,
		v(1.884, 1.762, 1.512),
		cf(0, 5.281, -1.026) * r(-6, 0, 0),
		flesh,
		stone,
		"B",
		v(0, 5.163, -0.527)
	)
	-- A forward jaw, asymmetrical chipped teeth, wrinkled brow and a torn ear
	-- keep the face distinct from the mechanical units, even in silhouette.
	local gum, scar, ivory = hex("38201B"), hex("AE725B"), hex("E0C28D")
	add("Forehead", head, v(1.46, 0.72, 1.13), cf(0, 5.818, -1.246) * r(-28, 0, 0), flesh, stone, "B")
	add("Mandible", head, v(1.694, 0.964, 1.27), cf(0, 4.935, -1.55) * r(8, 0, 0), flesh, stone, "B")
	add("Jaw", head, v(1.39, 0.654, 0.79), cf(0, 4.812, -1.87) * r(6, 0, 3), flesh, stone, "B")
	add("Grin", head, v(1.42, 0.41, 0.28), cf(0, 5.033, -2.136) * r(2, 0, 4), gum, stone, "B")
	add("Lower lip", head, v(1.38, 0.193, 0.288), cf(-0.02, 4.845, -2.178) * r(9, 0, 4), shadow, stone, "B")
	for i = -3, 3 do
		local h = if i == -2 then 0.081 else 0.143 + math.abs(i) * 0.016
		add(
			"Tooth",
			head,
			v(0.134, h, 0.109),
			cf(i * 0.15, 5.119 + i * 0.011, -2.244 + 0.003 * i * i) * r(-4, 0, i * 3),
			if i == 2 then gold else ivory,
			sand
		)
	end
	add("Nose", head, v(0.469, 0.225, 0.441), cf(0, 5.366, -1.965) * r(10, 0, 0), flesh, stone, "B")
	add("Bridge", head, v(0.248, 0.38, 0.445), cf(0, 5.556, -1.792) * r(23, 0, 0), flesh, stone)
	for j = 0, 1 do
		add(
			"Crease",
			head,
			v(0.73 - 0.12 * j, 0.042, 0.14),
			cf(0, 5.932 + 0.086 * j, -1.668 + 0.054 * j) * r(0, 0, 1),
			shadow,
			stone
		)
	end
	add("Cut", head, v(0.077, 0.274, 0.069), cf(-0.491, 5.773, -1.983) * r(-12, 0, -22), scar, hide)
	for _, side in { -1, 1 } do
		local x = side * 0.381
		add("Nostril", head, v(0.109, 0.075, 0.09), cf(side * 0.124, 5.33, -2.17) * r(10, 0, side * 12), shadow, stone, "B")
		add(
			"Ear",
			head,
			v(0.4, 0.592, 0.267),
			cf(side * 0.899, 5.512, -1.06) * r(-9, side * 17, -side * 56),
			flesh,
			stone,
			"W"
		)
		add(
			"Lobe",
			head,
			v(0.172, 0.27, 0.146),
			cf(side * 0.864, 5.305, -1.248),
			if side == 1 then gold else shadow,
			stone, "B"
		)
		add(
			"Cheek",
			head,
			v(0.658, 0.399, 0.61),
			cf(side * 0.507, 5.306, -1.564) * r(8, side * -17, side * 17),
			flesh,
			stone, "B"
		)
		add("Socket", head, v(0.683, 0.384, 0.403), cf(x, 5.579, -1.682) * r(0, 0, side * 11), hex("332B19"), stone, "B")
		add("Eye", head, v(0.346, 0.105, 0.101), cf(x, 5.554, -1.863) * r(-6, 0, side * 16), fire, glow, "B")
		add("Heavy brow", head, v(0.954, 0.305, 0.571), cf(x, 5.755, -1.73) * r(-14, 0, side * 21), flesh, stone, "B")
		add(
			"Tusk",
			head,
			v(0.217, if side == -1 then 0.49 else 0.73, 0.305),
			cf(side * 0.617, 5.156, -2.19) * r(11, 0, -side * 14),
			ivory,
			sand,
			"W"
		)
		add("Ring", head, v(0.258, 0.078, 0.319), cf(side * 0.585, 5.016, -2.208) * r(11, 0, -side * 14), brass, steel)
		add("Bicep", chest, v(1.27, 1.27, 1.27), cf(side * 1.939, 4.217, -0.184), flesh, stone, "B")
		local s = if side == -1 then "L" else "R"
		local arm = add(
			"Arm" .. s,
			chest,
			v(1.437, 1.911, 1.341),
			cf(side * 1.994, 3.989, 0.067) * r(-12, 0, side * 17),
			flesh,
			stone,
			"B",
			v(side * 1.49, 4.753, -0.03)
		)
		local elbow = add(
			"Elbow" .. s,
			arm,
			v(1.108, 1.676, 1.172),
			cf(side * 2.179, 2.848, -0.197) * r(29, 0, -side * 11),
			flesh,
			stone,
			"B",
			v(side * 2.166, 3.498, 0.253)
		)
		add("Band", arm, v(1.361, 0.251, 1.414), cf(side * 2.128, 3.763, 0.137) * r(-12, 0, side * 17), sash, cloth)
		add(
			"Fist",
			elbow,
			v(1.174, 1.181, 1.243),
			cf(side * 1.985, 1.852, -0.757) * r(21, 0, side * 7),
			shadow,
			stone,
			"B"
		)
		for i = -1, 1 do
			add(
				"Grasp",
				elbow,
				v(0.333, 0.553, 0.501),
				cf(side * 1.985 + i * 0.34, 1.913, -1.147) * r(22, 0, side * 3),
				salt,
				sand, "B"
			)
		end
		if side == -1 then
			add("Catch", arm, v(1.976, 1.705, 1.951), cf(-1.98, 4.796, 0), patina, iron, "B")
			add("Old railcap", arm, v(1.743, 0.535, 1.967), cf(-1.996, 5.089, 0) * r(6, 0, 18), copper, iron, "B")
			for i = 1, 3 do
				add(
					"Plume",
					arm,
					v(0.43, 1.531 - i * 0.126, 0.493),
					cf(-1.59 - i * 0.342, 5.644 - i * 0.19, 0.053) * r(12, 0, 11 + i * 13),
					salt,
					sand,
					"W"
				)
			end
			local wrist = cf(-2.174, 2.742, -0.32) * r(29, 0, 10)
			add("Bell brace", elbow, v(1.141, 1.491, 1.491), wrist * yAxis, coal, iron, "C")
			add("Bell lip", elbow, v(0.223, 1.69, 1.69), wrist * cf(0, -0.47, 0) * yAxis, brass, steel, "C")
			local chime = add(
				"Chime",
				arm,
				v(0.662, 0.79, 0.79),
				cf(-2.69, 4.33, -0.735) * yAxis,
				brass,
				steel,
				"C",
				v(-2.69, 4.842, -0.735)
			)
			add("Bell mouth", chime, v(0.189, 0.997, 0.997), cf(-2.69, 4.025, -0.735) * yAxis, gold, steel, "C")
			add("Bell bead", chime, v(0.293, 0.296, 0.293), cf(-2.69, 3.832, -0.735), coal, steel, "B")
		else
			add("Cape tuck", arm, v(1.662, 1.428, 1.987), cf(1.911, 4.807, 0.018) * r(0, 0, -19), sash, cloth, "B")
			add("Buckle", arm, v(0.291, 0.878, 0.878), cf(2.08, 4.846, -0.804) * face, brass, steel, "C")
			add("Seal", arm, v(0.159, 0.616, 0.616), cf(2.08, 4.846, -0.991) * face, patina, steel, "C")
			for i = 0, 2 do
				add(
					"Braid",
					elbow,
					v(0.214, 1.383, 1.383),
					cf(2.174, 2.848, -0.197) * r(29, 0, -11) * cf(0, 0.315 - i * 0.34, 0) * yAxis,
					if i == 1 then copper else brass,
					steel,
					"C"
				)
			end
		end
	end
	-- A broken sun behind the skull. Staggered segments leave sky between
	-- shoulders and halo, and the missing rays make its gait readable at range.
	local hub = cf(0, 5.036, 1.12)
	local crown = add("Crown", chest, v(0.396, 0.746, 0.746), hub * face, copper, iron, "C", hub.Position)
	for i = -4, 4 do
		local spoke = hub * r(0, 0, i * 24)
		add("Spoke", crown, v(0.133, 1.591, 0.14), spoke * cf(0, 1.104, 0), tin, steel)
		add("Arc", crown, v(0.842, 0.195, 0.26), spoke * cf(0, 1.934, 0), brass, steel)
		if i ~= -2 and i ~= 3 then
			add(
				"Sun ray",
				crown,
				v(0.348, if i == 0 then 1.027 else 0.716, 0.269),
				spoke * cf(0, 2.293, 0),
				gold,
				iron,
				"W"
			)
		end
	end
end

type Profile = { scale: number, height: number, mutant: boolean, build: (Add, BasePart) -> () }
local profiles: { [string]: Profile } = {
	["Scrap Hauler"] = { scale = 1, height = 8.22, mutant = true, build = hauler },
	Patchwork = { scale = 1, height = 10.75, mutant = true, build = patchwork },
	Warboss = { scale = 2.26, height = 17.81, mutant = true, build = warboss },
	Conductor = { scale = 1, height = 4.5, mutant = false, build = conductor },
}
Machine.profiles = profiles
return Machine
