-- Isolated Studio test only. Drive with normal input remotes and production vehicle physics.
local test = game:GetService("StudioTestService")
local input = game.StarterPlayer.StarterPlayerScripts.Cab.Input
local original = input.Source
input.Source = [==[
local player=game.Players.LocalPlayer
local steer=game.ReplicatedStorage:WaitForChild("CabInput")
local data=game:GetService("HttpService"):JSONDecode(game.ReplicatedStorage:WaitForChild("CountySurvey").Value)
local route=require(script.Parent.Route)
local target=data.districts[5]
while task.wait(.06) do
 local char=player.Character
 local h=char and char:FindFirstChildOfClass("Humanoid")
 local seat=h and h.SeatPart
 if not seat or not seat:IsA("VehicleSeat") then continue end
 local pivot=seat.CFrame
 local p=pivot.Position
 local to=route.next(data,p,target) or target
 local v=pivot:VectorToObjectSpace(Vector3.new(to.x-p.X,0,to.z-p.Z))
 local angle=math.atan2(v.X,-v.Z)
 local gas=if math.abs(angle)>.38 then .46 else 1
 if p.Z<190 and p.X<100 then gas=.62 end
 if (Vector3.new(target.x,p.Y,target.z)-p).Magnitude<47 then gas=0 end
 steer:FireServer(gas,math.clamp(angle*1.5,-1,1))
end
]==]
local probe = Instance.new("Script")
probe.Name = "RoadTrip"
probe.Source = [==[
local test=game:GetService("StudioTestService")
local players=game:GetService("Players")
local ok,report=pcall(function()
 local root=workspace:WaitForChild("Strawn",40)
 local deadline=os.clock()+95
 repeat task.wait(.25) until os.clock()>deadline or root:GetAttribute("Ready") and #players:GetPlayers()==2 and players:GetPlayers()[2].Character
 local buggy=root.roundhouse.Buggy
 local crew=players:GetPlayers()
 local seats={buggy.Passenger,buggy.Cab}
 for i,seat in seats do
  local p=crew[i]
  local char=p.Character or p.CharacterAdded:Wait()
  p:RequestStreamAroundAsync(seat.Position,5)
  char:PivotTo(seat.CFrame*CFrame.new(0,3,0))
  seat:Sit(char:WaitForChild("Humanoid"))
  task.wait(.18)
 end
 local last=buggy:GetPivot().Position
 local timer=os.clock()
 local start=timer
 local reached=false
 local mile=-99
 repeat
  task.wait(.5)
  local p=buggy:GetPivot().Position
  if not seats[1].Occupant or not seats[2].Occupant then error("Seat lost "..tostring(p)) end
  if (p-last).Magnitude>4 then timer=os.clock() last=p end
  if p.X>mile then print("DRIVE_PROGRESS",p) mile+=500 end
  if (p-Vector3.new(1620,p.Y,1440)).Magnitude<45 then reached=true end
  if reached and (p-Vector3.new(3960,p.Y,1980)).Magnitude<53 then return "Strawn through I20 to Perdido, crew 2, seconds "..math.floor(os.clock()-start) end
  if os.clock()-timer>13 then
   local params=OverlapParams.new()
   params.RespectCanCollide=true
   params.FilterType=Enum.RaycastFilterType.Exclude
   params.FilterDescendantsInstances={buggy,crew[1].Character,crew[2].Character}
   local ob={}
   for _,part in workspace:GetPartBoundsInBox(buggy:GetPivot()*CFrame.new(0,3.3,-1),Vector3.new(10,4,18),params) do table.insert(ob,part:GetFullName()) end
   error("Stopped at "..tostring(p).." "..tostring(buggy:GetAttribute("Obstacle")).." "..tostring(buggy:GetPivot().LookVector).." near "..table.concat(ob,","))
  end
 until os.clock()-start>240
 error("Trip timeout at "..tostring(last))
end)
test:EndTest(game:GetService("HttpService"):JSONEncode({ok=ok,report=tostring(report)}))
]==]
probe.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return test:ExecuteMultiplayerTestAsync(2, "RoadTrip")
end)
probe:Destroy()
input.Source = original
assert(ok, tostring(result))
print("ROAD_QA", result)
