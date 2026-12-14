--!nonstrict
local W=require(script.Parent.DialogueText)
-- Story facts and revealed text live only on the server. A reply index is
-- scoped to one conversation next to its speaker. Party decisions commit once.
local SS=game:GetService("ReplicatedStorage").Shared
local C,R=require(SS.Catalog),require(SS.Rules)
local Studio=game:GetService("RunService"):IsStudio()
local Yard=require(script.Parent.Yard)
local Embassies=require(script.Parent.Embassies)
local Units=require(script.Parent.Units)
local OriginRig=require(script.Parent.OriginRig)
local V=Vector3.new
local Story={}
local witnesses={
 [2]=W.MaraRumor,
 [4]=W.SolRumor,
 [5]=W.JuneRumor,
 [6]=W.HollisRumor,
}
local answers={
 W.WreckerOffer,
 W.RangerOffer,
 W.OldTimerOffer,
 W.SmoothTalkerOffer,
 W.EggheadOffer,
 W.CaballeroOffer,
 W.GamblerOffer,
 W.ShelterDwellerOffer,
 W.RustBucketOffer,
}
local reactions={
 W.WreckerReply,
 W.RangerReply,
 W.OldTimerReply,
 W.SmoothTalkerReply,
 W.EggheadReply,
 W.CaballeroReply,
 W.GamblerReply,
 W.ShelterDwellerReply,
 W.RustBucketReply,
}
local function identity(s,pl,d)
 if pl~=s.leader then return false end
 local t,q=s.t,s.runtime[pl]
 if q.naming or type(d.name)~="string" or #d.name>96 then return false end
 local name=d.name:match("^%s*(.-)%s*$")
 if #name<1 or #name>24 or name:find("[^%w %-'%.]") or not name:find("%w") then
  s.notice(pl,"Use 1–24 letters, digits, spaces, periods, hyphens or apostrophes.") return false
 end
 if not s.int(d.flagBase,1,#C.colors) or not s.int(d.flagInk,1,#C.colors) or d.flagBase==d.flagInk
  or not s.int(d.flagMark,1,#C.emblems) then return false end
 if not Studio and name~=t.name then
  q.naming=true
  local ok,filtered=pcall(function()
   local text=game:GetService("TextService"):FilterStringAsync(name,pl.UserId)
   return text:GetNonChatStringForBroadcastAsync()
  end)
  q.naming=false
  if not ok or not filtered or filtered=="" or filtered:find("#") then s.notice(pl,"Cannot approve this name. Try another or retry later.") return false end
  name=filtered
 end
 if s.t~=t or pl~=s.leader or s.runtime[pl]~=q then return false end
 t.name=name t.flagBase=d.flagBase t.flagInk=d.flagInk t.flagMark=d.flagMark
 s.updateYard()
 return true
end
function Story.install(s)
 require(script.Parent.PactStations).install(s,C,R)
 s.identity=identity
 function s.outfit(pl)
  local p=s.people[pl]
  if pl.Character and p then OriginRig.apply(pl.Character,p.class,if p.armor then s.t.frameTier else 0) end
 end
 function s.deploy(pl,d)
  local p,q,t=s.people[pl],s.runtime[pl],s.t
  if q.deployed or q.naming then return false end
  if p.class==0 and not s.int(d.id,1,#C.classes) then return false end
  if t.name=="" then
   if pl~=s.leader then s.notice(pl,"Waiting for the crew leader to name the settlement.") return false end
   if not s.int(d.difficulty,1,3) or not identity(s,pl,d) then return false end
   t.difficulty=d.difficulty
   t.scrap=C.difficulties[d.difficulty].scrap
  end
  if p.class==0 then R.origin(p,d.id) q.hp=R.health(p) end
  q.deployed=true q.grace=os.clock()+4
  s.outfit(pl) s.regrid()
  return true
 end
 local satchel,inez,inspection
 local face=s.tower.Shed_09.Plate
 -- No place name, hint, marker or prompt is replicated before the team
 -- reads the orders. An import can also move this same server back in time.
 local landmark={guide="Site",title=W.BayTitle,detail=W.GoalBay,name="BAY 09",x=face.Position.X,z=face.Position.Z}
 function s.discovery()
  if R.canInspect(s.t) then return landmark end
 end
 -- These are hints only. The prompts and building checks still validate
 -- every action. A party can split up and carry different amounts home.
 local function mark(title,detail,guide,part)
  return {title=title,detail=detail,guide=guide,x=part and part.Position.X,z=part and part.Position.Z}
 end
 local function supplies(pl,title,detail,cost)
  local p=s.people[pl]
  if p and p.bag>0 and (p.bag+s.t.scrap>=cost or #s.cachePads==0) then
   return mark(title,W.GoalDeposit,"Home")
  end
  local hint=mark(title,detail,"Case")
  local root=s.root(pl)
  local here=if root then root.Position else V(0,0,36)
  local best=math.huge
  local function try(x,z)
   local d=(x-here.X)^2+(z-here.Z)^2
   if d<best then best=d hint.x=x hint.z=z end
  end
  for _,pad in s.cachePads do try(pad.x,pad.z) end
  -- When the local cases run out, offer the payout before pointing a
  -- broke crew at a distant guarded locker. No market unlock is required.
  local call=R.callMarker(s.t,C.copy)
  if call and (s.t.call==1 or not hint.x) then return call end
  if not hint.x then
   local stock=s.drops:FindFirstChild("CountyStock")
   if stock then
    for _,item in stock:GetChildren() do
     if item.PrimaryPart then
      local pos=item.PrimaryPart.Position
      if pos.Y>=0 then try(pos.X,pos.Z) end
     end
    end
   end
  end
  if not hint.x then return mark(title,W.GoalNoCases,"Home") end
  return hint
 end
 function s.objective(pl)
  local t=s.t
  if t.won then return {title=W.TitleWin,detail=t.name..W.GoalWin} end
  if t.phase==3 then return mark(if t.day==50 then "BULLHORN" else W.TitleDefense,W.GoalDefense,"Feeder",s.tower.Switchboard.Case) end
  if t.phase==2 then return mark(W.TitleDefense,W.GoalSunset,"Feeder",s.tower.Switchboard.Case) end
  if t.day>50 and not t.orders then return mark(W.TitlePack,W.GoalPack,"Pack",satchel) end
  if R.canInspect(t) and t.inspectDay==0 and (t.refuge~=0 or pl~=s.leader) then return landmark end
  if t.orders and t.refuge==0 then return mark(W.TitleInez,W.GoalInez,"Inez",inez and inez.PrimaryPart) end
  if not t.awake then return mark(W.TitleTicket,W.GoalTicket,"Ticket",s.drops.Ticket.PrimaryPart) end
  if not t.shed then
   if t.scrap<12 then return supplies(pl,W.TitleRoof,W.GoalRoof,12) end
   return mark(W.TitleRoof,W.GoalReadyRoof,"Repair desk",s.tower["Repair desk"])
  end
  if s.grid.water==0 then
   for _,b in s.b do
    if b.id==8 and b.off then return mark(W.TitleWater,W.GoalEnable,"Well",s.models[b.uid] and s.models[b.uid].PrimaryPart) end
   end
   local cost=R.cost(s.people[pl],14)
   if t.scrap<cost then return supplies(pl,W.TitleWater,W.GoalWater:gsub("14",tostring(cost)),cost) end
   local root=s.root(pl)
   local side=if root and root.Position.X<0 then -19 else 19
   for _,x in {side,-side} do
    if R.legal(C.buildings,s.b,8,x,3,0,R.radius(t),nil,s.cachePads) then
     local message=if root and root.Position.Z < -40 then W.GoalWaterAway else W.GoalReadyWater:gsub("14",tostring(cost))
     return {title=W.TitleWater,detail=message,guide="Well pad",x=x,z=3}
    end
   end
   return {title=W.TitleWater,detail=W.GoalReadyWaterAgain}
  end
  if t.attempt>1 and t.core<t.maxCore then
   local cost=R.repairCost(t.core,t.maxCore)
   if cost>t.scrap then return supplies(pl,W.TitleRecovery,W.GoalShort:format(cost),cost) end
   return mark(W.TitleRecovery,W.GoalRecovery:format(cost),"Feeder",s.tower.Switchboard.Case)
  end
  if not t.claimed[5] then return mark(W.TitlePart,W.GoalPart,"Perdido") end
  if not t.generator then return mark(W.TitleEngine,W.GoalEngine,"Governor",s.tower["No. 6"].Governor) end
  if t.pop==0 then return {title=W.TitleBand,detail=W.GoalBand} end
  if t.compact==0 then return {title=W.TitleMara,detail=W.GoalMara} end
  if t.faction==0 then return {title=W.TitlePact,detail=W.GoalPact} end
  return {title=W.TitleHold,detail=W.GoalHold}
 end
 -- The ending can refer to a secret only if somebody actually found it.
 function s.ending()
  local t=s.t
  if not t.won then return nil end
  local lines={}
  if t.refuge==1 then
   table.insert(lines,W.EndInezIn)
  elseif t.refuge==2 then
   table.insert(lines,W.EndInezOut)
  elseif t.orders then
   table.insert(lines,W.EndInezUndecided)
  else
   table.insert(lines,W.EndUnread)
  end
  if t.faction==0 then table.insert(lines,W.EndIndependent) else
   table.insert(lines,W["FEnding"..t.faction])
   for i in C.factions do
    if i~=t.faction and R.allied(t,i) then table.insert(lines,W["FEnding"..i]) end
   end
  end
  if t.compact==1 then
   table.insert(lines,W.EndWard)
  elseif t.compact==2 then
   table.insert(lines,W.EndBeds)
  elseif t.generator then
   table.insert(lines,W.EndPower)
  end
  if t.awake then table.insert(lines,W.EndTicket) end
  return lines
 end
 function s.decisions(pl)
  local t,p=s.t,s.people[pl]
  local out={}
  local function branch(day,title,choices,index)
   table.insert(out,{day=day,title=title,options=choices,choice=index})
  end
  if p.class>0 then branch(1,C.classes[p.class].name,{W.LogSpoke,W.LogSilent},if p.spoken then 1 else 2) end
  branch(t.shelterDay,W.LogRoof,{W.RoofYes,W.RoofNo},if t.shed then 1 else 2)
  branch(t.firstBand,W.LogBand,{W.BandYes,W.BandNo},if t.firstBand>0 then 1 else 2)
  branch(t.powerDay,W.LogSix,{W.SixYes,W.SixNo},if t.generator then 1 else 2)
  branch(t.compactDay,W.LogMara,{W.LogWard,W.LogBeds,W.LogNeither},if t.compact==0 then 3 else t.compact)
  if t.faction==0 then branch(0,W.LogPact,{W.LogAlone},1) end
  for i,f in C.factions do
   if R.allied(t,i) then
    branch(t.pactDays[i],if i==t.faction then "Primary pact" else W.LogPact,{f.name,C.factions[R.rival(t,i)].name},1)
   end
  end
  if t.day>50 then
   branch(t.readDay,W.LogPack,{W.LogRead,W.LogUnread},if t.orders then 1 else 2)
   if t.orders then
    branch(t.refugeDay,W.LogInez,{W.LogWelcome,W.LogRefuse,W.LogPending},if t.refuge==0 then 3 else t.refuge)
    branch(t.inspectDay,W.LogBay,{W.LogInspect,W.LogPass,W.LogPending},if t.inspectDay>0 then 1 elseif t.won then 2 else 3)
   end
  end
  if t.won then
   table.sort(out,function(a,b)
    if a.day==b.day then return a.title<b.title end
    return (if a.day==0 then 61 else a.day)<(if b.day==0 then 61 else b.day)
   end)
  end
  return out
 end
 local function talk(pl,anchor,who,body,options)
  local q=s.runtime[pl]
  local rows={}
  q.serial=(q.serial or 0)+1
  q.dialog={at=anchor.Position,options=options,untilTime=os.clock()+110,serial=q.serial}
  for _,option in options do table.insert(rows,option[1]) end
  s.emit(pl,"Dialogue",{speaker=who,actor=if anchor.Parent and anchor.Parent:IsA("Model") then anchor.Parent.Name else nil,text=body,options=rows,serial=q.serial})
 end
 function s.reply(pl,d)
  local q=s.runtime[pl]
  local dialog=q.dialog
  if not dialog or dialog.serial~=d.serial then return end
  q.dialog=nil
  if not s.int(d.id,1,#dialog.options) or os.clock()>dialog.untilTime or not s.root(pl) or (s.root(pl).Position-dialog.at).Magnitude>18 then return end
  local cb=dialog.options[d.id][2]
  if cb then cb() end
 end
 for id,f in C.factions do
  local spot=V(f.x,0,f.z)
  local leader=Units.create("Envoy"..id,spot)
  leader:PivotTo(CFrame.new(spot)*CFrame.Angles(0,math.rad(Embassies.headings[id]+180),0))
  leader.Name=f.leader
  leader.Parent=s.drops
  local anchor=leader.PrimaryPart
  s.prompt(anchor,f.leader,f.name,.18,function(pl)
   local p,t=s.people[pl],s.t
   local signed=R.allied(t,id)
   local opts={}
   local function radio() s.emit(pl,"Channel",id) end
   if R.available(t,f) and not R.sponsored(t,id) and p.stats[id]==10 then
    table.insert(opts,{"["..C.stats[id].." 10] "..W["FReply"..id],function()
     if s.t==t and R.sponsor(t,f,p) then
      s.notice(nil,f.name.."  /  Vote open on Radio")
      radio()
     end
    end})
   end
   local blocker=R.blocker(t,id)
   local status=if signed then "Allied" elseif t.won then "Campaign complete"
    elseif blocker>0 then "Locked by "..C.factions[blocker].name
    elseif R.allyCount(t)>=4 then "Coalition full" elseif t.day<3 then "Opens day 3"
    elseif not t.claimed[f.target] then "Secure "..C.locations[f.target].name
    elseif R.sponsored(t,id) then "Vote open" else C.stats[id].."  "..p.stats[id].." / 10"
   table.insert(opts,{"Radio   /   "..status,radio})
   talk(pl,anchor,f.leader,W[(if signed then "FAllied" else "FGreeting")..id],opts)
  end,11)
 end
 local bot=Units.create("Conductor",V(-6.4,0,29))
 bot:PivotTo(CFrame.lookAt(V(-6.4,0,29),V(0,0,36)))
 bot.Name="Ticket" bot.Parent=s.drops
 local function ticket(pl)
  local p,t=s.people[pl],s.t
  local a=bot.PrimaryPart
  local options={}
  if not p.spoken then
   table.insert(options,{"["..C.classes[p.class].name.."] "..answers[p.class],function()
    if s.t~=t or s.people[pl]~=p then return end
    local given,pin=R.ticket(t,p,math.random)
    if not given then return end
    if pin then s.emit(pl,"Track",pin) end
    talk(pl,a,"Ticket",reactions[p.class],{{W.TicketNext,function() ticket(pl) end},{W.TicketLeave}})
   end})
  end
  table.insert(options,{W.TicketHelp,function()
   local obj=s.objective(pl)
   talk(pl,a,"Ticket",obj.detail..W.TicketAdvice,{{W.TicketBack,function() ticket(pl) end},{W.TicketGo}})
  end})
  table.insert(options,{W.TicketEngineAsk,function()
   talk(pl,a,"Ticket",W.TicketEngine,{{W.TicketTrack,function() s.emit(pl,"Track",5) end},{W.TicketSeeYou}})
  end})
  talk(pl,a,"Ticket  /  Conductor",W.TicketWake,options)
 end
 local wake=s.prompt(bot.PrimaryPart,"Ticket","Reactivate conductor",.45,function(pl)
  if not s.t.awake then s.t.awake=true s.updateYard() end
  ticket(pl)
 end,11)
 function s.talkLocal(pl,i,m)
  local l,t=C.locations[i],s.t
  local opts={{if t.claimed[i] then W.Recruit else W.ClearFirst}}
  if i==2 and t.compact==0 and pl==s.leader and t.claimed[i] and t.shed and not t.won then
   table.insert(opts,{W.MaraAsk,function()
    local function sign(index)
     return function()
      if t.compact~=0 or pl~=s.leader or t.won then return end
      t.compact=index t.compactDay=t.day s.regrid()
      s.notice(nil,if index==1 then W.WardBuilt else W.BedsBuilt)
     end
    end
    talk(pl,m.PrimaryPart,l.person,W.MaraOffer,{{W.MaraWard,sign(1)},{W.MaraBeds,sign(2)},{W.MaraLater}})
   end})
  end
  talk(pl,m.PrimaryPart,l.person,witnesses[i],opts)
 end
 local engine=s.tower["No. 6"].Governor
 local works=s.prompt(engine,"Locomotive No. 6","Inspect reactor",.55,function(pl)
  local t=s.t
  if t.generator or t.won then return end
  if not t.shed then return s.notice(pl,W.SealFirst) end
  if R.tier(t)==0 then return s.notice(pl,C.copy.PilotHint) end
  if not t.claimed[5] then s.emit(pl,"Track",5) return s.notice(pl,W.PartMissing) end
  t.generator=true t.reactorTier=2 t.powerDay=t.day s.updateYard() s.regrid()
  s.notice(nil,W.PowerOn)
 end,10)
 function s.patch(pl)
  local t=s.t
  if t.shed or t.won or not s.spend(pl,12) then return end
  t.shed=true t.shelterDay=t.day t.maxCore=R.maxCore(t) t.core=t.maxCore
  s.updateYard() s.regrid()
  if R.tier(t)==0 then s.notice(nil,W.ShedPatched) end
 end
 local post=s.tower["Repair desk"]
 local desk=s.prompt(post,"Roundhouse","Patch roof • 12 scrap",.5,function(pl)
  if not s.t.shed then s.patch(pl) else s.manage(pl,"Repair",{}) end
 end,10)
 local service=s.prompt(s.tower.Switchboard.Case,"Locomotive No. 6","Repair damage",.5,function(pl)
  if s.t.shed then s.manage(pl,"Repair",{}) end
 end,9)
 service.Enabled=false
 local function refreshService()
  local t=s.t
  local cost=R.repairCost(t.core,t.maxCore)
  service.Enabled=t.shed and cost>0 and not t.won
  if service.Enabled then service.ActionText="Repair damage • "..cost.." scrap" end
 end
 s.tower:GetAttributeChangedSignal("Health"):Connect(function()
  Yard.condition(s.tower,s.t)
  refreshService()
 end)
 local function showOrders(pl,anchor)
  local t=s.t
  if t.day<=50 or t.won then return end
  if not t.orders then t.orders=true t.readDay=t.day s.updateYard() end
  talk(pl,anchor,"BULLHORN    /    ORDERS TO THE CREW BOSSES",W.Orders,{{W.OrdersTake}})
 end
 -- Open-mic exchanges play over movement. Their timing belongs to this siege.
 local serial=0
 function s.raidRadio()
  serial+=1
  local key,t=serial,s.t
  local function line(delay,speaker,words)
   task.delay(delay,function()
    if key==serial and s.t==t and t.phase==3 then s.all("Bullhorn",{speaker=speaker,text=words}) end
   end)
  end
  if t.day==1 then
   line(0,"IRONHIDE SCOUT",W.Scout1)
   line(4,"BULLHORN",W.Boss1)
  elseif t.day==2 then
   local wall=false
   for _,b in s.b do if b.id<=3 then wall=true end end
   line(0,"IRONHIDE SCOUT",if wall then W.Wall1 else W.NoWall1)
   line(3,"BULLHORN",if wall then W.Wall2 else W.NoWall2)
   line(5,"IRONHIDE SCOUT",if wall then W.Wall3 else W.NoWall3)
   line(8,"BULLHORN",if wall then W.Wall4 else W.NoWall4)
  elseif t.day==6 then
   line(0,"BULLHORN",W.Boss6)
  elseif t.day==15 then
   line(0,"TANK RAT",W.TankRat15)
   line(4,"BULLHORN",W.Boss15)
  elseif t.day==30 then
   line(0,"BULLHORN",W.Boss30)
  elseif t.day==49 then
   line(0,"BULLHORN",W.Boss49)
  elseif t.day==50 then
   line(0,"BULLHORN",W.Boss50)
  elseif t.day==60 then
   line(0,"DOG BOYS",W.Dogs60)
   line(4,"TANK RATS",W.Rats60)
   line(7,"STAMPEDE",W.Stampede60)
  end
 end
 function s.updateYard()
  local t=s.t
  Yard.update(s.tower,t,C)
  s.stations()
  refreshService()
  s.tower:SetAttribute("MaxHealth",t.maxCore) s.tower:SetAttribute("Health",t.core)
  bot:SetAttribute("Awake",t.awake)
  wake.ActionText=if t.awake then "Ask for help" else "Reactivate conductor"
  desk.ActionText=if t.shed then "Repair damage" else "Patch roof • 12 scrap"
  works.Enabled=not t.generator works.ActionText=if t.claimed[5] then "Install governor" else "Inspect reactor"
  local drop=CFrame.new(t.dropX-128,1.1,t.dropZ-128)*CFrame.Angles(0,.4,0)
  if not t.won and t.day>50 and not satchel then
   satchel=Instance.new("Part") satchel.Name="Bullhorn's pack" satchel.Anchored=true satchel.Size=V(2.4,1.7,1.25)
   satchel.Material=Enum.Material.Fabric satchel.Color=Color3.fromRGB(135,72,42)
   satchel.CFrame=drop satchel.Parent=s.drops
   local tag=Instance.new("BillboardGui") tag.Name="Signal" tag.AlwaysOnTop=true tag.Size=UDim2.fromOffset(195,50) tag.StudsOffset=V(0,5,0) tag.Parent=satchel
   local word=Instance.new("TextLabel") word.Size=UDim2.fromScale(1,1) word.Text="BULLHORN’S PACK\n▼" word.TextSize=19 word.Font=Enum.Font.Code word.TextColor3=Color3.fromRGB(255,198,94) word.TextStrokeTransparency=.12 word.BackgroundTransparency=1 word.Parent=tag
   s.prompt(satchel,"Bullhorn","Search warlord’s pack",.55,function(pl) showOrders(pl,satchel) end,14)
  elseif (t.day<=50 or t.won) and satchel then satchel:Destroy() satchel=nil end
  if satchel then
   -- Two post-raid imports can reuse the same scene object. Move its
   -- prompt and marker with the active campaign's recorded drop.
   satchel.CFrame=drop
   satchel.Signal.Enabled=not t.orders
  end
  if R.canInspect(t) and not inspection then
   inspection=s.prompt(face,W.BayTitle,W.BayInspect,.38,function(pl,pressed)
    local current=s.t
    if not R.canInspect(current) or pressed~=inspection then return end
    if current.inspectDay==0 then current.inspectDay=current.day end
    talk(pl,face,W.BayTitle,W.BayObservation,{{W.BayLeave}})
   end,11)
  elseif not R.canInspect(t) and inspection then
   inspection.Enabled=false
   inspection:Destroy()
   inspection=nil
  end
  if not t.won and t.orders and t.refuge==0 and not inez then
   inez=Units.create("Driver",V(21,0,25)) inez:PivotTo(CFrame.lookAt(V(21,0,25),V(12,0,34))) inez.Name="Inez" inez.Parent=s.drops
   s.prompt(inez.PrimaryPart,"Inez","Hear her out",.25,function(pl)
    local now=s.t
    local function admit(index)
     return function()
      if not now.orders or now.refuge~=0 or pl~=s.leader or now.won then return end
      now.refuge=index now.refugeDay=now.day s.regrid()
      if index==1 then s.hire("Driver","Inez",false) else now.scrap+=120 end
      s.updateYard()
      s.notice(nil,if index==1 then W.KeepInez else W.SendInez)
     end
    end
    local options={{W.InezLater}}
    if pl==s.leader and not now.won then
     table.insert(options,1,{W.InezYes,admit(1)})
     table.insert(options,2,{W.InezNo,admit(2)})
    end
    talk(pl,inez.PrimaryPart,"Inez  /  Ironhide driver",W.InezOffer,options)
   end,11)
  end
  if (t.won or not t.orders or t.refuge~=0) and inez then inez:Destroy() inez=nil end
  s.refreshMarket()
 end
end
return Story
