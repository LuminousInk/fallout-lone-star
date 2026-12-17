local rb,fs,luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local rules = require("../fresh/WorkshopRules")
local a,b,c = {},{},{}
local state = {remaining=0,GetAttribute=function(self,k) return self[k] end}
assert(rules.authorized(a,a,rules.open(state)) and not rules.authorized(b,a,true))
assert(rules.successor({a,b,c},a)==b and rules.successor({a,b,c},c)==a)
assert(rules.successor({b,c},a)==b and rules.successor({},a)==nil)
state.remaining=1
assert(not rules.open(state))
state.remaining=0
state.GameOver=true
assert(not rules.open(state))
local file=require("@lune/process").args[1]
local bank=rb.deserializePlace(fs.readFile(file)):GetService("ServerStorage"):FindFirstChild("WorkshopPayload")
if not bank then
	assert(not fs.isFile("kit/WorkshopPayload.rbxm"), "workshop missing from build")
	print("Private workshop kit absent, only role rules tested")
	return
end
local kit,plot=bank.CampBuild,bank.Plot1
local env=table.clone(rb)
env.game={GetService=function() return {GenerateGUID=function() return "WorkshopTest" end} end}
env.os={clock=function() return 100 end}
local function read(m) return luau.load(m.Source,{environment=env})() end
local geometry=read(kit.Geometry)
env.require=function(m) assert(m==kit.Geometry) return geometry end
assert(#kit.Catalog:GetChildren()==77 and read(kit.Settings).BuildLimit==200)
assert(not kit.CampBuildClient.Disabled)
luau.compile(kit.CampBuildClient.Source)
rb.implementMethod("Model","PivotTo",function(self,cf)
	local lo,hi=geometry.bounds(self)
	local pivot=rb.CFrame.new((lo+hi)/2)
	local delta=cf*pivot:Inverse()
	for _,p in geometry.parts(self) do p.CFrame=delta*p.CFrame end

end)
a.SetAttribute=function(self,k,v) self[k]=v end
local data={Builds={}}
local session={plot=plot,profile={Data=data,IsActive=function() return true end},ready=true}
local restore,_,handle=read(bank.Placement)(kit,{[a]=session},{Count=200})
local function call(player,action,t)
	session.last=0
	return handle(player,action,t).ok
end
local t={X=0,Y=10,Z=0,Yaw=0}
assert(not call(b,"Place",t))
for _,asset in kit.Catalog:GetChildren() do
	t.Asset=asset.Name
	if call(a,"Place",t) then break end
end
assert(#data.Builds==1 and a.BuildCount==1)
t.Id=data.Builds[1].Id
t.X=250
assert(not call(a,"Move",t))
t.X=0/0
assert(not call(a,"Move",t))
t.X=1
assert(call(a,"Move",t))
plot.Structures:ClearAllChildren()
assert(restore(plot,data.Builds[1]) and plot.Structures:FindFirstChild(t.Id))
assert(not call(b,"Delete",t) and call(a,"Delete",t) and #data.Builds==0)
data.Builds=table.create(200,{})
assert(not call(a,"Place",t))
print("PASS workshop catalog, builder rotation, wave locks, place, bounds, move, restore, scrap and budget")
