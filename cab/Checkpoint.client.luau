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
local label = control("TextLabel", 0, 6, 1, "")
label.BackgroundTransparency = 1
local code = control("TextBox", 0, 50, 1, "")
code.ClearTextOnFocus = false
code.Font = Enum.Font.Code
code.TextScaled = true
local fontLimit = Instance.new("UITextSizeConstraint")
fontLimit.MaxTextSize = 15
fontLimit.Parent = code
local close = control("TextButton", 0, 113, 0.5, "Close")
local restore = control("TextButton", 0.5, 113, 0.5, "Restore")
local switch = control("TextButton", 0, 94, 1, "")
switch.Name = "ChooseCheckpoint"
switch.Visible = false
local online = control("TextButton", 0, 106, 1, "")
online.Name = "OnlineCheckpoint"
online.Visible = false
local cloud, confirming, sent
local recentCode, retryCode
local backupSelected = false
local function selectCode(value, retrying)
	backupSelected = retrying
	code.Text = value
	if retryCode then
		local other = if retrying then recentCode else retryCode
		local wave = other:match("^STR1[0-6]%-%d+%-(%d+)%-") or other:match("^STR[1-9]%-%d+%-(%d+)%-") or "?"
		switch.Text = (if retrying then "Select latest save" else "Select pre-loss save") .. "  /  Wave " .. wave
	end
end
switch.Activated:Connect(function()
	if not retryCode then
		return
	end
	local retrying = not backupSelected
	selectCode(if retrying then retryCode else recentCode, retrying)
	label.Text = if retrying then "Pre-loss camp selected. Restore for the whole crew?" else "Latest camp selected"
end)
online.Activated:Connect(function()
	if not gui.Enabled or not online.Visible or sent then
		return
	end
	if cloud.mode == "load" then
		if not retryCode and backupSelected then
			selectCode(recentCode or "", false)
			online.Text = "Select online wave " .. cloud.wave
			label.Text = "Latest camp selected"
		else
			selectCode(cloud.code, true)
			if not retryCode then
				online.Text = "Select latest save"
			end
			label.Text = "Online camp selected. Restore for the whole crew?"
		end
		return
	end
	if cloud.wave ~= nil and not confirming then
		confirming = true
		online.Text = "Confirm replacement of wave " .. cloud.wave
		return
	end
	sent = true
	online.Active = false
	online.AutoButtonColor = false
	online.Text = "Backup requested"
	event:FireServer(nil, cloud.token)
end)
local revision = 0
close.Activated:Connect(function()
	gui.Enabled = false
end)
restore.Activated:Connect(function()
	event:FireServer(code.Text)
end)
event.OnClientEvent:Connect(function(message, value, editable, backup, offer)
	if offer and offer.mode == "status" then
		if gui.Enabled and cloud and cloud.token == offer.token then
			label.Text = offer.text
		end
		return
	end
	cloud, confirming, sent = offer, false, false
	recentCode, retryCode = value, backup
	switch.Visible = backup ~= nil
	-- Five touch rows fit in 228 pixels, including both alternate saves.
	local buttonY = if backup then 138 else 94
	online.Visible = false
	if cloud then
		if cloud.mode == "save" then
			online.Text = if cloud.wave ~= nil then "Replace online wave " .. cloud.wave else "Back up online"
			online.Visible = true
		elseif cloud.mode == "load" and cloud.code and cloud.wave ~= nil and editable then
			online.Text = "Select online wave " .. cloud.wave
			online.Visible = true
		end
	end
	if online.Visible then
		online.Active = true
		online.AutoButtonColor = true
		online.Position = UDim2.fromOffset(8, buttonY)
		buttonY += 44
	end
	box.Size = UDim2.new(0.88, 0, 0, buttonY + 46)
	cap.MaxSize = Vector2.new(450, buttonY + 46)
	close.Position = UDim2.fromOffset(8, buttonY)
	restore.Position = UDim2.new(0.5, 8, 0, buttonY)
	gui.Enabled = true
	revision += 1
	-- A restore notifies the whole party, even scouts outside camp.
	-- Release the modal and siege HUD without closing a newer save picker.
	if message == "Camp restored" and not value and not editable and not offer and not backup then
		local current = revision
		task.delay(3, function()
			if gui.Parent and revision == current then
				gui.Enabled = false
			end
		end)
	end
	label.Text = message
	code.Visible = value ~= nil or editable == true
	selectCode(value or "", false)
	restore.Visible = editable == true
	if backup or online.Visible or not value then
		code:ReleaseFocus()
	else
		code:CaptureFocus()
		code.CursorPosition = #value + 1
		code.SelectionStart = 1
	end
end)
