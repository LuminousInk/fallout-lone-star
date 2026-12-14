--!nonstrict
local YM=require(script.Parent.Yardmaster)
local UIS=game:GetService("UserInputService")
local StoryUI={}
local Metrics=game:GetService("TextService")
local ivory=Color3.fromRGB(250,240,205)
local gold=Color3.fromRGB(255,199,86)
local dark=Color3.fromRGB(18,21,20)
local face=Enum.Font.RobotoCondensed
local function height(value,width,size)
 return Metrics:GetTextSize(value,size,face,Vector2.new(width,1024)).Y
end
local visibleFace={Mouth=true,Expression=true,Eye=true,Reflex=true,Iris=true,Pupil=true,Catchlight=true}
local people={Medic=true,Driver=true,Scout=true,Engineer=true,Officer=true}
-- The listener drives only local mesh scale. Keep the server rig, joint pivots
-- and hit bounds unchanged, and restore every mesh when the panel closes.
local function expression(frame)
 local time=os.clock()-frame.start
 local blink=math.clamp(1-math.abs((time+2.16)%4.13-.1)/.096,0,1)
 local talk=if time<frame.span then math.max(0,math.sin(time*3.01)+.64)*(.4+.6*math.sin(time*13.2)^2) else 0
 for mesh,base in frame.faces do
  if not mesh.Parent then continue end
  local name=mesh.Parent.Name
  if name=="Mouth" or name=="Expression" then
   mesh.Scale=base*Vector3.new(1-.072*talk,1+.72*talk,1+.09*talk)
  else
   mesh.Scale=base*Vector3.new(1,1-.95*blink,1-.72*blink)
  end
 end
end
function StoryUI.new(gui,ctx)
 local panel,dialog,framing
 local player=game:GetService("Players").LocalPlayer
 local V=Vector3.new
 local api={}
 function api.active() return panel~=nil end
 function api.frame(cam)
  if not framing then return end
  local root=framing.root
  if not root.Parent then return api.close() end
  expression(framing)
  local basis=root.CFrame
  local size=framing.height
  local target=basis.Position+V(0,size-(if size>8 then 4.02 else 3.25),0)
  local eye=basis.Position+basis.LookVector*7.7+basis.RightVector*2.5+V(0,size-1.7,0)
  cam.CameraType=Enum.CameraType.Scriptable
  cam.FieldOfView=47
  cam.CFrame=CFrame.lookAt(eye,target)
  cam.Focus=CFrame.new(target)
  for part in framing.hidden do part.LocalTransparencyModifier=1 end
 end
 function api.close()
  if framing then
   local cam=workspace.CurrentCamera
   if framing.root.Parent then framing.root:SetAttribute("SpeakingUntil",nil) end
   for mesh,base in framing.faces do if mesh.Parent then mesh.Scale=base end end
   for part,old in framing.hidden do if part.Parent then part.LocalTransparencyModifier=old end end
   cam.CFrame=framing.cf cam.Focus=framing.focus cam.FieldOfView=framing.fov cam.CameraType=framing.mode
   framing=nil
  end
  if panel then panel:Destroy() end
  panel=nil dialog=nil
 end
 local function choose(ix)
  if not dialog or not dialog.options[ix] then return end
  local serial=dialog.serial
  api.close()
  ctx.send("Reply",{id=ix,serial=serial})
 end
 function api.show(data)
  api.close()
  dialog=data
  local actor=workspace.Interactives:FindFirstChild(data.actor or data.speaker)
  local kind=actor and actor:GetAttribute("Kind")
  if actor and actor:IsA("Model") and actor.PrimaryPart and kind and (kind:sub(1,5)=="Envoy" or people[kind]) then
   local cam=workspace.CurrentCamera
   framing={root=actor.PrimaryPart,height=actor:GetAttribute("NameplateHeight") or (5.95*(actor:GetAttribute("RigScale") or 1)),hidden={},
    start=os.clock(),span=math.clamp(#data.text/18,1.1,14),faces={},
    mode=cam.CameraType,cf=cam.CFrame,focus=cam.Focus,fov=cam.FieldOfView}
   framing.root:SetAttribute("SpeakingUntil",framing.start+framing.span)
   for _,part in actor:GetChildren() do
    if visibleFace[part.Name] then
     local mesh=part:FindFirstChildOfClass("SpecialMesh")
     if mesh then framing.faces[mesh]=mesh.Scale end
    end
   end
   if player.Character then
    for _,part in player.Character:GetDescendants() do
     if part:IsA("BasePart") then framing.hidden[part]=part.LocalTransparencyModifier end
    end
   end
  end
  local width=680
  local body=math.max(23,height(data.text,width-42,18)+3)
  local y=34+body
  panel=YM.rect(gui,0,0,width,1,dark,1)
  panel.Name="Conversation" panel.ZIndex=76 panel.AnchorPoint=Vector2.new(.5,1)
  panel.Position=UDim2.fromScale(.5,.955)
  local strip=YM.rect(panel,0,0,width,y,dark,.17,4)
  YM.rect(strip,0,1,3,y-2,gold,.06)
  local name=YM.label(strip,17,1,width-136,27,string.upper(data.speaker),17,gold,true)
  name.Font=Enum.Font.GothamBold name.TextTruncate=Enum.TextTruncate.AtEnd
  local leave=YM.button(strip,width-101,3,96,23,"Q   LEAVE",api.close)
  leave.TextSize=15 leave.TextColor3=ivory leave.BackgroundTransparency=1
  local line=YM.label(strip,17,26,width-34,body,data.text,18,ivory)
  line.Font=face line.TextWrapped=true line.TextYAlignment=Enum.TextYAlignment.Top
  for i,choice in data.options do
   local h=math.max(31,height(choice,width-64,17)+11)
   y+=3
   local b=Instance.new("TextButton")
   b.Name="Response"..i b.Size=UDim2.fromOffset(width,h) b.Position=UDim2.fromOffset(0,y)
   b.AutoButtonColor=false b.BackgroundTransparency=.24 b.BackgroundColor3=dark
   b.Text="" b.Modal=true b.BorderSizePixel=0 b.Parent=panel
   local key=YM.label(b,8,0,29,h,i,18,gold,true,Enum.TextXAlignment.Center)
   local text=YM.label(b,42,0,width-56,h,choice,17,ivory)
   text.TextWrapped=true text.Font=face
   local function highlight(on)
    b.BackgroundTransparency=if on then .06 else .24
    b.BackgroundColor3=if on then gold else dark
    text.TextColor3=if on then dark else ivory
    key.TextColor3=if on then dark else gold
   end
   b.MouseEnter:Connect(function() highlight(true) end)
   b.MouseLeave:Connect(function() highlight(false) end)
   b.SelectionGained:Connect(function() highlight(true) end)
   b.SelectionLost:Connect(function() highlight(false) end)
   b.Activated:Connect(function() choose(i) end)
   y+=h
  end
  panel.Size=UDim2.fromOffset(width,y)
  local scale=Instance.new("UIScale")
  local function resize()
   local vp=workspace.CurrentCamera.ViewportSize
   scale.Scale=math.min(1.13,vp.X*.82/width,vp.Y*.36/y)
  end
  resize()
  scale.Parent=panel
  local sizeChanged=workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)
  panel.Destroying:Once(function() sizeChanged:Disconnect() end)
 end
 UIS.InputBegan:Connect(function(input,processed)
  if not dialog or processed then return end
  if input.KeyCode==Enum.KeyCode.Q then return api.close() end
  for i,key in {Enum.KeyCode.One,Enum.KeyCode.Two,Enum.KeyCode.Three} do if input.KeyCode==key then choose(i) return end end
 end)
 return api
end
return StoryUI
