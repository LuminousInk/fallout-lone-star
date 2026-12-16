-- The Starlite's last double feature still faces the west approach.
local site = { name = "Starlite Drive-In", x = 2848, z = -3240 }
local V, F = Vector3.new, CFrame.new
local iron, red, cream = Color3.fromRGB(92, 69, 55), Color3.fromRGB(145, 57, 38), Color3.fromRGB(201, 180, 136)
function site.reserved(x, z, r)
	return math.abs(x - site.x - 28) < 59 + r and math.abs(z - site.z + 20) < 56 + r
end
function site.build(root, g, sign)
	local zone = Instance.new("Model")
	zone.Name = site.name
	local function metal(name, cf, w, h, d, color, solid)
		local p = Instance.new("Part")
		p.Name, p.CFrame, p.Size = name, cf, V(w, h, d)
		p.Color, p.Material = color, Enum.Material.CorrodedMetal
		p.Anchored, p.CanTouch, p.CanCollide, p.CanQuery, p.CastShadow = true, false, solid, solid, solid
		p.Parent = zone
		return p
	end
	local function foot(x, z)
		return g.required(x, z) - V(0, 1, 0)
	end
	local function post(p, y, w)
		metal("Standard", F(p.X, (p.Y + y) / 2, p.Z), w, y - p.Y, w, iron, true)
	end
	local top = math.max(foot(2912, -3280).Y, foot(2912, -3236).Y) + 48
	for _, z in { -3280, -3236 } do
		local a = foot(2912, z)
		local b = foot(2929, z)
		local joint = V(2912, top - 2, z)
		post(a, top, 2)
		metal("Backstay", CFrame.lookAt(b:Lerp(joint, 0.5), joint), 1.4, 1.4, (joint - b).Magnitude, iron, true)
	end
	local head = F(2910, top - 18, -3258) * CFrame.Angles(0, math.pi / 2, 0)
	local screen = metal("Screen", head, 66, 34, 2, red, true)
	sign(screen, Enum.NormalId.Front, "STARLITE", "LAST SHOW  /  9 PM")
	metal("Fascia", head * F(0, 17, 0), 68, 2, 3, cream, false)
	metal("Sill", head * F(0, -17, 0), 68, 2, 3, iron, false)
	-- The ticket pylon carries different directions for the two incoming roads.
	local base = foot(2829, -3242)
	local cap = base.Y + 16
	post(base, cap, 1.1)
	local function guide(y, yaw, title, detail)
		local cf = F(base.X, y, base.Z) * CFrame.Angles(0, math.rad(yaw), 0)
		local board = metal("Route", cf * F(0, 0, -1), 19, 8, 1, Color3.fromRGB(40, 76, 67), false)
		sign(board, Enum.NormalId.Front, title, detail)
	end
	guide(cap, 64, "WATTZ  ↩", "BACK TO SADDLE")
	guide(cap - 8.4, 154, "←  PHANTOM", "PAST DRY JACK")
	local function place(key, x, z, yaw, scale, mode)
		g.put(zone, key, x, z, yaw, scale, mode or "solid")
	end
	place("Husk", 2879, -3278, -86, 0.96)
	place("Stripped", 2871, -3240, -104, 0.9)
	place("Van", 2841, -3291, -71, 0.91)
	place("Buggy", 2840, -3218, -128, 0.72)
	place("Drum", 2898, -3231, 34, 1)
	place("Bin", 2898, -3290, 2, 0.69)
	for _, v in { { 2879, -3271 }, { 2871, -3247 }, { 2841, -3283 } } do
		local p = foot(v[1], v[2])
		post(p, p.Y + 5.5, 0.35)
		metal("Speaker", F(p + V(0, 5.8, 0)), 1.1, 1.6, 0.85, cream, false)
	end
	for i, p in { { 2873, -3247 }, { 2845, -3284 }, { 2896, -3235 }, { 2899, -3235 }, { 2840, -3224 } } do
		place("Brush", p[1], p[2], i * 37, 1.85, "scatter")
	end
	place("Gravel", 2852, -3222, 82, 1.12, "scatter")
	place("Branch", 2882, -3286, 76, 1, "scatter")
	zone.Parent = root
	return zone
end
return site
