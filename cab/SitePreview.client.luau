-- Local survey only. No camera override or server-made preview pieces.
local player = game:GetService("Players").LocalPlayer
local gui = player:WaitForChild("PlayerGui"):WaitForChild("CampLedger")
local selection = gui:WaitForChild("PreviewSite")
local ledger = game:GetService("ReplicatedStorage"):WaitForChild("CampLedger")
local V = Vector3.new
local amber = Color3.fromRGB(245, 191, 98)
local blue = Color3.fromRGB(130, 209, 229)
local green = Color3.fromRGB(172, 214, 144)
local blocked = Color3.fromRGB(237, 124, 88)
local selected, moving, anchor, drawing
local links = {}

local function clear()
	if anchor then
		drawing:Destroy()
		anchor:Destroy()
		drawing, anchor = nil, nil
	end
end

-- AlwaysOnTop keeps the survey legible across the depot. Align access to
-- the same four-stud square on local -Z as the server's clearance check.
local function box(name, offset, size, color, transparency)
	local shape = Instance.new("BoxHandleAdornment")
	shape.Name = name
	shape.Adornee = anchor
	shape.CFrame = offset
	shape.Size = size
	shape.Color3 = color
	shape.Transparency = transparency
	shape.AlwaysOnTop = true
	shape.ZIndex = 1
	shape.Parent = drawing
end

-- A small north-up plan remains readable when the plot is behind the
-- camera or the ledger. Leave the desk controls clear on narrow screens.
local function plan(base, span, entry, color)
	if gui.AbsoluteSize.X < 935 then
		return
	end
	local card = Instance.new("Frame")
	card.Name = "Plan"
	card.Size = UDim2.fromOffset(160, 190)
	card.Position = UDim2.new(0.5, -455, 0.5, -95)
	card.BackgroundColor3 = Color3.fromRGB(31, 35, 33)
	card.BorderSizePixel = 0
	card.Parent = drawing
	local scale = 115 / (math.max(span.X, span.Z) + 8)
	local angle = math.deg(math.atan2(base.RightVector.Z, base.RightVector.X))
	local function tile(name, point, width, depth, tint)
		local piece = Instance.new("Frame")
		piece.Name = name
		piece.AnchorPoint = Vector2.new(0.5, 0.5)
		piece.Position = UDim2.fromOffset(80 + point.X * scale, 86 + point.Z * scale)
		piece.Size = UDim2.fromOffset(width * scale, depth * scale)
		piece.Rotation = angle
		piece.BackgroundColor3 = tint
		piece.BorderSizePixel = 0
		piece.Parent = card
	end
	tile("Floor", V(0, 0, 0), span.X, span.Z, color)
	tile("Entry", base:VectorToWorldSpace(entry.Position), 4, 4, Color3.fromRGB(241, 237, 217))
	local dx, dz = base.X + 41, base.Z - 74
	local points = { "N", "NE", "E", "SE", "S", "SW", "W", "NW" }
	local heading = points[1 + math.round(math.atan2(dx, -dz) * 4 / math.pi) % 8]
	local function caption(y, value)
		local line = Instance.new("TextLabel")
		line.BackgroundTransparency = 1
		line.Position = UDim2.fromOffset(0, y)
		line.Size = UDim2.fromOffset(160, 26)
		line.Font = Enum.Font.GothamMedium
		line.TextColor3 = color
		line.TextSize = 13
		line.Text = value
		line.Parent = card
	end
	caption(0, "NORTH")
	caption(141, "White square = entry")
	caption(162, string.format("%d studs %s of desk", math.round(math.sqrt(dx * dx + dz * dz)), heading))
end

local function refresh()
	clear()
	if not selected then
		return
	end
	local base = ledger:GetAttribute("plot" .. selected)
	local span = ledger:GetAttribute("size" .. selected)
	local occupied = ledger:GetAttribute("occupied" .. selected)
	if not base or not span or occupied == nil then
		return
	end
	local cabin = selected <= 5
	local locker = selected >= 11
	local kind = if cabin then "Cabin" elseif locker then "Reserve locker" else "Tank"
	local color = if occupied then blocked elseif cabin then amber elseif locker then green else blue
	anchor = Instance.new("Part")
	anchor.Name = "Local plot survey"
	anchor.Size = V(0.1, 0.1, 0.1)
	anchor.CFrame = base
	anchor.Anchored = true
	anchor.CanCollide, anchor.CanTouch, anchor.CanQuery, anchor.CastShadow = false, false, false, false
	anchor.Transparency = 1
	anchor.Parent = workspace

	drawing = Instance.new("ScreenGui")
	drawing.Name = "Site survey"
	drawing.ResetOnSpawn = false
	drawing.Parent = gui.Parent
	box("Footprint", CFrame.new(0, 0.09, 0), V(span.X, 0.18, span.Z), color, 0.38)
	box("Envelope", CFrame.new(0, span.Y * 0.5, 0), span, color, 0.87)
	local entry = CFrame.new(if cabin then 3 else 0, 0.12, -span.Z * 0.5 - 2)
	plan(base, span, entry, color)
	box("Access", entry, V(4, 0.24, 4), Color3.fromRGB(241, 237, 217), 0.08)

	local sign = Instance.new("BillboardGui")
	sign.Name = "Plot"
	sign.Adornee = anchor
	sign.AlwaysOnTop = true
	sign.StudsOffsetWorldSpace = V(0, span.Y + 3, 0)
	sign.Size = UDim2.fromOffset(220, if locker then 64 else 45)
	sign.Parent = drawing
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(31, 35, 33)
	label.BackgroundTransparency = 0.12
	label.TextColor3 = color
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 14
	local price = if moving then "Move free" elseif cabin then "4 scrap" else "3 scrap"
	local status = if occupied then "Occupied" else "White square = entry"
	if locker then
		status = "Holds 30 scrap\n" .. status
		if not moving and not occupied then
			for index = 11, 13 do
				if ledger:GetAttribute("occupied" .. index) then
					price = "Built at " .. index
					break
				end
			end
		end
	end
	label.Text = string.format("%s %d / %s\n%s", kind, selected, price, status)
	label.Parent = sign
end

links[1] = selection.Event:Connect(function(index, move)
	selected = if type(index) == "number" and index >= 1 and index <= 13 and index % 1 == 0 then index else nil
	moving = move == true
	refresh()
end)
links[2] = ledger.AttributeChanged:Connect(function(key)
	if
		selected
		and (
			key == "plot" .. selected
			or key == "size" .. selected
			or key == "occupied" .. selected
			or (selected >= 11 and key:match("^occupied1[123]$"))
		)
	then
		refresh()
	end
end)
links[3] = player.CharacterRemoving:Connect(function()
	selected = nil
	clear()
end)
local function stop()
	for _, link in links do
		link:Disconnect()
	end
	table.clear(links)
	clear()
end
links[4] = gui.Destroying:Connect(stop)
links[5] = script.Destroying:Connect(stop)
links[6] = ledger.Destroying:Connect(stop)
links[7] = gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refresh)
