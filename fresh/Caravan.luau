-- CampLedger owns the trip. Only animate the fraction between two ledger ticks.
local players = game:GetService("Players")
local heartbeat = game:GetService("RunService").Heartbeat
local salvage = game:GetService("ServerStorage").Salvage
local source = salvage.Pickup
local scale = 0.82
local span = source:GetAttribute("Span") * scale

local function cloneTruck(names, finish)
	local body = source:Clone()
	body.Name = "County caravan"
	body.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	body.WorldPivot = CFrame.new()
	body:ScaleTo(scale)
	body:SetAttribute("CaravanFrame", body.FloorPanel.CFrame)
	body:SetAttribute("CaravanScale", scale)
	body:SetAttribute("CrewNames", names)
	for _, part in body:GetDescendants() do
		if part:IsA("BasePart") then
			finish(part)
			part.Anchored = true
			part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
		end
	end
	body:AddTag("StaffedCaravan")
	return body
end

local function nearby(marker)
	for _, player in players:GetPlayers() do
		local c = player.Character
		if c and c.Parent then
			local p = c:GetPivot().Position
			if (p.X - marker.X) ^ 2 + (p.Z - marker.Z) ^ 2 <= 800 ^ 2 then
				return true
			end
		end
	end
	return false
end

-- Fold the round trip here, even for odd durations when two consecutive
-- ledger markers coincide and only the ETA changes.
local function road(path, remaining)
	local distance = path[#path].at * (1 - math.abs(1 - 2 * remaining))
	for i = 2, #path do
		local a, b = path[i - 1], path[i]
		if b.at >= distance and b.at > a.at then
			local delta = Vector3.new(b.x - a.x, 0, b.z - a.z)
			local p = Vector3.new(a.x, 0, a.z) + delta * ((distance - a.at) / (b.at - a.at))
			return p, if remaining > 0.5 then delta.Unit else -delta.Unit
		end
	end
	return nil, nil
end

-- Like the player cab, fit the chassis across the axles and wheel track.
-- A missing sample means the tile has not arrived. Never request terrain.
local function fit(g, p, dir)
	local function sample(point)
		local hit, _, material = g.sample(point.X, point.Z)
		return if material ~= Enum.Material.Water then hit else nil
	end
	local center = sample(p)
	if not center then
		return
	end
	local axle = dir * (span.Z * 0.31)
	local across = dir:Cross(Vector3.yAxis) * (span.X * 0.36)
	local front, rear = sample(p + axle), sample(p - axle)
	local left, right = sample(p - across), sample(p + across)
	if not front or not rear or not left or not right then
		return
	end
	local forward = (front - rear).Unit
	local up = (right - left):Cross(forward).Unit
	if up.Y < 0.83 then
		return
	end
	local y = math.max(center.Y, (front.Y + rear.Y) * 0.5, (left.Y + right.Y) * 0.5)
	return CFrame.fromMatrix(Vector3.new(p.X, y, p.Z), forward:Cross(up), up)
end

return function(root, g, ledger, paths, loadBed)
	-- Share one unposed template. Clients seat riders only near the truck.
	local template = salvage.Scrapper:Clone()
	template.Name = "CaravanRider"
	template.Parent = game:GetService("ReplicatedStorage")
	local truck, motion, cargo, missingSince, product
	local function stop()
		if motion then
			motion:Disconnect()
			motion = nil
		end
	end
	local function hide()
		missingSince = nil
		stop()
		if truck then
			cargo = nil
			truck:Destroy()
			truck = nil
		end
	end
	local function sync()
		stop()
		local marker = ledger:GetAttribute("caravan")
		if not marker or not nearby(marker) then
			hide()
			return
		end
		local path = paths[ledger:GetAttribute("freight")]
		local eta, trip = ledger:GetAttribute("eta"), ledger:GetAttribute("trip")
		local function move(seconds)
			local remaining = (eta - seconds) / trip
			local p, dir = road(path, remaining)
			if not p then
				hide()
				return
			end
			local pose = fit(g, if seconds == 0 then marker else p, dir)
			if not pose then
				-- Keep the last supported pose across a short gap, never extrapolate.
				missingSince = missingSince or os.clock()
				if os.clock() - missingSince >= 0.35 then
					hide()
				end
				return
			end
			missingSince = nil
			truck = truck or cloneTruck(ledger:GetAttribute("crewDrivers") or "", g.finishCaravan)
			truck:PivotTo(pose)
			local kind = ledger:GetAttribute("cargo") or 1
			if cargo and (remaining <= 0.5 or product ~= kind) then
				cargo:Destroy()
				cargo = nil
			end
			if remaining > 0.5 and not cargo then
				cargo = loadBed(truck, 1, kind)
				product = kind
			end
			if not truck.Parent then
				truck.Parent = root
			end
		end
		move(0)
		if truck then
			local elapsed, last = 0, 0
			motion = heartbeat:Connect(function(dt)
				elapsed += dt
				if elapsed >= 1 then
					stop()
					move(1)
				elseif elapsed - last >= 1 / 20 then
					last = elapsed
					move(elapsed)
				end
			end)
		end
	end
	local connections = {}
	local function destroy()
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
		hide()
		template:Destroy()
	end
	-- Restoring another trip can preserve the ETA. Read the entire manifest
	-- after Commerce finishes publishing its attributes, once per update.
	local pending = false
	local function changed()
		if pending then
			return
		end
		pending = true
		task.defer(function()
			pending = false
			if connections[1] then
				sync()
			end
		end)
	end
	for _, name in { "eta", "trip", "freight", "cargo" } do
		table.insert(connections, ledger:GetAttributeChangedSignal(name):Connect(changed))
	end
	-- Crew-only updates must not restart the interpolation clock.
	table.insert(connections, ledger:GetAttributeChangedSignal("crewDrivers"):Connect(function()
		if truck then
			truck:SetAttribute("CrewNames", ledger:GetAttribute("crewDrivers") or "")
		end
	end))
	table.insert(connections, ledger.Destroying:Once(destroy))
	table.insert(connections, root.Destroying:Once(destroy))
	sync()
end
