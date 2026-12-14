-- Four clients travel to two different sets of claimed sites in a QA save.
local base=require(script.Parent.Opening)
local locations=require(game.ReplicatedStorage.Shared.Catalog).locations
local Trip={log={},act=base.act}
local exported=false
function Trip.save() exported=true end
function Trip.stage(record)
 record.stock={day=3,seed=72317,taken=0,opened=0,locks=48}
 record.town.day=3
 record.town.claimed=table.create(9,true)
 record.town.regions=1
 record.town.market=true
 record.town.frame=true
end
function Trip.read(s,root)
 local row=base.read(s,root)
 if row then
  row.exported=exported
  row.y=root.Position.Y
  row.full=s.town.claimed[9] and s.town.claimed[8]
  row.floor=workspace:Raycast(root.Position,Vector3.new(0,-8,0))~=nil
 end
 return row
end
function Trip.exercise(signal,reports,leader,await,all)
 local party={}
 for pl in reports do table.insert(party,pl) end
 assert(#party==4)
 signal:FireClient(leader,"Export",{})
 await("Fresh export",8,function() return reports[leader].opening.exported end)
 task.wait(.4)
 signal:FireClient(leader,"Stage",{})
 all("Nine claims imported",12,function(r) return r.day==3 and r.opening.full end)
 local function route(ids,label)
  for i,pl in party do signal:FireClient(pl,"Travel",{id=ids[i]}) end
  local function check()
   for i,pl in party do
    local p=reports[pl].opening
    local l=locations[ids[i]]
    if not p or not p.floor or math.abs(p.y-4)>4 or (p.x-l.x)^2+(p.z-l.z-(if ids[i]==1 then 36 else 3))^2>24^2 then return false end
   end
   return true
  end
  await(label,10,check)
  task.wait(1)
  assert(check(),"Unstable arrival "..label)
  table.insert(Trip.log,{event=label,sites=ids})
 end
 task.wait(1)
 route({2,3,4,5},"First split")
 for _,pl in party do signal:FireClient(pl,"Travel",{id=1}) end
 task.wait(1)
 for i,pl in party do assert(not reports[pl].home,"Travel cooldown ignored") end
 task.wait(14)
 route({6,7,8,9},"Second split")
 task.wait(15)
 route({1,1,1,1},"Routes restored")
end
return Trip
