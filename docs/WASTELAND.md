# Agent Skill Handoff: AAA Realistic Roblox Wasteland Terrain, 3D Assets & Ruin Generation

**Target Agent:** Astra 6.3
**Domain:** Procedural Smooth Voxel Terrain (`WriteVoxels`), PBR `MaterialVariants`, `ShiroKSH/skills` `SceneSpec` Layout Validation, AI 3D Mesh Integration (`Tripo-Studio-MCP` / `TRELLIS.2`), & Modular Ruined Architecture
**Aesthetic Goal:** AAA Post-Apocalyptic Wasteland (Fallout / Mad Max / Metro: cracked alkali flats, wind-eroded sedimentary mesas, scorched blast craters, sunken asphalt highways, rusted rebar, and collapsed concrete shells).

---

## 1. Context Hygiene & Critical Anti-Patterns (READ FIRST)

Ignore generic web-dev vibe-coding blogs, consumer mobile Roblox "Build" news, or human mouse-brush Studio GUI tutorials. As an autonomous coding agent operating via MCP and filesystem sync, strictly obey these rules:

1. **NEVER use `ShiroKSH`'s `terrain_generate` wrapper for hero wasteland terrain.** Its parameter schema lacks full biome erosion control and falls back to stock Studio presets. Use **`ShiroKSH/skills` strictly for `SceneSpec` architectural grayboxing, `map_validate`, and `map_readiness_check`**, while executing **Section 4 & 6 (`--!native` `WriteVoxels` Luau)** via MCP for actual terrain!
2. **NEVER sculpt terrain out of `Terrain:FillBlock()`, `FillBall()`, or stacked `Part` steps.** This creates melted play-dough hills or blocky Minecraft stairs. Always compute **sub-voxel fractional occupancy** ($0.0\text{--}1.0$) inside `workspace.Terrain:WriteVoxels()`.
3. **NEVER use single-octave `math.noise(x, z)`.** Real wasteland geology requires **Domain-Warped Fractional Brownian Motion (fBM)** for alkali dunes, **Ridged Multifractal Noise** for sharp canyon spines, **Terracing** for sedimentary mesa ledges, and **Analytical Crater Stampers**.
4. **NEVER ask an LLM to hand-code complex 3D props (cars, skulls, rubble piles, twisted rebar) out of raw `Parts` or raw Blender vertices.** Route all bespoke 3D props and modular wall meshes through **`Tripo-Studio-MCP`** (free monthly OAuth credits) or **`microsoft/TRELLIS.2` / `Hunyuan3D-2.1`** via Python `gradio_client` -> decimate under $15,000$ triangles via **`instant-meshes` CLI** -> hot-reload via **`freeway-rbx/freeway`**.
5. **NEVER freeze Studio by writing the whole map on one frame.** Chunk `WriteVoxels` into $32 \times 32$ voxel ($128 \times 128$ stud) columns, compile math modules with `--!native` and `--!optimize 2`, and yield (`task.wait()`) every 2–4 chunks.

---

## 2. The Unified MCP & Open-Source Tooling Matrix

Wire these exact tools together so each layer of environment creation uses a deterministic engine rather than LLM spatial guesswork:

| Pipeline Stage | Exact Repo / Tool (`owner/repo`) | Exact Role Assigned to Astra 6.3 |
| :--- | :--- | :--- |
| **1. Live Studio Execution** | **Built-in Roblox `StudioMCP`** or **`Roblox/studio-rust-mcp-server`** | Execute `--!native` Luau terrain/scatter scripts in Studio Edit Mode, query Output logs, and capture viewport screenshots for visual self-review. |
| **2. Compound Layout & Validation** | **`ShiroKSH/skills`** (`port 3765` MCP + `docs/scene-spec.schema.json`) | Use `map_apply_scene_spec` (`dryRun=true` first!), `map_validate`, and `map_readiness_check` to lay out playable compound footprints, room sightlines, doors, spawn points, and raycast clearance probes inside `Workspace/MapDrafts`. |
| **3. Luau Anti-Hallucination** | **`TabooHarmony/roblox-brain`** | Reference skill pack keeping Luau APIs modern (`task.*`, `RaycastParams`, `MaterialVariant`, Parallel Luau `Actor` rules). |
| **4. 3D Hero Props & Ruin Kits** | **`Tripo-Developer/Tripo-Studio-MCP`** + **`microsoft/TRELLIS.2`** + **`wjakob/instant-meshes`** | Generate game-ready PBR `.glb` wasteland props & modular broken concrete walls; auto-retopologize to $1,500\text{--}12,000$ tris (strictly below Roblox's $20,000$-tri `MeshPart` cap). |
| **5. Live Asset & PBR Sync** | **`freeway-rbx/freeway`** + CC0 PBR maps (AmbientCG / PolyHaven) | Live-link local `.glb` meshes and 2K PBR texture maps (`Color`, `NormalGL`, `Roughness`, `Metalness`) directly into Studio `MaterialService` without manual clicks. |
| **6. Environmental Wind Life** | **`boatbomber/WindShake`** or **`JakeyWasTaken/SmartBone-2`** | Tag dead scrub, tattered outpost tarps, hanging power cables, and rusted highway signs with `"WindShake"` so dust storms feel physically alive at near-zero CPU cost. |

---

## 3. Level Design & Sightline Grammar (Wasteland Composition Rules)

Before generating a single voxel, generate a **2D Layout Manifest (`MapLayout.luau`)** following proven AAA wasteland level-design principles:

1. **Frame Landmarks with Ridges:** Place high terraced mesas (`height = 110..175` studs) along map borders and sector dividers to block empty horizon lines and funnel player sightlines toward a central hero landmark (e.g., collapsed highway overpass, leaning cooling tower, or cratered bunker).
2. **Readable Traversal Slopes:**
   * **Playable Combat Flats & Roads:** Slope $\le 0.35$ ($\le 19^\circ$) — effortless sprint, vehicle driving, and clean building foundations.
   * **Scree / Flanking Ramps:** Slope $0.35\text{--}0.75$ ($19^\circ\text{--}37^\circ$) — walkable talus slopes connecting basin floors to mesa tops.
   * **Impassable Cliff Walls:** Slope $> 1.15$ ($> 49^\circ$) — natural hard cover and vertical arena boundaries painted with stratified `Sandstone`.
3. **Pre-Register Foundation Pads & Road Splines First:** Every `SceneSpec` compound from `ShiroKSH/skills` exports a bounding footprint `(centerX, centerZ, width, depth, targetElevation)`. Feed these pads and Catmull-Rom road splines *into* the heightfield sampler so terrain automatically flattens under buildings and banks smoothly into highway shoulders!

---

## 4. Realistic Wasteland Voxel Math (`--!native` Luau Reference)

Roblox Smooth Terrain operates on a $4$-stud grid (`VOXEL_SIZE = 4`) via `Terrain:WriteVoxels(region, 4, materials, occupancies)`.
**The Golden Smoothness Formula:** Never output binary `0` or `1` occupancies. Always compute continuous fractional occupancy across the surface boundary:

$$\text{occupancy} = \text{math.clamp}\left(\frac{H(x, z) - Y_{\text{voxel}}}{4} + 0.5, 0, 1\right)$$

### Complete Heightfield, Crater, Road Spline & Pad Solver (`WastelandNoise.luau`)

```luau
--!strict
--!native
--!optimize 2

local WastelandNoise = {}

export type Crater = { x: number, z: number, radius: number, depth: number }
export type FoundationPad = { x: number, z: number, halfW: number, halfD: number, blendSkirt: number, elevation: number }
export type RoadSegment = { ax: number, az: number, bx: number, bz: number, halfWidth: number, shoulder: number, elevationA: number, elevationB: number }

local function smoothstep(edge0: number, edge1: number, x: number): number
	local t = math.clamp((x - edge0) / (edge1 - edge0), 0, 1)
	return t * t * (3 - 2 * t)
end

-- Fractional Brownian Motion (fBM) for natural base dunes & alkali flats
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

-- Ridged Multifractal Noise for sharp wind-eroded desert ridges, canyons & mesas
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
		frequency *= 2.1
		amplitude *= 0.5
	end
	return total
end

-- Sedimentary Rock Ledge Terracing
local function terrace(height: number, stepSize: number, sharpness: number): number
	local step = math.floor(height / stepSize)
	local remainder = (height - step * stepSize) / stepSize
	local smoothRem = math.clamp((remainder - 0.5) * sharpness + 0.5, 0, 1)
	return (step + smoothRem) * stepSize
end

-- Point-to-Segment Distance & Projection for Cracked Wasteland Highways
local function sampleRoads(wx: number, wz: number, baseH: number, roads: { RoadSegment }): (number, number)
	local h = baseH
	local roadMask = 0
	for _, seg in roads do
		local abx, abz = seg.bx - seg.ax, seg.bz - seg.az
		local lenSq = abx * abx + abz * abz
		local t = if lenSq > 0 then math.clamp(((wx - seg.ax) * abx + (wz - seg.az) * abz) / lenSq, 0, 1) else 0
		local px, pz = seg.ax + abx * t, seg.az + abz * t
		local dist = math.sqrt((wx - px) ^ 2 + (wz - pz) ^ 2)

		if dist < (seg.halfWidth + seg.shoulder) then
			local targetY = seg.elevationA + (seg.elevationB - seg.elevationA) * t
			local blend = 1 - smoothstep(seg.halfWidth, seg.halfWidth + seg.shoulder, dist)
			h = h + (targetY - h) * blend
			if dist <= seg.halfWidth then
				roadMask = 1
			end
		end
	end
	return h, roadMask
end

-- Foundation Flattening for ShiroKSH SceneSpec Ruin Compounds
local function samplePads(wx: number, wz: number, baseH: number, pads: { FoundationPad }): (number, number)
	local h = baseH
	local padMask = 0
	for _, pad in pads do
		local dx = math.max(math.abs(wx - pad.x) - pad.halfW, 0)
		local dz = math.max(math.abs(wz - pad.z) - pad.halfD, 0)
		local outsideDist = math.sqrt(dx * dx + dz * dz)

		if outsideDist < pad.blendSkirt then
			local blend = 1 - smoothstep(0, pad.blendSkirt, outsideDist)
			h = h + (pad.elevation - h) * blend
			if outsideDist <= 2 then
				padMask = 1
			end
		end
	end
	return h, padMask
end

-- Analytical Blast Crater Stamper (parabolic scorched bowl + raised ejecta rim)
local function applyCraters(wx: number, wz: number, baseH: number, craters: { Crater }): (number, number)
	local h = baseH
	local scorched = 0
	for _, c in craters do
		local dist = math.sqrt((wx - c.x) ^ 2 + (wz - c.z) ^ 2)
		local rNorm = dist / c.radius
		if rNorm < 1.35 then
			if rNorm < 1.0 then
				h += (rNorm * rNorm - 1) * c.depth
				if rNorm < 0.78 then
					scorched = 1
				end
			else
				local rimT = (1.35 - rNorm) / 0.35
				h += rimT * rimT * (c.depth * 0.22)
			end
		end
	end
	return h, scorched
end

export type ColumnSample = {
	height: number,
	scorched: number,
	roadMask: number,
	padMask: number,
}

function WastelandNoise.SampleColumn(
	worldX: number,
	worldZ: number,
	seed: number,
	craters: { Crater },
	roads: { RoadSegment },
	pads: { FoundationPad }
): ColumnSample
	-- 1. Domain Warping (wind/flash-flood erosion lines)
	local warpX = fbm(worldX * 0.0012, worldZ * 0.0012, seed + 101, 3, 2.0, 0.5) * 85
	local warpZ = fbm(worldX * 0.0012, worldZ * 0.0012, seed + 202, 3, 2.0, 0.5) * 85
	local wx, wz = worldX + warpX, worldZ + warpZ

	-- 2. Rolling Alkali Flats & Dunes
	local flats = fbm(wx * 0.0008, wz * 0.0008, seed, 4, 2.0, 0.45) * 26

	-- 3. Terraced Sedimentary Mesas & Canyons
	local mesaMask = math.clamp(fbm(wx * 0.0004, wz * 0.0004, seed + 500, 2, 2.0, 0.5) + 0.32, 0, 1)
	mesaMask *= mesaMask
	local rawMesa = ridgedNoise(wx * 0.0015, wz * 0.0015, seed + 999, 5) * 165
	local h = flats + terrace(rawMesa, 18, 3.2) * mesaMask

	-- 4. Carve Highways, Flatten Ruin Pads, Stamp Blast Craters
	local roadMask, padMask, scorched = 0, 0, 0
	h, roadMask = sampleRoads(worldX, worldZ, h, roads)
	h, padMask = samplePads(worldX, worldZ, h, pads)
	h, scorched = applyCraters(worldX, worldZ, h, craters)

	return {
		height = h,
		scorched = scorched,
		roadMask = roadMask,
		padMask = padMask,
	}
end

return WastelandNoise
```

---

## 5. PBR `MaterialVariant` & Slope-Splatting Rules

Compute the central-difference surface gradient (`slope`) for every column:

$$\text{slope} = \sqrt{\left(\frac{H(x+4, z) - H(x-4, z)}{8}\right)^2 + \left(\frac{H(x, z+4) - H(x, z-4)}{8}\right)^2}$$

### Material Priority Matrix
1. **`scorched == 1`** (Blast Crater Bowl): `Enum.Material.Basalt` (vitrified black slag & ash).
2. **`roadMask == 1`** (Ruined Highway): `Enum.Material.Asphalt`, broken back to `Enum.Material.Ground` wherever high-frequency pothole noise `math.noise(x * 0.11, z * 0.11) > 0.34`.
3. **`padMask == 1`** (Ruin Foundation Perimeter): `Enum.Material.Cobblestone` / `Concrete` rubble apron.
4. **`slope > 1.15`** (Sheer Mesa Cliffs): `Enum.Material.Sandstone` (`StudsPerTile = 24` PBR stratified cliff rock).
5. **`0.55 < slope <= 1.15`** (Talus & Scree Aprons): `Enum.Material.Slate` (fractured shale scree).
6. **`height < -6` and `slope <= 0.25`** (Dry Salt Pans / Playas): `Enum.Material.Salt` or `Mud` (polygonal sun-baked cracked clay, `StudsPerTile = 14`).
7. **Default Wasteland Basin**: Blend `Enum.Material.Ground` and `Enum.Material.Sand` via drift noise (`math.noise(x * 0.015, z * 0.015) > 0.15`).

### Mandatory Terrain Color Desaturation Snippet
Default Roblox terrain colors are overly bright. Run this immediately in Studio:

```luau
local t = workspace.Terrain
t:SetMaterialColor(Enum.Material.Sand, Color3.fromRGB(168, 146, 118))
t:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(122, 108, 92))
t:SetMaterialColor(Enum.Material.Sandstone, Color3.fromRGB(138, 104, 82))
t:SetMaterialColor(Enum.Material.Slate, Color3.fromRGB(104, 96, 88))
t:SetMaterialColor(Enum.Material.Salt, Color3.fromRGB(185, 178, 165))
t:SetMaterialColor(Enum.Material.Basalt, Color3.fromRGB(52, 50, 48))
t:SetMaterialColor(Enum.Material.Asphalt, Color3.fromRGB(68, 67, 65))
t:SetMaterialColor(Enum.Material.Cobblestone, Color3.fromRGB(112, 105, 98))
t:SetMaterialColor(Enum.Material.LeafyGrass, Color3.fromRGB(142, 124, 78)) -- Dry dead wasteland weeds
```

---

## 6. Chunked `WriteVoxels` Executor (MCP Edit-Mode Ready)

Run this chunked builder via Studio MCP so large maps ($2,048 \times 2,048$+ studs) materialize smoothly with zero Studio lockups:

```luau
--!strict
local WastelandNoise = require(path.to.WastelandNoise)

local VOXEL_SIZE = 4
local CHUNK_VOXELS = 32 -- 128x128 studs per chunk
local MIN_Y_STUDS = -64
local MAX_Y_STUDS = 224

local function pickMaterial(
	x: number,
	z: number,
	col: WastelandNoise.ColumnSample,
	slope: number,
	seed: number
): Enum.Material
	if col.scorched == 1 then
		return Enum.Material.Basalt
	elseif col.roadMask == 1 then
		local pothole = math.noise(x * 0.11 + seed, z * 0.11 - seed)
		return if pothole > 0.34 then Enum.Material.Ground else Enum.Material.Asphalt
	elseif col.padMask == 1 then
		return Enum.Material.Cobblestone
	elseif slope > 1.15 then
		return Enum.Material.Sandstone
	elseif slope > 0.55 then
		return Enum.Material.Slate
	elseif col.height < -6 and slope <= 0.25 then
		return Enum.Material.Salt
	else
		local drift = math.noise(x * 0.015 + seed, z * 0.015 - seed)
		return if drift > 0.15 then Enum.Material.Sand else Enum.Material.Ground
	end
end

local function buildWastelandRegion(
	minChunkX: number,
	maxChunkX: number,
	minChunkZ: number,
	maxChunkZ: number,
	seed: number,
	craters: { WastelandNoise.Crater },
	roads: { WastelandNoise.RoadSegment },
	pads: { WastelandNoise.FoundationPad }
)
	local sizeY = math.floor((MAX_Y_STUDS - MIN_Y_STUDS) / VOXEL_SIZE)
	local chunkCounter = 0

	for cx = minChunkX, maxChunkX do
		for cz = minChunkZ, maxChunkZ do
			local startX = cx * CHUNK_VOXELS * VOXEL_SIZE
			local startZ = cz * CHUNK_VOXELS * VOXEL_SIZE

			local materials = table.create(CHUNK_VOXELS)
			local occupancies = table.create(CHUNK_VOXELS)
			for vx = 1, CHUNK_VOXELS do
				materials[vx] = table.create(sizeY)
				occupancies[vx] = table.create(sizeY)
				for vy = 1, sizeY do
					materials[vx][vy] = table.create(CHUNK_VOXELS, Enum.Material.Air)
					occupancies[vx][vy] = table.create(CHUNK_VOXELS, 0)
				end
			end

			for vx = 1, CHUNK_VOXELS do
				local wx = startX + (vx - 0.5) * VOXEL_SIZE
				for vz = 1, CHUNK_VOXELS do
					local wz = startZ + (vz - 0.5) * VOXEL_SIZE

					local col = WastelandNoise.SampleColumn(wx, wz, seed, craters, roads, pads)
					local hx1 = WastelandNoise.SampleColumn(wx + VOXEL_SIZE, wz, seed, craters, roads, pads).height
					local hx0 = WastelandNoise.SampleColumn(wx - VOXEL_SIZE, wz, seed, craters, roads, pads).height
					local hz1 = WastelandNoise.SampleColumn(wx, wz + VOXEL_SIZE, seed, craters, roads, pads).height
					local hz0 = WastelandNoise.SampleColumn(wx, wz - VOXEL_SIZE, seed, craters, roads, pads).height

					local dx = (hx1 - hx0) / (VOXEL_SIZE * 2)
					local dz = (hz1 - hz0) / (VOXEL_SIZE * 2)
					local slope = math.sqrt(dx * dx + dz * dz)

					local mat = pickMaterial(wx, wz, col, slope, seed)

					for vy = 1, sizeY do
						local wy = MIN_Y_STUDS + (vy - 0.5) * VOXEL_SIZE
						local occ = math.clamp((col.height - wy) / VOXEL_SIZE + 0.5, 0, 1)
						if occ > 0 then
							occupancies[vx][vy][vz] = occ
							materials[vx][vy][vz] = if (col.height - wy) > 12 then Enum.Material.Rock else mat
						end
					end
				end
			end

			local region = Region3.new(
				Vector3.new(startX, MIN_Y_STUDS, startZ),
				Vector3.new(startX + CHUNK_VOXELS * VOXEL_SIZE, MAX_Y_STUDS, startZ + CHUNK_VOXELS * VOXEL_SIZE)
			):ExpandToGrid(VOXEL_SIZE)

			workspace.Terrain:WriteVoxels(region, VOXEL_SIZE, materials, occupancies)

			chunkCounter += 1
			if chunkCounter % 3 == 0 then
				task.wait()
			end
		end
	end
end
```

---

## 7. Hybrid Ruined Buildings Pipeline (`ShiroKSH SceneSpec` + Modular 3D Kit + Blast Grammar)

To build realistic, walkable, multi-story ruined buildings with **zero floating geometry and zero melted parts**, combine **`ShiroKSH/skills`** with an **8-piece modular `.glb` kit**:

### Step A: Playable Architectural Graybox (`ShiroKSH/skills`)
1. Draft the compound layout (bunker entrance, ruined diner, collapsed overpass, scavenger depot) conforming to `docs/scene-spec.schema.json` on a strict **$16 \times 16 \times 16$ stud architectural grid**.
2. Call `map_apply_scene_spec` with `dryRun=true` first to verify schema compliance, then materialize into `Workspace/MapDrafts`.
3. Call `map_validate` and `map_readiness_check` to verify player door clearances ($> 5.5$ studs wide, $> 7.5$ studs tall), interior navigation paths, and spawn/probe line-of-sight.

### Step B: Acquire the 8 Standardized `.glb` Kit Meshes (`Tripo-Studio-MCP` or `TRELLIS.2`)
Never generate entire buildings as one giant sluggish mesh (terrible collision fidelity!). Generate these **8 reusable modular `.glb` pieces** ($1,500\text{--}8,000$ tris each, `CollisionFidelity = PreciseConvexDecomposition`, bottom-center pivot):
1. `Wall_Concrete_Intact_16x16` (weathered brutalist concrete with subtle rebar stains)
2. `Wall_Concrete_Window_16x16` (rusted steel industrial frame, shattered glass edges)
3. `Wall_Concrete_Breached_16x16` (blown-out C4/artillery breach with bent protruding rebar)
4. `Pillar_Spalled_2x16` (exposed rebar cage corner support)
5. `Slab_Floor_Intact_16x16` & `Slab_Pancake_Ramp_16x20` (collapsed $26^\circ$ floor ramp allowing players to climb to upper ruins!)
6. `Shack_Corrugated_Patch` (rusted sheet-metal scavenger barricade/lean-to roof)
7. `Rubble_Pile_Skirt` (spalled concrete blocks, rebar tangles, dust mound)
8. `Hero_Props` (rusted 1950s car husk, skeletal steel power pylon, dented fuel tanker, faded billboard)

### Step C: Apply the 3D Blast Epicenter & Support Validator
Replace the `SceneSpec` graybox walls/slabs with the modular `.glb` pieces using a radial **Blast Damage Field** centered at $\mathbf{B}$:
* **$d < 0.45$ (Total Collapse Zone):** Delete upper walls/roofs; place `Slab_Pancake_Ramp_16x20` bridging Floor 1 to Floor 2 and raycast `Rubble_Pile_Skirt` onto the ground below.
* **$0.45 \le d < 0.85$ (Fracture Zone):** Swap intact walls for `Wall_Concrete_Breached_16x16` and `Pillar_Spalled_2x16`; apply $\pm 2^\circ$ structural settling tilt.
* **$d \ge 0.85$ (Standing Shell):** Keep `Wall_Concrete_Window_16x16`, bolt on scavenger `Shack_Corrugated_Patch` awnings, tattered `"WindShake"` cloth tarps, and warm flickering barrel fires (`PointLight`, `Color3.fromRGB(255, 145, 55)`).
* **Zero-Floater Guarantee:** Before spawning any module at grid `(gx, gy, gz)` with `gy > 0`, assert that `(gx, gy - 1, gz)` has an intact pillar/wall OR is a cantilevered broken slab welded to an adjacent supported cell.

---

## 8. Surface-Normal Raycast Clutter Scattering

Uniform random placement looks fake and procedural. Run a **Clustered Raycast Scatter Pass** after terrain and buildings are finalized:

```luau
--!strict
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = { workspace.Terrain }

local function alignCFrameToNormal(pos: Vector3, normal: Vector3, alignWeight: number, yaw: number, sinkStuds: number): CFrame
	local up = Vector3.yAxis:Lerp(normal, alignWeight).Unit
	local look = CFrame.Angles(0, yaw, 0).LookVector
	local right = look:Cross(up).Unit
	local forward = up:Cross(right).Unit
	return CFrame.fromMatrix(pos - up * sinkStuds, right, up, -forward)
end
```

* **Cliff-Base Talus Boulders:** Spawn exclusively where $0.45 < \text{slope} < 0.98$. Use `alignWeight = 0.85`, `sinkStuds = 0.65` (guarantees zero hovering edges on slopes), random scale $0.75\text{--}1.85\times$.
* **Rusted Car Husks & Jersey Barriers:** Spawn within $14$ studs of `RoadSegment` splines, rotated roughly parallel to the spline tangent ($\pm 28^\circ$ crash yaw), `sinkStuds = 0.35` (buried slightly in drifted sand).
* **Dead Joshua Trees / Crooked Utility Poles:** Spawn only where $\text{slope} < 0.32$ and `roadMask == 0`. Use `alignWeight = 0.12` (mostly vertical with slight wind lean), `sinkStuds = 0.4`.
* **Micro-Clusters (Dry Scrub, Tumbleweeds, Scrap Metal):** Spawn 3–6 small props clustered within a $6\text{--}12$ stud radius around large boulders and ruin corners (natural wind-trap accumulation!). Tag foliage/tarps with `"WindShake"`.

---

## 9. AAA Wasteland Lighting, Dust Atmosphere & Color Grade

Run this exact `Future` lighting configuration so terrain normals, PBR roughness, and rim-lit dust clouds pop immediately:

* **`Lighting`:**
  * `Technology = Enum.Technology.Future`
  * `ClockTime = 16.4` (Low golden-hour sun maximizes long shadow contrast across crater rims and mesa strata)
  * `GeographicLatitude = 28`
  * `Brightness = 2.8`
  * `Ambient = Color3.fromRGB(58, 50, 44)`
  * `OutdoorAmbient = Color3.fromRGB(115, 98, 82)`
  * `EnvironmentDiffuseScale = 0.85`
  * `EnvironmentSpecularScale = 0.75`
  * `GlobalShadows = true`
  * `ShadowSoftness = 0.25`
* **`Lighting.Atmosphere`:**
  * `Density = 0.36` (ramp smoothly to `0.64` during dynamic sandstorm events)
  * `Offset = 0.18`
  * `Color = Color3.fromRGB(196, 164, 128)`
  * `Decay = Color3.fromRGB(142, 110, 82)`
  * `Glare = 0.45`
  * `Haze = 2.2`
* **`workspace.Terrain.Clouds`:**
  * `Cover = 0.62`, `Density = 0.45`, `Color = Color3.fromRGB(205, 182, 155)`
* **Post-Processing (`Lighting` children):**
  * `ColorCorrectionEffect`: `Saturation = -0.22`, `Contrast = 0.16`, `TintColor = Color3.fromRGB(255, 242, 224)`
  * `SunRaysEffect`: `Intensity = 0.14`, `Spread = 0.65`
  * `BloomEffect`: `Intensity = 0.35`, `Size = 24`, `Threshold = 1.8`

---

## 10. Autonomous Execution Loop for Astra 6.3

Execute every wasteland environment build in this exact 6-step deterministic order:

1. **Atmosphere & PBR Setup:** Configure `Future` lighting, `Atmosphere`, desaturated `SetMaterialColor`, and `MaterialService` PBR `MaterialVariants`.
2. **`SceneSpec` Graybox & Pad Registration (`ShiroKSH/skills`):** Define compound layouts via `SceneSpec`, validate doors/sightlines with `map_apply_scene_spec` (`dryRun=true` -> live) and `map_validate`, and extract their `FoundationPad` coordinates + connecting `RoadSegment` splines + `Crater` coordinates.
3. **Chunked `--!native` Voxel Generation:** Execute Section 6 (`buildWastelandRegion`) via Studio MCP so smooth terrain carves roads, flattens compound pads, raises terraced mesas, and stamps scorched craters automatically.
4. **3D Modular Kit Swap & Collapse Pass:** Generate/import the 8 modular `.glb` wasteland building pieces (`Tripo-Studio-MCP` / `TRELLIS.2` + `instant-meshes` + `Freeway`) and swap out the `SceneSpec` graybox geometry using the Blast Epicenter + Vertical Support validator.
5. **Clustered Raycast Scatter & Wind Tags:** Scatter cliff-base talus boulders, highway car wrecks, and wind-trapped scrub clusters sunk cleanly into terrain normals; attach `"WindShake"` tags.
6. **Visual & Playability Self-Review:** Run `ShiroKSH` `map_readiness_check` alongside 3 Studio MCP viewport captures (aerial overview, street-level highway into ruins, crater rim looking toward landmark) to verify zero floating meshes, readable slopes, and clean sightlines.
