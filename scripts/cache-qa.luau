-- Run from the Studio Edit command bar on a fresh, unpublished candidate.
local run = game:GetService("RunService")
assert(game.PlaceId == 0 and run:IsStudio() and not run:IsRunning(), "Local Studio Edit mode only")
assert(not game.ReplicatedStorage:FindFirstChild("CacheCheck"), "Already installed")
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "CacheCheck"
client.Source = [==[
local player = game.Players.LocalPlayer
if game.PlaceId ~= 0 or not game:GetService("RunService"):IsStudio() or player.UserId >= 0 then
	return
end
local channel = game.ReplicatedStorage:WaitForChild("CacheCheck")
local camp = workspace:WaitForChild("Strawn")
local visible = {}
local service = game:GetService("ProximityPromptService")
service.PromptShown:Connect(function(key)
	visible[key] = true
end)
service.PromptHidden:Connect(function(key)
	visible[key] = nil
end)
local survey = game.ReplicatedStorage:WaitForChild("CountySurvey")
local prepared
local map = player:WaitForChild("PlayerGui"):WaitForChild("CountyMap")
local route = map:WaitForChild("FindRoute")
local ledger = game.ReplicatedStorage:WaitForChild("CampLedger")
local site
local function guide(phase, reward)
	local loot = survey:GetAttribute("Loot_" .. site.id)
	if (phase == "pin") ~= (loot == nil) then
		return
	end
	local title = site.name
	if loot then
		title ..= if phase == "spent" then " / Empty" else " / Ready"
	end
	local pos = player.Character:GetPivot().Position
	local target = loot or Vector3.new(site.x, 0, site.z)
	local distance = math.round(Vector2.new(pos.X - target.X, pos.Z - target.Z).Magnitude)
	for _, item in map:GetChildren() do
		if not item:IsA("TextButton") or not item.Visible or item.Text:sub(1, #title) ~= title then
			continue
		end
		local gap = tonumber(item.Text:match("(%d+) studs"))
		if not gap or math.abs(gap - distance) > 2 then
			continue
		end
		local row = item:FindFirstChildOfClass("TextLabel")
		local price = ledger:GetAttribute("find_" .. site.id)
		if not row or not row.Visible or not price or not row.Text:find(price, 1, true) then
			continue
		end
		if phase ~= "spent" then
			return true
		end
		if ledger:GetAttribute("scrap") ~= reward.scrap or ledger:GetAttribute("ammo") ~= reward.ammo then
			continue
		end
		local deadline = survey:GetAttribute("Restock_" .. site.id)
		local m, s = row.Text:match("Restock (%d+):(%d%d)")
		if not m or deadline ~= reward.deadline or not survey:GetAttribute("Spent_" .. site.id) then
			continue
		end
		local left = tonumber(m) * 60 + tonumber(s)
		if math.abs(left - math.ceil(deadline - workspace:GetServerTimeNow())) <= 1 then
			return left
		end
	end
end
channel.OnClientEvent:Connect(function(command, value)
	if command == "pin" or command == "arrive" or command == "spent" then
		if command == "pin" then
			site = value
			route:Fire(site.id)
		end
		local first
		local untilTime = os.clock() + 12
		repeat
			task.wait(0.1)
			local shown = guide(command, value)
			if shown then
				if command ~= "spent" or (first and shown <= first - 2) then
					channel:FireServer(command, site.id)
					return
				end
				first = first or shown
			end
		until os.clock() > untilTime
		channel:FireServer("error", "GPS / " .. site.name .. " / " .. command)
		return
	end
	if command == "hold" then
		local key = prepared
		prepared = nil
		repeat
			task.wait()
		until workspace:GetServerTimeNow() >= value
		if not key or not visible[key] or not key.Enabled then
			channel:FireServer("error", "Prompt lost before synchronized hold")
			return
		end
		key:InputHoldBegin()
		local limit = os.clock() + key.HoldDuration + 2
		repeat
			task.wait(0.05)
		until not key.Enabled or os.clock() >= limit
		if key.Parent then
			key:InputHoldEnd()
		end
		-- Both choices share the same cooldown. Check the replicated prompts
		-- as well as the countdown shown to players still back at camp.
		local deadline = os.clock() + 2
		repeat
			task.wait(0.1)
			local disabled = 0
			if key.Parent then
				for _, choice in key.Parent:GetChildren() do
					if choice:IsA("ProximityPrompt") and choice.ObjectText == site.name and not choice.Enabled then
						disabled += 1
					end
				end
			end
			if disabled == 2 then
				channel:FireServer("released", key.ObjectText)
				return
			end
		until os.clock() > deadline
		channel:FireServer("error", "Collection did not disable both prompts")
		return
	end
	local limit = os.clock() + 20
	repeat
		task.wait(0.15)
		local loot = survey:GetAttribute("Loot_" .. site.id)
		local camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.lookAt(loot + Vector3.new(0, 5, 8), loot)
		camera.Focus = CFrame.new(loot)
		for key in visible do
			if
				key.Parent
				and key.Enabled
				and key.ObjectText == site.name
				and key.ActionText == value
				and (player.Character:GetPivot().Position - key.Parent.Position).Magnitude
					<= key.MaxActivationDistance
			then
				prepared = key
				channel:FireServer("shown", value)
				return
			end
		end
	until os.clock() >= limit
	channel:FireServer("error", "Missing " .. command .. " " .. value)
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
server.Name = "LocalCacheRace"
server.Source = [==[
local studio = game:GetService("StudioTestService")
local players = game.Players
local channel = game.ReplicatedStorage.CacheCheck
local replies, failure = {}, nil
local listeners = {}
table.insert(
	listeners,
	channel.OnServerEvent:Connect(function(p, kind, value)
		if kind == "error" then
			failure = p.Name .. " / " .. tostring(value)
		end
		replies[p] = replies[p] or {}
		replies[p][kind] = value
	end)
)
local function waitFor(seconds, check, label)
	local limit = os.clock() + seconds
	repeat
		assert(not failure, tostring(failure))
		if check() then
			return
		end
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
local function stand(p, point)
	localOnly()
	p.Character.PrimaryPart.Anchored = true
	p.Character:PivotTo(CFrame.new(point))
end
local function both(list, kind, value)
	for _, p in list do
		if not replies[p] or replies[p][kind] ~= value then
			return false
		end
	end
	return true
end
local ok, result = pcall(function()
	waitFor(95, function()
		localOnly()
		local crew = players:GetPlayers()
		return #crew == 2 and both(crew, "ready", true)
	end, "two simulated players")
	local crew = players:GetPlayers()
	local a, b = table.unpack(crew)
	local camp = workspace.Strawn
	local survey = game.ReplicatedStorage.CountySurvey
	local ledger = game.ReplicatedStorage.CampLedger
	local stops = game:GetService("HttpService"):JSONDecode(survey.Value).wilderness
	local function inspect(site, phase, value)
		channel:FireAllClients(phase, value)
		waitFor(15, function()
			return both(crew, phase, site.id)
		end, site.name .. " / " .. phase)
	end
	local function collect(id, race)
		local site
		for _, stop in stops do
			if stop.id == id then
				site = stop
			end
		end
		assert(site and not survey:GetAttribute("Loot_" .. id), "Already loaded " .. id)
		inspect(site, "pin", site)
		-- Trigger normal server streaming while the scout stays above unbuilt ground.
		stand(a, Vector3.new(site.x, 75, site.z))
		waitFor(70, function()
			return survey:GetAttribute("Loot_" .. id)
		end, "Cache stream " .. id)
		local loot = survey:GetAttribute("Loot_" .. id)
		local model = assert(camp:FindFirstChild(site.name), "Missing stop")
		local primary, alternate
		for _, key in model:GetDescendants() do
			if key:IsA("ProximityPrompt") and key.ObjectText == site.name then
				if key.ActionText:find("4 scrap", 1, true) then
					primary = key
				else
					alternate = key
				end
			end
		end
		assert(primary and alternate and primary.Enabled and alternate.Enabled, "Missing choices")
		assert((primary.Parent.Position - loot).Magnitude < 0.1, "Pin missed cache")
		stand(a, loot + Vector3.new(2, 1, 0))
		if race then
			stand(b, loot + Vector3.new(-2, 1, 0))
		end
		inspect(site, "arrive")
		local users = if race then crew else { a }
		local held = {}
		for _, p in users do
			local key = if p == a then primary else alternate
			table.insert(
				listeners,
				key.PromptButtonHoldBegan:Connect(function(helper)
					if helper == p and key.Enabled then
						held[p] = true
					end
				end)
			)
			channel:FireClient(p, "prepare", key.ActionText)
		end
		waitFor(24, function()
			return replies[a].shown == primary.ActionText and (not race or replies[b].shown == alternate.ActionText)
		end, "Visible prompt choices")
		local before, ammo = camp:GetAttribute("scrap"), ledger:GetAttribute("ammo")
		local start = workspace:GetServerTimeNow() + 1
		for _, p in users do
			channel:FireClient(p, "hold", start)
		end
		waitFor(8, function()
			return both(users, "released", site.name) and survey:GetAttribute("Spent_" .. id)
		end, "Collection " .. site.name)
		for _, p in users do
			assert(held[p], "Missing live hold / " .. p.Name)
		end
		local deadline = survey:GetAttribute("Restock_" .. id)
		assert(deadline and math.abs(deadline - workspace:GetServerTimeNow() - 90) < 5, "Wrong delay")
		local reward = { scrap = camp:GetAttribute("scrap"), ammo = ledger:GetAttribute("ammo"), deadline = deadline }
		local paid = reward.scrap == before + 4 and reward.ammo == ammo
		local supplied = race and reward.scrap == before and reward.ammo == ammo + 6
		assert(paid or supplied, "Missing or duplicated payout")
		inspect(site, "spent", reward)
		assert(
			not primary.Enabled
				and not alternate.Enabled
				and camp:GetAttribute("scrap") == reward.scrap
				and ledger:GetAttribute("ammo") == reward.ammo,
			"Disabled prompt replayed"
		)
		if not race then
			assert((b.Character:GetPivot().Position - loot).Magnitude > 500, "Observer followed scout")
		end
		return if paid then "4 scrap" else "6 ammo"
	end
	local first = collect("copper_adit", false)
	local second = collect("phantom_diversion", true)
	return "Two clients / unloaded GPS to Copper Breaks ("
		.. first
		.. ") and simultaneous Phantom choices ("
		.. second
		.. ") / both countdowns advanced"
end)
for _, connection in listeners do
	connection:Disconnect()
end
studio:EndTest(game:GetService("HttpService"):JSONEncode({ ok = ok, result = tostring(result) }))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "LocalCacheRace")
end)
server:Destroy()
client:Destroy()
report:Destroy()
assert(ok, tostring(result))
return result
