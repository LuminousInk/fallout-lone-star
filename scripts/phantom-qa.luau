-- Run in the server context of the private QA place during Play.
assert(game.PlaceId==0 and game.RunService:IsStudio() and game.RunService:IsServer())
local shared=game.ReplicatedStorage.Shared
local H=require(shared.Highways)
local routes=H.routes(require(shared.Catalog).locations)
local ranch=workspace:GetAttribute("RanchBounds")
local field=workspace:GetAttribute("WebbBounds")
local bounds=workspace:GetAttribute("PhantomBounds")
local terrain=workspace.Terrain
local report={samples=0,exits=0,raised=0,crossings=0,blocked=0,maxGradeHeight=-100,
 columns=terrain:GetAttribute("PhantomColumns"),peak=terrain:GetAttribute("PhantomPeak")}
local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Include
params.FilterDescendantsInstances={terrain,workspace.Frontier["County surface"]}
local function height(x,z)
 local hit=workspace:Raycast(Vector3.new(x,300,z),Vector3.new(0,-310,0),params)
 assert(hit,"No ground")
 return hit.Position.Y
end
report.cityColumns=terrain:GetAttribute("ResortColumns")
report.cityPeak=terrain:GetAttribute("ResortPeak")
report.writeSeconds=terrain:GetAttribute("DistrictWriteSeconds")
local resort=H.mineral()
for t=0,resort.d,5 do
 local x,z,dx,dz=H.sample(resort,t)
 for side=-1,1 do
  local y=height(x+side*dz*12,z-side*dx*12)
  if math.abs(y)>.14 then report.blocked+=1 end
  report.samples+=1
 end
end
local function inside(x,z)
 return (x>bounds.Min.X and x<bounds.Max.X and z>bounds.Min.Y and z<bounds.Max.Y)
   or (ranch and x>ranch.Min.X and x<ranch.Max.X and z>ranch.Min.Y and z<ranch.Max.Y)
   or (field and x>field.Min.X and x<field.Max.X and z>field.Min.Y and z<field.Max.Y)
end
-- Expansion of the western survey rectangle now crosses the original
-- 2048-stud native yard. Track its own sand skin separately from the
-- flat county tiles. The yard layer uses a half-cell density.
report.yardSamples=0
report.yardRelief=0
report.yardOutsideCountyTolerance=0
local function check(x,z,approach)
 if not approach and not inside(x,z) then return end
 local y=height(x,z)
 if math.abs(x)<1024 and math.abs(z)<1024 then
  report.yardSamples+=1
  report.yardRelief=math.max(report.yardRelief,math.abs(y))
  if math.abs(y)>.14 then report.yardOutsideCountyTolerance+=1 end
  return
 end
 report.samples+=1
 report.maxGradeHeight=math.max(y,report.maxGradeHeight)
 if math.abs(y)>.14 then report.blocked+=1 end
end
local draw=H.divide(routes)
report.drawLength=math.round(draw.d)
report.drawSamples=0
local hitbox=OverlapParams.new()
hitbox.FilterType=Enum.RaycastFilterType.Include
hitbox.FilterDescendantsInstances={workspace.Frontier}
hitbox.RespectCanCollide=true
for t=0,draw.d,3 do
 local x,z,dx,dz=H.sample(draw,t)
 assert(#workspace:GetPartBoundsInBox(CFrame.new(x,3,z),Vector3.new(5,5,5),hitbox)==0,"blocked north cut")
 for side=-1,1 do
  check(x+side*dz*4,z-side*dx*4)
  report.drawSamples+=1
 end
end
local native=require(game.ServerScriptService.Game.Phantom)
local crater=require(game.ServerScriptService.Game.MapLayout).west.crater
report.exitGrades={}
for index,e in crater.exits do
 local worst=0
 for side=-6,6,3 do
  local previous
  for d=0,148,4 do
   local ground=height(crater.x+e.dx*d-e.dz*side,crater.z+e.dz*d+e.dx*side)
   if previous then worst=math.max(worst,math.abs(ground-previous)/4) end
   previous=ground
  end
 end
 table.insert(report.exitGrades,worst)
 assert(worst<=.75,"Crater exit grade "..index.." at "..worst)
end
report.missionSamples=0
local mission=require(shared.Catalog).locations[2]
for dx=-75,45,5 do
 for dz=-115,40,5 do
  check(mission.x+dx,mission.z+dz)
  report.missionSamples+=1
 end
end
local wash=H.wash()
for _,crossing in H.fords(routes,wash) do
 for x=-12,12,4 do
  for z=-12,12,4 do
   assert(math.abs(height(crossing.x+x,crossing.z+z))<.14,"buried crossing")
  end
 end
end
for z=-3000,-1130,4 do
 local x=native.arroyo(z)
 check(x,z)
end
local webb=require(shared.Catalog).locations[4]
report.webbSamples=0
for x=-235,65,5 do
 for z=-135,125,5 do
  check(webb.x+x,webb.z+z)
  report.webbSamples+=1
 end
end
for z=1300,3310,5 do check(native.swale(z),z) end
local previous=0
report.mineRise=0
for x=-6640,-5752,4 do
 local y=height(x,native.draw(x))
 report.mineRise=math.max(report.mineRise,math.abs(y-previous))
 previous=y
end
assert(report.mineRise<1,"rough mine exit")
for dx=-165,105,5 do
 for dz=-135,105,5 do check(-5600+dx,-5200+dz) end
end
for _,r in routes do
 for t=0,r.d,5 do
  local x,z,dx,dz=H.sample(r,t)
  for side=-1,1 do check(x+side*dz*r.w/2,z-side*dx*r.w/2,r.from==1 and t>=270 and t<=1480) end
 end
end
for _,p in H.excursions(routes) do
 for j=2,#p.nodes do
  local a,b=p.nodes[j-1],p.nodes[j]
  for i=0,10 do check(a.x+(b.x-a.x)*i/10,a.z+(b.z-a.z)*i/10) end
 end
end
for t=3650,5150,30 do
 local x,z,dx,dz=H.sample(routes[5],t)
 for side=-1,1,2 do
  local y,pass=0,true
  for d=4,116,4 do
   local g=height(x+dz*d*side,z-dx*d*side)
   if math.abs(g-y)>3 then pass=false end
   y=g
  end
  report.exits+=1
  if y>4 then report.raised+=1 end
  if pass then report.crossings+=1 end
 end
end
report.ok=report.yardOutsideCountyTolerance==0 and report.samples>1000 and report.blocked==0 and report.raised>40 and report.crossings>=report.exits*.5
return game.HttpService:JSONEncode(report)
