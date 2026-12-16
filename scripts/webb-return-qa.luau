-- Run in the Studio Edit command bar on an unpublished disposable candidate.
local run = game:GetService("RunService")
assert(game.PlaceId == 0 and run:IsStudio() and not run:IsRunning(), "Local Studio Edit mode only")
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "WebbReturnCheck"
client.Source = [==[
local player = game.Players.LocalPlayer
if game.PlaceId ~= 0 or not game:GetService("RunService"):IsStudio() or player.UserId >= 0 then return end
local camp = workspace:WaitForChild("Strawn")
local channel = game.ReplicatedStorage:WaitForChild("WebbReturnCheck")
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
		local plan, waiting = value[1], value[2]
		local roles = if plan == 1 then {"Recorder examiner"} else {"Fleet mechanic"}
		for i=1,waiting do table.insert(roles,"Evacuee "..i) end
		local limit = os.clock()+28
		local issue = "no detail"
		repeat
			task.wait(0.2)
			local bay = camp:FindFirstChild("H3 detail", true)
			if not bay then continue end
			issue = "missing sign"
			local panel = bay.Parent:FindFirstChild("H3 dispatch")
			local label = panel and panel:FindFirstChildWhichIsA("TextLabel",true)
			local status = if plan == 2 then "REFIT 3" elseif waiting == 0 then "2 AT STRAWN" else waiting.." WAITING"
			if not label or not label.Text:find(status,1,true) then continue end
			issue = "ledger"
			if ledger:GetAttribute("webbPlan") ~= plan or ledger:GetAttribute("webbWaiting") ~= waiting
				or ledger:GetAttribute("kitCost") ~= (if plan == 2 then 14 else 24)
				or ledger:GetAttribute("population") ~= (if plan == 2 then 3 else 5-waiting) then continue end
			issue = "wrong equipment or stale crew"
			if #bay:GetChildren() ~= (if plan == 2 then 3 else 2+waiting) then continue end
			if plan == 1 and not bay:FindFirstChild("Test console") then continue end
			if plan == 2 and not (bay:FindFirstChild("Service van") and bay:FindFirstChild("Spare")) then continue end
			local staffed = true
			for _,role in roles do
				local model = bay:FindFirstChild(role)
				local torso = model and model:FindFirstChild("UpperTorso")
				if not torso or model:GetAttribute("DistrictRole") ~= role or not model:HasTag("DistrictStaff")
					or torso.Transparency == 1 or (torso.Position-player.Character:GetPivot().Position).Magnitude > 130 then
					staffed,issue = false,role
					break
				end
			end
			if staffed then
				channel:FireServer("observed",status)
				return
			end
		until os.clock() >= limit
		channel:FireServer("error","H3 "..plan.."/"..waiting..": "..issue)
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
server.Name = "LocalWebbReturn"
server.Source = [==[
local studio = game:GetService("StudioTestService")
local players = game.Players
local channel = game.ReplicatedStorage.WebbReturnCheck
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
	local function seed(plan, expanded)
		local town = economy.new()
		economy.clear(town, 1)
		if expanded then town.housing,town.water = 6,6 end
		assert(economy.allocateWebb(town,plan),"Webb plan rejected")
		local codec = economy.codec(town,round)
		local code = codec.save(round.new())
		assert(codec.load(code),"Seed invalid")
		return code
	end
	local site = game:GetService("HttpService"):JSONDecode(game.ReplicatedStorage.CountySurvey.Value).districts[4]
	localOnly()
	guest.Character.PrimaryPart.Anchored = true
	guest.Character:PivotTo(CFrame.new(site.x - 82,90,site.z + 61))
	local log = {}
	local function inspect(code, plan, waiting)
		use(host,"Restore camp")
		waitFor(12,function() return replies[host] and replies[host].kind == "load" end,"Restore field")
		replies[host], replies[guest] = nil,nil
		channel:FireClient(host,"apply",code)
		waitFor(12,function()
			return replies[host] and replies[host].kind == "restored" and replies[guest] and replies[guest].kind == "restored"
		end,"Both clients restored")
		waitFor(65,function() return camp:FindFirstChild("H3 detail",true) end,"H3 failed to stream")
		local floor = camp:FindFirstChild("H3 detail",true).Parent["Alert floor"]
		guest.Character:PivotTo(floor.CFrame * CFrame.new(20,floor.Size.Y/2 + 3,-4))
		replies[guest] = nil
		channel:FireClient(guest,"inspect",{plan,waiting})
		waitFor(32,function() return replies[guest] and replies[guest].kind == "observed" end,"Guest inspection")
		assert(get("webbPlan") == plan and get("webbWaiting") == waiting,"Server state")
		table.insert(log,replies[guest].value)
	end
	inspect(seed(1,false),1,2)
	use(host,"Save camp")
	waitFor(12,function() return replies[host] and replies[host].kind == "save" end,"Save field")
	local saved = replies[host].value
	local state = economy.codec(economy.new(),round).load(saved)
	assert(state and state.town.webbWaiting == 2,"Waiting evacuees lost")
	inspect(seed(1,true),1,0)
	inspect(seed(2,false),2,0)
	inspect(saved,1,2)
	return "Webb H3 / "..table.concat(log," -> ")
end)
studio:EndTest(game:GetService("HttpService"):JSONEncode({ ok = ok, result = tostring(result) }))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "LocalWebbReturn")
end)
server:Destroy()
client:Destroy()
report:Destroy()
assert(ok, tostring(result))
return result
