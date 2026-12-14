-- Studio only. Exercise conflicting edits, damaged imports and one
-- real raid impact against a wall built by the test party.
local Trip={log={}}
local R=require(game:GetService("ReplicatedStorage").Shared.Rules)
local saves=0
function Trip.save() saves+=1 end
function Trip.stage(record,raid)
 local b=record.buildings[3]
 assert(#record.buildings==3 and b.id==1 and b.x==18 and b.z==11,"Missing test wall")
 if raid.rows then
  record.preparation=nil record.stock=nil
  local t=record.town
  t.day=7 t.awake=true t.scrap=130 t.market=true
  t.shed=true t.shelterDay=1 t.generator=true t.powerDay=2 t.reactorTier=2 t.claimed[5]=true
  t.maxCore=R.maxCore(t) t.core=t.maxCore
  return
 end
 b.hp=1
 if raid.live then
  record.preparation=nil
  record.town.awake=true
  record.town.phase=3
  record.raid={crew=raid.n,defeated=false,pending={},wait=0,seconds=120,
   live={{kind="Scrapper",x=21,z=11,hp=43,call=0,wait=.5}}}
 end
end
function Trip.read(s)
 local a={saves=saves,wall=0,hp=0,seen=false,xp=s.p.xp,rows=0,mask=0}
 for _,b in s.buildings do
  if b.id==1 and b.x==18 and b.z==11 then a.wall=b.uid a.hp=b.hp end
  if b.id==1 and b.z==54 and b.r==0 then
   local slot=(b.x+15)/10
   assert(slot%1==0 and slot>=0 and slot<=3 and b.hp==170,"Unexpected wall position or integrity")
   a.mask=bit32.bor(a.mask,2^slot)
   a.rows+=1
   a.ids=(a.ids or 0)+2^b.uid
   if slot==0 then a.start=b.uid end
  end
 end
 for _,model in workspace.Construction:GetChildren() do
  if model:GetAttribute("Building")==a.wall then a.seen=true end
 end
 return a
end
function Trip.exercise(signal,reports,leader,await,all)
 local n=0
 for _ in reports do n+=1 end
 local initial=reports[leader].scrap
 local crate=reports[leader].cargo.uid
 local function send(action,args,everyone)
  task.wait(.44)
  if everyone then signal:FireAllClients(action,args) else signal:FireClient(leader,action,args or {}) end
 end
 local function save(i)
  send("Export")
  await("Save "..i,7,function() return reports[leader].opening.saves==i end)
 end
 local function check(label,uid,hp,cost,phase)
  all(label,9,function(s)
   local a,cargo=s.opening,s.cargo
   return a and a.saves~=nil and s.scrap==initial-cost and s.phase==phase and a.wall==uid
    and a.hp==hp and s.count==(if uid==0 then 0 else 1) and a.seen==(uid>0)
    and s.freight==2 and cargo.uid==crate and cargo.rev==1 and cargo.x==-34 and cargo.z==14 and cargo.r==1
  end)
  local s=reports[leader]
  table.insert(Trip.log,{event=label,wall=uid,hp=hp,scrap=s.scrap,phase=s.phase,rev=s.cargo.rev})
 end
 send("Tow",{uid=crate,rev=0,x=-34,z=14,r=1},true)
 check("Contested tow",0,0,0,1)
 send("Build",{id=1,x=18,z=11,r=1},true)
 await("Wall id",6,function() return reports[leader].opening.wall>0 end)
 local id=reports[leader].opening.wall
 check("Contested footprint",id,170,6,1)
 save(1)
 send("Service",{id=id,mode="Remove"},true)
 check("Leader refund once",0,0,3,1)
 send("Stage",{live=false})
 check("Load damaged wall",id,1,6,1)
 send("Service",{id=id,mode="Repair"},true)
 check("Repair once",id,170,13,1)
 save(2)
 send("Stage",{live=true,n=n})
 check("Lost to assault with partial salvage",0,0,11,3)
 send("Service",{id=id,mode="Remove"},true)
 task.wait(.75)
 check("No second salvage",0,0,11,3)
 send("RejoinRaid")
 check("Repaired wall restored",id,170,13,1)
 send("Stage",{rows=true})
 local function verify(name,amount,pieces,bits)
  all(name,7,function(s)
   local a=s.opening
   return s.day==7 and s.scrap==amount and s.count==pieces+1 and s.freight==2
    and a.wall==id and a.hp==170 and a.rows==pieces and a.mask==bits
  end)
  table.insert(Trip.log,{event=name,scrap=amount,sections=pieces,positions=bits})
 end
 verify("Stage a recovered yard",130,0,0)
 local prior={}
 for pl,r in reports do prior[pl]=r.opening.xp end
 send("Build",{id=1,x=-15,z=54,r=1,run=-3},true)
 task.wait(.82)
 verify("Fourth section at the pit rejects the entire row",130,0,0)
 send("Build",{id=1,x=-15,z=54,r=0,run=3},true)
 verify("Simultaneous wall rows cost exactly 24",106,4,15)
 local function winner()
  local winners=0
  for pl,r in reports do
   local xp=r.opening.xp-prior[pl]
   if xp==36 then winners+=1 elseif xp~=0 then return false end
  end
  return winners==1
 end
 await("Only the builder gains experience",4,winner)
 send("Build",{id=1,x=15,z=54,r=0,run=-3},true)
 send("Build",{id=1,x=-15,z=34,r=1,run=2},true)
 task.wait(.85)
 verify("Replayed and partly overlapping rows both fail",106,4,15)
 assert(winner(),"Duplicate build experience")
 save(3)
 local ids=reports[leader].opening.ids
 send("Service",{id=reports[leader].opening.start,mode="Remove"})
 verify("Remove a single end panel",109,3,14)
 send("RejoinRaid")
 all("Reload span and preserve separate wall ids",6,function(s) return s.home and s.opening.ids==ids end)
 verify("Wall run restored",106,4,15)
 assert(winner(),"Reward changed on import")
end
return Trip
