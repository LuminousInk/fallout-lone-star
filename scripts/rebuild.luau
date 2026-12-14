-- Continue a real opening. Only the interval after the first dawn is
-- staged. Carry the original people, town, governor, well and two cargo
-- lots forward. Restore the same town once more at the beacon.
local route=require(script.Parent.Opening)
local C=require(game:GetService("ReplicatedStorage").Shared.Catalog)
local Trip={act=route.act,log=route.log}
local saves,alloy,beacon=0,0,0
function Trip.save() saves+=1 end
function Trip.notice(message)
 if message==C.copy.AlloyHint then alloy+=1 end
 if message==C.copy.BeaconHint then beacon+=1 end
end
function Trip.stage(record,n)
 local t=record.town
 assert(saves==1 and t.day==2 and t.pop==3 and t.market,"First dawn required")
 assert(t.name=="Coyote Yard" and t.claimed[5] and t.shed and t.generator and t.powerDay==1,"Lost governor")
 assert(#record.buildings==3 and record.buildings[3].id==8,"No original well")
 t.day=44 t.phase=3 t.core=1 t.scrap=400 t.sponsored=96
 t.claimed[8]=true t.claimed[7]=true t.frame=true
 record.stock=nil record.preparation=nil
 record.raid={crew=n,defeated=false,pending={},wait=0,seconds=128,
  live={{kind="Scrapper",x=10.5,z=12.6,hp=43,call=0,wait=1.35}}}
end
function Trip.read(s,root)
 local a=route.read(s,root)
 if not a then return end
 local t=s.town
 a.exports=saves a.feeder=t.core a.attempt=t.attempt a.shelter=t.shelterDay
 a.installed=t.powerDay a.first=t.firstBand a.forge=s.grid.forge
 a.alloy=alloy a.beacon=beacon a.failures=t.defeats
 for _,b in s.buildings do if b.id==8 then a.pump=b.uid end end
 return a
end
function Trip.exercise(signal,reports,leader,await,all)
 local n=0
 for _ in reports do n+=1 end
 route.exercise(signal,reports,leader,await,all)
 local well=reports[leader].opening.pump
 local function check(label,fn)
  all(label,9,function(s)
   local a=s.opening
   return a and a.pump==well and s.water==4 and a.shelter==1 and a.installed==1 and s.roof
    and a.generator and a.refinery and s.settlement=="Coyote Yard" and s.flag==5 and fn(s,a)
  end)
 end
 local function log(label)
  local s=reports[leader]
  local row=table.clone(s.opening)
  row.event=label row.power=s.power row.scrap=s.scrap row.pop=s.pop
  row.pacts=s.pacts row.day=s.day row.coreTier=s.coreTier
  table.insert(Trip.log,row)
 end
 local function send(action,data)
  task.wait(.33)
  signal:FireClient(leader,action,data or {})
 end
 local function save(k)
  send("Export")
  await("Save "..k,6,function() return reports[leader].opening.exports==k end)
 end
 local function night(day,tier)
  for _,step in {2,3,1} do
   workspace:SetAttribute("AdvancePhase",true)
   check("Advance day "..day.." phase "..step,function(s)
    return s.phase==step and s.day==(if step==1 then day+1 else day) and s.coreTier==tier
   end)
  end
 end
 night(1,2)
 check("First dawn, welfare and trade on the original well",function(s,a)
  return s.pop==3 and a.first==2 and s.market and s.power==12 and s.scrap==18
 end)
 log("First band")
 save(1)
 send("Stage",n)
 check("Day 44 loss retains the governor, household and market",function(s,a)
  return s.day==44 and a.feeder==720 and s.coreTier==2 and s.power==12 and s.pop==3 and a.first==2
   and a.failures==1 and a.attempt==2 and s.phase==1 and s.scrap==280 and s.market and s.pacts==0
 end)
 log("Breach")
 send("Repair")
 check("Repair the damaged yard",function(s,a) return a.feeder==1800 and s.scrap==241 end)
 send("Build",{id=17,x=26,z=12,r=0})
 check("Build and staff the forge",function(s,a) return s.count==2 and a.forge==1 and s.scrap==201 end)
 task.wait(.4)
 signal:FireAllClients("Vote",{id=6})
 check("First signed pact",function(s) return s.primary==6 and s.pacts==32 end)
 send("Reactor",{id=3})
 check("One pact cannot upgrade",function(s,a) return s.coreTier==2 and s.scrap==201 and (not s.leader or a.alloy==1) end)
 task.wait(.4)
 signal:FireAllClients("Vote",{id=7})
 check("Two legal pacts",function(s) return s.primary==6 and s.pacts==96 end)
 send("Reactor",{id=3})
 check("Overdrive",function(s) return s.coreTier==3 and s.power==24 and s.scrap==141 end)
 log("Overdrive")
 send("Reactor",{id=4})
 check("Still day 44",function(s,a) return s.coreTier==3 and s.scrap==141 and (not s.leader or a.beacon==1) end)
 night(44,3)
 send("Reactor",{id=4})
 local function final(s,a)
  return s.day==45 and s.coreTier==4 and s.power==40 and s.scrap==57 and s.pacts==96
   and a.feeder==1800 and a.first==2 and a.failures==1 and a.attempt==1 and a.forge==1
 end
 check("Full beacon in the original campaign",final)
 log("Beacon")
 save(2)
 send("Service",{id=well,mode="Disable"})
 all("Witness loss of water before reloading",6,function(s) return s.water==0 end)
 send("RejoinRaid")
 check("Restore the first well and final reactor in the same campaign",final)
 log("Original yard restored")
end
return Trip
