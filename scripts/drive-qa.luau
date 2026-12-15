-- Isolated Studio test only. Drive with normal input remotes and production vehicle physics.
-- To opt into the two-way run, execute workspace:SetAttribute("DriveEastReturn",true)
-- once in the Studio edit command bar immediately before running this script.
-- The setting is consumed here. The default remains the regular south buggy.
local east = workspace:GetAttribute("DriveEastReturn") == true
if east then
	workspace:SetAttribute("DriveEastReturn", nil)
end
local setup = "local east=" .. tostring(east) .. "\n"
local test = game:GetService("StudioTestService")
local input = game.StarterPlayer.StarterPlayerScripts.Cab.Input
local original = input.Source
input.Source = setup
	.. [==[
local player=game.Players.LocalPlayer
local steer=game.ReplicatedStorage:WaitForChild("CabInput")
local data=game:GetService("HttpService"):JSONDecode(game.ReplicatedStorage:WaitForChild("CountySurvey").Value)
local route=require(script.Parent.Route)
local target=data.districts[5]
local returning,turning=false,false
while task.wait(.06) do
 local char=player.Character
 local h=char and char:FindFirstChildOfClass("Humanoid")
 local seat=h and h.SeatPart
 if not seat or not seat:IsA("VehicleSeat") then continue end
 local pivot=seat.CFrame
 local p=pivot.Position
 local distance=(Vector3.new(target.x,p.Y,target.z)-p).Magnitude
 if east then
  if not returning and seat:GetAttribute("ReturnRoad") then
   target=data.districts[1]
   returning,turning=true,true
   distance=(Vector3.new(target.x,p.Y,target.z)-p).Magnitude
  end
  if turning then
   -- Turn toward the clear east shoulder, away from the west pickup.
   if pivot.LookVector.Z>-.89 then
    steer:FireServer(.25,-1)
    continue
   end
   turning=false
  end
 end
 local to=route.next(data,p,target) or target
 local v=pivot:VectorToObjectSpace(Vector3.new(to.x-p.X,0,to.z-p.Z))
 local angle=math.atan2(v.X,-v.Z)
 local gas=if math.abs(angle)>.38 then .46 else 1
 if p.Z<190 and p.X<100 then gas=.62 end
 if east then
  if distance<120 then gas=.45 end
  if distance<(if returning then 115 else 49) then gas=0 end
 elseif distance<47 then gas=0 end
 steer:FireServer(gas,math.clamp(angle*1.5,-1,1))
end
]==]
local probe = Instance.new("Script")
probe.Name = "RoadTrip"
probe.Source = setup
	.. [==[
local test=game:GetService("StudioTestService")
local players=game:GetService("Players")
local ok,report=pcall(function()
 local root=workspace:WaitForChild("Strawn",40)
 local deadline=os.clock()+95
 repeat task.wait(.25) until os.clock()>deadline or root:GetAttribute("Ready") and #players:GetPlayers()==2 and players:GetPlayers()[2].Character
 local buggy=root.roundhouse.Buggy
 if east then
  -- Give the test its own vehicle. Moving the southern buggy would retain
  -- the original server-side yaw and bypass the normal spawn path.
  local modules=game:GetService("ServerScriptService").Strawn
  local ground=require(modules.Ground)
  buggy=ground.put(root,"Buggy",118,0,-90,.87,"solid")
  require(modules.Cab)(buggy,ground,.87,-90)
 end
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
 local outbound,returning,gate=false,false,false
 local duration=if east then 460 else 240
 local mile=-99
 repeat
  task.wait(.5)
  local p=buggy:GetPivot().Position
  if not seats[1].Occupant or not seats[2].Occupant then error("Seat lost "..tostring(p)) end
  if (p-last).Magnitude>4 then timer=os.clock() last=p end
  if p.X>mile then print("DRIVE_PROGRESS",p) mile+=500 end
  if (p-Vector3.new(1620,p.Y,1440)).Magnitude<45 then reached=true end
  if east and math.abs(p.X-405)<45 and math.abs(p.Z)<35 then
   if returning then gate=true else outbound=true end
  end
  if reached and not returning and (p-Vector3.new(3960,p.Y,1980)).Magnitude<53 then
   if not east then return "Strawn through I20 to Perdido, crew 2, seconds "..math.floor(os.clock()-start) end
   assert(outbound,"Missed east road on outbound leg")
   print("DRIVE_TURNAROUND",p)
   returning=true
   reached=false
   seats[2]:SetAttribute("ReturnRoad",true)
  end
  if returning and p.X<130 and math.abs(p.Z)<25 then
   assert(reached and gate,"Missed I-20 or east gate on return")
   return "Strawn east gate to Perdido and back via I20, crew 2, seconds "..math.floor(os.clock()-start)
  end
  if os.clock()-timer>13 then
   local params=OverlapParams.new()
   params.RespectCanCollide=true
   params.FilterType=Enum.RaycastFilterType.Exclude
   params.FilterDescendantsInstances={buggy,crew[1].Character,crew[2].Character}
   local ob={}
   for _,part in workspace:GetPartBoundsInBox(buggy:GetPivot()*CFrame.new(0,3.3,-1),Vector3.new(10,4,18),params) do table.insert(ob,part:GetFullName()) end
   error("Stopped at "..tostring(p).." "..tostring(buggy:GetAttribute("Obstacle")).." "..tostring(buggy:GetPivot().LookVector).." near "..table.concat(ob,","))
  end
 until os.clock()-start>duration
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
