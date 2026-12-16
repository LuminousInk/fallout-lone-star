-- Cosmetic only. The original server rig keeps ownership of movement and interaction.
local build = require(script.Parent.WorkerMesh)
local Porter = require(script.Parent.Porter)
local display = {}
local retryAt = {}

local function clear(record)
	if record.porter then
		Porter.clear(record.porter)
	end
	for part, value in record.hidden do
		part.LocalTransparencyModifier = value
	end
	if record.part then
		record.part:Destroy()
	end
	if record.mesh then
		record.mesh:destroy()
	end
end

function display.release(r)
	local record = r.display
	r.display, r.workerVisible = nil, false
	if record and not record.loading then
		clear(record)
	end
end

local function place(r, record, clock)
	if r.drone then
		local t = (clock or 0) + r.seed
		local lift = 2.6 + math.sin(t * 2.4) * 0.15
		record.part:PivotTo(r.home * CFrame.new(0, lift, 0) * CFrame.Angles(0, math.sin(t) * 0.3, 0))
		return
	end
	record.root = r.root.CFrame
	record.part:PivotTo(record.root * r.rest:Inverse())
end

local function load(r, record, name)
	local ok = pcall(function()
		local data = require(script.Parent[name])
		if r.display ~= record then
			return
		end
		record.mesh = build(data, if r.drone then 1.8 else nil)
		if r.display ~= record then
			return
		end
		local part = record.mesh:clone()
		record.part = part
		place(r, record)
		for _, limb in r.model:GetDescendants() do
			if limb:IsA("BasePart") then
				record.hidden[limb] = limb.LocalTransparencyModifier
				limb.LocalTransparencyModifier = 1
			end
		end
		part.Parent = r.model
		r.workerVisible = true
	end)
	record.loading = false
	if r.display ~= record then
		clear(record)
	elseif not ok then
		retryAt[name] = os.clock() + 60
		display.release(r)
	end
end

function display.update(r, distance, clock)
	local record = r.display
	local name = r.model:GetAttribute("WorkerSkin")
	if distance > 120 or (record and record.name ~= name) then
		if record then
			display.release(r)
		end
		return
	end
	if not record then
		if name and distance <= 90 and os.clock() >= (retryAt[name] or 0) then
			if
				name == "WorkerMale"
				or name == "WorkerFemale"
				or name == "DriverFarmer"
				or (r.drone and name == "FactoryDroneData")
			then
				record = { hidden = {}, loading = true, name = name }
				r.display = record
				task.spawn(load, r, record, name)
			end
		end
		return
	end
	if record.loading then
		return
	end
	local clip = if r.points then 2 elseif r.model:GetAttribute("Working") then 3 else 1
	if r.drone then
		clip = r.model:GetAttribute("ShiftMode") or 1
		place(r, record, clock)
	end
	if not r.drone and not r.points and name == "WorkerMale" and r.model:GetAttribute("Aisle1") then
		local stop = r.model:GetAttribute("LineStop")
		local epoch = r.model:GetAttribute("LineEpoch")
		if record.porter and record.epoch ~= epoch then
			Porter.clear(record.porter)
			record.porter, record.root = nil, nil
			record.clip = nil
		end
		if stop and not record.porter and (r.root.CFrame.Position - (r.home * r.rest).Position).Magnitude < 0.1 then
			record.porter = Porter.new(r.model, r.home, clock)
			record.epoch = epoch
		end
		if record.porter then
			clip = Porter.update(record.porter, stop, r.model:GetAttribute("Working"), clock)
		end
	end
	if record.clip ~= clip then
		record.clip, record.start = clip, clock
	end
	-- A failed asynchronous path snaps the underlying torso to its post
	-- without ever entering the walking state.
	if not r.drone and record.root ~= r.root.CFrame then
		place(r, record)
	end
	local elapsed = clock - record.start
	-- The baked farmer travels 3.65 studs per 1.25 s source cycle.
	-- Drive his feet by path length, including turns and partial steps.
	if clip == 2 and name == "DriverFarmer" then
		elapsed = (r.walked or 0) * 1.25 / 3.65
	end
	if record.porter and (clip == 4 or clip == 2) then
		elapsed = record.porter.distance / 7
	end
	if clip == 3 and not r.drone then
		-- Pause between loads, staggering the press crew.
		elapsed = (elapsed + math.abs(r.seed) % 3) % 4
		if elapsed >= 1.25 then
			clip = 1
		end
	end
	local ok, _, frame = pcall(record.mesh.frame, record.mesh, clip, elapsed)
	if ok and record.porter then
		Porter.place(record.porter, record.part, frame)
	elseif not ok then
		retryAt[name] = os.clock() + 60
		display.release(r)
	end
end

return display
