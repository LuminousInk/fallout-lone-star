-- Isolate the mesh pose callback without opening any of the baked character data.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local attach = require("@lune/luau").load(fs.readFile("cab/KitMotion.luau"), { environment = table.clone(rb) })()
local V = rb.Vector3.new
local function fixture(height, points)
	local scale = height / 32000
	local raw = buffer.create(4 + 9 * #points)
	buffer.writeu16(raw, 0, #points)
	local vertex, rest = {}, {}
	for i, source in points do
		-- Match tripo-contacts.py and TripoContacts.client, including zero-based
		-- indices, arbitrary mesh ids, 3 color bytes and centered Roblox Y.
		local x, y, z = math.round(source.Z * 32000), math.round(source.Y * 32000), math.round(-source.X * 32000)
		local offset = 4 + 9 * (i - 1)
		buffer.writei16(raw, offset, x)
		buffer.writei16(raw, offset + 2, y)
		buffer.writei16(raw, offset + 4, z)
		buffer.writeu8(raw, offset + 6, 211)
		local id = 90 + i * 7
		vertex[i - 1] = id
		rest[id] = V(x, y - 16000, z) * scale
	end
	local mesh = { positions = table.clone(rest), writes = 0 }
	function mesh:SetPosition(id, value)
		assert(rest[id] and not self.destroyed, "unknown or retired mesh vertex")
		self.positions[id] = value
		self.writes += 1
	end
	return attach(mesh, vertex, raw, scale), mesh, vertex, rest
end

for _, height in { 4.5, 6.25 } do
	local pose, mesh, ids, rest = fixture(height, {
		V(0.023, 0.508, 0.25), -- right hand
		V(0.023, 0.508, -0.25), -- left hand
		V(0, 0, -0.055), -- boot
		V(0, 0.65, 0), -- chest
		V(0, 1, 0), -- crown
		V(-0.01, 0.632, 0.19), -- sleeve at the elbow
		V(0.009, 0.556, 0.227), -- cuff
	})
	local right = ids[0]
	local function check(raised)
		for i = 0, 6 do
			local id = ids[i]
			if raised and (id == right or i >= 5) then
				assert(mesh.positions[id].Y > rest[id].Y + height * 0.04, "greeting hand did not rise")
			else
				assert((mesh.positions[id] - rest[id]).Magnitude < 0.0001, "wrong limb or residual pose")
			end
		end
	end
	pose(10, 35)
	pose(11, 20)
	check(false)
	pose(12, 12)
	pose(13.2, 12)
	check(true)
	pose(16, 12)
	check(false)
	local resting = mesh.writes
	pose(17, 24)
	pose(18, 12)
	pose(19.2, 12)
	check(false)
	assert(mesh.writes == resting, "nearby idle pose kept writing")
	pose(20, 27)
	pose(21, 12)
	pose(22.2, 12)
	check(true)
	pose(22.3, 90)
	check(false)
	local writes = mesh.writes
	mesh.destroyed = true
	pose(23, 91)
	pose(24, 160)
	assert(mesh.writes == writes, "far pose repeated restoration")
end
local empty, proxy = fixture(5, {})
empty(10, 8)
empty(11.2, 8)
empty(12, 140)
assert(proxy.writes == 0, "empty proxy animated")
print("PASS greeting hand, approach hysteresis, pose reset, distant write suppression and empty proxy")
