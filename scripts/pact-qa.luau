-- Run in the Studio Edit command bar on an unpublished disposable candidate.
local run = game:GetService("RunService")
assert(game.PlaceId == 0 and run:IsStudio() and not run:IsRunning(), "Local Studio Edit mode only")
assert(not game.ReplicatedStorage:FindFirstChild("PactCheck"), "Pact test already installed")
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "PactCheck"
client.Source = [==[
local player = game.Players.LocalPlayer
if game.PlaceId ~= 0 or not game:GetService("RunService"):IsStudio() or player.UserId >= 0 then
	return
end
local camp = workspace:WaitForChild("Strawn")
local channel = game.ReplicatedStorage:WaitForChild("PactCheck")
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
		channel:FireServer("restored")
	elseif message == "Only the host can manage checkpoints" then
		channel:FireServer("denied")
	else
		channel:FireServer("error", message)
	end
end)
local ledger = game.ReplicatedStorage:WaitForChild("CampLedger")
ledger.OnClientEvent:Connect(function(message)
	if type(message) == "string" and message:match("^Locked by ") then
		channel:FireServer("locked", message)
	end
end)
local function visiblePact(expected)
	for field, value in expected.fields do
		if ledger:GetAttribute(field) ~= value then
			return false
		end
	end
	local team = camp:FindFirstChild("Workforce")
	if not team then
		return false
	end
	local watch, robots = {}, 0
	for _, item in team:GetDescendants() do
		if item:HasTag("AlliedWatch") then
			local i = item:GetAttribute("WatchFaction")
			if not i or watch[i] or not item:GetAttribute("WatchName") then
				return false
			end
			watch[i] = true
		elseif item:HasTag("FactoryDrone") then
			robots += 1
		end
	end
	for i, name in { [4] = "Wattz", [7] = "Sinkhole" } do
		local enabled = expected.order == i or expected.order == 47
		if (watch[i] == true) ~= enabled or (team:FindFirstChild(name) ~= nil) ~= enabled then
			return false
		end
	end
	return robots == expected.fields.robots
end
channel.OnClientEvent:Connect(function(name, action, index)
	if name == "request" then
		if action == "waterRun" then
			ledger:FireServer(action, index, ledger:GetAttribute("freightRevision"))
		else
			ledger:FireServer(action, index)
		end
		return
	elseif name == "inspect" then
		local limit = os.clock() + 10
		repeat
			if visiblePact(index) then
				channel:FireServer(action)
				return
			end
			task.wait(0.1)
		until os.clock() >= limit
		channel:FireServer("error", "Pact mismatch on " .. player.Name .. " during " .. action)
		return
	elseif name == "apply" then
		mailbox:FireServer(action)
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
server.Name = "LocalPactHandoff"
server.Source = [==[
local studio = game:GetService("StudioTestService")
local players = game.Players
local channel = game.ReplicatedStorage.PactCheck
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
		if #crew ~= 2 then
			return false
		end
		for _, p in crew do
			if not replies[p] or replies[p].kind ~= "ready" then
				return false
			end
		end
		return true
	end, "Two local clients did not load")
	local camp = workspace.Strawn
	local function scrap()
		return camp:GetAttribute("scrap")
	end
	assert(scrap() == 0, "Expected a fresh server")
	local crew = players:GetPlayers()
	local host, guest
	for _, p in crew do
		use(p, "Save camp")
		waitFor(12, function()
			return replies[p]
		end, "No initial save response")
		if replies[p].kind == "save" then
			host = p
		elseif replies[p].kind == "denied" then
			guest = p
		end
	end
	assert(host and guest, "Expected one authorized host")
	local modules = game.ServerScriptService.Strawn
	local pacts = require(modules.Pacts)
	local economy = require(modules.Enterprise)(pacts)
	local round = require(modules.Round)
	local town, state = economy.new(), round.new()
	economy.clear(town, 4)
	economy.clear(town, 7)
	for _ = 1, 3 do
		state.wave += 1
		economy.victory(town, state)
	end
	state.scrap = 7
	local codec = economy.codec(town, round)
	local seed = codec.save(state)
	local verified = assert(codec.load(seed), "Seed rejected by shipped codec")
	assert(verified.town.xp == 7 and verified.wave == 3 and verified.town.allies == 0, "Invalid pact seed")
	local function restore(snapshot)
		use(host, "Restore camp")
		waitFor(12, function()
			return replies[host] and replies[host].kind == "load"
		end, "Restore box")
		replies[host], replies[guest] = nil, nil
		channel:FireClient(host, "apply", snapshot or seed)
		waitFor(10, function()
			for _, p in crew do
				if not replies[p] then
					return false
				end
				assert(replies[p].kind == "restored", "Restore rejected")
			end
			return true
		end, "Both clients must receive restore")
	end
	local ledger = game.ReplicatedStorage.CampLedger
	local sites = require(game.ServerScriptService.Strawn.BuildSites)
	local ground = require(game.ServerScriptService.Strawn.Ground)
	local desk
	for _, p in camp:GetDescendants() do
		if p:IsA("ProximityPrompt") and p.ObjectText == "Camp ledger" then
			desk = p.Parent.Position
		end
	end
	assert(desk, "Missing camp desk")
	local function stand(p, point)
		p.Character.PrimaryPart.Anchored = true
		p.Character:PivotTo(CFrame.new(point))
	end
	local function atDesk()
		stand(host, desk + Vector3.new(4, 2, -3))
		stand(guest, desk + Vector3.new(-4, 2, -3))
	end
	atDesk()
	local function selectSite(order)
		for _, i in order do
			local frame, size = sites.sample(ground, i)
			if not ledger:GetAttribute("occupied" .. i) and frame and sites.clear(frame, size, i) then
				return i
			end
		end
		error("No clear plot among " .. table.concat(order, ","))
	end
	local function request(p, action, index, check)
		task.wait(0.35)
		channel:FireClient(p, "request", action, index)
		waitFor(6, check, action .. " at " .. tostring(index))
	end
	local function get(field)
		return ledger:GetAttribute(field)
	end
	local function inspect(phase, order)
		local fields = {
			allies = order,
			ballot = 0,
			votes = 0,
			needed = 2,
			buyout = order == 47,
			robots = if order == 4 or order == 47 then 1 else 0,
			saleBonus = ({ [0] = 0, [4] = 10, [7] = 25, [47] = 35 })[order],
			armorBonus = ({ [0] = 0, [4] = 10, [7] = 8, [47] = 18 })[order],
			auto2_3 = get("auto2_3"),
			manual2_3 = get("manual2_3"),
		}
		for field, value in fields do
			assert(get(field) == value, phase .. " / " .. field)
		end
		for _, p in crew do
			replies[p] = nil
			channel:FireClient(p, "inspect", phase, { fields = fields, order = order })
		end
		waitFor(12, function()
			for _, p in crew do
				if not replies[p] or replies[p].kind ~= phase then
					return false
				end
			end
			return true
		end, "Pact replication / " .. phase)
	end
	local function ratify(proposer, second, faction, order)
		local before = get("allies")
		request(proposer, "propose", faction, function()
			return get("ballot") == faction and get("votes") == 1
		end)
		assert(get("allies") == before and get("needed") == 2, "Single vote signed pact")
		request(second, "vote", faction, function()
			return get("ballot") == 0 and get("allies") == order
		end)
	end
	restore(nil)
	atDesk()
	inspect("initial", 0)
	ratify(guest, host, 7, 7)
	inspect("sinkholeFirst", 7)
	replies[host] = nil
	request(host, "propose", 4, function()
		return replies[host] and replies[host].kind == "locked"
	end)
	assert(
		replies[host].value == "Locked by " .. pacts.list[7].name and get("allies") == 7 and get("ballot") == 0,
		"Reverse order admitted Wattz"
	)
	restore(nil)
	atDesk()
	inspect("reset", 0)
	ratify(host, guest, 4, 4)
	inspect("wattzFirst", 4)
	assert(get("pactBlock1") and get("pactNote7"):find("+50% water sales", 1, true), "Missing rival or buyout preview")
	local standard = get("auto2_3")
	ratify(guest, host, 7, 47)
	inspect("buyout", 47)
	local contract = get("auto2_3")
	assert(contract > standard, "No new water price")
	-- This camp has no special orders, fleet upgrades or flat district premiums.
	-- The same route factor multiplies goods and water before rounding down.
	for _, prefix in { "auto", "manual" } do
		for i = 2, 3 do
			local goods, water = get(prefix .. "1_" .. i), get(prefix .. "2_" .. i)
			local rate = 0.65 * 1.5
			assert(water >= math.floor(goods * rate) and water < (goods + 1) * rate, "Missing water multiplier")
		end
	end
	use(host, "Save camp")
	waitFor(12, function()
		return replies[host] and replies[host].kind == "save"
	end, "Save pact")
	local snapshot = replies[host].value
	assert(codec.load(snapshot).town.allies == 47, "Signing order missing from save")
	restore(nil)
	atDesk()
	inspect("cleared", 0)
	restore(snapshot)
	atDesk()
	inspect("restored", 47)
	assert(get("auto2_3") == contract, "Water quote changed on reload")
	local site = selectSite({ 10, 9, 6, 7, 8 })
	request(host, "water", site, function()
		return get("water") == 6
	end)
	request(guest, "waterRun", 3, function()
		return get("freight") == 3
	end)
	assert(
		get("eta") > 0 and get("cargo") == 2 and get("payout") == contract and scrap() == 3,
		"Water dispatch disagreed with advertised rate or cost"
	)
	return "Two clients / reverse blocked / Wattz then Sinkhole / watch posts and robot restored / water booked at "
		.. contract
		.. " Caps (was "
		.. standard
		.. ")"
end)
studio:EndTest(game:GetService("HttpService"):JSONEncode({ ok = ok, result = tostring(result) }))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "LocalPactHandoff")
end)
server:Destroy()
client:Destroy()
report:Destroy()
assert(ok, tostring(result))
return result
