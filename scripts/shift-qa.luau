-- Run in the Studio Edit command bar on an unpublished disposable candidate.
local run = game:GetService("RunService")
assert(game.PlaceId == 0 and run:IsStudio() and not run:IsRunning(), "Local Studio Edit mode only")
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "ShiftCheck"
client.Source = [==[
local player = game.Players.LocalPlayer
if game.PlaceId ~= 0 or not game:GetService("RunService"):IsStudio() or player.UserId >= 0 then return end
local camp = workspace:WaitForChild("Strawn")
local channel = game.ReplicatedStorage:WaitForChild("ShiftCheck")
local event = game.ReplicatedStorage:WaitForChild("CampLedger")
local panel = player:WaitForChild("PlayerGui"):WaitForChild("CampLedger"):WaitForChild("Panel")
local work = panel:WaitForChild("WorkPage")
local function inspect(state)
	if not panel.Visible or not work.Visible then return false end
	for _, row in work:GetChildren() do
		local title = row:FindFirstChild("Title")
		local detail = row:FindFirstChild("Detail")
		if title and detail and row.Visible and title.Text:match("^Workshop%s+/") then
			work.CanvasPosition = Vector2.new(0, row.Position.Y.Offset)
			if state == "paused" then
				return detail.Text:find("paused", 1, true) and event:GetAttribute("shiftShort") == 1
			elseif state == "finished" then
				return title.Text:find("3 ammo", 1, true) and title.Text:find("1 goods", 1, true)
					and event:GetAttribute("shift") == 0 and event:GetAttribute("goods") == 1
			end
			return true
		end
	end
	return false
end
-- Observe client motion, not just the server assignment or WalkFrom tag.
local function follow(driver)
	local deadline = os.clock() + 18
	local mid = false
	local crew = camp:WaitForChild("Workforce", 5)
	repeat
		task.wait(0.05)
		local slot = crew and crew:FindFirstChild("Workshop")
		local body = slot and slot:FindFirstChild("Scrapper")
		local torso = body and body:FindFirstChild("LowerTorso")
		if torso and body:GetAttribute("ResidentName") == driver and body:GetAttribute("WalkFrom") then
			local from = body:GetAttribute("WalkFrom")
			local home = body:GetAttribute("PostBasis").Position
			local delta = home - from
			local progress = (torso.Position - from):Dot(delta.Unit) / delta.Magnitude
			if progress > 0.2 and progress < 0.8 then mid = true end
			if mid and progress > 0.9 then
				channel:FireServer("walked", driver)
				return
			end
		end
	until os.clock() > deadline
	channel:FireServer("error", "Driver walk not observed")
end
local visible, using = {}, false
local prompts = game:GetService("ProximityPromptService")
prompts.PromptShown:Connect(function(key)
	visible[key] = true
end)
prompts.PromptHidden:Connect(function(key)
	visible[key] = nil
end)
channel.OnClientEvent:Connect(function(name, data)
	if name == "inspect" then
		local limit = os.clock() + 7
		repeat
			task.wait(0.1)
			if inspect(data) then
				channel:FireServer(data, true)
				return
			end
		until os.clock() >= limit
		channel:FireServer("error", "Missing workshop display / " .. data)
		return
	elseif name == "refine" then
		event:FireServer("refine", 1)
		return
	elseif name == "follow" then
		task.spawn(follow, data)
		return
	elseif name == "cover" then
		event:FireServer("coverShift", 3, event:GetAttribute("crewRevision"))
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
server.Name = "PaidWorkshopShift"
server.Source = [==[
local studio = game:GetService("StudioTestService")
local players = game.Players
local channel = game.ReplicatedStorage.ShiftCheck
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
	local function check(stage)
		channel:FireAllClients("inspect", stage)
		waitFor(9, function() return replies[a][stage] and replies[b][stage] end, "Both ledgers / " .. stage)
	end
	assert(scrap() == 0 and get("goods") == 0 and get("ammo") == 0 and get("workers") == 1, "Fresh camp required")
	local driver = get("crewDrivers")
	assert(driver and driver ~= "", "No named driver")
	use(a, "Rail spikes", 1)
	waitFor(13, function() return scrap() == 2 end, "Salvage two scrap")
	use(b, "Start wave 1  /  4 incoming", 1)
	waitFor(13, function() return camp:GetAttribute("remaining") == 4 end, "Two-player siege")
	use(a, "Camp ledger", -1)
	use(b, "Camp ledger", 1)
	check("open")
	-- No ammunition on a fresh start. The second breach pulls the only worker.
	waitFor(90, function() return camp:GetAttribute("WaveDamage") > 0 end, "First breach")
	channel:FireClient(a, "refine")
	waitFor(4, function() return get("shift") > 0 and scrap() == 0 end, "Workshop charge")
	waitFor(15, function() return get("shiftShort") == 1 and get("injured") > 0 end, "Breach injury")
	local frozen = get("shift")
	assert(frozen > 0 and get("workers") == 0 and not get("shiftAssist"), "Missing pause")
	check("paused")
	waitFor(42, function() return camp:GetAttribute("remaining") == 0 end, "Finish siege")
	task.wait(2)
	assert(camp:GetAttribute("wave") == 1 and get("shift") == frozen and get("goods") == 0 and scrap() == 0,
		"Paused work progressed or lost camp")
	channel:FireAllClients("follow", driver)
	channel:FireClient(b, "cover")
	waitFor(5, function()
		return get("crewWorkers") == driver and get("drivers") == 0 and get("workers") == 1 and not get("shiftPause")
	end, "Driver transfer")
	waitFor(22, function() return get("shift") == 0 and get("goods") == 1 end, "Batch completion")
	check("finished")
	waitFor(10, function() return replies[a].walked == driver and replies[b].walked == driver end, "Driver walk")
	task.wait(2)
	assert(scrap() == 0 and get("goods") == 1 and get("ammo") == 3 and get("shift") == 0 and get("shiftQueued") == 0,
		"Repeated charge or production")
	return "Two clients / breach paused at " .. frozen .. "s / both saw driver walk and one good plus three ammo"
end)
link:Disconnect()
studio:EndTest(game:GetService("HttpService"):JSONEncode({ ok = ok, result = tostring(result) }))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "PaidWorkshopShift")
end)
server:Destroy()
client:Destroy()
report:Destroy()
assert(ok, tostring(result))
return result
