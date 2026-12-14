-- Dryline first-person presentation. Prediction only drives the camera and VFX.
-- Ammo, damage, range, reload and movement permission all belong to the server.
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local Debris = game:GetService("Debris")
local Tween = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local Janitor = require(script.Parent:WaitForChild("Janitor"))
local EffectPool = require(script.Parent:WaitForChild("EffectPool"))
local Intent = require(script.Parent:WaitForChild("EquipIntent"))
local selection=Intent.new()
local Relics = require(script.Parent:WaitForChild("Relics"))
local lifecycle,effects
local Rig = require(script.Parent:WaitForChild("FPSRig"))
local catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Catalog"))
local spring = require(script.Parent:WaitForChild("spr"))
local inspect = Instance.new("NumberValue")
local inspecting = false
local function showKit(on)
	if inspecting == on then return end
	inspecting=on
	spring.target(inspect,1,if on then 2.5 else 7,{Value=if on then 1 else 0})
end
local player = Players.LocalPlayer
local FPS = {}

local V, CF, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local sin, cos, pi, clamp = math.sin, math.cos, math.pi, math.clamp
local rand = Random.new()
local function approach(from,to,rate,dt)
	return from+(to-from)*(1-math.exp(-rate*dt))
end

local profiles = {
	{kick=1,    pitch=2.45, color=rgb(255,189,82),   reach=1.03},
	{kick=.55,  pitch=3,    color=rgb(133,251,213),  reach=1.14, auto=true},
	{kick=1.78, pitch=1.73, color=rgb(255,144,53),   reach=1.18, auto=true},
	{kick=.66,  pitch=3.5,  color=rgb(85,223,255),   reach=1.16, auto=true},
	{kick=2,    pitch=1.38, color=rgb(255,232,145),  reach=1.29},
}
for id,profile in profiles do
	local row=catalog.weapons[id]
	profile.capacity,profile.cooldown,profile.refill=row.clip,row.interval,row.refill
end
local key = Enum.KeyCode
local slots={[key.One]=1,[key.Two]=2,[key.Three]=3,[key.Four]=4,[key.Five]=5}
local ctx, rig, parked, config, hud
local slot, armor = 0, false
local stamina, ads, dash, duck = 100, 0, 0, 0
local shoulder, trigger, sprintKey, crouchKey = false, false, false, false
local sprint, crouch, fatigued = false, false, false
local nextShot, buffered, shotAt, reloadAt = 0, 0, -100, -100
local aimDrift, shove, bounce, roll = Vector2.zero, 0, 0, 0
local cycle, effort, floorShock, oldFall, swapAt = 0, 0, 0, 0, 0
local hpPulse, confirmAt, kill, emptyAt = 0, -100, false, -100
local lastAmmo, expected, reloadAck, reloadStage = 0, 0, false, 0
local wall, wallRequest, wheel, displayCharge = 0, 0, 0, -1
local locked, placing = false, false
local sourceCam, baseCam, appliedCam
local initialSensitivity, initialFov = 1, 76
local prefs = {fov=76,sensitivity=1,shake=1,volume=1}
local function state()
	return ctx and ctx.state()
end
local function active(s)
	return s and not (s.town and s.town.won) and not s.down and not ctx.blocked() and (s.hp or 1)>0
end
local function currentHumanoid()
	local char=player.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end
local function ease(obj,time,goal)
	local t=Tween:Create(obj,TweenInfo.new(time,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),goal)
	t:Play()
end

-- Screen-space feedback uses the same optical center as Camera.LookVector.
local function overlay()
	local gui=Instance.new("ScreenGui")
	gui.Name="Dryline optics"
	gui.ResetOnSpawn=false
	gui.IgnoreGuiInset=true
	gui.DisplayOrder=4
	gui.Enabled=false
	gui.Parent=player:WaitForChild("PlayerGui")
	local function line(name,w,h,c,degrees,z)
		local p=Instance.new("Frame")
		p.Name=name
		p.BorderSizePixel=0
		p.BackgroundColor3=c
		p.Position=UDim2.fromScale(.5,.5)
		p.AnchorPoint=Vector2.new(.5,.5)
		p.Size=UDim2.fromOffset(w,h)
		p.Rotation=degrees
		p.ZIndex=z
		p.Parent=gui
		return p
	end
	local edge, arms, hits = {},{},{}
	for i=1,4 do
		local a=(i-1)*90
		local x,y=math.round(cos(math.rad(a))),math.round(sin(math.rad(a)))
		local f=line("Impact",1,1,rgb(184,41,16),0,1)
		f.Size=if x~=0 then UDim2.fromScale(.25,1) else UDim2.fromScale(1,.29)
		f.Position=UDim2.fromScale(.5+.375*x,.5+.355*y)
		f.BackgroundTransparency=1
		local grad=Instance.new("UIGradient")
		grad.Rotation=a
		grad.Transparency=NumberSequence.new({
			NumberSequenceKeypoint.new(0,1),
			NumberSequenceKeypoint.new(.65,.765),
			NumberSequenceKeypoint.new(1,0),
		})
		grad.Parent=f
		edge[i]=f
		local lip=line("Guide",7,2,rgb(25,27,21),a,2)
		local mark=line("Point",5,2,rgb(253,242,213),a,3)
		arms[i]={lip,mark,x,y}
		local r=math.rad(a+45)
		local hit=line("Confirm",8,2,rgb(247,221,156),a+45,4)
		hit.Visible=false
		hits[i]={hit,cos(r),sin(r)}
	end
	local rim=line("Center shade",5,5,rgb(32,27,22),45,2)
	rim.BackgroundTransparency=.41
	local dot=line("Reticle",3,3,rgb(255,239,184),45,5)
	return {gui=gui,edge=edge,arms=arms,hits=hits,dot=dot,rim=rim}
end

local function updateOverlay(s,t,dt)
	hpPulse=math.max(0,hpPulse-dt*1.87)
	local low=clamp(1-((s.hp or 100)/math.max(1,s.maxHp or 100))/.3,0,1)
	local vignette=clamp(hpPulse+low*(.35+.14*sin(t*6)),0,.87)
	for _,f in hud.edge do f.BackgroundTransparency=1-vignette end
	local hitTime=t-confirmAt
	local showing=hitTime<.275
	local shrink=math.exp(-hitTime*17)
	local gap=math.floor(7+(if slot==3 then 8 else 0)+effort*3+shove*8+dash*5-ads*4)
	local fade=math.max(inspect.Value,dash,ads*.93,if showing then .75 else 0,if s.reloading then .84 else 0)
	hud.dot.Visible=inspect.Value<.3
	hud.rim.Visible=inspect.Value<.3
	hud.dot.BackgroundColor3=if expected<=0 then rgb(255,123,59) else rgb(255,239,184)
	for i,part in hud.arms do
		local point=UDim2.new(.5,gap*part[3],.5,gap*part[4])
		part[1].Position=point
		part[2].Position=point
		part[1].BackgroundTransparency=.53+.47*fade
		part[2].BackgroundTransparency=.21+.79*fade
		local hit=hud.hits[i]
		local marker=hit[1]
		marker.Visible=showing
		if showing then
			local dist=(if kill then 13 else 10)+7*shrink
			marker.BackgroundColor3=if kill then rgb(255,104,47) else rgb(255,247,209)
			marker.BackgroundTransparency=clamp((hitTime-.105)*6,0,1)
			marker.Position=UDim2.new(.5,dist*hit[2],.5,dist*hit[3])
		end
	end
end

-- Local, bundled audio layers make this playable before private audio uploads.
local tone = "volume_slider.ogg"
local impact = "impact_explosion_03.mp3"
local thud = "action_jump_land.mp3"
local function sound(file,volume,pitch,at,length)
	if (prefs.volume or 1)<=0 then return end
	local sample=Instance.new("Sound")
	sample.SoundId="rbxasset://sounds/"..file
	sample.Volume=volume*(prefs.volume or 1)
	sample.PlaybackSpeed=pitch
	sample.RollOffMaxDistance=152
	sample.RollOffMinDistance=10
	sample.Parent=at or SoundService
	sample:Play()
	if length then
		task.delay(length,function()
			if sample.Parent then ease(sample,.07,{Volume=0}) end
		end)
	end
	Debris:AddItem(sample,if length then length+.22 else 2.5)
end
local function report(profile,at)
	local rate=profile.pitch*rand:NextNumber(.959,1.041)
	sound(impact,.39*math.min(1.3,profile.kick+.28),rate,at,.18+.08*profile.kick)
	sound(thud,.41,rate*.73,at)
	if profile==profiles[4] or profile==profiles[5] then sound(tone,.28,rate*1.1,at,.1) end
end
local function transient(c,cf,sz,ttl,priority)
	return effects:borrow(c,cf,sz,os.clock()+ttl,priority)
end
local function sparks(pos,color,count,scale,audio)
	local part=transient(color,CF(pos),V(.01,.01,.01),if audio then 2.6 else .45)
	if not part then return nil end
	part.Transparency=1
	local p=effects:emitter(part)
	p.Color=ColorSequence.new(color,rgb(235,83,29))
	p.Size=NumberSequence.new({
		NumberSequenceKeypoint.new(0,.26*scale),
		NumberSequenceKeypoint.new(.42,.12*scale),
		NumberSequenceKeypoint.new(1,0),
	})
	p.Speed=NumberRange.new(3*scale,13*scale)
	p:Emit(count)
	return part
end
local function tracer(p1,p2,profile,priority)
	local d=(p1-p2).Magnitude
	if d<.15 then return end
	local w=if profile==profiles[4] or profile==profiles[5] then .062 else .028
	local p=transient(profile.color,CF((p1+p2)*.5,p2),V(w,w,d),.14,priority)
	if not p then return end
	p.Transparency=.22
	ease(p,.092,{Transparency=1,Size=V(.004,.004,d)})
end
local function flash(pos,profile,priority)
	local r=.18*profile.kick+.11
	local p=transient(profile.color,CF(pos),V(r,r,r),.1,priority)
	if not p then return end
	p.Shape=Enum.PartType.Ball
	p.Transparency=.22
	ease(p,.076,{Transparency=1,Size=V(r*1.8,r*1.8,r*1.8)})
	return p
end

function FPS.effect(kind,data)
	if not ctx or not data or not workspace.CurrentCamera then return end
	local now=os.clock()
	if kind=="Hit" then
		confirmAt,kill=now,data.kill==true
		sound(tone,if kill then .38 else .185,if kill then 2.1 else 3.3,nil,if kill then .16 else .07)
	elseif kind=="Hurt" then
		hpPulse=clamp(hpPulse+.40+(data.damage or 8)*.021,0,.9)
		roll+=rand:NextNumber(-.022,.022)
		sound(thud,.78,.69)
	elseif kind=="Shot" or kind=="Break" then
		local p=data.position
		if typeof(p)~="Vector3" then return end
		local dist=(workspace.CurrentCamera.CFrame.Position-p).Magnitude
		if kind=="Break" then
			if dist>210 then return end
			local emitter=sparks(p,rgb(255,178,94),22,1.8,true)
			if dist<125 and data.width and data.depth then effects:collapse(now,p,data.width,data.depth,data.id) end
			if emitter then sound(impact,.73,.87,emitter) end
			if dist<32 then roll+=rand:NextNumber(-.016,.016) end
			return
		end
		local profile=profiles[data.weapon] or profiles[1]
		local origin=data.origin
		if data.player~=player and data.player~=player.UserId and typeof(origin)=="Vector3" then
			if dist<180 or (workspace.CurrentCamera.CFrame.Position-origin).Magnitude<180 then
				local host=sparks(origin,profile.color,5,.75,true)
				if host then report(profile,host) end
				flash(origin,profile)
				tracer(origin,p,profile)
			end
		end
		if dist<210 then sparks(p,profile.color,6,1) end
	end
end

local rayFilter=RaycastParams.new()
rayFilter.FilterType=Enum.RaycastFilterType.Exclude
rayFilter.IgnoreWater=true
local function query(camera,maxDistance)
	rayFilter.FilterDescendantsInstances={camera,player.Character}
	local cf=camera.CFrame
	return workspace:Raycast(cf.Position,cf.LookVector*maxDistance,rayFilter)
end
local function fire(camera,t)
	buffered=0
	if expected<=0 then
		if t-emptyAt>.5 then
			sound(thud,.35,2.95,nil,.046)
			emptyAt=t
		end
		trigger=false
		return
	end
	local cf=camera.CFrame
	ctx.send("Fire",{origin=cf.Position,direction=cf.LookVector,slot=slot})
	expected-=1
	shotAt=t
	nextShot=t+config.cooldown
	sprintKey=false
	local tip=rig.tip.Position
	local contact=query(camera,350)
	local target=if contact then contact.Position else cf.Position+cf.LookVector*350
	tracer(tip,target,config,true)
	flash(tip,config,true)
	report(config)
	local punch=config.kick*(1-.33*ads)
	shove=math.min(2.1,shove+punch)
	bounce=math.min(1.65,bounce+.9*punch)
	roll+=rand:NextNumber(-.009,.009)*punch
	wheel+=pi/3
end

local function setMovement(running,low)
	if sprint~=running then
		sprint=running
		ctx.send("Sprint",{on=sprint})
	end
	if crouch~=low then
		crouch=low
		ctx.send("Crouch",{on=crouch})
	end
end
local function clearButtons()
	showKit(false)
	selection.target=nil
	trigger,shoulder,sprintKey,crouchKey,buffered=false,false,false,false,0
end
local function controls(input,processed)
	if processed or not ctx or not locked or Input:GetFocusedTextBox() then return end
	local s=state()
	if not active(s) then return end
	local code=input.KeyCode
	local kind=input.UserInputType
	if code==key.X or code==key.ButtonY then
		if not selection.target and not s.reloading and reloadAt<=0 and not trigger and not shoulder then
			showKit(not inspecting)
			sprintKey=false
			buffered=0
		end
		return
	end
	-- Ordinary movement and unrelated keys leave the inspection pose alone.
	local step=if code==key.ButtonR1 then 1 elseif code==key.ButtonL1 then -1 else 0
	if slots[code] or step~=0 then
		local request=Intent.request(selection,slot,s.owned or 1,slots[code],step,os.clock())
		if request then
			showKit(false)
			trigger,buffered,swapAt=false,0,selection.started
			ctx.send("Equip",request)
		end
	elseif kind==Enum.UserInputType.MouseButton1 or code==key.ButtonR2 then
		showKit(false)
		trigger=true
		buffered=os.clock()+(if selection.target then .36 elseif inspect.Value>.08 then .25 else .105)
	elseif kind==Enum.UserInputType.MouseButton2 or code==key.ButtonL2 then
		showKit(false)
		shoulder=true
		sprintKey=false
	elseif code==key.R or code==key.ButtonX then
		local t=os.clock()
		if not selection.target and config and expected<config.capacity and (s.reserve or 0)>0 and not s.reloading and reloadAt<=0 then
			showKit(false)
			ctx.send("Reload",{})
			reloadAt,reloadStage,reloadAck=t,0,false
			sprintKey=false
			trigger=false
			sound(thud,.31,1.37)
		end
	elseif code==key.LeftShift or code==key.RightShift or code==key.ButtonL3 then
		showKit(false)
		sprintKey=true
		crouchKey=false
	elseif code==key.C or code==key.ButtonB then
		crouchKey=not crouchKey
		sprintKey=false
	end
end
local function release(input)
	local code=input.KeyCode
	if input.UserInputType==Enum.UserInputType.MouseButton1 or code==key.ButtonR2 then trigger=false end
	if input.UserInputType==Enum.UserInputType.MouseButton2 or code==key.ButtonL2 then shoulder=false end
	if code==key.LeftShift or code==key.RightShift or code==key.ButtonL3 then sprintKey=false end
end

local function cameraMode(on,camera,hum,workshop)
	-- Walking and building share one first-person camera. Only release its
	-- original sensitivity and framing when another view actually takes over.
	workshop=workshop==true
	if locked==on and placing==workshop then return end
	if (on or workshop) and not (locked or placing) then
		initialSensitivity=Input.MouseDeltaSensitivity
		initialFov=camera.FieldOfView
	end
	locked,placing=on,workshop
	hud.gui.Enabled=on
	if on then
		swapAt=os.clock()
	else
		clearButtons()
		setMovement(false,false)
		ads,dash,duck,shove,bounce,roll,effort=0,0,0,0,0,0,0
		aimDrift,oldFall,floorShock=Vector2.zero,0,0
		if hum then hum.CameraOffset=Vector3.zero end
		if rig then rig.folder.Parent=nil end
	end
	if on or workshop then
		player.CameraMode=Enum.CameraMode.LockFirstPerson
		Input.MouseIconEnabled=false
		Input.MouseBehavior=Enum.MouseBehavior.LockCenter
		if workshop then
			prefs=(ctx.settings and ctx.settings()) or prefs
			camera.FieldOfView=clamp(prefs.fov or 76,55,105)
			Input.MouseDeltaSensitivity=clamp(initialSensitivity*(prefs.sensitivity or 1),.04,4)
		end
	else
		player.CameraMode=Enum.CameraMode.Classic
		Input.MouseBehavior=Enum.MouseBehavior.Default
		Input.MouseIconEnabled=true
		Input.MouseDeltaSensitivity=initialSensitivity
		if camera then camera.FieldOfView=initialFov end
	end
end

-- Keep only one inactive native shell. Remove the mesh clone before parking
-- so Relics remains the sole owner of its two editable mesh records.
local function changeRig(id,armored)
	local nextRig
	if parked then
		if parked.id==id and parked.armored==armored then nextRig=parked
		else parked.folder:Destroy() end
		parked=nil
	end
	if rig then
		if rig.core.Parent==rig.folder then
			rig.folder.Parent=nil
			local part=rig.core:FindFirstChild("Relic")
			if part then part:Destroy() end
			parked=rig
		else rig.folder:Destroy() end
	end
	if nextRig then
		Relics.attach(nextRig.core,id)
	else
		nextRig=Rig.new(id,armored)
		nextRig.id,nextRig.armored=id,armored
	end
	return nextRig
end
local function equipment(s,t)
	local id=if profiles[s.weapon] then s.weapon else 1
	local status=Intent.resolve(selection,id,s.equipAck,t)
	if status=="cancelled" then trigger,buffered=false,0 end
	local intact=rig and rig.core.Parent==rig.folder
	if status=="waiting" and intact then return 0 end
	if not intact or id~=slot or armor~=(s.armor==true) then
		showKit(false)
		slot,armor,config=id,s.armor==true,profiles[id]
		rig=changeRig(slot,armor)
		if status~="confirmed" then swapAt=t end
		lastAmmo,expected,displayCharge=s.ammo or 0,s.ammo or 0,-1
		reloadAt,reloadStage,reloadAck=-100,0,false
		sound(thud,.28,1.81)
	end
	local count=s.ammo or 0
	-- HUD snapshots may undercount recent shots. Suppress duplicate local shots
	-- while allowing a rejected prediction to recover on the next quiet frame.
	if count>lastAmmo or t-shotAt>.55 then
		expected=count
	elseif count<lastAmmo then
		expected=math.min(expected,count)
	end
	lastAmmo=count
	local charge=math.ceil(expected/config.capacity*5)
	if charge~=displayCharge then
		displayCharge=charge
		for i,c in rig.cells do
			c.Material=if i<=charge then Enum.Material.Neon else Enum.Material.Metal
			c.Color=if i<=charge then rig.color else rgb(37,43,40)
		end
	end
	if s.reloading then
		showKit(false)
		if not reloadAck and t-reloadAt>.56 then
			reloadAt,reloadStage=t-math.max(0,config.refill-(s.refillLeft or config.refill)),0
		end
		reloadAck=true
	elseif reloadAck or t-reloadAt>.56 then
		reloadAt=-100
		reloadAck=false
	end
	local reload=clamp((t-reloadAt)/config.refill,0,1)
	if reloadAt>0 then
		if reload>.38 and reloadStage==0 then
			reloadStage=1
			sound(thud,.53,2.17)
			wheel+=pi
		elseif reload>.79 and reloadStage==1 then
			reloadStage=2
			sound(thud,.42,1.27)
			sound(tone,.14,2.66,nil,.091)
		end
	end
	return reload
end

local function unapply()
	-- Undo only our own optical offset, before Roblox calculates this frame's
	-- look direction. Otherwise repeatedly kicking the camera causes aim drift.
	if sourceCam and sourceCam==workspace.CurrentCamera and appliedCam then
		local live=sourceCam.CFrame
		if live.LookVector:Dot(appliedCam.LookVector)>.999999 and (live.Position-appliedCam.Position).Magnitude<.001 then
			sourceCam.CFrame=baseCam
		end
	end
	sourceCam=nil
end

local function draw(rawDt)
	effects:step(os.clock())
	local camera=workspace.CurrentCamera
	local hum=currentHumanoid()
	local s=state()
	local walkingView=hum and hum.Health>0 and camera~=nil and hum.SeatPart==nil
	local on=walkingView and active(s)
	cameraMode(on==true,camera,hum,walkingView and ctx.workshop and ctx.workshop())
	if not on then return end
	-- Story, survey, introduction and car cameras own their scriptable
	-- frames while blocked. Reclaim only live on-foot play after a handoff.
	if camera.CameraType==Enum.CameraType.Scriptable then
		camera.CameraSubject=hum
		camera.CameraType=Enum.CameraType.Custom
	end
	local t,dt=os.clock(),math.min(1/24,rawDt)
	prefs=(ctx.settings and ctx.settings()) or prefs
	local shakes=clamp(prefs.shake or 1,0,2)
	local reload=equipment(s,t)
	local busy=reloadAt>0 or selection.target~=nil
	local root=hum.RootPart
	local v=if root then root.AssemblyLinearVelocity else Vector3.zero
	local speed=V(v.X,0,v.Z).Magnitude
	local walking=hum.MoveDirection.Magnitude>.02
	local running=sprintKey and not shoulder and not crouchKey and not fatigued and not busy and walking and t-shotAt>.24
	local agi=math.clamp(s.agility or 3,0,10)
	if running then
		stamina=math.max(0,stamina-dt*(18-.78*agi))
		if stamina<=0 then fatigued=true; running=false end
	else
		stamina=math.min(100,stamina+dt*(12+.6*agi))
		if stamina>23 then fatigued=false end
	end
	setMovement(running,crouchKey)
	ads=approach(ads,if shoulder and not busy then 1 else 0,18,dt)
	dash=approach(dash,if running then 1 else 0,13,dt)
	duck=approach(duck,if crouch then 1 else 0,15,dt)
	hum.CameraOffset=V(0,-.94*duck,0)
	local grounded=hum.FloorMaterial~=Enum.Material.Air
	effort=approach(effort,if grounded then clamp(speed/15,0,1.39) else 0,11,dt)
	if grounded and oldFall< -13 then
		floorShock=clamp(-oldFall/63,0,1)
	end
	oldFall=v.Y
	cycle=(cycle+dt*math.min(15,speed*.67))%(pi*2)
	local look=Input:GetMouseDelta()
	aimDrift=aimDrift:Lerp(Vector2.new(clamp(look.X,-40,40),clamp(look.Y,-30,30))*.0018,1-math.exp(-13*dt))
	shove*=math.exp(-15*dt)
	bounce*=math.exp(-13*dt)
	roll*=math.exp(-12*dt)
	floorShock*=math.exp(-11*dt)
	local step=sin(cycle)*effort*shakes*(1-.79*ads)
	local lift=cos(cycle*2)*effort*shakes*(1-.79*ads)
	local fov=clamp(prefs.fov or 76,55,105)
	camera.FieldOfView=approach(camera.FieldOfView,fov*(1-.265*ads)+dash*6,16,dt)
	Input.MouseDeltaSensitivity=clamp(initialSensitivity*(prefs.sensitivity or 1)*(1-.34*ads),.04,4)
	baseCam=camera.CFrame
	sourceCam=camera
	appliedCam=baseCam*CF(0,.009*lift-.064*floorShock*shakes,0)
		*A((bounce*.022-.015*floorShock)*shakes,0,-.003*step+roll*shakes)
	camera.CFrame=appliedCam

	if t>wallRequest then
		wallRequest=t+.073
		local hit=query(camera,3.7)
		wall=if hit then clamp(1-(hit.Distance-1.1)/2.2,0,1) else 0
	end
	local handling=1-.93*ads
	local swap=math.max(0,1-(t-swapAt)*4.05)^2
	local turn=math.max(0,sin(reload*pi))^1.5
	local breath=sin(t*2.2)*.008*handling
	local swayX=aimDrift.X*handling
	local swayY=aimDrift.Y*handling
	local approachWall=wall*(1-ads)
	local x=.502*(1-ads)+.039*step-swayX+.14*turn+.044*dash
	local y=-.439+(.439-rig.height-.085)*ads+.028*lift+breath+swayY-.09*floorShock
		-.15*turn-.103*dash-.40*swap-.062*approachWall
	local z=-config.reach-.11*ads+.075*shove+.045*turn+.16*approachWall
	local swing=A(.079*shove-.218*swap+.42*turn+.025*lift-.20*approachWall,
		swayX*.92+.024*(1-ads)+.48*dash-.43*turn,.046*step-.48*dash+.64*turn-.27*swap)
	local pose=appliedCam*CF(x,y,z)*swing
	if inspect.Value>.001 then
		-- Preserve framing at narrow FOVs and on portrait screens.
		local aspect=camera.ViewportSize.X/math.max(1,camera.ViewportSize.Y)
		local distance=(.97+rig.length*.35)/math.max(.23,math.min(1.25,aspect)*math.tan(math.rad(camera.FieldOfView*.5)))
		local showcase=appliedCam*CF((rig.length-.39)*.46,-.11,-distance)
			*A(.05+.055*sin(t*1.21),1.31+.175*sin(t*1.13),.16+.17*cos(t*1.05))
		pose=pose:Lerp(showcase,inspect.Value)
	end
	rig.core:PivotTo(pose)
	rig.right:PivotTo(pose*CF(0,-.035*shove,.018*shove))
	rig.left:PivotTo(pose*CF(-.083*turn,-.175*turn+.018*step,.26*turn)*A(-.26*turn,.19*turn,0))
	wheel=approach(wheel,0,10,dt)
	rig.spin:PivotTo(pose*rig.wheel*A(0,0,wheel))
	if rig.folder.Parent~=camera then rig.folder.Parent=camera end
	if inspect.Value<=.08 and t>=nextShot and (t<buffered or (trigger and config.auto)) and not busy and t-swapAt>.125 then
		fire(camera,t)
	end
	rig.light.Brightness=math.max(0,1-(t-shotAt)/.086)*2.84
	updateOverlay(s,t,dt)
end

function FPS.stop()
	if not ctx then return end
	unapply()
	cameraMode(false,workspace.CurrentCamera,currentHumanoid())
	Run:UnbindFromRenderStep("DrylineFPS")
	Run:UnbindFromRenderStep("DrylineReset")
	lifecycle:Destroy()
	if rig then rig.folder:Destroy() end
	if parked then parked.folder:Destroy() parked=nil end
	Relics.clear()
	clearButtons()
	slot,armor,rig,ctx,hud,lifecycle,effects=0,false,nil,nil,nil,nil,nil
end
function FPS.start(context)
	if ctx then return end
	ctx=context
	lifecycle=Janitor.new()
	effects=lifecycle:Add(EffectPool.new(128,12),"Destroy")
	hud=overlay()
	lifecycle:Add(hud.gui,"Destroy")
	lifecycle:Add(Input.InputBegan:Connect(controls))
	lifecycle:Add(Input.InputEnded:Connect(release))
	lifecycle:Add(Input.WindowFocusReleased:Connect(clearButtons))
	lifecycle:Add(Input.TextBoxFocused:Connect(clearButtons))
	lifecycle:Add(game:GetService("GuiService").MenuOpened:Connect(clearButtons))
	lifecycle:Add(player.CharacterAdded:Connect(function()
		clearButtons()
		stamina,fatigued=100,false
		reloadAt,reloadAck=-100,false
	end))
	if context.owner then lifecycle:Add(context.owner.Destroying:Connect(FPS.stop)) end
	Run:BindToRenderStep("DrylineReset",Enum.RenderPriority.Camera.Value-1,unapply)
	Run:BindToRenderStep("DrylineFPS",Enum.RenderPriority.Camera.Value+2,draw)
end
function FPS.stamina() return math.floor(stamina+.5) end
function FPS.aiming() return ads>.5 end
return FPS
