-- Animate streamed attackers locally. Distance drives foot timing at any wave speed.
local tags = game:GetService("CollectionService")
local run = game:GetService("RunService")
local rigs = {}
local tickLink
local turn = CFrame.Angles
local function animate(dt)
	local eye = workspace.CurrentCamera
	if not eye then
		return
	end
	for model, r in rigs do
		local pos = model:GetPivot().Position
		if (eye.CFrame.Position - pos).Magnitude > 550 then
			continue
		end
		local delta = (pos - r.last).Magnitude
		r.last = pos
		r.target += math.min(delta, 4) * 0.93 / r.scale
		r.step += (r.target - r.step) * (1 - math.exp(-18 * dt))
		local t = r.step
		local swing = math.sin(t)
		local j = r.joints
		j.UpperTorso.Transform = turn(0.16, 0.14 * swing, 0.06 * math.cos(t))
		j.Head.Transform = turn(-0.11 + 0.042 * math.cos(2 * t), -0.1 * swing, 0)
		for i, leg in r.sides do
			local dir = if i == 1 then 1 else -1
			local reach = dir * swing
			local lift = math.max(0, dir * math.cos(t))
			leg.thigh.Transform = turn(-0.35 * reach - 0.31 * lift, 0, 0)
			leg.shin.Transform = turn(0.08 + 0.68 * lift, 0, 0)
			leg.foot.Transform = turn(0.26 * reach - 0.27 * lift, 0, 0)
			leg.arm.Transform = turn(0.36 * reach - 0.18, 0, dir * 0.13)
			leg.elbow.Transform = turn(-0.47 - 0.19 * lift, 0, 0)
		end
	end
end
local function add(model)
	local j = {}
	local count = 0
	for _, m in model:GetDescendants() do
		if m:IsA("Motor6D") then
			j[m.Parent.Name] = m
			count += 1
		end
	end
	-- Tags can arrive a frame before the replicated joints.
	if count < 14 then
		task.delay(0.1, function()
			if model:IsDescendantOf(workspace) and model:HasTag("FieldRunner") and not rigs[model] then
				add(model)
			end
		end)
		return
	end
	local sides = {}
	for i, s in { "Left", "Right" } do
		sides[i] = {
			thigh = j[s .. "UpperLeg"],
			shin = j[s .. "LowerLeg"],
			foot = j[s .. "Foot"],
			arm = j[s .. "UpperArm"],
			elbow = j[s .. "LowerArm"],
		}
	end
	local seed = model:GetAttribute("Stride") or 0
	rigs[model] = {
		scale = model:GetAttribute("StrideScale") or 1,
		step = seed,
		target = seed,
		last = model:GetPivot().Position,
		joints = j,
		sides = sides,
	}
	if not tickLink then
		tickLink = run.PreSimulation:Connect(animate)
	end
end
tags:GetInstanceAddedSignal("FieldRunner"):Connect(add)
tags:GetInstanceRemovedSignal("FieldRunner"):Connect(function(model)
	rigs[model] = nil
	if tickLink and not next(rigs) then
		tickLink:Disconnect()
		tickLink = nil
	end
end)
for _, model in tags:GetTagged("FieldRunner") do
	add(model)
end
