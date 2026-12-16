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
	local yard = slot and root:FindFirstChild(slots[slot].key)
	return yard and yard:FindFirstChild("Pickup")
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

function Freight.loadBed(body, count)
	local cargo = Instance.new("Folder")
	cargo.Name = "Truck freight"
	local scale = body:GetScale()
	local source = game:GetService("ServerStorage").Salvage.Crate
	-- Pickup kit coordinates. The rear glass ends at +3.93, tailgate at +11.4.
	local height = source:GetAttribute("Span").Y * 0.86
	for layer = 0, (if count == 2 then 1 else 0) do
		for _, x in { -1.65, 1.65 } do
			for _, z in { 6, 9.3 } do
				local crate = source:Clone()
				crate.WorldPivot = CFrame.new()
				crate:ScaleTo(scale * 0.86)
				for _, part in crate:GetDescendants() do
					if part:IsA("BasePart") then
						part.Anchored = true
						part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
					end
				end
				crate:PivotTo(body:GetPivot() * CFrame.new(Vector3.new(x, 5.12 + layer * height, z) * scale))
				crate.Parent = cargo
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

-- Reuse the parked pickup, with cargo being unloaded beside its tailgate.
-- Parent the whole stop to the marker so day rollover also removes freight.
local function unload(g, marker, x, z, nx, nz)
	local tx, tz = x + nx * 10, z + nz * 10
	local cx, cz = tx - nz * 12, tz + nx * 12
	if not dry(g, tx, tz) or not dry(g, cx, cz) then
		return false
	end
	for _, sign in { -1, 1 } do
		if not dry(g, tx + sign * nz * 7, tz - sign * nx * 7) or not dry(g, tx + sign * nx * 4, tz + sign * nz * 4) then
			return false
		end
	end
	local yaw = math.deg(math.atan2(-nz, nx))
	local truck = g.put(marker, "Pickup", tx, tz, yaw, 0.78, "scatter")
	truck.Name = "Returning freight"
	g.put(marker, "Crate", cx, cz, yaw + 12, 0.88, "scatter")
	return true
end

function Freight.detour(root, slots, g, prompt)
	local marker, currentHub, currentDay, repaired, unloaded, preferred
	local markerX, markerZ
	return function(hub, day, repair, clearedHub)
		local open = hub == 0 and (clearedHub or 0) > 0
		local site = if open then clearedHub else hub
		if marker and (site ~= currentHub or day ~= currentDay or repaired ~= open) then
			marker:Destroy()
			marker, unloaded, markerX, markerZ = nil, false, nil, nil
		end
		if site == 0 or (marker and (not open or unloaded)) then
			return markerX, markerZ
		end
		local x, z, radius = Freight.zone(slots, site)
		local axis = shoulders[site]
		local first = if site == currentHub and day == currentDay then preferred else 1
		for _, side in { first, -first } do
			local nx, nz = side * axis[1], side * axis[2]
			local px, pz = x + nx * (radius - 3), z + nz * (radius - 3)
			if marker then
				unloaded = unload(g, marker, px, pz, nx, nz)
				return
			end
			if not dry(g, px, pz) then
				continue
			end
			local box = g.put(root, "Mail", px, pz, side * 24, 1.6, "upright")
			currentHub, currentDay, marker, repaired, preferred = site, day, box, open, side
			if open then
				box.Name = "Freight lane open"
				unloaded = unload(g, box, px, pz, nx, nz)
				return
			end
			box.Name = "Dust detour"
			local key = prompt(box, "Storm marker", "Mark bypass / save 20s today", function()
				if marker == box then
					repair(hub, day)
				end
			end, 14)
			key.HoldDuration = 1.8
			key.RequiresLineOfSight = true
			markerX, markerZ = px, pz
			return px, pz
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
	local loaded, cargo, layers
	return function(car, hub, loadCount)
		local count = if loadCount == 2 then 2 else 1
		local body = pickup(root, slots, car)
		if loaded and (loaded ~= body or count ~= layers) then
			if loaded ~= body then
				loaded:SetAttribute("FreightHub", nil)
			end
			cargo:Destroy()
			loaded, cargo, layers = nil, nil, nil
		end
		if body then
			if not cargo then
				loaded, cargo, layers = body, Freight.loadBed(body, count), count
			end
			body:SetAttribute("FreightHub", hub)
		end
	end,
		Freight.detour(root, slots, g, prompt)
end

return Freight
