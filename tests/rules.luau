local R=require("../src/shared/Rules")
local C=require("../src/shared/Catalog")
local p,t=R.player(),R.town()
assert(#C.locations==7 and #C.buildings==18 and #C.perks==12)
assert(R.capacity(p)==56 and R.health(p)==115)
assert(R.experience(p,400) and p.level==3 and p.perkPoints==1 and p.xp==120)
assert(not R.legal(C.buildings,{},1,0,0,0))
assert(not R.legal(C.buildings,{},1,75,0,0))
local b={{uid=1,id=1,x=20,z=0,tier=1,r=0}}
assert(not R.legal(C.buildings,b,1,29,0,0))
assert(R.legal(C.buildings,b,1,30,0,0))
assert(not R.legal(C.buildings,b,1,21,5,1))
for i,id in {10,8,13,6,16,14,17} do table.insert(b,{uid=i+1,id=id,tier=1}) end
local grid=R.grid(t,b,C.buildings,0)
assert(grid.power==6 and grid.support==5 and grid.load==4 and grid.counts[17]==0)
b[2].off=true
assert(R.grid(t,b,C.buildings,0).load==0)
t.faction=2
assert(R.grid(t,b,C.buildings,0).production==2)
local dayFive=R.wave(5,4,30)
assert(dayFive[#dayFive]=="Colossus" and #dayFive>#R.wave(1,1,0))
for day=1,60 do for _,kind in R.wave(day,4,70) do assert(C.enemies[kind]) end end
print("PASS • economy, collision, growth, progression, industry, 60 siege days")
