local P=require("../src/server/Phantom")
local plan=require("../src/server/County").plan(require("../src/shared/Catalog").locations)
local prepare=P.prepare(plan)
local columns,high,materials,ridges=0,0,{},0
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
    local h,m=sample(x+i,z+j)
    if h>2 then
     columns+=1
     materials[m]=(materials[m] or 0)+1
     high=math.max(high,h)
    end
   end
  end
 end
end
assert(ridges>10 and columns>250000 and high>120 and high<300)
for i=1,6 do assert((materials[i] or 0)>30,"Missing material "..i) end
print("Fort Phantom",ridges,"ridges",columns,"raised columns",high,"peak")
