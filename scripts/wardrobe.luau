-- Only the unpublished Solo server. Disposable rigs verify the real
-- outfit bindings, scale changes and cleanup for both Roblox skeletons.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsServer() and game.PlaceId==0)
local wardrobe=require(game.ServerScriptService.Game.OriginRig)
local V=Vector3.new
local results={}
local function check(segments)
 local character=Instance.new("Model")
 local anchors={}
 local function limb(name,x,y,z)
  local part=Instance.new("Part")
  part.Name=name part.Size=V(x,y,z) part.Anchored=true
  part.Transparency=.18 part.Parent=character
  table.insert(anchors,part)
  return part
 end
 local head=limb("Head",1.2,1,1)
 local face=Instance.new("Decal")
 face.Name="face" face.Parent=head
 if segments==6 then limb("Torso",2,2,1)
 else limb("UpperTorso",1.92,1.51,.97) limb("LowerTorso",1.82,.46,.88) end
 for _,side in {"Left","Right"} do
  for _,bone in {"Arm","Leg"} do
   if segments==6 then limb(side.." "..bone,1,2,1)
   else
    limb(side.."Upper"..bone,.95,1.08,.94)
    limb(side.."Lower"..bone,.81,.91,.79)
    limb(side..(if bone=="Arm" then "Hand" else "Foot"),.81,.43,if bone=="Arm" then .78 else 1.16)
   end
  end
 end
 for _,id in {2,3,9} do
  local function inspect(tier)
   local live=character.OriginAppearance
   assert(live:GetAttribute("AtlasTier")==tier and live:GetAttribute("Origin")==id)
   local pins={}
   local marks,lamps=0,0
   for _,part in live:GetChildren() do
    assert(part:IsA("BasePart") and not part.CanCollide and not part.CanQuery and not part.CanTouch and part.Massless)
    local weld=part:FindFirstChild("Fit")
    assert(weld and weld.Part0 and weld.Part0.Parent==character and weld.Part1==part)
    pins[weld.Part0]=true
    if part.Name=="Rank" then marks+=1 end
    if part.Name=="Amber optic" then lamps+=1 end
   end
   for _,anchor in anchors do
    assert(pins[anchor] and anchor.Transparency==1,anchor.Name)
   end
   assert(marks==2*tier and lamps==1 and face.Transparency==1)
   return #live:GetChildren()
  end
  wardrobe.apply(character,id,0)
  local stock=#character.OriginAppearance:GetChildren()
  local counts={}
  for tier=1,3 do
   wardrobe.apply(character,id,tier)
   local number=inspect(tier)
   head.Size=V(1.2,1+.05*tier,1)
   task.wait(.05)
   assert(inspect(tier)==number)
   local existing=character.OriginAppearance
   wardrobe.apply(character,id,tier)
   assert(existing==character.OriginAppearance)
   table.insert(counts,number)
  end
  wardrobe.apply(character,id,0)
  assert(#character.OriginAppearance:GetChildren()==stock)
  assert(not character.OriginAppearance:FindFirstChild("Amber optic"))
  wardrobe.apply(character,0)
  assert(not character:FindFirstChild("OriginAppearance") and face.Transparency==0)
  for _,part in anchors do assert(math.abs(part.Transparency-.18)<.001) end
  table.insert(results,{skeleton=segments,origin=id,normal=stock,tiers=counts})
 end
 character:Destroy()
end
for _,n in {6,15} do check(n) end
return game:GetService("HttpService"):JSONEncode({ok=true,rigs=results})
