--!nonstrict
-- Local presentation only. Never recycle an active sound anchor or tween.
local Effects={}
Effects.__index=Effects

function Effects.new(limit,reserve)
	local folder=Instance.new("Folder")
	folder.Name="LocalPulses"
	folder.Parent=workspace
	return setmetatable({folder=folder,limit=limit,reserve=reserve or 0,created=0,live={},idle={},
		shards={},pieces=0,random=Random.new()},Effects)
end

function Effects:borrow(color,cf,size,expires,priority)
	if not priority and self.created-#self.idle>=self.limit-self.reserve then return nil end
	local part=table.remove(self.idle)
	if not part then
		if self.created>=self.limit then return nil end
		part=Instance.new("Part")
		part.Name="Pulse"
		part.Material=Enum.Material.Neon
		part.Anchored=true
		part.CastShadow,part.CanCollide,part.CanQuery,part.CanTouch=false,false,false,false
		self.created+=1
	end
	part.Shape=Enum.PartType.Block
	part.Material=Enum.Material.Neon
	part.Transparency=0
	part.CFrame=cf
	part.Size=size
	part.Color=color
	part.Parent=self.folder
	self.live[part]=expires
	return part
end

function Effects:emitter(part)
	local p=part:FindFirstChildOfClass("ParticleEmitter")
	if not p then
		p=Instance.new("ParticleEmitter")
		p.Texture="rbxasset://textures/particles/sparkles_main.dds"
		p.LightEmission=1
		p.LightInfluence=0
		p.Brightness=2
		p.Lifetime=NumberRange.new(.11,.37)
		p.Rate=0
		p.SpreadAngle=Vector2.new(95,95)
		p.Acceleration=Vector3.new(0,-31,0)
		p.Parent=part
	end
	return p
end

-- Local fragments share the effect pool and can't collide, block selection,
-- or hold up the next placement. Compute one bounce analytically so a long
-- frame cannot send the pieces below the surface.
function Effects:collapse(now,position,width,depth,id)
	local rng=self.random
	local gravity=workspace.Gravity
	local floor=.36
	local count=math.min(24-self.pieces,math.clamp(math.floor(width*depth*.16)+4,5,11))
	for index=1,count do
		local a=rng:NextNumber(0,math.pi*2)
		local dx,dz=math.cos(a),math.sin(a)
		local h=rng:NextNumber(.65,3.6)
		local start=Vector3.new(position.X+dx*width*.28,floor+h,position.Z+dz*depth*.28)
		local plank=id==1 or id==6 or id==8
		local color=if plank then Color3.fromRGB(137,92,53) elseif index%2==0 then Color3.fromRGB(142,69,34) else Color3.fromRGB(83,85,80)
		local p=self:borrow(color,CFrame.new(start),Vector3.new(rng:NextNumber(.4,1.7),.17,rng:NextNumber(.24,.65)),now+2.2)
		if not p then break end
		p.Material=if plank then Enum.Material.Wood else Enum.Material.CorrodedMetal
		local speed=rng:NextNumber(6,17)
		local impact=math.sqrt(speed*speed+2*gravity*h)
		self.shards[p]={time=now,start=start,velocity=Vector3.new(dx,0,dz)*rng:NextNumber(3,9),
			spin=rng:NextNumber(-10,10),yaw=a,speed=speed,bounce=(speed+impact)/gravity,
			after=impact*.28,gravity=gravity,floor=floor}
		self.pieces+=1
	end
end
local function settle(part,f,age)
	local last=f.after*2/f.gravity
	local after=math.clamp(age-f.bounce,0,last)
	local distance=math.min(age,f.bounce)+after*.52
	local position=f.start+f.velocity*distance
	local y=if age<f.bounce then f.start.Y+age*(f.speed-.5*f.gravity*age)
		else f.floor+after*(f.after-.5*f.gravity*after)
	local spin=math.min(age,f.bounce+last)*f.spin
	local tilt=math.max(0,1-after/last)
	part.CFrame=CFrame.new(position.X,y,position.Z)*CFrame.Angles(0,f.yaw+spin,0)*CFrame.Angles(spin*tilt,0,tilt)
	part.Transparency=math.clamp((age-1.45)/.75,0,1)
end

function Effects:step(now)
	for part,expires in self.live do
		local f=self.shards[part]
		if now>=expires then
			self.live[part]=nil
			if f then self.shards[part]=nil self.pieces-=1 end
			part.Parent=nil
			for _,child in part:GetChildren() do
				if child:IsA("ParticleEmitter") then child:Clear() else child:Destroy() end
			end
			table.insert(self.idle,part)
		elseif f then
			settle(part,f,math.max(0,now-f.time))
		end
	end
end

function Effects:Destroy()
	self.folder:Destroy()
	for _,part in self.idle do part:Destroy() end
	table.clear(self.live)
	table.clear(self.idle)
	table.clear(self.shards)
	self.pieces=0
	self.created=0
end
return Effects
