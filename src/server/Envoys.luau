--!strict
-- Independently posed ambassadors. Each accessory belongs to its moving bone.
-- The shared rig uses actor-space hinge axes and -Z as its resting forward.
local Envoys = {}
type Add = (string, BasePart, Vector3, CFrame, Color3, Enum.Material, string?, Vector3?) -> BasePart
type Profile = { scale: number, height: number, mutant: boolean, build: (Add, BasePart) -> () }
local v, cf, hex = Vector3.new, CFrame.new, Color3.fromHex
local function rot(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end
local face, vertical = rot(0, 90, 0), rot(0, 0, 90)
local m = Enum.Material
local steel, iron, cloth, hide, enamel, rubber, glow =
	m.Metal, m.CorrodedMetal, m.Fabric, m.Leather, m.SmoothPlastic, m.Rubber, m.Neon
local bone, paper, oldGold, bronze, copper =
	hex("EDCE98"), hex("F9F1D6"), hex("E9B24F"), hex("AD713F"), hex("8D4529")
local coal, black, gunmetal, tin = hex("2D3239"), hex("13171F"), hex("4D5053"), hex("8D9B9A")
local walnut, russet, ochre, brick, bloodwood =
	hex("462B23"), hex("884A32"), hex("BF8453"), hex("B64122"), hex("75221B")
local ember, amber, ice = hex("FF5832"), hex("FFCA50"), hex("5EFFF1")
local function link(
	add: Add,
	parent: BasePart,
	a: Vector3,
	b: Vector3,
	width: number,
	color: Color3,
	material: Enum.Material
)
	local d = b - a
	local up = if math.abs(d.Unit.Y) > 0.98 then Vector3.zAxis else Vector3.yAxis
	local f = CFrame.lookAt((a + b) * 0.5, b, up) * face
	return add("Tie", parent, v(d.Magnitude + width * 0.17, width, width), f, color, material, "C")
end
local function cord(add: Add, parent: BasePart, path: { Vector3 }, width: number, color: Color3)
	for i = 2, #path do
		link(add, parent, path[i - 1], path[i], width, color, rubber)
	end
end
local function disc(add: Add, parent: BasePart, at: CFrame, size: number, color: Color3)
	add("Medallion", parent, v(0.095, size, size), at * face, color, steel, "C")
	add("Coin", parent, v(0.072, size * 0.74, size * 0.74), at * cf(0, 0, -0.036) * face, bronze, steel, "C")
	add("Tile", parent, v(size * 0.39, size * 0.39, 0.043), at * cf(0, 0, -0.079) * rot(0, 0, 45), oldGold, steel)
end
local function optic(add: Add, parent: BasePart, pos: CFrame, size: number, color: Color3, rim: Color3)
	local axis = pos * face
	add("Socket", parent, v(size * 0.52, size, size), axis, rim, steel, "C")
	add(
		"Gasket",
		parent,
		v(size * 0.13, size * 0.86, size * 0.86),
		axis * cf(size * 0.271, 0, 0),
		black,
		rubber,
		"C"
	)
	add("Lens", parent, v(size * 0.176, size * 0.67, size * 0.67), axis * cf(size * 0.335, 0, 0), color, glow, "C")
	add(
		"Reflection",
		parent,
		v(size * 0.065, size * 0.135, size * 0.135),
		axis * cf(size * 0.42, size * 0.122, -size * 0.122),
		paper,
		glow,
		"C"
	)
end

type Body = {
	hips: BasePart,
	chest: BasePart,
	head: BasePart,
	thigh: { [number]: BasePart },
	shin: { [number]: BasePart },
	arm: { [number]: BasePart },
	elbow: { [number]: BasePart },
	hand: { [number]: Vector3 },
}
local function base(add: Add, root: BasePart, id: number, coat: Color3, pants: Color3, skin: Color3): Body
	local mechanical = id == 4
	local armored = id == 1 or mechanical
	local slim = id == 3 or id == 5 or id == 6 or id == 7
	local width = if id == 1
		then 1.28
		elseif mechanical then 1.08
		elseif id == 7 then 0.995
		elseif slim then 0.91
		else 1
	local waist = if slim then 1.04 elseif id == 1 then 1.66 else 1.34 * width
	local armor = if armored then steel else enamel
	local hips = add("Hips", root, v(1.54 * width, 0.906, 1.071), cf(0, 2.47, 0.042), pants, armor, "B", v(0, 0, 0))
	local chest = add(
		"Chest",
		hips,
		v(1.627 * width, 1.582, 1.089),
		cf(0, 3.831, 0) * rot(-4, 0, 0),
		coat,
		armor,
		"B",
		v(0, 2.834, 0)
	)
	add("Waist", chest, v(waist, 1.516, 0.955), cf(0, 3.206, 0.041) * rot(-5, 0, 0), coat, armor, "B")
	add("Shoulder line", chest, v(2.084 * width, 0.664, 1.004), cf(0, 4.117, 0.009), coat, armor, "B")
	local head = add(
		"Head",
		chest,
		v(1.012, 1.203, 1.058),
		cf(0, 5.167, -0.053),
		skin,
		if armored then steel else enamel,
		if mechanical then nil else "B",
		v(0, 4.53, -0.006)
	)
	add(
		"Neck",
		chest,
		v(0.674, if slim then 0.433 else 0.57, if slim then 0.433 else 0.57),
		cf(0, 4.55, 0) * vertical,
		if armored then black else skin,
		enamel,
		"C"
	)
	if not armored then
		local jaw = if slim then 0.711 else 0.825
		add("Jaw", head, v(jaw, 0.633, 0.8), cf(0, 4.906, -0.171) * rot(-13, 0, 0), skin, enamel, "B")
		add("Chin", head, v(jaw * 0.647, 0.32, 0.476), cf(0, 4.743, -0.296), skin, enamel, "B")
		for _, s in { -1, 1 } do
			add(
				"Cheekbone",
				head,
				v(0.545, 0.572, 0.534),
				cf(s * 0.171, 5.057, -0.239) * rot(1, 9 * s, -11 * s),
				skin,
				enamel,
				"B"
			)
		end
	end
	add(
		"Waistband",
		hips,
		v(waist + 0.183, 0.316, 1.122),
		cf(0, 2.778, 0.024),
		if armored then black else walnut,
		if armored then rubber else hide,
		"B"
	)
	local rig: Body =
		{ hips = hips, chest = chest, head = head, thigh = {}, shin = {}, arm = {}, elbow = {}, hand = {} }
	for _, s in { -1, 1 } do
		local suffix = if s == -1 then "L" else "R"
		local x = 0.427 * width * s
		local leg = if armored then iron else enamel
		local leather = if armored then gunmetal else walnut
		local thigh = add(
			"Thigh" .. suffix,
			hips,
			v(0.797 * width, 1.689, 0.938),
			cf(x, 1.966, 0.047) * rot(7, 0, 5 * s),
			pants,
			leg,
			"B",
			v(0.94 * x, 2.399, 0.054)
		)
		local shin = add(
			"Shin" .. suffix,
			thigh,
			v(0.629 * width, 1.289, 0.739),
			cf(1.097 * x, 0.878, 0.021) * rot(-6, 0, 0),
			leather,
			if armored then steel else hide,
			"B",
			v(1.072 * x, 1.309, -0.047)
		)
		add("Knee joint", thigh, v(0.637 * width, 0.712, 0.707), cf(x * 1.084, 1.36, -0.074), pants, leg, "B")
		add(
			"Ankle",
			shin,
			v(0.51 * width, 0.729, 0.564),
			cf(x * 1.115, 0.518, 0.1) * rot(-8, 0, 0),
			leather,
			leg,
			"B"
		)
		local boot = cf(x * 1.112, 0.244, -0.16) * rot(0, -s * 8, 0)
		add("Boot", shin, v(0.698 * width, 0.472, 1.221), boot, leather, if armored then iron else hide, "B")
		add("Sole", shin, v(0.711 * width, 0.158, 1.226), boot * cf(0, -0.165, 0), black, rubber, "B")
		add("Heel", shin, v(0.557 * width, 0.342, 0.611), boot * cf(0, -0.073, 0.321), black, rubber, "B")
		add(
			"Boot rim",
			shin,
			v(0.71 * width, 0.216, 0.801),
			cf(x * 1.09, 1.042, -0.004) * rot(-6, 0, 0),
			if armored then tin else russet,
			leg,
			"B"
		)
		add(
			"Knee",
			shin,
			v(0.534 * width, 0.542, 0.299),
			cf(x * 1.071, 1.239, -0.394) * rot(-11, 0, 0),
			if armored then coat else coal,
			leg,
			"B"
		)
		rig.thigh[s], rig.shin[s] = thigh, shin
	end
	return rig
end
local function limbs(
	add: Add,
	b: Body,
	s: number,
	origin: Vector3,
	joint: Vector3,
	hand: Vector3,
	color: Color3,
	trim: Color3,
	mechanic: boolean,
	weight: number
)
	local suffix = if s == -1 then "L" else "R"
	local upper = CFrame.lookAt((joint + origin) / 2, joint) * face
	local fore = CFrame.lookAt((hand + joint) / 2, hand) * face
	local du, df = (joint - origin).Magnitude, (hand - joint).Magnitude
	local thick = if mechanic then 0.409 * weight else 0.659 * weight
	local arm = add(
		"Arm" .. suffix,
		b.chest,
		v(du + (if mechanic then 0.091 else 0.333), thick, thick),
		upper,
		color,
		if mechanic then steel else enamel,
		if mechanic then "C" else "B",
		origin
	)
	local elbow = add(
		"Elbow" .. suffix,
		arm,
		v(df + (if mechanic then 0.058 else 0.323), thick * 0.93, thick * 0.93),
		fore,
		color,
		if mechanic then steel else enamel,
		if mechanic then "C" else "B",
		joint
	)
	add(
		"Socket",
		arm,
		v(thick * 1.19, thick * 1.11, thick * 1.18),
		cf(origin),
		color,
		if mechanic then iron else enamel,
		"B"
	)
	add(
		"Bearing",
		elbow,
		v(thick * 1.067, thick * 1.047, thick * 1.047),
		cf(joint),
		if mechanic then gunmetal else color,
		if mechanic then rubber else enamel,
		"B"
	)
	add(
		"Armband",
		arm,
		v(0.154, thick * 1.022, thick * 1.022),
		upper * cf(du * 0.203, 0, 0),
		trim,
		if mechanic then steel else hide,
		"C"
	)
	add(
		"Wristband",
		elbow,
		v(0.199, thick * 0.923, thick * 0.923),
		fore * cf(0.36 * df, 0, 0),
		trim,
		if mechanic then steel else hide,
		"C"
	)
	if not mechanic then
		add(
			"Cuff fold",
			elbow,
			v(df * 0.57, thick * 0.787, thick * 0.805),
			fore * cf(0.231 * df, 0, 0),
			color,
			enamel,
			"B"
		)
		add("Glove", elbow, v(0.542, 0.421 * weight, 0.499 * weight), fore * cf(df * 0.57, 0, 0), walnut, hide, "B")
		add(
			"Thumb",
			elbow,
			v(0.278, 0.229, 0.21),
			fore * cf(df * 0.53, 0, 0) + v(-s * 0.137, 0.113, -0.162),
			russet,
			hide,
			"B"
		)
	end
	b.arm[s], b.elbow[s], b.hand[s] = arm, elbow, hand
end
local function portrait(add: Add, b: Body, grizzled: boolean, skin: Color3, hair: Color3, brow: number)
	local h = b.head
	add("Hair", h, v(1.093, 0.623, 1.081), cf(0, 5.511, -0.012), hair, enamel, "B")
	add("Nape", h, v(1.022, 0.981, 0.526), cf(0, 5.153, 0.375), hair, enamel, "B")
	add("Nose", h, v(0.139, 0.256, 0.181), cf(0, 5.049, -0.58) * rot(12, 0, 0), skin, enamel, "B")
	add("Mouth", h, v(0.253, 0.057, 0.079), cf(0, 4.871, -0.569) * rot(0, 0, brow * 0.27), walnut, enamel, "B")
	for _, s in { -1, 1 } do
		add("Ear", h, v(0.167, 0.281, 0.219), cf(0.511 * s, 5.063, -0.084), skin, enamel, "B")
		add("Temple", h, v(0.117, 0.354, 0.538), cf(0.487 * s, 5.312, 0.136), hair, enamel, "B")
		add("Lash", h, v(0.182, 0.067, 0.046), cf(s * 0.21, 5.182, -0.546) * rot(0, 0, s * 6), hair, enamel, "B")
		add("Eye", h, v(0.149, 0.148, 0.091), cf(s * 0.213, 5.133, -0.554), black, enamel, "B")
		add("Reflex", h, v(0.039, 0.046, 0.027), cf(s * 0.213 - 0.018, 5.154, -0.596), paper, enamel)
		add(
			"Brow",
			h,
			v(0.272, 0.061, 0.057),
			cf(s * 0.226, 5.268, -0.552) * rot(0, 0, s * brow),
			hair,
			enamel,
			"B"
		)
		if grizzled then
			add(
				"Whisker",
				h,
				v(0.321, 0.109, 0.083),
				cf(s * 0.142, 4.921, -0.572) * rot(0, 0, -s * 12),
				hair,
				enamel,
				"B"
			)
			add(
				"Sideburn",
				h,
				v(0.184, 0.449, 0.124),
				cf(s * 0.433, 4.866, -0.437) * rot(0, 0, s * 12),
				hair,
				enamel,
				"B"
			)
		end
	end
	if grizzled then
		add("Beard", h, v(0.817, 0.397, 0.935), cf(0, 4.682, -0.062) * rot(1, 0, -3), hair, enamel, "B")
	end
end

-- Copper vestments. Upright folds in the mantle continue the lines of the
-- face veil, with the brass ring and a separate floating automaton behind.
local function hierophant(add: Add, root: BasePart)
	local scarlet, sunlit, shadow = hex("EC1030"), hex("FF492C"), hex("9E0926")
	-- Tailored pleats use flat dyed surfaces. The coarse weave on small
	-- pieces of fabric can obscure the red and ivory in this light.
	local silk, fold = hex("FFF0C8"), hex("DEBE91")
	local ash, skin = hex("362A28"), hex("D89B78")
	local b = base(add, root, 5, ash, coal, skin)
	local chest, h = b.chest, b.head
	-- Layered ivory over an articulated breastplate. The neckline continues
	-- around the shoulders, leaving the throat covered in every head pose.
	add("Gorget", chest, v(1.094, 0.569, 1.007), cf(0, 4.413, -0.026), ash, steel, "B")
	add("Choker", chest, v(0.112, 0.798, 0.798), cf(0, 4.533, -0.055) * vertical, oldGold, steel, "C")
	add("Mantle", chest, v(1.673, 0.673, 1.113), cf(0, 4.222, -0.03), fold, enamel, "B")
	add("Breastplate", chest, v(1.565, 1.105, 1.311), cf(0, 3.876, -0.126) * rot(-7, 0, 0), silk, enamel, "B")
	add("Gilt edging", chest, v(1.427, 0.399, 1.174), cf(0, 3.55, -0.147) * rot(-5, 0, 0), oldGold, steel, "B")
	add("Bodice", chest, v(1.167, 1.103, 1.003), cf(0, 3.218, -0.059), ash, hide, "B")
	for k = 0, 2 do
		add(
			"Wrapped linen",
			chest,
			v(1.127 - 0.039 * k, 0.334, 1.133 - 0.035 * k),
			cf(0, 3.382 - 0.212 * k, -0.071) * rot(-6, 0, if k % 2 == 0 then 10 else -12),
			if k == 1 then fold else silk,
			enamel,
			"B"
		)
	end
	add("Sash", b.hips, v(1.458, 0.461, 1.231), cf(0, 2.677, -0.033) * rot(-4, 0, -10), walnut, hide, "B")
	disc(add, b.hips, cf(0, 2.713, -0.637), 0.407, oldGold)
	optic(add, chest, cf(0, 4.139, -0.78), 0.374, amber, oldGold)
	add("Cloak lining", chest, v(1.612, 4.18, 0.43), cf(0, 2.544, 0.753) * rot(-6, 0, 0), shadow, enamel, "B")
	add("Tabard lining", b.hips, v(0.837, 1.831, 0.742), cf(0, 1.843, -0.223) * rot(8, 0, 0), shadow, enamel, "B")
	add("Belt fall", b.hips, v(0.661, 0.54, 0.189), cf(0, 2.486, -0.638), fold, enamel, "B")
	-- Folded skirt and fitted greaves are split at the knees for walking.
	for _, s in { -1, 1 } do
		local thigh, shin = b.thigh[s], b.shin[s]
		local line = cf(s * 0.411, 3.885, -0.479) * rot(-7, s * 9, -s * 19)
		add("Mantle fold", chest, v(0.768, 1.029, 0.734), line, silk, enamel, "B")
		add("Gold braid", chest, v(0.13, 1.01, 0.245), line * cf(0.31 * s, 0, -0.162), oldGold, steel, "B")
		for j = -1, 1 do
			local tab = line * cf(s * 0.241, 0.209 * j, -0.301 + 0.038 * math.abs(j)) * rot(-6, s * 19, -9 * s)
			add("Fastening", chest, v(0.242, 0.113, 0.102), tab, bronze, steel, "B")
			add("Stud", chest, v(0.06, 0.064, 0.067), tab * cf(s * 0.043, 0.002, -0.049), oldGold, steel, "B")
		end
		local collar = cf(0.28 * s, 4.304, -0.591) * rot(-1, 0, s * 32)
		add("Collar", chest, v(0.847, 0.228, 0.331), collar, fold, enamel, "B")
		add("Collar braid", chest, v(0.838, 0.074, 0.126), collar * cf(0, 0.035, -0.137), oldGold, steel, "B")
		local skirt = cf(0.443 * s, 2.044, -0.321) * rot(9, 0, s * 11)
		add("Skirt", thigh, v(0.923, 1.691, 0.729), skirt, shadow, enamel, "B")
		add("Apron", thigh, v(0.671, 1.584, 0.391), skirt * cf(0, -0.074, -0.206), scarlet, enamel, "B")
		add("Pleat", thigh, v(0.174, 1.281, 0.18), skirt * cf(-s * 0.108, -0.118, -0.306), sunlit, enamel, "B")
		-- Two overlapping fabric panels have a short common waist and turn
		-- outward below the hip. Their edging follows the moving thigh.
		local fall = cf(0.222 * s, 1.879, -0.72) * rot(5, -4 * s, 7 * s)
		add("Robe", thigh, v(0.447, 1.502, 0.094), fall, silk, enamel)
		add("Inset", thigh, v(0.166, 1.502, 0.152), fall * cf(s * 0.054, 0.003, -0.018), fold, enamel, "B")
		add("Fluting", thigh, v(0.131, 1.459, 0.121), fall * cf(-s * 0.082, 0, -0.039), silk, enamel, "B")
		add("Robe edging", thigh, v(0.053, 1.548, 0.123), fall * cf(0.218 * s, 0, -0.012), oldGold, steel)
		add("Robe hem", thigh, v(0.458, 0.068, 0.127), fall * cf(0, -0.734, -0.014), oldGold, steel)
		add(
			"Cloth weight",
			thigh,
			v(0.112, 0.113, 0.049),
			fall * cf(0.106 * s, -0.635, -0.071) * rot(0, 0, 45),
			bronze,
			steel
		)
		add(
			"Hip armor",
			thigh,
			v(0.421, 1.081, 1.011),
			cf(s * 0.702, 2.13, 0.047) * rot(0, 0, s * 11),
			bronze,
			steel,
			"B"
		)
		add(
			"Scarlet overskirt",
			thigh,
			v(0.399, 1.572, 0.919),
			cf(s * 0.751, 1.945, 0.021) * rot(0, 0, s * 9),
			scarlet,
			enamel,
			"B"
		)
		add(
			"Greave",
			shin,
			v(0.598, 0.998, 0.441),
			cf(s * 0.439, 0.762, -0.245) * rot(-8, 0, 0),
			bronze,
			steel,
			"B"
		)
		add(
			"Boot cap",
			shin,
			v(0.577, 0.311, 0.545),
			cf(s * 0.457, 0.221, -0.555) * rot(0, -s * 7, 0),
			tin,
			steel,
			"B"
		)
		add("Knee", shin, v(0.59, 0.53, 0.26), cf(s * 0.425, 1.183, -0.457) * rot(-11, 0, 0), coal, steel, "B")
		disc(add, shin, cf(s * 0.425, 1.199, -0.581), 0.269, bronze)
		add(
			"Long cloak",
			chest,
			v(1.243, 4.135, 0.413),
			cf(s * 0.573, 2.543, 0.697) * rot(-6, 0, s * 6),
			shadow,
			enamel,
			"B"
		)
		add(
			"Cloak fold",
			chest,
			v(0.577, 4.081, 0.23),
			cf(s * 0.711, 2.551, 0.873) * rot(-7, 0, s * 8),
			scarlet,
			enamel,
			"B"
		)
		add(
			"Cloak border",
			chest,
			v(0.241, 3.872, 0.324),
			cf(s * 1.029, 2.427, 0.693) * rot(-7, 0, s * 11),
			sunlit,
			enamel,
			"B"
		)
		add(
			"Shoulder",
			chest,
			v(0.833, 0.867, 0.921),
			cf(s * 0.943, 4.196, 0.045) * rot(0, 0, -s * 14),
			bronze,
			iron,
			"B"
		)
		add(
			"Collar flange",
			chest,
			v(1.048, 0.411, 1.099),
			cf(s * 0.998, 4.47, 0.016) * rot(0, 0, -s * 14),
			ash,
			steel,
			"B"
		)
		add(
			"Inlay",
			chest,
			v(1.033, 0.117, 1.123),
			cf(s * 0.958, 4.561, 0.016) * rot(0, 0, -s * 14),
			oldGold,
			steel,
			"B"
		)
		disc(add, chest, cf(s * 1.011, 4.169, -0.423), 0.389, oldGold)
		-- Exposed paired power leads feed the suspended wheel and the sockets.
		cord(add, chest, {
			v(s * 0.355, 3.324, 1.013),
			v(s * 1.294, 3.447, 1.088),
			v(s * 1.658, 3.993, 0.824),
			v(s * 1.595, 4.738, 0.703),
			v(s * 1.245, 5.187, 0.522),
			v(s * 0.724, 5.299, 0.457),
		}, 0.107, black)
		cord(add, chest, {
			v(s * 0.342, 3.495, 1.014),
			v(s * 1.193, 3.547, 1.081),
			v(s * 1.535, 4.19, 0.907),
			v(s * 1.385, 4.705, 0.833),
			v(s * 0.619, 5.037, 0.41),
		}, 0.056, copper)
	end
	-- Burnished, domed mask over a ruby-red forehead drape and exposed chin.
	add("Mouth", h, v(0.251, 0.069, 0.089), cf(0, 4.782, -0.567) * rot(0, 0, 4), hex("400C20"), enamel, "B")
	add("Lower lip", h, v(0.169, 0.039, 0.05), cf(0, 4.751, -0.59) * rot(0, 0, 3), hex("D72742"), enamel, "B")
	add("Lip shine", h, v(0.062, 0.016, 0.023), cf(-0.024, 4.746, -0.61), hex("FF955D"), enamel, "B")
	add("Nose", h, v(0.128, 0.216, 0.177), cf(0, 4.964, -0.571) * rot(7, 0, 0), skin, enamel, "B")
	add(
		"Visor shadow",
		h,
		v(1.163, 0.125, 0.192),
		cf(0, 5.293, -0.635) * rot(-3, 0, -3),
		hex("470D1E"),
		enamel,
		"B"
	)
	add("Hood", h, v(1.262, 1.526, 1.109), cf(0, 5.144, 0.117), shadow, enamel, "B")
	add("Veil", h, v(1.232, 0.584, 0.312), cf(0, 5.188, -0.559) * rot(0, 0, 2), scarlet, enamel, "B")
	for _, s in { -1, 1 } do
		add(
			"Upper lip",
			h,
			v(0.12, 0.036, 0.044),
			cf(s * 0.063, 4.813, -0.581) * rot(0, 0, -s * 9),
			hex("911832"),
			enamel,
			"B"
		)
		add(
			"Veil shadow",
			h,
			v(0.581, 0.091, 0.122),
			cf(s * 0.245, 4.946, -0.558) * rot(0, 0, -s * 16),
			hex("653024"),
			enamel,
			"B"
		)
		add(
			"Drape",
			h,
			v(0.437, 1.476, 0.533),
			cf(s * 0.528, 4.872, -0.41) * rot(7, 0, s * 12),
			scarlet,
			enamel,
			"B"
		)
		add("Hood", h, v(0.439, 1.636, 0.977), cf(s * 0.548, 4.892, 0.095) * rot(-8, 0, s * 9), shadow, enamel, "B")
		add(
			"Gather",
			h,
			v(0.33, 1.507, 0.476),
			cf(s * 0.696, 4.846, -0.406) * rot(0, 0, s * 17),
			copper,
			enamel,
			"B"
		)
		add(
			"Chain",
			h,
			v(0.059, 1.327, 0.105),
			cf(s * 0.609, 4.828, -0.636) * rot(5, 0, s * 12),
			bronze,
			steel,
			"B"
		)
		add("Fold", h, v(0.154, 1.416, 0.159), cf(s * 0.49, 4.816, -0.695) * rot(6, 0, s * 11), sunlit, enamel, "B")
		add(
			"Veil hem",
			h,
			v(0.667, 0.156, 0.248),
			cf(s * 0.258, 5.014, -0.611) * rot(0, 0, -s * 19),
			scarlet,
			enamel,
			"B"
		)
		add(
			"Piping",
			h,
			v(0.594, 0.038, 0.057),
			cf(s * 0.258, 4.948, -0.696) * rot(0, 0, -s * 19),
			oldGold,
			enamel,
			"B"
		)
		add("Pendulum", h, v(0.147, 0.238, 0.147), cf(s * 0.728, 4.142, -0.697), oldGold, steel, "B")
		add("Coupling", h, v(0.312, 0.608, 0.608), cf(s * 0.584, 5.551, -0.109), ash, steel, "C")
		add("Disc", h, v(0.067, 0.439, 0.439), cf(s * 0.763, 5.551, -0.109), bronze, steel, "C")
	end
	for k = -2, 2 do
		local seam = cf(k * 0.138, 5.137 - 0.027 * math.abs(k), -0.677) * rot(4, 0, k * 8)
		add("Pleat", h, v(0.093, 0.407, 0.094), seam, if k % 2 == 0 then shadow else sunlit, enamel, "B")
	end
	add("Helmet", h, v(1.487, 1.305, 1.337), cf(0, 5.781, -0.114), bronze, iron, "B")
	add("Rim", h, v(0.16, 1.477, 1.483), cf(0, 5.413, -0.12) * rot(-3, 0, 87), ash, steel, "C")
	add("Brass hem", h, v(0.071, 1.499, 1.489), cf(0, 5.371, -0.12) * rot(-3, 0, 87), oldGold, steel, "C")
	add("Cap stud", h, v(0.249, 0.227, 0.284), cf(0, 6.424, -0.041), oldGold, iron, "B")
	optic(add, h, cf(-0.309, 5.827, -0.634) * rot(13, 16, 0), 0.448, amber, ash)
	optic(add, h, cf(0.343, 5.731, -0.638) * rot(4, -15, 0), 0.507, amber, ash)
	optic(add, h, cf(0.023, 5.427, -0.792) * rot(-22, 0, 0), 0.284, amber, bronze)
	for i = -2, 2 do
		add(
			"Helmet stud",
			h,
			v(0.071, 0.073, 0.093),
			cf(i * 0.163, 6.126, -0.673 + math.abs(i) * 0.047),
			oldGold,
			steel,
			"B"
		)
	end
	-- Individual spoke tips and elbowed return wires keep the sky visible.
	add("Pack", chest, v(0.837, 1.354, 0.411), cf(0, 4.09, 0.777), coal, steel)
	disc(add, chest, cf(0, 4.307, 1.006) * rot(0, 180, 0), 0.574, bronze)
	for j = 0, 2 do
		add("Fin", chest, v(0.67, 0.073, 0.115), cf(0, 3.903 - 0.157 * j, 1.006) * rot(-11, 0, 0), bronze, iron)
	end
	local wheel = cf(0, 5.478, 0.578)
	local halo = add("Aureole", chest, v(0.317, 0.523, 0.523), wheel * face, bronze, iron, "C", wheel.Position)
	add("Strut", halo, v(0.241, 1.405, 0.242), cf(0, 4.903, 0.682), bronze, steel)
	for j = -6, 6 do
		local spoke = wheel * rot(0, 0, j * 18)
		local long = j % 2 == 0
		local reach = if long then 1.952 else 1.647
		add("Pin", halo, v(0.049, reach - 0.446, 0.067), spoke * cf(0, (reach + 0.446) / 2, 0), ash, steel)
		add(
			"Point",
			halo,
			v(if long then 0.121 else 0.093, 0.479, 0.073),
			spoke * cf(0, reach, 0.002) * rot(0, 90, 0),
			bronze,
			steel,
			"W"
		)
		add("Bead", halo, v(0.131, 0.131, 0.137), spoke * cf(0, 1.386, 0) * rot(0, 0, 45), bronze, steel)
		if j < 6 then
			local arch = spoke * rot(0, 0, 9)
			add("Outer ring", halo, v(0.473, 0.063, 0.081), arch * cf(0, 1.363, 0.016), bronze, steel)
			add("Inner ring", halo, v(0.343, 0.036, 0.056), arch * cf(0, 1.008, 0.013), oldGold, steel)
			add("Diamond", halo, v(0.109, 0.109, 0.066), arch * cf(0, 1.004, 0) * rot(0, 0, 45), bronze, steel)
		end
	end
	-- One hand held aloft and the other palm-up beneath a hovering servo.
	for _, s in { -1, 1 } do
		local top = v(s * 1.012, 4.164, 0.017)
		local joint = if s == 1 then v(1.799, 4.081, -0.127) else v(-1.265, 3.348, -0.105)
		local wrist = if s == 1 then v(2.126, 5.103, -0.308) else v(-1.679, 3.592, -0.749)
		limbs(add, b, s, top, joint, wrist, ash, bronze, true, 0.895)
		local u, e = b.arm[s], b.elbow[s]
		local axis = CFrame.lookAt((joint + wrist) / 2, wrist) * face
		add("Elbow hub", e, v(0.431, 0.433, 0.432), cf(joint), bronze, steel, "B")
		add("Wrist hub", e, v(0.282, 0.303, 0.285), cf(wrist), bronze, steel, "B")
		link(add, u, top + v(0, 0, -0.165), joint + v(0, 0, -0.165), 0.094, tin, steel)
		for _, k in { -1, 1 } do
			link(add, e, joint + v(k * 0.128, 0, -0.131), wrist + v(k * 0.128, 0, -0.131), 0.082, bronze, steel)
		end
		add("Arm band", e, v(0.133, 0.478, 0.478), axis * cf(-0.185, 0, 0), oldGold, steel, "C")
		disc(add, e, cf(joint + v(0, 0, -0.193)), 0.341, tin)
		local palm = cf(wrist) * if s == 1 then rot(-9, 0, 10) else rot(26, 0, 72)
		add("Palm", e, v(0.367, 0.346, 0.186), palm * cf(0, 0.17, 0), coal, steel, "B")
		disc(add, e, palm * cf(0, 0.197, -0.094), 0.204, bronze)
		for i = -1, 1 do
			local digit = palm * cf(0.144 * i, 0.299, 0) * rot(0, 0, -i * 19)
			add("Finger", e, v(0.064, 0.242, 0.081), digit * cf(0, 0.113, 0), tin, steel)
			add(
				"Tip",
				e,
				v(0.068, if i == 0 then 0.253 else 0.191, 0.079),
				digit * cf(0, 0.305, -0.041) * rot(-26, 0, 0),
				bronze,
				steel,
				"W"
			)
		end
		add(
			"Thumb",
			e,
			v(0.088, 0.201, 0.102),
			palm * cf(-0.202, 0.178, -0.038) * rot(-17, 0, 43),
			bronze,
			steel,
			"B"
		)
	end
	local at = cf(-2.062, 4.723, -0.73)
	local servo = add("Servo", chest, v(0.85, 0.913, 0.85), at, bronze, iron, "B", at.Position)
	add("Equator", servo, v(0.171, 0.879, 0.879), at * vertical, ash, steel, "C")
	add("Peak", servo, v(0.618, 0.642, 0.621), at * cf(0, 0.265, 0), tin, steel, "B")
	add("Crest", servo, v(0.176, 0.422, 0.301), at * cf(0, 0.577, 0.031) * rot(12, 0, 0), copper, iron, "W")
	optic(add, servo, at * cf(0, -0.028, -0.411), 0.389, amber, oldGold)
	for _, s in { -1, 1 } do
		add("Ear", servo, v(0.198, 0.259, 0.259), at * cf(0.428 * s, 0, 0), oldGold, steel, "C")
		add(
			"Feeler",
			servo,
			v(0.086, 0.371, 0.114),
			at * cf(0.264 * s, -0.429, -0.034) * rot(2, 0, -s * 14),
			tin,
			steel
		)
	end
	add("Drive light", servo, v(0.08, 0.432, 0.432), at * cf(0, -0.41, 0) * vertical, amber, glow, "C")
end

-- A fire-rescue exosuit with a broad helmet shield, rebreather, twin
-- emergency air cylinders and high visibility bands carried down both boots.
local function rescue(add: Add, root: BasePart)
	local vermilion, vermScale, safety = hex("BB3520"), hex("842C24"), hex("F5B338")
	local b = base(add, root, 1, vermScale, coal, gunmetal)
	local chest, h = b.chest, b.head
	add("Frame", chest, v(2.278, 1.789, 1.439), cf(0, 3.73, 0.041), gunmetal, iron, "B")
	add(
		"Pressure shell",
		chest,
		v(1.947, 1.082, 0.511),
		cf(0, 3.844, -0.569) * rot(-7, 0, 0),
		vermilion,
		steel,
		"B"
	)
	add("Heat collar", chest, v(0.286, 1.734, 1.734), cf(0, 4.455, -0.03) * vertical, coal, rubber, "C")
	add("Seal", chest, v(0.105, 1.796, 1.796), cf(0, 4.522, -0.035) * vertical, tin, steel, "C")
	add("Rib", chest, v(1.731, 0.396, 0.35), cf(0, 3.102, -0.487), black, rubber, "B")
	add("Belly stripe", chest, v(1.627, 0.133, 0.266), cf(0, 3.141, -0.552), safety, enamel, "B")
	add("Catch", b.hips, v(0.687, 0.369, 0.187), cf(0, 2.771, -0.635), tin, steel)
	add("Hook", b.hips, v(0.427, 0.21, 0.105), cf(0, 2.771, -0.755), vermilion, iron)
	-- Asymmetric tongues inside a dark circular rescue patch.
	local function firemark(part: BasePart, frame: CFrame)
		add("Roundel", part, v(0.061, 0.686, 0.686), frame * face, bone, steel, "C")
		add("Ring", part, v(0.067, 0.576, 0.576), frame * cf(0, 0, -0.024) * face, black, enamel, "C")
		for i = -1, 1 do
			add(
				"Flame",
				part,
				v(0.125, if i == 0 then 0.411 else 0.261, 0.07),
				frame
					* cf(0.102 * i, if i == 0 then 0.041 else -0.026, -0.094)
					* rot(0, 0, if i == 1 then -19 else 12),
				if i == 0 then amber else ember,
				glow,
				"W"
			)
		end
	end
	firemark(chest, cf(0, 3.848, -0.844))
	add("Helmet", h, v(1.478, 1.477, 1.431), cf(0, 5.172, 0), vermilion, steel, "B")
	add("Rubber rim", h, v(1.367, 0.897, 0.373), cf(0, 5.178, -0.488), black, rubber, "B")
	add("Visor", h, v(1.209, 0.585, 0.235), cf(0, 5.242, -0.656), hex("713712"), enamel, "B")
	add("Eye strip", h, v(1.118, 0.211, 0.086), cf(0, 5.248, -0.791), amber, glow, "B")
	add("Lens reflection", h, v(0.109, 0.359, 0.046), cf(-0.365, 5.277, -0.84) * rot(0, 0, -22), paper, enamel, "B")
	add("Brim", h, v(0.129, 1.843, 1.862), cf(0, 5.561, -0.012) * rot(-5, 0, 90), vermilion, steel, "C")
	add("Crown", h, v(1.283, 0.687, 1.296), cf(0, 5.686, -0.009), vermScale, steel, "B")
	add("Ridge", h, v(0.163, 0.213, 1.068), cf(0, 5.962, 0.039), safety, steel, "B")
	add("Seal", h, v(0.811, 0.416, 0.566), cf(0, 4.848, -0.634), coal, rubber, "B")
	for i = -2, 2 do
		add("Vent", h, v(0.062, 0.287, 0.097), cf(0.135 * i, 4.849, -0.937), tin, steel)
	end
	for _, s in { -1, 1 } do
		limbs(
			add,
			b,
			s,
			v(s * 1.232, 4.174, 0.066),
			v(s * 1.552, 3.258, 0.052),
			v(s * 1.511, 2.513, -0.539),
			coal,
			vermilion,
			true,
			1.717
		)
		local arm, elbow, shin = b.arm[s], b.elbow[s], b.shin[s]
		add(
			"Mantle",
			arm,
			v(1.187, 1.179, 1.295),
			cf(s * 1.344, 4.222, 0.018) * rot(0, 0, -s * 17),
			vermilion,
			iron,
			"B"
		)
		add(
			"Epaulette",
			arm,
			v(1.049, 0.357, 1.27),
			cf(s * 1.421, 4.481, -0.012) * rot(0, 0, -s * 17),
			vermilion,
			steel,
			"B"
		)
		add(
			"Reflective tape",
			arm,
			v(1.08, 0.127, 1.296),
			cf(s * 1.421, 4.418, -0.012) * rot(0, 0, -s * 17),
			safety,
			enamel,
			"B"
		)
		add(
			"Linkage",
			arm,
			v(0.892, 0.172, 0.172),
			cf(s * 1.753, 3.784, 0.021) * rot(0, 0, 90 + s * 15),
			tin,
			steel,
			"C"
		)
		add(
			"Cuff",
			elbow,
			v(0.678, 0.904, 0.904),
			cf(s * 1.52, 2.954, -0.236) * rot(39, 0, 90),
			vermilion,
			iron,
			"C"
		)
		add(
			"Cuff stripe",
			elbow,
			v(0.136, 0.929, 0.929),
			cf(s * 1.52, 2.84, -0.327) * rot(39, 0, 90),
			safety,
			enamel,
			"C"
		)
		add("Mitt", elbow, v(0.604, 0.601, 0.665), cf(s * 1.493, 2.385, -0.666) * rot(29, 0, 0), black, rubber, "B")
		add(
			"Glove plate",
			elbow,
			v(0.649, 0.429, 0.199),
			cf(s * 1.493, 2.431, -0.937) * rot(33, 0, 0),
			tin,
			steel,
			"B"
		)
		add(
			"Tread",
			shin,
			v(0.967, 0.356, 0.646),
			cf(s * 0.618, 0.24, -0.525) * rot(0, -s * 8, 0),
			gunmetal,
			iron,
			"B"
		)
		add(
			"Shin guard",
			shin,
			v(0.901, 0.894, 0.341),
			cf(s * 0.608, 0.922, -0.376) * rot(-5, 0, 0),
			vermilion,
			steel,
			"B"
		)
		add("Tape", shin, v(0.917, 0.134, 0.382), cf(s * 0.608, 0.792, -0.372) * rot(-5, 0, 0), safety, enamel, "B")
		add(
			"Thigh guard",
			b.thigh[s],
			v(0.956, 0.803, 0.362),
			cf(s * 0.542, 1.966, -0.358) * rot(6, 0, 0),
			vermScale,
			iron,
			"B"
		)
		add(
			"Harness",
			chest,
			v(0.212, 1.273, 0.151),
			cf(s * 0.694, 3.826, -0.787) * rot(-8, 0, -s * 9),
			coal,
			rubber,
			"B"
		)
		add(
			"Stripe",
			chest,
			v(0.171, 0.553, 0.053),
			cf(s * 0.746, 4.054, -0.891) * rot(-8, 0, -s * 9),
			bone,
			enamel,
			"B"
		)
		local air = cf(s * 0.625, 3.979, 0.952) * vertical
		add("Air cylinder", chest, v(2.474, 0.738, 0.738), air, bone, steel, "C")
		add("Regulator", chest, v(0.339, 0.491, 0.491), air * cf(1.296, 0, 0), tin, steel, "C")
		for _, i in { -1, 1 } do
			add("Band", chest, v(0.239, 0.796, 0.796), air * cf(0.674 * i, 0, 0), black, rubber, "C")
		end
		add("Filter", h, v(0.223, 0.431, 0.431), cf(s * 0.539, 4.825, -0.64) * face, tin, steel, "C")
		add("Inner vent", h, v(0.069, 0.311, 0.311), cf(s * 0.539, 4.825, -0.766) * face, black, rubber, "C")
	end
	cord(add, chest, {
		v(-0.59, 4.787, -0.744),
		v(-0.979, 4.539, -0.932),
		v(-1.081, 3.876, -0.877),
		v(-1.109, 3.492, -0.429),
		v(-1.075, 3.57, 0.752),
		v(-0.893, 4, 0.957),
	}, 0.154, black)
	optic(add, h, cf(0, 5.844, -0.735), 0.363, paper, gunmetal)
end

local function brim(add: Add, h: BasePart, at: CFrame, body: Color3, band: Color3)
	add("Brim", h, v(0.083, 1.977, 2.096), at * vertical, body, hide, "C")
	add("Crown", h, v(0.562, 1.291, 1.382), at * cf(0, 0.281, 0) * vertical, body, hide, "C")
	add("Band", h, v(0.167, 1.311, 1.435), at * cf(0, 0.144, 0) * vertical, band, hide, "C")
	add("Crease", h, v(0.146, 0.064, 0.825), at * cf(0.017, 0.562, 0.047), walnut, hide)
	for _, s in { -1, 1 } do
		add(
			"Rolled brim",
			h,
			v(0.072, 0.488, 1.349),
			at * cf(0.878 * s, 0.082, 0) * rot(0, 0, 90 + s * 24),
			body,
			hide,
			"C"
		)
	end
end

local function ranger(add: Add, root: BasePart)
	local fatigue, denim, wash, complexion = hex("5D6453"), hex("364952"), hex("929177"), hex("AD6952")
	local b = base(add, root, 2, fatigue, denim, complexion)
	local chest, h = b.chest, b.head
	portrait(add, b, true, complexion, hex("786A5A"), 16)
	local hat = cf(-0.027, 5.493, 0) * rot(-3, 5, 7)
	brim(add, h, hat, hex("805838"), walnut)
	disc(add, h, hat * cf(0.114, 0.192, -0.713), 0.259, bronze)
	add("Hole", h, v(0.061, 0.162, 0.18), hat * cf(-0.391, 0.38, -0.498) * rot(0, 26, 0) * face, walnut, hide, "C")
	add("Patch", h, v(0.392, 0.298, 0.108), cf(0.245, 5.126, -0.554) * rot(0, 0, 11), walnut, hide, "B")
	add("Cord", h, v(1.076, 0.065, 0.052), cf(-0.018, 5.248, -0.557) * rot(0, 0, -18), walnut, hide, "B")
	add("Bandana", chest, v(1.313, 0.391, 1.052), cf(0.015, 4.374, -0.077) * rot(0, 0, -7), bloodwood, cloth, "B")
	add("Tie", chest, v(0.491, 0.513, 0.16), cf(-0.133, 4.176, -0.619) * rot(0, 0, 39), bloodwood, cloth, "B")
	for _, s in { -1, 1 } do
		local x = s * 0.535
		add(
			"Lapels",
			chest,
			v(0.201, 0.804, 0.092),
			cf(s * 0.339, 3.899, -0.523) * rot(0, 0, -s * 27),
			wash,
			cloth,
			"B"
		)
		add(
			"Tail",
			b.hips,
			v(0.831, 1.423, 0.249),
			cf(s * 0.494, 2.003, 0.622) * rot(-15, 0, 7 * s),
			fatigue,
			cloth,
			"B"
		)
		add(
			"Mended knee",
			b.shin[s],
			v(0.511, 0.292, 0.091),
			cf(s * 0.465, 1.382, -0.45) * rot(-7, 0, -s * 8),
			if s == -1 then wash else russet,
			cloth,
			"B"
		)
		add("Buckle", b.shin[s], v(0.136, 0.167, 0.139), cf(s * 0.784, 0.868, -0.222), bronze, steel)
		add("Bag", b.hips, v(0.432, 0.499, 0.285), cf(x, 2.629, -0.552) * rot(0, -s * 12, 0), russet, hide)
		add("Buckle", b.hips, v(0.131, 0.117, 0.066), cf(x, 2.611, -0.713), bronze, steel)
	end
	add("Sash", chest, v(0.236, 1.931, 0.141), cf(0, 3.552, -0.623) * rot(0, 0, 46), russet, hide, "B")
	add("Loop", chest, v(0.312, 0.231, 0.071), cf(0.323, 3.247, -0.704) * rot(0, 0, 46), bronze, steel)
	disc(add, chest, cf(0.457, 3.938, -0.623), 0.351, bronze)
	add("Canteen", b.hips, v(0.372, 0.736, 0.736), cf(-0.867, 2.453, 0.033), tin, iron, "C")
	add("Rucksack", chest, v(1.455, 1.393, 0.56), cf(0, 3.542, 0.707), fatigue, cloth)
	add("Wool roll", chest, v(1.936, 0.553, 0.553), cf(-0.112, 4.439, 0.768) * rot(0, 0, 5), ochre, cloth, "C")
	limbs(
		add,
		b,
		-1,
		v(-0.91, 4.137, 0),
		v(-1.048, 3.207, 0.155),
		v(-0.94, 2.558, -0.507),
		fatigue,
		bloodwood,
		false,
		0.918
	)
	limbs(
		add,
		b,
		1,
		v(0.928, 4.137, 0),
		v(1.127, 3.322, -0.043),
		v(0.541, 3.042, -0.859),
		fatigue,
		walnut,
		false,
		0.908
	)
	for j = 1, 3 do
		add(
			"Bandage",
			b.elbow[-1],
			v(0.177, 0.633, 0.633),
			cf(-1.045 + j * 0.027, 3.143 - j * 0.151, 0.084 - j * 0.15) * rot(44, 0, 90 + j * 2),
			if j == 1 then ochre else bone,
			cloth,
			"C"
		)
	end
	-- Faded field sash; a single brass star still clings to its blue canton.
	for i = -1, 1 do
		add(
			"Frayed standard",
			b.arm[-1],
			v(0.243, 0.745 + 0.199 * i, 0.157),
			cf(-0.967 + 0.209 * i, 4.136 + 0.089 * i, -0.283) * rot(1, 0, 7),
			if i == -1 then denim elseif i == 0 then bone else brick,
			cloth
		)
	end
	for n = 0, 4 do
		add(
			"Star",
			b.arm[-1],
			v(0.058, 0.117, 0.04),
			cf(-1.177, 4.203, -0.372) * rot(0, 0, n * 72) * cf(0, 0.044, 0),
			paper,
			enamel,
			"W"
		)
	end
	local folio = cf(0.235, 3.101, -1.067) * rot(29, -21, 14)
	for j = -1, 1 do
		local panel = folio * cf(j * 0.386, 0, math.abs(j) * 0.044) * rot(0, -j * 13, 0)
		add("Map", b.elbow[1], v(0.399, 0.621, 0.048), panel, bone, cloth)
		add(
			"Track",
			b.elbow[1],
			v(0.317, 0.036, 0.021),
			panel * cf(0, -0.007, -0.026) * rot(0, 0, j * 29),
			bloodwood,
			enamel
		)
	end
end

-- Lamellar pauldrons, a high white coif, black wool, bronze eyelets and a
-- closed prayer book. The long habit separates at each step over greaves.
local function convent(add: Add, root: BasePart)
	local habit, wimple, brass, skin = hex("191C25"), hex("EBE7D8"), hex("BD8746"), hex("9D5D41")
	local b = base(add, root, 3, habit, habit, skin)
	local h, c = b.head, b.chest
	portrait(add, b, false, skin, black, 17)
	add("Coif", h, v(1.383, 0.568, 1.282), cf(0, 5.533, -0.045), wimple, enamel, "B")
	add("Cowl", h, v(1.405, 0.59, 1.117), cf(0, 5.813, 0.045), habit, enamel, "B")
	add("Band", h, v(1.212, 0.13, 0.084), cf(0, 5.633, -0.659), brass, steel, "B")
	add("Fluted crest", h, v(0.233, 0.244, 0.118), cf(0, 5.641, -0.706) * rot(0, 0, 45), oldGold, steel)
	add("Onyx", h, v(0.121, 0.12, 0.071), cf(0, 5.641, -0.781) * rot(0, 0, 45), black, enamel)
	add("Veil", h, v(1.499, 2.354, 0.67), cf(0, 4.74, 0.583) * rot(-9, 0, 0), habit, enamel, "B")
	add("Coif collar", c, v(1.584, 0.379, 1.253), cf(0, 4.358, -0.056), wimple, enamel, "B")
	add("Plastron", c, v(1.432, 1.42, 0.42), cf(0, 3.627, -0.484), habit, enamel, "B")
	add("Vestment", c, v(0.664, 1.515, 0.101), cf(0, 3.601, -0.703), wimple, enamel)
	add("Waist cloth", b.hips, v(0.611, 0.566, 0.173), cf(0, 2.711, -0.571), wimple, enamel, "B")
	disc(add, b.hips, cf(0, 2.759, -0.697), 0.489, brass)
	-- One continuous central cloth hangs from the belt, covering the inside
	-- seams of both moving skirt sections while their outer folds are free.
	add("Underskirt", b.hips, v(1.729, 2.7, 1.276), cf(0, 1.514, 0.01), habit, enamel, "B")
	add("Lining", b.hips, v(1.398, 2.06, 1.09), cf(0, 1.488, 0.015), habit, enamel)
	add("Hem band", b.hips, v(1.45, 0.089, 1.126), cf(0, 0.501, 0.015), brass, steel)
	local tabard = cf(0, 1.561, -0.703) * rot(2, 0, 0)
	add("Scapular", b.hips, v(0.667, 2.329, 0.094), tabard, wimple, enamel)
	add("Scapular hem", b.hips, v(0.688, 0.069, 0.118), tabard * cf(0, -1.126, -0.005), brass, steel)
	for _, s in { -1, 1 } do
		add("Wimple", h, v(0.249, 1.41, 0.833), cf(s * 0.562, 5.027, -0.28) * rot(2, 0, 4 * s), wimple, enamel, "B")
		add("Hood", h, v(0.364, 1.57, 1.12), cf(s * 0.718, 5.139, 0.001) * rot(8, 0, 9 * s), habit, enamel, "B")
		add(
			"Veil fold",
			h,
			v(0.257, 1.807, 0.424),
			cf(s * 0.736, 4.875, 0.282) * rot(-8, 0, 9 * s),
			coal,
			enamel,
			"B"
		)
		add(
			"Collar edge",
			c,
			v(0.318, 0.812, 0.215),
			cf(s * 0.469, 4.136, -0.573) * rot(-2, 0, -24 * s),
			wimple,
			enamel,
			"B"
		)
		add("Front trim", c, v(0.071, 1.303, 0.098), cf(s * 0.334, 3.648, -0.723), brass, steel, "B")
		add("Trim", c, v(0.062, 0.991, 0.171), cf(s * 0.584, 3.541, -0.584), brass, steel, "B")
		-- Broad cloth panels over individual moving legs with a continuous hem.
		add(
			"Habit",
			b.thigh[s],
			v(1.051, 1.951, 1.251),
			cf(0.427 * s, 1.923, 0.005) * rot(1, 0, 2 * s),
			habit,
			enamel,
			"B"
		)
		add("Hem", b.shin[s], v(1.037, 1.328, 1.297), cf(0.451 * s, 0.889, 0.018), habit, enamel, "B")
		add("Hem trim", b.shin[s], v(1.016, 0.188, 1.231), cf(0.451 * s, 0.471, 0.018), brass, enamel, "B")
		local skirt = cf(0.629 * s, 1.529, 0.101) * rot(-3, 0, 6 * s)
		add("Outer fold", b.thigh[s], v(0.864, 2.383, 1.157), skirt, habit, enamel, "B")
		add("Side fold", b.thigh[s], v(0.327, 2.073, 0.426), skirt * cf(0.054 * s, 0, -0.401), coal, enamel, "B")
		add("Scapular trim", b.hips, v(0.041, 2.287, 0.114), tabard * cf(0.311 * s, 0, -0.004), brass, steel)
		add(
			"Fold",
			b.shin[s],
			v(0.157, 0.731, 0.086),
			cf(0.644 * s, 0.92, -0.58) * rot(-2, 0, s * 6),
			coal,
			enamel,
			"B"
		)
		add(
			"Boot cap",
			b.shin[s],
			v(0.63, 0.243, 0.399),
			cf(s * 0.433, 0.24, -0.633) * rot(0, -s * 8, 0),
			brass,
			iron,
			"B"
		)
		local armPos = v(s * 0.97, 4.127, 0.019)
		local wrist = if s == -1 then v(-0.838, 3.44, -0.833) else v(0.398, 3.179, -0.885)
		limbs(add, b, s, armPos, v(s * 1.178, 3.41, -0.07), wrist, habit, brass, false, 0.95)
		for i = 0, 2 do
			local pos = cf(s * (1.025 + 0.084 * i), 4.33 - 0.214 * i, -0.014) * rot(0, 0, -s * (19 + i * 7))
			add(
				"Lamella",
				b.arm[s],
				v(1.067 - 0.086 * i, 0.476, 1.033),
				pos,
				if i == 0 then brass else coal,
				steel,
				"B"
			)
			add(
				"Bronze piping",
				b.arm[s],
				v(1.12 - 0.087 * i, 0.097, 1.114),
				pos * cf(0, -0.11, 0),
				oldGold,
				steel,
				"B"
			)
			add("Rivet", b.arm[s], v(0.089, 0.104, 0.098), pos * cf(0.226 * s, 0.027, -0.501), oldGold, steel, "B")
		end
		disc(add, b.arm[s], cf(1.014 * s, 4.199, -0.561), 0.394, bronze)
	end
	for i = -5, 5 do
		add(
			"Bead",
			c,
			v(0.089, 0.095, 0.089),
			cf(0.078 * i, 3.816 + 0.021 * i * i, -0.792),
			if i % 2 == 0 then bronze else walnut,
			steel,
			"B"
		)
	end
	add("Pendant", c, v(0.087, 0.328, 0.069), cf(0, 3.629, -0.8), oldGold, steel)
	add("Pendant", c, v(0.253, 0.069, 0.069), cf(0, 3.687, -0.8), oldGold, steel)
	local book = cf(-0.665, 3.547, -1.064) * rot(1, 11, 16)
	add("Binding", b.elbow[-1], v(0.769, 1.054, 0.349), book, walnut, hide)
	add("Vellum", b.elbow[-1], v(0.687, 0.991, 0.238), book * cf(0.058, 0, 0), bone, cloth)
	for _, s in { -1, 1 } do
		add("Book corners", b.elbow[-1], v(0.79, 0.101, 0.377), book * cf(0, s * 0.474, 0), brass, steel)
	end
	disc(add, b.elbow[-1], book * cf(0, 0.015, -0.168), 0.412, brass)
	add("Clasp", b.elbow[-1], v(0.137, 0.24, 0.386), book * cf(0.378, 0.032, 0), brass, steel)
end

-- A walking adding machine. The patrol variant retains the staff uniform but
-- swaps the warm green lamps for red optics and a reinforced collection case.
local function counting(add: Add, root: BasePart, hostile: boolean)
	local ink = hex("203738")
	local blazer = if hostile then hex("3B3C43") else hex("29585A")
	local trim = if hostile then bloodwood else hex("419375")
	local lamp = if hostile then hex("FF2113") else hex("76FFE2")
	local b = base(add, root, 4, blazer, ink, tin)
	local c, h = b.chest, b.head
	add("Waist frame", b.hips, v(1.856, 0.197, 1.15), cf(0, 2.826, 0), bronze, steel)
	add("Wallet", b.hips, v(0.506, 0.627, 0.219), cf(0.628, 2.541, -0.523) * rot(0, -11, 0), walnut, hide)
	disc(add, b.hips, cf(-0.085, 2.741, -0.563), 0.395, oldGold)
	add("Cabinet", c, v(1.58, 0.893, 0.489), cf(0, 3.357, -0.539) * rot(-8, 0, 0), ink, steel)
	add("Keyboard", c, v(1.429, 0.576, 0.141), cf(0, 3.307, -0.772) * rot(-17, 0, 0), bronze, steel)
	for j = -2, 2 do
		for i = -1, 1 do
			local pos = cf(j * 0.239, 3.307 + 0.139 * i, -0.864 - i * 0.041)
			add(
				"Key",
				c,
				v(0.151, 0.101, 0.071),
				pos * rot(-17, 0, 0),
				if j == 2 then brick elseif (i + j) % 3 == 0 then black else bone,
				enamel
			)
		end
	end
	add("Cash drawer", c, v(1.36, 0.142, 0.157), cf(0, 2.998, -0.723), tin, steel)
	add("Handle", c, v(0.433, 0.076, 0.091), cf(0, 3, -0.812), oldGold, steel)
	add("Collar", c, v(1.799, 0.386, 1.046), cf(0, 4.23, 0.019), blazer, steel)
	add("Shirt", c, v(0.626, 0.648, 0.168), cf(0, 4.072, -0.511), paper, cloth)
	add("Tie pin", c, v(0.183, 0.184, 0.12), cf(0, 4.211, -0.737) * rot(0, 0, 45), oldGold, steel)
	add("Monitor face", h, v(1.39, 0.922, 0.327), cf(0, 5.226, -0.478), ink, steel)
	add("Glass", h, v(1.281, 0.757, 0.177), cf(0, 5.223, -0.656), black, enamel)
	add("Peak", h, v(1.538, 0.127, 0.801), cf(0, 5.661, -0.577) * rot(-7, 0, 0), trim, enamel)
	add("Brass lip", h, v(1.56, 0.048, 0.082), cf(0, 5.584, -0.963), oldGold, steel)
	add("Cradle", h, v(1.251, 0.156, 0.828), cf(0, 5.712, -0.023), ink, steel)
	local receipt = add(
		"Receipt",
		h,
		v(0.82, 0.535, 0.038),
		cf(0, 5.978, 0.093) * rot(-23, 0, 0),
		paper,
		cloth,
		nil,
		v(0, 5.716, 0.203)
	)
	for i = 1, 4 do
		add(
			"Ink",
			receipt,
			v(if i == 3 then 0.354 else 0.572, 0.037, 0.037),
			cf(0, 5.801 + i * 0.091, 0.151 - i * 0.038) * rot(-23, 0, 0),
			if i == 3 then brick else ink,
			enamel
		)
	end
	add("Printer", h, v(0.119, 0.231, 0.863), cf(-0.569, 5.802, 0.115), bronze, steel)
	add("Roll", h, v(1.15, 0.382, 0.382), cf(0, 5.86, 0.396), paper, cloth, "C")
	add("Return", h, v(0.816, 0.136, 0.28), cf(0, 4.688, -0.514), bronze, steel)
	add("Slot", h, v(0.618, 0.062, 0.067), cf(0, 4.688, -0.668), black, rubber)
	for _, s in { -1, 1 } do
		optic(add, h, cf(s * 0.331, 5.221, -0.768), 0.482, lamp, if hostile then bloodwood else bronze)
		add(
			"Shutter",
			h,
			v(0.49, 0.117, 0.154),
			cf(s * 0.331, 5.441, -0.873) * rot(0, 0, if hostile then 21 * s else -6 * s),
			trim,
			steel
		)
		add("Roll bearing", h, v(0.231, 0.51, 0.51), cf(s * 0.644, 5.198, 0.02), oldGold, steel, "C")
		add("Bolt", h, v(0.166, 0.298, 0.298), cf(s * 0.743, 5.198, 0.02), ink, steel, "C")
		add("Lapel", c, v(0.221, 0.693, 0.193), cf(s * 0.409, 4.088, -0.523) * rot(0, 0, -s * 26), trim, steel)
		add(
			"Tie",
			c,
			v(0.354, 0.246, 0.163),
			cf(s * 0.216, 4.209, -0.637) * rot(0, 0, s * 12),
			if hostile then bloodwood else black,
			cloth,
			"B"
		)
		add(
			"Stride",
			b.thigh[s],
			v(0.447, 1.074, 0.189),
			cf(s * 0.492, 1.972, -0.392) * rot(5, 0, 0),
			blazer,
			steel
		)
		add("Leg", b.shin[s], v(0.543, 0.631, 0.15), cf(s * 0.508, 0.668, -0.311), tin, steel)
		add(
			"Spat",
			b.shin[s],
			v(0.837, 0.175, 0.808),
			cf(s * 0.511, 0.57, -0.11),
			if hostile then copper else paper,
			steel
		)
		add(
			"Toe cap",
			b.shin[s],
			v(0.786, 0.337, 0.434),
			cf(s * 0.532, 0.256, -0.633) * rot(0, -s * 7, 0),
			black,
			steel
		)
		local joint = v(s * 1.218, 3.171, 0.019)
		local wrist = if s == 1 then v(1.272, 2.36, -0.296) else v(-0.819, 3.329, -0.861)
		limbs(add, b, s, v(s * 1.011, 4.16, 0.008), joint, wrist, gunmetal, bronze, true, 1.171)
		add(
			"Shoulder plate",
			b.arm[s],
			v(0.712, 0.661, 0.877),
			cf(1.095 * s, 4.121, 0.008) * rot(0, 0, -s * 12),
			blazer,
			steel
		)
		add(
			"Collar stripe",
			b.arm[s],
			v(0.729, 0.084, 0.892),
			cf(1.133 * s, 3.981, 0.008) * rot(0, 0, -s * 12),
			oldGold,
			steel
		)
		add("Wrist", b.elbow[s], v(0.463, 0.361, 0.441), cf(wrist), coal, rubber)
		for j = -1, 1 do
			add(
				"Finger",
				b.elbow[s],
				v(0.096, 0.287, 0.154),
				cf(wrist + v(0.128 * j, -0.075, -0.216)),
				bronze,
				steel
			)
		end
	end
	local hand = b.hand[-1]
	for i = 0, 3 do
		add(
			"Coin stack",
			b.elbow[-1],
			v(0.097, 0.343, 0.343),
			cf(hand + v(0.061, 0.207 + i * 0.094, -0.131)) * vertical,
			if i % 2 == 0 then oldGold else bronze,
			steel,
			"C"
		)
	end
	local case = cf(1.295, 1.525, -0.266)
	add("Handle", b.elbow[1], v(0.151, 0.237, 0.621), case * cf(0, 0.612, 0), black, hide)
	add("Hard case", b.elbow[1], v(0.536, 1.126, 1.563), case, if hostile then coal else walnut, hide)
	for _, s in { -1, 1 } do
		add("Corner", b.elbow[1], v(0.58, 1.142, 0.123), case * cf(0, 0, 0.651 * s), bronze, steel)
	end
	add("Seal", b.elbow[1], v(0.237, 0.491, 0.491), case * cf(0.267, 0, 0), oldGold, steel, "C")
	add("Latch lamp", b.elbow[1], v(0.294, 0.124, 0.059), case * cf(0, 0.146, -0.792), lamp, glow)
	add("Ledger", c, v(1.494, 1.65, 0.625), cf(0, 3.806, 0.733), ink, steel)
	for j = 1, 3 do
		add(
			"Drawer",
			c,
			v(1.332, 0.282, 0.126),
			cf(0, 3.06 + 0.391 * j, 1.047),
			if j == 2 then bronze else tin,
			steel
		)
	end
end

-- The rider keeps a spare stirrup and the bridle on one side, leaving the
-- opposite hand free to present a sealed envelope.
local function outrider(add: Add, root: BasePart)
	local turquoise, dyed, saffron = hex("18958F"), hex("155150"), hex("E89227")
	local skin, hair = hex("AD6546"), hex("301D1D")
	local b = base(add, root, 6, dyed, russet, skin)
	local c, h = b.chest, b.head
	portrait(add, b, false, skin, hair, -6)
	add("Riding cap", h, v(1.204, 0.815, 1.222), cf(0, 5.591, -0.034), russet, hide, "B")
	add("Hat band", h, v(0.232, 1.197, 1.205), cf(0, 5.471, -0.03) * vertical, walnut, hide, "C")
	add("Peak", h, v(1.159, 0.071, 0.632), cf(0, 5.363, -0.616) * rot(-9, 0, 0), walnut, hide)
	add("Bridge", h, v(0.364, 0.102, 0.187), cf(0, 5.591, -0.612), oldGold, steel)
	for _, s in { -1, 1 } do
		local g = cf(s * 0.257, 5.61, -0.584) * rot(8, -s * 15, 0)
		add("Goggle", h, v(0.19, 0.449, 0.449), g * face, bronze, steel, "C")
		add("Smoked glass", h, v(0.186, 0.35, 0.35), g * cf(0, 0, -0.058) * face, dyed, enamel, "C")
		add("Sun glare", h, v(0.155, 0.035, 0.032), g * cf(0.029, 0.073, -0.152) * rot(0, 0, -31), ice, enamel)
		add("Ear flap", h, v(0.161, 0.658, 0.522), cf(0.547 * s, 5.202, 0.014) * rot(-13, 0, 0), russet, hide, "B")
		add("Snap", h, v(0.077, 0.182, 0.182), cf(0.635 * s, 5.075, 0.011), oldGold, steel, "C")
		add(
			"Guard",
			b.thigh[s],
			v(0.48, 0.841, 0.148),
			cf(s * 0.547, 1.891, -0.398) * rot(4, 0, s * 3),
			ochre,
			hide,
			"B"
		)
		for j = 0, 4 do
			add(
				"Fringe",
				b.thigh[s],
				v(0.065, 0.278, 0.085),
				cf(s * (0.836 + 0.034 * j), 2.139 - 0.149 * j, -0.219) * rot(0, 0, s * (15 + 4 * j)),
				if j % 2 == 0 then bone else ochre,
				hide
			)
		end
		add("Heel strap", b.shin[s], v(0.777, 0.122, 0.812), cf(0.467 * s, 0.525, 0.026), ochre, hide, "B")
		add("Spur", b.shin[s], v(0.102, 0.304, 0.304), cf(0.477 * s, 0.383, 0.523), bronze, steel, "C")
		add("Heel rivet", b.shin[s], v(0.083, 0.168, 0.168), cf(0.835 * s, 0.521, 0.029), oldGold, steel, "C")
		local bib = cf(0.404 * s, 4.058, -0.555) * rot(-8, 0, 25 * s)
		add("Serape", c, v(1.675, 0.718, 0.288), bib, turquoise, enamel, "B")
		for j = 0, 2 do
			add(
				"Weft",
				c,
				v(1.311, 0.069, 0.106),
				bib * cf(0, -0.217 + 0.082 * j, -0.134),
				if j == 1 then saffron else bone,
				enamel,
				"B"
			)
		end
	end
	add("Wrap", c, v(1.784, 0.754, 0.611), cf(0, 4.198, -0.357), turquoise, enamel, "B")
	for j = 0, 3 do
		add(
			"Plume",
			h,
			v(0.069, 0.471 + 0.075 * j, 0.117),
			cf(-0.654 - 0.056 * j, 5.63 + 0.082 * j, 0.058 + j * 0.072) * rot(26 + j * 6, 0, 19),
			if j % 2 == 0 then turquoise else oldGold,
			cloth,
			"W"
		)
	end
	add("Dust wrap", c, v(1.51, 0.513, 1.315), cf(0, 4.448, -0.037) * rot(4, -6, -3), saffron, cloth, "B")
	add("Fold", c, v(1.304, 0.127, 1.19), cf(0.05, 4.571, -0.055) * rot(4, -8, 6), bone, cloth, "B")
	disc(add, c, cf(0.069, 3.885, -0.688), 0.38, oldGold)
	local tail = add(
		"Streamer",
		c,
		v(1.193, 0.344, 0.107),
		cf(0.987, 4.542, 0.521) * rot(0, -12, 9),
		saffron,
		cloth,
		nil,
		v(0.43, 4.458, 0.429)
	)
	for j = 0, 1 do
		local tip = cf(1.803 - j * 0.044, 4.594 - j * 0.176, 0.695) * rot(8 - j * 12, -2, -12 - j * 7)
		add("Scarf tip", tail, v(0.749, 0.172, 0.108), tip, saffron, cloth)
		add("Stripe", tail, v(0.065, 0.168, 0.124), tip * cf(-0.119, 0, 0), bone, cloth, "B")
	end
	limbs(
		add,
		b,
		-1,
		v(-0.949, 4.147, 0),
		v(-1.215, 3.253, -0.057),
		v(-0.68, 3.074, -0.984),
		russet,
		ochre,
		false,
		0.918
	)
	limbs(
		add,
		b,
		1,
		v(0.969, 4.117, 0),
		v(1.218, 3.231, 0.033),
		v(1.211, 2.523, -0.536),
		russet,
		ochre,
		false,
		0.939
	)
	local letter = cf(-0.484, 3.201, -1.081) * rot(-7, 9, 13)
	local hand = b.elbow[-1]
	add("Letter", hand, v(0.88, 0.504, 0.093), letter, paper, cloth)
	for _, s in { -1, 1 } do
		add(
			"Fold",
			hand,
			v(0.494, 0.03, 0.023),
			letter * cf(s * 0.209, 0.124, -0.052) * rot(0, 0, 30 * s),
			ochre,
			cloth,
			"B"
		)
	end
	add("Seal", hand, v(0.063, 0.169, 0.169), letter * cf(0, -0.013, -0.066) * face, brick, enamel, "C")
	local bag = cf(0, 3.477, 0.863)
	add("Saddle roll", c, v(2.06, 0.625, 0.625), bag * cf(0, 0.654, 0), bone, cloth, "C")
	add("Saddlebags", c, v(1.628, 1.207, 0.655), bag, russet, hide)
	for _, s in { -1, 1 } do
		add("Flap", c, v(0.713, 0.501, 0.093), bag * cf(0.387 * s, 0.177, 0.318), ochre, hide)
		add("Belt", c, v(0.155, 1.313, 0.827), bag * cf(0.592 * s, 0.168, 0.033), walnut, hide)
		add("Strap", c, v(0.154, 0.681, 0.681), bag * cf(0.592 * s, 0.658, 0), walnut, hide, "C")
		add("Concho", c, v(0.074, 0.217, 0.217), bag * cf(0.593 * s, -0.096, 0.444) * face, oldGold, steel, "C")
	end
	local reins = b.elbow[1]
	for j = 0, 1 do
		local f = cf(1.27 + j * 0.122, 2.399 + j * 0.101, -0.542 + j * 0.142) * rot(0, -9, -8 + j * 11)
		for _, s in { -1, 1 } do
			add(
				"Rein",
				reins,
				v(0.071, 1.027, 0.104),
				f * cf(0.172 * s, -0.491, 0) * rot(0, 0, s * 14),
				if j == 1 then russet else walnut,
				hide
			)
			add(
				"Stirrup",
				reins,
				v(0.082, 0.37, 0.134),
				f * cf(0.258 * s, -1.15, 0) * rot(0, 0, -s * 16),
				bronze,
				steel
			)
		end
		add("Tread", reins, v(0.488, 0.094, 0.265), f * cf(0, -1.323, 0), oldGold, iron, "B")
	end
end

-- A broad miner's lamp, spring needle and copper sampling flask distinguish
-- the water surveyor even among other workers in the settlement.
local function surveyor(add: Add, root: BasePart)
	local denim, indigo, blue = hex("436179"), hex("253C53"), hex("1AB4B8")
	local skin, hair = hex("824831"), hex("342825")
	local b = base(add, root, 7, brick, denim, skin)
	local c, h = b.chest, b.head
	portrait(add, b, false, skin, hair, 8)
	local streak = hex("998578")
	add("Rolled bandana",h,v(1.116,.294,1.124),cf(0,5.36,.031),brick,enamel,"B")
	add("Low knot",h,v(.883,.546,.651),cf(.322,4.905,.412),hair,enamel,"B")
	for _,s in {-1,1} do
		add("Curl",h,v(.224,.694,.481),cf(.485*s,5.086,.068)*rot(-15,0,4*s),hair,enamel,"B")
		add("Grey streak",h,v(.068,.452,.134),cf(.505*s,5.165,-.125)*rot(-14,0,4*s),streak,enamel,"B")
		add("Ear stud",h,v(.095,.112,.099),cf(.553*s,4.898,-.188),oldGold,steel,"B")
	end
	for i=1,5 do
		add("Plait",h,v(.262,.331,.312),cf(.572+.048*(-1)^i,4.84-.136*i,.354-.055*i)*rot(0,0,23*(-1)^i),hair,enamel,"B")
	end
	add("Twill tie",h,v(.238,.138,.226),cf(.548,4.131,.063),brick,enamel,"B")
	add("Hard hat", h, v(1.294, 0.912, 1.236), cf(0, 5.511, -0.023), oldGold, iron, "B")
	add("Brim", h, v(0.115, 1.646, 1.646), cf(0, 5.387, -0.09) * rot(3, 0, 87), ochre, steel, "C")
	add("Ridge", h, v(0.215, 0.721, 1.19), cf(0, 5.683, 0.016) * rot(0, 0, -3), ochre, iron, "C")
	add("Band", h, v(0.144, 1.309, 1.302), cf(0, 5.543, -0.034) * rot(3, 0, 87), walnut, hide, "C")
	optic(add, h, cf(-0.056, 5.633, -0.744) * rot(-4, 0, -3), 0.47, bone, coal)
	add("Bib", c, v(1.53, 1.481, 1.202), cf(0, 3.489, -0.031) * rot(-4, 0, 0), denim, enamel, "B")
	add("Pocket", c, v(0.708, 0.417, 0.123), cf(0.018, 3.645, -0.63), indigo, cloth)
	add("Pocket stitch", c, v(0.76, 0.054, 0.138), cf(0.018, 3.817, -0.626), ochre, cloth)
	disc(add, b.hips, cf(0, 2.748, -0.503), 0.387, bronze)
	add("Yoke", c, v(1.397, 0.311, 1.146), cf(0, 4.414, 0.005) * rot(-3, 2, 3), bone, cloth, "B")
	add("Tank frame", c, v(1.74, 1.85, 0.371), cf(0, 3.755, 0.684), indigo, steel)
	for _, s in { -1, 1 } do
		add(
			"Bib strap",
			c,
			v(0.266, 0.733, 0.171),
			cf(s * 0.491, 4.174, -0.508) * rot(-9, 0, -s * 15),
			indigo,
			cloth,
			"B"
		)
		add("Buckle", c, v(0.306, 0.211, 0.187), cf(s * 0.456, 4.042, -0.53) * rot(-9, 0, -s * 15), oldGold, steel)
		add(
			"Reinforcement",
			b.thigh[s],
			v(0.746, 0.392, 0.877),
			cf(s * 0.43, 1.671, -0.011) * rot(4, 0, s * 6),
			indigo,
			cloth,
			"B"
		)
		add(
			"Galosh",
			b.shin[s],
			v(0.735, 0.676, 0.792),
			cf(s * 0.455, 0.755, 0.005) * rot(-6, 0, 0),
			coal,
			rubber,
			"B"
		)
		add(
			"Boot strap",
			b.shin[s],
			v(0.773, 0.134, 0.824),
			cf(s * 0.457, 0.89, 0.021) * rot(-6, 0, 0),
			ochre,
			hide,
			"B"
		)
		local joint = if s == 1 then v(1.253, 3.258, -0.064) else v(-1.309, 3.286, 0.014)
		local wrist = if s == 1 then v(0.764, 3.166, -0.91) else v(-1.283, 2.613, -0.576)
		limbs(add, b, s, v(s * 0.998, 4.177, 0.006), joint, wrist, brick, denim, false, 1.043)
		add(
			"Sleeve",
			b.arm[s],
			v(0.16, 0.762, 0.762),
			cf(s * 1.104, 3.857, 0) * rot(0, 0, s * 18) * vertical,
			bone,
			cloth,
			"C"
		)
		local tank = cf(s * 0.545, 3.99, 1.122)
		add("Tank", c, v(1.91, 0.963, 0.963), tank * vertical, if s == 1 then copper else denim, steel, "C")
		add("Sight glass", c, v(0.169, 1.458, 0.119), tank * cf(0.011, 0, 0.443), blue, enamel)
		for _, t in { -1, 1 } do
			add("Dome", c, v(0.958, 0.831, 0.958), tank * cf(0, t * 0.946, 0), bronze, iron, "B")
			add("Band", c, v(0.175, 1.016, 1.016), tank * cf(0, t * 0.778, 0) * vertical, coal, steel, "C")
		end
		add("Valve", c, v(0.334, 0.326, 0.326), tank * cf(0, 1.39, 0.014) * vertical, gunmetal, steel, "C")
		add(
			"Knob",
			c,
			v(0.109, 0.524, 0.529),
			tank * cf(0, 1.554, 0.013) * vertical,
			if s == 1 then brick else blue,
			steel,
			"C"
		)
	end
	cord(add, c, {
		v(-0.551, 5.437, 1.129),
		v(-1.132, 5.437, 0.813),
		v(-1.37, 5.227, 0.528),
		v(-1.36, 4.764, 0.105),
		v(-1.106, 4.555, -0.391),
		v(-0.802, 4.211, -0.521),
		v(-0.476, 4.06, -0.556),
	}, 0.134, coal)
	local bottle = cf(-1.38, 1.769, -0.609)
	local f = b.elbow[-1]
	add("Handle", f, v(0.139, 0.474, 0.134), bottle * cf(0, 0.71, 0), bronze, steel)
	add("Flask", f, v(0.809, 0.628, 0.628), bottle * vertical, blue, enamel, "C")
	for _, s in { -1, 1 } do
		add("Flask cap", f, v(0.225, 0.716, 0.716), bottle * cf(0, s * 0.407, 0) * vertical, copper, iron, "C")
		add("Brace", f, v(0.081, 0.73, 0.085), bottle * cf(s * 0.201, 0, -0.233), bronze, steel)
	end
	add("Fluid", f, v(0.169, 0.584, 0.062), bottle * cf(0.017, -0.034, -0.301), ice, glow)
	local gauge = cf(0.792, 3.626, -1.08) * rot(8, -7, 3)
	local e = b.elbow[1]
	add("Grip", e, v(0.541, 0.248, 0.248), gauge * cf(0, -0.45, 0) * vertical, gunmetal, steel, "C")
	add("Manometer", e, v(0.304, 0.846, 0.846), gauge * face, bronze, steel, "C")
	add("Dial", e, v(0.04, 0.701, 0.701), gauge * cf(0, 0, -0.152) * face, paper, enamel, "C")
	for j = -3, 3 do
		add(
			"Mark",
			e,
			v(0.041, 0.089, 0.031),
			gauge * rot(0, 0, j * 33) * cf(0, 0.264, -0.174),
			if j < -1 then brick else indigo,
			enamel
		)
	end
	local axle = gauge * cf(0, 0, -0.215)
	local pin = add(
		"Needle",
		e,
		v(0.041, 0.259, 0.039),
		axle * rot(0, 0, -13) * cf(0, 0.117, 0),
		brick,
		steel,
		nil,
		axle.Position
	)
	add("Axle", pin, v(0.071, 0.092, 0.092), axle * face, coal, steel, "C")
end

local profiles: { [string]: Profile } = {
	Envoy1 = { scale = 1.19, height = 7.7, mutant = false, build = rescue },
	Envoy2 = { scale = 1.025, height = 6.8, mutant = false, build = ranger },
	Envoy3 = { scale = 1.053, height = 6.9, mutant = false, build = convent },
	Envoy4 = {
		scale = 1.01,
		height = 6.7,
		mutant = false,
		build = function(add, root) counting(add, root, false) end,
	},
	Envoy5 = { scale = 1.09, height = 8.7, mutant = false, build = hierophant },
	Envoy6 = { scale = 0.966, height = 6.42, mutant = false, build = outrider },
	Envoy7 = { scale = 1.044, height = 6.75, mutant = false, build = surveyor },
	Collector = {
		scale = 1.06,
		height = 7,
		mutant = true,
		build = function(add, root) counting(add, root, true) end,
	},
}
Envoys.profiles = profiles
return Envoys
