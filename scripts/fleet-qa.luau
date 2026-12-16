-- Run in the Studio Edit command bar on an unpublished disposable candidate.
local run = game:GetService("RunService")
assert(game.PlaceId == 0 and run:IsStudio() and not run:IsRunning(), "Local Studio Edit mode only")
assert(not game.ReplicatedStorage:FindFirstChild("GarageKitCheck"), "Garage test already installed")
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "GarageKitCheck"
client.Source = [==[
local player = game.Players.LocalPlayer
if game.PlaceId ~= 0 or not game:GetService("RunService"):IsStudio() or player.UserId >= 0 then return end
local camp = workspace:WaitForChild("Strawn")
local channel = game.ReplicatedStorage:WaitForChild("GarageKitCheck")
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
end)
local ledger = game.ReplicatedStorage:WaitForChild("CampLedger")
ledger.OnClientEvent:Connect(function(message)
	if type(message) == "string" and message:find("Fleet changed", 1, true) then
		channel:FireServer("stale")
	end
end)
channel.OnClientEvent:Connect(function(name, action, index, price)
	if name == "request" then
		ledger:FireServer("fitKit", action, index, price)
		return
	elseif name == "inspect" then
		local limit = os.clock() + 10
		repeat
			local yard = camp:FindFirstChild("roundhouse")
			local truck = yard and yard:FindFirstChild("Pickup")
			local seat = truck and truck:FindFirstChild("Cab")
			if seat and ledger:GetAttribute("engine") == index and ledger:GetAttribute("caps") == price
				and truck:GetAttribute("FleetUpgrade") == ({true, "Hauler", "Suspension"})[index]
				and seat.MaxSpeed == ({51, 40, 45})[index] then
				channel:FireServer(action)
				return
			end
			task.wait(0.1)
		until os.clock() >= limit
		channel:FireServer("error", "Pickup mismatch on " .. player.Name .. " during " .. action)
		return
	elseif name == "seed" then
		mailbox:FireServer(action)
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
server.Name = "LocalFleetKits"
server.Source = [==[
local studio = game:GetService("StudioTestService")
local players = game.Players
local channel = game.ReplicatedStorage.GarageKitCheck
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
	-- Serialize a disposable funded camp with the exact codec in the place.
	local modules = game.ServerScriptService.Strawn
	local enterprise = require(modules.Enterprise)(require(modules.Pacts))
	local round = require(modules.Round)
	local town = enterprise.new()
	town.caps = 36
	local codec = enterprise.codec(town, round)
	local seed = codec.save(round.new())
	assert(codec.load(seed).town.caps == 36, "Invalid fixture")
	local function restore(snapshot)
		use(host, "Restore camp")
		waitFor(12, function() return replies[host] and replies[host].kind == "load" end, "Restore box")
		if snapshot then
			assert(replies[host].value == snapshot, "Swaps changed saved kit")
		end
		replies[host], replies[guest] = nil, nil
		channel:FireClient(host, if snapshot then "apply" else "seed", seed)
		waitFor(10, function()
			for _, p in crew do
				if not replies[p] then return false end
				assert(replies[p].kind == "restored", "Restore rejected")
			end
			return true
		end, "Both clients must receive restore")
	end
	restore(nil)
	local ledger = game.ReplicatedStorage.CampLedger
	local garage
	for _, key in camp:GetDescendants() do
		if key:IsA("ProximityPrompt") and key.ActionText == "Fit fleet kit" then garage = key end
	end
	assert(garage and garage.Enabled, "Garage unavailable")
	local function atGarage()
		for i, p in crew do
			local point = garage.Parent.Position
			p.Character.PrimaryPart.Anchored = true
			p.Character:PivotTo(CFrame.lookAt(point + Vector3.new(if i == 1 then 3 else -3, 1, 3), point))
		end
		task.wait(0.5)
	end
	local fleet = {}
	for _, zone in {camp.roundhouse, camp.perdido} do
		assert(zone:FindFirstChild("Pickup") and zone:FindFirstChild("Buggy"), "Incomplete fleet at " .. zone.Name)
		for _, vehicle in zone:GetChildren() do
			if vehicle.Name == "Buggy" or vehicle.Name == "Pickup" then
				assert(vehicle:FindFirstChild("Cab"), "Missing seat on " .. vehicle.Name)
				table.insert(fleet, vehicle)
			end
		end
	end
	assert(#fleet == 4, "Expected exactly four vehicles")
	local function inspect(phase, kit, caps)
		local speed = ({51, 40, 45})[kit] or 45
		local label = ({ "Tuned", "Hauler", "Suspension" })[kit] or "Stock"
		local value = if kit == 0 then false else ({true, "Hauler", "Suspension"})[kit]
		waitFor(6, function()
			if ledger:GetAttribute("engine") ~= kit or ledger:GetAttribute("caps") ~= caps
				or ledger:GetAttribute("kitCost") ~= (if kit == 0 then 24 else 6) then return false end
			for _, vehicle in fleet do
				local seat = vehicle.Cab
				local drive = seat:FindFirstChildOfClass("ProximityPrompt")
				if vehicle:GetAttribute("FleetUpgrade") ~= value or seat.MaxSpeed ~= speed
					or not drive or not drive.ObjectText:find(label .. " / " .. speed .. " studs/s", 1, true) then
					return false
				end
			end
			return true
		end, "Fleet price or handling " .. phase)
		if kit == 0 then return end
		for _, p in crew do
			replies[p] = nil
			channel:FireClient(p, "inspect", phase, kit, caps)
		end
		waitFor(12, function()
			for _, p in crew do
				if not replies[p] or replies[p].kind ~= phase then return false end
			end
			return true
		end, "Client replication " .. phase)
	end
	atGarage()
	inspect("stock", 0, 36)
	-- Both requests carry the same stock quote. Whichever arrives second
	-- must be rejected rather than converted into a six-cap swap.
	replies[host], replies[guest] = nil, nil
	channel:FireClient(host, "request", 2, 0, 24)
	channel:FireClient(guest, "request", 3, 0, 24)
	waitFor(6, function()
		return (replies[host] and replies[host].kind == "stale") or (replies[guest] and replies[guest].kind == "stale")
	end, "Competing purchase not rejected")
	local first = ledger:GetAttribute("engine")
	assert(first == 2 or first == 3, "Neither kit installed")
	local loser = if first == 2 then guest else host
	assert(replies[loser] and replies[loser].kind == "stale", "Wrong stale client")
	inspect("purchase", first, 12)
	use(host, "Save camp")
	waitFor(12, function() return replies[host] and replies[host].kind == "save" end, "Saving kit")
	local snapshot = replies[host].value
	local saved = codec.load(snapshot)
	assert(saved and saved.town.engine == first and saved.town.caps == 12, "Wrong saved kit")
	atGarage()
	local other = 5 - first
	replies[loser] = nil
	channel:FireClient(loser, "request", other, first, 3)
	waitFor(6, function() return replies[loser] and replies[loser].kind == "stale" end, "Stale discount accepted")
	inspect("rejected", first, 12)
	task.wait(0.4)
	channel:FireClient(loser, "request", other, first, 6)
	inspect("swap", other, 6)
	task.wait(0.4)
	channel:FireClient(host, "request", 1, other, 6)
	inspect("engine", 1, 0)
	restore(snapshot)
	atGarage()
	inspect("restore", first, 12)
	return string.format("%d vehicles, two clients, one paid install, stale kit and price rejected, 40/45/51 speeds, restored kit %d and 12 caps", #fleet, first)
end)
studio:EndTest(game:GetService("HttpService"):JSONEncode({ ok = ok, result = tostring(result) }))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "LocalFleetKits")
end)
server:Destroy()
client:Destroy()
report:Destroy()
assert(ok, tostring(result))
return result
