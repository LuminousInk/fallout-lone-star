--!nonstrict
-- One static model for edit preview and runtime. Rigging repairs work by layer.
local Yard={}
local V,F,A=Vector3.new,CFrame.new,CFrame.Angles
local pi=math.pi
local rgb=Color3.fromRGB
local rust,orange,rail,steel,brick,ash,cream,tar,green=rgb(112,54,31),rgb(168,83,43),rgb(73,65,55),rgb(97,103,94),rgb(129,67,48),rgb(122,108,90),rgb(211,184,126),rgb(43,40,36),rgb(55,80,72)
local M=Enum.Material
local function folder(root,name)
 local f=Instance.new("Folder") f.Name=name f.Parent=root return f
end
local function part(g,n,cf,w,h,d,c,mat,solid)
 local p=Instance.new("Part") p.Name=n p.Size=V(w,h,d) p.CFrame=cf
 p.Color=c p.Material=mat or M.CorrodedMetal p.Anchored=true
 p.CanCollide=solid==true p.CanTouch=false p.CanQuery=p.CanCollide
 p.TopSurface=Enum.SurfaceType.Smooth p.BottomSurface=Enum.SurfaceType.Smooth
 p.Parent=g return p
end
local function cyl(g,n,cf,w,d,c,mat,solid)
 local p=part(g,n,cf,w,d,d,c,mat,solid) p.Shape=Enum.PartType.Cylinder return p
end
local function label(p,words,tint)
 local g=Instance.new("SurfaceGui") g.Name="Enamel" g.Face=Enum.NormalId.Back
 g.CanvasSize=Vector2.new(800,math.floor(p.Size.Y/p.Size.X*800)) g.Parent=p
 local l=Instance.new("TextLabel") l.Name="Sign" l.Size=UDim2.fromScale(1,1) l.BackgroundTransparency=1
 l.TextScaled=true l.Text=words l.TextColor3=tint
 pcall(function() l.Font=Enum.Font.RobotoSlab end)
 l.Parent=g
end
-- Center dock prototype. Local +Z faces the pit. Wheel contact is at rail height.
function Yard.engine(train,live,boost,body)
 local along,up=A(0,-pi/2,0),A(0,0,pi/2)
 local black,oxide,paint,ivory,glass=rgb(39,39,38),rgb(104,54,32),rgb(193,88,29),rgb(204,190,159),rgb(29,47,48)
 local function block(n,x,y,z,w,h,d,c,rot,solid,mat)
  return part(train,n,body*F(x,y,z)*(rot or F()),w,h,d,c,mat,solid)
 end
 local function drum(n,x,y,z,len,dia,c,rot,mat)
  return cyl(train,n,body*F(x,y,z)*(rot or F()),len,dia,c,mat)
 end
 -- Continuous hull behind three stepped levels of running boards and cowls.
 block("Underslung cradle",0,4,-1,12.2,4,73,black,nil,true)
 block("Box girder",0,7,-3,14.8,2.5,72,rail,nil,true)
 block("Enamel belt",0,10,-6,16.2,4.4,64,paint,nil,true)
 block("Reactor house",0,14,-10,13.6,5.8,52,black,nil,true)
 drum("Turbine jacket",0,15,-12,49,12,rail,along)
 for _,z in {-35,-27,-16,-5,6,12} do
  drum("Expansion joint",0,15,z,.56,12.42,oxide,along)
 end
 for _,z in {-24,-8} do
  for i=0,3 do drum("Cooling ring",0,21+i*.65,z,.56,5.4-i*.43,if i%2==0 then black else steel,up) end
  local port=cyl(boost,"Vent",body*F(0,23.4,z)*up,.12,3.84,tar,M.Metal)
  local vapor=Instance.new("Smoke")
  vapor.Color=ivory vapor.Opacity=.065 vapor.Size=2 vapor.RiseVelocity=5 vapor.Enabled=false vapor.Parent=port
 end
 block("Cab",0,16,17,13.4,9.1,15.8,black,nil,true)
 block("Cab apron",0,14.2,23,13.6,4.9,6.5,paint)
 block("Brow",0,21,17,14.3,1.1,17.3,rail)
 block("Crown",0,21.75,16.4,11.8,.62,15.8,ash)
 block("Forward deck",0,9.7,30,16.7,.74,10,steel,nil,true,M.DiamondPlate)
 block("Brush bar",0,5.2,36,16,2.7,3,paint,nil,true)
 for _,s in {-1,1} do
  -- Leading idlers are smaller than the rear traction groups.
  for _,z in {-32,-23,-14,-5,5,14,23,29,35} do
   local r=if z>20 then 2.68 else 3.91
   local x=if z>20 then 5.9 else 6.45
   drum("Driving wheel",x*s,r,z,1.24,2*r,tar,nil,M.Metal)
   drum("Tread",(x+.59)*s,r,z,.27,1.91*r,steel)
   drum("Dish",(x+.76)*s,r,z,.24,1.67*r,rail)
   for j=0,3 do
    block("Spoke",(x+.92)*s,r,z,.2,.29,1.52*r,ash,A(j*pi/4,0,0))
   end
   drum("Journal",(x+1.12)*s,r,z,.64,r*.72,black)
   drum("Boss",(x+1.5)*s,r,z,.19,r*.43,oxide)
  end
  block("Sill",8.21*s,8.31,-6,.69,.57,65,ivory)
  block("Fairing",8.35*s,7.21,-9,1.22,1.82,57,ivory)
  drum("Streamline",8.34*s,7.46,20,6.35,2.07,ivory,along)
  for _,z in {-33,-25,-17,-9,-1,7,15} do
   block("Panel seam",8.14*s,10.34,z,.11,3.64,.12,oxide)
   block("Skirt seam",8.98*s,7.23,z,.08,1.74,.15,black,A(.43,0,0))
   for k=0,2 do drum("Rivet",8.26*s,9.1+k*1.26,z+.37,.16,.22,steel) end
  end
  for _,z in {-30,-16,-2,15} do
   block("Air intake",6.94*s,14.87,z,.74,4.62,11.8,tar)
   for j=0,5 do block("Slat",7.41*s,13.05+j*.69,z,.58,.29,11.15,rail,A(0,0,s*.4)) end
  end
  block("Gangway",8*s,12.22,-13,2.31,.22,49,steel,nil,false,M.DiamondPlate)
  for j=0,7 do block("Stanchion",9*s,13.72,-37+j*6.8,.14,3.1,.14,rail) end
  for _,y in {13.67,15.23} do drum("Safety rail",9*s,y,-13.25,48,.17,steel,along) end
  block("Windshield",3.04*s,18.55,25.09,5.37,3.1,.22,glass,A(-.09,0,0),false,M.Glass)
  block("Cab glass",6.76*s,18.56,19,.23,3.14,8,glass,nil,false,M.Glass)
  block("Window post",6.95*s,18.56,19,.24,3.36,.21,steel)
  local sign=block("Road number",6.93*s,18.55,12,.24,3.4,4.5,tar)
  sign.CFrame*=A(0,s*pi/2,0) sign.Size=V(4.5,3.4,.24)
  label(sign,"6",cream)
  for i=0,2 do
   drum("Marker rim",s*6,17.25+i*1.36,25.27,.59,1.07,steel,along)
   drum("Marker glass",s*6,17.25+i*1.36,25.6,.21,.82,oxide,along,M.Glass)
   cyl(live,"Marker",body*F(s*6,17.25+i*1.36,25.73)*along,.11,.62,orange,M.Neon)
  end
  for k=0,3 do block("Nose grille",s*4.58,10.84+k*.63,26.42,4.73,.32,.16,rail) end
  for j=0,3 do block("Deck rail",7.79*s,11.62,25.6+j*3,.19,3.26,.19,tar) end
  for _,h in {11.7,13.2} do
   drum("Side rail",7.79*s,h,30,9.23,.17,steel,along)
   drum("End rail",4.46*s,h,34.52,6.67,.17,steel)
  end
  -- Broad swept pilot with worn bright wear strips.
  local cf=body*F(4.42*s,3.79,38.7)*A(0,.33*s,0)*A(-.25,0,0)
  part(train,"Plow",cf,9.41,6.59,.68,black,nil,true)
  for j=-1,1 do part(train,"Guard",cf*F(j*3.55,0,.43),.66,6.72,.36,steel,M.Metal) end
  for _,y in {-3.16,3.19} do part(train,"Wear bar",cf*F(0,y,.59),9.44,.52,.58,ash,M.Metal) end
 end
 for _,a in {{1.3,3.82,steel},{1.66,3.24,tar},{1.93,2.54,glass}} do
  drum("Lamp housing",0,14.28,25.31+a[1],.72,a[2],a[3],along)
 end
 local lens=cyl(live,"Pilot lamp",body*F(0,14.28,27.66)*along,.23,2.24,cream,M.Neon)
 local lamp=Instance.new("PointLight") lamp.Brightness=1.42 lamp.Range=30 lamp.Color=cream lamp.Enabled=false lamp.Parent=lens
end
function Yard.build(root)
 local m=Instance.new("Model") m.Name="Roundhouse" m.Parent=root
 local hub=folder(m,"Turntable")
 local bay=folder(m,"Engine shed")
 local train=folder(m,"No. 6")
 local patch=folder(m,"Patch")
 local pilot=folder(m,"Pilot")
 local live=folder(m,"Live")
 local overdrive=folder(m,"Overdrive")
 local beacon=folder(m,"Beacon")
 local wall=folder(m,"Dead rolling stock")
 local home=folder(m,"Homes")
 local function radial(deg,r)
  return F(0,0,12)*A(0,math.rad(deg),0)*F(0,0,-r)
 end
 local function track(cf,len,approach)
  local parent=if approach then bay else hub
  for z=-len*.5+1,len*.5,2.15 do
   part(parent,"Split tie",cf*F(0,.07,z),6.4,.16,.57,rail,M.Wood)
  end
  for _,x in {-2.2,2.2} do
   part(parent,"Web",cf*F(x,.23,0),.18,.22,len,rust)
   part(parent,"Rail",cf*F(x,.32,0),.27,.1,len,steel,M.Metal)
  end
 end
 for _,dir in {-1,1} do track(F(46*dir,0,12)*A(0,pi/2,0),60,true) end
 local flat=A(0,0,pi/2)
 for i,k in {{34,ash},{31.8,tar},{29,rail},{27.9,tar},{8,rust},{6,rail}} do
  cyl(hub,"Ring",F(0,.015*i,12)*flat,.08,k[1],k[2],if i==1 then M.Concrete else M.Metal)
 end
 for i=0,47 do
  local cf=radial(7.5*i,16.55)
  part(hub,"Coping",cf*F(0,.13,0),2.04,.27,.97,if i%3==0 then ash else steel,M.Concrete)
  if i%2==0 then part(hub,"Anchor",cf*F(0,.33,0),.19,.18,.19,rust) end
 end
 track(F(0,.34,12),31)
 part(hub,"Seized bridge",F(0,.25,12),8.6,.43,31,rail,M.DiamondPlate,true)
 for _,side in {-1,1} do
  for i=0,5 do
   part(hub,"Stanchion",F(side*4,1.75,i*5.6-2),.15,2.7,.15,rust)
  end
  for _,y in {1.7,3.1} do part(hub,"Handrail",F(side*4,y,12),.18,.16,28.2,orange) end
  for i=0,13 do
   part(hub,"Worn caution",F(side*3.45,.48,i*2.15-2)*A(0,.38,0),.78,.04,.72,cream)
  end
 end
 -- Clear the voxel surface. The outer spurs stay at grade.
 for _,p in hub:GetChildren() do p.CFrame+=V(0,.47,0) end
 cyl(hub,"Turntable footing",F(0,.22,12)*flat,.49,34,rail,M.Concrete,true)
 for i=-3,3 do
  local a=i*22
  local function at(y,r,x) return radial(a,r)*F(x or 0,y,0) end
  track(radial(a,34.5),37,true)
  -- Sawtooth sections, punched out clerestories and missing roof sheets.
  for _,x in {-6,6} do
   part(bay,"Spandrel",at(5,53,x),8.74,10,.86,brick,M.Brick,true)
   part(bay,"Lintel",at(12.9,53,x),8.74,.5,.95,ash,M.Concrete)
  end
  for j=-4,4 do
   part(bay,"Mullion",at(11.35,53,j*2.27),.15,2.9,.3,rail)
   if (j+i*3)%4~=0 and j<4 then
    local pane=part(bay,"Grimy pane",at(11.4,53,j*2.27+1.1),2.08,2.5,.12,green,M.Glass)
    pane.Transparency=.42
   end
  end
  part(bay,"Name board",at(11.65,24),9.5,2.4,.48,if i==0 then green else rust)
  if i~=0 then label(part(bay,"Stall",at(11.55,23.72),3.4,1.65,.16,rail),string.format("0%d",i+4),cream) end
  for side=-1,1,2 do
   local seam=a+side*11
   if side==-1 or i==3 then
    for _,r in {24,39,53} do
     local cf=radial(seam,r)
     part(bay,"Pier",cf*F(0,1.75,0),1.18,3.5,1.18,brick,M.Brick,true)
     part(bay,"Riveted column",cf*F(0,8.3,0),.46,10.3,.86,rail,M.Metal,true)
     part(bay,"Knee",cf*F(0,11.1,2)*A(-.79,0,0),.41,.45,5.6,rust)
    end
    part(bay,"Rafter",radial(seam,38.6)*F(0,13,0),.57,.54,31,rail)
   end
   if math.abs(seam)>76 then
    part(bay,"End wall",radial(seam,38.6)*F(0,5.45,0),.76,10.9,30,brick,M.Brick,true)
   end
  end
  for j=0,6 do
   local r=25.6+j*4.29
   local gap=(j*5+i*8+6)%9<3
   local width=r*.402
   local plate=part(if gap then patch else bay,"Tin",at(13.5,r)*A(.018,0,if gap then 0 else (.024*((i+j)%4-2))),width,.24,4.36,if gap then green elseif (i+j)%2==0 then rust else rail,nil,true)
   if gap then plate.Transparency=1 plate.CanCollide=false plate.CanQuery=false end
   part(bay,"Purlin",at(13,r+2),width+.4,.34,.26,rust)
   if not gap then
    for n=-2,2 do part(bay,"Rib",plate.CFrame*F(n*width*.18,.18,0),.12,.2,4.3,rail) end
   end
  end
  if i%2==0 then
   cyl(bay,"Flue",at(15.1,42)*flat,4.6,1.8,rust)
   cyl(bay,"Cap",at(17.3,42)*flat,.4,2.3,rail)
  end
  for j=1,6 do
   local x=(i*111+j*41)%8-4
   part(bay,"Shingle",at(.13,29+(j*11+i)%20,x)*A(.01,j*1.98+i,.06),.75,.16,2.5,ash,M.Wood)
  end
  local lamp=part(pilot,"Work light",at(9.9,24),2.5,.24,.75,rgb(255,205,119),M.Neon)
  lamp.Transparency=1
  local l=Instance.new("PointLight") l.Color=lamp.Color l.Range=21 l.Brightness=1.85 l.Enabled=false l.Parent=lamp
 end
 -- The sign is bolted to the shed, high enough to see beyond the turntable.
 local p=part(bay,"Dispatch",F(0,14.52,-8.05),21,3.7,.65,green,M.Metal)
 label(p,"T H E   R O U N D H O U S E",cream)
 for _,y in {12.67,16.37} do part(bay,"Trim",F(0,y,-7.77),21.5,.21,.6,orange,M.Metal) end
 for _,x in {-7,7} do part(bay,"Bracket",F(x,13.36,-10.18),.4,.51,4,rail,M.Metal) end
 m.PrimaryPart=part(m,"Lintel",F(0,10.75,-12),9.8,.45,1.15,rail)
 -- A fixed, gutted atomic switcher. Grilled sides, chipped enamel, round cab eyes.
 local body=F(0,.77,12)
 local enamel,brass,shade=rgb(46,88,85),rgb(201,150,78),rgb(26,37,39)
 local along=A(0,pi/2,0)
 part(train,"Bed",body*F(0,2.25,0),7,.68,20,rail,M.Metal,true)
 -- A rolled hood with three flanged service sections, above a steel running board.
 part(train,"Boiler casing",body*F(0,3.65,1.8),5.64,2.58,15,enamel,M.Metal,true)
 cyl(train,"Rolled hood",body*F(0,4.8,1.8)*along,15,5.64,rust,nil,true)
 for _,z in {-3.6,.5,4.6,9.16} do
  cyl(train,"Boiler strap",body*F(0,4.8,z)*along,.27,5.82,rail,M.Metal)
 end
 part(train,"Cab",body*F(0,5.61,-6.7),6.5,6.8,5.4,green,nil,true)
 part(train,"Eaves",body*F(0,9.03,-6.7),7.26,.26,6.35,brass,M.Metal)
 part(train,"Cap",body*F(0,9.21,-6.7),7.12,.33,6.21,rust)
 part(train,"Crown",body*F(0,9.47,-6.7),5.6,.32,5.32,rail,M.Metal)
 for _,side in {-1,1} do
  local function offset(x,y,z) return body*F(x*side,y,z) end
  for _,z in {-7,-4,4,7} do
   cyl(train,"Seized wheel",offset(2.81,1.42,z),.72,2.53,tar,M.Metal)
   cyl(train,"Hub",offset(3.19,1.42,z),.21,1.89,rust)
   cyl(train,"Axle cap",offset(3.33,1.42,z),.16,.52,steel,M.Metal)
  end
  part(train,"Walkway",offset(3.22,2.58,0),.95,.16,20,ash,M.DiamondPlate)
  part(train,"Door",offset(3.26,5.83,-6.7),.14,6.02,4.85,enamel,M.Metal)
  cyl(train,"Cab rim",offset(3.39,7.31,-6.7),.18,2.68,brass,M.Metal)
  cyl(train,"Cab glass",offset(3.5,7.31,-6.7),.12,2.35,shade,M.Glass)
  part(train,"Window bar",offset(3.58,7.31,-6.7),.08,2.4,.11,rail,M.Metal)
  local plaque=part(train,"Cab plate",offset(3.36,4.46,-6.7)*A(0,side*pi/2,0),3.43,2.1,.18,shade,M.Metal)
  label(plaque,"6",cream)
  plaque.Enamel.CanvasSize=Vector2.new(166,102)
  part(train,"Grab rail",offset(3.53,5.08,-8.95),.14,3.52,.14,brass,M.Metal)
  part(train,"Cab window",offset(1.57,8.24,-3.96),2.45,1.14,.15,shade,M.Glass)
  for _,z in {-1.56,2.54,6.85} do
   part(train,"Access panel",offset(2.85,4.72,z),.14,3.94,3.76,enamel,M.Metal)
   part(train,"Radiator",offset(2.96,5.22,z),.16,1.89,3.36,shade,M.Metal)
   for i=-2,2 do
    part(train,"Louvre",offset(3.05,5.22+.34*i,z)*A(0,0,side*.34),.28,.14,3.29,steel,M.Metal)
   end
  end
  part(train,"Pinstripe",offset(3.02,3.65,2.45),.07,.39,12.62,cream,M.Metal)
  cyl(train,"Return pipe",offset(3.02,6.37,2.4)*along,12.82,.28,brass,M.Metal)
  for _,z in {-3,1,5,8} do
   cyl(train,"Clamp",offset(3.02,6.37,z)*along,.28,.41,rail,M.Metal)
  end
  part(train,"Front step",offset(2.67,1.78,10.37),1.59,.25,1.67,ash,M.DiamondPlate)
  part(train,"Handhold",offset(3.29,3.35,10.46),.13,3.31,.13,brass,M.Metal)
  part(train,"Handhold",offset(3.29,4.96,9.19),.13,.13,2.68,brass,M.Metal)
  part(train,"Pilot skirt",offset(1.74,.92,11.34)*A(-.32,-side*.17,0),3.53,1.49,.36,orange,M.Metal)
  for i=0,3 do
   part(train,"Pilot rib",offset(.33+i*.87,.92,11.83-i*.15)*A(-.32,-side*.17,0),.24,1.45,.16,tar,M.Metal)
  end
 end
 local nose=body*F(0,4.8,9.35)
 cyl(train,"Head ring",nose*along,.36,5.64,brass,M.Metal)
 cyl(train,"Head casting",nose*F(0,0,.24)*along,.27,5.23,enamel,M.Metal)
 for j=0,11 do
  cyl(train,"Dog",nose*A(0,0,j*pi/6)*F(0,2.39,.45)*along,.19,.22,steel,M.Metal)
 end
 cyl(train,"Lamp bezel",nose*F(0,.98,.54)*along,.49,2.06,rail,M.Metal)
 cyl(train,"Lens",nose*F(0,.98,.83)*along,.18,1.64,shade,M.Glass)
 local head=cyl(live,"Pilot lamp",nose*F(0,.98,.97)*along,.14,1.48,cream,M.Neon)
 local spill=Instance.new("PointLight")
 spill.Brightness=1.12 spill.Range=13 spill.Color=cream spill.Enabled=false spill.Parent=head
 part(train,"Governor",body*F(0,2.7,10.7),3.6,2.55,1.3,enamel,M.Metal,true)
 local port=body*F(0,2.71,11.41)*along
 cyl(train,"Flange",port,.23,2.33,brass,M.Metal)
 cyl(train,"Vacant slot",port*F(-.14,0,0),.21,1.98,shade,M.Metal)
 cyl(live,"Installed",port*F(-.35,0,0),.36,1.87,steel,M.Metal)
 cyl(live,"Gauge",port*F(-.56,0,0),.11,1.34,rgb(104,204,185),M.Neon)
 part(live,"Needle",body*F(.16,2.88,12.07)*A(0,0,-.63),.11,.79,.09,tar,M.Metal)
 -- Three separate cots in bay one leave the center track and piers clear.
 for k=0,2 do
  local bed=radial(-66,29+k*7.8)*F(4.1,0,0)
  part(pilot,"Cot",bed*F(0,.84,0),2.52,.25,6.6,rail,M.Metal)
  part(pilot,"Mattress",bed*F(0,1.09,0),2.46,.35,6.34,ash,M.Fabric)
  part(pilot,"Blanket",bed*F(0,1.32,-.81),2.51,.16,4.26,if k==1 then green else rust,M.Fabric)
  part(pilot,"Pillow",bed*F(0,1.42,2.34),1.93,.36,1.13,cream,M.Fabric)
  for _,u in {-1,1} do
   for _,v in {-1,1} do part(pilot,"Cot leg",bed*F(u*1.1,.42,v*2.98),.13,.86,.13,rail,M.Metal) end
  end
 end
 -- Suspension lamps along the turntable rim. Each strand sags between posts.
 local prior
 for j=0,48 do
  local cf=radial(-145+j*290/48,17.65)
  local y=7.6-.86*math.sin((j%6)*pi/6)
  local point=cf.Position+V(0,y,0)
  if j%6==0 then part(live,"Light mast",cf*F(0,3.85,0),.15,7.7,.15,rail,M.Metal) end
  if prior then
   part(live,"Wire",F((point+prior)/2,point),.054,.054,(point-prior).Magnitude,tar,M.Metal)
  end
  if j%2==1 then
   part(live,"Socket",cf*F(0,y-.13,0),.17,.26,.17,rail,M.Metal)
   local bulb=part(live,"Festoon",cf*F(0,y-.36,0),.3,.4,.3,rgb(255,206,124),M.Neon)
   bulb.Shape=Enum.PartType.Ball
   if j%8==3 then
    local light=Instance.new("PointLight")
    light.Color=bulb.Color light.Brightness=.86 light.Range=13 light.Enabled=false light.Parent=bulb
   end
  end
  prior=point
 end
 for _,side in {-1,1} do
  local base=body*F(2*side,0,2.75)
  cyl(overdrive,"Stack",base*F(0,8.2,0)*flat,3.6,1.02,rail,M.Metal)
  for _,h in {6.7,9.4,9.98} do cyl(overdrive,"Collar",base*F(0,h,0)*flat,.21,1.31,orange,M.Metal) end
  local top=cyl(overdrive,"Vent",base*F(0,10.1,0)*flat,.12,.91,tar,M.Metal)
  local steam=Instance.new("Smoke")
  steam.Color=rgb(232,222,204) steam.Opacity=.075 steam.Size=1.6 steam.RiseVelocity=6
  steam.Enabled=false steam.Parent=top
  for _,z in {-6,29} do
   local tower=F(57*side,0,z)
   for _,x in {-1.3,1.3} do part(beacon,"Tower",tower*F(x,12,0),.37,24,.37,rail,M.Metal) end
   for i=0,5 do part(beacon,"Cross brace",tower*F(0,2+i*4,0)*A(0,0,if i%2==0 then .58 else -.58),.21,4.75,.24,rust) end
   local baseLight=F(V(57*side,24,z),V(4*side,0,12))
   part(beacon,"Reflector",baseLight,5,2.55,.8,rail,M.Metal)
   local lamp=part(beacon,"Flood",baseLight*F(0,0,-.49),4.65,2.19,.25,rgb(255,236,184),M.Neon)
   local light=Instance.new("SpotLight")
   light.Angle=87 light.Range=60 light.Brightness=4.8 light.Color=lamp.Color light.Enabled=false light.Parent=lamp
  end
 end
 for _,layer in {pilot,live,overdrive,beacon} do
  for _,fixture in layer:GetChildren() do fixture.Transparency=1 end
 end
 -- A row of stripped boxcars and a derailed one on each flank.
 for _,side in {-1,1} do
  for index=1,2 do
   local base=F(side*57,if index==1 then 4.95 else 3.91,if index==1 then -6 else 29)*A(0,.13*side,if index==1 then .04 else side*1.45)
   local paint=if side==1 then rust else green
   part(wall,"Boxcar",base,7,7.1,22,paint,nil,true)
   for j=-10,10 do
    part(wall,"Corrugation",base*F(-side*3.56,0,j),.28,6.92,.22,if j%3==1 then rust else rail)
   end
   for _,y in {-3.51,3.51} do part(wall,"Sill",base*F(0,y,0),7.5,.4,22.4,rail) end
   for _,z in {-9,-6,6,9} do cyl(wall,"Axle",base*F(0,-3.9,z),6.8,2,tar) end
   if index==1 then
    part(wall,"Sliding door",base*F(-side*3.8,-.3,0),.3,6,6.7,tar)
    for i=0,4 do part(home,"Porch",F(side*(51.8-i*.64),1.96-i*.38,-6),1.7,.36,7,ash,M.Wood,true) end
    part(home,"Door",base*F(-side*4,0,0),.24,5.86,4.5,ash,M.Wood)
    part(home,"Porch roof",F(side*52,9,-6)*A(0,0,side*.18),5,.26,10,orange)
   end
  end
 end
 for _,v in home:GetChildren() do v.Transparency=1 v.CanCollide=false v.CanQuery=false end
 local tank=F(-36,3.9,-39)*A(.08,.32,-.11)
 cyl(wall,"Oxidized tank",tank,20,7.6,rust,nil,true)
 for i=-2,2 do cyl(wall,"Band",tank*F(4.83*i,0,0),.33,7.87,rail) end
 for i=0,9 do
  part(wall,"Fallen sheet",tank*F(i*1.7-8,-1.21,3.6)*A(.33,i*.05,.17*(i%3)),3,6,.31,if i%2==0 then rail else ash,nil,true)
 end
 cyl(m,"Staff",F(12,9,24)*flat,18,.28,rail)
 local flag=part(m,"Colours",F(15.33,15.7,24),6.6,4.1,.16,green,M.SmoothPlastic)
 label(flag,"★",cream)
 flag.Enamel.CanvasSize=Vector2.new(168,104)
 local back=flag.Enamel:Clone() back.Face=Enum.NormalId.Front back.Name="Back" back.Parent=flag
 return m
end
function Yard.update(m,t,C)
 m["Engine shed"].Dispatch.Enamel.Sign.Text=if t.name=="" then "T H E   R O U N D H O U S E" else string.upper(t.name)
 local flag=m.Colours
 flag.Color=Color3.fromHex(C.colors[t.flagBase])
 flag.Enamel.Sign.TextColor3=Color3.fromHex(C.colors[t.flagInk])
 flag.Enamel.Sign.Text=C.emblems[t.flagMark]
 flag.Back.Sign.TextColor3=flag.Enamel.Sign.TextColor3
 flag.Back.Sign.Text=flag.Enamel.Sign.Text
 local tier=t.reactorTier or (if t.generator then 2 else 0)
 m:SetAttribute("ReactorTier",tier)
 for layer,on in {Patch=t.shed,Pilot=tier>=1,Live=tier>=2,Overdrive=tier>=3,Beacon=tier>=4,Homes=t.pop>0} do
  for _,v in m[layer]:GetChildren() do
   v.Transparency=if on then 0 else 1
   v.CanCollide=on and (layer=="Patch" or v.Name=="Porch")
   v.CanQuery=v.CanCollide
   local lamp=v:FindFirstChildWhichIsA("Light")
   if lamp then lamp.Enabled=on end
   local steam=v:FindFirstChildOfClass("Smoke")
   if steam then steam.Enabled=on end
  end
 end
end
return Yard
