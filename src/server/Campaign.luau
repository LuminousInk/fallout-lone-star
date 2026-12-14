--!nonstrict
local Party=require(script.Parent.Party)
local W=require(script.Parent.DialogueText)
-- Server-owned settlement state. Clients submit intents, never deltas to balances.
local SS=game:GetService("ReplicatedStorage").Shared
local C,R=require(SS.Catalog),require(SS.Rules)
local Road=require(SS.Road)

local Structures=require(script.Parent.Structures)
local Campaign={}
local V=Vector3.new
function Campaign.install(s)
 local function tierHP(id,tier)
  return R.structureHP(s.t,C.buildings,id,tier)
 end
 function s.energy()
  local tech,craft=0,0
  for pl,p in s.people do
   if s.runtime[pl].deployed then
    tech=math.max(tech,p.stats[5]+(if p.perks[7] then 6 else 0))
    craft=math.max(craft,p.stats[5]+(if p.perks[7] then 8 else 0))
   end
  end
  local grid=R.grid(s.t,s.b,C.buildings,tech)
  grid.craft=craft
  return grid
 end
 -- Manual equipment still functions before the locomotive is online.
 -- Decorative fixtures only light up on a live, enabled, staffed circuit.
 local function energize(m,active,linked)
  local lit=active and linked
  if m:GetAttribute("Online")~=active then m:SetAttribute("Online",active) end
  if m:GetAttribute("Powered")==lit then return end
  m:SetAttribute("Powered",lit)
  for _,part in m:GetDescendants() do
   if part:IsA("Light") then
    part.Enabled=lit
   elseif part:IsA("BasePart") then
    if not lit and part.Material==Enum.Material.Neon then
     part:SetAttribute("LitTint",part.Color)
     part.Color=Color3.fromRGB(57,54,46)
     part.Material=Enum.Material.Metal
    elseif lit then
     local color=part:GetAttribute("LitTint")
     if color then
      part.Material=Enum.Material.Neon
      part.Color=color
      part:SetAttribute("LitTint",nil)
     end
    end
   end
  end
 end
 function s.regrid(detectFault)
  local previous=s.grid
  local primed=R.prime(s.t,s.b)
  s.grid=s.energy()
  local fault=false
  for _,b in s.b do
   local m=s.models[b.uid]
   if not m then continue end
   if R.plot(b.id) then
    m:SetAttribute("Assigned",b.assigned==true)
    m:SetAttribute("Dawns",b.dawns or 0)
    local working=s.grid.plots[b.uid]=="PlotProgress"
    m:SetAttribute("Developing",working)
    Structures.staging(m,b,C.buildings[b.id],working)
   end
   local parent=s.grid.links[b.uid]
   energize(m,s.grid.active[b.uid]==true,parent~=nil)
   if R.electric(C.buildings,b.id) then
    Structures.connect(m,if parent==0 then s.tower else s.models[parent],s.tower)
    local reason=s.grid.reason[b.uid]
    if detectFault and previous and previous.active[b.uid] and (reason=="GridLow" or reason=="GridLink") then fault=true end
   end
  end
  if fault then s.notice(nil,W.GridTrip) end
  if primed then s.updateYard() s.notice(nil,W.PilotOn) end
 end
 -- Both live damage and a model rebuilt from a checkpoint must show the
 -- same warning at the exact point where residents stop development.
 local function distress(m,b)
  if b.hp*2>=tierHP(b.id,b.tier) or not m.PrimaryPart or m.PrimaryPart:FindFirstChild("DamageSmoke") then return end
  local smoke=Instance.new("Smoke")
  smoke.Name="DamageSmoke"
  smoke.Color=Color3.fromRGB(59,49,43)
  smoke.Size=6 smoke.Opacity=.32 smoke.Parent=m.PrimaryPart
  for _,part in m:GetDescendants() do
   if part:IsA("BasePart") and part.Material~=Enum.Material.Neon and not part:GetAttribute("LitTint") then
    part.Color=part.Color:Lerp(Color3.fromRGB(45,33,26),.43)
   end
  end
 end
 function s.structure(b)
  local prev=s.models[b.uid]
  if prev then prev:Destroy() end
  local m=Structures.create(b.id,CFrame.new(b.x,0,b.z)*CFrame.Angles(0,b.r*math.pi/2,0),b.tier)
  m.Name=C.buildings[b.id][1]
  m:SetAttribute("Building",b.uid)
  m:SetAttribute("Health",b.hp)
  m:SetAttribute("MaxHealth",tierHP(b.id,b.tier))
  if R.electric(C.buildings,b.id) then Structures.socket(m,b.id,C.buildings[b.id]) end
  distress(m,b)
  energize(m,s.grid~=nil and s.grid.active[b.uid]==true,s.grid~=nil and s.grid.links[b.uid]~=nil)
  m.Parent=s.built
  s.models[b.uid]=m
 end
 function s.place(id,x,z,r,deferGrid)
  s.uid+=1
  local b={uid=s.uid,id=id,x=x,z=z,r=r,tier=1,hp=tierHP(id,1),off=false}
  if id==R.cargo then b.rev=0 end
  table.insert(s.b,b)
  s.structure(b)
  if not deferGrid then s.regrid(true) end
  return b
 end
 function s.seedFreight()
  for _,side in {-1,1} do
   for _,pad in {{42,21},{41,12},{42,26},{19,40}} do
    local x,z=side*pad[1],pad[2]
    if R.legal(C.buildings,s.b,R.cargo,x,z,0,R.towRadius(s.t)) then
     s.place(R.cargo,x,z,0)
     break
    end
   end
  end
 end
 local function vehicleHere(x,z,w,d)
  if Road.parking(x,z,w,d) then return true end
  for i,car in s.cars do
   if Road.overlaps(Road.slots[i],car.cf,x,z,w,d) then return true end
  end
  return false
 end
 local function obstruction(x,z,w,h)
  if vehicleHere(x,z,w,h) then return C.copy.MotorBlock end
  for other in s.people do
   local avatar=s.root(other)
   if avatar and R.insideLot(avatar.Position,x,z,w,h,R.playerPad) then return C.copy.WorkshopSafe end
  end
  if R.unitInLot(s.friends,x,z,w,h,R.crewPad) then return C.copy.WorkshopCrew end
  for _,npc in s.enemies do
   if R.insideLot(npc.pos,x,z,w,h,R.hostilePad) then return C.copy.WorkshopHostile end
  end
  return nil
 end
 local function tow(pl,d)
  if not s.int(d.uid,1,1e12) or not s.int(d.rev,0,1e12) or not s.int(d.r,0,3)
   or not s.int(d.x,-120,120) or not s.int(d.z,-120,120) then return end
  local b=R.container(s.b,d.uid,d.rev)
  if not b then return s.notice(pl,C.copy.CargoChanged) end
  local ok,why=R.legal(C.buildings,s.b,b.id,d.x,d.z,d.r,R.towRadius(s.t),C.copy.RadiusFail,s.cachePads,false,b.uid)
  if not ok then return s.notice(pl,why) end
  local w,h=R.dim(C.buildings[b.id],d.r)
  local reason=obstruction(d.x,d.z,w,h)
  if reason then return s.notice(pl,reason) end
  if b.x==d.x and b.z==d.z and b.r==d.r then return end
  -- No yielding between comparing the revision and committing the move.
  -- The same model, damage and UID survive the tow, even during a siege.
  b.x,b.z,b.r,b.rev=d.x,d.z,d.r,b.rev+1
  s.models[b.uid]:PivotTo(CFrame.new(b.x,.075,b.z)*CFrame.Angles(0,b.r*math.pi/2,0))
  s.regrid()
 end
 function s.remove(b)
  local index=table.find(s.b,b)
  if not index then return end
  if s.t.priority==b.uid then s.t.priority=0 end
  table.remove(s.b,index)
  s.models[b.uid]:Destroy()
  s.models[b.uid]=nil
  local w,d=R.dim(C.buildings[b.id],b.r)
  s.all("Break",{position=V(b.x,3,b.z),width=w,depth=d,id=b.id})
  s.regrid(true)
 end
 function s.damageBuilding(b,n)
  if not b then
   s.t.core=math.max(0,s.t.core-n)
   s.tower:SetAttribute("Health",s.t.core)
   return
  end
  local m=s.models[b.uid]
  if not m then return end
  local half=if b.assigned then tierHP(b.id,b.tier)*.5 else 0
  local crossed=b.hp>=half and b.hp-n<half
  b.hp=math.max(0,b.hp-n)
  m:SetAttribute("Health",b.hp)
  if b.hp<=0 then
    s.notice(nil,C.buildings[b.id][1].." lost • salvage the wreckage")
    s.t.scrap+=math.ceil(C.buildings[b.id][4]*.2)
    s.remove(b)
  else
   distress(m,b)
  end
  if crossed and b.hp>0 then s.regrid() end
 end
 -- Acolytes tend one standing fortification each, never a plot, the
 -- engine, a destroyed lot or a movable container. Restore smoke and
 -- circuit state at the same threshold used for paid repairs.
 function s.mend(origin)
  if s.t.phase~=3 or not R.allied(s.t,5) then return end
  local target,limit,best=nil,nil,32^2
  for _,b in s.b do
   if b.id>5 or b.hp<=0 or not s.models[b.uid] then continue end
   local maximum=tierHP(b.id,b.tier)
   local d=(b.x-origin.X)^2+(b.z-origin.Z)^2
   if b.hp<maximum and d<best then target,limit,best=b,maximum,d end
  end
  if not target then return end
  local before=target.hp
  target.hp=math.min(limit,before+2)
  if before*2<limit and target.hp*2>=limit then
   s.structure(target)
   s.regrid()
  else
   s.models[target.uid]:SetAttribute("Health",target.hp)
  end
  return target
 end
 local function cost(pl,p,n,quoted)
  if not quoted then n=R.price(p,n) end
  if p.caps<n then s.notice(pl,"Need "..n.." caps") return false end
  p.caps-=n return true
 end
 function s.spend(pl,n)
  if s.t.scrap<n then s.notice(pl,"Town needs "..n.." scrap") return false end
  s.t.scrap-=n return true
 end
 function s.deposit(pl)
  local p=s.people[pl]
  if not p or p.bag==0 then return end
  s.notice(pl,W.NoticeDeposit:format(p.bag,s.t.name))
  s.t.scrap+=p.bag p.bag=0
 end
 function s.award(pl,xp,caps)
  local p=s.people[pl]
  if not p then return end
  p.caps+=caps or 0
  if R.experience(p,xp) then s.notice(pl,"Level "..p.level.." • press K to improve your character") end
 end
 -- Triggered only by a validated proximity prompt. Pin the town, day and
 -- stage to reject delayed callbacks after a rewind or a simultaneous pickup.
 function s.callBox(pl,town,day,step)
  local t,q=s.t,s.runtime[pl]
  if not q or not q.deployed or q.down or q.car or town~=t or day~=t.day
   or t.won or t.phase==3 or t.call~=step or (step~=0 and step~=1) then return false end
  t.call+=1
  if step==0 then
   s.notice(nil,C.copy.RunCall)
  else
   local caps=R.contract(t,s.grid.counts[14])
   t.scrap+=R.recoveryScrap
   for other,member in s.runtime do
    if member.deployed then s.award(other,30,caps) end
   end
   s.notice(nil,("%s  +%d caps  /  +%d scrap"):format(C.copy.RunThanks,caps,R.recoveryScrap))
  end
  return true
 end
 function s.pledge()
  local counts=table.create(#C.factions,0)
  local eligible=0
  for pl,q in s.runtime do
   if not q.deployed then continue end
   local n=s.votes[pl]
   eligible+=1
   if not n or not R.onBallot(s.t,C.factions[n]) then continue end
   counts[n]+=1
  end
  local mx=math.max(table.unpack(counts))
  if 2*mx<=eligible then return end
  local chosen=table.find(counts,mx)
  local before=table.clone(s.t)
  if not R.sign(s.t,C.factions[chosen]) then return end
  table.clear(s.votes)
  if chosen==1 or chosen==2 then
   for _,b in s.b do
    local previous=R.structureHP(before,C.buildings,b.id,b.tier)
    local maximum=tierHP(b.id,b.tier)
    if previous~=maximum then
     b.hp=math.min(maximum,math.floor(b.hp*maximum/previous+.5))
     s.structure(b)
    end
   end
  elseif chosen==4 then s.clearEnemies(C.patrolZone) end
  s.resetCrew()
  s.updateYard()
  s.regrid()
  s.notice(nil,"Alliance sealed • "..C.factions[chosen].name)
  for pl,q in s.runtime do if q.deployed then s.award(pl,90,40) end end
 end
 local function repair(pl,b)
  local mx=if b then tierHP(b.id,b.tier) else s.t.maxCore
  local hp=if b then b.hp else s.t.core
  if hp>=mx then return s.notice(pl,"Already at full strength") end
  local price=R.repairCost(hp,mx)
  if s.spend(pl,price) then
   if b then b.hp=mx s.structure(b) else s.t.core=mx s.tower:SetAttribute("Health",mx) end
   s.notice(pl,"Restored • "..price.." scrap spent")
  end
 end
 function s.manage(pl,act,d)
  local t,p,q=s.t,s.people[pl],s.runtime[pl]
  local root=s.root(pl)
  if not root then return end
  local home=root.Position.Magnitude<math.max(90,R.radius(t)+8) or R.shopFloor(root.Position.X,root.Position.Z)
  local id=d.id
  if act=="Stat" and C.stats[id] and p.points>0 and p.stats[id]<10 then
   p.points-=1 p.stats[id]+=1 s.regrid()
   if id==3 then q.hp+=9 end
  elseif act=="Perk" and C.perks[id] and p.perkPoints>0 and not p.perks[id] then
   -- Stored as a dense vector so JSON never changes numeric keys.
   p.perkPoints-=1 p.perks[id]=true
   if id==4 then q.hp+=35 elseif id==7 then s.regrid() end
  elseif act=="Relief" then
   -- Match the screen that initiated this purchase. Claim the shared
   -- slot before any work that could yield to the next member's request.
   if not q.deployed or q.down or q.car or d.day~=t.day or d.attempt~=t.attempt
    or R.reliefOffer(t,p)~="WattzBuy" then return end
   p.caps-=R.reliefPrice
   t.relief=true
   s.syncRelief()
   s.notice(nil,W.NoticeRelief)
  elseif act=="Order" and C.orders[id] then
   t.order=id s.hold=root.Position s.notice(nil,"Squad • "..C.orders[id])
  elseif act=="Job" and C.jobs[id] then
   t.job=id s.regrid() s.notice(nil,"Priority • "..C.jobs[id])
  elseif act=="Recipe" and C.recipes[id] then t.recipe=id
  elseif act=="Vote" and C.factions[id] then
   if R.allied(t,id) then return end
   if not R.onBallot(t,C.factions[id]) then return s.notice(pl,"Pact unavailable • check Radio") end
   s.votes[pl]=id s.pledge()
  elseif act=="Med" and p.meds>0 and q.hp<R.health(p) then
   p.meds-=1 q.hp=math.min(q.hp+(if p.perks[10] or p.class==8 then 110 else 55),R.health(p))
   s.notice(pl,"Field kit applied")
  elseif act=="Travel" and C.locations[id] then
   local now=os.clock()
   local blocked=R.travelBlock(t,id,R.travelWait(t,q.travel,now),q.car,q.down)
   if blocked then return s.notice(pl,C.copy[blocked]) end
   if s.arrive(pl,id) then q.travel=now else s.notice(pl,C.copy.TravelBlocked) end
  elseif not home then
   if table.find({"Buy","Build","Tow","Service","Repair","Forge","Armor","Sell","Recruit","Reactor"},act) then s.notice(pl,"Return to the roundhouse") end
  elseif (act=="Buy" or act=="Sell") and not t.market then
   s.notice(pl,"Bring in the first settlers or secure "..C.locations[3].name.." to open trade.")
  elseif act=="Reactor" and (id==3 or id==4) then
   if pl~=s.leader then return s.notice(pl,C.copy.ReactorAuthority) end
   if not R.canForge(t,s.grid.counts,id) then return s.notice(pl,if id==3 then C.copy.AlloyHint else C.copy.BeaconHint) end
   local tier=R.cores[id]
   if s.spend(pl,tier.cost) then
    t.reactorTier=id
    s.regrid() s.updateYard() s.notice(nil,tier.name)
   end
  elseif act=="Tow" then
   tow(pl,d)
  elseif act=="Build" and id~=R.cargo and C.buildings[id] then
   if not s.int(d.x,-120,120) or not s.int(d.z,-120,120) or not s.int(d.r,0,3) then return end
   local steps=if d.run==nil then 0 else d.run
   if not s.int(steps,1-R.maxRun,R.maxRun-1) or (steps~=0 and not R.canExtend(id)) then return end
   local count=1+math.abs(steps)
   if R.lotCount(s.b)+count>90 then return s.notice(pl,C.copy.WorkshopCap) end
   local blocked=R.unlock(t,id)
   if blocked then return s.notice(pl,C.copy[blocked]) end
   local row=C.buildings[id]
   local w,h=R.dim(row,d.r)
   local totalCost=count*R.cost(p,row[4])
   -- Validate the entire run before any debit or insertion. The long
   -- dimension separates successive centers, so pieces touch without overlap.
   local sign=math.sign(steps)
   for k=1,count do
    local x,z=R.runPoint(row,d.r,d.x,d.z,(k-1)*sign)
    local ok,why=R.legal(C.buildings,s.b,id,x,z,d.r,R.radius(t),C.copy.RadiusFail,s.cachePads)
    if ok then why=obstruction(x,z,w,h) end
    if why then
     return s.notice(pl,if count>1 then C.copy.RowBad:format(k).."  /  "..why else why)
    end
   end
   if count>1 and t.scrap<totalCost then return s.notice(pl,C.copy.RowFunds:format(totalCost-t.scrap)) end
   if not s.spend(pl,totalCost) then return end
   for k=1,count do
    local x,z=R.runPoint(row,d.r,d.x,d.z,(k-1)*sign)
    s.place(id,x,z,d.r,k<count)
   end
   s.award(pl,9*count,0)
   s.notice(pl,if count>1 then C.copy.RowPaid:format(count,totalCost) else row[1].." built")
  elseif act=="Repair" then if not t.shed then s.patch(pl) else repair(pl,nil) end
  elseif act=="Service" then
   for _,b in s.b do if b.uid==id then
    if b.id==R.cargo and d.mode~="Repair" then return s.notice(pl,C.copy.CargoFixed) end
    if d.mode=="Repair" then repair(pl,b)
    -- Two crew members can act on the same view of a lot. Target a
    -- specific switch position or tier so the second click is harmless.
    elseif d.mode=="Enable" or d.mode=="Disable" then
     local off=d.mode=="Disable"
     if b.off==off then return end
     b.off=off
    elseif d.mode=="Prioritize" or d.mode=="Unpin" then
     if not R.mayPrioritize(b) or t.day>=60 then return end
     -- A stale terminal must not override another player's newer choice.
     if d.prior~=t.priority then return s.notice(pl,C.copy.ShiftTaken) end
     if d.mode=="Unpin" and t.priority~=b.uid then return end
     t.priority=if d.mode=="Unpin" then 0 else b.uid
    elseif d.mode=="Assign" or d.mode=="Release" then
     if not R.plot(b.id) or b.tier>=3 or t.day>=60 then return end
     local assigned=if d.mode=="Assign" then true else nil
     if b.assigned==assigned then return end
     b.assigned=assigned
     if not assigned and t.priority==b.uid then t.priority=0 end
    elseif d.mode=="Upgrade" and d.tier==b.tier+1 and b.tier<3 and s.spend(pl,C.buildings[b.id][4]*b.tier) then
      b.tier+=1 b.hp=tierHP(b.id,b.tier)
      b.dawns=nil
      if b.tier>=3 then
       b.assigned=nil
       if t.priority==b.uid then t.priority=0 end
      end
      s.structure(b)
    elseif d.mode=="Remove" and pl==s.leader then t.scrap+=math.floor(C.buildings[b.id][4]*.5) s.remove(b) return
    else return end
    s.regrid(true) break
   end end
  elseif act=="Buy" then
   if id==1 and cost(pl,p,22) then p.reserve+=45
   elseif id==2 and cost(pl,p,18) then p.meds+=1
   elseif id==3 and cost(pl,p,R.ask(p),true) then t.scrap+=R.bundle
   elseif id==4 and p.owned<5 and cost(pl,p,C.weapons[p.owned+1].cost) then p.owned+=1 s.notice(pl,C.weapons[p.owned].name.." acquired • press "..p.owned)
   elseif id==5 and #t.crew<8 and cost(pl,p,70) then s.hire("Mercenary","Contract guard",true)
   elseif id==6 and p.plates<3 and cost(pl,p,105) then p.plates+=1
   else return end
   s.notice(pl,"Trade complete")
  elseif act=="Sell" and s.spend(pl,R.shipment) then p.caps+=R.bid(p)
  elseif act=="Recruit" and C.locations[id] and t.claimed[id] and C.locations[id].ally then
    local loc=C.locations[id]
    for _,member in t.crew do if member.kind==loc.ally then return end end
    if #t.crew<8 and cost(pl,p,40) then s.hire(loc.ally,loc.person,false) s.notice(nil,loc.person.." joined the crew") end
  elseif act=="Forge" then
   if s.grid.counts[17]==0 then return s.notice(pl,"Requires a powered, staffed equipment forge") end
   if not t.frame then return s.notice(pl,"Recover the Atlas frame at The Sink") end
   if t.frameTier<3 and s.spend(pl,30+t.frameTier*20) then
    t.frameTier+=1 p.armor=true
    for member,profile in s.people do if profile.armor then s.outfit(member) end end
    s.notice(nil,"Atlas frame • tier "..t.frameTier)
   end
  elseif act=="Armor" and t.frameTier>0 and os.clock()>=(q.suitAt or 0) then
   q.suitAt=os.clock()+.8
   p.armor=not p.armor
   s.outfit(pl)
  end
 end
 -- Settle the last night once. A worker arriving this morning starts
 -- tomorrow. Never consume shared scrap or repair damage for free.
 local function develop(g)
  local upgrades={}
  for _,b in g.worksites do
   b.dawns=(b.dawns or 0)+1
   if b.dawns<R.plotDays(b.tier) then continue end
   local condition=math.min(1,b.hp/tierHP(b.id,b.tier))
   b.tier+=1 b.dawns=nil
   if b.tier==3 then
    b.assigned=nil
    if s.t.priority==b.uid then s.t.priority=0 end
   end
   b.hp=math.ceil(condition*tierHP(b.id,b.tier))
   s.structure(b)
   table.insert(upgrades,C.buildings[b.id][1].." T"..b.tier)
  end
  if #upgrades==0 then return "" end
  return "   /   "..C.copy.PlotDone.." "..upgrades[1]..(if #upgrades>1 then " +"..(#upgrades-1) else "")
 end
 function s.dawn()
  local t=s.t
  local g=s.grid
  local dawn=R.growth(t,g)
  local wasEmpty=t.pop==0
  t.pop=dawn.population
  if t.pop>0 then
   if t.firstBand==0 then t.firstBand=t.day end
   t.market=true
  end
  t.scrap+=dawn.scrap
  local chief=Party.payer(s.runtime,s.leader)
  local leaving=0
  for pl,p in s.people do
   if not s.runtime[pl].deployed then continue end
   local pay=R.shift(t,g,p,pl==chief,g.craft)
   p.reserve+=pay.reserve p.meds+=pay.kits
   p.owned+=pay.equipment p.plates+=pay.plates
   s.award(pl,85,pay.net)
   if pl==chief then leaving=pay.lost end
   s.runtime[pl].hp=R.health(p)
  end
  -- Pay existing contracts in their former (newest first) order.
  local lost=if leaving>0 then "   /   "..W.NoticeQuit:format(leaving) else ""
  local i=1
  while leaving>0 and i<=#t.crew do
   local member=t.crew[i]
   if member.paid then
    table.remove(t.crew,i) leaving-=1
   else i+=1 end
  end
  local built=develop(g)
  s.resetCrew(dawn.change)
  s.restocks()
  s.regrid()
  s.updateYard()
  return (if wasEmpty and t.pop>0 then W.NewsFirstBand elseif t.day==51 then W.NewsPack else "Day "..t.day.." • "..t.name.." stands")..lost.."   +"..dawn.caps.." caps"..(if dawn.change~=0 and not wasEmpty then ("   /   %+d settlers"):format(dawn.change) else "")..built
 end
end
return Campaign

