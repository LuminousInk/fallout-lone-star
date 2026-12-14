-- A disposable day 44 raid in LoneStarQA. Leave one attacker by the feeder
-- and one HP on the core. The ordinary simulation must cause the breach.
-- Only the retry's phase clock and wave clearance use AdvancePhase.
local shared=game:GetService("ReplicatedStorage").Shared
local C=require(shared.Catalog)
local R=require(shared.Rules)
local Trip={log={}}
local route=require(script.Parent.Opening)
function Trip.act(_,dispatch)
	route.act({walk={{4,22},{8,14}},label="Feeder"},dispatch)
	route.act({prompt="Locomotive No. 6",action="Repair damage • 39 scrap"},dispatch)
end
local exports,alloy,beacon,authority=0,0,0,0
function Trip.save() exports+=1 end
function Trip.notice(message)
	if message==C.copy.AlloyHint then alloy+=1
	elseif message==C.copy.BeaconHint then beacon+=1
	elseif message==C.copy.ReactorAuthority then authority+=1 end
end
function Trip.stage(record,n)
	assert(exports==1)
	local t=record.town
	t.day=44 t.phase=3 t.scrap=400 t.pop=3 t.firstBand=2 t.market=true
	t.shed=true t.shelterDay=1 t.generator=true t.powerDay=2 t.reactorTier=2
	t.maxCore=R.maxCore(t) t.core=1 t.claimed[5]=true t.claimed[7]=true t.frame=true
	t.claimed[8]=true t.sponsored=96 t.allies=32 t.pledgeDay=11 t.pactDays[6]=11 t.faction=6
	record.stock=nil record.preparation=nil
	for i,lot in {{8,-19,3},{17,26,12}} do
		local id,x,z=table.unpack(lot)
		assert(R.legal(C.buildings,record.buildings,id,x,z,0,R.radius(t)))
		table.insert(record.buildings,{id=id,x=x,z=z,r=0,tier=1,hp=C.buildings[id][5],off=false,uid=2+i})
	end
	record.raid={crew=n,defeated=false,pending={"Brute"},wait=24,seconds=50,
		live={{kind="Scrapper",x=R.feeder.x,z=R.feeder.z+5,hp=58,call=0,wait=1.35}}}
end
local station
function Trip.read(s)
	local t=s.town
	local row={exports=exports,alloy=alloy,beacon=beacon,authority=authority,core=t.core,defeats=t.defeats,
		forge=s.grid.forge,steam=0,flood=0,release=0,bulbs=0,ready=s.ready,well=s.grid.water}
	if not station or not station.Parent then station=workspace:FindFirstChild("Roundhouse",true) end
	if not station then return row end
	row.tier=station:GetAttribute("ReactorTier")
	row.hp=station:GetAttribute("Health")
	local box=station:FindFirstChild("Switchboard")
	if box and box:FindFirstChild("Hood") and box.Hood:FindFirstChild("Fault") then
		row.fault=box.Hood.Fault.Enabled
		row.reading=box.Reading.Enamel.Sign.Text
		local prompt=box:FindFirstChildWhichIsA("ProximityPrompt",true)
		row.repair=prompt and prompt.Enabled
	end
	local vents=station:FindFirstChild("Overdrive")
	local towers=station:FindFirstChild("Beacon")
	if vents and towers then
		for _,v in vents:GetChildren() do
			local smoke=v:FindFirstChildWhichIsA("Smoke")
			if smoke and smoke.Enabled and v.Transparency==0 and v.Position.Y>40 then
				row.steam+=1
				if v:FindFirstChild("Blowoff") then row.release+=1 end
			end
		end
		for _,lamp in towers:GetChildren() do
			if lamp.Name=="Marquee" and lamp.Transparency==0 then row.bulbs+=1 end
			local light=lamp:FindFirstChildWhichIsA("SpotLight")
			if light and light.Enabled and lamp.Transparency==0 then row.flood+=1 end
		end
	end
	return row
end
function Trip.exercise(signal,reports,leader,await,all)
	local party=game:GetService("Players"):GetPlayers()
	local guest
	for _,pl in party do if pl~=leader then guest=pl break end end
	assert(guest)
	local function log(label)
		local s=reports[leader]
		local a=table.clone(s.opening)
		a.event=label a.day=s.day a.phase=s.phase a.power=s.power a.scrap=s.scrap a.pacts=s.pacts
		table.insert(Trip.log,a)
	end
	local function host(action,payload)
		task.wait(.34)
		signal:FireClient(leader,action,payload or {})
	end
	local function save(n)
		host("Export")
		await("Save "..n,5,function() return reports[leader].opening.exports==n end)
	end
	local function check(label,f)
		all(label,8,function(s)
			local a=s.opening
			return a and a.tier==s.coreTier and a.hp==a.core and s.pop==3 and a.well==4 and f(s,a)
		end)
	end
	local function normal(s,a)
		return s.phase==1 and s.day==44 and a.defeats==1 and a.tier==2 and s.power==12 and a.steam==0 and a.flood==0 and a.release==0 and a.bulbs==0
	end
	save(1)
	host("Stage",#party)
	-- A late state packet can miss the 1.35 second window. Verify the loaded
	-- wave and the live attacker on the server before inspecting all clients.
	await("Restored live raid at the feeder",7,function()
		local yard=workspace:FindFirstChild("Roundhouse",true)
		if not yard or yard:GetAttribute("Health")~=1 then return false end
		for _,m in workspace.Ironhide:GetChildren() do
			if m.Name=="Scrapper" and m.PrimaryPart and (m.PrimaryPart.Position-Vector3.new(R.feeder.x,0,R.feeder.z+5)).Magnitude<4 then return true end
		end
		return false
	end)
	check("Breach clears pending and live wave and retries the same day",function(s,a)
		return normal(s,a) and a.core==720 and s.arrival==0 and s.raiders==0 and s.clock>390 and not a.ready
			and s.scrap==280 and s.pacts==32 and a.forge==1 and s.spare==2 and a.repair and a.reading=="40%" and a.fault
	end)
	log("Breach")
	task.wait(.35)
	signal:FireClient(guest,"Opening",{})
	check("Guest walks to feeder and uses the 39-scrap repair prompt",function(s,a)
		return normal(s,a) and a.core==1800 and s.scrap==241 and a.fault==false and a.repair==false and a.reading=="100%"
	end)
	log("Repaired")
	host("Reactor",{id=3})
	check("One ally cannot unlock overdrive",function(s,a)
		return normal(s,a) and s.scrap==241 and (not s.leader or a.alloy==1)
	end)
	task.wait(.35)
	signal:FireAllClients("Vote",{id=7})
	check("Majority votes in the second sponsored pact",function(s,a)
		return normal(s,a) and s.pacts==96 and s.primary==6
	end)
	host("Service",{id=4,mode="Disable"})
	check("Idle forge releases the operator",function(s,a) return a.forge==0 and s.spare==3 end)
	host("Reactor",{id=3})
	check("Two pacts cannot bypass an offline forge",function(s,a)
		return normal(s,a) and s.scrap==241 and (not s.leader or a.alloy==2)
	end)
	host("Service",{id=4,mode="Enable"})
	check("Forge online",function(s,a) return a.forge==1 and s.spare==2 end)
	signal:FireClient(guest,"Reactor",{id=3})
	await("Guest cannot spend the shared installation funds",5,function()
		return reports[guest].opening.authority==1 and reports[guest].scrap==241
	end)
	host("Reactor",{id=3})
	check("Alloy upgrade enables both vents and 24 MW",function(s,a)
		return a.tier==3 and a.steam==2 and a.release==2 and a.bulbs==0 and a.flood==0 and s.scrap==181 and s.power==24
	end)
	log("Overdrive")
	host("Reactor",{id=4})
	check("Beacon locked through the last daylight before day 45",function(s,a)
		return s.day==44 and a.tier==3 and s.scrap==181 and (not s.leader or a.beacon==1)
	end)
	for _,phase in {2,3,1} do
		workspace:SetAttribute("AdvancePhase",true)
		check("Retry phase "..phase,function(s,a)
			return a.defeats==1 and s.phase==phase and s.day==(if phase==1 then 45 else 44) and a.tier==3
				and (if phase==3 then s.arrival>20 else s.arrival==0)
		end)
	end
	host("Reactor",{id=4})
	local function beaconLive(s,a)
		return s.day==45 and a.tier==4 and a.steam==2 and a.release==2 and a.bulbs==24 and a.flood==4 and s.power==40 and s.scrap==97
			and a.forge==1 and a.defeats==1 and s.pacts==96 and a.core==1800
	end
	check("All four floods and 40 MW after the 90-scrap installation",beaconLive)
	log("Beacon")
	save(2)
	host("Service",{id=4,mode="Disable"})
	check("Switch off the forge before loading",function(_,a) return a.forge==0 end)
	host("RejoinRaid")
	check("Saved beacon, forge, pacts, breach and balances on every client",beaconLive)
	log("Beacon restored")
end
return Trip
