-- Disposable Studio clients. The last attacker and the loaded truck are
-- staged. The feeder damage, failure, recovery and replay are ordinary
-- server actions. AdvancePhase is used only to end the replayed night.
local RS=game:GetService("ReplicatedStorage")
local R=require(RS.Shared.Rules)
local Trip={log={}}
local saves,latest=0,nil
function Trip.save(code)
 saves+=1
 latest=game.HttpService:JSONDecode(code:sub(15))
end
function Trip.stage(record,params)
 local t=record.town
 local last=params.day==50
 t.phase=3 t.day=params.day t.core=if last then 1 else 33
 t.pop=3 t.firstBand=2 t.market=true t.scrap=if last then 3 else 90
 t.shed=true t.shelterDay=1 t.awake=true t.reactorTier=1
 t.maxCore=R.maxCore(t)
 t.truck=true t.difficulty=1
 record.fleet={version=1,truck={x=112,z=57,yaw=.5,fuel=9,condition=15,cargo=28}}
 record.preparation=nil
 record.stock.day=t.day record.stock.taken=1
 if not last then
  table.insert(record.buildings,{uid=3,id=8,x=-19,z=3,r=0,hp=165,tier=1,off=false,assigned=true,dawns=1})
 end
 record.raid={crew=params.count,defeated=last,pending={},wait=0,seconds=96,
  live={{kind="Scrapper",x=10.5,z=12.6,hp=43,call=0,wait=1.35}}}
end
function Trip.read(s)
 local t=s.town
 local a={exports=saves,losses=t.defeats,attempt=t.attempt,core=t.core,guide=s.objective.guide,
  band=t.firstBand,orders=t.orders,water=s.grid.water,meals=s.grid.food,stock=#s.cachePads,
  caps=s.p.caps,level=s.p.level,xp=s.p.xp,defense=s.arrival,info=s.objective.detail}
 for _,b in s.buildings do
  if b.uid==3 then a.well=b.hp a.tier=b.tier a.assigned=b.assigned==true a.work=b.dawns or 0 end
 end
 local world=workspace:FindFirstChild("Frontier")
 local depot=world and world:FindFirstChild("Roundhouse")
 local board=depot and depot:FindFirstChild("Switchboard")
 if board then
  local reading=board:FindFirstChild("Reading")
  local sign=reading and reading:FindFirstChild("Sign",true)
  local fault=board:FindFirstChild("Fault",true)
  local cabinet=board:FindFirstChild("Case")
  a.dial=sign and sign.Text
  a.fault=fault and fault.Enabled
  local p=cabinet and cabinet:FindFirstChildWhichIsA("ProximityPrompt",true)
  a.repair=p and p.Enabled or false
 end
 local props=workspace:FindFirstChild("Interactives")
 local truck=props and props:FindFirstChild("Truck")
 if truck and truck.PrimaryPart then
  a.freight=truck:GetAttribute("Cargo") a.truckX=math.round(truck.PrimaryPart.Position.X)
 end
 a.pack=props and props:FindFirstChild("Bullhorn's pack")~=nil or false
 if latest then
  a.saved=latest.town.day a.savedCore=latest.town.core
  a.savedRaid=latest.raid~=nil
  a.savedCount=latest.raid and #latest.raid.live
  a.savedClock=latest.preparation
  a.savedAttempt=latest.town.attempt
  a.savedStock=latest.stock and latest.stock.taken
  local f=latest.fleet and latest.fleet.truck
  if f then a.savedFuel=f.fuel a.savedWear=f.condition end
 end
 return a
end
function Trip.exercise(signal,reports,leader,await,all)
 local count=0
 for _ in reports do count+=1 end
 local function log(label)
  local s=reports[leader]
  local row=table.clone(s.opening)
  row.event=label row.day=s.day row.phase=s.phase row.clock=s.clock row.scrap=s.scrap
  table.insert(Trip.log,row)
 end
 local function check(label,condition,sec)
  all(label,sec or 8,function(s)
   local a=s.opening
   return a and s.pop==3 and a.band==2 and not a.pack and not a.orders and condition(s,a)
  end)
 end
 local function save(n)
  task.wait(.38)
  signal:FireClient(leader,"Export",{})
  await("Host saves checkpoint "..n,6,function() return reports[leader].opening.exports==n end)
  task.wait(.36)
  return reports[leader].opening
 end
 local function fixed(a)
  return a.freight==28 and a.truckX==112 and a.stock==0 and a.well==165
   and a.assigned and a.work==1 and a.tier==1 and a.water==4
   and a.level==1 and a.xp==0 and a.caps==95
 end
 local function failed(s,a)
  return s.day==3 and s.phase==1 and s.clock>380 and a.losses==1 and a.attempt==2
   and s.scrap==63 and a.core==720 and a.defense==0 and a.guide=="Feeder"
   and a.repair and a.fault and a.dial=="40%" and fixed(a)
 end
 local function repair()
  task.wait(.42)
  signal:FireAllClients("Repair",{})
  check("Repair spends 39 once on every screen",function(s,a)
   return a.attempt==2 and a.core==1800 and s.scrap==24 and not a.repair
    and not a.fault and a.dial=="100%" and fixed(a)
  end)
 end
 save(1)
 signal:FireClient(leader,"Stage",{count=count,day=3})
 check("An imported raider strikes the feeder",function(s,a)
  return s.phase==3 and s.day==3 and a.core<33 and a.core>0 and a.defense==1
   and a.attempt==1 and a.losses==0 and fixed(a) and a.fault
 end)
 local struck=save(2)
 assert(struck.savedRaid and struck.savedCount==1 and struck.savedCore>0,"Missing live checkpoint")
 log("Before breach")
 check("Same day, no recalls, wages or new supplies",failed,12)
 log("First loss")
 signal:FireClient(leader,"RejoinRaid",{})
 check("Reload rolls back to the damaged feeder and the live attacker",function(s,a)
  return s.phase==3 and a.losses==0 and a.attempt==1 and a.core>0 and a.core<=struck.savedCore and fixed(a)
 end)
 check("Replay reproduces the same loss exactly once",failed,12)
 log("Loss replayed")
 local recovery=save(3)
 assert(not recovery.savedRaid and recovery.savedAttempt==2 and recovery.savedClock>380
  and recovery.savedStock==1 and recovery.savedFuel==9 and recovery.savedWear==15,"Bad recovery record")
 log("Emergency save")
 repair()
 task.wait(.45)
 signal:FireClient(leader,"RejoinRaid",{})
 check("Recovery record restores the retry with no extra penalty",failed)
 repair()
 log("Repaired")
 for _,phase in {2,3} do
  task.wait(.38)
  signal:FireAllClients("Ready",{})
  check("Unanimous retry reaches phase "..phase,function(s,a)
   return s.phase==phase and s.day==3 and a.attempt==2 and a.losses==1 and fixed(a)
  end)
 end
 local expected=#R.wave(3,count,1,1)
 check("Full replayed wave with current party size",function(_,a) return a.defense==expected end)
 log("Fresh wave")
 workspace:SetAttribute("AdvancePhase",true)
 check("Only a successful dawn promotes the well, pays the crew and delivers the truck",function(s,a)
  return s.day==4 and s.phase==1 and a.losses==1 and a.attempt==1 and a.work==0 and a.tier==2
   and a.freight==0 and a.truckX==32 and s.scrap==58 and a.water==8 and a.stock==1
   and a.caps==144 and a.xp==85
 end)
 log("Next day")
 save(4)
 signal:FireClient(leader,"Stage",{count=count,day=50})
 check("Killing Bullhorn is insufficient while the siege is active",function(s,a)
  return s.day==50 and s.phase==3 and a.defense==1 and a.core==1
 end)
 check("A loss after Bullhorn falls keeps the pack hidden and applies the 35 scrap floor",function(s,a)
  return s.day==50 and s.phase==1 and a.core==720 and a.defense==0 and a.losses==2 and a.attempt==2
   and s.scrap==35 and a.freight==28 and a.caps==144 and a.tier==2
 end)
 log("Pack still sealed")
end
return Trip
