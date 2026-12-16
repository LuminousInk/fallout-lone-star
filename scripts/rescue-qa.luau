-- Run from the Edit command bar on a disposable unpublished local copy.
-- One casualty and two distinct helpers must hold the same prompt together.
local run = game:GetService("RunService")
assert(game.PlaceId == 0 and run:IsStudio() and not run:IsRunning(), "Local Studio Edit mode only")
local studio = game:GetService("StudioTestService")
local name = "OverlappingRescueCheck"
assert(not game.ReplicatedStorage:FindFirstChild(name), "Rescue QA already installed")
local client = Instance.new("LocalScript")
client.Name = name
client.Source = [==[
local p = game.Players.LocalPlayer
if game.PlaceId ~= 0 or not game:GetService("RunService"):IsStudio() or p.UserId >= 0 then return end
local camp = workspace:WaitForChild("Strawn")
local report = game.ReplicatedStorage:WaitForChild("OverlappingRescueCheck")
local prompt
camp.ChildAdded:Connect(function(marker)
	if marker.Name ~= "Crew rescue" or not p.Character or p.Character.Humanoid.Health <= 0 then return end
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(marker.Position + Vector3.new(0, 6, 10), marker.Position)
	camera.Focus = CFrame.new(marker.Position)
end)
game:GetService("ProximityPromptService").PromptShown:Connect(function(key)
	if key.ActionText == "Revive" and key.Parent and key.Parent.Name == "Crew rescue" then
		prompt = key
		report:FireServer("visible")
	end
end)
report.OnClientEvent:Connect(function(command, when)
	if command == "hold" then
		local key = prompt
		repeat task.wait() until workspace:GetServerTimeNow() >= when
		if not key or not key.Parent or not key.Enabled then return end
		key:InputHoldBegin()
		task.wait(key.HoldDuration + 0.35)
		if key.Parent then key:InputHoldEnd() end
	elseif command == "inspect" then
		local limit = os.clock() + 6
		repeat
			if not camp:FindFirstChild("Crew rescue") and p.Character and p.Character.PrimaryPart
				and (p.Character:GetPivot().Position - when).Magnitude < 12 then
				report:FireServer("clear")
				return
			end
			task.wait(0.1)
		until os.clock() >= limit
	end
end)
repeat task.wait(0.2) until camp:GetAttribute("Ready") and p.Character and p.Character.PrimaryPart
report:FireServer("ready")
]==]
local report = Instance.new("RemoteEvent")
report.Name = name
report.Parent = game.ReplicatedStorage
client.Parent = game.StarterPlayer.StarterPlayerScripts
local server = Instance.new("Script")
server.Name = "LocalRescueRace"
server.Source = [==[
local studio = game:GetService("StudioTestService")
local players = game.Players
local report = game.ReplicatedStorage.OverlappingRescueCheck
local ready, shown, cleared = {}, {}, {}
report.OnServerEvent:Connect(function(p, message)
	if message == "ready" then ready[p] = true
	elseif message == "visible" then shown[p] = true
	elseif message == "clear" then cleared[p] = true end
end)
local function waitFor(seconds, check, message)
	local untilTime = os.clock() + seconds
	repeat
		if check() then return end
		task.wait(0.08)
	until os.clock() >= untilTime
	error(message)
end
local function equipped(p)
	local bag = p:FindFirstChildOfClass("Backpack")
	return bag and bag:FindFirstChild("Flux Glove") and bag:FindFirstChild("Echo Pulse")
end
local ok, result = pcall(function()
	assert(game.PlaceId == 0 and game:GetService("RunService"):IsStudio(), "Local Studio only")
	waitFor(95, function()
		local crew = players:GetPlayers()
		if #crew ~= 3 then return false end
		for _, p in crew do
			assert(p.UserId < 0, "Simulated clients only")
			if not ready[p] or not equipped(p) then return false end
		end
		return true
	end, "Three equipped clients required")
	local casualty, left, right = table.unpack(players:GetPlayers())
	local camp = workspace.Strawn
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	for i, p in {left, casualty, right} do
		local hit = workspace:Raycast(Vector3.new(-16 + (i - 2) * 5, 200, 161), Vector3.new(0, -400, 0), params)
		assert(hit and hit.Normal.Y > 0.9 and hit.Material ~= Enum.Material.Water, "Missing rescue ground")
		local base = hit.Position + Vector3.yAxis * 3.5
		p.Character:PivotTo(CFrame.lookAt(base, base + Vector3.xAxis))
	end
	task.wait(2)
	local char = casualty.Character
	local point = char:GetPivot().Position
	local markers, respawns = 0, 0
	local started, ended = {}, {}
	local connection = camp.ChildAdded:Connect(function(obj)
		if obj.Name == "Crew rescue" then markers += 1 end
	end)
	local added = casualty.CharacterAdded:Connect(function() respawns += 1 end)
	local death = os.clock()
	char.Humanoid.Health = 0
	waitFor(4, function() return camp:FindFirstChild("Crew rescue") end, "Missing rescue marker")
	local marker = camp:FindFirstChild("Crew rescue")
	local key = marker:FindFirstChildOfClass("ProximityPrompt")
	assert(key and key.ObjectText == casualty.DisplayName, "Wrong casualty")
	local duration = key.HoldDuration
	key.PromptButtonHoldBegan:Connect(function(p) started[p] = os.clock() end)
	key.PromptButtonHoldEnded:Connect(function(p) ended[p] = os.clock() end)
	waitFor(6, function() return shown[left] and shown[right] end, "Both helpers must see Revive")
	local startAt = workspace:GetServerTimeNow() + 0.65
	report:FireClient(left, "hold", startAt)
	report:FireClient(right, "hold", startAt)
	waitFor(4, function() return started[left] and started[right] end, "Both holds must reach the server")
	local later = math.max(started[left], started[right])
	local skew = math.abs(started[left] - started[right])
	assert(skew < duration * 0.5 and not started[casualty], "Helpers did not overlap")
	waitFor(4, function() return not marker.Parent end, "Revive did not finish before timeout")
	local stopped = os.clock()
	assert(math.min(ended[left] or stopped, ended[right] or stopped) - later > duration * 0.4, "Early release")
	waitFor(18, function()
		return casualty.Character and casualty.Character ~= char and casualty.Character.PrimaryPart and equipped(casualty)
	end, "Rescue did not restore equipment")
	local revived = casualty.Character
	-- Check again after the original rescue deadline to catch a late second spawn.
	task.wait(math.max(1, death + 16 - os.clock()))
	local gap = (revived:GetPivot().Position - point).Magnitude
	assert(respawns == 1 and casualty.Character == revived and gap < 10, "Duplicate or camp respawn")
	assert(markers == 1 and not camp:FindFirstChild("Crew rescue"), "Duplicate or stale marker")
	assert(revived.Humanoid.Health > 0 and revived.Humanoid.Health < revived.Humanoid.MaxHealth, "Wrong revival health")
	assert(equipped(casualty) and left.Character.Humanoid.Health > 0 and right.Character.Humanoid.Health > 0, "Crew lost")
	report:FireAllClients("inspect", point)
	waitFor(8, function() return cleared[left] and cleared[right] and cleared[casualty] end, "Client cleanup failed")
	connection:Disconnect()
	added:Disconnect()
	return string.format("Three clients, helper holds %.3fs apart, one marker and one respawn %.1f studs away, all clients clear", skew, gap)
end)
studio:EndTest(game:GetService("HttpService"):JSONEncode({ok=ok, result=tostring(result)}))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(3, "LocalRescueRace")
end)
server:Destroy()
client:Destroy()
report:Destroy()
assert(ok, tostring(result))
return result
