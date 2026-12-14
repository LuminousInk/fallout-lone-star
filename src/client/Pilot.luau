--!nonstrict
-- Curved pilot, pressure-formed bumper, cast number and lens. The old
-- chassis is always authoritative for collision, even on low memory clients.
local Run=game:GetService("RunService")
local Asset=game:GetService("AssetService")
local Encoding=game:GetService("EncodingService")
local Shared=game:GetService("ReplicatedStorage").Shared
local Pilot={}
local active,busy,cooldown=nil,false,0
local old={["Brush bar"]=true,Wiper=true,Windshield=true,["Marker glass"]=true,Plow=true,Guard=true,["Iron edge"]=true,Button=true,["Wear bar"]=true,["Badge wing"]=true,
 ["Nose badge"]=true,["Nose roundel"]=true,Number=true,["Bezel dog"]=true,["Lamp face"]=true}
local function data(name)
 local source=assert(Shared:FindFirstChild(name),name)
 local text=require(source)
 if name=="PilotGeometry" then text..=require(Shared.PilotTail) end
 return Encoding:DecompressBuffer(Encoding:Base64Decode(buffer.fromstring(text)),Enum.CompressionAlgorithm.Zstd)
end
local function sculpt(record)
 local b=data("PilotGeometry")
 local nv,nf=buffer.readu16(b,0),buffer.readu16(b,2)
 assert(nv>0 and nf>0 and nf<20000 and buffer.len(b)==16+16*nv+6*nf,"Corrupt geometry")
 local offset=Vector3.new(buffer.readf32(b,4),buffer.readf32(b,8),buffer.readf32(b,12))
 local mesh=assert(Asset:CreateEditableMesh(),"No mesh budget")
 record.mesh=mesh
 local stamp=os.clock()
 local function tickBudget()
  if os.clock()-stamp>.0035 then Run.Heartbeat:Wait() stamp=os.clock() end
 end
 local v,n,col,uv={},{},{},{}
 local palette={}
 local i=16
 for k=0,nv-1 do
  v[k]=mesh:AddVertex(Vector3.new(buffer.readi16(b,i),buffer.readi16(b,i+2),buffer.readi16(b,i+4))/1024)
  local normal=Vector3.new(buffer.readi8(b,i+6),buffer.readi8(b,i+7),buffer.readi8(b,i+8))
  n[k]=mesh:AddNormal(normal.Unit)
  local key=buffer.readu16(b,i+9)+65536*buffer.readu8(b,i+11)
  if not palette[key] then
   palette[key]=mesh:AddColor(Color3.fromRGB(buffer.readu8(b,i+9),buffer.readu8(b,i+10),buffer.readu8(b,i+11)),1)
  end
  col[k]=palette[key]
  uv[k]=mesh:AddUV(Vector2.new(buffer.readi16(b,i+12),buffer.readi16(b,i+14))/4096)
  i+=16
  if k%128==0 then tickBudget() end
 end
 for k=1,nf do
  local a,c,d=buffer.readu16(b,i),buffer.readu16(b,i+2),buffer.readu16(b,i+4)
  local tri=mesh:AddTriangle(v[a],v[c],v[d])
  mesh:SetFaceNormals(tri,{n[a],n[c],n[d]})
  mesh:SetFaceColors(tri,{col[a],col[c],col[d]})
  mesh:SetFaceUVs(tri,{uv[a],uv[c],uv[d]})
  i+=6
  if k%128==0 then tickBudget() end
 end
 local part=Asset:CreateMeshPartAsync(Content.fromObject(mesh),{CollisionFidelity=Enum.CollisionFidelity.Box})
 record.part=part
 part.Name="SixPilot"
 part.Anchored=true part.CanCollide=false part.CanTouch=false part.CanQuery=false
 part.Color=Color3.new(1,1,1)
 part.Material=Enum.Material.SmoothPlastic
 part.DoubleSided=true
 part:SetAttribute("Triangles",nf)
 local textured=pcall(function()
  local px=data("PilotWeather")
  assert(buffer.len(px)==256*256*4,"Corrupt paint")
  local im=assert(Asset:CreateEditableImage({Size=Vector2.new(256,256)}),"Image budget")
  record.im=im
  im:WritePixelsBuffer(Vector2.zero,im.Size,px)
  part.TextureContent=Content.fromObject(im)
 end)
 part:SetAttribute("Textured",textured)
 local train=record.train
 assert(train:IsDescendantOf(workspace) and record.base.Parent==train,"Train streamed out")
 part.CFrame=record.base.CFrame*CFrame.new(0,-4,1)*CFrame.new(offset)
 part.Parent=train
 -- Hide only the covered parts, including newly streamed-in replacements.
 local function cover(p)
  if p:IsA("BasePart") and old[p.Name] then p.LocalTransparencyModifier=1
  elseif p:IsA("SurfaceGui") and p.Parent.Name=="Number" then p.Enabled=false end
 end
 record.listener=train.DescendantAdded:Connect(cover)
 for _,p in train:GetDescendants() do cover(p) end
end
local function dispose(record)
 if record.listener then
  record.listener:Disconnect()
  for _,p in record.train:GetDescendants() do
   if p:IsA("BasePart") and old[p.Name] then p.LocalTransparencyModifier=0
   elseif p:IsA("SurfaceGui") and p.Parent.Name=="Number" then p.Enabled=true end
  end
 end
 for _,k in {"part","im","mesh"} do if record[k] then record[k]:Destroy() end end
end
function Pilot.scan(yard,cam)
 if busy then return end
 local train=yard and yard:FindFirstChild("No. 6")
 local base=train and train:FindFirstChild("Underslung cradle")
 local dist=if base then (cam.CFrame.Position-base.Position).Magnitude else math.huge
 if active and (active.base~=base or not active.part.Parent or dist>350) then
  dispose(active) active=nil
 end
 if active or dist>235 or os.clock()<cooldown then return end
 busy=true
 task.spawn(function()
  local record={base=base,train=train}
  local ok,reason=pcall(sculpt,record)
  if ok then active=record
  else
   dispose(record) cooldown=os.clock()+45
   warn("No. 6 using native pilot",reason)
  end
  busy=false
 end)
end
return Pilot
