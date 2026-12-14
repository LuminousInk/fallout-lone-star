-- Disposable QA client check. Run on the sign-on screen in a new, single-player
-- LoneStarQA Studio test. It replaces the running session using staged FLS2 codes.
assert(game.PlaceId==0,"Local QA copies only")
assert(game:GetService("RunService"):IsStudio() and #game.Players:GetPlayers()==1)
local player=game.Players.LocalPlayer
local gui=player.PlayerGui:WaitForChild("Roundhouse")
local radio=gui:WaitForChild("Bullhorn")
local rs=game.ReplicatedStorage
local stream=require(rs.Shared.StateStream)
local http=game.HttpService
local bus=rs.Dispatch
local log,cursor={},{}
local state,save,received,notice
local nextSync=0
local function sync()
 if os.clock()>=nextSync then nextSync=os.clock()+1 bus:FireServer("Sync",{}) end
end
bus.OnClientEvent:Connect(function(kind,data)
 if kind=="State" then
  local decoded=stream.decode(cursor,data)
  if decoded then state=decoded else sync() end
 elseif kind=="SaveCode" then save=data
 elseif kind=="Bullhorn" then received=os.clock()
 elseif kind=="Notice" then notice=data end
end)
local function waitFor(stage,check)
 local endAt=os.clock()+7
 repeat task.wait(.04) until check() or os.clock()>endAt
 assert(check(),stage.." timed out. "..tostring(notice))
end
waitFor("sync",function() if not state then sync() end return state~=nil end)
assert(not state.deployed and state.town.day==1)
bus:FireServer("Deploy",{id=3,name="Sundown",difficulty=1,flagBase=3,flagInk=2,flagMark=1})
waitFor("deploy",function() return state.deployed end)
task.wait(.35)
bus:FireServer("Export",{})
waitFor("export",function() return save~=nil end)
task.wait(.4)
local function stage(day,x,z,read)
 local record=http:JSONDecode(save:sub(15))
 local t=record.town
 t.day=day t.dropX=128+x t.dropZ=128+z
 t.orders=read==true t.readDay=if read then day else 0
 record.stock=nil
 if day==50 then
  record.preparation=nil t.phase=3
  record.raid={pending={"Warboss"},live={},wait=.58,crew=1,defeated=false,seconds=45}
 end
 local raw=http:JSONEncode(record)
 local a,b=1,0
 for i=1,#raw do a=(a+raw:byte(i))%65521 b=(b+a)%65521 end
 bus:FireServer("Import",{code="FLS2-"..string.format("%04x%04x",b,a).."-"..raw})
 waitFor("import "..day,function() return state.town.day==day and state.town.dropX==128+x and state.town.orders==(read==true) end)
 task.wait(.35)
end
local function sample()
 local pack=workspace.Interactives:FindFirstChild("Bullhorn's pack")
 local other=workspace.Interactives:FindFirstChild("Inez")
 local t=state.town
 local tagged=pack and pack.Signal.Enabled or false
 local match=pack and math.abs(pack.Position.X-t.dropX+128)<.1 and math.abs(pack.Position.Z-t.dropZ+128)<.1
 local pass=(if t.day>50 then match and tagged~=t.orders else not pack) and ((other~=nil)==t.orders) and (radio.Visible==(t.day==50))
 table.insert(log,{day=t.day,read=t.orders,radio=radio.Visible,pack=pack~=nil,tag=tagged,x=pack and pack.Position.X,z=pack and pack.Position.Z,expectedX=t.dropX-128,expectedZ=t.dropZ-128,inez=other~=nil,ok=pass==true})
end
stage(49,5,24)
sample()
stage(50,5,24)
waitFor("broadcast",function() return received and radio.Visible end)
local latency=math.round((os.clock()-received)*1000)
sample()
stage(51,15,45)
sample()
stage(52,-27,35)
sample()
stage(53,19,40,true)
sample()
stage(54,-32,24)
sample()
stage(49,5,24)
sample()
local ok=true
for _,sample in log do if not sample.ok then ok=false end end
return http:JSONEncode({ok=ok,fixture="Studio QA, seven staged saves, day 50 entry radio",log=log,firstVisibleWithinMs=latency})
