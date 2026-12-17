local rb,fs=require("@lune/roblox"),require("@lune/fs")
local place=rb.deserializePlace(fs.readFile(require("@lune/process").args[1]))
local kit=place:GetService("ServerStorage"):FindFirstChild("SkyRigs")
if not kit then assert(not fs.isFile("kit/SkyRigs.rbxm")) return end
local rig=place:GetService("StarterPlayer").StarterCharacter
assert(rig.Humanoid.RigType==rb.Enum.HumanoidRigType.R15)
local links={}
for _,v in rig:GetDescendants() do
 if v:IsA("Motor6D") then assert(v.Part0 and v.Part1) links[v.Part1]=v.Part0 end
end
for _,side in {"Left","Right"} do
 for _,suffix in {"UpperLeg","LowerLeg","Foot","UpperArm","LowerArm","Hand"} do
  local p=rig[side..suffix]
  for _=1,15 do p=links[p] or p end
  assert(p==rig.HumanoidRootPart)
 end
end
for _,clip in kit.Clips:GetChildren() do
 assert(clip:FindFirstChild("UpperTorso",true) and #clip:GetChildren()>1)
end
assert(#kit.Clips:GetChildren()==10 and #kit.Outfits:GetChildren()==12)
local code=kit.ClockClient.Source
assert(code:find("DNC_Weather") and code:find("CycleWet") and not code:find("DNC_SetTime"))
for _,v in kit:GetDescendants() do assert(not v:IsA("LuaSourceContainer") or v==kit.ClockClient) end
print("PASS R15 limbs, clips, outfits, weather and script allowlist")
