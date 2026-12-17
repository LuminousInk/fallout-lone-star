-- A north-up copy of the actual road survey. Front faces into the service bay.
return function(garage,slots,roads)
 local wall
 for _,p in garage:GetChildren() do
  if p.Name=="Side" and (not wall or p.CFrame.X>wall.CFrame.X) then wall=p end
 end
 assert(wall,"Maintenance side wall missing")
 local board=Instance.new("Part")
 board.Name="County survey"
 board.Anchored=true
 board.CanCollide,board.CanTouch,board.CanQuery=false,false,false
 board.Size=Vector3.new(15,10,0.22)
 local pos=wall.CFrame.Position+Vector3.new(-wall.Size.X/2-0.15,-2,7)
 board.CFrame=CFrame.lookAt(pos,pos-Vector3.xAxis)
 board.Material=Enum.Material.Wood
 board.Color=Color3.fromRGB(78,51,33)
 local gui=Instance.new("SurfaceGui")
 gui.Name="Route sheet"
 gui.Face=Enum.NormalId.Front
 gui.CanvasSize=Vector2.new(1080,720)
 gui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
 gui.LightInfluence=0.25
 gui.MaxDistance=90
 gui.Parent=board
 local rgb=Color3.fromRGB
 local paper,ink,red,blue=rgb(228,212,171),rgb(35,53,53),rgb(155,44,24),rgb(62,98,101)
 local function box(x,y,w,h,color,z)
  local b=Instance.new("Frame")
  b.BorderSizePixel=0
  b.Position=UDim2.fromOffset(x,y)
  b.Size=UDim2.fromOffset(w,h)
  b.BackgroundColor3=color
  b.ZIndex=z or 2
  b.Parent=gui
  return b
 end
 local function textAt(x,y,w,h,s,size,color)
  local l=Instance.new("TextLabel")
  l.BackgroundTransparency=1
  l.Position=UDim2.fromOffset(x,y)
  l.Size=UDim2.fromOffset(w,h)
  l.Text=s
  l.TextColor3=color
  l.Font=Enum.Font.RobotoMono
  l.TextSize=size
  l.ZIndex=6
  l.Parent=gui
 end
 box(12,12,1056,696,paper,1)
 box(30,30,1020,62,ink)
 textAt(45,30,990,62,"LONE STAR    /    COUNTY ROAD SURVEY     +     09 STOPS",29,paper)
 for i=0,8 do
  box(46+i*70,118,2,562,blue).BackgroundTransparency=0.65
  box(46,118+i*70,562,2,blue).BackgroundTransparency=0.65
 end
 local function point(x,z) return Vector2.new(326+x*280/8192,398+z*280/8192) end
 for _,road in roads do
  local a,b=point(road.ax,road.az),point(road.bx,road.bz)
  local mid=(a+b)*0.5
  local d=b-a
  box(mid.X-d.Magnitude/2,mid.Y-2,d.Magnitude+1,4,ink,3).Rotation=math.deg(math.atan2(d.Y,d.X))
 end
 textAt(49,125,58,35,"↑ N",24,ink)
 textAt(62,635,205,35,"1 SQ = 2048 STUDS",18,ink)
 local names={"BONEYARD","SAN SABA","WATTZ","WEBB AIRFIELD","PERDIDO","FORT PHANTOM","SINKHOLE","I-20 LOOP","RUST-MAW"}
 for i,site in slots do
  local p=point(site.x,site.z)
  local color=if i==1 then red else ink
  local pin=box(p.X-16,p.Y-16,32,32,color,5)
  pin.Name=site.key
  Instance.new("UICorner",pin).CornerRadius=UDim.new(1,0)
  textAt(p.X-16,p.Y-16,32,32,tostring(i),21,paper)
  local y=112+(i-1)*53
  box(643,y,40,40,color)
  textAt(643,y,40,40,tostring(i),23,paper)
  textAt(685,y,359,40,names[i]..(if i==1 then "  /  HERE" else ""),25,color)
 end
 box(641,605,393,66,red)
 textAt(641,605,393,66,"SOUTH   EAST   WEST",25,paper)
 for _,x in {20,1040} do for _,y in {20,680} do
  local pin=box(x,y,18,18,red,7)
  Instance.new("UICorner",pin).CornerRadius=UDim.new(1,0)
 end end
 local prompt=Instance.new("ProximityPrompt")
 prompt.Name="ReadSurvey"
 prompt.ObjectText="Maintenance garage"
 prompt.ActionText="Read map & field guide"
 prompt.MaxActivationDistance=14
 prompt.RequiresLineOfSight=false
 prompt.KeyboardKeyCode=Enum.KeyCode.H
 prompt.Parent=board
 local sheet=Instance.new("Folder")
 sheet.Name="CountySheet"
 for _,v in gui:GetChildren() do v:Clone().Parent=sheet end
 sheet.Parent=game:GetService("ReplicatedStorage")
 board.Parent=garage
end
