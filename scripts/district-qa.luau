-- Studio-only survey on a private QA copy. Visit every site twice in one server.
local test = game:GetService("StudioTestService")
local server = Instance.new("Script")
server.Name = "SurveyTest"
server.Source = [==[
local ok,result=pcall(function()
 local root=workspace:WaitForChild("Strawn",60)
 local data=game:GetService("HttpService"):JSONDecode(game.ReplicatedStorage:WaitForChild("CountySurvey",90).Value)
 local players=game.Players
 local deadline=os.clock()+90
 repeat task.wait(.25) until os.clock()>deadline or root:GetAttribute("Ready") and #players:GetPlayers()==2 and players:GetPlayers()[2].Character
 local crew=players:GetPlayers()
 local function count(site)
  local found,model=0,nil
  for _,m in root:GetChildren() do
   if m:GetAttribute("District")==site.key then found+=1 model=m end
  end
  assert(found<2,"Duplicate "..site.key)
  return model
 end
 local rendered,stock=0,0
 local sites={2,3,4,5,6,7,8}
 for pass=1,2 do
  for _,i in sites do
   local site=data.districts[i]
   for j,pl in crew do
    local char=pl.Character
    char.PrimaryPart.Anchored=true
    char:PivotTo(CFrame.new(site.x+j*4,100,site.z))
   end
   local limit=os.clock()+35
   repeat task.wait(.4) until count(site) or os.clock()>limit
   local model=assert(count(site),"Missing "..site.key)
   if pass==1 then
    local n,assets=0,0
    for _,p in model:GetDescendants() do
     if p:GetAttribute("StoreId") then assets+=1 end
     if p:IsA("BasePart") then
      assert(p.Anchored and not p.CanTouch,"Loose "..p:GetFullName())
      n+=1
     end
    end
    print("SURVEY_SITE",site.key,n,assets)
    assert(n>0 and assets>0,"Missing architecture or assets "..site.key)
    rendered+=n stock+=assets
   end
  end
 end
 for _,i in sites do assert(count(data.districts[i])) end
 return string.format("7 sites, 2 players, 2 passes, %d parts, %d premade placements",rendered,stock)
end)
game:GetService("StudioTestService"):EndTest(game:GetService("HttpService"):JSONEncode({ok=ok,result=tostring(result)}))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return test:ExecuteMultiplayerTestAsync(2, "Districts")
end)
server:Destroy()
assert(ok, tostring(result))
print("SURVEY_QA", result)
