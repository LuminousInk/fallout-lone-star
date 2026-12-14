--!nonstrict
-- Dryline County. Hand-built architectural kits; landscape noise is stable across saves.
local World = {}
local editPreview=false
local V, F, A, C = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local M = Enum.Material
local metal, rust, panel, stone, wood, neon = M.Metal, M.CorrodedMetal, M.DiamondPlate, M.Concrete, M.WoodPlanks, M.Neon
local pi, rad = math.pi, math.rad
local angle = function(deg) return A(0,rad(deg),0) end
-- Use the same inexpensive integer generator for Studio preview and running game.
-- Scope it to this map so loading the world never changes gameplay loot rolls.
local terrainSeed=19460920
local function n(lo,hi)
	terrainSeed=terrainSeed*48271%2147483647
	return lo+(hi-lo)*(terrainSeed/2147483647)
end
local function pick(lo,hi) return math.floor(n(lo,hi+1)) end
local dark, steel, teal, aqua = C(42,43,39), C(87,90,80), C(35,91,89), C(102,164,151)
local brick, copper, chalk, dust = C(139,59,42), C(175,91,48), C(225,204,163), C(157,132,103)
local gold, flame, glow, bone = C(228,164,59), C(255,112,41), C(255,200,109), C(255,235,197)
local function shade(col,d) return Color3.new(col.R*d,col.G*d,col.B*d) end
local function model(parent,name)
	local o = Instance.new("Model")
	o.Name=name
	o.Parent=parent
	return o
end

local function shape(m,cf,s,col,mat,collide,kind)
	local p = Instance.new(if kind=="Wedge" then "WedgePart" else "Part")
	p.Name=mat.Name
	p.Size=s
	p.CFrame=cf
	p.Anchored=true
	p.Material=mat
	p.Color=col
	p.TopSurface=Enum.SurfaceType.Smooth
	p.BottomSurface=Enum.SurfaceType.Smooth
	p.CanTouch=false
	p.CanCollide=collide==true
	p.CanQuery=collide==true
	p.CastShadow=mat~=neon and s.X+s.Y+s.Z>4.4
	if kind=="Drum" then p.Shape=Enum.PartType.Cylinder end
	p.Parent=m
	return p
end
local function tube(m,cf,h,d,col,mat,solid)
	return shape(m,cf*A(0,0,pi/2),V(h,d,d),col,mat,solid,"Drum")
end
local function beam(m,p,q,w,col,mat,solid)
	local delta=q-p
	local up=if math.abs(delta.Unit.Y)<.99 then V(0,1,0) else V(1,0,0)
	return shape(m,CFrame.lookAt((p+q)/2,q,up),V(w,w,delta.Magnitude),col,mat,solid)
end
local function pointlight(p,range,intensity,col)
	local light=Instance.new("PointLight")
	light.Color=col
	light.Range=range
	light.Brightness=intensity
	light.Shadows=false
	light.Parent=p
end
local function mark(p,str,col,font)
	local gui=Instance.new("SurfaceGui")
	gui.Name="Lettering"
	gui.Face=Enum.NormalId.Back
	local width=math.clamp(175*p.Size.X/p.Size.Y,124,580)
	gui.CanvasSize=Vector2.new(width,math.clamp(width*p.Size.Y/p.Size.X,45,148))
	gui.LightInfluence=.31
	gui.Brightness=1.45
	gui.MaxDistance=280
	gui.Parent=p
	local tx=Instance.new("TextLabel")
	tx.Size=UDim2.fromScale(.94,.89)
	tx.Position=UDim2.fromScale(.03,.055)
	tx.BackgroundTransparency=1
	if not editPreview then tx.Font=font or Enum.Font.GothamBlack end
	tx.TextScaled=true
	tx.TextColor3=col
	tx.Text=str
	tx.Parent=gui
end
local function marquee(m,cf,w,h,str,bg,fg,framed)
	if framed then shape(m,cf*F(0,0,-.15),V(w+.38,h+.38,.35),dark,rust) end
	local p=shape(m,cf,V(w,h,.18),bg,metal)
	mark(p,str,fg)
	if framed then
		for i=-1,1,2 do
			shape(m,cf*F(0,i*(h/2-.08),.1),V(w,.085,.065),fg,metal)
		end
	end
	return p
end
local function wire(m,p,q,sag,lit)
	local function at(t) return p:Lerp(q,t)-V(0,4*t*(1-t)*sag,0) end
	for i=1,8 do
		local b=at(i/8)
		beam(m,at((i-1)/8),b,.07,dark,metal)
		if lit and i<8 then
			shape(m,F(b)*F(0,-.13,0),V(.12,.27,.12),dark,metal)
			local bulb=tube(m,F(b)*F(0,-.345,0),.27,.24,if i%3==1 then flame else glow,neon)
			if i==4 then pointlight(bulb,16,.78,glow) end
		end
	end
end
local function dustMotes(parent,extent,count)
	local fx=Instance.new("ParticleEmitter")
	fx.Texture="rbxasset://textures/particles/smoke_main.dds"
	fx.Color=ColorSequence.new(C(196,143,98),C(237,199,144))
	fx.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.35,.845),NumberSequenceKeypoint.new(1,1)})
	fx.Size=NumberSequence.new(extent*.55,extent)
	fx.Rate=count
	fx.Speed=NumberRange.new(4,9)
	fx.EmissionDirection=Enum.NormalId.Right
	fx.SpreadAngle=Vector2.new(6,5)
	fx.Lifetime=NumberRange.new(4,7)
	fx.Rotation=NumberRange.new(0,360)
	fx.RotSpeed=NumberRange.new(-12,12)
	fx.Parent=parent
end

local function ambience()
	local l=game:GetService("Lighting")
	l.GlobalShadows=true
	l.ShadowSoftness=.27
	l.GeographicLatitude=24
	l.Ambient=C(70,64,67)
	l.OutdoorAmbient=C(113,112,119)
	l.Brightness=2.85
	l.ColorShift_Top=C(255,227,189)
	l.ColorShift_Bottom=C(90,57,35)
	l.EnvironmentDiffuseScale=.48
	l.EnvironmentSpecularScale=.62
	l.ExposureCompensation=-.07
	-- LightingStyle is studio-only on some engine versions.
	pcall(function() l.LightingStyle=Enum.LightingStyle.Realistic end)
	local function effect(cls,root,props)
		local effect=root:FindFirstChildOfClass(cls) or Instance.new(cls)
		for key,value in pairs(props) do effect[key]=value end
		effect.Parent=root
	end
	effect("Atmosphere",l,{Density=.416,Offset=.055,Color=C(226,208,181),Decay=C(149,108,92),Glare=.34,Haze=2.56})
	effect("SunRaysEffect",l,{Intensity=.059,Spread=.67})
	effect("BloomEffect",l,{Intensity=.26,Threshold=1.48,Size=19})
	effect("ColorCorrectionEffect",l,{Contrast=.057,Saturation=-.13,TintColor=C(255,247,237)})
	effect("Clouds",workspace.Terrain,{Cover=.37,Density=.39,Color=C(239,217,197)})
	workspace.GlobalWind=V(7,0,2)
end

-- The town grew around an old elevated standpipe. The upper tank has three shell courses
-- and a double-railed maintenance catwalk. A siren mast crowns its conical roof.
local function station(root)
	local m=model(root,"Dryline Station")
	local hub=shape(m,F(0,4.75,0),V(10.6,9.5,9.5),teal,metal,true)
	hub.Name="Pump House"
	m.PrimaryPart=hub
	tube(m,F(0,.25,0),.5,18,steel,stone,true)
	tube(m,F(0,.31,0),.56,15,dust,stone)
	for i=0,7 do
		local frame=angle(45*i+22.5)
		local f=frame*F(0,0,7.66)
		tube(m,f*F(0,.68,0),1.36,1.75,dust,stone,true)
		tube(m,f*F(0,6.44,0),10.4,.62,dark,metal,true)
		for _,y in {1.53,8.24,11.22} do tube(m,f*F(0,y,0),.44,.78,copper,rust) end
		beam(m,(f*F(0,8.2,0)).Position,(f*F(0,11.4,-3.2)).Position,.35,steel,rust)
		if i~=3 and i~=7 then
			local g=angle(45*(i+1)+22.5)*F(0,0,7.66)
			for _,s in {-1,1} do beam(m,(f*F(0,6+s*4,0)).Position,(g*F(0,6-s*4,0)).Position,.24,copper,rust) end
		end
	end
	-- Door, inset louvres, weathered enamel panels.
	for _,s in {-1,1} do
		shape(m,F(1.33*s,3.85,4.84),V(2.58,6.56,.27),dark,metal)
		shape(m,F(1.33*s,3.9,5.01),V(2.35,6.2,.14),steel,panel)
		for j=1,4 do shape(m,F(1.33*s,2+j*.32,5.13),V(1.8,.11,.12),dark,metal) end
		shape(m,F(.42*s,4.15,5.2),V(.08,.76,.16),chalk,metal)
		shape(m,F(3.92*s,4.87,4.85),V(1.86,7.98,.17),aqua,metal)
		marquee(m,F(3.92*s,5.25,5),1.68,1.68,if s==1 then "07" else "✦",teal,bone,false)
		local light=tube(m,F(s*4.02,7.73,5.3),.48,.64,glow,neon)
		pointlight(light,14,1.6,glow)
		for i=0,2 do
			local cf=F(s*(5.62+i*.59),4.55,-.6+i*1.6)
			tube(m,cf,8.35,.46,if i==0 then gold else copper,rust)
			tube(m,cf*F(0,-.68,0),.29,.65,dark,metal)
		end
	end
	marquee(m,F(0,7.85,5.11),5.72,.93,"WATER   /   DIST. 07",brick,bone,false)
	for _,y in {9.18,11.12,11.8} do tube(m,F(0,y,0),.36,if y==9.18 then 14 else 19.5,dark,rust,true) end
	tube(m,F(0,11.44,0),.51,18.8,gold,panel)
	tube(m,F(0,13.15,0),2.55,13.97,steel,metal,true)
	tube(m,F(0,19.41,0),11,16.12,teal,metal,true)
	tube(m,F(0,22.3,0),3.6,16.25,aqua,metal)
	tube(m,F(0,14.75,0),1.09,16.22,copper,rust)
	for _,h in {14.16,15.26,20.46,24.08,24.94} do tube(m,F(0,h,0),.21,16.56,dark,rust) end
	for j=1,32 do
		local f=angle(j*11.25)
		local colour=if j%4==0 then copper else steel
		shape(m,f*F(0,19.41,8.085),V(.11,10.9,.15),colour,rust)
		for _,y in {13.08,14.35} do
			shape(m,f*F(0,y,9.25),V(1.94,.11,.11),if y>14 then gold else dark,metal)
		end
		if j%2==0 then shape(m,f*F(0,13.26,9.22),V(.13,2.72,.13),dark,metal) end
		if j%3==1 then
			local length=n(.35,2.6)
			shape(m,f*F(.15,24-length*.5,8.14),V(.23,length,.07),copper,rust)
		end
	end
	for i=0,8 do tube(m,F(0,25.26+.28*i,0),.32,17.25-i*1.89,if i==0 then dark else brick,rust) end
	tube(m,F(0,30.46,0),6.07,.27,dark,metal)
	for _,h in {30.81,32.29} do shape(m,F(0,h,0),V(3.42,.12,.12),steel,metal) end
	tube(m,F(0,33.7,0),.6,.47,C(255,48,18),neon)
	for _,s in {-1,1} do
		local h=18.9
		shape(m,F(7.15+s*.92,h,5.2),V(.13,14.8,.14),dark,metal)
	end
	for i=0,18 do shape(m,F(7.15,11.9+i*.78,5.2),V(1.94,.1,.16),gold,metal) end

	-- The station mark is legible on the approach from both roads.
	for _,heading in {0,180} do
		local f=angle(heading)
		marquee(m,f*F(0,17.91,8.34),15,4.32,"D R Y L I N E",teal,bone,true)
		marquee(m,f*F(0,14.89,8.75),11.39,1.96,"S  T  A  T  I  O  N",brick,glow,true)
		marquee(m,f*F(0,22.55,8.45),4.27,4.16,"",brick,glow,true)
		local badge=f*F(0,22.55,8.62)
		for i=0,4 do
			local tip=badge*A(0,0,2*pi*i/5)
			for _,s in {-1,1} do
				shape(m,tip*F(.24*s,1.13,0)*A(0,0,-s*pi/2)*A(0,s*pi/2,0),
					V(.14,.53,1.46),glow,neon,false,"Wedge")
			end
		end
		tube(m,badge*A(pi/2,0,0),.15,1.25,glow,neon)
		for s=-1,1,2 do
			for k=1,3 do
				shape(m,f*F(s*(4.73-.28*k),23.73-.61*k,8.26),V(4.67-.6*k,.24,.17),glow,neon)
			end
			local lamp=shape(m,f*F(s*5.76,20.75,8.99),V(1.64,.21,.65),bone,neon)
			pointlight(lamp,9,.74,glow)
			shape(m,f*F(s*5.76,20.94,8.84),V(2.04,.27,1.43),dark,metal)
		end
	end
	return m
end


local sites={
	{ -190,-100,"RUSTWATER" },
	{ 155,-180,"GALLERIA" },
	{ -300,120,"BLACKGLASS" },
	{ 220,110,"COPPERHEAD" },
	{ -95,-300,"CARRION" },
	{ 40,310,"FACILITY 19" },
}
local function mapFloor()
	-- Sample the geological layers in 192-stud tiles to avoid a large allocation.
	-- A half-occupied top cell keeps the smooth terrain surface at Y~0.016.
	-- A full top cell would bury road markings and raise stations two studs.
	local t=workspace.Terrain
	t:SetMaterialColor(M.Sand,C(154,106,79))
	t:SetMaterialColor(M.Sandstone,C(172,109,75))
	t:SetMaterialColor(M.Ground,C(169,121,92))
	t:SetMaterialColor(M.Rock,C(122,86,70))
	t:SetMaterialColor(M.Slate,C(169,122,89))
	t:SetMaterialColor(M.Mud,C(143,94,65))
	t:FillBlock(F(0,-16,0),V(1792,24,1792),M.Sandstone)
	for x0=-144,96,48 do
		for z0=-144,96,48 do
			local region=Region3.new(V(x0*4,-8,z0*4),V((x0+48)*4,0,(z0+48)*4))
			local mats,dens={},{}
			local skin=table.create(48,.5)
			for x=1,48 do
				local a,b={},{}
				for z=1,48 do
					local u,v=x+x0,z+z0
					local e=math.noise(u/12,v/14,74.91)+.51*math.noise(u/3.1,v/4.8,913.27)
					local dist=u*u+v*v
					a[z]=if e>.33 then M.Sandstone elseif e>.03 then M.Sand elseif e>-.22 then M.Ground elseif e>-.42 or dist <625 then M.Slate else M.Mud
					b[z]=1
				end
				mats[x]={a,a}
				dens[x]={b,skin}
			end
			t:WriteVoxels(region,4,mats,dens)
		end
	end
	-- Safety boundary beyond the outcrops. The playable map has no visible seams.
	local boundary=model(workspace.Frontier,"Outer rim")
	for i=0,3 do
		local wall=shape(boundary,angle(i*90)*F(0,90,475),V(962,197,8),dust,stone,true)
		wall.Transparency=1
		wall.CastShadow=false
	end
end

local function rockwork(m,cf,sx,h,sz,col,solid)
	local tilt=A(n(-.13,.13),n(-.35,.35),n(-.21,.21))
	if h<4 then
		shape(m,cf*F(-sx*.09,h*.28,0)*tilt*A(0,-pi*.5,0),V(sz,h*1.14,sx*.72),col,M.Sandstone,solid,"Wedge")
		shape(m,cf*F(sx*.29,h*.29,0)*tilt*A(0,pi*.5,0),V(sz*.88,h*1.12,sx*.83),shade(col,1.08),M.Sandstone,solid,"Wedge")
	else
		-- Talus fans, sandstone shards and an exposed capstone.
		shape(m,cf*F(0,h*.22,0)*tilt,V(sx*.71,h*1.14,sz*.71),col,M.Sandstone,solid)
		shape(m,cf*F(-sx*.23,h*.19,0)*tilt*A(0,pi*.5,0),V(sz*.92,h*1.21,sx*.82),shade(col,.86),M.Sandstone,solid,"Wedge")
		shape(m,cf*F(sx*.31,h*.21,0)*tilt*A(0,-pi*.5,0),V(sz*.73,h*1.08,sx*.75),shade(col,1.09),M.Sandstone,solid,"Wedge")
		shape(m,cf*F(0,h*.12,sz*.29)*tilt*A(-.05,pi,.04),V(sx*.95,h*.84,sz*.92),shade(col,.94),M.Sandstone,solid,"Wedge")
		shape(m,cf*F(.04*sx,h*.76,0)*tilt,V(.61*sx,h*.18,sz*.66),shade(col,1.17),M.Sandstone,solid)
	end
end
local function cliffs(parent,cf,w,h,depth)
	local m=model(parent,"Caliche escarpment")
	local shift=pick(-10,9)
	local col=C(179+shift,99+shift,72+shift)
	local layers={.35,.54,.60,.82,.88,.95,1}
	local tones={.9,1.02,.76,1.02,1.21,1.03,1.12}
	local prev=0
	for index,y in layers do
		local width=w*(1-y*.37)
		local dep=depth*(1-y*.34)
		local at=(prev+y)*.5*h
		local tall=(y-prev)*h+1
		local color=shade(col,tones[index])
		shape(m,cf*F(0,at,0)*angle(n(-4,4)),V(width,tall,dep),color,M.Sandstone,true)
		shape(m,cf*F(-.25*width,at,-dep*.05)*angle(24+n(-5,5)),V(width*.65,tall,dep*.88),shade(color,.91),M.Sandstone,true)
		if index==3 or index==5 or index==7 then
			shape(m,cf*F(0,at+tall*.4,dep*.06)*A(.013,.01,-.011),V(width*1.065,h*.014,dep*1.11),shade(color,if index==5 then 1.13 else .78),M.Sandstone,true)
		end
		prev=y
	end
	-- Vertical runoff cuts and a talus field at the base.
	for i=1,6 do
		local localX=(i-3.5)*.142*w
		local h1=h*n(.28,.81)
		shape(m,cf*F(localX,h1/2,.352*depth)*A(rad(-8),n(-.32,.32),n(-.14,.14)),V(w*n(.09,.18),h1,depth*.19),shade(col,n(.87,1.04)),M.Sandstone,true)
		rockwork(m,cf*F(localX,0,n(.34,.54)*depth),w*n(.16,.32),h*n(.17,.32),depth*.34,shade(col,.92),true)
	end
end

local function highDesert(root)
	local m=model(root,"Red River watershed")
	for i=0,22 do
		local a=(i+n(-.19,.19))*360/23
		local r=n(520,555)
		local f=angle(a)*F(0,-6,-r)
		local h=if i%3==2 then n(19,34) else n(49,121)
		cliffs(m,f,n(124,214),h,n(123,163))
		if i%3==0 then
			cliffs(m,f*F(-36,0,-52),n(49,95),h+n(36,74),n(68,139))
		end
	end
	for _,s in {{-376,-303,100,107,110},{366,-220,120,128,116},{328,321,139,79,147},{-220,329,144,97,120},{-116,233,83,42,92},{350,8,123,84,133},{-335,-21,84,54,95},{23,-216,63,37,57}} do
		local x,z,w,h,d=table.unpack(s)
		cliffs(m,CFrame.lookAt(V(x,-1,z),V(0,-1,0)),w,h,d)
	end
end

local function desertPlant(parent,cf,s)
	local state=pick(1,10)
	local m=model(parent,"Desert scrub")
	if state==1 or state==2 then
		m.Name="Saguaro"
		local col=if state==1 then C(76,88,59) else C(77,103,76)
		tube(m,cf*F(0,3.6*s,0),7.2*s,1.1*s,col,M.Grass)
		for _,i in {-1,1} do
			local h=n(2.2,4.4)
			local a=n(1.2,2.6)
			local f=cf*F(1.42*s*i,s*h,0)
			shape(m,f*F(-.67*s*i,0,0)*A(0,0,i*.27),V(1.94*s,.75*s,.76*s),col,M.Grass)
			tube(m,f*F(0,(a/2+.18)*s,0),a*s,s*.81,col,M.Grass)
		end
	elseif state==3 then
		m.Name="Mesquite"
		local trunk=C(83,62,46)
		shape(m,cf*F(0,3*s,0)*A(.05,.04,.16),V(.83*s,6.1*s,.8*s),trunk,M.Wood)
		for j=1,3 do
			local f=cf*angle(j*120)*F(-s,3.4*s,0)
			local tip=(f*F(3*s,3*s,0)).Position
			beam(m,f.Position,tip,.37*s,trunk,M.Wood)
			if j==1 or n(0,1)>.3 then
				shape(m,F(tip)*A(.13,n(0,pi),-.08),V(4.5*s,2.6*s,4*s),C(109,105,65),M.LeafyGrass)
			end
		end
	else
		local grass=if state<=6 then C(132,133,80) else C(198,154,92)
		local l=n(1.45,2.2)*s
		for j=1,4 do
			shape(m,cf*angle(90*j+n(-18,18))*F(0,l*.27,l*.18)*A(rad(n(25,64)),0,0),V(l*.27,l,l*.19),shade(grass,n(.8,1.08)),M.Grass,false,"Wedge")
		end
	end
end

local function nearRoad(x,z,pad)
	local a=V(x,0,z)
	for _,s in sites do
		local b=V(s[1],0,s[2])
		if (a-b).Magnitude<74 then return true end
		local t=math.clamp(a:Dot(b)/b:Dot(b),0,1)
		if (a-b*t).Magnitude<14+(pad or 0) then return true end
	end
	return false
end

local function scrubland(root)
	local m=model(root,"Brushland")
	for _=1,227 do
		local x,z=n(-412,412),n(-408,417)
		if x*x+z*z>94*94 and not nearRoad(x,z) then
			local cf=F(x,0,z)*angle(n(0,360))
			local r=n(.32,2.34)
			local big=r>2.09 and not nearRoad(x,z,19)
			if big then r*=3.6 end
			rockwork(m,cf,3.2*r,1.49*r,2.6*r,shade(C(158,103,73),n(.78,1.25)),big)
			for i=1,pick(1,3) do
				desertPlant(m,cf*F(n(-8,8),0,r*1.34+3*i)*angle(n(0,360)),n(.46,1.44))
			end
		end
	end
	for i=1,100 do
		local f=angle(n(0,360))*F(0,0,n(14,88))
		if math.abs(f.X)>7 and math.abs(f.Z)>7 then
			local s=n(.14,.71)
			shape(m,f*F(0,s*.086,0)*A(0,n(0,pi),.12),V(s*1.34,s*.42,s*.92),shade(dust,n(.65,1.21)),M.Sandstone)
			if i%4==0 then desertPlant(m,f*F(1,0,0),n(.24,.37)) end
		end
	end
	for j=1,17 do
		local p=angle(360*j/17)*F(0,1.4,n(72,225))
		local src=shape(m,p,V(11,1,7),chalk,stone)
		src.Transparency=1
		src.CastShadow=false
		dustMotes(src,n(14,24),.83)
	end
end

local function telegraph(m,f)
	shape(m,f*F(0,9,0),V(.67,18,.63),C(88,64,49),M.Wood,true)
	shape(m,f*F(0,16.5,0),V(6.1,.36,.42),dark,wood)
	for i=-1,1,2 do
		tube(m,f*F(i*2.33,17.04,0),.84,.47,teal,metal)
		beam(m,(f*F(0,14.7,0)).Position,(f*F(i*2.4,16.5,0)).Position,.16,dark,metal)
	end
end
local function trunkRoads(root)
	local roads=model(root,"County route 07")
	for j,s in sites do
		local x,z=s[1],s[2]
		local dist=V(x,0,z).Magnitude
		local road=CFrame.lookAt(V(0,0,0),V(x,0,z))
		local asphalt=j%2==0
		local nSteps=math.floor((dist-80)/23)
		local mat=if asphalt then M.Asphalt else M.Ground
		for k=1,nSteps do
			local halfWidth=n(6.68,7.4)
			local f=road*F(n(-.45,.45),.169+(k%2)*.009,-(59+23*k))*angle(n(-1,1))
			shape(roads,f,V(halfWidth*2,.09,23.39),shade(if asphalt then C(91,81,76) else C(156,109,77),n(.92,1.08)),mat)
			for _,side in {-1,1} do
				shape(roads,f*F(halfWidth*side,.004,0),V(n(.7,2.22),.11,22.5),shade(C(168,126,96),n(.89,1.02)),M.Pebble)
				shape(roads,f*F(side*(if asphalt then .34 else 3.2),.056,0),V(if asphalt then .16 else .82,.027,n(9,20)),if asphalt then C(183,142,67) else C(131,93,75),M.Sandstone)
			end
			if k%2==1 then
				local f1=road*F(-12,0,-(57+k*23))
				telegraph(roads,f1)
				if k>1 then wire(roads,(f1*F(-2.33,17.31,0)).Position,(f1*F(-2.33,17.31,46)).Position,2.1,false) end
			end
		end
		-- Two-sided enamel direction plates.
		local f=road*F(10.8,0,-78)*angle(-12)
		shape(roads,f*F(0,4,0),V(.34,8,.34),steel,rust,true)
		marquee(roads,f*F(0,6.8,.24),10.1,1.95,s[3],teal,bone,true)
		marquee(roads,f*F(0,4.9,.24),5.3,1.27,("↑  %d"):format(math.floor(dist-78)),brick,chalk,false)
		marquee(roads,f*F(0,6.8,-.43)*angle(180),10.1,1.95,"DRYLINE",teal,bone,false)
	end
end


-- Reusable storefront system. Open bays and the rooms behind them are walkable.
local function barrel(m,cf,col)
	tube(m,cf*F(0,1.51,0),3.02,2.07,col,rust,true)
	for i=0,2 do tube(m,cf*F(0,.12+1.39*i,0),.11,2.13,dark,metal) end
end
local function crates(m,cf,col)
	shape(m,cf*F(0,1.38,0),V(3.82,2.76,3.14),col,wood,true)
	for _,s in {-1,1} do
		shape(m,cf*F(s*1.42,1.43,0),V(.24,2.88,3.28),dark,metal)
	end
end
local function vent(m,cf,w,h)
	shape(m,cf,V(w,h,.43),dark,metal)
	for i=1,5 do shape(m,cf*F(0,(i-3)*h/5.56,.23)*A(-.35,0,0),V(w-.39,h*.15,.14),steel,metal) end
end
local function garage(root,cf,name,col,awning,broken)
	local m=model(root,name)
	-- corrugated garage body and roof
	local shell=if broken then shade(dust,.74) else shade(col,.83)
	shape(m,cf*F(0,5.91,-7.69),V(23.8,11.82,.62),shell,if broken then M.Brick else stone,true)
	for side=-1,1,2 do
		local wallHeight=if broken and side>0 then 5.95 else 11.82
		shape(m,cf*F(11.58*side,wallHeight*.5,0),V(.7,wallHeight,15.7),shell,stone,true)
		shape(m,cf*F(11.58*side,1.35,0),V(.92,2.7,15.86),col,if broken then M.Brick else panel,true)
		shape(m,cf*F(side*11.55,6,7.73),V(1.2,12.02,1.29),steel,metal,true)
		if not broken then
			shape(m,cf*F(side*11.77,11.97,0),V(.47,1.33,15.88),chalk,stone,true)
			shape(m,cf*F(side*11.96,7.1,1),V(.16,2.35,14),col,metal)
		end
	end
	if broken then
		shape(m,cf*F(-5.67,11.77,0)*A(0,0,-.055),V(12.03,.52,15.85),shade(dust,.68),stone,true)
		for i=1,7 do
			local x=1.09+i*1.29
			shape(m,cf*F(x,10.92-i*.23,-5.32)*A(n(-.6,.16),n(-.1,.1),n(-.69,.33)),V(1.6,.36,n(3,9)),steel,rust)
		end
	else
		shape(m,cf*F(0,12.05,0),V(24.3,.69,16.54),steel,panel,true)
		shape(m,cf*F(-6,13.81,-1.5),V(6.5,2.95,4.35),steel,rust,true)
		vent(m,cf*F(-6,13.81,.68),5.67,2.32)
		tube(m,cf*F(7.2,14.74,-4),5.27,1.73,dark,rust,true)
		tube(m,cf*F(7.2,17.6,-4),.49,2.36,copper,rust)
	end
	-- front door is open from x=1.2 to x=10.9
	shape(m,cf*F(-5.2,1.74,7.73),V(12.49,3.48,.49),col,if broken then M.Brick else stone,true)
	shape(m,cf*F(.59,6.14,7.69),V(.99,12.29,1.02),steel,metal,true)
	for i=1,3 do
		shape(m,cf*F(-11+i*2.81,6,7.73),V(.16,5.4,.28),dark,metal)
	end
	shape(m,cf*F(-5.2,6.08,7.75),V(12.47,.15,.32),dark,metal)
	shape(m,cf*F(-5.2,3.49,7.75),V(12.5,.1,.72),steel,metal)
	if not broken then
		local glass=shape(m,cf*F(-5.24,6.07,7.64),V(11.59,5.02,.1),C(89,146,138),M.Glass,true)
		glass.Transparency=.61
		glass.Reflectance=.12
	else
		for i=1,3 do
			shape(m,cf*F(-6.7,4.1+i*.75,8.12)*A(0,0,n(-.45,.45)),V(10,.63,.13),shade(C(129,89,61),n(.69,1.03)),wood)
		end
	end
	shape(m,cf*F(0,10.53,7.77),V(23.7,3.7,.67),col,stone,true)
	marquee(m,cf*F(0,11.57,8.53)*A(if broken then .13 else 0,0,if broken then -.054 else 0),21.2,3.82,name,awning,bone,true)
	if not broken then
		shape(m,cf*F(0,8.91,10.37)*A(.125,0,0),V(24.7,.23,5.21),awning,M.Fabric)
		shape(m,cf*F(0,8.28,12.92),V(24.77,.51,.25),chalk,metal)
		for side=-1,1,2 do
			shape(m,cf*F(11.36*side,4.19,12.71),V(.26,8.4,.26),dark,rust,true)
			beam(m,(cf*F(11.36*side,6.4,12.71)).Position,(cf*F(11.36*side,9.14,9.25)).Position,.16,steel,metal)
		end
		for i=-2,2 do
			shape(m,cf*F(i*5.1,8.93,10.37)*A(.125,0,0),V(.59,.28,5.2),chalk,M.Fabric)
		end
		shape(m,cf*F(-5.75,3.76,-6),V(9.95,7.52,1.73),dark,wood,true)
		for j=0,3 do
			shape(m,cf*F(-5.75,1.35+1.82*j,-5.04),V(10.04,.19,2.12),dust,wood)
			local bottles={teal,brick,copper,chalk}
			for _,i in {-1,1} do
				local color=bottles[pick(1,#bottles)]
				shape(m,cf*F(-5.6+1.83*i,2.06+1.82*j,-4.7),V(n(1.5,3.25),1.33,1.03),color,metal)
			end
		end
		local lamp=shape(m,cf*F(0,10.77,-1),V(5,.18,.81),bone,neon)
		pointlight(lamp,20,1.6,if col==teal then C(145,223,216) else glow)
	end
	crates(m,cf*F(9,0,-5),dust)
	barrel(m,cf*F(-8.12,0,10.64),if broken then copper else teal)
	return m
end

local function windmill(root,cf,h)
	local m=model(root,"Aeromotor")
	for i=0,3 do
		local f=cf*angle(i*90)
		local a=f*F(-3,0,3)
		local b=f*F(-.7,h,.7)
		beam(m,a.Position,b.Position,.39,dark,rust,true)
		for j=1,3 do
			local p=a:Lerp(b,(j-1)/3)
			local q=a:Lerp(b,j/3)
			beam(m,p.Position,(q*F(6-j*1.53,0,0)).Position,.16,copper,rust)
			beam(m,q.Position,(q*F(6-j*1.53,0,0)).Position,.18,steel,rust)
		end
	end
	local f=cf*F(0,h,2.1)*A(0,0,.12)
	shape(m,cf*F(0,h,0),V(1.45,1.46,6),dark,metal)
	shape(m,cf*F(0,h,-6.26),V(.22,4.33,4.56),brick,rust)
	shape(m,cf*F(0,h,-6.26),V(.23,.93,4.55),chalk,metal)
	for i=1,18 do
		local blade=f*A(0,0,pi*i/9)
		shape(m,blade*F(0,3.32,0),V(.14,6.64,.21),dark,metal)
		if i~=11 and i~=10 then
			shape(m,blade*F(0,6.06,.26)*angle(26),V(1.56,4.26,.19),if i%5==2 then copper else steel,if i%3==0 then rust else metal)
			shape(m,blade*F(0,7.88,.28)*angle(26),V(1.57,.65,.21),if i%2==1 then chalk else brick,metal)
		end
	end
	tube(m,f*A(pi/2,0,0),1.85,2.4,copper,rust)
end

local function waterWorks(root)
	local m=model(root,"The yard")
	-- Low crossed strings of glowing bulbs frame the tower. Keep cables above 10 ft.
	for s=-1,1,2 do
		local cf=F(16*s,0,15)
		tube(m,cf*F(0,6.89,0),13.82,.49,steel,rust)
		tube(m,cf*F(0,1.93,0),3.86,.7,dark,rust)
		tube(m,cf*F(0,13.89,0),.61,.72,glow,neon)
		wire(m,V(6*s,15.52,6.28),V(16*s,13.36,15),2.19,true)
		wire(m,V(16*s,13.36,15),V(16*s,14.1,43),2.87,true)
		local pole=F(16*s,0,43)
		tube(m,pole*F(0,7.4,0),14.8,.4,dark,rust)
		tube(m,pole*F(0,14.94,0),.49,.67,flame,neon)
		-- Alternating painted windsocks on the utility poles
		for i=1,4 do
			shape(m,pole*F(i*.89,13.55-.32*i,.1*i)*A(.08,-.13,-.26),V(1.05,1.84-.19*i,.23),if i%2==0 then bone else brick,M.Fabric)
		end
		for j=1,11 do
			local x=s*(.7+j*.49)
			local p=F(x,.199,11.84)
			shape(m,p*A(0,.4,0),V(.24,.07,1.07),if j%2==1 then gold else dark,M.Sandstone)
		end
	end
	for i=1,14 do
		local f=F(0,.17,10.65+1.1*i)*angle(n(-2,2))
		shape(m,f,V(n(5.62,6.28),.084,n(.81,1.06)),shade(C(125,91,66),n(.78,1.23)),wood)
	end
	for _,entry in {
		{-64,-74,41,"PONY   EXPRESS",teal,brick},
		{93,-47,-63,"HIGH   PLAINS   GAS",brick,teal},
		{-78,66,131,"THE   BADLANDER",copper,teal},
		{-98,-17,79,"STEEL   CITY",steel,brick},
		{63,78,-141,"DESERT   INN",teal,brick},
		{-31,95,162,"SOUTH   STAR",dust,brick}
	} do
		local x,z,yaw,name,col,awning=table.unpack(entry)
		garage(m,F(x,0,z)*angle(yaw),name,col,awning,false)
	end
	windmill(m,F(-42,0,-75)*angle(36),37)
	windmill(m,F(79,0,64)*angle(-52),29)
	-- Faded freight line at the town's northern edge, flush with ground.
	local route=F(0,0,-103)*angle(-4)
	for i=-50,50 do
		shape(m,route*F(i*2.72,.02,0),V(.92,.08,8.42),shade(C(114,76,50),n(.7,1.12)),wood)
	end
	for s=-1,1,2 do
		shape(m,route*F(0,.09,s*3.05),V(285,.14,.28),dark,rust)
		local cf=route*F(s*(if s<0 then 66 else 45),0,0)
		shape(m,cf*F(0,2.42,0),V(32,.97,9.6),dark,rust,true)
		shape(m,cf*F(0,7.67,0),V(31.75,9.65,9.23),if s==1 then brick else teal,rust,true)
		shape(m,cf*F(0,12.65,0),V(32,.44,9.62),dark,metal,true)
		for j=-7,7 do
			shape(m,cf*F(j*2,7.7,0),V(.22,9.75,9.69),steel,rust)
		end
		marquee(m,cf*F(0,8,4.99),16.65,3.79,if s==1 then "RIO   FERRIC" else "W  •  R  •  R",dark,chalk,true)
		for k=-1,1,2 do
			for j=-1,1,2 do
				tube(m,cf*F(k*10.77+j*1.84,1.32,0)*A(pi/2,0,0),7.9,2.56,dark,metal,true)
			end
		end
	end
end


local function bill(root,cf,name,line,col)
	local m=model(root,"Motor court sign")
	for s=-1,1,2 do shape(m,cf*F(s*2.06,10.67,0),V(.33,21.38,.41),dark,metal,true) end
	marquee(m,cf*F(0,20.54,.47),20.82,4.6,name,col,bone,true)
	marquee(m,cf*F(0,16.86,.62),14.7,2.33,line,chalk,dark,true)
	for j=-8,8 do
		shape(m,cf*F(1.15*j,22.57,.68),V(.23,.25,.12),if j%3==1 then glow else flame,neon)
	end
end

local function wreck(m,cf,col)
	shape(m,cf*F(0,1.7,0),V(6.76,1.89,13.5),col,rust,true)
	shape(m,cf*F(0,2.76,0),V(6.52,.37,10.4),dark,metal,true)
	shape(m,cf*F(0,5.21,-.06),V(6.49,.24,6.78),col,rust,true)
	for i=-1,1,2 do
		shape(m,cf*F(0,1.33,7*i),V(7,.61,.51),steel,metal)
		for j=-1,1,2 do
			local f=cf*F(3.33*i,1.09,4.42*j)
			shape(m,f,V(.77,2.59,2.59),dark,M.SmoothPlastic,true,"Drum")
			shape(m,f,V(.86,1.34,1.34),copper,rust,false,"Drum")
			shape(m,cf*F(i*3.09,3.97,j*3.4)*A(-.36*j,0,0),V(.36,2.71,.29),col,rust)
		end
	end
	vent(m,cf*F(0,2,6.72),3.41,1.43)
end

local function rustwater(root,cf)
	local m=model(root,"Rustwater")
	garage(m,cf*F(21,0,-22)*angle(-15),"RUSTWATER",dust,brick,true)
	garage(m,cf*F(-4.2,0,-27),"MEDICAL   AID",aqua,teal,false)
	garage(m,cf*F(-31,0,-4)*angle(81),"PIONEER   OIL",brick,steel,true)
	garage(m,cf*F(38,0,13)*angle(-99),"SAN   JACINTO",copper,brick,true)
	bill(m,cf*F(18,0,21)*angle(-21)*A(0,0,-.06),"RUSTWATER","VACANCY",brick)
	windmill(m,cf*F(-24,0,-29)*angle(54),28)
	wreck(m,cf*F(-18,0,29)*angle(-42)*A(.075,0,.16),brick)
	wreck(m,cf*F(-30,0,44)*angle(25),teal)
	for i=-1,1,2 do
		local frame=cf*F(i*13,0,-45)
		tube(m,frame*F(0,11,0),22,17,copper,rust,true)
		for j=0,4 do tube(m,frame*F(0,1+5.21*j,0),.6,17.42,dark,metal) end
	end
	wire(m,(cf*F(19,19,21)).Position,(cf*F(18,11.86,-15)).Position,3.26,true)
end

local function galleria(root,cf)
	local m=model(root,"Sunken Galleria")
	local turquoise=C(67,172,161)
	-- A caved-in, ring-shaped shopping arcade with an exposed central court.
	for i=0,15 do
		local f=cf*angle(i*22.5)
		local opened=(i==0 or i==4 or i==12)
		local collapse=(i==3 or i==2 or i==10)
		local col=if i%2==1 then chalk else dust
		if not opened then
			shape(m,f*F(0,8.5,37),V(15.15,17,1.5),col,stone,true)
			shape(m,f*F(0,3.47,36),V(13.92,6.94,.29),if i%3==0 then brick else teal,metal,true)
			marquee(m,f*F(0,8.37,35.85)*angle(180),10.4,1.98,({"DAISY'S","FLOAT","OGDEN","FRESA"})[(i%4)+1],dark,if i%3==0 then glow else bone,false)
			shape(m,f*F(0,13.12,36.24),V(13.91,5.65,.42),dark,metal)
			for j=-2,2 do shape(m,f*F(j*2.68,13.08,35.99),V(.19,5.66,.24),steel,metal) end
		end
		if not collapse then
			local px=if i==0 then 6.58 elseif i==15 then 1.88 else 4.32
			tube(m,f*F(px,8.76,21.63),17.52,1.29,chalk,stone,true)
			tube(m,f*F(px,1.45,21.63),2.9,1.66,teal,metal,true)
			shape(m,f*F(0,17.41,28.55),V(14.61,.86,17.22),steel,stone,true)
			shape(m,f*F(0,17.17,20.26),V(8.49,2.17,.79),turquoise,metal,true)
			shape(m,f*F(0,16.66,19.78),V(8.27,.26,.17),if i%4==2 then dark else glow,neon)
			local lo=(f*F(0,17.83,21.76)).Position
			local up=(f*F(0,27.82,8.72)).Position
			beam(m,lo,up,.57,steel,rust,true)
			shape(m,f*F(0,27.9,8.67),V(3.79,.7,.76),brick,rust)
			if i%3==1 then
				local p=shape(m,f*F(0,16.69,28.18),V(5,.19,1.15),bone,neon)
				pointlight(p,24,1.8,C(185,225,208))
			end
		else
			shape(m,f*F(0,4,26.22)*A(-.53,.12,.18),V(9.5,1.26,12.3),dust,stone,true)
			rockwork(m,f*F(0,0,19),7,4,6,dust,true)
		end
	end
	marquee(m,cf*F(0,17.86,39),39,5.94,"S U N K E N    G A L L E R I A",teal,bone,true)
	for s=-1,1,2 do
		shape(m,cf*F(17*s,8,38.42),V(1.7,16,1.8),chalk,stone,true)
		shape(m,cf*F(17*s,8,39.39),V(.24,13,.14),glow,neon)
	end
	-- Striped market kiosks outside the mall.
	for j=-1,1 do
		local f=cf*F(-36,0,27)*angle(53)*F(j*12,0,0)
		local col=if j==1 then teal else brick
		local nextPost=f*F(4.7,0,-3)
		shape(m,f*F(0,1.55,2.47),V(9.74,3.1,2.31),dust,wood,true)
		shape(m,f*F(0,3.19,2.47),V(10.15,.29,2.66),chalk,wood,true)
		for s=-1,1,2 do shape(m,nextPost*F(4.7*s-4.7,4.28,0),V(.23,8.56,.23),dark,metal,true) end
		for k=-3,3 do
			shape(m,f*F(k*1.6,8.21,0)*A(.14,0,0),V(1.6,.22,8.89),if k%2==0 then col else bone,M.Fabric)
		end
	end
	wreck(m,cf*F(31,0,39)*angle(15),aqua)
end
local function quarry(root,cf)
	local m=model(root,"Blackglass Quarry")
	local obsidian=C(64,63,65)
	for _,s in {-1,1} do
		cliffs(m,cf*F(67*s,0,-37)*angle(-37*s),86,55,54)
		for i=1,5 do
			rockwork(m,cf*F(s*n(29,40),0,n(-14,36)),n(8,15),n(3,14),n(8,15),shade(obsidian,n(.9,1.21)),true)
		end
		-- Quarry crane portal.
		for j=-1,1,2 do
			local leg=cf*F(18.51*s,0,7*j)
			shape(m,leg*F(0,1.55,0),V(4.82,3.12,4.06),dust,stone,true)
			shape(m,leg*F(0,15,0),V(1.46,30,1.46),gold,rust,true)
			for k=1,3 do
				beam(m,(leg*F(0,3+8*(k-1),0)).Position,(leg*F(0,3+8*k,-j*14)).Position,.46,steel,metal)
			end
			shape(m,leg*F(0,29.87,0),V(3.59,2.11,23.62),copper,rust,true)
			shape(m,leg*F(0,3.38,0),V(1.73,.33,1.73),glow,neon)
		end
		shape(m,cf*F(0,31,5*s),V(45,2.21,2.39),gold,metal,true)
		shape(m,cf*F(0,29.7,5*s),V(45,.28,3),dark,metal,true)
	end
	for i=-1,1 do
		rockwork(m,cf*F(i*15,-2,-47),21,28,23,obsidian,true)
		rockwork(m,cf*F(i*11,-3,-30),17,11,19,shade(obsidian,1.15),true)
	end
	marquee(m,cf*F(0,31.08,6.63),29,4.6,"B L A C K G L A S S",dark,glow,true)
	shape(m,cf*F(-7,29,0),V(8,4.28,11.48),gold,metal,true)
	for s=-1,1,2 do tube(m,cf*F(-7+2*s,22,0),10,.22,dark,metal) end
	shape(m,cf*F(-7,17.72,0),V(6.4,2.29,3.5),copper,rust,true)
	pointlight(shape(m,cf*F(-7,16.5,0),V(4.2,.26,1.31),glow,neon),24,2.1,glow)
	garage(m,cf*F(42,0,33)*angle(-92),"ASSAY   OFFICE",steel,brick,false)
end

local function factory(root,cf)
	local m=model(root,"Copperhead Works")
	for _,s in {-1,1} do
		local frame=cf*F(s*26,0,-24)
		-- Paired stacks flank the turbine hall
		tube(m,frame*F(0,20,0),40,12,brick,M.Brick,true)
		for k=0,3 do
			tube(m,frame*F(0,42.5+5*k,0),5,10.3,if k%2==1 then copper else chalk,M.Brick,true)
			tube(m,frame*F(0,40+5*k,0),.38,10.91,dark,rust)
		end
		local top=tube(m,frame*F(0,60,0),1.03,11.37,steel,rust)
		local smoke=Instance.new("Smoke")
		smoke.Color=C(79,74,70)
		smoke.Size=11
		smoke.Opacity=.24
		smoke.RiseVelocity=7
		smoke.Parent=top
		for _,j in {-1,1} do
			tube(m,frame*F(j*5.04,60.94,0),1.1,.51,flame,neon)
		end
		for i=0,2 do
			local f=cf*F(s*27,0,-6+i*14.72)
			tube(m,f*F(0,10.8,0),21.6,13,steel,panel,true)
			for j=1,4 do
				tube(m,f*F(0,4.77*j,0),.9,13.38,if j==2 then brick else dark,rust)
			end
			tube(m,f*F(0,22,0),1,13.72,copper,rust,true)
			tube(m,f*F(0,24.04,0),3.34,6,brick,metal,true)
			for j=1,2 do
				local p=f*F(-s*7,10.2,j*1.15-2)
				tube(m,p,20.4,.83,if j==1 then gold else brick,rust,true)
				tube(m,p*F(0,3.44,0),1.09,1.07,dark,metal)
			end
		end
		local pipe=cf*F(0,22.5,6*s)
		tube(m,pipe*A(0,0,pi*.5),49,3.31,copper,rust,true)
		for i=-3,3 do tube(m,pipe*F(i*6.56,0,0)*A(0,0,pi*.5),.51,3.64,steel,metal) end
		shape(m,cf*F(13*s,10,27),V(1.53,20,1.64),dark,metal,true)
		beam(m,(cf*F(13*s,9,27)).Position,(cf*F(6*s,18.16,27)).Position,.91,copper,rust,true)
		shape(m,cf*F(0,20.13,27),V(32.3,1.02,4.15),dark,metal,true)
		local lamp=shape(m,cf*F(s*11.79,17.38,27.51),V(3.14,.39,1.49),glow,neon)
		pointlight(lamp,26,2.26,glow)
	end
	marquee(m,cf*F(0,21.44,29.37),29,4.77,"COPPERHEAD   WORKS",brick,bone,true)
	garage(m,cf*F(0,0,-29),"GENERATOR   4",steel,teal,false)
	garage(m,cf*F(-38,0,44)*angle(74),"HOT   ROLLING",dust,brick,true)
	for j=-2,2 do barrel(m,cf*F(16.23,0,j*3),if j%2==0 then copper else teal) end
end


local function canyon(root,cf)
	local m=model(root,"Carrion Canyon")
	local ember=C(242,65,21)
	local hide=C(93,45,37)
	for s=-1,1,2 do
		cliffs(m,cf*F(73*s,0,-11)*angle(-s*64),95,67+11*s,65)
		for i=0,4 do
			local f=cf*F(22.5*s,0,26-12*i)*angle(-90*s)
			for k=0,3 do
				local h=n(6,12)
				shape(m,f*F(-4.5+k*3,h*.5,0)*A(.18,n(-.32,.32),n(-.32,.32)),V(n(2.42,3.65),h,1),if k%2==1 then dark else copper,rust,true)
			end
			shape(m,f*F(0,4.83,1.1)*A(0,0,n(-.13,.13)),V(12.42,1.6,.47),steel,panel)
			if i%2==1 then
				shape(m,f*F(0,10.11,1.81),V(.42,20.22,.34),dark,metal)
				shape(m,f*F(0,19.66,1.81),V(6,.24,.3),copper,rust)
				shape(m,f*F(0,14.88,2.05),V(5.57,9.5,.14),brick,M.Fabric)
				for _,k in {-1,1} do shape(m,f*F(0,14.62,2.25)*A(0,0,k*.64),V(.53,6.11,.21),chalk,M.Fabric) end
			end
		end
		local gate=cf*F(13*s,0,27)
		shape(m,gate*F(0,10,0)*A(0,0,-s*.08),V(3.63,20,4.42),dark,rust,true)
		for j=1,4 do
			shape(m,gate*F(0,4*j,0)*A(.04,.11,j*.057),V(4.5,1.16,5),copper,panel)
		end
		local f=gate*F(0,18.52,0)
		for j=1,4 do
			local nextPt=f*F(-s*(1.44-.11*j),2.03,0)
			beam(m,f.Position,nextPt.Position,2.73-j*.46,chalk,M.Limestone)
			f=nextPt
		end
		for _,z in {-16,20} do
			local fire=cf*F(14*s,0,z)
			barrel(m,fire,hide)
			local flameBase=tube(m,fire*F(0,3.04,0),.32,1.85,ember,neon)
			pointlight(flameBase,22,2.16,flame)
			local fx=Instance.new("Fire")
			fx.Color=glow
			fx.SecondaryColor=ember
			fx.Size=5.47
			fx.Heat=6
			fx.Parent=flameBase
		end
	end
	shape(m,cf*F(0,17.68,27),V(32,2.09,3.7),steel,rust,true)
	shape(m,cf*F(0,18.15,29)*A(0,0,-.016),V(10.4,6.37,.68),brick,rust)
	for _,s in {-1,1} do
		shape(m,cf*F(1.33*s,18.42,29.49)*A(0,0,s*.53),V(.4,4.08,.17),glow,neon)
		shape(m,cf*F(1.93*s,16.26,29.46)*A(0,0,s*.86),V(.4,2.01,.17),bone,metal)
	end
	-- Hauler carcass on a basalt dais
	rockwork(m,cf*F(0,-1,-40),45,21,26,hide,true)
	wreck(m,cf*F(-4,1,-22)*angle(63)*A(.08,.12,-.38),copper)
	for i=-3,3 do
		local f=cf*F(5.92*i,0,-25)
		shape(m,f*F(0,n(6,8),0)*A(.08,0,-i*.22),V(2.46,n(18,27),.73),if i%2==0 then brick else dark,rust,true)
	end
end

local function laboratory(root,cf)
	local m=model(root,"Facility 19")
	local cold=C(129,241,230)
	local pistachio=C(92,119,111)
	local tiled=C(150,151,132)
	local wall=C(103,105,100)
	-- Separate wings, beacon and an extended labyrinthine hall under the reservoir bund.
	shape(m,cf*F(0,13,-38),V(85,26,2.39),wall,stone,true)
	shape(m,cf*F(0,25.95,-1),V(85,2.22,77),wall,stone,true)
	shape(m,cf*F(0,22.34,37),V(83,7.6,2.5),steel,stone,true)
	shape(m,cf*F(0,.043,-1),V(82,.17,76),steel,panel,false)
	shape(m,cf*F(0,18.13,38.13),V(34,1.21,5.8),steel,panel,true)
	marquee(m,cf*F(0,22.55,38.57),29.13,5.77,"F A C I L I T Y    1 9",teal,bone,true)
	for s=-1,1,2 do
		local function block(x,y,z,a,b,d,col,mat,solid)
			return shape(m,cf*F(x*s,y,z),V(a,b,d),col,mat,solid)
		end
		block(41,12.48,0,2.29,24.97,75,wall,stone,true)
		block(27.5,10,37,28,20,2.29,tiled,stone,true)
		block(27.5,2.83,38.23,27.9,5.66,1.21,pistachio,stone,true)
		block(35,12.21,39.02,2.13,24.42,3.68,steel,stone,true)
		block(17,10.74,38.86,3.68,21.48,3.68,steel,stone,true)
		block(13.66,9.08,37,1.42,18.16,4.61,dark,metal,true)
		block(13.33,10.24,39.4,.43,11.4,.29,cold,neon,false)
		vent(m,cf*F(s*26,13,38.73),13.27,6.51)
		for _,z in {28,-28} do
			block(29,5.51,z,1.66,11.02,14,dark,panel,true)
			block(25,10.91,z,12,1.72,13,tiled,metal,true)
			block(21,4.59,z,1.14,9.18,11.87,pistachio,metal,true)
			block(21,5.81,z,2.23,.49,12.19,cold,neon,false)
			block(19,1.36,z,4.77,2.72,7.1,dark,metal,true)
		end
		for j=-2,2 do
			local z=14.3*j
			block(37.57,12.51,z,6,25.02,2.67,wall,stone,true)
			if math.abs(j)<2 then
				block(18,11.43,z,2.35,22.86,2.36,steel,panel,true)
				block(18,3.48,z,2.58,6.96,2.58,teal,metal,true)
				block(18,7,z,2.67,.38,2.67,cold,neon,false)
				block(18,1,z,4.15,2,4.15,steel,metal,true)
			end
			block(19,23.63,z,40,2.2,2.66,dark,panel,true)
			shape(m,cf*F(27*s,20.41,z)*A(0,0,s*.36),V(17.2,1.41,1.57),steel,metal,true)
			local fixture=block(8.4,21.94,z,10.86,.63,1.62,if j==-2 then flame else cold,neon,false)
			pointlight(fixture,33,1.64,if j==-2 then flame else cold)
			for k=-1,1 do
				block(6,.155,z+4.24*k,.28,.055,3,if k==0 then gold else chalk,metal,false)
			end
		end
		for k=1,3 do
			tube(m,cf*F((22+2.6*k)*s,16.48,0)*A(pi/2,0,0),72,1.78,if k==1 then copper else steel,metal)
		end
		for j=1,3 do
			local f=cf*F(26*s,0,-14+9*j)
			tube(m,f*F(0,5.3,0),10.6,6.6,dark,panel,true)
			tube(m,f*F(0,6.51,0),6.74,6.76,teal,metal,true)
			for k=-1,1,2 do tube(m,f*F(0,6.43+3*k,0),.37,7.08,cold,neon) end
			tube(m,f*F(0,14.31,0),7.43,.78,copper,rust)
		end
		local lamp=block(10.5,17.36,39.17,4,.52,1.42,cold,neon,false)
		pointlight(lamp,23,1.48,cold)
		pointlight(block(17,5,-19,2.16,1.82,2.21,flame,neon,false),17,1.33,flame)
		beam(m,(cf*F(18*s,17.7,20)).Position,(cf*F(18*s,18.71,-18)).Position,.91,steel,metal)
		cliffs(m,cf*F(63*s,-6,-20)*angle(-s*72),95,41,52)
		for k=0,4 do
			local h=n(3,7)
			rockwork(m,cf*F(s*45,0,14*k-32),11,h,11,dust,true)
		end
		local f=cf*F(30*s,0,0)
		tube(m,f*F(0,30,0),10.72,13,steel,rust,true)
		tube(m,f*F(0,32,0),3.06,13.53,brick,metal)
		tube(m,f*F(0,36.01,0),.97,14.17,dark,metal)
	end
	-- The sealed research airlock and cold-blue intake ring.
	local seal=cf*F(0,11,-36.21)
	for i,diam in {21.16,18.31,17.5,12} do
		tube(m,seal*F(0,0,i*.37)*A(pi/2,0,0),.71,diam,({dark,cold,teal,steel})[i],if i==2 then neon else metal,true)
	end
	for i=0,11 do
		shape(m,seal*A(0,0,pi*i/6)*F(0,7,1.69),V(.85,1.63,.86),dark,metal,true)
	end
	marquee(m,seal*F(0,0,2.25),8.6,5.88,"19",dark,cold,true)
	marquee(m,cf*F(0,20.02,35.27)*angle(180),21.6,2.62,"SURFACE   ACCESS",dark,cold,false)
	for j=-2,2 do
		local f=cf*F(4.24*j,0,47)
		shape(m,f*F(0,.08,0),V(3.76,.16,4.72),steel,panel)
	end
	-- Mark it from anywhere in the county with the communication mast.
	local mast=cf*F(4,26,-22)
	for i=0,2 do
		local a=mast*angle(120*i)
		beam(m,(a*F(0,0,4)).Position,(a*F(0,38,.68)).Position,.42,brick,rust)
		for j=1,6 do
			beam(m,(a*F(0,(j-1)*6.23,4.5-.57*j)).Position,(a*angle(120)*F(0,j*6.23,4-.57*j)).Position,.23,if j%2==0 then bone else copper,rust)
		end
	end
	tube(m,mast*F(0,40,0),6,.76,dark,metal)
	tube(m,mast*F(0,43,0),1.26,1.7,flame,neon)
end

local function signal(m,f)
	local p=f*F(0,7.2,0)
	tube(m,p,14.5,.54,dark,metal,true)
	tube(m,f*F(0,1.5,0),3,1.04,copper,rust,true)
	tube(m,f*F(0,1.5,0),.82,1.05,steel,metal)
	shape(m,f*F(6.3,14.15,0),V(13,.38,.39),dark,rust)
	beam(m,(f*F(0,11.3,0)).Position,(f*F(5.11,14.15,0)).Position,.24,dark,rust)
	shape(m,f*F(11.5,11.76,0),V(1.85,4.73,.89),C(170,107,43),rust)
	shape(m,f*F(11.5,11.76,.51),V(1.61,4.32,.37),dark,metal)
	for i=-1,1 do
		local c=if i==1 then C(95,39,32) elseif i==0 then glow else C(37,61,52)
		tube(m,f*F(11.5,11.76+i*1.33,.7)*A(pi/2,0,0),.24,1.04,c,if i==0 then neon else metal)
		shape(m,f*F(11.5,12.33+i*1.33,.97)*A(.12,0,0),V(1.33,.12,.79),dark,rust)
	end
	marquee(m,f*F(3.11,11,.28),7.7,1.54,"C O U N T Y   0 7",teal,bone,true)
	marquee(m,f*F(0,6,.53),3.55,3.54,"35",chalk,dark,true)
end

local function roadside(m,f)
	-- Road grit and windblown dead grass.
	for i=1,4 do
		local r=n(.16,.49)
		local d=f*F(n(-2.28,2.28),0,n(-1.71,1.71))*angle(n(0,360))
		shape(m,d*F(0,.09*r,0)*A(.09,0,.07),V(1.64*r,.41*r,r),shade(C(131,95,71),n(.69,1.32)),M.Sandstone)
	end
	if n(0,1)<.43 then
		desertPlant(m,f,n(.28,.47))
	else
		-- Thin directional blades, never taller than the reticle in first person.
		local straw=C(172,134,77)
		for i=1,5 do
			local d=f*angle(i*72)*F(0,.32,.26)*A(n(-.7,.1),0,0)
			shape(m,d,V(.18,n(.55,1.51),.17),shade(straw,n(.72,1.14)),M.Grass,false,"Wedge")
		end
	end
end

local function newsprint(m,f,str,issue,base,ink)
	local face=shape(m,f,V(1.76,2.32,.059),base,M.Fabric)
	local t=Instance.new("SurfaceGui")
	t.Face=Enum.NormalId.Back
	t.CanvasSize=Vector2.new(208,274)
	t.LightInfluence=.46
	t.MaxDistance=49
	t.Parent=face
	local function set(x,y,w,h,col,text)
		local tx=Instance.new("TextLabel")
		tx.Size=UDim2.fromOffset(w,h)
		tx.Position=UDim2.fromOffset(x,y)
		tx.BorderSizePixel=0
		tx.BackgroundColor3=col
		tx.TextColor3=if col==base then ink else base
		if not editPreview then tx.Font=Enum.Font.GothamBlack end
		tx.TextScaled=true
		tx.Text=text or ""
		tx.Parent=t
	end
	set(9,9,190,49,ink,str)
	set(12,65,184,37,base,"COUNTY   OFFICE")
	set(13,108,182,5,ink)
	set(18,120,172,76,base,issue)
	set(13,203,182,5,ink)
	for j=0,3 do set(13,220+j*11,if j==3 then 94 else 182,5,ink) end
end

local function township(root)
	local m=model(root,"Dryline loop")
	local ash=C(101,87,76)
	-- Continuous blacktop. The alternating height keeps overlapping segment
	-- seams stable at a distance. Only the lane paint is missing in places.
	local sections=56
	for i=1,sections do
		local f=angle(360*i/sections)*F(0,0,59)
		local length=2*math.tan(pi/sections)*59
		local offset=if i%2==0 then .009 else 0
		shape(m,f*F(0,.169+offset,0),V(length+1.16,.09,13),shade(ash,n(.95,1.08)),M.Asphalt)
		local contrast=shade(C(222,176,109),n(.63,1.13))
		if i%7~=1 then shape(m,f*F(0,.242,0),V(n(2.58,5.44),.027,.24),contrast,M.Sandstone) end
		for _,edge in {-1,1} do
			if not nearRoad(f.X,f.Z) and i%4~=0 then
				shape(m,f*F(0,.234,edge*5.56),V(n(4.9,6.22),.022,.15),shade(chalk,.75),stone)
			end
			shape(m,f*F(0,.126,edge*6.64)*angle(n(-4,4)),V(length,.158,n(1.19,2.61)),shade(C(140,104,80),n(.94,1.09)),M.Pebble)
		end
		if i%2==0 then roadside(m,f*F(n(-1,1),0,n(8.03,9.77))) end
		if i%3==0 then roadside(m,f*F(n(-.89,.89),0,-9.8)) end
	end
	for j,s in sites do
		local f=CFrame.lookAt(V(0,0,0),V(s[1],0,s[2]))
		shape(m,f*F(0,.169,-67),V(13.53,.124,7.84),shade(ash,1.08),if j%2==0 then M.Asphalt else M.Ground)
		for k=1,5 do
			shape(m,f*F(k*2.16-6.48,.25,-65.13),V(1.23,.019,n(1.96,2.88)),shade(chalk,n(.69,.96)),M.Sandstone)
		end
		for i=1,6 do
			local d=n(86,V(s[1],0,s[2]).Magnitude-41)
			local dir=if i%2==0 then 1 else -1
			roadside(m,f*F(n(7.6,9.57)*dir,0,-d))
		end
	end
	signal(m,F(-68,0,-58)*angle(63))
	signal(m,F(78,0,-13)*angle(-96))
	signal(m,F(18,0,80)*angle(-168))
	for i=-1,1,2 do
		-- Staggered pennants, roadside ephemera and faded striped paint.
		local c=F(16*i,0,15)*angle(-i*28)
		tube(m,c*F(0,.64,0),1.28,1.44,steel,metal)
		for j=1,3 do
			tube(m,c*F(0,1.95+.47*j,0),.25,.74,if j%2==0 then brick else chalk,metal)
		end
		local sign=if i==1 then "W O R K S" else "T R A D E"
		marquee(m,c*F(0,8.12,.43)*A(0,0,-i*.041),6.48,1.73,sign,if i==1 then brick else teal,bone,true)
		marquee(m,c*F(0,6.61,.47)*A(0,0,i*.037),4.03,.99,if i==1 then "E A S T" else "W E S T",dark,glow,false)
		local d=F(16*i,0,43)*angle(180+i*12)
		tube(m,d*F(0,.39,0),.78,1.16,dark,rust)
		tube(m,d*F(0,2.29,0),3.38,.61,steel,metal)
		for j=1,3 do tube(m,d*F(0,j*1.19,0),.38,.66,gold,panel) end
		roadside(m,F(16*i,0,43))
		roadside(m,F(16*i,0,15))
		for j=1,8 do
			local p=j/9
			local y=13.36+p*.74-4*p*(1-p)*2.87
			local hanger=F(16*i,y,15+28*p)*angle(90)*A(0,0,math.atan((.74-11.48*(1-2*p))/28))
			local col=({teal,chalk,brick,gold})[(j%4)+1]
			for side=-1,1,2 do
				shape(m,hanger*F(side*.38,-.94,0)*A(0,0,-side*pi/2)*A(0,-side*pi/2,0),
					V(.074,.79,1.95),col,M.Fabric,false,"Wedge")
			end
		end
		-- Tire tracks on the two parking pads.
		for side=-1,1,2 do
			for k=0,12 do
				shape(m,F(32*i+side*2.28,.047,43+.71*k)*angle(side*17),
					V(.96,.043,n(.24,.41)),shade(C(99,73,53),n(.83,1.29)),M.Pebble)
			end
		end
	end
	-- Noticeboard beside the pump house and posted ration cards.
	local f=F(7.35,0,6.21)*angle(-27)
	shape(m,f*F(0,3.84,0),V(5.26,4.02,.31),C(80,58,43),wood)
	for side=-1,1,2 do shape(m,f*F(side*2.58,3.13,0),V(.29,6.23,.48),dark,rust) end
	marquee(m,f*F(0,6.19,.28),5.42,1.25,"B U L L E T I N",brick,chalk,true)
	newsprint(m,f*F(-1.16,3.97,.23)*A(0,0,.084),"RATION","07",chalk,dark)
	newsprint(m,f*F(1.03,3.71,.25)*A(0,0,-.056),"MISSING","WANTED",dust,brick)
	local p=F(-7,0,5.48)*angle(27)
	shape(m,p*F(0,2.65,0),V(3.15,5.3,1.77),brick,rust)
	shape(m,p*F(0,2.67,.9),V(2.84,4.94,.09),steel,metal)
	vent(m,p*F(0,1.26,1),2.4,1.38)
	newsprint(m,p*F(0,3.61,1.01)*A(0,0,.04),"DANGER","440 V",gold,dark)
	for i=1,4 do
		local sign=F(-7.11-i*.87,0,-1.7)*angle(12)
		local h=if i%2==0 then 5.19 else 3.27
		tube(m,sign*F(0,.5*h,0),h,.74,if i%2==0 then teal else copper,rust)
		tube(m,sign*F(0,h-.07,0),.25,.82,dark,metal)
	end
	-- Narrow walkway edge strips and scattered broken timbers at the core.
	for i=-1,1,2 do
		for j=0,3 do
			shape(m,F(i*3.15,.226,12+j*3.9),V(.22,.102,3.35),steel,rust)
			shape(m,F(i*3.15,.273,12+j*3.9),V(.2,.05,.61),gold,metal)
		end
		roadside(m,F(i*4.52,0,13))
		roadside(m,F(i*5.08,0,18))
		roadside(m,F(i*11.04,0,26))
		for j=1,3 do
			shape(m,F(i*6.3,.084+j*.08,10+j*.92)*angle(n(-46,46)),V(n(2.71,4.23),.17,.52),shade(dust,n(.66,1.04)),wood)
		end
	end
end

function World.build(previewOnly)
	-- The Lune exporter uses Studio's default text and a replaceable flat floor.
	editPreview=previewOnly==true
	terrainSeed=19460920
	local root=model(workspace,"Frontier")
	ambience()
	if not editPreview then mapFloor() end
	local core=station(root)
	waterWorks(root)
	trunkRoads(root)
	highDesert(root)
	scrubland(root)
	local builders={rustwater,galleria,quarry,factory,canyon,laboratory}
	for j,site in sites do
		local f=F(site[1],0,site[2])*A(0,math.atan2(-site[1],-site[2]),0)
		builders[j](root,f)
	end
	township(root)
	return core
end

return World

