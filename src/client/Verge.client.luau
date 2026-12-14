--!nonstrict
-- Local, noninteractive ground cover. Build only around the camera; the
-- generation seed is geographic so two travelers see the same thickets.
local Run=game:GetService("RunService")
local shared=game:GetService("ReplicatedStorage").Shared
local C=require(shared.Catalog)
local H=require(shared.Highways)
local V,F,A,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local M=Enum.Material
local span=96
local root=Instance.new("Folder")
root.Name="County verge"
root.Parent=workspace
local cells,roads={},{}
local function key(x,z) return x*512+z end
local function index(x,z,u,v,width)
 local dx,dz=u-x,v-z
 local length=math.sqrt(dx*dx+dz*dz)
 local s={x=x,z=z,dx=dx/length,dz=dz/length,d=length,w=width}
 for a=math.floor((math.min(x,u)-width-14)/span),math.floor((math.max(x,u)+width+14)/span) do
  for b=math.floor((math.min(z,v)-width-14)/span),math.floor((math.max(z,v)+width+14)/span) do
   local id=key(a,b)
   roads[id]=roads[id] or {}
   table.insert(roads[id],s)
  end
 end
end
local routes=H.routes(C.locations)
for _,r in routes do
 for _,s in r.parts do index(s.x,s.z,s.u,s.v,s.w/2) end
end
local function indexTrail(nodes,width)
 for j=2,#nodes do
  local a,b=nodes[j-1],nodes[j]
  index(a.x,a.z,b.x,b.z,width or math.max(a.width,b.width)/2)
 end
end
indexTrail(H.wash())
local sites=H.excursions(routes)
for _,s in sites do indexTrail(s.nodes,9) end
local surveyData=workspace:GetAttribute("CountySurvey")
while not surveyData do
 workspace:GetAttributeChangedSignal("CountySurvey"):Wait()
 surveyData=workspace:GetAttribute("CountySurvey")
end
local survey=game:GetService("HttpService"):JSONDecode(surveyData)
for _,s in survey.lots do
 index(s[1],s[2],s[3],s[4],10)
 index(s[1],s[2],s[1]+1,s[2],43)
end
local function clear(id,x,z)
 if x*x+z*z<865^2 or math.max(math.abs(x),math.abs(z))>8180 then return false end
 for _,p in C.locations do if (x-p.x)^2+(z-p.z)^2<125^2 then return false end end
 for _,p in sites do if (x-p.x)^2+(z-p.z)^2<80^2 then return false end end
 if roads[id] then
  for _,s in roads[id] do
   local a,b=x-s.x,z-s.z
   local t=math.clamp(a*s.dx+b*s.dz,0,s.d)
   if (a-s.dx*t)^2+(b-s.dz*t)^2<(s.w+5)^2 then return false end
  end
 end
 return true
end
local function part(folder,cf,size,color,mat,kind)
 local p=Instance.new(if kind=="blade" then "WedgePart" else "Part")
 p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false
 p.CastShadow=false p.Material=mat p.Color=color
 p.Size=size p.CFrame=cf
 if kind=="round" then
  local mesh=Instance.new("SpecialMesh")
  mesh.MeshType=Enum.MeshType.Sphere
  mesh.Parent=p
 end
 p.Parent=folder
 return p
end
local grey=rgb(107,99,76)
local straw=rgb(172,138,76)
local olive=rgb(91,95,61)
local bark=rgb(72,57,42)
-- Keep a low-detail core inside each distant caprock when the higher
-- detail server model streams out. No new peaks or collision surfaces.
local skyline={}
local function horizon(x,z)
 for id,p in survey.ridges do
  local d=(x-p[1])^2+(z-p[2])^2
  local old=skyline[id]
  if old then
   if d>2600^2 or d<390^2 then old:Destroy() skyline[id]=nil end
  elseif d<2450^2 and d>470^2 then
   local base=F(p[1],0,p[2])*A(0,p[5]/100,0)
   local r,h=p[3],p[4]
   local col=rgb(131,113,97):Lerp(rgb(150,141,128),id%5*.16)
   local folder=Instance.new("Folder")
   part(folder,base*F(0,.37*h-1,0),V(r,.74*h+2,.39*r),col,M.Sandstone)
   part(folder,base*F(-.09*r,.83*h,0),V(.72*r,.26*h,.31*r),col,M.Sandstone)
   for side=-1,1,2 do
    part(folder,base*A(0,side*math.pi/2,0)*F(0,h*.26-1,-r*.59),
     V(.36*r,.52*h+2,.37*r),col,M.Sandstone,"blade")
   end
   folder.Parent=root
   skyline[id]=folder
  end
 end
end
local function cell(a,b,id)
 local folder=Instance.new("Folder")
 local rng=Random.new(75817+id*3713)
 local function n(lo,hi) return rng:NextNumber(lo,hi) end
 local function draw(cf,w,h,d,col,mat,kind) return part(folder,cf,V(w,h,d),col,mat,kind) end
 local x0,z0=a*span,b*span
 local moisture=math.noise(x0/570,z0/570,4.75)
 local density=math.clamp(math.floor(10+moisture*9),5,15)
 for _=1,density do
  local x,z=x0+n(0,span),z0+n(0,span)
  if not clear(id,x,z) then continue end
  local base=F(x,0,z)*A(0,n(0,6.28),0)
  local r=n(.66,1.62)
  local k=n(0,1)
  if k<.085 and moisture>-.21 then
   -- A split mesquite trunk and uneven, wind-pruned canopy.
   local h=n(3.2,5.5)
   draw(base*F(.32,h*.24,0)*A(0,0,-.26),.54,h*.64,.47,bark,M.Wood)
   for side=-1,1,2 do
    local dy=h*n(.34,.61)
    local dx=side*n(2.1,3.6)
    local arm=base*F(.6+dx/2,h*.47+dy/2,0)*A(0,0,-math.atan2(dx,dy))
    draw(arm,.31,math.sqrt(dx*dx+dy*dy)+.35,.32,bark,M.Wood)
    local top=base*F(.6+dx,h*.47+dy,0)
    for j=-1,1 do
     draw(top*F(j*1.48,n(-.4,.48),j*1.2)*A(.16,n(-1,1),side*.14),
      n(3.1,5),n(1.1,2.2),n(3,4),olive:Lerp(grey,n(0,.8)),M.Grass,"round")
    end
   end
  elseif k<.43 then
   for j=1,3 do
    local u=base*A(0,j*2.1,0)*F(r*.65,r*.57,0)*A(.22,0,n(-.5,.5))
    draw(u,2.3*r,n(1.4,2.3)*r,1.75*r,olive:Lerp(straw,n(0,.55)),M.Grass,"round")
   end
  elseif k<.74 then
   for j=1,5 do
    local h=n(1,2.4)*r
    draw(base*A(0,j*1.26,0)*F(.3*r,h*.35,0)*A(0,0,n(-.85,-.18)),
     n(.18,.47)*r,h,.4*r,straw:Lerp(grey,n(0,.58)),M.Grass,"blade")
   end
  else
   for j=1,3 do
    local s=n(.5,1.7)*r
    draw(base*F(n(-2,2),s*.1,n(-1,1))*A(.23,n(0,3),n(-.4,.4)),s*1.6,s*.68,s,
     grey:Lerp(straw,n(0,.47)),M.Sandstone,if j==1 then "blade" else nil)
   end
  end
 end
 folder.Parent=root
 cells[id]={folder=folder,x=a,z=b}
end
-- Hysteresis keeps tiles alive across camera jitter. Throttle rebuilds on
-- long travel jumps, and fill the closest missing tiles first.
local lastX,lastZ,pending=nil,nil,{}
Run.Heartbeat:Connect(function()
 local camera=workspace.CurrentCamera
 if not camera then return end
 local pos=camera.CFrame.Position
 local x,z=math.floor(pos.X/span),math.floor(pos.Z/span)
 if x~=lastX or z~=lastZ then
  lastX,lastZ=x,z
  horizon(pos.X,pos.Z)
  table.clear(pending)
  for id,t in cells do
   if (t.x-x)^2+(t.z-z)^2>17 then t.folder:Destroy() cells[id]=nil end
  end
  for i=-3,3 do
   for j=-3,3 do
    local d=i*i+j*j
    local id=key(x+i,z+j)
    if d<=12 and not cells[id] and math.abs(x+i)<87 and math.abs(z+j)<87 then
     table.insert(pending,{x+i,z+j,id,d})
    end
   end
  end
  table.sort(pending,function(a,b) return a[4]>b[4] end)
 end
 for _=1,2 do
  local item=table.remove(pending)
  if not item then break end
  cell(item[1],item[2],item[3])
 end
end)
