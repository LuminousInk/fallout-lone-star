-- Match the ungraded 16-stud surface used by the place builder.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local bible =
	require("@lune/luau").load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
local cfg = require("../fresh/Plan")(require("../fresh/Slots")(bible))
local noise = require("../strawn-world/WastelandNoise")
local function height(x, z)
	return noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height
end
return function(p)
	local cf = p.CFrame
	local center = cf.Position + cf.UpVector * 0.62
	local offset = cf.LookVector * ((p.Size.Z - 0.36) / 2)
	assert(p:GetAttribute("TrackSpan"), "Missing terrain binding")
	for _, v in { center - offset, center + offset } do
		local x = math.round(v.X / 16) * 16
		local z = math.floor(v.Z / 16) * 16
		local t = (v.Z - z) / 16
		local y = height(x, z) * (1 - t) + height(x, z + 16) * t + 0.56
		assert(math.abs(y - v.Y) < 0.01, "Span separated from ground at " .. tostring(v))
	end
end
