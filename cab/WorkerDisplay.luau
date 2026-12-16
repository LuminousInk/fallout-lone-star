-- Cosmetic only. The original server rig keeps ownership of movement and interaction.
local build = require(script.Parent.WorkerMesh)
local display = {}
local retryAt = 0

local function clear(record)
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
	record.part:PivotTo(r.root.CFrame * r.rest:Inverse())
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
		record.walking = r.points ~= nil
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
		retryAt = os.clock() + 60
		display.release(r)
	end
end

function display.update(r, distance, clock)
	local record = r.display
	if distance > 120 then
		if record then
			display.release(r)
		end
		return
	end
	if not record then
		if distance <= 90 and os.clock() >= retryAt then
			local name = r.model:GetAttribute("WorkerSkin")
			if name == "WorkerMale" or name == "WorkerFemale" or (r.drone and name == "FactoryDroneData") then
				record = { hidden = {}, loading = true }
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
	if record.clip ~= clip then
		record.clip, record.start = clip, clock
	end
	if r.points or record.walking then
		place(r, record)
		record.walking = r.points ~= nil
	end
	local elapsed = clock - record.start
	if clip == 3 and not r.drone then
		-- Pause between loads, staggering the press crew.
		elapsed = (elapsed + math.abs(r.seed) % 3) % 4
		if elapsed >= 1.25 then
			clip = 1
		end
	end
	if not pcall(record.mesh.frame, record.mesh, clip, elapsed) then
		retryAt = os.clock() + 60
		display.release(r)
	end
end

return display
