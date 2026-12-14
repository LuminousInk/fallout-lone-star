-- One unpublished solo session. All movement uses Travel. A day and
-- ownership fixture is loaded at home before each outbound leg.
local rs=game:GetService("ReplicatedStorage")
local player=game.Players.LocalPlayer
local remote=rs:WaitForChild("Dispatch")
local C=require(rs.Shared.Catalog)
local R=require(rs.Shared.Rules)
local stream=require(rs.Shared.StateStream)
local http=game:GetService("HttpService")
local chart=require(player.PlayerScripts.Game.RailChart)
local state,code
local cursor={}
local data={stops={},checks={}}
local function check(test,label)
 assert(test,label)
 table.insert(data.checks,label)
end
local function waitFor(label,fn,secs)
 local untilTime=os.clock()+(secs or 4)
 repeat task.wait(.09) until fn() or os.clock()>untilTime
 check(fn(),label)
end
remote.OnClientEvent:Connect(function(k,d)
 if k=="State" then
  local decoded=stream.decode(cursor,d)
  if decoded then state=decoded end
 elseif k=="SaveCode" then code=d end
end)
local function send(action,args)
 task.wait(.27)
 remote:FireServer(action,args or {})
end
local function pos() return player.Character.HumanoidRootPart.Position end
local function here(i)
 local loc=C.locations[i]
 local at=pos()
 return (at.X-loc.x)^2+(at.Z-loc.z-(if i==1 then 36 else 3))^2<15^2
end
local function panel(i)
 local root=Instance.new("Frame")
 root.Size=UDim2.fromOffset(896,428)
 local update=chart.draw(root,state,{pos=pos,tracked=function() return i end})
 return root,function()
  update(state)
  return root:FindFirstChild("Travel",true).Text
 end
end
local function load(i)
 local record=http:JSONDecode(code:sub(15))
 local t=record.town
 t.day=6+i t.awake=true t.claimed=table.create(#C.locations,true) t.frame=true t.market=true
 if i~=9 then
  t.faction=6 t.pledgeDay=3 t.allies=32 t.sponsored=32 t.pactDays[6]=3
 end
 record.stock=nil record.preparation=nil
 local raw=http:JSONEncode(record)
 local a,b=1,0
 for j=1,#raw do a=(a+raw:byte(j))%65521 b=(b+a)%65521 end
 send("Import",{code="FLS2-"..string.format("%04x%04x",b,a).."-"..raw})
 waitFor("Stage "..i,function() return state.town.day==6+i and state.travelWait==0 and here(1) end)
end
local function visit(i)
 load(i)
 local root,caption=panel(i)
 check(caption()==C.copy.TravelOpen,"Open "..i)
 local pin=assert(root:FindFirstChild("ExchangePin",true),"Missing phone pin")
 local goal=R.phone(state.town.day)
 check(pin.Visible and math.abs(pin.Position.X.Offset+4-(283+goal.x*.696))<=.51
  and math.abs(pin.Position.Y.Offset+4-(214+goal.z*.471))<=.51,"Phone projection "..goal.id)
 send("Travel",{id=i})
 waitFor("Arrive "..i,function() return state.travelWait>0 and here(i) end)
 local first=state.travelWait
 local interval=if i==9 then 15 else 8
 check(first<=interval and first>=interval-2 and caption()==C.copy.TravelWait:format(state.travelWait),"Clock "..i)
 local at=pos()
 local row={stop=i,name=C.locations[i].name,phone=goal.id,x=math.round(at.X),z=math.round(at.Z),shown=caption(),seconds=first}
 table.insert(data.stops,row)
 send("Travel",{id=1})
 task.wait(.42)
 check(here(i) and state.travelWait>0,"No instant return "..i)
 if i==2 or i==9 then
  waitFor("Wait ends "..i,function() return state.travelWait==0 end,interval+2)
  check(caption()==C.copy.TravelOpen,"Reopens without reselecting "..i)
  send("Travel",{id=1})
  waitFor("Home "..i,function() return here(1) and state.travelWait>0 end)
  row.returned=true
 end
 root:Destroy()
end
send("Sync")
waitFor("Solo registration",function() return state and state.leader and not state.deployed end)
send("Deploy",{id=3,name="Mesquite",difficulty=2,flagBase=4,flagInk=5,flagMark=8})
waitFor("Day one",function() return state and state.deployed and here(1) end)
local locked,caption=panel(2)
check(caption()==C.copy.TravelClosed,"Unclaimed stop")
locked:Destroy()
send("Export")
waitFor("Original save",function() return code~=nil end)
local bridge=Instance.new("BindableFunction")
bridge.Name="Timetable"
bridge.Parent=player.PlayerScripts
bridge.OnInvoke=function(a,b)
 for i=a,b do visit(i) end
 data.ok=#data.stops==8
 return http:JSONEncode(data)
end
return "Ready"
