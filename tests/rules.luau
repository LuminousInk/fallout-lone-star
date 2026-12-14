local R=require("../src/shared/Rules")
local C=require("../src/shared/Catalog")
local p,t=R.player(),R.town()
assert(#C.locations==9 and #C.buildings==20 and #C.perks==12)
local freight={{uid=7,id=R.cargo,tier=1,x=-42,z=21,r=0,hp=153,rev=4}}
assert(R.lotCount(freight)==0 and R.towRadius(t)==55)
assert(R.container(freight,7,4) and not R.container(freight,7,3))
assert(not R.legal(C.buildings,freight,R.cargo,-42,21,1,55))
assert(R.legal(C.buildings,freight,R.cargo,-42,21,1,55,nil,nil,false,7))
assert(not R.legal(C.buildings,freight,R.cargo,0,0,1,55,nil,nil,false,7))
assert(R.capacity(p)==56 and R.health(p)==115)
assert(R.experience(p,400) and p.level==3 and p.perkPoints==1 and p.xp==120)
assert(not R.legal(C.buildings,{},1,0,0,0))
assert(not R.legal(C.buildings,{},1,75,0,0))
local b={{uid=1,id=1,x=20,z=54,tier=1,r=0}}
assert(not R.legal(C.buildings,b,1,29,54,0))
assert(R.legal(C.buildings,b,1,30,54,0))
assert(not R.legal(C.buildings,b,1,21,59,1))
for i,id in {10,8,13,6,16,14,17} do table.insert(b,{uid=i+1,id=id,tier=1,x=i*5,z=18}) end
local initial=R.grid(t,{},C.buildings,0)
assert(t.pop==0 and initial.beds==0 and initial.water==0 and initial.power==0 and initial.income==0)
assert(R.grid(t,b,C.buildings,0).power==0)
t.generator=true t.shed=true t.pop=2
local grid=R.grid(t,b,C.buildings,0)
assert(grid.power==18 and grid.support==4 and grid.load==4 and grid.counts[17]==0)
b[2].off=true
assert(R.grid(t,b,C.buildings,0).power==12)
t.generator=false
assert(R.grid(t,b,C.buildings,0).load==0)
t.allies=16
assert(R.grid(t,b,C.buildings,0).production==1)
t.generator=true
assert(R.grid(t,b,C.buildings,0).production==2)
local dayFive=R.wave(5,4,30)
assert(dayFive[#dayFive]=="Colossus" and #dayFive>#R.wave(1,1,0))
for day=1,60 do for _,kind in R.wave(day,4,70) do assert(C.enemies[kind]) end end
assert(#C.difficulties==3 and #C.classes==9)
for i=1,9 do
 local avatar=R.player() R.origin(avatar,i)
 assert(avatar.class==i)
 R.origin(avatar,if i==1 then 2 else 1)
 assert(avatar.class==i)
 if i<=7 then assert(avatar.stats[i]==6 and avatar.points==4) end
 if i==3 then assert(R.health(avatar)==187) end
 if i==4 then assert(R.price(avatar,100)==70) end
 if i==5 then assert(R.cost(avatar,100)==85) end
end
for mode=1,3 do
 local game=R.town()
 for day=1,60 do
  game.phase=3
  local wave=R.wave(day,4,70,mode)
  assert(game.day==day and #wave<=81 and (table.find(wave,"Warboss")~=nil)==(day==50))
  assert(not R.finish(game,false,true))
  if day==50 then assert(not R.finish(game,true,false)) end
  assert(R.finish(game,true,day==50))
  assert(game.won==(day==60))
 end
 assert(game.day==60 and not R.finish(game,true,true))
end
assert(#R.wave(20,2,20,1)<#R.wave(20,2,20,2) and #R.wave(20,2,20,2)<#R.wave(20,2,20,3))
print("PASS • economy, collision, growth, progression, industry, 60 siege days")
