-- The workshop prompts stay on the server Scrapper. Only its appearance changes.
local run = game:GetService("RunService")
if not run:IsStudio() then
	return
end

local tags = game:GetService("CollectionService")
local tag = "WorkshopActor"
local active
local retryAt = 0

local function nearby(model, limit)
	local camera = workspace.CurrentCamera
	return camera
		and model:IsDescendantOf(workspace)
		and (camera.CFrame.Position - model:GetPivot().Position).Magnitude <= limit
end

local function clear(record)
	for part, value in record.hidden do
		part.LocalTransparencyModifier = value
	end
	if record.part then
		record.part:Destroy()
	end
	if record.actor then
		record.actor:destroy()
	end
end

local function release(record)
	active = nil
	-- In-flight builds own their resources until they return.
	if record.start then
		clear(record)
	end
end

local function load(record)
	local model = record.model
	local ok = pcall(function()
		local build = require(script.Parent.WorkshopMesh)
		if active ~= record then
			return
		end
		record.actor = build()
		-- A stream-out or a quick trip back can replace this request while building.
		if active ~= record or not nearby(model, 120) then
			return
		end
		record.part = record.actor:clone()
		record.part:PivotTo(model:GetPivot())
		record.actor:frame(0)
		if active ~= record or not nearby(model, 120) then
			return
		end
		for _, limb in model:GetChildren() do
			if limb:IsA("BasePart") then
				record.hidden[limb] = limb.LocalTransparencyModifier
				limb.LocalTransparencyModifier = 1
			end
		end
		record.part.Parent = model
		record.start = os.clock()
	end)
	if not ok and active == record then
		retryAt = os.clock() + 60
	end
	if not record.start then
		if active == record then
			active = nil
		end
		clear(record)
	end
end

tags:GetInstanceRemovedSignal(tag):Connect(function(model)
	if active and active.model == model then
		release(active)
	end
end)

local elapsed = 0
run.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 0.1 then
		return
	end
	elapsed = 0
	local record = active
	if record then
		if not nearby(record.model, 120) then
			release(record)
		elseif record.start and not pcall(record.actor.frame, record.actor, os.clock() - record.start) then
			retryAt = os.clock() + 60
			release(record)
		end
	elseif os.clock() >= retryAt then
		for _, model in tags:GetTagged(tag) do
			if nearby(model, 90) then
				active = { model = model, hidden = {} }
				task.spawn(load, active)
				break
			end
		end
	end
end)
