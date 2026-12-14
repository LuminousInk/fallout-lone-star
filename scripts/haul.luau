-- Day 10 puts an ordinary field case south of the eastbound rail. Use
-- a staged date, normal prompts and driving, then compare a night return
-- with leaving the same loaded vehicle for the unoccupied dawn recall.
local route=require(script.Parent.Opening)
local player=game:GetService("Players").LocalPlayer
local Trip={log={},act=route.act}
local saves=0
function Trip.save() saves+=1 end
function Trip.stage(record)
	assert(saves==1)
	record.stock=nil
	record.town.day=10
end
local map,refresh,point
function Trip.read(s,root)
	local row=route.motor(s,root)
	if not row then return end
	row.exports=saves row.bag=s.p.bag
	local m=workspace.Interactives.Truck
	row.cargo=m:GetAttribute("Cargo")
	row.hud=s.car and s.car.cargo
	local cam=workspace.CurrentCamera
	if s.car then
		local relative=m.PrimaryPart.CFrame:ToObjectSpace(cam.CFrame)
		row.chase=cam.CameraType==Enum.CameraType.Scriptable and relative.LookVector.Z<-.89 and relative.Z>17
	else
		row.foot=cam.CameraType==Enum.CameraType.Custom
	end
	row.lamps=0 row.boxes=0
	for _,p in m:GetChildren() do
		if p.Name:match("^Freight_") and p.Transparency==0 then row.boxes+=1 end
		if p:IsA("BasePart") and p.Material==Enum.Material.Neon then
			local light=p:FindFirstChildWhichIsA("SpotLight")
			if light and light.Enabled then row.lamps+=1 end
		end
	end
	-- Exercise the actual chart renderer offscreen on every client, even
	-- those riding with the ordinary world map unavailable.
	point=root.Position
	if not map then
		map=Instance.new("Frame")
		local Chart=require(player.PlayerScripts.Game.RailChart)
		refresh=Chart.draw(map,s,{tracked=function() return nil end,pos=function() return point end})
	else refresh(s) end
	local pin=map:FindFirstChild("PositionTruck",true)
	local key=map:FindFirstChild("LocateTruck",true)
	row.pin=pin and pin.Visible and key~=nil or false
	if row.pin then
		row.px=math.round((pin.Position.X.Offset+2-283)/.696)
		row.pz=math.round((pin.Position.Y.Offset+2-214)/.471)
	end
	return row
end
function Trip.exercise(signal,reports,leader,await,all)
	local guest
	for pl in reports do if pl~=leader then guest=pl break end end
	local function at(pl) return reports[pl].opening end
	local function tell(pl,cmd) signal:FireClient(pl,"Opening",cmd) end
	local function save(n)
		task.wait(.35)
		signal:FireClient(leader,"Export",{})
		await("Export "..n,6,function() return at(leader).exports==n end)
		task.wait(.4)
	end
	local function log(label)
		local s=reports[leader]
		local row=table.clone(at(leader))
		row.event=label row.phase=s.phase row.day=s.day row.scrap=s.scrap
		table.insert(Trip.log,row)
	end
	local function check(label,predicate,limit)
		all(label,limit or 7,function(s)
			local a=s.opening
			return a and a.pin and math.abs(a.px-a.cx)<=2 and math.abs(a.pz-a.cz)<=2 and predicate(s,a)
		end)
	end
	local function nextPhase(phase)
		workspace:SetAttribute("AdvancePhase",true)
		check("Accelerate to phase "..phase,function(s) return s.phase==phase end)
	end
	save(1)
	signal:FireClient(leader,"Stage",{})
	all("Ordinary day 10 field case and no truck marker yet",9,function(s)
		return s.day==10 and s.cacheCount==1 and s.scrap==38 and s.opening and not s.opening.pin
	end)
	tell(guest,{walk={{25,33}},label="Driver"})
	tell(leader,{walk={{25,40}},label="Passenger"})
	await("Walk to cab",9,function() return at(guest).at=="Driver" and at(leader).at=="Passenger" end)
	tell(guest,{prompt="Truck"})
	check("Everyone locates the restored truck on the map",function(s,a)
		return a.truck and s.scrap==22 and a.cx==32 and a.cz==36 and a.cargo==0 and a.boxes==0
	end)
	task.wait(.85)
	tell(guest,{prompt="Truck",action="Board"})
	await("Guest at wheel",6,function() return at(guest).driver end)
	tell(leader,{prompt="Truck",action="Board"})
	await("Host aboard",6,function() return at(leader).riding end)
	tell(guest,{drive="back"})
	await("Reverse clear of loading bay",10,function() return at(guest).cz>=47 end)
	task.wait(1.3)
	log("Track")
	tell(guest,{drive="east",untilX=46})
	await("Pass through the turnout",12,function() return at(guest).cx>=46 end)
	task.wait(1.2)
	await("Both cameras follow the chassis after the turn",5,function()
		return at(leader).chase and at(guest).chase
	end)
	log("Parked")
	assert(at(leader).body==100 and at(leader).fuel<100)
	signal:FireClient(leader,"Drive",{leave=true})
	await("Disembark beside the freight bed",6,function() return not at(leader).riding and at(leader).foot and at(guest).driver end)
	tell(leader,{walk={{47,63}},label="Pickup"})
	await("Reach the case",10,function() return at(leader).at=="Pickup" end)
	tell(leader,{prompt="Field case",action="Scavenge"})
	await("Real shared pickup stays in the host pack",7,function()
		return at(leader).bag>=8 and reports[guest].cacheCount==0
	end)
	local amount=at(leader).bag
	assert(amount<=15)
	log("Scavenged")
	task.wait(.8)
	tell(leader,{walk={{at(guest).cx,at(guest).cz+6}},label="Reload"})
	await("Back to cab",9,function() return at(leader).at=="Reload" end)
	tell(leader,{prompt="Truck",action="Board"})
	check("Transfer once, shared cargo on the deck and in both HUDs",function(s,a)
		return a.cargo==amount and a.boxes>=2 and a.bag==0 and a.lamps==0 and s.scrap==22
			and (if a.riding then a.hud==amount else true)
	end)
	log("Loaded")
	signal:FireClient(leader,"Drive",{leave=true})
	await("Host dismounts",6,function() return not at(leader).riding end)
	save(2)
	tell(leader,{prompt="Truck",action="Board"})
	await("Return as passenger",6,function() return at(leader).riding end)
	nextPhase(2)
	check("Both lamps come on at dusk",function(_,a) return a.lamps==2 and a.cargo==amount and (not a.riding or a.chase) end)
	nextPhase(3)
	log("Night")
	tell(guest,{drive="return",untilX=10})
	check("Night delivery empties the bed and pays exactly once",function(s,a)
		return a.cargo==0 and a.boxes==0 and a.lamps==2 and s.scrap==22+amount and s.phase==3 and s.arrival>0
	end,12)
	task.wait(1)
	assert(at(leader).body==100 and reports[guest].scrap==22+amount)
	log("Delivered")
	signal:FireClient(leader,"Drive",{leave=true})
	await("Passenger off before import",5,function() return not at(leader).riding end)
	task.wait(.45)
	signal:FireClient(leader,"RejoinRaid",{})
	check("Alternate branch restores field marker, cargo, depleted case and no riders",function(s,a)
		return a.cargo==amount and a.boxes>=2 and a.lamps==0 and s.cacheCount==0 and s.scrap==22
			and s.phase==1 and s.day==10 and a.cx>45 and not a.riding and a.bag==0
	end,10)
	log("Restored")
	nextPhase(2) nextPhase(3) nextPhase(1)
	check("Unoccupied dawn recall moves pin and banks the load without boarding",function(s,a)
		return s.day==11 and a.cx==32 and a.cz==36 and a.cargo==0 and a.lamps==0 and a.boxes==0 and s.scrap==22+amount
	end)
	log("Dawn recall")
end
return Trip
