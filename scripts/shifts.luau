-- Disposable two- and four-client Studio tests. Render the actual
-- assignment rows and pay slip to compare each forecast to the next dawn.
local shared=game:GetService("ReplicatedStorage").Shared
local C=require(shared.Catalog)
local R=require(shared.Rules)
local Trip={log={}}
local saves,stale=0,0
function Trip.save() saves+=1 end
function Trip.notice(message)
 if message==C.copy.ShiftTaken then stale+=1 end
end
function Trip.stage(record,args)
 local t=record.town
 local lots=record.buildings
 local function add(id,x,z,assign)
  local ok,why=R.legal(C.buildings,lots,id,x,z,0,70)
  assert(ok,why)
  local b={uid=#lots+1,id=id,tier=1,hp=C.buildings[id][5],x=x,z=z,r=0,off=id==12}
  if assign then b.assigned=true end
  table.insert(lots,b)
 end
 record.stock=nil record.preparation=nil
 if args.full then
  assert(#lots==15 and t.priority==7,"Lost original assignments")
  t.pop=10
  lots[14].off=false
  lots[3].hp=130
  add(13,-10,60,false)
  return
 end
 assert(#lots==2,"Need an unchanged yard")
 t.day=11 t.awake=true t.scrap=110 t.pop=6 t.firstBand=2 t.market=true
 t.shed=true t.shelterDay=1 t.generator=true t.powerDay=3 t.reactorTier=2 t.claimed[5]=true
 t.maxCore=R.maxCore(t) t.core=t.maxCore
 for _,row in {{6,25,52},{7,-17,36},{8,-19,3},{9,22,25},{13,15,37},{14,-5,50},{15,-19,50},{16,-39,11},{17,26,12},{18,6,62},{11,40,11},{12,32,23},{19,9,46}} do
  add(row[1],row[2],row[3],R.plot(row[1]))
 end
end
local stamp,latest
function Trip.read(s)
 local t=s.town
 if t.day<11 then return {saves=saves} end
 local p=s.p
 local fields={t.day,t.phase,t.recipe,t.pop,t.priority,saves,stale,p.caps,p.owned,p.plates,p.reserve,p.meds}
 for _,b in s.buildings do
  table.insert(fields,table.concat({b.uid,b.tier,b.dawns or 0,tostring(b.assigned),tostring(b.off),b.hp},"/"))
 end
 local key=table.concat(fields,",")
 if key==stamp then return latest end
 local modules=game.Players.LocalPlayer.PlayerScripts.Game
 local board=require(modules.ShiftBoard)
 local pay=require(modules.Exchange)
 local panel=Instance.new("Frame")
 local function ignore() end
 board.draw(panel,s,{},ignore)
 local q=panel.PlotQueue
 local a={saves=saves,stale=stale,priority=t.priority,plots=0,live=0,next=0,done=0,closed=0,
  low=4,high=0,rank=0,complete=0,credit=p.caps,meds=p.meds,reserve=p.reserve,owned=p.owned,plates=p.plates,recipe=t.recipe}
 for _,b in s.buildings do
  if b.uid<3 or b.uid>12 then continue end
  local row=q["Lot"..b.uid]
  local now,result=row.Current.Text,row.Dawn.Text
  if now==C.copy.ShiftWork then a.live+=1 end
  if result==C.copy.ShiftFinish then a.done+=1 end
  if result==C.copy.ShiftWork or result==C.copy.ShiftFinish then a.next+=1 end
  if result==C.copy.ShiftTop then a.closed+=1 end
  a.plots+=1
  a.low=math.min(a.low,b.tier) a.high=math.max(a.high,b.tier)
  a.rank+=(b.dawns or 0)
  if not b.assigned then a.complete+=1 end
  if b.uid==3 then a.home=now a.health=b.hp end
  if b.uid==7 then a.farm=now a.pin=row:FindFirstChild("Unpin")~=nil end
  if b.uid==12 then a.pool=now a.dark=result end
 end
 panel:ClearAllChildren()
 pay.draw(panel,s,{},true,ignore)
 for _,name in {"Net","Reserve","Kits","Equipment","Plates"} do
  a["due"..name]=assert(tonumber(panel:FindFirstChild(name,true).Text),"Non-numeric forecast")
 end
 panel:Destroy()
 stamp=key latest=a
 return a
end
function Trip.exercise(signal,reports,leader,await,all)
 local guest
 for pl in reports do if pl~=leader then guest=pl break end end
 local w=C.copy
 local function log(event)
  local s=reports[leader]
  local row=table.clone(s.opening)
  row.event=event row.members=s.pop row.scrap=s.scrap row.day=s.day row.phase=s.phase
  table.insert(Trip.log,row)
 end
 local function send(action,data,who)
  task.wait(.44)
  signal:FireClient(who or leader,action,data or {})
 end
 local function save(i)
  send("Export")
  await("Save "..i,6,function() return reports[leader].opening.saves==i end)
 end
 local function check(name,fn)
  all(name,9,function(s,pl)
   local a=s.opening
   return a and a.plots==10 and fn(s,a,pl)
  end)
 end
 save(1)
 send("Stage",{})
 check("One idle resident after five operators",function(s,a)
  return s.power==17 and s.spare==0 and s.pop==6 and a.live==6 and a.next==6 and a.home==w.ShiftWork
   and a.farm==w.ShiftStaff and a.pool==w.ShiftWork and a.dark==w.ShiftPower
 end)
 log("Day and night")
 send("Service",{id=7,mode="Prioritize",prior=0},guest)
 check("Guest reserves the free worker",function(_,a) return a.priority==7 and a.pin and a.farm==w.ShiftWork and a.home==w.ShiftStaff end)
 send("Service",{id=4,mode="Prioritize",prior=0})
 check("Old selection cannot replace the guest's new choice",function(_,a,pl) return a.priority==7 and (pl~=leader or a.stale>0) end)
 send("Service",{id=15,mode="Disable"})
 check("Motor pool loses relay",function(_,a) return a.pool==w.ShiftLink and a.dark==w.ShiftLink and a.home==w.ShiftWork end)
 send("Service",{id=15,mode="Enable"})
 check("Daylight returns",function(_,a) return a.pool==w.ShiftWork and a.dark==w.ShiftPower end)
 log("Priority")
 save(2)
 send("Service",{id=7,mode="Release"})
 check("Release returns priority to the first eligible plot",function(_,a) return a.priority==0 and a.farm==w.ShiftWait and a.home==w.ShiftWork end)
 send("Stage",{full=true})
 check("Reload with full staff and stored power",function(s,a)
  return s.count==14 and s.pop==10 and a.live==10 and a.next==10 and a.priority==7 and a.health==130
   and a.rank==0 and a.low==1 and a.high==1 and a.done==0
 end)
 log("Staffed")
 for i=1,5 do
  local recipe=({1,2,2,3,3})[i]
  send("Recipe",{id=recipe})
  check("Shift forecast "..i,function(s,a)
   return s.phase==1 and s.day==10+i and a.recipe==recipe and a.next==10 and a.done==((i==2 or i==5) and 10 or 0)
  end)
  local expected={}
  for pl,s in reports do expected[pl]=s.opening end
  for phase=2,3 do
   workspace:SetAttribute("AdvancePhase",true)
   check("Forecast holds "..i.."/"..phase,function(s,a,pl)
    return s.phase==phase and s.day==10+i and a.next==10 and a.done==expected[pl].done and (phase~=3 or s.power==16)
   end)
  end
  workspace:SetAttribute("AdvancePhase",true)
  local tier=if i==5 then 3 elseif i>=2 then 2 else 1
  local progress=({10,0,10,20,0})[i]
  check("Ten plots and personal production settle "..i,function(s,a,pl)
   local before=expected[pl]
   return s.day==11+i and s.phase==1 and a.low==tier and a.high==tier and a.rank==progress
    and a.health==({130,215,300})[tier]
    and a.credit==before.credit+before.dueNet and a.meds==before.meds+before.dueKits
    and a.reserve==before.reserve+before.dueReserve and a.owned==before.owned+before.dueEquipment
    and a.plates==before.plates+before.duePlates and s.scrap==110+10*i
  end)
  log("Dawn "..i)
  if i==1 then
   save(3)
   send("Service",{id=7,mode="Unpin",prior=7})
   check("Unpin leaves the first shift intact",function(_,a) return a.priority==0 and a.rank==10 and a.next==10 end)
   send("RejoinRaid")
   check("Mid-upgrade restore",function(_,a) return a.priority==7 and a.done==10 and a.rank==10 end)
  end
 end
 check("Completed crews released",function(s,a)
  return a.closed==10 and a.complete==10 and a.priority==0 and a.next==0 and a.plates==3 and s.spare==s.pop-5
 end)
 log("All complete")
end
return Trip
