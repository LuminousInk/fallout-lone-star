-- Disposable Studio clients. Stage the governor, signed pact, first three
-- residents and cash from a genuine campaign export. No lots are staged.
local RS=game:GetService("ReplicatedStorage")
local R=require(RS.Shared.Rules)
local C=require(RS.Shared.Catalog)
local Trip={log={}}
local saves=0
local A,B,FARM=7,8,9
function Trip.save()
 saves+=1
end
function Trip.stage(record)
 assert(saves==1,"Stage only the clean initial export")
 local t=record.town
 t.day=3 t.pop=3 t.firstBand=2 t.market=true t.scrap=600 t.awake=true
 t.shed=true t.shelterDay=1 t.claimed[5]=true
 t.generator=true t.powerDay=2 t.reactorTier=2
 t.claimed[7]=true t.frame=true
 t.allies=64 t.sponsored=64 t.faction=7 t.pledgeDay=3 t.pactDays[7]=3
 t.maxCore=R.maxCore(t) t.core=t.maxCore
 record.stock=nil
end
function Trip.read(s)
 local t=s.town
 local now=R.grid(t,s.buildings,C.buildings,s.grid.tech)
 local night=R.night(t,s.buildings,C.buildings,s.grid.tech,now)
 local growth=R.growth(t,night)
 local row={exports=saves,load=s.grid.load,net=growth.change,expected=growth.population,room=growth.capacity,
  caps=growth.caps,salvage=growth.scrap,advice=R.advice(growth,night,s.buildings),reason=growth.reason,online=table.find(s.online,FARM)~=nil,
  plot=now.plots[FARM],link=now.links[FARM],food=now.food,guide=s.objective.guide,trade=s.grid.income}
 for _,b in s.buildings do
  if b.uid==A then row.primary=not b.off end
  if b.uid==B then row.backup=not b.off end
  if b.uid==FARM then
   row.assigned=b.assigned==true row.dawns=b.dawns or 0 row.tier=b.tier
  end
 end
 local built=workspace:FindFirstChild("Construction")
 if built then
  for _,m in built:GetChildren() do
   if m:GetAttribute("Building")~=FARM or not m.PrimaryPart then continue end
   row.working=m:GetAttribute("Developing")
   local cable=m.PrimaryPart:FindFirstChild("Feed")
   if cable and not cable.Enabled then row.parent=0
   elseif cable and cable.Attachment0 and cable.Attachment0.Parent and cable.Attachment0.Parent.Parent then
    row.parent=cable.Attachment0.Parent.Parent:GetAttribute("Building")
   end
  end
 end
 row.workers=0 row.walking=0 row.residents=0 row.meshes=0
 local figures={}
 local friends=workspace:FindFirstChild("Crew")
 if friends then
  for _,worker in friends:GetChildren() do
   if worker:GetAttribute("Worksite")==FARM then row.workers+=1 end
   if worker:GetAttribute("Arriving") then row.walking+=1 end
   if worker.Name=="Resident" then
    row.residents+=1
    local mesh=worker:FindFirstChild("PortraitMesh")
    if mesh and mesh:FindFirstChild("Jaw",true) then
     local role=worker:GetAttribute("Kind")
     if not figures[role] then row.meshes+=1 figures[role]=true end
    end
   end
  end
 end
 return row
end
function Trip.exercise(signal,reports,leader,await,all)
 local function log(name)
  local s=reports[leader]
  local row=table.clone(s.opening)
  row.event=name row.day=s.day row.scrap=s.scrap row.spare=s.spare row.pop=s.pop row.balance=s.caps
  table.insert(Trip.log,row)
 end
 local function save(n)
  task.wait(.4)
  signal:FireClient(leader,"Export",{})
  await("Checkpoint "..n,5,function() return reports[leader].opening.exports==n end)
  task.wait(.4)
 end
 local function shared(uid,mode)
  task.wait(.34)
  signal:FireAllClients("Service",{id=uid,mode=mode})
  task.wait(.48)
 end
 local function check(name,fn,seconds)
  all(name,seconds or 7,function(s)
   return s.opening and s.primary==7 and s.pacts==64 and s.power==12 and fn(s,s.opening)
  end)
 end
 local function linked(a,uid)
  return a.online and a.working and a.assigned and a.link==uid and a.parent==uid and a.load==2
     and a.plot=="PlotProgress" and a.food==9 and a.room==6
 end
 local function paused(a)
  return a.assigned and not a.online and not a.working and not a.link and a.parent==0 and a.load==1
     and a.plot=="PlotOff" and a.food==3 and a.room==3 and a.reason=="NeedFood" and a.advice=="FixLink" and not a.primary and not a.backup
 end
 local function nextPhase(day,index)
  workspace:SetAttribute("AdvancePhase",true)
  check(("Day %d phase %d"):format(day,index),function(s,a)
   return s.phase==index and s.day==day and (index==1 or a.guide=="Feeder")
  end)
 end
 save(1)
 signal:FireClient(leader,"Stage",{})
 check("Day three, three settlers and no player buildings",function(s,a)
  return s.count==0 and s.day==3 and s.scrap==600 and s.pop==3 and a.net==-1 and a.reason=="NeedWell"
 end)
 local budget=600
 for i,rec in {{8,19,3},{8,-19,3},{6,23,15},{14,-18,41},{19,10,40},{19,18,37},{13,9,58}} do
  local id,x,z=table.unpack(rec)
  budget-=C.buildings[id][4]
  task.wait(.34)
  signal:FireClient(leader,"Build",{id=id,x=x,z=z,r=0})
  check(("Built %s at %d,%d"):format(C.buildings[id][1],x,z),function(s,a)
   return s.count==i and s.scrap==budget and (i~=4 or (a.net==0 and a.reason=="NeedFood"))
  end)
 end
 shared(FARM,"Assign")
 check("Shared assignment, real worker, closest pole and 2x trade",function(s,a)
  return s.spare==1 and a.workers==1 and linked(a,A) and a.trade==80 and a.caps==115 and a.net==3 and a.expected==6
 end,19)
 log("Operating")
 shared(A,"Disable")
 check("Farm retains power on the longer route",function(s,a)
  return not a.primary and a.backup and linked(a,B) and s.spare==1 and a.net==3
 end)
 log("Rerouted")
 shared(B,"Disable")
 check("No spare circuit, no growth",function(s,a) return paused(a) and a.net==0 and s.spare==2 end)
 log("Outage")
 save(2)
 shared(A,"Enable")
 check("Power comes back",function(_,a) return linked(a,A) end)
 signal:FireClient(leader,"RejoinRaid",{})
 check("Reload kept layout, lost feeds, assigned worker and forecast",function(s,a)
  return a.net==0 and paused(a) and s.scrap==budget and s.count==7 and s.spare==2
 end)
 log("Restored outage")
 shared(B,"Enable")
 check("Backup route restores three expected arrivals",function(_,a) return linked(a,B) and a.net==3 end)
 nextPhase(3,2)
 nextPhase(3,3)
 local first=reports[leader].caps
 nextPhase(4,1)
 check("Dawn confirms two extra arrivals per forecast and gross income for every player",function(s,a)
  return s.pop==6 and a.residents==6 and a.walking==3 and a.dawns==1 and a.reason=="NeedBeds"
    and s.scrap==budget+10 and s.caps==first+115 and s.spare==4 and linked(a,B)
 end)
 log("Three arrivals")
 check("New settlers walked to the apron with six distinct skinned models",function(_,a) return a.walking==0 and a.residents==6 and a.meshes==6 end,20)
 log("At home")
 nextPhase(4,2)
 nextPhase(4,3)
 shared(B,"Disable")
 check("Live siege interruption predicts a departure and suspends work",function(s,a)
  return s.phase==3 and paused(a) and a.expected==5 and a.net==-1 and s.spare==5
 end)
 log("Interrupted during siege")
 nextPhase(5,1)
 check("One resident departs and construction pauses for exactly one dawn",function(s,a)
  return s.pop==5 and a.residents==5 and a.dawns==1 and a.tier==1 and s.caps==first+230 and s.scrap==budget+20 and paused(a)
 end)
 log("Departure")
 shared(A,"Enable")
 check("Short feed serves the last vacancy",function(_,a) return linked(a,A) and a.net==1 end)
 nextPhase(5,2)
 nextPhase(5,3)
 nextPhase(6,1)
 check("Housing caps the next band and farm develops once",function(s,a)
  return s.pop==6 and a.residents==6 and s.caps==first+345 and s.scrap==budget+30 and a.online
    and a.tier==2 and a.dawns==0 and a.food==15 and a.reason=="NeedBeds" and a.parent==A
 end)
 log("Growth restored")
end
return Trip
