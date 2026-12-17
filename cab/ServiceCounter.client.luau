local player = game:GetService("Players").LocalPlayer
-- The counter is optional in local builds without CounterStock.
local camp = workspace:WaitForChild("Strawn", 90)
if not camp then return end
while not camp:GetAttribute("Ready") do
	camp:GetAttributeChangedSignal("Ready"):Wait()
end
local event = game:GetService("ReplicatedStorage"):WaitForChild("ServiceCounter", 10)
if not event then return end
local gui = player:WaitForChild("PlayerGui")
local menu = Instance.new("ScreenGui")
menu.Name = "WattzCounter"
menu.ResetOnSpawn = false
menu.Enabled = false
menu.DisplayOrder = 33
menu.Parent = gui
local field = Instance.new("ScreenGui")
field.Name = "CounterNotice"
field.ResetOnSpawn = false
field.Parent = gui
local rgb = Color3.fromRGB
local amber, ink, olive, cream = rgb(246, 193, 65), rgb(21, 23, 14), rgb(52, 52, 29), rgb(255, 231, 154)
local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(680, 518)
panel.BackgroundColor3 = ink
panel.BackgroundTransparency = 0.06
panel.BorderColor3 = amber
panel.Parent = menu
local scale = Instance.new("UIScale")
scale.Parent = panel
local function fit()
	local size = menu.AbsoluteSize
	scale.Scale = math.clamp(math.min((size.X - 12) / 680, (size.Y - 12) / 518), 0.1, 1.3)
end
menu:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
local function label(x, y, w, h, size, button)
	local t = Instance.new(if button then "TextButton" else "TextLabel")
	t.Position = UDim2.fromOffset(x, y)
	t.Size = UDim2.fromOffset(w, h)
	t.BackgroundTransparency = if button then 0 else 1
	t.BackgroundColor3 = olive
	t.BorderSizePixel = 0
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextColor3 = cream
	t.Font = Enum.Font.Code
	t.TextSize = size
	t.Text = ""
	t.Parent = panel
	return t
end
local toast = label(0, 0, 466, 32, 16)
toast.Parent = field
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = UDim2.fromScale(0.5, 0.22)
toast.Size = UDim2.new(0.9, 0, 0, 40)
toast.TextWrapped = true
toast.BackgroundTransparency = 0.1
toast.BackgroundColor3 = ink
toast.TextXAlignment = Enum.TextXAlignment.Center
toast.Visible = false
local cap = Instance.new("UISizeConstraint")
cap.MaxSize = Vector2.new(490, 40)
cap.Parent = toast
local title = label(18, 10, 570, 36, 24)
title.TextColor3 = amber
local close = label(598, 10, 64, 34, 16, true)
close.Text = " CLOSE"
close.Modal = true
local hints = label(18, 48, 644, 26, 16)
label(18, 79, 644, 22, 15).Text = "  MODEL             AMMO        DMG  RANGE   DELAY     SERVICE / SCRAP"
local rows, selected, point
local buttons = {}
local confirm = label(18, 440, 644, 42, 19, true)
confirm.TextXAlignment = Enum.TextXAlignment.Center
confirm.BackgroundColor3 = amber
confirm.TextColor3 = ink
local foot = label(18, 486, 644, 24, 14)
foot.Text = "Session gear   /   Camp ammo = Energy   /   Shared scrap & Energy"
local focus = game:GetService("GuiService")
local function hide()
	menu.Enabled = false
	if focus.SelectedObject and focus.SelectedObject:IsDescendantOf(panel) then
		focus.SelectedObject = nil
	end
end
close.Activated:Connect(hide)
local function draw()
	for i, t in buttons do
		local r = rows[i]
		t.Text = string.format(
			"  %-17s %-11s %2d   %3d    %.2fs    %-7s %2d",
			r.name,
			r.ammo,
			r.damage,
			r.reach,
			r.interval,
			r.action,
			r.price
		)
		t.BackgroundColor3 = if selected == i then amber else olive
		t.TextColor3 = if selected == i then ink else cream
	end
	local r = rows[selected]
	confirm.Text = if r
		then string.format(
			"%s  /  %d scrap  /  %s %d > %d",
			r.action,
			r.price,
			r.ammo,
			r.count,
			math.min(999, r.count + r.lot)
		)
		else "Select an item to review"
end
for i = 1, 8 do
	local b = label(18, 104 + (i - 1) * 41, 644, 36, 17, true)
	buttons[i] = b
	b.Activated:Connect(function()
		selected = i
		draw()
	end)
end
confirm.Activated:Connect(function()
	local row = rows and rows[selected]
	if row then
		event:FireServer(selected, row.action)
		selected = nil
		draw()
	end
end)
local serial = 0
event.OnClientEvent:Connect(function(data, scrap, text, pos)
	if not data then
		serial += 1
		local id = serial
		toast.Text = text
		toast.Visible = true
		task.delay(4, function()
			if serial == id then
				toast.Visible = false
			end
		end)
		return
	end
	rows, selected, point = data, nil, pos
	hints.Text = text
	title.Text = "WATTZ   /   SERVICE DESK       " .. scrap .. " SCRAP"
	draw()
	menu.Enabled = true
	fit()
	if game:GetService("UserInputService").GamepadEnabled then
		focus.SelectedObject = buttons[1]
	end
end)
player.CharacterRemoving:Connect(hide)
game:GetService("RunService").Heartbeat:Connect(function()
	if not menu.Enabled then
		return
	end
	local char = player.Character
	if not char or (char:GetPivot().Position - point).Magnitude > 11 then
		hide()
	end
end)
