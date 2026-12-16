-- Each stop reuses existing, grounded salvage. Any crew member can finish
-- a job started by another.
local jobs = {
	mission = { "Mercy Run", { "Crate", -116, 66, "Collect dressings" }, { "Crate", 210, -341, "Restock the convent" } },
	wattz = { "Back Order", { "Mail", 69, -20, "Check the invoice" }, { "Crate", 135, -20, "Recover the shipment" } },
	webb = {
		"Ground Crew",
		{ "Crate", -43, -43, "Read the flight log" },
		{ "Crate", -865, -202, "Recover W 19 recorder" },
	},
	phantom = { "Dead Air", { "Crate", -240, 17, "Trace the signal" }, { "Crate", 449, -190, "Retrieve radio parts" } },
	sinkhole = { "Last Fare", { "Crate", 98, -53, "Find the keys" }, { "Van", -122, 118, "Recover the luggage" } },
}
local function find(zone, site, spec)
	local nearest, limit = nil, 6 ^ 2
	for _, obj in zone:GetDescendants() do
		if obj:IsA("Model") and obj.Name == spec[1] then
			local pos = obj:GetPivot().Position
			local d = (pos.X - site.x - spec[2]) ^ 2 + (pos.Z - site.z - spec[3]) ^ 2
			if d < limit then
				nearest, limit = obj, d
			end
		end
	end
	return nearest
end
return function(zone, site, prompt, grant, survey, commerce)
	local job = jobs[site.key]
	if not job then
		return
	end
	local a, b = find(zone, site, job[2]), find(zone, site, job[3])
	if not a or not b then
		warn("Missing field job location", site.key)
		return
	end
	local stage = 1
	local decision, orders
	local cues = {}
	local function pointTo(model)
		if survey then
			survey:SetAttribute("Job_" .. site.key, if model then model:GetPivot().Position else nil)
			-- A loaded district offers step one even if nobody accepted it.
			-- Only a collected first item counts as unfinished crew work.
			survey:SetAttribute("InProgress_" .. site.key, if stage == 2 then job[1] else nil)
		end
	end
	-- A late save may skip straight to completion or echo a local action.
	local function apply(saved)
		if saved <= stage then
			return
		end
		stage = saved
		for _, refresh in cues do
			refresh()
		end
		pointTo(if stage == 2 then b else nil)
		zone:SetAttribute("FieldStep", stage)
	end
	pointTo(a)
	local function mark(model, step)
		local spec = job[step + 1]
		local key = prompt(model, job[1], spec[4], function(_, active)
			if stage ~= step or not active.Enabled then
				return
			end
			active.Enabled = false
			apply(step + 1)
			if step == 2 then
				grant(8)
			elseif commerce then
				commerce.beginJob(site.key)
			end
		end, 12)
		key.RequiresLineOfSight = false
		local gui = Instance.new("BillboardGui")
		gui.Name = "Field job"
		gui.Size = UDim2.fromOffset(240, 48)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 6, 0)
		gui.AlwaysOnTop = true
		gui.Adornee = key.Parent
		gui.MaxDistance = if step == 1 then 340 else 1150
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 0.32
		label.BackgroundColor3 = Color3.fromRGB(31, 35, 31)
		label.Font = Enum.Font.GothamMedium
		label.TextSize = 14
		label.TextColor3 = Color3.fromRGB(255, 221, 151)
		label.Text = job[1] .. "   " .. step .. "/2\n" .. spec[4] .. (if step == 2 then "  +8 scrap" else "")
		label.Parent = gui
		gui.Parent = key.Parent
		local function refresh()
			-- Keep the completed job closed. Its delivery board becomes a
			-- local direction only until the crew decides where the shipment goes.
			local pending = step == 2 and stage == 3 and decision == 0
			key.Enabled = stage == step
			gui.Enabled = key.Enabled or pending
			if pending then
				gui.MaxDistance = 48
				local title = if site.key == "wattz" then "Production line or freight" else "Allocate dressings"
				label.Text = title .. "\nStrawn ledger / Allies"
			end
		end
		refresh()
		cues[step] = refresh
	end
	zone:SetAttribute("FieldStep", stage)
	mark(a, 1)
	mark(b, 2)
	if commerce then
		commerce.bindJob(site.key, apply)
		local function decide(attribute, plan)
			if decision ~= plan then
				decision = plan
				zone:SetAttribute(attribute, plan)
				cues[2]()
			end
		end
		if site.key == "mission" and commerce.bindDressings then
			commerce.bindDressings(function(plan)
				decide("DressingPlan", plan)
			end)
		elseif site.key == "wattz" and commerce.bindWattz then
			commerce.bindWattz(function(plan, remaining)
				-- Stock changes on delivery even while the plan stays the same.
				if orders ~= remaining then
					orders = remaining
					zone:SetAttribute("WattzOrders", remaining)
				end
				decide("WattzPlan", plan)
			end)
		end
	end
end
