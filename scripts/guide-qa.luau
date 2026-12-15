-- Run only in a disposable Studio copy with two clients.
local studio = game:GetService("StudioTestService")
local input = game.StarterPlayer.StarterPlayerScripts.Cab.Input
local original = input.Source
input.Source = [==[
local p=game.Players.LocalPlayer
game:GetService("ProximityPromptService").Enabled=false
local seen={}
task.spawn(function()
 while task.wait(.5) do
  for _,m in game:GetService("CollectionService"):GetTagged("DepotContact") do
   local owner=m.Parent
   if owner and owner:FindFirstChild("Tripo "..owner.Name) and not seen[owner.Name] then
    seen[owner.Name]=true
    print("SKIN_OK",owner.Name)
   end
  end
 end
end)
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
]==]
local probe = Instance.new("Script")
probe.Source = [==[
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
 local V=Vector3.new
 local g=require(game.ServerScriptService.Strawn.Ground)
 local function at(x,z,h) return g.required(x,z)+V(0,h,0) end
 local function shot(id,eye,aim)
  for _,p in crew do p:SetAttribute("Camera",CFrame.lookAt(eye,aim)) end
  print("GUIDE_VIEW",id)
  task.wait(9)
 end
 local function move(x,z)
  for i,p in crew do
   p.Character.PrimaryPart.Anchored=true
   p.Character:PivotTo(CFrame.new(x+i*3,95,z))
  end
 end
 local contacts=game:GetService("CollectionService"):GetTagged("DepotContact")
 assert(#contacts==5,"expected five talk prompts")
 local function portrait(id,p)
  local height=p:GetAttribute("Height")
  local aim=p.Position+Vector3.yAxis*height*(if id=="Penny" then .319 else .39)
  shot(id,aim+p.CFrame.LookVector*1.8+Vector3.yAxis*.08,aim)
 end
 move(-18,80)
 task.wait(6)
 portrait("Kit",root.Kit.Contact)
 portrait("Penny",root.Penny.Contact)
 portrait("Rook",root.Rook.Contact)
 local site=game:GetService("HttpService"):JSONDecode(game.ReplicatedStorage.CountySurvey.Value).districts[5]
 move(site.x+4,site.z+6)
 task.wait(8)
 portrait("Vale",root["Archivist Vale"].Contact)
 portrait("Sable",root["Warden Sable"].Contact)
 return "BETA_OK"
end)
game:GetService("StudioTestService"):EndTest(tostring(result))
]==]
probe.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "County")
end)
input.Source = original
probe:Destroy()
print("BETA_RESULT", ok, result)
