-- Offsets and widths are fractions of surveyed radius, elevations of relief.
-- Both render distances use the same crest, shoulders and sloping faces.
return function(index,district,detail,emit)
 local a=(index*137%311)/311
 local b=(index*179%419)/419
 local c=(index*233%503)/503
 local bluff=district==6 or district==9
 local plain=district==4 or district==8 or district==3
 local width=if bluff then .42+.48*b elseif plain then .24+.24*b else .37+.36*b
 local depth=.27+.18*c
 local ledge=if plain then .55+.19*c else .65+.19*c
 local skew=(a-.5)*.26
 local side=if b>.5 then 1 else -1
 local half=math.pi*.5
 -- The dip slope and the broken scarp face in opposite directions.
 emit(skew,0,0,width,depth,0,ledge,1,false)
 for s=-1,1,2 do
  local toe=.54+.26*(if s>0 then a else c)
  local top=if plain then ledge else ledge*(if s==side then .92 else .47+.28*b)
  emit(skew,-s*toe*.5,if s==1 then 0 else math.pi,width+.12,toe,0,top,.91+.06*s,true)
  local endX=.74+.11*(if s>0 then c else b)
  local start=skew-s*width*.36
  local length=endX+start*s
  local rise=ledge*(if plain or s==side then .98 else .54+.22*a)
  emit(start-s*length*.5,0,s*half,depth+.05,length,0,rise,1.02,true)
 end
 -- Long inclined crowns on the low hills, flat residual shelves on mesas.
 local slope=plain or (not bluff and b<.58) or (bluff and a<.23)
 emit(skew,0,side*half,depth*.91,width*.93,ledge-.025,1,.96,slope)
 if not detail then return end
 if not plain then
  emit(skew,0,0,width+.04,depth+.03,ledge-.072,ledge+.008,1.14,false)
 end
 for s=-1,1,2 do
  local spur=if s==1 then b else c
  local yaw=(if s==1 then 0 else math.pi)-(.48+spur*.55)
  -- Anchor the high edge in the core even when the bedding reverses.
  emit(skew-.32*math.sin(yaw),-.32*math.cos(yaw),yaw,.26,.64,0,
   ledge*(.46+.44*spur),.87+spur*.2,true)
 end
end
