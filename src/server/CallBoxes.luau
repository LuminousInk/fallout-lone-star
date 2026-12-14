--!nonstrict
-- Manual crank phones on the county roads. The sign is mechanical and
-- never lights a dead utility circuit. One road tag is raised per shift.
local Boxes={}
local F,A,V=CFrame.new,CFrame.Angles,Vector3.new
local rgb=Color3.fromRGB
local metal,old,wood=Enum.Material.Metal,Enum.Material.CorrodedMetal,Enum.Material.Wood
local yellow,rust,red,cream=rgb(218,155,43),rgb(122,68,41),rgb(180,53,30),rgb(242,223,170)
local iron,black,green,copper=rgb(72,82,76),rgb(29,34,32),rgb(42,104,94),rgb(167,104,54)
local pi=math.pi
local upright,face=A(0,0,pi/2),A(0,pi/2,0)
local function enamel(p,line,color)
 local g=Instance.new("SurfaceGui")
 local pixels=if #line==1 then 68 else 470
 g.Name="Enamel" g.CanvasSize=Vector2.new(pixels,math.floor(pixels*p.Size.Y/p.Size.X))
 g.Face=Enum.NormalId.Back g.LightInfluence=.4 g.Parent=p
 local label=Instance.new("TextLabel")
 label.Name="Stamp" label.TextColor3=color label.TextScaled=true
 label.Size=UDim2.fromScale(.93,.85) label.Position=UDim2.fromScale(.035,.075)
 label.Text=string.upper(line) label.BackgroundTransparency=1
 if Enum.Font then label.Font=Enum.Font.RobotoCondensed end
 label.Parent=g
 return label
end
local function make(row,copy,scrap)
 local home=not row.id
 local model=Instance.new("Model")
 model.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
 model.Name=if home then "Cashier" else "Phone"..row.id
 local base=F(row.x,.12,row.z)*A(0,if home then pi else math.atan2(-row.x,36-row.z),0)
 local function block(name,cf,w,h,d,color,material)
  local part=Instance.new("Part")
  part.Name=name part.CFrame=base*cf part.Size=V(w,h,d)
  part.Anchored=true part.CanCollide=false part.CanTouch=false part.CanQuery=false
  part.TopSurface=Enum.SurfaceType.Smooth part.BottomSurface=Enum.SurfaceType.Smooth
  part.Color=color part.Material=material or metal part.CastShadow=h+w+d>2.8
  part.Parent=model
  return part
 end
 local function drum(name,cf,length,width,tint,material)
  local part=block(name,cf,length,width,width,tint,material)
  part.Shape=Enum.PartType.Cylinder
  return part
 end
 local function wire(a,b)
  drum("Flex",F((a+b)/2,b)*face,(b-a).Magnitude+.055,.085,black)
 end
 local paint=if home then yellow else green
 local code=if home then copy.RunHome else copy.RunField.."  "..("%02d"):format(row.id)
 block("Footing",F(0,.12,0),2.9,.53,2.47,rgb(115,107,87),Enum.Material.Concrete)
 block("Plinth",F(0,.47,0),2.28,.23,1.56,rust,old)
 block("Post",F(0,2.98,-.47),.61,5.36,.66,copper,wood)
 for _,s in {-1,1} do
  block("Batten",F(s*.74,1.43,-.04),.22,2.1,.67,iron)
  drum("Bolt",F(s*.74,1.15,.31)*face,.18,.24,copper)
 end
 block("Knee",F(0,1.65,0),1.82,.27,1.38,iron,old)
 block("Cabinet",F(0,3.12,.1),2.24,2.85,1.25,paint)
 block("Lip",F(0,4.62,.38),2.62,.16,2.13,rust,old)
 block("Fascia",F(0,4.49,1.37),2.62,.26,.15,paint)
 local main=block("Door",F(0,3.08,.78),2,2.46,.14,if home then yellow else rgb(141,154,132))
 model.PrimaryPart=main
 for _,s in {-1,1} do
  for _,y in {2.02,4.14} do drum("Stud",F(.87*s,y,.86)*face,.06,.1,black) end
 end
 local fascia=block("PhonePlate",F(0,5.28,-.083),4.13,.96,.22,black)
 enamel(fascia,code,cream)
 for _,s in {-1,1} do
  block("Trim",F(0,5.28+s*.49,.011),4.23,.079,.16,paint)
  block("Clip",F(.86*s,4.88,-.21),.18,.77,.23,iron)
 end
 local front=block("Slip",F(0,1.13,1),2.11,.62,.096,paint)
 block("Plate holder",F(0,1.18,.46),1.82,.46,.99,iron)
 enamel(front,copy.RunTitle,if home then black else cream)
 if home then
  -- Locker with a rolling brass till and a clipped carbon copy.
  block("Window",F(0,3.64,.87),1.64,.72,.09,black)
  for i=1,3 do
   local slot=block("Digit",F((i-2)*.48,3.65,.93),.42,.57,.06,cream)
   enamel(slot,("+%02d"):format(scrap):sub(i,i),black)
  end
  block("Slot",F(0,3.04,.9),1.54,.19,.13,black)
  block("Receipt",F(-.25,2.77,1)*A(-.23,0,0),.61,.52,.044,cream)
  for j=0,3 do block("Line",F(-.26,2.92-.08*j,.992+.019*j),.48,.031,.022,iron) end
  block("Drawer",F(0,2.25,.94),1.57,.31,.29,iron)
  block("Pull",F(0,2.25,1.19),.59,.13,.22,cream)
  drum("Lock",F(.69,2.7,.89)*face,.12,.26,black)
  for k=-2,2 do
   block("Hazard",F(.39*k,4.48,1.458)*A(0,0,-.6),.18,.24,.04,black)
  end
 else
  -- Heavy handset, black rubber bells, loose cord and a brass magneto.
  local x=-.53
  drum("Handle",F(x,3.19,1.25)*upright,1.18,.25,black)
  for _,s in {-1,1} do
   local stem=F(x,3.19+s*.64,1.085)*A(-s*.38,0,0)
   drum("Receiver",stem*face,.47,.43,black)
   drum("Cup",stem*F(0,0,.24)*face,.14,.51,black)
   drum("Grille",stem*F(0,0,.327)*face,.057,.34,iron)
   block("Hook",F(x,3.19+s*.46,1.01),.43,.1,.35,copper)
  end
  local prior=V(x,2.51,1.19)
  for k=1,12 do
   local u=k/12
   local point=V(x-.87*u,2.51-.54*math.sin(pi*u)-.23*u,1.19-.77*u)
   wire(prior,point) prior=point
  end
  wire(prior,V(-1.09,2.39,.33))
  drum("Magneto",F(.39,2.84,.94)*face,.22,.78,black)
  drum("Gear",F(.39,2.84,1.08)*face,.13,.61,copper)
  block("Crank",F(.63,2.55,1.21)*A(0,0,.7),.15,.94,.13,cream)
  drum("Grip",F(.87,2.28,1.36)*face,.42,.23,red)
  for k=0,4 do block("Grille",F(.37,3.97-.115*k,.876),.84,.058,.065,black) end
  for _,s in {-1,1} do
   local xf=F(s*1.97,.81,-.63)*A(.05,0,.09*s)
   drum("Bollard",xf*upright,2.07,.39,rust,old)
   for _,h in {.35,.69} do drum("Band",xf*F(0,h,0)*upright,.17,.42,cream) end
  end
 end
 -- Semaphore and a clipped number plate. Readable without electric power.
 block("Coupler",F(1.26,2.78,-.25),.58,.28,.32,copper)
 local rod=block("Rod",F(1.49,3.78,-.25),.077,2.24,.12,iron)
 local flag=block("Flag",F(2,4.21,-.25),1.02,.76,.12,red)
 local slash=block("Stripe",F(2,4.21,-.17)*A(0,0,-.76),.19,.97,.06,cream)
 local function indicate(active)
  for _,p in {rod,flag,slash} do p.Transparency=if active then 0 else 1 end
  fascia.Color=if active then yellow else black
  fascia.Enamel.Stamp.TextColor3=if active then black else cream
  model:SetAttribute("Live",active)
 end
 indicate(false)
 return model,indicate
end
function Boxes.install(s,R,C)
 local bank=Instance.new("Folder")
 bank.Name="CountyLines" bank.Parent=s.drops
 local posts,signs={},{}
 local function add(row)
  local id=row.id or 0
  local model,indicator=make(row,C.copy,R.recoveryScrap)
  posts[id],signs[id]=model,indicator
  model.Parent=bank
 end
 add(R.payBox)
 for k=1,R.lines do add(R.phone(k)) end
 local prompt,active
 function s.calls()
  if prompt then prompt:Destroy() prompt=nil end
  if active then signs[active](false) active=nil end
  local town=s.t
  if town.won or town.phase==3 or town.call==2 then return end
  local day,step=town.day,town.call
  local n=R.phone(day).id
  active=if step==0 then n else 0
  signs[active](true)
  local name=if step==0 then C.copy.RunField.."  "..("%02d"):format(n) else C.copy.RunHome
  local action=if step==0 then C.copy.RunRing else C.copy.RunCollect
  prompt=s.prompt(posts[active].PrimaryPart,name,action,.42,function(pl,source)
   if source~=prompt or not s.callBox(pl,town,day,step) then return end
   source.Enabled=false
   s.calls()
   if step==0 then s.emit(pl,"Track",99) end
  end,if step==0 then 9 else 6)
  prompt.Name="Exchange"
 end
end
return Boxes
