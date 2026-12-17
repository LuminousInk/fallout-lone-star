local fs, luau = require("@lune/fs"), require("@lune/luau")
local env = table.clone(require("@lune/roblox"))
local raw = buffer.create(4 + 6 + 9 + 3 * (2 + 10 * 18))
buffer.writeu16(raw, 0, 3)
buffer.writeu16(raw, 2, 1)
buffer.writeu16(raw, 6, 1)
buffer.writeu16(raw, 8, 2)
for i = 0, 2 do
	buffer.writeu8(raw, 10 + 4 * i, 255)
end
for clip = 1, 3 do
	local start = 19 + (clip - 1) * 182
	buffer.writeu16(raw, start, clip * 100)
	for frame = 0, 9 do
		local p = start + 2 + frame * 18
		buffer.writei16(raw, p, -1000)
		buffer.writei16(raw, p + 4, 100)
		buffer.writei16(raw, p + 6, 1000)
		buffer.writei16(raw, p + 14, 10000 - (clip - 1) * 500 - frame * 100)
	end
end
local mesh, template, fail, created
created = 0
local assets = {}
function assets.CreateEditableMesh()
	if fail == "budget" then
		return nil
	end
	created += 1
	mesh = { vertices = {}, colors = {}, writes = 0 }
	function mesh:AddVertex(v)
		table.insert(self.vertices, v)
		return 10 + #self.vertices
	end
	function mesh:AddColor(c, alpha)
		assert(alpha == 1, "opaque vertex")
		table.insert(self.colors, c)
		return 20 + #self.colors
	end
	function mesh:AddTriangle(a, b, c)
		assert(a == 11 and b == 12 and c == 13, "winding or vertex indexing")
		return 77
	end
	function mesh:SetFaceColors(face, ids)
		assert(face == 77 and ids[1] == 21 and ids[2] == 22 and ids[3] == 23, "color indexing")
	end
	function mesh:SetPosition(id, v)
		self.vertices[id - 10] = v
		self.writes += 1
	end
	function mesh:Destroy()
		assert(not self.dead, "mesh released twice")
		self.dead = true
	end
	return mesh
end
function assets.CreateMeshPartAsync(_, content, opts)
	assert(content == mesh and opts.CollisionFidelity == env.Enum.CollisionFidelity.Box, "wrong source")
	if fail == "part" then
		error("creation failed")
	end
	template = {
		source = content,
		Clone = table.clone,
		Destroy = function(self)
			assert(not self.dead, "template released twice")
			self.dead = true
		end,
	}
	return template
end
local services = {
	AssetService = assets,
	EncodingService = {
		Base64Decode = function(_, b)
			assert(buffer.tostring(b) == "demo", "expected base64 input")
			return raw
		end,
	},
}
env.Content = {
	fromObject = function(obj)
		return obj
	end,
}
env.game = {
	GetService = function(_, key)
		return services[key]
	end,
}
env.script = { Parent = { Rthro = "rthro" } }
env.require = function(name)
	assert(name == "rthro", "unexpected module")
	return luau.load(fs.readFile("cab/Rthro.luau"), { environment = env })()
end
local build = luau.load(fs.readFile("cab/WorkerMesh.luau"), { environment = env })()
local actor = build("demo")
local a, b = actor:clone(), actor:clone()
assert(created == 1 and a ~= b and a ~= template and a.source == b.source, "clones must share source")
assert(
	a.Anchored and a.CanCollide == false and a.CanQuery == false and a.CanTouch == false and not a.Parent,
	"unsafe clone"
)
assert((a.CFrame * a.PivotOffset).Position.Magnitude < 1e-5, "feet pivot")
assert(math.abs((a.CFrame * mesh.vertices[1]).Y) < 1e-5 and mesh.vertices[1].Z > 0, "feet or facing")
assert(math.abs((a.CFrame * mesh.vertices[3]).Y - 5.5) < 1e-5, "height")
assert(mesh.colors[1].R == 1 and mesh.colors[2].G == 1 and mesh.colors[3].B == 1, "rgb layout")
assert(not actor:frame(1, 0.099) and mesh.writes == 0, "initial frame rewritten")
for clip = 1, 3 do
	for frame = 0, 9 do
		local seconds = (frame + 0.1) * clip * 0.1
		local writes = mesh.writes
		assert(actor:frame(clip, seconds) == (clip ~= 1 or frame ~= 0), "frame selection")
		assert(not actor:frame(clip, seconds + 0.01), "duplicate update")
		assert(mesh.writes - writes == (if clip == 1 and frame == 0 then 0 else 3), "unexpected write count")
		assert(
			math.abs(b.source.vertices[3].Y - (5000 - (clip - 1) * 500 - frame * 100) * 0.00055) < 0.00001,
			"frame coordinates"
		)
	end
end
assert(actor:frame(3, 3) and not actor:frame(3, 0), "clip wrap")
a:Destroy()
b:Destroy()
actor:destroy()
actor:destroy()
assert(mesh.dead and template.dead and not actor:frame(2, 1) and not pcall(actor.clone, actor), "release")
fail = "part"
assert(not pcall(build, "demo") and mesh.dead, "failed template leaked mesh")
fail = nil
buffer.writeu16(raw, 8, 3)
assert(not pcall(build, "demo") and mesh.dead, "bad index leaked mesh")
buffer.writeu16(raw, 8, 2)
fail = "budget"
assert(not pcall(build, "demo"), "budget failure ignored")
fail = nil
buffer.writeu16(raw, 19, 0)
assert(not pcall(build, "demo") and created == 3, "zero frame duration")
local short = raw
raw = buffer.create(buffer.len(short) + 182)
buffer.copy(raw, 0, short)
buffer.writeu16(raw, 19, 100)
buffer.copy(raw, 19 + 182 * 3, raw, 19, 182)
local porter = build("demo")
local changed, key = porter:frame(4, 0.42)
assert(changed and key == 5, "carry clip timing")
local repeated, sameKey = porter:frame(4, 0.43)
assert(not repeated and sameKey == key, "load detached between frames")
porter:destroy()
raw = buffer.create(5)
assert(not pcall(build, "demo") and created == 4, "truncated data")
print("PASS worker shared source, feet pivot, 30 frames, deduplication, cleanup and failure fallback")
