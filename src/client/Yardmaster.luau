--!nonstrict
-- The No. 9 is built from local GUI primitives. Each bezel catches a separate
-- highlight, so the case and fairlead are usable without any asset uploads.
local Tween=game:GetService("TweenService")
local YM={}
local rgb=Color3.fromRGB
local black=rgb(5,12,11)
local brass=rgb(186,124,57)
local bevel=rgb(247,203,132)
local brown=rgb(75,40,21)
local paint=rgb(32,66,62)
local green=rgb(151,253,143)
local mid=rgb(112,209,115)
local dim=rgb(55,110,65)
local well=rgb(6,25,17)
YM.ink,YM.phosphor,YM.soft,YM.dim=well,green,mid,dim
YM.paper=rgb(209,255,186)
YM.warning=rgb(255,190,91)
local center=Enum.TextXAlignment.Center
local function rect(parent,x,y,w,h,c,alpha,radius)
	local f=Instance.new("Frame")
	f.BackgroundColor3=c
	f.BackgroundTransparency=alpha or 0
	f.BorderSizePixel=0
	f.Position=UDim2.fromOffset(x,y)
	f.Size=UDim2.fromOffset(w,h)
	f.Parent=parent
	if radius then
		local corner=Instance.new("UICorner")
		corner.CornerRadius=UDim.new(0,radius)
		corner.Parent=f
	end
	return f
end
local function shade(f,c1,c2,c3,turn)
	local grad=Instance.new("UIGradient")
	grad.Color=ColorSequence.new({
		ColorSequenceKeypoint.new(0,c1),
		ColorSequenceKeypoint.new(.42,c2),
		ColorSequenceKeypoint.new(1,c3),
	})
	grad.Rotation=turn or 90
	grad.Parent=f
	f.BackgroundColor3=Color3.new(1,1,1)
	return f
end
local function rim(f,color,width,alpha)
	local line=Instance.new("UIStroke")
	line.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
	line.Color=color
	line.Thickness=width or 1
	line.Transparency=alpha or 0
	line.Parent=f
	return line
end
local function label(parent,x,y,w,h,str,size,col,bold,align)
	local t=Instance.new("TextLabel")
	t.Font=Enum.Font.Code
	t.TextXAlignment=align or Enum.TextXAlignment.Left
	t.TextSize=size
	t.TextColor3=col or green
	t.BackgroundTransparency=1
	t.Text=tostring(str)
	if bold then
		t.TextStrokeColor3=t.TextColor3
		t.TextStrokeTransparency=.72
	end
	t.Position=UDim2.fromOffset(x,y)
	t.Size=UDim2.fromOffset(w,h)
	t.Parent=parent
	return t
end
local function button(parent,x,y,w,h,caption:string,action,selected)
	local b=Instance.new("TextButton")
	b.Name=caption~="" and string.sub(caption,1,45) or "Tile"
	b.Font=Enum.Font.Code
	b.TextSize=17
	b.Text=caption
	b.BorderSizePixel=0
	b.AutoButtonColor=false
	b.Position=UDim2.fromOffset(x,y)
	b.Size=UDim2.fromOffset(w,h)
	b.Parent=parent
	local border=rim(b,dim,1)
	local function rest()
		b.TextColor3=if selected then well else green
		b.BackgroundColor3=if selected then green else rgb(19,52,31)
		border.Color=if selected then green else dim
	end
	rest()
	b.MouseEnter:Connect(function()
		b.BackgroundColor3=if caption=="" then rgb(35,76,45) else YM.paper
		b.TextColor3=well
		border.Color=YM.paper
	end)
	b.MouseLeave:Connect(rest)
	b.Activated:Connect(action)
	return b
end
local function stroke(p,x,y,X,Y,width,c,alpha)
	-- A one-pixel rotated Frame can collapse on a scaled Studio viewport.
	-- Keep cardinal strokes on their native axes and give joins some overlap.
	if math.abs(X-x)<.01 then
		return rect(p,x-width*.5,math.min(y,Y)-.65,width,math.abs(Y-y)+1.3,c,alpha)
	elseif math.abs(Y-y)<.01 then
		return rect(p,math.min(x,X)-.65,y-width*.5,math.abs(X-x)+1.3,width,c,alpha)
	end
	local d=((X-x)^2+(Y-y)^2)^.5
	local line=rect(p,0,0,d+1.3,width,c,alpha)
	line.AnchorPoint=Vector2.new(.5,.5)
	line.Position=UDim2.fromOffset((x+X)*.5,(y+Y)*.5)
	line.Rotation=math.deg(math.atan2(Y-y,X-x))
	return line
end
YM.rect,YM.shade,YM.rim,YM.label,YM.button,YM.stroke=rect,shade,rim,label,button,stroke

local function round(p,x,y,r,c1,c2,c3,angle)
	return shade(rect(p,x-r,y-r,r*2,r*2,black,0,r),c1,c2,c3,angle or 125)
end
local function bolt(p,x,y,r,rot)
	round(p,x,y+1,r+2,black,black,brass)
	round(p,x,y,r,bevel,brass,brown)
	local groove=rect(p,x-r*.8,y-1,r*1.6,2,brown)
	groove.Rotation=rot
end
local function lamp(p,y,lens)
	local x=75
	round(p,x,y,33,black,black,brass)
	round(p,x,y-1,30,bevel,brass,brown)
	round(p,x,y-1,27,brown,black,brass)
	round(p,x,y-1,23,black,lens:Lerp(black,.48),lens)
	round(p,x-1,y+2,15,lens:Lerp(black,.39),lens,lens:Lerp(bevel,.25))
	local bright=round(p,x,y+2,8,lens,lens:Lerp(Color3.new(1,1,1),.54),lens)
	rect(p,x-13,y-16,13,4,Color3.new(1,1,1),.46,2).Rotation=-27
	return bright
end
local function dial(p,x,y)
	for i=-4,4 do
		local a=i*math.pi/9
		local dx,dy=math.sin(a),-math.cos(a)
		local r=if i%2==0 then 62 else 57
		stroke(p,x+dx*50,y+dy*50,x+dx*r,y+dy*r,2.5,bevel,.12)
	end
	round(p,x,y+3,48,black,black,brass)
	round(p,x,y,45,bevel,brown,brass)
	for i=1,36 do
		local a=i*math.pi/18
		local dx,dy=math.sin(a),math.cos(a)
		stroke(p,x+dx*37,y+dy*37,x+dx*44,y+dy*44,2.5,if i%3==0 then bevel else brown,.16)
	end
	round(p,x,y,36,brown,black,bevel)
	round(p,x,y,34,bevel,brass,brown)
	round(p,x,y,30,brown,brass,bevel,34)
	local needle=rect(p,x-42,y-42,84,84,black,1)
	rect(needle,40,5,5,20,brown,.16,2)
	rect(needle,41,5,2,18,bevel)
	local dialInput=Instance.new("TextButton")
	dialInput.Name="Tuning dial"
	dialInput.Text="" dialInput.BackgroundTransparency=1
	dialInput.Position=UDim2.fromOffset(x-44,y-44)
	dialInput.Size=UDim2.fromOffset(88,88)
	dialInput.Parent=p
	return dialInput,needle
end
local function key(p,x,name)
	-- Individual switches lower into their black key wells.
	local w=120
	rect(p,x,622,w,65,black,0,12)
	shade(rect(p,x+3,624,w-6,58,brown,0,11),brass,rgb(132,74,31),rgb(82,41,17))
	local keycap=rect(p,x+4,623,w-8,51,bevel,0,9)
	shade(keycap,rgb(254,223,170),rgb(229,187,132),rgb(184,127,68),70)
	rim(keycap,bevel,1,.4)
	rect(keycap,6,2,w-20,2,rgb(255,239,183),.4)
	local b=Instance.new("TextButton")
	b.Name=name
	b.Text=name
	b.TextColor3=rgb(47,29,16)
	b.Font=Enum.Font.GothamBold
	b.TextSize=16
	b.BackgroundTransparency=1
	b.Size=UDim2.fromScale(1,1)
	b.Parent=keycap
	b.MouseButton1Down:Connect(function() keycap.Position=UDim2.fromOffset(x+4,628) end)
	local function reset() keycap.Position=UDim2.fromOffset(x+4,623) end
	b.MouseButton1Up:Connect(reset)
	b.MouseLeave:Connect(reset)
	b.MouseEnter:Connect(function() b.TextColor3=brown end)
	return b
end
local function leather(root)
	local base=rect(root,-420,146,2010,462,black,0,166)
	base.Rotation=-5
	shade(base,rgb(111,72,43),rgb(62,41,27),rgb(23,19,15))
	for i=0,6 do
		local l=rect(base,66+i*40,20,89,430,brown,0,50)
		shade(l,rgb(105,76,53),rgb(73,55,39),rgb(23,18,14))
		l.Rotation=5-2*i
	end
	for i=0,3 do
		local finger=rect(base,1494+i*83,30,153,341+i*11,black,0,71)
		finger.Rotation=-12+i*4
		shade(finger,rgb(138,88,49),rgb(80,49,29),rgb(32,22,16),70)
		rim(finger,rgb(42,27,18),4,.44)
		for j=1,12 do rect(finger,16,j*19+17,2,7,bevel,.59) end
	end
	for _,x in {336,1456} do
		local strap=shade(rect(base,x,-14,92,488,brown,0,26),rgb(144,76,39),rgb(70,37,19),rgb(31,21,16),26)
		rim(strap,rgb(31,21,16),6)
		for j=1,22 do rect(strap,9,j*20,2,9,bevel,.48) end
		local buckle=rect(strap,-7,144,106,112,brown,1,15)
		rim(buckle,brass,8)
		shade(rect(buckle,23,49,88,13,brass,0,6),bevel,brass,brown)
	end
end
function YM.create(gui)
	local modal=Instance.new("TextButton")
	modal.Name="Operations"
	modal.Text=""
	modal.Modal=true
	modal.Visible=false
	modal.AutoButtonColor=false
	modal.BackgroundColor3=rgb(8,12,11)
	modal.BackgroundTransparency=.44
	modal.Size=UDim2.fromScale(1,1)
	modal.Parent=gui
	local root=rect(modal,0,0,1152,716,black,1)
	root.Name="Yardmaster No. 9"
	root.Position=UDim2.fromScale(.5,.505)
	root.AnchorPoint=Vector2.new(.5,.5)
	local scale=Instance.new("UIScale")
	scale.Parent=root
	local function resize()
		scale.Scale=math.max(.17,math.min((gui.AbsoluteSize.X-28)/1152,(gui.AbsoluteSize.Y-64)/740,1.65))
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	resize()
	leather(root)
	-- Sand-cast case, oxidized trim and steel radiator seams.
	local body=shade(rect(root,29,27,1091,686,black,0,78),rgb(64,65,45),brown,black)
	rim(body,black,8,.08)
	local coat=shade(rect(root,30,20,1090,682,paint,0,76),rgb(100,125,105),paint,rgb(16,30,30),113)
	rim(coat,brass,3,.19)
	local ear=shade(rect(root,0,99,184,473,paint,0,57),rgb(65,99,90),paint,rgb(16,34,33),70)
	rim(ear,brass,3,.44)
	local rng=Random.new(1062)
	for i=1,210 do
		local x,y=rng:NextInteger(68,1067),rng:NextInteger(23,690)
		if i%3==1 then y=rng:NextInteger(23,56) end
		if i%3==2 then y=rng:NextInteger(603,694) end
		if i%3==0 then x=rng:NextInteger(19,118) y=rng:NextInteger(157,540) end
		rect(root,x,y,rng:NextInteger(1,10),rng:NextNumber(.8,2.2),if i%5==0 then bevel else brass,rng:NextNumber(.24,.8)).Rotation=rng:NextInteger(-24,24)
	end
	for _,point in {{83,69},{1073,62},{1068,654},{72,643},{75,380}} do
		bolt(root,point[1],point[2],10,rng:NextInteger(-66,66))
	end
	local redLamp=lamp(root,196,rgb(251,49,13))
	lamp(root,292,rgb(255,127,17))
	label(root,23,230,104,21,"SIGNAL",13,bevel,true,center)
	label(root,23,326,104,21,"LINE",13,bevel,true,center)
	local badge=shade(rect(root,24,439,103,64,brass,0,9),bevel,brass,brown)
	for _,x in {8,95} do
		bolt(badge,x,9,3,48)
		bolt(badge,x,55,3,42)
	end
	label(badge,0,0,103,60,"★",36,brown,true,center).Font=Enum.Font.GothamBlack
	for i=0,2 do
		rect(badge,10+i*3,22+i*7,22-i*3,4,brown)
		rect(badge,71,22+i*7,22-i*3,4,brown)
	end
	local rim1=shade(rect(root,122,43,969,561,black,0,65),black,brown,brass,118)
	rim(rim1,black,4,.26)
	shade(rect(root,126,47,960,551,black,0,61),bevel,brown,brass,53)
	shade(rect(root,131,52,950,541,black,0,58),brown,brass,bevel,122)
	shade(rect(root,135,56,942,533,black,0,55),black,rgb(10,25,21),rgb(40,48,37),55)
	local glass=shade(rect(root,142,63,928,519,well,0,45),rgb(6,20,13),rgb(12,44,21),rgb(5,24,13),84)
	rim(glass,black,4,.8)
	-- Static scan lines live below the font plane for clear small type.
	for i=0,99 do
		local dx=if i<7 or i>92 then 15 else 1
		rect(glass,dx,10+i*5,928-2*dx,1,black,.73)
	end
	local screen=rect(root,158,71,896,502,black,1)
	screen.Name="Phosphor"
	local nav=rect(screen,0,0,896,33,black,1)
	local topLine=rect(screen,1,34,894,2,green,.24)
	local panel=rect(screen,0,41,896,428,black,1)
	panel.Name="Readout"
	rect(screen,1,472,894,2,green,.23)
	local day=label(screen,9,475,232,26,"",17,green,true)
	local clock=label(screen,222,475,230,26,"",17,green,true,center)
	local ledger=label(screen,441,475,448,26,"",17,green,true,Enum.TextXAlignment.Right)
	local maker=shade(rect(root,365,3,475,43,black,0,15),brass,brown,black,119)
	rim(maker,bevel,2,.62)
	bolt(maker,18,21,6,-21)
	bolt(maker,457,21,6,53)
	label(maker,31,0,413,42,"Y A R D M A S T E R    No. 9",25,bevel,true,center).Font=Enum.Font.Antique
	local group=shade(rect(root,275,611,609,84,black,0,16),rgb(76,72,56),rgb(38,37,31),black)
	rim(group,brown,3)
	for _,x in {16,593} do for _,y in {16,68} do bolt(group,x,y,6,36) end end
	local dialButton,needle=dial(root,176,661)
	local buttons={}
	for i,caption in {"LINE","ROUTE","SWITCH","DISPATCH"} do
		buttons[i]=key(root,313+(i-1)*137,caption)
	end
	local ticket=shade(rect(root,916,613,124,74,black,0,14),brown,brass,black)
	rim(ticket,black,2)
	shade(rect(ticket,9,7,106,26,brass,0,6),bevel,brass,brown)
	label(ticket,9,7,106,26,"S-41736",17,black,true,center)
	rect(ticket,10,41,104,18,black,0,4)
	local stub=shade(rect(ticket,21,54,81,61,bevel),brass,bevel,rgb(236,186,110))
	stub.Rotation=-4
	for i=1,4 do round(stub,18,12*i,3,black,brown,black) end
	for i=1,5 do rect(stub,32,11+i*6,if i==5 then 18 else 35,2,brown,.26) end
	local exit=Instance.new("TextButton")
	exit.Name="Close"
	exit.Position=UDim2.fromOffset(1036,34)
	exit.Size=UDim2.fromOffset(64,45)
	exit.BackgroundColor3=brown exit.BorderSizePixel=0 exit.TextSize=23 exit.TextColor3=bevel
	exit.Font=Enum.Font.GothamBold exit.Text="×" exit.Parent=root
	local corner=Instance.new("UICorner") corner.CornerRadius=UDim.new(0,13) corner.Parent=exit
	rim(exit,brass,2)
	local lastRaid
	local api={modal=modal,root=root,nav=nav,panel=panel,keys=buttons,dial=dialButton,exit=exit}
	function api.tune(index)
		Tween:Create(needle,TweenInfo.new(.24,Enum.EasingStyle.Quad),{Rotation=-76+(index-1)*21}):Play()
	end
	function api.open()
		if modal.Visible then return end
		modal.Visible=true
		root.Position=UDim2.fromScale(.49,.69)
		Tween:Create(root,TweenInfo.new(.24,Enum.EasingStyle.Quint),{Position=UDim2.fromScale(.5,.505)}):Play()
	end
	function api.refresh(s,phase,startingScrap)
		local t=s.town
		day.Text=("DAY %02d   %s"):format(t.day,string.upper(phase))
		clock.Text=("%d:%02d    YARD %d%%"):format(math.floor(s.clock/60),s.clock%60,math.ceil(100*t.core/t.maxCore))
		ledger.Text=("%d CAPS   /   %d SCRAP   /   %d SETTLERS"):format(s.p.caps,startingScrap or t.scrap,t.pop)
		local raid=t.phase==3
		if raid~=lastRaid then
			redLamp.Visible=raid
			topLine.BackgroundColor3=if raid then YM.warning else green
			day.TextColor3=if raid then YM.warning else green
			if raid and lastRaid==false then
				local pulse=rect(screen,0,0,896,500,YM.warning,.51)
				Tween:Create(pulse,TweenInfo.new(.55),{BackgroundTransparency=1}):Play()
				game:GetService("Debris"):AddItem(pulse,.65)
			end
			lastRaid=raid
		end
	end
	return api
end
return YM
