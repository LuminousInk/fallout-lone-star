-- Studio-only traversal in a disposable place. No camera or character edits in production.
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Source = [==[
local player=game.Players.LocalPlayer
local gui=player:WaitForChild("PlayerGui")
local last
game:GetService("RunService"):BindToRenderStep("Crossing",Enum.RenderPriority.Camera.Value+10,function()
 local view=player:GetAttribute("Crossing")
 if not view then return end
 local cam=workspace.CurrentCamera
 cam.CameraType=Enum.CameraType.Scriptable
 cam.CFrame=view
 cam.Focus=view*CFrame.new(0,0,-80)
 if view~=last then
  last=view
  pcall(function() game.StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All,false) end)
 end
 for _,v in gui:GetChildren() do if v:IsA("ScreenGui") then v.Enabled=false end end
end)
]==]
client.Parent = game.StarterPlayer.StarterPlayerScripts
local server = Instance.new("Script")
server.Source = [==[
local ok,result=pcall(function()
 local root=workspace:WaitForChild("Strawn",60)
 local function waitFor(check,t,label)
  local deadline=os.clock()+t
  repeat task.wait(.12) until check() or os.clock()>deadline
  assert(check(),label)
 end
 local players=game.Players
 waitFor(function()
  local ps=players:GetPlayers()
  return root:GetAttribute("Ready") and #ps==2 and ps[1].Character and ps[2].Character
 end,85,"startup")
 local site=game:GetService("HttpService"):JSONDecode(game.ReplicatedStorage.CountySurvey.Value).districts[7]
 local crew=players:GetPlayers()
 local V=Vector3.new
 for i,p in crew do
  p.Character.PrimaryPart.Anchored=true
  p.Character:PivotTo(CFrame.new(site.x+i*5,135,site.z))
 end
 waitFor(function() return root:FindFirstChild("Shaft 92") and root["Shaft 92"]:GetAttribute("District") end,60,"sinkhole")
 local deck=root["Shaft 92"]:GetAttribute("DeckY")
 local origin=V(site.x,deck,site.z)
 local function shot(name,eye,target)
  for _,p in crew do p:SetAttribute("Crossing",CFrame.lookAt(origin+eye,origin+target)) end
  print("SHAFT_VIEW",name)
 end
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Include
 params.FilterDescendantsInstances={workspace.Terrain}
 local function ground(x,z)
  return workspace:Raycast(V(site.x+x,350,site.z+z),V(0,-500,0),params).Position
 end
 local function lane(i) return i*5-7.5 end
 local y=ground(-92,77).Y-deck
 shot("Valet",V(-42,y+11,122),V(-96,y+7,74))
 task.wait(10)
 for i,p in crew do
  local char=p.Character
  char:PivotTo(CFrame.new(ground(26,lane(i))+V(0,4,0)))
  char.PrimaryPart.Anchored=false
  char.PrimaryPart:SetNetworkOwner(nil)
 end
 shot("Bridge",V(104,10,-6),V(300,9,0))
 local function cross(x)
  for i,p in crew do p.Character.Humanoid:MoveTo(origin+V(x,0,lane(i))) end
  local deadline=os.clock()+8
  while true do
   task.wait(.1)
   local arrived=true
   for _,p in crew do
    local pos=p.Character:GetPivot().Position-origin
    assert(p.Character.Humanoid.Health>0 and os.clock()<deadline and (pos.X<99 or pos.Y>0),p.Name.." blocked at "..tostring(pos).." toward "..x)
    if math.abs(pos.X-x)>2.2 then arrived=false end
   end
   if arrived then return end
  end
 end
 for _,x in {93,163,230,299,354,426,508,583,662,744,815,867} do
  cross(x)
  print("SHAFT_WALK",x)
  if x==163 then shot("Steamer",V(261,51,112),V(399,22,0)) end
  if x==299 then shot("Saloon",V(493,8,-1),V(387,6,0)) end
  if x==426 then shot("Promenade",V(489,54,143),V(423,19,0)) end
  if x==583 then shot("East",V(673,15,28),V(576,3,0)) end
  if x==744 then shot("Intake",V(818,28,61),V(887,6,0)) end
 end
 task.wait(3)
 -- Use the northern aisle around the intake ledger. Keep the second
 -- player on the street while the first returns to the old saloon ramps.
 local east=crew[2].Character
 local function walkTo(dest)
  east.Humanoid:MoveTo(dest)
  waitFor(function()
   local p=east:GetPivot().Position
   return ((p-dest)*V(1,0,1)).Magnitude<2 and p.Y>dest.Y and east.Humanoid.Health>0
  end,7,"Intake crossing toward "..tostring(dest))
 end
 shot("Service crossing",V(992,14,43),V(920,5,0))
 for _,pt in {{873,0},{873,-24},{914,-24},{914,0},{965,0},{1044,0}} do
  walkTo(origin+V(pt[1],0,pt[2]))
 end
 local landing=ground(1140,0)
 shot("East flats",V(1085,9,-14),landing-origin+V(42,12,8))
 walkTo((origin+V(1044,0,0)):Lerp(landing,0.5))
 for _,pt in {{1140,0},{1167,4},{1200,19},{1223,4},{1275,4}} do
  walkTo(ground(pt[1],pt[2]))
 end
 print("SHAFT_WALK","East flats")
 local walker=crew[1].Character
 walker:PivotTo(CFrame.new(origin+V(341,4,43)))
 walker.PrimaryPart:SetNetworkOwner(nil)
 shot("Ramps",V(352,29,83),V(398,19,35))
 for _,wp in {{351,2,43},{390,17,43},{391,17,30},{400,17,30},{440,34,30},{440,34,22}} do
  local dest=V(table.unpack(wp))
  walker.Humanoid:MoveTo(origin+dest)
  local limit=os.clock()+6
  repeat task.wait(.1) until ((walker:GetPivot().Position-origin-dest)*V(1,0,1)).Magnitude<1.5 or os.clock()>limit
  local pos=walker:GetPivot().Position-origin
  assert(os.clock()<limit and pos.Y>dest.Y,"Ramp blocked at "..tostring(pos).." toward "..tostring(dest))
 end
 return "Both players crossed west bank to intake. One continued to East Bank and one climbed both ramps."
end)
game:GetService("StudioTestService"):EndTest(game:GetService("HttpService"):JSONEncode({ok=ok,result=tostring(result)}))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "Shaft92")
end)
server:Destroy()
client:Destroy()
assert(ok, tostring(result))
print("SHAFT_QA", result)
