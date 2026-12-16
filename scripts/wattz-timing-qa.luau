-- Run in the Studio Edit command bar on an unpublished disposable candidate.
local run = game:GetService("RunService")
assert(game.PlaceId == 0 and run:IsStudio() and not run:IsRunning(), "Local Studio Edit mode only")
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "WattzTimingCheck"
client.Source = [==[
local player = game.Players.LocalPlayer
if game.PlaceId ~= 0 or not game:GetService("RunService"):IsStudio() or player.UserId >= 0 then
	return
end
local camp = workspace:WaitForChild("Strawn")
local channel = game.ReplicatedStorage:WaitForChild("WattzTimingCheck")
local mailbox = game.ReplicatedStorage:WaitForChild("DepotCheckpoint")
local gui = player:WaitForChild("PlayerGui"):WaitForChild("Checkpoints")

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
		gui.Enabled = false
		channel:FireServer("restored")
	elseif message == "Only the host can manage checkpoints" then
		channel:FireServer("denied")
	else
		channel:FireServer("error", message)
	end
end)
local ledger = game.ReplicatedStorage:WaitForChild("CampLedger")
channel.OnClientEvent:Connect(function(name, value)
	if name == "refine" then
		ledger:FireServer("refine", 1)
		return
	elseif name == "dispatch" then
		local deadline = os.clock() + 5
		repeat
			task.wait(0.1)
			if ledger:GetAttribute("freightRevision") == value and ledger:GetAttribute("goods") == 1 then
				ledger:FireServer("dispatch", 2, value)
				return
			end
		until os.clock() >= deadline
		channel:FireServer("error", "No client Wattz quote")
		return
	end
	if name == "apply" then
		mailbox:FireServer(value)
		return
	end
	repeat
		task.wait(0.1)
	until not using
	local limit = os.clock() + 8
	repeat
		task.wait(0.2)
		for _, key in camp:GetDescendants() do
			if
				key:IsA("ProximityPrompt")
				and key.Enabled
				and (key.ActionText == name or key.ObjectText == name)
				and (player.Character:GetPivot().Position - key.Parent.Position).Magnitude
					<= key.MaxActivationDistance
			then
				local camera = workspace.CurrentCamera
				local point = key.Parent.Position
				camera.CameraType = Enum.CameraType.Scriptable
				camera.CFrame = CFrame.lookAt(point + Vector3.new(0, 5, 8), point)
				camera.Focus = CFrame.new(point)
				if not visible[key] then
					continue
				end
				using = true
				local fired = false
				local connection = key.Triggered:Connect(function()
					fired = true
				end)
				key:InputHoldBegin()
				local release = os.clock() + key.HoldDuration + 2
				repeat
					task.wait(0.1)
				until fired or not key.Enabled or os.clock() > release
				if key.Parent then
					key:InputHoldEnd()
				end
				connection:Disconnect()
				task.wait(0.3)
				using = false
				if fired or not key.Enabled then
					return
				end
			end
		end
	until os.clock() > limit
	channel:FireServer("error", "No usable prompt for " .. name)
end)
repeat
	task.wait(0.2)
until camp:GetAttribute("Ready") and player.Character and player.Character.PrimaryPart
channel:FireServer("ready")
]==]
local report = Instance.new("RemoteEvent")
report.Name = client.Name
report.Parent = game.ReplicatedStorage
client.Parent = game.StarterPlayer.StarterPlayerScripts
local server = Instance.new("Script")
server.Name = "LocalWattzTiming"
server.Source = [==[
local studio = game:GetService("StudioTestService")
local players = game.Players
local channel = game.ReplicatedStorage.WattzTimingCheck
local replies, failure = {}, nil
channel.OnServerEvent:Connect(function(p, kind, value)
	if kind == "error" then
		failure = value
	end
	replies[p] = { kind = kind, value = value }
end)
local function waitFor(seconds, test, reason)
	local limit = os.clock() + seconds
	repeat
		assert(not failure, tostring(failure))
		if test() then
			return
		end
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
		if #crew ~= 1 then
			return false
		end
		for _, p in crew do
			if not replies[p] or replies[p].kind ~= "ready" then
				return false
			end
		end
		return true
	end, "Solo client did not load")
	local camp = workspace.Strawn
	local p = players:GetPlayers()[1]
	local m = game.ServerScriptService.Strawn
	local economy = require(m.Enterprise)(require(m.Pacts))
	local round = require(m.Round)
	local ledger = game.ReplicatedStorage.CampLedger
	local function get(key)
		return ledger:GetAttribute(key)
	end
	local function restore(seed)
		use(p, "Restore camp")
		waitFor(15, function()
			return replies[p] and replies[p].kind == "load"
		end, "Restore prompt")
		channel:FireClient(p, "apply", seed)
		waitFor(12, function()
			return replies[p] and replies[p].kind == "restored"
		end, "Restore failed")
		localOnly()
	end
	local desk
	for _, key in camp:GetDescendants() do
		if key:IsA("ProximityPrompt") and key.ObjectText == "Camp ledger" then
			desk = key.Parent.Position
			break
		end
	end
	assert(desk, "Missing camp ledger")
	local log, prices, durations = {}, {}, {}
	for plan = 1, 2 do
		local town, state = economy.new(), round.new()
		state.scrap = 2
		economy.clear(town, 4)
		assert(economy.allocateWattz(town, plan), "Invalid choice")
		local codec = economy.codec(town, round)
		restore(codec.save(state))
		local orders = if plan == 2 then 3 else 0
		assert(get("wattzPlan") == plan and get("wattzOrders") == orders and get("caps") == 0, "Wrong initial terms")
		p.Character:PivotTo(CFrame.new(desk + Vector3.new(3, 2, -2)))
		task.wait(0.5)
		-- Capture the initial charge even when the first second rolls over during a poll.
		local start, ticks
		local connection = ledger:GetAttributeChangedSignal("shift"):Connect(function()
			if not start and get("shift") > 0 then
				start = os.clock()
				ticks = get("shift")
			end
		end)
		channel:FireClient(p, "refine")
		waitFor(7, function()
			return start ~= nil
		end, "No workshop charge")
		connection:Disconnect()
		assert(ticks == (if plan == 1 then 10 else 12) and ticks == get("shiftTime"), "Wrong timer " .. tostring(ticks))
		waitFor(32, function()
			return get("shift") == 0 and get("goods") == 1
		end, "Unfinished batch")
		durations[plan] = os.clock() - start
		assert(get("scrap") == 0 and get("ammo") == 3, "Wrong batch cost or output")
		local price = assert(get("auto1_2"), "Missing goods quote")
		channel:FireClient(p, "dispatch", get("freightRevision"))
		waitFor(8, function()
			return get("freight") == 2 and get("eta") > 0
		end, "No Wattz delivery")
		prices[plan] = price
		assert(get("goods") == 0 and get("caps") == 0 and get("wattzOrders") == orders, "Early delivery")
		use(p, "Save camp")
		waitFor(12, function()
			return replies[p] and replies[p].kind == "save"
		end, "Save in transit")
		local saved = assert(codec.load(replies[p].value), "Invalid caravan save")
		assert(saved.town.payout == price and saved.town.eta > 3, "Missing saved shipment")
		-- Only shorten travel. Keep the live departure's quote, ticket and trip length.
		codec.restore(state, saved)
		town.eta = 3
		restore(codec.save(state))
		assert(get("eta") <= 3 and get("caps") == 0, "Missing shortened trip")
		waitFor(10, function()
			return get("freight") == 0 and get("caps") == price
		end, "Caravan payout")
		task.wait(1.2)
		local left = if plan == 2 then 2 else 0
		assert(get("caps") == price and get("wattzOrders") == left, "Duplicate payout or wrong queue")
		table.insert(
			log,
			string.format(
				"Plan %d / %ds clock, %.2fs elapsed / %d Caps / %d orders left",
				plan,
				ticks,
				durations[plan],
				price,
				left
			)
		)
	end
	assert(prices[2] - prices[1] == 8, "Incorrect priority premium")
	assert(durations[1] < durations[2], "Timing inconclusive: " .. table.concat(log, " / "))
	return table.concat(log, " / ")
end)
studio:EndTest(game:GetService("HttpService"):JSONEncode({ ok = ok, result = tostring(result) }))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(1, "LocalWattzTiming")
end)
server:Destroy()
client:Destroy()
report:Destroy()
assert(ok, tostring(result))
return result
