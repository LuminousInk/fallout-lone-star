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
local reserve = Instance.new("TextLabel")
reserve.Name = "Reserve"
reserve.AnchorPoint = Vector2.new(0.5, 1)
reserve.Position = UDim2.fromOffset(0, -22)
reserve.Size = UDim2.fromOffset(185, 18)
reserve.Font = Enum.Font.GothamBold
reserve.TextSize = 12
reserve.TextStrokeTransparency = 0.2
reserve.BackgroundTransparency = 1
reserve.Text = ""
reserve.Parent = sight
local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 0)
label.Position = UDim2.fromOffset(0, 23)
label.Size = UDim2.fromOffset(150, 20)
label.BackgroundTransparency = 1
label.Font = Enum.Font.GothamBold
label.TextSize = 14
label.TextStrokeTransparency = 0.22
label.Parent = sight

local function project(ray, eye, params, reach)
	-- Streamed runners are non-queryable. Using the wall *behind* a close
	-- runner for parallax correction would point below it in third person.
	local segment = ray.Direction * (82 + (ray.Origin - eye).Magnitude)
	local hit = workspace:Raycast(ray.Origin, segment, params)
	local point = if hit then hit.Position else ray.Origin + segment
	local depth = (point - ray.Origin).Magnitude
	local best = math.huge
	for _, runner in tags:GetTagged("FieldRunner") do
		local body = runner:FindFirstChild("UpperTorso")
		if not body or (body.Position - eye).Magnitude > reach then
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
	local market = gui:FindFirstChild("WattzCounter")
	if market and market.Enabled then return true end
	local desk = gui:FindFirstChild("CrewDesk")
	if desk and ((desk:FindFirstChild("Intake") and desk.Intake.Visible) or (desk:FindFirstChild("Blueprint") and desk.Blueprint.Visible)) then
		return true
	end
	local county = gui:FindFirstChild("CountyMap")
	local map = county and county:FindFirstChild("SurveyPanel")
	local checkpoints = gui:FindFirstChild("Checkpoints")
	local ledger = gui:FindFirstChild("CampLedger")
	local page = ledger and ledger:FindFirstChild("Panel")
	return (page and page.Visible) or (map and map.Visible) or (checkpoints and checkpoints.Enabled)
end
local function driving(humanoid)
	local seat = humanoid and humanoid.SeatPart
	return seat and seat.Name == "Cab" and seat:IsA("VehicleSeat")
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
	local melee = tool.Name == "Flux Glove"
	if not tool:IsA("Tool") or (not melee and tool.Name ~= "Echo Pulse" and not tool:GetAttribute("AmmoType")) or tool == equipped then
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
	local interval = (tool:GetAttribute("Interval") or (if melee then 0.84 else 0.42)) + 0.04
	-- Keep the labels horizontal through a glove swing.
	reserve.Text = ""
	local kind = tool:GetAttribute("AmmoType")
	local reach = tool:GetAttribute("Reach") or 82
	if kind then
		local source = if kind=="Energy" then game:GetService("ReplicatedStorage"):FindFirstChild("CampLedger") else player
		local key = if kind=="Energy" then "ammo" else "Ammo"..kind
		if source then
			local function read()
				local n=source:GetAttribute(key) or 0
				reserve.TextColor3=if n>0 then mint else amber
				reserve.Text=string.upper(kind).."  /  "..n..(if kind=="Energy" then " SHARED" else "")
			end
			table.insert(listeners,source:GetAttributeChangedSignal(key):Connect(read))
			read()
		end
	elseif not melee then
		local storage = game:GetService("ReplicatedStorage")
		local function watchCamp(ledger)
			if ledger.Name ~= "CampLedger" then
				return
			end
			local function read()
				local ammo = ledger:GetAttribute("ammo") or 0
				reserve.TextColor3 = if ammo > 0 then mint else amber
				reserve.Text = if ledger:GetAttribute("pulse") ~= 1
					then ""
					elseif ammo > 0 then "BOOST  /  " .. ammo .. " SHARED"
					else "BASE PULSE  /  0 AMMO"
			end
			for _, key in { "ammo", "pulse" } do
				table.insert(listeners, ledger:GetAttributeChangedSignal(key):Connect(read))
			end
			read()
		end
		local ledger = storage:FindFirstChild("CampLedger")
		if ledger then
			watchCamp(ledger)
		else
			table.insert(listeners, storage.ChildAdded:Connect(watchCamp))
		end
	end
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
		if held == Enum.KeyCode.ButtonR2 and driving(humanoid) then
			held = false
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
			local delta = project(ray, head.Position, params, if melee then 9 else reach)
			if delta.Magnitude > 0.01 then
				channel:FireServer(delta.Unit)
				launched = now
				if not melee then
					local core = tool:FindFirstChild("Core")
					origin = if core then core.Position else head.Position - Vector3.yAxis * 0.74
					local travel = delta.Unit * math.min(reach, delta.Magnitude)
					local wall = workspace:Raycast(head.Position, travel, params)
					if wall and (wall.Position - head.Position).Magnitude < travel.Magnitude then
						travel = wall.Position - head.Position
					end
					path = head.Position + travel - origin
				end
			end
			nextCast = now + interval
		end
		local age = (now - launched) / 0.13
		if not melee and age < 1 and path.Magnitude > 1 then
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
		local turn = if melee then 45 - 65 * math.max(0, 1 - age / 2.4) ^ 2 else 0
		local angle = math.rad(turn)
		local c, s = math.cos(angle) * radius, math.sin(angle) * radius
		for part, direction in arms do
			part.Rotation = turn
			part.Position = UDim2.fromOffset(direction.X * c - direction.Y * s, direction.X * s + direction.Y * c)
			part.BackgroundColor3 = tint
		end
	end
	local function release()
		held = false
	end
	local function trigger(_, state, control)
		-- Let the vehicle controller receive the full analog throttle sequence.
		local r2 = control and control.KeyCode == Enum.KeyCode.ButtonR2
		if r2 and driving(char:FindFirstChildOfClass("Humanoid")) then
			if held == Enum.KeyCode.ButtonR2 then
				release()
			end
			return Enum.ContextActionResult.Pass
		end
		if reading() then
			release()
			return Enum.ContextActionResult.Pass
		end
		if state == Enum.UserInputState.Begin and not input:GetFocusedTextBox() then
			held = if r2 then Enum.KeyCode.ButtonR2 else true
			update()
		elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
			release()
		end
		return Enum.ContextActionResult.Sink
	end
	table.insert(
		listeners,
		channel.OnClientEvent:Connect(function(result, hp, count)
			if result == "Empty" then
				label.Text = "EMPTY  /  VISIT WATTZ"
				label.TextColor3 = amber
				expires = os.clock() + 0.8
				return
			end
			if result == "Miss" then
				return
			end
			local down = result == "Down"
			tint = if down then mint else amber
			label.Text = if down then "DOWN" else string.format("HIT   %d HP", hp)
			if count == 2 then
				label.Text ..= "  /  x2"
			end
			label.TextColor3 = tint
			expires = os.clock() + (if down then 0.68 else 0.34)
		end)
	)
	table.insert(listeners, tool.Unequipped:Connect(unequip))
	table.insert(listeners, input.WindowFocusReleased:Connect(release))
	table.insert(listeners, input.TextBoxFocused:Connect(release))
	table.insert(listeners, run.RenderStepped:Connect(update))
	actions:BindAction(action, trigger, true, Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR2)
	actions:SetTitle(action, if melee then "SWEEP" elseif kind then "FIRE" else "PULSE")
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
	local tool = character:FindFirstChild("Echo Pulse") or character:FindFirstChild("Flux Glove") or character:FindFirstChildOfClass("Tool")
	if tool then
		equip(tool)
	end
end
player.CharacterRemoving:Connect(detach)
player.CharacterAdded:Connect(attach)
if player.Character then
	attach(player.Character)
end
