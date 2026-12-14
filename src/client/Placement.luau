-- Standalone first-person workshop. The preview and submitted grid coordinates agree with
-- the server. Both sides validate the same integer footprints with Rules.legal.
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local Actions = game:GetService("ContextActionService")
local Run = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Rules = require(Shared:WaitForChild("Rules"))
local Road = require(Shared:WaitForChild("Road"))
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
local actionName="RoundhouseWorkshop"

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
	mark(CF(0,.44,0),V(w,.035,d),.78)
	for _,i in {-1,1} do
		mark(CF(i*w/2,.5,0),V(.095,.10,d),.26)
		mark(CF(0,.5,i*d/2),V(w,.10,.095),.26)
		for _,j in {-1,1} do
			mark(CF(i*(w/2-.53),.55,j*d/2),V(1.18,.14,.185),.04)
			mark(CF(i*w/2,.55,j*(d/2-.43)),V(.185,.14,.94),.04)
		end
		-- The entrance is on local -Z. Keep the chevron at the doorway.
		mark(CF(i*.56,.54,-d/2-.86)*A(0,-i*.62,0),V(1.45,.084,.233),.08)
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

local copy=Catalog.copy
local groups={
	{copy.GroupWalls,1,2,3,4,5},
	{copy.GroupHomes,6,7,13,14,15},
	{copy.GroupWater,8,9,10,11,12,19},
	{copy.GroupWorks,16,17,18},
	{copy.GroupTow},
}
local selectPart,place,togglePin
local function ui(a)
	local screen=Instance.new("ScreenGui")
	screen.Name="Workshop"
	screen.DisplayOrder=40
	screen.IgnoreGuiInset=true
	screen.ResetOnSpawn=false
	local function frame(parent,x,y,w,h,color,alpha)
		local box=Instance.new("Frame")
		box.BorderSizePixel=0
		box.Position=UDim2.fromOffset(x,y)
		box.Size=UDim2.fromOffset(w,h)
		box.BackgroundColor3=color
		box.BackgroundTransparency=alpha or 0
		box.Parent=parent
		return box
	end
	local right,center=Enum.TextXAlignment.Right,Enum.TextXAlignment.Center
	local function caption(parent,x,y,w,h,size,col,str,align,bold)
		local t=label(parent,x,y,w,h,if bold then Enum.Font.GothamBold else Enum.Font.Code,size,col,str)
		t.TextXAlignment=align or Enum.TextXAlignment.Left
		t.TextTruncate=Enum.TextTruncate.AtEnd
		t.TextStrokeTransparency=.86
		return t
	end
	local function band(bottom,height)
		local root=frame(screen,0,0,750,height,ink,1)
		root.AnchorPoint=Vector2.new(.5,bottom and 1 or 0)
		root.Position=UDim2.new(.5,0,bottom and 1 or 0,bottom and -12 or 12)
		local scale=Instance.new("UIScale")
		scale.Parent=root
		table.insert(a.scales,scale)
		return root
	end
	local top=band(false,69)
	local bar=frame(top,0,0,750,36,ink,.1)
	frame(bar,0,35,750,2,amber)
	for i,group in groups do
		local t=caption(bar,2+(i-1)*150,3,146,30,15,paper,group[1],center,true)
		t.BackgroundColor3=amber
		a.tabs[i]=t
	end
	local meter=frame(top,478,42,272,25,ink,.16)
	a.budget=caption(meter,8,0,254,25,14,paper,"",right)
	local nameplate=frame(top,0,42,186,25,ink,.16)
	caption(nameplate,9,0,172,25,15,amber,copy.WorkshopTitle,nil,true)
	local projection=frame(top,191,42,282,25,ink,.16)
	a.strip=frame(top,191,42,282,25,ink,.12)
	a.strip.Name="Run"
	a.cells={}
	for i=1,Rules.maxRun do
		local cell=caption(a.strip,2+(i-1)*35,2,33,21,15,ink,tostring(i),center,true)
		cell.Name="Panel"..i
		cell.BackgroundTransparency=0
		a.cells[i]=cell
	end
	a.dawn=caption(projection,5,0,272,25,14,good,"",center,true)
	projection.Visible=false
	a.reticle=frame(screen,0,0,6,6,paper)
	a.reticle.AnchorPoint=Vector2.new(.5,.5)
	a.reticle.Rotation=45
	a.reticle.Position=UDim2.fromScale(.5,.5)
	local ring=Instance.new("UIStroke")
	ring.Color=ink ring.Thickness=1.4 ring.Parent=a.reticle
	local bottom=band(true,134)
	local carousel=frame(bottom,0,0,750,29,ink,.18)
	a.prev=caption(carousel,10,0,213,29,15,sand,"")
	a.item=caption(carousel,220,0,310,29,17,ink,"",center,true)
	a.item.BackgroundColor3=amber a.item.BackgroundTransparency=0
	a.next=caption(carousel,531,0,207,29,15,sand,"",right)
	local detail=frame(bottom,0,30,750,71,ink,.12)
	a.stripe=frame(detail,0,0,4,71,amber)
	a.tally=caption(detail,14,4,163,22,16,amber,"",nil,true)
	a.detail=caption(detail,186,4,369,22,15,paper,"",center)
	a.dims=caption(detail,548,4,192,22,14,paper,"",right)
	a.advice=caption(detail,12,29,726,20,16,good,"",center,true)
	a.now=caption(detail,12,50,270,18,13,sand,"")
	a.night=caption(detail,288,50,450,18,13,sand,"",right)
	local keys=frame(bottom,0,104,750,30,ink,.14)
	local rowAction=frame(bottom,0,-40,202,35,ink,.08)
	rowAction.Name="SpanControl"
	a.pinAction=rowAction
	a.pinText=caption(rowAction,0,0,202,35,15,amber,"",center,true)
	a.span=caption(detail,168,4,410,22,15,paper,"",center,true)
	a.span.Name="SpanCount"
	a.advice.Name="Status"
	a.tally.Name="Scrap"
	a.span.Visible=false
	local function touchButton(parent,title,x,w,action)
		local btn=Instance.new("TextButton")
		btn.Name="Touch"
		btn.Size=UDim2.new(w,-3,1,0)
		btn.Position=UDim2.fromScale(x,0)
		btn.BackgroundTransparency=if title=="" then 1 else .12
		btn.BackgroundColor3=if title==copy.WorkshopPlace then amber else ink
		btn.BorderSizePixel=0
		btn.TextColor3=if title==copy.WorkshopPlace then ink else paper
		btn.TextSize=20 btn.Font=Enum.Font.GothamBold
		btn.Text=title
		btn.Activated:Connect(function() if active==a then action() end end)
		btn.Parent=parent
		return btn
	end
	if Input.TouchEnabled then
		rowAction.Position=UDim2.fromOffset(0,-49)
		rowAction.Size=UDim2.fromOffset(202,45)
		a.pinText.Visible=false
		a.pinTouch=touchButton(rowAction,copy.RowStart,0,1,function() togglePin(a) end)
		a.pinTouch.Name="TogglePin"
		for i,t in a.tabs do touchButton(t,"",0,1,function() selectPart(a,i,1) end) end
		touchButton(a.prev,"",0,1,function() selectPart(a,a.group,a.slot-1) end)
		touchButton(a.next,"",0,1,function() selectPart(a,a.group,a.slot+1) end)
		bottom.Size=UDim2.fromOffset(750,157)
		keys.Size=UDim2.fromOffset(750,53)
		touchButton(keys,copy.WorkshopRotate,0,.24,function() a.r=(a.r+1)%4 end)
		a.snapButton=touchButton(keys,copy.SnapYes,.24,.22,function() a.unsnapped=not a.unsnapped end)
		a.snapButton.Name="ToggleSnap"
		touchButton(keys,copy.WorkshopPlace,.46,.33,function() place(a) end)
		touchButton(keys,copy.WorkshopExit,.79,.21,ctx.close)
	else
		a.keys=caption(keys,5,0,740,30,16,paper,copy.WorkshopKeys,center)
	end
	screen.Parent=player:WaitForChild("PlayerGui")
	a.screen=screen
end

local function vehicleHere(a,x,z)
	local w,d=Rules.dim(a.row,a.r)
	if Road.parking(x,z,w,d) then return true end
	local props=workspace:FindFirstChild("Interactives")
	for _,row in Road.slots do
		local m=Road.model(props,row)
		if m and Road.overlaps(row,m.PrimaryPart.CFrame,x,z,w,d) then return true end
	end
	return false
end
local function obstruction(a,x,z)
	if vehicleHere(a,x,z) then return copy.MotorBlock end
	local w,d=Rules.dim(a.row,a.r)
	for _,other in Players:GetPlayers() do
		local p=other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		if p and Rules.insideLot(p.Position,x,z,w,d,Rules.playerPad) then return copy.WorkshopSafe end
	end
	if Rules.unitInLot(workspace:FindFirstChild("Crew"),x,z,w,d,Rules.crewPad) then return copy.WorkshopCrew end
	if Rules.unitInLot(workspace:FindFirstChild("Ironhide"),x,z,w,d,Rules.hostilePad) then return copy.WorkshopHostile end
	return nil
end
local function legal(a,s,x,z)
	if not s or not s.town or not s.p then return false,copy.WorkshopWait,0 end
	local cost=if a.source then 0 else Rules.cost(s.p,a.row[4])
	local locked=Rules.unlock(s.town,a.id)
	if locked then return false,Catalog.copy[locked],cost end
	if not a.source and Rules.lotCount(s.buildings)>=90 then return false,copy.WorkshopCap,cost end
	local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local radius=if a.source then Rules.towRadius(s.town) else Rules.radius(s.town)
	if not root or (root.Position.Magnitude>=math.max(90,radius+8) and not Rules.shopFloor(root.Position.X,root.Position.Z)) then return false,copy.WorkshopArea,cost end
	local valid,reason=Rules.legal(rows,s.buildings,a.id,x,z,a.r,radius,Catalog.copy.RadiusFail,s.cachePads,false,a.source and a.source.uid)
	if not valid then return false,reason,cost end
	local why=obstruction(a,x,z)
	if why then return false,why,cost end
	if s.town.scrap<cost then return false,copy.WorkshopNoStock.."  "..(cost-s.town.scrap),cost end
	return true,copy.WorkshopReady,cost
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
		a.dawn.Parent.Visible=false
		a.now.Text,a.night.Text="",""
		return
	end
	local old=a.prediction
	if old and old.town==s.town and old.grid==s.grid and old.lots==s.buildings and old.x==x and old.z==z then return old end
	local projection=Rules.forecast(s.town,s.buildings,rows,s.grid.tech or 0,a.id,x,z)
	routes(a,s,projection,x,z)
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
	local dawn=night.growth
	a.dawn.Parent.Visible=dawn~=nil
	if dawn then
		a.dawn.Text=("DAWN   %d → %d    /    ROOM %d"):format(s.town.pop,dawn.population,dawn.capacity)
		a.dawn.TextColor3=if dawn.change<0 or dawn.population<night.previous.population then amber
			elseif dawn.change>0 then good else paper
	end
	a.prediction={town=s.town,lots=s.buildings,grid=s.grid,x=x,z=z,
		warn=now.reason or night.reason or now.lost>0 or night.lost>0,
		hint=if now.reason=="GridLink" then copy.GridGuide elseif now.reason then copy[now.reason] else nil}
	return a.prediction
end

local function clearRun(a)
	a.pinX,a.pinZ,a.steps,a.check=nil,nil,nil,nil
	a.strip.Visible=false
	if a.number then a.number.Parent.Enabled=false end
	for _,preview in a.extra do preview.ghost:Destroy() end
	table.clear(a.extra)
end

local function paint(preview,color)
	if color==preview.tint then return end
	preview.tint=color
	preview.glow.FillColor,preview.glow.OutlineColor=color,color
	for _,g in preview.guides do g.Color=color end
end

-- Keep the number of a blocked panel readable in the HUD even after
-- the player has turned far enough to put that panel behind the camera.
local function numberPanel(a,preview,index,ok,color)
	if not preview.number then
		local sign=Instance.new("BillboardGui")
		sign.Size=UDim2.fromOffset(24,24)
		sign.StudsOffsetWorldSpace=V(0,if a.id==1 then 4.5 else 8.2,0)
		sign.AlwaysOnTop=true
		sign.Adornee=preview.ghost.PrimaryPart
		sign.Name="Piece"
		sign.Parent=preview.ghost
		local digit=label(sign,0,0,24,24,Enum.Font.GothamBold,15,ink,"")
		digit.TextXAlignment=Enum.TextXAlignment.Center
		digit.BackgroundTransparency=.05
		local rim=Instance.new("UIStroke")
		rim.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
		rim.Color=ink
		rim.Thickness=2
		rim.Parent=digit
		preview.number=digit
	end
	local digit=preview.number
	digit.Parent.Enabled=true
	digit.Text=tostring(index)
	digit.BackgroundColor3=color
	local cell=a.cells[index]
	cell.BackgroundColor3=color
	cell.TextColor3=ink
	cell.Text=if ok then tostring(index) else "×"..index
end

-- Only create another copy when the length grows. Across frames and
-- direction changes, reuse the same ghosts and highlight the failed lot.
local function extend(a,s,steps,cost)
	local count=1+math.abs(steps)
	local total=count*cost
	local failed,reason
	a.strip.Visible=true
	local room=90-Rules.lotCount(s.buildings)
	for i=1,count do
		local x,z=Rules.runPoint(a.row,a.r,a.pinX,a.pinZ,(i-1)*math.sign(steps))
		local preview=if i==1 then a else a.extra[i-1]
		if not preview then
			preview={row=a.row,id=a.id}
			ghost(preview)
			a.extra[i-1]=preview
		end
		if preview.x~=x or preview.z~=z or preview.previewR~=a.r then
			preview.x,preview.z,preview.previewR=x,z,a.r
			preview.ghost:PivotTo(CF(x,0,z)*A(0,a.r*pi/2,0))
		end
		if not preview.ghost.Parent then preview.ghost.Parent=a.folder end
		local ok,why=legal(a,s,x,z)
		if i>room then ok,why=false,copy.WorkshopCap end
		if not ok and not failed then failed,reason=i,why end
		local tint=if cost*i>s.town.scrap then amber elseif ok then good else bad
		paint(preview,tint)
		numberPanel(a,preview,i,ok,tint)
	end
	for i=count,#a.extra do a.extra[i].ghost.Parent=nil end
	for i=count+1,Rules.maxRun do
		local cell=a.cells[i]
		cell.Text="·" cell.TextColor3=sand cell.BackgroundColor3=ink
	end
	if failed then return false,copy.RowBad:format(failed).."   /   "..reason,total end
	if total>s.town.scrap then return false,copy.RowFunds:format(total-s.town.scrap),total end
	return true,if count==Rules.maxRun then copy.RowLimit else copy.RowAim,total
end

togglePin=function(a)
	if not Rules.canExtend(a.id) then return end
	if a.pinX then clearRun(a)
	elseif a.x and a.z then
		-- A pin remains at the last rendered center even if the player
		-- walks, adjusts the camera or rotates the wall around it.
		a.pinX,a.pinZ=a.x,a.z
	end
end

selectPart=function(a,group,slot)
	local s=ctx.state()
	local list=groups[group]
	local freight={}
	if group==5 then
		for _,b in s.buildings do
			if b.id==Rules.cargo then table.insert(freight,b) end
		end
		if #freight==0 then ctx.notify(copy.WorkshopEmpty) return end
	end
	local count=if group==5 then #freight else #list-1
	local function wrap(i) return 1+(i-1)%count end
	local function title(i)
		local index=wrap(i)
		local cargo=freight[index]
		if cargo then return ("%s  %+d,%+d"):format(copy.CargoMove,cargo.x,cargo.z) end
		return string.upper(rows[list[index+1]][1])
	end
	slot=wrap(slot)
	clearRun(a)
	if a.ghost then a.ghost:Destroy() end
	clearLinks(a)
	a.group,a.slot=group,slot
	a.source=freight[slot]
	a.id=if a.source then Rules.cargo else list[slot+1]
	a.row=rows[a.id]
	a.r=if a.source then a.source.r else 0
	a.prediction,a.tint,a.x,a.z,a.number=nil,nil,nil,nil,nil
	a.dawn.Parent.Visible=false
	a.submitted=false
	ghost(a)
	for i,t in a.tabs do
		t.TextColor3=if group==i then ink else paper
		t.BackgroundTransparency=if group==i then 0 else 1
	end
	a.item.Text=title(slot)
	a.prev.Text=if count>1 then "‹  "..title(slot-1) else ""
	a.next.Text=if count>1 then title(slot+1).."  ›" else ""
	a.detail.Text=if a.source then copy.WorkshopTow2 else a.row[6]
	a.delay=os.clock()+.14
end

local function point(a,commit)
	local eye=a.cam.CFrame
	local forward=eye.LookVector
	local planar=V(forward.X,0,forward.Z)
	if planar.Magnitude<.001 then planar=V(0,0,-1) end
	local distance=if forward.Y<-.015 then eye.Position.Y*planar.Magnitude/-forward.Y else 55
	local ground=eye.Position+planar.Unit*clamp(distance,4,55)
	local x,z=math.round(ground.X),math.round(ground.Z)
	if a.id==8 and (math.abs(x)-19)^2+(z-3)^2<=36 then
		x,z=if x<0 then -19 else 19,3
	end
	local s=ctx.state()
	local snap,free
	if s and not a.pinX and Rules.edgePiece(a.id) then
		free=a.unsnapped or Input:IsKeyDown(key.LeftShift) or Input:IsKeyDown(key.RightShift)
		if not free then
			local except=a.source and a.source.uid
			local radius=if a.source then Rules.towRadius(s.town) else Rules.radius(s.town)
			x,z,snap=Rules.snap(rows,s.buildings,a.id,a.r,x,z,except,function(nx,nz)
				return Rules.legal(rows,s.buildings,a.id,nx,nz,a.r,radius,nil,s.cachePads,false,except) and not obstruction(a,nx,nz)
			end)
		end
	end
	local valid,reason,cost
	local pad=Input:GetLastInputType().Name:sub(1,7)=="Gamepad"
	a.pinAction.Visible=Rules.canExtend(a.id) and (not a.pinX or a.pinTouch~=nil)
	a.pinText.Text=if a.pinX then (if pad then copy.RowClearPad else copy.RowClearPC) else (if pad then copy.RowPad else copy.RowPC)
	if a.pinTouch then a.pinTouch.Text=if a.pinX then copy.RowCancel else copy.RowStart end
	a.span.Visible=a.pinX~=nil
	a.detail.Visible=a.pinX==nil
	if a.pinX then
		a.steps=Rules.runSteps(a.row,a.r,x-a.pinX,z-a.pinZ)
		-- Skip redundant collision scans while the same row stays on screen.
		-- A click, rotation or replicated update always gets a fresh check.
		local old=a.check
		if not commit and old and old.state==s and old.steps==a.steps and old.r==a.r and os.clock()<old.untilAt then
			valid,reason,cost=old.valid,old.reason,old.cost
		else
			valid,reason,cost=extend(a,s,a.steps,Rules.cost(s.p,a.row[4]))
			a.check={state=s,r=a.r,steps=a.steps,valid=valid,reason=reason,cost=cost,untilAt=os.clock()+.075}
		end
		x,z=a.pinX,a.pinZ
		local count=math.abs(a.steps)+1
		a.span.Text=("%s    /    %d m"):format(copy.RowCount:format(count),count*a.row[2])
		a.span.TextColor3=if valid then good else bad
	else
		valid,reason,cost=legal(a,s,x,z)
	end
	if valid and (free or snap) then
		local toggle=Input.TouchEnabled or Input:GetLastInputType().Name:sub(1,7)=="Gamepad" or a.unsnapped
		if toggle then reason=if free then copy.BuildUnsnapped else copy.BuildAligned
		else reason=if free then copy.BuildFree else copy.BuildSnap end
	end
	local forecast=project(a,s,x,z,valid and not a.source and not a.pinX)
	if forecast and forecast.hint then
		reason=forecast.hint
	elseif forecast and Rules.electric(rows,a.id) and not forecast.warn then
		reason=Catalog.copy.GridPowered
	end
	local color=if not valid then bad elseif forecast and forecast.warn then amber else good
	a.stripe.BackgroundColor3=color
	a.advice.TextColor3=color
	if not a.pinX then paint(a,color) end
	if a.x~=x or a.z~=z or a.previewR~=a.r then
		a.x,a.z,a.previewR=x,z,a.r
		a.ghost:PivotTo(CF(x,0,z)*A(0,a.r*pi/2,0))
		a.ghost.Parent=a.folder
	end
	local width,depth=Rules.dim(a.row,a.r)
	a.dims.Text=("%d×%d   %03d°   %dm"):format(width,depth,a.r*90,math.round((V(x,eye.Position.Y,z)-eye.Position).Magnitude))
	a.tally.Text=("%d SCRAP   /   %d"):format(cost,s.town.scrap)
	a.reticle.BackgroundColor3=color
	a.advice.Text=reason
	a.advice.TextSize=if not valid and a.flash and os.clock()<a.flash then 18 else 16
	return valid,reason
end

place=function(a)
	if a~=active or os.clock()<a.delay then return end
	-- The status bar already carries the current reason. A second toast
	-- would still be visible after the player rotates into a valid slot.
	if not point(a,true) then
		a.flash=os.clock()+.22
		return
	end
	a.delay=os.clock()+.27
	if a.source then
		ctx.send("Tow",{uid=a.source.uid,rev=a.source.rev,x=a.x,z=a.z,r=a.r})
		a.submitted=true
		return
	end
	ctx.send("Build",{id=a.id,x=a.x,z=a.z,r=a.r,run=a.steps})
	if a.pinX then clearRun(a) end
end
local numbers={ [key.One]=1,[key.Two]=2,[key.Three]=3,[key.Four]=4,[key.Five]=5 }
local function control(_,phase,input)
	local a=active
	if not a or Input:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
	local code,kind=input.KeyCode,input.UserInputType
	if code==key.ButtonL1 then code=key.Q
	elseif code==key.ButtonR1 then code=key.E
	elseif code==key.ButtonX then code=key.R
	elseif code==key.ButtonB then code=key.B
	elseif code==key.ButtonR2 then kind=Enum.UserInputType.MouseButton1
	elseif code==key.DPadLeft then code=key.Left
	elseif code==key.DPadRight then code=key.Right end
	if phase==Enum.UserInputState.Begin then
		if code==key.R then a.r=(a.r+1)%4
		elseif code==key.F or code==key.DPadUp then togglePin(a)
		elseif code==key.ButtonY and Rules.edgePiece(a.id) and not a.pinX then a.unsnapped=not a.unsnapped
		elseif code==key.X or code==key.B or kind==Enum.UserInputType.MouseButton2 then ctx.close()
		elseif code==key.Q or code==key.E then
			local nextGroup=1+(a.group-1+(if code==key.Q then -1 else 1))%#groups
			if nextGroup==5 then
				local any=false
				for _,b in ctx.state().buildings do if b.id==Rules.cargo then any=true break end end
				if not any then nextGroup=if code==key.Q then 4 else 1 end
			end
			selectPart(a,nextGroup,1)
		elseif numbers[code] then selectPart(a,numbers[code],1)
		elseif kind==Enum.UserInputType.MouseButton1 then place(a)
		elseif code==key.Left or code==key.Right then selectPart(a,a.group,a.slot+(if code==key.Left then -1 else 1)) end
	elseif kind==Enum.UserInputType.MouseWheel and phase==Enum.UserInputState.Change then
		selectPart(a,a.group,a.slot-math.sign(input.Position.Z))
	end
	return Enum.ContextActionResult.Sink
end
local function view()
	local a=active
	if not a then return end
	local s=ctx.state()
	local avatar=player.Character
	local hum=avatar and avatar:FindFirstChildOfClass("Humanoid")
	if not s or s.down or s.car or s.town.won or not hum or hum.Health<=0 or a.cam~=workspace.CurrentCamera then
		ctx.close()
		return
	end
	if a.source and not Rules.container(s.buildings,a.source.uid,a.source.rev) then
		if not a.submitted then ctx.notify(copy.CargoChanged) end
		selectPart(a,1,1)
	end
	local radius=if a.source then Rules.towRadius(s.town) else Rules.radius(s.town)
	local well=a.id==8
	if a.radius~=radius or a.well~=well then
		a.radius,a.well=radius,well
		bounds(a.boundary,radius,well)
	end
	-- Leave mouse look, the camera subject and WASD movement with Roblox.
	if player.CameraMode~=Enum.CameraMode.LockFirstPerson then player.CameraMode=Enum.CameraMode.LockFirstPerson end
	if a.cam.CameraType~=Enum.CameraType.Custom then a.cam.CameraType=Enum.CameraType.Custom end
	Input.MouseBehavior=Enum.MouseBehavior.LockCenter
	Input.MouseIconEnabled=false
	if a.snapButton then
		a.snapButton.Visible=Rules.edgePiece(a.id) and not a.pinX
		a.snapButton.Text=if a.unsnapped then copy.SnapNo else copy.SnapYes
	end
	if a.keys then
		local pad=Input:GetLastInputType().Name:sub(1,7)=="Gamepad"
		a.keys.Text=if a.pinX then (if pad then copy.RowKeyPad else copy.RowKeys) elseif pad then copy.WorkshopPad else copy.WorkshopKeys
	end
	local size=a.cam.ViewportSize
	local zoom=math.clamp(math.min((size.X-32)/750,size.Y/645),.3,1.16)
	for _,scale in a.scales do scale.Scale=zoom end
	a.budget.Text=("%s  %d/90    %s  %d"):format(copy.WorkshopCount,Rules.lotCount(s.buildings),copy.WorkshopCost,s.town.scrap)
	point(a)
end
function Placement.start(context)
	ctx=context
end
function Placement.begin()
	if not ctx or active or not ctx.state() or not workspace.CurrentCamera then return end
	local cam=workspace.CurrentCamera
	local folder=Instance.new("Folder")
	folder.Name="Workshop guides"
	folder.Parent=cam
	local a={cam=cam,folder=folder,scales={},tabs={},lines={},extra={}}
	active=a
	a.boundary=Instance.new("Folder")
	a.boundary.Name="Radius"
	a.boundary.Parent=folder
	ui(a)
	if Rules.tier(ctx.state().town)==0 then selectPart(a,3,1) else selectPart(a,1,1) end
	Actions:BindActionAtPriority(actionName,control,false,Enum.ContextActionPriority.High.Value+80,
		key.F,key.DPadUp,key.R,key.X,key.B,key.Q,key.E,key.One,key.Two,key.Three,key.Four,key.Five,key.Left,key.Right,
		key.ButtonL1,key.ButtonR1,key.ButtonB,key.ButtonX,key.ButtonY,key.ButtonR2,key.DPadLeft,key.DPadRight,
		Enum.UserInputType.MouseWheel,Enum.UserInputType.MouseButton1,Enum.UserInputType.MouseButton2)
	Run:BindToRenderStep(actionName,Enum.RenderPriority.Camera.Value+11,view)
	view()
end
function Placement.finish()
	local a=active
	if not a then return end
	active=nil
	Actions:UnbindAction(actionName)
	Run:UnbindFromRenderStep(actionName)
	clearRun(a)
	if a.screen then a.screen:Destroy() end
	if a.ghost and not a.ghost.Parent then a.ghost:Destroy() end
	a.folder:Destroy()
end
function Placement.active()
	return active~=nil
end

return Placement
