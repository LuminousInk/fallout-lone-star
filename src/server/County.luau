--!nonstrict
-- All coordinates in studs. Road grades and geological setbacks use the same segments.
local County={}
local function length(x,z) return math.sqrt(x*x+z*z) end
local Highways=if script then require(game.ReplicatedStorage.Shared.Highways) else require("../shared/Highways")
-- Rim roads count from the nearest district on either end. Each district's
-- outer stops, service belt and final approach have different land uses.
local belts={
 [2]={"ranch","cistern","arcade"},[3]={"wreck","stockroom","pallets"},
 [4]={"ranch","foam","windsock"},[5]={"tanks","line","lease"},
 [6]={"wreck","mast","repeater"},[7]={"ranch","well","brine"},
 [8]={"wreck","garage","grid"},[9]={"tanks","crusher","tailings"},
}
local function layout(id,distance,road,index)
 local belt=if distance<840 then 3 elseif distance<1780 then 2 else 1
 local use=belts[id][belt]
 if belt==1 then
  local choices={use,belts[id][2],"wreck","ranch","abandoned",use,"yard"}
  use=choices[1+(road*11+index*5+id)%#choices]
 end
 return use,belt
end
function County.plan(locations)
 local roads,stops,ridges=Highways.routes(locations),{},{}
 local segments={}
 for _,road in roads do
  for _,part in road.parts do table.insert(segments,part) end
 end
 local wash=Highways.wash()
 local function clear(x,z,r)
  if length(x,z)<820+r or math.max(math.abs(x),math.abs(z))+r>8150 then return false end
  for _,p in locations do if length(p.x-x,p.z-z)<215+r then return false end end
  for _,s in segments do
   if math.abs(x-s.x)>r+1050 or math.abs(z-s.z)>r+1050 then continue end
   local a,b=x-s.x,z-s.z
   local t=math.clamp(a*s.dx+b*s.dz,0,s.d)
   if length(a-t*s.dx,b-t*s.dz)<s.w/2+20+r then return false end
  end
  for _,p in stops do if length(x-p.x,z-p.z)<r+95 then return false end end
  return true
 end
 for i,s in roads do
  local start=if i<=8 then 830 else 180
  local count=math.ceil((s.d-start-160)/760)
  for j=1,count do
   local t=start+(j-.5)*(s.d-start-160)/count
   local a,b,dx,dz=Highways.sample(s,t)
   for _,k in {1,-1,1.6,-1.6} do
    local offset=k*(if (i+j)%2==0 then 101 else -101)
    local x,z=a+dz*offset,b-dx*offset
    if clear(x,z,57) then
     local district=s.id
     if i>8 then
      local nearest=math.huge
      for k,p in locations do
       local d=length(p.x-x,p.z-z)
       if k>1 and d<nearest then district,nearest=k,d end
      end
     end
     local p=locations[district]
     local use,belt=layout(district,length(x-p.x,z-p.z),i,j)
     table.insert(stops,{x=x,z=z,ax=a,az=b,road=i,t=t,id=district,use=use,belt=belt})
     break
    end
   end
  end
 end
 -- Reserve the closest landmark first, then fit supporting sites into gaps.
 local alternatives={"wreck","ranch","abandoned","yard","tanks"}
 for belt=3,1,-1 do
  for index,p in stops do
   if p.belt~=belt then continue end
   local taken={}
   for j=index-2,index+2 do
    local other=stops[j]
    if other and other.road==p.road and (other.belt>belt or (other.belt==belt and j<index)) then
     taken[other.use]=true
    end
   end
   for k=1,#alternatives do
    if not taken[p.use] then break end
    p.use=alternatives[1+(index+p.road+k)%#alternatives]
   end
  end
 end
 -- Independent seed keeps every old landmark and approach unchanged.
 local seed=2294
 local function rand()
  seed=seed*48271%2147483647
  return seed/2147483647
 end
 local function ridge(x,z,r,yaw)
  if not clear(x,z,r) then return end
  for _,p in wash do
   if (x-p.x)^2+(z-p.z)^2<(r+90)^2 then return end
  end
  local id,d=1,math.huge
  for i,p in locations do
   if i==1 then continue end
   local gap=length(x-p.x,z-p.z)
   if gap<d then id,d=i,gap end
  end
  local scale=({0,.42,.24,.17,.32,.82,.48,.21,.7})[id]
  local h=r*scale*(.42+.65*rand())
  table.insert(ridges,{x=x,z=z,r=r,h=h,id=id,yaw=yaw})
 end
 -- Long broken bedding planes, with open corridors between adjacent outcrops.
 for _=1,154 do
  local x,z=rand()*15600-7800,rand()*15600-7800
  local yaw=.5+.74*math.sin(z/1470)+.52*math.cos(x/1780)+.35*rand()
  local r=110+rand()*190
  local count=math.floor(4+rand()*7)
  for j=1,count do
   local radius=r*(.44+.61*math.sin(j*math.pi/(count+1)))*(.78+.44*rand())
   ridge(x,z,radius,yaw)
   local step=radius*(.82+rand()*.84)
   yaw+=rand()*.54-.27
   x+=step*math.cos(yaw)
   z-=step*math.sin(yaw)
  end
 end
 for _,s in roads do
  for t=1050,s.d-220,340 do
   local side=if rand()<.5 then -1 else 1
   local r=48+rand()*92
   local offset=(r+50+rand()*80)*side
   local x,z,dx,dz=Highways.sample(s,t)
   ridge(x+dz*offset,z-dx*offset,r,math.atan2(-dz,dx)+rand()*.46)
  end
 end
 local fords=Highways.fords(roads,wash)
 local banks={}
 local distance=0
 for i=2,#wash do
  local a,b=wash[i-1],wash[i]
  local dx,dz=b.x-a.x,b.z-a.z
  local len=length(dx,dz)
  local station=distance+len*.5
  distance+=len
  local width=(a.width+b.width)*.5
  local zone=if station<5600 then 1 elseif station<11700 then 2 else 3
  for side=-1,1,2 do
   -- Stagger breaks for side trails. Outer terraces rise above the inner beach.
   local gap=math.abs((station+side*281)%1160-580)
   local slope=math.clamp((gap-52)/108,0,1)
   if slope==0 then continue end
   local toe=width*.5+6
   local depth=24+9*math.sin(station/230+side)
   local offset=side*(toe+depth*.5)
   local x,z=(a.x+b.x)*.5-offset*dz/len,(a.z+b.z)*.5+offset*dx/len
   local radius=math.sqrt((len*.5+6)^2+(depth*.5+16)^2)
   if not clear(x,z,radius) then continue end
   local height=({22,14,8})[zone]*(.68+side*.34*math.sin(station/338)+.17*math.cos(station/115))
   table.insert(banks,{section=i,side=side,zone=zone,depth=depth,toe=toe,height=height*slope})
  end
 end
 local mineral=Highways.mineral()
 -- Preserve the random stream for all existing outcrops. Clip after generation.
 for i=#ridges,1,-1 do
  local p=ridges[i]
  local cut=p.x+p.r>6200 and p.z-p.r< -6200
  if p.x>1600 and p.z< -4200 then
   for _,s in mineral.parts do
    local dx,dz=p.x-s.x,p.z-s.z
    local t=math.clamp(dx*s.dx+dz*s.dz,0,s.d)
    if (dx-t*s.dx)^2+(dz-t*s.dz)^2<(p.r+40)^2 then cut=true break end
   end
  end
  if cut then table.remove(ridges,i) end
 end
 return {webb=locations[4],mission=locations[2],divide=Highways.divide(roads),fort=locations[6],mineral=mineral,roads=roads,segments=segments,stops=stops,ridges=ridges,wash=wash,
  signs=Highways.directions(roads),banks=banks,fords=fords,excursions=Highways.excursions(roads)}
end
return County
