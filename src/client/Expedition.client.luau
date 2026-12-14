--!nonstrict
-- Player shell. Interface and local effects never own campaign progress.
local Players=game:GetService("Players")
local pl=Players.LocalPlayer
local User=game:GetService("UserInputService")
local Run=game:GetService("RunService")

local RS=game:GetService("ReplicatedStorage")
local shared=RS:WaitForChild("Shared")
local C,R=require(shared:WaitForChild("Catalog")),require(shared:WaitForChild("Rules"))
local dispatch=RS:WaitForChild("Dispatch")
local FPS=require(script.Parent:WaitForChild("FPS"))
local Placement=require(script.Parent:WaitForChild("Placement"))
local Desk=require(script.Parent:WaitForChild("Desk"))
local V,U,rgb=Vector3.new,UDim2.new,Color3.fromRGB
local ink,paper,orange,sea,rust=rgb(16,26,28),rgb(255,242,213),rgb(255,188,77),rgb(123,225,193),rgb(224,87,52)
local gui=Instance.new("ScreenGui")
gui.Name="Dryline" gui.IgnoreGuiInset=true gui.ResetOnSpawn=false gui.DisplayOrder=7
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling gui.Parent=pl:WaitForChild("PlayerGui")
pcall(function()
 local core=game:GetService("StarterGui")
 core:SetCoreGuiEnabled(Enum.CoreGuiType.Chat,false)
 core:SetCoreGuiEnabled(Enum.CoreGuiType.Health,false)
 core:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,false)
 core:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false)
end)
local function rect(parent,x,y,w,h,c,alpha)
 local f=Instance.new("Frame")
 f.BorderSizePixel=0 f.BackgroundColor3=c or ink f.BackgroundTransparency=alpha or 0
 f.Position=U(0,x,0,y) f.Size=U(0,w,0,h) f.Parent=parent
 return f
end
local function text(parent,x,y,w,h,txt,n,color,font,align)
 local t=Instance.new("TextLabel")
 t.TextColor3=color or paper t.Font=font or Enum.Font.GothamBold t.TextSize=n
 t.BackgroundTransparency=1 t.Text=txt t.TextXAlignment=align or Enum.TextXAlignment.Left
 t.Position=U(0,x,0,y) t.Size=U(0,w,0,h) t.TextStrokeTransparency=.8 t.TextStrokeColor3=ink
 t.Parent=parent return t
end
local function scale(f)
 local u=Instance.new("UIScale") u.Parent=f
 local function resize() u.Scale=math.clamp(math.min(gui.AbsoluteSize.X/1200,gui.AbsoluteSize.Y/720),.55,1.55) end
 gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize) resize()
end
local function dock(parent,name,x,y,ax,ay,w,h)
 local f=rect(parent,0,0,w,h,ink,1) f.Name=name f.AnchorPoint=Vector2.new(x,y) f.Position=U(x,ax,y,ay) scale(f)
 return f
end
local function line(parent,w)
 local a=rect(parent,0,0,w,2,orange)
 return a
end
local function send(action,data) dispatch:FireServer(action,data or {}) end
local state,desk,car,tracking
local settings={fov=76,sensitivity=1,shake=1,volume=.8}
local intro=true
local function pos()
 local character=pl.Character
 local r=character and character:FindFirstChild("HumanoidRootPart")
 return if r then r.Position else Vector3.zero
end
local function current() return state end
local function track(id) tracking=id end
local function close()
 if desk then desk.close() end
 Placement.finish()
end
local function blocked()
 return intro or not state or state.down or car or Placement.active() or (desk and desk.page~=nil)
end
local center=Enum.TextXAlignment.Center
local right=Enum.TextXAlignment.Right
local bold=Enum.Font.GothamBold
local big=Enum.Font.GothamBlack
local ui=rect(gui,0,0,0,0,ink,1) ui.Size=UDim2.fromScale(1,1) ui.Name="FieldHUD"
local top=dock(ui,"Day",.5,0,0,13,328,53)
local back=rect(top,0,0,328,53,ink,.13)
rect(back,0,0,4,53,orange)
local phase=text(top,14,3,300,26,"",17,paper,bold,center)
local direction=text(top,7,28,314,20,"",13,orange,bold,center)
local objective=dock(ui,"Town",1,0,-20,22,226,99)
rect(objective,0,0,226,72,ink,.16)
text(objective,14,6,175,25,"DRYLINE  STATION",14,paper,bold)
local corePct=text(objective,140,5,71,25,"100%",15,sea,bold,right)
local coreBar=rect(rect(objective,14,34,198,4,rgb(75,80,68)),0,0,198,4,sea)
local resources=text(objective,14,41,203,23,"",13,orange,bold)
local votes=text(objective,0,76,225,22,"",14,paper,bold,right)
votes.TextStrokeTransparency=.24
local left=dock(ui,"VitalSigns",0,1,20,-45,264,92)
rect(left,0,0,264,92,ink,.15)
rect(left,0,0,4,92,sea)
local health=text(left,15,6,120,27,"",19,paper,big)
local meds=text(left,132,6,115,27,"",15,sea,bold,right)
local healthbar=rect(rect(left,15,37,232,7,rgb(66,76,74)),0,0,232,7,sea)
local stamina=rect(rect(left,15,49,232,3,rgb(66,76,74)),0,0,232,3,orange)
local bag=text(left,15,59,245,25,"",14,paper,bold)
local gun=dock(ui,"Equipment",1,1,-20,-45,217,92)
rect(gun,0,0,217,92,ink,.15) rect(gun,213,0,4,92,orange)
local name=text(gun,12,5,187,22,"EMBER",14,orange,bold,right)
local ammo=text(gun,9,27,190,39,"",34,paper,big,right)
local reload=text(gun,10,65,189,21,"",13,sea,bold,right)
local hot=dock(ui,"Guide",.5,1,0,-11,1120,27)
local hint=text(hot,0,0,1120,27,"[B] BUILD      [T] TOWN      [M] MAP      [K] SKILLS      [V] TRADE      [J] CREW      [P] PACTS      [L] GUIDE",14,paper,bold,center)
hint.TextStrokeTransparency=.12
local quest=dock(ui,"Contract",0,0,20,74,301,66)
rect(quest,0,0,301,66,ink,.22) rect(quest,0,0,3,66,orange)
local taskName=text(quest,14,4,280,25,"",15,orange,bold)
local detail=text(quest,14,28,282,32,"",14,paper,Enum.Font.GothamMedium)
detail.TextWrapped=true
local waypoint=rect(ui,0,0,138,23,ink,.16) waypoint.AnchorPoint=Vector2.new(.5,.5)
local pointText=text(waypoint,0,0,138,23,"",12,orange,bold,center)
local carbox=dock(gui,"MotorPool",.5,1,0,-30,740,66)
rect(carbox,0,0,740,66,ink,.08)
local carInfo=text(carbox,0,3,740,30,"",19,orange,bold,center)
text(carbox,0,35,740,23,"W S   drive     /     A D   turn     /     F   leave vehicle     /     Truck auto-loads your pack",15,paper,bold,center)
carbox.Visible=false
local introUI=rect(gui,0,0,0,0,ink,1) introUI.Size=UDim2.fromScale(1,1) introUI.Name="Title"
local veil=rect(introUI,0,0,0,0,ink,.015) veil.Size=UDim2.fromScale(1,1)
local grad=Instance.new("UIGradient")
grad.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.02),NumberSequenceKeypoint.new(.32,.20),NumberSequenceKeypoint.new(.66,.93),NumberSequenceKeypoint.new(1,1)})
grad.Parent=veil
local introStack=dock(introUI,"TitleCard",0,.5,math.max(36,gui.AbsoluteSize.X*.065),0,530,436)
text(introStack,0,0,52,58,"★",43,orange,Enum.Font.GothamBlack)
text(introStack,56,6,409,43,"D R Y L I N E    /    W E S T   T E X A S",15,paper,bold)
rect(introStack,0,63,416,3,orange)
text(introStack,-3,78,500,59,"F A L L O U T",42,paper,big)
local title=text(introStack,-6,128,542,89,"LONE STAR",85,orange,big)
title.TextStrokeTransparency=.5
rect(introStack,0,229,417,1,paper,.52)
text(introStack,0,243,490,31,"Restore the last water station.",23,paper,bold)
text(introStack,0,276,490,30,"Build by day. Hold the line at night.",19,paper,Enum.Font.GothamMedium)
local start=Instance.new("TextButton")
start.Name="Deploy" start.Position=U(0,0,0,334) start.Size=U(0,320,0,62) start.Modal=true start.BackgroundColor3=orange
start.Font=big start.TextSize=19 start.BorderSizePixel=0 start.TextColor3=ink start.Text="ARRIVING…" start.Parent=introStack
text(introStack,0,409,433,25,"1–4 PLAYERS     /     CO-OP SURVIVAL",13,paper,bold)
Players.PlayerAdded:Connect(function() if not intro then pcall(function() game:GetService('StarterGui'):SetCoreGuiEnabled(Enum.CoreGuiType.Chat,true) end) end end)
local function deploy()
 if not intro or not state then return end
 intro=false introUI:Destroy()
 if #Players:GetPlayers()>1 then pcall(function() game:GetService('StarterGui'):SetCoreGuiEnabled(Enum.CoreGuiType.Chat,true) end) end
 workspace.CurrentCamera.CameraType=Enum.CameraType.Custom
 send("Deploy")
end
start.Activated:Connect(deploy)
local toast=dock(gui,"Notice",.5,0,0,133,540,40)
toast.Visible=false toast.ZIndex=10
local message=text(toast,0,0,540,40,"",17,paper,bold,center) message.BackgroundTransparency=.13 message.BackgroundColor3=ink
local hide=0
local function notify(txt)
 message.Text=tostring(txt) hide=os.clock()+3.4 toast.Visible=true
end
desk=Desk.new(gui,{send=send,state=current,pos=pos,waypoint=track,close=close,notify=notify,settings=settings,
 place=function(id) close() Placement.begin(id) end})
local function toggle(page)
 if not state or intro or car or state.down or Placement.active() then return end
 if desk.page==page then close() else desk.open(page) desk.refresh(state) end
end
Placement.start({state=current,send=send,notify=notify,close=close})
FPS.start({state=current,send=send,blocked=blocked,settings=function() return settings end})
local pages={B="Build",M="Map",V="Trade",K="Skills",T="Town",P="Pacts",J="Crew",L="Fieldbook"}
User.InputBegan:Connect(function(input,processed)
 if User:GetFocusedTextBox() then return end
 local k=input.KeyCode.Name
 if intro then if k=="Return" or k=="Space" then deploy() end return end
 if processed then return end
 if car then if k=="F" then send("Drive",{leave=true}) end return end
 if k=="Q" and not Placement.active() then close() return end
 if pages[k] then toggle(pages[k]) return end
 if blocked() then return end
 if k=="G" then send("Ready") elseif k=="H" then send("Med") end
end)
local function repaint(s)
 local p,t=s.p,s.town
 local raid=t.phase==4
 local power=s.grid.power
 phase.Text=("DAY  %02d    /    %s    %d:%02d"):format(t.day,string.upper(C.phases[t.phase]),math.floor(s.clock/60),s.clock%60)
 phase.TextColor3=if raid then orange else paper
 health.Text=("%d / %d"):format(s.hp,s.maxHp)
 healthbar.Size=U(math.clamp(s.hp/s.maxHp,0,1),0,1,0)
 healthbar.BackgroundColor3=if s.hp<40 then rust else sea
 meds.Text=if p.armor then "ATLAS  "..t.frameTier else "[H]  "..p.meds.." KITS"
 bag.Text=("LV %d     PACK %d/%d     %d CAPS"):format(p.level,p.bag,R.capacity(p),p.caps)
 name.Text=string.upper(C.weapons[s.weapon].name).."    /    0"..s.weapon
 ammo.Text=("%02d    /    %03d"):format(s.ammo,s.reserve)
 reload.Text=if s.reloading then "RELOADING" elseif s.ammo==0 then (if s.reserve>0 then "[R]  RELOAD" else "[V]  BUY AMMO") else " [R]   RELOAD"
 corePct.Text=math.ceil(t.core/t.maxCore*100).."%"
 coreBar.Size=U(t.core/t.maxCore,0,1,0)
 resources.Text=("%d SCRAP    /    %d of %d MW"):format(t.scrap,s.grid.load,power)
 votes.Text=if raid then "◈   "..s.arrival.." HOSTILES" else (if s.ready then "READY" else "[G]  SKIP PHASE").."   "..s.votes.."/"..s.players
 if s.down then
  taskName.Text="DOWN   /   "..s.down.."s" detail.Text="Wait for revival or return to town."
 elseif raid then
  taskName.Text="HOLD DRYLINE" detail.Text="Protect the tank. Repair in [T] Town."
 elseif p.points>0 and t.day==1 then
  taskName.Text="MAKE YOUR MARK" detail.Text="Spend "..p.points.." attribute points in [K] Skills."
 elseif tracking then
  local l=C.locations[tracking]
  taskName.Text=string.upper(l.name)
  detail.Text=if t.claimed[tracking] then "Destination secured  •  [M] Routes" else l.detail
 elseif t.phase==3 then taskName.Text="RETURN TO DRYLINE" detail.Text="Set defenses before the siren."
 elseif t.day>=3 and t.faction==0 then taskName.Text="CHOOSE AN ALLY" detail.Text="Visit [P] Pacts to pledge allegiance."
 else taskName.Text="SUPPLY RUN" detail.Text="Open cases with E. Build with B." end
 if s.down and (desk.page or Placement.active()) then close() end
 if s.car and not car then close() end
 if car and not s.car then workspace.CurrentCamera.CameraType=Enum.CameraType.Custom end
 car=s.car
 if car then carInfo.Text=("%s     /     FUEL %d%%     /     BODY %d%%     /     CARGO %d"):format(string.upper(car.name),car.fuel,car.condition,car.cargo) end
 desk.refresh(s)
end
dispatch.OnClientEvent:Connect(function(kind,data)
 if kind=="State" then
  state=data
  if intro then start.Text="ENTER DRYLINE    /    PLAY" end
  repaint(data)
 elseif kind=="Notice" then notify(data)
 elseif kind=="Menu" then toggle(data)
 elseif kind=="SaveCode" then desk.code(data)
 else FPS.effect(kind,data) end
end)
local function held(key) return if User:IsKeyDown(Enum.KeyCode[key]) then 1 else 0 end
local driven=0
local cardinal={"N","NE","E","SE","S","SW","W","NW"}
Run:BindToRenderStep("DrylineInterface",Enum.RenderPriority.Camera.Value+8,function(dt)
 local cam=workspace.CurrentCamera
 local now=os.clock()
 ui.Visible=not intro and not desk.page and not Placement.active() and not car
 carbox.Visible=car~=nil
 if now>hide then toast.Visible=false end
 if intro then
  cam.CameraType=Enum.CameraType.Scriptable cam.FieldOfView=55
  cam.CFrame=CFrame.lookAt(V(-36+math.sin(now*.095)*7,10+math.sin(now*.19)*1.3,66),V(-17,13,-4))
  cam.Focus=CFrame.new(0,11,0)
  User.MouseBehavior=Enum.MouseBehavior.Default User.MouseIconEnabled=true
  pl:Move(Vector3.zero,false)
  return
 end
 if desk.page then
  User.MouseIconEnabled=true User.MouseBehavior=Enum.MouseBehavior.Default pl:Move(Vector3.zero,false)
 end
 if not state then return end
 if car then
  local r=pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
  if r then
   cam.CameraType=Enum.CameraType.Scriptable
   cam.CFrame=cam.CFrame:Lerp(CFrame.lookAt(r.Position-r.CFrame.LookVector*19+V(0,8,0),r.Position+r.CFrame.LookVector*7),1-math.exp(-12*dt))
  end
  if now>=driven and car.driver then
   driven=now+.085 send("Drive",{throttle=held("W")-held("S"),turn=held("D")-held("A")})
  end
  return
 end
 if not ui.Visible then return end
 local look=cam.CFrame.LookVector
 local heading=math.deg(math.atan2(look.X,-look.Z))%360
 direction.Text=("%03d°    •    %s    /    %s"):format(heading,cardinal[1+math.floor((heading+22.5)/45)%8],if state.town.phase==4 then "DEFEND" else "DRYLINE COUNTY")
 stamina.Size=U(FPS.stamina()*.01,0,1,0)
 local id=if state.town.phase==4 or state.town.phase==3 then 1 else tracking
 waypoint.Visible=false
 if id then
  local loc=C.locations[id]
  local point=V(loc.x,9,loc.z)
  local d=(pos()-point).Magnitude
  local v,visible=cam:WorldToViewportPoint(point)
  if d>22 then
   waypoint.Visible=true
   local x=math.clamp(v.X,78,cam.ViewportSize.X-78)
   if not visible and v.Z<0 then x=if v.X>cam.ViewportSize.X*.5 then 78 else cam.ViewportSize.X-78 end
   waypoint.Position=U(0,x,0,math.clamp(v.Y,130,cam.ViewportSize.Y-140))
   pointText.Text=("◆  %s  %d"):format(string.upper(string.sub(loc.name,1,7)),d)
  end
 end
end)
send("Sync")


