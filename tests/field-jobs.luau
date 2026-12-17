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
-- Model observers installed during construction and the FieldJobs wrapper
-- must receive the same transition. One district is alive at a time.
local listeners = {}
rb.implementMethod("Model", "GetAttributeChangedSignal", function(_, key)
	local bucket = listeners[key] or {}
	listeners[key] = bucket
	local function subscribe(fn, once)
		local connection = {}
		function connection:Disconnect()
			bucket[self] = nil
		end
		bucket[connection] = function()
			if once then
				connection:Disconnect()
			end
			fn()
		end
		return connection
	end
	return {
		Connect = function(_, fn)
			return subscribe(fn, false)
		end,
		Once = function(_, fn)
			return subscribe(fn, true)
		end,
	}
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
-- Route the events through the server's actual proximity handler. Keep the
-- departed player and character objects alive to exercise queued callbacks.
local jobsEnv = table.clone(rb)
local players = {}
jobsEnv.Players = players
local billboards, captions = {}, {}
local function actor()
	local char = { Parent = {}, Health = 100 }
	function char:GetPivot()
		return rb.CFrame.new(self.Position)
	end
	function char:FindFirstChildOfClass(class)
		assert(class == "Humanoid", class)
		return self
	end
	return { Parent = players, Character = char }
end
jobsEnv.Instance = {
	new = function(kind)
		if kind == "ProximityPrompt" then
			return { Triggered = {
				Connect = function(self, fn)
					self.fire = fn
				end,
			} }
		end
		local item = { Destroying = { Once = function() end } }
		if kind == "BillboardGui" then
			table.insert(billboards, item)
		elseif kind == "TextLabel" then
			table.insert(captions, item)
		end
		return item
	end,
}
local source =
	assert(fs.readFile("fresh/Loop.luau"):match("local function prompt%(model,.-\n\tend\n"), "missing server prompt")
jobsEnv.byModel = {} -- Loop.luau keeps this beside prompt()
jobsEnv.fall = { over = function() return false end }
local bind = luau.load(source .. "\nreturn prompt", { environment = jobsEnv })()
local install = luau.load(fs.readFile("fresh/FieldJobs.luau"), { environment = jobsEnv })()
local function run(i, name, saved, delayed, initialPlan)
	local site = slots[i]
	local entries = require("../fresh/DistrictPlan")(
		load("fresh/" .. (if i == 2 then "Mission" else name) .. "Blocks"),
		site,
		cfg.roads
	)
	local g = { required = sample, put = put }
	table.clear(listeners)
	table.clear(billboards)
	table.clear(captions)
	local model = load("fresh/" .. name)(rb.Instance.new("Folder"), g, site, entries)
	kit(model, g, site, entries)
	local zone = {}
	local changes = 0
	local planKey = ({ [3] = "WattzPlan", [4] = "WebbPlan", [6] = "PhantomPlan", [7] = "SinkholePlan" })[i]
	local countKey = if i == 3 then "WattzOrders" elseif i == 4 then "WebbWaiting" else nil
	local expectedCount
	function zone:GetDescendants()
		return model:GetDescendants()
	end
	function zone:SetAttribute(key, value)
		changes += 1
		if key == planKey and countKey then
			assert(model:GetAttribute(countKey) == expectedCount, "count came after plan")
		end
		model:SetAttribute(key, value)
		for _, fn in listeners[key] or {} do
			fn()
		end
	end
	function zone:GetAttributeChangedSignal(key)
		return model:GetAttributeChangedSignal(key)
	end
	local keys, actions = {}, {}
	local host, guest = actor(), actor()
	local function prompt(obj, title, action, fn, radius)
		local part = obj:FindFirstChildWhichIsA("BasePart")
		assert(part and #action > 0 and radius == 12, title .. " prompt")
		local key = bind(obj, title, action, fn, radius)
		assert(key.Parent == part and key.MaxActivationDistance == radius, "wrong prompt attachment")
		part.Position = obj:GetPivot() * part.CFrame.Position
		table.insert(keys, key)
		table.insert(actions, function(player)
			player.Character.Position = part.Position
			key.Triggered.fire(player)
		end)
		return key
	end
	local reward, starts = 0, 0
	local restore, dressings, choose
	local commerce = {}
	function commerce.bindJob(key, apply)
		assert(key == site.key and #keys == 2 and not restore, "job bound incorrectly")
		restore = apply
		if saved > 1 and not delayed then
			apply(saved)
		end
	end
	function commerce.bindDressings(callback)
		assert(site.key == "mission" and restore and not dressings, "wrong order or district for dressings")
		dressings = callback
		if not delayed then
			callback(initialPlan or 0)
		end
	end
	local function bindDecision(key, callback, initialCount)
		assert(site.key == key and restore and not choose, "wrong order or district for " .. key)
		choose = function(plan, remaining)
			expectedCount = remaining
			if countKey then
				callback(plan, remaining)
			else
				callback(plan)
			end
		end
		if not delayed then
			choose(initialPlan or 0, initialCount)
		end
	end
	function commerce.bindWattz(callback)
		bindDecision("wattz", callback, if initialPlan == 2 then 3 else 0)
	end
	function commerce.bindWebb(callback)
		bindDecision("webb", callback, if initialPlan == 1 then 2 else 0)
	end
	function commerce.bindPhantom(callback)
		bindDecision("phantom", callback, nil)
	end
	function commerce.bindSinkhole(callback)
		bindDecision("sinkhole", callback, nil)
	end
	function commerce.beginJob(key)
		assert(key == site.key and model:GetAttribute("FieldStep") == 2, "wrong job started")
		starts += 1
		restore(2)
	end
	local survey = rb.Instance.new("StringValue")
	install(zone, site, prompt, function(n)
		reward += n
	end, survey, if saved then commerce else nil)
	local function order(text)
		if site.key ~= "wattz" then
			return
		end
		local count = 0
		for _, label in model:GetDescendants() do
			if label.Name == "OrderStatus" then
				assert(label.Text:find(text, 1, true), "stale order board")
				count += 1
			end
		end
		assert(count == 2, "missing counter or dock order board")
		local open = text == "DISPATCHED"
		local shutter = model["Repair shutter"]
		local gap = model["Repair header"].CFrame.Position.Y - shutter.CFrame.Position.Y
		assert((shutter.Size.Y < 1 and gap < 2.5) == open, "shutter out of sync")
		assert(model:FindFirstChild("Repair light", true).Enabled == open, "repair light out of sync")
		local title = model["Repair header"].Enamel.TextLabel.Text
		assert(title == (if open then "REPAIRS   /   OPEN" else "WAITING FOR PARTS"), "repair status")
	end
	local function checkRestore(stage)
		local before = changes
		restore(stage)
		restore(2)
		assert(changes == before and model:GetAttribute("FieldStep") == stage, "replayed saved transition")
		for step = 1, 2 do
			local pending = step == 2
				and stage == 3
				and (model:GetAttribute("DressingPlan") == 0 or (planKey ~= nil and model:GetAttribute(planKey) == 0))
			assert(
				keys[step].Enabled == (step == stage) and billboards[step].Enabled == (step == stage or pending),
				"wrong cue"
			)
			if step < stage then
				-- Simulate a trigger already accepted before the restore.
				keys[step].Enabled = true
				actions[step](guest)
				keys[step].Enabled = false
			end
		end
		assert(reward == 0 and starts == 0 and changes == before, "restore or queued prompt advanced job")
		local cue
		if site.key == "webb" then
			cue = if stage == 2 then "SEARCH   /   W 19 WEST" else "W 19 TAPE   /   H3 EAST"
		elseif site.key == "phantom" then
			cue = if stage == 2 then "02 BIG EAR   E" else "ARCHIVE   E"
		end
		if cue then
			for _, label in model:GetDescendants() do
				if label:IsA("TextLabel") and label.Text:find(cue, 1, true) then
					return
				end
			end
			error("missing restored direction " .. cue)
		end
	end
	if delayed then
		assert(keys[1].Enabled and not keys[2].Enabled, "premature restore")
		restore(2)
		checkRestore(2)
		restore(3)
		checkRestore(3)
	elseif saved and saved > 1 then
		checkRestore(saved)
		if saved == 2 then
			order("PICK UP AT DOCK 03")
			assert(route.priority(slots, survey, 0, rb.Vector3.zero) == site, "resume missing")
			assert(survey:GetAttribute("Job_" .. site.key) == keys[2].Parent.Parent:GetPivot().Position, "wrong GPS")
			actions[2](guest)
			actions[2](host)
			assert(reward == 8 and starts == 0, "restored handoff payout")
		end
	else
		order("INVOICE AT DOCK 01")
		local first = assert(survey:GetAttribute("Job_" .. site.key), "first waypoint")
		assert(not route.priority(slots, survey, 0, first), "unstarted job offered for resumption")
		assert(#keys == 2 and keys[1].Enabled and not keys[2].Enabled, name .. " missing first step")
		assert(not keys[1].RequiresLineOfSight and not keys[2].RequiresLineOfSight, "decorative occlusion")
		actions[2](guest)
		assert(reward == 0 and model:GetAttribute("FieldStep") == 1, "out of order")
		actions[1](host)
		assert(not keys[1].Enabled and keys[2].Enabled, "stale concurrent pickup")
		actions[1](guest)
		assert(starts == (if saved then 1 else 0), "pickup save count")
		assert(assert(survey:GetAttribute("Job_" .. site.key), "second waypoint") ~= first, "stale waypoint")
		order("PICK UP AT DOCK 03")
		if site.key == "sinkhole" then
			assert(model["North fares"].Paint.TextLabel.Text:find("VAN AT VALET"), "late crew sent back to the keys")
		end
		if site.key == "mission" then
			assert(
				model["Mercy band"].Transparency == 1 and not model:FindFirstChild("Clean dressings"),
				"premature ward stock"
			)
		end
		local destination = route.job(survey, first, site)
		assert(destination and destination == survey:GetAttribute("Job_" .. site.key), "unstreamed objective")
		assert(not route.job(survey, rb.Vector3.zero, site), "premature job guidance")
		assert(reward == 0 and not keys[1].Enabled and keys[2].Enabled, "handoff")
		host.Parent = nil
		actions[2](host)
		assert(reward == 0 and model:GetAttribute("FieldStep") == 2 and keys[2].Enabled, "former player advanced job")
		assert(route.job(survey, first, site) == destination, "disconnect erased the handoff")
		local urgent, alert = route.priority(slots, survey, 3, first, site)
		assert(urgent == slots[1] and alert == "DEFEND BONEYARD  /  3", "missed the siege")
		local arrived = rb.Vector3.zero
		assert(route.priority(slots, survey, 1, arrived) == slots[1], "late join missed last attacker")
		local resume, caption = route.priority(slots, survey, 0, arrived)
		assert(resume == site and caption:find("RESUME", 1, true), "lost unfinished job after wave")
		assert(route.job(survey, first, resume) == destination, "detour reset step two")
		actions[2](guest)
		actions[2](actor())
		assert(not route.priority(slots, survey, 0, arrived), "completed job stayed on map")
		assert(reward == 8 and not keys[2].Enabled and model:GetAttribute("FieldStep") == 3, "duplicate payout")
		assert(
			not route.job(survey, first, site) and survey:GetAttribute("Job_" .. site.key) == nil,
			"job still pinned"
		)
		keys[2].Enabled = true
		actions[2](guest)
		assert(reward == 8, "repeat via stale prompt")
	end
	assert(model:GetAttribute("FieldStep") == 3 and not survey:GetAttribute("Job_" .. site.key), "completion GPS")
	assert(not route.priority(slots, survey, 0, rb.Vector3.zero), "completed job offered for resume")
	if not initialPlan or site.key ~= "wattz" then
		order("DISPATCHED")
	end
	if planKey then
		if saved then
			assert(choose and #billboards == 2 and #keys == 2, "missing or extra district interaction")
			if delayed then
				assert(not billboards[2].Enabled, "requested plan before load")
				choose(0, 0)
			end
			assert(billboards[2].Enabled == ((initialPlan or 0) == 0), "initial district cue")
			assert(
				model:GetAttribute(planKey) == (initialPlan or 0)
					and (not countKey or model:GetAttribute(countKey) == expectedCount),
				"initial district state"
			)
			local total = reward
			local states = if i == 3
				then { { 2, 3 }, { 2, 2 }, { 2, 1 }, { 2, 0 }, { 1, 0 }, { 0, 0 }, { 2, 2 }, { 0, 0 } }
				elseif i == 4 then { { 1, 2 }, { 1, 1 }, { 1, 0 }, { 2, 0 }, { 0, 0 }, { 1, 2 }, { 0, 0 } }
				else { { 1 }, { 2 }, { 0 }, { 2 }, { 1 }, { 0 } }
			for _, state in states do
				local plan, left = table.unpack(state)
				choose(plan, left)
				local before = changes
				choose(plan, left)
				assert(
					changes == before
						and model:GetAttribute(planKey) == plan
						and (not countKey or model:GetAttribute(countKey) == left),
					"district state replayed or lost"
				)
				assert(not keys[2].Enabled and billboards[2].Enabled == (plan == 0), "wrong district cue")
				if plan == 0 then
					assert(
						billboards[2].Adornee == keys[2].Parent
							and billboards[2].MaxDistance == 48
							and captions[2].Text:find("Strawn ledger / Allies", 1, true),
						"missing decision directions"
					)
				end
				if not countKey then
					assert(
						not model:GetAttribute("WattzOrders") and not model:GetAttribute("WebbWaiting"),
						"unexpected district counter"
					)
					if plan == 0 then
						local title = if i == 6
							then "Caravan relay or siege warning"
							else "Water contract or open cistern"
						assert(captions[2].Text:find(title, 1, true), "wrong decision title")
					end
				end
				actions[2](guest)
				assert(reward == total and model:GetAttribute("FieldStep") == 3, "order replayed payout")
			end
		else
			assert(not billboards[2].Enabled and not model:GetAttribute(planKey), "unavailable district decision")
		end
	end
	if site.key == "sinkhole" then
		assert(model["North fares"].Paint.TextLabel.Text:find("VAULT 39"), "stale valet directions after return")
	end
	if site.key == "mission" then
		local stock = 0
		for _, obj in model:GetChildren() do
			if obj.Name == "Clean dressings" then
				stock += 1
			end
		end
		assert(stock == 4, "missing or duplicate Mercy Run delivery")
		if saved then
			assert(dressings and #billboards == 2 and #keys == 2, "missing binding or extra interaction")
			local total = reward
			if delayed then
				assert(not billboards[2].Enabled, "choice requested before ledger ready")
				dressings(0)
			end
			assert(billboards[2].Enabled == ((initialPlan or 0) == 0), "wrong initial dressing plan")
			for _, plan in { 1, 2, 0, 2, 0 } do
				dressings(plan)
				local before = changes
				dressings(plan)
				assert(changes == before and model:GetAttribute("DressingPlan") == plan, "plan replayed or lost")
				assert(not keys[2].Enabled and billboards[2].Enabled == (plan == 0), "stale delivery interaction")
				if plan == 0 then
					assert(
						billboards[2].MaxDistance == 48 and captions[2].Text:find("Strawn ledger / Allies", 1, true),
						"missing ledger directions"
					)
				end
				actions[2](guest)
				assert(reward == total and model:GetAttribute("FieldStep") == 3, "plan replayed reward")
			end
		else
			assert(
				not billboards[2].Enabled and not model:GetAttribute("DressingPlan"),
				"missing ledger created a choice"
			)
		end
	end
	model:Destroy()
end
for i, name in { [2] = "SanSaba", [3] = "Wattz", [4] = "Webb", [6] = "Phantom", [7] = "Sinkhole" } do
	run(i, name)
	for stage = 1, 3 do
		run(i, name, stage)
	end
	run(i, name, 3, true)
	run(i, name, 3, false, if i == 4 then 1 else 2)
	print("PASS", name, "disconnect, handoff, reload and single payout")
end
