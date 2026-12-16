-- One rescue per fallen character. No client supplies a destination or a helper.
return function(players, root, remote, findSite)
	local pending, serial = {}, 0
	local live = true
	local function nearby(player, point, range)
		local char = player.Character
		local h = char and char.Parent and char:FindFirstChildOfClass("Humanoid")
		local body = h and h.Health > 0 and char:FindFirstChild("HumanoidRootPart")
		return player.Parent == players and body and (body.Position - point).Magnitude <= range
	end
	local function reachable(owner, point)
		for _, other in players:GetPlayers() do
			if other ~= owner and nearby(other, point, 135) then
				return true
			end
		end
		return false
	end
	local function finish(ticket, site, abandon)
		local player = ticket.player
		if pending[player] ~= ticket then
			return
		end
		pending[player] = nil
		ticket.marker:Destroy()
		if player.Parent == players and not abandon then
			remote:FireClient(player, ticket.token, 0)
			task.spawn(ticket.resume, site)
		end
	end
	local function canHelp(ticket, helper)
		if
			pending[ticket.player] ~= ticket
			or helper == ticket.player
			or workspace:GetServerTimeNow() >= ticket.deadline
			or not nearby(helper, ticket.point, 9)
		then
			return false
		end
		local char = helper.Character
		local h = char:FindFirstChildOfClass("Humanoid")
		local head = char:FindFirstChild("Head")
		if not head or h.Sit or h.SeatPart then
			return false
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { char, ticket.char, ticket.marker }
		params.RespectCanCollide = true
		return not workspace:Raycast(head.Position, ticket.point - head.Position, params)
	end
	local function begin(player, char, resume)
		local body = char:FindFirstChild("HumanoidRootPart")
		if not live or not body or player.Character ~= char or player.Parent ~= players then
			return false
		end
		local point = body.Position
		if pending[player] then
			finish(pending[player], nil, true)
		end
		if not reachable(player, point) or not findSite(point, { char }) then
			return false
		end
		serial += 1
		local marker = Instance.new("Part")
		marker.Name = "Crew rescue"
		marker.Anchored = true
		marker.CanCollide, marker.CanTouch, marker.CanQuery = false, false, false
		marker.CastShadow = false
		marker.Transparency = 1
		marker.Size = Vector3.one
		marker.Position = point
		local board = Instance.new("BillboardGui")
		board.Size = UDim2.fromOffset(210, 28)
		board.StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0)
		board.AlwaysOnTop = true
		board.MaxDistance = 155
		board.Parent = marker
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundColor3 = Color3.fromRGB(96, 41, 26)
		label.BackgroundTransparency = 0.1
		label.BorderSizePixel = 0
		label.Font = Enum.Font.GothamMedium
		label.TextColor3 = Color3.fromRGB(255, 237, 190)
		label.TextScaled = true
		label.Text = "+  " .. player.DisplayName .. "  /  15s"
		label.Parent = board
		local key = Instance.new("ProximityPrompt")
		key.ObjectText = player.DisplayName
		key.ActionText = "Revive"
		key.HoldDuration = 1.5
		key.MaxActivationDistance = 8
		-- The fallen avatar can obscure its own prompt. The server checks
		-- the helper's actual sightline throughout the hold and on completion.
		key.RequiresLineOfSight = false
		key.KeyboardKeyCode = Enum.KeyCode.Q
		key.GamepadKeyCode = Enum.KeyCode.ButtonR1
		key.Parent = marker
		local ticket = {
			player = player,
			char = char,
			point = point,
			marker = marker,
			token = serial,
			deadline = workspace:GetServerTimeNow() + 15,
			resume = resume,
		}
		pending[player] = ticket
		local holds = {}
		key.PromptButtonHoldBegan:Connect(function(helper)
			if canHelp(ticket, helper) then
				holds[helper] = { char = helper.Character, started = os.clock() }
			end
		end)
		local function complete(helper, minimum)
			local hold = holds[helper]
			holds[helper] = nil
			if not hold or hold.char ~= helper.Character
				or os.clock() - hold.started < minimum or not canHelp(ticket, helper)
			then
				return
			end
			local site = findSite(point, { char, marker })
			if site then
				finish(ticket, site)
			else
				key.ActionText = "Clear space to revive"
			end
		end
		-- A slow client may release after a full hold without firing Triggered.
		-- Both events consume one hold, so only one can resume the casualty.
		key.PromptButtonHoldEnded:Connect(function(helper)
			complete(helper, key.HoldDuration)
		end)
		key.Triggered:Connect(function(helper)
			complete(helper, key.HoldDuration - 0.15)
		end)
		marker.Parent = root
		remote:FireClient(player, ticket.token, ticket.deadline)
		task.spawn(function()
			while pending[player] == ticket do
				local left = ticket.deadline - workspace:GetServerTimeNow()
				if player.Character and player.Character ~= char then
					finish(ticket, nil, true)
				elseif left <= 0 or not reachable(player, point) then
					finish(ticket)
				else
					label.Text = "+  " .. player.DisplayName .. "  /  " .. math.ceil(left) .. "s"
					for helper, hold in holds do
						if hold.char ~= helper.Character or not canHelp(ticket, helper) then
							holds[helper] = nil
						end
					end
					task.wait(math.min(0.25, left))
				end
			end
		end)
		return true
	end
	local skip = remote.OnServerEvent:Connect(function(player, token)
		local ticket = pending[player]
		if ticket and ticket.token == token then
			finish(ticket)
		end
	end)
	local leave = players.PlayerRemoving:Connect(function(player)
		if pending[player] then
			finish(pending[player], nil, true)
		end
	end)
	root.Destroying:Once(function()
		live = false
		leave:Disconnect()
		skip:Disconnect()
		-- CrewSpawn suspended the normal timer when it handed off this death.
		-- Release connected casualties to camp even when the world disappears.
		for _, ticket in pending do
			finish(ticket)
		end
	end)
	return {
		begin = begin,
		land = function(player, site)
			if live and player.Parent == players and player.Character then
				return findSite(site, { player.Character })
			end
			return nil
		end,
	}
end
