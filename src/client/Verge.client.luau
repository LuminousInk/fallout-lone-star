--!nonstrict
-- Local, noninteractive ground cover. Build only around the camera; the
-- generation seed is geographic so two travelers see the same thickets.
local Run=game:GetService("RunService")
local shared=game:GetService("ReplicatedStorage").Shared
local C=require(shared.Catalog)
local H=require(shared.Highways)
local caprock=require(shared.Caprock)
local V,F,A,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local M=Enum.Material
local span=96
local root=Instance.new("Folder")
root.Name="County verge"
root.Parent=workspace
local cells,roads={},{}
local function key(x,z) return x*512+z end
local function index(x,z,u,v,width,road)
 local dx,dz=u-x,v-z
 local length=math.sqrt(dx*dx+dz*dz)
 local s={x=x,z=z,dx=dx/length,dz=dz/length,d=length,w=width,road=road}
 for a=math.floor((math.min(x,u)-width-14)/span),math.floor((math.max(x,u)+width+14)/span) do
  for b=math.floor((math.min(z,v)-width-14)/span),math.floor((math.max(z,v)+width+14)/span) do
   local id=key(a,b)
   roads[id]=roads[id] or {}
   table.insert(roads[id],s)
  end
 end
end
local routes=H.routes(C.locations)
for _,s in H.divide(routes).parts do index(s.x,s.z,s.u,s.v,s.w/2,false) end
for _,s in H.mineral().parts do index(s.x,s.z,s.u,s.v,s.w/2,true) end
for _,r in routes do
 for _,s in r.parts do index(s.x,s.z,s.u,s.v,s.w/2,true) end
end
local function indexTrail(nodes,width)
 for j=2,#nodes do
  local a,b=nodes[j-1],nodes[j]
  index(a.x,a.z,b.x,b.z,width or math.max(a.width,b.width)/2,width~=nil)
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
local ranch=workspace:GetAttribute("RanchBounds")
local field=workspace:GetAttribute("WebbBounds")
local bounds=workspace:GetAttribute("PhantomBounds")
local terrainOnly=RaycastParams.new()
terrainOnly.FilterType=Enum.RaycastFilterType.Include
terrainOnly.FilterDescendantsInstances={workspace.Terrain}
for _,s in survey.lots do
 index(s[1],s[2],s[3],s[4],10)
 index(s[1],s[2],s[1]+1,s[2],43)
end
local function clear(id,x,z)
 if math.abs(x-6900)<155 and math.abs(z+6900)<155 then return false end
 if x*x+z*z<865^2 or math.max(math.abs(x),math.abs(z))>8180 then return false end
 for _,p in C.locations do if (x-p.x)^2+(z-p.z)^2<195^2 then return false end end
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
-- Scoured cavities and loose pavers belong to the tile at the fracture
-- center. Adjacent tiles index the same road but never duplicate a patch.
local function fractures(folder,id)
 for _,s in roads[id] or {} do
  if not s.road then continue end
  local rng=Random.new(math.floor(s.x*149+s.z*379))
  local function n(a,b) return rng:NextNumber(a,b) end
  local count=math.max(1,math.floor(s.d/13+.5))
  for i=1,count do
   local t=(i-n(.18,.82))*s.d/count
   local offset=n(-.92,.92)*s.w
   local x,z=s.x+t*s.dx+offset*s.dz,s.z+t*s.dz-offset*s.dx
   if key(math.floor(x/span),math.floor(z/span))~=id or x*x+z*z<250^2 then continue end
   local rand=Random.new(math.floor(x*113+z*727))
   local function j(a,b) return rand:NextNumber(a,b) end
   local cf=F(x,.115,z)*A(0,j(0,6.28),0)
   local w=j(1.1,3.7)
   part(folder,cf,V(w*2,.09,w),rgb(80,61,49),M.Slate,"round")
   local last=V(0,.035,0)
   for k=1,4 do
    local pt=V(k*w*.65,.035,j(-.28,.28)*w)
    part(folder,cf*CFrame.lookAt((last+pt)*.5,pt),V(.46/k,.035,(last-pt).Magnitude+.12),rgb(67,51,42),M.Slate)
    last=pt
   end
   for k=1,6 do
    local q=j(.38,1.34)
    local stone=cf*F(j(-1.3,1.3)*w,0,j(-.7,.7)*w)*A(j(-.22,.22),j(0,3),j(-.25,.25))
    part(folder,stone,V(q,j(.15,.45),q*.78),grey:Lerp(rgb(155,116,86),j(0,1)),M.Slate,
     if k%2==0 then "blade" else nil)
   end
  end
 end
end
-- Large server floor slabs can stream out before the distant heights.
-- Leave the central terrain and the full mine opening unobstructed.
local function underlay(x,z,u,v)
 part(root,F((x+u)*.5,-1.8,(z+v)*.5),V(u-x,.5,v-z),rgb(168,146,118),M.Sand)
end
local shaft=C.locations[7]
local sx,sz=shaft.x-36,shaft.z+18
for x=-8192,7168,1024 do
 for z=-8192,7168,1024 do
  if x>=-1024 and x<1024 and z>=-1024 and z<1024 then continue end
  if sx>=x and sx<x+1024 and sz>=z and sz<z+1024 then
   underlay(x,z,x+1024,sz)
   underlay(x,sz+80,x+1024,z+1024)
   underlay(x,sz,sx,sz+80)
   underlay(sx+72,sz,x+1024,sz+80)
  else
   underlay(x,z,x+1024,z+1024)
  end
 end
end
-- Keep a low-detail core inside each distant caprock when the higher
-- detail server model streams out. No new peaks or collision surfaces.
local skyline={}
local function horizon(x,z)
 local world=workspace:FindFirstChild("Frontier")
 local hills=world and world:FindFirstChild("Palo Pinto Divide")
 for id,p in survey.ridges do
  local d=(x-p[1])^2+(z-p[2])^2
  local old=skyline[id]
  local loaded=d<1200^2 and hills and hills:FindFirstChild("Ridge "..p[6])
  if old then
   if d>2600^2 or loaded then old:Destroy() skyline[id]=nil end
  elseif d<2450^2 and not loaded then
   local base=F(p[1],0,p[2])*A(0,p[5]/1000,0)
   local r,h=p[3]*.97,p[4]*.96
   local col=rgb(131,113,97):Lerp(rgb(150,141,128),id%5*.16)
   local folder=Instance.new("Folder")
   caprock(p[6],p[7],false,function(dx,dz,yaw,w,d,low,high,_,wedge)
    local bottom=if low==0 then -1 else low*h
    part(folder,base*F(dx*r,(bottom+high*h)*.5,dz*r)*A(0,yaw,0),
     V(w*r,high*h-bottom,d*r),col,M.Sandstone,if wedge then "blade" else nil)
   end)
   folder.Parent=root
   skyline[id]=folder
  end
 end
end
local function cell(a,b,id)
 local folder=Instance.new("Folder")
 fractures(folder,id)
 local rng=Random.new(75817+id*3713)
 local function n(lo,hi) return rng:NextNumber(lo,hi) end
 local function draw(cf,w,h,d,col,mat,kind) return part(folder,cf,V(w,h,d),col,mat,kind) end
 local x0,z0=a*span,b*span
 local moisture=math.noise(x0/570,z0/570,4.75)
 local density=math.clamp(math.floor(10+moisture*9),5,15)
 local west=x0< -3750 and x0> -5600 and z0> -1700 and z0<1500
 if west then density+=8 end
 for _=1,density do
  local x,z=x0+n(0,span),z0+n(0,span)
  if not clear(id,x,z) then continue end
  local y,normal=0,V(0,1,0)
  if (x>6272 and x<7936 and z> -7936 and z< -6272) or bounds and (x>bounds.Min.X and x<bounds.Max.X and z>bounds.Min.Y and z<bounds.Max.Y)
   or (ranch and x>ranch.Min.X and x<ranch.Max.X and z>ranch.Min.Y and z<ranch.Max.Y)
   or (field and x>field.Min.X and x<field.Max.X and z>field.Min.Y and z<field.Max.Y) then
   local hit=workspace:Raycast(V(x,328,z),V(0,-340,0),terrainOnly)
   if hit and (hit.Normal.Y<.47 or hit.Material==M.Basalt) then continue end
   if hit then y=math.max(0,hit.Position.Y)-.18 normal=hit.Normal end
  end
  -- Lay shattered sandstone across the contour, with a smaller flake
  -- downhill. Keep plants upright and keep hard debris out of the road.
  local anchor=V(x,y,z)
  local cross=V(normal.Z,0,-normal.X)
  if normal.Y<.86 then
   if math.noise(x/26,z/31,8.23)<-.06 then continue end
   local cf=CFrame.fromMatrix(anchor,cross.Unit,normal)
   local size=n(.9,3.7)
   local tint=rgb(103,79,63):Lerp(rgb(174,137,101),n(.1,.9))
   draw(cf*A(.09,n(-.4,.4),.07),size*1.8,size*.64,size,tint,M.Sandstone,"blade")
   draw(cf*F(size*.42,0,-size*.46)*A(.1,.57,-.1),size,size*.35,size*.73,tint:Lerp(grey,.43),M.Rock)
   continue
  end
  local base=F(anchor)*A(0,n(0,6.28),0)
  if normal.Y<.999 then
   local up=normal:Lerp(V(0,1,0),.62).Unit
   base=CFrame.fromMatrix(anchor,cross.Unit,up)*A(0,n(0,6.28),0)
  end
  local r=n(.66,1.62)
  local k=n(0,1)
  if west then
   local thicket=math.noise(x/48,z/53,5.3)
   if thicket>.08 then
    r*=1.4
    for j=1,3 do
     local tuft=base*A(0,j*1.7,0)*F(r*1.5,.42*r,0)*A(.1,j,.24)
     draw(tuft,r*1.33,r*.83,r*.81,olive:Lerp(straw,n(.22,.83)),M.Grass,"round")
    end
   elseif thicket<-.22 then k=.95 r*=1.7 end
  end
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
