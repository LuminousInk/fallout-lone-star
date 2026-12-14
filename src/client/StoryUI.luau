--!nonstrict
local YM=require(script.Parent.Yardmaster)
local UIS=game:GetService("UserInputService")
local StoryUI={}
function StoryUI.new(gui,ctx)
 local panel,dialog
 local api={}
 function api.active() return panel~=nil end
 function api.close()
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
  panel=YM.rect(gui,0,0,844,411,YM.ink,.035,12)
  panel.Name="Conversation" panel.ZIndex=76 panel.AnchorPoint=Vector2.new(.5,1)
  panel.Position=UDim2.fromScale(.5,.944)
  local scale=Instance.new("UIScale")
  local vp=workspace.CurrentCamera.ViewportSize
  scale.Scale=math.min(1.18,vp.X/920,vp.Y/540) scale.Parent=panel
  YM.rim(panel,YM.soft,2,.32)
  YM.label(panel,30,12,595,40,string.upper(data.speaker),21,YM.warning,true)
  YM.button(panel,685,14,130,33,"Q   LEAVE",api.close)
  YM.rect(panel,30,56,784,2,YM.soft,.25)
  local line=YM.label(panel,31,63,778,138,data.text,19,YM.paper)
  line.TextWrapped=true
  for i,choice in data.options do
   local b=YM.button(panel,30,204+(i-1)*64,784,57,"  "..i.."    "..choice,function() choose(i) end)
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
