-- Run against a disposable Studio place. No vehicle transforms after seating.
local test = game:GetService("StudioTestService")
local input = game.StarterPlayer.StarterPlayerScripts.Cab.Input
local original = input.Source
input.Source = [==[
local player=game.Players.LocalPlayer
local steer=game.ReplicatedStorage:WaitForChild("CabInput")
local site=game:GetService("HttpService"):JSONDecode(game.ReplicatedStorage:WaitForChild("CountySurvey").Value).districts[8]
local arc=60*math.pi
while task.wait(.06) do
 local char=player.Character
 local h=char and char:FindFirstChildOfClass("Humanoid")
 local seat=h and h.SeatPart
 if not seat or not seat:IsA("VehicleSeat") then continue end
 local pivot=seat.CFrame
 local x,z=pivot.X-site.x,pivot.Z-site.z
 local t
 if x>=154 then t=math.atan2(x-154,132-z)*60
 elseif z<132 then t=x-154
 else t=arc+154-x end
 local a=t+16
 local u,v
 if a<0 then u,v=154+a,72
 elseif a<arc then u,v=154+60*math.sin(a/60),132-60*math.cos(a/60)
 else u,v=154-(a-arc),192 end
 local aim=pivot:VectorToObjectSpace(Vector3.new(u-x,0,v-z))
 local gas=if t>arc+151 then 0 elseif t< -48 then .65 else .42
 steer:FireServer(gas,math.clamp(math.atan2(aim.X,-aim.Z)*2.6,-1,1))
end
]==]
local probe = Instance.new("Script")
probe.Name = "RampSurvey"
probe.Source = [==[
local players=game.Players
local http=game:GetService("HttpService")
local ok,report=pcall(function()
 local root=assert(workspace:WaitForChild("Strawn",60),"Missing Strawn")
 local deadline=os.clock()+95
 repeat task.wait(.25) until os.clock()>deadline or root:GetAttribute("Ready") and #players:GetPlayers()==2 and players:GetPlayers()[2].Character
 local site=http:JSONDecode(game.ReplicatedStorage:WaitForChild("CountySurvey",10).Value).districts[8]
 local modules=game.ServerScriptService.Strawn
 local g=require(modules.Ground)
 local crew=players:GetPlayers()
 assert(#crew==2,"Need two players")
 for i,p in crew do
  local char=p.Character or p.CharacterAdded:Wait()
  char:PivotTo(CFrame.new(g.required(site.x-40+i*8,site.z)+Vector3.new(0,5,0)))
 end
 assert(root:WaitForChild("TrackDeck",60),"Loop missing")
 local buggy=g.put(root,"Buggy",site.x-229,site.z+72,-90,.87,"solid")
 require(modules.Cab)(buggy,g,.87,-90)
 local seats={buggy.Passenger,buggy.Cab}
 for i,seat in seats do
  local p=crew[i]
  p:RequestStreamAroundAsync(seat.Position,5)
  p.Character:PivotTo(seat.CFrame*CFrame.new(0,3,0))
  seat:Sit(p.Character:WaitForChild("Humanoid"))
  task.wait(.25)
 end
 local scrap=root:GetAttribute("scrap")
 local start=os.clock()
 local moved=start
 local last=buggy:GetPivot().Position
 local stages={{-46,72,16},{112,72,15},{214,132,10},{146,192,8},{8,192,-2}}
 local nextGate=1
 repeat
  task.wait(.13)
  local p=buggy:GetPivot().Position
  local x,z=p.X-site.x,p.Z-site.z
  local lift=p.Y-g.required(p.X,p.Z).Y
  local info=string.format("gate %d local %.1f %.1f height %.1f lift %.1f obstacle %s",nextGate,x,z,p.Y,lift,tostring(buggy:GetAttribute("Obstacle")))
  assert(seats[1].Occupant and seats[2].Occupant,"Seat lost "..info)
  if (p-last).Magnitude>2 then moved=os.clock() last=p end
  assert(os.clock()-moved<7,"Stopped "..info)
  local gate=stages[nextGate]
  local radius=if nextGate==5 then 8 else 13
  if (x-gate[1])^2+(z-gate[2])^2<radius^2 then
   print("RAMP_PROGRESS",info)
   assert(lift>gate[3],"Under deck "..info)
   if nextGate==5 then
    assert(math.abs(lift)<1.75,"Missed terrain exit "..info)
    assert(root:GetAttribute("LastExitBest"),"Timing gates missed")
    assert(root:GetAttribute("scrap")==scrap+5,"Missing crew reward")
    return "Two players climbed I-20, rounded deck, returned to ground, +5 scrap, time "..root:GetAttribute("LastExitBest")
   end
   nextGate+=1
  end
 until os.clock()-start>82
 error("Timeout on gate "..nextGate)
end)
game:GetService("StudioTestService"):EndTest(http:JSONEncode({ok=ok,result=tostring(report)}))
]==]
probe.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return test:ExecuteMultiplayerTestAsync(2, "I20")
end)
probe:Destroy()
input.Source = original
assert(ok, tostring(result))
print("RAMP_QA", result)
