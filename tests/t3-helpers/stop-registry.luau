-- Keep route tests on the actual server registrations, including deferred callbacks.
local fs, load = require("@lune/fs"), require("@lune/luau").load
return function(env, root, cfg, ground, bank)
	local function run(source)
		return load(source, { environment = env })()
	end
	env.root, env.cfg, env.ground = root, cfg, ground
	env.highways = table.clone(cfg.roads) -- Start.server.luau defines this before the stop definitions
	env.streets = require("../../fresh/CityBlocks")(bank)
	env.script = { Parent = setmetatable({}, {
		__index = function(_, name)
			return name
		end,
	}) }
	local modules = {}
	env.require = function(name)
		if not modules[name] then
			modules[name] = run(fs.readFile("fresh/" .. name .. ".luau"))
		end
		return modules[name]
	end
	local startup = fs.readFile("fresh/Start.server.luau")
	local definitions = assert(startup:match("(local copper = require.-)local rewardOre"), "stop definitions")
	local registry = assert(startup:match("(local stream = require.-)local dispatchers"), "stop registration")
	return run(definitions .. registry .. "return stops")
end
