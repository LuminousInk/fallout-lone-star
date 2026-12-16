-- Run only in a disposable Studio copy with two clients.
local studio = game:GetService("StudioTestService")
local input = game.StarterPlayer.StarterPlayerScripts.Cab.Input
local original = input.Source
input.Source = [==[
local p=game.Players.LocalPlayer
local site=game:GetService("HttpService"):JSONDecode(game.ReplicatedStorage:WaitForChild("CountySurvey").Value).districts[5]
local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Include
params.FilterDescendantsInstances={workspace.Terrain}
local ack=game.ReplicatedStorage:WaitForChild("PierTest")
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
  local first=-48
  for x=first,first+240,24 do
   if not workspace:Raycast(Vector3.new(site.x+x,300,site.z+(-418)),Vector3.new(0,-410,0),params) then ready=false break end
  end
  if ready then
   local spur=workspace.Boneyard:FindFirstChild("Perdido Spur",true)
   ready=spur and spur:FindFirstChild("Stop beam") and spur:FindFirstChild("Rail")
  end
  if ready then ack:FireServer() sent=true end
 end
end
]==]
local ack = Instance.new("RemoteEvent")
ack.Name = "PierTest"
ack.Parent = game.ReplicatedStorage
local probe = Instance.new("Script")
probe.Source = [==[
local loaded={}
game.ReplicatedStorage.PierTest.OnServerEvent:Connect(function(p) loaded[p]=true end)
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
 local site=game:GetService("HttpService"):JSONDecode(game.ReplicatedStorage.CountySurvey.Value).districts[5]
 local V=Vector3.new
 local g=require(game.ServerScriptService.Strawn.Ground)
 local function at(x,z,h) return g.required(site.x+x,site.z+z)+V(0,h,0) end
 local function shot(id,eye,aim)
  for _,p in crew do p:SetAttribute("Camera",CFrame.lookAt(eye,aim)) end
  print("RECEIVING_VIEW",id)
 end
 for i,p in crew do
  p.Character.PrimaryPart.Anchored=true
  p.Character:PivotTo(CFrame.new(site.x+70+i*6,110,site.z+(-418)))
 end
 local field
 waitFor(function()
  for _,m in root:GetChildren() do if m:GetAttribute("District")==site.key then field=m return true end end
 end,60,"field missing")
 shot("Dock",at(68,-383,11),at(68,-310,8))
 waitFor(function() return loaded[crew[1]] and loaded[crew[2]] end,25,"terrain or rail missing")
 local pier=field:FindFirstChild("Receiving pier",true)
 assert(pier and field:FindFirstChild("Poseidon transfer",true),"missing dock or guides")
 local top=pier.Position.Y+pier.Size.Y/2
 for i,p in crew do
  local c=p.Character
  c:PivotTo(CFrame.new(site.x+59+i*6,top+4,site.z-402))
  c.PrimaryPart.Anchored=false
  c.PrimaryPart:SetNetworkOwner(nil)
 end
 local function walk(x,z)
  local start=os.clock()
  repeat
   local arrived=true
   for i,p in crew do
    local c=p.Character
    local v=c.PrimaryPart.Position
    local goal=V(site.x+x+(i-1.5)*5,v.Y,site.z+z)
    assert(c.Humanoid.Health>0,"knocked out")
    if (goal-v).Magnitude>3 then
     assert(os.clock()-start<17,"stuck "..tostring(v-V(site.x,0,site.z)).." to "..z)
     c.Humanoid:MoveTo(goal)
     arrived=false
    end
   end
   task.wait(.15)
  until arrived
  print("RECEIVING_STEP",z)
 end
 walk(68,-354)
 shot("Passage",at(68,-356,7),at(68,-317,9))
 walk(68,-290)
 task.wait(3)
 shot("Works",at(68,-260,8),at(72,-198,5))
 walk(68,-180)
 task.wait(2)
 shot("Turn",at(62,-145,7),at(46,-86,5))
 walk(50,-111)
 task.wait(3)
 walk(50,-44)
 shot("Objective",at(45,-40,8),at(56,-21,3))
 walk(54,-26)
 task.wait(6)
 for _,p in crew do
  assert((p.Character.PrimaryPart.Position-at(56,-21,3)).Magnitude<10,"outside pickup range")
 end
 walk(50,-44)
 walk(50,-111)
 walk(63,-160)
 -- Keep both runners in front of each camera during the return.
 local function follow(id,x,z,target)
  shot(id,at(x,z,8),at(68,target,6))
  local cut=os.clock()+7
  walk(68,target)
  if os.clock()<cut then task.wait(cut-os.clock()) end
 end
 follow("North",61,-151,-240)
 follow("Crossing",68,-227,-308)
 walk(68,-354)
 walk(68,-402)
 for _,p in crew do
  local y=p.Character.PrimaryPart.Position.Y
  assert(y>top and y<top+6,"missed pier on return")
 end
 return "Both players walked to governor and back to receiving pier"
 end)
 game:GetService("StudioTestService"):EndTest(tostring(result))
 ]==]
probe.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "Rail")
end)
input.Source = original
probe:Destroy()
ack:Destroy()
assert(ok and string.find(tostring(result), "Both players"), tostring(result))
print(result)
