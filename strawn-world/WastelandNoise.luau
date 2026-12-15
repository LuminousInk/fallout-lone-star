--!strict
--!native
--!optimize 2
--[[
	WastelandNoise-v2.luau
	16,384 x 16,384 Stud Strawn-to-Fort-Worth (Palo Pinto / Brazos Scorch) Geological Solver.
	Specifically engineered to fix Astra 6.3's checkpoint 3d4ce94 bottlenecks:
	  1. Eliminates the 7.6-second terrain sample bottleneck on 2.7M+ columns via Per-Chunk AABB Spatial
	     Pre-Filtering (each 128x128 chunk only evaluates road segments, craters, and among the 113 roadside
	     pads that actually intersect its expanded bounding box) + 1-pass PaddedChunkGrid slope caching.
	  2. Eliminates uniform pale geological bands in the 212-stud Western Impact Crater & Western Canyon
	     using dipping Pennsylvanian Strawn-Group limestone/shale cuesta strata + lateral weathering pinch-outs.
]]

local WastelandNoise = {}

export type Crater = {
	x: number,
	z: number,
	radius: number, -- e.g. 106 studs for the 212-stud Western Impact Crater
	depth: number,
	escapeAngle1: number?,
	escapeAngle2: number?,
}

export type FoundationPad = {
	name: string,
	x: number,
	z: number,
	halfW: number,
	halfD: number,
	blendSkirt: number,
	elevation: number,
}

export type RoadSegment = {
	ax: number,
	az: number,
	bx: number,
	bz: number,
	halfWidth: number,
	shoulder: number,
	elevationA: number,
	elevationB: number,
	isDirt: boolean?,
	isBuriedHighway: boolean?, -- For I-20 Loop drifted sand/cobble burial
}

export type BiomeZone = {
	kind: "KarstSinkhole" | "TarBasin" | "Riverbed" | "SaltBasin" | "FloodplainTerrace",
	x: number,
	z: number,
	bx: number?,
	bz: number?,
	radius: number,
	depth: number,
}

export type ColumnSample = {
	height: number,
	scorched: number,
	roadMask: number,
	buriedRoadMask: number,
	dirtRoadMask: number,
	padMask: number,
	tarMask: number,
	riverMask: number,
	saltMask: number,
	strataWarp: number,
}

export type PaddedChunkGrid = {
	cols: number,
	heights: { number },
	scorched: { number },
	roadMask: { number },
	buriedRoadMask: { number },
	dirtRoadMask: { number },
	padMask: { number },
	tarMask: { number },
	riverMask: { number },
	saltMask: { number },
	strataWarp: { number },
}

local function smoothstep(edge0: number, edge1: number, x: number): number
	local denom = edge1 - edge0
	if math.abs(denom) < 1e-6 then
		return if x >= edge1 then 1 else 0
	end
	local t = math.clamp((x - edge0) / denom, 0, 1)
	return t * t * (3 - 2 * t)
end

local function fbm(x: number, z: number, seed: number, octaves: number, lacunarity: number, gain: number): number
	local total = 0
	local frequency = 1
	local amplitude = 1
	local maxValue = 0
	for i = 1, octaves do
		total += math.noise(x * frequency + seed, z * frequency - seed, i * 17.3) * amplitude
		maxValue += amplitude
		amplitude *= gain
		frequency *= lacunarity
	end
	return total / maxValue
end

local function ridgedNoise(x: number, z: number, seed: number, octaves: number): number
	local total = 0
	local frequency = 1
	local amplitude = 0.5
	local weight = 1
	for i = 1, octaves do
		local n = 1 - math.abs(math.noise(x * frequency + seed, z * frequency + seed, i * 31.7))
		n = n * n * weight
		weight = math.clamp(n * 2, 0, 1)
		total += n * amplitude
		frequency *= 2.12
		amplitude *= 0.5
	end
	return total
end

local function cuestaTerrace(height: number, stepSize: number, sharpness: number, ledgeJitter: number): number
	local adjustedStep = math.max(6, stepSize + ledgeJitter * 5.0)
	local step = math.floor(height / adjustedStep)
	local remainder = (height - step * adjustedStep) / adjustedStep
	local smoothRem = math.clamp((remainder - 0.5) * sharpness + 0.5, 0, 1)
	return (step + smoothRem) * adjustedStep
end

-- Fast AABB spatial pre-filter for a chunk [minX..maxX, minZ..maxZ]
local function filterChunkFeatures(
	minX: number,
	maxX: number,
	minZ: number,
	maxZ: number,
	craters: { Crater },
	roads: { RoadSegment },
	pads: { FoundationPad },
	biomes: { BiomeZone }
): ({ Crater }, { RoadSegment }, { FoundationPad }, { BiomeZone })
	local localCraters = {}
	for _, c in craters do
		local reach = c.radius * 1.55
		if (c.x + reach) >= minX and (c.x - reach) <= maxX and (c.z + reach) >= minZ and (c.z - reach) <= maxZ then
			table.insert(localCraters, c)
		end
	end

	local localRoads = {}
	for _, r in roads do
		local reach = r.halfWidth + r.shoulder + 4
		local rMinX = math.min(r.ax, r.bx) - reach
		local rMaxX = math.max(r.ax, r.bx) + reach
		local rMinZ = math.min(r.az, r.bz) - reach
		local rMaxZ = math.max(r.az, r.bz) + reach
		if rMaxX >= minX and rMinX <= maxX and rMaxZ >= minZ and rMinZ <= maxZ then
			table.insert(localRoads, r)
		end
	end

	local localPads = {}
	for _, p in pads do
		local reachX = p.halfW + p.blendSkirt + 4
		local reachZ = p.halfD + p.blendSkirt + 4
		if (p.x + reachX) >= minX and (p.x - reachX) <= maxX and (p.z + reachZ) >= minZ and (p.z - reachZ) <= maxZ then
			table.insert(localPads, p)
		end
	end

	local localBiomes = {}
	for _, b in biomes do
		local reach = b.radius * 1.35 + 32
		local bMinX = math.min(b.x, b.bx or b.x) - reach
		local bMaxX = math.max(b.x, b.bx or b.x) + reach
		local bMinZ = math.min(b.z, b.bz or b.z) - reach
		local bMaxZ = math.max(b.z, b.bz or b.z) + reach
		if bMaxX >= minX and bMinX <= maxX and bMaxZ >= minZ and bMinZ <= maxZ then
			table.insert(localBiomes, b)
		end
	end

	return localCraters, localRoads, localPads, localBiomes
end

local function sampleBiomes(wx: number, wz: number, baseH: number, biomes: { BiomeZone }): (number, number, number, number)
	local h = baseH
	local tarMask = 0
	local riverMask = 0
	local saltMask = 0
	for _, b in biomes do
		if b.kind == "Riverbed" and b.bx and b.bz then
			local abx, abz = b.bx - b.x, b.bz - b.z
			local lenSq = abx * abx + abz * abz
			local t = if lenSq > 0 then math.clamp(((wx - b.x) * abx + (wz - b.z) * abz) / lenSq, 0, 1) else 0
			local px, pz = b.x + abx * t, b.z + abz * t
			local meander = math.noise(wx * 0.0038, wz * 0.0038, 71.9) * 32
			local dist = math.abs(math.sqrt((wx - px) ^ 2 + (wz - pz) ^ 2) + meander * 0.35)
			if dist < b.radius then
				local bank = 1 - smoothstep(b.radius * 0.36, b.radius, dist)
				h -= b.depth * bank
				if dist < b.radius * 0.54 then
					riverMask = 1
				end
			end
		elseif b.kind == "KarstSinkhole" then
			local dist = math.sqrt((wx - b.x) ^ 2 + (wz - b.z) ^ 2)
			local rNorm = dist / b.radius
			if rNorm < 1.28 then
				local throat = 1 - smoothstep(0.32, 1.08, rNorm)
				local ledgeBreak = math.floor(throat * 6) / 6
				h -= b.depth * (throat * 0.72 + ledgeBreak * 0.28)
			end
		elseif b.kind == "TarBasin" then
			local dist = math.sqrt((wx - b.x) ^ 2 + (wz - b.z) ^ 2)
			if dist < b.radius then
				local bowl = 1 - smoothstep(b.radius * 0.42, b.radius, dist)
				h -= b.depth * bowl
				if dist < b.radius * 0.65 then
					tarMask = 1
				end
			end
		elseif b.kind == "SaltBasin" then
			local dist = math.sqrt((wx - b.x) ^ 2 + (wz - b.z) ^ 2)
			if dist < b.radius then
				local pan = 1 - smoothstep(b.radius * 0.55, b.radius, dist)
				h += (-10 - h) * pan * 0.85
				if dist < b.radius * 0.68 then
					saltMask = 1
				end
			end
		elseif b.kind == "FloodplainTerrace" then
			local dist = math.sqrt((wx - b.x) ^ 2 + (wz - b.z) ^ 2)
			if dist < b.radius then
				local terraceVal = math.floor((h + 24) / 10) * 10 - 24
				local blend = 1 - smoothstep(b.radius * 0.5, b.radius, dist)
				h += (terraceVal - h) * blend * 0.7
			end
		end
	end
	return h, tarMask, riverMask, saltMask
end

local function sampleRoads(wx: number, wz: number, baseH: number, roads: { RoadSegment }): (number, number, number, number)
	local h = baseH
	local roadMask = 0
	local buriedMask = 0
	local dirtMask = 0
	for _, seg in roads do
		local abx, abz = seg.bx - seg.ax, seg.bz - seg.az
		local lenSq = abx * abx + abz * abz
		local t = if lenSq > 0 then math.clamp(((wx - seg.ax) * abx + (wz - seg.az) * abz) / lenSq, 0, 1) else 0
		local px, pz = seg.ax + abx * t, seg.az + abz * t
		local dist = math.sqrt((wx - px) ^ 2 + (wz - pz) ^ 2)
		local totalSpan = seg.halfWidth + seg.shoulder
		if dist < totalSpan then
			local targetY = seg.elevationA + (seg.elevationB - seg.elevationA) * t
			if seg.isBuriedHighway then
				-- Partially buried drift mounds across sunken I-20 / western canyon cobblestones
				local drift = math.max(0, math.noise(wx * 0.032, wz * 0.032, 19.4)) * 2.2
				targetY += drift
			end
			local blend = 1 - smoothstep(seg.halfWidth, totalSpan, dist)
			h += (targetY - h) * blend
			if dist <= seg.halfWidth then
				if seg.isDirt then
					dirtMask = 1
				elseif seg.isBuriedHighway then
					buriedMask = 1
				else
					roadMask = 1
				end
			end
		end
	end
	return h, roadMask, buriedMask, dirtMask
end

local function samplePads(wx: number, wz: number, baseH: number, pads: { FoundationPad }): (number, number)
	local h = baseH
	local padMask = 0
	for _, pad in pads do
		local dx = math.max(math.abs(wx - pad.x) - pad.halfW, 0)
		local dz = math.max(math.abs(wz - pad.z) - pad.halfD, 0)
		local outsideDist = math.sqrt(dx * dx + dz * dz)
		if outsideDist < pad.blendSkirt then
			local blend = 1 - smoothstep(0, pad.blendSkirt, outsideDist)
			h += (pad.elevation - h) * blend
			if outsideDist <= 2.5 then
				padMask = 1
			end
		end
	end
	return h, padMask
end

-- 212-Stud Western Impact Crater Stamper (radius = 106) with 2 walkable escape routes & irregular rim!
local function applyCraters(wx: number, wz: number, baseH: number, craters: { Crater }): (number, number)
	local h = baseH
	local scorched = 0
	for _, c in craters do
		local dx, dz = wx - c.x, wz - c.z
		local angle = math.atan2(dz, dx)
		-- Radial rim warp breaks circular artificial geometry
		local rimJitter = 1 + math.noise(math.cos(angle) * 2.4 + c.x * 0.01, math.sin(angle) * 2.4 + c.z * 0.01, 88.2) * 0.09
		local dist = math.sqrt(dx * dx + dz * dz)
		local rNorm = dist / (c.radius * rimJitter)
		if rNorm < 1.38 then
			local a1 = c.escapeAngle1 or 0.48
			local a2 = c.escapeAngle2 or -2.32
			local diff1 = math.abs(math.atan2(math.sin(angle - a1), math.cos(angle - a1)))
			local diff2 = math.abs(math.atan2(math.sin(angle - a2), math.cos(angle - a2)))
			local rampMask = math.max(1 - smoothstep(0.14, 0.35, diff1), 1 - smoothstep(0.14, 0.35, diff2))

			if rNorm < 1.0 then
				local bowl = (rNorm * rNorm - 1) * c.depth
				local rampGrade = (rNorm - 1) * (c.depth * 0.56)
				h += bowl + (rampGrade - bowl) * rampMask
				if rNorm < 0.76 and rampMask < 0.48 then
					scorched = 1
				end
			else
				local rimT = (1.38 - rNorm) / 0.38
				local ejecta = rimT * rimT * (c.depth * 0.22) * (1 - rampMask * 0.85)
				h += ejecta
			end
		end
	end
	return h, scorched
end

local function relief(worldX:number, worldZ:number, seed:number): number
 -- 1. Domain Warping (Strawn flash-flood arroyos & Northern Divide wind erosion)
	local warpX = fbm(worldX * 0.00095, worldZ * 0.00095, seed + 101, 3, 2.0, 0.5) * 94
	local warpZ = fbm(worldX * 0.00095, worldZ * 0.00095, seed + 202, 3, 2.0, 0.5) * 94
	local wx, wz = worldX + warpX, worldZ + warpZ

	-- 2. Rolling Strawn Prairie, Caliche Flats, & Distant Variety Mask (stops repetitive distant cones)
	local regionalScale = fbm(worldX * 0.00018, worldZ * 0.00018, seed + 55, 2, 2.0, 0.5)
	local flats = fbm(wx * 0.00068, wz * 0.00068, seed, 4, 2.0, 0.46) * (22 + regionalScale * 10)

	-- 3. Palo Pinto Cuesta Escarpments & Western Canyon Walls
	local mesaMask = math.clamp(fbm(wx * 0.00032, wz * 0.00032, seed + 500, 3, 2.0, 0.5) + 0.24, 0, 1)
	mesaMask *= mesaMask
	local ledgeJitter = math.noise(wx * 0.0028 + seed, wz * 0.0028 - seed)
	local rawMesa = ridgedNoise(wx * 0.00125, wz * 0.00125, seed + 999, 5) * 174
	local h = flats + cuestaTerrace(rawMesa, 20, 3.05, ledgeJitter) * mesaMask

	return h
end
function WastelandNoise.SampleColumn(
	worldX: number,
	worldZ: number,
	seed: number,
	craters: { Crater },
	roads: { RoadSegment },
	pads: { FoundationPad },
	biomes: { BiomeZone }, base: number?
): ColumnSample
	local h = base or relief(worldX,worldZ,seed)
 -- 4. 3D Pennsylvanian Bedding Plane Warp (breaks uniform pale horizontal bands in craters & canyons!)
	local cuestaDip = (worldX * 0.026 - worldZ * 0.018) -- Regional NW dip across Palo Pinto -> Tarrant County
	local foldWarp = fbm(worldX * 0.0042, worldZ * 0.0042, seed + 777, 3, 2.15, 0.52) * 16.5
	local faultOffset = math.floor(math.noise(worldX * 0.011, worldZ * 0.011, seed + 333) * 3.8) * 2.8
	local strataWarp = cuestaDip + foldWarp + faultOffset

	-- 5. Regional Biomes, 17 Highways, 113 Roadside/District Pads, & Impact Craters
	local tarMask, riverMask, saltMask = 0, 0, 0
	h, tarMask, riverMask, saltMask = sampleBiomes(worldX, worldZ, h, biomes)

	local roadMask, buriedRoadMask, dirtRoadMask = 0, 0, 0
	h, roadMask, buriedRoadMask, dirtRoadMask = sampleRoads(worldX, worldZ, h, roads)

	local padMask = 0
	h, padMask = samplePads(worldX, worldZ, h, pads)

	local scorched = 0
	h, scorched = applyCraters(worldX, worldZ, h, craters)

	return {
		height = h,
		scorched = scorched,
		roadMask = roadMask,
		buriedRoadMask = buriedRoadMask,
		dirtRoadMask = dirtRoadMask,
		padMask = padMask,
		tarMask = tarMask,
		riverMask = riverMask,
		saltMask = saltMask,
		strataWarp = strataWarp,
	}
end

function WastelandNoise.SampleChunkGrid(
	startX: number,
	startZ: number,
	chunkVoxels: number,
	voxelSize: number,
	seed: number,
	craters: { Crater },
	roads: { RoadSegment },
	pads: { FoundationPad },
	biomes: { BiomeZone }
): PaddedChunkGrid
	local cols = chunkVoxels + 2
	local span = cols * voxelSize
	-- O(1) per-column inner loops via chunk AABB pre-filtering!
	local cCraters, cRoads, cPads, cBiomes = filterChunkFeatures(
		startX - voxelSize,
		startX + span,
		startZ - voxelSize,
		startZ + span,
		craters,
		roads,
		pads,
		biomes
	)

	local total = cols * cols
	local heights = table.create(total, 0)
	local scorched = table.create(total, 0)
	local roadMask = table.create(total, 0)
	local buriedRoadMask = table.create(total, 0)
	local dirtRoadMask = table.create(total, 0)
	local padMask = table.create(total, 0)
	local tarMask = table.create(total, 0)
	local riverMask = table.create(total, 0)
	local saltMask = table.create(total, 0)
	local strataWarp = table.create(total, 0)

	-- Sample broad landforms every four voxels on a world-aligned lattice.
	-- Apply roads, crater exits, pad edges and bedding per voxel below.
	local step=voxelSize*4
	local x0,z0=math.floor((startX-voxelSize)/step),math.floor((startZ-voxelSize)/step)
	local nodes={}
	for i=x0,math.ceil((startX+span)/step) do
		local row={}
		nodes[i]=row
		for j=z0,math.ceil((startZ+span)/step) do
			row[j]=relief(i*step,j*step,seed)
		end
	end
	for gx = 0, cols - 1 do
		local wx = startX + (gx - 0.5) * voxelSize
		local rowOffset = gx * cols
		for gz = 0, cols - 1 do
			local wz = startZ + (gz - 0.5) * voxelSize
			local idx = rowOffset + gz + 1
			local i,j=math.floor(wx/step),math.floor(wz/step)
			local tx,tz=wx/step-i,wz/step-j
			local a,b=nodes[i],nodes[i+1]
			local h=(a[j]*(1-tz)+a[j+1]*tz)*(1-tx)+(b[j]*(1-tz)+b[j+1]*tz)*tx
			local s = WastelandNoise.SampleColumn(wx, wz, seed, cCraters, cRoads, cPads, cBiomes,h)
			heights[idx] = s.height
			scorched[idx] = s.scorched
			roadMask[idx] = s.roadMask
			buriedRoadMask[idx] = s.buriedRoadMask
			dirtRoadMask[idx] = s.dirtRoadMask
			padMask[idx] = s.padMask
			tarMask[idx] = s.tarMask
			riverMask[idx] = s.riverMask
			saltMask[idx] = s.saltMask
			strataWarp[idx] = s.strataWarp
		end
	end

	return {
		cols = cols,
		heights = heights,
		scorched = scorched,
		roadMask = roadMask,
		buriedRoadMask = buriedRoadMask,
		dirtRoadMask = dirtRoadMask,
		padMask = padMask,
		tarMask = tarMask,
		riverMask = riverMask,
		saltMask = saltMask,
		strataWarp = strataWarp,
	}
end

-- Broken-up, laterally pinching pale caliche & Pennsylvanian limestone strata (zero uniform rings!)
function WastelandNoise.PickCliffStrataMaterial(
	wx: number,
	wy: number,
	wz: number,
	strataWarp: number,
	seed: number
): Enum.Material
	local beddingY = wy + strataWarp
	local bandPhase = (beddingY % 29) / 29
	-- High- & mid-frequency erosion lenses pinch out the pale limestone bands laterally
	local lensMask = math.noise(wx * 0.021 + seed, wy * 0.048, wz * 0.021 - seed)
	local screeBreak = math.noise(wx * 0.065 - seed, wy * 0.09, wz * 0.065 + seed)
	if bandPhase > 0.74 and bandPhase < 0.85 and lensMask > 0.04 and screeBreak > -0.22 then
		return Enum.Material.Limestone -- Discontinuous pale Palo Pinto caliche/limestone outcrop
	elseif bandPhase > 0.30 and bandPhase < 0.45 and lensMask < 0.16 then
		return Enum.Material.Slate -- Fractured Strawn grey-brown shale seam
	else
		return Enum.Material.Sandstone -- Iron-stained Brazos sandstone
	end
end

return WastelandNoise

