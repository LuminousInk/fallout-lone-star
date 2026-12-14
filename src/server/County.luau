--!nonstrict
-- All coordinates in studs. Road grades and geological setbacks use the same segments.
local County={}
local function length(x,z) return math.sqrt(x*x+z*z) end
local function inset(p,d)
 local k=1-d/length(p.x,p.z)
 return p.x*k,p.z*k
end
function County.plan(locations)
 local roads,stops,ridges={},{},{}
 -- A seasonal tributary drains the western limestone into the southern flats.
 -- Keep a passable gravel route through each bend at county road grade.
 local wash={}
 local knots={{-8060,-2390},{-6950,-1350},{-5580,-1900},{-4640,-1210},
  {-3470,-720},{-2890,450},{-3160,1400},{-2100,2240},{-1480,3310},
  {-430,3840},{-660,4870},{310,5560},{-220,6880},{450,8050}}
 for i=1,#knots-1 do
  local a,b,c,d=knots[math.max(1,i-1)],knots[i],knots[i+1],knots[math.min(#knots,i+2)]
  for step=0,15 do
   local t=step/16
   local function spline(k)
    return b[k]+.5*t*((c[k]-a[k])+t*((2*a[k]-5*b[k]+4*c[k]-d[k])+t*(3*(b[k]-c[k])+d[k]-a[k])))
   end
   local u=i+t
   table.insert(wash,{x=spline(1)+32*math.sin(u*9),z=spline(2)+25*math.sin(u*7),
    width=64+19*math.sin(u*3)+11*math.sin(u*13)})
  end
 end
 local function road(id,x,z,u,v,w)
  local d=length(u-x,v-z)
  table.insert(roads,{id=id,x=x,z=z,u=u,v=v,w=w,d=d,dx=(u-x)/d,dz=(v-z)/d})
 end
 for i=2,9 do
  local p=locations[i]
  local x,z=inset(p,length(p.x,p.z)-math.max(84,length(p.x,p.z)/20-36))
  if i==5 then x,z=191,102.4 elseif i==8 then x,z=117,93 end
  local u,v=inset(p,28)
  road(i,x,z,u,v,22)
 end
 local function join(a,b,w)
  local x,z=inset(locations[a],95)
  local u,v=inset(locations[b],95)
  road(b,x,z,u,v,w)
 end
 local rim={2,9,6,3,5,7,4,2}
 for i=2,#rim do join(rim[i-1],rim[i],26) end
 -- The old drag strip is a crossroads between the oil belt and the karst basin.
 join(8,5,17)
 join(8,7,17)
 local function clear(x,z,r)
  if length(x,z)<820+r or math.max(math.abs(x),math.abs(z))+r>8150 then return false end
  for _,p in locations do if length(p.x-x,p.z-z)<215+r then return false end end
  for _,s in roads do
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
   local a,b=s.x+t*s.dx,s.z+t*s.dz
   for _,k in {1,-1,1.6,-1.6} do
    local offset=k*(if (i+j)%2==0 then 101 else -101)
    local x,z=a+s.dz*offset,b-s.dx*offset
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
   ridge(s.x+s.dx*t+s.dz*offset,s.z+s.dz*t-s.dx*offset,r,math.atan2(-s.dz,s.dx)+rand()*.46)
  end
 end
 return {roads=roads,stops=stops,ridges=ridges,wash=wash}
end
return County
