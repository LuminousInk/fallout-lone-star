-- Disposable Studio place only. Stage travel, then use the real post prompts,
-- relief panel, remote validation and shared economy for both sets of crews.
local studio = game:GetService("StudioTestService")
local run = game:GetService("RunService")
assert(run:IsStudio() and game.PlaceId == 0 and not run:IsRunning(), "Local Studio Edit only")
local channel = Instance.new("RemoteEvent")
channel.Name = "ReliefTour"
assert(not game.ReplicatedStorage:FindFirstChild(channel.Name), "Already installed")
local client = Instance.new("LocalScript")
client.Name = channel.Name
client.Source = [==[
local player = game.Players.LocalPlayer
local storage = game.ReplicatedStorage
local report = storage:WaitForChild("ReliefTour")
local ledger = storage:WaitForChild("CampLedger",90)
local mailbox = storage:WaitForChild("DepotCheckpoint",90)
local gui = player:WaitForChild("PlayerGui"):WaitForChild("CampLedger",90)
local route = require(player.PlayerScripts.Cab.Route)
local survey = storage:WaitForChild("CountySurvey")
local openCrew
ledger.OnClientEvent:Connect(function(_, open, page, crew)
	if open and page == 3 then openCrew = crew end
end)
local function waitFor(test, reason)
	local limit = os.clock()+10
	repeat
		task.wait(.1)
		if test() then return end
	until os.clock()>limit
	error(reason)
end
report.OnClientEvent:Connect(function(index, role, count, site)
	local ok, err = pcall(function()
		gui.Panel.Visible = false
		if index == 0 then
			mailbox:FireServer(role)
			return
		end
		local key
		waitFor(function()
			for _, model in game.CollectionService:GetTagged("DistrictStaff") do
				if model:GetAttribute("DistrictRole")==role and model:GetAttribute("DistrictFaction")==index then
					key = model:FindFirstChildWhichIsA("ProximityPrompt",true)
					if key and (player.Character:GetPivot().Position - key.Parent.Position).Magnitude < 9 then return true end
				end
			end
		end,"post not streamed")
		assert(key.ActionText=="District relief" and key.KeyboardKeyCode==Enum.KeyCode.K
			and key.GamepadKeyCode==Enum.KeyCode.DPadLeft,"bindings")
		waitFor(function()
			local point, title = route.job(survey, player.Character:GetPivot().Position, site, ledger)
			return title == role and point and (point - key.Parent.Parent:GetPivot().Position).Magnitude < 0.1
		end,"GPS role or location")
		local cam, aim = workspace.CurrentCamera, key.Parent.Position
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = CFrame.lookAt(aim+Vector3.new(5,3,6),aim)
		cam.Focus = CFrame.new(aim)
		openCrew = nil
		task.wait(.6)
		key:InputHoldBegin()
		task.wait(key.HoldDuration+.4)
		key:InputHoldEnd()
		waitFor(function()
			return openCrew == index and gui.Panel.Visible and gui.Panel.AlliesPage.Visible
		end,"local ledger missing")
		local function give(i)
			ledger:FireServer("sendAid",i,ledger:GetAttribute("freightRevision"),ledger:GetAttribute("hull"))
		end
		give(3) -- San Saba is cleared but never local on this route.
		task.wait(.6)
		assert(ledger:GetAttribute("goods")==count and ledger:GetAttribute("trust3")==1,"nonlocal spend")
		give(index)
		waitFor(function()
			return ledger:GetAttribute("goods")==count-1 and ledger:GetAttribute("trust"..index)==2
		end,"no local receipt")
		gui.Panel.Visible = false
	end)
	report:FireServer(if ok then "done" else tostring(err))
end)
report:FireServer("ready")
]==]
local server = Instance.new("Script")
server.Name = "LocalReliefTour"
server.Source = [==[
local studio = game:GetService("StudioTestService")
local storage = game.ReplicatedStorage
local report = storage.ReliefTour
local reply, player
report.OnServerEvent:Connect(function(p,msg)
	if not player or player==p then player,reply=p,msg end
end)
local function waitFor(seconds, test, reason)
	local limit = os.clock()+seconds
	repeat
		task.wait(.1)
		if test() then return end
	until os.clock()>limit
	error(reason)
end
local log = {}
local ok, err = pcall(function()
	local camp = workspace:WaitForChild("Strawn",90)
	waitFor(90,function()
		return reply=="ready" and camp:GetAttribute("Ready") and player.Character and player.Character.PrimaryPart
	end,"startup")
	assert(player.UserId < 0 and game.PlaceId==0 and #game.Players:GetPlayers()==1,"local client only")
	local scripts = game.ServerScriptService.Strawn
	local E = require(scripts.Enterprise)(require(scripts.Pacts))
	local round = require(scripts.Round)
	local ledger = storage.CampLedger
	local sites = game:GetService("HttpService"):JSONDecode(storage.CountySurvey.Value).districts
	local slots = {4,6,2,3,5,8,7}
	local function move(pos)
		player.Character.PrimaryPart.Anchored = true
		player.Character:PivotTo(CFrame.new(pos))
	end
	for _,plan in {1,2} do
		local t,s = E.new(),round.new()
		for i=1,7 do E.clear(t,i) end
		for _,choose in {E.allocateWebb,E.allocatePhantom,E.allocateDressings,E.allocateWattz,
			E.allocatePerdido,E.allocateLoop,E.allocateSinkhole} do assert(choose(t,plan),"plan") end
		t.goods = 6
		local codec = E.codec(t,round)
		local seed = codec.save(s)
		assert(codec.load(seed),"invalid seed")
		move(Vector3.new(-14,10,90))
		task.wait(1)
		reply=nil
		report:FireClient(player,0,seed)
		waitFor(10,function() return reply=="done" and ledger:GetAttribute("goods")==6 end,"restore")
		task.wait(3.2)
		local count=6
		for _,i in {6,5,4,1,2,7} do
			local site = sites[slots[i]]
			move(Vector3.new(site.x,80,site.z))
			local model
			waitFor(36,function()
				for _,m in game.CollectionService:GetTagged("DistrictStaff") do
					if m:GetAttribute("DistrictFaction")==i and m:IsDescendantOf(camp) then
						local key=m:FindFirstChildWhichIsA("ProximityPrompt",true)
						if key and key.ActionText=="District relief" then model=m return true end
					end
				end
			end,"missing post "..i)
			local role=model:GetAttribute("DistrictRole")
			table.insert(log,role)
			move(model:GetPivot()*Vector3.new(0,3,-4))
			reply=nil
			report:FireClient(player,i,role,count,site)
			waitFor(28,function() return reply~=nil end,"timeout "..role)
			assert(reply=="done",reply)
			count-=1
			assert(ledger:GetAttribute("goods")==count and ledger:GetAttribute("trust"..i)==2
				and ledger:GetAttribute("trust3")==1,"wrong district")
		end
	end
end)
studio:EndTest(game:GetService("HttpService"):JSONEncode({ok=ok,posts=log,error=err}))
]==]
channel.Parent = game.ReplicatedStorage
client.Parent = game.StarterPlayer.StarterPlayerScripts
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(1, "LocalReliefTour")
end)
server:Destroy()
client:Destroy()
channel:Destroy()
assert(ok, tostring(result))
return result
