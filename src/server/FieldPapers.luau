--!nonstrict
-- Physical records sit in the world. Clients only receive pages found in this
-- campaign. Each unlock belongs to the settlement, independent of the finder.
local C = require(game:GetService("ReplicatedStorage").Shared.Catalog)
local W = require(script.Parent.DialogueText)
local Papers = {}
local pages = {
 {W.GinObject,W.GinPage}, {W.HotelObject,W.HotelPage},
 {W.WebbObject,W.WebbPage}, {W.OilObject,W.OilPage},
 {W.SignalObject,W.SignalPage}, {W.SinkObject,W.SinkPage},
}

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb, mat = Color3.fromRGB, Enum.Material
local function prop(parent,index,origin)
 local model=Instance.new("Model")
 model.Name="Folio"..index
 local function piece(name,cf,w,h,d,color,material)
  local p=Instance.new("Part")
  p.Name=name p.Anchored=true p.CanCollide=false p.CanQuery=false p.CanTouch=false
  p.Size=V(w,h,d) p.CFrame=origin*cf p.Material=material or mat.CorrodedMetal
  p.Color=color p.Parent=model
  return p
 end
 local oxide,metal,paper,ink=rgb(137,71,42),rgb(69,73,61),rgb(225,204,156),rgb(109,92,72)
 local paint=({rgb(112,116,80),rgb(114,65,53),rgb(83,94,95),rgb(134,90,51),rgb(89,79,68),rgb(81,96,85)})[index]
 local tilt=F(0,2.58,0)*A(math.rad(-29),0,0)
 if index==1 or index==3 or index==5 then
  for _,x in {-1.03,1.03} do
   piece("Angle iron",F(x,1.22,-.15),.16,2.54,.25,metal)
   piece("Shoe",F(x,.15,.05),.33,.24,1.52,oxide)
  end
  piece("Brace",F(0,1,-.15),2.1,.26,.13,oxide)
 else
  piece("Cabinet",F(0,1.04,0),2.68,2.09,1.65,paint)
  for i=1,3 do
   piece("Drawer",F(0,.6*i-.12,.86),2.48,.52,.14,oxide)
   piece("Recess",F(0,.6*i-.12,.94),.78,.19,.06,metal,mat.Metal)
  end
 end
 piece("Backboard",tilt,2.74,.23,1.94,paint,mat.WoodPlanks)
 piece("Bent flange",tilt*F(0,.12,.94),2.82,.18,.11,oxide)
 for n=0,2 do
  piece("Paper",tilt*F(n*.06,.145+n*.03,0)*A(0,.09*n-.18,0),1.44,.037,1.63,if n==2 then paper else rgb(171,141,92),mat.SmoothPlastic)
 end
 piece("Tab",tilt*F(.12,.275,-.75),.62,.12,.19,metal,mat.Metal)
 piece("Heading",tilt*F(-.17,.232,-.46),.64,.01,.133,oxide,mat.SmoothPlastic)
 for i=0,6 do
  local width=1.1-.12*((index+i*i)%4)
  piece("Ink",tilt*F(-.43+width/2,.232,-.16+i*.113),width,.011,.022,ink,mat.SmoothPlastic)
 end
 local anchor=piece("Clip",tilt*F(.1,.353,-.74),.29,.05,.24,rgb(223,165,69),mat.Metal)
 model.PrimaryPart=anchor model.Parent=parent
 return anchor
end

function Papers.install(s)
 local folder=Instance.new("Folder")
 folder.Name="Folio" folder.Parent=s.drops
 function s.sendPapers(pl,open)
  local q=s.runtime[pl]
  if not q or not q.deployed then return end
  if not open and q.seenFolio==s.t.folio then return end
  local unlocked={}
  for i,page in pages do
   if bit32.btest(s.t.folio,bit32.lshift(1,i-1)) then
    table.insert(unlocked,{id=i,title=page[1],body=page[2]})
   end
  end
  q.seenFolio=s.t.folio
  s.emit(pl,"Folio",{entries=unlocked,open=open})
 end
 for i=1,#pages do
  local loc=C.locations[i+1]
  local aim=V(loc.x,0,loc.z)
  local pos=aim+V(-7,0,5)
  if i==6 then pos=V(39,-13.5,382) aim=V(40,-13.5,370) end
  local plate=prop(folder,i,F(pos)*A(0,math.atan2(aim.X-pos.X,aim.Z-pos.Z),0))
  s.prompt(plate,loc.name,C.copy.ReadPaper,.22,function(pl)
   local bit=bit32.lshift(1,i-1)
   if not bit32.btest(s.t.folio,bit) then
    s.t.folio=bit32.bor(s.t.folio,bit)
    if not s.t.won then s.award(pl,15,0) end
   end
   s.sendPapers(pl,i)
  end,8)
 end
end
return Papers
