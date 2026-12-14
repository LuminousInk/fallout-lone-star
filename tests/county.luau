local County=require("../src/server/County")
local c=require("../src/shared/Catalog")
local p=County.plan(c.locations)
local longest,total=0,0
assert(#p.roads==17)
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
