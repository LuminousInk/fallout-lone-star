local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local trail = require("@lune/luau").load(fs.readFile("cab/CacheTrail.luau"), { environment = table.clone(rb) })()
local v = rb.Vector3.new
local center = v(100, 9, -15)
assert(not trail.find(center, 4, function()
	return nil
end), "missing ground")
local path = trail.find(center, 4, function(p)
	if p.X > 107 then
		return p + v(0, 6, 0)
	end
	return v(p.X, 9 + (p.Z + 15) / 5, p.Z)
end)
assert(path and #path == 15 and path[15].Z > 2, "failed to turn away from ledge")
local r = { path = path, distance = 10, flee = false }
local pose, clip, gone = trail.step(r, 0.1, false)
assert(clip == 2 and not gone and r.distance < 10 and pose.LookVector.Z > 0.9, "nose toward cache")
for _ = 1, 50 do
	pose, clip, gone = trail.step(r, 0.1, false)
end
assert(clip == 1 and (pose.Position - path[1]).Magnitude < 0.001, "foraging")
pose, clip, gone = trail.step(r, 0.1, true)
assert(clip == 3 and not gone and pose.LookVector.Z < -0.9, "instant retreat")
for _ = 1, 15 do
	pose, clip, gone = trail.step(r, 0.1, false)
end
assert(gone and (pose.Position - path[15]).Magnitude < 0.001, "retreat must finish even if player leaves")
print("PASS cache trail missing ground, ledge avoidance, approach, forage and retreat")
