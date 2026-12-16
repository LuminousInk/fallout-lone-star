-- Run in the Studio Edit command bar on an unpublished disposable candidate.
local run = game:GetService("RunService")
assert(game.PlaceId == 0 and run:IsStudio() and not run:IsRunning(), "Local Studio Edit mode only")
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "ShopChangeCheck"
client.Source = [==[
local player = game.Players.LocalPlayer
if game.PlaceId ~= 0 or not game:GetService("RunService"):IsStudio() or player.UserId >= 0 then return end
local camp = workspace:WaitForChild("Strawn")
local channel = game.ReplicatedStorage:WaitForChild("ShopChangeCheck")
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
		-- Simulate dismissing the copy panel before targeting the adjacent
		-- restore prompt. This test exercises prices, not the Close button.
		if not editable then gui.Enabled = false end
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
	if name == "repair" then
		ledger:FireServer("callAid", 6, ledger:GetAttribute("freightRevision"), ledger:GetAttribute("hull"))
		return
	elseif name == "quote" then
		local deadline = os.clock() + 6
		repeat
			task.wait(0.1)
			if ledger:GetAttribute("goodsPrice1") == value and ledger:GetAttribute("goodsLeft1") == 2 then
				channel:FireServer("quote", value)
				return
			end
		until os.clock() >= deadline
		channel:FireServer("error", "Stale client quote " .. tostring(value))
		return
	end
	if name == "apply" then
		mailbox:FireServer(value)
		return
	end
	repeat task.wait(0.1) until not using
	local limit = os.clock() + 8
	local last = "out of range"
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
				last = if visible[key] then "shown" else "hidden"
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
	channel:FireServer("error", "No usable prompt for " .. name .. " / " .. last .. " / " .. tostring(player.Character:GetPivot().Position))
end)
repeat task.wait(0.2) until camp:GetAttribute("Ready") and player.Character and player.Character.PrimaryPart
channel:FireServer("ready")
]==]
local report = Instance.new("RemoteEvent")
report.Name = client.Name
report.Parent = game.ReplicatedStorage
client.Parent = game.StarterPlayer.StarterPlayerScripts
local server = Instance.new("Script")
server.Name = "LocalShopChange"
server.Source = [==[
local studio = game:GetService("StudioTestService")
local players = game.Players
local channel = game.ReplicatedStorage.ShopChangeCheck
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
	local state = round.new()
	town.goods, town.caps, state.hull = 2, 12, 90
	assert(economy.relations(town, state, 6, true))
	assert(economy.relations(town, state, 6, true))
	local codec = economy.codec(town, round)
	local seed = codec.save(state)
	assert(codec.load(seed), "Freight seed rejected")
	use(host, "Restore camp")
	waitFor(12, function() return replies[host] and replies[host].kind == "load" end, "No restore field")
	replies[host], replies[guest] = nil, nil
	channel:FireClient(host, "apply", seed)
	waitFor(12, function()
		return replies[host] and replies[host].kind == "restored" and replies[guest]
			and replies[guest].kind == "restored" and get("trust6") == 3
	end, "Both clients must restore")
	local function quotes(price)
		replies[host], replies[guest] = nil, nil
		channel:FireAllClients("quote", price)
		waitFor(8, function()
			for _, p in crew do
				if not replies[p] or replies[p].kind ~= "quote" or replies[p].value ~= price then return false end
			end
			return true
		end, "Both clients must see quote " .. price)
	end
	quotes(3)
	localOnly()
	guest.Character:PivotTo(CFrame.new(-39, 11, 74))
	-- Bring Last Exit into streaming range before finding its shoulder counter.
	host.Character:PivotTo(CFrame.new(1560, 20, 1362))
	waitFor(40, function() return get("counter1") ~= nil end, "Last Exit counter")
	local counter = assert(camp:FindFirstChild("Freight counter 1", true), "Missing counter")
	local key = assert(counter:FindFirstChildWhichIsA("ProximityPrompt", true))
	local point = key.Parent.Position
	local approach = counter:GetPivot() * Vector3.new(0, 3, -5)
	host.Character:PivotTo(CFrame.lookAt(approach, point))
	local old, new = "Trust price / 3 Caps", "Buy / 4 Caps"
	assert(key.ActionText == old and get("caps") == 12 and get("ammo") == 0, "Initial discount")
	local holds, triggers, changedDuringHold = 0, 0, false
	local began = key.PromptButtonHoldBegan:Connect(function(player)
		if player ~= host then return end
		holds += 1
		if holds == 1 then channel:FireClient(guest, "repair") end
	end)
	local fired = key.Triggered:Connect(function(player)
		if player == host then triggers += 1 end
	end)
	local changed = key:GetPropertyChangedSignal("ActionText"):Connect(function()
		if key.ActionText == new and holds == 1 and triggers == 0 then changedDuringHold = true end
	end)
	channel:FireClient(host, old)
	waitFor(12, function() return triggers == 1 end, "Original hold")
	task.wait(0.4)
	assert(changedDuringHold and get("trust6") == 1 and get("hull") == 100, "Repair did not reprice mid-hold")
	assert(get("caps") == 12 and get("goodsLeft1") == 2 and get("ammo") == 0, "Charged stale hold")
	quotes(4)
	channel:FireClient(host, new)
	waitFor(12, function() return triggers == 2 and get("goodsLeft1") == 1 end, "Fresh hold")
	began:Disconnect()
	fired:Disconnect()
	changed:Disconnect()
	assert(holds == 2 and get("caps") == 8 and get("ammo") == 6, "Incorrect fresh payment")
	return "Both clients 3 to 4 Caps / repair mid-hold / old hold free / fresh hold paid 4 for 6 ammo"
end)
studio:EndTest(game:GetService("HttpService"):JSONEncode({ ok = ok, result = tostring(result) }))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "LocalShopChange")
end)
server:Destroy()
client:Destroy()
report:Destroy()
assert(ok, tostring(result))
return result
