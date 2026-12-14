--!strict
local R=require("../src/shared/Rules")
local C=require("../src/shared/Catalog")
local rows=C.buildings
local t=R.town()
local function lot(uid:number,id:number,x:number,z:number):any
 return {uid=uid,id=id,x=x,z=z,r=0,off=false,tier=1,hp=rows[id][5]}
end
local function grid(lots:any):any return R.grid(t,lots,rows,3) end
assert(R.unlock(t,19)=="RelayLocked" and R.unlock(t,2)=="WallLocked")
assert(R.unlock(t,1)==nil and R.unlock(t,10))
local preview=R.forecast(t,{},rows,3,8,19,3)
assert(preview.now.power==0 and not preview.now.reason)
t.shed=true
preview=R.forecast(t,{},rows,3,8,19,3)
assert(preview.now.power==4 and preview.night.power==4 and t.reactorTier==0)
t.reactorTier=1
assert(not R.unlock(t,19) and R.unlock(t,2))
local a,b,c=lot(9,19,35,12),lot(8,19,68,12),lot(18,17,98,12)
local chain={c,b,a}
assert(grid(chain).reason[18]=="GridStaff" and grid(chain).shortfall==0)
t.pop=1
local g=grid(chain)
assert(g.active[18] and g.links[18]==8 and g.links[8]==9 and g.links[9]==0)
assert(g.counts[19]==2 and g.staff==0 and g.load==3)
local lower=lot(4,19,35,12)
a.z=15 lower.z=9
assert(grid({a,lower,b,c}).links[b.uid]==4 and grid({c,b,lower,a}).links[b.uid]==4)
lower.z=8
assert(grid({lower,c,b,a}).links[b.uid]==9)
a.off=true
g=grid(chain)
assert(g.reason[18]=="GridLink" and g.reason[8]=="GridLink" and not g.active[18])
assert(g.staff==1 and g.load==0 and g.demand==0 and g.shortfall==0)
a.off=false a.z=12
b.x=72
assert(not grid(chain).active[18])
a.tier=2
assert(grid(chain).active[18])
a.tier=1 b.x=68
local previewLoad=R.forecast(t,chain,rows,3,9,32,24)
assert(previewLoad.now.lost==1 and previewLoad.now.load==2 and previewLoad.night.lost==1)
assert(#chain==3 and not chain[1].off)
t.job=2
previewLoad=R.forecast(t,chain,rows,3,9,32,24)
assert(previewLoad.now.lost==0 and previewLoad.now.reason=="GridLow")
t.job=1 t.reactorTier=2 t.generator=true
assert(not R.unlock(t,2) and not R.unlock(t,10))
local supply={a,b,lot(1,10,101,19),lot(2,11,104,12),lot(3,12,18,21)}
g=grid(supply)
assert(g.power==23 and g.reason[3]=="GridDay" and not g.active[3])
t.phase=3
g=grid(supply)
assert(g.power==22 and g.reason[2]=="GridNight" and not g.active[2])
b.off=true
assert(grid(supply).power==16 and grid(supply).reason[1]=="GridLink")
t.phase=1
assert(grid(supply).power==12)
b.off=false
local loads={lot(1,11,20,16)}
for i=1,6 do table.insert(loads,lot(1+i,5,20,i*5)) end
local night=R.forecast(t,loads,rows,3,7,37,23)
assert(not night.now.reason and not night.night.reason and night.night.lost==1)
assert(night.night.growth.beds==9 and night.night.previous.beds==3)
t.job=4
night=R.forecast(t,loads,rows,3,7,37,23)
assert(not night.now.reason and night.night.reason=="GridLow" and night.night.lost==0)
t.job=1
assert(grid(loads).power==17 and t.phase==1)
-- Pilot power cannot support both turrets and the farm. Only an explicit
-- defense order puts the second turret ahead of food.
do
 local q=R.town()
 local lots={lot(1,8,19,3),lot(2,8,-19,3),lot(3,6,28,16),lot(4,5,-20,8),lot(5,5,29,7)}
 local function nextBand()
  local now=R.grid(q,lots,rows,3)
  return R.growth(q,R.night(q,lots,rows,3,now))
 end
 assert(nextBand().reason=="NeedShed")
 q.shed=true
 assert(R.prime(q,lots))
 assert(nextBand().change==3 and nextBand().reason=="ReadyBand")
 q.pop=3 q.market=true
 assert(nextBand().reason=="NeedFood")
 local ghost=R.forecast(q,lots,rows,3,13,20,30)
 assert(ghost.night.lost==1 and ghost.night.growth.population==4)
 assert(ghost.night.previous.population==3)
 table.insert(lots,lot(6,13,20,30))
 assert(nextBand().change==1 and nextBand().shortfall==1)
 q.job=4
 assert(nextBand().change==0 and nextBand().shortfall==1)
 assert(R.advice(nextBand(),R.grid(q,lots,rows,3),lots)=="FixPower")
 lots[6].off=true
 assert(R.advice(nextBand(),R.grid(q,lots,rows,3),lots)=="FixSwitch")
 lots[6].off=false
 q.job=1
 local ordinary=nextBand().caps
 q.allies=64
 local band=nextBand()
 assert(band.change==3 and band.population==6 and band.scrap==10)
 assert(band.caps-35==2*(ordinary-35-12)+12)
 q.pop=5
 assert(nextBand().change==1 and nextBand().capacity==6)
 q.pop=6
 assert(nextBand().reason=="NeedBeds")
 assert(R.advice(nextBand(),R.grid(q,lots,rows,3),lots)=="FixBeds")
 lots[3].tier=2
 assert(nextBand().change==2)
 q.pop=8
 assert(nextBand().reason=="NeedWell")
 lots[2].off=true
 assert(nextBand().change==-1)
 lots[2].off=false
 lots[1].tier=3 lots[2].tier=3 lots[3].tier=3 lots[6].tier=3
 for i,id in {8,6,6,13} do
  local bld=lot(6+i,id,24,6+i*4)
  bld.tier=3
  table.insert(lots,bld)
 end
 q.pop=29
 assert(nextBand().population==30)
 q.pop=30
 assert(nextBand().reason=="NeedLimit" and nextBand().change==0)
 q.day=60
 assert(not R.forecast(q,lots,rows,3,8,20,19).night.growth)
end
-- Directed relay cycles cannot supply power unless reachable from the train.
local islands={lot(1,19,84,0),lot(2,19,90,9),lot(3,19,90,-9),lot(4,10,86,-16)}
assert(next(grid(islands).links)==nil and grid(islands).power==12)
-- Forecasts and final results agree across priorities, disconnects, restored
-- IDs and team tech. Test every candidate as if the server added it last.
local comparisons=0
for i=1,160 do
 math.randomseed(i)
 local lots={}
 t.job=i%4+1 t.pop=i%10 t.phase=i%3+1 t.reactorTier=i%5 t.generator=t.reactorTier>=2
 local tech=i%15
 for j=1,44 do
  local entry=lot(100*j,if j%4==0 then 19 else math.random(#rows),math.random(-85,85),math.random(-85,85))
  entry.off=math.random()<.12 entry.tier=math.random(1,3)
  table.insert(lots,entry)
 end
 for id=1,#rows do
  local candidate=lot(10000,id,math.random(-68,68),math.random(-68,68))
  local proposed=R.forecast(t,lots,rows,tech,id,candidate.x,candidate.z)
  local trial=table.clone(lots)
  table.insert(trial,candidate)
  for index,result in {proposed.now,proposed.night} do
   local state=table.clone(t)
   if index==2 then state.phase=3 end
   local old=R.grid(state,lots,rows,tech)
   R.prime(state,trial)
   local actual=R.grid(state,trial,rows,tech)
   assert(actual.power==result.power and actual.load==result.load)
   assert(actual.reason[candidate.uid]==result.reason)
   if state.phase==3 then
    local expected=R.growth(state,actual)
    for key,value in expected do assert(result.growth[key]==value) end
   end
   local lost=0
   for k in old.active do if not actual.active[k] then lost+=1 end end
   assert(lost==result.lost)
   comparisons+=1
  end
 end
end
print("PASS circuits, priorities, redundant feeds, isolation, supply and preview comparisons",comparisons)

local permutations=0
for _,id in {1,2,3,20} do
 for _,anchor in {1,2,3,20} do
  for r=0,3 do for old=0,3 do
   local post=lot(2,anchor,20,60)
   post.r=old
   local lots={post}
   local w,d=R.dim(rows[id],r)
   local a,c=R.dim(rows[anchor],old)
   local function clear(x:number,z:number):boolean return R.clear(rows,lots,x,z,w,d) end
   for _,dir in {-1,1} do
    local same=(w>d)==(a>c)
    local nx=post.x+(if same and w<d then 0 else dir*math.ceil((w+a)/2))
    local nz=post.z+(if not same then math.round((d-c)/2) elseif w<d then dir*math.ceil((d+c)/2) else 0)
    local x,z,uid=R.snap(rows,lots,id,r,nx+1,nz,1,clear)
    assert(uid==2 and nx==x and nz==z and clear(x,z))
    local _,_,own=R.snap(rows,lots,id,r,x,z,2,clear)
    assert(not own)
    local _,_,blocked=R.snap(rows,lots,id,r,x,z,1,function() return false end)
    assert(not blocked)
    permutations+=1
   end
  end end
 end
end
local posts={lot(1,1,20,60)}
local function allow() return true end
local _,_,none=R.snap(rows,posts,1,0,34,60,nil,allow)
assert(not none)
local _,_,wrong=R.snap(rows,posts,6,0,31,60,nil,allow)
assert(not wrong)
print("PASS wall, freight and gate alignment, corners, tow exclusion and blocked snaps",permutations)
