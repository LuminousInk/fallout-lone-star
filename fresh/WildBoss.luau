local F = CFrame.new
local function bind(p, limb, cf)
	p.Anchored = false
	p.Massless = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CFrame = cf
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = limb
	weld.Part1 = p
	weld.Parent = p
	p.Parent = limb
end
return function(bot, basis, scale, bank)
	for _, body in bot:GetChildren() do
		if body:IsA("BasePart") then
			body.Transparency = 1
		end
	end
	local k = scale * 0.82
	for _, group in bank.Scrapjaw:GetChildren() do
		local m = group:Clone()
		m.WorldPivot = F()
		m:ScaleTo(k)
		for _, p in m:GetChildren() do
			bind(p, bot[group.Name], basis * p.CFrame)
		end
		m:Destroy()
	end
end
