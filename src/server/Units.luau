--!strict
-- All poses are authored in the same character space. Motors have an identity
-- rest frame at the anatomical pivot, so client animation is independent of size.
local Tags = game:GetService("CollectionService")
local Machines = require(script.Parent.IronMachines)
local Envoys = require(script.Parent.Envoys)
local Residents = require(script.Parent.Residents)
local Units = {}
local cf, vec, rgb = CFrame.new, Vector3.new, Color3.fromHex
local function rot(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end
local M = Enum.Material
local steel, iron, grit, leather = M.Metal, M.CorrodedMetal, M.Slate, M.Leather
local cloth, smooth, crystal, light = M.Fabric, M.SmoothPlastic, M.Marble, M.Neon
local ink, coal, hide, belt = rgb("1C2024"), rgb("363738"), rgb("4E3026"), rgb("88462C")
local tin, brass = rgb("79807E"), rgb("DEA34C")
local bone = rgb("FFEACB")

type Brute = { scale: number, bulk: number, skin: string, plates: string, glow: string }
local mutants: { [string]: Brute } = {
	Scrapper = { scale = 1.08, bulk = 1, skin = "879358", plates = "A44825", glow = "FFAA2C" },
	Runner = { scale = 1, bulk = 0.79, skin = "7D865A", plates = "75332E", glow = "FF5031" },
	Brute = { scale = 1.32, bulk = 1.14, skin = "657D44", plates = "5A6263", glow = "FFB336" },
	Wrecker = { scale = 1.29, bulk = 1.08, skin = "8C904D", plates = "D58524", glow = "FF722A" },
	Howler = { scale = 1.14, bulk = 0.93, skin = "67774D", plates = "78415D", glow = "FF89BE" },
	Spitter = { scale = 1.05, bulk = 0.91, skin = "60664C", plates = "39756E", glow = "BFFF41" },
	["Iron Chief"] = { scale = 1.45, bulk = 1.08, skin = "787C40", plates = "9C2523", glow = "FFC047" },
	Colossus = { scale = 1.92, bulk = 1.18, skin = "4E6034", plates = "9A4836", glow = "FF5722" },
}
type Outfit = { coat: string, band: string, skin: string, hair: string, height: number, cut: string? }
local town: { [string]: Outfit } = {
	Driver = { coat = "794B34", band = "337C82", skin = "BC7650", hair = "2F2324", height = 1.01 },
	Medic = { coat = "D4CAAF", band = "AB302A", skin = "AE6845", hair = "392523", height = 0.97 },
	Officer = { coat = "384D59", band = "C98635", skin = "915238", hair = "443938", height = 1.06 },
	Engineer = { coat = "37756E", band = "EE9B34", skin = "E7A674", hair = "773F2C", height = 1 },
	Scout = { coat = "687253", band = "C1512E", skin = "D28A5A", hair = "372927", height = 0.95 },
	Mercenary = { coat = "4B555D", band = "AD5635", skin = "905136", hair = "302C2D", height = 1.07 },
	Worker = { coat = "BD6729", band = "F7C958", skin = "B66D49", hair = "593A2D", height = 0.98 },
	Grower = { coat = "4c7457", band = "df854e", skin = "804730", hair = "2b2225", height = 0.94, cut = "Engineer" },
	Joiner = { coat = "8a4540", band = "e0af68", skin = "d8a07b", hair = "b9a696", height = 1.01, cut = "Trader" },
	Weaver = { coat = "584460", band = "d1af78", skin = "bc7856", hair = "443030", height = 0.96, cut = "Medic" },
	Surveyor = { coat = "365b62", band = "af5037", skin = "774028", hair = "372923", height = 1.05, cut = "Scout" },
	Courier = { coat = "485b75", band = "bb8241", skin = "e7a87d", hair = "783426", height = 0.99, cut = "Driver" },
	Mason = { coat = "81745d", band = "643729", skin = "bc764d", hair = "2d2621", height = 1.08, cut = "Worker" },
	Saddler = { coat = "794630", band = "70aca0", skin = "b7774f", hair = "48362b", height = 1.02, cut = "Driver" },
	Trader = { coat = "79443F", band = "3FB8AA", skin = "C08A6A", hair = "A89987", height = 1 },
}

type Builder = (string, BasePart, Vector3, CFrame, Color3, Enum.Material, string?, Vector3?) -> BasePart

local function rig(model: Model, root: Part, scale: number): Builder
	local origin = root.CFrame
	local function place(frame: CFrame) return origin * (frame.Rotation + frame.Position * scale) end
	return function(name, parent, size, at, color, mat, shape, joint)
		local p: BasePart
		if shape == "W" then
			p = Instance.new("WedgePart")
		else
			local body = Instance.new("Part")
			if shape == "C" then
				body.Shape = Enum.PartType.Cylinder
			elseif shape == "B" then
				-- A Ball part is drawn with equal radii even if Size stores three axes.
				local oval = Instance.new("SpecialMesh")
				oval.MeshType = Enum.MeshType.Sphere
				oval.Parent = body
			end
			p = body
		end
		p.Name = name
		p.Size = size * scale
		p.CFrame = place(at)
		p.Color = color
		-- Fabric on small meshes obscures uniform colors under grazing light.
		p.Material = if shape=="B" and mat==cloth then smooth else mat
		p.CanCollide = false
		p.CanTouch = false
		-- The skull remains one consistent hit region under hats and face art.
		p.CanQuery = parent.Name ~= "Head"
		p.CastShadow = size.Magnitude > 0.68 and mat ~= light
		p.Massless = true
		p.Parent = model
		if joint then
			local pivot = origin * cf(joint * scale)
			local motor = Instance.new("Motor6D")
			motor.Name = "Drive" .. name
			motor.C0 = parent.CFrame:ToObjectSpace(pivot)
			motor.C1 = p.CFrame:ToObjectSpace(pivot)
			motor.Part0 = parent
			motor.Part1 = p
			motor.Parent = parent
		else
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = parent
			weld.Part1 = p
			weld.Parent = p
		end
		return p
	end
end

-- Rust-spur boots, worn cloth at the knee and articulated hip and knee pivots.
local function lower(add: Builder, hips: BasePart, big: boolean, width: number, pants: Color3, pad: Color3)
	local girth = if big then 0.86 * width else 0.63
	local depth = if big then 1.03 else 0.74
	local offset = if big then 0.61 * width else 0.41
	for _, side in { -1, 1 } do
		local s = if side == -1 then "L" else "R"
		local x = side * offset
		local thigh = add(
			"Thigh" .. s,
			hips,
			vec(girth*1.1, 1.53, depth*1.08),
			cf(x, 1.82, 0.02) * rot(11, 0, side * 5),
			pants,
			cloth,
			"B",
			vec(x, 2.28, 0.1)
		)
		local shin = add(
			"Shin" .. s,
			thigh,
			vec(girth, 1.29, depth),
			cf(x * 1.09, 0.79, 0.01) * rot(-10, 0, 0),
			if big then hide else coal,
			leather,
			"B",
			vec(x, 1.28, -0.09)
		)
		add(
			"Toe" .. s,
			shin,
			vec(girth * 1.19, 0.56, depth * 1.5),
			cf(x * 1.09, 0.23, -0.14) * rot(0, -side * 7, 0),
			ink,
			leather, "B"
		)
		add("Gaiter", shin, vec(girth, 0.17, depth), cf(x * 1.09, 0.86, -0.008) * rot(-10, 0, 0), belt, leather, "B")
		add(
			"Knee",
			shin,
			vec(girth * 0.87, 0.61, 0.28),
			cf(x, 1.22, -depth * 0.47 - 0.07) * rot(-11, 0, 0),
			if side == 1 then pad else tin,
			iron, "B"
		)
		if big then
			add(
				"Spur",
				shin,
				vec(0.25, 0.72, 0.45),
				cf(x * 1.09 + side * girth * 0.44, 0.61, -0.35) * rot(-12, 0, side * 8),
				pad,
				steel,
				"W"
			)
		end
	end
end

local function residents(add: Builder, root: BasePart, name: string, outfit: Outfit)
	Residents.build(add, root, name, outfit)
end

local function badlands(add: Builder, root: BasePart, name: string, kind: Brute)
	local b, skin, armor, heat = kind.bulk, rgb(kind.skin), rgb(kind.plates), rgb(kind.glow)
	local giant, chief, breaker = name == "Colossus", name == "Iron Chief", name == "Wrecker"
	local run, bile, sound = name == "Runner", name == "Spitter", name == "Howler"
	local heavy = name == "Brute" or giant or breaker or chief
	local salt = if giant then rgb("C77C55") elseif sound then rgb("CEA7BC") else rgb("E7C295")
	local hips = add("Hips", root, vec(2.1 * b, 1.14, 1.46), cf(0, 2.47, 0.14), hide, leather, "B", vec(0, 0, 0))
	lower(add, hips, true, b, coal, armor)
	add("Girdle", hips, vec(2 * b, 0.29, 1.48), cf(0, 2.69, 0.11) * rot(0, 0, 5), ink, leather)
	add("Bridge", hips, vec(0.55, 0.39, 0.16), cf(0, 2.68, -0.68), brass, steel)
	add("Hip guard", hips, vec(0.72, 1.04, 0.19), cf(-0.67 * b, 2.22, -0.65) * rot(14, 0, -13), armor, iron)
	local chest = add(
		"Chest",
		hips,
		vec(2.85 * b, 1.85, 1.92),
		cf(0, 4, -0.1) * rot(-18, 0, 0),
		skin,
		grit,
		"B",
		vec(0, 2.71, 0)
	)
	add("Abdomen", chest, vec(2.02 * b, 1.81, 1.57), cf(0, 3.38, 0) * rot(-5, 0, 0), skin, grit, "B")
	add("Hump", chest, vec(2.11 * b, 1.85, 1.96), cf(0, 4.58, 0.33) * rot(-15, 0, 0), skin, grit, "B")
	add("Harness", chest, vec(1.9 * b, 0.4, 0.17), cf(0, 3.26, -0.76) * rot(0, 0, -8), hide, leather)
	add(
		"Bib",
		chest,
		vec(1.69 * b, 1.01, 0.38),
		cf(0.08, 4.15, -0.93) * rot(-17, 0, -7),
		if heavy then armor else hide,
		if heavy then iron else leather
	)
	add("Recess", chest, vec(1.08 * b, 0.27, 0.15), cf(0.08, 3.98, -1.09) * rot(-17, 0, -7), ink, steel)
	add("Coal heart", chest, vec(0.7 * b, 0.085, 0.12), cf(0.08, 3.98, -1.14) * rot(-17, 0, -7), heat, light)
	add("Crossbelt", chest, vec(0.37, 1.95, 0.15), cf(-0.92 * b, 4.05, -0.8) * rot(-15, -15, 23), belt, leather)
	-- The low, forward skull, orange eyes and split jaw establish a consistent
	-- read against the horizon, even before a role's silhouette comes into view.
	local neck = add(
		"Head",
		chest,
		vec(1.37, 1.3, 1.23),
		cf(0, 5.13, -0.92) * rot(-9, 0, 0),
		skin,
		grit,
		"B",
		vec(0, 4.94, -0.5)
	)
	add("Visor", neck, vec(1.30, 0.56, 0.64), cf(0, 5.2, -1.33), ink, grit, "B")
	add("Crown", neck, vec(1.11, 0.43, 0.9), cf(0, 5.56, -1.14) * rot(-9, 0, 6), armor, iron, "B")
	add("Mandible", neck, vec(1.37, 0.58, 0.91), cf(0, 4.72, -1.39) * rot(8, 0, 0), skin, grit, "B")
	add("Snarl", neck, vec(1.1, 0.26, 0.20), cf(0, 4.93, -1.71), ink, smooth, "B")
	for _, side in { -1, 1 } do
		local s = if side == -1 then "L" else "R"
		add(
			"Gaze",
			neck,
			vec(0.34, 0.125, 0.105),
			cf(side * 0.28, 5.19, -1.603) * rot(0, 0, side * 13),
			heat,
			light, "B"
		)
		add(
			"Brow",
			neck,
			vec(0.72, 0.18, 0.35),
			cf(side * 0.34, 5.385, -1.53) * rot(0, 0, side * 16),
			salt,
			crystal,
			"W"
		)
		add(
			"Salt tooth",
			neck,
			vec(0.19, 0.43, 0.23),
			cf(side * 0.4, 4.98, -1.8) * rot(0, 0, side * 10),
			bone,
			crystal,
			"W"
		)
		add(
			"Jaw clamp",
			neck,
			vec(0.23, 0.52, 0.49),
			cf(side * 0.602, 4.87, -1.33) * rot(16, 0, side * 9),
			armor,
			iron
		)
		add("Cheek", neck, vec(.43,.34,.38),cf(side*.446,5.01,-1.403)*rot(0,7*side,13*side),skin,grit,"B")
		add("Canine", neck, vec(.105,.16,.107),cf(side*.183,4.983,-1.79)*rot(0,0,side*12),bone,crystal,"B")
		local elbowX = side * 1.82 * b
		local shoulder = add(
			"Arm" .. s,
			chest,
			vec(1.04 * b, 1.63, 1.13),
			cf(side * 1.66 * b, 3.94, 0.015) * rot(-15, 0, side * 16),
			skin,
			grit,
			"B",
			vec(side * 1.4 * b, 4.52, -0.05)
		)
		local arm = add(
			"Elbow" .. s,
			shoulder,
			vec(1.1 * b, 1.91, 1.15),
			cf(elbowX, 2.78, -0.32) * rot(32, 0, -side * 5),
			skin,
			grit,
			"B",
			vec(elbowX, 3.35, 0.16)
		)
		add(
			"Band",
			shoulder,
			vec(1.01 * b, 0.28, 1.07),
			cf(side * 1.76 * b, 3.71, 0.11) * rot(-15, 0, side * 16),
			hide,
			leather, "B"
		)
		add("Deltoid",shoulder,vec(1.06*b,1.29,1),cf(side*1.61*b,4.09,-.126)*rot(-11,0,side*15),skin,grit,"B")
		local protected = side == -1 or heavy
		add(
			"Mantle",
			shoulder,
			vec(1.39 * b, 1.1, 1.63),
			cf(side * 1.62 * b, 4.59, -0.04) * rot(0, 0, -side * 17),
			if protected then armor else skin,
			if protected then iron else grit,
			"B"
		)
		if protected then
			add(
				"Cap",
				shoulder,
				vec(1.34 * b, 0.27, 1.41),
				cf(side * 1.65 * b, 4.93, -0.08) * rot(6, 0, -side * 17),
				armor,
				iron, "B"
			)
			add(
				"Rim",
				shoulder,
				vec(1.35 * b, 0.085, 1.46),
				cf(side * 1.65 * b, 4.85, -0.08) * rot(6, 0, -side * 17),
				if chief then brass else tin,
				steel, "B"
			)
			add("Bolt", shoulder, vec(0.15, 0.31, 0.31), cf(side * 2.27 * b, 4.45, 0), tin, steel, "C")
		end
		local extra = if breaker and side == 1 then 1.47 else 1
		add(
			"Cuff",
			arm,
			vec(1.11 * b * extra, 0.72 * extra, 1.1 * extra),
			cf(elbowX, 2.58, -0.43) * rot(32, 0, -side * 5),
			if side == -1 then tin else armor,
			iron, "B"
		)
		add(
			"Band",
			arm,
			vec(1.15 * b * extra, 0.16, 1.15 * extra),
			cf(elbowX, 2.45, -0.51) * rot(32, 0, -side * 5),
			hide,
			leather, "B"
		)
		add(
			"Fist",
			arm,
			vec(1.08 * b * extra, 0.87 * extra, 1.09 * extra),
			cf(side * 1.72 * b, 1.97, -0.9) * rot(30, 0, side * 8),
			if breaker then coal else skin,
			grit,
			"B"
		)
		add(
			"Knuckles",
			arm,
			vec(0.79 * b * extra, 0.36, 0.27),
			cf(side * 1.72 * b, 2.04, -1.34 * extra) * rot(26, 0, 0),
			salt,
			crystal, "B"
		)
		if protected and not sound then
			for n = 0, (if giant then 3 else 1) do
				local h = (if chief or giant then 1.41 elseif run then 1.57 else 0.86) - 0.13 * n
				add(
					"Salt spur",
					shoulder,
					vec(0.34, h, 0.44),
					cf(side * (1.55 + 0.28 * n) * b, 5.01 + h * 0.27 - 0.13 * n, 0.07 + 0.17 * n)
						* rot(if run then 59 else 24, 0, -side * (17 + 10 * n)),
					salt,
					crystal,
					"W"
				)
			end
		end
	end
	if sound then
		-- Mirrored copper resonators with glowing throats.
		for _, side in { -1, 1 } do
			for n = 0, 1 do
				local bell = cf(side * (1 + n * 0.48) * b, 5.92 - 0.58 * n, 0.39)
					* rot(-24, -side * 21, 0)
					* rot(0, 90, 0)
				add("Horn", chest, vec(1.48, 0.63, 0.63), bell, brass, iron, "C")
				add("Rim", chest, vec(0.47, 0.99, 0.99), bell * cf(0.63, 0, 0), armor, steel, "C")
				add("Resonator", chest, vec(0.05, 0.79, 0.79), bell * cf(0.87, 0, 0), ink, smooth, "C")
				add("Throat", chest, vec(0.06, 0.45, 0.45), bell * cf(0.89, 0, 0), heat, light, "C")
			end
		end
	elseif bile then
		for i = 0, 4 do
			local n = i - 2
			local r = 1.54 - math.abs(n) * 0.13
			local sac = cf(n * 0.72, 5.59 - n * n * 0.36, 0.58)
			add("Bladder", chest, vec(r, r * 1.24, r), sac, rgb("8CA02F"), smooth, "B")
			add("Pollen", chest, vec(0.4, 0.5, 0.26), sac * cf(0, 0.25, -r * 0.46), heat, light, "B")
		end
		add("Valve", neck, vec(0.35, 0.69, 0.69), cf(0, 4.9, -1.82) * rot(0, 90, 0), armor, steel, "C")
		add("Venom", neck, vec(0.04, 0.47, 0.47), cf(0, 4.9, -2) * rot(0, 90, 0), heat, light, "C")
	elseif chief or giant then
		for i = -3, 3 do
			local h = (if giant then 2.3 else 2.05) - 0.19 * math.abs(i)
			local crest = cf(i * 0.38, 5 + h * 0.36, 0.31 + math.abs(i) * 0.13) * rot(16, 0, -i * 10)
			add("Diadem", chest, vec(0.42, h, 0.51), crest, if i % 2 == 0 then armor else brass, iron, "W")
			add("Diadem tip", chest, vec(0.36, 0.47, 0.17), crest * cf(0, h * 0.39, 0.11), heat, light, "W")
		end
		add("Chin", neck, vec(0.89, 0.24, 0.35), cf(0, 4.62, -1.73), brass, steel)
	elseif breaker or name == "Brute" then
		for _, side in { -1, 1 } do
			local stack = cf(side * 0.71, 4.87, 0.92) * rot(12, 0, 90 - side * 8)
			add("Stack", chest, vec(2.11, 0.7, 0.7), stack, coal, iron, "C")
			add("Collar", chest, vec(0.33, 0.8, 0.8), stack * cf(0.91, 0, 0), armor, steel, "C")
			add("Cinder", chest, vec(0.04, 0.55, 0.55), stack * cf(1.09, 0, 0), heat, light, "C")
		end
	else
		for n = 1, 3 do
			add(
				"Quill",
				chest,
				vec(0.34, 1.81 - 0.18 * n, 0.58),
				cf((n - 2) * 0.41, 5.21, 0.42 + 0.09 * n) * rot(if run then 52 else 23, 0, (2 - n) * 13),
				salt,
				crystal,
				"W"
			)
		end
	end
end

-- Never parent the templates. The server only needs to move the anchored root,
-- and an atomic model always streams the matching rig with its visible pieces.
local templates: { [string]: Model } = {}
local function template(kind: string): Model
	local model = Instance.new("Model")
	model.Name = kind
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Transparency = 1
	root.Size = vec(0.22, 0.22, 0.22)
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = false
	root.CastShadow = false
	root.Parent = model
	model.PrimaryPart = root
	local mutant = mutants[kind]
	local machine = Machines.profiles[kind] or Envoys.profiles[kind]
	local human = town[kind] or town.Worker
	local scale = if machine then machine.scale elseif mutant then mutant.scale else human.height
	local add = rig(model, root, scale)
	if machine then
		machine.build(add, root)
		model:SetAttribute("NameplateHeight", machine.height)
	elseif mutant then
		badlands(add, root, kind, mutant)
	else
		residents(add, root, human.cut or kind, human)
	end
	model:SetAttribute("Kind", kind)
	model:SetAttribute("RigScale", scale)
	model:SetAttribute("Mutant", if machine then machine.mutant else mutant ~= nil)
	return model
end

function Units.create(kind: string, at: Vector3): Model
	local source = templates[kind]
	if not source then
		source = template(kind)
		if mutants[kind] or town[kind] or Machines.profiles[kind] or Envoys.profiles[kind] then
			templates[kind] = source
		end
	end
	local unit = source:Clone()
	unit:PivotTo(cf(at))
	if kind == "Conductor" then Machines.bindConductor(unit) end
	Tags:AddTag(unit, "FrontierUnit")
	return unit
end

return Units
