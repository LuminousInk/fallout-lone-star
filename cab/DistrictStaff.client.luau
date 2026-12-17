-- Animate the existing anchored Scrapper kit in its own space. Local +Z is
-- forward even for the patient, whose entire rig is rotated onto the cot.
local tags = game:GetService("CollectionService")
local run = game:GetService("RunService")
local player = game:GetService("Players").LocalPlayer
local storage = game:GetService("ReplicatedStorage")
local tag = "DistrictStaff"
local turn = CFrame.Angles
local Look = require(script.Parent.DistrictLook)
-- Reuse the licensed civilian and profession clips. Avoid the local
-- merchant's outfit. Patients, lookouts and marshals need custom poses.
local stock = {
	["Recorder examiner"] = "PilotStock",
	["Fleet mechanic"] = "MechanicStock",
	Courier = "CourierStock",
	["Radio operator"] = "SignalStock",
	["Ward medic"] = "MedicStock",
	["Dock operator"] = "OperatorStock",
	Sorter = "SorterStock",
	["Tank operator"] = "FireStock",
	Dispatcher = "DispatcherStock",
	["Tire hand"] = "MechanicStock",
	["Shipping clerk"] = "ClerkStock",
	Attendant = "ChefStock",
	Traveler = "VendorStock1",
	Arrival = "VendorStock2",
	["Evacuee 1"] = "VendorStock4",
	["Evacuee 2"] = "VendorStock3",
	["Freight porter"] = "SorterStock",
	Loader = "MechanicStock",
}
local profiles = {
	["Ward medic"] = "care",
	["Ward patient"] = "rest",
	["Dock operator"] = "console",
	["Recorder examiner"] = "console",
	["Fleet mechanic"] = "repair",
	["Tire hand"] = "repair",
	["Evacuee 1"] = "wait",
	["Evacuee 2"] = "wait",
	["Radio operator"] = "radio",
	Lookout = "scan",
	Courier = "dispatch",
	Sorter = "sort",
	Loader = "sort",
	["Tank operator"] = "console",
	Dispatcher = "dispatch",
	Marshal = "signal",
	["Shipping clerk"] = "dispatch",
	["Freight porter"] = "sort",
	Attendant = "care",
	Traveler = "wait",
	Arrival = "wait",
}

local function bind(model)
	if model:GetAttribute("DistrictRole") == "Reserve guard" then
		return { kind = "reserve", basis = model:GetPivot(), joints = {}, attention = 0, gaze = 0 }
	end
	local kind = profiles[model:GetAttribute("DistrictRole")]
	if not kind then
		return
	end
	local basis = model:GetPivot()
	local torso = model:FindFirstChild("UpperTorso")
	if not torso or (torso.CFrame.Position - basis.Position).Magnitude > 10 then
		return
	end
	local joints = {}
	local function joint(name, fraction)
		local limb = model:FindFirstChild(name)
		if not limb or not limb:IsA("BasePart") then
			return false
		end
		local motor = limb:FindFirstChildWhichIsA("Motor6D")
		if not limb.Anchored and not motor then return false end
		local rest = limb.CFrame
		local origin = rest.Position + basis.UpVector * (limb.Size.Y * fraction)
		local pivot = basis.Rotation + origin
		joints[name] = { limb = limb, motor = motor, rest = rest, pivot = pivot, inverse = pivot:Inverse() }
		return true
	end
	if not joint("UpperTorso", -0.45) or not joint("Head", -0.39) then
		return
	end
	for _, side in { "Left", "Right" } do
		if
			not joint(side .. "UpperArm", 0.39)
			or not joint(side .. "LowerArm", 0.41)
			or not joint(side .. "Hand", 0.36)
		then
			return
		end
	end
	return {
		kind = kind,
		stock = stock[model:GetAttribute("DistrictRole")],
		joints = joints,
		basis = basis,
		gaze = 0,
		attention = 0,
		wave = 0,
		faction = model:GetAttribute("DistrictFaction"),
		seed = (basis.X * 0.73 + basis.Z * 0.29) % 13,
	}
end

local function reset(actor)
	Look.release(actor)
	actor.greeting, actor.facing = nil, nil
	for _, j in actor.joints do
		if j.motor then
			j.motor.Transform = CFrame.identity
		elseif j.limb.Parent and j.limb.Anchored then
			j.limb.CFrame = j.rest
		end
	end
	actor.active = false
end

local function move(j, parent, rotation)
	local delta = parent * j.pivot * rotation * j.inverse
	if j.motor then
		j.motor.Transform = rotation
	elseif j.limb.Anchored then
		j.limb.CFrame = delta * j.rest
	end
	return delta
end

local function pose(actor, model, time, dt, visitor, riding, ledger, distance)
	local kind = actor.kind
	if kind == "console" and model:GetAttribute("PriorityOrders") == 0 then
		kind = "wait"
	end
	local localPos = visitor and actor.basis:PointToObjectSpace(visitor)
	local signal = kind == "signal" and riding
	local attentive = localPos and localPos.Z > 0 and localPos.Magnitude < (if signal then 65 else 16)
	local blend = 1 - math.exp(-dt * 4)
	actor.attention += ((if attentive then 1 else 0) - actor.attention) * blend
	local yaw = if attentive then math.clamp(math.atan2(localPos.X, localPos.Z), -0.8, 0.8) else 0
	actor.gaze += (yaw - actor.gaze) * blend
	if kind == "reserve" then
		if attentive and localPos.Magnitude < 12 then
			actor.greeting = actor.greeting or time
		elseif not localPos or localPos.Magnitude > 19 then
			actor.greeting = nil
		end
		local age = actor.greeting and time - actor.greeting
		Look.update(actor, model, "ReserveStock", time, distance, actor.gaze, if age and age < 1.5 then age else nil)
		actor.active = true
		return
	end
	local t = time + actor.seed
	local breath, sweep = math.sin(t * 1.65), math.sin(t * 0.72)
	local cycle = (0.5 + 0.5 * math.sin(t * 2.5)) ^ 2
	local lean, twist, nod, scan = 0.015 * breath, 0.04 * sweep, 0.02 * breath, 0.25 * sweep
	local left, right, elbowL, elbowR, spread = 0.05, 0.06, 0.14, 0.14, 0.055
	if kind == "rest" then
		lean, twist, nod, scan = 0.022 * breath, 0, 0, 0.07 * sweep
		left, right, elbowL, elbowR = 0.015, 0.015, 0.06, 0.06
	elseif kind == "sort" then
		lean += 0.21 * cycle
		twist = 0.38 * sweep
		left, right, elbowL, elbowR = 0.24 + 0.38 * cycle, 0.3 + 0.33 * cycle, 0.81 - 0.26 * cycle, 0.76 - 0.22 * cycle
		nod = 0.27
	elseif kind == "repair" then
		lean += 0.29
		nod = 0.31
		left, right, elbowL, elbowR = 0.42, 0.38, 0.56, 0.69 + 0.22 * math.sin(t * 6)
	elseif kind == "console" then
		nod, scan = 0.19, 0.12 * sweep
		right, elbowR = 0.43 + 0.28 * cycle, 0.94 - 0.18 * cycle
		elbowL = 0.54
	elseif kind == "radio" then
		local listen = math.clamp(0.65 + 0.8 * sweep, 0, 1)
		right, elbowR, nod = 0.55 * listen, 0.2 + 2.08 * listen, 0.09 * listen
	elseif kind == "scan" then
		scan, twist, nod = 0.69 * sweep, 0.32 * sweep, 0.14
	elseif kind == "signal" then
		actor.wave += ((if riding and attentive then 1 else 0) - actor.wave) * blend
		local wave = actor.wave
		right, elbowR, spread = 0.12 + wave * (1.55 + 0.32 * math.sin(5 * t)), 0.3 + wave * 0.62, 0.09 + 0.18 * wave
		scan = 0.54 * sweep
	elseif kind == "care" then
		lean += 0.16 * cycle
		nod, left, elbowL, elbowR = 0.23, 0.22 + 0.28 * cycle, 0.61, 0.7
	elseif kind == "dispatch" then
		elbowL, right, elbowR, nod = 1.15, 0.31 + 0.62 * actor.attention, 0.55, 0.22
	else
		elbowL, nod, twist = 0.32 + 0.13 * sweep, 0.14, 0.12 * sweep
	end
	local hostile = false
	if kind ~= "rest" then
		scan = scan * (1 - actor.attention) + actor.gaze
		nod *= 1 - actor.attention
		-- At close range a trusted crew acknowledges the player once per
		-- approach. A rival signature overrides any banked trust immediately.
		if not localPos or localPos.Magnitude > 22 then
			actor.greeting = nil
		elseif ledger and actor.faction and localPos.Magnitude < 16 and localPos.Z > 0 then
			if ledger:GetAttribute("feud" .. actor.faction) then
				hostile = true
				scan = if localPos.X >= 0 then -0.72 else 0.72
				nod = 0.14
				actor.greeting = nil
			elseif (ledger:GetAttribute("trust" .. actor.faction) or 0) >= 3 then
				actor.greeting = actor.greeting or time
				local age = time - actor.greeting
				if age < 1 then
					nod += 0.32 * math.sin(age * math.pi) ^ 2
				end
			else
				actor.greeting = nil
			end
		end
	end
	if actor.stock then
		local facing = if hostile then scan else actor.gaze
		actor.facing = (actor.facing or 0) + (facing - (actor.facing or 0)) * blend
		local age = actor.greeting and time - actor.greeting
		-- Staff signal at intervals while working. Exhausted Wattz orders
		-- switch the operator to wait, and rivals get no helpful gesture.
		if not hostile and not attentive and kind ~= "wait" then
			age = t % 7
		end
		Look.update(actor, model, actor.stock, time, distance, actor.facing, age)
		if actor.look and actor.look.part then
			-- Skip the eight hidden limb writes. Resume the authored pose
			-- immediately when the cosmetic mesh releases or fails.
			actor.active = true
			return
		end
	end
	local j = actor.joints
	local chest = move(j.UpperTorso, CFrame.identity, turn(lean, twist, 0))
	move(j.Head, chest, turn(nod, scan, 0))
	local l = move(j.LeftUpperArm, chest, turn(-left, 0, spread))
	local r = move(j.RightUpperArm, chest, turn(-right, 0, -spread))
	l = move(j.LeftLowerArm, l, turn(-elbowL, 0, 0))
	r = move(j.RightLowerArm, r, turn(-elbowR, 0, 0))
	if j.LeftHand.limb.Anchored then j.LeftHand.limb.CFrame = l * j.LeftHand.rest end
	if j.RightHand.limb.Anchored then j.RightHand.limb.CFrame = r * j.RightHand.rest end
	actor.active = true
end

local staff, pulse = {}, nil
local time, elapsed = 0, 0
local function step(dt)
	time += dt
	elapsed += dt
	if elapsed < 1 / 20 then
		return
	end
	local camera = workspace.CurrentCamera
	local ledger = storage:FindFirstChild("CampLedger")
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local human = character and character:FindFirstChildOfClass("Humanoid")
	local visitor = root and human and human.Health > 0 and root.Position
	local riding = human and human.SeatPart and human.SeatPart:IsA("VehicleSeat")
	for model, actor in staff do
		-- Streamed tags may arrive before a role, limb or final world pivot.
		-- Never animate from an unfinished origin or require a second tag.
		if not actor.pending and actor.joints.Head and not actor.joints.Head.motor and not actor.joints.Head.limb.Anchored then
			reset(actor)
			actor = bind(model) or { pending = time }
			staff[model] = actor
		end
		if actor.pending then
			if time < actor.pending then
				continue
			end
			actor = bind(model) or { pending = time + 0.5 }
			staff[model] = actor
			if actor.pending then
				continue
			end
		elseif not actor.active and (model:GetPivot().Position - actor.basis.Position).Magnitude > 1 then
			staff[model] = { pending = time }
			continue
		end
		local distance = if camera then (actor.basis.Position - camera.CFrame.Position).Magnitude else math.huge
		if distance < 140 and model:IsDescendantOf(workspace) then
			pose(actor, model, time, elapsed, visitor, riding, ledger, distance)
		elseif actor.active then
			reset(actor)
		end
	end
	elapsed = 0
end
local function add(model)
	if staff[model] then
		return
	end
	staff[model] = bind(model) or { pending = time }
	if not pulse then
		pulse = run.Heartbeat:Connect(step)
	end
end
local function remove(model)
	local actor = staff[model]
	if actor and actor.active then
		reset(actor)
	end
	staff[model] = nil
	if pulse and not next(staff) then
		pulse:Disconnect()
		pulse = nil
	end
end
local added = tags:GetInstanceAddedSignal(tag):Connect(add)
local removed = tags:GetInstanceRemovedSignal(tag):Connect(remove)
for _, model in tags:GetTagged(tag) do
	add(model)
end
script.Destroying:Once(function()
	added:Disconnect()
	removed:Disconnect()
	for model in staff do
		remove(model)
	end
end)
