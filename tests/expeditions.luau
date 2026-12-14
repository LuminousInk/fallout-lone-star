--!strict
-- Deterministic long-run checks. This simulates rules, not combat AI or frame time.
local C=require("../src/shared/Catalog")
local R=require("../src/shared/Rules")
local opts={...}
local start=tonumber(opts[1]) or 1
local count=tonumber(opts[2]) or 96
local cap,days,signatures,units=0,0,0,0
local tierDays={0,0,0,0,0}
for seed=start,start+count-1 do
 math.randomseed(seed)
 local town=R.town()
 local party=1+math.floor(seed/3)%4
 local difficulty=1+seed%3
 town.difficulty=difficulty
 local p=R.player()
 R.origin(p,seed%9+1)
 local buildings={}
 local maxPopulation=0
 for day=1,60 do
  assert(town.day==day and not town.won)
  if day==2 then
   town.shed=true
   local x=if seed%2==0 then 19 else -19
   assert(R.legal(C.buildings,buildings,8,x,3,0,R.radius(town)))
   table.insert(buildings,{id=8,x=x,z=3,r=0,tier=1,uid=#buildings+1,off=false})
   assert(R.prime(town,buildings))
  end
  if day>=3 then
   town.claimed[math.random(2,#C.locations)]=true
   if town.claimed[5] and not town.generator then
    town.generator=true town.reactorTier=2
    assert(R.legal(C.buildings,buildings,17,0,54,0,R.radius(town)))
    table.insert(buildings,{id=17,x=0,z=54,r=0,tier=1,uid=#buildings+1,off=false})
   end
   local choice=math.random(1,7)
   p.stats[choice]=10
   local f=C.factions[choice]
   if R.sponsor(town,f,p) then
    assert(R.sign(town,f))
    signatures+=1
   end
   assert(R.allyCount(town)<=4)
   for k=1,7 do if R.allied(town,k) then assert(R.blocker(town,k)==0) end end
  end
  local grid=R.grid(town,buildings,C.buildings,p.stats[5])
  if R.canForge(town,grid.counts,town.reactorTier+1) then town.reactorTier+=1 end
  local radius=R.radius(town)
  tierDays[town.reactorTier+1]+=1
  for j=1,math.random(1,5) do
   local id=math.random(1,R.cargo-1)
   local x,z,r=math.random(-radius,radius),math.random(-radius,radius),math.random(0,3)
   if day>1 and #buildings<90 and not R.unlock(town,id) and R.legal(C.buildings,buildings,id,x,z,r,radius) then
    local b={id=id,x=x,z=z,r=r,tier=math.random(1,3),uid=#buildings+1,off=false}
    table.insert(buildings,b)
    assert(not R.legal(C.buildings,buildings,id,x,z,r,radius))
   end
  end
  town.job=math.random(1,4)
  if #buildings>0 then
   local toggle=buildings[math.random(1,#buildings)]
   toggle.off=not toggle.off
  end
  for phase=1,3 do
   town.phase=phase
   local g=R.grid(town,buildings,C.buildings,p.stats[5])
   assert(g.power>=g.load and g.staff>=0 and g.staff<=town.pop and g.income>=0)
   assert(g.support<=math.min(g.food,g.beds,g.water))
   if not town.generator then assert(g.power==R.cores[town.reactorTier].power) end
   if phase==3 then
    town.pop=math.clamp(town.pop+math.clamp(g.support-town.pop,-1,3),0,30)
    maxPopulation=math.max(maxPopulation,town.pop)
   end
  end
  local wave=R.wave(day,party,#buildings,difficulty)
  assert(#wave<=81 and #wave>=6)
  for _,kind in wave do assert(C.enemies[kind]) end
  assert((table.find(wave,"Warboss")~=nil)==(day==50))
  assert(not R.finish(town,false,true))
  if day==50 then assert(not R.finish(town,true,false)) end
  assert(R.finish(town,true,day==50))
  assert(town.won==(day==60))
  days+=1 units+=#wave
 end
 assert(town.day==60 and town.won and not R.finish(town,true,true))
 cap=math.max(maxPopulation,cap)
end
if start==1 and count>=96 then
 for _,n in tierDays do assert(n>0) end
end
print("PASS campaigns",start,count,days,days*3,units,signatures,cap,"tier days",table.concat(tierDays,","))
