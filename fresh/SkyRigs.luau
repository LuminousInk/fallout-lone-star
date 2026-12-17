-- Adapted from DayNightClock by CMETANKAILOVEMM2. Server owns time.
return function(players)
 local bank=game.ServerStorage:FindFirstChild("SkyRigs")
 if not bank then return end
 local starter=bank:FindFirstChild("StarterCharacter")
 if starter then starter.Parent=game.StarterPlayer end
 local outfits=bank.Outfits:GetChildren()
 table.sort(outfits,function(a,b) return a.Name<b.Name end)
 local function dress(p,char)
  local h=char:WaitForChild("Humanoid",10)
  if not h or h.RigType~=Enum.HumanoidRigType.R15 then return end
  local outfit=outfits[(math.abs(p.UserId)%#outfits)+1]
  for _,kind in {"Shirt","Pants"} do
   local item=char:FindFirstChildOfClass(kind) or Instance.new(kind)
   item[kind.."Template"]=outfit:GetAttribute(kind)
   item.Parent=char
  end
  if outfit:GetAttribute("TorsoColor") then
   local colors=char:FindFirstChildOfClass("BodyColors") or Instance.new("BodyColors")
   for _,limb in {"Head","Torso","LeftArm","RightArm","LeftLeg","RightLeg"} do
    local c=outfit:GetAttribute(limb.."Color")
    if c then colors[limb.."Color3"]=c end
   end
   colors.Parent=char
  end
 end
 local function join(p)
  p.CharacterAdded:Connect(function(char) dress(p,char) end)
  if p.Character then task.spawn(dress,p,p.Character) end
 end
 players.PlayerAdded:Connect(join)
 for _,p in players:GetPlayers() do join(p) end
 workspace:SetAttribute("DNC_StartTime",16.4)
 workspace:SetAttribute("DNC_Speed",1.5)
 workspace:SetAttribute("DNC_Weather","Clear")
 workspace:SetAttribute("DNC_StartStamp",workspace:GetServerTimeNow())
 local stance=Instance.new("RemoteEvent")
 stance.Name="Stance"
 stance.OnServerEvent:Connect(function(player,low)
  if type(low)~="boolean" then return end
  local char=player.Character
  local h=char and char:FindFirstChildOfClass("Humanoid")
  if not h or h.Health<=0 or low==(h:GetAttribute("Crouched")==true) then return end
  if low then
   if h.SeatPart or h.WalkSpeed<=0 then return end
   h:SetAttribute("StandingSpeed",h.WalkSpeed)
   h.WalkSpeed=math.min(8,h.WalkSpeed)
  else
   local speed=h:GetAttribute("StandingSpeed")
   if speed and h.WalkSpeed==math.min(8,speed) then h.WalkSpeed=speed end
   h:SetAttribute("StandingSpeed",nil)
  end
  h:SetAttribute("Crouched",low)
 end)
 stance.Parent=bank
 bank.Parent=game.ReplicatedStorage
 task.spawn(function()
  local rng=Random.new()
  while task.wait(120) do
   local r=rng:NextNumber()
   workspace:SetAttribute("DNC_Weather",if r<0.5 then "Clear" elseif r<0.8 then "Cloudy" else "Rain")
  end
 end)
end
