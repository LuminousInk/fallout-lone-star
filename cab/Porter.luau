-- Client-only motion along the workshop aisle. Ledger stages own all production.
local tags = game:GetService("CollectionService")
local Porter = {}

-- Quaternius Walk_Carry fist midpoints from bake-workers.py, plus box clearance.
local grips = {
	CFrame.new(-0.074, 2.416, 1.473),
	CFrame.new(-0.056, 2.393, 1.464),
	CFrame.new(0.011, 2.62, 1.467),
	CFrame.new(0.107, 2.693, 1.512),
	CFrame.new(0.18, 2.646, 1.527),
	CFrame.new(0.2, 2.484, 1.48),
	CFrame.new(0.185, 2.413, 1.458),
	CFrame.new(0.098, 2.62, 1.522),
	CFrame.new(-0.027, 2.764, 1.543),
	CFrame.new(-0.075, 2.561, 1.507),
}

local function parcel()
	for _, station in tags:GetTagged("WorkshopStation") do
		if station:GetAttribute("LineStage") == "Packing" then
			local source = station:FindFirstChild("CargoCrate4x4")
			if source and source:IsA("MeshPart") then
				local copy = source:Clone()
				for _, child in copy:GetChildren() do
					if not child:IsA("SurfaceAppearance") then
						child:Destroy()
					end
				end
				copy.Name = "Work in progress"
				copy.Anchored = true
				copy.CanCollide, copy.CanTouch, copy.CanQuery = false, false, false
				copy.CastShadow = false
				copy.Size = Vector3.new(1.72, 1, 1)
				return copy
			end
		end
	end
end

-- The bench hands turn a smaller parcel between their palms. The wrist
-- targets in porter_pose.py move in opposite directions over 1.2 seconds.
local benchHeight = { PressStock = 3.542, BenchStock = 3.459, StoresStock = 3.605 }
function Porter.sort(record, basis, elapsed)
	local h = benchHeight[record.name]
	if not h then
		return
	end
	if elapsed == nil then
		if record.sample then
			record.sample.Parent = nil
		end
		return
	end
	if not record.sample then
		local part = parcel()
		if not part then
			return
		end
		part.Name = "Sorting parcel"
		part.Size = Vector3.new(0.94, 0.48, 0.62)
		record.sample = part
	end
	local swing = math.sin(elapsed * math.pi / 0.6)
	record.sample.CFrame = basis * CFrame.new(0, h, h * 0.35) * CFrame.Angles(0, -0.31 * swing, 0.31 * swing)
	if not record.sample.Parent then
		record.sample.Parent = workspace
	end
end

function Porter.clear(p)
	if p.box then
		p.box:Destroy()
		p.box = nil
	end
end

function Porter.new(model, home, now)
	local nodes = {}
	for i = 1, 3 do
		nodes[i] = model:GetAttribute("Aisle" .. i)
		if not nodes[i] then
			return nil
		end
	end
	return { nodes = nodes, home = home, cf = home, index = 0, time = now, distance = 0 }
end

-- The imported worker faces local +Z. Turn the feet and carried load together,
-- including on arrival where the bench faces away from the walking direction.
local function turn(cf, direction, dt)
	local relative = cf:VectorToObjectSpace(direction)
	local yaw = math.atan2(relative.X, relative.Z)
	local limit = math.rad(420) * dt
	return cf * CFrame.Angles(0, math.clamp(yaw, -limit, limit), 0), math.abs(yaw) <= limit
end

function Porter.update(p, stop, working, now)
	local dt = math.clamp(now - p.time, 0, 0.1)
	p.time = now
	if stop and not working then
		return if p.box then 4 else 1
	end
	local goal = stop or 0
	-- A co-op assist can settle the batch before the parcel reaches its
	-- bench. Unload on arrival, then start the return trip empty.
	if not p.nextIndex and goal < p.index then
		p.loaded = false
	end
	-- The press is the junction between home, the sorter and the packing table.
	-- Finish the current segment even when a second player skips a stage.
	if p.index == goal and not p.nextIndex then
		local dest = p.nodes[goal] or p.home
		local facing, ready = turn(p.cf, -dest.LookVector, dt)
		p.cf = if ready then dest else facing
		if not ready then
			return 1
		end
		return if stop then 3 else 1
	end
	local nextIndex = p.nextIndex or (if p.index == 2 then goal else 2)
	p.nextIndex = nextIndex
	local dest = p.nodes[nextIndex] or p.home
	local delta = dest.Position - p.cf.Position
	if delta.Magnitude > 0.001 then
		p.cf = turn(p.cf, delta, dt)
	end
	-- Plant the feet through a reversal instead of skating backwards.
	local step = dt * 7 * math.clamp(-p.cf.LookVector:Dot(delta) / math.max(delta.Magnitude, 0.001), 0, 1)
	if delta.Magnitude < 0.001 or step >= delta.Magnitude then
		p.index, p.nextIndex = nextIndex, nil
		p.cf = p.cf + delta
		Porter.clear(p)
		p.loaded = (nextIndex == 1 or nextIndex == 2) and goal >= nextIndex
		p.distance = 0
		return 1
	end
	p.cf += delta.Unit * step
	p.distance += step
	if p.loaded and not p.box then
		p.box = parcel()
	end
	return if p.box then 4 else 2
end

function Porter.place(p, part, frame)
	part:PivotTo(p.cf)
	if p.box then
		p.box.CFrame = p.cf * (p.grip or grips[frame])
		p.box.Parent = part
	end
end

return Porter
