local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local function load(path,extra)
 local env=table.clone(rb)
 for k,v in extra or {} do env[k]=v end
 return luau.load(fs.readFile(path..".luau"),{environment=env})()
end
local bible=load("src/shared/WorldBibleCatalog")
local map=require("../fresh/Slots")
local slots,reserved=map(bible)
local old=require("../src/shared/Catalog")
assert(#slots==9 and #old.locations==9 and reserved.id=="FortWorth")
for i,s in slots do assert(old.locations[i].key==s.key) end
local c=require("../fresh/Plan")(slots)
local source="src/server/world/"
local noise=load(source.."WastelandNoise")
local function grid(n,x,z)
 return n.SampleChunkGrid(x*128,z*128,32,4,c.seed,c.craters,c.roads,c.pads,c.biomes)
end
local function bench(n)
 local start=os.clock()
 for x=-6,5 do for z=-4,3 do grid(n,x,z) end end
 return os.clock()-start
end
if fs.isFile("../pack/src/server/world/WastelandNoise.luau") then
 local orig=load("../pack/src/server/world/WastelandNoise")
 print("96 tiles original / fresh seconds",bench(orig),bench(noise))
end
for x=-5,3 do
 for z=-3,2 do
  local a,b,d=grid(noise,x,z),grid(noise,x+1,z),grid(noise,x,z+1)
  for k=1,34 do for m=0,1 do
   assert(a.heights[(32+m)*34+k]==b.heights[m*34+k])
   assert(a.heights[k*34-m]==d.heights[k*34-m-32])
  end end
 end
end
local mock={GetService=function() return {} end}
local kit=load(source.."ArchKit",{game=mock})
local root=rb.Instance.new("Folder")
local yard=kit.BuildRoundhouseDistrict(root,rb.CFrame.new(),0,false)
assert(#yard.plots==10 and yard.hub.Shed_09.WeldedDoors)
local oil=kit.BuildPerdidoRefineryRuins(root,rb.CFrame.new(3960,0,1980))
assert(oil.CrackingTower_3)
local writes=0
local terrain=load(source.."TerrainBuilder",{game=mock,workspace={Terrain={WriteVoxels=function(_,region,res,mat,occ)
 assert(#mat==32 and #mat[1]==region.Size.Y/4 and #occ[1]==#mat[1])
 for i,row in occ do for j,col in row do
  assert(#col==32)
  for k,value in col do assert(value>=0 and value<=1 and (value==0)==(mat[i][j][k]==rb.Enum.Material.Air)) end
 end end
 writes+=1
end}},RaycastParams={new=function() return {} end},task={wait=function() end},script={Parent={}},require=function() return noise end})
c.minChunkX,c.maxChunkX,c.minChunkZ,c.maxChunkZ=-4,1,-1,1
terrain.BuildRegion(c)
assert(writes==18)
print("PASS slots, seams, models, voxel buffers",writes,#root:GetDescendants())
