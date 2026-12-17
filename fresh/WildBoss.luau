local F, A, V = CFrame.new, CFrame.Angles, Vector3.new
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
return function(bot, basis, scale, role, bank)
	if role == "Scrapjaw" then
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
		return
	end
	local function blade(name, limb, size, pos, rot, bone)
		local p = Instance.new("WedgePart")
		p.Name = name
		p.Size = size * scale
		p.Color = if bone then Color3.fromRGB(187, 155, 106) else Color3.fromRGB(66, 58, 50)
		p.Material = if bone then Enum.Material.Slate else Enum.Material.CorrodedMetal
		bind(p, limb, basis * F(pos * scale) * rot)
	end
	for _, s in { -1, 1 } do
		local hand = if s < 0 then bot.RightHand else bot.LeftHand
		local at = basis:PointToObjectSpace(hand.Position) / scale
		for i = -1, 1 do
			blade(
				"Talon",
				hand,
				V(0.11, 0.26, 1.12 - 0.15 * math.abs(i)),
				at + V(0.14 * i, -0.24, 0.47),
				A(0.38, 0.18 * i, math.pi),
				true
			)
		end
		blade("Crown", bot.Head, V(0.25, 1.12, 0.5), V(0.52 * s, 6.14, -0.05), A(-0.38, 0, -0.48 * s), true)
		blade("Cheek", bot.Head, V(0.17, 0.48, 0.68), V(0.35 * s, 5.49, 0.21), A(0.23, 0, 0))
	end
	for i = 0, 4 do
		blade("Spine", bot.UpperTorso, V(0.19, 0.52, 0.77), V(0, 4.1 + i * 0.24, -0.64), A(-0.31, 0, 0))
		blade(
			"Tail",
			bot.LowerTorso,
			V(0.67 - i * 0.1, 0.82 - i * 0.12, 1.48),
			V(0, 3.06 - 0.53 * i, -0.72 - i * 0.69),
			A(-0.65, 0, 0)
		)
	end
end
