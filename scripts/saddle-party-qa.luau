-- Disposable Studio test only. This file is outside the Rojo tree.
local bridge = Instance.new("RemoteEvent")
bridge.Name = "RoadReview"
bridge.Parent = game.ReplicatedStorage
local client = Instance.new("LocalScript")
client.Name = "RoadCrew"
client.Source = [=[
local pl=game.Players.LocalPlayer
local gui=pl:WaitForChild("PlayerGui")
local bridge=game.ReplicatedStorage:WaitForChild("RoadReview")
local root=workspace:WaitForChild("Strawn",90)
local survey=game.ReplicatedStorage:WaitForChild("CountySurvey",90)
local pins=game.HttpService:JSONDecode(survey.Value)
assert(#pins.wilderness==5 and #pins.districts==9)
assert(gui:WaitForChild("CountyMap",30))
assert(gui:WaitForChild("Depot",60))
while not pl.Character or gui:FindFirstChild("Arrival") do task.wait(.15) end
bridge.OnClientEvent:Connect(function(site)
 local zone=root:WaitForChild(site,60)
 assert(zone,site.." did not stream")
 if site=="Phantom Wash Bypass" then
  local key=zone:WaitForChild("Crate",12):FindFirstChildWhichIsA("ProximityPrompt",true)
  assert(key and key.Enabled and key.ObjectText==site)
  bridge:FireServer("claim")
  while not pl:GetAttribute("Go") do task.wait() end
  key:InputHoldBegin()
  task.wait(key.HoldDuration+.3)
  key:InputHoldEnd()
  task.wait(.4)
  assert(not key.Enabled and root:GetAttribute("scrap")==4)
 elseif site=="Saddle Junction" then
  assert(zone:FindFirstChild("Saddle turn") and zone:FindFirstChild("Stripped"))
  local divide=assert(root:WaitForChild("Saddle divide",45),"fork missing")
  local plate=assert(divide:FindFirstChild("Return fork"),"no return signs")
  local faces={}
  for _,panel in plate:GetChildren() do
   if panel:IsA("SurfaceGui") then faces[panel.Face]=true end
  end
  assert(faces[Enum.NormalId.Front] and faces[Enum.NormalId.Back],"missing approach face")
 else
  assert(zone:FindFirstChild("Bus") and zone:FindFirstChild("Couch") and zone:FindFirstChildWhichIsA("Fire",true))
 end
 bridge:FireServer(site)
end)
while not pl:GetAttribute("Seen") do bridge:FireServer("arrived") task.wait(.5) end
]=]
client.Parent = game.StarterPlayer.StarterPlayerScripts
local server = Instance.new("Script")
server.Source = [=[
local bridge=game.ReplicatedStorage.RoadReview
local replies={}
bridge.OnServerEvent:Connect(function(pl,stage)
 replies[stage]=replies[stage] or {}
 replies[stage][pl]=true
 pl:SetAttribute("Seen",true)
end)
local function waitFor(check,t,msg)
 local endAt=os.clock()+t
 repeat task.wait(.15) until check() or os.clock()>endAt
 assert(check(),msg)
end
local function all(stage,n)
 local done=0
 for _ in replies[stage] or {} do done+=1 end
 return done==n
end
local ok,msg=pcall(function()
 waitFor(function() return all("arrived",2) end,100,"arrival or map")
 local crew=game.Players:GetPlayers()
 local root=workspace.Strawn
 local function move(pl,x,y,z)
  local ch=pl.Character
  ch.PrimaryPart.Anchored=true
  ch:PivotTo(CFrame.new(x,y,z))
 end
 move(crew[1],1074,65,-3780)
 move(crew[2],1990,65,-3450)
 bridge:FireClient(crew[1],"Saddle Junction")
 bridge:FireClient(crew[2],"Last shift bus")
 waitFor(function() return all("Saddle Junction",1) and all("Last shift bus",1) end,65,"separate sites")
 print("ROAD_CREW split sites seen")
 local site="Phantom Wash Bypass"
 for _,pl in crew do move(pl,640,70,-4224) end
 local zone=assert(root:WaitForChild(site,55),"wash missing")
 local key=assert(zone:FindFirstChildWhichIsA("ProximityPrompt",true),"no prompt")
 local p=key.Parent.Position
 for i,pl in crew do
  move(pl,p.X+(if i==1 then 2 else -2),p.Y+2,p.Z)
  bridge:FireClient(pl,site)
 end
 waitFor(function() return all("claim",2) end,20,"both clients at crate")
 for _,pl in crew do pl:SetAttribute("Go",true) end
 waitFor(function() return all(site,2) end,15,"shared cooldown")
 assert(root:GetAttribute("scrap")==4 and not key.Enabled)
 return "both maps, split landmarks, two concurrent claims, four shared scrap"
end)
game:GetService("StudioTestService"):EndTest(game.HttpService:JSONEncode({ok=ok,result=tostring(msg)}))
]=]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "RoadCrew")
end)
server:Destroy()
client:Destroy()
bridge:Destroy()
assert(ok, tostring(result))
print("ROAD_CREW_QA", result)
