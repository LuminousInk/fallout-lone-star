-- Run in the Studio Edit command bar on an unpublished disposable candidate.
local run = game:GetService("RunService")
assert(game.PlaceId == 0 and run:IsStudio() and not run:IsRunning(), "Local Studio Edit mode only")
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "HostChangeCheck"
client.Source = [==[
local player = game.Players.LocalPlayer
if game.PlaceId ~= 0 or not game:GetService("RunService"):IsStudio() or player.UserId >= 0 then return end
local camp = workspace:WaitForChild("Strawn")
local channel = game.ReplicatedStorage:WaitForChild("HostChangeCheck")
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
	if cloud and cloud.mode == "handoff" then
		local notice = gui.Parent:FindFirstChild("CampHandoff")
		if code or gui.Enabled or not notice or not notice.Enabled then
			channel:FireServer("error", "Handoff exposed a code or blocked gameplay")
		else
			channel:FireServer("successor")
		end
		return
	end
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
end)
channel.OnClientEvent:Connect(function(name)
	if name == "apply" then
		mailbox:FireServer(received)
		return
	end
	repeat task.wait(0.1) until not using
	local limit = os.clock() + 8
	local seen, holds = "missing", 0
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
				seen = "in range"
				if not visible[key] then continue end
				holds += 1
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
	local shown = {}
	for key in visible do
		if key.Parent then table.insert(shown, key.ObjectText) end
	end
	channel:FireServer("error", string.format("No prompt %s / %s / holds %d / at %s / service %s / modal %s / visible %s",
		name, seen, holds, tostring(player.Character:GetPivot().Position), tostring(prompts.Enabled), tostring(gui.Enabled), table.concat(shown, ", ")))
end)
repeat task.wait(0.2) until camp:GetAttribute("Ready") and player.Character and player.Character.PrimaryPart
channel:FireServer("ready")
]==]
local report = Instance.new("RemoteEvent")
report.Name = client.Name
report.Parent = game.ReplicatedStorage
client.Parent = game.StarterPlayer.StarterPlayerScripts
local server = Instance.new("Script")
server.Name = "LocalMailboxHandoff"
server.Source = [==[
local studio = game:GetService("StudioTestService")
local players = game.Players
local channel = game.ReplicatedStorage.HostChangeCheck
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
			-- Stand outside the west crate rather than inside its mesh.
			local side = if name == "Coupler pins" then -3 elseif name == "Save camp" then -1 else 1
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
	use(crew[1], "Rail spikes")
	waitFor(12, function() return scrap() == 2 end, "First salvage")
	local host, guest, snapshot
	for _, p in crew do
		use(p, "Save camp")
		waitFor(12, function() return replies[p] end, "No save response from " .. p.Name)
		local reply = replies[p]
		if reply.kind == "save" then
			assert(not host and reply.value:match("^STR%d+%-2%-"), "Wrong host snapshot")
			host, snapshot = p, reply.value
		else
			assert(reply.kind == "denied" and not reply.value, "Guest received a private code")
			guest = p
		end
	end
	assert(host and guest, "Expected exactly one authorized host")
	use(guest, "Coupler pins")
	waitFor(12, function() return scrap() == 4 end, "Second salvage")
	localOnly()
	assert(host.UserId < 0 and host.Parent == players, "Simulated host required")
	host:Kick("Local Studio checkpoint handoff")
	waitFor(12, function() return #players:GetPlayers() == 1 and guest.Parent == players end, "Host did not leave")
	waitFor(8, function() return replies[guest] and replies[guest].kind == "successor" end, "Missing successor notice")
	assert(scrap() == 4, "Departure rolled back live progress")
	use(guest, "Restore camp")
	waitFor(12, function() return replies[guest] end, "No successor response")
	assert(replies[guest].kind == "load" and replies[guest].value == snapshot, "Successor lost saved checkpoint")
	assert(scrap() == 4, "Opening mailbox applied the checkpoint")
	replies[guest] = nil
	channel:FireClient(guest, "apply")
	waitFor(10, function()
		return replies[guest] and replies[guest].kind == "restored" and scrap() == 2
	end, "Successor unable to restore local camp")
	return "Two simulated clients, guest denied, successor notified at 4 scrap, successor restored 2 scrap"
end)
studio:EndTest(game:GetService("HttpService"):JSONEncode({ ok = ok, result = tostring(result) }))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "LocalMailboxHandoff")
end)
server:Destroy()
client:Destroy()
report:Destroy()
assert(ok, tostring(result))
return result
