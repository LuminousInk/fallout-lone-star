-- Produce a Studio-editable preview using the same art kit as the game server.
-- Run from the project root after Rojo. The place's runtime discards this model.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local process = require("@lune/process")
local input, output = process.args[1], process.args[2]
assert(input and output and input ~= output, "Usage: lune run scripts/preview.luau build/raw.rbxl FalloutLoneStar.rbxl")
local game = rb.deserializePlace(fs.readFile(input))
local workspace = game:GetService("Workspace")
local V, F = rb.Vector3.new, rb.CFrame.new
local old = workspace:FindFirstChild("Preview")
if old then old:Destroy() end
assert(not workspace:FindFirstChild("Frontier"), "Unexpected runtime world in place source")

-- Terrain's density field is engine-only. A thin ground proxy makes this file
-- portable without serializing voxel chunks or modifying the user's Terrain.
local terrain = workspace:FindFirstChildOfClass("Terrain")
if not terrain then
	terrain = rb.Instance.new("Terrain")
	terrain.Name = "Terrain"
	terrain.Parent = workspace
end
local env = {game=game, workspace=workspace}
for _,name in {"Instance", "Enum", "Vector2", "Vector3", "CFrame", "Color3", "Region3",
	"ColorSequence", "NumberRange", "NumberSequence", "NumberSequenceKeypoint", "UDim2"} do
	env[name]=rb[name]
end
local modules = game:GetService("ServerScriptService").Game
-- Lune serializes the legacy Font enum as an incompatible FontFace. Keep the
-- default editor font on the sign artist's guarded assignments in preview.
local fontless = table.clone(env)
fontless.Enum = setmetatable({}, {__index=function(_,key)
	if key=="Font" then return nil end
	return rb.Enum[key]
end})
local yard=luau.load(modules.Yard.Source,{environment=fontless,debugName="Yard.luau"})()
local embassies
env.script=modules.World
local rulesModule=game:GetService("ReplicatedStorage").Shared.Rules
env.require=function(module)
 if module==rulesModule.Parent.Highways or module==rulesModule.Parent.Caprock then return luau.load(module.Source)() end
 if module==modules.Districts then return luau.load(module.Source,{environment=env,debugName="Districts.luau"})() end
 if module==modules.County then
  return luau.load(module.Source,{environment=env,debugName="County.luau"})()
 end
	if module==rulesModule or module==rulesModule.Parent.TrackPlan then return luau.load(module.Source)() end
	if module==modules.Embassies then return embassies end
 if module==rulesModule.Parent.Catalog then
  local view=luau.load(module.Parent.DisplayText.Source)()
  return luau.load(module.Source,{environment={script=module,require=function(v)
   assert(v==module.Parent.DisplayText)
   return view
  end}})()
 end
	assert(module==modules.Yard,"Unknown preview dependency")
	return yard
end
fontless.require=env.require
fontless.game=game
embassies=luau.load(modules.Embassies.Source,{environment=fontless,debugName="Embassies.luau"})()
local world=luau.load(modules.World.Source,{environment=env,debugName="World.luau"})()
local station=world.build(true)
assert(station.PrimaryPart and station:IsDescendantOf(workspace.Frontier),"Missing roundhouse")
local preview = workspace.Frontier
preview.Name = "Preview"
-- Reuse the live models' geometry in the edit view. Play supplies joints, tag-driven
-- animation, interactions and lighting. The preview is discarded before those run.
local profiles=luau.load(modules.Envoys.Source,{environment=env,debugName="Envoys.luau"})().profiles
local W=luau.load(game:GetService("ReplicatedStorage").Shared.DisplayText.Source)()
for i,spot in embassies.positions do
 local profile=profiles["Envoy"..i]
 local figure=rb.Instance.new("Model")
 figure.Name=W["FLeader"..i]
 figure.Parent=preview.Embassies["Outpost"..i]
 local origin=F(spot)*rb.CFrame.Angles(0,math.rad(embassies.headings[i]+180),0)
 local function place(name,_,size,at,color,material,shape)
  local body=rb.Instance.new(if shape=="W" then "WedgePart" else "Part")
  if shape=="C" then body.Shape=rb.Enum.PartType.Cylinder elseif shape=="B" then
   local oval=rb.Instance.new("SpecialMesh")
   oval.MeshType=rb.Enum.MeshType.Sphere
   oval.Parent=body
  end
  body.Size=size*profile.scale
  body.CFrame=origin*(at.Rotation+at.Position*profile.scale)
  body.Name=name body.Color=color body.Anchored=true body.CanCollide=false
  body.Material=if material==rb.Enum.Material.Neon or (shape=="B" and material==rb.Enum.Material.Fabric) then rb.Enum.Material.SmoothPlastic else material
  body.Parent=figure
  return body
 end
 profile.build(place,figure)
 assert(#figure:GetChildren()>40,"Missing envoy "..i)
end
local camera = workspace:FindFirstChildOfClass("Camera") or rb.Instance.new("Camera")
camera.Name = "Camera"
camera.Parent = workspace
local target = V(0,4,-67)
camera.CFrame = rb.CFrame.lookAt(V(-38,62,44),target)
camera.Focus = F(target)
camera.FieldOfView = 54
workspace.CurrentCamera = camera
local data=rb.serializePlace(game)
local verified=rb.deserializePlace(data)
local roundtrip=verified:GetService("Workspace")
-- Verify the exact serialized artifact. A Studio probe, a Lua file omitted
-- from the Rojo tree, or a stale runtime must never reach a checkpoint.
local expected={}
local scripts=0
local function canonical(text)
 return (text:gsub("\r\n","\n"))
end
for folder,container in {
 shared=verified:GetService("ReplicatedStorage").Shared,
 server=verified:GetService("ServerScriptService").Game,
 client=verified:GetService("StarterPlayer").StarterPlayerScripts.Game,
} do
 local dir="src/"..folder.."/"
 for _,file in fs.readDir(dir) do
  if not file:match("%.luau$") then continue end
  local name=assert(file:match("^([^.]+)%."))
  local kind=if file:match("%.client%.luau$") then "LocalScript" elseif file:match("%.server%.luau$") then "Script" else "ModuleScript"
  local instance=container:FindFirstChild(name)
  assert(instance and instance.ClassName==kind and not expected[instance],"Missing or duplicate script "..dir..file)
  assert(canonical(instance.Source)==canonical(fs.readFile(dir..file)),"Stale script "..dir..file)
  expected[instance]=true
  scripts+=1
 end
end
for _,instance in verified:GetDescendants() do
 if instance:IsA("LuaSourceContainer") then
  assert(expected[instance],"Unexpected executable in place "..instance:GetFullName())
  expected[instance]=nil
 end
end
assert(next(expected)==nil,"Script inventory mismatch")
print("PASS serialized client, shared and server source inventory",scripts)
local contents=roundtrip.Preview:GetDescendants()
local count=#contents
assert(count>3000 and roundtrip.Preview:FindFirstChild("Roundhouse"),"Preview lost during serialization")
assert(roundtrip.Preview.Roundhouse.PrimaryPart and roundtrip.CurrentCamera,"Missing arrival scene")
local catalog=env.require(rulesModule.Parent.Catalog)
assert(#catalog.locations==9,"Missing region data")
local area=0
for _,part in roundtrip.Preview["County surface"]:GetChildren() do
 assert(part.Anchored and part.CanCollide and part.Size.X<=1024 and part.Size.Z<=1024)
 assert(math.abs(part.CFrame.Position.X)+part.Size.X/2<=catalog.countyHalf)
 assert(math.abs(part.CFrame.Position.Z)+part.Size.Z/2<=catalog.countyHalf)
 area+=part.Size.X*part.Size.Z
end
assert(area==(catalog.countyHalf*2)^2-72*80,"County ground or gallery gap drifted")
local farthest=0
for _,loc in catalog.locations do
 local site=assert(roundtrip.Preview:FindFirstChild(loc.name),"Missing district: "..loc.name)
 local center=V(loc.x,0,loc.z)
 local near=math.huge
 for _,p in site:GetDescendants() do
  if p:IsA("BasePart") then near=math.min(near,(p.CFrame.Position-center).Magnitude) end
 end
 assert(near<75,"District detached from flag "..loc.key)
 farthest=math.max(farthest,center.Magnitude)
 if loc.key~="roundhouse" then assert(center.Magnitude>2200,"Compressed region "..loc.key) end
 assert(site:GetAttribute("RegionKey")==loc.key and #site:GetDescendants()>(if loc.key=="loop" then 22 else 50),loc.name)
end
assert(farthest>7500 and farthest<catalog.countyHalf)
print("PASS county ground, open shaft, district anchors and maximum direct trip",area,farthest)
-- The race strip stays at grade. Check its barriers against the tracks.
local columns={}
for _,p in roundtrip.Preview[catalog.locations[8].name]:GetDescendants() do
 if p:IsA("BasePart") then
  if p.Parent.Name=="ROAD SERVICE" then
   assert(p.CFrame.Z-catalog.locations[8].z>=32 and p.CFrame.Y+p.Size.Y/2<18,"Garage outside its lot")
  else assert(p.CFrame.Y+p.Size.Y/2<8,"Unexpected elevated Loop structure") end
 end
 if p:IsA("BasePart") and p.CanCollide then
  table.insert(columns,p)
 end
end
assert(#columns>=7,"Missing race strip barriers")
local samples=0
local plan=env.require(rulesModule.Parent.TrackPlan)
local function clearance(x,z)
 for _,p in columns do
  local pt=p.CFrame:PointToObjectSpace(V(x,p.CFrame.Position.Y,z))
  local dx=math.max(0,math.abs(pt.X)-p.Size.X/2)
  local dz=math.max(0,math.abs(pt.Z)-p.Size.Z/2)
  assert(dx^2+dz^2>=(plan.halfGauge+.4)^2,"Loop obstructs track at "..x..","..z.." / "..tostring(p.CFrame.Position))
 end
 samples+=1
end
for x=37,195 do clearance(x,56) end
plan.each(function(_,sample,_,length)
 local n=math.ceil(length)
 for i=0,n do
  local x,z=sample(i/n)
  if x>=30 then clearance(x,z) end
 end
end,function() end)
print("PASS nine named destinations and at-grade Loop clearance",samples)
-- The repaired generator can activate hidden fixtures in play. The starting
-- scene must never have lit signs, active furnaces, or a powered yard.
for _,object in contents do
	if object:IsA("Light") or object:IsA("Fire") or object:IsA("Smoke") then
		assert(not object.Enabled,"Live fixture in derelict preview: "..object.Name)
	elseif object:IsA("BasePart") and object.Material==rb.Enum.Material.Neon then
		assert(object.Transparency==1,"Emissive part in derelict preview: "..object.Name)
	end
end
fs.writeFile(output,data)
print(("Wrote %s • %d preview objects • %d bytes"):format(output,count,#data))
