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

function Porter.update(p, stop, working, now)
	local dt = math.clamp(now - p.time, 0, 0.1)
	p.time = now
	if stop and not working then
		return if p.box then 4 else 1
	end
	local goal = stop or 0
	if goal < p.index or (p.nextIndex and p.nextIndex < p.index) then
		p.loaded = false
		Porter.clear(p)
	end
	-- The press is the junction between home, the sorter and the packing table.
	-- Finish the current segment even when a second player skips a stage.
	if p.index == goal and not p.nextIndex then
		return if stop then 3 else 1
	end
	local nextIndex = p.nextIndex or (if p.index == 2 then goal else 2)
	p.nextIndex = nextIndex
	local dest = p.nodes[nextIndex] or p.home
	local delta = dest.Position - p.cf.Position
	local step = math.min(delta.Magnitude, dt * 7)
	if delta.Magnitude < 0.001 or step >= delta.Magnitude then
		p.index, p.nextIndex = nextIndex, nil
		p.cf = dest
		Porter.clear(p)
		p.loaded = (nextIndex == 1 or nextIndex == 2) and goal >= nextIndex
		p.distance = 0
		return if nextIndex == goal and stop then 3 else 1
	end
	local facing = CFrame.Angles(0, math.atan2(delta.X, delta.Z), 0)
	p.cf = CFrame.new(p.cf.Position + delta.Unit * step) * facing
	p.distance += step
	if p.loaded and not p.box then
		p.box = parcel()
	end
	return if p.box then 4 else 2
end

function Porter.place(p, part, frame)
	part:PivotTo(p.cf)
	if p.box then
		p.box.CFrame = p.cf * grips[frame]
		p.box.Parent = part
	end
end

return Porter
