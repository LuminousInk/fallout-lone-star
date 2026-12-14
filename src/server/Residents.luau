--!strict
-- Figure sculpts in rig space. Anchors stay anatomical even as the rest
-- poses change, so the same gait, gesture and hit reactions remain usable.
local Residents = {}
type Builder = (string, BasePart, Vector3, CFrame, Color3, Enum.Material, string?, Vector3?) -> BasePart
type Outfit = { coat: string, band: string, skin: string, hair: string, height: number }
local V, F, C = Vector3.new, CFrame.new, Color3.fromHex
local function r(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end
local M = Enum.Material
local fabric, hide, matte, steel = M.Fabric, M.Leather, M.SmoothPlastic, M.Metal
local tan, russet, boot, coal, black = C("B18052"), C("773F2B"), C("422D26"), C("35363A"), C("1D1C1E")
local brass, silver, bone, sea = C("D6A456"), C("909996"), C("ECDDB8"), C("38696F")
local vert, forward = r(0, 0, 90), r(0, 90, 0)
-- Y follows the bone, Z points back. This also gives us a local frame
-- for contours, turned cuffs, fingers and seams on bent limbs.
local function boneFrame(a: Vector3, b: Vector3): CFrame
	local y = (a - b).Unit
	local z = V(1, 0, 0):Cross(y).Unit
	return CFrame.fromMatrix((a + b) * 0.5, y:Cross(z), y, z)
end

function Residents.build(add: Builder, root: BasePart, role: string, outfit: Outfit)
	local doc, eng, boss, scout = role == "Medic", role == "Engineer", role == "Officer", role == "Scout"
	local merc, trader = role == "Mercenary", role == "Trader"
	local driver = role == "Driver"
	local labor = not (driver or doc or eng or boss or scout or merc or trader)
	local woman = doc or eng or driver
	local coat, trim, skin, hair = C(outfit.coat), C(outfit.band), C(outfit.skin), C(outfit.hair)
	local shadow = coat:Lerp(black, 0.33)
	local trousers = if doc then C("435C59") elseif eng or labor then C("414F55") elseif scout then C("665341") else coal
	local width = if doc
		then 0.94
		elseif eng then 0.99
		elseif scout then 0.98
		elseif merc then 1.19
		elseif boss then 1.09
		else 1.04
	local waist = if doc
		then 1.02
		elseif eng then 1.09
		elseif driver then 1.125
		elseif scout then 1.14
		elseif trader then 1.38
		else 1.24 * width
	local hip = if woman then 1.42 else 1.28 * width
	local stride = if boss
		then 0.07
		elseif eng then -0.105
		elseif doc then 0.105
		elseif driver then 0.13
		elseif merc then -0.13
		elseif scout then 0.145
		else -0.06
	local hips = add("Hips", root, V(hip, 0.69, 0.83), F(0, 2.39, 0.054), trousers, fabric, "B", V(0, 0, 0))
	for _, s in { -1, 1 } do
		local side = if s < 0 then "L" else "R"
		local x = s * (if woman then 0.352 else 0.344 * width)
		local start = V(x, 2.4, 0.056)
		local knee = V(x * 1.09, 1.29, -0.071 + s * stride)
		local foot = V(x * (if merc or boss then 1.49 elseif doc then 1.08 else 1.25), 0.36, 0.052 + s * stride)
		local a, b = boneFrame(start, knee), boneFrame(knee, foot)
		local g = if woman then 0.62 else 0.6 * width
		local thigh = add("Thigh" .. side, hips, V(g, 1.52, g * 1.12), a * F(0, 0.08, 0), trousers, fabric, "B", start)
		local shin =
			add("Shin" .. side, thigh, V(g * 0.82, 1.18, g * 0.88), b, russet:Lerp(boot, 0.71), hide, "B", knee)
		add("Knee", shin, V(g * 0.79, 0.56, g * 0.9), F(knee), trousers, fabric, "B")
		add("Boot shaft", shin, V(0.7, g * 0.76, g * 0.76), b * F(0, -0.067, 0) * vert, boot, hide, "C")
		add(
			"Turn down",
			shin,
			V(0.139, g * 0.94, g * 0.94),
			b * F(0, 0.251, 0) * vert,
			if scout then tan else russet,
			hide,
			"C"
		)
		local sole = F(foot.X, 0, foot.Z) * r(0, -s * (if scout then 19 else 10), 0)
		add("Heel", shin, V(0.43, 0.51, 0.46), sole * F(0, 0.265, 0.026), boot, hide, "B")
		add("Toe" .. side, shin, V(g * 0.91, 0.384, 0.95), sole * F(0, 0.232, -0.204) * r(-7, 0, 0), boot, hide, "B")
		add("Outsole", shin, V(g * 0.96, 0.176, 1.023), sole * F(0, 0.089, -0.208), black, hide, "B")
		if eng or merc or labor then
			add(
				"Pad",
				shin,
				V(g * 0.75, 0.49, 0.23),
				F(knee) * F(0, 0, -0.208),
				if merc then silver else boot,
				hide,
				"B"
			)
		elseif doc or trader or boss then
			add(
				"Duster skirt",
				thigh,
				V(0.51, if boss then 1.55 else 1.24, 0.824),
				a * F(0.18 * s, 0.23, 0.23) * r(-10, 0, s * 3),
				coat,
				fabric,
				"B"
			)
		end
	end
	local chest = add(
		"Chest",
		hips,
		V(1.46 * width, 1.21, 0.849 * width),
		F(0, 3.676, 0.014) * r(-4, 0, 0),
		coat,
		fabric,
		"B",
		V(0, 2.745, 0.03)
	)
	add("Waist", chest, V(waist, 1.39, 0.783 * width), F(0, 3.084, 0.021), shadow, fabric, "B")
	add("Fitted tunic", chest, V(waist * 0.93, 1.24, 0.489 * width), F(0, 3.185, -0.183), coat, fabric, "B")
	add("Yoke", chest, V(1.68 * width, 0.637, 0.738 * width), F(0, 3.947, 0.055), coat, fabric, "B")
	add("Neck", chest, V(if woman then 0.42 else 0.52, 0.7, 0.454), F(0, 4.323, -0.022), skin, matte, "B")
	add("Belt", hips, V(waist + 0.154, 0.356, 0.864 * width), F(0, 2.711, 0.006), boot, hide, "B")
	add("Keeper", hips, V(0.34, 0.201, 0.071), F(0, 2.717, -0.433 * width), brass, steel)
	add("Tab", hips, V(0.183, 0.093, 0.06), F(0, 2.718, -0.478 * width), russet, hide)
	local pouch = F(if doc then -0.51 else 0.52, 2.612, -0.316 * width) * r(1, if doc then 19 else -19, 3)
	add("Case", hips, V(0.362, 0.445, 0.243), pouch, russet, hide)
	add("Case flap", hips, V(0.394, 0.241, 0.134), pouch * F(0, 0.097, -0.093), tan, hide, "B")
	add("Case snap", hips, V(0.048, 0.084, 0.084), pouch * F(0, 0.041, -0.16) * forward, brass, steel, "C")
	for _, s in { -1, 1 } do
		local panel = if woman then V(0.834, 0.837, 0.486) else V(0.918 * width, 0.765, 0.375 * width)
		local y = if woman then 3.642 else 3.713
		add(
			"Jacket panel",
			chest,
			panel,
			F(0.235 * width * s, y, -0.233 * width) * r(-4, 11 * s, if woman then -s * 17 else -s * 9),
			coat,
			fabric,
			"B"
		)
		add(
			"Turned lapel",
			chest,
			V(0.205, 0.718, 0.132),
			F(0.224 * s, 3.827, -0.421 * width) * r(-8, 0, -s * 28),
			if labor then bone else shadow,
			fabric,
			"B"
		)
	end
	-- Bridge the shaped side panels with one buttoned front and a rolled hem.
	add("Jacket front",chest,V(0.69*width,1.175,0.226),F(0,3.453,-0.34*width)*r(4,0,0),coat,fabric,"B")
	for j=1,4 do
		add("Snap",chest,V(.045,.044,.044),F(0,2.885+j*.183,-(.418+.019*j)*width)*forward,brass,steel,"C")
	end
	local neck = F(0, 4.105, -0.053) * r(7, 0, if eng or trader then 8 else -6)
	add("Neckerchief", chest, V(1.054, 0.323, 0.873), neck, trim, fabric, "B")
	add(
		"Fold",
		chest,
		V(0.904, 0.25, 0.83),
		neck * F(0.013, 0.087, -0.039) * r(4, 0, 7),
		trim:Lerp(bone, 0.17),
		fabric,
		"B"
	)
	add("Knot", chest, V(0.259, 0.396, 0.213), neck * F(-0.147, -0.125, -0.393) * r(8, 0, 32), trim, fabric, "B")

	-- Different carriage for each job. The physician has a hand turned in,
	-- the officer stands square, the scout reaches for his field glasses.
	for _, s in { -1, 1 } do
		local side = if s < 0 then "L" else "R"
		local reach = if driver and s == -1
			then 0.555
			elseif doc and s == -1 then 0.49
			elseif scout and s == 1 then 0.63
			elseif eng and s == 1 then 0.41
			elseif trader and s == -1 then 0.49
			elseif boss then 0.082
			else 0.241
		local angle = if reach > 0.35 then 0.243 else 0.011
		local shoulder = V(s * 0.799 * width, 3.953, 0.019)
		local elbow = V(s * (0.962 * width + angle * 0.44), 3.251, 0.054 - reach * 0.23)
		local wrist = V(s * (0.981 * width - angle), 2.541 + reach * reach * 0.84, -0.049 - reach)
		local a, b = boneFrame(shoulder, elbow), boneFrame(elbow, wrist)
		local w = if woman then 0.421 else 0.482 * width
		local bare = eng or labor or scout
		local glove = driver or merc or boss or eng or labor
		local hand = if glove then boot else skin
		local hm = if glove then hide else matte
		local upper = add("Arm" .. side, chest, V(w, 1.064, w * 1.12), a, coat, fabric, "B", shoulder)
		local lower = add(
			"Elbow" .. side,
			upper,
			V(w * 0.899, 0.977, w * 0.96),
			b * F(0, 0.032, 0),
			if bare then skin else coat,
			if bare then matte else fabric,
			"B",
			elbow
		)
		add(
			"Sleeve cap",
			upper,
			V(w * 1.24, 0.574, w * 1.29),
			F(shoulder) * r(0, 0, -12 * s),
			if merc then silver else coat,
			if merc then steel else fabric,
			"B"
		)
		add(
			"Sleeve",
			upper,
			V(0.156, w * 1.034, w * 1.034),
			a * F(0, -0.261, 0) * vert,
			if bare then shadow else trim,
			fabric,
			"C"
		)
		add(
			"Elbow seam",
			lower,
			V(w * 0.817, 0.437, w * 0.875),
			F(elbow),
			if bare then skin else coat,
			if bare then matte else fabric,
			"B"
		)
		add(
			"Cuff",
			lower,
			V(0.187, w * 0.866, w * 0.866),
			b * F(0, -0.235, 0) * vert,
			if eng then trim else russet,
			hide,
			"C"
		)
		local palm = F(wrist) * b.Rotation * r(0, -s * 13, -s * 5)
		add("Hand", lower, V(0.238, 0.38, 0.346), palm * F(0, -0.074, 0), hand, hm, "B")
		add(
			"Thumb",
			lower,
			V(0.13, 0.243, 0.149),
			palm * F(-0.087 * s, -0.091, -0.127) * r(12, 0, s * 14),
			hand,
			hm,
			"B"
		)
		for j = -1, 1 do
			add(
				"Fingers",
				lower,
				V(0.13, 0.222 - 0.032 * j, 0.128),
				palm * F(-0.036 * s, -0.229 + 0.019 * j, 0.096 * j) * r(-8, 0, -s * 22),
				hand,
				hm,
				"B"
			)
		end
	end

	-- The skull stays a single queryable motorized part. A lower jaw,
	-- nose, inset eyes and hairline are all welded directly to it.
	local tilt = if doc then -5 elseif trader then 6 elseif driver then 4 elseif scout then -4 else 0
	local turn = if doc then 4 elseif eng then -7 elseif merc then 3 elseif trader then -4 elseif driver then 8 else -2
	local face = F(0, 4.848, -0.062) * r(if boss or driver then 4 elseif doc then -3 else 0, turn, tilt)
	local head = add(
		"Head",
		chest,
		V(if woman then 0.848 else 0.899, 1.014, 0.922),
		face * F(0, 0.054, 0.021),
		skin,
		matte,
		"B",
		V(0, 4.349, -0.052)
	)
	local jaw = if woman then 0.655 elseif scout then 0.69 elseif boss then 0.773 else 0.755
	add("Jaw", head, V(jaw, 0.657, 0.736), face * F(0, -0.167, -0.078), skin, matte, "B")
	add("Bridge", head, V(0.125, 0.262, 0.149), face * F(0, -0.039, -0.429) * r(20, 0, 0), skin, matte, "B")
	add("Nose", head, V(if woman then 0.143 else 0.177, 0.104, 0.155), face * F(0, -0.111, -0.475), skin, matte, "B")
	local lips = skin:Lerp(C("72352E"), if woman then 0.71 else 0.55)
	add("Lower lip", head, V(0.182, 0.06, 0.071), face * F(0, -0.276, -0.416), lips, matte, "B")
	add(
		"Expression",
		head,
		V(0.249, 0.033, 0.053),
		face * F(0, -0.248, -0.436) * r(0, 0, if doc or trader then 5 elseif merc then -5 else -2),
		boot,
		matte,
		"B"
	)
	local hairLight = hair:Lerp(tan, 0.24)
	local iris = if eng or boss then sea elseif merc then coal else C("643A25")
	local stern = merc or boss or driver
	add("Hair", head, V(0.92, 0.568, 0.957), face * F(0, 0.312, 0.059), hair, fabric, "B")
	add("Nape", head, V(0.842, 0.763, 0.619), face * F(0, 0.046, 0.219), hair, fabric, "B")
	for _, s in { -1, 1 } do
		local ear = face * F(s * 0.424, -0.037, 0.019)
		add("Ear", head, V(0.161, 0.259, 0.149), ear, skin, matte, "B")
		add("Concha", head, V(0.075, 0.148, 0.096), ear * F(s * 0.042, 0, -0.034), skin:Lerp(boot, 0.22), matte, "B")
		if woman then
			add("Earring", head, V(0.073, 0.111, 0.067), ear * F(0.023 * s, -0.129, -0.032), brass, steel, "B")
		end
		local eye = face * F(0.168 * s, 0.018, -0.406) * r(0, -s * 23, if stern then s * 4 else -s * 3)
		add("Eye", head, V(0.195, if woman then 0.088 else 0.079, 0.071), eye, bone, matte, "B")
		add("Iris", head, V(0.094, 0.099, 0.047), eye * F(-s * 0.009, 0.004, -0.028), iris, matte, "B")
		add("Pupil", head, V(0.058, 0.072, 0.035), eye * F(-s * 0.009, 0.01, -0.047), black, matte, "B")
		add("Catchlight", head, V(0.025, 0.026, 0.022), eye * F(-0.019, 0.026, -0.063), bone, matte, "B")
		add("Upper lid", head, V(0.191, 0.034, 0.057), eye * F(0, 0.043, -0.013), hair, matte, "B")
		add(
			"Brow",
			head,
			V(0.234, if woman then 0.051 else 0.07, 0.071),
			eye
				* F(0.008 * s, 0.118 + (if trader and s < 0 then 0.039 else 0), 0.011)
				* r(0, 0, if stern then s * 11 else -s * 8),
			hair,
			fabric,
			"B"
		)
		add(
			"Temple",
			head,
			V(0.138, 0.464, 0.346),
			face * F(s * 0.401, 0.152, -0.044) * r(-27, 0, 0),
			hair,
			fabric,
			"B"
		)
		if woman then
			local length = if doc then 0.592 elseif eng then 0.755 else 0.492
			add(
				"Loose curl",
				head,
				V(0.142, length, 0.178),
				face * F(0.377 * s, 0.087, -0.221) * r(-14, 0, -6 * s),
				hair,
				fabric,
				"B"
			)
			add(
				"Swept fringe",
				head,
				V(0.512, 0.219, 0.28),
				face * F(0.182 * s, 0.316, -0.259) * r(-9, -22 * s, -22),
				hairLight,
				fabric,
				"B"
			)
		elseif boss or trader or labor then
			add(
				"Whiskers",
				head,
				V(0.26, 0.116, 0.098),
				face * F(0.101 * s, -0.204, -0.43) * r(0, -s * 16, -s * 12),
				hair,
				fabric,
				"B"
			)
			add(
				"Jawline",
				head,
				V(0.195, 0.467, 0.356),
				face * F(0.298 * s, -0.214, -0.164) * r(34, 0, -s * 18),
				if boss then hairLight else hair,
				fabric,
				"B"
			)
		end
	end
	if trader or labor or boss then
		add(
			"Chin",
			head,
			V(jaw * 0.801, if trader then 0.377 else 0.26, 0.498),
			face * F(0, -0.401, -0.17) * r(11, 0, 0),
			hair,
			fabric,
			"B"
		)
		add("Goatee", head, V(0.297, 0.23, 0.164), face * F(0, -0.393, -0.352), hairLight, fabric, "B")
	end
	local function pin(on: BasePart, at: CFrame, diameter: number)
		add("Medallion", on, V(0.079, diameter, diameter), at * forward, brass, steel, "C")
		add("Inlay", on, V(diameter * 0.434, diameter * 0.434, 0.042), at * F(0, 0, -0.039) * r(0, 0, 45), bone, steel)
	end
	local function goggles(at: CFrame)
		add("Goggle bridge", head, V(0.221, 0.072, 0.09), at, boot, hide)
		for _, s in { -1, 1 } do
			local lens = at * F(s * 0.188, 0, 0.017) * r(0, -12 * s, 0)
			add("Rim", head, V(0.157, 0.334, 0.334), lens * forward, boot, hide, "C")
			add(
				"Lens",
				head,
				V(0.068, 0.257, 0.257),
				lens * F(0, 0, -0.069) * forward,
				if eng then sea else brass,
				steel,
				"C"
			)
			add("Glint", head, V(0.086, 0.039, 0.034), lens * F(-0.034, 0.054, -0.107) * r(0, 0, 28), bone, matte, "B")
		end
	end
	local function pack(c: Color3)
		add("Pack", chest, V(1.044, 1.183, 0.511), F(0, 3.594, 0.568), c, hide)
		add("Flap", chest, V(1.147, 0.518, 0.243), F(0, 3.911, 0.779), c, hide, "B")
		for _, s in { -1, 1 } do
			add(
				"Harness",
				chest,
				V(0.151, 1.384, 0.132),
				F(0.463 * s, 3.624, -0.427 * width) * r(-1, 0, -s * 8),
				boot,
				hide,
				"B"
			)
			add("Back strap", chest, V(0.129, 1.179, 0.094), F(0.351 * s, 3.589, 0.829), boot, hide)
		end
	end
	if boss or trader then
		local hat = face * F(0, 0.351, 0.013) * r(if trader then 5 else -6, 0, if trader then -6 else 2)
		local dye = if trader then russet else black
		add("Brim", head, V(1.633, 0.102, 1.555), hat, dye, hide, "B")
		add("Crown", head, V(0.384, 1.04, 1.04), hat * F(0, 0.211, 0) * vert, dye, hide, "C")
		add("Hatband", head, V(0.11, 1.067, 1.067), hat * F(0, 0.115, 0) * vert, trim, fabric, "C")
		for _, s in { -1, 1 } do
			add("Crown fold", head, V(0.436, 0.268, 0.929), hat * F(0.197 * s, 0.341, 0), dye, hide, "B")
			add(
				"Turned brim",
				head,
				V(0.442, 0.093, 0.986),
				hat * F(0.655 * s, 0.066, 0) * r(0, 0, 23 * s),
				dye,
				hide,
				"B"
			)
		end
		pin(head, hat * F(0, 0.164, -0.538), 0.183)
		if boss then
			pin(chest, F(-0.418, 3.75, -0.477), 0.209)
			for i = 1, 3 do
				add(
					"Button",
					chest,
					V(0.063, 0.093, 0.093),
					F(0, 3.751 - 0.238 * i, -0.427) * forward,
					brass,
					steel,
					"C"
				)
			end
		else
			pack(russet)
			add("Bedroll", chest, V(1.51, 0.492, 0.492), F(0, 4.242, 0.659), tan, fabric, "C")
			for _, s in { -1, 1 } do
				add("Roll strap", chest, V(0.148, 0.511, 0.511), F(s * 0.423, 4.242, 0.659), boot, hide, "C")
			end
		end
	elseif doc then
		add("Chignon", head, V(0.584, 0.61, 0.52), face * F(0.06, 0.079, 0.519), hair, fabric, "B")
		add("Beret", head, V(1.193, 0.498, 1.129), face * F(0, 0.456, 0.038) * r(-6, 1, 14), trim, fabric, "B")
		add("Beret rim", head, V(0.107, 0.984, 0.984), face * F(0, 0.331, 0) * r(0, 0, 96), trim, fabric, "C")
		pin(head, face * F(0.169, 0.437, -0.477), 0.205)
		pack(sea)
		for i = 0, 2 do
			add("Clinic seal", chest, V(0.065, 0.329, 0.042), F(-0.298, 3.606, -0.494) * r(0, 0, 60 * i), trim, fabric)
			add("Kit seal", chest, V(0.119, 0.52, 0.053), F(0, 3.562, 0.846) * r(0, 0, 60 * i), bone, fabric)
		end
	elseif driver then
		add("Aviator cap", head, V(1.019, 0.698, 1.081), face * F(0, 0.341, 0.064), boot, hide, "B")
		add("Braid tie", head, V(0.363, 0.381, 0.291), face * F(0, 0.049, 0.497), trim, fabric, "B")
		for j = 1, 5 do
			add(
				"Plait",
				head,
				V(0.299 - 0.018 * j, 0.344, 0.27),
				face * F(0.057 * (-1) ^ j, 0.119 - j * 0.163, 0.521 + 0.052 * j) * r(-14, 0, 31 * (-1) ^ j),
				hair,
				fabric,
				"B"
			)
		end
		for _, s in { -1, 1 } do
			add("Ear pad", head, V(0.173, 0.394, 0.395), face * F(s * 0.473, 0.028, 0.063), russet, hide, "B")
			add("Stud", head, V(0.066, 0.207, 0.207), face * F(s * 0.547, 0.021, 0.054), brass, steel, "C")
			add(
				"Shearling",
				chest,
				V(0.289, 0.719, 0.234),
				F(0.403 * s, 3.925, -0.311) * r(-5, 0, -s * 35),
				bone,
				fabric,
				"B"
			)
		end
		goggles(face * F(0, 0.386, -0.455) * r(2, 0, -6))
	elseif eng or labor then
		add("Hard hat", head, V(1.104, 0.682, 1.152), face * F(0, 0.394, 0.036), trim, matte, "B")
		add("Peak", head, V(1.189, 0.117, 1.342), face * F(0, 0.309, -0.065), trim, matte, "B")
		add("Crest", head, V(0.133, 0.189, 0.963), face * F(0, 0.629, 0.038), trim, matte, "B")
		if eng then
			goggles(face * F(0, 0.465, -0.532))
			add("Ponytail", head, V(0.407, 0.892, 0.426), face * F(0, -0.036, 0.558) * r(-24, 0, 0), hair, fabric, "B")
			pack(shadow)
			for i = -1, 1 do
				add("Conduit", chest, V(0.146, 0.811, 0.146), F(i * 0.207, 3.497, 0.907), brass, steel, "B")
			end
		else
			for _, s in { -1, 1 } do
				add(
					"Safety tape",
					chest,
					V(0.154, 1.301, 0.129),
					F(0.407 * s, 3.616, -0.389) * r(0, 0, -s * 11),
					bone,
					fabric,
					"B"
				)
			end
		end
	elseif scout then
		add("Cowl", head, V(1.129, 1.191, 0.993), face * F(0, 0.099, 0.173), shadow, fabric, "B")
		add("Hood peak", head, V(1.161, 0.377, 1.132), face * F(0, 0.441, 0.009) * r(-7, 0, -5), coat, fabric, "B")
		for _, s in { -1, 1 } do
			add(
				"Hood fold",
				head,
				V(0.196, 0.897, 0.522),
				face * F(s * 0.44, 0.01, -0.052) * r(-18, 0, 0),
				coat,
				fabric,
				"B"
			)
			add(
				"Field glasses",
				chest,
				V(0.517, 0.239, 0.239),
				F(0.156 * s, 3.218, -0.511) * r(0, 0, 84),
				black,
				hide,
				"C"
			)
			add("Lens", chest, V(0.083, 0.258, 0.258), F(0.156 * s + 0.027, 3.464, -0.511) * vert, brass, steel, "C")
		end
		add("Hinge", chest, V(0.179, 0.25, 0.1), F(0, 3.24, -0.508), coal, steel)
	else
		add("Ridge", head, V(0.672, 0.314, 0.941), face * F(0, 0.477, 0.033), hair, fabric, "B")
		add("Headwrap", head, V(0.177, 0.971, 0.971), face * F(0, 0.281, 0.014) * r(0, 0, 93), trim, fabric, "C")
		pack(boot)
		add("Chest guard",chest,V(1.54,0.876,0.27),F(0,3.59,-.414),shadow,steel,"B")
		add("Center ridge",chest,V(.237,.924,.112),F(0,3.59,-.526),silver,steel,"B")
		for _, s in { -1, 1 } do
			add(
				"Breastplate",
				chest,
				V(1.005, 0.752, 0.264),
				F(s * 0.299, 3.631, -0.429) * r(-3, 13 * s, -9 * s),
				shadow,
				steel,
				"B"
			)
			add("Rivet", chest, V(0.079, 0.098, 0.098), F(s * 0.327, 3.709, -0.578) * forward, brass, steel, "C")
		end
	end
end

return Residents
