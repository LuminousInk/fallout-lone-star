-- Optional local stock. Controllers and tools from the store never enter the place.
local Frontier = {}
local enemies = {
	Scrapper = "2637498203", Runner = "6482838225", Brute = "2515051629",
	Wrecker = "115318395690689", Colossus = "73940446093300",
}
local contacts = {
	mission = { "12005693785", "Triage orderly", "Hold the bandage down. I need both hands for the needle." },
	wattz = { "121265943696500", "Receiving unit", "Put returns on the scales. Take your fingers off first." },
	webb = { "10075631926", "Runway sentry", "Keep off the paint. We still get trucks coming in without lights." },
	perdido = { "138706089383799", "Pressure monitor", "West line isolated. The knocking is on our side of the valve." },
	phantom = { "4725588371", "Trail scout", "Tracks go in single file. Coming out, they split up." },
	sinkhole = { "8294284058", "Exposure clerk", "Leave your boots outside. I swept this floor twice today." },
	loop = { "2836790988", "Ramp lookout", "Take the low ramp. Somebody sold the guardrail off the high one." },
}

local function prepare(id, height)
	local stock = game.ServerStorage:FindFirstChild("FrontierStock")
	local src = stock and stock:FindFirstChild(id)
	if not src then return end
	local model = src:Clone()
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local root = model.HumanoidRootPart
	root.PivotOffset = CFrame.identity
	local low, high = math.huge, -math.huge
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local cf = root.CFrame:ToObjectSpace(p.CFrame)
			local dy = (math.abs(cf.RightVector.Y)*p.Size.X + math.abs(cf.UpVector.Y)*p.Size.Y
				+ math.abs(cf.LookVector.Y)*p.Size.Z) / 2
			low, high = math.min(low, cf.Y-dy), math.max(high, cf.Y+dy)
		end
	end
	if high-low < 1 or high-low > 80 then
		model:Destroy()
		return
	end
	local factor = height/(high-low)
	model:ScaleTo(model:GetScale()*factor)
	return model, -low*factor
end

function Frontier.enemy(role, index, basis, scale)
	local id = enemies[role]
	if not id or index % 2 == 0 then return end
	local model, lift = prepare(id, 5.55 * scale)
	if not model then return end
	local rest = CFrame.new(0, lift, 0) * CFrame.Angles(0, math.pi, 0)
	model:PivotTo(basis * rest)
	model.Name = "Mutant"
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part.Transparency < 1 then part.CanQuery = true end
	end
	model:SetAttribute("Stride", index * 2.37)
	model:SetAttribute("StrideScale", scale / 1.23)
	model:AddTag("FieldRunner")
	return model, rest
end

function Frontier.contact(zone, site, ground, talk)
	local row = contacts[site.key]
	if not row then return end
	local anchor
	for _, m in zone:GetDescendants() do
		if m:IsA("Model") and m:HasTag("DistrictStaff") then
			anchor = m:GetPivot().Position
			break
		end
	end
	if not anchor then return end
	for i = 0, 11 do
		local angle = i * math.pi / 6
		local x, z = anchor.X + 10 * math.cos(angle), anchor.Z + 10 * math.sin(angle)
		local pos = ground.required(x, z)
		if math.abs(pos.Y - anchor.Y) > 4 then continue end
		local clear = true
		for _, offset in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
			if math.abs(ground.required(x+offset.X,z+offset.Z).Y - pos.Y) > 0.5 then clear = false end
		end
		if not clear then continue end
		for _, p in workspace:GetPartBoundsInBox(CFrame.new(pos + Vector3.yAxis * 3.5), Vector3.new(5,6,5)) do
			if p.CanCollide or p.Transparency < 0.9 then clear = false break end
		end
		if not clear then continue end
		local model, lift = prepare(row[1], 6)
		if not model then return end
		model.Name = row[2]
		model:PivotTo(CFrame.lookAt(pos, Vector3.new(anchor.X,pos.Y,anchor.Z)) * CFrame.new(0,lift,0))
		talk(model.UpperTorso, row[2], 5, function() return row[3] end)
		model:AddTag("CountyGuide")
		model.Parent = zone
		return
	end
end
return Frontier
