--!nonstrict
local player = game:GetService("Players").LocalPlayer
local input = game:GetService("UserInputService")
local selection = game:GetService("GuiService")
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
local box = Instance.new("ScrollingFrame")
box.Size = UDim2.new(0.96, 0, 1, -8)
box.ScrollingDirection = Enum.ScrollingDirection.Y
box.ScrollBarThickness = 4
box.Selectable = false
box.SelectionGroup = true
for _, edge in { "Up", "Down", "Left", "Right" } do
	box["SelectionBehavior" .. edge] = Enum.SelectionBehavior.Stop
end
box.CanvasSize = UDim2.fromOffset(0, 0)
box.AnchorPoint = Vector2.new(0.5, 0.5)
box.Position = UDim2.fromScale(0.5, 0.5)
box.BackgroundColor3 = Color3.fromRGB(37, 34, 29)
box.Parent = gui
local cap = Instance.new("UISizeConstraint")
cap.MaxSize = Vector2.new(450, 236)
cap.Parent = box
local function control(kind, x, y, w, text)
	local c = Instance.new(kind)
	c.Size = UDim2.new(w, -16, 0, 44)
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
local label = control("TextLabel", 0, 4, 1, "")
label.Size = UDim2.new(1, -16, 0, 36)
label.BackgroundTransparency = 1
local code = control("TextBox", 0, 44, 1, "")
code.ClearTextOnFocus = false
code.Font = Enum.Font.Code
code.TextScaled = true
local fontLimit = Instance.new("UITextSizeConstraint")
fontLimit.MaxTextSize = 15
fontLimit.Parent = code
local close = control("TextButton", 0, 113, 0.5, "Close")
local restore = control("TextButton", 0.5, 113, 0.5, "Restore")
local switch = control("TextButton", 0, 92, 1, "")
switch.Name = "ChooseCheckpoint"
switch.Visible = false
local online = control("TextButton", 0, 106, 1, "")
online.Name = "OnlineCheckpoint"
online.Visible = false
code.Selectable = true
local passive = false
local function releaseSelection()
	local selected = selection.SelectedObject
	if selected and selected:IsDescendantOf(gui) then
		selection.SelectedObject = nil
	end
end
local function focusPicker()
	if not gui.Enabled or passive then
		return
	end
	if input.PreferredInput == Enum.PreferredInput.Gamepad then
		selection.SelectedObject = close
	else
		releaseSelection()
	end
end
input:GetPropertyChangedSignal("PreferredInput"):Connect(focusPicker)
local cloud, confirming, sent, waiting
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
	if not gui.Enabled or not switch.Visible or sent or not retryCode then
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
	focusPicker()
	-- A wave can invalidate an offer, and a write may outlive the UI.
	-- Never resubmit an unacknowledged save or overwrite a newer dialog.
	local request = cloud
	waiting = request
	task.delay(3, function()
		if gui.Enabled and waiting == request then
			label.Text = "Backup unconfirmed. Keep this code and check the relay panel later."
		end
	end)
	event:FireServer(nil, cloud.token)
end)
local revision = 0
-- The checkpoint panel blocks driving, combat and menus. A host change
-- may happen mid-siege, so use a separate non-selectable notice.
local handoff = Instance.new("ScreenGui")
handoff.Name = "CampHandoff"
handoff.ResetOnSpawn = false
handoff.Enabled = false
local banner = control("TextLabel", 0, 0, 0.94, "")
banner.AnchorPoint = Vector2.new(0.5, 0.5)
banner.Position = UDim2.fromScale(0.5, 0.72)
banner.Parent = handoff
local width = Instance.new("UISizeConstraint")
width.MaxSize = Vector2.new(470, 44)
width.Parent = banner
handoff.Parent = gui.Parent
local function dismiss()
	code:ReleaseFocus()
	releaseSelection()
	gui.Enabled = false
end
close.Activated:Connect(dismiss)
input.InputBegan:Connect(function(key)
	if gui.Enabled and not passive and key.KeyCode == Enum.KeyCode.ButtonB and not input:GetFocusedTextBox() then
		dismiss()
	end
end)
restore.Activated:Connect(function()
	if not gui.Enabled or not restore.Visible or sent or not code.Text:find("%S") then
		return
	end
	sent = true
	code:ReleaseFocus()
	restore.Active = false
	focusPicker()
	event:FireServer(code.Text)
end)
event.OnClientEvent:Connect(function(message, value, editable, backup, offer)
	if offer and offer.mode == "handoff" then
		dismiss()
		banner.Text = message
		handoff.Enabled = true
		task.delay(3, function()
			handoff.Enabled = false
		end)
		return
	end
	if offer and offer.mode == "status" then
		if gui.Enabled and waiting and waiting.token == offer.token then
			waiting = nil
			label.Text = offer.text
		end
		return
	end
	waiting = nil
	handoff.Enabled = false
	cloud, confirming, sent = offer, false, false
	recentCode, retryCode = value, backup
	switch.Visible = backup ~= nil
	-- Keep full touch targets on short screens. Scroll only when necessary.
	local buttonY = if backup then 140 else 92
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
		buttonY += 48
	end
	box.CanvasSize = UDim2.fromOffset(0, buttonY + 48)
	cap.MaxSize = Vector2.new(450, buttonY + 48)
	box.CanvasPosition = Vector2.zero
	close.Position = UDim2.fromOffset(8, buttonY)
	restore.Position = UDim2.new(0.5, 8, 0, buttonY)
	gui.Enabled = true
	revision += 1
	-- A restore notifies the whole party, even scouts outside camp.
	-- Release the modal and siege HUD without closing a newer save picker.
	passive = (message == "Camp restored" or message == "Only the host can manage checkpoints")
		and not value and not editable and not offer and not backup
	if passive then
		releaseSelection()
		local current = revision
		task.delay(3, function()
			if gui.Parent and revision == current then
				dismiss()
			end
		end)
	end
	label.Text = message
	code.Visible = value ~= nil or editable == true
	selectCode(value or "", false)
	restore.Visible = editable == true
	restore.Active = restore.Visible
	-- Down from an alternate save always lands on Close. Restore requires
	-- a deliberate move to the right, even when both backups are available.
	local above = if online.Visible then online elseif backup then switch elseif code.Visible then code else nil
	close.NextSelectionUp, restore.NextSelectionUp = above, above
	close.NextSelectionRight = if restore.Visible then restore else nil
	restore.NextSelectionLeft = close
	online.NextSelectionDown = close
	switch.NextSelectionDown = if online.Visible then online else close
	code.NextSelectionDown = if backup then switch elseif online.Visible then online else close
	if backup or online.Visible or not value or input.TouchEnabled or input.PreferredInput == Enum.PreferredInput.Gamepad then
		code:ReleaseFocus()
	else
		code:CaptureFocus()
		code.CursorPosition = #value + 1
		code.SelectionStart = 1
	end
	focusPicker()
end)
