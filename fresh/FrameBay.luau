-- Original railway rescue equipment. Every wearable follows an existing
-- joint, so crouching, driving and respawning need no animation controller.
local rules = require(script.Parent.FrameRules)
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local iron, oxide, brass = rgb(54, 58, 57), rgb(136, 64, 37), rgb(185, 132, 55)
local function mount(model, body, p, offset)
	p.Anchored = not body
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	p.CFrame = if body then body.CFrame * offset else offset
	p.Parent = model
	if body then
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = body
		weld.Part1 = p
		weld.Parent = p
	end
	return p
end
local function plate(m, b, name, size, cf, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.Metal
	return mount(m, b, p, cf)
end
local function illuminate(station, rail)
	local fixture = plate(
		station,
		nil,
		"Service light",
		V(3.6, 0.18, 0.66),
		rail.CFrame * F(0, -0.61, 0),
		rgb(245, 213, 156),
		Enum.Material.Neon
	)
	local light = Instance.new("PointLight")
	light.Color = rgb(255, 219, 175)
	light.Range = 17
	light.Brightness = 2.5
	light.Shadows = false
	light.Parent = fixture
end
local function fitting(m, b, key, cf, scale)
	local source = game.ServerStorage.Salvage:FindFirstChild(key)
	if not source then
		return
	end
	local copy = source:Clone()
	copy.WorldPivot = F()
	copy:ScaleTo(scale)
	for _, p in copy:GetChildren() do
		if p:IsA("BasePart") then
			mount(m, b, p, cf * p.CFrame)
		end
	end
	copy:Destroy()
end
local function harness(model, body, base, size)
	local w, h, d = size.X, size.Y, size.Z
	plate(
		model,
		body,
		"Chest",
		V(w * 1.07, h * 0.86, 0.28),
		base * F(0, 0, -d / 2 - 0.1),
		iron,
		Enum.Material.DiamondPlate
	)
	plate(model, body, "Yoke", V(w * 0.91, h * 0.38, 0.2), base * F(0, h * 0.14, -d / 2 - 0.28), oxide)
	plate(model, body, "Reflector", V(w * 0.65, 0.09, 0.05), base * F(0, h * 0.12, -d / 2 - 0.39), brass)
	plate(model, body, "Pack", V(w * 0.78, h * 0.94, 0.49), base * F(0, 0, d / 2 + 0.23), iron)
	for _, s in { -1, 1 } do
		local bottle = plate(
			model,
			body,
			"Cell",
			V(h * 0.92, 0.39, 0.39),
			base * F(s * w * 0.27, 0, d / 2 + 0.5) * A(0, 0, math.pi / 2),
			oxide
		)
		bottle.Shape = Enum.PartType.Cylinder
		plate(model, body, "Strap", V(0.24, h * 0.95, 0.18), base * F(s * w * 0.42, 0, -d / 2 - 0.2), brass)
	end
	fitting(model, body, "Valve", base * F(0, -0.16, d / 2 + 0.51) * A(math.pi / 2, 0, 0), 0.31)
end
-- Retrofit the existing pair of rack posts at the repair hoist. The jacks
-- sit on the shop slab and the open center leaves the pump accessible.
local function serviceStand(station, base, slab)
	local floor = base:PointToObjectSpace(slab.CFrame * V(0, slab.Size.Y / 2, 0)).Y
	for _, side in { -1, 1 } do
		local jack = base * F(side * 2.18, 0, 0)
		plate(
			station,
			nil,
			"Runner",
			V(0.76, 0.24, 3.6),
			jack * F(0, floor + 0.12, 0),
			iron,
			Enum.Material.DiamondPlate
		)
		local barrel = plate(
			station,
			nil,
			"Jack barrel",
			V(2, 0.67, 0.67),
			jack * F(0, floor + 1.24, 0) * A(0, 0, math.pi / 2),
			oxide
		)
		barrel.Shape = Enum.PartType.Cylinder
		local lift = -floor - 2.24
		local rod = plate(
			station,
			nil,
			"Piston",
			V(lift, 0.35, 0.35),
			jack * F(0, -lift / 2, 0) * A(0, 0, math.pi / 2),
			rgb(158, 157, 142)
		)
		rod.Shape = Enum.PartType.Cylinder
		plate(station, nil, "Sliding jaw", V(1.22, 0.42, 1.05), jack * F(-side * 0.12, 0, 0), brass)
		plate(station, nil, "Grip", V(0.28, 0.65, 1.05), jack * F(side * 0.26, 0.53, 0), iron)
	end
end

-- Swap the visible body while retaining the player's head, rig and animation joints.
local function morph(frame, char, joints)
	local original = {}
	local function set(obj, key, value)
		table.insert(original, { obj, key, obj[key] })
		obj[key] = value
	end
	local covered = {}
	for _, part in joints do
		if not covered[part] then
			covered[part] = true
			set(part, "Transparency", 1)
		end
	end
	-- R15 joints between the Cavalier panels form a dark undersuit.
	for _, name in
		{
			"LowerTorso",
			"LeftLowerArm",
			"RightLowerArm",
			"LeftUpperLeg",
			"RightUpperLeg",
			"LeftHand",
			"RightHand",
			"LeftFoot",
			"RightFoot",
		}
	do
		local part = char:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			set(part, "Color", rgb(43, 46, 48))
		end
	end
	for _, item in char:GetChildren() do
		if item:IsA("Shirt") then
			set(item, "ShirtTemplate", "")
		elseif item:IsA("Pants") then
			set(item, "PantsTemplate", "")
		elseif item:IsA("ShirtGraphic") then
			set(item, "Graphic", "")
		elseif item:IsA("Accessory") then
			local handle = item:FindFirstChild("Handle")
			local weld = handle and handle:FindFirstChild("AccessoryWeld")
			if
				weld
				and weld:IsA("JointInstance")
				and weld.Part1
				and weld.Part1.Parent == char
				and weld.Part1.Name ~= "Head"
			then
				set(handle, "Transparency", 1)
			end
		end
	end
	frame.Destroying:Once(function()
		for _, change in original do
			local obj, key, value = table.unpack(change)
			if obj.Parent then
				obj[key] = value
			end
		end
	end)
end

local function cavalier(m, char, torso, rack)
	local stock = game.ServerStorage:FindFirstChild("CavalierStock")
	if not stock then
		return false
	end
	local joints = { Vest = torso, Back = torso }
	if char then
		for _, side in { "Left", "Right" } do
			local arm = char:FindFirstChild(side .. "UpperArm") or char:FindFirstChild(side .. " Arm")
			local leg = char:FindFirstChild(side .. "LowerLeg") or char:FindFirstChild(side .. " Leg")
			if not arm or not leg then
				return false
			end
			joints[side == "Left" and "LArm" or "RArm"] = arm
			joints[side == "Left" and "LLeg" or "RR"] = leg
		end
	end
	for _, piece in stock:GetChildren() do
		local p = piece:Clone()
		local cf = p.CFrame
		if rack then
			mount(m, nil, p, rack * cf)
		else
			local body = joints[p.Name]
			local size = body.Size
			local offset
			if body == torso then
				local width = size.X / 2
				local height = size.Y / 2
				local depth = if torso.Name == "Torso" then size.Z else size.Z * 0.85
				p.Size *= V(width, height, depth)
				offset = cf.Position * V(width, height, depth)
					+ V(0, if torso.Name == "Torso" then 0 else -size.Y * 0.12, 0)
			else
				-- Shorten rigid R6 sleeves on segmented avatars so elbows and knees remain free.
				p.Size *= V(size.X, size.Y / 2, size.Z)
				offset = V(math.sign(cf.X) * 0.05 * size.X, 0, cf.Z * size.Z)
			end
			mount(m, body, p, F(offset) * cf.Rotation)
		end
	end
	local gloves = game.ServerStorage:FindFirstChild("GauntletStock")
	if gloves then
		for _, piece in gloves:GetChildren() do
			local left = piece.Name == "LeftHand"
			local sign = if left then -1 else 1
			local hand = char and char:FindFirstChild(piece.Name)
			local arm = joints[if left then "LArm" else "RArm"]
			local body = hand or arm
			local size = if hand then hand.Size elseif arm then V(arm.Size.X, 0.34, arm.Size.Z) else V(1, 0.34, 1)
			local ratio = V(math.max(size.X, 0.75), size.Y / 0.33, math.max(size.Z, 0.75))
			local panel = piece:Clone()
			local cf = panel.CFrame
			panel.Size *= ratio
			local origin = if rack
				then rack * F(sign * 1.57, -1, 0)
				elseif hand then F()
				else F(0, -arm.Size.Y * 0.47, 0)
			mount(m, body, panel, origin * F(cf.Position * ratio) * cf.Rotation)
			if hand then
				joints[piece.Name] = hand
			end
		end
	end
	if char then
		morph(m, char, joints)
	end
	m:SetAttribute("ArmorStyle", "Cavalier")
	return true
end
local function fit(char, torso)
	local m = Instance.new("Model")
	m.Name = "Rail rescue frame"
	if cavalier(m, char, torso, nil) then
		m.Parent = char
		return
	end
	harness(m, torso, F(), torso.Size)
	for _, side in { "Left", "Right" } do
		local arm = char:FindFirstChild(side .. "UpperArm") or char:FindFirstChild(side .. " Arm")
		local leg = char:FindFirstChild(side .. "LowerLeg") or char:FindFirstChild(side .. " Leg")
		if arm then
			local size = arm.Size
			plate(m, arm, "Shoulder", V(size.X + 0.24, size.Y * 0.5, size.Z + 0.29), F(0, size.Y * 0.28, 0), oxide)
			plate(m, arm, "Rim", V(size.X + 0.28, 0.1, size.Z + 0.33), F(0, size.Y * 0.06, 0), iron)
		end
		if leg then
			plate(m, leg, "Greave", V(leg.Size.X * 0.91, leg.Size.Y * 0.72, 0.24), F(0, -0.05, -leg.Size.Z * 0.5), iron)
		end
	end
	m.Parent = char
end
local function lamp(char, torso)
	local old = char:FindFirstChild("Inspection lamp")
	if old then
		old:Destroy()
		return "Lamp removed"
	end
	local m = Instance.new("Model")
	m.Name = "Inspection lamp"
	local cf = F(torso.Size.X * 0.32, torso.Size.Y * 0.34, -torso.Size.Z * 0.5 - 0.46)
	plate(m, torso, "Case", V(0.38, 0.32, 0.23), cf, brass)
	local lens =
		plate(m, torso, "Lens", V(0.26, 0.21, 0.06), cf * F(0, 0, -0.14), rgb(254, 228, 160), Enum.Material.Neon)
	local beam = Instance.new("SpotLight")
	beam.Color = lens.Color
	beam.Range = 44
	beam.Angle = 68
	beam.Brightness = 3
	beam.Parent = lens
	m.Parent = char
	return "Inspection lamp fitted"
end
return function(root, town, state, prompt, update, event)
	local garage = workspace.Boneyard.Maintenance
	local racks = {}
	for _, p in garage:GetChildren() do
		if p.Name == "Hoist" and p:IsA("BasePart") and p.Size.X == 7 then
			table.insert(racks, p)
		end
	end
	table.sort(racks, function(a, b)
		return a.Position.Z < b.Position.Z
	end)
	for i, item in
		{
			{ "Frame", "Cavalier morph / 12 caps / +60 HP this life" },
			{ "Light", "Fit or remove lamp / free" },
			{ "Service", "Restore 30 HP / 2 caps + 3 scrap" },
		}
	do
		local rail = racks[i]
		if not rail then
			continue
		end
		local station = Instance.new("Model")
		local kind = item[1]
		station.Name = "Garage " .. kind
		local base = rail.CFrame * F(0, -5.6, 0)
		local stock = kind == "Service" and game.ServerStorage:FindFirstChild("FrameStock")
		local source = stock and stock:FindFirstChild("ServiceStand")
		if source then
			local slab = garage["Shop slab"]
			local y = slab.CFrame.Y + slab.Size.Y / 2
			local pose = F(rail.Position.X - 1, y, rail.Position.Z)
			-- The first direct part is the interaction point for Loop.prompt.
			local pad = plate(station, nil, "Service point", V(0.4, 0.4, 0.4), pose * F(-2, 3.6, 0), iron)
			pad.Transparency = 1
			local stand = source:Clone()
			stand.WorldPivot = F()
			stand:PivotTo(pose)
			stand.Parent = station
			for _, post in garage:GetChildren() do
				if post.Name == "Armor rack" and math.abs(post.Position.Z - rail.Position.Z) < 0.1 then
					post.Transparency = 1
					post.CanCollide = false
					post.CanQuery = false
					post.CastShadow = false
				end
			end
			rail.CFrame = pose * F(3.7, 13.6, 0) * A(0, math.pi / 2, 0)
		else
			plate(station, nil, "Mount", V(3, 0.4, 0.45), base, iron)
			plate(station, nil, "Hanger", V(0.24, 5.6, 0.24), base * F(0, 2.8, 0), iron)
			if i == 1 then
				if not cavalier(station, nil, nil, base * F(0, 0, -1.35)) then
					harness(station, nil, base, V(2.4, 2.1, 1.3))
				end
			elseif i == 2 then
				plate(station, nil, "Light housing", V(1.5, 1, 0.6), base, brass)
				plate(station, nil, "Lens", V(1.3, 0.68, 0.7), base, rgb(234, 202, 142), Enum.Material.Neon)
			else
				serviceStand(station, base, garage["Shop slab"])
				fitting(station, nil, "Pump", base * F(0, -0.5, 0), 1.4)
			end
		end
		illuminate(station, rail)
		station.Parent = root
		local key = prompt(station, "Maintenance / " .. kind, item[2], function(player)
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local torso = char and (char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso"))
			if not hum or not torso or hum.Health <= 0 then
				return
			end
			if kind == "Light" then
				event:FireClient(player, lamp(char, torso))
				return
			end
			local worn = char:FindFirstChild("Rail rescue frame") ~= nil
			local bill, reason = rules.quote(kind, town.caps, state.scrap, worn, hum.Health, hum.MaxHealth)
			if not bill then
				event:FireClient(player, reason)
				return
			end
			if bill.bonus > 0 then
				fit(char, torso)
			end
			town.caps -= bill.caps
			state.scrap -= bill.scrap
			hum.MaxHealth += bill.bonus
			hum.Health = math.min(hum.MaxHealth, hum.Health + bill.heal)
			update()
			event:FireClient(player, "Rescue frame / +" .. math.round(bill.heal) .. " HP")
		end, 6, 0.7)
		key.RequiresLineOfSight = true
	end
end
