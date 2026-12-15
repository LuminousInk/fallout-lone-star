-- Disposable Studio copy. Walk from the western rail turnout to the mill.
local test = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Source = [==[
local p=game.Players.LocalPlayer
local c=workspace.CurrentCamera
local origin=Vector3.new(-1430,0,760)
local V=Vector3.new
local views={{V(561,9,-542),V(531,8,-513)},{V(67,83,1),V(-119,88,0)},{V(-141,87,-4),V(-126,86,-36)},{V(19,62,-93),V(-48,80,1)},{V(314,48,-12),V(230,67,-32)},{V(127,92,-10),V(-94,83,0)},{V(-120,87,8),V(-135,81,0)}}
local run=game:GetService("RunService")
run:BindToRenderStep("Vista",Enum.RenderPriority.Camera.Value+1,function()
 if p:GetAttribute("Shot")==1 and not p:GetAttribute("SeenSky") then
  p:SetAttribute("SeenSky",true)
  print("COPPER_LIGHT",game.Lighting.FogStart,game.Lighting.FogEnd,game.Lighting:FindFirstChildOfClass("Atmosphere"))
 end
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
  char:PivotTo(CFrame.new(-880,24,230+i))
 end
 check(function() return root:FindFirstChild("CopperBreaks") and root.CopperBreaks:GetAttribute("Ready") end,40,"camp")
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Include
 params.FilterDescendantsInstances={workspace.Terrain}
 local function surface(x,z) return workspace:Raycast(V(x,230,z or 760),V(0,-330,0),params).Position end
 local function shot(n)
 print("COPPER_SHOT",n)
 for _,p in crew do p:SetAttribute("Shot",n) end
 end
 shot(1)
 task.wait(7)
 local char=crew[1].Character
 char:PivotTo(CFrame.new(surface(-880,230)+V(0,4,0)))
 char.PrimaryPart.Anchored=false
 char.PrimaryPart:SetNetworkOwner(nil)
 char.Humanoid.WalkSpeed=22
 local trail=require(game.ServerScriptService.Strawn.CopperBreaks).trail
 for i=2,#trail do
  local a,b=trail[i-1],trail[i]
  local count=math.ceil((V(a[1],0,a[2])-V(b[1],0,b[2])).Magnitude/66)
  for j=1,count do
   local x,z=-1430+a[1]+(b[1]-a[1])*j/count,760+a[2]+(b[2]-a[2])*j/count
   local dest=surface(x,z)
   char.Humanoid:MoveTo(dest)
   check(function() return (char:GetPivot().Position-dest).Magnitude<5 end,9,"trail "..i.." from "..tostring(char:GetPivot().Position))
  end
  print("COPPER_TRAIL",i)
  if i==6 then shot(5) elseif i==9 then shot(6) end
 end
 for i=1,4 do assert(root:FindFirstChild("OreRoad"..i),"missing marker") end
 shot(2)
 char.Humanoid.WalkSpeed=16
 local function walk(x)
  char.Humanoid:MoveTo(V(x,78,760))
  check(function() return char:GetPivot().X<x+3 and char:GetPivot().Y>65 end,10,"walk "..x.." from "..tostring(char:GetPivot().Position))
 end
 walk(-1410)
 walk(-1470)
 walk(-1510)
 print("COPPER_WALK",char:GetPivot().Position)
 shot(7)
 walk(-1560)
 crew[1]:SetAttribute("Mine",true)
 check(function() return root:GetAttribute("scrap")==4 end,8,"salvage")
 shot(3)
 task.wait(10)
 shot(4)
 task.wait(9)
 assert(root:GetAttribute("scrap")==4)
 return "rail trail + crossing, shared scrap 4, drop "..math.floor(surface(-1500).Y-surface(-1430).Y)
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
