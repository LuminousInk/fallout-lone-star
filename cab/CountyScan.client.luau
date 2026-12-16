-- Private survey pins. The server still checks every salvage claim.
local player = game:GetService("Players").LocalPlayer
local prompts = game:GetService("ProximityPromptService")
local gui = player:WaitForChild("PlayerGui")
local active = {}
local generation = 0
local projection
local display
local idle = "FREIGHT   /   06\n\nREADY   _"
local function clear()
	generation += 1
	if projection then
		projection:Disconnect()
		projection = nil
	end
	if display and display.Parent then
		display.Text = idle
	end
	display = nil
	for _, pin in active do
		pin:Destroy()
	end
	table.clear(active)
end
local function pin(caption)
	local marker = Instance.new("ScreenGui")
	marker.Name = "Freight signal"
	marker.IgnoreGuiInset = true
	marker.ResetOnSpawn = false
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Size = UDim2.fromOffset(136, 24)
	label.Position = UDim2.fromScale(0.5, 0.72)
	label.BackgroundColor3 = Color3.fromRGB(34, 29, 23)
	label.BackgroundTransparency = 0.15
	label.TextColor3 = Color3.fromRGB(255, 209, 122)
	label.Font = Enum.Font.RobotoMono
	label.TextSize = 13
	label.Text = caption
	label.Parent = marker
	marker.Parent = gui
	table.insert(active, marker)
	return label
end
local function scan(prompt, who)
	if prompt.Name ~= "CountyScan" or who ~= player then
		return
	end
	local root = workspace:FindFirstChild("Strawn")
	local yard = root and root:FindFirstChild("County salvage")
	if not yard or not prompt:IsDescendantOf(yard) then
		return
	end
	clear()
	local token = generation
	local origin = prompt.Parent.Position
	local choices = {}
	for _, box in yard:GetChildren() do
		if box:GetAttribute("SurveyCache") and not box:GetAttribute("Stripped") then
			local part = box:FindFirstChildWhichIsA("BasePart")
			local d = part and (part.Position - origin).Magnitude
			if d and d <= 650 then
				table.insert(choices, { part = part, box = box, d = d })
			end
		end
	end
	table.sort(choices, function(a, b)
		return a.d < b.d
	end)
	local targets = {}
	for _, target in choices do
		local close = false
		for _, other in targets do
			if (target.part.Position - other.part.Position).Magnitude < 35 then
				close = true
				break
			end
		end
		if not close then
			target.label = pin("SALVAGE")
			table.insert(targets, target)
			if #targets == 3 then
				break
			end
		end
	end
	if #targets == 0 then
		pin("NO SIGNALS")
	end
	local panel = prompt.Parent.Parent:FindFirstChild("Phosphor")
	display = panel and panel:FindFirstChildWhichIsA("TextLabel", true)
	if display then
		local lines = { "FREIGHT   /   06" }
		for i, v in targets do
			table.insert(lines, string.format("%02d   %3d STUDS", i, math.round(v.d)))
		end
		if #targets == 0 then
			table.insert(lines, "NO SIGNALS")
		end
		display.Text = table.concat(lines, "\n")
	end
	if #targets > 0 then
		projection = game:GetService("RunService").RenderStepped:Connect(function()
			local camera = workspace.CurrentCamera
			if not camera then
				return
			end
			for i, t in targets do
				local point, onScreen = camera:WorldToViewportPoint(t.part.Position + Vector3.new(0, 3.2, 0))
				local w, h = camera.ViewportSize.X, camera.ViewportSize.Y
				if onScreen and point.X > 74 and point.X < w - 74 and point.Y > 90 and point.Y < h - 35 then
					t.label.Position = UDim2.fromOffset(point.X, point.Y)
				else
					local localPos = camera.CFrame:PointToObjectSpace(t.part.Position)
					t.label.Position = UDim2.fromOffset(if localPos.X < 0 then 77 else w - 77, h * 0.42 + i * 28)
				end
			end
		end)
	end
	local expires = os.clock() + (if #targets > 0 then 45 else 3)
	while generation == token and os.clock() < expires do
		local char = player.Character
		if not char then
			break
		end
		local pos = char:GetPivot().Position
		for i = #targets, 1, -1 do
			local t = targets[i]
			if not t.part:IsDescendantOf(yard) or t.box:GetAttribute("Stripped") then
				t.label.Parent:Destroy()
				table.remove(targets, i)
			else
				t.label.Text = string.format("SALVAGE  %d", math.round((pos - t.part.Position).Magnitude))
			end
		end
		task.wait(0.25)
	end
	if generation == token then
		clear()
	end
end
prompts.PromptTriggered:Connect(scan)
player.CharacterRemoving:Connect(clear)
