--!nonstrict
-- Local presentation only. Never recycle an active sound anchor or tween.
local Effects={}
Effects.__index=Effects

function Effects.new(limit,reserve)
	local folder=Instance.new("Folder")
	folder.Name="LocalPulses"
	folder.Parent=workspace
	return setmetatable({folder=folder,limit=limit,reserve=reserve or 0,created=0,live={},idle={}},Effects)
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

function Effects:step(now)
	for part,expires in self.live do
		if now>=expires then
			self.live[part]=nil
			part.Parent=nil
			for _,child in part:GetChildren() do
				if child:IsA("ParticleEmitter") then child:Clear() else child:Destroy() end
			end
			table.insert(self.idle,part)
		end
	end
end

function Effects:Destroy()
	self.folder:Destroy()
	for _,part in self.idle do part:Destroy() end
	table.clear(self.live)
	table.clear(self.idle)
	self.created=0
end
return Effects
