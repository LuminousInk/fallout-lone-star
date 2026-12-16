--!nonstrict
local input = Instance.new("RemoteEvent")
input.Name = "CabInput"
input.Parent = game:GetService("ReplicatedStorage")
local cars = {}
local Recall = require(script.Parent.Recall)
local landing = require(script.Parent.RescueSite)
local Players = game:GetService("Players")
local Run = require(script.Parent.LastExitRun)
local V, F = Vector3.new, CFrame.new
local function activeCharacter(player)
	local char = player.Character
	if player.Parent == Players and char and char.Parent then
		return char
	end
	return nil
end
-- Only the server picks a door and a supported landing. An occupied curb
-- or a drop on one side leaves the other side available.
local function leave(player, char, h, seat)
	for driver, car in cars do
		if not table.find(car.seats, seat) then
			continue
		end
		local now = os.clock()
		if now < (car.exitAfter[seat] or 0) then
			return
		end
		car.exitAfter[seat] = now + 0.45
		local cf = car.body:GetPivot()
		local door = cf:PointToObjectSpace(seat.Position)
		local side = if door.X < 0 then -1 else 1
		local right = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z).Unit
		local back = right:Cross(Vector3.yAxis)
		local width = car.span.X / 2 + 2.75
		local offsets = {}
		for _, sign in { side, -side } do
			local step = right * (sign * width - door.X)
			table.insert(offsets, step)
			table.insert(offsets, step + back * 4)
			table.insert(offsets, step - back * 4)
		end
		local point = landing(seat.Position, { char, car.body }, offsets)
		if not point then
			input:FireClient(player, "exitBlocked", seat)
			return
		end
		local root = h.RootPart
		if not root or root.Anchored then
			return
		end
		if seat == driver then
			car.speed, car.gas, car.turn = 0, 0, 0
		end
		local weld = seat:FindFirstChild("SeatWeld")
		if weld and weld:IsA("Weld") and weld.Part1 and weld.Part1:IsDescendantOf(char) then
			weld:Destroy()
		end
		h.Sit = false
		-- Keep replicated seat physics from snapping an exiting client
		-- back onto the roof while the SeatWeld removal is in flight.
		root.Anchored = true
		local destination = CFrame.lookAt(point, point - back)
		char:PivotTo(destination)
		input:FireClient(player, "land", seat, char, destination)
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		task.delay(0.35, function()
			if root.Parent == char then
				root.Anchored = false
			end
		end)
		return
	end
end
input.OnServerEvent:Connect(function(player, gas, turn)
	local char = activeCharacter(player)
	local h = char and char:FindFirstChildOfClass("Humanoid")
	local seat = h and h.SeatPart
	if gas == "exit" then
		if seat and seat == turn and seat.Occupant == h and h.Health > 0 then
			leave(player, char, h, seat)
		end
		return
	end
	local car = seat and cars[seat]
	if
		not car
		or seat.Occupant ~= h
		or h.Health <= 0
		or typeof(gas) ~= "number"
		or typeof(turn) ~= "number"
		or not (math.abs(gas) <= 1 and math.abs(turn) <= 1)
	then
		return
	end
	if os.clock() - car.time < 0.03 then
		return
	end
	car.time, car.gas, car.turn = os.clock(), gas, turn
end)
local function halt(car, reason)
	car.speed = 0
	if car.body:GetAttribute("Obstacle") ~= reason then
		car.body:SetAttribute("Obstacle", reason)
	end
end
-- Only the driving lanes count as elevated road. A short ray from wheel height
-- allows traffic below the interchange without snapping onto the overpass.
local tags = game:GetService("CollectionService")
local surface = RaycastParams.new()
surface.FilterType = Enum.RaycastFilterType.Include
local function updateDecks()
	local include = tags:GetTagged("CountyDeck")
	table.insert(include, workspace.Terrain)
	surface.FilterDescendantsInstances = include
end
tags:GetInstanceAddedSignal("CountyDeck"):Connect(updateDecks)
tags:GetInstanceRemovedSignal("CountyDeck"):Connect(updateDecks)
updateDecks()
local function road(x, z, y)
	local hit = workspace:Raycast(V(x, y + 3, z), V(0, -8, 0), surface)
	if hit then
		return hit.Position, hit.Instance ~= workspace.Terrain
	end
	return nil
end
-- Fit both the intended step and any deflection to the same running surface.
local function fit(car, cf, nextPos, dir)
	local p, onDeck = road(nextPos.X, nextPos.Z, cf.Y)
	if not p then
		return nil, "No ground"
	end
	if math.abs(p.Y - cf.Y) > 2 or math.max(math.abs(p.X), math.abs(p.Z)) > 8140 then
		return nil, "Slope"
	end
	local front = road(p.X + dir.X * car.axle, p.Z + dir.Z * car.axle, p.Y)
	local rear = road(p.X - dir.X * car.axle, p.Z - dir.Z * car.axle, p.Y)
	if not front or not rear then
		return nil, "No ground"
	end
	if math.abs(front.Y - rear.Y) > car.axle then
		return nil, "Axle clearance"
	end
	local forward = (front - rear).Unit
	-- A single voxel face can tilt sharply at an asphalt seam. Fit the
	-- suspension to the axle and wheel track while keeping the step limit.
	local across = dir:Cross(Vector3.yAxis) * (car.size.X * 0.42)
	local left = road(p.X - across.X, p.Z - across.Z, p.Y)
	local outer = road(p.X + across.X, p.Z + across.Z, p.Y)
	if not left or not outer then
		return nil, "No ground"
	end
	local n = (outer - left):Cross(forward).Unit
	if n.Y < 0.83 then
		return nil, "Cross slope"
	end
	-- Damp side-to-side roll within the springs' travel only after the
	-- original ground checks. Both normal and glancing steps still test
	-- the full cab at the final pose, with the original axle pitch.
	if car.suspension then
		local roll = math.abs(n:Dot(across))
		local blend = math.min(0.38, 0.32 / math.max(roll, 0.001))
		n = n:Lerp(Vector3.yAxis, blend).Unit
	end
	local right = forward:Cross(n).Unit
	local target =
		CFrame.fromMatrix(V(p.X, math.max(p.Y, (front.Y + rear.Y) * 0.5), p.Z), right, right:Cross(forward).Unit)
	return target, nil, p, onDeck
end

-- A long wall has a usable tangent along its broad face. Reject end caps,
-- small props and head-on impacts, even when the driver holds the throttle.
local function glance(hit, cf, delta)
	local wall, size = hit.CFrame, hit.Size
	local alongX = size.X > size.Z
	local axis = if alongX then wall.RightVector else wall.LookVector
	local span = if alongX then size.X else size.Z
	if span < 12 or math.abs(axis.Y) > 0.24 or delta.Magnitude < 0.001 then
		return nil
	end
	local tangent = V(axis.X, 0, axis.Z).Unit
	local normal = V(tangent.Z, 0, -tangent.X)
	local relative = cf.Position - wall.Position
	if math.abs(relative:Dot(tangent)) >= span * 0.5 then
		return nil
	end
	if relative:Dot(normal) < 0 then
		normal = -normal
	end
	local into = -delta:Dot(normal)
	if into <= 0 or into > delta.Magnitude * 0.52 then
		return nil
	end
	return cf.Position + tangent * delta:Dot(tangent) + normal * math.min(0.16, into)
end

local function step(car, dt)
	local cf = car.body:GetPivot()
	local heading = CFrame.Angles(0, car.yaw, 0)
	local maximum = car.driverSeat.MaxSpeed
	local speed = car.speed + (car.gas * maximum - car.speed) * math.min(1, dt * 4)
	if math.abs(speed) < 0.03 then
		car.speed = 0
		return
	end
	local steer = 1.18
	if car.suspension then
		-- Keep a tighter turn on uneven ground without a highway bonus.
		steer += math.clamp((1 - cf.UpVector.Y) * 4, 0, 0.2)
	end
	local yaw = car.yaw - car.turn * dt * math.clamp(speed / 11, -1, 1) * steer
	local dir = CFrame.Angles(0, yaw, 0).LookVector
	local nextPos = cf.Position + heading.LookVector * speed * dt
	local target, reason, p, onDeck = fit(car, cf, nextPos, dir)
	if not target then
		halt(car, reason)
		return
	end
	local hit = workspace:GetPartBoundsInBox(target * F(0, 3.3, 0), car.size, car.query)[1]
	if hit then
		local slide = glance(hit, cf, nextPos - cf.Position)
		if slide then
			-- Do not rotate a corner through the contact. The new footprint
			-- must be clear of every obstacle, including the original one.
			yaw = car.yaw
			target, reason, p, onDeck = fit(car, cf, slide, heading.LookVector)
		end
		if not slide or not target or workspace:GetPartBoundsInBox(target * F(0, 3.3, 0), car.size, car.query)[1] then
			halt(car, reason or hit.Name)
			return
		end
		speed *= 0.85
	end
	if car.body:GetAttribute("Obstacle") then
		car.body:SetAttribute("Obstacle", nil)
	end
	Recall.record(car, target, yaw)
	car.body:PivotTo(target)
	Run.step(car, p, onDeck, workspace:GetServerTimeNow())
	car.yaw, car.speed = yaw, speed
end
game:GetService("RunService").Heartbeat:Connect(function(dt)
	for seat, car in cars do
		if car.driver ~= seat.Occupant then
			Run.cancel(car)
			car.driver = seat.Occupant
			car.speed, car.gas, car.turn, car.time = 0, 0, 0, 0
			car.emptySince = nil
		end
		if os.clock() >= car.nextPoll then
			car.nextPoll = os.clock() + 1
			local _, notice = Recall.poll(car, Players:GetPlayers(), os.clock())
			car.bay.Enabled = notice ~= nil
			if notice then
				car.status.Text = car.body.Name .. "  /  " .. notice
			end
		end
		if not seat.Occupant then
			car.speed = 0
			car.gas = 0
			car.turn = 0
			continue
		end
		if os.clock() - car.time > 0.4 then
			car.gas = 0
			car.turn = 0
		end
		if
			car.resultUntil and workspace:GetServerTimeNow() >= car.resultUntil
			or car.run and workspace:GetServerTimeNow() - car.run.start > 75
		then
			Run.cancel(car)
		end
		step(car, math.min(0.05, dt))
	end
end)
return function(body, g, scale, yaw)
	local base = body:GetPivot()
	local span = body:GetAttribute("Span") * scale
	local query = OverlapParams.new()
	query.FilterType = Enum.RaycastFilterType.Exclude
	query.FilterDescendantsInstances = { body }
	query.RespectCanCollide = true
	query.MaxParts = 1
	-- Keep the original weathered finish for restoration and kit swaps.
	local trim = {}
	for _, p in body:GetChildren() do
		local name = p.Name
		if name == "hood" or name == "roof" or name:match("_wheel_trim$") or name:match("_fender$") then
			trim[p] = p.Color
		end
		p.CanCollide = false
		p.CanQuery = false
	end
	local frame = Instance.new("Part")
	frame.Anchored = true
	frame.Transparency = 1
	frame.CanTouch = false
	frame.CastShadow = false
	frame.Size = V(span.X * 0.86, 1, span.Z * 0.88)
	frame.CFrame = base * F(0, 1.4, 0)
	frame.Parent = body
	local seats = {}
	local home = { cf = base, yaw = math.rad(yaw) }
	local recovery = Instance.new("ProximityPrompt")
	recovery.ActionText = "Recover vehicle"
	recovery.ObjectText = body.Name
	recovery.KeyboardKeyCode = Enum.KeyCode.R
	recovery.GamepadKeyCode = Enum.KeyCode.ButtonY
	recovery.HoldDuration = 1.5
	recovery.Enabled = false
	recovery.RequiresLineOfSight = false
	recovery.MaxActivationDistance = span.Z / 2 + 5
	recovery.Parent = frame
	for _, id in { "VehicleSeat", "SeatFR", "SeatRL", "SeatRR" } do
		local drive = id == "VehicleSeat"
		local seat = if drive then Instance.new("VehicleSeat") else Instance.new("Seat")
		seat.Name = if drive then "Cab" else "Passenger"
		seat.Size = V(1.75, 0.3, 1.8)
		seat.Transparency = 1
		seat.Anchored = true
		seat.CanCollide = false
		seat.CanTouch = false
		seat.CanQuery = false
		seat.CastShadow = false
		-- The imported pickup seat marker is on the cushion. Roblox's
		-- SeatWeld adds its own rise, pushing adult heads through the roof.
		local cushion = if body.Name == "Pickup" then 0.36 else 0
		seat.CFrame = base * F(body:GetAttribute(id) * scale - V(0, cushion, 0))
		seat.Parent = body
		table.insert(seats, seat)
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = if drive then "Drive" else "Ride"
		prompt.ObjectText = body.Name
		prompt.RequiresLineOfSight = false
		prompt.MaxActivationDistance = 7
		-- Keep a nearby passenger seat from stealing the driver's input.
		prompt.KeyboardKeyCode = if drive then Enum.KeyCode.E else Enum.KeyCode.F
		prompt.GamepadKeyCode = if drive then Enum.KeyCode.ButtonX else Enum.KeyCode.ButtonB
		prompt.UIOffset = Vector2.new(0, if drive then -38 else 38)
		prompt.Parent = seat
		prompt.Triggered:Connect(function(player)
			local char = activeCharacter(player)
			local h = char and char:FindFirstChildOfClass("Humanoid")
			if
				h
				and h.Health > 0
				and not h.SeatPart
				and not (h.RootPart and h.RootPart.Anchored)
				and not seat.Occupant
				and (char:GetPivot().Position - seat.Position).Magnitude < 9
			then
				seat:Sit(h)
			end
		end)
		seat:GetPropertyChangedSignal("Occupant"):Connect(function()
			prompt.Enabled = not seat.Occupant
			if seat.Occupant then
				recovery.Enabled = false
			end
			local ignore = { body }
			for _, s in body:GetChildren() do
				if (s:IsA("Seat") or s:IsA("VehicleSeat")) and s.Occupant then
					table.insert(ignore, s.Occupant.Parent)
				end
			end
			query.FilterDescendantsInstances = ignore
		end)
		if drive then
			seat.HeadsUpDisplay = false
			-- One server-set limit drives both the anchored cab and its dashboard.
			local function tune()
				local kit = body:GetAttribute("FleetUpgrade")
				for panel, baseColor in trim do
					local tint
					if kit == true and (panel.Name == "hood" or panel.Name == "roof") then
						tint = Color3.fromRGB(155, 61, 39)
					elseif kit == "Hauler" and panel.Name:match("_fender$") then
						tint = Color3.fromRGB(198, 133, 40)
					elseif kit == "Suspension" and panel.Name:match("_wheel_trim$") then
						tint = Color3.fromRGB(65, 139, 130)
					end
					panel.Color = if tint then baseColor:Lerp(tint, 0.76) else baseColor
				end
				local label = if kit == true
					then "Tuned"
					elseif kit == "Hauler" or kit == "Suspension" then kit
					else "Stock"
				local kitSpeed = if kit == true then 51 elseif kit == "Hauler" then 40 else 45
				seat.MaxSpeed = if body:GetAttribute("RaceCircuit") == true then kitSpeed * 11 / 10 else kitSpeed
				local car = cars[seat]
				car.suspension = kit == "Suspension"
				car.speed = math.clamp(car.speed, -seat.MaxSpeed, seat.MaxSpeed)
				prompt.ObjectText = string.format("%s / %s / %.3g studs/s", body.Name, label, seat.MaxSpeed)
			end
			-- The vehicle may stream out. Keep the return notice at its home
			-- so the crew knows to step aside instead of waiting in the bay.
			local anchor = Instance.new("Part")
			anchor.Name = body.Name .. " bay"
			anchor.Transparency = 1
			anchor.Anchored = true
			anchor.CanCollide, anchor.CanQuery, anchor.CanTouch, anchor.CastShadow = false, false, false, false
			anchor.Size = V(0.2, 0.2, 0.2)
			anchor.CFrame = home.cf * F(0, 5, 0)
			local bay = Instance.new("BillboardGui")
			bay.Size = UDim2.fromOffset(232, 30)
			bay.MaxDistance = 45
			bay.Enabled = false
			bay.Parent = anchor
			local status = Instance.new("TextLabel")
			status.Size = UDim2.fromScale(1, 1)
			status.BackgroundColor3 = Color3.fromRGB(37, 34, 29)
			status.BackgroundTransparency = 0.15
			status.TextColor3 = Color3.fromRGB(255, 211, 138)
			status.TextSize = 13
			status.Font = Enum.Font.GothamMedium
			status.BorderSizePixel = 0
			status.Parent = bay
			anchor.Parent = body.Parent
			cars[seat] = {
				bay = bay,
				status = status,
				driverSeat = seat,
				body = body,
				seats = seats,
				exitAfter = {},
				home = home,
				last = home,
				span = span,
				road = road,
				cancel = Run.cancel,
				radius = recovery.MaxActivationDistance,
				nextPoll = 0,
				retry = 0,
				prompt = recovery,
				g = g,
				query = query,
				yaw = math.rad(yaw),
				size = V(span.X * 0.85, 3.8, span.Z * 0.91),
				axle = span.Z * 0.31,
				speed = 0,
				time = 0,
				gas = 0,
				turn = 0,
			}
			body:GetAttributeChangedSignal("FleetUpgrade"):Connect(tune)
			body:GetAttributeChangedSignal("RaceCircuit"):Connect(tune)
			tune()
			recovery.Triggered:Connect(function(player)
				local car = cars[seat]
				if
					car
					and recovery.Enabled
					and activeCharacter(player)
					and Recall.recover(car, player, Players:GetPlayers(), os.clock())
				then
					recovery.Enabled = false
				end
			end)
			body.Destroying:Once(function()
				cars[seat] = nil
				anchor:Destroy()
			end)
		end
	end
end
