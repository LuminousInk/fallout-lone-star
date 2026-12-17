-- Shared Pip-Boy look and input rules for the Strawn panels: phosphor green
-- text and amber warnings on near-black green glass, monospaced type, square
-- corners, corner brackets and fine scanlines. 44 px minimum targets, gamepad
-- focus that is released on close and a hide rule for vehicle seats. Pure
-- construction; callers own behavior. UI.watch recolors panels that keep their
-- own palette (see cab/PipBoyTheme.client.luau).
local UI = {}
UI.fill = Color3.fromRGB(6, 15, 9)
UI.header = Color3.fromRGB(11, 32, 19)
UI.stroke = Color3.fromRGB(46, 160, 86)
UI.amber = Color3.fromRGB(255, 190, 86)
-- Primary phosphor text. The name predates the theme and stays for callers.
UI.cream = Color3.fromRGB(150, 255, 176)
UI.green = Color3.fromRGB(122, 255, 152)
UI.dim = Color3.fromRGB(70, 168, 100)
UI.teal = Color3.fromRGB(110, 243, 220)
UI.rust = Color3.fromRGB(142, 52, 31)
UI.body = Enum.Font.Code
UI.heading = Enum.Font.RobotoMono
UI.minimum = 44

local phosphorHue = 0.375
-- Hues that count as the old tan, cream, brown and olive palette.
local warmLow, warmHigh = 0.05, 0.22

-- Map any panel color into the phosphor palette. Neutrals and desaturated warm
-- tones become green; saturated amber and orange stay as warning accents; reds,
-- blues and greens keep their meaning. Idempotent, so property hooks settle.
function UI.tone(color)
	local h, s, v = color:ToHSV()
	local neutral = s < 0.12
	local warm = h >= warmLow and h <= warmHigh
	if neutral or (warm and (s < 0.45 or v < 0.45)) then
		local green = math.clamp(0.6 - 0.35 * v, 0.2, 0.6)
		return Color3.fromHSV(phosphorHue, green, v)
	end
	return color
end

local layouts = { "UIListLayout", "UIGridLayout", "UIPageLayout", "UITableLayout" }
local function hasLayout(frame)
	for _, kind in layouts do
		if frame:FindFirstChildWhichIsA(kind) then
			return true
		end
	end
	return false
end

-- One 4 px tile with a single dark row; created once and shared.
local scanContent
local function scanTexture()
	if scanContent ~= nil then
		return scanContent or nil
	end
	local ok, content = pcall(function()
		local image = game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(4, 4) })
		local pixels = buffer.create(64)
		for y = 0, 3 do
			for x = 0, 3 do
				buffer.writeu8(pixels, (y * 4 + x) * 4 + 3, if y == 3 then 255 else 0)
			end
		end
		image:WritePixelsBuffer(Vector2.zero, Vector2.new(4, 4), pixels)
		return Content.fromObject(image)
	end)
	scanContent = if ok then content else false
	return scanContent or nil
end

-- Corner brackets and scanlines for solid panels that no layout arranges.
-- Layout parents are skipped because extra children would be arranged with
-- the real content. Returns the chrome frame or nil.
function UI.chrome(frame)
	if frame:FindFirstChild("PhosphorChrome") or hasLayout(frame) then
		return nil
	end
	local chrome = Instance.new("Frame")
	chrome.Name = "PhosphorChrome"
	chrome.BackgroundTransparency = 1
	chrome.BorderSizePixel = 0
	chrome.Size = UDim2.fromScale(1, 1)
	chrome.ZIndex = frame.ZIndex + 40
	chrome.Active = false
	chrome.Interactable = false
	local texture = scanTexture()
	if texture then
		local lines = Instance.new("ImageLabel")
		lines.Name = "Scanlines"
		lines.BackgroundTransparency = 1
		lines.Size = UDim2.fromScale(1, 1)
		lines.ImageContent = texture
		lines.ImageColor3 = Color3.new(0, 0, 0)
		lines.ImageTransparency = 0.8
		lines.ScaleType = Enum.ScaleType.Tile
		lines.TileSize = UDim2.fromOffset(4, 4)
		lines.Interactable = false
		lines.ZIndex = chrome.ZIndex
		lines.Parent = chrome
	end
	for _, corner in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } do
		for _, horizontal in { true, false } do
			local bar = Instance.new("Frame")
			bar.Name = "Bracket"
			bar.BorderSizePixel = 0
			bar.BackgroundColor3 = UI.green
			bar.AnchorPoint = Vector2.new(corner[1], corner[2])
			bar.Position = UDim2.fromScale(corner[1], corner[2])
			bar.Size = if horizontal then UDim2.fromOffset(14, 2) else UDim2.fromOffset(2, 14)
			bar.Interactable = false
			bar.ZIndex = chrome.ZIndex
			bar.Parent = chrome
		end
	end
	chrome.Parent = frame
	return chrome
end

local function isCard(frame)
	local size = frame.Size
	return frame:IsA("Frame")
		and frame.BackgroundTransparency < 0.5
		and (size.X.Offset >= 200 or size.X.Scale >= 0.2)
		and (size.Y.Offset >= 120 or size.Y.Scale >= 0.15)
end

local fonts = { [Enum.Font.Code] = true, [Enum.Font.RobotoMono] = true, [Enum.Font.Arcade] = true }

local function retone(inst, property)
	local value = inst[property]
	if typeof(value) == "Color3" then
		local mapped = UI.tone(value)
		if mapped ~= value then
			inst[property] = mapped
		end
	end
end

-- Recolor and retype one instance. Safe to call repeatedly.
function UI.skin(inst)
	if inst.Name == "PhosphorChrome" or inst:GetAttribute("NoPhosphor") then
		return
	end
	if inst:IsA("GuiObject") then
		if inst.BackgroundTransparency < 0.99 then
			retone(inst, "BackgroundColor3")
		end
		retone(inst, "BorderColor3")
		if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
			if not fonts[inst.Font] then
				inst.Font = if inst.TextSize >= 22 then UI.heading else UI.body
			end
			retone(inst, "TextColor3")
			retone(inst, "TextStrokeColor3")
		end
		if inst:IsA("TextBox") then
			retone(inst, "PlaceholderColor3")
		end
		if inst:IsA("ScrollingFrame") then
			retone(inst, "ScrollBarImageColor3")
		end
		if isCard(inst) then
			UI.chrome(inst)
		end
	elseif inst:IsA("UIStroke") then
		retone(inst, "Color")
	elseif inst:IsA("UICorner") then
		local radius = inst.CornerRadius
		-- Square the glass; keep pills and dots round.
		if radius.Scale < 0.3 and radius.Offset >= 4 then
			inst.CornerRadius = UDim.new(0, 2)
		end
	elseif inst:IsA("UIListLayout") or inst:IsA("UIGridLayout") or inst:IsA("UIPageLayout") or inst:IsA("UITableLayout") then
		local chrome = inst.Parent and inst.Parent:FindFirstChild("PhosphorChrome")
		if chrome then
			chrome:Destroy()
		end
	end
end

local watched = { "Font", "BackgroundColor3", "TextColor3", "BorderColor3", "ScrollBarImageColor3" }

-- Skin a ScreenGui, everything inside it now and everything added later, and
-- keep colors and fonts in the palette when panel code recolors them.
-- Returns a function that stops watching.
function UI.watch(gui)
	if gui:GetAttribute("NoPhosphor") then
		return function() end
	end
	local links = {}
	local function adopt(inst)
		UI.skin(inst)
		if inst.Name == "PhosphorChrome" or inst:FindFirstAncestor("PhosphorChrome") then
			return
		end
		if inst:IsA("GuiObject") then
			for _, property in watched do
				local ok, signal = pcall(inst.GetPropertyChangedSignal, inst, property)
				if ok then
					table.insert(links, signal:Connect(function()
						UI.skin(inst)
					end))
				end
			end
		elseif inst:IsA("UIStroke") then
			table.insert(links, inst:GetPropertyChangedSignal("Color"):Connect(function()
				UI.skin(inst)
			end))
		end
	end
	for _, inst in gui:GetDescendants() do
		adopt(inst)
	end
	table.insert(links, gui.DescendantAdded:Connect(adopt))
	return function()
		for _, link in links do
			link:Disconnect()
		end
		table.clear(links)
	end
end

-- Translucent card with a hairline stroke and a size cap for small screens.
function UI.card(parent, name, maxWidth, maxHeight)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundColor3 = UI.fill
	frame.BackgroundTransparency = 0.1
	frame.BorderSizePixel = 0
	local stroke = Instance.new("UIStroke")
	stroke.Color = UI.stroke
	stroke.Thickness = 1
	stroke.Transparency = 0.15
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
	label.Font = if code and size >= 22 then UI.heading else UI.body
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
	button.Font = UI.body
	button.TextSize = 15
	button.TextColor3 = UI.cream
	button.TextWrapped = true
	button.AutoButtonColor = true
	button.Text = text
	local stroke = Instance.new("UIStroke")
	stroke.Color = UI.stroke
	stroke.Transparency = 0.15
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
