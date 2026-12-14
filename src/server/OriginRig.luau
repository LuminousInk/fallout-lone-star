--!strict
-- A removable cosmetic shell for R6 and R15. The avatar's joints, movement,
-- body proportions, equipment, health and collision bodies are left intact.
local Atlas = require(script.Parent.Atlas)
local OriginRig = {}
local v, cf, hex = Vector3.new, CFrame.new, Color3.fromHex
local function r(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end
local face, rod = r(0, 90, 0), r(0, 0, 90)
local M = Enum.Material
local steel, iron, enamel, glow, cloth, hide = M.Metal, M.CorrodedMetal, M.SmoothPlastic, M.Neon, M.Fabric, M.Leather
local rubber = M.Rubber
local black, coal, tin, navy = hex("171C20"), hex("393B3D"), hex("8E9D96"), hex("2B363B")
local brass, copper, amber, ice = hex("DC9A42"), hex("A54F30"), hex("FFB341"), hex("70FFE9")
local jade, oxidized, primer = hex("396C6C"), hex("275051"), hex("CC682D")
local dust, umber, earth, linen = hex("A57850"), hex("52352B"), hex("754732"), hex("D3B892")
local sunburn, bark, shade, bloodwood = hex("AB795B"), hex("82523E"), hex("5C392F"), hex("943B24")
local grey, cream = hex("AD9D85"), hex("FFDC9A")
type Shape = (string, Vector3, CFrame, Color3, Enum.Material, string?) -> BasePart
type State = {
	folder: Folder,
	classId: number,
	tier: number,
	hidden: { [Instance]: number },
	fitted: { [BasePart]: RBXScriptConnection },
	signals: { RBXScriptConnection },
}
local active: { [Model]: State } = {}

local function skin(root: Folder, part: BasePart, origin: CFrame, scale: number): Shape
	return function(name, size, position, color, material, shape)
		local p: BasePart
		if shape == "w" then
			p = Instance.new("WedgePart")
		else
			local piece = Instance.new("Part")
			if shape == "c" then
				piece.Shape = Enum.PartType.Cylinder
			elseif shape == "b" then
				-- Built-in parametric meshes follow each dimension separately.
				-- These ellipsoids do not need any uploaded mesh or texture.
				local mesh = Instance.new("SpecialMesh")
				mesh.MeshType = Enum.MeshType.Sphere
				mesh.Parent = piece
			elseif shape == "t" then
				Instance.new("CylinderMesh").Parent = piece
			end
			p = piece
		end
		local localPose = origin * (position.Rotation + position.Position * scale)
		p.Name = name
		p.Size = size * scale
		p.Color = color
		p.Material = if shape == "b" and material == cloth then enamel else material
		p.CFrame = part.CFrame * localPose
		p.Anchored = false
		p.Massless = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = size.Magnitude > 0.71 and material ~= glow
		local weld = Instance.new("Weld")
		weld.Name = "Fit"
		weld.C0 = localPose
		weld.Part0 = part
		weld.Part1 = p
		weld.Parent = p
		p.Parent = root
		return p
	end
end

-- Age reads from the uneven sockets, dark folds, cloudy left eye and a
-- sun-cracked cheek. A long, wind-bent brim frames the face from a distance.
local function drifter(add: Shape)
	add("Skull", v(1.144, 1.158, 1.096), cf(0, 0.05, 0.023), bark, hide, "b")
	add("Brow", v(0.983, 0.451, 0.829), cf(0, 0.219, -0.14) * r(3, 0, -2), sunburn, hide, "b")
	add("Lower face", v(0.791, 0.519, 0.784), cf(0, -0.226, -0.099), bark, hide, "b")
	add("Chin", v(0.718, 0.192, 0.478), cf(-0.019, -0.411, -0.273) * r(5, 0, 5), sunburn, hide, "b")
	add("Stubble", v(0.497, 0.121, 0.321), cf(-0.022, -0.459, -0.322) * r(12, 0, -9), grey, cloth, "b")
	for _, s in { -1, 1 } do
		local x = 0.232 * s
		add("Hollow", v(0.382, 0.284, 0.134), cf(x, 0.019, -0.51) * r(0, -s * 11, s * 7), shade, hide, "b")
		add("Lower lid", v(0.23, 0.074, 0.089), cf(x, -0.041, -0.553) * r(0, -s * 11, s * 8), bark, hide, "b")
		add(
			"Eye",
			v(0.139, 0.092, 0.061),
			cf(x, 0.026, -0.582) * r(0, -s * 11, s * 4),
			if s == -1 then cream else amber,
			if s == -1 then enamel else glow
		)
		if s == 1 then
			add("Pupil", v(0.039, 0.086, 0.035), cf(x, 0.023, -0.617), black, enamel)
		end
		add("Salt brow", v(0.373, 0.097, 0.145), cf(x, 0.133, -0.547) * r(-6, -s * 11, s * 13), grey, cloth, "b")
		add("Cheek", v(0.282, 0.157, 0.249), cf(s * 0.35, -0.133, -0.421) * r(7, -s * 17, s * 19), sunburn, hide, "b")
		add("Laugh line", v(0.055, 0.212, 0.04), cf(0.278 * s, -0.196, -0.526) * r(0, -s * 11, s * 25), shade, hide)
		add("Ears", v(0.117, 0.299, 0.226), cf(s * 0.533, -0.055, 0.039) * r(7, 0, s * 6), bark, hide, "b")
		add("Temple", v(0.155, 0.511, 0.406), cf(s * 0.475, 0.091, 0.177) * r(16, 0, s * 6), grey, cloth, "b")
		add(
			"Sideburn",
			v(0.133, if s == -1 then 0.31 else 0.406, 0.179),
			cf(s * 0.493, -0.022, -0.179) * r(-11, 0, 0),
			grey,
			cloth
		)
		add("Whisker", v(0.181, 0.113, 0.063), cf(s * 0.214, -0.27, -0.534) * r(0, 0, -s * 26), grey, cloth, "b")
	end
	add("Nasal shadow", v(0.135, 0.236, 0.085), cf(-0.019, -0.098, -0.557) * r(4, 0, -7), shade, hide, "w")
	add("Nasal bridge", v(0.074, 0.164, 0.096), cf(0.033, -0.043, -0.575) * r(11, 0, 16), sunburn, hide, "b")
	add("Mouth", v(0.444, 0.045, 0.103), cf(-0.02, -0.279, -0.478) * r(0, 0, -5), black, enamel)
	add("Notch", v(0.062, 0.049, 0.027), cf(0.066, -0.287, -0.524), linen, enamel)
	for j = 1, 3 do
		add(
			"Scar",
			v(0.105, 0.038, 0.036),
			cf(-0.389 + 0.026 * j, -0.048 - 0.041 * j, -0.571) * r(0, 0, -14),
			shade,
			hide
		)
	end
	add("Hair", v(1.041, 0.566, 0.392), cf(0, -0.078, 0.332) * r(11, 0, 0), grey, cloth, "b")
	local hat = cf(0.018, 0.401, 0.036) * r(-6, 3, -5)
	add("Crown", v(0.533, 1.281, 1.35), hat * cf(0, 0.225, 0) * rod, umber, hide, "c")
	add("Crease", v(0.664, 0.115, 0.136), hat * cf(0.05, 0.471, 0) * r(0, 86, 0), coal, hide)
	add("Brim", v(0.084, 1.837, 1.907), hat * rod, earth, hide, "c")
	for _, s in { -1, 1 } do
		add("Rolled lip", v(0.069, 0.459, 1.041), hat * cf(0.83 * s, 0.055, 0) * r(0, 0, 90 + s * 17), earth, hide, "c")
	end
	add("Hat cord", v(0.123, 1.319, 1.378), hat * cf(0, 0.133, 0) * rod, bloodwood, cloth, "c")
	add("Toll token", v(0.07, 0.191, 0.191), hat * cf(0.245, 0.152, -0.647) * r(0, -24, 0) * face, brass, steel, "c")
	add("Ticket stub", v(0.162, 0.305, 0.04), hat * cf(-0.404, 0.226, -0.54) * r(3, 27, 13), linen, cloth)
end

-- The Rust Bucket uses an offset survey optic, a porcelain pressure dial and
-- visibly separate compressor jaws. No imported face or accessory assets.
local function bucket(add: Shape)
	add("Casting", v(1.206, 1.104, 1.037), cf(0, 0.041, 0.009), jade, iron, "t")
	add("Top rim", v(1.298, 0.132, 1.186), cf(0, 0.551, -0.029) * r(-3, 0, 0), primer, steel, "t")
	add("Dome", v(1.104, 0.323, 0.971), cf(0, 0.571, 0.047), navy, steel, "b")
	add("Front inset", v(1.146, 0.593, 0.144), cf(0, 0.169, -0.551), black, enamel, "b")
	add("Drip rail", v(1.278, 0.124, 0.279), cf(0, 0.433, -0.545) * r(-7, 0, 0), tin, steel)
	for _, s in { -1, 1 } do
		add("Temple coupling", v(0.255, 0.619, 0.619), cf(0.622 * s, 0.034, 0.023), coal, rubber, "c")
		add("Hinge", v(0.118, 0.462, 0.462), cf(0.77 * s, 0.034, 0.023), primer, iron, "c")
		add("Pin", v(0.08, 0.2, 0.2), cf(0.856 * s, 0.034, 0.023), brass, steel, "c")
		add("Jaw clamp", v(0.211, 0.495, 0.255), cf(0.471 * s, -0.229, -0.47) * r(4, 0, -s * 16), tin, steel)
	end
	local lens = cf(-0.15, 0.139, -0.689) * face
	add("Optic housing", v(0.323, 0.602, 0.602), lens, brass, steel, "c")
	add("Gasket", v(0.073, 0.491, 0.491), lens * cf(0.174, 0, 0), black, rubber, "c")
	add("Optic", v(0.066, 0.378, 0.378), lens * cf(0.211, 0, 0), ice, glow, "c")
	add("Aperture", v(0.056, 0.213, 0.213), lens * cf(0.253, 0, 0), oxidized, enamel, "c")
	add("Focal", v(0.049, 0.087, 0.087), lens * cf(0.288, 0.021, 0.059), cream, glow, "c")
	for i = 1, 2 do
		add(
			"Survey strip",
			v(0.236, 0.085, 0.078),
			cf(0.362, 0.318 - i * 0.124, -0.65),
			if i == 1 then amber else ice,
			glow
		)
	end
	add("Jaw", v(0.847, 0.376, 0.324), cf(0, -0.324, -0.443) * r(-11, 0, 0), navy, steel, "b")
	for i = -2, 2 do
		add("Fin", v(0.064, 0.256, 0.14), cf(i * 0.132, -0.328, -0.611) * r(-11, 0, 0), tin, steel)
	end
	add("Signal lead", v(0.067, 0.749, 0.067), cf(0.539, 0.582, 0.327) * r(12, 0, -9), tin, steel)
	add("Signal tip", v(0.128, 0.173, 0.128), cf(0.603, 0.945, 0.396) * r(12, 0, -9), amber, glow)
end

-- Chest space is 2 by 1.55 by 1 before scaling to the underlying skeleton.
local function chest(add: Shape, machine: boolean)
	if machine then
		add("Bootleather gaskets", v(2.003, 1.449, 1.047), cf(), black, rubber, "t")
		add("Boiler", v(1.974, 1.253, 1.256), cf(0, 0.017, 0.016), jade, iron, "t")
		add("Breast plate", v(1.857, 0.651, 0.219), cf(0, 0.238, -0.611) * r(-11, 0, 0), oxidized, steel, "b")
		add("Seam", v(1.887, 0.097, 0.267), cf(0, 0.559, -0.679) * r(-11, 0, 0), tin, steel)
		add("Reactor", v(0.184, 0.765, 0.765), cf(-0.286, 0.117, -0.765) * face, brass, steel, "c")
		add("Recess", v(0.134, 0.592, 0.592), cf(-0.286, 0.117, -0.82) * face, navy, enamel, "c")
		for j = -1, 1 do
			add(
				"Cooling fins",
				v(if j == 0 then 0.501 else 0.377, 0.075, 0.083),
				cf(-0.286, 0.117 + j * 0.143, -0.882),
				ice,
				glow
			)
		end
		add("Serial", v(0.437, 0.31, 0.117), cf(0.51, 0.281, -0.753) * r(-9, 0, 0), primer, steel)
		for j = -1, 1 do
			add("Rank", v(0.055, 0.193, 0.034), cf(0.51 + 0.106 * j, 0.281, -0.812) * r(-9, 0, -12), cream, enamel)
		end
		for _, s in { -1, 1 } do
			add("Collar", v(0.705, 0.234, 0.854), cf(s * 0.68, 0.702, 0.043) * r(0, 0, -s * 9), tin, iron, "b")
			add("Plate", v(0.351, 1.025, 1.186), cf(s * 0.935, -0.167, 0.034) * r(0, 0, -s * 5), primer, iron, "b")
			add("Air tank", v(1.353, 0.523, 0.523), cf(s * 0.67, -0.031, 0.759) * rod, tin, steel, "c")
			for _, sign in { -1, 1 } do
				add("Band", v(0.17, 0.564, 0.564), cf(s * 0.67, 0.385 * sign, 0.759) * rod, copper, iron, "c")
			end
		end
		add("Condensor", v(0.95, 1.06, 0.411), cf(0, 0, 0.751), navy, steel, "b")
		for k = 1, 4 do
			add("Vent", v(0.639, 0.078, 0.171), cf(0, 0.542 - k * 0.218, 0.965) * r(17, 0, 0), tin, steel)
		end
	else
		add("Undershirt", v(1.881, 1.537, 1.029), cf(), coal, cloth, "t")
		for _, s in { -1, 1 } do
			add("Jacket", v(0.793, 1.558, 1.083), cf(s * 0.564, 0.007, 0.006), umber, hide, "b")
			add("Lapel", v(0.204, 1.099, 0.137), cf(s * 0.283, 0.133, -0.576) * r(0, 0, -s * 11), dust, hide)
			add("Pocket", v(0.424, 0.488, 0.189), cf(s * 0.646, -0.282, -0.547), earth, hide, "b")
			add("Clasp", v(0.097, 0.073, 0.073), cf(s * 0.646, -0.163, -0.658), brass, steel)
		end
		add("Serape", v(2.083, 0.422, 1.236), cf(0, 0.511, -0.007) * r(-3, 1, -6), bloodwood, cloth, "b")
		add("Scarf", v(1.44, 0.305, 1.258), cf(-0.034, 0.731, -0.02) * r(0, 0, 3), bloodwood, cloth, "b")
		add("Knot", v(0.613, 0.489, 0.159), cf(0.196, 0.351, -0.622) * r(3, 0, 37), bloodwood, cloth, "b")
		add("Sling", v(0.224, 2.15, 0.11), cf(0.036, -0.04, -0.699) * r(0, 0, 50), earth, hide)
		add("Chain", v(0.082, 0.607, 0.103), cf(0.289, -0.112, -0.712) * r(0, 0, 6), brass, steel)
		add("Watch", v(0.089, 0.325, 0.325), cf(0.313, -0.38, -0.779) * face, brass, steel, "c")
		add("Dial", v(0.052, 0.249, 0.249), cf(0.313, -0.38, -0.834) * face, cream, enamel, "c")
		add("Hand", v(0.026, 0.156, 0.022), cf(0.313, -0.38, -0.862) * r(0, 0, -34), coal, enamel)
		add("Bedroll", v(2.151, 0.58, 0.592), cf(0, 0.413, 0.721) * r(0, 0, -7), dust, cloth, "c")
		for _, s in { -1, 1 } do
			add("Loop", v(0.164, 0.625, 0.627), cf(0.657 * s, 0.413 - 0.079 * s, 0.721) * r(0, 0, -7), earth, hide, "c")
		end
		add("Satchel", v(1.58, 0.901, 0.581), cf(0, -0.279, 0.665), earth, hide, "b")
		add("Satchel lip", v(1.483, 0.391, 0.103), cf(0, -0.151, 0.96), dust, hide, "b")
	end
end

local function waist(add: Shape, machine: boolean)
	add("Girdle", v(1.875, 0.47, 1.019), cf(), if machine then navy else coal, if machine then rubber else cloth, "t")
	add("Belt", v(1.935, 0.215, 1.103), cf(), if machine then tin else umber, if machine then steel else hide, "t")
	add("Catch", v(0.39, 0.301, 0.146), cf(0.052, 0, -0.58), brass, steel)
	add(
		"Lock",
		v(0.214, 0.092, 0.067),
		cf(0.052, 0, -0.662),
		if machine then ice else earth,
		if machine then glow else enamel
	)
	for _, s in { -1, 1 } do
		add(
			"Pouch",
			v(0.445, 0.448, 0.276),
			cf(s * 0.731, -0.056, -0.511) * r(0, -s * 12, 0),
			if machine then primer else earth,
			if machine then iron else hide
		)
	end
end

-- A segmented shape can be attached directly to a hand or foot on R15 and
-- occupy the last quarter of an R6 limb without adding any physical joints.
local function segment(add: Shape, machine: boolean, arm: boolean, section: number, s: number)
	local d = if arm then 0.88 else 0.925
	local boot = not arm and section == 3
	local length = if section == 3 then 0.45 else 1
	local mat = if machine then steel elseif section == 1 then cloth else hide
	local coating = if machine
		then coal
		elseif arm then umber
		elseif section == 3 then coal
		elseif section == 2 then hex("3C302A")
		else navy
	local depth = if boot then 1.422 else d
	add("Underlayer", v(d, length, depth), cf(0, 0, if boot then -0.168 else 0), coating, mat, "t")
	if section ~= 3 then
		add("Joint", v(d * 0.94, 0.63, d * 0.94), cf(0, 0.39, 0), coating, mat, "b")
	end
	if machine then
		if section == 1 then
			add("Shell", v(1.014, 0.797, 1.017), cf(0, 0.097, 0), if arm then jade else oxidized, iron, "b")
			add("Servo", v(0.178, 0.741, 0.741), cf(0.52 * s, 0.105, 0), coal, rubber, "c")
			add("Bearing", v(0.09, 0.61, 0.61), cf(0.641 * s, 0.108, 0), if s == 1 then primer else tin, steel, "c")
			add("Pin", v(0.112, 0.238, 0.238), cf(0.696 * s, 0.108, 0), brass, steel, "c")
			if arm then
				add(
					"Pauldron",
					v(1.232, 0.298, 1.19),
					cf(0.049 * s, 0.497, 0) * r(0, 0, -s * 9),
					if s == 1 then primer else tin,
					iron,
					"b"
				)
				add("Reflector", v(0.618, 0.075, 0.069), cf(0.103 * s, 0.496, -0.621) * r(0, 0, -s * 9), amber, glow)
			end
		elseif section == 2 then
			add("Sleeve", v(1.01, 0.701, 1.023), cf(0, -0.149, 0), jade, iron, "t")
			add("Cuff", v(1.067, 0.163, 1.054), cf(0, -0.384, 0), primer, iron, "t")
			add("Brace", v(0.775, 0.48, 0.233), cf(0, 0.197, -0.488) * r(-7, 0, 0), tin, steel, "b")
			add("Gauge", v(0.174, 0.42, 0.42), cf(0.485 * s, 0.043, 0), coal, steel, "c")
			add("LED", v(0.116, 0.225, 0.225), cf(0.596 * s, 0.043, 0), ice, glow, "c")
		elseif arm then
			for i = -1, 1 do
				add("Grip", v(0.203, 0.379, 0.163), cf(0.249 * i, -0.056, -0.479), tin, steel)
			end
		else
			add("Toe", v(0.997, 0.405, 0.636), cf(0, -0.023, -0.594), tin, iron, "b")
			add("Tread", v(1.013, 0.12, 1.472), cf(0, -0.168, -0.185), black, rubber, "t")
		end
	elseif section == 1 then
		if arm then
			add(
				"Epaulette",
				v(0.98, 0.36, 0.992),
				cf(0.048 * s, 0.35, 0) * r(0, 0, -s * 8),
				if s == -1 then bloodwood else earth,
				cloth,
				"b"
			)
			add("Old patch", v(0.072, 0.305, 0.447), cf(0.444 * s, 0.051, 0.022) * r(17, 0, 0), dust, hide, "b")
		else
			add("Holster", v(0.156, 0.602, 0.622), cf(0.448 * s, 0.127, 0.081), umber, hide, "b")
		end
	elseif section == 2 then
		add("Cuff", v(0.914, 0.271, 0.923), cf(0, -0.365, 0), earth, hide, "t")
		if arm then
			for i = -1, 1 do
				add(
					"Wrap",
					v(0.924, 0.148, 0.945),
					cf(0, 0.115 + 0.178 * i, 0) * r(0, 0, 4 * s * i),
					if i == 1 then linen else dust,
					cloth,
					"t"
				)
			end
		else
			add("Kneepad", v(0.718, 0.476, 0.189), cf(0, 0.255, -0.452), if s == 1 then dust else earth, hide, "b")
			add("Boot rim", v(0.99, 0.137, 0.996), cf(0, -0.186, 0), umber, hide, "t")
			add("Stitching", v(0.658, 0.05, 0.055), cf(0, 0.435, -0.548), linen, cloth)
			add("Buckle", v(0.169, 0.116, 0.109), cf(s * 0.434, -0.332, -0.432), brass, steel)
		end
	elseif boot then
		add("Toe cap", v(0.943, 0.356, 0.649), cf(0, 0.033, -0.615), earth, hide, "b")
		add("Outsole", v(0.966, 0.081, 1.538), cf(0, -0.185, -0.2), black, rubber, "t")
	else
		add("Knuckles", v(0.689, 0.23, 0.121), cf(0, 0.023, -0.452), bark, hide, "b")
	end
end

-- Only the two non-human origins replace the head. Travellers wear the
-- supplied face, hair, sleeves and hands. The shoulder yoke, skirt and boot
-- guards follow the existing body joints. Nothing here creates a new limb.
local coats = { coal, hex("465245"), umber, hex("503444"), hex("376468"), earth, hex("382C35"), navy }
local trims = { primer, dust, bloodwood, linen, ice, bloodwood, hex("BC504B"), hex("D4A252") }
local function travelerChest(add: Shape, id: number, native: boolean)
	local coat, trim = coats[id], trims[id]
	local tailored = id == 4 or id == 7
	if not native then
		add("Lining", v(1.72, 1.49, 1.01), cf(0, -0.04, 0), coat, cloth, "t")
		add("Yoke", v(2.12, 1.19, 1.17), cf(0, 0.21, 0), coat, cloth, "b")
	end
	-- Two slightly canted leaves leave the player's shirt visible at center.
	for _, s in { -1, 1 } do
		local slope = if tailored then 15 else 8
		add("Waistcoat", v(0.81, 1.5, 0.39), cf(0.542 * s, -0.03, -0.401) * r(-3, 0, -s * 7), coat, cloth, "b")
		add(
			"Turnback",
			v(0.252, 1.09, 0.171),
			cf(s * 0.337, 0.116, -0.575) * r(-3, 0, -s * slope),
			if tailored then trim else umber,
			hide,
			"b"
		)
		add("Shoulder seam", v(0.46, 0.31, 1.033), cf(s * 0.65, 0.631, 0.008) * r(0, 0, -s * 11), coat, cloth, "b")
		add("Satchel strap", v(0.165, 1.25, 0.133), cf(s * 0.52, 0.016, 0.547) * r(0, 0, -s * 9), umber, hide, "b")
		add("Rivet", v(0.06, 0.099, 0.099), cf(s * 0.52, 0.315, -0.611) * face, brass, steel, "c")
	end
	add("Collar", v(1.265, 0.286, 1.063), cf(0, 0.656, 0.016) * r(-8, 0, 4), coat, cloth, "t")
	add("Neckerchief", v(1.323, 0.286, 1.124), cf(0, 0.601, -0.051) * r(-8, 0, -6), trim, cloth, "b")
	add("Knot", v(0.322, 0.287, 0.199), cf(-0.102, 0.423, -0.556) * r(8, 0, -23), trim, cloth, "b")
	add("Kerchief end", v(0.192, 0.546, 0.113), cf(-0.192, 0.237, -0.593) * r(2, 0, -26), trim, cloth, "b")
	if tailored then
		-- Formal split tails and a round back clasp instead of a travel pack.
		for _, s in { -1, 1 } do
			add("Coat tail", v(0.748, 1.81, 0.287), cf(0.369 * s, -0.412, 0.508) * r(-9, 0, 9 * s), coat, cloth, "b")
			add("Fastener", v(0.072, 0.126, 0.126), cf(s * 0.161, -0.317, -0.541) * face, brass, steel, "c")
		end
		add("Half belt", v(1.226, 0.151, 0.116), cf(0, -0.285, 0.666), umber, hide, "b")
		add("Brooch", v(0.078, 0.302, 0.302), cf(-0.611, 0.094, -0.603) * face, brass, steel, "c")
		if id == 7 then
			for i = -1, 1 do
				add(
					"Calling card",
					v(0.221, 0.322, 0.025),
					cf(0.578 + i * 0.092, 0.139, -0.611 + i * 0.016) * r(0, 0, -i * 18),
					linen,
					enamel
				)
				add(
					"Pip",
					v(0.062, 0.062, 0.022),
					cf(0.578 + i * 0.144, 0.22, -0.629 + i * 0.016) * r(0, 0, 45),
					trim,
					enamel
				)
			end
		else
			add("Silk square", v(0.356, 0.144, 0.082), cf(0.576, 0.182, -0.613) * r(0, 0, 13), linen, cloth, "b")
		end
	elseif id == 1 or id == 5 then
		-- Offset welder's apron or field console with a paired battery harness.
		add("Apron", v(1.167, 1.079, 0.23), cf(0, -0.25, -0.545), if id == 1 then earth else oxidized, hide, "b")
		for _, s in { -1, 1 } do
			local x = s * 0.365
			add("Cell", v(0.573, 1.06, 0.574), cf(x, 0, 0.744), coat, steel, "t")
			for _, y in { -0.493, 0.493 } do
				add("Cell cap", v(0.59, 0.313, 0.59), cf(x, y, 0.744), tin, steel, "b")
				add("Cell rim", v(0.608, 0.088, 0.608), cf(x, y * 0.74, 0.744), trim, steel, "t")
			end
		end
		if id == 5 then
			add("Reader", v(0.634, 0.387, 0.186), cf(0.157, -0.13, -0.652), navy, steel)
			for i = 1, 3 do
				add("Trace", v(0.198 + i * 0.068, 0.047, 0.025), cf(0.157, -0.13 + (i - 2) * 0.085, -0.754), ice, glow)
			end
		else
			add("Shoulder guard", v(0.974, 0.651, 1.198), cf(-0.871, 0.519, 0.045) * r(0, 0, 22), primer, iron, "b")
			add("Strike plate", v(0.743, 0.37, 1.257), cf(-0.987, 0.401, 0.045) * r(0, 0, 22), coal, steel, "b")
			add("Roundel", v(0.096, 0.429, 0.429), cf(0.031, -0.238, -0.673) * face, copper, steel, "c")
		end
	else
		add("Field pack", v(1.453, 1.134, 0.747), cf(0, -0.113, 0.687), earth, hide, "b")
		add("Flap", v(1.329, 0.611, 0.247), cf(0, 0.11, 0.933), dust, hide, "b")
		add("Snap", v(0.067, 0.166, 0.166), cf(0, 0.019, 1.062) * face, brass, steel, "c")
		if id == 6 then
			add("Poncho", v(2.463, 0.632, 1.331), cf(0, 0.424, 0.03) * r(0, 0, -9), trim, cloth, "b")
			for i = 0, 1 do
				add(
					"Woven border",
					v(2.223, 0.111, 1.332),
					cf(0, 0.311 + i * 0.108, 0.016) * r(0, 0, -9),
					linen,
					cloth,
					"b"
				)
			end
		elseif id == 8 then
			add("Beacon", v(0.411, 0.484, 0.37), cf(0.638, 0.492, 0.729), brass, steel, "t")
			add("Beacon lens", v(0.346, 0.317, 0.346), cf(0.638, 0.751, 0.729), amber, glow, "b")
			add("Yard badge", v(0.087, 0.419, 0.419), cf(0.562, 0.061, -0.6) * face, trim, steel, "c")
		else
			add("Rolled canvas", v(1.842, 0.46, 0.46), cf(0, 0.493, 0.758), dust, cloth, "c")
			for _, s in { -1, 1 } do
				add("Keeper", v(0.116, 0.506, 0.506), cf(s * 0.544, 0.493, 0.758), umber, hide, "c")
			end
			add("Compass", v(0.073, 0.33, 0.33), cf(-0.527, 0.096, -0.626) * face, brass, steel, "c")
			add("Glass", v(0.041, 0.265, 0.265), cf(-0.527, 0.096, -0.676) * face, linen, enamel, "c")
			add("Needle", v(0.032, 0.198, 0.022), cf(-0.527, 0.096, -0.701) * r(0, 0, 21), bloodwood, enamel)
		end
	end
end

local function travelerLeg(add: Shape, id: number, native: boolean, section: number, s: number)
	if section == 1 then
		if not native then
			add("Trousers", v(0.905, 1.062, 0.944), cf(), navy, cloth, "t")
			add("Thigh fold", v(0.964, 1.075, 1.025), cf(0, 0.105, 0), navy, cloth, "b")
		end
		if s == 1 then
			add("Leg strap", v(1.12, 0.14, 1.129), cf(0, 0.026, 0) * r(0, 0, -7), earth, hide, "t")
			add("Map case", v(0.281, 0.692, 0.596), cf(0.516, 0.1, 0), umber, hide, "b")
			add("Case flap", v(0.306, 0.291, 0.611), cf(0.539, 0.216, 0), earth, hide, "b")
		end
	elseif section == 2 then
		if not native then
			add("Gaiter", v(0.894, 1.023, 0.906), cf(), umber, hide, "t")
			add("Calf", v(0.968, 0.886, 1.041), cf(0, 0.018, 0.053), umber, hide, "b")
		end
		add("Cuff", v(1.031, 0.136, 1.055), cf(0, 0.229, 0) * r(0, 0, s * 5), earth, hide, "t")
		add("Knee", v(0.762, 0.547, 0.346), cf(0, 0.31, -0.471), coats[id], hide, "b")
		add("Heel band", v(0.931, 0.117, 0.954), cf(0, -0.309, 0), earth, hide, "t")
		add("Stud", v(0.083, 0.127, 0.127), cf(0.467 * s, -0.31, -0.076), brass, steel, "c")
	else
		add("Boot", v(0.929, 0.56, 1.268), cf(0, 0.051, -0.064), umber, hide, "b")
		add("Toe", v(0.921, 0.394, 0.881), cf(0, -0.012, -0.426), earth, hide, "b")
		add("Sole", v(0.956, 0.104, 1.543), cf(0, -0.179, -0.148), black, rubber, "t")
	end
end

type Mount = { body: string, side: number, segment: number }
local mounts: { [string]: Mount } = {
	Head = { body = "head", side = 0, segment = 0 },
	Torso = { body = "chest", side = 0, segment = 0 },
	UpperTorso = { body = "chest", side = 0, segment = 1 },
	LowerTorso = { body = "chest", side = 0, segment = 2 },
}
for _, s in { -1, 1 } do
	local side = if s == -1 then "Left" else "Right"
	for _, name in { "Arm", "Leg" } do
		local endName = if name == "Arm" then "Hand" else "Foot"
		mounts[side .. " " .. name] = { body = name, side = s, segment = 0 }
		mounts[side .. "Upper" .. name] = { body = name, side = s, segment = 1 }
		mounts[side .. "Lower" .. name] = { body = name, side = s, segment = 2 }
		mounts[side .. endName] = { body = name, side = s, segment = 3 }
	end
end

local function fit(state: State, anchor: BasePart, mount: Mount, native: boolean)
	local machine = state.classId == 9
	local traveler = not machine and state.classId ~= 3
	local size = anchor.Size
	-- Preserve coverage on slim and broad avatars independently along each axis.
	local function layer(y: number, w: number, h: number, d: number, base: Vector3): Shape
		-- A slim R15 lower leg or hand can be less than half the width
		-- of the reference casting. Preserve the exterior diameter and
		-- move the arm sections out to clear the edge of the chest.
		local offset = 0
		if state.tier > 0 then
			if mount.body == "chest" then
				w = math.max(w, 2.05)
				d = math.max(d, 1.05)
			elseif mount.body == "Arm" then
				local diameter = if mount.segment == 1 then 1.09 else 0.92
				offset = mount.side * math.clamp((1.01 - w) * 0.61, 0, 0.24)
				w = math.max(w, diameter)
				d = math.max(d, diameter)
			else
				w = math.max(w, 0.9)
				d = math.max(d, 0.94)
			end
		end
		local draw = skin(state.folder, anchor, cf(offset, y, 0), 1)
		local mult = v(w, h, d) / base
		return function(name, dimensions, pose, color, mat, shape)
			local axes = pose.Rotation
			local function stretch(axis: Vector3): number
				return (axis * mult).Magnitude
			end
			local stretchAxes = v(stretch(axes.RightVector), stretch(axes.UpVector), stretch(axes.LookVector))
			return draw(name, dimensions * stretchAxes, axes + pose.Position * mult, color, mat, shape)
		end
	end
	if mount.body == "head" then
		local scale = math.clamp(math.max(size.Y, size.Z), 0.8, 1.44)
		local add = skin(state.folder, anchor, cf(), scale)
		if state.tier > 0 then
			Atlas.head(add, state.tier)
		elseif machine then
			bucket(add)
		else
			drifter(add)
		end
	elseif mount.body == "chest" then
		local both = mount.segment == 0
		if mount.segment ~= 2 then
			local jacket = layer(
				if both then 0.1125 * size.Y else 0,
				size.X,
				size.Y * (if both then 0.775 else 1),
				size.Z,
				v(2, 1.55, 1)
			)
			if state.tier > 0 then
				Atlas.chest(jacket, state.tier)
			elseif traveler then
				travelerChest(jacket, state.classId, native)
			else
				chest(jacket, machine)
			end
		end
		if mount.segment ~= 1 then
			local belt = layer(
				if both then -0.3875 * size.Y else 0,
				size.X,
				size.Y * (if both then 0.225 else 1),
				size.Z,
				v(2, 0.45, 1)
			)
			if state.tier > 0 then
				Atlas.waist(belt, state.tier)
			else
				waist(belt, machine)
			end
		end
	else
		local arm = mount.body == "Arm"
		local function lower(add: Shape, index: number)
			if state.tier > 0 then
				Atlas.limb(add, state.tier, arm, index, mount.side)
			elseif traveler then
				travelerLeg(add, state.classId, native, index, mount.side)
			else
				segment(add, machine, arm, index, mount.side)
			end
		end
		if mount.segment == 0 then
			for i = 1, 3 do
				local y = ({ 0.292, -0.103, -0.395 })[i] * size.Y
				local h = ({ 0.416, 0.374, 0.21 })[i] * size.Y
				lower(layer(y, size.X, h, size.Z, v(1, if i == 3 then 0.45 else 1, 1)), i)
			end
		else
			local depth = if not arm and mount.segment == 3 then math.max(size.Z * 0.748, size.X) else size.Z
			lower(layer(0, size.X, size.Y, depth, v(1, if mount.segment == 3 then 0.45 else 1, 1)), mount.segment)
		end
	end
end

-- Preserve players' layered shirts, trousers, skirts and shoes as well as
-- classic clothing. These are already attached to the character by Roblox.
local layers: { [string]: string } = {
	TShirt = "Shirt",
	Shirt = "Shirt",
	Jacket = "Shirt",
	Sweater = "Shirt",
	Pants = "Pants",
	Shorts = "Pants",
	DressSkirt = "Pants",
	LeftShoe = "LeftShoe",
	RightShoe = "RightShoe",
}
local function wearable(obj: Instance): string?
	if obj:IsA("Shirt") or obj:IsA("Pants") then
		return obj.ClassName
	end
	if obj:IsA("Accessory") then
		return layers[obj.AccessoryType.Name]
	end
	return nil
end
local function dressed(character: Model, mount: Mount): boolean
	local garment = if mount.body == "chest" and mount.segment == 1
		then "Shirt"
		elseif mount.segment == 3 then (if mount.side == -1 then "LeftShoe" else "RightShoe")
		else "Pants"
	for _, item in character:GetChildren() do
		if wearable(item) == garment then
			return true
		end
	end
	return false
end

local function reveal(state: State, obj: Instance)
	local previous = state.hidden[obj]
	if previous == nil then
		return
	end
	if obj:IsA("BasePart") or obj:IsA("Decal") then
		obj.Transparency = previous
	end
	state.hidden[obj] = nil
end
local function disconnect(state: State)
	for _, conn in state.signals do
		conn:Disconnect()
	end
	for _, conn in state.fitted do
		conn:Disconnect()
	end
end
local function clear(character: Model)
	local state = active[character]
	if not state then
		return
	end
	active[character] = nil
	disconnect(state)
	state.folder:Destroy()
	for obj in state.hidden do
		if obj.Parent then
			reveal(state, obj)
		end
	end
end

function OriginRig.apply(character: Model, classId: number, armorTier: number?)
	local tier = armorTier or 0
	local existing = active[character]
	if existing and existing.classId == classId and existing.tier == tier and existing.folder.Parent == character then
		return
	end
	clear(character)
	if classId < 1 or classId > 9 or classId % 1 ~= 0 then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "OriginAppearance"
	folder:SetAttribute("Origin", classId)
	folder:SetAttribute("AtlasTier", tier)
	local state: State = { folder = folder, classId = classId, tier = tier, hidden = {}, fitted = {}, signals = {} }
	active[character] = state
	local traveler = tier == 0 and classId ~= 3 and classId ~= 9

	local function undress(anchor: BasePart)
		for _, piece in folder:GetChildren() do
			local link = piece:FindFirstChild("Fit")
			if link and link:IsA("Weld") and link.Part0 == anchor then
				piece:Destroy()
			end
		end
	end
	local function conceal(obj: BasePart | Decal)
		if state.hidden[obj] == nil then
			state.hidden[obj] = obj.Transparency
		end
		obj.Transparency = 1
	end
	local function refit(anchor: BasePart, mount: Mount)
		if active[character] ~= state or anchor.Parent ~= character then
			return
		end
		if state.fitted[anchor] then
			undress(anchor)
		end
		-- Preserve the natural R15 torso and legs under the trim on dressed
		-- avatars. Undressed bodies and R6 receive the complete fabric layers.
		local native = traveler and anchor:IsA("MeshPart") and mount.segment > 0 and dressed(character, mount)
		if native then
			reveal(state, anchor)
			if mount.segment == 3 then
				return
			end
		else
			conceal(anchor)
		end
		fit(state, anchor, mount, native)
	end
	local pending = false
	local function clothesChanged()
		-- Appearance loading can finish after spawn. Coalesce the shirt and
		-- pants events and wait until Roblox has parented both instances.
		if not traveler or pending then
			return
		end
		pending = true
		task.defer(function()
			pending = false
			if active[character] ~= state then
				return
			end
			for part in state.fitted do
				local mount = mounts[part.Name]
				if mount and mount.segment > 0 and part:IsA("MeshPart") then
					if dressed(character, mount) == (state.hidden[part] ~= nil) then
						refit(part, mount)
					end
				end
			end
		end)
	end

	local function dress(obj: Instance)
		if state.hidden[obj] ~= nil or obj:IsDescendantOf(folder) then
			return
		end
		if wearable(obj) then
			clothesChanged()
			return
		end
		if not (obj:IsA("BasePart") or obj:IsA("Decal")) then
			return
		end
		local base = if obj:IsA("BasePart") then obj else obj.Parent
		local mount = if base and base.Parent == character then mounts[base.Name] else nil
		if not mount or not obj:IsA("BasePart") then
			if not traveler and (mount or obj:FindFirstAncestorWhichIsA("Accessory")) then
				conceal(obj)
			end
			return
		end
		if traveler and (mount.body == "head" or mount.body == "Arm") then
			return
		end
		if state.fitted[obj] then
			return
		end
		local anchor = obj
		refit(anchor, mount)
		state.fitted[anchor] = anchor:GetPropertyChangedSignal("Size"):Connect(function()
			refit(anchor, mount)
		end)
	end
	for _, obj in character:GetDescendants() do
		if not obj:IsA("Shirt") and not obj:IsA("Pants") then
			dress(obj)
		end
	end
	folder.Parent = character
	table.insert(state.signals, character.DescendantAdded:Connect(dress))
	table.insert(
		state.signals,
		character.DescendantRemoving:Connect(function(obj)
			if wearable(obj) then
				clothesChanged()
				return
			end
			reveal(state, obj)
			if not obj:IsA("BasePart") or not state.fitted[obj] then
				return
			end
			state.fitted[obj]:Disconnect()
			state.fitted[obj] = nil
			undress(obj)
		end)
	)
	table.insert(
		state.signals,
		character.Destroying:Connect(function()
			active[character] = nil
			disconnect(state)
		end)
	)
end

return OriginRig
