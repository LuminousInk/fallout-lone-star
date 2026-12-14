--!nonstrict
-- The server switches the permanent fixtures. Droplets, the short steam
-- releases and a filtered motor loop exist only on the viewing client.
local StationFX={}
local Pilot=require(script.Parent.Pilot)
local V,F,A=Vector3.new,CFrame.new,CFrame.Angles
local flat=A(0,0,math.pi/2)
local parts={}
local nextScan,lastFrame=0,0

local function dropPart(name,color)
 local p=Instance.new("Part")
 p.Name=name
 p.Anchored=true p.CastShadow=false
 p.CanCollide=false p.CanTouch=false p.CanQuery=false
 p.Material=Enum.Material.SmoothPlastic
 p.Color=color p.Transparency=1
 return p
end

local function leak(pool)
 local at=pool.Position
 local p=dropPart("Drip",Color3.fromRGB(185,212,208))
 p.Parent=pool
 local ring=dropPart("Ripple",Color3.fromRGB(163,190,178))
 ring.Shape=Enum.PartType.Cylinder
 ring.CFrame=F(at+V(0,.032,0))*flat
 ring.Parent=pool
 local height=if math.abs(at.X)<8 then 28.8 else 22.5
 local fall=math.sqrt(2*height/workspace.Gravity)
 local seed=math.abs(at.X)*.736
 local function update(now)
  local t=(now+seed)%(fall+.54+seed%1*.4)
  if t<fall then
   local y=height-.5*workspace.Gravity*t*t
   local length=.08+t*1.7
   p.CFrame=F(at+V(0,y+length*.5,0))
   p.Size=V(.056,length,.056)
   p.Transparency=.18
   ring.Transparency=1
  else
   p.Transparency=1
   local age=math.min(1,(t-fall)/.5)
   local r=.13+age*1.53
   ring.Size=V(.016,r,r)
   ring.Transparency=.58+.42*age
  end
 end
 return {update=update,remove=function() p:Destroy() ring:Destroy() end}
end

local function vent(port)
 local e=Instance.new("ParticleEmitter")
 e.Name="Blowoff"
 e.Enabled=false
 e.Texture="rbxasset://textures/particles/smoke_main.dds"
 e.Color=ColorSequence.new(Color3.fromRGB(240,240,226))
 e.LightInfluence=.7
 e.Lifetime=NumberRange.new(1.75,2.75)
 e.Speed=NumberRange.new(9,13)
 e.Acceleration=V(3.8,.6,-.55)
 e.SpreadAngle=Vector2.new(11,11)
 e.EmissionDirection=Enum.NormalId.Right
 e.RotSpeed=NumberRange.new(-21,26)
 e.Rotation=NumberRange.new(0,360)
 e.Size=NumberSequence.new(2.35,10.3)
 e.Transparency=NumberSequence.new({
  NumberSequenceKeypoint.new(0,.88),NumberSequenceKeypoint.new(.21,.53),
  NumberSequenceKeypoint.new(.61,.82),NumberSequenceKeypoint.new(1,1)})
 e.Parent=port
 local phase=if port.Position.X>0 then 0 else 1.85
 local previous=-1
 local function update(now)
  local index=math.floor((now+phase)/3.7)
  if previous~=index then
   previous=index
   e:Emit(10)
  end
 end
 return {update=update,remove=function() e:Clear() e:Destroy() end}
end

local function motor(mount)
 local engine=Instance.new("Sound")
 engine.Name="Dynamo"
 -- The low register of the built-in air loop needs no uploaded asset.
 engine.SoundId="rbxasset://sounds/action_falling.ogg"
 engine.Looped=true
 engine.RollOffMinDistance=12
 engine.RollOffMaxDistance=85
 engine.RollOffMode=Enum.RollOffMode.Linear
 local eq=Instance.new("EqualizerSoundEffect")
 eq.LowGain=7 eq.MidGain=1 eq.HighGain=-16 eq.Parent=engine
 engine.Volume=0 engine.Parent=mount
 engine:Play()
 local function update(_,settings,tier)
  local v=math.clamp(settings.volume or .8,0,1)
  engine.PlaybackSpeed=if tier>=3 then .78 else .57
  engine.Volume=if v==0 then 0 else v*(if tier>=3 then .93 else .71)
 end
 return {update=update,remove=function() engine:Stop() engine:Destroy() end}
end

-- All clients use the same server clock. Animate the anchored submodels
-- locally, from their original pivot even after a distance cull.
local mounts=setmetatable({},{__mode="k"})
local function mechanism(axle)
 local assembly=axle.Parent
 local row=assembly.Parent.Parent
 local home=mounts[axle] or axle.CFrame
 mounts[axle]=home
 local lastHit,previous=0,0
 local function toll(volume)
  if volume<=0 then return end
  for i,pitch in {.55,.817,1.11} do
   local tone=Instance.new("Sound")
   tone.Name="Curfew"
   tone.SoundId="rbxasset://sounds/volume_slider.ogg"
   tone.Volume=volume*.55/i tone.PlaybackSpeed=pitch
   tone.RollOffMinDistance=15 tone.RollOffMaxDistance=148
   local tail=Instance.new("ReverbSoundEffect")
   tail.DecayTime=2.7 tail.Density=.92 tail.WetLevel=1 tail.Parent=tone
   tone.Parent=axle tone:Play()
   game:GetService("Debris"):AddItem(tone,3.6)
  end
 end
 local function update(_,settings)
  local phase=row:GetAttribute("Watch")
  local now=workspace:GetServerTimeNow()
  local angle=0
  if assembly.Name=="Scanner" then
   if phase==2 or phase==3 then angle=math.sin(now*.79)*1.15 end
   if previous~=angle then assembly:PivotTo(home*A(0,angle,0)) end
  else
   local start=row:GetAttribute("Curfew") or 0
   local elapsed=now-start
   if phase==2 and elapsed>=0 and elapsed<8 then
    angle=.69*math.sin(elapsed*math.pi/1.4)*math.min(1,(8-elapsed)*.45)
    local beat=math.floor(elapsed/1.4+.5)
    if beat>0 and beat<=4 and start+beat>lastHit then
     lastHit=start+beat
     if math.abs(elapsed-(beat-.5)*1.4)<.18 then toll(settings.volume or .8) end
    end
   end
   if previous~=angle then assembly:PivotTo(home*A(angle,0,0)) end
  end
  previous=angle
 end
 local function remove()
  if axle.Parent and assembly.Parent then assembly:PivotTo(home) end
 end
 return {update=update,remove=remove}
end

-- Reconcile streaming, a reset to day one or a loaded campaign. Never
-- require the whole station to be present in order to draw one fixture.
local function scan(cam,tier,settings)
 local world=workspace:FindFirstChild("Frontier")
 local yard=world and world:FindFirstChild("Roundhouse")
 local seen={}
 local function consider(p,make,range)
  if p and p.Transparency==0 and (p.Position-cam.CFrame.Position).Magnitude<range then
   seen[p]=true
   if not parts[p] then parts[p]=make(p) end
  end
 end
 if yard then
  local row=yard:FindFirstChild("PactStations")
  if row then
   for i,name in {[2]="Scanner",[3]="Bell"} do
    local station=row:FindFirstChild("Station"..i)
    local mechanismModel=station and station:FindFirstChild(name)
    if mechanismModel and mechanismModel.PrimaryPart then consider(mechanismModel.PrimaryPart,mechanism,168) end
   end
  end
  local wet=yard:FindFirstChild("Leaks")
  if wet and not yard:GetAttribute("RoofSealed") then
   for _,p in wet:GetChildren() do
    if p.Name=="Pool" then consider(p,leak,92) end
   end
  end
  local live=yard:FindFirstChild("Live")
  if live and tier>=2 and (settings.volume or .8)>0 then consider(live:FindFirstChild("Gauge"),motor,91) end
  local ports=yard:FindFirstChild("Overdrive")
  if ports and tier>=3 then
   for _,p in ports:GetChildren() do
    if p.Name=="Vent" then consider(p,vent,290) end
   end
  end
 end
 for p,binding in parts do
  if not seen[p] then binding.remove() parts[p]=nil end
 end
end

function StationFX.step(cam,settings,now)
 if now-lastFrame<1/40 then return end
 lastFrame=now
 local world=workspace:FindFirstChild("Frontier")
 local yard=world and world:FindFirstChild("Roundhouse")
 local tier=yard and yard:GetAttribute("ReactorTier") or 0
 if now>=nextScan then
  scan(cam,tier,settings)
  Pilot.scan(yard,cam)
  nextScan=now+.4
 end
 for p,binding in parts do
  if p.Parent and p.Transparency==0 then binding.update(now,settings,tier)
  else binding.remove() parts[p]=nil end
 end
end
return StationFX
