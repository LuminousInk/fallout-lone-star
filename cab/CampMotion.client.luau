-- One local clock for streamed camp posts. All joints use basis-local +Z.
local tags = game:GetService("CollectionService")
local run = game:GetService("RunService")
local turn = CFrame.Angles
local crew = {}
local link
local clock = 0

local function pose(r, dt)
	local t = clock + r.seed
	local sway = math.sin(t * 1.25)
	local scan = math.sin(t * 0.65)
	local left, right, bendL, bendR, tilt, twist = 0.08, 0.09, 0.18, 0.15, 0.04, 0
	if r.role == "Workshop" then
		local active = if r.model:GetAttribute("Working") then 1 else 0
		r.work += (active - r.work) * (1 - math.exp(-6 * dt))
		-- Look down and turn a piece between both hands while the press runs.
		local grip = math.sin(t * 5) * r.work
		tilt += 0.31 * r.work
		left += 0.46 * r.work + grip * 0.09
		right += 0.48 * r.work - grip * 0.12
		bendL += 0.85 * r.work - grip * 0.13
		bendR += 0.83 * r.work + grip * 0.15
		twist = 0.32 * r.work
	elseif r.role == "Driver" then
		-- Signal toward the loading lane, letting the arm settle between calls.
		local signal = math.max(0, math.sin(t * 0.83)) ^ 4
		left += signal * 1.13
		bendL += signal * 0.32
		scan *= 1.65
	else
		-- Militia and allied watch follow a wide, slow arc along the approach.
		scan *= 2.7
		bendR += 0.28
	end
	local j = r.joints
	j.Head.Transform = turn(tilt + 0.032 * sway, 0.2 * scan, 0)
	j.LeftUpperArm.Transform = turn(-left - 0.025 * sway, 0, 0.07)
	j.RightUpperArm.Transform = turn(-right + 0.025 * sway, 0, -0.07)
	j.LeftLowerArm.Transform = turn(-bendL, -twist, -twist)
	j.RightLowerArm.Transform = turn(-bendR, twist, twist)
	j.LeftHand.Transform = turn(0, twist * sway, 0)
	j.RightHand.Transform = turn(0, -twist * sway, 0)
end

local function update(dt)
	clock += dt
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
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
			if count < 7 then
				continue
			end
			r.joints = joints
			r.role = model:GetAttribute("PostRole")
			r.seed = model:GetAttribute("PostSeed") or 0
		end
		if (camera.CFrame.Position - model.UpperTorso.CFrame.Position).Magnitude <= 180 then
			pose(r, dt)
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
	crew[model] = nil
	if link and not next(crew) then
		link:Disconnect()
		link = nil
	end
end)
for _, model in tags:GetTagged("CampCrew") do
	add(model)
end
