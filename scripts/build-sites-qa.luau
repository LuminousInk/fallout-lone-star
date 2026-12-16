-- Run in the Studio Edit command bar on an unpublished disposable candidate.
local run = game:GetService("RunService")
assert(game.PlaceId == 0 and run:IsStudio() and not run:IsRunning(), "Local Studio Edit mode only")
assert(not game.ReplicatedStorage:FindFirstChild("BuildSitesCheck"), "Build test already installed")
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "BuildSitesCheck"
client.Source = [==[
local player = game.Players.LocalPlayer
if game.PlaceId ~= 0 or not game:GetService("RunService"):IsStudio() or player.UserId >= 0 then return end
local camp = workspace:WaitForChild("Strawn")
local channel = game.ReplicatedStorage:WaitForChild("BuildSitesCheck")
local mailbox = game.ReplicatedStorage:WaitForChild("DepotCheckpoint")
local gui = player:WaitForChild("PlayerGui"):WaitForChild("Checkpoints")
local received
local visible, using = {}, false
local prompts = game:GetService("ProximityPromptService")
prompts.PromptShown:Connect(function(key)
	visible[key] = true
end)
prompts.PromptHidden:Connect(function(key)
	visible[key] = nil
end)
mailbox.OnClientEvent:Connect(function(message, code, editable, _, cloud)
	task.wait(0.1)
	local field = gui:FindFirstChildWhichIsA("TextBox", true)
	if cloud or not gui.Enabled or (code and (not field or not field.Visible or field.Text ~= code)) then
		channel:FireServer("error", "Mailbox did not show the local checkpoint")
		return
	end
	if code then
		field:ReleaseFocus()
		received = field.Text
		channel:FireServer(if editable then "load" else "save", received)
	elseif message == "Camp restored" then
		channel:FireServer("restored")
	elseif message == "Only the host can manage checkpoints" then
		channel:FireServer("denied")
	else
		channel:FireServer("error", message)
	end
	-- Simulate dismissing the checkpoint after reading its contents.
	-- County suppresses world input for as long as this window is open.
	gui.Enabled = false
end)
local ledger = game.ReplicatedStorage:WaitForChild("CampLedger")
ledger.OnClientEvent:Connect(function(message)
	if type(message) == "string" and message:match("^Clear site ") then
		channel:FireServer("blocked", message)
	end
end)
channel.OnClientEvent:Connect(function(name, action, index)
	if name == "survey" or name == "cycle" or name == "build" then
		local fence = camp:FindFirstChild("WorkshopFence", true)
		local limit = os.clock() + 6
		repeat
			task.wait()
			if not fence then fence = camp:FindFirstChild("WorkshopFence", true) end
			if not fence then continue end
			local camera, point = workspace.CurrentCamera, fence.Parent.Position
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = CFrame.lookAt(point + Vector3.new(0, 5, 8), point)
			camera.Focus = CFrame.new(point)
			local marker = fence.Parent:FindFirstChild("Next barricade")
			if not marker or not marker.Enabled or not visible[fence] then continue end
			if name == "survey" then
				local at = marker.StudsOffsetWorldSpace + fence.Parent.Position - Vector3.new(0, 4, 0)
				if (at - action).Magnitude < 0.1 and marker.TextLabel.Text:find(index, 1, true) then
					channel:FireServer("survey")
					return
				end
				continue
			end
			local target = fence
			if name == "cycle" then
				for _, key in fence.Parent:GetChildren() do
					if key:IsA("ProximityPrompt") and key.ObjectText == "Fence site" then target = key end
				end
				if target == fence or not visible[target] or target.GamepadKeyCode ~= Enum.KeyCode.ButtonR1 then continue end
			end
			local fired = false
			local link = target.Triggered:Connect(function() fired = true end)
			target:InputHoldBegin()
			repeat task.wait() until fired or os.clock() >= limit
			target:InputHoldEnd()
			link:Disconnect()
			if fired then channel:FireServer(name) return end
		until os.clock() >= limit
		channel:FireServer("error", player.Name .. " failed " .. name .. " / " .. tostring(fence and fence.ActionText))
		return
	end
	if name == "request" then
		ledger:FireServer(action, index)
		return
	elseif name == "inspect" then
		local limit = os.clock() + 10
		repeat
			local matching = ledger:GetAttribute("reserve") == 5 and ledger:GetAttribute("scrap") == 0
			for i = 1, 13 do
				if ledger:GetAttribute("occupied" .. i) ~= (table.find(index, i) ~= nil) then
					matching = false
				end
			end
			if matching then
				channel:FireServer(action)
				return
			end
			task.wait(0.1)
		until os.clock() >= limit
		channel:FireServer("error", "Layout mismatch on " .. player.Name .. " during " .. action)
		return
	elseif name == "seed" then
		-- Exercise normal validation of a legacy checkpoint, with no buildings.
		mailbox:FireServer("STR1-15-0-0-100")
		return
	end
	if name == "apply" then
		mailbox:FireServer(received)
		return
	end
	repeat task.wait(0.1) until not using
	local limit = os.clock() + 8
	repeat
		task.wait(0.2)
		for _, key in camp:GetDescendants() do
			if key:IsA("ProximityPrompt") and key.Enabled and (key.ActionText == name or key.ObjectText == name)
				and (player.Character:GetPivot().Position - key.Parent.Position).Magnitude <= key.MaxActivationDistance then
				local camera = workspace.CurrentCamera
				local point = key.Parent.Position
				camera.CameraType = Enum.CameraType.Scriptable
				camera.CFrame = CFrame.lookAt(point + Vector3.new(0, 5, 8), point)
				camera.Focus = CFrame.new(point)
				if not visible[key] then continue end
				using = true
				local fired = false
				local connection = key.Triggered:Connect(function() fired = true end)
				key:InputHoldBegin()
				local release = os.clock() + key.HoldDuration + 2
				repeat task.wait(0.1) until fired or not key.Enabled or os.clock() > release
				if key.Parent then key:InputHoldEnd() end
				connection:Disconnect()
				task.wait(0.3)
				using = false
				if fired or not key.Enabled then return end
			end
		end
	until os.clock() > limit
	local nearby = { "enabled=" .. tostring(prompts.Enabled), "focus=" .. tostring(game:GetService("UserInputService"):GetFocusedTextBox()), "scrap=" .. tostring(camp:GetAttribute("scrap")) }
	for _, k in camp:GetDescendants() do
		if k:IsA("ProximityPrompt") and k.ActionText == name then
			table.insert(nearby, "target=" .. tostring(k.Parent.Position) .. "/" .. tostring(k.Enabled))
		end
	end
	for key in visible do
		table.insert(nearby, key.ActionText)
	end
	channel:FireServer("error", "No usable prompt for " .. name .. " at " .. tostring(player.Character:GetPivot().Position) .. " visible " .. table.concat(nearby, ", "))
end)
repeat task.wait(0.2) until camp:GetAttribute("Ready") and player.Character and player.Character.PrimaryPart
channel:FireServer("ready")
]==]
local report = Instance.new("RemoteEvent")
report.Name = client.Name
report.Parent = game.ReplicatedStorage
client.Parent = game.StarterPlayer.StarterPlayerScripts
local server = Instance.new("Script")
server.Name = "LocalBuildSites"
server.Source = [==[
local studio = game:GetService("StudioTestService")
local players = game.Players
local channel = game.ReplicatedStorage.BuildSitesCheck
local replies, failure = {}, nil
channel.OnServerEvent:Connect(function(p, kind, value)
	if kind == "error" then failure = value end
	replies[p] = { kind = kind, value = value }
end)
local function waitFor(seconds, test, reason)
	local limit = os.clock() + seconds
	repeat
		assert(not failure, tostring(failure))
		if test() then return end
		task.wait(0.1)
	until os.clock() >= limit
	error(reason .. " / scrap " .. tostring(workspace.Strawn:GetAttribute("scrap")))
end
local function localOnly()
	assert(game.PlaceId == 0 and game:GetService("RunService"):IsStudio(), "Local Studio only")
	for _, p in players:GetPlayers() do
		assert(p.UserId < 0, "Simulated players only")
	end
end
local function use(p, name)
	localOnly()
	local camp = workspace.Strawn
	for _, key in camp:GetDescendants() do
		if key:IsA("ProximityPrompt") and (key.ActionText == name or key.ObjectText == name) and key.Enabled then
			local point = key.Parent.Position
			-- Stand outside the adjacent box's prompt radius.
			local side = if name == "Save camp" then -1 else 1
			local body = p.Character.PrimaryPart
			body.Anchored = true
			p.Character:PivotTo(CFrame.lookAt(point + Vector3.new(side * 1.6, 1, 0), point))
			replies[p] = nil
			channel:FireClient(p, name)
			return
		end
	end
	error("Missing prompt " .. name)
end
local ok, result = pcall(function()
	waitFor(95, function()
		localOnly()
		local crew = players:GetPlayers()
		if #crew ~= 2 then return false end
		for _, p in crew do
			if not replies[p] or replies[p].kind ~= "ready" then return false end
		end
		return true
	end, "Two local clients did not load")
	local camp = workspace.Strawn
	local function scrap()
		return camp:GetAttribute("scrap")
	end
	assert(scrap() == 0, "Expected a fresh server")
	local crew = players:GetPlayers()
	local host, guest
	for _, p in crew do
		use(p, "Save camp")
		waitFor(12, function() return replies[p] end, "No initial save response")
		if replies[p].kind == "save" then
			host = p
		elseif replies[p].kind == "denied" then
			guest = p
		end
	end
	assert(host and guest, "Expected one authorized host")
	local function restore(snapshot)
		use(host, "Restore camp")
		waitFor(12, function() return replies[host] and replies[host].kind == "load" end, "Restore box")
		if snapshot then
			assert(replies[host].value == snapshot, "Free moves changed saved layout")
		end
		replies[host], replies[guest] = nil, nil
		channel:FireClient(host, if snapshot then "apply" else "seed")
		waitFor(10, function()
			for _, p in crew do
				if not replies[p] then return false end
				assert(replies[p].kind == "restored", "Restore rejected")
			end
			return true
		end, "Both clients must receive restore")
	end
	restore(nil)
	assert(scrap() == 15, "Legacy restore balance")
	local ledger = game.ReplicatedStorage.CampLedger
	local sites = require(game.ServerScriptService.Strawn.BuildSites)
	local ground = require(game.ServerScriptService.Strawn.Ground)
	local fence = assert(camp:FindFirstChild("WorkshopFence", true), "Missing fence prompt")
	local point = fence.Parent.Position
	for i, p in crew do
		p.Character.PrimaryPart.Anchored = true
		p.Character:PivotTo(CFrame.new(point + Vector3.new(i * 4 - 6, 1, -2)))
	end
	local function survey(x, z, bonus)
		local position = ground.required(x, z)
		for _, p in crew do
			replies[p] = nil
			channel:FireClient(p, "survey", position, bonus)
		end
		waitFor(9, function()
			return replies[host] and replies[host].kind == "survey" and replies[guest] and replies[guest].kind == "survey"
		end, "Both survey markers")
	end
	local function act(p, verb)
		replies[p] = nil
		channel:FireClient(p, verb)
	end
	survey(-15, 120, "South -1")
	local began, moved = false, false
	local started = fence.PromptButtonHoldBegan:Connect(function(p)
		if p == host then began = true end
	end)
	local changed = fence:GetAttributeChangedSignal("FenceSite"):Connect(function() moved = began end)
	act(guest, "cycle")
	task.wait(0.14)
	act(host, "build")
	waitFor(9, function()
		return replies[host] and replies[host].kind == "build" and replies[guest] and replies[guest].kind == "cycle"
	end, "Concurrent holds")
	started:Disconnect()
	changed:Disconnect()
	assert(moved and scrap() == 15, "Survey move did not interrupt purchase")
	for _, gate in {{122, -15, "East -2"}, {-122, 15, "West -2"}, {15, 120, "South -1"}, {-15, 120, "South -1"}} do
		survey(table.unpack(gate))
		act(guest, "cycle")
		waitFor(9, function() return replies[guest] and replies[guest].kind == "cycle" end, "Cycle")
	end
	survey(122, -15, "East -2")
	act(host, "build")
	waitFor(9, function() return scrap() == 12 and camp:GetAttribute("fenceMask") == 2 end, "One east fence")
	survey(-15, 120, "South -1")
	restore(nil)
	assert(scrap() == 15 and camp:GetAttribute("fenceMask") == nil and camp:GetAttribute("barricades") == 0, "Restore retained custom fence")
	local desk
	for _, p in camp:GetDescendants() do
		if p:IsA("ProximityPrompt") and p.ObjectText == "Camp ledger" then desk = p.Parent.Position end
	end
	assert(desk, "Missing camp desk")
	local function stand(p, point)
		p.Character.PrimaryPart.Anchored = true
		p.Character:PivotTo(CFrame.new(point))
	end
	local function atDesk()
		stand(host, desk + Vector3.new(4, 2, -3))
		stand(guest, desk + Vector3.new(-4, 2, -3))
	end
	atDesk()
	local function selectSite(order)
		for _, i in order do
			local frame, size = sites.sample(ground, i)
			if not ledger:GetAttribute("occupied" .. i) and frame and sites.clear(frame, size, i) then return i end
		end
		error("No clear plot among " .. table.concat(order, ","))
	end
	local orders = { {4, 5, 1, 2, 3}, {10, 9, 6, 7, 8}, {13, 12, 11} }
	local models = { {"Cabin", "Shed"}, {"Water", "Cistern"}, {"Reserve", "Crate"} }
	local function request(p, action, index, check)
		task.wait(0.35)
		channel:FireClient(p, "request", action, index)
		waitFor(6, check, action .. " at " .. tostring(index))
	end
	local function inspect(layout, phase)
		for n, i in layout do
			local frame, size = sites.sample(ground, i)
			local name, key = table.unpack(models[n])
			local folder = camp.Workforce:FindFirstChild(name)
			local model = folder and folder:FindFirstChild(key)
			assert(model and frame and (model:GetPivot().Position - frame.Position).Magnitude < 0.1, "Ground fit " .. name)
			assert((ledger:GetAttribute("plot" .. i).Position - frame.Position).Magnitude < 0.1, "Preview mismatch")
			if n == 1 then
				local foot = folder:FindFirstChild("Footing")
				assert(foot and math.abs(foot.Position.Y + foot.Size.Y / 2 - frame.Y) < 0.05, "Cabin footing")
			elseif n == 3 then
				local count = 0
				for _, keyPart in model:GetDescendants() do
					if keyPart:IsA("ProximityPrompt") and keyPart.ObjectText == "Reserve locker" then count += 1 end
				end
				assert(count == 2, "Reserve locker prompts")
			end
			local entrance = frame * CFrame.new(if n == 1 then 3 else 0, 3, -size.Z / 2 - 2)
			for _, part in workspace:GetPartBoundsInBox(entrance, Vector3.new(3.8, 5.9, 3.8)) do
				assert(part == workspace.Terrain or not part.CanCollide, "Blocked entry " .. part:GetFullName())
			end
		end
		assert(ledger:GetAttribute("housing") == 6 and ledger:GetAttribute("water") == 6, "Capacity changed")
		for _, p in crew do
			replies[p] = nil
			channel:FireClient(p, "inspect", phase, layout)
		end
		waitFor(12, function()
			for _, p in crew do
				if not replies[p] or replies[p].kind ~= phase then return false end
			end
			return true
		end, "Layout replication " .. phase)
	end
	local original, moved = {}, {}
	for n, action in {"housing", "water", "locker"} do
		local i = selectSite(orders[n])
		original[n] = i
		if n == 1 then
			local frame, size = sites.sample(ground, i)
			stand(guest, frame * Vector3.new(3, 3, -size.Z / 2 - 2))
			replies[host] = nil
			request(host, action, i, function() return replies[host] and replies[host].kind == "blocked" end)
			assert(scrap() == 15 and not ledger:GetAttribute("occupied" .. i), "Blocked entrance charged")
			atDesk()
		end
		request(if n == 2 then guest else host, action, i, function() return ledger:GetAttribute("occupied" .. i) end)
		assert(scrap() == ({11, 8, 5})[n], "Cost " .. action)
	end
	request(guest, "deposit", nil, function() return ledger:GetAttribute("reserve") == 5 end)
	inspect(original, "built")
	use(host, "Save camp")
	waitFor(12, function() return replies[host] and replies[host].kind == "save" end, "Save layout")
	local snapshot = replies[host].value
	atDesk()
	for n, from in original do
		local i = selectSite(orders[n])
		assert(i ~= from, "Occupied plot accepted")
		moved[n] = i
		request(if n == 2 then host else guest, "moveSite", from * 16 + i, function()
			return ledger:GetAttribute("occupied" .. i) and not ledger:GetAttribute("occupied" .. from)
		end)
	end
	inspect(moved, "moved")
	restore(snapshot)
	inspect(original, "reloaded")
	return "Two clients, four fence previews, cancelled hold, east build, reset, cabin/cistern/locker " .. table.concat(original, ",") .. " moved to " ..
		table.concat(moved, ",") .. ", restored with five reserve scrap"
end)
studio:EndTest(game:GetService("HttpService"):JSONEncode({ ok = ok, result = tostring(result) }))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "LocalBuildSites")
end)
server:Destroy()
client:Destroy()
report:Destroy()
assert(ok, tostring(result))
return result
