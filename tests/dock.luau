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
local cf=rb.CFrame.new(0,.673,-151)
yard.engine(engine,live,boost,cf)
local wheels,parts,solids=0,0,0
local min,max=math.huge,-math.huge
for _,p in model:GetDescendants() do
 if p:IsA("BasePart") then
  parts+=1
  if p.CanCollide then solids+=1 end
  assert(p.Anchored)
  if p.Name=="Driving wheel" then
   wheels+=1
   assert(math.abs(p.CFrame.Position.Y-p.Size.Y/2-.673)<.01)
  end
  for _,i in {-1,1} do for _,j in {-1,1} do for _,k in {-1,1} do
   local v=p.CFrame*rb.Vector3.new(p.Size.X*i/2,p.Size.Y*j/2,p.Size.Z*k/2)
   assert(math.abs(v.X)<10 and v.Y<26 and v.Y>.55 and v.Z > -195 and v.Z < -103,p.Name.." "..tostring(v))
   min=math.min(min,v.Z) max=math.max(max,v.Z)
  end end end
 elseif p:IsA("Light") or p:IsA("Smoke") then assert(not p.Enabled) end
end
assert(wheels==18 and parts<=550 and solids<=16 and max-min>78)
assert(#live:GetChildren()==7 and #boost:GetChildren()==2)
print("PASS dock clearance, wheel contact and staged fixtures",parts,solids,max-min)
local R=require("../src/shared/Rules")
local depot=yard.build(rb.Instance.new("Folder"),R.wrecks,true)
assert(depot:GetAttribute("FloorArea")>=18000)
assert(depot:GetAttribute("PitDiameter")>max-min)
local bays,exits,cars=1,0,0
local shed=depot["Engine shed"]
for _,v in shed:GetChildren() do
 if v.Name=="Stall" then
  bays+=1
  local offset=v.CFrame.Position-rb.Vector3.new(0,v.CFrame.Position.Y,-44)
  assert(math.abs(offset.Magnitude-57.92)<.02)
 end
end
for _,p in depot.Turntable:GetChildren() do if p.Name=="Access ramp" then exits+=1 end end
for _,p in depot["Dead rolling stock"]:GetChildren() do
 if p.Name=="Derailment" then
  cars+=1
  assert(R.inWreck(p.CFrame.Position.X,p.CFrame.Position.Z,1,1))
 end
end
assert(bays==9 and exits==8 and cars==7)
assert(depot.Shed_09.WestTek_TankCar_17.Tank.CanCollide)
assert(depot["No. 6"].Governor.CFrame.Position.Z< -100)
assert(depot.Turntable.Feeder.CFrame.Position.Z>0)
for tier=0,4 do
 local town=R.town() town.reactorTier=tier town.generator=tier>=2
 for angle=0,359 do
  local x,z=R.approach(town,math.rad(angle))
  assert(x*x+z*z>R.radius(town)^2 and not R.yardObstacle(x,z,6,6))
 end
end
print("PASS semicircle, exits, wrecks, inventory and 1,800 spawn checks",depot:GetAttribute("FloorArea"))
