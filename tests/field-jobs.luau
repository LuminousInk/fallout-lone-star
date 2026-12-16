-- Assemble each real district and its stock models. Lune emulates only the pivot,
-- prompt dispatch and GUI lifecycle needed by this job test.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local route = require("../cab/Route")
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
local function put(parent, key, x, z, yaw, scale)
	local m = bank[key]:Clone()
	local cf = rb.CFrame.new(sample(x, z)) * rb.CFrame.Angles(0, math.rad(yaw), 0)
	m:PivotTo(cf)
	m.Parent = parent
	return m, cf, m:GetAttribute("Span") * scale
end
local kit = load("fresh/DistrictKit")
local sign = load("fresh/FreightSign")
env.require = function(id)
	assert(id == "sign", "unexpected require")
	return sign
end
env.script = { Parent = { FreightSign = "sign" } }
env.task = { wait = function() end }
local jobsEnv = table.clone(rb)
jobsEnv.Instance = {
	new = function()
		return { Destroying = { Once = function() end } }
	end,
}
local install = luau.load(fs.readFile("fresh/FieldJobs.luau"), { environment = jobsEnv })()
for i, name in { [2] = "SanSaba", [3] = "Wattz", [4] = "Webb", [6] = "Phantom", [7] = "Sinkhole" } do
	local site = slots[i]
	local entries = require("../fresh/DistrictPlan")(
		load("fresh/" .. (if i == 2 then "Mission" else name) .. "Blocks"),
		site,
		cfg.roads
	)
	local g = { required = sample, put = put }
	local model = load("fresh/" .. name)(rb.Instance.new("Folder"), g, site, entries)
	kit(model, g, site, entries)
	local listeners = {}
	local zone = {}
	function zone:GetDescendants()
		return model:GetDescendants()
	end
	function zone:SetAttribute(key, value)
		model:SetAttribute(key, value)
		for _, fn in listeners[key] or {} do
			fn()
		end
	end
	function zone:GetAttributeChangedSignal(key)
		listeners[key] = listeners[key] or {}
		return {
			Connect = function(_, fn)
				table.insert(listeners[key], fn)
				return { Disconnect = function() end }
			end,
		}
	end
	local keys, actions = {}, {}
	local function prompt(obj, title, action, fn, radius)
		local part = obj:FindFirstChildWhichIsA("BasePart")
		assert(part and #action > 0 and radius == 12, title .. " prompt")
		local key = { Parent = part }
		table.insert(keys, key)
		table.insert(actions, function(player)
			fn(player, key)
		end)
		return key
	end
	local reward = 0
	local survey = rb.Instance.new("StringValue")
	install(zone, site, prompt, function(n)
		reward += n
	end, survey)
	local first = assert(survey:GetAttribute("Job_" .. site.key), "first waypoint")
	assert(#keys == 2 and keys[1].Enabled and not keys[2].Enabled, name .. " missing first step")
	assert(keys[1].RequiresLineOfSight and keys[2].RequiresLineOfSight, "line of sight")
	actions[2]("guest")
	assert(reward == 0 and model:GetAttribute("FieldStep") == 1, "out of order")
	actions[1]("host")
	actions[1]("guest")
	assert(assert(survey:GetAttribute("Job_" .. site.key), "second waypoint") ~= first, "stale waypoint")
	local destination = route.job(survey, first, site)
	assert(destination and destination == survey:GetAttribute("Job_" .. site.key), "unstreamed objective")
	assert(not route.job(survey, rb.Vector3.zero, site), "premature job guidance")
	assert(reward == 0 and not keys[1].Enabled and keys[2].Enabled, "handoff")
	actions[2]("guest")
	actions[2]("host")
	assert(reward == 8 and not keys[2].Enabled and model:GetAttribute("FieldStep") == 3, "duplicate payout")
	assert(not route.job(survey, first, site) and survey:GetAttribute("Job_" .. site.key) == nil, "job still pinned")
	keys[2].Enabled = true
	actions[2]("stale")
	assert(reward == 8, "repeat via stale prompt")
	print("PASS", name, "shared steps and single payout")
	model:Destroy()
end
