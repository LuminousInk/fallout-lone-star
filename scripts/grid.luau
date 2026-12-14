-- Temporary Studio test only. Begin with a staged day-three clinic at 48%
-- health, one dawn from promotion. All later actions use Dispatch. The only
-- other acceleration is the existing local phase control for two nights.
local RS=game:GetService("ReplicatedStorage")
local R=require(RS.Shared.Rules)
local C=require(RS.Shared.Catalog)
local Trip={log={}}
local saves=0
local WELL,POLE,CLINIC,ALT=3,4,5,6
function Trip.save()
	saves+=1
end
function Trip.stage(record)
	assert(saves==1)
	local t=record.town
	t.day=3 t.pop=3 t.firstBand=2 t.market=true t.scrap=120
	t.shed=true t.shelterDay=1 t.claimed[5]=true
	t.generator=true t.powerDay=2 t.reactorTier=2
	t.maxCore=R.maxCore(t) t.core=t.maxCore
	record.stock=nil
	local function add(uid,id,x,z,hp)
		assert(R.legal(C.buildings,record.buildings,id,x,z,0,R.radius(t)))
		local b={uid=uid,id=id,x=x,z=z,r=0,hp=hp or C.buildings[id][5],tier=1,off=false}
		table.insert(record.buildings,b)
		return b
	end
	add(WELL,8,-19,3)
	add(POLE,R.relay,10,40)
	local clinic=add(CLINIC,15,9,58,115)
	clinic.assigned=true clinic.dawns=1
end
function Trip.read(s)
	local row={exports=saves,meds=s.p.meds,load=s.grid.load}
	local site
	for _,b in s.buildings do
		if b.uid==CLINIC then site=b end
		if b.uid==POLE then row.off=b.off row.relayTier=b.tier end
	end
	if not site then return row end
	row.tier=site.tier row.hp=site.hp row.dawns=site.dawns or 0
	row.assigned=site.assigned==true
	row.online=table.find(s.online,CLINIC)~=nil
	local grid=R.grid(s.town,s.buildings,C.buildings,s.grid.tech)
	row.plot=grid.plots[CLINIC] row.reason=grid.reason[CLINIC]
	local built=workspace:FindFirstChild("Construction")
	if not built then return row end
	for _,m in built:GetChildren() do
		if m:GetAttribute("Building")~=CLINIC or not m.PrimaryPart then continue end
		row.powered=m:GetAttribute("Powered")
		row.working=m:GetAttribute("Developing")
		row.smoke=m.PrimaryPart:FindFirstChild("DamageSmoke")~=nil
		row.health=m:GetAttribute("Health")
		local board=m:FindFirstChild("Staging")
		row.scaffold=board and board:GetAttribute("Stage")
		local lamp=m:FindFirstChild("Indicator")
		if lamp then row.light=lamp.Material==Enum.Material.Neon end
		local cable=m.PrimaryPart:FindFirstChild("Feed")
		if cable and not cable.Enabled then row.parent=0
		elseif cable and cable.Attachment0 and cable.Attachment0.Parent and cable.Attachment0.Parent.Parent then
			row.parent=cable.Attachment0.Parent.Parent:GetAttribute("Building")
		end
	end
	row.workers=0
	local friends=workspace:FindFirstChild("Crew")
	if friends then
		for _,worker in friends:GetChildren() do
			if worker:GetAttribute("Worksite")==CLINIC then row.workers+=1 end
		end
	end
	return row
end
function Trip.exercise(signal,reports,leader,await,all)
	local function log(name)
		local s=reports[leader]
		local row=table.clone(s.opening)
		row.event=name row.day=s.day row.scrap=s.scrap row.spare=s.spare
		table.insert(Trip.log,row)
	end
	local function save(n)
		task.wait(.34)
		signal:FireClient(leader,"Export",{})
		await("Host checkpoint "..n,5,function() return reports[leader].opening.exports==n end)
		task.wait(.4)
	end
	local function shared(id,mode,tier)
		task.wait(.35)
		signal:FireAllClients("Service",{id=id,mode=mode,tier=tier})
		-- Do not accept a transient first response before the other commands arrive.
		task.wait(.55)
	end
	local function check(name,predicate,seconds)
		all(name,seconds or 7,function(s)
			local a=s.opening
			return a and a.assigned and a.hp==a.health and s.pop==3 and s.power==12 and s.water==4
				and predicate(s,a)
		end)
	end
	local function linked(s,a,parent)
		return a.powered and a.online and a.light and a.parent==parent and a.load==2 and s.spare==2
	end
	local function paused(s,a)
		return a.off and a.reason=="GridLink" and a.plot=="PlotOff" and a.hp==115 and a.smoke and a.dawns==1
			and a.scaffold==1 and not a.working and a.parent==0 and a.powered==false and a.light==false
			and not a.online and s.spare==3 and a.load==0 and a.workers==0
	end
	local function dawn(day,expectedMeds)
		for _,phase in {2,3,1} do
			workspace:SetAttribute("AdvancePhase",true)
			all("Accelerated phase "..phase.." from day "..day,6,function(s)
				return s.phase==phase and s.day==(if phase==1 then day+1 else day)
					and (phase~=1 or s.opening.meds==expectedMeds)
			end)
		end
	end
	save(1)
	signal:FireClient(leader,"Stage",{})
	check("Loaded damaged clinic draws power but development is suspended",function(s,a)
		return s.day==3 and s.scrap==120 and a.plot=="PlotDamage" and a.dawns==1 and a.scaffold==1
			and a.hp==115 and a.smoke and a.meds==2 and not a.working and linked(s,a,POLE)
	end)
	log("Damaged")
	shared(POLE,"Disable")
	check("Simultaneous disable opens the circuit once",paused)
	log("Outage")
	save(2)
	shared(CLINIC,"Repair")
	check("One five-scrap repair even without power",function(s,a)
		return s.scrap==115 and a.off and a.hp==240 and not a.smoke and a.plot=="PlotOff" and not a.working
	end)
	shared(POLE,"Enable")
	check("Repaired clinic resumes the outstanding dawn",function(s,a)
		return a.hp==240 and a.dawns==1 and a.working and a.scaffold==11 and linked(s,a,POLE)
	end)
	log("First repair")
	signal:FireClient(leader,"RejoinRaid",{})
	check("Reload restores disconnected lot, damage smoke, ledger and scaffold",function(s,a)
		return s.scrap==120 and paused(s,a)
	end)
	log("Restored outage")
	dawn(3,2)
	check("No unpowered production or construction",function(s,a)
		return s.day==4 and s.scrap==126 and a.tier==1 and paused(s,a)
	end)
	log("Missed dawn")
	shared(POLE,"Enable")
	check("Restoring the line alone cannot clear structural damage",function(s,a)
		return a.plot=="PlotDamage" and a.smoke and not a.working and linked(s,a,POLE)
	end)
	shared(CLINIC,"Repair")
	check("Crew returns to the same site and pays only once",function(s,a)
		return s.scrap==121 and a.hp==240 and not a.smoke and a.plot=="PlotProgress"
			and a.workers==1 and a.working and a.scaffold==11 and linked(s,a,POLE)
	end,19)
	log("Staff returned")
	shared(POLE,"Upgrade",2)
	check("Concurrent tier-two purchase spends five once and reconnects the replacement pole",function(s,a)
		return s.scrap==116 and a.relayTier==2 and a.working and linked(s,a,POLE)
	end)
	signal:FireClient(leader,"Build",{id=R.relay,x=18,z=37,r=0})
	check("Spare feed installed and closest route retained",function(s,a)
		return s.scrap==111 and s.count==4 and a.working and linked(s,a,POLE)
	end)
	shared(POLE,"Disable")
	check("Cable switches to the alternate relay, keeping operator and work",function(s,a)
		return a.off and a.working and a.dawns==1 and linked(s,a,ALT)
	end)
	log("Redundant power")
	dawn(4,3)
	check("All profiles receive supplies, site grows once and reconnects after model swap",function(s,a)
		return s.day==5 and s.scrap==117 and a.hp==396 and a.tier==2 and a.scaffold==10 and a.dawns==0
			and a.meds==3 and a.working and not a.smoke and linked(s,a,ALT)
	end)
	log("Clinic improved")
end
return Trip
