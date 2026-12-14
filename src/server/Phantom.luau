--!nonstrict
-- Fort Phantom test catchment. Distances are studs. The existing floor
-- supports the roads, so feather the heightfield to zero at every approach.
local P={west=-2304,east=-128,north=-5504,south=-3072}
local min,max,abs,sqrt,clamp=math.min,math.max,math.abs,math.sqrt,math.clamp
local function rim(x,z)
 return min(x-P.west,P.east-x,z-P.north,P.south-z)
end
function P.contains(p)
 return rim(p.x,p.z)>p.r*.6
end
local function ease(t)
 t=clamp(t,0,1)
 return t*t*(3-2*t)
end
local function line(lines,x,z,u,v,w)
 local d=sqrt((u-x)^2+(v-z)^2)
 if d<.01 then return end
 table.insert(lines,{x=x,z=z,u=u,v=v,dx=(u-x)/d,dz=(v-z)/d,d=d,w=w})
end
function P.prepare(plan)
 local lines,peaks={},{}
 for _,a in plan.segments do
  line(lines,a.x,a.z,a.u,a.v,a.w/2+5)
 end
 for _,r in plan.roads do
  if r.spur then
   local a=r.parts[#r.parts]
   line(lines,a.u,a.v,r.spur[1],r.spur[2],r.w/2+10)
  end
 end
 for _,p in plan.stops do
  line(lines,p.x,p.z,p.ax,p.az,18)
  line(lines,p.x,p.z,p.x+1,p.z,51)
 end
 for _,p in plan.excursions do
  line(lines,p.x,p.z,p.x+1,p.z,103)
  for i=2,#p.nodes do
   local a,b=p.nodes[i-1],p.nodes[i]
   line(lines,a.x,a.z,b.x,b.z,24)
  end
 end
 for _,p in plan.ridges do
  if P.contains(p) then
   table.insert(peaks,{x=p.x,z=p.z,c=math.cos(p.yaw),s=math.sin(p.yaw),r=p.r,h=p.h})
  end
 end
 return function(cx,cz)
  local corridors,hills={},{}
  for _,a in lines do
   local pad=160+a.w
   if cx>min(a.x,a.u)-pad and cx<max(a.x,a.u)+pad and cz>min(a.z,a.v)-pad and cz<max(a.z,a.v)+pad then
    table.insert(corridors,a)
   end
  end
  for _,p in peaks do
   if (p.x-cx)^2+(p.z-cz)^2<(p.r*1.7+120)^2 then table.insert(hills,p) end
  end
  return function(x,z)
   local gap=80
   for _,a in corridors do
    local dx,dz=x-a.x,z-a.z
    local t=clamp(dx*a.dx+dz*a.dz,0,a.d)
    gap=min(gap,sqrt((dx-a.dx*t)^2+(dz-a.dz*t)^2)-a.w)
   end
   if gap<=0 then return 0,0 end
   local noise=math.noise
   local broad=noise(x/252,z/290,5.31)
   local fold=noise(x/85,z/97,3.1)
   local fine=noise(x/19,z/24,7.3)
   local grain=noise(x/8,z/9,1.33)
   -- A dry tributary winds down the western flank and cuts through
   -- the smaller fans. The inside banks remain walkable.
   local bed=abs(x+1740+132*math.sin(z/188)+fold*30+fine*6)
   local drain=ease((bed-9)/56)
   local base=max(2,17+26*broad+9*fold+fine*2)
   local crest=0
   for _,p in hills do
    local dx,dz=x-p.x,z-p.z
    local u=(dx*p.c-dz*p.s)/p.r
    local v=(dx*p.s+dz*p.c)/p.r
    local radius=sqrt(u*u*.65+v*v*1.39)+fold*.22+fine*.085+grain*.028
    local shelf=ease((.68-radius)/.26)
    local fan=ease((1.26-radius)/1.13)
    crest=max(crest,p.h*(fan*.62+shelf*.38))
   end
   local runoff=1-ease(abs(noise(x/125+fold*.23,z/172,11.4))/.12)
   local relief=(base+crest)*(1-.28*runoff)*drain
   local layer=relief%16
   local high=relief+(ease((layer-5)/6)*16-layer)*.32+grain*.94+fine*1.6
   local h=max(0,high)*ease(rim(x,z)/135)*ease(gap/(63+fold*34+fine*15))
   local band=(h+fold*4+fine)%23
   local surface=if bed<38+fine*9 then 2 elseif h<5 or (crest<7 and fold>.04) then 1
    elseif crest<13 then 3 elseif band<4 then 4 elseif band<11 then 5 else 6
   return h,surface
  end
 end
end
function P.write(terrain,plan)
 local tile=P.prepare(plan)
 local V=Vector3.new
 local M=Enum.Material
 local palette={M.Sand,M.Pebble,M.Ground,M.Limestone,M.Rock,M.Sandstone}
 local peak,filled=0,0
 for x=P.west,P.east-128,128 do
  for z=P.north,P.south-128,128 do
   local sample=tile(x+64,z+64)
   local heights,colors,top={},{},0
   for i=1,32 do
    local row,col={},{}
    for k=1,32 do
     local h,s=sample(x+4*i-2,z+4*k-2)
     -- A continuous buried layer prevents a vertical voxel lip where
     -- sand meets the lower, drivable stone course.
     row[k]=max(0,h/4-.56) col[k]=palette[s] or M.Sand
     top=max(top,h)
     if h>2 then filled+=1 end
    end
    heights[i]=row colors[i]=col
   end
   peak=max(peak,top)
   local height=math.ceil(top/4)
   local mats,density={},{}
   for i=1,32 do
    local a,b={table.create(32,M.Sand),table.create(32,M.Sand)},{table.create(32,1),{}}
    for k=1,32 do b[2][k]=min(1,.44+heights[i][k]*4) end
    for y=1,height do
     local material=table.create(32,M.Sandstone)
     local fill=table.create(32,0)
     for k=1,32 do
      local d=heights[i][k]-y+1
      if d>0 then
       fill[k]=min(1,d)
       if d<1.9 then material[k]=colors[i][k] end
      end
     end
     a[y+2]=material b[y+2]=fill
    end
    mats[i]=a density[i]=b
   end
   terrain:WriteVoxels(Region3.new(V(x,-8,z),V(x+128,height*4,z+128)),4,mats,density)
  end
 end
 terrain:SetAttribute("PhantomPeak",peak)
 terrain:SetAttribute("PhantomColumns",filled)
end
return P
