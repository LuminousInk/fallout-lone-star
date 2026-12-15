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
 local sites=game:GetService("HttpService"):JSONDecode(game.ReplicatedStorage.CountySurvey.Value).districts
 local crew=players:GetPlayers()
 local V=Vector3.new
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Include
 params.FilterDescendantsInstances={workspace.Terrain}
 for _,index in {4,3} do
  local site=sites[index]
  local webb=index==4
  local x,z=if webb then -82 else 53,if webb then -40 else 18
  local function lane(i) return if i==1 then -2.25 else 2.25 end
  for i,p in crew do
   local ch=p.Character
   ch.PrimaryPart.Anchored=true
   ch:PivotTo(CFrame.new(site.x+x+lane(i),125,site.z+z))
  end
  local district
  waitFor(function()
   for _,unit in root:GetChildren() do
    if unit:GetAttribute("District")==site.key then district=unit return true end
   end
  end,60,site.key)
  local floor=district:FindFirstChild("Alert floor")
  local deck=if webb then floor.Position.Y+floor.Size.Y/2 else district:GetAttribute("DeckY")
  local origin=V(site.x,deck,site.z)
  local function shot(id,eye,target)
   for _,p in crew do p:SetAttribute("Crossing",CFrame.lookAt(origin+eye,origin+target)) end
   print("BAY_VIEW",id)
  end
  for i,p in crew do
   local hit=workspace:Raycast(V(site.x+x+lane(i),350,site.z+z),V(0,-500,0),params)
   local ch=p.Character
   ch:PivotTo(CFrame.new(hit.Position+V(0,4,0)))
   ch.PrimaryPart.Anchored=false
   ch.PrimaryPart:SetNetworkOwner(nil)
  end
  local function walk(dx,dz,inside)
   for i,p in crew do
    p.Character.Humanoid:MoveTo(origin+V(dx+lane(i),0,dz))
   end
   local deadline=os.clock()+6
   while true do
    task.wait(.1)
    local reached=true
    for i,p in crew do
     local pos=p.Character:GetPivot().Position-origin
     local delta=pos-V(dx+lane(i),0,dz)
     assert(os.clock()<deadline and p.Character.Humanoid.Health>0,site.key.." "..p.Name.." blocked at "..tostring(pos).." heading to "..dx..","..dz)
     if delta.X^2+delta.Z^2>4 then reached=false
     elseif inside then assert(pos.Y>0 and pos.Y<6,"Missed slab "..tostring(pos)) end
    end
    if reached then return end
   end
  end
  if webb then
   local surface=RaycastParams.new()
   surface.FilterType=Enum.RaycastFilterType.Include
   surface.FilterDescendantsInstances={district}
   for _,offset in {-4,0,4} do
    for j=-28,20,2 do
     local at=origin+V(-82+offset,8,j)
     local pad=workspace:Raycast(at,V(0,-50,0),surface)
     local terrain=workspace:Raycast(at,V(0,-50,0),params)
     assert(pad and terrain and pad.Position.Y>=terrain.Position.Y-.05,"Apron clipping at "..offset..","..j)
    end
   end
   shot("Hangar",V(-112,14,-48),V(-78,14,36))
   task.wait(7)
   walk(-82,9)
   shot("Workshop",V(-97,9,25),V(-117,9,45))
   walk(-82,50,true)
   task.wait(6)
   walk(-82,83,true)
   shot("Service",V(-64,7,35),V(-37,6,55))
   task.wait(6)
   walk(-82,34,true)
   walk(-82,-40)
  else
   shot("Dock",V(28,8,24),V(67,10,-29))
   task.wait(7)
   walk(53,-20,true)
   shot("Door",V(54,6,2),V(49,6,-66))
   walk(53,-40,true)
   walk(46,-49,true)
   task.wait(5)
   shot("Racks",V(44,7,-46),V(78,7,-88))
   walk(46,-90,true)
   task.wait(6)
   walk(46,-49,true)
   walk(53,-40,true)
   walk(53,-20,true)
   walk(53,18)
  end
  print("BAY_PASS",site.key)
 end
 return "Both clients walked Hangar 3 and Dock 01 in both directions"
end)
game:GetService("StudioTestService"):EndTest(game:GetService("HttpService"):JSONEncode({ok=ok,result=tostring(result)}))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "Bays")
end)
server:Destroy()
client:Destroy()
assert(ok, tostring(result))
print("BAY_QA", result)
