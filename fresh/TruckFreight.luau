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

function Freight.loadBed(body)
	local cargo = Instance.new("Folder")
	cargo.Name = "Truck freight"
	local scale = body:GetScale()
	local source = game:GetService("ServerStorage").Salvage.Crate
	-- Pickup kit coordinates. The rear glass ends at +3.93, tailgate at +11.4.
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
			crate:PivotTo(body:GetPivot() * CFrame.new(Vector3.new(x, 5.12, z) * scale))
			crate.Parent = cargo
		end
	end
	cargo.Parent = body
	return cargo
end

function Freight.install(root, slots)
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
	local loaded, cargo
	return function(car, hub)
		local body = pickup(root, slots, car)
		if loaded and loaded ~= body then
			loaded:SetAttribute("FreightHub", nil)
			cargo:Destroy()
			loaded, cargo = nil, nil
		end
		if body then
			if not cargo then
				loaded, cargo = body, Freight.loadBed(body)
			end
			body:SetAttribute("FreightHub", hub)
		end
	end
end

return Freight
