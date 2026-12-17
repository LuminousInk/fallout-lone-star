--!nonstrict
local run = game:GetService("RunService")
local input = game:GetService("UserInputService")
local player = game:GetService("Players").LocalPlayer
local steer = game:GetService("ReplicatedStorage"):WaitForChild("CabInput")
-- The standard prompt drives this local survey marker for all input types.
-- Anchor at the workshop so a distant stockade never needs to be streamed.
local prompts = game:GetService("ProximityPromptService")
local active, marker, changed
local function clear()
	if changed then
		changed:Disconnect()
		marker:Destroy()
		active, marker, changed = nil, nil, nil
	end
end
prompts.PromptShown:Connect(function(key)
	if key.Name ~= "WorkshopFence" or not key.Parent then
		return
	end
	clear()
	active = key
	marker = Instance.new("BillboardGui")
	marker.Name = "Next barricade"
	marker.Size = UDim2.fromOffset(218, 26)
	marker.AlwaysOnTop = true
	marker.Enabled = false
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundColor3 = Color3.fromRGB(34, 31, 24)
	text.BackgroundTransparency = 0.14
	text.Font = Enum.Font.GothamMedium
	text.TextColor3 = Color3.fromRGB(255, 226, 166)
	text.TextSize = 14
	text.Text = "Next fence  \u{25BC}"
	text.Parent = marker
	marker.Parent = key.Parent
	local function refresh()
		if active ~= key then
			return
		end
		local point = key:GetAttribute("FenceSite")
		if point and key.Parent then
			text.Text = "Defense  /  All -3  /  " .. (key:GetAttribute("FenceBonus") or "") .. "  \u{25BC}"
			marker.StudsOffsetWorldSpace = point + Vector3.new(0, 4, 0) - key.Parent.Position
			marker.Enabled = true
		elseif marker.Enabled or not key.Parent then
			clear()
		end
	end
	changed = key:GetAttributeChangedSignal("FenceSite"):Connect(refresh)
	refresh()
end)
prompts.PromptHidden:Connect(function(key)
	if key == active then
		clear()
	end
end)
-- The default VehicleSeat keeps reporting axes while a player uses the map
-- or a desk. Send neutral input until they return to the road.
local function reading()
	local gui = player:FindFirstChild("PlayerGui")
	if not gui then
		return false
	end
	local county = gui:FindFirstChild("CountyMap")
	local map = county and county:FindFirstChild("SurveyPanel")
	local ledger = gui:FindFirstChild("CampLedger")
	local desk = ledger and ledger:FindFirstChild("Panel")
	local checkpoint = gui:FindFirstChild("Checkpoints")
	return (map and map.Visible) or (desk and desk.Visible) or (checkpoint and checkpoint.Enabled)
end
local exitGui, button, riding
local retryAt, blockedUntil = 0, 0
local function currentSeat()
	local char = player.Character
	local h = char and char:FindFirstChildOfClass("Humanoid")
	local seat = h and h.Health > 0 and h.SeatPart
	if
		seat and ((seat.Name == "Cab" and seat:IsA("VehicleSeat")) or (seat.Name == "Passenger" and seat:IsA("Seat")))
	then
		return seat
	end
	return nil
end
local function requestExit()
	if not riding or not exitGui.Enabled or riding ~= currentSeat() or input:GetFocusedTextBox() or reading() then
		return
	end
	local now = os.clock()
	if now >= retryAt then
		retryAt = now + 0.5
		button.Text = "Exiting…"
		steer:FireServer("exit", riding)
	end
end
-- Keep the desk as the full manifest. Offer the same server transaction
-- at the destination without making the driver hunt for the trade page.
local sale, shown, stoppedAt, lastPoint, nextSale
local function quote(seat)
	if not seat or seat.Name ~= "Cab" or not seat.Parent then
		return
	end
	local truck = seat.Parent
	local hub = truck:GetAttribute("FreightHub")
	if not hub then
		return
	end
	local ledger = game:GetService("ReplicatedStorage"):FindFirstChild("CampLedger")
	if
		not ledger
		or ledger:GetAttribute("freight") ~= hub
		or ledger:GetAttribute("truck") ~= truck:GetAttribute("FreightCar")
	then
		return
	end
	local buyer = ledger:GetAttribute("buyer" .. hub)
	local radius = ledger:GetAttribute("radius" .. hub)
	local p = truck:GetPivot().Position
	if buyer and radius and (p.X - buyer.X) ^ 2 + (p.Z - buyer.Z) ^ 2 <= radius ^ 2 then
		return ledger:GetAttribute("manifestRevision"), ledger, p, ledger:GetAttribute("payout")
	end
end

local function deliver()
	if not shown or not exitGui.Enabled or riding ~= currentSeat() or reading() or input:GetFocusedTextBox() then
		return
	end
	local revision, ledger, point, payout = quote(riding)
	if revision == shown and point == lastPoint and payout == sale:GetAttribute("Price") then
		nextSale = os.clock() + 0.8
		shown, sale.Visible = nil, false
		ledger:FireServer("sell", 1, revision)
	end
end

local function offer(seat, now)
	local revision, _, point, payout = quote(seat)
	if lastPoint ~= point then
		lastPoint, stoppedAt = point, now
	end
	if not revision or not payout or payout <= 0 or now - stoppedAt < 0.3 or now < (nextSale or 0) then
		shown = nil
		if sale then
			sale.Visible = false
		end
		return
	end
	if not sale then
		sale = button:Clone()
		sale.Name = "DeliverFreight"
		sale.Position = UDim2.new(0.93, -152, 0.02, 216)
		sale.Activated:Connect(deliver)
		sale.Parent = exitGui
	end
	local key = if input.PreferredInput == Enum.PreferredInput.Gamepad
		then " [D-pad right]"
		elseif input.PreferredInput == Enum.PreferredInput.Touch then ""
		else " [G]"
	sale.Text = "SELL" .. key .. "\n+" .. payout .. " Caps"
	sale:SetAttribute("Price", payout)
	shown, sale.Visible = revision, true
end

-- Short landscape screens have no room for a fourth row below the desk.
-- Keep the sale and exit separate from the lower-right jump control.
local priorSize, priorSale
local function layoutCab()
	local size = exitGui.AbsoluteSize
	if size == priorSize and sale == priorSale then
		return
	end
	priorSize, priorSale = size, sale
	local short = size.Y < 345
	local y = if size.X < 460 then 134 else 112
	local width = if short then math.clamp(math.floor((size.X * 0.86 - 122) / 2), 56, 152) else 152
	button.Size = UDim2.fromOffset(width, 46)
	button.Position = if short then UDim2.new(0.93, -114 - width, 0.02, y) else UDim2.new(0.93, -152, 0.02, 164)
	if sale then
		sale.Size = button.Size
		sale.Position = if short then UDim2.new(0.93, -122 - width * 2, 0.02, y) else UDim2.new(0.93, -152, 0.02, 216)
	end
end

local function installExit()
	exitGui = Instance.new("ScreenGui")
	exitGui.Name = "CabExit"
	exitGui.ResetOnSpawn = false
	exitGui.Enabled = false
	button = Instance.new("TextButton")
	button.Name = "ExitVehicle"
	button.Size = UDim2.fromOffset(152, 46)
	button.Position = UDim2.new(0.93, -152, 0.02, 164)
	button.BackgroundColor3 = Color3.fromRGB(37, 34, 29)
	button.BorderSizePixel = 0
	button.TextColor3 = Color3.fromRGB(255, 211, 138)
	button.Font = Enum.Font.GothamMedium
	button.TextSize = 14
	button.TextWrapped = true
	button.Selectable = false
	button.Parent = exitGui
	button.Activated:Connect(requestExit)
	exitGui.Parent = player:FindFirstChild("PlayerGui")
	local shortcut = input.InputBegan:Connect(function(key, used)
		if not used and (key.KeyCode == Enum.KeyCode.X or key.KeyCode == Enum.KeyCode.DPadLeft) then
			requestExit()
		elseif not used and (key.KeyCode == Enum.KeyCode.G or key.KeyCode == Enum.KeyCode.DPadRight) then
			deliver()
		end
	end)
	local feedback = steer.OnClientEvent:Connect(function(message, seat, char, destination)
		if message == "land" and char and char == player.Character then
			-- The rider can still own a seated physics frame. Apply the same
			-- server-selected pose locally once the seat joint is gone.
			local h = char:FindFirstChildOfClass("Humanoid")
			if not h or (h.SeatPart and h.SeatPart ~= seat) then
				return
			end
			h.Sit = false
			local deadline = os.clock() + 0.6
			while h.SeatPart == seat and seat and os.clock() < deadline do
				run.Heartbeat:Wait()
			end
			local root = h.RootPart
			if char == player.Character and root and not h.SeatPart and h.Health > 0 then
				char:PivotTo(destination)
				root.AssemblyLinearVelocity = Vector3.zero
				root.AssemblyAngularVelocity = Vector3.zero
			end
		elseif message == "exitBlocked" and seat == riding and riding == currentSeat() then
			blockedUntil = os.clock() + 2.5
		end
	end)
	exitGui.Destroying:Connect(function()
		shortcut:Disconnect()
		feedback:Disconnect()
		sale, shown, lastPoint = nil, nil, nil
		priorSize, priorSale = nil, nil
		exitGui, button, riding = nil, nil, nil
	end)
end
-- Keep road signs clear without suppressing SiegeAlert or route guidance.
local hiddenStats
local function roadView(seat)
	if seat then
		local camp = workspace:FindFirstChild("Strawn")
		if camp and camp:GetAttribute("remaining") == 0 then
			if hiddenStats and hiddenStats.Parent then
				return
			end
			local gui = player:FindFirstChild("PlayerGui")
			local depot = gui and gui:FindFirstChild("Depot")
			local stats = depot and depot:FindFirstChild("TextLabel")
			if stats and stats.Visible then
				hiddenStats = stats
				stats.Visible = false
			end
			return
		end
	end
	if hiddenStats then
		if hiddenStats.Parent then
			hiddenStats.Visible = true
		end
		hiddenStats = nil
	end
end
local elapsed = 0
run.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 0.075 then
		return
	end
	elapsed = 0
	local seat = currentSeat()
	roadView(seat)
	if seat ~= riding then
		riding, retryAt, blockedUntil = seat, 0, 0
		shown, lastPoint = nil, nil
	end
	if not seat then
		if exitGui then
			exitGui.Enabled = false
		end
		return
	end
	local busy = input:GetFocusedTextBox() or reading()
	if not exitGui and seat.Parent and player:FindFirstChild("PlayerGui") then
		installExit()
	end
	local now = os.clock()
	if exitGui then
		exitGui.Enabled = not busy
		offer(if not busy and now >= retryAt then seat else nil, now)
		layoutCab()
		button.Text = if now < blockedUntil
			then "Exit blocked\nMove to open ground"
			elseif now < retryAt then "Exiting…"
			elseif input.PreferredInput == Enum.PreferredInput.Gamepad then "EXIT  [D-pad ←]"
			elseif input.PreferredInput == Enum.PreferredInput.Touch then "EXIT VEHICLE"
			else "EXIT  [X]"
	end
	if seat.Name ~= "Cab" then
		return
	end
	if busy or now < retryAt then
		steer:FireServer(0, 0)
	else
		steer:FireServer(seat.ThrottleFloat, seat.SteerFloat)
	end
end)
