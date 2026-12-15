-- Run only in a disposable Studio copy with two clients.
local studio = game:GetService("StudioTestService")
local input = game.StarterPlayer.StarterPlayerScripts.Cab.Input
local original = input.Source
input.Source = [==[
local p=game.Players.LocalPlayer
game:GetService("ProximityPromptService").Enabled=false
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
  print("BETA_VIEW",id)
  task.wait(8)
 end
 local function move(x,z)
  for i,p in crew do
   p.Character.PrimaryPart.Anchored=true
   p.Character:PivotTo(CFrame.new(x+i*3,95,z))
  end
 end
 local contacts=game:GetService("CollectionService"):GetTagged("DepotContact")
 assert(#contacts==5,"expected five talk prompts")
 move(-18,80)
 task.wait(5)
 local actor=root.Kit.Contact
 shot("Kit",actor.Position+actor.CFrame.LookVector*10+V(0,1,0),actor.Position)
 move(695,112)
 task.wait(6)
 local function inventory()
  local count={}
  for _,m in root:GetChildren() do
   local k=m.Name:match("^Derailment") or m.Name
   count[k]=(count[k] or 0)+1
  end
  print("BETA_COUNT",count.Derailment,count.Derrick,count.Pumpjack)
  return count
 end
 inventory()
 shot("Wreck",at(699,41,15),at(701,99,5))
 move(-845,-95)
 task.wait(5)
 inventory()
 shot("Lease",at(-800,-179,17),at(-868,-100,18))
 shot("Pump",at(-903,-137,6),at(-881,-107,11))
 local site=game:GetService("HttpService"):JSONDecode(game.ReplicatedStorage.CountySurvey.Value).districts[5]
 move(site.x+80,site.z-418)
 waitFor(function()return root:FindFirstChild("Receiving pier",true)end,60,"refinery")
 task.wait(4)
 shot("Grade",at(site.x+34,site.z-433,10),at(site.x+173,site.z-408,7))
 local total=0
 local maxGap=-math.huge
 local visible=0
 for _,p in workspace.Boneyard["Rail network"]["Perdido Spur"]:GetChildren() do
  if p.Name=="Ballast" and p.Position.X>site.x then
   total+=1
   print("BETA_RAIL",math.round(p.Position.X-site.x),p.Position.Y+.5-g.required(p.Position.X,p.Position.Z).Y)
   maxGap=math.max(maxGap,p.Position.Y-p.Size.Y/2-g.required(p.Position.X,p.Position.Z).Y)
  elseif p.Name=="Rail" and p.Position.X>site.x then
   if p.Position.Y+.18>g.required(p.Position.X,p.Position.Z).Y then visible+=1 end
  end
 end
 print("BETA_RAILS",visible)
 print("BETA_GAP",total,maxGap)
 assert(visible==26 and total==13 and maxGap<0.1,"raised rail")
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
assert(ok and result == "BETA_OK", tostring(result))
