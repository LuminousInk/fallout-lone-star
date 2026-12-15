-- Run from the Studio edit command bar on a disposable local copy only.
local count = 2
local test = game:GetService("StudioTestService")
local runtime = game:GetService("RunService")
assert(runtime:IsStudio() and not runtime:IsRunning(), "Open the local QA place in edit mode")
assert(count >= 1 and count <= 4, "Unsupported crew size")
local probe = Instance.new("Script")
probe.Name = "DepotSmokeTest"
probe:SetAttribute("Party", count)
probe.Source = [==[
local players=game:GetService("Players")
local test=game:GetService("StudioTestService")
local ok,message=pcall(function()
 local limit=os.clock()+75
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
    local seats,drivers,prompts=0,0,0
    for _,v in root:GetDescendants() do
     if v:IsA("VehicleSeat") then drivers+=1 elseif v:IsA("Seat") then seats+=1 end
     if v:IsA("ProximityPrompt") then prompts+=1 end
    end
    assert(drivers==3 and seats==9 and prompts>=24,"Missing seats or interactions")
    return string.format("%d joined, %d driver seats, %d passenger seats, %d prompts",ready,drivers,seats,prompts)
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
probe:Destroy()
assert(ok, tostring(result))
print("DEPOT_QA", result)
