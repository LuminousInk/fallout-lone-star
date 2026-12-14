-- LoneStarQA only. Stage two support teams in separate campaigns.
-- Keep natural cooldowns, movement, condition, healing and dawn rewards.
local shared=game:GetService("ReplicatedStorage").Shared
local C=require(shared.Catalog)
local R=require(shared.Rules)
local route=require(script.Parent.Opening)
local Trip={log={},act=route.act}
local saves=0
function Trip.save() saves+=1 end
function Trip.stage(record,params)
 local t=record.town
 local care=params.care
 t.shed=true t.shelterDay=1 t.awake=true t.generator=true t.powerDay=3
 t.reactorTier=if care then 3 else 2
 t.pop=3 t.market=true t.firstBand=2 t.scrap=124
 t.core=1800 t.maxCore=1800
 t.claimed[5]=true
 for i,id in (if care then {2,3} else {5}) do
  local f=C.factions[id]
  t.day=i+2 t.sponsored+=2^(id-1) t.claimed[f.target]=true
  assert(R.sign(t,f),"Pact failed")
 end
 t.day=12 record.stock=nil record.preparation=nil
 for _,p in record.people do p.resumeHp=15 end
 local x,z=if care then 9 else -25,if care then 75 else 10
 local ok,why=R.legal(C.buildings,record.buildings,2,x,z,0,R.radius(t))
 assert(ok,why)
 table.insert(record.buildings,{id=2,uid=3,x=x,z=z,r=0,tier=1,hp=239,off=false})
end
function Trip.read(s,root)
 local a=route.read(s,root)
 if not a then return end
 a.exports=saves a.kits=s.p.meds a.hp=s.hp a.loop=s.progress[8]
 a.scrap=s.town.scrap a.signed=s.town.allies
 for _,lot in s.buildings do if lot.id==2 then a.wall=lot.hp end end
 return a
end
function Trip.exercise(signal,reports,leader,await,all)
 local function at() return reports[leader].opening end
 local function log(label)
  local a=table.clone(at())
  a.event=label a.phase=reports[leader].phase
  table.insert(Trip.log,a)
 end
 local function phase(id)
  workspace:SetAttribute("AdvancePhase",true)
  all("Change to "..id,6,function(s) return s.phase==id end)
 end
 local function walk(z,label,x)
  signal:FireClient(leader,"Opening",{walk={{x or 0,z}},label=label})
  await(label,10,function() return at().at==label end)
 end
 signal:FireClient(leader,"Export",{})
 await("Original export",7,function() return at() and at().exports==1 end)
 task.wait(.6)
 signal:FireClient(leader,"Stage",{care=false})
 all("No daytime repair",10,function(s)
  return s.pacts==16 and s.power==17 and s.opening.wall==239 and s.hp==15
 end)
 phase(2)
 task.wait(1.8)
 assert(at().hp==15 and at().wall==239,"Support leaked into dusk")
 log("Unattended")
 phase(3)
 all("Two night mechanics restore the damaged wall",7,function(s)
  return s.opening.wall>=243 and s.opening.scrap==124 and s.hp==15
 end)
 log("Mended")
 signal:FireClient(leader,"Stage",{care=true})
 all("Sisters resume first aid on arrival",10,function(s)
  return s.pacts==6 and s.phase==1 and s.hp>=24 and s.opening.wall==239 and s.loopGuards==3
 end)
 local kits=at().kits
 log("Care at home")
 walk(77,"South wall")
 local hp=at().hp
 -- At the southern rail the closest healer is over 50 studs away.
 await("Twelve-stud perimeter support",6,function() return at().hp>=hp+18 end)
 log("Wall support")
 walk(54,"Out of range",20)
 task.wait(.65)
 local remote=at().hp
 task.wait(2.95)
 assert(at().hp==remote,"Healing outside assistance radius")
 log("Out of range")
 walk(76,"Return to wall")
 await("Treatment resumes",5,function() return at().hp>=remote+9 end)
 assert(at().loop==3,"Rangers defeated a neutral district from town")
 log("Second visit")
 phase(2)
 phase(3)
 task.wait(.65)
 phase(1)
 all("One kit per person and intact guard district",7,function(s)
  return s.day==13 and s.opening.kits==kits+1 and s.loopGuards==3
 end)
 log("Next dawn")
 task.wait(.55)
 signal:FireClient(leader,"RejoinRaid",{})
 all("Original roster",10,function(s)
  return s.day==1 and s.pacts==0 and s.opening.kits==kits and not s.opening.wall and s.loopGuards==3
 end)
 log("Original roster")
end
return Trip
