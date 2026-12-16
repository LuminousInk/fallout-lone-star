-- Run in the Studio Edit command bar on an unpublished disposable candidate.
local run = game:GetService("RunService")
assert(game.PlaceId == 0 and run:IsStudio() and not run:IsRunning(), "Local Studio Edit mode only")
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "FreightChangeCheck"
client.Source = [==[
local player = game.Players.LocalPlayer
if game.PlaceId ~= 0 or not game:GetService("RunService"):IsStudio() or player.UserId >= 0 then return end
local camp = workspace:WaitForChild("Strawn")
local channel = game.ReplicatedStorage:WaitForChild("FreightChangeCheck")
local mailbox = game.ReplicatedStorage:WaitForChild("DepotCheckpoint")
local gui = player:WaitForChild("PlayerGui"):WaitForChild("Checkpoints")
local ledger = game.ReplicatedStorage:WaitForChild("CampLedger")
local visible, using = {}, false
local prompts = game:GetService("ProximityPromptService")
prompts.PromptShown:Connect(function(key)
	visible[key] = true
end)
prompts.PromptHidden:Connect(function(key)
	visible[key] = nil
end)
mailbox.OnClientEvent:Connect(function(message, code, editable, _, cloud)
	if cloud and cloud.mode == "handoff" then return end
	task.wait(0.1)
	local field = gui:FindFirstChildWhichIsA("TextBox", true)
	if cloud or not gui.Enabled or (code and (not field or not field.Visible or field.Text ~= code)) then
		channel:FireServer("error", "Mailbox did not show the local checkpoint")
		return
	end
	if code then
		field:ReleaseFocus()
		channel:FireServer(if editable then "load" else "save", field.Text)
	elseif message == "Camp restored" then
		channel:FireServer("restored")
	elseif message == "Only the host can manage checkpoints" then
		channel:FireServer("denied")
	else
		channel:FireServer("error", message)
	end
end)
channel.OnClientEvent:Connect(function(name, value)
	if name == "load" or name == "cancel" then
		local revision = if name == "load" then "freightRevision" else "manifestRevision"
		ledger:FireServer(name, 1, ledger:GetAttribute(revision))
		return
	elseif name == "verify" then
		local limit = os.clock() + 8
		repeat
			task.wait(0.1)
			local car = camp.roundhouse:FindFirstChild("Pickup")
			local point = ledger:GetAttribute("loadedPoint")
			if car and car:FindFirstChild("Truck freight") and point and (car:GetPivot().Position - point).Magnitude < 2
				and ledger:GetAttribute("loadedDriver") == value and ledger:GetAttribute("goods") == 0
				and ledger:GetAttribute("truck") == 1 and ledger:GetAttribute("freight") == 1 then
				channel:FireServer("verified")
				return
			end
		until os.clock() > limit
		channel:FireServer("error", "Client did not see shipment for " .. tostring(value))
		return
	end
	if name == "apply" then
		mailbox:FireServer(value)
		return
	end
	repeat task.wait(0.1) until not using
	local limit = os.clock() + 8
	repeat
		task.wait(0.2)
		for _, key in camp:GetDescendants() do
			if key:IsA("ProximityPrompt") and key.Enabled and (name ~= "Drive" or key.Parent.Parent.Name == "Pickup") and (key.ActionText == name or key.ObjectText == name)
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
	channel:FireServer("error", "No usable prompt for " .. name)
end)
repeat task.wait(0.2) until camp:GetAttribute("Ready") and player.Character and player.Character.PrimaryPart
channel:FireServer("ready")
]==]
local report = Instance.new("RemoteEvent")
report.Name = client.Name
report.Parent = game.ReplicatedStorage
client.Parent = game.StarterPlayer.StarterPlayerScripts
local server = Instance.new("Script")
server.Name = "LocalFreightHandoff"
server.Source = [==[
local studio = game:GetService("StudioTestService")
local players = game.Players
local channel = game.ReplicatedStorage.FreightChangeCheck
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
	if name == "Drive" then
		localOnly()
		local truck = workspace.Strawn.roundhouse.Pickup
		local point = truck.Cab.Position
		local door = point - truck:GetPivot().RightVector * 4.5
		p.Character:PivotTo(CFrame.lookAt(door + Vector3.new(0, 1, 0), point))
		p.Character.PrimaryPart.Anchored = false
		replies[p] = nil
		channel:FireClient(p, name)
		waitFor(14, function()
			local h = p.Character.Humanoid
			return h.SeatPart == truck.Cab and truck.Cab.Occupant == h
		end, "Pickup boarding " .. p.Name)
		task.wait(1)
		return
	end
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
	local ledger = game.ReplicatedStorage.CampLedger
	local function get(k) return ledger:GetAttribute(k) end
	local crew = players:GetPlayers()
	local host, guest
	for _, p in crew do
		use(p, "Save camp")
		waitFor(12, function() return replies[p] end, "Host identification")
		if replies[p].kind == "save" then host = p elseif replies[p].kind == "denied" then guest = p end
	end
	assert(host and guest, "Expected one host")
	-- Seed only inventory and route access through the production mailbox.
	local modules = game.ServerScriptService.Strawn
	local economy = require(modules.Enterprise)(require(modules.Pacts))
	local round = require(modules.Round)
	local town = economy.new()
	economy.clear(town, 6)
	town.goods = 1
	local codec = economy.codec(town, round)
	local seed = codec.save(round.new())
	assert(codec.load(seed), "Freight seed rejected")
	use(host, "Restore camp")
	waitFor(12, function() return replies[host] and replies[host].kind == "load" end, "No restore field")
	replies[host], replies[guest] = nil, nil
	channel:FireClient(host, "apply", seed)
	waitFor(12, function()
		return replies[host] and replies[host].kind == "restored" and replies[guest]
			and replies[guest].kind == "restored" and get("goods") == 1
	end, "Both clients must restore")
	local car = camp.roundhouse.Pickup
	local function verify(p, driver)
		replies[p] = nil
		channel:FireClient(p, "verify", driver)
		waitFor(10, function() return replies[p] and replies[p].kind == "verified" end, "Shipment replication")
	end
	-- Keep the observer near enough to stream the actual pickup bed.
	localOnly()
	guest.Character.PrimaryPart.Anchored = true
	guest.Character:PivotTo(car:GetPivot() * CFrame.new(12, 5, 8))
	use(host, "Drive")
	channel:FireClient(host, "load")
	waitFor(8, function()
		return get("truck") == 1 and get("loadedDriver") == host.DisplayName and get("goods") == 0
	end, "Strawn loading")
	verify(host, host.DisplayName)
	verify(guest, host.DisplayName)
	local manifest, payout = get("manifestRevision"), get("payout")
	localOnly()
	assert(host.UserId < 0 and host.Parent == players and car.Cab.Occupant == host.Character.Humanoid)
	host:Kick("Local Studio freight handoff")
	waitFor(12, function()
		return #players:GetPlayers() == 1 and guest.Parent == players and not car.Cab.Occupant and not get("loadedDriver")
	end, "Driver removal")
	verify(guest, nil)
	use(guest, "Drive")
	verify(guest, guest.DisplayName)
	assert(get("manifestRevision") == manifest and get("payout") == payout and payout > 0, "Manifest changed")
	channel:FireClient(guest, "cancel")
	waitFor(8, function()
		return get("goods") == 1 and get("truck") == 0 and get("freight") == 0 and not get("loadedPoint")
			and not get("loadedDriver") and not car:FindFirstChild("Truck freight")
	end, "Successor unloading at Strawn")
	assert(get("caps") == 0 and get("manifestRevision") ~= manifest, "Unexpected payment or stale revision")
	return "Strawn pickup, host left seated, guest recovered same manifest and unloaded 1 good, 0 Caps"
end)
studio:EndTest(game:GetService("HttpService"):JSONEncode({ ok = ok, result = tostring(result) }))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "LocalFreightHandoff")
end)
server:Destroy()
client:Destroy()
report:Destroy()
assert(ok, tostring(result))
return result
