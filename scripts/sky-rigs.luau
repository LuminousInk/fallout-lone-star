local rb,fs=require("@lune/roblox"),require("@lune/fs")
local function source(id)
 return rb.deserializeModel(fs.readFile(".private/fallout16/"..id..".rbxm"))[1]
end
local bank=rb.Instance.new("Folder")
bank.Name="SkyRigs"
local sky=source(101208630296397)
local s=sky:FindFirstChild("ClockClient",true).Source
s=s:gsub('local setTime = [^\n]+','')
s=s:sub(1,assert(s:find("local clockButton",1,true))-1)..s:sub((assert(s:find("local function getIcon",1,true))))
s=s:gsub("atmo%.Color = atm:Lerp%(GREY, wet%)",'Lighting:SetAttribute("CycleColor", atm:Lerp(GREY,wet))')
s=s:gsub("atmo%.Density = 0.3 %+ wet %* 0.4",'Lighting:SetAttribute("CycleWet",wet)')
s=s:gsub("atmo%.Haze = cur%.haze",'Lighting:SetAttribute("CycleHaze",cur.haze)')
s=s:gsub("local t = getClockTime%(%)","camera = workspace.CurrentCamera if not camera then return end local t = getClockTime()")
s=s:gsub("rainPart.Anchored = true","rainPart.Anchored = true rainPart.CastShadow = false")
s=s:gsub("UDim2.new%(0.5, 0, 0, 6%)","UDim2.new(0.5, 0, 0, 6)")
local weather=rb.Instance.new("ModuleScript")
weather.Name="ClockClient"
weather.Source=s.."\nreturn true"
require("@lune/luau").compile(weather.Source)
weather.Parent=bank
local clips=rb.Instance.new("Folder")
clips.Name="Clips"
clips.Parent=bank
for _,id in {18508088702,3631707712,13651935545,134326820545987} do
 for _,v in source(id):GetDescendants() do
  if v:IsA("KeyframeSequence") and v:FindFirstChild("UpperTorso",true) and v.Name~="Test" and v.Name~="Automatic Save" then
   if id==13651935545 then v.Name="Idle" end
   if v.Name=="Idle" then
    local frames={}
    for _,frame in v:GetChildren() do if frame:IsA("Keyframe") then table.insert(frames,frame) end end
    table.sort(frames,function(a,b) return a.Time<b.Time end)
    for i,frame in frames do if i<#frames and (i-1)%4~=0 then frame:Destroy() end end
   end
   v.Parent=clips
  end
 end
end
local suits=rb.Instance.new("Folder")
suits.Name="Outfits"
suits.Parent=bank
local seen={}
local COLORS={"Head","Torso","LeftArm","RightArm","LeftLeg","RightLeg"}
-- R6 morph mannequins become R15 outfits: only the clothing templates and body colours are kept,
-- so every entry dresses the single R15 StarterCharacter. Robot and creature morphs are skipped (no shirt and pants).
for _,id in {77481310,1872850558,397190216,10354502211} do
 for _,m in source(id):GetDescendants() do
  if not m:IsA("Model") or not m:FindFirstChildOfClass("Humanoid") then continue end
  local top,pants=m:FindFirstChildOfClass("Shirt"),m:FindFirstChildOfClass("Pants")
  if not top or not pants or top.ShirtTemplate=="" or pants.PantsTemplate=="" then continue end
  local key=top.ShirtTemplate.."|"..pants.PantsTemplate
  if seen[key] then continue end
  seen[key]=true
  local f=rb.Instance.new("Folder")
  local name=m.Name
  if name:match("^%s*$") then
   name=if suits:FindFirstChild("Salvager") then "Morph "..(top.ShirtTemplate:match("%d+$") or #suits:GetChildren()) else "Salvager"
  end
  f.Name=name
  if suits:FindFirstChild(f.Name) then continue end
  f:SetAttribute("Shirt",top.ShirtTemplate)
  f:SetAttribute("Pants",pants.PantsTemplate)
  local bc=m:FindFirstChildOfClass("BodyColors")
  if bc then
   for _,limb in COLORS do f:SetAttribute(limb.."Color",(bc::any)[limb.."Color3"]) end
  end
  f.Parent=suits
 end
end
local rig=source(15045423948):FindFirstChildWhichIsA("Humanoid",true).Parent
rig.Name="StarterCharacter"
rig.PrimaryPart=rig.HumanoidRootPart
rig.AnimSaves:Destroy()
for _,v in rig:GetDescendants() do
 if v:IsA("BasePart") then v.Anchored=false end
end
rig.Parent=bank
for _,v in bank:GetDescendants() do assert(not v:IsA("LuaSourceContainer") or v==weather) end
print(#clips:GetChildren(),#suits:GetChildren(),rig.Humanoid.RigType)
fs.writeFile("kit/SkyRigs.rbxm",rb.serializeModel({bank}))
