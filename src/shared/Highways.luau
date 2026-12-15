--!nonstrict
-- Survey controls are authored in county X/Z. All consumers use distances
-- measured along the same pavement, including the return journey.
local Highways={}
local function norm(x,z) return math.sqrt(x*x+z*z) end
local function at(p,d)
 local scale=d/norm(p.x,p.z)
 return {p.x*scale,p.z*scale}
end
local function gate(p) return at(p,norm(p.x,p.z)-95) end
local function path(id,w,points,spoke)
 local r={id=id,w=w,d=0,parts={}}
 local x,z=unpack(points[1])
 local function add(u,v)
  local d=norm(u-x,v-z)
  local s={x=x,z=z,u=u,v=v,dx=(u-x)/d,dz=(v-z)/d,d=d,t=r.d,w=w}
  table.insert(r.parts,s)
  r.d+=d
  x,z=u,v
 end
 -- Keep the approach inside the existing rock cuts at the rail yard.
 local first=if spoke then 2 else 1
 if spoke then add(unpack(points[2])) end
 local function tangent(i)
  local a,b,c=points[math.max(i-1,1)],points[i],points[math.min(i+1,#points)]
  if i==2 and spoke then c=b end
  local u,v=c[1]-a[1],c[2]-a[2]
  local k=norm(u,v)
  return u/k,v/k
 end
 for i=first,#points-1 do
  local a,b=points[i],points[i+1]
  local l=norm(b[1]-a[1],b[2]-a[2])
  local x1,z1=tangent(i)
  local x2,z2=tangent(i+1)
  local n=math.ceil(l/46)
  for j=1,n do
   local t=j/n
   local f=t*t*(3-2*t)
   local g,h=l*t*(1-t)^2,-l*t*t*(1-t)
   add(a[1]*(1-f)+b[1]*f+x1*g+x2*h,a[2]*(1-f)+b[2]*f+z1*g+z2*h)
  end
 end
 return r
end
function Highways.sample(r,t)
 t=math.clamp(t,0,r.d)
 local lo,hi=1,#r.parts
 while lo<hi do
  local m=math.floor((lo+hi+1)/2)
  if r.parts[m].t<=t then lo=m else hi=m-1 end
 end
 local s=r.parts[lo]
 return s.x+(t-s.t)*s.dx,s.z+(t-s.t)*s.dz,s.dx,s.dz
end
function Highways.routes(loc)
 local routes={}
 local function out(i,mid)
  local p=loc[i]
  local d=norm(p.x,p.z)
  local a=if i==5 then {191,102.4} elseif i==8 then {117,93} else at(p,math.max(84,d/20-36))
  local k=800/d
  local points={a,{a[1]*(1-k)+p.x*k,a[2]*(1-k)+p.z*k}}
  for _,q in mid do table.insert(points,q) end
  table.insert(points,gate(p))
  local r=path(i,22,points,true)
  r.from=1
  r.entry=if i==5 or i==8 then 0 else math.max(0,225-norm(unpack(a)))
  -- The last short spur takes walkers to the district. Traffic meets the bypass further out.
  r.spur=at(p,d-28)
  table.insert(routes,r)
 end
 -- Limestone shelf, distribution frontage, airfield flats, petroleum basin.
 out(2,{{-1440,-1060},{-2040,-1160},{-2860,-1030},{-3380,-1470}})
 out(3,{{1270,-1250},{2090,-1670},{2310,-2350},{2850,-2880}})
 out(4,{{-1540,480},{-2170,990},{-3050,1330},{-3870,1230},{-4920,1960}})
 out(5,{{1520,640},{2110,475},{2810,700},{3210,1420},{3800,1620}})
 -- Radar pass, karst rim, drag strip access, mine haul road.
 out(6,{{-285,-1570},{-810,-2400},{-1460,-2990},{-1420,-3900},{-1040,-4630},{-1490,-5310}})
 out(7,{{530,1600},{690,2340},{330,3300},{-70,3930},{270,4730},{950,5420}})
 out(8,{{970,1070},{1250,1400}})
 out(9,{{-1450,-1620},{-2470,-1950},{-3200,-2850},{-4130,-3210},{-4610,-4190}})
 local function connect(a,b,mid,w)
  local points={gate(loc[a])}
  for _,q in mid do table.insert(points,q) end
  table.insert(points,gate(loc[b]))
  local r=path(b,w or 26,points,false)
  r.from=a
  table.insert(routes,r)
 end
 connect(2,9,{{-3780,-2320},{-4290,-2610},{-4960,-3040},{-5140,-4120}})
 connect(9,6,{{-4800,-5590},{-3900,-5380},{-2940,-5540},{-2540,-6040}})
 connect(6,3,{{-900,-6270},{-130,-5900},{450,-5100},{1280,-4740},{2170,-4830},{2700,-4270}})
 connect(3,5,{{3640,-2790},{4270,-2340},{4390,-1330},{3980,-590},{4120,440},{4700,1350}})
 connect(5,7,{{3870,2880},{2940,3150},{2600,4100},{2010,4680},{1610,5570}})
 connect(7,4,{{-230,6050},{-1350,5340},{-2410,5320},{-3260,4760},{-3690,3890},{-4750,3370},{-5560,3130}})
 connect(4,2,{{-5610,1470},{-4910,940},{-4750,30},{-4340,-870}})
 connect(8,5,{{2310,1840},{2900,1710},{3580,2240}},17)
 connect(8,7,{{1770,2410},{1350,3190},{1520,4060},{1210,4730},{1340,5440}},17)
 return routes
end
-- Only sign turns that actually meet at the same gate. A bearing in the
-- driver's frame avoids pointing across the wash toward a distant endpoint.
function Highways.directions(routes)
 local approaches={}
 for i,r in routes do
  for _,forward in {true,false} do
   local gateId=if forward then r.id else r.from
   if gateId==1 then continue end
   local _,_,dx,dz=Highways.sample(r,if forward then r.d else 0)
   if not forward then dx,dz=-dx,-dz end
   local rows={}
   for j,other in routes do
    if j==i or (other.id~=gateId and other.from~=gateId) then continue end
    local out=other.from==gateId
    local _,_,u,v=Highways.sample(other,if out then 0 else other.d)
    if not out then u,v=-u,-v end
    local yaw=math.atan2(dx*v-dz*u,dx*u+dz*v)
    table.insert(rows,{target=if out then other.id else other.from,yaw=yaw,dirt=other.w==17})
   end
   table.sort(rows,function(a,b) return a.yaw<b.yaw end)
   local x,z,ux,uz=Highways.sample(r,if forward then r.d-215 else 215)
   if not forward then ux,uz=-ux,-uz end
   table.insert(approaches,{road=i,gate=gateId,x=x,z=z,dx=ux,dz=uz,rows=rows})
  end
 end
 return approaches
end
function Highways.wash()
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
 return wash
end
-- Both the road and the stream meander. Locate the actual intersection,
-- including the distances along both paths, for the survey and the markers.
function Highways.fords(roads,wash)
 local result={}
 local distance=0
 for i=2,#wash do
  local a,b=wash[i-1],wash[i]
  local dx,dz=b.x-a.x,b.z-a.z
  local len=norm(dx,dz)
  for j,r in roads do
   for _,s in r.parts do
    local x,z=s.x-a.x,s.z-a.z
    if math.abs(x)>len+s.d or math.abs(z)>len+s.d then continue end
    local det=dx*s.dz-dz*s.dx
    if math.abs(det)<.0001 then continue end
    local t=(x*s.dz-z*s.dx)/det
    local u=(x*dz-z*dx)/det
    if t>=0 and t<1 and u>=0 and u<s.d then
     table.insert(result,{x=a.x+dx*t,z=a.z+dz*t,road=j,t=s.t+u,station=distance+len*t,
      width=a.width+(b.width-a.width)*t,sine=math.abs(det)/len})
    end
   end
  end
  distance+=len
 end
 return result
end
-- Secondary sites stay tied to road mileage. They never consume district IDs.
function Highways.excursions(roads)
 local sites={}
 for i,record in {
  {2350,-1,420,"Bell court"},{2830,1,390,"Returns dock"},
  {3730,1,470,"Forced landing"},{3070,1,410,"Tar pits"},
  {4090,-1,450,"Receiver array"},{3790,1,420,"Salt pans"},
  {1270,1,375,"Drive-in"},{4630,1,470,"Ore tipple"},
 } do
  local station,side,d,name=table.unpack(record)
  local x,z,dx,dz=Highways.sample(roads[i],station)
  local nodes={}
  for k=0,16 do
   local t=k/16
   local bend=32*math.sin(math.pi*t)^2*math.sin(math.pi*t*2+i*.77)
   table.insert(nodes,{x=x-dz*d*t*side+dx*bend,z=z+dx*d*t*side+dz*bend})
  end
  table.insert(sites,{name=name,station=station,nodes=nodes,x=nodes[17].x,z=nodes[17].z})
 end
 return sites
end
-- Fort Worth is an exploration destination, independent of claim IDs.
function Highways.mineral()
 return path(10,24,{{2170,-4830},{2570,-5080},{3090,-5150},{3630,-4890},
  {4220,-4930},{4670,-5420},{5030,-5590},{5670,-5450},{6110,-5940},
  {6350,-6250},{6720,-6280},{6900,-6480},{6900,-6800}},false)
end
-- A dry cut through the north face, starting and finishing on the haul road.
-- Only the footpath is carved. No paved road or bridges across the draw.
function Highways.divide(roads)
 local road=roads[10]
 assert(road.from==9 and road.id==6)
 local x,z=Highways.sample(road,1120)
 local u,v=Highways.sample(road,2910)
 return path(6,20,{{x,z},{-4480,-5690},{-4400,-5740},{-4250,-5720},
  {-4090,-5780},{-3950,-5925},{-3760,-5985},{-3540,-5920},{-3330,-5940},
  {-3190,-5830},{-3030,-5820},{-2900,-5740},{u,v}},false)
end
return Highways
