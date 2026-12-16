-- Run in the Studio Edit command bar on an unpublished disposable candidate.
local run = game:GetService("RunService")
assert(game.PlaceId == 0 and run:IsStudio() and not run:IsRunning(), "Local Studio Edit mode only")
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "PerdidoReturnCheck"
client.Source = [==[
local player = game.Players.LocalPlayer
if game.PlaceId ~= 0 or not game:GetService("RunService"):IsStudio() or player.UserId >= 0 then return end
local camp = workspace:WaitForChild("Strawn")
local channel = game.ReplicatedStorage:WaitForChild("PerdidoReturnCheck")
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
	if name == "inspect" then
		local plan = value
		local expected = if plan == 1 then "1 LESS SCRAP" else "+2 WITH REACTOR"
		local roles = if plan == 1 then {"Sorter","Loader"} else {"Tank operator"}
		local limit = os.clock()+26
		local issue = "missing deployment"
		repeat
			task.wait(.15)
			local group = camp:FindFirstChild("Perdido shift",true)
			if not group or #group:GetChildren() ~= 4 then continue end
			local chapter = group.Parent:FindFirstChild("Chapter name")
			local label = chapter and chapter:FindFirstChildWhichIsA("TextLabel",true)
			if not label or not label.Text:find(expected,1,true) then issue="chapter sign" continue end
			if ledger:GetAttribute("perdidoPlan") ~= plan or ledger:GetAttribute("shiftCost") ~= plan then issue="shift quote" continue end
			local ok=true
			for _,role in roles do
				local hand = group:FindFirstChild(role)
				if not hand or not hand:FindFirstChild("UpperTorso") or not hand:HasTag("DistrictStaff")
					or hand:GetAttribute("DistrictRole")~=role or hand:GetAttribute("DistrictFaction")~=5 then
					issue,ok=role,false
					break
				end
			end
			if ok then
				local pos=group[roles[1]].UpperTorso.Position
				workspace.CurrentCamera.CameraType=Enum.CameraType.Scriptable
				workspace.CurrentCamera.CFrame=CFrame.lookAt(pos+Vector3.new(0,5,10),pos)
				channel:FireServer("observed",expected)
				return
			end
		until os.clock()>limit
		channel:FireServer("error","Perdido "..plan.." missing "..issue)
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
server.Name = "LocalPerdidoReturn"
server.Source = [==[
local studio = game:GetService("StudioTestService")
local players = game.Players
local channel = game.ReplicatedStorage.PerdidoReturnCheck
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
	local site = game:GetService("HttpService"):JSONDecode(game.ReplicatedStorage.CountySurvey.Value).districts[5]
	localOnly()
	guest.Character.PrimaryPart.Anchored = true
	guest.Character:PivotTo(CFrame.new(site.x+24,90,site.z-25))
	local log={}
	for plan=1,2 do
		local town=economy.new()
		economy.clear(town,5)
		assert(economy.allocatePerdido(town,plan),"Invalid routing")
		local codec=economy.codec(town,round)
		local state=round.new()
		state.scrap=6
		local code=codec.save(state)
		assert(codec.load(code),"Invalid seed")
		use(host,"Restore camp")
		waitFor(12,function() return replies[host] and replies[host].kind == "load" end,"Restore field")
		replies[host],replies[guest]=nil,nil
		channel:FireClient(host,"apply",code)
		waitFor(12,function()
			return replies[host] and replies[host].kind=="restored" and replies[guest] and replies[guest].kind=="restored"
		end,"Both clients restored")
		local group
		waitFor(65,function()
			group=camp:FindFirstChild("Perdido shift",true)
			return group and group:FindFirstChild(if plan==1 then "Sorter" else "Tank operator")
		end,"Perdido failed to stream")
		for _,asset in group:GetChildren() do
			local at=asset:GetPivot().Position
			assert(at.X>site.x+10 and at.Z<site.z-22,"Crew on approach")
			for _,p in asset:GetDescendants() do
				if p:IsA("BasePart") then assert(not p.CanCollide and not p.CanTouch and not p.CanQuery,"Blocking "..asset.Name) end
			end
		end
		local first=group[if plan==1 then "Sorter" else "Tank operator"]
		guest.Character:PivotTo(first:GetPivot()+Vector3.new(0,4,9))
		replies[guest]=nil
		channel:FireClient(guest,"inspect",plan)
		waitFor(32,function() return replies[guest] and replies[guest].kind=="observed" end,"Guest check")
		assert(get("shiftCost")==plan and get("perdidoPlan")==plan,"Server quote")
		use(host,"Save camp")
		waitFor(12,function() return replies[host] and replies[host].kind=="save" end,"Snapshot")
		-- Run identical breaches against a copy of the actual restored camp.
		-- Never inject damage or purchases into the live session.
		local copy=assert(codec.load(replies[host].value),"Invalid snapshot")
		local t=copy.town
		assert(t.perdidoPlan==plan and economy.work(t,copy,"refine",1) and copy.scrap==6-plan,"Shift charge")
		assert(round.begin(copy,2),"Preview start")
		local raw=round.damage(copy,nil,"South")
		local hit=economy.damage(t,raw)
		round.resolve(copy,true,nil,hit)
		assert(copy.hull==100-(18-plan),"Breach consequence")
		t.caps=48
		assert(economy.work(t,copy,"reactor") and t.caps==0,"Reactor price")
		local powered=economy.damage(t,raw)
		assert(powered==(if plan==1 then 15 else 13),"Powered breach")
		table.insert(log,string.format("%s / cost %d / copied breach %d powered %d",replies[guest].value,plan,hit,powered))
	end
	return table.concat(log," -> ")
end)
studio:EndTest(game:GetService("HttpService"):JSONEncode({ ok = ok, result = tostring(result) }))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "LocalPerdidoReturn")
end)
server:Destroy()
client:Destroy()
report:Destroy()
assert(ok, tostring(result))
return result
