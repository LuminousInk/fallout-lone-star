--!strict
local C=require("../src/shared/Catalog")
local R=require("../src/shared/Rules")
local Siege=require("../src/server/Siege")
assert(#C.phases==3 and C.seconds[1]==420 and C.seconds[2]==90 and C.seconds[3]==180)
assert(C.enemies.Warboss[1]==1600 and C.enemies.Warboss[3]==36)
for i,expected in {0,1,1,2,2,3,3} do
 local hp=({1201,1200,801,800,401,400,0})[i]
 assert(Siege.horns(hp,1600)==expected)
end
for _,coin in {.49,.5} do
 for id=1,9 do
  local p,t=R.player(),R.town()
  local rolls=0
  local function draw():number rolls+=1 return coin end
  assert(not R.ticket(t,p,draw))
  R.origin(p,id)
  local given,pin=R.ticket(t,p,draw)
  assert(given and p.spoken and not R.ticket(t,p,draw))
  assert(pin==(if id==2 or id==5 then id else nil))
  assert(rolls==(if id==7 then 1 else 0))
  assert(t.scrap==(if id==1 then 34 else 22))
  assert(p.meds==(if id==3 then 4 elseif id==8 then 5 else 2))
  assert(p.reserve==(if id==6 then 125 else 80))
  assert(p.plates==(if id==9 then 1 else 0))
  assert(p.caps==(if id==4 then 135 elseif id==7 then (if coin<.5 then 110 else 160) else 95))
 end
end
local count=0
for day=1,60 do
 for players=1,4 do
  for mode=1,3 do
   local wave=R.wave(day,players,0,mode)
   local now=0
   for i=1,#wave-1 do
    local interval=Siege.gap(180-now,#wave-i)
    assert(interval>=.6 and interval<=36)
    now+=interval
   end
   assert(math.abs(now-180)<.001,"early or delayed last wave")
   count+=1
  end
 end
end
print("PASS",count,"paced nights, nine one-time origin gifts, clock contract and three boss thresholds")
