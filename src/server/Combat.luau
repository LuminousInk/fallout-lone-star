--!nonstrict
local W=require(script.Parent.DialogueText)
local SS=game:GetService("ReplicatedStorage").Shared
local C,R=require(SS.Catalog),require(SS.Rules)
local Siege=require(script.Parent.Siege)
local WorkerRoute=require(script.Parent.WorkerRoute)
local Clock=require(SS.ActionClock)
local Units=require(script.Parent.Units)
local V=Vector3.new
local up=V(0,1,0)
local feeder=V(R.feeder.x,0,R.feeder.z)
local function plane(v) return V(v.X,0,v.Z) end
local function dist(a,b) return (a-b).Magnitude end
local Combat={}
function Combat.install(s)
 local enemies,allies={},{}
 s.enemies=enemies
 local function move(e,dest,dt)
  local root=e.m.PrimaryPart
  local path=plane(dest)-e.pos
  if path.Magnitude<.09 then return end
  local forward=path.Unit
  local stride=math.min(dt*e.speed,path.Magnitude)
  local pos=e.pos+forward*stride
  -- Steer around standing scenery. Units attack town structures at close range.
  if e.collision and stride>0 and os.clock()>(e.check or 0) then
   e.check=os.clock()+.32
   local block=workspace:Raycast(e.pos+up*2,forward*4,e.collision)
   e.turn=block and (e.turn or (if math.random(2)==1 then 1 else -1))
   if e.turn then
    e.turns=(e.turns or 0)+1
    if e.turns==10 then e.turn=-e.turn end
   else e.turns=0 end
  end
  if e.turn then
   forward=forward:Cross(up)*e.turn
   pos=e.pos+forward*stride
  end
  e.pos=pos
  root.CFrame=CFrame.lookAt(pos,pos+forward)
 end
 local function avatar(kind,pos,parent,hp)
  local m=Units.create(kind,pos)
  m.Name=kind
  m:SetAttribute("Health",hp)
  m:SetAttribute("MaxHealth",hp)
  m.Parent=parent
  return m
 end
 local collision=RaycastParams.new()
 collision.FilterType=Enum.RaycastFilterType.Include
 collision.FilterDescendantsInstances={workspace.Frontier}
 collision.RespectCanCollide=true
 function s.enemy(kind,pos,zone)
  -- Old siege saves can contain a standing unit under the replacement shed.
  if zone==0 and R.yardObstacle(pos.X,pos.Z,3,3) then
   local x,z=R.approach(s.t,math.atan2(pos.Z,pos.X))
   pos=V(x,0,z)
  end
  local row=C.enemies[kind]
  local hp=Siege.health(s.t,kind,row,s.raidPlayers or 1)
  local m=avatar(kind,pos,s.hostiles,hp)
  local e={m=m,kind=kind,hp=hp,home=pos,pos=pos,zone=zone,base=row[2],speed=row[2],cool=0,collision=collision}
  e.maxHp=hp e.call=0
  enemies[m]=e
  return e
 end
 function s.clearEnemies(zone)
  for m,e in enemies do if zone==nil or e.zone==zone then enemies[m]=nil m:Destroy() end end
 end
 function s.count(zone)
  local n=0
  for _,e in enemies do if zone==nil or e.zone==zone then n+=1 end end
  return n
 end
 function s.hit(e,n,source)
  if not e or e.hp<=0 then return end
  e.hp-=n e.m:SetAttribute("Health",math.max(0,e.hp))
  if source then s.emit(source,"Hit",{damage=n,position=e.pos+up*4,kill=e.hp<=0}) end
  if e.kind=="Warboss" and e.zone==0 then
   -- Crossing two thresholds in a single hit must still dispatch both calls.
   local due=Siege.horns(e.hp,e.maxHp)
   while e.call<due do
    e.call+=1
    local crew={
     {W.CallTankRats,"Patchwork",V(-102,0,12)},
     {W.CallStampede,"Scrap Hauler",V(102,0,12)},
     {W.CallDogBoys,"Howler",V(0,0,105)},
    }
    local call=crew[e.call]
    s.all("Bullhorn",{speaker="BULLHORN",text=call[1]})
    s.enemy(call[2],call[3].Unit*R.siegeRadius(s.t),0)
    e.m:SetAttribute("AttackAt",workspace:GetServerTimeNow())
   end
  end
  if e.hp>0 then return end
  enemies[e.m]=nil
  if e.zone==0 and e.kind=="Warboss" then
   s.warlord=true
   s.t.dropX=math.clamp(128+e.pos.X,1,255) s.t.dropZ=math.clamp(128+e.pos.Z,1,255)
   s.all("Bullhorn",{speaker="TANK RATS",text=W.RatsOnDeath})
  end
  -- Keep the short collapse visible, but retire its gameplay collision immediately.
  for _,part in e.m:GetDescendants() do
   if part:IsA("BasePart") then part.CanCollide=false part.CanQuery=false end
  end
  e.m:SetAttribute("Dead",true)
  game:GetService("Debris"):AddItem(e.m,.7)
  if source and s.people[source] then
   local p=s.people[source]
   p.kills+=1
   local payout=C.enemies[e.kind][5]
   s.award(source,12+payout,payout)
   if p.kills%5==0 then s.award(source,15,35) s.notice(source,"Bounty • five hostiles   +35 caps") end
  end
  if C.locations[e.zone] and s.count(e.zone)==0 then s.notice(nil,C.locations[e.zone].name.." is clear • "..(if e.zone==7 then C.copy.MapSink else "claim the flag")) end
 end
 function s.hurt(pl,n,siege)
  local q,p=s.runtime[pl],s.people[pl]
  if not p or not q or not q.deployed or q.down or q.car or (q.grace or 0)>os.clock() then return end
  if siege and R.ricochet(s.t)>0 and math.random(100)<=R.ricochet(s.t) then
   s.emit(pl,"PactEffect",{at=s.root(pl).Position,healing=true})
   return
  end
  local amount=math.ceil(n*math.max(.26,1-(if p.class==9 then .18 else 0)-p.plates*.08-(if p.armor then .24+s.t.frameTier*.09 else 0)))
  q.hp=math.max(0,q.hp-amount)
  s.emit(pl,"Hurt",{damage=amount})
  if q.hp<=0 then
   q.down=os.clock()+15 q.sprint=false q.crouch=false q.reloading=nil q.refillSlot=nil
   s.notice(nil,pl.DisplayName.." is down • approach to revive")
   s.revivePrompt(pl)
  end
 end
 function s.combat(pl,act,d)
  local q,p=s.runtime[pl],s.people[pl]
  local id=p.weapon
  local row=C.weapons[id]
  local now=os.clock()
  Clock.settle(p,q,C.weapons,now)
  if act=="Reload" then
   Clock.begin(p,q,C.weapons,now)
  elseif act=="Equip" and s.int(d.id,1,p.owned) and d.id~=id then
   p.weapon=d.id q.reloading=nil q.refillSlot=nil
  elseif act=="Fire" and (d.slot==nil or d.slot==id) and not q.reloading and p.mags[id]>0 and now>=(q.nextShot or 0)-.025 then
   local head=pl.Character and pl.Character:FindFirstChild("Head")
   if not head or typeof(d.origin)~="Vector3" or typeof(d.direction)~="Vector3" then return end
   if not ((d.origin-head.Position).Magnitude<6 and math.abs(d.direction.Magnitude-1)<.05) then return end
   q.nextShot=math.max(now,(q.nextShot or 0))+row.interval
   local rp=RaycastParams.new()
   local skip={pl.Character,s.friends,s.drops}
   for other in s.people do if other.Character then table.insert(skip,other.Character) end end
   rp.FilterType=Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances=skip
   local range=(if id==3 then 85 else 320)+p.stats[2]*5
   -- Keep the authoritative view on the avatar. Reconcile the camera's crouch tween
   -- vertically, without trusting arbitrary client offsets or crossing solid cover.
   local anchor=head.Position
   local offset=V(0,math.clamp(d.origin.Y-anchor.Y,if q.crouch then -1.08 else -.18,.18),0)
   local start=if offset.Magnitude>.001 and workspace:Raycast(anchor,offset,rp) then anchor else anchor+offset
   local aim=start+d.direction.Unit*range
   local hit=workspace:Raycast(start,aim-start,rp)
   local endpoint=if hit then hit.Position else aim
   p.mags[id]-=1
   if p.mags[id]==0 then Clock.begin(p,q,C.weapons,now) end
   s.all("Shot",{player=pl,origin=start,position=endpoint,weapon=id})
   if hit then
    local m=hit.Instance:FindFirstAncestorWhichIsA("Model")
    while m and not enemies[m] and m.Parent and m.Parent~=workspace do m=m:FindFirstAncestorWhichIsA("Model") end
    local e=if m then enemies[m] else nil
    if e then
     local critical=math.random(100)<=R.ricochet(s.t)+p.stats[7]*2+p.stats[2]+(if p.class==2 then 10 else 0)+(if p.perks[12] then 10 else 0)
     local power=row.power*(1+p.stats[if id==4 then 5 else 1]*.043)*(if p.perks[2] then 1.18 else 1)
     if id==1 and p.class==6 then power*=1.4 end
     if id==3 then power*=math.clamp(1.38-hit.Distance/85,.5,1.3) end
     if critical or hit.Instance.Name=="Head" then power*=1.65 end
     s.hit(e,math.floor(power),pl)
    else
     s.breakProp(hit.Instance)
    end
   end
  elseif act=="Sprint" then q.sprint=d.on==true
  elseif act=="Crouch" then q.crouch=d.on==true end
 end
 -- Contract helpers use the existing collectors. Keep them out of the
 -- saved hire roster and district population. Rebuild them on raid resume.
 function s.syncRelief()
  local live=s.t.relief and s.t.phase==3 and R.allied(s.t,4) and not s.t.won
  local present={}
  for j=#allies,1,-1 do
   local a=allies[j]
   local side=a.relief
   if not side then continue end
   if live and a.town==s.t and a.m.Parent and not present[side] then
    present[side]=true
   else
    a.m:Destroy()
    table.remove(allies,j)
   end
  end
  if not live then return end
  for _,side in {-1,1} do
   if present[side] then continue end
   -- Both positions stay inside the no-build apron. Keep clear of the
   -- switchboard, flag, vehicle bays and the approach across the bridge.
   local pos=V(side*10,0,14)
   local m=avatar("Collector",pos,s.friends,100)
   m.Name=C.copy.WattzPost
   m:SetAttribute("Emergency",side)
   m:SetAttribute("Pact",4)
   table.insert(allies,{kind="Collector",channel=4,relief=side,m=m,pos=pos,home=pos,
    speed=18,cool=0,town=s.t,offset=Vector3.zero})
  end
 end
 function s.resetCrew(arrivals)
  local before=s.t.pop-math.max(0,arrivals or 0)
  local returning={}
  for _,a in allies do
   if a.worker and a.seed-9<=s.t.pop and a.m.Parent and a.town==s.t then
    returning[a.seed]=a
   else a.m:Destroy() end
  end
  table.clear(allies)
  local function add(kind,name,i,worker,channel,road)
   if worker and returning[i] then table.insert(allies,returning[i]) return end
   local pos=if worker then WorkerRoute.home(i) else V(math.sin(i*1.7)*22,0,math.cos(i*1.7)*14+13)
   if road then pos=V(224,0,-177+road*16) end
   local home=pos
   if worker and i-9>before then
    pos=WorkerRoute.entry(R,C.buildings,s.b,i-9-before,home)
   end
   local m=avatar(kind,pos,s.friends,100)
   if pos~=home then m:SetAttribute("Arriving",true) end
   m.Name=name
   if channel then m:SetAttribute("Pact",channel) end
   if road then m:SetAttribute("RoadPatrol",road) end
   local a={channel=channel,road=road,kind=kind,m=m,pos=pos,speed=18,cool=0,offset=pos*.28,home=home,worker=worker,seed=i,town=s.t}
   table.insert(allies,a)
  end
  for i,u in s.t.crew do add(u.kind,u.name,i,false) end
  -- Contract units are derived from signed channels. They never occupy
  -- a paid hire slot or duplicate on a save/load cycle.
  local function team(id,kind,first,last)
   if not R.allied(s.t,id) then return end
   for i=first,last do add(kind,C.factions[id].name,i,false,id) end
  end
  team(1,"Envoy1",14,15)
  team(2,"Officer",16,17)
  team(3,"Envoy3",18,18)
  team(3,"Envoy3",28,29)
  team(4,"Envoy4",19,20)
  if R.allied(s.t,4) then
   for _,side in {-1,1} do add("Collector",C.factions[4].name,26+side,false,4,side) end
  end
  team(5,"Engineer",21,22)
  team(6,"Driver",23,23)
  team(7,"Mercenary",24,24)
  team(7,"Mercenary",30,30)
  for i=1,math.min(WorkerRoute.visible,s.t.pop) do add(WorkerRoute.figures[i],"Resident",i+9,true) end
  s.syncRelief()
 end
 function s.hire(kind,name,paid)
  table.insert(s.t.crew,{kind=kind,name=name,paid=paid})
  s.resetCrew()
 end
 -- Don't clear a nearby district from the yard. Patrols join a fight
 -- when their own guards have acquired a player inside their territory.
 local function engaged(e)
  return e.zone==0 or e.engaged==true
 end
 local function nearest(pos,range)
  local best
  for _,e in enemies do
   if not engaged(e) then continue end
   local r=dist(e.pos,pos)
   if r<range then range=r best=e end
  end
  return best
 end
 local function beam(origin,target,amount)
  s.all("Shot",{origin=origin,position=target.pos+up*3,weapon=4})
  s.hit(target,math.ceil(amount),nil)
 end
 local towerClocks={}
 -- Pick the scaffold face first. Check all four sides once per grid
 -- revision, including neighboring lots and the rim of the flooded pit.
 local function station(b,start)
  local row=C.buildings[b.id]
  for _,side in {0,2,1,3} do
   local angle=(b.r+side)*math.pi/2
   local gap=row[if side%2==0 then 2 else 3]/2+1.45
   local x,z=b.x+math.cos(angle)*gap,b.z-math.sin(angle)*gap
   local spot=V(x,0,z)
   local path=WorkerRoute.plan(R,C.buildings,s.b,start,spot)
   if path then return spot,path end
  end
 end
 local function nearWall(pos)
  for _,b in s.b do
   if b.id>3 or b.hp<=0 then continue end
   local w,d=R.dim(C.buildings[b.id],b.r)
   local x=math.max(math.abs(pos.X-b.x)-w*.5,0)
   local z=math.max(math.abs(pos.Z-b.z)-d*.5,0)
   if x*x+z*z<=12^2 then return true end
  end
  return false
 end
 local function support(dt,now)
  local leader=s.root(s.leader)
  local p=s.people[s.leader]
  local boost=(if s.t.job==4 then 1.45 else 1)*(if p and p.perks[11] then 1.25 else 1)
  for _,a in allies do
   if a.worker then
    local job=s.grid.worksites[a.seed-9]
    if a.grid~=s.grid then
     a.grid=s.grid
     a.spot=nil a.path=nil a.waypoint=1
     a.m:SetAttribute("Worksite",nil)
     if job then a.spot,a.path=station(job,a.pos) end
     if not a.spot then a.path=WorkerRoute.plan(R,C.buildings,s.b,a.pos,a.home) end
    end
    local point=a.path and a.path[a.waypoint]
    if point then
     move(a,point,dt*.39)
     if dist(a.pos,point)<.1 then a.waypoint+=1 end
    elseif a.m:GetAttribute("Arriving") then
     a.m:SetAttribute("Arriving",nil)
    elseif a.spot then
     if not a.m:GetAttribute("Worksite") then
      a.m.PrimaryPart.CFrame=CFrame.lookAt(a.pos,V(job.x,0,job.z))
      a.m:SetAttribute("Worksite",job.uid)
     end
    elseif a.path then
     move(a,WorkerRoute.idle(a.seed,now),dt*.25)
    end
    continue
   end
   local goal=a.home
   if a.relief then
    goal=a.home
   elseif a.road then
    goal=a.home+V(a.road*22*math.sin(now*.26),0,5*math.cos(now*.26))
   elseif s.t.order==1 and leader then goal=plane(leader.Position)+a.offset
   elseif s.t.order==2 and s.hold then goal=plane(s.hold)+a.offset
   elseif s.t.order==4 and s.t.phase~=3 then goal=a.home*2.2 end
   if dist(goal,a.pos)>3 then move(a,goal,dt) end
   if now>a.cool then
    a.cool=now+1.35
    if a.kind=="Medic" or (a.kind=="Envoy3" and a.seed==18) then
     for pl,q in s.runtime do
      local root=s.root(pl)
      local nun=a.kind=="Envoy3"
      if root and q.deployed and not q.down and q.hp<R.health(s.people[pl])
       and (dist(root.Position,a.pos)<(if nun then 42 else 28) or (nun and nearWall(root.Position))) then
       local hp=q.hp
       q.hp=math.min(R.health(s.people[pl]),q.hp+(if nun then 9 else 5))
       if nun and q.hp>hp then s.emit(pl,"PactEffect",{at=root.Position,healing=true}) end
      end
     end
    elseif a.channel==5 then
     local repaired=s.mend(a.pos)
     if repaired then
      a.m:SetAttribute("Mending",repaired.uid)
      s.all("PactEffect",{at=V(repaired.x,3,repaired.z),healing=true})
     elseif a.m:GetAttribute("Mending") then a.m:SetAttribute("Mending",nil) end
    elseif a.kind=="Engineer" and a.pos.Magnitude<60 then s.t.core=math.min(s.t.maxCore,s.t.core+2) s.tower:SetAttribute("Health",s.t.core) end
    local e=nearest(a.pos,if a.road then 42 elseif a.channel==2 then 112 elseif a.kind=="Scout" or a.kind=="Driver" then 105 else 60)
    if e then
     a.m:SetAttribute("AttackAt",workspace:GetServerTimeNow())
     local mult=if R.ricochet(s.t)>0 and math.random(100)<=R.ricochet(s.t) then boost*1.65 else boost
     if a.kind=="Envoy1" then
      local at=e.pos
      s.all("PactEffect",{at=at+up*2})
      for _,target in enemies do
       if engaged(target) and dist(at,target.pos)<11 then s.hit(target,math.ceil(33*mult),nil) end
      end
     else beam(a.pos+up*4,e,(if a.kind=="Officer" then 34 else 21)*mult) end
    end
   end
  end
  for _,b in s.b do
   if b.id>=3 and b.id<=5 and s.grid.active[b.uid] and now>=(towerClocks[b.uid] or 0) then
    local origin=V(b.x,if b.id==4 then 12 else 5,b.z)
    local e=nearest(origin,if b.id==4 then 95 elseif b.id==3 then 32 else 68)
    if e then
     towerClocks[b.uid]=now+(if b.id==5 then .7 else 1.6)
     beam(origin,e,(if b.id==3 then 10 else 20)*b.tier*boost)
    end
   end
  end
 end
 function s.tickFight(dt)
  local now=os.clock()
  support(dt,now)
  local rally=false
  for _,e in enemies do if e.kind=="Howler" and e.zone==0 then rally=true break end end
  for _,e in enemies do
   local siege=e.zone==0
   if siege and (e.turns or 0)>=24 then
    -- Re-enter on the southern approach outside even a fully expanded yard.
    local x,z=R.approach(s.t,math.pi)
    e.turns=0 e.turn=nil e.pos=V(x,0,z)
    e.m.PrimaryPart.CFrame=CFrame.lookAt(e.pos,feeder)
   end
   local pos,target,building,player=e.pos,if siege then feeder else e.home,nil,nil
   local reach=if e.kind=="Spitter" then 28 elseif e.kind=="Warboss" or e.kind=="Patchwork" or e.kind=="Scrap Hauler" then 8.5 else 4.8
   -- Once a raider reaches the feeder, only a defender in immediate reach
   -- can draw it away. A distant player at the spawn is no longer a decoy.
   local coreGap=if siege then dist(pos,target)-3 else math.huge
   -- The Loop sits close to the spawn and the through road. Its guards
   -- engage the approach to the flag, then fall back before reaching town.
   local loop=e.zone==8
   local nearestDist=if siege then 43 elseif loop then 22 else 95
   if coreGap<=reach then nearestDist=reach end
   for pl,q in s.runtime do
    local root=s.root(pl)
    -- Surface guards cannot see, follow or hit a party through the
    -- gallery roof. They hold the approaches at the lip of the ramp.
    if root and q.deployed and not q.down and not q.car and not (e.zone==7 and root.Position.Y<0) then
     -- Outpost sentries do not chase through the concrete shop walls.
     -- The mission patrol used to reach the west bay during an inspection.
     if not siege and R.shopFloor(root.Position.X,root.Position.Z) then continue end
     local r=dist(pos,root.Position)
     if e.room then
      local offset=root.Position-e.room
      if math.abs(offset.X)>25 or math.abs(offset.Z)>27 or math.abs(offset.Y)>10
       or workspace:Raycast(pos+up*3,plane(root.Position)-pos,e.collision) then continue end
     end
     if r<nearestDist and (not loop or dist(V(C.locations[8].x,0,C.locations[8].z),root.Position)<21) then nearestDist=r target=plane(root.Position) player=pl end
    end
   end
   e.engaged=player~=nil and dist(pos,e.home)<=120
   if not siege and not e.engaged then
    local goal=e.home
    if e.kind=="Collector" then
     local theta=now*.32+e.home.X*.2
     goal+=V(12*math.sin(theta),0,6*math.cos(theta))
    end
    if dist(pos,goal)>1 then move(e,goal,dt) end
    continue
   end
   local gap=if player then dist(pos,target) else coreGap
   if siege and pos.Magnitude<math.max(88,R.radius(s.t)+16) then
    for _,b in s.b do
     local w,h=R.dim(C.buildings[b.id],b.r)
     local dx=math.max(math.abs(pos.X-b.x)-w*.5,0)
     local dz=math.max(math.abs(pos.Z-b.z)-h*.5,0)
     local d=math.sqrt(dx*dx+dz*dz)
     if d<math.min(gap,if e.kind=="Wrecker" then 35 else 6) then
      gap=d target=V(b.x,0,b.z) building=b player=nil
     end
    end
   end
   if gap<=reach then
    if now>e.cool then
     e.cool=now+1.35
     if dist(target,pos)>.1 then e.m.PrimaryPart.CFrame=CFrame.lookAt(pos,target) end
     e.m:SetAttribute("AttackAt",workspace:GetServerTimeNow())
     local n=math.ceil(C.enemies[e.kind][3]*(1+.019*(s.t.day-1))*({.72,1,1.18})[s.t.difficulty])
     if player then s.hurt(player,n,siege) else s.damageBuilding(building,n) end
     if siege and s.t.core<=0 then break end
     if e.kind=="Spitter" then s.all("Shot",{origin=pos+up*4,position=target+up*2,weapon=4}) end
    end
   else
    e.speed=e.base*(if rally and siege then 1.23 else 1)
    move(e,target,dt)
   end
  end
 end
end
return Combat

