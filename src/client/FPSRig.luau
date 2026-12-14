-- Original Dryline field equipment. Coordinates are relative to the camera cradle.
-- All geometry is local to its owner. This rig is never part of a world ray query.
local Rig = {}
local Relics = require(script.Parent:WaitForChild("Relics"))
local V, CF, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local pi, tau = math.pi, 2 * math.pi
local metal = Enum.Material.Metal
local cloth = Enum.Material.Fabric
local ceramic = Enum.Material.SmoothPlastic
local neon = Enum.Material.Neon
local coal, iron, tin = rgb(31,36,40), rgb(62,73,75), rgb(163,164,146)
local bone, brass, buff = rgb(224,201,158), rgb(186,119,57), rgb(231,174,83)
local hide, rubber, umber = rgb(105,66,47), rgb(45,38,37), rgb(79,55,40)
local amber = rgb(255,189,82)

-- finish, backlight, length, breadth, shoulder height, hand reach
local designs = {
	{rgb(185,68,37),amber,                  1.04,.34,.17,.27},
	{rgb(46,120,120),rgb(133,251,213),      1.74,.38,.20,.85},
	{rgb(157,52,33),rgb(255,144,53),        1.95,.54,.21,.96},
	{rgb(69,92,130),rgb(85,223,255),        2.04,.40,.20,.83},
	{rgb(226,157,43),rgb(255,232,145),      2.36,.60,.26,1.13},
}

local function block(parent, name, color, frame, size, material, shape)
	local p = Instance.new("Part")
	p.Name = name
	if shape then p.Shape = shape end
	p.Size = size
	p.CFrame = frame
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Color = color
	p.Material = material or metal
	p.Parent = parent
	return p
end

-- A disk facing along local Z, unless oriented by a supplied frame.
local function disk(parent, color, frame, radius, depth, material)
	return block(parent,"Band",color,frame*A(0,pi*.5,0),V(depth,2*radius,2*radius),material,Enum.PartType.Cylinder)
end

local function bolt(parent, frame, radius)
	disk(parent,coal,frame,radius,.015)
	disk(parent,tin,frame*CF(0,0,.01),radius*.72,.012)
	block(parent,"Slot",iron,frame*CF(0,0,.017)*A(0,0,-.58),V(radius,.005,.003))
end

local function shell(parent,frame,w,h,d,cut,color,material)
	-- Thin plates meet at a bevel. No unions or runtime mesh permissions needed.
	local function slab(f,size)
		block(parent,"Enamel",color,f,size,material or ceramic)
	end
	slab(frame,V(w-2*cut,h,d))
	slab(frame,V(w,h-2*cut,d-.001))
	for _,x in {-1,1} do
		-- The lower seam is normally hidden beneath the gauntlet.
		slab(frame*CF(x*(w/2-cut),h/2-cut,0)*A(0,0,pi/4),V(cut*1.414,cut*1.414,d-.001))
	end
end

local function group(parent,name)
	local m=Instance.new("Model")
	m.Name=name
	local root=block(m,"Pivot",coal,CF(),V(.01,.01,.01))
	root.Transparency=1
	m.PrimaryPart=root
	m.Parent=parent
	return m
end

-- The hands and cuffs are separate pivot groups, so a reload can animate
-- the left hand independently without Motor6Ds, uploads, or an Animator.
local function arm(m,side,reach,armor,glow)
	local left = side < 0
	local hand = if left then V(-.12,-.31,-reach) else V(.082,-.28,.165)
	local wrist = hand + (if left then V(-.14,-.025,.19) else V(.08,-.055,.14))
	local elbow = if left then V(-1.34,-.63,.70) else V(.79,-.59,.96)
	local palm = CF(hand)*A(if left then -.10 else -.28,side*.11,if left then .30 else -.12)
	local radius=if armor then .228 else .173
	local sleeveColor=if armor then iron else rgb(71,83,73)
	local frame=CF(wrist,2*wrist-elbow)
	local len=(elbow-wrist).Magnitude
	disk(m,sleeveColor,frame*CF(0,0,len*.5),radius,len,if armor then metal else cloth)
	disk(m,rubber,frame*CF(0,0,.085),radius+.02,.19)
	for n=1,3 do
		disk(m,if armor then brass else umber,frame*CF(0,0,n*.062-.042),radius+.025,.049)
	end
	for n=1,3 do
		disk(m,sleeveColor,frame*CF(0,0,.23+.10*n)*A(.025*n,0,0),radius+.01+.004*n,.085,if armor then metal else cloth)
	end
	if left then
		-- Layered leather patch breaks up the long foreshortened sleeve.
		local patch=frame*CF(0,radius+.007,.661)
		block(m,"Patch",umber,patch,V(.19,.038,.457),cloth)
		block(m,"Lining",hide,patch*CF(0,.013,0),V(.161,.028,.391),cloth)
		disk(m,rubber,frame*CF(0,0,.678),radius+.041,.11,cloth)
		disk(m,hide,frame*CF(0,0,.676),radius+.044,.071,cloth)
		block(m,"Clasp",brass,patch*CF(0,.047,.016),V(.128,.033,.101))
		block(m,"Clasp",umber,patch*CF(0,.069,.016),V(.073,.013,.061))
		disk(m,sleeveColor,frame*CF(0,0,.971)*A(.04,0,0),radius+.036,.134,cloth)
		disk(m,sleeveColor,frame*CF(0,0,1.09)*A(.08,0,0),radius+.018,.095,cloth)
		-- Brass-framed salvager's navigation dial, enamel tick marks and a needle.
		local face = frame*CF(0,radius+.02,.154)*A(-1.12,0,.26)
		disk(m,coal,face,.133,.053)
		disk(m,brass,face*CF(0,0,.027),.121,.031)
		disk(m,iron,face*CF(0,0,.045),.104,.014)
		for i=1,8 do
			block(m,"Tick",i%2==0 and bone or amber,face*A(0,0,i*tau/8)*CF(0,.083,.055),V(.008,.020,.005),ceramic)
		end
		block(m,"Needle",glow,face*A(0,0,-.67)*CF(0,.022,.06),V(.009,.108,.007),neon)
		disk(m,buff,face*CF(0,0,.065),.016,.009)
	end
	if armor then
		shell(m,frame*CF(0,.193,.37),.38,.11,.67,.042,brass)
		for n=1,3 do
			block(m,"Brace",glow,frame*CF(-.03,.25,.245+n*.06),V(.19,.01,.022),neon)
		end
	end
	block(m,"Glove",rubber,palm,V(.25,.205,.303),cloth,Enum.PartType.Ball)
	block(m,"Palm",hide,palm*CF(0,-.028,0),V(.221,.129,.26),cloth)
	block(m,"Back",if armor then tin else umber,palm*CF(side*.078,.018,0),V(.104,.146,.245),if armor then metal else cloth)
	for i=0,3 do
		local f = if left then palm*CF(.095,.04,-.096+i*.064)*A(.07,0,.39)
			else palm*CF(-.091,.098-.056*i,-.09)*A(.06,-.30,0)
		block(m,"Knuckle",if armor then iron else rubber,f,V(.166,.066,.061),if armor then metal else cloth)
		block(m,"Stitch",if armor then brass else hide,f*CF(-.028,.022,.002),V(.043,.026,.052),ceramic)
	end
	block(m,"Thumb",if armor then iron else hide,palm*CF(side*.079,.09,-.01)*A(.26,-side*.4,.08),V(.092,.101,.262),cloth,Enum.PartType.Ball)
end

function Rig.new(id,armored)
	local paint,glow,len,w,h,reach=table.unpack(designs[id])
	local folder=Instance.new("Folder")
	folder.Name="Dryline · First person"
	local m=group(folder,"Chassis")
	local spin=group(folder,"Dynamo")
	local left=group(folder,"Gauntlet.L")
	local right=group(folder,"Gauntlet.R")
	arm(left,-1,reach,armored,glow)
	arm(right,1,reach,armored,glow)
	local rear=if id==1 then .28 else .365
	local wheel=CF(({0,-.041,-.138,0,.027})[id],-.008,rear+.015)
	local function bar(color,x,y,z,width,height,depth,material,angle)
		return block(m,"Inlay",color,CF(x,y,z)*A(0,0,angle or 0),V(width,height,depth),material)
	end
	local function circle(color,z,radius,depth,material)
		return disk(m,color,CF(0,0,z),radius,depth,material)
	end
	-- Worn insulating grip, back hub, layered bevels, inlaid brass.
	bar(rubber,0,-.238,.083,.164,.28,.168,cloth).CFrame=CF(0,-.238,.083)*A(-.34,0,0)
	local front=-reach-.115
	local mid=(front+rear)*.5
	local chassisLen=rear-front
	shell(m,CF(0,0,mid),w,h*2,chassisLen,.042,iron,metal)
	shell(m,CF(0,.003,mid+.021),w+.012,h*2+.006,chassisLen-.135,.044,paint)
	shell(m,CF(0,0,rear-.022),w+.019,h*2+.01,.055,.045,coal,metal)
	bar(coal,0,h+.01,mid,.158,.019,chassisLen-.15)
	bar(brass,0,h+.021,mid,.125,.008,chassisLen-.165)
	for n=1,5 do
		local z=rear-.106-n*.05
		bar(coal,0,h+.03,z,.137,.017,.023)
		bar(tin,0,h+.039,z,.126,.005,.009)
	end
	for _,s in {-1,1} do
		local x=s*(w*.5+.009)
		bar(brass,x,.023,mid,.017,.087,chassisLen-.157)
		bar(bone,x+s*.008,.036,mid,.006,.049,chassisLen-.19,ceramic)
		bar(coal,x+s*.011,-.065,mid,.01,.047,chassisLen-.18)
		bar(glow,x+s*.017,-.063,mid,.01,.012,chassisLen-.207,neon)
		bolt(m,CF(x+s*.016,.012,rear-.10)*A(0,s*pi*.5,0),.026)
		bolt(m,CF(x+s*.016,.012,front+.107)*A(0,s*pi*.5,0),.026)
		bolt(m,CF(s*(w*.5-.047),-.107,rear+.009),.019)
		bar(iron,s*.095,h+.022,rear-.015,.054,.077,.058)
		bar(glow,s*.095,h+.047,rear+.016,.027,.018,.006,neon)
	end
	-- Compact animated dial with rotating sunburst and a five-segment charge meter.
	local rad=({.12,.119,.113,.139,.168})[id]
	disk(m,brass,wheel,rad,.038)
	disk(m,coal,wheel*CF(0,0,.021),rad*.91,.012)
	disk(spin,iron,CF(0,0,.033),rad*.78,.011)
	for i=1,6 do
		local f=A(0,0,i*pi/3)*CF(0,rad*.535,.042)*A(0,0,.33)
		block(spin,"Vaned sun",if i%2==0 then glow else buff,f,V(rad*.14,rad*.39,.01),if i%2==0 then neon else metal)
	end
	disk(spin,bone,CF(0,0,.046),rad*.251,.019)
	disk(spin,glow,CF(0,0,.058),rad*.142,.008,neon)
	local cells={}
	for i=-2,2 do
		cells[i+3]=bar(glow,.036*i,h-.023,rear+.01,.028,.016,.006,neon)
	end
	circle(coal,-(len+reach)*.5,h*.7,len-reach)
	bar(iron,0,-h-.012,-reach,w*.72,.096,.32)

	if id==1 then
		-- Ember: stubby ceramic pulse lantern with a recessed copper sun.
		circle(brass,-.558,.198,.29)
		for i=1,3 do circle(iron,-.43-i*.067,.205,.022) end
		disk(m,brass,CF(-.18,0,-.544)*A(0,-pi/2,0),.108,.035)
		disk(m,glow,CF(-.202,0,-.544)*A(0,-pi/2,0),.06,.014,neon)
		circle(bone,-.824,.14,.236,ceramic)
		circle(coal,-.967,.128,.132)
		circle(glow,-.986,.131,.019,neon)
	elseif id==2 then
		-- Rattler: tapered teal spine, cooling fins and suspended power cell.
		shell(m,CF(-.228,.049,-.37),.116,.333,.864,.037,paint)
		for i=0,4 do
			bar(iron,-.22,.22,-.087-.129*i,.127,.063,.073,metal,.21)
			bar(glow,-.215,.254,-.087-.129*i,.075,.012,.033,neon,.21)
		end
		bar(iron,.134,0,rear+.013,.091,.255,.045)
		for i=-1,1 do
			bar(coal,.134,.065*i,rear+.041,.067,.046,.026)
			bar(if i>=0 then glow else amber,.134,.065*i,rear+.056,.037,.013,.009,neon)
		end
		bar(paint,-.011,-.153,rear+.023,.198,.039,.052,ceramic)
		shell(m,CF(0,-.035,-1.155),.303,.297,.52,.049,coal)
		for i=0,5 do
			local z=-1.015-i*.071
			shell(m,CF(0,-.032,z),.326,.327,.041,.057,if i%2==1 then paint else iron,metal)
			bar(glow,-.091,.141,z,.081,.012,.027,neon)
		end
		for i=0,2 do bar(bone,-w*.5-.01,.094,-.445+i*.07,.016,.062,.034,ceramic) end
		circle(brass,-1.48,.11,.16)
		circle(coal,-1.634,.097,.23)
		circle(glow,-1.59,.102,.04,neon)
		shell(m,CF(0,-.306,-.375)*A(.20,0,0),.286,.38,.32,.043,iron)
		bar(brass,0,-.456,-.397,.303,.088,.333)
	elseif id==3 then
		-- Sundog: linked side-by-side amber glass capacitors.
		local lens=CF(.138,-.008,rear+.016)
		disk(m,brass,lens,.113,.046)
		disk(m,coal,lens*CF(0,0,.029),.089,.025)
		disk(m,paint,lens*CF(0,0,.041),.068,.024,ceramic)
		disk(m,glow,lens*CF(0,0,.053),.042,.012,neon)
		bar(buff,0,-.015,rear+.037,.036,.172,.036)
		for _,s in {-1,1} do
			disk(m,iron,CF(.188*s,.155,-.406),.096,1.478)
			disk(m,brass,CF(.188*s,.155,.328),.091,.056)
			disk(m,umber,CF(.188*s,.155,.359),.061,.019)
			disk(m,glow,CF(.188*s,.155,.372),.032,.009,neon)
			for i=0,2 do
				disk(m,brass,CF(.188*s,.155,-i*.306),.1,.059)
			end
		end
		shell(m,CF(0,-.083,-1.334),.494,.179,.58,.037,umber,Enum.Material.Wood)
		for _,s in {-1,1} do
			local function cap(c,z,r,d,mat)
				disk(m,c,CF(.124*s,.022,z),r,d,mat)
			end
			cap(iron,-1.49,.122,.92)
			cap(brass,-1.35,.125,.475)
			for i=0,5 do cap(if i==3 then glow else coal,-1.151-i*.072,.13,.026,if i==3 then neon else metal) end
			cap(tin,-1.84,.136,.21)
			cap(coal,-1.922,.144,.041)
			bar(brass,s*.24,.145,-.416,.065,.057,.991,metal,s*.56)
		end
		disk(m,coal,CF(-.297,.009,-.686)*A(0,-pi/2,0),.142,.084)
		disk(m,buff,CF(-.34,.009,-.686)*A(0,-pi/2,0),.113,.013)
	elseif id==4 then
		-- Arcwell: floating induction rings around a bright cyan plasma strand.
		disk(m,glow,CF(0,-.008,rear+.007),.156,.024,neon)
		for _,s in {-1,1} do
			local f=CF(.232*s,.054,.113)*A(0,0,-s*.258)
			shell(m,f,.115,.454,.437,.029,bone)
			block(m,"Channel",iron,f*CF(0,.023,.224),V(.056,.307,.018))
			block(m,"Ribbon",glow,f*CF(0,.051,.237),V(.023,.213,.013),neon)
			for i=0,3 do
				local rib=CF(.215*s,.133,-.257-.142*i)*A(0,0,-s*.63)
				block(m,"Cooling vane",if i%2==0 then paint else iron,rib,V(.077,.342,.09))
				block(m,"Pulse",glow,rib*CF(0,.169,0),V(.078,.019,.09),neon)
			end
		end
		circle(glow,-1.443,.141,1.09,neon)
		for i=0,6 do
			local z=-1.016-i*.137
			local r=.18+math.sin(i*.51)*.049
			circle(if i%2==0 then paint else iron,z,r,.079)
			circle(brass,z+.028,r+.004,.024)
		end
		circle(tin,-1.969,.169,.15)
		for _,s in {-1,1} do
			bar(coal,.215*s,.036,-1.46,.08,.074,1.13)
			bar(glow,.215*s,.079,-1.46,.026,.013,1.07,neon)
			shell(m,CF(.243*s,-.028,-.42),.098,.281,.67,.028,bone)
		end
	elseif id==5 then
		-- Zenith: freight-grade gold casing and vaulted black induction crown.
		for _,s in {-1,1} do
			local guard=CF(.313*s,.02,rear-.108)
			shell(m,guard,.139,.547,.298,.035,paint)
			for n=-1,1 do
				block(m,"Caution",coal,guard*CF(0,n*.106,.155)*A(0,0,s*.58),V(.141,.047,.016))
			end
			bolt(m,guard*CF(0,.211,.155),.031)
			bar(iron,.217*s,.275,-.182,.095,.08,.928)
		end
		for n=0,3 do bar(brass,-.186,-.104+.063*n,rear+.012,.064,.03,.021) end
		circle(coal,-1.654,.27,.891)
		circle(paint,-1.562,.281,.47,ceramic)
		circle(iron,-2.172,.217,.395)
		for i=0,3 do circle(if i==1 then glow else brass,-1.847-i*.078,.27,.035,if i==1 then neon else metal) end
		for _,s in {-1,1} do
			shell(m,CF(.341*s,-.018,-.532),.15,.436,1.15,.057,iron)
			for i=0,5 do
				bar(if i%2==0 then paint else coal,.346*s,.204,-i*.079-.123,.070,.02,.044,ceramic)
			end
			bar(glow,.348*s,.018,.049,.075,.217,.012,neon)
		end
		circle(iron,-1.352,.306,.118)
	end
	bar(coal,0,h+.041,front,.031,.053,.035)
	bar(glow,0,h+.066,front+.021,.019,.019,.009,neon)

	local tip=block(m,"Flash",glow,CF(0,0,-len-.018),V(.01,.01,.01))
	tip.Transparency=1
	local light=Instance.new("PointLight")
	light.Brightness=0
	light.Color=glow
	light.Range=8
	light.Parent=tip
	-- A soft local fill keeps the near silhouette legible during a blackout.
	local fill=block(m,"Rim",bone,CF(-.55,.67,.54),V(.01,.01,.01))
	fill.Transparency=1
	local rim=Instance.new("PointLight")
	rim.Brightness=.49
	rim.Color=rgb(255,216,168)
	rim.Range=2.7
	rim.Parent=fill
	Relics.attach(m,id)

	return {
		folder=folder, core=m, left=left, right=right, spin=spin, wheel=wheel,
		color=glow, tip=tip, light=light, cells=cells, height=h, length=len,
	}
end

return Rig
