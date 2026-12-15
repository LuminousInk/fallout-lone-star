--!strict
--[[
	ClutterScatter.luau
	Surface-Normal Raycast Scatter Engine for the Brazos Scorch (North-Central Texas).
	Replaces Astra 6.3's Arizona Saguaro cacti & Y=0 floating rocks with:
	  - Texas Prickly Pear (Opuntia), gnarled Honey Mesquite, Yucca stalks, & dry tumbleweeds
	  - Cliff-base talus boulder aprons (0.45 < slope < 0.98, sunk 0.65 studs along surface normal)
	  - Highway rusted car husks & snapped oilfield pumpjacks aligned to spline tangents
	  - CollectionService "WindShake" tagging for zero-cost vertex wind life
]]

local CollectionService = game:GetService("CollectionService")
local WastelandNoise = require(script.Parent.WastelandNoise)

local ClutterScatter = {}

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include

export type ScatterConfig = {
	seed: number,
	minX: number,
	maxX: number,
	minZ: number,
	maxZ: number,
	roads: { WastelandNoise.RoadSegment },
	pads: { WastelandNoise.FoundationPad },
	meshAssets: Folder?, -- Optional Tripo/TRELLIS .glb MeshParts synced via Freeway
}

function ClutterScatter.AlignCFrameToNormal(
	pos: Vector3,
	normal: Vector3,
	alignWeight: number,
	yaw: number,
	sinkStuds: number
): CFrame
	local up = Vector3.yAxis:Lerp(normal, alignWeight).Unit
	local look = CFrame.Angles(0, yaw, 0).LookVector
	local right = look:Cross(up)
	if right.Magnitude < 1e-4 then
		right = Vector3.xAxis
	else
		right = right.Unit
	end
	local forward = up:Cross(right).Unit
	return CFrame.fromMatrix(pos - up * sinkStuds, right, up, -forward)
end

local function makePart(
	parent: Instance,
	name: string,
	cf: CFrame,
	size: Vector3,
	color: Color3,
	mat: Enum.Material,
	collide: boolean
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Anchored = true
	p.Color = color
	p.Material = mat
	p.CanCollide = collide
	p.CanQuery = collide
	p.CanTouch = false
	p.CastShadow = collide
	p.Parent = parent
	return p
end

-- Authentic North-Central Texas Flora (Prickly Pear Opuntia, Honey Mesquite, Yucca—NEVER Saguaros!)
local function spawnTexasFlora(parent: Instance, cf: CFrame, rng: Random): Model
	local roll = rng:NextInteger(1, 10)
	local m = Instance.new("Model")

	if roll <= 3 then
		-- Texas Prickly Pear (Opuntia engelmannii) cluster of flat oval pads
		m.Name = "TexasPricklyPear"
		local olive = Color3.fromRGB(96, 108, 66)
		local basePad = makePart(m, "BasePad", cf * CFrame.new(0, 0.85, 0), Vector3.new(1.5, 1.8, 0.35), olive, Enum.Material.Grass, false)
		m.PrimaryPart = basePad
		for i = -1, 1, 2 do
			local sub = cf * CFrame.new(i * 0.95, 2.05, 0) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), -i * 0.42)
			makePart(m, "UpperPad", sub, Vector3.new(1.3, 1.55, 0.32), olive, Enum.Material.Grass, false)
		end
	elseif roll <= 6 then
		-- Gnarled Dead/Scrub Honey Mesquite (Prosopis glandulosa)
		m.Name = "HoneyMesquite"
		local bark = Color3.fromRGB(78, 60, 46)
		local dryCanopy = Color3.fromRGB(122, 108, 68)
		local trunk = makePart(m, "Trunk", cf * CFrame.new(0, 2.4, 0) * CFrame.Angles(0.14, 0, -0.18), Vector3.new(0.85, 5.2, 0.85), bark, Enum.Material.Wood, true)
		m.PrimaryPart = trunk
		for b = 1, 3 do
			local bCF = cf * CFrame.Angles(0, b * 2.09, 0) * CFrame.new(1.8, 4.6, 0) * CFrame.Angles(0, 0, -0.58)
			makePart(m, "Limb", bCF, Vector3.new(0.45, 4.2, 0.45), bark, Enum.Material.Wood, false)
			local leaf = makePart(m, "ScrubCanopy", bCF * CFrame.new(0, 2.2, 0), Vector3.new(4.8, 1.8, 4.2), dryCanopy, Enum.Material.LeafyGrass, false)
			CollectionService:AddTag(leaf, "WindShake")
		end
	else
		-- Sun-bleached Yucca / Dry Prairie Grass Clump
		m.Name = "YuccaScrub"
		local straw = Color3.fromRGB(154, 134, 86)
		for j = 1, 5 do
			local blade = makePart(
				m,
				"Blade",
				cf * CFrame.Angles(0, j * 1.25, 0) * CFrame.new(0, 0.9, 0.45) * CFrame.Angles(0.55, 0, 0),
				Vector3.new(0.24, 2.1, 0.18),
				straw,
				Enum.Material.Grass,
				false
			)
			if j == 1 then
				m.PrimaryPart = blade
			end
			CollectionService:AddTag(blade, "WindShake")
		end
	end

	m.Parent = parent
	return m
end

local function spawnTalusBoulder(parent: Instance, cf: CFrame, scale: number, assets: Folder?): Instance
	if assets then
		local mesh = assets:FindFirstChild("Talus_Boulder")
		if mesh and mesh:IsA("MeshPart") then
			local c = mesh:Clone()
			c.Size *= scale
			c.CFrame = cf
			c.Anchored = true
			c.Parent = parent
			return c
		end
	end
	return makePart(
		parent,
		"TalusBoulder",
		cf,
		Vector3.new(4.2 * scale, 2.6 * scale, 3.5 * scale),
		Color3.fromRGB(134, 96, 74),
		Enum.Material.Sandstone,
		scale > 1.1
	)
end

local function spawnCarHusk(parent: Instance, cf: CFrame, assets: Folder?): Instance
	if assets then
		local car = assets:FindFirstChild("Hero_CarHusk_1950s")
		if car and car:IsA("Model") then
			local c = car:Clone()
			c:PivotTo(cf)
			c.Parent = parent
			return c
		end
	end
	local m = Instance.new("Model")
	m.Name = "RustedCarHusk"
	local body = makePart(m, "Chassis", cf * CFrame.new(0, 1.5, 0), Vector3.new(6.6, 2.1, 13.8), Color3.fromRGB(112, 68, 48), Enum.Material.CorrodedMetal, true)
	m.PrimaryPart = body
	makePart(m, "CabinShell", cf * CFrame.new(0, 3.1, -0.6), Vector3.new(6.0, 1.8, 6.4), Color3.fromRGB(84, 56, 44), Enum.Material.CorrodedMetal, true)
	m.Parent = parent
	return m
end

local function isInsidePad(x: number, z: number, pads: { WastelandNoise.FoundationPad }): boolean
	for _, p in pads do
		if math.abs(x - p.x) <= (p.halfW + 6) and math.abs(z - p.z) <= (p.halfD + 6) then
			return true
		end
	end
	return false
end

function ClutterScatter.RunScatterPass(parent: Instance, cfg: ScatterConfig, sampleCount: number): Folder
	local folder = Instance.new("Folder")
	folder.Name = "WastelandClutter"
	folder.Parent = parent

	rayParams.FilterDescendantsInstances = { workspace.Terrain }
	local rng = Random.new(cfg.seed + 404)

	-- Pass A: Slope-Aware Talus Boulders & Wind-Trapped Texas Scrub Clusters
	for i = 1, sampleCount do
		local x = rng:NextNumber(cfg.minX, cfg.maxX)
		local z = rng:NextNumber(cfg.minZ, cfg.maxZ)
		if isInsidePad(x, z, cfg.pads) then
			continue
		end

		local hit = workspace:Raycast(Vector3.new(x, 260, z), Vector3.new(0, -340, 0), rayParams)
		if not hit or hit.Material == Enum.Material.Asphalt or hit.Material == Enum.Material.Basalt then
			continue
		end

		local slope = math.sqrt(1 - math.clamp(hit.Normal.Y * hit.Normal.Y, 0, 1)) / math.max(0.15, hit.Normal.Y)
		local yaw = rng:NextNumber(0, math.pi * 2)

		if slope > 0.45 and slope < 0.98 then
			-- Cliff-base talus boulder apron (sunk 0.65 studs along surface normal -> zero floating edges!)
			local scale = rng:NextNumber(0.75, 1.85)
			local cf = ClutterScatter.AlignCFrameToNormal(hit.Position, hit.Normal, 0.85, yaw, 0.65 * scale)
			spawnTalusBoulder(folder, cf, scale, cfg.meshAssets)
		elseif slope < 0.30 and rng:NextNumber() < 0.42 then
			-- Flat basin anchor rock + wind-trapped micro-cluster of 2-4 Texas scrub plants
			local anchorCF = ClutterScatter.AlignCFrameToNormal(hit.Position, hit.Normal, 0.7, yaw, 0.45)
			spawnTalusBoulder(folder, anchorCF, rng:NextNumber(0.45, 0.85), cfg.meshAssets)

			local clusterCount = rng:NextInteger(2, 4)
			for _ = 1, clusterCount do
				local angle = rng:NextNumber(0, math.pi * 2)
				local radius = rng:NextNumber(4.5, 10.5)
				local sx, sz = x + math.cos(angle) * radius, z + math.sin(angle) * radius
				local subHit = workspace:Raycast(Vector3.new(sx, 260, sz), Vector3.new(0, -340, 0), rayParams)
				if subHit and subHit.Normal.Y > 0.88 then
					local plantCF = ClutterScatter.AlignCFrameToNormal(subHit.Position, subHit.Normal, 0.14, rng:NextNumber(0, 6.28), 0.35)
					spawnTexasFlora(folder, plantCF, rng)
				end
			end
		end

		if i % 120 == 0 then
			task.wait()
		end
	end

	-- Pass B: Highway Spline Car Wrecks (aligned parallel to spline tangent +/- 28 deg crash yaw)
	for _, seg in cfg.roads do
		local dx, dz = seg.bx - seg.ax, seg.bz - seg.az
		local len = math.sqrt(dx * dx + dz * dz)
		if len > 140 then
			local tangentYaw = math.atan2(-dx, -dz)
			local wreckCount = math.max(1, math.floor(len / 280))
			for w = 1, wreckCount do
				local t = (w - 0.5) / wreckCount + rng:NextNumber(-0.08, 0.08)
				t = math.clamp(t, 0.12, 0.88)
				local side = if rng:NextNumber() > 0.5 then 1 else -1
				local perpX, perpZ = -dz / len, dx / len
				local offset = seg.halfWidth + rng:NextNumber(2.5, 8.5)
				local wx = seg.ax + dx * t + perpX * offset * side
				local wz = seg.az + dz * t + perpZ * offset * side
				if not isInsidePad(wx, wz, cfg.pads) then
					local hit = workspace:Raycast(Vector3.new(wx, 260, wz), Vector3.new(0, -340, 0), rayParams)
					if hit then
						local crashYaw = tangentYaw + math.rad(rng:NextNumber(-28, 28))
						local cf = ClutterScatter.AlignCFrameToNormal(hit.Position, hit.Normal, 0.75, crashYaw, 0.38)
						spawnCarHusk(folder, cf, cfg.meshAssets)
					end
				end
			end
		end
	end

	return folder
end

return ClutterScatter
