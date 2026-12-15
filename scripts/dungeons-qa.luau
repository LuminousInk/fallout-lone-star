assert(game.PlaceId==0 and game.RunService:IsStudio() and game.RunService:IsServer())
local g=game.ServerScriptService.Game
local D,Stock,Props=require(g.Districts),require(g.Stock),require(g.Props)
local C=require(game.ReplicatedStorage.Shared.Catalog)
local V=Vector3.new
local t={day=1,claimed=table.create(9,false)}
local s={people={},runtime={},t=t,stock=Stock.fresh(t,42)}
local guards,calls,awards={}, {},0
function s.root(pl) return s.runtime[pl] end
function s.notice() end
function s.award() awards+=1 end
function s.prompt(part,title,_,_,cb)
 table.insert(calls,{part=part,title=title,cb=cb})
end
function s.count(zone) return guards[zone] or 0 end
function s.clearEnemies(zone) guards[zone]=0 end
local query=OverlapParams.new()
query.FilterType=Enum.RaycastFilterType.Include
query.FilterDescendantsInstances={workspace.Frontier}
query.RespectCanCollide=true
local function clear(pos)
 for _,p in workspace:GetPartBoundsInBox(CFrame.new(pos+V(0,3,0)),V(3,5,3),query) do
  error("blocked "..tostring(pos).." by "..p:GetFullName())
 end
end
local defenders,checked=0,{}
function s.enemy(kind,pos,zone)
 assert(C.enemies[kind])
 clear(pos)
 defenders+=1 guards[zone]+=1
 return setmetatable({},{__newindex=function(_,key,center)
  if key~="room" or checked[zone] then return end
  checked[zone]=true
  local dir=if zone==-5 or zone==-7 or zone==-8 then -1 else 1
  for d=18,34,2 do clear(center+V(0,0,d*dir)) end
  for x=-9,9 do
   clear(center+V(x,0,18*dir))
   clear(center+V(x,0,-12*dir))
  end
  for side=-1,1,2 do
   for d=-18,18,2 do clear(center+V(side*9,0,d*dir)) end
  end
 end})
end
D.install(s,C,{capacity=function() return 80 end},Stock,function(kind,pos)
 clear(pos)
 return Props.create(kind,CFrame.new(pos))
end)
s.resetDungeons()
assert(#calls==9)
local titles={}
for i,c in calls do
 assert(not titles[c.title])
 titles[c.title]=true
 s.people[i]={bag=0,meds=0,reserve=0}
 s.runtime[i]={Position=c.part.Position,deployed=true}
end
-- A second crew member arrives at the same locker before the first claim.
s.runtime[10]={Position=calls[1].part.Position,deployed=true}
s.people[10]={bag=0,meds=0,reserve=0}
s.tickDungeons()
for i,c in calls do c.cb(i,{}) end
assert(awards==0 and defenders==26,tostring(defenders))
table.clear(guards)
for i,c in calls do
 local p=s.people[i]
 p.bag=80 c.cb(i,{}) assert(awards==i-1)
 p.bag=0 c.cb(i,{}) c.cb(i,{})
 if i==1 then
  c.cb(10,{})
  assert(s.people[10].bag==0 and s.people[10].meds==0 and s.people[10].reserve==0)
 end
 assert(awards==i and p.bag>0)
end
s.stock=Stock.validate(game.HttpService:JSONDecode(game.HttpService:JSONEncode(s.stock)),t)
assert(s.stock.raided==511)
table.clear(calls) s.resetDungeons() assert(#calls==0)
t.day=2 s.stock=Stock.fresh(t,43) s.resetDungeons() assert(#calls==9)
for _,c in calls do c.part.Parent:Destroy() end
return "PASS 9 lockers, 26 guard spawns, forced early access, full packs, duplicate, competing crew, JSON reload and next dawn"
