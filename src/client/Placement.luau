-- Overhead survey view. Animation never changes the grid coordinates sent to
-- the server. Both sides validate the same integer footprints with Rules.legal.
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local Actions = game:GetService("ContextActionService")
local Run = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Rules = require(Shared:WaitForChild("Rules"))
local Catalog = require(Shared:WaitForChild("Catalog"))
local rows = Catalog.buildings
local player = Players.LocalPlayer
local Placement = {}
local V, CF, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local sin, cos, pi, clamp = math.sin, math.cos, math.pi, math.clamp
local ink, paper, amber = rgb(21,28,27),rgb(246,231,191),rgb(238,176,81)
local good, bad, sand = rgb(111,234,199),rgb(255,119,82),rgb(198,184,145)
local key = Enum.KeyCode
local ctx, active
local actionName="DrylineSurvey"

local function segment(parent,frame,size,color,transparency)
	local p=Instance.new("Part")
	p.Name="Guide"
	p.CFrame=frame
	p.Size=size
	p.Anchored=true
	p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=false,false,false,false
	p.Material=Enum.Material.Neon
	p.Color=color
	p.Transparency=transparency or 0
	p.Parent=parent
	return p
end

local function bounds(parent,radius,well)
	-- Mark the actual placement radius and the town's setbacks.
	local function border(x,z,w,d)
		for _,side in {-1,1} do
			segment(parent,CF(x+side*w/2,.19,z),V(.085,.065,d),amber,.42)
			segment(parent,CF(x,.19,z+side*d/2),V(w,.065,.085),amber,.42)
		end
	end
	parent:ClearAllChildren()
	border(0,36,12,12)
	for i=0,95 do
		segment(parent,A(0,i*pi/48,0)*CF(0,.6,-radius),V(radius*.058,.09,.168),sand,.16)
		segment(parent,CF(0,.68,-44)*A(0,i*pi/48,0)*CF(0,0,-46.5),V(2.91,.07,.105),amber,.45)
		segment(parent,CF(0,.65,12)*A(0,i*pi/48,0)*CF(0,0,-17),V(.95,.07,.105),amber,.55)
	end
	if well then
		for _,x in {-19,19} do
			border(x,3,6,6)
			segment(parent,CF(x,.54,3),V(6,.05,6),good,.36)
		end
	end
	local span=math.floor((radius-1)/10)*10
	for i=-span,span,10 do
		local d=math.sqrt(radius*radius-i*i)*2
		segment(parent,CF(i,.119,0),V(.045,.031,d),paper,.83)
		segment(parent,CF(0,.119,i),V(d,.031,.045),paper,.83)
	end
end

local function ghost(a)
	local frame=Instance.new("Model")
	frame.Name="Blueprint"
	local pivot=segment(frame,CF(),V(.05,.05,.05),ink,1)
	frame.PrimaryPart=pivot
	local w,d=a.row[2],a.row[3]
	local factory=RS:FindFirstChild("Structures")
	local ok,model=pcall(function()
		return factory and require(factory).create(a.id,CF(),1)
	end)
	if not ok or typeof(model)~="Instance" or not model:IsA("Model") then
		model=Instance.new("Model")
		segment(model,CF(0,2.25,0),V(w-.1,4.5,d-.1),good,.6)
	end
	model.Name="Survey model"
	for _,obj in model:GetDescendants() do
		if obj:IsA("BasePart") then
			obj.CanCollide,obj.CanTouch,obj.CanQuery,obj.CastShadow=false,false,false,false
			obj.Anchored=true
			obj.Material=Enum.Material.SmoothPlastic
			obj.Transparency=math.max(obj.Transparency,.53)
			obj.Color=obj.Color:Lerp(rgb(92,112,104),.59)
		elseif obj:IsA("Light") or obj:IsA("LayerCollector") or obj:IsA("ParticleEmitter") or obj:IsA("Smoke")
			or obj:IsA("Fire") or obj:IsA("Beam") or obj:IsA("ProximityPrompt") or obj:IsA("Trail") then
			obj.Enabled=false
		elseif obj:IsA("Sound") then obj:Stop()
		elseif obj:IsA("Decal") then obj.Transparency=1 end
	end
	model.Parent=frame
	local glow=Instance.new("Highlight")
	glow.Adornee=model
	glow.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
	glow.FillTransparency=.68
	glow.OutlineTransparency=.12
	glow.Parent=frame
	local guides={}
	local function mark(cf,size,alpha)
		table.insert(guides,segment(frame,cf,size,good,alpha))
	end
	mark(CF(0,.218,0),V(w,.035,d),.78)
	for _,i in {-1,1} do
		mark(CF(i*w/2,.25,0),V(.095,.10,d),.26)
		mark(CF(0,.25,i*d/2),V(w,.10,.095),.26)
		for _,j in {-1,1} do
			mark(CF(i*(w/2-.53),.32,j*d/2),V(1.18,.14,.185),.04)
			mark(CF(i*w/2,.32,j*(d/2-.43)),V(.185,.14,.94),.04)
		end
		-- The entrance is on local -Z. Keep the chevron at the doorway.
		mark(CF(i*.56,.28,-d/2-.86)*A(0,-i*.62,0),V(1.45,.084,.233),.08)
	end
	a.glow,a.guides,a.ghost=glow,guides,frame
end

local function label(parent,x,y,w,h,face,size,col,txt)
	local t=Instance.new("TextLabel")
	t.Position=UDim2.fromOffset(x,y)
	t.Size=UDim2.fromOffset(w,h)
	t.BackgroundTransparency=1
	t.Font=face
	t.TextSize=size
	t.TextColor3=col
	t.TextXAlignment=Enum.TextXAlignment.Left
	t.Text=txt
	t.Parent=parent
	return t
end

local function ui(a)
	local screen=Instance.new("ScreenGui")
	screen.Name="Dryline survey"
	screen.DisplayOrder=40
	screen.IgnoreGuiInset=true
	screen.ResetOnSpawn=false
	local block=Instance.new("TextButton")
	block.Text=""
	block.Name="Capture"
	block.Size=UDim2.fromScale(1,1)
	block.BackgroundTransparency=1
	block.Modal=true
	block.AutoButtonColor=false
	block.Parent=screen
	local panel=Instance.new("Frame")
	panel.Name="Survey strip"
	panel.BorderSizePixel=0
	panel.BackgroundColor3=ink
	panel.BackgroundTransparency=.04
	panel.Size=UDim2.fromOffset(610,107)
	panel.AnchorPoint=Vector2.new(.5,1)
	panel.Position=UDim2.new(.5,0,1,-21)
	panel.Active=true
	panel.Parent=screen
	local scale=Instance.new("UIScale")
	scale.Parent=panel
	local stripe=Instance.new("Frame")
	stripe.BorderSizePixel=0
	stripe.Size=UDim2.new(0,4,1,0)
	stripe.Parent=panel
	local name=label(panel,18,7,263,25,Enum.Font.GothamBold,18,paper,string.upper(a.row[1]))
	name.TextTruncate=Enum.TextTruncate.AtEnd
	local dims=label(panel,18,31,236,18,Enum.Font.Code,14,amber,"")
	local tally=label(panel,286,8,100,24,Enum.Font.Code,16,paper,"")
	local advice=label(panel,256,31,338,18,Enum.Font.GothamMedium,13,good,"")
	advice.TextXAlignment=Enum.TextXAlignment.Right
	tally.Size=UDim2.fromOffset(307,24)
	tally.TextXAlignment=Enum.TextXAlignment.Right
	a.now=label(panel,18,53,215,20,Enum.Font.Code,13,good,"")
	a.night=label(panel,240,53,354,20,Enum.Font.Code,13,good,"")
	a.now.TextTruncate=Enum.TextTruncate.AtEnd
	a.night.TextTruncate=Enum.TextTruncate.AtEnd
	a.night.TextXAlignment=Enum.TextXAlignment.Right
	label(panel,18,78,579,22,Enum.Font.Code,14,sand,"LMB Build    R Rotate    WASD Pan    Q/E Orbit    Wheel Zoom    X/RMB Exit")
	screen.Parent=player:WaitForChild("PlayerGui")
	a.screen,a.block,a.stripe,a.scale,a.dims,a.tally,a.advice=screen,block,stripe,scale,dims,tally,advice
end

local function legal(a,s,x,z)
	if not s or not s.town or not s.p then return false,"Waiting for station ledger",0 end
	local cost=if a.source then 0 else Rules.cost(s.p,a.row[4])
	local locked=Rules.unlock(s.town,a.id)
	if locked then return false,Catalog.copy[locked],cost end
	if not a.source and Rules.lotCount(s.buildings)>=90 then return false,"Settlement at capacity",cost end
	local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local radius=if a.source then Rules.towRadius(s.town) else Rules.radius(s.town)
	if not root or (root.Position.Magnitude>=math.max(90,radius+8) and not Rules.inDock(root.Position.X,root.Position.Z,0,0)) then return false,"Return to the roundhouse",cost end
	local valid,reason=Rules.legal(rows,s.buildings,a.id,x,z,a.r,radius,Catalog.copy.RadiusFail,s.cachePads,false,a.source and a.source.uid)
	if not valid then return false,reason,cost end
	local w,d=Rules.dim(a.row,a.r)
	for _,other in Players:GetPlayers() do
		local p=other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		if p and math.abs(p.Position.X-x)<w*.5+1 and math.abs(p.Position.Z-z)<d*.5+1 then
			return false,"Player inside footprint",cost
		end
	end
	if s.town.scrap<cost then return false,"Need "..(cost-s.town.scrap).." more scrap",cost end
	return true,"Ready to place",cost
end

local function clearLinks(a)
	for _,line in a.lines do line.Transparency=1 end
end

-- Draw the affected path above the yard. Reuse segments while the pointer
-- moves. A branch changes color if the extra load would leave it idle.
local function routes(a,s,proposal,x,z)
	local nodes={[0]=V(0,10,12),[proposal.uid]=V(x,10,z)}
	local used=0
	local function edge(p,q,color,size)
		local span=(p-q).Magnitude
		if span<.05 then return end
		used+=1
		local part=a.lines[used]
		if not part then
			part=segment(a.folder,CF(),V(.1,.1,.1),color,1)
			a.lines[used]=part
		end
		part.CFrame=CF((p+q)/2,q)
		part.Size=V(size,size,span)
		part.Color=color part.Transparency=.16
	end
	for _,b in s.buildings do nodes[b.uid]=V(b.x,10,b.z) end
	local now=proposal.now
	for _,b in s.buildings do
		local parent=now.links[b.uid]
		if parent and Rules.electric(rows,b.id) then
			local tint=if not now.active[b.uid] then amber elseif not proposal.night.active[b.uid] then sand else good
			edge(nodes[b.uid],nodes[parent],tint,if b.id==Rules.relay then .17 else .083)
		end
	end
	local parent=now.links[proposal.uid]
	local center=nodes[proposal.uid]
	if parent and Rules.electric(rows,a.id) then
		local tint=if now.reason then amber else paper
		edge(center,nodes[parent],tint,.22)
		edge(center,V(x,1,z),tint,.12)
	end
	if a.id==Rules.relay then
		local reach=Rules.reach(1)
		local color=if parent then good else amber
		local p=V(x+reach,.74,z)
		for i=1,64 do
			local angle=i*pi/32
			local q=V(x+reach*cos(angle),.74,z+reach*sin(angle))
			edge(p,q,color,.12)
			p=q
		end
	end
	for i=used+1,#a.lines do a.lines[i].Transparency=1 end
end
local function project(a,s,x,z,valid)
	if not valid then
		if a.prediction then clearLinks(a) end
		a.prediction=nil
		a.now.Text,a.night.Text="",""
		return
	end
	local old=a.prediction
	if old and old.town==s.town and old.grid==s.grid and old.lots==s.buildings and old.x==x and old.z==z then return old end
	local projection=Rules.forecast(s.town,s.buildings,rows,s.grid.tech or 0,a.id,x,z)
	routes(a,s,projection,x,z)
	local copy=Catalog.copy
	local function write(line,title,result)
		local hint=""
		if result.lost>0 then hint=" / "..result.lost.." "..copy.GridLost
		elseif result.reason and result.reason~=projection.now.reason then hint=" / "..copy[result.reason] end
		line.Text=("%s %d/%d MW%s"):format(title,result.load,result.power,hint)
		line.TextColor3=if result.reason or result.lost>0 then amber else good
	end
	write(a.now,copy.GridOffNow,projection.now)
	write(a.night,copy.GridForecast,projection.night)
	local now,night=projection.now,projection.night
	a.prediction={town=s.town,lots=s.buildings,grid=s.grid,x=x,z=z,
		warn=now.reason or night.reason or now.lost>0 or night.lost>0,
		hint=if now.reason=="GridLink" then copy.GridGuide elseif now.reason then copy[now.reason] else nil}
	return a.prediction
end

local function point(a,mouse)
	local ray=a.cam:ViewportPointToRay(mouse.X,mouse.Y)
	if ray.Direction.Y>-.001 then return end
	local ground=ray.Origin-ray.Direction*(ray.Origin.Y/ray.Direction.Y)
	local x,z=math.round(ground.X),math.round(ground.Z)
	if a.id==8 and (math.abs(x)-19)^2+(z-3)^2<=36 then
		x,z=if x<0 then -19 else 19,3
	end
	local s=ctx.state()
	local snap,free
	if s and Rules.edgePiece(a.id) then
		free=Input:IsKeyDown(key.LeftShift) or Input:IsKeyDown(key.RightShift)
		if not free then
			local except=a.source and a.source.uid
			local radius=if a.source then Rules.towRadius(s.town) else Rules.radius(s.town)
			x,z,snap=Rules.snap(rows,s.buildings,a.id,a.r,x,z,except,function(nx,nz)
				return Rules.legal(rows,s.buildings,a.id,nx,nz,a.r,radius,nil,s.cachePads,false,except)
			end)
		end
	end
	local valid,reason,cost=legal(a,s,x,z)
	if valid and (free or snap) then
		reason=if free then Catalog.copy.BuildFree else Catalog.copy.BuildSnap
	end
	local forecast=project(a,s,x,z,valid and not a.source)
	if forecast and forecast.hint then
		reason=forecast.hint
	elseif forecast and Rules.electric(rows,a.id) and not forecast.warn then
		reason=Catalog.copy.GridPowered
	end
	local color=if not valid then bad elseif forecast and forecast.warn then amber else good
	if color~=a.tint then
		a.tint=color
		a.glow.FillColor,a.glow.OutlineColor=color,color
		for _,g in a.guides do g.Color=color end
		a.stripe.BackgroundColor3=color
		a.advice.TextColor3=color
	end
	if a.x~=x or a.z~=z or a.previewR~=a.r then
		a.x,a.z,a.previewR=x,z,a.r
		a.ghost:PivotTo(CF(x,0,z)*A(0,a.r*pi/2,0))
		a.ghost.Parent=a.folder
		local w,d=Rules.dim(a.row,a.r)
		a.dims.Text=string.format("%d × %d    %03d°    X %+d   Z %+d",w,d,a.r*90,x,z)
	end
	local stock=s and s.town and s.town.scrap or 0
	a.tally.Text=string.format("%d SCRAP    /    %d IN STOCK",cost,stock)
	if #reason>39 then
		a.dims.Visible=false
		a.advice.Position=UDim2.fromOffset(18,31)
		a.advice.Size=UDim2.fromOffset(576,18)
	else
		a.dims.Visible=true
		a.advice.Position=UDim2.fromOffset(256,31)
		a.advice.Size=UDim2.fromOffset(338,18)
	end
	a.advice.Text=reason
	return valid,reason
end

local function place(a)
	if a~=active or os.clock()<a.delay then return end
	local ok,why=point(a,Input:GetMouseLocation())
	if not ok then
		if why then ctx.notify(why) end
		return
	end
	a.delay=os.clock()+.27
	if a.source then
		ctx.send("Tow",{uid=a.source.uid,rev=a.source.rev,x=a.x,z=a.z,r=a.r})
		a.submitted=true
		return
	end
	ctx.send("Build",{id=a.id,x=a.x,z=a.z,r=a.r})
end
local function control(_,phase,input)
	local a=active
	if not a or Input:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
	local code=input.KeyCode
	if phase==Enum.UserInputState.Begin then
		if code==key.R then a.r=(a.r+1)%4
		elseif code==key.X then ctx.close()
		elseif code==key.Q then a.targetYaw+=pi/4
		elseif code==key.E then a.targetYaw-=pi/4 end
	elseif input.UserInputType==Enum.UserInputType.MouseWheel and phase==Enum.UserInputState.Change then
		a.targetZoom=clamp(a.targetZoom-input.Position.Z*10,42,206)
	end
	return Enum.ContextActionResult.Sink
end
local function held(code)
	return if Input:IsKeyDown(code) then 1 else 0
end
local function view(dt)
	local a=active
	if not a then return end
	if a.cam~=workspace.CurrentCamera then
		ctx.close()
		return
	end
	dt=math.min(.05,dt)
	local k=1-math.exp(-12*dt)
	a.zoom+=(a.targetZoom-a.zoom)*k
	a.yaw+=(a.targetYaw-a.yaw)*k
	local turn=A(0,a.yaw,0)
	local state=ctx.state()
	local radius=if state and state.town then Rules.radius(state.town) else 25
	if a.source and state then
		if not Rules.container(state.buildings,a.source.uid,a.source.rev) then
			if not a.submitted then ctx.notify(Catalog.copy.CargoChanged) end
			ctx.close()
			return
		end
		radius=Rules.towRadius(state.town)
	end
	if a.radius~=radius then
		a.radius=radius
		bounds(a.boundary,radius,a.id==8)
	end
	local dir=V(held(key.D)-held(key.A),0,held(key.S)-held(key.W))
	if dir.Magnitude>0 and not Input:GetFocusedTextBox() then
		a.focus+=turn:VectorToWorldSpace(dir.Unit)*(math.min(85,a.zoom*.57)*dt)
		if a.focus.Magnitude>radius then a.focus=a.focus.Unit*radius end
	end
	a.cam.CameraType=Enum.CameraType.Scriptable
	a.cam.FieldOfView=54
	local lift=math.rad(60)+.18*clamp((a.zoom-42)/144,0,1)
	local offset=turn:VectorToWorldSpace(V(0,sin(lift),cos(lift)))*a.zoom
	a.cam.CFrame=CF(a.focus+offset,a.focus)
	a.cam.Focus=CF(a.focus)
	a.scale.Scale=math.min(1,(a.cam.ViewportSize.X-26)/610)
	player:Move(Vector3.zero,false)
	point(a,Input:GetMouseLocation())
end

function Placement.start(context)
	ctx=context
end
function Placement.begin(id,source)
	if not ctx or not rows[id] or not workspace.CurrentCamera then return end
	if (id==Rules.cargo)~=(source~=nil) then return end
	if active then Placement.finish() end
	local cam=workspace.CurrentCamera
	local folder=Instance.new("Folder")
	folder.Name="Station survey"
	local a={
		id=id,row=rows[id],r=0,focus=V(0,0,15),cam=cam,folder=folder,
		zoom=119,targetZoom=119,yaw=0,targetYaw=0,delay=os.clock()+.17,
		oldType=cam.CameraType,oldFrame=cam.CFrame,oldFocus=cam.Focus,oldFov=cam.FieldOfView,
	}
	active=a
	cam.CameraType=Enum.CameraType.Scriptable
	Input.MouseBehavior=Enum.MouseBehavior.Default
	Input.MouseIconEnabled=true
	a.lines={}
	a.boundary=Instance.new("Folder")
	a.boundary.Name="Radius"
	a.boundary.Parent=folder
	local state=ctx.state()
	if source then
		a.source=source
		a.r=source.r
		a.focus=V(source.x*.72,0,source.z)
		a.zoom,a.targetZoom=82,82
	elseif state and state.town and Rules.tier(state.town)==0 then
		a.zoom,a.targetZoom=65,65
		a.focus=V(0,0,3)
	end
	ghost(a)
	ui(a)
	folder.Parent=cam
	a.block.MouseButton1Down:Connect(function() place(a) end)
	a.block.MouseButton2Click:Connect(function() if a==active then ctx.close() end end)
	Actions:BindActionAtPriority(actionName,control,false,Enum.ContextActionPriority.High.Value+80,
		key.R,key.X,key.W,key.A,key.S,key.D,key.Q,key.E,key.Space,Enum.UserInputType.MouseWheel)
	Run:BindToRenderStep(actionName,Enum.RenderPriority.Camera.Value+11,view)
	view(0)
end
function Placement.finish()
	local a=active
	if not a then return end
	active=nil
	Actions:UnbindAction(actionName)
	Run:UnbindFromRenderStep(actionName)
	if a.screen then a.screen:Destroy() end
	if a.ghost and not a.ghost.Parent then a.ghost:Destroy() end
	a.folder:Destroy()
	if workspace.CurrentCamera==a.cam then
		a.cam.CFrame,a.cam.Focus,a.cam.FieldOfView=a.oldFrame,a.oldFocus,a.oldFov
		a.cam.CameraType=a.oldType
	end
end
function Placement.active()
	return active~=nil
end

return Placement
