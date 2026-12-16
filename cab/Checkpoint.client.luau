--!nonstrict
local player = game:GetService("Players").LocalPlayer
local event = game:GetService("ReplicatedStorage"):WaitForChild("DepotCheckpoint", 90)
if not event then
	warn("Strawn startup timed out waiting for DepotCheckpoint")
	return
end
local gui = Instance.new("ScreenGui")
gui.Name = "Checkpoints"
gui.ResetOnSpawn = false
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")
local box = Instance.new("Frame")
box.Size = UDim2.new(0.88, 0, 0, 166)
box.AnchorPoint = Vector2.new(0.5, 0.5)
box.Position = UDim2.fromScale(0.5, 0.5)
box.BackgroundColor3 = Color3.fromRGB(37, 34, 29)
box.Parent = gui
local cap = Instance.new("UISizeConstraint")
cap.MaxSize = Vector2.new(450, 166)
cap.Parent = box
local function control(kind, x, y, w, text)
	local c = Instance.new(kind)
	c.Size = UDim2.new(w, -16, 0, 40)
	c.Position = UDim2.new(x, 8, 0, y)
	c.Font = Enum.Font.GothamMedium
	c.TextSize = 15
	c.TextWrapped = true
	c.TextColor3 = Color3.fromRGB(255, 232, 182)
	c.BackgroundColor3 = Color3.fromRGB(78, 63, 44)
	c.BorderSizePixel = 0
	c.Text = text
	c.Parent = box
	return c
end
local label = control("TextLabel", 0, 9, 1, "")
label.BackgroundTransparency = 1
local code = control("TextBox", 0, 56, 1, "")
code.ClearTextOnFocus = false
code.Font = Enum.Font.Code
local close = control("TextButton", 0, 113, 0.5, "Close")
local restore = control("TextButton", 0.5, 113, 0.5, "Restore")
close.Activated:Connect(function()
	gui.Enabled = false
end)
restore.Activated:Connect(function()
	event:FireServer(code.Text)
end)
event.OnClientEvent:Connect(function(message, value, editable)
	gui.Enabled = true
	label.Text = message
	code.Visible = value ~= nil
	code.Text = value or ""
	restore.Visible = editable == true
	if value then
		code:CaptureFocus()
		code.CursorPosition = #value + 1
		code.SelectionStart = 1
	end
end)
