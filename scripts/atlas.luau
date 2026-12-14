-- Start two or four players with a day-three forge, before claiming
-- the Sinkhole. Movement, guards, salvage and upgrades use live systems.
local base=require(script.Parent.Opening)
local shared=game:GetService("ReplicatedStorage").Shared
local R,C=require(shared.Rules),require(shared.Catalog)
local Trip={log={},act=base.act}
local exports,last=0,nil
function Trip.save(code)
 exports+=1
 last=game.HttpService:JSONDecode(code:sub(15))
end
function Trip.dialogue(data,dispatch)
 assert(data.speaker==C.factions[7].leader and #data.options==2,"Missing Luck option")
 dispatch:FireServer("Reply",{serial=data.serial,id=1})
end
function Trip.stage(record)
 local t=record.town
 t.day=3 t.scrap=220 t.pop=3 t.firstBand=2 t.market=true
 t.shed=true t.shelterDay=1 t.generator=true t.powerDay=2 t.reactorTier=2
 t.maxCore=R.maxCore(t) t.core=t.maxCore t.claimed[5]=true
 t.claimed[8]=true t.sponsored=32 t.allies=32 t.pledgeDay=3 t.pactDays[6]=3 t.faction=6
 record.stock=nil
 for i,lot in {{8,-19,3},{17,26,12}} do
  local id,x,z=table.unpack(lot)
  assert(R.legal(C.buildings,record.buildings,id,x,z,0,R.radius(t)))
  table.insert(record.buildings,{id=id,x=x,z=z,r=0,tier=1,hp=C.buildings[id][5],off=false,uid=2+i})
 end
 for _,p in record.people do
  p.stats=table.create(7,10) p.perks[2]=true
  p.owned=5 p.weapon=5 p.plates=3
 end
end
function Trip.read(s,root)
 local a=base.read(s,root)
 if not a then return end
 local t=s.town
 a.y=math.round(root.Position.Y*10)/10
 a.exports=exports a.saved=last and last.town.frameTier
 a.folio=t.folio a.guards=s.progress[7] a.claim=t.claimed[7] a.forge=s.grid.forge
 a.worn=s.armor a.tier=t.frameTier a.frame=t.frame a.carry=R.capacity(s.p)
 a.stand=workspace.Interactives:FindFirstChild("Atlas")~=nil
 local winona=workspace.Interactives:FindFirstChild(C.factions[7].leader)
 local mesh=winona and winona:FindFirstChild("PortraitMesh")
 a.dealer=if mesh and mesh:FindFirstChild("Jaw",true) then mesh:GetAttribute("Triangles") else 0
 a.suits=0
 for _,peer in game.Players:GetPlayers() do
  local outfit=peer.Character and peer.Character:FindFirstChild("OriginAppearance")
  if not outfit or outfit:GetAttribute("AtlasTier")~=t.frameTier or t.frameTier==0 then continue end
  local lamp=outfit:FindFirstChild("Amber optic")
  local marks=0
  for _,section in outfit:GetChildren() do
   if section.Name=="Rank" then marks+=1 end
  end
  if lamp and lamp.Material==Enum.Material.Neon and marks==2*t.frameTier then a.suits+=1 end
 end
 return a
end
function Trip.exercise(signal,reports,leader,await,all)
 local guest
 for pl in reports do if pl~=leader then guest=pl break end end
 local function at(pl) return reports[pl].opening end
 local function log(event)
  local team={}
  for pl,r in reports do
   local row=table.clone(at(pl))
   row.name=pl.Name row.caps=r.caps row.speed=r.speed row.hp=r.hp
   table.insert(team,row)
  end
  table.insert(Trip.log,{event=event,crew=team,scrap=reports[leader].scrap})
 end
 local function order(pl,what,data)
  task.wait(.34)
  if pl then signal:FireClient(pl,what,data or {}) else signal:FireAllClients(what,data or {}) end
 end
 local function together(label,x,z)
  -- Delay until the characters settle. A transient good frame can hide
  -- a second avatar on a teammate's head or a shove off the apron.
  task.wait(.9)
  all(label,6,function(r,pl)
   local a=r.opening
   if (a.x-x)^2+(a.z-z)^2>25 or a.y<2 or a.y>6 then return false end
   for other in reports do
    local b=at(other)
    if pl~=other and (a.x-b.x)^2+(a.z-b.z)^2<10 then return false end
   end
   for _,part in pl.Character:GetDescendants() do
    if part:IsA("BasePart") and part.CollisionGroup~="Expedition" then return false end
   end
   return true
  end)
 end
 local function go(label,path,limit)
  order(nil,"Opening",{walk=path,label=label})
  all(label,limit or 10,function(r) return r.opening.at==label end)
 end
 together("Spawn on separate pads",0,36)
 local physics=game:GetService("PhysicsService")
 assert(not physics:CollisionGroupsAreCollidable("Expedition","Expedition"))
 assert(physics:CollisionGroupsAreCollidable("Expedition","Default"))
 order(leader,"Export")
 await("Record the cold yard",5,function() return at(leader).exports==1 end)
 order(leader,"Stage")
 all("Day three with power, crew and five guards",9,function(r)
  local a=r.opening
  return r.day==3 and a.forge==1 and a.guards==5 and not a.claim and a.stand and r.scrap==220
 end)
 order(leader,"Forge")
 order(guest,"Travel",{id=7})
 order(leader,"Armor")
 task.wait(.7)
 all("No travel or armor before recovery",5,function(r)
  return r.home and r.scrap==220 and not r.opening.worn and r.opening.tier==0
 end)
 log("Unclaimed")
 go("Walk to the south approach",{{0,55},{3,123},{17,208},{25,236}},22)
 order(nil,"Opening",{fight=7})
 all("Five defenders gone, no automatic frame",23,function(r)
  return r.opening.guards==0 and not r.opening.frame and not r.opening.claim and r.opening.stand
 end)
 go("Descend the service ramp",{{38,279},{40,311},{40,330},{40,356},{40,379}},15)
 all("Crew below ground",5,function(r) return r.opening.y< -8 and r.opening.down==0 end)
 -- The host keeps the folio open. The other player works the hoist.
 order(leader,"Opening",{prompt=C.locations[7].name,action=C.copy.ReadPaper})
 all("Share the casino record",5,function(r) return r.opening.folio==32 and r.papers==1 end)
 go("Pass the file box to the hoist",{{43,379},{43,386},{40,389}})
 local reward={}
 for pl,r in reports do reward[pl]=r.caps+65 end
 log("Lower gallery")
 order(guest,"Opening",{prompt=C.locations[7].name,action="Salvage frame"})
 all("Guest claims one frame and shares one reward",6,function(r,pl)
  return r.opening.frame and r.opening.claim and not r.opening.stand and r.caps==reward[pl]
 end)
 order(leader,"Forge")
 task.wait(.5)
 all("No field forging",4,function(r) return r.scrap==220 and r.opening.tier==0 end)
 order(nil,"Travel",{id=1})
 together("Simultaneous return from underground",0,36)
 log("Return")
 local function forge(level,balance)
  order(leader,"Forge")
  all("Shared tier "..level.." and exact cost",5,function(r,pl)
   local a=r.opening
   return r.scrap==balance and a.tier==level and a.worn==(pl==leader or level>1)
    and a.suits==(if level==1 then 1 else r.players)
  end)
 end
 forge(1,190)
 for pl in reports do if pl~=leader then signal:FireClient(pl,"Armor",{}) end end
 all("Individual equip, carry space and slower movement",6,function(r)
  return r.opening.worn and r.opening.carry==168 and r.speed<19 and r.opening.suits==r.players
 end)
 forge(2,140)
 forge(3,70)
 order(leader,"Forge")
 order(guest,"Armor")
 all("Maximum tier, no extra spend, guest dismounts",5,function(r,pl)
  return r.scrap==70 and r.opening.suits==r.players-1 and r.opening.tier==3 and r.opening.worn==(pl~=guest)
   and r.opening.carry==(if pl==guest then 98 else 168)
 end)
 log("Rebuilt")
 order(leader,"Export")
 await("Save the third tier",5,function() return at(leader).exports==2 and at(leader).saved==3 end)
 order(leader,"RejoinRaid")
 together("Save restore separates the party",0,36)
 all("Restored outfits, frame, paper and shared balance",7,function(r,pl)
  local a=r.opening
  return a.worn==(pl~=guest) and a.suits==r.players-1 and a.tier==3 and a.claim and a.frame and not a.stand
   and r.papers==1 and r.scrap==70 and a.guards==0 and r.caps==reward[pl]
 end)
 order(nil,"Travel",{id=7})
 together("Simultaneous travel to the surface entrance",40,313)
 log("Surface")
 order(guest,"Opening",{walk={{40,318},{53,322},{53,344},{51,355},{51,372},{51,388},{56,388}},label="Cardroom"})
 await("Walk the apron onto the suspended platform",11,function()
  local a=at(guest)
  return a.at=="Cardroom" and a.y>2 and a.y<6
 end)
 await("Receive Winona's skinned portrait",7,function() return at(guest).dealer>10000 end)
 order(guest,"Opening",{prompt=C.factions[7].leader,action=C.factions[7].name})
 all("Meet Winona and use Luck to open the vote",6,function(r) return r.sponsor==96 end)
 order(nil,"Vote",{id=7})
 all("Crew signs with the Syndicate after the riders",6,function(r)
  return r.pacts==96 and r.primary==6 and r.opening.tier==3
 end)
 log("Atlas restored")
end
return Trip
