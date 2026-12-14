--!strict
-- Vehicle roots sit under the driver's seat. X points right and the long
-- part of the truck bed is behind that root, along positive local Z.
local Road={}
Road.slots=table.freeze({
	table.freeze({name="Buggy",key="buggy",x=-32,z=38,width=8.1,front=6.1,rear=8.5,roof=5.5}),
	table.freeze({name="Truck",key="truck",x=32,z=36,width=8.7,front=9.1,rear=17.3,roof=6.7}),
})
function Road.offset(row:any):number return (row.rear-row.front)*.5 end
-- Project a lot and the oriented vehicle onto all four axes. Adjacent
-- edges can touch. This is shared by client previews and server requests.
function Road.overlaps(row:any,cf:any,x:number,z:number,w:number,d:number):boolean
	local c,s=cf.RightVector.X,cf.RightVector.Z
	local dx,dz=x-cf.Position.X+s*Road.offset(row),z-cf.Position.Z-c*Road.offset(row)
	local a,b=math.abs(c),math.abs(s)
	local width,depth=row.width,row.rear+row.front
	return 2*math.abs(dx)<w+width*a+depth*b and 2*math.abs(dz)<d+width*b+depth*a
		and 2*math.abs(dx*c+dz*s)<width+w*a+d*b and 2*math.abs(dz*c-dx*s)<depth+d*a+w*b
end
-- Keep both dawn return positions open, even when a vehicle is out on
-- the road. Only new construction is checked, preserving earlier saves.
function Road.parking(x:number,z:number,w:number,d:number):boolean
	for _,row in Road.slots do
		if math.abs(row.x-x)*2<w+row.width and z+d*.5>row.z-row.front and z-d*.5<row.z+row.rear then return true end
	end
	return false
end
function Road.crosses(first:any,cf:any,second:any,other:any):boolean
	local relative=other:ToObjectSpace(cf)
	return Road.overlaps(first,relative,0,Road.offset(second),second.width,second.front+second.rear)
end
-- Most of the steel lip sits below a vehicle's bumper. Clip each edge
-- of its footprint to the flooded circle, allowing the fixed bridge.
local function wet(a:any,b:any):boolean
	local x,z=a.X,a.Z+44
	local dx,dz=b.X-a.X,b.Z-a.Z
	local length2=dx*dx+dz*dz
	local t=-(x*dx+z*dz)/length2
	local inside=44^2-(x+t*dx)^2-(z+t*dz)^2
	if inside<=0 then return false end
	local extra=math.sqrt(inside/length2)
	local low,high=math.max(0,t-extra),math.min(1,t+extra)
	return low<high and (math.abs(x+low*dx)>7.65 or math.abs(x+high*dx)>7.65)
end
-- Vehicles run on the grade. A cab or long bed over the Sinkhole
-- incline would float above a 13.5 stud drop instead of following it.
-- County scale: the Sinkhole location moved from (40,310) to (800,6200).
-- The incline keeps its local offset (0,+37.5) and its 16x41 footprint.
local SINK_X,SINK_Z=800,6200
local RAMP_X,RAMP_Z=SINK_X,SINK_Z+37.5
function Road.ramp(x:number,z:number,w:number,d:number):boolean
	return math.abs(x-RAMP_X)*2<16+w and math.abs(z-RAMP_Z)*2<41+d
end
function Road.inWater(row:any,cf:any):boolean
	local p=cf.Position
	if p.Z>SINK_Z-10 and Road.overlaps(row,cf,RAMP_X,RAMP_Z,16,41) then return true end
	if p.X*p.X+(p.Z+44)^2>(45+row.rear)^2 then return false end
	local front=p+cf.LookVector*row.front
	local back=p-cf.LookVector*row.rear
	local right=cf.RightVector*(row.width*.5)
	return wet(front-right,front+right) or wet(back-right,back+right)
		or wet(front-right,back-right) or wet(front+right,back+right)
end
-- Read existing replicated models. A late join can briefly see the
-- ownership flag before the model's PrimaryPart arrives.
function Road.model(parent:any,row:any):any
	local model=parent and parent:FindFirstChild(row.name)
	return if model and model.PrimaryPart then model else nil
end
return table.freeze(Road)
