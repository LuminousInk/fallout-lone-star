-- Disposable Studio copy only. Move test players to interception points, use real prompts.
assert(game.PlaceId == 0 and game:GetService("RunService"):IsStudio(), "Local Studio only")
local clientCount = 2 -- set to 4 for the mixed Pulse and Glove run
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
local frames={}
local elapsed=0
run:BindToRenderStep("FieldView",Enum.RenderPriority.Camera.Value+1,function(dt)
 local lane=pl:GetAttribute("Watch")
 if not lane then return end
 if (camp:GetAttribute("remaining") or 0)>0 and dt>0 then
  elapsed+=dt
  table.insert(frames,dt)
 end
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
  if banner.Text:find("ENDED") or banner.Text:find("CLEARED") then
   run:UnbindFromRenderStep("FieldView")
   if #frames>0 then
    table.sort(frames)
    report:FireServer("FRAME_SAMPLE",#frames,#frames/elapsed,1000*frames[math.ceil(0.95*#frames)])
   end
  end
 end
 local request=pl:GetAttribute("Target")
 if not request then continue end
 if request~="Defense" then
  if fired then continue end
  -- Lane release times vary with party size. Wait for the actual front.
  local melee=pl:GetAttribute("Glove")==true
  -- Leave the leading south actor to the first player, then meet rank two.
  local radius=if melee then 28 else 68
  local near=nil
  for _,actor in camp:GetChildren() do
   if actor:GetAttribute("Approach")==request and (actor:GetPivot().Position-pl.Character:GetPivot().Position).Magnitude<=radius then
    near=actor
    break
   end
  end
  if not near then continue end
  local tool=pl.Backpack:FindFirstChild(if melee then "Flux Glove" else "Echo Pulse")
  if tool then
   fired=true
   pl.Character.Humanoid:EquipTool(tool)
   task.wait(.5)
   -- Exercise both the explicit activation path and the aimed client request.
   local screen=pl.PlayerGui:WaitForChild("EchoSight",5)
   assert(screen and screen.Enabled,"no sight")
   local label=assert(screen:FindFirstChild("TextLabel",true),"missing hit confirmation")
   assert(tool:FindFirstChild("Handle") and not tool.Handle.Anchored,"missing hand attachment")
   local outcome=label:GetPropertyChangedSignal("Text"):Connect(function()
    if label.Text:find("^DOWN") then report:FireServer(if melee then "GLOVE_DOWN" else "ECHO_DOWN") end
   end)
   if melee then
    local deadline=os.clock()+15
    repeat task.wait() until not near.Parent or (near.UpperTorso.Position-pl.Character.Head.Position).Magnitude<=8.5 or os.clock()>deadline
    assert(near.Parent and os.clock()<=deadline,"runner did not reach glove")
   end
   for _=1,(if melee then 1 else 2) do
    if not melee and request=="South" then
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
local repels=count
local reports={}
local animated={}
local downs={}
local samples={}
game.ReplicatedStorage.TestAlert.OnServerEvent:Connect(function(pl,text,n,fps,p95)
 if text=="FRAME_SAMPLE" then
  samples[pl]=string.format("%s %d frames %.1f fps p95 %.1fms",pl.Name,n,fps,p95)
  return
 end
 print("SIEGE_UI",pl.Name,text)
 if text=="ECHO_DOWN" or text=="GLOVE_DOWN" then downs[pl]=text end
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
  place(pl,({0,150,-150,6})[i],({150,0,0,171})[i],nil)
  pl:SetAttribute("Glove",i==4)
  pl:SetAttribute("Watch",lane)
  pl:SetAttribute("Target",lane)
 end
 untilTrue(function() return root:GetAttribute("scrap")==repels end,46,"front rank repels")
 print("SIEGE_REPELLED")
 untilTrue(function() return root:GetAttribute("remaining")==0 end,85,"wave timeout")
 task.wait(2)
 local score=string.format("wave %d, scrap %d, hull %d",root:GetAttribute("wave"),root:GetAttribute("scrap"),root:GetAttribute("hull"))
 -- A fresh camp has one militia member, no ammo and no pacts.
 -- Both unopposed Scrappers breach. The second breach idles the worker.
 local ledger=game.ReplicatedStorage.CampLedger
 local breaches=2+count-repels
 local lost=breaches*17
 assert(ledger:GetAttribute("stops")==0 and ledger:GetAttribute("savedHull")==breaches,"watch mitigation")
 assert(ledger:GetAttribute("repair")==2 and ledger:GetAttribute("injured")==1,"repair or injury")
 assert(root:GetAttribute("scrap")==repels and root:GetAttribute("hull")==100-lost+2 and root:GetAttribute("wave")==1,score)
 assert(not root:FindFirstChild("Mutant"),"Mutant left after wave")
 local frames={}
 for i,pl in crew do
  assert(downs[pl]==(if i==4 then "GLOVE_DOWN" else "ECHO_DOWN"),"missing finish for "..pl.Name)
  assert(samples[pl],"missing frame sample for "..pl.Name)
  table.insert(frames,samples[pl])
  assert(reports[pl],score.." missing HUD for "..pl.Name)
  assert(animated[pl],"missing gait for "..pl.Name)
 end
 assert(root:GetAttribute("WaveDamage")==lost and root:GetAttribute("South")==0 and root:GetAttribute("West")==0 and root:GetAttribute("East")==0,"lane totals")
 return score.." / "..count.." HUDs + strides / "..repels.." confirmed finishes / "..table.concat(frames," / ")
end)
game:GetService("StudioTestService"):EndTest(game:GetService("HttpService"):JSONEncode({ok=ok,result=tostring(result)}))
]==]
server:SetAttribute("CrewSize", clientCount)
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return test:ExecuteMultiplayerTestAsync(clientCount, "Siege")
end)
server:Destroy()
client:Destroy()
alert:Destroy()
assert(ok, tostring(result))
return result
