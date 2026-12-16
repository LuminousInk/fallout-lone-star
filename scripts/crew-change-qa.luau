-- Run in the Studio Edit command bar on an unpublished disposable candidate.
-- Enable for a full trip and payout check (roughly two extra minutes).
local waitForReturn = true
local run = game:GetService("RunService")
assert(game.PlaceId == 0 and run:IsStudio() and not run:IsRunning(), "Local Studio Edit mode only")
assert(not game.ReplicatedStorage:FindFirstChild("CrewChangeCheck"), "Already installed")
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "CrewChangeCheck"
client.Source = [==[
local player = game.Players.LocalPlayer
if game.PlaceId ~= 0 or not game:GetService("RunService"):IsStudio() or player.UserId >= 0 then
	return
end
local camp = workspace:WaitForChild("Strawn")
local channel = game.ReplicatedStorage:WaitForChild("CrewChangeCheck")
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
	if cloud and cloud.mode == "handoff" then return end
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
channel.OnClientEvent:Connect(function(name, value, index, revision)
	if name == "seed" then
		mailbox:FireServer(value)
		return
	elseif name == "order" then
		local key = if value == "dispatch" then "freightRevision" else "crewRevision"
		local deadline = os.clock() + 4
		while revision and ledger:GetAttribute(key) ~= revision and os.clock() < deadline do
			task.wait(0.1)
		end
		ledger:FireServer(value, index, if revision then ledger:GetAttribute(key) else nil)
		return
	elseif name == "returned" then
		local deadline = os.clock() + 9
		repeat
			task.wait(0.15)
			local seen = 0
			for _, m in camp.Workforce:GetDescendants() do
				if m:GetAttribute("PostRole") == "Driver" and m:GetAttribute("ResidentName") == value then
					seen += 1
				end
			end
			if seen == 1 and ledger:GetAttribute("crewDrivers") == value and ledger:GetAttribute("caps") == index
				and ledger:GetAttribute("goods") == 1 and ledger:GetAttribute("eta") == 0
				and not ledger:GetAttribute("caravan") and not camp:FindFirstChild("County caravan") then
				channel:FireServer("returned")
				return
			end
		until os.clock() >= deadline
		channel:FireServer("error", "Missing returned driver or payout on " .. player.Name)
		return
	elseif name == "check" then
		local deadline = os.clock() + 8
		repeat
			task.wait(0.1)
			local ok = true
			for k, expected in index do
				if ledger:GetAttribute(k) ~= expected then
					ok = false
				end
			end
			if ok and ledger:GetAttribute("caravan") and ledger:GetAttribute("eta") > 0 then
				channel:FireServer(value)
				return
			end
		until os.clock() > deadline
		channel:FireServer("error", "Client manifest mismatch / " .. value)
		return
	end
	if name == "apply" then
		mailbox:FireServer(received)
		return
	end
	repeat
		task.wait(0.1)
	until not using
	local limit = os.clock() + 8
	repeat
		task.wait(0.2)
		for _, key in camp:GetDescendants() do
			if
				key:IsA("ProximityPrompt")
				and key.Enabled
				and (key.ActionText == name or key.ObjectText == name)
				and (player.Character:GetPivot().Position - key.Parent.Position).Magnitude
					<= key.MaxActivationDistance
			then
				local camera = workspace.CurrentCamera
				local point = key.Parent.Position
				camera.CameraType = Enum.CameraType.Scriptable
				camera.CFrame = CFrame.lookAt(point + Vector3.new(0, 5, 8), point)
				camera.Focus = CFrame.new(point)
				if not visible[key] then
					continue
				end
				using = true
				local fired = false
				local connection = key.Triggered:Connect(function()
					fired = true
				end)
				key:InputHoldBegin()
				local release = os.clock() + key.HoldDuration + 2
				repeat
					task.wait(0.1)
				until fired or not key.Enabled or os.clock() > release
				if key.Parent then
					key:InputHoldEnd()
				end
				connection:Disconnect()
				task.wait(0.3)
				using = false
				if fired or not key.Enabled then
					return
				end
			end
		end
	until os.clock() > limit
	channel:FireServer("error", "No usable prompt for " .. name)
end)
repeat
	task.wait(0.2)
until camp:GetAttribute("Ready") and player.Character and player.Character.PrimaryPart
channel:FireServer("ready")
]==]
local report = Instance.new("RemoteEvent")
report.Name = client.Name
report.Parent = game.ReplicatedStorage
client.Parent = game.StarterPlayer.StarterPlayerScripts
local server = Instance.new("Script")
server.Name = "LocalCrewChange"
server:SetAttribute("WaitForReturn", waitForReturn)
server.Source = [==[
local studio = game:GetService("StudioTestService")
local players = game.Players
local channel = game.ReplicatedStorage.CrewChangeCheck
local replies, failure = {}, nil
channel.OnServerEvent:Connect(function(p, kind, value)
	if kind == "error" then
		failure = value
	end
	replies[p] = { kind = kind, value = value }
end)
local function waitFor(seconds, test, reason)
	local limit = os.clock() + seconds
	repeat
		assert(not failure, tostring(failure))
		if test() then
			return
		end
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
		if #crew ~= 3 then
			return false
		end
		for _, p in crew do
			if not replies[p] or replies[p].kind ~= "ready" then
				return false
			end
		end
		return true
	end, "Three local clients did not load")
	local camp = workspace.Strawn
	local function scrap()
		return camp:GetAttribute("scrap")
	end
	assert(scrap() == 0, "Expected a fresh server")
	local crew = players:GetPlayers()
	use(crew[1], "Rail spikes")
	waitFor(12, function()
		return scrap() == 2
	end, "First salvage")
	local host, guest
	for _, p in crew do
		use(p, "Save camp")
		waitFor(12, function()
			return replies[p]
		end, "No save response from " .. p.Name)
		local reply = replies[p]
		if reply.kind == "save" then
			assert(not host and reply.value:match("^STR%d+%-2%-"), "Wrong host snapshot")
			host = p
		else
			assert(reply.kind == "denied" and not reply.value, "Guest received a private code")
			guest = p
		end
	end
	assert(host and guest, "Expected exactly one authorized host")
	local modules = game.ServerScriptService.Strawn
	local economy = require(modules.Enterprise)(require(modules.Pacts))
	local round = require(modules.Round)
	local town, state = economy.new(), round.new()
	state.scrap = 4
	economy.clear(town, 6)
	local codec = economy.codec(town, round)
	local seed = codec.save(state)
	assert(codec.load(seed), "Invalid Last Exit fixture")
	use(host, "Restore camp")
	waitFor(12, function()
		return replies[host] and replies[host].kind == "load"
	end, "Open local restore")
	replies[host], replies[guest] = nil, nil
	channel:FireClient(host, "seed", seed)
	waitFor(8, function()
		return replies[host]
			and replies[guest]
			and replies[host].kind == "restored"
			and replies[guest].kind == "restored"
	end, "Last Exit checkpoint")
	local ledger = game.ReplicatedStorage.CampLedger
	local function get(key)
		return ledger:GetAttribute(key)
	end
	local desk
	for _, key in camp:GetDescendants() do
		if key:IsA("ProximityPrompt") and key.ObjectText == "Camp ledger" then
			desk = key.Parent.Position
		end
	end
	assert(desk and scrap() == 4 and get("market") == 1, "Last Exit desk unavailable")
	local function atDesk(p, side)
		p.Character.PrimaryPart.Anchored = true
		p.Character:PivotTo(CFrame.new(desk + Vector3.new(3 * side, 2, -2)))
	end
	atDesk(host, -1)
	atDesk(guest, 1)
	local function order(p, action, index, field, expected)
		task.wait(0.35)
		local revision
		if action == "dispatch" then
			revision = get("freightRevision")
		elseif action == "workers" or action == "drivers" or action == "militia" then
			revision = get("crewRevision")
		end
		channel:FireClient(p, "order", action, index, revision)
		waitFor(7, function()
			return get(field) == expected
		end, action .. " / " .. field)
	end
	local formerGuard, formerWorker, formerDriver = get("crewMilitia"), get("crewWorkers"), get("crewDrivers")
	local workers = formerWorker .. ", " .. formerDriver
	order(host, "drivers", -1, "drivers", 0)
	order(guest, "workers", 1, "crewWorkers", workers)
	order(host, "militia", -1, "militia", 0)
	order(guest, "drivers", 1, "crewDrivers", formerGuard)
	order(host, "refine", 2, "batch", 2)
	waitFor(30, function()
		return get("goods") == 2 and get("shift") == 0
	end, "Two packed goods")
	assert(scrap() == 0 and get("ammo") == 6, "Wrong workshop bill")
	local price = get("auto1_1")
	order(guest, "dispatch", 1, "freight", 1)
	local function loaded()
		local truck = camp:FindFirstChild("County caravan")
		return truck and truck:GetAttribute("CrewNames") == formerGuard and truck:FindFirstChild("Truck freight")
	end
	local function check(list, phase)
		local fields = {
			crewWorkers = workers,
			crewDrivers = formerGuard,
			goods = 1,
			ammo = 6,
			caps = 0,
			payout = price,
			freight = 1,
			cargo = 1,
		}
		for k, value in fields do
			assert(get(k) == value, phase .. " / " .. k)
		end
		for _, p in list do
			replies[p] = nil
			channel:FireClient(p, "check", phase, fields)
		end
		waitFor(10, function()
			for _, p in list do
				if not replies[p] or replies[p].kind ~= phase then
					return false
				end
			end
			return loaded()
		end, "Loaded caravan and replicated crew / " .. phase)
	end
	check(crew, "departing")
	use(host, "Save camp")
	waitFor(12, function()
		return replies[host] and replies[host].kind == "save"
	end, "Save in transit")
	local snapshot = replies[host].value
	local saved = assert(codec.load(snapshot), "Bad caravan snapshot").town
	assert(
		saved.roster ~= 0 and saved.eta > 0 and saved.payout == price and saved.goods == 1,
		"Missing saved assignment or cargo"
	)
	-- Make live stock and staff unmistakably different from the saved camp.
	order(guest, "munitions", nil, "goods", 0)
	order(guest, "workers", -1, "workers", 1)
	assert(get("ammo") == 12 and get("crewWorkers") == formerWorker, "Live state did not change")
	waitFor(6, function()
		return get("eta") < saved.eta
	end, "Caravan not advancing")
	localOnly()
	assert(host.UserId < 0 and host.Parent == players, "Simulated host required")
	host:Kick("Local Studio checkpoint handoff")
	waitFor(12, function()
		return #players:GetPlayers() == 2 and guest.Parent == players
	end, "Host did not leave")
	assert(get("goods") == 0 and get("workers") == 1 and get("eta") > 0, "Departure restored old camp automatically")
	local remaining = players:GetPlayers()
	local successor
	for _, p in remaining do
		use(p, "Restore camp")
		waitFor(12, function()
			return replies[p]
		end, "No successor response")
		if replies[p].kind == "load" then
			assert(not successor and replies[p].value == snapshot, "Lost or duplicate host authority")
			successor = p
		else
			assert(replies[p].kind == "denied" and not replies[p].value, "Leaked successor checkpoint")
		end
	end
	assert(successor, "No new host")
	assert(get("goods") == 0 and get("workers") == 1, "Opening restore changed stock")
	for _, p in remaining do
		replies[p] = nil
	end
	local oldRevision = get("crewRevision")
	channel:FireClient(successor, "apply")
	waitFor(10, function()
		for _, p in remaining do
			if not replies[p] or replies[p].kind ~= "restored" then
				return false
			end
		end
		return get("crewRevision") ~= oldRevision
	end, "Successor restore")
	local resumed = get("eta")
	assert(resumed <= saved.eta and resumed >= saved.eta - 2 and get("trip") == saved.trip, "Wrong restored ETA")
	check(remaining, "resumed")
	local origin = get("caravan")
	waitFor(6, function()
		return get("eta") < resumed and (get("caravan") - origin).Magnitude > 1
	end, "Shipment did not resume")
	local resultText = "Host changed / two workers, named driver, one packed good, 6 ammo and active caravan restored"
	if script:GetAttribute("WaitForReturn") then
		waitFor(saved.trip * 2 + 20, function()
			return get("freight") == 0
		end, "Caravan settlement")
		task.wait(2)
		assert(
			get("goods") == 1
				and get("caps") == price
				and not get("caravan")
				and not camp:FindFirstChild("County caravan"),
			"Settlement value or cleanup"
		)
		channel:FireAllClients("returned", formerGuard, price)
		waitFor(12, function()
			for _, p in remaining do
				if not replies[p] or replies[p].kind ~= "returned" then
					return false
				end
			end
			return true
		end, "Both clients should see the same driver return")
		resultText ..= " / two clients saw one driver return and settled once for " .. price .. " Caps"
	end
	return resultText
end)
studio:EndTest(game:GetService("HttpService"):JSONEncode({ ok = ok, result = tostring(result) }))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(3, "LocalCrewChange")
end)
server:Destroy()
client:Destroy()
report:Destroy()
assert(ok, tostring(result))
return result
