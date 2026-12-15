--!native
--!optimize 2
--!nonstrict
local west=if script then require(script.Parent.MapLayout).west else require("./MapLayout").west
-- Northern divide and western districts. Distances are studs. The existing floor
-- supports the roads, so feather the heightfield to zero at every approach.
local P={west=-6656,east=6272,north=-6784,south=3328}
local min,max,abs,sqrt,clamp=math.min,math.max,math.abs,math.sqrt,math.clamp
P.field={west=P.west,east=-4608,north=1280,south=P.south}
P.northSouth=-512
P.ranch={west=-6016,east=-3968,north=-896,south=1664}
local function rim(x,z)
 -- Union of the Fort Phantom belt and the narrower Trinity approach.
 local west=min(x+2688,-128-x,z-P.north,-3072-z)
 local north=min(x+2688,P.east-x,z-P.north,-4096-z)
 local quarry=min(x-P.west,-2304-x,z+6272,-4224-z)
 local mission=min(x+4992,-2688-x,z+3072,P.northSouth-z)
 local field=min(x-P.field.west,P.field.east-x,z-P.field.north,P.field.south-z)
 local link=min(x-P.ranch.west,P.ranch.east-x,z-P.ranch.north,P.ranch.south-z)
 return max(west,north,quarry,mission,field,link)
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
-- Rust-Maw sits on the floor of a cut through sandstone beds. The west
-- draw is a second way down from the rim to the mill. Its invert stays
-- at grade through the two higher benches.
function P.draw(x)
 local t=math.clamp((-x-5750)/900,0,1)
 return -5268+119*math.sin(t*6.5)-58*math.sin(t*10.2)
end
local function quarry(x,z,fold,fine,grain,broad,crest,gap,border)
 local dx,dz=x+5600,z+5200
 local radius=sqrt(dx*dx*.81+dz*dz*1.14)
 local bed=abs(z-P.draw(x))
 local cut=if dx<0 then ease((bed-17)/103) else 1
 local edge=radius+fold*58+fine*14
 local step=ease((edge-252)/51)*26+ease((edge-394)/48)*31+ease((edge-610)/72)*38
 local talus=17*ease((edge-194)/232)*(1-ease((edge-399)/188))
 local spur=ease((-dx+dz*.38+135)/520)
 local bench=step*(.39+spur*.58)+talus+crest*.55
 local slope=max(0,bench+fold*11+broad*12+fine*3+grain)
 local h=slope*cut*ease((radius-220)/56)*ease(gap/79)*ease(border/154)
 local band=(h+fold*12+fine*5+grain*2)%31
 local surface=if bed<23 and dx<0 then 2 elseif h<6 then 1
  elseif band<5 then 4 elseif band<9 and fine<.18 then 5 elseif band>26 and fold>.12 then 7 else 6
 return h,surface
end
-- A runoff channel curls around the western side of the mission bluff.
-- Keep the gravel bed low enough to reach the main wash near the first ford.
function P.arroyo(z)
 local t=clamp((z+3000)/1870,0,1)
 return -4470+260*t+90*math.sin(11*t)+53*math.sin(23*t)
end
local function breaks(x,z,gap,crest,broad,fold,fine,grain,border)
 local dx=x-P.arroyo(z)
 local channel=abs(dx)
 local terrace=ease((channel-16-fold*10)/72)
 local shoulder=dx+fold*49+fine*11
 local bluff=ease((shoulder-86)/32)*(1-ease((shoulder-206)/95))
 local ramp=1-ease(abs(z+1820+fold*31)/164)
 local chalk=bluff*(1-.84*ramp)*ease((-z-1220)/370)
 local pasture=16+19*broad+10*fold+2*fine
 local rise=max(0,pasture+crest*.74+chalk*56+grain)
 local h=rise*ease(border/115)*ease(gap/76)*terrace
 local ledge=(h+fold*8+fine*4)%21
 local m=if h<4 then 1 elseif chalk>.28 and ledge<11 then 4
  elseif channel<70 then 7 elseif h<18 then 3 elseif ledge<4 then 5 else 6
 return h,m
end
-- Two low prairie ridges enclose the airfield. A winding runoff swale
-- descends past the east fence, leaving views to the old control tower.
function P.swale(z)
 return -5420+94*math.sin(z/170)+37*math.sin(z/71)
end
local function pasture(x,z,gap,crest,broad,fold,fine,grain,border)
 local creek=abs(x-P.swale(z))
 local waterway=ease((creek-14)/85)
 local terrace=ease((abs(z-2400+fold*157)-335)/115)
 local hummock=abs(math.noise(x/147,z/106,5.47)+fine*.22)
 local rise=max(0,11+broad*20+fold*7+fine*2+grain+crest*.71)
 -- A notch and a lower saddle split the western limestone scarp. Keep
 -- its tallest face beyond the hangars, visible across the runway.
 local scarp=-x-6300+fold*50+fine*14+math.sin(z/84)*47
 local notch=ease((abs(z-2310+fold*45)-24)/119)
 local cap=ease((scarp-30)/91)*60+ease((scarp-136)/43)*34
 local lee=cap*(.09+.91*notch)*ease((850-abs(z-2450))/315)
 -- Vary the edge of the prepared apron without lifting the flat pad.
 local apron=1-ease((abs(x+6080)-284)/150)
 local margin=apron*(1-ease((abs(z-2400)-170)/105))
 local fringe=margin*max(0,12+32*fold+16*fine+grain*5)
 gap=max(0,gap-fringe)
 local h=(rise+terrace*(22+hummock*21)+lee)*waterway*ease(border/141)*ease(gap/(65+fold*23))
 if lee>18 and h>21 then
  local band=(h+fold*7+fine*3)%21
  return h,if band<4 then 4 elseif band<8 then 7 else 6
 end
 local m=if h<4 then 1 elseif creek<78 then 7 elseif h<14+fine*9 then 3
  elseif terrace>.4 and (h+fine*6)%20<6 then 4 elseif fold>.23 then 5 else 6
 return h,m
end
-- The ranch road threads the east face of a broken cuesta. A low
-- cross-cut near the cattle pens opens the view to the dry western fork.
local function westRelief(x,z,h,m,gap,broad,fold,fine,grain)
 local b=west.bounds
 local edge=min(x-b[1],z-b[2],b[3]-x,b[4]-z)
 if edge<=0 then return h,m end
 local mask=ease((edge+fold*54+fine*20)/164)*ease(edge/64)*ease(gap/70)
 local u=x+53*fold+12*fine
 local v=z+63*broad+9*fine
 local noise=math.noise
 local fan=noise(u/117,v/135,6.1)+.47*noise(u/53,v/61,7.2)+.21*noise(u/22,v/27,9.5)
 local run=abs(noise(u/96,v/152,1.7))
 local spine=1-run
 spine=spine*spine
 local fracture=abs(noise(u/46,v/72,4.8))
 local rib=spine+.5*min(1,2*spine)*(1-fracture)^2
 local rise=0
 for _,p in west.ribs do
  local dx,dz=u-p.x,v-p.z
  local r=sqrt(((dx+p.skew*dz)/p.rx)^2+((dz-p.skew*dx)/p.rz)^2)+fan*.19
  if r<1.43 then
   -- Stepped caprock above a broad apron of fallen scree.
   local body=.37*ease((1.43-r)/.86)+.47*ease((.97-r)/.23)+.16*ease((.64-r)/.13)
   -- Deep, branching cuts end in gentler fans below the caprock.
   local fork=fracture
   local gully=(1-ease(run/.13))*(.62+.38*(1-ease(fork/.23)))
   local face=ease((r-.36)/.31)*(1-ease((r-1.18)/.25))
   local detritus=ease((r-.94)/.24)*(1-ease((r-1.18)/.22))
   local shelf=body*(p.top+fan*18+20*(rib-1)-gully*face*46)
   rise=max(rise,shelf+detritus*(6+fan*6+fine*4))
  end
 end
 local relief=max(h+fan*12+(rib-.96)*9,rise)
 local bed=relief+fold*6+broad*11
 local f=bed%17
 local ledge=17*ease((f-5)/7)-f
 local target=relief+ledge*(.46+.26*ease((run-.05)/.22))+fine*2+grain
 local c=west.crater
 local dx,dz=x-c.x,z-c.z
 local r=sqrt(dx*dx+dz*dz)/c.radius+fine*.055+fold*.08
 local ash=false
 if r<1.65 then
  local breach=ease((dx-20)/65)*(1-ease(abs(dz+16)/51))
  -- Wind-scoured notches split the rim. Leave both authored ramps below.
  local notch=ease((r-.53)/.42)*(1-ease(abs(fan+.24*fold)/.16))
  local lip=c.lip+fan*17+grain*3-35*breach-notch*16
  local bowl=c.floor+(lip-c.floor)*min(1,r*r)+fine*3
  target=bowl+(target-bowl)*ease((r-1)/.65)
  ash=r<.68+grain*.14
 end
 if abs(dx)<226 and abs(dz)<226 then
  -- Two slumped sections of the ejecta rim, with the lower one facing
  -- the ranch road. A 20-stud core stays independent of voxel noise.
  for _,exit in c.exits do
   local t=dx*exit.dx+dz*exit.dz
   local distance=abs(dx*exit.dz-dz*exit.dx)
   if t>=0 and t<217 and distance<58 then
    local cut=ease((58-distance)/48)*ease((217-t)/66)*ease(t/23)
    local ramp=c.floor+exit.rise*ease(t/132)+grain*.75
    target+=cut*(ramp-target)
   end
  end
 end
 h=max(0,h+(target-h)*mask)
 local exposed=mask>.38+fine*.34+grain*.12
 if exposed then
  if ash then m=8
  elseif r<1.13 then m=if r<.87 then 7 else 6
  elseif rise>37 then m=if f<4+fine*2 then 4 else 6
  else m=if fan+grain*.45>.17 then 1 elseif rib>1.18 then 2 else 3 end
 end
 return h,m,exposed
end
local function ranch(x,z,gap,crest,broad,fold,fine,grain,border)
 local t=ease((z+512)/1792)
 local h1,m1=breaks(x,z,gap,crest,broad,fold,fine,grain,border)
 local h2,m2=pasture(x,z,gap,crest,broad,fold,fine,grain,border)
 local axis=x+5100+z*.23+math.sin(z/166)*93+fold*60
 local bluff=ease((axis+315)/230)*(1-ease((axis-18)/71))
 local cleft=ease((abs(z-302+fold*67+fine*18)-28)/142)
 local height=bluff*cleft*(64+fine*8+broad*21)
 local h=h1+(h2-h1)*t+height*(4*t*(1-t))*ease(border/136)*ease(gap/80)
 local m=if t<.5+fold*.25+broad*.35 then m1 else m2
 if height>25 and h>18 then
  local bed=(h+fold*11+fine*3)%19
  m=if bed<4 then 4 elseif bed<8 then 7 else 6
 end
 return westRelief(x,z,h,m,gap,broad,fold,fine,grain)
end
function P.prepare(plan)
 local lines,peaks={},{}
 -- Leave the new radar court level. Taper into the gullies beyond its fence.
 local field=plan.webb
 line(lines,field.x-222,field.z-9,field.x+60,field.z-9,141)
 local mission=plan.mission
 line(lines,mission.x,mission.z-82,mission.x,mission.z+10,103)
 local site=plan.fort
 line(lines,site.x-105,site.z-97,site.x+90,site.z-97,66)
 line(lines,site.x,site.z-80,site.x,site.z+8,80)
 local crossing=plan.fords[1]
 for i=2,#plan.wash do
  local a,b=plan.wash[i-1],plan.wash[i]
  line(lines,a.x,a.z,b.x,b.z,max(a.width,b.width)/2+12)
  lines[#lines].wash=true
 end
 for _,a in plan.divide.parts do line(lines,a.x,a.z,a.u,a.v,10) end
 for _,a in plan.mineral.parts do
  line(lines,a.x,a.z,a.u,a.v,a.w/2+8)
 end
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
 -- Bucket once instead of testing every county segment on every tile.
 -- A tile samples at most 64 studs from its center. Keep the original
 -- corridor margins so shared boundary samples see the same candidates.
 local buckets={}
 for _,a in lines do
  local pad=160+a.w
  for i=math.floor((min(a.x,a.u)-pad)/128),math.floor((max(a.x,a.u)+pad)/128) do
   for j=math.floor((min(a.z,a.v)-pad)/128),math.floor((max(a.z,a.v)+pad)/128) do
    -- Discard distant diagonal segments once per tile. The farthest
    -- corner is 90.51 studs from center. At 80 studs relief is unmasked.
    local dx,dz=128*i+64-a.x,128*j+64-a.z
    local along=clamp(dx*a.dx+dz*a.dz,0,a.d)
    if (dx-a.dx*along)^2+(dz-a.dz*along)^2>(a.w+171)^2 then continue end
    local key=i*256+j
    local bucket=buckets[key]
    if not bucket then bucket={} buckets[key]=bucket end
    table.insert(bucket,a)
   end
  end
 end
 local empty={}
 return function(cx,cz)
  local margin=rim(cx,cz)
  if margin<=-64 then return function() return 0,0 end end
  local corridors=buckets[math.floor(cx/128)*256+math.floor(cz/128)] or empty
  local ford=(cx-crossing.x)^2+(cz-crossing.z)^2<690^2
  local hills={}
  for _,p in peaks do
   if (p.x-cx)^2+(p.z-cz)^2<(p.r*1.7+120)^2 then table.insert(hills,p) end
  end
  return function(x,z)
   -- Each rectangle distance changes by at most 64 within a tile.
   local border=if margin>=218 then 154 else rim(x,z)
   if border<=0 then return 0,0 end
   local gap,beach=80,80
   for _,a in corridors do
    local dx,dz=x-a.x,z-a.z
    local t=clamp(dx*a.dx+dz*a.dz,0,a.d)
    local d2=(dx-a.dx*t)^2+(dz-a.dz*t)^2
    if d2<=a.w*a.w then return 0,0 end
    if ford and a.wash then beach=min(beach,sqrt(d2)-a.w) end
    if d2<(gap+a.w)^2 then gap=sqrt(d2)-a.w end
   end
   local noise=math.noise
   local broad=noise(x/252,z/290,5.31)
   local fold=noise(x/85,z/97,3.1)
   local fine=noise(x/19,z/24,7.3)
   local grain=noise(x/8,z/9,1.33)
   local crest=0
   for _,p in hills do
    if p.h<=crest then continue end
    local dx,dz=x-p.x,z-p.z
    local u=(dx*p.c-dz*p.s)/p.r
    local v=(dx*p.s+dz*p.c)/p.r
    local radius=sqrt(u*u*.65+v*v*1.39)+fold*.22+fine*.085+grain*.028
    if radius>=1.26 then continue end
    local shelf=ease((.67-radius+fold*.16)/.33)
    local fan=ease((1.26-radius)/1.13)
    -- Keep the original outer radius. Incise the shoulder and cant the crown.
    local chute=1-ease(abs(fold+.19*fine)/.095)
    local scour=chute*ease((radius-.18)/.36)*.23
    local tilt=.94+.06*clamp(u*1.6+2*broad,-1,1)
    crest=max(crest,p.h*(fan*.62+shelf*.38)*tilt*(1-scour))
   end
   if z>=1280 then return pasture(x,z,gap,crest,broad,fold,fine,grain,border) end
   if z> -512 then return ranch(x,z,gap,crest,broad,fold,fine,grain,border) end
   if z>=-3072 then
    local h,m=breaks(x,z,gap,crest,broad,fold,fine,grain,border)
    if ford and beach<80 then
     -- Scalloped chalk bluffs above the flood line. Drop to a gravel
     -- shelf at the bend, keeping the grade mask for all three exits.
     local dist=sqrt((x-crossing.x)^2+(z-crossing.z)^2)
     local toe=beach+fold*21+fine*8
     local scour=ease((abs(math.noise(x/93,z/78,3.61))-.03)/.29)
     local lip=ease((toe-1)/21)*(1-ease((toe-26)/49))
     local height=lip*(10+scour*14+fine*4+grain)*ease(gap/23)
      *ease((555-dist)/155)*ease((80-beach)/18)
      *ease((abs(x-P.arroyo(z))-12)/46)*ease(border/90)
     h+=height
     if height>2 then m=if h<7 then 2 elseif (h+fold*6+fine*2)%11<4 then 4 else 6 end
    end
    return h,m
   end
   if x<=-4608 then return quarry(x,z,fold,fine,grain,broad,crest,gap,border) end
   -- Only the northern belt uses this tributary and prairie base.
   local bed=abs(x+1740+132*math.sin(z/188)+fold*30+fine*6)
   local drain=ease((bed-9)/56)
   local base=max(2,17+26*broad+9*fold+fine*2)
   local runoff=1-ease(abs(noise(x/125+fold*.23,z/172,11.4))/.12)
   -- The divide drops east into branching prairie gullies. Keep a
   -- saddle towards Wattz and open out to low terraces in the east.
   local transition=ease((x-80)/1200)
   local valley=abs(z+5520+math.sin(x/350)*270+fold*86)
   local spur=ease((x-1050)/850)*(1-ease((x-3950)/1650))
   local saddle=ease((valley-27)/145)
   local prairie=base*.68+spur*(36+fold*42)+crest*.86
   local relief=((1-transition)*(base+crest)*drain+transition*prairie*(.13+.87*saddle))*(1-.28*runoff)
   local layer=relief%16
   local high=relief+(ease((layer-5)/6)*16-layer)*.32+grain*.94+fine*1.6
   local h=max(0,high)*ease(border/135)*ease(gap/(63+fold*34+fine*15))
   local band=(h+fold*4+fine)%23
   local surface=if (transition>.5 and valley<36+fine*12) or bed<38+fine*9 then 2 elseif h<5 or (crest<7 and fold>.04) then 1
    elseif crest<13 then 3 elseif band<4 then 4 elseif band<11 then 5 else 6
   if x< -2688 then
    -- Blend the mined terraces into Phantom limestone across the full
    -- divide. The two headlands are separated by a natural saddle.
    local west,stone=quarry(x,z,fold,fine,grain,broad,crest,gap,border)
    local t=ease((x+4608)/1920)
    local shoulder=abs(z+5700+math.sin(x/176)*70+fold*41)
    local spur=(1-ease(shoulder/270))*ease((abs(x+3620)-65)/270)
    h=west*(1-t)+h*t+4*t*(1-t)*spur*65*ease(gap/78)*ease(border/144)
    if t<.5 then surface=stone end
    if h>25 and spur>.4 then surface=if (h+fold*13+fine*6)%23<5 then 4 else 6 end
   end
   return h,surface
  end
 end
end
-- Evaluate exposed strata at the voxel center. Match the warped drainage
-- field in westRelief so the pale layer thins under runoff and disappears
-- at the bottom of a cut. Never displace terrain or the two exit ramps.
function P.bed(x,z,y)
 local seam=(y+x/236-z/184)%19
 if seam<1.6 then return 3 end
 if seam>16.6 then return 7 end
 if seam<7 or seam>11 then return 6 end
 local noise=math.noise
 local fold=noise(x/85,z/97,3.1)
 local fine=noise(x/19,z/24,7.3)
 local u=x+53*fold+12*fine
 local v=z+63*noise(x/252,z/290,5.31)+9*fine
 local drainage=abs(noise(u/96,v/152,1.7))
 -- The same inclined bed lenses out along the strike, including on dry faces.
 local lens=ease((noise(u/153,v/89,9.7)+.16)/.31)
 local thickness=ease((drainage-.055)/.24)*(.93+.39*fold)*(.18+.82*lens)
 if abs(seam-9-.68*fold-.21*fine)<thickness then return 2 end
 return 6
end
local function write(terrain,bounds,tile,name)
 local V=Vector3.new
 local M=Enum.Material
 local palette={M.Sand,M.Mud,M.Ground,M.Limestone,M.Rock,M.Sandstone,M.Slate,M.Basalt}
 local peak,filled=0,0
 local sampleSeconds,packSeconds,writeSeconds,tiles=0,0,0,0
 -- WriteVoxels copies numeric values before returning. Unmodified
 -- interior and air rows can share the same immutable table.
 local solid=table.freeze(table.create(32,1))
 local empty=table.freeze(table.create(32,0))
 local rock=table.freeze(table.create(32,M.Sandstone))
 local sand=table.freeze(table.create(32,M.Sand))
 local heights,colors,low,high,stone={},{},{},{},{}
 local detailed=0
 for i=1,32 do heights[i]=table.create(32) colors[i]=table.create(32) stone[i]=table.create(32) end
 for x=bounds.west,bounds.east-128,128 do
  if x%1024==0 then task.wait() end
  for z=bounds.north,bounds.south-128,128 do
   if bounds==P and rim(x+64,z+64)<=0 then continue end
   local began=os.clock()
   local sample=tile(x+64,z+64)
   local b=west.bounds
   local layered=x>=b[1] and x<b[3] and z>=b[2] and z<b[4]
   local top=0
   for i=1,32 do
    local row,col=heights[i],colors[i]
    local lo,hi=math.huge,0
    for k=1,32 do
     local h,s,exposed=sample(x+4*i-2,z+4*k-2)
     if layered then stone[i][k]=exposed end
     -- A continuous buried layer prevents a vertical voxel lip where
     -- sand meets the lower, drivable stone course.
     row[k]=h/4-.56 col[k]=palette[s] or M.Sand
     lo=min(lo,h) hi=max(hi,h)
     if h>2 then filled+=1 end
    end
    low[i]=lo/4-.56 high[i]=hi/4-.56 top=max(top,hi)
   end
   if layered then
    detailed+=1
    -- Reuse voxel heights for slope. One-sided derivatives at the
    -- perimeter avoid sampling a neighbor with this tile's road mask.
    for i=1,32 do
     local l,r=max(1,i-2),min(32,i+2)
     for k=1,32 do
      if not stone[i][k] or heights[i][k]<1 or colors[i][k]==M.Basalt then continue end
      local a,d=max(1,k-2),min(32,k+2)
      local sx=(heights[r][k]-heights[l][k])/(r-l)
      local sz=(heights[i][d]-heights[i][a])/(d-a)
      local grade=sx*sx+sz*sz
      if grade>1.15^2 then colors[i][k]=M.Sandstone
      elseif grade>.55^2 then
       colors[i][k]=if heights[i][k]<10 then M.Slate else M.Sandstone
      end
     end
    end
   end
   local sampled=os.clock()
   sampleSeconds+=sampled-began
   peak=max(peak,top)
   local height=math.ceil(top/4)
   local mats,density={},{}
   for i=1,32 do
    local a,b=table.create(height+2,rock),table.create(height+2,empty)
    local row,col=heights[i],colors[i]
    a[1],a[2],b[1]=sand,sand,solid
    if low[i]>=0 then b[2]=solid else
     local base=table.create(32)
     for k=1,32 do base[k]=clamp(1+row[k],.44,1) end
     b[2]=base
    end
    local buried=math.max(0,math.floor(low[i]-.9))
    for y=1,buried do b[y+2]=solid end
    for y=buried+1,math.ceil(high[i]) do
     local material=table.create(32,M.Sandstone)
     local fill=table.create(32,0)
     for k=1,32 do
      local d=row[k]-y+1
      if d>0 then
       fill[k]=min(1,d)
       if d<1.9 then
        local surface=col[k]
        if layered and stone[i][k] and (surface==M.Sandstone or surface==M.Limestone) then
         -- Dip these beds northeast in world space. Continue each seam
         -- through the exposed face instead of painting a column solid.
         surface=palette[P.bed(x+i*4-2,z+k*4-2,y)]
        end
        material[k]=surface
       end
      end
     end
     a[y+2]=material b[y+2]=fill
    end
    mats[i]=a density[i]=b
   end
   local packed=os.clock()
   packSeconds+=packed-sampled
   terrain:WriteVoxels(Region3.new(V(x,-8,z),V(x+128,height*4,z+128)),4,mats,density)
   writeSeconds+=os.clock()-packed
   tiles+=1
   if detailed==4 then detailed=0 task.wait() end
  end
 end
 terrain:SetAttribute(name.."Tiles",tiles)
 terrain:SetAttribute(name.."Sampling",sampleSeconds)
 terrain:SetAttribute(name.."Packing",packSeconds)
 terrain:SetAttribute(name.."Writing",writeSeconds)
 terrain:SetAttribute(name.."Peak",peak)
 terrain:SetAttribute(name.."Columns",filled)
end
-- Broken limestone cuestas above the Trinity industrial basin.
P.resort={west=6272,east=7936,north=-7936,south=-6272}
function P.resortTile(plan)
 local b=P.resort
 return function(cx,cz)
  local links={}
  for _,s in plan.mineral.parts do
   if abs(cx-s.x)<220+s.d and abs(cz-s.z)<220+s.d then table.insert(links,s) end
  end
  return function(x,z)
   local edge=min(x-b.west,b.east-x,z-b.north,b.south-z)
   -- Let wind-blown fans run in between blocks at the edge of town.
   local east,north=abs(x-6900),abs(z+6900)
   local gap=max(east,north)-130
   if gap>0 then
    local axis=min(east,north)
    if axis<345 then
     local street=math.min(axis,abs(axis-260))
     gap=min(gap,max(street-20,max(east,north)-426))
    end
   end
   if gap<=0 then return 0,0 end
   for _,s in links do
    local dx,dz=x-s.x,z-s.z
    local t=clamp(dx*s.dx+dz*s.dz,0,s.d)
    gap=min(gap,sqrt((dx-t*s.dx)^2+(dz-t*s.dz)^2)-24)
   end
   if gap<=0 then return 0,0 end
   local fold=math.noise(x/165,z/180,2.7)
   local cut=math.noise(x/55,z/71,1.3)
   local grit=math.noise(x/17,z/22,7.7)
   -- A slanted fold through the north ridge, with two switchback gullies.
   local spur=math.sin((x+z)/118)*49+math.sin(z/83)*23
   local scarp=max(x-7440+spur,-z-7460+math.sin(x/132)*68)+fold*165+cut*27+grit*6
   local channel=abs(x-7060+155*math.sin(z/152)+fold*80)
   local bench=51*ease((6530-x+fold*128)/115)*ease((-z-6540)/300)
   local wash=ease(abs(math.noise(x/225+cut*.1,z/250,4.7))/.19)
   local h=(27+fold*42+cut*11+grit*3+85*ease(scarp/73)+54*ease((scarp-126)/75)+bench)
    *(.28+.72*ease((channel-12)/86))
    *(.42+.58*wash)*ease(edge/140)*ease(gap/104)
   local band=(h+grit*4+cut*9)%26
   return max(0,h),if h<4 and channel<23 then 2 elseif h<10+cut*7 then 1
    elseif h<25+grit*12 then 3 elseif band<7 then 4 elseif band<12 then 5 else 6
  end
 end
end
function P.write(terrain,plan)
 local began=os.clock()
 write(terrain,P,P.prepare(plan),"Phantom")
 write(terrain,P.resort,P.resortTile(plan),"Resort")
 terrain:SetAttribute("DistrictWriteSeconds",os.clock()-began)
end
return P
