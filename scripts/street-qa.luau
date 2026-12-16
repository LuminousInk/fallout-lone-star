-- Run on an isolated local QA copy only. No camera or player changes in release.
local test = game:GetService("StudioTestService")
local server = Instance.new("Script")
local client = Instance.new("LocalScript")
client.Name = "FieldCamera"
client.Source = [==[
local player=game:GetService("Players").LocalPlayer
local gui=player:WaitForChild("PlayerGui")
local sg=game:GetService("StarterGui")
pcall(function() sg:SetCoreGuiEnabled(Enum.CoreGuiType.All,false) end)
local shot
game:GetService("RunService"):BindToRenderStep("FieldSurvey",Enum.RenderPriority.Camera.Value+20,function()
 local frame=player:GetAttribute("View")
 if not frame then return end
 local cam=workspace.CurrentCamera
 cam.CameraType=Enum.CameraType.Scriptable
 cam.CFrame=frame
 cam.FieldOfView=63
 cam.Focus=frame*CFrame.new(0,0,-75)
 if shot~=frame then
  print("STREET_FRAME",player:GetAttribute("Location"))
  shot=frame
 end
 for _,v in gui:GetChildren() do if v:IsA("ScreenGui") then v.Enabled=false end end
end)
]==]
server.Source = [==[
local ok,result=pcall(function()
 local root=workspace:WaitForChild("Strawn",60)
 local data=game:GetService("HttpService"):JSONDecode(game.ReplicatedStorage:WaitForChild("CountySurvey",90).Value)
 local players=game.Players
 local deadline=os.clock()+90
 repeat task.wait(.25) until os.clock()>deadline or root:GetAttribute("Ready") and players:GetPlayers()[1] and players:GetPlayers()[1].Character
 local pl=players:GetPlayers()[1]
 local char=pl.Character
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Include
 params.FilterDescendantsInstances={workspace.Terrain}
 local function visit(i,x,z,elev,tx,tz,aim,label,bx,bz)
  local site=data.districts[i]
  local block
  if label then
   block=site.key.." street "..math.floor((site.x+bx)/192).."/"..math.floor((site.z+bz)/192)
  end
  char.PrimaryPart.Anchored=true
  char:PivotTo(CFrame.new(site.x+x,310,site.z+z))
  local limit=os.clock()+45
  repeat
   task.wait(.25)
   for _,m in root:GetChildren() do
    if m:GetAttribute("District")==site.key and (not block or root:FindFirstChild(block)) then
     local function at(a,b,h)
      return assert(workspace:Raycast(Vector3.new(site.x+a,350,site.z+b),Vector3.new(0,-500,0),params)).Position+Vector3.new(0,h,0)
     end
     local from=at(x,z,elev)
     pl:RequestStreamAroundAsync(from,5)
     local to=at(tx,tz,aim)
     pl:SetAttribute("Location",label or site.key)
     pl:SetAttribute("View",CFrame.lookAt(from,to))
     print("STREET_SHOT",label or site.key,from)
     task.wait(13)
     return
    end
   end
  until os.clock()>limit
  error("Missing "..(block or site.key))
 end
 -- The first frames cover the new streets. Each shot waits for the block
 -- containing its landmark as well as the district itself.
 visit(8,-159,-375,7,-249,-477,14,"Gate Street",-197,-386)
 visit(3,-557,608,7,-403,608,13,"Company bus",-458,624)
 visit(3,248,545,7,371,542,13,"Freight market",358,497)
 visit(5,-658,127,7,-546,110,12,"Lease 17 shift change",-548,101)
 visit(7,1200,19,7,1052,0,43,"East flats",1153,25)
 visit(7,617,-279,192,430,0,64,"Shaft 92 storm",144,-435)
 visit(8,73,-18,6,96,-100,12)
 visit(2,-49,113,6,-95,21,12)
 visit(4,-81,-29,6,-82,57,17)
 visit(6,-4,18,6,-23,-86,22)
 visit(3,23,65,6,89,-54,13)
 visit(5,-117,-23,6,-42,71,22)
 visit(7,42,0,7,169,0,11)
 visit(7,61,82,46,161,0,5)
 visit(7,114,-41,16,177,0,3)
 return "7 districts, 15 camera positions"
end)
game:GetService("StudioTestService"):EndTest(game:GetService("HttpService"):JSONEncode({ok=ok,result=tostring(result)}))
]==]
client.Parent = game.StarterPlayer.StarterPlayerScripts
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return test:ExecuteMultiplayerTestAsync(1, "Street")
end)
server:Destroy()
client:Destroy()
assert(ok, tostring(result))
print("STREET_QA", result)
