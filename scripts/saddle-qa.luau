-- Run in an isolated local Studio copy. No imported code or live place writes.
local folder = game.ServerScriptService.Strawn
local probe = Instance.new("ModuleScript")
local prelude = assert(folder.Start.Source:match("^(.-)local dispatchers = require"), "Missing startup plan")
probe.Source = prelude
	.. [=[
rewardOre=function() end
local sites=require(script.Parent.Saddle)
local result={}
local function inspect(site)
	local folderName=if site.x<1500 then "Saddle Junction" else "Last shift bus"
	local cx,cz=math.floor(site.x/128),math.floor(site.z/128)
	tile(cx,cz)
	buildNear(site.x,site.z)
	buildNear(site.x,site.z)
	local scene=assert(root:FindFirstChild(folderName),folderName)
	local count=0
	for _,v in root:GetChildren() do
		if v.Name==folderName then count+=1 end
	end
	assert(count==1,"duplicate landmark")
	local minimum=math.huge
	for _,p in scene:GetDescendants() do
		assert(not p:IsA("LuaSourceContainer"),"unexpected code")
		if not p:IsA("BasePart") then continue end
		assert(p.Anchored and not p.CanTouch,p.Name)
		for i=-1,1,2 do for j=-1,1,2 do for k=-1,1,2 do
			local point=p.CFrame*(p.Size*Vector3.new(i,j,k)/2)
			assert(math.floor(point.X/128)==cx and math.floor(point.Z/128)==cz,p.Name.." outside tile")
			assert(site.reserved(point.X,point.Z,0),p.Name.." outside reservation")
			for _,r in highways do
				local start=Vector3.new(r.ax,0,r.az)
				local d=Vector3.new(r.bx,0,r.bz)-start
				local delta=Vector3.new(point.X,0,point.Z)-start
				minimum=math.min(minimum,(delta-d*math.clamp(delta:Dot(d)/d:Dot(d),0,1)).Magnitude-r.halfWidth-r.shoulder)
			end
		end end end
	end
	assert(minimum>10,folderName.." shoulder "..minimum)
	for _,v in scene:GetChildren() do
		if not v:IsA("Model") then continue end
		local foot=v:GetPivot()
		local y=ground.required(foot.X,foot.Z).Y
		assert(math.abs(foot.Y-y)<0.7,v.Name.." off surface")
		if v.Name=="Litter" then
			assert(v.TrashPile.CFrame.LookVector.Y>0.95,"litter faces underground")
		end
	end
	print("SADDLE_GEOMETRY",folderName,minimum)
	table.insert(result,scene)
end
for _,site in sites do inspect(site) end
return result
]=]
probe.Parent = folder
local ok, scenes = pcall(require, probe)
if not ok then
	print("SADDLE_FAILURE", tostring(scenes))
end
local bank = game.ServerStorage.Salvage
local failed, total = {}, 0
for _, name in { "FireDrum", "Bus", "Litter", "Couch", "Cargo", "Wreck", "Hulk" } do
	game:GetService("ContentProvider"):PreloadAsync({ bank[name] }, function(uri, status)
		total += 1
		if status ~= Enum.AssetFetchStatus.Success then
			print("UNAVAILABLE", name, tostring(uri):sub(1, 95), status.Name)
			table.insert(failed, name)
		end
	end)
end
print("SADDLE_QA", ok, total, #failed)
assert(ok and total > 0 and #failed == 0, "Saddle QA failed")
probe:Destroy()
