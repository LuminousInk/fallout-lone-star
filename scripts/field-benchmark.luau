-- Studio edit-mode command for the already-open, isolated QA copy only.
-- Never mapped into the playable game. Use the sampling interval below to
-- adjust the duration of the simulated three-peer visual-effects workload.
local SECONDS=60
local rs=game:GetService("ReplicatedStorage")
local run=game:GetService("RunService")
local test=game:GetService("StudioTestService")
local http=game:GetService("HttpService")
local id="_FieldTest"
local created={}
local function attach(kind,where,source)
	local obj=Instance.new(kind)
	table.insert(created,obj)
	obj.Name=id
	if source then obj.Source=source end
	obj.Parent=where
	return obj
end
local function launch()
	assert(run:IsStudio() and not run:IsRunning(),"Studio edit only")
	assert(rs:FindFirstChild("Shared") and rs.Shared:FindFirstChild("Relic1") and not rs:FindFirstChild(id))
	attach("RemoteEvent",rs):SetAttribute("Seconds",SECONDS)
	attach("Script",game:GetService("ServerScriptService"),[==[
local test=game:GetService("StudioTestService")
local http=game:GetService("HttpService")
local bridge=game:GetService("ReplicatedStorage"):WaitForChild("_FieldTest")
local done=false
local function finish(data)
	if done then return end
	done=true
	test:EndTest(http:JSONEncode(data))
end
bridge.OnServerEvent:Connect(function(_,data) finish(data) end)
task.delay(108,function() finish({ok=false,stage="server timeout"}) end)
]==])
	attach("LocalScript",game:GetService("StarterPlayer").StarterPlayerScripts,[==[
-- Client fixture loaded only into an isolated StudioTestService session.
local rs=game:GetService("ReplicatedStorage")
local run=game:GetService("RunService")
local player=game:GetService("Players").LocalPlayer
local bridge=rs:WaitForChild("_FieldTest",10)
if not bridge or not run:IsStudio() then return end
local result={ok=false,stage="deploy",mode="single Studio test client, three simulated remote streams",checks={}}
local function verify(name,condition)
	assert(condition,name)
	table.insert(result.checks,name)
end
local function waitFor(name,seconds,fn)
	result.stage=name
	local limit=os.clock()+seconds
	repeat
		local value=fn()
		if value then return value end
		task.wait(.05)
	until os.clock()>limit
	error("Timeout "..name)
end
local function model()
	local cam=workspace.CurrentCamera
	return cam and cam:FindFirstChild("Dryline · First person")
end
local function slot()
	local rig=model()
	local base=rig and rig:FindFirstChild("Chassis")
	local surface=base and base:FindFirstChild("Relic")
	return surface and surface:GetAttribute("Slot")
end
local function sampleStats(dt)
	table.sort(dt)
	local function value(q) return math.round(dt[math.ceil(#dt*q)]*10000)/10 end
	return {frames=#dt,p50ms=value(.5),p95ms=value(.95),p99ms=value(.99),maxms=value(1)}
end
local function test()
	local folder=player:WaitForChild("PlayerScripts"):WaitForChild("Game")
	local FPS=require(folder:WaitForChild("FPS"))
	local dispatch=rs:WaitForChild("Dispatch")
	local nextTry=0
	waitFor("loaded",18,function()
		if slot()==1 then return true end
		if os.clock()>nextTry then
			nextTry=os.clock()+1
			dispatch:FireServer("Deploy",{id=3,name="Bright Yard",difficulty=1,flagBase=2,flagInk=3,flagMark=5})
		end
	end)
	local function count(group,name)
		local total=0
		for _,item in group:GetChildren() do if item.Name==name then total+=1 end end
		return total
	end
	local function single()
		return count(player.PlayerGui,"Dryline optics")==1 and count(workspace,"LocalPulses")==1
	end
	verify("single active overlay and effect root",single())
	-- Inject only local presentation state. No server grants or live settings.
	result.stage="restart"
	FPS.stop()
	verify("teardown",not model() and not workspace:FindFirstChild("LocalPulses") and not player.PlayerGui:FindFirstChild("Dryline optics"))
	local state={hp=100,maxHp=100,weapon=5,ammo=5,reserve=20,owned=5}
	local prefs={fov=76,volume=.15,shake=1,sensitivity=1}
	local blocked=false
	local context={state=function() return state end,settings=function() return prefs end,send=function() end,
		blocked=function() return blocked end,owner=script}
	local pack=rs.Shared:WaitForChild("Relic5")
	pack.Parent=nil
	FPS.start(context)
	FPS.start(context)
	waitFor("native shell",3,model)
	task.wait(.35)
	verify("fallback without mesh",single() and slot()==nil and #model():GetDescendants()>90)
	pack.Parent=rs.Shared
	state.weapon=1
	waitFor("first textured rig",6,function() return slot()==1 end)
	local camera=workspace.CurrentCamera
	result.viewport={camera.ViewportSize.X,camera.ViewportSize.Y}
	local readable,quality=pcall(function() return tostring(UserSettings():GetService("UserGameSettings").SavedQualityLevel) end)
	result.graphics=if readable then quality else "unavailable"
	local effects=workspace:FindFirstChild("LocalPulses")
	local function remote(i,distance)
		local cf=workspace.CurrentCamera.CFrame
		FPS.effect("Shot",{player=-100-i,weapon=2,origin=cf:PointToWorldSpace(Vector3.new(i*3-6,1,-distance)),
			position=cf:PointToWorldSpace(Vector3.new(i*4-8,0,-distance-18))})
	end
	for i=1,30 do remote(i%3+1,500) end
	verify("distant events culled",#effects:GetChildren()==0)
	local function sample(name,duration,emit)
		result.stage=name
		local frames={}
		local start=os.clock()
		local peak,streams=0,0
		repeat
			local dt=run.RenderStepped:Wait()
			table.insert(frames,dt)
			local elapsed=os.clock()-start
			while emit and streams<math.floor(math.min(duration,elapsed)*9) do
				for i=1,3 do remote(i,12) end
				streams+=1
			end
			peak=math.max(peak,#effects:GetChildren())
		until os.clock()-start>=duration
		local row=sampleStats(frames)
		row.activePeak=peak row.emitted=3*streams
		result[name]=row
	end
	sample("idle",3,false)
	sample("burst",bridge:GetAttribute("Seconds"),true)
	verify("bounded effects",result.burst.activePeak>0 and result.burst.activePeak<=128)
	task.wait(2.9)
	verify("effects retired",#effects:GetChildren()==0)
	state.weapon=5
	waitFor("retry after unavailable mesh",6,function() return slot()==5 end)
	local before=model()
	state.weapon=1
	waitFor("swap back",5,function() return slot()==1 end)
	state.weapon=5
	waitFor("repeat",5,function() return slot()==5 end)
	result.reusedRig=before==model()
	result.stage="repeated swaps"
	local changes=0
	local changeWatch=workspace.CurrentCamera.ChildAdded:Connect(function(child)
		if child.Name=="Dryline · First person" then changes+=1 end
	end)
	local swaps={}
	local unique={}
	for i=1,36 do
		state.weapon=if i%2==0 then 5 else 1
		run.RenderStepped:Wait()
		table.insert(swaps,run.RenderStepped:Wait())
		if model() then unique[model()]=true end
	end
	result.alternating=sampleStats(swaps)
	local total=0
	for _ in unique do total+=1 end
	result.alternating.distinctRigs=total
	result.alternating.attachments=changes
	changeWatch:Disconnect()
	verify("alternating slots reuse exactly two rigs",result.reusedRig and total==2 and changes==36)
	table.clear(unique)
	for i=1,15 do
		state.weapon=i%5+1
		state.armor=i%3==0
		task.wait(.055)
	end
	state.armor=false state.weapon=4
	waitFor("last requested slot",7,function() return slot()==4 end)
	task.wait(.35)
	verify("latest rig after churn",slot()==4 and count(workspace.CurrentCamera,"Dryline · First person")==1)
	for _,fov in {55,105} do
		prefs.fov=fov
		task.wait(.52)
		verify("field of view "..fov,math.abs(workspace.CurrentCamera.FieldOfView-fov)<1)
	end
	blocked=true task.wait(.15)
	verify("menus hide rig",not model())
	blocked=false task.wait(.35)
	verify("resume with one rig",single() and slot()==4)
	state.hp=0 state.down=true task.wait(.15)
	verify("downed",not model())
	state.hp=100 state.down=false
	waitFor("revive",3,function() return slot()==4 end)
	result.stage="replace camera"
	local old=workspace.CurrentCamera
	local nextCam=Instance.new("Camera")
	nextCam.CFrame=old.CFrame nextCam.CameraSubject=old.CameraSubject
	nextCam.Parent=workspace
	workspace.CurrentCamera=nextCam
	waitFor("camera recovery",5,function() return slot()==4 end)
	verify("one replacement rig",count(nextCam,"Dryline · First person")==1 and single())
	FPS.stop()
	verify("no leftover roots",not model() and not workspace:FindFirstChild("LocalPulses") and not player.PlayerGui:FindFirstChild("Dryline optics"))
	result.stage="complete"
end
local ok,err=xpcall(test,debug.traceback)
result.ok=ok
if not ok then result.error=tostring(err) end
bridge:FireServer(result)
]==])
	return test:ExecuteMultiplayerTestAsync(1,"FieldTest")
end
local ok,result=xpcall(launch,debug.traceback)
for _,obj in created do obj:Destroy() end
return if ok then result else http:JSONEncode({ok=false,stage="launch",error=tostring(result)})
