-- Offline check of the Rthro body fit that every baked NPC mesh shares.
local fs, luau = require("@lune/fs"), require("@lune/luau")
local env = table.clone(require("@lune/roblox"))
local Rthro = luau.load(fs.readFile("cab/Rthro.luau"), { environment = env })()
local V = env.Vector3

-- Identity profile reproduces the legacy mapping exactly.
local id = Rthro.shaper("identity", 5.5, 10000)
local v = id(100, 10000, -50)
assert(math.abs(v.X - 0.055) < 1e-9 and math.abs(v.Y - 2.75) < 1e-9 and math.abs(v.Z + 0.0275) < 1e-9, "identity mapping")

-- Realistic profile: soles and crown stay put, no vertical inversion, head widens.
for _, name in { "stylized", "realistic", "tripo" } do
	local place = Rthro.shaper(name, 5.5, 10000)
	assert(math.abs(place(0, 0, 0).Y + 2.75) < 1e-6, name .. " soles")
	assert(math.abs(place(0, 10000, 0).Y - 2.75) < 1e-6, name .. " crown")
	local last = -math.huge
	for y = 0, 10000, 50 do
		local now = place(0, y, 0).Y
		assert(now >= last, name .. " vertical order")
		last = now
	end
end
local real = Rthro.shaper("realistic", 5.5, 10000)
assert(real(1000, 9500, 0).X > real(1000, 5000, 0).X * 1.05, "head wider than torso")
assert(math.abs(real(1000, 5000, 0).X - 1000 * 1.06 * 5.5 / 10000 * 1 ) < 1e-6, "body width scale")

-- Span cap: a 0.8 wide T pose is pulled to the shoulder line.
local capped = Rthro.shaper("tripo", 5.5, 32000, Rthro.extent(-12800, 12800, -3000, 3000))
local edge = capped(12800, 16000, 0).X * 2
assert(edge <= Rthro.span.width * 5.5 + 1e-6, "span cap " .. edge)
local narrow = Rthro.shaper("tripo", 5.5, 32000, Rthro.extent(-4000, 4000, -3000, 3000))
assert(math.abs(narrow(4000, 16000, 0).X - 4000 * 5.5 / 32000) < 1e-6, "narrow bodies keep width")

-- Real guide data: soles on the ground, crown at the stated height, footprint inside the cap.
local function b64(s)
	local map = {}
	local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	for i = 1, 64 do
		map[alphabet:byte(i)] = i - 1
	end
	local out, n, bits, acc = {}, 0, 0, 0
	for i = 1, #s do
		local c = map[s:byte(i)]
		if c then
			acc = acc * 64 + c
			bits += 6
			if bits >= 8 then
				bits -= 8
				local byte = acc // 2 ^ bits
				acc = acc - byte * 2 ^ bits
				n += 1
				out[n] = string.char(byte)
			end
		end
	end
	return buffer.fromstring(table.concat(out))
end
local names = { [0] = "Archivist Vale", "Rook", "Warden Sable", "Kit", "Penny" }
local actors = fs.readFile("fresh/TripoActors.luau")
local count = 0
for height, name in actors:gmatch("%s+([%d%.]+),%s+\"([^\"]+)\",%s+\"") do
	count += 1
	assert(math.abs(Rthro.height(name) - tonumber(height)) < 0.01, "guide height drift for " .. name)
end
assert(count == 5, "all five guides listed, got " .. count)
for i = 0, 4 do
	local data = fs.readFile("cab/TripoData" .. i .. ".luau"):match('return "([^"]+)"')
	local raw = b64(data)
	local nv, nf = buffer.readu16(raw, 0), buffer.readu16(raw, 2)
	assert(buffer.len(raw) == 4 + 9 * nv + 6 * nf, "guide " .. i .. " layout")
	local minX, maxX, minY, maxY, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge, math.huge, -math.huge
	for k = 0, nv - 1 do
		local p = 4 + k * 9
		local x, y, z = buffer.readi16(raw, p), buffer.readi16(raw, p + 2), buffer.readi16(raw, p + 4)
		minX, maxX, minY, maxY, minZ, maxZ =
			math.min(minX, x), math.max(maxX, x), math.min(minY, y), math.max(maxY, y), math.min(minZ, z), math.max(maxZ, z)
	end
	assert(minY == 0 and maxY == 32000, "guide " .. i .. " must stand on its soles")
	local height = Rthro.height(names[i])
	local place = Rthro.shaper(i == 3 and "identity" or "tripo", height, 32000, Rthro.extent(minX, maxX, minZ, maxZ))
	local lo, hi, left, right, near, far = math.huge, -math.huge, math.huge, -math.huge, math.huge, -math.huge
	for k = 0, nv - 1 do
		local p = 4 + k * 9
		local q = place(buffer.readi16(raw, p), buffer.readi16(raw, p + 2), buffer.readi16(raw, p + 4))
		lo, hi = math.min(lo, q.Y), math.max(hi, q.Y)
		left, right, near, far = math.min(left, q.X), math.max(right, q.X), math.min(near, q.Z), math.max(far, q.Z)
	end
	assert(math.abs(lo + height / 2) < 1e-3 and math.abs(hi - height / 2) < 1e-3, "guide " .. i .. " grounding")
	if i ~= 3 then
		assert(right - left <= Rthro.span.width * height + 1e-3, "guide " .. i .. " width")
		assert(far - near <= Rthro.span.depth * height + 1e-3, "guide " .. i .. " depth")
	end
end
print("PASS Rthro fit: identity, soles and crown, head blend, span cap and five measured guides")
