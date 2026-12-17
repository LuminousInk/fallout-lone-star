-- Cab moves anchored pickups with PivotTo. Track the driver seat's CFrame,
-- since AssemblyLinearVelocity doesn't describe a scripted truck's motion.
local Freight = {}
local trucks = { 1, 5 } -- persisted indices: Strawn pickup, Perdido pickup
local parkedAfter = setmetatable({}, { __mode = "k" })

function Freight.zone(slots, hub)
	if hub == 0 then
		return slots[1].x - 237, slots[1].z - 40, 44 -- Strawn west yard
	elseif hub == 1 then
		return slots[8].x + 45, slots[8].z + 32, 18 -- north of the flyover
	elseif hub == 2 then
		return slots[3].x + 185, slots[3].z + 520, 36 -- outlet's night market lane
	elseif hub == 3 then
		return slots[7].x - 55, slots[7].z + 94, 32 -- west bank valet approach
	elseif hub == 4 then
		return 2752, 1290, 36 -- highway opposite the Dead Letter van
	end
	return nil
end

local function pickup(root, slots, index)
	local slot = trucks[index]
	local site = slot and slots and slots[slot]
	local yard = site and site.key and root and root:FindFirstChild(site.key)
	return yard and yard:FindFirstChild("Pickup")
end

-- A moving truck can be tracked even though it cannot trade until parked.
function Freight.locate(root, slots, carIndex)
	local body = pickup(root, slots, carIndex)
	if not body or not body:IsA("Model") or body:GetAttribute("FreightCar") ~= carIndex then
		return nil
	end
	local seat = body:FindFirstChild("Cab")
	if not seat or not seat:IsA("VehicleSeat") then
		return nil
	end
	local driver
	local h = seat.Occupant
	if h and h.Health > 0 and h.SeatPart == seat and h.Parent and h.Parent.Parent then
		local player = game:GetService("Players"):GetPlayerFromCharacter(h.Parent)
		if player then
			driver = player.DisplayName
		end
	end
	local seconds = body:GetAttribute("RecallSeconds")
	return body:GetPivot().Position, driver, if type(seconds) == "number" then seconds else nil, body:GetAttribute("RecallState")
end

function Freight.near(player, root, slots)
	local character = player.Character
	local h = character and character.Parent and character:FindFirstChildOfClass("Humanoid")
	local seat = h and h.Health > 0 and h.SeatPart
	if not seat or seat.Occupant ~= h or not parkedAfter[seat] or os.clock() < parkedAfter[seat] then
		return nil
	end
	local body = seat.Parent
	local car = body and body:GetAttribute("FreightCar")
	if not car or pickup(root, slots, car) ~= body or body:GetAttribute("RunStart") then
		return nil
	end
	local position = body:GetPivot().Position
	for hub = 0, 4 do
		local x, z, radius = Freight.zone(slots, hub)
		if (position.X - x) ^ 2 + (position.Z - z) ^ 2 <= radius ^ 2 then
			return car, hub
		end
	end
	return nil
end

function Freight.loadBed(body, count, kind)
	local cargo = Instance.new("Folder")
	cargo.Name = "Truck freight"
	local scale = body:GetScale()
	local stock = game:GetService("ServerStorage").Salvage
	local bed = body:GetPivot()
	local function load(source, size, x, y, z, tint)
		local item = source:Clone()
		item.WorldPivot = CFrame.new()
		item:ScaleTo(scale * size)
		for _, part in item:GetDescendants() do
			if part:IsA("BasePart") then
				part.Anchored = true
				part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
				if tint then
					local surface = part:FindFirstChildWhichIsA("SurfaceAppearance")
					if surface then
						surface.Color = tint
					else
						part.Color = tint
					end
				end
			end
		end
		item:PivotTo(bed * CFrame.new(Vector3.new(x, y, z) * scale))
		item.Parent = cargo
	end
	-- Bed floor is at 5.12. Only manufactured goods can stack on the hauler.
	if kind == 3 then
		load(stock.Gravel, 1, 0, 5.12, 7.65, Color3.fromRGB(104, 86, 73))
		for i, pos in { { -1.6, 6 }, { 1.6, 6 }, { -1.6, 9.3 }, { 1.6, 9.3 } } do
			local size = if i == 1 or i == 4 then 0.094 else 0.078
			load(stock.Rock, size, pos[1], 5.12, pos[2], Color3.fromRGB(149, 91, 58))
		end
	else
		local water = kind == 2
		local source = if water then stock.StreetBarrel else stock.Crate
		local size = if water then 0.92 else 0.86
		local height = source:GetAttribute("Span").Y * size
		local paint = if water then Color3.fromRGB(100, 177, 195) else Color3.fromRGB(189, 143, 104)
		for layer = 0, (if not water and count == 2 then 1 else 0) do
			for _, x in { -1.65, 1.65 } do
				for _, z in { 6, 9.3 } do
					load(source, size, x, 5.12 + layer * height, z, paint)
				end
			end
		end
		if not water then
			-- Two webbing runs cinch the rows to the bed. Keep them with the
			-- cargo so a swap, sale or recall removes the entire load.
			local straps = Instance.new("Folder")
			straps.Name = "Tie downs"
			straps.Parent = cargo.Crate
			local rise = height * (if count == 2 then 2 else 1)
			local edge = 1.65 + source:GetAttribute("Span").X * size / 2
			local function web(offset, span)
				local band = Instance.new("Part")
				band.Name = "Webbing"
				band.Anchored = true
				band.CanCollide, band.CanQuery, band.CanTouch, band.CastShadow = false, false, false, false
				band.Material = Enum.Material.Fabric
				band.Color = Color3.fromRGB(174, 107, 44)
				band.Size = span * scale
				band.CFrame = bed * CFrame.new(offset * scale)
				band.Parent = straps
			end
			for _, z in { 6, 9.3 } do
				web(Vector3.new(0, 5.12 + rise, z), Vector3.new(2 * edge + 0.1, 0.1, 0.28))
				for _, x in { -edge, edge } do
					web(Vector3.new(x, 5.12 + rise / 2, z), Vector3.new(0.1, rise, 0.28))
				end
			end
		end
	end
	cargo.Parent = body
	return cargo
end

-- Shoulder normals at the four freight pins, perpendicular to the final
-- approach. Dead Letter is surveyed against the highway, not its tiny spur.
local shoulders = { { 0.991, -0.131 }, { 1, -0.05 }, { 0.738, 0.675 }, { 0.131, 0.991 } }

local function dry(g, x, z)
	local hit, normal, material = g.sample(x, z)
	return hit and normal.Y > 0.9 and material.Name ~= "Water"
end

local function vendorPost(g, area, hit)
	-- Positive local Z points away from the lane. Allow an off-centre
	-- stance behind the bench when a crate or wash blocks the middle.
	for _, x in { 0, -1.8, 1.8 } do
		local point = area * Vector3.new(x, 0, 3.3)
		local foot, normal, material = g.sample(point.X, point.Z)
		if not foot or material.Name == "Water" or normal.Y < 0.97 or math.abs(foot.Y - hit.Y) > 0.8 then
			continue
		end
		local pose = CFrame.new(foot) * area.Rotation
		local supported = true
		for _, offset in { -0.55, 0.55 } do
			local shoe = pose * Vector3.new(offset, 0, 0)
			local contact, _, surface = g.sample(shoe.X, shoe.Z)
			if not contact or surface.Name == "Water" or math.abs(contact.Y - foot.Y) > 0.15 then
				supported = false
				break
			end
		end
		if supported and #workspace:GetPartBoundsInBox(pose * CFrame.new(0, 3.1, 0), Vector3.new(3.6, 6, 3)) == 0 then
			return pose
		end
	end
	return nil
end

-- Offset down the shoulder beyond the storm turnout, outside both the
-- unloading circle and the returning pickup's tailgate. Retry streamed tiles.
local function counter(root, slots, g, hub, remaining)
	local x, z, radius = Freight.zone(slots, hub)
	local nx, nz = table.unpack(shoulders[hub])
	for _, side in { -1, 1 } do
		for _, along in { 25, -25, 38, -38 } do
			local px = x + side * nx * (radius + 5) + along * nz
			local pz = z + side * nz * (radius + 5) - along * nx
			-- Trucks from Strawn sweep across the northwest corner before
			-- aligning with the unload bay. Keep both fallback benches out.
			if hub == 1 and px < x and pz < z then
				continue
			end
			-- The parked buggy faces east. Leave room for the first turn
			-- back toward the interchange before it crosses the north lane.
			if hub == 1 and px > x and pz < z then
				px += 20
			end
			if g.streetReserved and g.streetReserved(px, pz, 9) then
				continue
			end
			local hit, normal, material = g.sample(px, pz)
			if not hit or normal.Y < 0.97 or material.Name == "Water" then
				continue
			end
			local yaw = math.deg(math.atan2(side * nx, side * nz))
			-- Reject washed-out corners even when the middle is nearly flat.
			local supported = true
			for _, w in { -3.6, 3.6 } do
				for _, d in { -1.25, 1.25 } do
					local corner, _, surface = g.sample(px + w * nz + d * nx, pz - w * nx + d * nz)
					if not corner or surface.Name == "Water" or math.abs((corner - hit):Dot(normal)) > 0.42 then
						supported = false
						break
					end
				end
				if not supported then
					break
				end
			end
			if not supported then
				continue
			end
			local area = CFrame.new(hit + Vector3.new(0, 3.5, 0)) * CFrame.Angles(0, math.rad(yaw), 0)
			if #workspace:GetPartBoundsInBox(area, Vector3.new(10, 5, 7)) > 0 then
				continue
			end
			-- Waist-high salvage keeps the buyer visible from the road.
			local bench = g.put(root, "Crate", px, pz, yaw, 0.62, "solid")
			for _, sideOffset in { -2.65, 2.65 } do
				local edge = area * Vector3.new(sideOffset, 0, 0)
				local support, tilt, surface = g.sample(edge.X, edge.Z)
				if support and tilt.Y > 0.97 and surface.Name ~= "Water" and math.abs(support.Y - hit.Y) < 0.5 then
					local barrel = sideOffset < 0
					g.put(bench, if barrel then "StreetBarrel" else "Crate", edge.X, edge.Z, yaw, if barrel then 0.76 else 0.54, "solid")
				end
			end
			bench.Name = "Freight counter " .. hub
			local post = vendorPost(g, area, hit)
			if post then
				bench:SetAttribute("VendorPost", post)
				bench:SetAttribute("VendorHub", hub)
				bench:SetAttribute("VendorStock", remaining)
				bench:AddTag("FreightVendor")
			end
			return bench, hit
		end
	end
	return nil
end

local function stockBoard(bench)
	local board = Instance.new("BillboardGui")
	board.Name = "Stock"
	board.Size = UDim2.fromOffset(245, 50)
	board.StudsOffsetWorldSpace = Vector3.new(0, 6, 0)
	board.MaxDistance = 105
	board.Parent = bench:FindFirstChildWhichIsA("BasePart")
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundColor3 = Color3.fromRGB(45, 35, 28)
	text.BackgroundTransparency = 0.12
	text.TextColor3 = Color3.fromRGB(250, 210, 133)
	text.Font = Enum.Font.GothamMedium
	text.TextSize = 14
	text.Parent = board
	return text
end

function Freight.stalls(root, slots, g, prompt, buy)
	local stands = {}
	return function(hub, offer, remaining, notice)
		local stand = stands[hub]
		if not offer then
			if stand then
				stand.bench:Destroy()
				stands[hub] = nil
			end
			return
		end
		if not stand then
			local bench, position = counter(root, slots, g, hub, remaining)
			if not bench then
				return
			end
			local last = setmetatable({}, { __mode = "k" })
			stand = { bench = bench, text = stockBoard(bench), position = position }
			stands[hub] = stand
			local held = setmetatable({}, { __mode = "k" })
			local key = prompt(bench, "Freight counter", "Buy", function(player)
				local quoted = held[player]
				held[player] = nil
				if quoted and stand.price > quoted then
					return
				end
				if stands[hub] ~= stand or stand.remaining <= 0 then
					return
				end
				local now = os.clock()
				if last[player] and now - last[player] < 0.7 then
					return
				end
				last[player] = now
				buy(player, hub)
			end, 10)
			key.PromptButtonHoldBegan:Connect(function(player)
				held[player] = stand.price
			end)
			key.HoldDuration = 0.9
			key.RequiresLineOfSight = true
			stand.key = key
		end
		if stand.remaining == remaining and stand.price == offer.price and stand.label == offer.label
			and stand.notice == notice and stand.sponsor == offer.sponsor then
			return stand.position
		end
		if stand.remaining ~= nil and stand.remaining ~= remaining then
			stand.bench:SetAttribute("VendorStock", remaining)
		end
		stand.remaining, stand.price, stand.label = remaining, offer.price, offer.label
		stand.notice, stand.sponsor = notice, offer.sponsor
		local rows = if not notice then 0 elseif notice:find("\n", 1, true) then 2 else 1
		stand.text.Parent.Size = UDim2.fromOffset(245, 50 + rows * 18)
		stand.key.Enabled = remaining > 0
		stand.key.ObjectText = string.format("%s / %d left", offer.label, remaining)
		stand.key.ActionText = string.format(if offer.sponsor then "Trust price / %d Caps" else "Buy / %d Caps", offer.price)
		stand.text.Text = string.format(
			"%s  /  %d Caps\n%s  /  Deliver to restock",
			offer.label,
			offer.price,
			if remaining > 0 then remaining .. " left" else "Sold out"
		) .. (if notice then "\n" .. notice else "")
		return stand.position
	end
end

-- Check the foot route and parallel pickup track without touching the heightfield.
local function track(g, x, z, nx, nz, direction, length)
	local dx, dz = direction * nz, -direction * nx
	local sx, sz = x - dx * length, z - dz * length
	local path = {}
	for d = length, 0, -6 do
		local px, pz = x - d * dx, z - d * dz
		local tx, tz = px + nx * 10, pz + nz * 10
		if not dry(g, px, pz) or not dry(g, tx, tz) then
			return
		end
		if g.clearBypass then
			local basis = g.clearBypass(tx, tz, dx, dz, px, pz)
			if not basis then
				return
			end
			table.insert(path, basis)
		end
	end
	return { x = sx, z = sz, dx = dx, dz = dz, path = path, direction = direction, length = length }
end

local function unload(g, marker, x, z, nx, nz, route)
	local tx, tz = x + nx * 10, z + nz * 10
	-- Keep the crate beside the rear quarter, out of the driving line.
	local cx, cz = tx - route.dx * 9 - nx * 7, tz - route.dz * 9 - nz * 7
	if not dry(g, cx, cz) then
		return false
	end
	local yaw = math.deg(math.atan2(-route.dx, -route.dz))
	local truck = g.put(marker, "Pickup", tx, tz, yaw, 0.78, "scatter")
	truck.Name = "Returning freight"
	local path = route.path
	if #path > 1 then
		truck.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		local final = path[#path]
		truck:PivotTo(final)
		local floor = final:ToObjectSpace(truck.FloorPanel.CFrame)
		truck:SetAttribute("BypassFloor", floor)
		truck:SetAttribute("CaravanFrame", floor)
		truck:SetAttribute("CaravanScale", 0.78)
		truck:SetAttribute("CrewNames", "Freight driver")
		truck:AddTag("StaffedCaravan")
		for i, cf in path do
			truck:SetAttribute("BypassPath" .. i, cf)
		end
		truck:SetAttribute("BypassCount", #path)
		truck:SetAttribute("BypassSeconds", (#path - 1) * 0.48)
		truck:SetAttribute("BypassStartAt", workspace:GetServerTimeNow())
		truck:AddTag("BypassTraffic")
	end
	g.put(marker, "Crate", cx, cz, yaw + 12, 0.88, "scatter")
	return true
end

function Freight.detour(root, slots, g, prompt)
	local marker, currentHub, currentDay, repaired, unloaded, preferred
	local markerX, markerZ, step, route
	return function(hub, day, repair, clearedHub, advance)
		local open = hub == 0 and (clearedHub or 0) > 0
		local site = if open then clearedHub else hub
		if marker and (site ~= currentHub or day ~= currentDay or repaired ~= open) then
			marker:Destroy()
			marker, unloaded, markerX, markerZ, step = nil, false, nil, nil, nil
			if site ~= currentHub or day ~= currentDay or not open then
				route = nil
			end
		end
		if site == 0 or (marker and (not open or unloaded)) then
			return markerX, markerZ, step
		end
		local x, z, radius = Freight.zone(slots, site)
		local axis = shoulders[site]
		-- Try both shoulders, then move one truck length along the approach
		-- to clear parked vans. Wide bays also have an inner shoulder.
		local outer = radius - 3
		local lanes = { { outer, 0 }, { -outer, 0 }, { outer, 12 }, { -outer, 12 } }
		if outer > 15 then
			table.insert(lanes, { 15, 0 })
			table.insert(lanes, { -15, 0 })
		end
		if site == 1 then
			-- The market and flyover can occupy both short turnouts. Walk
			-- farther up the same shoulder, retaining all wheel and foot checks.
			table.insert(lanes, { -outer, 48 })
			table.insert(lanes, { outer, 48 })
			table.insert(lanes, { -outer - 12, 48 })
		end
		-- Recheck the surveyed lane first when the freight returns.
		local first = if site == currentHub and day == currentDay then preferred else 1
		for i = 1, #lanes do
			local index = if i == 1 then first elseif i == first then 1 else i
			local offset, along = table.unpack(lanes[index])
			local side = math.sign(offset)
			local nx, nz = side * axis[1], side * axis[2]
			local px = x + axis[1] * offset + axis[2] * along
			local pz = z + axis[2] * offset - axis[1] * along
			if marker then
				unloaded = unload(g, marker, px, pz, nx, nz, route)
				return
			end
			if not dry(g, px, pz) then
				route = nil
				continue
			end
			-- Recheck before parking. Other streamed compounds may have arrived.
			if open and route then
				route = track(g, px, pz, nx, nz, route.direction, route.length)
			end
			for _, length in { 60, 48 } do
				route = route or track(g, px, pz, nx, nz, 1, length) or track(g, px, pz, nx, nz, -1, length)
				if route then
					break
				end
			end
			if not route then
				continue
			end
			local box = g.put(root, "StreetBarrel", px, pz, side * 24, 1.6, "upright")
			currentHub, currentDay, marker, repaired, preferred = site, day, box, open, index
			if open then
				box.Name = "Freight lane open"
				unloaded = unload(g, box, px, pz, nx, nz, route)
				return
			end
			box.Name = "Dust detour"
			local meter = g.put(box, "Meter", route.x, route.z, side * 90, 1.5, "upright")
			meter.Name = "Bypass signal"
			local key, finish
			key = prompt(box, "Storm marker", "Mark bypass / 1 of 2", function()
				if marker ~= box or step ~= 1 then
					return
				end
				step, markerX, markerZ = 2, route.x, route.z
				key.Enabled, finish.Enabled = false, true
				if advance then
					advance(day)
				end
			end, 12)
			finish = prompt(meter, "Bypass signal", "Repair / save 20s today", function()
				if marker == box and step == 2 then
					step = nil
					finish.Enabled = false
					repair(hub, day)
				end
			end, 10)
			key.HoldDuration, finish.HoldDuration = 0.6, 1.8
			key.RequiresLineOfSight, finish.RequiresLineOfSight = true, true
			finish.Enabled = false
			step, markerX, markerZ = 1, px, pz
			return px, pz, step
		end
	end
end

function Freight.install(root, slots, g, prompt)
	for index in trucks do
		local body = pickup(root, slots, index)
		local seat = body and body:FindFirstChild("Cab")
		if seat and seat:IsA("VehicleSeat") then
			body:SetAttribute("FreightCar", index)
			parkedAfter[seat] = 0
			seat:GetPropertyChangedSignal("CFrame"):Connect(function()
				parkedAfter[seat] = os.clock() + 0.2
			end)
		end
	end
	local loaded, cargo, layers, product
	return function(car, hub, loadCount, kind)
		kind = kind or 1
		local count = if loadCount == 2 then 2 else 1
		local body = pickup(root, slots, car)
		if loaded and (loaded ~= body or count ~= layers or product ~= kind) then
			if loaded ~= body then
				loaded:SetAttribute("FreightHub", nil)
			end
			cargo:Destroy()
			loaded, cargo, layers = nil, nil, nil
		end
		if body then
			if not cargo then
				loaded, cargo, layers, product = body, Freight.loadBed(body, count, kind), count, kind
			end
			body:SetAttribute("FreightHub", hub)
		end
	end,
		Freight.detour(root, slots, g, prompt)
end

return Freight
