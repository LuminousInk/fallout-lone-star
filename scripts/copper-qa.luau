-- Disposable Studio copy. Place players at the rim, then walk the span.
local test = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Source = [==[
local p=game.Players.LocalPlayer
local c=workspace.CurrentCamera
local origin=Vector3.new(-1430,0,760)
local V=Vector3.new
local views={{V(103,210,148),V(-51,58,0)},{V(67,83,1),V(-119,88,0)},{V(-60,114,77),V(-139,87,0)},{V(19,62,-93),V(-48,80,1)}}
local run=game:GetService("RunService")
run:BindToRenderStep("Vista",Enum.RenderPriority.Camera.Value+1,function()
 local shot=views[p:GetAttribute("Shot")]
 if not shot then return end
 c.CameraType=Enum.CameraType.Scriptable
 c.CFrame=CFrame.lookAt(origin+shot[1],origin+shot[2])
 c.Focus=CFrame.new(origin+shot[2])
end)
while task.wait(.3) do
 if p:GetAttribute("Mine") then
  local site=workspace.Strawn:FindFirstChild("CopperBreaks")
  if not site then continue end
  for _,key in site:GetDescendants() do
   if key:IsA("ProximityPrompt") and key.Enabled then
    key:InputHoldBegin() task.wait(.62) key:InputHoldEnd()
   end
  end
 end
end
]==]
client.Parent = game.StarterPlayer.StarterPlayerScripts
local server = Instance.new("Script")
server.Source = [==[
local ok,result=pcall(function()
 local root=workspace:WaitForChild("Strawn",60)
 local function check(f,n,msg)
 local t=os.clock()+n
 repeat task.wait(.2) until f() or os.clock()>t
 assert(f(),msg)
 end
 check(function() return root:GetAttribute("Ready") and #game.Players:GetPlayers()==2 and game.Players:GetPlayers()[2].Character end,90,"startup")
 local crew=game.Players:GetPlayers()
 local V=Vector3.new
 for i,p in crew do
  local char=p.Character
  char.PrimaryPart.Anchored=true
  char:PivotTo(CFrame.new(-1349,90,760+i))
 end
 check(function() return root:FindFirstChild("CopperBreaks") and root.CopperBreaks:GetAttribute("Ready") end,40,"camp")
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Include
 params.FilterDescendantsInstances={workspace.Terrain}
 local function surface(x) return workspace:Raycast(V(x,230,760),V(0,-330,0),params).Position end
 local function shot(n)
 print("COPPER_SHOT",n)
 for _,p in crew do p:SetAttribute("Shot",n) end
 end
 shot(1)
 task.wait(14)
 shot(2)
 local char=crew[1].Character
 char:PivotTo(CFrame.new(surface(-1353)+V(0,4,0)))
 char.PrimaryPart.Anchored=false
 char.PrimaryPart:SetNetworkOwner(nil)
 local function walk(x)
  char.Humanoid:MoveTo(V(x,78,760))
  check(function() return char:GetPivot().X<x+3 and char:GetPivot().Y>65 end,10,"walk "..x.." from "..tostring(char:GetPivot().Position))
 end
 walk(-1410)
 walk(-1470)
 walk(-1510)
 print("COPPER_WALK",char:GetPivot().Position)
 shot(3)
 walk(-1560)
 crew[1]:SetAttribute("Mine",true)
 check(function() return root:GetAttribute("scrap")==4 end,8,"salvage")
 task.wait(10)
 shot(4)
 task.wait(9)
 assert(root:GetAttribute("scrap")==4)
 return "crossed, shared scrap 4, drop "..math.floor(surface(-1500).Y-surface(-1430).Y)
end)
game:GetService("StudioTestService"):EndTest(game:GetService("HttpService"):JSONEncode({ok=ok,result=tostring(result)}))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return test:ExecuteMultiplayerTestAsync(2, "Copper")
end)
server:Destroy()
client:Destroy()
assert(ok, tostring(result))
print("COPPER_QA", result)
