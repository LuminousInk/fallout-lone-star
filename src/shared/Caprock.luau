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
  local toe=.42+.37*(if s>0 then a else c)
  local top=if plain then ledge else ledge*(if s==side then .92 else .47+.28*b)
  emit(skew,-s*toe*.5,if s==1 then 0 else math.pi,width+.12,toe,0,top,.91+.06*s,true)
  local endX=.74+.11*(if s>0 then c else b)
  local start=skew-s*width*.36
  local length=endX+start*s
  local rise=ledge*(if plain or s==side then .98 else .54+.22*a)
  emit(start-s*length*.5,0,s*half,depth+.05,length,0,rise,1.02,true)
 end
 -- Long inclined crowns on the low hills, flat residual shelves on mesas.
 local slope=plain or (not bluff and b<.92) or (bluff and a<.72)
 -- Cant the crown along the strike. The far mesh uses this same high point.
 local cant=(c-.5)*.51
 local reach=width*(.63+.23*a)
 local offset=side*(width-reach)*.36
 emit(skew+offset,depth*(b-.5)*.12,side*half+cant,depth*(.62+.21*b),reach,ledge-.042,1,.96,slope)
 if not detail then return end
 if not plain then
  emit(skew,0,cant*.49,width+.035,depth+.02,ledge-.078,ledge+.011,1.065,false)
 end
 for s=-1,1,2 do
  local spur=if s==1 then b else c
  local yaw=(if s==1 then 0 else math.pi)-(.48+spur*.55)
  -- Anchor the high edge in the core even when the bedding reverses.
  local length=.46+.32*spur
  emit(skew-length*.5*math.sin(yaw),-length*.5*math.cos(yaw),yaw,.17+.14*c,length,0,
   ledge*(.46+.44*spur),.87+spur*.2,true)
 end
end
