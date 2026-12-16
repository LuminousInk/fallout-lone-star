--!strict
--!native
--!optimize 2
--[[
	TerrainBuilder.luau
	Chunked WriteVoxels Smooth Terrain Executor, Texas Scorch Material Palette, Future Atmosphere,
	and Ground-Height Raycast Helper for Fallout: Lone Star.
]]

local Lighting = game:GetService("Lighting")
local WastelandNoise = require(script.Parent.WastelandNoise)

local TerrainBuilder = {}

local VOXEL_SIZE = 4
local CHUNK_VOXELS = 32 -- 128x128 studs per chunk
local MIN_Y_STUDS = -76
local MAX_Y_STUDS = 224
local FRAME_BUDGET_SEC = 0.012 -- Yield smoothly before locking Studio/Server heartbeat

export type WorldTerrainConfig = {
	seed: number,
	minChunkX: number,
	maxChunkX: number,
	minChunkZ: number,
	maxChunkZ: number,
	craters: { WastelandNoise.Crater },
	roads: { WastelandNoise.RoadSegment },
	pads: { WastelandNoise.FoundationPad },
	biomes: { WastelandNoise.BiomeZone },
}

-- 1. Desaturated Brazos Scorch (North-Central Texas) Terrain Colors & Bruised-Brass Atmosphere
function TerrainBuilder.ConfigureAtmosphereAndPalette()
	local t = workspace.Terrain
	t.WaterColor = Color3.fromRGB(64, 78, 66)
	t.WaterReflectance = 0.23
	t.WaterTransparency = 0.38
	t.WaterWaveSize = 0.08
	t.WaterWaveSpeed = 6
	t:SetMaterialColor(Enum.Material.Sand, Color3.fromRGB(168, 146, 118))
	t:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(122, 108, 92))
	t:SetMaterialColor(Enum.Material.Sandstone, Color3.fromRGB(138, 104, 82))
	t:SetMaterialColor(Enum.Material.Limestone, Color3.fromRGB(182, 168, 144))
	t:SetMaterialColor(Enum.Material.Slate, Color3.fromRGB(104, 96, 88))
	t:SetMaterialColor(Enum.Material.Salt, Color3.fromRGB(185, 178, 165))
	t:SetMaterialColor(Enum.Material.Mud, Color3.fromRGB(68, 58, 48))
	t:SetMaterialColor(Enum.Material.Basalt, Color3.fromRGB(52, 50, 48))
	t:SetMaterialColor(Enum.Material.CrackedLava, Color3.fromRGB(54, 42, 36))
	t:SetMaterialColor(Enum.Material.Asphalt, Color3.fromRGB(68, 67, 65))
	t:SetMaterialColor(Enum.Material.Cobblestone, Color3.fromRGB(112, 105, 98))
	t:SetMaterialColor(Enum.Material.Rock, Color3.fromRGB(128, 114, 98))
	t:SetMaterialColor(Enum.Material.LeafyGrass, Color3.fromRGB(142, 124, 78))

	Lighting.ClockTime = 16.4
	Lighting.GeographicLatitude = 32.5 -- Strawn / Fort Worth, Texas latitude!
	Lighting.Brightness = 2.8
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.25
	Lighting.Ambient = Color3.fromRGB(58, 50, 44)
	Lighting.OutdoorAmbient = Color3.fromRGB(115, 98, 82)
	Lighting.EnvironmentDiffuseScale = 0.85
	Lighting.EnvironmentSpecularScale = 0.75

	local atmo = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmo.Density = 0.36
	atmo.Offset = 0.18
	atmo.Color = Color3.fromRGB(196, 164, 128) -- Bruised-brass Texas Scorch sky
	atmo.Decay = Color3.fromRGB(142, 110, 82)
	atmo.Glare = 0.45
	atmo.Haze = 2.2
	atmo.Parent = Lighting

	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect") or Instance.new("ColorCorrectionEffect")
	cc.Saturation = -0.22
	cc.Contrast = 0.16
	cc.TintColor = Color3.fromRGB(255, 242, 224)
	cc.Parent = Lighting

	local rays = Lighting:FindFirstChildOfClass("SunRaysEffect") or Instance.new("SunRaysEffect")
	rays.Intensity = 0.14
	rays.Spread = 0.65
	rays.Parent = Lighting

	local bloom = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect")
	bloom.Intensity = 0.35
	bloom.Size = 24
	bloom.Threshold = 1.8
	bloom.Parent = Lighting

	local clouds = t:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Cover = 0.62
	clouds.Density = 0.45
	clouds.Color = Color3.fromRGB(205, 182, 155)
	clouds.Parent = t

	workspace.GlobalWind = Vector3.new(14, 0, 5)
end

local function pickSurfaceMaterial(
	wx: number,
	wy: number,
	wz: number,
	height: number,
	slope: number,
	scorched: number,
	roadMask: number,
	dirtRoadMask: number,
	padMask: number,
	tarMask: number,
	riverMask: number,
	saltMask: number,
	strataWarp: number,
	seed: number
): Enum.Material
	if scorched == 1 then
		return Enum.Material.Basalt
	elseif tarMask == 1 then
		local crust = math.noise(wx * 0.08 + seed, wz * 0.08 - seed)
		return if crust > 0.25 then Enum.Material.Mud else Enum.Material.Basalt
	elseif roadMask == 1 then
		local pothole = math.noise(wx * 0.11 + seed, wz * 0.11 - seed)
		return if pothole > 0.34 then Enum.Material.Ground else Enum.Material.Asphalt
	elseif dirtRoadMask == 1 then
		return Enum.Material.Rock
	elseif padMask == 1 then
		return Enum.Material.Cobblestone
	elseif slope > 1.15 then
		return WastelandNoise.PickCliffStrataMaterial(wx, wy, wz, strataWarp, seed)
	elseif slope > 0.55 then
		return Enum.Material.Slate
	elseif riverMask > 0 then
		local gravelBar = math.noise(wx * 0.045 + seed, wz * 0.045 + seed)
		return if gravelBar > 0.18 then Enum.Material.Rock else Enum.Material.Mud
	elseif (saltMask == 1 or (height < -6 and WastelandNoise.Zone(wx, wz) ~= "iron")) and slope <= 0.24 then
		return Enum.Material.Salt
	else
		-- Mix regional beds with the same weathered ground at the edges of outcrops.
		local zone = WastelandNoise.Zone(wx, wz)
		local drift = math.noise(wx * 0.014 + seed, wz * 0.014 - seed) + 0.28 * math.noise(wx / 21, wz / 17, 36.31)
		local bed = math.noise(wx / 245, wz / 190, 71.4) + 0.51 * drift
		if zone == "iron" then
			-- Strip-mine shale and breaches in the burnt coal seam at Rust-Maw.
			if bed < -0.21 then
				return Enum.Material.Basalt
			end
			if bed > 0.14 then
				return Enum.Material.Sandstone
			end
			if slope > 0.14 then
				return Enum.Material.Slate
			end
		elseif zone == "oil" then
			if bed < -0.21 then
				return Enum.Material.Mud
			end
			if bed > 0.21 or slope > 0.23 then
				return Enum.Material.Slate
			end
		elseif zone == "karst" then
			if slope > 0.18 or bed > 0.08 then
				return Enum.Material.Limestone
			end
			if bed < -0.29 then
				return Enum.Material.Slate
			end
		elseif zone == "divide" then
			if slope > 0.20 or bed > 0.19 then
				return Enum.Material.Sandstone
			end
			if bed < -0.18 then
				return Enum.Material.Slate
			end
		elseif zone == "trinity" then
			if height < 3 and bed < 0.12 then
				return Enum.Material.Mud
			end
			if slope < 0.23 and bed > 0.04 then
				return Enum.Material.LeafyGrass
			end
		elseif zone == "mission" then
			if slope > 0.26 then
				return Enum.Material.Limestone
			end
			if bed > 0.07 then
				return Enum.Material.LeafyGrass
			end
		elseif zone == "webb" then
			if bed > 0.19 then
				return Enum.Material.Limestone
			end
			if slope < 0.12 and bed < -0.14 then
				return Enum.Material.Sand
			end
		elseif zone == "dunes" then
			if bed > -0.29 then
				return Enum.Material.Sand
			end
			if slope > 0.24 then
				return Enum.Material.Sandstone
			end
		end
		if drift > 0.15 then
			return Enum.Material.Sand
		elseif zone == "basin" and drift < -0.34 and slope < 0.20 then
			return Enum.Material.LeafyGrass
		end
		return Enum.Material.Ground
	end
end

-- Resolve only tiles near Shaft 92. Its water table follows the sampled
-- basin floor and is snapped to a cell face for a continuous pool across tiles.
local function poolAt(cfg: WorldTerrainConfig, x: number, z: number): (WastelandNoise.BiomeZone?, number)
	local edge = CHUNK_VOXELS * VOXEL_SIZE
	for _, zone in cfg.biomes do
		if
			zone.kind == "Ravine"
			and zone.bx
			and x + edge >= zone.x
			and x <= zone.bx
			and math.abs(z + edge / 2 - zone.z) <= (zone.poolRadius or zone.radius) * 1.35 + edge / 2
		then
			return zone, -28
		end
		if zone.kind == "KarstSinkhole" and zone.depth > 0 then
			local dx = zone.x - math.clamp(zone.x, x, x + edge)
			local dz = zone.z - math.clamp(zone.z, z, z + edge)
			if dx * dx + dz * dz < (zone.radius * 1.15) ^ 2 then
				local bed = WastelandNoise.SampleColumn(
					zone.x,
					zone.z,
					cfg.seed,
					cfg.craters,
					cfg.roads,
					cfg.pads,
					cfg.biomes
				).height
				return zone, math.round((bed + zone.depth * 0.45) / VOXEL_SIZE) * VOXEL_SIZE
			end
		end
	end
	return nil, MIN_Y_STUDS
end

-- 2. High-Speed Chunked WriteVoxels Builder (uses 1-pass PaddedChunkGrid)
function TerrainBuilder.BuildRegion(cfg: WorldTerrainConfig): { chunksBuilt: number, elapsedSeconds: number }
	local t0 = os.clock()
	local lastYield = t0
	local sizeY = 0
	local chunksBuilt = 0

	-- Pre-allocate reusable 3D voxel tables once to eliminate GC churn across chunks!
	local materials: { { { Enum.Material } } } = {}
	local occupancies: { { { number } } } = {}
	for vx = 1, CHUNK_VOXELS do
		materials[vx] = {}
		occupancies[vx] = {}
	end
	for cx = cfg.minChunkX, cfg.maxChunkX do
		for cz = cfg.minChunkZ, cfg.maxChunkZ do
			local startX = cx * CHUNK_VOXELS * VOXEL_SIZE
			local startZ = cz * CHUNK_VOXELS * VOXEL_SIZE

			local grid = WastelandNoise.SampleChunkGrid(
				startX,
				startZ,
				CHUNK_VOXELS,
				VOXEL_SIZE,
				cfg.seed,
				cfg.craters,
				cfg.roads,
				cfg.pads,
				cfg.biomes
			)
			local cols = grid.cols
			local heights = grid.heights
			local karst, waterline = poolAt(cfg, startX, startZ)
			local peak = math.max(-16, waterline)
			for _, h in heights do
				peak = math.max(h, peak)
			end
			local rows = math.ceil((peak - MIN_Y_STUDS) / VOXEL_SIZE)
			for x = 1, CHUNK_VOXELS do
				for y = sizeY + 1, rows do
					materials[x][y] = table.create(CHUNK_VOXELS, Enum.Material.Air)
					occupancies[x][y] = table.create(CHUNK_VOXELS, 0)
				end
				for y = rows + 1, sizeY do
					materials[x][y] = nil
					occupancies[x][y] = nil
				end
			end
			sizeY = rows

			-- Track active Y bounds in this chunk to skip empty sky voxels
			for vx = 1, CHUNK_VOXELS do
				local wx = startX + (vx - 0.5) * VOXEL_SIZE
				local gx = vx -- gx in [1 .. CHUNK_VOXELS] inside 0-indexed [0 .. cols-1]
				for vz = 1, CHUNK_VOXELS do
					local wz = startZ + (vz - 0.5) * VOXEL_SIZE
					local gz = vz

					local centerIdx = gx * cols + gz + 1
					local h = heights[centerIdx]
					local hx1 = heights[(gx + 1) * cols + gz + 1]
					local hx0 = heights[(gx - 1) * cols + gz + 1]
					local hz1 = heights[gx * cols + (gz + 1) + 1]
					local hz0 = heights[gx * cols + (gz - 1) + 1]

					local dx = (hx1 - hx0) / (VOXEL_SIZE * 2)
					local dz = (hz1 - hz0) / (VOXEL_SIZE * 2)
					local slope = math.sqrt(dx * dx + dz * dz)

					local scorched = grid.scorched[centerIdx]
					local roadM = grid.roadMask[centerIdx]
					local dirtM = grid.dirtRoadMask[centerIdx]
					local padM = grid.padMask[centerIdx]
					local tarM = grid.tarMask[centerIdx]
					local riverM = grid.riverMask[centerIdx]
					local sWarp = grid.strataWarp[centerIdx]
					local flooded = riverM == 2
					local margin: Enum.Material? = nil
					if karst and roadM == 0 and dirtM == 0 and padM == 0 then
						local ravine = karst.kind == "Ravine" and karst.bx and wx >= karst.x and wx <= karst.bx
						local dist2 = if ravine then (wz - karst.z) ^ 2 else (wx - karst.x) ^ 2 + (wz - karst.z) ^ 2
						if dist2 < ((karst.poolRadius or karst.radius) * 1.15) ^ 2 then
							flooded = h < waterline and (karst.kind == "Ravine" or dist2 < (karst.radius * 0.78) ^ 2)
							if h < waterline + 2 then
								margin = if slope > 0.38 then Enum.Material.Slate else Enum.Material.Mud
							elseif slope > 0.32 then
								local seam = math.noise(wx / 25, wz / 31, 16.34)
									+ math.noise(wx / 9, wz / 8, 8.7) * 0.28
								margin = if slope > 0.72 or seam < -0.14
									then Enum.Material.Rock
									elseif seam > 0.24 then Enum.Material.Limestone
									else Enum.Material.Sandstone
							end
						end
					end

					-- Only sheer faces vary with voxel Y. Reuse other surfaces down the column.
					local surface: Enum.Material? = margin
					for vy = 1, sizeY do
						local wy = MIN_Y_STUDS + (vy - 0.5) * VOXEL_SIZE
						local occ = math.clamp((h - wy) / VOXEL_SIZE + 0.5, 0, 1)
						if occ > 0 then
							occupancies[vx][vy][vz] = occ
							if (h - wy) > 12 then
								materials[vx][vy][vz] = Enum.Material.Rock
							elseif surface then
								materials[vx][vy][vz] = surface
							else
								materials[vx][vy][vz] = pickSurfaceMaterial(
									wx,
									wy,
									wz,
									h,
									slope,
									scorched,
									roadM,
									dirtM,
									padM,
									tarM,
									riverM,
									grid.saltMask[centerIdx],
									sWarp,
									cfg.seed
								)
								if slope <= 1.15 then
									surface = materials[vx][vy][vz]
								end
							end
						elseif flooded and wy < (if riverM == 2 then -20 else waterline) then
							-- Never replace even a partially occupied solid voxel.
							occupancies[vx][vy][vz] = 1
							materials[vx][vy][vz] = Enum.Material.Water
						else
							occupancies[vx][vy][vz] = 0
							materials[vx][vy][vz] = Enum.Material.Air
						end
					end
				end
			end

			local region = Region3.new(
				Vector3.new(startX, MIN_Y_STUDS, startZ),
				Vector3.new(
					startX + CHUNK_VOXELS * VOXEL_SIZE,
					MIN_Y_STUDS + sizeY * VOXEL_SIZE,
					startZ + CHUNK_VOXELS * VOXEL_SIZE
				)
			):ExpandToGrid(VOXEL_SIZE)

			workspace.Terrain:WriteVoxels(region, VOXEL_SIZE, materials, occupancies)
			chunksBuilt += 1

			if os.clock() - lastYield >= FRAME_BUDGET_SEC then
				task.wait()
				lastYield = os.clock()
			end
		end
	end

	return {
		chunksBuilt = chunksBuilt,
		elapsedSeconds = os.clock() - t0,
	}
end

-- 3. Universal Ground Elevation Helper (replaces hardcoded Y=0 across Frontier/Combat/Vehicles!)
local groundRayParams = RaycastParams.new()
groundRayParams.FilterType = Enum.RaycastFilterType.Include
groundRayParams.IgnoreWater = true

function TerrainBuilder.GetGroundY(x: number, z: number, fallbackCfg: WorldTerrainConfig?): (number, Vector3)
	groundRayParams.FilterDescendantsInstances = { workspace.Terrain }
	local hit = workspace:Raycast(Vector3.new(x, MAX_Y_STUDS + 40, z), Vector3.new(0, -400, 0), groundRayParams)
	if hit then
		return hit.Position.Y, hit.Normal
	end
	if fallbackCfg then
		local col = WastelandNoise.SampleColumn(
			x,
			z,
			fallbackCfg.seed,
			fallbackCfg.craters,
			fallbackCfg.roads,
			fallbackCfg.pads,
			fallbackCfg.biomes
		)
		return col.height, Vector3.yAxis
	end
	return 0, Vector3.yAxis
end

return TerrainBuilder
