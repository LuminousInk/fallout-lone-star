-- Instantiate each production landmark with its stock models, then query the
-- same reply closures before and after a teammate advances the shared job.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local env = table.clone(rb)
local function load(name)
	return luau.load(fs.readFile(name .. ".luau"), { environment = env })()
end
local slots = require("../fresh/Slots")(load("src/shared/WorldBibleCatalog"))
local cfg = require("../fresh/Plan")(slots)
local noise = require("../strawn-world/WastelandNoise")
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local function sample(x, z)
	return rb.Vector3.new(x, noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height, z)
end
rb.implementMethod("Model", "PivotTo", function(self, cf)
	self.WorldPivot = cf
end)
rb.implementMethod("Model", "GetPivot", function(self)
	return self.WorldPivot
end)
-- GUI observers are inert here. Each field marker gets the real action and
-- the test enables the second one as its attribute listener would do.
local function signal()
	return {
		Once = function() end,
		Connect = function()
			return { Disconnect = function() end }
		end,
	}
end
rb.implementMethod("Model", "GetAttributeChangedSignal", signal)
rb.implementMethod("Model", "GetPropertyChangedSignal", signal)
rb.implementMethod("Folder", "GetAttributeChangedSignal", signal)
local jobsEnv = table.clone(rb)
jobsEnv.Instance = {
	new = function()
		return { Destroying = signal() }
	end,
}
local jobs = luau.load(fs.readFile("fresh/FieldJobs.luau"), { environment = jobsEnv })()
local kit = load("fresh/DistrictKit")
local replies = {}
local function talk(part, name, height, reply)
	assert(part:IsA("BasePart") and part.Parent.Name == "Scrapper" and height > 0, name)
	assert(not replies[part.Parent], "duplicate talk prompt")
	replies[part.Parent] = reply
end
env.require = function(module)
	return module
end
env.script = { Parent = { Talk = talk, FreightSign = load("fresh/FreightSign") } }
env.task = { wait = function() end }
local dispatch = load("fresh/DistrictTalk")
local cues = {
	mission = { "clinic past the well", "inside the west gate", "Three beds" },
	wattz = { "mail slot", "receiving", "Repairs" },
	webb = { "flight log", "broken bomber", "Hangar 3" },
	phantom = { "signal crate", "listening post", "Austin" },
	sinkhole = { "valet", "van west", "Bags" },
}
for n, name in { "SanSaba", "Wattz", "Webb", "Ordo", "Phantom", "Sinkhole", "Comanches" } do
	table.clear(replies)
	local site = slots[n + 1]
	local root = rb.Instance.new("Folder")
	local actors = {}
	local function put(parent, key, x, z, yaw, scale)
		local model = bank[key]:Clone()
		local cf = rb.CFrame.new(sample(x, z)) * rb.CFrame.Angles(0, math.rad(yaw), 0)
		model:PivotTo(cf)
		model.Parent = parent
		if key == "Scrapper" then
			table.insert(actors, model)
		end
		return model, cf, model:GetAttribute("Span") * scale
	end
	local g = { required = sample, put = put }
	local entries = require("../fresh/DistrictPlan")(
		load("fresh/" .. (if n == 1 then "Mission" else name) .. "Blocks"),
		site,
		cfg.roads
	)
	local zone = load("fresh/" .. name)(root, g, site, entries)
	kit(zone, g, site, entries)
	local actions = {}
	jobs(zone, site, function(model, _, _, callback)
		local key = { Parent = model:FindFirstChildWhichIsA("BasePart") }
		table.insert(actions, function(player)
			key.Enabled = true
			callback(player, key)
		end)
		return key
	end, function() end)
	local order = 0
	local pacts = require("../fresh/Pacts")
	local count = dispatch(root, zone, site.key, function(key)
		return pacts.standing(order, key)
	end)
	assert(count > 0 and count == #actors, name .. " registered " .. count .. " of " .. #actors .. " speakers")
	local function hear(cue)
		for _, actor in actors do
			assert(actor:IsDescendantOf(zone) and replies[actor], name .. " wrong speaker parent")
			local line = replies[actor]()
			assert(string.find(line, cue, 1, true), name .. " expected " .. cue .. ", heard " .. line)
		end
	end
	if site.key == "perdido" then
		root:SetAttribute("GovernorStage", "recover")
		hear("override")
		zone:SetAttribute("PumpWatchOffline", true)
		hear("governor crate")
		root:SetAttribute("GovernorStage", "deliver")
		hear("No. 6")
		root:SetAttribute("GovernorStage", "online")
		hear("sings")
	elseif site.key == "loop" then
		hear("ramp east")
		root:SetAttribute("LastExitBest", 25.49)
		hear("25.5 seconds")
	else
		assert(#actions == 2, "missing job " .. name)
		local expected = cues[site.key]
		hear(expected[1])
		actions[1]("host")
		hear(expected[2])
		actions[2]("guest")
		hear(expected[3])
	end
	local ally = { mission = 3, webb = 1, phantom = 2, wattz = 4, perdido = 5, loop = 6, sinkhole = 7 }
	local rival = { mission = 5, webb = 4, phantom = 6, wattz = 7, perdido = 3, loop = 2 }
	local speak = replies[actors[1]]
	local neutral = speak()
	order = ally[site.key]
	local allied = speak()
	assert(allied ~= neutral and #allied < 88, "missing allied response")
	order = rival[site.key] or 4
	if site.key == "sinkhole" then
		assert(speak() == neutral, "Wattz wrongly locked Sinkhole")
	else
		assert(speak() ~= neutral and speak() ~= allied, "rival ignored")
	end
	order = 0
	assert(speak() == neutral, "old pact survived restore")
	print("PASS", site.key, count, "speakers")
end
