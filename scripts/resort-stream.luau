-- Private Studio Edit only. A temporary client follows the last 2,200 studs of Trinity approach.
local run=game:GetService("RunService")
assert(run:IsStudio() and not run:IsRunning() and game.PlaceId==0 and workspace.StreamingEnabled)
local rs=game.ReplicatedStorage
local test=game:GetService("StudioTestService")
local id="_ResortStreaming"
local mine=false -- Set true for the Rust-Maw haul road.
local divide=false -- Set true for the mine to radar pass.
local mission=false -- Approach San Saba from the yard.
local webb=false -- Yard to Webb on the west radial.
local ranch=false -- Webb to the first ford and mission.
local objects={}
local function add(class,parent,code)
 local inst=Instance.new(class)
 table.insert(objects,inst)
 inst.Name=id
 inst:SetAttribute("Mine",mine)
 inst:SetAttribute("Divide",divide)
 inst:SetAttribute("Mission",mission)
 inst:SetAttribute("Webb",webb)
 inst:SetAttribute("Ranch",ranch)
 if code then inst.Source=code end
 inst.Parent=parent
end
local function launch()
 assert(rs:FindFirstChild("Shared") and not rs:FindFirstChild(id))
 add("RemoteEvent",rs)
 add("Script",game.ServerScriptService,[==[
local event=game.ReplicatedStorage:WaitForChild("_ResortStreaming")
local test=game:GetService("StudioTestService")
local function finish(result)
 test:EndTest(game.HttpService:JSONEncode(result))
end
task.delay(95,function() finish({ok=false,error="timeout"}) end)
event.OnServerEvent:Connect(function(player,result)
 if result then
  result.writeSeconds=workspace.Terrain:GetAttribute("DistrictWriteSeconds")
  result.profile={}
  for _,district in {"Phantom","Resort"} do
   local data={}
   for _,key in {"Tiles","Sampling","Packing","Writing"} do
    data[key]=workspace.Terrain:GetAttribute(district..key)
   end
   result.profile[district]=data
  end
  finish(result)
  return
 end
 repeat task.wait(.2) until workspace:GetAttribute("Booted")
 local H=require(game.ReplicatedStorage.Shared.Highways)
 local west=event:GetAttribute("Mine")
local pass=event:GetAttribute("Divide")
local roads=H.routes(require(game.ReplicatedStorage.Shared.Catalog).locations)
local mission=event:GetAttribute("Mission")
local webb=event:GetAttribute("Webb")
local ranch=event:GetAttribute("Ranch")
local road=if ranch then roads[15] elseif webb then roads[3] elseif mission or ranch then roads[1] elseif pass then roads[10] elseif west then roads[8] else H.mineral()
 local duration,speed=if ranch then 46 elseif pass then 42 else 25,88
 local start=road.d-duration*speed
 local function position(t)
  local x,z=H.sample(road,start+t*speed)
  return Vector3.new(x,6,z)
 end
 local focus=Instance.new("Part")
 focus.Transparency=1
 focus.Anchored=true
 focus.CanCollide=false
 focus.CanQuery=false
 focus.CanTouch=false
 focus.Position=position(0)
 focus.Parent=workspace
 player.ReplicationFocus=focus
 task.wait(4)
 local now=workspace:GetServerTimeNow()+1
 event:FireClient(player,now,start,duration,speed)
 while focus.Parent do
  local t=math.clamp(workspace:GetServerTimeNow()-now,0,duration)
  focus.Position=position(t)
  if t>=duration then break end
  task.wait(.05)
 end
end)
]==])
 add("LocalScript",game.StarterPlayer.StarterPlayerScripts,[==[
local event=game.ReplicatedStorage:WaitForChild("_ResortStreaming")
local run=game:GetService("RunService")
local stats=game:GetService("Stats")
local H=require(game.ReplicatedStorage.Shared.Highways)
local west=event:GetAttribute("Mine")
local pass=event:GetAttribute("Divide")
local roads=H.routes(require(game.ReplicatedStorage.Shared.Catalog).locations)
local mission=event:GetAttribute("Mission")
local webb=event:GetAttribute("Webb")
local ranch=event:GetAttribute("Ranch")
local road=if ranch then roads[15] elseif webb then roads[3] elseif mission or ranch then roads[1] elseif pass then roads[10] elseif west then roads[8] else H.mineral()
event.OnClientEvent:Connect(function(now,start,duration,speed)
 local r={ok=false,route=if webb then "Webb Airfield" elseif mission or ranch then "Mission San Saba" elseif pass then "Fort Phantom" elseif west then "Rust-Maw" else "Fort Worth",seconds=duration,speed=speed,samples=0,groundMiss=0,peakMB=0}
 local frames={}
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Include
 local sample=0
 run:BindToRenderStep("ResortSurvey",Enum.RenderPriority.Last.Value,function(dt)
  local t=workspace:GetServerTimeNow()-now
  local distance=start+math.clamp(t,0,duration)*speed
  local x,z,dx,dz=H.sample(road,distance)
  local p=Vector3.new(x,6,z)
  -- Use the road tangent at arrival, where a forward sample would coincide with p.
  local dir=Vector3.new(dx,0,dz)
  if distance+36<road.d then
   local u,v=H.sample(road,distance+36)
   dir=Vector3.new(u-x,0,v-z).Unit
  end
  local cam=workspace.CurrentCamera
  cam.CameraType=Enum.CameraType.Scriptable
  cam.CFrame=CFrame.lookAt(p,p+dir)
  cam.Focus=CFrame.new(p+dir*50)
  if t<0 then return end
  table.insert(frames,dt)
  if t>=sample or t>=duration then
   sample=t+.2
   r.samples+=1
   local mb=math.round(stats:GetTotalMemoryUsageMb())
   if r.tagsEnabled~=false then
    local ok,terrainMB=pcall(function()
     return stats:GetMemoryUsageMbForTag(Enum.DeveloperMemoryTag.TerrainVoxels)
    end)
    r.tagsEnabled=ok
    if ok then
     r.terrainStartMB=r.terrainStartMB or terrainMB
     r.terrainPeakMB=math.max(r.terrainPeakMB or 0,terrainMB)
     r.terrainEndMB=terrainMB
    end
   end
   r.startMB=r.startMB or mb
   r.peakMB=math.max(r.peakMB,mb)
   r.endMB=mb
   local world=workspace:FindFirstChild("Frontier")
   local floor=world and world:FindFirstChild("County surface")
   if floor then params.FilterDescendantsInstances={floor} end
   if not floor or not workspace:Raycast(p,Vector3.new(0,-10,0),params) then
    r.groundMiss+=1
    r.firstMissAt=r.firstMissAt or math.round(distance)
   end
   local city=world and world:FindFirstChild(r.route)
   local bath=city and city:FindFirstChild(if webb then "HANGAR C" elseif mission or ranch then "QUARANTINE" elseif pass then "RADAR PLOT" elseif west then "SLAG MILL" else "PUMP HOUSE")
   r.cityLoaded=bath~=nil and bath:FindFirstChildWhichIsA("BasePart",true)~=nil
   if r.cityLoaded and not r.firstCityAt then r.firstCityAt=math.round(distance) end
  end
  if t>=duration then
   run:UnbindFromRenderStep("ResortSurvey")
   table.sort(frames)
   r.frames=#frames
   r.p50ms=math.round(frames[math.ceil(#frames*.50)]*10000)/10
   r.p95ms=math.round(frames[math.ceil(#frames*.95)]*10000)/10
   r.deltaMB=r.endMB-r.startMB
   r.ok=r.samples>=75 and r.groundMiss==0 and r.cityLoaded and r.peakMB>0
   event:FireServer(r)
  end
 end)
end)
event:FireServer()
]==])
 return test:ExecuteMultiplayerTestAsync(1,"ResortStreaming")
end
local ok,result=xpcall(launch,debug.traceback)
for _,obj in objects do obj:Destroy() end
assert(ok,result)
return result
