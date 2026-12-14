-- Studio command-bar test driver for a disposable local copy of the place.
-- CLI: --task RunScript --localPlaceFile <absolute .rbxl> --runScriptFile
-- <absolute path to this file> --outputFile <log> --quitAfterExecution
-- The only permanent output is the log line prefixed LONESTAR_COOP.
local CLIENT_COUNT = 2 -- change to 4 for the full party
-- A separate run can load the day-one route module on this temporary signal.
local OPENING_SOURCE = nil
local SCENARIO_SOURCE = nil
local SIGNAL = "_RoundhouseCoopProbe"
local http = game:GetService("HttpService")
local test = game:GetService("StudioTestService")
local created = {}

local clientSource = [==[
local RS = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer
local signal = RS:WaitForChild("_RoundhouseCoopProbe",15)
if not signal or not game:GetService("RunService"):IsStudio() then return end
local Stream=require(RS:WaitForChild("Shared"):WaitForChild("StateStream"))
local stream,requestAt={},0
local route=signal:FindFirstChild("Opening") and require(signal:FindFirstChild("Scenario") or signal.Opening)
local checkpoint,restored,rowPatch,dropped=nil,false,false,false
local wellSnapshot,dropSnapshot=false,false
local seq,shots = 0,0
local poolCheck=false
local cameraTest=false
local papers=-1
local meeting=false
local recent
local function protect(fn,...)
	local ok,err = pcall(fn,...)
	if not ok then signal:FireServer("fault",tostring(err)) end
end
protect(function()
	local dispatch = assert(RS:WaitForChild("Dispatch",20),"Dispatch missing")
	local scripts=player:WaitForChild("PlayerScripts"):WaitForChild("Game")
	local Pool=require(scripts:WaitForChild("EffectPool"))
	local pool=Pool.new(8)
	local anchors={}
	for round=1,40 do
		for j=1,8 do
			local item=assert(pool:borrow(Color3.new(),CFrame.new(),Vector3.one,round+.25))
			assert(item.Shape==Enum.PartType.Block and item.Transparency==0 and not item.CanQuery)
			item.Shape=Enum.PartType.Ball item.Transparency=1
			local emitter=pool:emitter(item)
			if anchors[item] then assert(anchors[item]==emitter) end
			anchors[item]=emitter
		end
		pool:step(round)
		assert(not pool:borrow(Color3.new(),CFrame.new(),Vector3.one,round+.25))
		pool:step(round+.25)
		assert(#pool.idle==8 and not next(pool.live) and pool.created==8)
	end
	pool:Destroy()
	poolCheck=pool.created==0 and pool.folder.Parent==nil
	for part,child in anchors do assert(not child.Parent and not part.Parent) end
	local pressure=Pool.new(128,12)
	for i=1,116 do assert(pressure:borrow(Color3.new(),CFrame.new(),Vector3.one,2)) end
	assert(not pressure:borrow(Color3.new(),CFrame.new(),Vector3.one,2))
	for i=1,12 do assert(pressure:borrow(Color3.new(),CFrame.new(),Vector3.one,1,true)) end
	assert(not pressure:borrow(Color3.new(),CFrame.new(),Vector3.one,1,true))
	pressure:step(1)
	assert(#pressure.idle==12 and not pressure:borrow(Color3.new(),CFrame.new(),Vector3.one,2))
	assert(pressure:borrow(Color3.new(),CFrame.new(),Vector3.one,2,true))
	pressure:Destroy()
	local rubble=Pool.new(36,12)
	for i=1,32 do rubble:collapse(1,Vector3.new(0,3,0),12,10,i%18+1) end
	assert(rubble.pieces==24 and rubble.created==24)
	rubble:step(1.08)
	for part,info in rubble.shards do
		assert(part.Anchored and not part.CanCollide and not part.CanQuery and part.Position.Y>info.start.Y-.2)
	end
	rubble:step(2.95)
	for part in rubble.shards do assert(part.Transparency>.5 and math.abs(part.Position.Y-.36)<.001) end
	rubble:step(3.5)
	assert(rubble.pieces==0 and not next(rubble.live))
	local pulse=assert(rubble:borrow(Color3.new(),CFrame.new(),Vector3.one,5))
	assert(pulse.Transparency==0 and pulse.Material==Enum.Material.Neon)
	rubble:Destroy()
	local function sample(s)
        if not s.deployed then
            if route and route.defer and route.defer(s) then return end
            if s.leader or s.town.name~="" then
                dispatch:FireServer("Deploy",{id=if s.leader then 3 else 9,name="Coyote Yard",difficulty=(route and route.difficulty) or 1,flagBase=2,flagInk=3,flagMark=5})
            end
            return
        end
		local char = player.Character
		local h = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local uid,visible,well,off,extension=0,false,0,false,0
		local freight,cargo=0,nil
		local assigned,dawns=false,0
		for _,b in s.buildings do
			if b.id==20 then
				freight+=1
				if not cargo or b.uid<cargo.uid then cargo=b end
			end
			if b.id==8 then well=b.uid off=b.off==true assigned=b.assigned==true dawns=b.dawns or 0 end
			if b.id==1 and b.x==18 and b.z==11 and b.r==1 then uid=b.uid end
			if b.id==1 and b.x==27 and b.z==13 and b.r==0 then extension=b.uid end
		end
		local built = workspace:FindFirstChild("Construction")
		if built and uid>0 then
			for _,model in built:GetChildren() do
				if model:GetAttribute("Building")==uid and model:FindFirstChildWhichIsA("BasePart",true) then
					visible=true
					break
				end
			end
		end
		local raiders=0
		local enemies=workspace:FindFirstChild("Ironhide")
		if enemies and s.town.phase==3 then
			for _,m in enemies:GetChildren() do
				if m:IsA("Model") and m.PrimaryPart and m.PrimaryPart.Position.Magnitude<126
					and (m:GetAttribute("Health") or 0)>0 then raiders+=1 end
			end
		end
		local gui=player:FindFirstChildOfClass("PlayerGui")
		local fp=workspace.CurrentCamera and workspace.CurrentCamera:FindFirstChild("Dryline · First person")
		local body=fp and fp:FindFirstChild("Chassis")
		local relic=body and body:FindFirstChild("Relic")
		local slot=if relic and relic:IsA("MeshPart") and not relic.CanQuery and relic:GetAttribute("Patina") then relic:GetAttribute("Slot") else 0
		local contacts=workspace:FindFirstChild("Interactives")
		local rider=contacts and contacts:FindFirstChild(require(RS.Shared.Catalog).factions[6].leader)
		local mesh=rider and rider:FindFirstChild("PortraitMesh")
		local face=mesh and mesh:FindFirstChild("Jaw",true)
		seq+=1
		signal:FireServer("state",{
			opening=route and route.read(s,root),
			cameraTest=cameraTest,cacheCount=#s.cachePads,loop=s.town.claimed[8],loopGuards=s.progress[8],
			skinned=face~=nil and face:IsA("Bone") and mesh:IsA("MeshPart") and not mesh.CanQuery and mesh:GetAttribute("Triangles")>6000,agi=s.p.stats[6],pacts=s.town.allies,primary=s.town.faction,sponsor=s.town.sponsored,pactVote=s.vote,pactCount=s.voteCount,
			papers=papers, deployed=s.deployed, class=s.p.class, settlement=s.town.name, flag=s.town.flagMark, water=s.grid.water, power=s.grid.power, pop=s.town.pop, market=s.town.market, roof=s.town.shed, name=player.Name, seq=seq, players=s.players, day=s.town.day, phase=s.town.phase,
			ready=s.ready, votes=s.votes, leader=s.leader, scrap=s.town.scrap, count=#s.buildings-freight,freight=freight,cargo=cargo,
			assigned=assigned,dawns=dawns,spare=s.grid.staff,uid=uid, extension=extension, well=well, rowPatch=rowPatch, dropped=dropped, restored=restored, checkpoint=checkpoint~=nil, visible=visible, raiders=raiders, arrival=s.arrival, hp=s.hp, caps=s.p.caps,
			speed=h and h.WalkSpeed or 0, home=root and root.Position.Magnitude<90 or false,
			off=off,wellSnapshot=wellSnapshot,dropSnapshot=dropSnapshot,coreTier=s.town.reactorTier,beds=s.grid.beds,
			pool=poolCheck,clock=s.clock,relic=slot,reserve=s.reserve,weapon=s.weapon, owned=s.owned, ammo=s.ammo, reloading=s.reloading, shots=shots,ack=s.equipAck,
			optics=gui and gui:FindFirstChild("Dryline optics")~=nil or false,
		})
	end
	dispatch.OnClientEvent:Connect(function(kind,data)
		if kind=="State" then
			local before=stream.last
			local s=Stream.decode(stream,data)
			-- Periodic snapshots can legitimately coincide with either switch
			-- or removal. Only count a packet that actually decoded.
			if s and before and data.full and data.seq%120==0 then
				for _,b in s.buildings do
					if b.id==8 and b.off then wellSnapshot=true end
				end
				if #before.buildings==4 and #s.buildings==3 then dropSnapshot=true end
			end
			if s and before and data.rows then
				for _,edit in data.rows do
					local prior=before.buildings[edit[1]]
					if prior and prior.id==8 and prior.uid==edit[2].uid and prior.off~=edit[2].off then rowPatch=true end
				end
			end
			if s and data.drop then dropped=true end
			if data.full and data.seq==1 and data.full.town.phase==3 then restored=true end
			if s then recent=s protect(sample,s)
			elseif os.clock()>=requestAt then requestAt=os.clock()+1 dispatch:FireServer("Sync",{}) end
		elseif kind=="SaveCode" then
			checkpoint=data
			if route and route.save then protect(route.save,data) end
		elseif kind=="Folio" then papers=#data.entries
		elseif kind=="Dialogue" and route and route.dialogue then protect(route.dialogue,data,dispatch)
		elseif kind=="Dialogue" and meeting then
			meeting=false
			assert(data.speaker==require(RS.Shared.Catalog).factions[6].leader and #data.options==2)
			dispatch:FireServer("Reply",{serial=data.serial,id=1})
		elseif kind=="Shot" and data.player then shots+=1
		elseif kind=="Notice" then
			if route and route.notice then protect(route.notice,data) end
			signal:FireServer("notice",tostring(data))
		end
	end)
	signal.OnClientEvent:Connect(function(action,data)
		protect(function()
			if action=="Stage" then
				-- Only available on the disposable Studio clients. Apply the
				-- requested fixture to a genuine export and use the normal codec.
				local http=game:GetService("HttpService")
				local record=http:JSONDecode(assert(checkpoint):sub(15))
				route.stage(record,data)
				local raw=http:JSONEncode(record)
				local a,b=1,0
				for i=1,#raw do a=(a+raw:byte(i))%65521 b=(b+a)%65521 end
				dispatch:FireServer("Import",{code="FLS2-"..string.format("%04x%04x",b,a).."-"..raw})
				return
			elseif action=="Opening" then
				route.act(data,dispatch)
				return
			end
			if action=="CameraTest" then
				local camera=workspace.CurrentCamera
				camera.CameraType=Enum.CameraType.Scriptable
				camera.CFrame=CFrame.new(0,60,0)
				local deadline=os.clock()+4
				repeat task.wait(.1) until os.clock()>deadline or
					(camera.CameraType==Enum.CameraType.Custom and (camera.CFrame.Position-player.Character.Head.Position).Magnitude<4)
				cameraTest=camera.CameraType==Enum.CameraType.Custom and (camera.CFrame.Position-player.Character.Head.Position).Magnitude<4
				return
			end
			if action=="RejoinRaid" then dispatch:FireServer("Import",{code=assert(checkpoint)}) return end
			if action=="Collect" then
				local target
				for _,p in workspace.Interactives.CountyStock:GetDescendants() do
					if p:IsA("ProximityPrompt") and (p.Parent.WorldPosition-Vector3.new(6,3.4,32)).Magnitude<1 then target=p break end
				end
				if not target then return end
				local where=target.Parent.WorldPosition
				local run=game:GetService("RunService")
				run:BindToRenderStep("LookAtCase",Enum.RenderPriority.Last.Value+1,function()
					workspace.CurrentCamera.CFrame=CFrame.lookAt(player.Character.Head.Position,where)
				end)
				task.wait(.45)
				if target.Parent then target:InputHoldBegin() end
				task.wait(.75)
				if target.Parent then target:InputHoldEnd() end
				run:UnbindFromRenderStep("LookAtCase")
				return
			end
			if action=="EastGuard" then
    -- In the standard regression the away player is already carrying a full
    -- second slot. Use the regular input endpoint and the actual Loop flag.
    local limit=os.clock()+12
    while recent.progress[8]>0 and os.clock()<limit do
     local eye=player.Character.Head.Position
     local best,near=nil,33
     for _,actor in workspace.Ironhide:GetChildren() do
      local body=actor:FindFirstChild("Chest",true)
      if body and (actor:GetAttribute("Health") or 0)>0 then
       local d=(body.Position-eye).Magnitude
       if d<near then near,best=d,body.Position end
      end
     end
     if best and not recent.down and not recent.reloading then
      if recent.ammo==0 then dispatch:FireServer("Reload",{})
      else dispatch:FireServer("Fire",{slot=recent.weapon,origin=eye,direction=(best-eye).Unit}) end
     end
     task.wait(.16)
    end
    assert(recent.progress[8]==0,"Loop guard clearance")
    for _,p in workspace.Interactives:GetDescendants() do
     if p:IsA("ProximityPrompt") and p.ObjectText=="I-20 Loop" and p.ActionText=="Secure outpost" then
      local run=game:GetService("RunService")
      local at=p.Parent.WorldPosition
      run:BindToRenderStep("EastMarker",Enum.RenderPriority.Last.Value+1,function()
       workspace.CurrentCamera.CFrame=CFrame.lookAt(player.Character.Head.Position,at)
      end)
      task.wait(.66)
      p:InputHoldBegin()
      task.wait(1)
      if p.Parent then p:InputHoldEnd() end
      run:UnbindFromRenderStep("EastMarker")
      return
     end
    end
    error("Loop flag missing")
   end
   if action=="Meet" then
				meeting=true
				local f=require(RS.Shared.Catalog).factions[6]
				local prompt=workspace.Interactives:WaitForChild(f.leader):FindFirstChildWhichIsA("ProximityPrompt",true)
				assert(prompt)
				local camera=workspace.CurrentCamera
				local services=game:GetService("RunService")
				local focus=prompt.Parent.WorldPosition
				local function face()
					if not meeting then return end
					local eye=player.Character.Head.Position
					camera.CFrame=CFrame.lookAt(eye,focus)
				end
				services:BindToRenderStep("MeetRider",Enum.RenderPriority.Last.Value+1,face)
				for i=1,3 do
					task.wait(.65)
					if not meeting then break end
					local range=(player.Character.HumanoidRootPart.Position-focus).Magnitude
					local _,visible=camera:WorldToViewportPoint(focus)
					assert(range<=prompt.MaxActivationDistance,"Emissary range "..range)
					assert(game:GetService("ProximityPromptService").Enabled,"Interaction disabled")
					assert(visible,"Speaker outside camera")
					prompt:InputHoldBegin()
					task.wait(1)
					prompt:InputHoldEnd()
					task.wait(.45)
				end
				services:UnbindFromRenderStep("MeetRider")
				return
			end
			if action=="Fire" then
				-- Confirm shared visual effects and ammo without hitting anything in town.
				data={origin=player.Character.Head.Position,direction=Vector3.yAxis,slot=data.slot}
			end
			dispatch:FireServer(action,data)
		end)
	end)
	dispatch:FireServer("Sync",{})
end)
]==]

local serverSource = [==[
if not game:GetService("RunService"):IsStudio() then return end
local test=game:GetService("StudioTestService")
local http=game:GetService("HttpService")
local players=game:GetService("Players")
local rs=game:GetService("ReplicatedStorage")
local signal=rs:WaitForChild("_RoundhouseCoopProbe")
local n=signal:GetAttribute("Clients")
local reports,notices,checks={},{},{}
local route=signal:FindFirstChild("Opening") and require(signal:FindFirstChild("Scenario") or signal.Opening)
local started=os.clock()
local stage,fault,done="boot",nil,false
local function finish(passed,err)
	if done then return end
	done=true
	local samples={}
	for pl in reports do
		local s=reports[pl] or {name=pl.Name,seq=0}
		s.notice=notices[pl]
		table.insert(samples,s)
	end
	local result={
		ok=passed,expected=n,joined=#samples,remaining=#players:GetPlayers(),stage=stage,seconds=math.floor(os.clock()-started),
		booted=workspace:GetAttribute("Booted")==true,checks=checks,clients=samples,error=err,route=route and route.log,
	}
	local ok,json=pcall(function() return http:JSONEncode(result) end)
	if not ok then json=http:JSONEncode({ok=false,stage=stage,error=tostring(json)}) end
	print("LONESTAR_SERVER "..json)
	test:EndTest(json)
end
task.delay(116,function() finish(false,"Server watchdog expired") end)
signal.OnServerEvent:Connect(function(pl,kind,data)
	if kind=="state" then reports[pl]=data
	elseif kind=="notice" then notices[pl]=data
	elseif kind=="fault" then fault=pl.Name.." • "..data end
end)
local function every(condition)
	local party=players:GetPlayers()
	if #party~=n then return false end
	for _,pl in party do
		if not reports[pl] or not condition(reports[pl],pl) then return false end
	end
	return true
end
local function await(name,seconds,condition)
	stage=name
	local deadline=os.clock()+seconds
	repeat
		if done then error("Test ended") end
		if fault then error(fault) end
		if condition() then
			table.insert(checks,name)
			return
		end
		task.wait(.06)
	until os.clock()>=deadline
	error("Timeout during "..name)
end
local function all(name,seconds,predicate)
	await(name,seconds,function() return every(predicate) end)
end
local function command(action,data)
	signal:FireAllClients(action,data or {})
end
local function exercise()
	await("Dispatch and State on every client",72,function()
		return workspace:GetAttribute("Booted") and rs:FindFirstChild("Dispatch")
			and every(function(s) return s.players==n and s.seq>=2 and s.home and s.hp>0 and s.speed>0 end)
	end)
	local leader
	for pl,s in reports do if s.leader then leader=pl end end
	assert(leader,"No settlement leader")
	local first=reports[leader]
	assert(first.day==1 and first.phase==1 and first.uid==0,"Expected a fresh Studio campaign")
    all("Chosen origins and a dry, unpowered settlement",6,function(s)
        return s.papers==0 and s.deployed and s.settlement=="Coyote Yard" and s.flag==5 and s.power==0 and s.water==0 and s.pop==0 and s.count==0 and s.class==(if s.leader then 3 else 9)
    end)
	if route then
		route.exercise(signal,reports,leader,await,all)
		stage="complete"
		return
	end
	all("Bounded VFX reuse, expiry and teardown",6,function(s) return s.pool end)
	table.insert(checks,"Each client simulated 32 simultaneous collapses, capped debris at 24 and recycled it")
	all("Daylight clock",6,function(s) return s.phase==1 and s.clock>300 and s.clock<=420 end)
	all("Textured first-person mesh on each client",10,function(s) return s.relic==s.weapon end)
	command("CameraTest")
	all("First-person camera recovers from an interrupted scripted view",8,function(s) return s.cameraTest end)
	all("Four day-one salvage sites on every client",5,function(s) return s.cacheCount==4 end)
	all("Two existing freight containers per yard",5,function(s)
		return s.freight==2 and s.cargo.x==-42 and s.cargo.z==21 and s.cargo.rev==0
	end)
	local crate=first.cargo.uid
	command("Tow",{uid=crate,rev=0,x=-34,z=14,r=1})
	all("One shared tow revision, rotation and no cost",6,function(s)
		return s.cargo.uid==crate and s.cargo.rev==1 and s.cargo.r==1 and s.cargo.x==-34 and s.cargo.z==14 and s.scrap==first.scrap
	end)
	task.wait(.34)
	command("Tow",{uid=crate,rev=0,x=-42,z=21,r=0})
	task.wait(.4)
	command("Tow",{uid=crate,rev=1,x=0,z=-36,r=0})
	task.wait(.4)
	command("Build",{id=20,x=-41,z=24,r=0})
	task.wait(.4)
	all("Stale tow, flooded pit and extra freight rejected",5,function(s)
		return s.cargo.x==-34 and s.cargo.rev==1 and s.freight==2 and s.scrap==first.scrap
	end)
    local catalog=require(rs.Shared.Catalog)
	local cost=catalog.buildings[1][4]
	command("Sprint",{on=true})
	all("Sprint replicated",5,function(s,pl)
		local h=pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
		return h and h.WalkSpeed>20 and s.speed>20
	end)
	command("Sprint",{on=false})
	all("Sprint released",5,function(s) return s.speed>0 and s.speed<20 end)
	signal:FireClient(leader,"Build",{id=1,x=34,z=20,r=0})
	task.wait(.5)
	all("Cold ring rejects the old outer site without spending",6,function(s)
		return s.count==0 and s.scrap==first.scrap and s.coreTier==0 and s.power==0 and s.beds==0
	end)
	command("Build",{id=1,x=18,z=11,r=1})
	all("Simultaneous construction on the same footprint has one UID and one cost",9,function(s)
		return s.uid>0 and s.uid==reports[leader].uid and s.visible and s.count==first.count+1 and s.scrap==first.scrap-cost
	end)
	local builtUid=reports[leader].uid
	task.wait(.35)
    signal:FireClient(leader,"Repair",{})
    all("Rebuild the shed",6,function(s) return s.roof and s.scrap==20 and s.power==0 and s.coreTier==0 end)
    task.wait(.35)
    signal:FireClient(leader,"Build",{id=8,x=-19,z=3,r=0})
    all("Roof plus manual well activates pilot power and bunks",6,function(s)
        return s.water==4 and s.power==4 and s.scrap==6 and s.beds==3 and s.coreTier==1
    end)
	local well=reports[leader].well
	task.wait(.32)
	signal:FireClient(leader,"Service",{id=well,mode="Disable"})
	all("Every client receives the well switch",6,function(s)
		return (s.rowPatch or s.wellSnapshot) and s.off and s.water==0 and s.power==4 and s.well==well and s.uid==builtUid
	end)
	task.wait(.32)
	signal:FireClient(leader,"Service",{id=well,mode="Enable"})
	all("Well restored with at least one real row delta per client",6,function(s)
		return s.rowPatch and not s.off and s.water==4 and s.well==well and s.uid==builtUid
	end)
    local station=assert(workspace:FindFirstChild("Roundhouse",true))
    assert(station:GetAttribute("ReactorTier")==1)
    assert(station.Pilot["Work light"].PointLight.Enabled)
    assert(station.Live.Festoon.Transparency==1 and station.Beacon.Flood.Transparency==1)
    assert(#workspace.Interactives.Folio:GetChildren()==6,"Missing a paper station")
    table.insert(checks,"Pilot lamps only, six stations, empty party archive")
	for i,p in players:GetPlayers() do p.Character:PivotTo(CFrame.new(6+(i-(n+1)/2)*2.6,4,37)) end
	task.wait(.65)
	command("Collect")
	all("One field case, one payout shared by the whole crew",7,function(s)
		return s.cacheCount==3 and s.scrap>=14 and s.scrap<=21 and s.scrap==reports[leader].scrap
	end)
	local afterPickup=reports[leader].scrap
	-- Other players may see the first change before their own identical
	-- request is processed. Space ordinary actions past the server cooldown.
	task.wait(.37)
	command("Service",{id=well,mode="Assign"})
	all("Crew can queue one well project before settlement without losing water",6,function(s)
		return s.assigned and s.dawns==0 and s.water==4 and s.scrap==afterPickup
	end)
    local phase=reports[leader].phase
	-- Use the real player vote for all preparation phases. Only the completed
	-- siege timer below is advanced by Studio's test hook.
	for nextPhase=phase+1,3 do
		task.wait(.3)
		command("Ready")
		all("Ready vote to phase "..nextPhase,8,function(s)
			return s.phase==nextPhase and not s.ready and s.votes==0 and s.clock>catalog.seconds[nextPhase]-10 and s.clock<=catalog.seconds[nextPhase]
		end)
	end
	all("Live siege enemy near station",10,function(s)
		return s.arrival>0 and s.raiders>0 and s.phase==3
	end)
	local remaining=reports[leader].arrival
	signal:FireClient(leader,"Export",{})
	await("Studio raid code captured by leader",5,function() return reports[leader].checkpoint end)
	task.wait(.32)
	signal:FireClient(leader,"RejoinRaid",{})
	all("All clients rebase on the saved raid and construction",10,function(s)
		return s.restored and s.assigned and s.dawns==0 and s.phase==3 and s.arrival==remaining and s.raiders>0 and s.well==well and s.water==4 and s.power==4 and s.coreTier==1 and s.uid==builtUid and s.visible
	end)
	all("Used case stays empty through raid import",5,function(s) return s.cacheCount==3 and s.scrap==afterPickup end)
	all("Freight survives saved raid",5,function(s)
		return s.freight==2 and s.cargo.uid==crate and s.cargo.x==-34 and s.cargo.z==14 and s.cargo.r==1 and s.cargo.rev==1
	end)
	workspace:SetAttribute("AdvancePhase",true)
	all("Day two income and persistent wall",8,function(s)
		return s.day==2 and s.pop==3 and s.market and s.phase==1 and s.caps>first.caps and s.uid==builtUid and s.visible
	end)
	all("Recruits staff the restored well without backdating their first shift",6,function(s)
		return s.assigned and s.dawns==0 and s.spare==2
	end)
	task.wait(.37)
	command("Service",{id=well,mode="Release"})
	all("Concurrent release returns one worker",6,function(s)
		return not s.assigned and s.spare==3 and s.water==4
	end)
	task.wait(.37)
	command("Service",{id=well,mode="Assign"})
	all("Concurrent assignment consumes one worker",6,function(s)
		return s.assigned and s.spare==2 and s.water==4
	end)
	-- Dawn's income lets every player buy slot two through the regular store.
	all("New day replaces yard stock",5,function(s) return s.cacheCount==1 end)
	task.wait(.45)
	for pl,s in reports do
		if s.owned<2 then signal:FireClient(pl,"Buy",{id=4}) end
	end
	all("Party purchase",7,function(s) return s.owned==2 end)
	command("Equip",{id=2,serial=101})
	command("Equip",{id=1,serial=102})
	command("Equip",{id=2,serial=103})
	local clip=catalog.weapons[2].clip
	all("Three rapid swaps acknowledge only the final choice for play",6,function(s)
		return s.ack==103 and s.weapon==2 and s.ammo==clip
	end)
	all("Textured alternate slot on each client",10,function(s) return s.relic==2 end)
	command("Fire",{slot=1})
	command("Equip",{id=5,serial=104})
	all("Wrong-slot action and unowned request leave the current slot unchanged",6,function(s)
		return s.ack==104 and s.weapon==2 and s.ammo==clip and s.shots==0
	end)
	local initialReserve={}
	for pl,s in reports do initialReserve[pl]=s.reserve end
	command("Fire")
	all("Shared shot events and ammunition",6,function(s) return s.ammo==clip-1 and s.shots>=n end)
	command("Reload")
	all("Each slot starts its own refill",4,function(s) return s.reloading end)
	command("Equip",{id=1})
	all("Switch interrupts refill without charge loss",5,function(s,pl)
		return not s.reloading and s.weapon==1 and s.relic==1 and s.reserve==initialReserve[pl]
	end)
	command("Equip",{id=2})
	all("Previous mesh and count restored",5,function(s) return s.weapon==2 and s.relic==2 and s.ammo==clip-1 end)
	command("Reload")
	all("Full reload",6,function(s,pl) return not s.reloading and s.ammo==clip and s.reserve==initialReserve[pl]-1 end)
	-- Move one disposable test character outside both endpoint radii.
	local away
	for pl in reports do if pl~=leader then away=pl break end end
	assert(away and away.UserId<0 and test)
	local char=away.Character
	local root=char.HumanoidRootPart
	root.Anchored=true
	char:PivotTo(CFrame.new(380,95,95))
	await("Distant client at remote site",6,function() return not reports[away].home end)
	signal:FireClient(leader,"Fire",{slot=2})
	all("Local shot and peer events reach nearby crew",6,function(s,pl)
		return pl==away or (s.shots==n+1 and (pl~=leader or s.ammo==clip-1))
	end)
	task.wait(.6)
	assert(reports[away].shots==n,"Distant event leak")
	table.insert(checks,"Distant client excluded from both endpoints")
	-- The distant participant receives the shared edit but cannot spend the
	-- settlement's stock remotely. The remaining local players can race for it.
	local extension={id=1,x=27,z=13,r=0}
	local funds=reports[leader].scrap
	notices[away]=nil
	signal:FireClient(away,"Build",extension)
	await("Player on the road cannot spend yard stock",5,function()
		return notices[away]=="Return to the roundhouse" and every(function(s)
			return s.count==2 and s.extension==0 and s.scrap==funds
		end)
	end)
	task.wait(.35)
	command("Build",extension)
	all("One new wall and charge replicated to the road and every builder",6,function(s)
		return s.count==3 and s.uid==builtUid and s.extension>0 and s.extension==reports[leader].extension
			and s.scrap==funds-cost
	end)
	task.wait(.35)
	signal:FireClient(leader,"Service",{id=reports[leader].extension,mode="Remove"})
	all("Remote player sees removal and single partial refund",6,function(s)
		return s.count==2 and s.uid==builtUid and s.extension==0 and s.scrap==funds-cost+math.floor(cost*.5)
	end)
	-- Exercise a real Roblox death, which skips the campaign's down timer.
	local reserve=reports[away].reserve
	signal:FireClient(away,"Crouch",{on=true})
	signal:FireClient(away,"Fire",{slot=2})
	await("Distant crouched player spends one charge",5,function()
		local s=reports[away]
		return s.speed>0 and s.speed<11 and s.ammo==clip-1
	end)
	signal:FireClient(away,"Reload",{})
	await("Refill pending before character death",4,function() return reports[away].reloading end)
	char.Humanoid.Health=0
	signal:FireClient(away,"Reload",{})
	await("Death cancels pending refill",4,function()
		local s=reports[away]
		return not s.reloading and s.ammo==clip-1 and s.reserve==reserve
	end)
	await("Automatic respawn restores movement and optics with no extra charge",15,function()
		local s=reports[away]
		return away.Character and away.Character~=char and s.home and s.speed>12 and s.speed<20
			and s.optics and s.relic==2 and s.weapon==2 and s.ammo==clip-1 and s.reserve==reserve
	end)
	signal:FireClient(away,"Reload",{})
	await("First refill after respawn costs exactly one charge",6,function()
		local s=reports[away]
		return s.ammo==clip and not s.reloading and s.reserve==reserve-1
	end)
	for i,f in catalog.factions do
		local rig=workspace.Interactives:FindFirstChild(f.leader)
		assert(rig and rig.PrimaryPart and #rig:GetDescendants()>45,"Missing emissary "..i)
	end
	assert(#workspace.Frontier.Embassies:GetChildren()==7)
	table.insert(checks,"All seven leaders and meeting places")
	all("Skinned emissary with face bones on every client",9,function(s) return s.skinned end)
	for _,pl in players:GetPlayers() do
		local skin=pl.Character:FindFirstChild("OriginAppearance")
		assert(skin and skin:FindFirstChildWhichIsA("SpecialMesh",true),"Missing player outfit")
	end
	for _,kind in {"Medic","Engineer","Scout","Officer"} do
		local found=false
		for _,actor in workspace.Interactives:GetChildren() do
			if actor:GetAttribute("Kind")==kind and actor:FindFirstChildWhichIsA("SpecialMesh",true) then found=true end
		end
		assert(found,"Missing sculpted NPC "..kind)
	end
	table.insert(checks,"Curved player outfits and all four regional companions")
	for phase=2,4 do
		workspace:SetAttribute("AdvancePhase",true)
		all("Day two advance "..phase,7,function(s)
			return if phase==4 then s.day==3 and s.phase==1 else s.day==2 and s.phase==phase
		end)
	end
	all("One completed dawn replicated across the party",6,function(s)
		return s.assigned and s.dawns==1 and s.water==4 and s.spare==2
	end)
	command("Vote",{id=6})
	task.wait(.55)
	all("Reject an unsponsored vote",4,function(s) return s.pactVote==0 and s.primary==0 end)
	local guest
	for pl,s in reports do if not s.leader then guest=pl break end end
	assert(guest)
	for stat=4,10 do
		task.wait(.33)
		signal:FireClient(guest,"Stat",{id=6})
		local deadline=os.clock()+4
		repeat task.wait(.1) until reports[guest].agi>=stat or os.clock()>deadline
		assert(reports[guest].agi==stat,"Agility allocation")
	end
	all("I-20 guard roster survives two dawn patrol resets",6,function(s)
  return s.loopGuards==3 and not s.loop and s.sponsor==0
 end)
 away.Character:PivotTo(CFrame.new(97,4,83))
 task.wait(.85)
 signal:FireClient(away,"EastGuard",{})
 all("Guest clears and claims I-20 for the whole crew",18,function(s)
  return s.loopGuards==0 and s.loop
 end)
 local rider=workspace.Interactives[catalog.factions[6].leader]
	-- Start on the public side. Each multiplayer client can have a different viewport.
	guest.Character:PivotTo(rider.PrimaryPart.CFrame*CFrame.new(0,4,-6)*CFrame.Angles(0,math.pi,0))
	task.wait(1.2)
	signal:FireClient(guest,"Meet",{})
	all("Guest with Agility 10 sponsors the riders",12,function(s) return s.sponsor==32 end)
	signal:FireClient(leader,"Vote",{id=6})
	await("Leader cannot sign alone",5,function()
		return reports[leader].pactVote==6 and reports[leader].pactCount==1 and every(function(s) return s.primary==0 end)
	end)
	task.wait(.4)
	-- With four clients, leave one deployed guest idle throughout ratification.
	local pending=math.floor(n/2)
	for _,voter in players:GetPlayers() do
		if voter~=leader and pending>0 then
			signal:FireClient(voter,"Vote",{id=6})
			pending-=1
		end
	end
	all("Crew ratification, primary alliance, ballot cleared",6,function(s)
		return s.primary==6 and s.pacts==32 and s.pactVote==0 and s.pactCount==0
	end)
	command("Vote",{id=2})
	task.wait(.55)
	all("Riders exclude Republic",5,function(s) return s.primary==6 and s.pactVote==0 and s.pacts==32 end)
	signal:FireClient(leader,"Service",{id=well,mode="Remove"})
	all("Remove one building and keep its neighbor on every client",6,function(s)
		return (s.dropped or s.dropSnapshot) and s.well==0 and s.water==0 and s.uid==builtUid and s.visible and s.count==1
	end)
	task.wait(.32)
	-- Only the isolated StudioTestService fake clients created by this test.
	assert(test and leader.UserId<0 and #players:GetPlayers()==n)
	local before=reports[leader].phase
	for _,pl in players:GetPlayers() do
		if pl~=leader then signal:FireClient(pl,"Ready",{}) end
	end
	all("Pending final readiness vote",5,function(s) return s.votes==n-1 and s.phase==before end)
	leader:Kick("StudioTestService disconnect test")
	await("Leader handoff and ready countdown after disconnect",8,function()
		if #players:GetPlayers()~=n-1 then return false end
		local leaders=0
		for _,pl in players:GetPlayers() do
			local s=reports[pl]
			if not s or s.players~=n-1 or s.ready or s.phase~=before+1 or s.pacts~=32 or s.uid~=builtUid then return false end
			if s.leader then leaders+=1 end
		end
		return leaders==1
	end)
	stage="complete"
end
local ok,err=xpcall(exercise,debug.traceback)
finish(ok,if ok then nil else tostring(err))
]==]

local function attach(class,name,parent,source)
	local object=Instance.new(class)
	table.insert(created,object)
	object.Name=name
	if source then object.Source=source end
	object.Parent=parent
	return object
end
local function run()
	local runService=game:GetService("RunService")
	assert(runService:IsStudio() and not runService:IsRunning(),"Run from Studio edit mode")
	assert(CLIENT_COUNT==2 or CLIENT_COUNT==4,"Set CLIENT_COUNT to 2 or 4")
	local rs=game:GetService("ReplicatedStorage")
	assert(rs:FindFirstChild("Shared") and not rs:FindFirstChild(SIGNAL),"Expected a clean Lone Star place")
	local bridge=attach("RemoteEvent",SIGNAL,rs)
	bridge:SetAttribute("Clients",CLIENT_COUNT)
	if OPENING_SOURCE then attach("ModuleScript","Opening",bridge,OPENING_SOURCE) end
	if SCENARIO_SOURCE then attach("ModuleScript","Scenario",bridge,SCENARIO_SOURCE) end
	attach("Script",SIGNAL,game:GetService("ServerScriptService"),serverSource)
	attach("LocalScript",SIGNAL,game:GetService("StarterPlayer").StarterPlayerScripts,clientSource)
	local complete,ok,result=false,false,nil
	task.spawn(function()
		ok,result=pcall(function() return test:ExecuteMultiplayerTestAsync(CLIENT_COUNT,"RoundhouseCoop") end)
		complete=true
	end)
	local limit=os.clock()+135
	repeat task.wait(.2) until complete or os.clock()>limit
	assert(complete,"Edit-mode watchdog expired before Studio returned")
	assert(ok,tostring(result))
	assert(type(result)=="string","No server report returned")
	local report=http:JSONDecode(result)
	assert(type(report)=="table" and type(report.ok)=="boolean","Malformed server report")
	return report
end
local ok,result=xpcall(run,debug.traceback)
for _,object in created do object:Destroy() end
local report=if ok then result else {ok=false,stage="launch",expected=CLIENT_COUNT,error=tostring(result)}
print("LONESTAR_COOP "..http:JSONEncode(report))

