-- Temporary single-client drive camera. Run in the private QA edit session.
local run=game:GetService("RunService")
assert(run:IsStudio() and not run:IsRunning() and game.PlaceId==0 and workspace.StreamingEnabled)
local rs=game.ReplicatedStorage
local test=game:GetService("StudioTestService")
local id="_CountyStreaming"
local phantom=false -- Set true for the Fort Phantom comparison.
local objects={}
local function add(class,parent,code)
 local inst=Instance.new(class)
 table.insert(objects,inst)
 inst.Name=id
 inst:SetAttribute("Phantom",phantom)
 if code then inst.Source=code end
 inst.Parent=parent
end
local function launch()
 assert(rs:FindFirstChild("Shared") and not rs:FindFirstChild(id))
 add("RemoteEvent",rs)
 add("Script",game.ServerScriptService,[==[
local event=game.ReplicatedStorage:WaitForChild("_CountyStreaming")
local test=game:GetService("StudioTestService")
local function finish(t) test:EndTest(game.HttpService:JSONEncode(t)) end
task.delay(95,function() finish({ok=false,error="timeout"}) end)
event.OnServerEvent:Connect(function(player,result)
 if result then finish(result) return end
 repeat task.wait(.2) until workspace:GetAttribute("Booted")
 local C=require(game.ReplicatedStorage.Shared.Catalog)
 local H=require(game.ReplicatedStorage.Shared.Highways)
 local fort=event:GetAttribute("Phantom")
 local road=H.routes(C.locations)[if fort then 5 else 3]
 local start=if fort then 3140 else 1100
 local function position(t)
  local x,z=H.sample(road,t)
  return Vector3.new(x,6,z)
 end
 local part=Instance.new("Part")
 part.Transparency=1 part.Anchored=true part.CanCollide=false part.CanQuery=false
 part.Position=position(start) part.Parent=workspace
 player.ReplicationFocus=part
 task.wait(4)
 local now=workspace:GetServerTimeNow()+1
 event:FireClient(player,now)
 local dest=road.d-120
 while part.Parent do
  local t=math.clamp(start+(workspace:GetServerTimeNow()-now)*88,start,dest)
  part.Position=position(t)
  if t>=dest then break end
  task.wait(.05)
 end
end)
]==])
 add("LocalScript",game.StarterPlayer.StarterPlayerScripts,[==[
local event=game.ReplicatedStorage:WaitForChild("_CountyStreaming")
local run=game:GetService("RunService")
event.OnClientEvent:Connect(function(now)
 local H=require(game.ReplicatedStorage.Shared.Highways)
 local fort=event:GetAttribute("Phantom")
 local road=H.routes(require(game.ReplicatedStorage.Shared.Catalog).locations)[if fort then 5 else 3]
 local r={ok=false,route="Webb road through ford 02, scripted camera at 88 studs/s",samples=0,groundMiss=0,seen=0,peak=0,bankPeak=0}
 local frames={}
 if fort then r.route="Phantom bend at 88 studs/s" r.offRoadHits=0 end
 local terrain=RaycastParams.new()
 terrain.FilterType=Enum.RaycastFilterType.Include
 terrain.FilterDescendantsInstances={workspace.Terrain}
 local seen={}
 local sample=0
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Include
 run:BindToRenderStep("Survey",Enum.RenderPriority.Last.Value,function(dt)
  local t=workspace:GetServerTimeNow()-now
  local distance=(if fort then 3140 else 1100)+math.max(0,t)*88
  local x,z=H.sample(road,distance)
  local u,v=H.sample(road,distance+36)
  local p=Vector3.new(x,6,z)
  local dir=Vector3.new(u-x,0,v-z).Unit
  local cam=workspace.CurrentCamera
  cam.CameraType=Enum.CameraType.Scriptable
  cam.CFrame=CFrame.lookAt(p,p+dir)
  cam.Focus=CFrame.new(p+dir*50)
  if t<0 then return end
  table.insert(frames,dt)
  if t>=sample then
   sample=t+.2
   r.samples+=1
   if fort then
    r.peakMB=math.max(r.peakMB or 0,math.round(game:GetService("Stats"):GetTotalMemoryUsageMb()))
    for side=-1,1,2 do
     local hit=workspace:Raycast(p+Vector3.new(side*dir.Z*115,190,-side*dir.X*115),Vector3.new(0,-200,0),terrain)
     if hit then r.offRoadHits+=1 end
    end
   end
   if r.samples%10==0 then
    local verge=workspace:FindFirstChild("County verge")
    local items=if verge then verge:GetDescendants() else {}
    r.peakVerge=math.max(r.peakVerge or 0,#items)
    for _,p in items do
     if p:IsA("BasePart") and (p.CanCollide or p.CanTouch or p.CanQuery) then r.interactive=true break end
    end
   end
   local w=workspace:FindFirstChild("Frontier")
   local branches=w and w:FindFirstChild("Back roads")
   local crash=branches and branches:FindFirstChild("Forced landing")
   local wreck=crash and crash:FindFirstChild("Transport wreck")
   if not r.wreckDistance and wreck and wreck:FindFirstChildWhichIsA("BasePart") then
    r.wreckDistance=math.round(distance)
   end
   local floor=w and w:FindFirstChild("County surface")
   params.FilterDescendantsInstances={floor}
   if not floor or not workspace:Raycast(p,Vector3.new(0,-10,0),params) then r.groundMiss+=1 end
   local hills=w and w:FindFirstChild("Palo Pinto Divide")
   local wash=w and w:FindFirstChild("Seasonal wash")
   local banks=wash and wash:FindFirstChild("Cut banks")
   local ford=wash and wash:FindFirstChild("Ford 2")
   if banks then r.bankPeak=math.max(r.bankPeak,#banks:GetChildren()) end
   if not r.fordDistance and ford and ford:FindFirstChildWhichIsA("BasePart") then
    r.fordDistance=math.round(distance)
   end
   if hills then
    r.peak=math.max(r.peak,#hills:GetDescendants())
    for _,obj in hills:GetChildren() do
     if obj.Name:match("^Ridge ") then
      if obj.ModelStreamingMode~=Enum.ModelStreamingMode.Atomic or #obj:GetChildren()<8 then r.partial=true end
     elseif obj:IsA("Model") and obj:FindFirstChildWhichIsA("BasePart",true) and not seen[obj] then
      r.seen+=1 seen[obj]=true
     end
    end
   end
  end
  if t>=(if fort then 25 else 39) then
   run:UnbindFromRenderStep("Survey")
   table.sort(frames)
   r.frames=#frames
   r.p50ms=math.round(frames[math.ceil(#frames*.50)]*10000)/10
   r.p95ms=math.round(frames[math.ceil(#frames*.95)]*10000)/10
   if fort then
    r.ok=r.samples>=75 and r.groundMiss==0 and not r.partial and not r.interactive and (r.peakVerge or 0)>0
    event:FireServer(r)
    return
   end
   local cross=H.fords(H.routes(require(game.ReplicatedStorage.Shared.Catalog).locations),H.wash())[2]
   r.fordAt=math.round(cross.t)
   r.turnAt=H.excursions(H.routes(require(game.ReplicatedStorage.Shared.Catalog).locations))[3].station
   r.ok=r.groundMiss==0 and r.seen>=4 and r.samples>=100 and r.bankPeak>0
    and not r.partial and not r.interactive and (r.peakVerge or 0)>0 and r.peakVerge<5000
    and r.fordDistance~=nil and r.fordDistance<r.fordAt-100
   event:FireServer(r)
  end
 end)
end)
event:FireServer()
]==])
 return test:ExecuteMultiplayerTestAsync(1,"CountyStreaming")
end
local ok,result=xpcall(launch,debug.traceback)
for _,obj in objects do obj:Destroy() end
assert(ok,result)
return result
