-- Shared Rthro-style body targets for every baked NPC mesh (workers, vendors,
-- guides). The meshes are static vertex clips, so there is no HumanoidDescription
-- to scale at runtime. This module applies the same intent in code: one standing
-- height, a larger head blended in above the neck, a body width target and a
-- span cap so spread arms never read wider than an Rthro shoulder line.
-- The numbers are design targets from Rthro body ratios (larger head, broad
-- shoulders, short legs relative to classic R15). They were NOT measured from
-- the store assets Diego listed: no Roblox asset is a runtime dependency.
local Rthro = {}

-- Feet to crown in studs for a HumanoidDescription HeightScale of 1.
Rthro.standing = 5.5
-- Source scale used when a mesh gives no unit height of its own.
Rthro.neck = 0.84
-- Widest allowed footprint as a share of standing height (arms included).
Rthro.span = { width = 0.6, depth = 0.45 }

-- HeadScale / WidthScale style profiles. "stylized" meshes already carry a big
-- head and thick limbs; "realistic" meshes (Rocketbox, Tripo) are narrower.
Rthro.profiles = {
	stylized = { head = 1, width = 1 },
	realistic = { head = 1.12, width = 1.06 },
	tripo = { head = 1.06, width = 1 },
	identity = { head = 1, width = 1, free = true },
}

-- Per-role HeightScale on top of Rthro.standing. Roles share one body so a
-- vendor beside a worker beside a guide reads as the same rig.
Rthro.roles = {
	worker = 1,
	vendor = 1,
	drone = 1.8 / 5.5,
	["Archivist Vale"] = 1.06,
	["Rook"] = 1,
	["Warden Sable"] = 1.08,
	["Kit"] = 0.96,
	["Penny"] = 0.98,
}

function Rthro.height(role)
	return Rthro.standing * (Rthro.roles[role] or 1)
end

local function smooth(a, b, x)
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

-- Returns place(x, y, z) -> Vector3 in studs, centered vertically on the
-- standing height (y = 0 is mid body, soles at -height / 2). x, y, z are raw
-- source units where y runs from the soles (0) to the crown (sourceHeight).
-- extent is the optional raw footprint {width, depth} of the posed mesh.
function Rthro.shaper(profileName, height, sourceHeight, extent)
	local profile = assert(Rthro.profiles[profileName or "identity"], "Unknown Rthro profile")
	local unit = height / sourceHeight
	if profile.free then
		return function(x, y, z)
			return Vector3.new(x, y - sourceHeight / 2, z) * unit
		end
	end
	local neck = Rthro.neck
	-- The enlarged head raises the crown; renormalize so feet to crown stays height.
	local grow = neck + (1 - neck) * profile.head
	local sx, sz = profile.width, profile.width
	if extent then
		-- Cap spread: never wider than the Rthro shoulder line or the stance depth.
		sx = math.min(sx, Rthro.span.width * height / math.max(extent[1] * unit, 1e-6))
		sz = math.min(sz, Rthro.span.depth * height / math.max(extent[2] * unit, 1e-6))
	end
	return function(x, y, z)
		local n = y / sourceHeight
		local w = smooth(neck - 0.03, neck + 0.03, n)
		local scale = 1 + (profile.head - 1) * w
		local ny = neck + (n - neck) * scale
		-- Head vertices scale about the neck axis; the body only gains width.
		local lateral = scale
		return Vector3.new(x * sx * lateral, (ny / grow - 0.5) * sourceHeight, z * sz * lateral) * unit
	end
end

-- Width of a raw point cloud, for callers that want the span cap.
function Rthro.extent(minX, maxX, minZ, maxZ)
	return { maxX - minX, maxZ - minZ }
end

return Rthro
