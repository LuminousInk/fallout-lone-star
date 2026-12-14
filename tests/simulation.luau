--!strict
local C=require("../src/shared/Catalog")
local R=require("../src/shared/Rules")
local samples=0
for seed=1,2000 do
 math.randomseed(seed)
 local t,b=R.town(),{}
 t.faction=seed%8
 t.allies=if t.faction>0 then 2^(t.faction-1) else 0
 t.reactorTier=seed%5 t.generator=t.reactorTier>=2 t.shed=t.reactorTier>=1 t.pop=seed%11 t.market=t.pop>0 t.compact=seed%3 t.refuge=seed%3
 t.job=seed%4+1
 local tech=math.random(3,16)
 local radius=R.radius(t)
 for j=1,38 do
  local id,x,z,r=math.random(18),math.random(-radius,radius),math.random(-radius,radius),math.random(0,3)
  if R.legal(C.buildings,b,id,x,z,r,radius) then
   local w,d=R.dim(C.buildings[id],r)
   for _,cx in {x-w/2,x+w/2} do
    for _,cz in {z-d/2,z+d/2} do assert(cx*cx+cz*cz<=radius*radius) end
   end
   local row={id=id,x=x,z=z,r=r,uid=j,tier=math.random(3),off=math.random()<.15}
   table.insert(b,row)
   assert(not R.legal(C.buildings,b,id,x,z,r,radius))
  end
 end
 for phase=1,3 do
  t.phase=phase
  local g=R.grid(t,b,C.buildings,tech)
  assert(g.load<=g.power and g.load<=g.demand and g.staff>=0 and g.income>=0)
  assert(g.support<=g.beds and g.support<=g.water and g.support<=g.food)
  assert(g.happiness>=0 and g.happiness<=100)
  local nextWave=R.wave(seed,phase,#b)
  assert(#nextWave<=81 and #nextWave>=8)
  t.pop=math.max(1,math.min(g.support,t.pop+1))
  samples+=1
 end
end
print("PASS simulation",samples,"town states, 2000 settlement layouts")
