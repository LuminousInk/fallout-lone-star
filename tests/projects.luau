-- Every project is checked against an independent threshold table. This uses
-- the live server's service, grid, dawn and save code, with the same scene
-- doubles as the co-op economy harness.
return function(R,C,s,Saves)
 local types={6,7,8,9,13,14,15,16,17,18}
 local function reset()
  s.t=R.town() s.t.day=8 s.t.pop=2 s.t.firstBand=2 s.t.market=true
  s.t.shed=true s.t.shelterDay=1 s.t.generator=true s.t.claimed[5]=true s.t.powerDay=3
  s.t.maxCore=R.maxCore(s.t) s.t.core=s.t.maxCore s.t.reactorTier=2 s.t.scrap=500
  s.b={} s.models={} s.uid=0
 end
 local function save()
  return Saves.encode({town=s.t,buildings=s.b,people={},freight=true,yardLayout=2})
 end
 local function command(b,mode,expected,tier)
  s.manage("a","Service",{id=b.uid,mode=mode,prior=expected,tier=tier})
 end
 local function dawn()
  s.t.phase=3 s.regrid()
  assert(R.finish(s.t,true,false))
  s.dawn()
 end
 local count=0
 for _,id in types do
  for tier=1,2 do
   for _,kind in {"working","unassigned","disabled","empty","damage","half","isolated","final","win"} do
    reset()
    local b=s.place(id,25,12,0)
    b.tier=tier b.dawns=tier
    local max=R.structureHP(s.t,C.buildings,id,tier)
    b.hp=max
    if kind~="unassigned" then command(b,"Assign") end
    local expected="ShiftFinish"
    if kind=="unassigned" then expected="ShiftWait"
    elseif kind=="disabled" then command(b,"Disable") expected="ShiftOff"
    elseif kind=="empty" then s.t.pop=0 expected="ShiftStaff"
    elseif kind=="damage" then b.hp=math.ceil(max*.5)-1 expected="ShiftHalf"
    elseif kind=="half" then b.hp=math.ceil(max*.5)
    elseif kind=="isolated" then
     b.z=56
     if id~=6 and id~=8 then expected="ShiftLink" end
    elseif kind=="final" or kind=="win" then
     s.t.day=60 s.t.won=kind=="win" expected="ShiftHalt"
    end
    s.regrid()
    local dark=R.night(s.t,s.b,C.buildings,s.grid.tech,s.grid)
    assert(R.workForecast(s.t,dark,b)==expected,tostring(id).." "..kind)
    assert(#dark.worksites==(if expected=="ShiftFinish" then 1 else 0))
    if s.t.day~=60 then
     local old=b.hp
     dawn()
     if expected=="ShiftFinish" then
      local now=R.structureHP(s.t,C.buildings,id,tier+1)
      assert(b.tier==tier+1 and b.hp==math.ceil(old/max*now) and not b.dawns)
      assert((b.assigned==true)==(tier==1))
     else
      assert(b.tier==tier and b.hp==old and b.dawns==tier)
     end
    end
    count+=1
   end
  end
 end

 for _,id in types do
  reset()
  local early=s.place(8,-19,3,0)
  local late=s.place(id,26,12,0)
  local shop=s.place(14,-19,37,0)
  for _,b in {early,late,shop} do command(b,"Assign") end
  -- The order of the save's array cannot replace the lot's persistent ID.
  s.b[1],s.b[2]=s.b[2],s.b[1]
  s.regrid()
  assert(s.grid.plots[shop.uid]=="PlotProgress")
  command(late,"Prioritize",0)
  if id>=14 then
   assert(s.t.priority==0 and s.grid.plots[early.uid]=="PlotStaff")
   s.t.priority=late.uid assert(not save())
   continue
  end
  assert(s.t.priority==late.uid and s.grid.plots[early.uid]=="PlotStaff" and s.grid.plots[late.uid]=="PlotProgress")
  local copy=assert(Saves.decode(assert(save())))
  assert(copy.town.priority==late.uid)
  command(early,"Prioritize",0)
  command(early,"Unpin",late.uid)
  command(early,"Prioritize",nil)
  assert(s.t.priority==late.uid)
  command(late,"Disable")
  assert(s.t.priority==late.uid and s.grid.plots[early.uid]=="PlotProgress")
  command(late,"Enable")
  assert(s.grid.plots[early.uid]=="PlotStaff")
  command(late,"Release")
  assert(s.t.priority==0 and s.grid.plots[early.uid]=="PlotProgress")
  s.t.priority=late.uid assert(not save())
  s.t.priority=999 assert(not save())
  s.t.priority=nil
  assert(assert(Saves.decode(assert(save()))).town.priority==0)
  s.t.priority=0
  command(late,"Assign") command(late,"Prioritize",0)
  command(late,"Upgrade",nil,2)
  assert(late.tier==2 and s.t.priority==late.uid)
  command(late,"Upgrade",nil,3)
  assert(late.tier==3 and s.t.priority==0)
  command(early,"Prioritize",0)
  assert(s.t.priority==early.uid)
  s.damageBuilding(early,early.hp)
  assert(s.t.priority==0 and save())
 end
 print("PASS",count,"plot condition and dawn outcomes, 10 crew priority, release, demolition and migration cases")
end
