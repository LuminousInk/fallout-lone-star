--!strict
-- The chart and the yard use the same centrelines and gauge. A positive
-- tangent points from a switch toe towards the end of its siding.
type Sample=(number)->(number,number,number,number)
type Road=(string,Sample,number,number,boolean?)->()
type Lever=(number,number,number)->()
local angle=math.rad(22)
local radius=90
local sx,sz=math.cos(angle),math.sin(angle)
local buffers:{{number}}={}
local tracks:{{number}}={}
for i=1,6 do
 local toe=-280+(i-1)*52
 local x,z=toe+radius*sz,56+radius*(1-sx)
 -- The line of buffer stops steps back from the Loop and its approaches.
 local stop=19+(i-1)*7
 local endZ=z+(stop-x)*sz/sx
 table.insert(buffers,table.freeze({stop,endZ,angle}))
 table.insert(tracks,table.freeze({toe,x,z,stop,endZ}))
end
local TrackPlan={
 halfGauge=6.27, buffers=table.freeze(buffers), angle=angle, spacing=52*sz,
}
function TrackPlan.each(road:Road,lever:Lever)
 road("Through line",function(u:number) return -76+152*u,56,1,0 end,1,152)
 road("Apron",function(u:number) return 0,1+12*u,0,1 end,1,12)
 road("Shop lead",function(u:number)
  local a=u*math.pi/2
  return 43*(1-math.cos(a)),13+43*math.sin(a),math.sin(a),math.cos(a)
 end,28,43*math.pi/2)
 lever(43,56,1)
 -- Each turnout leaves the main tangentially. All six fans finish on
 -- exactly the same bearing, a full car width apart. No blind T ends.
 for i,t in tracks do
  local toe,x,z,stop,endZ=table.unpack(t)
  road("Points "..i,function(u:number)
   local a=u*angle
   return toe+radius*math.sin(a),56+radius*(1-math.cos(a)),math.cos(a),math.sin(a)
  end,10,radius*angle,true)
  road("Freight "..i,function(u:number)
   return x+(stop-x)*u,z+(endZ-z)*u,sx,sz
  end,1,(stop-x)/sx)
  lever(toe,56,-1)
 end
end
return table.freeze(TrackPlan)
