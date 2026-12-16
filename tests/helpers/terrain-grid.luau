-- Interpolate the voxel writer's four-stud sample centers for offline route checks.
local V = require("@lune/roblox").Vector3.new
return function(noise, cfg)
	assert(#cfg.pads == 0, "road or building pads changed elevation")
	local tiles = {}
	local function sample(x, z)
		local a, b = math.floor(x / 128) * 128, math.floor(z / 128) * 128
		local k = a * 32768 + b
		if not tiles[k] then
			tiles[k] = noise.SampleChunkGrid(a, b, 32, 4, cfg.seed, cfg.craters, cfg.roads, {}, cfg.biomes)
		end
		local grid = tiles[k]
		local u, v = (x - a) / 4 + 0.5, (z - b) / 4 + 0.5
		local i, j = math.floor(u), math.floor(v)
		local r, s = u - i, v - j
		local w, t = grid.cols, grid.heights
		local cell = i * w + j + 1
		return V(
			x,
			(t[cell] * (1 - s) + t[cell + 1] * s) * (1 - r) + (t[cell + w] * (1 - s) + t[cell + w + 1] * s) * r,
			z
		)
	end
	return sample
end
