--!nonstrict
local SS=game:GetService("ReplicatedStorage").Shared
local C,R=require(SS.Catalog),require(SS.Rules)
local Stock=require(script.Parent.Stock)
local Fleet=require(script.Parent.Fleet)
local Drive=require(script.Parent.Drive)
local Road=require(SS.Road)
local W=require(script.Parent.DialogueText)
local Props=require(script.Parent.Props)
local Units=require(script.Parent.Units)
local V=Vector3.new
local HALF=C.countyHalf
-- District sites keep their authored offsets from a Catalog location, so
-- they follow it wherever the county layout puts that district.
local function at(i,dx,y,dz)
 local l=C.locations[i]
 return V(math.clamp(l.x+dx,-HALF,HALF),y,math.clamp(l.z+dz,-HALF,HALF))
end
local Frontier={}
function Frontier.install(s)
 local function prompt(root,title,action,hold,callback,range)
  local p=Instance.new("ProximityPrompt")
  p.RequiresLineOfSight=false
  p.ObjectText=title p.ActionText=action
  p.HoldDuration=hold p.MaxActivationDistance=range or 10
  local mouth=Instance.new("Attachment")
  mouth.Name="Interaction"
  mouth.Position=Vector3.new(0,math.clamp(3.4-root.Position.Y,.15,3.4),0)
  mouth.Parent=root
  p.Parent=mouth
  p.Destroying:Connect(function() if mouth.Parent then task.defer(function() mouth:Destroy() end) end end)
  p.Triggered:Connect(function(pl)
   local rp=s.root(pl)
   local q=s.runtime[pl]
   if s.t.won or not rp or not q or not q.deployed or q.car or q.down or not p.Enabled or not root:IsDescendantOf(workspace) then return end
   -- Floor separation matters at the Sinkhole. The prompt tolerance
   -- must never allow a locker or Atlas pickup from the upper deck.
   if root.Position.Y< -6 and rp.Position.Y> -4 then return end
   if (rp.Position-mouth.WorldPosition).Magnitude>p.MaxActivationDistance+3 then return end
   callback(pl,p)
  end)
  return p
 end
 s.prompt=prompt
 require(script.Parent.CallBoxes).install(s,R,C)
 local function prop(kind,pos,parent)
  local model=Props.create(kind,CFrame.new(pos))
  model.Parent=parent or s.drops
  return model
 end
 require(script.Parent.Districts).install(s,C,R,Stock,prop)
 function s.revivePrompt(pl)
  local r=s.root(pl)
  if not r then return end
  local q=s.runtime[pl]
  q.prompt=prompt(r,pl.DisplayName,"Revive",1.1,function(by)
   if by==pl or not s.people[pl] or not q.down then return end
   s.revive(pl,false) s.award(by,30,12)
  end)
 end
 local crates={}
 local stock=Instance.new("Folder")
 stock.Name="CountyStock" stock.Parent=s.drops
 local scenery=Instance.new("Folder")
 scenery.Name="Salvage" scenery.Parent=workspace
 local function cache(pos,slot)
  local ledger=s.stock
  local locker=Stock.sealed(ledger,slot)
  local model=prop(if locker then "Locker" else "Cache",pos,stock)
  prompt(model.PrimaryPart,if locker then "Sealed locker" else "Field case","Scavenge",.32,function(pl,promptInst)
   if s.stock~=ledger or Stock.taken(ledger,slot) then return end
   local p=s.people[pl]
   local reward=Stock.collect(ledger,slot,p,R.capacity(p)-p.bag)
   if not reward then return s.notice(pl,W.MotorFull) end
   promptInst.Enabled=false
   for i,pad in s.cachePads do
    if pad.slot==slot then table.remove(s.cachePads,i) break end
   end
   local found=""
   if reward.rare then
    if p.owned<5 then p.owned+=1 found="  •  "..C.weapons[p.owned].name
    else p.meds+=2 found="  •  2 medkits" end
   end
   p.bag+=reward.scrap p.reserve+=reward.rounds
   s.award(pl,15,reward.caps)
   s.notice(pl,"+"..reward.scrap.." scrap   +"..reward.rounds.." ammo"..found)
   model:Destroy()
  end)
 end
 function s.breakProp(part)
  local m=part
  while m and not crates[m] do m=m.Parent end
  if not m then return end
  local site=crates[m]
  if not Stock.open(s.stock,site.slot) then return end
  s.all("Break",{position=site.pos+V(0,2,0),width=3,depth=3,id=1})
  crates[m]=nil m:Destroy() cache(site.pos,site.slot)
 end
 local function placeStock(pos,slot)
  if Stock.taken(s.stock,slot) then return end
  -- Only the town slots can land on a player lot. Loop supplies sit
  -- inside the protected interchange, outside the yard supply count.
  if slot<=4 then
   -- A previous town or a new day can put the intended location under a
   -- structure. Move it to an open corner of the protected arrival apron.
   if R.yardObstacle(pos.X,pos.Z,5,5) or not R.clear(C.buildings,s.b,pos.X,pos.Z,4,4) then
    for _,p in {{-4,40},{4,40},{-4,32},{4,32}} do
     if R.clear(C.buildings,s.cachePads,p[1],p[2],4,4) then
      pos=V(p[1],0,p[2])
      break
     end
    end
   end
   table.insert(s.cachePads,{x=pos.X,z=pos.Z,slot=slot})
  end
  if Stock.crate(s.stock,slot) then
   crates[prop("Crate",pos,scenery)]={slot=slot,pos=pos}
  else cache(pos,slot) end
 end
 local function loot()
  stock:ClearAllChildren() scenery:ClearAllChildren() table.clear(crates)
  if not s.stock or s.stock.day~=s.t.day then s.stock=Stock.fresh(s.t,math.random(1,1073741823)) end
  s.cachePads={}
  if s.t.day==1 then
   for slot,point in {{6,32},{-18,34},{28,26},{0,55}} do placeStock(V(point[1],0,point[2]),slot) end
  else
   local a=s.t.day*1.32
   placeStock(V(math.round(80*math.sin(a)),0,math.round(80*math.cos(a))),1)
  end
  placeStock(at(7,-7,-13.5,81),5) placeStock(at(7,7,-13.5,81),6)
  for i=2,#C.locations do
   local l=C.locations[i]
   for j=1,3 do
    local a=j*2.09+s.t.day*.69
    local pos=V(l.x+math.sin(a)*9,0,l.z+math.cos(a)*9)
    -- Leave the fast travel landing and the contact clear.
    if i==8 then pos=({at(8,-12,0,-3),at(8,-6,0,7),at(8,4,0,-7)})[j] end
    if i<=6 and (pos-V(l.x-7,0,l.z+5)).Magnitude<4 then pos=V(l.x-4,0,l.z+10) end
    placeStock(pos,Stock.slot(i,j))
   end
  end
 end
 local claims={}
 local zones={{},{"Scrapper","Runner"},{"Runner","Runner","Scrapper"},{"Brute","Scrapper","Runner"},{"Spitter","Wrecker","Brute"},{"Iron Chief","Wrecker","Runner","Howler"},{"Colossus","Spitter","Runner","Runner","Brute"},
  {"Runner","Scrapper","Runner"},{"Iron Chief","Colossus","Wrecker","Runner","Howler","Brute"}}
 function s.resetZones()
  for i=2,#C.locations do
   local l=C.locations[i]
   local point=V(l.x,0,l.z)
   if not s.t.won and not s.t.claimed[i] then
    for n,kind in zones[i] do
     s.enemy(kind,point+V(math.sin(n*1.4)*9,0,math.cos(n*1.4)*9),i)
    end
    if claims[i] then claims[i]:Destroy() end
    local marker=if i==7 then at(7,0,-13.5,85) elseif i==8 then point+V(5,0,-2) else point
    local flag=prop(if i==7 then "Atlas" else "Flag",marker)
    -- This short roadside flag sits beside the race strip.
    if i==8 then flag:ScaleTo(.55) end
    claims[i]=flag
    prompt(flag.PrimaryPart,l.name,if i==7 then "Salvage frame" else "Secure outpost",.7,function(pl,pr)
     if s.t.claimed[i] then return end
     local left=s.count(i)
     if left>0 then return s.notice(pl,"Clear "..left.." remaining Ironhide") end
     pr.Enabled=false
     s.t.claimed[i]=true
     if i==7 then s.t.frame=true end
     flag:Destroy() claims[i]=nil
     if i==3 then s.t.market=true end
     if i==9 then s.t.scrap+=60 end
     s.updateYard()
     for other,member in s.runtime do if member.deployed then s.award(other,90,65) end end
     s.regrid()
     s.notice(nil,l.name.." secured • "..l.reward.."   +65 caps")
    end,13)
   elseif claims[i] then claims[i]:Destroy() claims[i]=nil end
  end
 end
 for i,l in C.locations do
  if l.ally then
   local m=Units.create(l.ally,V(l.x+5,0,l.z+4))
   m.Name=l.person m.Parent=s.drops
   prompt(m.PrimaryPart,l.person,"Talk • "..l.ally,.15,function(pl)
    s.talkLocal(pl,i,m)
   end)
  end
 end
 local store,trader
 function s.refreshMarket()
  if s.t.market and not store then
   store=prop("Merchant",V(-24,0,21))
   prompt(store.PrimaryPart,"County Exchange","Trade",0,function(pl) s.emit(pl,"Menu","Trade") end)
   trader=Units.create("Trader",V(-21,0,23))
   trader.Parent=s.drops
  elseif not s.t.market and store then
   store:Destroy() trader:Destroy() store=nil trader=nil
  end
 end
 local cars={}
 s.cars=cars
 local physics=Drive.new(cars,s.built)
 local function leave(pl,car)
  Fleet.leave(car,pl)
  local q=s.runtime[pl]
  if q then q.car=nil end
  local root=s.root(pl)
  if root then root.Anchored=false root.CFrame=physics.exit(car) end
 end
 s.exitCar=leave
 for _,row in Road.slots do
  local k=row.name
  local pos=V(row.x,0,row.z)
  local m=prop(k,pos)
  local car={name=k,m=m,home=CFrame.new(pos),cf=CFrame.new(pos),turn=0,speed=0,throttle=0,fuel=100,condition=100,cargo=0}
  table.insert(cars,car)
  local key=row.key
  Drive.attach(car,row)
  car.key=key
  car.prompt=prompt(m.PrimaryPart,k,W.MotorRestore,.25,function(pl)
   if not s.t[key] then
    if s.spend(pl,16) then s.t[key]=true car.prompt.ActionText=W.MotorBoard s.notice(nil,k.." restored.") end
    return
   end
   if not car.driver then car.driver=pl
   elseif not car.passenger then car.passenger=pl
   else return s.notice(pl,W.MotorSeats) end
   s.runtime[pl].reloading=nil s.runtime[pl].refillSlot=nil
   s.runtime[pl].car=car s.runtime[pl].sprint=false s.runtime[pl].crouch=false
   s.root(pl).Anchored=true
   if not Fleet.load(car,s.people[pl]) then s.notice(pl,W.MotorLimit) end
  end,12)
 end
 function s.vehicle(pl,d)
  local car=s.runtime[pl].car
  if not car then return end
  if d.leave==true then leave(pl,car) return end
  if pl==car.driver and s.int(d.turn,-1,1) and s.int(d.throttle,-1,1) then
   car.turn=d.turn car.throttle=d.throttle car.last=os.clock()
  end
 end
 function s.tickCars(dt)
  local economy=if R.allied(s.t,6) then .00225 else .0045
  for _,car in cars do
   if car.driver then physics.tick(car,dt,economy) end
   local delivered=Fleet.unload(car,s.t)
   if delivered>0 then s.notice(nil,W.MotorBank.." "..delivered.." scrap") end
   Drive.present(car,s.t.phase)
   for i,pl in {car.driver,car.passenger} do
    local root=s.root(pl)
    if root then root.CFrame=car.cf*CFrame.new(0,4.6,(i-1)*2.5) end
   end
  end
 end
 function s.restocks()
  loot()
  s.resetDungeons()
  s.clearEnemies(C.patrolZone)
  if not s.t.won and not R.allied(s.t,4) then
   -- Offsets from Wattz Distribution (index 3).
   local positions={at(3,69,0,-13),at(3,81,0,-20),at(3,116,0,7),at(3,108,0,-7),at(3,101,0,44),at(3,91,0,29)}
   for i=1,math.min(#positions,2+math.floor(s.t.day/10)) do
    s.enemy("Collector",positions[i],C.patrolZone)
   end
  end
  for _,car in cars do
   car.prompt.ActionText=if s.t[car.key] then W.MotorBoard else W.MotorRestore
   if not car.driver and not car.passenger then
    if s.grid.counts[18]>0 then car.fuel=100 car.condition=100
    else car.fuel=math.max(30,car.fuel) car.condition=math.max(25,car.condition) end
    car.cf=car.home car.m:PivotTo(car.cf)
   end
  end
 end
end
return Frontier

