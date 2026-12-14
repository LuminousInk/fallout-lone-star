-- Studio only. Exercise conflicting edits, damaged imports and one
-- real raid impact against a wall built by the test party.
local Trip={log={}}
local saves=0
function Trip.save() saves+=1 end
function Trip.stage(record,raid)
 local b=record.buildings[3]
 assert(#record.buildings==3 and b.id==1 and b.x==18 and b.z==11,"Missing test wall")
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
 local a={saves=saves,wall=0,hp=0,seen=false}
 for _,b in s.buildings do
  if b.id==1 then a.wall=b.uid a.hp=b.hp end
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
end
return Trip
