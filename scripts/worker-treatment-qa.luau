-- Run in the Studio Edit command bar on an unpublished disposable candidate.
local run = game:GetService("RunService")
assert(game.PlaceId == 0 and run:IsStudio() and not run:IsRunning(), "Local Studio Edit mode only")
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "TreatmentCheck"
client.Source = [==[
local player = game.Players.LocalPlayer
if game.PlaceId ~= 0 or not game:GetService("RunService"):IsStudio() or player.UserId >= 0 then
	return
end
local camp = workspace:WaitForChild("Strawn")
local channel = game.ReplicatedStorage:WaitForChild("TreatmentCheck")
local event = game.ReplicatedStorage:WaitForChild("CampLedger")
local panel = player:WaitForChild("PlayerGui"):WaitForChild("CampLedger"):WaitForChild("Panel")
local work = panel:WaitForChild("WorkPage")
local mailbox = game.ReplicatedStorage:WaitForChild("DepotCheckpoint")
mailbox.OnClientEvent:Connect(function(message, code, editable)
	task.wait(0.15)
	if editable and code then
		channel:FireServer("load", true)
	elseif message == "Camp restored" then
		channel:FireServer("restored", true)
	elseif message == "Only the host can manage checkpoints" then
		channel:FireServer("denied", true)
	else
		channel:FireServer("error", message)
	end
	local gui = player.PlayerGui:FindFirstChild("Checkpoints")
	if gui then
		local field = gui:FindFirstChildWhichIsA("TextBox", true)
		if field then
			field:ReleaseFocus()
		end
		gui.Enabled = false
	end
end)
local openCount, attempt = 0, nil
event.OnClientEvent:Connect(function(message, open, page)
	if open and page == 1 then
		openCount += 1
	end
	if attempt and message == "Crew changed / Review assignments" then
		channel:FireServer("stale" .. attempt, true)
	end
end)
local function treatmentVisible(patient)
	if panel.Visible and work.Visible then
		for _, row in work:GetChildren() do
			local title = row:FindFirstChild("Title")
			if
				title
				and row.Visible
				and title.Text:match("^Treat and assign")
				and title.Text:find(patient, 1, true)
			then
				return true
			end
		end
	end
	return false
end
-- Follow the animated torso, including the last few steps and the local nameplate.
local function follow(patient, role, index)
	local mid = false
	local limit = os.clock() + 25
	repeat
		task.wait(0.04)
		for _, slot in camp.Workforce:GetChildren() do
			local body = slot:FindFirstChild("Scrapper")
			if not body or body:GetAttribute("ResidentName") ~= patient or body:GetAttribute("PostRole") ~= role then
				continue
			end
			local torso = body:FindFirstChild("LowerTorso")
			local from = body:GetAttribute("WalkFrom")
			local basis = body:GetAttribute("PostBasis")
			if not torso or not from or not basis then
				continue
			end
			local delta = basis.Position - from
			local progress = (torso.Position - from):Dot(delta.Unit) / delta.Magnitude
			local point = torso.Position
			workspace.CurrentCamera.CFrame = CFrame.lookAt(point + Vector3.new(0, 4, 9), point)
			workspace.CurrentCamera.Focus = CFrame.new(point)
			if progress > 0.2 and progress < 0.8 then
				mid = true
			end
			local plate = torso:FindFirstChild("ResidentPlate")
			if
				mid
				and ((point - basis.Position) * Vector3.new(1, 0, 1)).Magnitude < 0.8
				and plate
				and not plate.AlwaysOnTop
				and plate.TextLabel.Text:find(patient, 1, true)
			then
				channel:FireServer("walk" .. index, patient)
				return
			end
		end
	until os.clock() > limit
	channel:FireServer("error", role .. " walk or plate missing for " .. patient .. " mid=" .. tostring(mid))
end
local visible, using = {}, false
local prompts = game:GetService("ProximityPromptService")
prompts.PromptShown:Connect(function(key)
	visible[key] = true
end)
prompts.PromptHidden:Connect(function(key)
	visible[key] = nil
end)
channel.OnClientEvent:Connect(function(name, data, index, revision)
	if name == "apply" then
		mailbox:FireServer(data)
		return
	elseif name == "check" then
		local limit = os.clock() + 6
		repeat
			task.wait(0.1)
			if openCount >= index and event:GetAttribute("crewRevision") == revision and treatmentVisible(data) then
				channel:FireServer("panel" .. index, true)
				return
			end
		until os.clock() > limit
		channel:FireServer("error", "No Work treatment row for " .. data)
		return
	elseif name == "treat" then
		attempt = index
		task.spawn(follow, data, ({ "Workshop", "Militia", "Driver" })[index], index)
		event:FireServer("recoverTo", index, revision)
		return
	end
	-- Return to the world before approaching the next prompt. The desk now
	-- suppresses world input while a player is choosing a treatment.
	if panel.Visible then
		panel.Visible = false
		local resume = os.clock() + 3
		repeat
			task.wait(0.1)
		until prompts.Enabled or os.clock() >= resume
		if not prompts.Enabled then
			channel:FireServer("error", "World input still hidden after Work closed")
			return
		end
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
channel:FireServer("ready", true)
]==]
local report = Instance.new("RemoteEvent")
report.Name = client.Name
report.Parent = game.ReplicatedStorage
client.Parent = game.StarterPlayer.StarterPlayerScripts
local server = Instance.new("Script")
server.Name = "WorkerTreatment"
server.Source = [==[
local studio = game:GetService("StudioTestService")
local players = game.Players
local channel = game.ReplicatedStorage.TreatmentCheck
local replies, failure = {}, nil
local link = channel.OnServerEvent:Connect(function(p, kind, data)
	if kind == "error" then
		failure = p.Name .. " / " .. tostring(data)
	end
	replies[p] = replies[p] or {}
	replies[p][kind] = data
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
local function use(p, name, side)
	localOnly()
	for _, key in workspace.Strawn:GetDescendants() do
		if key:IsA("ProximityPrompt") and (key.ActionText == name or key.ObjectText == name) and key.Enabled then
			local point = key.Parent.Position
			p.Character.PrimaryPart.Anchored = true
			p.Character:PivotTo(CFrame.lookAt(point + Vector3.new(side * 2, 1, 0), point))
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
		if #crew ~= 2 then
			return false
		end
		for _, p in crew do
			if not replies[p] or not replies[p].ready then
				return false
			end
		end
		return true
	end, "Two local clients did not load")
	local camp, ledger = workspace.Strawn, game.ReplicatedStorage.CampLedger
	local function get(key)
		return ledger:GetAttribute(key)
	end
	local a, b = table.unpack(players:GetPlayers())
	for _, p in { a, b } do
		use(p, "Restore camp", if p == a then -1 else 1)
		waitFor(14, function()
			return replies[p].load or replies[p].denied
		end, "Identify host")
	end
	local host = if replies[a].load then a else b
	assert(replies[host].load and (if host == a then replies[b].denied else replies[a].denied), "Expected one host")
	local modules = game.ServerScriptService.Strawn
	local economy = require(modules.Enterprise)(require(modules.Pacts))
	local round = require(modules.Round)
	local log = {}
	for index, key in { "crewWorkers", "crewMilitia", "crewDrivers" } do
		localOnly()
		local town, state = economy.new(), round.new()
		town.medkits = 2
		if index > 1 then
			-- Additional destinations start with two injuries to expose double treatment.
			economy.breach(town, 1)
			economy.breach(town, 2)
			replies[host].load = nil
			use(host, "Restore camp", 1)
			waitFor(14, function()
				return replies[host].load
			end, "Open restore")
		end
		local codec = economy.codec(town, round)
		local seed = codec.save(state)
		assert(codec.load(seed), "Invalid seed")
		replies[a].restored, replies[b].restored = nil, nil
		channel:FireClient(host, "apply", seed)
		waitFor(12, function()
			return replies[a].restored and replies[b].restored and get("medkits") == 2
		end, "Restore kits")
		if index == 1 then
			local worker = get("crewWorkers")
			assert(worker and worker ~= "", "Missing workshop worker")
			use(b, "Start wave 1  /  4 incoming", 1)
			waitFor(15, function()
				return camp:GetAttribute("remaining") == 4
			end, "Two-player siege")
			waitFor(110, function()
				return get("injured") > 0
			end, "Breach injury")
			waitFor(42, function()
				return camp:GetAttribute("remaining") == 0
			end, "Finish siege")
			assert(get("crewPatient") == worker and get("workers") == 0, "Workshop identity lost at recovery")
		end
		local patient, wounds, revision = get("crewPatient"), get("injured"), get("crewRevision")
		assert(patient and patient ~= "" and wounds > 0, "Expected patient")
		use(a, "Treatment options", -1)
		use(b, "Treatment options", 1)
		channel:FireAllClients("check", patient, index, revision)
		waitFor(12, function()
			return replies[a]["panel" .. index] and replies[b]["panel" .. index]
		end, "Open Work")
		channel:FireAllClients("treat", patient, index, revision)
		waitFor(8, function()
			return get("medkits") == 1 and get(key):find(patient, 1, true)
		end, "Treatment to " .. key)
		waitFor(28, function()
			return replies[a]["walk" .. index] == patient and replies[b]["walk" .. index] == patient
		end, "Walk to " .. key)
		waitFor(4, function()
			return replies[a]["stale" .. index] or replies[b]["stale" .. index]
		end, "Missing stale request rejection")
		assert(
			get("injured") == wounds - 1 and get("medkits") == 1 and get("crewPatient") ~= patient,
			"Duplicate treatment"
		)
		table.insert(log, patient .. " -> " .. key .. " / " .. wounds .. " to " .. get("injured") .. " injuries")
	end
	return "Both clients saw all walks, one kit per race / " .. table.concat(log, " / ")
end)
link:Disconnect()
studio:EndTest(game:GetService("HttpService"):JSONEncode({ ok = ok, result = tostring(result) }))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "WorkerTreatment")
end)
server:Destroy()
client:Destroy()
report:Destroy()
assert(ok, tostring(result))
return result
