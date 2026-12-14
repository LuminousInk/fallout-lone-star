--!nonstrict
-- Hand-authored scenery for the seven neutral meeting points. +Z in each
-- local frame is the public approach, with the emissary at the origin.
local Embassies={}
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local pi,rad,cos,sin=math.pi,math.rad,math.cos,math.sin
local metal,rust,stone,brick=Enum.Material.Metal,Enum.Material.CorrodedMetal,Enum.Material.Concrete,Enum.Material.Brick
local wood,plank,fabric,hide=Enum.Material.Wood,Enum.Material.WoodPlanks,Enum.Material.Fabric,Enum.Material.Leather
local plate,tile=Enum.Material.DiamondPlate,Enum.Material.Slate
local tar,coal,iron,shale=C(34,30,27),C(48,45,41),C(80,76,69),C(98,95,89)
local paper,linen,clay,tan=C(229,212,169),C(200,181,140),C(148,106,73),C(164,135,93)
local brass,honey,copper,oxide=C(170,119,55),C(232,178,79),C(137,71,43),C(96,48,31)
local red,scarlet,blue,green=C(136,42,32),C(186,57,32),C(40,62,86),C(61,89,82)
local function yaw(deg) return A(0,rad(deg),0) end
local function roll(deg) return A(0,0,rad(deg)) end

Embassies.positions=table.freeze({
	V(-287,0,95), V(-68,0,-272), V(-168,0,-70), V(165,0,-170),
	V(175,0,106), V(88,0,78), V(58,0,289),
})
-- Rows are in the same order as the server-side envoy records.
local headings={0,-87,165,-133,143,-127,-61}
-- Degrees about Y. The counter faces local +Z. For an avatar (-Z)
-- that should look out into the street, add 180 degrees to the heading.
Embassies.headings=table.freeze(headings)

local function part(m,cf,size,color,material,solid,form)
	local p=Instance.new(if form=="Wedge" then "WedgePart" else "Part")
	p.Name=material.Name
	p.Anchored=true
	p.CanTouch=false
	p.CanCollide=solid==true
	p.CanQuery=p.CanCollide
	p.CastShadow=size.X+size.Y+size.Z>2.65
	p.TopSurface=Enum.SurfaceType.Smooth
	p.BottomSurface=Enum.SurfaceType.Smooth
	if form=="Disk" then p.Shape=Enum.PartType.Cylinder end
	if form=="Orb" then
		local oval=Instance.new("SpecialMesh")
		oval.MeshType=Enum.MeshType.Sphere
		oval.Parent=p
	end
	p.Size=size
	p.CFrame=cf
	p.Color=color
	p.Material=material
	p.Parent=m
	return p
end
local function box(m,f,x,y,z,w,h,d,c,mat,solid,rot)
	return part(m,if rot then f*F(x,y,z)*rot else f*F(x,y,z),V(w,h,d),c,mat,solid)
end
local function disk(m,f,x,y,z,dia,thick,c,mat,axis,solid)
	local cf=f*F(x,y,z)
	if axis=="Z" then cf=cf*yaw(90) elseif axis~="X" then cf=cf*roll(90) end
	return part(m,cf,V(thick,dia,dia),c,mat,solid,"Disk")
end
local function orb(m,f,x,y,z,w,h,d,c,mat,tilt)
	return part(m,f*F(x,y,z)*(tilt or F()),V(w,h,d),c,mat,false,"Orb")
end
local function strut(m,f,x,y,z,tx,ty,tz,w,c,mat,solid)
	local u,v=V(x,y,z),V(tx,ty,tz)
	local axis=v-u
	local vertical=if math.abs(axis.Unit.Y)<.998 then V(0,1,0) else V(1,0,0)
	return part(m,f*CFrame.lookAt((u+v)/2,v,vertical),V(w,w,axis.Magnitude),c,mat,solid)
end
local function hoop(m,cf,r,thick,color,mat,count)
	count=count or 12
	for i=1,count do
		local p=cf*A(0,0,2*pi*i/count)
		box(m,p,0,r,0,2*r*math.tan(pi/count)+thick*.34,thick,thick,color,mat)
	end
end

-- Airfield rescue bay. A striped pull-out canopy, empty recovery gantry,
-- paired back cylinders, dry hose reels and marked canvas stretcher.
local function rescue(m,f)
	local rescueRed=C(155,43,25)
	box(m,f,0,3.85,-8.2,15,7.71,.62,rescueRed,rust,true)
	box(m,f,0,5.6,-7.82,14.75,1.34,.18,linen,metal)
	box(m,f,0,.47,-6.65,15,.94,3.6,coal,plate,true)
	box(m,f,0,4.52,-7.48,5.86,6.89,.56,tar,metal,true)
	for s=-1,1,2 do
		local col=f*F(7.1*s,0,-1)
		box(m,col,0,4.25,0,.47,8.5,.47,iron,metal,true)
		box(m,col,0,1.18,0,.72,2.36,.72,red,rust,true)
		box(m,col,0,1.91,0,.76,.32,.76,paper,metal)
		box(m,col,0,8.48,-3.67,.54,.31,8.67,iron,metal)
		strut(m,col,0,6.38,0,0,8.51,-2.57,.18,brass,rust)
		box(m,f,6.95*s,4.61,-8,.58,9.42,.54,tar,rust,true)
		box(m,f,7*s,7.8,-5.7,.42,2.15,.42,coal,metal)
		strut(m,f,7*s,6.8,-5.7,7*s,4.21,-7.93,.23,iron,rust)
		box(m,f,7*s,8.7,-3.74,.23,.16,8.59,brass,rust)
		for j=1,4 do
			box(m,f,s*(.9+(j-1)*1.84),8.82,-4.35,1.86,.22,8.37,
				if j==3 then linen else rescueRed,fabric,false,A(-.094,0,0))
		end
		box(m,f,s*1.49,4.81,-6.96,.32,6.65,.38,shale,metal)
		strut(m,f,0,7.48,-6.95,s*1.32,5.76,-6.96,.27,brass,rust)
		box(m,f,s*1.34,4.12,-6.61,.54,1.8,.47,brass,metal)
		box(m,f,s*.98,2.31,-6.27,1.39,.33,1.98,iron,plate)
		-- Spare boots and frame clamps
		box(m,f,s*.77,1.38,-5.75,1.1,.79,1.62,tar,hide)
		box(m,f,s*.77,2.02,-6.17,1.06,1.05,.84,oxide,hide)
		for j=1,3 do
			box(m,f,(s*3.84)+(j-2)*.72,7.19,-7.8,.31,.76,.16,paper,metal,false,roll(-24))
		end
	end
	box(m,f,0,8.64,-.21,15.37,.69,.52,rescueRed,rust)
	for j=-4,4 do
		box(m,f,j*1.56,8.61,.064,.43,.59,.046,linen,metal,false,roll(-27))
	end
	local badge=f*F(0,9.53,-.37)
	disk(m,badge,0,0,0,4.44,.46,coal,metal,"Z")
	disk(m,badge,0,0,.25,4.15,.19,scarlet,rust,"Z")
	disk(m,badge,0,0,.39,3.48,.16,red,metal,"Z")
	for j=0,1 do
		box(m,badge,0,0,.55+j*.04,.88,2.96,.16,paper,metal,false,roll(90*j))
	end
	for i=1,3 do
		local b=f*F(3.55+i*.95-1,0,-6.92)
		disk(m,b,0,2.81,0,.9,3.69,brass,metal)
		orb(m,b,0,4.62,0,.91,.83,.91,brass,metal)
		disk(m,b,0,5.18,0,.36,.48,iron,metal)
		box(m,b,0,5.43,0,.72,.12,.16,red,metal)
		for _,k in {2.1,3.6} do disk(m,b,0,k,0,.96,.17,coal,metal) end
	end
	for i=0,1 do
		local b=f*F(-4.99,2.59+2.76*i,-7.09)
		disk(m,b,0,0,-.63,.67,.87,iron,metal,"Z")
		disk(m,b,0,0,0,2.71,.96,coal,rust,"Z")
		for j=1,3 do disk(m,b,0,0,.4+.09*j,2.74-.55*j,.18,if j==2 then tan else linen,fabric,"Z") end
		disk(m,b,0,0,.82,.74,.49,iron,metal,"Z")
		strut(m,b,-.58,-.74,.58,-1.14,-1.42,.58,.2,tan,hide)
	end
	local cot=f*F(5.26,0,-2.11)*yaw(9)
	box(m,cot,0,1.64,0,2.11,.22,5.68,linen,fabric,true)
	for s=-1,1,2 do
		box(m,cot,1.08*s,1.66,0,.15,.22,6.45,brass,metal)
		for k=-1,1,2 do
			disk(m,cot,s,.36,2.02*k,.69,.24,tar,metal,"X")
			strut(m,cot,s,.45,2*k,s,1.58,-1.85*k,.12,iron,metal)
		end
	end
	for j=-1,1 do box(m,cot,0,1.78,j*1.81,2.1,.08,.23,oxide,hide) end
	-- A heavy smoke hood waiting on its stand beside a pair of spare cuffs.
	local hood=f*F(-5.53,0,-2.98)*yaw(19)
	box(m,hood,0,1.37,0,2.41,2.74,2.11,oxide,rust,true)
	box(m,hood,0,2.68,0,2.59,.28,2.22,iron,plate)
	disk(m,hood,0,3.14,0,1.17,.66,tar,metal)
	orb(m,hood,0,4.13,0,2.08,2.06,1.92,rescueRed,rust)
	box(m,hood,0,4.21,.68,1.59,.71,.67,tar,metal)
	box(m,hood,0,4.22,1.02,1.34,.54,.13,blue,metal)
	disk(m,hood,0,4.61,.12,2.54,.19,scarlet,metal)
	box(m,hood,0,4.98,-.03,.29,.48,1.47,brass,metal)
	for s=-1,1,2 do
		disk(m,hood,s*.94,3.96,0,.74,.42,coal,metal,"X")
		disk(m,hood,s*.44,3.57,.95,.61,.43,iron,metal,"Z")
		disk(m,hood,s*.44,3.57,1.19,.44,.13,coal,plate,"Z")
		box(m,hood,.69*s,1.34,1.04,.28,2.55,.21,iron,metal)
		box(m,hood,.69*s,2.17,1.21,.38,.45,.16,brass,metal)
		disk(m,f,s*2.31,3.82,-6.45,.74,1.61,oxide,metal)
		disk(m,f,s*2.31,4.47,-6.45,.84,.19,brass,metal)
		box(m,f,s*2.31,3.07,-6.68,.85,.23,1.24,iron,metal)
	end
end

-- The checkpoint is visibly undermanned. Its flag tears away toward the
-- outside, the border map has place markers but no writing, and the second
-- perimeter is down to a few sandbags and empty stools.
local function republic(m,f)
	f=f*F(0,0,-.62)
	local indigo=C(37,54,81)
	local worn=C(137,112,84)
	box(m,f,-2.86,3.71,-8,9.31,7.42,.78,worn,brick,true)
	box(m,f,-3.24,7.63,-8,9.13,.42,1.03,tan,stone)
	box(m,f,4.86,1.54,-8,5.72,3.08,.86,worn,brick,true)
	for i=1,5 do
		local h=6.3-.86*i
		box(m,f,i*.93+1.28,h/2,-8,.93,h,.78,worn,brick,true)
		if i%2==1 then box(m,f,i*.93+1.28,h+.16,-7.92,.96,.36,.65,oxide,brick,false,roll(11-i)) end
	end
	box(m,f,-6.85,4.71,-6.96,.42,9.42,.52,iron,rust,true)
	box(m,f,.23,4.67,-7,.33,9.32,.42,iron,rust,true)
	box(m,f,-3.34,8.07,-5.76,8.62,.27,5.61,blue,fabric,false,A(.13,0,.034))
	box(m,f,-3.33,7.69,-2.96,8.71,.29,.27,iron,metal)
	for i=1,7 do
		box(m,f,-7.67+1.05*i,7.37,-2.89,.99,.39+(i%3)*.18,.16,indigo,fabric)
	end
	-- Faded aerial survey on the back wall.
	local chart=f*F(-3.47,4.64,-7.47)*roll(-3)
	box(m,chart,0,0,0,5.48,3.92,.23,oxide,wood)
	box(m,chart,0,0,.14,5.09,3.54,.058,linen,fabric)
	for i=1,5 do
		local x=-2.56+.83*i
		local y=.91*sin(i*1.12)
		disk(m,chart,x,y,.23,.19,.08,if i==5 then red else blue,metal,"Z")
		if i>1 then strut(m,chart,x-.83,.91*sin((i-1)*1.12),.21,x,y,.21,.047,indigo,metal) end
	end
	for _,s in {-1,1} do
		local x=-3.6+s*2.36
		box(m,f,x,1.36,-4.91,.36,2.72,2.7,iron,metal,true)
		for t=-1,1,2 do
			strut(m,f,x-.39,.03,-2.78+t*.44,x+.39,1.47,-2.78-t*.44,.12,oxide,wood)
		end
		box(m,f,x,1.51,-2.78,1.21,.15,1.07,iron,fabric)
	end
	box(m,f,-3.59,2.84,-4.9,6.48,.35,2.98,clay,plank,true)
	for i=0,3 do box(m,f,-4.1+.17*i,3.07+.07*i,-4.8,.93,.062,1.31,paper,fabric,false,yaw(i*11)) end
	local receiver=f*F(-5.5,3.79,-5.29)*yaw(11)
	box(m,receiver,0,0,0,1.74,1.58,.96,green,rust)
	box(m,receiver,0,0,.5,1.53,1.35,.14,iron,metal)
	disk(m,receiver,.36,.92,-.25,.19,.31,coal,metal)
	disk(m,receiver,.36,1.97,-.25,.067,2.13,iron,metal)
	for i=-1,1 do
		box(m,receiver,0,.22+.17*i,.59,1.29,.094,.07,tar,metal)
		disk(m,receiver,i*.46,-.34,.64,.28,.23,if i==0 then red else coal,metal,"Z")
	end
	for i=0,2 do disk(m,f,-1.74,3.16+i*.31,-5.27,.32,1.79,linen,fabric,"Z") end
	disk(m,f,-3.14,3.31,-5.46,.52,.64,indigo,metal)
	disk(m,f,-3.14,3.64,-5.46,.57,.08,linen,metal)
	disk(m,f,-3.14,3.7,-5.46,.46,.06,coal,metal)
	local standard=f*F(6.45,0,-3.41)*roll(-4)
	disk(m,standard,0,7.09,0,.19,14.18,iron,rust)
	orb(m,standard,0,14.29,0,.42,.42,.42,brass,metal)
	box(m,standard,-1.12,11.78,0,2.24,4.23,.12,indigo,fabric)
	local star=standard*F(-1.12,11.74,.13)
	for j=1,5 do
		local d=star*roll(j*72)
		for s=-1,1,2 do
			part(m,d*F(.119*s,.48,0)*roll(-90*s)*yaw(90*s),V(.09,.244,.69),paper,metal,false,"Wedge")
		end
	end
	disk(m,star,0,0,0,.58,.14,paper,metal,"Z")
	for i=1,5 do
		local x=-1.86-.82*i
		box(m,standard,x,12.83,.084*sin(i),.84,2.1-.12*(i%2),.14,linen,fabric,false,roll(2*i))
		box(m,standard,x,10.81+.072*i,.084*sin(i),.84,2.03-.169*i,.14,red,fabric,false,roll(3*i))
	end
	for i=1,5 do
		for j=1,4-i%3 do
			local post=f*F(4.82+i%2*1.52,.31+.59*(j-1),-7.67+i*2.2)
			box(m,post,0,0,0,1.34,.61,2.54,if j%2==1 then tan else worn,fabric,true,yaw(i*3-6))
			box(m,post,.1,0,0,.17,.64,2.61,clay,hide)
		end
	end
	for i=1,6 do
		box(m,f,2.75+.6*cos(i),.25+.043*i,-5.2+1.61*sin(i),.96,.54,.54,if i%2==1 then oxide else worn,brick,false,A(.1,.56*i,.12*i))
	end
end

-- Mission remnants. The belfry is intact over the centre bay but the side
-- walls have been capped with steel, and the pews face the road as cover.
local function convent(m,f)
	local mortar=C(182,154,118)
	local habit=C(43,39,43)
	local skin=C(121,92,72)
	local belfry=f*F(0,0,-9.4)
	box(m,belfry,0,4.68,0,7.3,9.36,1.97,mortar,stone,true)
	box(m,belfry,0,4.07,1.01,4.35,8.13,.17,tar,plank)
	disk(m,belfry,0,8.03,1.02,4.35,.2,tar,plank,"Z")
	box(m,belfry,0,10.61,0,7.74,.54,2.43,skin,brick)
	box(m,belfry,0,9.79,0,7.3,.9,1.96,mortar,stone)
	box(m,belfry,0,15.31,0,5.16,.91,1.45,skin,brick)
	disk(m,belfry,0,13.48,0,1.48,2.26,brass,rust)
	orb(m,belfry,0,14.44,0,1.52,1.23,1.52,brass,rust)
	disk(m,belfry,0,12.45,0,1.94,.44,copper,metal)
	disk(m,belfry,0,12.24,0,2.21,.17,brass,metal)
	orb(m,belfry,0,11.88,0,.57,.67,.57,tar,metal)
	box(m,belfry,0,17.39,0,.38,4.01,.38,tar,metal)
	box(m,belfry,0,17.79,0,2.67,.4,.39,tar,metal)
	for s=-1,1,2 do
		box(m,belfry,1.9*s,12.85,0,1.02,4.16,1.31,mortar,stone)
		strut(m,belfry,2.52*s,15.68,0,0,16.35,0,.72,mortar,stone)
		box(m,belfry,2.45*s,4.1,1,.6,8.2,.71,skin,brick)
		box(m,belfry,s*1.09,4.05,1.12,2.11,8.1,.21,oxide,plank)
		for j=1,3 do
			local y=j*2.38-1.28
			box(m,belfry,s*1.22,y,1.3,1.76,.25,.15,iron,rust)
			disk(m,belfry,s*1.97,y,1.39,.15,.06,tan,metal,"Z")
		end
		disk(m,belfry,s*.52,3.71,1.42,.51,.15,brass,metal,"Z")
		local banner=f*F(s*4.87,0,-7.19)
		local high=if s==1 then 5.68 else 8.8
		box(m,banner,0,high/2,-1.95,3.52,high,2.23,skin,brick,true)
		box(m,banner,0,high+.24,-1.85,3.59,.48,2.5,mortar,stone)
		box(m,banner,0,high*.5,-.68,2.71,high,.24,habit,fabric)
		for t=-1,1,2 do
			box(m,banner,t*1.19,high*.54,-.45,.13,high*.92,.15,linen,fabric)
		end
		box(m,banner,0,high-.83,-.28,2.99,1.52,.41,coal,plate)
		box(m,banner,0,high-.83,-.02,2.38,.23,.11,brass,metal)
		for t=-1,1 do
			box(m,banner,t*.66,high*.47,-.51,.29,1.91,.11,paper,fabric,false,roll(21))
		end
		local buttress=f*F(s*6.17,0,-5.98)
		for i=0,4 do
			local h=high*(.85-.157*i)+.41
			box(m,buttress,0,h/2,i*1.24,1.08,h,1.24,mortar,stone,true)
			box(m,buttress,0,h+.17,i*1.24,1.17,.35,1.27,skin,brick,false,A(.06*i,0,.02*i))
		end
		local bench=f*F(4.83*s,0,-3.55)*yaw(84*s)
		box(m,bench,0,1.17,0,5.43,.3,1.6,oxide,plank,true)
		box(m,bench,0,2.02,.78,5.39,2.13,.23,iron,plate,true,A(-.1,0,0))
		for t=-1,1,2 do
			box(m,bench,t*2.17,.62,0,.39,1.24,1.61,tar,wood,true)
			box(m,bench,t*2.17,2.04,.93,.26,2.26,.22,coal,metal)
		end
		box(m,bench,0,3.07,.9,5.57,.21,.48,coal,metal)
		for t=-1,1 do disk(m,bench,t*1.29,2.76,1.08,.15,.21,brass,metal,"Z") end
	end
	for j=-4,4 do
		box(m,belfry,2.52*sin(.34*j),8+2.44*cos(.34*j),1.32,.86,.67,.78,
			if j==0 then linen else skin,stone,false,roll(-19.5*j))
	end
	local rose=belfry*F(0,8.02,1.42)
	disk(m,rose,0,0,-.23,2.52,.57,tar,metal,"Z")
	for j=0,7 do
		local petal=rose*roll(j*45)
		orb(m,petal,0,.78,.09,.44,.94,.14,brass,metal)
		orb(m,petal,0,.78,.15,.27,.67,.13,if j%2==0 then red else blue,metal)
	end
	disk(m,rose,0,0,.22,.71,.22,linen,metal,"Z")
	disk(m,rose,0,0,.37,.43,.13,brass,metal,"Z")
	box(m,belfry,0,2.17,2.11,2.23,.17,1.35,tar,wood,false,A(.38,0,0))
	box(m,belfry,0,1.06,2.11,.49,2.13,.55,clay,wood,true)
	for t=-1,1,2 do box(m,belfry,t*.46,2.36,2.11,.92,.2,1.18,paper,fabric,false,A(.38,0,.13*t)) end
	for j=1,10 do
		box(m,f,5.16+.43*sin(j),.19,-1.97+.36*j,.72,.38,.41,if j%3==1 then linen else skin,stone,false,A(.21,.3*j,.15))
	end
end

-- Hotel exchange. A giant bent-wire trademark, dead lenses, empty till and
-- a folded paper ribbon leading into the document baler.
local function kiosk(m,f)
	f=f*F(0,0,-.42)
	local mint=C(117,151,141)
	local chrome=C(186,183,163)
	local xch=f*F(0,0,-5.5)
	box(m,xch,0,.26,0,9.45,.52,3.03,iron,plate,true)
	box(m,xch,0,4.61,0,8.9,8.54,2.43,green,metal,true)
	box(m,xch,0,5.39,1.25,7.54,4.02,.14,tar,metal)
	box(m,xch,0,5.37,1.34,7.14,3.73,.1,coal,plate)
	box(m,xch,0,8.58,0,10.11,.74,3.61,mint,metal)
	box(m,xch,0,8.71,.15,10.19,.25,3.72,linen,metal)
	box(m,xch,0,3.23,.71,9.87,.35,2.29,iron,plate,true)
	box(m,xch,0,2.91,.68,9.52,.3,2.25,mint,metal)
	box(m,xch,0,1.58,1.3,4.3,1.58,.21,tar,metal)
	for s=-1,1,2 do
		disk(m,xch,s*4.27,4.39,.78,1.04,7.85,mint,metal)
		for i=0,3 do disk(m,xch,s*4.27,6.59+i*.36,.78,1.15,.19,linen,metal) end
		for j=0,2 do box(m,xch,s*3.19,1.25+j*.44,1.31,1.54,.19,.16,tar,metal) end
		box(m,xch,s*2.61,5.32,1.44,1.22,3.54,.12,green,metal)
		for j=0,5 do
			box(m,xch,s*2.61,3.91+.55*j,1.55,1.04,.43,.24,if j==2 and s==1 then tar else mint,metal)
			box(m,xch,s*2.61,3.91+.55*j,1.69,.45,.11,.09,brass,metal)
		end
	end
	local eye=xch*F(0,6.16,1.5)
	disk(m,eye,0,0,-.11,2.07,.41,green,metal,"Z")
	for j,c in {iron,brass,tar,green} do disk(m,eye,0,0,.12*j,2.04-.34*j,.22,c,metal,"Z") end
	box(m,xch,0,4.17,1.64,3.24,.97,.38,linen,metal)
	box(m,xch,0,4.17,1.88,2.61,.37,.16,tar,metal)
	local coil=xch*F(0,11.95,.1)*roll(-27)
	local last=V(-1.61,-1.23,0)
	local function wire(x,y)
		strut(m,coil,last.X,last.Y,0,x,y,0,.27,chrome,metal)
		last=V(x,y,0)
	end
	for i=0,10 do wire(-1.61*cos(i*pi/10),1.74+1.61*sin(i*pi/10)) end
	for i=0,8 do wire(.29+1.32*cos(i*pi/8),-1.92-1.32*sin(i*pi/8)) end
	for i=0,7 do wire(-.13-.9*cos(i*pi/7),1.36+.9*sin(i*pi/7)) end
	wire(.77,-1.69)
	box(m,xch,.84,9.57,0,.32,1.31,.29,iron,metal)
	-- Accordion paper feed. Perforations run along the folded edge.
	for j=0,4 do
		box(m,xch,0,1.36+.53*j,1.85,2.22,.08,.76,paper,fabric,false,A(.79*(-1)^j,0,0))
		box(m,xch,.9,1.42+.53*j,1.85,.11,.07,.79,tan,fabric,false,A(.79*(-1)^j,0,0))
	end
	for _,side in {-1,1} do
		local mass=f*F(side*4.5,0,-1.87)*yaw(side*8)
		box(m,mass,0,.49,0,1.52,.97,2.44,green,metal,true)
		for j=0,2 do
			local ream=mass*F(0,1.34+.64*j,0)*yaw(4*((j+side)%3))
			box(m,ream,0,0,0,1.41,.62,2.21,linen,fabric)
			for t=-1,1,2 do box(m,ream,t*.48,0,0,.12,.67,2.25,oxide,hide) end
			box(m,ream,0,.23,1.12,1.31,.06,.06,paper,fabric)
		end
	end
end

-- A refinery reliquary made of valve housings and recovered brass.
-- All three amber lenses are opaque. The starburst reads in silhouette.
local function votive(m,f)
	local wine=C(101,21,16)
	local gold=C(187,139,71)
	local mask=C(191,167,121)
	local soot=C(30,28,28)
	local base=f*F(0,0,-7.7)
	for i=0,2 do
		box(m,base,0,.33+.64*i,0,12.75-i,.64,5.7-.63*i,if i==1 then coal else iron,tile,true)
		box(m,base,0,.49+.64*i,0,12.83-i,.09,5.79-.63*i,brass,rust)
	end
	box(m,base,0,7.23,0,4.81,10.63,1.47,tar,plate,true)
	local sun=base*F(0,11.11,-.25)
	hoop(m,sun,4.48,.44,coal,metal,18)
	hoop(m,sun*F(0,0,.23),4.45,.22,gold,metal,18)
	hoop(m,sun*F(0,0,.38),3.66,.16,copper,metal,16)
	for i=-8,8 do
		local spoke=sun*roll(i*11.25)
		local len=if i%4==0 then 4.35 elseif i%2==0 then 3.75 else 3.16
		box(m,spoke,0,2.92+len/2,0,if i%2==0 then .27 else .14,len,.19,if i%2==0 then gold else brass,metal)
		disk(m,spoke,0,4.47,.48,.43,.19,if i%4==0 then red else honey,metal,"Z")
	end
	for s=-1,1,2 do
		local pipe=base*F(s*4,0,0)
		disk(m,pipe,0,5.92,0,1.58,7.98,iron,rust,nil,true)
		disk(m,pipe,0,9.96,0,2.1,.29,brass,metal)
		disk(m,pipe,0,10.57,0,1.24,1.16,tar,plate)
		for j=1,5 do disk(m,pipe,0,8+.37*j,0,1.78,.15,brass,metal) end
		orb(m,pipe,0,11.23,0,1.19,1.21,1.19,copper,rust)
		strut(m,pipe,0,11.27,0,-1.26*s,11.27,0,.89,iron,metal)
		-- Outer metal standards and the torn folds of processional cloth.
		strut(m,pipe,1.36*s,1.1,0,1.36*s,13.1,0,.21,gold,rust)
		disk(m,pipe,1.36*s,12.61,0,1.19,.27,brass,metal,"Z")
		disk(m,pipe,1.36*s,12.61,.14,.83,.14,tar,metal,"Z")
		for j=1,3 do
			local h=6.48+.93*cos(j*2+s)
			box(m,pipe,s*(1.18+.43*j),12.39-h/2,-.31+.12*sin(j),.47,h,.15,if j==2 then red else wine,fabric,false,roll(2*s))
		end
		for j=0,2 do
			local drape=base*F(s*(1.13+j*.82),0,.93-.18*j)
			local h=8.85+.47*sin(j+s)
			box(m,drape,0,h*.5+2,0,1.14,h,.34,if j==1 then scarlet else wine,fabric,false,roll(-4*s))
			box(m,drape,0,h+2,0,1.17,4.19,.39,if j==1 then red else wine,fabric,false,roll(25*s))
			box(m,drape,.24*s,3.84,.22,.15,3.37,.11,gold,metal,false,roll(-4*s))
		end
		local hose=base*F(0,0,1.94)
		strut(m,hose,.63*s,8.53,0,1.09*s,6.82,0,.31,brass,metal)
		strut(m,hose,1.09*s,6.82,0,2.27*s,6.11,0,.31,brass,metal)
		strut(m,hose,2.27*s,6.11,0,3.26*s,6.8,-1,.31,brass,metal)
		for i=1,5 do disk(m,hose,s*(.64+i*.093),8.59-i*.36,0,.54,.19,soot,metal) end
		-- Small porcelain vessels, capped and unlit.
		for i=1,3 do
			local jar=f*F(s*(2.35+i*.83),1.93,-6.14)
			local h=.54+.31*((i+s)%3)
			disk(m,jar,0,h/2,0,.61,h,linen,stone)
			disk(m,jar,0,h,0,.69,.14,gold,metal)
			disk(m,jar,0,h+.19,0,.39,.24,red,metal)
		end
	end
	local face=base*F(0,10.24,1.55)
	orb(m,face,0,.38,-.49,5.15,5.48,2.52,wine,fabric)
	orb(m,face,0,.23,.21,4.31,4.59,1.47,soot,metal)
	box(m,face,0,.08,.7,2.62,2.77,.54,mask,metal)
	for s=-1,1,2 do
		box(m,face,1.34*s,.19,.63,.73,2.77,.51,gold,metal,false,roll(-19*s))
		box(m,face,.89*s,-1,.86,.52,1.52,.46,copper,metal,false,roll(-21*s))
	end
	for j=0,2 do
		local eye=face*roll(120*j)*F(0,.98,1.11)
		disk(m,eye,0,0,0,1.38,.48,soot,rust,"Z")
		disk(m,eye,0,0,.31,1.11,.32,brass,metal,"Z")
		disk(m,eye,0,0,.53,.81,.19,oxide,metal,"Z")
		orb(m,eye,0,0,.65,.57,.57,.29,honey,metal)
	end
	for i=-2,2 do box(m,face,i*.24,-1.49,1.2,.13,.66,.43,iron,metal) end
	disk(m,base,0,4.25,1.41,2.34,.92,iron,metal,"Z")
	disk(m,base,0,4.25,1.96,2.01,.21,gold,metal,"Z")
	disk(m,base,0,4.25,2.1,1.69,.19,coal,metal,"Z")
	for j=1,6 do box(m,base,0,4.25,2.27,1.51,.16,.18,brass,metal,false,roll(j*30)) end
	disk(m,base,0,4.25,2.42,.67,.29,red,rust,"Z")
end

-- A resting saddle horse. The forelegs have offset knees and fetlocks,
-- with each hock separately posed to carry the weight on the near side.
local function saddleHorse(m,f)
	local coat=C(128,70,44)
	local haunch=C(148,83,44)
	local dark=C(58,37,28)
	local flank=C(107,54,32)
	local blanket=C(45,95,96)
	local blaze=C(208,189,148)
	orb(m,f,0,4.04,0,5.82,2.34,2.18,coat,hide)
	orb(m,f,-2.16,4.14,0,2.49,2.46,2.22,haunch,hide,roll(11))
	orb(m,f,1.84,4.07,0,2.28,2.37,2.19,coat,hide,roll(-18))
	orb(m,f,2.34,5.21,0,1.76,3.92,1.51,haunch,hide,roll(-27))
	orb(m,f,3.67,6.37,0,2.58,1.26,1.03,coat,hide,roll(-41))
	orb(m,f,4.54,5.65,0,.99,.91,.88,dark,hide,roll(-29))
	orb(m,f,3.92,6.49,0,2.09,.47,.48,blaze,hide,roll(-44))
	box(m,f,0,4,-.02,5.57,1.41,1.55,dark,hide,true)
	for i=0,5 do
		orb(m,f,1.52+i*.263,5.17+i*.37,.11,.66,1.34,1.12,dark,hide,roll(-22))
	end
	for side=-1,1,2 do
		local z=side*.68
		local off=if side==1 then .1 else -.35
		local x=1.93+off
		orb(m,f,1.89,3.45,z,.92,2.13,.83,coat,hide,roll(-8))
		strut(m,f,1.91,3.56,z,x,1.96,z,.52,flank,hide)
		orb(m,f,x,1.94,z,.62,.64,.59,coat,hide)
		strut(m,f,x,1.95,z,x-.09,1.17,z,.39,flank,hide)
		strut(m,f,x-.09,1.23,z,x-.02,.43,z,.41,blaze,hide)
		local bx=-2.46-off
		orb(m,f,-2.31,3.46,z,1.38,2.35,.9,haunch,hide,roll(11))
		strut(m,f,-2.01,3.39,z,bx,1.92,z,.54,coat,hide)
		orb(m,f,bx,1.91,z,.59,.74,.55,flank,hide)
		strut(m,f,bx,1.97,z,bx+.09,1.02,z,.43,flank,hide)
		strut(m,f,bx+.09,1.09,z,bx+.21,.38,z,.39,blaze,hide)
		for _,foot in {x-.02,bx+.21} do
			orb(m,f,foot,.58,z,.53,.49,.49,blaze,hide)
			box(m,f,foot+.1,.25,z,.63,.44,.52,tar,hide,false,roll(-8))
		end
		orb(m,f,3.04,7.49,.32*side,.38,.99,.32,coat,hide,roll(-8+side*16))
		orb(m,f,3.67,6.64,.48*side,.23,.21,.13,tar,metal)
		orb(m,f,4.78,5.75,.36*side,.22,.18,.14,tar,hide)
		strut(m,f,3.09,7.37,.42*side,3.05,6.11,.51*side,.13,dark,hide)
		strut(m,f,3.05,6.11,.51*side,4.17,5.68,.48*side,.13,dark,hide)
		disk(m,f,4.14,5.62,.49*side,.26,.14,brass,metal,"Z")
		strut(m,f,4.19,5.64,.49*side,2.19,4.84,.74*side,.077,dark,hide)
		strut(m,f,2.19,4.84,.74*side,.91,5.57,.64*side,.077,dark,hide)
		local saddle=f*F(-.16,4.57,side*.93)
		box(m,saddle,0,0,0,2.62,1.34,.38,blanket,fabric)
		box(m,saddle,0,-.47,0,2.58,.13,.43,brass,fabric)
		box(m,saddle,.48,-.36,.22*side,.22,1.82,.19,dark,hide,false,roll(8))
		box(m,saddle,.62,-1.31,.22*side,.6,.11,.44,brass,metal)
		box(m,saddle,-1.15,.04,.28*side,1.21,1.21,.65,oxide,hide)
		box(m,saddle,-1.15,.26,.61*side,1.26,.51,.13,clay,hide)
		box(m,saddle,-1.15,.06,.71*side,.26,.27,.08,brass,metal)
	end
	box(m,f,0,5.13,0,2.53,.36,2.12,blanket,fabric)
	orb(m,f,-.14,5.38,0,2.67,.63,1.73,dark,hide)
	orb(m,f,-1.09,5.67,0,.52,.79,1.72,oxide,hide,roll(12))
	box(m,f,.87,5.71,0,.49,.68,1.13,oxide,hide,false,roll(-13))
	disk(m,f,-1.86,5.49,0,.76,2.16,tan,fabric,"Z")
	for s=-1,1,2 do disk(m,f,-1.86,5.49,.68*s,.82,.16,oxide,hide,"Z") end
	for j=-1,1 do
		orb(m,f,-3.36+.08*j,3.44,.14*j,.7,2.84,.42,dark,hide,roll(-22))
		orb(m,f,-3.93+.11*j,1.91,.18*j,.46,2.42,.4,dark,hide,roll(-8+9*j))
	end
end

local function couriers(m,f)
	saddleHorse(m,f*F(-2.41,0,-5.96)*yaw(7))
	for i=-1,1,2 do
		box(m,f,i*1.25,1.86,-8.67,.38,3.72,.38,clay,wood,true)
		box(m,f,i*1.25,3.51,-8.67,.44,.39,.44,oxide,rust)
	end
	box(m,f,0,3.5,-8.67,3.55,.31,.34,tan,wood)
	strut(m,f,1.43,3.58,-8.67,1.92,5.73,-6.48,.083,clay,hide)
	local w=f*F(6.69,0,-6.47)
	box(m,w,0,2.37,0,4.46,.44,8,clay,plank,true)
	box(m,w,0,3.26,-3.84,4.41,1.61,.34,oxide,plank,true)
	for s=-1,1,2 do
		box(m,w,s*2.18,3.18,0,.27,1.82,7.93,clay,plank,true)
		box(m,w,s*2.18,4.15,0,.39,.19,8.07,iron,rust)
		box(m,w,s*2.18,4.52,-.53,.14,.67,7.19,tan,fabric)
		for j=-1,1 do box(m,w,s*2.37,3.18,j*3.59,.18,2.09,.27,tar,rust) end
		box(m,w,s*1.2,1.94,3.13,.23,.27,8.47,oxide,wood)
		strut(m,w,s*1.15,.09,4.76,s*1.15,2.02,4.76,.23,iron,metal)
		for t=-1,1,2 do
			local h=w*F(2.58*s,1.59,2.64*t)*yaw(90)
			hoop(m,h,1.47,.28,coal,metal,10)
			for j=0,3 do box(m,h,0,0,0,.15,2.71,.19,tan,wood,false,roll(45*j)) end
			disk(m,h,0,0,0,.73,.74,copper,rust,"Z")
		end
		disk(m,w,0,1.58,s*2.64,.38,5.91,tar,metal,"X")
	end
	for i=-3,3 do
		local crest=w*F(0,4.06,-.5)*roll(i*25)
		box(m,crest,0,2.22,0,1.08,.12,7.21,if i==-1 then tan else linen,fabric)
		for _,z in {-3.38,0,3.39} do box(m,crest,0,2.33,z,1.11,.13,.15,oxide,hide) end
	end
	for i=-1,1 do
		local parcel=w*F(i*1.21,3.21,3.22)
		box(m,parcel,0,0,0,1.09,1.52,1,if i==0 then green else oxide,hide)
		box(m,parcel,0,.39,.47,1.14,.65,.18,tan,hide)
		box(m,parcel,0,.16,.53,.18,1.33,.19,coal,hide)
		box(m,parcel,0,.1,.67,.31,.25,.09,brass,metal)
	end
end

-- Groundwater survey. The bucket rests above dry masonry, the standpipe
-- has a mechanical gauge and an empty drip trough. All gear is stationary.
local function wells(m,f)
	f=f*F(0,0,-.54)
	local enamel=C(70,123,122)
	local caliche=C(152,131,101)
	local rig=f*F(-2.82,0,-7.44)
	disk(m,rig,0,.92,0,5.48,1.84,caliche,brick,nil,true)
	disk(m,rig,0,1.85,0,4.74,.09,tar,tile)
	for j=1,14 do box(m,rig*yaw(360*j/14),0,2.06,2.55,1.17,.51,.59,if j%3==0 then tan else linen,stone) end
	for i=0,2 do
		local leg=rig*yaw(i*120+60)
		strut(m,leg,0,0,3.63,0,12.44,.12,.43,clay,wood,true)
		strut(m,leg,0,.58,3.5,0,1.27,3.31,.55,iron,metal)
		strut(m,leg,0,8.38,1.3,0,8.85,1.17,.57,brass,metal)
	end
	disk(m,rig,0,11.89,0,1.4,1.02,iron,metal)
	disk(m,rig,0,10.52,0,1.96,.64,oxide,rust,"Z")
	disk(m,rig,0,10.52,.32,1.54,.12,brass,metal,"Z")
	disk(m,rig,0,10.52,.43,.51,.19,coal,metal,"Z")
	local winch=rig*F(-3,3.06,.93)
	for s=-1,1,2 do
		box(m,winch,s*.79,-1.53,0,.24,3.06,.31,oxide,wood)
		disk(m,winch,s*.57,0,0,1.26,.14,copper,rust,"X")
	end
	disk(m,winch,0,0,0,.44,2.27,iron,metal,"X")
	for i=-2,2 do disk(m,winch,i*.21,0,0,.91,.19,tan,hide,"X") end
	strut(m,winch,-1.09,0,0,-1.09,.62,.57,.13,iron,metal)
	disk(m,winch,-1.41,.62,.57,.19,.69,clay,wood,"X")
	strut(m,rig,.86,10.68,0,.86,5.69,0,.12,tan,fabric)
	strut(m,rig,-.89,10.59,0,-3,3.02,.89,.12,tan,fabric)
	for s=-1,1,2 do strut(m,rig,.86,5.79,0,.86+s*.82,4.87,0,.08,iron,metal) end
	disk(m,rig,.86,4.05,0,1.61,1.76,clay,plank)
	for j=1,3 do disk(m,rig,.86,2.59+.73*j,0,1.69,.14,coal,metal) end
	disk(m,rig,.86,4.95,0,1.32,.07,tar,wood)
	local vat=f*F(4,0,-7.61)
	disk(m,vat,0,.67,0,5.1,1.34,iron,stone,nil,true)
	disk(m,vat,0,4.79,0,4.87,7.12,enamel,rust,nil,true)
	orb(m,vat,0,8.33,0,4.87,2.67,4.87,green,metal)
	disk(m,vat,0,9.75,0,1.93,.71,iron,plate)
	for i=0,4 do
		disk(m,vat,0,1.23+1.78*i,0,5.07,.22,if i==2 then paper else coal,metal)
		for k=-1,1 do
			local b=vat*yaw(38*k)
			disk(m,b,0,1.23+1.78*i,2.56,.16,.13,brass,metal,"Z")
		end
	end
	local gauge=vat*F(0,6.49,2.58)
	disk(m,gauge,0,0,0,2.48,.76,iron,metal,"Z")
	disk(m,gauge,0,0,.41,2.14,.15,linen,metal,"Z")
	for j=-5,5 do box(m,gauge*roll(23*j),0,.84,.51,.08,if j%3==0 then .27 else .16,.1,coal,metal) end
	strut(m,gauge,0,0,.57,.61,-.31,.57,.11,red,metal)
	disk(m,gauge,0,0,.59,.24,.14,coal,metal,"Z")
	disk(m,vat,-2.37,4.6,1.28,.56,7.52,copper,metal)
	disk(m,vat,-2.37,8.23,-.3,.55,3.31,copper,metal,"Z")
	for j=1,5 do disk(m,vat,-2.37,1.52*j,1.28,.71,.21,brass,rust) end
	for s=-1,1,2 do
		box(m,vat,2.12*s,5.15,4.4,.24,10.31,.27,iron,metal,true)
		strut(m,vat,2.12*s,8.56,4.42,2.12*s,10.08,2.24,.15,brass,metal)
	end
	box(m,vat,0,10.14,4.4,5.43,.33,.29,oxide,metal)
	for j=-3,3 do
		local c=if j%2==0 then enamel else linen
		box(m,vat,j*.82,10.34,2.41,.84,.14,5.32,c,fabric,false,A(.06,0,0))
		box(m,vat,j*.82,9.81,5.01,.81,.73,.13,c,fabric)
	end
	local trough=f*F(6,0,-1.91)
	box(m,trough,0,.56,0,2.02,1.12,4.13,clay,plank,true)
	for s=-1,1,2 do
		box(m,trough,.99*s,.92,0,.19,1.84,4.27,enamel,rust)
		box(m,trough,0,.92,2.12*s,2.09,1.84,.15,iron,metal)
	end
	for i=0,2 do
		local jar=f*F(-6.23+i*.11,0,-4.5+i*1.72)
		disk(m,jar,0,.81,0,1.45,1.62,linen,metal)
		disk(m,jar,0,1.62,0,1.58,.17,enamel,metal)
		disk(m,jar,0,.64,0,1.47,.56,enamel,metal)
		disk(m,jar,0,1.81,0,.61,.21,oxide,metal)
	end
end

local builders={rescue,republic,convent,kiosk,votive,couriers,wells}

function Embassies.build(root,previewOnly)
	-- Studio and runtime intentionally share the same static details.
	local group=Instance.new("Folder")
	group.Name="Embassies"
	for index,build in builders do
		local m=Instance.new("Model")
		m.Name="Outpost"..index
		m:SetAttribute("EnvoyIndex",index)
		build(m,F(Embassies.positions[index])*yaw(headings[index]))
		m.Parent=group
	end
	group.Parent=root
	return Embassies.positions
end

return Embassies
