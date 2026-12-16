-- Run from the Studio Edit command bar on a fresh, unpublished candidate.
-- Use "split" for the cross-map relay, "race" for two overlapping final holds.
local mode = "split"
local run = game:GetService("RunService")
assert(game.PlaceId == 0 and run:IsStudio() and not run:IsRunning(), "Local Studio Edit mode only")
assert(mode == "split" or mode == "race", "Unknown Governor test mode")
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "GovernorHandoffCheck"
client.Source = [==[
local player = game.Players.LocalPlayer
if game.PlaceId ~= 0 or not game:GetService("RunService"):IsStudio() or player.UserId >= 0 then return end
local channel = game.ReplicatedStorage:WaitForChild("GovernorHandoffCheck")
local camp = workspace:WaitForChild("Strawn")
local visible = {}
local service = game:GetService("ProximityPromptService")
service.PromptShown:Connect(function(key) visible[key] = true end)
service.PromptHidden:Connect(function(key) visible[key] = nil end)
local survey = game.ReplicatedStorage:WaitForChild("CountySurvey")
local prepared
channel.OnClientEvent:Connect(function(command, value)
	if command == "hold" then
		local key = prepared
		prepared = nil
		repeat task.wait() until workspace:GetServerTimeNow() >= value
		if not key or not visible[key] or not key.Enabled then
			channel:FireServer("error", "Prompt lost before synchronized hold")
			return
		end
		key:InputHoldBegin()
		local limit = os.clock() + key.HoldDuration + 2
		repeat task.wait(0.05) until not key.Enabled or os.clock() >= limit
		if key.Parent then key:InputHoldEnd() end
		channel:FireServer("released", key.ObjectText)
		return
	end
	local limit = os.clock() + 20
	repeat
		task.wait(0.15)
		if command == "stage" then
			if survey:GetAttribute("GovernorStage") == value and camp:GetAttribute("GovernorStage") == value then
				channel:FireServer("stage", value)
				return
			end
		else
			for _, key in camp:GetDescendants() do
				if key:IsA("ProximityPrompt") and key.ObjectText == value and key.Enabled then
					local point = key.Parent.Position
					local camera = workspace.CurrentCamera
					camera.CameraType = Enum.CameraType.Scriptable
					camera.CFrame = CFrame.lookAt(point + Vector3.new(0, 5, 8), point)
					camera.Focus = CFrame.new(point)
					if visible[key] and (player.Character:GetPivot().Position - point).Magnitude <= key.MaxActivationDistance then
						prepared = key
						channel:FireServer("shown", value)
						return
					end
				end
			end
		end
	until os.clock() >= limit
	channel:FireServer("error", "Missing " .. command .. " " .. value)
end)
repeat task.wait(0.2) until camp:GetAttribute("Ready") and player.Character and player.Character.PrimaryPart
channel:FireServer("ready", true)
]==]
local report = Instance.new("RemoteEvent")
report.Name = client.Name
report.Parent = game.ReplicatedStorage
client.Parent = game.StarterPlayer.StarterPlayerScripts
local server = Instance.new("Script")
server.Name = "LocalGovernorHandoff"
server:SetAttribute("Mode", mode)
server.Source = [==[
local studio = game:GetService("StudioTestService")
local players = game.Players
local channel = game.ReplicatedStorage.GovernorHandoffCheck
local race = script:GetAttribute("Mode") == "race"
local replies, failure = {}, nil
local listeners = {}
table.insert(listeners, channel.OnServerEvent:Connect(function(p, kind, value)
	if kind == "error" then failure = p.Name .. " / " .. tostring(value) end
	replies[p] = replies[p] or {}
	replies[p][kind] = value
end))
local function waitFor(seconds, check, label)
	local limit = os.clock() + seconds
	repeat
		assert(not failure, tostring(failure))
		if check() then return end
		task.wait(0.1)
	until os.clock() >= limit
	error("Timed out / " .. label)
end
local function localOnly()
	assert(game.PlaceId == 0 and game:GetService("RunService"):IsStudio(), "Local Studio only")
	for _, p in players:GetPlayers() do
		assert(p.UserId < 0, "Simulated players only")
	end
end
local function stand(p, key, side)
	localOnly()
	local point = key.Parent.Position
	p.Character.PrimaryPart.Anchored = true
	p.Character:PivotTo(CFrame.lookAt(point + Vector3.new(side * 3, 1, 0), point))
end
local function both(list, kind, value)
	for _, p in list do
		if not replies[p] or replies[p][kind] ~= value then return false end
	end
	return true
end
local function checkStage(crew, stage)
	for _, p in crew do channel:FireClient(p, "stage", stage) end
	waitFor(22, function() return both(crew, "stage", stage) end, "map replication / " .. stage)
end
local function use(list, key)
	local title = key.ObjectText
	for _, p in list do channel:FireClient(p, "prepare", title) end
	waitFor(22, function() return both(list, "shown", title) end, "visible prompt / " .. title)
	local held, log = {}, {}
	local function event(p, kind)
		table.insert(log, string.format("%s:%s@%.2f d%.1f",p.Name,kind,os.clock(),(p.Character:GetPivot().Position-key.Parent.Position).Magnitude))
	end
	table.insert(listeners,key.PromptButtonHoldEnded:Connect(function(p) event(p,"end") end))
	table.insert(listeners,key.Triggered:Connect(function(p) event(p,"trigger") end))
	table.insert(listeners, key.PromptButtonHoldBegan:Connect(function(p)
		event(p,"begin")
		if key.Enabled then held[p] = true end
	end))
	local start = workspace:GetServerTimeNow() + 1
	for _, p in list do channel:FireClient(p, "hold", start) end
	waitFor(10, function() return both(list, "released", title) end, "release / " .. title)
	task.wait(.45)
	assert(not key.Enabled, title .. " still enabled / "..table.concat(log," / "))
	for _, p in list do assert(held[p], p.Name .. " missed live hold / " .. title) end
end
local ok, result = pcall(function()
	waitFor(95, function()
		localOnly()
		local crew = players:GetPlayers()
		return #crew == 2 and both(crew, "ready", true)
	end, "two simulated players")
	local crew = players:GetPlayers()
	local picker, fitter = table.unpack(crew)
	local camp = workspace.Strawn
	local pickup, panel
	for _, key in camp:GetDescendants() do
		if key:IsA("ProximityPrompt") then
			if key.ObjectText == "Governor crate" then pickup = key end
			if key.ObjectText == "No. 6 control" then panel = key end
		end
	end
	assert(pickup and pickup.Enabled and panel and not panel.Enabled, "Fresh Governor prompts missing")
	local spine = workspace.Boneyard.Locomotive_No_6.Spine
	local function feeds()
		local n = 0
		for _, part in spine:GetChildren() do
			if part.Name == "Governor feed" and part:FindFirstChildOfClass("PointLight") then n += 1 end
		end
		return n
	end
	local scrap = camp:GetAttribute("scrap")
	assert(scrap == 0 and feeds() == 0, "Use a fresh camp")
	checkStage(crew, "recover")
	stand(fitter, panel, 1)
	stand(picker, pickup, -1)
	use({picker}, pickup)
	checkStage(crew, "deliver")
	assert(panel.Enabled and not pickup.Enabled and camp:GetAttribute("scrap") == scrap and feeds() == 0, "Early payout")
	if race then stand(picker, panel, -1) end
	use(if race then crew else {fitter}, panel)
	checkStage(crew, "online")
	task.wait(1)
	if not race then
		assert((picker.Character:GetPivot().Position - pickup.Parent.Position).Magnitude < 10, "Pickup player left Perdido")
	end
	assert(not pickup.Enabled and not panel.Enabled, "Completed prompts still enabled")
	assert(camp:GetAttribute("scrap") == scrap + 8 and feeds() == 3, "Missing or duplicate payout or lights")
	return script:GetAttribute("Mode") .. " / two clients, recover > deliver > online, +8 scrap, 3 lights, both prompts retired"
end)
for _, connection in listeners do connection:Disconnect() end
studio:EndTest(game:GetService("HttpService"):JSONEncode({ ok = ok, result = tostring(result) }))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "LocalGovernorHandoff")
end)
server:Destroy()
client:Destroy()
report:Destroy()
assert(ok, tostring(result))
return result
