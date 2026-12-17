local V, F = Vector3.new, CFrame.new
local outpost = {}
local function stock()
	return game:GetService("ServerStorage"):FindFirstChild("BadlandsStock")
end
function outpost.reserved(x, z, r)
	return math.abs(x + 1920) < 132 + (r or 0) and math.abs(z + 1088) < 69 + (r or 0)
end
local function place(parent, src, k, cf)
	local m = src:Clone()
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	m.WorldPivot = F()
	m:ScaleTo(k)
	m:PivotTo(cf)
	m.Parent = parent
	return m
end
-- Keep the repair stall outside the forge shell and its central walk-in.
local function repairStall(site, g, x, z, register)
	local storage = game:GetService("ServerStorage")
	local road = storage:FindFirstChild("RoadStock")
	local rooms = storage:FindFirstChild("RoomStock")
	if not road then
		return
	end
	local function seat(src, dx, dz, scale)
		local pos = g.required(x + dx, z + dz)
		local span = src:GetAttribute("Span") * scale
		local left = g.required(pos.X - span.X / 2, pos.Z)
		local right = g.required(pos.X + span.X / 2, pos.Z)
		if math.abs(left.Y - right.Y) > 0.8 then
			return
		end
		return place(site, src, scale, F(pos) * CFrame.Angles(0, 0, math.atan2(right.Y - left.Y, span.X)))
	end
	if road:FindFirstChild("Workbench") then
		seat(road.Workbench, 7, 18, 0.78)
	end
	if not road:FindFirstChild("Table") then
		return
	end
	local desk = seat(road.Table, 15, 23, 1)
	if not desk then
		return
	end
	local top = desk:GetPivot() * F(0, road.Table:GetAttribute("Span").Y, 0)
	if rooms and rooms:FindFirstChild("Terminal") then
		local terminal = rooms.Terminal:Clone()
		terminal.WorldPivot = F()
		terminal:ScaleTo(0.85)
		require(script.Parent.BlockRooms).device(terminal)
		terminal:PivotTo(top * F(-1.4, 0, 0) * CFrame.Angles(0, math.rad(225), 0))
		terminal.Parent = site
	end
	if road:FindFirstChild("Toolbox") then
		local case = place(site, road.Toolbox, 1, top * F(1.6, 0, 0))
		register(case)
	end
end
function outpost.connect(root, g, register)
	local bank = stock()
	-- CountyScan enumerates direct children of the salvage folder.
	local salvage = root:FindFirstChild("County salvage") or root
	local built = {}
	return function(cx, cz)
		if not bank or cz ~= -9 or (cx ~= -16 and cx ~= -15) or built[cx] then
			return
		end
		built[cx] = true
		local site = Instance.new("Folder")
		site.Name = if cx == -16 then "Rivet Camp" else "Rivet Forge"
		site.Parent = root
		local x, z = cx * 128 + 64, -1088
		if cx == -16 then
			local camp = bank.Outpost
			local center = camp:GetAttribute("Center")
			local low = math.huge
			for _, src in camp:GetChildren() do
				low = math.min(low, src:GetAttribute("Origin").Y)
			end
			local count = 0
			for _, src in camp:GetChildren() do
				local p = src:GetAttribute("Origin")
				local off = (p - center) * 0.58
				local pos = g.required(x + off.X, z + off.Z)
				local lift = if p.Y - low > 3 then (p.Y - low - 1) * 0.58 else -0.19
				place(site, src, 0.58, F(pos + V(0, lift, 0)))
				count += #src:GetChildren()
				if count >= 120 then
					task.wait()
					count = 0
				end
			end
		else
			local pos = g.required(x, z)
			local e, w = g.required(x + 18, z), g.required(x - 18, z)
			local n, s = g.required(x, z - 18), g.required(x, z + 18)
			place(
				site,
				bank.Forge,
				0.32,
				F(pos - V(0, 0.42, 0)) * CFrame.Angles(math.atan2(n.Y - s.Y, 36), 0, math.atan2(e.Y - w.Y, 36))
			)
		end
		local dx, dz, drum = -6, 59, -9
		if cx == -15 then
			dx, dz, drum = 14, 17, 17
			repairStall(salvage, g, x, z, register)
		end
		local box = g.put(salvage, "Crate", x + dx, z + dz, 19, 1.1, "solid")
		box.Name = site.Name .. " salvage"
		register(box)
		g.put(site, "Drum", x + drum, z + dz - 1, 37, 0.88, "solid")
	end
end
function outpost.sisters(root, g, site)
	local bank = stock()
	if not bank then
		return
	end
	local talk = require(script.Parent.Talk)
	local function sister(name, dx, dz, yaw, line)
		local pos = g.required(site.x + dx, site.z + dz)
		local m = place(root, bank.Sister, 0.68, F(pos) * CFrame.Angles(0, math.rad(yaw), 0))
		m.Name = name
		local anchor, dist = nil, math.huge
		for _, p in m:GetChildren() do
			local d = (p.Position - pos - V(0, 3.5, 0)).Magnitude
			if d < dist then
				anchor, dist = p, d
			end
		end
		talk(anchor, name, 3.7, function()
			return line
		end)
	end
	sister(
		"Sister Luz",
		120,
		-255,
		203,
		"We counted six carts out of Rivet Camp. Five came back. Check the forge east of the walls."
	)
	sister(
		"Sister Belen",
		-380,
		-320,
		276,
		"Leave the names of your missing at the chapel. I read them out when the caravans come in."
	)
end
return outpost
