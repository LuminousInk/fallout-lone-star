-- Run in the Studio Edit command bar on an unpublished disposable candidate.
local run = game:GetService("RunService")
assert(game.PlaceId == 0 and run:IsStudio() and not run:IsRunning(), "Local Studio Edit mode only")
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "InterchangeReturnCheck"
client.Source = [==[
local player = game.Players.LocalPlayer
if game.PlaceId ~= 0 or not game:GetService("RunService"):IsStudio() or player.UserId >= 0 then return end
local camp = workspace:WaitForChild("Strawn")
local channel = game.ReplicatedStorage:WaitForChild("InterchangeReturnCheck")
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
	local ledger = game.ReplicatedStorage:WaitForChild("CampLedger")
	if name == "dispatch" then
		ledger:FireServer("dispatch",1,ledger:GetAttribute("freightRevision"))
		return
	elseif name == "inspect" then
		local role = if value == 1 then "Loader" else "Marshal"
		local other = if value == 1 then "Dispatcher" else "Tire hand"
		local limit = os.clock()+18
		repeat
			task.wait(.15)
			local group = camp:FindFirstChild("Loop crew",true)
			local actor = group and group:FindFirstChild(role)
			local torso = actor and actor:FindFirstChild("UpperTorso")
			if not torso or not group:FindFirstChild(other) or ledger:GetAttribute("loopPlan")~=value then continue end
			if not actor:HasTag("DistrictStaff") or actor:GetAttribute("DistrictFaction")~=6 then continue end
			local cam = workspace.CurrentCamera
			cam.CameraType = Enum.CameraType.Scriptable
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = {actor,player.Character}
			params.RespectCanCollide = true
			for _,offset in {Vector3.new(0,3,10),Vector3.new(-9,3,4),Vector3.new(8,3,4)} do
				local eye = torso.Position+offset
				cam.CFrame = CFrame.lookAt(eye,torso.Position)
				cam.Focus = CFrame.new(torso.Position)
				local _,visible = cam:WorldToViewportPoint(torso.Position)
				if visible and not workspace:Raycast(eye,torso.Position-eye,params) then
					channel:FireServer("seen",role)
					return
				end
			end
		until os.clock()>limit
		channel:FireServer("error","Cannot see "..role)
		return
	elseif name == "drive" then
		local h = player.Character.Humanoid
		local title = string.format("STOCK MAX %.3g",value)
		local limit = os.clock()+12
		local seat
		repeat
			task.wait(.1)
			local current = h.SeatPart
			local map = player.PlayerGui:FindFirstChild("CountyMap")
			if not current or not map or current.Name~="Cab" or current.MaxSpeed~=value then continue end
			for _,v in map:GetChildren() do
				if v:IsA("TextLabel") and v.Visible and v.Text:find(title,1,true) then
					seat=current
					break
				end
			end
		until seat or os.clock()>limit
		if not seat then
			channel:FireServer("error","No dashboard "..title.." / seat "..tostring(h.SeatPart))
			return
		end
		local camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Custom
		camera.CameraSubject = h
		local run = game:GetService("RunService")
		local start = seat.Position
		run:BindToRenderStep("InterchangeDrive",Enum.RenderPriority.Last.Value,function()
			seat.ThrottleFloat,seat.SteerFloat = .42,0
		end)
		limit = os.clock()+6
		repeat task.wait(.05) until seat.Position.Z-start.Z >= 12 or h.SeatPart~=seat or os.clock()>limit
		run:UnbindFromRenderStep("InterchangeDrive")
		seat.ThrottleFloat,seat.SteerFloat = 0,0
		task.wait(.7)
		local delta = seat.Position.Z-start.Z
		if h.SeatPart~=seat or delta<12 then
			channel:FireServer("error","Unloading lane "..delta.." / "..tostring(seat.Parent:GetAttribute("Obstacle")))
			return
		end
		game.ReplicatedStorage.CabInput:FireServer("exit",seat)
		-- Cab releases its landing anchor after removing the SeatWeld.
		-- Wait for the client landing before staging a second restore.
		limit = os.clock()+6
		repeat task.wait(.1) until (not h.SeatPart and not player.Character.PrimaryPart.Anchored) or os.clock() > limit
		if h.SeatPart or player.Character.PrimaryPart.Anchored then
			channel:FireServer("error","Driver did not land")
			return
		end
		channel:FireServer("drove",title.." / "..math.floor(delta).." studs")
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
server.Name = "LocalInterchangeReturn"
server.Source = [==[
local studio = game:GetService("StudioTestService")
local players = game.Players
local channel = game.ReplicatedStorage.InterchangeReturnCheck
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
	local site=game:GetService("HttpService"):JSONDecode(game.ReplicatedStorage.CountySurvey.Value).districts[8]
	local ledger=game.ReplicatedStorage.CampLedger
	local car=camp.roundhouse.Buggy
	local ground=require(m.Ground)
	local log,durations={},{}
	for plan=1,2 do
		local town=economy.new()
		economy.clear(town,6)
		town.goods=1
		assert(economy.allocateLoop(town,plan),"Invalid interchange choice")
		local codec=economy.codec(town,round)
		local seed=codec.save(round.new())
		assert(codec.load(seed),"Invalid save")
		use(p,"Restore camp")
		waitFor(15,function() return replies[p] and replies[p].kind=="load" end,"Restore prompt")
		channel:FireClient(p,"apply",seed)
		waitFor(12,function() return replies[p] and replies[p].kind=="restored" end,"Restore failed")
		localOnly()
		local speed=if plan==1 then 45 else 49.5
		waitFor(8,function()
			return ledger:GetAttribute("loopPlan")==plan and car.Cab.MaxSpeed==speed
		end,"Limit for "..plan)
		durations[plan]=ledger:GetAttribute("duration1")
		p.Character:PivotTo(CFrame.new(ground.required(-37,74)+Vector3.new(0,4,0)))
		task.wait(.5)
		channel:FireClient(p,"dispatch")
		waitFor(8,function()
			return ledger:GetAttribute("freight")==1 and ledger:GetAttribute("eta")>0
		end,"Dispatch "..plan)
		assert(ledger:GetAttribute("trip")==durations[plan],"Departure quote differed")
		local role=if plan==1 then "Loader" else "Marshal"
		local tag=if plan==1 then "AUTO CARAVANS +20%" else "VEHICLES +10%"
		p.Character:PivotTo(CFrame.new(site.x+45,100,site.z+32))
		local actor
		waitFor(60,function()
			local group=camp:FindFirstChild("Loop crew",true)
			actor=group and group:FindFirstChild(role)
			if not actor then return false end
			for _,v in group.Parent:GetDescendants() do
				if v:IsA("TextLabel") and v.Text:find("FREIGHT  /  UNLOAD",1,true) and v.Text:find(tag,1,true) then return true end
			end
			return false
		end,"Missing "..role.." or "..tag)
		p.Character:PivotTo(actor:GetPivot()*CFrame.new(0,4,7))
		replies[p]=nil
		channel:FireClient(p,"inspect",plan)
		waitFor(25,function() return replies[p] and replies[p].kind=="seen" end,"Crew sightline")
		-- Stage the same approach from the north in each run. The
		-- starter buggy has a 180 degree steering datum, toward positive Z.
		local x,z=site.x+45,site.z+17
		p.Character:PivotTo(CFrame.new(x,100,z))
		waitFor(18,function() return ground.sample(x,z) end,"Unloading stripe terrain")
		local start=ground.required(x,z)
		car:PivotTo(CFrame.new(start)*CFrame.Angles(0,math.pi,0))
		p.Character:PivotTo(car.Cab.CFrame*CFrame.new(0,3,0))
		p.Character.PrimaryPart.Anchored=false
		car.Cab:Sit(p.Character.Humanoid)
		waitFor(8,function() return car.Cab.Occupant==p.Character.Humanoid end,"Board buggy")
		replies[p]=nil
		channel:FireClient(p,"drive",speed)
		waitFor(24,function() return replies[p] and replies[p].kind=="drove" and not car.Cab.Occupant end,"Driver exit")
		waitFor(6,function() return not p.Character.PrimaryPart.Anchored end,"Landing anchor")
		assert(car:GetPivot().Position.Z-start.Z>=12,"Server did not see drive")
		table.insert(log,role.." "..durations[plan].."s / "..replies[p].value)
	end
	assert(durations[1]<durations[2] and math.abs(durations[1]*1.2-durations[2])<=1.2,"Freight lane speed mismatch")
	return table.concat(log," / ")
end)
studio:EndTest(game:GetService("HttpService"):JSONEncode({ ok = ok, result = tostring(result) }))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(1, "LocalInterchangeReturn")
end)
server:Destroy()
client:Destroy()
report:Destroy()
assert(ok, tostring(result))
return result
