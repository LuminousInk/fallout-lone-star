-- A private reply for the player who actually reached this speaker.
return function(anchor, name, height, reply)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Talk"
	prompt.ObjectText = name
	prompt.MaxActivationDistance = 7
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.T
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	prompt.Parent = anchor
	prompt.Triggered:Connect(function(player)
		local char = player.Character
		local humanoid = char and char:FindFirstChildOfClass("Humanoid")
		if
			not humanoid
			or humanoid.Health <= 0
			or not prompt.Enabled
			or prompt.Parent ~= anchor
			or not anchor.Parent
		then
			return
		end
		local gui = player:FindFirstChildOfClass("PlayerGui")
		if
			not gui
			or (char:GetPivot().Position - anchor.CFrame.Position).Magnitude > prompt.MaxActivationDistance + 2
		then
			return
		end
		local prior = gui:FindFirstChild("DepotConversation")
		if prior then
			prior:Destroy()
		end
		local board = Instance.new("BillboardGui")
		board.Name = "DepotConversation"
		board.Adornee = anchor
		board.Size = UDim2.fromOffset(304, 106)
		board.StudsOffsetWorldSpace = Vector3.new(0, height / 2 + 1.6, 0)
		board.MaxDistance = 19
		board.AlwaysOnTop = true
		local text = Instance.new("TextLabel")
		text.Size = UDim2.fromScale(1, 1)
		text.BackgroundColor3 = Color3.fromRGB(35, 31, 24)
		text.BackgroundTransparency = 0.1
		text.TextColor3 = Color3.fromRGB(249, 218, 161)
		text.TextSize = 16
		text.Font = Enum.Font.GothamMedium
		text.TextWrapped = true
		text.TextScaled = true
		local bounds = Instance.new("UITextSizeConstraint")
		bounds.MinTextSize = 13
		bounds.MaxTextSize = 16
		bounds.Parent = text
		text.Text = name .. "\n" .. reply(player)
		text.Parent = board
		board.Parent = gui
		game:GetService("Debris"):AddItem(board, 7)
	end)
end
