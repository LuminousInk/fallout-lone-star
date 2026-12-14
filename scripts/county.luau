-- Server-side accelerated road test. No players or campaign state are moved.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsServer() and game.PlaceId==0 and workspace:GetAttribute("Booted"))
local shared=game.ReplicatedStorage.Shared
local locations=require(shared.Catalog).locations
local Road=require(shared.Road)
local Drive=require(game.ServerScriptService.Game.Drive)
local V=Vector3.new
local Highways=require(shared.Highways)
local plan=require(game.ServerScriptService.Game.County).plan(locations)
local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Include
params.FilterDescendantsInstances={workspace.Terrain,workspace.Frontier["County surface"]}
local report={maxDeviation=0,passes=0,problems={},studs=0,samples=0,longest=0}
local sections=0
for _,road in plan.roads do sections+=#road.parts end
report.drifts=0
report.cobbles=0
for _,p in workspace.Frontier["Farm roads"]:GetDescendants() do
 if not p:IsA("BasePart") then continue end
 assert(p.Material~=Enum.Material.Asphalt)
 if p.Name=="Wind drift" then
  assert(not p.CanCollide and not p.CanQuery and p.Material==Enum.Material.Sand)
  report.drifts+=1
 elseif p.Name=="Old cobbles" then
  assert(p.Material==Enum.Material.Cobblestone and not p.CanCollide)
  report.cobbles+=1
 end
end
assert(report.drifts==sections and report.cobbles>=sections)
local wash={parts={},d=0,w=math.huge}
for i=2,#plan.wash do
 local a,b=plan.wash[i-1],plan.wash[i]
 local dx,dz=b.x-a.x,b.z-a.z
 local d=math.sqrt(dx*dx+dz*dz)
 table.insert(wash.parts,{x=a.x,z=a.z,dx=dx/d,dz=dz/d,t=wash.d,d=d})
 wash.d+=d
 wash.w=math.min(wash.w,a.width,b.width)
end
report.washDrives=0
report.cityDrives=0
report.bankSections=#plan.banks
report.crossings=#plan.fords
for _,row in Road.slots do
 local car={m=Instance.new("Model"),key=row.key,turn=0,throttle=1}
 Drive.attach(car,row)
 local physics=Drive.new({car},car.m)
 local function leg(r,index,direction)
  local entry=r.entry or 0
  local length=r.d-entry
  local label=" road "..index.." direction "..direction
  local function sample(progress)
   local t=if direction==1 then entry+progress else r.d-progress
   local x,z,dx,dz=Highways.sample(r,t)
   return V(x,0,z),V(dx,0,dz)*direction
  end
  local a,heading=sample(0)
  car.cf=CFrame.lookAt(a,a+heading)
  car.speed=0 car.fuel=100 car.condition=100
  local progress=0
  for k=1,5000 do
   local center,tangent=sample(progress)
   local offset=car.cf.Position-center
   progress+=offset:Dot(tangent)
   local drift=math.abs(offset:Dot(V(tangent.Z,0,-tangent.X)))
   report.maxDeviation=math.max(report.maxDeviation,drift)
   if drift+row.width/2>r.w/2 then
    table.insert(report.problems,row.key..label.." off road "..drift)
    return
   end
   if progress>=length-4 then
    if r==wash then
     report.washDrives+=1
     return
    end
    if r==plan.mineral then report.cityDrives+=1 else report.passes+=1 end
    report.studs+=math.round(length)
    report.longest=math.max(report.longest,k*.08)
    return
   end
   local target=sample(progress+24)
   local localAim=car.cf:PointToObjectSpace(target)
   car.turn=math.clamp(math.atan2(localAim.X,-localAim.Z)/(.08*1.94),-1,1)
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
  end
  error("route timeout")
 end
 for i,r in plan.roads do
  leg(r,i,1)
  leg(r,i,-1)
 end
 leg(wash,"wash",1)
 leg(wash,"wash",-1)
 leg(plan.mineral,"city",1)
 leg(plan.mineral,"city",-1)
 car.m:Destroy()
end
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
report.branches=0
local branches=workspace.Frontier["Back roads"]
for _,site in plan.excursions do
 assert(branches:FindFirstChild(site.name))
 local nodes=site.nodes
 for j=2,#nodes-2 do
  local a,b=nodes[j-1],nodes[j]
  local x,z=V(a.x,4,a.z),V(b.x,4,b.z)
  for _,part in workspace:GetPartBoundsInBox(CFrame.lookAt((x+z)*.5,z),V(15,6,(x-z).Magnitude+12),query) do
   table.insert(report.problems,site.name.." access "..part:GetFullName())
  end
 end
 local apron=CFrame.lookAt(V(site.x,4,site.z),V(nodes[1].x,4,nodes[1].z))*CFrame.new(0,0,-62)
 for _,part in workspace:GetPartBoundsInBox(apron,V(40,6,40),query) do
  table.insert(report.problems,site.name.." apron "..part:GetFullName())
 end
 report.branches+=1
end
local boards=workspace.Frontier["Farm roads"]["County junctions"]
local layouts={}
report.turnouts=0
for _,m in workspace.Frontier["Palo Pinto Divide"]:GetChildren() do
 local use=m:GetAttribute("LandUse")
 if use then
  assert(m:GetAttribute("District") and m:FindFirstChildWhichIsA("BasePart"))
  layouts[use]=true
  report.turnouts+=1
 end
end
report.layoutCount=0
for _ in layouts do report.layoutCount+=1 end
assert(report.turnouts==#plan.stops and report.layoutCount>=20)
for _,lot in plan.stops do
 local a,b=V(lot.ax,4,lot.az),V(lot.x,4,lot.z)
 local length=(b-a).Magnitude-22
 local entry=CFrame.lookAt(a,b)*CFrame.new(0,0,-length/2)
 for _,o in workspace:GetPartBoundsInBox(entry,V(11,6,length),query) do
  table.insert(report.problems,"turnout "..lot.use.." blocked by "..o:GetFullName())
 end
end
local sight=RaycastParams.new()
sight.FilterType=Enum.RaycastFilterType.Include
sight.FilterDescendantsInstances={workspace.Frontier,workspace.Terrain}
sight.RespectCanCollide=true
report.approaches=0
report.turns=0
for _,a in plan.signs do
 local r=plan.roads[a.road]
 local board=boards[locations[a.gate].name.." / "..a.road]
 local x,z=Highways.sample(r,if r.id==a.gate then r.d-340 else 340)
 local eye=V(x,5,z)
 local labels={}
 for _,part in board:GetChildren() do
  assert(not part.CanCollide)
  local key=part:GetAttribute("District")
  if not key then continue end
  assert(not labels[key] and part.Lettering.Face==Enum.NormalId.Back)
  labels[key]=true
  local ray=part.Position-eye
  if part.CFrame.LookVector:Dot(ray.Unit)<.65 or workspace:Raycast(eye,ray,sight) then
   table.insert(report.problems,"obscured "..board.Name.." to "..key)
  end
  report.turns+=1
 end
 for _,row in a.rows do assert(labels[locations[row.target].key]) end
 report.approaches+=1
end
report.ok=report.cityDrives==4 and report.approaches==26 and report.turns==60 and report.washSegments>0 and report.passes==68
 and report.branches==8 and report.washDrives==4 and report.crossings==3 and #report.problems==0
return game:GetService("HttpService"):JSONEncode(report)
