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
 [10]={0,-100,"BATH HOUSE","Mineral ampoules",10,3,6,75,{"Spitter","Brute","Iron Chief"}},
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
 local downtown=model(root,"Mineral Wells")
 local road=model(downtown,"Resort road")
 local function rubble(f,width,length,i)
  for side=-1,1,2 do
   local gap=if i%4==1 and side==1 then 3 else .3
   shape(road,f*F(side*width*.25,.09+.01*side,0)*A(0,.018*side,0),
    V(width/2-gap,.18,length+.6-gap),if (i+side)%3==0 then C(126,102,83) else C(147,117,92),M.Cobblestone)
  end
  drift(road,f*F(math.sin(i*1.2)*width*.45,.09,length*.1)*A(0,.31,0),V(width*.88,.68,length*.62),sand)
 end
 for i,s in plan.mineral.parts do
  local mid=V((s.x+s.u)/2,0,(s.z+s.v)/2)
  rubble(CFrame.lookAt(mid,mid+V(s.dx,0,s.dz)),s.w,s.d,i)
 end
 for _,i in {3,math.floor(#plan.mineral.parts*.48)} do
  local s=plan.mineral.parts[i]
  local g=F(s.x+s.dz*21,0,s.z-s.dx*21)
  for side=-1,1,2 do shape(road,g*F(side*6,4,0),V(.45,8,.45),rust,M.Metal) end
  sign(road,g*F(0,7,.2),19,4,"MINERAL WELLS >",iron,cream,true)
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
  -- Split skylight, front portal, two passages past the internal baffle.
  hall(0,8,-27,54,16,2)
  for side=-1,1,2 do
   hall(side*26,8,0,2,16,54)
   hall(side*17,8,27,20,16,2)
   hall(side*17,16,0,20,1,56,iron,M.CorrodedMetal)
   hall(side*20,5,0,12,10,2)
   hall(side*17,2,side*8,6,4,5,rust,M.DiamondPlate)
   hall(side*17,11,28.2,4,4,.4,iron,M.Metal)
  end
  hall(0,14,27,15,4,2)
  hall(0,5,0,if id%2==0 then 7 else 5,10,3)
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
   for i=-2,2 do
    for j=-7,7 do
     rubble(base*F(i*160,0,j*56),26,56,j+i)
     if i~=-1 then rubble(base*F(j*56,0,i*160)*A(0,math.pi/2,0),24,56,j-i) end
    end
   end
   -- The former resort rises above two stepped wings. The plaza stays open.
   for i=-2,2 do
    local h=156-35*math.abs(i)
    local g=base*F(i*32,0,-121)
    block(g*F(0,(h+17)/2,0),32,h-17,49,tint,M.Brick)
    if i~=0 then block(g*F(0,8,-16),31,17,16,tint,M.Brick) end
    block(g*F(0,h,0),34,3,51,cream)
    for y=25,h-5,13 do
     for x=-10,10,10 do block(g*F(x,y,24.6),6,8,.5,iron,M.Metal,false) end
    end
   end
   sign(m,base*F(0,150,-95),54,8,"MINERAL WELLS",iron,cream,true)
   tank(106,-103,64,20)
   -- Dry spring gardens flank the avenue. Broken colonnades step down
   -- towards the two empty mineral baths.
   for side=-1,1,2 do
    local garden=base*F(side*80,0,75)
    tube(m,garden*F(0,.17,0),.3,68,iron,M.Slate,false)
    for k=0,15 do
     local a=k*math.pi/8
     local ring=garden*A(0,a,0)
     if (k+side)%5~=0 then block(ring*F(0,1,32),12.4,2,2,cream) end
     if k%2==0 then
      local h=if (k+side)%3==0 then 6 else 23
      tube(m,ring*F(0,h/2,45),h,3,tint,M.Limestone,true)
      if h>10 then block(ring*F(0,h,45),6,2,6,cream) end
     end
    end
    tube(m,garden*F(0,5,0),10,5,rust,M.CorrodedMetal,true)
    tube(m,garden*F(0,10,0),2,16,cream,M.Limestone,true)
    for k=1,6 do
     block(base*F(side*25,6,34*k),.7,12,.7,iron,M.Metal)
     block(base*F(side*25,12,34*k),2,2,2,cream,M.Metal)
    end
   end
   local names={"ICE","BOTTLING","TELEGRAPH","DRUGS","DEPOT","LAUNDRY","MARKET","BANK"}
   for i=-2,1 do for j=-2,1 do
    local x,z=i*160+80,j*160+80
    if math.abs(x)==80 and math.abs(z)==80 then continue end
    local h=16+((i*13+j*7)%5)*9
    local g=base*F(x,0,z)
    local facade=palette[1+(i*3+j*2)%8]
    block(g*F(-14,h/2,-24),82,h,55,facade,M.Brick)
    for k=-2,2 do
     block(g*F(-14+k*16,h/2,5),2,h,3,facade)
    end
    if (i+j)%3==0 then
     for k=0,4 do
      block(g*F(34,1.5+k*.38,25-k*9)*A(.12*k,.35*k,.17*k),13,3,9,tint,M.Concrete,false)
     end
    else
     block(g*F(-31,h+5,-23),35,10,27,facade,M.Brick)
     tube(m,g*F(-31,h+14,-23),9,9,rust,M.CorrodedMetal,false)
    end
    block(g*F(-14,h,-24),85,2,58,cream)
    for y=9,h-4,11 do block(g*F(-14,y,4),73,4,1,iron,M.Metal,false) end
    shelter(x-14,z+18,6,names[1+(i*4+j)%8])
    if (i+j)%2==0 then tank(x+40,z-32,26,16) end
   end end
   sign(m,base*F(23,6,345),21,5,"MINERAL WELLS",rust,cream,true)
  end
 end
end
return D
