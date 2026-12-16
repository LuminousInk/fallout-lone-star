-- Disposable Studio copy only. Move test players to interception points, use real prompts.
local clientCount = 2
local test = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "SiegeTest"
client.Source = [==[
local pl=game.Players.LocalPlayer
local camp=workspace:WaitForChild("Strawn")
local banner=pl:WaitForChild("PlayerGui"):WaitForChild("Depot",90):WaitForChild("SiegeAlert",30)
local report=game.ReplicatedStorage:WaitForChild("TestAlert")
local seen={}
local run=game:GetService("RunService")
local camera=workspace.CurrentCamera
local fired=false
local animated=false
run:BindToRenderStep("FieldView",Enum.RenderPriority.Camera.Value+1,function()
 local lane=pl:GetAttribute("Watch")
 if not lane then return end
 local front,dist=nil,math.huge
 for _,actor in camp:GetChildren() do
  if actor:GetAttribute("Approach")==lane and actor:IsA("Model") and actor:FindFirstChildWhichIsA("BasePart") then
   local knee=actor:FindFirstChild("LeftLowerLegJoint",true)
   if not animated and knee and knee.Transform~=CFrame.identity then
    animated=true
    report:FireServer("STRIDE")
   end
   local pos=actor:GetPivot().Position
   local range=if lane=="South" then pos.Z else math.abs(pos.X)
   if range<dist then front,dist=pos,range end
  end
 end
 if front then
  camera.CameraType=Enum.CameraType.Scriptable
  local south=lane=="South"
  local eye=front+(if south then Vector3.new(-10,6,-21) else Vector3.new(if lane=="West" then 21 else -21,6,10))
  camera.CFrame=CFrame.lookAt(eye,front+(if south then Vector3.new(3,3,2) else Vector3.new(0,3,0)))
  camera.Focus=CFrame.new(front)
 elseif camera.CameraType==Enum.CameraType.Scriptable then
  camera.CameraType=Enum.CameraType.Custom
 end
end)
while task.wait(.15) do
 if banner.Visible and not seen[banner.Text] then
  seen[banner.Text]=true
  if banner.Text:find("WAVE") then report:FireServer(banner.Text) end
 end
 local request=pl:GetAttribute("Target")
 if not request then continue end
 if request~="Defense" then
  if fired then continue end
  -- Lane release times vary with party size. Wait for the actual front.
  local near=nil
  for _,actor in camp:GetChildren() do
   if actor:GetAttribute("Approach")==request and (actor:GetPivot().Position-pl.Character:GetPivot().Position).Magnitude<=68 then
    near=actor
    break
   end
  end
  if not near then continue end
  local tool=pl.Backpack:FindFirstChild("Echo Pulse")
  if tool then
   fired=true
   pl.Character.Humanoid:EquipTool(tool)
   task.wait(.5)
   -- Exercise both the explicit activation path and the aimed client request.
   local screen=pl.PlayerGui:WaitForChild("EchoSight",5)
   assert(screen and screen.Enabled,"no sight")
   local label=screen:FindFirstChildWhichIsA("TextLabel",true)
   local outcome=label:GetPropertyChangedSignal("Text"):Connect(function()
    if label.Text=="DOWN" then report:FireServer("ECHO_DOWN") end
   end)
   for _=1,2 do
    if request=="South" then
     tool:Activate()
    elseif near.Parent and near:FindFirstChild("UpperTorso") then
     tool.Echo:FireServer((near.UpperTorso.Position-pl.Character.Head.Position).Unit)
    end
    task.wait(.7)
   end
   task.wait(2)
   outcome:Disconnect()
  end
  continue
 end
 for _,p in camp:GetDescendants() do
  if p:IsA("ProximityPrompt") and p.Enabled and p.ObjectText:sub(1,#request)==request and (p.Parent.Position-pl.Character:GetPivot().Position).Magnitude<p.MaxActivationDistance-0.5 then

   p:InputHoldBegin()
   task.wait(p.HoldDuration+.24)
   if p.Parent then p:InputHoldEnd() end
   break
  end
 end
end
]==]
local alert = Instance.new("RemoteEvent")
alert.Name = "TestAlert"
alert.Parent = game.ReplicatedStorage
client.Parent = game.StarterPlayer.StarterPlayerScripts
local server = Instance.new("Script")
server.Source = [==[
local players=game.Players
local count=script:GetAttribute("CrewSize")
local repels=math.min(count,3)
local reports={}
local animated={}
local downs={}
game.ReplicatedStorage.TestAlert.OnServerEvent:Connect(function(pl,text)
 print("SIEGE_UI",pl.Name,text)
 if text=="ECHO_DOWN" then downs[pl]=true end
 if text=="STRIDE" then animated[pl]=true end
 if text:find("ENDED") or text:find("CLEARED") then reports[pl]=true end
end)
local ok,result=pcall(function()
 local root=workspace:WaitForChild("Strawn",50)
 local function untilTrue(check,seconds,label)
  local limit=os.clock()+seconds
  repeat task.wait(.2) until check() or os.clock()>limit
  assert(check(),label.." scrap="..tostring(root:GetAttribute("scrap")).." hull="..tostring(root:GetAttribute("hull")))
 end
 untilTrue(function()
  local list=players:GetPlayers()
  if not root:GetAttribute("Ready") or #list~=count then return false end
  for _,pl in list do
   if not pl.Character or not pl.Character.PrimaryPart then return false end
  end
  return true
 end,100,"startup")
 local crew=players:GetPlayers()
 local function place(pl,x,z,target)
  local params=RaycastParams.new()
  params.FilterType=Enum.RaycastFilterType.Include
  params.FilterDescendantsInstances={workspace.Terrain}
  local hit=workspace:Raycast(Vector3.new(x,400,z),Vector3.new(0,-512,0),params)
  local base=hit.Position+Vector3.new(0,4,0)
  pl.Character:PivotTo(CFrame.lookAt(base,base+(if x~=0 then Vector3.xAxis*math.sign(x) else Vector3.zAxis)))
  pl.Character.PrimaryPart.Anchored=true
  pl:SetAttribute("Target",target)
 end
 place(crew[1],-13,73,"Defense")
 untilTrue(function() return root:GetAttribute("remaining")==2+count end,35,"defense console")
 print("SIEGE_STARTED")
 for i,pl in crew do
  local lane=({"South","East","West","South"})[i]
  place(pl,({0,150,-150,0})[i],({150,0,0,115})[i],nil)
  pl:SetAttribute("Watch",lane)
  if i<=repels then pl:SetAttribute("Target",lane) end
 end
 untilTrue(function() return root:GetAttribute("scrap")==repels end,46,"front rank repels")
 print("SIEGE_REPELLED")
 untilTrue(function() return root:GetAttribute("remaining")==0 end,85,"wave timeout")
 task.wait(2)
 local score=string.format("wave %d, scrap %d, hull %d",root:GetAttribute("wave"),root:GetAttribute("scrap"),root:GetAttribute("hull"))
 local lost=(2+count-repels)*18
 assert(root:GetAttribute("scrap")==repels and root:GetAttribute("hull")==100-lost and root:GetAttribute("wave")==1,score)
 assert(not root:FindFirstChild("Mutant"),"Mutant left after wave")
 for i,pl in crew do
  if i<=repels then assert(downs[pl],"missing down indicator for "..pl.Name) end
  assert(reports[pl],score.." missing HUD for "..pl.Name)
  assert(animated[pl],"missing gait for "..pl.Name)
 end
 assert(root:GetAttribute("WaveDamage")==lost and root:GetAttribute("South")==0 and root:GetAttribute("West")==0 and root:GetAttribute("East")==0,"lane totals")
 return score.." / "..count.." HUDs + strides / "..repels.." confirmed Echo finishes"
end)
game:GetService("StudioTestService"):EndTest(game:GetService("HttpService"):JSONEncode({ok=ok,result=tostring(result)}))
]==]
server:SetAttribute("CrewSize",clientCount)
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return test:ExecuteMultiplayerTestAsync(clientCount, "Siege")
end)
server:Destroy()
client:Destroy()
alert:Destroy()
assert(ok, tostring(result))
print("SIEGE_QA", result)
