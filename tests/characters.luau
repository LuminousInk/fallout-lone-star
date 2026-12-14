-- Build the live templates with Lune. Skip only tag registration and Model:PivotTo,
-- which require a live game. Attachments and joint frames remain the game's own.
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local modules={}
local env={game={GetService=function() return {} end},script={Parent=modules},require=function(m) return m end}
for _,k in {"Vector3","Vector2","CFrame","Color3","Enum","Instance","UDim2"} do env[k]=rb[k] end
for _,name in {"IronMachines","Residents","Envoys","Units"} do
 local src=fs.readFile("src/server/"..name..".luau")
 if name=="Units" then src=src:gsub("return Units%s*$","return template") end
 modules[name]=luau.load(src,{environment=env,debugName=name})()
end
local kinds={"Medic","Engineer","Driver","Officer","Worker","Scout","Trader","Mercenary","Collector","Scrapper","Runner","Brute","Howler","Spitter","Wrecker","Colossus","Iron Chief","Warboss"}
for n=1,7 do table.insert(kinds,"Envoy"..n) end
local total=0
for _,kind in kinds do
 local rig=modules.Units(kind)
 local bones,links={},{}
 local meshes=0
 for _,v in rig:GetDescendants() do
  if v:IsA("Motor6D") then
   assert(not bones[v.Name] and v.Part0 and v.Part1,kind.." joint "..v.Name)
   local a,b=v.Part0.CFrame*v.C0,v.Part1.CFrame*v.C1
   assert((a.Position-b.Position).Magnitude<.001,kind.." pivot "..v.Name)
   bones[v.Name]=true
  end
  if v:IsA("Motor6D") or v:IsA("WeldConstraint") then
   assert(v.Part1 and v.Part0 and not links[v.Part1],kind.." attachment")
   links[v.Part1]=v.Part0
  elseif v:IsA("SpecialMesh") and v.MeshType==rb.Enum.MeshType.Sphere then meshes+=1
  elseif v:IsA("Part") then assert(v.Shape~=rb.Enum.PartType.Ball,"Ball parts collapse nonuniform proportions") end
 end
 for _,key in {"Hips","Chest","Head","ArmL","ArmR","ElbowL","ElbowR","ThighL","ThighR","ShinL","ShinR"} do
  assert(bones["Drive"..key],kind.." missing "..key)
 end
 for _,v in rig:GetChildren() do
  if v:IsA("BasePart") and v~=rig.PrimaryPart then
   local node=v
   for _=1,25 do
    node=links[node]
    if not node or node==rig.PrimaryPart then break end
   end
   assert(node==rig.PrimaryPart,kind.." detached "..v.Name)
  end
 end
 if kind~="Collector" and kind~="Envoy4" then assert(meshes>=15,kind.." missing anatomy") end
 total+=meshes
 rig:Destroy()
end
print("PASS",#kinds,"actor rigs, all walker joints, parent chains and",total,"contoured shapes")
