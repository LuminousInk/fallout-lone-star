-- Run in the Studio Edit command bar on an unpublished disposable candidate.
local run = game:GetService("RunService")
assert(game.PlaceId == 0 and run:IsStudio() and not run:IsRunning(), "Local Studio Edit mode only")
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "ClinicReturnCheck"
client.Source = [==[
local player = game.Players.LocalPlayer
if game.PlaceId ~= 0 or not game:GetService("RunService"):IsStudio() or player.UserId >= 0 then return end
local camp = workspace:WaitForChild("Strawn")
local channel = game.ReplicatedStorage:WaitForChild("ClinicReturnCheck")
local mailbox = game.ReplicatedStorage:WaitForChild("DepotCheckpoint")
local gui = player:WaitForChild("PlayerGui"):WaitForChild("Checkpoints")

local ledger = game.ReplicatedStorage:WaitForChild("CampLedger")
ledger.OnClientEvent:Connect(function(_, open, page, sponsor)
	if not open or page ~= 3 or sponsor ~= 3 then return end
	task.wait(0.35)
	local panel = player.PlayerGui.CampLedger.Panel
	if not panel.Visible or not panel.AlliesPage.Visible then
		channel:FireServer("error", "Ward did not open Allies")
		return
	end
	local function give(index)
		ledger:FireServer("sendAid", index, ledger:GetAttribute("freightRevision"), ledger:GetAttribute("hull"))
	end
	give(6)
	task.wait(0.55)
	if ledger:GetAttribute("goods") ~= 1 or ledger:GetAttribute("trust6") ~= 1 then
		channel:FireServer("error", "Ward accepted another district")
		return
	end
	give(3)
end)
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
		local expected = if value == 1 then "STRAWN    /    45s RECOVERY" else "1 INJURED RETURNS PER VICTORY"
		repeat
			task.wait(.2)
			local zone = camp:FindFirstChild("Mission San Saba",true)
			if not zone or zone:GetAttribute("DressingPlan") ~= value then continue end
			local board = zone:FindFirstChild("Hospice board")
			if not board then continue end
			local marked = false
			for _,label in board:GetDescendants() do
				if label:IsA("TextLabel") and label.Text == expected and label.Visible then marked=true end
			end
			if not marked then continue end
			local shift=zone:FindFirstChild("Ward shift")
			if value==1 then
				if shift then continue end
			else
				if not shift then continue end
				local patient=shift:FindFirstChild("Ward patient")
				local medic=shift:FindFirstChild("Ward medic")
				if not patient or not medic or not medic:FindFirstChild("UpperTorso") then continue end
				if not patient:HasTag("DistrictStaff") or not medic:HasTag("DistrictStaff") then continue end
				local supported=false
				for _,bed in zone:GetChildren() do
					if bed.Name=="Wool cover" then
						local d=bed.CFrame:PointToObjectSpace(patient:GetPivot().Position)
						local depth=patient:GetAttribute("Span").Z*.77/2
						if math.abs(d.X)<bed.Size.X/2 and math.abs(d.Z)<bed.Size.Z/2 and math.abs(d.Y-bed.Size.Y/2-depth)<.08 and patient:GetPivot().ZVector.Y>.99 then supported=true end
					end
				end
				if not supported then continue end
				local p=medic.UpperTorso.Position
				local cam=workspace.CurrentCamera
				cam.CameraType=Enum.CameraType.Scriptable
				cam.CFrame=CFrame.lookAt(p+Vector3.new(7,3,-1),p)
				cam.Focus=CFrame.new(p)
			end
			channel:FireServer("seen",expected)
			return
		until os.clock()>limit
		channel:FireServer("error","Ward sign, staff or cot missing: "..expected)
		return
	end
	if name == "apply" then
		mailbox:FireServer(value)
		return
	end
	-- Simulate closing the field ledger before walking back to the mailbox.
	if name == "Restore camp" then player.PlayerGui.CampLedger.Panel.Visible = false end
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
	channel:FireServer("error", "No usable prompt for " .. name .. " trust " .. tostring(ledger:GetAttribute("trust3")) .. " at " .. tostring(player.Character:GetPivot().Position))
end)
repeat task.wait(0.2) until camp:GetAttribute("Ready") and player.Character and player.Character.PrimaryPart
channel:FireServer("ready")
]==]
local report = Instance.new("RemoteEvent")
report.Name = client.Name
report.Parent = game.ReplicatedStorage
client.Parent = game.StarterPlayer.StarterPlayerScripts
local server = Instance.new("Script")
server.Name = "LocalClinicReturn"
server.Source = [==[
local studio = game:GetService("StudioTestService")
local players = game.Players
local channel = game.ReplicatedStorage.ClinicReturnCheck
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
	local site=game:GetService("HttpService"):JSONDecode(game.ReplicatedStorage.CountySurvey.Value).districts[2]
	local ledger=game.ReplicatedStorage.CampLedger
	local function get(name) return ledger:GetAttribute(name) end
	local log={}
	-- Simulate a breach and victory through the real economy. Only the
	-- resulting snapshot is restored. This does not run a live siege.
	for _,plan in {2,1} do
		local town=economy.new()
		economy.clear(town,3)
		economy.clear(town,6)
		town.goods=1
		assert(economy.allocateDressings(town,plan),"Invalid choice")
		local state=round.new()
		state.wave=1
		economy.breach(town,1)
		assert(town.workers==0 and town.injured==1 and town.recovery==(if plan==1 then 45 else 75),"Wrong wound")
		economy.victory(town,state)
		local codec=economy.codec(town,round)
		local seed=codec.save(state)
		assert(codec.load(seed),"Invalid save")
		use(p,"Restore camp")
		waitFor(15,function() return replies[p] and replies[p].kind=="load" end,"Restore prompt")
		channel:FireClient(p,"apply",seed)
		waitFor(12,function() return replies[p] and replies[p].kind=="restored" end,"Restore failed")
		localOnly()
		local injured=ledger:GetAttribute("injured")
		local recovery=ledger:GetAttribute("recovery")
		assert(ledger:GetAttribute("workers")==0 and ledger:GetAttribute("militia")==1 and ledger:GetAttribute("drivers")==1,"Crew assignments lost")
		assert(injured==(if plan==1 then 1 else 0) and (if plan==1 then recovery>0 and recovery<=45 else recovery==0),"Recovery mismatch")
		p.Character:PivotTo(CFrame.new(site.x+254,100,site.z-373))
		local ward
		waitFor(75,function()
			local zone=camp:FindFirstChild("Mission San Saba",true)
			if not zone or zone:GetAttribute("DressingPlan")~=plan or zone:GetAttribute("FieldStep")~=3 then return false end
			ward=zone:FindFirstChild("Hospice board")
			local sign=zone:FindFirstChild("Clinic threshold")
			if not sign or not ward then return false end
			for _,label in sign:GetDescendants() do
				if label:IsA("TextLabel") and label.Text==(if plan==1 then "RESERVE SENT TO STRAWN" else "EXTRA STOCK AT WARD") then return true end
			end
		end,"San Saba gate plan "..plan)
		p.Character:PivotTo(CFrame.new(site.x+254,ward.Position.Y,site.z-365))
		replies[p]=nil
		channel:FireClient(p,"inspect",plan)
		waitFor(32,function() return replies[p] and replies[p].kind=="seen" end,"Client inspection")
		table.insert(log,replies[p].value.." injured "..injured.." recovery "..recovery)
		local zone = camp:FindFirstChild("Mission San Saba",true)
		local medic = zone:FindFirstChild("Ward medic", true)
		if plan == 2 then
			local key = medic and medic:FindFirstChildWhichIsA("ProximityPrompt", true)
			assert(key and key.KeyboardKeyCode == Enum.KeyCode.K and key.GamepadKeyCode == Enum.KeyCode.DPadLeft, "Ward bindings")
			use(p, "Ward medic")
			waitFor(15, function() return get("trust3") == 2 and get("goods") == 0 end, "Ward contribution")
			assert(get("trust6") == 1, "Wrong district charged")
			table.insert(log,"Ward aid only")
		else
			assert(not medic, "Camp dressings left a second relief post")
		end
	end
	return table.concat(log," / ")
end)
studio:EndTest(game:GetService("HttpService"):JSONEncode({ ok = ok, result = tostring(result) }))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(1, "LocalClinicReturn")
end)
server:Destroy()
client:Destroy()
report:Destroy()
assert(ok, tostring(result))
return result
