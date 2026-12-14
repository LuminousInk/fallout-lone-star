--!nonstrict
-- Bolted to the pit-facing side of the concrete piers. These are the
-- physical record of the signatures, never another source of rewards.
local Stations={}
local F,A,V=CFrame.new,CFrame.Angles,Vector3.new
local pi=math.pi
local rgb=Color3.fromRGB
local metal,oxide,wood,glow=Enum.Material.Metal,Enum.Material.CorrodedMetal,Enum.Material.WoodPlanks,Enum.Material.Neon
local tar,steel,slate,ivory=rgb(37,35,30),rgb(116,124,118),rgb(65,77,73),rgb(231,215,174)
local gold,copper,red=rgb(202,150,68),rgb(149,81,46),rgb(156,50,37)
local warm,cold=rgb(255,205,134),rgb(134,242,196)
local colors={red,rgb(38,74,78),rgb(66,63,85),rgb(29,93,70),rgb(180,74,34),rgb(39,102,118),rgb(80,37,52)}
local vertical,forward=A(0,0,pi/2),A(0,pi/2,0)
local function lettering(p,line,tint)
 local face=Instance.new("SurfaceGui")
 face.Name="Enamel" face.Face=Enum.NormalId.Back face.LightInfluence=.24
 face.CanvasSize=Vector2.new(530,math.floor(530*p.Size.Y/p.Size.X)) face.Parent=p
 local l=Instance.new("TextLabel")
 l.Name="Sign" l.Text=line l.TextScaled=true l.BackgroundTransparency=1
 l.Position=UDim2.fromScale(.04,.06) l.Size=UDim2.fromScale(.92,.88) l.TextColor3=tint
 if Enum.Font then l.Font=Enum.Font.RobotoCondensed end
 l.Parent=face
end
function Stations.mount(id,f)
 local kiosk=Instance.new("Model")
 kiosk.Name="Station"..id
 kiosk.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
 kiosk:SetAttribute("Channel",id)
 local origin=F(f.sx,.34,f.sz)*A(0,-math.rad(f.pier),0)
 local parent=kiosk
 local paint=colors[id]
 local function part(key,cf,w,h,d,color,mat)
  local p=Instance.new("Part")
  p.Name=key p.Anchored=true p.CastShadow=math.max(w,h,d)>1
  p.Size=V(w,h,d) p.CFrame=origin*cf p.Color=color p.Material=mat or metal
  p.CanCollide=false p.CanQuery=false p.CanTouch=false
  p.TopSurface=Enum.SurfaceType.Smooth p.BottomSurface=Enum.SurfaceType.Smooth
  p.Parent=parent
  return p
 end
 local function disk(key,cf,t,d,color,mat)
  local p=part(key,cf,t,d,d,color,mat) p.Shape=Enum.PartType.Cylinder
  return p
 end
 local function line(key,a,b,d,c,mat)
  return disk(key,F((a+b)/2,b)*forward,(a-b).Magnitude+.025,d,c,mat)
 end
 local function ring(key,base,r,thickness,c,n,mat)
  for k=1,n do
   local a,b=(k-1)*2*pi/n,k*2*pi/n
   line(key,base*V(r*math.cos(a),r*math.sin(a),0),base*V(r*math.cos(b),r*math.sin(b),0),thickness,c,mat)
  end
 end
 local function assembly(name,pivot)
  parent=Instance.new("Model") parent.Name=name
  local mount=part("Axle",pivot,.21,.21,.21,tar)
  parent.PrimaryPart=mount parent.Parent=kiosk
 end
 local function gauge(x,y,z,angle)
  local cf=F(x,y,z)
  disk("Rim",cf*forward,.23,.94,gold)
  disk("Dial",cf*F(0,0,.13)*forward,.06,.8,ivory)
  for i=-3,3 do part("Tick",cf*A(0,0,i*.65)*F(0,.31,.17),.034,.103,.032,tar) end
  part("Needle",cf*A(0,0,angle)*F(0,.119,.19),.045,.34,.045,red)
 end
 -- Every contract fits the same mounting holes. Keep all side hardware
 -- clear of the wide gauge at No. 6 and the main pedestrian route.
 local sill=part("Foot",F(0,.21,0),4.18,.42,2.05,slate,Enum.Material.Concrete)
 sill.CanCollide=true sill.CanQuery=true
 local box=part("Locker",F(0,1.54,0),3.72,2.28,1.57,paint)
 box.CanCollide=true box.CanQuery=true
 for _,k in {-1,1} do
  part("Corner",F(k*1.82,1.56,.74),.17,2.28,.22,steel)
  for j=0,2 do part("Vent",F(k*.87,1.04+j*.25,.83),1.28,.088,.14,tar) end
 end
 local anchor=part("Plate",F(0,2.18,.86),3.39,.82,.18,tar)
 lettering(anchor,string.upper(f.station),ivory)
 kiosk.PrimaryPart=anchor
 part("Counter",F(0,2.81,.04),4.11,.24,1.97,steel,Enum.Material.DiamondPlate)
 local upper=part("Board",F(0,10.58,-.3),6.17,1.14,.42,paint)
 lettering(upper,string.upper(f.name),ivory)
 for _,h in {9.96,11.21} do part("Lip",F(0,h,-.18),6.32,.12,.6,gold) end
 for _,k in {-1,1} do
  part("Upright",F(k*1.72,6.44,-.63),.22,7.04,.3,slate)
  for _,y in {3.22,9.71} do
   part("Standoff",F(k*1.63,y,-1.63),.24,.24,2.22,steel)
   part("Cleat",F(k*1.63,y,-2.16),.33,.71,.26,tar)
  end
  for _,h in {3.22,9.71,10.58} do disk("Rivet",F(k*1.72,h,-.425)*forward,.17,.16,gold) end
 end
 local lamp=part("Pilot",F(0,9.83,.11),2.34,.13,.12,if id==2 or id==4 then cold else warm,glow)
 local light=Instance.new("PointLight")
 light.Color=lamp.Color light.Range=12 light.Brightness=1.44 light.Parent=lamp
 if id==1 then
  -- Salvaged gantry, bronze guides and suspended suit yoke.
  for _,side in {-1,1} do
   local x=1.64*side
   disk("Foot cylinder",F(x,4.34,.29)*vertical,2.87,.65,red)
   disk("Polished ram",F(x,7.17,.29)*vertical,3,.34,steel)
   for _,h in {3.27,5.45,5.74,8.41} do disk("Band",F(x,h,.29)*vertical,.17,.71,gold) end
   part("Brace",F(side*1.33,8.39,.29)*A(0,0,-side*.8),.23,1.25,.37,tar)
   for j=0,6 do
    part("Chain",F(side*.83,8.34-j*.28,.47)*A(0,j*pi/2,0),.16,.33,.085,steel)
   end
   part("Yoke",F(side*.62,6.36,.44)*A(0,0,-side*.27),1.45,.43,.83,red)
   disk("Shoulder",F(side*1.13,6.19,.45)*forward,.85,.68,slate)
   disk("Retainer",F(side*1.13,6.19,.89)*forward,.12,.36,gold)
  end
  part("Bridge",F(0,8.98,.32),4.38,.82,.91,red,oxide)
  for i=-3,3 do part("Stripe",F(i*.51,8.98,.79)*A(0,0,-.44),.23,.76,.04,ivory) end
  disk("Throat",F(0,5.7,.42)*forward,.75,1.48,tar)
  disk("Plate brass",F(0,5.7,.86)*forward,.19,1.17,gold)
  part("Cross",F(0,5.7,1),.27,.86,.12,ivory)
  part("Cross",F(0,5.7,1),.86,.27,.12,ivory)
  part("Tackle",F(0,3.52,.08),2.42,1.12,1.23,red)
  gauge(-.55,3.54,.74,.66) gauge(.55,3.54,.74,-.77)
 elseif id==2 then
  -- A caged concave dish, feed horn and an amber phosphor scope.
  part("Receiver",F(0,4.15,.02),3.28,2.46,1.38,paint)
  local screen=F(-.53,4.15,.79)
  disk("Bezel",screen*forward,.27,2,tar)
  disk("Glass",screen*F(0,0,.154)*forward,.09,1.72,rgb(22,87,55),glow)
  ring("Scale",screen*F(0,0,.21),.63,.052,cold,14,glow)
  for n=0,1 do part("Sight",screen*F(0,0,.228)*A(0,0,n*pi/2),1.49,.027,.025,cold) end
  part("Trace",screen*F(.25,.27,.24)*A(0,0,-.73),.057,.75,.045,ivory,glow)
  for j=0,2 do disk("Tune",F(1,3.48+j*.64,.87)*forward,.32,.39,if j==2 then red else gold) end
  disk("Mount",F(0,5.64,.39)*vertical,.6,1.27,steel)
  assembly("Scanner",F(0,6.06,.26))
  disk("Pivot",F(0,6.37,.26)*vertical,.82,.41,tar)
  local dish=F(0,7.6,.16)*A(-.25,0,0)
  disk("Bowl",dish*forward,.17,1.4,steel)
  for j=1,3 do ring("Dish",dish*F(0,0,.076*j*j),.63*j,.11,if j==3 then gold else steel,16) end
  for k=0,11 do
   local basis=dish*A(0,0,k*pi/6)
   line("Rib",basis*V(.42,0,0),basis*V(1.9,0,.67),.085,slate)
   if k%4==0 then line("Truss",basis*V(1.9,0,.67),basis*V(0,0,1.68),.073,steel) end
  end
  disk("Horn",dish*F(0,0,1.69)*forward,.31,.36,red)
  disk("Signal",dish*F(0,0,1.86)*forward,.072,.16,cold,glow)
 elseif id==3 then
  -- A stepped bell skirt and a separate clapper turning below the yoke.
  for _,j in {-1,1} do
   part("Jamb",F(j*1.6,6.05,.04),.42,6.32,.53,copper,wood)
   part("Haunch",F(j*1.14,8.74,.06)*A(0,0,-j*.82),.27,1.46,.59,gold)
  end
  part("Crown",F(0,9.31,.02),4.44,.46,.82,copper,wood)
  assembly("Bell",F(0,8.22,.35))
  disk("Yoke",F(0,8.22,.35),3.67,.34,steel)
  for i,d in {1.05,1.56,1.81,1.96,2.08,2.13,2.17,2.24,2.4,2.62,2.92} do
   disk("Bronze",F(0,8.31-i*.23,.35)*vertical,.254,d,if i==4 or i==10 then copper else gold)
  end
  disk("Mouth",F(0,5.64,.35)*vertical,.2,3,ivory)
  disk("Cavity",F(0,5.52,.35)*vertical,.072,2.65,tar)
  local clapper=part("Clapper",F(0,5.32,.35),.56,.56,.56,steel)
  clapper.Shape=Enum.PartType.Ball
  parent=kiosk
  part("Linen",F(0,3.4,.08),2.48,.91,1.38,ivory,Enum.Material.Fabric)
  for _,n in {0,1} do part("Cross",F(0,3.44,.8)*A(0,0,n*pi/2),.21,.75,.06,red) end
  for _,side in {-1,1} do
   local x=side*1.49
   disk("Candle",F(x,3.4,.2)*vertical,1,.3,ivory)
   local wick=part("Wick",F(x,4.03,.2),.13,.32,.13,warm,glow)
   wick.Shape=Enum.PartType.Ball
  end
 elseif id==4 then
  -- Old illuminated retail medallion above a register and paper roll.
  local medallion=F(0,7.66,.08)
  disk("Porcelain",medallion*forward,.51,4.24,paint)
  ring("Band",medallion*F(0,0,.29),1.93,.11,cold,24,glow)
  local bolt={{.42,1.45},{-.78,-.06},{.53,.18},{-.42,-1.46}}
  for j=1,3 do
   local a,b=bolt[j],bolt[j+1]
   line("Bolt",medallion*V(a[1],a[2],.42),medallion*V(b[1],b[2],.42),.25,warm,glow)
  end
  part("Till",F(0,3.45,.08),3.19,1.11,1.46,paint)
  part("Chassis",F(0,4.6,-.25),2.76,1.23,.88,ivory)
  part("Display",F(0,4.64,.22),2.16,.79,.16,tar)
  lettering(part("Dividend",F(0,4.62,.32),1.89,.61,.069,tar),"+ 45",cold)
  for j=1,6 do
   for i=1,2 do
    part("Key",F((j-3.5)*.29,4.04,.24+i*.23),.21,.1,.2,if j==6 then red else ivory)
   end
  end
  part("Drawer",F(0,3.37,.87),2.65,.51,.15,slate)
  part("Pull",F(0,3.37,.98),1.2,.1,.13,gold)
  disk("Paper",F(-1.33,4.08,.47),.45,.54,ivory)
  part("Receipt",F(-1.33,3.88,.93)*A(-.36,0,0),.44,.94,.038,ivory)
 elseif id==5 then
  -- Halo, incense cups and paired pipes around an enamel valve wheel.
  for _,s in {-1,1} do
   local x=s*1.38
   disk("Pipe",F(x,5.85,.16)*vertical,5.87,.38,copper)
   for k=0,4 do disk("Collar",F(x,3.46+k*1.21,.16)*vertical,.23,.53,gold) end
   disk("Cup",F(x,4.12,.69)*vertical,.52,.62,slate)
   local bowl=disk("Incense",F(x,4.4,.69)*vertical,.11,.55,copper)
   local incense=Instance.new("Smoke") incense.Name="Wisp"
   incense.Size=.46 incense.RiseVelocity=1.42 incense.Opacity=.044
   incense.Color=ivory incense.Enabled=false incense.Parent=bowl
  end
  local wheel=F(0,6.98,.57)
  disk("Manifold",wheel*F(0,0,-.48)*forward,.87,1.52,slate)
  ring("Halo",wheel,1.83,.11,gold,18)
  for k=0,11 do
   local axis=wheel*A(0,0,k*pi/6)
   part("Ray",axis*F(0,1.85,0),.099,if k%3==0 then 1.27 else .57,.1,if k%2==0 then gold else ivory)
  end
  ring("Wheel",wheel*F(0,0,.23),1.28,.24,red,18)
  for k=0,2 do part("Spoke",wheel*F(0,0,.23)*A(0,0,k*pi/3),.14,2.48,.2,red) end
  disk("Hub",wheel*F(0,0,.34)*forward,.36,.65,gold)
  disk("Seal",wheel*F(0,0,.55)*forward,.12,.36,warm,glow)
  part("Ledger",F(0,3.32,0),1.85,.82,1.3,copper,wood)
  gauge(0,3.89,.36,-.84)
 elseif id==6 then
  -- Pit banner, perforated wheel and a loop of rubber hose on a hook.
  for j=1,3 do
   for i=1,8 do
    part("Chequer",F((i-4.5)*.51,9.71-j*.5,.06),.51,.51,.27,if (i+j)%2==0 then tar else ivory)
   end
  end
  local rim=F(-.3,6,.28)
  disk("Tyre",rim*forward,.89,3.37,tar,Enum.Material.SmoothPlastic)
  for k=0,15 do
   local theta=k*pi/8
   part("Tread",rim*A(0,0,theta)*F(0,1.67,0)*A(0,.21,0),.38,.15,.93,tar)
  end
  disk("Wheel",rim*F(0,0,.52)*forward,.23,2.46,steel)
  disk("Hub",rim*F(0,0,.67)*forward,.34,.9,paint)
  for j=0,7 do
   local cf=rim*A(0,0,j*pi/4)
   disk("Opening",cf*F(0,.877,.66)*forward,.065,.42,tar)
   disk("Nut",cf*F(0,.35,.85)*forward,.09,.12,ivory)
  end
  for i=0,2 do ring("Hose",F(1.46,4.86,.15+i*.14),.66,.13,tar,12) end
  part("Jack",F(-.54,3.28,.29),2.62,.53,1.07,red)
  for _,x in {-1.39,.33} do disk("Roller",F(x,3.22,.84)*forward,.22,.47,slate) end
  part("Handle",F(.91,3.77,.13)*A(0,0,-.78),.15,1.72,.14,steel)
 else
  -- Stack of wagers below the water drum, with a brass tap and drip tray.
  local vat=F(0,6.99,.27)
  disk("Tank",vat*vertical,3.26,3.18,rgb(46,97,116))
  for k=-2,2 do disk("Seam",vat*F(0,.776*k,0)*vertical,.131,3.29,if k%2==0 then gold else steel) end
  disk("Lid",vat*F(0,1.73,0)*vertical,.22,2.89,slate)
  disk("Tap",F(0,5.91,1.98)*forward,.71,.27,gold)
  disk("Spout",F(0,5.65,2.26)*vertical,.57,.25,gold)
  disk("Handle",F(0,6.15,2.13)*vertical,.33,.16,gold)
  part("Grip",F(0,6.34,2.13),.76,.14,.19,red)
  for _,side in {-1,1} do
   local x=side*1.21
   part("Cradle",F(x,4.16,.23),.23,2.48,.31,steel)
   part("Seat",F(x,5.31,.23),.58,.26,1.82,copper)
   part("Angle",F(x,3.83,1.13)*A(.98,0,0),.12,1.89,.15,copper)
  end
  part("Drip tray",F(0,4.32,1.24),2.52,.18,2.48,steel,Enum.Material.DiamondPlate)
  local face=F(0,7.38,1.93)*A(0,0,-.22)
  part("Ace",face,1.22,1.79,.07,ivory)
  part("Pip",face*F(0,0,.07)*A(0,0,pi/4),.63,.63,.06,red)
  for i=-2,2 do
   for k=1,({3,6,4,2,5})[i+3] do
    disk("Chip",F(i*.64,2.9+k*.15,.49)*vertical,.14,.54,if k%2==0 then ivory elseif i%2==1 then paint else red)
   end
  end
 end
 return kiosk
end

function Stations.install(s,C,R)
 local row=Instance.new("Folder")
 row.Name="PactStations" row.Parent=s.tower
 local active={}
 function s.stations()
  local t=s.t
  for id,f in C.factions do
   local item=active[id]
   if not R.allied(t,id) then
    if item then item:Destroy() active[id]=nil end
    continue
   end
   if not item then
    item=Stations.mount(id,f)
    active[id]=item
    local prompt=s.prompt(item.PrimaryPart,f.station,C.copy.StationUse,.18,function(pl)
     if active[id]==item and R.allied(s.t,id) then s.emit(pl,"Channel",id) end
    end,8)
    prompt.Name="Radio"
    item.Parent=row
   end
   item:SetAttribute("Signed",t.pactDays[id])
   local primary=t.faction==id
   item:SetAttribute("Primary",primary)
   item.Plate.Enamel.Sign.Text=(if primary then "★ " else "")..string.upper(f.station)
   item.Plate.Interaction.Radio.Enabled=not t.won
   if id==5 then
    for _,node in item:GetDescendants() do
     if node.Name=="Wisp" then node.Enabled=t.generator end
    end
   end
  end
 end
 function s.stationPhase(phase)
  row:SetAttribute("Watch",phase)
  if phase==2 then row:SetAttribute("Curfew",workspace:GetServerTimeNow()) end
 end
end
return Stations
