--!nonstrict
local lp = game:GetService("Players").LocalPlayer
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local starter = game:GetService("StarterGui")
local prompts = game:GetService("ProximityPromptService")
local pg = lp:WaitForChild("PlayerGui")
local gui = Instance.new("ScreenGui")
gui.Name = "AdminFlightHUD"
gui.ResetOnSpawn = false
gui.DisplayOrder = 100
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.Parent = pg
pcall(function() starter:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false) end)
local controls = Instance.new("Frame")
controls.BackgroundTransparency = 1
controls.Size = UDim2.fromScale(1,1)
controls.Parent = gui
local ink, gold = Color3.fromRGB(27,29,24), Color3.fromRGB(255,204,104)
local function paint(b,on)
	b.TextColor3 = if on then ink else gold
	b.BackgroundColor3 = if on then gold else ink
end
local function button(name,text,right,top,width)
	local b = Instance.new("TextButton")
	b.Name, b.Text = name,text
	b.AnchorPoint = Vector2.new(1,0)
	b.Position = UDim2.new(1,-right,0,top)
	b.Size = UDim2.fromOffset(width,48)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 14
	b.BackgroundTransparency = 0.12
	b.BorderSizePixel = 0
	paint(b,false)
	Instance.new("UICorner",b).CornerRadius = UDim.new(0,10)
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color, edge.Transparency, edge.Parent = gold,0.5,b
	b.Parent = controls
	return b
end
local close = button("HideHUD","X",8,6,48)
close.Parent = gui
close.TextSize = 20
local day = button("Daylight","DAY",62,6,66)
local savedClock
day.Activated:Connect(function()
	-- ClockClient samples these locally. Keep the server timestamp to resume in sync.
	if savedClock then
		workspace:SetAttribute("DNC_StartTime",savedClock.start)
		workspace:SetAttribute("DNC_Speed",savedClock.speed)
		savedClock = nil
	elseif workspace:GetAttribute("DNC_StartStamp") then
		savedClock = {start=workspace:GetAttribute("DNC_StartTime"),speed=workspace:GetAttribute("DNC_Speed")}
		workspace:SetAttribute("DNC_Speed",0)
		workspace:SetAttribute("DNC_StartTime",12)
	end
	day.Text = if savedClock then "NOON" else "DAY"
	paint(day,savedClock ~= nil)
end)

local keyUp,keyDown,touchUp,touchDown
local function resetInput()
	keyUp,keyDown,touchUp,touchDown = false,false,nil,nil
end
local hidden = false
local watched,core = {},{}
local promptState,added,removed
local function conceal(layer)
	if not hidden or layer == gui or (not layer:IsA("ScreenGui") and not layer:IsA("BillboardGui")) or layer.Name == "TouchGui" or watched[layer] then return end
	local entry = {enabled=layer.Enabled}
	watched[layer] = entry
	layer.Enabled = false
	entry.connection = layer:GetPropertyChangedSignal("Enabled"):Connect(function()
		if hidden and layer.Enabled then
			entry.enabled = true
			layer.Enabled = false
		end
	end)
end
local function forget(layer)
	local entry = watched[layer]
	if entry then
		entry.connection:Disconnect()
		watched[layer] = nil
		if layer.Parent then layer.Enabled = entry.enabled end
	end
end
pg.ChildAdded:Connect(conceal)
pg.ChildRemoved:Connect(forget)
local function setHidden(value)
	if hidden == value then return end
	hidden = value
	resetInput()
	controls.Visible = not hidden
	close.Text = if hidden then "+" else "X"
	close.BackgroundTransparency = if hidden then 0.72 else 0.12
	if hidden then
		for _, layer in pg:GetChildren() do conceal(layer) end
		added = workspace.DescendantAdded:Connect(conceal)
		removed = workspace.DescendantRemoving:Connect(forget)
		for _,layer in workspace:GetDescendants() do if layer:IsA("BillboardGui") then conceal(layer) end end
		promptState = prompts.Enabled
		prompts.Enabled = false
		for _,kind in Enum.CoreGuiType:GetEnumItems() do
			if kind ~= Enum.CoreGuiType.All then
				pcall(function()
					core[kind] = starter:GetCoreGuiEnabled(kind)
					starter:SetCoreGuiEnabled(kind,false)
				end)
			end
		end
	else
		added:Disconnect() removed:Disconnect()
		for layer in watched do forget(layer) end
		prompts.Enabled = promptState
		for kind,enabled in core do
			pcall(function() starter:SetCoreGuiEnabled(kind,enabled) end)
		end
		table.clear(core)
	end
end
close.Activated:Connect(function() setHidden(not hidden) end)
lp.CharacterRemoving:Connect(function() setHidden(false) resetInput() end)

local Rules = require(RS:WaitForChild("Shared"):WaitForChild("AdminFlightRules"))
if not Rules.isOwner(lp.UserId) then return end
local remote = RS:WaitForChild("AdminFlight")
local st = {active=false,landing=false,speed=Rules.DEFAULT_SPEED}
local flyButton = button("Fly","FLY",134,6,84)
local slowButton = button("Slower","-",66,114,48)
local fastButton = button("Faster","+",66,60,48)
local upButton = button("Up","UP",8,60,52)
local downButton = button("Down","DN",8,114,52)
local function refresh()
	flyButton.Text = if st.active then "LAND "..tostring(st.speed) elseif st.landing then "RESUME" else "FLY"
	paint(flyButton,st.active)
	for _,b in {slowButton,fastButton,upButton,downButton} do b.Visible = st.active end
	if not st.active then resetInput() end
end
local function hold(b,up)
	b.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		if up then touchUp = input else touchDown = input end
	end)
end
hold(upButton,true)
hold(downButton,false)
UIS.InputEnded:Connect(function(input)
	if input == touchUp then touchUp = nil end
	if input == touchDown then touchDown = nil end
end)
UIS.WindowFocusReleased:Connect(resetInput)
local function toggle()
	remote:FireServer("Toggle", {})
end

local function changeSpeed(direction)
	local target = Rules.nextSpeed(st.speed, direction)
	st.speed = target
	refresh()
	remote:FireServer("Speed", { speed = target })
end

flyButton.Activated:Connect(toggle)
slowButton.Activated:Connect(function()
	changeSpeed(-1)
end)
fastButton.Activated:Connect(function()
	changeSpeed(1)
end)
UIS.InputBegan:Connect(function(input, processed)
	if UIS:GetFocusedTextBox() or (processed and not (st.active and (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.LeftShift))) then
		return
	end
	local key = input.KeyCode
	if key == Enum.KeyCode.V then
		toggle()
	elseif key == Enum.KeyCode.RightBracket then
		changeSpeed(1)
	elseif key == Enum.KeyCode.LeftBracket then
		changeSpeed(-1)
	elseif key == Enum.KeyCode.Space then
		keyUp = true
	elseif key == Enum.KeyCode.LeftShift then
		keyDown = true
	end
end)
UIS.InputEnded:Connect(function(input)
	local key = input.KeyCode
	if key == Enum.KeyCode.Space then
		keyUp = false
	elseif key == Enum.KeyCode.LeftShift then
		keyDown = false
	end
end)

remote.OnClientEvent:Connect(function(kind, data)
	if kind ~= "Status" or type(data) ~= "table" then
		return
	end
	st.active = data.active == true
	st.landing = data.landing == true
	if type(data.speed) == "number" then
		st.speed = data.speed
	end
	refresh()
end)

-- Send intent at about 20 Hz while flying. The server clamps everything.
local acc = 0
Run.Heartbeat:Connect(function(dt)
	if not st.active then
		return
	end
	acc += dt
	if acc < 0.05 then
		return
	end
	acc = 0
	local char = lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local md = hum and hum.MoveDirection or Vector3.zero
	local lift = 0
	if keyUp or touchUp then
		lift += 1
	end
	if keyDown or touchDown then
		lift -= 1
	end
	remote:FireServer("Move", { x = md.X, z = md.Z, lift = lift })
end)

refresh()
