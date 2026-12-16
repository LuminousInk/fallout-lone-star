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
	faultBowl: boolean?,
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
	kind: "Divide"
		| "Arroyo"
		| "Trench"
		| "Trinity"
		| "Dune"
		| "Playa"
		| "Ravine"
		| "Cuesta"
		| "KarstSinkhole"
		| "TarBasin"
		| "Riverbed"
		| "SaltBasin"
		| "FloodplainTerrace",
	x: number,
	z: number,
	bx: number?,
	bz: number?,
	poolRadius: number?,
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

local function sampleBiomes(
	wx: number,
	wz: number,
	baseH: number,
	biomes: { BiomeZone }
): (number, number, number, number)
	local h = baseH
	local tarMask = 0
	local riverMask = 0
	local saltMask = 0
	local trench = 0
	local rise, aeolian, dry, wet, pan = 0, 0, 0, 0, 0
	for _, b in biomes do
		if
			b.bx
			and b.bz
			and (
				b.kind == "Divide"
				or b.kind == "Trench"
				or b.kind == "Arroyo"
				or b.kind == "Trinity"
				or b.kind == "Dune"
				or b.kind == "Playa"
			)
		then
			local dx, dz = b.bx - b.x, b.bz - b.z
			local x, z = wx - b.x, wz - b.z
			local t = math.clamp((x * dx + z * dz) / (dx * dx + dz * dz), 0, 1)
			local u, v = x - t * dx, z - t * dz
			local rad = b.radius
			if b.kind == "Trench" then
				trench = math.max(trench, b.depth * (1 - smoothstep(5, rad, math.sqrt(u * u + v * v))))
				continue
			end
			if u * u + v * v < (rad * 1.31) ^ 2 then
				local warp = math.noise(wx / 441, wz / 390, 53.16)
				local chip = math.noise(wx / 114 + warp * 0.6, wz / 121, 74.63)
				local r = math.sqrt(u * u + v * v) / rad
				local ragged = r + 0.38 * warp + 0.18 * chip
				local fade = 1 - smoothstep(0.92, 1.30, r)
				if b.kind == "Divide" then
					-- Folded crests give way to stepped caprock and gullies at the foot of the slope.
					local spur = math.abs(math.noise(wx / 174 + warp, wz / 186, 4.2))
					local pocket = math.abs(math.noise(wx / 69 + warp * 0.67, wz / 79 + chip * 0.24, 31.72))
					local crown = 1 - smoothstep(0.04, 1.04, ragged + spur * 0.29)
					local cut = (1 - smoothstep(0.02, 0.19, spur)) * 0.33 + (1 - smoothstep(0.01, 0.12, pocket)) * 0.13
					local shoulder = math.noise(wx / 797, wz / 644, 47.17)
					local rock = b.depth
						* crown
						* math.max(0.08, 0.87 + 0.46 * shoulder + warp * 0.46 + chip * 0.17 - cut)
					local step = rock % 19
					rise = math.max(rise, (rock + 0.59 * (19 * smoothstep(5, 15, step) - step)) * fade)
				elseif b.kind == "Dune" then
					local wind = (wx * 0.027 + wz * 0.043) + warp * 11 + chip * 1.65 + math.sin(wz * 0.009) * 2.7
					local pattern = (0.5 + 0.5 * math.sin(wind)) ^ 2
						* (0.58 + 0.42 * math.sin(wx * 0.008 + wz * 0.012 + warp * 3))
					aeolian = math.max(
						aeolian,
						b.depth * (0.21 + 0.74 * pattern + 0.13 * chip) * fade * (1 - smoothstep(0.28, 1, ragged))
					)
				elseif b.kind == "Playa" then
					pan = math.max(pan, fade * (1 - smoothstep(0.46, 1, ragged)))
				else
					local meander = math.noise(wx / 506, wz / 458, 91.73) * 0.46 + chip * 0.08
					local q = math.sqrt((u + rad * meander) ^ 2 + (v + rad * 0.19 * warp) ^ 2) / rad
					if b.kind == "Trinity" then
						wet = math.max(wet, (1 - smoothstep(0.12, 1.03, q)) * fade)
					else
						dry = math.max(dry, b.depth * fade * (1 - smoothstep(0.08, 0.9, q)))
					end
				end
			end
			continue
		end
		if b.kind == "Cuesta" and b.bx and b.bz then
			-- Short fault scarps. Runoff cuts channels down the face, exposing caprock.
			local dx, dz = b.bx - b.x, b.bz - b.z
			local x, z = wx - b.x, wz - b.z
			local len2 = dx * dx + dz * dz
			local t = math.clamp((x * dx + z * dz) / len2, 0, 1)
			local d2 = (x - dx * t) ^ 2 + (z - dz * t) ^ 2
			if d2 < b.radius * b.radius then
				local len = math.sqrt(len2)
				local along = (x * dx + z * dz) / len
				local across = (x * dz - z * dx) / len
				local r = math.sqrt(d2) / b.radius
				local fault = math.noise(wx / 113, wz / 109, 22.7)
				local gullies = math.abs(math.noise(along / 43 + fault, across / 134, 7.1))
				local channels = (1 - smoothstep(0, 0.21, gullies)) * 0.29
				local shoulder = 1 - smoothstep(0.17, 0.95, r + 0.22 * fault)
				local uplift = b.depth * shoulder * (0.91 + fault * 0.45 - channels)
				local layer = uplift % 15
				local terrace = smoothstep(4, 11, layer) * 15 - layer
				h += math.max(0, uplift + 0.65 * terrace) * (1 - smoothstep(0.78, 1, r))
			end
		elseif b.kind == "Riverbed" and b.bx and b.bz then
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
		elseif b.kind == "Ravine" and b.bx and wx > b.x and wx < b.bx then
			local along = wx - b.x
			local waist = math.min(along, b.bx - wx)
			local offset = 32 * math.sin(along / 141) + 19 * math.sin(along / 63)
			local cross = wz - b.z - offset
			local seam = math.noise(wx / 117, wz / 175, 73.85)
			local fissure = math.abs(math.noise(wx / 41 + seam, wz / 95, 5.1))
			local width = b.radius * (0.88 + seam * 0.21 - fissure * 0.15)
			local r = math.abs(cross) / width
			if r < 1.12 then
				local wall = 1 - smoothstep(0.35, 1.12, r)
				local gorge = wall * smoothstep(0, 158, waist)
				local bed = -b.depth + 4 * math.sin(along / 95) + seam * 5
				local drop = math.max(0, h - bed) * gorge
				local shelf = drop % 14
				h -= drop + 0.56 * (smoothstep(4, 10, shelf) * 14 - shelf)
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
				local saltPan = 1 - smoothstep(b.radius * 0.55, b.radius, dist)
				h += (-10 - h) * saltPan * 0.85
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
	if rise > 0 then
		h += rise * math.min(1, math.max(0, 206 - h) / 175)
	end
	h += aeolian
	if pan > 0 then
		h += (-11 + 2 * math.noise(wx / 153, wz / 153, 41.41) - h) * pan
		if pan > 0.64 then
			saltMask = 1
		end
	end
	if dry > 0 then
		h -= dry
		if dry > 11 then
			riverMask = 1
		end
	end
	if wet > 0 then
		local bed = -33 + 3 * math.noise(wx / 133, wz / 148, 93.33)
		h += (bed - h) * wet
		if wet > 0.24 then
			riverMask = 1
		end
		if wet > 0.52 and h < -19 then
			riverMask = 2
		end
	end
	return math.clamp(h - trench, -60, 220), tarMask, riverMask, saltMask
end

-- A road changes the top material only. Landforms never depend on road or building masks.
local function roadPaint(x: number, z: number, roads: { RoadSegment }): (number, number, number)
	for _, r in roads do
		local dx, dz = r.bx - r.ax, r.bz - r.az
		local t = math.clamp(((x - r.ax) * dx + (z - r.az) * dz) / math.max(1, dx * dx + dz * dz), 0, 1)
		local d2 = (x - r.ax - t * dx) ^ 2 + (z - r.az - t * dz) ^ 2
		if d2 < r.halfWidth ^ 2 then
			if r.isDirt then
				return 0, 0, 1
			end
			return 1, 0, 0
		end
		if d2 < (r.halfWidth + 3 + math.noise(x / 22, z / 23, 2) * 2) ^ 2 then
			return 0, 0, 1
		end
	end
	return 0, 0, 0
end
local function applyCraters(wx: number, wz: number, baseH: number, craters: { Crater }): (number, number)
	local h = baseH
	local scorched = 0
	for _, c in craters do
		local dx, dz = wx - c.x, wz - c.z
		if math.abs(dx) > c.radius * 1.54 or math.abs(dz) > c.radius * 1.54 then
			continue
		end
		local angle = math.atan2(dz, dx)
		-- Radial rim warp breaks circular artificial geometry
		local rimJitter = 1
			+ math.noise(math.cos(angle) * 2.4 + c.x * 0.01, math.sin(angle) * 2.4 + c.z * 0.01, 88.2) * 0.09
		local dist = math.sqrt(dx * dx + dz * dz)
		local rNorm = dist / (c.radius * rimJitter)
		if rNorm < 1.38 then
			local a1 = c.escapeAngle1 or 0.48
			local a2 = c.escapeAngle2 or -2.32
			local diff1 = math.abs(math.atan2(math.sin(angle - a1), math.cos(angle - a1)))
			local diff2 = math.abs(math.atan2(math.sin(angle - a2), math.cos(angle - a2)))
			local breach = math.noise(wx / 111, wz / 94, 35.8) * 0.23
			local rampMask = (1 - smoothstep(0.04, 0.48, math.min(diff1, diff2) + breach))
				* smoothstep(0.24, 0.89, rNorm)

			if c.faultBowl then
				-- Break the north and south scarps into a flooded bowl. The original
				-- fault runs straight through it. Preserve its deeper channels
				-- instead of subtracting twice and cutting through the voxel floor.
				local shear = math.noise(wx / 53, wz / 70, 4.35)
				local bowlBed = -c.depth + 48 * rNorm ^ 2 + 6 * shear
				local wall = smoothstep(0.70, 1.08, rNorm + 0.063 * shear)
				h -= math.max(0, h - bowlBed) * (1 - wall)
				local crown = smoothstep(0.87, 1.09, rNorm) * (1 - smoothstep(1.09, 1.38, rNorm))
				local gap = smoothstep(0.10, 0.79, math.min(diff1, diff2) + breach)
				h += crown * gap * (19 + shear * 12)
				if rNorm < 1.03 + shear * 0.09 then
					scorched = 1
				end
			elseif rNorm < 1.0 then
				local bowl = (rNorm * rNorm - 1) * c.depth
				local rampGrade = (rNorm - 1) * (c.depth * 0.56)
				h += bowl + (rampGrade - bowl) * rampMask
				if rNorm < 0.69 + breach and rampMask < 0.65 then
					scorched = 1
				end
			else
				local rimT = math.sin((1.38 - rNorm) * math.pi / 0.38)
				local ejecta = rimT * rimT * (c.depth * 0.22) * (1 - rampMask * 0.85)
				h += ejecta
			end
		end
	end
	return h, scorched
end

-- Irregular ecological boundaries are independent of the road and settlement survey.
function WastelandNoise.Zone(x: number, z: number): string
	local dx = x + math.noise(x / 820, z / 990, 33.8) * 650 + math.noise(x / 151, z / 197, 4.3) * 165
	local dz = z + math.noise(x / 1060, z / 930, 12.1) * 720 + math.noise(x / 217, z / 169, 5.4) * 168
	if dx > 5650 - math.max(dz, 0) * 0.24 then
		return "trinity"
	end
	if dx < -3300 and dz < -3100 then
		return "iron"
	end
	if dz < -4250 and dx < 1320 then
		return "divide"
	end
	if dz > 3950 and dx > -2850 then
		return "karst"
	end
	if dx < -2850 and dz > 670 then
		return "webb"
	end
	if dx < -2040 then
		return "mission"
	end
	if dx > 3020 and dz > -920 then
		return "oil"
	end
	if dx > 1250 and dz < -510 then
		return "dunes"
	end
	return "basin"
end

local function relief(worldX: number, worldZ: number, seed: number): number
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
	-- Strawn backs onto a single wind-cut cuesta. Its toe stays north of the rail fan.
	if worldZ < -264 and worldZ > -980 and math.abs(worldX) < 640 then
		local cross = math.abs(worldX + 32 * math.sin(worldZ / 75))
		local fold = math.noise(worldX / 95, worldZ / 135, 32.17)
		local run = -worldZ - 275 - 35 * math.sin(worldX / 104) - 42 * fold
		local face = smoothstep(0, 185, run)
		local back = 1 - smoothstep(490, 910, -worldZ)
		local neck = 1 - smoothstep(295, 590, cross)
		local gullies = math.abs(math.noise(worldX / 72 + fold * 0.75, worldZ / 188, 12.73))
		local crest = 115 + fold * 54 + 28 * math.cos(worldX / 62) + math.min(1, gullies * 4) * 29
		local shoulder = face * crest
		local step = shoulder % 21
		h += math.max(0, shoulder + (smoothstep(5, 14, step) * 21 - step) * 0.53) * neck * back * smoothstep(
			264,
			300,
			-worldZ
		)
	end

	-- Broad swells break up the prairie. Fine ripples survive the 16-stud sampling lattice.
	local b = smoothstep(650, 1850, math.sqrt(worldX * worldX + worldZ * worldZ))
	h += b * (math.noise(wx / 426, wz / 361, 22.47) * 15 + math.noise(wx / 132, wz / 118, 7.32) * 3.8)
	-- Windrows of exposed caliche break up the low prairie. Broad folds
	-- carry narrower shoulders, with gaps where the cap has eroded.
	-- World coordinates only, independent of roads and building positions.
	local fold = math.noise(wx / 203, wz / 166, 46.27)
	local seam = math.noise((wx + wz * 0.35) / 101, (wz - wx * 0.35) / 154, 31.42)
	local cap = smoothstep(0.04, 0.61, seam) * smoothstep(-0.39, 0.27, fold)
	local roll = math.noise(wx / 360, wz / 287, 17.29)
	h += b ^ 4 * (1 - smoothstep(0.01, 0.14, mesaMask)) * (math.max(-1.5, roll * 14 + fold * 6) + cap * 4)
	-- Folded red beds run southeast into the oil basin. Discontinuous
	-- shoulders and smaller alluvial fans close to the observer give scale
	-- to the high ridges. Neither signal depends on roads or lot boundaries.
	local southeast = smoothstep(1920, 2710, worldX) * smoothstep(952, 1710, worldZ)
	local upland = smoothstep(5800, 7080, math.abs(worldZ))
	local strength = math.max(southeast, upland)
	if strength > 0 then
		local fold = math.noise((wx + 0.43 * wz) / 330, (wz - 0.43 * wx) / 176, 53.81)
		local ripple = math.noise(wx / 93, wz / 78, 12.63)
		h += strength * (32 * fold + 5.2 * ripple + 16 * smoothstep(0.19, 0.65, fold))
	end
	return h
end
-- Twin caprock shelves split by a meandering arroyo. Independent of road paint,
-- settlement footprints and tile boundaries. The open eastern dip is walkable.
local function copperBreaks(x: number, z: number, h: number): number
	if math.abs(x) > 540 or math.abs(z) > 400 then
		return h
	end
	local fracture = math.noise(x / 37, z / 53, 9.28) * 9 + math.noise(x / 13, z / 10, 2.61) * 3
	local u = x + fracture + math.sin(z / 57) * 14 + math.sin(z / 22) * 5
	local v = z + fracture * 0.55
	local edge = math.sqrt(((u + 10) / (if u > 0 then 476 else 348)) ^ 2 + (v / 323) ^ 2)
	local shoulder = 1 - smoothstep(if u > 0 then 0.23 else 0.65, 1, edge)
	local bed = 78 + math.noise(x / 132, z / 118, 3.7) * 8 + math.noise(x / 42, z / 38, 1.31) * 2.8 + z * 0.012
	local rise = math.max(0, bed - h)
	local height = h + rise * shoulder
	local bank = math.abs(u) + 7 * math.sin(z / 33)
	local cut = 1
		- (0.27 * smoothstep(11, 38, bank) + 0.45 * smoothstep(34, 42, bank) + 0.28 * smoothstep(42, 57, bank))
	height -= cut * shoulder * math.max(0, bed - 4 - 2.7 * math.noise(x / 19, z / 32, 1.12) - z * 0.009)
	local function stack(dx: number, dz: number, rx: number, rz: number, peak: number)
		local r = math.sqrt(((x - dx + fracture) / rx) ^ 2 + ((v - dz) / rz) ^ 2)
		return peak
			* (1 - 0.35 * smoothstep(0.13, 0.85, r) - 0.43 * smoothstep(0.41, 0.53, r) - 0.22 * smoothstep(0.58, 1, r))
	end
	return height
		+ math.max(
			0,
			stack(-244, 18, 64, 152, 91),
			stack(-189, 138, 91, 51, 63),
			stack(-90, 172, 35, 60, 103),
			stack(67, 172, 38, 49, 80),
			stack(137, 143, 68, 65, 56),
			stack(211, -119, 42, 76, 84),
			stack(-134, -163, 65, 63, 57),
			stack(-59, -120, 36, 50, 69)
		)
end

-- Rust-Maw lies northwest of the legacy highway junction. One continuous
-- shale bench winds through four revolutions. The two ragged cuts above it
-- stop short of the southeast rim. Never read a road, lot or building here.
local mouth = math.atan2(460 / 0.91, 610)
local function bench(x: number, z: number): (number, number, number, number)
	local dx, dz = x + 5650, (z + 5140) / 0.91
	local radius = math.sqrt(dx * dx + dz * dz)
	local angle = math.atan2(dz, dx) - mouth
	local turn = (radius - 114) / 94
	local phase = (turn - angle / (2 * math.pi)) % 1
	return radius, angle, turn, phase
end

local function haulWay(radius: number, angle: number, phase: number, margin: number): boolean
	local width = 14 + margin
	if
		radius >= 470 - margin
		and radius <= 796 + margin
		and math.cos(angle) > 0
		and math.abs(math.sin(angle) * radius) < width
	then
		return true
	end
	-- End the painted outer turn at the weigh-station approach. Without
	-- this cutoff the last stripe curls past the fork beneath the footpath.
	if angle > 0 and angle * radius > width and (radius - 114) / 94 - angle / (2 * math.pi) > 3.5 then
		return false
	end
	return radius >= 105 - margin and radius <= 497 + margin and math.min(phase, 1 - phase) * 94 < width
end

-- Share the exact turn spacing with vehicle and debris placement.
function WastelandNoise.HaulClearance(x: number, z: number, margin: number): boolean
	local radius, angle, _, phase = bench(x, z)
	return haulWay(radius, angle, phase, margin + 5)
end

local function mine(x: number, z: number, original: number): (number, number)
	local radius, angle, turn, phase = bench(x, z)
	local track = if haulWay(radius, angle, phase, 0) then 1 else 0
	if radius >= 705 then
		return original, track
	end
	local flake = math.noise(x / 58, z / 55, 4.25)
	local fault = math.noise(x / 182, z / 157, 7.97)
	local bite = math.clamp(flake * 0.12 + fault * 0.11, -0.135, 0.135)
	local ledge = turn + 0.96 * (smoothstep(0.36, 0.64, phase + bite) - phase)
	local floor = -46 + 1.7 * flake + 2.5 * fault
	local h = floor + 23 * math.clamp(ledge, 0, 4) * smoothstep(88, 125, radius)
	local crown = smoothstep(0.15, 1.18, 1 - math.cos(angle)) * smoothstep(490, 542, radius)
	local lip = radius + fault * 52 + flake * 24
	h += crown * (53 * smoothstep(506, 543, lip) + 42 * smoothstep(566, 596, lip) + 15 * fault)
	local blend = smoothstep(492, 705, radius)
	-- Jointed sandstone fins on the high, exposed west and north ridges.
	-- The southeast saddle and the four working benches stay passable.
	local flank = smoothstep(0.08, 0.55, -(x + 5650) / 660 - (z + 5140) / 860)
	local ridge = flank * smoothstep(502, 555, radius) * (1 - smoothstep(634, 702, radius))
	if ridge > 0 then
		local joint = math.noise(x / 92, z / 69, 5.29) + 0.55 * fault
		local splinter = math.noise(x / 26, z / 28, 10.7)
		local seam = joint + 0.24 * splinter
		local fins = 32 * smoothstep(-0.31, -0.16, seam)
			+ 49 * smoothstep(0.01, 0.14, seam)
			+ 40 * smoothstep(0.29, 0.43, seam)
		h += ridge * (fins + 7 * splinter)
	end
	-- Broken ledge lips interrupt the concentric cut on the steep faces.
	local face = smoothstep(0.29, 0.43, math.min(phase, 1 - phase))
	if face > 0 and radius > 131 and radius < 489 then
		local bed = math.noise(x / 19, z / 23, 6.2)
		h += face * smoothstep(131, 163, radius) * (1 - smoothstep(455, 489, radius)) * (8 * bed + 19 * flake + 10 * fault)
	end
	return h + (original - h) * blend, track
end

function WastelandNoise.SampleColumn(
	worldX: number,
	worldZ: number,
	seed: number,
	craters: { Crater },
	roads: { RoadSegment },
	_pads: { FoundationPad },
	biomes: { BiomeZone },
	base: number?
): ColumnSample
	local h = base or relief(worldX, worldZ, seed)
	-- 4. 3D Pennsylvanian Bedding Plane Warp (breaks uniform pale horizontal bands in craters & canyons!)
	local cuestaDip = (worldX * 0.026 - worldZ * 0.018) -- Regional NW dip across Palo Pinto -> Tarrant County
	local foldWarp = fbm(worldX * 0.0042, worldZ * 0.0042, seed + 777, 3, 2.15, 0.52) * 16.5
	local faultOffset = math.floor(math.noise(worldX * 0.011, worldZ * 0.011, seed + 333) * 3.8) * 2.8
	local strataWarp = cuestaDip + foldWarp + faultOffset

	-- 5. Regional Biomes, 17 Highways, 113 Roadside/District Pads, & Impact Craters
	local tarMask, riverMask, saltMask = 0, 0, 0
	h, tarMask, riverMask, saltMask = sampleBiomes(worldX, worldZ, h, biomes)

	h += 0.45 * math.noise(worldX / 35, worldZ / 46, 35.48)
	local roadMask, buriedRoadMask, dirtRoadMask = roadPaint(worldX, worldZ, roads)
	local padMask = 0
	local scorched = 0
	h, scorched = applyCraters(worldX, worldZ, h, craters)
	h = copperBreaks(worldX + 1430, worldZ - 760, h)
	if math.abs(worldX + 5650) < 770 and math.abs(worldZ + 5140) < 701 then
		local track
		h, track = mine(worldX, worldZ, h)
		dirtRoadMask = math.max(dirtRoadMask, track)
	end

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
	local step = voxelSize * 4
	local x0, z0 = math.floor((startX - voxelSize) / step), math.floor((startZ - voxelSize) / step)
	local nodes = {}
	for i = x0, math.ceil((startX + span) / step) do
		local row = {}
		nodes[i] = row
		for j = z0, math.ceil((startZ + span) / step) do
			row[j] = relief(i * step, j * step, seed)
		end
	end
	for gx = 0, cols - 1 do
		local wx = startX + (gx - 0.5) * voxelSize
		local rowOffset = gx * cols
		for gz = 0, cols - 1 do
			local wz = startZ + (gz - 0.5) * voxelSize
			local idx = rowOffset + gz + 1
			local i, j = math.floor(wx / step), math.floor(wz / step)
			local tx, tz = wx / step - i, wz / step - j
			local a, b = nodes[i], nodes[i + 1]
			local h = (a[j] * (1 - tz) + a[j + 1] * tz) * (1 - tx) + (b[j] * (1 - tz) + b[j + 1] * tz) * tx
			local s = WastelandNoise.SampleColumn(wx, wz, seed, cCraters, cRoads, cPads, cBiomes, h)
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
