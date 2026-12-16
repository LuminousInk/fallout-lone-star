-- The crew can shut down the private inner court from its southern threshold.
local players = game:GetService("Players")
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local enamel, bronze, iron, paint = rgb(182, 165, 128), rgb(176, 112, 39), rgb(50, 55, 53), rgb(128, 58, 36)
local plasma, warning, offline = rgb(100, 250, 157), rgb(255, 136, 45), rgb(56, 85, 77)
local function make(parent, name, cf, size, tint, shape, solid)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanTouch = false
	p.CanCollide = solid == true
	p.CanQuery = p.CanCollide
	p.CastShadow = p.CanCollide
	p.Color = tint
	p.Material = if tint == plasma then Enum.Material.Neon else Enum.Material.Metal
	p.Size = size
	if shape then
		p.Shape = shape
	end
	p.CFrame = cf
	p.Parent = parent
	return p
end
local cylinder, sphere = Enum.PartType.Cylinder, Enum.PartType.Ball
return function(landmark, g, site)
	local court = Instance.new("Model")
	court.Name = "Poseidon Energy - Pump Watch"
	local function floor(x, z)
		return F((g.required(site.x + x, site.z + z)))
	end
	local function sentinel(name, x, z, large)
		local bot = Instance.new("Model")
		bot.Name = name
		bot.Parent = court
		local base = floor(x, z)
		local h = if large then 6.6 else 5.8
		local color = if large then paint else enamel
		for _, side in { -1, 1 } do
			local dx = side * (if large then 2.4 else 1.55)
			local foot = floor(x + dx, z)
			local span = base.Y + h - 1.4 - foot.Y
			make(bot, "Piston", foot * F(0, span / 2, 0), V(1.2, span + 0.8, 1.2), iron, nil, true)
			if large then
				make(bot, "Crawler", foot * F(0, 1, 0), V(2.2, 2.9, 5.8), iron, nil, true)
				make(bot, "Axle cap", foot * F(0, 1.2, 1), V(2.4, 1.8, 1.8), bronze, cylinder)
			else
				make(bot, "Wheel", foot * F(0, 1.25, 0), V(1.3, 3.2, 3.2), iron, cylinder, true)
			end
			make(bot, "Shoulder", base * F(dx, h - 0.2, 0), V(2.4, 3.1, 3.1), bronze, cylinder)
			make(bot, "Manipulator", base * F(dx * 1.45, h - 1.4, 0.7) * A(-0.35, 0, 0), V(1.35, 3.6, 1.45), color)
		end
		make(
			bot,
			"Hull",
			base * F(0, h - 0.2, 0),
			if large then V(5, 4, 4) else V(4.6, 4.6, 4.6),
			color,
			if large then nil else sphere,
			true
		)
		local hub = base * F(0, h + 2.5, 0)
		make(bot, "Collar", hub * A(0, 0, math.pi / 2), V(1.6, 3.1, 3.1), iron, cylinder)
		make(bot, "Crown", hub * F(0, 1, 0) * A(0, 0, math.pi / 2), V(1, 3.6, 3.6), color, cylinder)
		local eye = make(bot, "Iris", hub * F(0, 0, 1.5), V(1.3, 1.3, 1.3), plasma, sphere)
		local trace = make(bot, "Pulse", hub, V(0.35, 0.35, 1), plasma)
		trace.Transparency = 1
		return { model = bot, hub = hub, eye = eye, trace = trace }
	end
	local bots = { sentinel("Vesper 08", -83, -135, true), sentinel("Matins 11", 78, -164, false) }
	local station = floor(-62, -90)
	local console = make(court, "Shift terminal", station * F(0, 2, 0), V(4, 5.2, 2.6), paint, nil, true)
	local light = make(court, "Pump status", station * F(0, 4, 1.4), V(3, 0.8, 0.2), plasma)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Stand down both guardians"
	prompt.ObjectText = "Poseidon  /  Shift override"
	prompt.MaxActivationDistance = 12
	prompt.HoldDuration = 1.1
	prompt.Parent = console
	court.Parent = landmark
	local active = true
	local connection
	local function stop()
		if not active then
			return
		end
		active = false
		connection:Disconnect()
	end
	local function currentBody(player)
		local body = player.Character
		if player.Parent == players and body and body.Parent then
			return body
		end
		return nil
	end
	connection = prompt.Triggered:Connect(function(player)
		local body = currentBody(player)
		local hum = body and body:FindFirstChildOfClass("Humanoid")
		if not active or not hum or hum.Health <= 0 or (body:GetPivot().Position - console.Position).Magnitude > 14 then
			return
		end
		stop()
		prompt.Enabled = false
		light.Color = offline
		landmark:SetAttribute("PumpWatchOffline", true)
		for _, bot in bots do
			bot.eye.Color = offline
			bot.trace.Transparency = 1
		end
	end)
	court.Destroying:Once(stop)
	local filter = RaycastParams.new()
	filter.FilterType = Enum.RaycastFilterType.Exclude
	filter.FilterDescendantsInstances = { court }
	local function eligible(body, origin)
		local hum = body and body:FindFirstChildOfClass("Humanoid")
		local root = body and body:FindFirstChild("HumanoidRootPart")
		if not root or not hum or hum.Health <= 0 or hum.SeatPart then
			return nil
		end
		local p = root.Position
		local delta = p - origin
		if p.Z >= site.z - 80 or p.Z < site.z - 208 or math.abs(p.X - site.x) > 135 or delta.Magnitude > 80 then
			return nil
		end
		local hit = workspace:Raycast(origin, delta, filter)
		if hit and not hit.Instance:IsDescendantOf(body) then
			return nil
		end
		return p, hum
	end
	-- A visible amber wind-up lets anyone leave the marked court or duck behind cover.
	task.spawn(function()
		while active and court.Parent do
			for _, bot in bots do
				if not active then
					return
				end
				local origin = bot.hub.Position
				for _, member in players:GetPlayers() do
					local body = currentBody(member)
					local point = eligible(body, origin)
					if not point then
						continue
					end
					local dir = Vector3.new(point.X - origin.X, 0, point.Z - origin.Z)
					if dir.Magnitude > 0.1 then
						bot.eye.CFrame = F(origin + dir.Unit * 1.5)
					end
					bot.eye.Color = warning
					task.wait(1.25)
					if not active then
						return
					end
					bot.eye.Color = plasma
					-- The warning belongs to this character, even if the player
					-- has already respawned or rejoined at the same position.
					if currentBody(member) ~= body then
						break
					end
					local current, hum = eligible(body, origin)
					if current and hum and (current - point).Magnitude < 6 then
						local pulse = bot.trace
						pulse.Size = V(0.38, 0.38, (current - origin).Magnitude)
						pulse.CFrame = CFrame.lookAt((current + origin) * 0.5, current)
						pulse.Transparency = 0.22
						hum:TakeDamage(8)
						task.wait(0.16)
						if not active then
							return
						end
						pulse.Transparency = 1
					end
					break
				end
			end
			task.wait(1.5)
		end
	end)
end
