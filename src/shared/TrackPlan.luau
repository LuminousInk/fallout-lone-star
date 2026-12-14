--!strict
-- One set of analytic paths for the physical rails and the survey sheet.
-- The samples supply both position and tangent in world coordinates.
type Sample=(number)->(number,number,number,number)
type Road=(string,Sample,number,number,boolean?,boolean?)->()
type Lever=(number,number,number)->()
local pi=math.pi
local TrackPlan={
 buffers={{92,82},{80,95},{-53,43}},
}
function TrackPlan.each(road:Road,lever:Lever)
 local function straight(name:string,x0:number,x1:number,z:number)
  road(name,function(u:number) return x0+(x1-x0)*u,z,x1-x0,0 end,1,math.abs(x1-x0))
 end
 straight("Through line",-76,76,56)
 -- From the frozen bridge, a straight lead eases into the east main
 -- at the tangent. The two outer rails end at the old heavy transfer stop.
 road("Apron",function(u:number) return 0,1+20*u,0,1 end,1,20,false,true)
 road("Shop lead",function(u:number)
  local a=u*pi/2
  return 35*(1-math.cos(a)),21+35*math.sin(a),math.sin(a),math.cos(a)
 end,22,35*pi/2,false,true)
 local function turnout(name:string,start:number,finish:number,z:number,offset:number)
  road(name,function(u:number)
   local x=start+(finish-start)*u
   return x,z+offset*u*u*(3-2*u),finish-start,offset*6*u*(1-u)
  end,14,math.abs(finish-start)+2,true)
  lever(start,z,-math.sign(offset))
 end
 lever(35,56,1)
 turnout("West points",-169,-109,56,13)
 turnout("East points",169,109,56,13)
 straight("Passing loop",-109,109,69)
 turnout("Sorting points",-104,-48,69,13)
 straight("Classification",-48,92,82)
 turnout("Storage points",-43,13,82,13)
 straight("Storage",13,80,95)
 turnout("Team track points",-139,-84,56,-13)
 straight("Team track",-84,-53,43)
end
return table.freeze(TrackPlan)
