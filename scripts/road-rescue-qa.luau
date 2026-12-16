-- Run from Studio Edit mode in a disposable unpublished QA copy.
assert(game.PlaceId == 0 and game:GetService("RunService"):IsStudio(), "Local Studio only")
-- Same two-client prompt exercise as crew-rescue-qa, on the county
-- highway northwest of Last Exit. Run from the Edit command bar.
assert(not game:GetService("RunService"):IsRunning(), "Stop play before running this test")
assert(not game.ReplicatedStorage:FindFirstChild("RoadRescueCheck"), "Road rescue QA already installed")
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "RoadRescueCheck"
client.Source = [==[
local p = game.Players.LocalPlayer
local camp = workspace:WaitForChild("Strawn")
local report = game.ReplicatedStorage:WaitForChild("RoadRescueCheck")
local shown = {}
report.OnClientEvent:Connect(function(stage, target)
	local untilTime = os.clock() + 12
	repeat
		local char = p.Character
		local yard = camp:FindFirstChild("roundhouse")
		local truck = yard and yard:FindFirstChild("Pickup")
		local seat = truck and truck:FindFirstChild("Cab")
		if char and char.PrimaryPart and (char:GetPivot().Position - target).Magnitude < 22
			and seat and (seat.Position - target).Magnitude < 16 then
			report:FireServer(stage)
			return
		end
		task.wait(0.15)
	until os.clock() > untilTime
end)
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
server.Name = "RoadTeamRescue"
server.Source = [==[
local test = game:GetService("StudioTestService")
local players = game.Players
local ready, shown, sight = {}, {}, {}
local parked, landed = {}, {}
game.ReplicatedStorage.RoadRescueCheck.OnServerEvent:Connect(function(p, message, detail)
	if message == "ready" then
		ready[p] = true
	elseif message == "parked" then
		parked[p] = true
	elseif message == "landed" then
		landed[p] = true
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
	local truck = workspace.Strawn.roundhouse.Pickup
	assert(truck:GetAttribute("FreightCar") == 1 and not truck.Cab.Occupant, "expected empty Strawn pickup")
	local direction = Vector3.new(1106, 0, 1440).Unit
	local shoulder = direction:Cross(Vector3.yAxis)
	local function ground(v)
		local hit = workspace:Raycast(Vector3.new(v.X, 200, v.Z), Vector3.new(0, -400, 0), params)
		assert(hit and hit.Normal.Y > 0.9 and hit.Material ~= Enum.Material.Water, "missing highway surface")
		return hit.Position
	end
	local center = ground(Vector3.new(1560, 0, 1362))
	local function place(p, offset)
		local base = ground(center + shoulder * 10 + direction * offset) + Vector3.yAxis * 3.5
		p.Character:PivotTo(CFrame.lookAt(base, base + direction))
	end
	-- Move the real pickup, so its seats, prompts and collision shell remain active.
	truck:PivotTo(CFrame.lookAt(center, center + direction))
	place(helper, -4)
	place(victim, 1)
	local report = game.ReplicatedStorage.RoadRescueCheck
	report:FireAllClients("parked", center)
	waitFor(15, function() return parked[victim] and parked[helper] end, "pickup or crew failed to stream at Last Exit")
	task.wait(1)
	local point = char:GetPivot().Position
	assert((point - center).Magnitude < 16 and (point - helper.Character:GetPivot().Position).Magnitude < 7, "crew missed shoulder")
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
	local revived = victim.Character.Humanoid
	assert(revived.Health > 0 and revived.Health < revived.MaxHealth and not revived.SeatPart, "incorrect recovery health or seat")
	assert((truck:GetPivot().Position - center).Magnitude < 1 and not truck.Cab.Occupant, "pickup moved during rescue")
	report:FireAllClients("landed", center)
	waitFor(15, function() return landed[victim] and landed[helper] end, "clients lost road or pickup after revive")
	assert(helper.Character.Humanoid.Health > 0 and equipped(victim), "crew or tools lost after revive")
	assert(loads == 1 and not workspace.Strawn:FindFirstChild("Crew rescue"), "duplicate or leaked rescue")
	return string.format("Last Exit (1560,1362), pickup on both clients, one revive %.1f studs away, %.1f HP, both tools restored", gap, revived.Health)
end)
test:EndTest(game:GetService("HttpService"):JSONEncode({ok=ok, result=tostring(result)}))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "RoadRescue")
end)
server:Destroy()
client:Destroy()
report:Destroy()
assert(ok, tostring(result))
return result
