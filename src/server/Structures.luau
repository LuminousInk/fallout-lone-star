--!nonstrict
--[[
	Structures.luau - Fallout Lone Star settlement building kit.

	Structures.create(id, cf, tier) -> Model

	Original weathered-teal + tungsten desert scrapyard design language, built
	only from Parts and built-in Materials. Everything is anchored, grounded on a
	0.15-stud pad (Y=0 floor), faces -Z, and stays inside the footprint listed:

	 1 scrap barricade 10x2      7 apartments 14x12     13 greenhouse 12x10
	 2 reinforced wall 10x2      8 well 6x6             14 trading post 12x9
	 3 gate (open) 12x3          9 water purifier 9x7   15 clinic 12x9
	 4 watchtower 9x9           10 generator 7x5        16 ammo factory 10x10
	 5 arc turret 5x5           11 solar panels 9x7     17 equipment forge 12x10
	 6 homestead 12x10              12 battery bank 6x5     18 garage 16x13
	19 relay pole 2x2

	Tier 1 = basic, tier 2 = upgraded (lamps, trim, extra plating),
	tier 3 = fortified (spikes, banners, beacons). Coach homes include player-scale interiors.
]]

local Structures = {}

local M = Enum.Material
local function v(x, y, z)
	return Vector3.new(x, y, z)
end
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local C = {
	teal = rgb(38, 116, 118),
	tealDark = rgb(24, 70, 76),
	tealWorn = rgb(92, 142, 134),
	tealPale = rgb(130, 172, 160),
	plaster = rgb(172, 194, 184),
	tungsten = rgb(78, 82, 88),
	tungstenDark = rgb(44, 47, 52),
	tungstenLight = rgb(128, 133, 138),
	rust = rgb(142, 78, 46),
	rustDark = rgb(98, 54, 36),
	brick = rgb(132, 84, 62),
	adobe = rgb(170, 134, 98),
	sand = rgb(196, 170, 128),
	wood = rgb(118, 86, 56),
	woodDark = rgb(78, 56, 38),
	black = rgb(24, 25, 28),
	amber = rgb(255, 178, 66),
	cyan = rgb(96, 232, 226),
	red = rgb(226, 62, 50),
	fire = rgb(255, 120, 40),
	copper = rgb(184, 112, 64),
	glass = rgb(126, 196, 196),
	solar = rgb(18, 40, 78),
	concrete = rgb(140, 136, 126),
	slab = rgb(128, 120, 106),
	slabDark = rgb(96, 90, 82),
	stone = rgb(138, 128, 112),
	stoneDark = rgb(108, 100, 90),
	soil = rgb(70, 52, 40),
	plant = rgb(92, 150, 72),
	water = rgb(40, 98, 114),
	cream = rgb(222, 212, 184),
}

local function rotCF(r)
	return CFrame.Angles(math.rad(r.X), math.rad(r.Y), math.rad(r.Z))
end

--------------------------------------------------------------------------------
-- Builder: places parts in the structure's local space (X width, Z depth,
-- Y up, -Z front) and transforms them by the world cframe.
--------------------------------------------------------------------------------
local Builder = {}
Builder.__index = Builder

function Builder.new(cf, tier, name)
	local self = setmetatable({}, Builder)
	self.cf = cf
	self.tier = tier
	self.model = Instance.new("Model")
	self.model.Name = name
	return self
end

function Builder:part(name, size, lcf, mat, col, solid)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = self.cf * lcf
	p.Material = mat
	p.Color = col
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if solid == nil then
		solid = math.max(size.X, size.Y, size.Z) >= 0.5
	end
	p.CanCollide = solid
	p.Parent = self.model
	return p
end

function Builder:box(name, size, pos, mat, col, rot, solid)
	local lcf = CFrame.new(pos)
	if rot then
		lcf = lcf * rotCF(rot)
	end
	return self:part(name, size, lcf, mat, col, solid)
end

-- axis: "x" | "y" | "z" (length direction)
function Builder:cyl(name, len, dia, pos, axis, mat, col, solid)
	local r = CFrame.identity
	if axis == "y" then
		r = CFrame.Angles(0, 0, math.pi / 2)
	elseif axis == "z" then
		r = CFrame.Angles(0, math.pi / 2, 0)
	end
	local p = self:part(name, v(len, dia, dia), CFrame.new(pos) * r, mat, col, solid)
	p.Shape = Enum.PartType.Cylinder
	return p
end

function Builder:ball(name, dia, pos, mat, col, solid)
	local p = self:part(name, v(dia, dia, dia), CFrame.new(pos), mat, col, solid)
	p.Shape = Enum.PartType.Ball
	return p
end

-- square beam between two local points
function Builder:beam(name, a, b, t, mat, col, solid)
	local d = b - a
	if d.Magnitude < 0.01 then
		return nil
	end
	local up = Vector3.yAxis
	if math.abs(d.Unit.Y) > 0.99 then
		up = Vector3.xAxis
	end
	return self:part(name, v(t, t, d.Magnitude), CFrame.lookAt((a + b) / 2, b, up), mat, col, solid)
end

function Builder:truss(name, size, pos, col)
	local p = Instance.new("TrussPart")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = self.cf * CFrame.new(pos)
	p.Material = M.Metal
	p.Color = col
	p.Parent = self.model
	return p
end

-- ground pad = PrimaryPart (exact footprint, 0.15 thick)
function Builder:pad(w, d, mat, col)
	local p = self:box("Pad", v(w, 0.15, d), v(0, 0.075, 0), mat or M.Concrete, col or C.slab, nil, true)
	self.model.PrimaryPart = p
	return p
end

function Builder:sign(name, size, pos, text, bg, fg, rot, mat)
	local p = self:box(name, size, pos, mat or M.Metal, bg, rot, false)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.Parent = p
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextColor3 = fg
	lbl.TextScaled = true
	lbl.Font = Enum.Font.GothamBlack
	lbl.Parent = gui
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.12, 0)
	pad.PaddingBottom = UDim.new(0.12, 0)
	pad.PaddingLeft = UDim.new(0.04, 0)
	pad.PaddingRight = UDim.new(0.04, 0)
	pad.Parent = lbl
	return p
end

function Builder:lamp(name, pos, col, range)
	local p = self:ball(name, 0.4, pos, M.Neon, col, false)
	local l = Instance.new("PointLight")
	l.Color = col
	l.Range = range or 14
	l.Brightness = 0.9
	l.Shadows = false
	l.Parent = p
	return p
end

function Builder:window(pos, w, h, rot)
	local base = CFrame.new(pos)
	if rot then
		base = base * rotCF(rot)
	end
	self:part("WindowFrame", v(w + 0.3, h + 0.3, 0.14), base * CFrame.new(0, 0, -0.02), M.Metal, C.tungstenDark)
	local g = self:part("WindowGlass", v(w, h, 0.1), base * CFrame.new(0, 0, -0.08), M.Glass, C.glass)
	g.Transparency = 0.4
	g.Reflectance = 0.12
end

-- door set into a solid wall (frame, leaf, knob)
function Builder:door(pos, w, h, col)
	local base = CFrame.new(pos)
	self:part("DoorFrame", v(w + 0.4, h + 0.25, 0.2), base * CFrame.new(0, 0.125, 0.04), M.Metal, C.tungstenDark)
	self:part("Door", v(w, h, 0.12), base * CFrame.new(0, 0, -0.06), M.DiamondPlate, col or C.tealWorn)
	self:part("DoorKnob", v(0.14, 0.14, 0.14), base * CFrame.new(w * 0.35, 0, -0.16), M.Metal, C.amber, false)
end

function Builder:crate(pos, s, rot)
	local c = pos + v(0, s * 0.4, 0)
	self:box("Crate", v(s, s * 0.8, s), c, M.WoodPlanks, C.wood, rot)
	self:box("CrateBand", v(s * 1.04, s * 0.12, s * 1.04), c, M.Metal, C.tungstenDark, rot, false)
end

function Builder:barrel(pos, col)
	local c = pos + v(0, 0.55, 0)
	self:cyl("Barrel", 1.1, 0.8, c, "y", M.Metal, col or C.rust)
	self:cyl("BarrelBand", 0.12, 0.86, c, "y", M.Metal, C.tungstenDark, false)
end

-- alternating amber/black hazard blocks along X, centered on pos
function Builder:hazard(pos, n, w, h, t)
	for i = 1, n do
		local x = pos.X + (i - (n + 1) / 2) * w
		self:box("Hazard", v(w, h, t), v(x, pos.Y, pos.Z), M.Metal, (i % 2 == 1) and C.amber or C.black, nil, false)
	end
end

--------------------------------------------------------------------------------
-- Builders. Each receives (b, tier).
--------------------------------------------------------------------------------
local B = {}

-- 1 SCRAP BARRICADE 10x2 ------------------------------------------------------
B[1] = function(b, t)
	b:pad(10, 2)
	for _, x in {-4.6, 4.6} do
		b:box("Post", v(0.6, 3.4, 0.8), v(x, 1.7, 0.15), M.Metal, C.tungstenDark)
		b:box("PostCap", v(0.85, 0.2, 1.0), v(x, 3.5, 0.15), M.DiamondPlate, C.tungsten)
	end
	local hs = {2.4, 3.0, 2.2}
	local xs = {-3.0, 0, 3.0}
	for i = 1, 3 do
		local h = hs[i]
		b:box("Sheet", v(2.9, h, 0.3), v(xs[i], h / 2, 0.3), M.DiamondPlate, (i == 2) and C.teal or C.tealWorn, v(0, (i - 2) * 3, 0))
		b:box("RustPatch", v(1.1, 0.7, 0.05), v(xs[i] + (i - 2) * 0.4, h * 0.55, 0.06), M.CorrodedMetal, C.rust, nil, false)
	end
	b:beam("Rebar", v(-4.4, 0.4, -0.05), v(-1.6, 3.2, -0.05), 0.16, M.Metal, C.rustDark)
	b:beam("Rebar", v(4.4, 0.4, -0.05), v(1.6, 3.2, -0.05), 0.16, M.Metal, C.rustDark)
	b:cyl("TopPipe", 8.6, 0.28, v(0, 3.3, -0.12), "x", M.Metal, C.rustDark)
	for _, x in {-1.9, 1.9} do
		b:cyl("Tire", 0.7, 1.5, v(x, 0.75, -0.55), "z", M.Slate, C.black)
		b:cyl("TireHub", 0.72, 0.6, v(x, 0.75, -0.55), "z", M.Metal, C.tungstenLight, false)
	end
	for _, x in {-3.6, 3.7} do
		local c = v(x, 0.75, -0.35)
		for _, d in {v(1, 1, 0), v(-1, 1, 0), v(0, 1, 0.6)} do
			local u = d.Unit * 0.85
			b:beam("Hedgehog", c - u, c + u, 0.2, M.Metal, C.rustDark)
		end
	end
	if t >= 2 then
		b:cyl("WireCoil", 8.6, 0.38, v(0, 3.75, 0.1), "x", M.Metal, C.black, false)
		b:lamp("PostLamp", v(-4.6, 3.95, -0.2), C.amber)
		b:box("Plate", v(2.4, 0.9, 0.06), v(-3.0, 1.0, 0.0), M.DiamondPlate, C.tungsten, nil, false)
	end
	if t >= 3 then
		for i = 0, 6 do
			local x = -4 + i * 1.33
			b:beam("Barb", v(x, 3.55, 0.15), v(x + 0.25, 4.1, -0.2), 0.08, M.Metal, C.black, false)
		end
		b:sign("HaltSign", v(1.8, 0.6, 0.06), v(0, 1.9, -0.02), "HALT", C.black, C.amber)
		for _, x in {-1.0, 0.3, 1.6} do
			b:box("Sandbag", v(1.1, 0.45, 0.55), v(x, 0.38, 0.78), M.Fabric, C.sand, v(0, (x - 0.3) * 4, 0))
		end
	end
end

-- 2 REINFORCED WALL 10x2 -------------------------------------------------------
B[2] = function(b, t)
	b:pad(10, 2)
	b:box("Footing", v(9.8, 0.6, 1.8), v(0, 0.45, 0), M.Concrete, C.concrete)
	for i = 0, 4 do
		b:box("Plate", v(1.8, 3.4, 0.5), v(-4 + i * 2, 2.45, 0), M.Metal, (i % 2 == 0) and C.tungsten or C.tealDark)
	end
	for _, x in {-4.78, -3, -1, 1, 3, 4.78} do
		b:box("Pillar", v(0.4, 4.3, 0.9), v(x, 2.3, 0), M.DiamondPlate, C.tungstenLight)
	end
	b:box("Cap", v(9.9, 0.3, 1.3), v(0, 4.6, 0), M.Metal, C.teal)
	b:box("HazardBand", v(9.4, 0.3, 0.25), v(0, 3.7, -0.375), M.Metal, C.amber)
	b:box("RustPatch", v(1.1, 0.9, 0.06), v(-2, 1.7, -0.28), M.CorrodedMetal, C.rust, nil, false)
	b:box("RustPatch", v(1.3, 0.7, 0.06), v(2, 2.4, -0.28), M.CorrodedMetal, C.rustDark, nil, false)
	b:box("RustPatch", v(0.9, 1.0, 0.06), v(0, 1.4, -0.28), M.CorrodedMetal, C.rust, nil, false)
	for _, x in {-3, 0, 3} do
		b:beam("Strut", v(x, 0.4, 0.9), v(x, 3.7, 0.3), 0.22, M.Metal, C.rustDark)
	end
	if t >= 2 then
		b:sign("WallSign", v(3.2, 0.8, 0.06), v(1.0, 2.3, -0.5), "SECTOR WALL", C.tealDark, C.amber)
		b:cyl("RazorCoil", 9.6, 0.4, v(0, 4.95, 0), "x", M.Metal, C.black, false)
		b:lamp("WallLamp", v(-4.7, 5.05, 0), C.amber)
		b:lamp("WallLamp", v(4.7, 5.05, 0), C.amber)
	end
	if t >= 3 then
		for _, x in {-4, -2, 0, 2, 4} do
			b:beam("Spike", v(x, 4.75, -0.35), v(x, 5.5, -0.65), 0.14, M.Metal, C.tungstenDark)
		end
		b:box("ArmorStrip", v(9.4, 0.25, 0.1), v(0, 1.3, -0.3), M.DiamondPlate, C.tungsten, nil, false)
	end
end

-- 3 GATE (OPEN PASSAGE) 12x3 -----------------------------------------------------
B[3] = function(b, t)
	b:pad(12, 3)
	for _, s in {-1, 1} do
		local x = s * 5.2
		b:box("PylonBase", v(1.6, 0.5, 2.8), v(x, 0.4, 0), M.Concrete, C.concrete)
		b:box("Pylon", v(1.4, 4.8, 2.4), v(x, 3.05, 0), M.DiamondPlate, C.tealDark)
		b:box("PylonCap", v(1.6, 0.3, 2.6), v(x, 5.6, 0), M.DiamondPlate, C.tungsten)
		b:box("PylonPanel", v(1.1, 3.0, 0.1), v(x, 3.0, -1.25), M.Metal, C.teal)
		b:box("PylonHazard", v(1.1, 0.35, 0.08), v(x, 1.2, -1.32), M.Metal, C.amber, nil, false)
		b:box("LampHousing", v(0.5, 0.5, 0.5), v(x, 6.0, -1.0), M.Metal, C.tungstenDark)
		b:lamp("GateLamp", v(x, 6.0, -1.3), C.amber)
		-- open gate leaf folded against the pylon (passage stays clear)
		b:box("GateLeaf", v(0.16, 3.5, 2.4), v(s * 4.3, 1.95, 0), M.DiamondPlate, C.tealWorn)
		b:box("LeafRib", v(0.26, 0.25, 2.5), v(s * 4.3, 1.0, 0), M.Metal, C.tungsten, nil, false)
		b:box("LeafRib", v(0.26, 0.25, 2.5), v(s * 4.3, 3.0, 0), M.Metal, C.tungsten, nil, false)
		b:beam("LeafBrace", v(s * 4.18, 0.5, -1.1), v(s * 4.18, 3.4, 1.1), 0.14, M.Metal, C.rustDark)
		b:box("Hinge", v(0.25, 0.5, 0.3), v(s * 4.38, 0.9, -1.15), M.Metal, C.tungstenDark, nil, false)
		b:box("Hinge", v(0.25, 0.5, 0.3), v(s * 4.38, 3.0, -1.15), M.Metal, C.tungstenDark, nil, false)
	end
	b:box("Lintel", v(11.2, 0.9, 1.6), v(0, 5.9, 0), M.Metal, C.teal)
	b:box("TopTruss", v(11.6, 0.25, 1.9), v(0, 6.5, 0), M.Metal, C.tungstenDark)
	b:sign("GateSign", v(5.4, 0.7, 0.08), v(0, 5.9, -0.84), "LONE STAR YARD", C.tealDark, C.amber)
	if t >= 2 then
		for _, x in {-2.5, 2.5} do
			b:beam("Chain", v(x, 5.45, -0.3), v(x, 4.95, -0.3), 0.06, M.Metal, C.tungstenDark, false)
			b:lamp("HangLamp", v(x, 4.75, -0.3), C.amber, 16)
		end
		for _, s in {-1, 1} do
			b:beam("Bracket", v(s * 4.6, 4.5, -0.9), v(s * 3.5, 5.45, -0.9), 0.2, M.Metal, C.tungsten)
		end
	end
	if t >= 3 then
		for i = 0, 4 do
			local x = -4 + i * 2
			b:beam("Spike", v(x, 6.6, -0.5), v(x, 7.4, -0.5), 0.14, M.Metal, C.tungstenDark)
		end
		for _, s in {-1, 1} do
			b:box("Banner", v(1.0, 2.0, 0.05), v(s * 3.2, 4.4, -0.9), M.Fabric, C.rust, nil, false)
		end
	end
end

-- 4 WATCHTOWER 9x9 ---------------------------------------------------------------
B[4] = function(b, t)
	b:pad(9, 9)
	for _, sx in {-3.5, 3.5} do
		for _, sz in {-3.5, 3.5} do
			b:box("Footing", v(1.3, 0.3, 1.3), v(sx, 0.3, sz), M.Concrete, C.concrete)
			b:box("Leg", v(0.7, 6.2, 0.7), v(sx, 3.25, sz), M.Metal, C.tungsten)
		end
	end
	for _, d in {1, -1} do
		b:beam("Brace", v(-3.5 * d, 0.6, -3.5), v(3.5 * d, 5.8, -3.5), 0.22, M.Metal, C.rustDark)
		b:beam("Brace", v(-3.5, 0.6, -3.5 * d), v(-3.5, 5.8, 3.5 * d), 0.22, M.Metal, C.rustDark)
		b:beam("Brace", v(3.5, 0.6, -3.5 * d), v(3.5, 5.8, 3.5 * d), 0.22, M.Metal, C.rustDark)
	end
	b:box("RingBeam", v(7, 0.3, 0.3), v(0, 3.2, -3.5), M.Metal, C.tungstenDark)
	b:box("RingBeam", v(0.3, 0.3, 7), v(-3.5, 3.2, 0), M.Metal, C.tungstenDark)
	b:box("RingBeam", v(0.3, 0.3, 7), v(3.5, 3.2, 0), M.Metal, C.tungstenDark)
	-- deck with a ladder hole at the back (x -1..1, z 2.4..4.3)
	b:box("Deck", v(8.6, 0.3, 6.6), v(0, 6.5, -0.9), M.DiamondPlate, C.tungsten)
	b:box("DeckSide", v(3.3, 0.3, 1.9), v(-2.65, 6.5, 3.35), M.DiamondPlate, C.tungsten)
	b:box("DeckSide", v(3.3, 0.3, 1.9), v(2.65, 6.5, 3.35), M.DiamondPlate, C.tungsten)
	b:truss("Ladder", v(2, 7.1, 2), v(0, 3.6, 3.3), C.tungstenLight)
	-- railings
	for _, x in {-4.2, 4.2} do
		b:box("RailPost", v(0.18, 1.0, 0.18), v(x, 7.15, -4.1), M.Metal, C.tungstenDark)
		b:box("RailPost", v(0.18, 1.0, 0.18), v(x, 7.15, 4.2), M.Metal, C.tungstenDark)
	end
	for _, y in {7.65, 7.15} do
		b:box("Rail", v(8.4, 0.14, 0.14), v(0, y, -4.1), M.Metal, C.tungstenDark, nil, false)
		b:box("Rail", v(0.14, 0.14, 8.3), v(-4.2, y, 0.05), M.Metal, C.tungstenDark, nil, false)
		b:box("Rail", v(0.14, 0.14, 8.3), v(4.2, y, 0.05), M.Metal, C.tungstenDark, nil, false)
	end
	b:box("Rail", v(2.9, 0.14, 0.14), v(-2.75, 7.65, 4.2), M.Metal, C.tungstenDark, nil, false)
	b:box("Rail", v(2.9, 0.14, 0.14), v(2.75, 7.65, 4.2), M.Metal, C.tungstenDark, nil, false)
	-- canopy
	for _, x in {-3.4, 3.4} do
		b:box("CanopyPost", v(0.25, 2.5, 0.25), v(x, 7.9, -3.4), M.Metal, C.tungsten)
		b:box("CanopyPost", v(0.25, 2.5, 0.25), v(x, 7.9, 0.6), M.Metal, C.tungsten)
	end
	b:box("Canopy", v(8.4, 0.25, 5.2), v(0, 9.3, -1.4), M.DiamondPlate, C.teal, v(-4, 0, 0))
	b:box("Shield", v(6.8, 1.1, 0.2), v(0, 7.2, -3.4), M.Metal, C.tealDark)
	b:sign("TowerSign", v(2.6, 0.7, 0.06), v(-1.9, 7.2, -3.53), "RIDGE WATCH", C.tealDark, C.amber)
	b:box("LightBase", v(0.7, 0.4, 0.7), v(2.3, 7.95, -3.4), M.Metal, C.tungstenDark)
	b:cyl("Searchlight", 1.1, 0.8, v(2.3, 8.55, -3.6), "z", M.Metal, C.tungsten)
	b:cyl("SearchLens", 0.1, 0.7, v(2.3, 8.55, -4.17), "z", M.Neon, C.amber, false)
	if t >= 2 then
		for _, p in {v(-2.6, 6.88, -2.8), v(-1.5, 6.88, -2.8), v(-2.05, 7.3, -2.8)} do
			b:box("Sandbag", v(1.1, 0.45, 0.6), p, M.Fabric, C.sand)
		end
		b:lamp("DeckLamp", v(0, 8.75, -1.4), C.amber, 20)
	end
	if t >= 3 then
		b:cyl("Mast", 2.6, 0.18, v(-3.4, 10.7, -3.4), "y", M.Metal, C.tungstenDark)
		b:lamp("Beacon", v(-3.4, 12.1, -3.4), C.red, 30)
		b:box("Flag", v(0.05, 0.9, 1.2), v(-3.4, 11.5, -2.7), M.Fabric, C.teal, nil, false)
		b:box("Visor", v(7, 0.15, 0.9), v(0, 7.85, -3.8), M.Metal, C.tungsten, v(-20, 0, 0), false)
		b:sign("HazardPlate", v(1.2, 0.6, 0.06), v(3.2, 7.2, -3.53), "ARMED", C.black, C.red)
	end
end

-- 5 ARC TURRET 5x5 ----------------------------------------------------------------
B[5] = function(b, t)
	b:pad(5, 5)
	b:cyl("Plinth", 0.5, 4.2, v(0, 0.4, 0), "y", M.DiamondPlate, C.tungsten)
	b:cyl("PlinthPaint", 0.08, 3.4, v(0, 0.69, 0), "y", M.Metal, C.teal, false)
	b:cyl("Pedestal", 1.4, 1.6, v(0, 1.35, 0), "y", M.Metal, C.tungstenDark)
	for _, sx in {-1, 1} do
		for _, sz in {-1, 1} do
			b:beam("Strut", v(sx * 0.65, 1.0, sz * 0.65), v(sx * 1.6, 0.65, sz * 1.6), 0.28, M.Metal, C.tungsten)
		end
	end
	b:cyl("Turntable", 0.3, 2.5, v(0, 2.2, 0), "y", M.Metal, C.tealDark)
	b:box("Body", v(2.0, 1.2, 2.0), v(0, 2.95, 0), M.Metal, C.teal)
	b:ball("Dome", 1.6, v(0, 3.55, 0.3), M.Metal, C.tealWorn)
	b:box("Visor", v(2.2, 0.2, 0.9), v(0, 3.7, -0.95), M.Metal, C.tealDark, v(-20, 0, 0))
	for _, x in {-0.5, 0.5} do
		b:cyl("Emitter", 1.4, 0.35, v(x, 3.0, -1.6), "z", M.Metal, C.tungsten)
		for _, z in {-1.25, -1.65, -2.05} do
			b:cyl("Coil", 0.2, 0.7, v(x, 3.0, z), "z", M.Metal, C.copper)
		end
		b:ball("ArcTip", 0.3, v(x, 3.0, -2.35), M.Neon, C.cyan, false)
	end
	b:beam("Arc", v(-0.5, 3.0, -2.35), v(0.5, 3.0, -2.35), 0.06, M.Neon, C.cyan, false)
	for _, x in {-1.3, 1.3} do
		b:box("PowerCell", v(0.5, 1.0, 1.4), v(x, 2.9, 0.2), M.Metal, C.tungstenDark)
		b:box("CellGlow", v(0.06, 0.7, 0.12), v(x * 1.2, 2.9, -0.2), M.Neon, C.cyan, nil, false)
	end
	b:beam("Antenna", v(0.8, 3.5, 0.7), v(0.9, 5.2, 0.8), 0.07, M.Metal, C.tungstenLight, false)
	b:lamp("AntennaLamp", v(0.9, 5.3, 0.8), C.amber, 10)
	b:sign("ArcLabel", v(1.0, 0.35, 0.05), v(0, 2.5, -1.03), "ARC-5", C.black, C.cyan)
	if t >= 2 then
		b:beam("Arc", v(-0.5, 3.0, -2.35), v(0, 3.3, -2.38), 0.05, M.Neon, C.cyan, false)
		b:beam("Arc", v(0, 3.3, -2.38), v(0.5, 3.0, -2.35), 0.05, M.Neon, C.cyan, false)
		for _, sx in {-1, 1} do
			for _, sz in {-1, 1} do
				b:box("Sandbag", v(1.1, 0.5, 0.6), v(sx * 1.9, 0.4, sz * 1.9), M.Fabric, C.sand, v(0, 45, 0))
			end
		end
	end
	if t >= 3 then
		b:cyl("TopEmitter", 1.2, 0.3, v(0, 4.1, -0.7), "z", M.Metal, C.tungsten)
		b:cyl("TopCoil", 0.2, 0.62, v(0, 4.1, -0.95), "z", M.Metal, C.copper)
		b:ball("TopTip", 0.3, v(0, 4.1, -1.35), M.Neon, C.cyan, false)
	end
end

-- Retired coach shells sit on cribbing. The open center aisle and doorway
-- keep the same clearance after both upgrades, even on an occupied lot.
local function housing(b,t,apartments)
	local w,d=if apartments then 14 else 12,if apartments then 12 else 10
	local x,z=w/2-.68,d/2-.94
	local trim=if apartments then C.brick else C.teal
	local paint=if t==1 then C.rustDark else trim
	local dark=if apartments then C.rustDark else C.tealDark
	local roof=if apartments then 14.94 else 7.92
	b:pad(w,d,M.Concrete,C.slabDark)
	b:box("Deck",v(2*x+.6,.34,2*z+.74),v(0,.32,0),M.WoodPlanks,C.wood)
	b:box("Threshold",v(4.35,.21,.54),v(0,.25,-z-.64),M.DiamondPlate,C.tungsten)
	b:box("Rear",v(2*x,7.23,.3),v(0,4.09,z),M.WoodPlanks,C.woodDark)
	local function skin(name,size,point,mat,color,rotate)
		return b:box(name,size,point,mat,color,rotate,false)
	end
	for _,s in {-1,1} do
		local xc=s*x
		local middle=s*(x+2.26)*.5
		local width=x-2.26
		b:box("Coach end",v(.25,7.24,2*z+.26),v(xc,4.08,0),M.CorrodedMetal,paint)
		for _,rib in {-z+.17,z-.17} do
			skin("Upright",v(.33,roof-.4,.38),v(xc,roof*.5+.17,rib),M.Metal,C.tungstenDark)
		end
		skin("Sill",v(.15,.52,2*z),v(s*(x+.17),.94,0),M.Metal,C.tungstenDark)
		skin("Belt",v(.1,.28,2*z),v(s*(x+.16),5.87,0),M.Metal,C.cream)
		for _,rib in {-.54,0,.54} do
			skin("Pressed rib",v(.12,5.58,.18),v(s*(x+.18),3.66,z*rib),M.Metal,paint)
		end
		-- Two small glazed windows flank a 4.52-stud clear opening.
		b:box("Wainscot",v(width,2.85,.28),v(middle,1.9,-z),M.WoodPlanks,paint)
		b:box("Frieze",v(width,2.1,.28),v(middle,6.65,-z),M.Metal,paint)
		for _,side in {-1,1} do
			b:box("Jamb",v(.36,2.31,.28),v(middle+side*(width-.36)/2,4.46,-z),M.Metal,C.tungstenDark)
		end
		local glass=b:box("Window",v(width-.68,2.32,.13),v(middle,4.45,-z),M.Glass,C.glass)
		glass.Transparency=.53 glass.Reflectance=.09
		skin("Mullion",v(.09,2.42,.14),v(middle,4.46,-z-.11),M.Metal,C.tungsten)
		skin("Window rail",v(width,.14,.24),v(middle,4.76,-z-.12),M.Metal,C.tungsten)
		skin("Window sill",v(width+.15,.17,.5),v(middle,3.29,-z-.12),M.Wood,C.wood)
		skin("Sliding rail",v(.22,6.89,.31),v(s*2.38,3.95,-z-.16),M.Metal,C.tungstenDark)
		skin("Stripe",v(width-.18,.28,.1),v(middle,5.87,-z-.17),M.Metal,C.cream)
		if t>1 then
			skin("Skirt",v(width-.12,1.14,.16),v(middle,1.22,-z-.16),M.DiamondPlate,C.tealDark)
			skin("Visor",v(width+.16,.13,.72),v(middle,5.69,-z-.48),M.Metal,C.sand,v(-16,0,0))
		end
	end
	b:box("Lintel",v(4.54,.52,.25),v(0,7.48,-z),M.Metal,C.tungstenDark)
	b:sign("Plate",v(3.94,.68,.09),v(0,7.49,-z-.22),if apartments then "LODGINGS" else "DUSTY REST",dark,C.cream)
	skin("Track",v(2*x+.3,.16,.23),v(0,7.91,-z-.26),M.Metal,C.black)
	-- A stripped coach has bunks against one wall. Restored homes can
	-- take a second set. Other fittings remain clear of both approaches.
	for _,side in {-1,1} do
		if side==1 and t==1 and not apartments then break end
		local cx=(x-1.22)*side
		for i=0,2 do
			local y=1.01+i*2.15
			b:box("Berth",v(2.02,.19,5.63),v(cx,y,.25),M.Metal,C.tungstenDark)
			skin("Quilt",v(1.93,.31,4.67),v(cx,y+.23,-.15),M.Fabric,if i==1 then C.brick else C.tealWorn)
			skin("Pillow",v(1.74,.37,1.03),v(cx,y+.3,2.49),M.Fabric,C.cream)
		end
		for _,endZ in {-2.46,2.95} do
			skin("Bunk post",v(.14,6.25,.14),v(cx-side*.92,3.58,endZ),M.Metal,C.tungsten)
		end
	end
	b:lamp("Shade",v(0,7.56,1.6),C.amber,12)
	if apartments then
		-- Closed upper coach, timber gallery and a row of dormer lights.
		b:box("Upper coach",v(2*x,7.04,2*z),v(0,11.17,0),M.WoodPlanks,C.adobe)
		b:box("Deck band",v(2*x+.55,.39,2*z+.38),v(0,7.99,0),M.Metal,C.tungsten)
		for i=-2,2 do
			local wx=i*2.42
			b:window(v(wx,11.71,-z-.05),1.68,2.34)
			skin("Transom",v(1.77,.13,.12),v(wx,12.05,-z-.26),M.Metal,C.cream)
		end
		for _,side in {-1,1} do
			for _,station in {-2.85,0,2.85} do
				b:window(v(side*(x+.02),11.71,station),1.72,2.34,v(0,-90*side,0))
			end
			skin("End stripe",v(.15,.53,2*z),v(side*(x+.06),9.2,0),M.Metal,C.brick)
		end
		skin("Band",v(2*x,.58,.15),v(0,9.2,-z-.14),M.Metal,C.brick)
		skin("Awning",v(2*x,.16,.73),v(0,13.23,-z-.52),M.Metal,C.tealDark,v(-11,0,0))
	end
	-- The shallow rolled roof has a flat center and two folded eaves.
	b:box("Roof",v(2*x+.88,.32,2*z+.73),v(0,roof,0),M.Metal,C.tungstenDark)
	skin("Crown",v(2*x+.78,.2,2*z-2.06),v(0,roof+.61,0),M.Metal,C.tungsten)
	for _,side in {-1,1} do
		skin("Eaves",v(2*x+.78,.19,1.55),v(0,roof+.4,side*(z-.31)),M.Metal,C.tungsten,v(16*side,0,0))
	end
	for i=-2,2 do
		skin("Roof seam",v(.11,.13,2*z-2),v(i*2.13,roof+.74,0),M.Metal,C.tungstenLight)
	end
	b:cyl("Flue",2.5,.52,v(-x+1.5,roof+1.77,z-1.45),"y",M.Metal,C.tungstenDark,false)
	b:cyl("Collar",.26,.78,v(-x+1.5,roof+2.78,z-1.45),"y",M.Metal,C.copper,false)
	if t>=2 then
		local tank=v(x-1.75,roof+1.65,1.36)
		b:cyl("Cistern",3.49,1.88,tank,"z",M.Metal,C.tealWorn,false)
		for _,offset in {-1.3,1.3} do
			b:cyl("Strap",.16,1.95,tank+v(0,0,offset),"z",M.Metal,C.tungstenDark,false)
		end
		skin("Drain",v(.21,roof+1.38,.21),v(x+.31,roof*.5+.82,-.63),M.Metal,C.copper)
		skin("Pipe",v(2.31,.22,.22),v(x-.74,roof+1.45,-.63),M.Metal,C.copper)
	end
	if t==3 then
		skin("Monitor",v(6.1,1.21,3.5),v(-.9,roof+1.3,-.47),M.Metal,C.teal)
		skin("Clerestory",v(5.7,.72,.14),v(-.9,roof+1.32,-2.24),M.Glass,C.glass)
		for i=-2,2 do
			skin("Divider",v(.13,.87,.17),v(-.9+i*1.11,roof+1.32,-2.32),M.Metal,C.tungstenDark)
		end
		skin("Cap",v(6.53,.17,3.93),v(-.9,roof+1.97,-.47),M.Metal,C.tungstenLight)
		for _,s in {-1,1} do
			local cx=s*(x+2.26)*.5
			skin("Planter",v(2.4,.62,.72),v(cx,2.9,-z-.54),M.WoodPlanks,C.wood)
			for i=-1,1 do
				skin("Succulent",v(.34,.8,.36),v(cx+i*.62,3.35,-z-.56),M.Grass,C.plant,v(0,0,-18*i))
			end
		end
	end
end

B[6] = function(b,t) housing(b,t,false) end
B[7] = function(b,t) housing(b,t,true) end

-- 8 WELL 6x6 ---------------------------------------------------------------------------
B[8] = function(b, t)
	b:pad(6, 6, M.Slate, C.slabDark)
	for k = 0, 7 do
		local a = math.rad(k * 45)
		b:box("WellStone", v(1.3, 1.2, 0.75), v(math.sin(a) * 1.55, 0.75, math.cos(a) * 1.55), M.Cobblestone, (k % 2 == 0) and C.stone or C.stoneDark, v(0, k * 45, 0))
	end
	local w = b:cyl("Water", 0.06, 2.3, v(0, 0.45, 0), "y", M.Glass, C.water, false)
	w.Transparency = 0.2
	w.Reflectance = 0.2
	for _, x in {-2.25, 2.25} do
		b:box("Post", v(0.35, 3.6, 0.35), v(x, 1.95, 0), M.WoodPlanks, C.woodDark)
	end
	b:box("Beam", v(4.9, 0.3, 0.3), v(0, 3.55, 0), M.WoodPlanks, C.woodDark)
	b:box("RoofL", v(2.9, 0.14, 2.6), v(-1.4, 4.15, 0), M.DiamondPlate, C.teal, v(0, 0, 27))
	b:box("RoofR", v(2.9, 0.14, 2.6), v(1.4, 4.15, 0), M.DiamondPlate, C.tealWorn, v(0, 0, -27))
	b:box("Ridge", v(0.35, 0.2, 2.7), v(0, 4.85, 0), M.Metal, C.tungstenDark, nil, false)
	b:cyl("Windlass", 4.2, 0.3, v(0, 3.0, 0), "x", M.Wood, C.wood)
	b:beam("CrankArm", v(2.1, 3.0, 0), v(2.1, 2.45, 0.55), 0.1, M.Metal, C.tungstenDark, false)
	b:cyl("CrankKnob", 0.35, 0.14, v(2.25, 2.45, 0.55), "x", M.Wood, C.woodDark, false)
	b:cyl("Rope", 1.6, 0.07, v(0, 2.2, 0), "y", M.Fabric, C.sand, false)
	b:cyl("Bucket", 0.5, 0.6, v(0, 1.15, 0), "y", M.Metal, C.rust, false)
	b:box("SignStake", v(0.15, 1.4, 0.15), v(-2.4, 0.85, -1.9), M.WoodPlanks, C.woodDark)
	b:sign("WellSign", v(1.6, 0.55, 0.08), v(-2.4, 1.75, -1.9), "CLEAN WATER", C.tealDark, C.cream)
	b:box("Trough", v(2.4, 0.6, 0.9), v(1.5, 0.45, -2.2), M.WoodPlanks, C.wood)
	local tw = b:box("TroughWater", v(2.1, 0.05, 0.65), v(1.5, 0.72, -2.2), M.Glass, C.water, nil, false)
	tw.Transparency = 0.25
	b:barrel(v(-2.2, 0.1, 2.0), C.rust)
	b:barrel(v(-1.0, 0.1, 2.3), C.teal)
	b:box("Rock", v(0.9, 0.5, 0.7), v(2.3, 0.35, 1.9), M.Slate, C.stoneDark, v(0, 20, 0))
	b:box("Rock", v(0.6, 0.4, 0.5), v(2.7, 0.3, 1.2), M.Slate, C.stone, v(0, -15, 0))
	b:box("Rock", v(0.7, 0.45, 0.6), v(-2.5, 0.32, -0.4), M.Slate, C.stone, v(0, 35, 0))
	if t >= 2 then
		b:lamp("WellLamp", v(1.2, 3.0, 0.4), C.amber, 14)
		for _, a in {0, 90, 180, 270} do
			local r = math.rad(a)
			b:box("RimCap", v(1.0, 0.15, 0.9), v(math.sin(r) * 1.55, 1.4, math.cos(r) * 1.55), M.Cobblestone, C.stone, v(0, a, 0), false)
		end
	end
	if t >= 3 then
		b:beam("Pipe", v(1.4, 0.7, -1.4), v(1.4, 0.7, -1.75), 0.22, M.Metal, C.copper)
		b:ball("Valve", 0.35, v(1.4, 0.95, -1.6), M.Metal, C.red, false)
		b:lamp("TroughLamp", v(2.6, 1.3, -2.2), C.cyan, 10)
	end
end

-- 9 WATER PURIFIER 9x7 ------------------------------------------------------------------
B[9] = function(b, t)
	b:pad(9, 7)
	for _, dx in {-1.1, 1.1} do
		for _, dz in {-1.1, 1.1} do
			b:box("TankLeg", v(0.3, 1.5, 0.3), v(-2.4 + dx, 0.9, 0.6 + dz), M.Metal, C.tungsten)
		end
	end
	b:cyl("Tank", 3.0, 3.2, v(-2.4, 3.15, 0.6), "y", M.Metal, C.teal)
	for _, y in {2.3, 3.15, 4.0} do
		b:cyl("TankBand", 0.14, 3.28, v(-2.4, y, 0.6), "y", M.Metal, C.tealDark, false)
	end
	b:cyl("TankLid", 0.4, 2.2, v(-2.4, 4.85, 0.6), "y", M.DiamondPlate, C.tungsten)
	b:truss("TankLadder", v(2, 4.6, 2), v(-2.4, 2.45, -1.6), C.tungstenLight)
	for _, x in {1.0, 2.5} do
		b:cyl("FilterColumn", 3.6, 1.1, v(x, 1.95, -1.3), "y", M.Metal, C.tealWorn)
		b:box("FilterGlow", v(0.18, 1.8, 0.06), v(x, 2.0, -1.87), M.Neon, C.cyan, nil, false)
		b:cyl("ColumnCap", 0.3, 0.7, v(x, 3.9, -1.3), "y", M.Metal, C.tungstenDark)
		b:cyl("Connector", 0.4, 0.26, v(x, 4.1, -1.3), "y", M.Metal, C.copper, false)
	end
	b:cyl("Manifold", 3.5, 0.32, v(0.85, 4.25, -1.3), "x", M.Metal, C.copper)
	b:beam("Elbow", v(-0.9, 4.25, -1.3), v(-1.3, 4.25, -0.5), 0.28, M.Metal, C.copper)
	b:box("PumpHouse", v(2.6, 1.5, 1.6), v(2.6, 0.9, 1.9), M.Metal, C.teal)
	b:box("PumpVent", v(0.9, 0.3, 0.9), v(2.6, 1.8, 1.9), M.DiamondPlate, C.tungsten)
	b:sign("PumpSign", v(2.2, 0.6, 0.06), v(2.6, 1.1, 1.07), "PURE H2O", C.tealDark, C.cyan)
	b:box("Cabinet", v(1.0, 1.8, 0.7), v(3.9, 1.05, -0.4), M.Metal, C.tungsten)
	b:box("CabinetScreen", v(0.6, 0.35, 0.05), v(3.9, 1.6, -0.77), M.Neon, C.cyan, nil, false)
	b:cyl("SpigotPipe", 1.0, 0.28, v(2.5, 0.95, -2.35), "z", M.Metal, C.copper)
	b:cyl("Spout", 0.4, 0.22, v(2.5, 0.75, -2.85), "y", M.Metal, C.copper, false)
	b:box("Basin", v(1.8, 0.35, 1.1), v(2.5, 0.33, -2.9), M.Metal, C.tungstenDark)
	local bw = b:box("BasinWater", v(1.5, 0.05, 0.8), v(2.5, 0.5, -2.9), M.Glass, C.water, nil, false)
	bw.Transparency = 0.2
	for _, x in {3.6, 4.1} do
		b:box("JerryCan", v(0.4, 0.6, 0.25), v(x, 0.45, -2.5), M.Metal, C.rust)
	end
	b:lamp("CabinetLamp", v(3.9, 2.2, -0.4), C.cyan, 12)
	if t >= 2 then
		b:ball("Gauge", 0.35, v(1.0, 3.0, -1.88), M.Metal, C.cream, false)
		b:box("Plate", v(2.8, 0.9, 0.06), v(-2.4, 1.0, -1.02), M.DiamondPlate, C.tungsten, nil, false)
		b:lamp("TankLamp", v(-2.4, 5.2, 0.6), C.amber, 16)
	end
	if t >= 3 then
		b:ball("Gauge", 0.35, v(2.5, 3.0, -1.88), M.Metal, C.cream, false)
		b:cyl("RoofPipe", 3.0, 0.22, v(2.6, 2.1, 0.2), "z", M.Metal, C.copper, false)
		b:box("Banner", v(0.9, 1.6, 0.05), v(-4.35, 2.2, -1.5), M.Fabric, C.teal, v(0, 90, 0), false)
		b:hazard(v(0, 0.2, 3.4), 6, 0.8, 0.12, 0.06)
	end
end

-- 10 GENERATOR 7x5 -------------------------------------------------------------------------
B[10] = function(b, t)
	b:pad(7, 5)
	b:box("Skid", v(6.2, 0.3, 3.8), v(0, 0.3, 0), M.Metal, C.tungstenDark)
	b:box("Engine", v(2.6, 1.6, 1.9), v(-1.4, 1.25, 0), M.Metal, C.teal)
	b:box("HeadCover", v(2.2, 0.3, 1.5), v(-1.4, 2.2, 0), M.DiamondPlate, C.tungsten)
	for _, y in {1.55, 1.75, 1.95} do
		b:box("Louver", v(1.8, 0.08, 0.05), v(-1.4, y, -0.97), M.Metal, C.black, nil, false)
	end
	b:sign("GenSign", v(1.6, 0.5, 0.06), v(-1.4, 1.0, -0.98), "GEN-A", C.black, C.amber)
	b:cyl("Alternator", 2.0, 1.5, v(1.2, 1.3, 0), "x", M.Metal, C.tungsten)
	for _, x in {0.5, 0.9, 1.3, 1.7} do
		b:cyl("Fin", 0.12, 1.62, v(x, 1.3, 0), "x", M.Metal, C.tungstenDark, false)
	end
	b:box("TerminalBox", v(0.9, 0.5, 0.7), v(1.2, 2.25, 0), M.Metal, C.tealDark)
	b:cyl("Exhaust", 2.6, 0.4, v(-2.3, 3.35, 0.5), "y", M.Metal, C.rustDark)
	b:cyl("ExhaustCap", 0.15, 0.7, v(-2.3, 4.7, 0.5), "y", M.Metal, C.tungstenDark, false)
	b:cyl("HeatBand", 0.6, 0.55, v(-2.3, 2.6, 0.5), "y", M.Metal, C.copper, false)
	b:cyl("FuelTank", 2.4, 1.0, v(0.2, 1.1, 1.45), "x", M.Metal, C.rust)
	for _, x in {-0.7, 1.1} do
		b:box("Cradle", v(0.25, 0.5, 1.1), v(x, 0.7, 1.45), M.Metal, C.tungstenDark)
	end
	b:cyl("Filler", 0.2, 0.3, v(0.2, 1.65, 1.45), "y", M.Metal, C.tungstenLight, false)
	b:box("ControlPanel", v(1.4, 1.2, 0.5), v(1.2, 1.05, -1.3), M.Metal, C.tungsten)
	b:box("Screen", v(0.9, 0.35, 0.05), v(1.2, 1.3, -1.58), M.Neon, C.cyan, nil, false)
	b:box("Indicator", v(0.18, 0.18, 0.05), v(0.8, 0.85, -1.58), M.Neon, C.amber, nil, false)
	b:box("Indicator", v(0.18, 0.18, 0.05), v(1.2, 0.85, -1.58), M.Neon, C.red, nil, false)
	b:box("Indicator", v(0.18, 0.18, 0.05), v(1.6, 0.85, -1.58), M.Neon, rgb(110, 240, 120), nil, false)
	b:beam("Cable", v(2.2, 0.9, 0), v(3.1, 0.25, -0.5), 0.14, M.Metal, C.black, false)
	b:box("JunctionBox", v(0.5, 0.9, 0.7), v(3.25, 0.65, -0.5), M.Metal, C.tealDark)
	b:hazard(v(0, 0.3, -1.93), 4, 0.7, 0.25, 0.05)
	if t >= 2 then
		b:lamp("ExhaustLamp", v(-2.3, 5.0, 0.5), C.amber, 14)
		b:box("JerryCan", v(0.4, 0.6, 0.25), v(-2.9, 0.75, -1.4), M.Metal, C.rust)
		b:box("JerryCan", v(0.4, 0.6, 0.25), v(-2.4, 0.75, -1.4), M.Metal, C.teal)
	end
	if t >= 3 then
		b:cyl("FanHousing", 0.4, 1.4, v(-3.05, 1.5, 0), "x", M.Metal, C.tungsten)
		b:box("Grille", v(0.05, 1.0, 1.0), v(-3.28, 1.5, 0), M.Metal, C.black, nil, false)
		b:cyl("CoolantPipe", 1.0, 0.2, v(-2.7, 2.35, -0.6), "z", M.Metal, C.copper, false)
		b:lamp("StatusLamp", v(1.2, 2.7, 0), C.cyan, 12)
	end
end

-- 11 SOLAR PANELS 9x7 ---------------------------------------------------------------------------
B[11] = function(b, t)
	b:pad(9, 7)
	for _, zc in {-1.7, 1.4} do
		for _, x in {-2.9, 0, 2.9} do
			local base = CFrame.new(x, 1.525, zc) * CFrame.Angles(math.rad(-30), 0, 0)
			b:part("PanelFrame", v(2.7, 0.1, 2.1), base, M.Metal, C.tungsten)
			local cell = b:part("PanelCells", v(2.5, 0.05, 1.9), base * CFrame.new(0, 0.06, 0), M.Glass, C.solar, false)
			cell.Reflectance = 0.15
			b:box("PostFront", v(0.18, 0.85, 0.18), v(x, 0.575, zc - 0.91), M.Metal, C.tungstenDark)
			b:box("PostRear", v(0.18, 1.9, 0.18), v(x, 1.1, zc + 0.91), M.Metal, C.tungstenDark)
		end
		b:cyl("TorqueTube", 8.6, 0.16, v(0, 1.4, zc), "x", M.Metal, C.tungstenLight, false)
	end
	b:box("Inverter", v(1.2, 1.7, 0.7), v(3.3, 1.0, -3.0), M.Metal, C.teal)
	b:box("InverterScreen", v(0.6, 0.3, 0.05), v(3.3, 1.5, -3.37), M.Neon, C.cyan, nil, false)
	for _, x in {-4.1, -1.5} do
		b:box("SignPost", v(0.15, 1.8, 0.15), v(x, 1.05, -3.1), M.Metal, C.tungstenDark)
	end
	b:sign("ArraySign", v(2.9, 0.7, 0.08), v(-2.8, 1.9, -3.1), "SOLAR ARRAY", C.tealDark, C.amber)
	if t >= 2 then
		b:lamp("InverterLamp", v(3.3, 2.1, -3.0), C.cyan, 12)
		b:beam("Conduit", v(3.3, 0.2, -2.6), v(2.9, 0.2, 0.4), 0.15, M.Metal, C.black, false)
	end
	if t >= 3 then
		b:beam("WeatherMast", v(-4.1, 0.15, 3.0), v(-4.1, 3.0, 3.0), 0.1, M.Metal, C.tungstenLight, false)
		b:box("Vane", v(0.8, 0.25, 0.05), v(-4.1, 3.1, 3.0), M.Metal, C.rust, nil, false)
		b:lamp("MastLamp", v(-4.1, 3.3, 3.0), C.red, 10)
	end
end

-- 12 BATTERY BANK 6x5 -------------------------------------------------------------------------------
B[12] = function(b, t)
	b:pad(6, 5)
	b:box("Base", v(5.8, 0.25, 2.6), v(0, 0.275, 0), M.Metal, C.tungstenDark)
	for _, sx in {-2.75, 2.75} do
		for _, sz in {-1.15, 1.15} do
			b:box("Upright", v(0.3, 2.6, 0.3), v(sx, 1.7, sz), M.Metal, C.tungsten)
		end
	end
	b:box("Shelf", v(5.4, 0.15, 2.4), v(0, 1.48, 0), M.DiamondPlate, C.tungsten)
	local glows = {C.cyan, C.amber, rgb(110, 240, 120)}
	for r = 0, 1 do
		local base = (r == 0) and 0.4 or 1.55
		for c = -1, 1 do
			local x = c * 1.75
			b:box("Module", v(1.6, 1.05, 1.8), v(x, base + 0.525, 0), M.Metal, ((c + r) % 2 == 0) and C.teal or C.tungstenDark)
			b:box("ChargeLevel", v(0.12, 0.7, 0.05), v(x, base + 0.525, -0.93), M.Neon, glows[(c + 1 + r) % 3 + 1], nil, false)
		end
		b:box("Busbar", v(4.8, 0.1, 0.1), v(0, base + 1.2, 0), M.Metal, C.copper, nil, false)
	end
	b:box("Roof", v(5.8, 0.2, 2.8), v(0, 3.1, 0), M.DiamondPlate, C.teal)
	for _, x in {-1.4, 1.4} do
		b:box("Vent", v(1.0, 0.25, 0.8), v(x, 3.3, 0), M.DiamondPlate, C.tungsten)
	end
	for _, x in {-1.7, 1.7} do
		b:box("SignPost", v(0.15, 0.6, 0.15), v(x, 3.4, -1.2), M.Metal, C.tungstenDark, nil, false)
	end
	b:sign("BankSign", v(3.8, 0.7, 0.08), v(0, 3.95, -1.2), "BATTERY BANK", C.black, C.cyan)
	b:box("Controller", v(1.1, 1.4, 0.5), v(2.1, 0.85, -1.95), M.Metal, C.tungsten)
	b:box("ControllerScreen", v(0.6, 0.4, 0.05), v(2.1, 1.2, -2.23), M.Neon, C.cyan, nil, false)
	b:beam("Cable", v(2.45, 2.6, -1.0), v(2.45, 1.3, -1.7), 0.14, M.Metal, C.black, false)
	b:sign("VoltSign", v(0.9, 0.5, 0.04), v(-2.75, 2.3, -1.33), "480V", C.amber, C.black)
	if t >= 2 then
		b:lamp("BankLamp", v(0, 2.85, -1.0), C.cyan, 12)
		b:cyl("FanHousing", 0.2, 1.2, v(0, 2.1, 1.35), "z", M.Metal, C.tungstenDark)
	end
	if t >= 3 then
		b:beam("Antenna", v(2.5, 3.2, 1.0), v(2.6, 4.9, 1.0), 0.08, M.Metal, C.tungstenLight, false)
		b:lamp("AntennaLamp", v(2.6, 5.0, 1.0), C.red, 10)
		b:hazard(v(0, 0.2, -1.5), 6, 0.8, 0.12, 0.06)
	end
end

-- 13 GREENHOUSE 12x10 ----------------------------------------------------------------------------------
B[13] = function(b, t)
	b:pad(12, 10, M.Sand, C.sand)
	-- knee walls
	b:box("KneeWall", v(4.2, 0.9, 0.3), v(-3.2, 0.6, -4.35), M.Concrete, C.concrete)
	b:box("KneeWall", v(4.2, 0.9, 0.3), v(3.2, 0.6, -4.35), M.Concrete, C.concrete)
	b:box("KneeWall", v(10.6, 0.9, 0.3), v(0, 0.6, 4.35), M.Concrete, C.concrete)
	b:box("KneeWall", v(0.3, 0.9, 8.4), v(-5.15, 0.6, 0), M.Concrete, C.concrete)
	b:box("KneeWall", v(0.3, 0.9, 8.4), v(5.15, 0.6, 0), M.Concrete, C.concrete)
	-- glazing helper
	local function glass(size, pos)
		local g = b:box("Glazing", size, pos, M.Glass, C.glass)
		g.Transparency = 0.5
		g.Reflectance = 0.1
	end
	glass(v(4.2, 1.55, 0.08), v(-3.2, 1.825, -4.35))
	glass(v(4.2, 1.55, 0.08), v(3.2, 1.825, -4.35))
	glass(v(2.2, 0.5, 0.08), v(0, 2.35, -4.35))
	glass(v(10.6, 1.55, 0.08), v(0, 1.825, 4.35))
	glass(v(0.08, 1.55, 8.4), v(-5.15, 1.825, 0))
	glass(v(0.08, 1.55, 8.4), v(5.15, 1.825, 0))
	for _, z in {-4.35, 4.35} do
		glass(v(6.3, 1.0, 0.08), v(0, 3.1, z))
		glass(v(2.0, 1.0, 0.08), v(0, 4.1, z))
	end
	-- frame
	for _, sx in {-5.15, 5.15} do
		for _, sz in {-4.35, 4.35} do
			b:box("CornerPost", v(0.3, 2.6, 0.3), v(sx, 1.45, sz), M.Metal, C.teal)
		end
		b:box("EaveBeam", v(0.3, 0.3, 9.2), v(sx, 2.7, 0), M.Metal, C.teal)
	end
	for _, x in {-1.1, 1.1} do
		b:box("DoorPost", v(0.25, 2.5, 0.25), v(x, 1.4, -4.35), M.Metal, C.tealDark)
		b:box("DoorPost", v(0.25, 2.5, 0.25), v(x, 1.4, 4.35), M.Metal, C.tealDark)
	end
	b:box("RidgeBeam", v(0.3, 0.3, 9.2), v(0, 5.15, 0), M.Metal, C.teal)
	local gl = b:box("RoofGlassL", v(5.9, 0.1, 9.2), v(-2.65, 3.84, 0), M.Glass, C.glass, v(0, 0, 25))
	gl.Transparency = 0.5
	local gr = b:box("RoofGlassR", v(5.9, 0.1, 9.2), v(2.65, 3.84, 0), M.Glass, C.glass, v(0, 0, -25))
	gr.Transparency = 0.5
	for _, z in {-4.3, 4.3} do
		b:beam("Rafter", v(-5.15, 2.7, z), v(0, 5.1, z), 0.14, M.Metal, C.tealDark, false)
		b:beam("Rafter", v(5.15, 2.7, z), v(0, 5.1, z), 0.14, M.Metal, C.tealDark, false)
	end
	-- planters
	for _, x in {-3.0, 3.0} do
		b:box("PlanterBed", v(2.4, 0.6, 7.0), v(x, 0.45, 0.2), M.WoodPlanks, C.wood)
		b:box("Soil", v(2.2, 0.08, 6.8), v(x, 0.77, 0.2), M.Mud, C.soil, nil, false)
		for _, z in {-1.6, 1.8} do
			b:ball("Plant", 0.8, v(x, 1.15, z), M.Grass, C.plant, false)
		end
	end
	b:sign("GreenSign", v(3.0, 0.55, 0.06), v(0, 3.1, -4.44), "GREEN HOUSE", C.tealDark, C.cream)
	for _, x in {-3.0, 3.0} do
		b:box("GrowLight", v(0.25, 0.12, 6.0), v(x, 2.3, 0.2), M.Neon, rgb(255, 120, 220), nil, false)
	end
	if t >= 2 then
		b:barrel(v(-4.2, 0.1, 3.6), C.teal)
		b:lamp("Lamp", v(0, 2.2, -3.9), C.amber, 16)
	end
	if t >= 3 then
		b:cyl("Fan", 0.15, 1.2, v(0, 4.6, 4.45), "z", M.Metal, C.tungstenDark)
		b:cyl("FanHub", 0.2, 0.3, v(0, 4.6, 4.4), "z", M.Metal, C.tungstenLight, false)
		b:box("Banner", v(0.9, 1.4, 0.05), v(-5.5, 2.2, -3.5), M.Fabric, C.teal, v(0, 90, 0), false)
		b:lamp("RidgeLamp", v(0, 5.5, -4.4), C.amber, 18)
	end
end

-- 14 TRADING POST 12x9 -------------------------------------------------------------------------------------
B[14] = function(b, t)
	b:pad(12, 9)
	b:box("ShopBody", v(10.6, 3.8, 3.7), v(0, 2.05, 2.45), M.WoodPlanks, C.wood)
	b:box("ShopRoof", v(11.0, 0.3, 4.0), v(0, 4.1, 2.45), M.Metal, C.teal)
	b:box("FalseFrontFrame", v(10.8, 1.8, 0.25), v(0, 4.8, 0.62), M.Metal, C.tungstenDark)
	b:sign("TradingSign", v(10.2, 1.5, 0.15), v(0, 4.8, 0.45), "TRADING POST", C.tealDark, C.amber)
	b:box("VerandaDeck", v(11.4, 0.25, 4.2), v(0, 0.275, -1.5), M.WoodPlanks, C.woodDark)
	for _, x in {-5.4, -1.8, 1.8, 5.4} do
		b:box("VerandaPost", v(0.3, 3.3, 0.3), v(x, 2.05, -3.4), M.WoodPlanks, C.woodDark)
	end
	b:box("Awning", v(11.8, 0.18, 4.4), v(0, 3.85, -1.6), M.Fabric, C.tealDark, v(-8, 0, 0))
	for _, x in {-4.4, -2.2, 0, 2.2, 4.4} do
		b:box("AwningStripe", v(1.1, 0.05, 4.4), v(x, 3.96, -1.6), M.Fabric, C.cream, v(-8, 0, 0), false)
	end
	b:door(v(-3.0, 1.7, 0.55), 1.6, 2.6)
	b:window(v(3.2, 1.9, 0.5), 3.0, 1.4)
	b:box("Counter", v(4.6, 1.1, 0.8), v(3.3, 0.95, -1.0), M.WoodPlanks, C.wood)
	b:box("CounterTop", v(5.0, 0.12, 1.0), v(3.3, 1.56, -1.0), M.Metal, C.tungsten)
	b:box("Goods", v(0.4, 0.3, 0.4), v(2.0, 1.78, -1.0), M.Metal, C.rust, nil, false)
	b:box("Goods", v(0.5, 0.25, 0.4), v(3.0, 1.75, -1.0), M.Metal, C.tealWorn, nil, false)
	b:box("Goods", v(0.4, 0.4, 0.4), v(4.2, 1.82, -1.0), M.Fabric, C.sand, nil, false)
	b:lamp("CounterLamp", v(4.8, 2.0, -1.0), C.amber, 14)
	b:box("ShelfFrame", v(1.8, 2.0, 0.5), v(-0.7, 1.4, 0.35), M.WoodPlanks, C.woodDark)
	b:box("Shelf", v(1.8, 0.1, 0.56), v(-0.7, 1.2, 0.35), M.Metal, C.tungstenDark, nil, false)
	b:box("Shelf", v(1.8, 0.1, 0.56), v(-0.7, 1.9, 0.35), M.Metal, C.tungstenDark, nil, false)
	b:box("ShelfGoods", v(0.5, 0.4, 0.4), v(-1.1, 1.45, 0.0), M.Metal, C.teal, nil, false)
	b:box("ShelfGoods", v(0.5, 0.4, 0.4), v(-0.3, 2.15, 0.0), M.WoodPlanks, C.sand, nil, false)
	b:crate(v(-4.7, 0.4, -2.9), 1.0)
	b:crate(v(-5.0, 0.4, -1.7), 0.9, v(0, 20, 0))
	b:barrel(v(-2.0, 0.4, -2.8), C.rust)
	b:sign("TradeSign", v(2.6, 0.55, 0.06), v(-3.4, 3.1, -3.55), "BUY SELL TRADE", C.woodDark, C.cream, nil, M.WoodPlanks)
	b:box("HitchRail", v(3.0, 0.15, 0.15), v(3.5, 0.95, -4.2), M.WoodPlanks, C.woodDark)
	for _, x in {2.1, 4.9} do
		b:box("HitchPost", v(0.2, 1.0, 0.2), v(x, 0.65, -4.2), M.WoodPlanks, C.woodDark)
	end
	if t >= 2 then
		b:lamp("PorchLamp", v(-0.5, 3.3, -3.3), C.amber, 16)
		b:crate(v(-4.4, 0.4, -0.6), 0.8)
	end
	if t >= 3 then
		b:beam("FlagPole", v(5.4, 5.6, 0.6), v(5.4, 7.4, 0.6), 0.1, M.Metal, C.tungstenLight, false)
		b:box("Flag", v(0.05, 0.8, 1.3), v(5.4, 7.0, 0.0), M.Fabric, C.teal, nil, false)
		b:lamp("SignLamp", v(0, 5.9, 0.2), C.amber, 16)
		b:barrel(v(-5.2, 0.4, -3.4), C.teal)
	end
end

-- 15 CLINIC 12x9 -----------------------------------------------------------------------------------------------
B[15] = function(b, t)
	b:pad(12, 9)
	b:box("ClinicBody", v(10.4, 3.6, 6.4), v(0, 1.95, 0.7), M.Concrete, C.plaster)
	b:box("Roof", v(11.0, 0.3, 7.0), v(0, 3.9, 0.7), M.Metal, C.teal)
	b:box("Parapet", v(11.0, 0.35, 0.25), v(0, 4.15, -2.7), M.Metal, C.tealDark, nil, false)
	-- rooftop cross
	b:box("CrossBoard", v(2.2, 2.2, 0.2), v(0, 5.2, -1.6), M.Metal, C.cream)
	b:box("CrossV", v(0.6, 1.7, 0.06), v(0, 5.2, -1.74), M.Neon, C.red, nil, false)
	b:box("CrossH", v(1.7, 0.6, 0.06), v(0, 5.2, -1.74), M.Neon, C.red, nil, false)
	b:sign("ClinicSign", v(5.4, 0.7, 0.08), v(0, 3.2, -2.54), "CLINIC", C.tealDark, C.cream)
	b:door(v(-1.6, 1.4, -2.6), 1.8, 2.5, C.cream)
	b:window(v(3.0, 1.9, -2.5), 2.2, 1.3)
	b:window(v(-4.0, 1.9, -2.5), 1.2, 1.2)
	b:window(v(-5.22, 1.9, 0.5), 1.6, 1.2, v(0, 90, 0))
	b:window(v(5.22, 1.9, 0.5), 1.6, 1.2, v(0, -90, 0))
	-- porch
	b:box("PorchDeck", v(6.2, 0.3, 1.9), v(-2.3, 0.3, -3.45), M.Concrete, C.concrete)
	for _, x in {-5.2, 0.6} do
		b:box("PorchPost", v(0.25, 3.3, 0.25), v(x, 2.1, -4.2), M.Metal, C.tungstenDark)
	end
	b:box("PorchRoof", v(6.6, 0.2, 2.2), v(-2.3, 3.8, -3.4), M.DiamondPlate, C.teal, v(-6, 0, 0))
	b:box("Ramp", v(3.4, 0.15, 1.5), v(2.5, 0.3, -3.45), M.DiamondPlate, C.tungsten, v(0, 0, -5))
	b:beam("RampRail", v(0.8, 1.3, -4.25), v(4.2, 0.9, -4.25), 0.1, M.Metal, C.tungstenLight, false)
	b:box("BenchSeat", v(1.8, 0.2, 0.5), v(-4.0, 0.95, -3.9), M.WoodPlanks, C.wood)
	for _, x in {-4.8, -3.2} do
		b:box("BenchLeg", v(0.15, 0.5, 0.4), v(x, 0.7, -3.9), M.Metal, C.tungstenDark, nil, false)
	end
	-- oxygen tanks and roof gear
	for i = 0, 2 do
		b:cyl("OxygenTank", 1.5, 0.45, v(5.6, 0.9, -1.8 + i * 0.6), "y", M.Metal, (i == 1) and C.cream or C.teal)
	end
	b:beam("TankChain", v(5.6, 1.4, -1.8), v(5.6, 1.4, -0.6), 0.06, M.Metal, C.black, false)
	b:box("ACUnit", v(1.4, 0.9, 1.0), v(-3.5, 4.5, 2.5), M.Metal, C.tungstenLight)
	b:cyl("ACFan", 0.1, 0.8, v(-3.5, 5.0, 2.5), "y", M.Metal, C.tungstenDark, false)
	b:cyl("VentPipe", 1.2, 0.3, v(3.5, 4.6, 3.0), "y", M.Metal, C.tungsten)
	b:lamp("DoorLamp", v(-1.6, 3.0, -3.0), C.cyan, 14)
	if t >= 2 then
		b:lamp("PorchLamp", v(-4.0, 3.5, -4.0), C.amber, 16)
		b:box("MedCrate", v(0.8, 0.6, 0.6), v(-0.2, 0.75, -3.8), M.Metal, C.cream)
		b:box("MedCross", v(0.4, 0.12, 0.04), v(-0.2, 0.78, -4.11), M.Neon, C.red, nil, false)
	end
	if t >= 3 then
		b:beam("Antenna", v(4.2, 4.05, 3.5), v(4.2, 6.5, 3.5), 0.1, M.Metal, C.tungstenLight, false)
		b:lamp("AntennaLamp", v(4.2, 6.6, 3.5), C.red, 12)
		b:box("Banner", v(0.9, 1.7, 0.05), v(5.0, 2.6, -2.6), M.Fabric, C.cream, nil, false)
		b:box("BannerCross", v(0.5, 0.15, 0.03), v(5.0, 2.8, -2.64), M.Neon, C.red, nil, false)
	end
end

-- 16 AMMO FACTORY 10x10 ------------------------------------------------------------------------------------------
B[16] = function(b, t)
	b:pad(10, 10)
	b:box("Plinth", v(6.8, 0.5, 5.8), v(-1.4, 0.4, 1.8), M.Concrete, C.concrete)
	b:box("Hall", v(6.6, 3.6, 5.6), v(-1.4, 1.95, 1.8), M.Brick, C.brick)
	b:box("RoofDeck", v(6.8, 0.2, 5.8), v(-1.4, 3.85, 1.8), M.Metal, C.tungsten)
	for i = 0, 2 do
		local x = -3.6 + i * 2.2
		b:box("SawtoothRoof", v(2.35, 0.14, 5.6), v(x, 4.4, 1.8), M.DiamondPlate, C.teal, v(0, 0, 22))
		local g = b:box("ClerestoryGlass", v(0.1, 0.9, 5.4), v(x + 1.1, 4.4, 1.8), M.Glass, C.glass, nil, false)
		g.Transparency = 0.45
	end
	-- roll-up door + man door + sign
	b:box("DoorFrame", v(3.4, 3.0, 0.15), v(-3.1, 1.65, -1.0), M.Metal, C.tungstenDark)
	b:box("RollDoor", v(3.0, 2.7, 0.12), v(-3.1, 1.5, -1.08), M.DiamondPlate, C.tealWorn)
	b:box("DoorSlat", v(3.0, 0.08, 0.06), v(-3.1, 1.6, -1.16), M.Metal, C.tungstenDark, nil, false)
	b:door(v(0.9, 1.45, -1.1), 1.0, 2.6, C.tealDark)
	b:sign("AmmoSign", v(5.2, 0.8, 0.1), v(-1.9, 3.3, -1.07), "AMMO WORKS", C.black, C.amber)
	-- boiler house and tall stack
	b:box("Boiler", v(2.0, 2.6, 2.2), v(3.4, 1.45, 3.5), M.Brick, C.rustDark)
	b:box("FurnaceDoor", v(0.8, 0.8, 0.05), v(3.4, 0.9, 2.37), M.Neon, C.fire, nil, false)
	b:cyl("Stack", 7.0, 1.1, v(3.4, 6.25, 3.5), "y", M.Brick, C.brick)
	b:cyl("StackBand", 0.25, 1.3, v(3.4, 6.0, 3.5), "y", M.Metal, C.tealDark, false)
	b:cyl("StackBand", 0.25, 1.3, v(3.4, 8.5, 3.5), "y", M.Metal, C.tealDark, false)
	b:cyl("StackCap", 0.3, 1.5, v(3.4, 9.85, 3.5), "y", M.Metal, C.tungstenDark, false)
	-- conveyor
	b:box("Belt", v(1.0, 0.2, 3.8), v(-3.1, 0.9, -3.0), M.Metal, C.tungstenDark)
	for _, x in {-3.5, -2.7} do
		for _, z in {-4.5, -1.7} do
			b:box("BeltLeg", v(0.15, 0.65, 0.15), v(x, 0.475, z), M.Metal, C.tungsten)
		end
	end
	b:box("AmmoBox", v(0.5, 0.3, 0.4), v(-3.1, 1.15, -2.0), M.Metal, C.copper, nil, false)
	b:box("AmmoBox", v(0.5, 0.3, 0.4), v(-3.1, 1.15, -3.6), M.Metal, C.copper, nil, false)
	-- crates, pallet, shells
	b:crate(v(-0.8, 0.15, -3.8), 1.2)
	b:crate(v(-0.8, 0.15, -2.5), 1.0)
	b:crate(v(0.6, 0.15, -3.6), 1.0, v(0, 15, 0))
	b:box("Pallet", v(1.4, 0.15, 1.4), v(2.4, 0.22, -3.2), M.WoodPlanks, C.woodDark)
	b:cyl("ShellCasing", 0.55, 0.22, v(2.1, 0.6, -3.2), "y", M.Metal, C.copper)
	b:cyl("ShellCasing", 0.55, 0.22, v(2.7, 0.6, -3.2), "y", M.Metal, C.copper)
	b:box("StakeDanger", v(0.15, 1.3, 0.15), v(3.9, 0.8, -2.2), M.Metal, C.tungstenDark)
	b:sign("DangerSign", v(2.0, 0.7, 0.06), v(3.9, 1.5, -2.25), "EXPLOSIVES", C.black, C.red)
	if t >= 2 then
		b:lamp("DoorLamp", v(-3.1, 3.05, -1.3), C.amber, 18)
		b:lamp("DoorLamp", v(0.9, 3.05, -1.3), C.amber, 14)
		b:hazard(v(-3.1, 3.0, -1.12), 6, 0.5, 0.18, 0.05)
	end
	if t >= 3 then
		b:lamp("StackBeacon", v(3.4, 10.2, 3.5), C.red, 30)
		b:cyl("ShellCasing", 0.55, 0.22, v(2.4, 0.6, -2.7), "y", M.Metal, C.copper)
		b:beam("Pipe", v(2.4, 1.5, 2.4), v(1.9, 1.5, -0.9), 0.2, M.Metal, C.copper, false)
		b:box("ArmorStrip", v(6.6, 0.3, 0.1), v(-1.4, 0.6, -1.12), M.DiamondPlate, C.tungsten, nil, false)
	end
end

-- 17 EQUIPMENT FORGE 12x10 --------------------------------------------------------------------------------------------
B[17] = function(b, t)
	b:pad(12, 10)
	for _, x in {-5.5, -1.8, 1.8, 5.5} do
		b:box("CanopyPost", v(0.35, 3.8, 0.35), v(x, 2.05, -3.6), M.Metal, C.tungstenDark)
	end
	b:box("BackWall", v(11.4, 4.4, 0.3), v(0, 2.35, 4.3), M.DiamondPlate, C.tealDark)
	b:box("Roof", v(11.8, 0.25, 8.8), v(0, 4.3, 0.4), M.DiamondPlate, C.teal, v(-5, 0, 0))
	-- furnace
	b:box("Furnace", v(3.6, 2.4, 2.4), v(-2.8, 1.35, 2.9), M.Brick, C.brick)
	b:box("FurnaceMouth", v(1.6, 1.0, 0.1), v(-2.8, 1.2, 1.67), M.Slate, C.black, nil, false)
	b:box("FurnaceFire", v(1.3, 0.5, 0.1), v(-2.8, 0.95, 1.64), M.Neon, C.fire, nil, false)
	b:box("Hood", v(2.8, 0.6, 2.0), v(-2.8, 2.85, 2.9), M.Metal, C.tungsten)
	b:box("Chimney", v(1.0, 5.3, 1.0), v(-2.8, 5.8, 2.9), M.Brick, C.brick)
	b:box("ChimneyCap", v(1.4, 0.25, 1.4), v(-2.8, 8.55, 2.9), M.Metal, C.tungstenDark, nil, false)
	b:lamp("EmberLight", v(-2.8, 1.0, 1.4), C.fire, 18)
	-- anvil
	b:cyl("AnvilStump", 0.8, 0.9, v(1.2, 0.55, 0.2), "y", M.Wood, C.woodDark)
	b:box("AnvilWaist", v(0.5, 0.35, 0.4), v(1.2, 1.12, 0.2), M.Metal, C.tungstenDark)
	b:box("AnvilFace", v(1.3, 0.25, 0.5), v(1.2, 1.43, 0.2), M.Metal, C.tungsten)
	b:beam("AnvilHorn", v(1.85, 1.43, 0.2), v(2.5, 1.4, 0.2), 0.25, M.Metal, C.tungsten, false)
	-- quench trough, bellows
	b:box("Trough", v(2.0, 0.7, 1.0), v(1.4, 0.5, 2.9), M.WoodPlanks, C.wood)
	local tw = b:box("TroughWater", v(1.8, 0.05, 0.8), v(1.4, 0.86, 2.9), M.Glass, C.water, nil, false)
	tw.Transparency = 0.2
	b:box("Bellows", v(0.6, 0.6, 1.1), v(-5.1, 0.75, 2.9), M.WoodPlanks, C.wood)
	b:beam("BellowsHandle", v(-5.1, 0.9, 3.4), v(-5.1, 1.6, 3.9), 0.1, M.Metal, C.tungstenDark, false)
	-- workbench with vise
	b:box("BenchTop", v(3.0, 0.2, 1.0), v(4.2, 1.0, 2.6), M.WoodPlanks, C.wood)
	for _, x in {2.85, 5.55} do
		b:box("BenchSide", v(0.2, 0.9, 0.9), v(x, 0.6, 2.6), M.WoodPlanks, C.woodDark)
	end
	b:box("Vise", v(0.35, 0.3, 0.3), v(5.1, 1.25, 2.3), M.Metal, C.tungstenDark, nil, false)
	-- tool rack
	b:box("ToolBar", v(3.0, 0.12, 0.12), v(4.2, 2.6, 4.1), M.Metal, C.tungstenDark, nil, false)
	for _, x in {3.2, 4.2, 5.0} do
		b:beam("HangTool", v(x, 2.6, 4.1), v(x, 1.7, 4.1), 0.08, M.Metal, C.tungstenLight, false)
	end
	-- grindstone
	b:cyl("Grindstone", 0.35, 1.1, v(4.5, 1.05, -0.2), "z", M.Slate, C.stone)
	b:box("GrindLeg", v(0.12, 0.9, 0.12), v(4.5, 0.6, -0.55), M.Metal, C.tungstenDark, nil, false)
	b:box("GrindLeg", v(0.12, 0.9, 0.12), v(4.5, 0.6, 0.15), M.Metal, C.tungstenDark, nil, false)
	-- ingots, barrels, sign
	for i = 0, 2 do
		b:box("Ingot", v(0.7, 0.2, 0.3), v(-0.5 + (i - 1) * 0.75, 0.25, -1.5), M.Metal, C.tungsten)
	end
	b:box("Ingot", v(0.7, 0.2, 0.3), v(-0.5, 0.45, -1.5), M.Metal, C.tungstenLight)
	b:barrel(v(-5.2, 0.1, -1.0), C.rust)
	b:barrel(v(-5.2, 0.1, 0.2), C.tungstenDark)
	b:sign("ForgeSign", v(4.0, 1.0, 0.1), v(0, 3.3, -3.85), "FORGE", C.black, C.fire)
	if t >= 2 then
		b:lamp("CanopyLamp", v(-1.8, 3.4, -3.0), C.amber, 18)
		b:lamp("CanopyLamp", v(3.2, 3.4, -1.0), C.amber, 18)
		b:box("SparkShield", v(1.2, 1.0, 0.1), v(4.5, 1.9, -0.9), M.Metal, C.tealDark, nil, false)
	end
	if t >= 3 then
		b:box("Ingot", v(0.7, 0.2, 0.3), v(-1.25, 0.25, -1.2), M.Neon, C.fire, nil, false)
		b:box("Banner", v(0.9, 1.8, 0.05), v(5.5, 2.4, -3.9), M.Fabric, C.rust, nil, false)
		b:lamp("ChimneyGlow", v(-2.8, 8.8, 2.9), C.fire, 25)
		b:beam("Cable", v(-5.0, 4.0, 4.0), v(-5.0, 0.2, 4.0), 0.12, M.Metal, C.black, false)
	end
end

-- 18 GARAGE 16x13 ---------------------------------------------------------------------------------------------------------
B[18] = function(b, t)
	b:pad(16, 13)
	b:box("WallL", v(0.4, 4.4, 9.5), v(-7.2, 2.35, 2.25), M.DiamondPlate, C.tealWorn)
	b:box("WallR", v(0.4, 4.4, 9.5), v(7.2, 2.35, 2.25), M.DiamondPlate, C.tealWorn)
	b:box("WallBack", v(14.8, 4.4, 0.4), v(0, 2.35, 5.8), M.DiamondPlate, C.teal)
	b:box("PierL", v(1.0, 4.4, 0.4), v(-6.9, 2.35, -3.3), M.Concrete, C.concrete)
	b:box("PierMid", v(3.6, 4.4, 0.4), v(0, 2.35, -3.3), M.Concrete, C.concrete)
	b:box("PierR", v(1.0, 4.4, 0.4), v(6.9, 2.35, -3.3), M.Concrete, C.concrete)
	for _, x in {-4.1, 4.1} do
		b:box("BayHeader", v(4.6, 1.2, 0.4), v(x, 3.75, -3.3), M.Metal, C.tealDark)
		b:cyl("RolledDoor", 4.4, 0.5, v(x, 3.4, -3.0), "x", M.Metal, C.tungstenLight, false)
	end
	b:box("Roof", v(15.4, 0.35, 10.0), v(0, 4.55, 1.1), M.Metal, C.tungsten)
	b:sign("GarageSign", v(11.0, 1.3, 0.15), v(0, 5.35, -3.6), "LONE STAR GARAGE", C.black, C.amber)
	b:door(v(0, 1.45, -3.55), 1.6, 2.6, C.tealDark)
	b:sign("OfficeSign", v(1.4, 0.4, 0.05), v(0, 3.0, -3.53), "OFFICE", C.tealDark, C.cream)
	b:lamp("OfficeLamp", v(0, 3.5, -3.75), C.amber, 16)
	b:window(v(-7.42, 2.6, 2.0), 1.6, 1.2, v(0, 90, 0))
	-- truck under repair (left bay)
	b:box("TruckChassis", v(2.4, 0.5, 5.0), v(-4.1, 1.6, 1.5), M.Metal, C.tungstenDark)
	b:box("TruckCab", v(2.3, 1.3, 1.6), v(-4.1, 2.4, -0.2), M.Metal, C.teal)
	b:box("TruckGlass", v(2.0, 0.6, 0.08), v(-4.1, 2.6, -1.03), M.Glass, C.glass, nil, false)
	b:box("TruckBonnet", v(2.2, 0.7, 1.4), v(-4.1, 2.0, -1.7), M.Metal, C.tealWorn)
	b:box("TruckBed", v(2.3, 0.6, 2.4), v(-4.1, 2.15, 2.6), M.CorrodedMetal, C.rust)
	for _, x in {-5.3, -2.9} do
		for _, z in {-0.8, 3.0} do
			b:cyl("TruckWheel", 0.4, 1.2, v(x, 0.75, z), "x", M.Slate, C.black)
		end
	end
	-- workshop corner (right bay)
	b:box("Workbench", v(3.2, 0.2, 1.0), v(4.5, 1.1, 4.9), M.WoodPlanks, C.wood)
	for _, x in {3.0, 6.0} do
		b:box("BenchSide", v(0.2, 0.95, 0.9), v(x, 0.625, 4.9), M.Metal, C.tungstenDark)
	end
	b:box("Pegboard", v(3.2, 1.2, 0.1), v(4.5, 2.6, 5.55), M.Metal, C.tungsten, nil, false)
	b:cyl("Compressor", 1.4, 0.7, v(6.2, 0.85, 2.5), "z", M.Metal, C.rust)
	b:lamp("ShopLamp", v(-4, 4.0, 2), C.amber, 22)
	b:lamp("ShopLamp", v(4, 4.0, 2), C.amber, 22)
	-- fuel island
	b:box("PumpIsland", v(4.2, 0.2, 1.4), v(0, 0.25, -5.2), M.Concrete, C.concrete)
	for _, x in {-1.4, 1.4} do
		b:box("FuelPump", v(0.9, 1.9, 0.7), v(x, 1.2, -5.2), M.Metal, C.teal)
		b:box("PumpScreen", v(0.5, 0.3, 0.05), v(x, 1.7, -5.57), M.Neon, C.cyan, nil, false)
	end
	b:barrel(v(6.8, 0.1, -4.8), C.rust)
	b:barrel(v(6.8, 0.1, -5.8), C.teal)
	if t >= 2 then
		b:box("PumpCanopyBeam", v(4.6, 0.2, 0.3), v(0, 3.3, -5.2), M.Metal, C.tungsten, nil, false)
		for _, x in {-1.4, 1.4} do
			b:box("PumpTop", v(1.0, 0.25, 0.8), v(x, 2.25, -5.2), M.Metal, C.amber, nil, false)
		end
		b:box("Hazard", v(1.0, 0.3, 0.05), v(-6.9, 0.5, -3.55), M.Metal, C.amber, nil, false)
		b:box("Hazard", v(1.0, 0.3, 0.05), v(6.9, 0.5, -3.55), M.Metal, C.amber, nil, false)
	end
	if t >= 3 then
		b:beam("Antenna", v(6.5, 4.7, 5.0), v(6.5, 7.2, 5.0), 0.1, M.Metal, C.tungstenLight, false)
		b:lamp("AntennaLamp", v(6.5, 7.3, 5.0), C.red, 14)
		b:window(v(7.42, 2.6, 2.0), 1.6, 1.2, v(0, -90, 0))
	end
end

--------------------------------------------------------------------------------
B[19] = function(b, t)
	b:pad(2, 2)
	b:cyl("Porcelain foot", 1.3, 1.12, v(0, .8, 0), "y", M.Concrete, C.slabDark)
	b:cyl("Telegraph pole", 11.6, .46, v(0, 5.95, 0), "y", M.Wood, C.woodDark)
	b:box("Switch cabinet", v(1.14, 1.8, .7), v(0, 3.2, -.38), M.DiamondPlate, C.tealDark)
	b:box("Meter", v(.87, .56, .08), v(0, 3.63, -.77), M.Glass, C.cream, nil, false)
	b:box("Needle", v(.06, .32, .05), v(.12, 3.59, -.84), M.Metal, C.black, v(0, 0, -31), false)
	b:lamp("Service", v(0, 2.75, -.77), C.cyan, 7)
	for i=1,t do
		local h=12.36-i*1.08
		b:box("Crossarm", v(1.97, .22, .3), v(0, h, 0), M.Metal, C.rust, nil, false)
		for _,side in {-1,1} do
			b:beam("Bracket", v(0, h-.73, 0), v(.85*side, h, 0), .1, M.Metal, C.tungstenLight, false)
			b:cyl("Insulator", .48, .29, v(.78*side, h+.29, 0), "y", M.Glass, C.tealPale, false)
			b:cyl("Lip", .12, .39, v(.78*side, h+.39, 0), "y", M.Metal, C.teal, false)
		end
	end
end

B[20] = function(b)
	b:pad(13.96,5.98,M.Metal,C.tungstenDark)
	b:box("Body",v(13.28,5.87,5.57),v(0,3.07,0),M.Metal,C.tealDark)
	for _,s in {-1,1} do
		for i=-8,8 do
			b:box("Pressed rib",v(.45,5.52,.17),v(i*.74,3.14,s*2.83),M.Metal,if i%7==0 then C.tealWorn else C.teal,nil,false)
		end
		for _,h in {.31,5.99} do
			b:box("Rail",v(13.84,.32,.32),v(0,h,s*2.81),M.CorrodedMetal,C.rust,nil,false)
			b:box("Lintel",v(.35,.32,5.94),v(s*6.73,h,0),M.Metal,C.tungstenLight,nil,false)
		end
		for _,side in {-1,1} do
			b:box("Corner",v(.33,5.85,.32),v(s*6.71,3.15,side*2.8),M.CorrodedMetal,C.rust,nil,false)
			b:box("Door",v(.16,5.51,2.53),v(s*6.71,3.13,side*1.31),M.Metal,C.tealWorn,nil,false)
			b:cyl("Latch",5.36,.14,v(s*6.88,3,side*.57),"y",M.Metal,C.tungstenLight,false)
			for _,h in {.94,2.45,5.02} do
				b:box("Hinge",v(.15,.27,.74),v(s*6.89,h,side*2.23),M.Metal,C.tungstenDark,nil,false)
			end
			b:box("Lock",v(.21,.27,.91),v(s*6.89,2.73,side*.95),M.Metal,C.cream,nil,false)
		end
	end
	for j=-6,6 do
		b:box("Roof rib",v(.17,.13,5.48),v(j*.97,6.04,0),M.Metal,C.tealWorn,nil,false)
	end
end

local NAMES = {
	"ScrapBarricade", "ReinforcedWall", "Gate", "Watchtower", "ArcTurret", "Shack",
	"Apartments", "Well", "WaterPurifier", "Generator", "SolarPanels", "BatteryBank",
	"Greenhouse", "TradingPost", "Clinic", "AmmoFactory", "EquipmentForge", "Garage", "Relay", "Freight",
}

function Structures.create(id: number, cf: CFrame, tier: number): Model
	id = math.clamp(math.floor(tonumber(id) or 1), 1, #NAMES)
	tier = math.clamp(math.floor(tonumber(tier) or 1), 1, 3)
	local b = Builder.new(cf or CFrame.new(), tier, NAMES[id])
	B[id](b, tier)
	local model = b.model
	model:SetAttribute("StructureId", id)
	model:SetAttribute("Tier", tier)
	return model
end

-- Temporary timber staging stays inside the footprint. These pieces
-- must never intercept a ray, block a door, or change the collision hull.
function Structures.staging(m,lot,row,active)
	local previous=m:FindFirstChild("Staging")
	if not lot.assigned then
		if previous then previous:Destroy() end
		return
	end
	local key=(lot.dawns or 0)+(if active then 10 else 0)
	if previous and previous:GetAttribute("Stage")==key then return end
	if previous then previous:Destroy() end
	local origin=CFrame.new(lot.x,0,lot.z)*CFrame.Angles(0,lot.r*math.pi/2,0)
	local b=Builder.new(origin*CFrame.new(row[2]/2-.43,0,0),lot.tier,"Staging")
	local steel=if active then C.amber else C.rustDark
	for _,z in {-2,2} do
		b:box("Upright",v(.15,5.3,.15),v(0,2.65,z),M.Metal,C.tungstenLight)
		b:box("Cap",v(.22,.34,.22),v(0,5.2,z),M.Metal,steel)
	end
	b:box("Brace",v(.1,.14,5),v(.11,1.7,0),M.Metal,C.tungsten,v(-36.87,0,0))
	b:box("Deck",v(.84,.17,4.6),v(0,3.27,0),M.WoodPlanks,C.wood)
	b:box("Rail",v(.12,.12,4.1),v(0,4.77,0),M.Metal,steel)
	for i=1,lot.dawns or 0 do
		b:box("Salvage",v(.6,.25,3.5-i*.48),v(0,3.23+.26*i,.2),M.WoodPlanks,C.sand)
	end
	for _,p in b.model:GetChildren() do
		p.CanCollide=false p.CanTouch=false p.CanQuery=false
	end
	b.model:SetAttribute("Stage",key)
	b.model.Parent=m
end

-- Cables are presentation only. The server resolves every connection from
-- the immutable lot centers, even while the models are streaming in.
local function terminal(parent, name, height, direction)
	local port=Instance.new("Attachment")
	port.Name=name
	port.Position=v(0,height,0)
	port.Axis=v(0,direction,0)
	port.SecondaryAxis=v(1,0,0)
	port.Parent=parent
	return port
end

function Structures.socket(model, id, row)
	local pole
	if id==19 then
		pole=model["Telegraph pole"]
	else
		local _,size=model:GetBoundingBox()
		local h=math.clamp(size.Y+2,10.5,17)
		local anchor=model.PrimaryPart.CFrame*CFrame.new(row[2]*.5-.44,0,row[3]*.5-.44)
		local b=Builder.new(anchor,1,"Service post")
		pole=b:cyl("Drop",h,.17,v(0,h*.5,0),"y",M.Metal,C.tungstenDark,false)
		b:cyl("Coupler",.38,.36,v(0,h,0),"y",M.Metal,C.rust,false)
		b:ball("Indicator",.35,v(0,h+.32,0),M.Neon,C.amber,false)
		for _,obj in b.model:GetChildren() do
			obj.CanQuery=false
			obj.CanTouch=false
			obj.Parent=model
		end
		b.model:Destroy()
	end
	-- The pole cylinders' own X axes point up. Anchor the line to the pad
	-- instead, so all drop curves stay vertical when a player rotates a lot.
	local height=pole.Position.Y+pole.Size.X*.5-model.PrimaryPart.Position.Y
	local offset=model.PrimaryPart.CFrame:PointToObjectSpace(pole.Position)
	local pad=model.PrimaryPart
	local input=terminal(pad,"Intake",height,1)
	input.Position=v(offset.X,height,offset.Z)
	if id==19 then terminal(pad,"Outlet",height,-1) end
	local cable=Instance.new("Beam")
	cable.Name="Feed"
	cable.Width0=.074 cable.Width1=.074
	cable.FaceCamera=true cable.LightInfluence=1 cable.Segments=8
	cable.Color=ColorSequence.new(C.black)
	cable.Attachment1=input
	cable.Enabled=false
	cable.Parent=pad
end

function Structures.connect(model, source, station)
	local beam=model.PrimaryPart:FindFirstChild("Feed")
	if not beam then return end
	local outlet
	if source==station then
		local cap=station.Turntable.Feeder
		outlet=cap:FindFirstChild("Outlet") or terminal(cap,"Outlet",.16,-1)
	elseif source then
		outlet=source.PrimaryPart.Outlet
	end
	if beam.Attachment0==outlet and beam.Enabled==(outlet~=nil) then return end
	beam.Enabled=false
	beam.Attachment0=outlet
	if outlet then
		local sag=math.clamp((outlet.WorldPosition-beam.Attachment1.WorldPosition).Magnitude*.056,.45,2.9)
		beam.CurveSize0=sag beam.CurveSize1=sag
		beam.Enabled=true
	end
end
return Structures

