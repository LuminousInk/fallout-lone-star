-- Run in the Studio Edit command bar on an unpublished disposable candidate.
local run = game:GetService("RunService")
assert(game.PlaceId == 0 and run:IsStudio() and not run:IsRunning(), "Local Studio Edit mode only")
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "WattzReturnCheck"
client.Source = [==[
local player = game.Players.LocalPlayer
if game.PlaceId ~= 0 or not game:GetService("RunService"):IsStudio() or player.UserId >= 0 then return end
local camp = workspace:WaitForChild("Strawn")
local channel = game.ReplicatedStorage:WaitForChild("WattzReturnCheck")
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
channel.OnClientEvent:Connect(function(name, value)
	if name == "inspect" then
		local limit = os.clock()+22
		local expected = if value == 1 then "LINE ONLINE" else "PRIORITY   /   3"
		repeat
			task.wait(.2)
			local shift = camp:FindFirstChild("Dock shift",true)
			local zone = shift and shift.Parent
			if not zone or zone:GetAttribute("WattzPlan") ~= value then continue end
			local hand=shift:FindFirstChild("Dock operator")
			local torso=hand and hand:FindFirstChild("UpperTorso")
			local reader=zone:FindFirstChild("Freight reader")
			local label=reader and reader:FindFirstChildWhichIsA("TextLabel", true)
			local scale=zone:FindFirstChild("Freight scale")
			if not torso or not label or label.Text~=expected or not scale then continue end
			if not hand:HasTag("DistrictStaff") or hand:GetAttribute("DistrictFaction")~=4 then continue end
			if value==1 then
				if not shift:FindFirstChild("Line controls") or not shift:FindFirstChild("Line output") or shift:FindFirstChild("Priority 1") then continue end
			else
				if hand:GetAttribute("PriorityOrders")~=3 or shift:FindFirstChild("Line output") then continue end
				if not (shift:FindFirstChild("Priority 1") and shift:FindFirstChild("Priority 2") and shift:FindFirstChild("Priority 3")) then continue end
				local gap=(shift["Priority 3"]:GetPivot().Position-scale.Position).Magnitude
				if gap>0.6 then continue end
			end
			local cam=workspace.CurrentCamera
			cam.CameraType=Enum.CameraType.Scriptable
			local eye=torso.Position+Vector3.new(0,3,10)
			cam.CFrame=CFrame.lookAt(eye,torso.Position)
			cam.Focus=CFrame.new(torso.Position)
			local params=RaycastParams.new()
			params.FilterType=Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances={hand,player.Character}
			params.RespectCanCollide=true
			local _,visible=cam:WorldToViewportPoint(torso.Position)
			if not visible or workspace:Raycast(eye,torso.Position-eye,params) then continue end
			local human=player.Character.Humanoid
			-- Enter via Dock 03's ramp, then turn on the apron toward the scale.
			local target=scale.Position+Vector3.new(-14,2.6,0)
			local run=game:GetService("RunService")
			local root=player.Character.PrimaryPart
			local untilTime=os.clock()+10
			run:BindToRenderStep("WalkDock", Enum.RenderPriority.Last.Value, function()
				local delta=target-root.Position
				human:Move(Vector3.new(delta.X,0,delta.Z),false)
			end)
			repeat task.wait(.1) until (root.Position-target).Magnitude<2.5 or os.clock()>untilTime
			if (root.Position-target).Magnitude<2.5 then
				target=scale.Position+Vector3.new(-5.4,2.6,0)
				repeat task.wait(.1) until (root.Position-target).Magnitude<2.5 or os.clock()>untilTime
			else
				channel:FireServer("error","Dock ramp unreachable "..tostring(root.Position-target))
			end
			run:UnbindFromRenderStep("WalkDock")
			human:Move(Vector3.zero,false)
			local d=(root.Position-target).Magnitude
			local hit=workspace:Raycast(root.Position,target-root.Position,params)
			local why=if d<2.5 then "" else " offset "..tostring(root.Position-target).." hit "..(if hit then hit.Instance:GetFullName() else "clear")
			channel:FireServer(if d<2.5 then "seen" else "error", expected.." approach gap "..string.format("%.1f",d)..why)
			return
		until os.clock()>limit
		channel:FireServer("error","Missing client operator, queue or sign: "..expected)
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
server.Name = "LocalWattzReturn"
server.Source = [==[
local studio = game:GetService("StudioTestService")
local players = game.Players
local channel = game.ReplicatedStorage.WattzReturnCheck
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
		if #crew ~= 1 then return false end
		for _, p in crew do
			if not replies[p] or replies[p].kind ~= "ready" then return false end
		end
		return true
	end, "Solo client did not load")
	local camp = workspace.Strawn
	local p=players:GetPlayers()[1]
	local m=game.ServerScriptService.Strawn
	local economy=require(m.Enterprise)(require(m.Pacts))
	local round=require(m.Round)
	local site=game:GetService("HttpService"):JSONDecode(game.ReplicatedStorage.CountySurvey.Value).districts[3]
	local log={}
	for plan=1,2 do
		local town=economy.new()
		economy.clear(town,4)
		assert(economy.allocateWattz(town,plan),"Invalid choice")
		local codec=economy.codec(town,round)
		local seed=codec.save(round.new())
		assert(codec.load(seed),"Invalid save")
		use(p,"Restore camp")
		waitFor(15,function() return replies[p] and replies[p].kind=="load" end,"Restore prompt")
		channel:FireClient(p,"apply",seed)
		waitFor(12,function() return replies[p] and replies[p].kind=="restored" end,"Restore failed")
		localOnly()
		p.Character:PivotTo(CFrame.new(site.x+135,100,site.z-8))
		local scale
		waitFor(75,function()
			local shift=camp:FindFirstChild("Dock shift",true)
			local zone=shift and shift.Parent
			if zone and zone:GetAttribute("WattzPlan")==plan then
				scale=zone:FindFirstChild("Freight scale")
				return scale and scale.CanCollide
			end
		end,"Loading Dock 03 plan "..plan)
		p.Character:PivotTo(CFrame.new(scale.Position+Vector3.new(-14,4,32)))
		p.Character.PrimaryPart.Anchored=false
		channel:FireClient(p,"inspect",plan)
		waitFor(32,function() return replies[p] and replies[p].kind=="seen" end,"Client inspection")
		table.insert(log,replies[p].value)
	end
	return table.concat(log," / ")
end)
studio:EndTest(game:GetService("HttpService"):JSONEncode({ ok = ok, result = tostring(result) }))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(1, "LocalWattzReturn")
end)
server:Destroy()
client:Destroy()
report:Destroy()
assert(ok, tostring(result))
return result
