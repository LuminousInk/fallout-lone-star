--!nonstrict
-- Entry, dispatcher, field instruments and transport. The server decides when
-- registration is complete and broadcasts all progression to the crew.
local Players=game:GetService("Players")
local pl=Players.LocalPlayer
local User=game:GetService("UserInputService")
local Input=game:GetService("ContextActionService")
local Prompts=game:GetService("ProximityPromptService")
local Run=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local Core=game:GetService("StarterGui")
local shared=RS:WaitForChild("Shared")
local C=require(shared:WaitForChild("Catalog"))
local Road=require(shared:WaitForChild("Road"))
local Rules=require(shared:WaitForChild("Rules"))
local W=C.copy
local Stream=require(shared:WaitForChild("StateStream"))
local stream,requestAt={},0
local dispatch=RS:WaitForChild("Dispatch")
local FPS=require(script.Parent:WaitForChild("FPS"))
local Placement=require(script.Parent:WaitForChild("Placement"))
local Desk=require(script.Parent:WaitForChild("Desk"))
local StoryUI=require(script.Parent:WaitForChild("StoryUI"))
local StationFX=require(script.Parent:WaitForChild("StationFX"))
local YM=require(script.Parent:WaitForChild("Yardmaster"))
local V,U,rgb=Vector3.new,UDim2.new,Color3.fromRGB
local ink,paper,orange,sea,rust=rgb(15,22,20),rgb(255,236,195),rgb(242,174,85),rgb(169,239,159),rgb(248,109,66)
local center,right=Enum.TextXAlignment.Center,Enum.TextXAlignment.Right
local code,bold,big=Enum.Font.Code,Enum.Font.GothamBold,Enum.Font.GothamBlack
local gui=Instance.new("ScreenGui")
gui.Name="Roundhouse"
gui.IgnoreGuiInset=true
gui.ResetOnSpawn=false
gui.DisplayOrder=7
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
gui.Parent=pl:WaitForChild("PlayerGui")
local function coreGui(id,enabled)
	pcall(function() Core:SetCoreGuiEnabled(id,enabled) end)
end
for _,k in {Enum.CoreGuiType.Chat,Enum.CoreGuiType.Health,Enum.CoreGuiType.Backpack,Enum.CoreGuiType.PlayerList} do coreGui(k,false) end

local rect=YM.rect
local function text(parent,x,y,w,h,value,n,color,font,align)
	local t=Instance.new("TextLabel")
	t.TextColor3=color or paper
	t.Font=font or code
	t.TextSize=n
	t.BackgroundTransparency=1
	t.Text=value
	t.TextXAlignment=align or Enum.TextXAlignment.Left
	t.Position=U(0,x,0,y)
	t.Size=U(0,w,0,h)
	t.TextStrokeTransparency=.56
	t.TextStrokeColor3=ink
	t.Parent=parent
	return t
end
local function fade(f,angle,range)
	local grad=Instance.new("UIGradient")
	local keys={}
	for _,pair in range do table.insert(keys,NumberSequenceKeypoint.new(pair[1],pair[2])) end
	grad.Transparency=NumberSequence.new(keys)
	grad.Rotation=angle
	grad.Parent=f
end
local function dock(parent,name,x,y,ax,ay,w,h)
	local f=rect(parent,0,0,w,h,ink,1)
	f.Name=name
	f.AnchorPoint=Vector2.new(x,y)
	f.Position=U(x,ax,y,ay)
	local scale=Instance.new("UIScale")
	scale.Parent=f
	local function resize()
		scale.Scale=math.clamp(math.min(gui.AbsoluteSize.X/1190,gui.AbsoluteSize.Y/685),.32,1.86)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	resize()
	return f
end
local function send(action,data) dispatch:FireServer(action,data or {}) end
local state,desk,story,car,tracking
local settings={fov=76,sensitivity=1,shake=1,volume=.8}
local intro=true
local queue={}
local recapDue,seenWin=false,false
local function pos()
	local character=pl.Character
	local root=character and character:FindFirstChild("HumanoidRootPart")
	return if root then root.Position else Vector3.zero
end
local function current() return state end
local function track(id)
	if type(id)=="table" then id=id.id or id.index end
	if id==0 or id==nil then tracking=nil
	elseif (id==99 and state and Rules.callMarker(state.town,W))
		or (id==100 and state and state.discovery)
		or (C.factions[id-200] and state and Rules.allied(state.town,id-200)) or C.locations[id] or C.factions[id-100] or Road.slots[-id] then tracking=id end
end
local function talking() return story and story.active() end
local function close()
	if desk then desk.close() end
	Placement.finish()
end
local function blocked()
	return intro or not state or state.down or car or Placement.active() or (desk and desk.page~=nil) or talking()
end
local function home()
	local t=state and state.town
	return if t and t.name and t.name~="" then t.name else C.locations[1].name
end

-- The field view keeps vitals, ammunition, the immediate order, and one way
-- back into the dispatcher. The rest of the ledger lives on its glass.
local ui=rect(gui,0,0,0,0,ink,1)
ui.Size=UDim2.fromScale(1,1)
ui.Name="FieldHUD"
local top=dock(ui,"Watch",.5,0,0,14,630,71)
fade(rect(top,0,0,630,57,ink,.28),0,{{0,1},{.19,.18},{.5,.04},{.81,.18},{1,1}})
local phase=text(top,3,1,624,22,"",17,paper,code,center)
local order=text(top,4,22,622,32,"",15,sea,code,center)
order.TextWrapped=true
order.TextStrokeTransparency=.22
order.TextTruncate=Enum.TextTruncate.None
local watch=rect(top,225,55,180,2,ink,.41)
local timeBar=rect(watch,0,0,180,2,orange,.13)
local strip=rect(top,26,60,578,27,ink,.23)
strip.Name="Phantom" strip.Visible=false
local radarHeading=text(strip,7,0,177,27,"",15,sea,code,center)
local columns={}
for i=1,5 do
	local lamp=text(strip,184+(i-1)*78,2,74,23,"",16,paper,code,center)
	lamp.Name="Lane"..i
	columns[i]=lamp
end
local function scope(scan)
	strip.Visible=scan~=nil
	if not scan then return end
	radarHeading.Text=("%s   %03d°"):format(W.RadarLabel,scan.degrees)
	for i,n in scan.counts do
		local cell=columns[i]
		cell.Text=("%s %02d"):format(Rules.lanes[i],n)
		cell.BackgroundColor3=orange
		cell.BackgroundTransparency=if i==scan.first then 0 else 1
		cell.TextStrokeTransparency=if i==scan.first then 1 else .64
		cell.TextColor3=if i==scan.first then ink elseif n>0 then paper else rgb(138,142,129)
	end
end
local vitals=dock(ui,"VitalSigns",0,1,22,-24,252,60)
fade(rect(vitals,-22,-6,288,74,ink,.37),0,{{0,.2},{.4,.29},{1,1}})
local health=text(vitals,0,2,124,27,"",20,paper,code)
local meds=text(vitals,127,3,91,24,"",16,sea,code,right)
local healthbar=rect(rect(vitals,0,33,218,5,ink,.18),0,0,218,5,sea)
local stamina=rect(rect(vitals,0,43,218,2,ink,.15),0,0,218,2,orange)
local gear=dock(ui,"Equipment",1,1,-21,-24,209,60)
fade(rect(gear,-55,-6,288,74,ink,.37),0,{{0,1},{.6,.29},{1,.2}})
local ammo=text(gear,0,-1,205,31,"",25,paper,bold,right)
local gun=text(gear,0,31,204,22,"",15,orange,code,right)
local saveWarning=dock(gui,"SaveWarning",1,1,-12,-5,235,23)
saveWarning.ZIndex=13
saveWarning.Visible=false
rect(saveWarning,0,0,235,23,ink,.08,3)
text(saveWarning,0,0,235,23,"!  PROGRESS WILL NOT SAVE",15,orange,code,center)
local tab=dock(ui,"Dispatcher",.5,1,0,-24,198,33)
local tabKey=rect(tab,0,2,52,28,ink,.18,5)
YM.rim(tabKey,paper,1,.28)
text(tabKey,0,0,52,27,"TAB",16,paper,bold,center)
text(tab,63,0,134,32,"YARDMASTER",17,paper,code)
local radio=dock(gui,"Bullhorn",.5,1,0,-17,654,64)
radio.ZIndex=9
radio.Visible=false
fade(rect(radio,0,0,654,64,ink,.16),0,{{0,1},{.08,0},{.92,0},{1,1}})
local speaker=text(radio,37,1,580,20,"",16,orange,code,center)
local caption=text(radio,37,22,580,39,"",17,paper,code,center)
caption.TextWrapped=true
local radioUntil=0
local radioQueue={}
local function silence()
	table.clear(radioQueue)
	radioUntil=0
	radio.Visible=false
end
local function air(now)
 if radioUntil>now or #radioQueue==0 then return end
 local message=table.remove(radioQueue,1)
 speaker.Text=string.upper(message.speaker)
 caption.Text=message.text
 radioUntil=now+math.clamp((utf8.len(message.text) or #message.text)*.057+1.2,2.25,6.4)
end
local waypoint=rect(gui,0,0,145,24,ink,.17)
waypoint.Name="FieldBearing"
waypoint.Visible=false
waypoint.AnchorPoint=Vector2.new(.5,.5)
local pointText=text(waypoint,4,0,137,24,"",13,orange,code,center)
pointText.TextTruncate=Enum.TextTruncate.AtEnd
local carbox=dock(gui,"MotorPool",.5,1,0,-27,686,60)
fade(rect(carbox,0,0,686,60,ink,.15),0,{{0,1},{.14,0},{.86,0},{1,1}})
local carInfo=text(carbox,0,3,686,27,"",19,orange,code,center)
local carGuide=text(carbox,0,31,686,23,"",15,paper,code,center)
carbox.Visible=false

-- Live rail-yard panorama with a typeset railway broadside.
local titleScreen=rect(gui,0,0,0,0,ink,1)
titleScreen.Size=UDim2.fromScale(1,1)
titleScreen.Name="Title"
local veil=rect(titleScreen,0,0,0,0,rgb(9,16,15),0)
veil.Size=UDim2.fromScale(1,1)
fade(veil,0,{{0,.035},{.22,.17},{.46,.73},{.67,.975},{1,1}})
local lower=rect(titleScreen,0,0,0,0,rgb(20,15,10),0)
lower.Size=UDim2.fromScale(1,1)
fade(lower,90,{{0,.69},{.24,1},{.73,.97},{1,.47}})
local board=dock(titleScreen,"Broadside",0,.5,0,0,513,421)
board.Position=U(.06,0,.505,0)
local railGold=rgb(238,182,100)
local emboss=rgb(91,47,23)
text(board,-2,0,408,32,"B R A Z O S   S C O R C H   /   T E X A S",16,paper,code)
rect(board,0,42,150,2,railGold)
rect(board,0,47,150,1,railGold,.31)
text(board,151,24,60,42,"★",29,railGold,big,center)
rect(board,212,42,185,2,railGold)
rect(board,212,47,185,1,railGold,.31)
local function poster(x,y,w,h,content,n,color)
	text(board,x+2,y+5,w,h,content,n,emboss,big)
	local title=text(board,x,y,w,h,content,n,color,big)
	title.TextStrokeTransparency=.75
	local shade=Instance.new("UIGradient")
	shade.Rotation=87
	shade.Color=ColorSequence.new(Color3.new(1,1,1),rgb(220,199,166))
	shade.Parent=title
	return title
end
poster(-2,70,462,60,"F A L L O U T",46,paper)
poster(-5,117,526,102,"LONE STAR",82,rgb(255,180,81))
rect(board,0,227,397,1,railGold,.2)
text(board,0,245,475,28,W.OpeningTop,23,paper,bold)
text(board,0,274,481,25,W.OpeningBottom,18,paper,Enum.Font.GothamMedium)
local start=Instance.new("TextButton")
start.Name="Deploy"
start.Modal=true
start.Text="TUNING SIGNAL…"
start.Position=U(0,0,0,327)
start.Size=U(0,292,0,57)
start.BackgroundColor3=railGold
start.Font=big
start.TextSize=18
start.TextColor3=ink
start.BorderSizePixel=0
start.Parent=board
YM.rim(start,emboss,2,.21)
text(board,0,395,416,25,"1–4 PLAYERS     /     CO-OP SURVIVAL",14,paper,code)
local notice=dock(gui,"Notice",.5,0,0,90,570,40)
notice.Visible=false
notice.ZIndex=12
local message=text(notice,0,0,570,40,"",17,paper,code,center)
message.BackgroundColor3=ink
message.BackgroundTransparency=.08
message.TextWrapped=true
local untilTime=0
local function notify(value)
	message.Text=tostring(value)
	untilTime=os.clock()+3.25
	notice.Visible=true
end
local function signOn()
	if not intro or not state or desk.page then return end
	if (state.p.class or 0)>0 then send("Deploy",{}) else desk.open("Register") end
end
start.Activated:Connect(signOn)

local function deployAck()
	if not intro then return end
	intro=false
	close()
	titleScreen.Visible=false
	local camera=workspace.CurrentCamera
	camera.CameraType=Enum.CameraType.Custom
	local point=pos()+V(0,2,0)
	camera.CFrame=CFrame.lookAt(point,point+V(0,.04,-1))
end
desk=Desk.new(gui,{
	send=send,state=current,pos=pos,waypoint=track,tracked=function() return tracking end,close=close,
	notify=notify,settings=settings,
})
story=StoryUI.new(gui,{send=send,notify=notify,state=current,track=track})
local function toggle(page)
	if not state or intro or car or state.down or Placement.active() or talking() then return end
	if desk.page==page then close() else desk.open(page) desk.refresh(state) end
end
Placement.start({state=current,send=send,notify=notify,close=close})
FPS.start({owner=script,state=current,send=send,blocked=blocked,workshop=Placement.active,settings=function() return settings end})
local function workshop()
	if not state or intro or state.down or state.town.won or talking() or car or Placement.active() then return end
	close()
	Placement.begin()
end
if User.TouchEnabled then
	local build=Instance.new("TextButton")
	build.Name="Workshop"
	build.AnchorPoint=Vector2.new(1,.5)
	build.Position=UDim2.new(1,-16,.36,0)
	build.Size=UDim2.fromOffset(88,44)
	build.Text=W.WorkshopOpen
	build.BackgroundColor3=ink
	build.BackgroundTransparency=.16
	build.TextColor3=orange
	build.TextSize=16
	build.Font=bold
	build.Parent=ui
	build.Activated:Connect(workshop)
end
local pages={N="Folio",M="Map",V="Trade",K="Skills",T="Town",P="Pacts",J="Crew",L="Fieldbook"}
Input:BindActionAtPriority("YardmasterToggle",function(_,phaseKey)
	if User:GetFocusedTextBox() or Placement.active() then return Enum.ContextActionResult.Pass end
	if phaseKey==Enum.UserInputState.Begin and not intro and not talking() then
		if desk.page then close() else toggle("Map") end
	end
	return Enum.ContextActionResult.Sink
end,false,Enum.ContextActionPriority.High.Value+12,Enum.KeyCode.Tab)
User.InputBegan:Connect(function(input,processed)
	if User:GetFocusedTextBox() or talking() then return end
	local k=input.KeyCode.Name
	if processed then return end
	if desk.page and desk.key(k) then return end
	if intro then
		if k=="Return" or k=="Space" then signOn() end
		return
	end
	if car then
		if k=="F" then send("Drive",{leave=true}) end
		return
	end
	if Placement.active() then return end
	if k=="B" or k=="DPadUp" then workshop() return end
	if k=="Q" then close() return end
	if pages[k] then toggle(pages[k]) return end
	if blocked() then return end
	if k=="G" then send("Ready") elseif k=="H" then send("Med") end
end)

local function repaint(s)
	local p,t=s.p,s.town
	if t.phase~=3 and (radioUntil>0 or #radioQueue>0) then silence() end
	saveWarning.Visible=s.saveLocked==true and not Run:IsStudio()
	local raid=t.phase==3
	scope(if s.down then nil else s.radar)
	local phaseLabel=if raid then ("SIEGE    %d HOSTILES    YARD %d%%"):format(s.arrival,math.ceil(100*t.core/t.maxCore))
		elseif s.ready or s.votes>0 then ("READY  %d/%d"):format(s.votes,s.electorate or s.players)
		else string.upper(C.phases[t.phase])
	local attempt=if t.attempt>1 then ("    /    TRY %d"):format(t.attempt) else ""
	phase.Text=("DAY %02d%s    /    %s"):format(t.day,attempt,phaseLabel)
	if not raid and not t.won then phase.Text..=("    /    %d:%02d"):format(math.floor(s.clock/60),s.clock%60) end
	timeBar.Visible=not raid and not t.won
	phase.TextColor3=if raid then orange else paper
	timeBar.Size=U(math.clamp(s.clock/C.seconds[t.phase],0,1),0,1,0)
	health.Text=("+ %d / %d"):format(s.hp,s.maxHp)
	healthbar.Size=U(math.clamp(s.hp/s.maxHp,0,1),0,1,0)
	healthbar.BackgroundColor3=if s.hp<40 then rust else sea
	meds.Text=if p.armor then "ATLAS "..t.frameTier else p.meds.." KITS"
	ammo.Text=("%02d  /  %03d"):format(s.ammo,s.reserve)
	gun.Text=if s.reloading then "RELOADING" elseif s.ammo==0 then (if s.reserve>0 then "R  RELOAD" else "OUT OF AMMO") else string.upper(C.weapons[s.weapon].name)
	order.TextColor3=if s.down then rust elseif raid then paper else sea
	if s.down then
		order.Text="DOWN   /   "..s.down.." s    Wait for a teammate or return to the yard."
	elseif tracking==99 and t.phase~=3 and not t.won then
		order.Text=if t.call==0 then W.RunFirst else W.RunSecond
	elseif s.objective and (not tracking or t.phase~=1 or t.won) then
		order.Text=string.upper(s.objective.title or "").."   /   "..(s.objective.detail or "")
	elseif raid or not tracking then
		order.Text=C.locations[1].detail
	elseif tracking>200 then
		local contact=C.factions[tracking-200]
		order.Text=string.upper(contact.station).."   /   "..contact.name
	elseif tracking==100 and s.discovery then
		order.Text=s.discovery.title.."   /   "..s.discovery.detail
	elseif tracking<0 then
		order.Text=W["MotorPin"..Road.slots[-tracking].name]
	else
		local contact=C.factions[tracking-100]
		order.Text=if contact then contact.leader.."   /   "..C.locations[contact.target].name else C.locations[tracking].detail
	end
	if s.down then
		if desk.page or Placement.active() then close() end
		if talking() then story.close() end
	end
	if s.car and not car then close() end
	if car and not s.car then workspace.CurrentCamera.CameraType=Enum.CameraType.Custom end
	car=s.car
	if car then
		if tracking and tracking<0 and Road.slots[-tracking].name==car.name then tracking=nil end
		local load=if car.name=="Truck" then ("   /   %s %d/%d"):format(W.MotorLoad,car.cargo,car.capacity) else ""
		carInfo.Text=("%s   /   FUEL %d%%   /   BODY %d%%"):format(string.upper(car.name),car.fuel,car.condition)..load
		carGuide.Text=if car.driver then W.MotorDriver else W.MotorGuest
	end
	if t.won and not seenWin then
		table.clear(queue)
		table.clear(radioQueue)
		if not intro then story.close() close() end
		recapDue=true
	end
	if not t.won then recapDue=false end
	seenWin=t.won==true
	desk.refresh(s)
end

local function pactEffect(data)
 local point=Instance.new("Attachment")
 point.Position=data.at
 point.Parent=workspace.Terrain
 local sparks=Instance.new("ParticleEmitter")
 sparks.Enabled=false
 sparks.Texture=if data.healing then "rbxasset://textures/particles/sparkles_main.dds" else "rbxasset://textures/particles/fire_main.dds"
 sparks.Color=if data.healing then ColorSequence.new(Color3.fromRGB(135,250,190)) else ColorSequence.new(Color3.fromRGB(255,225,140),Color3.fromRGB(245,66,21))
 sparks.LightEmission=.78
 sparks.Lifetime=NumberRange.new(.4,.81)
 sparks.Speed=if data.healing then NumberRange.new(3,6) else NumberRange.new(7,17)
 sparks.SpreadAngle=Vector2.new(95,95)
 sparks.Rotation=NumberRange.new(-35,35)
 sparks.RotSpeed=NumberRange.new(-110,110)
 sparks.Acceleration=V(0,8,0)
 sparks.Drag=3
 sparks.Size=NumberSequence.new(if data.healing then .45 else 3.7,0)
 sparks.Parent=point
 sparks:Emit(if data.healing then 12 else 38)
 game:GetService("Debris"):AddItem(point,1)
end
dispatch.OnClientEvent:Connect(function(kind,data)
	if kind=="State" then
		local restored=state~=nil and data.seq==1 and data.full~=nil
		data=Stream.decode(stream,data)
		if not data then
			if os.clock()>=requestAt then requestAt=os.clock()+1 send("Sync") end
			return
		end
		-- A campaign import resets the stream even when both parties are
		-- deployed. Drop cues and interactions from the previous timeline.
		if restored then
			silence()
			table.clear(queue)
			story.close()
			close()
			desk.reset()
			tracking=nil
			recapDue,seenWin=false,false
		end
		if tracking and tracking>200 and (data.town.won or not Rules.allied(data.town,tracking-200)) then tracking=nil end
		if tracking==99 and (data.town.call==2 or data.town.won or (state and state.town.day~=data.town.day)) then tracking=nil end
		if tracking==100 and (not data.discovery or (state and state.town.inspectDay==0 and data.town.inspectDay>0)) then tracking=nil end
		if tracking==5 and state and not state.town.claimed[5] and data.town.claimed[5] then tracking=nil end
		state=data
		if intro and state.deployed==true then deployAck() end
		if not intro and state.deployed==false then
			-- Studio imports start a fresh session for each connected crew member.
			intro=true
			seenWin=false
			tracking=nil
			table.clear(queue)
			story.close()
			close()
		end
		if intro then start.Text=if (data.p.class or 0)>0 then "RESUME   /   ENTER" else "BEGIN   /   ENTER" end
		repaint(data)
	elseif kind=="PactEffect" then pactEffect(data)
	elseif kind=="Notice" then notify(data)
	elseif kind=="Channel" then desk.tune(data) toggle("Pacts")
	elseif kind=="Menu" then toggle(data)
	elseif kind=="SaveCode" then desk.code(data)
	elseif kind=="Track" then track(data)
	elseif kind=="Folio" then
		if data.open and (intro or car or talking() or state.down or Placement.active()) then data.open=nil end
		desk.papers(data)
	elseif kind=="Dialogue" then table.insert(queue,data)
	elseif kind=="Bullhorn" then
		if #radioQueue<8 then table.insert(radioQueue,data) end
	else FPS.effect(kind,data) end
end)
local function held(key)
	return if User:IsKeyDown(Enum.KeyCode[key]) then 1 else 0
end
-- The avatar may still face the door after boarding. Follow the replicated
-- chassis for both seats so a passenger and driver see the same road.
local follow,vehicle
local sight=RaycastParams.new()
sight.FilterType=Enum.RaycastFilterType.Include
sight.RespectCanCollide=true
local function chase(cam,dt)
	local row=if car.name=="Truck" then Road.slots[2] else Road.slots[1]
	local model=Road.model(workspace:FindFirstChild("Interactives"),row)
	if not model then return end
	local cf=model.PrimaryPart.CFrame
	if model~=vehicle then
		vehicle=model
		follow=cf
		sight.FilterDescendantsInstances={workspace:FindFirstChild("Frontier"),workspace:FindFirstChild("Construction")}
	else
		follow=follow:Lerp(cf,1-math.exp(-16*dt))
	end
	local pivot=follow.Position+V(0,row.roof+1.3,0)
	local arm=-follow.LookVector*(row.rear+17)+V(0,if car.name=="Truck" then 8 else 6,0)
	local hit=workspace:Spherecast(pivot,.68,arm,sight)
	if hit then arm=arm.Unit*math.max(.05,hit.Distance-.18) end
	local focus=follow.Position+follow.LookVector*10+V(0,1.7,0)
	cam.CameraType=Enum.CameraType.Scriptable
	cam.FieldOfView=64
	cam.Focus=CFrame.new(focus)
	cam.CFrame=CFrame.lookAt(pivot+arm,focus)
end
local driven,priorChat=0,false
-- Route foot travelers along the turntable bridge. A straight bearing
-- from the service desk to either pad would lead into the flooded pit.
local function guidance(obj,here)
	local key=obj and obj.guide
	if not key then return nil end
	if key=="Home" then return 1 end
	if key=="Perdido" then return 5 end
	if not obj.x then return nil end
	local x,z=obj.x,obj.z
	local near=if key=="Ticket" then 6 elseif key=="Well pad" or key=="Exchange" then 5 else 9
	-- From the bridge, follow the inner apron around the pit. A straight
	-- bearing would lead into the water or the side of a parked coach.
	if key=="Site" and here.X> -50 and (here.Z<=-84 or (here.X< -12 and here.Z< -56)) then
		local function turn(a,b)
			return 0,{x=a,z=b,y=5,name=obj.name,near=2}
		end
		if here.X> -12 then return turn(-16,-93) end
		if here.X> -26 then return turn(-30,-85) end
		if here.X> -40 then return turn(-44,-71) end
		if here.Z< -57 then return turn(-51,-53) end
	end
	if math.abs(here.X)<47 then
		local function span(exit)
			return 0,{x=0,y=5,z=exit,name="Bridge",near=3}
		end
		if (z<-89 or key=="Site") and here.Z>-84 then
			if here.Z>0 and (here.Z>10 or math.abs(here.X)>6) then return span(3) end
			if here.Z>-6 or math.abs(here.X)<9 then return span(-88) end
		elseif z>=0 and here.Z<0 then
			if here.Z< -87 and (here.Z< -95 or math.abs(here.X)>6) then return span(-91) end
			if here.Z< -82 or math.abs(here.X)<9 then return span(4) end
		end
	end
	return 0,{x=x,z=z,y=5.5,name=obj.name or key,near=near}
end
local function stationGuide(f,here)
	-- Start on the bridge, then walk the apron on the inner face of
	-- the piers. The longest straight segment stays outside the rim.
	local function via(x,z,name,near)
		return 0,{x=x,z=z,name=name,y=5,near=near}
	end
	if math.abs(here.X)<46 and here.Z> -85 and (here.Z> -49 or math.abs(here.X)<10) then
		if here.Z>0 and (here.Z>10 or math.abs(here.X)>6) then return via(0,3,"Bridge",3) end
		return via(0,-92,"Bridge",3)
	end
	local angle=math.deg(math.atan2(here.X,-44-here.Z))
	local gap=(f.pier-angle+180)%360-180
	if math.abs(gap)>24 and math.abs(angle)<116 then
		local heading=math.rad(angle+math.sign(gap)*21)
		return via(51.45*math.sin(heading),-44-51.45*math.cos(heading),f.station,2)
	end
	return via(f.sx,f.sz,f.station,6)
end
local function step(dt)
	local cam=workspace.CurrentCamera
	if not cam then return end
	local now=os.clock()
	StationFX.step(cam,settings,now)
	if not intro and state and not state.down and not car and not talking() then
		if #queue>0 then
			close()
			story.show(table.remove(queue,1))
		elseif recapDue and not Placement.active() then
			recapDue=false
			desk.open("Decisions")
		end
	end
	local raised=desk.page~=nil
	local reading=talking()
	local transitioning=intro or raised or reading or Placement.active()
	ui.Visible=not transitioning and not car
	waypoint.Visible=false
	titleScreen.Visible=intro and not raised and not reading
	if not transitioning then air(now) end
	radio.Visible=not transitioning and now<radioUntil
	tab.Visible=not radio.Visible
	carbox.Visible=car~=nil and not transitioning and not radio.Visible
	if now>untilTime then notice.Visible=false end
	local allowPrompts=not transitioning and not car and not (state and state.down)
	if Prompts.Enabled~=allowPrompts then Prompts.Enabled=allowPrompts end
	local allowChat=not transitioning and state and state.players>1
	if priorChat~=allowChat then
		priorChat=allowChat
		coreGui(Enum.CoreGuiType.Chat,allowChat==true)
	end
	if intro or raised or reading then
		User.MouseBehavior=Enum.MouseBehavior.Default
		User.MouseIconEnabled=true
		pl:Move(Vector3.zero,false)
	end
	if intro then
		cam.CameraType=Enum.CameraType.Scriptable
		cam.FieldOfView=54
		cam.CFrame=CFrame.lookAt(V(-19+math.sin(now*.068)*2.7,11.8+math.sin(now*.16)*.45,-45),V(-15,9,-107))
		cam.Focus=CFrame.new(0,12,-107)
		return
	end
	if not state then return end
	if car then
		chase(cam,dt)
		if now>=driven and car.driver then
			driven=now+.085
			send("Drive",{throttle=held("W")-held("S"),turn=held("D")-held("A")})
		end
		if transitioning then return end
	else
		vehicle=nil
		if reading then story.frame(cam) end
		if not ui.Visible then return end
		stamina.Size=U(FPS.stamina()*.01,0,1,0)
	end
	local id=if state.town.phase==1 or (tracking==99 and state.town.phase==2) or (tracking and tracking<0) then tracking else nil
	local loc
	if id and id>200 then id,loc=stationGuide(C.factions[id-200],pos())
	elseif id==99 then id,loc=guidance(Rules.callMarker(state.town,W),pos())
	elseif id==100 then id,loc=guidance(state.discovery,pos())
	elseif not id and not state.down then id,loc=guidance(state.objective,pos()) end
	if id and not loc then loc=C.locations[id] or C.factions[id-100] end
	if id and id<0 then
		local row=Road.slots[-id]
		local model=state.town[row.key] and Road.model(workspace:FindFirstChild("Interactives"),row)
		if model then
			local at=model.PrimaryPart.Position
			loc={x=at.X,z=at.Z,name=row.name}
		end
	end
	if loc then
		local point=V(loc.x,loc.y or 8,loc.z)
		local closeRange=loc.near or (if id>100 or id<0 then 10 else 22)
		local captionName=if id==1 then home() else loc.leader or loc.name
		-- The combat marker is on the surface. Once the entrance is clear,
		-- follow the ramp and the service lane to the unclaimed frame.
		if id==7 and not state.town.claimed[7] and state.progress[7]==0 then
			local here=pos()
			local below=here.Y<0 or (here.Z>323 and here.Z<345 and math.abs(here.X-40)<8)
			point=if not below then V(40,2,326) elseif here.Z<354 then V(40,-10,363) else V(40,-10,395)
			captionName="Atlas"
			closeRange=8
		end
		local d=(pos()-point).Magnitude
		local v,visible=cam:WorldToViewportPoint(point)
		if d>closeRange and cam.ViewportSize.X>185 and cam.ViewportSize.Y>225 then
			waypoint.Visible=true
			local x=math.clamp(v.X,78,cam.ViewportSize.X-78)
			if not visible and v.Z<0 then x=if v.X>cam.ViewportSize.X*.5 then 78 else cam.ViewportSize.X-78 end
			waypoint.Position=U(0,x,0,math.clamp(v.Y,if strip.Visible then math.min(cam.ViewportSize.Y-101,math.max(91,strip.AbsolutePosition.Y+strip.AbsoluteSize.Y+18)) else 91,cam.ViewportSize.Y-101))
			pointText.Text=("◆ %s  %d"):format(string.upper(string.sub(captionName,1,11)),d)
		end
	end
end
Run:BindToRenderStep("RoundhouseInterface",Enum.RenderPriority.Camera.Value+8,step)
send("Sync")
