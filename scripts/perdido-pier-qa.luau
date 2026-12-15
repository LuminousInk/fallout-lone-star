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
  print("PIER_VIEW",id)
 end
 for i,p in crew do
  p.Character.PrimaryPart.Anchored=true
  p.Character:PivotTo(CFrame.new(site.x+70+i*6,110,site.z+(-418)))
 end
 local field
 waitFor(function()
  for _,m in root:GetChildren() do if m:GetAttribute("District")==site.key then field=m return true end end
 end,60,"field missing")
 shot("Spur",at(34,-433,10),at(173,-408,7))
 waitFor(function() return loaded[crew[1]] and loaded[crew[2]] end,22,"terrain or rail missing")
 task.wait(6)
 local count=0
 local pier=field:FindFirstChild("Receiving pier",true)
 assert(pier,"missing dock")
 local top=pier.Position.Y+pier.Size.Y/2
 for _,item in workspace.Boneyard:FindFirstChild("Perdido Spur",true):GetChildren() do
  if item.Name=="Rail" and item.Position.X>site.x then
   count+=1
   local v=item.Position
   assert(v.Y+.18>g.required(v.X,v.Z).Y,"buried "..tostring(v))
  end
 end
 assert(count==26,"incomplete rails")
 shot("Platform",at(171,-436,13),at(106,-402,16))
 task.wait(7)
 for i,p in crew do
  local c=p.Character
  local x=65+(i-1)*6
  c:PivotTo(CFrame.new(at(x,-344,4)))
  c.PrimaryPart.Anchored=false
  task.spawn(function()
   for j=1,14 do
    c.Humanoid:MoveTo(V(site.x+x,top,site.z-402))
    task.wait(.5)
   end
  end)
 end
 shot("Ramp",at(67,-333,9),V(site.x+68,top+3,site.z-401))
 task.wait(7)
 for _,p in crew do
  local v=p.Character.PrimaryPart.Position
  assert(math.abs(v.Z-site.z+402)<4 and v.Y>top and v.Y<top+6,"missed platform "..tostring(v))
 end
 shot("Overview",at(182,-487,52),at(64,-324,21))
 task.wait(7)
 return "Both players reached receiving pier and 26 rail heads cleared terrain"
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
