--!nonstrict
-- The depot's existing shed and water supply serve the first three residents.
-- The new cabins face west onto the shoulder of the south road.
local Pacts = require(script.Parent.Pacts)
local rgb = Color3.fromRGB
-- Scrappers face local +Z. Guards look down the road, drivers toward the buggy.
local leadDriver = { -32, 109, 75 }
local workshopSkins = { "PorterStock", "PressStock", "BenchStock", "StoresStock" }
local roles = {
	{
		field = "militia",
		ledger = "crewMilitia",
		name = "Militia",
		color = rgb(136, 72, 51),
		posts = { { 20, 92, -25 }, { -53, 98, 13 }, { 21, 113, -33 }, { -75, 96, -54 } },
	},
	{
		field = "workers",
		ledger = "crewWorkers",
		name = "Workshop",
		color = rgb(186, 142, 71),
		posts = { { -35, 84, -12 }, { -46, 88, 27 }, { -54, 87, 77 }, { -33, 95, 152 } },
	},
	{
		field = "drivers",
		ledger = "crewDrivers",
		name = "Driver",
		color = rgb(75, 129, 136),
		posts = { leadDriver, { -32, 116, 128 }, { -36, 112, 48 }, { -33, 121, 146 } },
	},
}
-- The visiting buyer faces east across the ledger. Keep the road side free.
local buyerPost = { -47, 74, 90 }
-- One representative at the desk, with the shared recovery count and timer.
local recoveryPost = { -42, 80, 165 }
-- Stand in line with the east maintenance pillar, clear of both lift lanes.
local mechanicPost = { -203, -51, 180 }
local kits = { [0] = "Stock", [1] = "Engine", [2] = "Hauler", [3] = "Suspension" }
local medicPost = { -38, 79, -76 }
local stations = {
	{ post = { -41, 88.35, 0 }, name = "Sorting", stage = "Sorting", key = "NewsRack", scale = 0.77 },
	{ post = { -38, 83, -12 }, name = "Press", stage = "Processing", key = "Meter", scale = 1 },
	{ post = { -31, 77, 0 }, name = "Packing", stage = "Packing", key = "Crate", scale = 0.81 },
}
local output = { -32.55, 80.25, 0 }
-- Approaches to the rack, press and packing table, in walking order.
local aisle = {
	{ -37.55, 86.1, -57 }, { -35.2, 85.55, -132 }, { -35.2, 77.15, 92 },
}
local stops = { Sorting = 1, Processing = 2, Packing = 3 }
-- Stagger the two flight lanes south of the lamp and the porter aisle.
local airStops = {}
for _, station in stations do
	airStops[station.stage] = {
		CFrame.new(station.post[1] + 1, 0, station.post[2] + 3) * CFrame.Angles(0, math.rad(155), 0),
		CFrame.new(station.post[1] - 5, 0, station.post[2] + 5) * CFrame.Angles(0, math.rad(218), 0),
	}
end
local robots = { { -48, 97, 135 }, { -58, 98, 214 } }
-- Order is SPECIAL, independent of the geographical slot order.
local supplies = {
	{ "Webb rescue", "Cargo", 0.59 },
	{ "Phantom rangers", "FireDrum", 0.82 },
	{ "San Saba", "Crate", 0.82 },
	{ "Wattz", "Meter", 1.25 },
	{ "Ordo", "OilBarrel", 0.72 },
	{ "Comanche", "Tire", 0.72 },
	{ "Sinkhole", "Drum", 0.96 },
}
local deliveries = { { -54, 73, 90 }, { -62, 73, 92 }, { -62, 81, 14 }, { -55, 80, 0 } }

-- Keep the loading lane and player approaches clear, even at four pacts.
local watch = { { -70, 87, 57 }, { -38, 105, 29 }, { -58, 117, -35 }, { -26, 99, -21 } }
-- Beside the attendant, never on the approach side of a guard post.
-- The fixture shares its post's lifetime, including during host restore.
local fixtures = {
	{ "OilBarrel", 0.85 },
	{ "StreetSignal", 0.69 },
	{ "Crate", 0.96 },
	{ "NewsRack", 1 },
	{ "Valve", 1.85 },
	{ "Tire", 0.64 },
	{ "Cistern", 0.55 },
}
local livery = {
	rgb(149, 59, 42),
	rgb(85, 104, 76),
	rgb(185, 165, 129),
	rgb(94, 135, 145),
	rgb(93, 85, 79),
	rgb(182, 123, 42),
	rgb(111, 91, 131),
}
local turretPost, reliefPost = { -18, 99, 0 }, { -74, 81, 85 }

local function tag(model, text, height, width)
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromOffset(width or 144, 20)
	board.MaxDistance = 19
	board.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = rgb(40, 35, 29)
	label.BackgroundTransparency = 0.22
	label.Font = Enum.Font.GothamMedium
	label.TextColor3 = rgb(255, 226, 166)
	label.TextSize = 13
	label.Text = text
	label.Parent = board
	board.Parent = model:FindFirstChild("UpperTorso") or model:FindFirstChildWhichIsA("BasePart")
	return label
end

-- Keep the pelvis fixed on the server. Clients animate all fourteen links.
local function rig(model, basis, role, seed)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local function attach(parent, child, fraction)
		local a, b = model[parent], model[child]
		local pivot = basis.Rotation + b.CFrame.Position + basis.UpVector * b.Size.Y * fraction
		local motor = Instance.new("Motor6D")
		motor.Name = child .. "Post"
		motor.Part0, motor.Part1 = a, b
		motor.C0, motor.C1 = a.CFrame:ToObjectSpace(pivot), b.CFrame:ToObjectSpace(pivot)
		motor.Parent = b
		b.Anchored = false
	end
	attach("LowerTorso", "UpperTorso", -0.45)
	attach("UpperTorso", "Head", -0.39)
	for _, side in { "Left", "Right" } do
		attach("LowerTorso", side .. "UpperLeg", 0.39)
		attach(side .. "UpperLeg", side .. "LowerLeg", 0.42)
		attach(side .. "LowerLeg", side .. "Foot", 0.35)
		attach("UpperTorso", side .. "UpperArm", 0.39)
		attach(side .. "UpperArm", side .. "LowerArm", 0.41)
		attach(side .. "LowerArm", side .. "Hand", 0.36)
	end
	model:SetAttribute("PostBasis", basis)
	model:SetAttribute("PostRole", role)
	model:SetAttribute("PostSeed", seed)
	model:AddTag("CampCrew")
end

-- Append only. STR15 stores one-based positions in this list.
local names = {
	"Marisol", "Dalton", "Imani", "Teodoro", "Wren", "Cyrus",
	"Lucinda", "Amos", "Pilar", "Ellis", "Nadine", "Tobias",
}

local function roster(active)
	local posts, free, patients, counts = {}, {}, {}, {}
	local population = 0
	local function reset()
		table.clear(posts)
		table.clear(free)
		table.clear(patients)
		table.clear(counts)
		population = 0
	end

	local function release(post, resident, now)
		local slot = active[post]
		if slot then
			resident.origin = slot.Scrapper:GetAttribute("PostBasis").Position
			resident.time = now
			resident.lastWalk = slot.Scrapper:GetAttribute("WalkStart")
		end
		table.insert(free, resident)
	end

	local function assign(town, now)
		if population > town.population then
			reset()
		end
		-- Put new arrivals behind the last person released at the desk.
		for i = population + 1, town.population do
			local id = i
			if population == 0 and (town.roster or 0) ~= 0 then
				id = math.floor(town.roster / 16 ^ (town.population - i)) % 16
			end
			table.insert(free, 1, { id = id, name = names[id] })
		end
		population = town.population
		local available = math.max(0, population - town.injured)
		-- Vacate every source first. A driver can transfer to an earlier role.
		for _, role in roles do
			local count = math.clamp(town[role.field], 0, math.min(#role.posts, available))
			available -= count
			for i = counts[role] or 0, count + 1, -1 do
				local post = role.posts[i]
				release(post, posts[post], now)
				posts[post] = nil
			end
			counts[role] = count
		end
		while #patients < town.injured do
			local resident = table.remove(free)
			resident.origin = nil
			table.insert(patients, resident)
		end
		while #patients > town.injured do
			local resident = table.remove(patients, 1)
			-- Keep the visible patient's starting point even if another player
			-- assigns the job later. Only one resident occupied the bedside.
			if resident == posts[recoveryPost] then
				release(recoveryPost, resident, now)
			else
				table.insert(free, resident)
			end
		end
		posts[recoveryPost] = patients[1]
		for _, role in roles do
			for i = 1, counts[role] do
				local post = role.posts[i]
				if not posts[post] then
					posts[post] = table.remove(free)
				end
			end
		end
	end
	local function snapshot(town)
		-- A siege win can auto-save before the next display refresh.
		assign(town, workspace:GetServerTimeNow())
		local order, index, changed = 0, 0, false
		local function append(resident)
			index += 1
			order = order * 16 + resident.id
			changed = changed or resident.id ~= index
		end
		-- Restore consumes this order from the top of the free stack.
		for _, resident in patients do
			append(resident)
		end
		for _, role in roles do
			for i = 1, counts[role] do
				append(posts[role.posts[i]])
			end
		end
		for i = #free, 1, -1 do
			append(free[i])
		end
		return if changed then order else 0
	end
	-- Names follow post order, including drivers away on the highway.
	-- The free list is a stack, while treatment takes the oldest injury.
	local function publish(set)
		for _, role in roles do
			local assigned = {}
			for i = 1, counts[role] do
				assigned[i] = posts[role.posts[i]].name
			end
			set(role.ledger, table.concat(assigned, ", "))
		end
		set("crewFree", free[#free] and free[#free].name or "")
		set("crewPatient", patients[1] and patients[1].name or "")
	end
	return posts, assign, reset, snapshot, publish
end

return function(root, g, sites, layout, register)
	local camp = Instance.new("Folder")
	camp.Name = "Workforce"
	camp.Parent = root
	local active, labels = {}, {}
	local approaches = {}
	for i, point in aisle do
		local floor = g.required(point[1], point[2])
		approaches[i] = CFrame.new(floor) * CFrame.Angles(0, math.rad(point[3]), 0)
	end
	local residents, assign, resetRoster, snapshot, publish = roster(active)
	local lineEpoch = 0
	local now = 0
	local awayLead
	-- Each post owns its contents, including any separate Ground.put footing.
	local function set(post, name, key, scale, mode, color, caption, watchIndex, buyerIndex)
		local resident = residents[post]
		local old = active[post]
		if old then
			if old.Name == name then
				if resident and old.Scrapper:GetAttribute("ResidentName") ~= resident.name then
					old.Scrapper:SetAttribute("ResidentName", resident.name)
				end
				local label = labels[post]
				if label and caption and label.Text ~= caption then
					label.Text = caption
				end
				return
			end
			old:Destroy()
			active[post], labels[post] = nil, nil
		end
		if not name then
			return
		end
		local slot = Instance.new("Folder")
		slot.Name = name
		local model, basis, size = g.put(slot, key, post[1], post[2], post[3], scale, mode)
		if color then
			rig(model, basis, name, post[1] * 0.57 + post[2] * 0.31)
			for _, limb in { "UpperTorso", "LeftUpperArm", "RightUpperArm" } do
				model[limb].Color = color
			end
		end
		if caption or not mode then
			labels[post] = tag(model, caption or name, size.Y * 0.5 + 1, if post == buyerPost then 192 elseif post == recoveryPost then 218 else nil)
		end
		if post == roles[2].posts[1] then
			for i, cf in approaches do
				model:SetAttribute("Aisle" .. i, cf)
			end
		end
		if buyerIndex then
			model:SetAttribute("WorkerSkin", "CourierStock")
			model:SetAttribute("BuyerFaction", buyerIndex)
		end
		if buyerIndex or watchIndex then
			-- Textured rigs can mask the faction tint on the torso.
			local stripe = Instance.new("Frame")
			stripe.Name = "Livery"
			stripe.Size = UDim2.fromOffset(5, 20)
			stripe.BackgroundColor3 = color
			stripe.BorderSizePixel = 0
			stripe.Parent = labels[post]
		elseif post == leadDriver then
			model:SetAttribute("WorkerSkin", "DriverFarmer")
		elseif post == mechanicPost then
			model:SetAttribute("WorkerSkin", "MechanicStock")
			labels[post].Parent.Size = UDim2.fromOffset(176, 20)
		elseif post == medicPost then
			model:SetAttribute("WorkerSkin", "MedicStock")
			labels[post].Parent.Size = UDim2.fromOffset(98, 20)
		end
		if resident then
			model:SetAttribute("ResidentName", resident.name)
			local origin = resident.origin
			resident.origin = nil
			if origin and now - resident.time <= 45 and (basis.Position - origin).Magnitude > 2 then
				model:SetAttribute("WalkFrom", origin)
				model:SetAttribute("WalkStart", now)
				model:SetAttribute("PriorWalk", resident.lastWalk)
			end
		end
		if name == "Sentry" then
			model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
			model:SetAttribute("PostBasis", basis)
			model:SetAttribute("WorkerSkin", "FactoryDroneData")
			model:AddTag("FactoryDrone")
		end
		if watchIndex then
			-- Publish watch identity before the atomic crew model enters the world.
			model:SetAttribute("WatchFaction", watchIndex)
			model:SetAttribute("WatchName", Pacts.list[watchIndex].name)
			model:AddTag("AlliedWatch")
			local fixture = fixtures[watchIndex]
			g.put(slot, fixture[1], post[1] - 4, post[2], 0, fixture[2], "upright")
		end
		slot.Parent = camp
		active[post] = slot
	end

	-- Permanent fixtures. Hooks own their prompts for the same lifetime as the camp.
	local line = {}
	for _, station in stations do
		local post = station.post
		set(post, station.name, station.key, station.scale, "upright", nil, station.stage)
		local model = active[post][station.key]
		line[station.stage] = model
		local board = labels[post].Parent
		board.Enabled = false
		board.Size = UDim2.fromOffset(208, 20)
		model:SetAttribute("LineStage", station.stage)
		model:SetAttribute("LineActive", false)
		model:SetAttribute("LinePaused", false)
		model:AddTag("WorkshopStation")
		if register then
			register(model, station.stage)
		end
	end

	-- Shop staff are permanent and do not occupy a resident assignment.
	set(mechanicPost, "Mechanic", "Scrapper", 0.96, "upright", rgb(146, 109, 65), "Mechanic / Stock")
	local mechanic = active[mechanicPost].Scrapper
	local function update(town, relief, stage, paused, visitor, _returningToPost, _transferFrom, patching)
		local kit = town.engine or 0
		if mechanic:GetAttribute("FleetKit") ~= kit then
			mechanic:SetAttribute("FleetKit", kit)
			labels[mechanicPost].Text = "Mechanic / " .. kits[kit]
		end
		local seconds = town.shift or 0
		local working = seconds > 0 and not paused
		now = workspace:GetServerTimeNow()
		assign(town, now)
		-- The lead walks back from the west shoulder. A newly assigned
		-- driver keeps their ordinary transfer cue instead.
		local lead = residents[leadDriver]
		if (town.eta or 0) > 0 then
			awayLead = lead
		elseif awayLead then
			if lead == awayLead then
				lead.origin = g.required(-48, 109)
				lead.time = now
				lead.lastWalk = nil
			end
			awayLead = nil
		end
		if town.injured > 0 and (town.recovery or 0) > 0 then
			local caption = string.format("%s  /  %d injured  /  %ds", residents[recoveryPost].name, town.injured, town.recovery)
			set(recoveryPost, "Recovery", "Scrapper", 0.96, "upright", rgb(164, 133, 108), caption)
			-- Visiting staff never consume a resident or take a reassignment cue.
			local treatment = string.format("Treating %d", town.injured)
			set(medicPost, "Medic", "Scrapper", 0.96, "upright", rgb(95, 139, 135), treatment)
			local medic = active[medicPost].Scrapper
			if medic:GetAttribute("Patients") ~= town.injured then
				medic:SetAttribute("Patients", town.injured)
			end
		else
			set(recoveryPost, nil)
			set(medicPost, nil)
		end
		for _, role in roles do
			local away = role.field == "drivers" and (town.eta or 0) > 0
			for i, post in role.posts do
				set(post, residents[post] and not away and role.name or nil, "Scrapper", 0.96, "upright", role.color)
				if role.field == "militia" and active[post] then
					local guard = active[post].Scrapper
					local repairing = i <= (patching or 0)
					if repairing and not labels[post] then
						labels[post] = tag(guard, "Patching hull", 2.6, 112)
						labels[post].Parent.MaxDistance = 60
						guard:SetAttribute("Patching", true)
					elseif not repairing and labels[post] then
						labels[post].Parent:Destroy()
						labels[post] = nil
						guard:SetAttribute("Patching", nil)
					end
				elseif role.field == "workers" and active[post] then
					local worker = active[post].Scrapper
					if worker:GetAttribute("WorkerSkin") == nil then
						worker:SetAttribute("WorkerSkin", workshopSkins[i])
					end
					if i == 1 then
						if worker:GetAttribute("LineEpoch") ~= lineEpoch then
							worker:SetAttribute("LineEpoch", lineEpoch)
						end
						local stop = if seconds > 0 then stops[stage or "Processing"] else nil
						if worker:GetAttribute("LineStop") ~= stop then
							worker:SetAttribute("LineStop", stop)
						end
					end
					if worker:GetAttribute("Working") ~= working then
						worker:SetAttribute("Working", working)
					end
				end
			end
		end
		-- The ledger calls us on each paid shift tick, including checkpoint restore.
		-- These are display props, never new salvage or a second source of stock.
		local goods = town.goods or 0
		local batch = town.batch or 0
		for _, station in stations do
			local model = line[station.stage]
			local label = labels[station.post]
			local running = seconds > 0 and station.stage == (stage or "Processing")
			local blocked = running and not not paused
			if model:GetAttribute("LineActive") ~= running then
				model:SetAttribute("LineActive", running)
				label.Parent.Enabled = running
			end
			if model:GetAttribute("LinePaused") ~= blocked then
				model:SetAttribute("LinePaused", blocked)
			end
			if running then
				local text = if blocked then paused else string.format("%s %d / %ds", station.stage, batch, seconds)
				if label.Text ~= text then
					label.Text = text
				end
			end
		end
		set(
			output,
			goods > 0 and "Warehouse" or nil,
			"Crate",
			0.62,
			"upright",
			nil,
			goods > 0 and string.format("%d goods", goods) or nil
		)
		local mask = layout(town)
		local locker
		for i = 1, 13 do
			local occupied = bit32.btest(mask, 2 ^ (i - 1))
			if i <= 5 then
				set(sites[i], occupied and "Cabin" or nil, "Shed", 0.86, "building")
			elseif i <= 10 then
				set(sites[i], occupied and "Water" or nil, "Cistern", 0.89, "scatter")
			elseif occupied and not locker then
				set(
					sites[i],
					"Reserve",
					"Crate",
					0.86,
					"scatter",
					nil,
					string.format("Reserve %d/30 scrap", town.reserve or 0)
				)
				locker = active[sites[i]].Crate
			else
				set(sites[i], nil)
			end
		end
		local robotCount = town.robots or Pacts.effects(town.allies).robots
		for i, post in robots do
			set(post, i <= robotCount and "Sentry" or nil, "Sentry", 1, "upright")
			if active[post] then
				local drone = active[post].Sentry
				local route = working and airStops[stage or "Processing"]
				local target = if route then route[i] else nil
				if drone:GetAttribute("AirStop") ~= target then
					drone:SetAttribute("AirStop", target)
				end
				local mode = if not working then 1 elseif stage == "Packing" then 3 else 2
				if drone:GetAttribute("ShiftMode") ~= mode then
					drone:SetAttribute("ShiftMode", mode)
				end
			end
		end
		set(turretPost, town.turret == 1 and "Gate sentry" or nil, "Sentry", 0.93, "upright", nil, "Gate sentry")
		set(reliefPost, relief and "Relief" or nil, "Sentry", 0.93, "upright", nil, "Contract watch")
		local buyer = Pacts.list[visitor]
		if buyer then
			local title = buyer.name .. " buyer"
			set(buyerPost, title, "Scrapper", 0.96, "upright", livery[visitor], title, nil, visitor)
		else
			set(buyerPost, nil)
		end
		-- Appending a pact must leave earlier deliveries in place.
		local pacts = tostring(town.allies)
		for i = 1, #deliveries do
			local index = tonumber(pacts:sub(i, i))
			local supply = supplies[index]
			if supply then
				set(deliveries[i], table.unpack(supply))
				set(
					watch[i],
					supply[1] .. " watch",
					"Scrapper",
					0.94,
					"upright",
					livery[index],
					Pacts.list[index].name,
					index
				)
			else
				set(deliveries[i], nil)
				set(watch[i], nil)
			end
		end
		return active[recoveryPost] and active[recoveryPost].Scrapper,
			active[buyerPost] and active[buyerPost].Scrapper,
			locker
	end
	local function resetTransfers()
		-- A checkpoint replaces assignments in place. Neither the outgoing
		-- slots nor recent walk cues belong to the restored crew.
		resetRoster()
		awayLead = nil
		lineEpoch += 1
		for _, role in roles do
			for _, post in role.posts do
				local slot = active[post]
				if slot then
					slot.Scrapper:SetAttribute("WalkFrom", nil)
					slot.Scrapper:SetAttribute("WalkStart", nil)
				end
			end
		end
	end
	return update, resetTransfers, snapshot, publish
end
