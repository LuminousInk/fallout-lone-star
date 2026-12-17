-- Animate streamed attackers locally. Distance drives foot timing at any wave speed.
local tags = game:GetService("CollectionService")
local run = game:GetService("RunService")
local rigs = {}
local tickLink
local turn = CFrame.Angles
-- Distance still sets phase. Longer strides cover more ground per cycle.
-- The Wrecker and Brute brace their plated right arm instead of pumping it.
local gaits = {
	Scrapper = { stride = 1, lean = 0.16, roll = 0.06, pump = 0.36, brace = 0 },
	Runner = { stride = 1.16, lean = 0.31, roll = 0.04, pump = 0.54, brace = 0 },
	Brute = { stride = 0.94, lean = 0.19, roll = 0.10, pump = 0.30, brace = 0.45 },
	Wrecker = { stride = 1.04, lean = 0.28, roll = 0.08, pump = 0.42, brace = 0.78 },
	Colossus = { stride = 0.87, lean = 0.21, roll = 0.14, pump = 0.21, brace = 0 },
	Scrapjaw = { stride = 0.83, lean = 0.12, roll = 0.09, pump = 0.19, brace = 0.4 },
	Bullhorn = { stride = 0.92, lean = 0.09, roll = 0.11, pump = 0.25, brace = 0.9 },
}
local samplePose = require(script.Parent.KeyPoses)
local function animate(dt)
	local eye = workspace.CurrentCamera
	if not eye then
		return
	end
	for model, r in rigs do
		local pos = model:GetPivot().Position
		local delta = pos - r.last
		r.last = pos
		if (eye.CFrame.Position - pos).Magnitude > 550 then
			continue
		end
		local gait = r.gait
		local travel = math.sqrt(delta.X * delta.X + delta.Z * delta.Z)
		r.target += math.min(travel, 4) * 0.93 / (r.scale * gait.stride)
		r.step += (r.target - r.step) * (1 - math.exp(-18 * dt))
		-- Bridge server pose updates, then plant both feet during a stun.
		r.still = if travel > 0.003 then 0 else r.still + dt
		local moving = if r.still < 0.12 then 1 else 0
		r.weight += (moving - r.weight) * (1 - math.exp(-14 * dt))
		local swing = math.sin(r.step) * r.weight
		local transfer = math.cos(r.step) * r.weight
		local j = r.joints
		local lean = gait.lean * (0.65 + 0.35 * r.weight)
		j.UpperTorso.Transform = turn(lean, 0.14 * swing, gait.roll * transfer)
		j.Head.Transform =
			turn(-0.7 * lean + 0.042 * math.cos(2 * r.step) * r.weight, -0.1 * swing, -0.5 * gait.roll * transfer)
		for i, leg in r.sides do
			local dir = if i == 1 then 1 else -1
			local reach = dir * swing
			local lift = math.max(0, dir * transfer)
			local brace = if i == 2 then gait.brace else 0
			leg.thigh.Transform = turn((-0.35 * reach - 0.31 * lift) * gait.stride, 0, 0)
			leg.shin.Transform = turn(0.08 + 0.68 * lift * gait.stride, 0, 0)
			leg.foot.Transform = turn((0.26 * reach - 0.27 * lift) * gait.stride, 0, 0)
			leg.arm.Transform = turn(gait.pump * reach * (1 - brace) - 0.18 - 0.28 * brace, 0, dir * 0.13)
			leg.elbow.Transform = turn(-0.47 - 0.19 * lift - 0.31 * brace, 0, 0)
		end
		if r.weight>0.01 and r.gait==gaits.Scrapper then
			samplePose("R15 Zombie Walk",r.step/(2*math.pi),j,0.6*r.weight)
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
		gait = gaits[model:GetAttribute("Role")] or gaits.Scrapper,
		weight = 0,
		still = 0.12,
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
