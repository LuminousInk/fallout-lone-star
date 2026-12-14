-- A four-client walking and archive survey in the unpublished QA copy.
-- Start from one pre-cleared campaign. No mid-route position overrides.
local base=require(script.Parent.Opening)
local C=require(game:GetService("ReplicatedStorage").Shared.Catalog)
local group = 1
local Trip={log={},act=base.act}
local exports=0
function Trip.save()
 exports+=1
end
function Trip.stage(record)
 local t=record.town
 t.day=8 t.claimed=table.create(9,true) t.frame=true t.market=true
 t.faction=4 t.pledgeDay=7 t.allies=8 t.sponsored=8 t.pactDays[4]=7
 -- The route check has no crates or active raiders. It isolates permanent
 -- collisions from temporary obstacles and enemy pathing.
 local opened=0
 for i=2,9 do opened+=2^(7+(i-2)*3) end
 record.stock={seed=72317,day=8,taken=2^30-15,opened=opened,locks=48}
 for _,p in record.people do p.stats[6]=10 p.perks[8]=true end
end
function Trip.read(s,root)
 local row=base.read(s,root)
 if not row then return end
 row.y=math.round(root.Position.Y*10)/10
 row.folio=s.town.folio row.exports=exports
 return row
end
local routes={
 [2]={{0,55},{-88,55},{-163,55},{-165,-21},{-188,-51},{-188,-79},{-192,-96}},
 [3]={{0,55},{89,55},{163,55},{161,-18},{151,-113},{153,-176}},
 [4]={{0,55},{-85,55},{-170,55},{-239,90},{-302,125}},
 [5]={{0,55},{84,55},{116,57},{165,78},{218,115}},
 [6]={{0,55},{-90,55},{-164,55},{-164,-29},{-156,-104},{-135,-174},{-99,-252},{-98,-296}},
 [7]={{0,55},{3,123},{17,208},{38,279},{40,311},{40,330},{40,356},{40,379}},
 [8]={{0,55},{95,55},{97,73},{96,82}},
 [9]={{0,55},{-88,55},{-165,55},{-165,-14},{-156,-106},{-171,-162},{-218,-213},{-277,-257}},
}
local groups={{2,3,4,7},{5,6,8,9}}
function Trip.exercise(signal,reports,leader,await,all)
 local party=game:GetService("Players"):GetPlayers()
 assert(#party==4,"Survey needs four walkers")
 local id,goal,count={},0,0
 for slot,pl in party do
  local k=groups[group][slot]
  id[pl]=k
  if k<=7 then goal+=2^(k-2) count+=1 end
 end
 local function log(event)
  local rows={}
  for _,pl in party do
   local state=table.clone(reports[pl].opening)
   state.id=id[pl] state.site=C.locations[state.id].name
   table.insert(rows,state)
  end
  table.insert(Trip.log,{event=event,travelers=rows})
 end
 local function host(action)
  task.wait(.33)
  signal:FireClient(leader,action,{})
 end
 local function move(pl,label,path)
  signal:FireClient(pl,"Opening",{walk=path,label=label})
 end
 host("Export")
 await("Save original yard",5,function() return reports[leader].opening.exports==1 end)
 host("Stage")
 all("Four travelers with a shared map and no guards",9,function(r)
  return r.day==8 and r.loop and r.market and r.speed>21 and r.papers==0 and r.loopGuards==0
 end)
 for _,pl in party do move(pl,"Out",routes[id[pl]]) end
 all("All four reach their own districts on foot",43,function(r,pl)
  local a,k=r.opening,id[pl]
  local l=C.locations[k]
  return a.at=="Out" and (a.x-l.x)^2+(a.z-(if k==7 then 379 else l.z))^2<100 and (k~=7 or a.y< -8)
 end)
 log("Outward")
 for slot,pl in party do
  local back={}
  local stops=routes[id[pl]]
  for i=#stops-1,2,-1 do table.insert(back,stops[i]) end
  -- Keep the four endpoints separate. Stacked avatars can throw a
  -- stationary teammate off the arrival apron as the next one arrives.
  local lane=(slot-2.5)*5
  table.insert(back,{lane,55})
  table.insert(back,{lane,39})
  move(pl,"Home",back)
 end
 all("Four returns to the arrival point on foot",43,function(r)
  local a=r.opening
  return a.at=="Home" and a.x^2+(a.z-36)^2<125 and a.walked>170
 end)
 log("Walked home")
 for _,pl in party do signal:FireClient(pl,"Travel",{id=id[pl]}) end
 all("All four fast travel landings match chart coordinates",7,function(r,pl)
  local l=C.locations[id[pl]]
  local a=r.opening
  return (a.x-l.x)^2+(a.z-l.z-3)^2<9 and a.y>1 and a.y<7
 end)
 log("Open lines")
 for _,pl in party do
  local i=id[pl]
  if i<=7 then
   local l=C.locations[i]
   move(pl,"Reader",if i==7 then {{40,327},{40,356},{40,379}} else {{l.x-5,l.z+4}})
  end
 end
 all("All readers within reach of their district papers",11,function(r,pl)
  return id[pl]>7 or r.opening.at=="Reader"
 end)
 for _,pl in party do
  if id[pl]<=7 then signal:FireClient(pl,"Opening",{prompt=C.locations[id[pl]].name,action=C.copy.ReadPaper}) end
 end
 all("Field records replicate to readers and non-readers",8,function(r)
  return r.papers==count and r.opening.folio==goal
 end)
 log("Archive")
 host("Export")
 await("Save the shared collection",5,function() return reports[leader].opening.exports==2 end)
 host("RejoinRaid")
 all("Everyone back home with the same pages after import",7,function(r)
  return r.home and r.opening.folio==goal and r.papers==count and r.day==8 and r.pacts==8
 end)
 log("Routes restored")
end
return Trip
