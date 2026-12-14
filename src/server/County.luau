--!nonstrict
-- All coordinates in studs. Road grades and geological setbacks use the same segments.
local County={}
local function length(x,z) return math.sqrt(x*x+z*z) end
local Highways=if script then require(game.ReplicatedStorage.Shared.Highways) else require("../shared/Highways")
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
     table.insert(stops,{x=x,z=z,ax=a,az=b,road=i,t=t,id=district,variant=(j+i)%4})
     break
    end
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
 return {roads=roads,segments=segments,stops=stops,ridges=ridges,wash=wash,signs=Highways.directions(roads)}
end
return County
