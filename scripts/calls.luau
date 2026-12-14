-- Private QA only. The crew has spent its last scrap and picked through
-- every local case. Verify a guest can unlock a different member's payout.
local shared=game:GetService("ReplicatedStorage").Shared
local C=require(shared.Catalog)
local route=require(script.Parent.Opening)
local Trip={log={},act=route.act}
local difficulty=3
Trip.difficulty=difficulty
local saves=0
function Trip.dialogue(data,dispatch)
 if data.speaker=="Ticket  /  Conductor" then
  dispatch:FireServer("Reply",{serial=data.serial,id=1})
 elseif data.speaker=="Ticket" then
  task.wait(.26)
  dispatch:FireServer("Reply",{serial=data.serial,id=2})
 end
end
function Trip.save() saves+=1 end
function Trip.stage(record)
 local t=record.town
 assert(t.awake,"Wake Ticket before staging the lost supplies")
 assert(t.difficulty==difficulty,"Unexpected opening difficulty")
 t.scrap=0
 record.stock.taken=15
 for _,p in record.people do p.caps=0 end
end
function Trip.read(s,root)
 local a=route.read(s,root)
 if not a then return end
 local t=s.town
 a.awake=t.awake a.spoken=s.p.spoken
 a.difficulty=t.difficulty a.step=t.call a.guide=s.objective and s.objective.guide a.exports=saves
 a.base=t.flagBase a.ink=t.flagInk a.mark=t.flagMark
 a.xp=s.p.xp a.kits=s.p.meds a.day=t.day a.scrap=t.scrap a.caps=s.p.caps a.water=s.grid.water
 local pin=game.Players.LocalPlayer.PlayerGui:FindFirstChild("FieldBearing",true)
 local tag=pin and pin:FindFirstChildOfClass("TextLabel")
 a.pin=if tag and pin.Visible then tag.Text else ""
 local row=workspace:FindFirstChild("Interactives")
 local lines=row and row:FindFirstChild("CountyLines")
 if lines then
  a.raised=0
  for _,m in lines:GetChildren() do
   if m:GetAttribute("Live") then a.raised+=1 a.stop=m.Name end
  end
 end
 return a
end
function Trip.exercise(signal,reports,leader,await,all)
 local guest
 for pl in reports do if pl~=leader then guest=pl break end end
 local function at(pl) return reports[pl].opening end
 local function log(label)
  local a=table.clone(at(leader))
  a.event=label a.walker=at(guest).at a.guestPay=at(guest).caps a.runner=at(guest).walked
  table.insert(Trip.log,a)
 end
 local function save(n)
  task.wait(.45)
  signal:FireClient(leader,"Export",{})
  await("Export "..n,6,function() return at(leader).exports==n end)
  task.wait(.45)
 end
 local function reload()
  signal:FireClient(leader,"RejoinRaid",{})
 end
 local function check(label,fn)
  all(label,9,function(s)
   local a=s.opening
   return a and a.difficulty==difficulty and a.base==2 and a.ink==3 and a.mark==5
    and s.settlement=="Coyote Yard" and a.awake and fn(s,a)
  end)
 end
 local function use(pl,prompt,action)
  signal:FireClient(pl,"Opening",{prompt=prompt,action=action})
 end
 local function walk(pl,dest,label)
  signal:FireClient(pl,"Opening",{walk=dest,label=label})
 end
 local function live(name)
  local row=workspace.Interactives.CountyLines
  local count=0
  for _,m in row:GetChildren() do
   if m:GetAttribute("Live") then
    count+=1
    if m.Name~=name or not m:FindFirstChildWhichIsA("ProximityPrompt",true) then return false end
   end
  end
  return count==(if name then 1 else 0)
 end
 local kits=at(leader).kits
 walk(leader,{{-3,33}},"Conductor")
 await("Reach Ticket",7,function() return at(leader).at=="Conductor" end)
 use(leader,"Ticket","Reactivate conductor")
 check("Shared wake, personal Old Timer reward",function(s,a)
  return a.awake and s.settlement=="Coyote Yard" and s.flag==5 and s.water==0 and s.power==0 and s.pop==0
   and (if s.leader then a.spoken and a.kits==kits+2 and a.used=="Reactivate conductor" else not a.spoken)
 end)
 log("Conductor online")
 save(1)
 signal:FireClient(leader,"Stage",{})
 check("No caps, scrap, market or local cases",function(s,a)
  return s.scrap==0 and s.caps==0 and not s.market and s.cacheCount==0
   and a.guide=="Exchange" and a.step==0 and live("Phone1")
 end)
 log("Spent")
 signal:FireAllClients("Call",{id=1})
 task.wait(.54)
 assert(at(leader).step==0 and at(leader).scrap==0,"Remote payout")
 walk(guest,{{0,62},{1,85},{0,113},{-7,143}},"Line one")
 await("Walk out through the southern opening",19,function() return at(guest).at=="Line one" end)
 use(guest,C.copy.RunField.."  01",C.copy.RunRing)
 check("One shared call, no advance payment",function(s,a)
  return a.step==1 and s.scrap==0 and s.caps==0 and live("Cashier")
 end)
 log("Called")
 save(2)
 reload()
 check("A call in progress survives import",function(s,a)
  return a.step==1 and s.scrap==0 and a.guide=="Exchange" and s.home and live("Cashier")
 end)
 log("Call restored")
 walk(leader,{{-12,30},{-23,21},{-27,13}},"Pay window")
 await("Different crew member walks to pay box",12,function() return at(leader).at=="Pay window" end)
 use(leader,C.copy.RunHome,C.copy.RunCollect)
 check("Everybody paid once, nothing left to collect",function(s,a)
  return a.step==2 and s.caps==30 and s.scrap==26 and a.xp==30 and live(nil)
 end)
 log("Paid")
 save(3)
 reload()
 check("Cannot collect twice on a rewind to paid",function(s,a)
  return a.step==2 and s.home and s.caps==30 and s.scrap==26 and live(nil)
 end)
 task.wait(.5)
 signal:FireAllClients("Repair",{})
 check("One roof charge",function(s) return s.roof and s.scrap==14 end)
 task.wait(.45)
 signal:FireAllClients("Build",{id=8,x=19,z=3,r=0})
 check("One well and pilot power from zero",function(s)
  return s.count==1 and s.scrap==0 and s.water==4 and s.power==4 and s.caps==30
 end)
 log("Pilot")
 for _,phase in {2,3} do
  task.wait(.5)
  signal:FireAllClients("Ready",{})
  check("Unanimous shift "..phase,function(s) return s.phase==phase and live(nil) end)
 end
 workspace:SetAttribute("AdvancePhase",true)
 check("Dawn opens market and a different line",function(s,a)
  return s.day==2 and s.phase==1 and s.market and s.pop==3 and s.scrap==6 and s.caps==65
   and a.step==0 and live("Phone2")
 end)
 log("Next roadside")
 task.wait(.48)
 signal:FireClient(leader,"Buy",{id=3})
 check("First purchase changes shared stock and only the buyer's pay",function(s)
  return s.day==2 and s.market and s.pop==3 and s.scrap==24 and s.caps==(if s.leader then 33 else 65)
 end)
 log("Trade")
end
return Trip
