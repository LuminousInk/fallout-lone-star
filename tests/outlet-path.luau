-- Exercise the two entrances and the west loading bay using the actual district and spur.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local env = table.clone(rb)
local function load(path)
	return luau.load(fs.readFile(path), { environment = env })()
end
local slots = require("../fresh/Slots")(load("src/shared/WorldBibleCatalog.luau"))
local cfg = require("../fresh/Plan")(slots)
local spur = require("../fresh/Spurs")(slots, require("../fresh/Mainline"))[1]
local site = slots[3]
local noise = require("../strawn-world/WastelandNoise")
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local V, F = rb.Vector3.new, rb.CFrame.new
local function sample(x, z)
	return V(x, noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height, z)
end
local walls, clerks, stock = {}, {}, {}
local salvage = {}
local place = require("./helpers/job-ground")(bank, sample).put
local function put(parent, key, x, z, yaw, scale, mode)
	if parent.Name == "Dock shift" then
		return place(parent, key, x, z, yaw, scale, mode)
	end
	local item = { name = key, size = bank[key]:GetAttribute("Span") * scale }
	-- Move the actual prompt and talk meshes with their collision boxes.
	local prop
	local inYard = x > site.x - 310 and x < site.x - 255 and z > site.z + 102 and z < site.z + 165
	if key == "Meter" or key == "Crate" or key == "Scrapper" or inYard then
		prop = place(parent, key, x, z, yaw, scale, mode)
		stock[prop] = item
		if inYard then
			table.insert(salvage, item)
		end
	end
	function item:PivotTo(cf)
		if prop then
			prop:PivotTo(cf)
		end
		self.cf = cf * F(0, self.size.Y / 2, 0)
		if key == "Scrapper" then
			clerks[self] = prop.UpperTorso.CFrame.Position
		end
	end
	item:PivotTo(if prop then prop:GetPivot() else F(sample(x, z)) * rb.CFrame.Angles(0, math.rad(yaw), 0))
	if mode == "solid" or mode == "building" then
		table.insert(walls, item)
	end
	return item
end
local listeners = {}
rb.implementMethod("Model", "GetAttributeChangedSignal", function(_, key)
	assert(key == "FieldStep" or key == "WattzPlan" or key == "WattzOrders", "unexpected outlet listener")
	return {
		Connect = function(_, update)
			local function observer()
				update()
			end
			listeners[observer] = key
			return {
				Disconnect = function()
					listeners[observer] = nil
				end,
			}
		end,
	}
end)
local sign = load("fresh/FreightSign.luau")
env.require = function()
	return sign
end
env.script = { Parent = { FreightSign = true } }
local model = load("fresh/Wattz.luau")(rb.Instance.new("Folder"), { required = sample, put = put }, site)
local entries = require("../fresh/DistrictPlan")(load("fresh/WattzBlocks.luau"), site, cfg.roads)
local kit = load("fresh/DistrictKit.luau")
kit(model, { required = sample, put = put }, site, entries)
local kitWalls = table.clone(walls)
local walk = {}
for _, p in model:GetDescendants() do
	if not p:IsA("BasePart") or not p.CanCollide or stock[p.Parent] then
		continue
	end
	local item = { name = p.Name, size = p.Size, cf = p.CFrame }
	if p.Name == "Foundation" or p.Name == "Dock ramp" or p.Name == "Sales entrance" or p.Name == "Receiving ramp" then
		table.insert(walk, item)
	else
		table.insert(walls, item)
	end
end
-- Seat the baked spur against the same terrain as the storefront. Lune
-- stores Position independently of CFrame, unlike the engine.
local rail = rb.deserializeModel(fs.readFile("yard/Boneyard.rbxm"))[1]["Rail network"]["Wattz Spur"]
for _, part in rail:GetChildren() do
	if part:IsA("BasePart") then
		part.Position = part.CFrame.Position
	end
end
local fit = load("fresh/RailBed.luau")(rail, { sample = sample })
for _, point in spur.points do
	local cx, cz = math.floor(point[1] / 128), math.floor(point[2] / 128)
	for i = cx - 1, cx + 1 do
		for j = cz - 1, cz + 1 do
			fit(i, j)
		end
	end
end
for _, p in rail:GetChildren() do
	if p:IsA("BasePart") and p.CanCollide then
		local item = { name = p.Name, size = p.Size, cf = p.CFrame }
		table.insert(if p.Name == "Ballast" then walk else walls, item)
	end
end
do
	local obstacles = table.clone(walls)
	table.move(walk, 1, #walk, #obstacles + 1, obstacles)
	require("./helpers/bypass-site")(2, slots, obstacles)
end

-- Project the corridor onto its own axes so the same clearance and rise
-- checks work on the diagonal streets, the ramps and the indoor aisles.
local function path(label, points, width, marked, crossing)
	local worst, lip = 0, 0
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local origin = V(site.x + a[1], 0, site.z + a[2])
		local line = V(b[1] - a[1], 0, b[2] - a[2])
		local side = line.Unit:Cross(rb.Vector3.yAxis)
		local steps = math.ceil(line.Magnitude)
		local function nearby(parts)
			local found = {}
			for _, item in parts do
				local d = item.cf.Position - origin
				local along = d:Dot(line.Unit)
				local radius = item.size.Magnitude / 2
				if
					math.abs(d:Dot(side)) <= radius + width
					and along >= -radius
					and along <= line.Magnitude + radius
				then
					table.insert(found, item)
				end
			end
			return found
		end
		local obstacles, surfaces = nearby(walls), nearby(walk)
		for offset = -width, width do
			local prev, onBed
			for step = 0, steps do
				local v = origin + line * (step / steps) + side * offset
				local pos = sample(v.X, v.Z)
				if marked and offset == 0 then
					local c = noise.SampleColumn(v.X, v.Z, cfg.seed, cfg.craters, cfg.roads, {}, cfg.biomes)
					assert(c.dirtRoadMask == 1 or c.roadMask == 1, label .. " missing surface path at " .. tostring(v))
					assert(math.abs(c.height - pos.Y) < 0.001, "street changed the terrain")
				end
				local y, ballast = pos.Y, false
				for _, p in surfaces do
					local n = p.cf.UpVector
					local point = pos + V(0, ((p.cf.Position - pos):Dot(n) + p.size.Y / 2) / n.Y, 0)
					local delta = p.cf:PointToObjectSpace(point)
					if math.abs(delta.X) <= p.size.X / 2 and math.abs(delta.Z) <= p.size.Z / 2 then
						ballast = ballast or p.name == "Ballast"
						y = math.max(y, point.Y)
					end
				end
				assert(not ballast or crossing, label .. " strays onto the freight bed")
				if prev then
					if onBed ~= ballast then
						lip = math.max(lip, math.abs(y - prev))
					else
						worst = math.max(worst, math.abs(y - prev) * steps / line.Magnitude)
					end
				end
				prev, onBed = y, ballast
				for _, p in obstacles do
					if (p.cf.Position - pos).Magnitude > p.size.Magnitude / 2 + 15 then
						continue
					end
					for dy = 1, 6 do
						local d = p.cf:PointToObjectSpace(V(pos.X, y + dy, pos.Z))
						if
							math.abs(d.X) < p.size.X / 2
							and math.abs(d.Z) < p.size.Z / 2
							and math.abs(d.Y) < p.size.Y / 2
						then
							error(label .. " blocked by " .. p.name .. " at " .. tostring(pos))
						end
					end
				end
			end
		end
	end
	assert(worst < 0.35, label .. " step or slope " .. worst)
	assert(not crossing or lip > 0, label .. " did not exercise the rail crossing")
	assert(lip < 0.65, label .. " high ballast edge " .. lip)
	print("PASS", label, "maximum rise per stud", worst, if crossing then "crossing step " .. lip else "")
end

local dock = spur.points[#spur.points]
assert(dock[1] >= site.x + 185 and dock[2] == site.z + 472, "spur no longer aligned with outlet")
-- Check the tilted kit footprints against the hillside at both ends.
local packed, donor = 0, false
for _, item in salvage do
	if item.name == "Cargo" then
		packed += 1
	elseif item.name == "Stripped" then
		donor = true
	end
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local foot = item.cf * (V(x, -1, z) * item.size / 2)
			local gap = foot.Y - sample(foot.X, foot.Z).Y
			assert(gap < 0.15 and gap > -0.65, item.name .. " off grade by " .. gap)
		end
	end
end
assert(donor and packed >= 2, "missing donor or packed salvage")
path("Reclamation truck turn", { { -309, 90 }, { -250, 90 }, { -242, 177 } }, 6, true)
path("West sorter approach", { { -320, 177 }, { -242, 177 } }, 6, true)
path("Donor to packed parts", { { -278, 90 }, { -278, 177 } }, 4)
path("East housing to freight market", { { 604, 307 }, { 606, 519 }, { 361, 552 }, { 186, 540 } }, 3, true)
path(
	"Company housing via the bus stop",
	{ { -715, 607 }, { -394, 608 }, { -176, 622 }, { 24, 540 }, { 186, 540 } },
	3,
	true
)
path("Reclamation row to company street", { { -573, 178 }, { -598, 328 }, { -558, 421 }, { -558, 608 } }, 3, true, true)
path(
	"Market to outlet past the buffer",
	{ { 186, 540 }, { 185, 499 }, { 218, 485 }, { 218, 462 }, { 185, 462 } },
	3,
	true
)
path("County road through gatehouse row", { { -195, 690 }, { -79, 281 }, { 53, 281 } }, 4, true, true)
path("Outlet", { { 185, 462 }, { 185, 352 } }, 4)
path("Rail to crosswalk", { { 185, 352 }, { 53, 352 } }, 2, true)
path("Through to Dock 01", { { 53, 352 }, { 53, 14 } }, 4, true)
path("Dock 01", { { 53, 14 }, { 53, -37 } }, 4)
path("Back Order", { { 53, -26 }, { 135, -26 } }, 2)
path("Dock 03 to truck", { { 135, -26 }, { 121, -26 }, { 121, 38 }, { 112, 38 } }, 2)
path("Pickup to county road", { { 112, 38 }, { 53, 38 }, { 53, 281 }, { -79, 281 } }, 6)
path("Dock 03 from picking racks", { { 124, -51 }, { 124, -26 } }, 4)

path("Outlet cross aisle", { { 135, 416 }, { 237, 416 } }, 2)
path("Radio counter", { { 141, 409 }, { 141, 418 } }, 4)
path("Repair counter", { { 233, 409 }, { 233, 418 } }, 4)
path("Stock room", { { 185, 390 }, { 185, 418 } }, 4)
path("Reclamation aisle", { { 126, 392 }, { 239, 392 } }, 2)
path("Radio clerk", { { 154, 413 }, { 154, 416 } }, 4)
path("Repair clerk", { { 216, 413 }, { 216, 416 } }, 4)
-- Keep the two dock labels consistent with the current shared order.
local labels = {}
for _, panel in model:GetChildren() do
	if panel.Name == "Bay legend" then
		labels[math.round(panel.CFrame.Position.X - site.x)] = panel.Enamel.TextLabel.Text
	end
end
assert(labels[53]:find("INVOICES") and labels[121]:find("PICKUP"), "bay numbers contradict order")
local gate = model["Rolling gate"]
assert(gate.Enamel.Face == rb.Enum.NormalId.Back and gate.Enamel.TextLabel.Text:find("<<"), "inbound direction missing")
local function sight(eye, goal, key, target, blockers)
	local length = (goal - eye).Magnitude
	local direction = (goal - eye).Unit
	local steps = math.ceil(length * 4)
	for _, w in blockers or walls do
		local delta = w.cf.Position - eye
		local nearest = direction * math.clamp(delta:Dot(direction), 0, length)
		if w == target or (delta - nearest).Magnitude > w.size.Magnitude / 2 then
			continue
		end
		for i = 0, steps do
			local p = w.cf:PointToObjectSpace(eye:Lerp(goal, i / steps))
			assert(
				math.abs(p.X) > w.size.X / 2 or math.abs(p.Y) > w.size.Y / 2 or math.abs(p.Z) > w.size.Z / 2,
				w.name .. " hides " .. key
			)
		end
	end
end
-- The market turn frames the outlet. Drivers turning off the county road
-- see the depot roof through the gap between the gatehouse flats.
for _, stop in { { -458, 608, "Bus" }, { 186, 540, "Marquee" }, { -79, 281, "Roof sign" } } do
	local eye = sample(site.x + stop[1], site.z + stop[2]) + V(0, 5, 0)
	local target
	for _, item in walls do
		if item.name == stop[3] then
			target = item
			break
		end
	end
	assert(target, "missing landmark " .. stop[3])
	sight(eye, target.cf.Position, target.name, target)
end
print("PASS company bus, outlet marquee and dispatch roof visible from their approaches")
print("PASS inbound gate, continuous dirt alignment and dock numbers")
-- The east column hides the reader from inside. Both ends of the hanging
-- display must be readable from the picking aisle and the invoice route.
local panel = model["Pickup repeater"]
assert(panel.Enamel.Face == rb.Enum.NormalId.Back and panel.Enamel.LightInfluence == 0, "unlit or reversed pickup sign")
for _, point in { { 124, -50 }, { 121, -39 }, { 70, -26 }, { 104, -26 } } do
	local eye = V(site.x + point[1], model:GetAttribute("DeckY") + 5, site.z + point[2])
	assert((eye - panel.CFrame.Position).Unit:Dot(-panel.CFrame.LookVector) > 0.45, "unreadable angle")
	for _, side in { -0.45, 0, 0.45 } do
		sight(eye, panel.CFrame * V(panel.Size.X * side, 0, panel.Size.Z / 2), "pickup status")
	end
end
local floor = model["Rail platform"].CFrame.Y + model["Rail platform"].Size.Y / 2
local direction
for _, signpost in model:GetChildren() do
	if signpost.Name == "Shopfront" and signpost:FindFirstChild("Reverse") then
		direction = signpost
		break
	end
end
assert(direction and direction.Reverse.Face == rb.Enum.NormalId.Front, "missing return sign")
assert(direction.Reverse.TextLabel.Text:find("<<   REPAIRS"), "return sign sends players away from Repairs")
sight(V(site.x + 185, floor + 5, site.z + 382), direction.CFrame.Position, "return sign")
for _, x in { 154, 216 } do
	local customer = V(site.x + x, floor + 3, site.z + 413)
	local reached = false
	for clerk, anchor in clerks do
		if (customer - anchor).Magnitude < 7 then
			sight(customer + V(0, 2, 0), anchor, "clerk", clerk)
			reached = true
		end
	end
	assert(reached, "clerk outside Talk range from customer aisle")
end
print("PASS Dock 03 status from both approaches, Repairs directions and both clerks within Talk range")
-- Use the sanitized City Props footprint. Require full roof / platform contact.
local appliances = { AirUnit = "Roof", NewsRack = "Rail platform", Hydrant = "ground" }
local installed = {}
for _, prop in walls do
	local support = appliances[prop.name]
	if not support then
		continue
	end
	installed[prop.name] = (installed[prop.name] or 0) + 1
	local bottom = prop.cf.Position.Y - prop.size.Y / 2
	if support == "ground" then
		local pos = prop.cf.Position
		assert(math.abs(bottom - sample(pos.X, pos.Z).Y) < 0.01, "floating hydrant")
		continue
	end
	local seated = false
	for _, slab in walls do
		if slab.name ~= support then
			continue
		end
		local top = slab.cf.Position.Y + slab.size.Y / 2
		if math.abs(bottom - top) > 0.01 then
			continue
		end
		local inside = true
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				local corner = slab.cf:PointToObjectSpace(prop.cf * (V(x, -1, z) * prop.size / 2))
				if math.abs(corner.X) > slab.size.X / 2 or math.abs(corner.Z) > slab.size.Z / 2 then
					inside = false
				end
			end
		end
		if inside then
			seated = true
			break
		end
	end
	assert(seated, "unsupported " .. prop.name)
end
assert(installed.AirUnit == 2 and installed.NewsRack == 1 and installed.Hydrant == 1, "missing city fixtures")
print("PASS dispatch roof units, passenger newsrack and apron hydrant")
-- Two turning circles below the raised loading apron. Bound a full-sized
-- pickup by its unshrunk kit span, including the diagonally swept bumpers.
local truck = bank.Pickup:GetAttribute("Span")
local radius = 16
local swept = math.sqrt((radius + truck.X / 2) ^ 2 + (truck.Z / 2) ^ 2)
assert(64 > 2 * swept, "turning circles overlap")
for _, cx in { 48, 112 } do
	local center = sample(site.x + cx, site.z + 38)
	local nearest = math.huge
	local function clear(item)
		local d = item.cf:PointToObjectSpace(center)
		local qx = math.max(0, math.abs(d.X) - item.size.X / 2)
		local qz = math.max(0, math.abs(d.Z) - item.size.Z / 2)
		if item.cf.Position.Y - item.size.Y / 2 > center.Y + truck.Y + 3 then
			return
		end
		local gap = math.sqrt(qx * qx + qz * qz) - swept
		if gap < 0 then
			print(cx, item.name, gap, item.cf.Position)
		end
		nearest = math.min(nearest, gap)
	end
	for _, item in walls do
		clear(item)
	end
	for _, item in walk do
		clear(item)
	end
	assert(nearest > 0, "truck circle blocked")
	for step = 0, 95 do
		local theta = step * math.pi / 48
		local heading = V(-math.sin(theta), 0, math.cos(theta))
		local c = center + V(math.cos(theta), 0, math.sin(theta)) * radius
		local function height(offset)
			local pt = c + offset
			return sample(pt.X, pt.Z).Y
		end
		local axle = heading * (truck.Z * 0.31)
		local wheel = heading:Cross(rb.Vector3.yAxis) * (truck.X * 0.42)
		assert(math.abs(height(axle) - height(-axle)) < axle.Magnitude, "axle slope")
		assert(math.abs(height(wheel) - height(-wheel)) < wheel.Magnitude, "cross slope")
	end
	print("PASS pickup swivel", cx, "minimum margin", nearest)
end
-- A new passenger approaching from the market sees the gate before either
-- counter. Exercise the production callbacks, including the shipment move.
local zone = {}
function zone:GetDescendants()
	return model:GetDescendants()
end
function zone:GetAttributeChangedSignal(key)
	return model:GetAttributeChangedSignal(key)
end
function zone:SetAttribute(key, value)
	model:SetAttribute(key, value)
	for update, attr in listeners do
		if attr == key then
			update()
		end
	end
end
local controls, rewards, replies, markers = {}, {}, {}, {}
local function prompt(prop, job, action, run, reach)
	assert(job == "Back Order" and reach == 12 and stock[prop], action)
	local button = rb.Instance.new("ProximityPrompt")
	button.RequiresLineOfSight = false
	button.MaxActivationDistance = reach
	button.Parent = prop:FindFirstChildWhichIsA("BasePart")
	controls[action] = {
		model = prop,
		button = button,
		use = function(player)
			run(player, button)
		end,
	}
	return button
end
local survey = rb.Instance.new("StringValue")
local routeJob = require("../cab/Route").job
local jobsEnv = table.clone(rb)
jobsEnv.Instance = {
	new = function(class)
		local ui = { Destroying = { Once = function() end } }
		if class == "BillboardGui" then
			table.insert(markers, ui)
		end
		return ui
	end,
}
local install = luau.load(fs.readFile("fresh/FieldJobs.luau"), { environment = jobsEnv })()
install(zone, site, prompt, function(amount)
	table.insert(rewards, amount)
end, survey)
env.script = {
	Parent = {
		Talk = function(part, _, _, reply)
			assert(clerks[stock[part.Parent]], "speaker outside the outlet")
			table.insert(replies, reply)
		end,
	},
}
env.require = function(module)
	return module
end
assert(load("fresh/DistrictTalk.luau")(model.Parent, model, site.key) == 2, "missing clerk")
local ticket, order = controls["Check the invoice"], controls["Recover the shipment"]
local reader = model["Freight reader"]
local arrival = V(site.x + 185, floor + 5, site.z + 446)
for _, x in { -8, 0, 8 } do
	sight(arrival, gate.CFrame * V(x, 0, gate.Size.Z / 2 + 0.02), "gate from platform")
end
assert(reader.Reverse.Face == rb.Enum.NormalId.Front, "wrong face for the apron")
local apronEye = V(site.x + 135, model:GetAttribute("DeckY") + 5, site.z + 1)
sight(apronEye, reader.CFrame.Position, "freight reader from apron")
local function visit(step, target, route, status, advice)
	assert(model:GetAttribute("FieldStep") == step, "wrong crew stage")
	local open = step == 3
	local turn, delivery = model["Market turn"].Enamel, model["Market delivery"].Enamel
	assert(turn.TextLabel.Text == (if open then "WATTZ BUYER  >>" else "WATTZ OUTLET  >>"), "buyer turn")
	assert(delivery.TextLabel.Text == (if open then "PARK TO SELL" else "BUYER CLOSED"), "buyer status")
	assert((turn.LightInfluence == 0) == open and (delivery.LightInfluence == 0) == open, "buyer sign lighting")
	for i, control in { ticket, order } do
		local marker, button = markers[i], control.button
		assert(marker.Adornee == button.Parent and marker.Parent == button.Parent, "detached job marker")
		assert(marker.Enabled == (step == i) and button.Enabled == marker.Enabled, "wrong active pickup")
	end
	assert(
		routeJob(survey, arrival, site) == (if target then target.model:GetPivot().Position else nil),
		"stale waypoint"
	)
	assert(gate.Enamel.TextLabel.Text == route, "passenger directed to the wrong dock after step " .. step)
	local text = panel.Enamel.TextLabel.Text
	assert(text:find(status, 1, true) and text == reader.Enamel.TextLabel.Text, "stale pickup sign")
	assert(text == reader.Reverse.TextLabel.Text, "apron and picking aisle disagree")
	for _, reply in replies do
		assert(reply():find(advice, 1, true), "stale clerk instructions")
	end
end
-- Recheck the current scene after release. Only the mesh holding the
-- active prompt is exempt from the cross-aisle sightline.
local function reach(control, key, x)
	local button = control.button
	local mesh = button.Parent
	assert(
		button.Enabled and not button.RequiresLineOfSight and mesh.Parent == control.model,
		"bad " .. key .. " prompt"
	)
	local anchor = mesh.CFrame.Position
	assert(
		control.model.Name == key and math.abs(anchor.X - site.x - x) < 0.1 and math.abs(anchor.Z - site.z + 20) < 0.1,
		"wrong " .. key
	)
	local blockers = table.clone(kitWalls)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.CanQuery and p ~= mesh then
			table.insert(blockers, { name = p.Name, cf = p.CFrame, size = p.Size })
		end
	end
	for _, dx in { -4, -2, 0 } do
		local feet = V(site.x + x + dx, model:GetAttribute("DeckY"), site.z - 26)
		assert((feet + V(0, 3, 0) - anchor).Magnitude <= button.MaxActivationDistance, key .. " out of range")
		sight(feet + V(0, 5, 0), anchor, key, stock[control.model], blockers)
	end
end
local first = rb.Instance.new("Player")
order.use(first)
visit(1, ticket, "<<   DOCK 01", "HOLD", "invoice tray")
reach(ticket, "Meter", 69)
ticket.use(first)
visit(2, order, "<<   DOCK 03", "RELEASED", "Dock 03 marked PICKUP")
assert(routeJob(survey, V(site.x, 0, site.z + 1200), site) == nil, "leaving player still sees a local route")
first:Destroy()
local second = rb.Instance.new("Player")
visit(2, order, "<<   DOCK 03", "RELEASED", "Dock 03 marked PICKUP")
local pickup = markers[2]
assert(
	pickup.AlwaysOnTop and (pickup.Adornee.CFrame.Position - arrival).Magnitude <= pickup.MaxDistance,
	"shipment indicator hidden from the arriving passenger"
)
ticket.use(second)
assert(#rewards == 0, "reward before collection")
local crate = order.model
local bed = model["Freight scale"]
assert((crate:GetPivot().Position - bed.CFrame.Position - V(0, bed.Size.Y / 2, 0)).Magnitude < 0.02, "crate off scale")
reach(order, "Crate", 135)
print("PASS Back Order eye-height prompt range and sightlines, Dock 03 marker retained after starter left")
order.use(second)
second:Destroy()
local returning = rb.Instance.new("Player")
order.use(returning)
visit(3, nil, "REPAIRS   >>\n<<   HIGHWAY", "AT REPAIRS", "Repairs")
assert(#rewards == 1 and rewards[1] == 8, "repeat Back Order reward")
assert(
	(crate:GetPivot().Position - V(site.x + 226, floor + 4.35, site.z + 404)).Magnitude < 0.02,
	"crate missing at Repairs"
)
print("PASS Back Order handoff, returning passenger, both reader faces, clerk replies, dispatch and single payment")

-- After dispatch the waypoint clears. Follow the sorter lane back to the
-- gatehouse turn, then look down company street from the market approach.
local function returnView(x, z, goal, key, target)
	local eye = sample(site.x + x, site.z + z) + V(0, 5, 0)
	sight(eye, goal, key, target)
	for i = 1, (goal - eye).Magnitude do
		local point = eye + (goal - eye).Unit * i
		assert(sample(point.X, point.Z).Y < point.Y, "terrain hides " .. key)
	end
end
local bx, bz, bayRadius = require("../fresh/TruckFreight").zone(slots, 2)
local px, pz = bx - site.x, bz - site.z
path("Loaded pickup to buyer", { { -195, 690 }, { -176, 622 }, { 24, 540 }, { 186, 540 }, { px, pz } }, 6, true)
local function driverView(name, x, z)
	local signBoard = model[name]
	local eye = sample(site.x + x, site.z + z) + V(0, 5, 0)
	assert(
		signBoard.Enamel.Face == rb.Enum.NormalId.Back and not signBoard.CanQuery and not signBoard.CanCollide,
		"delivery sign orientation or collision"
	)
	assert((signBoard.CFrame.Position - eye).Unit:Dot(signBoard.CFrame.LookVector) > 0.5, name .. " edge on")
	for _, side in { -0.45, 0, 0.45 } do
		returnView(x, z, signBoard.CFrame * V(signBoard.Size.X * side, 0, signBoard.Size.Z / 2), name)
	end
end
driverView("Market turn", -195, 690)
driverView("Market turn", -181, 640)
driverView("Market delivery", 65, 540)
driverView("Market delivery", 155, 540)
driverView("Market delivery", px, pz)
assert((186 - px) ^ 2 + (540 - pz) ^ 2 <= bayRadius ^ 2, "market turn outside buyer zone")
local bus
for _, item in walls do
	if item.name == "Bus" then
		bus = item
		break
	end
end
assert(bus, "missing company bus")
for _, stop in { { -176, 622 }, { -275, 616 }, { -394, 608 } } do
	for _, endZ in { -0.4, 0, 0.4 } do
		returnView(stop[1], stop[2], bus.cf * V(0, 0, bus.size.Z * endZ), "company bus", bus)
	end
end
local exit = model["Gatehouse directions"]
local text = exit.Reverse.TextLabel.Text
assert(exit.Reverse.Face == rb.Enum.NormalId.Front and exit.CFrame.LookVector.Z < -0.99, "reversed gatehouse sign")
assert(text:find("OUTLET ↑") and text:find("HIGHWAY >>"), "wrong gatehouse directions")
for _, z in { 128, 182, 232 } do
	for _, side in { -0.45, 0, 0.45 } do
		returnView(53, z, exit.CFrame * V(exit.Size.X * side, 0, -exit.Size.Z / 2), "gatehouse directions")
	end
end
-- Back from Repairs, the first left is on the shutter. The second is
-- on the near side of the belt, before the lane continues to Dock 01.
for _, x in { 216, 185 } do
	local eye = V(site.x + x, floor + 5, site.z + 416)
	for _, dx in { -8, 0, 8 } do
		sight(eye, gate.CFrame * V(dx, -1.75, gate.Size.Z / 2 + 0.02), "highway exit from Repairs")
	end
end
local outbound = model["Receiving directions"]
local guide = outbound.Enamel.TextLabel.Text
assert(outbound.Enamel.Face == rb.Enum.NormalId.Back and outbound.CFrame.LookVector.Z < -0.99, "reversed exit sign")
assert(guide:find("<< HIGHWAY") and guide:find("DOCK 01 ↑"), "wrong turn from receiving")
for _, point in { { 146, 352 }, { 53, 352 }, { 53, 300 } } do
	for _, side in { -0.45, 0, 0.45 } do
		local goal = outbound.CFrame * V(outbound.Size.X * side, 0, outbound.Size.Z / 2)
		returnView(point[1], point[2], goal, "highway turn from receiving")
	end
end
print("PASS return from dispatch to highway turn and last shift bus from market crossing")

-- Switch outcomes without replaying the job, then load a preselected plan.
local base = #model:GetDescendants()
local function signs(scene, expected)
	local n = 0
	for _, p in scene:GetDescendants() do
		if p.Name == "OrderStatus" then
			assert(p.Text:find(expected, 1, true), "stale order board")
			n += 1
		end
	end
	assert(n == 2, "missing order boards")
end
local function checkShift(scene, remaining)
	local shift = scene["Dock shift"]
	local height = scene:GetAttribute("DeckY")
	for _, m in shift:GetChildren() do
		local staff = m.Name == "Dock operator"
		assert(m:HasTag("DistrictStaff") == staff, "wrong staff tag on " .. m.Name)
		if staff then
			assert(m.ModelStreamingMode == rb.Enum.ModelStreamingMode.Atomic, "partial actor")
			assert(m:GetAttribute("DistrictRole") == m.Name, "wrong staff role")
			assert(m:GetAttribute("DistrictFaction") == 4, "wrong SPECIAL faction")
			assert(m:GetAttribute("PriorityOrders") == remaining, "stale operator count")
		end
		local point = m:GetPivot().Position
		local atScale = m.Name == "Priority " .. tostring(remaining)
		if atScale then
			assert(
				(point - scene["Freight scale"].CFrame.Position - V(0, 0.4, 0)).Magnitude < 0.01,
				"consignment missed scale"
			)
		else
			assert(
				math.abs(point.Y - height) < 0.01
					and math.abs(point.Z - site.z + 20) < 0.01
					and point.X - site.x >= 82
					and point.X - site.x <= 95,
				"staff or goods outside staging strip"
			)
		end
		for _, part in m:GetDescendants() do
			if part:IsA("BasePart") then
				assert(not part.CanQuery and not part.CanCollide and not part.CanTouch, "new dock obstruction")
			end
		end
	end
	assert(#shift:GetChildren() == (if remaining then 1 + remaining else 3), "duplicate shift crew or goods")
	local reading = scene["Freight reader"].Enamel.TextLabel.Text
	assert(
		reading == scene["Freight reader"].Reverse.TextLabel.Text
			and reading == scene["Pickup repeater"].Enamel.TextLabel.Text,
		"reader disagreement"
	)
end
zone:SetAttribute("WattzPlan", 1)
checkShift(model)
signs(model, "SHIFTS -2s")
local repairShift = model["Dock shift"]
zone:SetAttribute("WattzOrders", 3)
assert(repairShift == model["Dock shift"], "rebuilt unrelated crew")
zone:SetAttribute("WattzPlan", 2)
assert(not repairShift.Parent, "repair shift not cleaned")
local priority = model["Dock shift"]
local secondPallet = priority["Priority 2"]
for _, n in { 3, 2, 2, 1, 0, 2 } do
	zone:SetAttribute("WattzOrders", n)
	checkShift(model, n)
	signs(model, if n > 0 then tostring(n) .. " LEFT" else "FILLED")
	assert(
		model["Dock shift"] == priority
			and (model["Market delivery"].Enamel.TextLabel.Text:find("+8 CAPS", 1, true) ~= nil) == (n > 0),
		"stale buyer terms"
	)
	if n == 2 and secondPallet.Parent then
		assert(priority["Priority 2"] == secondPallet, "consignment replaced")
	end
end
zone:SetAttribute("WattzPlan", 0)
assert(not priority.Parent and #model:GetDescendants() == base and #rewards == 1, "leftover shift or extra payment")
signs(model, "DISPATCHED")
visit(3, nil, "REPAIRS   >>\n<<   HIGHWAY", "AT REPAIRS", "Strawn ledger / Allies")
table.clear(listeners)
env.script = { Parent = { FreightSign = true } }
env.require = function()
	return sign
end
local restored = load("fresh/Wattz.luau")(rb.Instance.new("Folder"), { required = sample, put = put }, site)
restored:SetAttribute("WattzPlan", 2)
restored:SetAttribute("WattzOrders", 1)
assert(not restored:FindFirstChild("Dock shift"), "early order")
restored:SetAttribute("FieldStep", 3)
local dispatch = assert(next(listeners), "missing dispatch")
dispatch()
checkShift(restored, 1)
signs(restored, "1 LEFT")
print("PASS repaired line, priority staging and scale transfers, stock depletion, cleanup and late restore")
