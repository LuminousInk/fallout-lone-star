--!nonstrict
-- The nine raid ids are independent of the save's nine claim flags.
local D={}
local V,F,A,C,M=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB,Enum.Material
local iron,rust,cream,sand=C(57,54,48),C(132,69,41),C(230,203,148),C(180,141,99)
local city={x=6900,z=-6900}
-- offset, title, salvage, scrap, medicine, reserve, caps, defenders
local rooms={
 [2]={13,-82,"QUARANTINE","Surgical trays",8,4,0,15,{"Runner","Scrapper"}},
 [3]={98,-105,"DEAD RETURNS","Copper windings",24,0,18,30,{"Scrapper","Runner","Spitter"}},
 [4]={-151,-44,"HANGAR C","Flight cases",15,1,48,22,{"Runner","Brute","Runner"}},
 [5]={100,62,"CRACKING HOUSE","Nickel catalyst",34,0,8,32,{"Spitter","Wrecker","Brute"}},
 [6]={-54,-114,"RADAR PLOT","Signal relays",22,1,36,46,{"Runner","Iron Chief","Spitter"}},
 [7]={-70,138,"COUNTING ROOM","Silver chips",9,0,12,125,{"Brute","Wrecker","Spitter"}},
 [8]={-6,61,"ROAD SERVICE","Clutch plates",12,0,16,12,{"Runner","Scrapper"}},
 [9]={-136,-70,"SLAG MILL","Pressed billets",45,0,30,50,{"Wrecker","Colossus","Brute","Runner"}},
 [10]={0,-100,"PUMP HOUSE","Filter cartridges",10,3,6,75,{"Spitter","Brute","Iron Chief"}},
}
local function origin(locations,id)
 local l=locations[id] or city
 local r=rooms[id]
 return F(l.x+r[1],0,l.z+r[2])*A(0,if r[2]>0 then math.pi else 0,0)
end
function D.install(s,catalog,R,Stock,prop)
 local live={}
 function s.resetDungeons()
  for _,entry in live do entry.box:Destroy() end
  table.clear(live)
  for id,r in rooms do
   s.clearEnemies(-id)
   if s.t.won or Stock.raided(s.stock,id) then continue end
   local frame=origin(catalog.locations,id)
   local box=prop("Locker",frame*V(0,0,-18),s.drops)
   local entry={frame=frame,box=box}
   live[id]=entry
   s.prompt(box.PrimaryPart,r[4],"Salvage",.6,function(pl,prompt)
    if live[id]~=entry or s.t.won then return end
    local root=s.root(pl)
    if not root or (root.Position-box.PrimaryPart.Position).Magnitude>8 then return end
    if not entry.entered or s.count(-id)>0 then s.notice(pl,"Clear the room first.") return end
    local p=s.people[pl]
    if R.capacity(p)-p.bag<r[5] then s.notice(pl,"Make room for "..r[5].." scrap.") return end
    if not Stock.raid(s.stock,id) then return end
    prompt.Enabled=false
    live[id]=nil
    p.bag+=r[5] p.meds+=r[6] p.reserve+=r[7]
    s.award(pl,45,r[8])
    s.notice(pl,string.format("%s  +%d scrap  +%d meds  +%d rounds  +%d caps",r[4],r[5],r[6],r[7],r[8]))
    box:Destroy()
   end,7)
  end
 end
 local nextCheck=0
 function s.tickDungeons()
  if os.clock()<nextCheck then return end
  nextCheck=os.clock()+.35
  for pl,q in s.runtime do
   local root=s.root(pl)
   if not root or not q.deployed or q.down or q.car then continue end
   for id,entry in live do
    if entry.entered or (entry.frame.Position-root.Position).Magnitude>46 then continue end
    entry.entered=true
    for i,kind in rooms[id][9] do
     local point=({V(-9,0,14),V(8,0,-13),V(-14,0,-17),V(10,0,14)})[i]
     s.enemy(kind,entry.frame*point,-id).room=entry.frame.Position
    end
   end
  end
 end
end
function D.build(root,locations,plan,shape,sign,tube,model,drift)
 local downtown=model(root,"Fort Worth")
 local road=model(downtown,"Trinity approach")
 for i,s in plan.mineral.parts do
  local mid=V((s.x+s.u)/2,0,(s.z+s.v)/2)
  local f=CFrame.lookAt(mid,mid+V(s.dx,0,s.dz))
  local wind=math.sin(s.t/121)+math.cos(s.t/63)*.44
  local side=if wind>0 then 1 else -1
  local reach=math.min(1,math.abs(wind))
  -- Offset fractures on each half of the road so the gaps never form stripes.
  for bank=-1,1,2 do
   local split=math.sin(s.t/27+bank)*.19
   for piece=-1,1,2 do
    local length=s.d*(.5+piece*split)
    local chip=(1+math.sin(i*13+piece*17+bank*7))*.5
    local width=s.w*.5-chip^2*(if bank==side then 7 else 2)
    local cf=f*F(bank*width*.5,.062+.01*chip,piece*(s.d-length)/2)
    local course=shape(road,cf*A(0,chip*.089*bank,0),
     V(width,.12,length+1.25-3*chip^3),if chip>.58 then C(121,98,79) else C(132,107,87),M.Cobblestone)
    course.CastShadow=false
   end
  end
  local shoulder=f*F(side*s.w*(.95-.27*reach),-.29,0)*A(0,math.sin(i*6.87)*.34,0)
  drift(road,shoulder,V(s.w*(.77+reach*.95),1.45,s.d*(1.7+.62*math.cos(i))),C(164,122,89))
  if reach>.72 then
   drift(road,shoulder*F(-side*9,.04,s.d*.31)*A(0,.57*side,0),
    V(s.w*.65,1.09,s.d*1.21),C(166,124,90))
  end
 end
 for _,i in {3,math.floor(#plan.mineral.parts*.48)} do
  local s=plan.mineral.parts[i]
  local g=F(s.x+s.dz*21,0,s.z-s.dx*21)
  for side=-1,1,2 do shape(road,g*F(side*6,4,0),V(.45,8,.45),rust,M.Metal) end
  sign(road,g*F(0,7,.2),19,4,"FORT WORTH >",iron,cream,true)
 end
 local palette={C(159,124,90),C(117,121,102),C(98,112,113),rust,C(103,102,86),C(119,74,61),C(96,106,85),iron,C(161,113,81)}
 for id,r in rooms do
  local l=locations[id] or city
  local site=if id==10 then downtown else root[l.name]
  local m=model(site,r[3])
  local tint=palette[id-1]
  local base=F(l.x,0,l.z)
  local f=origin(locations,id)
  local function block(cf,w,h,d,color,mat,solid)
   return shape(m,cf,V(w,h,d),color,mat or M.Concrete,solid~=false)
  end
  local function hall(x,y,z,w,h,d,col,mat)
   block(f*F(x,y,z),w,h,d,col or tint,mat)
  end
  -- Split skylight and front portal. Keep both lanes at x = +/-9 clear.
  hall(0,8,-27,54,16,2)
  for side=-1,1,2 do
   hall(side*26,8,0,2,16,54)
   hall(side*17,8,27,20,16,2)
   if id==10 and side==1 then
    hall(17,16,-20,20,1,16,iron,M.CorrodedMetal)
   else
    hall(side*17,16,0,20,1,56,iron,M.CorrodedMetal)
   end
   hall(side*17,2,side*8,6,4,5,rust,M.DiamondPlate)
   hall(side*17,11,28.2,4,4,.4,iron,M.Metal)
  end
  hall(0,14,27,15,4,2)
  if id==2 then -- Isolation ward with a T-shaped privacy screen
   hall(0,4,1,1,8,13)
   hall(0,4,-6,10,8,1)
   for side=-1,1,2 do hall(side*19,4,1,12,8,1) end
  elseif id==3 then -- Staggered sorting racks
   for side=-1,1,2 do
    hall(side*2,4,side*6,6,8,3,iron,M.DiamondPlate)
    hall(side*19,4,-side*2,12,8,3)
   end
  elseif id==4 then -- Open hangar with two overhead gantries
   for z=-4,12,16 do
    for side=-1,1,2 do hall(side*14,6,z,2,12,2,iron,M.Metal) end
    hall(0,12,z,30,2,2,rust,M.CorrodedMetal)
   end
  elseif id==5 then -- Paired process towers and a crossover pipe
   for side=-1,1,2 do
    tube(m,f*F(0,6,side*6),12,8,rust,M.CorrodedMetal,true)
    tube(m,f*F(0,11,side*6),1,9,iron,M.Metal,false)
   end
   hall(0,12,0,2,2,12,iron,M.Metal)
  elseif id==6 then -- Circular plotting table and flanking consoles
   tube(m,f*F(0,1.5,0),3,10,iron,M.Metal,true)
   tube(m,f*F(0,3,0),.4,9,tint,M.Metal,false)
   for side=-1,1,2 do hall(side*15,3,-side*5,4,6,12) end
  elseif id==7 then -- Two teller counters with a walk-through center
   for side=-1,1,2 do
    hall(side*19,2,0,12,4,3)
    for x=14,24,2 do hall(side*x,7,0,.5,6,.5,iron,M.Metal) end
    hall(side*19,10,0,12,1,3,iron,M.Metal)
   end
  elseif id==8 then -- Service lift with a drive-through bay
   for side=-1,1,2 do
    hall(side*4.5,5,0,1,10,3,rust,M.Metal)
    hall(side*4.5,9,0,2,1,18,iron,M.DiamondPlate)
   end
  elseif id==9 then -- Long casting bed between two short furnace walls
   hall(0,2,1,8,4,18,iron,M.DiamondPlate)
   for side=-1,1,2 do
    hall(side*4,3,1,1,6,18,rust,M.Metal)
    hall(side*19,5,0,12,10,4,tint,M.Brick)
   end
  else -- Pump house with four tiled piers around a crossing
   for side=-1,1,2 do
    for z=-6,6,12 do hall(side*4,7,z,2,14,2,cream,M.Marble) end
    hall(side*4,14,0,2,1,14,tint,M.Brick)
   end
  end
  for z=-24,24,12 do hall(0,16,z,15,1,1,rust,M.Metal) end
  sign(m,f*F(0,13.9,28.4),22,3.8,r[3],iron,cream,true)
  -- Keep both passages open while making the hoard readable from the door.
  sign(m,f*F(0,8,-25.8),22,3,string.upper(r[4]),tint,cream,true)
  for side=-1,1,2 do
   local x=side*21
   for j=1,3 do
    local z=-6-j*5
    if id==2 or id==10 then
     hall(x,1.2,z,7,2,3,cream,M.Marble)
     hall(x+side*3,2.8,z,.4,1.6,3,iron,M.Metal)
    elseif id==5 or id==9 then
     tube(m,f*F(x,4,z),8,4,rust,M.CorrodedMetal,true)
     tube(m,f*F(x,8,z),.6,4.5,iron,M.Metal,false)
    elseif id==4 or id==8 then
     tube(m,f*F(x,1.5,z),3,4,iron,M.Slate,true)
     tube(m,f*F(x,3,z),.25,2,rust,M.Metal,false)
    else
     hall(x,4,z,5,8,4,iron,M.DiamondPlate)
     for y=2,6,2 do hall(x-side*2.6,y,z,.3,1,3,tint,M.Metal) end
    end
   end
  end
  local function shelter(x,z,n,title)
   local g=base*F(x,0,z)
   local w=n*11
   block(g*F(0,6,-10),w,12,1.5,tint)
   block(g*F(0,12,0)*A(.055,0,0),w+2,1,23,rust,M.CorrodedMetal)
   for i=0,n do block(g*F(i*11-w/2,6,9),1,12,1,iron,M.Metal) end
   sign(m,g*F(0,11,11.7),w*.79,3,title,iron,cream,true)
  end
  local function tank(x,z,h,d)
   for _,y in {h/2,h*.16,h*.84,h} do
    local main=y==h/2
    tube(m,base*F(x,y,z),if main then h else .85,if main then d else d+1,if main then tint else iron,M.CorrodedMetal,main)
   end
  end
  if id==2 then
   shelter(-43,-77,4,"INFIRMARY")
   for x=-33,1,8 do block(base*F(x,1,31),4,2,12,tint,M.Brick) end
   for side=-1,1,2 do block(base*F(-52+side*4,16,-98),3,32,5,tint) end
   block(base*F(-52,32,-98),13,3,7,tint)
   tube(m,base*F(-52,28,-98),5,4,rust,M.Metal,false)
  elseif id==3 then
   shelter(-21,-116,4,"INTAKE") shelter(50,26,4,"DISPATCH")
   for z=-76,-30,20 do tank(145,z,24,18) end
  elseif id==4 then
   shelter(-185,55,8,"AIR FREIGHT") shelter(-125,-122,6,"WEATHER") shelter(-86,109,4,"BAGGAGE")
   for x=-213,-160,23 do tank(x,15,17,19) end
  elseif id==5 then
   shelter(52,130,5,"CATALYST RECOVERY")
   for x=78,138,30 do tank(x,-40,67+(x%5)*6,21) end
   for z=15,85,28 do tank(13,z,16,16) end
  elseif id==6 then
   shelter(72,-117,5,"RECEIVING") shelter(-110,-52,4,"RELAY")
   for y=8,64,8 do
    block(base*F(84,y-4,-138),2,8,2,iron,M.Metal)
    block(base*F(84,y,-138),18,1,1,rust,M.Metal)
   end
  elseif id==7 then
   shelter(68,110,4,"CASHIER") shelter(66,178,4,"PRIVATE TABLES")
   for x=-52,24,20 do tank(x,181,13,14) end
  elseif id==9 then
   shelter(-128,-122,6,"WEIGH HOUSE")
  elseif id==10 then
   -- Reserve the basin until the terrain and route tests settle. The
   -- damaged pump house is the only playable structure for now.
   sign(m,base*F(23,6,345),21,5,"FORT WORTH",rust,cream,true)
   for side=-1,1,2 do block(base*F(23+side*7,3,345),.6,6,.6,rust,M.CorrodedMetal,false) end
  end
 end
end
return D
