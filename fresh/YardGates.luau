-- Slot order belongs to the camp save. The last slot is the inner fallback.
local stock = game:GetService("ServerStorage"):FindFirstChild("YardStock")
if not stock then return false end
local tween = game:GetService("TweenService")
local yard = {}
yard.sites = {
	{ 0, 280, 0, "South gate", 36 },
	{ 359, 2, 90, "East gate", 50 },
	{ -359, 2, -90, "West gate", 50 },
	{ 15, 120, 90, "SE fence" },
}

function yard.dress(root, g)
	for _, row in {
		{ "Loader", -241, 162, -18 },
		{ "Crane", -264, 149, 28 },
		{ "Forklift", -225, 175, -51 },
		{ "Cabinet", -234, 181, 7 },
		{ "Bench", -245, 182, 7 },
		{ "Sunset", -253, 183, 7 },
		{ "Bush", 36, 284, 19, 0.34 },
		{ "Bush", -46, 285, -35, 0.26 },
		{ "Bush", 364, -44, 12, 0.42 },
		{ "Bush", -365, 48, 79, 0.38 },
	} do
		local prop = stock[row[1]]:Clone()
		prop.WorldPivot = CFrame.new()
		prop:ScaleTo(row[5] or 1)
		prop:PivotTo(CFrame.new((g.required(row[2], row[3]))) * CFrame.Angles(0, math.rad(row[4]), 0))
		prop.Parent = root
	end
end

function yard.build(root, g, index, prompt)
	local site = yard.sites[index]
	local width = site[5]
	if not width then return nil end
	local gate = stock.Gate:Clone()
	gate.Name = site[4]
	gate.WorldPivot = CFrame.new()
	gate:ScaleTo(width / gate:GetAttribute("Width"))
	local base = CFrame.new((g.required(site[1], site[2]))) * CFrame.Angles(0, math.rad(site[3]), 0)
	local edge = base.RightVector * (width / 2)
	local a, b = base.Position - edge, base.Position + edge
	local left, right = g.required(a.X, a.Z).Y, g.required(b.X, b.Z).Y
	base = (base + Vector3.new(0, (left + right) / 2 - base.Y, 0))
		* CFrame.Angles(0, 0, math.atan2(right - left, width))
	gate:PivotTo(base)
	local panels, controls = {}, {}
	local busy, open = false, false
	local function toggle()
		if busy then return end
		if open then
			for _, player in game:GetService("Players"):GetPlayers() do
				if player.Character then
					local pos = base:PointToObjectSpace(player.Character:GetPivot().Position)
					if math.abs(pos.X) < width / 2 + 2 and math.abs(pos.Z) < 5 then return end
				end
			end
		end
		busy, open = true, not open
		gate:SetAttribute("Open", open)
		for _, key in controls do key.ActionText = open and "Close" or "Open" end
		for panel, cf in panels do
			local offset = base.RightVector * panel:GetAttribute("Slide") * (width / 2 + 1)
			tween:Create(panel, TweenInfo.new(1.2), { CFrame = open and cf + offset or cf }):Play()
		end
		task.delay(1.25, function() busy = false end)
	end
	for _, part in gate:GetChildren() do
		if part:GetAttribute("Slide") then
			panels[part] = part.CFrame
		elseif part.Name == "Panel" then
			local side = math.sign(base:PointToObjectSpace(part.CFrame.Position).X)
			local post = "Post" .. side
			if not gate:FindFirstChild(post) and part.Size.Y > 9 then
				local holder = Instance.new("Model")
				holder.Name = post
				holder.Parent = gate
				part.Parent = holder
				table.insert(controls, prompt(holder, gate.Name, "Open", toggle, 18))
			end
		end
	end
	gate.Parent = root
	return gate
end
return yard
