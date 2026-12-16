-- Run from Studio Edit mode in a disposable unpublished QA copy.
assert(game.PlaceId == 0 and game:GetService("RunService"):IsStudio(), "Local Studio only")
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "RescueCheck"
client.Source = [==[
local p = game.Players.LocalPlayer
local camp = workspace:WaitForChild("Strawn")
local report = game.ReplicatedStorage:WaitForChild("RescueCheck")
local shown = {}
camp.ChildAdded:Connect(function(marker)
	if marker.Name ~= "Crew rescue" or not p.Character or p.Character.Humanoid.Health <= 0 then
		return
	end
	local camera = workspace.CurrentCamera
	local point = marker.Position
	local _, visible = camera:WorldToViewportPoint(point)
	report:FireServer("marker", string.format("gap %.1f onscreen %s", (point - p.Character:GetPivot().Position).Magnitude, tostring(visible)))
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(point + Vector3.new(-8, 6, 5), point)
	camera.Focus = CFrame.new(point)
end)
game:GetService("ProximityPromptService").PromptShown:Connect(function(key)
	if key.ActionText ~= "Revive" or shown[key] or key.ObjectText == p.DisplayName then
		return
	end
	shown[key] = true
	report:FireServer("prompt")
	task.wait(0.25)
	key:InputHoldBegin()
	task.wait(key.HoldDuration + 0.5)
	if key.Parent then
		key:InputHoldEnd()
	end
end)
repeat task.wait(0.2) until camp:GetAttribute("Ready") and p.Character and p.Character.PrimaryPart
report:FireServer("ready")
]==]
local report = Instance.new("RemoteEvent")
report.Name = client.Name
report.Parent = game.ReplicatedStorage
client.Parent = game.StarterPlayer.StarterPlayerScripts
local server = Instance.new("Script")
server.Name = "TeamRescue"
server.Source = [==[
local test = game:GetService("StudioTestService")
local players = game.Players
local ready, shown, sight = {}, {}, {}
game.ReplicatedStorage.RescueCheck.OnServerEvent:Connect(function(p, message, detail)
	if message == "ready" then
		ready[p] = true
	elseif message == "marker" then
		sight[p] = detail
	elseif message == "prompt" then
		shown[p] = true
	end
end)
local function waitFor(seconds, check, message)
	local limit = os.clock() + seconds
	repeat
		if check() then return end
		task.wait(0.1)
	until os.clock() >= limit
	error(message)
end
local function equipped(p)
	local bag = p:FindFirstChildOfClass("Backpack")
	return bag and bag:FindFirstChild("Flux Glove") and bag:FindFirstChild("Echo Pulse")
end
local ok, result = pcall(function()
	waitFor(80, function()
		local party = players:GetPlayers()
		if #party ~= 2 then return false end
		for _, p in party do
			if not ready[p] or not equipped(p) then return false end
		end
		return true
	end, "two equipped clients")
	local victim, helper = table.unpack(players:GetPlayers())
	local char = victim.Character
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	local function place(p, x)
		local hit = workspace:Raycast(Vector3.new(x, 200, 161), Vector3.new(0, -400, 0), params)
		local base = hit.Position + Vector3.yAxis * 3.5
		p.Character:PivotTo(CFrame.lookAt(base, base + Vector3.xAxis))
	end
	place(helper, -21)
	place(victim, -16)
	task.wait(2)
	local point = char:GetPivot().Position
	local loads = 0
	victim.CharacterAdded:Connect(function() loads += 1 end)
	char.Humanoid.Health = 0
	waitFor(4, function()
		return workspace.Strawn:FindFirstChild("Crew rescue")
	end, "missing rescue marker")
	waitFor(6, function() return sight[helper] or shown[helper] end, "helper missing marker")
	waitFor(4, function() return shown[helper] end, "helper did not see Revive / " .. tostring(sight[helper]))
	waitFor(18, function()
		return victim.Character and victim.Character ~= char and victim.Character.PrimaryPart and equipped(victim)
	end, "respawn or equipment missing")
	task.wait(2)
	local gap = (victim.Character:GetPivot().Position - point).Magnitude
	assert(gap < 10, "returned to camp, distance " .. gap)
	assert(loads == 1 and not workspace.Strawn:FindFirstChild("Crew rescue"), "duplicate or leaked rescue")
	return string.format("two equipped players, revive prompt, one respawn %.1f studs away, both tools restored", gap)
end)
test:EndTest(game:GetService("HttpService"):JSONEncode({ok=ok, result=tostring(result)}))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "Rescue")
end)
server:Destroy()
client:Destroy()
report:Destroy()
assert(ok, tostring(result))
return result
