-- Server-side accelerated road test. No players or campaign state are moved.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsServer() and game.PlaceId==0 and workspace:GetAttribute("Booted"))
local shared=game.ReplicatedStorage.Shared
local locations=require(shared.Catalog).locations
local Road=require(shared.Road)
local Drive=require(game.ServerScriptService.Game.Drive)
local V=Vector3.new
local function point(i) return V(locations[i].x,0,locations[i].z) end
local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Include
params.FilterDescendantsInstances={workspace.Terrain,workspace.Frontier["County surface"]}
local report={passes=0,problems={},studs=0,samples=0,longest=0}
for _,row in Road.slots do
 local car={m=Instance.new("Model"),key=row.key,turn=0,throttle=1}
 Drive.attach(car,row)
 local physics=Drive.new({car},car.m)
 local function leg(a,b,label)
  local length=(b-a).Magnitude
  car.cf=CFrame.lookAt(a,b)
  car.speed=0 car.fuel=100 car.condition=100
  for k=1,5000 do
   car.last=os.clock()
   physics.tick(car,.08,.0045)
   local pos=car.cf.Position
   if car.speed==0 then
    table.insert(report.problems,row.key..label.." blocked "..tostring(pos))
    return
   end
   if k%2==0 then
    local hit=workspace:Raycast(pos+V(0,120,0),V(0,-130,0),params)
    report.samples+=1
    if not hit or math.abs(hit.Position.Y)>1 then
     table.insert(report.problems,row.key..label.." terrain "..tostring(pos))
     return
    end
   end
   if (pos-a).Magnitude>=length then
    report.passes+=1
    report.studs+=math.round(length)
    report.longest=math.max(report.longest,k*.08)
    return
   end
  end
  error("route timeout")
 end
 local function pair(a,b,label)
  leg(a,b,label.." outbound")
  leg(b,a,label.." return")
 end
 for i=2,9 do
  local p=point(i)
  local start=if i==5 then V(191,0,102.4) elseif i==8 then V(117,0,93) else p.Unit*225
  pair(start,p-p.Unit*95," spoke "..i)
 end
 local ring={2,9,6,3,5,7,4,2}
 for i=2,#ring do
  local a,b=point(ring[i-1]),point(ring[i])
  pair(a-a.Unit*95,b-b.Unit*95," rim "..i)
 end
 for _,i in {5,7} do
  local a,b=point(8),point(i)
  pair(a-a.Unit*95,b-b.Unit*95," I-20 "..i)
 end
 car.m:Destroy()
end
local plan=require(game.ServerScriptService.Game.County).plan(locations)
local query=OverlapParams.new()
query.FilterType=Enum.RaycastFilterType.Include
query.FilterDescendantsInstances={workspace.Frontier}
query.RespectCanCollide=true
report.washSegments=0
for i=2,#plan.wash do
 local a,b=plan.wash[i-1],plan.wash[i]
 local x,z=V(a.x,4,a.z),V(b.x,4,b.z)
 local box=CFrame.lookAt((x+z)*.5,z)
 for _,o in workspace:GetPartBoundsInBox(box,V(14,6,(x-z).Magnitude+12),query) do
  table.insert(report.problems,"wash "..i.." blocked by "..o:GetFullName())
 end
 report.washSegments+=1
end
report.ok=report.washSegments>0 and report.passes==68 and #report.problems==0
return game:GetService("HttpService"):JSONEncode(report)
