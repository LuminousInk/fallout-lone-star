-- Aim is local. Only the server confirms a hit, a remaining count or a defeat.
local player = game:GetService("Players").LocalPlayer
local input = game:GetService("UserInputService")
local actions = game:GetService("ContextActionService")
local tags = game:GetService("CollectionService")
local run = game:GetService("RunService")
local gui = player:WaitForChild("PlayerGui")
local action = "LoneStarEcho"
local paper = Color3.fromRGB(255, 235, 196)
local amber = Color3.fromRGB(255, 179, 72)
local mint = Color3.fromRGB(114, 255, 207)
local screen = Instance.new("ScreenGui")
screen.Name = "EchoSight"
screen.IgnoreGuiInset = true
screen.ResetOnSpawn = false
screen.Enabled = false
screen.Parent = gui
local sight = Instance.new("Frame")
sight.Size = UDim2.fromOffset(0, 0)
sight.BackgroundTransparency = 1
sight.Parent = screen
local arms = {}
for _, direction in { Vector2.xAxis, -Vector2.xAxis, Vector2.yAxis, -Vector2.yAxis } do
	local tickMark = Instance.new("Frame")
	tickMark.AnchorPoint = Vector2.new(0.5, 0.5)
	tickMark.Size = if direction.X == 0 then UDim2.fromOffset(2, 7) else UDim2.fromOffset(7, 2)
	tickMark.BorderColor3 = Color3.fromRGB(48, 35, 29)
	tickMark.BorderSizePixel = 1
	tickMark.Parent = sight
	arms[tickMark] = direction
end
local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 0)
label.Position = UDim2.fromOffset(0, 23)
label.Size = UDim2.fromOffset(150, 20)
label.BackgroundTransparency = 1
label.Font = Enum.Font.GothamBold
label.TextSize = 14
label.TextStrokeTransparency = 0.22
label.Parent = sight

local function project(ray, eye, params)
	-- Streamed runners are non-queryable. Using the wall *behind* a close
	-- runner for parallax correction would point below it in third person.
	local segment = ray.Direction * (82 + (ray.Origin - eye).Magnitude)
	local hit = workspace:Raycast(ray.Origin, segment, params)
	local point = if hit then hit.Position else ray.Origin + segment
	local depth = (point - ray.Origin).Magnitude
	local best = math.huge
	for _, runner in tags:GetTagged("FieldRunner") do
		local body = runner:FindFirstChild("UpperTorso")
		if not body or (body.Position - eye).Magnitude > 82 then
			continue
		end
		local delta = body.Position - ray.Origin
		local forward = ray.Direction:Dot(delta)
		if forward <= 0 or forward > depth then
			continue
		end
		local offset = ray.Direction:Cross(delta).Magnitude
		local score = offset + forward * 0.015
		if score < best and offset <= 2.4 * (runner:GetAttribute("StrideScale") or 1) + forward * 0.022 then
			best, point = score, body.Position
		end
	end
	return point - eye
end

-- One moving streak per local player. It is cosmetic, never a hit signal.
local streak = Instance.new("Part")
streak.Name = "Echo trail"
streak.Anchored = true
streak.CanCollide, streak.CanTouch, streak.CanQuery, streak.CastShadow = false, false, false, false
streak.Material = Enum.Material.Neon
streak.Color = paper
local function reading()
	local county = gui:FindFirstChild("CountyMap")
	local map = county and county:FindFirstChild("SurveyPanel")
	local checkpoints = gui:FindFirstChild("Checkpoints")
	local ledger = gui:FindFirstChild("CampLedger")
	local page = ledger and ledger:FindFirstChild("Panel")
	return (page and page.Visible) or (map and map.Visible) or (checkpoints and checkpoints.Enabled)
end
local equipped, watch
local listeners = {}
local function unequip()
	if not equipped then
		return
	end
	equipped = nil
	streak.Parent = nil
	actions:UnbindAction(action)
	for _, connection in listeners do
		connection:Disconnect()
	end
	table.clear(listeners)
	screen.Enabled = false
end
local function equip(tool)
	if not tool:IsA("Tool") or tool.Name ~= "Echo Pulse" or tool == equipped then
		return
	end
	local char = player.Character
	local channel = tool:WaitForChild("Echo", 5)
	if not channel or not char or char ~= player.Character or tool.Parent ~= char then
		return
	end
	unequip()
	equipped = tool
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	local interval = tool:GetAttribute("Interval") + 0.04
	local held, nextCast, expires = false, 0, 0
	local tint = paper
	local origin, path, launched = Vector3.zero, Vector3.zero, -1
	label.Text = ""
	screen.Enabled = true
	local function update()
		local camera = workspace.CurrentCamera
		local head = char:FindFirstChild("Head")
		local humanoid = char:FindFirstChildOfClass("Humanoid")
		if tool.Parent ~= char or not head or not humanoid or humanoid.Health <= 0 then
			unequip()
			return
		end
		if not camera then
			return
		end
		if reading() then
			screen.Enabled, held, streak.Parent = false, false, nil
			return
		end
		screen.Enabled = true
		local mouse = input.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		local point = if mouse then input:GetMouseLocation() else camera.ViewportSize / 2
		sight.Position = UDim2.fromOffset(point.X, point.Y)
		local now = os.clock()
		if held and now >= nextCast then
			-- Project the pointer from the camera, then correct third-person parallax.
			local ray = camera:ViewportPointToRay(point.X, point.Y)
			local delta = project(ray, head.Position, params)
			if delta.Magnitude > 0.01 then
				channel:FireServer(delta.Unit)
				origin = head.Position - Vector3.yAxis * 0.74
				local travel = delta.Unit * math.min(82, delta.Magnitude)
				local wall = workspace:Raycast(head.Position, travel, params)
				if wall and (wall.Position - head.Position).Magnitude < travel.Magnitude then
					travel = wall.Position - head.Position
				end
				path, launched = head.Position + travel - origin, now
			end
			nextCast = now + interval
		end
		local age = (now - launched) / 0.13
		if age < 1 and path.Magnitude > 1 then
			local tip = origin + path * math.min(1, age + 0.23)
			local tail = origin + path * age
			streak.Size = Vector3.new(0.095, 0.095, (tip - tail).Magnitude)
			streak.CFrame = CFrame.lookAt((tip + tail) / 2, tip)
			streak.Transparency = 0.18 + 0.78 * age
			streak.Parent = camera
		else
			streak.Parent = nil
		end
		if now >= expires then
			label.Text = ""
			tint = paper
		end
		local radius = 10 + 7 * math.max(0, (nextCast - now) / interval) ^ 3
		for part, direction in arms do
			part.Position = UDim2.fromOffset(direction.X * radius, direction.Y * radius)
			part.BackgroundColor3 = tint
		end
	end
	local function release()
		held = false
	end
	local function trigger(_, state)
		if reading() then
			release()
			return Enum.ContextActionResult.Pass
		end
		if state == Enum.UserInputState.Begin and not input:GetFocusedTextBox() then
			held = true
			update()
		elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
			release()
		end
		return Enum.ContextActionResult.Sink
	end
	table.insert(
		listeners,
		channel.OnClientEvent:Connect(function(result, hp)
			if result == "Miss" then
				return
			end
			local down = result == "Down"
			tint = if down then mint else amber
			label.Text = if down then "DOWN" else string.format("HIT   %d HP", hp)
			label.TextColor3 = tint
			expires = os.clock() + (if down then 0.68 else 0.34)
		end)
	)
	table.insert(listeners, tool.Unequipped:Connect(unequip))
	table.insert(listeners, input.WindowFocusReleased:Connect(release))
	table.insert(listeners, input.TextBoxFocused:Connect(release))
	table.insert(listeners, run.RenderStepped:Connect(update))
	actions:BindAction(action, trigger, true, Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR2)
	actions:SetTitle(action, "PULSE")
	actions:SetPosition(action, UDim2.new(1, -145, 1, -165))
end
local function detach()
	unequip()
	if watch then
		watch:Disconnect()
		watch = nil
	end
end
local function attach(character)
	detach()
	watch = character.ChildAdded:Connect(equip)
	local tool = character:FindFirstChild("Echo Pulse")
	if tool then
		equip(tool)
	end
end
player.CharacterRemoving:Connect(detach)
player.CharacterAdded:Connect(attach)
if player.Character then
	attach(player.Character)
end
