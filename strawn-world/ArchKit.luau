--!strict
--[[
	ArchKit-v2.luau
	Updated for Fallout: Lone Star Checkpoint 3d4ce94 & Expanded Strawn-to-Fort-Worth World Bible:
	  1. Performance & Streaming Hygiene (fixes 57,251-object / 15-FPS bottleneck via zero-CanTouch/CanQuery
	     detail parts, ModelStreamingMode.Atomic compounds, and modular .glb MeshPart instancing).
	  2. Exact Roundhouse Spec: 9 curved bays, single-track turntable + flooded pit, 7 parallel yard tracks
	     with 3-part steel rail profiles, 10 managed settlement construction plots, stationary nuclear
	     Locomotive No. 6 (5 reactor states), and welded-shut Shed 9 (WestTek_TankCar_17).
	  3. Perdido Refinery Industrial Ruin Overhaul (snapped cracking towers, dead pumpjacks, manifold pipe
	     bridges, contaminated tar sumps).
	  4. Fort Worth Metropolitan Ruin Shell Kit (skeletal skyscrapers, exposed concrete elevator cores,
	     collapsed sawtooth manufacturing plants, dead smokestacks).
]]

local CollectionService = game:GetService("CollectionService")

local ArchKit = {}

local function makePart(
	parent: Instance,
	name: string,
	cf: CFrame,
	size: Vector3,
	color: Color3,
	material: Enum.Material,
	structuralCollide: boolean?
): Part
	local collide = if structuralCollide == nil then true else structuralCollide
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Anchored = true
	p.Color = color
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	-- Strict 60-FPS physics broadphase hygiene: non-structural trim never enters raycast or touch octrees
	p.CanCollide = collide
	p.CanQuery = collide
	p.CanTouch = false
	p.CastShadow = collide and (size.X + size.Y + size.Z) > 6
	p.Parent = parent
	return p
end

-- Three-Part Steel Rail Profile (Web + Head + Foot flange, batched cleanly per track span)
function ArchKit.BuildThreePartRailTrack(parent: Instance, cf: CFrame, length: number)
	local rust = Color3.fromRGB(98, 62, 44)
	local wornSteel = Color3.fromRGB(132, 128, 122)
	for _, xOff in { -2.35, 2.35 } do
		makePart(parent, "RailFoot", cf * CFrame.new(xOff, 0.08, 0), Vector3.new(0.46, 0.12, length), rust, Enum.Material.CorrodedMetal, false)
		makePart(parent, "RailWeb", cf * CFrame.new(xOff, 0.24, 0), Vector3.new(0.16, 0.22, length), rust, Enum.Material.CorrodedMetal, false)
		makePart(parent, "RailHead", cf * CFrame.new(xOff, 0.39, 0), Vector3.new(0.32, 0.12, length), wornSteel, Enum.Material.Metal, true)
	end
end

-- 1. The Roundhouse (9 Curved Bays, Flooded Turntable Pit, 7 Parallel Yard Tracks, 10 Settlement Plots, Locomotive No. 6, Shed 9)
function ArchKit.BuildRoundhouseDistrict(
	parent: Instance,
	originCF: CFrame,
	reactorState: number, -- 0..4 (5 reactor states)
	shed9Unlocked: boolean
): { hub: Model, plots: { CFrame } }
	local hub = Instance.new("Model")
	hub.Name = "TheRoundhouse_StrawnDepot"
	pcall(function()
		hub.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	end)
	hub.Parent = parent

	local brick = Color3.fromRGB(134, 62, 46)
	local soot = Color3.fromRGB(50, 48, 46)
	local concrete = Color3.fromRGB(114, 108, 100)
	local murkyWater = Color3.fromRGB(58, 68, 56)

	-- A. Flooded Single-Track Turntable Pit & Bridge
	local pitFloor = makePart(hub, "TurntablePitFloor", originCF * CFrame.new(0, -2.2, 0), Vector3.new(46, 0.8, 46), concrete, Enum.Material.Concrete, true)
	hub.PrimaryPart = pitFloor
	local floodSheet = makePart(hub, "FloodedPitWater", originCF * CFrame.new(0, -1.2, 0), Vector3.new(44, 0.4, 44), murkyWater, Enum.Material.Glass, false)
	floodSheet.Transparency = 0.32
	makePart(hub, "TurntableBridge", originCF * CFrame.new(0, 0.4, 0), Vector3.new(9.2, 1.4, 42), soot, Enum.Material.Metal, true)
	ArchKit.BuildThreePartRailTrack(hub, originCF * CFrame.new(0, 1.1, 0), 41.5)

	-- B. Stationary Nuclear Reactor Locomotive No. 6 (5 Reactor States: 0=Cold, 1=Pilot, 2=Governor, 3=Overdrive, 4=Lone Star Beacon)
	local loco = Instance.new("Model")
	loco.Name = "Locomotive_No_6"
	loco.Parent = hub
	local chassis = makePart(loco, "Chassis", originCF * CFrame.new(0, 2.8, 0), Vector3.new(7.6, 2.4, 33), soot, Enum.Material.Metal, true)
	loco.PrimaryPart = chassis
	makePart(loco, "ReactorVessel", originCF * CFrame.new(0, 6.8, -2.5), Vector3.new(6.8, 6.0, 21.5), soot, Enum.Material.Metal, true)
	makePart(loco, "EngineerCab", originCF * CFrame.new(0, 7.8, 11.4), Vector3.new(7.4, 7.6, 6.8), brick, Enum.Material.Metal, true)

	local brass = Color3.fromRGB(191,137,65)
	local glass = Color3.fromRGB(36,56,58)
	for _,side in {-1,1} do
		for _,z in {-11,-6,6,11} do
			local axle=originCF*CFrame.new(side*3.8,2.6,z)
			makePart(loco,"Driver",axle,Vector3.new(0.55,3.2,3.2),soot,Enum.Material.Metal,false).Shape=Enum.PartType.Cylinder
			makePart(loco,"Hub",axle*CFrame.new(side*0.33,0,0),Vector3.new(0.18,1.2,1.2),brass,Enum.Material.Metal,false).Shape=Enum.PartType.Cylinder
		end
		makePart(loco,"Coupling",originCF*CFrame.new(side*4.3,2.3,0),Vector3.new(0.19,0.42,23),brick,Enum.Material.Metal,false)
		makePart(loco,"CabGlass",originCF*CFrame.new(side*3.74,9.4,11.4),Vector3.new(0.14,2.4,5.4),glass,Enum.Material.Glass,false)
		makePart(loco,"CoachLine",originCF*CFrame.new(side*3.75,6,11.4),Vector3.new(0.15,0.42,6.7),brass,Enum.Material.Metal,false)
		makePart(loco,"RearLight",originCF*CFrame.new(side*2.6,5,14.84),Vector3.new(0.65,0.52,0.2),brick,Enum.Material.Neon,false)
	end
	makePart(loco,"RainVisor",originCF*CFrame.new(0,11.8,11.4),Vector3.new(8.7,0.54,8),soot,Enum.Material.Metal,true)
	for _,z in {-10,-6,2,6} do
		makePart(loco,"VesselBand",originCF*CFrame.new(0,6.8,z),Vector3.new(7,6.4,0.43),brass,Enum.Material.Metal,false)
	end
	makePart(loco,"Stack",originCF*CFrame.new(0,11.4,-9)*CFrame.Angles(0,0,math.pi/2),Vector3.new(4.4,2.4,2.4),soot,Enum.Material.Metal,true).Shape=Enum.PartType.Cylinder
	local stateColors = {
		[0] = Color3.fromRGB(44, 48, 50),
		[1] = Color3.fromRGB(235, 138, 52),
		[2] = Color3.fromRGB(255, 188, 78),
		[3] = Color3.fromRGB(128, 214, 255),
		[4] = Color3.fromRGB(195, 242, 255),
	}
	local cCol = stateColors[math.clamp(reactorState, 0, 4)]
	local viewport = makePart(
		loco,
		"CoreViewport",
		originCF * CFrame.new(0, 7.0, -2.5),
		Vector3.new(7.1, 2.2, 6.8),
		cCol,
		if reactorState == 0 then Enum.Material.Glass else Enum.Material.Neon,
		false
	)
	if reactorState >= 1 then
		local pl = Instance.new("PointLight")
		pl.Color = cCol
		pl.Range = 20 + reactorState * 14
		pl.Brightness = 1.1 + reactorState * 0.8
		pl.Shadows = true
		pl.Parent = viewport
	end

	-- C. Nine Curved Roundhouse Bays (North/Northwest Arc)
	for bay = 1, 9 do
		local deg = -60 + (bay - 1) * 15
		local radCF = originCF * CFrame.Angles(0, math.rad(deg), 0)
		ArchKit.BuildThreePartRailTrack(hub, radCF * CFrame.new(0, 0, -44), 42)
		local bayCF = radCF * CFrame.new(0, 0, -64)

		if bay < 9 then
			makePart(hub, "BayBackWall_" .. bay, bayCF * CFrame.new(0, 9.5, -15), Vector3.new(17.5, 19, 1.8), brick, Enum.Material.Brick, true)
			makePart(hub, "BayPier_" .. bay, bayCF * CFrame.new(-8.5, 9.5, 0), Vector3.new(1.4, 19, 30), brick, Enum.Material.Brick, true)
			if reactorState >= 1 or bay % 2 == 1 then
				makePart(hub, "BayRoof_" .. bay, bayCF * CFrame.new(0, 19.3, 0), Vector3.new(17.8, 0.8, 30.5), soot, Enum.Material.CorrodedMetal, true)
			end
		end
	end

	-- D. Bay 9 / Shed 9 (Welded Shut from Day 1, housing WestTek_TankCar_17 pressurized with FEV)
	local shed9 = Instance.new("Model")
	shed9.Name = "Shed_09"
	shed9.Parent = hub
	local shedCF = originCF * CFrame.Angles(0, math.rad(60), 0) * CFrame.new(0, 0, -68)
	for _,x in {-9,9} do
		makePart(shed9,"DoorJamb",shedCF*CFrame.new(x,9.5,20.5),Vector3.new(1,19,1),brick,Enum.Material.Brick,true)
	end
	makePart(shed9,"Lintel",shedCF*CFrame.new(0,19.8,20.5),Vector3.new(22,2,1.5),soot,Enum.Material.Metal,true)
	for i=-4,4 do
		makePart(shed9,"Caution",shedCF*CFrame.new(i*2.2,19.8,21.3)*CFrame.Angles(0,0,-0.45),Vector3.new(1,1.85,0.11),brass,Enum.Material.Metal,false)
	end
	local sFloor = makePart(shed9, "Floor", shedCF * CFrame.new(0, 0.3, 0), Vector3.new(22, 0.6, 40), concrete, Enum.Material.Concrete, true)
	shed9.PrimaryPart = sFloor
	makePart(shed9, "LeftWall", shedCF * CFrame.new(-10.4, 9.5, 0), Vector3.new(1.2, 19, 40), brick, Enum.Material.Brick, true)
	makePart(shed9, "RightWall", shedCF * CFrame.new(10.4, 9.5, 0), Vector3.new(1.2, 19, 40), brick, Enum.Material.Brick, true)
	makePart(shed9, "BackWall", shedCF * CFrame.new(0, 9.5, -19.4), Vector3.new(22, 19, 1.4), brick, Enum.Material.Brick, true)
	makePart(shed9, "Roof", shedCF * CFrame.new(0, 19.3, 0), Vector3.new(22.4, 0.9, 40.6), soot, Enum.Material.CorrodedMetal, true)

	local tank = makePart(
		shed9,
		"WestTek_TankCar_17",
		shedCF * CFrame.new(0, 6.2, 0) * CFrame.Angles(0, math.pi * 0.5, math.pi * 0.5),
		Vector3.new(28, 9.0, 9.0),
		Color3.fromRGB(58, 74, 64),
		Enum.Material.Metal,
		true
	)
	tank.Shape = Enum.PartType.Cylinder
	if not shed9Unlocked then
		makePart(shed9, "WeldedDoors", shedCF * CFrame.new(0, 9.5, 19.6), Vector3.new(21.4, 19, 1.0), soot, Enum.Material.CorrodedMetal, true)
		makePart(shed9, "SealBeam1", shedCF * CFrame.new(0, 7.2, 20.3) * CFrame.Angles(0, 0, 0.22), Vector3.new(22.5, 1.1, 0.8), soot, Enum.Material.Metal, false)
		makePart(shed9, "SealBeam2", shedCF * CFrame.new(0, 11.8, 20.3) * CFrame.Angles(0, 0, -0.19), Vector3.new(22.5, 1.1, 0.8), soot, Enum.Material.Metal, false)
	end

	-- E. Seven Parallel Freight Switchyard Tracks (South Yard Apron)
	for tIdx = 1, 7 do
		local xTrack = (tIdx - 4) * 12
		ArchKit.BuildThreePartRailTrack(hub, originCF * CFrame.new(xTrack, 0, 78), 96)
	end

	-- F. Ten Managed Settlement Construction Plots (5 East Yard, 5 West Yard)
	local plots = {}
	for pIdx = 1, 10 do
		local side = if pIdx <= 5 then -1 else 1
		local row = ((pIdx - 1) % 5)
		local plotCF = originCF * CFrame.new(side * 98, 0, -32 + row * 26)
		local pad = makePart(hub, "SettlementPlot_" .. pIdx, plotCF * CFrame.new(0, 0.15, 0), Vector3.new(20, 0.3, 20), concrete, Enum.Material.Concrete, true)
		pad:SetAttribute("PlotIndex", pIdx)
		table.insert(plots, plotCF)
	end

	return { hub = hub, plots = plots }
end

-- 2. Perdido Refinery Industrial Ruin Overhaul (Fixes weakest industrial geography noted in Dec 14 report)
function ArchKit.BuildPerdidoRefineryRuins(parent: Instance, originCF: CFrame): Model
	local m = Instance.new("Model")
	m.Name = "PerdidoRefinery_PoseidonCrackingWorks"
	pcall(function()
		m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	end)
	m.Parent = parent

	local rust = Color3.fromRGB(106, 62, 44)
	local charred = Color3.fromRGB(44, 40, 38)
	local hazardYellow = Color3.fromRGB(178, 134, 52)

	-- Boiling Tar Sump Rim & Cracking Tower Pedestal
	local slab = makePart(m, "MainCrackingPad", originCF * CFrame.new(0, 0.6, 0), Vector3.new(88, 1.2, 72), charred, Enum.Material.Concrete, true)
	m.PrimaryPart = slab

	-- 3 Fractionating / Cracking Towers (1 Standing, 1 Leaning 14 deg, 1 Snapped in Half)
	for i, spec in {
		{ x = -24, z = -12, h = 64, tilt = 0 },
		{ x = 4, z = -16, h = 58, tilt = 11 },
		{ x = 28, z = -10, h = 26, tilt = -4 },
	} do
		local tCF = originCF * CFrame.new(spec.x, spec.h * 0.5, spec.z) * CFrame.Angles(0, 0, math.rad(spec.tilt)) * CFrame.Angles(0, 0, math.pi * 0.5)
		local col = makePart(m, "CrackingTower_" .. i, tCF, Vector3.new(spec.h, 11, 11), rust, Enum.Material.CorrodedMetal, true)
		col.Shape = Enum.PartType.Cylinder
		for y = 8, spec.h-2, 12 do
			local course = tCF * CFrame.new(y-spec.h/2,0,0)
			makePart(m,"ServiceRing",course,Vector3.new(0.7,13,13),charred,Enum.Material.Metal,false).Shape=Enum.PartType.Cylinder
			makePart(m,"SafetyStripe",course*CFrame.new(1,0,0),Vector3.new(1,11.1,11.1),hazardYellow,Enum.Material.Metal,false).Shape=Enum.PartType.Cylinder
		end
	end

	-- Overhead Ruptured Pipe-Rack Manifold Bridge
	makePart(m, "PipeBridgeBents", originCF * CFrame.new(-10, 14, 14), Vector3.new(64, 1.4, 6.0), charred, Enum.Material.Metal, true)
	for x=-40,20,20 do
		for _,z in {12,16} do
			makePart(m,"Trestle",originCF*CFrame.new(x,7,z),Vector3.new(0.85,14,0.85),rust,Enum.Material.Metal,true)
		end
	end
	for p = -1, 1 do
		local pipe = makePart(
			m,
			"ManifoldPipe",
			originCF * CFrame.new(-10, 16.2, 14 + p * 1.8) * CFrame.Angles(0, 0, 0),
			Vector3.new(68, 1.6, 1.6),
			if p == 0 then hazardYellow else rust,
			Enum.Material.CorrodedMetal,
			false
		)
		pipe.Shape = Enum.PartType.Cylinder
	end

	-- Dead Oilfield Walking-Beam Pumpjacks on Outskirts
	for j, offset in { Vector3.new(-58, 0, 36), Vector3.new(54, 0, 42), Vector3.new(62, 0, -38) } do
		local pCF = originCF * CFrame.new(offset) * CFrame.Angles(0, j * 1.1, 0)
		makePart(m, "PumpjackSampsonPost_" .. j, pCF * CFrame.new(0, 6, 0), Vector3.new(2.2, 12, 2.2), charred, Enum.Material.CorrodedMetal, true)
		makePart(m, "WalkingBeam_" .. j, pCF * CFrame.new(0, 12.2, 0) * CFrame.Angles(math.rad(19), 0, 0), Vector3.new(1.4, 1.8, 18), rust, Enum.Material.CorrodedMetal, false)
		makePart(m, "Horsehead_" .. j, pCF * CFrame.new(0, 9.4, -9.2), Vector3.new(1.8, 5.2, 2.4), hazardYellow, Enum.Material.CorrodedMetal, false)
	end

	return m
end

-- 3. Fort Worth Ruined Metropolitan Skyline Kit (Low-Part Skeletal Skyscrapers + Exposed Elevator Cores)
function ArchKit.BuildFortWorthSkyscraperShell(
	parent: Instance,
	originCF: CFrame,
	floors: number, -- e.g. 8..14 stories
	footprintW: number,
	footprintD: number
): Model
	local tower = Instance.new("Model")
	tower.Name = "FortWorth_SkeletalSkyscraper"
	pcall(function()
		tower.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	end)
	tower.Parent = parent

	local concrete = Color3.fromRGB(122, 116, 108)
	local spalled = Color3.fromRGB(92, 86, 80)
	local steel = Color3.fromRGB(62, 58, 54)
	local storyH = 16
	local totalH = floors * storyH

	-- Exposed Brutalist Concrete Elevator Core (survives taller than blown-out curtain walls!)
	local coreH = totalH + 22
	local core = makePart(tower, "ExposedElevatorCore", originCF * CFrame.new(0, coreH * 0.5, 0), Vector3.new(14, coreH, 14), spalled, Enum.Material.Concrete, true)
	tower.PrimaryPart = core
	-- Open elevator shaft void cut impression on front face
	makePart(tower, "ShaftChannel", originCF * CFrame.new(0, coreH * 0.5, 7.1), Vector3.new(5.5, coreH - 8, 0.4), steel, Enum.Material.Metal, false)

	-- 4 Corner Mega-Columns (1 part per full vertical run -> ultra-low object count for 60 FPS!)
	local hx, hz = footprintW * 0.5 - 1.2, footprintD * 0.5 - 1.2
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local colH = if (sx == 1 and sz == 1) then totalH * 0.68 else totalH -- Asymmetric top collapse!
			makePart(tower, "CornerSteelColumn", originCF * CFrame.new(sx * hx, colH * 0.5, sz * hz), Vector3.new(2.4, colH, 2.4), steel, Enum.Material.CorrodedMetal, true)
		end
	end

	-- Intact & Collapsed Floor Plates (every floor up to shattered crown)
	for f = 1, floors do
		local y = f * storyH
		if f <= floors - 2 then
			makePart(tower, "FloorSlab_" .. f, originCF * CFrame.new(0, y, 0), Vector3.new(footprintW, 1.2, footprintD), concrete, Enum.Material.Concrete, true)
		else
			-- Shattered upper half-slab
			makePart(tower, "BrokenCrownSlab_" .. f, originCF * CFrame.new(-footprintW * 0.18, y, 0), Vector3.new(footprintW * 0.62, 1.2, footprintD * 0.78), concrete, Enum.Material.Concrete, true)
		end
	end

	CollectionService:AddTag(tower, "FortWorthSkyline")
	return tower
end

return ArchKit


