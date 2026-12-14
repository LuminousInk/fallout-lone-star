local County=require("../src/server/County")
local c=require("../src/shared/Catalog")
local p=County.plan(c.locations)
local caprock=require("../src/shared/Caprock")
local maxExtent=0
for index,ridge in p.ridges do
 local pieces={}
 local function check(x,z,yaw,w,d,lo,hi,tint,wedge)
  assert(lo>=0 and hi<=1 and hi>lo and w>0 and d>0)
  if wedge and lo==0 then
   local core=pieces[1]
   assert(math.abs(x+.5*d*math.sin(yaw)-core[1])<core[4]/2)
   assert(math.abs(z+.5*d*math.cos(yaw))<core[5]/2)
  end
  for i=-1,1,2 do
   for j=-1,1,2 do
    local u=x+.5*(i*w*math.cos(yaw)+j*d*math.sin(yaw))
    local v=z+.5*(j*d*math.cos(yaw)-i*w*math.sin(yaw))
    maxExtent=math.max(maxExtent,math.sqrt(u*u+v*v))
   end
  end
  table.insert(pieces,{x,z,yaw,w,d,lo,hi,tint,wedge})
 end
 caprock(index,ridge.id,true,check)
 assert(#pieces<=9 and pieces[6][7]==1)
 local n=0
 caprock(index,ridge.id,false,function(...)
  n+=1
  for k,value in {...} do assert(pieces[n][k]==value) end
 end)
 assert(n==6)
end
print("Largest ridge footprint relative to clearance radius",maxExtent)
assert(maxExtent<1)
local longest,total=0,0
local minRadius=math.huge
assert(#p.roads==17)
local uses,signatures={},{}
for i,stop in p.stops do
 uses[stop.use]=true
 if stop.belt==3 then signatures[stop.id]=stop.use end
 for j=math.max(1,i-2),i-1 do
  local prev=p.stops[j]
  assert(prev.road~=stop.road or prev.use~=stop.use,"Repeated stop "..stop.use)
 end
end
local count=0
for _ in uses do count+=1 end
assert(count>=20)
for i=2,9 do
 assert(signatures[i])
 for j=2,i-1 do assert(signatures[i]~=signatures[j]) end
end
print(count,"roadside layouts")
assert(#p.signs==26)
local turns=0
for _,a in p.signs do
 local seen={}
 local incoming=p.roads[a.road]
 local x,z=a.x-a.dz*(incoming.w/2+14),a.z+a.dx*(incoming.w/2+14)
 for i,road in p.roads do
  if i==a.road then continue end
  for _,s in road.parts do
   local t=math.clamp((x-s.x)*s.dx+(z-s.z)*s.dz,0,s.d)
   local dist=math.sqrt((x-s.x-t*s.dx)^2+(z-s.z-t*s.dz)^2)
   assert(dist>road.w*.5+12,"Sign projects into another road")
  end
 end
 for _,row in a.rows do
  assert(row.target~=a.gate and row.target~=incoming.id and row.target~=incoming.from and not seen[row.target])
  seen[row.target]=row
  turns+=1
 end
 for _,r in p.roads do
  if r==incoming then continue end
  if r.from~=a.gate and r.id~=a.gate then continue end
  local forward=r.from==a.gate
  local row=assert(seen[if forward then r.id else r.from])
  assert(row.dirt==(r.w==17))
  local s=if forward then r.parts[1] else r.parts[#r.parts]
  local dx,dz=if forward then s.dx else -s.dx,if forward then s.dz else -s.dz
  local toward=incoming.id==a.gate
  local t=if toward then incoming.parts[#incoming.parts] else incoming.parts[1]
  local yaw=math.atan2(t.dz,t.dx)+row.yaw+(if toward then 0 else math.pi)
  assert(math.cos(yaw)*dx+math.sin(yaw)*dz>.9999,"Arrow disagrees with exit")
 end
end
print(#p.signs,"approaches",turns,"signed turns")
for i,s in p.roads do
 local last=if i<=8 then 800 else 0
 total+=s.d
 for _,lot in p.stops do
  if lot.road==i then
   longest=math.max(longest,lot.t-last)
   last=lot.t
  end
 end
 longest=math.max(longest,s.d-last)
 local first,final=s.parts[1],s.parts[#s.parts]
 local chord=math.sqrt((first.x-final.u)^2+(first.z-final.v)^2)
 assert(s.d>chord*1.01,"Direct road "..i)
 for j=2,#s.parts do
  local a,b=s.parts[j-1],s.parts[j]
  assert(a.u==b.x and a.v==b.z)
  local angle=math.acos(math.clamp(a.dx*b.dx+a.dz*b.dz,-1,1))
  local radius=(math.min(46,a.d)+b.d)*.5/math.max(.000001,angle)
  assert(radius>180,"Tight corner on road "..i.." at segment "..j)
  minRadius=math.min(minRadius,radius)
  assert(math.tan(angle*.5)*s.w<5,"Open pavement seam")
 end
end
print("Minimum sampled radius",minRadius)
-- The only intentional joins between county routes are their common gates.
-- A crossing between control points would otherwise slip through the drive test.
local function side(a,x,z)
 return (x-a.x)*a.dz-(z-a.z)*a.dx
end
for i,a in p.segments do
 for j=i+2,#p.segments do
  local b=p.segments[j]
  if math.abs(a.x-b.x)>a.d+b.d or math.abs(a.z-b.z)>a.d+b.d then continue end
  assert(side(a,b.x,b.z)*side(a,b.u,b.v)>=-1e-5 or side(b,a.x,a.z)*side(b,a.u,a.v)>=-1e-5,
   "Unplanned crossing at "..a.x..", "..a.z)
 end
end
for _,s in p.segments do
 for _,list in {p.stops,p.ridges} do
  for _,q in list do
   local t=math.clamp((q.x-s.x)*s.dx+(q.z-s.z)*s.dz,0,s.d)
   local dist=math.sqrt((q.x-s.x-t*s.dx)^2+(q.z-s.z-t*s.dz)^2)
   assert(dist>(q.r or 57)+s.w/2+19.99)
  end
 end
end
print(#p.roads,"roads",math.round(total),"studs",#p.ridges,"ridges",#p.stops,"turnouts",math.ceil(longest),"max spacing")
assert(#p.stops>=85 and longest<1200)
local distance=0
for i,q in p.wash do
 assert(math.max(math.abs(q.x),math.abs(q.z))<c.countyHalf-90)
 for _,r in p.ridges do
  assert((q.x-r.x)^2+(q.z-r.z)^2>=(r.r+90)^2)
 end
 if i>1 then
  local a=p.wash[i-1]
  local d=math.sqrt((q.x-a.x)^2+(q.z-a.z)^2)
  assert(d>1 and d<160)
  distance+=d
 end
end
assert(distance>14000)
print(math.round(distance),"studs of seasonal wash")
local highways=require("../src/shared/Highways")
assert(#p.fords==3)
for i,cross in p.fords do
 local x,z=highways.sample(p.roads[cross.road],cross.t)
 assert(math.abs(x-cross.x)+math.abs(z-cross.z)<.01)
 assert(cross.sine>.65 and (i==1 or cross.station>p.fords[i-1].station+500))
end
local coverage={0,0,0}
for _,b in p.banks do
 assert(b.toe>=20 and b.height>0 and b.depth>0)
 coverage[b.zone]+=1
end
for _,n in coverage do assert(n>75) end
print(#p.banks,"bank sections",#p.fords,"crossings")
assert(#p.excursions==8)
for i,site in p.excursions do
 local x,z=highways.sample(p.roads[i],site.station)
 local d=math.sqrt((x-site.x)^2+(z-site.z)^2)
 assert(x==site.nodes[1].x and z==site.nodes[1].z and d>=370 and d<=500)
 for _,q in site.nodes do
  for _,r in p.ridges do
   assert((q.x-r.x)^2+(q.z-r.z)^2>(r.r+12)^2,site.name)
  end
 end
end
