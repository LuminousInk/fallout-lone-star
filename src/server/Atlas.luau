--!strict
-- One set of castings for the recovered shell and both avatar skeletons.
-- Local coordinates face -Z. The avatar adapter fits each section to its
-- articulated anchor. The display adapter uses the same sections at rest.
local Atlas = {}
local cf, v, hex = CFrame.new, Vector3.new, Color3.fromHex
local function tilt(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end
local vertical, forward = tilt(0, 0, 90), tilt(0, 90, 0)
local M = Enum.Material
local metal, weathered, rubber = M.Metal, M.CorrodedMetal, M.Rubber
local dusk, iron, black, chrome = hex("353939"), hex("525856"), hex("141B1C"), hex("A0A79B")
local brass, cream, green = hex("CA8843"), hex("E5C68C"), hex("385856")
local colors = { hex("9C5941"), hex("456360"), hex("255456"), hex("204549") }
local lights = { hex("373D39"), hex("FF9A35"), hex("F8D17C"), hex("64F5DD") }
local function finish(tier: number): (Color3, Enum.Material, Color3, Enum.Material)
	return colors[tier + 1],
		if tier == 0 then weathered else metal,
		lights[tier + 1],
		if tier == 0 then metal else M.Neon
end
export type Shape = (string, Vector3, CFrame, Color3, Enum.Material, string?) -> BasePart

function Atlas.head(add: Shape, tier: number)
	local color, mat, light, signal = finish(tier)
	add("Helmet dome", v(1.24, 1.23, 1.2), cf(0, 0.08, 0.04), color, mat, "b")
	add("Neck gasket", v(0.32, 1.07, 1.07), cf(0, -0.44, 0.03) * vertical, black, rubber, "c")
	add("Brow guard", v(1.03, 0.18, 0.57), cf(0, 0.29, -0.36) * tilt(8, 0, 0), iron, metal)
	add("Crown seam", v(0.16, 0.18, 0.69), cf(0, 0.59, 0.04) * tilt(-4, 0, 0), brass, weathered)
	add("Visor seal", v(1.09, 0.37, 0.38), cf(0, 0.065, -0.43) * tilt(10, 0, 0), black, rubber)
	add("Amber optic", v(0.84, 0.15, 0.105), cf(0, 0.05, -0.62) * tilt(10, 0, 0), light, signal)
	add("Bridge", v(0.09, 0.21, 0.095), cf(0, 0.05, -0.64) * tilt(10, 0, 0), dusk, metal)
	add("Lower shell", v(0.91, 0.55, 0.74), cf(0, -0.25, -0.32) * tilt(-12, 0, 0), iron, metal, "b")
	add("Intake", v(0.41, 0.34, 0.18), cf(0, -0.254, -0.64) * tilt(-9, 0, 0), black, metal)
	for j = -1, 1 do
		add("Grille", v(0.36, 0.038, 0.05), cf(0, -0.256 + j * 0.086, -0.74 - j * 0.014), chrome, metal)
	end
	for _, s in { -1, 1 } do
		add("Hinge", v(0.23, 0.55, 0.55), cf(s * 0.56, 0.048, 0.026), dusk, metal, "c")
		add("Ear cap", v(0.09, 0.34, 0.34), cf(s * 0.687, 0.048, 0.026), brass, weathered, "c")
		add("Jaw", v(0.24, 0.45, 0.36), cf(0.38 * s, -0.245, -0.393) * tilt(-7, -12 * s, -23 * s), color, mat)
		add("Valve", v(0.18, 0.23, 0.23), cf(0.32 * s, -0.27, -0.608) * tilt(0, 90 - 17 * s, 0), brass, metal, "c")
		add("Hose", v(0.57, 0.143, 0.143), cf(0.55 * s, -0.37, -0.363) * tilt(-18, 90 - 31 * s, 0), black, rubber, "c")
	end
end

function Atlas.chest(add: Shape, tier: number)
	local color, mat, light, signal = finish(tier)
	add("Liner", v(1.71, 1.62, 1.11), cf(), dusk, rubber, "b")
	add("Cuirass", v(2.2, 1.21, 1.64), cf(0, 0.208, 0.045), color, mat, "b")
	add("Collar rim", v(0.2, 1.59, 1.59), cf(0, 0.615, 0.084) * vertical, brass, weathered, "c")
	add("Collar", v(0.22, 1.44, 1.44), cf(0, 0.707, 0.084) * vertical, iron, metal, "c")
	for j = 0, 2 do
		add(
			"Abdominal rib",
			v(1.52 + j * 0.068, 0.24, 1.18),
			cf(0, -0.653 + j * 0.174, -0.03) * tilt(-9, 0, 0),
			if j == 2 then color else iron,
			metal
		)
	end
	for _, s in { -1, 1 } do
		add("Breastplate", v(0.91, 0.61, 0.39), cf(0.468 * s, 0.247, -0.576) * tilt(-9, 21 * s, 9 * s), color, mat)
		add("Trim seam", v(0.79, 0.09, 0.087), cf(0.512 * s, 0.423, -0.755) * tilt(-9, 21 * s, 9 * s), brass, metal)
		add("Locking pin", v(0.098, 0.12, 0.12), cf(0.75 * s, 0.18, -0.702) * forward, chrome, metal, "c")
		add("Hip strut", v(0.81, 0.184, 0.184), cf(0.788 * s, -0.404, 0.15) * tilt(0, 0, 90 - s * 9), brass, metal, "c")
		add("Reservoir", v(1.38, 0.43, 0.43), cf(0.707 * s, 0.13, 0.687) * vertical, color, mat, "c")
		for j = -1, 1, 2 do
			add("Clamp", v(0.11, 0.456, 0.456), cf(0.707 * s, 0.13 + 0.42 * j, 0.687) * vertical, brass, metal, "c")
		end
	end
	add("Power case", v(1.12, 1.53, 0.67), cf(0, 0.06, 0.76), green, weathered)
	for j = 0, 4 do
		add("Radiator", v(0.901, 0.089, 0.13), cf(0, -0.23 + j * 0.2, 1.116) * tilt(12, 0, 0), iron, metal)
	end
	for j = 1, tier do
		add("Charge", v(0.209, 0.088, 0.124), cf(0.308 * (j - 2), -0.486, 1.116), light, signal)
	end
	add("Roundel", v(0.206, 0.66, 0.66), cf(0, 0.015, -0.801) * forward, dusk, metal, "c")
	add("Bezel", v(0.114, 0.526, 0.526), cf(0, 0.015, -0.924) * forward, brass, metal, "c")
	add("Dial", v(0.05, 0.388, 0.388), cf(0, 0.015, -0.992) * forward, black, metal, "c")
	for j = -1, 1 do
		add(
			"Gauge",
			v(0.047, 0.243, 0.036),
			cf(0.098 * j, 0.015, -1.024),
			if tier > j + 1 then light else iron,
			if tier > j + 1 then signal else metal
		)
	end
end

function Atlas.waist(add: Shape, tier: number)
	local color, mat = finish(tier)
	add("Girdle", v(1.74, 0.535, 1.25), cf(), black, rubber)
	add("Skirt", v(0.84, 0.51, 0.23), cf(0, -0.052, -0.644) * tilt(11, 0, 0), color, mat)
	add("Lock", v(0.56, 0.232, 0.13), cf(0, 0.065, -0.79), brass, metal)
	for _, s in { -1, 1 } do
		add("Hip plate", v(0.53, 0.53, 1.18), cf(s * 0.735, -0.051, 0.021) * tilt(0, 0, 9 * s), color, mat)
		add("Hip pivot", v(0.14, 0.42, 0.42), cf(s * 0.978, 0, 0), iron, metal, "c")
	end
end

function Atlas.limb(add: Shape, tier: number, arm: boolean, index: number, s: number)
	local color, mat, light, signal = finish(tier)
	if index == 1 and arm then
		add("Sleeve", v(1.14, 0.786, 0.786), cf(0, -0.065, 0) * vertical, iron, metal, "c")
		add("Pauldron", v(1.346, 1.167, 1.429), cf(0.078 * s, 0.221, 0), color, mat, "b")
		add(
			"Shoulder rail",
			v(0.165, 1.31, 1.31),
			cf(0.087 * s, 0.082, 0) * tilt(0, 0, 90 - 14 * s),
			brass,
			weathered,
			"c"
		)
		add("Shoulder hinge", v(0.3, 0.784, 0.784), cf(0.591 * s, 0.184, 0.03) * tilt(0, 0, -19 * s), iron, metal, "c")
		add("Shoulder shield", v(0.16, 0.558, 0.558), cf(0.745 * s, 0.14, 0.03) * tilt(0, 0, -19 * s), color, mat, "c")
		add("Pilot", v(0.133, 0.287, 0.287), cf(0.105 * s, 0.345, -0.65) * forward, black, metal, "c")
		add("Lamp", v(0.082, 0.202, 0.202), cf(0.105 * s, 0.345, -0.736) * forward, light, signal, "c")
		for j = 1, tier do
			add(
				"Rank",
				v(0.072, 0.062, 0.33),
				cf(0.851 * s, 0.122 + 0.103 * (j - 2), 0.03) * tilt(0, 0, -19 * s),
				cream,
				metal
			)
		end
	elseif index == 1 then
		add("Thigh", v(1.174, 0.848, 0.848), cf() * vertical, dusk, rubber, "c")
		add("Thigh shell", v(0.853, 1.079, 0.732), cf(0.014 * s, -0.02, -0.14) * tilt(-5, 0, 0), color, mat, "b")
		add("Thigh plate", v(0.615, 0.69, 0.215), cf(0.04 * s, 0.043, -0.423) * tilt(-7, 3 * s, 0), color, mat)
		add("Thigh pin", v(0.764, 0.152, 0.152), cf(0.44 * s, 0.055, 0.028) * vertical, brass, metal, "c")
	elseif index == 2 then
		add("Joint", v(0.89, 0.594, 0.63), cf(0, 0.414, 0.014), black, rubber, "b")
		add("Inner strut", v(1.13, 0.694, 0.694), cf() * vertical, iron, metal, "c")
		add("Casing", v(0.72, 0.876, 0.876), cf(0, -0.068, 0) * vertical, color, mat, "c")
		add("Edge", v(0.106, 0.923, 0.923), cf(0, -0.39, 0) * vertical, brass, weathered, "c")
		add("Ram", v(0.544, 0.152, 0.152), cf(s * 0.439, -0.048, 0.04) * vertical, chrome, metal, "c")
		add("Front plate", v(0.608, 0.715, 0.251), cf(0, -0.091, -0.399) * tilt(4, 0, 0), color, mat)
		if not arm then
			add("Knee", v(0.719, 0.537, 0.484), cf(0, 0.371, -0.404), iron, metal, "b")
			add("Knee band", v(0.42, 0.111, 0.06), cf(0, 0.364, -0.637), brass, metal)
		elseif tier >= 2 then
			add("Remote", v(0.486, 0.402, 0.095), cf(0, -0.086, -0.551), dusk, metal)
			add("Remote reading", v(0.36, 0.144, 0.05), cf(0, -0.052, -0.614), light, signal)
		end
	elseif arm then
		add("Glove", v(0.768, 0.612, 0.793), cf(), black, rubber, "b")
		add("Knuckles", v(0.21, 0.37, 0.665), cf(s * 0.292, 0, -0.042) * tilt(0, 0, -11 * s), iron, metal)
		add("Thumb", v(0.248, 0.443, 0.324), cf(-s * 0.171, 0.061, -0.33) * tilt(9, 0, 21 * s), dusk, rubber, "b")
	else
		add("Heel", v(0.879, 0.46, 1.126), cf(0, 0.061, -0.004), iron, metal)
		add("Toe", v(0.922, 0.566, 0.935), cf(0, 0.02, -0.47), color, mat, "b")
		add("Tread", v(0.944, 0.157, 1.424), cf(0, -0.179, -0.188), black, rubber)
		add("Toe cap", v(0.761, 0.184, 0.27), cf(0, -0.026, -0.74) * tilt(-12, 0, 0), iron, metal)
	end
end

-- The inactive dial and empty visor of the salvage model remain dark.
function Atlas.display(model: Model)
	local origin = assert(model.PrimaryPart).CFrame
	local scale = 1.409
	local function mount(x: number, y: number, z: number, roll: number?): Shape
		local joint = origin * cf(v(x, y, z) * scale) * tilt(0, 0, roll or 0)
		return function(name, size, pose, color, material, shape)
			local piece = Instance.new("Part")
			if shape == "b" then
				local mesh = Instance.new("SpecialMesh")
				mesh.MeshType = Enum.MeshType.Sphere
				mesh.Parent = piece
			elseif shape == "c" then
				piece.Shape = Enum.PartType.Cylinder
			end
			piece.Name = name
			piece.CFrame = joint * (pose.Rotation + pose.Position * scale)
			piece.Size = size * scale
			piece.Color = color
			piece.Material = material
			piece.Anchored = true
			piece.CanTouch = false
			piece.CanQuery = false
			piece.CanCollide = false
			piece.CastShadow = size.Magnitude > 0.68
			piece.Parent = model
			return piece
		end
	end
	Atlas.head(mount(0, 4.94, -0.033, -4), 0)
	Atlas.chest(mount(0, 3.57, 0), 0)
	Atlas.waist(mount(0, 2.626, 0), 0)
	for _, s in { -1, 1 } do
		for i = 1, 3 do
			Atlas.limb(
				mount(
					s * ({ 1.55, 1.61, 1.56 })[i],
					({ 3.65, 2.665, 1.999 })[i],
					-0.06 * i,
					if i == 1 then s * 6 else -s * 4
				),
				0,
				true,
				i,
				s
			)
			Atlas.limb(mount(s * (0.438 + i * 0.058), ({ 1.97, 1.056, 0.61 })[i], 0, s * 3), 0, false, i, s)
		end
	end
end
return Atlas
