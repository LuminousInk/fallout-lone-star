-- Run only in a disposable Studio copy with two clients.
local studio = game:GetService("StudioTestService")
local input = game.StarterPlayer.StarterPlayerScripts.Cab.Input
local original = input.Source
input.Source = [==[
local p=game.Players.LocalPlayer
local ack=game.ReplicatedStorage:WaitForChild("MileTest")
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
local station=workspace:WaitForChild("Strawn"):WaitForChild("Mile 47",120)
local prompt
repeat task.wait(.1) prompt=station:FindFirstChildWhichIsA("ProximityPrompt",true) until prompt
prompt.Style=Enum.ProximityPromptStyle.Custom
ack:FireServer()
ack.OnClientEvent:Connect(function()
 prompt:InputHoldBegin()
 task.wait(.65)
 prompt:InputHoldEnd()
end)
]==]
local ack = Instance.new("RemoteEvent")
ack.Name = "MileTest"
ack.Parent = game.ReplicatedStorage
local probe = Instance.new("Script")
probe.Source = [==[
local loaded={}
game.ReplicatedStorage.MileTest.OnServerEvent:Connect(function(p) loaded[p]=true end)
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
 local site={x=3392,z=294}
 local V=Vector3.new
 local g=require(game.ServerScriptService.Strawn.Ground)
 local function at(x,z,h) return g.required(site.x+x,site.z+z)+V(0,h,0) end
 local function shot(id,eye,aim)
  for _,p in crew do p:SetAttribute("Camera",CFrame.lookAt(eye,aim)) end
  print("MILE_VIEW",id)
 end
 for i,p in crew do
  p.Character.PrimaryPart.Anchored=true
  p.Character:PivotTo(CFrame.new(site.x+8+i*5,100,site.z+21))
 end
 waitFor(function() return loaded[crew[1]] and loaded[crew[2]] end,55,"missing relay")
 shot("Approach",at(34,65,13),at(-14,0,9))
 local station=root["Mile 47"]
 for i,p in crew do
  local c=p.Character
  c:PivotTo(CFrame.new(at(8+i*5,21,4)))
  c.PrimaryPart.Anchored=false
 end
 task.wait(8)
 shot("Wire",at(-11,39,7),at(9,4,5))
 local before=root:GetAttribute("scrap")
 game.ReplicatedStorage.MileTest:FireAllClients()
 task.wait(6)
 local earned=root:GetAttribute("scrap")-before
 print("MILE_REWARD",earned)
 shot("Wind",at(-70,37,9),at(-31,-4,18))
 task.wait(7)
 shot("Office",at(3,30,6),at(-3,2,5))
 local c=crew[1].Character
 c.PrimaryPart:SetNetworkOwner(nil)
 for _,z in {18,-3} do
  local goal=at(-5,z,3)
  c.Humanoid:MoveTo(goal)
  assert(c.Humanoid.MoveToFinished:Wait(),"door blocked "..tostring(z))
 end
 task.wait(5)
 waitFor(function() return g.sample(3450,105) and g.sample(3230,100) end,25,"rim missing")
 shot("Foot",at(-70,-39,7),at(-150,-152,18))
 task.wait(7)
 shot("Rim",at(90,109,65),at(-28,-51,24))
 task.wait(7)
 shot("Pass",at(-2,-72,6),at(1,-191,22))
 task.wait(7)
 assert(earned==4,"wire reward "..earned)
 return "Both players loaded the stop, shared four scrap and one entered"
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
