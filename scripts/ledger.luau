-- Disposable QA only. Read the actual fields built by the wrist UI, then
-- compare each client's forecast with that member's following dawn snapshot.
local shared=game:GetService("ReplicatedStorage").Shared
local C=require(shared.Catalog)
local R=require(shared.Rules)
local Trip={log={}}
local saves=0
function Trip.save() saves+=1 end
function Trip.stage(record)
 local t=record.town
 local b=record.buildings
 t.day=7 t.awake=true
 t.shed=true t.shelterDay=1 t.generator=true t.powerDay=3 t.reactorTier=2 t.claimed[3]=true t.claimed[5]=true
 t.pop=5 t.market=true t.firstBand=2 t.scrap=142 t.core=1800 t.maxCore=1800
 t.crew={{name="Contract guard",kind="Mercenary",paid=true}}
 t.allies=8 t.sponsored=8 t.faction=4 t.pledgeDay=3 t.pactDays[4]=3
 for _,row in {{8,-19,3},{17,26,12},{14,-20,36},{13,14,34},{6,25,51},{15,-4,50}} do
  local id,x,z=table.unpack(row)
  assert(R.legal(C.buildings,b,id,x,z,0,R.radius(t)))
  table.insert(b,{id=id,x=x,z=z,uid=#b+1,r=0,hp=C.buildings[id][5],tier=1,off=false})
 end
 record.stock=nil record.preparation=nil
end
local stamp,values
function Trip.read(s)
 local t,p,g=s.town,s.p,s.grid
 local key=table.concat({t.day,t.phase,t.job,t.recipe,g.income,g.load,p.caps,p.owned,p.plates,p.reserve,p.meds,saves},",")
 if key==stamp then return values end
 local a={exports=saves,job=t.job,recipe=t.recipe,fees=#t.crew,owned=p.owned,plates=p.plates,
  reserve=p.reserve,meds=p.meds,caps=p.caps,day=t.day,phase=t.phase}
 if t.day>=7 then
  local screen=require(game.Players.LocalPlayer.PlayerScripts.Game.Exchange)
  local panel=Instance.new("Frame")
  screen.draw(panel,s,{},true,function() end)
  for _,name in {"Net","Gross","Reserve","Kits","Equipment","Plates"} do
   a["due"..name]=assert(tonumber(panel:FindFirstChild(name,true).Text))
  end
  a.wages=panel.PayLedger.Wages.Text
  panel:Destroy()
 end
 values=a stamp=key
 return values
end
function Trip.exercise(signal,reports,leader,await,all)
 local guest
 for pl in reports do if pl~=leader then guest=pl break end end
 local function log(label)
  local a=table.clone(reports[leader].opening)
  a.event=label a.guestPay=reports[guest].opening.dueNet a.guestCash=reports[guest].caps
  table.insert(Trip.log,a)
 end
 local function check(label,fn)
  all(label,8,function(s,pl)
   local a=s.opening
   return a and a.dueNet and a.fees==1 and a.dueNet==a.dueGross-(if s.leader then 12 else 0)
    and a.wages==(if s.leader then "-12" else C.copy.GuardOther) and fn(s,a,pl)
  end)
 end
 local function send(act,data)
  task.wait(.42)
  signal:FireClient(leader,act,data)
 end
 local function settle(day)
  local balances={}
  for pl,s in reports do balances[pl]=s.opening end
  for _,phase in {2,3} do
   workspace:SetAttribute("AdvancePhase",true)
   check("Day "..day.." forecast holds through phase "..phase,function(s,a,pl)
    local b=balances[pl]
    return s.phase==phase and s.day==day and a.dueNet==b.dueNet and a.dueEquipment==b.dueEquipment and a.dueReserve==b.dueReserve
   end)
  end
  workspace:SetAttribute("AdvancePhase",true)
  check("Day "..(day+1).." matches all six readouts",function(s,a,pl)
   local b=balances[pl]
   return s.day==day+1 and s.phase==1 and s.caps==b.caps+b.dueNet and a.reserve==b.reserve+b.dueReserve
    and a.owned==b.owned+b.dueEquipment and a.plates==b.plates+b.duePlates and a.meds==b.meds+b.dueKits
  end)
 end
 send("Export",{})
 await("Day one export",6,function() return reports[leader].opening.exports==1 end)
 send("Stage",{})
 check("Day seven posted rates",function(s,a)
  return s.caps==95 and s.day==7 and s.power==12 and s.count==6 and a.dueGross==159 and a.dueKits==1 and a.dueReserve==29
 end)
 log("Before trade")
 send("Buy",{id=3})
 check("Leader buys for the yard",function(s)
  return s.caps==(if s.leader then 63 else 95) and s.scrap==160
 end)
 signal:FireClient(guest,"Sell",{})
 check("Guest sells from the same stock",function(s,_,pl)
  return s.caps==(if s.leader then 63 elseif pl==guest then 104 else 95) and s.scrap==150
 end)
 send("Job",{id=3})
 check("Commerce applies to the route and post",function(_,a) return a.job==3 and a.dueGross==188 end)
 send("Service",{id=5,mode="Disable"})
 check("Closed post removes its premium",function(_,a) return a.dueGross==152 end)
 send("Service",{id=5,mode="Enable"})
 check("Staff restored",function(_,a) return a.dueGross==188 end)
 log("Commerce")
 settle(7)
 log("First payroll")
 send("Recipe",{id=2})
 check("Equipment line",function(_,a) return a.dueEquipment==1 and a.dueReserve==0 end)
 send("Service",{id=4,mode="Disable"})
 check("Forge disconnected",function(_,a) return a.dueEquipment==0 end)
 send("Service",{id=4,mode="Enable"})
 check("Forge working",function(_,a) return a.dueEquipment==1 end)
 settle(8)
 log("Equipment")
 send("Recipe",{id=3})
 check("Armor line",function(_,a) return a.duePlates==1 and a.dueEquipment==0 end)
 settle(9)
 log("Payroll paid")
end
return Trip
