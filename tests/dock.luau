local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local env={}
for _,k in {"Instance","Vector2","Vector3","CFrame","Color3","UDim2"} do env[k]=rb[k] end
env.Enum=setmetatable({}, {__index=function(_,k)
 if k=="Font" then return nil end
 return rb.Enum[k]
end})
local yard=luau.load(fs.readFile("src/server/Yard.luau"),{environment=env,debugName="Yard"})()
local model=rb.Instance.new("Model")
local function layer(name)
 local l=rb.Instance.new("Folder") l.Name=name l.Parent=model return l
end
local engine,live,boost=layer("No. 6"),layer("Live"),layer("Overdrive")
local cf=rb.CFrame.new(0,.673,-151)
yard.engine(engine,live,boost,cf)
local wheels,parts,solids=0,0,0
local min,max=math.huge,-math.huge
for _,p in model:GetDescendants() do
 if p:IsA("BasePart") then
  parts+=1
  if p.CanCollide then solids+=1 end
  assert(p.Anchored)
  if p.Name=="Driving wheel" then
   wheels+=1
   assert(math.abs(p.CFrame.Position.Y-p.Size.Y/2-.673)<.01)
  end
  for _,i in {-1,1} do for _,j in {-1,1} do for _,k in {-1,1} do
   local v=p.CFrame*rb.Vector3.new(p.Size.X*i/2,p.Size.Y*j/2,p.Size.Z*k/2)
   assert(math.abs(v.X)<10 and v.Y<26 and v.Y>.55 and v.Z > -195 and v.Z < -103,p.Name.." "..tostring(v))
   min=math.min(min,v.Z) max=math.max(max,v.Z)
  end end end
 elseif p:IsA("Light") or p:IsA("Smoke") then assert(not p.Enabled) end
end
assert(wheels==18 and parts<=550 and solids<=16 and max-min>78)
assert(#live:GetChildren()==7 and #boost:GetChildren()==2)
print("PASS dock clearance, wheel contact and staged fixtures",parts,solids,max-min)
local R=require("../src/shared/Rules")
local plan=require("../src/shared/TrackPlan")
local depot=yard.build(rb.Instance.new("Folder"),R.wrecks,true,R.feeder,plan)
assert(depot:GetAttribute("FloorArea")>=18000)
assert(depot:GetAttribute("PitDiameter")>max-min)
local bays,exits,cars=1,0,0
local shed=depot["Engine shed"]
local road=depot["Freight ladder"]
local layers={["Rail foot"]=0,["Rail web"]=0,["Rail"]=0,["Rail head"]=0}
for _,p in depot:GetDescendants() do
 if layers[p.Name] and (p:IsDescendantOf(road) or p.Parent==shed or p.Parent==depot.Turntable) then
  layers[p.Name]+=1
  if p.Name=="Rail foot" then assert(p.Size.X>.5)
  elseif p.Name=="Rail web" then assert(p.Size.X<.12)
  else assert(p.Size.X>.24 and p.Size.X<.3) end
 end
end
assert(layers["Rail foot"]==layers["Rail web"] and layers["Rail web"]==layers.Rail+layers["Rail head"])
local function checkRoad(name,x1,z1,x2,z2,dx,dz,tx,tz)
 local points={}
 for _,p in road[name]:GetChildren() do
  if p.Name=="Rail" then
   local along=p.CFrame.LookVector*((p.Size.Z-.021)*.5)
   local surface=p.CFrame.Position+p.CFrame.UpVector*p.Size.Y*.5
   table.insert(points,{surface-along,surface+along})
  end
 end
 assert(#points>=2 and #points%2==0)
 local function near(a,b) return (a-b).Magnitude<.005 end
 for k=1,#points,2 do
  local a,b=points[k],points[k+1]
  if k>1 then
   assert(near(points[k-2][2],a[1]) and near(points[k-1][2],b[1]),"open joint "..name)
  end
  for j=1,2 do assert(math.abs((a[j]-b[j]).Magnitude-2*plan.halfGauge)<.005) end
 end
 local first,last=points[1],points[#points-1]
 assert(near((first[1]+points[2][1])*.5,rb.Vector3.new(x1,if name=="Apron" then .679 else .395,z1)),name)
 assert(near((last[2]+points[#points][2])*.5,rb.Vector3.new(x2,.395,z2)),name)
 assert((first[2]-first[1]).Unit:Dot(rb.Vector3.new(dx,0,dz))>.997,name)
 assert((last[2]-last[1]).Unit:Dot(rb.Vector3.new(tx,0,tz))>.997,name)
end
checkRoad("Apron",0,1,0,13,0,1,0,1)
checkRoad("Shop lead",0,13,43,56,0,1,1,0)
checkRoad("Through line",-76,56,76,56,1,0,1,0)
assert(#plan.buffers==6 and plan.spacing>19)
local dx,dz=math.cos(plan.angle),math.sin(plan.angle)
for i,stop in plan.buffers do
 local toe=-280+(i-1)*52
 local x,z=toe+90*dz,56+90*(1-dx)
 checkRoad("Points "..i,toe,56,x,z,1,0,dx,dz)
 checkRoad("Freight "..i,x,z,stop[1],stop[2],dx,dz,dx,dz)
 if i>1 then
  local prev=plan.buffers[i-1]
  assert(math.abs((stop[1]-prev[1])*dz-(stop[2]-prev[2])*dx-plan.spacing)<.01)
 end
end
local bridge,rails=0,0
for _,part in depot.Turntable:GetChildren() do
 if part.Name=="Rail" then
  bridge+=1
  assert(math.abs(math.abs(part.CFrame.X)-plan.halfGauge)<.002 and part.Size.Z==90)
  local top=part.CFrame.Y+part.Size.Y/2
  local south=rb.Vector3.new(part.CFrame.X,top,1)
  local north=rb.Vector3.new(part.CFrame.X,top,-89)
  local connected,aligned=false,false
  for _,p in road.Apron:GetChildren() do
   if p.Name=="Rail" then
    local endAt=p.CFrame*rb.Vector3.new(0,p.Size.Y/2,(p.Size.Z-.021)/2)
    if (endAt-south).Magnitude<.004 then connected=true end
   end
  end
  for _,p in shed:GetChildren() do
   if p.Name=="Rail head" then
    local endAt=p.CFrame*rb.Vector3.new(0,p.Size.Y/2,p.Size.Z/2)
    if (endAt-north).Magnitude<.004 then aligned=true end
   end
  end
  assert(connected and aligned,"Gap between turntable, dock and shop lead")
 end
end
for _,part in shed:GetChildren() do
 if part.Name=="Rail head" then
  rails+=1
  local p=part.CFrame:PointToObjectSpace(rb.Vector3.new(0,0,-44))
  assert(math.abs(math.abs(p.X)-plan.halfGauge)<.003)
 end
end
assert(bridge==2 and rails==18 and not road:FindFirstChild("Heavy rail",true))
for _,p in engine:GetChildren() do
 if p.Name=="Driving wheel" then
  assert(math.abs(math.abs(p.CFrame.X)-plan.halfGauge)<p.Size.X/2)
 end
end
local headers,piers=0,0
for _,p in shed:GetChildren() do
 if p.Name=="Portal lintel" then headers+=1 assert(p.Material==rb.Enum.Material.Concrete and p.CanCollide) end
 if p.Name=="Pier" then piers+=1 assert(p.Size.X>=2.5 and p.Material==rb.Enum.Material.Concrete) end
end
assert(headers==9 and piers==50 and depot["Switch cabin"] and depot["Water tower"])
print("PASS single track on bridge and all nine bays, six parallel freight tracks, continuous joints, gauge, portals and 50 piers")
do
 local groups={Runway={},Corbel={},Carrier={},Chock={},Tread={}}
 for _,p in shed:GetChildren() do
  local bin=groups[p.Name]
  if bin then table.insert(bin,p) end
 end
 assert(#groups.Runway==2 and #groups.Corbel==4 and #groups.Carrier==2)
 for _,run in groups.Runway do
  local bases,trolleys=0,0
  for _,post in groups.Corbel do
   local p=run.CFrame:PointToObjectSpace(post.CFrame.Position)
   if math.abs(p.X)<post.Size.X/2 and math.abs(p.Z)<run.Size.Z/2 then
    assert(post.Material==rb.Enum.Material.Concrete)
    assert(math.abs(p.Y+post.Size.Y/2+.72)<.025)
    bases+=1
   end
  end
  for _,saddle in groups.Carrier do
   local p=run.CFrame:PointToObjectSpace(saddle.CFrame.Position)
   if math.abs(p.X)<.05 and math.abs(p.Z)<run.Size.Z/2 then trolleys+=1 end
  end
  assert(bases==2 and trolleys==1)
 end
 assert(#groups.Chock==12 and #groups.Tread==6)
 for _,wheel in groups.Tread do
  local sides={}
  for _,stop in groups.Chock do
   local p=wheel.CFrame:PointToObjectSpace(stop.CFrame.Position)
   if math.abs(p.X)<.05 and math.abs(p.Z)<wheel.Size.Z*.5 then
    assert(p.Y<0 and stop.Material==rb.Enum.Material.Wood)
    sides[math.sign(p.Z)]=true
   end
  end
  assert(sides[-1] and sides[1])
 end
 print("PASS bridge crane seats, four concrete supports and paired chocks for each spare wheel")
end
for _,v in shed:GetChildren() do
 if v.Name=="Stall" then
  bays+=1
  local offset=v.CFrame.Position-rb.Vector3.new(0,v.CFrame.Position.Y,-44)
  assert(math.abs(offset.Magnitude-57.13)<.02)
 end
end
for _,p in depot.Turntable:GetChildren() do if p.Name=="Access ramp" then exits+=1 end end
for _,p in depot["Dead rolling stock"]:GetChildren() do
 if p.Name=="Derailment" then
  cars+=1
  assert(R.inWreck(p.CFrame.Position.X,p.CFrame.Position.Z,1,1))
 end
end
assert(bays==9 and exits==8 and cars==7)
for x=-176,176 do assert(not R.inWreck(x,56,1,2*plan.halfGauge+.4),"blocked through line") end
local bay=depot.Shed_09
local stock=bay["Covered stock"]
assert(stock.Body.CanCollide and stock.Body.CFrame.Position.X< -110)
assert(bay.Plate.CFrame.Position.X< -98 and not bay:FindFirstChild("WestTek_TankCar_17"))
assert(bay.Stall.Enamel.Sign.Text=="09")
local matches=0
for _,v in shed:GetChildren() do
 if v.Name=="Stall" and v.Enamel.Sign.Text=="09" then
  assert(v.CFrame.Position.X< -55)
  matches+=1
 end
end
assert(matches==1)
yard.identify(depot,{orders=true,day=51,readDay=51})
assert(bay.WestTek_TankCar_17.Body.CanCollide and bay["Hand lamp"].Lens.SpotLight.Enabled)
yard.identify(depot,R.town())
assert(bay["Covered stock"].Body.CanCollide and not bay["Hand lamp"].Lens.SpotLight.Enabled)
assert(depot["No. 6"].Governor.CFrame.Position.Z< -100)
assert(depot.Turntable.Feeder.CFrame.Position.Z>0)
local box=depot.Switchboard
assert(box.Case.CanCollide and box.Case.CFrame.Position.X==R.feeder.x and box.Case.CFrame.Position.Z==R.feeder.z)
assert(R.yardObstacle(R.feeder.x,R.feeder.z,1,1) and not R.yardObstacle(0,8,12,2))
assert((R.feeder.x+R.feeder.w/2)^2+(12-R.feeder.z+R.feeder.d/2)^2<17^2)
for _,v in box:GetChildren() do
 if v:IsA("BasePart") then
  local frame,h=v.CFrame,v.Size*.5
  local xRadius=math.abs(frame.RightVector.X)*h.X+math.abs(frame.UpVector.X)*h.Y+math.abs(frame.LookVector.X)*h.Z
  assert(frame.Position.X-xRadius>7.45,v.Name)
 end
end
local condition=R.town()
yard.condition(depot,condition)
assert(box.Lens.Material==rb.Enum.Material.Glass and not box.Hood.Fault.Enabled)
condition.reactorTier=2
for _,hp in {1,599,600,601,1200} do
 condition.core=hp
 yard.condition(depot,condition)
 assert(box.Lens.Material==rb.Enum.Material.Neon and box.Hood.Fault.Enabled==(hp<600))
 assert(box.Reading.Enamel.Sign.Text==tostring(math.floor(100*(hp/1200))).."%")
 assert(math.abs(box.Hand.CFrame.Position.X-R.feeder.x+.69+math.sin(math.rad(111-222*hp/1200))*.285)<.01)
end
print("PASS feeder board, rail and lot clearance, fault state and dial sweep")
local function count(g,key)
 local n=0
 for _,p in g:GetChildren() do if p.Name==key then n+=1 end end
 return n
end
assert(count(depot.Leaks,"Pool")==4 and count(depot.Pilot,"Cot")==3)
assert(count(depot["Dead rolling stock"],"Car floor")==2 and count(depot.Homes,"Porch")==8)
assert(count(depot.Homes,"Lantern")==4 and count(depot.Homes,"Bedroll")==4)
assert(count(depot.Beacon,"Star outline")==10 and count(depot.Beacon,"Marquee")==24)
assert(count(depot.Live,"Inspection light")==2)
for _,p in depot.Live:GetChildren() do
 if p.Name=="Light mast" or p.Name=="Wire" or p.Name=="Festoon" then
  assert(math.abs(p.CFrame.X)>9,"fixture in the bridge approach")
 end
end
local badge=depot["No. 6"].Number
assert(badge.Enamel.CanvasSize.Y<=128 and badge.CFrame.Y>9.5,"road number behind plow")
assert(depot["Repair desk"].CanCollide and depot["Repair desk"].CFrame.X< -6)
assert(count(depot.Overdrive,"Vent")==2 and count(depot.Overdrive,"Riser")==2)
for _,p in depot.Overdrive:GetChildren() do
 if p.Name=="Vent" then
  assert(p.CFrame.Y>40 and p.CFrame.RightVector.Y>.99 and math.abs(p.CFrame.X)>9)
 end
end
local graphics={colors=table.create(8,"334455"),emblems=table.create(8,"A")}
local function stage(tier,patched,pop)
 local town=R.town()
 town.name="TEST" town.reactorTier=tier town.generator=tier>=2 town.shed=patched town.pop=pop
 yard.update(depot,town,graphics)
 assert(depot:GetAttribute("RoofSealed")==patched)
 for key,on in {Leaks=not patched,Patch=patched,Pilot=tier>0,Live=tier>=2,Overdrive=tier>=3,Beacon=tier>=4,Homes=pop>0} do
  for _,p in depot[key]:GetChildren() do
   assert((p.Transparency==0)==on,p.Name)
   assert(p.CanCollide==(on and (key=="Patch" or p.Name=="Porch")),p.Name)
   for _,obj in p:GetChildren() do
    if obj:IsA("Light") or obj:IsA("Smoke") then assert(obj.Enabled==on,obj.Name) end
   end
  end
 end
end
stage(0,false,0) stage(0,true,0) stage(1,true,0) stage(1,true,3)
stage(2,true,4) stage(3,true,5) stage(4,true,9) stage(2,true,0) stage(0,false,0)
print("PASS leaks, roof-only patch, pilot bunks, governor, raised stacks, beacon, coach vacancy and cold reload")
for tier=0,4 do
 local town=R.town() town.reactorTier=tier town.generator=tier>=2
 for angle=0,359 do
  local x,z=R.approach(town,math.rad(angle))
  assert(x*x+z*z>R.radius(town)^2 and not R.yardObstacle(x,z,6,6))
 end
end
print("PASS semicircle, exits, wrecks, inventory and 1,800 spawn checks",depot:GetAttribute("FloorArea"))
-- Run the same kit used for the translucent survey and live buildings.
-- Check a full standing approach, the housing envelope and temporary staging.
local structures=luau.load(fs.readFile("src/server/Structures.luau"),{environment={
 Instance=rb.Instance,Vector3=rb.Vector3,CFrame=rb.CFrame,Color3=rb.Color3,
 UDim=rb.UDim,UDim2=rb.UDim2,Enum=rb.Enum,
},debugName="Structures"})()
for _,id in {6,7} do
 local w,d=if id==6 then 12 else 14,if id==6 then 10 else 12
 local last=0
 for tier=1,3 do
  local unit=structures.create(id,rb.CFrame.identity,tier)
  local n=0
  for _,p in unit:GetDescendants() do
   if not p:IsA("BasePart") then continue end
   n+=1
   local center=p.CFrame.Position
   local half=p.Size/2
   local function flat(a) return rb.Vector3.new(math.abs(a.X),math.abs(a.Y),math.abs(a.Z)) end
   local extent=flat(p.CFrame.RightVector)*half.X+flat(p.CFrame.UpVector)*half.Y+flat(p.CFrame.LookVector)*half.Z
   assert(math.abs(center.X)+extent.X<=w/2+.002 and math.abs(center.Z)+extent.Z<=d/2+.002,p.Name)
   if p.CanCollide and center.Y+extent.Y>.51 and center.Y-extent.Y<7.19 and center.Z-extent.Z<2 then
    assert(math.abs(center.X)-extent.X>=2.2,"blocked aisle "..p.Name)
   end
  end
  assert(n>last and n<160)
  last=n
  local lot={x=0,z=0,r=0,tier=tier,assigned=true,dawns=1}
  structures.staging(unit,lot,{"",w,d},true)
  assert(unit.Staging:GetAttribute("Stage")==11)
  for _,part in unit.Staging:GetChildren() do assert(not part.CanQuery and not part.CanCollide) end
  lot.assigned=nil
  structures.staging(unit,lot,{"",w,d},false)
  assert(not unit:FindFirstChild("Staging"))
 end
 print("PASS three housing tiers, clear entry and removable staging",id,last)
end
