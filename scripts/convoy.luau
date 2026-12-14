-- Private, throwaway StudioTestService clients only. Drop the guest driver
-- while the host rides along, then admit a real additional Studio client.
local Players=game:GetService("Players")
local test=game:GetService("StudioTestService")
local route=require(script.Parent.Opening)
local Trip={log={}}
local function truck()
	return workspace.Interactives.Truck.PrimaryPart.CFrame
end
function Trip.read(s,root)
	local row=route.read(s,root)
	if not row then return end
	-- Late joins can receive the first profile before the truck's root.
	local props=workspace:FindFirstChild("Interactives")
	local truckModel=props and props:FindFirstChild("Truck")
	if not truckModel or not truckModel.PrimaryPart then return end
	local cf=truckModel.PrimaryPart.CFrame
	row.truck=s.town.truck
	row.user=Players.LocalPlayer.UserId
	row.cx=math.round(cf.X) row.cz=math.round(cf.Z)
	row.heading=math.round(math.deg(math.atan2(cf.LookVector.X,-cf.LookVector.Z)))
	row.driver=s.car and s.car.driver or false
	row.riding=s.car~=nil
	row.fuel=s.car and s.car.fuel
	row.body=s.car and s.car.condition
	return row
end
function Trip.act(d,dispatch)
	if not d.drive then return route.act(d,dispatch) end
	-- Feed ordinary integer controls while the native camera keeps following.
	local function drive(turn,throttle)
		dispatch:FireServer("Drive",{turn=turn,throttle=throttle})
		task.wait(.06)
	end
	local stop=os.clock()+10
	if d.drive=="back" then
		while truck().Z<51 and os.clock()<stop do drive(0,-1) end
		drive(0,0)
	elseif d.drive=="east" then
		while truck().X<d.untilX and os.clock()<stop do
			local cf=truck()
			local heading=math.atan2(cf.LookVector.X,-cf.LookVector.Z)
			local target=math.pi*.5+math.clamp((56-cf.Z)*.055,-.35,.35)
			local turn=if math.abs(target-heading)<.08 then 0 else math.sign(target-heading)
			drive(turn,if math.abs(target-heading)>.4 then 0 else 1)
		end
		drive(0,0)
	end
end
function Trip.exercise(signal,reports,leader,await,all)
	local guest
	for pl in reports do if pl~=leader then guest=pl break end end
	assert(guest and guest.UserId<0 and game:GetService("RunService"):IsStudio())
	local n=#Players:GetPlayers()
	local original={}
	for _,pl in Players:GetPlayers() do original[pl]=true end
	local function send(pl,data) signal:FireClient(pl,"Opening",data) end
	local function at(pl) return reports[pl].opening end
	local function log(label,pl)
		local cf=truck()
		table.insert(Trip.log,{event=label,user=pl.UserId,x=math.round(cf.X),z=math.round(cf.Z),fuel=at(pl).fuel,driver=at(pl).driver})
	end
	all("Client vehicle views live",6,function(s) return s.opening and not s.opening.truck end)
	signal:FireClient(guest,"Stat",{id=6})
	signal:FireClient(guest,"Fire",{slot=1})
	send(guest,{walk={{25,33}},label="Truck door"})
	send(leader,{walk={{25,40}},label="Passenger door"})
	await("Approach truck on foot",9,function()
		return at(guest).at=="Truck door" and at(leader).at=="Passenger door" and reports[guest].ammo==9 and reports[guest].agi==4
	end)
	send(guest,{prompt="Truck"})
	all("One repair for the party",6,function(s) return s.opening.truck and s.scrap==22 end)
	task.wait(.85)
	send(guest,{prompt="Truck",action="Board"})
	await("Guest driving",6,function() return at(guest).driver end)
	send(leader,{prompt="Truck",action="Board"})
	await("Host riding",6,function() return at(leader).riding and not at(leader).driver end)
	log("Boarded",guest)
	send(guest,{drive="back"})
	await("Back to the rail corridor",11,function() return truck().Z>=51 end)
	task.wait(1.3)
	log("Track",guest)
	send(guest,{drive="east",untilX=99})
	await("Pass the wrecks under power",12,function() return truck().X>=95 and at(leader).x>=90 end)
	task.wait(.9)
	assert(at(leader).fuel<100 and at(leader).body==100,"Unexpected fuel or body state")
	log("Outbound",guest)
	-- The Studio export is available on foot. Step out, save, and reboard.
	signal:FireClient(leader,"Drive",{leave=true})
	await("Passenger can step out",6,function() return not at(leader).riding and at(guest).driver end)
	task.wait(.65)
	local parked=truck()
	signal:FireClient(leader,"Export",{})
	await("Save vehicle away from the yard",5,function() return reports[leader].checkpoint end)
	send(leader,{prompt="Truck",action="Board"})
	await("Reboard before driver departure",6,function() return at(leader).riding and not at(leader).driver end)
	local firstId=guest.UserId
	guest:Kick("Disposable Studio driver departure")
	await("Host inherits wheel and controls reset",9,function()
		return not guest.Parent and at(leader).driver and reports[leader].players==n-1
	end)
	task.wait(.7)
	assert((truck().Position-parked.Position).Magnitude<1,"Vehicle kept moving after disconnect")
	log("Handoff",leader)
	send(leader,{drive="east",untilX=parked.X+13})
	await("Replacement driver can move",9,function() return truck().X>=parked.X+8 end)
	task.wait(1)
	signal:FireClient(leader,"Drive",{leave=true})
	await("Return to normal controls",6,function() return not at(leader).riding and reports[leader].speed>12 end)
	test:AddPlayers(1)
	local replacement
	await("An additional Studio client joins the running campaign",45,function()
		for _,pl in Players:GetPlayers() do
			if pl~=guest and reports[pl] and not reports[pl].leader and reports[pl].opening and reports[pl].seq>=3
				and not original[pl] then replacement=pl end
		end
		return replacement and reports[replacement].players==n and at(replacement).truck and reports[replacement].relic==1
	end)
	local arriving=reports[replacement]
	assert(replacement.UserId<0)
	if replacement.UserId==firstId then
		assert(arriving.agi==4 and arriving.ammo==9)
	else
		assert(arriving.agi==3 and arriving.ammo==10)
	end
	log("Joined",replacement)
	signal:FireClient(leader,"RejoinRaid",{})
	all("Restore truck pose without stale seats",12,function(s)
		return s.opening.truck and not s.opening.riding and math.abs(s.opening.cx-parked.X)<1
			and math.abs(s.opening.cz-parked.Z)<1 and s.home and s.scrap==22 and s.players==n
	end)
	log("Truck restored",leader)
end
return Trip
