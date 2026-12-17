local players=game:GetService("Players")
local user=players.LocalPlayer
local bank=game.ReplicatedStorage:WaitForChild("SkyRigs",60)
if not bank then return end
task.spawn(require,bank:WaitForChild("ClockClient"))
local pose=require(script.Parent.KeyPoses)
local bodies={}
local function add(p)
 local function spawned(char)
  local h=char:WaitForChild("Humanoid",10)
  if not h or p.Character~=char or h.RigType~=Enum.HumanoidRigType.R15 then return end
  bodies[p]={char=char,h=h,joints={},nextScan=0}
 end
 p.CharacterAdded:Connect(spawned)
 p.CharacterRemoving:Connect(function(char)
  if bodies[p] and bodies[p].char==char then bodies[p]=nil end
 end)
 if p.Character then task.spawn(spawned,p.Character) end
end
players.PlayerAdded:Connect(add)
players.PlayerRemoving:Connect(function(p) bodies[p]=nil end)
for _,p in players:GetPlayers() do add(p) end
local actions=game:GetService("ContextActionService")
actions:BindAction("YardCrouch",function(_,state)
 local r=bodies[user]
 if not r or r.h.SeatPart or user:GetAttribute("WorkshopOpen") then return Enum.ContextActionResult.Pass end
 if state==Enum.UserInputState.Begin then
  r.low=not r.low
  bank.Stance:FireServer(r.low)
 end
 return Enum.ContextActionResult.Sink
end,true,Enum.KeyCode.LeftControl,Enum.KeyCode.ButtonR3)
actions:SetTitle("YardCrouch","Crouch")
game:GetService("RunService").PreSimulation:Connect(function()
 local t=workspace:GetServerTimeNow()
 for p,r in bodies do
  if r.h.Health<=0 or not r.char.Parent then continue end
  if t>=r.nextScan then
   r.nextScan=t+2
   table.clear(r.joints)
   for _,v in r.char:GetDescendants() do
    if v:IsA("Motor6D") and v.Part1 and v.Part1.Parent==r.char then r.joints[v.Part1.Name]=v end
   end
  end
  local moving=r.h.MoveDirection.Magnitude>0.1
  if r.h:GetAttribute("Crouched") and not r.h.SeatPart then
   pose(if moving then "Crouch Walk" else "Crouch Idle",t,r.joints,1)
  elseif not moving and not r.h.SeatPart and r.h.FloorMaterial~=Enum.Material.Air then
   pose("Idle",t+p.UserId%19,r.joints,0.45)
  end
  local tool=r.char:FindFirstChildOfClass("Tool")
  if tool and tool:FindFirstChild("Echo") and tool.Name~="Flux Glove" then
   local gun=if tool:GetAttribute("AmmoType")=="Pistol" then "pistol" else "rifle"
   local age=t-(tool:GetAttribute("ShotTime") or -10)
   local shot=age>=0 and age<(if gun=="pistol" then 0.4 else 0.6)
   pose(gun..(if shot then " shoot" else " hold"),if shot then age else t,r.joints,1,true)
  end
 end
end)
