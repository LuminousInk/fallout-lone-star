return function(slots)
 local home,oil=slots[1],slots[5]
 local pads={}
 for i,s in slots do
  table.insert(pads,{x=s.x,z=s.z,halfW=if i==1 then 118 else 86,halfD=if i==1 then 134 else 74,blendSkirt=84,elevation=0})
 end
 local roads={}
 local function link(a,b)
  table.insert(roads,{ax=a.x,az=a.z,bx=b.x,bz=b.z,halfWidth=12,shoulder=48,elevationA=0,elevationB=0})
 end
 for _,pair in {{1,2},{2,4},{2,9},{9,6},{6,3},{3,8},{1,8},{8,5},{8,7},{4,7}} do
  link(slots[pair[1]],slots[pair[2]])
 end
 return {seed=2294,pads=pads,roads=roads,
  craters={{x=home.x-330,z=home.z+96,radius=106,depth=32}},
  biomes={{kind="TarBasin",x=oil.x+170,z=oil.z-46,radius=94,depth=9},
   {kind="KarstSinkhole",x=slots[7].x+180,z=slots[7].z,radius=106,depth=32}}}
end
