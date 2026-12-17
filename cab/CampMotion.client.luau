-- One local clock for streamed camp posts. All joints use basis-local +Z.
local tags = game:GetService("CollectionService")
local run = game:GetService("RunService")
local storage = game:GetService("ReplicatedStorage")
local turn = CFrame.Angles
-- Keep the server rig visible until its streamed cosmetic replacement is ready.
local display = require(script.Parent.WorkerDisplay)
local crew = {}
-- Retain one position per resident across replacement of the server rig.
local strides = {}
local link
local clock = 0

-- Pathfinding is cosmetic and happens only on a recent change of post.
-- The server has already placed the worker safely at the destination.
local function travel(r, origin)
	local path = game:GetService("PathfindingService"):CreatePath({
		AgentRadius = 2,
		AgentHeight = 6,
		AgentCanJump = false,
		WaypointSpacing = 3,
	})
	local ok = pcall(function()
		path:ComputeAsync(origin, r.home.Position)
	end)
	local points = ok and path.Status == Enum.PathStatus.Success and path:GetWaypoints()
	path:Destroy()
	if crew[r.model] ~= r then
		return
	end
	r.pending = nil
	if not r.model:GetAttribute("WalkStart") or not points or #points < 2 or (points[#points].Position - r.home.Position).Magnitude > 2 then
		r.root.CFrame = r.home * r.rest
		if r.stride then
			r.stride.pos = r.home.Position
		end
		return
	end
	r.points, r.index, r.pos = points, 2, origin
end

local function walk(r, dt)
	local distance = math.min(dt, 0.1) * 8
	local target = if r.index == #r.points then r.home.Position else r.points[r.index].Position
	local delta = target - r.pos
	local step = math.min(distance, delta.Magnitude)
	if step > 0 then
		r.pos += delta.Unit * step
		if r.stride then
			r.stride.pos = r.pos
		end
		local yaw = math.atan2(delta.X, delta.Z)
		r.root.CFrame = CFrame.new(r.pos) * turn(0, yaw, 0) * r.rest
		r.phase += step * 1.35
		r.walked += step
	end
	if step >= delta.Magnitude then
		r.index += 1
		if r.index > #r.points then
			r.points = nil
			r.root.CFrame = r.home * r.rest
		end
	end
end

-- A recent defense overrides the standing order, including emergency
-- diversions. Use server time so walking into camp cannot replay a call.
local directions = { -Vector3.xAxis, Vector3.zAxis, Vector3.xAxis }
local cues = { "WestWatchAt", "SouthWatchAt", "EastWatchAt" }
local function watchCue(ledger)
	if not ledger or (ledger:GetAttribute("active") or 0) <= 0 then
		return nil, 0
	end
	local lane, age = ledger:GetAttribute("watchLane"), 1.15
	local now = workspace:GetServerTimeNow()
	for i, key in cues do
		local stamp = ledger:GetAttribute(key)
		if stamp and now - stamp < age and now >= stamp then
			lane, age = i, now - stamp
		end
	end
	return directions[lane], math.clamp(math.min(age * 5, (1.15 - age) * 3), 0, 1)
end

local function pose(r, dt, lossAge, direction, call, recovery)
	local t = clock + r.seed
	local sway = math.sin(t * 1.25)
	local scan = math.sin(t * 0.65)
	local left, right, bendL, bendR, tilt, twist = 0.08, 0.09, 0.18, 0.15, 0.04, 0
	if r.role == "Workshop" then
		local active = if not r.points and not r.pending and r.model:GetAttribute("Working") then 1 else 0
		r.work += (active - r.work) * (1 - math.exp(-6 * dt))
		-- The fallback lead has no baked porter clips. Keep both hands on
		-- the same lift when packing, alternate reaches at the sorting rack.
		local stop = r.model:GetAttribute("LineStop")
		local grip = math.sin(t * 5) * r.work
		tilt += 0.31 * r.work
		if stop == 3 then
			local lift = (0.5 - math.cos(t * 3) * 0.5) * r.work
			left += 0.38 * r.work + lift * 0.36
			right += 0.37 * r.work + lift * 0.36
			bendL += 0.48 * r.work + lift * 0.24
			bendR += 0.51 * r.work + lift * 0.24
			tilt -= lift * 0.19
			twist = 0.15 * r.work
		elseif stop == 1 then
			left += 0.51 * r.work + grip * 0.25
			right += 0.50 * r.work - grip * 0.25
			bendL += 0.56 * r.work - grip * 0.28
			bendR += 0.59 * r.work + grip * 0.28
			scan += 0.8 * grip
		else
			left += 0.46 * r.work + grip * 0.09
			right += 0.48 * r.work - grip * 0.12
			bendL += 0.85 * r.work - grip * 0.13
			bendR += 0.83 * r.work + grip * 0.15
			twist = 0.32 * r.work
		end
	elseif r.role == "Militia" then
		-- Brace the patch with one hand and work the fastening with the other.
		local active = if not r.points and not r.pending and r.model:GetAttribute("Patching") then 1 else 0
		r.work += (active - r.work) * (1 - math.exp(-7 * dt))
		local stroke = math.sin(t * 9) * r.work
		scan *= 2.7 - 2.5 * r.work
		tilt += 0.36 * r.work
		left += 0.62 * r.work
		bendL += 0.65 * r.work
		right += 0.54 * r.work + 0.16 * stroke
		bendR += 0.28 + 0.49 * r.work - 0.32 * stroke
		twist = 0.26 * r.work
	elseif r.role == "Recovery" then
		-- Ease out of the sling pose in the last ten seconds of treatment.
		-- The shared countdown also covers late arrivals and a second patient.
		local target = if recovery and recovery > 0 then math.clamp((11 - recovery) / 10, 0, 1) else 0
		local ready = r.ready or target
		ready += (target - ready) * (1 - math.exp(-4 * dt))
		r.ready = ready
		scan *= 0.25 + ready * 0.7
		tilt, twist = 0.32 + 0.035 * sway - ready * 0.28, 0.44 * (1 - ready)
		left, right = 0.23 - ready * 0.15, 0.16 - ready * 0.07
		bendL, bendR = 1.17 - ready * 0.99, 1.38 - ready * (1.13 + 0.11 * sway)
	elseif r.role == "Driver" then
		-- Signal toward the loading lane, letting the arm settle between calls.
		local signal = math.max(0, math.sin(t * 0.83)) ^ 4
		left += signal * 1.13
		bendL += signal * 0.32
		scan *= 1.65
	elseif r.faction then
		-- Bring a hand up to the ear, then lower the head while listening.
		-- Stagger the posts and use server time so streaming never restarts the cue.
		local age = if lossAge then lossAge - (r.faction - 1) * 0.42 else -1
		local listen = math.clamp(math.min(age * 2, (6 - age) * 1.5), 0, 1)
		local bow = math.clamp(math.min(age - 4, (15 - age) / 3), 0, 1)
		scan *= 2.7 - 2.4 * math.max(listen, bow)
		right += listen * 0.87
		bendR += 0.28 + listen * 1.87
		tilt += listen * 0.13 + bow * 0.38
		r.work = bow
	else
		scan *= 2.7
		bendR += 0.28
	end
	if (r.faction or r.role == "Militia") and not r.points and not r.pending then
		local yaw = 0
		if direction and not r.model:GetAttribute("Patching") then
			local localDir = r.home:VectorToObjectSpace(direction)
			yaw = math.atan2(localDir.X, localDir.Z)
			scan *= 0.16
			if r.faction then
				right += call * 0.9
				bendR += call * 1.75
			else
				left += call * 1.33
			end
		end
		if yaw ~= (r.watchYaw or 0) then
			local prior = r.watchYaw or 0
			local angle = prior + (yaw - prior) * (1 - math.exp(-9 * dt))
			if math.abs(angle - yaw) < 0.002 then
				angle = yaw
			end
			r.watchYaw = if angle ~= 0 then angle else nil
			r.root.CFrame = r.home * turn(0, angle, 0) * r.rest
		end
	end
	local j = r.joints
	local stride = if r.points then math.sin(r.phase) else 0
	if r.points or r.pending then
		left, right = 0.09 - stride * 0.36, 0.09 + stride * 0.36
		bendL, bendR, tilt, twist, scan = 0.34, 0.34, 0.04, 0, 0
	end
	j.UpperTorso.Transform = turn(0.018 * sway + r.work * 0.14, scan * 0.08 + stride * 0.1, 0.024 * sway)
	j.LeftUpperLeg.Transform = turn(-stride * 0.46, 0, 0)
	j.RightUpperLeg.Transform = turn(stride * 0.46, 0, 0)
	local lift = if r.points then math.cos(r.phase) * 0.55 else 0
	j.LeftLowerLeg.Transform = turn(math.max(lift, 0), 0, 0)
	j.RightLowerLeg.Transform = turn(math.max(-lift, 0), 0, 0)
	j.LeftFoot.Transform = turn(-math.max(lift, 0) * 0.6, 0, 0)
	j.RightFoot.Transform = turn(-math.max(-lift, 0) * 0.6, 0, 0)
	j.Head.Transform = turn(tilt + 0.032 * sway, 0.2 * scan, 0)
	j.LeftUpperArm.Transform = turn(-left - 0.025 * sway, 0, 0.07)
	j.RightUpperArm.Transform = turn(-right + 0.025 * sway, 0, -0.07)
	j.LeftLowerArm.Transform = turn(-bendL, -twist, -twist)
	j.RightLowerArm.Transform = turn(-bendR, twist, twist)
	j.LeftHand.Transform = turn(0, twist * sway, 0)
	j.RightHand.Transform = turn(0, -twist * sway, 0)
end

local function clearPlate(r)
	if r.plate then
		r.plate:Destroy()
		r.plate, r.plateName, r.plateRole = nil, nil, nil
	end
end

-- The porter can leave the server rig behind at the press. Follow the
-- visible body, but keep the plate on the rig so a skin swap won't delete it.
local stations = { "Sorting", "Processing", "Packing" }
local function identify(r, cameraPosition)
	local target = if r.workerVisible then r.display.part else r.model.UpperTorso
	local range = (target.CFrame.Position - cameraPosition).Magnitude
	if range > 24 then
		clearPlate(r)
		return
	end
	local name = r.model:GetAttribute("ResidentName")
	if not name or r.role == "Recovery" or r.model:GetAttribute("Patching") then
		clearPlate(r)
		return
	end
	local plate = r.plate
	if not plate then
		if range > 18 then
			return
		end
		plate = Instance.new("BillboardGui")
		plate.Name = "ResidentPlate"
		plate.AlwaysOnTop = false
		plate.MaxDistance = 18
		plate.Size = UDim2.fromOffset(184, 19)
		local text = Instance.new("TextLabel")
		text.BackgroundTransparency = 0.38
		text.BackgroundColor3 = Color3.fromRGB(40, 35, 29)
		text.TextColor3 = Color3.fromRGB(255, 226, 166)
		text.Font = Enum.Font.GothamMedium
		text.TextSize = 12
		text.Size = UDim2.fromScale(1, 1)
		text.Parent = plate
		plate.Parent = r.root
		r.plate = plate
	end
	if plate.Adornee ~= target then
		plate.Adornee = target
		plate.StudsOffsetWorldSpace = Vector3.new(0, if r.workerVisible then 3.55 else 2.6, 0)
	end
	local role = r.role
	if role == "Workshop" and not r.points and not r.pending then
		local stop = r.model:GetAttribute("LineStop")
		local porter = r.workerVisible and r.display.porter
		if stop and not r.model:GetAttribute("Working") then
			role = "Paused"
		elseif porter and porter.box then
			role = "Carrying"
		elseif stop and (not porter or (not porter.nextIndex and porter.index == stop)) then
			role = stations[stop] or role
		end
	end
	if r.plateName ~= name or r.plateRole ~= role then
		plate.TextLabel.Text = name .. "  /  " .. role
		r.plateName, r.plateRole = name, role
	end
end

local function update(dt)
	clock += dt
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local ledger = storage:FindFirstChild("CampLedger")
	local loss = ledger and ledger:GetAttribute("watchLossAt")
	local lossAge = if loss and (ledger:GetAttribute("active") or 0) == 0 then workspace:GetServerTimeNow() - loss else nil
	local direction, call = watchCue(ledger)
	for model, r in crew do
		if not r.joints then
			local joints = {}
			local count = 0
			for _, joint in model:GetDescendants() do
				if joint:IsA("Motor6D") then
					joints[joint.Parent.Name] = joint
					count += 1
				end
			end
			if count < 14 then
				continue
			end
			r.joints = joints
			r.role = model:GetAttribute("PostRole")
			r.faction = model:GetAttribute("WatchFaction")
			r.seed = model:GetAttribute("PostSeed") or 0
			r.root, r.home = model.HumanoidRootPart, model:GetAttribute("PostBasis")
			r.rest = r.home:ToObjectSpace(r.root.CFrame)
			local origin, start = model:GetAttribute("WalkFrom"), model:GetAttribute("WalkStart")
			if
				origin
				and start
				and workspace:GetServerTimeNow() - start < 2
				and (camera.CFrame.Position - origin).Magnitude < 150
			then
				local name = model:GetAttribute("ResidentName")
				if name then
					local prior = strides[name]
					if prior and prior.start == model:GetAttribute("PriorWalk") and (prior.goal - origin).Magnitude < 0.1 then
						origin = prior.pos
					end
					r.stride = { start = start, goal = r.home.Position, pos = origin }
					strides[name] = r.stride
				end
				r.pending = true
				r.phase, r.walked = 0, 0
				r.root.CFrame = (r.home.Rotation + origin) * r.rest
				task.spawn(travel, r, origin)
			end
		end
		if r.points or r.pending then
			if r.model:GetAttribute("WalkStart") then
				if r.points then
					walk(r, dt)
				end
			else
				-- Checkpoint restore cancelled the transfer mid-stride.
				r.points, r.pending = nil, nil
				if r.stride then
					r.stride.pos = r.home.Position
				end
				r.root.CFrame = r.home * r.rest
			end
		end
		local distance = (camera.CFrame.Position - model.UpperTorso.CFrame.Position).Magnitude
		if r.display or model:GetAttribute("WorkerSkin") then
			display.update(r, distance, clock)
		end
		if distance <= 45 or r.plate then
			identify(r, camera.CFrame.Position)
		end
		if distance <= 180 and not r.workerVisible then
			local recovery = r.role == "Recovery" and ledger and ledger:GetAttribute("recovery")
			pose(r, dt, lossAge, direction, call, recovery)
		elseif r.watchYaw then
			r.root.CFrame = r.home * r.rest
			r.watchYaw = nil
		end
	end
end
local function add(model)
	crew[model] = { model = model, work = 0 }
	if not link then
		link = run.PreSimulation:Connect(update)
	end
end
tags:GetInstanceAddedSignal("CampCrew"):Connect(add)
tags:GetInstanceRemovedSignal("CampCrew"):Connect(function(model)
	if crew[model] then
		local r = crew[model]
		if r.watchYaw and r.root.Parent then
			r.root.CFrame = r.home * r.rest
		end
		clearPlate(r)
		display.release(crew[model])
	end
	crew[model] = nil
	if link and not next(crew) then
		link:Disconnect()
		link = nil
	end
end)
for _, model in tags:GetTagged("CampCrew") do
	add(model)
end
