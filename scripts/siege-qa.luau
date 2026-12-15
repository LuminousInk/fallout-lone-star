-- Disposable Studio copy only. Move test players to interception points, use real prompts.
local test = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "SiegeTest"
client.Source = [==[
local pl=game.Players.LocalPlayer
local camp=workspace:WaitForChild("Strawn")
local banner=pl:WaitForChild("PlayerGui"):WaitForChild("Depot"):WaitForChild("SiegeAlert")
local report=game.ReplicatedStorage:WaitForChild("TestAlert")
local seen={}
while task.wait(.15) do
 if banner.Visible and not seen[banner.Text] then
  seen[banner.Text]=true
  if banner.Text:find("WAVE") then report:FireServer(banner.Text) end
 end
 local request=pl:GetAttribute("Target")
 if not request then continue end
 for _,p in camp:GetDescendants() do
  if p:IsA("ProximityPrompt") and p.Enabled and p.ObjectText:sub(1,#request)==request and (p.Parent.Position-pl.Character:GetPivot().Position).Magnitude<p.MaxActivationDistance then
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
local reports={}
game.ReplicatedStorage.TestAlert.OnServerEvent:Connect(function(pl,text)
 print("SIEGE_UI",pl.Name,text)
 if text:find("CLEARED") then reports[pl]=true end
end)
local ok,result=pcall(function()
 local root=workspace:WaitForChild("Strawn",50)
 local function untilTrue(check,seconds,label)
  local limit=os.clock()+seconds
  repeat task.wait(.2) until check() or os.clock()>limit
  assert(check(),label)
 end
 untilTrue(function() return root:GetAttribute("Ready") and #players:GetPlayers()==2 and players:GetPlayers()[2].Character end,90,"startup")
 local crew=players:GetPlayers()
 local function place(pl,x,z,target)
  local params=RaycastParams.new()
  params.FilterType=Enum.RaycastFilterType.Include
  params.FilterDescendantsInstances={workspace.Terrain}
  local hit=workspace:Raycast(Vector3.new(x,400,z),Vector3.new(0,-512,0),params)
  pl.Character:PivotTo(CFrame.new(hit.Position+Vector3.new(0,4,0)))
  pl:SetAttribute("Target",target)
 end
 place(crew[1],-9,71,"Defense")
 untilTrue(function() return root:GetAttribute("remaining")==4 end,35,"defense console")
 place(crew[1],0,251,"South")
 place(crew[2],251,0,"East")
 untilTrue(function() return root:GetAttribute("remaining")==0 end,85,"wave timeout")
 task.wait(2)
 local score=string.format("wave %d, scrap %d, hull %d",root:GetAttribute("wave"),root:GetAttribute("scrap"),root:GetAttribute("hull"))
 assert(root:GetAttribute("scrap")==3 and root:GetAttribute("hull")==82,score)
 assert(reports[crew[1]] and reports[crew[2]],score.." missing HUD")
 return score.." both HUDs"
end)
game:GetService("StudioTestService"):EndTest(game:GetService("HttpService"):JSONEncode({ok=ok,result=tostring(result)}))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return test:ExecuteMultiplayerTestAsync(2, "Siege")
end)
server:Destroy()
client:Destroy()
alert:Destroy()
assert(ok, tostring(result))
print("SIEGE_QA", result)
