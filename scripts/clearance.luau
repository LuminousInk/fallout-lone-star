-- Run on the private Studio server in Play. These disposable vehicles and
-- barriers never join the campaign inventory or ship with the place.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsServer() and game.PlaceId==0,"Expected a local Studio server")
assert(workspace:GetAttribute("Booted"),"Wait for the private QA place to start")
local source=game.ServerScriptService.Game
local Props=require(source.Props)
local Drive=require(source.Drive)
local Road=require(game.ReplicatedStorage.Shared.Road)
local V,F=Vector3.new,CFrame.new
local checks={}
local function verify(label,result)
	assert(result,label)
	table.insert(checks,label)
end
local temp=Instance.new("Folder")
temp.Name="_RoadTest" temp.Parent=workspace
local function exercise()
	local deck=workspace.Frontier["Perdido crossing"]
	local boards=0
	for _,p in deck:GetChildren() do
		if p.Name~="Timber deck" then continue end
		boards+=1
		local nearest=math.abs(p.Position.Z-56)
		assert(math.abs(nearest-require(game.ReplicatedStorage.Shared.TrackPlan).halfGauge)>p.Size.Z*.5+.16,"Timber overlaps a rail")
	end
	verify("one planked crossing with two open rail channels",boards==11)
	-- A derailed car can straddle a line, but the static landscape must not.
	local w=workspace.Frontier
	local plan=require(game.ReplicatedStorage.Shared.TrackPlan)
	local params=OverlapParams.new()
	params.FilterType=Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances={w}
	params.RespectCanCollide=true
	plan.each(function(name,sample,_,len)
		local n=math.ceil(len/4)
		for j=1,n do
			local x,z,dx,dz=sample((j-.5)/n)
			local v=V(x,4.5,z)
			local box=CFrame.lookAt(v,v+V(dx,0,dz))
			for _,p in workspace:GetPartBoundsInBox(box,V(2*plan.halfGauge+.56,6,4),params) do
				assert(not p.CanCollide or p:IsDescendantOf(w.Roundhouse["Dead rolling stock"]),name.." obstructed by "..p:GetFullName())
			end
		end
		verify(name.." fixed clearance",true)
	end,function()end)
	local boundary=Instance.new("Folder")
	boundary.Parent=temp
	local cars={}
	local physics=Drive.new(cars,boundary)
	local block=Instance.new("Part")
	block.Size=V(.55,3,.55)
	block.Anchored=true block.Parent=boundary
	local start=F(0,0,52)
	local function obstacle(x,z) block.CFrame=start*F(x,2.7,z) end
	for _,row in Road.slots do
		local m=Props.create(row.name,start)
		m.Parent=temp
		local car={m=m,key=row.key}
		cars[1]=car
		Drive.attach(car,row)
		local function reset(turn,direction)
			car.cf=start car.m:PivotTo(start)
			car.throttle=direction car.speed=37*direction car.turn=turn
			car.condition=100 car.fuel=100 car.last=os.clock()
			physics.tick(car,.1,.038)
		end
		local function check(message,value) verify(row.name.." "..message,value) end
		obstacle(29,0)
		reset(0,-1)
		check("unobstructed reverse on track",car.cf.Z>55 and car.condition==100 and car.fuel<100)
		obstacle(row.width*.5-.3,row.rear+.6)
		reset(0,-1)
		check("rear corner stops at narrow post",car.cf==start and car.speed==0 and car.condition==96 and car.fuel==100)
		obstacle(.3-row.width*.5,-row.front-1.2)
		reset(0,1)
		check("front corner stops at narrow post",car.cf==start and car.speed==0 and car.condition==96)
		obstacle(-row.width*.5-.46,row.rear-1.1)
		reset(1,0)
		check("rear arc cannot swing through a post",math.abs(car.cf.LookVector.X)<.07)
		reset(-1,0)
		check("free to steer the other way",car.cf.LookVector.X<-.17)
		obstacle(6,0)
		reset(0,0)
		check("exit uses the other side when blocked",physics.exit(car).X<0)
		obstacle(20,0)
		cars[2]={row=Road.slots[1],cf=start*F(0,0,row.rear+Road.slots[1].front+1)}
		reset(0,-1)
		check("cannot reverse through another car",car.cf==start and car.speed==0 and car.condition==96)
		cars[2]=nil
		car.driver=true car.cargo=0
		Drive.present(car,1)
		check("lamps dark by day",not car.lit and #car.lightParts==4)
		Drive.present(car,3)
		local lamps=0
		for _,part in car.lightParts do
			local beam=part:FindFirstChildWhichIsA("SpotLight")
			if beam and beam.Enabled and beam.Face==Enum.NormalId.Right and part.CFrame.RightVector:Dot(start.LookVector)>.99 then lamps+=1 end
		end
		check("two forward-facing beams",lamps==2)
		local parking=start
		start=F(16,0,row.front+.2)
		reset(0,1)
		check("no driving across the flooded pit",car.cf==start and car.speed==0 and car.condition==96)
		start=F(0,0,row.front+.2)
		reset(0,1)
		check("bridge approach stays open",car.cf.Z<start.Z and car.condition==100)
		start=F(103,0,36)*CFrame.Angles(0,math.pi,0)
		reset(0,1)
		for _=1,24 do
			if car.cf.Z>=83 then break end
			physics.tick(car,.06,.038)
		end
		check("clear of both rails of the east crossing",car.cf.Z>=83 and car.condition==100)
		car.throttle=-1 car.speed=-37 car.last=os.clock()
		for _=1,25 do physics.tick(car,.06,.038) end
		check("returns over both rails",car.cf.Z<36 and car.condition==100)
		-- Steer around the interchange without resetting the chassis between
		-- sections. The long bed has to clear each support during the turn.
		reset(0,1)
		local function follow(path)
			for _,point in path do
				local goal=V(point[1],0,point[2])
				for _=1,80 do
					local delta=goal-car.cf.Position
					if delta.Magnitude<2.5 then break end
					local angle=math.atan2(car.cf.RightVector:Dot(delta),car.cf.LookVector:Dot(delta))
					car.throttle=if math.abs(angle)>.45 then 0 else .42
					car.turn=if math.abs(angle)<.055 then 0 else math.sign(angle)
					car.last=os.clock()
					physics.tick(car,.04,.038)
				end
				assert((goal-car.cf.Position).Magnitude<2.5,
					row.name.." blocked toward "..tostring(goal).." at "..tostring(car.cf.Position).." heading "..tostring(car.cf.LookVector))
			end
		end
		follow({{103,70},{106,84},{117,93},{131,96},{161,99},{191,102}})
		check("steers past the race strip onto the refinery road",car.condition==100 and car.cf.X>188)
		start=F(800,0,6216-row.front)*CFrame.Angles(0,math.pi,0)
		reset(0,1)
		check("nose stops before the Sinkhole ramp",car.cf==start and car.speed==0)
		start=F(800,0,6216-row.rear)
		reset(0,-1)
		check("tail cannot reverse into the Sinkhole",car.cf==start and car.speed==0)
		start=parking
		if row.key=="truck" then
			local function cargo(amount,expected)
				car.cargo=amount
				Drive.present(car,3)
				local count=0
				for _,p in m:GetChildren() do
					if p.Name:match("^Freight_") then
						assert(p.CanQuery==(p.Transparency==0),"Cargo query mismatch")
						if p.Transparency==0 then count+=1 end
					end
				end
				check("visible load "..amount,count==expected and m:GetAttribute("Cargo")==amount)
			end
			cargo(1,1) cargo(10,2) cargo(15,3) cargo(39,4) cargo(45,5) cargo(100,7) cargo(0,0)
		end
		m:Destroy()
	end
end
local ok,err=xpcall(exercise,debug.traceback)
temp:Destroy()
return game:GetService("HttpService"):JSONEncode({ok=ok,checks=checks,error=err})
