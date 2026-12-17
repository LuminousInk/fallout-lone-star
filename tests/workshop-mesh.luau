-- Synthetic fixture. Only read the decoder source, never the stock module.
local fs, luau = require("@lune/fs"), require("@lune/luau")
local env = table.clone(require("@lune/roblox"))
local imageStart = 28 + 18 * (10 + 6)
local raw = buffer.create(imageStart + 4)
buffer.writeu16(raw, 0, 3)
buffer.writeu16(raw, 2, 1)
buffer.writeu16(raw, 4, 125)
buffer.writeu16(raw, 6, 200)
buffer.writeu16(raw, 8, 6)
buffer.writeu16(raw, 12, 1)
buffer.writeu16(raw, 14, 2)
buffer.writeu16(raw, 18, 65535)
buffer.writeu16(raw, 20, 65535)
buffer.writeu16(raw, 24, 16384)
buffer.writeu16(raw, 26, 32768)
for i = 0, 15 do
	local start = 28 + 18 * i
	buffer.writei16(raw, start, -1000)
	buffer.writei16(raw, start + 4, 500)
	buffer.writei16(raw, start + 6, 1000)
	buffer.writei16(raw, start + 10, 500)
	buffer.writei16(raw, start + 14, if i < 10 then 10000 - i * 100 else 5000 + (i - 10) * 400)
end
buffer.writestring(raw, imageStart, "ZSTD")
local fail
local rgba = buffer.create(512 * 512 * 4)
buffer.writeu8(rgba, 0, 85)
buffer.writeu8(rgba, 512 * 512 * 4 - 1, 255)
local chunks = { "A", "B", "C" }
local codec = {}
function codec:Base64Decode(src)
	if buffer.tostring(src) == "merchant" then
		return buffer.fromstring("packed")
	end
	-- Split inside the header and inside the compressed texture.
	local k = assert(table.find(chunks, buffer.tostring(src)), "decode separately")
	local split = { 0, 5, imageStart + 2, imageStart + 4 }
	local dest = buffer.create(split[k + 1] - split[k])
	buffer.copy(dest, 0, raw, split[k], buffer.len(dest))
	return dest
end
function codec:GetDecompressedBufferSize(src, format)
	if buffer.tostring(src) == "packed" then
		return if fail == "vendor size" then 2400001 else buffer.len(raw)
	end
	assert(buffer.tostring(src) == "ZSTD" and format == env.Enum.CompressionAlgorithm.Zstd, "decompression header")
	return if fail == "oversized" then 512 * 512 * 4 + 1 else 512 * 512 * 4
end
function codec:DecompressBuffer(src, format)
	if buffer.tostring(src) == "packed" then
		return raw
	end
	assert(
		buffer.tostring(src) == "ZSTD" and format == env.Enum.CompressionAlgorithm.Zstd,
		"wrong atlas or compression"
	)
	return if fail == "length" then buffer.create(7) else rgba
end
local assets = {}
local mesh, image, template
local function release(self)
	assert(not self.dead, "double release")
	self.dead = true
end
function assets.CreateEditableMesh()
	if fail == "mesh" then
		return nil
	end
	mesh = { vertices = {}, uv = {}, writes = 0, Destroy = release }
	function mesh:AddVertex(point)
		table.insert(self.vertices, point)
		return 10 + #self.vertices
	end
	function mesh:AddUV(point)
		table.insert(self.uv, point)
		return 20 + #self.uv
	end
	function mesh:AddTriangle(a, b, c)
		assert(a == 11 and b == 12 and c == 13, "vertex order")
		return 92
	end
	function mesh:SetFaceUVs(face, ids)
		assert(face == 92 and ids[1] == 21 and ids[2] == 22 and ids[3] == 23, "UV order")
		self.mapped = true
	end
	function mesh:SetPosition(id, point)
		self.vertices[id - 10] = point
		self.writes += 1
	end
	return mesh
end
function assets.CreateEditableImage(_, opts)
	assert(opts.Size.X == 512 and opts.Size.Y == 512, "texture dimensions")
	if fail == "image" then
		return nil
	end
	image = { Destroy = release, Size = opts.Size }
	function image:WritePixelsBuffer(origin, size, pixels)
		if fail == "pixels" then
			error("pixel upload failed")
		end
		assert(origin.Magnitude == 0 and size.X == 512 and size.Y == 512, "pixel range")
		assert(
			buffer.len(pixels) == 512 * 512 * 4
				and buffer.readu8(pixels, 0) == 85
				and buffer.readu8(pixels, buffer.len(pixels) - 1) == 255,
			"RGBA contents"
		)
		self.uploaded = true
	end
	return image
end
function assets:CreateMeshPartAsync(src, opts)
	assert(src == mesh and opts.CollisionFidelity == env.Enum.CollisionFidelity.Box, "mesh source")
	if fail == "part" then
		error("template creation failed")
	end
	template = { source = src, Clone = table.clone, Destroy = release }
	return template
end
env.Content = {
	fromObject = function(obj)
		return obj
	end,
}
env.game = {
	GetService = function(_, id)
		if id == "RunService" then
			return {
				IsStudio = function()
					return fail ~= "live"
				end,
			}
		end
		if id == "ReplicatedStorage" then
			return {
				WaitForChild = function(_, name)
					return env.script.Parent[name]
				end,
			}
		end
		if id == "AssetService" then
			return assets
		end
		assert(id == "EncodingService", "unexpected service")
		return codec
	end,
}
env.script = { Parent = { WorkshopStock = {} } }
env.script.Parent.CompactRig = "compact"
env.script.Parent.Rthro = "rthro"
env.require = function(stock)
	if stock == "rthro" then
		return luau.load(fs.readFile("cab/Rthro.luau"), { environment = env })()
	end
	if stock == "compact" then
		return luau.load(fs.readFile("cab/CompactRig.luau"), { environment = env })()
	end
	assert(stock == env.script.Parent.WorkshopStock, "unknown stock")
	return chunks
end
local build = luau.load(fs.readFile("cab/WorkshopMesh.luau"), { environment = env })()
local actor = build(nil, nil, nil, "identity")
local a, b = actor:clone(), actor:clone()
assert(a ~= b and a ~= template and a.source == mesh and b.source == mesh, "shared geometry")
assert(image.uploaded and a.TextureContent == image and b.TextureContent == image, "shared atlas")
assert(
	a.Anchored and a.CanCollide == false and a.CanTouch == false and a.CanQuery == false and not a.Parent,
	"unsafe clone"
)
assert((a.CFrame * a.PivotOffset).Position.Magnitude < 1e-5, "foot pivot")
assert(math.abs((a.CFrame * mesh.vertices[1]).Y) < 1e-5 and mesh.vertices[1].Z > 0, "grounding and facing")
assert(math.abs((a.CFrame * mesh.vertices[3]).Y - 5.5) < 1e-5, "worker scale")
assert(
	mesh.mapped and mesh.uv[1].X == 0 and mesh.uv[1].Y == 1 and mesh.uv[2].X == 1 and mesh.uv[2].Y == 0,
	"flipped atlas"
)
assert(math.abs(mesh.uv[3].X - 16384 / 65535) < 1e-6 and math.abs(mesh.uv[3].Y - 32768 / 65535) < 1e-6, "UV precision")
for i = 0, 10 do
	local writes = mesh.writes
	local seconds = i * 0.125
	assert(actor:frame(seconds) == (i > 0), "unexpected frame signal")
	assert(not actor:frame(seconds), "duplicate frame signal")
	assert(mesh.writes - writes == (if i == 0 then 0 else 3), "redundant frame write")
	assert(math.abs((b.CFrame * b.source.vertices[3]).Y - (10000 - (i % 10) * 100) * 0.00055) < 1e-5, "idle timing")
end
assert(actor:frame(0.0625) and math.abs((b.CFrame * mesh.vertices[3]).Y - 9950 * 0.00055) < 1e-5, "idle blend")
assert(actor:frame(1.1875) and math.abs((b.CFrame * mesh.vertices[3]).Y - 9550 * 0.00055) < 1e-5, "loop blend")
assert(actor.greetingSeconds == 1, "wave duration includes a phantom frame")
local function heightAt(idle, wave, expected)
	actor:frame(idle, wave)
	assert(math.abs((b.CFrame * mesh.vertices[3]).Y - expected * 0.00055) < 1e-5, "wave sample " .. tostring(wave))
	assert(not actor:frame(idle, wave), "duplicate greeting write")
end
heightAt(0.0625, 0, 9950)
heightAt(0.0625, 0.175, (9950 + 5350) / 2)
heightAt(0.0625, 0.5, 6000)
heightAt(0.0625, 0.825, (9950 + 6650) / 2)
heightAt(0.25, 0.95, 9800 + (6900 - 9800) * (19 / 343))
heightAt(0.25, 1, 9800)
heightAt(0.25, 1.5, 9800)
heightAt(0.25, 0.4, 5800)
heightAt(0.25, nil, 9800)
a:Destroy()
b:Destroy()
actor:destroy()
actor:destroy()
assert(
	image.dead and mesh.dead and template.dead and not actor:frame(1) and not pcall(actor.clone, actor),
	"released actor"
)
fail = "live"
local worker = build(nil, nil, nil, "identity")
worker:frame(0.4, 0.6)
worker:destroy()
assert(mesh.dead and image.dead and template.dead, "worker cleanup outside Studio")
local merchant = build({ "merchant" }, nil, nil, "identity")
merchant:frame(0.2, 0.4)
merchant:destroy()
assert(mesh.dead and image.dead and template.dead, "merchant cleanup")
fail = "vendor size"
assert(not pcall(build, { "merchant" }), "accepted oversized merchant")
local function rejects(reason)
	fail = reason
	mesh, image, template = nil, nil, nil
	assert(not pcall(build), "accepted " .. reason)
	assert(
		(not mesh or mesh.dead) and (not image or image.dead) and (not template or template.dead),
		"leak on " .. reason
	)
end
for _, reason in { "oversized", "length", "mesh", "image", "pixels", "part" } do
	rejects(reason)
end
buffer.writeu16(raw, 6, 0)
rejects("zero wave duration")
buffer.writeu16(raw, 6, 200)
buffer.writeu16(raw, 8, 1)
rejects("single wave sample")
buffer.writeu16(raw, 8, 6)
buffer.writeu16(raw, 14, 3)
rejects("invalid index")
buffer.writeu16(raw, 14, 2)
buffer.writeu16(raw, 4, 0)
rejects("zero frame duration")
print(
	"PASS synthetic workshop chunks, UV, RGBA, feet, ten idle frames, wrap, greeting fades, cleanup and allocation failures"
)
