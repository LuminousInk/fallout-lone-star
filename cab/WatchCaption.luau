-- One local exchange at a time. Anchor above the existing server job label
-- without modifying the label or adding another layer to the player's HUD.
local function line(value, limit)
	local text = string.gsub(value, "%s+", " ")
	local cut = utf8.offset(text, limit + 1)
	return if cut then string.sub(text, 1, cut - 1) else text
end

return function(model)
	local torso = model:FindFirstChild("UpperTorso")
	if not torso then
		return nil
	end
	local height = 5 -- clear the relay panels on the ledger approach
	for _, child in torso:GetChildren() do
		if child:IsA("BillboardGui") then
			height = math.max(height, child.StudsOffsetWorldSpace.Y)
		end
	end
	local board = Instance.new("BillboardGui")
	board.Name = "WatchCaption"
	board.Enabled = false
	board.Adornee = torso
	board.MaxDistance = 30
	board.AlwaysOnTop = false
	board.LightInfluence = 0
	board.Size = UDim2.fromOffset(288, 60)
	board.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	board.SizeOffset = Vector2.new(0, 0.78)
	local plate = Instance.new("Frame")
	plate.Size = UDim2.fromScale(1, 1)
	plate.BorderSizePixel = 0
	plate.BackgroundColor3 = Color3.fromRGB(32, 30, 25)
	plate.BackgroundTransparency = 0.12
	plate.Parent = board

	local function row(name, y, h, tint, font)
		local text = Instance.new("TextLabel")
		text.Name = name
		text.BackgroundTransparency = 1
		text.TextColor3 = tint
		text.Text = ""
		text.TextWrapped = true
		text.TextScaled = true
		text.Font = font
		text.Position = UDim2.fromOffset(6, y)
		text.Size = UDim2.new(1, -12, 0, h)
		local bounds = Instance.new("UITextSizeConstraint")
		bounds.MinTextSize = 12
		bounds.MaxTextSize = 15
		bounds.Parent = text
		text.Parent = plate
		return text
	end
	local speaker = row("Speaker", 2, 18, Color3.fromRGB(241, 193, 118), Enum.Font.GothamBold)
	local speech = row("Speech", 20, 37, Color3.fromRGB(250, 243, 222), Enum.Font.GothamMedium)
	board.Parent = torso

	local caption = {}
	function caption:show(name, text)
		if not board or not board.Parent then
			return
		end
		speaker.Text = line(name, 24)
		speech.Text = line(text, 64)
		board.Enabled = speech.Text ~= ""
	end
	function caption:destroy()
		if board then
			board:Destroy()
			board, speaker, speech = nil, nil, nil
		end
	end
	return caption
end
