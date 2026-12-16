-- Cosmetic only. The original server rig keeps ownership of movement and interaction.
local build = require(script.Parent.WorkerMesh)
local Porter = require(script.Parent.Porter)
local display = {}
local retryAt, misses = {}, {}
-- Distance travelled by one 1.2 second walk cycle at workshop scale.
local stride = { PorterStock = 3.633, PressStock = 4.519, BenchStock = 3.681, StoresStock = 4.600 }

local function clear(record)
	if record.sample then
		record.sample:Destroy()
	end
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
		local dock = r.home * CFrame.new(0, 2.6, 0)
		local flight = r.model:GetAttribute("AirStop")
		local cruise = r.home.Y + 7
		local current = record.flight or dock
		local target = if flight then flight * CFrame.new(0, cruise, 0) else dock
		-- Climb before crossing the fence. Descend only over the berth.
		if flight and current.Y < cruise - 0.05 then
			target = CFrame.new(current.X, cruise, current.Z) * current.Rotation
		elseif not flight and (current.Position - dock.Position).Magnitude > 0.1
			and math.abs(current.X - dock.X) + math.abs(current.Z - dock.Z) > 0.05 then
			target = r.home * CFrame.new(0, 7, 0)
		end
		local dt = math.clamp((clock or 0) - (record.lastFlight or clock or 0), 0, 0.1)
		local gap = (target.Position - current.Position).Magnitude
		record.flight = current:Lerp(target, math.min(1, dt * 13 / math.max(0.5, gap)))
		record.lastFlight = clock
		record.part:PivotTo(record.flight * CFrame.new(0, math.sin(t * 2.4) * 0.15, 0) * CFrame.Angles(0, math.sin(t) * 0.3, 0))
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
		if stride[name] then
			record.mesh = require(script.Parent.WorkshopMesh)(data, if name == "PorterStock" then 4 else 3)
			record.stride = stride[name]
		elseif record.greets then
			record.mesh = require(script.Parent.WorkshopMesh)(data)
		else
			record.mesh = build(data, if r.drone then 1.8 else nil)
		end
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
		misses[name] = nil
		r.workerVisible = true
	end)
	record.loading = false
	if r.display ~= record then
		clear(record)
	elseif not ok then
		-- Nearby rigs compete for temporary memory during stream-in. Give
		-- completed imports time to compact before retrying a missing skin.
		local delaySeconds = math.min(60, (misses[name] or 0.5) * 3)
		misses[name] = delaySeconds
		retryAt[name] = os.clock() + delaySeconds
		display.release(r)
	end
end

-- Return to the post's original facing between visits.
local function attend(r, record, clock, kit)
	local character = game:GetService("Players").LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local offset = root and r.home:PointToObjectSpace(root.Position)
	local dt = math.min(clock - (record.last or clock), 0.15)
	record.last = clock
	record.start = record.start or clock
	-- Remember distant installs without replaying them on the next visit.
	local fitted = record.kit ~= nil and record.kit ~= kit
	record.kit = kit
	if not offset or offset.Magnitude > 16 then
		record.visiting = false
	elseif offset.Magnitude <= 11 and (not record.visiting or fitted) then
		record.visiting = true
		record.talk = clock
	end
	local elapsed = record.talk and clock - record.talk
	if elapsed and elapsed >= record.mesh.greetingSeconds then
		elapsed, record.talk = nil, nil
	end
	local target = 0
	if elapsed and offset and offset.X ^ 2 + offset.Z ^ 2 > 1 then
		target = math.clamp(math.atan2(offset.X, offset.Z), -1.2, 1.2)
	end
	local yaw = record.yaw or 0
	record.yaw = yaw + (target - yaw) * (1 - math.exp(-6 * dt))
	record.part:PivotTo(r.home * CFrame.Angles(0, record.yaw, 0))
	record.mesh:frame(clock - record.start, elapsed)
end

function display.update(r, distance, clock)
	local record = r.display
	local name = r.model:GetAttribute("WorkerSkin")
	local greets = name == "MedicStock" or name == "CourierStock" or name == "MechanicStock"
	local kit
	if name == "CourierStock" then
		-- Buyer titles change with the sponsor. Use the stable faction ID.
		local id = r.model:GetAttribute("BuyerFaction")
		if type(id) ~= "number" or id % 1 ~= 0 or id < 1 or id > 7 then
			name = nil
		end
	elseif name == "MechanicStock" then
		kit = r.model:GetAttribute("FleetKit")
		if r.role ~= "Mechanic" or type(kit) ~= "number" or kit % 1 ~= 0 or kit < 0 or kit > 3 then
			name = nil
		end
	elseif name == "MedicStock" and r.role ~= "Medic" then
		name = nil
	end
	if distance > 120 or (record and record.name ~= name) then
		if record then
			display.release(r)
		end
		return
	end
	if not record then
		if name and distance <= 90 and os.clock() >= (retryAt[name] or 0) then
			if
				stride[name]
				or name == "DriverFarmer"
				or greets
				or (r.drone and name == "FactoryDroneData")
			then
				record = { hidden = {}, loading = true, name = name, greets = greets }
				r.display = record
				task.spawn(load, r, record, name)
			end
		end
		return
	end
	if record.loading then
		return
	end
	if record.greets then
		if
			clock - (record.last or -1) >= (if distance < 45 then 0.06 else 0.18)
			and not pcall(attend, r, record, clock, kit)
		then
			retryAt[name] = os.clock() + 60
			display.release(r)
		end
		return
	end
	local clip = if r.pending then 1 elseif r.points then 2 elseif r.model:GetAttribute("Working") then 3 else 1
	if r.drone then
		clip = r.model:GetAttribute("ShiftMode") or 1
		place(r, record, clock)
	end
	if not r.drone and not r.points and not r.pending and name == "PorterStock" and r.model:GetAttribute("Aisle1") then
		local stop = r.model:GetAttribute("LineStop")
		local epoch = r.model:GetAttribute("LineEpoch")
		if record.porter and record.epoch ~= epoch then
			Porter.clear(record.porter)
			record.porter, record.root = nil, nil
			record.clip = nil
		end
		if stop and not record.porter and (r.root.CFrame.Position - (r.home * r.rest).Position).Magnitude < 0.1 then
			record.porter = Porter.new(r.model, r.home, clock)
			if record.porter then
				record.porter.grip = CFrame.new(0, 3.414, 1.138)
			end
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
	if record.stride and (clip == 2 or clip == 4) then
		elapsed = (if record.porter then record.porter.distance else r.walked or 0) * 1.2 / record.stride
	end
	if clip == 3 and not r.drone then
		-- Pause between loads, staggering the press crew.
		elapsed = (elapsed + math.abs(r.seed) % 3) % 4
		if elapsed >= 1.25 then
			clip = 1
		end
	end
	-- Distant bench hands need fewer vertex updates. Keep movement and
	-- the start of each new action responsive even at the range boundary.
	if record.stride and not record.porter and not r.points and distance > 42 then
		if clip == record.farClip and clock < record.nextFrame then
			return
		end
		record.farClip, record.nextFrame = clip, clock + 0.16
	end
	local ok, _, frame = pcall(record.mesh.frame, record.mesh, clip, elapsed)
	if ok and record.porter then
		Porter.place(record.porter, record.part, frame)
	elseif ok and record.stride then
		Porter.sort(record, r.home, if clip == 3 then elapsed else nil)
	elseif not ok then
		retryAt[name] = os.clock() + 60
		display.release(r)
	end
end

return display
