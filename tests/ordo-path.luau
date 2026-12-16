-- Walk the refinery and check the elevated returns against the assembled sanctuary.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local env = table.clone(rb)
local function load(path)
	return luau.load(fs.readFile(path), { environment = env })()
end
local slots = require("../fresh/Slots")(load("src/shared/WorldBibleCatalog.luau"))
local cfg = require("../fresh/Plan")(slots)
local site = slots[5]
local noise = require("../strawn-world/WastelandNoise")
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local V, F = rb.Vector3.new, rb.CFrame.new
local function sample(x, z)
	return V(x, noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height, z)
end
local walls = {}
local function put(_, key, x, z, yaw, scale, mode)
	local item = { name = key, size = bank[key]:GetAttribute("Span") * scale }
	function item:PivotTo(cf)
		self.cf = cf * F(0, self.size.Y / 2, 0)
	end
	item:PivotTo(F(sample(x, z)) * rb.CFrame.Angles(0, math.rad(yaw), 0))
	if mode == "solid" or mode == "building" then
		table.insert(walls, item)
	end
	return item
end
local g = { required = sample, put = put }
local root = rb.Instance.new("Folder")
local onOverride
rb.implementMethod("Model", "GetAttributeChangedSignal", function(_, key)
	assert(key == "PumpWatchOffline", "unexpected watch signal")
	return {
		Once = function(_, fn)
			onOverride = fn
		end,
	}
end)
local model = load("fresh/Ordo.luau")(root, g, site)
local entries = require("../fresh/DistrictPlan")(load("fresh/OrdoBlocks.luau"), site, cfg.roads)
load("fresh/DistrictKit.luau")(model, g, site, entries)
load("fresh/CrackingUnit.luau").build(root, g, site)
load("fresh/ReceivingWalls.luau")(model, g, site)
for _, row in load("fresh/Scenes.luau").oil do
	put(root, row[1], site.x + row[2], site.z + row[3], row[4], row[5], row[6])
end
put(root, "Crate", site.x + 56, site.z - 21, -7, 1, "solid")
for _, part in root:GetDescendants() do
	if part:IsA("BasePart") and part.CanCollide then
		table.insert(walls, { name = part.Name, cf = part.CFrame, size = part.Size })
	end
end
local function path(a, b, w, floorAt)
	local start = V(site.x + a[1], 0, site.z + a[2])
	local delta = V(b[1] - a[1], 0, b[2] - a[2])
	local axis = delta.Unit
	local span = V(-axis.Z, 0, axis.X)
	local nearby = {}
	for _, wall in walls do
		local dist = (wall.cf.Position - start)
		local r = wall.size.Magnitude / 2 + w
		if math.abs(dist:Dot(span)) <= r and dist:Dot(axis) >= -r and dist:Dot(axis) <= delta.Magnitude + r then
			table.insert(nearby, wall)
		end
	end
	local hits = {}
	local peak = 0
	for side = -w, w do
		local prev
		for i = 0, math.ceil(delta.Magnitude) do
			local p = start + delta * (i / math.ceil(delta.Magnitude)) + side * span
			local at = if floorAt then floorAt(p.X, p.Z) else sample(p.X, p.Z)
			if prev then
				peak = math.max(peak, math.abs(prev - at.Y))
			end
			prev = at.Y
			for _, wall in nearby do
				local d = wall.cf:PointToObjectSpace(at + V(0, 3.5, 0))
				local h = wall.size / 2
				if math.abs(d.X) < h.X and math.abs(d.Y) < h.Y + 2.5 and math.abs(d.Z) < h.Z then
					if not hits[wall] then
						print(wall.name, wall.cf.Position - V(site.x, 0, site.z), i, side)
						hits[wall] = true
					end
				end
			end
		end
	end
	assert(next(hits) == nil, "blocked path")
	assert(peak < 0.45, "high walking step")
end
path({ 0, 12 }, { 0, 0 }, 3)
path({ 0, 0 }, { 0, -20 }, 3)
local pier = model["Receiving pier"]
local fixtures = 0
for _, wall in walls do
	if wall.name == "Hydrant" or wall.name == "NewsRack" then
		local pos = wall.cf.Position
		local floor = if wall.name == "Hydrant" then pier.CFrame.Y + pier.Size.Y / 2 else sample(pos.X, pos.Z).Y
		assert(math.abs(pos.Y - wall.size.Y / 2 - floor) < 0.01, wall.name .. " unsupported")
		if wall.name == "Hydrant" then
			assert(
				pos.X - site.x - wall.size.X / 2 > 75 and pos.Z - site.z + wall.size.Z / 2 < -396,
				"hydrant obstruction"
			)
		else
			assert((pos.Z - site.z) + wall.size.Magnitude / 2 < -15, "time office in shoulder")
		end
		fixtures += 1
	end
end
assert(fixtures == 2, "missing city fixtures")
local duty = model["Shift directions"].SurfaceGui.TextLabel
assert(duty.Text:find("OVERRIDE") and duty.Text:find("GOVERNOR"), "missing direction")
local start = sample(site.x, site.z + 12) + V(0, 5, 0)
for _, sign in { model["Chapter name"], model["Shift directions"] } do
	assert((start - sign.CFrame.Position):Dot(-sign.CFrame.LookVector) > 0, "sign facing away")
	for i = 0, 39 do
		local eye = start:Lerp(sign.CFrame.Position, i / 40)
		for _, wall in walls do
			local d = wall.cf:PointToObjectSpace(eye)
			local h = wall.size / 2
			assert(
				math.abs(d.X) > h.X or math.abs(d.Y) > h.Y or math.abs(d.Z) > h.Z,
				"arrival sign blocked by " .. wall.name
			)
		end
	end
end
print("PASS dispatch sightlines, shift desk and pier hydrant")
path({ 50, -5 }, { 50, -111 }, 4)
path({ 50, -111 }, { 64, -164 }, 7)
path({ 64, -164 }, { 72, -185 }, 7)
path({ 72, -185 }, { 72, -235 }, 7)
path({ 72, -235 }, { 66, -269 }, 7)
path({ 0, 0 }, { 50, 2 }, 4)
path({ 50, 2 }, { 50, -5 }, 4)
path({ 66, -269 }, { 0, -269 }, 4)
path({ 0, 0 }, { -65, -6 }, 3)
path({ -65, -6 }, { -65, -84 }, 3)
path({ -65, -84 }, { -30, -98 }, 3)
path({ -30, -98 }, { 50, -111 }, 3)
path({ -30, -98 }, { -30, -129 }, 3)
-- Follow the actual ramp surfaces from the receiving road through the choir.
local slab = model["Choir foundation"]
local deckY = slab.CFrame.Y + slab.Size.Y / 2
local ramps = {}
for _, item in model:GetChildren() do
	if item.Name == "Choir ramp" then
		local side = math.sign(item.CFrame.Z - slab.CFrame.Z)
		local n = item.CFrame.UpVector
		assert(math.abs(n.Z / n.Y) <= 0.35 and item.CanCollide, "steep or missing ramp")
		local endZ = side * item.Size.Z / 2
		local landing = item.CFrame * V(0, item.Size.Y / 2, -endZ)
		assert(math.abs(landing.Y - deckY) < 0.05, "step at choir landing")
		for dx = -6, 6, 3 do
			local foot = item.CFrame * V(dx, item.Size.Y / 2, endZ)
			assert(foot.Y <= sample(foot.X, foot.Z).Y, "floating ramp foot")
		end
		ramps[side] = item
	end
end
local function choirFloor(x, z)
	local dist = z - slab.CFrame.Z
	if math.abs(dist) <= slab.Size.Z / 2 then
		return V(x, deckY, z)
	end
	local ramp = assert(ramps[math.sign(dist)], "missing entrance")
	local p = ramp.CFrame * V(0, ramp.Size.Y / 2, 0)
	local n = ramp.CFrame.UpVector
	local base = sample(x, z)
	if math.abs(z - p.Z) > ramp.Size.Z / 2 * n.Y then
		return base
	end
	return V(x, math.max(base.Y, p.Y - (z - p.Z) * n.Z / n.Y), z)
end
path({ 0, -269 }, { -88, -269 }, 3)
path({ -88, -269 }, { -88, -154 }, 4, choirFloor)
path({ -88, -154 }, { -60, -154 }, 3)
path({ -60, -154 }, { -60, -86 }, 3)
path({ -88, -209 }, { -66, -209 }, 3, choirFloor)
local timecard = model["Last timecard"].SurfaceGui.TextLabel
local lamp = model["Overtime lamp"].PointLight
assert(timecard.Text:find("ON SHIFT") and lamp.Enabled, "missing operator")
local books, paint = 0, 0
for _, fixture in model:GetChildren() do
	if fixture.Name == "Laminated verse" then
		books += 1
		assert(not fixture.CanQuery and not fixture.CanTouch, "book collision")
	elseif fixture.Name == "Vigil boundary" then
		paint += 1
		for x = -2, 2 do
			local position = fixture.CFrame * V(x, 0, 0)
			assert(math.abs(position.Y - sample(position.X, position.Z).Y) < 0.17, "detached threshold")
		end
	end
end
assert(books == 2 and paint == 5, "missing checklist or boundary")
local needle = model["Valve 9 hand"]
local status = model["Watch register"].SurfaceGui.TextLabel
local initial = needle.CFrame
assert(status.Text:find("ACTIVE"), "watch active")
onOverride()
assert(timecard.Text:find("CLOCKED OUT") and not lamp.Enabled, "shift failed to close")
print("PASS Machine Choir ramps, through route and operator memorial")
assert(duty.Text:find("VIGIL"), "stale arrival notice")
assert(status.Text:find("AT REST") and needle.CFrame ~= initial, "watch did not stand down")
print("PASS vigil approaches and watch transition")
print("PASS governor approach, override approach, shift bell aisle and north works")

local counts = {}
local highest = -math.huge
for _, part in model:GetDescendants() do
	if
		part:IsA("BasePart")
		and (part.Name == "Crown return" or part.Name == "Choir feed" or part.Name == "Stack inspection ring")
	then
		counts[part.Name] = (counts[part.Name] or 0) + 1
		local p = part.CFrame.Position
		local half = math.abs(part.CFrame.RightVector.Y) * part.Size.X / 2 + part.Size.Y / 2
		assert(p.Y - half - sample(p.X, p.Z).Y > 30, "low pipe")
		highest = math.max(highest, p.Y)
	end
end
assert(
	counts["Crown return"] == 14 and counts["Choir feed"] == 5 and counts["Stack inspection ring"] == 2,
	"missing upper works"
)
print("PASS elevated return lines, high point", highest)
