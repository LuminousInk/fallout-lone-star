--!nonstrict
-- One static model for edit preview and runtime. Rigging repairs work by layer.
local Yard={}
local V,F,A=Vector3.new,CFrame.new,CFrame.Angles
local pi=math.pi
local rgb=Color3.fromRGB
local rust,orange,rail,steel,brick,ash,cream,tar,green=rgb(112,54,31),rgb(168,83,43),rgb(73,65,55),rgb(97,103,94),rgb(129,67,48),rgb(122,108,90),rgb(211,184,126),rgb(43,40,36),rgb(55,80,72)
local M=Enum.Material
local cement,grout,spall=rgb(160,147,123),rgb(91,82,70),rgb(119,108,89)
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
 -- TextScaled caps glyph height. Keep the painted digits proportional
 -- on round badges, narrow stall signs and the wide dispatch board.
 local w=math.min(760,math.floor(128*p.Size.X/p.Size.Y))
 g.CanvasSize=Vector2.new(w,math.floor(p.Size.Y/p.Size.X*w)) g.Parent=p
 local l=Instance.new("TextLabel") l.Name="Sign" l.Size=UDim2.fromScale(1,1) l.BackgroundTransparency=1
 l.TextScaled=true l.Text=words l.TextColor3=tint
 if Enum.Font then l.Font=Enum.Font.RobotoCondensed end
 l.Parent=g
end
-- Layered fixtures are anchored and share the same lifetime as the shed.
-- Local motion and sound live in StationFX. No per-frame server replication.
local enamel,brass,warm=rgb(39,72,70),rgb(186,133,67),rgb(255,199,114)
local function fixtureLight(p,color,range,power)
 local lamp=Instance.new("PointLight")
 lamp.Color=color lamp.Brightness=power lamp.Range=range lamp.Enabled=false lamp.Parent=p
end
local function pipe(g,n,a,b,diameter,color,material)
 local cf=F((a+b)/2,b)*A(0,pi/2,0)
 return cyl(g,n,cf,(a-b).Magnitude+.06,diameter,color,material or M.Metal)
end
local function repairBench(m,bay,pilot,patch)
 local base=F(-8.8,0,-97.2)
 part(m,"Repair desk",base*F(0,1.43,0),3.65,2.81,1.94,green,M.Metal,true)
 part(bay,"Vise top",base*F(0,2.96,0),4.13,.27,2.3,ash,M.WoodPlanks)
 for i=0,2 do
  local y=.74+i*.79
  part(bay,"Tool drawer",base*F(0,y,1),3.37,.71,.13,if i==2 then rust else enamel,M.Metal)
  part(bay,"Brass pull",base*F(0,y+.09,1.15),1.36,.14,.19,brass,M.Metal)
  for _,s in {-1,1} do cyl(bay,"Pin",base*F(1.49*s,y,1.1)*A(0,pi/2,0),.08,.13,steel,M.Metal) end
 end
 -- A plan of the radial stalls sits under a gooseneck lamp.
 local plan=base*F(-.27,3.12,.04)*A(0,.19,0)
 part(bay,"Plan",plan,2.26,.035,1.55,cream,M.Fabric)
 for i=-4,4 do
  part(bay,"Plan line",plan*F(0,.021,.32)*A(0,i*pi/9,0)*F(0,0,-.6),.027,.02,.58,green,M.SmoothPlastic)
 end
 cyl(bay,"Pit drawing",plan*F(0,.024,.32)*A(0,0,pi/2),.02,.47,green,M.SmoothPlastic)
 cyl(bay,"Plan roll",plan*F(0,.17,-.62),2.37,.29,cream,M.Fabric)
 local post=base*F(1.49,0,-.68)
 cyl(bay,"Foot",post*F(0,3.23,0)*A(0,0,pi/2),.28,.72,rail,M.Metal)
 pipe(bay,"Stem",post*V(0,3.26,0),post*V(.33,5.2,0),.13,brass)
 pipe(bay,"Elbow",post*V(.33,5.2,0),post*V(-.57,5.54,.35),.13,brass)
 local shade=post*F(-.57,5.29,.35)*A(0,0,pi/2-.38)
 cyl(bay,"Enamel shade",shade,.4,.68,green,M.Metal)
 cyl(bay,"Rolled lip",shade*F(-.22,0,0),.12,1.07,green,M.Metal)
 fixtureLight(cyl(pilot,"Desk lamp",shade*F(-.31,0,0),.18,.72,warm,M.Neon),warm,10,1.49)
 -- Offcuts and stacks of spare flashing left once the roof's patched.
 for i=0,3 do
  part(patch,"Spare sheet",base*F(-2.8,.26+i*.18,0)*A(0,.12*i,0),1.43,.12,4.21,if i%2==0 then green else ash,M.Metal)
 end
end

local function rainDamage(g,at,y)
 -- Overlapping pools sit on the shop floor. They do not supply clean water.
 local flat=A(0,0,pi/2)
 for i=0,3 do
  local p=cyl(g,if i==0 then "Pool" else "Spill",at*F(math.sin(i*2)*1.23,y+.014+i*.004,math.sin(i*4)*.68)*flat,
   .022,if i==0 then 2.64 else 1.54-i*.18,rgb(64,70,61),M.Glass)
  p.Reflectance=.19
 end
end

local function pressureWorks(bay,live,boost)
 local along,up=A(0,pi/2,0),A(0,0,pi/2)
 -- Heavy bus ducts and conductors terminate at the governor pedestal.
 local origin=F(8.21,3.69,-107.21)
 for i=0,7 do
  local angle=i*pi/4
  cyl(bay,"Seat stud",origin*F(1.54*math.cos(angle),1.54*math.sin(angle),1.58)*along,.23,.19,steel,M.Metal)
 end
 for _,d in {-1,1} do
  local a=origin*V(.89*d,.86,-.63)
  local b=origin*V(.89*d,3.8,-1.17)
  local c=origin*V(.89*d,4.75,-2.92)
  local e=origin*V(.89*d,4.75,-6.7)
  pipe(live,"Bus",a,b,.54,brass)
  pipe(live,"Bend",b,c,.54,brass)
  pipe(live,"Return",c,e,.54,brass)
  for j=0,2 do cyl(live,"Insulator",F(a:Lerp(b,.32+.12*j))*up,.18,.84,green,M.SmoothPlastic) end
  cyl(live,"Coupler",F(c)*along,.61,.88,tar,M.Metal)
 end
 for i=0,8 do
  local a=(i-4)*.48
  part(live,"Division",origin*F(0,0,2.225)*A(0,0,a)*F(0,.74,0),.048,.15,.035,tar,M.Metal)
 end
 fixtureLight(live.Gauge,rgb(151,232,200),6,.66)
 -- The intake above the center dock illuminates No. 6, not the whole shed.
 for _,s in {-1,1} do
  local f=F(V(s*6.94,19.38,-103.46),V(s*3.2,10.5,-116.2))
  part(bay,"Bridle",F(s*6.94,22.5,-103.5),.22,6.47,.31,steel,M.Metal)
  cyl(bay,"Hood",f*along,1.22,2.01,tar,M.Metal)
  local lens=cyl(live,"Inspection light",f*F(0,0,-.68)*along,.21,1.71,warm,M.Neon)
  local spot=Instance.new("SpotLight")
  spot.Face=Enum.NormalId.Right spot.Angle=92 spot.Range=35 spot.Brightness=1.49
  spot.Enabled=false spot.Color=rgb(255,218,166) spot.Parent=lens
 end
 -- Raise a separate exhaust riser through the roof above each turbine.
 -- Existing smoke sources move to the two outlets, leaving the cab clear.
 for _,port in boost:GetChildren() do
  if port.Name~="Vent" then continue end
  local z=port.CFrame.Position.Z
  local side=if z< -170 then -1 else 1
  local x=side*9.8
  local foot=V(0,25.72,z)
  local elbow=V(x,25.72,z)
  local h=if side==1 then 43 else 47
  pipe(boost,"Turbine cap",V(0,23.2,z),foot,4,tar)
  pipe(boost,"Header",foot,elbow,2.89,brass)
  for i=0,2 do cyl(boost,"Union",F(foot:Lerp(elbow,.21+i*.33)),.45,3.58,rail,M.Metal) end
  pipe(boost,"Riser",elbow,V(x,h,z),3.61,steel)
  cyl(boost,"Collar",F(x,30.87,z)*up,1.3,6.18,tar,M.Metal)
  for j=0,3 do
   cyl(boost,"Stack band",F(x,32.14+(h-33)*j/3,z)*up,1.34,3.95,if j%2==1 then orange else cream,M.Metal)
  end
  cyl(boost,"Rim",F(x,h,z)*up,.42,4.34,rail,M.Metal)
  port.CFrame=F(x,h+.24,z)*up
  port.Smoke.Color=rgb(229,227,215)
  port.Smoke.Opacity=.145 port.Smoke.Size=4.5 port.Smoke.RiseVelocity=9
 end
end

local function crownLights(g)
 -- The luminous outline follows the steel frame. The settlement's own
 -- enamel nameplate remains below it, clear of the star and the wings.
 local cf=F(0,40.68,-103.53)
 local face=A(0,pi/2,0)
 for _,side in {-1,1} do
  part(g,"Roof frame",cf*F(side*3.3,-6.69,-1.1),.68,7.33,2.21,rail,M.Metal)
  for i=0,2 do
   local f=cf*F(side*(10.5-i*.58),1.2-i*1.46,-.72)
   part(g,"Fin",f,9.8-i*1.68,1.26,.92,enamel,M.Metal)
   part(g,"Inlay",f*F(0,0,.52),9.4-i*1.68,.26,.21,warm,M.Neon)
  end
 end
 cyl(g,"Star bezel",cf*face,1.82,16.65,brass,M.Metal)
 cyl(g,"Porcelain",cf*F(0,0,.86)*face,.37,15.61,enamel,M.Metal)
 local function tip(i)
  local a,r=i*pi/5,if i%2==0 then 6.61 else 2.93
  return cf*V(math.sin(a)*r,math.cos(a)*r,1.31)
 end
 for i=0,9 do
  local a,b=tip(i),tip(i+1)
  pipe(g,"Star outline",a,b,.53,warm,M.Neon)
  if i%2==0 then pipe(g,"Star ray",a,cf*V(0,0,1.31),.22,brass) end
 end
 for i=0,23 do
  local a=i*pi/12
  local p=part(g,"Marquee",cf*F(7.27*math.cos(a),7.27*math.sin(a),1.17),.41,.41,.41,rgb(255,238,182),M.Neon)
  p.Shape=Enum.PartType.Ball
 end
 local lens=cyl(g,"Downlight",cf*F(0,-7.77,2)*A(0,0,pi/2),.64,1.33,warm,M.Neon)
 fixtureLight(lens,warm,18,1.75)
end

-- The two coaches are hollow even before settlers arrive. The open
-- doorway never seals around a player if the last family leaves town.
local function coach(wall,home,base,side)
 local c=if side==1 then green else rust
 local function shell(name,x,y,z,w,h,d,color,mat,solid)
  return part(wall,name,base*F(-side*x,y,z),w,h,d,color,mat,solid)
 end
 local function kit(name,x,y,z,w,h,d,color,mat)
  return part(home,name,base*F(-side*x,y,z),w,h,d,color,mat)
 end
 shell("Car floor",0,1.43,0,7.6,.48,24,c,M.WoodPlanks,true)
 shell("Car roof",0,9.29,0,8,.44,24.31,rail,M.Metal,true)
 shell("Car wall",-3.61,5.4,0,.34,7.66,24,c,nil,true)
 for _,s in {-1,1} do
  shell("Bulkhead",0,5.4,s*11.83,7.37,7.66,.38,c,nil,true)
  shell("Door jamb",3.66,5.38,s*3.13,.56,7.66,.45,steel,M.Metal,true)
  shell("Coach panel",3.61,3.18,s*7.61,.34,3.02,8.79,c,nil,true)
  shell("Coach panel",3.61,8.26,s*7.61,.34,1.66,8.79,c,nil,true)
  shell("Coach panel",3.61,6.04,s*4.55,.34,2.74,2.65,c,nil,true)
  shell("Coach panel",3.61,6.04,s*10.4,.34,2.74,3.12,c,nil,true)
  shell("Dusty glass",3.61,6.04,s*7.35,.13,2.74,2.98,green,M.Glass,true).Transparency=.51
  shell("Transom",3.71,6.61,s*7.35,.24,.14,3.16,steel,M.Metal)
  shell("Window post",3.71,6.04,s*7.35,.24,2.77,.14,steel,M.Metal)
  shell("Sill",3.75,4.64,s*7.35,.52,.17,3.21,ash,M.Wood)
  for _,z in {4,5,9,10,11} do shell("Beading",3.82,5.38,s*z,.16,7.45,.19,rail) end
  for _,z in {6,9} do
   cyl(wall,"Axle",base*F(0,1,s*z),7.24,.62,rail)
   for _,x in {-3.42,3.42} do cyl(wall,"Flange",base*F(x,.79,s*z),.48,1.63,tar,M.Metal) end
  end
  -- Beds sit on the rear wall. Keep a continuous aisle from end to end.
  kit("Footlocker",-1.86,2.17,s*7.21,2.62,1,7.08,ash,M.WoodPlanks)
  kit("Ticking",-1.86,2.92,s*7.21,2.56,.49,6.9,cream,M.Fabric)
  kit("Bedroll",-1.86,3.22,s*6.61,2.68,.16,5.71,if s==side then green else rust,M.Fabric)
  local pillow=kit("Linen",-1.86,3.31,s*10,2.27,.49,1.23,rgb(221,205,163),M.Fabric)
  local shape=Instance.new("SpecialMesh")
  shape.MeshType=Enum.MeshType.Sphere shape.Parent=pillow
  for i=0,1 do kit("Stripe",-1.86,3.315,s*(7.86+i*.43),2.6,.05,.21,ash,M.Fabric) end
  kit("Curtain",3.28,6,s*8.59,.19,3.44,.59,if side==1 then rust else cream,M.Fabric)
  kit("Rail",3.24,7.74,s*7.32,.19,.19,3.7,brass,M.Metal)
  -- Salvaged cedar lining covers the interior after occupation. The
  -- shell stays rusty outside. Each end has a different owner.
  kit("Cedar lining",-3.38,5.42,s*5.83,.11,7.49,11.66,rgb(152,120,82),M.WoodPlanks)
  kit("Headboard",0,5.42,s*11.56,6.74,7.49,.12,if side==1 then green else rgb(101,72,57),M.WoodPlanks)
  for i=0,2 do kit("Furring",-3.28,5.42,s*(2.73+i*3.87),.17,7.49,.16,rail,M.Wood) end
  kit("Chair rail",0,4.14,s*11.44,6.72,.16,.12,brass,M.Metal)
  kit("Ledge",-.5,4.42,s*11.12,5.61,.17,.64,ash,M.Wood)
  -- A sun-bleached postcard on a thumbtack above each pillow.
  local f=base*F(side*1.1,6.49,s*11.4)*A(0,if s>0 then pi else 0,s*.046)
  local function printLayer(name,x,y,z,w,h,col)
   part(home,name,f*F(x,y,z),w,h,.032,col,M.SmoothPlastic)
  end
  printLayer("Walnut frame",0,0,0,3.13,2.21,tar)
  printLayer("Mat",0,0,.03,2.94,2,cream)
  printLayer("Sky",0,0,.05,2.72,1.8,if side*s==1 then enamel else rgb(170,81,39))
  cyl(home,"Sun",f*F(.67*side*s,.19,.079)*A(0,pi/2,0),.04,.88,cream,M.SmoothPlastic)
  printLayer("Plain",0,-.57,.1,2.71,.65,rgb(173,96,42))
  for i=1,4 do
   local h=({.39,.64,.23,.15})[i]
   printLayer("Bluff",(i*.56-1.54)*s*side,-.5+h*.5,.13,.57,h,rust)
  end
  printLayer("Foreground",0,-.72,.17,2.71,.34,rail)
  if side*s==1 then
   local up=A(0,0,pi/2)
   cyl(home,"Tin cup",base*F(-side*1.29,4.83,s*11.04)*up,.63,.57,cream,M.Metal)
   cyl(home,"Rim",base*F(-side*1.29,5.16,s*11.04)*up,.06,.64,enamel,M.Metal)
   cyl(home,"Inside",base*F(-side*1.29,5.2,s*11.04)*up,.04,.48,tar,M.Metal)
   for i=1,3 do kit("Paperback",-.47-i*.21,4.94,s*11.11,.2,.92,.46,({green,rust,ash})[i],M.Fabric) end
  else
   kit("Suitcase",1.53,2.39,s*10.59,2.41,1.44,1.58,rgb(133,73,42),M.Leather)
   for _,x in {.81,2.29} do kit("Strap",x,2.4,s*10.59,.2,1.49,1.64,rail,M.Leather) end
   kit("Handle",1.53,3.23,s*10.59,.86,.23,.17,brass,M.Metal)
  end
  kit("Quilt",-1.86,3.39,s*4.64,2.72,.27,1.54,if s*side>0 then rgb(163,60,35) else enamel,M.Fabric)
  for i=-1,1 do kit("Band",-1.86,3.55,s*(4.64+i*.28),2.71,.04,.097,cream,M.Fabric) end
  kit("Support",4.09,5.42,s*4.14,.22,7.56,.26,brass,M.Metal)
 end
 for i=0,3 do
  local stair=kit("Porch",4.18+i*1.17,1.49-i*.34,0,1.22,.33,6.19,ash,M.WoodPlanks)
  stair.CanCollide=true
 end
 part(home,"Awning",base*F(-side*5.73,9.16,0)*A(0,0,side*.11),5,.27,8.61,orange)
 kit("Wall cupboard",-2.65,3.2,0,1.43,3.09,4.64,enamel,M.Metal)
 for i=1,3 do
  kit("Drawer",-1.91,1.24+i,0,.12,.89,4.43,green,M.Metal)
  kit("Handle",-1.82,1.24+i,0,.13,.16,1.32,brass,M.Metal)
 end
 local function lamp(x,y,z,range)
  local p=base*F(-side*x,y,z)*A(0,0,pi/2)
  cyl(home,"Base",p*F(-.72,0,0),.26,.91,rail,M.Metal)
  cyl(home,"Cap",p*F(.72,0,0),.26,1.06,rail,M.Metal)
  fixtureLight(cyl(home,"Lantern",p,1.21,.58,warm,M.Neon),warm,range,1.27)
  for i=0,3 do
   local v=p*A(i*pi/2,0,0)*F(0,.36,0)
   cyl(home,"Cage",v,1.37,.076,brass,M.Metal)
  end
  cyl(home,"Bail",p*F(.91,0,0),.22,.36,tar,M.Metal)
 end
 lamp(-2.39,5.63,.81,14)
 lamp(4.45,6.75,-3.48,12)
end

-- Center dock. Local +Z faces the pit. Wheel contact is at rail height.
function Yard.engine(train,live,boost,body)
 local along,up=A(0,-pi/2,0),A(0,0,pi/2)
 local black,oxide,paint,ivory,glass=rgb(39,39,38),rgb(104,54,32),rgb(227,113,39),rgb(221,205,167),rgb(46,69,72)
 local function block(n,x,y,z,w,h,d,c,rot,solid,mat)
  return part(train,n,body*F(x,y,z)*(rot or F()),w,h,d,c,mat or (if c==oxide or c==rust then M.CorrodedMetal else M.Metal),solid)
 end
 local function drum(n,x,y,z,len,dia,c,rot,mat)
  return cyl(train,n,body*F(x,y,z)*(rot or F()),len,dia,c,mat or (if c==oxide or c==rust then M.CorrodedMetal else M.Metal))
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
  vapor.Name="Smoke" vapor.Color=ivory vapor.Opacity=.065 vapor.Size=2 vapor.RiseVelocity=5 vapor.Enabled=false vapor.Parent=port
 end
 block("Cab",0,16,17,13.4,9.1,15.8,black,nil,true)
 block("Cab apron",0,14.2,23,13.6,4.9,6.5,paint)
 block("Brow",0,21,17,14.3,1.1,17.3,rail)
 block("Crown",0,21.59,16.4,11.8,.62,15.8,ash)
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
  part(train,"Plow",cf,9.41,6.59,.68,rail,M.Metal,true)
  for j=-1,1 do
   local f=cf*F(j*3.55,0,.46)
   part(train,"Guard",f,.91,6.72,.44,ivory,M.Metal)
   part(train,"Iron edge",f*F(0,-.11,.246),.52,5.98,.12,steel,M.Metal)
   for _,y in {-2.56,2.56} do cyl(train,"Button",f*F(0,y,.38)*along,.16,.23,brass,M.Metal) end
  end
  block("Bracket",s*1.05,8.4,37.19,.49,.59,4.05,steel)
  for i=0,2 do
   block("Badge wing",s*(2.81-i*.31),9.05-i*.38,39.38,3.61-i*.61,.2,.22,ivory)
  end
  for _,y in {-3.16,3.19} do part(train,"Wear bar",cf*F(0,y,.59),9.44,.52,.58,ivory,M.Metal) end
 end
  -- Rounded shoulders and a sun-faded stripe carry across the nose. The
 -- orange side cowl projects past the cab before the housings step down.
 for _,s in {-1,1} do
  drum("Shoulder",6.57*s,14.21,25.39,4.86,2.23,paint,up)
  drum("Shoulder trim",6.57*s,16.52,25.39,.23,2.29,ivory,up)
  block("Waist",3.46*s,16.52,26.37,6.44,.23,.27,ivory)
  block("Wrap",7.21*s,14.22,21.85,.86,4.67,7.41,paint)
  block("Inspection door",7.71*s,14.27,22.1,.18,3.72,5.68,oxide)
  block("Inset",7.85*s,14.2,22.11,.16,3.26,5.27,paint)
  for j=-1,1 do
   block("Door vent",7.98*s,14.16+j*.71,22.15,.24,.33,3.55,rail,A(0,0,s*.38))
  end
  drum("Rounded roof edge",6.62*s,20.89,17,16.6,1.37,steel,along)
  drum("Cab post",6.31*s,18.77,24.95,4.31,1.34,black,up)
  for j=0,1 do
   block("Windshield seal",3.02*s,16.88+3.39*j,25.22,5.39,.21,.34,ash)
  end
  block("Wiper",3.41*s,18.48,25.51,.12,3.65,.12,steel,A(-.09,0,s*.83))
  block("Pinstripe",8.26*s,11.52,-5.9,.24,.27,63.82,ivory)
  drum("Sill end",8.02*s,10.01,25.92,4,1.25,paint,up)
  block("Side step",8.18*s,8.04,30.16,.68,3.06,8.96,paint,A(.02,0,0))
  for j=0,3 do
   block("Fluting",8.58*s,7.21+j*.56,29.93,.14,.21,6.21,oxide,A(.02,0,0))
  end
  block("Strip",4.41*s,8.91,34.98,7.98,1.04,.86,paint)
  block("Bumper",4.53*s,7.81,35.19,8.68,.59,.94,rail)
  for k=0,3 do drum("Bolt",s*(1.55+k*1.73),8.92,35.44,.24,.29,ash,along) end
  for j=0,2 do
   block("Tread",4.19*s,10.26+j*.49,31.65-j*.75,6.44,.28,1.02,steel,nil,false,M.DiamondPlate)
  end
  for k=0,5 do
   drum("Rivet",s*(2.7+(.7*k)),15.59,26.36,.19,.22,ash,along)
   drum("Bolt",s*7.85,12.3+k*.63,24.33,.29,.2,steel)
  end
 end
 drum("Nose badge",0,8.93,39.48,.55,2.92,brass,along)
 drum("Nose roundel",0,8.93,39.83,.23,2.54,enamel,along)
 local number=block("Number",0,8.93,39.99,1.44,1.95,.08,enamel)
 label(number,"6",ivory)
 block("Deck chase",0,10.83,29.46,2.28,2.18,6.58,rail)
 block("Center mullion",0,18.53,25.21,.44,3.34,.64,steel,A(-.09,0,0))
 drum("Visor",0,20.87,25.42,13.37,1.25,steel)
 for j=0,9 do
  local a=j*pi/5
  drum("Bezel dog",1.68*math.cos(a),14.28+1.68*math.sin(a),27.04,.25,.24,ivory,along)
 end
 drum("Lamp face",0,14.28,27.58,.07,2.12,rgb(128,151,140),along,M.Glass)
 for _,a in {{1.3,3.82,steel},{1.66,3.24,tar},{1.93,2.54,glass}} do
  drum("Lamp housing",0,14.28,25.31+a[1],.72,a[2],a[3],along)
 end
 local lens=cyl(live,"Pilot lamp",body*F(0,14.28,27.66)*along,.23,2.24,cream,M.Neon)
 local lamp=Instance.new("PointLight") lamp.Brightness=.84 lamp.Range=25 lamp.Color=cream lamp.Enabled=false lamp.Parent=lens
end
-- Main and sidings use analytic center lines. Offset each rail along
-- the normal at BOTH ends, so adjacent chords share their actual endpoints.
-- Origin follows the running surface, local -Z runs down the track.
-- The foot sits on the tie or bridge deck. All three layers are cosmetic.
function Yard.railSection(parent,top,length,color,headName,height)
 local h=height or .25
 part(parent,"Rail foot",top*F(0,-h+.025,0),.52,.05,length,rgb(83,54,38))
 part(parent,"Rail web",top*F(0,-h*.5-.0125,0),.108,h-.125,length,rust)
 part(parent,headName or "Rail",top*F(0,-.0375,0),.262,.075,length,color,M.Metal)
end
function Yard.tracks(root,trackPlan)
 local yard=folder(root,"Freight ladder")
 local gauge=trackPlan.halfGauge
 local function road(name,sample,segments,length,branch)
  local g=folder(yard,name)
  local function frame(u)
   local x,z,dx,dz=sample(u)
   -- Drop from the bridge to the yard. Match the running surface
   -- rather than the centers of the two different rail sections.
   local rise=if name=="Apron" then .284*(1-u) else 0
   return F(V(x,rise,z),V(x+dx,rise,z+dz))
  end
  for i=1,segments do
   local a,b=frame((i-1)/segments),frame(i/segments)
   local p,q=a.Position,b.Position
   if not branch or i>4 then
    local stone=if i%2==0 then rgb(103,87,70) else rgb(109,93,71)
    part(g,"Ballast",F((p+q)*.5,q)*F(0,.026,0),15.5,.144,(p-q).Magnitude+(if segments>1 then .57 else 0),stone,M.Pebble)
   end
   for _,side in {-1,1} do
    local off=F(gauge*side,.395,0)
    local v,w=(a*off).Position,(b*off).Position
    Yard.railSection(g,F((v+w)*.5,w),(w-v).Magnitude+.021,steel)
   end
  end
  local ties=math.ceil(length/2.8)
  for k=0,ties-1 do
   local u=(k+.5)/ties
   if branch and u<.46 then continue end
   local cf=frame(u)
   part(g,"Tie",cf*F(0,.074,0),14.6,.142,.79,if k%4==0 then rust else rail,M.Wood)
   if k%3==1 and segments>1 then
    for _,side in {-1,1} do part(g,"Chair",cf*F(side*gauge,.152,0),.86,.055,.47,tar,M.Metal) end
   end
  end
 end
 local function lever(x,z,side)
  local cf=F(x,0,z)
  part(yard,"Switch plate",cf*F(0,.21,side*8.19),1.38,.25,3.42,rail,M.Metal)
  part(yard,"Throw bar",cf*F(0,.28,side*4.36),.18,.14,9.2,rust)
  part(yard,"Switch stand",cf*F(0,1.51,side*9.13),.25,2.97,.25,steel)
  part(yard,"Blade marker",cf*F(0,2.58,side*9.13)*A(0,.56,0),1.61,.74,.16,orange,M.Metal)
 end
 trackPlan.each(road,lever)
 for _,v in trackPlan.buffers do
  local f=F(v[1],0,v[2])*A(0,-v[3],0)
  part(yard,"Buffer beam",f*F(0,1.94,0),.78,.98,gauge*2+1.53,rust)
  for _,side in {-1,1} do part(yard,"Stop",f*F(-.71,1.17,gauge*side)*A(0,0,-.69),.46,2.68,.44,rail) end
 end
end

-- The station's vulnerable end is beside the bridge, where the cable
-- from the locomotive meets the yard. Leave the full track throat open.
local function switchboard(root,site)
 local box=folder(root,"Switchboard")
 local base=F(site.x,0,site.z)
 local function block(n,x,y,z,w,h,d,c,mat,solid)
  return part(box,n,base*F(x,y,z),w,h,d,c,mat,solid)
 end
 local function dial(n,x,y,z,length,diameter,c,mat)
  return cyl(box,n,base*F(x,y,z)*A(0,-pi/2,0),length,diameter,c,mat)
 end
 local flat=A(0,0,pi/2)
 block("Pad",0,.32,0,site.w,.7,site.d,spall,M.Concrete,true)
 block("Sill",0,.85,0,4.42,.56,2.68,rail,M.DiamondPlate,true)
 block("Case",0,3.01,0,4.13,3.94,2.36,green,M.Metal,true)
 block("Drip edge",0,5.02,0,4.48,.18,2.8,tar,M.Metal)
 block("Hood",0,5.16,0,4.56,.15,2.87,orange)
 block("Enamel door",-.66,3,1.21,2.58,3.64,.17,rgb(159,77,37),M.Metal)
 block("Latch",.42,2.26,1.4,.11,.63,.22,steel,M.Metal)
 for _,y in {1.53,4.44} do block("Hinge",-1.93,y,1.3,.16,.48,.14,tar,M.Metal) end
 for i=1,6 do
  for _,side in {-1,1} do
   block("Cooling fin",side*2.17,2.83,-1.16+i*.33,.26,3.07,.114,rail,M.Metal)
  end
  block("Louvre",1.35,1.35+i*.19,1.23,.96,.1,.19,tar,M.Metal)
 end
 for _,x in {-1.45,0,1.45} do
  cyl(box,"Bushing",base*F(x,5.97,-.2)*flat,1.62,.31,rail,M.Metal)
  for i=0,3 do
   cyl(box,"Porcelain",base*F(x,5.46+.28*i,-.2)*flat,.2,.63-.04*i,cream,M.SmoothPlastic)
  end
  cyl(box,"Collar",base*F(x,6.71,-.2)*flat,.23,.44,rust)
 end
 block("Bus",0,6.86,-.2,3.19,.14,.27,steel,M.Metal)
 local line=base*V(-1.45,6.86,-.2)
 local cap=root.Turntable.Feeder.CFrame.Position
 part(box,"Service cable",F((cap+line)*.5,line),.17,.17,(line-cap).Magnitude,tar,M.Metal)
 dial("Rim",-.69,3.56,1.34,.19,2.19,tar,M.Metal)
 dial("Bezel",-.69,3.56,1.45,.11,2.01,steel,M.Metal)
 dial("Scale",-.69,3.56,1.52,.07,1.84,cream,M.SmoothPlastic)
 for i=0,12 do
  local origin=base*F(-.69,3.56,1.565)*A(0,0,math.rad(111-i*18.5))
  part(box,"Graduation",origin*F(0,.76,0),.066,if i%3==0 then .24 else .12,.034,if i<6 then brick else tar,M.Metal)
 end
 part(box,"Hand",base*F(-.69,3.56,1.61)*A(0,0,math.rad(-111))*F(0,.285,0),.068,.88,.066,brick,M.Metal)
 dial("Spindle",-.69,3.56,1.66,.09,.22,tar,M.Metal)
 local badge=block("Number",-.73,1.83,1.33,1.78,.69,.1,tar,M.Metal)
 label(badge,"No. 6",cream)
 badge.Enamel.CanvasSize=Vector2.new(172,67)
 for _,x in {-.99,.99} do
  for _,y in {1.33,4.66} do dial("Stud",-.66+x,y,1.34,.06,.105,steel,M.Metal) end
 end
 dial("Pilot rim",1.36,4.12,1.23,.23,.89,tar,M.Metal)
 dial("Lens",1.36,4.12,1.38,.17,.66,rail,M.Glass)
 block("Hood lip",1.36,4.63,1.49,1.02,.1,.61,rail,M.Metal)
 local plate=block("Reading",1.36,3.22,1.23,1.07,.44,.12,tar,M.Metal)
 label(plate,"100%",cream)
 plate.Enamel.CanvasSize=Vector2.new(144,59)
 local vent=Instance.new("Smoke")
 vent.Name="Fault"
 vent.RiseVelocity=4 vent.Size=4 vent.Opacity=.26 vent.Color=rgb(62,52,42)
 vent.Enabled=false vent.Parent=box.Hood
end
function Yard.condition(m,t)
 local box=m.Switchboard
 local fraction=math.clamp(t.core/t.maxCore,0,1)
 local low=fraction<.5
 box.Hand.CFrame=box.Case.CFrame*F(-.69,.55,1.61)*A(0,0,math.rad(111-222*fraction))*F(0,.285,0)
 box.Reading.Enamel.Sign.Text=tostring(math.floor(100*fraction)).."%"
 local live=(t.reactorTier or 0)>0
 box.Lens.Material=if live then M.Neon else M.Glass
 box.Lens.Color=if not live then rail elseif low then rgb(255,74,37) else rgb(115,217,161)
 box.Hood.Fault.Enabled=low
end
function Yard.build(root,layout,preview,feeder,trackPlan)
 local m=Instance.new("Model") m.Name="Roundhouse" m.Parent=root
 local hub=folder(m,"Turntable")
 local bay=folder(m,"Engine shed")
 local train=folder(m,"No. 6")
 local patch=folder(m,"Patch")
 local leaks=folder(m,"Leaks")
 local pilot=folder(m,"Pilot")
 local live=folder(m,"Live")
 local overdrive=folder(m,"Overdrive")
 local beacon=folder(m,"Beacon")
 local wall=folder(m,"Dead rolling stock")
 local home=folder(m,"Homes")
 local function radial(deg,r)
  return F(0,0,-44)*A(0,math.rad(deg),0)*F(0,0,-r)
 end
 Yard.tracks(m,trackPlan)
 local flat=A(0,0,pi/2)
 local pitZ=-44
 local function spoke(i,r) return radial(-20*i,r) end
 local function iron(g,n,p,q,w,c)
  local length=(p-q).Magnitude
  return part(g,n,F((p+q)*.5,q),w,w,length,c,M.Metal)
 end
 -- The 90-stud pit carries the full 81-stud engine on a frozen bridge.
 -- Terrain supplies water in Play. The editor preview has a dark waterline.
 if preview then
  local pool=cyl(hub,"Standing water",F(0,.13,pitZ)*flat,.16,90,rgb(72,79,54),M.Glass)
  pool.Reflectance=.09
 end
 cyl(hub,"Silt bed",F(0,-2.97,pitZ)*flat,.7,89,rail,M.Mud,true)
 for i=0,7 do
  local cf=radial(22.5+45*i,41.3)
  part(hub,"Access ramp",cf*F(0,-1.37,0)*A(.47,0,0),5.5,.44,8.6,rail,M.DiamondPlate,true)
  for j=-2,2 do
   part(hub,"Cleat",cf*F(0,-1.37,0)*A(.47,0,0)*F(0,.26,j*1.45),5.37,.15,.29,steel,M.Metal)
  end
 end
 for i=0,79 do
  local cf=radial(i*4.5,45)
  part(hub,"Retaining wall",cf*F(0,-2.19,0),3.62,5.12,1.83,if i%9==0 then rail else ash,M.Concrete,true)
  part(hub,"Rim rail",cf*F(0,.47,0),3.58,.19,.28,steel,M.Metal)
  if i%2==0 then
   part(hub,"Clamp",cf*F(0,.51,0),.33,.21,1.12,rust)
   part(hub,"Tide stain",cf*F(0,-.89,.93),3.41,1.66,.13,rgb(66,66,42),M.Slate)
  end
 end
 for _,s in {-1,1} do
  part(hub,"Plate girder",F(s*6.53,-1.18,pitZ),.61,3.36,87.2,rail,M.Metal,true)
  for i=-7,7 do
   local z=pitZ+i*5.63
   part(hub,"Stiffener",F(s*6.89,-1.16,z),.4,3.06,.36,rust)
   part(hub,"Stanchion",F(s*7.76,1.82,z),.18,2.74,.18,rust)
   for n=0,1 do part(hub,"Worn caution",F(s*7.35,.49,z+n*2.69)*A(0,.38,0),.73,.04,1.41,cream,M.Metal) end
  end
  for _,y in {1.88,3.18} do part(hub,"Handrail",F(s*7.76,y,pitZ),.18,.16,79,orange,M.Metal) end
  local x=s*trackPlan.halfGauge
  Yard.railSection(hub,F(x,.679,pitZ),90,rgb(153,146,127),"Rail",.215)

 end
 cyl(hub,"Pivot",F(0,-1.56,pitZ)*flat,3.47,14.23,rail,M.Concrete,true)
 part(hub,"Seized bridge",F(0,.124,pitZ),15.94,.68,90,rail,M.DiamondPlate,true)
 -- Blown-in driftwood, an abandoned drive housing and half submerged rims.
 for j,a in {-139,-108,-98,-92,-51,42,69,73,116} do
  local cf=radial(a,39-(j*17)%12)
  part(hub,"Drift",cf*F(0,if preview then .28 else -1.02,0)*A(.14,.63*j,.09),2.3+j%5,.22,.67,ash,M.Wood)
  if j%3==0 then
   cyl(hub,"Drowned rim",cf*F(.34,if preview then .18 else -1.59,3.7)*A(.14,.42,j*.32),.56,3.32,rust)
  end
  for i=1,4 do
   local p=part(hub,"Reed",radial(a+i*.73,42.4-i*.24)*F(0,0,0)*A(.15*i,.46*j,.28*i-.52),.11,1.8+i*.29,.09,if i%2==0 then ash else green,M.Grass)
   p.CastShadow=false
  end
 end
 local drive=F(-8.68,1.61,pitZ+24)
 part(hub,"Motor box",drive,2.47,3.8,5.24,green,nil,true)
 part(hub,"Motor lid",drive*F(0,2,0),2.73,.31,5.52,ash,M.Metal)
 for j=-2,2 do part(hub,"Inset",drive*F(1.27,.22+j*.39,0),.16,.21,3.81,tar) end
 -- Nine twenty-degree radial stalls. Each floor slice is a rectangle plus
 -- two triangular wings. Its vertices meet the adjacent slice exactly.
 local inside,outside=59,151
 local tangent=math.tan(pi/18)
 local function wedge(g,n,cf,w,h,d,c,mat,solid)
  local p=Instance.new("WedgePart")
  p.Size=V(w,h,d) p.CFrame=cf p.Name=n p.Color=c p.Material=mat p.Anchored=true
  p.CanCollide=solid p.CanQuery=solid p.CanTouch=false p.Parent=g
  return p
 end
 local function slice(g,n,i,r1,r2,y,h,c,mat,hidden)
  local span,extra=r1*tangent,(r2-r1)*tangent
  local origin=spoke(i,(r1+r2)/2)*F(0,y,0)
  local center=part(g,n,origin,span*2,h,r2-r1,c,mat,not hidden)
  if hidden then center.Transparency=1 end
  for _,s in {-1,1} do
   local side=origin*F((span+extra/2)*s,0,0)*A(0,pi,0)*A(0,0,s*pi/2)
   local wing=wedge(g,n,side,h,extra,r2-r1,c,mat,not hidden)
   if hidden then wing.Transparency=1 end
  end
 end
 m:SetAttribute("FloorArea",9*tangent*(outside^2-inside^2))
 m:SetAttribute("PitDiameter",90)
 for i=-4,4 do
  local height=if i==0 then 29 elseif math.abs(i)==1 then 23 elseif math.abs(i)==4 then 17 else 19
  local function at(x,y,r) return spoke(i,r)*F(x,y,0) end
  local gauge=trackPlan.halfGauge
  slice(bay,"Shop floor",i,inside,outside,.08,.47,ash,M.Concrete,false)
  for r=47,149,3.56 do
   part(bay,"Tie",at(0,.39,r),gauge*2+2.28,.155,.64,rail,M.Wood)
  end
  for _,s in {-1,1} do
   Yard.railSection(bay,at(s*gauge,.679,97.5),105,steel,"Rail head",.209)

  end
  for k=0,4 do
   local r=inside+23*k
   local half=tangent*r
   for _,s in {-1,1} do
    local edge=half*s
    if s==1 and i~=4 then continue end
    local h=if i>0 then (if i==1 then 29 elseif i==2 then 23 else 19) else height
    local anchor=at(edge,0,r)*A(0,-s*pi/18,0)
    local width=if k==0 then 3.52 elseif k==4 then 3.01 else 2.54
    local depth=width+.63
    part(bay,"Pier",anchor*F(0,h*.5,0),width,h,depth,if (i+k)%3==0 then spall else cement,M.Concrete,true)
    part(bay,"Plinth",anchor*F(0,1.93,0),width+.49,3.47,depth+.44,grout,M.Concrete,true)
    part(bay,"Capstone",anchor*F(0,3.87,0),width+.76,.47,depth+.69,ash,M.Concrete)
    part(bay,"Capital",anchor*F(0,h-1.81,0),width+.98,3.38,depth+1.07,spall,M.Concrete)
    if k==0 then
     for y=6,h-4,4.2 do
      part(bay,"Formwork joint",anchor*F(0,y,depth/2),width-.03,.068,.06,grout,M.Concrete)
     end
     for _,q in {-1,1} do
      part(bay,"Pilaster",anchor*F(q*(width/2-.24),h/2,depth/2),.49,h-.6,.43,cement,M.Concrete)
     end
     part(bay,"Cornice",anchor*F(0,h-.22,0),width+1.56,1.01,depth+1.46,cement,M.Concrete)
     part(bay,"Scuff plate",anchor*F(0,2.26,depth/2+.24),width-.47,1.88,.18,tar,M.Metal)
     for q=-1,1 do
      part(bay,"Worn stripe",anchor*F(q*.82,2.26,depth/2+.35)*A(0,0,-.44),.42,1.76,.07,orange,M.Metal)
     end
    end
    if k<4 then
     part(bay,"Tie beam",anchor*F(0,h-.33,-11.67),1.86,2.26,23.47,spall,M.Concrete)
     if i==-4 or (i==4 and s==1) then
      if k~=1 and k~=3 then part(bay,"End walls",anchor*F(0,5.05,-11.67),1.63,9.61,23.6,cement,M.Concrete,true) end
      part(bay,"Grimy panes",anchor*F(0,12.95,-11.67),.24,5.9,23.47,green,M.Glass).Transparency=.54
     end
    end
   end
   -- Open lattice trusses span the wider rear of each wedge.
   part(bay,"Bottom chord",at(0,height-1.21,r),half*2,.4,.42,rail)
   for _,s in {-1,1} do
    iron(bay,"Rafter",at(0,height+1.2,r).Position,at(s*half,height-.29,r).Position,.36,rust)
    for j=0,2 do
     local function point(n) return at(s*half*n/3,height+(if n%2==0 then 1.03-n*.47 else -1.21),r).Position end
     iron(bay,"Diagonal",point(j),point(j+1),.19,rail)
    end
   end
   if k==4 then break end
   for j=0,1 do
    local start=r+j*11.5
    local gap=(i*7+k*3+j*5)%9<2
    slice(if gap then patch else bay,"Tin",i,start,start+11.5,height+1.36,.26,if gap then green elseif (i+k+j)%3==0 then rust else rail,M.CorrodedMetal,gap)
    if gap then
     local cf=at(-half*.58,height-.22,start+.73)
     part(leaks,"Torn sheeting",cf*A(-1.13,0,.17),3.13,.17,4.1,rust)
     for rib=-1,1 do part(leaks,"Rib",cf*A(-1.13,0,.17)*F(rib*.94,-.12,0),.14,.16,4.1,rail) end
     for rib=-2,2 do part(patch,"Crimp",at(rib*half*.38,height+1.53,start+5.75),.15,.12,11.54,steel,M.Metal) end
    else
     for q=-1,1 do part(bay,"Seam",at(q*half*.66,height+1.52,start+5.75),.18,.16,11.46,steel,M.Metal) end
    end
   end
   local rise=if i==0 then 6 elseif math.abs(i)==1 then 4 elseif math.abs(i)==3 then 2 else 0
   if rise>0 then
    for _,s in {-1,1} do
     if i*s<0 then continue end
     local cf=at((r+11.5)*tangent*s,height+1-rise/2,r+11.5)*A(0,-s*pi/18,0)
     part(bay,"Clerestory",cf,.26,rise+.32,23.36,green,M.Glass).Transparency=.62
     for j=-1,1 do part(bay,"Mullion",cf*F(0,0,j*5.77),.31,rise+.72,.24,rail) end
    end
   end
  end
  local half=outside*tangent
  for _,s in {-1,1} do
   local opening=if i==0 or i==-4 then 0 else 7.6
   part(bay,"Rear wall",at((opening+half)*.5*s,6.23,outside),half-opening,12,1.72,spall,M.Concrete,true)
   part(bay,"Windows",at(s*half*.5,(height+13)/2,outside),half,height-11,.31,green,M.Glass).Transparency=.57
   for j=1,4 do part(bay,"Mullion",at(s*half*j/4,(height+13)/2,outside),.39,height-10,.73,rail) end
  end
  local span=inside*tangent*2
  part(bay,"Portal lintel",at(0,height-.76,inside),span,4.92,3.21,cement,M.Concrete,true)
  part(bay,"Parapet",at(0,height+1.66,inside),span+.56,.5,3.78,spall,M.Concrete)
  part(bay,"Drip edge",at(0,height-3.22,inside),span,.49,3.62,grout,M.Concrete)
  for _,s in {-1,1} do
   local cf=at(s*(span/2-2.47),height-4.27,inside)
   part(bay,"Haunch",cf*A(0,0,-s*.69),5.31,1.45,2.81,spall,M.Concrete)
   part(bay,"Door shoe",at(s*(span/2-2.13),(height-3.2)/2,inside-.25),.41,height-3.32,.47,rust)
  end
  local fascia=part(bay,if i==0 then "Dispatch" else "Stall",at(0,height-.79,inside-1.87),if i==0 then 16.28 else 7.25,if i==0 then 2.67 else 2.72,.56,if i==0 then green else rust,M.Metal)
  label(fascia,if i==0 then "THE ROUNDHOUSE" else string.format("0%d",5-i),cream)
  for _,s in {-1,1} do
   part(bay,"Coping",fascia.CFrame*F(0,s*fascia.Size.Y*.5,.42),fascia.Size.X+.55,.24,.38,ash,M.Concrete)
  end
  for k=0,1 do
   local x=if i==0 then 12*(2*k-1) else 0
   local y=if i==0 then 20 else 12
   local r=inside+22+k*42
   part(bay,"Pendant",at(x,(height+y)/2,r),.17,height-y,.15,rail)
   part(bay,"Shade",at(x,y+.17,r),4.75,.51,1.22,rail)
   local bulb=part(pilot,"Work light",at(x,y-.18,r),4.23,.23,.91,rgb(255,204,135),M.Neon)
   local lamp=Instance.new("PointLight") lamp.Range=if i==0 then 33 else 24 lamp.Brightness=1.79 lamp.Color=bulb.Color lamp.Enabled=false lamp.Parent=bulb
  end
 end
 m.PrimaryPart=part(m,"Lintel",F(0,26.35,-103),20.7,.41,.65,rail)
 -- The first missing sheets sit above the approach, the future bunks
 -- and the repair shop. Anchor each leak beneath its opening.
 for _,x in {-4.13,4.31} do rainDamage(leaks,F(x,0,-106.05),.32) end
 rainDamage(leaks,spoke(1,85)*F(7,0,0),.62)
 rainDamage(leaks,spoke(-1,98)*F(-6.34,0,0),.62)
 repairBench(m,bay,pilot,patch)
 local body=F(0,.673,-151)
 Yard.engine(train,live,overdrive,body)
 local along=A(0,-pi/2,0)
 local plug=F(8.21,3.69,-107.21)
 part(train,"Governor",plug,3.95,4.32,2.55,green,M.Metal,true)
 part(train,"Plinth",plug*F(0,-2.53,0),4.5,1.66,3.2,rail,M.DiamondPlate,true)
 cyl(train,"Flange",plug*F(0,0,1.33)*along,.36,3.44,cream,M.Metal)
 cyl(train,"Vacant slot",plug*F(0,0,1.63)*along,.32,2.74,tar,M.Metal)
 cyl(live,"Installed",plug*F(0,0,1.89)*along,.34,2.4,steel,M.Metal)
 cyl(live,"Gauge",plug*F(0,0,2.1)*along,.21,1.85,rgb(125,226,189),M.Neon)
 part(live,"Needle",plug*F(.23,.29,2.23)*A(0,0,-.63),.15,1.03,.1,tar,M.Metal)
 for _,h in {2.94,4.4} do cyl(train,"Coupling",F(8.3,h,-110.34),2.35,.66,rust) end
 pressureWorks(bay,live,overdrive)
 crownLights(beacon)
 -- The fixed feeder runs at the edge of the dock to a pole on the bridge.
 local pole=part(hub,"Feeder",F(7.78,10.14,8),1.67,.44,1,steel,M.Metal)
 part(hub,"Pole",F(7.78,5.16,8),.44,9.82,.38,rail)
 switchboard(m,feeder)
 local points={V(7,16,-134),V(10,18,-132),V(10,18,-103),V(8,14,-84),V(8,13,-44),V(8,11,-4),pole.CFrame.Position}
 for i=1,#points-1 do
  local a,b=points[i],points[i+1]
  local mid=(a+b)/2-V(0,.87,0)
  iron(hub,"Feeder cable",a,mid,.16,tar) iron(hub,"Feeder cable",mid,b,.16,tar)
  if i<3 then part(hub,"Strut",F(b+V(0,5.9,0)),.35,11.8,.29,steel)
  elseif i<#points-1 then part(hub,"Post",F(b.X,b.Y/2,b.Z),.22,b.Y,.31,rail) end
 end
 -- Repair shop west, crew berths east. Leave two side tracks open through the shop.
 for _,s in {-1,1} do
  for _,r in {72,96,120,141} do
   part(bay,"Service apron",spoke(s,r)*F(s*7,.47,0),9,.29,22,rail,M.DiamondPlate,true)
   for _,edge in {-1,1} do part(bay,"Paint stripe",spoke(s,r)*F(s*7+edge*4.24,.64,0),.27,.06,21,orange,M.Metal) end
  end
  local holder=spoke(s,71)*F(-s*6,0,0)
  for i=0,3 do
   local cf=holder*F(0,0,-i*2)
   cyl(bay,"Parts drum",cf*F(0,1.97,0)*flat,3.28,2,if i%2==0 then rust else green)
   for _,h in {1.11,2.82} do cyl(bay,"Hoop",cf*F(0,h,0)*flat,.19,2.11,steel) end
  end
 end
 for i=0,2 do
  local bench=spoke(-1,69+i*12)*F(-7,0,0)
  part(bay,"Bench",bench*F(0,2.24,0),4,3.33,9,green,M.Metal,true)
  part(bay,"Butcher block",bench*F(0,3.98,0),4.33,.37,9.31,ash,M.WoodPlanks)
  for j=0,2 do
   part(bay,"Drawer",bench*F(2.06,1.29+1.03*j,0),.21,.89,8.33,if j==0 then rust else rail)
   part(bay,"Pull",bench*F(2.27,1.41+1.03*j,0),.21,.16,1.66,steel,M.Metal)
   cyl(bay,"Spare",bench*F(.63,4.32,-2+j*1.57)*flat,.43,1.52,steel)
  end
  local roller=spoke(-2,83+11*i)*F(0,4.32,0)
  cyl(bay,"Wheel set",roller,12,.86,steel)
  for _,side in {-1,1} do
   cyl(bay,"Tread",roller*F(5.2*side,0,0),1.25,8,tar,nil,true)
   cyl(bay,"Casting",roller*F(5.89*side,0,0),.29,6.46,rust)
   cyl(bay,"Spindle",roller*F(6.21*side,0,0),.53,1.78,rail)
   for j=0,7 do
    local radialFace=roller*A(j*pi/4,0,0)
    part(bay,"Wheel rib",radialFace*F(6.07*side,1.94,0),.17,2.28,.23,rail,M.Metal)
    cyl(bay,"Stud",radialFace*F(6.21*side,1.22,0),.18,.28,steel,M.Metal)
   end
   for _,stop in {-1,1} do
    local foot=roller*F(5.2*side,-3.53,2.27*stop)
    part(bay,"Chock",foot,2.19,.97,1.07,ash,M.Wood)
    part(bay,"Chock band",foot*F(0,.49,0),.29,.08,1.08,rust)
   end
  end
 end
 -- The bridge crane hangs from two runways on the concrete bents.
 -- Corbels lengthen as the radial aisle widens toward the rear.
 for _,s in {-1,1} do
  local beam=spoke(-1,93.5)*F(11.9*s,17.86,0)
  part(bay,"Runway",beam,.32,1.27,27,rail,M.Metal)
  for _,h in {-.64,.64} do part(bay,"Flange",beam*F(0,h,0),1.24,.16,27,rust) end
  for _,r in {82,105} do
   local edge=r*tangent
   local frame=spoke(-1,r)
   local length=edge-10.98
   part(bay,"Corbel",frame*F((edge-length*.5)*s,16.51,0),length,1.29,2.21,spall,M.Concrete)
   iron(bay,"Knee",frame*V(edge*s,12.7,0),frame*V(11.92*s,16.26,0),.65,grout)
  end
  local saddle=spoke(-1,87)*F(11.9*s,17.21,0)
  part(bay,"Carrier",saddle,1.81,.41,3.6,rail,M.Metal)
  for _,j in {-1,1} do cyl(bay,"Roller",saddle*F(0,.4,1.07*j),1.03,.77,tar,M.Metal) end
 end
 local hoist=spoke(-1,87)*F(0,16.3,0)
 part(bay,"Gantry",hoist,29,1.77,3.41,orange)
 for j=-6,6 do part(bay,"Gantry stripe",hoist*F(j*2,0,1.72)*A(0,0,.58),.71,2.02,.11,tar) end
 part(bay,"Trolley",hoist*F(1.38,-1.51,0),4.19,1.44,3.62,rail)
 for _,s in {-1,1} do part(bay,"Chain",hoist*F(1.38+s*.51,-4.36,0),.14,5.25,.11,steel) end
 cyl(bay,"Block",hoist*F(1.38,-7,0)*along,1.34,2.26,orange)
 -- Number the stalls from the east. The far west end of the fan is
 -- physically sealed from day one. The sign never changes with the story.
 local nine=folder(m,"Shed_09")
 local vault=spoke(-4,124)
 local tanker=folder(nine,"Covered stock")
 local steelBlue=rgb(71,86,86)
 local khaki=rgb(96,90,60)
 local darkIron=rgb(53,44,39)
 cyl(tanker,"Body",vault*F(0,6.87,0)*along,30,9.3,rail,nil,true)
 for i=-2,2 do cyl(tanker,"Band",vault*F(0,6.87,i*7.21)*along,.57,9.66,rust) end
 part(tanker,"Bed",vault*F(0,2.17,0),8.6,.43,33,darkIron)
 for _,side in {-1,1} do
  cyl(tanker,"Cap",vault*F(0,6.87,side*15.32)*along,.73,8.53,steelBlue)
  part(tanker,"Sill",vault*F(side*3.98,1.91,0),.36,.61,33.1,rail)
  for _,endAt in {-10.8,10.8} do
   for _,offset in {-1.41,1.41} do
    cyl(tanker,"Wheel",vault*F(2.2*side,1.66,endAt+offset),.42,2.07,darkIron)
   end
  end
  part(nine,"Shutter",vault*F(side*11.3,6.38,0),.66,12.44,39,rail,nil,true)
  part(nine,"End wall",vault*F(0,6.38,side*19.5),23.15,12.44,.7,rust,nil,true)
  part(nine,"Jamb",vault*F(side*10.93,6.55,20.05),.74,12.95,.86,darkIron)
  for i=-6,6 do
   part(nine,"Cladding",vault*F(side*11.69,6.61,i*3),.28,12.21,.24,if i%3==0 then rust else steelBlue)
  end
 end
 part(nine,"Roof",vault*F(0,12.67,0),23.31,.5,40,tar,nil,true)
 part(nine,"Drip edge",vault*F(0,12.86,20.54),23.8,.53,1.82,steelBlue)
 for j=-19,19 do
  part(nine,"Rib",vault*F(j*.551,6.37,19.91),.175,12.31,.25,if j%4==0 then rust else rail)
 end
 -- Uneven folds and a frayed lower edge. Pull the sheeting clear of the
 -- running gear and the iron X, leaving the riveted center plate exposed.
 for i=-8,8 do
  local y=2.19+math.sin(i*1.36)*.54+(i+8)*.128
  local h=12.27-y
  local x=-.74+i*1.087
  local color=if i%4==0 then rgb(103,93,64) elseif i%2==0 then khaki else rgb(81,79,53)
  local fold=vault*F(x,12.27-h*.5,20.15)*A(.006*i,.112*math.cos(i*2.7),0)
  part(nine,"Canvas",fold,1.123,h,.13,color,M.Fabric)
  part(nine,"Hem",fold*F(0,-h*.5,.035),1.13,.16,.17,khaki,M.Fabric)
  if i%4==0 then
   cyl(nine,"Eyelet",fold*F(.15,-h*.5,.15)*along,.055,.122,brass,M.Metal)
   part(nine,"Fray",fold*F(.15,-h*.5-.45,.06)*A(.11,.02,i*.037),.124,1.02,.09,rust,M.Fabric)
  end
 end
 for _,side in {-1,1} do
  local brace=vault*F(0,6.01,20.65+side*.18)*A(0,0,.423*side)
  part(nine,"Crossbar",brace,23.5,.89,.334,steelBlue,M.Metal)
  for _,flange in {-1,1} do
   part(nine,"Flange",brace*F(0,.421*flange,.071),23.58,.093,.456,rust)
   for _,at in {7.1,10.9} do
    cyl(nine,"Stud",brace*F(at*flange,0,.193)*along,.093,.187,steel,M.Metal)
   end
  end
  part(nine,"Strap",vault*F(side*10.59,6,20.66),1.1,11.9,.87,rail)
  for j=0,4 do
   cyl(nine,"Rivet",vault*F(side*10.57,1.34+j*2.26,21.14)*along,.22,.31,steel,M.Metal)
  end
 end
 local blind=vault*F(0,6,21.1)
 part(nine,"Escutcheon",blind,2.88,2.24,.24,darkIron,M.Metal)
 cyl(nine,"Bearing",blind*F(0,0,.27)*along,.53,1.53,rust)
 cyl(nine,"Socket",blind*F(0,0,.55)*along,.06,.89,tar)
 cyl(nine,"Spindle",blind*F(0,0,.69)*along,.46,.44,rail)
 for k=1,6 do
  local a=k*pi/3
  cyl(nine,"Fastener",blind*F(.586*math.sin(a),.586*math.cos(a),.58)*along,.125,.15,brass,M.Metal)
 end
 local plate=vault*F(0,10.36,21.02)
 part(nine,"Rim",plate,5.26,3.13,.26,cream,M.Metal)
 label(part(nine,"Stall",plate*F(0,0,.15),4.92,2.85,.16,green,M.Metal),"09",cream)
 part(nine,"Threshold",vault*F(0,1.19,20.62),21.06,1.23,1.22,rail,nil,true)
 for j=-9,9 do
  part(nine,"Chevron",vault*F(j,1.19,21.24)*A(0,0,.44),.48,1.22,.055,if j%5==0 then rust else brass,if j%5==0 then M.CorrodedMetal else M.Metal)
 end
 -- A neutral, low prompt attachment point outside the door. The server
 -- creates the interaction only when the crew actually reads the orders.
 part(nine,"Hasp",vault*F(0,3.83,20.91),.61,2.69,1.11,darkIron)
 part(nine,"Plate",vault*F(0,3.46,21.49),1.86,.38,.11,steelBlue,M.Metal)
 -- The crew brings a portable work light when the orders arrive. Keep
 -- the rails clear and the lamp independent of the yard's power state.
 local workLight=folder(nine,"Hand lamp")
 local stand=vault*F(-6.53,0,28.85)
 for k=1,3 do
  local leg=stand*A(0,k*2*pi/3,0)
  part(workLight,"Leg",leg*F(0,1.49,.58)*A(-.67,0,0),.17,1.95,.17,steelBlue,M.Metal)
  part(workLight,"Shoe",leg*F(0,.7,1.2),.42,.18,.45,tar,M.Metal)
 end
 cyl(workLight,"Stand",stand*F(0,3.44,0)*flat,3.81,.15,orange,M.Metal)
 cyl(workLight,"Clamp",stand*F(0,2.36,0)*flat,.31,.36,brass,M.Metal)
 local caseFrame=F(stand*V(0,5.57,0),blind.Position)
 part(workLight,"Casing",caseFrame,1.84,1.42,.71,orange,M.Metal)
 part(workLight,"Bezel",caseFrame*F(0,0,-.38),1.61,1.23,.18,tar,M.Metal)
 for j=-3,3 do part(workLight,"Guard",caseFrame*F(.21*j,0,-.56),.038,1.11,.05,rail,M.Metal) end
 local pane=part(workLight,"Lens",caseFrame*F(0,0,-.49),1.42,1.01,.07,rgb(255,237,193),M.Neon)
 local flood=Instance.new("SpotLight")
 flood.Color=rgb(255,234,203) flood.Face=Enum.NormalId.Front flood.Range=30
 flood.Angle=112 flood.Brightness=5.8 flood.Shadows=false flood.Enabled=false flood.Parent=pane
 for _,piece in workLight:GetChildren() do piece.Transparency=1 end
 for j=0,76 do
  local x=(if j%2==0 then 1 else -1)*(28+(j*7)%49)
  part(bay,"Loose batten",spoke(j%9-4,66+(j*19)%78)*F(x*.11,.48,0)*A(.03,1.612*j,.02),.59,.22,3+j%5,if j%4==0 then rust else ash,M.Wood)
 end
 -- Three separate cots in bay four leave the center track and piers clear.
 for k=0,2 do
  local bed=spoke(1,68+k*8.3)*F(7,.63,0)*A(0,pi/2,0)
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
  -- Two short final spans end beside the dock. No mast or wire in
  -- the trackway at the north end of the turntable.
  if math.abs(j-24)<2 then prior=nil continue end
  local cf=radial(-162+j*324/48,46.12)
  local sag=if math.abs(j-24)<6 then (math.abs(j-24)-2)/4 else (j%6)/6
  local y=7.6-.86*math.sin(sag*pi)
  local point=cf.Position+V(0,y,0)
  if j%6==0 or math.abs(j-24)==2 then part(live,"Light mast",cf*F(0,3.85,0),.15,7.7,.15,rail,M.Metal) end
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
  for _,z in {0,34} do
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
 -- Both support structures stand in the strips already reserved on each
 -- side of the apron. The upper cabin and elevated tank leave sight lines.
 local cabin=folder(m,"Switch cabin")
 local origin=F(57,0,18)*A(0,-pi/2,0)
 local function box(name,x,y,z,w,h,d,color,material,solid)
  return part(cabin,name,origin*F(x,y,z),w,h,d,color,material,solid)
 end
 box("Foundation",0,.46,0,16,.94,10.36,spall,M.Concrete,true)
 box("Cable room",0,4.89,0,14.31,8.03,8.69,grout,M.Concrete,true)
 box("Upper deck",0,9.18,0,18.78,.72,11.37,cement,M.Concrete,true)
 box("Wainscot",0,10.78,0,15.98,2.93,9.32,green,M.WoodPlanks,true)
 box("Windows",0,14.28,0,15.62,4.28,9.19,rgb(62,82,80),M.Glass,true).Transparency=.21
 box("Roof",0,16.72,0,18.87,.74,11.46,rail,M.Metal,true)
 box("Roof fascia",0,17.26,0,18.34,.35,11.02,rust)
 for _,side in {-1,1} do
  for i=-4,4 do box("Frame",1.96*i,14.37,4.63*side,.23,4.73,.28,cream,M.Wood) end
  for i=-2,2 do box("Frame",7.91*side,14.37,2.27*i,.26,4.73,.19,cream,M.Wood) end
  box("Transom",0,15.35,4.68*side,16,.19,.22,cream,M.Wood)
  box("Trim",0,12.21,4.73*side,16.33,.23,.46,cream,M.Wood)
  box("Downpipe",6.15*side,4.77,4.51,.31,8.45,.35,rust)
 end
 box("Door",-3.1,4.1,4.41,3.63,6.44,.24,rail,M.DiamondPlate)
 for i=0,5 do box("Vent",3.15,4+i*.44,4.48,3.82,.22,.33,rail) end
 local tank=folder(m,"Water tower")
 local waterBase=F(-57,0,16)
 for _,x in {-1,1} do
  for _,z in {-1,1} do
   part(tank,"Concrete shoe",waterBase*F(x*3.64,1.2,z*3.64),2,2.43,2,grout,M.Concrete,true)
   part(tank,"Support",waterBase*F(x*3.64,9,z*3.64),.87,14.64,.87,rail,M.Metal,true)
  end
  for i=0,1 do
   local y=5.2+i*6.71
   for _,s in {-1,1} do
    part(tank,"Brace",waterBase*F(0,y,x*3.64)*A(0,0,.731*s),.27,9.94,.24,rust)
    part(tank,"Brace",waterBase*F(x*3.64,y,0)*A(.731*s,0,0),.25,9.94,.24,rust)
   end
  end
 end
 part(tank,"Service deck",waterBase*F(0,16.12,0),11.52,.65,11.52,rail,M.WoodPlanks,true)
 cyl(tank,"Drum",waterBase*F(0,20.58,0)*flat,8.8,10.25,green,M.CorrodedMetal,true)
 cyl(tank,"Drain",waterBase*F(0,8,0)*flat,16,.95,rust)
 for i=-2,2 do cyl(tank,"Band",waterBase*F(0,20.58+i*2,0)*flat,.26,10.56,rail,M.Metal) end
 for i=0,5 do cyl(tank,"Crown",waterBase*F(0,25.08+i*.32,0)*flat,.36,11.23-i*1.74,spall,M.Metal) end
 -- A broken arc of tipped cars. The same transforms reserve footprints in Rules.
 for i,car in layout do
  local base=F(car.x,if car.z>60 then 4.54 else 4.12,car.z)*A(0,car.angle,0)*A(0,0,if i%2==0 then 1.51 else -1.52)
  local paint=({green,rust,rail,orange})[(i-1)%4+1]
  part(wall,"Derailment",base,7.83,8.09,23.6,paint,M.Metal,true)
  for _,x in {-1,1} do
   for j=-7,7 do
    part(wall,"Corrugation",base*F(x*3.96,0,j*1.51),.24,8.03,.29,if j%3==0 then rail else paint)
   end
   part(wall,"Door panel",base*F(x*4.11,0,0),.21,7.27,6.13,rail)
   for _,y in {-3.84,3.84} do part(wall,"Angle",base*F(x*4.12,y,0),.16,.33,24,ash) end
  end
  for _,j in {-9.2,-6.4,6.4,9.2} do
   cyl(wall,"Axle",base*F(0,-4.8,j),6.62,.7,tar)
   for _,s in {-1,1} do
    cyl(wall,"Rusted wheel",base*F(2.52*s,-4.8,j),.66,2.67,rail)
   end
  end
  for _,s in {-1,1} do
   part(wall,"Center sill",base*F(s*1.7,-4.23,0),.54,.59,24,rail)
   part(wall,"Faded band",base*F(0,4.08,s*7.36),7.65,.13,1.87,ash,M.Metal)
  end
 end
 -- One upright car on each outer siding becomes an occupied home after dawn.
 for _,side in {-1,1} do
  coach(wall,home,spoke(3*side,89),side)
 end
 for _,v in home:GetChildren() do v.Transparency=1 v.CanCollide=false v.CanQuery=false end
 cyl(m,"Staff",F(12,9,24)*flat,18,.28,rail)
 local flag=part(m,"Colours",F(15.33,15.7,24),6.6,4.1,.16,green,M.SmoothPlastic)
 label(flag,"★",cream)
 flag.Enamel.CanvasSize=Vector2.new(168,104)
 local back=flag.Enamel:Clone() back.Face=Enum.NormalId.Front back.Name="Back" back.Parent=flag
 return m
end
function Yard.identify(m,t)
 local nine=m.Shed_09
 local load=nine:FindFirstChild("Covered stock") or nine.WestTek_TankCar_17
 local known=t.orders and t.day>50 and t.readDay>50 and t.readDay<=t.day
 load.Name=if known then "WestTek_TankCar_17" else "Covered stock"
 local lamp=nine["Hand lamp"]
 for _,piece in lamp:GetChildren() do piece.Transparency=if known then 0 else 1 end
 lamp.Lens.SpotLight.Enabled=known
end
function Yard.update(m,t,C)
 Yard.condition(m,t)
 Yard.identify(m,t)
 m["Engine shed"].Dispatch.Enamel.Sign.Text=if t.name=="" then "THE ROUNDHOUSE" else string.upper(t.name)
 local flag=m.Colours
 flag.Color=Color3.fromHex(C.colors[t.flagBase])
 flag.Enamel.Sign.TextColor3=Color3.fromHex(C.colors[t.flagInk])
 flag.Enamel.Sign.Text=C.emblems[t.flagMark]
 flag.Back.Sign.TextColor3=flag.Enamel.Sign.TextColor3
 flag.Back.Sign.Text=flag.Enamel.Sign.Text
 local tier=t.reactorTier or (if t.generator then 2 else 0)
 m:SetAttribute("ReactorTier",tier)
 m:SetAttribute("RoofSealed",t.shed)
 for layer,on in {Leaks=not t.shed,Patch=t.shed,Pilot=tier>=1,Live=tier>=2,Overdrive=tier>=3,Beacon=tier>=4,Homes=t.pop>0} do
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
