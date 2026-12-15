local P=require("../src/server/Phantom")
local plan=require("../src/server/County").plan(require("../src/shared/Catalog").locations)
local prepare=P.prepare(plan)
local columns,high,materials,ridges=0,0,{},0
local bounds=require("../src/server/MapLayout").west.bounds
local original,pale,cut,retained=0,0,0,0
for _,p in plan.ridges do if P.contains(p) then ridges+=1 end end
for x=P.west,P.east-128,128 do
 for z=P.north,P.south-128,128 do
  local sample=prepare(x+64,z+64)
  local east=prepare(x+192,z+64)
  local south=prepare(x+64,z+192)
  for i=2,126,4 do
   assert(sample(x+128,z+i)==east(x+128,z+i),"east seam")
   assert(sample(x+i,z+128)==south(x+i,z+128),"south seam")
   for j=2,126,4 do
    local h,m,exposed=sample(x+i,z+j)
    if exposed then
     local u,v=x+i,z+j
     assert(math.min(u-bounds[1],v-bounds[2],bounds[3]-u,bounds[4]-v)>8,"rock bed painted up to tile boundary")
    end
    if h>2 then
     if exposed and (m==4 or m==6) then
      local u,v,y=x+i,z+j,math.ceil(h/4-.56)
      local phase=(y+u/236-v/184)%19
      local bed=P.bed(u,v,y)
      if phase>8 and phase<10 then
       original+=1
       if bed==6 then cut+=1 else retained+=1 end
      end
      if bed==2 then
       pale+=1
       assert(phase>=7 and phase<=11,"silt outside its geological bed")
      end
      assert(bed==2 or bed==3 or bed==6 or bed==7,"invalid cliff material")
     end
     columns+=1
     materials[m]=(materials[m] or 0)+1
     high=math.max(high,h)
    end
   end
  end
 end
end
assert(ridges>10 and columns>250000 and high>120 and high<300)
assert(original>100 and cut>original*.2 and retained>original*.15 and pale<original*.85,"western seam coverage")
print("Western rock samples before slope filtering",original,"original",pale,"weathered",cut,"cut",retained,"retained")
for i=1,7 do assert((materials[i] or 0)>30,"Missing material "..i) end
print("Fort Phantom",ridges,"ridges",columns,"raised columns",high,"peak")
-- Leave a twelve-stud walking lane through the western cut and verify
-- that there is a real sandstone rim on both sides of the draw.
local function ground(x,z)
 local sample=prepare(math.floor(x/128)*128+64,math.floor(z/128)*128+64)
 return sample(x,z)
end
local flanks=0
for x=-6624,-5780,4 do
 local z=P.draw(x)
 for dz=-6,6,3 do assert(ground(x,z+dz)==0,"buried mill cut") end
 if ground(x,z-125)>16 and ground(x,z+125)>16 then flanks+=1 end
end
assert(flanks>=70,"lost ravine relief")
for x=-5765,-5495,4 do
 for z=-5335,-5095,4 do assert(ground(x,z)==0,"buried mill yard") end
end
print("Rust-Maw dry cut",flanks,"cross sections with two raised banks")
local H=require("../src/shared/Highways")
local pass=plan.divide
local elevated=0
for d=0,pass.d,4 do
 local x,z,dx,dz=H.sample(pass,d)
 for offset=-4,4,2 do
  assert(ground(x+offset*dz,z-offset*dx)==0,"blocked saddle")
 end
 if ground(x+dz*100,z-dx*100)>12 and ground(x-dz*100,z+dx*100)>12 then elevated+=1 end
end
assert(elevated>80,"lost saddle flanks")
print("North divide",math.round(pass.d),"stud cut",elevated,"enclosed sections")
-- The exposed north wall above the mission gives way to a low saddle.
local highest=0
for z=-3000,-1130,4 do
 local x=P.arroyo(z)
 for k=-5,5,5 do assert(ground(x+k,z)<.01,"arroyo obstructed") end
 highest=math.max(highest,ground(x+145,z))
end
assert(highest>44,"missing mission bluff")
for x=-75,45,5 do
 for z=-115,40,5 do
  assert(ground(plan.mission.x+x,plan.mission.z+z)==0,"mission pad")
 end
end
for _,ford in plan.fords do
 for x=-12,12,4 do
  for z=-12,12,4 do assert(ground(ford.x+x,ford.z+z)==0,"ford") end
 end
end
print("San Saba",highest,"bluff height, mission pad and three ford checks passed")
-- Follow the actual wash through the first crossing. Sample the gravel
-- lane and verify that both banks rise away from the crossing.
local ford=plan.fords[1]
local station,sections=0,0
local relief={0,0}
for i=2,#plan.wash do
 local a,b=plan.wash[i-1],plan.wash[i]
 local dx,dz=b.x-a.x,b.z-a.z
 local len=math.sqrt(dx*dx+dz*dz)
 for d=0,len,6 do
  if math.abs(station+d-ford.station)>350 then continue end
  local x,z=a.x+dx*d/len,a.z+dz*d/len
  for k,side in {-1,1} do
   local u,v=dz*side/len,-dx*side/len
   assert(ground(x+u*14,z+v*14)==0,"ford lane obstructed")
   local edge=math.max(a.width,b.width)*.5+12
   if ground(x+u*(edge+26),z+v*(edge+26))>6 then relief[k]+=1 end
  end
  sections+=1
 end
 station+=len
end
assert(sections>100 and math.min(relief[1],relief[2])>30,"missing ford bank")
print("Western ford",sections,"clear cross sections",relief[1],relief[2],"raised banks")
local airfield=plan.webb
for x=-235,65,4 do
 for z=-135,125,4 do
  assert(ground(airfield.x+x,airfield.z+z)==0,"airfield or hangar buried")
 end
end
local banks=0
for z=1300,3310,4 do
 local x=P.swale(z)
 for dx=-6,6,3 do assert(ground(x+dx,z)==0,"Webb swale") end
 if ground(x-110,z)>6 and ground(x+110,z)>6 then banks+=1 end
end
assert(banks>100,"lost Webb pasture shoulders")
print("Webb",banks,"enclosed swale samples, level apron")
local left,right=ground(-6480,2130),ground(-6480,2530)
local saddle=ground(-6480,2310)
print("Webb west scarp",left,saddle,right)
assert(math.min(left,right)>saddle+25,"western notch obscured")
local ranch=plan.roads[15]
local border=0
for d=0,ranch.d,4 do
 local x,z,dx,dz=H.sample(ranch,d)
 for side=-1,1 do
  assert(ground(x+dz*side*ranch.w*.5,z-dx*side*ranch.w*.5)==0,"ranch road grade")
 end
 if z> -512 and z<1280 and (ground(x-160,z)>15 or ground(x+160,z)>15) then border+=1 end
end
assert(border>120,"empty ranch approaches")
for _,boundary in {-512,1280} do
 for x=-6000,-3970,8 do
  assert(math.abs(ground(x,boundary-.01)-ground(x,boundary+.01))<.5,"west grade seam")
 end
end
print("Ranch link",border,"raised approach samples")
local layout=require("../src/server/MapLayout").west
local impact=layout.crater
local floor,ash=ground(impact.x,impact.z)
assert(ash==8 and floor>7 and floor<20,"missing basalt basin")
assert(ground(impact.x,impact.z+impact.radius)>floor+48,"lost ejecta rim")
for i,e in impact.exits do
 local grade=0
 for side=-6,6,3 do
  local prev=nil
  for d=0,148,4 do
   local h=ground(impact.x+e.dx*d-e.dz*side,impact.z+e.dz*d+e.dx*side)
   if prev then grade=math.max(grade,math.abs(h-prev)/4) end
   prev=h
  end
 end
 print("Impact exit",i,"peak grade",grade)
 assert(grade<=.75,"steep impact exit")
end
