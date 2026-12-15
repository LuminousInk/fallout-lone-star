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
 local site=game:GetService("HttpService"):JSONDecode(game.ReplicatedStorage.CountySurvey.Value).districts[8]
 local crew=players:GetPlayers()
 local V=Vector3.new
 for i,p in crew do
  p.Character.PrimaryPart.Anchored=true
  p.Character:PivotTo(CFrame.new(site.x+i*5,135,site.z))
 end
 local district
 waitFor(function()
  for _,child in root:GetChildren() do
   if child:GetAttribute("District")==site.key then district=child return true end
  end
 end,55,"I20")
 local motels={}
 for _,unit in district:GetChildren() do
  if unit.Name=="motel" then table.insert(motels,unit) end
 end
 assert(#motels==2,"missing motel")
 table.sort(motels,function(a,b) return a.Plinth.Position.X<b.Plinth.Position.X end)
 for i,unit in motels do
  local p=crew[i]
  local ch=p.Character
  local slab=unit.Plinth
  local base=slab.CFrame*CFrame.new(0,slab.Size.Y*.5,0)
  local function shot(id,eye,target)
   for _,pl in crew do pl:SetAttribute("Crossing",CFrame.lookAt(base*eye,base*target)) end
   print("MOTEL_VIEW",id..i)
  end
  local params=RaycastParams.new()
  params.FilterType=Enum.RaycastFilterType.Include
  params.FilterDescendantsInstances={workspace.Terrain}
  local outside=unit.Threshold
  local z=24+outside.Size.Z+2
  local hit=workspace:Raycast(base*V(0,180,z),V(0,-420,0),params)
  ch:PivotTo(CFrame.new(hit.Position+V(0,4,0)))
  ch.PrimaryPart.Anchored=false
  ch.PrimaryPart:SetNetworkOwner(nil)
  local rise=unit.Gallery.Position.Y-base.Y+.5
  local turn=slab.Size.X/2-9
  local function walk(x,y,z)
   ch.Humanoid:MoveTo(base*V(x,y,z))
   local deadline=os.clock()+6
   local pos
   repeat
    task.wait(.08)
    pos=base:PointToObjectSpace(ch:GetPivot().Position)
   until (V(pos.X,0,pos.Z)-V(x,0,z)).Magnitude<1.65 or os.clock()>deadline
   assert(os.clock()<deadline and pos.Y>y and pos.Y<y+6,"Motel "..i.." stopped at "..tostring(pos).." toward "..tostring(V(x,y,z)))
  end
  shot("Court",V(32,12,93),V(0,13,22))
  task.wait(8)
  walk(0,0,12)
  shot("Lobby",V(-12,6,19),V(-28,4,6))
  task.wait(6)
  walk(0,0,-16)
  shot("Ramp",V(-4,7,-12),V(turn,10,-16))
  walk(turn,rise,-16)
  walk(turn,rise,3)
  walk(0,rise,3)
  shot("Balcony",V(-32,rise+6,28),V(18,rise+3,28))
  walk(0,rise,27.5)
  walk(-20,rise,27.5)
  task.wait(4)
  print("MOTEL_PASS",i)
 end
 return "2 clients, both motel entrances, ramps and galleries walked"
end)
game:GetService("StudioTestService"):EndTest(game:GetService("HttpService"):JSONEncode({ok=ok,result=tostring(result)}))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "MotorCourts")
end)
server:Destroy()
client:Destroy()
assert(ok, tostring(result))
print("MOTEL_QA", result)
