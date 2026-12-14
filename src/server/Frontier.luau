--!nonstrict
local SS=game:GetService("ReplicatedStorage").Shared
local C,R=require(SS.Catalog),require(SS.Rules)
local Stock=require(script.Parent.Stock)
local Props=require(script.Parent.Props)
local Units=require(script.Parent.Units)
local V=Vector3.new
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
   if (rp.Position-mouth.WorldPosition).Magnitude>p.MaxActivationDistance+3 then return end
   callback(pl,p)
  end)
  return p
 end
 s.prompt=prompt
 local function prop(kind,pos,parent)
  local model=Props.create(kind,CFrame.new(pos))
  model.Parent=parent or s.drops
  return model
 end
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
   if not reward then return s.notice(pl,"Pack full • return to town to unload") end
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
  if pos.Magnitude<=132 then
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
  placeStock(V(33,-13.5,391),5) placeStock(V(47,-13.5,391),6)
  for i=2,#C.locations do
   local l=C.locations[i]
   for j=1,3 do
    local a=j*2.09+s.t.day*.69
    local pos=V(l.x+math.sin(a)*9,0,l.z+math.cos(a)*9)
    if i~=7 and (pos-V(l.x-7,0,l.z+5)).Magnitude<4 then pos=V(l.x-4,0,l.z+10) end
    placeStock(pos,Stock.slot(i,j))
   end
  end
 end
 local claims={}
 local zones={{},{"Scrapper","Runner"},{"Runner","Runner","Scrapper"},{"Brute","Scrapper","Runner"},{"Spitter","Wrecker","Brute"},{"Iron Chief","Wrecker","Runner","Howler"},{"Colossus","Spitter","Runner","Runner","Brute"}}
 function s.resetZones()
  for i=2,#C.locations do
   local l=C.locations[i]
   local point=V(l.x,0,l.z)
   if not s.t.won and not s.t.claimed[i] then
    for n,kind in zones[i] do
     s.enemy(kind,point+V(math.sin(n*1.4)*9,0,math.cos(n*1.4)*9),i)
    end
    if claims[i] then claims[i]:Destroy() end
    local flag=prop(if i==7 then "Atlas" else "Flag",if i==7 then V(40,-13.5,395) else point)
    claims[i]=flag
    prompt(flag.PrimaryPart,l.name,if i==7 then "Salvage frame" else "Secure outpost",.7,function(pl,pr)
     if s.t.claimed[i] then return end
     local left=s.count(i)
     if left>0 then return s.notice(pl,"Clear "..left.." remaining Ironhide") end
     pr.Enabled=false
     s.t.claimed[i]=true
     if i==7 then s.t.frame=true flag:Destroy() end
     if i==3 then s.t.market=true end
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
 local function leave(pl,car)
  if car.driver==pl then car.driver=nil car.speed=0 car.turn=0 car.throttle=0 end
  if car.passenger==pl then car.passenger=nil end
  local q=s.runtime[pl]
  if q then q.car=nil end
  local root=s.root(pl)
  if root then root.Anchored=false root.CFrame=car.cf*CFrame.new(6,4,0) end
 end
 s.exitCar=leave
 for i,k in {"Buggy","Truck"} do
  local pos=V(if i==1 then -32 else 32,0,if i==1 then 38 else 36)
  local m=prop(k,pos)
  local car={name=k,m=m,home=CFrame.new(pos),cf=CFrame.new(pos),turn=0,speed=0,throttle=0,fuel=100,condition=100,cargo=0}
  table.insert(cars,car)
  local key=if i==1 then "buggy" else "truck"
  car.key=key
  car.prompt=prompt(m.PrimaryPart,k,"Restore • 16 scrap",.25,function(pl)
   if not s.t[key] then
    if s.spend(pl,16) then s.t[key]=true car.prompt.ActionText="Board" s.notice(nil,k.." restored.") end
    return
   end
   if not car.driver then car.driver=pl
   elseif not car.passenger then car.passenger=pl
   else return s.notice(pl,"Seats full") end
   s.runtime[pl].reloading=nil s.runtime[pl].refillSlot=nil
   s.runtime[pl].car=car s.runtime[pl].sprint=false s.runtime[pl].crouch=false
   s.root(pl).Anchored=true
   if k=="Truck" then car.cargo+=s.people[pl].bag s.people[pl].bag=0 end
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
 local filter=RaycastParams.new()
 filter.FilterType=Enum.RaycastFilterType.Include filter.FilterDescendantsInstances={workspace.Frontier,s.built}
 filter.RespectCanCollide=true
 function s.tickCars(dt)
  for _,car in cars do
   if car.driver then
    if os.clock()-(car.last or 0)>1 then car.throttle=0 car.turn=0 end
    local ok=car.fuel>0 and car.condition>0
    local maxSpeed=if car.name=="Buggy" then 52 else 37
    car.speed+=((if ok then car.throttle*maxSpeed else 0)-car.speed)*math.min(1,dt*3.5)
    local cf=car.cf*CFrame.Angles(0,-car.turn*dt*1.94,0)
    local step=cf.LookVector*dt*car.speed
    if step.Magnitude>.01 then
     local nextPos=cf.Position+step
     if math.abs(nextPos.X)>423 or math.abs(nextPos.Z)>423 or workspace:Raycast(cf.Position+V(0,2,0),step+step.Unit*4,filter) then
      if math.abs(car.speed)>24 then car.condition=math.max(0,car.condition-4) end
      car.speed=0
     else
      cf+=step car.fuel=math.max(0,car.fuel-step.Magnitude*(if R.allied(s.t,6) then .019 else .038))
     end
    end
    car.cf=cf car.m:PivotTo(cf)
    if cf.Position.Magnitude<60 and car.cargo>0 then s.t.scrap+=car.cargo car.cargo=0 end
   end
   for i,pl in {car.driver,car.passenger} do
    local root=s.root(pl)
    if root then root.CFrame=car.cf*CFrame.new(0,4.6,(i-1)*2.5) end
   end
  end
 end
 function s.restocks()
  loot()
  s.clearEnemies(8)
  if not s.t.won and not R.allied(s.t,4) then
   local positions={V(224,0,-193),V(236,0,-200),V(271,0,-173),V(263,0,-187),V(256,0,-136),V(246,0,-151)}
   for i=1,math.min(#positions,2+math.floor(s.t.day/10)) do
    s.enemy("Collector",positions[i],8)
   end
  end
  for _,car in cars do
   car.prompt.ActionText=if s.t[car.key] then "Board" else "Restore • 16 scrap"
   if not car.driver and not car.passenger then
    if s.grid.counts[18]>0 then car.fuel=100 car.condition=100
    else car.fuel=math.max(30,car.fuel) car.condition=math.max(25,car.condition) end
    car.cf=car.home car.m:PivotTo(car.cf)
   end
  end
 end
end
return Frontier

