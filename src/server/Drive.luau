--!nonstrict
-- Both vehicles pivot at the cab. Use the entire chassis for clearance,
-- including the long arc traced by the truck's rear bumper when steering.
local Road=require(game:GetService("ReplicatedStorage").Shared.Road)
local Drive={}
local limit=require(script.Parent.Fleet).limit
local V,F=Vector3.new,CFrame.new
local min,max,abs=math.min,math.max,math.abs
local freight={
	Freight_CrateA=1,Freight_CrateB=8,Freight_CrateC=15,
	Freight_BarrelA=25,Freight_BarrelB=40,Freight_Tarp=55,Freight_Strap=55,
}
function Drive.attach(car,row)
	car.row=row
	car.lightParts={}
	local floor=1.05
	car.size=V(row.width,row.roof-floor,row.front+row.rear)
	car.offset=F(0,(row.roof+floor)*.5,Road.offset(row))
	for _,p in car.m:GetChildren() do
		local head=p.Name:match("^Headlamp_")
		if not head and not p.Name:match("^Taillight_") then continue end
		table.insert(car.lightParts,p)
		if head then
			local light=Instance.new("SpotLight")
			-- Lenses are cylinders whose local X points toward the road.
			light.Face=Enum.NormalId.Right
			light.Range=56 light.Angle=65 light.Brightness=3.7
			light.Enabled=false light.Color=Color3.fromRGB(255,222,161)
			light.Parent=p
		end
	end
end
function Drive.present(car,phase)
	local lamps=car.driver~=nil and phase~=1 and car.fuel>0 and car.condition>0
	if lamps~=car.lit then
		car.lit=lamps
		for _,part in car.lightParts do
			part.Material=if lamps then Enum.Material.Neon else Enum.Material.Metal
			local light=part:FindFirstChildWhichIsA("SpotLight")
			if light then light.Enabled=lamps end
		end
	end
	local amount=car.cargo
	if car.shown~=amount then
		car.shown=amount
		car.m:SetAttribute("Cargo",amount)
		if car.key=="truck" then
			for name,threshold in freight do
				local p=car.m:FindFirstChild(name)
				if not p then continue end
				p.Transparency=if amount>=threshold then 0 else 1
				p.CanQuery=amount>=threshold
			end
		end
	end
end
local function occupied(cars,car,cf)
	for _,other in cars do
		if other~=car and Road.crosses(car.row,cf,other.row,other.cf) then return true end
	end
	return false
end
function Drive.new(cars,built)
	local objects={workspace.Frontier,built}
	local cast=RaycastParams.new()
	cast.FilterType=Enum.RaycastFilterType.Include cast.FilterDescendantsInstances=objects
	cast.RespectCanCollide=true
	local test=OverlapParams.new()
	test.FilterType=Enum.RaycastFilterType.Include test.FilterDescendantsInstances=objects
	test.RespectCanCollide=true test.MaxParts=1
	local function blocked(car,cf)
		return Road.inWater(car.row,cf) or occupied(cars,car,cf) or #workspace:GetPartBoundsInBox(cf*car.offset,car.size,test)>0
	end
	local physics={}
	function physics.exit(car)
		for _,z in {0,3,-3} do
			for _,side in {1,-1} do
				local dest=car.cf*F(6*side,4,z)
				local x,y=dest.X,dest.Z
				local clear=true
				for _,other in cars do
					if other~=car and Road.overlaps(other.row,other.cf,x,y,3,3) then clear=false break end
				end
				if clear and not Road.ramp(x,y,3,3) and (abs(x)<5 or x*x+(y+44)^2>46^2)
					and #workspace:GetPartBoundsInBox(dest,V(3,6,3),test)==0 then return dest end
			end
		end
		-- In a narrow passage exit above the cab, never inside a wall.
		return car.cf*F(0,car.row.roof+4,0)
	end
	function physics.tick(car,dt,economy)
		if os.clock()-(car.last or 0)>1 then car.throttle=0 car.turn=0 end
		local running=car.fuel>0 and car.condition>0
		local maxSpeed=if car.key=="buggy" then 88 else 68
		car.speed+=((if running then car.throttle*maxSpeed else 0)-car.speed)*min(1,dt*3.5)
		local cf=car.cf
		-- Limit motion at each outside corner to about one stud per test.
		local angle=if running then -car.turn*dt*1.94 else 0
		if angle~=0 then
			local n=math.ceil(abs(angle)*car.row.rear)
			local turn=CFrame.Angles(0,angle/n,0)
			for _=1,n do
				local trial=cf*turn
				if blocked(car,trial) then break end
				cf=trial
			end
		end
		local step=cf.LookVector*dt*car.speed
		if step.Magnitude>.01 then
			local dest=cf+step
			if abs(dest.X)>limit or abs(dest.Z)>limit or Road.inWater(car.row,dest) or occupied(cars,car,dest)
				or workspace:Blockcast(cf*car.offset,car.size,step,cast) then
				if abs(car.speed)>24 then car.condition=max(0,car.condition-4) end
				car.speed=0
			else
				cf=dest
				car.fuel=max(0,car.fuel-step.Magnitude*economy)
			end
		end
		if car.cf~=cf then car.cf=cf car.m:PivotTo(cf) end
	end
	return physics
end
return Drive
