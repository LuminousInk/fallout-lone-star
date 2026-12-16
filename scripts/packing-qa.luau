-- Run in the Studio Edit command bar on an unpublished disposable candidate.
local run = game:GetService("RunService")
assert(game.PlaceId == 0 and run:IsStudio() and not run:IsRunning(), "Local Studio Edit mode only")
assert(not game.ReplicatedStorage:FindFirstChild("PackingCheck"), "Packing test already installed")
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "PackingCheck"
client.Source = [==[
local player = game.Players.LocalPlayer
if game.PlaceId ~= 0 or not game:GetService("RunService"):IsStudio() or player.UserId >= 0 then return end
local camp = workspace:WaitForChild("Strawn")
local channel = game.ReplicatedStorage:WaitForChild("PackingCheck")
local event = game.ReplicatedStorage:WaitForChild("CampLedger")
event.OnClientEvent:Connect(function(_, open, page, destination)
	if open and page == 1 and destination == "cover" then
		local panel = player.PlayerGui.CampLedger.Panel
		task.wait(0.25)
		if not panel.Visible then
			channel:FireServer("error", "Work did not open")
			return
		end
		panel.Visible = false
		channel:FireServer("cover", true)
	end
end)
local carried, close, last, distance, peak = 0, 0, nil, 0, 0
local firstBatch, delivered, interrupted = 0, 0, false
local monitor = game:GetService("RunService").PostSimulation:Connect(function()
	local workforce = camp:FindFirstChild("Workforce")
	local workshop = workforce and workforce:FindFirstChild("Workshop")
	local box = workshop and workshop:FindFirstChild("Work in progress", true)
	if not box then
		if last then
			local worker = workshop and workshop:FindFirstChild("Scrapper")
			local press = worker and worker:GetAttribute("Aisle2")
			local tableEnd = worker and worker:GetAttribute("Aisle3")
			if not press or not tableEnd or math.min((last - press.Position).Magnitude, (last - tableEnd.Position).Magnitude) > 0.73 then
				interrupted = true
			else
				delivered += 1
			end
		end
		last = nil
		return
	end
	local part = box.Parent
	local pivot = part:GetPivot()
	local grip = pivot:PointToObjectSpace(box.Position)
	if math.abs(grip.X) > 0.23 or grip.Y < 2.35 or grip.Y > 2.81 or math.abs(grip.Z - 1.5) > 0.1 then
		channel:FireServer("error", "Parcel outside baked carry grips " .. tostring(grip))
		return
	end
	local plate = workshop:FindFirstChild("ResidentPlate", true)
	if plate and plate.Adornee == part and plate.TextLabel.Text:find("Carrying", 1, true) then
		close += 1
	end
	if last then
		local step = (last - pivot.Position).Magnitude
		distance += step
		peak = math.max(peak, step)
	end
	carried += 1
	if event:GetAttribute("goods") == 0 then firstBatch += 1 end
	last = pivot.Position
end)
local visible, using = {}, false
local prompts = game:GetService("ProximityPromptService")
prompts.PromptShown:Connect(function(key)
	visible[key] = true
end)
prompts.PromptHidden:Connect(function(key)
	visible[key] = nil
end)
channel.OnClientEvent:Connect(function(name, data)
	if name == "queue" then
		event:FireServer("queue2", 1)
		return
	elseif name == "workers" then
		event:FireServer("workers", data, event:GetAttribute("crewRevision"))
		return
	elseif name == "inspect" then
		local limit = os.clock() + 6
		repeat
			if event:GetAttribute("goods") == 2 and event:GetAttribute("ammo") == 6
				and event:GetAttribute("shift") == 0 and event:GetAttribute("shiftQueued") == 0
				and event:GetAttribute("scrap") == 0 and not event:GetAttribute("shiftAssist") then
				monitor:Disconnect()
				channel:FireServer("settled", string.format("%d deliveries, %d assisted frames, %d total, %d labelled, %.1f studs, %.2f peak", delivered, firstBatch, carried, close, distance, peak))
				if interrupted or delivered < 2 or firstBatch == 0 or distance < 6 or peak > 0.72 or close == 0 or camp.Workforce:FindFirstChild("Work in progress", true) then
					channel:FireServer("error", "Carry check " .. carried .. "/" .. close .. "/" .. distance .. "/" .. peak .. " delivered=" .. delivered .. " interrupted=" .. tostring(interrupted))
				end
				return
			end
			task.wait(0.1)
		until os.clock() >= limit
		channel:FireServer("error", "Missing final payment")
		return
	elseif name == "assist" then
		local key, when = data[1], data[2]
		local point = key.Parent.Position
		local camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.lookAt(point + Vector3.new(0, 5, 8), point)
		camera.Focus = CFrame.new(point)
		local limit = os.clock() + 4
		repeat task.wait() until (visible[key] and key.Enabled and workspace:GetServerTimeNow() >= when)
			or os.clock() >= limit
		if not visible[key] or not key.Enabled then
			channel:FireServer("error", "Missed " .. key.ActionText)
			return
		end
		local action = key.ActionText
		local didTrigger = false
		local connection = key.Triggered:Connect(function() didTrigger = true end)
		key:InputHoldBegin()
		local stop = os.clock() + key.HoldDuration + 2
		repeat task.wait(0.05) until didTrigger or not key.Enabled or os.clock() > stop
		if key.Parent then key:InputHoldEnd() end
		connection:Disconnect()
		if not didTrigger and key.Enabled and key.ActionText == action then
			channel:FireServer("error", "No trigger " .. action .. " gap " .. tostring((player.Character:GetPivot().Position-point).Magnitude))
		end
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
channel:FireServer("ready", true)
]==]
local report = Instance.new("RemoteEvent")
report.Name = client.Name
report.Parent = game.ReplicatedStorage
client.Parent = game.StarterPlayer.StarterPlayerScripts
local server = Instance.new("Script")
server.Name = "AssistedPacking"
server.Source = [==[
local studio = game:GetService("StudioTestService")
local players = game.Players
local channel = game.ReplicatedStorage.PackingCheck
local replies, failure = {}, nil
local link = channel.OnServerEvent:Connect(function(p, kind, data)
	if kind == "error" then failure = p.Name .. " / " .. tostring(data) end
	replies[p] = replies[p] or {}
	replies[p][kind] = data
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
		if #crew ~= 2 then return false end
		for _, p in crew do
			if not replies[p] or not replies[p].ready then return false end
		end
		return true
	end, "Two local clients did not load")
	local camp, ledger = workspace.Strawn, game.ReplicatedStorage.CampLedger
	local function get(key) return ledger:GetAttribute(key) end
	local function scrap() return camp:GetAttribute("scrap") end
	local a, b = table.unpack(players:GetPlayers())
	assert(scrap() == 0 and get("goods") == 0 and get("ammo") == 0 and get("workers") == 1, "Fresh camp")
	use(a, "Rail spikes", 1)
	use(b, "Coupler pins", -1)
	waitFor(15, function() return scrap() == 4 end, "Two yard crates")
	local keys, held, fired = {}, {}, {}
	for _, k in camp.Workforce:GetDescendants() do
		if k:IsA("ProximityPrompt") and k.KeyboardKeyCode == Enum.KeyCode.G then
			local stage = k.ObjectText
			keys[stage], held[stage] = k, {}
			k.PromptButtonHoldBegan:Connect(function(p)
				held[stage][p] = os.clock()
			end)
			k.Triggered:Connect(function(p)
				fired[stage] = p
			end)
		end
	end
	local function station(p, stage, dx)
		local key = assert(keys[stage], "Missing " .. stage)
		local point = key.Parent.Position
		p.Character.PrimaryPart.Anchored = true
		p.Character:PivotTo(CFrame.lookAt(point + Vector3.new(dx, 1, 0), point))
	end
	local function assist(p, stage, at)
		channel:FireClient(p, "assist", {keys[stage], at or workspace:GetServerTimeNow()})
	end
	-- Stand at the press, also within range of the Strawn ledger.
	station(a, "Processing", 2)
	station(b, "Processing", -2)
	task.wait(0.6)
	channel:FireClient(a, "queue")
	waitFor(6, function()
		return get("shiftQueued") == 1 and get("shiftAssist") == "Sorting" and scrap() == 2
	end, "First batch price")
	task.wait(0.3)
	channel:FireClient(b, "workers", -1)
	waitFor(4, function() return get("shiftShort") == 1 and not get("shiftAssist") end, "Release worker")
	local frozen = get("shift")
	assert(frozen > 6 and keys.Sorting.Enabled and keys.Sorting.ActionText == "Cover shift", "Missing shift cover")
	station(b, "Sorting", -2)
	assist(b, "Sorting", workspace:GetServerTimeNow() + 0.45)
	waitFor(6, function()
		if replies[b].cover then return true end
		if os.clock() - (held.Sorting[b] or math.huge) > 3 then
			error("Held without Work / triggered=" .. tostring(fired.Sorting))
		end
	end, "Cover prompt did not open Work")
	held.Sorting, fired.Sorting = {}, nil
	task.wait(2.25)
	assert(get("shift") == frozen and get("goods") == 0 and scrap() == 2 and get("shiftQueued") == 1,
		"Paid batch advanced while paused")
	channel:FireClient(a, "workers", 1)
	waitFor(4, function()
		return keys.Sorting.Enabled and keys.Sorting.ActionText == "Sort scrap" and get("shiftAssist") == "Sorting"
	end, "Resume sorting")
	station(a, "Sorting", 2)
	station(b, "Sorting", -2)
	local when = workspace:GetServerTimeNow() + 0.8
	assist(a, "Sorting", when)
	assist(b, "Sorting", when + 0.12)
	waitFor(4, function()
		return held.Sorting[a] and held.Sorting[b] and fired.Sorting and keys.Processing.Enabled
	end, "Overlapping sorting holds")
	assert(math.abs(held.Sorting[a] - held.Sorting[b]) < keys.Sorting.HoldDuration, "Holds did not overlap")
	-- The second Sorting request is stale. It must not run the press.
	station(a, "Packing", 2)
	station(b, "Processing", -2)
	task.wait(0.5)
	assert(get("shift") >= 4 and get("shiftAssist") == "Processing" and not keys.Sorting.Enabled, "Duplicate sort")
	assist(b, "Processing")
	waitFor(3, function() return fired.Processing == b and keys.Packing.Enabled end, "Physical press")
	assist(a, "Packing")
	waitFor(3, function() return fired.Packing == a and get("goods") == 1 end, "Physical packing")
	assert(scrap() == 0 and get("ammo") == 3 and get("shiftQueued") == 0
		and get("shiftAssist") == "Sorting" and get("shift") > 6, "Second batch price or replay")
	waitFor(18, function() return get("shift") == 0 end, "Queued batch")
	task.wait(1)
	assert(get("goods") == 2 and get("ammo") == 6 and scrap() == 0 and not get("shiftAssist"), "Duplicate payment")
	for _, key in keys do assert(not key.Enabled, "Idle station still active") end
	channel:FireAllClients("inspect")
	waitFor(8, function() return replies[a].settled and replies[b].settled end, "Ledger disagreement")
	task.wait(0.3)
	assert(not failure, tostring(failure))
	return "2 goods, 6 ammo. A " .. replies[a].settled .. " B " .. replies[b].settled
end)
link:Disconnect()
studio:EndTest(game:GetService("HttpService"):JSONEncode({ ok = ok, result = tostring(result) }))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "AssistedPacking")
end)
server:Destroy()
client:Destroy()
report:Destroy()
assert(ok, tostring(result))
return result
