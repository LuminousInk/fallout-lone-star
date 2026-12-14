--!nonstrict
-- Resident presentation only. A blocked footpath must never invalidate a
-- crew assignment. Search the flat yard on layout changes, never per frame.
local Route={}
local V=Vector3.new
local dirs={V(2,0,0),V(0,0,2),V(-2,0,0),V(0,0,-2)}
-- Keep off-duty residents to the west. The east apron is the only clear
-- approach to the feeder controls and needs room for a player to work.
local rest={V(-10,0,7),V(-13,0,11),V(-9,0,14),V(-12,0,18),V(-7,0,21),V(-4,0,12),V(-4,0,18),V(-3,0,23)}
-- A stable slot has a distinct body and outfit, including after a restore.
Route.figures={"Worker","Grower","Joiner","Weaver","Surveyor","Courier","Mason","Saddler"}
Route.visible=#rest
-- Two approaches per walker. Fall back to the reserved apron when a
-- player has closed the southern lane with lots or moved freight.
function Route.entry(R,rows,lots,index,goal)
 local lane=({-3.5,3.5,0})[index] or 0
 local back=if index==3 then 4 else 0
 for _,z in {53,37,23} do
  local at=V(lane,0,z+back)
  if R.clear(rows,lots,at.X,at.Z,2,2) and not R.yardObstacle(at.X,at.Z,2,2) and Route.plan(R,rows,lots,at,goal) then
   return at
  end
 end
 return goal
end
function Route.home(seed)
 return rest[seed-9]
end
function Route.idle(seed,now)
 local phase=math.floor(now/7)+seed
 return Route.home(seed)+V(math.sin(phase*2)*1.23,0,math.cos(phase)*1.54)
end
function Route.plan(R,rows,lots,start,goal)
 local function free(a,b)
  local x,z=(a.X+b.X)*.5,(a.Z+b.Z)*.5
  local w,d=math.abs(a.X-b.X)+1.86,math.abs(a.Z-b.Z)+1.86
  return not R.yardObstacle(x,z,w,d) and R.clear(rows,lots,x,z,w,d)
 end
 if not free(goal,goal) then return nil end
 local function direct(a)
  if free(a,goal) then return {goal} end
  local first=V(a.X,0,goal.Z)
  if free(a,first) and free(first,goal) then return {first,goal} end
  local other=V(goal.X,0,a.Z)
  if free(a,other) and free(other,goal) then return {other,goal} end
 end
 local simple=direct(start)
 if simple then return simple end
 local pending={{at=start,cost=0,score=0}}
 local visited={[0]=true}
 for _=1,320 do
  local node=table.remove(pending)
  if not node then break end
  local pos=node.at
  if (goal-pos).Magnitude<5 then
   local path=direct(pos)
   if path then
    local previous
    while node.parent do
     local dir=node.at-node.parent.at
     if not previous or (dir-previous).Magnitude>.01 then table.insert(path,1,node.at) end
     previous=dir
     node=node.parent
    end
    return path
   end
  end
  for _,dir in dirs do
   local nextPos=pos+dir
   local step=nextPos-start
   local key=math.round(step.X)*1024+math.round(step.Z)
   if not visited[key] and free(pos,nextPos) then
    local h=goal-nextPos
    local cost=node.cost+2
    local score=cost+1.25*(math.abs(h.X)+math.abs(h.Z))
    local low,high=1,#pending+1
    while low<high do
     local mid=math.floor((low+high)*.5)
     if pending[mid].score>=score then low=mid+1 else high=mid end
    end
    table.insert(pending,low,{at=nextPos,parent=node,cost=cost,score=score})
    visited[key]=true
   end
  end
 end
 return nil
end
return Route
