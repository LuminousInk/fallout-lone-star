--!nonstrict
-- The Brazos Scorch • 2294. A low rail basin ringed by escarpments.
-- Fictional compressed districts. Asset-free geometry handspun for Studio and Rojo.
local Embassies = require(script.Parent.Embassies)
local Yard = require(script.Parent.Yard)
local R = require(game:GetService("ReplicatedStorage").Shared.Rules)
local World = {}
local editPreview=false
local V, F, A, C = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local M = Enum.Material
local metal, rust, panel, stone, wood = M.Metal, M.CorrodedMetal, M.DiamondPlate, M.Concrete, M.WoodPlanks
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
local dark, steel, diesel, sage = C(39,36,31), C(90,83,73), C(64,81,77), C(132,134,116)
local brick, copper, chalk, dust = C(118,65,42), C(146,83,49), C(204,184,144), C(150,126,98)
local gold, soot, coal, bone = C(178,133,70), C(62,53,45), C(29,27,25), C(191,173,138)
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
	p.CastShadow=s.X+s.Y+s.Z>3.61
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
local function mark(p,str,col,font)
	local gui=Instance.new("SurfaceGui")
	gui.Name="Lettering"
	gui.Face=Enum.NormalId.Back
	local width=math.clamp(175*p.Size.X/p.Size.Y,124,580)
	gui.CanvasSize=Vector2.new(width,math.clamp(width*p.Size.Y/p.Size.X,45,148))
	gui.LightInfluence=1
	gui.Brightness=1
	gui.MaxDistance=280
	gui.Parent=p
	local tx=Instance.new("TextLabel")
	tx.Size=UDim2.fromScale(.94,.89)
	tx.Position=UDim2.fromScale(.03,.055)
	tx.BackgroundTransparency=1
	if not editPreview then tx.Font=font or Enum.Font.RobotoCondensed end
	tx.TextScaled=true
	tx.TextColor3=col
	tx.Text=str
	tx.Parent=gui
end
local function sign(m,cf,w,h,str,bg,fg,framed)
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
local function wire(m,p,q,sag)
	local function at(t) return p:Lerp(q,t)-V(0,4*t*(1-t)*sag,0) end
	for i=1,8 do
		local b=at(i/8)
		beam(m,at((i-1)/8),b,.07,dark,metal)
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
	l.GeographicLatitude=32
	l.Ambient=C(112,104,99)
	l.OutdoorAmbient=C(130,127,123)
	l.Brightness=2.85
	l.ColorShift_Top=C(255,227,189)
	l.ColorShift_Bottom=C(90,57,35)
	l.EnvironmentDiffuseScale=.48
	l.EnvironmentSpecularScale=.62
	l.ExposureCompensation=-.055
	-- LightingStyle is studio-only on some engine versions.
	pcall(function() l.LightingStyle=Enum.LightingStyle.Realistic end)
	local function effect(cls,root,props)
		local effect=root:FindFirstChildOfClass(cls) or Instance.new(cls)
		for key,value in pairs(props) do effect[key]=value end
		effect.Parent=root
	end
	effect("Atmosphere",l,{Density=.47,Offset=.081,Color=C(231,213,186),Decay=C(171,146,124),Glare=.31,Haze=2.84})
	effect("SunRaysEffect",l,{Intensity=.059,Spread=.67})
	effect("BloomEffect",l,{Intensity=.26,Threshold=1.48,Size=19})
	effect("ColorCorrectionEffect",l,{Contrast=.055,Saturation=-.19,TintColor=C(255,246,228)})
	effect("Clouds",workspace.Terrain,{Cover=.325,Density=.47,Color=C(227,212,195)})
	workspace.GlobalWind=V(14,0,3)
end

local sites={
	{-190,-100,"COTTON   GIN"},
	{155,-180,"HOTEL   SETTLES"},
	{-300,120,"WEBB   FIELD"},
	{220,110,"PERDIDO"},
	{-95,-300,"SIGNAL   HILL"},
	{40,310,"THE   SINK"},
}
-- Eroded caprock benches, shallow draws and a second, darker row of peaks.
-- Write only the outer tiles. Reuse layer rows and bound scratch memory to
-- one tile. Paths within the county keep their traversable grades.
local function escarpment()
 local terrain=workspace.Terrain
 terrain:SetMaterialColor(M.Limestone,C(155,121,88))
 terrain:SetMaterialColor(M.Basalt,C(101,86,83))
 local function fade(x)
  x=math.clamp(x,0,1)
  return x*x*(3-2*x)
 end
 local noise=math.noise
 local function elevation(x,z)
  local r=math.sqrt(x*x+z*z)
  local wav=noise(x/168,z/146,2.75)
  local k=r+wav*78+noise(x/53,z/43,19.1)*13
  local near=fade((k-398)/127)*(1-fade((k-516)/83))
  local far=fade((k-512)/158)*(1-fade((k-700)/74))
  local spine=1-math.min(1,math.abs(noise(x/116,z/112,11.23))*1.66)
  local channels=math.abs(noise(x/57,z/44,29.45))*.81+math.abs(noise(x/22,z/19,7.4))*.26
  local top=math.max(0,near*(66+wav*40+spine*28-channels*64)+far*(104+wav*102+spine*82-channels*87))
  top+=math.min(1,top/26)*noise(x/12,z/12,6.76)*3
  local valley=.29+.71*fade((noise(x/225,z/238,5.18)+.49)/.7)
  top*=valley*(.81-.31*near)
  -- Resistant beds leave a ledge. Break up their edges with scree.
  local h=math.floor(top/22)*22
  local rough=fade((top-h-4)/11)
  return math.max(0,(h+.56*(top-h)+rough*9.68)*fade((r-369)/60)/4)
 end
 local edge=32
 for x0=-192,160,edge do
  for z0=-192,160,edge do
   local cx,cz=math.abs(x0+16),math.abs(z0+16)
   if (cx+16)^2+(cz+16)^2<92^2 or (cx-16)^2+(cz-16)^2>201^2 then continue end
   local profile,peak={},0
   for i=1,edge do
    local row=table.create(edge)
    for j=1,edge do
     local value=elevation((x0+i-.5)*4,(z0+j-.5)*4)
     row[j]=value peak=math.max(value,peak)
    end
    profile[i]=row
   end
   local height=math.ceil(peak)
   if height<1 then continue end
   local mats,dens={},{}
   for i=1,edge do
    local column,fill={},{}
    local row=profile[i]
    for y=1,height do
     local material=if y>27 then M.Basalt elseif y%13==0 then M.Limestone elseif y%13<4 then M.Rock else M.Sandstone
     local a,b=table.create(edge,material),table.create(edge,0)
     for j=1,edge do
      local v=row[j]-y+1
      if v>0 then
       b[j]=math.min(1,v)
       if v<1.4 and y<9 then a[j]=M.Ground end
      end
     end
     column[y]=a fill[y]=b
    end
    mats[i]=column dens[i]=fill
   end
   terrain:WriteVoxels(Region3.new(V(x0*4,0,z0*4),V((x0+edge)*4,height*4,(z0+edge)*4)),4,mats,dens)
  end
 end
end

local function mapFloor()
	-- Sample the geological layers in 192-stud tiles to avoid a large allocation.
	-- A half-occupied top cell keeps the smooth terrain surface at Y~0.016.
	-- A full top cell would bury road markings and raise stations two studs.
	local t=workspace.Terrain
	t:SetMaterialColor(M.Sand,C(162,121,82))
	t:SetMaterialColor(M.Sandstone,C(175,125,88))
	t:SetMaterialColor(M.Ground,C(158,121,95))
	t:SetMaterialColor(M.Rock,C(122,86,70))
	t:SetMaterialColor(M.Slate,C(177,141,103))
	t:SetMaterialColor(M.Mud,C(131,94,66))
	t:FillBlock(F(0,-14,0),V(1792,28,1792),M.Sandstone)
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
					if math.abs(v-3)<1.4 then e=-.49 end
					a[z]=if e>.33 then M.Sandstone elseif e>.03 then M.Sand elseif e>-.22 then M.Ground elseif e>-.42 or dist <625 then M.Slate else M.Mud
					b[z]=1
				end
				mats[x]={a,a}
				dens[x]={b,skin}
			end
			t:WriteVoxels(region,4,mats,dens)
		end
	end
	-- Hollow out the old field plant below The Sink. The west railbed stays level.
	t:FillBlock(F(40,-8,368),V(72,32,80),M.Air)
	escarpment()
	-- A shallow, stagnant basin with a silt bed and eight exit ramps.
	t.WaterColor=C(51,66,43)
	t.WaterTransparency=.13 t.WaterReflectance=.26
	t.WaterWaveSize=.063 t.WaterWaveSpeed=2
	local pit=Region3.new(V(-48,-8,-92),V(48,4,4))
	local beds,depths=t:ReadVoxels(pit,4)
	for i=1,24 do
		for k=1,24 do
			local x,z=4*i-50,4*k-50
			if x*x+z*z<45^2 then
				beds[i][1][k]=M.Mud depths[i][1][k]=1
				beds[i][2][k]=M.Air depths[i][2][k]=0
				beds[i][3][k]=M.Air depths[i][3][k]=0
			end
		end
	end
	t:WriteVoxels(pit,4,beds,depths)
	-- Water is stored separately from solid occupancy. Clear the caliche
	-- first or a half-full surface voxel will continue to render as sand.
	for i=1,24 do
		for k=1,24 do
			if (4*i-50)^2+(4*k-50)^2<45^2 then
				beds[i][2][k]=M.Water depths[i][2][k]=.73
			end
		end
	end
	t:WriteVoxels(pit,4,beds,depths)
	-- Keep arrivals inside the playable county. Only the far skyline lies outside.
	local boundary=model(workspace.Frontier,"Outer rim")
	for i=0,3 do
		local wall=shape(boundary,angle(i*90)*F(0,90,475),V(962,197,8),dust,stone,true)
		wall.Transparency=1
		wall.CastShadow=false
	end
end


local function rod(m,f,x,y,z,xx,yy,zz,thick,col,mat,solid)
	return beam(m,(f*F(x,y,z)).Position,(f*F(xx,yy,zz)).Position,thick,col,mat,solid)
end
local function tubeZ(m,f,length,diam,col,mat,solid)
	return shape(m,f*A(0,pi/2,0),V(length,diam,diam),col,mat,solid,"Drum")
end

-- Wind scours the high points white and leaves red dirt in the low spots.
-- Use broad, low deposits instead of vertical rock faces along the horizon.
local function shelf(m,f,w,h,d)
	shape(m,f*F(0,h*.34,0),V(w,h*1.43,d),shade(dust,n(.84,1.12)),M.Sandstone,false,"Wedge")
	shape(m,f*F(-w*.14,h*.43,d*.38)*A(.014,.23,.026),V(w*.77,h*.58,d*.48),shade(dust,.87),M.Sandstone)
	shape(m,f*F(-w*.14,h*.63,d*.38)*A(.014,.23,.026),V(w*.78,h*.23,d*.5),shade(chalk,.9),M.Limestone)
end

local function bareThorn(m,f,r)
	local bark=C(73,56,40)
	local lean=n(-1,1)*r
	rod(m,f,0,-.22,0,lean,2.74*r,0,.34*r,bark,M.Wood)
	for j=1,3 do
		local a=f*F(lean,2.74*r,0)*angle(j*119+n(-22,22))
		local h=n(1.58,2.66)*r
		local p=n(2.07,3.64)*r
		rod(m,a,0,0,0,p*.41,h*.89,.09*r,.23*r,bark,M.Wood)
		rod(m,a,p*.41,h*.89,.09*r,p,h,.56*r,.14*r,bark,M.Wood)
		rod(m,a,p*.62,h*.93,.23*r,p*.77,h+.86*r,-1.5*r,.085*r,bark,M.Wood)
		if j==1 then rod(m,a,p,h,.56*r,p*1.23,h+.78*r,.96*r,.08*r,bark,M.Wood) end
	end
end

local function tuft(m,f,r)
	local straw=if n(0,1)>.51 then C(145,120,78) else C(183,146,92)
	for j=1,4 do
		local h=n(.45,1.08)*r
		shape(m,f*angle(j*90)*F(0,h*.37,h*.14)*A(-n(.19,.82),0,0),
			V(n(.1,.23)*r,h,.17*r),shade(straw,n(.73,1.22)),M.Grass,false,"Wedge")
	end
end

local function gravel(m,f,r)
	local hue=if pick(1,4)==1 then chalk else dust
	for i=1,4 do
		local s=r*n(.15,.88)
		local pos=f*F(n(-1.31,1.17)*r,s*.1,n(-.82,.95)*r)*A(.13,n(0,pi),n(-.22,.22))
		shape(m,pos,V(s*1.4,s*.68,s),shade(hue,n(.69,1.1)),M.Limestone,false,if i%2==0 then "Wedge" else nil)
	end
end

local function nearSite(x,z)
	if R.inDock(x,z,16,16) or x*x+z*z<98^2 or math.abs(z-12)<12 then return true end
	if x>-7 and x<86 and z>317 and z<425 then return true end
	for _,s in sites do
		if (x-s[1])^2+(z-s[2])^2<70^2 then return true end
		local t=math.clamp((x*s[1]+z*s[2])/(s[1]^2+s[2]^2),0,1)
		if (x-t*s[1])^2+(z-t*s[2])^2<10^2 then return true end
	end
	return false
end

local function plains(root)
 -- Low broken ridges between, never across, the main approaches. They
 -- create occlusion and cover on foot without burying district objectives.
 if not editPreview then
  local t=workspace.Terrain
  for _,ridge in {
   {-219,8,49,11},{-328,-88,36,18},{-241,-219,63,17},{-27,-205,44,13},
   {65,-276,65,24},{242,-43,59,14},{355,13,47,24},{275,216,50,17},
   {130,241,51,14},{-116,230,73,21},{-240,244,43,25},{-279,359,55,19},
   {377,224,44,17},{-323,-333,52,25},{218,-330,76,24},{-74,338,54,16}
  } do
   for k=-4,4 do
    local x=ridge[1]+k*ridge[3]/4
    local z=ridge[2]+math.sin(.51*k+ridge[1])*.26*ridge[3]
    if not nearSite(x,z) and not R.inDock(x,z,100,100) and math.abs(z-12)>38 then
     local r=ridge[4]*(1.28-.12*math.abs(k))
     t:FillBall(V(x,-.43*r,z),r,if k%3==0 then M.Sandstone else M.Ground)
    end
   end
  end
 end
	local m=model(root,"Llano Estacado")
	for i=1,38 do
		local f=angle(i*360/38)*F(0,0,n(582,684))*angle(n(-33,33))
		local w,h,d=n(112,213),n(3,11),n(82,141)
		if editPreview then shelf(m,f,w,h*11,d) end
	end
	for i=1,290 do
		local x,z=n(-427,427),n(-432,432)
		if not nearSite(x,z) then
			local f=F(x,0,z)*angle(n(0,360))
			local r=n(.65,2.1)
			gravel(m,f,r)
			if i%2==0 then tuft(m,f*F(r*.76,0,1.1),r) end
			if i%3==0 then bareThorn(m,f*F(-1,0,1),n(.55,1.51)) end
			if i%5==1 then
				local d=n(7,19)
				local h=n(.39,1.56)
				shape(m,f*F(0,h*.17,0)*A(.045,0,.05),V(d,h,d*.51),shade(dust,.88),M.Limestone,false,"Wedge")
				shape(m,f*F(-.14*d,h*.14,d*.25)*A(-.038,pi,-.046),V(d*.7,h*.69,d*.24),bone,M.Limestone,false,"Wedge")
			end
		end
	end
	for i=1,24 do
		local f=angle(i*15)*F(0,1.2,n(96,281))
		local src=shape(m,f,V(6,1,12),bone,M.Sand)
		src.Transparency=1
		src.CastShadow=false
		dustMotes(src,n(13,27),n(.66,1.24))
	end
end

local function telegraph(m,f,h,broke)
	local bark=C(77,55,38)
	shape(m,f*F(0,h*.44,0),V(.44,h*1.12,.44),bark,M.Wood)
	if broke then
		shape(m,f*F(.04,h+.48,0),V(.23,1.17,.4),dust,M.Wood,false,"Wedge")
		rod(m,f,.4,0,.6,4,.44,9,.46,bark,M.Wood)
		return nil
	end
	shape(m,f*F(0,h-1.19,0),V(.33,.4,6.93),shade(bark,.82),wood)
	for s=-1,1,2 do
		tube(m,f*F(0,h-.74,s*2.73),.57,.44,diesel,metal)
		rod(m,f,0,h-3.51,0,0,h-1.29,s*2.22,.11,dark,rust)
	end
	return (f*F(0,h-.51,2.73)).Position
end
local function railroad(root)
	local m=model(root,"Abandoned westbound")
	for side=-1,1,2 do
		local route=F(side*76,0,56)
		local function from(x,y,z) return route*F(side*x,y,z) end
		for k=1,156 do
			if k%11==0 or k%27==0 then continue end
			shape(m,from(2.52*k-.98,.092,n(-.11,.11))*angle(n(-3.4,3.4)),
				V(n(.56,.88),.23,n(6.52,7.31)),shade(C(99,75,54),n(.69,1.17)),wood)
		end
		for k=1,20 do
			local mid=19.6*k-9.8
			shape(m,from(mid,.012,0)*angle(n(-1,1)),V(19.72,.157,n(8.36,10.14)),shade(C(113,94,75),n(.83,1.12)),M.Pebble)
			for s=-1,1,2 do
				if k==9 and s==side then
					shape(m,from(mid,.26,3.8*s)*angle(side*-13),V(16.54,.27,.22),copper,rust)
				else
					local p=from(mid,.166,2.2*s)
					shape(m,p,V(19.47,.26,.19),dark,rust)
					shape(m,p*F(0,.146,0),V(19.52,.117,.31),shade(steel,n(.72,.98)),metal)
				end
			end
			if k%3==2 then
				tuft(m,from(mid,0,-4.22),n(.54,1.53))
				gravel(m,from(mid,0,4.15),.92)
			end
		end
		local prev
		for i=0,9 do
			local f=from(14+41*i,0,-25)*A(0,n(-.08,.08),n(-.19,.19))
			local broken=i%4==3
			local here=telegraph(m,f,if broken then n(4,8) else n(14,17),broken)
			if prev and here then wire(m,prev,here,n(2,5))
			elseif prev then wire(m,prev,prev+V(7*side,-14,0),.33) end
			prev=here
		end
	end
end

-- The county highway crosses two straight tracks before the east points.
-- Keep the rails exposed through the planking and the signals outside
-- both loading gauges. The signals have no power.
local function gradeCrossing(root)
	local m=model(root,"Perdido crossing")
	for _,z in {56,69} do
		for _,dz in {-4.3,-3.05,-1.15,0,1.15,3.05,4.3} do
			local timber=shape(m,F(103,.258,z+dz),V(14.1,.129,if math.abs(dz)<2 then 1.11 else 1.22),
				if dz==0 or dz>3 then C(94,71,51) else C(117,93,70),wood)
			timber.Name="Timber deck"
			for _,side in {-1,1} do
				shape(m,F(103+side*5.62,.326,z+dz),V(.23,.06,.23),steel,rust)
			end
		end
	end
	for _,side in {-1,1} do
		local cf=F(103+side*9.6,0,62.5+side*16)*angle(if side==1 then 0 else 180)*A(0,0,side*.053)
		shape(m,cf*F(0,.48,0),V(1.72,.92,1.71),soot,stone)
		tube(m,cf*F(0,5.65,0),10.9,.45,copper,rust)
		for _,d in {-1,1} do
			local arm=cf*F(0,9.61,.29+.12*d)*A(0,0,d*.56)
			shape(m,arm,V(6.31,.78,.19),chalk,metal)
			for _,k in {-1,1} do
				shape(m,arm*F(k*2.46,0,.099),V(.86,.77,.04),brick,rust)
			end
			local face=cf*F(d*1.14,6.53,.3)
			shape(m,face,V(2.35,.24,.52),soot,rust)
			tube(m,face*A(pi/2,0,0),.59,2.06,coal,metal)
			tube(m,face*F(0,0,.32)*A(pi/2,0,0),.18,1.21,C(68,28,22),M.Glass)
			shape(m,face*F(0,.76,.63)*A(.13,0,0),V(1.57,.11,1.32),dark,rust)
		end
	end
end

local function countyRoads(root)
	local m=model(root,"Farm roads")
	gradeCrossing(root)
	-- Use the same count of road sections so the seeded ruins beyond
	-- the yard keep their positions. Turn south clear of the switch.
	local east={{103,40,0},{103,55,0},{103,70,0},{106,84,26},{117,93,70},
		{131,96,84},{146,97.6,84},{161,99.2,84},{176,100.8,84}}
	local function station(i)
		local b=east[i]
		return F(b[1],0,b[2])*angle(b[3]+180)
	end
	shape(m,F(191,.15,102.4)*angle(264),V(12.8,.12,15.34),C(81,72,62),M.Asphalt)
	for j,s in sites do
		local dest=V(s[1],0,s[2])
		local road=CFrame.lookAt(V(0,0,0),dest)
		local highway=j==2 or j==3 or j==4
		local start=if j==1 then 174 elseif j==2 then 192 elseif j==5 then 202 else 84
		local pieces=if j==4 then #east else math.floor((dest.Magnitude-start-19)/15)
		for i=1,pieces do
			local mid=start+.27+(i-1)*15
			local section=if j==4 then station(i) else road*F(0,0,-mid)
			local base=section*F(n(-.46,.46),.145+.01*(i%2),0)
			local edge=if highway then 6.4 else 4.56
			local stripe=i%6~=4 and i%5~=1
			local coat=if highway then C(86,76,64) else C(149,112,80)
			if i%8~=3 then
				shape(m,base*angle(n(-1.6,1.6)),V(2*edge,.102,15.31),shade(coat,n(.95,1.12)),if highway then M.Asphalt else M.Ground)
			else
				for k=-1,1,2 do
					shape(m,base*F(k*edge*.52,.03,n(-1,1))*A(0,n(-.15,.15),k*.035),
						V(edge*.87,.18,13.77),shade(coat,n(.91,1.07)),if highway then M.Asphalt else M.Ground)
				end
			end
			for k=-1,1,2 do
				shape(m,base*F(k*(edge-.37),-.055,0)*angle(n(-4,4)),V(n(.58,2.47),.18,n(12,17)),shade(dust,n(.79,1.04)),M.Pebble)
				if stripe then
					shape(m,base*F(k*(if highway then .26 else 2.68),.069,0)*angle(n(-.5,.5)),
						V(if highway then .15 else .67,.04,n(5.87,11)),if highway then shade(gold,n(.77,1.06)) else C(122,89,64),M.Sandstone)
				end
			end
			if i%3==0 then
				local f=section*F(edge+1.17,0,0)
				tuft(m,f,n(.61,1.32))
				gravel(m,f*F(1,0,.54),1.21)
			elseif highway then
				local p=base*F(n(-4,2),.092,n(-4,4))*angle(n(-26,26))
				rod(m,p,-2.6,0,0,0,0,.72,.056,dark,M.Asphalt)
				rod(m,p,0,0,.72,2.11,0,-.59,.046,dark,M.Asphalt)
			end
		end
		local shoulder=if j==4 then station(6)*F(10.6,0,0) else road*F(10.6,0,-start-18)
		local f=shoulder*angle(-16)*A(.04,0,n(-.27,.19))
		shape(m,f*F(0,3.19,0),V(.34,7.72,.38),soot,M.Wood)
		sign(m,f*F(0,6.24,.25),10.43,2.04,s[3],if highway then diesel else soot,bone,true)
		shape(m,f*F(3.35,5.61,.373)*A(0,0,-.14),V(2.29,.41,.08),brick,rust)
		gravel(m,f,1.6)
	end
end

local function tank(m,f,height,diameter,col,collapsed)
	local half=height/2
	tube(m,f*F(0,half,0),height,diameter,col,rust,true)
	tube(m,f*F(0,height,0),.27,diameter+.42,soot,rust)
	for i=1,3 do
		tube(m,f*F(0,height*i/4,0),.24,diameter+.17,if i==2 then steel else soot,rust)
	end
	for i=0,10 do
		local face=f*angle(i*360/11)
		local drip=n(.62,height*.69)
		shape(m,face*F(0,height-.5*drip,diameter*.5),V(n(.12,.44),drip,.072),shade(brick,n(.78,1.03)),rust)
	end
	if not collapsed then
		tube(m,f*F(-diameter*.31,height+1.03,0),2.19,.72,soot,metal)
		tube(m,f*F(-diameter*.31,height+2.23,0),.39,1.3,brick,rust)
	else
		shape(m,f*F(-.12*diameter,height+.16,0)*A(0,.09,-.041),V(.53*diameter,.22,.43*diameter),coal,metal)
	end
end
local function drum(m,f)
	local t=f*F(0,1.43,0)
	tube(m,t,2.83,2.05,shade(brick,n(.72,1.22)),rust,true)
	for _,h in {-.76,.76} do tube(m,t*F(0,h,0),.12,2.11,steel,rust) end
end

-- Rusting counterweights and drooping bridle cables. No motors, particles or animation.
local function jack(root,f,down)
	local m=model(root,if down then "Buckled pump frame" else "Abandoned beam pump")
	local heel=if down then 4.4 else 13.6
	local tilt=if down then -.22 else -.255
	local pivot=f*F(0,heel,0)
	local arm=pivot*A(0,0,tilt)
	shape(m,f*F(-.37,.19,0),V(19.7,.52,6.7),steel,stone,true)
	for k=-1,1,2 do
		shape(m,f*F(0,.71,k*2.41),V(17.43,.59,.57),soot,rust)
		local x=if down then -6.8 else -3.8
		rod(m,f,x,.91,k*2.33,0,heel,k,.63,brick,rust,true)
		rod(m,f,3.03,.91,k*2.33,0,heel,k,.53,dark,rust,true)
		rod(m,f,x*.46,heel*.57,k*1.67,1.63,heel*.57,k*1.67,.28,steel,rust)
		rod(m,f,x*.46,heel*.57,k*1.67,3,.76,k*2.32,.21,steel,rust)
	end
	tubeZ(m,pivot,3.28,1.4,steel,rust,true)
	shape(m,arm*F(.47,.68,0),V(19.79,.84,1.01),shade(steel,.74),metal,true)
	for _,s in {-1,1} do
		shape(m,arm*F(.45,.66+s*.49,0),V(20.11,.17,1.67),if s==-1 then dark else brick,rust)
	end
	local motor=f*F(-7.4,if down then 1.46 else 3.12,0)
	shape(m,motor,V(3.85,3.12,3.46),soot,rust,true)
	for s=-1,1,2 do
		tubeZ(m,motor*F(0,0,2.12*s),.74,3.02,steel,rust)
		local shaft=motor*F(0,0,2.65*s)*A(0,0,if down then 1.25 else .49)
		shape(m,shaft,V(6,.61,.37),brick,rust)
		shape(m,shaft*F(-2.15,0,0),V(2.45,2.07,.84),dark,metal)
		beam(m,(shaft*F(2.18,0,0)).Position,(arm*F(-8.42,.8,1.1*s)).Position,.24,brick,rust)
	end
	-- The broad curved horse head is segmented like a weathered cast-iron shell.
	local mask=arm*F(9.31,.61,0)*A(0,0,if down then -1.17 else .17)
	for i=-2,2 do
		local skin=mask*F(2.02-.11*(i+.41)^2,i*1.34,0)*A(0,0,.16*(i+.41))
		shape(m,skin,V(1.17,1.48,2.21),shade(copper,n(.82,1.03)),rust)
		for _,s in {-1,1} do
			beam(m,(skin*F(0,0,s*.83)).Position,(mask*F(-.32,.04,s*.83)).Position,.31,brick,rust)
		end
	end
	local head=mask*F(2.41,-2.79,0)
	if not down then
		local tip=f:PointToObjectSpace(head.Position)
		local casing=f*F(tip.X,2.49,0)
		tube(m,casing,4.98,.38,steel,rust)
		tube(m,casing*F(0,-.65,0),.79,1.18,dark,rust)
		for _,s in {-1,1} do
			beam(m,(head*F(0,0,1.08*s)).Position,(casing*F(0,2.49,.2*s)).Position,.095,steel,metal)
		end
	else
		shape(m,f*F(13.02,.69,-.82)*A(.82,.05,-.14),V(7,1.04,1.44),brick,rust,true)
	end
end

local function rig(m,f,h,base,nsections,broken)
	local tower=model(m,"Stripped lattice")
	local function side(i,v)
		local width=base*(1-.78*v)
		return (f*angle((i%4)*90)*F(width*.5,v*h,width*.5)).Position
	end
	for i=0,3 do
		local corner=side(i,0)
		beam(tower,corner,side(i,1),.44,if i%2==0 then soot else brick,rust,true)
		for k=1,nsections do
			local v=(k-1)/nsections
			local top=k/nsections
			local nextPt=side(i+1,top)
			beam(tower,side(i,top),nextPt,.21,soot,rust)
			beam(tower,side(i,v),nextPt,.15,steel,rust)
			if not broken or (i+k)%2==0 then beam(tower,side(i+1,v),side(i,top),.16,shade(steel,.88),metal) end
		end
	end
	if broken then
		shape(tower,f*F(.26,h+.37,0)*A(-.74,0,.36),V(5.04,.42,4.86),steel,rust)
	else
		shape(tower,f*F(0,h*.64,0),V(base*.68,.55,base*.68),soot,rust,true)
		shape(tower,f*F(0,h+.19,0),V(base*.32,.52,base*.37),steel,metal)
		tubeZ(tower,f*F(0,h+.81,0),1.43,2.3,dark,rust)
		local u=(f*F(0,h-1,0)).Position
		local v=(f*F(0,h*.28,0)).Position
		beam(tower,u,v,.14,dark,metal)
		shape(tower,F(v),V(.92,2.76,.84),steel,metal)
	end
end

-- Some leases failed in place. Others were stripped into long windrows.
-- Keep the detached metal outside the playable road corridors.
local function boneyard(root,x,z,yaw)
 local pile=model(root,"Beam graveyard")
 local frame=F(x,0,z)*angle(yaw)
 for i=-2,2 do
  local anchor=frame*F(i*22,n(-.95,-.15),n(-6,6))*angle(n(-20,20)+(i%2)*180)
  jack(pile,anchor*A(n(-.16,.18),0,n(-.15,.15)),true)
  local rib=anchor*F(-3.1,1.1,9.7)*A(0,.34,.04)
  for j=-2,2 do
   local section=rib*F(j*2.3,0,0)*A(n(-.25,.35),.15,n(-.6,.35))
   shape(pile,section,V(.2,2.4,4.8),if j%2==1 then brick else soot,rust,false,"Wedge")
  end
  shape(pile,rib*F(0,.25,-2),V(14,.46,.41),steel,rust)
  tubeZ(pile,anchor*F(2.1,1.3,-6),.9,3.4,soot,rust)
  for j=1,3 do
   local side=anchor*F(n(-11,10),.7,n(4,8))*angle(n(-22,22))
   shape(pile,side*A(.08,-.02,.05),V(n(2,5),.21,.6),copper,rust)
   tuft(pile,side*F(0,0,1.2),n(.54,1.23))
  end
 end
end

local function oilLeases(root)
	local m=model(root,"Dry leases")
	local keep=terrainSeed
	boneyard(m,259,207,17)
	boneyard(m,-287,-195,-42)
	terrainSeed=keep
	-- Two sketched against the horizon, the others long since knocked over.
	rig(m,F(202,-.51,-47)*A(0,.27,.036),48,14,6,false)
	jack(m,F(-128,0,-12)*angle(36)*A(.07,0,.19),true)
	for _,r in {
		{-182,-195,-26},{-165,128,30},{247,-251,-102},{-95,277,34},{377,233,120},
		{-382,-227,47},{301,-61,-27},{-229,-312,-30},{177,270,52},{89,-368,23}
	} do
		local f=F(r[1],0,r[2])*angle(r[3])
		jack(m,f,true)
		if math.abs(r[1])>150 then
			local g=f*F(-3.1,2.14,7.21)*A(.04,0,1.58)
			rig(m,g,31.87,9.87,4,true)
		end
	end
	local pad=F(121,0,36)*angle(-12)
	tank(m,pad,9.26,13.41,dust,true)
	tank(m,pad*F(14.1,3.8,2.8)*A(.19,0,-1.37),11.61,11.6,brick,true)
	local f=F(-126,.1,87)*angle(61)
	shape(m,f*F(0,.19,0),V(12,1,12),dust,stone,true)
	rig(m,f*A(-.19,0,.33),12,10.7,2,true)
end

local function wrecker(m,f,col)
	local h=model(m,"Roadside hulk")
	local body=f*F(0,1.62,0)*A(.045,0,.059)
	shape(h,body,V(6.12,1.35,13.04),col,rust,true)
	shape(h,body*F(0,.81,-4.57),V(5.82,.38,3.96),soot,rust)
	shape(h,body*F(0,.68,4.45)*A(-.25,.06,0),V(6.23,.43,4.1),steel,rust)
	shape(h,body*F(-.28,3.27,-.52)*A(.06,0,.12),V(5.97,.22,6.15),shade(col,.88),rust,true)
	shape(h,body*F(0,1.34,-1),V(5.27,1.11,.76),dark,M.Fabric)
	for s=-1,1,2 do
		shape(h,body*F(0,-.37,6.59*s)*A(.02,.057,.06),V(6.53,.58,.46),steel,metal)
		for i=-1,1,2 do
			local axle=f*F(3*s,1.04,4.55*i)
			shape(h,axle,V(.74,2.61,2.61),coal,M.SmoothPlastic,true,"Drum")
			shape(h,axle,V(.82,1.58,1.58),brick,rust,false,"Drum")
			shape(h,axle,V(.98,.81,.81),steel,metal,false,"Drum")
			rod(h,body,s*2.91,.84,3.46*i,s*2.54,3.19,i*2.49-.39,.21,shade(col,.72),rust)
			tubeZ(h,body*F(i*2.27,.36,6.64*s),.22,.64,dark,metal)
		end
	end
	shape(h,body*F(3.51,1.26,1.42)*angle(33),V(.22,1.42,3.67),brick,rust)
end
local function leanFence(m,f,count)
	local last
	for i=1,count do
		local f1=f*F((i-1)*6.4,0,0)*A(n(-.32,.42),0,n(-.18,.18))
		local h=n(3.46,5.28)
		shape(m,f1*F(0,h*.47,0),V(.19,h,.21),soot,M.Wood)
		if last and i%6~=0 then
			for k=1,2 do
				beam(m,(last*F(0,1.21*k+.41,0)).Position,(f1*F(0,1.21*k+.49,0)).Position,.069,dark,metal)
			end
		end
		last=f1
	end
end

-- Corrugated rail-side sheds use orthogonal girts under partially stripped sheets.
local function shed(root,f,title,damaged)
	local m=model(root,title)
	shape(m,f*F(0,5.51,-11.72),V(29.12,11.02,.47),steel,rust,true)
	for j=-1,1,2 do
		local side=f*F(14.64*j,0,0)
		for k=-2,2 do
			local z=k*5.72
			shape(m,side*F(0,5.8,z),V(.39,11.61,.41),soot,rust,true)
			rod(m,side,0,11.44,z,-14.64*j,16.35,z,.36,steel,rust)
			if k~=2 and (not damaged or j<0 or k>0) then
				local p=side*F(0,5.47,z+2.86)
				shape(m,p,V(.22,10.94,5.72),shade(sage,n(.62,1)),rust,true)
				for r=-2,2 do shape(m,p*F(.12*j,0,r),V(.1,10.92,.11),shade(steel,.94),metal) end
			end
			if k~=2 and (not damaged or j==1 and k<0 or j==-1 and k~=-1) then
				local slope=side*F(-7.22*j,14.18,z+2.86)*A(0,0,-j*.322)
				shape(m,slope,V(16.13,.31,5.79),if k%2==0 then shade(dust,.78) else steel,rust,true)
			end
		end
		shape(m,side*F(0,11.55,0),V(.38,.52,24.15),brick,rust)
		if not damaged or j==-1 then
			shape(m,side*F(-2.91*j,5.56,11.66),V(6,11.11,.64),diesel,rust,true)
			for i=1,4 do shape(m,side*F(-1.22*i*j,5.65,12.03),V(.14,10.84,.16),soot,rust) end
		else
			rod(m,side,0,11,11.44,2.65,2.02,16.7,.47,brick,rust,true)
			shape(m,side*F(-1.66,1.09,13.8)*A(.22,.06,.47),V(7,.48,5.22),copper,rust,true)
		end
	end
	for i=-2,2 do
		shape(m,f*F(0,11.42,i*5.73),V(29.31,.34,.29),dark,rust)
		shape(m,f*F(0,14.02,i*5.73),V(.22,4.6,.27),brick,rust)
	end
	shape(m,f*F(0,16.46,0),V(.72,.56,23.74),steel,rust)
	sign(m,f*F(0,12.87,11.93)*A(0,0,if damaged then .069 else -.017),
		20.1,3.51,title,if damaged then brick else diesel,bone,true)
	shape(m,f*F(0,2.99,-10),V(20,5.9,2.03),soot,wood,true)
	for i=0,2 do
		shape(m,f*F(0,1.4+2*i,-8.72),V(20.14,.22,1.87),dust,wood)
		for j=1,3 do
			shape(m,f*F(n(-8.8,8.8),2.1+2*i,-8.4)*angle(n(-23,23)),V(n(.55,1.57),1.27,1.6),shade(copper,n(.64,1.34)),rust)
		end
	end
	drum(m,f*F(8,0,-3))
end
local function gin(root,f)
	local m=model(root,"Cotton Gin")
	shed(m,f*F(-3,0,-31),"NORTH  GIN",false)
	shed(m,f*F(-35,0,-7)*angle(86),"BALE  HOUSE",true)
	for _,i in {0,1,2} do
		local t=f*F(27,0,-21+14*i)
		local h=19.65+2.27*i
		if i==2 then
			tank(m,t*F(5,4.2,0)*A(-.15,0,-1.35),h,12.62,sage,true)
		else
			tank(m,t,h,12.62,sage,false)
			for j=1,4 do
				tube(m,t*F(0,h+.56+j*.71,0),.75,13-j*2.42,if j==1 then brick else steel,rust)
			end
			for j=1,7 do tube(m,t*F(0,h*j/8,0),.083,12.78,steel,metal) end
			shape(m,t*F(-6.59,h/2,0),V(.42,h,2.01),dark,rust)
			for j=1,16 do shape(m,t*F(-6.89,(h-1)*j/16,0),V(.14,.13,2.02),steel,rust) end
		end
	end
	local chute=f*F(15,0,-27)
	shape(m,chute*F(0,15,0),V(3.79,30.62,4.22),brick,rust,true)
	for i=0,5 do shape(m,chute*F(0,4+i*5,0),V(4.22,.38,4.71),dark,panel) end
	rod(m,chute,0,29,0,12,24,6,1.47,steel,rust)
	rod(m,chute,0,28,0,-16,14,1,1.17,dust,rust)
	-- Broken weighbridge and single frozen balance beam.
	local gate=f*F(-18,0,17)
	shape(m,gate*F(0,.17,0),V(7.22,.47,13.12),steel,panel,true)
	shape(m,gate*F(-3.25,3.76,0),V(.47,7.54,.73),dark,rust,true)
	shape(m,gate*F(-3.25,7.78,0)*A(0,0,-.09),V(6.12,.37,.44),copper,rust)
	tubeZ(m,gate*F(-1.67,7.69,.06),.87,1.21,soot,rust)
	tubeZ(m,gate*F(-1.67,7.69,.52),.09,.99,bone,metal)
	rod(m,gate,-1.67,7.69,.59,-1.31,7.91,.59,.065,coal,metal)
	for j=0,3 do
		local row=f*F(-53-j*5,0,18)
		shape(m,row*F(0,.126,0),V(2.03,.22,42.7),C(100,73,54),M.Ground)
		for i=-4,4 do
			local stalk=row*F(0,0,i*4.6)
			rod(m,stalk,0,0,0,-.19,2.03,.11,.13,soot,M.Wood)
			rod(m,stalk,-.07,1.01,.05,.76,1.78,.56,.07,steel,M.Wood)
			if pick(1,3)==2 then
				shape(m,stalk*F(.76,1.8,.56)*angle(57),V(.48,.47,.37),bone,M.Fabric)
			end
		end
	end
	leanFence(m,f*F(-61,0,44),9)
	wrecker(m,f*F(25,0,30)*angle(52),steel)
	-- A pair of stretchers bolted together from the gin's inspection tables.
	local room=f*F(-3,0,-31)
	for i=-1,1,2 do
		local cot=room*F(i*4.37,0,.42)*angle(i*4)
		for _,s in {-1,1} do
			shape(m,cot*F(0,1.06,s*3.71),V(3.66,.21,.19),steel,metal)
			for j=-1,1,2 do
				tube(m,cot*F(j*1.68,1.02,s*3.73),2.17,.15,soot,rust)
			end
		end
		shape(m,cot*F(0,1.47,0),V(3.48,.62,7.73),shade(dust,.93),M.Fabric,true)
		shape(m,cot*F(.27,1.91,-2.73)*angle(9),V(2.38,.44,1.54),bone,M.Fabric)
		shape(m,cot*F(0,1.84,1.59)*angle(3),V(3.72,.19,4.39),diesel,M.Fabric)
	end
	sign(m,room*F(-12.1,6.75,12.03),4.21,2.69,"A I D",bone,brick,true)
end

local function hotel(root,f)
	local m=model(root,"Hotel Settles")
	local tower=f*F(0,0,-34)
	local ochre=C(167,121,77)
	local cornice=C(180,154,113)
	-- A stepped, stripped Art Deco slab over the remains of the public dining room.
	shape(m,tower*F(0,46.2,0),V(36,63.4,23),ochre,M.Brick,true)
	shape(m,tower*F(0,80.5,0),V(27,6.2,20.4),dust,M.Brick,true)
	shape(m,tower*F(0,86.3,0),V(18,6,16.7),ochre,M.Brick,true)
	shape(m,tower*F(0,90.1,0),V(18.8,1.31,17.4),cornice,stone,true)
	for side=-1,1,2 do
		local face=tower*angle(if side==1 then 0 else 180)
		for bay=-3,3 do
			local frame=face*F(4.76*bay,0,11.51)
			shape(m,frame*F(0,46,0),V(3.71,59.21,.42),C(91,66,49),M.Brick)
			shape(m,frame*F(2.38,46.14,.45),V(.96,62.02,.89),cornice,stone)
			for floor=1,9 do
				local h=13.17+6.47*floor
				shape(m,frame*F(0,h,.28),V(2.85,4.26,.19),shade(soot,n(.32,.86)),metal)
				shape(m,frame*F(0,h-2.26,.54),V(3.24,.28,.88),dust,stone)
				if pick(1,3)==2 then
					shape(m,frame*F(0,h+.33,.42)*A(0,0,n(-.6,.6)),V(3.1,.47,.27),shade(dust,.68),wood)
				end
			end
			if math.abs(bay)<3 then
				shape(m,frame*F(0,80.65,-1),V(2.16,3.31,.26),dark,metal)
			end
		end
		shape(m,face*F(0,76.64,11.94),V(36.34,1.18,1.23),cornice,stone)
		shape(m,face*F(0,83.19,10.55),V(27.69,.67,1.8),cornice,stone)
		for j=-1,1 do
			local wall=tower*F(side*18.23,0,j*6.35)
			shape(m,wall*F(0,45.45,0),V(.58,61.45,4.72),shade(ochre,.86),M.Brick)
			for k=1,9 do
				shape(m,wall*F(side*.36,13.17+k*6.47,0),V(.25,4.01,2.52),shade(soot,n(.43,.98)),metal)
			end
		end
		local post=tower*F(side*14.89,0,13)
		shape(m,post*F(0,7.17,0),V(2.13,14.44,2.19),cornice,stone,true)
		shape(m,post*F(0,1.41,0),V(2.69,2.81,2.69),steel,stone,true)
		shape(m,post*F(0,13.42,0),V(3.19,1.54,3.19),dust,stone)
		shape(m,tower*F(side*17.19,7.09,0),V(1.95,14.18,24.1),ochre,M.Brick,true)
	end
	shape(m,tower*F(0,6.92,-11.41),V(33.77,13.84,1.42),ochre,M.Brick,true)
	shape(m,tower*F(0,14.61,2.05),V(38.79,1.81,29.63),dust,stone,true)
	shape(m,tower*F(0,10.69,15.31)*A(.057,0,-.046),V(24.6,1.12,8.2),diesel,rust,true)
	sign(m,tower*F(0,11.74,19.49)*A(.057,0,-.046),23.61,2.74,"H O T E L    S E T T L E S",soot,bone,true)
	for i=1,7 do
		local s=string.sub("SETTLES",i,i)
		local letter=tower*F(-19.6,67.7-i*6.4,13.4)*angle(22)
		sign(m,letter*A(0,0,if i==4 then -.45 else n(-.04,.04)),5.16,6.34,s,brick,bone,true)
		rod(m,tower,-20,67.7-i*6.4,13.1,-14.81,67.7-i*6.4,11.2,.31,soot,rust)
	end
	local desk=tower*F(-5,0,-4)
	shape(m,desk*F(0,1.6,0),V(16,3.2,3.7),soot,wood,true)
	shape(m,desk*F(0,3.4,0),V(16.56,.34,4.08),dust,M.Slate)
	sign(m,desk*F(0,1.91,1.89),8.44,1.43,"REGISTRATION",dust,soot)
	for _,s in {-1,1} do
		for j=1,3 do
			local b=f*F(s*31,0,-30+j*17.9)*angle(-s*90)
			local h=n(5,13)
			shape(m,b*F(0,.5*h,-4),V(17.3,h,1.71),shade(brick,n(.65,1.12)),M.Brick,true)
			shape(m,b*F(-7,h*.39,0),V(1.13,h*.78,10.43),shade(ochre,.76),M.Brick,true)
			shape(m,b*F(-1,h*.74,1)*A(.47,0,.15),V(13.51,.73,9.29),steel,stone,true)
			rod(m,b,7,0,5,4,h*.85,-4,.37,dark,rust,true)
			gravel(m,b*F(0,0,8),3.68)
		end
	end
	wrecker(m,f*F(-16.92,0,24)*angle(-23),brick)
	wrecker(m,f*F(21,0,37)*angle(-102),diesel)
	-- The stockyard auction office still has a ledger and a gavel on the rostrum.
	local shop=f*F(31,0,23)*angle(-90)
	shape(m,shop*F(0,3.83,-4.43),V(16.53,7.74,.52),shade(ochre,.63),M.Brick,true)
	shape(m,shop*F(6.91,3.71,-.49),V(.71,7.81,8.47),shade(ochre,.72),M.Brick,true)
	sign(m,shop*F(0,6.25,-4.16)*A(0,0,-.045),13.61,2.39,"LIVESTOCK   AUCTION",soot,chalk,true)
	local tableTop=shop*F(-1.3,0,.21)*angle(-7)
	shape(m,tableTop*F(0,2.81,0),V(6.26,.31,3.15),dust,wood,true)
	for i=-1,1,2 do
		shape(m,tableTop*F(2.33*i,1.42,0),V(.23,2.84,2.22),dark,rust,true)
		rod(m,tableTop,2.32*i,.22,0,-2.32*i,2.51,0,.15,steel,rust)
	end
	shape(m,tableTop*F(-1.44,3.12,0)*angle(11),V(1.77,.32,2.16),soot,M.Leather)
	shape(m,tableTop*F(-1.44,3.29,0)*angle(11),V(1.43,.032,1.91),bone,M.Fabric)
	tube(m,tableTop*F(1.71,3.05,-.24),.18,1.14,brick,M.Wood)
	tubeZ(m,tableTop*F(1.74,3.33,-.24),.83,.37,dark,M.Wood)
	rod(m,tableTop,.46,3.08,-.12,1.74,3.33,-.24,.12,soot,M.Wood)
	sign(m,tableTop*F(0,1.92,1.33),3.29,1.31,"LOT   62",diesel,bone,true)
	local gate=shop*F(4.44,0,1.08)*angle(-23)
	for _,s in {-1,1} do
		shape(m,gate*F(1.89*s,2.8,0),V(.38,5.61,.38),brick,rust,true)
	end
	for i=1,4 do
		shape(m,gate*F(0,i*1.1,0),V(3.87,.26,.29),soot,rust,true)
	end
	rod(m,gate,-1.81,4.46,0,1.81,1.04,0,.23,copper,rust)
end

local function hangar(m,f,gap)
	for i=0,13 do
		local a=(i+.5)*pi/14
		local ring=f*F(16*math.cos(a),16*math.sin(a)+1.93,0)*A(0,0,a)
		for s=-1,1,2 do
			if not gap or (i<3 or i>10 or s==1 and i>=7) then
				shape(m,ring*F(0,0,9.75*s),V(.3,3.72,19.57),shade(sage,n(.51,1.12)),rust,true)
			end
			for j=1,2 do
				shape(m,ring*F(.16,0,(j*10-.42)*s),V(.62,3.74,.32),soot,rust)
			end
		end
	end
	for side=-1,1,2 do
		shape(m,f*F(side*15.89,1.11,0),V(1.3,2.22,40.11),dust,stone,true)
		shape(m,f*F(side*13.26,6.24,19.61),V(6.48,12.48,.67),steel,rust,true)
	end
	shape(m,f*F(0,13.69,19.57),V(23.55,2.86,.82),soot,rust,true)
	sign(m,f*F(0,13.74,20.08),17.34,2.4,if gap then "HANGAR   03" else "W E B B    F I E L D",diesel,bone)
	shape(m,f*F(0,5.76,-19.46),V(26.86,11.52,.62),steel,rust,true)
end
local function airframe(root,cf)
	local m=model(root,"Transport wreck")
	local f=cf*F(0,2.6,0)*A(.054,-.02,-.107)
	local skin=C(126,128,113)
	tubeZ(m,f,26.11,6.44,skin,metal,true)
	for _,s in {-1,1} do
		for i=1,3 do
			tubeZ(m,f*F(0,.31*(if s<0 then i else 0),s*(12.04+i*1.96)),2.12,6.53-i*(if s<0 then 1.19 else .97),
				if i==3 then steel else shade(skin,n(.78,1.06)),metal,true)
		end
		for j=1,9 do
			shape(m,f*F(s*3.21,.52,12-j*2.49),V(.23,1,1.12),shade(soot,n(.41,1.13)),metal)
		end
		local wing=f*F(9.47*s,.81,.34)*A(0,.09*s,if s>0 then -.168 else -.037)
		shape(m,wing,V(14.6,.63,7.61),skin,metal,true)
		shape(m,wing*F(11*s,0,.26)*A(0,.19*s,-.04),V(8.13,.37,5.61),shade(skin,.77),rust,true)
		shape(m,wing*F(14.41*s,.04,0),V(.36,.42,4.65),brick,rust)
		shape(m,wing*F(0,0,-3.81),V(14.58,.59,.47),steel,rust)
		tubeZ(m,wing*F(0,-.52,2.94),7.89,2.72,steel,rust,true)
		tubeZ(m,wing*F(0,-.52,6.99),.34,2.34,coal,metal)
		shape(m,wing*F(0,-.53,7.22)*A(0,0,-.52*s),V(4.82,.22,.27),soot,rust)
		shape(m,f*F(4.34*s,2.21,-15.32)*A(0,-.155*s,.12*s),V(7.78,.32,3.84),steel,rust,true)
		shape(m,f*F(1.27*s,2.64,12.64)*A(.42,.25*s,-.43*s),V(2.83,.28,2.8),coal,metal)
	end
	for i=1,6 do
		tubeZ(m,f*F(0,0,-13+i*3.89),.27,6.56,shade(steel,n(.75,1.04)),rust)
	end
	shape(m,f*F(0,5.13,-15.14)*A(-.36,0,.164),V(.54,8.18,3.64),shade(skin,.84),rust,true)
	shape(m,f*F(-.54,8.91,-16.44)*A(-.36,0,.164),V(.63,1.05,3.69),brick,rust)
	sign(m,f*F(0,1.04,17.19),2,.71,"6 7",steel,chalk)
end
local function field(root,f)
	local m=model(root,"Webb Field")
	hangar(m,f*F(-10,0,-40),true)
	hangar(m,f*F(32,0,-39),false)
	airframe(m,f*F(-37,0,12)*angle(-26))
	for i=-6,6 do
		local tile=f*F(i*13,.05,0)
		shape(m,tile,V(12.88,.15,20.95),shade(steel,n(.73,.93)),M.Asphalt)
		if i~=4 and i~=-1 then
			shape(m,tile*F(1.3,.093,0),V(n(4,8.61),.044,.52),shade(chalk,.85),stone)
		end
	end
	local tower=f*F(45,0,22)
	shape(m,tower*F(0,12,0),V(8,24,9),dust,stone,true)
	shape(m,tower*F(0,24,0),V(15.61,1.31,16),steel,stone,true)
	shape(m,tower*F(0,25.75,0),V(12.3,2.71,12.43),soot,metal,true)
	for j=0,3 do
		for k=-1,1 do
			shape(m,tower*angle(90*j)*F(k*4,29.64,6)*A(.15,0,0),V(.35,5.49,.45),dark,rust)
		end
	end
	shape(m,tower*F(0,32.23,0)*A(.04,0,-.06),V(16,1.24,15.46),steel,rust)
	tube(m,tower*F(.2,36,0)*A(.1,0,-.23),9,.23,brick,rust)
	leanFence(m,f*F(-38,0,48),5)
end

local function refinery(root,f)
	local m=model(root,"Perdido Refinery")
	-- Diameter and band spacing vary between process vessels.
	local function stack(at,h,r,col)
		tube(m,at*F(0,h/2,0),h,r*2,col,rust,true)
		for i=1,7 do
			local y=i*h/8
			tube(m,at*F(0,y,0),if i==6 then 1.43 else .33,r*2.11,if i==6 then brick else soot,rust)
		end
		tube(m,at*F(0,h,0),.31,r*2.13,soot,rust)
		tube(m,at*F(0,h+.17,0),.21,r*1.78,coal,metal)
		for i=-1,1,2 do
			shape(m,at*F(i*.7,h*.47,r+.42),V(.13,h*.93,.22),soot,rust)
		end
		for i=1,math.floor(h/1.4) do
			if i%7~=1 then shape(m,at*F(0,1.29*i,r+.52),V(1.52,.16,.17),steel,metal) end
		end
	end
	 -- Paired, unlit exhaust towers and a broken transfer bridge carry
 -- Perdido above the nearer pump jacks when seen from the yard.
 local tops={f*F(-13,0,-42),f*F(-32,0,-42)}
 for index,anchor in tops do
  local h=if index==1 then 93 else 76
  local lean=anchor*A(0,0,if index==1 then .021 else -.037)
  for i=0,8 do
   local diameter=7.2-i*.29
   tube(m,lean*F(0,h*(i+.5)/9,0),h/9+.08,diameter,if i>=5 and i%2==0 then chalk elseif i>=4 then brick else soot,if i>=4 then stone else rust,true)
   tube(m,lean*F(0,h*(i+1)/9,0),.53,diameter+.38,steel,rust)
  end
  tube(m,lean*F(0,h+.27,0),.12,4.36,coal,metal)
  for _,y in {18,39,57} do
   tube(m,lean*F(0,y,0),.48,10,steel,panel)
   for j=0,7 do shape(m,lean*angle(j*45)*F(0,y+1.34,4.8),V(.17,2.6,.17),brick,rust) end
  end
 end
 for j=0,1 do
  local bridge=f*F(-22.5,39.27,-42+j*4-2)
  shape(m,bridge,V(17,.54,.38),steel,rust)
  shape(m,bridge*F(0,2.41,0),V(17,.31,.26),steel,rust)
  for i=-3,3 do shape(m,bridge*F(i*2.21,1.19,0)*A(0,0,if i%2==1 then .73 else -.73),V(.27,3.29,.28),brick,rust) end
 end
	local f1=f*F(-25,0,-11)
	stack(f1*A(.014,0,.049),41.62,4.18,sage)
	stack(f1*F(-11,0,2.6)*A(.18,0,-.13),34,3.12,brick)
	stack(f1*F(4.3,2.01,16.13)*A(1.63,.07,.15),28.16,3,dust)
	for j=-1,1 do
		local pipe=f1*F(j*2.11,0,5.12)
		tube(m,pipe*F(0,11.95,0),23.91,.99,if j==1 then steel else copper,rust)
		tubeZ(m,pipe*F(0,23.74,-1.45),3.61,.93,steel,rust)
		tubeZ(m,pipe*F(0,1.31,4.02),8.71,1.03,brick,rust,true)
	end
	for s=-1,1 do
		local entry=f*F(24.4,0,19*s)
		tank(m,entry,if s==1 then 10.66 else 16.12,16.1,if s==0 then brick else diesel,true)
		for k=-1,1 do
			local p=entry*F(k*1.44,17,0)
			tube(m,p,5,.87,dark,rust)
		end
	end
	local rack=f*F(0,0,-23)
	for j=-2,2 do
		local a=rack*F(j*9.3,0,0)
		for i=-1,1,2 do
			shape(m,a*F(0,5.48,i*3.7),V(.43,10.96,.49),dark,rust,true)
			rod(m,a,0,2.25,3.7*i,0,10,-3.7*i,.23,steel,rust)
		end
		shape(m,a*F(0,10.77,0),V(.68,.67,9.23),dark,rust)
	end
	for k=-1,1 do
		local p=rack*F(0,11.84,k*2.21)
		shape(m,p,V(42,1.56,1.56),if k==0 then copper else steel,rust,true,"Drum")
		for i=-2,2 do shape(m,p*F(i*9.26,0,0),V(.67,1.86,1.86),soot,metal,false,"Drum") end
	end
	shape(m,rack*F(0,15.65,0),V(34.4,6,.7),brick,rust)
	sign(m,rack*F(0,15.63,.42)*A(0,0,-.019),32,5.06,"P E R D I D O    /    P O S E I D O N",dust,coal,true)
	for _,k in {-1,1} do shape(m,rack*F(13*k,15.82,.71)*A(0,0,.11*k),V(.47,5.58,.13),brick,rust) end
	shed(m,f*F(4,0,-48),"PAYROLL",true)
	leanFence(m,f*F(17,0,36),6)
	tank(m,f*F(46,5,8)*A(.09,.03,-1.55),18,13,steel,true)
	for k=1,8 do
		local f2=f*F(n(34,48),0,n(-32,-13))
		drum(m,f2)
	end
	wrecker(m,f*F(-25,0,40)*angle(65),brick)
end

local function relay(root,f)
	local m=model(root,"Signal Hill")
	local site=f*F(0,0,-37)
	-- Low weathered limestone rise. The relay lost its top in a long-ago storm.
	for i=0,15 do
		local side=site*angle(i*22.5)
		local r=if i==0 then 11 else n(11,18)
		local h=n(4.32,8.41)
		shape(m,side*F(0,.4,r*.67)*angle(180),V(8,h*1.91,r),shade(dust,n(.84,1.07)),M.Limestone,true,"Wedge")
		shape(m,side*F(0,2.61,6)*angle(n(-13,13)),V(4.79,5.44,6.63),bone,M.Sandstone,true)
	end
	shape(m,site*F(0,6.99,0),V(16,3.6,16),steel,stone,true)
	local frame=site*F(0,8.56,0)*A(.033,.13,.026)
	for i=0,2 do
		local base=frame*angle(i*120)
		local nextBase=frame*angle((i+1)*120)
		for k=0,6 do
			local n1=base*F(0,k*9,4.16)
			local n2=nextBase*F(0,k*9,4.16)
			local shade1=if k%2==1 then shade(chalk,.79) else brick
			shape(m,n1*F(0,4.56,0),V(.47,9.12,.49),shade1,rust,true)
			beam(m,n1.Position,n2.Position,.26,soot,rust)
			beam(m,n1.Position,(n2*F(0,9,0)).Position,.17,shade1,rust)
			beam(m,n2.Position,(n1*F(0,9,0)).Position,.17,shade1,rust)
		end
		local c=base*F(0,62.86,4.17)
		beam(m,c.Position,(c*F(n(-2,2),n(1,6),n(-2,2))).Position,.38,steel,rust)
		local d=base*F(0,49.21,6.21)*A(.06,0,n(-.49,.53))
		tubeZ(m,d,.61,5.53,dust,metal)
		tubeZ(m,d*F(0,0,.38),.27,4.91,steel,rust)
		tubeZ(m,d*F(0,0,1.62),2,.54,dark,rust)
		for j=0,2 do
			local strut=d*A(0,0,2*pi*j/3)
			rod(m,strut,0,0,2.46,0,2.52,.51,.11,soot,metal)
		end
		if i>0 then
			local p=base*F(0,-7.3,39)
			wire(m,c.Position,p.Position,3.26)
			shape(m,p,V(3,2.5,3),dust,stone,true)
		end
	end
	for i=1,3 do
		local c=frame*F(0,12*i,0)
		tube(m,c,.47,10.15,dark,panel,true)
		for j=0,6 do
			shape(m,c*angle(j*360/7)*F(0,1.26,4.56),V(.22,2.52,.22),copper,rust)
		end
	end
	shed(m,f*F(31,0,-7)*angle(-72),"K B S   •   A M",true)
	local plate=f*F(-21,0,5)*angle(31)
	shape(m,plate*F(0,3.74,0),V(2.63,7.49,2.92),steel,stone,true)
	local d=plate*F(0,10,0)*A(-.47,.04,.34)
	tubeZ(m,d,.95,14,dust,rust,true)
	tubeZ(m,d*F(0,0,.49),.48,12.77,shade(steel,.85),metal,true)
	tubeZ(m,d*F(0,0,1.1),.66,9.4,sage,rust)
	for i=1,8 do
		local f2=d*A(0,0,i*pi/4)
		rod(m,f2,0,6.69,.74,0,0,1.46,.15,soot,rust)
		if i%2==1 then rod(m,f2,0,5.8,1.04,0,0,6.69,.11,dark,rust) end
	end
	tubeZ(m,d*F(0,0,6.92),1.62,.86,dark,metal)
	leanFence(m,f*F(27,0,25),5)
	wrecker(m,f*F(-23.4,0,32)*angle(-154),dust)
end

local function sink(root)
	local m=model(root,"The Sink")
	-- A large intake pit under the old plant, framed with exposed steel and aggregate.
	-- Surface claim marker and fight stay clear within twelve studs of (40,310).
	local f=F(40,0,310)
	local pit=F(40,0,368)
	for s=-1,1,2 do
		local edge=pit*F(s*35.3,0,0)
		shape(m,edge*F(0,-6.3,0),V(1.7,15.7,81.25),steel,stone,true)
		shape(m,pit*F(s*21,-.67,-20),V(26,1.37,42),steel,stone,true)
		shape(m,pit*F(s*19.3,-.6,20),V(31.91,1.2,42),steel,stone,true)
		shape(m,pit*F(s*7.77,-.53,-24),V(.71,2.33,36),soot,panel,true)
		for i=0,4 do
			local z=19+i*7.74
			local post=f*F(s*7.77,1.55,z)
			tube(m,post,3.01,.23,if i%2==1 then copper else gold,rust)
			if i<4 then
				shape(m,post*F(0,1.26,3.87),V(.21,.25,7.74),copper,rust)
			end
		end
		for i=0,6 do
			local anchor=edge*F(-s*2,1.69,-35+i*11.54)
			shape(m,anchor,V(.31,3.4,.31),dark,metal)
			if i%3~=0 then rod(m,anchor,0,1,0,0,1,11.56,.22,steel,rust) end
		end
	end
	-- Native concrete ramp to an open skylit gallery at -13.5.
	shape(m,pit*F(0,-14.21,0),V(72.5,1.42,81.2),C(107,106,101),stone,true)
	local dy=13.68
	local run=29
	shape(m,F(40,-.198,326.14),V(15.38,.75,3.85),steel,panel,true)
	local ramp=F(40,.18-.5*dy,342.5)*A(math.atan2(dy,run),0,0)
	local length=math.sqrt(dy*dy+run*run)
	shape(m,ramp*F(0,-.52,0),V(15.38,1.04,length),C(106,95,80),panel,true)
	for i=-15,15 do
		shape(m,ramp*F(0,.031,i*1.01),V(15.22,.065,.15),steel,metal)
	end
	for side=-1,1,2 do
		shape(m,ramp*F(side*7.17,.069,0),V(.47,.096,length),gold,metal)
		shape(m,pit*F(19.34*side,-6.75,-39.12),V(22.72,13.82,2.41),dust,stone,true)
		for i=-2,2 do
			local f2=pit*F(14*side,-13.52,14*i)
			shape(m,f2*F(0,6.46,0),V(1.6,12.9,2.2),C(117,108,98),stone,true)
			shape(m,f2*F(0,2.42,0),V(1.74,4.86,2.34),diesel,rust,true)
			shape(m,f2*F(0,5.17,0),V(1.81,.51,2.5),gold,rust)
			shape(m,f2*F(7.06*side,11.59,0),V(26.22,1.38,2.63),copper,metal,true)
			if i%2==0 then
				local tubeBase=f2*F(12.51*side,0,0)
				tube(m,tubeBase*F(0,4.24,0),8.5,9,shade(diesel,.86),rust,true)
				for k=1,3 do
					tube(m,tubeBase*F(0,k*2.09,0),.52,9.22,if k==2 then brick else dark,metal,true)
				end
				tube(m,tubeBase*F(0,9.78,0),2.92,1.72,copper,rust,true)
			else
				drum(m,f2*F(7*side,0,0))
			end
		end
		for j=1,3 do
			tubeZ(m,pit*F(side*(17.72+2.4*j),-3.37,0),73,1.33,if j==1 then brick else steel,rust)
		end
	end
	shape(m,pit*F(0,-6,39.29),V(72,15.6,1.72),dust,stone,true)
	sign(m,pit*F(0,-6,38.16)*angle(180),18.43,3.73,"INTAKE   •   07",dark,bone,true)
	-- Archive bins and the empty service gantry under the broken roof.
	for i=-1,1 do
		local chest=pit*F(i*6.08,-13.5,32.55)
		shape(m,chest*F(0,2.15,0),V(5.2,4.3,2.7),shade(sage,n(.66,.94)),rust,true)
		for k=1,3 do
			shape(m,chest*F(0,k*1.13,-1.42),V(4.77,.89,.14),dark,metal)
			shape(m,chest*F(0,k*1.13,-1.55),V(1.24,.19,.14),steel,rust)
		end
	end
	for i=0,6 do
		local f2=pit*F(0,.39,2.46+i*5.48)
		if i~=1 and i~=4 then
			shape(m,f2,V(7.54,.32,.41),soot,rust,true)
			for j=-3,3 do shape(m,f2*F(j,.03,2.62),V(.12,.18,5.58),steel,rust,true) end
		else
			shape(m,f2*F(0,0,2.58),V(7.52,.48,6.03),steel,stone,true)
		end
	end
	for s=-1,1,2 do
		local column=f*F(s*9.21,0,19.5)
		shape(m,column*F(0,6.75,0),V(1.6,13.5,2.34),dust,stone,true)
		shape(m,column*F(0,2.57,0),V(1.96,5.15,2.72),diesel,metal,true)
		rod(m,column,-s*4.8,13.4,0,0,9.2,0,.53,copper,rust)
	end
	shape(m,f*F(0,13.26,19.5),V(23.5,2.4,3.27),steel,metal,true)
	sign(m,f*F(0,13.19,17.68)*angle(180),19.92,3.01,"PUMP   HOUSE   07",diesel,chalk,true)
	shed(m,f*F(33,0,2)*angle(-105),"METERING",true)
	tank(m,f*F(-25,0,-5),14.12,13.34,C(115,98,79),true)
	tank(m,f*F(-37,2.65,8)*A(.18,.32,1.21),16,9,brick,true)
end

function World.build(previewOnly)
	editPreview=previewOnly==true
	terrainSeed=19460920
	local root=model(workspace,"Frontier")
	ambience()
	if not editPreview then mapFloor() end
	local station=Yard.build(root,R.wrecks,editPreview,R.feeder)
	plains(root)
	railroad(root)
	countyRoads(root)
	oilLeases(root)
	local builders={gin,hotel,field,refinery,relay}
	for j,builder in builders do
		local s=sites[j]
		local f=F(s[1],0,s[2])*A(0,math.atan2(-s[1],-s[2]),0)
		builder(root,f)
	end
	sink(root)
	Embassies.build(root,editPreview)
	return station
end

return World

