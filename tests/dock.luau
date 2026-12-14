local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local env={}
for _,k in {"Instance","Vector2","Vector3","CFrame","Color3","UDim2"} do env[k]=rb[k] end
env.Enum=setmetatable({}, {__index=function(_,k)
 if k=="Font" then return nil end
 return rb.Enum[k]
end})
local yard=luau.load(fs.readFile("src/server/Yard.luau"),{environment=env,debugName="Yard"})()
local model=rb.Instance.new("Model")
local function layer(name)
 local l=rb.Instance.new("Folder") l.Name=name l.Parent=model return l
end
local engine,live,boost=layer("No. 6"),layer("Live"),layer("Overdrive")
local cf=rb.CFrame.new(0,.62,-54)
yard.engine(engine,live,boost,cf)
local wheels,parts,solids=0,0,0
local min,max=100,-100
for _,p in model:GetDescendants() do
 if p:IsA("BasePart") then
  parts+=1
  if p.CanCollide then solids+=1 end
  assert(p.Anchored)
  if p.Name=="Driving wheel" then
   wheels+=1
   assert(math.abs(p.CFrame.Position.Y-p.Size.Y/2-.62)<.01)
  end
  for _,i in {-1,1} do for _,j in {-1,1} do for _,k in {-1,1} do
   local v=p.CFrame*rb.Vector3.new(p.Size.X*i/2,p.Size.Y*j/2,p.Size.Z*k/2)
   assert(math.abs(v.X)<10 and v.Y<26 and v.Y>.55 and v.Z > -100 and v.Z < -10,p.Name.." "..tostring(v))
   min=math.min(min,v.Z) max=math.max(max,v.Z)
  end end end
 elseif p:IsA("Light") or p:IsA("Smoke") then assert(not p.Enabled) end
end
assert(wheels==18 and parts<=550 and solids<=16 and max-min>78)
assert(#live:GetChildren()==7 and #boost:GetChildren()==2)
print("PASS dock clearance, wheel contact and staged fixtures",parts,solids,max-min)
