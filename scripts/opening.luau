-- Temporary StudioTestService probe. Only scripts/coop.luau installs it.
-- Two participants go to Perdido. The others, when present, remain home.
-- No position writes, inventory edits, phase overrides, or death commands.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local C=require(game:GetService("ReplicatedStorage").Shared.Catalog)
local Route={log={}}
local V=Vector3.new
local refinery=C.locations[5]
local here=V(refinery.x,0,refinery.z)
local function planar(p)
	return V(p.X,0,p.Z)
end
local player=Players.LocalPlayer
local shown={}
if player then
	local prompts=game:GetService("ProximityPromptService")
	prompts.PromptShown:Connect(function(p) shown[p]=true end)
	prompts.PromptHidden:Connect(function(p) shown[p]=nil end)
end
local current,at,used=nil,"start",""
local distance=0
local previous
function Route.read(s,root)
	current=s
	if not root then return end
	local p=planar(root.Position)
	if previous and (p-previous).Magnitude<15 then distance+=(p-previous).Magnitude end
	previous=p
	local playing=0
	local field=workspace:FindFirstChild("Frontier")
	local station=field and field:FindFirstChild("Roundhouse")
	local layer=station and station:FindFirstChild("Live")
	local gauge=layer and layer:FindFirstChild("Gauge")
	if gauge then
		for _,sound in gauge:GetChildren() do
			if sound.Name=="Dynamo" and sound.IsLoaded and sound.IsPlaying and sound.Volume>0 then playing+=1 end
		end
	end
	return {x=math.round(p.X),z=math.round(p.Z),walked=math.round(distance),down=s.down or 0,
		dynamo=playing,
		refinery=s.town.claimed[5],guards=s.progress[5],generator=s.town.generator,
		at=at,used=used,kills=s.p.kills}
end
local function walk(points,label)
	local char=player.Character
	local root,h=char.PrimaryPart,char.Humanoid
	for i,point in points do
		local dest=V(point[1],0,point[2])
		local expiry=os.clock()+9
		at=label.." "..i
		repeat
			h:MoveTo(dest+V(0,root.Position.Y,0))
			task.wait(.1)
			assert(os.clock()<expiry,"Walk blocked toward "..tostring(dest).." from "..tostring(root.Position))
		until (planar(root.Position)-dest).Magnitude<2
	end
	h:Move(Vector3.zero)
	at=label
end
local function prompt(name,action)
	local root=player.Character.PrimaryPart
	local target
	for _,p in workspace:GetDescendants() do
		if p:IsA("ProximityPrompt") and p.Enabled and (p.ObjectText==name or p.ActionText==name)
			and (not action or p.ActionText==action) then
			local range=(root.Position-p.Parent.WorldPosition).Magnitude
			if range<p.MaxActivationDistance then target=p break end
		end
	end
	assert(target,"Out of range or absent: "..name.." at "..tostring(root.Position))
	local bind="OpeningPrompt"
	local focus=target.Parent.WorldPosition
	local function face()
		workspace.CurrentCamera.CFrame=CFrame.lookAt(player.Character.Head.Position,focus)
	end
	face()
	Run:BindToRenderStep(bind,Enum.RenderPriority.Camera.Value+5,face)
	local ok,err=pcall(function()
		local deadline=os.clock()+2
		repeat task.wait(.1) until shown[target] or os.clock()>deadline
		if not shown[target] then
			local visible={}
			for p in shown do table.insert(visible,p.ObjectText.."/"..p.ActionText) end
			error(name.." hidden by "..table.concat(visible,", ").." at "..tostring(root.Position))
		end
		task.wait(.25)
		target:InputHoldBegin()
		task.wait(target.HoldDuration+.5)
		target:InputHoldEnd()
		used=action or name
	end)
	Run:UnbindFromRenderStep(bind)
	assert(ok,err)
end
local function clear(dispatch)
	-- Drive the game's ordinary client actions against the three simulated
	-- refinery guards. The server resolves every contact and cooldown.
	local deadline=os.clock()+15
	while current.progress[5]>0 and os.clock()<deadline do
		local origin=player.Character.Head.Position
		local best,near=nil,110
		for _,actor in workspace.Ironhide:GetChildren() do
			local body=actor:FindFirstChild("Chest",true)
			if body and (actor:GetAttribute("Health") or 0)>0 and (planar(body.Position)-here).Magnitude<120 then
				local d=(body.Position-origin).Magnitude
				if d<near then near,best=d,body.Position end
			end
		end
		if best and not current.down and not current.reloading and current.ammo>0 then
			dispatch:FireServer("Fire",{slot=current.weapon,origin=origin,direction=(best-origin).Unit})
		end
		task.wait(.33)
	end
end
local function truck()
	return workspace.Interactives.Truck.PrimaryPart.CFrame
end
function Route.motor(s,root)
	local row=Route.read(s,root)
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
local function steer(d,dispatch)
	-- Feed ordinary integer controls while the native camera keeps following.
	local function drive(turn,throttle)
		dispatch:FireServer("Drive",{turn=turn,throttle=throttle})
		task.wait(.06)
	end
	local stop=os.clock()+10
	if d.drive=="back" then
		while truck().Z<47 and os.clock()<stop do drive(0,-1) end
		drive(0,0)
	elseif d.drive=="east" or d.drive=="return" then
		local sign=if d.drive=="east" then 1 else -1
		while (truck().X-d.untilX)*sign<0 and os.clock()<stop do
			local cf=truck()
			local heading=math.atan2(cf.LookVector.X,-cf.LookVector.Z)
			local target=math.pi*.5+sign*math.clamp((56-cf.Z)*.055,-.35,.35)
			local turn=if math.abs(target-heading)<.08 then 0 else math.sign(target-heading)
			drive(turn,if math.abs(target-heading)>.32 then 0 else sign)
		end
		drive(0,0)
	end
end
local function holdDistrict(id,dispatch)
 local pl=game.Players.LocalPlayer
 local deadline=os.clock()+22
 local area=C.locations[id]
 local center=V(area.x,0,area.z)
 while os.clock()<deadline and current.progress[id]>0 do
  local eye=pl.Character.Head.Position
  local best,near=nil,115
  for _,unit in workspace.Ironhide:GetChildren() do
   local chest=unit:FindFirstChild("Chest",true)
   if chest and (chest.Position-center).Magnitude<105 and (unit:GetAttribute("Health") or 0)>0 then
    local dist=(chest.Position-eye).Magnitude
    if dist<near then near,best=dist,chest.Position end
   end
  end
  if best and not current.down and not current.reloading then
   if current.ammo==0 then dispatch:FireServer("Reload",{})
   else dispatch:FireServer("Fire",{slot=current.weapon,origin=eye,direction=(best-eye).Unit}) end
  end
  task.wait(.29)
 end
end
function Route.act(d,dispatch)
	if d.fight then holdDistrict(d.fight,dispatch)
	elseif d.drive then steer(d,dispatch)
	elseif d.walk then walk(d.walk,d.label)
	elseif d.prompt then prompt(d.prompt,d.action)
	elseif d.clear then clear(dispatch)
	else error("Unknown opening step") end
end
function Route.exercise(signal,reports,leader,await,all)
	local scout
	for pl in reports do if pl~=leader then scout=pl break end end
	assert(scout)
	local function mark(label)
		local h,v=reports[leader],reports[scout]
		table.insert(Route.log,{event=label,clock=h.clock,water=h.water,power=h.power,
			home={x=h.opening.x,z=h.opening.z,hp=h.hp},scout={x=v.opening.x,z=v.opening.z,hp=v.hp},
			guards=v.opening.guards,scrap=h.scrap,nearbyMotor=v.opening.dynamo,remoteMotor=h.opening.dynamo})
	end
	local function send(pl,data) signal:FireClient(pl,"Opening",data) end
	local function walkTo(pl,label,points) send(pl,{label=label,walk=points}) end
	local function arrived(pl,label) return reports[pl].opening.at==label end
	local function visit(pl,label,points,limit)
		walkTo(pl,label,points)
		await(label,limit,function() return arrived(pl,label) end)
	end
	all("Fresh party tracking three Perdido guards",6,function(s)
		return s.opening and s.opening.guards==3 and not s.opening.refinery and s.clock>350
	end)
	local road={{3,54},{41,55},{94,55}}
	mark("Cold start")
	walkTo(scout,"East rail exit",road)
	await("Visitor walks the main line past the wrecks",14,function()
		return arrived(scout,"East rail exit") and reports[scout].opening.x>90
	end)
	walkTo(scout,"Refinery approach",{{117,58},{155,76}})
	signal:FireClient(leader,"Repair",{})
	all("Roof repaired while visitor is away",6,function(s) return s.roof and s.scrap==26 end)
	task.wait(.35)
	signal:FireClient(leader,"Build",{id=8,x=-19,z=3,r=0})
	all("Pilot power reaches the traveling player",6,function(s)
		return s.water==4 and s.power==4 and s.scrap==12 and s.coreTier==1
	end)
	assert(reports[scout].opening.x>90 and reports[leader].home)
	mark("Pilot on")
	visit(leader,"Follow through junction",{{0,56},{44,55},{94,55},{115,57}},14)
	await("Visitor downed by refinery guards outside the yard",22,function()
		local v=reports[scout]
		return v.opening.down>0 and v.opening.x>149 and v.hp==0
	end)
	mark("Visitor down")
	local pos=reports[scout].opening
	visit(leader,"Partner reaches visitor",{{pos.x-5,pos.z-2}},8)
	local reward=reports[leader].caps
	send(leader,{prompt="Revive"})
	await("Prompt revives partner in place and awards rescuer once",6,function()
		local v=reports[scout]
		return v.hp>0 and v.opening.down==0 and v.opening.x>145 and reports[leader].caps==reward+12
	end)
	mark("Field revive")
	send(scout,{clear=true})
	send(leader,{clear=true})
	all("All three refinery guards cleared",17,function(s) return s.opening.guards==0 end)
	assert(reports[leader].opening.kills+reports[scout].opening.kills==3)
	visit(scout,"Reach refinery flag",{{178,89},{203,106},{refinery.x-3,refinery.z}},13)
	local before={}
	for pl,s in reports do before[pl]=s.caps end
	-- The archive cabinet also has the district name. Select the flag action.
	send(scout,{prompt=refinery.name,action="Secure outpost"})
	all("Party claim and one district award per deployed member",6,function(s,pl)
		return s.opening.refinery and s.caps==before[pl]+65 and (pl~=scout or s.opening.used=="Secure outpost")
	end)
	mark("Perdido claimed")
	signal:FireClient(scout,"Travel",{id=1})
	await("Shared travel returns visitor to the yard",5,function() return reports[scout].home end)
	visit(scout,"Walk the empty bridge to center bay",{{0,-24},{0,-90},{5,-101}},18)
	send(scout,{prompt="Locomotive No. 6"})
	all("Day one governor and 12 MW on all clients",6,function(s,pl)
		return s.day==1 and s.phase==1 and s.opening.generator and s.coreTier==2
			and s.power==12 and s.water==4 and s.opening.refinery and s.hp>0
			and (pl~=scout or s.opening.used=="Locomotive No. 6")
	end)
	all("Motor loop loaded beside the live gauge only",10,function(s,pl)
		return s.opening.dynamo==(if pl==scout then 1 else 0)
	end)
	mark("Governor installed")
	assert(reports[scout].opening.walked>325)
end
return Route
