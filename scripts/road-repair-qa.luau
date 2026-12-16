-- Run in the Studio Edit command bar on an unpublished disposable candidate.
local run = game:GetService("RunService")
assert(game.PlaceId == 0 and run:IsStudio() and not run:IsRunning(), "Local Studio Edit mode only")
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "RoadRepairCheck"
client.Source = [==[
local player = game.Players.LocalPlayer
if game.PlaceId ~= 0 or not game:GetService("RunService"):IsStudio() or player.UserId >= 0 then return end
local camp = workspace:WaitForChild("Strawn")
local channel = game.ReplicatedStorage:WaitForChild("RoadRepairCheck")
local mailbox = game.ReplicatedStorage:WaitForChild("DepotCheckpoint")
local gui = player:WaitForChild("PlayerGui"):WaitForChild("Checkpoints")
local ledger = game.ReplicatedStorage:WaitForChild("CampLedger")
local visible, using = {}, false
local prompts = game:GetService("ProximityPromptService")
prompts.PromptShown:Connect(function(key)
	visible[key] = true
end)
prompts.PromptHidden:Connect(function(key)
	visible[key] = nil
end)
mailbox.OnClientEvent:Connect(function(message, code, editable, _, cloud)
	task.wait(0.1)
	local field = gui:FindFirstChildWhichIsA("TextBox", true)
	if cloud or not gui.Enabled or (code and (not field or not field.Visible or field.Text ~= code)) then
		channel:FireServer("error", "Mailbox did not show the local checkpoint")
		return
	end
	if code then
		field:ReleaseFocus()
		channel:FireServer(if editable then "load" else "save", field.Text)
	elseif message == "Camp restored" then
		channel:FireServer("restored")
	elseif message == "Only the host can manage checkpoints" then
		channel:FireServer("denied")
	else
		channel:FireServer("error", message)
	end
end)
channel.OnClientEvent:Connect(function(name, value)
	if name == "observe" then
		-- Watch the actual rendered floor on both machines. The replicated
		-- truck itself starts parked, so server positions cannot prove motion.
		local far, middle = 0, false
		local limit = os.clock() + 35
		repeat
			task.wait(0.05)
			for _, truck in game:GetService("CollectionService"):GetTagged("BypassTraffic") do
				local count = truck:GetAttribute("BypassCount")
				local goal = count and truck:GetAttribute("BypassPath" .. count)
				local offset = truck:GetAttribute("BypassFloor")
				local floor = truck:FindFirstChild("FloorPanel")
				if not (floor and goal and offset) then continue end
				local dist = (floor.Position - (goal * offset).Position).Magnitude
				far = math.max(far, dist)
				if dist > 8 and dist < 25 then middle = true end
				if dist < 0.2 and far > 30 and middle and ledger:GetAttribute("delay1") == 0
					and not ledger:GetAttribute("stormMarker") and truck:GetAttribute("CrewNames") == "Freight driver" then
					channel:FireServer("arrived", {floor.Position, math.floor(far)})
					return
				end
			end
		until os.clock() > limit
		channel:FireServer("error", player.Name .. " approach missing, far " .. tostring(far))
		return
	end
	if name == "apply" then
		mailbox:FireServer(value)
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
channel:FireServer("ready")
]==]
local report = Instance.new("RemoteEvent")
report.Name = client.Name
report.Parent = game.ReplicatedStorage
client.Parent = game.StarterPlayer.StarterPlayerScripts
local server = Instance.new("Script")
server.Name = "LocalRoadRepair"
server.Source = [==[
local studio = game:GetService("StudioTestService")
local players = game.Players
local channel = game.ReplicatedStorage.RoadRepairCheck
local replies, failure = {}, nil
channel.OnServerEvent:Connect(function(p, kind, value)
	if kind == "error" then failure = value end
	replies[p] = { kind = kind, value = value }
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
		if #crew ~= 2 then return false end
		for _, p in crew do
			if not replies[p] or replies[p].kind ~= "ready" then return false end
		end
		return true
	end, "Two local clients did not load")
	local camp = workspace.Strawn
	local ledger = game.ReplicatedStorage.CampLedger
	local function get(k) return ledger:GetAttribute(k) end
	local crew = players:GetPlayers()
	local host, guest
	for _, p in crew do
		use(p, "Save camp")
		waitFor(12, function() return replies[p] end, "Host identification")
		if replies[p].kind == "save" then host = p elseif replies[p].kind == "denied" then guest = p end
	end
	assert(host and guest, "Expected one host")
	-- Seed only inventory and route access through the production mailbox.
	local modules = game.ServerScriptService.Strawn
	local economy = require(modules.Enterprise)(require(modules.Pacts))
	local round = require(modules.Round)
	local town = economy.new()
	economy.clear(town, 6)
	town.goods = 1
	local codec = economy.codec(town, round)
	local state = round.new()
	state.wave = 1
	local seed = codec.save(state)
	assert(codec.load(seed), "Freight seed rejected")
	use(host, "Restore camp")
	waitFor(12, function() return replies[host] and replies[host].kind == "load" end, "No restore field")
	replies[host], replies[guest] = nil, nil
	channel:FireClient(host, "apply", seed)
	waitFor(12, function()
		return replies[host] and replies[host].kind == "restored" and replies[guest]
			and replies[guest].kind == "restored" and get("goods") == 1
	end, "Both clients must restore")
	waitFor(6, function() return get("delay1") == 20 end, "Day two storm")
	local survey = game:GetService("HttpService"):JSONDecode(game.ReplicatedStorage.CountySurvey.Value)
	local x, z = require(modules.TruckFreight).zone(survey.districts, 1)
	-- Bring the buyer area into the streaming radius, leaving both lanes clear.
	localOnly()
	for i, p in crew do
		p.Character.PrimaryPart.Anchored = true
		p.Character:PivotTo(CFrame.new(x + i * 3, 90, z))
	end
	waitFor(55, function() return get("stormStep") == 1 and get("stormMarker") end, "Last Exit marker")
	local first = get("stormMarker")
	use(host, "Storm marker")
	waitFor(15, function() return get("stormStep") == 2 and get("stormMarker") ~= first end, "First player marking")
	local signal = get("stormMarker")
	assert((signal - first).Magnitude > 45 and get("delay1") == 20, "Premature shortcut")
	channel:FireAllClients("observe")
	use(guest, "Bypass signal")
	waitFor(16, function() return get("delay1") == 0 and not get("stormMarker") end, "Second player repair")
	waitFor(24, function()
		for _, p in crew do
			if not replies[p] or replies[p].kind ~= "arrived" then return false end
		end
		return true
	end, "Both players must see moving freight")
	local a, b = replies[host].value, replies[guest].value
	assert((a[1] - b[1]).Magnitude < 0.2, "Mismatched unloading positions")
	return string.format("Last Exit, marker %.0f %.0f, second player repaired, delay 20 to 0, arrival %d/%d studs, %.2f apart",
		first.X, first.Z, a[2], b[2], (a[1] - b[1]).Magnitude)
end)
studio:EndTest(game:GetService("HttpService"):JSONEncode({ ok = ok, result = tostring(result) }))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "LocalRoadRepair")
end)
server:Destroy()
client:Destroy()
report:Destroy()
assert(ok, tostring(result))
return result
