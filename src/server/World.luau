--!nonstrict
-- The Brazos Scorch â€¢ 2294. A low rail basin ringed by escarpments.
-- Fictional compressed districts. Asset-free geometry handspun for Studio and Rojo.
local Embassies = require(script.Parent.Embassies)
local Yard = require(script.Parent.Yard)
local R = require(game:GetService("ReplicatedStorage").Shared.Rules)
local TrackPlan = require(game:GetService("ReplicatedStorage").Shared.TrackPlan)
local caprock = require(game:GetService("ReplicatedStorage").Shared.Caprock)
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
	l.ShadowSoftness=.25
	l.GeographicLatitude=32
	l.Ambient=C(58,50,44)
	l.OutdoorAmbient=C(115,98,82)
	l.Brightness=2.8
	l.ColorShift_Top=C(255,227,189)
	l.ColorShift_Bottom=C(90,57,35)
	l.EnvironmentDiffuseScale=.85
	l.EnvironmentSpecularScale=.75
	l.ExposureCompensation=-.055
	-- LightingStyle is studio-only on some engine versions.
	pcall(function() l.LightingStyle=Enum.LightingStyle.Realistic end)
	local function effect(cls,root,props)
		local layer=root:FindFirstChildOfClass(cls) or Instance.new(cls)
		for key,value in pairs(props) do layer[key]=value end
		layer.Parent=root
	end
	effect("Atmosphere",l,{Density=.36,Offset=.18,Color=C(196,164,128),Decay=C(142,110,82),Glare=.45,Haze=2.2})
	effect("SunRaysEffect",l,{Intensity=.059,Spread=.67})
	effect("BloomEffect",l,{Intensity=.26,Threshold=1.48,Size=19})
	effect("ColorCorrectionEffect",l,{Contrast=.16,Saturation=-.22,TintColor=C(255,242,224)})
	effect("Clouds",workspace.Terrain,{Cover=.62,Density=.45,Color=C(205,182,155)})
	workspace.GlobalWind=V(14,0,3)
end

local locations=require(game:GetService("ReplicatedStorage").Shared.Catalog).locations
local sites={}
for i=2,#locations do
 local l=locations[i]
 sites[i-1]={l.x,l.z,string.upper(l.name)}
end
-- Split the county into streamable tiles. Keep native terrain at Shed 9
-- and leave the underground gallery physically open in both builds.
local function countyFloor(root)
 local ground=model(root,"County surface")
 local function slab(x,z,x2,z2)
  local part=shape(ground,F((x+x2)/2,-8,(z+z2)/2),V(x2-x,16,z2-z),C(168,146,118),M.Sand,true)
  part.CastShadow=false
 end
 -- The last smooth voxel rounds down at the edge of a terrain chunk.
 -- Carry the adjoining tile eight studs underneath that bevel.
 if not editPreview then
  for _,edge in {-1024,1016} do
   slab(edge,-1024,edge+8,1024)
   slab(-1016,edge,1016,edge+8)
  end
 end
 local l=locations[7]
 local a,b=l.x-36,l.z+18
 for x=-8192,7168,1024 do
  for z=-8192,7168,1024 do
   if not editPreview and x>=-1024 and x<1024 and z>=-1024 and z<1024 then continue end
   if a>=x and a<x+1024 and b>=z and b<z+1024 then
    slab(x,z,x+1024,b)
    slab(x,b+80,x+1024,z+1024)
    slab(x,b,a,b+80)
    slab(a+72,b,x+1024,b+80)
   else
    slab(x,z,x+1024,z+1024)
   end
  end
 end
end

-- Eroded caprock benches, shallow draws and a second, darker row of peaks.
-- Write only the outer tiles. Reuse layer rows and bound scratch memory to
-- one tile. Paths within the county keep their traversable grades.
local function approachGap(x,z)
  -- Cut a level corridor through each ridge along the actual approach.
  local gap=120
  for j,site in sites do
   local ax,az=0,0
   if j==4 then ax,az=191,102.4 elseif j==7 then ax,az=117,93 end
   local dx,dz=site[1]-ax,site[2]-az
   if (x-ax)*dx+(z-az)*dz>0 then
    gap=math.min(gap,math.abs((x-ax)*dz-(z-az)*dx)/math.sqrt(dx*dx+dz*dz))
   end
  end
  return gap
end
local function escarpment()
 local terrain=workspace.Terrain
 terrain:SetMaterialColor(M.Limestone,C(155,137,110))
 terrain:SetMaterialColor(M.Basalt,C(52,50,48))
 local function fade(x)
  x=math.clamp(x,0,1)
  return x*x*(3-2*x)
 end
 local noise=math.noise
 local function elevation(x,z)
  local r=math.sqrt(x*x+z*z)
  local gap=approachGap(x,z)
  local setback=fade((gap-32)/64)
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
  return math.max(0,(h+.56*(top-h)+rough*9.68)*fade((r-369)/60)*setback/4)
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

local function mapFloor(root,plan)
 -- Preserve the central yard and pit. Flatten the sand immediately under
 -- the outgoing road courses so terrain noise cannot cover individual stones.
 local grade={}
 for _,road in plan.roads do
  if road.from~=1 then continue end
  for _,s in road.parts do
   if s.t>1600 then break end
   local start=math.max(0,235-s.t)
   if start>=s.d then continue end
   local a=V(s.x+start*s.dx,0,s.z+start*s.dz)
   local b=V(s.u,0,s.v)
   if math.max(math.abs(a.X),math.abs(a.Z))>1060 then break end
   local bed=shape(root["County surface"],CFrame.lookAt((a+b)*.5,b)*F(0,-.5,0),
    V(s.w+8,1,s.d-start+3),C(168,146,118),M.Sand,true)
   bed.Name="Approach bed" bed.CastShadow=false
   for i=math.floor((math.min(a.X,b.X)-21)/4),math.ceil((math.max(a.X,b.X)+21)/4) do
    for j=math.floor((math.min(a.Z,b.Z)-21)/4),math.ceil((math.max(a.Z,b.Z)+21)/4) do
     local x,z=i*4+2-a.X,j*4+2-a.Z
     local t=math.clamp(x*s.dx+z*s.dz,0,s.d-start)
     local gap=math.sqrt((x-t*s.dx)^2+(z-t*s.dz)^2)
     if gap<19 then
      local key=i*2048+j
      grade[key]=math.min(grade[key] or .5,.34+.16*math.clamp((gap-14)/5,0,1))
     end
    end
   end
  end
 end
	-- Sample the geological layers in 256-stud tiles to avoid a large allocation.
	-- A half-occupied top cell keeps the smooth terrain surface at Y~0.016.
	-- A full top cell would bury road markings and raise stations two studs.
	local t=workspace.Terrain
	t:SetMaterialColor(M.Sand,C(168,146,118))
	t:SetMaterialColor(M.Sandstone,C(138,104,82))
	t:SetMaterialColor(M.Ground,C(122,108,92))
	t:SetMaterialColor(M.Rock,C(122,86,70))
	t:SetMaterialColor(M.Slate,C(104,96,88))
	t:SetMaterialColor(M.Mud,C(131,94,66))
	t:FillBlock(F(0,-14,0),V(2048,28,2048),M.Sandstone)
	for x0=-256,192,64 do
		for z0=-256,192,64 do
			local region=Region3.new(V(x0*4,-8,z0*4),V((x0+64)*4,0,(z0+64)*4))
			local mats,dens={},{}
			-- The roadway skin varies by column.
			for x=1,64 do
				local a,b,skin={},{},{}
				for z=1,64 do
					local u,v=x+x0,z+z0
					skin[z]=grade[(u-1)*2048+v-1] or .5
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
	for k=-8,7 do for i=0,3 do
		local wall=shape(boundary,angle(i*90)*F(k*1024+512,90,8192),V(1024,197,8),dust,stone,true)
		wall.Transparency=1
		wall.CastShadow=false
	end end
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
    if approachGap(x,z)>40 and not nearSite(x,z) and not R.inDock(x,z,100,100) and math.abs(z-12)>38 then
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
			shape(m,from(2.52*k-.98,.03,n(-.11,.11))*angle(n(-3.4,3.4)),
				V(n(.56,.88),.23,n(14.21,14.86)),shade(C(99,75,54),n(.69,1.17)),wood)
		end
		for k=1,20 do
			local mid=19.6*k-9.8
			shape(m,from(mid,.012,0)*angle(n(-1,1)),V(19.72,.157,n(15.6,16.14)),shade(C(113,94,75),n(.83,1.12)),M.Pebble)
			for s=-1,1,2 do
				local broken=k==9 and s==side
                local cf=from(mid,.395,(TrackPlan.halfGauge+(if broken then 1.6 else 0))*s)
                local head=if broken then copper else shade(steel,n(.72,.98))
                Yard.railSection(m,cf*angle(if broken then 90-side*13 else 90),if broken then 16.54 else 19.59,head)
			end
			if k%3==2 then
				tuft(m,from(mid,0,-7.82),n(.54,1.53))
				gravel(m,from(mid,0,7.75),.92)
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

-- One planked crossing beyond the east end of the classification tracks.
local function gradeCrossing(root)
	local m=model(root,"Perdido crossing")
	local z=56
	do
		for _,dz in {-7.41,-5.2,-3.9,-2.6,-1.3,0,1.3,2.6,3.9,5.2,7.41} do
			local timber=shape(m,F(103,.258,z+dz),V(14.1,.129,if math.abs(dz)<2 then 1.11 else 1.22),
				if dz==0 or dz>3 then C(94,71,51) else C(117,93,70),wood)
			timber.Name="Timber deck"
			for _,side in {-1,1} do
				shape(m,F(103+side*5.62,.326,z+dz),V(.23,.06,.23),steel,rust)
			end
		end
	end
	for _,side in {-1,1} do
		local cf=F(103+side*9.6,0,56+side*13.5)*angle(if side==1 then 0 else 180)*A(0,0,side*.053)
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

local function sandDrift(parent,cf,size,col)
 local drift=shape(parent,cf,size,col,M.Sand)
 local shell=Instance.new("SpecialMesh")
 shell.MeshType=Enum.MeshType.Sphere
 shell.Parent=drift
 drift.CastShadow=false
 return drift
end
local function countyRoads(root,plan)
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
	shape(m,F(191,.15,102.4)*angle(264),V(12.8,.12,15.34),C(116,94,75),M.Cobblestone)
	for j,s in sites do
  -- The interchange uses the east approach, keeping the level crossing clear.
  if locations[j+1].key=="loop" then continue end
		local dest=V(s[1],0,s[2])
		local road=CFrame.lookAt(V(0,0,0),dest)
		local highway=j==2 or j==3 or j==4
		local start=if j==1 then 174 elseif j==2 then 192 elseif j==5 then 202 elseif j==8 then 204 else 84
		local pieces=if j==4 then #east else math.max(3,math.floor((dest.Magnitude/20-start-19)/15))
		for i=1,pieces do
			local mid=start+.27+(i-1)*15
			local section=if j==4 then station(i) else road*F(0,0,-mid)
			local base=section*F(n(-.46,.46),.145+.01*(i%2),0)
			local edge=if highway then 6.4 else 4.56
			local buried=i%6~=4 and i%5~=1
			local coat=if highway then C(117,96,79) else C(149,112,80)
			if i%8~=3 then
				shape(m,base*angle(n(-1.6,1.6)),V(2*edge,.102,15.31),shade(coat,n(.95,1.12)),M.Cobblestone)
			else
				for k=-1,1,2 do
					shape(m,base*F(k*edge*.52,.03,n(-1,1))*A(0,n(-.15,.15),k*.035),
						V(edge*.87,.18,13.77),shade(coat,n(.91,1.07)),M.Cobblestone)
				end
			end
			for k=-1,1,2 do
				shape(m,base*F(k*(edge-.37),-.055,0)*angle(n(-4,4)),V(n(.58,2.47),.18,n(12,17)),shade(dust,n(.79,1.04)),M.Pebble)
				if buried then
					sandDrift(m,base*F(k*edge,-.16,0)*angle(n(-36,36)),
						V(edge*1.27,.73,n(5.87,11)),if highway then shade(dust,n(.98,1.06)) else C(161,121,88))
				end
			end
			if i%3==0 then
				local f=section*F(edge+1.17,0,0)
				tuft(m,f,n(.61,1.32))
				gravel(m,f*F(1,0,.54),1.21)
			elseif highway then
				local p=base*F(n(-4,2),.092,n(-4,4))*angle(n(-26,26))
				rod(m,p,-2.6,0,0,0,0,.72,.056,dark,M.Slate)
				rod(m,p,0,0,.72,2.11,0,-.59,.046,dark,M.Slate)
			end
		end
		local shoulder=if j==4 then station(6)*F(10.6,0,0) else road*F(10.6,0,-start-18)
		local f=shoulder*angle(-16)*A(.04,0,n(-.27,.19))
		shape(m,f*F(0,3.19,0),V(.34,7.72,.38),soot,M.Wood)
		sign(m,f*F(0,6.24,.25),10.43,2.04,s[3],if highway then diesel else soot,bone,true)
		shape(m,f*F(3.35,5.61,.373)*A(0,0,-.14),V(2.29,.41,.08),brick,rust)
		gravel(m,f,1.6)
	end

 -- Extend out of the local approach and join adjacent regions around the rim.
 local function link(a,b,width,overlap,y)
  local distance=(b-a).Magnitude
  local count=math.ceil(distance/384)
  local cf=CFrame.lookAt(a,b)
  for k=1,count do
   local part=shape(m,cf*F(0,y,-(k-.5)*distance/count),V(width,.08,distance/count+overlap),
    if width==17 then C(138,107,83) else C(117,96,78),M.Cobblestone)
   part.Name="Old cobbles"
   part.CastShadow=false
  end
 end
 for i,r in plan.roads do
  for j,s in r.parts do
   link(V(s.x,0,s.z),V(s.u,0,s.v),s.w,5,.075+.003*(j%2)+.0005*i)
   local mid=V((s.x+s.u)*.5,0,(s.z+s.v)*.5)
   local cf=CFrame.lookAt(mid,mid+V(s.dx,0,s.dz))
   -- Prevailing wind buries one verge in runs, occasionally crossing
   -- the crown. Use an independent seed so district props stay put.
   local saved=terrainSeed
   terrainSeed=i*15823+j*7919
   n(0,1)
   local side=if math.sin(s.t/96+i*37)>0 then 1 else -1
   local reach=s.w*n(.53,1.18)
   local skew=n(-19,19)
   local mass=V(reach*2.23,n(1.19,1.86),s.d*n(1.6,2.96))
   local foot=cf*F(side*s.w*n(.73,1.12),-.32,s.d*n(-.24,.24))*angle(skew)
   -- A windrow runs along the broken edge, with narrow tongues of
   -- sediment spilling diagonally across the stones.
   if i==15 then
    local rake=math.sin(s.t/64)
    foot=cf*F(side*s.w*(.61+.07*rake),-.28,0)*angle(skew*.39)
    mass=V(s.w*(.98+.34*rake),1.04,s.d*1.91)
    for k=1,3 do
     local l=n(-1,1)
     local finger=cf*F(side*s.w*(.49+.13*l),-.28,s.d*n(-.48,.48))*angle(side*n(18,65))
     sandDrift(m,finger,V(n(6,13),n(.87,1.14),s.w*(1.39+.44*l)),C(167,143,115))
    end
   end
   local drift=sandDrift(m,foot,mass,shade(C(168,146,118),n(.99,1.025)))
   if n(0,1)<.61 and i~=15 then
    sandDrift(m,foot*F(-side*reach*.49,.06,s.d*n(-.45,.45))*angle(n(-33,33)),
     V(reach*n(.88,1.65),n(.92,1.38),s.d*n(.57,1.22)),C(166,142,113))
   end
   terrainSeed=saved
   drift.Name="Wind drift"
   if mid.Magnitude<860 then continue end
   -- Let one shoulder widen as the outside of a bend crumbles.
   -- A single lower course runs under the cobbles and clears the wash.
   local width=6+2.4*math.sin(s.t/77+i)
   local shoulder=shape(m,cf*F(1.56*math.sin(s.t/94),.038+.003*(j%2),0),
    V(s.w+width,.07,s.d+6),if i==15 then C(161,137,110) elseif s.w==17 then dust else C(126,106,84),M.Pebble)
   shoulder.CastShadow=false
   local prev=r.parts[j-1]
   if prev and j%2==0 then
    local bend=prev.dx*s.dz-prev.dz*s.dx
    if math.abs(bend)>.053 then
     local side=if bend>0 then -1 else 1
     local marker=cf*F(side*(s.w/2+2.8),0,0)*A(0,0,side*.06)
     shape(m,marker*F(0,1.8,0),V(.4,3.8,.5),soot,rust)
     shape(m,marker*F(0,3.75,0),V(.48,.85,.56),bone,stone)
    end
   end
  end
  if r.spur then
   local last=r.parts[#r.parts]
   link(V(last.u,0,last.v),V(r.spur[1],0,r.spur[2]),r.w,2,.09)
  end
 end
 -- Approach boards face inbound traffic. The arrow shows the actual turn
 -- at the gate while the header identifies the district directly ahead.
 local boards=model(m,"County junctions")
 for _,a in plan.signs do
  local p=V(a.x,0,a.z)
  local f=CFrame.lookAt(p,p+V(a.dx,0,a.dz))*F(plan.roads[a.road].w/2+14,0,0)
  local h=7+#a.rows*3.8
  local board=model(boards,locations[a.gate].name.." / "..a.road)
  for _,side in {-7,7} do
   shape(board,f*F(side,h*.5,-.48),V(.56,h+.4,.52),soot,rust)
  end
  sign(board,f*F(0,h,0),20,3.6,string.upper(locations[a.gate].name),coal,gold,true)
  for j,row in a.rows do
   local at=f*F(0,h-j*3.8,0)
   local bg=if row.dirt then brick else diesel
   local plate=sign(board,at*F(1.85,0,0),16.3,3.58,string.upper(locations[row.target].name),bg,bone,true)
   plate:SetAttribute("District",locations[row.target].key)
   local arrow=sign(board,at*F(-8.24,0,0),3.5,3.58,"â†‘",bg,bone,true)
   arrow.Lettering.TextLabel.Rotation=math.deg(row.yaw)
  end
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
  for _=1,3 do
   local side=anchor*F(n(-11,10),.7,n(4,8))*angle(n(-22,22))
   shape(pile,side*A(.08,-.02,.05),V(n(2,5),.21,.6),copper,rust)
   tuft(pile,side*F(0,0,1.2),n(.54,1.23))
  end
 end
end

local function oilLeases(root)
	local m=model(root,"Dry leases")
	local keep=terrainSeed
	boneyard(m,330,90,17)
	boneyard(m,-287,-195,-42)
	terrainSeed=keep
	-- Two sketched against the horizon, the others long since knocked over.
	rig(m,F(202,-.51,-47)*A(0,.27,.036),48,14,6,false)
	jack(m,F(-128,0,-12)*angle(36)*A(.07,0,.19),true)
	for _,r in {
		{-152,-224,-26},{-165,128,30},{294,-245,-102},{-95,277,34},{377,233,120},
		{-382,-270,47},{301,-61,-27},{-229,-312,-30},{177,270,52},{89,-368,23}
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
	local f=F(-126,.1,153)*angle(61)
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
		for _=1,3 do
			shape(m,f*F(n(-8.8,8.8),2.1+2*i,-8.4)*angle(n(-23,23)),V(n(.55,1.57),1.27,1.6),shade(copper,n(.64,1.34)),rust)
		end
	end
	drum(m,f*F(8,0,-3))
end
-- San Saba's nave opens straight into the yard. The bell wall is built
-- around real gaps, so the high arch reads in silhouette from the road.
local function mission(root,f)
 local m=model(root,locations[2].name)
 local room=f*F(0,0,-34)
 local lime,cream=C(189,161,117),C(224,200,154)
 local function masonry(cf,w,h,d,col)
  return shape(m,room*cf,V(w,h,d),col or lime,M.Limestone,true)
 end
 local function arch(base,r,thick,depth,col)
  for i=0,12 do
   local a=(i+.5)*pi/13
   shape(m,base*A(0,0,a)*F(r,0,0),V(thick,2*(r+thick/2)*math.tan(pi/26),depth),
    shade(col,if i==6 then 1.1 else .93+(i%4)*.022),M.Limestone)
  end
 end
 local function bell(base,s)
  for j,row in {{0,1,.45},{-.36,1.55,.54},{-1,1.85,.82},{-1.57,2.2,.42},{-1.92,2.78,.32}} do
   tube(m,base*F(0,row[1]*s,0),row[3]*s,row[2]*s,if j==4 then gold else diesel,metal)
  end
  tube(m,base*F(0,-2.22*s,0),.61*s,.46*s,soot,rust)
  shape(m,base*F(0,.62*s,0),V(4.51*s,.57*s,.74*s),soot,wood)
 end
 masonry(F(0,9,-15),40,18,2.2)
 masonry(F(0,14,15),40,6,2)
 -- Arched main gate and two split shutter leaves.
 for k=-1,1,2 do
  masonry(F(k*12.5,5.5,15),15,11,2.3)
  masonry(F(k*19,8.7,0),2,17.4,30)
  masonry(F(k*12.5,1.2,15.2),15.2,2.4,2.63,dust)
  for j=0,3 do
   local x=k*(6+4*j)
   masonry(F(x,8.3,16.44),1.59,16.6,1.32,cream)
   masonry(F(x,15.05,16.5),2.37,.86,1.63,dust)
   masonry(F(x,1.2,16.5),2.5,2.4,1.81,dust)
  end
  local leaf=room*F(k*5.02,0,16.1)*angle(-k*75)
  shape(m,leaf*F(k*2.61,4.84,0),V(5.2,9.64,.51),diesel,panel,true)
  for j=0,3 do
   shape(m,leaf*F(k*2.61,1.13+j*2.51,.33),V(5.3,.35,.21),copper,rust)
   for _,x in {1,4.35} do shape(m,leaf*F(k*x,1.13+j*2.51,.49),V(.24,.24,.14),dark,metal) end
  end
  rod(m,leaf,k*.43,1.06,.31,k*4.88,8.79,.31,.24,steel,rust)
 end
 arch(room*F(0,7,16.48),5.16,1.14,1.3,cream)
 for i=0,1 do masonry(F(0,16.7+i*.91,15.24),42-i*1.1,.6,3.47,if i==0 then dust else cream) end
 masonry(F(0,18.82,15),21,2.2,2.41)
 for i=-1,1 do masonry(F(i*8.3,22.7,15),2.04,6,2.55,cream) end
 for _,k in {-1,1} do
  arch(room*F(k*4.13,23.2,15),4.1,1.04,2.45,lime)
  bell(room*F(k*4.13,24.42,15),1.5)
  masonry(F(k*6.8,26.33,15),1.72,3.4,2.55)
  masonry(F(k*6.8,32.38,15),2.4,8.72,2.55)
  arch(room*F(k*6.8,36.45,15),1.24,.81,2.62,cream)
 end
 masonry(F(0,28.21,15),15.5,1.33,2.71)
 arch(room*F(0,32.18,15),5.82,1.23,2.57,cream)
 bell(room*F(0,33.34,15),2.17)
 local cross=room*F(0,41.06,15)*A(0,0,.06)
 shape(m,cross,V(.63,8,.71),soot,rust)
 shape(m,cross*F(0,1.5,0),V(5,.61,.71),soot,rust)
 sign(m,room*F(0,15.16,17.4),17.87,2.19,"MISSION   SAN   SABA",brick,cream,true)
 -- A partially stripped tile roof, leaving the sleeping cots accessible.
 for i=-3,3 do
  local rib=room*F(0,16.7,i*4.68)
  shape(m,rib,V(39,.61,.63),soot,wood)
  for _,k in {-1,1} do
   local r=rib*F(k*10,1.54,0)*A(0,0,-k*.16)
   shape(m,r,V(21,.63,.56),soot,wood)
   if not (k==1 and (i==0 or i==1)) then shape(m,r*F(0,.48,0),V(21,.45,4.7),shade(brick,1+i*.05),M.Brick,true) end
  end
 end
 -- Ruined side arcade and a freestanding square campanile.
 local cloister=room*F(-28,0,8)
 for i=0,4 do
  local p=cloister*F(0,0,-9*i)
  local h=if i==4 then 4.5 else 10.5
  shape(m,p*F(0,h/2,0),V(1.86,h,1.86),lime,M.Limestone,true)
  shape(m,p*F(0,h-.3,0),V(2.6,.7,2.62),cream,M.Limestone,true)
  if i<3 then arch(p*F(0,h,-4.5)*angle(90),4.46,1.19,1.76,cream) end
 end
 for _,k in {-1,1} do
  local t=room*F(k*26,0,13)
  local h=if k==1 then 30 else 12
  shape(m,t*F(0,h/2,0),V(12,h,12),lime,M.Limestone,true)
  for _,y in {2.1,h-1,h+.5} do shape(m,t*F(0,y,0),V(13.31,1,13.31),cream,M.Limestone,true) end
  if k==1 then
   for _,x in {-5,5} do for _,z in {-5,5} do
    shape(m,t*F(x,35.7,z),V(2.1,9.4,2.1),lime,M.Limestone,true)
   end end
   shape(m,t*F(0,40,0),V(13.52,1.47,13.52),cream,M.Limestone)
   bell(t*F(0,37.65,0),1.91)
   for j=0,6 do tube(m,t*F(0,40.8+j,0),1.03,13*math.sqrt(1-(j/6.45)^2),brick,M.Brick) end
   tube(m,t*F(0,48.1,0),3.04,.81,diesel,metal)
  end
 end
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

local function distribution(root,f)
 local m=model(root,locations[3].name)
 local depot=f*F(0,0,-40)
 local teal,white,red=C(54,108,112),C(215,204,171),C(164,61,38)
 local function box(x,y,z,w,h,d,col,mat,solid)
  return shape(m,depot*F(x,y,z),V(w,h,d),col,mat or metal,solid)
 end
 -- Twin green fins, a curved steel canopy and an open-ended showroom.
 box(0,10.5,-11,77,21,22,teal,panel,true)
 box(0,21.23,-11,79,.8,24,white,stone,true)
 box(0,14.2,9,70,1.2,22,white,stone,true)
 box(0,12.9,18,71,2.1,3.2,teal)
 box(0,12.56,19.73,71,.19,.29,white)
 box(0,.11,8,66,.24,19,shade(white,.7),M.Marble,true)
 for k=-1,1,2 do
  box(k*32.1,6.9,7,1.21,13.8,16,white,stone,true)
  box(k*26.51,10.6,3,1.5,22.8,8.2,red,panel,true)
  tube(m,depot*F(k*26.51,10.6,7),22.8,1.51,red,metal,true)
  tube(m,depot*F(k*35,13.31,15.43),3.03,8.25,teal,metal)
  for j=0,4 do
   local x=k*(7.8+6.03*j)
   box(x,6.21,15,.38,12.27,.61,steel,metal,true)
   if j<4 then
    box(x+k*3,1.24,15,5.9,2.5,.5,teal,panel,true)
    if j~=2 then
     local glass=box(x+k*3,7,15,5.52,8.92,.13,C(81,140,144),M.Glass,true)
     glass.Transparency=.56 glass.Reflectance=.1
    end
   end
  end
  for i=0,2 do
   local x=k*(11+5.5*i)
   box(x,1.15,9,5.3,2.13,3.3,white,metal,true)
   for j=1,2 do
    local y=3.89+(j-1)*3.37
    box(x,y,9,4.88,3.32,2.62,if i==1 then red else dust,wood,true)
    box(x-.43,y,10.37,3.4,2.62,.31,dark)
    local glass=box(x-.43,y,10.56,3.11,2.29,.32,diesel,M.SmoothPlastic)
    glass.Reflectance=.19
    for _,dy in {-.52,.52} do tubeZ(m,depot*F(x+1.83,y+dy,10.53),.56,.59,soot,metal) end
   end
   local a=depot*F(x,9.23,9)
   for _,side in {-1,1} do rod(m,a,0,-.29,0,side*1.49,1.74,0,.1,steel,metal) end
  end
 end
 for i=-2,2 do
  local x=i*8.91
  box(x,18.03,.75,8.1,8.27,.81,diesel,panel)
  sign(m,depot*F(x,18.06,1.27),7.71,7.81,("WATTZ"):sub(i+3,i+3),red,white,true)
 end
 sign(m,depot*F(0,13.14,19.97),27.5,2.16,"DISTRIBUTION     /     REGION  6",teal,white)
 -- Roadside lightning emblem, with rows of dead sockets.
 local mast=f*F(-34,0,6)*angle(9)
 for _,k in {-1,1} do
  tube(m,mast*F(k*2.7,16,0),32,1.13,teal,rust,true)
 end
 for j,c in {dark,white,teal} do tubeZ(m,mast*F(0,34,.95*j),1.15,21.4-1.12*j,c,metal) end
 for i=0,21 do
  local p=mast*F(0,34,3.49)*A(0,0,i*pi/11)*F(0,8.62,0)
  tubeZ(m,p,.38,.57,if i%5==0 then dark else gold,metal)
 end
 rod(m,mast,2.55,41,3.79,-3.61,33.34,3.79,1.95,white,metal)
 rod(m,mast,-4,33.34,3.79,3.62,34.44,3.79,1.96,white,metal)
 rod(m,mast,3.32,34.51,3.79,-2.34,27.43,3.79,2.06,white,metal)
 sign(m,mast*F(0,19,.76),21.5,5.37,"W A T T Z",red,white,true)
 for i=0,3 do
  local dock=depot*F(39,0,-16+4.35*i)*angle(90)
  shape(m,dock*F(0,4,0),V(3.99,8,1.1),soot,rust,true)
  for j=1,5 do shape(m,dock*F(0,j*1.36,.7),V(3.87,.08,.12),steel,metal) end
 end
 wrecker(m,f*F(-36,0,-11)*angle(28),teal)
 leanFence(m,f*F(42,0,-26)*angle(92),6)
end

-- The Loop is an at-grade race strip. Keep its original save slot, flag,
-- contact and timing marks. Nothing crosses the road overhead.
local function interchange(root,f)
 local m=model(root,locations[8].name)
 local pale=C(187,171,137)
 local gantry=f*F(-3,0,3.74)*angle(-107)
 sign(m,gantry*F(0,4.1,0),12,3.35,"I-20    /    LOOP",diesel,chalk,true)
 for _,k in {-1,1} do
  rod(m,gantry,5*k,0,-.12,5*k,5.66,-.12,.22,steel,metal)
 end
 -- Broken median barriers and timing boards beyond the through lane.
 for i=0,6 do
  local curb=f*F(27+4*i,0,31+i*.13)
  shape(m,curb*F(0,1.1,0),V(3.9,2.16,1.48),if i%2==0 then brick else pale,stone,true)
 end
 for x=0,5 do for z=0,2 do
  shape(m,f*F(26+z*1.65,.24,16+x*1.64),V(1.64,.04,1.64),if (z+x)%2==0 then chalk else dark,stone)
 end end
end

-- The open apron is the low point of a stepped pit. Both flanks have a
-- graded haul road and a gap to retreat along the original access cut.
local function rustmaw(root,f)
 local m=model(root,locations[9].name)
 local ochre,paint,iron=C(159,106,55),C(168,118,46),C(74,64,52)
 for i=-6,6 do
  local face=f*angle(180+i*20)
  for j=1,3 do
   local h=5.7*j+(i%4)*.63
   local r=60+11*j
   local mat=if j==2 then M.Limestone else M.Sandstone
   local col=if j==1 then ochre elseif j==2 then dust else brick
   local wall=face*F(0,0,r)
   shape(m,wall*F(0,h/2-.5,0),V(r*.38,h+1,12),shade(col,1-.044*(i%4)),mat,true)
   shape(m,wall*F(0,h-1,-6.04),V(r*.348,.61,.5),if j==1 then soot else bone,mat)
   if (i+j)%2==0 then
    shape(m,wall*F(3,h+.46,-2)*A(-.14,.1,-.13),V(13,3,8),col,mat,true,"Wedge")
   end
  end
 end
 for _,s in {-1,1} do
  local cut=f*angle(180+s*120)
  for i=1,3 do
   local ramp=cut*F(s*13.8,3*i-.58,60+11*i)*angle(-s*90)*A(.21,0,0)
   shape(m,ramp,V(10.2,1.08,30),dust,M.Pebble,true)
  end
 end
 -- Tracked chassis with paired rollers and a pivoting machinery house.
 local base=f*F(7,0,-37)*angle(-8)
 for _,side in {-1,1} do
  for _,half in {-1,1} do
   local bogie=base*F(half*10,0,side*8)
   shape(m,bogie*F(0,3.04,0),V(15.8,5.92,5.7),dark,rust,true)
   for i=-2,2 do
    local axle=bogie*F(i*3,2.82,0)
    tubeZ(m,axle,5.95,3.03,steel,metal,true)
    tubeZ(m,axle,6.34,1.47,copper,rust)
   end
   for i=-5,5 do
    shape(m,bogie*F(i*1.41,5.97,0),V(1.25,.45,6.09),iron,panel)
   end
  end
 end
 tube(m,base*F(0,7.32,0),3.71,23,iron,rust,true)
 tube(m,base*F(0,9.54,0),1.04,24.5,paint,metal,true)
 shape(m,base*F(2,11,0),V(44,2.2,24.42),soot,panel,true)
 shape(m,base*F(13,17.22,0),V(16,10.5,17.55),ochre,rust,true)
 shape(m,base*F(13,22.78,0),V(17,.71,18.34),iron,panel,true)
 for i=0,7 do
  shape(m,base*F(13,14.23+.77*i,8.84),V(11.13,.38,.28),dark,metal)
 end
 for _,z in {-5.32,5.32} do
  local boom=base*F(0,0,z)
  rod(m,boom,-11,11,0,0,59,0,1.73,paint,rust)
  rod(m,boom,0,59,0,14,11,0,1.71,paint,rust)
  rod(m,boom,0,58,0,-44,29,0,.31,dark,metal)
  rod(m,boom,0,58,0,38,22,0,.37,dark,metal)
  for i=0,7 do
   local x=-44+10.3*i
   local y=24.41-x*.122
   rod(m,boom,x,y,0,x+10.3,y-1.26,0,.95,paint,rust)
   rod(m,boom,x,y-6.7,0,x+10.3,y-7.96,0,1.03,iron,rust)
   rod(m,boom,x,y,0,x+5.15,y-7.33,0,.64,ochre,rust)
   rod(m,boom,x+5.15,y-7.33,0,x+10.3,y-1.26,0,.64,ochre,rust)
  end
 end
 for i=0,6 do
  local p=base*F(0,15+i*7.2,0)
  shape(m,p,V(1.48,.91,11.69),paint,rust)
 end
 tubeZ(m,base*F(0,58,0),13.9,4.12,iron,rust)
 shape(m,base*F(-3,18.03,0)*A(0,0,-.121),V(83,1.13,10.6),soot,panel,true)
 shape(m,base*F(35,15,0),V(12,13,12),dust,stone,true)
 local cab=base*F(-12,19,8)
 shape(m,cab,V(9.63,9,8.5),paint,rust,true)
 shape(m,cab*F(0,1.64,0),V(9.86,3.57,8.7),diesel,metal)
 for i=-2,2 do shape(m,cab*F(i*2.31,1.64,4.47),V(.24,4.24,.22),ochre,metal) end
 shape(m,cab*F(0,4.68,0),V(10.66,.49,9.47),dark,panel)
 sign(m,cab*F(0,-2.54,4.43),7.65,2.53,"0 9",soot,chalk)
 local wheel=base*F(-44,25,0)
 tubeZ(m,wheel,17,9.13,copper,rust,true)
 tubeZ(m,wheel,18,5.31,iron,metal,true)
 for i=0,19 do
  local spoke=wheel*A(0,0,i*pi/10)
  for _,k in {-1,1} do
   shape(m,spoke*F(0,17,k*4),V(5.66,1.38,1.12),ochre,rust,true)
   if i%2==0 then
    shape(m,spoke*F(0,9,k*4),V(.99,16,1.12),paint,rust)
    rod(m,spoke,0,4,k*4,5.2,16.2,k*4,.36,iron,rust)
   end
  end
  if i%2==0 then
   local bucket=spoke*F(0,19,0)*A(0,0,-.36)
   shape(m,bucket,V(6.8,1.1,10.81),iron,rust,true)
   shape(m,bucket*F(-2.86,1.46,0),V(1.06,3.54,10.81),copper,rust,true)
   for _,s in {-1,1} do
    shape(m,bucket*F(0,1.48,s*5.25),V(6.5,3.12,.43),paint,rust)
   end
   for t=-2,2 do shape(m,bucket*F(3.63,.04,t*2.27),V(2,.74,.87),steel,rust) end
  end
 end
 for _,x in {-22,21} do
  local gate=f*F(x,0,15)*angle(-x)
  shape(m,gate*F(0,2.48,0),V(12,5,3),dust,stone,true)
  for i=-2,2 do rod(m,gate,i*2.2-.71,.68,1.55,i*2.2+.71,4.29,1.55,.47,brick,rust) end
 end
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
	sign(m,f*F(0,13.74,20.08),17.34,2.4,if gap then "HANGAR   03" else "WEBB   AIRFIELD",diesel,bone)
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
	local m=model(root,locations[4].name)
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
	local m=model(root,locations[5].name)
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
	for _=1,8 do
		local f2=f*F(n(34,48),0,n(-32,-13))
		drum(m,f2)
	end
	wrecker(m,f*F(-25,0,40)*angle(65),brick)
end

local function relay(root,f)
	local m=model(root,locations[6].name)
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
	shed(m,f*F(31,0,-7)*angle(-72),"FORT   PHANTOM",true)
	-- Segmented radar dome on a ring of limestone footings.
 local dome=f*F(-36,0,-34)
 tube(m,dome*F(0,8,0),16,27,dust,stone,true)
 for i=0,3 do tube(m,dome*F(0,5+i*3.67,0),.49,28.56,if i==3 then brick else steel,metal) end
 for j=0,11 do
  local p=dome*angle(30*j)
  shape(m,p*F(0,8,13.7),V(1.22,16,1.06),bone,stone,true)
  for k=0,5 do
   local a=k*13
   local q=p*F(0,16,0)*A(-rad(a),0,0)*F(0,0,15.4)
   local width=8.4*math.cos(rad(a))
   shape(m,q,V(width+.4,3.94,.83),shade(chalk,.83+.045*((j+k)%4)),metal)
   rod(m,q,-width/2,-1.94,.54,width/2,1.94,.54,.12,steel,metal)
  end
 end
 tube(m,dome*F(0,30.61,0),1.21,10.6,dust,metal)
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

-- The retaining wall is continuous under the catwalk. Water uses four-stud
-- voxels, so keep its inside edge behind the footings, even at low detail.
local function spillway(m,pit,side)
 local concrete=C(128,115,94)
 local teal=C(55,85,78)
 local markRed=C(156,53,34)
 local function wall(x,y,z) return pit*F(side*x,y,z) end
 shape(m,wall(11.75,-9.17,0),V(3.8,10.55,78.6),concrete,stone,true)
 shape(m,wall(9.77,-11.78,0),V(.24,3.61,78.5),teal,stone)
 shape(m,wall(9.77,-9.64,0),V(.24,.27,78.5),gold,stone)
 shape(m,wall(11.42,-3.82,0),V(4.16,.46,78.4),steel,metal)
 -- Cut the near side apron back to open a pair of inspection wells above
 -- the water. The rails border a five-stud grating between both platforms.
 shape(m,wall(8.98,-.61,20),V(11.28,1.22,42),steel,stone,true)
 shape(m,wall(32.8,-.61,20),V(4.95,1.22,42),steel,stone,true)
 for _,z in {2,38} do
  shape(m,wall(22.5,-.58,z),V(15.85,1.14,6),steel,stone,true)
 end
  -- Recessed safety grilles keep a jumper above the flooded machinery.
 for i=0,9 do
  shape(m,wall(22.48,-.54,5.8+i*3.13),V(16,.16,.2),soot,metal)
 end
 local grate=shape(m,wall(22.48,-.82,20),V(15.84,.46,30),dark,metal,true)
 grate.Transparency=1 grate.CastShadow=false
 for _,x in {14.48,30.46} do
  local entry=side==1 and x<20
  for i=0,4 do
   if entry and i==2 then continue end
   shape(m,wall(x,1.52,5+7.5*i),V(.24,3.12,.24),if i==2 then gold else copper,rust,true)
  end
  for _,height in {1.48,2.99} do
   if entry then
    for _,z in {10.6,29.4} do shape(m,wall(x,height,z),V(.19,.18,11.19),copper,rust,true) end
   else
    shape(m,wall(x,height,20),V(.19,.18,30.13),copper,rust,true)
   end
  end
 end
 for _,z in {5,35} do
  for _,height in {1.48,2.99} do
   shape(m,wall(22.45,height,z),V(16,.16,.21),copper,rust,true)
  end
 end
 -- Runs of large flanged pipe above the water line and a smaller return
 -- close to the floor. Old stencils give the player a measure of depth.
 tubeZ(m,wall(9.14,-5.05,0),76,1.06,if side==1 then markRed else teal,rust)
 tubeZ(m,wall(9.44,-6.14,0),76,.44,copper,metal)
 tubeZ(m,wall(9.52,-12.76,0),76,.36,steel,rust)
 for i=-3,3 do
  local z=i*11.2
  shape(m,wall(9.65,-8.65,z),V(.87,10,.84),shade(concrete,.73),stone,true)
  shape(m,wall(9.54,-11.79,z),V(1,3.73,1.06),teal,stone)
  shape(m,wall(9.54,-9.64,z),V(1,.27,1.06),gold,stone)
  tubeZ(m,wall(9.14,-5.05,z),.4,1.31,soot,metal)
  if i>=-1 then
   local brace=wall(9.29,-1.96,z)
   shape(m,brace,V(10.8,1.51,.76),soot,rust)
   for _,y in {-.74,.74} do shape(m,brace*F(0,y,0),V(10.86,.18,1.27),steel,metal) end
   rod(m,wall(0,0,z),9*side,-6.2,0,5*side,-2.35,0,.42,copper,rust)
   local vent=wall(9.65,-8.1,z-5.4)
   shape(m,vent,V(.35,2.45,5.7),dark,panel)
   for h=-2,2 do
    shape(m,vent*F(-.21*side,.42*h,0)*A(0,0,-.47*side),V(.36,.16,5.2),steel,rust)
   end
  end
 end
 -- Flaked edges on the service lane and ties above the old display.
 for i=0,11 do
  shape(m,wall(5.4,-13.475,-10+4.1*i),V(.25,.05,if i%5==0 then 1.1 else 2.8),gold,stone)
 end
 local post=wall(3.46,-7.8,33.56)
 shape(m,post,V(.67,11.47,.86),teal,metal,true)
 shape(m,post*F(0,-4.5,0),V(1.22,2.51,1.41),brick,panel,true)
 for i=1,4 do
  shape(m,post*F(0,i*1.94-4,-.461),V(.49,.7,.12),gold,rust)
 end
 wire(m,wall(8.8,-3.12,-12).Position,wall(8.6,-3.16,10).Position,1.13)
 wire(m,wall(8.6,-3.16,10).Position,wall(3.46,-2.42,33.56).Position,2.35)
end

-- Suspended over the east shaft. The old well and tanks at the highway
-- entrance remain a separate part of the district's water works.
local function lampMaterial()
 return if editPreview then M.SmoothPlastic else M.Neon
end
local function cardroom(m,pit)
 local teal,brown,ivory=C(37,69,65),C(83,46,36),C(225,203,155)
 local claret,sun=C(137,47,38),C(246,141,65)
 local light=C(117,236,202)
 local bank=pit*F(22,0,20)
 -- A clear lane on the north lip carries the player past the two
 -- upright supports and under the upper landing.
 for side=-1,1,2 do
  local cable=bank*F(0,0,8.52*side)
  for _,b in {-1,1} do
   local p=cable*F(9.08*b,0,0)
   shape(m,p*F(0,8.33,0),V(.55,16.66,.59),soot,rust,true)
   shape(m,p*F(0,1.01,0),V(.73,2.02,.73),teal,metal,true)
   rod(m,p,0,11.7,0,-3.72*b,16.39,0,.39,copper,rust)
   rod(m,p,0,16.46,0,-2.82*b,-.58,1.75*-side,.16,dark,metal)
   tubeZ(m,p*F(0,16.31,0),1,1.16,gold,rust)
  end
  shape(m,cable*F(0,16.35,0),V(18.71,.88,.62),brick,metal)
  wire(m,(cable*F(-9,16.81,0)).Position,(cable*F(9,16.81,0)).Position,2.95)
  shape(m,bank*F(0,-.54,side*6.73),V(13.36,.8,.72),soot,metal)
  shape(m,bank*F(0,1.21,side*6.86),V(13.16,2.45,.25),brown,wood,true)
  shape(m,bank*F(0,2.5,side*6.86),V(13.3,.21,.38),gold,metal)
 end
 for i=-10,10 do
  local slat=bank*F(.63*i,-.152,0)
  shape(m,slat,V(.609,.38,13.78),if i%4==1 then dust else shade(dust,.76),wood,true)
 end
 shape(m,bank*F(-7.53,-.19,0),V(3.4,.43,7.92),steel,panel,true)
 for _,z in {-3.8,3.8} do
  shape(m,bank*F(-7.43,1.26,z),V(2.31,.24,.21),copper,rust)
  shape(m,bank*F(-7.43,2.93,z),V(2.31,.24,.21),gold,rust)
  shape(m,bank*F(-6.47,1.51,z),V(.28,3.01,.28),soot,metal,true)
 end
 -- A scavenged canopy and salvaged, mismatched siding.
 local room=bank*angle(-90)
 for i=-3,3 do
  local back=room*F(i*1.92,4.35,-6.21)
  shape(m,back,V(1.9,8.7,.26),if i%2==0 then teal else shade(teal,.83),panel,true)
  shape(m,back*F(.88,0,.17),V(.12,8.7,.17),gold,rust)
  local fly=room*F(i*1.94,9.43,0)*A(.095,0,0)
  local cloth=if i%2==1 then claret else ivory
  shape(m,fly,V(1.93,.18,14.07),cloth,M.Fabric)
  shape(m,fly*F(0,-.39,6.98),V(1.93,.81,.13),cloth,M.Fabric)
 end
 for _,x in {-6.44,6.44} do
  shape(m,room*F(x,4.33,6.27),V(.25,8.66,.25),copper,metal,true)
  shape(m,room*F(x,8.36,0)*A(.095,0,0),V(.22,.29,13.09),soot,rust)
  rod(m,room,x,5.77,6.21,x,8.57,3.25,.19,gold,metal)
 end
 -- Shafts 91 and 92. One under the well pipes, one under the table.
 local tableBase=room*F(0,0,2.73)
 tube(m,tableBase*F(0,.15,0),.24,5.09,dark,panel)
 tube(m,tableBase*F(0,.28,0),.07,4.56,copper,rust)
 for i=0,7 do
  tube(m,tableBase*angle(i*45)*F(0,.32,2.02),.099,.17,steel,metal)
 end
 tube(m,tableBase*F(0,1.61,0),2.64,2.62,claret,rust,true)
 for _,height in {.54,1.59,2.71} do tube(m,tableBase*F(0,height,0),.12,2.76,steel,metal) end
 sign(m,tableBase*F(0,1.56,1.36),1.31,.81,"92",teal,ivory,false)
 tube(m,tableBase*F(0,3.05,0),.27,4.17,brown,wood,true)
 tube(m,tableBase*F(0,3.22,0),.116,3.69,teal,M.Fabric)
 for i=-2,2 do
  local face=tableBase*F(i*.48,3.307+.012*i,0)*angle(9*i+9)
  shape(m,face,V(.44,.029,.66),ivory,M.SmoothPlastic)
  shape(m,face*F(0,.022,0)*angle(45),V(.137,.018,.137),if i%2==0 then claret else coal,M.SmoothPlastic)
  tube(m,tableBase*F(i*.35,3.37,.97),.17,.28,if i%2==0 then gold else brick,metal)
 end
 for j=0,1 do
  local bottleRack=room*F(0,2.97+j*1.79,-5.42)
  shape(m,bottleRack,V(11.53,.18,1.36),brown,wood)
  for i=-6,6 do
   if (i+2*j)%4==1 then continue end
   local bottle=bottleRack*F(i*.83,.1,-.1)
   local height=if (i+j)%3==0 then .86 else .61
   local color=if i%2==1 then teal else brick
   tube(m,bottle*F(0,height/2,0),height,.42,color,M.Glass)
   tube(m,bottle*F(0,height+.12,0),.31,.177,color,M.Glass)
   tube(m,bottle*F(0,.36,0),.26,.434,if i%3==1 then gold else ivory,M.Fabric)
  end
 end
 local marquee=room*F(0,7.43,-5.66)
 sign(m,marquee,11.43,2.04,"39    /    CASINO",coal,ivory,true)
 for side=-1,1,2 do
  shape(m,marquee*F(0,side*1.16,.19),V(11.56,.107,.19),light,lampMaterial())
  shape(m,marquee*F(side*5.84,0,.19),V(.107,2.43,.19),light,lampMaterial())
 end
 local pendant=room*F(0,6.92,2.61)
 tube(m,pendant*F(0,1.13,0),2.21,.1,coal,metal)
 tube(m,pendant,.42,1.67,soot,metal)
 local glow=tube(m,pendant*F(0,-.22,0),.14,1.31,sun,lampMaterial())
 local bulb=Instance.new("PointLight")
 bulb.Enabled=not editPreview bulb.Range=13 bulb.Brightness=1.81 bulb.Color=C(255,187,113) bulb.Parent=glow
 local lamps=room*F(0,10.26,6.29)
 sign(m,lamps,13.34,2.5,"SYNDICATE",teal,ivory,true)
 for i=-6,6 do
  tubeZ(m,lamps*F(i,1.42,.11),.19,.22,if i==-3 or i==4 then soot else sun,if i==-3 or i==4 then rust else lampMaterial())
 end
end

local function casino(m,f,pit)
 local garnet=C(134,47,31)
 local ochre=C(194,138,57)
 local enamel=C(229,206,158)
 -- A ruined fan of enamel playing cards crowns the entrance. The
 -- exposed sockets are dark, including the bulbs still in their seats.
 local crown=f*F(0,18.24,19.5)*angle(180)
 for i=-1,1 do
  local card=crown*F(3.65*i,if i==0 then 1.47 else 0,if i==0 then .42 else 0)*A(0,0,-i*.37-.048)
  local red=i~=1
  local ink=if red then garnet else coal
  shape(m,card,V(5.86,8.48,.47),ink,metal,true)
  shape(m,card*F(0,0,.28),V(5.32,7.89,.18),enamel,rust)
  shape(m,card*F(0,0,.405)*A(0,0,pi/4),V(2.32,2.32,.12),ink,metal)
  for _,flip in {-1,1} do
   local p=card*A(0,0,if flip==1 then 0 else pi)*F(-1.78,2.81,.4)
   sign(m,p,1.29,1.75,"A",enamel,ink,false)
  end
  rod(m,card,0,0,-.34,0,-4.8,-1.04,.36,copper,rust)
 end
 for _,y in {11.38,15.04} do
  shape(m,f*F(0,y,17.83),V(22.3,.48,.57),garnet,metal)
  for i=-10,10 do
   tubeZ(m,f*F(i,y,17.48),.23,.31,if (i+3*y)%4<1 then soot else ochre,rust)
  end
 end
 for side=-1,1,2 do
  for i=1,3 do
   local h=f*F(side*(10+i*1.45),13.2,18+i*.45)
   shape(m,h,V(1.82,7.9-i*1.52,2.42),if i==2 then ochre else garnet,rust)
  end
 end
 -- Salvagers left two independent caged battery lamps at the hoist.
 shape(m,pit*F(0,-2.35,33.56),V(8.3,.96,1.12),diesel,metal,true)
 for _,x in {-2.91,2.91} do
  local lamp=pit*F(x,-3.61,32.26)
  shape(m,lamp*F(0,.86,.57),V(.24,.33,1.64),dark,rust)
  tube(m,lamp*F(0,.57,0),.33,1.02,soot,metal)
  tube(m,lamp*F(0,-.56,0),.18,.76,soot,metal)
  local glow=tube(m,lamp,1.04,.58,C(246,183,98),lampMaterial())
  for j=0,3 do tube(m,lamp*angle(90*j)*F(0,0,.34),1.15,.055,coal,metal) end
  local light=Instance.new("PointLight")
  light.Enabled=not editPreview light.Color=C(255,185,104) light.Range=15 light.Brightness=1.5 light.Parent=glow
 end
end

local function sink(root)
	local m=model(root,locations[7].name)
	-- A large intake pit under the old plant, framed with exposed steel and aggregate.
	-- Surface claim marker and fight stay clear within twelve studs of the flag.
	local f=F(locations[7].x,0,locations[7].z)
	local pit=f*F(0,0,58)
 casino(m,f,pit)
 cardroom(m,pit)
 -- The two flooded side shafts flank the open gallery. Protect its
 -- central ramp, lower folio and both Atlas lockers from water voxels.
 for _,s in {-1,1} do
  local basin=pit*F(22*s,0,8)
  if not editPreview then
   workspace.Terrain:FillBlock(basin*F(0,-10,0),V(16,8,52),M.Water)
  else
   shape(m,basin*F(0,-6,0),V(16,.31,52),diesel,M.Glass)
  end
  local hut=basin*F(0,0,-13)*angle(180)
  shape(m,hut*F(0,4,-3),V(17,8,3),diesel,wood,true)
  shape(m,hut*F(0,8.21,1)*A(-.13,0,s*.06),V(19,.74,13),copper,rust,true)
  for _,x in {-7,7} do
   shape(m,hut*F(x,4,5),V(.52,8,.41),soot,metal,true)
   rod(m,hut,x,5.47,5,x,8,2.51,.28,steel,rust)
  end
  shape(m,hut*F(0,1.53,1),V(12,3,1.74),soot,wood,true)
  shape(m,hut*F(0,3.24,1),V(12.63,.34,2.51),brick,wood,true)
  sign(m,hut*F(0,6.92,5.17),13.7,2.1,if s==-1 then "39    /    CASINO" else "SYNDICATE",brick,chalk,true)
  for i=-2,2 do
   tube(m,hut*F(i*2.36,1.21,3.36),2.42,.23,dark,metal)
   tube(m,hut*F(i*2.36,2.32,3.36),.38,1.24,brick,M.Leather)
  end
 end
	for s=-1,1,2 do
		local edge=pit*F(s*35.3,0,0)
		shape(m,edge*F(0,-6.3,0),V(1.7,15.7,81.25),steel,stone,true)
		shape(m,pit*F(s*21,-.67,-20),V(26,1.37,42),steel,stone,true)
		spillway(m,pit,s)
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
	shape(m,f*F(0,-.198,16.14),V(15.38,.75,3.85),steel,panel,true)
	local ramp=f*F(0,.18-.5*dy,32.5)*A(math.atan2(dy,run),0,0)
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
	sign(m,pit*F(0,-2.23,32.5)*angle(180),9.28,1.56,"VAULT   39",dark,bone,true)
	for k=-2,2 do
		shape(m,pit*F(3*k,-6.8,38.14),V(2.94,9.24,.45),diesel,panel)
		for j=-2,2 do
			shape(m,pit*F(3*k,j*.52-5.2,37.88),V(2.09,.19,.29),soot,rust)
		end
	end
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
	sign(m,f*F(0,13.19,17.68)*angle(180),19.92,3.01,"DEVIL'S   SINKHOLE",diesel,chalk,true)
	shed(m,f*F(33,0,2)*angle(-105),"METERING",true)
	tank(m,f*F(-25,0,-5),14.12,13.34,C(115,98,79),true)
	tank(m,f*F(-37,2.65,8)*A(.18,.32,1.21),16,9,brick,true)
end

-- The cars use part bounds for collisions. Keep the layered rock faces solid
-- and the highway grade open, including off-road cuts between the benches.
local function washBanks(m,plan)
 local banks=model(m,"Cut banks")
 local strata={{C(168,143,111),M.Limestone},{C(154,100,69),M.Sandstone},{C(197,171,134),M.Sand}}
 for _,s in plan.banks do
  local a,b=plan.wash[s.section-1],plan.wash[s.section]
  local p,q=V(a.x,0,a.z),V(b.x,0,b.z)
  local frame=CFrame.lookAt((p+q)*.5,q)*angle(s.side*90)
  local ford=plan.fords[1]
  if not editPreview and (frame.X-ford.x)^2+(frame.Z-ford.z)^2<525^2 then continue end
  local col,mat=table.unpack(strata[s.zone])
  local h,d=s.height,(p-q).Magnitude
  local edge=s.toe+s.depth
  local f=frame*F(0,0,edge)
  -- The local positive Z axis points up the bank, away from the wheel path.
  shape(banks,f*F(0,h*.5-.35,-s.depth*.5),V(d+9,h+.7,s.depth),col,mat,true,"Wedge")
  shape(banks,f*F(0,h*.46-.5,5),V(d+5,h*.92+1,11),shade(col,.84),mat,true)
  if h>11 then
   shape(banks,f*F(0,h*.97,5),V(d+6,h*.13,13),shade(col,1.12),M.Limestone,true)
  end
 end
 local H=require(game.ReplicatedStorage.Shared.Highways)
 local palette={chalk,brick,diesel}
 for i,cross in plan.fords do
  local site=model(m,"Ford "..i)
  local r=plan.roads[cross.road]
  -- Flood gauges flank the two approaches. Keep the bed open across the highway.
  local span=(cross.width*.5+36)/cross.sine
  for side=-1,1,2 do
   local x,z,dx,dz=H.sample(r,cross.t+side*span)
   local p=V(x,0,z)
   local road=CFrame.lookAt(p,p-V(dx,0,dz)*side)
   local f=road*F(r.w*.5+6,0,0)
   shape(site,f*F(0,6,0),V(1.9,12,.85),soot,rust,true)
   for j=1,6 do
    shape(site,f*F(0,j*1.65, .47),V(1.6,1.56,.12),if j%2==0 then chalk else brick,metal)
   end
   sign(site,f*F(0,12,.62),5.2,3.7,("0%d"):format(i),coal,palette[i] or chalk,true)
   if i==1 then
    for k=1,4 do
     local rock=f*F(1+math.sin(k*3.8),.36,-k*7)*A(.16*k,.53*k,.22)
     shape(site,rock,V(3.2,1.3+k*.38,4.2),shade(chalk,.8+k*.04),M.Limestone,true)
    end
   elseif i==2 then
    leanFence(site,f*F(4,0,4)*angle(-12),7)
    wrecker(site,f*F(17,0,-9)*angle(64),brick)
   else
    tank(site,f*F(14,5,6)*A(.03,.17,1.57),18,11,diesel,true)
   end
  end
 end
end

-- A sediment ribbon uses pairs of flat triangles. Adjacent sections share
-- endpoints even where a dry channel changes width or direction.
local function silt(m,a,b,c,col,mat)
 local ab,bc,ca=(a-b).Magnitude,(b-c).Magnitude,(c-a).Magnitude
 if ab>=bc and ab>=ca then a,b,c=c,a,b elseif ca>=bc then a,b,c=b,c,a end
 local axis=(c-b).Unit
 local foot=b+axis*(a-b):Dot(axis)
 local h=(a-foot).Magnitude
 if h<.05 then return end
 local up=(a-foot).Unit
 for _,p in {b,c} do
  local len=(foot-p).Magnitude
  if len<.05 then continue end
  local back=(foot-p).Unit
  local cf=CFrame.fromMatrix((a+p)*.5,up:Cross(back),up,back)
  shape(m,cf,V(.05,h,len),col,mat,false,"Wedge").CastShadow=false
 end
end
local function dryWash(root,plan)
 local m=model(root,"Seasonal wash")
 local ford=plan.fords[1]
 local route=plan.roads[ford.road]
 local _,_,dx,dz=require(game.ReplicatedStorage.Shared.Highways).sample(route,ford.t)
 local gravelColor=C(146,119,97)
 for i=2,#plan.wash do
  local a,b=plan.wash[i-1],plan.wash[i]
  local p,q=V(a.x,0,a.z),V(b.x,0,b.z)
  local f=CFrame.lookAt((p+q)*.5,q)
  local d=(p-q).Magnitude
  -- Road tops sit at .12 and the shoulders of a turnout at .04.
  -- Stagger the flood marks so bends overlap without coplanar surfaces.
  local w=(a.width+b.width)*.5
  local function band(x,y,width,extra,col,mat)
   local part=shape(m,f*F(x,y-.05+.002*(i%3),0),V(width,.1,d+extra),col,mat)
   part.CastShadow=false
  end
  if (f.X-ford.x)^2+(f.Z-ford.z)^2<360^2 then
   local prev
   local function normal(index)
    local a,b=plan.wash[index-1],plan.wash[index+1]
    return V(a.z-b.z,0,b.x-a.x).Unit
   end
   local l,r=normal(i-1),normal(i)
   local saved=terrainSeed
   terrainSeed=127*i+72685
   -- Gravel bars collect at the outer bends. Fragments of the high
   -- water line continue beyond the crushed-stone wheel paths.
   for side=-1,1,2 do
    for j=1,3 do
     local bar=f*F(side*w*n(.33,.6),0,d*n(-.5,.5))*angle(n(-27,27))
     if (bar.X-ford.x)^2+(bar.Z-ford.z)^2<200^2 then
      if math.abs((bar.X-ford.x)*dz-(bar.Z-ford.z)*dx)>route.w/2+6 then
       gravel(m,bar,n(1.4,4.7))
       tuft(m,bar*F(2,0,3),n(1.5,3.6))
      end
     end
    end
   end
   terrainSeed=saved
   local edges={-.65,-.29,.14,.61}
   local cols={C(163,127,93),C(152,120,93),C(167,131,96)}
   for k=0,3 do
    local t=k/3
    local pos=p:Lerp(q,t)
    local left=l:Lerp(r,t)
    local width=a.width+(b.width-a.width)*t
    local j=(i+t)*8
    local row={}
    for u,v in edges do
     row[u]=pos+left*(width*v+6*math.sin(j*.39+u)+3*math.sin(j*1.69+u*3)+5*math.sin(j*.22))
     if prev and u>1 then
      local mat=if u==3 or math.sin(j+u)>.65 then M.Pebble else M.Sand
      silt(m,prev[u-1],row[u-1],row[u],cols[u-1],mat)
      silt(m,prev[u-1],prev[u],row[u],cols[u-1],mat)
     end
    end
    prev=row
   end
  else
   band(0,.009,w+31,24,C(182,150,115),M.Sand)
   band(0,.018,w,17,gravelColor,M.Pebble)
   band(w*.17*math.sin(i*.22),.027,w*.41,9,if i>141 then C(201,182,146) else C(118,99,86),M.Ground)
  end
  local side=if math.sin(i*.23)>0 then 1 else -1
  local bank=f*F(side*(w*.5+9),0,0)
  local safe=true
  for _,s in plan.segments do
   local x,z=bank.X-s.x,bank.Z-s.z
   local t=math.clamp(x*s.dx+z*s.dz,0,s.d)
   if (x-t*s.dx)^2+(z-t*s.dz)^2<64^2 then safe=false break end
  end
  for _,lot in plan.stops do
   if (bank.X-lot.x)^2+(bank.Z-lot.z)^2<100^2 then safe=false break end
  end
  if safe then
   if i%5==0 then bareThorn(m,bank,n(1.5,2.8)) end
   if i%3==0 then tuft(m,bank*F(4,0,-6),n(1.2,2.6)) end
   local height=n(1,6)
   local rock=bank*angle(n(-16,16))*F(0,height*.36,0)
   local size=V(n(9,19),height,n(14,34))
   if (bank.X-ford.x)^2+(bank.Z-ford.z)^2>=525^2 then
    shape(m,rock,size,if i>141 then bone else dust,M.Limestone,true,"Wedge")
   end
  end
 end
 washBanks(m,plan)
end

local function turnout(parent,p,title,beds)
 local lot=model(parent,title.." turnout")
 local use=p.use
 lot:SetAttribute("LandUse",use)
 lot:SetAttribute("District",locations[p.id].key)
 local a,b=V(p.ax,0,p.az),V(p.x,0,p.z)
 local f=CFrame.lookAt(b,a)*angle(180)
 local len=(a-b).Magnitude
 local soil=dust:Lerp(beds[p.id][1],.12*p.belt)
 local side=if p.x*p.z>0 then 1 else -1
 local function box(x,y,z,w,h,d,c,mat)
  return shape(lot,f*F(x,y,z),V(w,h,d),c,mat,true)
 end
 local function rim(x,z,r,col)
  for k=0,9 do
   shape(lot,f*F(x,1.4,z)*angle(36*k)*F(0,0,r),V(r*.63,2.8,1.2),col,M.Limestone,true)
  end
 end
 local function pipe(x,z)
  for k=-2,2 do
   local g=f*F(x+k*8,3.8,z)*angle(90)
   if k~=0 then
    tubeZ(lot,g,7.95,3.8,copper,rust,true)
    tubeZ(lot,g*F(0,0,3.65),.48,4.4,soot,rust,true)
    box(x+k*8,1,z,2,2,5,dust,stone)
   else
    tubeZ(lot,g*F(6,-1.9,0)*angle(25),7,3.8,steel,rust,true)
   end
  end
 end
 if use=="wreck" or use=="ranch" then
  local saved=terrainSeed
  terrainSeed=math.floor(math.abs(p.x*141+p.z*187))+1
  for side=-1,1,2 do
   for j=1,4 do
    local t=(j-.5)/4
    local track=f*F(side*3.4+2*math.sin(t*4),.008,len*t)*angle(5*math.cos(t*4))
    shape(lot,track,V(n(1.4,2.4),.042,len*n(.13,.24)),C(157,133,109),M.Pebble).CastShadow=false
   end
  end
  for j=1,5 do
   local g=f*F(n(-24,24),-.19,n(-18,18))*angle(n(-35,35))
   sandDrift(lot,g,V(n(6,15),.67,n(14,27)),C(165,141,115))
  end
  for k=-1,1,2 do
   local g=f*F(k*n(18,29),0,n(-15,19))
   gravel(lot,g,n(1.2,3.4))
   tuft(lot,g*F(2,0,-1),n(1.4,3.8))
  end
  terrainSeed=saved
 else
  local shoulder=shape(lot,f*F(0,.025,len/2),V(14,.05,len),soil,M.Ground)
  shoulder.CastShadow=false
  shape(lot,f*F(0,.02,0),V(64,.04,48),shade(soil,.96),M.Ground).CastShadow=false
 end
 if p.belt==1 or use=="grid" then leanFence(lot,f*F(-30,0,-22),pick(3,9)) end
 if use~="brine" and use~="tailings" and use~="lease" then
  bareThorn(lot,f*F(30*side,0,18),n(.85,2.1))
 end
 for k=1,5-p.belt do
  local g=f*F((if k%2==0 then -1 else 1)*n(11,18),0,n(24,len-21))
  tuft(lot,g,n(1,2.3))
 end
 if use=="ranch" then
  leanFence(lot,f*F(-25,0,-18)*angle(-90),6)
  box(12,1.3,-9,16,2.6,5,dust,wood)
  box(12,2.65,-9,14,.08,3,soot,M.Ground)
  bareThorn(lot,f*F(-11,0,-6),3)
 elseif use=="wreck" then
  wrecker(lot,f*F(-13,0,-4)*angle(n(22,66)),brick)
  wrecker(lot,f*F(9,0,3)*angle(n(75,160)),steel)
  telegraph(lot,f*F(-23,0,10),23,true)
 elseif use=="abandoned" then
  box(0,.16,-4,38,.32,27,dust,stone)
  for k=0,5 do box(-16,2+k*1.3,-13,5,4,5,brick,M.Brick) end
  for k=1,4 do box(k*7-14,.8,-16,6.8,1.6,1.8,bone,stone) end
  bareThorn(lot,f*F(13,0,-4),2.4)
 elseif use=="yard" then
  shed(lot,f*F(-8,0,-5),title,true)
  wrecker(lot,f*F(16,0,5)*angle(22),diesel)
 elseif use=="stockroom" then
  shed(lot,f*F(8,0,-5),title,false)
  for k=-1,1 do
   box(-18,.4,k*9,9,.8,8,dust,wood)
   box(-18,3,k*9,8,4.4,7,sage,metal)
  end
 elseif use=="garage" then
  for j=-1,1,2 do
   for k=-1,1,2 do box(17*j,7,8*k-4,1,14,1,steel,rust) end
   wrecker(lot,f*F(11*j,0,-3)*angle(n(-11,11)),if j==1 then diesel else steel)
  end
  box(0,14,-4,39,.7,22,brick,rust)
  sign(lot,f*F(0,13,7.3),14,3,"I-20",diesel,bone,true)
 elseif use=="cistern" or use=="well" then
  rim(-14,-6,8,if use=="well" then bone else chalk)
  if use=="well" then rig(lot,f*F(-14,0,-6),31,13,3,true)
  else box(10,2,-9,23,4,2,chalk,M.Limestone) end
  drum(lot,f*F(18,0,3))
 elseif use=="arcade" then
  for k=-2,2 do
   local h=if k==2*side then 5 else 14
   box(k*12,h/2,-10,4,h,5,chalk,M.Limestone)
   if k<2 and k~=(if side==1 then 1 else -2) then
    box(k*12+6,15,-10,13,3,5,bone,M.Limestone)
    for j=-1,1,2 do
     shape(lot,f*F(k*12+6+j*3,12,-10)*A(0,0,.54*j),V(5,1.6,5),bone,M.Limestone,true)
    end
   end
  end
  rim(18*side,7,4.8,chalk)
 elseif use=="pallets" then
  for k=-2,2 do
   local stacks=pick(1,4)
   for j=1,stacks do
    box(k*9,j*4-3.7,-7,8,.6,8,dust,wood)
    box(k*9,j*4-1.7,-7,7,3.4,7,if j%2==0 then sage else steel,metal)
   end
  end
  sign(lot,f*F(0,2,-3.4),6,1.8,"WATTZ",diesel,bone,false)
 elseif use=="foam" or use=="tanks" then
  tank(lot,f*F(-12,0,-6),if use=="foam" then 12 else 22,17,if use=="foam" then bone else brick,true)
  tank(lot,f*F(10,5,-5)*A(0,.12,1.59),15,11,dust,true)
  drum(lot,f*F(7,0,12))
 elseif use=="windsock" then
  box(-22,14,-5,.58,28,.58,steel,rust)
  for k=1,6 do
   local t=f*F(-22+k*1.65-1,28-k*.65,-5)*A(0,0,-.38)
   shape(lot,t,V(1.92,4-k*.39,4-k*.39),if k%2==0 then brick else bone,M.Fabric,false,"Drum")
  end
  for k=-3,3 do box(8,.08,k*6,16,.16,2.3,bone,stone) end
 elseif use=="line" or use=="lease" then
  pipe(0,-14)
  if use=="lease" then
   jack(lot,f*F(-14,0,7)*angle(15),true)
   jack(lot,f*F(16,0,6)*angle(173),true)
  else drum(lot,f*F(12,0,4)) end
 elseif use=="mast" or use=="repeater" then
  local h=if use=="mast" then 34 else 58
  rig(lot,f*F(-12,0,-8),h,12,4,true)
  if use=="repeater" then
   for j=0,2 do
    local g=f*F(-12,h-4*j,-8)*angle(37*j)
    shape(lot,g,V(19,.38,.38),bone,metal)
   end
  end
  box(12,4,-6,12,8,10,diesel,rust)
 elseif use=="brine" then
  for j=-1,1,2 do
   box(15*j,.12,-3,23,.24,34,bone,M.Sand)
   box(15*j,.26,-3,20,.06,31,sage,M.Slate)
   box(15*j,1,-20,23,2,.8,dust,wood)
  end
  tank(lot,f*F(-18,0,-12),14,10,steel,true)
 elseif use=="grid" then
  for k=-2,2 do
   for j=1,3 do tube(lot,f*F(k*9,j-.5,-13),1,4,coal,M.SmoothPlastic,true) end
   box(0,.08,k*4,48,.16,1,bone,stone)
  end
  wrecker(lot,f*F(-15,0,2),brick)
 elseif use=="crusher" or use=="tailings" then
  for k=-3,3 do
   local h=n(4,14)
   shape(lot,f*F(k*7,h*.44,-8)*angle(n(-24,24)),V(10,h,18),if k%2==0 then dark else copper,M.Slate,true,"Wedge")
  end
  if use=="crusher" then
   for j=-1,1,2 do box(9*j,10,-12,2,20,2,steel,rust) end
   box(0,19,-12,22,6,11,brick,rust)
  end
 else error("Missing turnout "..use) end
end

-- Sediment comes off each outcrop in overlapping fans. Use the same
-- extent as the geology setback so deposits cannot span an entire roadway.
local function deposits(root,ridges,beds)
 local fans=model(root,"Alluvial fans")
 local sand=C(163,121,88)
 for i,p in ridges do
  local edge=p.r
  local col=beds[p.id][1]
  local base=F(p.x,0,p.z)*A(0,p.yaw,0)
  for side=-1,1,2 do
   local k=math.sin(i*7.31+side*3.7)
   local radius=edge*(.46+k*.06)
   local localX=side*edge*.17
   local localZ=side*edge*(.35+.035*k)
   local top=.023+.008*k+.006*side
   local deposit=tube(fans,base*F(localX,top-.06,localZ),.12,2*radius,
    sand:Lerp(col,.27+.07*k),if p.id==7 or p.id==4 then M.Sand else M.Ground,false)
   deposit.CastShadow=false
  end
 end
end

local function backcountry(root,plan)
 local pilot
 if not editPreview then
  pilot=require(script.Parent.Phantom)
  pilot.write(workspace.Terrain,plan)
  workspace:SetAttribute("PhantomBounds",Rect.new(pilot.west,pilot.north,pilot.east,pilot.northSouth))
  local r=pilot.ranch
  workspace:SetAttribute("RanchBounds",Rect.new(r.west,r.north,r.east,r.south))
  local f=pilot.field
  workspace:SetAttribute("WebbBounds",Rect.new(f.west,f.north,f.east,f.south))
  local survey={lots={},ridges={}}
  for _,p in plan.stops do
   table.insert(survey.lots,{math.round(p.x),math.round(p.z),math.round(p.ax),math.round(p.az)})
  end
  for index,p in plan.ridges do
   if p.h>=22 and not pilot.contains(p) then
    table.insert(survey.ridges,{math.round(p.x),math.round(p.z),math.round(p.r),math.round(p.h),math.round(p.yaw*1000),index,p.id})
   end
  end
  workspace:SetAttribute("CountySurvey",game:GetService("HttpService"):JSONEncode(survey))
 end
 local m=model(root,"Palo Pinto Divide")
 local beds={
  [2]={C(181,152,114),M.Limestone},[3]={C(157,133,109),M.Sandstone},
  [4]={C(193,164,126),M.Sandstone},[5]={C(81,69,62),M.Basalt},
  [6]={C(147,91,64),M.Sandstone},[7]={C(155,137,109),M.Limestone},
  [8]={C(143,117,92),M.Rock},[9]={C(112,69,53),M.Slate},
 }
 for index,p in plan.ridges do
  if pilot and pilot.contains(p) then continue end
  local base=F(p.x,0,p.z)*A(0,p.yaw,0)
  local ridge=model(m,"Ridge "..index)
  if not editPreview then ridge.ModelStreamingMode=Enum.ModelStreamingMode.Atomic end
  local r,h=p.r,p.h
  local col,mat=table.unpack(beds[p.id])
  caprock(index,p.id,true,function(x,z,yaw,w,d,low,high,tint,wedge)
   local bottom=if low==0 then -1 else low*h
   shape(ridge,base*F(x*r,(bottom+high*h)*.5,z*r)*A(0,yaw,0),
    V(w*r,high*h-bottom,d*r),shade(col,tint),mat,true,if wedge then "Wedge" else nil)
  end)
 end
 local titles={[2]="San Saba", [3]="Wattz", [4]="Webb", [5]="Poseidon", [6]="Phantom", [7]="Shaft 91", [8]="I-20", [9]="Rust-Maw"}
 deposits(root,plan.ridges,beds)
 local saved=terrainSeed
 for index,p in plan.stops do
  terrainSeed=137*index+19081
  turnout(m,p,titles[p.id],beds)
 end
 terrainSeed=saved
end

-- Branches are scenery only. Keep the last fifty studs free as a turning apron.
local function excursions(root,plan)
 local group=model(root,"Back roads")
 for i,s in plan.excursions do
  local m=model(group,s.name)
  local nodes=s.nodes
  local function point(k) return V(nodes[k].x,0,nodes[k].z) end
  local f=CFrame.lookAt(point(17),point(1))*angle(180)
  local function box(x,y,z,w,h,d,col,mat,solid)
   return shape(m,f*F(x,y,z),V(w,h,d),col,mat,solid)
  end
  for k=2,#nodes do
   local a,b=point(k-1),point(k)
   local at=CFrame.lookAt((a+b)*.5,b)
   local length=(b-a).Magnitude
   shape(m,at*F(0,.035+.003*(k%2),0),V(11,.06,length+2),C(140,108,82),M.Cobblestone).CastShadow=false
   local side=if k%5<2 then -1 else 1
   sandDrift(m,at*F(side*4,-.08,0)*angle(side*15),V(14,1.05,length),C(163,121,88))
   if k%4==0 and k<16 then
    local side=if k==8 then -1 else 1
    local g=at*F(17*side,0,0)
    tuft(m,g,2)
    gravel(m,g*F(3,0,0),1.3)
   end
  end
  local apron=box(0,.01,22,98,.05,128,shade(dust,.91),M.Ground)
  apron.CastShadow=false
  -- The different skyline on each branch is visible before committing to the turn.
  if i==1 then
   for j=-2,2 do
    for _,side in {-1,1} do
     local x,z=side*30,j*13
     local h=if j==1 and side==1 then 4 else 14
     box(x,h/2,z,4,h,4,chalk,M.Limestone,true)
     if j<2 and h==14 then box(x,15,z+6,5,3,15,bone,M.Limestone,true) end
    end
   end
   for _,x in {-8,8} do box(x,18,-28,6,36,8,chalk,M.Limestone,true) end
   box(0,37,-28,25,4,9,bone,M.Limestone,true)
   box(0,23,-28,20,3,8,chalk,M.Limestone,true)
   for j=0,4 do tube(m,f*F(0,33-j,-28),1.1,3+j*.9,copper,rust,true) end
   for _,z in {-15,-6,3,12} do
    for _,x in {-12,12} do box(x,1.4,z,13,1,2,dust,wood,true) end
   end
  elseif i==2 then
   for j=0,3 do
    local x=-33+22*j
    box(x,9,-26,21,18,3,steel,metal,true)
    box(x,10,-24,15,15,.6,if j==2 then soot else sage,rust,true)
    box(x,19,-16,22,1,28,diesel,rust,true)
    sign(m,f*F(x,16,-23),7,3,"0"..(j+1),diesel,bone,false)
    for k=1,3 do
     box(x+5,1.5,-16+k*5,4,3,4,dust,wood,true)
    end
   end
   box(0,29,-25,2,19,2,steel,rust,true)
   sign(m,f*F(0,38,-24),38,9,"WATTZ",diesel,bone,true)
   wrecker(m,f*F(-19,0,8)*angle(23),sage)
  elseif i==3 then
   airframe(m,f*angle(58))
   for j=1,6 do
    local u=f*angle(58)*F(0,.06,-18-j*9)
    shape(m,u,V(9,.1,9.4),coal,M.Ground)
    drum(m,u*F(9,0,0)*A(.1,.2,1.3))
   end
   rig(m,f*F(32,0,-17)*A(.16,0,.08),43,9,4,true)
   wrecker(m,f*F(27,0,16)*angle(-28),brick)
  elseif i==4 then
   for j=0,4 do
    local g=f*F(0,0,-16)*angle(j*68)*F(0,.04,-29)
    tube(m,g,.13,22+j*2,coal,M.Slate,false)
    jack(m,g*angle(j*17),true)
   end
   rig(m,f*F(0,0,-12)*A(-.22,0,.08),54,15,5,true)
   tank(m,f*F(17,0,-8),14,13,copper,true)
  elseif i==5 then
   for j=-1,1 do
    local x,h=j*32,if j==0 then 53 else 29
    rig(m,f*F(x,0,-17),h,10,4,true)
    local dish=f*F(x,h,-17)*A(-.48,j*.55,.1)
    tubeZ(m,dish,1,18,steel,rust,true)
    for k=1,8 do
     local spoke=dish*A(0,0,k*pi/4)
     rod(m,spoke,0,8.8,.5,0,0,7,.29,bone,metal)
    end
    tubeZ(m,dish*F(0,0,7),2,2,brick,rust)
   end
   shed(m,f*F(-28,0,11),"PHANTOM",true)
  elseif i==6 then
   for _,side in {-1,1} do
    for j=-1,1 do
     local x,z=side*31,j*28
     box(x,.05,z,35,.14,26,bone,M.Sand)
     box(x,.14,z,28,.09,20,if j==0 then sage else chalk,M.Slate)
     box(x,1,z-13,35,2,1,dust,wood,true)
    end
   end
   for j=0,3 do
    local x=(j%2-.5)*11
    local z=-32+math.floor(j/2)*11
    box(x,12,z,1,24,1,soot,rust,true)
   end
   tank(m,f*F(0,24,-27),13,18,diesel,true)
  elseif i==7 then
   for _,x in {-22,0,22} do box(x,17,-27,2,34,2,soot,rust,true) end
   box(0,26,-27,58,28,1.3,bone,stone,true)
   for j=-1,1 do
    for k=0,1 do
     if j~=0 or k==0 then wrecker(m,f*F(j*22,0,k*18)*angle(j*8+k*4),if j==1 then diesel else brick) end
    end
   end
   for j=0,5 do box(23-j*3,37-j*2,-26.27,3,.18,.21,dark,rust) end
  else
   for j=-1,1 do
    local x=j*22
    for _,side in {-1,1} do box(x+side*7,15,-22,2,30,2,soot,rust,true) end
    box(x,25,-22,19,15,18,copper,rust,true)
    box(x,15,-22,9,6,9,dark,rust,true)
    for k=1,4 do
     local at=f*F(x+n(-6,6),1,k*4-11)*angle(n(-20,20))
     shape(m,at,V(11,6,9),soot,M.Slate,true,"Wedge")
    end
   end
   rig(m,f*F(-37,0,-24),55,10,5,true)
  end
 end
end

function World.build(previewOnly)
	editPreview=previewOnly==true
	terrainSeed=19460920
	local root=model(workspace,"Frontier")
	ambience()
	countyFloor(root)
 local plan=require(script.Parent.County).plan(locations)
 if not editPreview then mapFloor(root,plan) end
	local station=Yard.build(root,R.wrecks,editPreview,R.feeder,TrackPlan)
	plains(root)
	railroad(root)

	countyRoads(root,plan)
	oilLeases(root)
	local builders={mission,distribution,field,refinery,relay,sink,interchange,rustmaw}
	for j,builder in builders do
		local s=sites[j]
		local f=F(s[1],0,s[2])*A(0,math.atan2(-s[1],-s[2]),0)
		builder(root,if builder==interchange then F(s[1],0,s[2]) else f)
	end
	for _,loc in locations do root[loc.name]:SetAttribute("RegionKey",loc.key) end
	Embassies.build(root,editPreview)
	backcountry(root,plan)
	dryWash(root,plan)
	excursions(root,plan)
	require(script.Parent.Districts).build(root,locations,plan,shape,sign,tube,model,sandDrift)
	return station
end

return World

