-- Shared look and input rules for the small Strawn panels: translucent amber
-- cards, 44 px minimum targets, gamepad focus that is released on close and
-- a hide rule for vehicle seats. Pure construction; callers own behavior.
local UI = {}
UI.fill = Color3.fromRGB(34, 31, 24)
UI.header = Color3.fromRGB(48, 41, 31)
UI.stroke = Color3.fromRGB(158, 122, 68)
UI.amber = Color3.fromRGB(255, 190, 86)
UI.cream = Color3.fromRGB(255, 228, 174)
UI.teal = Color3.fromRGB(110, 243, 220)
UI.rust = Color3.fromRGB(142, 52, 31)
UI.minimum = 44

-- Translucent card with a hairline stroke and a size cap for small screens.
function UI.card(parent, name, maxWidth, maxHeight)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundColor3 = UI.fill
	frame.BackgroundTransparency = 0.16
	frame.BorderSizePixel = 0
	local stroke = Instance.new("UIStroke")
	stroke.Color = UI.stroke
	stroke.Thickness = 1
	stroke.Transparency = 0.38
	stroke.Parent = frame
	local cap = Instance.new("UISizeConstraint")
	cap.MaxSize = Vector2.new(maxWidth, maxHeight)
	cap.Parent = frame
	frame.Parent = parent
	return frame
end

function UI.label(parent, text, size, color, code)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = if code then Enum.Font.Code else Enum.Font.GothamMedium
	label.TextSize = size
	label.TextColor3 = color or UI.cream
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextWrapped = true
	label.Text = text
	label.Parent = parent
	return label
end

-- Tap target never smaller than 44 x 44. Callers pass the wanted width.
function UI.button(parent, text, width)
	local button = Instance.new("TextButton")
	button.Size = UDim2.fromOffset(math.max(UI.minimum, width or UI.minimum), UI.minimum)
	button.BackgroundColor3 = UI.header
	button.BorderSizePixel = 0
	button.Font = Enum.Font.GothamMedium
	button.TextSize = 15
	button.TextColor3 = UI.cream
	button.TextWrapped = true
	button.AutoButtonColor = true
	button.Text = text
	local stroke = Instance.new("UIStroke")
	stroke.Color = UI.stroke
	stroke.Transparency = 0.38
	stroke.Parent = button
	button.Parent = parent
	return button
end

-- Wanted size in pixels, widened to the minimum tap target.
function UI.target(width, height)
	return Vector2.new(math.max(UI.minimum, width), math.max(UI.minimum, height))
end

function UI.seated(player)
	local char = player.Character
	local h = char and char:FindFirstChildOfClass("Humanoid")
	return h ~= nil and (h.Sit or h.SeatPart ~= nil)
end

-- Gamepad users land on the primary button; others keep camera and movement.
function UI.focus(selection, input, primary)
	if input.PreferredInput == Enum.PreferredInput.Gamepad and primary then
		selection.SelectedObject = primary
	end
end

-- Always clear the selection that belongs to a closing panel so driving and
-- camera input resume without a stray focus ring.
function UI.release(selection, gui)
	local selected = selection.SelectedObject
	if selected and gui and selected:IsDescendantOf(gui) then
		selection.SelectedObject = nil
	end
end

-- ButtonB closes a non-mandatory panel unless a text box has focus.
function UI.closeOnB(input, isOpen, close)
	return input.InputBegan:Connect(function(key)
		if key.KeyCode == Enum.KeyCode.ButtonB and isOpen() and not input:GetFocusedTextBox() then
			close()
		end
	end)
end

return UI
