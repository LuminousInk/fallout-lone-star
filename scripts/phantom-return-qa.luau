-- Run in the Studio Edit command bar on an unpublished disposable candidate.
local run = game:GetService("RunService")
assert(game.PlaceId == 0 and run:IsStudio() and not run:IsRunning(), "Local Studio Edit mode only")
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "PhantomReturnCheck"
client.Source = [==[
local player = game.Players.LocalPlayer
if game.PlaceId ~= 0 or not game:GetService("RunService"):IsStudio() or player.UserId >= 0 then return end
local camp = workspace:WaitForChild("Strawn")
local channel = game.ReplicatedStorage:WaitForChild("PhantomReturnCheck")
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
	if name == "crew" then
		local limit = os.clock() + 28
		local expected = if value == 1 then "Courier" else "Radio operator"
		repeat
			task.wait(0.2)
			for _, actor in game:GetService("CollectionService"):GetTagged("DistrictStaff") do
				if actor:GetAttribute("DistrictFaction") == 2 and actor:GetAttribute("DistrictRole") == expected
					and actor:IsDescendantOf(camp) and actor:FindFirstChild("UpperTorso") then
					local pos = actor.UpperTorso.Position
					workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
					workspace.CurrentCamera.CFrame = CFrame.lookAt(pos + Vector3.new(0,4,10), pos)
					channel:FireServer("seen", expected)
					return
				end
			end
		until os.clock() >= limit
		channel:FireServer("error", "Missing " .. expected)
		return
	elseif name == "read" then
		local depot = player.PlayerGui:WaitForChild("Depot")
		local banner = depot:WaitForChild("SiegeAlert")
		local first, limit = nil, os.clock() + 13
		repeat
			task.wait(0.1)
			local text = banner.Text
			if depot.Enabled and banner.Visible and banner.TextFits and text:find("WEST x",1,true)
				and text:find("SOUTH x",1,true) and text:find("EAST x",1,true) then
				local _, count = text:gsub("due %d+s","")
				if count == 3 then
					first = first or text
					if text ~= first then
						channel:FireServer("countdown", text)
						return
					end
				end
			end
		until os.clock() >= limit
		channel:FireServer("error", "No moving forecast on " .. player.Name .. ": " .. tostring(first) .. " / " .. banner.Text .. " visible="..tostring(banner.Visible).." fits="..tostring(banner.TextFits))
		return
	elseif name == "pump" then
		for _, p in camp:GetDescendants() do
			if p:IsA("ProximityPrompt") and p.Enabled and p.ObjectText:sub(1,7) == "Defense"
				and (p.Parent.Position-player.Character:GetPivot().Position).Magnitude < p.MaxActivationDistance then
				workspace.CurrentCamera.CFrame = CFrame.lookAt(p.Parent.Position + Vector3.new(0,5,8),p.Parent.Position)
				task.wait(.6)
				p:InputHoldBegin()
				task.wait(p.HoldDuration + 0.25)
				if p.Parent then p:InputHoldEnd() end
				return
			end
		end
		channel:FireServer("error", "Pump not in range")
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
server.Name = "LocalPhantomReturn"
server.Source = [==[
local studio = game:GetService("StudioTestService")
local players = game.Players
local channel = game.ReplicatedStorage.PhantomReturnCheck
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
	local modules = game.ServerScriptService.Strawn
	local economy = require(modules.Enterprise)(require(modules.Pacts))
	local round = require(modules.Round)
	local site = game:GetService("HttpService"):JSONDecode(game.ReplicatedStorage.CountySurvey.Value).districts[6]
	local previous
	for plan = 1,2 do
		local town = economy.new()
		economy.clear(town,2)
		town.phantomPlan = plan
		local codec = economy.codec(town, round)
		local seed = codec.save(round.new())
		assert(codec.load(seed), "Invalid Phantom checkpoint")
		use(host, "Restore camp")
		waitFor(12, function() return replies[host] and replies[host].kind == "load" end, "No restore field")
		replies[host], replies[guest] = nil, nil
		channel:FireClient(host, "apply", seed)
		waitFor(12, function()
			return replies[host] and replies[host].kind == "restored" and replies[guest]
				and replies[guest].kind == "restored" and get("phantomPlan") == plan
		end, "Both restores " .. plan)
		localOnly()
		guest.Character.PrimaryPart.Anchored = true
		guest.Character:PivotTo(CFrame.new(site.x+456,90,site.z-188))
		local post
		waitFor(55,function()
			post = camp:FindFirstChild("Band 4 crew", true)
			return post and post.Parent:GetAttribute("PhantomPlan") == plan
				and post.Parent:GetAttribute("FieldStep") == 3
		end,"Crew did not deploy")
		assert(not previous or not previous.Parent, "Old relay deployment survived")
		previous = post
		for _, name in (if plan == 1 then {"Caravan van","Courier","Freight","Parcel"} else {"Lookout","Radio operator","Warning patrol"}) do
			local actor = assert(post:FindFirstChild(name), "Missing " .. name)
			if name ~= "Lookout" then
				assert(actor:GetPivot().Position.X - site.x - actor:GetAttribute("Span").Magnitude / 2 > 454, "Blocked parts approach")
			end
			for _,part in actor:GetDescendants() do
				if part:IsA("BasePart") then assert(not part.CanCollide and not part.CanTouch, "Route obstruction " .. part.Name) end
			end
		end
		local pos = post:FindFirstChild(if plan==1 then "Courier" else "Radio operator"):GetPivot().Position
		guest.Character:PivotTo(CFrame.new(pos + Vector3.new(0,4,8)))
		replies[guest] = nil
		channel:FireClient(guest, "crew", plan)
		waitFor(32,function() return replies[guest] and replies[guest].kind=="seen" end,"Guest crew")
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = {workspace.Terrain}
	local floor = workspace:Raycast(Vector3.new(-13,400,73),Vector3.new(0,-512,0),params)
	host.Character:PivotTo(CFrame.new(floor.Position + Vector3.new(0,4,0)))
	replies[host], replies[guest] = nil,nil
	task.wait(1)
	channel:FireAllClients("read")
	channel:FireClient(host,"pump")
	waitFor(14,function() return camp:GetAttribute("remaining") == 4 end,"Wave one start")
	local start = os.clock()
	waitFor(17,function()
		return replies[host] and replies[guest] and replies[host].kind=="countdown" and replies[guest].kind=="countdown"
	end,"Both forecasts")
	waitFor(10,function()
		for _, side in {"West","South","East"} do
			if (camp:GetAttribute(side.."Active") or 0) > 0 then return true end
		end
	end,"No first deployment")
	local elapsed = os.clock()-start
	assert(elapsed >= 7.5, "Early deployment " .. elapsed)
	return string.format("Both Phantom crews / first active %.1fs / host %s / guest %s",elapsed,replies[host].value,replies[guest].value)
end)
studio:EndTest(game:GetService("HttpService"):JSONEncode({ ok = ok, result = tostring(result) }))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "LocalPhantomReturn")
end)
server:Destroy()
client:Destroy()
report:Destroy()
assert(ok, tostring(result))
return result
