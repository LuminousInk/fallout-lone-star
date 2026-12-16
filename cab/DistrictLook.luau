-- The authored rig owns all prompts. Hide only its 15 body parts once a
-- replacement has loaded successfully and is ready to render.
local Look = {}
local body = { Head = true, UpperTorso = true, LowerTorso = true }
for _, side in { "Left", "Right" } do
	for _, name in { "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot" } do
		body[side .. name] = true
	end
end

local function dispose(view)
	for part, initial in view.hidden do
		part.LocalTransparencyModifier = initial
	end
	if view.part then
		view.part:Destroy()
	end
	if view.mesh then
		view.mesh:destroy()
	end
end

function Look.release(actor)
	local view = actor.look
	actor.look = nil
	-- A yielded build owns cleanup until it resumes.
	if view and not view.loading then
		dispose(view)
	end
end

local function render(actor, view, time, yaw, greetingAge)
	view.part:PivotTo(actor.basis * CFrame.Angles(0, yaw, 0))
	view.mesh:frame(time - view.start, greetingAge)
	view.last = time
end

local function load(actor, model, view)
	local function current()
		return actor.look == view and model:IsDescendantOf(workspace)
	end
	local ok = pcall(function()
		local data = require(script.Parent[view.name])
		local build = require(script.Parent.WorkshopMesh)
		if not current() then
			return
		end
		local reserve = view.name == "ReserveStock"
		view.mesh = build(data, nil, if reserve then 9 else nil)
		if not current() then
			return
		end
		view.part = view.mesh:clone()
		render(actor, view, view.time, view.yaw, view.greeting)
		for _, limb in (if reserve then model:GetDescendants() else model:GetChildren()) do
			if (reserve or body[limb.Name]) and limb:IsA("BasePart") then
				view.hidden[limb] = limb.LocalTransparencyModifier
				limb.LocalTransparencyModifier = 1
			end
		end
		view.part.Parent = model
	end)
	view.loading = false
	if not ok or not current() then
		if actor.look == view then
			actor.look = nil
			if not ok then
				actor.lookRetry = view.time + 60
			end
		end
		dispose(view)
	end
end

function Look.update(actor, model, stockName, time, distance, yaw, greetingAge)
	local view = actor.look
	if view and (view.name ~= stockName or distance > 95 or not model:IsDescendantOf(workspace)) then
		Look.release(actor)
		return
	end
	if not view then
		if not stockName or distance > 75 or time < (actor.lookRetry or 0) or not model:IsDescendantOf(workspace) then
			return
		end
		view = { hidden = {}, loading = true, name = stockName, start = time }
		actor.look = view
		view.time, view.yaw, view.greeting = time, yaw, greetingAge
		task.spawn(load, actor, model, view)
	elseif view.loading then
		view.time, view.yaw, view.greeting = time, yaw, greetingAge
	elseif time - view.last >= (if distance < 45 then 0.06 else 0.18) then
		if not pcall(render, actor, view, time, yaw, greetingAge) then
			actor.lookRetry = time + 60
			Look.release(actor)
		end
	end
end

return Look
