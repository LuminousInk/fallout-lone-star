--!strict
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
local MIN_Y_STUDS = -64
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
	t:SetMaterialColor(Enum.Material.Sand, Color3.fromRGB(164, 140, 110))
	t:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(124, 104, 86))
	t:SetMaterialColor(Enum.Material.Sandstone, Color3.fromRGB(146, 98, 74))
	t:SetMaterialColor(Enum.Material.Limestone, Color3.fromRGB(182, 168, 144))
	t:SetMaterialColor(Enum.Material.Slate, Color3.fromRGB(98, 90, 82))
	t:SetMaterialColor(Enum.Material.Salt, Color3.fromRGB(178, 170, 156))
	t:SetMaterialColor(Enum.Material.Mud, Color3.fromRGB(68, 58, 48))
	t:SetMaterialColor(Enum.Material.Basalt, Color3.fromRGB(46, 44, 43))
	t:SetMaterialColor(Enum.Material.CrackedLava, Color3.fromRGB(54, 42, 36))
	t:SetMaterialColor(Enum.Material.Asphalt, Color3.fromRGB(66, 65, 63))
	t:SetMaterialColor(Enum.Material.Cobblestone, Color3.fromRGB(110, 102, 94))
	t:SetMaterialColor(Enum.Material.Pebble, Color3.fromRGB(128, 114, 98))
	t:SetMaterialColor(Enum.Material.LeafyGrass, Color3.fromRGB(136, 118, 74))

	pcall(function()
		Lighting.Technology = Enum.Technology.Future
	end)
	Lighting.ClockTime = 16.4
	Lighting.GeographicLatitude = 32.5 -- Strawn / Fort Worth, Texas latitude!
	Lighting.Brightness = 2.8
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.24
	Lighting.Ambient = Color3.fromRGB(58, 50, 44)
	Lighting.OutdoorAmbient = Color3.fromRGB(116, 98, 80)
	Lighting.EnvironmentDiffuseScale = 0.82
	Lighting.EnvironmentSpecularScale = 0.72

	local atmo = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmo.Density = 0.36
	atmo.Offset = 0.18
	atmo.Color = Color3.fromRGB(198, 164, 122) -- Bruised-brass Texas Scorch sky
	atmo.Decay = Color3.fromRGB(140, 106, 78)
	atmo.Glare = 0.44
	atmo.Haze = 2.25
	atmo.Parent = Lighting

	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect") or Instance.new("ColorCorrectionEffect")
	cc.Saturation = -0.21
	cc.Contrast = 0.16
	cc.TintColor = Color3.fromRGB(255, 242, 222)
	cc.Parent = Lighting

	local rays = Lighting:FindFirstChildOfClass("SunRaysEffect") or Instance.new("SunRaysEffect")
	rays.Intensity = 0.14
	rays.Spread = 0.65
	rays.Parent = Lighting

	local bloom = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect")
	bloom.Intensity = 0.34
	bloom.Size = 24
	bloom.Threshold = 1.8
	bloom.Parent = Lighting

	local clouds = t:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Cover = 0.60
	clouds.Density = 0.44
	clouds.Color = Color3.fromRGB(204, 180, 150)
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
		return if pothole > 0.32 then Enum.Material.Ground else Enum.Material.Asphalt
	elseif dirtRoadMask == 1 then
		return Enum.Material.Pebble
	elseif padMask == 1 then
		return Enum.Material.Cobblestone
	elseif slope > 1.12 then
		return WastelandNoise.PickCliffStrataMaterial(wx, wy, wz, strataWarp, seed)
	elseif slope > 0.54 then
		return Enum.Material.Slate
	elseif riverMask == 1 then
		local gravelBar = math.noise(wx * 0.045 + seed, wz * 0.045 + seed)
		return if gravelBar > 0.18 then Enum.Material.Pebble else Enum.Material.Mud
	elseif height < -6 and slope <= 0.24 then
		return Enum.Material.Salt
	else
		local drift = math.noise(wx * 0.014 + seed, wz * 0.014 - seed)
		if drift > 0.22 then
			return Enum.Material.Sand
		elseif drift < -0.34 and slope < 0.20 then
			return Enum.Material.LeafyGrass -- Sparse sun-bleached prairie scrub patches
		else
			return Enum.Material.Ground
		end
	end
end

-- 2. High-Speed Chunked WriteVoxels Builder (uses 1-pass PaddedChunkGrid)
function TerrainBuilder.BuildRegion(cfg: WorldTerrainConfig): { chunksBuilt: number, elapsedSeconds: number }
	local t0 = os.clock()
	local lastYield = t0
	local sizeY = 0
	local chunksBuilt = 0

	-- Pre-allocate reusable 3D voxel tables once to eliminate GC churn across chunks!
	local materials = table.create(CHUNK_VOXELS)
	local occupancies = table.create(CHUNK_VOXELS)
	for vx = 1, CHUNK_VOXELS do
		materials[vx] = table.create(sizeY)
		occupancies[vx] = table.create(sizeY)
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
			local peak = MIN_Y_STUDS+4
			for _,h in heights do peak=math.max(h,peak) end
			local rows = math.ceil((peak-MIN_Y_STUDS)/VOXEL_SIZE)
			for x=1,CHUNK_VOXELS do
				for y=sizeY+1,rows do
					materials[x][y]=table.create(CHUNK_VOXELS,Enum.Material.Air)
					occupancies[x][y]=table.create(CHUNK_VOXELS,0)
				end
				for y=rows+1,sizeY do
					materials[x][y]=nil
					occupancies[x][y]=nil
				end
			end
			sizeY=rows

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

					for vy = 1, sizeY do
						local wy = MIN_Y_STUDS + (vy - 0.5) * VOXEL_SIZE
						local occ = math.clamp((h - wy) / VOXEL_SIZE + 0.5, 0, 1)
						if occ > 0 then
							occupancies[vx][vy][vz] = occ
							if (h - wy) > 12 then
								materials[vx][vy][vz] = Enum.Material.Rock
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
									sWarp,
									cfg.seed
								)
							end
						else
							occupancies[vx][vy][vz] = 0
							materials[vx][vy][vz] = Enum.Material.Air
						end
					end
				end
			end

			local region = Region3.new(
				Vector3.new(startX, MIN_Y_STUDS, startZ),
				Vector3.new(startX + CHUNK_VOXELS * VOXEL_SIZE, MIN_Y_STUDS+sizeY*VOXEL_SIZE, startZ + CHUNK_VOXELS * VOXEL_SIZE)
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


