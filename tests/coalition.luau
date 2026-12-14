-- Exercise the actual shared rules, server ballot, migration and save codec offline.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local rb=require("@lune/roblox")
local serde=require("@lune/serde")
local function module(path,env)
 return luau.load(fs.readFile("src/"..path..".luau"),{environment=env or {},debugName=path})()
end
local R=module("shared/Rules")
local private=module("server/DialogueText")
local public=module("shared/DisplayText")
local C=module("shared/Catalog",{script={Parent={DisplayText=public}},require=function(v) return v end})
local shared={Rules=R,Catalog=C,Road=module("shared/Road")}
function shared:WaitForChild(k) return self[k] end
local services={RunService={IsStudio=function() return true end},ReplicatedStorage={Shared=shared,WaitForChild=shared.WaitForChild},
 HttpService={JSONEncode=function(_,v) return serde.encode("json",v) end,JSONDecode=function(_,v) return serde.decode("json",v) end}}
local env={game={GetService=function(_,k) return services[k] end},script={Parent={DialogueText=private,Party=module("server/Party"),Siege=module("server/Siege"),Stock=module("server/Stock"),Fleet=module("server/Fleet"),Structures={}}},
 require=function(v) return v end,Vector3=rb.Vector3,CFrame=rb.CFrame,Enum=rb.Enum,Color3=rb.Color3,Instance=rb.Instance}
local Saves=module("server/Saves",env)
local Campaign=module("server/Campaign",env)
local sites=module("server/Embassies",env)
local p=R.player()
local function fresh()
 local t=R.town()
 t.day=3
 t.claimed=table.create(#C.locations,true) t.frame=true
 return t
end
local function encode(t) return Saves.encode({town=t,people={["1"]=p},buildings={}}) end
local function roundtrip(t)
 local code,problem=encode(t)
 assert(code,problem)
 local out,why=Saves.decode(code)
 assert(out,why)
 return out.town
end
-- Validate byte-compatible club codes, retaining every combination of
-- first-generation ownership and the original lower pit inventory.
do
 local inventory=env.script.Parent.Stock
 local keys={"roundhouse","mission","wattz","webb","perdido","phantom","sinkhole","loop","rustmaw"}
 assert(#keys==#C.locations and #R.town().claimed==#keys and C.factions[6].target==8)
 assert(not C.locations[C.patrolZone] and C.patrolZone~=0)
 for i,l in C.locations do assert(l.key==keys[i] and l.detail and (i==1 or l.reward)) end
 for flags=0,63 do
  for stage=0,2 do
   local t=R.town()
   t.day=3 t.regions=nil t.folio=flags
   t.claimed={true}
   for id=2,7 do t.claimed[id]=bit32.btest(flags,2^(id-2)) end
   if stage>0 then t.sponsored=32 end
   if stage==2 then
    t.faction=6 t.pledgeDay=3 t.pactDays[6]=3 t.allies=32
   end
   local old=inventory.fresh(t,71)
   old.opened=128 old.taken=129
   local record={town=t,people={["1"]=p},buildings={},stock=old}
   local code,err=Saves.encode(record)
   assert(code,err)
   local saved=assert(Saves.decode(code))
   local u,stock=saved.town,saved.stock
   assert(u.frame==u.claimed[7])
   assert(u.regions==1 and u.folio==flags and #u.claimed==9)
   for i=1,7 do assert(u.claimed[i]==t.claimed[i]) end
   assert(u.claimed[8]==(stage>0) and not u.claimed[9] and t.claimed[8]==nil)
   assert(R.allied(u,6)==(stage==2) and R.sponsored(u,6)==(stage>0))
   assert(stock.locks==old.locks+2^27+(if stage>0 then 0 else 2^24))
   assert(stock.taken==129 and stock.opened==128 and stock.seed==71)
   assert(inventory.crate(stock,26) and inventory.crate(stock,29))
   old.taken+=2^27
   assert(not Saves.encode(record))
  end
 end
 for _,n in {0,6,7,8,10} do
  local t=R.town() t.claimed=table.create(n,true)
  assert(not encode(t))
 end
 local t=R.town()
 t.claimed[8]=nil
 assert(not encode(t))
 t=R.town() t.regions=2
 assert(not encode(t))
 t=R.town() t.day=3 t.sponsored=32
 assert(not encode(t))
 t.claimed[8]=true t.claimed[9]=true
 assert(roundtrip(t).claimed[9])
 print("PASS 192 seven-region town and stock migrations, rejection cases and nine stable map keys")
end
do
 local t=R.town()
 t.frame=true assert(not encode(t))
 t.frame=false t.frameTier=1 assert(not encode(t))
 t.frameTier=0 t.claimed[7]=true assert(not encode(t))
 t.frame=true
 p.armor=true assert(not encode(t))
 for tier=1,3 do
  t.frameTier=tier
  assert(roundtrip(t).frameTier==tier)
 end
 p.armor=false
 print("PASS Atlas claim, forgery rejection and three shared upgrade levels")
end
assert(#C.factions==7)
for i,f in C.factions do
 assert(f.stat==i and f.x==sites.positions[i].X and f.z==sites.positions[i].Z)
 assert(f.leader and f.name and f.bonus and f.pitch)
 for _,tag in {"Greeting","Reply","Allied","Ending"} do
  local key="F"..tag..i
  assert(private[key] and not public[key])
 end
 local t=fresh()
 p.stats=table.create(7,10)
 p.stats[i]=9
 assert(not R.sponsor(t,f,p))
 p.stats[i]=10
 t.day=2
 assert(not R.sponsor(t,f,p))
 t.day=3
 t.claimed[f.target]=false
 assert(not R.sponsor(t,f,p))
 t.claimed[f.target]=true
 assert(not R.sign(t,f) and R.sponsor(t,f,p))
 assert(not R.sponsor(t,f,p))
 t=roundtrip(t)
 assert(R.sign(t,f) and t.faction==i and t.pactDays[i]==3)
 assert(not R.sign(t,f))
 local blocked=0
 for id=1,7 do if R.blocker(t,id)>0 then blocked+=1 end end
 assert(blocked==1 and R.blocker(t,R.rival(t,i))==i)
 local saved=roundtrip(t)
 assert(R.allied(saved,i) and saved.faction==i)
 saved.sponsored=0
 assert(not encode(saved))
end
local order={1,2,3,4,5,6,7}
local total,coalitions=0,{}
local function walk(n)
 if n<=7 then
  for i=n,7 do
   order[n],order[i]=order[i],order[n]
   walk(n+1)
   order[n],order[i]=order[i],order[n]
  end
  return
 end
 local t=fresh()
 for _,i in order do assert(R.sponsor(t,C.factions[i],p)) end
 for _,i in order do
  local blocked=R.blocker(t,i)>0 or R.allyCount(t)>=4
  assert(R.sign(t,C.factions[i])~=blocked)
  assert(R.allyCount(t)<=4)
  for k=1,7 do if R.allied(t,k) then assert(R.blocker(t,k)==0) end end
  t.day+=1
 end
 assert(t.faction==order[1] and t.pledgeDay==3 and R.allyCount(t)==4)
 if not coalitions[t.allies] then
  assert(roundtrip(t).allies==t.allies)
  coalitions[t.allies]=true
 end
 total+=1
end
walk(1)
assert(total==5040)
for old=0,3 do
 local t=fresh()
 t.allies=nil t.pactDays=nil t.sponsored=nil t.folio=nil
 t.faction=old t.pledgeDay=if old>0 then 3 else 0
 if old==1 then t.crew={{kind="Mercenary",name="Basin Volunteer",paid=false}} end
 local loaded=roundtrip(t)
 assert(loaded.faction==(({2,5,7})[old] or 0) and #loaded.crew==0)
end
local t=fresh()
local s={t=t,runtime={a={deployed=true},b={deployed=true},idle={}},people={a=p,b=R.player()},leader="a",b={},votes={}}
s.root=function() return {Position=rb.Vector3.zero} end
s.award=function() end s.notice=s.award s.resetCrew=s.award s.updateYard=s.award
s.clearEnemies=function(id) assert(id==C.patrolZone and id<0) s.converted=true end
Campaign.install(s)
s.regrid=function() s.grid=s.energy() end
local function vote(member,id) s.manage(member,"Vote",{id=id}) end
vote("b",4) assert(next(s.votes)==nil)
for i=1,7 do assert(R.sponsor(t,C.factions[i],p)) end
vote("b",1) assert(t.faction==0)
vote("a",4) assert(t.faction==0 and not s.converted and s.votes.a==4 and s.votes.b==1)
vote("b",4) assert(t.faction==4 and s.converted and next(s.votes)==nil and s.grid.income==80)
vote("a",1) assert(next(s.votes)==nil)
for _,i in {5,6,7} do vote("b",i) vote("a",i) end
assert(R.allyCount(t)==4 and t.faction==4 and s.grid.income==115 and s.grid.power==0 and s.grid.production==1)
t.generator=true
s.regrid()
assert(s.grid.power==20 and s.grid.production==2)
-- An undeployed member never counts. An absent deployed member cannot
-- block a strict majority, and a single ballot cannot dictate a two-player run.
s.t=fresh()
assert(R.sponsor(s.t,C.factions[6],p))
s.runtime.c={deployed=true} s.runtime.d={deployed=true}
s.people.c=R.player() s.people.d=R.player()
vote("b",6) vote("c",6)
assert(s.t.faction==0)
assert(R.sponsor(s.t,C.factions[5],p) and R.sponsor(s.t,C.factions[4],p))
vote("a",5) vote("d",4)
assert(s.t.faction==0) -- Two of four votes cannot carry a split ballot.
vote("a",6)
assert(s.t.faction==6 and next(s.votes)==nil)
s.t=fresh()
s.votes={}
s.b={{id=2,tier=1,hp=240,uid=1},{id=4,tier=1,hp=300,uid=2}}
s.structure=function() end
for _,id in {1,2} do
 assert(R.sponsor(s.t,C.factions[id],p))
 vote("a",id) vote("b",id) vote("c",id)
 assert(R.allied(s.t,id))
 if id==1 then assert(s.b[1].hp==336 and s.b[2].hp==300) end
end
assert(s.b[1].hp==504 and s.b[2].hp==450)
assert(R.structureHP(s.t,C.buildings,2,1)==1008 and R.structureHP(s.t,C.buildings,6,1)==260)
-- Only a leader with both pacts and a working forge can pay once per tier.
local town=s.t
town.shed=true town.generator=true town.reactorTier=2 town.scrap=160
town.maxCore=R.maxCore(town)
s.b={{id=17,uid=3,tier=1,off=true,x=31,z=14}}
town.pop=1
s.regrid()
local function improve(pl,tier) s.manage(pl,"Reactor",{id=tier}) end
improve("a",3)
assert(town.reactorTier==2 and town.scrap==160)
s.b[1].off=false s.regrid()
improve("b",3)
assert(town.reactorTier==2 and town.scrap==160)
improve("a",3) improve("a",3)
assert(town.reactorTier==3 and town.scrap==100 and roundtrip(town).reactorTier==3)
improve("a",4)
assert(town.scrap==100 and town.reactorTier==3)
town.day=45
improve("a",4) improve("a",4)
assert(town.reactorTier==4 and town.scrap==10 and roundtrip(town).reactorTier==4)
town.day=44
assert(not encode(town))
local old=fresh()
old.reactorTier=nil old.shed=true
old.maxCore=R.maxCore(old)
local prior={town=old,people={["1"]=p},buildings={{uid=1,id=8,tier=1,x=15,z=53,r=0,hp=180}}}
local loaded=assert(Saves.decode(assert(Saves.encode(prior))))
assert(loaded.town.reactorTier==1 and loaded.buildings[1].legacy)
assert(Saves.decode(assert(Saves.encode(loaded))).buildings[1].legacy)
loaded.buildings[1].legacy=nil
assert(not Saves.encode(loaded))
prior.buildings[1].x=90
assert(not Saves.encode(prior))
old.generator=true
assert(roundtrip(old).reactorTier==2)
-- A pre-dock lot under the new basin moves without losing its upgrades,
-- identity, switch or structural damage. Occupied old lots remain in place.
local priorLots={
 {uid=2,id=1,tier=2,x=0,z=-54,r=0,hp=108,off=true},
 {uid=3,id=8,tier=1,x=21,z=12,r=0,hp=92},
 {uid=4,id=5,tier=2,x=-61,z=-26,r=1,hp=117},
}
local before={town=old,people=prior.people,buildings=priorLots}
local moved=assert(Saves.decode(assert(Saves.encode(before))))
assert(#moved.buildings==3 and moved.buildings[2].x==21 and moved.buildings[2].z==12)
for i,b in moved.buildings do
 local src=priorLots[i]
 assert(b.uid==src.uid and b.id==src.id and b.tier==src.tier and b.hp==src.hp and b.r==src.r)
 assert(not R.yardObstacle(b.x,b.z,R.dim(C.buildings[b.id],b.r)))
end
assert(moved.buildings[1].off and moved.yardLayout==2)
assert(Saves.decode(assert(Saves.encode(moved))).buildings[1].z==moved.buildings[1].z)
before.yardLayout=1
assert(not Saves.encode(before))
local displaced=table.clone(town)
displaced.day=45 displaced.reactorTier=4
local oldLayout={yardLayout=1,freight=true,town=displaced,people={},buildings={
 {uid=1,id=20,tier=1,x=-79,z=72,r=1,rev=3,hp=212,off=false},
}}
local recovered=assert(Saves.decode(assert(Saves.encode(oldLayout))))
assert(recovered.buildings[1].rev==4 and recovered.buildings[1].hp==212 and recovered.yardLayout==2)
assert(not R.inWreck(recovered.buildings[1].x,recovered.buildings[1].z,6,14))
oldLayout.yardLayout=2 assert(not Saves.encode(oldLayout))
-- Run the real tow and damage paths with a model stand-in. A transfer moves
-- only this model. Checks must also reject an old revision after an import.
s.t=fresh() s.b={} s.uid=0 s.models={} s.cars={} s.enemies={}
s.friends=rb.Instance.new("Folder") s.all=function() end
s.int=function(n,lo,hi) return type(n)=="number" and n%1==0 and n>=lo and n<=hi end
s.structure=function(b)
 local part={PivotTo=function(self,cf) self.cf=cf end,Destroy=function(self) self.gone=true end,SetAttribute=function() end}
 s.models[b.uid]=part
end
s.seedFreight()
assert(#s.b==2 and R.lotCount(s.b)==0)
local b=s.b[1]
local rig=s.models[b.uid]
s.damageBuilding(b,103)
local tow={uid=b.uid,rev=b.rev,r=1,x=-34,z=14}
local amount=s.t.scrap
s.cars={{cf=rb.CFrame.new(-35,1,13)}}
s.manage("a","Tow",tow)
assert(b.rev==0 and not rig.cf)
s.cars={}
s.enemies={{pos=rb.Vector3.new(-33,0,18)}}
s.manage("a","Tow",tow)
assert(b.rev==0)
s.enemies={}
s.manage("a","Tow",tow)
assert(rig.cf.Position.X==-34 and b.rev==1 and b.r==1 and b.hp==242)
tow.x=-40
s.manage("b","Tow",tow)
for _,mode in {"Upgrade","Remove","Disable"} do s.manage("a","Service",{id=b.uid,mode=mode,tier=2}) end
assert(#s.b==2 and not b.off and b.tier==1 and b.x==-34 and b.hp==242 and s.t.scrap==amount)
local function savedCargo()
 return Saves.encode({town=s.t,buildings=s.b,people={},freight=true,yardLayout=1})
end
local copy=assert(Saves.decode(assert(savedCargo())))
assert(copy.freight and copy.buildings[1].hp==242 and not R.container(copy.buildings,b.uid,0))
b.rev=-1 assert(not savedCargo()) b.rev=1
s.damageBuilding(b,242)
assert(rig.gone and #s.b==1 and s.t.scrap==amount)
local restored=assert(Saves.decode(assert(savedCargo())))
assert(restored.freight and #restored.buildings==1 and restored.buildings[1].uid~=b.uid)
print("PASS contested freight tow, collision, damage, destruction and reload")
-- The hood is clear here, but the truck bed hangs across this lot.
-- Moving the truck reopens the lot, never its reserved dawn position.
do
 s.t=fresh() s.t.shed=true s.t.generator=true s.t.reactorTier=2 s.t.scrap=100
 s.b={} s.models={} s.uid=0 s.seedFreight()
 local barrier={id=1,x=45,z=46,r=0}
 local trailer={uid=s.b[1].uid,rev=0,x=31,z=51,r=0}
 local cargo=s.b[1]
 assert(R.legal(C.buildings,s.b,1,45,46,0,R.radius(s.t)))
 assert(R.legal(C.buildings,s.b,R.cargo,31,51,0,R.towRadius(s.t),nil,nil,false,cargo.uid))
 s.cars={{cf=rb.CFrame.new(-32,0,38)},{cf=rb.CFrame.new(54,0,47)*rb.CFrame.Angles(0,-math.pi/2,0)}}
 s.manage("a","Build",barrier)
 assert(#s.b==2 and s.t.scrap==100)
 s.cars[2].cf=rb.CFrame.new(128,0,55)
 s.manage("a","Tow",trailer)
 assert(cargo.rev==0 and s.t.scrap==100)
 -- Reject an occupied lot before consuming scrap. Positions just outside
 -- the rotated rectangle still need room for a body on either axis.
 local crew=rb.Instance.new("Model")
 local part=rb.Instance.new("Part")
 part.Position=rb.Vector3.new(45,2,46)
 part.Parent=crew crew.PrimaryPart=part crew.Parent=s.friends
 assert(R.unitInLot(s.friends,45,46,2,2,R.crewPad))
 s.manage("a","Build",barrier)
 assert(#s.b==2 and s.t.scrap==100)
 crew:Destroy()
 s.enemies={{pos=rb.Vector3.new(45,0,46)}}
 s.manage("a","Build",barrier)
 assert(#s.b==2 and s.t.scrap==100)
 s.enemies={}
 for _,pad in {R.playerPad,R.crewPad,R.hostilePad} do
  for r=0,3 do
   local w,d=R.dim(C.buildings[1],r)
   for _,side in {-1,1} do
    local size=rb.Vector3.new(w/2+pad,0,d/2+pad)
    local inside=(size-rb.Vector3.new(.01,0,.01))*side
    assert(R.insideLot(inside,0,0,w,d,pad))
    assert(not R.insideLot(inside+rb.Vector3.new(.02*side,0,0),0,0,w,d,pad))
    assert(not R.insideLot(inside+rb.Vector3.new(0,0,.02*side),0,0,w,d,pad))
   end
  end
 end
 s.manage("a","Build",barrier)
 assert(#s.b==3 and s.t.scrap==100-R.cost(p,C.buildings[1][4]))
 s.cars={}
end
print("PASS vehicle tail blocks purchase, away truck frees lot but retains its dawn bay")
-- A row is one purchase. Check every direction, the eight-panel cap,
-- the opposite end of an occupied span, replay and a stale co-op edit.
do
 local cases=0
 for id=1,2 do
  for r=0,3 do
   for step=-19,19 do
    local row=C.buildings[id]
    local x,z=R.runPoint(row,r,10,20,step)
    local extent=R.runSteps(row,r,x-10,z-20)
    assert(extent==math.clamp(step,-7,7))
    local w,d=R.dim(row,r)
    if step~=0 then
     assert(math.abs(x-10)==math.abs(step)*w or math.abs(z-20)==math.abs(step)*d)
    end
    cases+=1
   end
  end
 end
 s.t=fresh() s.t.shed=true s.t.generator=true s.t.reactorTier=2
 s.b={} s.models={} s.uid=0 s.cars={} s.enemies={} s.t.scrap=100
 local function row(id,steps,x,z,r)
  s.manage("a","Build",{id=id,x=x or -15,z=z or 54,r=r or 0,run=steps})
 end
 for _,bad in {8,-8,2.5,true,"3",{},math.huge,0/0} do row(1,bad) end
 for i=3,20 do row(i,1) end
 assert(#s.b==0 and s.t.scrap==100 and s.uid==0)
 local unit=R.cost(p,C.buildings[1][4])
 local total=unit*4
 s.t.scrap=total-1 row(1,3)
 assert(#s.b==0 and s.t.scrap==total-1 and s.uid==0)
 s.t.scrap=100
 for i=1,4 do
  local x=-25+i*10
  s.enemies={{pos=rb.Vector3.new(x,0,54)}}
  row(1,3)
  assert(#s.b==0 and s.t.scrap==100 and s.uid==0)
  s.enemies={} s.cachePads={{x=x,z=54,slot=1}}
  row(1,3)
  assert(#s.b==0 and s.t.scrap==100 and s.uid==0)
 end
 s.cachePads={}
 row(1,3,-15,60,1)
 assert(#s.b==0 and s.t.scrap==100)
 row(1,3)
 row(1,3)
 row(1,-3,15,54)
 assert(#s.b==4 and s.uid==4 and s.t.scrap==100-total)
 for i,b in s.b do assert(b.x==-25+i*10 and b.z==54 and b.uid==i) end
 s.t.maxCore=R.maxCore(s.t) s.t.core=s.t.maxCore
 local saved=assert(Saves.decode(assert(savedCargo())))
 assert(#saved.buildings==4 and saved.town.scrap==100-total)
 row(2,-2,19,44,1)
 assert(#s.b==7 and s.b[7].z==24 and s.t.scrap==100-total-R.cost(p,C.buildings[2][4])*3)
 for i=8,88 do table.insert(s.b,{id=1,uid=i,x=119,z=119,r=0,hp=170,tier=1}) end
 s.uid=88
 s.t.scrap=300
 row(1,3,-15,51)
 assert(#s.b==88 and s.uid==88 and s.t.scrap==300)
 row(1,1,-15,51)
 assert(#s.b==90 and s.uid==90 and s.t.scrap==300-2*unit)
 print("PASS",cases,"wall extension cases, all-or-nothing purchases, caps, replay, invalid spans and save")
end
-- Assignment is a shared intention. Allocation, dawn work, model swaps,
-- upgrades, scrapping and save validation go through production functions.
do
 s.t=R.town() s.t.shed=true s.t.maxCore=R.maxCore(s.t) s.t.core=s.t.maxCore
 s.t.reactorTier=1 s.t.scrap=0 s.b={} s.models={} s.uid=0
 s.restocks=function() end
 local well=s.place(8,-19,3,0)
 local home=s.place(6,28,12,0)
 local function service(member,lot,mode,tier) s.manage(member,"Service",{id=lot.uid,mode=mode,tier=tier}) end
 local function dawn()
  s.t.phase=3 s.regrid()
  assert(not R.finish(s.t,false,false))
  assert(R.finish(s.t,true,false)) s.dawn()
 end
 service("a",home,"Assign") service("b",home,"Assign")
 assert(home.assigned and s.grid.plots[home.uid]=="PlotStaff" and s.grid.beds==6)
 dawn()
 assert(s.t.pop==3 and s.grid.staff==2 and s.t.scrap==6 and not home.dawns)
 dawn()
 local initial=s.models[home.uid]
 assert(home.dawns==1 and home.tier==1 and s.t.scrap==12)
 service("a",home,"Release") service("b",home,"Release")
 assert(not home.assigned and s.grid.staff==3)
 dawn()
 assert(home.dawns==1 and not home.assigned and home.tier==1)
 local saved=assert(Saves.decode(assert(savedCargo())))
 assert(saved.buildings[2].dawns==1 and not saved.buildings[2].assigned)
 service("b",home,"Assign")
 local again=assert(Saves.decode(assert(savedCargo())))
 assert(again.buildings[2].assigned and again.buildings[2].dawns==1)
 home.dawns=2 assert(not savedCargo()) home.dawns=1
 home.assigned="true" assert(not savedCargo()) home.assigned=true
 service("b",home,"Disable") service("a",home,"Disable") dawn()
 assert(home.dawns==1 and s.grid.plots[home.uid]=="PlotOff")
 service("a",home,"Enable") service("b",home,"Enable")
 s.damageBuilding(home,131)
 assert(s.grid.plots[home.uid]=="PlotDamage" and s.grid.staff==3)
 dawn()
 assert(home.dawns==1 and home.hp==129)
 home.hp=130
 local scrap=s.t.scrap
 dawn()
 assert(home.tier==2 and home.hp==215 and s.models[home.uid]~=initial)
 assert(home.assigned and not home.dawns and s.grid.beds==9 and s.t.scrap==scrap+6)
 dawn() dawn()
 assert(home.dawns==2 and home.tier==2)
 dawn()
 assert(home.tier==3 and not home.dawns and not home.assigned and s.grid.staff==3 and s.grid.beds==12)
 service("a",home,"Assign") assert(not home.assigned)
 home.assigned=true assert(not savedCargo()) home.assigned=nil
 service("a",well,"Assign") dawn()
 assert(well.dawns==1)
 local balance=s.t.scrap
 service("a",well,"Upgrade",3) service("a",well,"Upgrade")
 assert(well.tier==1 and s.t.scrap==balance)
 service("a",well,"Upgrade",2) service("b",well,"Upgrade",2)
 assert(s.t.scrap==balance-C.buildings[8][4])
 assert(well.assigned and well.tier==2 and not well.dawns and s.grid.water==8)
 local maximum=R.structureHP(s.t,C.buildings,8,2)
 assert(R.repairCost(maximum,maximum)==0 and R.repairCost(maximum-28,maximum)==1)
 s.damageBuilding(well,28.5)
 assert(R.repairCost(well.hp,maximum)==2)
 local before=s.t.scrap
 service("a",well,"Repair") service("b",well,"Repair")
 assert(s.t.scrap==before-2 and well.hp==maximum and well.assigned)
 local fort=s.place(1,18,11,1)
 service("a",fort,"Assign") assert(not fort.assigned)
 fort.dawns=1 assert(not savedCargo()) fort.dawns=nil
 -- Staffed shops cannot double-book. Regular jobs win over development.
 local shop=s.place(14,24,29,0)
 local farm=s.place(13,-21,34,0)
 s.t.pop=1
 for _,lot in {shop,farm} do service("a",lot,"Assign") end
 assert(s.grid.staff==0 and s.grid.worksites[1]==shop and #s.grid.worksites==1)
 assert(s.grid.plots[well.uid]=="PlotStaff" and s.grid.active[well.uid] and s.grid.water==8)
 s.t.pop=2 s.regrid()
 assert(s.grid.worksites[1]==well and s.grid.worksites[2]==shop and s.grid.plots[farm.uid]=="PlotStaff")
 farm.z=90 s.regrid()
 assert(s.grid.plots[farm.uid]=="PlotOff")
 s.damageBuilding(well,well.hp)
 assert(not s.grid.plots[well.uid] and s.grid.staff==1 and s.grid.water==0)
 print("PASS managed lots, save guards, crew contention, dawn gates, voluntary release, repair thresholds and tier output")
end
require("./projects")(R,C,s,Saves)
do
 local Route=module("server/WorkerRoute",env)
 local vec=rb.Vector3.new
 local lots={{id=6,r=0,x=28,z=12},{id=8,r=0,x=-19,z=3},{id=20,r=0,x=42,z=21}}
 local target=vec(35.45,0,12)
 local function checkPath(start,stop)
  local path=assert(Route.plan(R,C.buildings,lots,start,stop))
  local at=start
  for _,point in path do
   for k=0,24 do
    local pos=at:Lerp(point,k/24)
    assert(R.clear(C.buildings,lots,pos.X,pos.Z,1.83,1.83))
    assert(not R.yardObstacle(pos.X,pos.Z,1.83,1.83))
   end
   at=point
  end
  assert((at-stop).Magnitude<.01)
  return #path
 end
 for seed=10,14 do
  local start=Route.home(seed)
  for phase=1,80 do
   local point=Route.idle(seed,phase*7)
   assert(point.X< -4 and (point-vec(0,0,12)).Magnitude<16)
   assert(not R.yardObstacle(point.X,point.Z,2,2))
  end
  checkPath(start,vec(-14.55,0,3))
  assert(checkPath(start,target)>=2)
  checkPath(target,start)
 end
 local start=vec(0,0,14)
 assert(not Route.plan(R,C.buildings,lots,start,vec(28,0,12)))
 assert(not Route.plan(R,C.buildings,lots,start,vec(0,0,-44)))
 for _,side in {-1,1} do
  table.insert(lots,{id=1,r=0,x=0,z=14+side*6})
  table.insert(lots,{id=1,r=1,x=side*6,z=14})
 end
 assert(not Route.plan(R,C.buildings,lots,start,target))
 print("PASS paths from all five worker slots around occupied lots, pit rejection, return and sealed route")
end
t.won=true assert(not R.available(t,C.factions[7]))
print("PASS seven leaders, 5040 signing orders, co-op voting, legacy migration, save validation and stacked bonuses")
-- Each installation must be inside its bay with a route on the apron,
-- regardless of pact order. Use the live station builder, not a parts list.
do
 local assets=table.clone(env)
 assets.Vector2=rb.Vector2 assets.UDim2=rb.UDim2
 assets.Enum=setmetatable({}, {__index=function(_,k)
  if k=="Font" then return nil end
  return rb.Enum[k]
 end})
 local stations=module("server/PactStations",assets)
 local pivot=rb.Vector3.new(0,0,-44)
 local distinct={}
 for id,f in C.factions do
  local post=stations.mount(id,f)
  assert(post.Name=="Station"..id and post:GetAttribute("Channel")==id)
  assert(post.PrimaryPart==post.Plate and post.Plate.Enamel.Sign.Text==string.upper(f.station))
  assert(post.Board.Enamel.Sign.Text==string.upper(f.name) and not distinct[f.pier])
  distinct[f.pier]=true
  assert(R.shopFloor(f.sx,f.sz))
  local solids=0
  for _,p in post:GetDescendants() do
   if p:IsA("BasePart") then
    assert(p.Anchored)
    if p.CanCollide then
     local offset=p.CFrame.Position-pivot
     local bearing=math.deg(math.atan2(offset.X,-offset.Z))
     assert(math.abs(bearing-f.pier)<.1)
     assert(offset.Magnitude-p.Size.Z*.5>54,"apron blocked")
     assert(offset.Magnitude*math.sin(math.rad(10))-p.Size.X*.5>7.1,"track blocked")
     solids+=1
    end
   end
  end
  assert(solids==2 and #post:GetDescendants()>=40)
  post:Destroy()
 end
 assert(R.inDock(-150,-80,0,0) and not R.shopFloor(-150,-80))
 assert(R.shopFloor(-95,-60) and R.shopFloor(0,-171) and not R.shopFloor(0,-196))
 assert(not R.shopFloor(-95,-41) and not R.shopFloor(0,-42))
 for k=-4,4 do
  local a=math.rad(k*20)
  for _,r in {50,78,143,150,151.2,155} do
   assert(R.shopFloor(math.sin(a)*r,-44-math.cos(a)*r)==(r<=150))
  end
 end
 print("PASS seven independent stations, solid clearance and the nine interior wall planes")
end

-- The signalman counts only scheduled contacts. Sharing, saving and
-- resuming a queue preserves every direction, including the heavy lane.
do
 local siege=env.script.Parent.Siege
 local n,m=0,0
 local totalByLane=table.create(5,0)
 for day=1,60 do
  for crew=1,4 do
   for difficulty=1,3 do
    local t=R.town()
    t.day=day t.attempt=1+day%3 t.difficulty=difficulty t.phase=2
    local list=R.wave(day,crew,(day*3)%90,difficulty)
    assert(not siege.forecast(t,list,R))
    t.allies=2
    local scan=siege.forecast(t,list,R)
    assert(scan and scan.total==#list)
    local counts=table.clone(scan.counts)
    t.phase=3
    while #list>0 do
     local updated=siege.forecast(t,list,R)
     assert(updated.first==scan.first and updated.degrees==scan.degrees and updated.total==#list)
     local lane,a=siege.bearing(t,list[1],#list)
     local x,z=R.approach(t,a)
     assert(lane==scan.first and x==scan.x and z==scan.z and not R.yardObstacle(x,z,3,3))
     if list[1]=="Warboss" or list[1]=="Scrap Hauler" then assert(lane==3 and math.abs(x)<.01) end
     for i,value in counts do assert(updated.counts[i]==value) end
     counts[lane]-=1 totalByLane[lane]+=1
     table.remove(list,1) m+=1
     scan=siege.forecast(t,list,R)
    end
    for _,value in counts do assert(value==0) end
    assert(not scan)
    t.phase=1
    assert(not siege.forecast(t,{"Scrapper"},R))
    n+=1
   end
  end
 end
 for _,value in totalByLane do assert(value>0) end
 print("PASS",n,"dusk forecasts and",m,"matching night entries",table.concat(totalByLane,","))
end

-- An acolyte can only mend an existing defense during a raid. Check
-- both the powered threshold and the cap on the last two HP.
do
 local u=fresh()
 local q=R.player()
 local sim={t=u,models={},b={},runtime={a={deployed=true}},people={a=q},votes={},leader="a"}
 Campaign.install(sim)
 local refresh,redraw=0,0
 sim.regrid=function() refresh+=1 end
 sim.structure=function(b) assert(b.uid==1) redraw+=1 end
 local max=R.structureHP(u,C.buildings,2,1)
 local half=math.ceil(max/2)
 local b={id=2,tier=1,uid=1,x=7,z=2,hp=half-1}
 sim.b={b,{id=7,uid=2,x=0,z=0,hp=1},{id=2,uid=3,x=1,z=2,hp=0},{id=2,uid=4,x=2,z=2,hp=3}}
 for i=1,3 do sim.models[i]=rb.Instance.new("Model") end
 local home=rb.Vector3.zero
 u.phase=3
 assert(not sim.mend(home) and R.ricochet(u)==0)
 u.phase=1 u.allies=80
 assert(not sim.mend(home) and R.ricochet(u)==0 and R.forgeYield(u)==1)
 u.phase=3 u.generator=true
 assert(R.ricochet(u)==15 and R.forgeYield(u)==2)
 assert(not sim.mend(rb.Vector3.new(47,0,2)))
 assert(sim.mend(home)==b and refresh==1 and redraw==1 and b.hp==half+1)
 b.hp=max-1
 assert(sim.mend(home)==b and sim.models[1]:GetAttribute("Health")==max and b.hp==max)
 assert(not sim.mend(home) and refresh==1 and redraw==1)
 u.phase=1 u.market=true
 local position=rb.Vector3.new(-150,4,-80)
 local errorText
 sim.root=function() return {Position=position} end
 sim.notice=function(_,msg) errorText=msg end
 q.caps=100
 local meds=q.meds
 sim.manage("a","Buy",{id=2})
 assert(q.meds==meds and q.caps==100 and errorText=="Return to the roundhouse")
 position=rb.Vector3.new(-95,4,-60)
 sim.manage("a","Buy",{id=2})
 assert(q.meds==meds+1 and q.caps<100)
 print("PASS acolyte field work, production, defensive luck and west shop trade boundary")
end

-- The counter is a closed economy between any two players. An optimally
-- discounted buyer must not create value for the crew's best seller.
do
 local function desk(t)
  local sim={t=t,b={},models={},uid=0,cars={},enemies={},runtime={a={deployed=true},b={deployed=true},c={deployed=false}},
   people={a=R.player(),b=R.player(),c=R.player()},leader="a",votes={}}
  Campaign.install(sim)
  sim.int=function(k,lo,hi) return type(k)=="number" and k%1==0 and k>=lo and k<=hi end
  sim.root=function() return {Position=rb.Vector3.new(0,4,36)} end
  sim.notice=function() end sim.restocks=sim.notice sim.updateYard=sim.notice sim.resetCrew=sim.notice
  sim.structure=sim.notice
  sim.regrid()
  return sim
 end
 local prices={}
 for cha=1,10 do
  for _,class in {1,4} do
   for _,perk in {false,true} do
    local member=R.player()
    member.stats[4]=cha member.class=class member.perks[5]=perk
    table.insert(prices,member)
   end
  end
 end
 local sim=desk(R.town())
 sim.t.market=true sim.t.scrap=0
 for _,buyer in prices do
  for _,seller in prices do
   assert(R.ask(buyer)*R.shipment>R.bid(seller)*R.bundle)
   local b=table.clone(buyer) local v=table.clone(seller)
   sim.people.a=b sim.people.b=v b.caps=999 v.caps=0
   for _=1,5 do sim.manage("a","Buy",{id=3}) end
   for _=1,9 do sim.manage("b","Sell",{}) end
   assert(sim.t.scrap==0 and b.caps==999-5*R.ask(b) and v.caps==9*R.bid(v) and b.caps+v.caps<999)
  end
 end
 -- Scrapping discounted construction can never return more than it cost.
 for id,row in C.buildings do
  if id==R.cargo then continue end
  local lowest=R.player() lowest.class=5 lowest.perks[6]=true
  assert(R.cost(lowest,row[4])>math.floor(row[4]*.5))
 end
 print("PASS",(#prices)^2,"cross-player counter round trips, plus cheapest-build refund bounds")
 -- Exhaust the starting purse on all difficulties and origins. A call
 -- recovery is affordable even with an empty pack and no local cases.
 local n=0
 for diff,start in {38,22,10} do
  for class=1,9 do
   local t=R.town()
   t.difficulty=diff t.scrap=start
   local run=desk(t)
   local a,b=run.people.a,run.people.b
   R.origin(a,class)
   a.caps=0 b.caps=0
   while t.scrap>=6 do assert(run.spend("a",6)) end
   assert(t.scrap<6 and not t.market)
   run.manage("a","Buy",{id=3})
   assert(a.caps==0 and t.scrap<6)
   assert(not run.callBox("a",t,t.day,1) and not run.callBox("c",t,t.day,0))
   assert(not run.callBox("a",table.clone(t),1,0))
   assert(run.callBox("b",t,1,0) and not run.callBox("a",t,1,0))
   assert(roundtrip(t).call==1)
   assert(run.callBox("a",t,1,1) and not run.callBox("b",t,1,1))
   assert(a.caps==30 and b.caps==30 and a.xp==30 and run.people.c.caps==95 and t.scrap==26+start%6)
   assert(run.spend("a",12))
   t.shed=true t.maxCore=R.maxCore(t) t.core=t.maxCore
   run.manage("a","Build",{id=8,x=19,z=3,r=0})
   assert(run.grid.power==4 and run.grid.water==4 and t.reactorTier==1)
   t.phase=3 t.core=0
   assert(R.breach(t) and t.call==2 and roundtrip(t).call==2 and not run.callBox("a",t,1,1))
   t.phase=3
   assert(R.finish(t,true,false) and t.day==2 and t.call==0)
   run.dawn()
   assert(t.pop==3 and t.market and a.caps==65 and b.caps==65)
   assert(not run.callBox("a",t,1,0))
   n+=1
  end
 end
 local legacy=R.town() legacy.call=nil
 assert(roundtrip(legacy).call==0)
 for _,bad in {-1,.5,3,true,"0"} do legacy.call=bad assert(not encode(legacy)) end
 for day=1,60 do
  local point=R.phone(day)
  local t=R.town() t.day=day
  assert(point.id==1+(day-1)%R.lines)
  assert(point.x^2+point.z^2>126^2 and not R.yardObstacle(point.x,point.z,6,6))
  local run=desk(t)
  assert(R.callMarker(t,C.copy).x==point.x)
  t.phase=3
  assert(not R.callMarker(t,C.copy) and not run.callBox("a",t,day,0))
  t.call=1 t.core=0
  assert(R.breach(t) and t.call==1 and R.callMarker(t,C.copy).x==R.payBox.x)
  assert(run.callBox("b",t,day,1))
  t.phase=3
  assert(R.finish(t,true,true))
  assert(t.call==(if day<60 then 0 else 2))
 end
 print("PASS",n,"spent openings, 60 call sites, dusk, breach, migration and duplicate payout protection")
 -- Forecast worker priority, unlinked factories, industry focus, water
 -- surplus and dividend separately, under all job and recipe combinations.
 local shifts=0
 for people=0,5 do
  for job=1,4 do
   for recipe=1,3 do
    for pact=0,3 do
     local t=fresh()
     t.day=8 t.pop=people t.job=job t.recipe=recipe t.market=true
     t.generator=true t.shed=true t.reactorTier=2 t.phase=1
     t.crew={{paid=true},{paid=false},{paid=true},{paid=true}}
     t.allies=24+(if pact%2==1 then 64 else 0)
     local run=desk(t)
     local a,b,c=run.people.a,run.people.b,run.people.c
     a.caps=2 b.caps=3 a.owned=4 b.plates=2
     b.stats[5]=7 b.perks[7]=true
     c.stats[5]=10 c.perks[7]=true
     for i,id in {8,14,15,16,17,18,14,17,12,11} do
      local lot={id=id,uid=i,x=if i==8 then 65 else 20,z=10+i,tier=if i>=4 and i<=5 then 2 else 1,r=0,
       off=pact>=2 and i==5,hp=100}
      table.insert(run.b,lot)
     end
     local day=run.energy()
     local night=R.night(t,run.b,C.buildings,day.tech,day)
     assert(day.craft==15 and not night.active[8])
     assert(R.contract(t,night.counts[14])==(30+8*night.counts[14])*(if pact%2==1 then 2 else 1))
     local price=math.floor((35+night.counts[14]*24+math.max(0,4-people)*2)*(if pact%2==1 then 2 else 1)*(if job==3 then 1.5 else 1))
     assert(night.income==math.min(people,3)*4+price+45)
     local pa=R.shift(t,night,a,true,day.craft)
     local pb=R.shift(t,night,b,false,day.craft)
     assert(pa.wages==36 and pb.wages==0 and pa.net==pb.net-36)
     local before=c.caps
     t.phase=3 run.regrid()
     assert(R.finish(t,true,false)) run.dawn()
     assert(a.caps==2+pa.net and b.caps==3+pb.net and c.caps==before)
     assert(a.owned==4+pa.equipment and b.plates==2+pb.plates and a.owned<=5 and b.plates<=3)
     assert(a.reserve==80+pa.reserve and a.meds==2+pa.kits and b.reserve==a.reserve)
     assert(pa.kits==night.counts[15])
     shifts+=1
    end
   end
  end
 end
 local t=R.town()
 local run=desk(t)
 run.people.a.caps=0
 t.crew={{name="one",paid=true},{name="two",paid=true},{name="unpaid"},{name="three",paid=true},{name="four",paid=true}}
 local pay=R.shift(t,run.grid,run.people.a,true,3)
 assert(pay.lost==2 and pay.wages==24 and pay.net==11)
 run.dawn()
 assert(#t.crew==3 and t.crew[1].name=="unpaid" and t.crew[2].name=="three" and run.people.a.caps==11)
 print("PASS",shifts,"night ledgers, equipment and armor limits, production, guard retention and absent worker")
 -- An emergency hire attaches to the current active raid, not the
 -- regular paid roster. Persist only entitlement and the paying balance.
 local scenarios=0
 for day=3,60 do
  for attempt=1,3 do
   local town=fresh()
   town.day=day town.attempt=attempt town.defeats=attempt-1
   local shift=desk(town)
   local buyer,guest=shift.people.a,shift.people.b
   local dispatches=0
   shift.syncRelief=function() dispatches+=1 end
   local function buy(who,d,a)
    shift.manage(who,"Relief",{day=d or day,attempt=a or attempt,price=0,count=400})
   end
   town.phase=3
   assert(R.reliefOffer(town,buyer)==nil)
   buy("a")
   town.allies=8 town.sponsored=8 town.faction=4 town.pactDays[4]=3 town.pledgeDay=3
   for _,phase in {1,2} do
    town.phase=phase
    assert(R.reliefOffer(town,buyer)=="WattzDay")
    buy("a")
   end
   town.phase=3
   buy("a",day-1) buy("a",day,attempt+1) buy("c")
   shift.runtime.a.down=1 buy("a") shift.runtime.a.down=nil
   shift.runtime.a.car={} buy("a") shift.runtime.a.car=nil
   town.core=0 buy("a") town.core=town.maxCore
   assert(buyer.caps==95 and shift.people.c.caps==95 and not town.relief)
   buyer.caps=R.reliefPrice-1
   assert(R.reliefOffer(town,buyer)=="WattzShort")
   buy("a")
   assert(not town.relief and dispatches==0 and buyer.caps==89)
   buyer.caps=90 buyer.stats[4]=10 buyer.class=4 buyer.perks[5]=true
   assert(R.reliefOffer(town,buyer)=="WattzBuy")
   buy("a") buy("b") buy("a")
   assert(R.reliefOffer(town,guest)=="WattzPaid" and dispatches==1)
   assert(town.relief and #town.crew==0 and buyer.caps==0 and guest.caps==95)
   -- Keep the staged buyer's legal profile from the export and verify
   -- the actual charged balance survives the FLS2 round trip.
   buyer.stats[4]=6 buyer.perks[5]=false buyer.points=4
   local raid={crew=2,defeated=false,pending=if day==50 then {"Warboss"} else {},live={},wait=0,seconds=138}
   local fixture={town=town,people={["1"]=buyer,["2"]=guest},buildings={},raid=raid}
   local code,err=Saves.encode(fixture)
   assert(code,err)
   local restored=assert(Saves.decode(code))
   assert(restored.town.relief and restored.people["1"].caps==0 and restored.people["2"].caps==95)
   assert(not encode(town),"paid surge without a raid")
   shift.t=restored.town
   buy("b")
   assert(guest.caps==95 and dispatches==1)
   restored.town.core=0
   assert(R.breach(restored.town) and not restored.town.relief)
   assert(R.finish(town,true,true) and not town.relief and (day~=60 or not R.reliefOffer(town,guest)))
   scenarios+=1
  end
 end
 local absent=R.town()
 absent.relief=nil
 assert(roundtrip(absent).relief==false)
 for _,bad in {true,1,"yes"} do absent.relief=bad assert(not encode(absent)) end
 local off=desk(R.town())
 local primary,paidBy,other={UserId=1},{UserId=4},{UserId=9}
 off.leader=primary
 off.runtime={[primary]={deployed=false},[paidBy]={deployed=true},[other]={deployed=true}}
 off.people={[primary]=R.player(),[paidBy]=R.player(),[other]=R.player()}
 for _,member in off.people do member.caps=0 end
 for idx=1,8 do table.insert(off.t.crew,{name=tostring(idx),paid=true}) end
 off.regrid()
 local news=off.dawn()
 assert(off.people[primary].caps==0 and off.people[paidBy].caps==11 and off.people[other].caps==35)
 assert(#off.t.crew==2 and string.find(news,private.NoticeQuit:format(6),1,true))
 print("PASS",scenarios,"emergency contracts through win, loss and raid reload plus substitute payroll")
end
