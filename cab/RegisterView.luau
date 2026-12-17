-- Static, local renders of the same geometry as the yard. Never clone live actors.
return function(sheet, ui, label, ink, gold, paper)
	local stock = game:GetService("ReplicatedStorage"):WaitForChild("RegisterStock", 4)
	local pane = ui("Frame", sheet, 528, 80, 488, 428)
	pane.Name = "VisualIndex"
	pane:SetAttribute("Offline", stock == nil)
	local function frame(x, y, w, h)
		local f = ui("Frame", pane, x, y, w, h, ink)
		f.BackgroundTransparency = 0.58
		f.BorderSizePixel = 1
		f.BorderColor3 = Color3.fromRGB(145, 120, 53)
		return f
	end
	local function render(parent, name, w, h, yaw, pitch)
		local model = stock and stock:FindFirstChild(name)
		if not model then
			return
		end
		local view = ui("ViewportFrame", parent, 0, 0, w, h)
		view.Name = name
		view.Ambient = Color3.fromRGB(180, 167, 128)
		view.LightColor = Color3.fromRGB(255, 229, 166)
		view.LightDirection = Vector3.new(-0.55, -0.85, 0.6)
		local cam = Instance.new("Camera")
		cam.FieldOfView = 26
		cam.Parent = view
		view.CurrentCamera = cam
		local body = model:Clone()
		body.Parent = view
		local cf, size = body:GetBoundingBox()
		local target = cf.Position
		local dir = CFrame.fromOrientation(math.rad(pitch), math.rad(yaw), 0).LookVector
		local facing = CFrame.lookAt(target + dir, target)
		local distance = 0
		local slope = math.tan(math.rad(cam.FieldOfView / 2))
		for _, p in body:GetChildren() do
			local localCF = facing.Rotation:Inverse() * (p.CFrame - target)
			for i = 0, 7 do
				local q = localCF
					* (
						p.Size
						* Vector3.new(
							if bit32.btest(i, 1) then 0.5 else -0.5,
							if bit32.btest(i, 2) then 0.5 else -0.5,
							if bit32.btest(i, 4) then 0.5 else -0.5
						)
					)
				distance = math.max(distance, q.Z + math.max(math.abs(q.Y), math.abs(q.X) * h / w) * 1.08 / slope)
			end
		end
		cam.CFrame = CFrame.lookAt(target + dir * math.max(distance, size.Magnitude * 0.35), target)
		return view
	end
	local center = frame(0, 0, 286, 428)
	local caption = label(center, 14, 388, 260, 30, "", 17, gold)
	label(center, 14, 7, 264, 24, "PERSONNEL   /   FIELD MODEL", 14, paper)
	for i, row in
		{ { "PipBoy", "WRIST COMPUTER", 25, 45 }, { "Jeep", "TRANSPORT", 38, 18 }, { "Workbench", "WORKSHOP", 155, 14 } }
	do
		local f = frame(303, (i - 1) * 148, 185, 132)
		render(f, row[1], 185, 105, row[3], row[4])
		label(f, 9, 104, 167, 22, "0" .. i .. "  " .. row[2], 14, gold)
	end
	local last, shown
	return function(name)
		if last == name then
			return
		end
		if shown then
			shown:Destroy()
		end
		last = name
		shown = render(center, name, 286, 354, -19, 3)
		if shown then
			shown.Position = UDim2.fromOffset(0, 32)
		end
		caption.Text = if shown then ">>  " .. string.upper(name) else "MODEL OFFLINE"
	end
end
