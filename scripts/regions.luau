-- Import a seven-site day-three campaign in LoneStarQA. Keep the Loop
-- and the mine live, including their normal guards and first claim prompts.
local base=require(script.Parent.Opening)
local C=require(game:GetService("ReplicatedStorage").Shared.Catalog)
local V=Vector3.new
local Trip={log={}}
local exports,last,active=0,nil,nil
function Trip.save(code)
 exports+=1
 last=game.HttpService:JSONDecode(code:sub(15))
end
function Trip.stage(record)
 local t=record.town
 t.day=3 t.regions=nil t.claimed=table.create(7,true) t.frame=true t.market=true
 record.stock={seed=72317,day=3,taken=1,opened=128,locks=48}
 for _,p in record.people do
  p.stats=table.create(7,10)
  p.perks[2]=true p.owned=5 p.weapon=5 p.plates=3
 end
end
function Trip.read(s,root)
 active=s
 local a=base.read(s,root)
 if not a then return end
 a.mask=0
 for i,v in s.town.claimed do if v then a.mask+=2^(i-1) end end
 a.loop=s.progress[8] a.mine=s.progress[9]
 a.folio=s.town.folio a.version=s.town.regions a.exports=exports
 a.saved=last and last.town.scrap a.locks=last and last.stock.locks
 a.taken=last and last.stock.taken a.opened=last and last.stock.opened
 return a
end
function Trip.act(d,dispatch)
 if not d.fight then return base.act(d,dispatch) end
 local pl=game.Players.LocalPlayer
 local deadline=os.clock()+22
 local area=C.locations[d.fight]
 local center=V(area.x,0,area.z)
 while os.clock()<deadline and active.progress[d.fight]>0 do
  local eye=pl.Character.Head.Position
  local best,near=nil,115
  for _,unit in workspace.Ironhide:GetChildren() do
   local chest=unit:FindFirstChild("Chest",true)
   if chest and (chest.Position-center).Magnitude<105 and (unit:GetAttribute("Health") or 0)>0 then
    local dist=(chest.Position-eye).Magnitude
    if dist<near then near,best=dist,chest.Position end
   end
  end
  if best and not active.down and not active.reloading then
   if active.ammo==0 then dispatch:FireServer("Reload",{})
   else dispatch:FireServer("Fire",{slot=active.weapon,origin=eye,direction=(best-eye).Unit}) end
  end
  task.wait(.29)
 end
end
function Trip.exercise(signal,reports,leader,await,all)
 local guest
 for pl in reports do if pl~=leader then guest=pl break end end
 local function at(pl) return reports[pl].opening end
 local function log(label)
  local row=table.clone(at(leader))
  row.event=label row.other=at(guest) row.scrap=reports[leader].scrap
  table.insert(Trip.log,row)
 end
 local function order(who,action,data)
  task.wait(.28)
  signal:FireClient(who,action,data or {})
 end
 local function go(who,label,path)
  order(who,"Opening",{walk=path,label=label})
  await(label,19,function() return at(who).at==label end)
 end
 local function near(who,i)
  local p=at(who)
  local l=C.locations[i]
  return (p.x-l.x)^2+(p.z-l.z-(if i==1 then 36 else 3))^2<=16
 end
 all("Nine sites with separate Loop and mine guards",6,function(r)
  local p=r.opening
  return p and p.mask==1 and p.mine==6 and p.loop==3 and p.version==1
 end)
 local pole=workspace.Interactives:FindFirstChild("Flag")
 for _,v in workspace.Interactives:GetChildren() do
  if v.Name=="Flag" and (v:GetPivot().Position-V(95,0,78)).Magnitude<1 then pole=v break end
 end
 assert(pole and (pole:GetPivot().Position-V(95,0,78)).Magnitude<1)
 local cf,size=pole:GetBoundingBox()
 assert(cf.Y+size.Y/2<11,"Loop marker protrudes through the lower deck")
 order(leader,"Export")
 await("Capture fresh campaign",5,function() return at(leader).exports==1 end)
 order(leader,"Stage",{})
 all("Seven saved claims preserved, two new flags closed",10,function(r)
  return r.day==3 and r.opening.mask==127 and r.opening.version==1 and r.loopGuards==3 and r.opening.mine==6
 end)
 log("Seven-site import")
 order(guest,"Travel",{id=8})
 order(leader,"Travel",{id=9})
 task.wait(.7)
 all("Travel denied to both unclaimed districts",4,function(r) return r.home end)
 go(guest,"Underpass on foot",{{0,55},{45,55},{94,55},{97,75}})
 order(guest,"Opening",{fight=8})
 all("Three guards down and the Loop flag still required",16,function(r) return r.loopGuards==0 and not r.loop end)
 order(guest,"Opening",{prompt=C.locations[8].name,action="Secure outpost"})
 all("Guest opens crew travel to the Loop",6,function(r) return r.opening.mask==255 and r.scrap==38 end)
 order(leader,"Travel",{id=8})
 await("Host arrives beside the Loop marker",5,function() return near(leader,8) end)
 order(leader,"Travel",{id=6})
 task.wait(.63)
 assert(near(leader,8),"ignored route cooldown")
 log("Loop open")
 -- The rest of the party stays in the yard. Two travelers meet at the
 -- Fort and advance west from the radar site.
 order(guest,"Travel",{id=6})
 await("Guest arrives at Fort Phantom",5,function() return near(guest,6) end)
 go(guest,"Signal record",{{-101,-295}})
 order(guest,"Opening",{prompt=C.locations[6].name,action=C.copy.ReadPaper})
 all("Signal log appears for everyone",5,function(r) return r.papers==1 and r.opening.folio==16 end)
 go(guest,"Western approach",{{-100,-257},{-155,-250},{-179,-250}})
 task.wait(7)
 order(leader,"Travel",{id=6})
 await("Host follows when the travel cooldown expires",6,function() return near(leader,6) end)
 go(leader,"Meet the scout",{{-95,-251},{-145,-246},{-177,-246}})
 for _,pl in {guest,leader} do
  order(pl,"Opening",{walk={{-215,-249},{-243,-253}},label="Mine road"})
  order(pl,"Opening",{fight=9})
 end
 all("Mine defenders clear with no claim payout",24,function(r) return r.opening.mine==0 and r.scrap==38 end)
 log("Mine cleared")
 go(leader,"Mine flag",{{-258,-259},{-276,-257}})
 order(leader,"Opening",{prompt=C.locations[9].name,action="Secure outpost"})
 all("One 60-scrap bounty and both claims",7,function(r) return r.scrap==98 and r.opening.mask==511 end)
 order(leader,"Export")
 await("Migrated locks, crate, and taken bit preserved",5,function()
  local a=at(leader)
  return a.exports==2 and a.saved==98 and a.taken==1 and a.opened==128 and a.locks==48+2^24+2^27
 end)
 order(leader,"RejoinRaid")
 all("Party restored in town with all nine claims and one record",8,function(r)
  return r.home and r.scrap==98 and r.opening.mask==511 and r.papers==1 and r.opening.mine==0 and r.loopGuards==0
 end)
 order(guest,"Travel",{id=9})
 await("Guest returns to Rust-Maw and receives no duplicate bounty",7,function()
  return near(guest,9) and reports[guest].scrap==98
 end)
 log("Routes restored")
end
return Trip
