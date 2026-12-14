--!nonstrict
local YM=require(script.Parent.Yardmaster)
local UIS=game:GetService("UserInputService")
local StoryUI={}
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
  local first=if framing then 178 else 204
  local pitch=if framing then 55 else 64
  panel=YM.rect(gui,0,0,844,first+#data.options*pitch+13,YM.ink,.055,12)
  panel.Name="Conversation" panel.ZIndex=76 panel.AnchorPoint=Vector2.new(.5,1)
  panel.Position=UDim2.fromScale(.5,.963)
  local scale=Instance.new("UIScale")
  local vp=workspace.CurrentCamera.ViewportSize
  scale.Scale=math.min(1.18,vp.X/920,vp.Y/(if framing then 650 else 540)) scale.Parent=panel
  YM.rim(panel,YM.soft,2,.32)
  YM.label(panel,30,12,595,40,string.upper(data.speaker),21,YM.warning,true)
  YM.button(panel,685,14,130,33,"Q   LEAVE",api.close)
  YM.rect(panel,30,56,784,2,YM.soft,.25)
  local line=YM.label(panel,31,63,778,first-70,data.text,19,YM.paper)
  line.TextWrapped=true
  for i,choice in data.options do
   local b=YM.button(panel,30,first+(i-1)*pitch,784,pitch-7,"  "..i.."    "..choice,function() choose(i) end)
   b.TextWrapped=true b.TextXAlignment=Enum.TextXAlignment.Left b.Modal=true
  end
 end
 UIS.InputBegan:Connect(function(input,processed)
  if not dialog or processed then return end
  if input.KeyCode==Enum.KeyCode.Q then return api.close() end
  for i,key in {Enum.KeyCode.One,Enum.KeyCode.Two,Enum.KeyCode.Three} do if input.KeyCode==key then choose(i) return end end
 end)
 return api
end
return StoryUI
