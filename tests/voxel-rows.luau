-- Lune regression test for the server's native terrain writer. Compare
-- occupancy and materials to the dense formula before Studio consumes them.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local palette={"Sand","Pebble","Ground","Limestone","Rock","Sandstone","Slate"}
local M={Air="Air"}
for _,name in palette do M[name]=name end
local P=luau.load(fs.readFile("src/server/Phantom.luau"),{environment={
 Enum={Material=M},Vector3={new=function(x,y,z) return {x=x,y=y,z=z} end},
 Region3={new=function(a,b) return {a=a,b=b} end},task={wait=function() end}
}})()
local plan=require("../src/server/County").plan(require("../src/shared/Catalog").locations)
local north,east=P.prepare(plan),P.resortTile(plan)
local terrain={}
local tiles,checked,voxels=0,0,0
function terrain:SetAttribute(name,value) self[name]=value end
function terrain:WriteVoxels(region,step,materials,fill)
 tiles+=1
 local a,b=region.a,region.b
 assert(step==4 and a.y==-8 and b.x-a.x==128 and b.z-a.z==128)
 if a.z<P.field.north and tiles%37~=1 and b.y<265 then return end
 checked+=1
 local sample=(if a.x>=P.resort.west then east else north)(a.x+64,a.z+64)
 for i=1,32 do
  assert(#fill[i]==b.y/4+2 and #materials[i]==#fill[i])
  for k=1,32 do
   local h,s=sample(a.x+i*4-2,a.z+k*4-2)
   local v=h/4-.56
   for j=1,#fill[i] do
    local d=v-j+3
    local wanted=if j==1 then 1 elseif j==2 then math.clamp(1+v,.44,1) else math.clamp(d,0,1)
    local surface=if j<=2 then M.Sand elseif d>0 and d<1.9 then palette[s] or M.Sand else M.Sandstone
    assert(math.abs(wanted-fill[i][j][k])<1e-10 and materials[i][j][k]==surface,
     "Unexpected density or material in tile "..tiles)
    voxels+=1
   end
  end
 end
end
P.write(terrain,plan)
assert(checked>40 and terrain.ResortColumns>100000 and terrain.PhantomColumns>1000000)
print("PASS terrain rows",checked,"of",tiles,"tiles",voxels,"cells")
