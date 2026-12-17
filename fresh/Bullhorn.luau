-- Supplied suit in feet-relative coordinates. Keep the wave controller's joint names.
local F, A, V, rgb = CFrame.new, CFrame.Angles, Vector3.new, Color3.fromRGB
local red, steel, black = rgb(188, 31, 19), rgb(182, 164, 132), rgb(32, 31, 30)
local links = { Chest = "UpperTorso", Shoulders = "UpperTorso", Helmet = "Head", Visor = "Head", Belt = "LowerTorso" }
return function(bot, basis, k, stock)
	local function place(p, cf)
		p.Size *= k
		p.CFrame = basis * F(cf.Position * k) * cf.Rotation
		p.Parent = bot
	end
	for _, source in stock:GetChildren() do
		if not source:IsA("BasePart") or links[source.Name] then
			continue
		end
		local old = bot[source.Name]
		local p = source:Clone()
		p.CanQuery = old.CanQuery
		p.CastShadow = true
		old:Destroy()
		place(p, source.CFrame)
	end
	local function attach(joint, p, cf)
		p.Anchored = false
		p.Massless = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		place(p, cf)
		local w = Instance.new("WeldConstraint")
		w.Part0 = bot[joint]
		w.Part1 = p
		w.Parent = p
	end
	for name, joint in links do
		local p = stock[name]:Clone()
		p.CastShadow = true
		if name == "Visor" then
			p.Material = Enum.Material.Neon
			p.Color = rgb(255, 43, 9)
		end
		attach(joint, p, p.CFrame)
	end
	local function trim(joint, name, size, cf, color, shape)
		local p = Instance.new(if shape == "tooth" then "WedgePart" else "Part")
		if shape == "round" then
			p.Shape = Enum.PartType.Cylinder
		end
		p.Size = size
		p.Name = name
		p.Color = color
		p.Material = Enum.Material.Metal
		p.CastShadow = false
		attach(joint, p, cf)
	end
	local chest = "UpperTorso"
	trim(chest, "Breastplate", V(3.56, 1.7, 0.35), F(0, 8.7, 1.57), black)
	for _, d in { -1, 1 } do
		local side = if d < 0 then "Right" else "Left"
		for i = 0, 1 do
			trim(
				chest,
				"War paint",
				V(0.38, 1.76, 0.07),
				F(d * (0.58 + i * 0.63), 8.7, 1.767) * A(0, 0, -d * 0.33),
				red
			)
			trim(side .. "LowerArm", "Cuff", V(2.06, 0.23, 2.08), F(d * 2.85, 6.25 + i * 0.43, 0), red)
		end
		trim(chest, "Mantle", V(1.85, 0.34, 2.84), F(d * 3, 10.97, -0.37) * A(0, 0, -d * 0.15), red)
		for i = -1, 1 do
			local spike = F(d * 3, 11.0, i * 0.93 - 0.37) * A(i * 0.2, 0, -d * 0.42) * A(0, math.pi / 2, 0)
			local h = if i == 0 then 2.3 else 1.55
			for _, sign in { -1, 1 } do
				trim(
					chest,
					"Spike",
					V(0.32, h, 0.35),
					spike * F(0, h / 2, -sign * 0.175) * A(0, if sign == 1 then 0 else math.pi, 0),
					steel,
					"tooth"
				)
			end
		end
	end
	-- Cosmetic only, compensated for Stride's braced arm pose.
	local grip = F(-2.85, 5.56, 0) * A(1.08, 0, 0)
	for _, piece in stock.Minigun:GetChildren() do
		local p = piece:Clone()
		p.Name = "Minigun"
		p.Size *= 0.046
		attach("RightHand", p, grip * F(piece.CFrame.Position * 0.046) * piece.CFrame.Rotation)
	end
end
