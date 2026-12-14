-- Verify the actual generated models against the footprint used for
-- movement, building protection and dawn parking.
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local Road=require("../src/shared/Road")
local V,F,A=rb.Vector3.new,rb.CFrame.new,rb.CFrame.Angles
local env={CFrame=rb.CFrame,Vector3=rb.Vector3,Enum=rb.Enum,Instance=rb.Instance,Color3=rb.Color3}
local Props=luau.load(fs.readFile("src/server/Props.luau"),{environment=env,debugName="Props"})()
local function scale(p)
	return V(math.abs(p.X),math.abs(p.Y),math.abs(p.Z))
end
local buggy,truck=table.unpack(Road.slots)
local models={}
for i,row in Road.slots do
	local model=Props.create(row.name,F())
	models[i]=model
	local front,rear,width=0,0,0
	for _,p in model:GetChildren() do
		local cf=p.CFrame
		local half=(scale(cf.RightVector)*p.Size.X+scale(cf.UpVector)*p.Size.Y+scale(cf.LookVector)*p.Size.Z)*.5
		front=math.max(front,half.Z-cf.Z)
		rear=math.max(rear,half.Z+cf.Z)
		width=math.max(width,2*(math.abs(cf.X)+half.X))
	end
	print(row.name,width,front,rear)
	assert(front<=row.front and rear<=row.rear and width<=row.width)
end
assert(Road.parking(32,52,10,2) and not Road.parking(32,55,10,2))
assert(Road.parking(-32,45,2,2) and not Road.parking(-32,49,2,2))
for _,row in Road.slots do
	assert(Road.inWater(row,F(800,0,6218-row.rear)))
	assert(not Road.inWater(row,F(800,0,6216-row.rear)))
	assert(Road.inWater(row,F(814,0,6239)*A(0,math.pi/2,0)))
	assert(not Road.inWater(row,F(786,0,6240)))
	assert(Road.ramp(808.6,6235,3,3) and not Road.ramp(808.6,6212,3,3))
	for z=-120,30 do assert(not Road.inWater(row,F(0,0,z))) end
	assert(Road.inWater(row,F(4,0,-44)))
	assert(not Road.inWater(row,F(3,0,-44)))
	assert(Road.inWater(row,F(0,0,-44)*A(0,math.pi/2,0)))
	assert(not Road.inWater(row,F(49,0,-44)))
	assert(Road.inWater(row,F(-48,0,-44)))
	assert(Road.inWater(row,F(16,0,-93)))
	assert(not Road.inWater(row,F(16,0,-109)))
end
local yaw=math.rad
for i=0,359 do
	local at=F(33,0,40)*A(0,yaw(i),0)
	local function point(x,z) return at*V(x,0,z) end
	for _,row in Road.slots do
		local function lot(x,z)
			local p=point(x,z)
			return Road.overlaps(row,at,p.X,p.Z,.25,.25)
		end
		assert(lot(0,0) and lot(0,row.rear) and lot(0,-row.front))
		assert(not lot(0,row.rear+.5) and not lot(0,-row.front-.5))
		assert(lot(row.width*.5,0) and not lot(-row.width*.5-.5,0))
	end
	local circle=F(0,0,-44)*A(0,yaw(i),0)
	assert(not Road.inWater(truck,circle*F(0,0,-62)))
	assert(Road.inWater(truck,circle*F(0,0,-60)) or math.abs(math.sin(yaw(i)))<.19)
	local other=at*F(0,0,22)
	assert(Road.crosses(truck,at,buggy,other) and Road.crosses(buggy,other,truck,at))
	assert(not Road.crosses(truck,at,buggy,at*F(0,0,24)))
	assert(not Road.crosses(truck,at,buggy,at*F(9,0,0)))
end
print("PASS two vehicle outlines, tail and bumper clearance, 360 headings, bay and parked truck checks")
