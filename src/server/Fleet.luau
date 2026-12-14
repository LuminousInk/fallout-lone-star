--!strict
-- Only restored vehicles have durable state. Seats, velocity, input and
-- network instances belong to the running session, never to the save.
local Fleet={}
Fleet.capacity=100
Fleet.limit=8160 -- Keep the long bed inside the county.
function Fleet.load(car:any,p:any):boolean
	if car.key~="truck" then return true end
	-- Older codes may contain a larger load. Preserve it until delivery.
	local moved=math.min(p.bag,math.max(0,Fleet.capacity-car.cargo))
	p.bag-=moved
	car.cargo+=moved
	return p.bag==0
end
function Fleet.unload(car:any,town:any):number
	if car.cargo<=0 or town.won or car.cf.Position.Magnitude>=60 then return 0 end
	local n=car.cargo
	car.cargo=0
	town.scrap+=n
	return n
end

function Fleet.capture(cars:any,town:any):any
	local rows:any={version=1}
	for _,car in cars do
		if town[car.key] then
			local pos,forward=car.cf.Position,car.cf.LookVector
			rows[car.key]={x=pos.X,z=pos.Z,yaw=math.atan2(-forward.X,-forward.Z),
				fuel=car.fuel,condition=car.condition,cargo=car.cargo}
		end
	end
	return rows
end

local function bounded(n:any,lo:number,hi:number):number
	assert(type(n)=="number" and n>=lo and n<=hi,"vehicle value")
	return n
end
function Fleet.validate(raw:any,town:any):any
	if raw==nil then return nil end -- pre-fleet saves keep the original full tanks
	assert(type(raw)=="table" and raw.version==1,"fleet version")
	local rows:any={version=1}
	for _,key in {"truck","buggy"} do
		local car=raw[key]
		assert((car~=nil)==town[key],"vehicle ownership")
		if car then
			assert(type(car)=="table","vehicle record")
			local cargo=bounded(car.cargo,0,if key=="truck" then 1e9 else 0)
			assert(cargo%1==0,"truck cargo")
			rows[key]={x=bounded(car.x,-Fleet.limit,Fleet.limit),z=bounded(car.z,-Fleet.limit,Fleet.limit),
				yaw=bounded(car.yaw,-3.142,3.142),fuel=bounded(car.fuel,0,100),
				condition=bounded(car.condition,0,100),cargo=cargo}
		else
			assert(car==nil,"vehicle record")
		end
	end
	return rows
end

local function brake(car:any)
	car.speed,car.turn,car.throttle,car.last=0,0,0,nil
end
function Fleet.leave(car:any,pl:any)
	if car.driver==pl then
		brake(car)
		car.driver,car.passenger=car.passenger,nil
	elseif car.passenger==pl then
		car.passenger=nil
	end
end
function Fleet.restore(car:any,record:any)
	local row=record and record[car.key]
	brake(car)
	car.driver,car.passenger=nil,nil
	car.fuel,car.condition,car.cargo=100,100,0
	car.cf=car.home
	if row then
		car.cf=CFrame.new(row.x,0,row.z)*CFrame.Angles(0,row.yaw,0)
		car.fuel,car.condition,car.cargo=row.fuel,row.condition,row.cargo
	end
	car.m:PivotTo(car.cf)
end
return table.freeze(Fleet)
