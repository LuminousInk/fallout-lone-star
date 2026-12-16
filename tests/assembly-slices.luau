-- lune run tests/assembly-slices [current.rbxl] [previous.rbxl]
-- A fixed clock makes the maximum work per resume reproducible. Compare the
-- seven landmarks and their kit geometry, excluding separate streets and NPCs.
local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local args = require("@lune/process").args
local function modules(path)
	return path and rb.deserializePlace(fs.readFile(path)):GetService("ServerScriptService").Strawn
end
local current, previous = modules(args[1]), modules(args[2])
local env = table.clone(rb)
local function read(name, source)
	local code = if source then source[name].Source else fs.readFile("fresh/" .. name .. ".luau")
	return luau.load(code, { environment = env, debugName = name })()
end
local bible = luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = env })()
local slots = read("Slots", current)(bible)
local cfg = read("Plan", current)(slots)
local plan = read("DistrictPlan", current)
local slice = read("BuildSlice", current)
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local city = read("CityBlocks", current)(bank)
local function sample(x, z)
	return rb.Vector3.new(x, 42 + math.sin(x / 80) * 4 + math.cos(z / 60) * 2, z)
end
local ground = require("./helpers/job-ground")(bank, sample)
local function signal()
	local function bind()
		return { Disconnect = function() end }
	end
	return { Once = bind, Connect = bind }
end
rb.implementMethod("Model", "GetAttributeChangedSignal", signal)
rb.implementMethod("Folder", "GetAttributeChangedSignal", signal)
rb.implementMethod("Model", "GetPropertyChangedSignal", signal)
env.script = { Parent = { FreightSign = read("FreightSign", current) } }
env.require = function(m)
	return assert(m, "missing dependency")
end
local made = 0
env.Instance = {
	new = function(kind)
		local item = rb.Instance.new(kind)
		if item:IsA("BasePart") then
			made += 1
		end
		return item
	end,
}
local function frozen()
	return 0
end
env.os = { clock = frozen }
env.task = { wait = coroutine.yield }

-- An expensive operation must cut the slice short, even below the count limit.
local time, pauses = 0, 0
local api, release = slice(ground, function()
	pauses += 1
	time += 0.016
end, function()
	return time
end)
api.checkpoint()
time = 0.005
api.required(1, 1)
api.checkpoint()
assert(pauses == 1 and not ground.checkpoint, "deadline or global yield hook")
release()
assert(api.required == ground.required and api.put == ground.put and not api.checkpoint, "late job inherits waits")

local function build(site, name, entries, paced)
	local root = rb.Instance.new("Folder")
	local source = if paced then current else previous
	local builder, kit = read(name, source), read("DistrictKit", source)
	local court, lodging = read("MotorCourt", source), read("Lodging", source)
	local function motel(model, g, base, w, d, h, x)
		court(model, base, w, d, h, x, g.checkpoint)
		lodging(model, g, base, w, d, h, x)
	end
	local peak, attached, lastCount = 0, 0, 0
	made = 0
	local thread = coroutine.create(function()
		local g, finish = ground, nil
		if paced then
			g, finish = slice(ground, coroutine.yield, frozen)
		end
		local model = builder(root, g, site, entries)
		kit(model, g, site, entries, if paced then nil else coroutine.yield, motel)
		if finish then
			finish()
		end
	end)
	repeat
		local ok, err = coroutine.resume(thread)
		assert(ok, name .. " " .. tostring(err))
		local count = #root:GetDescendants()
		peak = math.max(made, peak)
		attached = math.max(attached, count - lastCount)
		made = 0
		lastCount = count
	until coroutine.status(thread) == "dead"
	return root, peak, attached
end
local total = 0
for i, name in { "SanSaba", "Wattz", "Webb", "Ordo", "Phantom", "Sinkhole", "Comanches" } do
	local site = slots[i + 1]
	local layout = read((if i == 1 then "Mission" else name) .. "Blocks", current)
	local entries = city.split(site, plan(layout, site, cfg.roads))
	local root, peak, attached = build(site, name, entries, true)
	local baseline, before, published = build(site, name, entries, false)
	local n = 0
	-- TrackDeck publishes after the shop, so compare each named tree independently.
	assert(#root:GetDescendants() == #baseline:GetDescendants(), name .. " instance count")
	for _, group in baseline:GetChildren() do
		local copy = root[group.Name]:GetDescendants()
		local reference = group:GetDescendants()
		assert(#copy == #reference, group.Name)
		for j, p in reference do
			local q = copy[j]
			assert(q.Name == p.Name and q.ClassName == p.ClassName, name .. " missing " .. p.Name)
			if p:IsA("BasePart") then
				assert(
					q.CFrame == p.CFrame and q.Size == p.Size and q.CanCollide == p.CanCollide,
					name .. " moved " .. p.Name
				)
				n += 1
			end
		end
	end
	assert(peak <= 96 and attached <= 160 and n > 200, name .. " oversized slice " .. peak .. "/" .. attached)
	print(
		string.format(
			"%s %d parts matched | created %d -> %d | attached %d -> %d",
			name,
			n,
			before,
			peak,
			published,
			attached
		)
	)
	total += n
	root:Destroy()
	baseline:Destroy()
end
print("PASS 7 district assemblies", total, "matching parts, bounded work and time checks")
