--!nonstrict
--[[
	Props.luau — procedural art kit for Fallout Lone Star.

	Props.create(kind: string, cf: CFrame): Model
		kinds: Buggy, Truck, Cache, Locker, Atlas, Flag, Merchant, Crate

	Every model comes back UNPARENTED with:
	  * an invisible, non-colliding `Root` PrimaryPart at ground level (pivot = cf)
	  * all parts Anchored, CanCollide=false, CanQuery=true, CanTouch=false
	  * Y up, X/Z ground, -Z forward, built only from Parts / Neon / lights (no assets)

	Part budgets (Root included): Buggy <= 100, Truck <= 100, Cache <= 14.
	Vehicles: driver's seat base centred at local (0, 2, 0), passenger at (0, 2, 2.5).
	Vehicle models also carry attributes (WheelRadius*, DriverSeat, PassengerSeat,
	HeadlightColor ...) so the motion code can read them. No VehicleSeat is created.
]]

local Props = {}

local rad = math.rad
local V3 = Vector3.new
local C = Color3.fromRGB
local M = Enum.Material

----------------------------------------------------------------------
-- Palette
----------------------------------------------------------------------
local PAL = {
	-- metals
	steel = C(62, 66, 72),
	gun = C(88, 94, 100),
	darkSteel = C(38, 40, 44),
	black = C(24, 25, 28),
	cage = C(72, 76, 80),
	-- rust family
	rust = C(156, 82, 42),
	rustDark = C(112, 58, 34),
	rustLight = C(190, 112, 60),
	-- paint & cloth
	tan = C(196, 164, 118),
	cream = C(228, 212, 174),
	yellow = C(234, 182, 48),
	brass = C(192, 150, 72),
	olive = C(98, 108, 78),
	teal = C(70, 108, 106),
	tealDark = C(48, 76, 78),
	slate = C(78, 94, 102),
	red = C(158, 52, 40),
	leather = C(132, 88, 54),
	leatherDark = C(92, 62, 42),
	tire = C(24, 24, 26),
	wood = C(150, 106, 64),
	woodDark = C(104, 72, 44),
	woodPale = C(184, 140, 90),
	glass = C(150, 205, 215),
	-- emissives
	glowAmber = C(255, 168, 56),
	glowMint = C(96, 255, 196),
	glowCyan = C(84, 226, 255),
	glowRed = C(255, 54, 38),
	glowWhite = C(255, 238, 198),
}

----------------------------------------------------------------------
-- Builder: tiny wrapper that places parts relative to the pivot cf
----------------------------------------------------------------------
local Builder = {}
Builder.__index = Builder

local AXIS = {
	x = CFrame.new(), -- Roblox cylinders run along local X
	y = CFrame.Angles(0, 0, math.pi / 2),
	z = CFrame.Angles(0, math.pi / 2, 0), -- local +X then points world -Z (forward)
}

local function finish(p)
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = true
end

function Builder.new(kind, cf, budget, scale)
	local model = Instance.new("Model")
	model.Name = kind
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = V3(1, 0.2, 1)
	root.Transparency = 1
	root.CastShadow = false
	root.CFrame = cf
	finish(root)
	root.Parent = model
	model.PrimaryPart = root
	model:SetAttribute("PropKind", kind)
	return setmetatable({
		model = model,
		root = root,
		cf = cf,
		scale = scale or 1,
		budget = budget,
		count = 1,
		skipped = 0,
	}, Builder)
end

function Builder:_new(class, name, size, pos, rot, color, mat, ex)
	if self.budget and self.count >= self.budget then
		self.skipped += 1
		return nil
	end
	local s = self.scale
	local p = Instance.new(class)
	p.Name = name
	p.Size = V3(math.max(size.X * s, 0.05), math.max(size.Y * s, 0.05), math.max(size.Z * s, 0.05))
	p.Material = mat or M.Metal
	p.Color = color
	local cf = self.cf * CFrame.new(pos * s)
	if rot then
		cf = cf * CFrame.Angles(rad(rot.X), rad(rot.Y), rad(rot.Z))
	end
	p.CFrame = cf
	if ex then
		if ex.T then
			p.Transparency = ex.T
		end
		if ex.R then
			p.Reflectance = ex.R
		end
		if ex.NoShadow then
			p.CastShadow = false
		end
	end
	finish(p)
	p.Parent = self.model
	self.count += 1
	return p
end

function Builder:box(name, size, pos, color, mat, rot, ex)
	return self:_new("Part", name, size, pos, rot, color, mat, ex)
end

-- axis = "x" | "y" | "z" (direction the cylinder runs). len along axis, dia across.
function Builder:cyl(name, axis, len, dia, pos, color, mat, rot, ex)
	local p = self:_new("Part", name, V3(len, dia, dia), pos, nil, color, mat, ex)
	if not p then
		return nil
	end
	p.Shape = Enum.PartType.Cylinder
	local cf = self.cf * CFrame.new(pos * self.scale)
	if rot then
		cf = cf * CFrame.Angles(rad(rot.X), rad(rot.Y), rad(rot.Z))
	end
	p.CFrame = cf * AXIS[axis]
	return p
end

function Builder:ball(name, dia, pos, color, mat, ex)
	local p = self:_new("Part", name, V3(dia, dia, dia), pos, nil, color, mat, ex)
	if p then
		p.Shape = Enum.PartType.Ball
	end
	return p
end

function Builder:light(part, kind, color, brightness, range, angle, face)
	if not part then
		return
	end
	local l
	if kind == "Spot" then
		l = Instance.new("SpotLight")
		l.Angle = angle or 60
		l.Face = face or Enum.NormalId.Front
	else
		l = Instance.new("PointLight")
	end
	l.Color = color
	l.Brightness = brightness
	l.Range = range * self.scale
	l.Shadows = false
	l.Parent = part
end

function Builder:attr(name, value)
	self.model:SetAttribute(name, value)
end

local function label(part, text, face, color, font)
	if not part then
		return
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.LightInfluence = 0.2
	gui.Parent = part
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Text = text
	t.TextScaled = true
	t.TextColor3 = color
	t.Font = font or Enum.Font.Antique
	t.Parent = gui
end

local function jitter(color, rng, amount)
	local function j(v)
		return math.clamp(v + (rng:NextNumber() - 0.5) * amount, 0, 1)
	end
	return Color3.new(j(color.R), j(color.G), j(color.B))
end

local SIDES = { -1, 1 }
local function sideName(s)
	return s < 0 and "L" or "R"
end

-- chunky offroad wheel: tire + rim + hub cap. Sits on the ground (centre y = r).
local function wheel(b, tag, x, z, r, w, rimColor)
	local side = x < 0 and -1 or 1
	b:cyl("Wheel" .. tag .. "_Tire", "x", w, r * 2, V3(x, r, z), PAL.tire, M.Rubber)
	b:cyl("Wheel" .. tag .. "_Rim", "x", w + 0.1, r * 1.15, V3(x, r, z), rimColor, M.CorrodedMetal)
	b:cyl("Wheel" .. tag .. "_Hub", "x", 0.3, r * 0.5, V3(x + side * (w / 2 + 0.02), r, z), PAL.brass, M.Metal)
end

----------------------------------------------------------------------
-- BUGGY  (open-frame rusty dune runner)            <= 100 parts
----------------------------------------------------------------------
local function buildBuggy(b)
	local P = PAL

	-- wheels (12) + axles (2)
	local wx = 3.05
	wheel(b, "FL", -wx, -3.6, 1.45, 1.15, P.yellow)
	wheel(b, "FR", wx, -3.6, 1.45, 1.15, P.yellow)
	wheel(b, "RL", -wx, 3.8, 1.7, 1.5, P.yellow)
	wheel(b, "RR", wx, 3.8, 1.7, 1.5, P.yellow)
	b:cyl("Axle_Front", "x", 5.6, 0.5, V3(0, 1.45, -3.6), P.darkSteel, M.Metal)
	b:cyl("Axle_Rear", "x", 5.8, 0.55, V3(0, 1.7, 3.8), P.darkSteel, M.Metal)

	-- coil-over shocks (4)
	for _, s in ipairs(SIDES) do
		b:cyl("Shock_F" .. sideName(s), "y", 1.8, 0.34, V3(s * 2.3, 2.45, -3.6), P.yellow, M.Metal, V3(0, 0, s * 10))
		b:cyl("Shock_R" .. sideName(s), "y", 2.1, 0.36, V3(s * 2.35, 2.7, 3.8), P.yellow, M.Metal, V3(0, 0, s * 10))
	end

	-- chassis (floor, skid, rails, bumpers, bull bar, plate, tail lights) (12)
	b:box("Floor", V3(3.6, 0.4, 9.6), V3(0, 1.5, 0.6), P.steel, M.DiamondPlate)
	b:box("SkidPlate", V3(3.0, 0.18, 4.5), V3(0, 1.15, -1.8), P.darkSteel, M.CorrodedMetal)
	for _, s in ipairs(SIDES) do
		b:box("FrameRail" .. sideName(s), V3(0.5, 0.5, 10.4), V3(s * 1.9, 1.5, 0.6), P.gun, M.Metal)
	end
	b:box("FrontBumper", V3(4.4, 0.5, 0.5), V3(0, 1.6, -5.45), P.rustDark, M.CorrodedMetal)
	for _, s in ipairs(SIDES) do
		b:box("BullBar_" .. sideName(s), V3(0.25, 2.0, 0.25), V3(s * 2.25, 2.6, -5.45), P.gun, M.Metal)
	end
	b:box("BullBar_Top", V3(4.75, 0.25, 0.25), V3(0, 3.6, -5.45), P.gun, M.Metal)
	b:box("RearBumper", V3(4.4, 0.9, 0.6), V3(0, 2.1, 7.0), P.rustDark, M.CorrodedMetal)
	for _, s in ipairs(SIDES) do
		b:box("Taillight_" .. sideName(s), V3(0.5, 0.5, 0.14), V3(s * 1.9, 2.1, 7.33), P.glowRed, M.Neon)
	end
	b:box("NumberPlate", V3(1.0, 0.5, 0.08), V3(0, 1.55, -5.74), P.cream, M.SmoothPlastic)

	-- nose: hood, stripe, scoop, grille, glowing slit, headlamps (9)
	local tiltDown = V3(-8, 0, 0)
	b:box("Hood", V3(4.2, 0.5, 3.4), V3(0, 2.45, -3.5), P.rust, M.CorrodedMetal, tiltDown)
	b:box("HoodStripe", V3(0.7, 0.06, 3.3), V3(0, 2.73, -3.5), P.cream, M.Metal, tiltDown)
	b:box("HoodScoop", V3(1.3, 0.45, 1.3), V3(0, 2.98, -3.3), P.darkSteel, M.Metal, tiltDown)
	b:box("Grille", V3(3.4, 0.9, 0.3), V3(0, 2.0, -5.25), P.darkSteel, M.Metal)
	b:box("GrilleGlow", V3(1.9, 0.12, 0.08), V3(0, 2.1, -5.42), P.glowAmber, M.Neon)
	for _, s in ipairs(SIDES) do
		local n = sideName(s)
		b:cyl("HeadlampHousing_" .. n, "z", 0.5, 1.0, V3(s * 1.6, 2.1, -5.6), P.darkSteel, M.Metal)
		local lens = b:cyl("Headlamp_" .. n, "z", 0.12, 0.72, V3(s * 1.6, 2.1, -5.86), P.glowWhite, M.Neon, nil, { NoShadow = true })
		b:light(lens, "Spot", P.glowWhite, 2.2, 36, 55, Enum.NormalId.Right)
	end

	-- body panels (6)
	for _, s in ipairs(SIDES) do
		local n = sideName(s)
		b:box("Sill_" .. n, V3(0.3, 1.0, 5.6), V3(s * 2.0, 2.1, 1.6), P.rust, M.CorrodedMetal)
		b:box("FenderF_" .. n, V3(1.9, 0.18, 3.5), V3(s * 2.95, 3.2, -3.6), P.rustDark, M.Metal)
		b:box("FenderR_" .. n, V3(2.1, 0.18, 4.0), V3(s * 2.95, 3.55, 3.8), P.rustDark, M.Metal)
	end

	-- rear engine deck: cover, vents, fuel tank + straps + cap (7)
	b:box("EngineCover", V3(3.2, 1.2, 2.6), V3(0, 2.3, 5.4), P.rustDark, M.CorrodedMetal)
	b:box("EngineVent_1", V3(2.6, 0.1, 0.25), V3(0, 2.93, 4.3), P.black, M.Metal)
	b:box("EngineVent_2", V3(2.6, 0.1, 0.25), V3(0, 2.93, 4.62), P.black, M.Metal)
	b:cyl("FuelTank", "x", 3.2, 1.2, V3(0, 3.45, 5.5), P.yellow, M.Metal)
	for _, s in ipairs(SIDES) do
		b:cyl("TankStrap_" .. sideName(s), "x", 0.2, 1.3, V3(s * 1.0, 3.45, 5.5), P.darkSteel, M.Metal)
	end
	b:cyl("FuelCap", "y", 0.25, 0.5, V3(0.55, 4.1, 5.5), P.brass, M.Metal)

	-- exhaust stacks (4)
	for _, s in ipairs(SIDES) do
		local n = sideName(s)
		b:cyl("Exhaust_" .. n, "y", 2.1, 0.4, V3(s * 1.2, 3.85, 6.35), P.gun, M.CorrodedMetal, V3(0, 0, -s * 8))
		b:cyl("ExhaustTip_" .. n, "y", 0.35, 0.58, V3(s * 1.34, 4.92, 6.35), P.darkSteel, M.Metal, V3(0, 0, -s * 8))
	end

	-- roll cage (12)
	for _, s in ipairs(SIDES) do
		local n = sideName(s)
		b:cyl("Cage_A_" .. n, "y", 3.6, 0.3, V3(s * 1.9, 4.25, -1.35), P.cage, M.Metal, V3(14.4, 0, 0))
		b:cyl("Cage_B_" .. n, "y", 3.5, 0.3, V3(s * 1.9, 4.3, 4.0), P.cage, M.Metal)
		b:cyl("Cage_Roof_" .. n, "z", 4.9, 0.28, V3(s * 1.9, 6.0, 1.55), P.cage, M.Metal)
		b:cyl("Cage_Door_" .. n, "z", 5.2, 0.24, V3(s * 1.9, 3.9, 1.3), P.cage, M.Metal)
	end
	b:cyl("Cage_CrossFront", "x", 3.8, 0.28, V3(0, 6.0, -0.9), P.cage, M.Metal)
	b:cyl("Cage_CrossRear", "x", 3.8, 0.28, V3(0, 6.0, 4.0), P.cage, M.Metal)
	b:cyl("Cage_Brace_1", "x", 4.97, 0.24, V3(0, 4.3, 4.0), P.cage, M.Metal, V3(0, 0, 40))
	b:cyl("Cage_Brace_2", "x", 4.97, 0.24, V3(0, 4.3, 4.0), P.cage, M.Metal, V3(0, 0, -40))

	-- roof light bar (2) + side mirrors (4)
	b:box("LightBar", V3(2.8, 0.3, 0.3), V3(0, 6.35, -1.0), P.black, M.Metal)
	local bar = b:box("LightBarLEDs", V3(2.6, 0.1, 0.08), V3(0, 6.35, -1.17), P.glowWhite, M.Neon, nil, { NoShadow = true })
	b:light(bar, "Spot", P.glowWhite, 1.6, 40, 70, Enum.NormalId.Front)
	for _, s in ipairs(SIDES) do
		local n = sideName(s)
		b:box("MirrorArm_" .. n, V3(0.7, 0.1, 0.1), V3(s * 2.3, 4.5, -1.1), P.darkSteel, M.Metal)
		b:box("Mirror_" .. n, V3(0.08, 0.45, 0.6), V3(s * 2.62, 4.5, -1.0), P.glass, M.Glass, nil, { R = 0.5 })
	end

	-- windscreen, dash, gauge pod (3)
	b:box("Windscreen", V3(3.4, 1.0, 0.08), V3(0, 3.95, -1.95), P.glass, M.Glass, V3(25, 0, 0), { T = 0.6, R = 0.15 })
	b:box("Dashboard", V3(3.4, 0.8, 0.5), V3(0, 2.9, -2.0), P.darkSteel, M.Metal)
	b:box("GaugePod", V3(1.2, 0.3, 0.06), V3(0, 3.0, -1.72), P.glowAmber, M.Neon, nil, { NoShadow = true })

	-- steering yoke (4)
	b:cyl("SteeringColumn", "y", 1.4, 0.22, V3(0, 3.25, -1.5), P.gun, M.Metal, V3(55, 0, 0))
	b:box("SteeringYoke", V3(1.5, 0.16, 0.16), V3(0, 3.68, -0.9), P.black, M.Metal)
	for _, s in ipairs(SIDES) do
		b:box("SteeringGrip_" .. sideName(s), V3(0.16, 0.65, 0.18), V3(s * 0.75, 3.95, -0.9), P.leatherDark, M.Fabric)
	end

	-- seats (6): driver (0,2,0) and passenger (0,2,2.5)
	local lean = V3(10, 0, 0)
	b:box("Seat_Driver", V3(1.7, 0.6, 1.7), V3(0, 2, 0), P.leatherDark, M.Fabric)
	b:box("SeatBack_Driver", V3(1.7, 2.0, 0.4), V3(0, 3.15, 0.95), P.leather, M.Fabric, lean)
	b:box("Headrest_Driver", V3(0.9, 0.6, 0.35), V3(0, 4.35, 1.25), P.leather, M.Fabric, lean)
	b:box("Seat_Passenger", V3(1.7, 0.6, 1.7), V3(0, 2, 2.5), P.leatherDark, M.Fabric)
	b:box("SeatBack_Passenger", V3(1.7, 2.0, 0.4), V3(0, 3.15, 3.45), P.leather, M.Fabric, lean)
	b:box("Headrest_Passenger", V3(0.9, 0.6, 0.35), V3(0, 4.35, 3.75), P.leather, M.Fabric, lean)

	-- spare wheel (2)
	b:cyl("SpareTire", "z", 1.0, 2.8, V3(0, 3.0, 7.85), P.tire, M.Rubber)
	b:cyl("SpareRim", "z", 1.1, 1.6, V3(0, 3.0, 7.85), P.yellow, M.CorrodedMetal)

	-- jerry can (2) + whip antenna & pennant (2)
	b:box("JerryCan", V3(0.45, 1.1, 1.0), V3(-2.5, 2.2, 1.2), P.olive, M.CorrodedMetal)
	b:cyl("JerryCanCap", "y", 0.2, 0.3, V3(-2.5, 2.85, 1.2), P.brass, M.Metal)
	b:cyl("Antenna", "y", 4.0, 0.1, V3(-2.15, 7.0, 4.3), P.black, M.Metal)
	b:box("Pennant", V3(0.06, 0.6, 1.3), V3(-2.15, 8.4, 4.95), P.red, M.Fabric)

	b:attr("WheelRadiusFront", 1.45)
	b:attr("WheelRadiusRear", 1.7)
end

----------------------------------------------------------------------
-- TRUCK  (boxy rusted freight hauler)              <= 100 parts
----------------------------------------------------------------------
local function buildTruck(b)
	local P = PAL

	-- six wheels (18) + three axles (3)
	local wx = 3.35
	local R, W = 1.9, 1.5
	for _, s in ipairs(SIDES) do
		local n = sideName(s)
		wheel(b, "F" .. n, s * wx, -5.8, R, W, P.rustLight)
		wheel(b, "M" .. n, s * wx, 9.4, R, W, P.rustLight)
		wheel(b, "R" .. n, s * wx, 12.8, R, W, P.rustLight)
	end
	b:cyl("Axle_Front", "x", 6.4, 0.6, V3(0, R, -5.8), P.darkSteel, M.Metal)
	b:cyl("Axle_Mid", "x", 6.4, 0.6, V3(0, R, 9.4), P.darkSteel, M.Metal)
	b:cyl("Axle_Rear", "x", 6.4, 0.6, V3(0, R, 12.8), P.darkSteel, M.Metal)

	-- frame, cab floor, freight deck, bumpers (7)
	for _, s in ipairs(SIDES) do
		b:box("FrameRail_" .. sideName(s), V3(0.7, 0.8, 22.4), V3(s * 1.7, 1.45, 5.4), P.gun, M.Metal)
	end
	b:box("CabFloor", V3(4.8, 0.3, 7.4), V3(0, 1.55, 0.7), P.steel, M.DiamondPlate)
	b:box("FreightDeck", V3(5.0, 0.7, 11.8), V3(0, 2.15, 10.5), P.steel, M.DiamondPlate)
	b:box("FrontBumper", V3(5.8, 0.9, 0.8), V3(0, 1.6, -8.5), P.rustDark, M.CorrodedMetal)
	b:box("RearBumper", V3(5.6, 0.7, 0.7), V3(0, 1.5, 16.8), P.rustDark, M.CorrodedMetal)
	b:box("BullGuard_Top", V3(3.4, 0.3, 0.3), V3(0, 4.0, -8.75), P.gun, M.Metal)

	-- brush guard uprights (2)
	for _, s in ipairs(SIDES) do
		b:box("BullGuard_" .. sideName(s), V3(0.3, 2.4, 0.3), V3(s * 1.6, 3.0, -8.75), P.gun, M.Metal)
	end

	-- nose: hood, scoop, grille, glow, fenders, headlamps (10)
	b:box("Hood", V3(4.4, 1.7, 5.0), V3(0, 2.8, -5.5), P.rust, M.CorrodedMetal, V3(-4, 0, 0))
	b:box("HoodScoop", V3(1.6, 0.5, 2.0), V3(0, 3.95, -5.3), P.darkSteel, M.Metal, V3(-4, 0, 0))
	b:box("Grille", V3(3.6, 1.4, 0.3), V3(0, 2.7, -8.15), P.darkSteel, M.Metal)
	b:box("GrilleGlow", V3(2.8, 0.15, 0.08), V3(0, 2.7, -8.34), P.glowAmber, M.Neon, nil, { NoShadow = true })
	for _, s in ipairs(SIDES) do
		local n = sideName(s)
		b:box("FenderF_" .. n, V3(2.0, 0.25, 4.4), V3(s * 3.1, 4.05, -5.8), P.rustDark, M.CorrodedMetal)
		b:cyl("HeadlampHousing_" .. n, "z", 0.6, 1.2, V3(s * 2.35, 3.0, -8.2), P.darkSteel, M.Metal)
		local lens = b:cyl("Headlamp_" .. n, "z", 0.12, 0.95, V3(s * 2.35, 3.0, -8.56), P.glowWhite, M.Neon, nil, { NoShadow = true })
		b:light(lens, "Spot", P.glowWhite, 2.4, 44, 55, Enum.NormalId.Right)
	end

	-- cab shell (13)
	b:box("CabRoof", V3(4.8, 0.3, 7.6), V3(0, 6.5, 0.6), P.tealDark, M.CorrodedMetal)
	b:box("Visor", V3(4.6, 0.2, 1.0), V3(0, 6.4, -3.6), P.rustDark, M.Metal, V3(-10, 0, 0))
	b:box("Windshield", V3(4.2, 2.6, 0.12), V3(0, 5.0, -2.7), P.glass, M.Glass, V3(15, 0, 0), { T = 0.55, R = 0.15 })
	b:box("CabRearWall", V3(4.8, 2.6, 0.3), V3(0, 3.0, 4.4), P.teal, M.CorrodedMetal)
	b:box("RearWindow", V3(3.4, 1.8, 0.12), V3(0, 5.2, 4.4), P.glass, M.Glass, nil, { T = 0.55, R = 0.15 })
	for _, s in ipairs(SIDES) do
		local n = sideName(s)
		b:cyl("CabPillar_A_" .. n, "y", 3.0, 0.4, V3(s * 2.3, 5.05, -2.6), P.tealDark, M.Metal, V3(15.4, 0, 0))
		b:cyl("CabPillar_C_" .. n, "y", 4.8, 0.4, V3(s * 2.3, 4.1, 4.2), P.tealDark, M.Metal)
		b:box("Door_" .. n, V3(0.3, 2.0, 5.6), V3(s * 2.35, 2.7, 0.6), P.teal, M.CorrodedMetal)
		b:box("SideWindow_" .. n, V3(0.12, 2.2, 5.0), V3(s * 2.4, 4.9, 0.8), P.glass, M.Glass, nil, { T = 0.6, R = 0.12 })
	end

	-- dash, gauge, steering yoke (6)
	b:box("Dashboard", V3(4.4, 1.2, 0.8), V3(0, 2.9, -2.5), P.darkSteel, M.Metal)
	b:box("GaugePod", V3(1.6, 0.4, 0.06), V3(0, 3.25, -2.07), P.glowAmber, M.Neon, nil, { NoShadow = true })
	b:cyl("SteeringColumn", "y", 1.6, 0.26, V3(0, 3.5, -2.0), P.gun, M.Metal, V3(50, 0, 0))
	b:box("SteeringYoke", V3(1.8, 0.2, 0.2), V3(0, 4.05, -1.35), P.black, M.Metal)
	for _, s in ipairs(SIDES) do
		b:box("SteeringGrip_" .. sideName(s), V3(0.2, 0.8, 0.22), V3(s * 0.9, 4.35, -1.35), P.leatherDark, M.Fabric)
	end

	-- seats (6): driver (0,2,0), passenger / second row (0,2,2.5)
	local lean = V3(8, 0, 0)
	b:box("Seat_Driver", V3(1.8, 0.6, 1.8), V3(0, 2, 0), P.leatherDark, M.Fabric)
	b:box("SeatBack_Driver", V3(1.8, 2.4, 0.45), V3(0, 3.4, 0.95), P.leather, M.Fabric, lean)
	b:box("Headrest_Driver", V3(1.0, 0.7, 0.4), V3(0, 4.9, 1.25), P.leather, M.Fabric, lean)
	b:box("Seat_Passenger", V3(1.8, 0.6, 1.8), V3(0, 2, 2.5), P.leatherDark, M.Fabric)
	b:box("SeatBack_Passenger", V3(1.8, 2.4, 0.45), V3(0, 3.4, 3.45), P.leather, M.Fabric, lean)
	b:box("Headrest_Passenger", V3(1.0, 0.7, 0.4), V3(0, 4.9, 3.75), P.leather, M.Fabric, lean)

	-- roof lamps + beacon (3) + spare on roof (2)
	b:box("RoofLampBar", V3(3.6, 0.4, 0.5), V3(0, 6.9, -2.6), P.black, M.Metal)
	local bar = b:box("RoofLampLEDs", V3(3.4, 0.2, 0.12), V3(0, 6.9, -2.89), P.glowWhite, M.Neon, nil, { NoShadow = true })
	b:light(bar, "Spot", P.glowWhite, 1.8, 46, 70, Enum.NormalId.Front)
	local beacon = b:cyl("Beacon", "y", 0.5, 0.7, V3(1.9, 6.95, 3.7), P.glowAmber, M.Neon, nil, { NoShadow = true })
	b:light(beacon, "Point", P.glowAmber, 0.8, 9)
	b:cyl("SpareTire", "y", 1.1, 3.2, V3(0, 7.2, 1.4), P.tire, M.Rubber)
	b:cyl("SpareRim", "y", 1.2, 1.7, V3(0, 7.2, 1.4), P.rustLight, M.CorrodedMetal)

	-- exhaust stacks (4)
	for _, s in ipairs(SIDES) do
		local n = sideName(s)
		b:cyl("Exhaust_" .. n, "y", 4.8, 0.55, V3(s * 2.0, 4.9, 5.2), P.gun, M.CorrodedMetal)
		b:cyl("ExhaustTip_" .. n, "y", 0.4, 0.8, V3(s * 2.0, 7.45, 5.2), P.darkSteel, M.Metal)
	end

	-- freight bed: walls, headboard, tailgate (4) + tail lamps (2)
	for _, s in ipairs(SIDES) do
		b:box("BedWall_" .. sideName(s), V3(0.3, 1.5, 10.0), V3(s * 2.4, 3.25, 11.4), P.rustDark, M.CorrodedMetal)
		b:box("Taillight_" .. sideName(s), V3(0.6, 0.5, 0.15), V3(s * 2.0, 2.1, 16.5), P.glowRed, M.Neon, nil, { NoShadow = true })
	end
	b:box("Headboard", V3(4.8, 2.2, 0.3), V3(0, 3.6, 6.4), P.rust, M.CorrodedMetal)
	b:box("Tailgate", V3(4.8, 1.4, 0.3), V3(0, 3.2, 16.3), P.rust, M.CorrodedMetal)

	-- freight: crates (3), barrels (2), tarp roll + strap (2)
	b:box("Freight_CrateA", V3(2.2, 2.2, 2.2), V3(-1.2, 3.6, 7.9), P.wood, M.WoodPlanks)
	b:box("Freight_CrateB", V3(2.0, 2.0, 2.0), V3(1.2, 3.5, 7.8), P.woodPale, M.WoodPlanks)
	b:box("Freight_CrateC", V3(2.4, 1.8, 2.4), V3(-1.2, 3.4, 10.5), P.woodDark, M.WoodPlanks)
	b:cyl("Freight_BarrelA", "y", 2.2, 1.5, V3(1.3, 3.6, 10.6), P.red, M.CorrodedMetal)
	b:cyl("Freight_BarrelB", "y", 2.2, 1.5, V3(1.3, 3.6, 12.4), P.olive, M.CorrodedMetal)
	b:cyl("Freight_Tarp", "x", 4.2, 1.6, V3(0, 3.3, 14.6), P.tan, M.Fabric)
	b:box("Freight_Strap", V3(0.25, 1.9, 1.9), V3(0.4, 3.3, 14.6), P.darkSteel, M.Fabric)

	-- fuel tanks (2) + mud flaps (2) + antenna & plate (2)
	for _, s in ipairs(SIDES) do
		local n = sideName(s)
		b:cyl("FuelTank_" .. n, "z", 3.2, 1.3, V3(s * 2.9, 1.6, 0.2), P.gun, M.CorrodedMetal)
		b:box("MudFlap_" .. n, V3(0.2, 1.1, 1.6), V3(s * 3.35, 1.2, 14.9), P.black, M.Fabric)
	end
	b:cyl("Antenna", "y", 3.0, 0.1, V3(2.3, 8.0, 3.6), P.black, M.Metal)
	b:box("NumberPlate", V3(1.2, 0.6, 0.08), V3(0, 1.6, -8.95), P.cream, M.SmoothPlastic)

	b:attr("WheelRadius", R)
end

----------------------------------------------------------------------
-- CACHE  (stylish field case, yellow lid, glowy latch)   <= 14 parts
----------------------------------------------------------------------
local function buildCache(b)
	local P = PAL
	-- 1 Root
	for _, s in ipairs(SIDES) do -- 2 feet rails
		b:box("Foot_" .. sideName(s), V3(0.35, 0.3, 2.3), V3(s * 1.35, 0.15, 0), P.black, M.Rubber)
	end
	b:box("Body", V3(3.5, 1.3, 2.3), V3(0, 0.95, 0), P.steel, M.DiamondPlate) -- 4
	b:box("BodyBand", V3(3.56, 0.22, 2.36), V3(0, 0.56, 0), P.darkSteel, M.Metal) -- 5
	b:box("Lid", V3(3.6, 0.8, 2.4), V3(0, 2.0, 0), P.yellow, M.Metal) -- 6
	b:box("LidStripe", V3(3.3, 0.1, 0.6), V3(0, 2.42, 0.6), P.black, M.Metal) -- 7 hazard band
	b:cyl("Hinge", "x", 3.0, 0.3, V3(0, 1.62, 1.2), P.gun, M.Metal) -- 8
	b:box("LidSeam", V3(3.5, 0.07, 0.07), V3(0, 1.64, -1.2), P.glowCyan, M.Neon, nil, { NoShadow = true }) -- 9
	b:box("LatchHousing", V3(0.9, 0.9, 0.3), V3(0, 1.55, -1.3), P.darkSteel, M.Metal) -- 10
	local latch = b:box("Latch", V3(0.5, 0.45, 0.12), V3(0, 1.55, -1.5), P.glowCyan, M.Neon, nil, { NoShadow = true }) -- 11
	for _, s in ipairs(SIDES) do -- 12-13 handle posts
		b:box("HandlePost_" .. sideName(s), V3(0.2, 0.35, 0.2), V3(s * 0.8, 2.55, 0), P.gun, M.Metal)
	end
	b:box("Handle", V3(1.8, 0.2, 0.22), V3(0, 2.75, 0), P.leatherDark, M.Leather) -- 14
	b:light(latch, "Point", P.glowCyan, 1.1, 8)
end

----------------------------------------------------------------------
-- LOCKER  (industrial standing locker, mint indicator glow)
----------------------------------------------------------------------
local function buildLocker(b)
	local P = PAL
	local doorCol, bodyCol = P.slate, P.tealDark

	b:box("Plinth", V3(3.8, 0.5, 2.7), V3(0, 0.25, 0), P.darkSteel, M.DiamondPlate)
	b:box("Body", V3(3.4, 6.4, 2.2), V3(0, 3.7, 0), bodyCol, M.Metal)
	b:box("RoofCap", V3(3.7, 0.4, 2.5), V3(0, 7.1, 0), P.darkSteel, M.Metal)
	b:box("HazardStripe", V3(3.5, 0.45, 0.1), V3(0, 0.75, -1.12), P.yellow, M.Metal)

	for _, s in ipairs(SIDES) do
		local n = sideName(s)
		b:box("Door_" .. n, V3(1.5, 6.0, 0.18), V3(s * 0.83, 3.7, -1.19), doorCol, M.CorrodedMetal)
		b:box("VentPanel_" .. n, V3(1.1, 0.8, 0.06), V3(s * 0.83, 6.1, -1.31), P.black, M.Metal)
		b:box("VentGlow_" .. n, V3(0.9, 0.07, 0.04), V3(s * 0.83, 5.55, -1.31), P.glowMint, M.Neon, nil, { NoShadow = true })
		b:box("Handle_" .. n, V3(0.14, 1.3, 0.22), V3(s * 0.3, 3.5, -1.4), P.brass, M.Metal)
		b:box("LightStrip_" .. n, V3(0.1, 5.2, 0.1), V3(s * 1.66, 3.7, -1.12), P.glowMint, M.Neon, nil, { NoShadow = true })
		b:box("SideRib_A_" .. n, V3(0.14, 5.6, 0.35), V3(s * 1.74, 3.7, -0.5), P.steel, M.Metal)
		b:box("SideRib_B_" .. n, V3(0.14, 5.6, 0.35), V3(s * 1.74, 3.7, 0.5), P.steel, M.Metal)
	end
	b:box("DoorSeam", V3(0.1, 5.6, 0.08), V3(0, 3.7, -1.3), P.glowMint, M.Neon, nil, { NoShadow = true })

	-- keypad + screen on the right door
	b:box("KeypadPanel", V3(0.6, 0.95, 0.08), V3(1.2, 4.7, -1.32), P.black, M.Metal)
	b:box("KeypadScreen", V3(0.4, 0.25, 0.04), V3(1.2, 4.95, -1.37), P.glowMint, M.Neon, nil, { NoShadow = true })
	b:box("KeypadButtons", V3(0.4, 0.4, 0.04), V3(1.2, 4.5, -1.37), P.gun, M.Metal)

	-- stencilled id plate
	local plate = b:box("IdPlate", V3(1.0, 0.5, 0.05), V3(-0.85, 5.1, -1.31), P.cream, M.SmoothPlastic)
	label(plate, "LKR-07", Enum.NormalId.Front, P.darkSteel, Enum.Font.Code)

	-- rooftop status lamps
	local lamp
	for i = -1, 1 do
		local l = b:cyl("StatusLamp_" .. (i + 2), "y", 0.3, 0.45, V3(i * 0.9, 7.45, -0.6), P.glowMint, M.Neon, nil, { NoShadow = true })
		if i == 0 then
			lamp = l
		end
	end
	b:light(lamp, "Point", P.glowMint, 1.0, 12)

	-- base glow + conduit
	b:box("BaseGlow", V3(3.0, 0.08, 0.06), V3(0, 0.3, -1.38), P.glowMint, M.Neon, nil, { NoShadow = true })
	b:cyl("Conduit", "y", 6.4, 0.28, V3(1.95, 3.7, 0.7), P.gun, M.Metal)
	b:cyl("ConduitClamp_Top", "y", 0.3, 0.45, V3(1.95, 6.3, 0.7), P.brass, M.Metal)
	b:cyl("ConduitClamp_Bottom", "y", 0.3, 0.45, V3(1.95, 1.1, 0.7), P.brass, M.Metal)
end

----------------------------------------------------------------------
-- ATLAS  (powered exoskeleton armor on a display stand)
----------------------------------------------------------------------
local function buildAtlas(b)
	local P = PAL
	local plate, plateDark = P.rust, P.rustDark
	local F = 1.0 -- feet level on the plinth (design units, scaled by builder)

	-- display stand
	b:cyl("Plinth", "y", 0.8, 9.5, V3(0, 0.4, 0), P.darkSteel, M.DiamondPlate)
	b:cyl("PlinthGlowRing", "y", 0.1, 8.2, V3(0, 0.82, 0), P.glowMint, M.Neon, nil, { NoShadow = true })
	b:cyl("PlinthTop", "y", 0.2, 7.6, V3(0, 0.9, 0), P.steel, M.Metal)
	for _, s in ipairs(SIDES) do
		local n = sideName(s)
		b:cyl("GantryPost_" .. n, "y", 11, 0.6, V3(s * 2.6, 6.5, 3.0), P.gun, M.Metal)
		b:box("GantryFoot_" .. n, V3(1.3, 0.4, 1.7), V3(s * 2.6, 1.2, 3.0), P.darkSteel, M.Metal)
	end
	b:box("GantryBeam", V3(5.6, 0.6, 0.6), V3(0, 11.8, 3.0), P.gun, M.Metal)
	b:box("GantryHanger", V3(0.5, 0.9, 0.5), V3(0, 11.3, 3.0), P.gun, M.Metal)
	b:box("GantryArm", V3(0.8, 0.45, 2.2), V3(0, 10.95, 2.0), P.brass, M.Metal)

	-- boots + ankle cuffs + shins + knees + thighs
	for _, s in ipairs(SIDES) do
		local n = sideName(s)
		local x = s * 1.15
		b:box("Boot_" .. n, V3(1.5, 1.1, 2.4), V3(x, F + 0.55, -0.3), P.darkSteel, M.Metal)
		b:box("BootToe_" .. n, V3(1.3, 0.6, 0.6), V3(x, F + 0.4, -1.7), plateDark, M.CorrodedMetal)
		b:cyl("AnkleCuff_" .. n, "y", 0.5, 1.2, V3(x, 2.35, 0), P.brass, M.Metal)
		b:box("Shin_" .. n, V3(1.1, 2.4, 1.2), V3(x, 3.8, 0), plateDark, M.CorrodedMetal)
		b:box("ShinGuard_" .. n, V3(0.9, 2.0, 0.3), V3(x, 3.8, -0.75), plate, M.Metal)
		b:ball("Knee_" .. n, 1.5, V3(x, 5.2, -0.1), P.steel, M.Metal)
		b:box("Kneecap_" .. n, V3(1.1, 0.9, 0.4), V3(x, 5.3, -0.85), plate, M.Metal)
		b:box("Thigh_" .. n, V3(1.4, 2.5, 1.5), V3(s * 1.2, 7.0, 0), plate, M.CorrodedMetal)
		b:cyl("ThighPiston_" .. n, "y", 2.2, 0.35, V3(s * 2.05, 7.0, -0.2), P.brass, M.Metal)
		b:ball("HipJoint_" .. n, 1.4, V3(s * 1.4, 8.5, 0), P.steel, M.Metal)
	end

	-- pelvis & belt
	b:box("Pelvis", V3(3.6, 1.1, 2.0), V3(0, 8.7, 0), P.steel, M.Metal)
	b:box("Belt", V3(3.8, 0.35, 2.2), V3(0, 9.4, 0), P.brass, M.Metal)
	b:box("Fauld", V3(2.2, 1.4, 0.35), V3(0, 8.3, -1.1), plate, M.CorrodedMetal)
	b:box("BeltBuckle", V3(0.5, 0.4, 0.1), V3(0, 9.4, -1.15), P.glowAmber, M.Neon, nil, { NoShadow = true })

	-- torso
	b:box("Abdomen", V3(2.6, 1.2, 1.6), V3(0, 10.0, 0), P.darkSteel, M.Metal)
	b:box("Chest", V3(3.9, 2.7, 2.3), V3(0, 11.9, 0), plate, M.CorrodedMetal)
	for _, s in ipairs(SIDES) do
		b:box("Pectoral_" .. sideName(s), V3(1.7, 1.6, 0.4), V3(s * 0.95, 12.2, -1.3), P.brass, M.Metal, V3(-12, 0, 0))
	end
	b:cyl("ReactorRing", "z", 0.3, 1.5, V3(0, 11.2, -1.25), P.darkSteel, M.Metal)
	local core = b:cyl("ReactorCore", "z", 0.2, 1.0, V3(0, 11.2, -1.45), P.glowAmber, M.Neon, nil, { NoShadow = true })
	b:light(core, "Point", P.glowAmber, 1.4, 18)
	b:box("Gorget", V3(2.4, 0.7, 1.8), V3(0, 13.55, -0.1), P.steel, M.Metal)

	-- power pack
	b:box("PowerPack", V3(2.8, 3.2, 1.5), V3(0, 11.7, 1.9), P.gun, M.Metal)
	b:box("PackVent_1", V3(2.2, 0.12, 0.06), V3(0, 12.6, 2.68), P.glowAmber, M.Neon, nil, { NoShadow = true })
	b:box("PackVent_2", V3(2.2, 0.12, 0.06), V3(0, 12.0, 2.68), P.glowAmber, M.Neon, nil, { NoShadow = true })
	for _, s in ipairs(SIDES) do
		b:cyl("PackStack_" .. sideName(s), "y", 2.2, 0.5, V3(s * 1.0, 13.6, 2.2), P.darkSteel, M.Metal)
	end

	-- shoulders & arms
	for _, s in ipairs(SIDES) do
		local n = sideName(s)
		local x = s * 2.8
		b:ball("Pauldron_" .. n, 2.6, V3(s * 2.7, 13.0, 0), plateDark, M.CorrodedMetal)
		b:box("PauldronCap_" .. n, V3(2.2, 0.35, 2.2), V3(s * 2.7, 14.0, 0), plate, M.Metal, V3(0, 0, -s * 12))
		local lamp = b:cyl("ShoulderLamp_" .. n, "z", 0.3, 0.5, V3(s * 2.9, 13.1, -1.35), P.glowMint, M.Neon, nil, { NoShadow = true })
		if s > 0 then
			b:light(lamp, "Point", P.glowMint, 0.7, 7)
		end
		b:box("UpperArm_" .. n, V3(1.2, 2.3, 1.3), V3(x, 11.1, 0), plate, M.CorrodedMetal)
		b:ball("Elbow_" .. n, 1.3, V3(x, 9.8, 0), P.steel, M.Metal)
		b:box("Forearm_" .. n, V3(1.3, 2.4, 1.4), V3(x, 8.5, 0), plateDark, M.CorrodedMetal)
		b:box("Bracer_" .. n, V3(1.0, 1.2, 0.3), V3(x, 8.6, -0.85), P.brass, M.Metal)
		b:cyl("ForearmPiston_" .. n, "y", 1.8, 0.3, V3(s * 3.55, 8.6, 0.1), P.brass, M.Metal)
		b:box("Gauntlet_" .. n, V3(1.1, 1.0, 1.3), V3(x, 6.75, -0.1), P.darkSteel, M.Metal)
	end

	-- neck + helmet
	b:cyl("Neck", "y", 0.8, 1.0, V3(0, 13.9, 0), P.darkSteel, M.Metal)
	b:box("Helmet", V3(2.2, 2.0, 2.3), V3(0, 14.9, -0.1), plate, M.CorrodedMetal)
	b:box("Faceplate", V3(1.9, 1.3, 0.3), V3(0, 14.8, -1.3), P.darkSteel, M.Metal)
	local visor = b:box("Visor", V3(1.5, 0.28, 0.1), V3(0, 15.0, -1.5), P.glowAmber, M.Neon, nil, { NoShadow = true })
	b:light(visor, "Point", P.glowAmber, 0.8, 8)
	b:box("ChinGuard", V3(1.4, 0.7, 0.5), V3(0, 14.1, -1.15), P.steel, M.Metal)
	b:box("HelmetCrest", V3(0.35, 0.9, 2.0), V3(0, 16.15, 0), P.brass, M.Metal)
	for _, s in ipairs(SIDES) do
		b:cyl("EarSensor_" .. sideName(s), "x", 0.35, 0.7, V3(s * 1.25, 14.9, 0), P.darkSteel, M.Metal)
	end
	b:cyl("Antenna", "y", 1.4, 0.16, V3(1.0, 16.4, 0.6), P.black, M.Metal)

	b:attr("Collectible", true)
end

----------------------------------------------------------------------
-- FLAG  (tall claim flag)
----------------------------------------------------------------------
local function buildFlag(b)
	local P = PAL

	-- cairn base
	b:box("BaseSlab", V3(3.8, 0.8, 3.8), V3(0, 0.4, 0), P.steel, M.Concrete)
	b:box("Stone_A", V3(1.7, 1.1, 1.5), V3(-0.95, 1.35, 0.5), P.gun, M.Slate, V3(0, 22, 0))
	b:box("Stone_B", V3(1.5, 0.9, 1.6), V3(1.0, 1.25, 0.6), P.rustDark, M.Slate, V3(0, -18, 0))
	b:box("Stone_C", V3(1.6, 1.0, 1.3), V3(0.1, 1.3, -1.0), P.tan, M.Sandstone, V3(0, 8, 0))
	b:cyl("PoleCollar", "y", 1.4, 1.2, V3(0, 1.5, 0), P.darkSteel, M.Metal)
	b:cyl("PoleCollarBand", "y", 0.2, 1.4, V3(0, 2.1, 0), P.brass, M.Metal)

	-- pole, finial, claim beacon
	b:cyl("Pole", "y", 16, 0.45, V3(0, 9.0, 0), P.gun, M.Metal)
	b:ball("Finial", 0.9, V3(0, 17.3, 0), P.brass, M.Metal)
	local tip = b:cyl("ClaimBeacon", "y", 0.8, 0.24, V3(0, 18.1, 0), P.glowAmber, M.Neon, nil, { NoShadow = true })
	b:light(tip, "Point", P.glowAmber, 1.2, 16)

	-- cloth: four segments with a little ripple and a swallow-tail
	local heights = { 4.4, 4.2, 3.9, 3.4 }
	local wobble = { 3, -5, 6, -4 }
	for i = 1, 4 do
		local h = heights[i]
		local x = 0.3 + 0.9 + (i - 1) * 1.7
		b:box("Cloth_" .. i, V3(1.85, h, 0.12), V3(x, 16.2 - h / 2 - (i - 1) * 0.08, 0), P.red, M.Fabric, V3(0, wobble[i], 0))
	end
	b:box("ClothHem", V3(7.0, 0.25, 0.2), V3(3.8, 16.25, 0), P.brass, M.Metal)
	b:box("ClothBack", V3(2.4, 0.5, 0.06), V3(3.5, 14.0, 0.12), P.cream, M.Fabric)
	for _, y in ipairs({ 16.0, 12.5 }) do
		b:box("PoleClip_" .. y, V3(0.7, 0.3, 0.7), V3(0.2, y, 0), P.brass, M.Metal)
	end

	-- lone-star emblem: five crossing blades
	for i = 0, 4 do
		b:box("StarBlade_" .. (i + 1), V3(0.3, 2.5, 0.05), V3(3.4, 14.0, -0.17), P.cream, M.SmoothPlastic, V3(0, 0, i * 36))
	end
end

----------------------------------------------------------------------
-- MERCHANT  (small open trading stall with striped awning)
----------------------------------------------------------------------
local function buildMerchant(b)
	local P = PAL

	b:box("Rug", V3(8.4, 0.12, 6.4), V3(0, 0.06, 0.2), P.red, M.Fabric)
	b:box("RugTrim", V3(7.2, 0.14, 5.2), V3(0, 0.07, 0.2), P.tan, M.Fabric)

	-- posts + awning beams
	for _, s in ipairs(SIDES) do
		local n = sideName(s)
		b:box("PostFront_" .. n, V3(0.5, 6.6, 0.5), V3(s * 4.0, 3.3, -2.8), P.woodDark, M.Wood)
		b:box("PostRear_" .. n, V3(0.5, 7.6, 0.5), V3(s * 4.0, 3.8, 3.0), P.woodDark, M.Wood)
	end
	b:box("BeamFront", V3(9.0, 0.35, 0.35), V3(0, 6.5, -2.8), P.woodDark, M.Wood)
	b:box("BeamRear", V3(9.0, 0.35, 0.35), V3(0, 7.55, 3.0), P.woodDark, M.Wood)

	-- striped awning + scalloped valance
	local tilt = V3(-8.6, 0, 0)
	for i = 0, 7 do
		local x = -3.85 + i * 1.1
		local col = (i % 2 == 0) and P.rust or P.cream
		b:box("Awning_" .. (i + 1), V3(1.1, 0.18, 6.9), V3(x, 7.15, 0.1), col, M.Fabric, tilt)
		b:box("Valance_" .. (i + 1), V3(1.1, 0.7, 0.1), V3(x, 6.2, -3.3), col, M.Fabric, nil)
	end

	-- back wall + shelves + goods
	b:box("BackWall", V3(8.2, 6.0, 0.3), V3(0, 3.0, 3.3), P.woodDark, M.WoodPlanks)
	b:box("ShelfLow", V3(7.2, 0.25, 1.2), V3(0, 2.9, 2.6), P.wood, M.Wood)
	b:box("ShelfHigh", V3(7.2, 0.25, 1.2), V3(0, 4.6, 2.6), P.wood, M.Wood)
	b:cyl("Jar_Amber", "y", 0.9, 0.6, V3(-2.6, 3.5, 2.6), P.glowAmber, M.Neon, nil, { NoShadow = true })
	b:cyl("Jar_Mint", "y", 0.9, 0.6, V3(2.4, 5.2, 2.6), P.glowMint, M.Neon, nil, { NoShadow = true })
	b:cyl("Jar_Glass", "y", 0.9, 0.6, V3(-1.2, 5.2, 2.6), P.glass, M.Glass, nil, { T = 0.4 })
	b:box("GoodsCrate", V3(1.3, 0.9, 1.0), V3(1.3, 3.45, 2.6), P.woodPale, M.WoodPlanks)
	b:box("GoodsBolt", V3(2.2, 0.8, 0.8), V3(-2.3, 5.1, 2.6), P.teal, M.Fabric)

	-- counter
	b:box("CounterBody", V3(6.4, 2.4, 1.5), V3(0, 1.2, -1.4), P.wood, M.WoodPlanks)
	b:box("CounterTop", V3(6.8, 0.25, 1.9), V3(0, 2.52, -1.4), P.woodDark, M.Wood)
	local sign = b:box("CounterSign", V3(3.4, 0.9, 0.1), V3(0, 1.4, -2.18), P.rustDark, M.Metal)
	label(sign, "TRADE", Enum.NormalId.Front, P.cream, Enum.Font.Antique)
	b:box("Ledger", V3(0.9, 0.12, 1.2), V3(-2.4, 2.71, -1.5), P.leatherDark, M.Leather)
	b:box("CounterCrate", V3(1.2, 1.0, 1.0), V3(2.5, 3.15, -1.5), P.woodPale, M.WoodPlanks)

	-- brass trade scale
	b:cyl("ScaleBase", "y", 0.8, 0.5, V3(0.6, 3.0, -1.4), P.brass, M.Metal)
	b:box("ScaleBeam", V3(1.9, 0.1, 0.1), V3(0.6, 3.45, -1.4), P.brass, M.Metal)
	b:cyl("ScalePanL", "y", 0.08, 0.6, V3(-0.3, 3.1, -1.4), P.brass, M.Metal)
	b:cyl("ScalePanR", "y", 0.08, 0.6, V3(1.5, 3.1, -1.4), P.brass, M.Metal)

	-- hanging lantern
	b:box("LanternCord", V3(0.06, 1.1, 0.06), V3(2.9, 5.9, -2.2), P.black, M.Fabric)
	local lantern = b:cyl("Lantern", "y", 0.9, 0.7, V3(2.9, 5.0, -2.2), P.glowAmber, M.Neon, nil, { NoShadow = true })
	b:light(lantern, "Point", P.glowAmber, 1.3, 20)

	-- hanging pots
	for i = 1, 3 do
		b:ball("HangingPot_" .. i, 0.9, V3(-2.5 + i * 1.5, 7.0, 2.85), P.brass, M.Metal)
	end

	-- side stock: barrels, crates, stool
	b:cyl("Barrel_A", "y", 2.4, 1.7, V3(-3.4, 1.2, -0.2), P.olive, M.CorrodedMetal)
	b:cyl("Barrel_B", "y", 2.4, 1.7, V3(-3.4, 1.2, 1.6), P.rustDark, M.CorrodedMetal)
	b:box("Crate_A", V3(1.8, 1.8, 1.8), V3(3.3, 0.9, 1.2), P.wood, M.WoodPlanks)
	b:box("Crate_B", V3(1.5, 1.5, 1.5), V3(3.4, 2.55, 1.2), P.woodPale, M.WoodPlanks, V3(0, 14, 0))
	b:cyl("Stool", "y", 1.4, 1.0, V3(1.0, 0.7, 1.4), P.woodDark, M.Wood)
end

----------------------------------------------------------------------
-- CRATE  (breakable wooden salvage crate)
----------------------------------------------------------------------
local function buildCrate(b, cf)
	local P = PAL
	local pos = cf.Position
	local rng = Random.new(math.floor(pos.X * 31 + pos.Z * 17 + pos.Y * 7))
	local wood = jitter(P.wood, rng, 0.10)
	local woodDark = jitter(P.woodDark, rng, 0.08)
	local plank = jitter(P.woodPale, rng, 0.10)

	b:box("Core", V3(2.7, 2.7, 2.7), V3(0, 1.5, 0), wood, M.WoodPlanks)
	for _, sx in ipairs(SIDES) do
		for _, sz in ipairs(SIDES) do
			b:box("Post", V3(0.4, 3.0, 0.4), V3(sx * 1.3, 1.5, sz * 1.3), woodDark, M.Wood)
		end
	end
	for i = -1, 1 do
		b:box("LidSlat", V3(3.0, 0.25, 0.9), V3(0, 2.9, i * 1.0), jitter(plank, rng, 0.06), M.WoodPlanks, V3(0, rng:NextNumber(-2, 2), 0))
	end
	-- diagonal braces on all four faces
	b:box("BraceFront", V3(3.1, 0.35, 0.12), V3(0, 1.5, -1.43), plank, M.Wood, V3(0, 0, 42))
	b:box("BraceBack", V3(3.1, 0.35, 0.12), V3(0, 1.5, 1.43), plank, M.Wood, V3(0, 0, -42))
	b:box("BraceLeft", V3(0.12, 0.35, 3.1), V3(-1.43, 1.5, 0), plank, M.Wood, V3(42, 0, 0))
	b:box("BraceRight", V3(0.12, 0.35, 3.1), V3(1.43, 1.5, 0), plank, M.Wood, V3(-42, 0, 0))
	-- rusty straps
	b:box("StrapLow", V3(3.12, 0.3, 3.12), V3(0, 0.55, 0), P.darkSteel, M.CorrodedMetal)
	b:box("StrapHigh", V3(3.12, 0.3, 3.12), V3(0, 2.45, 0), P.darkSteel, M.CorrodedMetal)
	b:box("StencilTag", V3(1.0, 0.7, 0.05), V3(0.4, 1.55, -1.5), P.cream, M.SmoothPlastic)

	b:attr("Breakable", true)
end

----------------------------------------------------------------------
-- public API
----------------------------------------------------------------------
local BUILDERS = {
	Buggy = { fn = buildBuggy, budget = 100 },
	Truck = { fn = buildTruck, budget = 100 },
	Cache = { fn = buildCache, budget = 14 },
	Locker = { fn = buildLocker },
	Atlas = { fn = buildAtlas, scale = 0.5 },
	Flag = { fn = buildFlag },
	Merchant = { fn = buildMerchant },
	Crate = { fn = buildCrate },
}

local LOOKUP = {}
for name in pairs(BUILDERS) do
	LOOKUP[string.lower(name)] = name
end

Props.Kinds = { "Buggy", "Truck", "Cache", "Locker", "Atlas", "Flag", "Merchant", "Crate" }
Props.PartBudget = { Buggy = 100, Truck = 100, Cache = 14 }

-- Returns an unparented Model (PrimaryPart = invisible Root at ground level, pivot = cf).
function Props.create(kind: string, cf: CFrame): Model
	local key = LOOKUP[string.lower(tostring(kind))]
	if not key then
		error(("Props.create: unknown kind '%s'"):format(tostring(kind)), 2)
	end
	cf = cf or CFrame.new()
	local def = BUILDERS[key]
	local b = Builder.new(key, cf, def.budget, def.scale)
	def.fn(b, cf)
	if b.skipped > 0 then
		warn(("Props.create(%s): part budget %d hit, %d parts skipped"):format(key, def.budget or 0, b.skipped))
	end
	if key == "Buggy" or key == "Truck" then
		b:attr("DriverSeat", Vector3.new(0, 2, 0))
		b:attr("PassengerSeat", Vector3.new(0, 2, 2.5))
	end
	return b.model
end

return Props
