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
local shared={Rules=R,Catalog=C}
function shared:WaitForChild(k) return self[k] end
local services={RunService={IsStudio=function() return true end},ReplicatedStorage={Shared=shared,WaitForChild=shared.WaitForChild},
 HttpService={JSONEncode=function(_,v) return serde.encode("json",v) end,JSONDecode=function(_,v) return serde.decode("json",v) end}}
local env={game={GetService=function(_,k) return services[k] end},script={Parent={DialogueText=private,Party=module("server/Party"),Siege=module("server/Siege"),Stock=module("server/Stock"),Structures={}}},
 require=function(v) return v end,Vector3=rb.Vector3,CFrame=rb.CFrame,Enum=rb.Enum,Color3=rb.Color3,Instance=rb.Instance}
local Saves=module("server/Saves",env)
local Campaign=module("server/Campaign",env)
local sites=module("server/Embassies",env)
local p=R.player()
local function fresh()
 local t=R.town()
 t.day=3
 t.claimed=table.create(7,true)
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
s.clearEnemies=function(id) assert(id==8) s.converted=true end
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
t.won=true assert(not R.available(t,C.factions[7]))
print("PASS seven leaders, 5040 signing orders, co-op voting, legacy migration, save validation and stacked bonuses")
