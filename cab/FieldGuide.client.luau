local players=game:GetService("Players")
local user=players.LocalPlayer
local gui=Instance.new("ScreenGui")
gui.Name="FieldGuide"
gui.DisplayOrder=28
gui.ResetOnSpawn=false
gui.Parent=user:WaitForChild("PlayerGui")
local camp=workspace:WaitForChild("Strawn",120)
if not camp then return end
local page=1
local pages={
 {"01   /   SIGN ON","Find the Charter Board at the Boneyard. Choose your billet and the crew's doctrine. Follow the First Watch strip for your next objective."},
 {"02   /   HANG A GATE","Search yard crates for 3 scrap. At the workshop, spend it on the first gate. Check the south, east and west approaches before starting the pumps."},
 {"03   /   SHARE THE WORK","Assign a settler at Workforce. The designated builder can press B or tap Build Camp at the marked lot. Use Pass Build to Next to hand over the tools. Building locks during a wave."},
 {"04   /   HOLD THE YARD","Sound the wave at the Pump when everyone is ready. Equip a weapon and intercept mutants before they reach the yard. If the hull reaches zero, the run ends. There is no retry."},
 {"05   /   HEAD OUT","After the wave, spend your earnings on supplies or take a freight job. Press M for navigation. The maintenance garage has a road map beside the power armor stand."},
}
local ink=Color3.fromRGB(28,34,30)
local amber=Color3.fromRGB(247,198,101)
local function make(kind,parent,x,y,w,h,text)
 local v=Instance.new(kind)
 v.Position=UDim2.fromOffset(x,y)
 v.Size=UDim2.fromOffset(w,h)
 v.BackgroundColor3=ink
 v.BorderSizePixel=0
 if text then
  v.Text=text
  v.TextWrapped=true
  v.TextSize=18
  v.TextColor3=amber
  v.Font=Enum.Font.RobotoMono
 end
 v.Parent=parent
 return v
end
local open=make("TextButton",gui,0,0,122,32,"J  GUIDE")
open.Position=UDim2.new(1,-132,0.69,0)
local card=make("Frame",gui,0,0,600,320)
card.AnchorPoint=Vector2.new(0.5,0.5)
card.Position=UDim2.fromScale(0.5,0.5)
card.Visible=false
local scale=Instance.new("UIScale",card)
local title=make("TextLabel",card,20,10,560,48,"")
title.TextSize=25
local body=make("TextLabel",card,30,64,540,176,"")
body.TextColor3=Color3.fromRGB(240,228,197)
body.TextSize=21
local map=make("Frame",card,30,18,1080,720)
Instance.new("UIScale",map).Scale=0.5
local back=make("TextButton",card,10,0,130,48,"BACK")
local survey=make("TextButton",card,148,0,130,48,"MAP")
local nextPage=make("TextButton",card,286,0,144,48,"NEXT")
local close=make("TextButton",card,438,0,152,48,"CLOSE")
local function resize()
 scale.Scale=math.min(1,(gui.AbsoluteSize.X-12)/600,(gui.AbsoluteSize.Y-12)/card.Size.Y.Offset)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
local function show(i)
 if camp:GetAttribute("GameOver") or user:GetAttribute("WorkshopOpen") then return end
 page=i
 local sheet=i==6
 if sheet and #map:GetChildren()==1 then
  local src=game.ReplicatedStorage:FindFirstChild("CountySheet")
  if not src then return end
  for _,v in src:GetChildren() do v:Clone().Parent=map end
 end
 title.Visible,body.Visible,map.Visible=not sheet,not sheet,sheet
 if not sheet then title.Text,body.Text=pages[i][1],pages[i][2] end
 card.Size=UDim2.fromOffset(600,if sheet then 444 else 320)
 for _,b in {back,survey,nextPage,close} do b.Position=UDim2.new(0,b.Position.X.Offset,1,-58) end
 back.Visible=i>1
 survey.Visible=not sheet
 nextPage.Text=if sheet then "START" elseif i==5 then "FINISH" else "NEXT"
 card.Visible=true
 open.Visible=false
 resize()
end
local function hide() card.Visible=false open.Visible=true end
local function toggle() if card.Visible then hide() else show(page) end end
open.Activated:Connect(toggle)
close.Activated:Connect(hide)
back.Activated:Connect(function() show(math.max(page-1,1)) end)
survey.Activated:Connect(function() show(6) end)
nextPage.Activated:Connect(function()
 if page==5 then hide() else show(page%6+1) end
end)
game:GetService("UserInputService").InputBegan:Connect(function(input,used)
 if not used and input.KeyCode==Enum.KeyCode.J then toggle() end
end)
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt,who)
 if prompt.Name=="ReadSurvey" and who==user then show(6) end
end)
camp:GetAttributeChangedSignal("remaining"):Connect(function()
 if (camp:GetAttribute("remaining") or 0)>0 then hide() end
end)
user:GetAttributeChangedSignal("WorkshopOpen"):Connect(hide)
local function intro()
 if camp:GetAttribute("Beat")==nil then return end
 if not user:GetAttribute("Trade") and camp:GetAttribute("wave")==0 then show(1) end
end
if camp:GetAttribute("Beat")==nil then camp:GetAttributeChangedSignal("Beat"):Once(intro) else intro() end
