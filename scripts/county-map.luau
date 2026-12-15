-- Run from the repository root with .tools/luau.exe scripts/county-map.luau
local locations=require("../src/shared/Catalog").locations
local p=require("../src/server/County").plan(locations)
local function emit(template,...)
 print(string.format(template,...))
end
print([[<svg xmlns="http://www.w3.org/2000/svg" width="1280" height="1420" viewBox="0 0 1280 1420">
<rect width="1280" height="1420" fill="#172528"/>
<g font-family="Consolas,monospace" fill="#f5e5bc">
<text x="54" y="77" font-size="44" font-weight="bold">BRAZOS SCORCH</text>
<text x="1226" y="74" font-size="20" text-anchor="end">2294  /  COUNTY ROAD SURVEY</text>
<path fill="#283938" d="M55 110H1225V1280H55Z"/>
<g transform="translate(640 695) scale(.0714111328125)">]])
for i=-8192,8192,2048 do
 emit('<path stroke="#40504a" stroke-width="9" d="M%d -8192v16384M-8192 %dh16384"/>',i,i)
end
local terrain=require("../src/server/Phantom")
local tile=terrain.prepare(p)
for x=terrain.west,terrain.east-128,128 do
 for z=terrain.north,terrain.south-128,128 do
  local sample=tile(x+64,z+64)
  for i=16,112,32 do for j=16,112,32 do
   local h=sample(x+i,z+j)
   if h>20 then
    emit('<rect x="%d" y="%d" width="33" height="33" fill="%s"/>',x+i-16,z+j-16,if h>115 then "#ad8250" elseif h>58 then "#766048" elseif h>36 then "#52543e" else "#394939")
   end
  end end
 end
end
for _,q in p.ridges do
 if terrain.contains(q) then continue end
 emit('<ellipse cx="0" cy="0" transform="translate(%d %d) rotate(%d)" rx="%d" ry="%d" fill="%s"/>',q.x,q.z,-math.deg(q.yaw),q.r*.82,q.r*.42,if q.h>95 then "#90714b" elseif q.h>46 then "#6f6147" else "#505541")
end
local bed={}
for i,q in p.wash do
 table.insert(bed,string.format("%d,%d",q.x,q.z))
end
emit('<polyline points="%s" fill="none" stroke="#a99b82" stroke-width="78" stroke-linejoin="round"/>',table.concat(bed," "))
local roads=table.clone(p.roads)
table.insert(roads,p.mineral)
for _,s in roads do
 local points={}
 for _,seg in s.parts do table.insert(points,string.format("%d,%d",seg.x,seg.z)) end
 local last=s.parts[#s.parts]
 table.insert(points,string.format("%d,%d",last.u,last.v))
 emit('<polyline stroke="%s" stroke-width="40" fill="none" stroke-linejoin="round" points="%s"/>',if s.w==17 then "#ff8851" else "#ecd6a3",table.concat(points," "))
end
local draw={}
for _,s in p.divide.parts do table.insert(draw,string.format("%d,%d",s.x,s.z)) end
local endPoint=p.divide.parts[#p.divide.parts]
table.insert(draw,string.format("%d,%d",endPoint.u,endPoint.v))
emit('<polyline stroke="#ffe6a3" stroke-width="24" stroke-dasharray="48 27" fill="none" points="%s"/>',table.concat(draw," "))
for _,s in p.stops do
 emit('<circle cx="%d" cy="%d" r="48" fill="#83e3c5"/>',s.x,s.z)
end
for _,s in p.excursions do
 local points={}
 for _,q in s.nodes do table.insert(points,string.format("%d,%d",q.x,q.z)) end
 emit('<polyline stroke="#ffe6a3" stroke-width="24" stroke-dasharray="48 27" fill="none" points="%s"/>',table.concat(points," "))
 emit('<path transform="translate(%d %d)" d="M0 -96L96 0 0 96 -96 0Z" fill="#172528" stroke="#ffe6a3" stroke-width="28"/>',s.x,s.z)
end
local relief=require("../src/server/Phantom").resortTile(p)
for x=6300,7936,68 do for z=-7900,-6272,68 do
 local h=relief(x,z)(x,z)
 if h>18 then emit('<rect x="%d" y="%d" width="69" height="69" fill="%s"/>',x,z,if h>90 then "#90714b" else "#505541") end
end end
print('<rect x="6460" y="-7340" width="880" height="880" stroke="#e99e60" stroke-width="26" stroke-dasharray="70 40" fill="none"/>')
print('</g><text x="1097" y="271" text-anchor="middle" font-size="21" fill="#ffe6a3">FORT WORTH</text>')
for i,q in p.fords do
 local x,z=640+q.x*1170/16384,695+q.z*1170/16384
 local dx,dz=if i==2 then 39 else -42,if i==2 then 33 else -34
 emit('<path d="M%d %dl%d %d" fill="none" stroke="#85d3e6" stroke-width="2"/>',x,z,dx,dz)
 emit('<circle cx="%d" cy="%d" r="7" fill="#172528" stroke="#85d3e6" stroke-width="3"/>',x,z)
 emit('<text x="%d" y="%d" text-anchor="middle" font-size="20" fill="#85d3e6" stroke="#172528" stroke-width="6" paint-order="stroke">0%d</text>',x+dx,z+dz+5,i)
end
for i,l in locations do
 local x,z=640+l.x*1170/16384,695+l.z*1170/16384
 local shift=({-32,-30,-30,44,-30,-30,48,46,-30})[i]
 emit('<circle cx="%d" cy="%d" r="10" fill="#ffb755" stroke="#172528" stroke-width="4"/>',x,z)
 emit('<text x="%d" y="%d" text-anchor="middle" font-size="22" font-weight="bold" stroke="#172528" stroke-width="8" paint-order="stroke">%s</text>',x,z+shift,string.upper(l.name))
end
print([[<path d="M1199 211v-55l-10 25 10-5 10 5-10-25" stroke="#ecd6a3" stroke-width="3"/><text x="1191" y="234" font-size="20">N</text>
<path d="M91 1213v9h146v-9" fill="none" stroke="#ecd6a3" stroke-width="3"/>
<text x="92" y="1251" font-size="18">2,048 STUDS</text>
<g font-size="19"><text x="55" y="1342" fill="#83e3c5">●  ROADSIDE STOPS</text><text x="360" y="1342" fill="#ff8851">━  I-20 LINKS</text><text x="650" y="1342">━  COUNTY ROADS</text><text x="975" y="1342" fill="#d7ac77">◆  HIGH GROUND</text></g>
<path d="M59 1380h44" stroke="#a99b82" stroke-width="6"/>
<text x="120" y="1387" font-size="18" fill="#d4c9af">SEASONAL WASH</text>
<text x="360" y="1387" font-size="18" fill="#85d3e6">01–03  DRY CROSSINGS</text>
<text x="650" y="1387" font-size="18" fill="#ffe6a3">◇  SIDE TRAILS</text>
</g></svg>]])
