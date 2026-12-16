-- The workshop prompts stay on the server Scrapper. Only its appearance changes.
local run = game:GetService("RunService")

local tags = game:GetService("CollectionService")
local player = game:GetService("Players").LocalPlayer
local tag = "WorkshopActor"
local active
local retryAt, backoff = 0, 3
local function retry(now)
	retryAt = now + backoff
	backoff = math.min(60, backoff * 3)
end
-- This is one stationary workshop. Camera culling and streaming must not
-- count as the player leaving it, or reset the greeting cooldown.
local greetedAt
local nextGreeting = 0

local function greeting(record, now)
	if not greetedAt and (not record or not record.start) then
		return nil
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if greetedAt and root and (root.Position - greetedAt).Magnitude > 24 then
		greetedAt = nil
	end
	if not record or not record.start then
		return nil
	end
	local human = character and character:FindFirstChildOfClass("Humanoid")
	local duration = record.actor.greetingSeconds
	if not root or not human or human.Health <= 0 or human.Sit or human.SeatPart or not duration then
		record.greeting = nil
		return nil
	end
	local position = record.model:GetPivot().Position
	if not greetedAt and (root.Position - position).Magnitude <= 14 then
		greetedAt = position
		if now >= nextGreeting then
			nextGreeting = now + 25
			record.greeting = now
		end
	end
	if record.greeting and now - record.greeting < duration then
		return now - record.greeting
	end
	record.greeting = nil
	return nil
end

-- The imported mesh looks down local +Z. Keep the original foot anchor
-- while turning toward a nearby visitor, then ease back toward the yard.
local function animate(record, now, wave, dt)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local human = character and character:FindFirstChildOfClass("Humanoid")
	local target = 0
	if root and human and human.Health > 0 and not human.Sit and not human.SeatPart then
		local offset = record.basis:PointToObjectSpace(root.Position)
		if offset.Magnitude <= 18 then
			target = if offset.X^2 + offset.Z^2 < 1 then record.yaw else math.atan2(offset.X, offset.Z)
		end
	end
	local turn = (target - record.yaw + math.pi) % (2 * math.pi) - math.pi
	if math.abs(turn) > 0.002 then
		local limit = math.rad(180) * math.min(dt, 0.15)
		record.yaw += math.clamp(turn, -limit, limit)
		record.part:PivotTo(record.basis * CFrame.Angles(0, record.yaw, 0))
	end
	record.actor:frame(now - record.start, wave)
end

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
		record.basis, record.yaw = model:GetPivot(), 0
		record.part:PivotTo(record.basis)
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
		retry(os.clock())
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
	local interval = elapsed
	elapsed = 0
	local record = active
	local now = os.clock()
	if record and not nearby(record.model, 120) then
		release(record)
		return
	end
	local wave = greeting(record, now)
	if record then
		if record.start then
			if not pcall(animate, record, now, wave, interval) then
				retry(now)
				release(record)
			elseif now - record.start >= 3 then
				backoff = 3
			end
		end
	elseif now >= retryAt then
		for _, model in tags:GetTagged(tag) do
			if nearby(model, 90) then
				active = { model = model, hidden = {} }
				task.spawn(load, active)
				break
			end
		end
	end
end)
