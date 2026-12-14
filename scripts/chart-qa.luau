-- Offscreen geometry check in the unpublished QA place. No live campaign.
assert(game.PlaceId==0 and game.RunService:IsStudio() and not game.RunService:IsRunning())
local chart=require(game.StarterPlayer.StarterPlayerScripts.Game.RailChart)
local C=require(game.ReplicatedStorage.Shared.Catalog)
local R=require(game.ReplicatedStorage.Shared.Rules)
local H=require(game.ReplicatedStorage.Shared.Highways)
local panel=Instance.new("Frame")
local report={ok=false,frames=0,issues={},pins=0}
local function test()
 local function state(day,stage)
  return {town={name="Brazos Switchyard",claimed={[1]=true},phase=1,day=day,call=stage},travelWait=0,
   discovery={x=12,z=-100,name="BAY 09"}}
 end
 local point=Vector3.zero
 local refresh=chart.draw(panel,state(1,0),{tracked=function()return 1 end,pos=function()return point end})
 local sheet=panel["Brazos district chart"]
 report.roadSamples=0
 for i,l in C.locations do
  local pin=sheet["MapPin"..i]
  assert(pin.Text==("%02d"):format(i))
  assert(pin.Position.X.Offset+13==math.round(284+l.x/46))
  assert(pin.Position.Y.Offset+11==math.round(211+l.z/46))
 end
 for _,road in H.routes(C.locations) do
  for _,seg in road.parts do
   for i,l in C.locations do
    local x,y=284+seg.x/46,211+seg.z/46
    for _,o in {sheet[l.name],sheet["DistrictLabel"..i],sheet.YardDetail} do
     local dx,dy=x-o.Position.X.Offset,y-o.Position.Y.Offset
     assert(dx<0 or dy<0 or dx>o.Size.X.Offset or dy>o.Size.Y.Offset,"Road under "..o.Name)
    end
   end
   report.roadSamples+=1
  end
 end
 local function check(key)
  local rects={}
  for _,o in sheet:GetDescendants() do
   if not (o:IsA("TextButton") or o:IsA("TextLabel")) then continue end
   local x,y,w,h=o.Position.X.Offset,o.Position.Y.Offset,o.Size.X.Offset,o.Size.Y.Offset
   local visible=o.Visible
   local p=o.Parent
   while p~=sheet do
    visible=visible and p.Visible
    x+=p.Position.X.Offset
    y+=p.Position.Y.Offset
    p=p.Parent
   end
   if not visible then continue end
   local id=if o.Text~="" then o.Text else o.Name
   local keyId=o.Name:match("^DistrictLabel(%d+)$") or o.Name:match("^Key(%d+)$")
   local owner=if keyId then C.locations[tonumber(keyId)].name else o.Name
   if x<0 or y<0 or x+w>568 or y+h>425 then report.issues[id]="outside sheet" end
   for _,r in rects do
    if owner~=r.owner and x<r.x+r.w and x+w>r.x and y<r.y+r.h and y+h>r.y then
     report.issues[id.." / "..r.id]=key
    end
   end
   table.insert(rects,{id=id,owner=owner,x=x,y=y,w=w,h=h})
  end
  report.frames+=1
 end
 for i,l in C.locations do
  point=Vector3.new(l.x,0,l.z)
  for stage=0,2 do
   local s=state(i,stage)
   if stage==2 then s.radar={x=l.x,z=l.z,first=1,degrees=45} end
   refresh(s)
   check(l.name.." "..stage)
   local me=sheet.CountyPosition
   assert(math.abs(me.Position.X.Offset+7-(284+l.x/46))<=.51)
   assert(math.abs(me.Position.Y.Offset+7-(211+l.z/46))<=.51)
   local detail=sheet.YardDetail.YardPosition
   assert(detail.Visible==(i==1))
   if i==1 then assert(detail.Position==UDim2.fromOffset(86,33)) end
   local mark=sheet.DiscoveryPin
   assert(mark.Position.X.Offset+3==math.round(284+s.discovery.x/46))
   assert(mark.Position.Y.Offset+3==math.round(211+s.discovery.z/46))
   local pin=sheet.ExchangePin
   local stop=R.callMarker(s.town,C.copy)
   assert(pin.Visible==(stop~=nil))
   if stop then
    assert(pin.Position.X.Offset+4==math.round(284+stop.x/46))
    assert(pin.Position.Y.Offset+4==math.round(211+stop.z/46))
    report.pins+=1
   end
   local radar=sheet.NextApproach
   if s.radar then
    assert(radar.Visible and radar.Position.X.Offset+6==math.round(284+l.x/46))
    assert(radar.Position.Y.Offset+6==math.round(211+l.z/46))
    report.pins+=1
   end
  end
 end
 for _,v in {Vector3.new(-230,0,0),Vector3.new(0,0,138),Vector3.new(230,0,0)} do
  point=v
  refresh(state(1,1))
  local detail=sheet.YardDetail.YardPosition
  assert(detail.Visible and detail.Position.X.Offset+3==math.round(89+v.X/4.6))
  assert(detail.Position.Y.Offset+3==math.round(36+v.Z/4.6))
 end
 report.ok=not next(report.issues)
end
local ok,err=pcall(test)
panel:Destroy()
assert(ok,err)
return game.HttpService:JSONEncode(report)
