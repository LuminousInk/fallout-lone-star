local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local pose = require("@lune/luau").load(fs.readFile("cab/VendorPose.luau"), { environment = table.clone(rb) })()
local post = rb.CFrame.new(305, 9, -120) * rb.CFrame.Angles(0, 1.2, 0)
local right = post * rb.Vector3.new(5, 3, -5)
local state = {}
local cf, clip, elapsed = pose(state, post, nil, nil, 10)
assert(-cf.LookVector:Dot(post.LookVector) > 0.999, "mesh faces away from approach")
cf, clip, elapsed = pose(state, post, 2, right, 10.1)
assert(clip == 1 and math.abs(elapsed - 0.1) < 1e-5, "initial replication triggered sale")
local turn = -cf.LookVector:Dot(post.RightVector)
assert(turn > 0 and turn < 0.7, "turn should ease toward visitor")
assert((cf.Position - post.Position).Magnitude < 0.001 and cf.UpVector.Y > 0.999, "feet drift or pitch")
for _, offset in { { 5, 3, 5 }, { 25, 0, -5 } } do
	cf = pose(state, post, 2, post * rb.Vector3.new(table.unpack(offset)), state.last + 0.1)
	local angle = -cf.LookVector:Dot(post.RightVector)
	assert(angle < turn and angle > 0, "turned toward distant visitor or behind counter")
	turn = angle
end
for i, stock in { 1, 0, 4 } do
	local start = 10 + 3 * i
	for _, t in { 0, 0.3, 2.39 } do
		cf, clip, elapsed = pose(state, post, stock, right, start + t)
		assert(clip == 3 and math.abs(elapsed - t) < 1e-5, "missing or restarted stock reaction")
	end
	cf, clip, elapsed = pose(state, post, stock, right, start + 2.41)
	assert(clip == 1 and math.abs(elapsed - 0.01) < 1e-5, "reaction did not end on time")
end
print("PASS vendor orientation, grounded turns, initial stock, purchases, sellout and restock")
