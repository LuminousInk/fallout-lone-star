-- An ordinary first morning, including the guest's repair desk prompt.
-- Only the phase clock and the wave are accelerated in the disposable place.
local route=require(script.Parent.Opening)
local Trip={log={},act=route.act}
local function visible(parent,key)
 local n=0
 if parent then
  for _,p in parent:GetChildren() do
   if p.Name==key and p.Transparency==0 then n+=1 end
  end
 end
 return n
end
function Trip.read(s,root)
 local a=route.read(s,root)
 local f=workspace:FindFirstChild("Frontier")
 local m=f and f:FindFirstChild("Roundhouse")
 if not m or not a then return end
 a.guide=s.objective.guide
 local gui=game.Players.LocalPlayer.PlayerGui
 local marker=gui:FindFirstChild("FieldBearing",true)
 local text=marker and marker:FindFirstChildOfClass("TextLabel")
 a.bearing=if marker and marker.Visible and text then text.Text else ""
 a.speaking=gui:FindFirstChild("Conversation",true)~=nil
 a.seal=m:GetAttribute("RoofSealed")
 a.pools=visible(m:FindFirstChild("Leaks"),"Pool")
 a.cots=visible(m:FindFirstChild("Pilot"),"Cot")
 a.drips=0
 local wet=m:FindFirstChild("Leaks")
 if wet then
  for _,p in wet:GetChildren() do
   if p:FindFirstChild("Drip") then a.drips+=1 end
  end
 end
 a.lanterns=visible(m:FindFirstChild("Homes"),"Lantern")
 a.steps=visible(m:FindFirstChild("Homes"),"Porch")
 a.band=s.town.firstBand
 a.y=math.round(root.Position.Y*10)/10
 a.residents=0 a.walking=0
 local crew=workspace:FindFirstChild("Crew")
 if crew then
  for _,p in crew:GetChildren() do
   if p:GetAttribute("Arriving") then a.walking+=1 end
   if p.Name=="Resident" then a.residents+=1 end
  end
 end
 local props=workspace:FindFirstChild("Interactives")
 a.exchange=props and props:FindFirstChild("Merchant")~=nil or false
 return a
end
function Trip.exercise(signal,reports,leader,await,all)
 local guest
 for pl in reports do if pl~=leader then guest=pl break end end
 local function at(pl) return reports[pl].opening end
 local function tell(pl,cmd) signal:FireClient(pl,"Opening",cmd) end
 local function check(label,predicate)
  all(label,8,function(s)
   local a=s.opening
   return a and a.seal==s.roof and a.exchange==s.market and a.residents==s.pop and predicate(s,a)
  end)
 end
 local function log(label)
  local s=reports[leader]
  local a=table.clone(at(guest))
  a.event=label a.day=s.day a.power=s.power a.water=s.water a.scrap=s.scrap
  a.host={x=at(leader).x,y=at(leader).y,z=at(leader).z}
  table.insert(Trip.log,a)
 end
 local function cold(s,a)
  return s.power==0 and not s.roof and not s.market and a.pools==4 and a.cots==0
   and a.steps==0 and a.lanterns==0 and s.pop==0 and s.scrap==38 and a.band==0
 end
 check("Unpowered, four wet patches, vacant cars and no market",function(s,a)
  return cold(s,a) and a.guide=="Ticket"
 end)
 tell(leader,{walk={{-4,33}},label="Near conductor"})
 await("Step into conductor range",6,function() return at(leader).at=="Near conductor" end)
 tell(leader,{prompt="Ticket",action="Reactivate conductor"})
 await("Conductor sends the other player across the bridge",8,function()
  return at(leader).speaking and at(guest).guide=="Repair desk" and string.find(at(guest).bearing,"BRIDGE")
 end)
 log("Ticket")
 signal:FireClient(leader,"Export",{})
 await("Save the cold yard",6,function() return reports[leader].checkpoint end)
 task.wait(.5)
 signal:FireClient(leader,"RejoinRaid",{})
 check("Restore keeps the roof objective and clears the conversation",function(s,a)
  return cold(s,a) and not a.speaking and a.guide=="Repair desk" and string.find(a.bearing,"BRIDGE")~=nil
 end)
 tell(guest,{walk={{0,-27},{0,-80},{-4,-94}},label="Cabinet"})
 await("Guest sees the four leaks at the workbench",17,function()
  return at(guest).at=="Cabinet" and at(guest).drips==4
 end)
 log("Cold")
 tell(guest,{prompt="Roundhouse",action="Patch roof • 12 scrap"})
 check("Repair stops the leaks without turning on power",function(s,a)
  return a.guide=="Well pad" and (string.find(a.bearing,"WELL PAD") or string.find(a.bearing,"BRIDGE")) and s.scrap==26 and s.roof and s.power==0 and a.cots==0 and a.pools==0 and a.drips==0
 end)
 log("Roof sealed")
 signal:FireClient(leader,"Build",{id=8,x=-19,z=3,r=0})
 check("Bunks and lamps ready before the first arrivals",function(s,a)
  return a.guide=="Perdido" and s.power==4 and s.water==4 and s.beds==3 and a.cots==3 and s.scrap==12
   and a.steps==0 and a.lanterns==0 and not a.exchange
 end)
 log("Pilot")
 for _,phase in {2,3,1} do
  workspace:SetAttribute("AdvancePhase",true)
  check("Advance to phase "..phase,function(s,a)
   return s.phase==phase and (phase==1 or a.guide=="Feeder")
  end)
  if phase==2 then
   await("Host sees feeder, guest sees the bridge from the shed",4,function()
    return string.find(at(leader).bearing,"FEEDER") and string.find(at(guest).bearing,"BRIDGE")
   end)
   log("Defend")
  end
 end
 check("First band, both porches and a trader at dawn",function(s,a)
  return a.walking==3 and s.day==2 and a.band==2 and s.pop==3 and s.market and s.scrap==18
   and a.lanterns==4 and a.steps==8 and s.spare==3
 end)
 log("Occupied")
 local function visit(pl,side)
  local path=if pl==leader then {{0,-27},{0,-80}} else {}
  for _,v in {{1,-95},{16,-93},{30,-85},{44,-71},{53,-82},{60,-88},{71.7,-97.6},{73.5,-95.15},{77.5,-88}} do
   table.insert(path,{side*v[1],v[2]})
  end
  tell(pl,{walk=path,label="Inside"})
 end
 visit(guest,1)
 visit(leader,-1)
 await("Both arrivals step into opposite cars",25,function()
  local a,b=at(guest),at(leader)
  return a.at=="Inside" and b.at=="Inside" and a.x>75 and b.x< -75 and a.y>5.34 and b.y>5.34
 end)
 log("Inside")
 for _,pl in {guest,leader} do
  local side=if pl==guest then 1 else -1
  tell(pl,{walk={{72.4*side,-96.4},{70*side,-99.3}},label="Outside"})
 end
 await("Exit down both porches",8,function()
  for _,pl in {guest,leader} do if at(pl).at~="Outside" or at(pl).y>4.85 then return false end end
  return true
 end)
 log("Exited")
 signal:FireClient(leader,"RejoinRaid",{})
 check("Import clears the trader, residents, cots, lanterns and stairs",function(s,a)
  return s.day==1 and s.home and s.water==0 and cold(s,a)
 end)
 tell(guest,{walk={{0,-23},{0,-80}},label="Revisit"})
 await("Leak effects resume once on return",16,function() return at(guest).at=="Revisit" and at(guest).drips==4 end)
 log("Cold again")
end
return Trip
