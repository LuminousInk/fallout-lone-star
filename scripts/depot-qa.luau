-- Run from the Studio edit command bar on a disposable local copy only.
local count = 2
local test = game:GetService("StudioTestService")
local runtime = game:GetService("RunService")
assert(runtime:IsStudio() and not runtime:IsRunning(), "Open the local QA place in edit mode")
assert(count >= 1 and count <= 4, "Unsupported crew size")
local client = Instance.new("LocalScript")
client.Name="JunctionProbe"
client.Source=[==[
local player=game:GetService("Players").LocalPlayer
task.spawn(function()
 local done={}
 while task.wait(.25) do
  local action=player:GetAttribute("QAAction")
  if action and not done[action] then
   for _,p in workspace.Strawn:GetDescendants() do
    if p:IsA("ProximityPrompt") and p.ObjectText==action and p.Enabled then
     done[action]=true
     task.wait(.6)
     p:InputHoldBegin()
     task.wait(p.HoldDuration+.4)
     p:InputHoldEnd()
     break
    end
   end
  end
 end
end)
local gui=player:WaitForChild("PlayerGui")
local map=gui:WaitForChild("CountyMap",45)
local start=os.clock()
local deadline=start+32
repeat
 local n,engine=0,false
 for _,part in workspace:GetChildren() do
  if part:IsA("MeshPart") then
   if part:GetAttribute("Triangles")==19498 then engine=true else n+=1 end
  end
 end
 if map and engine and n>=54 or os.clock()>deadline then
  print("JUNCTION_CLIENT",player.Name,"map",map~=nil,"engine",engine,"wagons",n,"elapsed",os.clock()-start)
  if map and engine and n>0 then
   task.wait(3)
   print("JUNCTION_FLEET",player.Name,#game:GetService("CollectionService"):GetTagged("StrawnWagon"))
  end
  break
 end
 task.wait(.5)
until false
]==]
client.Parent=game:GetService("StarterPlayer").StarterPlayerScripts
local probe = Instance.new("Script")
probe.Name = "DepotSmokeTest"
probe:SetAttribute("Party", count)
probe.Source = [==[
local players=game:GetService("Players")
local test=game:GetService("StudioTestService")
local ok,message=pcall(function()
 local limit=os.clock()+125
 local goal=script:GetAttribute("Party")
 repeat
  task.wait(.25)
  local root=workspace:FindFirstChild("Strawn")
  if root and root:GetAttribute("Ready") and #players:GetPlayers()==goal then
   local ready=0
   for _,pl in players:GetPlayers() do
    local char=pl.Character
    local gui=pl:FindFirstChildOfClass("PlayerGui")
    if char and char.PrimaryPart and gui and gui:FindFirstChild("Depot") and char:GetPivot().Position.Y>0 then ready+=1 end
   end
   if ready==goal then
    assert(workspace.Boneyard.Locomotive_No_6 and root.roundhouse.Shed and root.perdido.Shop,"Missing scenery")
    assert(root:FindFirstChild("Last Exit Market") and root:FindFirstChild("I-20 \u{2022} Eastbound break"),"Missing I-20 market")
    task.wait(18)
    assert(root:FindFirstChild("Perdido Cracking Unit"),"Tower missing")
    local function interact(pl,action,x,z,wanted)
     local target=Vector3.new(x,40,z)
     pl:RequestStreamAroundAsync(target,6)
     local hit=assert(workspace:Raycast(Vector3.new(x,400,z),Vector3.new(0,-500,0)),"Missing landing")
     pl.Character:PivotTo(CFrame.new(hit.Position+Vector3.new(0,4,0)))
     task.wait(1)
     pl:SetAttribute("QAAction",action)
     local timeout=os.clock()+12
     repeat task.wait(.25) until root:GetAttribute("GovernorStage")==wanted or os.clock()>timeout
     assert(root:GetAttribute("GovernorStage")==wanted,action.." failed at "..tostring(pl.Character:GetPivot().Position))
    end
    interact(players:GetPlayers()[1],"Governor crate",4016,1963,"deliver")
    interact(players:GetPlayers()[2],"No. 6 control",25,-52,"online")
    assert(root:GetAttribute("scrap")==8,"Missing governor payment")
    local pl=players:GetPlayers()[1]
    local target=root["Last Exit Market"]:FindFirstChildWhichIsA("BasePart",true).Position
    pl:RequestStreamAroundAsync(target,5)
    local hit=workspace:Raycast(Vector3.new(1672,400,1484),Vector3.new(0,-500,0))
    assert(hit and hit.Instance==workspace.Terrain,"No terrain at market arrival")
    pl.Character:PivotTo(CFrame.new(hit.Position+Vector3.new(0,5,0)))
    task.wait(2)
    assert((pl.Character:GetPivot().Position-hit.Position).Magnitude<12,"Market arrival unstable")
    local seats,drivers,prompts=0,0,0
    for _,v in root:GetDescendants() do
     if v:IsA("VehicleSeat") then drivers+=1 elseif v:IsA("Seat") then seats+=1 end
     if v:IsA("ProximityPrompt") then prompts+=1 end
    end
    assert(drivers==3 and seats==9 and prompts>=24,"Missing seats or interactions")
    return string.format("%d joined, governor online, %d driver seats, %d passenger seats, %d prompts",ready,drivers,seats,prompts)
   end
  end
 until os.clock()>limit
 error("Player or world startup timed out")
end)
test:EndTest(game:GetService("HttpService"):JSONEncode({ok=ok,detail=tostring(message)}))
]==]
probe.Parent = game:GetService("ServerScriptService")
local ok, result = pcall(function()
	return test:ExecuteMultiplayerTestAsync(count, "DepotSmokeTest")
end)
client:Destroy()
probe:Destroy()
assert(ok, tostring(result))
print("DEPOT_QA", result)
