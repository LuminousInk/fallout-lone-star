-- Isolated Studio test only. Drive with normal input remotes and production vehicle physics.
-- To opt into the two-way run, execute workspace:SetAttribute("DriveEastReturn",true)
-- once in the Studio edit command bar immediately before running this script.
-- The setting is consumed here. The default remains the regular south buggy.
-- RefineryTurnOnly stages both players on the last straight in a disposable Studio copy.
local short = workspace:GetAttribute("RefineryTurnOnly") == true
if short then
	workspace:SetAttribute("RefineryTurnOnly", nil)
end
local east = short or workspace:GetAttribute("DriveEastReturn") == true
if east then
	workspace:SetAttribute("DriveEastReturn", nil)
end
local setup = "local short=" .. tostring(short) .. "\nlocal east=" .. tostring(east) .. "\n"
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
   -- The refinery approach now runs east. Swing left inside the gap
   -- between the road and the parked pickup, clear of the southern fence.
   local back=assert(route.next(data,p,target),"Missing return road at Perdido")
   local exit=Vector3.new(back.x-p.X,0,back.z-p.Z).Unit
   if pivot.LookVector:Dot(exit)<.91 then
    steer:FireServer(.2,-1)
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
 local data=game:GetService("HttpService"):JSONDecode(game.ReplicatedStorage:WaitForChild("CountySurvey",10).Value)
 local loop,oil=data.districts[8],data.districts[5]
 local buggy=root.roundhouse.Buggy
 if east then
  -- Give the test its own vehicle. Moving the southern buggy would retain
  -- the original server-side yaw and bypass the normal spawn path.
  local modules=game:GetService("ServerScriptService").Strawn
  local ground=require(modules.Ground)
  if short then
   for _,p in players:GetPlayers() do p.Character:PivotTo(CFrame.new(oil.x-325,ground.required(oil.x,oil.z).Y+10,oil.z+29)) end
 local untilTime=os.clock()+40
 local loaded=false
 repeat task.wait(.25) for _,child in root:GetChildren() do if child:GetAttribute("District")=="perdido" then loaded=true end end until loaded or os.clock()>untilTime
 assert(loaded,"Missing refinery")
   end
  local x,z,yaw=118,0,-90
  if short then x,z,yaw=oil.x-310,oil.z+27,-85 end
  buggy=ground.put(root,"Buggy",x,z,yaw,.87,"solid")
  require(modules.Cab)(buggy,ground,.87,yaw)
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
 local reached=short
 local outbound,returning,gate=short,false,false
 local duration=if east then 460 else 240
 local mile=-99
 repeat
  task.wait(.5)
  local p=buggy:GetPivot().Position
  if not seats[1].Occupant or not seats[2].Occupant then error("Seat lost "..tostring(p)) end
  if (p-last).Magnitude>4 then timer=os.clock() last=p end
  if p.X>mile then print("DRIVE_PROGRESS",p) mile+=500 end
  if (p-Vector3.new(loop.x,p.Y,loop.z)).Magnitude<45 then reached=true end
  if east and math.abs(p.X-405)<45 and math.abs(p.Z)<35 then
   if returning then gate=true else outbound=true end
  end
  if reached and not returning and (p-Vector3.new(oil.x,p.Y,oil.z)).Magnitude<53 then
   if not east then return "Strawn through I20 to Perdido, crew 2, seconds "..math.floor(os.clock()-start) end
   assert(outbound,"Missed east road on outbound leg")
   print("DRIVE_TURNAROUND",p)
   returning=true
   reached=false
   seats[2]:SetAttribute("ReturnRoad",true)
  end
  if short and returning and p.X<oil.x-310 then return "Perdido final 310 studs and return, crew 2" end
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
