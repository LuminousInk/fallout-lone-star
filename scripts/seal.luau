-- Staged after the last hostile falls. No fast-forward or host commands
-- for the morning transition, the scavenged pack, the walk or the door.
local route=require(script.Parent.Opening)
local Trip={log={},act=route.act}
local saves=0
local savedDay
function Trip.save(code)
 saves+=1
 savedDay=game.HttpService:JSONDecode(code:sub(15)).town.inspectDay
end
function Trip.stage(record,params)
 local t=record.town
 record.stock=nil
 t.day=params.day
 if t.day==50 then
  t.phase=3 t.dropX=128 t.dropZ=168
  record.preparation=nil
  record.raid={crew=params.count,defeated=true,seconds=4.5,pending={},live={},wait=0}
 else
  t.orders=false t.readDay=0 t.inspectDay=0
 end
end
local sheet,point,refresh
local player=game.Players.LocalPlayer
function Trip.read(s,root)
 local a=route.read(s,root)
 if not a then return end
 local f=workspace:FindFirstChild("Frontier")
 local yard=f and f:FindFirstChild("Roundhouse")
 local bay=yard and yard:FindFirstChild("Shed_09")
 local plate=bay and bay:FindFirstChild("Plate")
 if not plate then return end
 a.exports=saves a.savedDay=savedDay
 a.guide=s.objective.guide
 local gui=player.PlayerGui
 local marker=gui:FindFirstChild("FieldBearing",true)
 local text=marker and marker:FindFirstChildOfClass("TextLabel")
 a.bearing=if marker and marker.Visible and text then text.Text else ""
 a.speaking=gui:FindFirstChild("Conversation",true)~=nil
 a.orders=s.town.orders a.read=s.town.readDay a.inspected=s.town.inspectDay
 a.hidden=bay:FindFirstChild("Covered stock")~=nil
 a.tank=bay:FindFirstChild("WestTek_TankCar_17")~=nil
 local lamp=bay:FindFirstChild("Hand lamp")
 local light=lamp and lamp:FindFirstChildWhichIsA("SpotLight",true)
 a.illuminated=light and light.Enabled
 a.prompts=0
 for _,p in plate:GetDescendants() do
  if p:IsA("ProximityPrompt") and p.Enabled then a.prompts+=1 end
 end
 local props=workspace:FindFirstChild("Interactives")
 local pack=props and props:FindFirstChild("Bullhorn's pack")
 a.pack=pack~=nil
 local sign=pack and pack:FindFirstChild("Signal")
 a.flag=if sign then sign.Enabled else false
 a.inez=props and props:FindFirstChild("Inez")~=nil or false
 a.choice=0
 for _,v in s.decisions do
  if v.title=="West barn 09" then a.choice=v.choice a.entry=v.day end
 end
 a.discovery=s.discovery~=nil
 point=root.Position
 if not sheet then
  sheet=Instance.new("Frame")
  local Chart=require(player.PlayerScripts.Game.RailChart)
  refresh=Chart.draw(sheet,s,{tracked=function() return nil end,pos=function() return point end})
 else refresh(s) end
 local pin=sheet:FindFirstChild("DiscoveryPin",true)
 a.marker=pin~=nil
 if pin then
  a.px=math.round((pin.Position.X.Offset+3-283)/.696)
  a.pz=math.round((pin.Position.Y.Offset+3-214)/.471)
  a.exact=math.abs(a.px-plate.Position.X)<1 and math.abs(a.pz-plate.Position.Z)<1
 end
 return a
end
function Trip.exercise(signal,reports,leader,await,all)
 local count,guest=0,nil
 for pl in reports do
  count+=1
  if pl~=leader then guest=pl end
 end
 local function at(pl) return reports[pl].opening end
 local function tell(pl,cmd) signal:FireClient(pl,"Opening",cmd) end
 local function log(label)
  local a=table.clone(at(guest))
  a.event=label a.day=reports[guest].day a.hostGuide=at(leader).guide
  table.insert(Trip.log,a)
 end
 local function save(n)
  task.wait(.46)
  signal:FireClient(leader,"Export",{})
  await("Checkpoint "..n,7,function() return at(leader).exports==n end)
  task.wait(.43)
 end
 local function hidden(a)
  return a and a.hidden and a.illuminated==false and not a.tank and a.prompts==0 and not a.discovery and not a.marker and a.choice==0
   and not a.inez and not a.orders and a.read==0 and a.inspected==0
 end
 local function known(a)
  return a and a.pack and not a.flag and a.orders and a.read==51 and not a.hidden and a.tank and a.prompts==1
   and a.discovery and a.illuminated and a.inez and a.marker and a.exact
 end
 all("No gate prompt or pin at deployment",12,function(s) return hidden(s.opening) and not s.opening.pack end)
 save(1)
 signal:FireClient(leader,"Stage",{day=50,count=count})
 all("No leak while the last night clock runs",8,function(s)
  return s.day==50 and s.phase==3 and hidden(s.opening) and not s.opening.pack
 end)
 log("Sealed")
 all("Dawn exposes the pack only",9,function(s)
  local a=s.opening
  return s.day==51 and s.phase==1 and hidden(a) and a.pack and a.flag and a.guide=="Pack"
 end)
 log("Pack")
 tell(leader,{prompt="Bullhorn"})
 all("Orders reveal a shared stop with correct coordinates",8,function(s)
  local a=s.opening
  return known(a) and a.inspected==0 and a.choice==3 and a.entry==0 and
   (if s.leader then a.speaking and a.guide=="Inez" else a.guide=="Site" and string.find(a.bearing,"BRIDGE"))
 end)
 log("Orders")
 tell(guest,{walk={{0,-27},{0,-80},{-4,-94},{-16,-93},{-30,-85},{-44,-71}},label="Apron"})
 await("Follow the bridge and west apron",20,function()
  local a=at(guest)
  return a.at=="Apron" and string.find(a.bearing,"BAY 09")
 end)
 log("Apron")
 tell(guest,{walk={{-51,-53},{-68,-56},{-95,-60}},label="Door"})
 await("Reach the plate on foot",14,function() return at(guest).at=="Door" end)
 tell(guest,{prompt="Inspect Bay 09"})
 all("Guest visit recorded once for everyone",8,function(s,pl)
  local a=s.opening
  return known(a) and a.inspected==51 and a.choice==1 and a.entry==51 and (pl~=guest or a.speaking)
 end)
 log("Visited")
 local health=reports[guest].hp
 local stop=os.clock()+15
 await("Read at the plate without drawing district guards through the walls",18,function()
  assert(reports[guest].hp==health and at(guest).down==0,"Unprovoked damage in the west bay")
  return os.clock()>stop
 end)
 save(2)
 assert(at(leader).savedDay==51,"Missing visit on export")
 signal:FireClient(leader,"Stage",{day=49})
 all("Old save retires the sign, pack, interaction, choice and map stop",10,function(s)
  local a=s.opening
  return s.day==49 and hidden(a) and not a.pack and not a.speaking
 end)
 log("Rewound")
 task.wait(.52)
 signal:FireClient(leader,"RejoinRaid",{})
 all("Reopen the same campaign with a single pin and recorded visit",10,function(s)
  local a=s.opening
  return s.day==51 and known(a) and a.inspected==51 and a.choice==1 and a.entry==51 and not a.speaking
 end)
 log("Door restored")
end
return Trip
