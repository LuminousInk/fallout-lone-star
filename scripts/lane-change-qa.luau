-- Disposable Studio Edit copy only. Exercise the production pump, watch remote
-- and siege banner. Client two constrains just the banner to phone width.
local run = game:GetService("RunService")
assert(game.PlaceId == 0 and run:IsStudio() and not run:IsRunning(), "Local Studio Edit mode only")
local studio = game:GetService("StudioTestService")
local remote = Instance.new("RemoteEvent")
remote.Name = "LaneChangeCheck"
assert(not game.ReplicatedStorage:FindFirstChild(remote.Name), "Test already installed")
remote.Parent = game.ReplicatedStorage
local client = Instance.new("LocalScript")
client.Name = remote.Name
client.Source = [==[
if game.PlaceId ~= 0 or not game:GetService("RunService"):IsStudio() then return end
local player = game.Players.LocalPlayer
local report = game.ReplicatedStorage:WaitForChild("LaneChangeCheck")
local ledger = game.ReplicatedStorage:WaitForChild("CampLedger")
local camp = workspace:WaitForChild("Strawn")
local depot = player:WaitForChild("PlayerGui"):WaitForChild("Depot")
local banner = depot:WaitForChild("SiegeAlert")
local sides = { "WEST", "SOUTH", "EAST" }
local stale = false
ledger.OnClientEvent:Connect(function(message)
	if message == "Watch order changed / Review lanes" then stale = true end
end)
report.OnClientEvent:Connect(function(action, lane, revision)
	if action == "pump" then
		for _, p in camp:GetDescendants() do
			if p:IsA("ProximityPrompt") and p.Enabled and p.ObjectText:sub(1,7) == "Defense"
				and (p.Parent.Position-player.Character:GetPivot().Position).Magnitude < p.MaxActivationDistance then
				p:InputHoldBegin()
				task.wait(p.HoldDuration + 0.25)
				if p.Parent then p:InputHoldEnd() end
				break
			end
		end
	elseif action == "narrow" then
		banner.Size = UDim2.fromOffset(310, 31)
	elseif action == "order" then
		ledger:FireServer("watchLane", lane, revision)
	elseif action == "read" then
		local deadline = os.clock() + 8
		repeat
			task.wait(0.1)
			local text = banner.Text
			local _, marks = text:gsub("WATCH ", "")
			if banner.Visible and depot.Enabled and banner.TextFits and marks == 1
				and text:find("WATCH " .. sides[lane] .. " x", 1, true)
				and ledger:GetAttribute("watchLane") == lane and ledger:GetAttribute("watchRevision") == revision then
				report:FireServer("read", lane, text, banner.AbsoluteSize.X)
				return
			end
		until os.clock() > deadline
		report:FireServer("fail", lane, banner.Text .. " fits=" .. tostring(banner.TextFits))
	end
end)
report:FireServer("ready")
while task.wait(0.1) do
	if stale then report:FireServer("stale") break end
end
]==]
client.Parent = game.StarterPlayer.StarterPlayerScripts
local server = Instance.new("Script")
server.Name = remote.Name
server.Source = [==[
local studio = game:GetService("StudioTestService")
local remote = game.ReplicatedStorage.LaneChangeCheck
local ready, readings, stale, failure = {}, {}, nil, nil
remote.OnServerEvent:Connect(function(player, action, lane, text, width)
	if action == "ready" then ready[player] = true
	elseif action == "read" then readings[player] = { lane, text, width }
	elseif action == "stale" then stale = player
	elseif action == "fail" then failure = player.Name .. " HUD " .. text end
end)
local function waitFor(check, timeout, label)
	local deadline = os.clock() + timeout
	repeat
		task.wait(0.15)
		assert(not failure, failure)
		if check() then return end
	until os.clock() > deadline
	error(label)
end
local ok, result = pcall(function()
	assert(game.PlaceId == 0 and game:GetService("RunService"):IsStudio())
	local camp = workspace:WaitForChild("Strawn", 80)
	waitFor(function()
		local crew = game.Players:GetPlayers()
		if not camp:GetAttribute("Ready") or #crew ~= 2 then return false end
		for _, p in crew do
			if not ready[p] or not p.Character or not p.Character.PrimaryPart then return false end
		end
		return true
	end, 85, "startup")
	local crew = game.Players:GetPlayers()
	local ledger = game.ReplicatedStorage.CampLedger
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = {workspace.Terrain}
	for i, p in crew do
		local ground = workspace:Raycast(Vector3.new(-13 + (i-1)*4,400,73),Vector3.new(0,-512,0),params)
		p.Character:PivotTo(CFrame.new(ground.Position + Vector3.new(0,4,0)))
		p.Character.PrimaryPart.Anchored = true
	end
	remote:FireClient(crew[2], "narrow")
	task.wait(1)
	remote:FireClient(crew[1], "pump")
	waitFor(function() return camp:GetAttribute("remaining") == 4 end, 25, "pump")
	local revision = ledger:GetAttribute("watchRevision")
	local log = {}
	for i, lane in {1, 3} do
		remote:FireClient(crew[i], "order", lane, revision)
		revision += 1
		waitFor(function()
			return ledger:GetAttribute("watchRevision") == revision and ledger:GetAttribute("watchLane") == lane
		end, 6, "order " .. lane)
		remote:FireAllClients("read", lane, revision)
		waitFor(function()
			for j, p in crew do
				local row = readings[p]
				if not row or row[1] ~= lane then return false end
				assert(j ~= 2 or row[3] <= 311, "banner too wide")
				for _, side in {"West", "South", "East"} do
					local count = camp:GetAttribute(side)
					assert(count > 0 and row[2]:find(side:upper() .. " x" .. count .. " ",1,true), row[2])
				end
			end
			return true
		end, 11, "missing readback")
		table.insert(log, readings[crew[2]][2])
	end
	remote:FireClient(crew[1], "order", 2, revision - 1)
	waitFor(function() return stale == crew[1] end, 5, "missing stale rejection")
	assert(ledger:GetAttribute("watchLane") == 3 and ledger:GetAttribute("watchRevision") == revision, "stale order applied")
	return "Both HUDs / stale rejected / " .. table.concat(log, " -> ")
end)
studio:EndTest(game:GetService("HttpService"):JSONEncode({ok=ok,result=tostring(result)}))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "LaneChange")
end)
server:Destroy()
client:Destroy()
remote:Destroy()
assert(ok, tostring(result))
return result
