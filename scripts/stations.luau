-- Disposable multiplayer probe. Stage only story progress and sponsorship.
-- Check both slates, a live vote, a walk-up, then compare radar with a real arrival.
local shared=game:GetService("ReplicatedStorage").Shared
local C=require(shared.Catalog)
local R=require(shared.Rules)
local route=require(script.Parent.Opening)
local Trip={log={},act=route.act}
local saves=0
function Trip.save() saves+=1 end
function Trip.stage(record,params)
 local t=record.town
 t.shed=true t.shelterDay=1 t.awake=true t.generator=true t.powerDay=3 t.reactorTier=2
 t.claimed=table.create(9,true) t.frame=true
 t.pop=3 t.market=true t.firstBand=2 t.scrap=124 t.sponsored=127
 t.core=1800 t.maxCore=1800
 if params.alt then
  for i,id in {4,5,6,7} do
   t.day=2+i assert(R.sign(t,C.factions[id]),"Ineligible alternate pact")
  end
 end
 t.day=7 record.stock=nil record.preparation=nil
end
local player=game.Players.LocalPlayer
local home={}
function Trip.read(s,root)
 local a=route.read(s,root)
 if not a then return end
 local f=workspace:FindFirstChild("Frontier")
 local yard=f and f:FindFirstChild("Roundhouse")
 local row=yard and yard:FindFirstChild("PactStations")
 if not row then return end
 a.exports=saves a.stations=0 a.star=0 a.wisps=0 a.prompts=0
 for _,m in row:GetChildren() do
  local id=m:GetAttribute("Channel")
  local p=m:FindFirstChildWhichIsA("ProximityPrompt",true)
  local plate=m:FindFirstChild("Plate")
  local sign=plate and plate:FindFirstChild("Sign",true)
  if not id or not p or not sign or not m:GetAttribute("Signed") then continue end
  a.stations+=2^(id-1)
  if p.Enabled and p.ObjectText==C.factions[id].station then a.prompts+=1 end
  if m:GetAttribute("Primary") and string.find(sign.Text,"★") then a.star=id end
  local fog=m:FindFirstChild("Wisp",true)
  if fog and fog.Enabled then a.wisps+=1 end
  local part=m:FindFirstChild("Scanner") or m:FindFirstChild("Bell")
  if part and part.PrimaryPart then
   local cf=part.PrimaryPart.CFrame
   if s.town.phase==1 then home[id]=cf end
   a[part.Name]=home[id] and (cf.UpVector-home[id].UpVector).Magnitude+(cf.LookVector-home[id].LookVector).Magnitude>.03
  end
 end
 local gui=player.PlayerGui
 local pane=gui:FindFirstChild("Phantom",true)
 a.tuned=gui:FindFirstChild("TrackStation",true)~=nil
 a.strip=pane and pane.Visible or false
 a.scan=s.radar a.power=s.grid.power a.income=s.grid.income a.core=s.town.maxCore
 return a
end
function Trip.exercise(signal,reports,leader,await,all)
 local count,guest=0,nil
 for pl in reports do
  count+=1
  if pl~=leader then guest=pl end
 end
 local function at(pl) return reports[pl].opening end
 local function guards()
  local units=table.create(7,0)
  local patrol=0
  for _,actor in workspace.Crew:GetChildren() do
   local id=actor:GetAttribute("Pact")
   if id then units[id]+=1 end
   if actor:GetAttribute("RoadPatrol") then patrol+=1 end
  end
  return table.concat(units,","),patrol
 end
 local function log(label)
  local a=table.clone(at(guest))
  a.event=label a.clock=reports[guest].clock
  a.units,a.patrol=guards()
  table.insert(Trip.log,a)
 end
 local function slate(mask,primary,prompts,units)
  all("Daytime slate "..mask,10,function(s)
   local a=s.opening
   return a and s.phase==1 and s.pacts==mask and a.stations==mask and a.prompts==prompts
     and a.star==primary and not a.strip and not a.scan and guards()==units
  end)
 end
 local function restart()
  task.wait(.55)
  signal:FireClient(leader,"RejoinRaid",{})
  slate(0,0,0,"0,0,0,0,0,0,0")
  assert(reports[leader].day==1 and not at(guest).tuned,"Receiver survived rewind")
 end
 slate(0,0,0,"0,0,0,0,0,0,0")
 signal:FireClient(leader,"Export",{})
 await("Original export",7,function() return at(leader).exports==1 end)
 task.wait(.55)
 signal:FireClient(leader,"Stage",{alt=true})
 slate(120,4,4,"0,0,0,4,2,1,2")
 local _,roads=guards()
 assert(roads==2 and at(guest).wisps==1,"Road patrol or smoke missing")
 local paid=at(guest).income
 log("Wattz road patrol")
 restart()
 task.wait(.55)
 signal:FireClient(leader,"Stage",{})
 all("Sponsors present",9,function(s) return s.day==7 and s.sponsor==127 and s.primary==0 end)
 task.wait(.55)
 signal:FireClient(leader,"Vote",{id=2})
 all("One vote leaves concrete piers empty",6,function(s)
  return s.pacts==0 and s.opening.stations==0 and s.pactCount==(if s.leader then 1 else 0)
 end)
 task.wait(.5)
 for pl in reports do if pl~=leader then signal:FireClient(pl,"Vote",{id=2}) end end
 slate(2,2,1,"0,2,0,0,0,0,0")
 for _,id in {1,3,7} do
  task.wait(.55)
  signal:FireAllClients("Vote",{id=id})
  all("Additional pact "..id,7,function(s) return bit32.btest(s.pacts,2^(id-1)) end)
 end
 slate(71,2,4,"2,2,3,0,0,0,2")
 assert(paid-at(guest).income==45 and at(guest).core==2520,"Income or durability incorrect")
 log("Four votes")
 signal:FireClient(guest,"Opening",{walk={{0,-27},{0,-80},{1,-95},{16,-93},{25,-88}},label="Dish"})
 await("Cross the bridge",18,function() return at(guest).at=="Dish" end)
 signal:FireClient(guest,"Opening",{prompt=C.factions[2].station,action=C.copy.StationUse})
 await("Tune guest receiver",6,function() return at(guest).used==C.copy.StationUse and at(guest).tuned and not at(leader).tuned end)
 log("Guest radio")
 workspace:SetAttribute("AdvancePhase",true)
 local total=#R.wave(7,count,0,1)
 all("Dusk signal and moving assemblies",7,function(s)
  local a=s.opening
  return s.phase==2 and s.clock>80 and a.scan and a.scan.total==total and a.Scanner and a.Bell and (a.strip or a.tuned)
 end)
 log("Forecast")
 local scan=at(leader).scan
 workspace:SetAttribute("AdvancePhase",true)
 await("First arrival",5,function()
  for _,actor in workspace.Ironhide:GetChildren() do
   local entry=actor:GetAttribute("EntryPoint")
   if entry then
    assert(actor:GetAttribute("Approach")==scan.first,"Wrong lane")
    assert(math.abs(entry.X-scan.x)+math.abs(entry.Z-scan.z)<.05,"Wrong coordinates")
    return true
   end
  end
 end)
 all("Forecast subtracts exactly one arrival",6,function(s)
  local nextScan=s.opening.scan
  return s.phase==3 and nextScan and nextScan.total==total-1 and nextScan.counts[scan.first]==scan.counts[scan.first]-1
 end)
 log("Live lane")
 restart()
 log("Cold again")
end
return Trip
