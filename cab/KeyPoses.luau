-- Read local R15 poses directly. No external animation publishing or scripts.
local clips = {}
local bank = game:GetService("ReplicatedStorage"):WaitForChild("SkyRigs",60)
if bank then
 for _,seq in bank:WaitForChild("Clips"):GetChildren() do
  local tracks, duration = {}, 0
  local frames = seq:GetKeyframes()
  table.sort(frames,function(a,b) return a.Time<b.Time end)
  for _,frame in frames do
   duration=math.max(duration,frame.Time)
   for _,pose in frame:GetDescendants() do
    if pose:IsA("Pose") and pose.Weight>0 and pose.Name~="HumanoidRootPart" then
     local list=tracks[pose.Name] or {}
     tracks[pose.Name]=list
     table.insert(list,{frame.Time,pose.CFrame})
    end
   end
  end
  clips[seq.Name]={tracks=tracks,duration=duration}
 end
end
return function(name,t,joints,weight,armsOnly)
 local clip=clips[name]
 if not clip or clip.duration<=0 then return end
 t=t%clip.duration
 for part,keys in clip.tracks do
  local j=joints[part]
  if not j or (armsOnly and not (part:find("Arm") or part:find("Hand"))) then continue end
  local lo,hi=1,#keys
  while lo<hi do
   local mid=math.floor((lo+hi)/2)
   if keys[mid][1]<t then lo=mid+1 else hi=mid end
  end
  local a,b=keys[math.max(1,lo-1)],keys[lo]
  local alpha=math.clamp((t-a[1])/math.max(0.0001,b[1]-a[1]),0,1)
  j.Transform=j.Transform:Lerp(a[2]:Lerp(b[2],alpha),weight)
 end
end
