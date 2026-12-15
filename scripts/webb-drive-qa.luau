-- Isolated Studio place only. Use the production controller and both seats.
local studio = game:GetService("StudioTestService")
local input = game.StarterPlayer.StarterPlayerScripts.Cab.Input
local original = input.Source
input.Source = [==[
local p=game.Players.LocalPlayer
local steer=game.ReplicatedStorage:WaitForChild("CabInput")
local site=game:GetService("HttpService"):JSONDecode(game.ReplicatedStorage:WaitForChild("CountySurvey").Value).districts[4]
local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Include
params.FilterDescendantsInstances={workspace.Terrain}
local ack=game.ReplicatedStorage:WaitForChild("WebbTest")
game:GetService("ProximityPromptService").Enabled=false
local sent=false
local gui=p:WaitForChild("PlayerGui")
game:GetService("RunService"):BindToRenderStep("FieldTest",Enum.RenderPriority.Camera.Value+10,function()
 local cf=p:GetAttribute("Camera")
 if not cf then return end
 local camera=workspace.CurrentCamera
 camera.CameraType=Enum.CameraType.Scriptable
 camera.CFrame=cf
 camera.Focus=cf*CFrame.new(0,0,-60)
 for _,v in gui:GetChildren() do if v:IsA("ScreenGui") then v.Enabled=false end end
end)
while task.wait(.06) do
 if p:GetAttribute("Camera") and not sent then
  local ready=true
  for x=-1363,-1123,24 do
   if not workspace:Raycast(Vector3.new(site.x+x,300,site.z-130),Vector3.new(0,-410,0),params) then ready=false break end
  end
  if ready then ack:FireServer() sent=true end
 end
 local char=p.Character
 local h=char and char:FindFirstChildOfClass("Humanoid")
 if h and h.SeatPart and h.SeatPart:IsA("VehicleSeat") then
  steer:FireServer(p:GetAttribute("Throttle") or 0,0)
 end
end
]==]
local ack = Instance.new("RemoteEvent")
ack.Name = "WebbTest"
ack.Parent = game.ReplicatedStorage
local probe = Instance.new("Script")
probe.Source = [==[
local loaded={}
game.ReplicatedStorage.WebbTest.OnServerEvent:Connect(function(p) loaded[p]=true end)
local ok,result=pcall(function()
 local root=workspace:WaitForChild("Strawn",70)
 local players=game.Players
 local function waitFor(f,t,msg)
  local limit=os.clock()+t
  repeat task.wait(.15) until f() or os.clock()>limit
  assert(f(),msg)
 end
 waitFor(function()
  local crew=players:GetPlayers()
  return root:GetAttribute("Ready") and #crew==2 and crew[1].Character and crew[2].Character
 end,95,"startup")
 local crew=players:GetPlayers()
 local site=game:GetService("HttpService"):JSONDecode(game.ReplicatedStorage.CountySurvey.Value).districts[4]
 local V=Vector3.new
 local g=require(game.ServerScriptService.Strawn.Ground)
 local function at(x,z,h) return g.required(site.x+x,site.z+z)+V(0,h,0) end
 local function shot(id,eye,aim)
  for _,p in crew do p:SetAttribute("Camera",CFrame.lookAt(eye,aim)) end
  print("WEBB_VIEW",id)
 end
 for i,p in crew do
  p.Character.PrimaryPart.Anchored=true
  p.Character:PivotTo(CFrame.new(site.x-1330+i*6,110,site.z-130))
 end
 local field
 waitFor(function()
  for _,m in root:GetChildren() do if m:GetAttribute("District")==site.key then field=m return true end end
 end,60,"field missing")
 shot("Runway",at(-1377,-145,8),at(-1123,-130,4))
 waitFor(function() return loaded[crew[1]] and loaded[crew[2]] end,22,"west threshold terrain")
 task.wait(6)
 local slab=field["Alert floor"]
 local deck=slab.Position.Y+slab.Size.Y/2
 local origin=V(site.x,deck,site.z)
 local truck=g.put(root,"Pickup",site.x-82,site.z-65,180,.88,"solid")
 require(game.ServerScriptService.Strawn.Cab)(truck,g,.88,180)
 local seats={truck.Passenger,truck.Cab}
 for i,p in crew do
  p.Character:PivotTo(seats[i].CFrame*CFrame.new(0,3,0))
  p:RequestStreamAroundAsync(seats[i].Position,5)
  p.Character.PrimaryPart.Anchored=false
  seats[i]:Sit(p.Character.Humanoid)
  task.wait(.25)
 end
 waitFor(function() return seats[1].Occupant and seats[2].Occupant end,6,"boarding")
 assert(field:FindFirstChild("Runway sign",true),"Missing signal")
 shot("Field",at(-64,-42,10),at(-20,-25,15))
 task.wait(7)
 shot("Approach",origin+V(-104,9,-58),origin+V(-77,8,27))
 local function drive(goal,gas)
  crew[2]:SetAttribute("Throttle",gas)
  local limit=os.clock()+28
  local last=os.clock()
  local lastZ=truck:GetPivot().Z
  repeat
   task.wait(.1)
   local pos=truck:GetPivot().Position-origin
   assert(seats[1].Occupant and seats[2].Occupant,"lost seat")
   if math.abs(truck:GetPivot().Z-lastZ)>1 then last=os.clock() lastZ=truck:GetPivot().Z end
   assert(os.clock()<limit and os.clock()-last<4,tostring(pos).." obstacle "..tostring(truck:GetAttribute("Obstacle")))
   if pos.Z>27 then assert(math.abs(pos.Y)<.45,"floor gap "..pos.Y) end
  until ((truck:GetPivot().Z-site.z)-goal)*gas>=0
  crew[2]:SetAttribute("Throttle",0)
  task.wait(1.5)
  print("WEBB_DRIVE",truck:GetPivot().Position-origin)
 end
 drive(59,.23)
 shot("Inside",origin+V(-61,8,84),origin+V(-93,5,52))
 task.wait(7)
 drive(-46,-.23)
 return "Both clients loaded west runway. Two occupants drove pickup in and reversed out."
end)
game:GetService("StudioTestService"):EndTest(game:GetService("HttpService"):JSONEncode({ok=ok,result=tostring(result)}))
]==]
probe.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "WebbDrive")
end)
probe:Destroy()
ack:Destroy()
input.Source = original
assert(ok, tostring(result))
print("WEBB_QA", result)
