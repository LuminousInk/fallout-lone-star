-- Lune regression test for the server's native terrain writer. Compare
-- occupancy and materials to the dense formula before Studio consumes them.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local layout=require("../src/server/MapLayout")
local bounds=layout.west.bounds
local palette={"Sand","Mud","Ground","Limestone","Rock","Sandstone","Slate","Basalt"}
local M={Air="Air"}
for _,name in palette do M[name]=name end
local P=luau.load(fs.readFile("src/server/Phantom.luau"),{environment={
 require=function(name) assert(name=="./MapLayout") return layout end,
 Enum={Material=M},Vector3={new=function(x,y,z) return {x=x,y=y,z=z} end},
 Region3={new=function(a,b) return {a=a,b=b} end},task={wait=function() end}
}})()
local plan=require("../src/server/County").plan(require("../src/shared/Catalog").locations)
local north,east=P.prepare(plan),P.resortTile(plan)
local terrain={}
local tiles,checked,voxels=0,0,0
local detailed,fractional,seen,counts=0,0,{},{}
function terrain:SetAttribute(name,value) self[name]=value end
function terrain:WriteVoxels(region,step,materials,fill)
 tiles+=1
 local a,b=region.a,region.b
 assert(step==4 and a.y==-8 and b.x-a.x==128 and b.z-a.z==128)
 local key=a.x*32768+a.z
 assert(not seen[key],"duplicate terrain tile")
 seen[key]=true
 local west=a.x>=bounds[1] and a.x<bounds[3] and a.z>=bounds[2] and a.z<bounds[4]
 if west then detailed+=1 end
 if not west and a.z<P.field.north and tiles%37~=1 and b.y<265 then return end
 checked+=1
 local sample=(if a.x>=P.resort.west then east else north)(a.x+64,a.z+64)
 local function height(i,k)
  local h=sample(a.x+i*4-2,a.z+k*4-2)
  return h
 end
 for i=1,32 do
  assert(#fill[i]==b.y/4+2 and #materials[i]==#fill[i])
  for k=1,32 do
   local h,s,exposed=sample(a.x+i*4-2,a.z+k*4-2)
   local v=h/4-.56
   local rock=palette[s] or M.Sand
   if west and exposed and v>=1 and rock~=M.Basalt then
    local left,right=math.max(1,i-2),math.min(32,i+2)
    local top,bottom=math.max(1,k-2),math.min(32,k+2)
    local dx=(height(right,k)-height(left,k))/(4*(right-left))
    local dz=(height(i,bottom)-height(i,top))/(4*(bottom-top))
    local grade=math.sqrt(dx*dx+dz*dz)
    if grade>1.15 then rock=M.Sandstone
    elseif grade>.55 then rock=if v<10 then M.Slate else M.Sandstone end
   end
   for j=1,#fill[i] do
    local d=v-j+3
    local wanted=if j==1 then 1 elseif j==2 then math.clamp(1+v,.44,1) else math.clamp(d,0,1)
    local surface=if j<=2 then M.Sand elseif d>0 and d<1.9 then rock else M.Sandstone
    if west and exposed and j>2 and d>0 and d<1.9 and (rock==M.Sandstone or rock==M.Limestone) then
     surface=palette[P.bed(a.x+i*4-2,a.z+k*4-2,j-2)]
    end
    if west and wanted>0 and wanted<1 then
     fractional+=1
     counts[surface]=(counts[surface] or 0)+1
    end
    assert(math.abs(wanted-fill[i][j][k])<1e-10 and materials[i][j][k]==surface,
     "Unexpected density or material in tile "..tiles)
    voxels+=1
   end
  end
 end
end
P.write(terrain,plan)
assert(checked>40 and terrain.ResortColumns>100000 and terrain.PhantomColumns>1000000)
assert(detailed==(bounds[3]-bounds[1])*(bounds[4]-bounds[2])/128^2)
assert(fractional>detailed*1024*.9)
for _,name in {"Basalt","Mud","Sandstone","Slate"} do assert((counts[name] or 0)>100,name) end
print("Western tiles",detailed,"fractional columns",fractional)
print("Offline seconds excluding engine writes",terrain.PhantomSampling+terrain.ResortSampling,
 terrain.PhantomPacking+terrain.ResortPacking)
print("PASS terrain rows",checked,"of",tiles,"tiles",voxels,"cells")
