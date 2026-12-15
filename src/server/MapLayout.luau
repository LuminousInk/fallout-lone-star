--!strict
-- World-space geology. County.plan supplies the roads, wash and protected
-- footprints before the height sampler is built. North is negative Z.
return {
 west={
  bounds={-5632,-128,-4096,1152},
  crater={x=-5190,z=640,radius=106,floor=13,lip=83,
   exits={{dx=.96,dz=-.28,rise=25},{dx=-.8,dz=-.6,rise=34}}},
  -- Two ribs of one cuesta frame the cattle pen. Leave the west cut
  -- open from the road to the broken eastern rim of the impact bowl.
  ribs={
   {x=-5190,z=845,rx=282,rz=136,skew=.24,top=144},
   {x=-4520,z=550,rx=153,rz=330,skew=-.22,top=128},
   {x=-4440,z=60,rx=179,rz=111,skew=.35,top=112},
  },
 }
}
