--!nonstrict
local W=require(script.Parent.DialogueText)
-- A single shared expedition. Only this script admits players and advances time.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Lighting=game:GetService("Lighting")
local Studio=Run:IsStudio()
local C,R=require(RS.Shared.Catalog),require(RS.Shared.Rules)
local Siege=require(script.Parent.Siege)
local Fleet=require(script.Parent.Fleet)
local Stream=require(RS.Shared.StateStream)
local Clock=require(RS.Shared.ActionClock)
local Saves=require(script.Parent.Saves)
local V=Vector3.new
local function add(parent,name,class)
 local x=Instance.new(class or "Folder") x.Name=name x.Parent=parent return x
end
local remote=add(RS,"Dispatch","RemoteEvent")
local s={people={},runtime={},offline={},models={},votes={},b={},uid=0,t=R.town(),
 built=add(workspace,"Construction"),hostiles=add(workspace,"Ironhide"),friends=add(workspace,"Crew"),drops=add(workspace,"Interactives")}
local Party=require(script.Parent.Party)
-- The whole party shares a narrow bridge and a single arrival apron.
-- Ignore only other avatars. Terrain, buildings and props keep their contacts.
local groups=game:GetService("PhysicsService")
local peerGroup="Expedition"
if not groups:IsCollisionGroupRegistered(peerGroup) then groups:RegisterCollisionGroup(peerGroup) end
groups:CollisionGroupSetCollidable(peerGroup,peerGroup,false)
local function crewPart(part)
 if part:IsA("BasePart") then part.CollisionGroup=peerGroup end
end
local Road=require(RS.Shared.Road)
local spawnpoint=add(workspace,"Arrival","SpawnLocation")
spawnpoint.Size=V(7,.4,7) spawnpoint.CFrame=CFrame.new(0,0,36) spawnpoint.Anchored=true
spawnpoint.CanCollide=false spawnpoint.CanQuery=false spawnpoint.Transparency=1 spawnpoint.Duration=0 spawnpoint.Neutral=true
function s.int(n,lo,hi) return type(n)=="number" and n>=lo and n<=hi and n%1==0 end
function s.root(pl)
 local char=pl and pl.Character
 local h=char and char:FindFirstChildOfClass("Humanoid")
 if not h or h.Health<=0 then return nil end
 return char:FindFirstChild("HumanoidRootPart")
end
local landing=OverlapParams.new()
landing.FilterType=Enum.RaycastFilterType.Include
landing.RespectCanCollide=true landing.MaxParts=1
local pads={V(0,0,0)}
for radius=4,12,4 do
 for _,dir in {V(-1,0,0),V(1,0,0),V(0,0,1),V(0,0,-1),V(-1,0,1),V(1,0,1),V(-1,0,-1),V(1,0,-1)} do
  table.insert(pads,dir*radius)
 end
end
local function free(pl,point)
 for other in s.runtime do
  local root=other~=pl and s.root(other)
  if root and (root.Position.X-point.X)^2+(root.Position.Z-point.Z)^2<3.55^2 then return false end
 end
 for _,car in s.cars do
  if Road.overlaps(car.row,car.cf,point.X,point.Z,3,3) then return false end
 end
 return #workspace:GetPartBoundsInBox(CFrame.new(point),V(3,6,3),landing)==0
end
function s.arrive(pl,id)
 local root=s.root(pl)
 if not root then return false end
 local loc=C.locations[id]
 local center=V(loc.x,4,loc.z+(if id==1 then 36 else 3))
 -- The inner nine pads fit the workshop exclusion. Search the outer
 -- ring only when a truck or another physical obstruction covers them.
 local destination
 for _,pad in pads do
  if free(pl,center+pad) then destination=center+pad break end
 end
 if not destination and id~=1 then return false end
 pl.Character:PivotTo(CFrame.new(destination or center))
 root.AssemblyLinearVelocity=V(0,0,0)
 root.AssemblyAngularVelocity=V(0,0,0)
 return true
end
function s.emit(pl,kind,data) remote:FireClient(pl,kind,data) end
function s.all(kind,data)
 if kind~="Shot" then remote:FireAllClients(kind,data) return end
 -- Match client visual radii with headroom for latency and camera offset.
 -- Keep the shooter's acknowledgement even when the endpoint is distant.
 for pl,q in s.runtime do
  local root=s.root(pl)
  if pl==data.player or (q.deployed and root and ((root.Position-data.origin).Magnitude<220
    or (root.Position-data.position).Magnitude<250)) then s.emit(pl,kind,data) end
 end
end
function s.notice(pl,message) if pl then s.emit(pl,"Notice",message) else s.all("Notice",message) end end
function s.revive(pl,reset)
 local q=s.runtime[pl]
 if q.prompt then q.prompt:Destroy() q.prompt=nil end
 q.down=nil q.grace=os.clock()+3
 q.hp=R.health(s.people[pl])
 if reset then
  s.arrive(pl,1)
  Party.recovery(s.people[pl])
 else q.hp=math.ceil(q.hp*.6) end
end
local preview=workspace:FindFirstChild("Preview")
if preview then preview:Destroy() end
local existing=workspace:FindFirstChild("Frontier")
if existing then existing:Destroy() workspace.Terrain:Clear() end
s.tower=require(script.Parent.World).build()
s.tower:SetAttribute("MaxHealth",1200)
landing.FilterDescendantsInstances={workspace.Frontier,s.built,s.drops}
script.Parent.Structures:Clone().Parent=RS
require(script.Parent.Campaign).install(s)
require(script.Parent.Combat).install(s)
require(script.Parent.Frontier).install(s)
require(script.Parent.Story).install(s)
require(script.Parent.FieldPapers).install(s)
local phaseEnd,readyAt=0,nil
local siegeQueue,spawnAt={},0
local pausedAt=nil
local function newPhase(phase,raid,preparation,dawnNews)
 readyAt=nil
 s.t.phase=phase
 s.syncRelief()
 s.stationPhase(phase)
 s.calls()
 local now=os.clock()
 pausedAt=if Party.count(s.runtime)==0 then now else nil
 phaseEnd=now+(preparation or C.seconds[phase])
 for _,q in s.runtime do q.ready=false end
 workspace:SetAttribute("Sandstorm",s.t.day%3==0 and phase==1)
 if phase==3 and raid then
  phaseEnd=now+raid.seconds
  siegeQueue,spawnAt=Siege.resume(s,raid,now,V)
 elseif phase==3 then
  s.raidRadio()
  s.warlord=false
  s.raidPlayers=math.max(1,Party.count(s.runtime))
  siegeQueue=R.wave(s.t.day,s.raidPlayers,R.lotCount(s.b),s.t.difficulty)
  spawnAt=os.clock()
  s.notice(nil,W.NewsSiege)
 elseif phase==2 then s.notice(nil,W.NewsSunset)
 elseif phase==1 then s.notice(nil,dawnNews or W.NewsDaylight) end
 s.regrid()
end
local function snapshot()
 local people=table.clone(s.offline)
 for pl,p in s.people do people[tostring(pl.UserId)]=Party.archive(p,s.runtime[pl]) end
 local now=os.clock()
 local remaining=Party.remaining(phaseEnd,C.seconds[s.t.phase],now,pausedAt)
 return {yardLayout=2,freight=true,town=s.t,buildings=s.b,people=people,stock=s.stock,fleet=Fleet.capture(s.cars,s.t),
  preparation=if s.t.phase~=3 and not s.t.won then remaining else nil,
  raid=Siege.capture(s,siegeQueue,spawnAt,pausedAt or now,remaining)}
end
local canSave=false
local writer=Saves.writer(snapshot,function(reason)
 warn("Campaign write",reason)
 s.notice(nil,"Cloud save unavailable")
end)
local function writeCampaign()
 if s.ownerId and not Studio and canSave then writer.request(s.ownerId) end
end
local function profile(pl)
 Party.profile(s,pl,R,os.clock())
end
local function restore(record)
 s.clearEnemies() s.built:ClearAllChildren()
 s.models={} s.votes={} s.b={} s.uid=0
 s.t=if record then record.town else R.town()
 s.stock=record and record.stock or nil
 s.offline=if record then record.people else {}
 if record then
  s.b=record.buildings
  for _,b in s.b do s.uid=math.max(b.uid,s.uid) s.structure(b) end
 end
 if not record or not record.freight then s.seedFreight() end
 for pl,q in s.runtime do
  if q.car then s.exitCar(pl,q.car) end
  if q.prompt then q.prompt:Destroy() end
  profile(pl)
  local active=s.people[pl].class>0
  s.runtime[pl].deployed=active
  s.outfit(pl)
  s.arrive(pl,1)
 end
 s.leader=Party.elect(s.runtime,s.leader)
 s.tower:SetAttribute("Health",s.t.core)
 table.clear(siegeQueue)
 s.resetCrew() s.resetZones()
 local raid=record and record.raid
 -- Older FLS2 saves did not record the wave. Give the party the dusk phase
 -- to regroup before determining the size of the replacement wave.
 newPhase(if s.t.phase==3 and not raid then 2 else s.t.phase,raid,record and record.preparation)
 s.restocks()
 -- Loading is not a new dawn. Restore exact balances after the normal
 -- restock event and discard all seats and cargo from the previous run.
 for _,car in s.cars do Fleet.restore(car,record and record.fleet) end
 s.updateYard()
end
local loading=false
local function join(pl)
 if s.people[pl] then return end
 if not s.ownerId then
  s.ownerId=pl.UserId s.leader=pl loading=true
  local record,err=Saves.load(pl)
  canSave=not err
  if err then warn("Campaign load",err) end
  restore(record)
  loading=false
 else
  while loading do task.wait(.1) end
 end
 if pl.Parent~=Players or s.people[pl] then return end
 if #Players:GetPlayers()>4 and s.leader~=pl then
  local n=0 for _ in s.people do n+=1 end
  if n>=4 then pl:Kick("This four-person expedition is full.") return end
 end
 profile(pl)
 if not s.leader then s.leader=pl end
 -- Roblox character resets bypass the ordinary downed-player path. Retire
 -- transient input on death or replacement, before the next state tick.
 local function retire(char)
  local q=s.runtime[pl]
  if not q or pl.Character~=char then return end
  q.sprint=false q.crouch=false
  q.reloading=nil q.refillSlot=nil
  if q.car then s.exitCar(pl,q.car) end
 end
 pl.CharacterRemoving:Connect(retire)
 local function spawn(char)
  local root=char:WaitForChild("HumanoidRootPart",8)
  local h=char:WaitForChild("Humanoid",6)
  local q=s.runtime[pl]
  if not root or not h or not q or pl.Character~=char then return end
  h.Died:Once(function() retire(char) end)
  retire(char)
  if q.down then s.revive(pl,true) end
  char.DescendantAdded:Connect(crewPart)
  for _,part in char:GetDescendants() do crewPart(part) end
  h.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
  h:SetStateEnabled(Enum.HumanoidStateType.Seated,false)
  s.outfit(pl)
  q.grace=os.clock()+4
  -- Roblox finishes its own SpawnLocation move after CharacterAdded.
  -- Resolve the shared pad only once that move has settled.
  Run.Heartbeat:Once(function()
   if pl.Character==char and q==s.runtime[pl] and not q.car then s.arrive(pl,1) end
  end)
 end
 pl.CharacterAdded:Connect(spawn)
 if pl.Character then task.spawn(spawn,pl.Character) end
 s.regrid()
 if not canSave and not Studio then task.delay(3,function() if s.people[pl] then s.notice(pl,"Guest session • cloud saves unavailable") end end) end
end
Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(function(pl)
 local q=s.runtime[pl]
 if not q then
  if s.leader==pl then s.leader=Party.elect(s.runtime,nil) end
  return
 end
 if q.prompt then q.prompt:Destroy() end
 if q.car then s.exitCar(pl,q.car) end
 Party.depart(s,pl)
 s.leader=Party.elect(s.runtime,s.leader)
 s.regrid()
 if Party.count(s.runtime)==0 then
  pausedAt=pausedAt or os.clock()
  readyAt=nil
  task.spawn(writeCampaign)
 elseif not s.t.won then s.pledge() end
end)
for _,pl in Players:GetPlayers() do task.spawn(join,pl) end
game:BindToClose(function()
 if not Studio then while writer.busy do task.wait(.2) end writeCampaign() end
end)
-- Cache one shared prediction per roster. A new ballot, join, departure,
-- build or reload can change the dusk plan before the night locks it in.
local priorWatch,radar
local function forecast(deployed)
 local t=s.t
 if t.phase==1 or t.won or not R.allied(t,2) then return nil end
 local n=if t.phase==2 then math.max(1,deployed) else s.raidPlayers
 local lots=if t.phase==2 then R.lotCount(s.b) else 0
 local key={t,t.phase,t.day,t.attempt,n,lots,#siegeQueue,R.siegeRadius(t)}
 if priorWatch then
  local same=true
  for i,k in key do if k~=priorWatch[i] then same=false break end end
  if same then return radar end
 end
 priorWatch=key
 local future=if t.phase==2 then R.wave(t.day,n,lots,t.difficulty) else siegeQueue
 radar=Siege.forecast(t,future,R)
 return radar
end
local function sendState(pl,force)
 local p,q=s.people[pl],s.runtime[pl]
 if not p then return end
 local car=q.car
 local ready,total=0,0
 for _,r in s.runtime do if r.deployed then total+=1 if r.ready then ready+=1 end end end
 local voteCount,electorate=0,0
 for member,r in s.runtime do
  if r.deployed then
   electorate+=1
   if s.votes[pl] and s.votes[pl]==s.votes[member] then voteCount+=1 end
  end
 end
 local progress={0}
 for i=2,#C.locations do progress[i]=s.count(i) end
 local g=s.grid
 local online={}
 for _,b in s.b do if g.active[b.uid] then table.insert(online,b.uid) end end
 s.emit(pl,"State",Stream.encode(q.stream,{
  travelWait=R.travelWait(s.t,q.travel,os.clock()),
  saveLocked=not Studio and not canSave,p=p,town=s.t,deployed=q.deployed==true,objective=s.objective(pl),discovery=s.discovery(),ending=s.ending(),decisions=s.decisions(pl),buildings=s.b,online=online,clock=if s.t.won then 0 else math.ceil(Party.remaining(phaseEnd,C.seconds[s.t.phase],os.clock(),pausedAt,readyAt)),
  cachePads=s.cachePads,grid={power=g.power,load=g.load,demand=g.demand,tech=g.tech,craft=g.craft,beds=g.beds,food=g.food,water=g.water,income=g.income,happiness=g.happiness,staff=g.staff,forge=g.counts[17],posts=g.counts[14]},
  hp=q.hp,maxHp=R.health(p),down=q.down and math.max(0,math.ceil(q.down-os.clock())) or false,weapon=p.weapon,ammo=p.mags[p.weapon],reserve=p.reserve,
  owned=p.owned,equipAck=q.equipAck,reloading=q.reloading~=nil,refillLeft=if q.reloading then math.max(0,q.reloading-os.clock()) else 0,armor=p.armor,agility=p.stats[6],
  payer=pl==Party.payer(s.runtime,s.leader),
  radar=forecast(total),arrival=s.count(0)+#siegeQueue,ready=q.ready,votes=ready,players=total,leader=pl==s.leader,vote=s.votes[pl] or 0,voteCount=voteCount,electorate=electorate,progress=progress,
  car=car and {name=car.name,fuel=car.fuel,condition=car.condition,driver=car.driver==pl,cargo=car.cargo,capacity=Fleet.capacity} or nil,
 },force))
 s.sendPapers(pl)
end
local acts={Fire=true,Sprint=true,Crouch=true,Reload=true,Equip=true}
remote.OnServerEvent:Connect(function(pl,action,d)
 local q=s.runtime[pl]
 if loading or not q or type(action)~="string" or type(d)~="table" then return end
 local now=os.clock()
 if now-q.last>=1 then q.last=now q.limit=0 end
 q.limit+=1
 if q.limit>38 then return end
 if action=="Sync" then
  if now<(q.nextSync or 0) then return end
  q.nextSync=now+.75
  q.seenFolio=nil
  return sendState(pl,true)
 end
 if action=="Deploy" then
  if s.deploy(pl,d) then
   s.leader=Party.elect(s.runtime,s.leader)
   s.arrive(pl,1)
  end
  return sendState(pl)
 end
 if not q.deployed or q.down or not s.root(pl) then return end
 if s.t.won and action~="Import" and action~="Export" then return end
 if action=="Reply" then return s.reply(pl,d) end
 if q.car then
  if action=="Drive" then s.vehicle(pl,d) end
  return
 end
 if acts[action] then
  s.combat(pl,action,d)
  if action=="Equip" and s.int(d.serial,1,1000000000) then
   -- Acknowledge even a denied or unchanged selection with its actual slot.
   -- Coalesce bursts on the normal state stream after the immediate update.
   q.equipAck=d.serial
   if now>=(q.nextEquipUpdate or 0) then
    q.nextEquipUpdate=now+.08
    sendState(pl)
   end
  end
  return
 end
 if now<(q.nextUse or 0) then return end
 q.nextUse=now+.12
 if action=="Identity" and not s.t.won then
  if s.identity(s,pl,d) then s.notice(nil,"New colors over "..s.t.name) end
  return sendState(pl)
 end
 if action=="Ready" and not s.t.won and s.t.phase~=3 then
  q.ready=not q.ready
  readyAt=Party.countdown(s.runtime,readyAt,now)
 elseif Studio and pl==s.leader and action=="Export" then
  local code,err=Saves.encode(snapshot())
  if code then s.emit(pl,"SaveCode",code) else s.notice(pl,err) end
 elseif Studio and pl==s.leader and action=="Import" and type(d.code)=="string" and #d.code<=65536 then
  local record,err=Saves.decode(d.code)
  if record then restore(record) s.notice(nil,"Campaign restored") else s.notice(pl,err or "Check save code") end
 else
  if d.id~=nil and not s.int(d.id,1,10000000) then return end
  if not s.t.won then s.manage(pl,action,d) end
 end
 sendState(pl)
end)
local function breach()
 if not R.breach(s.t) then return false end
 s.clearEnemies(0)
 table.clear(siegeQueue)
 s.warlord=false
 s.tower:SetAttribute("Health",s.t.core)
 newPhase(1,nil,nil,W.NewsDefeat:format(s.t.day,s.t.scrap))
 task.spawn(writeCampaign)
 return true
end
local function siege(now)
 if breach() then return end
 if #siegeQueue>0 and now>=spawnAt and s.count(0)<18 then
  local lane,a=Siege.bearing(s.t,siegeQueue[1],#siegeQueue)
  local kind=table.remove(siegeQueue,1)
  if kind=="Warboss" then s.all("Bullhorn",{speaker="BULLHORN",text=W.BossArrives50}) end
  local x,z=R.approach(s.t,a)
  local enemy=s.enemy(kind,V(x,0,z),0)
  enemy.m:SetAttribute("Approach",lane)
  enemy.m:SetAttribute("EntryPoint",enemy.pos)
  spawnAt=now+Siege.gap(phaseEnd-now,#siegeQueue)
 end
 if now>=phaseEnd and R.finish(s.t,#siegeQueue==0 and s.count(0)==0,s.warlord) then
  if s.t.won then
   Party.complete(s)
   s.clearEnemies() newPhase(1) s.updateYard()
   s.notice(nil,s.t.name..W.NewsVictory)
  else
   -- Do not overwrite first arrivals or completed work with the generic sunrise hint.
   local news=s.dawn()
   newPhase(1,nil,nil,news)
  end
  task.spawn(writeCampaign)
 end
end
local fight,net,autosave=0,0,0
local function step(dt)
 if loading then return end
 local deployed=Party.count(s.runtime)>0
 local now=os.clock()
 if not deployed then
  pausedAt=pausedAt or now
  readyAt=nil
  if not next(s.people) then return end
 elseif pausedAt then
  local idle=now-pausedAt
  phaseEnd+=idle
  if s.t.phase==3 then
   spawnAt+=idle
   for _,e in s.enemies do if e.zone==0 then e.cool+=idle end end
  end
  pausedAt=nil
 end
 if Studio and workspace:GetAttribute("AdvancePhase")==true then
  workspace:SetAttribute("AdvancePhase",false) phaseEnd=now
  if s.t.phase==3 and s.t.day<50 then s.clearEnemies(0) table.clear(siegeQueue) end
 end
 fight+=dt net+=dt autosave+=dt
 if s.t.phase~=3 and not s.t.won then readyAt=Party.countdown(s.runtime,readyAt,now) end
 if deployed and not s.t.won then
  if s.t.phase==3 then siege(now)
  elseif now>=phaseEnd or (readyAt and now>=readyAt) then newPhase(s.t.phase+1) end
 end
 local phase=s.t.phase
 local alpha=if s.t.won then 0 else 1-Party.remaining(phaseEnd,C.seconds[phase],now,pausedAt)/C.seconds[phase]
 Lighting.ClockTime=(C.clocks[phase]+alpha*(C.clocks[phase+1]-C.clocks[phase]))%24
 s.tickCars(math.min(dt,.1))
 if deployed and not s.t.won and fight>=.085 then
  s.tickDungeons()
  s.tickFight(math.min(fight,.25)) fight=0
  -- Resolve the lethal hit before another prompt, repair, save or state
  -- packet can observe a zero-health yard in a still-running siege.
  if s.t.core<=0 then breach() end
 end
 if autosave>=70 then autosave=0 task.spawn(writeCampaign) end
 if net<.18 then return end
 net=0
 for pl,q in s.runtime do
  local root=s.root(pl)
  local p=s.people[pl]
  Clock.settle(p,q,C.weapons,now)
  if q.down and now>=q.down then s.revive(pl,true) end
  if root then
   if not s.t.won and q.deployed and root.Position.Magnitude<70 then s.deposit(pl) end
   local humanoid=pl.Character:FindFirstChildOfClass("Humanoid")
   if humanoid then
    humanoid.WalkSpeed=if not q.deployed or q.down or q.car then 0 else (14+p.stats[6]*.65)*(if q.crouch then .52 elseif q.sprint then 1.55 else 1)*(if p.perks[8] then 1.15 else 1)*(if p.armor then .91 else 1)
    humanoid.JumpPower=if not q.deployed or q.down or q.car then 0 else 47
    humanoid.JumpHeight=if not q.deployed or q.down or q.car then 0 else 6.5
   end
   if math.abs(root.Position.X)>C.countyHalf or math.abs(root.Position.Z)>C.countyHalf or root.Position.Y< -18 then s.arrive(pl,1) end
  end
  sendState(pl)
 end
end
workspace:SetAttribute("Booted",true)
print("LONE STAR • simulation ready")
Run.Heartbeat:Connect(step)

